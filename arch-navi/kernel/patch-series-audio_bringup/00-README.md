# Navi audio_bringup logical patch series

Authoritative source is the local git branch `audio_bringup` in
`linux-mtk-wip`: **31 logical commits** based on baseline
`f767ef494187f094c484e73756e1e54b49d86a6d` (`origin/wip/mtk/mtk-staging`).
The branch tree is the navi-wip80 source delta plus the audio bring-up commits
the MT8196 media enablement/fixes, Navi SKU5 fingerprint MCU DT enablement, and the VCP suspend/resume register-offset fix
(full diff sha256
`1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564`).
These files were generated with `git format-patch --no-signature`; apply them
with `git am` (or use the branch directly). They are documentation/rebase
units; the git branch is authoritative and the build manifest full diff is
`work/builds/wip95/kernel-source.patch`.

Each commit is intentionally small and independently droppable when an
equivalent upstream fix lands. Temporary workarounds are separate commits.

| # | Commit | Patch file | Files | Purpose / upstream drop check |
|---|---|---|---|---|
| 1 | `03bad9161c35` drm/mediatek: fix DVO HS/VS polarity and add SOF delay | `0001-drm-mediatek-fix-DVO-HS-VS-polarity-and-add-SOF-dela.patch` | drivers/gpu/drm/mediatek/mtk_dvo.c, mtk_dvo_regs.h | DVO HS/VS polarity fix + INT_SOF_DLY=0xf for RDMA prepare time; Drop if upstream DVO timing/polarity/INT_SOF_DLY matches; validate internal eDP |
| 2 | `d7dc2868396f` drm/mediatek: fix OVLSYS crossbar mask and route EXDMA to DVO0 | `0002-drm-mediatek-fix-OVLSYS-crossbar-mask-and-route-EXDM.patch` | drivers/gpu/drm/mediatek/mtk_drm_systop.c | OVLSYS CB_CON mask fix + EXDMA FIFO routing to DVO0; Drop if upstream OVLSYS crossbar/EXDMA fixes match; validate eDP |
| 3 | `5b05e2fdc252` soc: mediatek: route MT8196 DLI1 to splitter CB9 | `0003-soc-mediatek-route-MT8196-DLI1-to-splitter-CB9.patch` | drivers/soc/mediatek/mt8196-mmsys.h | Route DLI1 relay to splitter CB9; Drop if upstream MT8196 route table matches; validate eDP |
| 4 | `d87f1af40e34` drm/mediatek: use POSTMASK relay mode | `0004-drm-mediatek-use-POSTMASK-relay-mode.patch` | drivers/gpu/drm/mediatek/mtk_ddp_comp.c | POSTMASK relay mode only (no DRAM/BGCLR/DDREN); Drop if upstream POSTMASK config matches; validate eDP |
| 5 | `222a659ba16c` drm/mediatek: bypass CCORR until CTM is programmed | `0005-drm-mediatek-bypass-CCORR-until-CTM-is-programmed.patch` | drivers/gpu/drm/mediatek/mtk_disp_ccorr.c | CCORR relay mode until CTM programmed; Drop if upstream CCORR bypass/relay matches; validate eDP |
| 6 | `8ca0e50c01e5` drm/mediatek: default gamma to relay mode | `0006-drm-mediatek-default-gamma-to-relay-mode.patch` | drivers/gpu/drm/mediatek/mtk_disp_gamma.c | Gamma relay mode when no LUT; Drop if upstream gamma relay matches; validate eDP |
| 7 | `23e9ab4038f6` drm/mediatek: configure OUTPROC mode and trigger | `0007-drm-mediatek-configure-OUTPROC-mode-and-trigger.patch` | drivers/gpu/drm/mediatek/mtk_disp_outproc.c | OUTPROC MODE/TRIG register setup (8-bit + HG/HF clock on + CRC); Drop if upstream outproc setup matches; validate eDP |
| 8 | `7822a292b290` drm/mediatek: enable temporary OUTPROC FME underflow interrupt | `0008-drm-mediatek-enable-temporary-OUTPROC-FME-underflow-.patch` | drivers/gpu/drm/mediatek/mtk_disp_outproc.c | TEMP: enable OVL_OUTPROC_FME_UND_INTEN underflow IRQ workaround; Temporary bring-up workaround; drop once normal outproc vblank works without it |
| 9 | `b7e61022ce59` irqchip: mtk-vdisp: enable AO module interrupt merge | `0009-irqchip-mtk-vdisp-enable-AO-module-interrupt-merge.patch` | drivers/irqchip/irq-mtk-vdisp.c | Enable VDISP_AO_MODULE_INT_MERGE at probe/resume; Drop if upstream vdisp interrupt merge matches; validate display |
| 10 | `76a5e1044b42` drm/mediatek: initialize ret in DDP path builder | `0010-drm-mediatek-initialize-ret-in-DDP-path-builder.patch` | drivers/gpu/drm/mediatek/mtk_drm_drv.c | Initialize ret=0 in mtk_drm_of_ddp_path_build; Drop if upstream initializes ret or path builder changes; validate display |
| 11 | `247975fb91f4` drm/mediatek: backport CRTC route and destroy fixes | `0011-drm-mediatek-backport-CRTC-route-and-destroy-fixes.patch` | drivers/gpu/drm/mediatek/mtk_crtc.c | v7.3 CRTC backports: per-CRTC mmsys_priv, NULL route destroy skip, route reprogram on enable, create assignment; Drop if target DRM/mediatek has equivalent CRTC route fixes; validate eDP/DP |
| 12 | `0286ce28e737` drm/mediatek: skip vblank wait during system suspend | `0012-drm-mediatek-skip-vblank-wait-during-system-suspend.patch` | drivers/gpu/drm/mediatek/mtk_crtc.c | Skip drm_crtc_wait_one_vblank() during system suspend; Drop if target CRTC suspend handling avoids vblank timeout; validate suspend/resume |
| 13 | `2a623deef745` regulator: mt6373: request and unmask rail OCP IRQs | `0013-regulator-mt6373-request-and-unmask-rail-OCP-IRQs.patch` | drivers/regulator/mt6373-regulator.c | Request/unmask MT6373 rail OCP IRQs; skip VMCH EINT variants; fix vrfio18-aif hwirq 21; Drop if upstream MT6373 OCP IRQ handling/hwirq fix lands; verify touchscreen binds |
| 14 | `e16ee51db694` platform/chrome: cros_ec: send S0ix host-sleep events for s2idle | `0014-platform-chrome-cros_ec-send-S0ix-host-sleep-events-.patch` | drivers/platform/chrome/cros_ec.c | Send S0ix host-sleep events for PM_SUSPEND_TO_IDLE (even ACPI=n); Drop if upstream cros_ec s2idle S0ix event selection exists; verify suspend >7s/no EC timeout |
| 15 | `c811efaa34df` PCI: mediatek-gen3: avoid asserting PHY resets on resume | `0015-PCI-mediatek-gen3-avoid-asserting-PHY-resets-on-resu.patch` | drivers/pci/controller/pcie-mediatek-gen3.c | Add resume flag to power-up to avoid re-asserting PHY resets on resume; Drop if upstream MediaTek Gen3 resume reset handling exists; verify no reset WARN |
| 16 | `8059d09eaa67` mfd: mtk-spmi-pmic: propagate child wakeup to SPMI parent | `0016-mfd-mtk-spmi-pmic-propagate-child-wakeup-to-SPMI-par.patch` | drivers/mfd/mtk-spmi-pmic.c | Forward child irq_set_wake to SPMI parent + device_init_wakeup; Drop if upstream SPMI PMIC wake propagation exists; verify RTC alarm wake |
| 17 | `a86961fc0b68` pmdomain: mediatek: keep MFG GPUEB powered across suspend | `0017-pmdomain-mediatek-keep-MFG-GPUEB-powered-across-susp.patch` | drivers/pmdomain/mediatek/mtk-mfg-pmdomain.c | Local workaround: GENPD_FLAG_ALWAYS_ON to avoid noirq GPUEB mailbox IPI -ETIMEDOUT; Replace/drop only when proper non-noirq GPUEB system-suspend/resume lands; verify repeated suspend + soak; currently ~1.4W |
| 18 | `966272642263` Input: elan_i2c: wait 150 ms for controller power-up before probe | `0018-Input-elan_i2c-wait-150-ms-for-controller-power-up-b.patch` | drivers/input/mouse/elan_i2c_core.c | 150 ms power-up delay after VCC before I2C address probe; Replace with upstream sequencing/property if it appears; cold boot probe test |
| 19 | `65cc9998f81b` soc: mediatek: add MCUPM handshake driver and MT8196 node | `0019-soc-mediatek-add-MCUPM-handshake-driver-and-MT8196-n.patch` | drivers/soc/mediatek/Kconfig, Makefile, mtk-mcupm-init.c, arch/arm64/boot/dts/mediatek/mt8196.dtsi | MCUPM alive ping + correct vendor timesync slots (TASK_STA=3); DT mcupm node; Drop/adopt when official MT8196 MCUPM driver/DT support lands; verify alive/timesync slots and TASK_STA=3 |
| 20 | `06035c5d1e76` arm64: dts: mediatek: fix MT8196 Rauru DSC1 relay route | `0020-arm64-dts-mediatek-fix-MT8196-Rauru-DSC1-relay-route.patch` | arch/arm64/boot/dts/mediatek/mt8196-rauru.dtsi | DSC1 direct-link relay route fix; Drop if upstream Rauru relay routing matches |
| 21 | `4979ca11438f` arm64: dts: mediatek: add Navi board support | `0021-arm64-dts-mediatek-add-Navi-board-support.patch` | arch/arm64/boot/dts/mediatek/mt8196-rauru-navi.dtsi | Navi board DTS bring-up: panel/ANX7625/input/PMIC rails/GPU/UFS/audio disabled; trackpad wakeup-source omitted; Superseded wholesale by official Navi board DT; diff and keep only hardware-proven deltas; validate display/input/suspend |

