# Navi (MT8196) Linux bring-up

Independent, unofficial Linux bring-up notes, tooling, images/configuration
recipes, and local kernel patches for the Lenovo Chromebook 14 Plus
(Google Navi SKU5, MediaTek MT8196 / Rauru).

**This repository is not affiliated with, sponsored by, or endorsed by Google,
Lenovo, MediaTek, Collabora, or upstream Linux kernel maintainers.** The kernel
changes and scripts here are local, unsent bring-up work. References to
upstream patch status or maintainers — including `collabora_status.md` and
`COLLABORA_STATUS_AUDIT.md` — are informational snapshots only.

## Where to report issues

- **Issues with this repository, its scripts, images, docs, or local patches:**
  open an issue on this repository only. See `SUPPORT.md`.
- **Do not contact Collabora, Google, Lenovo, MediaTek, or upstream kernel
  maintainers** about this repository's images, scripts, local patches, or
  hardware modifications. They did not create or support this repository.
- If you independently work on upstream kernel changes, use the normal upstream
  channels/patch workflow. Do not point upstream maintainers at this repository
  as their bug tracker.

## Safety and recovery

This is experimental hardware bring-up with no warranty. Before flashing or
booting experiments:

- Never write/modify firmware/SPI, GBB flags, VPD, or ChromeOS recovery
  partitions.
- Keep a ChromeOS recovery USB and a known-good bootable image.
- Read `CHECKPOINT.md`, `NAVI_BRINGUP.md`, `arch-navi/ARCH_KDE.md`, and
  `SUPPORT.md` before following device instructions.

## Current status (2026-12-30)

- Kernel branch `audio_bringup`: 31 local logical commits on the upstream
  staging baseline; clean at `7b069dbfe45c` (`7.3.0-rc5-next-20260928+`,
  102 required config symbols built-in). Patch series and `UPSTREAM_STATUS.md`
  are under `arch-navi/kernel/`.
- Current Arch Linux ARM + KDE Plasma image `0d9f019d...` (built 2026-12-30
  UTC; kernel build #60 + battery charge-limit KDE KCM/CLI with udev power-group
  read and pkexec authentication): offline preflight passed and **live-validated
  2026-12-31** (0 failed units; unprivileged EC status 78/82; polkit/pkexec
  Apply enable/disable; no MIT metadata; service active). `navi-smoke` stale
  160/60 audio guardrail fixed in source (approved 231/127) for next rebuild.
- Last live-validated image `91607fc7...` (archived at
  `work/archive/navi-arch-91607fc7/`): 0 failed units; external
  hardware-cursor artifact fixed by #31; #30 pinctrl/post-playback clean;
  Vulkan `panvk` + `vkcube` rc=0; 3/3 RTC s2idle cycles; 4 clamshell cycles
  with only the known cosmetic `vblank wait timed out on crtc 0` warning, 0
  SMMU faults. New image reuses the same kernel/display/audio/Vulkan stack
  plus the battery UI changes.
- Validated fallback: Debian wip95 (see `CHECKPOINT.md`).
- Local firmware blobs, bootloader stub, compiled helper, SSH keys, and `.env`
  files are intentionally **not** in git or its history. See `.env.example` and
  `arch-navi/README.md`; supply them locally in gitignored paths.
- Internal UFS migration and update/rollback are planned only; no internal UFS
  writes have been performed. See `UFS_MIGRATION_PLAN.md` and
  `UPDATE_ROLLBACK_PLAN.md`.

## Documentation map

- `SUPPORT.md` — issue reporting / what not to contact
- `NAVI_BRINGUP.md` — entry point: current image/state, hardware scope, workflow
- `CHECKPOINT.md` — current artifact hashes and checkpoint inventory
- `HANDOFF_NEXT.md` — next-session handoff and remaining priorities
- `REMAINING_WORK.md` — prioritized open work, deferred items, constraints
- `daily_driver_readiness.md` — feature-by-feature readiness matrix
- `DISPLAY_BRINGUP.md` — display chain,#0150 DT facts, #29/#30/#31 notes, external DP policy
- `SUSPEND_RESEARCH.md` — s2idle/lid/power reference and validation
- `KERNEL_PATCHES.md` — local patch inventory and unwind/upstream checks
- `arch-navi/ARCH_KDE.md` and `arch-navi/README.md` — Arch/KDE build and validation
- `UFS_MIGRATION_PLAN.md` / `UPDATE_ROLLBACK_PLAN.md` — storage/update plans
- `COLLABORA_STATUS_AUDIT.md` / `collabora_status.md` — upstream snapshot/reference only
