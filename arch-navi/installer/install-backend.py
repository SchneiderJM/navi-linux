#!/usr/bin/env python3
"""Navi live installer backend.

Runs as root from the live session (via passwordless sudo). Reads a JSON
configuration object from stdin (username, full_name, hostname, timezone,
password), writes the generic target btrfs rootfs image to internal UFS
/dev/sda1, configures hostname/timezone/account/password, installs the signed
UFS kpart into internal KERN-A and KERN-B with ChromeOS kernel GPT attributes,
and leaves ChromeOS recovery/root/OEM/EFI partitions untouched.

Output protocol on stdout:
  PROGRESS <0-100> <message>
  DONE ...
  ERROR <message>
"""

import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

ENV_PATH = "/usr/share/navi-installer/payload.env"
KPART_PATH = "/usr/share/navi-installer/navi-arch-ufs.kpart"
TARGET_MOUNT = "/mnt/navi-target"
CHUNK = 4 * 1024 * 1024
KERNEL_ATTRS = "GUID:48,49,50,51,56"


class InstallError(Exception):
    pass


def progress(pct, msg):
    print(f"PROGRESS {int(pct)} {msg}", flush=True)


def run(cmd, *, input_data=None, check=True, capture=True):
    env = dict(os.environ)
    env["PATH"] = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    cp = subprocess.run(
        cmd,
        input=input_data,
        text=True,
        encoding="utf-8",
        errors="replace",
        capture_output=capture,
        env=env,
    )
    if check and cp.returncode != 0:
        err = ""
        if capture:
            err = (cp.stderr or "").strip() or (cp.stdout or "").strip()
        raise InstallError(f"command failed ({cp.returncode}): {' '.join(cmd)}: {err}")
    return cp


def read_env_file(path):
    vals = {}
    if not os.path.exists(path):
        raise InstallError(f"missing installer payload manifest: {path}")
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            val = val.strip()
            if len(val) >= 2 and val[0] == val[-1] == '"':
                val = val[1:-1]
            vals[key.strip()] = val
    return vals


def sha256_file(path, size=None, progress_cb=None):
    h = hashlib.sha256()
    left = size
    with open(path, "rb") as f:
        while left is None or left > 0:
            want = CHUNK if left is None else min(CHUNK, left)
            buf = f.read(want)
            if not buf:
                break
            h.update(buf)
            if left is not None:
                left -= len(buf)
            if progress_cb:
                progress_cb(len(buf))
    if left not in (None, 0):
        raise InstallError(f"short read hashing {path}")
    return h.hexdigest()


def lsblk_devices():
    cp = run(["lsblk", "-J", "-b", "-o",
              "NAME,PATH,TYPE,TRAN,SIZE,PARTLABEL,FSTYPE,LABEL,MOUNTPOINT"])
    try:
        data = json.loads(cp.stdout)
    except Exception as exc:
        raise InstallError(f"failed to parse lsblk output: {exc}")

    flat = []

    def walk(items):
        for item in items:
            flat.append(item)
            walk(item.get("children", []))

    walk(data.get("blockdevices", []))
    return flat


def field(dev, key):
    # util-linux lsblk JSON uses lowercase keys, but accept either case.
    return dev.get(key) if key in dev else dev.get(key.upper())


def find_internal_disk(devs):
    by_parent = {}
    top = []
    for d in devs:
        name = field(d, "name") or ""
        path = field(d, "path") or ("/dev/" + name)
        if field(d, "type") == "disk":
            top.append(d)
            by_parent[path] = d

    for disk in top:
        disk_path = field(disk, "path") or ("/dev/" + (field(disk, "name") or ""))
        parts = [d for d in devs if field(d, "type") == "part"
                 and (field(d, "path") or "").startswith(disk_path)
                 and (field(d, "path") or "") != disk_path]
        labels = {field(p, "partlabel"): p for p in parts}
        if not all(k in labels for k in ("STATE", "KERN-A", "KERN-B")):
            continue
        if (field(disk, "tran") or "") == "usb":
            continue
        try:
            size = int(field(disk, "size") or 0)
        except Exception:
            size = 0
        if size < 100_000_000_000:
            continue
        mounted = [p for p in (labels["STATE"], labels["KERN-A"], labels["KERN-B"])
                   if field(p, "mountpoint")]
        if mounted:
            raise InstallError("internal target partitions are currently mounted")
        return disk, labels["STATE"], labels["KERN-A"], labels["KERN-B"]
    raise InstallError("internal UFS target disk with STATE/KERN-A/KERN-B not found")


