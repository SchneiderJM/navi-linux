# Navi daily-driver readiness matrix

Scope: practical feature checklist for using Navi (Lenovo Chromebook 14 Plus,
MT8196) as a normal Linux laptop. Status reflects the current **audio_bringup**
kernel (31 commits; base `navi-wip80`, #29 EXDMA runtime PM, #30 Rauru I2S3
off-state DT bias fix, #31 lazy CMDQ slot allocation for active CRTCs,
config-only
2026-12-28 `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y`, 102 built-ins) /
**Debian wip95** full-flash-validated fallback (2026-12-26; reference frozen),
plus **Arch Linux ARM + KDE Plasma** image `424c0400...` built 2026-12-31
21:09 UTC (kernel build #60 Image / 31 commits; preflight passed; adds
**SDDM 0.21** login with password/fingerprint PAM + `pam_permit.so` fix,
`sddm`/`busybox` on top of fingerprint stack `fprintd` + local
`libfprint-crfpmoc` MOC driver, battery KCM/CLI, validated DP/ANX7625 audio +
DTB #30 + Vulkan + #31; **live-validated 2026-12-31** — SDDM password login,
SDDM fingerprint login, KDE enrollment, KScreenLocker unlock).
Previous `e480f9e3...` was live-validated 2026-12-31 (KDE enrollment,
fprintd `verify-match`, KScreenLocker unlock; archived metadata
`work/archive/navi-arch-e480f9e3/`).
Previous live-validated `0d9f019d...` (battery KCM live-validated 2026-12-31,
archived `work/archive/navi-arch-0d9f019d/`) and `91607fc7...` (archived
`work/archive/navi-arch-91607fc7/`, 2026-12-29) passed display/audio/Vulkan/RTC/
clamshell checks. Fingerprint CLI prototype on `0d9f019d...` 2026-12-31:
ELAN FPMCU enroll + same-finger `MATCH`; low-coverage no-match. Live KDE
quirk: immediate tap after locking can log `Worker not ready yet, cannot
authenticate` until kscreenlocker worker starts; wait/retry (details
`FINGERPRINT.md`).
Previous image `83ef5209...` (kernel
#58/30 commits) booted cleanly 2026-12-29 (0 failed units, Vulkan `vulkaninfo`
sees Mali-G925/panvk, #30 boot pinctrl warning absent) and exposed external-only
hardware-cursor bottom-band/right-stretch artifact fixed by #31 (runtime
validation validated live 2026-12-29); archived under `work/archive/navi-arch-83ef5209/`.
Earlier `e33431b0...` (kernel build #58/#29) was validated live: display
hardware-cursor plug/unplug clean; DP audio audible on monitor 3.5 mm jack,
physical unplug/replug re-enumerated sink, RTC s2idle `success=2 fail=0`
post-resume playback rc=0; archived under `work/archive/navi-arch-e33431b0/`;
intermediate `20d71ad5...` (DP audio
overlay before DTB #30) archived under `work/archive/navi-arch-20d71ad5/`;
`95227762...` (DP audio + DTB #30 before Vulkan bake) archived under
`work/archive/navi-arch-95227762/`. Earlier image `9ca0e2fa...` (kernel build
#57) carried audio/BT/Vulkan validation (built-in RFCOMM/UINPUT, wired headset
mic clean, Bluetooth HFP/HSP + A2DP reconnect/s2idle, Vulkan live test);
archived under `work/archive/navi-arch-9ca0e2fa/`; `cd3816a6...` archived under
`work/archive/navi-arch-cd3816a6/`. Volume-safety policy accepted as-is
2026-12-28 (no clamp service; raw ALSA/over-100% residual documented). Current
image includes baked Vulkan packages (`panfrost_icd.json`) and has no
persisted Bluetooth pairing. Runtime checks on `91607fc7...` 2026-12-29:
#30 boot pinctrl warning absent and post-playback clean; Vulkan enumerate +
`vkcube --c 180` rc=0; 3/3 RTC s2idle cycles; clamshell 4 cycles with only
cosmetic crtc0 vblank timeout and 0 SMMU faults. Remaining optional: longer
soak and final audio sign-off. Historical details are in
`NAVI_BRINGUP.md`, `SUSPEND_RESEARCH.md`, `DISPLAY_BRINGUP.md`,
`REMAINING_WORK.md`, and `work/archive/`. A colour-coded HTML preview is
generated as `daily_driver_readiness.html`; whenever this Markdown changes,
regenerate it with `arch-navi/tools/render-daily-driver-readiness.py`.

**Status legend**

- **Working** — validated on current/close baseline.
- **Partial** — works with a known caveat, limited validation, or only low-level/CLI testing.
- **Untested** — plausible/implemented at some layer but not validated.
- **Not implemented** — missing driver, userspace, or integration.
- **Deferred / Disabled** — intentionally disabled for now.
- **N/A** — hardware absent or hardware-blocked.

## Boot, storage, and system

| Feature | Status | Notes |
|---|---|---|
| Boot to Linux (USB rootfs) | Working | Depthcharge 30 s developer warning (`Ctrl+U` skips); Debian wip95 freshly cold-flashed and validated 2026-12-26; Arch+KDE image hardware-booted/validated 2026-12-27 and `e33431b0...` validated 2026-12-28/29 (Plasma Wayland, hardware cursor, external monitor hotplug, s2idle); previous `83ef5209...` booted cleanly 2026-12-29 (0 failed units); live-validated `91607fc7...` bakes DP audio overlay + #31, booted and validated live 2026-12-29 with RTC/clamshell/HDMI/Vulkan checks (logs `arch-navi/logs/autonomous-20261229/`). |
| Full from-scratch image flash validation | Working | **wip95** fresh cold flash validated 2026-12-26: 0 failed units, first boot VPD `chromeos-vpd` + cache, second boot `source=cache`, battery service 78/82 holding ~80%/0 uA, greetd+tuigreet login → Sway+foot+Xwayland (user confirmed, locale fixed), media tools/VCP rootfs present without apt, camera/media/FP/EC, s2idle `success=1 fail=0` (`work/logs-wip95-fullflash-validation/notes.md`). **wip93** previous fresh cold flash validated 2026-12-26: first boot VPD `source=chromeos-vpd` + cache, second boot `source=cache`, 28.1G rootfs auto-grow, 0 failed units, WiFi/BT/eDP clean, camera MJPG/YUYV, JPEG/H.264/H.265 media, raw FP MCU, EC ALS, s2idle `success=1 fail=0` (`work/logs-wip93-fresh-validation/`). Audio playback/login gate not re-run (deferred). Prior wip88 full-flash validated VPD service + speaker/DMIC audio (`work/logs-wip88-fullflash-test/`). |
| Internal UFS detection | Working | 256G UFS enumerated (`ufshci 16810000`). |
| Rootfs on internal UFS / UFS boot | Not implemented | Rootfs still on USB btrfs; UFS migration is a major remaining milestone. |
| Rootfs capacity | Working | Compact 3.9G image auto-grows post-flash; live USB rootfs is 29G with ~27G free (512MB swapfile removed). Internal UFS rootfs still not done. |
| Rootfs provisioning reproducibility | Working | Debian: `work/rootfs-provision/` + wip95 base snapshot (`work/navi-debian-provisioned-base.img` sha256 `e75ac1ab...`, rootfs sha `c6534c9d...`; excludes per-unit audio cache/user WirePlumber state/caches; includes Mesa/Sway/auto-grow + TAS firmware + `navi-audio-init.service` + PipeWire/WirePlumber + UCM2 + Sway `wpctl` keys + VCP firmware + media test tools + battery charge-limit service 78/82); wip94 intermediate base superseded by the wip95 base; wip95 image built/validated. Arch: canonical `arch-navi/overlay/`, `build-arch-image.sh`, `bootstrap-arch-rootfs.sh`, manifest/preflight; live SSH edits not in image unless applied via overlay/rebuild. |
| Recovery path | Working | ChromeOS recovery USB / external USB boot; do not modify firmware/SPI/GBB. |
| Reboot / poweroff | Working | Self-poweroff delay fixed via PMIC always-on rails; earlier ~43 s self-poweroff issue resolved. |
| Standalone boot flow (no ChromeOS/dev warning) | Not implemented | Still relies on ChromeOS/depthcharge developer mode and external recovery; boot flow redesign pending. |
| Updates / rollback / reinstall flow | Partial | Kernel metadata parameterized (`kernel-baseline`/`kernel-release`, `refresh-kernel-metadata.sh`); `update-usb-kernel.sh` supports backed-up KernelA/B + bootpart update/rollback, verified on an image copy only (not live USB hardware). Full-image rebuild works; pacman userspace update workflow and internal UFS A/B boot remain to be implemented. See `UPDATE_ROLLBACK_PLAN.md`. |
| Internal UFS rootfs / boot migration | Not implemented (planning only) | Read-only inventory collected (`arch-navi/logs/autonomous-20261229/ufs-planning-readonly.txt`); staged plan in `UFS_MIGRATION_PLAN.md`; no writes to `/dev/sda*`; keep recovery USB and never touch firmware/SPI/GBB/VPD. |
| Disk encryption / secure boot / attestation | Not implemented | No daily-driver disk encryption/lockdown story established; ChromeOS dev-mode setup remains. |
| Date/time / RTC | Working | `rtc0` present; RTC alarm wake validated (wip84 full-flash 2/2 cycles, `fail=0`); cold boots still initially read RTC 2086 until NTP corrects it, then RTC/alarm are correct. |

## Desktop and userspace

| Feature | Status | Notes |
|---|---|---|
| Console login / SSH / passwordless sudo | Working | Debian multi-user target; user `linux`, SSH key, sudoers drop-in. |
| Desktop environment / Wayland compositor | Partial | Sway 1.10.1 on eDP-1 (1920x1200) with foot, Xwayland, greetd/tuigreet login, keyboard/mouse/touchpad validated live; Sway/seatd/foot/grim/wayland-utils baked into wip84 base/provisioning. Arch image runs full KDE Plasma 6.8.4 + KDE Gear + plasmalogin Wayland session on eDP-1 1920x1200 scale 1.3 (hardware-validated 2026-12-27); Xwayland verified (`xdpyinfo` X.Org 26.1). External hardware-cursor bottom-band/right-stretch artifact fixed by #31 (external CRTC-4 CMDQ fallback); live-validated `91607fc7...` booted and validated live 2026-12-29. |
| Mesa / Panthor userspace (EGL/GLES/Vulkan) | Working | Arch image: Mesa 26.3.3 + panthor EGL/GLES; Vulkan live-tested on `9ca0e2fa...` with `vulkan-panfrost` 26.3.3: `vulkaninfo --summary` sees Mali-G925-Immortalis MC11 / panvk / API 1.4.363, `vkcube --c 180` on Wayland rc=0 with no panthor errors; panvk warns non-conformant (expected). `vulkan-panfrost` 1:26.3.3-1 + `vulkan-mesa-implicit-layers` 1:26.3.3-1 baked into live-validated `91607fc7...` (`panfrost_icd.json`); `vulkaninfo --summary` on `83ef5209...` sees Mali-G925-Immortalis MC11 / panvk / API 1.4.363, `vkcube --c 180` rc=0 on Wayland validated 2026-12-29. Debian base reference: Mesa 26.1.6 renders on Mali-G725 (Panfrost), glmark2 ~6k FPS, panvk non-conformant; validation failures scene-specific. |
| Browser GPU acceleration | Untested | Depends on desktop/compositor + Mesa userspace; not tested. |
| Hardware video / JPEG acceleration | Partial | Navi DT enables MT8196 JPEG encoder/decoder + VCP video codec nodes; VCP firmware `mediatek/mt8196/vcp.img` in initrd/provisioning. Live wip91/93: JPEG HW enc/dec (matches SW decode mean diff 0.091), H.264 HW enc (SW `avdec_h264` decodes) + dec, H.265 HW dec (SW x265 stream to raw) validated; VCP idle feature release fixes s2idle (`success=2 fail=0`, post-resume codecs pass); cached capability query stops repeated 1 s timeouts. **Open:** HEVC HW encode fails (`invalid firmware buffer counts: cores=0 dpb=0`; earlier attempt triggered VCP watchdog — do not use); VCP suspend timeout fixed by kernel #28 (included and warning-free in current image #59); GStreamer MM21/NV12_16L32S conversion caveat; Debian wip93/wip95 full-flash validated. Logs `work/logs-wip90-media/`. |
| Desktop login manager / user session | Working | Debian wip95: greetd 0.10.3+tuigreet 0.9.1 on tty1 → Sway+foot+Xwayland validated live (locale fixed; first login ~50 s USB-btrfs fsync stall pending UFS migration). Arch: **SDDM 0.21** (Breeze theme) + Plasma Wayland/KWin + Xwayland; live-validated 2026-12-31 — password login works (KWallet gets token), fingerprint login works (empty password + Enter → `pam_fprintd` prompt → scan; greeter appears busy while waiting); `/etc/pam.d/sddm` needs trailing `required pam_permit.so` for the password-success jump; `plasmalogin` disabled. Logs `arch-navi/logs/arch-first-boot-validation/`, `work/logs-wip95-fullflash-validation/`. |
| Desktop settings / onboarding / installer | Not implemented | No desktop control panels, installer, or user onboarding. |
| Brightness / media-key desktop integration | Partial | Kernel backlight works; Debian Sway used `navi-input-actions`/wpctl keys; Arch KDE Plasma handles hotkeys natively — physical volume/mute/mic-mute keys validated 2026-12-28 via PipeWire monitor; brightness key and play/pause/next keys not explicitly validated. |
| Screen lock / idle policy | Working | systemd logind lid/suspend config installed (incl. Arch overlay); KDE Plasma lockscreen engaged and required password after resume (`LockedHint=yes`; confirmed 2026-12-27/28). |
| Multi-monitor / scaling / rotation UX | Partial | External monitor plug/unplug with hardware cursor validated on `e33431b0...` (#29 EXDMA runtime PM; clean internal eDP, no SMMU faults); external hardware-cursor cursor-plane artifact fixed by #31 (validated live 2026-12-29 on `91607fc7...`). Scaling/rotation, multi-monitor layout changes, and external DP post-s2idle replug remain untested. |

## Display and video

| Feature | Status | Notes |
|---|---|---|
| Internal eDP panel | Working | `samsung,atna33xc20`; console/SSH and suspend resume work. |
| Backlight control | Working | Panel backlight via eDP AUX; kernel/helper control works; desktop integration pending. |
| External left USB-C0 DP via DSI0 -> ANX7625 | Working | RGB/white test bars validated; Arch+KDE desktop use, monitor plug/unplug, DP audio audible via monitor 3.5 mm jack, physical unplug/replug re-enumeration, and RTC s2idle post-resume playback validated 2026-12-28/29 on `e33431b0...`; live-validated `91607fc7...` bakes DP audio overlay + #31. |
| External DP resume/replug with dock | Working | Physical monitor unplug/replug re-enumerated sink/jack and playback; RTC s2idle with monitor connected preserved DP/jack and post-resume audio playback. Combined dock xHCI/Ethernet/PD post-resume/replug still optional follow-up. |
| Right USB-C1 native DisplayPort | Deferred / Disabled | Intentionally disabled; left USB-C0 via ANX7625 is the supported external path. |
| Onboard HDMI | N/A | No onboard HDMI; dock HDMI/DP uses USB-C DP-altmode. |
| GPU kernel driver (panthor) | Working | Mali-G925-Immortalis bound, arch13.8 firmware, devfreq active. |
| GPU userspace acceleration | Partial | Headless EGL/GLES + glmark2 full benchmark + custom GLES/FBO/texture/readback test pass; `glmark2 --validate` failures remain scene-specific; no panthor faults. See `work/logs-wip82-headless-gpu/`. |
| Display suspend/resume | Working | Internal eDP and external DP resume cleanly (3/3 RTC s2idle cycles on `91607fc7...` 2026-12-29); clamshell/lid-close internal disable logs known cosmetic `vblank wait timed out on crtc 0` (functional, 0 SMMU faults). |

## Input

| Feature | Status | Notes |
|---|---|---|
| Internal keyboard | Working | Keyboard input works; desktop layout/function-key behavior not configured yet. |
| Keyboard backlight | Working | Kernel/helper control works (`navi-input-actions`). |
| Elan trackpad (i2c0 `0x15`) | Working | Works awake; 150 ms power-up delay workaround; no touchpad wake. |
| Touchpad gestures / desktop tuning | Untested | No desktop/libinput tuning validated. |
| Touchpad physical wake | Deferred / Disabled | Removed `wakeup-source` in wip80 because lid-closed touch reports aborted suspend. |
| Goodix touchscreen (i2c2 `0x14`) | Working | Works; powers down in suspend via i2c-hid; no wakeup-source. |
| Lid switch | Working | Lid close suspends, lid open wakes via EC; wip80 validated. |
| USB HID keyboard/mouse | Untested | USB host works, but external HID/wake behavior not explicitly validated. |
| Brightness/media keys | Partial | Brightness helper exists; Sway config binds XF86AudioRaise/Lower/Mute/MicMute to `wpctl` (validated config + CLI semantics, cap 100%); physical volume/mute/mic-mute keys validated 2026-12-28 via PipeWire monitor; brightness key and play/pause/next keys not explicitly tested. |

## Audio

| Feature | Status | Notes |
|---|---|---|
| Speakers | Working | Quad TAS2563 on i2c3 works; TAS2563 firmware from ChromeOS ROOT-A + **factory per-unit calibration from ChromeOS VPD** (`/sys/firmware/vpd/ro/dsm_calib_*`) via `navi-audio-init.service`; DSP program/config/profile 0 selected; `navi-audio-status` reports `per-unit-vpd` (cache/`chromeos-vpd`) or `safe-defaults` fallback. ChromeOS audio config extracted read-only; **approved UCM ceilings Speaker Digital Volume 231 (-6 dB), DAC1 127 (0 dB), CBJ 28, STO1 24**; stock PipeWire cubic curve, no helper service; software default 0.40. 2026-12-28 validation on reflashed `cd3816a6`: autonomous quiet playback + DMIC capture (`pw-play`/`aplay`/`paplay`/`mpv`/`ffplay`/GStreamer, 44.1/48 kHz/stereo/4ch), VPD safe-defaults regressions, s2idle audio, sustained ~4.5 min loop, browser playback user-confirmed. **Speaker protection stress PASS** (~84 s full-scale at max ceiling: warm-up ramp + 100 Hz 16 s + 1 kHz 26 s + pink 26 s; max SoC ≤39 °C; no TAS/I2C/ASoC/kernel errors; post-stress 660 Hz capture clean; caveats: no direct TAS die-temp/fault telemetry, battery current not logged, DSP default calibration because optional `tas2563_cal_*.bin` absent, short run not long thermal soak). Logs `arch-navi/logs/audio-validation-20261228/`, `arch-navi/logs/audio-stress-20261228/`, `work/logs-wip87-audio/`, `.../chromeos-parity/`. |
| Headphone jack | Working | RT5682S on i2c3 with supplies/AIF1; jack detection/profile switching works (`HiFi (Headphones, Headset, Mic)` ↔ speaker). UCM Headphones path `hw:0,4` with ChromeOS max `DAC1=127` (0 dB; no DSP protection on headphone path; user approved after testing); software volume 0.40/default. 2026-12-28 physical validation: quiet beeps, s2idle with headset plugged, unplug restore to speaker, browser playback user-confirmed; 25% stock curve accepted. Headset-mic re-test with CBJ 28/STO1 24 on `9ca0e2fa...`: normal speech clean (0 clipped), first loud/close sample brief 0.007% peaks; retained gains. |
| Internal microphone | Working | On-board DMIC via `hw:0,5`; captured 660 Hz beep and post-s2idle capture validated. wip89 UCM Mic path + PipeWire default source validated: `parec` captured clear 660 Hz and 4 kHz beeps from `pw-play` through PipeWire (both DMIC channels), including after s2idle. |
| Headset microphone | Working | RT5682S headset mic via `hw:0,6` (RECMIX1L/R CBJ, ADC1 mux/mix, STO1 ADC, UL1/I2SIN6); speech capture incl. post-s2idle; `Headset Mic Switch` detection works. ChromeOS UCM gains adopted: `CBJ Boost Volume 28` (+30 dB), `STO1 ADC 24,24`; re-tested 2026-12-28 on new image: normal speech clean (peak 3551, 0 clipped, 10.24 s active); first loud/close sample had brief 0.007% peaks; kept parity gains. |
| Bluetooth audio | Working | Soundcore Life A3i re-paired on new image. **A2DP AAC PASS:** playback (`pw-play` rc=0), disconnect/reconnect restored A2DP + HFP profiles, RTC s2idle preserved BT/card/PIDs and post-resume playback; browser playback user-confirmed. **HFP/HSP PASS on new image:** `CONFIG_BT_RFCOMM=y` + `CONFIG_INPUT_UINPUT=y` built-in, no RFCOMM error; mSBC + CVSD profiles; switch works (16 kHz mono sink / 48 kHz float source); cue playback rc=0; HFP mic capture non-silent/no clipping (peak 0.082 pre-suspend, 0.303 post-resume); switch back A2DP rc=0; post-s2idle (`success=1 fail=0`) card reconnects and manual HFP switch/capture works. Caveats: card defaults to A2DP after suspend; bluetoothd logs benign gateway disconnect/reconnect-in-progress; one non-fatal SCO unknown-handle line; HFP mic level low-moderate. Also verified earlier with temporary `rfcomm.ko` on old image. Logs `arch-navi/logs/audio-stress-20261228/`. |
| External DP audio (ANX7625) | Working | Validated live 2026-12-28/29 on `e33431b0...` with dock+monitor (Samsung Odyssey G5; monitor 3.5 mm audio jack — no built-in speakers): UCM HDMI section + verb-level DL2→I2SOUT3 route; WirePlumber rule `audio.format=S24_32LE` (ANX7625 rejects 32-bit width; 24-bit path accepted); `HDMI Jack` on, HDMI sink present, quiet cue `pw-play` rc=0 (`hdmi_codec_hw_params width 24`, no ASoC errors), **audible confirmed on monitor 3.5 mm jack**; physical unplug/replug re-enumerated sink and cue played; RTC s2idle `success=2 fail=0` with post-resume cue rc=0. Overlay baked into live-validated `91607fc7...`; pinctrl I2S3 off-state bug fixed by DT #30 (#30 boot warning absent on `83ef5209...`; post-playback check passed 2026-12-29 (no pinctrl/ASoC warning)). Logs `arch-navi/logs/audio-validation-20261228/dp-audio-*`. |
| Audio mixer / volume controls / PipeWire | Working | Arch image: PipeWire 1.6.12 + WirePlumber 0.5.21 + pipewire-alsa/pipewire-pulse; Debian wip95 older 1.4.2/0.5.8 reference. UCM2 exposes Speaker/Headphones/Mic/Headset; ChromeOS-parity fixed ceilings (Speaker 231 / -6 dB, DAC1 127 / 0 dB, CBJ 28, STO1 24); software default 0.40; stock PipeWire cubic curve with **no extra service** (user tested 25% acceptable; speaker/headphone loudness confirmed by browser); `wpctl`/`pactl` volume/mute and s2idle state preservation verified. Findings: clients can request >100%; raw ALSA bypass exists; `navi-audio-init` mid-session rerun leaves UCM disabled until WirePlumber restart (boot order OK); volume-safety policy accepted as-is 2026-12-28: no clamp service, raw ALSA/>100% residual documented; DP audio validated; final production audio sign-off/optional soak pending. |
| Volume/media keys | Partial | Physical media keys verified 2026-12-28 via PipeWire monitor: volume up 0.40→0.45, down→0.40, sink mute/unmute, mic mute/unmute; never >1.00; hardware ceilings unchanged. Sway `wpctl` bindings also configured/capped. On `9ca0e2fa...` `/dev/uinput` exists and AVRCP created an input event device with no bluetoothd uinput error; live-validated `91607fc7...` carries same config; actual earbud-button media-key behavior/play-pause-next still optional to verify. |

## Networking and connectivity

| Feature | Status | Notes |
|---|---|---|
| WiFi (MT7925) | Working | `mt7925e` firmware loaded; `wlp1s0`; DHCP/SSH works. |
| WiFi long-run stability / regulatory | Partial | 20/20 pings, no mt7925 errors, suspend cycles reconnect; cfg80211 regdomain `00` (world/unset); multi-hour soak not done. |
| Bluetooth controller | Working | MT7925 BT firmware; `hci0` up errors=0; firmware synced (wip81+); clean across suspend cycles and wip84/wip88 full-flash tests; previous image `9ca0e2fa...` validated 2026-12-28 with `CONFIG_BT_RFCOMM=y` + `CONFIG_INPUT_UINPUT=y` built-in, `/dev/uinput`, RFCOMM ver 1.11, A2DP/HFP/HSP + s2idle; live-validated `91607fc7...` carries same config (pairing reset on reflash). One non-fatal `SCO packet for unknown connection handle 3584` during HFP close; benign. |
| Onboard Ethernet | N/A | No onboard Ethernet. |
| Dock Ethernet | Working | RTL8153 `0bda:8153`, 1000 Mb/s + DHCP validated on wip39; combined dock post-suspend/replug retest still optional. |
| USB host | Working | xHCI buses 1/2/3; hub, camera, BT, USB storage enumerated. |
| USB Gadget (MTU3) | N/A (hardware-blocked) | External ports behind onboard Parade PS5511 hub on `ssusb0`; `ssusb1` is internal camera; no direct DRD port. |
| USB-C PD / charging / dock | Partial | Dock PD ~20 V / ~4.24 A validated on wip39; resume/replug behavior still needs retest. |
| Battery reporting | Working | Energy/charge reporting used in soaks; values consistent. `sbs-17-000b` battery and USB-PD charger supplies present on fresh wip93. |
| Battery charge limit (~80%) | Working (userspace) | EC `EC_CMD_CHARGE_CONTROL` v2+v3, features CHARGER/BATTERY/SMART_BATTERY set; ChromeOS sustainer persisted through flash/reboots as `lower=80 upper=80`. **Userspace boot service implemented/tested** (`/usr/local/lib/navi-battery/ec_charge.py`, `/etc/navi/battery-charge-limit.conf`, `navi-battery-charge-limit.service`; provisioning re-run live, reboot auto-start verified, active/exited, 0 failed units). **Default config `LOWER=78` / `UPPER=82`** (~80% center with hysteresis; service applied and resumed charging at 78% in test); at upper threshold EC holds `mode=IDLE`, battery `Not charging` 0 uA on AC (tested 80/80 at displayed 78% due gauge 3% margin). Persists off/reboot; `disable` restores normal charging. Raw tests: 58/58 -> Discharging on AC, restore 80/80 -> Charging; `IDLE` mode -> battery 0 uA on AC (run-on-AC charge bypass). No standard `charge_control_end_threshold` sysfs (mainline driver ACPI-only); now included in refreshed base/wip95 and full-flash validated (fresh wip95 holds 78/82 at 80% / 0 uA on AC). Docs `BATTERY_CHARGE_LIMIT.md`; user-changeable control built into previous live-validated image `0d9f019d...` (2026-12-30): KDE System Settings KCM `kcm_navi_battery` + `ec_charge.py configure`/`status --json` + unit tests + `/dev/cros_ec` udev `power`-group read rule; Apply uses `pkexec` (no passwordless sudo); offline KCM build/offscreen smoke + helper tests pass; **live-validated 2026-12-31**; logs `work/logs-wip93-fresh-validation/`. |
| microSD card | N/A | No microSD slot; `&mmc1` not enabled. |
| USB hotplug / dock after suspend | Untested | Needs hardware retest with dock. |

## Power, suspend, and thermal

| Feature | Status | Notes |
|---|---|---|
| s2idle suspend | Working | Production `systemctl suspend`; only `s2idle` supported. |
| Deep / S3 / hibernate | N/A | Firmware exposes s2idle only. |
| Lid-close suspend / lid-open wake | Working | wip80: `success=1`, `fail=0`, no double suspend. |
| Wake sources | Working | EC lid-open, keyboard, RTC alarm, PMIC keys; touchpad wake intentionally disabled. |
| Suspend soak / repeated cycles | Partial | 30-min production soak clean (0.72 Wh / ~1.43 W); 3/3 RTC s2idle cycles on `91607fc7...` 2026-12-29 (`success=3 fail=0`, 0 failed units); multi-hour/overnight/multi-day not done. |
| Idle power / battery life | Partial | ~1.43 W average in 30-min soak; ChromeOS likely <1 W. Real workload battery life unmeasured. |
| Suspend prep latency | Partial | NetworkManager 5 s inhibitor + ~6 s USB-btrfs sync before display-off; UFS migration is the real fix. |
| Thermal sensors / thermal zones | Working | 25 thermal zones/trips/cooling devices; LVTS active. |
| CPUFreq / DVFS | Working | CPU/GPU/UFS devfreq and regulators active. |
| Sustained load / thermal throttling | Partial | 30s 8-core stress: ~82.6°C peak, expected cpufreq throttling, no errors; longer sustained load not tested. |
| Power optimization cleanup | Deferred | Replace MFG `GENPD_FLAG_ALWAYS_ON` workaround with proper non-noirq GPUEB suspend/resume; then remeasure. |

## Other hardware

| Feature | Status | Notes |
|---|---|---|
| Internal camera | Working | USB UVC Luxvisions/SunplusIT `30c9:00fa` (`uvcvideo` built-in): capture + metadata nodes; **node numbers vary by probe order** (wip95 had `/dev/video5` capture + `/dev/video6` metadata; cleanup Arch boot had `/dev/video4` capture + `/dev/video5` metadata, mdp3 `/dev/video6`) — use `v4l2-ctl --list-devices`; MJPG up to 2592x1944@30, YUYV up to 640x480; cleanup boot 46,789 B valid 1280×720 JPEG verified. Fresh wip93 flash validated: 1280x720 MJPG 114,115 B valid JPEG (`work/logs-wip93-fresh-validation/camera-1280x720.jpg`), 640x480 YUYV 614,400 B, post-s2idle 110,609 B, second-boot 117,851 B; privacy cover must be open. Desktop-app capture not yet tested. |
| Fingerprint reader | Working (KDE enrollment, KScreenLocker unlock, SDDM password/fingerprint login live-validated) | SKU5 DT enables `spi5`/`cros_ec_fp` (commit `2536fc4603c5`); `/dev/cros_fp` ELAN/Nuvoton `buccaneer_v2.0.30480` FPMCU, `FP_INFO` v3 (80x80 14bpp, template v4, max 3 slots). Stack baked into current `424c0400...`: stock `fprintd` 1.94.5 + local `libfprint-crfpmoc` 1.94.100 (crfpmoc MOC driver from lugnut42/libfprint `e0cebe40`) + KDE `kcm_users` enrollment UI + kscreenlocker `kde-fingerprint` + **SDDM 0.21** `/etc/pam.d/sddm` (password first for KWallet; empty-password Enter triggers `pam_fprintd`; trailing required `pam_permit.so`; fallback preserved). Live-validated on device 2026-12-31 (current rebuild bakes in the live PAM fix): KDE System Settings enrolled `right-middle-finger`, `fprintd-verify` returned `verify-match`, KScreenLocker unlocked the session, SDDM password login and SDDM fingerprint login succeeded; per-machine key `/var/lib/fprint/.crfpmoc/key` (root-only, not TPM-sealed; max 3 templates). Known quirks: enrollment retries (low coverage/IMMOBILE) are silent in KCM and can look unresponsive — press flat/firm, lift, pause, retry; immediate tap after lock can log `Worker not ready yet, cannot authenticate` until kscreenlocker worker starts; enrollment dialog QML warning; KWallet cannot unlock by fingerprint alone; SDDM looks busy while scanning; sudo/polkit fingerprint auth not enabled by default; wrong-finger UI test optional. Docs `FINGERPRINT.md`. |
| EC sensors | Partial | EC motion inventory: only sensor 0 `MOTIONSENSE_TYPE_LIGHT` (clear ALS) and sensor 1 `MOTIONSENSE_TYPE_LIGHT_RGB`; no accel/gyro/prox. **Clear ALS works with no kernel patch** via mainline `cros-ec-light` IIO illuminance (78–86 lux sampled, raw clear=78). RGB raw values (63/78/41) readable via `/dev/cros_ec` (`CROS_EC_CHARDEV=y` build config); mainline logs `unknown type 8` and lacks RGB IIO support — **left unexposed as IIO for now** (future vendor `cros_ec_light_prox`/sensorhub backport optional). Logs `ec-sensor-probe.txt`, `ec-light-probe.txt`. |
| Dock external monitor | Working | Left USB-C0 DP via DSI0 -> ANX7625 works with desktop UI, monitor plug/unplug, hardware cursor, DP audio via monitor 3.5 mm jack, physical unplug/replug re-enumeration, RTC s2idle 3/3 cycles (`success=3 fail=0`) on `91607fc7...`; clamshell 4 cycles keep external DP active (known cosmetic crtc0 vblank timeout on internal disable, 0 SMMU faults). Combined dock xHCI/Ethernet/PD replug cycling remains optional. |
| Dock xHCI stability | Untested | Earlier enumeration worked; combined dock xHCI/Ethernet/PD post-suspend/replug stability still optional. |

## Reliability, maintenance, and known debt

| Feature | Status | Notes |
|---|---|---|
| Long-term stability / heavy workloads | Untested | Only bring-up and suspend soak validation so far. |
| Repeated suspend/wake reliability | Partial | 30-min soak + 3/3 RTC cycles + wip84 full-flash 2/2 + wip88/wip89 audio s2idle + wip91 media s2idle + Arch cleanup/SanDisk RTC-wake suspend/resume `success=1 fail=0` (sync 0.549s, post-resume smoke/portal/VCP/audio/camera pass); VCP suspend handshake timeout fixed by #28 (included current #60); 3/3 RTC cycles on `91607fc7...` 2026-12-29 (`success=3 fail=0`); long-term multi-day cycling not yet characterized. |
| Kernel workaround cleanup | Partial | Temporary/deferred items: MFG always-on, OUTPROC FME underflow IRQ, Elan 150 ms delay, touchpad wake disabled. |
| Full-image from-scratch install | Working | **wip95** full-flash validated 2026-12-26 (battery service/media tools/VCP rootfs firmware + desktop login; logs `work/logs-wip95-fullflash-validation/`). **wip93** validated 2026-12-26: cold boot, first-boot VPD cache, second boot `source=cache`, auto-grow, 0 failed units, WiFi/BT, camera, media codecs, FP/EC, s2idle (`work/logs-wip93-fresh-validation/`). Prior wip88 full-flash validated speaker/DMIC audio and s2idle (`work/logs-wip88-fullflash-test/`). |
| Patch history / reproducibility | Working | 31 logical commits on `audio_bringup` (21 `navi-wip80` + 2 audio + 3 media + 1 VCP offset fix + 1 fingerprint DT + 1 EXDMA runtime PM #29 + 1 Rauru I2S3 off-state bias DT #30 + 1 lazy CMDQ slot allocation #31; HEAD `7b069dbfe45c`, diff `1ad055d6...`); standalone git copy `arch-navi/kernel/linux-mtk-wip`; patch series in `work/` and `arch-navi/`; `UPSTREAM_STATUS.md`; `check-kernel.sh` validates tree/config/patch sync; `check-navi-config.sh` asserts 102 Navi built-ins; Debian wip95 validated; Arch build reproducible via `build-arch-image.sh`/`bootstrap-arch-rootfs.sh` with manifest/preflight (previous live-validated image `0d9f019d...` built 2026-12-30; previous live-validated image `91607fc7...`, kernel build #60). Config-only enablements (no git commit): UVC, `CROS_EC_CHARDEV`, and 2026-12-28 `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y`. |
| Documentation accuracy | Working | Docs updated 2026-12-30 for image `0d9f019d...` (battery KCM/CLI + pkexec/udev) and 2026-12-29 for `91607fc7...` (autonomous validation logs, metadata scripts, `update-usb-kernel.sh`, UFS/update plans); snapshots `work/archive/docs-pre-battery-kcm-20261229/` and `work/archive/docs-pre-audit-20261229/`; earlier snapshots `work/archive/docs-pre-cmdq-lazy-20261229/`, `docs-pre-vulkan-20261229/`, `docs-pre-dt-bias-20261229/`, `docs-pre-dp-audio-bake-20261229/`, `docs-pre-display-runtimepm-20261228/`, `docs-volume-policy-20261228/`, `docs-vcp-fix-20261228/`, `docs-arch-audit-20261226/`; `arch-navi/tools/check-docs.sh --sync` checks mirror sync and stale terms. |

## Audio production-release gates (updated 2026-12-29)

Canonical checklist in `REMAINING_WORK.md`. Approved ceilings: Speaker 231
(-6 dB), DAC1 127 (0 dB), CBJ 28 (+30 dB), STO1 24, software default 0.40;
stock PipeWire cubic curve, no extra service (user tested 25% acceptable).
Outputs muted/off at boot; `safe-defaults` fallback preserved.

- [x] Autonomous audio validation on reflashed `cd3816a6...` (boot/VPD/cache/
  safe-defaults regressions/CLI/desktop playback+capture/s2idle/quiet loop).
- [x] ChromeOS audio config extracted read-only and adopted; browser playback
  user-confirmed on internal speakers, wired headphones, and Bluetooth.
- [x] Wired headset physical: jack/profile switch, playback, speech capture,
  s2idle with headset, unplug restore.
- [x] Physical media keys (volume/mute/mic-mute via PipeWire monitor; ≤1.00).
- [x] Speaker protection stress PASS (cautious ~84 s full-scale at max ceiling;
  logs `arch-navi/logs/audio-stress-20261228/`; caveats documented).
- [x] Bluetooth A2DP AAC playback, reconnect, and post-s2idle validation.
- [x] Bluetooth HFP/HSP root cause + temporary RFCOMM proof (mSBC/CVSD
  profiles, capture non-silent, playback rc=0).
- [x] Reflash validation on previous image `9ca0e2fa...` (same audio/BT
  config carried in live-validated `91607fc7...`): built-in RFCOMM/UINPUT, HFP/HSP
  mSBC/CVSD switching + capture/playback, A2DP reconnect, s2idle BT/HFP
  post-resume switch/capture; wired headset mic re-test clean with CBJ 28
  (one loud/close sample had brief 0.007% peaks; normal sample 0 clipped).
- [x] DP/ANX7625 audio validated 2026-12-28/29 (UCM HDMI + WirePlumber
  `S24_32LE`, `HDMI Jack`/sink present, cue rc=0 width 24 no ASoC errors,
  audible on monitor 3.5 mm jack, physical unplug/replug re-enumerated sink,
  RTC s2idle post-resume cue rc=0); overlay baked into live-validated `91607fc7...`;
  pinctrl I2S3 off-state bug fixed by DT #30 in current image; boot pinctrl
  warning absent and post-playback check clean on `91607fc7...` 2026-12-29.
- [x] Volume-safety hardening/release decision (accepted 2026-12-28): leave
  as-is, no extra clamp service; documented residual: >100% PipeWire clients
  unclamped, raw ALSA user-accessible can exceed speaker ceiling (raw 255/+6 dB
  vs 231/-6 dB) and mic/DSP controls; headphone DAC1 raw max = ChromeOS max
  127/0 dB; normal UI/buttons remain at ChromeOS ceilings.
- [ ] Optional longer full-scale/thermal soak and repeated s2idle audio soak;
  final production audio sign-off (3/3 RTC s2idle cycles passed 2026-12-29;
  DP cue rc=0 with no pinctrl/ASoC warnings; audible monitor-jack confirmation
  not available in the autonomous run because the connected monitor has no
  built-in audio).
- [x] Bake `vulkan-panfrost` (+ `vulkan-mesa-implicit-layers`) into current
  live-validated Arch image `91607fc7...` (live test passed on `9ca0e2fa...`; ICD rootfs
  present; Vulkan `vulkaninfo` enumerate + `vkcube --c 180` rc=0 validated live 2026-12-29).

