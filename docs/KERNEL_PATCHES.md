# Navi kernel patch policy and logical patch inventory

## Policy (decided 2026-12-22; updated 2026-12-28 for upstream tracking/checks)

We are **not attempting to upstream** Navi bring-up changes right now. Every
kernel/DTS change is a **local logical patch** that must be kept in git and
revisited whenever the kernel baseline changes or an equivalent upstream fix
appears.

### How future changes must be done

1. **One logical change per commit.** Work on local branch `audio_bringup`
   (based on `navi-wip80`) or the current Navi branch based on the upstream
   baseline. Never mix independent fixes in one commit. Keep temporary
   workarounds (e.g. the OUTPROC FME underflow IRQ, MFG always-on workaround) as
   their own commits so they can be dropped independently.
2. **Keep the git history clean.** Commit each logical patch with a clear
   subject and reason; do not leave Navi changes as an uncommitted tree diff.
   The branch tree is the authoritative source.
3. **Regenerate the split patch series after commits.**
   `git format-patch --no-signature -o work/patch-series-<tag> <base>..HEAD`
   (and keep `arch-navi/kernel/patch-series-audio_bringup/` in sync).
   Update `00-README.md`, `arch-navi/kernel/UPSTREAM_STATUS.md`, and the table
   below with the new patch and exact upstream-supersession check. Run
   `arch-navi/tools/check-kernel.sh` (checks branch/commit count/diff hash,
   config manifest, patch content ignoring trailing git signature, and
   `UPSTREAM_STATUS.md` row count). Kernel baseline/release metadata lives in
   `arch-navi/kernel/kernel-baseline` and `kernel-release`; run
   `arch-navi/tools/refresh-kernel-metadata.sh` after rebasing/commit changes.
   `arch-navi/tools/update-usb-kernel.sh` handles backed-up KernelA/B + bootpart
   updates/rollback (image-copy verified; not yet live-USB tested).
4. **Build Debian fallback images through `work/build-navi-image.sh <tag>`;
   build Arch images with `arch-navi/arch-rootfs/build-arch-image.sh`.**
   Debian manifests record the full source diff relative to `git_base_ref` in
   `work/builds/<tag>/kernel-source.patch` plus hashes/`git_head`. Arch builds
   assert all 102 Navi-required config symbols are built-in `=y` via
   `arch-navi/tools/check-navi-config.sh` (no module tree is shipped; config-only
   enablements include UVC/`CROS_EC_CHARDEV` and, from 2026-12-28,
   `CONFIG_BT_RFCOMM=y` + `CONFIG_INPUT_UINPUT=y`) and write
   `arch-navi/arch-rootfs/navi-arch-manifest.env`.
5. **On a kernel update, unwind logical commits one by one.** Check whether an
   equivalent official/mainline/mediatek fix landed for each patch
   (`git log <oldbase>..<newbase> -- <paths>` / `git log -S<symbol>`). Drop or
   revert commits whose upstream equivalent landed, rebase the rest onto the
   new baseline, retest affected features, rebuild, and regenerate the patch
   series/manifest/docs. Do not treat the monolithic diff as the source of
   truth; the logical git commits and split patches are the units of review
   and removal.

## Current state (audio_bringup, 2026-12-29)

- Baseline: `origin/wip/mtk/mtk-staging`
  `f767ef494187f094c484e73756e1e54b49d86a6d`, kernel
  `7.3.0-rc5-next-20260928+`.
- Active local branch: **`audio_bringup`** in `linux-mtk-wip`, **31 logical
  commits** based on the baseline, clean at
  `7b069dbfe45c6f61ff85f08cb940c35177d8286d`; working tree clean.
  `wip-mtk-staging` remains the baseline branch at `f767ef494187`;
  `navi-wip80` remains at `4979ca11438f` (first 21 commits).
- Source delta: **33 files** = 29 C/header/Makefile/Kconfig + 4 DTS;
  full diff sha256
  `1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`
  (synced to `work/builds/wip95/kernel-source.patch`; wip95 image payloads
  remain built from parent 27-commit `2536fc4603c5` / old diff
  `5f815cb94ec9...`).
- Split patch series: `work/patch-series-audio_bringup/` — 31 `git format-patch`
  files + `00-README.md`. Previous 21-patch series for `navi-wip80`:
  `work/patch-series-wip80/` (verified by applying to a clean baseline worktree);
  previous 11-patch split archived at `work/archive/patch-series-wip80-11/`.
