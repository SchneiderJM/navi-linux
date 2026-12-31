# Navi battery charge limit (~80%) — EC control + userspace boot service

Status: **implemented and live-tested on wip93** (2026-12-26), **baked into
refreshed base/wip95 image**, and **validated on fresh wip95 full flash**
(2026-12-26). This is a userspace service and needs **no kernel patch**. The limit
is enforced by the ChromeOS EC firmware; Linux only writes the threshold at
boot. **User-facing KDE System Settings module + config CLI** were added to the
canonical overlay source on 2026-12-29 and built into Arch image `0d9f019d...`
on 2026-12-30 UTC (live KDE/EC validation passed 2026-12-31); carried forward
into current `424c0400...` image (built 2026-12-31 21:09 UTC, live-validated
2026-12-31; battery validation was on `0d9f019d...` and carried through
`e480f9e3...`/`424c0400...`).
The KCM status refresh reads EC state unprivileged via the `power`-group udev
rule; Apply uses `pkexec` polkit auth, so no passwordless sudo is required.
**Live validation passed 2026-12-31:** `/dev/cros_ec` is `root:power 0640`;
`navi-battery-status --json` runs as user `linux` with no sudo (EC 78/82,
config 78/82); KCM plugin/desktop installed with no MIT/license metadata;
polkit agent prompted and `pkexec` successfully ran `configure --enabled 0`
then `--enabled 1` (config root:root 0644, mtime updated, service active, 0
failed units). `navi-smoke` had a stale audio guardrail (160/60); source fixed
to approved ceilings 231/127 for the next image rebuild.

## TL;DR

- EC supports `EC_CMD_CHARGE_CONTROL` (`0x0096`) versions **2 and 3**
  (`version_mask=0x0c`, `EC_VER_MASK(v)=BIT(v)`, so bits 2 and 3: no v1).
- `EC_FEATURE_CHARGER(16)`, `BATTERY(17)`, `SMART_BATTERY(18)` are set.
- EC firmware: RO `navi-16174.69.0`, RW `navi-16174.523.0` (ITE IT82202 bx,
  board 3).
- ChromeOS had left the battery sustainer at `mode=NORMAL, lower=80, upper=80`
  in EC state; it survived AP reflash/reboots.
- Userspace service `/usr/local/lib/navi-battery/ec_charge.py` +
  `navi-battery-charge-limit.service` applies the configured range at boot
  (current default: `LOWER=78`, `UPPER=82` — ~80% center with hysteresis),
  verifies readback, and leaves the EC sustainer active.
- At the upper threshold the EC reports `mode=IDLE` internally while keeping
  the configured range (tested with `80/80`: `lower=80 upper=80`, battery
  `Not charging`, ~0 uA on AC, Linux reads ~78% due the battery gauge's
  `capacity_error_margin=3`). With `78/82`, the battery is allowed to float
  down to 78 before charging back to 82; at 78 observed EC `mode=NORMAL
  lower=78 upper=82`, charging resumed (~2.3 A); after reboot at displayed 80%
  the EC held `mode=IDLE lower=78 upper=82`, Not charging, 0 uA on AC
  (`battery-defaults-78-82-reboot.txt`).
- There is **no standard Linux sysfs** (`charge_control_end_threshold`):
  mainline `drivers/power/supply/cros_charge-control.c` is ACPI-battery-only
  (`CONFIG_ACPI=n` on ARM64) and Navi's battery is SBS `sbs-17-000b`. Do not
  expect a desktop power UI to show this limit.

## Provisioned files (canonical Arch overlay; Debian reference frozen)

Canonical source: `arch-navi/overlay/files/` (installed by
`arch-navi/arch-rootfs/apply-arch-overlay.sh` and included in the Arch image).
The Debian reference tree (`arch-navi/userspace/rootfs-provision-debian-reference/`,
`work/rootfs-provision/`) is frozen at the validated wip95 checkpoint and is
**not** updated for new Arch-only work.

- `/usr/local/lib/navi-battery/ec_charge.py` — EC control CLI/helper
  (`get`, `status`, `set LOWER UPPER [--mode N]`, `disable`, `idle`, `apply`,
  `configure`). `get`/`status` open `/dev/cros_ec` read-only; state changes
  require root/`pkexec`.
- `/etc/udev/rules.d/90-navi-cros-ec.rules` — `KERNEL=="cros_ec",
  GROUP="power", MODE="0640"` so user `linux` (in group `power`) can read EC
  status without root or sudo.
