# Navi handoff — next session

Date: 2027-01-01. **Start here**, then follow the links below rather than
duplicating detail.

## Read in this order

1. `../README.md` + `../SUPPORT.md` — public repo scope/disclaimer (unofficial;
   do not contact Collabora/upstream maintainers about this repo) and
   issue-reporting policy.
2. `NAVI_BRINGUP.md` — current status, hardware scope, build/flash/device
   workflow, paths, doc map.
3. `CHECKPOINT.md` — current image/kernel artifact hashes and inventory.
4. `REMAINING_WORK.md` — open priorities and audio production-release gates.
5. `DISPLAY_BRINGUP.md` — display chain and #29/#30/#31 display fixes.
6. `ARCH_KDE.md` — Arch image build/flash and validation details.
7. `KERNEL_PATCHES.md` + `arch-navi/kernel/UPSTREAM_STATUS.md` — patch
   inventory, unwind rules, upstream checks.
8. `UFS_MIGRATION_PLAN.md` + `UPDATE_ROLLBACK_PLAN.md` — storage/update plans.
9. `dev_mode_tweaks/README.md` — dev-mode GBB flags + Ti50 CCD/SuzyQ recovery prep.
10. `daily_driver_readiness.md` — per-feature laptop readiness matrix.

## Current state (2026-12-31)

- **Storage/boot (2027-01-01):** the device now boots **internal UFS**:
  rootfs `/dev/sda1` btrfs label `navi-root` and signed UFS kpart in **both**
  internal `KERN-A`/`KERN-B` slots (priority 15 / tries 0 / successful).
  Cold boot with USB removed works; `/` is `/dev/sda1`, 230 GiB, 0 failed
  units, `navi-smoke FAIL=0`. Internal cmdline adds **`systemd.gpt_auto=0`**
  because systemd otherwise tries to mount internal `sda12` EFI-SYSTEM at
  `/boot` (512-byte FAT on 4K-sector UFS), and that failed mount breaks
  `dbus-broker`, NetworkManager and SDDM. During testing a reboot selected the
  original internal ChromeOS kernels and ChromeOS repair reformatted `sda1` to
  ext4; recovered by booting USB Arch, rewriting the fresh btrfs `navi-root`
  rootfs, and installing the UFS kpart in both internal kernel slots so
  ChromeOS can no longer auto-repair. Backups: pre-stage1 GPT
  `work/ufs-backup/20270101-pre-stage1/ufs-gpt-backup/`, pre-stage2 original
  internal ChromeOS `KERN-A/B` raw payloads
  `work/ufs-backup/20270101-pre-stage2/`. Current UFS assets: rootfs
  `640043a7…` (4,761,583,616 B) and kpart `9b9266cb…` (20,021,248 B) in
  `work/ufs/`; `preflight-ufs.sh` passes. USB image `424c0400…` remains the
  recovery/fallback drive. Details: `UFS_MIGRATION_PLAN.md`.
- **Public repo:** top-level `main` tracks the GitHub `origin`. History was
  rewritten/sanitized on 2026-12-29 to remove the stray public SSH key,
  firmware/bootloader/compiled-binary blobs, personal paths, WiFi SSID filename,
  and local IP. Local-only payloads remain in gitignored paths and `.env.example`
  documents overrides; do not re-add them. Keep `../README.md`/`../SUPPORT.md`
  disclaimers intact. Commit author identity and unit GPT UUIDs in
  `UFS_MIGRATION_PLAN.md` remain visible unless the user requests another
  history rewrite.
- **Kernel:** `linux-mtk-wip`, branch `audio_bringup`, clean at **31 commits**
  `7b069dbfe45c` on baseline `f767ef494187`; diff sha256 `1ad055d6...`.
  #28 fixes VCP suspend register offsets; #29 keeps EXDMA layer devices
  runtime-resumed for shared SMI LARBs (fixes external-monitor unplug
  hardware-cursor corruption/SMMU faults); #30 fixes a pre-existing Rauru base
  DT I2S3 off-state bias bug (`MTK_PUPD_SET_R1R0_10` + DT comment, fixes
  pinctrl `Invalid pull argument`/`POST_PMD: I2S3_PIN event failed`); #31
  allocates the CMDQ mbox channel/stream-done event lazily on CRTC enable (fixes
  external hardware-cursor bottom-band/right-stretch artifact caused by
  active CRTC-4 falling back to CPU register updates). Standalone
  clone synced at
  `arch-navi/kernel/linux-mtk-wip/`. Config-only `CONFIG_BT_RFCOMM=y` +
  `CONFIG_INPUT_UINPUT=y`; 102 built-ins asserted.
