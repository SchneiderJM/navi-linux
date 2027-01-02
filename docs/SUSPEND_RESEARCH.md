# Navi (MT8196) suspend/resume reference

Scope: current suspend implementation, required patches, validation, lid
behavior, and remaining issues. Historical investigation journals are archived
in `work/archive/docs-wip80/SUSPEND_RESEARCH.md`.

## Current status (branch audio_bringup; suspend validated through wip95 and Arch+KDE, 2026-12-27; current internal-UFS install from live image `49ab77b7...` validated boot/audit 2027-01-02, fresh-install RTC s2idle/clamshell re-validation pending)

- **s2idle suspend/resume works on mainline**; production `systemctl suspend`
  is enabled (no `systemd.mask=suspend.target`).
- **Only `s2idle` exists**: `/sys/power/mem_sleep=[s2idle]`, no deep/S3/PSCI
  `SYSTEM_SUSPEND`. ChromeOS runtime also uses `[s2idle]`.
- **Lid-close suspend/wake validated on wip80** (`work/logs-wip80-lid-test/`):
  lid close -> one suspend (`success=1`, `fail=0`, all failure counters 0),
  lid open wakes via EC, no double-suspend. Touchpad still works awake.
- **Wake sources:** lid-open/EC (`cros_ec_buttons`/keyboard-controller),
  keyboard, RTC alarm (PMIC/SPMI path), PMIC keys. Trackpad physical wake is
  intentionally disabled (see lid/touchpad below). Goodix touchscreen has no
  wakeup-source and powers down in suspend.
- **Power:** wip78 30-min production soak: 0.72 Wh / ~1.43 W average over
  1817 s (`work/logs-wip78-prod-soak-30m/`); wip75 5-min: 0.11 Wh / ~1.32 W.
  ChromeOS likely idles lower (<1 W) with full vendor GPUEB/S0ix tuning.
  Lower-power s2idle is deferred/non-priority.
- **Residual latency:** USB-root boots included NetworkManager 5 s inhibitor
  timeout + ~6 s USB-btrfs filesystem sync before display-off; the current
  internal-UFS install should remove the USB sync component, but fresh-install
  suspend latency/resume validation is still pending.

## Root cause of the old PSCI CPU_SUSPEND `-2`

TF-A `cpupm_pwr_state_valid()` refuses `CPU_SUSPEND` until MCUPM TCM MBOX3
`TASK_STA` (`0x0C2CF800`) is `WAIT=3` or `INIT_FINISH=2`. Mainline had no MCUPM
init helper, so firmware stayed `TASK_STA=1` (INIT) and every `CPU_SUSPEND`
returned `-2` (`PSCI_E_INVALID_PARAMS`); cpuidle ignored the failure and all
CPUs spun in s2idle (~4.6–6 W).

Proof:
- ChromeOS TCM dump (`work/logs-chromeos-mcupm-dump2-20261223/`) showed
  `AP_READY=1`, `GROUP=4`, `PWR_CTRL_EN=0xf`, `TASK_STA=3`, and timesync slots:
  - `0x8b0 TICK_H` (header in upper bits)
  - `0x8b4 TICK_L`
  - `0x8b8 TS_H` (header in upper bits)
  - `0x8bc TS_L`
- Board runtime MCUPM firmware is **v1.5 from FW_MAIN_B** (RO COREBOOT has v1.4).
  Vendor alive ping is `0xdead` on MBOX0 pin0; ACK observed as `0x1`.
- Mainline helper initially swapped `TS_H`/`TS_L`; firmware rejected timesync.
  Fixed driver (`drivers/soc/mediatek/mtk-mcupm-init.c` + `mcupm@c240000` in
  `mt8196.dtsi`) sends alive ping, then timesync in exact order:
  `TICK_H` slot 12, `TICK_L` slot 13, `TS_H` slot 14, `TS_L` slot 15, header
  `1<<28`; retries if AP_READY arrives later. `TASK_STA=3` achieved.
