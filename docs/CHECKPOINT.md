# Navi bring-up checkpoint — Debian wip95 + Arch/KDE internal-UFS install via live installer (2027-01-02; kernel #31, display/audio/I2S3 fixes + battery KCM/CLI + fingerprint stack + SDDM login)

This project directory holds the known-good **Debian wip95** Navi bring-up
checkpoint plus the self-contained **Arch Linux ARM + KDE Plasma** workspace
under `arch-navi/`.

## Current status

## Current installed system — internal UFS via live installer (2027-01-02)

The device was restored to stock ChromeOS, developer mode enabled, and
installed from the live USB installer (`navi-live.img` sha256
`49ab77b7ac423606067ec17e2ecd97f05ac830b4259b3df003c3c0159062a0ce`,
7,737,441,792 B; manifest `arch-navi/arch-rootfs/navi-live-manifest.env`).
Current state:

- `/` is internal `/dev/sda1` btrfs `navi-root` (230 GiB, ~227 GiB free);
  fstab mounts only `/`; cmdline `root=LABEL=navi-root … systemd.gpt_auto=0`;
  no squashfs/overlay mounts.
- Internal `sda2` (`KERN-A`, priority 14 fallback) and `sda4` (`KERN-B`,
  priority 15 primary) contain the quiet signed UFS kpart
  `0c3848f35c7bd3a7b8d77ad56f524701f96437cc2fd3d8b1c947768572a713a9`
  (20,021,248 B; attrs `GUID:49,50,51,56` / `GUID:48,49,50,51,56`).
  Production cmdline is quiet (`console=tty1 loglevel=4`, no serial/earlycon);
  boot improved from 28.54s to 14.1s systemd time (kernel ~11.9s + userspace
  ~2.2s; first boot included a one-time ~6s `ldconfig`). `fw_devlink=off` test
  panicked and vboot fell back cleanly (A/B fallback validated); test removed,
  both slots quiet; pre-update slots under `/var/backups/navi-kernel-20270102-*`.
  Target rootfs image `1dc8a11b0a2abebfbee9cb28d8d3b8ef559707f8f540de5bba9b8ebf003b886f`
  (4,761,583,616 B, generic, no live/installer files or private secrets).
- Live image partitions: `KernelA/B` live kpart `87f2bfb9…`; part3
  `navi-live` ext4 media `19020672…` containing live squashfs `3aacf3e1…`
  (2,292,326,400 B) and target btrfs payload `1dc8a11b…`.
- ChromeOS recovery restored a 14-partition layout (adds `RWFW-A/B` sda13/14
  and `H-CROS-METADATA` label on sda11 `POWERWASH-DATA`); installer preserves
  all non-`STATE`/`KERN-A`/`KERN-B` partitions. Pre-install backup inside
  target: `/var/backups/navi-installer-20261224-123605/` (`internal-sfdisk.txt`,
  `README.txt`, `sda2.bin`/`sda4.bin` 32 MiB each, hash `2ceff370…`).
- Installed-system audit (2027-01-02): fresh reboot `systemd-userdbd` active,
  0 failed units, `navi-smoke FAIL=0`; no installer/live leftovers; root locked,
  `jason` uid 1000 active password, `%wheel ALL=(ALL:ALL) ALL` only (no
  NOPASSWD); btrfs read-only scrub clean; Plasma Wayland + Xwayland, WiFi/NTP,
  audio cached VPD (`per-unit-vpd`), Vulkan Mali-G925/panvk, Bluetooth,
  V4L2 nodes, `/dev/cros_ec`, `/dev/cros_fp` present. Initial boot had a
  transient `systemd-userdbd` worker-exec failure when NTP corrected the wrong
  RTC date; socket reset/restart fixed it and the next fresh reboot was clean.
- Pending fresh-install checks: RTC s2idle/resume, clamshell/display, fingerprint
  enrollment + SDDM/KScreenLocker, battery KCM/`pkexec`, audio/BT/camera soaks;
  internal update/rollback workflow remains the main open structural item.