def find_live_media(devs, payload):
    src = payload.get("TARGET_SOURCE", "")
    if src and os.path.isfile(src):
        return src, None
    # Fallback: locate the USB ext4 media partition by label/partlabel and
    # mount it read-only for the target image.
    for d in devs:
        if field(d, "type") != "part":
            continue
        if (field(d, "label") == "navi-live"
                or field(d, "partlabel") == "navi-live"):
            dev_path = field(d, "path") or ("/dev/" + (field(d, "name") or ""))
            if not dev_path:
                continue
            mp = tempfile.mkdtemp(prefix="navi-live-media-")
            run(["mount", "-t", "ext4", "-o", "ro", dev_path, mp])
            candidate = os.path.join(mp, "target", "rootfs.btrfs")
            if os.path.isfile(candidate):
                return candidate, mp
            run(["umount", mp])
            os.rmdir(mp)
    raise InstallError("live USB target rootfs payload not found")


def detach_mount(mounts, path):
    try:
        if path in mounts:
            run(["umount", path], check=False)
            mounts.remove(path)
    except Exception:
        pass


def backup_internal(disk_path, partition_paths, backup_dir):
    os.makedirs(backup_dir, exist_ok=True)
    cp = run(["sfdisk", "-d", disk_path])
    text = (cp.stdout or "") + (cp.stderr or "")
    with open(os.path.join(backup_dir, "internal-sfdisk.txt"), "w", encoding="utf-8") as f:
        f.write(text)
    for part_path in partition_paths:
        name = os.path.basename(part_path)
        dst = os.path.join(backup_dir, f"{name}.bin")
        run(["dd", f"if={part_path}", f"of={dst}", "bs=4M", "status=none"])
    with open(os.path.join(backup_dir, "README.txt"), "w", encoding="utf-8") as f:
        f.write(
            "Backup made by navi-installer before installing Arch to internal UFS.\n"
            "Contains pre-install GPT metadata and original internal KERN-A/B payloads.\n"
        )


def write_target_root(target_dev, src_path, target_bytes, target_sha):
    size = os.path.getsize(src_path)
    if size != target_bytes:
        raise InstallError(
            f"target payload size mismatch: {size} != {target_bytes}")
    try:
        part_size = os.path.getsize(target_dev)
    except OSError:
        part_size = 0
    if part_size and part_size < target_bytes:
        raise InstallError("internal rootfs partition is too small")

    progress(8, "Verifying target rootfs image checksum...")
    got = sha256_file(src_path, target_bytes)
    if got != target_sha:
        raise InstallError(f"target rootfs image checksum mismatch: {got}")

    progress(12, "Writing Arch rootfs image to internal UFS...")
    written = 0
    last_pct = -1
    fd = os.open(target_dev, os.O_WRONLY)
    with open(src_path, "rb") as fin, os.fdopen(fd, "wb", buffering=0) as fout:
        while written < target_bytes:
            want = min(CHUNK, target_bytes - written)
            buf = fin.read(want)
            if not buf:
                raise InstallError("unexpected end of target rootfs image")
            view = memoryview(buf)
            while view:
                n = fout.write(view)
                if not n:
                    raise InstallError("short write to internal rootfs partition")
                view = view[n:]
            written += len(buf)
            pct = 12 + int(38 * written / target_bytes)
            if pct != last_pct:
                progress(pct, "Writing Arch rootfs image to internal UFS...")
                last_pct = pct
        os.fsync(fout.fileno())
    run(["sync"])

    progress(51, "Verifying written rootfs for internal UFS...")
    with open(target_dev, "rb") as f:
        h = hashlib.sha256()
        left = target_bytes
        last_pct = -1
        while left > 0:
            buf = f.read(min(CHUNK, left))
            if not buf:
                raise InstallError("short read verifying written rootfs")
            h.update(buf)
            left -= len(buf)
            pct = 51 + int(6 * (target_bytes - left) / target_bytes)
            if pct != last_pct:
                progress(pct, "Verifying written rootfs for internal UFS...")
                last_pct = pct
        got = h.hexdigest()
    if got != target_sha:
        raise InstallError(f"written rootfs checksum mismatch: {got}")
    run(["sync"])


