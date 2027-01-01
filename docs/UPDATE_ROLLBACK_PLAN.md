# Navi update / rollback workflow plan

Scope: maintainable, normal-distro-shaped update and rollback design for the
Arch Linux ARM + KDE Navi image. As of 2027-01-01 the device boots from
internal UFS (rootfs `sda1` `navi-root`, UFS kpart in both internal
`KERN-A/B`); the validated full-disk image + flash script remains the USB
recovery/fallback path. Internal kernel/rootfs in-place update and rollback
tooling is still future work (see `UFS_MIGRATION_PLAN.md`).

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
- **Current internal UFS backups:** pre-stage1 internal GPT
  `work/ufs-backup/20270101-pre-stage1/ufs-gpt-backup/`; original internal
  ChromeOS `KERN-A`/`KERN-B` payloads
  `work/ufs-backup/20270101-pre-stage2/sda{2,4}-*.bin`; current UFS assets in
  `work/ufs/` (`navi-root` rootfs + kpart, manifest/preflight). Both internal
  kernel slots currently hold the same UFS kpart (priority 15 / tries 0 /
  successful), so A/B fallback/update still needs explicit testing.
- **Rollback today:** current USB recovery image
  `arch-navi/arch-rootfs/navi-arch-kde.img` (rebuild/reflash) plus the
  known-good Debian fallback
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
   on it. Current full USB images carry the tested A/B attribute values; both
   internal slots are currently set priority 15 / tries 0 / successful with the
   same UFS kpart (A/B update/fallback untested). Note internal UFS uses
   4096-byte sectors and `sfdisk` reports a pre-existing harmless PMBR size
   mismatch; do not let tools rewrite GPT casually.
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
| Internal kernel | restore saved internal `KERN-A/B` payload/attrs from `work/ufs-backup/20270101-pre-stage2/` or USB recovery; current slots both UFS kpart |
| Internal rootfs (`sda1`) | restore `work/ufs/navi-arch-ufs-rootfs.btrfs` or rebuild from overlay; reboot USB recovery if needed |
| Userspace/rootfs | rebuild from overlay/pinned packages or restore archived btrfs/USB image |
| Chip firmware/SPI/VPD | **never modified**; recovery USB + ChromeOS recovery path retained |
| Dev-mode GBB flags | only via `dev_mode_tweaks/README.md` (backup + Ti50 CCD/SuzyQ recovery prep + rehearsal; restore original GBB/RO to roll back) |

## Implementation checklist (future, after hardware validation)

- [x] Add/test `update-usb-kernel.sh` on image copy with backup/rollback
      (exact original-image hash restored; temporary copies removed).
- [ ] Test `update-usb-kernel.sh` on real USB disk with backup/rollback.
- [x] Decide internal UFS layout: `sda1` btrfs label `navi-root` +
      `root=LABEL=navi-root`; no separate `/boot`; `systemd.gpt_auto=0` on
      internal cmdline.
- [x] Validate internal kernel-slot boot with depthcharge (both internal
      `KERN-A/B` hold the signed UFS kpart; cold boot with USB removed works).
- [ ] Implement/test internal kernel A/B update + real fallback (write one
      slot, verify boot/attrs, roll back), btrfs snapshot/pacman update and
      rollback, and live internal update script with backups; test
      `update-usb-kernel.sh` on real USB disk with backup/rollback.
- [ ] Keep scripts parameterized (baseline/release metadata) and update docs
      audit/hash checks after every change.
