# Navi (Lenovo Chromebook 14 Plus, MT8196) Linux bring-up

Scope: current-state reference for the Navi (Google Navi SKU5, MediaTek
MT8196 / Rauru) platform. Debian bring-up is validated at **wip95**; active
workspace is the self-contained **Arch Linux ARM + KDE Plasma** image under
`arch-navi/`. Historical journals are archived under `work/archive/`; Debian
checkpoint/pruning summary is `CHECKPOINT.md`; Arch details are in
`ARCH_KDE.md`.

> **Unofficial project:** not affiliated with/endorsed by Google, Lenovo,
> MediaTek, Collabora, or upstream kernel maintainers. Report issues with this
> repository here only — do **not** contact Collabora/upstream maintainers
> about it. See `../SUPPORT.md`.

## Status at a glance (2027-01-02)

- **Live installer + internal UFS install (validated 2027-01-02):** restored
  stock ChromeOS, enabled developer mode, booted the live USB installer
  `navi-live.img` (`49ab77b7ac423606067ec17e2ecd97f05ac830b4259b3df003c3c0159062a0ce`,
  live kpart `87f2bfb9…`, live squashfs `3aacf3e1…`, generic target rootfs
  `1dc8a11b…`, target kpart `ee674eb3…`), and installed to internal UFS. The
  installed system boots `/dev/sda1` btrfs `navi-root` (230 GiB) with cmdline
  `root=LABEL=navi-root … systemd.gpt_auto=0`, internal `KERN-A/B` target kpart
  attrs `GUID:48,49,50,51,56`, and no squashfs/overlay or installer/live files
  on the target. ChromeOS recovery/root/OEM/EFI/RWFW partitions preserved
  (recovery restore added sda13/14 RWFW-A/B and sda11 `H-CROS-METADATA`);
  pre-install backup `/var/backups/navi-installer-20261224-123605/`. Post-install
  audit passed on fresh reboot: 0 failed units, `navi-smoke FAIL=0`, root
  locked, normal passworded `%wheel` sudo, btrfs read-only scrub clean,
  Plasma/WiFi/audio cached VPD/Vulkan/BT/V4L2/EC/FPMCU present. Fresh-install
  suspend/clamshell/fingerprint and update/rollback remain pending. A transient
  first-boot `systemd-userdbd` worker-exec failure at NTP date correction was
  fixed by socket reset/restart; next fresh reboot clean. See
  `UFS_MIGRATION_PLAN.md` and `ARCH_KDE.md`.
