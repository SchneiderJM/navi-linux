# Navi update / rollback workflow plan

Scope: maintainable, normal-distro-shaped update and rollback design for the
Arch Linux ARM + KDE Navi image. Current validated workflow is still the
reproducible full-disk image + flash script; this plan records what is
implemented now and what remains future work. No internal UFS changes here.

## Current workflow (working today)

- **Build:** `arch-navi/arch-rootfs/build-arch-image.sh` applies the canonical
  overlay, checks 102 required built-in kernel config symbols, rebuilds the
  btrfs rootfs, vboot-signed `kpart`, ext4 `bootpart` and full GPT image, and
  writes `navi-arch-manifest.env` + checksums. Kernel release now comes from
  `arch-navi/kernel/kernel-release` (override with `NAVI_KREL`).
- **Kernel metadata maintenance:** `arch-navi/kernel/kernel-baseline` holds the
  baseline SHA; `arch-navi/tools/refresh-kernel-metadata.sh` regenerates both
  patch-series copies, writes the current baseline..HEAD diff to
  `kernel-source.patch` (arch + work record), and runs `check-kernel.sh`.
  `check-kernel.sh` no longer hardcodes commit count or diff hash: it derives
  batch checks from the git series and matches the diff against the recorded
  patch file.
- **Flash / verify:** `flash-navi-arch-image.sh` validates image SHA against
  the manifest, refuses non-USB/mounted targets, writes and readback-verifies
  the full image, moves backup GPT and grows rootpart. `verify-navi-arch-usb.sh`
  checks layout, ChromeOS GPT attributes, labels and partition hashes.
- **Preflight:** `preflight-arch.sh` verifies kernel/config/patch sync, image
  and partition hashes, btrfs/e2fsck/kpart vboot, firmware sync, rootfs chroot
  services/config, and docs layout/link/stale/hash checks.
- **Rollback today:** current image `arch-navi/arch-rootfs/navi-arch-kde.img`
  (rebuild/reflash) plus the known-good Debian fallback
  `work/navi-debian-wip95.img`. Older `work/archive/navi-arch-*` directories
  were pruned 2026-12-31 to metadata only (`SHA256SUMS`/manifest + `PRUNED.txt`)
  and are not reflashable; reflash the current image or Debian fallback with
  the same flash script (`EXPECTED_SHA256` when needed). Keep
  `/tmp/navi_known_hosts` cleared after reflashes.

## Proposed kernel/boot A/B update (future)

Goal: update kernel/boot assets without reflashing the whole 5.2 GiB disk,
while keeping a known-good slot for one-step rollback.

1. **Kernel slots:** use the existing ChromeOS `KernelA`/`KernelB` partitions
   (128 MiB on USB; 32 MiB on internal UFS) as A/B slots. Write a verified
   `kpart` to the inactive slot only; keep the active/previous slot payload
   untouched until the new slot boots and passes checks.
2. **Boot assets:** `kpart` is self-contained (kernel, SKU DTBs, initrd). The
   separate `bootpart` on USB holds convenience copies for `/boot`; any update
   should back it up (or make it versioned) before replacing it. On internal
   UFS, plan to keep `/boot` inside the rootfs and avoid a separate bootpart.
3. **Slot state:** set ChromeOS kernel GPT attributes deliberately
   (`priority`, `tries`, `successful`) so a failed new slot falls back; verify
   exact fallback behavior with `cgpt`/depthcharge on hardware before relying
   on it. Current full images already carry the tested A/B attribute values.
4. **Helper:** `arch-navi/tools/update-usb-kernel.sh` implements the offline-
   testable USB KernelA/B + bootpart update/rollback workflow (tested on a
   reflink image copy with exact hash round-trip; not yet hardware-tested):
   - require a whole unmounted USB disk or an image file; refuse internal disks;
   - verify `kpart` with `futility vbutil_kernel --verify`, partition size and
     preflight;
   - backup current target kernel slot + bootpart + GPT attributes under
     `work/backups/<timestamp>/` with hashes;
   - write selected slot + bootpart, readback-verify, update GPT attributes;
   - support `--dry-run` and `--rollback <backup>` (restore payloads/attrs)
     and `--help`.
   Tested only on an image copy so far; do not perform untested hand-written
   boot-critical updates on the live USB disk without backup/rollback.
5. **Rootfs/userspace updates:** use standard Arch package management
   (`pacman -Syu`) in the canonical rootfs tree/overlay, rebuild the image with
   `build-arch-image.sh`, run preflight, and keep the previous image archive.
   For a future internal rootfs, use normal btrfs snapshot/rollback + `/etc`
   overlay discipline; never mix ad-hoc live rootfs edits into release images.

## Rollback matrix

| What | Rollback method |
|---|---|
| Full USB image | reflash current image (`arch-navi/arch-rootfs/navi-arch-kde.img`) or rebuild from tracked source; pruned old archives are metadata-only |
| Full Debian fallback | `work/navi-debian-wip95.img` (known-good) |
| New kernel slot on USB | restore saved slot payload + bootpart + GPT attrs, or re-enable old slot priority |
| Future internal kernel | restore saved KERN-A/B payload and GPT attrs; boot USB recovery |
| Userspace/rootfs | rebuild from overlay/pinned packages or restore archived btrfs/USB image |
| Chip firmware/SPI/VPD | **never modified**; recovery USB + ChromeOS recovery path retained |
| Dev-mode GBB flags | only via `dev_mode_tweaks/README.md` (backup + Ti50 CCD/SuzyQ recovery prep + rehearsal; restore original GBB/RO to roll back) |

## Implementation checklist (future, after hardware validation)

- [x] Add/test `update-usb-kernel.sh` on image copy with backup/rollback
      (exact original-image hash restored; temporary copies removed).
- [ ] Test `update-usb-kernel.sh` on real USB disk with backup/rollback.
- [ ] Decide internal UFS layout + `root=PARTUUID`/label change and `/boot`
      handling (see `UFS_MIGRATION_PLAN.md`).
- [ ] Validate internal kernel-slot boot/fallback with depthcharge before
      removing the USB fallback.
- [ ] Keep scripts parameterized (baseline/release metadata) and update docs
      audit/hash checks after every change.