- Host pre-migration backups remain in `work/ufs-backup/20270101-*`; docs
  snapshot before this audit: `work/archive/docs-pre-live-installer-20270102/`.
  The full USB image `424c0400...` remains the validated recovery image.

- **USB recovery image `424c0400...`** (built 2026-12-31 21:09 UTC, kernel build
  #60, 31 commits + battery KCM/CLI + fingerprint stack + **SDDM 0.21**
  replacing disabled Plasma Login Manager, with fixed `/etc/pam.d/sddm`
  trailing `pam_permit.so`; rootfs includes static `busybox` and `sddm`):
  offline preflight passed. **Clean flash of `424c0400...` validated on device
  2027-01-01** (and same configuration live-validated 2026-12-31 on the
  previous flashed image with the PAM fix applied): SDDM password login works;
  SDDM fingerprint login works (empty password submit + Enter then scan); KDE
  System Settings fingerprint enrollment worked; KScreenLocker Meta+L unlock
  worked. Previous
  **`d0e54424...`** was the first SDDM image (with live PAM fix on device) and
  is archived as checksum/manifest metadata under
  `work/archive/navi-arch-d0e54424/`; earlier **`e480f9e3...`** live-validated
  KDE fingerprint/KScreenLocker. Quirks: enrollment retries are silent in the
  KCM dialog (good captures advance; press flat/firm, lift, pause, retry);
  kscreenlocker immediate-tap worker-start race remains; fingerprint-only
  SDDM login leaves KWallet locked (details `FINGERPRINT.md`).
  **Previous `0d9f019d...`** (battery KCM/CLI, udev `power`-group EC read,
  `pkexec` auth) was live-validated on device 2026-12-31 (0 failed units;
  `/dev/cros_ec` `root:power 0640`; unprivileged `navi-battery-status --json`
  EC/config 78/82; KCM plugin/desktop present, no MIT metadata; polkit agent +
  `pkexec` applied disable then enable 78/82; config root:root 0644; service
  active); archived under `work/archive/navi-arch-0d9f019d/`. `navi-smoke`
  audio guardrails are fixed to the approved 231/127 ceilings and included in
  current images. `91607fc7...` archived under `work/archive/navi-arch-91607fc7/`.
  The USB recovery media is the clean-flashed `424c0400...` image (SDDM
  password/fingerprint login and KScreenLocker unlock validated 2027-01-01);
  the device currently boots internal UFS `navi-root` with the same kernel #60
  and rootfs overlay plus the UFS/SDDM-smoke fixes.
