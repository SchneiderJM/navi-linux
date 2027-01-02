# Navi (MT8196) display bring-up reference

Scope: current display chain, DT settings, display kernel commits, external DP
policy, and validation. Historical failure trails are archived in
`work/archive/docs-wip80/DISPLAY_BRINGUP.md`.

## Current status (branch audio_bringup 31 commits; USB recovery image `424c0400...` built 2026-12-31 21:09 UTC with same display stack/DTB #30/#31, live-validated 2026-12-31; current internal-UFS install from live image `49ab77b7...` validated 2027-01-02 uses the same stack, fresh-install clamshell/suspend display checks pending; previous `e480f9e3...`/`0d9f019d...` live-validated 2026-12-31 and `91607fc7...` 2026-12-29)

- **Internal eDP works:** `samsung,atna33xc20` panel on DVO0/eDP TX, enable
  GPIO216, `pp3300_edp_x` supply, DVO swing level 3; console/SSH/input work.
  Real s2idle resume re-enables eDP (wip73/wip74/wip75/wip78/wip80).
- **Left USB-C0 external DP works** via DSI0 -> ANX7625 bridge -> DP
  (validated with RGB/white test bars; Debian wip95 Sway+foot+Xwayland login
  validated; Arch KDE Plasma image hardware-validated 2026-12-27 with eDP-1
  1920x1200, scale 1.3, Xwayland verified). **External monitor plug/unplug
  with hardware cursor validated 2026-12-28/29 on Arch+KDE image `e33431b0...`
  (kernel build #58 / commit #29):** no internal-eDP corruption or SMMU faults
  when the dock monitor is unplugged; logs
  `arch-navi/logs/display-unplug-20261228/new-image-verification*.txt`.
  External hardware-cursor artifact (bottom band + right-edge cursor stretch
  only when cursor moves) found on `83ef5209...`; root-caused to missing CMDQ
  slot on external CRTC-4 and fixed by #31 (validated live 2026-12-29
  `91607fc7...` reflash). ANX7625 `analogix,audio-enable` and
  `I2SOUT3_BE`/`TDM_DPTX_BE` are present in the Navi audio DT; **external DP
  audio validated 2026-12-28/29** (UCM HDMI + WirePlumber `S24_32LE`, audible
  via monitor 3.5 mm audio jack, physical unplug/replug re-enumerated
  sink/playback, RTC s2idle post-resume playback rc=0), baked into current
  `91607fc7...` image. Combined dock
  xHCI/Ethernet/PD post-s2idle replug remains optional follow-up (earlier wip41
  failure predated MCUPM suspend fix).
- **Right USB-C1 native DisplayPort is intentionally disabled/deferred.** It
  uses MediaTek native DP TX/PHY requiring substantial MT8169-specific work;
  left USB-C0 via DSI0/ANX7625 is the supported external path. Right USB-C1
  remains USB-capable. Abandoned work: `work/right-native-dp-wip19.patch`.
- No `NAVIDBG` instrumentation and no CMDQ bypass in active tree.
  `OVL_OUTPROC_FME_UND_INTEN` in `mtk_disp_outproc.c` remains a temporary
  workaround (separate logical commit #8) until proven unnecessary.
- Display patch set is **logical commits #1–#12** (inherited from
  `navi-wip80`) plus **#29**, **#30** (DT) and **#31** on `audio_bringup` (see
  `KERNEL_PATCHES.md` / `work/patch-series-audio_bringup/`):
  - #1 DVO HS/VS polarity + `INT_SOF_DLY=0xf`
  - #2 OVLSYS crossbar mask + EXDMA FIFO route to DVO0
  - #3 MMSYS DLI1 -> splitter CB9 route
  - #4 POSTMASK relay mode
  - #5 CCORR relay/bypass until CTM programmed
  - #6 GAMMA relay mode
  - #7 OUTPROC MODE/TRIG setup
  - #8 temporary `OVL_OUTPROC_FME_UND_INTEN` underflow IRQ workaround
  - #9 VDISP `VDISP_AO_MODULE_INT_MERGE`
  - #10 `mtk_drm_drv.c` DDP path builder `ret=0`
  - #11 CRTC route/destroy backports (`mmsys_priv`, NULL-route skip, route
    reprogram on enable)
  - #12 CRTC skip `drm_crtc_wait_one_vblank()` during system suspend
  - #29 `mtk_disp_exdma.c`: runtime-resume each EXDMA layer device in
    `mtk_exdma_clk_enable()` / release in `mtk_exdma_clk_disable()` so its SMI
    LARB supplier stays active for the CRTC lifetime
  - #31 `mtk_crtc.c`: allocate CMDQ mbox channel + stream-done event lazily on
    first CRTC enable, instead of at creation for all 5 output paths, so only
    active display streams consume the mutex's 2 slots