- `/usr/local/bin/navi-battery-status` — wrapper for `status`.
- `/etc/navi/battery-charge-limit.conf` — default `ENABLED=1`, `LOWER=78`,
  `UPPER=82` (max 82%, min 78% hysteresis around ~80%).
- `/etc/systemd/system/navi-battery-charge-limit.service` — oneshot,
  `RemainAfterExit=yes`, enabled into `multi-user.target.wants`; runs
  `ec_charge.py apply --config /etc/navi/battery-charge-limit.conf --wait 30`.
  Script waits up to 30 s for `/dev/cros_ec`, requires v3, sends SET, verifies
  lower/upper readback (accepts EC-internal `IDLE`/`DISCHARGE` hold modes as
  long as sustainer thresholds match).
- `/etc/navi/battery-charge-limit.conf` `ENABLED=0` makes the boot service
  leave EC state unchanged (does not clear an existing cap).
- KDE System Settings module `kcm_navi_battery`:
  - `/usr/share/applications/kcm_navi_battery.desktop` — "Battery Charge Limit"
    entry under System Settings → System (searchable as battery/charge limit).
  - `/usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_navi_battery.so` —
    built at overlay-apply/image-build time from
    `arch-navi/kde-kcm/navi-battery-kcm/` by
    `arch-navi/tools/build-navi-battery-kcm.sh` (public KF6 `KCModule` /
    `KPluginFactory` API, matched to the rootfs Qt6/KF6 versions).
  - The KCM shows battery/AC state + current EC sustainer range, lets the user
    enable/disable the limit and set lower/upper thresholds, writes the config
    atomically and applies immediately through `ec_charge.py configure`.
    Status refresh invokes the helper as the unprivileged user (EC read access
    via the `power`-group udev rule); Apply invokes `pkexec` so polkit/KDE
    prompts for authentication. **No passwordless sudo is required.**
- `ec_charge.py configure` CLI: same atomic config write + immediate EC apply;
  `--no-apply` writes only; `status --json` provides machine-readable state for
  the KCM and other frontends.

`apply-arch-overlay.sh` (Arch canonical) installs these files and enables the
service. (The Debian reference provisioning is frozen at wip95; it has the
older helper without these new UI/CLI changes.) The generic base was refreshed on 2026-12-26:
`work/rootfs-snapshot-wip95.btrfs` (sha256 `c6534c9d...`) and
`work/navi-debian-provisioned-base.img` (sha256 `e75ac1ab...`) now include the
battery service (default 78/82), media test tools, rootfs VCP firmware, and
desktop login stack, excluding per-unit VPD/audio state/user keyrings.
`work/navi-debian-wip95.img` (sha256 `5a0ff51e...`, manifest
`work/builds/wip95/`) is built from that base and **full-flash validated
2026-12-26**; wip94 (previously refreshed base without desktop login) was
superseded before flashing; wip93/snapshot-wip89 remain historical.

## Usage

```bash
navi-battery-status
# EC charge: mode=0(NORMAL) lower=78 upper=82 flags=0x0 reserved=0
# battery sbs-17-000b: capacity=78% status=Charging current_now=2315000uA AC=CROS_USBPD_CHARGER0

navi-battery-status --json
sudo /usr/local/lib/navi-battery/ec_charge.py get
sudo /usr/local/lib/navi-battery/ec_charge.py set 78 82      # default hysteresis (~80%)
sudo /usr/local/lib/navi-battery/ec_charge.py set 80 80      # tighter hold
sudo /usr/local/lib/navi-battery/ec_charge.py disable        # mode=NORMAL, -1/-1 -> no limit
sudo /usr/local/lib/navi-battery/ec_charge.py idle           # stop charging, run from AC
sudo /usr/local/lib/navi-battery/ec_charge.py apply --config /etc/navi/battery-charge-limit.conf
pkexec /usr/local/lib/navi-battery/ec_charge.py configure --enabled 1 --lower 78 --upper 82
```

Read-only `status`/`get` work for members of group `power` once the udev rule
is active; changing EC state or the root-owned config requires root or `pkexec`.

Change the boot default: use the KDE module/`configure`, or edit
`/etc/navi/battery-charge-limit.conf` (`LOWER`/`UPPER`, or `ENABLED=0`) as root
and restart `navi-battery-charge-limit.service`. To permanently remove the cap, set
`ENABLED=0` and/or `sudo systemctl disable navi-battery-charge-limit.service`,
then run `ec_charge.py disable` (disabling the service alone does **not**
clear EC state). Service logs: `sudo journalctl -u
navi-battery-charge-limit.service`.

## Persistence and power-off behavior

