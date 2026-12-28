# Navi daily-driver readiness matrix

Scope: practical feature checklist for using Navi (Lenovo Chromebook 14 Plus,
MT8196) as a normal Linux laptop. Status reflects the current **audio_bringup**
kernel (28 commits; base `navi-wip80`) / **Debian wip95** full-flash-validated
baseline (2026-12-26: boot/VPD cache/battery 78/82/media tools/VCP rootfs
firmware/greetd+Sway+foot+Xwayland/camera/media/FP/EC/s2idle), plus **Arch
Linux ARM + KDE Plasma** image built/offline-verified 2026-12-27 (hardware
boot pending); wip88 previously validated safe-default/VPD
audio boot service + speaker/DMIC; audio playback/login gate deferred)
unless a note says otherwise; historical details are in
`NAVI_BRINGUP.md`, `SUSPEND_RESEARCH.md`, `DISPLAY_BRINGUP.md`,
`REMAINING_WORK.md`, and `work/archive/`. A colour-coded HTML preview is
generated as `daily_driver_readiness.html`; whenever this Markdown changes,
regenerate it with `work/render-daily-driver-readiness.py`.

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
| Boot to Linux (USB rootfs) | Working | Depthcharge 30 s developer warning (`Ctrl+U` skips); Debian wip95 freshly cold-flashed and validated 2026-12-26; Arch+KDE image hardware-booted/validated 2026-12-27 (Plasma Wayland login, Xwayland, s2idle). |
| Full from-scratch image flash validation | Working | **wip95** fresh cold flash validated 2026-12-26: 0 failed units, first boot VPD `chromeos-vpd` + cache, second boot `source=cache`, battery service 78/82 holding ~80%/0 uA, greetd+tuigreet login → Sway+foot+Xwayland (user confirmed, locale fixed), media tools/VCP rootfs present without apt, camera/media/FP/EC, s2idle `success=1 fail=0` (`work/logs-wip95-fullflash-validation/notes.md`). **wip93** previous fresh cold flash validated 2026-12-26: first boot VPD `source=chromeos-vpd` + cache, second boot `source=cache`, 28.1G rootfs auto-grow, 0 failed units, WiFi/BT/eDP clean, camera MJPG/YUYV, JPEG/H.264/H.265 media, raw FP MCU, EC ALS, s2idle `success=1 fail=0` (`work/logs-wip93-fresh-validation/`). Audio playback/login gate not re-run (deferred). Prior wip88 full-flash validated VPD service + speaker/DMIC audio (`work/logs-wip88-fullflash-test/`). |
| Internal UFS detection | Working | 256G UFS enumerated (`ufshci 16810000`). |
| Rootfs on internal UFS / UFS boot | Not implemented | Rootfs still on USB btrfs; UFS migration is a major remaining milestone. |
| Rootfs capacity | Working | Compact 3.9G image auto-grows post-flash; live USB rootfs is 29G with ~27G free (512MB swapfile removed). Internal UFS rootfs still not done. |
| Rootfs provisioning reproducibility | Working | Debian: `work/rootfs-provision/` + wip95 base snapshot (`work/navi-debian-provisioned-base.img` sha256 `e75ac1ab...`, rootfs sha `c6534c9d...`; excludes per-unit audio cache/user WirePlumber state/caches; includes Mesa/Sway/auto-grow + TAS firmware + `navi-audio-init.service` + PipeWire/WirePlumber + UCM2 + Sway `wpctl` keys + VCP firmware + media test tools + battery charge-limit service 78/82); old base archived `work/archive/navi-debian-provisioned-base-wip94.img`; wip95 image built/validated. Arch: canonical `arch-navi/overlay/`, `build-arch-image.sh`, `bootstrap-arch-rootfs.sh`, manifest/preflight; live SSH edits not in image unless applied via overlay/rebuild. |
| Recovery path | Working | ChromeOS recovery USB / external USB boot; do not modify firmware/SPI/GBB. |
| Reboot / poweroff | Working | Self-poweroff delay fixed via PMIC always-on rails; earlier ~43 s self-poweroff issue resolved. |
| Standalone boot flow (no ChromeOS/dev warning) | Not implemented | Still relies on ChromeOS/depthcharge developer mode and external recovery; boot flow redesign pending. |
| Updates / rollback / reinstall flow | Not implemented | No established OS upgrade/rollback or clean install workflow beyond image flashing. |
| Disk encryption / secure boot / attestation | Not implemented | No daily-driver disk encryption/lockdown story established; ChromeOS dev-mode setup remains. |
| Date/time / RTC | Working | `rtc0` present; RTC alarm wake validated (wip84 full-flash 2/2 cycles, `fail=0`); cold boots still initially read RTC 2086 until NTP corrects it, then RTC/alarm are correct. |

