# Navi handoff — next session

Date: 2026-12-28 (kernel #28 VCP fix + config-only BT RFCOMM/UINPUT enablement; Arch image `9ca0e2fa...` reflashed and validated; wired headset, Bluetooth HFP/HSP, and Vulkan live tests done).

## Current truth

- **Kernel:** `linux-mtk-wip`, branch `audio_bringup`, **28 logical commits**
  clean at `4e4275742122` on baseline `origin/wip/mtk/mtk-staging`
  `f767ef494187`; kernel `7.3.0-rc5-next-20260928+`; diff sha256
  `c0d6cfe84e50b4d585789c2e7b803cd22857f1ff0f7704c23e4362b2d3e7fbad`.
  Commit #28 fixes VCP suspend/resume status register offsets (no VCP timeout
  warnings since boot). **Config-only update 2026-12-28 (no kernel source
  diff):** `CONFIG_BT_RFCOMM=y`, `CONFIG_INPUT_UINPUT=y` (were `=m` with no
  module tree; blocked BT HFP/HSP and BlueZ AVRCP `uinput`). `check-navi-config.sh`
  now asserts **102** Navi-required built-ins; no module tree shipped.
  Standalone self-contained git copy `arch-navi/kernel/linux-mtk-wip/`
  (verified synced). Patch inventory/upstream table: `KERNEL_PATCHES.md`,
  `arch-navi/kernel/UPSTREAM_STATUS.md`.
