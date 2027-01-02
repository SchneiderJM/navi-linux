# Arch Navi workspace (Arch Linux ARM + KDE Plasma)

This directory contains the active Arch Linux ARM + KDE Plasma bring-up
workspace for the Lenovo Chromebook 14 Plus (Google Navi SKU5, MediaTek
MT8196 / Rauru). It is part of the unofficial public repository; see the
project [README](../README.md), [build guide](../docs/BUILDING.md),
[asset guide](../docs/ASSETS.md), and [support policy](../SUPPORT.md).

Current validated image and detailed engineering records live in
[docs/ARCH_KDE.md](../docs/ARCH_KDE.md), [docs/CHECKPOINT.md](../docs/CHECKPOINT.md),
and [docs/FINGERPRINT.md](../docs/FINGERPRINT.md).

## Layout

- `kernel/` — kernel build inputs and records:
  - `kernel.config-wip95` — canonical 102-built-in kernel config
  - `kernel-baseline`, `kernel-release` — upstream baseline SHA + release
  - `patch-series-audio_bringup/` — 31 tracked patches + `00-README.md`
  - `UPSTREAM_STATUS.md` — per-commit upstream classification/tracking table
  - `wip95-build/` — historical build record (manifest, diff, config)
  - `linux-mtk-wip/` — **generated/gitignored** kernel source tree
    (`arch-navi/tools/build-kernel.sh` clones upstream + applies patches)
  - `build-wip/` — **generated/gitignored** kernel build output
- `boot/`:
  - `image-src/` — tracked FIT `navi.its`, USB/UFS cmdlines
    (`navi-arch.cmdline`, `navi-arch-ufs.cmdline` with `systemd.gpt_auto=0`),
    README; generated `bootloader.bin` zero stub (4 KiB)
  - `initrd/` — tracked `init` (reads root= from cmdline; defaults to
    `LABEL=rootpart`) + README; generated `bin/busybox`, firmware
  - `Image-wip95`, `dtb-sku{0,1,2,5}.dtb`, `navi-arch.kpart`,
    `bootpart-arch.img` — generated/gitignored (built by `build-kernel.sh` /
    `build-arch-image.sh`)
- `installer/` — live installer Qt6 Widgets GUI (`navi-installer.cpp`), root
  backend (`install-backend.py`), and unit tests (see `installer/README.md`)
- `overlay-live/` — live-session-only overlay files (autologin/passwordless
  live user, live fstab, live-only NOPASSWD sudo, desktop launcher source);
  never installed into the target system (see `overlay-live/README.md`)
- `firmware/` — local firmware source directory (payloads gitignored; see
  `firmware/README.md` and [docs/ASSETS.md](../docs/ASSETS.md)). Populate with
  `arch-navi/tools/fetch-firmware.sh` + read-only ChromeOS TAS2563 extraction.
- `packages/libfprint-crfpmoc/` — local PKGBUILD/README for the `crfpmoc`
  libfprint driver used by `fprintd` for the ELAN/Nuvoton FPMCU (see
  [docs/FINGERPRINT.md](../docs/FINGERPRINT.md)).
- `overlay/` — canonical Navi userland overlay:
  - `files/` — shared root-owned configs/systemd units/UCM/helper scripts,
    including SDDM config/PAM (`/etc/sddm.conf.d/10-navi.conf`, `/etc/pam.d/sddm`)
  - `private/` — per-unit secrets (gitignored; WiFi NM profile + SSH key)
  - `private.example/` — tracked placeholder templates
  - `README.md` — overlay details
- `kde-kcm/navi-battery-kcm/` — KDE System Settings "Battery Charge Limit"
  KCM source. Compiled at overlay-apply/image-build time by
  `tools/build-navi-battery-kcm.sh`; status reads use the `power`-group
  `/dev/cros_ec` udev rule, Apply uses `pkexec` polkit authentication (no
  passwordless sudo).