## Desktop and userspace

| Feature | Status | Notes |
|---|---|---|
| Console login / SSH / passwordless sudo | Working | Debian multi-user target; user `linux`, SSH key, sudoers drop-in. |
| Desktop environment / Wayland compositor | Partial | Sway 1.10.1 on eDP-1 (1920x1200) with foot, Xwayland, greetd/tuigreet login, keyboard/mouse/touchpad validated live; Sway/seatd/foot/grim/wayland-utils baked into wip84 base/provisioning. Arch image runs full KDE Plasma 6.8.4 + KDE Gear + plasmalogin Wayland session on eDP-1 1920x1200 scale 1.3 (hardware-validated 2026-12-27); Xwayland verified (`xdpyinfo` X.Org 26.1). |
| Mesa / Panthor userspace (EGL/GLES/Vulkan) | Partial | Mesa 26.1.6 from `trixie-backports` renders on `Mali-G725 MC11 (Panfrost)`, glmark2 ~6k FPS; baked into wip83/wip84 base + provisioning. Trixie's Mesa 25.0.5 falls back to llvmpipe; panvk non-conformant; `glmark2 --validate` failures are scene/validation-specific (custom GLES/FBO/readback exact, full benchmark no faults, kmscube works; Mesa 26.3.3 trial unchanged/reverted). |
| Browser GPU acceleration | Untested | Depends on desktop/compositor + Mesa userspace; not tested. |
| Hardware video / JPEG acceleration | Partial | Navi DT enables MT8196 JPEG encoder/decoder + VCP video codec nodes; VCP firmware `mediatek/mt8196/vcp.img` in initrd/provisioning. Live wip91/93: JPEG HW enc/dec (matches SW decode mean diff 0.091), H.264 HW enc (SW `avdec_h264` decodes) + dec, H.265 HW dec (SW x265 stream to raw) validated; VCP idle feature release fixes s2idle (`success=2 fail=0`, post-resume codecs pass); cached capability query stops repeated 1 s timeouts. **Open:** HEVC HW encode fails (`invalid firmware buffer counts: cores=0 dpb=0`; earlier attempt triggered VCP watchdog — do not use); VCP suspend timeout fixed by kernel #28 (source-tested, next image rebuild); GStreamer MM21/NV12_16L32S conversion caveat; Debian wip93/wip95 full-flash validated. Logs `work/logs-wip90-media/`. |
| Desktop login manager / user session | Partial | Debian wip95: greetd 0.10.3+tuigreet 0.9.1 on tty1 → Sway+foot+Xwayland validated live (user confirmed; locale fixed; first login ~50 s USB-btrfs fsync stall pending UFS migration). Arch: KDE plasmalogin + Plasma Wayland/KWin + Xwayland **hardware-validated 2026-12-27** (user login and post-resume password unlock confirmed; worker-timeout warning benign). Logs `arch-navi/logs/arch-first-boot-validation/`, `work/logs-wip95-fullflash-validation/`. |
| Desktop settings / onboarding / installer | Not implemented | No desktop control panels, installer, or user onboarding. |
| Brightness / media-key desktop integration | Partial | Kernel backlight works; Debian Sway used `navi-input-actions`/wpctl keys; Arch KDE Plasma expected to handle brightness/backlight/media keys natively, not yet hardware-validated. |
| Screen lock / idle policy | Working | systemd logind lid/suspend config installed (incl. Arch overlay); KDE Plasma lockscreen engaged and required password after resume (`LockedHint=yes`; confirmed 2026-12-27/28). |
| Multi-monitor / scaling / rotation UX | Untested | External DP only validated with test bars; Arch KDE built, no multi-monitor UX testing yet. |