### External-monitor unplug hardware-cursor corruption (fixed by #29)

Root cause: the internal eDP hardware cursor is driven by `ovl0_exdma5`
(`32880000.dma-controller`), whose SMI LARB is **LARB21** (`32a90000.larb`),
shared with the external-DP layer `ovl0_exdma8` (`328b0000.dma-controller`).
`mtk_crtc` only runtime-resumed the main path component, so layer EXDMAs stayed
runtime-suspended. When the external monitor was connected, `exdma8` kept
LARB21 active and the cursor worked; unplugging disabled the external CRTC,
runtime-suspended `exdma8`, and let LARB21 suspend while internal `exdma5` was
still scanning — producing tiled cursor-plane corruption and SMMU faults.
Replugging resumed LARB21 and fixed it; forcing a software cursor disabled
`exdma5` and avoided it.

Fix: commit #29 keeps every EXDMA layer device runtime-resumed while its CRTC
is active. Validated on image `e33431b0...`: hardware cursor plane active, no
`KWIN_FORCE_SW_CURSOR`/software-cursor drop-in, `32880000.dma-controller`
active while `328b0000.dma-controller` is suspended, `32a90000.larb` active,
no `arm-smmu` faults/`F_TRANSLATION`/`iova` errors/vblank warnings. The
software-cursor drop-in was removed from the image.

### External-monitor hardware-cursor band/stretch (fixed by #31)

On image `83ef5209...`, with the external monitor at 1920x1080@75 or @60 Hz,
moving the hardware cursor on the external screen produced a corrupted band
near the bottom of the external screen plus cursor stretching toward the right
edge near that edge; internal eDP was unaffected and forcing
`KWIN_FORCE_SW_CURSOR=1` on the external output eliminated it.

Root cause (confirmed by kprobe trace of `mtk_crtc_update_config`): MT8196
builds 5 CRTC paths, but the display mutex exposes only 2 mbox channels /
`mediatek,gce-events` entries. At creation time the inactive paths consumed
slots 1-3, so active external CRTC-4 failed `mbox_request_channel()` and
`of_property_read_u32_index()` and ended with `cmdq_client.chan = NULL`,
`cmdq_event = 0`, forcing CPU register writes from the outproc vblank IRQ.
Internal CRTC-0 had a valid CMDQ channel (`event 0x57`) and worked. The CPU
fallback updates are not aligned to DSI0 scanout, so cursor-plane register
updates land mid-scan and corrupt the external frame.