- The driver does not request raw mbox IRQs (earlier raw IRQ path hung).

## Required kernel changes for suspend

All are logical commits on branch `navi-wip80` (see `KERNEL_PATCHES.md`):

- **#19 MCUPM handshake driver + DT node** — `TASK_STA=3`; required for
  TF-A CPU_SUSPEND.
- **#14 `cros_ec` S0ix host-sleep events** — sends S0IX suspend/resume events
  for `PM_SUSPEND_TO_IDLE` even with `CONFIG_ACPI=n`; prevents EC S3-timeout
  wake after ~7 s.
- **#16 SPMI/PMIC wake propagation** — forwards child `irq_set_wake` to SPMI
  parent + `device_init_wakeup()`; enables RTC alarm/PMIC wake.
- **#15 PCIe Gen3 resume reset fix** — avoids re-asserting PHY resets on
  resume.
- **#12 CRTC suspend vblank skip** — skips `drm_crtc_wait_one_vblank()` during
  system suspend; avoids 1 s timeout warning.
- **#17 MFG pmdomain always-on workaround** — `GENPD_FLAG_ALWAYS_ON` avoids
  genpd calling GPUEB mailbox-IPI power off/on in noirq with IRQs disabled
  (`power_control failed: -ETIMEDOUT`, ~3 s delay). MFG/GPUEB stays powered in
  sleep; proper non-noirq GPUEB sequencing is future work.
- **#21 Navi board DT** — trackpad `wakeup-source` removed (see below).

## Lid / touchpad / digitizer behavior

On wip79 (trackpad had DT `wakeup-source`), a monitor on event1 (Elan) and
event5 (cros_ec_buttons) observed ~2094 touchpad `EV_ABS/BTN_TOUCH` events over
~39 s while the lid was closed, stopping at lid-open, during awake suspend
prep. With lid open idle (10 s) no events appeared; earlier 30-min open-lid
soak had no spurious wakeups. Physical cause is not proven (possible
capacitive coupling/EMI/pressure/contact with closed lid/display assembly).

Because `wakeup-source` made I2C core arm the touchpad wake IRQ and Elan calls
`pm_wakeup_event()` on every report, those reports became PM wakeup events and
aborted/prevented suspend (double-suspend, screen flash/wake while closed,
lid-open during prep requiring keypress).

wip80 removes `wakeup-source` from `trackpad@15`:
- Elan `device_may_wakeup` false -> suspend powers off touchpad/regulator and
  disables its IRQ; cannot abort/wake suspend.
- Goodix touchscreen (`i2c-hid-of-goodix`) also has no `wakeup-source`; suspend
  sends `I2C_HID_PWR_SLEEP` then `i2c_hid_core_power_down()` disables
  `mt6373_vtp`/`pp3300_tchscr` and asserts reset. Digitizer is off in suspend.
- Lid-open wake comes from EC (`cros_ec_buttons`/keyboard-controller), not
  touchpad/digitizer. Keyboard/RTC/PMIC wake remain.
- Tradeoff: trackpad physical wake is disabled. Details:
  `work/logs-wip80-lid-test/notes.md`.

## Validation summary

- wip73: 60 s RTC s2idle (`success=1`, s2idle usage=1/CPU, ~61 s); trackpad
  physical wake worked then (before wip80 disabled it).
- wip74/wip75: clean MCUPM driver, 30 s/25 s RTC tests; wip52 idle-state DTS
  override removed; 5-min soak.
- wip78: production `systemctl suspend` unmasked + logind policy; short RTC
  test; 30-min soak 0.72 Wh / ~1.43 W; no `power_control`/OP-TEE/Mali load
  errors; cumulative `success=2` (short test + soak), failures 0.
- wip79: provisioned rootfs base + minimal initrd; quick `systemctl suspend`
  `success=1`, `fail=0`.
- wip80: lid close/wake test `success=1`, `fail=0`; lid-open wake; no double
  suspend; logs `work/logs-wip80-lid-test/`.