- `arch-rootfs/`:
  - `bootstrap-arch-rootfs.sh` — bootstrap fresh rootfs from cached ALARM
    tarball + explicit package list + overlay
  - `build-arch-image.sh` — rebuild rootfs btrfs, initrd/kpart/bootpart, GPT
    disk image, manifest/checksums
  - `build-ufs-assets.sh` — build internal-UFS rootfs (`navi-root`) + kpart in
    `work/ufs/` without touching current USB artifacts (see
    `../docs/UFS_MIGRATION_PLAN.md`)
  - `build-live-image.sh` — build live/installer USB image
    (`navi-live.img` + `navi-live-manifest.env`); builds generic target btrfs
    image, live squashfs rootfs with installer, live/target kparts, and ext4
    media; requires host `mksquashfs` (squashfs-tools)
  - `apply-arch-overlay.sh` — apply overlay/firmware/KCM and service enablement
  - `run-chroot.sh`, `run-host-pacman.sh` — unprivileged userns + qemu chroot
  - `packages-explicit.txt`, `packages.txt`, `navi-arch-manifest.env` — package
    manifests and last manifest; `rootfs/`, `cache/`, `*.img`, `*.btrfs` are
    generated/gitignored
- `userspace/` — portable media/fingerprint/EC probe scripts, battery helper
  unit tests, and the frozen Debian provisioning reference (wip95 reference
  only; active work is Arch)
- `tools/`:
  - `build-kernel.sh` — fetch baseline + apply patch series + build Image/DTBs
  - `fetch-arch-rootfs.sh` — download official ALARM aarch64 tarball
  - `fetch-firmware.sh` — fetch public firmware / copy TAS firmware from
    ChromeOS ROOT-A
  - `check-build-inputs.sh` — report missing local build inputs with hints
  - `check-navi-config.sh` — assert 102 required kernel symbols are `=y`
  - `check-kernel.sh` — kernel tree/branch/diff/config/patch/upstream sync
  - `refresh-kernel-metadata.sh` — refresh baseline/release/patch metadata
  - `check-docs.sh` — docs layout, links, stale-term, current-hash checks
  - `check-public-repo.sh` — clean-checkout syntax/tests/hygiene checks
  - `render-daily-driver-readiness.py` — regenerate
    `../docs/daily_driver_readiness.html` from markdown
  - `preflight-arch.sh` — offline preflight before flashing
  - `preflight-ufs.sh` — offline preflight for internal-UFS rootfs/kpart
    assets (`work/ufs/`)
  - `backup-ufs-gpt.sh` — read-only internal-UFS GPT/metadata backup
  - `build-navi-installer.sh` — cross-build the Qt installer GUI for the
    aarch64 rootfs
  - `preflight-live.sh` — offline preflight for live image/manifest/payloads
  - `flash-navi-live-image.sh`, `verify-navi-live-usb.sh` — live USB image
    flash/test
  - `flash-navi-arch-image.sh`, `verify-navi-arch-usb.sh` — full Arch USB
    image flash/test
  - `update-usb-kernel.sh` — backed-up KernelA/B + bootpart update/rollback
    for USB image/disk (image-copy tested; hardware test pending)
  - `build-navi-battery-kcm.sh` — cross-build/smoke-test battery KCM plugin
  - `debian-reference/` — frozen Debian build/flash helpers (reference only)

## Quick build

See [docs/BUILDING.md](../docs/BUILDING.md) for prerequisites and full steps:

```bash
./arch-navi/tools/fetch-arch-rootfs.sh
./arch-navi/tools/fetch-firmware.sh --chromeos-root /path/to/chromeos-root
./arch-navi/tools/build-kernel.sh
./arch-navi/arch-rootfs/bootstrap-arch-rootfs.sh --out arch-navi/arch-rootfs/rootfs
./arch-navi/arch-rootfs/build-arch-image.sh --generic
./arch-navi/tools/check-build-inputs.sh
./arch-navi/tools/preflight-arch.sh
# Optional live installer USB image (needs host squashfs-tools):
./arch-navi/arch-rootfs/build-live-image.sh
./arch-navi/tools/preflight-live.sh
```

Don't commit secrets/firmware/images; see [docs/ASSETS.md](../docs/ASSETS.md)
for local-only inputs.
