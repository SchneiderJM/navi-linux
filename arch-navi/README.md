# Arch Navi workspace (self-contained)

Active workspace for the Arch Linux ARM + KDE Plasma phase, while the parent
project keeps the validated Debian wip95 checkpoint/fallback. The prior Arch
image (`3a4ba671...`) was hardware-booted/validated 2026-12-27 (Plasma Wayland
login + Xwayland, grow-rootfs, WiFi/SSH, camera/JPEG/VCP, audio safety
defaults, battery service, idle s2idle `success=1 fail=0`). Cleanup rebuild
`c8381f47...` (kernel #53) was reflash-validated 2026-12-27 and
SanDisk-validated 2026-12-28 (I/O <1%, RTC suspend/resume `success=1 fail=0`,
sync 0.549s, lockscreen on resume); archived under
`work/archive/navi-arch-c8381f47/`. Image `cd3816a6...` (kernel build #56/#28)
was reflashed and used for the 2026-12-28 audio/BT validation; archived under
`work/archive/navi-arch-cd3816a6/`. Validation was live on image `e33431b0...`
(2026-12-28/29, kernel build #58 / 29 commits): hardware-cursor
external-monitor plug/unplug, DP audio audible on monitor 3.5 mm jack,
physical unplug/replug, RTC s2idle post-resume playback; archived under
`work/archive/navi-arch-e33431b0/`; `83ef5209...` (kernel #58 / 30 commits;
DP audio + DTB #30 + Vulkan; booted 2026-12-29, verified Vulkan enumerate and
#30 boot warning absence, exposed external hardware-cursor artifact) archived
under `work/archive/navi-arch-83ef5209/`; first #31 build `ac944bf2...`
(black-screened from NULL `client->chan` in `cmdq_pkt_create()`, fixed in
amended #31) archived under `work/archive/navi-arch-ac944bf2/`; intermediate
`20d71ad5...` (DP audio
overlay before DTB #30) archived under `work/archive/navi-arch-20d71ad5/`;
`95227762...` (DP audio + DTB #30 before Vulkan bake) archived under
`work/archive/navi-arch-95227762/`. Earlier `9ca0e2fa...` (kernel build #57 /
28 commits) carried audio/BT/Vulkan validation and is archived under
`work/archive/navi-arch-9ca0e2fa/`. **Latest image `0d9f019d...` built
2026-12-30 UTC** (kernel build #60 / 31 commits + battery charge-limit KCM/CLI,
`pkexec` auth, udev `power`-group read-only EC access; preflight passed; **not
yet flashed/live-validated**). Previous image **`91607fc7...`** (archived
`work/archive/navi-arch-91607fc7/`) was booted and validated live 2026-12-29
(0 failed units; #31 external cursor artifact gone; #30 boot/post-playback
clean; Vulkan `vkcube --c 180` rc=0; 3/3 RTC s2idle cycles `success=3 fail=0`;
clamshell 4 cycles with known cosmetic crtc0 vblank timeout only and 0 SMMU
faults). Logs in
`logs/display-unplug-20261228/new-image-verification*.txt`,
`logs/display-artifact-20261229/`, `logs/audio-validation-20261228/`,
`logs/audio-stress-20261228/`, `logs/vulkan-test-20261228/`,
`logs/autonomous-20261229/` (including read-only UFS inventory and
`UFS_MIGRATION_PLAN.md` / `UPDATE_ROLLBACK_PLAN.md` in project root).

## Layout

- `kernel/linux-mtk-wip/` — **standalone** git clone (`.git` directory, no
  parent worktree gitdir link) of branch `audio_bringup` at `7b069dbfe45c`
  (31 logical commits on baseline `f767ef494187`, clean;
  kernel `7.3.0-rc5-next-20260928+`; #28 fixes VCP suspend/resume register
  offsets; #29 keeps EXDMA layer devices runtime-resumed for shared LARB
  activity; #30 fixes pre-existing Rauru I2S3 off-state bias with DT comment;
  #31 allocates CMDQ mbox/event slots lazily on CRTC enable, fixing external
  hardware-cursor fallback).
  Current Arch image `0d9f019d...` (built 2026-12-30 UTC, adding battery KCM/CLI
  + pkexec/udev; previous live-validated `91607fc7...`) includes
  #28+#29+#30 DTBs + #31 + config-only `CONFIG_BT_RFCOMM=y` /
  `CONFIG_INPUT_UINPUT=y` (102 built-in symbols); previous images
  `83ef5209...` (kernel #58/30 commits), `e33431b0...` (kernel build #58/#29),
  `20d71ad5...` (kernel #58, pre-DTB
  #30), `9ca0e2fa...` (kernel build #57), `cd3816a6...` (kernel build #56),
  and `c8381f47...` (kernel #53) are archived. Config and build metadata: `kernel/kernel.config-wip95`,
  `kernel/wip95-build/`.
- `kernel/patch-series-audio_bringup/` — 31 patches + README (content matches
  branch; trailing git-version signature ignored by checker).
- `kernel/UPSTREAM_STATUS.md` — per-commit upstream classification/tracking
  table (upstream candidates vs temporary local workarounds).
- `firmware/lib/firmware/` — local-only, **gitignored** firmware source (Mali,
  MT7925, TAS2563, VCP, regulatory, rtl_nic). `build-arch-image.sh` syncs it
  into initrd and rootfs and preflight checks no drift.
- `boot/` — `initrd/` (minimal initramfs source), `image-src/` (ITS, cmdline;
  `bootloader.bin` is local-only/gitignored), `Image-wip95`, generated
  `navi-arch.kpart`,
  `bootpart-arch.img`, `dtb-sku*.dtb`.
- `overlay/` — **canonical Navi userland overlay**:
  - `files/` — shared root-owned files/configs/systemd units/Navi UCM2/helper
    scripts (audio VPD service, battery service, grow-rootfs, logind/journald,
    `navi-smoke`, UCM, pacman mirrorlist, fstab, etc.)
  - `private/` — per-unit secrets: WiFi NetworkManager profile + SSH
    authorized key (excluded with `NAVI_GENERIC=1`).
  See `overlay/README.md` for Debian Sway items intentionally not ported.
- `kde-kcm/navi-battery-kcm/` — source for the KDE System Settings
  "Battery Charge Limit" KCM; compiled by `tools/build-navi-battery-kcm.sh`
  during overlay apply against the rootfs Qt6/KF6 headers/libs and installed as
  a separate plugin file (update-safe within Plasma 6/KF6). Status reads are
  unprivileged via the `power`-group `/dev/cros_ec` udev rule; Apply uses
  `pkexec` (polkit), so no passwordless sudo is required.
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
- `kernel/kernel-baseline`, `kernel/kernel-release` — canonical kernel metadata
  used by build/check scripts (`refresh-kernel-metadata.sh` regenerates it).
- `userspace/` — Debian provisioning reference (frozen at wip95; new work is
  Arch-only) and portable `media-tests/` Python probes; keep as
  reference/archive. Local firmware/key/helper payloads are gitignored and
  supplied via conventions in `.env.example`.
- `.env.example` — template for local-only overrides; copy to gitignored
  `.env` and export. Never commit `.env`, keys, or binary blobs.
- `tools/`:
  - `check-navi-config.sh` — assert 102 Navi-required kernel symbols are `=y`
  - `check-kernel.sh` — kernel tree/branch/diff/config/patch-series/upstream
    table sync check (commit count/diff derived from git + metadata)
  - `refresh-kernel-metadata.sh` — refresh baseline/release/patch-series/diff
    metadata after kernel commits/rebase
  - `update-usb-kernel.sh` — backed-up KernelA/B + bootpart update/rollback for
    USB image/disk (refuses internal disks; image-copy verified, hardware test
    pending)
  - `build-navi-battery-kcm.sh` — cross-build the battery KCM plugin (host
    `clang++` + Qt6 `moc`, target rootfs sysroot); `--host` builds for local
    offscreen KCM smoke tests
  - `check-docs.sh` — top-level docs ↔ `arch-navi/docs` sync + stale-term checks
  - `preflight-arch.sh` — full offline preflight before flashing
  - `flash-navi-arch-image.sh`, `verify-navi-arch-usb.sh`
- `docs/` — synced mirror of top-level canonical docs + `ARCH_KDE.md`.
- `logs/` — wip95 full-flash validation, wip93 fresh validation, media logs,
  wip95 base-refresh notes (imported from parent checkpoint).
- `ARCH_KDE.md` — current Arch/KDE build details, artifact hashes, credentials,
  security warning, flash/verify commands, validation checklist, build docs.
- Project-root `UFS_MIGRATION_PLAN.md` and `UPDATE_ROLLBACK_PLAN.md` — staged
  internal-UFS migration plan (read-only inventory, no writes) and update/
  rollback design/back-up matrix.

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

Current display/audio/BT/Vulkan status (2026-12-30): current image
`0d9f019d...` (built 2026-12-30 UTC; kernel build #60, #29 EXDMA runtime PM +
#30 Rauru I2S3 off-state bias DTB + #31 lazy CMDQ slot fix + battery KCM/CLI)
bakes the validated DP/ANX7625 audio overlay (UCM HDMI + WirePlumber
`S24_32LE`) + Vulkan packages (`vulkan-panfrost` 1:26.3.3-1 +
`vulkan-mesa-implicit-layers` 1:26.3.3-1, ICD rootfs); offline-verified,
pending flash/live validation. Previous live-validated image `91607fc7...`
(archived) had 0 failed units etc. Previous image `83ef5209...` booted 2026-12-29:
0 failed units, #30 pinctrl boot warning absent, `vulkaninfo --summary` sees
Mali-G925/PanVK; external monitor hardware-cursor bottom-band/right-stretch
artifact root-caused to external CRTC-4 having no CMDQ slot (CPU fallback
writes) and fixed by #31 (validated live 2026-12-29). Validation was
live on previous `e33431b0...`: hardware cursor +
external monitor plug/unplug clean (no SMMU/vblank faults, LARB21 active,
cursor EXDMA active while external EXDMA suspended); DP audio audible via
monitor 3.5 mm jack, physical unplug/replug re-enumerated sink/playback, RTC
s2idle `success=2 fail=0` post-resume playback rc=0. Earlier `9ca0e2fa...`
(same rootfs/audio/BT config) carried audio/BT/Vulkan validation:
ChromeOS-parity UCM ceilings (Speaker 231 / -6 dB, DAC1 127 / 0 dB, CBJ 28,
STO1 24; stock PipeWire cubic curve, no extra service); wired headset/media
keys/stress pass; wired headset-mic normal speech clean with CBJ 28; built-in
BT RFCOMM/UINPUT works (HFP mSBC/CVSD profiles, capture, cue playback, A2DP
reconnect, s2idle + post-resume HFP switch/capture; card defaults to A2DP after
suspend). Vulkan was live-tested on `9ca0e2fa...` with `vulkan-panfrost`
(`vulkaninfo` sees Mali-G925/PanVK; `vkcube` on Wayland rc=0); packages
`vulkan-panfrost` + `vulkan-mesa-implicit-layers` are baked into current
`0d9f019d...` (live-validated on `91607fc7...` 2026-12-29). Current image boots with
`per-unit-vpd` audio status and outputs muted-safe-defaults; Bluetooth pairing
resets on reflash.

Volume-safety policy accepted as-is 2026-12-28 (no extra clamp service; fixed
ChromeOS-parity UCM ceilings + stock curve; raw ALSA/>100% residual documented).
Open items: optional production audio sign-off/longer soak; internal UFS
rootfs/boot migration (planning only in `UFS_MIGRATION_PLAN.md`); live-USB
test of `update-usb-kernel.sh` and broader update/rollback workflow
(`UPDATE_ROLLBACK_PLAN.md`); HEVC hardware encode broken (`cores=0 dpb=0`, do
not use); cosmetic clamshell `vblank wait timed out on crtc 0` (harmless);
fingerprint enrolment and EC RGB IIO deferred/raw-only by decision;
lower-power s2idle; combined dock xHCI/Ethernet/PD post-s2idle stability.
