# Navi Arch Linux ARM + KDE Plasma image

Status: **device currently runs an internal-UFS install of this Arch + KDE
system, freshly installed from the live USB installer on stock ChromeOS
(validated 2027-01-02; live image `49ab77b7...`, target rootfs `1dc8a11b...`,
kernel build #60 / 31 commits).** The full disk image `424c0400...` remains
the validated **USB recovery image** (built 2026-12-31 21:09 UTC;
offline-verified) — adds **SDDM 0.21** login with password/fingerprint PAM
(including the trailing `pam_permit` auth fix) on top of kernel build #60 /
31-commit branch including #28 VCP
suspend/resume register-offset fix, #29 EXDMA layer runtime-PM fix, #30 Rauru
I2S3 off-state bias DT fix (pre-existing base-DT R1/R0 bug; DTBs unchanged),
#31 lazy CMDQ slot allocation (fixes external hardware-cursor artifact), plus
config-only `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y` (102 built-in
symbols), battery charge-limit KDE KCM/CLI (udev `power`-group read-only EC
access; Apply via `pkexec` polkit auth, no passwordless sudo), and the
fingerprint stack (`fprintd` 1.94.5 + local `libfprint-crfpmoc` 1.94.100-1 with
the `crfpmoc` MOC driver for `/dev/cros_fp`, no state/key baked in).
It bakes the validated DP/ANX7625 audio UCM + WirePlumber `S24_32LE` rule, DTB
#30, Vulkan packages (`vulkan-panfrost` 1:26.3.3-1 +
`vulkan-mesa-implicit-layers` 1:26.3.3-1, ICD `panfrost_icd.json`) on top of
display #29. **Live SDDM/password/fingerprint + KScreenLocker validation
passed on device 2026-12-31** (the PAM fix was applied live on the flashed
`d0e54424...` image and is baked into this `424c0400...` rebuild):
  - KDE System Settings fingerprint enrollment succeeded (`right-middle-finger`)
  - SDDM password login works and KWallet gets the password token
  - SDDM fingerprint login works: submit empty password (Enter), wait for
    “Place your right middle finger on the fingerprint reader”, then scan;
    greeter appears busy while `pam_fprintd` waits; KWallet stays locked on
    fingerprint-only login
  - KScreenLocker Meta+L fingerprint unlock works
  - Enrollment is finicky (good captures only advance; low coverage or
    IMMOBILE retries are silent in the KCM dialog; press flat/firm, lift, pause
    and retry); kscreenlocker immediate-tap worker-start race remains.
  Clean flash of `424c0400...` was validated on device 2027-01-01 (SDDM
  password + fingerprint login, fingerprint enrollment, KScreenLocker Meta+L
  unlock). Earlier `e480f9e3...` was live-validated 2026-12-31 for KDE fingerprint /
