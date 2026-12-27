# Navi Arch Linux ARM + KDE Plasma image

Status: **built and offline-verified 2026-12-27; NOT YET HARDWARE-BOOTED.**
Debian wip95 remains the known-good fallback in the parent `work/` tree.

## Artifacts (current build)

Manifest: `arch-navi/arch-rootfs/navi-arch-manifest.env`

- Flashable full disk image:
  `arch-navi/arch-rootfs/navi-arch-kde.img` — see manifest (`IMAGE_SHA256`);
  current: 5,555,355,136 B, sha256
  `3a4ba671071b3f38e276a00863f1c75a53d7e95257dfcd9e21e745eb3f963cfa`
- Rootfs btrfs image: `arch-navi/arch-rootfs/navi-arch-rootfs.btrfs`
  sha256 `6ff7f7540187049ceb7bf9632719e5c115d6b8dfdc9061ca44dc5c8e1089c0a5`
  (4,744,806,400 B; btrfs zstd:3; `btrfs check` clean)
- `arch-navi/boot/navi-arch.kpart` sha256
  `e8ece51048cbbe70e95f8f354df0c82354eac4e6864cb95707205b316c24c014`
  (wip95 kernel Image + Arch graphical-target cmdline + debug initrd)
- `arch-navi/boot/bootpart-arch.img` sha256
  `20078893491e43270ee75119b10508aea21d9543952f8a24e8afd6e7bf1682ea`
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
~1,083 `=m` symbols, but the Arch image ships no module tree. All
Navi-required drivers are asserted `=y` by
`arch-navi/tools/check-navi-config.sh` (97 symbols). If any required driver
becomes modular or an out-of-tree module is needed, build/install modules and
extend the initramfs before use; do not silently rely on `modprobe`.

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

## Validation status / first-boot checklist

Offline preflight passes: artifact hashes/sizes, btrfs check, kpart vboot
verify, bootpart e2fsck, image embedded payload hashes, firmware sync across
canonical/initrd/rootfs, kernel config assertions and 27-commit tree/patch
sync, rootfs chroot service/config checks, docs checks.

**Hardware boot not yet validated.** First boot should verify:
- 0 failed systemd units; `navi-grow-rootfs` expanded `/` to full partition;
  `systemd-networkd` inactive; NetworkManager active
- `plasmalogin` login screen on eDP; login `linux`/`changeme` → Plasma Wayland
  + KWin (and Xwayland apps)
- WiFi via NetworkManager profile; SSH; Bluetooth
- `navi-smoke` (safe, read-only); optionally `navi-smoke --suspend`
- audio: `navi-audio-status`, PipeWire sinks/sources, UCM ceilings preserved
  (never raise volume without explicit approval; audio production gates remain
  deferred)
- battery: `navi-battery-status` shows 78/82 history/EC state
- camera `/dev/video*`, media codecs/VCP, raw `/dev/cros_fp`, EC ALS
- first-boot VPD cache created, second boot uses cache.

If invalid VPD/audio cache appears, check `navi-audio-status` reports
`safe-defaults` and muted/off defaults; do not raise gain.
