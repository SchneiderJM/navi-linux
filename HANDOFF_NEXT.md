# Navi handoff — next session

Date: 2026-12-28 (kernel #29 EXDMA runtime-PM fix; Arch image `e33431b0...`
reflashed and validated for external-monitor hotplug with hardware cursor;
docs audit refreshed).

## Current truth

- **Kernel:** `linux-mtk-wip`, branch `audio_bringup`, **29 logical commits**
  clean at `bdea7e9470d6f3e4577e4c4f6a42fe44d8233e46` on baseline
  `origin/wip/mtk/mtk-staging` `f767ef494187`; kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `e3983e086270ab0268c90ffad1f697c40a759e0f111b4e441f93c011f291c297`;
  33 files = 29 C/header/Makefile/Kconfig + 4 DTS. Commit #28 fixes VCP
  suspend/resume status register offsets; commit #29 (`drm/mediatek: keep
  EXDMA device runtime-resumed while active`) keeps every EXDMA layer device
  and its shared SMI LARB active for the CRTC lifetime (fixes external-monitor
  unplug hardware-cursor corruption/SMMU faults). **Config-only update
  2026-12-28 (no kernel source diff):** `CONFIG_BT_RFCOMM=y`,
  `CONFIG_INPUT_UINPUT=y`; `check-navi-config.sh` asserts **102** built-ins.
  Standalone self-contained git copy `arch-navi/kernel/linux-mtk-wip/`
  (verified synced at same HEAD). Patch inventory/upstream table:
  `KERNEL_PATCHES.md`, `arch-navi/kernel/UPSTREAM_STATUS.md`;
  patch series 29 files in `work/patch-series-audio_bringup/` and
  `arch-navi/kernel/patch-series-audio_bringup/`.
- **Latest Arch Linux ARM + KDE Plasma image: built, reflashed and
  hardware-validated 2026-12-28.** Kernel build **#58** (29 commits,
  config enablement + #29 EXDMA runtime PM).
  - full image `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
    `e33431b0d09fa2a0264b162afb4640e33bab709abefa6afe5937a457c09c61a2`
    (5,555,355,136 B)
  - rootfs `2a74601ec68dbad1db77f660cef66646fdd5accb5a8082a42758d06916cf830c`
    (4,744,806,400 B); kpart
    `e4296d64acee5b6f3f1f117469b2ad5ac3535fd138eafbd833716fe5ca8aaa6f`
    (20,471,808 B); bootpart
    `e5ef49cae9179706106d174d18ff0571f0551653be0fe310e33140a4ef0d3901`
  - kernel `arch-navi/boot/Image-wip95` sha256
    `0d275c3ed99a5772f29664ff5aa86fc408ce38909c70926141af2830d29c8e49`
  - manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`; preflight passed
  - includes ChromeOS-parity UCM ceilings: Speaker Digital Volume **231**
    (-6 dB), DAC1 Playback Volume **127** (0 dB), CBJ Boost **28** (+30 dB),
    STO1 ADC Capture **24,24**, software default sink volume 0.40; stock
    PipeWire cubic curve, **no extra user service** (user preference; 25%
    tested acceptable); plus `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y`
    and all prior Arch/KDE/audio fixes.
  - **Current image validation (2026-12-28):** hardware cursor active (no
    `KWIN_FORCE_SW_CURSOR`, no software-cursor drop-in), external monitor
    plug/unplug keeps internal eDP clean; cursor EXDMA `32880000` active,
    external EXDMA `328b0000` suspended, shared LARB21 `32a90000.larb`
    active, no SMMU faults/`F_TRANSLATION`/vblank timeout; logs
    `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
    Audio status reports `per-unit-vpd` with outputs muted-safe-defaults at
    boot. Current image has **no Vulkan ICD package** and no persisted
    Bluetooth pairing; audio/BT/Vulkan validation below was done on previous
    image `9ca0e2fa...` with the same rootfs/audio/BT config.
  - previous image `9ca0e2fa...` (kernel build #57/#28) carried the
    audio/BT/Vulkan validation and is archived under
    `work/archive/navi-arch-9ca0e2fa/`; older `cd3816a6...` (kernel build
    #56/#28) archived under `work/archive/navi-arch-cd3816a6/`; older
    validated cleanup image `c8381f47...` (kernel #53) archived under
    `work/archive/navi-arch-c8381f47/`. Debian wip95 remains the validated
    fallback in `work/`.
- **Known-good Debian fallback (full-flash validated 2026-12-26): wip95**
  - image `work/navi-debian-wip95.img` sha256
    `5a0ff51ead7686e0576e0f2475871a4f493a199d5ca7aab9c8600c12a4a2a9c5`
  - bootpart `627c3e36...`, kpart `a4afb65f...`, Image `292e8797...`
  - manifest `work/builds/wip95/`; logs
    `work/logs-wip95-fullflash-validation/notes.md`; base
    `work/navi-debian-provisioned-base.img`; snapshot
    `work/rootfs-snapshot-wip95.btrfs`.
- **Current device state (2026-12-28 after reflash):** SSH
  `linux@<device-ip>`; running image `e33431b0...` (kernel build #58), user
  logged into Plasma Wayland/KWin with hardware cursor; external DP currently
  disconnected after clean unplug test; no SMMU/vblank faults in kernel log;
  `navi-audio-status` = `per-unit-vpd`, outputs muted-safe-defaults; no baked
  Vulkan ICD and no paired Bluetooth devices on this fresh reflash. Logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification.txt` and
  `new-image-verification-post.txt`.
- **Repo check 2026-12-28:** `git fetch origin` changed nothing;
  `wip/mtk/mtk-staging` is still `f767ef494187` (2026-12-01); no
  `mediatek-v7.4` branch exists yet. Latest repo branch is `mediatek-v7.3`
  tip `325b60ff5a26` (2026-12-16), which predates local work but is newer
  than our baseline.
- **Arch/audio validation completed 2026-12-28 on previous images
  `cd3816a6...` and `9ca0e2fa...` (same rootfs/audio/BT config carried into
  current `e33431b0...`):**
  - Autonomous audio validation logs `arch-navi/logs/audio-validation-20261228/`,
    results `work/audio-validation-20261228/RESULTS.md`: boot 0 failed units,
    VPD/per-unit calibration/cache, safe-defaults fallback regressions, quiet
    CLI/desktop playback+capture (`pw-play`/`aplay`/`paplay`/`mpv`/`ffplay`/
    GStreamer), 44.1/48 kHz/stereo/4ch, RTC s2idle cycles with PipeWire/audio
    preserved, sustained ~4.5 min quiet loop.
  - Physical wired headset: jack detection/profile switch, quiet headphone
    playback, headset mic speech capture, s2idle with headset plugged,
    unplug restore; media keys tested via PipeWire monitor (never >1.0).
    New-gain headset-mic re-test on `9ca0e2fa...`: normal speech clean (peak
    3551, 0 clipped); first loud/close sample had brief 0.007% peaks; kept
    CBJ 28 / STO1 24.
  - ChromeOS audio config extracted read-only from ROOT-A
    (`/etc/cras/navi/sof-mt8196_tas2563_5682.card_settings`, ChromeOS UCM);
    speaker/headphone/mic gains copied; user confirmed much louder and 25%
    headphone acceptable.
  - **Speaker protection stress PASS** (`arch-navi/logs/audio-stress-20261228/RESULTS.md`,
    `stress-run.txt`): ~84 s at Speaker 231/software 100% (ramp 0.35→1.00,
    100 Hz full-scale 16 s, 1 kHz 26 s, pink 26 s). Max SoC thermal ≤39 °C;
    no TAS/TASDEV/I2C/ASoC/kernel errors; post-stress DMIC capture clean.
    Caveats: no direct TAS die-temp/fault telemetry; battery current monitor
    typo; `tas2563_cal_0x*.bin` absent → DSP default calibration; short run.
  - **Bluetooth:** A2DP AAC playback/reconnect/post-s2idle PASS. HFP/HSP
    blocked on old image by missing RFCOMM, proven with temporary `rfcomm.ko`
    then fixed permanently by config; on `9ca0e2fa...`: built-in
    RFCOMM/UINPUT, mSBC+CVSD profiles, HFP cue/capture non-silent, A2DP
    reconnect/profile switch, s2idle BT/HFP `success=1 fail=0`, post-resume
    HFP switch/capture (card defaults back to A2DP after resume); one
    non-fatal SCO unknown-handle line.
  - **Vulkan live test (`9ca0e2fa...`):** installed `vulkan-panfrost` +
    `vulkan-mesa-implicit-layers`; `vulkaninfo --summary` sees
    Mali-G925-Immortalis MC11 / `panvk` / Mesa 26.3.3 / API 1.4.363 (expected
    non-conformant warning); `vkcube --c 180` on Wayland rc=0, no panthor
    errors. Package not baked; current `e33431b0...` lacks the ICD.
    Logs `arch-navi/logs/vulkan-test-20261228/vulkan-live-test.txt`.
- **Build/preflight workflow:** `arch-navi/arch-rootfs/build-arch-image.sh`
  rebuilds rootfs/kpart/bootpart/full image from workspace overlay+firmware;
  `arch-navi/tools/preflight-arch.sh` checks artifacts/config/kernel/chroot/
  firmware/docs; `arch-navi/tools/check-kernel.sh` verifies 29 commits/diff
  hash/config sync/patch series/upstream table; `check-docs.sh --sync` mirrors
  top-level docs to `arch-navi/docs/`. Flash via
  `arch-navi/tools/flash-navi-arch-image.sh /dev/sdX`, verify via
  `verify-navi-arch-usb.sh`.

## Immediate next steps

1. **Display hardware-cursor fix — DONE 2026-12-28:** commit #29 fixed
   external-monitor unplug corruption/SMMU faults; current image `e33431b0...`
   reflashed and validated with hardware cursor (no software-cursor workaround
   needed; drop-in removed). Docs/patch series/UPSTREAM_STATUS/manifests
   updated; archive pre-audit docs at
   `work/archive/docs-pre-display-runtimepm-20261228/`. Remaining display
   checks: external DP resume/replug after real s2idle with dock+monitor;
   multi-monitor scaling/rotation UX.
2. **Dock/DP audio gate:** DP-1 disconnected; needs dock/external monitor.
   UCM HDMI draft was reverted after the display bug; re-implement
   `SectionDevice."HDMI"` (`PlaybackPCM hw:${CardId},1`,
   `JackControl "HDMI Jack"`, DL2→I2SOUT3_CH1/2 csets) and verify ANX7625
   DP audio playback, hotplug routing, and post-s2idle/replug recovery.
3. **Bake Vulkan package into image:** add `vulkan-panfrost` (and
   `vulkan-mesa-implicit-layers` dependency) to Arch rootfs/package manifest;
   currently live-only on `9ca0e2fa...` and absent from current
   `e33431b0...`. Rebuild image and update manifest/docs; consider optional
   `vulkan-swrast` fallback only if desired.
4. **Volume-safety / production policy — DECIDED 2026-12-28:** keep fixed
   ChromeOS-parity UCM ceilings + stock PipeWire cubic curve, **no extra clamp
   service**. Residual risk documented: `>100%` PipeWire software volume not
   clamped; raw ALSA (`/dev/snd/controlC0` rw for `linux`/audio ACL) can set
   Speaker Digital Volume max 255 (+6 dB, 12 dB above ChromeOS max) and higher
   mic gains/DSP controls; headphone DAC1 raw max = current ChromeOS max 127.
5. **Audio/BT re-validation on current or next image:** current `e33431b0...`
   carries the same rootfs/audio/BT config as validated `9ca0e2fa...`, but
   live Bluetooth pairing and live-installed Vulkan package reset on reflash;
   re-pair/re-test HFP/A2DP and clean boot if desired. Optional longer full-scale/
   thermal soak and repeated s2idle audio soak; final production audio
   sign-off after dock/DP gate.
6. **Internal UFS rootfs/boot migration** (largest structural item): plan
   partitions/boot with depthcharge; keep recovery USB; never modify
   SPI/GBB/VPD/firmware.
7. **Update/rollback workflow:** parameterize `build-arch-image.sh` and
   hardcoded KREL/baseline/29-commit/diff-hash checks; add KernelA/B slot
   update + rollback helper (pacman handles userspace; watch UCM/firmware
   ownership).
8. **Optional follow-ups:** HEVC hardware encode (broken `cores=0 dpb=0`; do
   not use), Discover no-backend startup log, UVC `/dev/videoN` numbering
   instability, DRM vblank warning, `pam_lastlog2` SQLite lock, VP9/AV1/GStreamer
   MM21 caveat, battery-limit UI, portal warnings, longer s2idle power work.
9. **When 7.4-based Collabora staging appears:** drop obsolete #04/#10/#11,
   rebase/recheck #08, recheck/drop #29 when upstream runtime-resumes all
   EXDMA layer devices/shared LARBs, carry staging-only commits, regenerate
   patch series/manifests (keep 29 commits/config sync unless obsoleted).

## Cautions / constraints

- **Audio ceilings (user-approved 2026-12-28):** Speaker Digital Volume 231
  (-6 dB), Headphone DAC1 127 (0 dB), CBJ Boost 28 (+30 dB), STO1 ADC 24;
  software default 0.40; stock PipeWire cubic curve, no helper service. Headphone
  path has no DSP protection (only internal speakers have TAS2563 DSP); user
  accepted ChromeOS max after testing; raising beyond ChromeOS maxima still
  requires explicit approval. Keep outputs muted/off on boot; safe-defaults
  fallback when VPD/cache missing.
- Never write internal ChromeOS storage (`/dev/sda*`) without a plan; never
  modify firmware/SPI/GBB/VPD; keep recovery USB.
- Use DT/enablement over kernel source patches when possible; must tell user
  before kernel patches; document patches for unwinding. Config-only enablement
  (e.g. `CONFIG_BT_RFCOMM=y`) is preferred over module trees.
- One logical change per kernel commit; keep kernel diff hash/29-commit series
  synced; repo clean; archive prior image/docs before replacing.
- Live SSH edits are not reproducible; put rootfs changes in
  `arch-navi/overlay/` (Arch) or `work/rootfs-provision/` (Debian reference)
  and rebuild.
- Host secrets: Arch personal image contains WiFi PSK/SSH key/default
  password; use `NAVI_GENERIC=1`/`--generic` or strip `overlay/private/`
  before sharing.
- Docs: top-level markdown canonical; sync `arch-navi/docs/` with
  `check-docs.sh --sync`; pre-rewrite snapshots
  `work/archive/docs-pre-display-runtimepm-20261228/`,
  `work/archive/docs-volume-policy-20261228/`,
  `work/archive/docs-vcp-fix-20261228/`.
