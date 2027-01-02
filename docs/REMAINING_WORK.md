# Navi (Lenovo Chromebook 14 Plus, MT8196) — remaining work

Current baseline: branch `audio_bringup` (31 logical commits = 21 on
`navi-wip80` + 2 audio + 3 media + 1 VCP + 1 fingerprint DT + 1 EXDMA runtime
PM + 1 Rauru I2S3 off-state bias DT fix + 1 lazy CMDQ slot allocation #31),
kernel `7.3.0-rc5-next-20260928+` on `origin/wip/mtk/mtk-staging`
`f767ef494187` (HEAD `7b069dbfe45c`; diff sha256 `1ad055d6...`).
**Latest full-flash-validated image: Debian wip95** (refreshed rootfs base with
battery charge-limit service 78/82, media tools, VCP rootfs firmware,
greetd/tuigreet/Xwayland desktop login + Sway locale fix; cold-flash validated
2026-12-26 for boot/VPD cache/second boot/s2idle/battery/desktop login/
Xwayland/camera/media/fingerprint/EC).
**Internal UFS + live installer complete 2027-01-02:** device was restored to
stock ChromeOS, developer mode enabled, and installed from live USB
`navi-live.img` (`49ab77b7…`) to internal `/dev/sda1` btrfs `navi-root` (230
GiB) with UFS kpart `ee674eb3…` in `KERN-A/B`; fresh-install audit passed
(`systemd.gpt_auto=0`, 0 failed units, `navi-smoke FAIL=0`, normal wheel sudo,
root locked, btrfs scrub clean, backups in
`/var/backups/navi-installer-20261224-123605/`). Fresh-install
suspend/clamshell/fingerprint and internal update/rollback workflow pending
(`UFS_MIGRATION_PLAN.md`, `UPDATE_ROLLBACK_PLAN.md`).
**Latest Arch Linux ARM + KDE Plasma image `424c0400...`** (kernel build #60
/ 31 commits, built 2026-12-31 21:09 UTC, preflight passed, **live-validated
2026-12-31** with PAM fix baked in; clean flash validated 2027-01-01; adds SDDM 0.21 login with
password/fingerprint PAM + fingerprint stack fprintd + libfprint-crfpmoc;
SDDM password login, SDDM fingerprint login, KDE enrollment, KScreenLocker
Meta+L unlock all validated; previous `d0e54424...` and `e480f9e3...` archived
as metadata under `work/archive/`; previous `0d9f019d...` battery KCM/CLI
archived under `work/archive/navi-arch-0d9f019d/`;
 previous live-validated `91607fc7...` archived under
`work/archive/navi-arch-91607fc7/`, validated 2026-12-29: 0 failed units; #31
external cursor artifact gone; #30 boot/post-playback clean; Vulkan enumerate +
`vkcube --c 180` rc=0; 3/3 RTC s2idle cycles; clamshell 4 cycles with only
cosmetic crtc0 vblank timeout; logs `arch-navi/logs/autonomous-20261229/`)
bakes the validated DP/ANX7625 audio overlay changes (UCM HDMI + WirePlumber
`S24_32LE` rule), DTB #30 (Rauru I2S3 off-state bias fix, pre-existing base-DT
R1/R0 bug), and #31 lazy CMDQ slot allocation (fixes external hardware-cursor
bottom-band/right-stretch artifact) on top of commit #29 EXDMA runtime PM and
previous ChromeOS-parity audio UCM (Speaker 231 / DAC1 127 / CBJ 28 / STO1 24,
stock PipeWire curve, no extra service) + config-only `CONFIG_BT_RFCOMM=y` +
`CONFIG_INPUT_UINPUT=y` (102 Navi built-ins) and baked Vulkan packages
(`vulkan-panfrost` 1:26.3.3-1 + `vulkan-mesa-implicit-layers` 1:26.3.3-1,
`panfrost_icd.json` in rootfs). Previous image `83ef5209...` (kernel #58/30
commits) booted cleanly 2026-12-29 (0 failed units, #30 boot pinctrl warning
absent, Vulkan `vulkaninfo` sees Mali-G925/panvk) and exposed the external-only
hardware-cursor artifact now fixed by #31 (validated live 2026-12-29).
Validation on `e33431b0...` (kernel build #58/#29): display hardware-cursor
plug/unplug clean; DP audio audible on monitor 3.5 mm jack, physical
unplug/replug re-enumerated sink and played, RTC s2idle post-resume playback
rc=0; no SMMU/vblank faults. Previous `e33431b0...` archived under
`work/archive/navi-arch-e33431b0/`; `83ef5209...` archived under
`work/archive/navi-arch-83ef5209/`; intermediate `20d71ad5...` (DP audio
overlay before DTB #30) archived under `work/archive/navi-arch-20d71ad5/`;
`95227762...` (DP audio + DTB #30 before Vulkan bake) archived under
`work/archive/navi-arch-95227762/`; `9ca0e2fa...` (kernel build #57/#28;
audio/BT/Vulkan validation) archived under `work/archive/navi-arch-9ca0e2fa/`;
older `cd3816a6...` archived under `work/archive/navi-arch-cd3816a6/`;
`c8381f47...` (kernel #53) under `work/archive/navi-arch-c8381f47/`.
**Cleanup 2026-12-31:** full binaries in those archive dirs were pruned; only
`SHA256SUMS`/manifest + `PRUNED.txt` metadata remain. Debian intermediate
bases/snapshots/bootparts/initrds/FIT/kbuild trees, `fp-research`, and
`external_artifacts/` were pruned; validated Debian fallback
`work/navi-debian-wip95.img`, `work/rootfs-provision/`, `work/builds/`, and
referenced logs/audio captures remain. Details: `ARCH_KDE.md`.
Hashes and artifacts:
see `NAVI_BRINGUP.md`,
`work/builds/wip84/`, `work/builds/wip87/`, `work/builds/wip88/`,
`work/builds/wip89/`, `work/builds/wip90/`, `work/builds/wip91/`,
`work/builds/wip92/`, `work/builds/wip93/`, `work/logs-wip87-audio/`, `work/logs-wip87-audio/chromeos-parity/`,
`work/logs-wip88-fullflash-test/`, `work/logs-wip89-audio-userspace/`,
`work/logs-wip90-media/`, `work/logs-wip93-fresh-validation/`,
`work/logs-wip95-fullflash-validation/`.
Historical journals are archived under `work/archive/docs-wip80/`,
`work/archive/docs-wip84-pre-audit/`, `work/archive/docs-wip84-post-stability/`,
`work/archive/docs-wip84-fullflash-audit/`,
`work/archive/docs-audio-bringup/`, `work/archive/docs-audio-vpd-service/`,
`work/archive/docs-wip88-fullflash-test/`, and
`work/archive/docs-wip89-audio-userspace/`,
`work/archive/docs-wip89-audio-production-gates/`,
`work/archive/docs-wip91-media/`, `work/archive/docs-wip93-camera-fp-ec/`,
`work/archive/docs-wip93-freshflash/`, `work/archive/docs-wip93-battery-service/`,
`work/archive/docs-wip93-battery-defaults-78-82/`,
`work/archive/docs-wip94-base-refresh/`,
`work/archive/docs-wip94-desktop-session/`,
`work/archive/docs-volume-policy-20261228/`,
`work/archive/docs-vcp-fix-20261228/`, and
`work/archive/docs-pre-display-runtimepm-20261228/`.
Checkpoint summary (wip95 latest image + pruned old binaries): `CHECKPOINT.md`.
For the full per-feature laptop readiness checklist, see
`daily_driver_readiness.md`; next-session checklist: `HANDOFF_NEXT.md`.

## Open priorities

### 0. Internal UFS install + live installer (done; update/rollback pending)
- [x] Boot GPT/table backups, UFS asset build/preflight tooling, and initrd
  `root=`/`rootfstype=` parsing (`work/ufs-backup/20270101-pre-{stage1,stage2}/`).
- [x] Internal rootfs `sda1` btrfs `navi-root` (230 GiB) with
  `systemd.gpt_auto=0` to avoid failed `sda12` EFI auto-mount at `/boot`.
- [x] Live USB installer: `navi-live.img` (`49ab77b7…`) with live squashfs
  root and generic btrfs target payload; Qt GUI + root backend; desktop icon;
  passwordless live autologin; stock-ChromeOS vs existing-Navi detection;
  backend unit tests (`arch-navi/userspace/tests/test_install_backend.py`).
- [x] Restored stock ChromeOS → developer mode → live USB install → internal
  UFS boot validated 2027-01-02; ChromeOS recovery/root/OEM/EFI/RWFW partitions
  preserved; pre-install backup stored in target (`/var/backups/...`).
- [x] Post-install audit: internal root, no squashfs/overlay or installer
  leftovers, 0 failed units on fresh reboot, `navi-smoke FAIL=0`, root locked,
  normal passworded wheel sudo, btrfs scrub clean, audio/Vulkan/network/BT/
  camera nodes present. Initial boot had a transient `systemd-userdbd`
  worker-exec failure at NTP date correction; reset/restart fixed it and next
  fresh reboot was clean.
- [ ] Fresh-install validation remaining: RTC s2idle/resume, clamshell/display,
  fingerprint enrollment + SDDM/KScreenLocker, battery KCM/`pkexec`, audio/BT/
  camera soaks.
- [ ] Internal kernel A/B update + real fallback and btrfs snapshot/pacman
  update/rollback workflow (`UPDATE_ROLLBACK_PLAN.md`).
- [ ] Optional USB recovery image refresh (`424c0400…` remains validated USB
  recovery; live image `49ab77b7…` is current installer/recovery).

### 1. Hardware validation / dock-dependent checks
- [x] **Full from-scratch flash validation of wip95 (done 2026-12-26):**
  cold flash validated 0 failed units, first-boot `source=chromeos-vpd` +
  cache, second-boot `source=cache`, battery service 78/82 holding ~80% at
  0 uA on AC, greetd+tuigreet login → Sway+foot (user confirmed, locale fixed),
  Xwayland verified (`xdpyinfo`/`xeyes`), tools/VCP rootfs present without apt,
  camera/media/FP/EC smoke tests, s2idle `success=1 fail=0`, audio
  `per-unit-vpd`. Logs `work/logs-wip95-fullflash-validation/notes.md`.
- [x] **Full from-scratch flash validation of wip93 (non-audio portion done
  2026-12-26):** cold boot from the then-wip93 image (binary pruned per
  `CHECKPOINT.md`; manifest/logs retained) validated rootfs
  auto-grow, 0 failed units, first boot `source=chromeos-vpd` + cache, second
  boot `source=cache`, camera MJPG/YUYV, JPEG/H.264/H.265 media, VCP, raw
  fingerprint MCU, EC ALS, WiFi/BT/eDP, and s2idle `success=1 fail=0` (logs
  `work/logs-wip93-fresh-validation/`). Audio login/playback portion remains
  under the deferred audio gates below — do not start it now.
- [x] **Wired headphone/headset physical validation (2026-12-28):** jack
  detection/profile switching, quiet headphone playback, headset-mic speech
  capture, s2idle with headset plugged, unplug restore, and media keys
  live-validated; headset-mic re-tested with `CBJ Boost Volume 28`/`STO1 24`
  on `9ca0e2fa...` (normal speech clean, 0 clipped; first loud/close sample
  had brief 0.007% peaks); DAC1 127 cap confirmed. See Audio production-release
  gates below.
- [x] **External monitor plug/unplug hardware-cursor corruption fixed and
  validated (2026-12-28):** commit #29 keeps EXDMA layer devices runtime-active
  so shared LARB21 stays active after dock monitor unplug; current Arch image
  `91607fc7...` validated with hardware cursor (no software-cursor drop-in),
  no SMMU faults/vblank timeout. Logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
- [x] **External left USB-C0 DP resume/replug / dock stability after real
  s2idle** with dock+monitor: RTC s2idle with monitor connected preserved
  DP/jack and post-resume DP audio playback; physical unplug/replug re-enumerated
  audio sink and playback. On `91607fc7...` 3/3 RTC s2idle cycles passed
  (`success=3 fail=0`) with display/sink state preserved and 0 SMMU/vblank
  faults. Combined dock xHCI/Ethernet/PD replug cycling is still optional.
- [ ] **USB/xHCI wake DT** for USB keyboard/dock wake (`wakeup-source` /
  wake IRQ on xHCI/MTU3 as appropriate).

### 2. Desktop / compositor milestone
- [x] **Headless Mesa/Panthor userspace validation:** Mesa 26.1.6 from
  `trixie-backports` renders via Panfrost/Panthor (`Mali-G725 MC11`,
  glmark2 ~6k FPS); see `work/logs-wip82-headless-gpu/`. Caveats: trixie Mesa
  25.0.5 falls back to llvmpipe; panvk non-conformant; some glmark2
  pixel-validation scenes fail (kmscube works; no hang).
- [x] **Bake Mesa backports + test tools into provisioning/base:** wip83 base
  includes Mesa 26.1.6 + `glmark2-es2-drm`/`glmark2-drm`/`kmscube`/
  `vulkan-tools`; provisioning script installs them from `trixie-backports`.
- [x] **Characterize glmark2 pixel-validation caveat:** custom GLES2/FBO/
  texture/shader readback test passes exactly; full glmark2 benchmark runs all
  30 scenes (score 4365) with no panthor faults; kmscube and real Sway output
  work. Failures are specific to `glmark2 --validate` on some scenes, not
  general GPU failure. Mesa 26.3.3 trial unchanged/reverted. Logs
  `work/logs-wip82-headless-gpu/notes.md`.
- [x] **Minimal Sway/Wayland test:** Sway 1.10.1 on eDP-1 (1920x1200) with
  foot terminal; libinput sees keyboard/touchpad/touchscreen; grim screenshot
  captured. Used seatd (`LIBSEAT_BACKEND=seatd`) because SSH has no logind
  seat; Xwayland not installed. Logs `work/logs-wip82-sway-test/`.
- [x] **Bake Sway/seatd/foot/grim/wayland-utils + `navi-sway-session` wrapper
  and `/etc/navi/sway.conf` into provisioning/base:** done in wip84; seatd
  enabled; swapfile removed; full-flash validation of wip84 passed.
- [x] **Login manager/autostart + Xwayland (live-tested 2026-12-26):**
  `greetd` + `tuigreet` on VT1 (greeter user `_greetd`, `getty@tty1`
  disabled/removed from autostart); tuigreet launches
  `/usr/local/bin/navi-sway-session`; Sway config enables Xwayland
  (`Xwayland 24.1.6`, lazy start verified via `DISPLAY=:0 xdpyinfo` and `xeyes`
  window); user confirmed login, foot terminal, keyboard/mouse/touchpad work.
  Real console login delay ~50 s due USB btrfs stall on
  `/var/lib/wtmpdb/wtmp.db` fdatasync (kernel blocked-task warning) — UFS
  migration should fix. Locale fixed in `navi-sway-session` (`LANG=C.UTF-8`,
  `XDG_CURRENT_DESKTOP/SESSION_DESKTOP=sway`, `XDG_SESSION_TYPE=wayland`).
  Provisioning files updated; **included in refreshed base/wip95** (wip95
  full-flash validated 2026-12-26; logs `work/logs-wip95-fullflash-validation/`). Logs
  `work/logs-wip93-fresh-validation/login-manager-test.txt`,
  `login-sway-debug.txt`, `sway-screen.png`, `sway-xwayland.png`.
- [x] **Arch Linux ARM + KDE Plasma image built (2026-12-27):** plasma-meta +
  KDE Gear 26.08 + Firefox + plasmalogin + NetworkManager + PipeWire; canonical
  overlay, btrfs auto-grow, networkd disabled, logind/journald configs, audio/
  battery services, `navi-smoke`, reproducible build/bootstrap + offline
  preflight (`ARCH_KDE.md`).
- [x] **Arch+KDE hardware validation (2026-12-27):** grow-rootfs 28.1 GiB,
  0 failed system units, plasmalogin → Plasma Wayland/KWin, Xwayland verified,
  WiFi/SSH, PipeWire audio safety defaults at that time (Speaker 160/DAC1 0;
  no playback; superseded 2026-12-28 by 231/127 + audio validation),
  battery 78/82, camera 1280×720 capture, JPEG HW encode, VCP running,
  automatic idle s2idle suspend/resume `success=1 fail=0`. Logs
  `arch-navi/logs/arch-first-boot-validation/`.
- [x] **Post-resume lockscreen confirm:** required the user password and
  unlocked successfully (user confirmed 2026-12-27); `kscreenlocker_greet`
  worker-timeout warning is benign.
- [x] **Arch+KDE cleanup build + reflash validation (2026-12-27, kernel #53):**
  FUSE/CUSE/overlayfs built-in in kernel config (no source patch), modules-load
  drop-ins masked, image rebuilt (`c8381f47...`), reflashed and validated:
  `/dev/fuse` present, `xdg-document-portal` active with `/run/user/1000/doc`
  fuse.portal mount, modules-load logs clean, 0 failed system units,
  `navi-smoke` FAIL=0/WARN=0, Plasma Wayland + Xwayland active; logs
  `arch-navi/logs/arch-cleanup-validation/`.
- [x] **SanDisk 3.2Gen1 flash validation + suspend/resume (2026-12-28):** root on
  SanDisk 3.2Gen1 (113.9 GiB btrfs); I/O pressure fell from ~97% (old
  DataTraveler) to <1%, 0 D-state tasks, 0 failed units. Manual RTC-wake
  suspend/resume passed: `suspend_stats success=1 fail=0`, all failure
  counters 0, `Filesystems sync: 0.549 seconds`, `LockedHint=yes`, WiFi/portal/
  VCP/audio/VPD-cache intact, post-resume camera capture passed on dynamic UVC
  node. Logs `arch-navi/logs/arch-cleanup-validation/sandisk-boot.txt`,
  `suspend-sandisk.txt`. The nonfatal VCP suspend timeout warning was later
  fixed by kernel #28 (included in previous live-validated image `91607fc7...` / build #60).
- [ ] **Arch+KDE remaining follow-ups:** verify Discover UI (Flatpak backend
  plugin present + `flathub system` remote; startup helper still logs "Didn't
  find any Discover backend!"; PackageKit intentionally not installed);
  portal registration warning noise (benign); cosmetic `vblank wait timed out
  on crtc 0` warning on internal-panel disable (clamshell/lid-close; 4 cycles
  tested, functional, 0 SMMU faults, 0 failed units); occasional
  `pam_lastlog2` SQLite lock under concurrent SSH sessions; UX/dock checks
  (external DP post-s2idle resume,
  scaling/rotation/multi-monitor beyond validated hotplug/unplug, media keys).

### 3. Platform features not yet implemented
- [ ] **Audio userspace follow-ups (in progress 2026-12-28).**
  PipeWire/WirePlumber + UCM2 + ChromeOS-parity ceilings (Speaker 231 / DAC1
  127 / CBJ 28 / STO1 24; stock cubic curve, no extra service) + Sway/wpctl
  volume/mute keys implemented and live-tested; remaining validation/hardening/
  sign-off items are listed in **Audio production-release gates (updated
  2026-12-28)** below.
- [ ] **Media acceleration follow-ups (wip90–wip91; wip93 full-flash
  validated):** JPEG hardware encode/decode, H.264 hardware encode/decode and
  H.265 hardware decode validated live on Navi; VCP idle feature release fixes
  s2idle (`success=2 fail=0`) and cached capability query stops repeated 1 s
  timeouts. Remaining:
  - [ ] **HEVC hardware encode is broken — deferred 2027-01-01:** fails with
    `invalid firmware buffer counts: cores=0 dpb=0` (firmware did not populate
    shared VSI counts; `venc_common_if.c` validation rejects zero `core_num`);
    earlier non-explicit attempt caused `VCP core watchdog timeout` until
    reboot. **Leave alone for now; re-test after future kernel/firmware
    updates.** Checked Linux **v7.4** mainline: no MT8196 VCP encoder support
    (`venc_common_if.c` absent; only legacy H.264/VP8 encoder, no MT8196
    encoder pdata), so not fixed there; Collabora `wip/mtk/mtk-staging` has no
    v7.4 branch and still carries the same validation. If revisited: try a
    newer `mediatek/mt8196/vcp.img` or test allowing firmware-managed H.265
    buffers (`core_num=dpb_size=0`) with backup/rollback — potential VCP wedge
    risk. H.264 encode/decode and H.265 decode work; notes in
    `work/logs-wip90-media/notes.md`.
  - [x] **VCP suspend handshake warning (fixed by kernel #28; included in current image #60):** wrong cfg-sec offsets (`R_GPR2_SEC`/`R_GPR3_SEC` were 0x0008/0x000C instead of 0x0028/0x002C) caused the 100 ms `vcp suspend timeout GPIC` and core-stop timeout warnings; corrected in commit `4e4275742122`, verified warning-free in experimental kernel #55 and in #56/#57/#58 boots; carried in previous live-validated image `91607fc7...`.
  - [ ] **Remaining media coverage:** VP9/AV1 hardware decode tests;
    userspace GStreamer conversion of MM21/NV12_16L32S (`videoconvert`/
    `v4l2convert` currently hits `gst_video_frame_map_id` assertion; direct
    `filesink` works); refresh base snapshot with media test packages (wip93
    full-flash validated media on fresh image 2026-12-26; test tools were
    installed live for tests).
- [ ] **Camera (wip92–wip93 cleanup validated; working):** built-in UVC
  (`USB_VIDEO_CLASS=y`) exposes capture + metadata nodes for Luxvisions
  `30c9:00fa`; MJPG up to 2592x1944@30 and YUYV up to 640x480 validated with
  real captures, post-s2idle and second-boot captures on fresh wip93 (logs
  `work/logs-wip93-fresh-validation/`). **Node numbers are not stable:** fresh
  wip95/validated Arch build had UVC capture `/dev/video5` + metadata
  `/dev/video6` with mdp3 `/dev/video4`; cleanup Arch boot (kernel #53) had
  UVC capture `/dev/video4` + metadata `/dev/video5` with mdp3 `/dev/video6`
  (46,789 B valid 1280×720 JPEG verified on video4). Always identify via
  `v4l2-ctl --list-devices` / caps, not a fixed `/dev/videoN`. Open:
  desktop-app capture testing and documenting privacy-cover behavior; no known
  driver blocker.
- [x] **Fingerprint + SDDM login (live-validated 2026-12-31):**
  commit `2536fc4603c5` enables `spi5`/`cros_ec_fp` on SKU5; `/dev/cros_fp`
  exposes ELAN/Nuvoton FPMCU (`FP_INFO` v3, 80x80 14bpp, template v4, max 3
  slots). Stack: local `libfprint-crfpmoc` (crfpmoc MOC driver from
  lugnut42/libfprint commit `e0cebe40`, downstream of libfprint MR !512) +
  stock `fprintd` 1.94.5 + KDE `kcm_users`/kscreenlocker `kde-fingerprint`
  PAM integration. Live validation: KDE System Settings enrolled
  `right-middle-finger`, `fprintd-verify` returned `verify-match`, and
  KScreenLocker fingerprint unlock succeeded. Known quirks: immediate tap
  after lock can log `Worker not ready yet, cannot authenticate` until worker
  starts (wait/retry); QML warning on enrollment dialog; KCM notice about
  password fallback intact. SDDM 0.21 now handles boot/login
  (`/etc/pam.d/sddm`: typed password first for KWallet; empty password submit
  triggers `pam_fprintd` + trailing required `pam_permit.so`); SDDM password
  and fingerprint login validated live 2026-12-31. KWallet cannot unlock with
  fingerprint alone. Optional follow-ups: wrong-finger UI test, decide whether
  to enable sudo/polkit fingerprint (not enabled by default), consider
  packaging upstream-ability, clearer SDDM fingerprint hint/theme optional.
  Details `FINGERPRINT.md`.
- [ ] **EC sensors (wip92–wip93, partial — leave RGB unexposed for now):**
  EC inventory has only sensor 0 LIGHT (type 4) and sensor 1 LIGHT_RGB
  (type 8); no accelerometer/gyro/prox. **Clear ALS works with no kernel
  patch:** mainline `cros-ec-light` IIO illuminance reads 78–86 lux sampled.
  **RGB decision (2026-12-26): leave unpatched/unexposed as IIO now.** Raw RGB
  values (63/78/41) remain readable via `/dev/cros_ec` because build config
  enables `CROS_EC_CHARDEV=y`; proper RGB IIO requires future kernel C
  backport (vendor `cros_ec_commands.h` `MOTIONSENSE_TYPE_LIGHT_RGB`,
  `cros_ec_sensorhub.c` type-8 skip handling, and `cros_ec_light_prox.c`
  RGB/4-channel support). Logs `work/logs-wip90-media/`,
  `work/logs-wip93-fresh-validation/`.
- [x] **Battery charge limit (~80%) — userspace boot service implemented/tested
  (2026-12-26):** EC supports `EC_CMD_CHARGE_CONTROL` v2+v3 (`0x0096`, mask
  `0x0c`), features `CHARGER(16)/BATTERY(17)/SMART_BATTERY(18)` set; ChromeOS
  sustainer persisted as `lower=80 upper=80` across AP full flash/reboots.
  Debian wip95 image includes it (`work/navi-debian-wip95.img`, full-flash
  validated 2026-12-26; intermediate base/snapshot pruned 2026-12-31).
  `work/rootfs-provision/` adds `/usr/local/lib/navi-battery/ec_charge.py`,
  `/etc/navi/battery-charge-limit.conf` (default 78/82 hysteresis, `ENABLED=1`),
  `/usr/local/bin/navi-battery-status`, and
  `navi-battery-charge-limit.service` (oneshot at boot, readback-verified;
  accepts EC-internal IDLE/DISCHARGE hold modes). Tested live: config 75/80,
  `ENABLED=0` no-op, `disable` restore, reboot auto-start active/exited, 0
  failed units; at threshold EC holds `mode=IDLE 80/80`, battery Not charging
  0 uA on AC (tested at 80/80; displayed ~78% due 3% gauge margin); default
  now 78/82 (~80% center with hysteresis; applied live, resumes charging at
  78%); persists off/reboot. Future requirement documented: make limit easily
  user-changeable via desktop/CLI rather than root config edit.
  `IDLE` mode test: battery 0 uA on AC (run-on-AC charge bypass). No kernel
  patch. **Still open/optional:** standard sysfs `charge_control_end_threshold`
  would need non-ACPI `power_supply_ext` backport (mainline driver is
  ACPI-only, `CONFIG_ACPI=n`, SBS battery `sbs-17-000b`) — do not patch without
  approval; refreshed base/wip95 include the service (wip95 full-flash
  validated 2026-12-26).
  Documentation for distro migration: `BATTERY_CHARGE_LIMIT.md`; logs
  `work/logs-wip93-fresh-validation/`, scripts `work/media-tests/ec_charge*.py`.
  User-facing control: KDE System Settings KCM `kcm_navi_battery`
  (`arch-navi/kde-kcm/navi-battery-kcm/`, built by
  `build-navi-battery-kcm.sh`, installed via `apply-arch-overlay.sh`) plus
  `ec_charge.py configure`/`status --json`, unit tests, read-only EC udev rule
  for group `power`, and `pkexec`-based Apply (no passwordless sudo). Built
  into image `0d9f019d...` (2026-12-30); offline validation passed (host/offscreen
  KCM smoke test, aarch64 ELF, 7 helper tests, preflight) and live validation
  passed 2026-12-31 (unprivileged status 78/82; polkit/pkexec enable/disable
  Apply; config root:root 0644; service active; 0 failed units). `navi-smoke`
  stale 160/60 audio guardrail fixed in source (approved 231/127) for next
  rebuild.
- [x] **Internal UFS boot/rootfs:** completed 2027-01-02 via live USB
  installer from restored stock ChromeOS; rootfs `/dev/sda1` btrfs `navi-root`
  (230 GiB), internal `KERN-A/B` target kpart, backup
  `/var/backups/navi-installer-20261224-123605/`; see `UFS_MIGRATION_PLAN.md`.
  Keep ChromeOS recovery USB; never touch firmware/SPI/GBB/VPD.
- [ ] **Update/rollback workflow (main structural item):** kernel
  baseline/release/diff metadata is parameterized
  (`arch-navi/kernel/kernel-{baseline,release}`,
  `refresh-kernel-metadata.sh`); `update-usb-kernel.sh` implements backed-up
  KernelA/B + bootpart update/rollback (verified on an image copy; not live
  hardware). Need internal kernel A/B update/fallback + btrfs snapshot/
  pacman rollback; design/back-up matrix in `UPDATE_ROLLBACK_PLAN.md`.

### 4. Suspend / power polish (not priority now)
- [ ] **Lower s2idle draw further:** current wip78 30-min soak is ~0.72 Wh /
  ~1.43 W average (5-min wip75: 0.11 Wh / ~1.32 W); ChromeOS is likely <1 W
  due vendor GPUEB/S0ix tuning. Main lever: replace local
  `GENPD_FLAG_ALWAYS_ON` MFG workaround with proper non-noirq GPUEB
  suspend/resume, then run a multi-hour/overnight soak. Explicitly deferred.
- [ ] **Suspend prep latency:** NetworkManager 5 s inhibitor timeout + ~6 s
  USB-btrfs sync before display-off; internal UFS migration is the proper fix.
- [ ] **Trackpad wake:** intentionally disabled in wip80 because lid-closed
  touch reports aborted suspend; if desired later, implement lid-aware
  filtering rather than restoring unconditional `wakeup-source`.
- [ ] **Elan 150 ms delay:** replace with upstream sequencing/DT property if it
  appears.
- [ ] **OUTPROC temporary workaround:** remove `OVL_OUTPROC_FME_UND_INTEN` if
  normal outproc vblank works without it.
- [ ] **MFG workaround:** replace `GENPD_FLAG_ALWAYS_ON` when proper GPUEB
  sleep sequencing lands; remeasure power.

## Audio production-release gates (updated 2026-12-29)

Status: **core stack + main hardware/safety validations complete; DP/ANX7625
audio validated 2026-12-28/29 and baked into live-validated `91607fc7...`; volume-safety
policy accepted as-is 2026-12-28 (no clamp service). DP audio live validation
on `e33431b0...`: UCM HDMI + WirePlumber `S24_32LE` rule, cue rc=0 (`width 24`,
no ASoC errors), audible on monitor 3.5 mm jack, physical unplug/replug
re-enumerated sink/playback, RTC s2idle `success=2 fail=0` with post-resume
playback rc=0. Runtime confirmation on `91607fc7...` 2026-12-29: #30 boot
pinctrl warning absent and quiet HDMI cue post-playback check clean; Vulkan
`vulkaninfo` + `vkcube --c 180` rc=0; 3/3 RTC s2idle cycles clean. Remaining
optional: longer soak and final production sign-off.**
Current approved ceilings: **Speaker Digital Volume 231 (-6 dB), DAC1
Playback Volume 127 (0 dB), CBJ Boost Volume 28 (+30 dB), STO1 ADC Capture
24,24**, software default volume 0.40; stock PipeWire cubic curve with **no
additional userspace service** (user preference; 25% headphone tested and
accepted as reasonable). Outputs remain muted/off at boot; VPD/calibration
`per-unit-vpd` / `safe-defaults` behavior preserved. Headphone path (RT5682S)
has no speaker-protection DSP; user explicitly approved testing ChromeOS max
0 dB. See logs/artifacts in `arch-navi/logs/audio-validation-20261228/`,
`arch-navi/logs/audio-stress-20261228/`, `work/audio-validation-20261228/`,
`work/audio-stress-20261228/`.

- [x] **Autonomous audio validation on reflashed Arch image `cd3816a6`
  (2026-12-28):** boot 0 failed units, `per-unit-vpd` source/cache,
  `safe-defaults` regressions (missing VPD/cache, invalid/corrupt cache),
  PipeWire/WirePlumber auto-start, CLI/desktop playback+capture
  (`pw-play`/`aplay`/`paplay`/`mpv`/`ffplay`/GStreamer), 44.1/48 kHz and
  stereo/4ch, RTC s2idle cycles (`success=7 fail=0` total across tests) with
  state preserved, sustained ~4.5 min quiet loop. Findings documented: >100%
  client volume accepted; raw ALSA bypass exists; `navi-audio-init` mid-session
  rerun leaves UCM disabled until WirePlumber restart (boot order OK).
- [x] **ChromeOS parity config extracted read-only and adopted:** ROOT-A
  `/etc/cras/navi/sof-mt8196_tas2563_5682.card_settings` (Speaker explicit
  table, Headphone simple step 0.70 dB/%, max 0 dB) and ChromeOS UCM mic gains
  copied to our UCM; live user tested speakers/headphones; browser playback
  confirmed on internal speakers, wired headphones, and Bluetooth.
- [x] **Wired headset physical validation:** jack detect/profile switching
  (`HiFi (Headphones, Headset, Mic)`), headphone beeps, headset-mic speech
  capture, s2idle with headset plugged (`success` increments, VCP warnings 0),
  unplug restore, quiet speaker beep/DMIC. Logs
  `arch-navi/logs/audio-validation-20261228/`.
- [x] **Headset-mic re-test with new gains (2026-12-28):** plugged wired
  headset, profile `HiFi (Headphones, Headset, Mic)`, DAC1 127, CBJ 28,
  STO1 24, speaker 0; normal speech sample clean (peak 3551, 0 clipped, 10.24 s
  active). First sample had brief loud/close peaks (34 samples/channel =
  0.007%); keep ChromeOS parity gains. Logs
  `arch-navi/logs/audio-stress-20261228/new-image-RESULTS.md`.
- [x] **Physical media keys:** Volume up/down, sink mute/unmute, mic mute
  verified via PipeWire monitor; never >1.00; hardware ceilings unchanged.
  `CONFIG_INPUT_UINPUT=y` is present; physical Bluetooth AVRCP earbud-button
  test not run; monitor/next/prev optional.
- [x] **Speaker protection stress test (PASS, cautious run 2026-12-28):**
  ~84 s full-scale at max ceiling (`Speaker Digital Volume 231`, software
  ramp 0.35→1.00 then 100 Hz 16 s, 1 kHz 26 s, pink noise 26 s). Max SoC
  thermal ≤39 °C; `Speaker Digital Volume` stayed 231; no TAS/TASDEV/I2C/ASoC
  errors; 0 failed units; clean post-stress 660 Hz DMIC capture. Caveats: no
  exposed TAS die-temp/fault telemetry; battery current not logged (script
  attribute typo); `tas2563_cal_0x*.bin` absent → DSP default calibration;
  short duration, not a prolonged thermal soak. Details
  `arch-navi/logs/audio-stress-20261228/RESULTS.md`.
- [x] **Bluetooth A2DP validation:** Soundcore Life A3i paired/connected;
  AAC playback (`pw-play` rc=0) before/after reconnect; disconnect→reconnect
  restored card/sink/default/profile; RTC s2idle with BT connected preserved
  card/sink/profile and post-resume playback (`success=2 fail=0`, same boot,
  PIDs unchanged). User browser playback via Bluetooth previously confirmed.
- [x] **Bluetooth HFP/HSP root cause found + temporary proof:** stock kernel
  had `CONFIG_BT_RFCOMM=m` with no module tree; BlueZ logged
  `socket(STREAM, RFCOMM): Protocol not supported`; PipeWire profiles had no
  `headset-head-unit`. Temporary diagnostic `rfcomm.ko` loaded on live device
  immediately exposed mSBC + CVSD profiles; profile switch worked; HFP capture
  non-silent; HFP playback rc=0. ALSA/BlueZ/PipeWire stack ready; only config
  was missing.
- [x] **Permanent Bluetooth HFP/HSP validation on previous image
  `9ca0e2fa...` (2026-12-28; same config in live-validated `91607fc7...`):**
  built-in RFCOMM/UINPUT verified (`/proc/config.gz`,
  `/dev/uinput`, `RFCOMM ver 1.11`, no protocol errors; AVRCP event device
  created). Soundcore A3i re-paired: mSBC + CVSD profiles present; HFP switch
  works (16 kHz mono sink / 48 kHz float source); cue playback rc=0; HFP mic
  capture non-silent, no clipping (peak 0.082 pre-suspend; 0.303 post-resume);
  switch back A2DP rc=0; disconnect/reconnect restored A2DP + HFP profiles and
  playback rc=0; s2idle `success=1 fail=0` same boot/PIDs, BT/card/sink/source
  preserved, post-resume HFP switch/capture worked. Caveats: after resume
  bluez card defaults back to A2DP (manual HFP switch works); bluetoothd logs
  benign gateway disconnect/reconnect-in-progress; one non-fatal `SCO packet
  for unknown connection handle 3584`; HFP mic level is low-moderate (no
  clipping). Logs `arch-navi/logs/audio-stress-20261228/new-image-*.txt`.
- [x] **HDMI/DP audio validation (ANX7625):** validated live 2026-12-28/29 on
  `e33431b0...` with dock+monitor (Samsung Odyssey G5; monitor 3.5 mm audio
  jack — no built-in speakers): UCM `SectionDevice."HDMI"` + verb-level
  DL2→I2SOUT3 csets (`PlaybackPCM hw:${CardId},1`, `JackControl "HDMI Jack"`)
  exposes PipeWire HDMI sink; WirePlumber rule
  `/etc/wireplumber/wireplumber.conf.d/60-navi-hdmi-format.conf` forces
  `audio.format = "S24_32LE"` (ANX7625 supports 16/20/24-bit; S32 width gave
  ASoC -22; S24_LE works). `HDMI Jack` on; quiet 660 Hz cue `pw-play` rc=0
  (`hdmi_codec_hw_params width 24`, no ASoC errors); **audible confirmation**
  on monitor audio jack; physical monitor unplug/replug re-enumerated sink and
  cue played; RTC s2idle `success=2 fail=0` preserved sink/jack/routes and
  post-resume cue rc=0. Overlay changes baked into live-validated `91607fc7...` image.
  Pinctrl off-state bug (`aud_gpio_i2s3_off` bare `bias-pull-down` on R1R0 pins
  226/227/229 logs `Invalid pull argument`/`POST_PMD: I2S3_PIN event failed:
  -22`) fixed by DT commit #30 (`bias-pull-down = <MTK_PUPD_SET_R1R0_10>` with
  explanatory DT comment), compiled into `91607fc7...`; runtime verification
  validated live 2026-12-29. Logs `arch-navi/logs/audio-validation-20261228/dp-audio-*`.
- [x] **Vulkan persistence (non-audio):** live-tested on previous `9ca0e2fa...`
  (`vulkaninfo --summary` sees panvk/Mali-G925, `vkcube --c 180` Wayland rc=0,
  non-conformant warning); packages `vulkan-panfrost` 1:26.3.3-1 +
  `vulkan-mesa-implicit-layers` 1:26.3.3-1 baked into live-validated `91607fc7...`
  (`/usr/share/vulkan/icd.d/panfrost_icd.json` in rootfs/package manifests);
  Vulkan `vulkaninfo` enumerate + `vkcube --c 180` rc=0 validated live 2026-12-29.
- [x] **Volume-safety hardening / release decision (accepted 2026-12-28):**
  user chose to leave as-is — fixed ChromeOS-parity UCM ceilings + stock
  PipeWire cubic curve, **no extra service/clamp**. Documented residual risk:
  `>100%` PipeWire software volume not clamped (fixed internal hardware
  ceiling/full-scale clip; BT can overdrive codec/earbud input); raw ALSA
  (`/dev/snd/controlC0` rw via `audio` group / `user:linux` ACL) can write
  Speaker Digital Volume raw 255 (+6 dB = 12 dB above ChromeOS max 231 -6 dB),
  higher mic gains (CBJ max 35 vs 28; STO1 ADC max 63 vs 24; boost max +36 dB),
  and DSP profile/config controls; headphone DAC1 raw max 127 equals current
  ChromeOS max 0 dB (no extra headphone DAC1 headroom). Normal UI/buttons stay
  at ChromeOS ceilings; raw ALSA is the acknowledged bypass (desktop
  trusted-user norm).
- [ ] **Repeated suspend/resume + sustained audio soak / final production
  sign-off:** short stress, ~4.5 min loop, and 3/3 RTC s2idle cycles on
  `91607fc7...` (2026-12-29) done; optional longer thermal soak and repeated
  s2idle audio soak remain; DP audio gate is validated; record final sign-off
  after optional soak (or explicit deferral).
  Volume-safety policy is accepted as-is.
- [x] **Audio/BT/Vulkan full reflash validation (2026-12-28, on previous image
  `9ca0e2fa...`):** booted kernel #57, 0 failed units, `per-unit-vpd`, UCM
  values, built-in BT config, wired headset mic, Bluetooth HFP/HSP/A2DP, and
  Vulkan live tests validated; details above and
  `arch-navi/logs/audio-stress-20261228/new-image-RESULTS.md`.
- [x] **Current display-fix image validation (reflash 2026-12-28):** image
  `e33431b0...` (kernel #58 / 29 commits) booted with live DP audio overlay;
  hardware cursor active (no
  `KWIN_FORCE_SW_CURSOR`/drop-in), external monitor plug/unplug clean, LARB21
  active with cursor EXDMA active/external EXDMA suspended, no SMMU faults or
  vblank timeout; `navi-audio-status` = `per-unit-vpd`/muted-safe-defaults at
  boot. Logs `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.

## Completed / known limitations (do not re-open)

- [x] **Media acceleration hardware enablement/fixes (wip90–wip91, live-tested;
  full-flash validated):** Navi DT enables existing MT8196 JPEG/vcodec nodes
  (commit `c8f7c1376194`); VCP config/firmware (`mediatek/mt8196/vcp.img`,
  5,756,016 B) added to build config, initrd and provisioning. Live validated:
  JPEG hardware encode/decode (matches software decode mean diff 0.091),
  H.264 hardware encode (software `avdec_h264` decodes output) and decode,
  H.265 hardware decode; VCP idle feature release on last close (commit
  `2ff35f6b00bb`) fixes s2idle `Feature 1 still active` failure, and cached
  decoder capability query (commit `4933338d602a`) stops repeated 1 s timeouts.
  s2idle after codec use `success=2 fail=0`; post-resume H.264/JPEG tests pass.
  Open caveats: HEVC hardware encode fails (`cores=0 dpb=0`; earlier attempt
  caused VCP watchdog), VCP suspend timeout fixed by #28 (included in current
  image #58), and GStreamer MM21 conversion is a userspace caveat. Logs
  `work/logs-wip90-media/`.
- [x] **Camera / fingerprint / EC bring-up (wip92–wip93, partial; wip95
  full-flash validated):** camera UVC capture works; raw fingerprint MCU detection and
  `/dev/cros_fp` commands work; EC ALS IIO works and RGB raw EC data verified;
  see open items above and logs `work/logs-wip90-media/`.
- [x] **Audio userspace stack implementation (wip89, historical; superseded by
  2026-12-28 ChromeOS-parity production stack):** installed Debian
  `pipewire-audio` (PipeWire 1.4.2, WirePlumber 0.5.8, pipewire-alsa,
  pipewire-pulse, libspa-0.2-bluetooth), removed/masked PulseAudio, enabled
  PipeWire/WirePlumber user services via global links, and added Navi UCM2
  profile (`/usr/share/alsa/ucm2/MediaTek/mt8196-navi/`) for Speaker 4ch
  (hw:0,3), Headphones (hw:0,4), DMIC (hw:0,5), Headset mic (hw:0,6) with jack
  controls. AFE FE-BE routes at UCM verb level; consecutive wip89 hardware
  ceilings (Speaker 160 / DAC1 60) were superseded 2026-12-28 by ChromeOS-parity
  ceilings (231/127 + CBJ 28/STO1 24); current PipeWire/WirePlumber/UCM stack
  and validation are covered in the production-release gates above. Historical
  logs `work/logs-wip89-audio-userspace/`.
- [x] **ChromeOS VPD speaker calibration + safe audio boot service (wip88):**
  found factory per-unit TAS2563 calibration in read-only ChromeOS VPD
  (`/sys/firmware/vpd/ro/dsm_calib_register_array` + `dsm_calib_value_0..3`).
  Built `navi-audio-init.service` + `navi-audio-status` + `navi_audio_alsa.py`
  in provisioning: applies conservative muted/off defaults, reads VPD and
  caches the validated 101-byte calibration package in
  `/var/lib/navi-audio/vpd-cal.bin` on first boot, restores cache on later
  boots, applies `Speaker Calibrated Data` + selects program/config/profile 0,
  and reports `per-unit-vpd` vs `safe-defaults` with sha256/reason via
  `/run/navi-audio/status.json` and CLI exit codes (0/10/1). Missing/invalid
  VPD/cache leaves outputs muted/routes off and does not use donor calibration.
  Validated live: first boot source `chromeos-vpd`, reboot source `cache`,
  post-reboot silent 4-channel playback readback matched VPD for all 4 amps; no
  TAS errors; conservative state restored. Generic base refreshed
  (then-wip88 snapshot, pruned per `CHECKPOINT.md`; excludes `/var/lib/navi-audio`); **wip88
  full-flash validated**: first boot source `chromeos-vpd`, cache generated;
  second boot source `cache`; 29G/26G free, 0 failed units; speaker+DMIC beep
  capture clear on both boots; RTC s2idle `success=1 fail=0` with audio state
  preserved; headphone/headset physical tests skipped (unplugged; wip87
  previously validated). Logs `work/logs-wip87-audio/chromeos-parity/`,
  `work/logs-wip88-fullflash-test/notes.md`.
- [x] **Audio hardware bring-up (branch `audio_bringup`, wip85–wip87):** enabled
  AFE, RT5682S (i2c3 `0x1a` + supplies), quad TAS2563 (i2c3 `0x4d/4f/4c/4e`),
  DMIC and ANX7625 audio via DT using existing mainline machine/codec drivers
  (`mt8196-nau8825.c` card `mediatek,mt8196-rt5682s-sound`; no new codec/AFE
  code). Removed bogus `Ext_Speaker_Amp` pin switch from machine driver.
  Extracted `tas2563RCA4.bin` + `tas2563_coef.bin` read-only from ChromeOS
  ROOT-A and added to initrd + provisioning payload + live rootfs. Audibly
  validated speakers (Speaker Digital Volume 140–200) and headphones (DAC1
  Playback Volume 40–90) at low gain, jack detection, DMIC (`hw:0,5`) and
  headset mic (`hw:0,6`) capture, and playback+capture after RTC s2idle
  (`success=1`, `fail=0`). Manual mixer setup only; safe userspace defaults/
  UCM/PulseAudio still open (see platform features). Logs
  `work/logs-wip87-audio/notes.md`.
- [x] **Full from-scratch flash validation of wip80** (image pruned; logs
  `work/logs-wip80-fullflash-test/`):
  flashed to USB, host GPT/partition hashes verified, cold boot +
  provisioning/services + RTC s2idle wake validated; logs
  `work/logs-wip80-fullflash-test/`.
- [x] **Full from-scratch flash validation of wip84** (image pruned per
  `CHECKPOINT.md`): flashed to USB, cold boot + auto-grow to
  29G/27G free + clean Bluetooth + Mesa 26.1.6 renderer/glmark2 + Sway
  packages + RTC s2idle wake validated; logs
  `work/logs-wip84-fullflash-test/`.
- [x] **Full from-scratch flash validation of wip88** (image pruned per
  `CHECKPOINT.md`): flashed to USB; first boot generic rootfs
  read VPD and generated per-unit cache (`source=chromeos-vpd`), auto-grow to
  29G/26G free, 0 failed units, BT/WiFi clean; second boot `source=cache`;
  speaker+DMIC beep capture clear on both boots (4ch route, 660Hz -20 dBFS at
  Speaker Digital Volume 200; DMIC 660Hz response); s2idle `success=1 fail=0`
  with status/controls/calibration preserved; no new TAS errors. Headphone/
  headset physical tests skipped (not plugged). Logs
  `work/logs-wip88-fullflash-test/`.
- [x] **Full from-scratch flash validation of wip83**
  (then-wip83 image, binary pruned per `CHECKPOINT.md`): flashed to USB, cold boot + auto-grow to
  29G/26G free + clean Bluetooth + Mesa 26.1.6 renderer/glmark2 + RTC s2idle
  wake validated; logs `work/logs-wip83-fullflash-test/`.
- [x] **MT7925 firmware sync** between initrd and rootfs: provisioning payload
  and base image updated; live rootfs reboot-tested with no WMT timeout/USB
  reset; later included in full-flash-validated wip83. Logs
  `work/logs-wip80-fw-sync/`.
- [x] **Post-flash rootfs auto-grow:** host flash script grows partition 4;
  in-image `navi-grow-rootfs.service` expands btrfs on boot; live-validated on
  the 28.9G USB stick (29G rootfs, 26G free). Included in full-flash-validated
  wip83/wip84. Logs `work/logs-wip82-grow-rootfs/`.
- [x] **Headless Mesa/Panthor userspace check:** Mesa 26.1.6 backports render
  through Panfrost/Panthor; glmark2 ~6k FPS. Logs
  `work/logs-wip82-headless-gpu/`.
- [x] **Minimal Sway/Wayland compositor test:** Sway on eDP-1 with foot and
  input devices; screenshot captured; baked into wip84 base/provisioning with
  `navi-sway-session` + `/etc/navi/sway.conf`. Logs
  `work/logs-wip82-sway-test/`.
- [x] **Display external-monitor unplug hardware-cursor corruption (fixed
  2026-12-28):** commit #29 `drm/mediatek: keep EXDMA device runtime-resumed
  while active`; root-caused to shared LARB21 suspension while internal cursor
  EXDMA5 remained active; validated on Arch image `e33431b0...` and baked into
  live-validated `91607fc7...` (hardware cursor plane active, no SMMU faults, screen
  clean). Details
  `DISPLAY_BRINGUP.md`; logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
- [x] **Minor stability checks:** 3x RTC s2idle cycles clean; 30s 8-core CPU
  stress reached ~82.6°C with expected thermal throttling and no errors;
  20/20 WiFi pings; BT hci0 errors=0; cros-ec/SPI clean on the stability boot.
  Boot RTC still reads 2086 until NTP corrects it on cold boots; one
  transient `cros-ec-spi` boot timeout appeared during wip84 full-flash
  validation. Logs `work/logs-wip84-stability/`, `work/logs-wip84-fullflash-test/`.
  Notes: cfg80211 regdomain `00` (world/unset); bluetoothd RFCOMM Headset/HFP
  unsupported until audio profiles are configured.

- [x] **USB Gadget (MTU3): hardware-blocked/N/A on Navi.** Driver mainlined in
  7.3 and Collabora marks Rauru/Navi family Dev-Ready, but Navi external USB
  ports (USB-C0/C1/USB-A0/BT) are downstream of the onboard Parade PS5511 hub
  (`1da0:5511/55a1`) on `ssusb0`; `ssusb1` is the internal camera. No exposed
  direct DRD/role-switch port exists without hardware change.
- [x] **Lid-close suspend/wake** validated wip80 (`success=1`, `fail=0`,
  lid-open/EC wake works; touchpad wakeup-source removed; Goodix digitizer
  powers down in suspend). Details `work/logs-wip80-lid-test/`.
- [x] **Production `systemctl suspend`** unmasked; logind policy installed;
  RTC/keyboard/PMIC wake validated; 30-min soak clean.
- [x] **Rootfs provisioning snapshot + minimal initrd:** idempotent Debian
  provisioning script/payload `work/rootfs-provision/` and minimal initrd
  design retained in docs; intermediate Debian base/snapshot/initrd artifacts
  were pruned in the 2026-12-31 cleanup (Debian reference frozen; Arch overlay
  is canonical for new work).
- [x] **Cleanup:** OP-TEE/tee.bin experiment removed; `CONFIG_I2C_GPIO`
  disabled; debug initrd/helpers/logs removed; temporary PSCI/cpuidle/SCMI/
  CM_MGR diagnostics and wip52 idle-state DTS override removed.
- [x] **Collabora claimed features:** 27 working; 3 hardware N/A (onboard HDMI,
  Ethernet, microSD); 1 hardware-blocked (USB Gadget). See
  `COLLABORA_STATUS_AUDIT.md`.

## Constraints / caveats

- Keep `work/` images only; never copy to Downloads. Flash directly from
  `work/`; use `cp --reflink=never` for copies. Keep base images.
- Debian reference provisioning/image builds are frozen (`work/rootfs-provision/`,
  `work/navi-debian-wip95.img`); active Arch builds use
  `arch-navi/arch-rootfs/build-arch-image.sh` (full USB) and
  `build-live-image.sh` (live installer), recording manifests/hashes. Kernel
  changes are logical commits on `audio_bringup` (base `navi-wip80`); see
  `KERNEL_PATCHES.md` and regenerate `arch-navi/kernel/patch-series-audio_bringup/`.
- Cold-boot flash kpart for DTB changes; kexec ignores `--dtb` and `-c` hangs
  without `CONFIG_PROC_KCORE`. Internal `sda` is now actively used (`sda1`
  btrfs `navi-root` + `KERN-A/B` target kpart); before any further internal
  write back up target GPT/slots, never touch firmware/SPI/VPD or ChromeOS
  recovery partitions, and keep the ChromeOS recovery + live installer USB.
  Live/installer changes go through `arch-navi/overlay-live/` +
  `build-live-image.sh`; installed rootfs changes through `overlay/` +
  `build-arch-image.sh`; `/home/linux` must remain `1000:1000` (guarded in
  build/preflight) and host needs `squashfs-tools` (`mksquashfs`).
- Right USB-C1 native DP intentionally disabled. Audio stack uses
  ChromeOS-parity UCM ceilings (Speaker 231 / -6 dB, DAC1 127 / 0 dB, CBJ 28,
  STO1 24), stock PipeWire cubic curve, no extra service; outputs muted/off at
  boot and safe `safe-defaults` fallback when VPD/cache missing. Physical
  headset, media keys, speaker stress, BT A2DP/HFP-diagnostic validation and
  external DP audio are done; final production sign-off/optional soak remain
  open; volume-safety policy accepted as-is/no clamp (see above). Keep ChromeOS recovery USB; do not
  modify firmware/SPI/VPD; dev-mode GBB flag changes only via the Ti50
  CCD/SuzyQ-backed procedure in `dev_mode_tweaks/README.md` (currently unapplied: flags
  `0x0`).
- Historical logs and superseded image hashes are retained in `work/logs-*`
  and `work/archive/`; do not treat them as current state.
