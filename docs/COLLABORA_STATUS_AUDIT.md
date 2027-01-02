# Collabora Dev-Ready audit for Navi (MT8196)

> **UNOFFICIAL REFERENCE ONLY — DO NOT CONTACT COLLABORA OR UPSTREAM
> MAINTAINERS ABOUT THIS REPOSITORY.** This project is independent and not
> affiliated with or endorsed by Collabora. The table audit below is a
> reference snapshot; for issues with this repository, use **this
> repository's issues only** (see `../SUPPORT.md`).

Scope: per-row audit of the upstream Collabora status table
(`collabora_status.md`) against actual Navi hardware/software state. Historical
audit logs are archived in `work/archive/docs-wip80/COLLABORA_STATUS_AUDIT.md`.

## Current status (branch audio_bringup 31 commits; wip95 validated; live installer `49ab77b7...` installed to internal UFS 2027-01-02; Arch+KDE USB recovery image `424c0400...` built 2026-12-31 with DTB #30/#31 + battery KCM/CLI + fingerprint stack + SDDM login; 2027-01-02)

- **Kernel:** baseline `origin/wip/mtk/mtk-staging` `f767ef494187` + 33 files
  (29 C/header/Makefile/Kconfig + 4 DTS) = **31 logical commits** on local
  branch `audio_bringup` (21 `navi-wip80` + 2 audio + 3 media + 1 VCP + 1
  fingerprint DT + 1 EXDMA runtime PM + 1 Rauru I2S3 bias DT + 1 lazy CMDQ
  slot allocation), clean at
  `7b069dbfe45c6f61ff85f08cb940c35177d8286d`; full diff sha256
  `1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`; see
  `KERNEL_PATCHES.md`. Current device runs an internal-UFS install from
  live image `49ab77b7...` (target rootfs `1dc8a11b...`, target kpart
  `ee674eb3...`; audit 2027-01-02); USB recovery image `424c0400...` built 2026-12-31 UTC
  (kernel build #60 + #31 lazy CMDQ slot fix + #28/#29/#30 + config-only
  `CONFIG_BT_RFCOMM=y` / `CONFIG_INPUT_UINPUT=y`, 102 built-ins, baked DP
  audio overlay + Vulkan + battery KCM/CLI + fingerprint stack `fprintd` +
  local `libfprint-crfpmoc` + SDDM 0.21 login with password/fingerprint PAM
  and `pam_permit.so` fix; preflight passed and **live-validated 2026-12-31**
  — SDDM password login, SDDM fingerprint login, KDE enrollment,
  KScreenLocker unlock). Previous `e480f9e3...` was live-validated 2026-12-31
  (KDE System Settings enrollment, fprintd `verify-match`, KScreenLocker
  fingerprint unlock).
  Fingerprint CLI prototype on `0d9f019d...` 2026-12-31: ELAN FPMCU enroll +
  same-finger verify `MATCH` (low coverage no-match). Previous `0d9f019d...`
  (battery KCM live-validated 2026-12-31, archived
  `work/archive/navi-arch-0d9f019d/`) and `91607fc7...` (2026-12-29, archived)
  had 0 failed units, #31 cursor fix, #30 clean, Vulkan `vkcube` rc=0, 3/3
  RTC s2idle cycles, clamshell 4 cycles.
  Previous image
  `83ef5209...` booted cleanly 2026-12-29 (0 failed units, #30 boot warning
  absent, Vulkan `vulkaninfo` sees Mali-G925/panvk) and exposed external-only
  hardware-cursor bottom-band/right-stretch artifact; root-caused to external
  CRTC-4 missing CMDQ channel (CPU fallback writes) and fixed by #31; validated
  live on `91607fc7...` (external hardware cursor artifact gone; internal event
  0x57 / external event 0x58). Previous `e33431b0...` validation live (kernel build
  #58/#29; display #29 hotplug + DP audio audible/unplug-replug/post-s2idle)
  archived under `work/archive/navi-arch-91607fc7/`; `e33431b0...` archived under
  `work/archive/navi-arch-e33431b0/`; `83ef5209...` archived
  under `work/archive/navi-arch-83ef5209/`; intermediate `20d71ad5...`
  archived under `work/archive/navi-arch-20d71ad5/`; `95227762...` (DP audio +
  DTB #30 before Vulkan bake) archived under `work/archive/navi-arch-95227762/`;
  earlier `9ca0e2fa...` (kernel build #57; audio/BT/Vulkan validation) archived
  under `work/archive/navi-arch-9ca0e2fa/`;
  `cd3816a6...` archived under `work/archive/navi-arch-cd3816a6/`;
  `c8381f47...` archived/validated.
  Commit #28 fixes VCP suspend status register offsets (warning-free; included
  in current image). Commit #29 keeps each EXDMA layer device runtime-resumed
  while active so shared SMI LARBs stay active; fixes external-monitor unplug
  hardware-cursor corruption/SMMU faults (validated live on `e33431b0...`).
  Commit #31 allocates CMDQ mbox channel/stream-done event lazily on CRTC
  enable, preventing inactive output paths from consuming the 2 mutex slots and
  fixing external hardware-cursor CPU-fallback artifacts (validated live 2026-12-29
  validation).
- **Images:** **Debian wip95 full-flash validated 2026-12-26** (refreshed base adds
  battery service 78/82/media tools/VCP rootfs firmware + desktop login; logs
  `work/logs-wip95-fullflash-validation/`; manifest `work/builds/wip95/`).
  **wip93 previous full-flash-validated 2026-12-26** (fresh cold flash:
  boot/VPD cache/media/camera/FP raw/EC ALS/charge sustainer/s2idle; logs
  `work/logs-wip93-fresh-validation/`; manifest `work/builds/wip93/`); wip88
  previous full-flash-validated (VPD calibration/safe boot + speaker+DMIC
  audio; `work/logs-wip88-fullflash-test/`); wip84 earlier full-flash validated
  (Sway/Mesa base). wip89 PipeWire/WirePlumber + UCM + Sway volume keys
  live-tested. Validated Debian fallback image `work/navi-debian-wip95.img`
  (sha256 `5a0ff51e...`; manifests `work/builds/`); intermediate Debian
  base/snapshot and old initrd/FIT/kbuild artifacts were pruned in the
  2026-12-31 cleanup. Current Arch image `424c0400...` live-validated
  2026-12-31 (SDDM password/fingerprint, KDE enrollment, KScreenLocker);
  previous `91607fc7...` (kernel build #60 / 31 commits)
  validated live 2026-12-29 for #31 external hardware-cursor fix,
  HDMI/Vulkan/#30 checks, 3/3 RTC s2idle cycles and clamshell
  (`ARCH_KDE.md`; Plasma Wayland login +
  Xwayland, grow-rootfs, WiFi/SSH, camera/JPEG/VCP, audio safety defaults,
  idle s2idle `success=1 fail=0`).
- **Result (31 rows): 27 working, 3 hardware N/A, 1 hardware-blocked/N/A.**
  - **Working (27):** Basic boot, Bluetooth, Clocks, CPUFreq, Disp DSI Video
    (DSI0 -> ANX7625 left external DP path), Disp eDP/DP (internal eDP + left
    USB-C0 test bars; external DP resume/replug validated on `91607fc7...`),
    Disp PWM, DVFS,
    UART DMA, GPU, I2C, SPI, IOMMU, PCI-Express, XSPHY, Pinctrl, SPMI Bus,
    Power Domains, GP PWM, Regulator, RTC, Thermal, UART, USB Host, Watchdog,
    UFS, Wifi.
  - **Hardware N/A (3):** Disp HDMI (no onboard HDMI; dock HDMI/DP via USB-C
    DP-altmode), Ethernet (no onboard Ethernet; dock USB Ethernet worked
    wip39), SDcard (no microSD slot; `&mmc1` not enabled).
  - **Hardware-blocked/N/A (1):** USB Gadget (MTU3) — driver mainlined in 7.3
    and Collabora marks Rauru/Navi family Dev-Ready, but Navi external USB
    ports (USB-C0/C1/USB-A0/BT) are downstream of onboard Parade PS5511 hub
    (`1da0:5511/55a1`, "NAVI_V1.1.7.3") on `ssusb0`; `ssusb1` is the internal
    camera. Vendor/ChromeOS DT and live topology confirm; ChromeOS FDT has no
    `usb-role-switch`/gadget graph; `/sys/class/udc` empty. No exposed direct
    DRD/role-switch port without hardware change; forcing `ssusb1` peripheral
    would only test the driver on the internal camera port.
- **Beyond Collabora table:** Elan ekth3000 trackpad (i2c0 `0x15`, 150 ms
  power-up delay) and Goodix GT7986U touchscreen (i2c2 `0x14`, MT6373 OCP IRQ
  fix) work; internal keyboard/backlight work; dock RTL8153 Ethernet/DHCP and
  PD worked wip39; minimal Sway compositor works on eDP-1. Audio hardware
  paths work on `audio_bringup`: speakers (quad TAS2563), headphones (RT5682S),
  DMIC and headset mic capture, jack detection, and playback/capture after
  s2idle, validated with manual low-gain ALSA mixer setup + TAS2563 firmware;
  factory per-unit calibration from read-only ChromeOS VPD (`dsm_calib_*`) is
  applied by `navi-audio-init.service` together with safe muted boot defaults,
  with `navi-audio-status` reporting `per-unit-vpd` vs `safe-defaults`
  (no new codec/AFE driver code; only a machine-driver cleanup commit).
  Arch image uses PipeWire 1.6.12/WirePlumber 0.5.21 + Navi UCM2 with
  ChromeOS-parity ceilings (Speaker Digital Volume 231 / -6 dB, DAC1 127 /
  0 dB, CBJ Boost 28 / +30 dB, STO1 ADC 24,24; stock PipeWire cubic curve,
  software default 0.40, no extra service; user tested 25% acceptable).
  2026-12-28 validation on reflashed `cd3816a6...`: autonomous playback/
  capture, safe-defaults fallbacks, s2idle audio, wired headphone/headset-mic
  physical + s2idle + unplug restore, media keys, browser playback, ChromeOS
  config extraction read-only, speaker protection stress PASS (~84 s
  full-scale at max; ≤39 °C SoC; no TAS/I2C errors; caveats: no TAS fault
  telemetry, default DSP calibration, short run). Bluetooth A2DP AAC
  playback/reconnect/post-s2idle PASS; HFP/HSP blocked on old image by missing
  `CONFIG_BT_RFCOMM` (`=m`, no module tree), proven with temporary `rfcomm.ko`
  (mSBC/CVSD profiles, capture/playback work); permanent `CONFIG_BT_RFCOMM=y`
  + `CONFIG_INPUT_UINPUT=y` in previous image `9ca0e2fa...` (same config in
  live-validated `91607fc7...`), reflashed and validated 2026-12-28 (built-in config +
  `/dev/uinput`; HFP mSBC/CVSD switch,
  capture, cue playback, A2DP reconnect/playback, s2idle BT/HFP with post-resume
  HFP switch/capture; card defaults to A2DP after resume; one non-fatal SCO
  unknown-handle line). Wired headset mic re-test clean (0 clipped on normal
  speech; CBJ 28/STO1 24 kept). Vulkan live-tested via `vulkan-panfrost`
  (`vulkaninfo` sees Mali-G925/PanVK; `vkcube` rc=0); packages
  `vulkan-panfrost` 1:26.3.3-1 + `vulkan-mesa-implicit-layers` 1:26.3.3-1 are
  now baked into live-validated `91607fc7...`; Vulkan enumerate confirmed on
  `83ef5209...`, `vkcube --c 180` rc=0 on Wayland validated 2026-12-29.
  Volume-safety policy accepted as-is
  2026-12-28 (no extra clamp service; raw ALSA and >100% software residual
  documented). DP/ANX7625 audio validated 2026-12-28/29 with dock+monitor
  (UCM HDMI + WirePlumber S24_32LE; HDMI Jack/sink on, cue rc=0 width 24 no
  ASoC errors, audible on monitor 3.5 mm jack, physical unplug/replug
  re-enumerated sink, RTC s2idle post-resume cue rc=0); overlay baked into
  live-validated `91607fc7...`; pinctrl I2S3 off-state bug fixed by DT #30 in current
  image (#30 boot warning absent and post-playback check clean on
  `91607fc7...`, 2026-12-29); external hardware-cursor artifact fixed by #31
  (validated live 2026-12-29 on `91607fc7...`). Vulkan runtime check
  (`vulkaninfo` + `vkcube --c 180` rc=0) validated live 2026-12-29; 3/3 RTC
  s2idle cycles and 4 clamshell cycles clean (cosmetic crtc0 vblank warning
  only). Pending: optional production audio sign-off/soak.
  wip90–wip91 add MT8196 JPEG/video
  codec hardware: live-validated
  JPEG enc/dec, H.264 enc/dec, H.265 dec; VCP idle release fixes s2idle and
  cached query stops repeat timeouts. Open: HEVC hardware encode fails
  (`cores=0 dpb=0`; do not use), VCP suspend timeout fixed by #28 (included in
  current kernel #60 / live target + `424c0400...`). Camera UVC capture works (wip92/93),
  fingerprint MCU (`/dev/cros_fp`) works via userspace `fprintd` +
  local `libfprint-crfpmoc` (KDE enrollment, KScreenLocker, SDDM login
  live-validated 2026-12-31), EC ALS IIO works
  (RGB sensor needs backport), EC `EC_CMD_CHARGE_CONTROL` v3 sustainer
  verified (ChromeOS 80/80 persisted; SET 58/58 -> Discharging on AC, restore
  80/80 -> Charging) and **userspace boot service implemented/tested**
  (`navi-battery-charge-limit.service`, default 78/82 hysteresis, at-threshold
  IDLE 0 uA on AC; no standard Linux sysfs; docs `BATTERY_CHARGE_LIMIT.md`). wip93 fresh
  full-flash validated; Debian Sway+Xwayland login validated; Arch KDE
  Plasma image hardware-booted/validated 2026-12-27 (post-resume lockscreen
  required password, confirmed; cleanup rebuild adds FUSE/CUSE/overlayfs
  built-in + modules-load masks and is reflash-validated 2026-12-27 with
  `/dev/fuse`, active xdg-document-portal + portal mount, clean modules-load).
  Validation on `e33431b0...` (kernel build #58 / 29 commits) / baked into
  live-validated `91607fc7...` (31 commits incl. DTB #30): hardware cursor + external
  monitor plug/unplug with commit #29:
  no internal-eDP corruption/SMMU faults; cursor EXDMA active, external EXDMA
  suspended, shared LARB21 active; 0 SMMU faults/vblank timeout. Logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
- **Audio note (not a Collabora row):** no Collabora audio column; hardware
  bring-up was done as DT + firmware + VPD per-unit calibration + safe
  defaults + PipeWire/UCM userspace on branch `audio_bringup` / wip87–wip89;
  see `NAVI_BRINGUP.md`, `work/logs-wip87-audio/notes.md`,
  `work/logs-wip87-audio/chromeos-parity/notes.md`,
  `work/logs-wip89-audio-userspace/notes.md`.
- **Media note (not a Collabora row):** Collabora lists JPEG/Video
  encoder/decoder as "Sent" upstream; our tree already has the GENIO/FROMLIST
  driver stack and MT8196 DT nodes. Navi enablement + validation: commits
  #24–#26, logs `work/logs-wip90-media/notes.md`; HEVC encode open. Camera UVC,
  fingerprint MCU DT (#27) and EC light sensor validation are also in
  `work/logs-wip90-media/` (EC RGB IIO remains open; fingerprint enrolment/
  verification is now implemented in userspace via fprintd +
  libfprint-crfpmoc and live-validated 2026-12-31).
- **Suspend note (not a Collabora row):** s2idle-only; production
  `systemctl suspend` works, lid-close/wake validated wip80; 30-min soak
  0.72 Wh / ~1.43 W average. See `SUSPEND_RESEARCH.md`.
- **Intentional limitation:** right USB-C1 native DisplayPort disabled; left
  USB-C0 via DSI0 -> ANX7625 is the supported external display path.

## Per-item evidence

| Feature | Claim | Navi result | Evidence / notes |
|---|---|---|---|
| Basic boot | Dev-Ready | Working | Debian multi-user console reached; SSH/WiFi/input active |
| Bluetooth | Dev-Ready | Working | MT7925 BT firmware loaded, hci0 up errors=0; firmware synced (wip81+); clean across suspend cycles |
| Clocks | Dev-Ready | Working | clk_summary populated; all subsystems clocked |
| CPUFreq | Dev-Ready | Working | mtk-cpufreq-hw; policies 0/4/7, ~339 MHz–3.626 GHz |
| Disp - DSI Video | Dev-Ready | Working | DSI0 -> ANX7625 left USB-C0 external DP test bars; Arch+KDE external monitor plug/unplug validated 2026-12-28/29 on live-validated `91607fc7...` (#29 hardware-cursor fix; same stack in previous live-validated `0d9f019d...`); right native DP disabled |
| Disp - eDP/DP | Dev-Ready | Working | Internal eDP works; left USB-C0 external DP test bars + KDE monitor plug/unplug validated 2026-12-28/29; ANX7625 DP audio validated 2026-12-28/29 (UCM HDMI + S24_32LE rule, cue rc=0, audible on monitor 3.5 mm jack, physical unplug/replug, post-s2idle playback rc=0; baked into `91607fc7...`) |
| Disp - HDMI | Dev-Ready | N/A (hardware) | No onboard HDMI; dock HDMI/DP uses USB-C DP-altmode |
| Disp - PWM | Dev-Ready | Working | GP PWM controllers registered; panel backlight via eDP AUX |
| DVFS | Dev-Ready | Working | cpufreq + UFS devfreq + GPU devfreq + regulators |
| UART DMA | Dev-Ready | Working | mt8196-uart ttyS0/ttyS1 with APDMA; serial console active |
| Ethernet | Dev-Ready | N/A onboard; dock working | No onboard GMAC; dock RTL8153 (`0bda:8153`) link 1000 Mb/s + DHCP on wip39 |
| GPU | Dev-Ready | Working | panthor bound Mali-G925-Immortalis, arch13.8 firmware, devfreq; Mesa 26.1.6 backports in wip83/wip84 base render headlessly (Mesa 26.1.6 reports Mali-G725 MC11/Panfrost; Mesa 26.3.3 trial reported corrected Mali-G925-Immortalis MC11; glmark2 full benchmark + custom GLES/FBO/readback pass, kmscube works; glmark2 validation failures scene-specific); minimal Sway compositor baked into wip84 and tested on eDP-1 |
| I2C | Dev-Ready | Working | i2c-mt65xx active; Elan trackpad i2c0 0x15 and Goodix i2c2 0x14 work |
| SPI | Dev-Ready | Working | spi0 cros_ec + spi1 NOR; stability boot clean; historical wip14 cros-ec timeout plus one transient boot timeout in wip84 full-flash test (no recurrence) |
| IOMMU | Dev-Ready | Working | arm-smmu-v3 active; display/GCE/vcp/MDP groups |
| PCI-Express | Dev-Ready | Working | pcie0 host bridge + WiFi endpoint 14c3:7925 bound to mt7925e |
| XSPHY | Dev-Ready | Working | USB2/3 PHYs active; USB host/camera/hub/BT/mass storage enumerated |
| Pinctrl | Dev-Ready | Working | pinmux active; panel/keyboard/UFS/WiFi/input functional |
| SPMI Bus | Dev-Ready | Working | SPMI arbiter + MT6363/MT6373/MT6685/MT6316 PMICs, regulators/RTC |
| Power Domains | Dev-Ready | Working | genpd domains for display/mm/gpu/ufs/audio/camera |
| GP PWM | Dev-Ready | Working | both GP PWM controllers registered |
| Regulator | Dev-Ready | Working | ~80 regulators; rails enabled/disabled as expected |
| RTC | Dev-Ready | Working | rtc-mt6685 rtc0; RTC alarm wake validated |
| Thermal | Dev-Ready | Working | 25 thermal zones/trips/cooling devices; LVTS sensors active |
| UART | Dev-Ready | Working | ttyS0/ttyS1 probe; serial console active |
| USB Host | Dev-Ready | Working | xhci-mtk buses 1/2/3; hub/camera/BT/rootfs USB enumerated |
| USB Gadget (MTU3) | 7.3 | Hardware-blocked/N/A | External ports behind PS5511 hub on ssusb0; ssusb1 internal camera; no direct DRD port |
| Watchdog | Dev-Ready | Working | watchdog0 mtk-wdt + watchdog1 softdog; /dev/watchdog* present |
| SDcard | Dev-Ready | N/A (hardware) | No microSD slot; `&mmc1` disabled |
| UFS | Dev-Ready | Working | ufshci 16810000; internal 256G UFS enumerated |
| Wifi | Dev-Ready | Working | mt7925e firmware loaded; wlp1s0; DHCP/SSH working |

## Notes

- The upstream Collabora table is preserved in `collabora_status.md`; this file
  is the Navi-specific audit. Collabora's status table has no suspend/resume
  row; do not claim suspend is Collabora-validated.
- Right USB-C1 native DisplayPort is intentionally disabled; left USB-C0 via
  DSI0 -> ANX7625 is the supported path. ANX7625 `analogix,audio-enable` and
  `I2SOUT3_BE` link are in the Navi audio DT; dock DP audio validated
  2026-12-28/29 and baked into live-validated `91607fc7...`.
- External monitor unplug hardware-cursor corruption is fixed by commit #29
  (EXDMA layer runtime PM) and validated on `e33431b0...`; baked into current
  `91607fc7...`. Pinctrl I2S3 off-state bias bug fixed by #30 in current image
  (validated live on 2026-12-29). See `DISPLAY_BRINGUP.md` and logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`,
  `arch-navi/logs/autonomous-20261229/` (3/3 RTC s2idle cycles, 4 clamshell
  cycles with cosmetic crtc0 vblank warning only and 0 SMMU faults). Internal
  Internal UFS install via live USB installer is validated (2027-01-02);
  internal update/rollback workflow remains pending (`UFS_MIGRATION_PLAN.md`,
  `UPDATE_ROLLBACK_PLAN.md`).