- **Historical milestone — `91607fc7...` (2026-12-29):** kernel build #60,
  31 commits #28/#29/#30/#31 + baked DP audio + Vulkan; booted cleanly (0
  failed system/user units). Root-cause history: `83ef5209...` (kernel build #58, 30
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
- **Latest Arch Linux ARM + KDE Plasma image: built 2026-12-31 21:09 UTC with
  kernel #31; offline-verified and live-validated on device 2026-12-31**
  (SDDM password + fingerprint login, KDE enrollment, KScreenLocker unlock;
  PAM fix baked into this rebuild). It bakes the DP audio overlay + DTB
  #30 + Vulkan packages + #31 lazy CMDQ allocation + battery KCM/CLI + the
  fingerprint stack (`fprintd` + local `libfprint-crfpmoc` crfpmoc driver).
  Previous `d0e54424...` (first SDDM build/live PAM fix on device) archived
  under `work/archive/navi-arch-d0e54424/`; `e480f9e3...` (fingerprint/KDE)
  archived under `work/archive/navi-arch-e480f9e3/`; `0d9f019d...` (battery
  KCM/CLI) was live-validated 2026-12-31 and archived under
  `work/archive/navi-arch-0d9f019d/`; `91607fc7...` was validated live
  2026-12-29; live `83ef5209...` boot
  confirmed #30 boot warning absence and Vulkan enumerate; the external monitor
  cursor artifact was root-caused and fixed in #31. `e33431b0...` live
  validation covered #29 and DP audio. `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `424c04006b7bef1230d2e4d97079ae852384f5b153e8acec2cdf318f0f7c3ed2`
  (5,572,132,352 B); rootfs `0c8f9ee9c552b5a849a4f4da68c646e19cbf9ad0c4edb3a66139ff296fb36c21`
  (4,761,583,616 B); kpart `47dd37b181d2919b90bca0497311d13c78c5ad74309ee94b0b53595480c13e42`
  (20,021,248 B); bootpart `348312626d8b8297eb87220c8fad34e966a0e0aef7d31370b8f3445efd628894`;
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
  Previous images: `d0e54424...` (first SDDM build, live PAM fix applied on
  device), `80fc2c43...` (first SDDM build before reproducible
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
  Internal UFS install via the live USB installer is complete; remaining
  internal kernel/rootfs update+rollback tooling is in
  `UFS_MIGRATION_PLAN.md` / `UPDATE_ROLLBACK_PLAN.md`. Test evidence for the
  2026-12-29 audit is under `arch-navi/logs/autonomous-20261229/`.
- Known open issues: HEVC hardware encode broken (`cores=0 dpb=0`; deferred
  2027-01-01 — re-test after future kernel/firmware updates; Linux v7.4
  mainline lacks MT8196 VCP encoder support); Discover
  no-backend startup log; UVC `/dev/videoN` numbering varies by probe order;
  `pam_lastlog2` SQLite lock; cosmetic `vblank wait timed out on crtc 0`
  warning when disabling internal eDP in clamshell/lid-close (functional, 0
  SMMU faults, 0 failed units; 4 cycles observed); internal UFS install via
  live installer is done, internal update/rollback workflow remains pending
  (`UFS_MIGRATION_PLAN.md`, `UPDATE_ROLLBACK_PLAN.md`); EC RGB IIO unexposed;
  combined dock xHCI/Ethernet/PD post-s2idle/replug stability still optional.
  Fingerprint stack + SDDM login are implemented and live-validated on
  current `424c0400...`; optional follow-ups remain (wrong-finger UI test,
  sudo/polkit fingerprint decision, clearer SDDM fingerprint hint, maintenance
  of the local libfprint fork). Vulkan packages are baked and live-validated
  (`vulkaninfo` + `vkcube --c 180` rc=0); longer audio soak/sign-off remains
  optional.

## Preserved Debian checkpoint artifacts

- **Remaining validated fallback:** `work/navi-debian-wip95.img` (full
  flashable image, sha256 `5a0ff51e...`), `work/rootfs-provision/` (provisioning
  source/reference), `work/builds/` manifests, `work/logs-wip95-fullflash-validation/`
  and referenced historical logs/audio captures.
- **Pruned 2026-12-31 workspace cleanup:** intermediate Debian build bases and
  snapshots (`work/navi-debian-provisioned-base.img`,
  `work/rootfs-snapshot-wip95.btrfs`), old Debian bootparts/initrds/FIT trees,
  old kernel build tree `work/navi-kbuild-wip`, fingerprint research clones
  `work/fp-research`, `external_artifacts/`, and old compiled probe binaries.
  Old `work/archive/navi-arch-*` directories are metadata-only
  (`SHA256SUMS`/manifest + `PRUNED.txt`); current image is in
  `arch-navi/arch-rootfs/`. Debian `sway/greetd` provisioning is reference-only
  now; canonical shared Navi overlay is `arch-navi/overlay/`.
- Pruned earlier: obsolete top-level `navi-debian-linux73.img` /
  `navi-debug-linux73.img`, old core dump, stale 9.5 GiB build tree.
  Self-contained Arch cache tarball is `arch-navi/arch-rootfs/cache/` with
  sha256.

## Documentation / archives

- Active docs updated 2027-01-02 in full audit for live installer + fresh
  ChromeOS internal-UFS install (live image `49ab77b7...`), preserving the
  `424c0400...` USB recovery image checkpoint; snapshot
  `work/archive/docs-pre-live-installer-20270102/`. Prior 2026-12-31 audit for
  image `424c0400...` (SDDM + PAM fix + fingerprint live validation);
  pre-audit snapshot `work/archive/docs-pre-full-audit-20261231/`;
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