- wip83 full flash: cold boot + auto-grow + clean Bluetooth + Mesa 26.1.6/
  glmark2 + RTC s2idle wake `success=1`/`fail=0`; logs
  `work/logs-wip83-fullflash-test/`. Note: RTC initially read 2086 until NTP
  corrected it; alarm wake still worked; after sync timedatectl RTC correct.
- wip84 live: 3x RTC s2idle cycles clean (`success=3`, `fail=0`), BT/WiFi
  recovered, no errors; logs `work/logs-wip84-stability/`.
- wip84 full flash: cold boot + auto-grow + clean Bluetooth + Mesa 26.1.6/
  glmark2 + Sway packages + RTC s2idle wake validated (`success=2`, `fail=0`;
  one cycle was manual-wake due to a 20 s alarm consumed during ~21 s suspend
  prep, then a 90 s alarm auto-woke the device cleanly with WiFi reconnecting
  in ~10 s); logs `work/logs-wip84-fullflash-test/`. Note: boot RTC again
  initially read 2086 until NTP corrected it.
- wip87 audio (audio_bringup): RTC s2idle `success=1`, `fail=0`; after resume
  card0 and both codecs (RT5682S, TAS2563) remained bound, jack detect and
  mixer state preserved, no ASoC/TAS/RT5682 errors. Audible post-resume beeps
  confirmed on internal speakers (Speaker Digital Volume 160) and headphones
  (DAC1 Playback Volume 60, headphones plugged after resume); post-resume DMIC
  capture (660 Hz beep) and headset-mic speech capture both validated.
  Logs `work/logs-wip87-audio/suspend/`, notes
  `work/logs-wip87-audio/notes.md`.
- wip88 full flash (audio_bringup + VPD boot service): RTC s2idle
  `success=1`, `fail=0`; same boot_id after resume; status/controls preserved
  safe (`per-unit-vpd`, muted defaults); post-resume silent 4ch playback
  readback matched VPD for all four amps; 0 failed units/no new audio errors;
  headphone/headset unplugged, physical tests skipped. Logs
  `work/logs-wip88-fullflash-test/suspend-resume.txt`,
  `post-resume-silent-cal.txt`, notes `work/logs-wip88-fullflash-test/notes.md`.
- wip89 audio userspace (live rootfs): RTC s2idle `success=1 fail=0`, same
  boot_id after resume; PipeWire/WirePlumber sink/source returned, software
  volume 0.40 and fixed UCM ceilings preserved, post-resume `pw-play` beep +
  `parec` DMIC capture clear 660 Hz both channels; `navi-audio-status` still
  `per-unit-vpd`. Logs `work/logs-wip89-audio-userspace/pipewire-suspend-test.txt`.
- wip91 media codecs/VCP fixes (live KernelA/B boot): before patch VCP left
  VDEC feature registered after decoder open/probe, so s2idle failed
  (`Feature 1 still active`, genpd `-EBUSY`, `success=0 fail=2`). Commit
  `2ff35f6b00bb` releases VCP feature on last close; after fix, two RTC s2idle
  cycles succeeded (`success=2 fail=0`, same boot_id, VCP running), including
  after H.264/JPEG encode and decode; post-resume codecs passed. Each suspend
  still logs non-fatal `mtk-vcp: vcp suspend timeout GPIC 0x0 ...` (~0.8 s) and
  `(NULL device *) Direct firmware load for mediatek/mt8196/vcp.img failed`
  before completing. Logs `work/logs-wip90-media/wip91-suspend-test1.txt`,
  `wip91-postresume-codec-suspend2.txt`.
- wip93 fresh full-flash: first boot cold-flash validated, RTC s2idle
  `success=1 fail=0` (same boot_id), 0 failed units, camera/FP/EC/VCP nodes
  preserved, post-resume UVC capture valid, EC 80/80 sustainer preserved
  (`work/logs-wip93-fresh-validation/suspend-test.txt`, `notes.md`). Second
  boot `source=cache` validated.