- The setting lives in **EC state**, not Linux. After it has been applied once
  it remains across AP reboot, s2idle, OS reinstall/full AP flash, and normal
  shutdown/poweroff. When the laptop is off but the EC is powered (normal
  battery-connected state), the EC continues to enforce the sustainer.
- Not guaranteed across EC resets/firmware updates, battery disconnect/full
  power loss, or another OS writing a different charge-control value. With
  the service enabled, it is re-applied every Linux boot; with it disabled, EC
  state remains until reset/changed.
- No VPD, SPI, firmware, or GBB writes are involved; only EC host command
  `0x0096` via `/dev/cros_ec`.

## EC protocol details (for switching distros / non-systemd init)

Kernel requirement: `/dev/cros_ec` from `CONFIG_CROS_EC_CHARDEV=y` (built into
the current Navi kernel). Raw EC ioctl:

- `open("/dev/cros_ec", O_RDWR)` as root for SET; GET works with `O_RDONLY`
  (udev grants group `power` 0640 in the Arch image)
- `ioctl(fd, CROS_EC_DEV_IOCXCMD = 0xC014EC00, buf)`
- `buf` starts with 5 little-endian `uint32`:
  `version, command, outsize, insize, result` (20 bytes), then `outsize` bytes
  request, then response data at offset 20 (`insize` bytes). `result==0` is EC
  success. The chardev adds the EC's command offset automatically.

Command constants (`include/linux/platform_data/cros_ec_commands.h`):

- `EC_CMD_CHARGE_CONTROL = 0x0096`, use **version 3**
- `EC_CMD_GET_CMD_VERSIONS = 0x0008`, version 0, request `u8 cmd=0x96`,
  response `u32 version_mask`; require `version_mask & BIT(3)`
- modes: `NORMAL=0`, `IDLE=1`, `DISCHARGE=2`

`struct ec_params_charge_control` (8 bytes, packed `<IBBbb`):
`mode u32` offset 0, `cmd u8` offset 4 (`SET=0`, `GET=1`), `flags u8` offset 5
(0), `sustain_soc.lower i8` offset 6, `upper i8` offset 7.

`struct ec_response_charge_control` (8 bytes, packed `<IbbBB`):
`mode u32` offset 0, `lower i8` offset 4, `upper i8` offset 5, `flags u8`
offset 6, `reserved u8` offset 7.

Semantics:
- **Sustainer on:** `SET mode=NORMAL, cmd=0, flags=0, lower=L, upper=U`, where
  `0 <= L <= U <= 100`. Tested `80/80`, `75/80` and service default `78/82`.
- **Sustainer off (normal 100% charging):** `SET mode=NORMAL, cmd=0, lower=-1,
  upper=-1`.
- **GET:** `SET/GET cmd=1` with `mode=0, lower=0, upper=0`; response describes
  current state. While sustaining at the upper threshold (or bleeding down),
  the EC may report `mode=IDLE`/`DISCHARGE` with the valid `lower/upper` range
  still present; treat that as active sustainer, not a manual mode request.
- Explicit `IDLE`/`DISCHARGE` requires `lower=-1, upper=-1` and disables the
  sustainer; tested `IDLE` (mode=1) stops charging with battery current 0 uA
  while AC powers the system.
- Thresholds are signed bytes; `-1/-1` is the disable sentinel.

Distro-switch checklist:
1. Ensure kernel has `CONFIG_CROS_EC_CHARDEV=y` and `/dev/cros_ec` exists
   (`crw------- root root`). No driver patch required.
2. Install `ec_charge.py` (Python 3 stdlib only) and config; adjust paths if
   desired. For non-systemd init, run `ec_charge.py apply --config ...` as root
   once at boot after `/dev/cros_ec` appears (script itself waits up to 30 s).
3. Verify `navi-battery-status`/`ec_charge.py get` shows expected
   `lower/upper`; verify `/sys/class/power_supply/sbs-*` capacity stops near
   the upper threshold with `status=Not charging`, current ~0 uA on AC.
4. Do not attempt to use mainline `cros_charge-control` sysfs on ARM64 unless
   it is ported off the ACPI-battery hook (optional future work).

## Passthrough / run-on-AC charging (tested)

If by passthrough/bypass you mean running from AC without charging the battery:
**yes, via EC charge-control idle/sustainer.** Tested `ec_charge.py idle`
(`mode=IDLE, lower=-1, upper=-1`) while AC connected: battery `status=Not
charging`, `current_now=0 uA` for 10 s, AC online; restoring a sustainer
(`80/80`) resumed `Charging` (~5.5 A). A sustainer does the same at its upper
threshold (observed with `80/80` at displayed 78%: EC `mode=IDLE lower=80
upper=80`, battery `Not charging`, 0 uA on AC).

