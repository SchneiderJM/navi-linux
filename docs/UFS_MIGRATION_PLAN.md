# Navi internal UFS migration plan (planning only)

Scope: read-only inventory and staged plan for moving the Arch Linux ARM + KDE
rootfs/kernel off the USB stick onto the internal 256 GB UFS. **No internal
storage has been modified.** Planning evidence:
`arch-navi/logs/autonomous-20261229/storage-layout-readonly.txt` and
`ufs-planning-readonly.txt`.

## Current storage inventory (read-only, 2026-12-29)

Internal UFS: `/dev/sda`, 238.37 GiB, `SDINHFT4-256G`, 4096-byte logical and
physical sectors, GPT (disk GUID `C303FE9D-A94D-2A46-928C-DC4FF7B9DCD6`).

| Part | Size | Type / label | Notes |
|---|---|---|---|
| `sda1` | 230 GiB | Linux filesystem / `STATE` | no filesystem detected; candidate for Arch rootfs |
| `sda2` | 32 MiB | ChromeOS kernel / `KERN-A` | 32 MiB fits current 20,021,248 B kpart |
| `sda3` | 4 GiB | ChromeOS root / `ROOT-A`, ext4 | too small for current 4.43 GiB btrfs image |
| `sda4` | 32 MiB | ChromeOS kernel / `KERN-B` | second A/B kernel slot |
| `sda5` | 4 GiB | ChromeOS root / `ROOT-B`, ext4 | too small for current rootfs |
| `sda6`/`sda7` | 4 KiB each | ChromeOS kernel/root `KERN-C`/`ROOT-C` | leave untouched |
| `sda8` | 4 MiB | Linux filesystem / `OEM`, ext4 | leave untouched |
| `sda9`/`sda10` | 128 MiB each | ChromeOS miniOS `MINIOS-A`/`MINIOS-B` | recovery; leave untouched |
| `sda11` | 4 MiB | Linux filesystem / `POWERWASH-DATA`, ext4 | leave untouched |
| `sda12` | 64 MiB | EFI System / `EFI-SYSTEM`, vfat | too small for 66.9 MB Image; leave untouched |

Read-only `fdisk -l /dev/sda` warns `GPT PMBR size mismatch (31246335 !=
62486527) will be corrected by write`. **Do not let fdisk or similar write a
"correction"**; preserve/backup the existing GPT and work through explicit,
4K-sector-aware tooling.

USB current boot disk: `/dev/sdb`, SanDisk 114.6 GiB, 512-byte sectors:
`KernelA`/`KernelB` 128 MiB, `bootpart` 512 MiB ext4 (`LABEL=bootpart`), and
`rootpart` btrfs (`LABEL=rootpart`) mounted `/`.

Current boot flow: depthcharge loads the signed FIT `kpart` from a ChromeOS
kernel partition; the kpart contains `Image.lzma`, SKU DTBs and the debug
initrd; cmdline is `root=LABEL=rootpart rootwait rw`; userspace mounts
`LABEL=bootpart` on `/boot`; `navi-grow-rootfs.service` runs
`btrfs filesystem resize max /`.

## Constraints

- **Do not write `/dev/sda*` during planning.** Any migration step requires an
  explicit user go-ahead, a verified USB recovery image and a GPT/kernel-slot
  backup first.
- Never modify firmware/SPI, VPD or the ChromeOS recovery/miniOS partitions;
  GBB dev-mode flag changes are only allowed via `dev_mode_tweaks/README.md` (Ti50 CCD
  recovery prep first; currently unapplied).
- Preserve the existing GPT unless a later, separately approved step needs a
  partition edit; if editing, use 4K-sector-aware tools and keep a raw GPT
  backup.
- Keep the USB image bootable as the fallback until internal boot is verified
  across cold boots, suspend/resume, clamshell and updates.

## Proposed target design (future)

1. **Rootfs on `STATE` (`sda1`, 230 GiB):** reformat to btrfs with distinct
   label **`navi-root`** and use `root=LABEL=navi-root` (busybox `findfs`
   supports LABEL/UUID but not PARTUUID; avoids colliding with USB
   `LABEL=rootpart`).
   `navi-grow-rootfs.service` works unchanged on btrfs. Preserve/archive the
   current 4.43 GiB rootfs and resize to the partition size.
