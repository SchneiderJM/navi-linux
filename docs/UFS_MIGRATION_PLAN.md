# Navi internal UFS migration (Stages 0–2 complete; Stage 3 validation/update work pending)

Status as of 2027-01-01: Arch Linux ARM + KDE **boots from internal UFS**
(`/dev/sda1`, btrfs label `navi-root`, with the signed Arch kpart in both
internal ChromeOS kernel slots `KERN-A`/`KERN-B`). A cold boot with the USB
drive removed completed: `/` on `/dev/sda1` (230 GiB), `root=LABEL=navi-root`,
D-Bus/NetworkManager/sshd/SDDM active, 0 failed units, `navi-smoke FAIL=0`.
The USB disk remains the validated recovery/fallback image.

## Internal storage layout

Internal UFS `/dev/sda`: 238.37 GiB `SDINHFT4-256G`, 4096-byte logical and
physical sectors, GPT disk GUID `C303FE9D-A94D-2A46-928C-DC4FF7B9DCD6`.
`fdisk`/`sfdisk` report a pre-existing harmless PMBR size mismatch
(`31246335 != 62486527`); leave it alone unless deliberately rewriting GPT.

| Part | Size | State | Contents/notes |
|---|---|---|---|
| `sda1` | 230 GiB | **Arch rootfs** | btrfs label `navi-root`, UUID `8922f5c7-1a84-475e-942e-a5134fde5799`; fstab mounts only `/`; grows to partition size |
| `sda2` | 32 MiB | **Arch kernel A** | signed UFS kpart, priority 15 / tries 0 / successful (`GUID:48,49,50,51,56`) |
| `sda3` | 4 GiB | untouched | ChromeOS `ROOT-A` ext4 |
| `sda4` | 32 MiB | **Arch kernel B** | signed UFS kpart, priority 15 / tries 0 / successful (`GUID:48,49,50,51,56`) |
| `sda5` | 4 GiB | untouched | ChromeOS `ROOT-B` ext4 |
| `sda6`/`sda7` | 4 KiB each | untouched | ChromeOS `KERN-C`/`ROOT-C` |
| `sda8` | 4 MiB | untouched | ChromeOS `OEM` ext4 |
| `sda9`/`sda10` | 128 MiB each | untouched | ChromeOS `MINIOS-A`/`MINIOS-B` recovery |
| `sda11` | 4 MiB | untouched | ChromeOS `POWERWASH-DATA` ext4 |
| `sda12` | 64 MiB | untouched | ChromeOS `EFI-SYSTEM` vfat (512-byte FAT on 4K-sector device; do not mount) |

Actual internal kernel-slot attributes were verified after cold boot:
`sda2`/`sda4` both retain `GUID:48,49,50,51,56`.

## Implemented boot design

1. **Rootfs (`sda1`)** — btrfs image built by
   `arch-navi/arch-rootfs/build-ufs-assets.sh` in `work/ufs/`:
   latest asset hashes at install time were rootfs
   `640043a7890c82cb42f86241812183aaf7c8bb1aed674625e1f291db97e6e3f3`
   (4,761,583,616 B) and kpart
   `9b9266cb94941dee6ecf2c22f9081fc260b4a7bbb1dd46a80b19d03dc5087129`
   (20,021,248 B, 20 MiB < 32 MiB slot). Rootfs `/etc/fstab` is only:
   `LABEL=navi-root / btrfs rw,noatime,nodiratime,compress-force=zstd:3,ssd,noacl 0 0`.
   `navi-grow-rootfs.service` resized the filesystem to 230 GiB on first boot.
2. **Kernel slots (`sda2`/`sda4`)** — the vboot-signed kpart
   (`root=LABEL=navi-root rootwait rw … systemd.gpt_auto=0`) is written into
   both internal kernel partitions. Both carry priority 15 / tries 0 /
   successful, and depthcharge in developer mode accepts the devkey-signed
   kpart on internal UFS. No USB kernel is needed.
3. **Cmdline `systemd.gpt_auto=0`** — required on internal UFS. Without it,
   `systemd-gpt-auto-generator` sees the 4K-sector `sda12` EFI-SYSTEM partition
   on the root disk, tries to auto-mount it at `/boot`, fails with
   `FAT-fs … logical sector size too small`, then `dbus-broker`'s mount
   namespace fails on `/boot` (`No such device`), cascading into D-Bus /
   NetworkManager / SDDM failure (login froze). Disabling GPT auto-discovery
   avoids touching `sda12`; no `/boot` partition is needed because the kpart is
   self-contained and `/boot` stays inside the rootfs.
4. **Label choice** — `root=LABEL=navi-root` (not PARTUUID): busybox `findfs`
   in the initrd supports `LABEL=`/`UUID=` only. The label avoids colliding
   with the USB `rootpart` label.
