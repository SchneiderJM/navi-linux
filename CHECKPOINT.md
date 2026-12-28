# Navi bring-up checkpoint — Debian wip95 + Arch/KDE (2026-12-28; kernel #28, BT audio config)

This project directory holds the known-good **Debian wip95** Navi bring-up
checkpoint plus the self-contained **Arch Linux ARM + KDE Plasma** workspace
under `arch-navi/`.

## Current status

- Device: running the reflashed Arch image `9ca0e2fa...` (kernel build #57,
  28 commits, `audio_bringup`) since 2026-12-28; ChromeOS-parity UCM baked in,
  `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y` built in, `/dev/uinput` present,
  0 failed units. Wired headset mic, Bluetooth HFP/HSP/A2DP and Vulkan live
  tests completed on this image; live `vulkan-panfrost` installed (not yet
  baked into image).
- Kernel: `linux-mtk-wip` branch `audio_bringup`, **28 logical commits**, clean
  at `4e4275742122` on baseline `f767ef494187`; kernel
  `7.3.0-rc5-next-20260928+`; diff sha256
  `c0d6cfe84e50b4d585789c2e7b803cd22857f1ff0f7704c23e4362b2d3e7fbad`.
  Commit #28 (`remoteproc: mediatek: vcp: fix suspend/resume status register
  offsets`) fixes VCP suspend/core-stop timeout warnings (hardware-tested in
  experimental #55 and warning-free since boot on #56/#57). **Config-only
  update 2026-12-28:** `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y`
  (previously `=m` with no module tree, so HFP/HSP had no RFCOMM AT channel
  and BlueZ AVRCP `uinput` creation failed). No kernel source diff change;
  `check-navi-config.sh` now asserts **102** built-ins (`=y`).
  Self-contained kernel git copy in `arch-navi/kernel/linux-mtk-wip/`.
- **Latest Arch Linux ARM + KDE Plasma image: built 2026-12-28, reflashed and
  hardware-validated 2026-12-28.** `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `9ca0e2fa93072554fcc19db712bc1d578a5ee619f766b94657283fd45a06862b`
  (5,555,355,136 B); rootfs `a5e909bf68190a8b3b53c779e9258015224fe5889467566b4d9c84b2f908e878`
  (4,744,806,400 B); kpart `0ac0c7bb12a7b4288a3f4c99898197ff82a7738a478659b3fd4f475ce345c607`
  (20,471,808 B); bootpart `3f53dbd9104918e61193aa904a1ee9f64daf54e61b9138a38353f7473b1140ac`;
  kernel `Image-wip95` sha256
  `9bd77f55ecffc32d0848f4476dce1b0456d82b985cf6878902242ea989ae82f1`
  (kernel build #57 / 28 commits, `CONFIG_BT_RFCOMM=y`, `CONFIG_INPUT_UINPUT=y`).
  Manifest `arch-navi/arch-rootfs/navi-arch-manifest.env`; preflight passed.
  Includes ChromeOS-parity UCM (Speaker Digital Volume 231 / -6 dB, DAC1 127
  / 0 dB, CBJ Boost 28, STO1 ADC 24/24; stock PipeWire cubic curve, no extra
  service; software default volume 0.40).
  Previous image `cd3816a6...` (5,555,355,136 B, kernel build #56/#28) was
  reflashed by the user and hardware-used for audio validation; archived under
  `work/archive/navi-arch-cd3816a6/`. Earlier validated cleanup image
  `c8381f47...` (kernel #53) archived under `work/archive/navi-arch-c8381f47/`;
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
  permanent built-in config is in new image `9ca0e2fa...`, reflashed and
  validated 2026-12-28 (see new-image validation below).
  **New-image validation (2026-12-28):** kernel build #57 config verified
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
  errors; package not yet baked into image. Logs
  `arch-navi/logs/audio-validation-20261228/`,
  `arch-navi/logs/audio-stress-20261228/`,
  `arch-navi/logs/vulkan-test-20261228/`, `work/audio-stress-20261228/`.
  **Volume-safety policy decided 2026-12-28:** user chose to leave the
  current setup as-is — fixed ChromeOS-parity UCM ceilings + stock PipeWire
  cubic curve, **no extra clamp service**. Residual risk explicitly accepted
  and documented: arbitrary `>100%` PipeWire software volume is not clamped
  (internal hardware ceiling remains fixed/full-scale clipped; BT can overdrive
  codec/earbud input) and raw ALSA (`/dev/snd/controlC0` rw for user
  `linux`/audio ACL) can set Speaker Digital Volume to raw 255 (+6 dB, 12 dB
  over ChromeOS max) and higher mic gains/DSP controls. Headphone DAC1 raw max
  equals current ChromeOS max 127 (0 dB). This matches normal desktop Linux
  trusted-user model. **Still pending:** dock/DP ANX7625 audio (DP
  disconnected), final production audio sign-off, optional long stress/s2idle
  soak, bake `vulkan-panfrost` into next image.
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
  resume/replug tests pending.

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

- Active docs audited/refreshed 2026-12-27; pre-audit snapshot:
  `work/archive/docs-arch-audit-20261226/`.
- Canonical docs are top-level `*.md`; `arch-navi/docs/` is a synced mirror.
- Docs checks: `arch-navi/tools/check-docs.sh`; full preflight:
  `arch-navi/tools/preflight-arch.sh`.
- Quick Debian verify after flashing USB:
  `sudo work/verify-navi-usb.sh /dev/sdX` (wip95 defaults).
