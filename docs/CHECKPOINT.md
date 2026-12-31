# Navi bring-up checkpoint — Debian wip95 + Arch/KDE (2026-12-31; kernel #31, display/audio/I2S3 fixes + battery KCM/CLI + fingerprint stack + SDDM login)

This project directory holds the known-good **Debian wip95** Navi bring-up
checkpoint plus the self-contained **Arch Linux ARM + KDE Plasma** workspace
under `arch-navi/`.

## Current status

- **Current image `d0e54424...`** (built 2026-12-31 17:13 UTC, kernel build
  #60, 31 commits + battery KCM/CLI + fingerprint stack + **SDDM 0.21**
  replacing disabled Plasma Login Manager; SDDM PAM supports password-first
  login (KWallet unlock) or fingerprint on empty-password submit; rootfs now
  also includes static `busybox` and `sddm`): offline preflight passed;
  **pending flash/live SDDM validation**. Previous **`e480f9e3...`** was
  live-validated 2026-12-31: KDE System Settings enrolled
  `right-middle-finger`, `fprintd-verify` returned `verify-match`,
  KScreenLocker unlocked the session via `kde-fingerprint`; archived under
  `work/archive/navi-arch-e480f9e3/`. Fingerprint quirks: enrollment QML
  warning; immediate tap after lock can log `Worker not ready yet, cannot
  authenticate` until the worker starts (retry); screen unlock works; SDDM
  boot-login fingerprint pending test (details `FINGERPRINT.md`). Live CLI
  prototype on `0d9f019d...` 2026-12-31: ELAN FPMCU (`FP_INFO` v3, 80x80
  14bpp, template v4, max 3 templates) enrollment succeeded and same-finger
  verify returned `MATCH`; low-coverage touch correctly returned no-match.
  **Previous `0d9f019d...`** (battery KCM/CLI, udev `power`-group EC read,
  `pkexec` auth) was live-validated on device 2026-12-31 (0 failed units;
  `/dev/cros_ec` `root:power 0640`; unprivileged `navi-battery-status --json`
  EC/config 78/82; KCM plugin/desktop present, no MIT metadata; polkit agent +
  `pkexec` applied disable then enable 78/82; config root:root 0644; service
  active); archived under `work/archive/navi-arch-0d9f019d/`. `navi-smoke`
  stale 160/60 audio guardrail was fixed in source (approved 231/127; pending
  next rebuild). `91607fc7...` archived under `work/archive/navi-arch-91607fc7/`;
  device is currently running `0d9f019d...`.
- Device: live-validated image `91607fc7...` (kernel build #60, 31 commits: #28/#29/
  #30/#31 + baked DP audio + Vulkan) booted cleanly 2026-12-29 (0 failed
  system/user units). Root-cause history: `83ef5209...` (kernel build #58, 30
  commits) exposed an external-monitor-only hardware-cursor artifact (corrupted
  bottom band + cursor stretch to right edge while pointer moves; internal eDP
  fine; software cursor removes it). Active external CRTC-4 had `chan = NULL` /
  `cmdq_event = 0` because the 5 display-path CRTCs consumed the mutex's 2
  CMDQ/mbox slots, forcing unsynchronized CPU register writes from the outproc
  vblank IRQ; fixed by #31. First #31 image `ac944bf2...` black-screened (NULL
  `client->chan` deref in `cmdq_pkt_create()`); amended #31 rebuilt
  `91607fc7...`. Live validation on `91607fc7...` (2026-12-29): #31 external
  hardware cursor no longer shows bottom band/right-edge stretching (kprobe
  trace internal `crtc-0` event `0x57`, external `crtc-4` event `0x58`, both
  valid channels); #30 boot pinctrl warning absent and quiet HDMI cue
  post-playback check clean (rc=0, no pinctrl/ASoC warnings);
  `vulkaninfo --summary` reports Mali-G925-Immortalis MC11 / panvk and
  `vkcube --c 180` on Wayland rc=0; 3/3 RTC s2idle cycles passed (`success=3
  fail=0`) with audio sinks/display preserved and no SMMU faults; clamshell
  mode works (eDP disabled, DP active) across 4 lid open/close cycles, each
  internal-panel disable logging the known cosmetic `vblank wait timed out on
  crtc 0` warning with 0 SMMU faults and 0 failed units. Logs
  `arch-navi/logs/autonomous-20261229/` and
  `arch-navi/logs/display-artifact-20261229/`. Fresh image has no persisted
  Bluetooth pairing. Previous `e33431b0...` (kernel build #58, 29 commits) was
  validated live 2026-12-28/29 for #29 hardware-cursor plug/unplug clean (no
  SMMU faults/vblank warnings), DP/ANX7625 audio audible on monitor 3.5 mm jack,
  physical unplug/replug, RTC s2idle post-resume playback rc=0,
  `navi-audio-status` `per-unit-vpd`/outputs muted-safe-defaults.