def chroot_cmd(mountpoint, args, *, input_data=None, check=True):
    return run(["chroot", mountpoint] + args, input_data=input_data, check=check)


def configure_target(mountpoint, cfg, user, password):
    # Only bind /dev for chroot user tools (null/urandom). Do not bind /proc:
    # the live system has processes owned by uid 1000 (`linux`) which could
    # confuse account-modification tools; the empty /proc in the target is fine.
    for sub in ("dev",):
        sub_path = os.path.join(mountpoint, sub)
        os.makedirs(sub_path, exist_ok=True)
        run(["mount", "--bind", "/" + sub, sub_path])
    try:
        hostname = cfg["hostname"]
        tz = cfg["timezone"]
        full_name = cfg.get("full_name", "")

        # Verify timezone inside target before linking.
        zone_rel = "usr/share/zoneinfo/" + tz
        zone_host = os.path.join(mountpoint, zone_rel)
        if not os.path.isfile(zone_host):
            raise InstallError(f"invalid timezone: {tz}")
        real_zone = os.path.realpath(zone_host)
        zone_root = os.path.realpath(os.path.join(mountpoint, "usr/share/zoneinfo"))
        if not (real_zone == zone_root or real_zone.startswith(zone_root + os.sep)):
            raise InstallError(f"invalid timezone path: {tz}")
        localtime = os.path.join(mountpoint, "etc/localtime")
        if os.path.lexists(localtime):
            os.unlink(localtime)
        os.symlink("/" + zone_rel, localtime)
        write_file(os.path.join(mountpoint, "etc/timezone"), tz + "\n", 0o644)

        write_file(os.path.join(mountpoint, "etc/hostname"), hostname + "\n", 0o644)
        write_file(os.path.join(mountpoint, "etc/hosts"),
                   "127.0.0.1 localhost\n::1 localhost\n"
                   f"127.0.1.1 {hostname}.localdomain {hostname}\n", 0o644)

        # Target has no live/installer files; keep that invariant explicit.
        live_installer_dir = os.path.join(mountpoint, "usr/share/navi-installer")
        if os.path.exists(live_installer_dir):
            raise InstallError("target rootfs unexpectedly contains installer files")

        # Normal passworded sudo for wheel; remove dev/live NOPASSWD rule.
        nopass = os.path.join(mountpoint, "etc/sudoers.d/90-navi-dev")
        if os.path.lexists(nopass):
            os.unlink(nopass)
        write_file(os.path.join(mountpoint, "etc/sudoers.d/10-wheel"),
                   "%wheel ALL=(ALL:ALL) ALL\n", 0o440)

        # Rename the template `linux` account to the requested username.
        passwd_path = os.path.join(mountpoint, "etc/passwd")
        with open(passwd_path, "r", encoding="utf-8") as f:
            passwd_text = f.read()
        users = {}
        for line in passwd_text.splitlines():
            parts = line.split(":")
            if len(parts) >= 3:
                users[parts[0]] = parts
        if "linux" not in users:
            raise InstallError("template target user `linux` missing")
        if user != "linux":
            if user in users:
                raise InstallError(f"target user already exists: {user}")
            # The generic base image may have an empty /home/alarm stub; clear
            # any stale directory at the requested home path before move.
            home_user = os.path.join(mountpoint, "home", user)
            if os.path.lexists(home_user):
                if os.path.isdir(home_user) and not os.path.islink(home_user):
                    shutil.rmtree(home_user)
                else:
                    os.unlink(home_user)
            chroot_cmd(mountpoint, ["/usr/bin/usermod", "-l", user,
                                    "-d", f"/home/{user}", "-m", "linux"])
            chroot_cmd(mountpoint, ["/usr/bin/groupmod", "-n", user, "linux"])
            # Update subordinate ID ranges if present (rootless containers).
            for subname in ("subuid", "subgid"):
                subpath = os.path.join(mountpoint, "etc", subname)
                if os.path.isfile(subpath):
                    with open(subpath, "r", encoding="utf-8") as f:
                        lines = f.read().splitlines()
                    changed = []
                    for line in lines:
                        if line.startswith("linux:"):
                            line = user + ":" + line[len("linux:"):]
                        changed.append(line)
                    with open(subpath, "w", encoding="utf-8") as f:
                        f.write("\n".join(changed) + ("\n" if changed else ""))

        if full_name:
            chroot_cmd(mountpoint, ["/usr/bin/usermod", "-c", full_name, user])

        # Set requested password via chpasswd stdin; never put it on argv/logs.
        chroot_cmd(mountpoint, ["/usr/bin/chpasswd"],
                   input_data=f"{user}:{password}\n")
        # Ensure account is unlocked, has a password hash, and root stays locked.
        shadow_path = os.path.join(mountpoint, "etc/shadow")

        def user_shadow_hash():
            with open(shadow_path, "r", encoding="utf-8") as f:
                text = f.read()
            for line in text.splitlines():
                fields = line.split(":")
                if fields and fields[0] == user:
                    return fields[1] if len(fields) > 1 else ""
            return None

        hval = user_shadow_hash()
        if hval is None:
            raise InstallError(f"password was not set for {user}")
        if hval.startswith("!"):
            chroot_cmd(mountpoint, ["/usr/bin/passwd", "-u", user])
            hval = user_shadow_hash()
        if not hval or hval.startswith("!") or hval in ("*", "x"):
            raise InstallError(f"password hash missing or account still locked for {user}")
        chroot_cmd(mountpoint, ["/usr/bin/passwd", "-l", "root"], check=False)

        # Ensure normal fstab for internal UFS (only /).
        write_file(os.path.join(mountpoint, "etc/fstab"),
                   "LABEL=navi-root / btrfs "
                   "rw,noatime,nodiratime,compress-force=zstd:3,ssd,noacl 0 0\n",
                   0o644)

        # Copy live NetworkManager profiles if the user configured Wi-Fi in live.
        src_nm = "/etc/NetworkManager/system-connections"
        dst_nm = os.path.join(mountpoint, "etc/NetworkManager/system-connections")
        os.makedirs(dst_nm, exist_ok=True)
        if os.path.isdir(src_nm):
            for path in sorted(glob.glob(os.path.join(src_nm, "*.nmconnection"))):
                dst = os.path.join(dst_nm, os.path.basename(path))
                with open(path, "r", encoding="utf-8") as f:
                    content = f.read()
                # Live session user is always `linux`; update profile ownership
                # restriction if NetworkManager wrote one.
                content = content.replace("permissions=user:linux",
                                          f"permissions=user:{user}")
                with open(dst, "w", encoding="utf-8") as f:
                    f.write(content)
                os.chown(dst, 0, 0)
                os.chmod(dst, 0o600)
                progress(70, f"Copied live network profile {os.path.basename(path)}")

        # Clear first-boot state on target.
        write_file(os.path.join(mountpoint, "etc/machine-id"), "", 0o644)
        for p in ("var/lib/systemd/random-seed",):
            full = os.path.join(mountpoint, p)
            if os.path.lexists(full):
                os.unlink(full)
        for pat in ("etc/ssh/ssh_host_*", "var/lib/sddm/*"):
            for path in glob.glob(os.path.join(mountpoint, pat)):
                if os.path.isdir(path) and not os.path.islink(path):
                    shutil.rmtree(path, ignore_errors=True)
                elif os.path.lexists(path):
                    try:
                        os.unlink(path)
                    except IsADirectoryError:
                        shutil.rmtree(path, ignore_errors=True)
        progress(76, "Target user account, hostname and timezone configured")
    finally:
        for sub in ("dev",):
            sub_path = os.path.join(mountpoint, sub)
            run(["umount", sub_path], check=False)


