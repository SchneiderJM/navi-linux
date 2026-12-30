#!/usr/bin/env python3
"""Navi EC battery charge sustainer userspace helper.

Controls the ChromeOS EC battery sustainer via /dev/cros_ec
(CONFIG_CROS_EC_CHARDEV=y). No kernel driver is required:
  EC_CMD_CHARGE_CONTROL (0x0096), version 3
  SET: mode=NORMAL(0), cmd=SET(0), flags=0, sustain_soc={lower, upper}
  GET: mode=0, cmd=GET(1), flags=0, sustain_soc={0, 0}

Valid thresholds are 0..100 with lower <= upper. The provisioned default
config uses lower=78 upper=82 (~80% center with hysteresis); ChromeOS left
this unit at lower=80 upper=80. Use lower=-1 upper=-1 with mode=NORMAL to
disable the sustainer (restore normal 100% charging).

`get`/`status` open /dev/cros_ec read-only and work for users in the `power`
group via the 90-navi-cros-ec udev rule; state-changing commands need root
(or `pkexec`).
"""
import argparse
import fcntl
import glob
import json
import os
import struct
import sys
import tempfile
import time
from pathlib import Path

EC_DEV = "/dev/cros_ec"
EC_IOCTL_XCMD = 0xC014EC00  # CROS_EC_DEV_IOCXCMD
EC_CMD_GET_CMD_VERSIONS = 0x0008
EC_CMD_CHARGE_CONTROL = 0x0096
EC_VER_MASK_V3 = 1 << 3
EC_CHARGE_CONTROL_SET = 0
EC_CHARGE_CONTROL_GET = 1
MODES = {0: "NORMAL", 1: "IDLE", 2: "DISCHARGE"}
DEFAULT_CONFIG = "/etc/navi/battery-charge-limit.conf"


def xcmd(fd, version, command, out=b"", insize=0):
    n = max(len(out), insize)
    buf = bytearray(struct.pack("<IIIII", version, command, len(out), insize, 0)
                    + out + b"\0" * (n - len(out)))
    ret = fcntl.ioctl(fd, EC_IOCTL_XCMD, buf)
    _ver, _cmd, _outsize, _ins, result = struct.unpack_from("<IIIII", buf, 0)
    return ret, result, bytes(buf[20:20 + insize])


def check_v3(fd):
    ret, res, data = xcmd(fd, 0, EC_CMD_GET_CMD_VERSIONS,
                          bytes([EC_CMD_CHARGE_CONTROL]), 4)
    if ret < 4 or res != 0 or len(data) < 4:
        raise RuntimeError(
            f"EC_CMD_GET_CMD_VERSIONS(0x0096) failed: ret={ret} result={res}")
    mask = struct.unpack_from("<I", data, 0)[0]
    if not (mask & EC_VER_MASK_V3):
        raise RuntimeError(
            f"EC charge control v3 not supported (version_mask=0x{mask:x})")


def get_state(fd):
    ret, res, data = xcmd(fd, 3, EC_CMD_CHARGE_CONTROL,
                          struct.pack("<IBBbb", 0, EC_CHARGE_CONTROL_GET, 0, 0, 0), 8)
    if ret < 8 or res != 0 or len(data) < 8:
        raise RuntimeError(f"EC charge control GET failed: ret={ret} result={res}")
    mode, lower, upper, flags, reserved = struct.unpack_from("<IbbBB", data, 0)
    return mode, lower, upper, flags, reserved


def set_state(fd, mode, lower, upper):
    if mode not in MODES:
        raise ValueError(f"invalid charge mode {mode}")
    if lower == -1 and upper == -1:
        # Explicit mode disables the sustainer; NORMAL + -1/-1 turns it off.
        pass
    elif mode != 0:
        raise ValueError("explicit IDLE/DISCHARGE mode requires thresholds -1/-1")
    elif not (0 <= lower <= upper <= 100):
        raise ValueError("thresholds must satisfy 0 <= lower <= upper <= 100, or be -1/-1 to disable")
    ret, res, _data = xcmd(fd, 3, EC_CMD_CHARGE_CONTROL,
                           struct.pack("<IBBbb", mode, EC_CHARGE_CONTROL_SET, 0, lower, upper), 0)
    if res != 0:
        raise RuntimeError(f"EC charge control SET failed: ret={ret} result={res}")


def wait_for_ec(path, seconds):
    deadline = time.monotonic() + max(0, seconds)
    while True:
        if os.path.exists(path):
            try:
                return os.open(path, os.O_RDWR)
            except OSError:
                pass
        if time.monotonic() >= deadline:
            raise RuntimeError(f"timed out waiting for {path}")
        time.sleep(0.5)


def validate_thresholds(lower, upper):
    if not (0 <= lower <= upper <= 100):
        raise ValueError(
            "thresholds must satisfy 0 <= lower <= upper <= 100")