- Kernel: `linux-mtk-wip` branch `audio_bringup`, **31 logical commits**, clean
  at `7b069dbfe45c` on baseline `f767ef494187`; kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`.
  Commit #28 (`remoteproc: mediatek: vcp: fix suspend/resume status register
  offsets`) fixes VCP suspend/core-stop timeout warnings (hardware-tested in
  experimental #55 and warning-free since boot on #56/#57/#58). Commit #29
  (`drm/mediatek: keep EXDMA device runtime-resumed while active`) keeps each
  EXDMA layer device and its shared SMI LARB active across CRTC lifetime;
  fixes external-monitor unplug hardware-cursor corruption/SMMU faults
  (validated live). Commit #30 (`arm64: dts: mediatek: fix MT8196 Rauru I2S3
  off-state bias`) fixes a pre-existing Rauru base-DT R1/R0 bias bug:
  GPIO226/227/229 are PUPD/R1/R0 pins and bare `bias-pull-down` passes invalid
  generic arg 1; use explicit `MTK_PUPD_SET_R1R0_10` with explanatory DT
  comment (compiled into current image; boot-time pinctrl warning absent on
  `91607fc7...`, post-playback check clean 2026-12-29). Commit #31
  (`drm/mediatek: allocate CMDQ slot lazily on CRTC enable`) allocates the CMDQ
  mbox channel and stream-done event only when a CRTC is first enabled, so
  inactive output paths no longer consume the 2 available slots; fixes the
  external hardware-cursor artifact (validated live 2026-12-29).
  **Config-only update 2026-12-28:**
  `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y` (previously `=m` with no
  module tree, so HFP/HSP had no RFCOMM AT channel and BlueZ AVRCP `uinput`
  creation failed). No kernel source diff change from that config update;
  `check-navi-config.sh` asserts **102** built-ins (`=y`).
  Self-contained kernel git copy in `arch-navi/kernel/linux-mtk-wip/`.
- **Latest Arch Linux ARM + KDE Plasma image: built 2026-12-31 UTC with kernel
  #31; offline-verified, pending flash.** Adds SDDM login on top of the
  previous live-validated `e480f9e3...` fingerprint/KDE build. It bakes the
  DP audio overlay + DTB
  #30 + Vulkan packages + #31 lazy CMDQ allocation + battery KCM/CLI + the
  fingerprint stack (`fprintd` + local `libfprint-crfpmoc` crfpmoc driver).
  Previous `e480f9e3...` (fingerprint/KDE) was live-validated 2026-12-31 and
  archived under `work/archive/navi-arch-e480f9e3/`; `0d9f019d...` (battery
  KCM/CLI) was live-validated 2026-12-31 and archived under
  `work/archive/navi-arch-0d9f019d/`; `91607fc7...` was validated live
  2026-12-29; live `83ef5209...` boot
  confirmed #30 boot warning absence and Vulkan enumerate; the external monitor
  cursor artifact was root-caused and fixed in #31. `e33431b0...` live
  validation covered #29 and DP audio. `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `d0e54424586200f609bbc37f88bb59b2804522edd7b65a935c48ddaf89ba8180`
  (5,572,132,352 B); rootfs `93728f56b3eb024f436d926b1b998897f1cf92ee85884644b5b592fe1c0cf006`
  (4,761,583,616 B); kpart `3bf1256b72077d29847156b9833b99d570ae21f092fecf89511300286564bc37`
  (20,021,248 B); bootpart `d5e898e8acfb1933a192a5de6c45405637205d381ad7b609586f21f371d5b47b`;
  kernel `Image-wip95` sha256
  `593a34931c828873008f694091fb20ee8df96f8f2f2f3341b2e247b94e269123`
  (kernel build #60 / 31 commits, includes #29 EXDMA runtime
  PM + #30 Rauru I2S3 off-state DT fix + #31 lazy CMDQ slot allocation,
  `CONFIG_BT_RFCOMM=y`, `CONFIG_INPUT_UINPUT=y`; Image rebuilt, DTBs unchanged).
  Manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`; preflight passed.
  Includes ChromeOS-parity UCM (Speaker Digital Volume 231 / -6 dB, DAC1 127
  / 0 dB, CBJ Boost 28, STO1 ADC 24/24; stock PipeWire cubic curve, no extra
  service; software default volume 0.40).
  Validation on previous image `e33431b0...` (2026-12-28/29): hardware cursor
  active (no software-cursor drop-in/override), external monitor plug/unplug
  clean; cursor EXDMA `32880000` active, external EXDMA `328b0000` suspended,
  shared LARB21 active, no SMMU faults/F_TRANSLATION/vblank timeout; DP audio
  audible on monitor 3.5 mm jack, physical unplug/replug re-enumerated sink,
  RTC s2idle post-resume playback. Logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`,
  `arch-navi/logs/audio-validation-20261228/dp-audio-*`.
  Previous images: `80fc2c43...` (first SDDM build before reproducible
  local-package rebuild; archived `work/archive/navi-arch-80fc2c43/`),
  `e480f9e3...` (fingerprint/KDE live-validated 2026-12-31,
  archived under `work/archive/navi-arch-e480f9e3/`), `0d9f019d...` (battery
  KCM/CLI live-validated 2026-12-31, archived under
  `work/archive/navi-arch-0d9f019d/`), `91607fc7...` (kernel
  #60/31 commits; live-validated 2026-12-29, archived under
  `work/archive/navi-arch-91607fc7/`),
  `e33431b0...` (kernel #58/29 commits; #29 + DP audio)
  archived under `work/archive/navi-arch-e33431b0/`; `83ef5209...` (kernel #58/30
  commits; DP audio + DTB #30 + Vulkan; booted/reflashed 2026-12-29)
  archived under `work/archive/navi-arch-83ef5209/`; superseded #31-image
  `ac944bf2...` archived under `work/archive/navi-arch-ac944bf2/`; intermediate
  `20d71ad5...` (DP audio
  overlay before DTB #30) archived under `work/archive/navi-arch-20d71ad5/`;
  `95227762...` (DP audio + DTB #30 before Vulkan bake) archived under
  `work/archive/navi-arch-95227762/`; earlier `9ca0e2fa...` (kernel build
  #57/#28, audio/BT/Vulkan validation) archived under
  `work/archive/navi-arch-9ca0e2fa/`; older `cd3816a6...` archived under
  `work/archive/navi-arch-cd3816a6/`; cleanup `c8381f47...` (kernel #53)
  archived under `work/archive/navi-arch-c8381f47/`.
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
  in live-validated `91607fc7...`), reflashed and validated 2026-12-28 (see validation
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
  errors; packages `vulkan-panfrost` 1:26.3.3-1 + `vulkan-mesa-implicit-layers`
  1:26.3.3-1 are baked into previous live-validated image `91607fc7...`; `vulkaninfo`
  enum + `vkcube --c 180` rc=0 validated live 2026-12-29. Logs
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
  trusted-user model. **DP/ANX7625 audio path validated 2026-12-28/29** with
  dock+monitor: UCM HDMI + WirePlumber `S24_32LE` format rule; `HDMI Jack`/sink
  on, quiet cue rc=0 (`width 24`, no ASoC errors), **audible confirmation on
  monitor 3.5 mm audio jack**, physical unplug/replug re-enumerated sink and
  cue worked, RTC s2idle `success=2 fail=0` with post-resume playback rc=0.
  Overlay changes baked into previous live-validated image `91607fc7...`; booted and validated live 2026-12-29.
  DT fix #30 (`MTK_PUPD_SET_R1R0_10` on `aud_gpio_i2s3_off`, documented in
  DT as pre-existing base Rauru R1/R0 bug) is compiled into current image
  `91607fc7...`; boot pinctrl warning absent and quiet HDMI cue post-playback
  check clean 2026-12-29 (no pinctrl/ASoC warning). **Still optional:** final
  production audio sign-off, optional long stress/s2idle soak. Logs
  `arch-navi/logs/audio-validation-20261228/dp-audio-*` and
  `arch-navi/logs/autonomous-20261229/`.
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
  Kernel metadata is parameterized (`arch-navi/kernel/kernel-baseline`,
  `kernel-release`); `refresh-kernel-metadata.sh` regenerates patch series and
  diff; `update-usb-kernel.sh` provides backed-up KernelA/B + bootpart update/
  rollback (validated against an image copy only; not yet hardware-tested);
  UFS migration and update/rollback designs are in `UFS_MIGRATION_PLAN.md` /
  `UPDATE_ROLLBACK_PLAN.md`. Test evidence for the 2026-12-29 audit is under
  `arch-navi/logs/autonomous-20261229/`.
- Known open issues: HEVC hardware encode broken (`cores=0 dpb=0`); Discover
  no-backend startup log; UVC `/dev/videoN` numbering varies by probe order;
  `pam_lastlog2` SQLite lock; cosmetic `vblank wait timed out on crtc 0`
  warning when disabling internal eDP in clamshell/lid-close (functional, 0
  SMMU faults, 0 failed units; 4 cycles observed); `navi-smoke` audio guardrail
  in flashed `0d9f019d...` still checks old 160/60 ceilings (source fixed to
  approved 231/127; pending next image rebuild); internal UFS rootfs/boot
  migration and update/rollback workflow are planned only
  (`UFS_MIGRATION_PLAN.md`, `UPDATE_ROLLBACK_PLAN.md`); fingerprint enrolment
  userspace absent (raw `/dev/cros_fp` only); EC RGB IIO unexposed; combined
  dock xHCI/Ethernet/PD post-s2idle/replug stability still optional. Vulkan
  packages are baked into live-validated `91607fc7...` and runtime-validated
  (`vulkaninfo` + `vkcube --c 180` rc=0).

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

- Active docs updated 2026-12-31 for image `d0e54424...` (SDDM switch) and
  previously `e480f9e3...` (fingerprint stack)
  and 2026-12-30 for `0d9f019d...` (battery KCM/CLI); pre-fingerprint snapshot:
  `work/archive/docs-pre-sddm-20261231/`;
  `work/archive/docs-pre-fingerprint-20261231/`; pre-fingerprint-validation
  snapshot `work/archive/docs-pre-fingerprint-live-validation-20261231/`;
  pre-battery-KCM snapshot:
  `work/archive/docs-pre-battery-kcm-20261229/`; pre-CMDQ-lazy snapshot:
  `work/archive/docs-pre-cmdq-lazy-20261229/`; earlier snapshots:
  `work/archive/docs-pre-vulkan-20261229/`,
  `work/archive/docs-pre-dt-bias-20261229/`,
  `work/archive/docs-pre-dp-audio-bake-20261229/`;
  earlier audit snapshot `work/archive/docs-pre-display-runtimepm-20261228/`;
  prior snapshots
  `work/archive/docs-volume-policy-20261228/`,
  `work/archive/docs-vcp-fix-20261228/`,
  `work/archive/docs-arch-audit-20261226/`.
- Canonical documentation lives under `docs/`; the root `README.md`, `SUPPORT.md`, and project policy files stay at repository root. The old Arch mirror directory is no longer used.
- Docs checks: `arch-navi/tools/check-docs.sh`; full preflight:
  `arch-navi/tools/preflight-arch.sh`.
- Quick Debian verify after flashing USB:
  `sudo work/verify-navi-usb.sh /dev/sdX` (wip95 defaults).