def write_file(path, content, mode):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)
    os.chmod(path, mode)


def write_kernel_slots(kpart_bytes, kpart_sha, slot_paths):
    if len(kpart_bytes) > 32 * 1024 * 1024:
        raise InstallError("kpart larger than 32 MiB internal slot")
    for idx, slot in enumerate(slot_paths):
        prog = 82 + idx * 6
        progress(prog, f"Installing internal kernel slot {os.path.basename(slot)}...")
        def write_all(f, data):
            view = memoryview(data)
            while view:
                n = f.write(view)
                if not n:
                    raise InstallError(f"short write to kernel slot {slot}")
                view = view[n:]

        fd = os.open(slot, os.O_WRONLY)
        with os.fdopen(fd, "wb", buffering=0) as f:
            # Clear the full 32 MiB slot, then write kpart.
            zero = b"\0" * (1024 * 1024)
            written = 0
            while written < 32 * 1024 * 1024:
                write_all(f, zero)
                written += len(zero)
            f.seek(0)
            write_all(f, kpart_bytes)
            os.fsync(f.fileno())
        with open(slot, "rb") as f:
            h = hashlib.sha256()
            left = len(kpart_bytes)
            while left > 0:
                buf = f.read(min(CHUNK, left))
                if not buf:
                    raise InstallError(f"short read verifying {slot}")
                h.update(buf)
                left -= len(buf)
            if h.hexdigest() != kpart_sha:
                raise InstallError(f"kernel slot readback mismatch: {slot}")
    run(["sync"])