Fix: commit #31 allocates the mbox channel / stream-done event only when a
CRTC is first enabled; internal gets slot 0 (event 0x57), external gets slot 1
(event 0x58), and inactive paths consume nothing. Validated live on
`91607fc7...` (kernel #60): both CRTCs have valid channels/events in kprobe
trace, external hardware cursor shows no bottom band/right-edge stretch.
Logs/traces in `arch-navi/logs/display-artifact-20261229/` (including
`new-image-31-trace.txt`). On live-validated `91607fc7...` (2026-12-29): 3/3 RTC
s2idle cycles passed (`success=3 fail=0`) with no SMMU faults; clamshell mode
across 4 lid open/close cycles kept external DP active and disabled internal
eDP cleanly, each internal disable logging the known cosmetic `vblank wait
timed out on crtc 0` warning with 0 SMMU faults and 0 failed units (not
patching). Logs `arch-navi/logs/autonomous-20261229/`.

## Working display path

Internal eDP (CRTC0):
```
OVL0/EXDMA -> OVLSYS OUTPROC0 -> dispsys0 PQ
(MDP_RSZ0/TDSHP0/CCORR0/CCORR1/GAMMA0/POSTMASK0/DITHER0)
-> direct-link DLO1 -> DISPSYS1 DLI1 -> SPLITTER CB9 -> OUTPUT/MERGE
-> DVO0 (324c0000) -> eDP TX -> panel (GPIO216 / pp3300_edp_x) -> backlight
```

External left USB-C0:
```
DSI0 -> ANX7625 bridge on i2c4 0x58 -> USB-C0 DP altmode
```
ANX7625 is bridge-only (no `connector` child); EC handles PD/mode entry.
ANX7625 pins: enable GPIO81 active-high, reset GPIO86 active-high, IRQ GPIO14
falling; supplies `pp1000/1800/3300_dpbrdg`. DSI0/mipi_tx_config0 enabled;
Navi external path uses `dl_in_relay1_5`; internal DVO0 uses
`dl_in_relay1_1`.

## DT / hardware facts

- Panel: `samsung,atna33xc20`, enable GPIO216, supply `pp3300_edp_x`
  (fixed regulator GPIO172 + pinctrl, input `pp3300_z1`), DVO swing-level 3,
  `/delete-property/ backlight`; `&backlight` disabled (panel backlight via
  eDP AUX; PWM node enabled for GP PWM).
- DVO0: HS/VS polarity bits fixed in `mtk_dvo_regs.h` (HS_INV BIT19, VS_INV
  BIT20), `INT_SOF_DLY` bits 20–23 = `0xf`.
- OVLSYS: `OVL_CROSSBAR_BYPASS_MUX_SHADOW` = `GENMASK(23,16)`; EXDMA FIFO
  select registers `0x040/0x048`, select DVO0=6 for idx 2..9.
- MMSYS: DLI1 relay to splitter CB9 (`MT8196_DISP_DLI_RELAY_TO_SPLITTER_OUT_CB9`).
- PQ relay modes: POSTMASK relay-only; CCORR relay/gamma-off until CTM;
  GAMMA relay when no LUT.
- VDISP AO interrupt merge enabled at probe/resume.
- Display17 historical milestone: first Debian login on internal eDP via
  `linux-mtk` branch `navi-dt-bringup` commit `fc32e1fd188e`
  (`work/display17-bringup-kernel.patch`); that older tree had debug
  instrumentation/CMDQ bypass and is not the active patch set.
- Display/input general validation history: wip38/wip39 logs
  (`work/logs-wip38-180637`, `work/logs-wip39-184044`).

## Remaining display work

- Combined dock xHCI/Ethernet/PD post-s2idle/replug stability still optional
  (DP audio post-s2idle playback and physical unplug/replug already validated).
- Multi-monitor scaling/rotation and broader desktop UX beyond basic
  hotplug/unplug are still untested.
- Drop temporary OUTPROC FME underflow workaround (#8) if normal vblank works
  without it; keep right USB-C1 native DP disabled until a proper upstream fix
  exists.
- Recheck #29 when upstream runtime-resumes all EXDMA layer devices/LARBs;
  recheck #30 when upstream Rauru DT/pinctrl handles R1/R0 bias on pins
  226/227/229.
- Known harmless cosmetic warning: `vblank wait timed out on crtc 0` when
  disabling internal eDP in clamshell/lid-close (no functional impact or SMMU
  faults across 4 cycles; left unpatched).