- **Latest Arch Linux ARM + KDE Plasma image: built 2026-12-28, reflashed and
  hardware-validated 2026-12-28.** Kernel build **#57** (28 commits, config
  enablement).
  - full image `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
    `9ca0e2fa93072554fcc19db712bc1d578a5ee619f766b94657283fd45a06862b`
    (5,555,355,136 B)
  - rootfs `a5e909bf68190a8b3b53c779e9258015224fe5889467566b4d9c84b2f908e878`
    (4,744,806,400 B); kpart
    `0ac0c7bb12a7b4288a3f4c99898197ff82a7738a478659b3fd4f475ce345c607`
    (20,471,808 B); bootpart
    `3f53dbd9104918e61193aa904a1ee9f64daf54e61b9138a38353f7473b1140ac`
  - kernel `arch-navi/boot/Image-wip95` sha256
    `9bd77f55ecffc32d0848f4476dce1b0456d82b985cf6878902242ea989ae82f1`
  - manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`; preflight passed
  - includes ChromeOS-parity UCM ceilings: Speaker Digital Volume **231**
    (-6 dB), DAC1 Playback Volume **127** (0 dB), CBJ Boost **28** (+30 dB),
    STO1 ADC Capture **24,24**, software default sink volume 0.40; stock
    PipeWire cubic curve, **no extra user service** (user preference; 25%
    tested acceptable); plus `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y`
    and all prior Arch/KDE/audio fixes.
  - previous image `cd3816a6...` (kernel build #56/#28) is the currently
    running device image and is archived under
    `work/archive/navi-arch-cd3816a6/`; older validated cleanup image
    `c8381f47...` (kernel #53) archived under `work/archive/navi-arch-c8381f47/`.
    Debian wip95 remains the validated fallback in `work/`.
- **Known-good Debian fallback (full-flash validated 2026-12-26): wip95**
  - image `work/navi-debian-wip95.img` sha256
    `5a0ff51ead7686e0576e0f2475871a4f493a199d5ca7aab9c8600c12a4a2a9c5`
  - bootpart `627c3e36...`, kpart `a4afb65f...`, Image `292e8797...`
  - manifest `work/builds/wip95/`; logs
    `work/logs-wip95-fullflash-validation/notes.md`; base
    `work/navi-debian-provisioned-base.img`; snapshot
    `work/rootfs-snapshot-wip95.btrfs`.
- **Current device state (2026-12-28 after reflash):** SSH `linux@<device-ip>`;
  running image `9ca0e2fa...` (kernel build #57), user logged into Plasma.
  Config verified: `CONFIG_BT_RFCOMM=y`, `CONFIG_INPUT_UINPUT=y`, `/dev/uinput`
  present, no module tree; 0 failed units; status `per-unit-vpd`; Speaker
  ceiling 231, headphone DAC1 127 when wired headset plugged, CBJ 28, STO1 24.
  Soundcore Life A3i re-paired/connected (A2DP AAC, volume 0.15) with HFP mSBC
  + CVSD profiles available; wired headset still plugged (jacks on). Live
  `vulkan-panfrost` installed via pacman (test-only, **not yet baked into
  image**): Vulkan panvk works (`vkcube` rc=0). Logs
  `arch-navi/logs/audio-stress-20261228/new-image-RESULTS.md`,
  `new-image-*.txt`, `arch-navi/logs/vulkan-test-20261228/`.
- **Arch/audio validation completed 2026-12-28 on `cd3816a6` (new image
  carries the same rootfs changes + config enablement):**
  - Autonomous audio validation logs `arch-navi/logs/audio-validation-20261228/`,
    results `work/audio-validation-20261228/RESULTS.md`: boot 0 failed units,
    VPD/per-unit calibration/cache, safe-defaults fallback regressions, quiet
    CLI/desktop playback+capture (`pw-play`/`aplay`/`paplay`/`mpv`/`ffplay`/
    GStreamer), 44.1/48 kHz/stereo/4ch, RTC s2idle cycles with PipeWire/audio
    preserved, sustained ~4.5 min quiet loop.
  - Physical wired headset: jack detection/profile switch, quiet headphone
    playback, headset mic speech capture, s2idle with headset plugged,
    unplug restore. Physical media keys tested via PipeWire monitor
    (volume/mute/mic-mute, never >1.0, ceilings unchanged).
  - Browser playback user-verified on internal speakers, wired headphones,
    and Bluetooth.
  - ChromeOS audio config extracted read-only from ROOT-A
    (`/etc/cras/navi/sof-mt8196_tas2563_5682.card_settings`, ChromeOS UCM);
    speaker explicit curve, headphone 0.70 dB/%, mic gains copied. Values
    live-tested; user confirmed much louder and 25% headphone acceptable.
  - **Speaker protection stress PASS** (`arch-navi/logs/audio-stress-20261228/RESULTS.md`,
    `stress-run.txt`): ~84 s at Speaker 231/software 100% (warm-up ramp
    0.35→1.00, then 100 Hz full-scale 16 s, 1 kHz full-scale 26 s, pink noise
    26 s). Max SoC thermal ≤39 °C; no TAS/TASDEV/I2C/ASoC/kernel errors;
    controls unchanged; 0 failed units; post-stress 660 Hz DMIC capture clean.
    Caveats: no direct TAS die-temp/fault telemetry; battery current monitor
    typo (not captured); `tas2563_cal_0x*.bin` absent → DSP default calibration;
    short run, not long thermal soak.
  - **Bluetooth (2026-12-28):** A2DP AAC playback before/after reconnect and
    post-s2idle PASS (`success=2 fail=0`, same boot/PIDs, card/sink/profile
    preserved). Stock image had no HFP/HSP: BlueZ
    `socket(STREAM, RFCOMM): Protocol not supported`; temporary `rfcomm.ko`
    exposed `headset-head-unit` (mSBC) and CVSD profiles; profile switch worked
    (16 kHz mono sink + 48 kHz float source); HFP capture non-silent (peak
    0.187, RMS 0.0053); HFP playback rc=0. Logs
    `arch-navi/logs/audio-stress-20261228/` (`bt-a2dp-reconnect.txt`,
    `bt-hfp-profiles.txt`, `bt-hfp-test.txt`, `bt-s2idle.txt`).
- **Build/preflight workflow:** `arch-navi/arch-rootfs/build-arch-image.sh`
  rebuilds rootfs/kpart/bootpart/full image from workspace overlay+firmware;
  `arch-navi/tools/preflight-arch.sh` checks artifacts/config/kernel/chroot/
  firmware/docs; `arch-navi/tools/check-kernel.sh` verifies 28 commits/diff
  hash/config sync/patch series/upstream table; `check-docs.sh --sync` mirrors
  top-level docs to `arch-navi/docs/`. Flash via
  `arch-navi/tools/flash-navi-arch-image.sh /dev/sdX`, verify via
  `verify-navi-arch-usb.sh`.

## Immediate next steps

1. **New image `9ca0e2fa...` validation — DONE 2026-12-28** (see above):
   built-in RFCOMM/UINPUT, `/dev/uinput`, no RFCOMM errors; wired headset
   normal speech clean (second sample 0 clipped; first had brief 0.007% peaks);
   Bluetooth HFP/HSP mSBC/CVSD profiles, HFP cue/capture non-silent, A2DP
   reconnect/profile switch, s2idle BT/HFP `success=1 fail=0` with post-resume
   HFP switch/capture; card falls back to A2DP after suspend and HFP re-switches
   fine; one non-fatal SCO unknown-handle line. Vulkan live-tested via
   `vulkaninfo --summary` + `vkcube --c 180` (Wayland rc=0, panvk).
   **Remaining:** bake `vulkan-panfrost` (+ implicit layers) into Arch rootfs
   package list/image on next rebuild; check HFP speech quality/level by ear if
   desired (capture was non-silent, low-moderate level, no clipping).
2. **Dock/DP audio gate:** DP-1 currently disconnected; needs dock/external
   monitor connected. Verify ANX7625 DP audio playback, hotplug routing, and
   post-s2idle/replug recovery.
3. **Bake Vulkan package into image:** add `vulkan-panfrost` (and
   `vulkan-mesa-implicit-layers` dependency) to Arch rootfs/package manifest;
   live-installed only on current device, so future reflash loses it unless
   baked. Consider optional `vulkan-swrast` fallback only if desired.
4. **Volume-safety / production policy — DECIDED 2026-12-28:** user chose to
   leave as-is: keep fixed ChromeOS-parity UCM ceilings + stock PipeWire cubic
   curve, **no extra clamp service**. Residual risk explicitly documented:
   `>100%` PipeWire software volume not clamped; raw ALSA (`/dev/snd/controlC0`
   rw for `linux`/audio ACL) can set Speaker Digital Volume max 255 (+6 dB,
   12 dB above ChromeOS max) and higher mic gains/DSP controls; headphone DAC1
   raw max = current ChromeOS max 127. Final audio sign-off only needs dock/DP
   gate if hardware becomes available.
5. **Longer audio soak:** optional longer speaker stress/thermal soak and
   repeated s2idle audio soak (only short full-scale stress and ~4.5 min quiet
   loop done; no direct TAS fault telemetry).
6. **Internal UFS rootfs/boot migration** (largest structural item): plan
   partitions/boot with depthcharge; keep recovery USB; never modify
   SPI/GBB/VPD/firmware.
7. **Update/rollback workflow:** parameterize `build-arch-image.sh` and
   hardcoded KREL/baseline/28-commit/diff-hash checks; add KernelA/B slot
   update + rollback helper (pacman handles userspace; watch UCM/firmware
   ownership).
8. **Optional follow-ups:** HEVC hardware encode (broken `cores=0 dpb=0`; do
   not use), Discover no-backend startup log, UVC `/dev/videoN` numbering
   instability, DRM vblank warning, `pam_lastlog2` SQLite lock, VP9/AV1/GStreamer
   MM21 caveat, battery-limit UI, portal warnings, longer s2idle power work.
9. **When 7.4-based Collabora staging appears:** drop obsolete #04/#10/#11,
   rebase #8, carry staging-only commits, regenerate patch series/manifests
   (keep 28 commits/config sync).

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
- One logical change per kernel commit; keep kernel diff hash/28-commit series
  synced; repo clean; archive prior image/docs before replacing.
- Live SSH edits are not reproducible; put rootfs changes in
  `arch-navi/overlay/` (Arch) or `work/rootfs-provision/` (Debian reference)
  and rebuild.
- Host secrets: Arch personal image contains WiFi PSK/SSH key/default
  password; use `NAVI_GENERIC=1`/`--generic` or strip `overlay/private/`
  before sharing.
- Docs: top-level markdown canonical; sync `arch-navi/docs/` with
  `check-docs.sh --sync`; pre-rewrite snapshot
  `work/archive/docs-audio-parity-20261228/`.
