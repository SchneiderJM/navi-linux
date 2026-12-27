# Navi (MT8196) display bring-up reference

Scope: current display chain, DT settings, display kernel commits, external DP
policy, and validation. Historical failure trails are archived in
`work/archive/docs-wip80/DISPLAY_BRINGUP.md`.

## Current status (branch audio_bringup; wip95 validated; Arch+KDE built; 2026-12-27)

- **Internal eDP works:** `samsung,atna33xc20` panel on DVO0/eDP TX, enable
  GPIO216, `pp3300_edp_x` supply, DVO swing level 3; console/SSH/input work.
  Real s2idle resume re-enables eDP (wip73/wip74/wip75/wip78/wip80).
- **Left USB-C0 external DP works** via DSI0 -> ANX7625 bridge -> DP
  (validated with RGB/white test bars; Debian wip95 Sway+foot+Xwayland login
  validated; Arch KDE Plasma image hardware-validated 2026-12-27 (eDP-1
  1920x1200, scale 1.3, Xwayland verified).) ANX7625 `analogix,audio-enable` and
  `I2SOUT3_BE`/`TDM_DPTX_BE` are now present in the Navi audio DT; external DP
  audio is not yet validated and **external DP resume/replug after real s2idle
  is pending retest** with dock+monitor (dock unavailable; earlier wip41
  failure predated the MCUPM suspend fix).
- **Right USB-C1 native DisplayPort is intentionally disabled/deferred.** It
  uses MediaTek native DP TX/PHY requiring substantial MT8169-specific work;
  left USB-C0 via DSI0/ANX7625 is the supported external path. Right USB-C1
  remains USB-capable. Abandoned work: `work/right-native-dp-wip19.patch`.
- No `NAVIDBG` instrumentation and no CMDQ bypass in active tree.
  `OVL_OUTPROC_FME_UND_INTEN` in `mtk_disp_outproc.c` remains a temporary
  workaround (separate logical commit #8) until proven unnecessary.
- Display patch set is **logical commits #1–#12** on branch `navi-wip80`
  (see `KERNEL_PATCHES.md` / `work/patch-series-wip80/`):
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

- Retest external left USB-C0 DP resume/replug after real s2idle with
  dock+monitor; verify dock xHCI/Ethernet/PD after resume.
- Full desktop session/login manager + external DP UI (minimal Sway already
  validated on eDP-1; Sway baked into wip84 base and full-flash validated;
  rootfs 29G/27G free).
- Drop temporary OUTPROC FME underflow workaround if normal vblank works
  without it; keep right USB-C1 native DP disabled until a proper upstream fix
  exists.
