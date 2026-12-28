# Navi Arch Linux ARM + KDE Plasma image

Status: **latest image built and offline-verified 2026-12-28 (sha256
`cd3816a6...`)** with kernel #56 / 28-commit branch including the #28 VCP
suspend/resume register-offset fix. **Awaiting reflash/hardware validation.**
The previous cleanup rebuild (`c8381f47...`, kernel #53) was hardware-validated
2026-12-27 (FUSE/CUSE/overlayfs built-in + modules-load masks, 0 failed system
units, `/dev/fuse`, portal `fuse.portal` mount, Plasma Wayland + Xwayland,
`navi-smoke` FAIL=0/WARN=0) and on SanDisk 3.2Gen1 2026-12-28; it is archived
under `work/archive/navi-arch-c8381f47/`. The prior `3a4ba671...` build
validated first boot/Plasma/Xwayland/camera/JPEG/VCP/network/audio defaults/
grow-rootfs/idle s2idle. Debian wip95 remains the known-good Debian fallback in
the parent `work/` tree.

## Artifacts (current build)

Manifest: `arch-navi/arch-rootfs/navi-arch-manifest.env`

- Flashable full disk image:
  `arch-navi/arch-rootfs/navi-arch-kde.img` — see manifest (`IMAGE_SHA256`);
  current: 5,555,355,136 B, sha256
  `cd3816a68272d84e90e9f24caecb576156a8b87aaa5d9b809f90129d2442d6a3`
- Rootfs btrfs image: `arch-navi/arch-rootfs/navi-arch-rootfs.btrfs`
  sha256 `f852c0715f6856194797f084e6a106958d2bbe1c00ed18557ce494837b0a0f56`
  (4,744,806,400 B; btrfs zstd:3; `btrfs check` clean)
- `arch-navi/boot/navi-arch.kpart` sha256
  `6b90cd67c3e4c8fec2420b79a8e4b81d182ab6a58368adb8532f6700bafdbce0`
  (20,451,328 B; kernel #56 / #28 VCP fix + Arch cmdline + debug initrd)
- `arch-navi/boot/bootpart-arch.img` sha256
  `356134fc53aee4f04bf865c124aafe163bf15c24bb126b455be8e5bf364f8676`
  (clean 512 MiB ext4 label `bootpart`; Image/initrd/kpart/dtbs/cmdline)
- Manifest/checksums: `navi-arch-manifest.env`,
  `navi-arch-kde.img.sha256`, `navi-arch-rootfs.btrfs.sha256`
- Rootfs package manifests: `arch-navi/arch-rootfs/packages.txt` (exact
  versions), `packages-explicit.txt`; cached tarball
  `arch-navi/arch-rootfs/cache/ArchLinuxARM-aarch64-latest.tar.gz` + `.sha256`.

## Build / rebuild (self-contained, no parent `work/` dependency)

```bash
cd /path/to/navi_linux

# Rebuild rootfs image + kpart + bootpart + full disk image from current rootfs tree,
# re-applying canonical overlay/firmware, cleaning transient files, checking config:
./arch-navi/arch-rootfs/build-arch-image.sh

# Optional: full fresh rootfs bootstrap from cached ALARM tarball + package list:
./arch-navi/arch-rootfs/bootstrap-arch-rootfs.sh --out /tmp/arch-rootfs.new
./arch-navi/arch-rootfs/build-arch-image.sh --rootfs /tmp/arch-rootfs.new --skip-overlay
# Note: full bootstrap downloads/installs ~1,200 rolling ALARM packages
# (KDE Gear etc.) and can take >10 min; if a mirror times out/404s after a
# long pause, clean the output dir and rerun. It was exercised through keyring,
# package download/install and chroot setup during this audit, but a complete
# end-to-end run was interrupted by a slow mirror; the checked-in rootfs tree
# and `build-arch-image.sh` produced the verified image above.

# Offline verification (artifacts, btrfs, kpart, bootpart, config assertion,
# kernel/patch sync, rootfs chroot services, firmware sync, docs checks):
./arch-navi/tools/preflight-arch.sh
```

`build-arch-image.sh` steps: assert required kernel drivers built-in → apply
`overlay/files` + `overlay/private` + firmware → clean temp/state (never bakes
`/dev` bind placeholders) → `mkfs.btrfs --shrink` → rebuild debug initrd/kpart
with `futility` devkeys → fresh `mkfs.ext4 -d` bootpart → fresh GPT disk image
from scratch (`sgdisk`; KernelA/B 128 MiB, bootpart 512 MiB, rootfs partition;
ChromeOS vboot GPT attributes applied via `cgpt`: KernelA priority=10/tries=2/
successful, KernelB priority=15/tries=1, bootpart legacy_boot) → write
manifest/checksums. Preflight/verify now assert these attributes too (without
them depthcharge reports "no valid image found").

**Kernel modules policy:** `kernel.config-wip95` has `CONFIG_MODULES=y` with
~1,080 `=m` symbols, but the Arch image ships no module tree. All
Navi-required drivers are asserted `=y` by
`arch-navi/tools/check-navi-config.sh` (**100 symbols**, including the cleanup
`CONFIG_FUSE_FS=y`, `CONFIG_CUSE=y`, `CONFIG_OVERLAY_FS=y`). If any required
driver becomes modular or an out-of-tree module is needed, build/install
modules and extend the initramfs before use; do not silently rely on
`modprobe`.

## What is installed

- Arch Linux ARM aarch64 base updated at build time; **KDE Plasma 6.8.4 /
  KDE Gear 26.08** (`plasma-meta`, `kde-applications-meta`), Firefox,
  Mesa/Xwayland, PipeWire/WirePlumber, NetworkManager, OpenSSH, BlueZ,
  `btrfs-progs`.
- Login: KDE **`plasmalogin`** (`plasma-login-manager`) enabled as
  display-manager; default `graphical.target`; `getty@tty1` disabled; SDDM
  removed. Wayland session `/usr/share/wayland-sessions/plasma.desktop`.
- Services enabled: `plasmalogin`, `NetworkManager`, `sshd`, `sshdgenkeys`,
  `bluetooth`, `navi-audio-init`, `navi-battery-charge-limit`,
  `navi-grow-rootfs`. `systemd-networkd` + wait-online are **disabled**
  (NetworkManager is the sole network manager; resolved kept). `navi-grow-rootfs`
  grows the 4.4 GiB btrfs rootfs to the post-flash USB partition size at boot.
- Canonical Navi overlay `arch-navi/overlay/files/`:
  - audio VPD/safe-default boot service + status + Python ALSA helper, UCM2
    Navi profile + `conf.d` symlinks (Speaker Digital Volume ceiling 160,
    DAC1 ceiling 60)
  - battery charge-limit service (`ec_charge.py`, default 78/82)
  - rootfs grow service, logind lid/suspend settings
    (`HandleLidSwitch=suspend`, docked ignore, 5 s holdoff), journald 100M cap
    + no-watchdog drop-in
  - configs: hostname `changeme`, `en_US.UTF-8`, `/etc/fstab`, static
    `/etc/resolv.conf` fallback, sudoers `90-navi-dev`
  - `navi-smoke` safe read-only on-device validation script
- Firmware from `arch-navi/firmware/lib/firmware/` installed to
  `/usr/lib/firmware/` and initrd: Mali, MT7925 WiFi/BT, TAS2563, VCP
  `mediatek/mt8196/vcp.img`, regulatory DB, rtl8153 dock firmware.
- Per-unit secrets in `arch-navi/overlay/private/`:
  - `/etc/NetworkManager/system-connections/wifi.nmconnection` (WiFi PSK)
  - `/home/linux/.ssh/authorized_keys`
- Users: `linux` (uid 1000, groups wheel/audio/video/render/storage/power/
  network/input), password `changeme`; root password `changeme`; passwordless
  sudo via `/etc/sudoers.d/90-navi-dev`. Hostname `changeme`.
- Generic state: `/var/lib/navi-audio` absent (per-unit VPD cache generated on
  first boot), `/etc/machine-id` empty, SSH host keys absent (generated first
  boot), pacman cache/tmp/journal cleaned. The current rootfs tree retains the
  earlier trimming of `/usr/share/doc`, `/usr/share/man` and non-English
  locales; a fresh `bootstrap-arch-rootfs.sh` keeps them (larger image).
  Package manifests record actual versions.

### Security / distribution warning

The default image is **personal**: it contains this unit's WiFi PSK, SSH
authorized key, default passwords and passwordless sudo. Do not distribute it.
For a sanitized rootfs use `NAVI_GENERIC=1 ./arch-navi/arch-rootfs/apply-arch-overlay.sh`
(or `./arch-navi/arch-rootfs/build-arch-image.sh --generic`), which omits
`overlay/private/` and locks root/linux passwords; then rebuild and review
before sharing.

### Intentionally not ported from Debian Sway setup

`greetd`/`tuigreet`/`navi-sway-session`/`sway.conf` (replaced by
plasmalogin/Plasma); `navi-net.sh`/`navi-udhcpc.sh` (NetworkManager handles
Ethernet/WiFi); `navi-input-actions` brightness/backlight daemon (Plasma/KWin
handles hotkeys; static binary remains reference in `userspace/`).

## Flash and verify

From the project host with the USB drive attached (this erases the USB):

```bash
cd /path/to/navi_linux
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS
sudo umount /dev/sdX?* 2>/dev/null || true

sudo arch-navi/tools/flash-navi-arch-image.sh /dev/sdX \
  arch-navi/arch-rootfs/navi-arch-kde.img

sudo arch-navi/tools/verify-navi-arch-usb.sh /dev/sdX
```

The flash script requires a whole unmounted `usb` disk, checks the image
sha256 against `navi-arch-manifest.env` (or `EXPECTED_SHA256`), writes the
image, verifies full readback, moves backup GPT, and grows partition 4 to the
device end. First boot mounts `rootpart`/`bootpart` by label and
`navi-grow-rootfs.service` expands the btrfs filesystem.

## Cleanup rebuild 2026-12-27 (hardware-validated 2026-12-27)

- Kernel config changes (no kernel source patch): `CONFIG_FUSE_FS=y`,
  `CONFIG_CUSE=y`, `CONFIG_OVERLAY_FS=y` (were `=m` with no module tree; this
  is why `/dev/fuse` was absent and `xdg-document-portal` failed). Rebuilt
  wip95 `Image-wip95`/kpart; config assertion now requires 100 built-ins.
- Canonical overlay masks Arch package modules-load drop-ins that request
  absent modules: `/etc/modules-load.d/{bluez.conf,i2c-tools.conf,ddcutil.conf}`
  are symlinks to `/dev/null` (`crypto_user`, `i2c-dev`; `i2c-dev` is already
  built-in). Should silence boot `systemd-modules-load` errors.
- Discover: Flatpak backend plugin is present and Flatpak is installed;
  PackageKit backend (`packagekit-qt6`) is intentionally not installed because
  Arch warns against using it to manage system packages (use pacman). During
  live testing Discover pulled `flathub` AppStream metadata; verify Discover
  UI after reflash.
- Preflight verifies the modules-load masks and built-in config assertion;
  image was rebuilt and hashes/manifest updated.
- **Reflash hardware validation (kernel #53, 2026-12-27, logs
  `arch-navi/logs/arch-cleanup-validation/`):** `uname` build #53; 0 failed
  system units; grow-rootfs 28.1 GiB; `/dev/fuse` (10:229) present; `fuse`,
  `fuseblk`, `overlay` in `/proc/filesystems`; `xdg-document-portal` active
  with `fusermount3` mounting `fuse.portal` at `/run/user/1000/doc`; user
  manager has 0 failed units; `systemd-modules-load` exited 0 with no
  `Failed to find module` / `crypto_user` failures (masked drop-ins in place);
  `navi-smoke` FAIL=0/WARN=0; Plasma Wayland + Xwayland active; SSH/WiFi work.
- **SanDisk 3.2Gen1 flash validation (2026-12-28):** booted from SanDisk
  (113.9 GiB btrfs); I/O pressure fell from ~97% on old DataTraveler to
  ~0.6% full; 0 D-state processes; load ~0.1. Manual RTC-wake suspend/resume
  passed: `suspend_stats success=1 fail=0` (all failure counters 0),
  `Filesystems sync: 0.549 seconds` (vs 61 s under old flash I/O storm),
  `LockedHint=yes` on resume, 0 failed system/user units, WiFi reconnected,
  xdg-document-portal still active with fuse.portal mount, VCP running,
  audio guardrails unchanged (Speaker 160 / DAC1 0), and post-resume camera
  capture passed on dynamically detected UVC node (`/dev/video5`, 20,117 B
  valid 1280×720 JPEG). VCP suspend timeout warning fixed by kernel #28 (now included in latest image cd3816a6; reflash pending).
  Logs `arch-navi/logs/arch-cleanup-validation/suspend-sandisk.txt` and
  `sandisk-boot.txt`.
  Camera capture **verified on `/dev/video4`** (46,789 B valid 1280×720 MJPEG
  JPEG via `v4l2-ctl`). Node numbering changed on this boot due probe order:
  UVC capture `/dev/video4`, metadata `/dev/video5`; mtk-mdp3 `/dev/video6`
  (prior build had UVC capture `/dev/video5`, metadata `/dev/video6`, mdp3
  `/dev/video4`). Identify capture node by `v4l2-ctl --list-devices` name/caps,
  not a fixed number; initial `video5` attempt was on the metadata node and
  timed out harmlessly.
  Remaining observations: `plasma-discover` still logs "Didn't find any Discover
  backend!" at startup although `flatpak remotes` lists `flathub system` and
  the Flatpak backend plugin is installed (PackageKit intentionally not
  installed; verify Discover UI); portal registration warnings still occur
  (23 lines at boot, benign).
- Not changed by image cleanup (tracked separately): one DRM vblank timeout
  warning during pre-suspend display blank; occasional `pam_lastlog2` SQLite
  "database is locked" under concurrent SSH sessions (USB-btrfs/wtmpdb);
  known TAS/VCP benign messages; audio production-release gates remain deferred.

## Validation status / hardware validation 2026-12-27

Offline preflight passes: artifact hashes/sizes, btrfs check, kpart vboot
verify, bootpart e2fsck, image embedded payload hashes, ChromeOS GPT vboot
attributes, firmware sync across canonical/initrd/rootfs, kernel config
assertions and 27-commit tree/patch sync, rootfs chroot service/config checks,
docs checks.

**Hardware validation passed 2026-12-27** (logs in
`arch-navi/logs/arch-first-boot-validation/`):
- SSH reachable at `<device-ip>`; Arch Linux ARM, kernel
  `7.3.0-rc5-next-20260928+`; 0 failed system units.
- `navi-grow-rootfs` succeeded: btrfs grew to 28.14 GiB (~24.7 GiB free);
  `/boot` ext4 mounted.
- NetworkManager active; systemd-networkd disabled; WiFi `T` connected.
- `plasmalogin` active; user login `linux`/`changeme` → native Plasma Wayland
  session (`Desktop=KDE`, `Type=wayland`), plasmashell/KWin/ksmserver/kded6/
  polkit/powerdevil/portals running; eDP-1 1920×1200@60, scale 1.3.
- Xwayland verified (`DISPLAY=:0 xdpyinfo` → X.Org 26.1, 1920×1200).
- Audio: `navi-audio-init` `mode=per-unit-vpd`, `source=chromeos-vpd`, cache
  created; PipeWire default sink internal speakers at software volume 0.40,
  default source internal mic; hardware guardrails Speaker Digital Volume 160
  / DAC1 0 (no playback performed; audio gates remain deferred).
- Battery service active: EC `mode=0 lower=78 upper=82`, battery reporting
  works; camera UVC 1280×720 MJPEG capture works (87 KB valid JPEG); VCP
  running; JPEG hardware encode GStreamer smoke passed; `/dev/cros_fp` and
  `/dev/cros_ec` present; EC light sensor works; Bluetooth `hci0` powered.
- **Automatic idle s2idle:** screen locked ~18:11 UTC, powerdevil suspended at
  18:16:36 UTC, resumed 19:50:01 UTC (~1 h 33 min); `suspend_stats success=1,
  fail=0`, all failure counters 0. Post-resume `navi-smoke` FAIL=0/WARN=0,
  WiFi/audio/battery/VCP/camera devices preserved; battery went 79% → 69% on
  battery (AC offline).
- Lockscreen after resume: `kscreenlocker_greet` logged "Worker did not
  terminate in time, killing it" on resume, but the user confirmed a password
  was required and unlock succeeded; no unattended-unlock problem observed
  (warning is diagnostic/benign).
- Recorded caveats from the validated build: `xdg-document-portal.service`
  failed because `/dev/fuse` was absent (addressed by the built-in FUSE/CUSE/
  overlayfs cleanup rebuild; reflash validation confirmed fixed).
  `systemd-modules-load` warnings for `crypto_user`/`i2c_dev` are fixed by the
  cleanup masks (reflash validation clean). Discover still logs "Didn't find
  any Discover backend!" at startup while `flathub system` remote exists and
  the Flatpak backend plugin is installed (PackageKit not installed by design;
  verify Discover UI). Portal registration warnings remain (benign). Known
  benign TAS/mtk-vcodec/VCP-suspend-timeout messages; one DRM vblank timeout
  warning during pre-suspend display blank.

If invalid VPD/audio cache appears, check `navi-audio-status` reports
`safe-defaults` and muted/off defaults; do not raise gain.