| 22 | `83eef9dbd29f` arm64: dts: mediatek: enable audio on Navi | `0022-arm64-dts-mediatek-enable-audio-on-Navi.patch` | arch/arm64/boot/dts/mediatek/mt8196-rauru-navi.dtsi | Enable AFE, RT5682S on i2c3 + supplies, quad TAS2563 on i2c3, DMIC, ANX7625 audio-enable, sound card `mediatek,mt8196-rt5682s-sound` with AFE-only path (`mediatek,adsp` deleted); keep manual safe mixer state; upstream supersession: drop when official Navi audio DT lands; validate speaker/headphone/DMIC/headset mic/suspend |
| 23 | `96752389fd00` ASoC: mediatek: mt8196: drop unused Ext_Speaker_Amp pin switch | `0023-ASoC-mediatek-mt8196-drop-unused-Ext_Speaker_Amp-pin.patch` | sound/soc/mediatek/mt8196/mt8196-nau8825.c | Remove bogus `SOC_DAPM_PIN_SWITCH("Ext_Speaker_Amp")` (no such widget) that logged DAPM unknown pin and rejected mixer writes; Drop if upstream removes it or replaces with real speaker-amp control |

| 24 | `c8f7c1376194` arm64: dts: mediatek: enable JPEG and video codecs on Navi | `0024-arm64-dts-mediatek-enable-JPEG-and-video-codecs-on-N.patch` | arch/arm64/boot/dts/mediatek/mt8196-rauru-navi.dtsi | Enable existing MT8196 `jpeg_encoder`, `jpeg_decoder`, `vdec`, `venc` nodes on Navi (all SKUs); needs VCP config/firmware; no driver C code; validate V4L2 codec probes and GStreamer encode/decode |
| 25 | `2ff35f6b00bb` media: mediatek: vcodec: release VCP feature on last close | `0025-media-mediatek-vcodec-release-VCP-feature-on-last-cl.patch` | common/mtk_vcodec_fw.c, mtk_vcodec_fw.h, mtk_vcodec_fw_vcp.c, decoder/mtk_vcodec_dec_drv.c, encoder/mtk_vcodec_enc_drv.c | Add `mtk_vcodec_fw_release_idle()` for VCP; release VCP feature/notifier/IPI/thread after last decoder/encoder file close (and on encoder open failure); make VCP release idempotent; fixes s2idle failure `Feature 1 still active` / genpd -EBUSY; upstream-supersession: drop if vcodec VCP lifecycle handles idle release |
| 26 | `4933338d602a` media: mediatek: vcodec: cache VCP decoder capability query | `0026-media-mediatek-vcodec-cache-VCP-decoder-capability-q.patch` | common/mtk_vcodec_fw_vcp.c, mtk_vcodec_fw_vcp.h | Cache one-time `AP_IPIMSG_DEC_QUERY_CAP` result/8K bit per VCP device (0 on timeout) to avoid 1 s IPI timeout and repeated warning on every open with firmware that does not answer; upstream-supersession: drop if firmware answers query or query removed |
| 27 | `2536fc4603c5` arm64: dts: mediatek: enable fingerprint MCU on Navi SKU5 | `0027-arm64-dts-mediatek-enable-fingerprint-MCU-on-Navi-SK.patch` | arch/arm64/boot/dts/mediatek/mt8196-rauru-navi-sku5.dts | Enable `cros_ec_fp`/`spi5` on SKU5 with vendor 40 ns CS setup delay; mainline probes Fingerprint MCU and creates `/dev/cros_fp` raw chardev; no in-kernel `cros_fp` input/biometric driver yet; drop when upstream SKU5 DT enables fingerprint node (or if extension not desired) |
| 28 | `4e4275742122` remoteproc: mediatek: vcp: fix suspend/resume status register offsets | `0028-remoteproc-mediatek-vcp-fix-suspend-resume-status-re.patch` | drivers/remoteproc/mtk_vcp_common.h | Correct cfg-sec status offsets (`R_GPR2_SEC` 0x0008→0x0028, `R_GPR3_SEC` 0x000C→0x002C) to match the MT8196 layout; fixes 100 ms suspend handshake timeout and core-stop warnings; drop when upstream fixes the offsets |

