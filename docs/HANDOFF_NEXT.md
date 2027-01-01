# Navi handoff — next session

Date: 2026-12-31. **Start here**, then follow the links below rather than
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
  for dev, but battery KCM no longer relies on it); rootfs on USB. Device runs
  the clean-flashed `424c0400...` image. SDDM password login, SDDM fingerprint
  login, KDE enrollment, and KScreenLocker Meta+L unlock were validated on the
  clean flash 2027-01-01 (same config live-validated 2026-12-31 on the prior
  flash with the live PAM fix); battery KCM/CLI was live-validated 2026-12-31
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

1. **Clean test flash of `424c0400...`** (PAM fix baked in): flash via
   `arch-navi/tools/flash-navi-arch-image.sh`, verify with
   `verify-navi-arch-usb.sh`, reboot, and confirm SDDM password + fingerprint
   login and KScreenLocker Meta+L unlock on the clean image (the same code was
   validated live on the previous flashed image with the live PAM fix). After
   validation, push local commit `f844b2b` (and confirm origin/main state).
2. **Optional audio/BT re-validation + soak:** audio/BT config is carried in
   current images; Bluetooth pairing resets on reflash, so re-pair/re-test if
   desired. 3/3 RTC s2idle cycles passed 2026-12-29; longer speaker thermal
   soak, audio s2idle soak, and final audio sign-off remain optional.
3. **Internal UFS rootfs/boot migration** (largest structural item):
   read-only inventory + staged plan done (`UFS_MIGRATION_PLAN.md`); no UFS
   writes performed. Keep recovery USB; do not modify firmware/SPI/VPD; dev-mode
  GBB flag changes only via `dev_mode_tweaks/README.md` (currently unapplied: flags
  `0x0`; includes Ti50 CCD/SuzyQ recovery prep/backup/rehearsal).
4. **Update/rollback workflow:** kernel metadata is parameterized
   (`arch-navi/kernel/kernel-{baseline,release}`,
   `refresh-kernel-metadata.sh`); `update-usb-kernel.sh` supports backed-up
   KernelA/B + bootpart update/rollback, verified against an image copy only
   (not live USB hardware). Design/back-up matrix in
   `UPDATE_ROLLBACK_PLAN.md`. Pacman handles userspace; watch UCM/firmware
   ownership.
5. **Optional follow-ups:** HEVC hardware encode (`cores=0 dpb=0`; deferred
   2027-01-01 — leave alone and re-test only after future kernel/firmware
   updates; Linux v7.4 mainline has no MT8196 VCP encoder support), Discover
   no-backend startup log, UVC `/dev/videoN` numbering,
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
- **Never write internal ChromeOS storage** (`/dev/sda*`) without a plan;
  do not modify firmware/SPI/VPD; GBB dev-mode flags only via
  `dev_mode_tweaks/README.md`; keep ChromeOS recovery USB.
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