def set_kernel_attrs(disk_path, slot_numbers):
    progress(96, "Setting internal kernel slot boot attributes...")
    for num in slot_numbers:
        run(["sfdisk", "--part-attrs", disk_path, str(num), KERNEL_ATTRS])
    cp = run(["sfdisk", "-d", disk_path])
    out = (cp.stdout or "") + (cp.stderr or "")
    for num in slot_numbers:
        pat = rf"/dev/{os.path.basename(disk_path)}{num}\s*:.*attrs=\"{re.escape(KERNEL_ATTRS)}\""
        if not re.search(pat, out):
            raise InstallError(f"kernel GPT attrs not set for partition {num}")
    run(["sync"])


def detect_target():
    """Report internal target mode without modifying anything."""
    devs = lsblk_devices()
    disk, state_part, kern_a, kern_b = find_internal_disk(devs)
    disk_path = field(disk, "path") or ("/dev/" + (field(disk, "name") or ""))
    parts = [d for d in devs if field(d, "type") == "part"
             and (field(d, "path") or "").startswith(disk_path)]
    labels = {field(p, "partlabel") for p in parts}
    fstype = field(state_part, "fstype") or ""
    label = field(state_part, "label") or ""
    state_path = field(state_part, "path") or ("/dev/" + (field(state_part, "name") or ""))
    if fstype == "btrfs" and label == "navi-root":
        mode = "navi-linux"
    elif "ROOT-A" in labels or "ROOT-B" in labels or fstype == "ext4":
        mode = "chromeos"
    else:
        mode = "unknown"
    print(f"MODE={mode}")
    print(f"DISK={disk_path}")
    print(f"STATE_PATH={state_path}")
    print(f"STATE_FSTYPE={fstype}")
    print(f"STATE_LABEL={label}")
    print(f"HAS_CHROMEOS_ROOTS={'yes' if ('ROOT-A' in labels or 'ROOT-B' in labels) else 'no'}")