- **Current Arch image:** `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `424c04006b7bef1230d2e4d97079ae852384f5b153e8acec2cdf318f0f7c3ed2`
  (kernel build #60 Image / 31 commits; other artifact hashes in
  `CHECKPOINT.md`). Built 2026-12-31 21:09 UTC from the validated overlay plus
  **SDDM 0.21** login (Breeze theme; `/etc/pam.d/sddm` password-first /
  `pam_fprintd` on empty-password submit, with trailing required
  `pam_permit.so` fix), `sddm`/`busybox` packages. **Preflight passed; clean
  flash validated on device 2027-01-01** (configuration first live-validated
  2026-12-31 with the PAM fix applied on `d0e54424...` and baked into this
  rebuild; enrollment re-tested on the clean flash): SDDM password login, SDDM
  fingerprint login (empty password + Enter, wait for “Place your right middle
  finger on the fingerprint reader”, scan), KDE System Settings enrollment,
  KScreenLocker Meta+L unlock all work. Previous `d0e54424...` archived under
  `work/archive/navi-arch-d0e54424/`; `e480f9e3...` under
  `work/archive/navi-arch-e480f9e3/`. Notes: SDDM appears busy while
  `pam_fprintd` waits; fingerprint-only login leaves KWallet locked; enrollment
  firmware coverage needs ~13-14 good captures (0-100%) while `crfpmoc`
  advertises 5 stages, so the KCM looks stuck around 5/6 — keep giving good
  captures until firmware hits 100% and commits/downloads; kscreenlocker
  immediate-tap worker race remains. Remaining optional follow-ups unchanged
  (wrong-finger UI test, sudo/polkit decision, progress-reporting tweak).
  Last fully live-validated image before this was `e480f9e3...` (KDE
  fingerprint/KScreenLocker); `0d9f019d...` (battery KCM/CLI, 2026-12-31)
  archived under `work/archive/navi-arch-0d9f019d/`. Earlier `91607fc7...`
  (archived `work/archive/navi-arch-91607fc7/`) bakes DP/ANX7625 audio (UCM
  HDMI + WirePlumber `S24_32LE` rule) + Vulkan (`vulkan-panfrost` 1:26.3.3-1,
  `vulkan-mesa-implicit-layers` 1:26.3.3-1, `panfrost_icd.json`) + display #29
  + DTB #30 + #31 lazy CMDQ slot fix; validated live 2026-12-29 (0 failed units,
  #31 external cursor artifact gone, #30 post-playback clean, Vulkan
  `vkcube` rc=0, 3/3 RTC s2idle cycles, 4 clamshell cycles with only known
  cosmetic crtc0 vblank timeout, 0 SMMU faults). Evidence/logs:
  `arch-navi/logs/display-artifact-20261229/` and
  `arch-navi/logs/autonomous-20261229/`.
- **Previous images:** `d0e54424...` (first SDDM image with live PAM fix;
  archived metadata under `work/archive/navi-arch-d0e54424/`),
  `0d9f019d...` (battery KCM/CLI; live-validated
  2026-12-31) archived under `work/archive/navi-arch-0d9f019d/`;
  `91607fc7...` (kernel #60/31 commits; live-validated 2026-12-29) archived
  under `work/archive/navi-arch-91607fc7/`;
  `e33431b0...` (kernel build #58/#29; display #29 + live
  DP audio validation) archived under `work/archive/navi-arch-e33431b0/`;
  `83ef5209...` (kernel #58/30 commits; #30 + Vulkan) archived under
  `work/archive/navi-arch-83ef5209/`; superseded #31 build `ac944bf2...`
  archived under `work/archive/navi-arch-ac944bf2/`;
  `20d71ad5...` (DP audio overlay before DTB #30) archived under
  `work/archive/navi-arch-20d71ad5/`; `95227762...` (DP audio + DTB #30 before
  Vulkan bake) archived under `work/archive/navi-arch-95227762/`;
  `9ca0e2fa...` (kernel build #57; audio/BT/Vulkan validation) archived under
  `work/archive/navi-arch-9ca0e2fa/`. Fresh reflash has no persisted
  Bluetooth pairing; Vulkan is now baked (`vulkaninfo`/`vkcube` runtime check
  validated live 2026-12-29).
- **Device:** SSH `linux@<device-ip>` (clear `/tmp/navi_known_hosts` after
  each reflash); user `linux`/`changeme` (passwordless sudo still provisioned
  for dev, but battery KCM no longer relies on it); **rootfs/kernel on
  internal UFS** (`sda1`/`KERN-A/B`), USB recovery available. The clean-flashed
  USB `424c0400...` image validated SDDM password login, SDDM fingerprint
  login, KDE enrollment, and KScreenLocker Meta+L unlock 2027-01-01 (same
  config live-validated 2026-12-31 on the prior flash with the live PAM fix);
  internal-UFS SDDM/KDE login and full Stage 3 device validation are pending.
  Battery KCM/CLI live-validated 2026-12-31
  on `0d9f019d...` and carried forward. Enrollment quirk: firmware reports
  coverage 0-100% (needs ~13-14 good captures) while `crfpmoc` advertises 5
  stages, so the KCM looks stuck around 5/6; keep giving good captures until
  firmware reaches 100% (template then commits/downloads).
  `navi-smoke` audio guardrails are fixed to 231/127 in current images.
  Earlier #31 build `ac944bf2...` black-screened (NULL `client->chan`) and was
  fixed in amended #31. Use the monitor 3.5 mm audio jack for DP audible
  checks.
- **Debian fallback:** `work/navi-debian-wip95.img` (sha256 `5a0ff51e...`),
  full-flash validated 2026-12-26.
- **Upstream repo check (2026-12-28):** `wip/mtk/mtk-staging` unchanged at
  `f767ef494187` (2026-12-01); no `mediatek-v7.4` branch yet; latest
  `mediatek-v7.3` is `325b60ff5a26` (2026-12-16, predates local work).
- **Docs archive:** pre-full-audit snapshot
  `work/archive/docs-pre-full-audit-20261231/`; pre-SDDM snapshot
  `work/archive/docs-pre-sddm-20261231/`; pre-fingerprint snapshot
  `work/archive/docs-pre-fingerprint-20261231/`; pre-battery-KCM snapshot
  `work/archive/docs-pre-battery-kcm-20261229/`; pre-audit snapshot
  `work/archive/docs-pre-audit-20261229/`; pre-CMDQ-lazy snapshot
  `work/archive/docs-pre-cmdq-lazy-20261229/`; pre-Vulkan snapshot
  `work/archive/docs-pre-vulkan-20261229/`; pre-DT snapshot
  `work/archive/docs-pre-dt-bias-20261229/`; pre-bake snapshot
  `work/archive/docs-pre-dp-audio-bake-20261229/`; earlier pre-audit snapshot
  `work/archive/docs-pre-display-runtimepm-20261228/`; pre-trim handoff at
  `work/archive/docs-handoff-minimal-20261228/`.

## Next steps (priority order)

1. **Validate internal UFS Stage 3:** on the internal `navi-root` boot, confirm
   SDDM password + fingerprint login, KDE session, enrollment/KScreenLocker,
   RTC s2idle/resume, clamshell, audio/Vulkan/BT smoke, and reboot stability
   with USB removed. Keep the USB recovery image available.
2. **Update/rollback workflow (now the main structural item):** implement/test
   internal kernel A/B updates (write inactive internal slot, verify, flip
   attrs, fallback) and btrfs snapshot/rollback + pacman userspace updates.
   Kernel metadata is parameterized (`arch-navi/kernel/kernel-{baseline,release}`,
   `refresh-kernel-metadata.sh`); `update-usb-kernel.sh` supports USB
   KernelA/B + bootpart backup/rollback on an image copy (not live hardware).
   Design/back-up matrix in `UPDATE_ROLLBACK_PLAN.md`.
3. **Optional USB image refresh:** current USB `424c0400...` remains
   recovery; if rebuilding, archive metadata first and include the SDDM
   `navi-smoke` fix. Audio/BT re-validation/soak remains optional (3/3 RTC
   s2idle cycles passed 2026-12-29; reflash resets Bluetooth pairing).
4. **Deferred/blocked:** SuzyQ purchase for GBB `0x19` dev-mode flags and the
   four GSC-console-only Ti50 capabilities (see `dev_mode_tweaks/README.md`;
   currently CCD locked/defaults restored, GBB `0x0`, firmware/SPI/VPD
   untouched). HEVC hardware encode remains deferred (`cores=0 dpb=0`; Linux
   v7.4 mainline has no MT8196 VCP encoder support).
5. **Optional follow-ups:** HEVC re-test after future kernel/firmware updates,
   Discover no-backend startup log, UVC `/dev/videoN` numbering,
   cosmetic `vblank wait timed out on crtc 0` in clamshell/lid-close,
   `pam_lastlog2` lock, VP9/AV1/GStreamer MM21 caveat, portal warnings, lower
   s2idle power, wrong-finger UI test, decision on sudo/polkit fingerprint
   (currently not enabled), combined dock xHCI/Ethernet/PD stability.
6. **When 7.4-based staging appears:** drop #04/#10/#11, rebase/recheck #08,
   recheck/drop #29 when upstream handles EXDMA layer runtime PM/shared
   LARBs, and recheck/drop #30 if upstream Rauru DT/pinctrl handles R1/R0 bias;
   regenerate patch series/manifests; keep 31 commits/config sync if still
   needed.

## Constraints / gotchas

- **Audio:** never raise ceilings without explicit user approval. Approved:
  Speaker Digital Volume 231 (-6 dB), DAC1 127 (0 dB), CBJ Boost 28, STO1 ADC
  24, software default 0.40; stock PipeWire cubic curve, no extra clamp
  service. Keep outputs muted/off at boot and safe-defaults fallback when
  VPD/cache missing. Headphone path has no DSP protection (only internal
  speakers have TAS2563 DSP).
- **Kernel:** prefer DT/enablement over source patches; tell user before
  kernel patches; one logical change per commit; document every patch for
  unwinding. Keep kernel tree clean and `check-kernel.sh`,
  `check-navi-config.sh`, `check-docs.sh` passing.
- **Internal storage is now in use** (`sda1` `navi-root` + `KERN-A/B`
  UFS kpart). Before any further internal write, back up target slots/GPT;
  do not modify firmware/SPI/VPD or ChromeOS recovery/miniOS partitions; GBB
  dev-mode flags only via `dev_mode_tweaks/README.md`; keep recovery USB.
  Never let default-internal boot select ChromeOS kernels against `navi-root`
  (`systemd.gpt_auto=0` is required on internal cmdline; both internal kernel
  slots currently hold the UFS kpart).
- **Arch rootfs changes** go through `arch-navi/overlay/` +
  `build-arch-image.sh`, not live SSH. Flash with
  `arch-navi/tools/flash-navi-arch-image.sh /dev/sdX`, verify with
  `verify-navi-arch-usb.sh`.
- **Personal image contains unit secrets** (WiFi PSK, SSH key, default
  passwords); do not distribute. Use `NAVI_GENERIC=1`/`--generic` for
  sanitized rebuilds.
- **Local-only assets are gitignored and absent from repo history:** firmware
  blobs (`arch-navi/firmware/`, Debian reference `files/lib/firmware/`) and
  the compiled `navi-input-actions` helper (plus `overlay/private/`
  keys/PSK). `bootloader.bin` is generated (4 KiB zero stub) and initrd
  `busybox` is copied from the bootstrapped rootfs; neither needs manual
  supply. See `docs/ASSETS.md`, `.env.example`, and `arch-navi/README.md`.
  Preflight/build depend on these local files even though git status is clean.
- **Public repo support policy:** this is an unofficial project; issues go to
  this repository only, never to Collabora/Google/Lenovo/MediaTek/upstream
  maintainers. Keep `../README.md`/`../SUPPORT.md` banners and issue templates.
- **DTB changes require cold boot/flash**; kexec ignores userspace `--dtb`
  and `kexec_load -c` hangs without `CONFIG_PROC_KCORE`.
- **Live SSH edits are not reproducible**; put changes in overlay/provisioning
  and rebuild.