KScreenLocker; `0d9f019d...` for battery KCM; `91607fc7...`
(kernel build #60, same display/audio/
Vulkan/display stack) booted cleanly and was validated live 2026-12-29: 0
failed units; #31 external hardware cursor artifact gone (events `0x57`
internal / `0x58` external); #30 pinctrl warning absent and post-playback
clean; `vulkaninfo` sees Mali-G925-Immortalis MC11 / panvk and `vkcube --c 180`
rc=0; 3/3 RTC s2idle cycles (`success=3 fail=0`); clamshell 4 lid cycles with
only the known cosmetic `vblank wait timed out on crtc 0` on internal disable,
0 SMMU faults. Logs `arch-navi/logs/autonomous-20261229/` and
`arch-navi/logs/display-artifact-20261229/`. Earlier `83ef5209...` (kernel #58/30
commits; DP audio + DTB #30 + Vulkan) booted 2026-12-29 and exposed the
external hardware-cursor artifact fixed by #31; `e33431b0...` live validation
covered #29 hardware-cursor plug/unplug and DP audio; both plus
`ac944bf2...`, `20d71ad5...`, `95227762...`, `9ca0e2fa...`, `cd3816a6...`,
`c8381f47...` are archived under `work/archive/` (metadata-only after the
2026-12-31 cleanup). Newer archived builds: `d0e54424...` (first SDDM image,
live PAM fix verified), `e480f9e3...` (fingerprint/KDE), and `80fc2c43...`.
Debian wip95 remains the known-good Debian fallback (reference frozen) in
`work/navi-debian-wip95.img`.

## Artifacts (current build)

Manifest: `arch-navi/arch-rootfs/navi-arch-manifest.env`

- Flashable full disk image:
  `arch-navi/arch-rootfs/navi-arch-kde.img` — 5,572,132,352 B, sha256
  `424c04006b7bef1230d2e4d97079ae852384f5b153e8acec2cdf318f0f7c3ed2`
- Rootfs btrfs image: `arch-navi/arch-rootfs/navi-arch-rootfs.btrfs`
  sha256 `0c8f9ee9c552b5a849a4f4da68c646e19cbf9ad0c4edb3a66139ff296fb36c21`
  (4,761,583,616 B; btrfs zstd:3; `btrfs check` clean)
- `arch-navi/boot/navi-arch.kpart` sha256
  `47dd37b181d2919b90bca0497311d13c78c5ad74309ee94b0b53595480c13e42`
  (20,021,248 B; kernel build #60 / #28 VCP fix + #29 EXDMA runtime PM +
  #30 Rauru I2S3 bias DTB + #31 lazy CMDQ slot fix + `BT_RFCOMM=y`/
  `INPUT_UINPUT=y` config + Arch cmdline + debug initrd)
- `arch-navi/boot/bootpart-arch.img` sha256
  `348312626d8b8297eb87220c8fad34e966a0e0eaf7d31370b8f3445efd628894`
  (clean 512 MiB ext4 label `bootpart`; Image/initrd/kpart/dtbs/cmdline)
- Kernel `arch-navi/boot/Image-wip95` sha256
  `593a34931c828873008f694091fb20ee8df96f8f2f2f3341b2e247b94e269123`
  (kernel build #60, 31 commits; Image rebuilt with #31 lazy CMDQ slot fix;
  dtbs include #30 I2S3 off-state bias fix)
- Manifest/checksums: `navi-arch-manifest.env`,
  `navi-arch-kde.img.sha256`, `navi-arch-rootfs.btrfs.sha256`
- Rootfs package manifests: `arch-navi/arch-rootfs/packages.txt` (exact
  versions), `packages-explicit.txt`; cached tarball
  `arch-navi/arch-rootfs/cache/ArchLinuxARM-aarch64-latest.tar.gz` + `.sha256`.
- Previous image archives: `work/archive/navi-arch-d0e54424/` (first SDDM
  build, live PAM fix verified on device), `work/archive/navi-arch-80fc2c43/` (first SDDM
  build, superseded after rebuilding stripped `libfprint-crfpmoc` through the
  reproducible rootfs package builder), `work/archive/navi-arch-e480f9e3/`
  (fingerprint stack live-validated 2026-12-31, archived before the SDDM
  rebuild),
  `work/archive/navi-arch-0d9f019d/` (battery KCM/CLI live-validated
  2026-12-31, archived before the fingerprint-stack rebuild), `work/archive/navi-arch-91607fc7/` (kernel #60/31 commits;
  live-validated 2026-12-29), `work/archive/navi-arch-e33431b0/` (kernel build
  #58/#29; display #29 + live DP audio validation),
  `work/archive/navi-arch-83ef5209/` (kernel #58/30 commits; DP audio + DTB #30
  + Vulkan; booted 2026-12-29, exposed external cursor artifact fixed by #31),
  `work/archive/navi-arch-ac944bf2/` (first #31 build; black-screened from
  NULL `client->chan`, superseded by `91607fc7...`),
  `work/archive/navi-arch-20d71ad5/` (DP audio overlay before DTB #30),
  `work/archive/navi-arch-95227762/` (DP audio + DTB #30 before Vulkan bake),
  `work/archive/navi-arch-9ca0e2fa/`
  (kernel build #57, #28; audio/BT/Vulkan validation),
  `work/archive/navi-arch-cd3816a6/` (kernel build #56, #28),
  `work/archive/navi-arch-c8381f47/` (kernel #53).
  **Cleanup 2026-12-31:** full image/rootfs/boot binaries in the older
  `work/archive/navi-arch-*` directories were pruned; only their
  `SHA256SUMS`/manifests and `PRUNED.txt` metadata remain. The flashable
  current image lives in `arch-navi/arch-rootfs/navi-arch-kde.img`; the
  validated Debian fallback remains `work/navi-debian-wip95.img`.

## Build / rebuild (self-contained, no parent `work/` dependency)

```bash
# From the repository root:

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

# Kernel metadata helpers: kernel-release/kernel-baseline drive build/check
# checks; refresh regenerates patch series + diff metadata; update-usb-kernel
# provides backed-up KernelA/B + bootpart updates/rollback for USB/image files
# (refuses internal disks; tested on an image copy, not yet live USB hardware):
./arch-navi/tools/refresh-kernel-metadata.sh
./arch-navi/tools/update-usb-kernel.sh --help
```

Local-only/non-redistributed inputs are documented with download links and
hashes in [ASSETS.md](ASSETS.md): firmware blobs, TI TAS2563 firmware, and the
Debian reference helper binary are gitignored and not in history. The vboot
`bootloader.bin` is a generated 4096-byte zero stub, and the initrd static
`busybox` is copied from the bootstrapped rootfs; neither needs a manual
download. Build the kernel from the tracked patch series with
`arch-navi/tools/build-kernel.sh`. See `.env.example` and `BUILDING.md`. The
battery KCM plugin is built from tracked source during overlay apply; the
build host needs `clang++`, lld, and a Qt6 `moc` (`/usr/lib/qt6/moc`), using
the rootfs tree's aarch64 headers/libs as sysroot.

`build-arch-image.sh` steps: assert required kernel drivers built-in → apply
`arch-navi/overlay/files` + `arch-navi/overlay/private` + firmware → clean temp/state (never bakes
`/dev` bind placeholders) → `mkfs.btrfs --shrink` → copy rootfs static
`busybox` + firmware into initrd and generate/bootstrap the 4 KiB zero
`bootloader.bin` if absent → rebuild debug initrd/kpart
with `futility` devkeys → fresh `mkfs.ext4 -d` bootpart → fresh GPT disk image
from scratch (`sgdisk`; KernelA/B 128 MiB, bootpart 512 MiB, rootfs partition;
ChromeOS vboot GPT attributes applied via `cgpt`: KernelA priority=10/tries=2/
successful, KernelB priority=15/tries=1, bootpart legacy_boot) → write
manifest/checksums. Preflight/verify now assert these attributes too (without
them depthcharge reports "no valid image found").

**Kernel modules policy:** `kernel.config-wip95` has `CONFIG_MODULES=y` with
~1,080 `=m` symbols, but the Arch image ships no module tree. All
Navi-required drivers are asserted `=y` by
`arch-navi/tools/check-navi-config.sh` (**102 symbols**, including the cleanup
`CONFIG_FUSE_FS=y`, `CONFIG_CUSE=y`, `CONFIG_OVERLAY_FS=y` and the 2026-12-28
BT/audio enablements `CONFIG_BT_RFCOMM=y`, `CONFIG_INPUT_UINPUT=y`; these were
`=m` with no module tree, which blocked Bluetooth HFP/HSP and BlueZ AVRCP
`uinput`). `CONFIG_MODULES=y` remains set but no module tree ships; if a
required driver becomes modular, build it in or install/extend initramfs; do
not silently rely on `modprobe`.

## What is installed

- Arch Linux ARM aarch64 base updated at build time; **KDE Plasma 6.8.4 /
  KDE Gear 26.08** (`plasma-meta`, `kde-applications-meta`), Firefox,
  Mesa/Xwayland, PipeWire/WirePlumber, NetworkManager, OpenSSH, BlueZ,
  `btrfs-progs`.
- Login: **SDDM 0.21** with Breeze theme enabled as display-manager;
  default `graphical.target`; `getty@tty1` disabled; Plasma Login Manager
  (`plasmalogin`) remains installed but disabled. SDDM PAM
  (`/etc/pam.d/sddm`) supports password-first login (KWallet auto-unlock),
  or `pam_fprintd` when the empty password field is submitted (Enter),
  preserving password fallback. Plasma desktop sessions run Wayland via
  `/usr/share/wayland-sessions/plasma.desktop`.
- Services enabled: `sddm`, `NetworkManager`, `sshd`, `sshdgenkeys`,
  `bluetooth`, `navi-audio-init`, `navi-battery-charge-limit`,
  `navi-grow-rootfs`. `systemd-networkd` + wait-online are **disabled**
  (NetworkManager is the sole network manager; resolved kept). `navi-grow-rootfs`
  grows the 4.4 GiB btrfs rootfs to the post-flash USB partition size at boot.
- Canonical Navi overlay `arch-navi/overlay/files/`:
  - audio VPD/safe-default boot service + status + Python ALSA helper, UCM2
    Navi profile + `conf.d` symlinks (ChromeOS-parity ceilings: Speaker Digital
    Volume 231 / -6 dB, DAC1 127 / 0 dB, CBJ Boost 28 / +30 dB, STO1 ADC 24;
    stock PipeWire cubic curve, no extra service)
  - battery charge-limit service (`ec_charge.py`, default 78/82) + KDE
    System Settings module `kcm_navi_battery` (source under
    `arch-navi/kde-kcm/navi-battery-kcm/`, compiled at overlay-apply/image
    build time by `arch-navi/tools/build-navi-battery-kcm.sh` against the
    rootfs Qt6/KF6 headers/libs and installed as a separate plugin file;
    `ec_charge.py configure`/`status --json` CLI; status reads use the
    `power`-group `/dev/cros_ec` udev rule, Apply uses `pkexec` polkit auth so
    no passwordless sudo is needed; offline build/smoke tested, built into
    current image, live-validated 2026-12-31)
  - rootfs grow service, logind lid/suspend settings
    (`HandleLidSwitch=suspend`, docked ignore, 5 s holdoff), journald 100M cap
    + no-watchdog drop-in
  - `/etc/udev/rules.d/90-navi-cros-ec.rules` — `/dev/cros_ec` 0640
    group `power` for unprivileged battery status/KCM refresh
  - configs: hostname `changeme`, `en_US.UTF-8`, `/etc/fstab`, static
    `/etc/resolv.conf` fallback, sudoers `90-navi-dev`
  - `navi-smoke` safe read-only on-device validation script
- Firmware from the **local-only, gitignored** `arch-navi/firmware/lib/firmware/`
  installed to `/usr/lib/firmware/` and initrd: Mali, MT7925 WiFi/BT, TAS2563, VCP
  `mediatek/mt8196/vcp.img`, regulatory DB, rtl8153 dock firmware.
- Per-unit secrets in `arch-navi/overlay/private/`:
  - `/etc/NetworkManager/system-connections/*.nmconnection` (WiFi PSK)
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
`arch-navi/overlay/private/` and locks root/linux passwords; then rebuild and review
before sharing.

### Intentionally not ported from Debian Sway setup

`greetd`/`tuigreet`/`navi-sway-session`/`sway.conf` (replaced by
SDDM/Plasma); `navi-net.sh`/`navi-udhcpc.sh` (NetworkManager handles
Ethernet/WiFi); `navi-input-actions` brightness/backlight daemon (Plasma/KWin
handles hotkeys; the compiled helper is local-only/gitignored and not in repo
history — supply it locally if using the Debian reference provisioning).

## Flash and verify

From the project host with the USB drive attached (this erases the USB):

```bash
# From the repository root:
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

## Current internal-UFS install and live USB installer (validated 2027-01-02)

The device was restored to stock ChromeOS, developer mode enabled, then
installed from the live/installer USB image. Post-install state:

- `/` is internal `/dev/sda1` btrfs `navi-root` (230 GiB, ~227 GiB free),
  fstab mounts only `/`; cmdline has `root=LABEL=navi-root` and
  `systemd.gpt_auto=0` (no squashfs/overlay on the installed target).
- Internal `sda2` (`KERN-A`, priority 14 fallback) and `sda4` (`KERN-B`,
  priority 15 primary) contain the quiet signed UFS kpart `0c3848f3...`
  (20,021,248 B; attrs `GUID:49,50,51,56` / `GUID:48,49,50,51,56`; initial
  installer kpart was `ee674eb3...`). Quiet production cmdline
  (`console=tty1 loglevel=4`, no `console=ttyS0`/`earlycon`) cut systemd boot
  from 28.54s to **14.1s** (kernel ~11.9s + userspace ~2.2s; first boot also
  paid a one-time ~6s `ldconfig.service`). Remaining kernel time includes a
  ~5.8s silent `fw_devlink`/driver-link gap; `fw_devlink=off` was tested and
  caused a kernel panic, with vboot correctly falling back to the working
  slot (A/B fallback proven; test removed; both slots now quiet). Pre-update
  slots backed up under `/var/backups/navi-kernel-20270102-*`. ChromeOS
  `ROOT-A/B`, `MINIOS-A/B`, `OEM`, `POWERWASH-DATA`/`H-CROS-METADATA`,
  `EFI-SYSTEM`, and `RWFW-A/B` (the official recovery restore added
  sda13/sda14) are preserved.
- Installed-system audit passed: 0 failed units on fresh reboot,
  `navi-smoke FAIL=0`, no installer/live leftovers, fstab root-only, normal
  passworded wheel sudo (no NOPASSWD), root locked, `jason` uid 1000 active
  password, btrfs read-only scrub clean, Plasma Wayland + Xwayland, WiFi/NTP,
  audio cached per-unit VPD, Vulkan Mali-G925/panvk, Bluetooth, V4L2 nodes,
  `/dev/cros_ec`, `/dev/cros_fp`. Pre-install GPT + old kernel slots are in
  `/var/backups/navi-installer-20261224-123605/` in the target. Fresh-install
  suspend/clamshell/fingerprint/KScreenLocker validation is still pending;
  first boot had a transient `systemd-userdbd` worker-exec failure as NTP
  corrected the wrong RTC date, fixed by resetting/restarting the socket, with
  the next fresh reboot clean.
- `systemd.gpt_auto=0` is required: otherwise systemd-gpt-auto-generator tries
  to mount the 4K-sector internal `sda12` EFI-SYSTEM vfat at `/boot`, fails,
  and breaks `dbus-broker` mount namespaces (cascading NetworkManager/SDDM
  failure). `/boot` stays inside the rootfs; no bootpart is required.
- `hostname` CLI is not installed (`hostnamectl` works); minor minimal-base
  package choice. Battery KCM, fingerprint stack, audio UCM/VPD, Vulkan, SDDM
  and ChromeOS-parity UCM are baked from the same canonical overlay.
- Live installer image: `arch-navi/arch-rootfs/navi-live.img` sha256
  `49ab77b7ac423606067ec17e2ecd97f05ac830b4259b3df003c3c0159062a0ce`
  (7,737,441,792 B; manifest `navi-live-manifest.env`). GPT layout:
  `KernelA`/`KernelB` (live kpart `87f2bfb9...`, priority 15 /
  successful, cmdline `root=LABEL=navi-live rootfstype=squashfs
  systemd.gpt_auto=0`) and partition 3 `navi-live` ext4 media
  (`19020672...`) containing `live/rootfs.squashfs` (`3aacf3e1...`,
  2,292,326,400 B) and `target/rootfs.btrfs` (`1dc8a11b...`,
  4,761,583,616 B, generic btrfs label `navi-root`).
- Live boot: initrd mounts ext4 `LABEL=navi-live` read-only, loop-mounts the
  squashfs, overlays tmpfs, moves `/run` into the new root, and switches root.
  The live overlay autologins passwordless `linux` on Plasma, adds no
  autostart, and installs a desktop **Install Navi Linux** icon. The installer
  (`arch-navi/installer/navi-installer.cpp` Qt6 Widgets + `install-backend.py`)
  detects stock ChromeOS vs existing `navi-root`, writes the target btrfs to
  `sda1`, grows it, configures hostname/timezone/account/password/root lock/
  wheel sudo/subuid/subgid, copies live NM profiles, backs up old GPT/kernel
  slots to `/var/backups/navi-installer-*`, installs internal kpart to both
  `KERN-A/B`, and sets kernel attrs. Target build is done **before** the live
  overlay so no installer/live files or private secrets are installed;
  `mksquashfs` runs inside the mapped user namespace and `/home/linux`
  ownership is guarded (`1000:1000`).
- Production cmdlines: `navi-arch.cmdline`, `navi-arch-ufs.cmdline` and
  `navi-arch-live.cmdline` now use `console=tty1 loglevel=4` without
  `console=ttyS0`/`earlycon`; `navi-debug.cmdline`/`navi-kexec.cmdline` remain
  verbose for debugging. Next live USB rebuild picks up the quiet live
  cmdline; current live image `49ab77b7...` remains the validated artifact.
- Build/flash/verify: `build-live-image.sh` (requires host `mksquashfs` from
  `squashfs-tools`), `preflight-live.sh`, `flash-navi-live-image.sh`,
  `verify-navi-live-usb.sh`; backend unit tests
  `arch-navi/userspace/tests/test_install_backend.py` (15 tests, no root).
- Earlier bring-up history: a direct-UFS test reboot once selected original
  internal ChromeOS kernels with btrfs `sda1`, triggering ChromeOS repair;
  recovered by restoring btrfs `navi-root` and later validated the proper
  live-installer flow from restored stock ChromeOS. Original internal
  pre-install kernel/GPT backups remain under `work/ufs-backup/20270101-*`.
- Remaining: fresh-install suspend/clamshell/fingerprint validation and
  internal kernel/rootfs update/rollback tooling (`UPDATE_ROLLBACK_PLAN.md`);
  USB full recovery image `424c0400...` remains available.

## Cleanup rebuild 2026-12-27 (hardware-validated 2026-12-27)

- Kernel config changes (no kernel source patch): `CONFIG_FUSE_FS=y`,
  `CONFIG_CUSE=y`, `CONFIG_OVERLAY_FS=y` (were `=m` with no module tree; this
  is why `/dev/fuse` was absent and `xdg-document-portal` failed). Rebuilt
  wip95 `Image-wip95`/kpart; config assertion now requires 102 built-ins.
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
  audio guardrails at that time unchanged (Speaker 160 / DAC1 0; superseded
  2026-12-28 by 231/127), and post-resume camera
  capture passed on dynamically detected UVC node (`/dev/video5`, 20,117 B
  valid 1280×720 JPEG). VCP suspend timeout warning fixed by kernel #28
  (validated warning-free on cd3816a6 and #56/#57/#58; included in current
  image `91607fc7...` / kernel build #60).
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

## Audio / Bluetooth validation 2026-12-28 (images `cd3816a6` + `9ca0e2fa`; same config in `91607fc7` and current `0d9f019d`)

- **Current audio policy:** ChromeOS ROOT-A audio config extracted read-only:
  `/etc/cras/navi/sof-mt8196_tas2563_5682.card_settings` gives Speaker max
  -6 dB (raw 231) and Headphone simple-step 0.70 dB/% max 0 dB (raw DAC1 127);
  ChromeOS UCM sets `CBJ Boost Volume 28` (+30 dB) and `STO1 ADC Capture 24`.
  Our UCM adopts these ceilings; software default volume 0.40, stock PipeWire
  cubic curve with **no helper service** (user preference). 25% headphone
  tested/acceptable to user; speaker loudness confirmed much better.
- **Autonomous quiet validation** (`arch-navi/logs/audio-validation-20261228/`,
  `work/audio-validation-20261228/RESULTS.md`): boot 0 failed units, VPD
  per-unit/cache + safe-defaults regressions, CLI/desktop playback+capture
  (`pw-play`/`aplay`/`paplay`/`mpv`/`ffplay`/GStreamer), sample rates/channels,
  RTC s2idle cycles (`success` preserved, VCP warnings 0), ~4.5 min quiet loop.
  Findings: arbitrary clients can set software volume >100%; raw ALSA bypass
  exists; re-running `navi-audio-init` mid-session leaves UCM disabled until
  WirePlumber restart (boot order OK).
- **Physical wired validation:** headphone/jack/profile switch, headphone
  playback, headset-mic speech capture, s2idle with headset plugged, unplug
  restore, physical media keys (volume/mute/mic-mute); browser playback user
  confirmed on internal speakers, wired headphones, and Bluetooth.
  Headset-mic re-test with `CBJ Boost Volume 28`/`STO1 24` done on
  `9ca0e2fa...`: normal speech clean (0 clipped), first loud/close sample
  brief 0.007% peaks; retained gains.
- **Speaker protection stress test PASS (2026-12-28)** — logs
  `arch-navi/logs/audio-stress-20261228/RESULTS.md`, `stress-run.txt`,
  `post-stress-state.txt`; host capture/test script in
  `work/audio-stress-20261228/`. ~84 s at max approved ceiling (Speaker 231,
  software ramp 0.35→1.00 then 100 Hz full-scale 16 s, 1 kHz 26 s, pink noise
  26 s); max SoC thermal ≤39 °C; Speaker Digital Volume stayed 231; all
  `pw-play` rc=0; no TAS/TASDEV/I2C/ASoC errors or kernel faults; 0 failed
  units; post-stress 660 Hz DMIC capture clean (6,000–7,000× floor, no
  clipping). Caveats: no direct TAS per-amp die-temp/fault telemetry exposed;
  battery current monitoring script typo (not captured); optional
  `tas2563_cal_0x*.bin` absent → DSP default calibration; short run, not long
  thermal soak.
- **Bluetooth A2DP PASS:** Soundcore Life A3i AAC playback before/after
  reconnect; disconnect/reconnect restored card/sink/profile/default; RTC
  s2idle with BT connected preserved card/sink/profile/PIDs and post-resume
  playback (`success=2 fail=0`). Logs `bt-a2dp-reconnect.txt`, `bt-s2idle.txt`.
- **Bluetooth HFP/HSP root cause + temporary proof:** stock image had
  `CONFIG_BT_RFCOMM=m` with no module tree, so BlueZ logged
  `socket(STREAM, RFCOMM): Protocol not supported` and no
  `headset-head-unit` profile/source appeared. PipeWire already ships native
  HFP backend + CVSD/mSBC/L-C3 codec plugins. Temporary diagnostic
  `rfcomm.ko` loaded on live device exposed `headset-head-unit` (mSBC) and
  CVSD profiles; switch worked (16 kHz mono sink + 48 kHz float source), HFP
  capture non-silent (peak 0.187/RMS 0.0053), HFP playback rc=0. Logs
  `bt-hfp-profiles.txt`, `bt-hfp-test.txt`.
  **Permanent fix in previous image `9ca0e2fa...` (same config in current
  `91607fc7...`):** `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y` built-in
  (no module tree; 102 built-ins; also fixes BlueZ AVRCP `uinput` failure).
  **Reflash validation 2026-12-28 (on `9ca0e2fa...`):** config and
  `/dev/uinput` verified; no RFCOMM error; Soundcore A3i re-paired; mSBC/CVSD
  profiles available; HFP switch (16 kHz mono sink + 48 kHz float source);
  HFP cue rc=0; HFP mic capture non-silent/no clipping (peak 0.082 pre-suspend,
  0.303 post-resume); A2DP switch/reconnect restored profiles/playback rc=0;
  s2idle `success=1 fail=0` same boot/PIDs, BT/card preserved; after resume
  card defaults to A2DP and manual HFP switch + capture works; bluetoothd logs
  benign gateway disconnect/reconnect; one non-fatal SCO unknown-handle line.
  Logs `arch-navi/logs/audio-stress-20261228/new-image-*.txt`.
- **Wired headset re-test on new image (2026-12-28):** profile
  `HiFi (Headphones, Headset, Mic)`, Speaker 0, DAC1 127, CBJ 28, STO1 24;
  second normal-speech sample clean (peak 3551, 0 clipped, 10.24 s active);
  first sample had brief loud/close clipping (34 samples/channel, 0.007%) —
  keep ChromeOS parity gains.
- **Vulkan live test then baked (2026-12-28/29):** live test on `9ca0e2fa...`
  installed `vulkan-panfrost` + `vulkan-mesa-implicit-layers`; `vulkaninfo
  --summary` reported Mali-G925-Immortalis MC11, `panvk`, Mesa 26.3.3, API
  1.4.363 (expected non-conformant warning; initial speculative empty-device
  warning); `vkcube --c 180` on Wayland rc=0, selected GPU 0, no panthor kernel
  errors. Packages `vulkan-panfrost` 1:26.3.3-1 + `vulkan-mesa-implicit-layers`
  1:26.3.3-1 are now baked into live-validated `91607fc7...` (`panfrost_icd.json` in
  rootfs; package manifests updated); runtime `vulkaninfo`/`vkcube` check
  validated live 2026-12-29. Logs
  `arch-navi/logs/vulkan-test-20261228/vulkan-live-test.txt`.
- **Volume-safety policy (accepted 2026-12-28):** leave as-is — fixed
  ChromeOS-parity UCM ceilings + stock PipeWire curve, no extra service/clamp.
  Documented residual risk: `>100%` PipeWire software volume unclamped; raw
  ALSA (`/dev/snd/controlC0` rw for `linux`/audio ACL) can set Speaker Digital
  Volume raw 255 (+6 dB, 12 dB above ChromeOS 231/-6 dB) and higher mic/DSP
  controls; headphone DAC1 raw max 127 equals ChromeOS max 0 dB. Normal
  UI/buttons stay at ChromeOS ceilings.
- **DP/ANX7625 audio path validated 2026-12-28/29 (live on `e33431b0...`,
  baked into live-validated `91607fc7...`):** dock+monitor connected (Samsung Odyssey
  G5; use monitor 3.5 mm audio jack — no built-in speakers). UCM
  `SectionDevice."HDMI"` + verb-level DL2→I2SOUT3 csets (`PlaybackPCM
  hw:${CardId},1`, `JackControl "HDMI Jack"`) exposes the HDMI sink (`HDMI
  Jack` on). `audio.format=S24_32LE` WirePlumber rule
  (`/etc/wireplumber/wireplumber.conf.d/60-navi-hdmi-format.conf`) is required
  because ANX7625 rejects S32 width (S24_LE accepted); quiet cue rc=0 with
  `width 24` and no ASoC errors; user confirmed audible; physical monitor
  unplug/replug re-enumerated sink and playback worked; RTC s2idle
  `success=2 fail=0` preserved sink/jack/routes and post-resume cue rc=0.
  Pinctrl `I2S3` off-state warning (`Invalid pull argument`/`POST_PMD`) is
  fixed by DT #30 (`aud_gpio_i2s3_off` `bias-pull-down =
  <MTK_PUPD_SET_R1R0_10>`, with DT comment documenting pre-existing base Rauru
  R1/R0 bug), compiled into live-validated `91607fc7...`; boot warning absence
  confirmed on `83ef5209...`; on live-validated `91607fc7...` boot pinctrl warning
  absent and post-playback check clean 2026-12-29 (no pinctrl/ASoC warning).
  Remaining: optional long stress/s2idle soak and production audio sign-off.
  Logs `arch-navi/logs/audio-validation-20261228/dp-audio-*` and
  `arch-navi/logs/autonomous-20261229/`.

## Display hardware-cursor / external-monitor validation 2026-12-28/29 (on `e33431b0...`; #31 fix validated live on `91607fc7...`)

**Update 2026-12-29:** on `83ef5209...` the external monitor alone showed a
corrupted bottom band + cursor right-edge stretching while the hardware cursor
moved; internal eDP was clean and software cursor eliminated it. Kprobe traces
showed external CRTC-4 had `cmdq_client.chan = NULL` / `cmdq_event = 0`
because the 5 output-path CRTCs exhausted the mutex's 2 mbox/event slots (the
3 inactive paths consumed indices 1-3), forcing unsynchronized CPU register
writes from the outproc IRQ. Fixed by kernel #31 lazy CMDQ slot allocation
(internal gets event 0x57, external gets event 0x58). Validated live
2026-12-29 on `91607fc7...`: external hardware cursor artifact gone; 3/3 RTC
s2idle cycles passed (`success=3 fail=0`) with no SMMU faults; clamshell mode
(eDP disabled, DP active) works across 4 lid cycles, each internal disable
logging the known cosmetic `vblank wait timed out on crtc 0` warning with 0
SMMU faults and 0 failed units. Traces/logs:
`arch-navi/logs/display-artifact-20261229/` and
`arch-navi/logs/autonomous-20261229/`.

- Commit #29 `drm/mediatek: keep EXDMA device runtime-resumed while active`
  fixes internal-eDP tiled cursor corruption/SMMU faults on external monitor
  unplug: cursor `ovl0_exdma5` shares SMI LARB21 with external `ovl0_exdma8`;
  disabling external CRTC let LARB21 suspend while cursor EXDMA remained
  active. Fix keeps every EXDMA layer device runtime-resumed across its CRTC
  clock lifetime.
- Validated on reflashed previous image `e33431b0...` (kernel build #58 / 29
  commits) on 2026-12-28/29: KWin hardware cursor active (`plane-3` cursor active, no
  `KWIN_FORCE_SW_CURSOR`, no software-cursor drop-in); monitor plug/unplug
  keeps internal eDP clean; `32880000.dma-controller` active, `328b0000.dma-controller`
  suspended, `32a90000.larb` (LARB21) active; no SMMU faults/F_TRANSLATION/
  vblank wait timeout. `navi-audio-status` = `per-unit-vpd`, outputs
  muted-safe-defaults at boot. Logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
- **Autonomous validation 2026-12-29 on `91607fc7...`:** 0 failed units; 3/3
  RTC s2idle cycles (`success=3 fail=0`) with sinks/display preserved and 0
  SMMU faults; clamshell/lid-close 4 cycles (eDP disabled, DP active) logging
  only the cosmetic `vblank wait timed out on crtc 0` warning, 0 SMMU faults;
  quiet HDMI cue rc=0 with no pinctrl/ASoC warnings; `vulkaninfo` sees
  Mali-G925-Immortalis MC11 / panvk and `vkcube --c 180` rc=0. Logs
  `arch-navi/logs/autonomous-20261229/`.

## Validation status / hardware validation 2026-12-27

Offline preflight passes: artifact hashes/sizes, btrfs check, kpart vboot
verify, bootpart e2fsck, image embedded payload hashes, ChromeOS GPT vboot
attributes, firmware sync across canonical/initrd/rootfs, kernel config
assertions and 31-commit tree/patch sync, rootfs chroot service/config checks,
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
  default source internal mic; hardware guardrails at that time Speaker
  Digital Volume 160 / DAC1 0 (no playback performed then; superseded by
  2026-12-28 audio validation and ceilings 231/127).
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
  benign TAS/mtk-vcodec messages; VCP suspend timeout fixed by #28; one DRM
  vblank timeout warning during pre-suspend display blank.

If invalid VPD/audio cache appears, check `navi-audio-status` reports
`safe-defaults` and muted/off defaults; do not raise gain.
