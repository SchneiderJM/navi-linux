# Navi bring-up checkpoint — Debian wip95 + Arch/KDE build (2026-12-27; kernel #28 2026-12-28)

This project directory holds the known-good **Debian wip95** Navi bring-up
checkpoint plus the self-contained **Arch Linux ARM + KDE Plasma** workspace
under `arch-navi/`.

## Current status

- Device: wip95 Debian USB full-flash image validated 2026-12-26 (see below);
  no hardware changes during the 2026-12-27 audit/Arch refresh.
- Kernel: `linux-mtk-wip` branch `audio_bringup`, 28 logical commits, clean at
  `4e4275742122` on baseline `f767ef494187`, kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `c0d6cfe84e50b4d585789c2e7b803cd22857f1ff0f7704c23e4362b2d3e7fbad`.
  Commit #28 (`remoteproc: mediatek: vcp: fix suspend/resume status register
  offsets`) eliminates the VCP suspend/core-stop timeout warnings; hardware
  tested in experimental kernel #55 (no VCP timeout warnings). Latest Arch
  image `cd3816a6...` built 2026-12-28 contains #28 (Image `42ae89ef...`,
  preflight passed) and awaits reflash validation; previous validated Arch
  cleanup image `c8381f47...` / kernel #53 (and Debian wip95) remain built from
  parent 27-commit `2536fc4603c5` and are archived under
  `work/archive/navi-arch-c8381f47/`.
  Self-contained kernel git copy in `arch-navi/kernel/linux-mtk-wip/` (now a
  standalone clone, no parent worktree dependency). Config assertion
  `arch-navi/tools/check-navi-config.sh` passes (100 Navi-required built-ins).
- Debian fallback image: `work/navi-debian-wip95.img` sha256
  `5a0ff51ead7686e0576e0f2475871a4f493a199d5ca7aab9c8600c12a4a2a9c5`;
  bootpart `627c3e36ad7a4610a74904eb9e7153be93cffcf483f25520e21a516f26ab65f8`;
  kpart `a4afb65fe6bcb9594db4990887b54c0f431ba30b3aee7678a966fef4752d845d`;
  Image `292e879764910efcf44e75c4254ef9210df3cb904e6d417c943f4f2b48478096`;
  manifest `work/builds/wip95/`; logs
  `work/logs-wip95-fullflash-validation/notes.md`.
  Validated: 0 failed units, VPD `chromeos-vpd` + cache/first/second boot,
  battery 78/82 hold, greetd/tuigreet → Sway+foot+Xwayland, media/camera/FP/EC,
  s2idle `success=1 fail=0`.
- Arch Linux ARM + KDE Plasma image: **latest built 2026-12-28**,
  `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `cd3816a68272d84e90e9f24caecb576156a8b87aaa5d9b809f90129d2442d6a3`
  (5,555,355,136 B, kernel #56 incl. #28 VCP fix; preflight passed; **reflash
  validation pending**); manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`;
  full build/flash/preflight commands in `arch-navi/ARCH_KDE.md`. Previous
  validated image `c8381f47...` (5,555,355,136 B, kernel #53; archived) was
  **hardware-booted/validated 2026-12-27**: Plasma Wayland login + Xwayland,
  grow-rootfs, WiFi/SSH,
  camera/JPEG/VCP, audio safety defaults, battery service, automatic idle
  s2idle `success=1 fail=0`; logs
  `arch-navi/logs/arch-first-boot-validation/` (validated build
  `3a4ba671...`). Post-resume lockscreen required the user password (confirmed);
  `kscreenlocker_greet` worker timeout warning is benign. Cleanup rebuild
  `c8381f47...` (2026-12-27, kernel #53) adds FUSE/CUSE/overlay built-in +
  modules-load masks and is **hardware-validated**: 0 failed system units,
  `/dev/fuse` present, `xdg-document-portal` active with `/run/user/1000/doc`
  `fuse.portal` mount, modules-load clean, `navi-smoke` FAIL=0/WARN=0; logs
  `arch-navi/logs/arch-cleanup-validation/`. On SanDisk 3.2Gen1 flash
  (2026-12-28) I/O pressure dropped from ~97% to <1%, 0 D-state tasks, and a
  manual RTC-wake suspend/resume passed (`success=1 fail=0`, `Filesystems
  sync: 0.549s`, `LockedHint=yes`, post-resume smoke/camera/WiFi/portal/VCP
  all pass; logs `suspend-sandisk.txt`). Camera capture works on dynamic UVC
  node. Discover still logs no-backend at startup; no audio playback yet
  (deferred gates remain).
  Includes KDE Plasma 6.8.4/Gear 26.08, plasmalogin, NetworkManager, PipeWire,
  btrfs auto-grow, networkd disabled, logind/journald configs, audio/battery
  services, safe `navi-smoke`, canonical overlay in `arch-navi/overlay/`.
- Arch build is reproducible via `arch-navi/arch-rootfs/build-arch-image.sh`
  (and optional fresh `bootstrap-arch-rootfs.sh` from cached ALARM tarball);
  offline preflight `arch-navi/tools/preflight-arch.sh` checks artifacts,
  rootfs services/configs, firmware/kernel sync and docs.

## Preserved Debian checkpoint artifacts

- `work/navi-debian-wip95.img`, `work/bootpart-wip95.img`,
  `work/fit-wip95/navi-debug.kpart`
- `work/navi-debian-provisioned-base.img` sha256
  `e75ac1ab205c43643a93b277ad28e3ab2e3d037f8364c1fabf3618f2ca1bbfbd`,
  `work/rootfs-snapshot-wip95.btrfs` sha256
  `c6534c9de01e9da42cb2b547cd1e0ea58b87cc6d3a9afc059a45ad414ffefe09`
- Build/provisioning references retained: `work/rootfs-provision/`,
  `work/fixed-debug-initrd/`, `work/image-src/`, `work/navi-kbuild-wip/`,
  `work/builds/` manifests, `work/logs-*`. Debian `sway/greetd` provisioning is
  reference-only now; canonical shared Navi overlay is `arch-navi/overlay/`.
- Pruned 2026-12-27: obsolete top-level `navi-debian-linux73.img` /
  `navi-debug-linux73.img`, old core dump, stale 9.5 GiB build tree
  (removed; reclaimed ~17 GiB before Arch rebuild).
  Self-contained cache tarball moved to `arch-navi/arch-rootfs/cache/` with
  sha256.

## Documentation / archives

- Active docs audited/refreshed 2026-12-27; pre-audit snapshot:
  `work/archive/docs-arch-audit-20261226/`.
- Canonical docs are top-level `*.md`; `arch-navi/docs/` is a synced mirror.
- Docs checks: `arch-navi/tools/check-docs.sh`; full preflight:
  `arch-navi/tools/preflight-arch.sh`.
- Quick Debian verify after flashing USB:
  `sudo work/verify-navi-usb.sh /dev/sdX` (wip95 defaults).
