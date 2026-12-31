# Navi handoff — next session

Date: 2026-12-31. **Start here**, then follow the links below rather than
duplicating detail.

## Read in this order

1. `../README.md` + `../SUPPORT.md` — public repo scope/disclaimer (unofficial;
   do not contact Collabora/upstream maintainers about this repo) and
   issue-reporting policy.
2. `NAVI_BRINGUP.md` — current status, hardware scope, build/flash/device
   workflow, paths, doc map.
3. `CHECKPOINT.md` — current image/kernel artifact hashes and inventory.
4. `REMAINING_WORK.md` — open priorities and audio production-release gates.
5. `DISPLAY_BRINGUP.md` — display chain and #29/#30/#31 display fixes.
6. `ARCH_KDE.md` — Arch image build/flash and validation details.
7. `KERNEL_PATCHES.md` + `arch-navi/kernel/UPSTREAM_STATUS.md` — patch
   inventory, unwind rules, upstream checks.
8. `UFS_MIGRATION_PLAN.md` + `UPDATE_ROLLBACK_PLAN.md` — storage/update plans.
9. `daily_driver_readiness.md` — per-feature laptop readiness matrix.

## Current state (2026-12-31)

- **Public repo:** top-level `main` tracks the GitHub `origin`. History was
  rewritten/sanitized on 2026-12-29 to remove the stray public SSH key,
  firmware/bootloader/compiled-binary blobs, personal paths, WiFi SSID filename,
  and local IP. Local-only payloads remain in gitignored paths and `.env.example`
  documents overrides; do not re-add them. Keep `../README.md`/`../SUPPORT.md`
  disclaimers intact. Commit author identity and unit GPT UUIDs in
  `UFS_MIGRATION_PLAN.md` remain visible unless the user requests another
  history rewrite.
- **Kernel:** `linux-mtk-wip`, branch `audio_bringup`, clean at **31 commits**
  `7b069dbfe45c` on baseline `f767ef494187`; diff sha256 `1ad055d6...`.
  #28 fixes VCP suspend register offsets; #29 keeps EXDMA layer devices
  runtime-resumed for shared SMI LARBs (fixes external-monitor unplug
  hardware-cursor corruption/SMMU faults); #30 fixes a pre-existing Rauru base
  DT I2S3 off-state bias bug (`MTK_PUPD_SET_R1R0_10` + DT comment, fixes
  pinctrl `Invalid pull argument`/`POST_PMD: I2S3_PIN event failed`); #31
  allocates the CMDQ mbox channel/stream-done event lazily on CRTC enable (fixes
  external hardware-cursor bottom-band/right-stretch artifact caused by
  active CRTC-4 falling back to CPU register updates). Standalone
  clone synced at
  `arch-navi/kernel/linux-mtk-wip/`. Config-only `CONFIG_BT_RFCOMM=y` +
  `CONFIG_INPUT_UINPUT=y`; 102 built-ins asserted.