- Note: the `work/builds/wip80/` manifest was generated before the first 21
  logical commits existed, so its `git_head` is baseline `f767...`; its full
  source diff sha matches `navi-wip80` exactly. Audio/media builds wip85–wip91
  record the `audio_bringup` branch HEAD and `git_base_ref`.
- Current kernel image build (same kernel in USB recovery image
  `424c0400...` and current internal-UFS install from live image
  `49ab77b7...`): **Arch image `424c0400...`** built 2026-12-31 UTC with
  kernel build #60 / 31 commits: Image rebuilt with #31 lazy CMDQ slot
  allocation, plus #28 VCP fix, #29 EXDMA runtime PM, #30 Rauru I2S3 off-state
  bias fix (DTBs unchanged), config-only `CONFIG_BT_RFCOMM=y` /
  `CONFIG_INPUT_UINPUT=y` (102 built-ins), baked DP/ANX7625 audio UCM +
  WirePlumber `S24_32LE` overlay, Vulkan packages, battery KCM/CLI, and
  fingerprint stack (`fprintd` + local `libfprint-crfpmoc`; crfpmoc driver
  uses DT #27 `/dev/cros_fp` with no kernel C patch) + SDDM login PAM with
  trailing `pam_permit.so` fix; offline preflight passed and **live-validated
  2026-12-31** (SDDM password/fingerprint login, KDE enrollment, KScreenLocker
  unlock). Previous `e480f9e3...` live-validated 2026-12-31 (KDE fingerprint
  enrollment + verify-match + KScreenLocker unlock); `0d9f019d...` live-validated
  2026-12-31 (battery KCM/CLI); fingerprint CLI enroll + MATCH prototyped
  live 2026-12-31 using temporary driver examples. Validation: `e33431b0...` (kernel #58/29; display #29 +
  DP audio audible/unplug-replug/post-s2idle) archived in
  `work/archive/navi-arch-e33431b0/`; `83ef5209...` (kernel #58/30; booted
  2026-12-29 cleanly, #30 pinctrl boot warning absent, Vulkan `vulkaninfo` sees
  Mali-G925/panvk; exposed external cursor artifact fixed by #31) archived in
  `work/archive/navi-arch-83ef5209/`; previous `20d71ad5...` (DP audio overlay
  before DTB #30) archived in `work/archive/navi-arch-20d71ad5/`;
  `95227762...` (DP audio + DTB #30 before Vulkan bake) archived in
  `work/archive/navi-arch-95227762/`; earlier `9ca0e2fa...` (kernel build
  #57/#28, audio/BT/Vulkan validation) archived in
  `work/archive/navi-arch-9ca0e2fa/`; `cd3816a6...` archived in
  `work/archive/navi-arch-cd3816a6/`;
  Debian
  **wip95** remains the validated fallback built from 27-commit parent
  `2536fc4603c5` / old diff `5f815cb9...` (same kernel as wip93 for media/
  audio; refreshed rootfs base adds battery service 78/82, media tools, VCP
  rootfs firmware, and greetd/tuigreet/Xwayland desktop login; **full-flash
  validated 2026-12-26**; logs `work/logs-wip95-fullflash-validation/`; wip94
  superseded before flashing). Previous wip93
  full-flash validated 2026-12-26 (boot/VPD cache/camera/media/EC/fingerprint/
  s2idle; logs `work/logs-wip93-fresh-validation/`; audio playback gate
  deferred).
  Camera UVC capture works; fingerprint MCU detected with raw `/dev/cros_fp`
  (no enrolment driver; left raw-only for now); EC clear ALS works with no
  kernel patch (RGB IIO left unexposed for now; raw via `/dev/cros_ec`; future
  vendor backport optional). EC `EC_CMD_CHARGE_CONTROL` v3 raw sustainer works
  (left 80/80; userspace boot service implemented/tested in provisioning, see
  `BATTERY_CHARGE_LIMIT.md`; no kernel patch — mainline `cros_charge-control`
  is ACPI-only).
  Media open issue: HEVC hardware encode fails with this VCP firmware; VCP
  suspend timeout warnings are fixed by commit #28 (included in current image
  `91607fc7...` / kernel builds #57/#58 and validated warning-free on
  `cd3816a6...` and #56/#57/#58 boots).
- Display hardware-cursor unplug fix: commit #29 keeps each EXDMA layer device
  runtime-resumed in `mtk_exdma_clk_enable()` / released in
  `mtk_exdma_clk_disable()`, so shared SMI LARBs (e.g. LARB21 shared by cursor
  `ovl0_exdma5` and external `ovl0_exdma8`) stay active while the CRTC is
  active; validated on Arch image `e33431b0...` (kernel #58) and `83ef5209...`
  with hardware cursor and external monitor plug/unplug.

Breakdown by category:
- 10 display/vdisp commits (DVO, OVLSYS, MMSYS DLI1, POSTMASK, CCORR, GAMMA,
  OUTPROC mode/trigger, temporary OUTPROC FME_UND, VDISP IRQ merge, EXDMA
  layer runtime PM #29)
- 3 DRM/CRTC commits (DDP path ret init, CRTC route backports, suspend vblank skip)
- MT6373 OCP IRQ, cros_ec S0ix, PCIe resume reset, SPMI/PMIC wake propagation
- MFG pmdomain always-on workaround
- Elan 150 ms power-up delay
- MCUPM handshake driver + Kconfig/Makefile + `mt8196.dtsi` node
- Rauru DSC relay DTS fix
- Rauru I2S3 off-state pull bias fix (#30; pre-existing R1R0 DT bug)
- Lazy CMDQ mbox/stream-done event allocation on CRTC enable (#31; external
  hardware-cursor cursor-plane artifact fix)
- Navi board DTSI bring-up
- Audio bring-up (2: Navi audio DT, machine-driver dead pin-switch cleanup)
- Media enablement/fixes (3: Navi JPEG/vcodec DT enablement; release VCP
  feature on last close; cache VCP decoder capability query)
- Fingerprint MCU DT enablement on Navi SKU5 (1: enable `spi5`/`cros_ec_fp`;
  mainline raw chardev works, biometric driver/userspace not present)
- VCP suspend/resume status register offset fix (#28)

Related non-kernel cleanup in wip78–wip91:
- Disabled `CONFIG_OPTEE`/`CONFIG_OPTEE_INSECURE_LOAD_IMAGE` and `CONFIG_I2C_GPIO`;
  removed `optee/tee.bin`.
- Replaced debug initrd with minimal mount/switch_root initramfs (~3.3 MB after VCP firmware; was ~2.9 MB); Debian
  reference provisioning was captured in a base image (pruned 2026-12-31) with
  source retained in `work/rootfs-provision/`.
- Removed `systemd.mask=suspend.target`; logind lid/suspend policy installed;
  journal capped 100M.
- Removed Elan trackpad `wakeup-source` (lid-closed touch reports were aborting
  suspend); lid-open/EC/keyboard/RTC/PMIC wake remain; Goodix digitizer powers
  down in suspend.
- Synced MT7925 WiFi/BT firmware between initrd and rootfs (provisioning
  payload/base updated; wip81 image built); removed WMT timeout/USB-reset boot
  retries.
- Added post-flash rootfs expansion: host flash script grows partition 4;
  in-image `navi-grow-rootfs.service` expands btrfs on boot (wip82 built and
  live-validated on 28.9G USB stick).
- Baked Mesa 26.1.6 backports + `glmark2-es2-drm`/`glmark2-drm`/`kmscube`/
  `vulkan-tools` into the provisioning payload/base (wip83); headless GPU
  validated on live rootfs.
- Baked Sway/seatd/foot/grim/wayland-utils + `navi-sway-session` wrapper and
  `/etc/navi/sway.conf` into provisioning/base (wip84); removed old 512MB
  swapfile/fstab entry; minimal Sway session validated on eDP-1.
- Audio bring-up (wip85–wip88): enabled AFE, RT5682S + quad TAS2563, DMIC and
  ANX7625 audio in Navi DT using existing mainline machine/codec drivers (no
  driver code needed); extracted ChromeOS ROOT-A TAS2563 `tas2563RCA4.bin` +
  `tas2563_coef.bin` read-only and added them to initrd staging + provisioning
  payload; refreshed generic base snapshot in wip88; removed unused
  `Ext_Speaker_Amp` pin switch control from `mt8196-nau8825.c`. Speakers,
  headphones, DMIC, headset mic and audio suspend/resume validated with manual
  safe ALSA mixer routes/volumes. ChromeOS factory per-unit calibration found
  in read-only VPD (`dsm_calib_*`) and applied by
  `navi-audio-init.service` (generic wip88 base adds safe muted defaults + VPD
  calibration cache/status); wip89 adds PipeWire 1.4.2/WirePlumber 0.5.8 +
  Navi UCM2 (Speaker 4ch, Headphones, DMIC, headset mic) with fixed conservative
  hardware ceilings at that time (Speaker 160, DAC1 60; superseded by
  2026-12-28 ChromeOS-parity 231/127 + CBJ 28/STO1 24) and Sway `wpctl`
  volume/mute keys capped at 100%, tested live (no kernel changes). Logs
  `work/logs-wip87-audio/`, `work/logs-wip87-audio/chromeos-parity/`,
  `work/logs-wip88-fullflash-test/`, `work/logs-wip89-audio-userspace/`.
- Media acceleration bring-up (wip90–wip91): enabled existing MT8196
  JPEG/video-codec DT nodes on Navi; enabled VCP build config
  (`MTK_VCP_MBOX/IPC/RPROC`, `VIDEO_MEDIATEK_VCODEC_VCP`) and added ChromeOS
  `mediatek/mt8196/vcp.img` to initrd + provisioning payload; added Navi UCM
  media test tools (`v4l-utils`, `gstreamer1.0-tools`) to provisioning script.
  Live-validated JPEG encode/decode, H.264 encode/decode, H.265 decode; fixed
  VCP feature release/s2idle and cached VCP decode-capability query (commits
  25–26). Open: HEVC hardware encode fails with `invalid firmware buffer counts`
  (do not use; earlier attempt wedged VCP via watchdog); VCP suspend logs a
  non-fatal handshake timeout warning; GStreamer MM21 conversion caveat.
  Logs `work/logs-wip90-media/`.
- Audio/BT config-only enablement (2026-12-28, no kernel patch):
  `CONFIG_BT_RFCOMM=y` and `CONFIG_INPUT_UINPUT=y` (were `=m` with no module
  tree) so BlueZ can open HFP/HSP RFCOMM channels and create AVRCP uinput;
  included in live-validated Arch image `91607fc7...` and previous live-validated `0d9f019d...`
  (kernel build #60, 102 built-ins) and validated on `9ca0e2fa...`; DP audio overlay
  changes are rootfs-only (no kernel source change).
- Camera/fingerprint/EC bring-up (wip92–wip93): enabled built-in UVC
  (`CONFIG_USB_VIDEO_CLASS=y`) and `CONFIG_CROS_EC_CHARDEV=y` in build config
  (no git commit); UVC camera `30c9:00fa` captures 1280x720 MJPG / 640x480
  YUYV on `/dev/video5`; fingerprint MCU on SPI5 detected via DT commit #27,
  `/dev/cros_fp` raw EC chardev and FP_INFO v2 (ELAN/Nuvoton NPCX99FP), no
  in-kernel fingerprint driver/enrolment; EC motion inventory has only light
  sensor (type 4, IIO illuminance works) + RGB light sensor (type 8, raw EC
  data works, mainline IIO RGB support missing). Logs
  `work/logs-wip90-media/`.
- USB Gadget (MTU3) investigated and documented as **hardware-blocked/N/A on
  Navi** (external USB ports behind onboard Parade PS5511 hub on `ssusb0`;
  `ssusb1` is internal camera; no exposed direct DRD/role-switch port).

## Logical patch inventory (31 commits on `audio_bringup`)

| # | Commit subject / patch | Files | Why needed | Upstream supersession / drop check |
|---|---|---|---|---|
| 1 | `drm/mediatek: fix DVO HS/VS polarity and add SOF delay` | `mtk_dvo.c`, `mtk_dvo_regs.h` | DVO HS/VS bits and `INT_SOF_DLY=0xf` for RDMA prepare time | Check upstream DVO polarity/SOF delay; drop if equivalent; retest eDP |
| 2 | `drm/mediatek: fix OVLSYS crossbar mask and route EXDMA to DVO0` | `mtk_drm_systop.c` | OVLSYS `CB_CON` mask + EXDMA FIFO selection to DVO0 | Check upstream OVLSYS crossbar/EXDMA fixes; drop if equivalent; retest eDP |
| 3 | `soc: mediatek: route MT8196 DLI1 to splitter CB9` | `mt8196-mmsys.h` | DLI1 relay -> splitter CB9 route | Check upstream MT8196 route table; drop if matching |
| 4 | `drm/mediatek: use POSTMASK relay mode` | `mtk_ddp_comp.c` | POSTMASK relay-only config (no DRAM/BGCLR/DDREN) | Check upstream POSTMASK config; drop if equivalent |
| 5 | `drm/mediatek: bypass CCORR until CTM is programmed` | `mtk_disp_ccorr.c` | CCORR relay/bypass until CTM set | Check upstream CCORR bypass/relay; drop if equivalent |
| 6 | `drm/mediatek: default gamma to relay mode` | `mtk_disp_gamma.c` | Gamma relay mode when no LUT | Check upstream gamma relay; drop if equivalent |
| 7 | `drm/mediatek: configure OUTPROC mode and trigger` | `mtk_disp_outproc.c` | OUTPROC MODE/TRIG setup (8-bit, HG/HF clock, CRC) | Check upstream outproc config; drop if equivalent |
| 8 | `drm/mediatek: enable temporary OUTPROC FME underflow interrupt` | `mtk_disp_outproc.c` | **Temporary workaround:** `OVL_OUTPROC_FME_UND_INTEN` | Drop once normal outproc vblank works without it; keep separate from #7 |
| 9 | `irqchip: mtk-vdisp: enable AO module interrupt merge` | `irq-mtk-vdisp.c` | `VDISP_AO_MODULE_INT_MERGE` at probe/resume | Check upstream vdisp merge; drop if equivalent |
| 10 | `drm/mediatek: initialize ret in DDP path builder` | `mtk_drm_drv.c` | `ret = 0` initialization in `mtk_drm_of_ddp_path_build` | Check target kernel; drop if upstream fixed |
| 11 | `drm/mediatek: backport CRTC route and destroy fixes` | `mtk_crtc.c` | Per-CRTC `mmsys_priv`, NULL-route destroy skip, route reprogram on enable, create assignment | Check upstream CRTC route fixes; drop if equivalent |
| 12 | `drm/mediatek: skip vblank wait during system suspend` | `mtk_crtc.c` | Skip `drm_crtc_wait_one_vblank()` during system suspend | Check upstream suspend-safe vblank handling; drop if equivalent; retest suspend |
| 13 | `regulator: mt6373: request and unmask rail OCP IRQs` | `mt6373-regulator.c` | Request/unmask real rail OCP IRQs, skip VMCH EINT, fix `vrfio18-aif` hwirq 21 | Check upstream MT6373 OCP IRQ/hwirq fix; drop if equivalent; retest touchscreen |
| 14 | `platform/chrome: cros_ec: send S0ix host-sleep events for s2idle` | `cros_ec.c` | Select S0ix host-sleep events for `PM_SUSPEND_TO_IDLE` even ACPI=n | Check upstream cros_ec s2idle S0ix handling; drop if equivalent; verify no EC timeout |
| 15 | `PCI: mediatek-gen3: avoid asserting PHY resets on resume` | `pcie-mediatek-gen3.c` | Avoid re-asserting PHY resets on resume | Check upstream Gen3 resume reset handling; drop if equivalent |
| 16 | `mfd: mtk-spmi-pmic: propagate child wakeup to SPMI parent` | `mtk-spmi-pmic.c` | Forward child `irq_set_wake` to SPMI parent + `device_init_wakeup` | Check upstream hierarchical PMIC wake; drop if equivalent; verify RTC wake |
| 17 | `pmdomain: mediatek: keep MFG GPUEB powered across suspend` | `mtk-mfg-pmdomain.c` | **Local workaround:** `GENPD_FLAG_ALWAYS_ON` avoids noirq mailbox IPI `-ETIMEDOUT`; domain stays on in sleep | Replace/drop only when proper non-noirq GPUEB suspend/resume lands; verify repeated suspend/soak and remeasure ~1.4 W draw |
| 18 | `Input: elan_i2c: wait 150 ms for controller power-up before probe` | `elan_i2c_core.c` | 150 ms VCC power-up delay before I2C address probe | Replace with upstream supply/reset/DT sequencing if available; cold boot probe test |
| 19 | `soc: mediatek: add MCUPM handshake driver and MT8196 node` | `soc/mediatek/Kconfig`, `Makefile`, `mtk-mcupm-init.c`, `mt8196.dtsi` | MCUPM alive ping + correct timesync slots -> `TASK_STA=3`; required for TF-A CPU_SUSPEND | Adopt official MT8196 MCUPM driver/DT if lands; verify alive/timesync slot order and `TASK_STA=3`; keep DT-derived TCM/no-IRQ shape |
| 20 | `arm64: dts: mediatek: fix MT8196 Rauru DSC1 relay route` | `mt8196-rauru.dtsi` | DSC1 relay route fix | Drop if upstream Rauru relay routing matches |
| 21 | `arm64: dts: mediatek: add Navi board support` | `mt8196-rauru-navi.dtsi` | Navi board DT: eDP panel, ANX7625, Elan/Goodix, backlight, PMIC always-on rails, GPU/UFS rails, audio disabled, no fake HDMI/GMAC/SD, trackpad wakeup-source omitted | Superseded wholesale by official Navi DT; diff and keep only hardware-proven local deltas; validate display/input/suspend |
| 22 | `arm64: dts: mediatek: enable audio on Navi` | `mt8196-rauru-navi.dtsi` | Enable AFE, RT5682S on i2c3 + supplies, quad TAS2563 on i2c3, DMIC, ANX7625 audio-enable, `mediatek,mt8196-rt5682s-sound` card with AFE-only path (`mediatek,adsp` deleted); manual safe mixer state required | Drop when official Navi audio DT lands; keep hardware-proven rails/reset/IRQ; validate speakers/headphones/DMIC/headset mic/suspend |
| 23 | `ASoC: mediatek: mt8196: drop unused Ext_Speaker_Amp pin switch` | `mt8196-nau8825.c` | Remove bogus `SOC_DAPM_PIN_SWITCH("Ext_Speaker_Amp")` (no such widget) that logged DAPM unknown pin and rejected mixer writes | Drop if upstream removes it or replaces with a real speaker-amp control |
| 24 | `arm64: dts: mediatek: enable JPEG and video codecs on Navi` | `mt8196-rauru-navi.dtsi` | Enable existing `jpeg_encoder`/`jpeg_decoder`/`vdec`/`venc` nodes on Navi (all SKUs) | Drop when upstream Navi DT enables the same nodes; validate V4L2 codec probes and GStreamer JPEG/H.264/H.265 tests; requires VCP firmware/config |
| 25 | `media: mediatek: vcodec: release VCP feature on last close` | `common/mtk_vcodec_fw.c`, `mtk_vcodec_fw.h`, `mtk_vcodec_fw_vcp.c`, `decoder/mtk_vcodec_dec_drv.c`, `encoder/mtk_vcodec_enc_drv.c` | Add VCP-only idle release on last decoder/encoder close (and encoder open failure), make VCP release idempotent; fixes `Feature 1 still active` / genpd suspend failure | Drop if upstream vcodec VCP lifecycle handles idle release/suspend; verify s2idle after codec open/close |
| 26 | `media: mediatek: vcodec: cache VCP decoder capability query` | `common/mtk_vcodec_fw_vcp.c`, `mtk_vcodec_fw_vcp.h` | Query `AP_IPIMSG_DEC_QUERY_CAP` once per VCP device, cache 8K result (0 on timeout), avoiding 1 s timeout/warning on every open | Drop if firmware answers query or upstream removes/caches query; verify decoder open/close and 8K capability behavior |
| 27 | `arm64: dts: mediatek: enable fingerprint MCU on Navi SKU5` | `mt8196-rauru-navi-sku5.dts` | Enable `spi5`/`cros_ec_fp` on SKU5 with vendor 40 ns CS setup delay; detects Fingerprint MCU and exposes `/dev/cros_fp` raw chardev | Drop when upstream SKU5 DT enables fingerprint node (or if extension not desired); no in-kernel `cros_fp`/biometric driver yet; verify raw FP commands only |
| 28 | `remoteproc: mediatek: vcp: fix suspend/resume status register offsets` | `drivers/remoteproc/mtk_vcp_common.h` | Correct cfg-sec status offsets (`R_GPR2_SEC` 0x0008→0x0028, `R_GPR3_SEC` 0x000C→0x002C) to match MT8196 layout; eliminates 100 ms suspend handshake timeout and core-stop warnings | Drop when upstream fixes offsets; verify no `vcp suspend timeout`/core-stop warnings after s2idle |
| 29 | `drm/mediatek: keep EXDMA device runtime-resumed while active` | `drivers/gpu/drm/mediatek/mtk_disp_exdma.c` | Runtime-resume each EXDMA layer device in `mtk_exdma_clk_enable()` and release in `mtk_exdma_clk_disable()`, keeping its SMI LARB supplier active for the CRTC lifetime; fixes hardware-cursor corruption/SMMU faults when external monitor sharing a LARB is unplugged | Drop when upstream runtime-resumes all EXDMA layer devices/shared LARBs; validate hardware cursor + external monitor unplug |
| 30 | `arm64: dts: mediatek: fix MT8196 Rauru I2S3 off-state bias` | `mt8196-rauru.dtsi` | Pre-existing Rauru base DT bug: GPIO226/227/229 are PUPD/R1R0-type pins; bare `bias-pull-down` passes generic arg 1 (not a valid MTK R1/R0 code), so I2S3 off-state transition fails with -22 and pins stay active after playback. Use explicit `MTK_PUPD_SET_R1R0_10` with explanatory DT comment | Drop when upstream Rauru DT uses a valid R1/R0 bias code or pinctrl maps generic bias-pull-down on R1R0 pins; verify no `Invalid pull argument`/`POST_PMD: I2S3_PIN event failed` after audio playback |
| 31 | `drm/mediatek: allocate CMDQ slot lazily on CRTC enable` | `mtk_crtc.c` | Allocate mbox channel and stream-done event only when a CRTC is first enabled, so unused output paths do not consume the mutex's CMDQ slots; active external CRTC previously fell back to unsynchronized CPU register writes from the outproc IRQ, causing external-only hardware-cursor bottom-band/right-stretch corruption | Drop when upstream allocates CMDQ resources per active stream or creates CRTCs only for active outputs; verify external monitor hardware cursor (no band/stretch) and internal eDP |

## Patch files / references

- Local git branch: `audio_bringup` in `linux-mtk-wip` (31 commits at
  `7b069dbfe45c6f61ff85f08cb940c35177d8286d`; baseline
  `f767ef494187f094c484e73756e1e54b49d86a6d`; tree clean); `navi-wip80`
  retains the first 21 commits at `4979ca11438f`
- `work/builds/wip95/kernel-source.patch` — current 31-commit full diff relative
  to baseline (sha256
  `1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`);
  wip95 image artifacts remain built from parent 27-commit diff
  `5f815cb94ec948766d4ed7c17c1922f8822c06815a356e639bfed58f22392854`
  (also in `work/builds/wip93/kernel-source.patch`)
- `work/builds/wip91/kernel-source.patch` — media/audio diff before SKU5
  fingerprint DT (sha256
  `4545812acb8512b14898e10e657d2e2c4685e597971a8a87c58b255f1a61720a`)
- `work/builds/wip87/kernel-source.patch` — earlier audio-capable diff (sha256
  `5a5fb7bdd25c082fbeb0288bc451117af9120a1c53060d1b579ea129b046fd81`)
- `work/builds/wip80/kernel-source.patch` — earlier wip80 diff (sha256
  `bf7c634ac86ba3ead4dbd988d19532b87ab5f31e936f3c4844553fb5968b84ad`)
- `work/patch-series-audio_bringup/` — 31 generated patches + `00-README.md`
  (mirror: `arch-navi/kernel/patch-series-audio_bringup/`; standalone self-
  contained kernel clone: `arch-navi/kernel/linux-mtk-wip/`)
- `work/patch-series-wip80/` — 21 generated patches + `00-README.md`
- `work/archive/patch-series-wip80-11/` — previous coarser 11-patch split
- Historical standalone patches in `work/wip37-…`, `work/wip44-…`,
  `work/wip45-…`, `work/wip54-…`, etc. (keep for history; current logical
  commits are authoritative)
- `work/builds/wip80/manifest.txt` — earlier full-flash-validated image manifest
- `work/builds/wip81/manifest.txt` — image with synced MT7925 firmware in
  updated rootfs base
- `work/builds/wip82/manifest.txt` — image with synced firmware + rootfs
  auto-grow service
- `work/builds/wip84/manifest.txt` — previous full-flash-validated image adding
  Sway/seatd/foot/grim/wayland-utils + `navi-sway-session`/`/etc/navi/sway.conf`
  to base (same kernel/initrd as wip83; swapfile removed; logs
  `work/logs-wip84-fullflash-test/`)
- `work/builds/wip85/manifest.txt`, `wip86`, `wip87` — audio bring-up builds
- `work/builds/wip88/manifest.txt` — previous full-flash-validated image (same
  kernel/initrd as wip87 + refreshed generic rootfs base with safe-default/VPD
  audio boot service; first boot `source=chromeos-vpd`, second boot
  `source=cache`, speaker+DMIC audio/s2idle validated; logs
  `work/logs-wip88-fullflash-test/`)
- `work/builds/wip89/manifest.txt` — audio userspace build (same kernel/initrd +
  generic base with PipeWire/WirePlumber + Navi UCM2 + fixed hardware ceilings/
  Sway volume keys; live-tested; superseded by later full-flash-validated builds; logs
  `work/logs-wip89-audio-userspace/`)
- `work/builds/wip90/manifest.txt` — media DT/config/firmware enablement build
  (live boot-tested; logs `work/logs-wip90-media/`)
- `work/builds/wip91/manifest.txt` — media fixes build; live kernel-partition
  boot/suspend/codec tested; superseded by later full-flash-validated builds; logs `work/logs-wip90-media/`
- `work/builds/wip92/manifest.txt` — adds built-in UVC/cros_ec chardev config;
  camera capture live-tested; superseded by later full-flash-validated builds
- `work/builds/wip93/manifest.txt` — historical build: adds SKU5 fingerprint MCU
  DT; camera/fingerprint MCU/EC light/charge sustainer validated; full-flash
  validated 2026-12-26 (`work/logs-wip93-fresh-validation/`)
- `work/builds/wip83/manifest.txt` — earlier full-flash-validated image with
  synced firmware + auto-grow + Mesa 26.1.6 backports/test tools in base
- `work/rootfs-provision/` — rootfs provisioning script/payload
- `work/logs-wip80-lid-test/` — lid-close suspend/wake notes and logs
- `work/logs-wip82-sway-test/` — minimal Sway/Wayland validation logs/screenshot

## Upstream checks to perform on kernel update

- Display/vdisp commits 1–12 and #29: inspect mainline/linux-next/mediatek
  MT8196 DVO/OVLSYS/MMSYS/POSTMASK/CCORR/GAMMA/OUTPROC/VDISP/DRM/CRTC changes;
  drop each logical commit whose equivalent landed. Always drop temporary
  commit #8 if normal outproc works without it. Drop #29 when upstream
  runtime-resumes all EXDMA layer devices / keeps shared SMI LARBs active.
- When 7.4-based Collabora staging appears, expected stale items are
  #04/#10/#11 (drop), #08 (rebase/recheck), #29 (recheck/drop once upstream
  handles layer EXDMA runtime PM), #30 (recheck Rauru DT R1/R0 bias) and #31
  (recheck CMDQ slot allocation for multi-path MT8196); keep config sync at 31
  commits unless obsoleted.
- MT6373 OCP IRQ (#13), cros_ec S0ix (#14), PCIe resume reset (#15), SPMI/PMIC
  wake (#16): check official fixes; keep only rebased local versions if absent.
- MFG pmdomain (#17): check for proper non-noirq GPUEB suspend/resume; replace
  workaround and remeasure sleep power.
- MCUPM (#19): check for official MT8196 MCUPM driver/node; confirm handshake
  slots/`TASK_STA=3` before removing local driver/DT.
- Elan (#18): replace local delay with upstream sequencing/property if it
  appears.
- Board/Rauru DT (#20–22, #30): check official Navi/Rauru DT; drop duplicate
  nodes but never drop hardware-proven PMIC/panel/input/ANX/audio fixes blindly.
  Drop #30 when upstream Rauru DT/pinctrl handles R1/R0 bias on pins 226/227/229.
- Media (#24–#26): drop DT #24 when official Navi DT enables image/video codec
  nodes; drop #25 if upstream vcodec properly releases VCP features on idle;
  drop #26 when firmware answers query or driver removes/caches it. VCP
  register-offset fix (#28) drops once upstream corrects the offsets. Fingerprint
  DT (#27) is SKU5-only enablement; drop if upstream SKU5 DT enables it or if
  the unsupported sensor should not be advertised. No kernel C patch has been
  added for fingerprint (now handled in userspace via fprintd + local
  libfprint-crfpmoc, not a kernel C driver) or EC RGB IIO (left raw-only/unexposed)
  for now (future optional backports documented in `REMAINING_WORK.md`). Keep
  blocking open issue: HEVC encode does not work with this `vcp.img` firmware
  (`cores=0 dpb=0`; earlier attempt caused VCP watchdog). Deferred 2027-01-01 —
  re-test only after future kernel/firmware updates (Linux v7.4 mainline lacks
  MT8196 VCP encoder support; staging unchanged). VCP suspend timeout
  warnings are fixed by kernel #28 (included in current image #60).
- Audio (#22): drop when official Navi RT5682S/TAS2563/DMIC audio DT lands;
  retire #23 when upstream machine driver removes the stray `Ext_Speaker_Amp`
  control. Keep the firmware requirement (TAS2563 RCA4/coef) and safe audio
  boot/VPD calibration method (factory per-unit `dsm_calib_*` in read-only VPD,
  cached/applied by `navi-audio-init.service`, status via `navi-audio-status`)
  in mind when rebasing.
- USB Gadget (MTU3): documented hardware-blocked/N/A on Navi (external ports
  behind onboard PS5511 hub on `ssusb0`; `ssusb1` internal camera); no local
  gadget DT work unless a direct DRD port is confirmed.