- **Kernel:** branch `audio_bringup` in `linux-mtk-wip` (and standalone copy
  `arch-navi/kernel/linux-mtk-wip/`) — **31 logical commits** clean at
  `7b069dbfe45c6f61ff85f08cb940c35177d8286d` on baseline
  `origin/wip/mtk/mtk-staging` `f767ef494187`, kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`.
  Commit #28 fixes VCP suspend/resume status register offsets (no VCP timeout
  warnings since boot); commit #29 keeps each EXDMA layer device
  runtime-resumed while active so shared SMI LARBs stay powered (fixes
  hardware-cursor corruption/SMMU faults when an external monitor is
  unplugged; validated live); commit #30 fixes the pre-existing Rauru base DT
  I2S3 off-state bias (`MTK_PUPD_SET_R1R0_10` instead of invalid generic bare
  `bias-pull-down` on R1R0 pins; documented in DT); commit #31
  (`drm/mediatek: allocate CMDQ slot lazily on CRTC enable`) allocates the mbox
  channel/stream-done event only when a CRTC is enabled, fixing external CRTC-4
  falling back to unsynchronized CPU register updates (external hardware-cursor
  bottom-band/right-stretch artifact). **Config-only update
  2026-12-28 (no source diff):**
  `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y` (were `=m` with no module
  tree; enables BT HFP/HSP RFCOMM channel and BlueZ AVRCP uinput). Patch series:
  `work/patch-series-audio_bringup/` and
  `arch-navi/kernel/patch-series-audio_bringup/` (31 patches); upstream
  classification/tracking: `arch-navi/kernel/UPSTREAM_STATUS.md`.
  Config assertion: `arch-navi/tools/check-navi-config.sh` (**102** Navi-required
  symbols built-in `=y`; no module tree is shipped).
- **Latest full-flash-validated Debian image: wip95** (2026-12-26;
  `work/navi-debian-wip95.img` sha256
  `5a0ff51ead7686e0576e0f2475871a4f493a199d5ca7aab9c8600c12a4a2a9c5`,
  manifest `work/builds/wip95/`, logs
  `work/logs-wip95-fullflash-validation/notes.md`; bootpart
  `627c3e36...`, kpart `a4afb65f...`, Image `292e8797...`). Fresh cold flash:
  0 failed units, first boot VPD `chromeos-vpd` + cache, second boot
  `source=cache`, battery service 78/82 holding ~80%/0 uA on AC,
  greetd+tuigreet login → Sway+foot+Xwayland (locale fixed, user confirmed),
  media tools + VCP rootfs firmware present without apt, camera/media/FP/EC,
  s2idle `success=1 fail=0`. Previous validated images wip93 (fresh cold flash
  media/camera/FP/EC/s2idle; logs `work/logs-wip93-fresh-validation/`) and
  wip88 (VPD audio service + speaker/DMIC; logs
  `work/logs-wip88-fullflash-test/`) are historical; images were pruned per
  `CHECKPOINT.md` (manifests/logs retained).
- **Arch Linux ARM + KDE Plasma image (latest `424c0400...` built 2026-12-31
  21:09 UTC, kernel build #60 Image / 31 commits incl. DTB #30 + #31; offline
  preflight passed; live-validated 2026-12-31 for SDDM password/fingerprint
  login, KDE enrollment, KScreenLocker unlock; bakes DP audio overlay + DTB #30
  + Vulkan + #31 lazy CMDQ + battery KCM/CLI + fingerprint stack
  fprintd/libfprint-crfpmoc + SDDM 0.21 login with password/fingerprint PAM
  and `pam_permit.so` fix):**
  `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `424c04006b7bef1230d2e4d97079ae852384f5b153e8acec2cdf318f0f7c3ed2`
  (5,572,132,352 B); rootfs
  `0c8f9ee9c552b5a849a4f4da68c646e19cbf9ad0c4edb3a66139ff296fb36c21`;
  kpart `47dd37b181d2919b90bca0497311d13c78c5ad74309ee94b0b53595480c13e42`;
  bootpart `348312626d8b8297eb87220c8fad34e966a0e0aef7d31370b8f3445efd628894`;
  kernel `arch-navi/boot/Image-wip95` sha256
  `593a34931c828873008f694091fb20ee8df96f8f2f2f3341b2e247b94e269123`;
  manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`. New battery KCM/CLI
  replaces passwordless-sudo dependence (status via udev `power` read, Apply
  via `pkexec`; metadata license field removed; Debian reference frozen).
  Previous live-validated image `0d9f019d...` (battery KCM/CLI live-validated
  2026-12-31, archived `work/archive/navi-arch-0d9f019d/`) and `91607fc7...`
  (archived `work/archive/navi-arch-91607fc7/`, 2026-12-29) passed
  display/audio/Vulkan/RTC/clamshell checks; previous `e480f9e3...` was
  live-validated 2026-12-31 with KDE fingerprint enrollment, fprintd
  verify-match, and KScreenLocker fingerprint unlock; current `424c0400...`
  adds SDDM password/fingerprint login (live-validated 2026-12-31; PAM
  `pam_permit.so` fix baked in). Earlier
  `83ef5209...` (kernel build #58, 30 commits) booted cleanly 2026-12-29:
  0 failed units, #30 pinctrl boot warning absent, Vulkan `vulkaninfo` reports
  Mali-G925/panvk; external-monitor hardware-cursor bottom-band/right-stretch
  artifact was reproduced and root-caused to external CRTC-4 having no CMDQ
  channel (CPU fallback writes), fixed by #31 (validated live 2026-12-29
  reflash) and archived under `work/archive/navi-arch-83ef5209/`.
  Earlier `e33431b0...` (kernel build #58/#29) was reflashed and validated live
  2026-12-28/29 for hardware cursor external-monitor plug/unplug (no
  software-cursor override; cursor EXDMA active, external EXDMA suspended,
  shared LARB21 active, no SMMU/vblank faults) and DP/ANX7625 audio (audible
  on monitor 3.5 mm jack, physical unplug/replug, RTC s2idle post-resume cue);
  archived under `work/archive/navi-arch-e33431b0/`. Previous `20d71ad5...`
  (DP audio overlay before DTB #30) archived under
  `work/archive/navi-arch-20d71ad5/`; `95227762...` (DP audio + DTB #30,
  before Vulkan bake) archived under `work/archive/navi-arch-95227762/`. The
  live-validated `91607fc7...` rebuild (2026-12-29) bakes the validated UCM HDMI +
  WirePlumber `S24_32LE` overlay changes, DTB commit #30 (I2S3 off-state bias
  fix), #31 lazy CMDQ slot allocation (Image rebuilt, kernel build #60), and
  `vulkan-panfrost` + `vulkan-mesa-implicit-layers` (ICD rootfs present);
  preflight passed, booted and validated live 2026-12-29. #30 boot warning absence and Vulkan
  enumerate were confirmed on `83ef5209...`; post-playback #30 check, `vkcube`,
  and #31 external hardware-cursor fix validated live 2026-12-29.
  Live validation on `91607fc7...` 2026-12-29: 0 failed units; #31 external
  hardware cursor artifact gone (events `0x57` internal / `0x58` external);
  HDMI quiet cue rc=0 with no pinctrl/ASoC warnings; `vulkaninfo` sees
  Mali-G925-Immortalis MC11 / panvk and `vkcube --c 180` rc=0; 3/3 RTC s2idle
  cycles passed (`success=3 fail=0`) with no SMMU faults; clamshell mode across
  4 lid cycles (eDP disabled, DP active) clean except known cosmetic `vblank
  wait timed out on crtc 0` on internal-panel disable (0 SMMU faults).
  Logs `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`,
  `arch-navi/logs/audio-validation-20261228/dp-audio-*`,
  `arch-navi/logs/autonomous-20261229/`.
  Earlier image `9ca0e2fa...` (kernel build #57/#28) carried audio/BT/Vulkan
  validation and is archived under `work/archive/navi-arch-9ca0e2fa/`; older
  `cd3816a6...` (kernel build #56/#28) archived under
  `work/archive/navi-arch-cd3816a6/`; earlier validated `c8381f47...`
  (kernel #53) archived under `work/archive/navi-arch-c8381f47/`.
  Includes Plasma 6.8.4/Gear 26.08 + Firefox, KDE plasmalogin, NetworkManager
  only (networkd disabled), PipeWire 1.6.12/WirePlumber 0.5.21, canonical
  overlay (`arch-navi/overlay/`), audio VPD/UCM + battery services, btrfs
  auto-grow (`btrfs-progs` + `navi-grow-rootfs.service`), logind/journald
  configs, safe `navi-smoke`, `build-arch-image.sh` /
  `bootstrap-arch-rootfs.sh` / `preflight-arch.sh`. Includes ChromeOS-parity
  UCM ceilings (Speaker Digital Volume 231 / -6 dB, DAC1 127 / 0 dB, CBJ Boost
  28, STO1 ADC 24,24; stock PipeWire cubic curve, no extra service; software
  default 0.40) and built-in BT RFCOMM/UINPUT. Audio/BT/Vulkan validation
  below was collected on `9ca0e2fa...` with the same rootfs/audio/BT config;
  the live-validated `91607fc7...` rebuild adds the validated DP/ANX7625 audio UCM +
  WirePlumber overlay changes, DTB #30, and baked `vulkan-panfrost` +
  `vulkan-mesa-implicit-layers` (baked in #58 build; current #60 Image adds #31). Display/DP
  audio was live-validated on `e33431b0...`; Vulkan packages were live-tested
  on `9ca0e2fa...` and are now baked into previous live-validated image `91607fc7...` (runtime
  enumerate/cube check validated live 2026-12-29).
- **Audio:** RT5682S + quad TAS2563 + DMIC + ANX7625 hardware paths enabled in
  DT using existing mainline drivers + TAS2563 firmware; userspace safe muted
  boot defaults/VPD calibration (`navi-audio-init.service`), PipeWire/
  WirePlumber + Navi UCM2. ChromeOS audio config extracted read-only from
  ROOT-A and adopted (Speaker max -6 dB, headphone max 0 dB, mic gains +30 dB
  CBJ / STO1 24). User tested speakers/headphones and accepted stock PipeWire
  curve at max ceilings (25% reasonable; no extra volume-curve service).
  Validated on reflashed `cd3816a6...` and `9ca0e2fa...` (previous images;
  same rootfs/audio/BT config carried in live-validated `91607fc7...`): autonomous
  playback/capture,
  safe-defaults fallbacks, s2idle audio, sustained quiet loop, wired
  headphones/headset-mic physical, s2idle with headset, unplug restore,
  physical media keys, browser playback on speakers/headphones/BT, ChromeOS
  parity live values. **Speaker protection stress PASS** (cautious ~84 s
  full-scale at max ceiling; max SoC 39 °C; no TAS/I2C/kernel errors; clean
  post-stress capture; caveats: no direct TAS fault/thermal telemetry, default
  DSP calibration because optional `tas2563_cal_*.bin` absent, battery current
  not logged, short run). **Bluetooth:** A2DP AAC playback/reconnect/post-s2idle
  PASS; HFP/HSP blocked on old image by missing RFCOMM, proven with temporary
  `rfcomm.ko` (mSBC+CVSD profiles, HFP capture/playback work) and permanently
  enabled in `9ca0e2fa...`; **reflashed and validated 2026-12-28**: built-in
  config + /dev/uinput, wired headset normal speech clean with CBJ 28/STO1 24,
  HFP/HSP mSBC/CVSD profiles + non-silent capture/cue playback, A2DP
  reconnect/playback, s2idle BT/HFP with post-resume HFP switch/capture
  (card defaults to A2DP after resume). Vulkan live-tested on `9ca0e2fa...`:
  installed `vulkan-panfrost`, `vulkaninfo` sees Mali-G925/PanVK and `vkcube`
  rc=0; packages `vulkan-panfrost` 1:26.3.3-1 + `vulkan-mesa-implicit-layers`
  1:26.3.3-1 are now baked into previous live-validated image `91607fc7...` (ICD
  `/usr/share/vulkan/icd.d/panfrost_icd.json`; validated live on 2026-12-29).
  Volume-safety policy accepted as-is
  2026-12-28 (no clamp service; raw ALSA/over-100% residual documented).
  DP/ANX7625 audio path **validated 2026-12-28/29** with dock+monitor: UCM
  HDMI section + WirePlumber `S24_32LE` format rule; `HDMI Jack`/sink on,
  quiet cue rc=0 (`width 24`, no ASoC errors), audible confirmation on the
  monitor's 3.5 mm audio jack, physical unplug/replug re-enumerated the sink
  and cue played, RTC s2idle `success=2 fail=0` with post-resume playback
  rc=0; overlay changes baked into live-validated `91607fc7...` image. DT #30 fixes
  the pre-existing pinctrl I2S3 off-state bias (compiled into `91607fc7...`;
  boot pinctrl warning absent and post-playback check clean 2026-12-29).
  Remaining: optional longer soak, final audio sign-off. Logs
  `arch-navi/logs/audio-validation-20261228/dp-audio-*` and
  `arch-navi/logs/autonomous-20261229/`.
  Logs `arch-navi/logs/audio-validation-20261228/`,
  `arch-navi/logs/audio-stress-20261228/`,
  `arch-navi/logs/vulkan-test-20261228/`, `work/audio-validation-20261228/`,
  `work/audio-stress-20261228/`.
- **MT8196 media acceleration:** JPEG HW enc/dec, H.264 HW enc/dec, H.265 HW
  dec validated; VCP firmware `mediatek/mt8196/vcp.img` in initrd/rootfs; VCP
  feature-release + cached query fixes keep s2idle working
  (`success=2 fail=0`). **Open:** HEVC HW encode broken (`cores=0 dpb=0`; do not
  use), VP9/AV1/GStreamer MM21 conversion coverage. VCP suspend timeout fixed
  by #28 (included in previous live-validated image `91607fc7...` / kernel build #60). Logs
  `work/logs-wip90-media/`.
- **Camera / fingerprint / EC:** UVC camera `30c9:00fa` validates MJPG/YUYV
  capture (privacy cover must be open; UVC/mdp3 `/dev/videoN` numbering can
  swap between boots — identify by device name/caps); SKU5 DT enables
  fingerprint MCU (`/dev/cros_fp` via `fprintd` + local `libfprint-crfpmoc`
  `crfpmoc` MOC driver; live-validated 2026-12-31 on current `424c0400...`:
  KDE System Settings enrollment, fprintd `verify-match`, KScreenLocker
  fingerprint unlock, SDDM password login, and SDDM fingerprint login (empty
  password submit + Enter then scan); known worker-start race `Worker not ready
  yet, cannot authenticate` on immediate tap after lock; enrollment retries
  silent in KCM; fingerprint-only SDDM login leaves KWallet locked; templates
  encrypted with per-machine root-only key, max 3 slots; sudo/polkit not
  enabled by default; see `FINGERPRINT.md`); EC clear ALS works via mainline `cros-ec-light` IIO; EC RGB
  left unexposed by decision (raw via `/dev/cros_ec`); EC charge-control
  userspace service default 78/82 validated (`BATTERY_CHARGE_LIMIT.md`; no
  standard sysfs).
- **Suspend/power:** real s2idle, lid close/open, RTC/keyboard/PMIC wake;
  audio/headset/BT s2idle validated; lower-power GPUEB/MFG workaround, USB-btrfs
  suspend-prep latency and internal UFS migration remain open (UFS migration is
  the next structural milestone; keep recovery USB, no SPI/GBB/VPD/firmware
  changes).
- **Desktop:** Debian wip95 uses greetd+tuigreet → Sway+foot+Xwayland; Arch
  image uses KDE plasmalogin + Plasma Wayland/KWin (running on device; user
  logged in), Chrome/Chromium/browser playback and desktop audio tested.

## Hardware / scope

- Lenovo Chromebook 14 Plus, Google Navi SKU5, MT8196/Rauru; shared board DTS
  `mt8196-rauru.dtsi`, board DTS `mt8196-rauru-navi.dtsi`.
- Ports: 1x USB-A, 2x USB-C, headphone jack. **No onboard HDMI, Ethernet, or
  microSD slot**; `&mmc1` is not enabled. Dock HDMI/DP uses left USB-C0
  DP-altmode (DSI0 -> ANX7625); dock Ethernet is USB Ethernet behind the dock
  hub. Right USB-C1 native DP is intentionally disabled (abandoned patch saved
  at `work/right-native-dp-wip19.patch`).
- Audio hardware: RT5682S headset codec on i2c3 + 4x TAS2563 speaker amps on
  i2c3 + on-board DMIC + ANX7625 DP audio; enabled on `audio_bringup` / wip88–wip91.
  Machine driver is the existing `mt8196-nau8825.c`
  (`mediatek,mt8196-rt5682s-sound`); TAS2781 codec driver supports TAS2563;
  AFE-only path (no `mediatek,adsp`/SOF). Firmware `tas2563RCA4.bin` +
  `tas2563_coef.bin` are required before `/init` (initrd). Optional static
  `tas2563_cal_0x4c..4f.bin` files are absent in both our rootfs and ChromeOS
  ROOT-A; instead `navi-audio-init.service` applies the factory per-unit
  calibration read from `/sys/firmware/vpd/ro/dsm_calib_*` and selects the
  normal DSP program/config/profile 0 at boot. Boot starts muted/off via safe
  defaults; approved UCM ceilings are Speaker Digital Volume 231 (-6 dB),
  DAC1 127 (0 dB), CBJ Boost 28 (+30 dB), STO1 ADC 24,24, with stock PipeWire
  cubic volume and software default 0.40. `navi-audio-status` reports
  `mode=per-unit-vpd` (exit 0) or `safe-defaults` (exit 10) with source/package
  hash/reason.
- Camera/fingerprint/EC hardware: internal USB UVC camera `30c9:00fa` on
  `xhci-mtk`; fingerprint MCU on `spi5` (`cros_ec_fp`, pio12 IRQ/pio26 reset/
  pio27 boot0, pp3300_fp; Nuvoton NPCX99FP, Elan sensor); EC light sensors
  (clear + RGB) via `cros-ec-sensorhub`; no EC accelerometer/gyro.
- Media hardware: MT8196 JPEG encoder/decoder (`jpeg_encoder`/`jpeg_decoder`
  nodes under VEN domains, SMMU SIDs 165/164) and VCP video codec
  decoder/encoder (`vdec`/`venc` nodes, SMMU 179/176, VCP firmware
  `mediatek/mt8196/vcp.img`); enabled on Navi in commit #24. JPEG enc/dec,
  H.264 enc/dec and H.265 dec validated on wip91; HEVC encode blocked by
  firmware buffer-count mismatch (details in `REMAINING_WORK.md`).
- **USB Gadget/MTU3 is hardware-blocked on Navi:** external USB ports
  (USB-C0/C1, USB-A0, internal BT) are downstream of the onboard Parade
  PS5511 hub (`1da0:5511/55a1`, "NAVI_V1.1.7.3") on `ssusb0`; `ssusb1` is the
  internal camera. No exposed direct DRD/role-switch port exists without
  hardware change. The MTU3 gadget driver itself is mainlined in 7.3.
- **Firmware/GBB safety:** do not modify firmware/SPI/VPD; changing dev-mode
  GBB flags requires the Ti50 CCD/SuzyQ recovery prep, private full-SPI backup,
  SuzyQ write rehearsal, and rollback procedure in `dev_mode_tweaks/README.md`. Current
  state remains unapplied (GBB flags `0x0`, 30 s developer warning + beep;
  `Ctrl+U` skips). Keep a ChromeOS recovery USB; never boot the old 6.6.76
  vendor image.

## Suspend / lid / power

See `SUSPEND_RESEARCH.md` for technical details and logs.

- Firmware exposes **s2idle only** (no deep/S3).
- Real s2idle was fixed by the MCUPM handshake driver (`TASK_STA=3`); earlier
  PSCI CPU_SUSPEND `-2` / CPU spin was MCUPM firmware stuck in INIT.
- Required suspend fixes: MCUPM handshake (commit 19), `cros_ec` S0ix host-sleep
  events (#14), SPMI/PMIC wake propagation (#16), PCIe resume reset (#15),
  CRTC suspend vblank skip (#12), and MFG `GENPD_FLAG_ALWAYS_ON` workaround
  (#17; removes `-ETIMEDOUT`, leaves MFG domain on during sleep).
- Production `systemctl suspend` is unmasked; logind policy suspends on lid
  close (battery/AC) and suspend key, ignores docked lid. Journal capped at
  100M.
- **Lid-close fix (wip80):** Elan touchpad `wakeup-source` removed. While lid
  was closed the touchpad streamed normal touch reports during suspend prep;
  with wakeup-source they became PM wakeup events and aborted suspend. Touchpad
  now powers off in suspend; Goodix digitizer also powers down (i2c-hid
  PWR_SLEEP + VDD/reset power-down). Lid-open/EC, keyboard, RTC and PMIC wake
  remain; trackpad physical wake is disabled as a tradeoff. Test:
  `work/logs-wip80-lid-test/` (`success=1`, `fail=0`, no double suspend).
- **Power soak:** wip78 30-minute production soak: 0.72 Wh / ~1.43 W average
  over 1817 s (`work/logs-wip78-prod-soak-30m/`); wip75 5-minute soak: 0.11 Wh
  / ~1.32 W. ChromeOS likely idles lower (<1 W) due vendor GPUEB/S0ix tuning.
  Lower-power s2idle is explicitly deferred (replace MFG always-on workaround
  with proper non-noirq GPUEB suspend/resume, then multi-hour soak).
- **Residual suspend prep latency:** NetworkManager 5 s inhibitor timeout +
  ~6 s USB-btrfs filesystem sync before display-off. Rootfs is on USB btrfs;
  moving to internal UFS later will remove this latency and improve robustness.

## Kernel / DT / config summary

- Current branch `audio_bringup`: **31 logical commits** (21 `navi-wip80` +
  2 audio + 3 media + 1 VCP + 1 fingerprint DT + 1 EXDMA runtime PM;
  **33 files** = 29 C/header/Makefile/Kconfig + 4 DTS); full diff
  `work/builds/wip95/kernel-source.patch` sha256
  `1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`;
  `work/patch-series-audio_bringup/` (31). Kernel baseline/release metadata:
  `arch-navi/kernel/kernel-baseline`, `kernel-release`, refreshed by
  `arch-navi/tools/refresh-kernel-metadata.sh`.
  Earlier 21-commit `navi-wip80` baseline: `work/builds/wip80/kernel-source.patch`,
  `work/patch-series-wip80/`. Full inventory/upstream checks:
  `KERNEL_PATCHES.md`.
- Display/vdisp: DVO polarity/SOF delay, OVLSYS crossbar/EXDMA, MMSYS DLI1
  CB9 route, POSTMASK/CCORR/GAMMA relay, OUTPROC mode/trigger + temporary
  `OVL_OUTPROC_FME_UND_INTEN`, VDISP IRQ merge, EXDMA per-layer runtime PM
  (#29 fixes external-monitor unplug hardware-cursor corruption/SMMU faults);
  DRM/CRTC route backports and suspend vblank skip. See `DISPLAY_BRINGUP.md`.
- Input: MT6373 OCP IRQ fix (Goodix GT7986U touchscreen on i2c2 `0x14`),
  Elan ekth3000 trackpad on i2c0 `0x15` with 150 ms power-up delay; DT trackpad
  `wakeup-source` omitted for lid suspend.
- Suspend/wake: cros_ec S0ix, SPMI/PMIC wake propagation, PCIe resume reset,
  CRTC vblank skip, MCUPM init driver + `mcupm@c240000` DT node, MFG always-on
  workaround; media VCP idle feature release (commit #25) avoids VCP blocking
  s2idle after codec access; VCP suspend timeout warnings fixed by kernel #28
  (included in current image #60).
- DTS: Navi board bring-up (eDP `samsung,atna33xc20` enable GPIO216, ANX7625
  bridge-only on i2c4 `0x58` GPIO14/81/86, DSI0 path, Elan/Goodix, keyboard
  backlight, GPU/UFS rails, nine PMIC `regulator-always-on` rails preventing
  ~43 s poweroff, fixed `pp1800_vfp`, audio disabled in base board DTS and
  enabled in audio commit #22, no fake HDMI/GMAC/mmc1);
  Rauru DSC1 relay route fix; Rauru I2S3 off-state bias fix (#30:
  `bias-pull-down = <MTK_PUPD_SET_R1R0_10>` with DT comment, fixing a
  pre-existing base-DT R1/R0 invalid-argument bug); `mt8196.dtsi`
  `mcupm@c240000` node.
- Config: `CONFIG_MTK_MCUPM=y`; `CONFIG_OPTEE`/`CONFIG_OPTEE_INSECURE_LOAD_IMAGE`
  and `CONFIG_I2C_GPIO` disabled. MTU3/gadget/role-switch built-in, configfs=m
  (moot for external gadget due hub). Audio uses already-enabled
  `CONFIG_SND_SOC_MT8196`, `CONFIG_SND_SOC_MT8196_NAU8825`,
  `CONFIG_SND_SOC_RT5682S`, `CONFIG_SND_SOC_TAS2781_I2C`, `CONFIG_SND_SOC_DMIC`,
  `CONFIG_SND_SOC_HDMI_CODEC`; no audio codec/AFE driver changes beyond the
  machine-driver dead-control cleanup in `KERNEL_PATCHES.md` #23.
- Media config: `CONFIG_MEDIA_SUPPORT=y`, `CONFIG_MEDIA_CONTROLLER=y`,
  `CONFIG_VIDEO_MEDIATEK_JPEG=y`, `CONFIG_VIDEO_MEDIATEK_VCODEC=y`,
  `CONFIG_VIDEO_MEDIATEK_MDP3=y`, plus enabled for wip90+:
  `CONFIG_MTK_VCP_MBOX=y`, `CONFIG_MTK_VCP_IPC=y`, `CONFIG_MTK_VCP_RPROC=y`,
  `CONFIG_VIDEO_MEDIATEK_VCODEC_VCP=y`. Navi DT enables JPEG/vdec/venc nodes
  (commit #24); `mediatek/mt8196/vcp.img` must be available in initrd/rootfs.
- No `NAVIDBG` instrumentation and no CMDQ bypass in active tree. Temporary
  PSCI/cpuidle/SCMI/CM_MGR diagnostics and wip52 idle-state DTS override were
  removed.

## Rootfs / initrd / userspace

- **Workspace cleanup (2026-12-31):** Arch phase is active. Old
  `work/archive/navi-arch-*` directories are metadata-only (checksums/manifests
  + `PRUNED.txt`); current Arch image/rootfs live in `arch-navi/arch-rootfs/`.
  The validated Debian fallback image `work/navi-debian-wip95.img`,
  `work/rootfs-provision/`, `work/builds/`, and referenced logs remain.
  Debian intermediate build inputs (`navi-debian-provisioned-base.img`,
  `rootfs-snapshot-wip95.btrfs`, old bootparts/initrds/FIT trees,
  `navi-kbuild-wip`) were pruned; the Debian workflow/commands below are
  historical reference only.
- **Arch phase:** use `arch-navi/overlay/` + `arch-navi/arch-rootfs/build-arch-image.sh`
  (+ `render`/preflight tools); firmware is populated per `docs/ASSETS.md`,
  `bootloader.bin` is generated and initrd static `busybox` is copied from the
  rootfs at build time. Debian provisioning below is retained as the wip95
  fallback/reference.
  Firmware blobs, `bootloader.bin`, compiled `navi-input-actions`, SSH
  keys, and WiFi profiles are **local-only/gitignored** and absent from repo
  history; supply them locally (see `.env.example`).
- **Provisioned rootfs base (Debian reference; base image/snapshot pruned 2026-12-31; historical):**
  formerly `work/navi-debian-provisioned-base.img` from a compact snapshot of
  the live rootfs. Provisioning source:
  `work/rootfs-provision/provision-rootfs.sh` + `files/` (idempotent): SSH key,
  sudoers `NOPASSWD`, hostname `changeme`/machine-id, logind suspend drop-in,
  journald watchdog/100M cap, Mali arch13.8 firmware, **MT7925 WiFi/BT firmware
  synced with initrd** (build `20260605`; removes WMT timeout/reset retries),
  **first-boot `navi-grow-rootfs.service`** (`btrfs filesystem resize max /`),
  `navi-input-actions` (brightness/keyboard-backlight keys),
  `navi-net`/`navi-udhcpc` (dock USB Ethernet), SSH enabled, `kexec-tools`,
  Mesa 26.1.6 backports + `glmark2-es2-drm`/`glmark2-drm`/`kmscube`/
  `vulkan-tools`, Sway/seatd/foot/grim/wayland-utils, `navi-sway-session`
  wrapper + `/etc/navi/sway.conf` (seatd enabled), **TAS2563 firmware**
  (`tas2563RCA4.bin` + `tas2563_coef.bin` in `files/lib/firmware/` installed to
  `/lib/firmware/`), **`mediatek/mt8196/vcp.img`** (VCP firmware installed
  by provisioning), **`navi-audio-init.service`** + `navi-audio-status` +
  `navi_audio_alsa.py` (safe muted defaults, VPD per-unit calibration cache,
  fallback/status), **PipeWire/WirePlumber userspace** (`pipewire-audio`
  package removing PulseAudio, Navi UCM2 profile under `/usr/share/alsa/ucm2`,
  global user-unit links/masks, Sway `wpctl` volume/mute keys),
  **`v4l-utils` + `gstreamer1.0-tools`** media test packages (added to
  provisioning wip90+; installed live on current rootfs), removes old debug/OP-TEE files and the old 512MB
  swapfile/fstab entry (16G RAM; compact rootfs). The compact 3.9G image stays
  small: host `work/flash-navi-full-image.sh` grows partition 4 to the target
  disk end after flashing, and the first-boot service expands btrfs to fill it.
  Former generic base snapshot `work/rootfs-snapshot-wip95.btrfs` (pruned
  2026-12-31; historical) excludes
  `/var/lib/navi-audio`, user WirePlumber/audio state and caches so each
  machine generates its own VPD calibration cache and fresh user audio state;
  `navi-audio-init.service` runs before `multi-user.target`, applies safe
  defaults, caches VPD calibration on first boot, restores cache on later boots,
  and reports mode in `/run/navi-audio/status.json`. At user login PipeWire,
  WirePlumber, pipewire-pulse start via global user-unit links; UCM applies
  fixed conservative hardware ceilings and PipeWire software volume defaults
  to 0.40.
- **Initrd (`work/fixed-debug-initrd`, pruned 2026-12-31; design reference):**
  ~3.3 MB compressed pure
  mount/switch_root initramfs (proc/sys/devtmpfs/devpts, wait `LABEL=rootpart`,
  mount btrfs rw, bind dev/proc/sys, switch_root). Boot-required firmware
  stays in initrd because built-in drivers probe before `/init`:
  `mediatek/mt7925`, `regulatory.db*`, `arm/mali/arch13.8/mali_csffw.bin`,
  `rtl_nic`, **`tas2563RCA4.bin` + `tas2563_coef.bin`** (TAS2563 codec probes
  before `/init`), **`mediatek/mt8196/vcp.img`** (VCP boots before `/init` for
  media codec probes). No modules, debug logs, audit/test helpers, or provisioning
  writes.
- **Userspace:** Debian multi-user console login; user `linux` / password
  `changeme`, SSH key installed, passwordless sudo via
  `/etc/sudoers.d/90-navi-dev`, hostname `changeme`. Services:
  `navi-input-actions`, `navi-net`, `seatd`, SSH, NetworkManager (WiFi),
  systemd-logind, `greetd`+`tuigreet` login manager on tty1 (live-tested
  session). Sway via `/usr/local/bin/navi-sway-session` + `/etc/navi/sway.conf`
  with Xwayland enabled/verified; validated on eDP-1 with foot
  (`work/logs-wip82-sway-test/`, `work/logs-wip93-fresh-validation/login-*.txt`).
  Audio hardware paths work; `navi-audio-init.service` applies conservative
  muted/off boot defaults, applies per-unit VPD calibration and normal DSP
  config at boot, and `navi-audio-status` shows `per-unit-vpd` vs `safe-defaults`.
  PipeWire/WirePlumber + Navi UCM2 profile are installed: default sink/source,
  software volume/mute via Sway `wpctl` keys capped at 100%, hardware ceilings
  fixed by UCM; `aplay`, `paplay`, `pw-play`, `parec` tested. Headphone/headset
  physical UCM paths were unplugged then; BT audio profiles untested at that
  point (see 2026-12-28 audio/BT validation in status at a glance and
  `REMAINING_WORK.md` for remaining gates).
  Rootfs is on USB btrfs and auto-grows to fill the USB stick; rootfs
  provisioning is baked into the base image and **from-scratch full-disk flash
  of wip84 and wip88 is validated** (wip88 cold boot + generic first-boot VPD
  calibration generation + cached second boot + auto-grow + speaker/DMIC audio
  + RTC s2idle wake + services/BT/WiFi; logs `work/logs-wip88-fullflash-test/`;
  wip84 logs `work/logs-wip84-fullflash-test/`). New generic base wip89 adds
  PipeWire/WirePlumber/UCM/userspace policy and is live-tested; wip91 adds
  media enablement/VCP fixes and is live kernel-tested; full-flash validation
  of wip89/wip91 was superseded by validated wip93/wip95. The base image and provisioning script include Mesa
  26.1.6 backports/test tools, Sway stack, TAS firmware install, audio boot
  service/VPD calibration, PipeWire/WirePlumber, UCM2 profile and Sway `wpctl`
  volume/mute bindings.
- **Canonical cmdline** (`work/image-src/navi-debug.cmdline`; depthcharge
  prepends `cros_secure`/`arm64.nomte`, hence duplicates in `/proc/cmdline`):
  `cros_secure console=tty1 console=ttyS0,115200 earlycon root=LABEL=rootpart rootwait rw loglevel=7 panic=0 systemd.unit=multi-user.target arm64.nomte irqchip.gicv3_pseudo_nmi=1 cpuidle.governor=teo`
- `work/image-src/navi-kexec.cmdline` is the same without `cros_secure`.

## Build / flash / device workflow

- **Arch workflow (current):** `arch-navi/arch-rootfs/build-arch-image.sh`,
  `arch-navi/tools/build-kernel.sh`, `fetch-arch-rootfs.sh`,
  `fetch-firmware.sh`, `preflight-arch.sh`, `flash-navi-arch-image.sh`,
  `verify-navi-arch-usb.sh`; see `docs/BUILDING.md` and `docs/ARCH_KDE.md`.
- Historical Debian workflow (inputs pruned 2026-12-31):
  `work/build-navi-image.sh <name> [--base ...] [--bootpart-base ...] [--initrd-src ...] [--image-src ...] [--skip-kernel]`.
  Defaults: base `work/navi-debian-provisioned-base.img`, bootpart
  `work/bootpart-display17.img`, initrd `work/fixed-debug-initrd`, image-src
  `work/image-src` (these Debian inputs were pruned 2026-12-31; historical
  reference only). After writing/verifying a full image,
  `work/flash-navi-full-image.sh` (default image `work/navi-debian-wip95.img`)
  moves the backup GPT and grows partition 4 to the end of the USB device;
  `work/verify-navi-usb.sh` checks wip95 partition hashes.
  Outputs `work/navi-debian-<name>.img`,
  `work/bootpart-<name>.img`, `work/fit-<name>/`, `work/builds/<name>/`.
  Manifest records `git_head`, `git_base_ref`, `git_diff_sha256`, config,
  initrd/source hashes. The script captures the full diff relative to
  `NAVI_BASE_REF` (default `f767ef494187...`), including committed branch work.
  `SOURCE_DATE_EPOCH=0`, `TZ=UTC`. (wip80 manifest was built before the 21
  logical commits; its diff sha matches `navi-wip80` tree exactly.)
- Kernel build directly: use `arch-navi/tools/build-kernel.sh` (clones/applies
  patch series, builds with O=`arch-navi/kernel/build-wip`, copies artifacts);
  equivalent manual make:
  `make -C linux-mtk-wip O="$PWD/arch-navi/kernel/build-wip" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j4 Image dtbs`
  (from project root; `O` must be absolute because `-C` changes directory;
  link with `-j4`, as `-j12` can OOM). Old `work/navi-kbuild-wip` was pruned.
- Images are kept in `work/` only; never copy to Downloads. Use
  `cp --reflink=never` for working copies. Verify image with `sha256sum`,
  `sgdisk -v`, and `futility vbutil_kernel --verify`.
- Device: SSH `linux@<device-ip>`, password `changeme`; passwordless sudo;
  `/sbin/kexec` installed (kexec-tools 2.0.29). Rootfs USB is normally `/dev/sdb`
  (`sdb1/2` KernelA/B, `sdb3` bootpart, `sdb4` rootpart); **never write
  internal `sda`/`nvme*`**. USB rootfs can appear as `/dev/sdc4`; always verify
  via `rootpart` label.
- **DTB changes require cold boot:** `kexec_file_load` ignores userspace
  `--dtb` and rebuilds FDT from running DT; `kexec_load -c` hangs without
  `CONFIG_PROC_KCORE`. Flash kpart to KernelA/KernelB on the USB rootfs device
  and reboot; kexec is for kernel-only iterations.
- Cold flash pattern: `scp work/fit-<name>/navi-debug.kpart
  linux@<device-ip>:/tmp/`; on device derive `DEV` from `rootpart` label,
  `sudo dd if=... of=${DEV}1 bs=4M conv=fsync` and `${DEV}2`, sync, reboot.
- Suspend helper for tests: `work/logs-*` contain validation logs; test
  scripts use `/usr/bin/busybox` (not `/usr/local/bin/navi-busybox`). Device
  suspend can drop SSH/WiFi; wait for reconnect. Do not rely on USB mass-storage
  heavy write loops; they can stall in D-state.
- Rootfs changes over SSH are not reproducible; use `arch-navi/overlay/` +
  `arch-navi/arch-rootfs/build-arch-image.sh` for Arch, or
  `work/rootfs-provision/` + a new base snapshot for the Debian fallback.

## Repositories / paths / doc map

- Kernel tree: `linux-mtk-wip` (worktree of `linux-mtk`; active branch
  `audio_bringup`; baseline `wip-mtk-staging` at `f767ef494187`; `navi-wip80`
  at `4979ca11438f` with the first 21 commits); standalone build clone
  `arch-navi/kernel/linux-mtk-wip/`; old build dir `work/navi-kbuild-wip`
  pruned. Current source/build tools: `arch-navi/tools/check-kernel.sh`,
  `build-kernel.sh`.
- Historical display17 tree: `linux-mtk` branch `navi-dt-bringup`
  (`fc32e1fd188e`), diff `work/display17-bringup-kernel.patch`; its working
  tree currently has uncommitted historical modifications and is not used
  for builds.
- Reference vendor/ChromeOS tree: `kernel-navi` (6.6.156 source, offline
  reference only; live ChromeOS was 6.6.147). ChromeOS comparison artifacts:
  `work/logs-chromeos-mcupm-dump2-20261223/`,
  `work/logs-chromeos-suspend-173600/`, etc.
- Active docs:
  - `NAVI_BRINGUP.md` — this file: state, hardware, build/device workflow.
  - `REMAINING_WORK.md` — prioritized open work and deferred items.
  - `daily_driver_readiness.md` — feature matrix for daily-driver readiness
    (working/partial/untested/not implemented/N/A per feature).
  - `SUSPEND_RESEARCH.md` — s2idle/lid/power technical reference and logs.
  - `DISPLAY_BRINGUP.md` — display path, DT/patch details, right-port policy.
  - `COLLABORA_STATUS_AUDIT.md` — per-row Collabora audit on Navi.
  - `collabora_status.md` — upstream Collabora status snapshot.
  - `KERNEL_PATCHES.md` — logical commit inventory, upstream-supersession
    checks, future patch workflow.
  - `DOCUMENT_AUDIT_INSTRUCTIONS.md` — repeatable documentation audit/trim
    checklist and doc scope rules.
  - `HANDOFF_NEXT.md` — current next-session handoff/checklist.
  - `FINGERPRINT.md` — ELAN/Nuvoton fingerprint MCU stack (fprintd +
    libfprint-crfpmoc), live prototype results, limitations.
  - `UFS_MIGRATION_PLAN.md` — current internal-UFS install (live installer,
    partition/backup layout, validation) and update/rollback notes.
  - `UPDATE_ROLLBACK_PLAN.md` — back-up matrix and KernelA/B update/rollback
    design (`update-usb-kernel.sh` + `refresh-kernel-metadata.sh`).
- Artifacts: `work/patch-series-audio_bringup/` (31 generated patches + README),
  `work/patch-series-wip80/` (21 patches + README), `work/builds/wip80/`,
  `work/builds/wip83/`, `work/builds/wip84/`, `work/builds/wip85/`,
  `work/builds/wip86/`, `work/builds/wip87/`, `work/builds/wip88/`,
  `work/builds/wip89/`, `work/builds/wip90/`, `work/builds/wip91/`,
  `work/builds/wip92/`, `work/builds/wip93/`, `work/builds/wip95/`
  (manifest/full diff/config/initrd), `work/rootfs-provision/` (reference),
  `work/logs-wip80-lid-test/`,
  `work/logs-wip80-fullflash-test/`, `work/logs-wip80-fw-sync/`,
  `work/logs-wip82-grow-rootfs/`, `work/logs-wip82-headless-gpu/`,
  `work/logs-wip82-sway-test/`, `work/logs-wip83-fullflash-test/`,
  `work/logs-wip84-stability/`, `work/logs-wip84-fullflash-test/`,
  `work/logs-wip87-audio/`, `work/logs-wip87-audio/chromeos-parity/`,
  `work/logs-wip88-fullflash-test/`, `work/logs-wip89-audio-userspace/`,
  `work/logs-wip90-media/`, `work/logs-wip78-prod-soak-30m/`,
  `work/logs-wip75-soak-300s/`.
- Historical journals archived in `work/archive/`:
  `docs-wip80/`, `docs-wip84-pre-audit/`, `docs-wip84-post-stability/`,
  `docs-wip84-fullflash-audit/`, `docs-audio-bringup/`,
  `docs-audio-vpd-service/`, `docs-wip88-fullflash-test/`,
  `docs-wip89-audio-userspace/`, `docs-wip89-audio-production-gates/`,
  `docs-wip91-media/`, `docs-wip93-camera-fp-ec/`, `docs-volume-policy-20261228/`,
  `docs-vcp-fix-20261228/`, `docs-pre-display-runtimepm-20261228/`,
  `docs-pre-dp-audio-bake-20261229/`, `docs-pre-dt-bias-20261229/`,
  `docs-pre-vulkan-20261229/`, `docs-pre-live-installer-20270102/`,
  `initrd-init-debug-wip75.sh`, `initrd-init-wip78-provisioning.sh`,
  `patch-series-wip80-11/`.

## Historical milestones (summary only; details in archive)

- display17: first Debian login on internal eDP on `linux-mtk`.
- wip20: left USB-C0 DP via DSI0 -> ANX7625 test bars.
- wip25: Elan trackpad working; wip37: MT6373 OCP IRQ fix -> Goodix touchscreen;
  wip39: dock Ethernet/DHCP/PD validated.
- wip54: PMIC/SPMI wake propagation -> RTC alarm wake.
- wip72–wip75: MCUPM handshake fix (`TASK_STA=3`) -> real s2idle; clean driver
  / wip52 idle-state override removed; 5-min soak.
- wip76–wip78: MFG timeout workaround, Elan power-up delay, OP-TEE/I2C_GPIO/
  debug initrd cleanup, production `systemctl suspend`, 30-min soak.
- wip79: provisioned rootfs snapshot base + minimal initrd.
- wip80: lid-close suspend/wake fixed by removing Elan wakeup-source; 21
  logical commits recorded in git branch `navi-wip80`.
- wip81–wip84: MT7925 firmware sync, post-flash rootfs auto-grow, Mesa 26.1.6
  backports/test tools, minimal Sway session baked into base; wip83 and wip84
  full-flash validated.
- wip85–wip87: audio bring-up on branch `audio_bringup` (Navi audio DT using
  existing drivers, TAS2563 firmware in initrd/provisioning, machine-driver
  dead-control cleanup); speakers/headphones/DMIC/headset mic + audio s2idle
  resume validated with manual safe mixer levels; manual routes/volumes only.
- wip88: ChromeOS-parity audio boot service + generic base snapshot:
  `navi-audio-init.service` applies conservative muted/off defaults, applies
  factory per-unit TAS2563 calibration from read-only VPD (cache on first boot,
  reapply cached on later boots), selects program/config/profile 0, and reports
  `per-unit-vpd` vs `safe-defaults` via `navi-audio-status`. **Full-flash
  validated**: first boot source `chromeos-vpd`, second boot source `cache`,
  auto-grow 29G/26G free, 0 failed units, BT/WiFi clean, speaker+DMIC audio
  verified on both boots, s2idle `success=1 fail=0` with audio state preserved;
  headphone/headset physical tests skipped (unplugged). Logs
  `work/logs-wip88-fullflash-test/`.
- wip89: audio userspace integration on generic refreshed base (historical): PipeWire
  1.4.2/WirePlumber 0.5.8 (trixie `pipewire-audio`), PulseAudio removed/masked,
  Navi UCM2 profile (Speaker 4ch, Headphones, DMIC, headset mic) with fixed
  conservative hardware ceilings at that time (Speaker 160 / DAC1 60;
  superseded by 2026-12-28 231/127), software volume
  default 0.40, Sway `wpctl` volume/mute keys capped at 100%; `sway --validate`,
  `pw-play`/parec 660 Hz & 4 kHz speaker/DMIC tests (both sides), `aplay`/
  `paplay`, volume/mute semantics, s2idle resume and reboot auto-start validated
  live; superseded by later full-flash-validated builds. Logs
  `work/logs-wip89-audio-userspace/`.
- wip90–wip91: MT8196 media codec acceleration enablement on Navi (commits
  #24–#26): enabled JPEG/vdec/venc DT nodes; enabled VCP build config and
  installed `mediatek/mt8196/vcp.img` in initrd/provisioning; live-validated
  JPEG enc/dec, H.264 enc/dec, H.265 dec; added VCP idle feature release fix
  for s2idle and cached decoder capability query; `rtcwake` s2idle
  `success=2 fail=0` with post-resume codecs; HEVC encode open (firmware
  buffer-count mismatch), VCP suspend timeout later fixed by #28; wip91 built and
  live kernel-partition boot-tested; superseded by later full-flash-validated builds. Logs
  `work/logs-wip90-media/`.
- 2026-12-28/29: ChromeOS-parity audio ceilings/volume policy; BT RFCOMM/UINPUT
  config enablement; Vulkan live test then baked into image; display
  external-monitor unplug hardware-cursor corruption root-caused and fixed by
  commit #29; DP audio validated audible/unplug-replug/post-s2idle and baked;
  DTB #30 Rauru I2S3 off-state bias fix (pre-existing base DT bug) and baked
  Vulkan packages in final image `91607fc7...` (2026-12-29).
- wip92–wip93: camera/fingerprint/EC bring-up: enabled built-in UVC and
  cros_ec chardev; UVC camera `/dev/video5` at that boot (node can renumber) live capture (1280x720 MJPG / 640x480
  YUYV) validated; SKU5 fingerprint MCU DT enabled (commit #27) -> `/dev/cros_fp`
  raw commands + ELAN sensor info v2; EC ALS IIO works (clear lux), RGB sensor
  raw works but mainline lacks RGB IIO support; no accel/gyro; s2idle
  `success=1 fail=0` with nodes preserved; **wip93 full-flash validated
  2026-12-26** (camera, JPEG/H.264/H.265, FP raw, EC ALS, s2idle, 0 failed
  units; logs `work/logs-wip93-fresh-validation/`). EC charge sustainer v3 raw
  control verified and left 80/80; **userspace boot service implemented/tested**
  (`work/rootfs-provision/`, docs `BATTERY_CHARGE_LIMIT.md`); standard sysfs
  optional pending. Logs `work/logs-wip90-media/`.