- **Current Arch image:** `arch-navi/arch-rootfs/navi-arch-kde.img` sha256
  `424c04006b7bef1230d2e4d97079ae852384f5b153e8acec2cdf318f0f7c3ed2`
  (kernel build #60 Image / 31 commits; other artifact hashes in
  `CHECKPOINT.md`). Built 2026-12-31 21:09 UTC from the validated overlay plus
  **SDDM 0.21** login (Breeze theme; `/etc/pam.d/sddm` password-first /
  `pam_fprintd` on empty-password submit, with trailing required
  `pam_permit.so` fix), `sddm`/`busybox` packages. **Preflight passed;
  live-validated on device 2026-12-31** (PAM fix applied live on the flashed
  `d0e54424...` image and baked into this rebuild): SDDM password login, SDDM
  fingerprint login (empty password + Enter, wait for “Place your right middle
  finger on the fingerprint reader”, scan), KDE System Settings enrollment,
  KScreenLocker Meta+L unlock all work. Previous `d0e54424...` archived under
  `work/archive/navi-arch-d0e54424/`; `e480f9e3...` under
  `work/archive/navi-arch-e480f9e3/`. Notes: SDDM appears busy while
  `pam_fprintd` waits; fingerprint-only login leaves KWallet locked; enrollment
  retries are silent in KCM (good captures advance; retry flat/firm after a
  pause); kscreenlocker immediate-tap worker race remains. Next: flash
  `424c0400...` (optional confirmation) and push local commits; remaining
  optional follow-ups unchanged (wrong-finger UI test, sudo/polkit decision).
  Last fully live-validated image before this was `e480f9e3...` (KDE
  fingerprint/KScreenLocker); `0d9f019d...` (battery KCM/CLI, 2026-12-31)
  archived under `work/archive/navi-arch-0d9f019d/`. Earlier `91607fc7...`
  (archived `work/archive/navi-arch-91607fc7/`) bakes DP/ANX7625 audio (UCM
  HDMI + WirePlumber `S24_32LE` rule) + Vulkan (`vulkan-panfrost` 1:26.3.3-1,
  `vulkan-mesa-implicit-layers` 1:26.3.3-1, `panfrost_icd.json`) + display #29
  + DTB #30 + #31 lazy CMDQ slot fix; validated live 2026-12-29 (0 failed units,
  #31 external cursor artifact gone, #30 post-playback clean, Vulkan
  `vkcube` rc=0, 3/3 RTC s2idle cycles, 4 clamshell cycles with only known
  cosmetic crtc0 vblank timeout, 0 SMMU faults). Evidence/logs:
  `arch-navi/logs/display-artifact-20261229/` and
  `arch-navi/logs/autonomous-20261229/`.
