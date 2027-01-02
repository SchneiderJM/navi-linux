# Navi internal UFS migration (Stages 0–3 boot/install complete; update/rollback pending)

Scope: current-state record of moving Navi from USB-root to internal UFS,
including the validated live-USB installer path from stock ChromeOS. As of
2027-01-02 the device boots Arch Linux ARM + KDE from internal UFS, installed
with the live USB installer after restoring stock ChromeOS and enabling
developer mode.

## Current installed system (validated 2027-01-02)

- **Rootfs:** `/dev/sda1` btrfs label `navi-root` (230 GiB, ~227 GiB free);
  built from the generic live target image
  `1dc8a11b0a2abebfbee9cb28d8d3b8ef559707f8f540de5bba9b8ebf003b886f`
  (4,761,583,616 B); fstab mounts only `/`.
- **Kernel slots:** internal `sda2` (`KERN-A`, fallback, attrs
  `GUID:49,50,51,56` = priority 14/successful) and `sda4` (`KERN-B`, primary,
  attrs `GUID:48,49,50,51,56` = priority 15/successful) contain the quiet
  signed UFS kpart
  `0c3848f35c7bd3a7b8d77ad56f524701f96437cc2fd3d8b1c947768572a713a9`
  (20,021,248 B; initial installer kpart was `ee674eb3…`). Cmdline:
  `console=tty1 root=LABEL=navi-root rootwait rw loglevel=4 … systemd.gpt_auto=0`
  (no `console=ttyS0`/`earlycon`, quiet production boot). Boot optimization
  reduced systemd time from 28.54s (kernel 18.06s + userspace 10.48s) to
  **14.1s (kernel ~11.9s + userspace ~2.2s)**; the remaining kernel time has a
  ~5.8s silent driver/`fw_devlink` device-link gap. `fw_devlink=off` was tested
  and caused a kernel panic; vboot fell back to the working slot (A/B fallback
  proven), and `fw_devlink=off` was removed. First boot also paid one-time
  `ldconfig.service` (~6s), skipped on subsequent boots. Backups of the
  pre-optimization/test slots: `/var/backups/navi-kernel-20270102-*` (and
  original installer slot backup under `/var/backups/navi-installer-*`).
- **Live USB installer image:** `arch-navi/arch-rootfs/navi-live.img`
  sha256 `49ab77b7ac423606067ec17e2ecd97f05ac830b4259b3df003c3c0159062a0ce`
  (7,737,441,792 B; manifest `navi-live-manifest.env`): KernelA/B live kpart
  `87f2bfb9…`, ext4 media `19020672…` containing live squashfs
  `3aacf3e1…` (2,292,326,400 B) and target btrfs payload
  `1dc8a11b…`; live cmdline `root=LABEL=navi-live rootfstype=squashfs
  systemd.gpt_auto=0`. Tracked `navi-arch-live.cmdline` is now quiet
  (`console=tty1 loglevel=4`, no serial/earlycon); the current validated live
  image still uses the old verbose cmdline until the next live rebuild.
- **Installed-system audit:** `/` on `/dev/sda1`; no squashfs/overlay mounts;
  no installer/live payload files; `navi-smoke FAIL=0`; 0 failed units on fresh
  reboot; normal wheel sudo (no `NOPASSWD`), root locked, `jason` uid 1000
  active password; btrfs scrub clean; KDE Plasma Wayland + Xwayland, network,
  audio VPD cache, Vulkan, Bluetooth, V4L2 nodes, `/dev/cros_ec`,
  `/dev/cros_fp` present; backups contents verified.
- **Pre-install backup in target:**
  `/var/backups/navi-installer-20261224-123605/` (stamp uses live-session UTC
  before NTP) contains `internal-sfdisk.txt`, `README.txt`,
  `sda2.bin`/`sda4.bin` (32 MiB each, pre-install ChromeOS kernel slots; both
  hash `2ceff37046b508b63254ffb33f1035b3f1db380390ae9bb200c3a80ecc747f67`).
- **Pending fresh-install validation:** RTC s2idle/resume, clamshell/display,
  fingerprint enrollment + SDDM/KScreenLocker, KCM/pkexec, audio/BT/camera
  soaks, and internal update/rollback workflow.

## Internal storage layout

Internal UFS `/dev/sda`: 238.37 GiB `SDINHFT4-256G`, 4096-byte logical and
physical sectors. ChromeOS recovery restored by the official recovery image
created a 14-partition layout (sda13/sda14 `RWFW-A/B` 4 KiB each and sda11
partlabel `POWERWASH-DATA` with ext4 label `H-CROS-METADATA`); the installer
detects `STATE`/`KERN-A`/`KERN-B` by GPT labels and leaves all other
partitions untouched. `sfdisk` reports a pre-existing harmless PMBR size
mismatch; do not rewrite GPT casually.