## Display and video

| Feature | Status | Notes |
|---|---|---|
| Internal eDP panel | Working | `samsung,atna33xc20`; console/SSH and suspend resume work. |
| Backlight control | Working | Panel backlight via eDP AUX; kernel/helper control works; desktop integration pending. |
| External left USB-C0 DP via DSI0 -> ANX7625 | Partial | RGB/white test bars validated; desktop UI, hotplug, and suspend/resume/replug not yet validated. |
| External DP resume/replug with dock | Untested | Needs dock+monitor; earlier wip41 failure predated MCUPM suspend fix. |
| Right USB-C1 native DisplayPort | Deferred / Disabled | Intentionally disabled; left USB-C0 via ANX7625 is the supported external path. |
| Onboard HDMI | N/A | No onboard HDMI; dock HDMI/DP uses USB-C DP-altmode. |
| GPU kernel driver (panthor) | Working | Mali-G925-Immortalis bound, arch13.8 firmware, devfreq active. |
| GPU userspace acceleration | Partial | Headless EGL/GLES + glmark2 full benchmark + custom GLES/FBO/texture/readback test pass; `glmark2 --validate` failures remain scene-specific; no panthor faults. See `work/logs-wip82-headless-gpu/`. |
| Display suspend/resume | Working | Internal eDP resumes cleanly; external DP retest pending dock. |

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
| Brightness/media keys | Partial | Brightness helper exists; Sway config binds XF86AudioRaise/Lower/Mute/MicMute to `wpctl` (validated config + CLI semantics, cap 100%); physical keypress and media play/pause/next keys not tested. |

## Audio

| Feature | Status | Notes |
|---|---|---|
| Speakers | Working | Quad TAS2563 on i2c3 works; TI firmware from ChromeOS ROOT-A + **factory per-unit calibration read from ChromeOS VPD** (`/sys/firmware/vpd/ro/dsm_calib_*`) via `navi-audio-init.service`; normal DSP config/program/profile 0 selected, calibration applied/readback verified for all 4 amps. Boot defaults muted; `navi-audio-status` reports `per-unit-vpd` (cache/`chromeos-vpd`) or `safe-defaults` fallback. wip88 full-flash speaker+DMIC verified. wip89 adds PipeWire/WirePlumber + UCM2 Speaker 4ch path with fixed hardware ceiling Speaker Digital Volume=160 (software volume default 0.40, Sway keys cap 1.0); live `pw-play` 660 Hz/4 kHz (incl. left/right-only) produced clear DMIC capture, `aplay`/`paplay` rc=0; headphone/headset unplugged. Logs `work/logs-wip87-audio/`, `.../chromeos-parity/`, `work/logs-wip88-fullflash-test/`, `work/logs-wip89-audio-userspace/`. |
| Headphone jack | Working | RT5682S on i2c3 with supplies/AIF1; jack detection works; previously audible at low DAC gains (40–90), post-s2idle playback confirmed. wip89 UCM adds Headphones path `hw:0,4` with fixed hardware ceiling DAC1=60 and `JackControl "Headphone Jack"`; physical plugged playback through PipeWire still to retest. |
| Internal microphone | Working | On-board DMIC via `hw:0,5`; captured 660 Hz beep and post-s2idle capture validated. wip89 UCM Mic path + PipeWire default source validated: `parec` captured clear 660 Hz and 4 kHz beeps from `pw-play` through PipeWire (both DMIC channels), including after s2idle. |
| Headset microphone | Working | RT5682S headset mic via `hw:0,6` (RECMIX1L/R CBJ, ADC1 mux/mix, STO1 ADC, UL1/I2SIN6); user speech/tap captured strongly, incl. after s2idle. `Headset Mic Jack` detection works. wip89 UCM Headset source added (PipeWire); physical capture with headset plugged still to retest. |
| Bluetooth audio | Untested | BT controller works; PipeWire `libspa-0.2-bluetooth` installed but no BT headset/profile validation; RFCOMM HFP profiles not configured/tested. |
| Audio mixer / volume controls / PipeWire | Working | PipeWire 1.4.2 + WirePlumber 0.5.8 + pipewire-alsa/pipewire-pulse installed (PulseAudio removed/masked); legacy boot service sets safe muted defaults + VPD calibration; PipeWire user services auto-start at login. Navi UCM2 profile exposes Speaker/Headphones/Mic/Headset, fixed hardware ceilings (Speaker 160, DAC1 60) and software default sink volume 0.40; `wpctl` volume/mute semantics/cap tested; `sway --validate` passes; `pw-play`/`parec`/`aplay`/`paplay` validated; s2idle resume preserves PipeWire state and post-resume playback/capture. Headphone/headset physical + BT audio retest pending. |
| Volume/media keys | Partial | Sway `XF86AudioRaiseVolume`/`LowerVolume`/`Mute`/`MicMute` bind via `wpctl`; +5%/-5%, mute toggle, and 1.0 cap verified at CLI/config level. Physical keypress and media play/pause/next keys not tested/configured. |

