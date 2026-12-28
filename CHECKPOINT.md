# Navi bring-up checkpoint — Debian wip95 + Arch/KDE (2026-12-28; kernel #29, display runtime-PM fix)

This project directory holds the known-good **Debian wip95** Navi bring-up
checkpoint plus the self-contained **Arch Linux ARM + KDE Plasma** workspace
under `arch-navi/`.

## Current status

- Device: running the reflashed Arch image `e33431b0...` (kernel build #58,
  29 commits, `audio_bringup`) since 2026-12-28; ChromeOS-parity UCM baked in,
  `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y` built in, `/dev/uinput` present,
  0 failed units. Hardware-cursor external-monitor plug/unplug validated
  clean (no corruption/SMMU faults; #29); `navi-audio-status` reports
  `per-unit-vpd` with outputs muted-safe-defaults at boot. Current image has
  no baked Vulkan ICD and no persisted Bluetooth pairing; audio/BT/Vulkan
  validation was done on previous image `9ca0e2fa...` with the same
  rootfs/audio/BT config.
- Kernel: `linux-mtk-wip` branch `audio_bringup`, **29 logical commits**, clean
  at `bdea7e9470d6` on baseline `f767ef494187`; kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `e3983e086270ab0268c90ffad1f697c40a759e0f111b4e441f93c011f291c297`.
  Commit #28 (`remoteproc: mediatek: vcp: fix suspend/resume status register
  offsets`) fixes VCP suspend/core-stop timeout warnings (hardware-tested in
  experimental #55 and warning-free since boot on #56/#57/#58). Commit #29
  (`drm/mediatek: keep EXDMA device runtime-resumed while active`) keeps each
  EXDMA layer device and its shared SMI LARB active across CRTC lifetime;
  fixes external-monitor unplug hardware-cursor corruption/SMMU faults
  (validated on current image). **Config-only update 2026-12-28:**
  `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y` (previously `=m` with no
  module tree, so HFP/HSP had no RFCOMM AT channel and BlueZ AVRCP `uinput`
  creation failed). No kernel source diff change from that config update;
  `check-navi-config.sh` asserts **102** built-ins (`=y`).
  Self-contained kernel git copy in `arch-navi/kernel/linux-mtk-wip/`.
- **Latest Arch Linux ARM + KDE Plasma image: built 2026-12-28, reflashed and
  hardware-validated 2026-12-28.** `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `e33431b0d09fa2a0264b162afb4640e33bab709abefa6afe5937a457c09c61a2`
  (5,555,355,136 B); rootfs `2a74601ec68dbad1db77f660cef66646fdd5accb5a8082a42758d06916cf830c`
  (4,744,806,400 B); kpart `e4296d64acee5b6f3f1f117469b2ad5ac3535fd138eafbd833716fe5ca8aaa6f`
  (20,471,808 B); bootpart `e5ef49cae9179706106d174d18ff0571f0551653be0fe310e33140a4ef0d3901`;
  kernel `Image-wip95` sha256
  `0d275c3ed99a5772f29664ff5aa86fc408ce38909c70926141af2830d29c8e49`
  (kernel build #58 / 29 commits, includes #29 EXDMA runtime PM,
  `CONFIG_BT_RFCOMM=y`, `CONFIG_INPUT_UINPUT=y`).
  Manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`; preflight passed.
  Includes ChromeOS-parity UCM (Speaker Digital Volume 231 / -6 dB, DAC1 127
  / 0 dB, CBJ Boost 28, STO1 ADC 24/24; stock PipeWire cubic curve, no extra
  service; software default volume 0.40).
  Current image validation (2026-12-28): hardware cursor active (no
  software-cursor drop-in/override), external monitor plug/unplug clean; cursor
  EXDMA `32880000` active, external EXDMA `328b0000` suspended, shared LARB21
  active, no SMMU faults/F_TRANSLATION/vblank timeout; logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
  Previous image `9ca0e2fa...` (kernel build #57/#28) carried audio/BT/Vulkan
  validation and is archived under `work/archive/navi-arch-9ca0e2fa/`;
  earlier `cd3816a6...` (kernel build #56/#28) archived under
  `work/archive/navi-arch-cd3816a6/`; validated cleanup image `c8381f47...`
  (kernel #53) archived under `work/archive/navi-arch-c8381f47/`.
  Debian wip95 remains full-flash-validated fallback in `work/`.
- **Audio validation (2026-12-28, on `cd3816a6` live image):** boot 0 failed
  units, VPD `per-unit-vpd`; quiet CLI/desktop playback + DMIC capture,
  `pw-play`/`aplay`/`paplay`/`mpv`/`ffplay`/GStreamer, VPD safe-defaults
  fallback, RTC s2idle cycles (`success=7 fail=0` total across runs) with audio
  state preserved, sustained ~4.5 min quiet loop, physical wired headphone
  playback/jack switching/headset-mic capture/pre-post-s2idle/unplug restore,
  physical media keys, browser playback on internal speakers/headphones/BT,
  ChromeOS parity values live-tested (user confirmed speakers and headphones
  much louder; 25% headphone acceptable), ChromeOS audio config extracted
  read-only from ROOT-A. **Speaker protection stress PASS** (2026-12-28,
  ~84 s full-scale at max ceiling 231 / software 100%; 100 Hz 16 s + 1 kHz
  26 s + pink 26 s; max SoC thermal 39 °C; no TAS/I2C/ASoC/kernel errors; post
  stress 660 Hz DMIC capture clean; caveats: no exposed TAS die-temp/fault
  telemetry, battery current not logged, `tas2563_cal_0x*.bin` absent so DSP
  default calibration, short run not long thermal soak). **Bluetooth:** A2DP
  AAC playback/reconnect/post-s2idle PASS; HFP/HSP blocked on stock image by
  missing RFCOMM, then proven on live device with temporary `rfcomm.ko`
  (MSBC + CVSD profiles appear, HFP capture non-silent, HFP playback rc=0);
  permanent built-in config is in previous image `9ca0e2fa...` (same config
  in current `e33431b0...`), reflashed and validated 2026-12-28 (see validation
  below).
  **New-image validation (2026-12-28, on previous image `9ca0e2fa...`):**
  kernel build #57 config verified
  (`/proc/config.gz`, `/dev/uinput`, RFCOMM built-in); wired headset normal
  speech with CBJ 28/STO1 24 had 0 clipped samples (peak 3551); Bluetooth
  HFP/HSP mSBC + CVSD profiles appeared with no RFCOMM error, HFP capture
  non-silent, cue playback rc=0, A2DP reconnect restored profiles/playback,
  s2idle `success=1 fail=0` preserved BT/card/PIDs and post-resume HFP switch
  + capture worked (card defaults back to A2DP after resume; bluetoothd logs
  benign gateway/reconnect messages; one non-fatal SCO unknown-handle line).
  Vulkan live-tested: installed `vulkan-panfrost`, `vulkaninfo --summary`
  enumerates `Mali-G925-Immortalis MC11` / `panvk` / Mesa 26.3.3 / API 1.4.363
  (non-conformant warning), `vkcube --c 180` on Wayland rc=0 with no panthor
  errors; package not yet baked into image (current `e33431b0...` has no
  Vulkan ICD). Logs
  `arch-navi/logs/audio-validation-20261228/`,
  `arch-navi/logs/audio-stress-20261228/`,
  `arch-navi/logs/vulkan-test-20261228/`, `work/audio-stress-20261228/`,
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
  **Volume-safety policy decided 2026-12-28:** user chose to leave the
  current setup as-is — fixed ChromeOS-parity UCM ceilings + stock PipeWire
  cubic curve, **no extra clamp service**. Residual risk explicitly accepted
  and documented: arbitrary `>100%` PipeWire software volume is not clamped
  (internal hardware ceiling remains fixed/full-scale clipped; BT can overdrive
  codec/earbud input) and raw ALSA (`/dev/snd/controlC0` rw for user
  `linux`/audio ACL) can set Speaker Digital Volume to raw 255 (+6 dB, 12 dB
  over ChromeOS max) and higher mic gains/DSP controls. Headphone DAC1 raw max
  equals current ChromeOS max 127 (0 dB). This matches normal desktop Linux
  trusted-user model. **DP/ANX7625 audio path live-validated 2026-12-28**
  with dock+monitor on current image: UCM HDMI + WirePlumber `S24_32LE`
  format rule; `HDMI Jack`/sink on, quiet cue rc=0 (`width 24`, no ASoC
  errors), RTC s2idle `success=2 fail=0` with post-resume playback rc=0.
  **Still pending:** user audible speaker confirmation + physical
  unplug/replug jack test, bake overlay changes into next image, final
  production audio sign-off, optional long stress/s2idle soak, bake
  `vulkan-panfrost` into next image; pinctrl `I2S3` off-state warning remains.
  Logs `arch-navi/logs/audio-validation-20261228/dp-audio-*`.
- Debian fallback image: `work/navi-debian-wip95.img` sha256
  `5a0ff51ead7686e0576e0f2475871a4f493a199d5ca7aab9c8600c12a4a2a9c5`;
  bootpart `627c3e36...`; kpart `a4afb65f...`; Image `292e8797...`; manifest
  `work/builds/wip95/`; logs `work/logs-wip95-fullflash-validation/notes.md`.
  Validated: 0 failed units, VPD `chromeos-vpd` + cache/first/second boot,
  battery 78/82 hold, greetd/tuigreet → Sway+foot+Xwayland, media/camera/FP/EC,
  s2idle `success=1 fail=0`.
- Arch build is reproducible via `arch-navi/arch-rootfs/build-arch-image.sh`
  (and optional fresh `bootstrap-arch-rootfs.sh` from cached ALARM tarball);
  offline preflight `arch-navi/tools/preflight-arch.sh` checks artifacts,
  rootfs services/configs, firmware/kernel sync and docs.
- Known open issues: HEVC hardware encode broken (`cores=0 dpb=0`); Discover
  no-backend startup log; UVC `/dev/videoN` numbering varies by probe order;
  DRM vblank warning / `pam_lastlog2` SQLite lock; internal UFS rootfs/boot
  migration and update/rollback workflow not built; fingerprint enrolment
  userspace absent (raw `/dev/cros_fp` only); EC RGB IIO unexposed; dock/DP
  audio and post-s2idle resume/replug tests pending; Vulkan packages not baked
  into image.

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

- Active docs audited/refreshed 2026-12-28 (kernel #29 display fix + full
  documentation audit); pre-audit snapshot:
  `work/archive/docs-pre-display-runtimepm-20261228/`; prior snapshots
  `work/archive/docs-volume-policy-20261228/`,
  `work/archive/docs-vcp-fix-20261228/`,
  `work/archive/docs-arch-audit-20261226/`.
- Canonical docs are top-level `*.md`; `arch-navi/docs/` is a synced mirror.
- Docs checks: `arch-navi/tools/check-docs.sh`; full preflight:
  `arch-navi/tools/preflight-arch.sh`.
- Quick Debian verify after flashing USB:
  `sudo work/verify-navi-usb.sh /dev/sdX` (wip95 defaults).
