# Arch Navi workspace (self-contained)

Active workspace for the Arch Linux ARM + KDE Plasma phase, while the parent
project keeps the validated Debian wip95 checkpoint/fallback. The prior Arch
image (`3a4ba671...`) was **hardware-booted/validated 2026-12-27** (Plasma
Wayland login + Xwayland, grow-rootfs, WiFi/SSH, camera/JPEG/VCP, audio safety
defaults, battery service, automatic idle s2idle `success=1 fail=0`). Current
cleanup rebuild (`c8381f47...`) was **reflash-validated 2026-12-27 (kernel
#53)** and SanDisk-validated 2026-12-28 (I/O <1%, RTC suspend/resume
`success=1 fail=0`, sync 0.549s, lockscreen on resume); it is archived under
`work/archive/navi-arch-c8381f47/`. **Latest image `cd3816a6...`** (2026-12-28,
kernel #56/#28 VCP fix, preflight passed) awaits reflash validation. Logs in
`logs/arch-cleanup-validation/`.

## Layout

- `kernel/linux-mtk-wip/` — **standalone** git clone (`.git` directory, no
  parent worktree gitdir link) of branch `audio_bringup` at `4e4275742122`
  (28 logical commits on baseline `f767ef494187`, clean;
  kernel `7.3.0-rc5-next-20260928+`; #28 fixes VCP suspend/resume register
  offsets). Latest Arch image `cd3816a6...` (kernel #56) includes #28; previous
  validated image `c8381f47...` (kernel #53) is archived and built from parent
  `2536fc4603c5`. Config and build metadata: `kernel/kernel.config-wip95`,
  `kernel/wip95-build/`.
- `kernel/patch-series-audio_bringup/` — 28 patches + README (content matches
  branch; trailing git-version signature ignored by checker).
- `kernel/UPSTREAM_STATUS.md` — per-commit upstream classification/tracking
  table (upstream candidates vs temporary local workarounds).
- `firmware/lib/firmware/` — canonical firmware source (Mali, MT7925, TAS2563,
  VCP, regulatory, rtl_nic). `build-arch-image.sh` syncs it into initrd and
  rootfs and preflight checks no drift.
- `boot/` — `initrd/` (minimal initramfs source), `image-src/` (ITS, cmdline,
  bootloader), `Image-wip95`, generated `navi-arch.kpart`,
  `bootpart-arch.img`, `dtb-sku*.dtb`.
- `overlay/` — **canonical Navi userland overlay**:
  - `files/` — shared root-owned files/configs/systemd units/Navi UCM2/helper
    scripts (audio VPD service, battery service, grow-rootfs, logind/journald,
    `navi-smoke`, UCM, pacman mirrorlist, fstab, etc.)
  - `private/` — per-unit secrets: WiFi NetworkManager profile + SSH
    authorized key (excluded with `NAVI_GENERIC=1`).
  See `overlay/README.md` for Debian Sway items intentionally not ported.
- `arch-rootfs/` — Arch rootfs tree + build/bootstrap/apply helpers:
  - `rootfs/` — live Arch ARM64 + KDE rootfs tree (target ownership via
    userns/subuid; use `run-chroot.sh` / `run-host-pacman.sh` with
    `NAVI_ROOTFS` override).
  - `apply-arch-overlay.sh` — copy overlay + firmware, enforce ownership,
    enable/disable services, clean transient state.
  - `build-arch-image.sh` — full self-contained rebuild of rootfs btrfs image,
    initrd/kpart/bootpart, GPT disk image, manifest/checksums.
  - `bootstrap-arch-rootfs.sh` — fresh rootfs bootstrap from cached ALARM
    tarball (`cache/ArchLinuxARM-aarch64-latest.tar.gz` + `.sha256`) and
    package list; then build with `--rootfs ... --skip-overlay`.
  - `navi-arch-kde.img`, `navi-arch-rootfs.btrfs`, `navi-arch-manifest.env`,
    package manifests (`packages.txt` exact versions, `packages-explicit.txt`).
  - `run-chroot.sh` / `run-host-pacman.sh` — userns + qemu-aarch64 chroot/pacman helpers.
- `userspace/` — Debian provisioning reference (all reusable configs) and
  portable `media-tests/` Python probes; keep as reference/archive.
- `tools/`:
  - `check-navi-config.sh` — assert 100 Navi-required kernel symbols are `=y`
  - `check-kernel.sh` — kernel tree/branch/diff/config/patch-series/upstream
    table sync check
  - `check-docs.sh` — top-level docs ↔ `arch-navi/docs` sync + stale-term checks
  - `preflight-arch.sh` — full offline preflight before flashing
  - `flash-navi-arch-image.sh`, `verify-navi-arch-usb.sh`
- `docs/` — synced mirror of top-level canonical docs + `ARCH_KDE.md`.
- `logs/` — wip95 full-flash validation, wip93 fresh validation, media logs,
  wip95 base-refresh notes (imported from parent checkpoint).
- `ARCH_KDE.md` — current Arch/KDE build details, artifact hashes, credentials,
  security warning, flash/verify commands, validation checklist, build docs.

## Kernel quick build

```bash
cd arch-navi/kernel
make -C linux-mtk-wip O="$PWD/build-wip" ARCH=arm64 \
  CROSS_COMPILE=aarch64-linux-gnu- KCONFIG_CONFIG="$PWD/kernel.config-wip95" olddefconfig
make -C linux-mtk-wip O="$PWD/build-wip" ARCH=arm64 \
  CROSS_COMPILE=aarch64-linux-gnu- -j4 Image dtbs
```

No kernel C patch is required for battery charge limit, clear ALS, UVC camera,
or TAS2563 audio. Verify tree/config/patch sync with
`./arch-navi/tools/check-kernel.sh` before rebuilding images; do not edit the
kernel tree without updating `UPSTREAM_STATUS.md`/patch series/manifests.

## Hardware status from validated Debian checkpoint

Working on wip95: USB boot/storage, internal eDP, keyboard/backlight,
touchpad/touchscreen, lid/suspend/s2idle, WiFi/BT, GPU/Mesa/Panthor, Sway+foot+
Xwayland+greetd/tuigreet login, TAS2563 audio hardware + VPD boot service +
PipeWire/UCM, JPEG/H.264 enc/dec + H.265 dec, UVC camera, raw fingerprint MCU,
EC clear ALS, battery charge-limit service (78/82 hysteresis, holds ~80% on AC).

Open items: internal UFS rootfs/boot migration; cleanup rebuild reflash
verification (FUSE/document-portal/modules-load masks built); HEVC hardware
encode broken (`cores=0 dpb=0`, do not use); VCP
suspend warning non-fatal; fingerprint enrolment and EC RGB IIO deferred/raw
only by decision; dock external-DP/hotplug tests; lower-power s2idle; audio
production-release gates explicitly deferred (do not start) — see
`docs/REMAINING_WORK.md`, `docs/HANDOFF_NEXT.md`.