## Networking and connectivity

| Feature | Status | Notes |
|---|---|---|
| WiFi (MT7925) | Working | `mt7925e` firmware loaded; `wlp1s0`; DHCP/SSH works. |
| WiFi long-run stability / regulatory | Partial | 20/20 pings, no mt7925 errors, suspend cycles reconnect; cfg80211 regdomain `00` (world/unset); multi-hour soak not done. |
| Bluetooth controller | Working | MT7925 BT firmware; `hci0` up errors=0; firmware synced (wip81+); clean across suspend cycles and wip84/wip88 full-flash tests. RFCOMM Headset/HFP profiles unsupported until audio configured. |
| Onboard Ethernet | N/A | No onboard Ethernet. |
| Dock Ethernet | Working | RTL8153 `0bda:8153`, 1000 Mb/s + DHCP validated on wip39; post-suspend retest pending. |
| USB host | Working | xHCI buses 1/2/3; hub, camera, BT, USB storage enumerated. |
| USB Gadget (MTU3) | N/A (hardware-blocked) | External ports behind onboard Parade PS5511 hub on `ssusb0`; `ssusb1` is internal camera; no direct DRD port. |
| USB-C PD / charging / dock | Partial | Dock PD ~20 V / ~4.24 A validated on wip39; resume/replug behavior still needs retest. |
| Battery reporting | Working | Energy/charge reporting used in soaks; values consistent. `sbs-17-000b` battery and USB-PD charger supplies present on fresh wip93. |
| Battery charge limit (~80%) | Working (userspace) | EC `EC_CMD_CHARGE_CONTROL` v2+v3, features CHARGER/BATTERY/SMART_BATTERY set; ChromeOS sustainer persisted through flash/reboots as `lower=80 upper=80`. **Userspace boot service implemented/tested** (`/usr/local/lib/navi-battery/ec_charge.py`, `/etc/navi/battery-charge-limit.conf`, `navi-battery-charge-limit.service`; provisioning re-run live, reboot auto-start verified, active/exited, 0 failed units). **Default config `LOWER=78` / `UPPER=82`** (~80% center with hysteresis; service applied and resumed charging at 78% in test); at upper threshold EC holds `mode=IDLE`, battery `Not charging` 0 uA on AC (tested 80/80 at displayed 78% due gauge 3% margin). Persists off/reboot; `disable` restores normal charging. Raw tests: 58/58 -> Discharging on AC, restore 80/80 -> Charging; `IDLE` mode -> battery 0 uA on AC (run-on-AC charge bypass). No standard `charge_control_end_threshold` sysfs (mainline driver ACPI-only); now included in refreshed base/wip95 and full-flash validated (fresh wip95 holds 78/82 at 80% / 0 uA on AC). Docs `BATTERY_CHARGE_LIMIT.md`; future requirement: easy user-changeable desktop/CLI control; logs `work/logs-wip93-fresh-validation/`. |
| microSD card | N/A | No microSD slot; `&mmc1` not enabled. |
| USB hotplug / dock after suspend | Untested | Needs hardware retest with dock. |

## Power, suspend, and thermal