| Part | Size | State | Notes |
|---|---|---|---|
| `sda1` | 230 GiB | **Arch rootfs** | btrfs `navi-root`; fstab only `/`; grown to partition size |
| `sda2` | 32 MiB | **Arch kernel A** | UFS target kpart; attrs `GUID:48,49,50,51,56` |
| `sda3` | 4 GiB | untouched | ChromeOS `ROOT-A` ext4 |
| `sda4` | 32 MiB | **Arch kernel B** | UFS target kpart; attrs `GUID:48,49,50,51,56` |
| `sda5` | 4 GiB | untouched | ChromeOS `ROOT-B` ext4 |
| `sda6`/`sda7` | 4 KiB each | untouched | ChromeOS `KERN-C`/`ROOT-C` |
| `sda8` | 4 MiB | untouched | ChromeOS `OEM` ext4 |
| `sda9`/`sda10` | 128 MiB each | untouched | ChromeOS `MINIOS-A/B` recovery |
| `sda11` | 4 MiB | untouched | `POWERWASH-DATA` (`H-CROS-METADATA` ext4) |
| `sda12` | 64 MiB | untouched | `EFI-SYSTEM` vfat (512-byte FAT on 4K-sector disk; never auto-mount) |
| `sda13`/`sda14` | 4 KiB each | untouched | ChromeOS `RWFW-A/B` (created by recovery restore) |

## Boot/live design and lessons

1. **`systemd.gpt_auto=0` is mandatory** on internal cmdline: otherwise
   systemd-gpt-auto-generator tries to mount 4K-sector `sda12` EFI-SYSTEM at
   `/boot`, fails, and breaks `dbus-broker` mount namespaces (D-Bus/
   NetworkManager/SDDM). `/boot` stays in the rootfs; no bootpart.
2. **Initrd** reads `root=` and `rootfstype=`. For btrfs it mounts `root=` at
   `/newroot`; for `rootfstype=squashfs` it mounts the ext4 `navi-live`
   partition read-only, loop-mounts `live/rootfs.squashfs` as lowerdir, mounts
   a tmpfs overlay, moves `/run` (which owns lower/upper/work) into the new
   root, binds `/dev /proc /sys`, then switches root.
3. **Live USB** uses squashfs only for the live root; the **installed target is
   real btrfs** with no squashfs/live/installer files. Live session autologins
   as passwordless `linux`, shows a desktop **Install Navi Linux** icon (no
   autostart), and uses live-only NOPASSWD sudo to start the installer backend.
4. **Ownership**: `mksquashfs` must run inside the mapped user namespace (not
   on the host with `-all-root`) so `/home/linux` is uid/gid 1000; rootfs
   `/home/linux` must be `1000:1000` before building. Guards exist in
   `build-live-image.sh` and `preflight-arch.sh`.
5. **ChromeOS repair incident:** an earlier bring-up reboot selected original
   internal ChromeOS kernels with btrfs `sda1` and triggered ChromeOS repair
   (reformatting `sda1`). The live installer overwrites both internal kernel
   slots with the signed UFS kpart, so internal default boot cannot select
   ChromeOS; recovery USB remains the way to restore ChromeOS.
6. **Transient first-boot note:** the first installed boot had a
   `systemd-userdbd` worker-exec failure as NTP corrected the wrong RTC date;
   resetting/restarting the socket fixed it and the next fresh reboot started
   `systemd-userdbd` active with 0 failed units.

## Backups (host-local, private)

- `work/ufs-backup/20270101-pre-stage1/ufs-gpt-backup/` — pre-migration GPT
  head/tail + metadata hashes.
- `work/ufs-backup/20270101-usb-before-ufs/` — pre-migration USB slot/GPT.
- `work/ufs-backup/20270101-pre-stage2/` — original internal ChromeOS
  `KERN-A/B` payload backups and metadata.
- `work/archive/docs-pre-live-installer-20270102/` — docs snapshot before the
  live-installer documentation audit.
- Current installed target backup: `/var/backups/navi-installer-20261224-123605/`
  (inside the installed rootfs).

## Remaining work

- [ ] Fresh-install validation: RTC s2idle/resume, clamshell/display, fingerprint
  enrollment + SDDM/KScreenLocker, battery KCM/pkexec, audio/BT/camera soaks.
- [ ] Internal kernel A/B update/rollback tooling (write one slot, verify,
  flip attrs, fallback test) and btrfs snapshot + pacman update/rollback;
  currently both internal kernel slots hold the same kpart and there is no
  in-place updater.
- [ ] Optional USB full recovery image refresh (`424c0400…` remains the
  validated USB recovery image; live installer image `49ab77b7…` is current).
- Keep ChromeOS recovery/miniOS/EFI/RWFW partitions and firmware/SPI/VPD
  untouched; GBB dev-mode changes still only via `dev_mode_tweaks/README.md`
  and require SuzyQ for the four GSC-console capabilities.
