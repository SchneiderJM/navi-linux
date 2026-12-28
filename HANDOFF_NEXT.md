# Navi handoff — next session

Date: 2026-12-28. **Start here**, then follow the links below rather than
duplicating detail.

## Read in this order

1. `NAVI_BRINGUP.md` — current status, hardware scope, build/flash/device
   workflow, paths, doc map.
2. `CHECKPOINT.md` — current image/kernel artifact hashes and inventory.
3. `REMAINING_WORK.md` — open priorities and audio production-release gates.
4. `DISPLAY_BRINGUP.md` — display chain and #29 hardware-cursor unplug fix.
5. `arch-navi/ARCH_KDE.md` — Arch image build/flash and validation details.
6. `KERNEL_PATCHES.md` + `arch-navi/kernel/UPSTREAM_STATUS.md` — patch
   inventory, unwind rules, upstream checks.
7. `daily_driver_readiness.md` — per-feature laptop readiness matrix.

## Current state (2026-12-28)

- **Kernel:** `linux-mtk-wip`, branch `audio_bringup`, clean at **29 commits**
  `bdea7e9470d6` on baseline `f767ef494187`; diff sha256 `e3983e08...`.
  #28 fixes VCP suspend register offsets; #29 keeps EXDMA layer devices
  runtime-resumed for shared SMI LARBs (fixes external-monitor unplug
  hardware-cursor corruption/SMMU faults). Standalone clone synced at
  `arch-navi/kernel/linux-mtk-wip/`. Config-only `CONFIG_BT_RFCOMM=y` +
  `CONFIG_INPUT_UINPUT=y`; 102 built-ins asserted.
- **Current Arch image:** `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `e33431b0d09fa2a0264b162afb4640e33bab709abefa6afe5937a457c09c61a2`
  (kernel build #58; other artifact hashes in `CHECKPOINT.md`). Reflashed and
  hardware-validated 2026-12-28 for hardware-cursor external-monitor
  plug/unplug: hardware cursor plane active, no software-cursor drop-in,
  LARB21 active, cursor EXDMA active while external EXDMA suspended, no SMMU
  faults/vblank timeout. Device reports 0 failed system/user units,
  `/dev/uinput`, `per-unit-vpd` audio with outputs muted-safe-defaults.
  Evidence/logs: `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
- **Previous image:** `9ca0e2fa...` (kernel build #57) carried the full
  2026-12-28 audio/BT/Vulkan validation; archived under
  `work/archive/navi-arch-9ca0e2fa/`. Current `e33431b0...` has the same
  rootfs/audio/BT config, but a fresh reflash has no baked Vulkan ICD
  (`vulkan-panfrost` absent) and no persisted Bluetooth pairing.
- **Device:** SSH `linux@<device-ip>` (clear `/tmp/navi_known_hosts` after
  each reflash); user `linux`/`changeme`; passwordless sudo; rootfs on USB.
  Currently booted to Plasma Wayland/KWin with external monitor disconnected
  after the clean unplug test.
- **Debian fallback:** `work/navi-debian-wip95.img` (sha256 `5a0ff51e...`),
  full-flash validated 2026-12-26.
- **Upstream repo check (2026-12-28):** `wip/mtk/mtk-staging` unchanged at
  `f767ef494187` (2026-12-01); no `mediatek-v7.4` branch yet; latest
  `mediatek-v7.3` is `325b60ff5a26` (2026-12-16, predates local work).
- **Docs archive:** pre-audit snapshot at
  `work/archive/docs-pre-display-runtimepm-20261228/`; pre-trim handoff at
  `work/archive/docs-handoff-minimal-20261228/`.

## Next steps (priority order)

1. **Dock/DP audio gate (automated path validated 2026-12-28):** with
   dock+monitor connected on image `e33431b0...`, UCM `SectionDevice."HDMI"`
   (`PlaybackPCM hw:${CardId},1`, `JackControl "HDMI Jack"`, DL2→I2SOUT3_CH1/2
   csets) + WirePlumber rule `60-navi-hdmi-format.conf` (`audio.format =
   "S24_32LE"`, because ANX7625 rejects S32 width) gives an HDMI sink with
   `HDMI Jack` on; quiet cue rc=0 (`width 24`, no ASoC errors); RTC s2idle
   `success=2 fail=0` preserved sink/jack and post-resume cue rc=0. Overlay
   updated (UCM + WirePlumber rule), **image not rebuilt yet**. Pending: user
   audible confirmation on monitor speakers, physical unplug/replug jack test,
   optional pinctrl `aud_gpio_i2s3_off` DT fix (`bias-pull-down =
   <MTK_PUPD_SET_R1R0_10>`; bare `bias-pull-down` on R1R0 pins logs `Invalid
   pull argument`/`POST_PMD: I2S3_PIN event failed: -22` but does not block
   playback), rebuild image. Logs
   `arch-navi/logs/audio-validation-20261228/dp-audio-*`.
2. **Bake Vulkan package:** add `vulkan-panfrost` +
   `vulkan-mesa-implicit-layers` to Arch rootfs/package manifest, rebuild
   image, update manifest/docs. Live test passed on `9ca0e2fa...`; current
   image lacks the package/ICD.
3. **Optional audio/BT re-validation + soak:** current `e33431b0...` carries
   the same audio/BT config but pairing/Vulkan install reset on reflash;
   re-pair/re-test if desired. Longer speaker thermal soak and repeated audio
   s2idle soak remain optional; final audio sign-off after dock/DP gate.
4. **Internal UFS rootfs/boot migration** (largest structural item): plan
   partitions/boot with depthcharge; keep recovery USB; never modify
   firmware/SPI/GBB/VPD.
5. **Update/rollback workflow:** parameterize `build-arch-image.sh` and
   hardcoded KREL/baseline/29-commit/diff-hash checks; add KernelA/B slot
   update/rollback helper (pacman handles userspace; watch UCM/firmware
   ownership).
6. **Optional follow-ups:** HEVC hardware encode (`cores=0 dpb=0`; do not
   use), Discover no-backend startup log, UVC `/dev/videoN` numbering,
   DRM vblank warning, `pam_lastlog2` lock, VP9/AV1/GStreamer MM21 caveat,
   battery-limit UI, portal warnings, lower s2idle power.
7. **When 7.4-based staging appears:** drop #04/#10/#11, rebase/recheck #08,
   recheck/drop #29 when upstream handles EXDMA layer runtime PM/shared
   LARBs; regenerate patch series/manifests; keep 29 commits/config sync if
   still needed.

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
  never modify firmware/SPI/GBB/VPD; keep ChromeOS recovery USB.
- **Arch rootfs changes** go through `arch-navi/overlay/` +
  `build-arch-image.sh`, not live SSH. Flash with
  `arch-navi/tools/flash-navi-arch-image.sh /dev/sdX`, verify with
  `verify-navi-arch-usb.sh`.
- **Personal image contains unit secrets** (WiFi PSK, SSH key, default
  passwords); do not distribute. Use `NAVI_GENERIC=1`/`--generic` for
  sanitized rebuilds.
- **DTB changes require cold boot/flash**; kexec ignores userspace `--dtb`
  and `kexec_load -c` hangs without `CONFIG_PROC_KCORE`.
- **Live SSH edits are not reproducible**; put changes in overlay/provisioning
  and rebuild.
