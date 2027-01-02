# Navi update / rollback workflow plan

Scope: maintainable, normal-distro-shaped update and rollback design for the
Arch Linux ARM + KDE Navi image. As of 2027-01-02 the device runs an internal
UFS install created by the live USB installer (rootfs `sda1` btrfs `navi-root`,
target kpart in both internal `KERN-A/B`). The live USB image
`navi-live.img` (`49ab77b7…`) is the installer/recovery path; the full USB
image `424c0400…` remains the fallback image. Internal kernel/rootfs in-place
update and rollback tooling is still future work (see `UFS_MIGRATION_PLAN.md`).

## Current workflow (working today)

- **Build:** `arch-navi/arch-rootfs/build-arch-image.sh` applies the canonical
  overlay, checks 102 required built-in kernel config symbols, rebuilds the
  btrfs rootfs, vboot-signed `kpart`, ext4 `bootpart` and full GPT image, and
  writes `navi-arch-manifest.env` + checksums. Kernel release now comes from
  `arch-navi/kernel/kernel-release` (override with `NAVI_KREL`).
- **Live installer build:** `build-live-image.sh` builds the generic installed
  target btrfs image, live squashfs rootfs with Qt GUI/backend, live/target
  kparts and ext4 media/GPT `navi-live.img`; requires host `squashfs-tools`
  (`mksquashfs`) and restores the canonical rootfs tree afterward. `--generic`
  is implicit (private WiFi/SSH stripped; installer creates user account).
  `preflight-live.sh` validates assets/image; `flash-navi-live-image.sh` /
  `verify-navi-live-usb.sh` write/verify the live USB. A validated fresh-
  ChromeOS restore + live install test passed 2027-01-02.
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
- **Current internal UFS backups:** installed target backup
  `/var/backups/navi-installer-20261224-123605/` (`internal-sfdisk.txt`,
  `README.txt`, 32 MiB pre-install `sda2.bin`/`sda4.bin`, hash `2ceff370…`);
  host pre-stage1 GPT `work/ufs-backup/20270101-pre-stage1/ufs-gpt-backup/`;
  original ChromeOS kernel payloads
  `work/ufs-backup/20270101-pre-stage2/sda{2,4}-*.bin`; current live assets
  `work/live/` (target rootfs `1dc8a11b…`, kpart `ee674eb3…`). Both internal
  kernel slots now hold the same quiet target kpart `0c3848f3…` (B priority
  15 primary, A priority 14 fallback); vboot A/B fallback was proven once when
  a deliberate `fw_devlink=off` test kernel in A panicked and the next boot
  used working B. Manual slot write/attr flip works; a supported updater
  script/rollback workflow is still pending.
- **Rollback today:** live USB reinstall via `navi-live.img` (`49ab77b7…`) or
  full USB recovery image `arch-navi/arch-rootfs/navi-arch-kde.img`
  (`424c0400…`), plus the known-good Debian fallback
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
| Full USB image | reflash recovery image (`arch-navi/arch-rootfs/navi-arch-kde.img`, `424c0400…`) or rebuild from tracked source; pruned old archives are metadata-only |
| Live installer USB | reflash `arch-navi/arch-rootfs/navi-live.img` (`49ab77b7…`) or rebuild with `build-live-image.sh` |
| Full Debian fallback | `work/navi-debian-wip95.img` (known-good) |
| New kernel slot on USB | restore saved slot payload + bootpart + GPT attrs, or re-enable old slot priority |
| Internal kernel | restore saved internal `KERN-A/B` payload/attrs from `work/ufs-backup/20270101-pre-stage2/` or reinstall via live USB; current slots both target kpart |
| Internal rootfs (`sda1`) | reinstall via live USB / restore `work/live/navi-live-target-rootfs.btrfs` or rebuild from overlay; keep pre-install backup `/var/backups/navi-installer-*` |
| Userspace/rootfs | rebuild from overlay/pinned packages or restore archived btrfs/USB image |
| Chip firmware/SPI/VPD | **never modified**; recovery USB + ChromeOS recovery path retained |
| Dev-mode GBB flags | only via `dev_mode_tweaks/README.md` (backup + Ti50 CCD/SuzyQ recovery prep + rehearsal; restore original GBB/RO to roll back) |

## Implementation checklist

- [x] Add/test `update-usb-kernel.sh` on image copy with backup/rollback
      (exact original-image hash restored; temporary copies removed).
- [ ] Test `update-usb-kernel.sh` on real USB disk with backup/rollback.
- [x] Decide internal UFS layout: `sda1` btrfs label `navi-root` +
      `root=LABEL=navi-root`; no separate `/boot`; `systemd.gpt_auto=0` on
      internal cmdline.
- [x] Validate internal kernel-slot boot with depthcharge; live installer
      fresh-ChromeOS install to internal UFS validated 2027-01-02.
- [x] Prove internal A/B fallback (bad `fw_devlink=off` test in A -> vboot
      used working B) and quiet-kernel update via manual slot write; slots
      backed up under `/var/backups/navi-kernel-*`.
- [x] Add live installer build/preflight/flash/verify and backend unit tests.
- [ ] Validate fresh-install suspend/clamshell/fingerprint/KScreenLocker and
      hardware soaks.
- [ ] Implement/test internal kernel A/B update + real fallback (write one
      slot, verify boot/attrs, roll back), btrfs snapshot/pacman update and
      rollback, and live internal update script with backups; test
      `update-usb-kernel.sh` on real USB disk with backup/rollback.
- [ ] Keep scripts parameterized (baseline/release metadata) and update docs
      audit/hash checks after every change.