| 29 | `bdea7e9470d6` drm/mediatek: keep EXDMA device runtime-resumed while active | `0029-drm-mediatek-keep-EXDMA-device-runtime-resumed-while.patch` | drivers/gpu/drm/mediatek/mtk_disp_exdma.c | Runtime-resume each EXDMA layer device in clk_enable and release in clk_disable so its SMI LARB supplier stays active while the CRTC is active; fixes hardware-cursor corruption/SMMU faults when an external monitor sharing a LARB is unplugged; drop when upstream manages EXDMA layer runtime PM |

| 30 | `011883ea9c60` arm64: dts: mediatek: fix MT8196 Rauru I2S3 off-state bias | `0030-arm64-dts-mediatek-fix-MT8196-Rauru-I2S3-off-state-bi.patch` | arch/arm64/boot/dts/mediatek/mt8196-rauru.dtsi | Pre-existing Rauru base DT bug: GPIO226/227/229 are PUPD/R1R0 pins, bare `bias-pull-down` passes invalid generic arg 1 -> I2S3 off-state transition fails -22 and pins stay active after playback; use explicit `MTK_PUPD_SET_R1R0_10` with DT comment; drop when upstream Rauru DT/pinctrl handles this |
| 31 | `7b069dbfe45c` drm/mediatek: allocate CMDQ slot lazily on CRTC enable | `0031-drm-mediatek-allocate-CMDQ-slot-lazily-on-CRTC-enabl.patch` | drivers/gpu/drm/mediatek/mtk_crtc.c | Allocate CMDQ channel/stream-done event only when a CRTC is first enabled, so inactive output paths do not consume all mutex slots and active external CRTCs do not fall back to CPU register updates (fixes external hardware-cursor cursor-plane mid-scan corruption); drop when upstream allocates per-active-stream CMDQ resources or only creates CRTCs for active outputs |

## Verification

From the baseline commit in a clean worktree:

```sh
git -C linux-mtk-wip am work/patch-series-audio_bringup/*.patch
git -C linux-mtk-wip diff f767ef494187f094c484e73756e1e54b49d86a6d..HEAD | sha256sum
# expected 1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564
```

## Future workflow

1. Add new work as its own logical commit on the Navi branch, based on the
   current baseline; do not bundle unrelated fixes or temporary workarounds.
2. Keep the commit series in git; regenerate this directory with
   `git format-patch --no-signature -o work/patch-series-<tag> <base>..HEAD`.
3. Update `docs/KERNEL_PATCHES.md` with the new patch's files, reason, and exact
   upstream-supersession check/test.
4. Build through `work/build-navi-image.sh <tag>` (it saves the full diff
   relative to `git_base_ref`); update manifest/docs/hashes.
5. On a kernel update, inspect each logical commit/patch individually, drop
   or revert commits whose upstream equivalent landed, rebase the rest onto
   the new baseline, retest affected features, and regenerate the series.