Caveats: this stops battery charging and runs the system from the adapter while
the battery remains connected; if system load exceeds adapter capacity the EC/
charger may let the battery supplement. There is no documented EC command here
for physically isolating/disconnecting the battery (true battery-removal
bypass), and we did not test heavy-load sharing or battery removal. USB-C PD
power passthrough to peripherals is a separate feature.

## Evidence / logs

- `work/logs-wip93-fresh-validation/notes.md` — full wip93 fresh-flash test.
- `work/logs-wip93-fresh-validation/ec-charge-probe.txt`,
  `ec-charge-probe-corrected.txt` — features, v2/v3 mask, GET 80/80, SET
  75/80, restore.
- `work/logs-wip93-fresh-validation/ec-charge-probe.txt` — 58/58 sustainer
  test: EC entered `mode=DISCHARGE`, battery Discharging (-0.54 A) on AC;
  restore 80/80 -> Charging (~5.7 A).
- `work/logs-wip93-fresh-validation/passthrough-idle-test.txt` — IDLE mode
  battery 0 uA on AC; restore charging.
- `work/logs-wip95-base-refresh/notes.md` — refreshed base snapshot/base/wip95
  image including battery service default 78/82, media tools, VCP rootfs
  firmware + desktop login stack; full-flash validated 2026-12-26 (logs
  `work/logs-wip95-fullflash-validation/notes.md`).
- `work/logs-wip94-base-refresh/notes.md` — earlier refresh without desktop
  login, superseded by wip95 before flashing.
- `work/logs-wip93-fresh-validation/battery-service-test.txt`,
  `provision-battery-service.txt`, `battery-service-reboot.txt` — service
  install/enable, 75/80 test, ENABLED=0 no-op test, restore, reboot
  auto-start (active/exited, 0 failed units), at-threshold IDLE hold.
- Repo scripts: `work/rootfs-provision/files/usr/local/lib/navi-battery/ec_charge.py`,
  `work/media-tests/ec_charge_probe.py`, `work/media-tests/ec_charge_control.py`.

## User-facing configurability (in Arch image; live-validated 2026-12-31)

The charge limit is now user-changeable without editing the config file or
restarting the service:

- **KDE System Settings module** `kcm_navi_battery` ("Battery Charge Limit"):
  shows battery/AC/EC state, enable/disable checkbox, lower/upper threshold
  spinboxes (validated `0 <= lower <= upper <= 100`), Defaults button
  (78/82, enabled), and applies via `ec_charge.py configure` on Apply/OK.
  Source: `arch-navi/kde-kcm/navi-battery-kcm/`; desktop entry:
  `arch-navi/overlay/files/usr/share/applications/kcm_navi_battery.desktop`;
  built by `arch-navi/tools/build-navi-battery-kcm.sh` (called from
  `apply-arch-overlay.sh`). Status refresh runs unprivileged (`power` group
  read via udev rule); Apply uses `pkexec` polkit authentication — no
  passwordless sudo. Offline validation: host x86_64 build lists and passes
  `kcmshell6 --smoke-test`, aarch64 cross-build verified as ELF, built into the
  Arch image; live KDE/EC validation passed 2026-12-31 (unprivileged status +
  polkit/pkexec enable/disable Apply).
- **CLI**: `pkexec ec_charge.py configure --enabled 1 --lower 78 --upper 82`
  (or `--enabled 0`; root/sudo also works) validates thresholds, atomically
  writes `/etc/navi/battery-charge-limit.conf` with 0644 root ownership, and
  applies to the EC immediately (or `--no-apply` to write config only).
  `status --json` returns machine-readable EC/battery/AC/config state and is
  readable by the `power` group via `/dev/cros_ec` read-only access.
- **Unit tests**: `python3 arch-navi/userspace/tests/test_ec_charge.py`
  (config parsing/validation, atomic write, CLI `configure --no-apply`,
  `status_json` shape; no hardware needed).
- The helper stays independent of systemd/KDE for non-systemd distros; only
  the KCM UI is KDE-specific.

Default update (2026-12-26): config default changed from `80/80` to `78/82`
(max 82%, min 78%) per user preference; tested live on wip93
(`work/logs-wip93-fresh-validation/battery-defaults-78-82.txt`): service
applied `lower=78 upper=82`, battery resumed charging at 78% (~2.3 A).