5. **Bootstrap asset bug fixes** — `build-ufs-assets.sh` now pre-creates
   initrd `/proc /sys /dev /newroot`; the initrd parses `root=` from
   `/proc/cmdline` (default `LABEL=rootpart`).
6. **USB fallback** — current USB image `424c0400…` remains reflashable
   recovery; earlier USB `KernelB` UFS test payload was superseded by
   reflashing the image. USB `KernelA` is the old `root=LABEL=rootpart` slot.

## ChromeOS repair incident (2027-01-01) — resolved

During testing, after the UFS rootfs had booted once, a later reboot with the
dev-screen default still set to internal storage selected the original
internal ChromeOS kernels (`KERN-A/B` at that time), not Arch. ChromeOS saw
`sda1` was no longer valid ChromeOS STATE and ran “your system is repairing
itself”, reformatting `sda1` to ext4. Recovery:

- Powered off before further repair; reflashed the USB image and booted USB
  Arch root (`root=LABEL=rootpart`) to inspect.
- Confirmed GPT layout untouched (same starts/sizes/partitions; PMBR warning
  pre-existing) and only `sda1` had been reformatted.
- Backed up current internal `KERN-A`/`KERN-B` raw payloads, rewrote the fresh
  btrfs `navi-root` rootfs to `sda1`, wrote the UFS kpart to **both** internal
  `KERN-A` and `KERN-B` with priority 15 / successful, and verified a reboot
  plus a cold boot with USB unplugged.
- Because both internal kernel slots now boot Arch UFS, internal default boot
  no longer selects ChromeOS/repair. ChromeOS recovery USB remains available
  if ever needed.

## Backups

All backups are host-local under `work/` (gitignored; keep private as they
contain device-specific data):

- Pre-Stage 1 internal GPT/table metadata:
  `work/ufs-backup/20270101-pre-stage1/ufs-gpt-backup/`
  (`sda-gpt-head.bin` `1d578d56…`, `sda-gpt-tail.bin` `527026e7…`,
  `sda-metadata.txt`, `sda-SHA256SUMS`).
- USB pre-change layout:
  `work/ufs-backup/20270101-usb-before-ufs/` (`sdb2-slot.img` old kpart
  `2bb3989a…`, GPT/metadata; old kpart prefix `47dd37b1…`).
- Pre-Stage 2 original internal ChromeOS kernel slots:
  `work/ufs-backup/20270101-pre-stage2/sda2-kern-a-original.bin`
  (`c771279f…`), `sda4-kern-b-original.bin` (`2ceff370…`), current-after-repair
  metadata and `SHA256SUMS`. Keep these if restoring original ChromeOS kernels
  is ever wanted; they contain ChromeOS signed payloads only.
- Current validated USB recovery image:
  `arch-navi/arch-rootfs/navi-arch-kde.img` sha256 `424c0400…`;
  metadata archived in `work/archive/navi-arch-424c0400/` (if present).
- Current internal UFS build assets: `work/ufs/navi-arch-ufs-{rootfs.btrfs,kpart}`
  + `navi-arch-ufs-manifest.env` (local, regenerate with
  `build-ufs-assets.sh`; check with `preflight-ufs.sh`).

## Remaining work

**Stage 3 — validation and update tooling (pending)**
- [ ] SDDM password + fingerprint login, KDE session, KScreenLocker unlock
  on the internal UFS rootfs (cold boot with USB removed).
- [ ] Internal-rootfs suspend/resume, clamshell, audio/Vulkan/BT smoke and
  soak validation; confirm no regressions vs the USB image.
- [ ] Internal kernel A/B update + rollback workflow (live slot write/test,
  fallback attribute handling; currently both slots are identical and there is
  no in-place updater yet).
- [ ] Rootfs/userspace update and btrfs snapshot/rollback workflow
  (`docs/UPDATE_ROLLBACK_PLAN.md`).
- [ ] Optional: rebuild/archive USB image with the current overlay fixes
  (`navi-smoke` SDDM check) if a fresh recovery image is desired;
  leave ChromeOS recovery/miniOS/EFI partitions untouched.

## Constraints retained

- Never modify firmware/SPI, VPD, or ChromeOS recovery/miniOS partitions;
  GBB dev-mode changes only via `dev_mode_tweaks/README.md` (still unapplied,
  flags `0x0`; SuzyQ needed for the four GSC-console-only capabilities).
- Before any further internal partition write, back up the target payload/slot
  and GPT metadata; keep the validated USB image available as recovery.
- Do not “correct” the pre-existing GPT PMBR warning with ad-hoc tools; use
  4K-sector-aware backup/restore (`arch-navi/tools/backup-ufs-gpt.sh`).
- Keep rootfs/kernel artifacts reproducible from tracked scripts; archive old
  images/docs before replacing them.
