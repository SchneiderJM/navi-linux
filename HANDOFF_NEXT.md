# Navi handoff — next session

Date: 2026-12-28 (kernel #28 VCP fix; latest Arch image cd3816a6 built, awaiting reflash; audio safe-subset validation un-deferred).

## Current truth

- **Kernel:** `linux-mtk-wip`, branch `audio_bringup`, **28 logical commits**
  clean at `4e4275742122` on baseline `origin/wip/mtk/mtk-staging` `f767ef494187`; kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `c0d6cfe84e50b4d585789c2e7b803cd22857f1ff0f7704c23e4362b2d3e7fbad`.
  Commit #28 fixes VCP suspend/resume status register offsets (source-tested on
  hardware in experimental #55; no VCP timeout warnings). Latest Arch image
  `cd3816a6...` built 2026-12-28 with kernel #56/#28 and preflight passed;
  awaiting user reflash/validation. Previous validated Arch cleanup image
  `c8381f47...` / kernel #53 is archived under `work/archive/navi-arch-c8381f47/`;
  Debian wip95 remains parent `2536fc4603c5`.
  Standalone self-contained git copy at `arch-navi/kernel/linux-mtk-wip/`
  (verified synced). Config assertion: all 100 Navi-required symbols are built-in
  (`arch-navi/tools/check-navi-config.sh`); no module tree is shipped.
  Patch inventory/upstream table: `KERNEL_PATCHES.md`,
  `arch-navi/kernel/UPSTREAM_STATUS.md`.
- **Known-good Debian fallback (full-flash validated 2026-12-26): wip95**
  - image `work/navi-debian-wip95.img` sha256
    `5a0ff51ead7686e0576e0f2475871a4f493a199d5ca7aab9c8600c12a4a2a9c5`
  - bootpart `627c3e36ad7a4610a74904eb9e7153be93cffcf483f25520e21a516f26ab65f8`
  - kpart `a4afb65fe6bcb9594db4990887b54c0f431ba30b3aee7678a966fef4752d845d`
  - Image `292e879764910efcf44e75c4254ef9210df3cb904e6d417c943f4f2b48478096`
  - manifest `work/builds/wip95/`; logs
    `work/logs-wip95-fullflash-validation/notes.md`; base
    `work/navi-debian-provisioned-base.img`; snapshot
    `work/rootfs-snapshot-wip95.btrfs`.
  - Validated: 0 failed units, first-boot VPD `chromeos-vpd` + cache,
    second-boot `source=cache`, battery service 78/82 holding ~80%/0 uA on AC,
    greetd/tuigreet → Sway+foot+Xwayland, camera/media/FP/EC tests, s2idle
    `success=1 fail=0`.
- **Arch Linux ARM + KDE Plasma image (latest built 2026-12-28, kernel #56
  with #28 VCP fix; preflight passed; awaiting reflash validation):**
  - full image `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
    `cd3816a68272d84e90e9f24caecb576156a8b87aaa5d9b809f90129d2442d6a3`
    (5,555,355,136 B)
  - previous validated image `c8381f47...` (kernel #53) archived in
    `work/archive/navi-arch-c8381f47/`
  - manifest `arch-navi/arch-rootfs/navi-arch-manifest.env` (all hashes/sizes)
  - flash/verify/preflight: `arch-navi/tools/flash-navi-arch-image.sh`,
    `verify-navi-arch-usb.sh`, `preflight-arch.sh`
  - details/credentials: `arch-navi/ARCH_KDE.md`
  - includes: KDE Plasma 6.8.4 / Gear 26.08 + Firefox; KDE `plasmalogin`
    display manager; NetworkManager + sshd + Bluetooth + PipeWire; canonical
    overlay (`arch-navi/overlay/`); `btrfs-progs` + first-boot
    `navi-grow-rootfs.service`; systemd-networkd disabled; logind lid/suspend +
    journald 100M/no-watchdog configs; safe `navi-smoke` script; audio VPD
    service + UCM; battery charge-limit service 78/82; firmware; personal
    WiFi/SSH key in `overlay/private` (do not distribute).
  - Build: `arch-navi/arch-rootfs/build-arch-image.sh` rebuilds rootfs/boot
    assets/full image from this workspace; `bootstrap-arch-rootfs.sh` can
    recreate rootfs from cached ALARM tarball + overlay. Both scripts and
    manifests are self-contained. Offline preflight passed (see
    `arch-navi/ARCH_KDE.md`).
  - Hardware validation 2026-12-27: SSH <device-ip>; 0 failed system units;
    grow-rootfs 28.14 GiB; Plasma Wayland login + Xwayland verified; WiFi/BT;
    camera 1280x720 MJPEG capture + JPEG HW encode; VCP running; audio VPD/
    PipeWire default speaker vol 0.40 / Speaker Digital Volume 160 / DAC1 0
    (no playback); battery 78/82 service active; idle auto-s2idle
    suspend/resume `success=1 fail=0`. Logs
    `arch-navi/logs/arch-first-boot-validation/` (validated build
    `3a4ba671...`). Post-resume lockscreen required password (user confirmed;
    worker timeout warning benign).
  - Cleanup rebuild `c8381f47...` reflashed/validated 2026-12-27 (kernel #53):
    FUSE/CUSE/overlay built-in + modules-load masks; `/dev/fuse` present,
    `xdg-document-portal` active + `/run/user/1000/doc` fuse.portal mounted,
    modules-load clean, 0 failed units, `navi-smoke` FAIL=0/WARN=0, Plasma
    Wayland + Xwayland active; logs
    `arch-navi/logs/arch-cleanup-validation/`. Camera capture **verified** on
    `/dev/video4` (46,789 B valid 1280×720 JPEG); UVC/mdp3 node numbers swapped
    vs prior build (use `v4l2-ctl --list-devices`, not fixed node numbers).
    Discover still logs no-backend at startup (flathub remote present; UI
    verification pending). Known remaining: DRM vblank warning, rare
    pam_lastlog2 SQLite lock, portal registration warning noise.
- Current device: user is reflashing the SanDisk 3.2Gen1 flash with the
  latest Arch image `cd3816a6...` (kernel #56/#28); until then it was booted
  from cleanup image `c8381f47...` / kernel #53 at <device-ip>. Debian wip95
  fallback remains in `work/`. SanDisk validation 2026-12-28: I/O
  pressure <1% (vs ~97% old DataTraveler), 0 D-state tasks, RTC-wake
  suspend/resume `success=1 fail=0`, `Filesystems sync: 0.549s`,
  `LockedHint=yes`, post-resume smoke/camera/WiFi/portal/VCP pass; logs
  `arch-navi/logs/arch-cleanup-validation/sandisk-boot.txt` and
  `suspend-sandisk.txt`.

## Immediate next steps

0. **Arch+KDE hardware validation + cleanup reflash: DONE 2026-12-27**
   (see above/ARCH_KDE). Remaining optional follow-ups: verify Discover UI
   (Flatpak backend plugin present; PackageKit intentionally not installed);
   DRM vblank warning and `pam_lastlog2` SQLite lock tracked separately. No
   audio playback tested because audio production gates remain deferred.
1. **Internal UFS rootfs/boot migration** (major structural item): plan
   partitions/boot before writing internal storage; keep ChromeOS recovery USB;
   avoid firmware/SPI/GBB/GBB flags/VPD changes.
3. **Remaining hardware/dock checks** when hardware available: external left
   USB-C0 DP resume/replug, dock xHCI/Ethernet/PD, USB/xHCI wake DT.
4. **Optional follow-ups:** HEVC hardware encode (broken, do not use), VCP
   suspend warning, VP9/AV1/GStreamer caveat, fingerprint enrolment stack
   (currently raw-only by decision), EC RGB IIO backport (unexposed by
   decision), desktop camera app test, user-changeable battery-limit UI,
   lower-power s2idle/GPUEB, long soak, WiFi regdomain.
5. **Audio validation (selectively un-deferred 2026-12-28):** after reflash
   with `cd3816a6...`, run the safe autonomous subset of `REMAINING_WORK.md`
   audio gates (image/software checks, quiet low-gain CLI/desktop playback+
   capture, repeated s2idle soak, volume-clamp hardening); leave physical
   headset/BT/DP, physical media keys, speaker stress/full-scale, and final
   safety policy/sign-off until user is available. Keep safety ceilings.

## Cautions / constraints

- Audio protection is not fully confirmed: keep conservative UCM hardware
  ceilings (Speaker Digital Volume 160, DAC1 60), software default 0.40,
  never raise volume without approval; audio gates deferred.
- Never write internal ChromeOS storage (`/dev/sda*`) without a plan; never
  modify firmware/SPI/GBB/VPD; keep recovery USB.
- Live SSH edits are not reproducible; put rootfs changes in
  `arch-navi/overlay/` (Arch) or `work/rootfs-provision/` (Debian reference)
  and rebuild with the scripts.
- Host secrets: Arch personal image contains WiFi PSK/SSH key/default password;
  use `NAVI_GENERIC=1` build option or strip `arch-navi/overlay/private/`
  before sharing/distributing images.
- Docs: top-level markdown is canonical; sync `arch-navi/docs/` with
  `arch-navi/tools/check-docs.sh`; archive before rewriting (previous snapshot
  `work/archive/docs-arch-audit-20261226/`).