def main():
    try:
        raw = sys.stdin.read()
        cfg = json.loads(raw)
    except Exception as exc:
        raise InstallError(f"invalid installer configuration: {exc}")

    user = str(cfg.get("username", "")).strip()
    full_name = str(cfg.get("full_name", "")).strip()
    hostname = str(cfg.get("hostname", "")).strip()
    tz = str(cfg.get("timezone", "")).strip()
    password = str(cfg.get("password", ""))

    if not re.fullmatch(r"[a-z_][a-z0-9_-]{0,31}", user) or user == "root":
        raise InstallError("invalid username")
    if not re.fullmatch(r"[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?", hostname):
        raise InstallError("invalid hostname")
    if not re.fullmatch(r"[A-Za-z0-9_+\-]+(/[A-Za-z0-9_+\-]+)*", tz):
        raise InstallError("invalid timezone")
    if len(password) < 4 or len(password) > 128 or any(c in password for c in "\n\r\0"):
        raise InstallError("invalid password")
    if any(c in full_name for c in "\n\r\0:"):
        raise InstallError("invalid full name")

    progress(1, "Checking installer payload...")
    payload = read_env_file(ENV_PATH)
    target_bytes = int(payload.get("TARGET_BYTES", "0"))
    target_sha = payload.get("TARGET_SHA256", "")
    kpart_bytes = int(payload.get("TARGET_KPART_BYTES", "0"))
    kpart_sha = payload.get("TARGET_KPART_SHA256", "")
    if target_bytes <= 0 or not target_sha or kpart_bytes <= 0 or not kpart_sha:
        raise InstallError("incomplete installer payload manifest")

    devs = lsblk_devices()
    disk, state_part, kern_a, kern_b = find_internal_disk(devs)
    disk_path = field(disk, "path") or ("/dev/" + (field(disk, "name") or ""))
    target_root_dev = field(state_part, "path") or ("/dev/" + (field(state_part, "name") or ""))
    ka_path = field(kern_a, "path") or ("/dev/" + (field(kern_a, "name") or ""))
    kb_path = field(kern_b, "path") or ("/dev/" + (field(kern_b, "name") or ""))
    if os.path.basename(target_root_dev) != os.path.basename(disk_path) + "1":
        progress(2, "Using internal STATE partition from partition table")

    src_path, media_mount = find_live_media(devs, payload)
    backup_dir = tempfile.mkdtemp(prefix="navi-installer-backup-")
    mounts = []
    if media_mount:
        mounts.append(media_mount)
    target_mounted = False
    try:
        with open(KPART_PATH, "rb") as f:
            kpart = f.read()
        if len(kpart) != kpart_bytes or hashlib.sha256(kpart).hexdigest() != kpart_sha:
            raise InstallError("installer kernel payload checksum mismatch")

        progress(4, "Backing up internal GPT metadata and kernel slots...")
        backup_internal(disk_path, [ka_path, kb_path], backup_dir)

        write_target_root(target_root_dev, src_path, target_bytes, target_sha)

        progress(58, "Mounting and growing internal rootfs...")
        os.makedirs(TARGET_MOUNT, exist_ok=True)
        run(["mount", "-t", "btrfs", target_root_dev, TARGET_MOUNT])
        target_mounted = True
        run(["btrfs", "filesystem", "resize", "max", TARGET_MOUNT])

        os.makedirs(os.path.join(TARGET_MOUNT, "var/backups"), exist_ok=True)
        stamp = time.strftime("%Y%m%d-%H%M%S", time.gmtime())
        dst_backup = os.path.join(TARGET_MOUNT, "var/backups", f"navi-installer-{stamp}")
        shutil.copytree(backup_dir, dst_backup)
        os.chmod(dst_backup, 0o700)

        progress(62, "Configuring target system...")
        configure_target(TARGET_MOUNT, {
            "hostname": hostname,
            "timezone": tz,
            "full_name": full_name,
        }, user, password)

        run(["sync"])
        run(["umount", TARGET_MOUNT])
        target_mounted = False

        write_kernel_slots(kpart, kpart_sha, [ka_path, kb_path])
        set_kernel_attrs(disk_path, [2, 4])
        progress(100, "Installation complete")
        print("DONE internal UFS rootfs and kernel slots installed", flush=True)
    finally:
        if target_mounted:
            run(["umount", TARGET_MOUNT], check=False)
        for mp in list(mounts):
            detach_mount(mounts, mp)
            shutil.rmtree(mp, ignore_errors=True)
        shutil.rmtree(backup_dir, ignore_errors=True)


if __name__ == "__main__":
    if "--detect" in sys.argv[1:]:
        try:
            detect_target()
            sys.exit(0)
        except InstallError as exc:
            print(f"ERROR {exc}", file=sys.stderr)
            print("MODE=unknown", flush=True)
            sys.exit(1)
    try:
        main()
    except InstallError as exc:
        print(f"ERROR {exc}", flush=True)
        sys.exit(1)
    except Exception as exc:
        import traceback
        traceback.print_exc(file=sys.stderr)
        print(f"ERROR unexpected failure: {exc}", flush=True)
        sys.exit(1)