2. **Kernel slots on `KERN-A`/`KERN-B` (32 MiB each):** keep ChromeOS A/B
   semantics and install the vboot-signed `kpart` (currently ~19.5 MiB, fits
   with ~12.5 MiB headroom). Use one slot as the new kernel and retain the other
   as fallback; set GPT ChromeOS kernel attributes (`priority`, `tries`,
   `successful`) deliberately and verify that depthcharge accepts devkey-signed
   kernels on internal UFS in developer mode.
3. **`bootpart` handling:** the 512 MiB `bootpart` exists only on the USB disk;
   internal UFS has no spare 512 MiB partition. Initially keep boot assets in
   the kpart (kernel/initrd/dtbs are self-contained) and use `/boot` as a
   normal directory inside the internal rootfs for update metadata/backups.
   A future image variant should therefore not require `LABEL=bootpart` in
   `/etc/fstab`/cmdline. Do not silently repurpose ChromeOS partitions to make
   a bootpart.
4. **Leave ChromeOS `ROOT-A/B`, `KERN-C/ROOT-C`, `OEM`, `MINIOS-A/B`,
   `POWERWASH-DATA`, `EFI-SYSTEM` untouched** during the first migration; they
   are recovery/rollback surface and are too small or unnecessary for Arch.
5. **Normal-distro shape:** keep the Arch rootfs self-contained (pacman,
   systemd, UCM/firmware in `/usr`, `/etc` overlay), use PARTUUID/UUID-based
   fstab, and keep reproducible image builds in `arch-navi/` rather than
   ad-hoc in-place hacks.

## Staged migration plan (not started)

**Stage 0 — backup and preparation (in progress)**
- [x] Confirm user approval; current validated USB image metadata archived at
  `work/archive/navi-arch-424c0400/`; current image/manifest remain in place.
- [ ] Capture GPT header/table and partition metadata for `/dev/sda` read-only
  into a host backup (`arch-navi/tools/backup-ufs-gpt.sh`); record existing
  partition UUIDs/attrs.
- [x] Prepared internal-rootfs test assets in `work/ufs/` via
  `arch-navi/arch-rootfs/build-ufs-assets.sh` (rootfs btrfs label `navi-root`
  with internal fstab; UFS kpart `root=LABEL=navi-root`; initrd now parses
  `root=`); `arch-navi/tools/preflight-ufs.sh` passes. Do not flash internal
  storage yet.

**Stage 1 — internal rootfs while still booting kernel from USB**
- With explicit approval, create btrfs on `sda1`, copy the Arch rootfs (or
  `btrfs send/receive`), grow to partition size, and test booting the USB
  kpart with cmdline pointing at the internal root PARTUUID.
- Verify rootfs mount, grow service, audio/Vulkan/services, suspend/resume,
  clamshell, and rollback to the old USB root image. This proves the rootfs
  before touching internal kernel partitions.

**Stage 2 — internal kernel slot**
- Back up `KERN-A` and `KERN-B` payloads and their GPT attributes. Write the
  verified signed `kpart` to one slot (prefer inactive/fallback slot), keep the
  other slot untouched, and set priority/tries/successful so a failed boot
  falls back.
- Test cold boots and a power-cycle; verify depthcharge selects the internal
  kernel with USB removed; keep `Ctrl+U`/USB recovery working.

**Stage 3 — sign-off and cleanup**
- Run full boot/suspend/clamshell/audio/Vulkan/BT/update checks on internal
  rootfs; record hashes/logs. Only then consider whether any ChromeOS recovery
  partitions need future attention (probably leave them).

## Rollback / recovery

- Before any internal write: backup GPT + kernel slots + any touched partition
  header; keep the validated USB image.
- If internal boot fails: boot USB recovery (`Ctrl+U`), restore `KERN-A/B` and
  GPT attributes, or restore the archived USB image; never touch firmware/SPI/
  VPD, and only change GBB via `dev_mode_tweaks/README.md`.
- If Stage 1 rootfs fails: USB remains the boot medium; point its cmdline back
  to `LABEL=rootpart` or restore the USB rootfs archive.

## Open questions to verify before execution

- Depthcharge/dev-mode acceptance of devkey-signed kernels on the internal UFS
  kernel slots (must verify before Stage 2; not assumed).
- Exact GPT attribute semantics needed for internal `KERN-A/B` fallback
  (`cgpt` vs 4K-sector tooling).
- Whether to keep any ChromeOS partitions or define a clean Linux GPT later
  (deferred; requires separate approval and backup).
- Update/rollback tooling: see `UPDATE_ROLLBACK_PLAN.md`;
  `update-usb-kernel.sh` is image-copy verified for USB KernelA/B but the
  internal-UFS A/B path is not implemented or hardware-validated yet.