- wip95 fresh full-flash (2026-12-26): s2idle `success=1 fail=0` alongside
  desktop login/battery/media/camera/EC checks; logs
  `work/logs-wip95-fullflash-validation/notes.md`. Arch+KDE hardware validation
  2026-12-27: automatic idle s2idle suspend at 18:16 UTC, resume 19:50 UTC
  (~1 h 33 min), `suspend_stats success=1 fail=0`, post-resume navi-smoke
  FAIL=0/WARN=0, devices/WiFi/audio/VCP preserved; logs
  `arch-navi/logs/arch-first-boot-validation/`. Non-fatal VCP suspend timeout
  warning still logged; post-resume lockscreen required user password
  (confirmed).
- Arch cleanup image on SanDisk 3.2Gen1 flash (2026-12-28): manual RTC-wake
  s2idle suspend/resume passed (`success=1 fail=0`, all failure counters 0),
  `Filesystems sync: 0.549 seconds`, `LockedHint=yes` on resume, 0 failed
  units, WiFi/portal/VCP/audio/camera post-resume pass (logs
  `arch-navi/logs/arch-cleanup-validation/suspend-sandisk.txt`). Earlier
  failures on old DataTraveler flash were caused by I/O stalls, not the
  kernel suspend path. The VCP suspend timeout warning was traced to wrong
  cfg-sec register offsets (0x8/0xc vs 0x28/0x2c) and fixed by kernel commit
  #28 (`4e4275742122`; hardware-tested warning-free in experimental #55 and
  #56/#57/#58; included in `91607fc7...`, live-validated `0d9f019d...`, and
  current `424c0400...`).
- 2026-12-29 autonomous validation on `91607fc7...` (kernel build #60):
  3/3 RTC s2idle cycles clean (`success=3 fail=0`), display connectors intact,
  speakers/HDMI sinks present, 0 SMMU faults, 0 failed units; logs
  `arch-navi/logs/autonomous-20261229/rtc-s2idle-cycles.txt`. Clamshell/lid
  tests across 4 cycles disabled internal eDP cleanly and kept external DP
  active; each internal-panel disable logs the cosmetic `vblank wait timed out
  on crtc 0`, with 0 SMMU faults (known harmless; not patching).
- 2026-12-28 s2idle power experiments (temporary test kernel #55, reverted):
  removing MFG `GENPD_FLAG_ALWAYS_ON` + late/early GPUEB sequencing enabled
  runtime MFG gating, but 10-min RTC soak energy delta was identical to old
  kernel (140 mWh / 610 s ≈0.83 W by energy gauge, 23 vs 24 mAh by charge
  gauge) and runtime GPU resume logged an OPP-set timeout; MFG experiment
  reverted. VCP offset fix retained as commit #28. Logs
  `arch-navi/logs/s2idle-power/`, `work/test-s2idle-mfg-vcp/`.
- wip93 camera/fingerprint/EC (live kernel swap earlier): RTC s2idle after UVC camera + fingerprint MCU +
  EC sensor boot succeeded (`success=1 fail=0`), camera `/dev/video5`,
  `/dev/cros_fp`, VCP and EC light survived; post-resume UVC capture returned
  105,012 B JPEG. Same non-fatal VCP suspend timeout warning. Logs
  `work/logs-wip90-media/wip93-suspend-test.txt`.

## Remaining / deferred

- Combined dock xHCI/Ethernet/PD post-s2idle/replug stability (monitor DP
  resume/replug itself validated).
- USB/xHCI wake DT.
- Lower-power s2idle (replace MFG always-on workaround with proper GPUEB sleep
  sequencing; multi-hour/overnight soak) — deferred/non-priority.
- USB-rootfs sync latency (13–24 s before suspend); internal UFS migration.
- Trackpad wake (if wanted): lid-aware filtering rather than unconditional
  `wakeup-source`.