- **Previous images:** `0d9f019d...` (battery KCM/CLI; live-validated
  2026-12-31) archived under `work/archive/navi-arch-0d9f019d/`;
  `91607fc7...` (kernel #60/31 commits; live-validated 2026-12-29) archived
  under `work/archive/navi-arch-91607fc7/`;
  `e33431b0...` (kernel build #58/#29; display #29 + live
  DP audio validation) archived under `work/archive/navi-arch-e33431b0/`;
  `83ef5209...` (kernel #58/30 commits; #30 + Vulkan) archived under
  `work/archive/navi-arch-83ef5209/`; superseded #31 build `ac944bf2...`
  archived under `work/archive/navi-arch-ac944bf2/`;
  `20d71ad5...` (DP audio overlay before DTB #30) archived under
  `work/archive/navi-arch-20d71ad5/`; `95227762...` (DP audio + DTB #30 before
  Vulkan bake) archived under `work/archive/navi-arch-95227762/`;
  `9ca0e2fa...` (kernel build #57; audio/BT/Vulkan validation) archived under
  `work/archive/navi-arch-9ca0e2fa/`. Fresh reflash has no persisted
  Bluetooth pairing; Vulkan is now baked (`vulkaninfo`/`vkcube` runtime check
  validated live 2026-12-29).
- **Device:** SSH `linux@<device-ip>` (clear `/tmp/navi_known_hosts` after
  each reflash); user `linux`/`changeme` (passwordless sudo still provisioned
  for dev, but battery KCM no longer relies on it); rootfs on USB. Device is
  now running `0d9f019d...` (kernel #60) booted to Plasma Wayland/KWin with
  external monitor connected; battery KCM/CLI live-validated 2026-12-31
  (polkit/pkexec Apply, unprivileged status). `navi-smoke` stale 160/60 audio
  guardrail fixed in source (231/127) for next rebuild.
  First #31 build `ac944bf2...` was flashed and black-screened (NULL
  `client->chan` in `cmdq_pkt_create()`); fixed in amended #31 and rebuilt as
  `91607fc7...`. Use monitor 3.5 mm audio jack for DP audio audible checks.
- **Debian fallback:** `work/navi-debian-wip95.img` (sha256 `5a0ff51e...`),
  full-flash validated 2026-12-26.
- **Upstream repo check (2026-12-28):** `wip/mtk/mtk-staging` unchanged at
  `f767ef494187` (2026-12-01); no `mediatek-v7.4` branch yet; latest
  `mediatek-v7.3` is `325b60ff5a26` (2026-12-16, predates local work).
- **Docs archive:** pre-fingerprint snapshot
  `work/archive/docs-pre-fingerprint-20261231/`; pre-battery-KCM snapshot
  `work/archive/docs-pre-battery-kcm-20261229/`; pre-audit snapshot
  `work/archive/docs-pre-audit-20261229/`; pre-CMDQ-lazy snapshot
  `work/archive/docs-pre-cmdq-lazy-20261229/`; pre-Vulkan snapshot
  `work/archive/docs-pre-vulkan-20261229/`; pre-DT snapshot
  `work/archive/docs-pre-dt-bias-20261229/`; pre-bake snapshot
  `work/archive/docs-pre-dp-audio-bake-20261229/`; earlier pre-audit snapshot
  `work/archive/docs-pre-display-runtimepm-20261228/`; pre-trim handoff at
  `work/archive/docs-handoff-minimal-20261228/`.

## Next steps (priority order)

1. **DP/ANX7625 audio gate — DONE 2026-12-28/29:** validated live on
   `e33431b0...` with dock+monitor: UCM `SectionDevice."HDMI"` (`PlaybackPCM
   hw:${CardId},1`, `JackControl "HDMI Jack"`, DL2→I2SOUT3_CH1/2 csets) +
   WirePlumber rule `60-navi-hdmi-format.conf` (`audio.format = "S24_32LE"`,
   because ANX7625 rejects S32 width). `HDMI Jack`/sink on, quiet cue rc=0
   (`width 24`, no ASoC errors), **audible on monitor 3.5 mm jack**, physical
   unplug/replug re-enumerated sink/playback, RTC s2idle `success=2 fail=0`
   with post-resume cue rc=0. Overlay changes are baked into current
   `91607fc7...` image; booted and validated live 2026-12-29. Pinctrl `aud_gpio_i2s3_off` DT fix
   (#30: `bias-pull-down = <MTK_PUPD_SET_R1R0_10>` with DT comment) is
   compiled into `91607fc7...`; runtime confirmation (no `Invalid pull
   argument`/`POST_PMD` warning) booted and validated live 2026-12-29. Logs
   `arch-navi/logs/audio-validation-20261228/dp-audio-*`.
2. **Current image `91607fc7...` runtime checks:** #31 external hardware-cursor
   fix **validated live 2026-12-29** (no bottom band/right-edge stretch; trace
   shows internal `crtc-0` CMDQ event `0x57`, external `crtc-4` event `0x58`).
   Autonomous checks 2026-12-29 (`arch-navi/logs/autonomous-20261229/`):
   3/3 RTC s2idle cycles `success=3 fail=0`; HDMI cue rc=0 with no
   pinctrl/ASoC warnings; `vulkaninfo` + `vkcube --c 180` rc=0; no SMMU
   faults; clamshell 4 lid cycles (eDP disabled, DP active) clean except
   known cosmetic `vblank wait timed out on crtc 0` on internal disable, 0
   failed units. No audible monitor-jack confirmation in that run (monitor
   has no built-in audio); earlier audible DP check remains baked overlay
   evidence. Logs `arch-navi/logs/display-artifact-20261229/`.
3. **Optional audio/BT re-validation + soak:** live-validated `91607fc7...` carries
   the same audio/BT config but Bluetooth pairing resets on reflash;
   re-pair/re-test if desired. 3/3 RTC s2idle cycles passed 2026-12-29; longer
   speaker thermal soak and audio s2idle soak remain optional; final audio
   sign-off after optional soak.
4. **Internal UFS rootfs/boot migration** (largest structural item):
   read-only inventory + staged plan done (`UFS_MIGRATION_PLAN.md`); no UFS
   writes performed. Keep recovery USB; never modify firmware/SPI/GBB/VPD.
5. **Update/rollback workflow:** kernel release/baseline/commit/diff metadata
   is now parameterized (`arch-navi/kernel/kernel-{baseline,release}`,
   `refresh-kernel-metadata.sh`); `update-usb-kernel.sh` supports backed-up
   KernelA/B + bootpart update/rollback, verified against an image copy only
   (not live USB hardware). Design/back-up matrix in
   `UPDATE_ROLLBACK_PLAN.md`. Pacman handles userspace; watch UCM/firmware
   ownership.
6. **Optional follow-ups:** HEVC hardware encode (`cores=0 dpb=0`; do not
   use), Discover no-backend startup log, UVC `/dev/videoN` numbering,
   cosmetic `vblank wait timed out on crtc 0` in clamshell/lid-close,
   `pam_lastlog2` lock, VP9/AV1/GStreamer MM21 caveat, portal warnings, lower
   s2idle power. **Battery KCM/CLI:** built into previous live-validated `0d9f019d...` image
   (no passwordless sudo: status via `power`-group udev read, Apply via
   `pkexec`; MIT metadata removed; Debian reference frozen). Live-validated
   2026-12-31: `/dev/cros_ec` `root:power 0640`, unprivileged
   `navi-battery-status --json` EC/config 78/82, polkit dialog + `pkexec`
   successfully applied disable then enable 78/82, config root:root 0644,
   service active, 0 failed units, no MIT metadata. Next rebuild should
   include the `navi-smoke` audio guardrail fix (old 160/60 → approved
   231/127).
7. **When 7.4-based staging appears:** drop #04/#10/#11, rebase/recheck #08,
   recheck/drop #29 when upstream handles EXDMA layer runtime PM/shared
   LARBs, and recheck/drop #30 if upstream Rauru DT/pinctrl handles R1/R0 bias;
   regenerate patch series/manifests; keep 31 commits/config sync if still
   needed.

## Constraints / gotchas

- **Audio:** never raise ceilings without explicit user approval. Approved:
  Speaker Digital Volume 231 (-6 dB), DAC1 127 (0 dB), CBJ Boost 28, STO1 ADC
  24, software default 0.40; stock PipeWire cubic curve, no extra clamp
  service. Keep outputs muted/off at boot and safe-defaults fallback when
  VPD/cache missing. Headphone path has no DSP protection (only internal
  speakers have TAS2563 DSP).
- **Kernel:** prefer DT/enablement over source patches; tell user before
  kernel patches; one logical change per commit; document every patch for
  unwinding. Keep kernel tree clean and `check-kernel.sh`,
  `check-navi-config.sh`, `check-docs.sh` passing.
- **Never write internal ChromeOS storage** (`/dev/sda*`) without a plan;
  never modify firmware/SPI/GBB/VPD; keep ChromeOS recovery USB.
- **Arch rootfs changes** go through `arch-navi/overlay/` +
  `build-arch-image.sh`, not live SSH. Flash with
  `arch-navi/tools/flash-navi-arch-image.sh /dev/sdX`, verify with
  `verify-navi-arch-usb.sh`.
- **Personal image contains unit secrets** (WiFi PSK, SSH key, default
  passwords); do not distribute. Use `NAVI_GENERIC=1`/`--generic` for
  sanitized rebuilds.
- **Local-only assets are gitignored and absent from repo history:** firmware
  blobs (`arch-navi/firmware/`, Debian reference `files/lib/firmware/`),
  `arch-navi/boot/image-src/bootloader.bin`, and the compiled
  `navi-input-actions` helper (plus `overlay/private/` keys/PSK). Restore/supply
  them locally before builds; see `.env.example` and `arch-navi/README.md`.
  Preflight/build depend on these local files even though git status is clean.
- **Public repo support policy:** this is an unofficial project; issues go to
  this repository only, never to Collabora/Google/Lenovo/MediaTek/upstream
  maintainers. Keep `../README.md`/`../SUPPORT.md` banners and issue templates.
- **DTB changes require cold boot/flash**; kexec ignores userspace `--dtb`
  and `kexec_load -c` hangs without `CONFIG_PROC_KCORE`.
- **Live SSH edits are not reproducible**; put changes in overlay/provisioning
  and rebuild.