| Feature | Status | Notes |
|---|---|---|
| s2idle suspend | Working | Production `systemctl suspend`; only `s2idle` supported. |
| Deep / S3 / hibernate | N/A | Firmware exposes s2idle only. |
| Lid-close suspend / lid-open wake | Working | wip80: `success=1`, `fail=0`, no double suspend. |
| Wake sources | Working | EC lid-open, keyboard, RTC alarm, PMIC keys; touchpad wake intentionally disabled. |
| Suspend soak / repeated cycles | Partial | 30-min production soak clean (0.72 Wh / ~1.43 W); multi-hour/overnight/multi-day not done. |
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
| Fingerprint reader | Partial | SKU5 DT enables `spi5`/`cros_ec_fp` with 40 ns CS delay (commit `2536fc4603c5`); mainline detects `CrOS Fingerprint MCU detected` and creates `/dev/cros_fp` raw EC chardev. `GET_VERSION`: `buccaneer_v2.0...` (Nuvoton NPCX99FP); `FP_INFO` v2 returns 180 B ELAN descriptor. No mainline `cros_fp` input/biometric driver or enrolment/verification userspace yet — **left raw-only for now** (future port). Logs `fingerprint-probe*.txt`, `wip93-boot-fingerprint.txt`. |
| EC sensors | Partial | EC motion inventory: only sensor 0 `MOTIONSENSE_TYPE_LIGHT` (clear ALS) and sensor 1 `MOTIONSENSE_TYPE_LIGHT_RGB`; no accel/gyro/prox. **Clear ALS works with no kernel patch** via mainline `cros-ec-light` IIO illuminance (78–86 lux sampled, raw clear=78). RGB raw values (63/78/41) readable via `/dev/cros_ec` (`CROS_EC_CHARDEV=y` build config); mainline logs `unknown type 8` and lacks RGB IIO support — **left unexposed as IIO for now** (future vendor `cros_ec_light_prox`/sensorhub backport optional). Logs `ec-sensor-probe.txt`, `ec-light-probe.txt`. |
| Dock external monitor | Partial | Left USB-C0 DP test path works with ANX7625; resume/replug + desktop UI pending. |
| Dock xHCI stability | Untested | Earlier enumeration worked; post-suspend stability needs retest. |

## Reliability, maintenance, and known debt

| Feature | Status | Notes |
|---|---|---|
| Long-term stability / heavy workloads | Untested | Only bring-up and suspend soak validation so far. |
| Repeated suspend/wake reliability | Partial | 30-min soak + 3/3 RTC cycles + wip84 full-flash 2/2 + wip88/wip89 audio s2idle + wip91 media s2idle + Arch cleanup/SanDisk RTC-wake suspend/resume `success=1 fail=0` (sync 0.549s, post-resume smoke/portal/VCP/audio/camera pass); VCP logs non-fatal suspend handshake timeout; long-term multi-day cycling not yet characterized. |
| Kernel workaround cleanup | Partial | Temporary/deferred items: MFG always-on, OUTPROC FME underflow IRQ, Elan 150 ms delay, touchpad wake disabled. |
| Full-image from-scratch install | Working | **wip95** full-flash validated 2026-12-26 (battery service/media tools/VCP rootfs firmware + desktop login; logs `work/logs-wip95-fullflash-validation/`). **wip93** validated 2026-12-26: cold boot, first-boot VPD cache, second boot `source=cache`, auto-grow, 0 failed units, WiFi/BT, camera, media codecs, FP/EC, s2idle (`work/logs-wip93-fresh-validation/`). Prior wip88 full-flash validated speaker/DMIC audio and s2idle (`work/logs-wip88-fullflash-test/`). |
| Patch history / reproducibility | Working | 28 logical commits on `audio_bringup` (21 `navi-wip80` + 2 audio + 3 media + 1 VCP offset fix + 1 fingerprint DT); standalone git copy `arch-navi/kernel/linux-mtk-wip`; patch series in `work/` and `arch-navi/`; `UPSTREAM_STATUS.md`; `check-kernel.sh` validates tree/config/patch sync; `check-navi-config.sh` asserts 100 Navi built-ins; Debian wip95 validated; Arch build reproducible via `build-arch-image.sh`/`bootstrap-arch-rootfs.sh` with manifest/preflight. Build config also enables UVC/`CROS_EC_CHARDEV` (no git commit). |
| Documentation accuracy | Working | Active docs audited/refreshed 2026-12-27; old snapshot `work/archive/docs-arch-audit-20261226/`; `arch-navi/tools/check-docs.sh` checks stale terms/sync. |