def read_config(path):
    cfg = {"ENABLED": True, "LOWER": 78, "UPPER": 82}
    p = Path(path)
    if not p.exists():
        return cfg
    raw = {}
    for lineno, line in enumerate(p.read_text().splitlines(), 1):
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        if "=" not in line:
            raise ValueError(f"{path}:{lineno}: expected KEY=VALUE")
        k, v = [x.strip() for x in line.split("=", 1)]
        if k not in cfg:
            raise ValueError(f"{path}:{lineno}: unknown key {k}")
        raw[k] = v
    if "ENABLED" in raw:
        if raw["ENABLED"].lower() not in ("1", "0", "true", "false", "yes", "no"):
            raise ValueError(f"{path}: invalid ENABLED value")
        cfg["ENABLED"] = raw["ENABLED"].lower() in ("1", "true", "yes")
    for key in ("LOWER", "UPPER"):
        if key in raw:
            try:
                cfg[key] = int(raw[key])
            except ValueError:
                raise ValueError(f"{path}: invalid {key} value {raw[key]!r}")
    validate_thresholds(cfg["LOWER"], cfg["UPPER"])
    return cfg


def write_config(path, enabled, lower, upper):
    """Atomically write the battery sustainer config with 0644 root-owned mode."""
    validate_thresholds(lower, upper)
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    text = (
        "# Navi EC battery sustainer configuration (userspace boot service).\n"
        "# Applied once per boot by navi-battery-charge-limit.service.\n"
        "# Set ENABLED=0 to leave the current EC state unchanged at boot.\n"
        "# LOWER/UPPER are battery percentages; default 78/82 gives ~80% center\n"
        "# with hysteresis (charge to 82, let it float down to 78 while on AC, then top up).\n"
        "# Use `ec_charge.py disable` to turn the cap off.\n"
        f"ENABLED={1 if enabled else 0}\n"
        f"LOWER={lower}\n"
        f"UPPER={upper}\n"
    )
    fd, tmp = tempfile.mkstemp(prefix=".battery-charge-limit.", dir=str(p.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
            f.flush()
            os.fsync(f.fileno())
        os.chmod(tmp, 0o644)
        os.replace(tmp, p)
        try:
            dfd = os.open(p.parent, os.O_RDONLY)
            try:
                os.fsync(dfd)
            finally:
                os.close(dfd)
        except OSError:
            pass
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def fmt_state(state):
    mode, lower, upper, flags, reserved = state
    return (f"mode={mode}({MODES.get(mode, '?')}) lower={lower} upper={upper} "
            f"flags=0x{flags:x} reserved={reserved}")


def battery_info():
    batt = None
    for p in sorted(glob.glob("/sys/class/power_supply/sbs-*")):
        batt = Path(p)
        break
    ac = None
    for p in sorted(glob.glob("/sys/class/power_supply/CROS_USBPD_CHARGER*")):
        try:
            if (Path(p) / "online").read_text().strip() == "1":
                ac = Path(p).name
                break
        except OSError:
            pass
    info = {"name": None, "capacity": None, "status": None,
            "current_now": None, "ac": ac}
    if batt:
        def rd(name):
            try:
                return (batt / name).read_text().strip()
            except OSError:
                return None
        info["name"] = batt.name
        capacity = rd("capacity")
        info["capacity"] = int(capacity) if capacity and capacity.isdigit() else capacity
        info["status"] = rd("status")
        info["current_now"] = rd("current_now")
    return info


def battery_status():
    info = battery_info()
    if info["name"]:
        parts = [f"battery {info['name']}: capacity={info['capacity']}% "
                 f"status={info['status']} current_now={info['current_now']}uA"]
    else:
        parts = ["battery: not found"]
    parts.append(f"AC={info['ac'] or 'offline'}")
    return " ".join(parts)


def status_json(state, config_path):
    mode, lower, upper, flags, reserved = state
    return {
        "ec": {
            "mode": mode,
            "mode_name": MODES.get(mode, "?"),
            "lower": lower,
            "upper": upper,
            "flags": flags,
            "reserved": reserved,
        },
        "battery": battery_info(),
        "config": read_config(config_path),
    }


def cmd_get(args):
    fd = os.open(args.device, os.O_RDONLY)
    try:
        state = get_state(fd)
    finally:
        os.close(fd)
    print(fmt_state(state))
    return 0


def cmd_status(args):
    fd = os.open(args.device, os.O_RDONLY)
    try:
        state = get_state(fd)
    finally:
        os.close(fd)
    if args.json:
        print(json.dumps(status_json(state, args.config)))
    else:
        print(f"EC charge: {fmt_state(state)}")
        print(battery_status())
    return 0


def cmd_set(args):
    fd = os.open(args.device, os.O_RDWR)
    try:
        check_v3(fd)
        set_state(fd, args.mode, args.lower, args.upper)
        state = get_state(fd)
    finally:
        os.close(fd)
    print(fmt_state(state))
    return 0


def cmd_disable(args):
    fd = os.open(args.device, os.O_RDWR)
    try:
        check_v3(fd)
        set_state(fd, 0, -1, -1)
        state = get_state(fd)
    finally:
        os.close(fd)
    print(fmt_state(state))
    return 0


def cmd_idle(args):
    fd = os.open(args.device, os.O_RDWR)
    try:
        check_v3(fd)
        set_state(fd, 1, -1, -1)
        state = get_state(fd)
    finally:
        os.close(fd)
    print(fmt_state(state))
    return 0


def cmd_apply(args):
    cfg = read_config(args.config)
    if not cfg["ENABLED"]:
        print(f"navi-battery: disabled in {args.config}; leaving EC state unchanged")
        return 0
    fd = wait_for_ec(args.device, args.wait)
    try:
        check_v3(fd)
        set_state(fd, 0, cfg["LOWER"], cfg["UPPER"])
        state = get_state(fd)
        mode, lower, upper, _flags, _res = state
        # While the sustainer is holding at the upper threshold, the EC may
        # report mode=IDLE or DISCHARGE internally even though the requested
        # sustainer range is active. Verify the range, not mode==NORMAL.
        if (lower, upper) != (cfg["LOWER"], cfg["UPPER"]) or mode not in MODES:
            raise RuntimeError(
                f"EC readback mismatch after SET: got {fmt_state(state)}")
    finally:
        os.close(fd)
    print(f"navi-battery: applied {fmt_state(state)}")
    return 0


def cmd_configure(args):
    cfg = read_config(args.config)
    enabled = cfg["ENABLED"] if args.enabled is None else bool(args.enabled)
    lower = cfg["LOWER"] if args.lower is None else args.lower
    upper = cfg["UPPER"] if args.upper is None else args.upper
    validate_thresholds(lower, upper)
    state = None
    if not args.no_apply:
        fd = wait_for_ec(args.device, args.wait)
        try:
            check_v3(fd)
            if enabled:
                set_state(fd, 0, lower, upper)
                state = get_state(fd)
                mode, got_lower, got_upper, _flags, _res = state
                if (got_lower, got_upper) != (lower, upper) or mode not in MODES:
                    raise RuntimeError(
                        f"EC readback mismatch after SET: got {fmt_state(state)}")
            else:
                set_state(fd, 0, -1, -1)
                state = get_state(fd)
        finally:
            os.close(fd)
    write_config(args.config, enabled, lower, upper)
    print(f"navi-battery: configured ENABLED={1 if enabled else 0} "
          f"LOWER={lower} UPPER={upper}")
    if state is not None:
        print(f"navi-battery: EC {fmt_state(state)}")
    elif args.no_apply:
        print("navi-battery: config written; EC not changed (--no-apply)")
    return 0


def main():
    ap = argparse.ArgumentParser(description="Navi EC battery charge sustainer control")
    ap.add_argument("--device", default=EC_DEV)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("get", help="read EC charge-control state")
    p.set_defaults(func=cmd_get)
    p = sub.add_parser("status", help="print EC charge state and battery status")
    p.add_argument("--config", default=DEFAULT_CONFIG)
    p.add_argument("--json", action="store_true", help="emit machine-readable JSON")
    p.set_defaults(func=cmd_status)
    p = sub.add_parser("set", help="set sustainer thresholds")
    p.add_argument("lower", type=int)
    p.add_argument("upper", type=int)
    p.add_argument("--mode", type=int, default=0, choices=sorted(MODES))
    p.set_defaults(func=cmd_set)
    p = sub.add_parser("disable", help="disable sustainer (lower=-1 upper=-1)")
    p.set_defaults(func=cmd_disable)
    p = sub.add_parser("idle", help="stop charging (mode=IDLE, no sustainer)")
    p.set_defaults(func=cmd_idle)
    p = sub.add_parser("apply", help="apply config file at boot")
    p.add_argument("--config", default=DEFAULT_CONFIG)
    p.add_argument("--wait", type=int, default=30)
    p.set_defaults(func=cmd_apply)
    p = sub.add_parser("configure",
                       help="write config atomically and apply sustainer now")
    p.add_argument("--enabled", type=int, choices=(0, 1), default=None)
    p.add_argument("--lower", type=int, default=None)
    p.add_argument("--upper", type=int, default=None)
    p.add_argument("--config", default=DEFAULT_CONFIG)
    p.add_argument("--wait", type=int, default=30)
    p.add_argument("--no-apply", action="store_true",
                   help="write config only; leave EC state unchanged")
    p.set_defaults(func=cmd_configure)
    args = ap.parse_args()
    try:
        return args.func(args)
    except (OSError, RuntimeError, ValueError) as e:
        print(f"navi-battery: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