## Audio production-release gates (selectively un-deferred 2026-12-28)

Canonical checklist in `REMAINING_WORK.md`. User authorized the safe
autonomous subset after reflash with `cd3816a6...` (image/software checks,
quiet low-gain playback/capture, repeated s2idle soak, volume-clamp hardening);
physical headset/BT/DP, physical media keys, speaker stress/full-scale and
final safety policy/sign-off wait until user is available. Keep conservative
ceilings; never raise gains without explicit approval.
The core stack is working/live-tested, but these remain open before a full
production release:

- [ ] Full-flash validate the audio-specific login/playback stack on the final
  image (wip93 core flash/VPD cache/s2idle already validated) and re-check
  final-image missing/invalid VPD `safe-defaults` fallback.
- [ ] Wired headphone/headset-mic physical validation under PipeWire/UCM
  (jack switching, `hw:0,4`/`hw:0,6`, DAC1 ceiling, post-s2idle).
- [ ] Bluetooth audio (A2DP playback, HFP/HSP capture, profile switch,
  reconnect, post-s2idle); RFCOMM/HFP profiles previously unconfigured.
- [ ] HDMI/DP audio with dock/external monitor (ANX7625) and replug/s2idle.
- [ ] Sustained/full-scale speaker stress: DSP limiting, distortion, thermal;
  protection limits not yet stress-tested. Speaker ceiling 160 interim.
- [ ] Headphone no-DSP safety policy: keep DAC1 ceiling 60 permanently unless
  separately validated protection exists; document/test production limit.
- [ ] Volume-safety hardening/release decision: global software cap for >100%
  clients; raw ALSA mixer bypass around UCM ceilings (direct writes can raise
  hardware gain); final status of interim hardware ceilings.
- [ ] Physical media keys: volume/mute/mic-mute keypresses, plus map/test
  play/pause/next/previous if desired.
- [ ] Real desktop app/music/browser playback, codecs, sample rates/channel
  layouts, device switching, suspend/resume pause (only CLI WAV tones tested).
- [ ] Repeated suspend/resume + sustained playback/capture soak, and final
  production audio sign-off.

## Bottom line

Navi is **not yet a normal daily-driver laptop**. The low-level platform
foundation is largely working (display, input, storage, USB, networking, GPU
kernel driver + Mesa/Panthor userspace, Debian Sway login validated in wip95;
audio hardware paths — speakers/headphones/DMIC/headset mic — with per-unit
ChromeOS VPD calibration + safe muted boot defaults via
`navi-audio-init.service`, plus PipeWire/WirePlumber + Navi UCM2 + fixed
hardware ceilings, live-tested in wip89; MT8196 JPEG/H.264/H.265 media
acceleration validated with VCP idle-release/s2idle fixes; USB UVC camera,
raw fingerprint MCU detection, EC light sensor and raw EC 80% charge sustainer
validated; **Debian wip95 full-flash validated 2026-12-26** for boot/VPD/
battery/desktop login/media/camera/FP/EC/s2idle). **Arch Linux ARM + KDE
Plasma image hardware-booted/validated 2026-12-27** (grow-rootfs 28.1 GiB,
0 failed system units, Plasma Wayland + Xwayland, WiFi/SSH, camera/JPEG/VCP,
audio safety defaults, battery service, automatic idle s2idle `success=1
fail=0`; logs `arch-navi/logs/arch-first-boot-validation/`). The main gaps
to daily-driver status include the **deferred audio production-release gates**
above (do not start now): full-flash audio login/playback validation, headphone/
headset physical and BT/HDMI-DP audio validation, speaker stress and headphone
safety policy, volume-safety hardening, media keys/desktop audio coverage, and
audio soak. Non-audio gaps: HEVC hardware encode (firmware/driver mismatch; do not use),
VCP suspend handshake warning, media VP9/AV1/GStreamer conversion coverage,
EC RGB IIO backport, fingerprint enrolment/verification stack, desktop camera
app test, easy user-changeable battery charge-limit control + optional standard sysfs (userspace boot service already works), full
Arch+KDE remaining cleanup checks (Discover UI no-backend log), internal UFS rootfs/boot,
dock/external-DP resume testing, and long-term power/stability validation.
