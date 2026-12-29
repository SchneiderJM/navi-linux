# Navi kernel patch upstream status (branch `audio_bringup`, 31 commits)

Baseline: `origin/wip/mtk/mtk-staging` `f767ef494187` (7.3.0-rc5-next-20260928+).
Update this table on every rebase; when a commit is accepted upstream or superseded
by a newer upstream commit, record the upstream SHA/replacement and drop the local
patch at the next baseline refresh.

| # | Commit | Subject (short) | Class | Upstream state / tracking |
|---|--------|-----------------|-------|---------------------------|
| 01 | `03bad9161c35` | drm/mediatek: DVO HS/VS polarity + SOF delay | upstream candidate | pending; keep fix + test on newer baseline |
| 02 | `d7dc2868396f` | drm/mediatek: OVLSYS crossbar mask / EXDMA DVO0 | upstream candidate | pending |
| 03 | `5b05e2fdc252` | soc/mediatek: route MT8196 DLI1 to splitter CB9 | upstream candidate / DT-adjacent | pending |
| 04 | `d87f1af40e34` | drm/mediatek: POSTMASK relay mode | local workaround (display relay) | replace if upstream relay fix lands |
| 05 | `222a659ba16c` | drm/mediatek: bypass CCORR until CTM programmed | local workaround | temporary; drop with proper color pipeline |
| 06 | `8ca0e50c01e5` | drm/mediatek: default gamma relay mode | local workaround | temporary |
| 07 | `23e9ab4038f6` | drm/mediatek: configure OUTPROC mode/trigger | local workaround | temporary |
| 08 | `7822a292b290` | drm/mediatek: temporary OUTPROC FME underflow IRQ | local workaround/debug | temporary; remove after display stable |
| 09 | `b7e61022ce59` | irqchip: mtk-vdisp AO module interrupt merge | workaround | revisit upstream IRQ merge behavior |
| 10 | `76a5e1044b42` | drm/mediatek: initialize ret in DDP path builder | upstream fix | pending |
| 11 | `247975fb91f4` | drm/mediatek: backport CRTC route/destroy fixes | backport | check which parts are upstream |
| 12 | `0286ce28e737` | drm/mediatek: skip vblank wait during suspend | upstream candidate | pending |
| 13 | `2a623deef745` | regulator: mt6373 request/unmask rail OCP IRQs | upstream candidate | pending (touch/PMIC stability) |
| 14 | `e16ee51db694` | cros_ec: send S0ix host-sleep events for s2idle | upstream candidate | pending |
| 15 | `c811efaa34df` | PCI: mediatek-gen3 avoid PHY resets on resume | upstream candidate | pending |
| 16 | `8059d09eaa67` | mfd: mtk-spmi-pmic propagate child wakeup | upstream candidate | pending |
| 17 | `a86961fc0b68` | pmdomain: keep MFG GPUEB powered across suspend | local workaround | replace with proper GPUEB suspend/resume |
| 18 | `966272642263` | Input: elan_i2c wait 150 ms for controller power-up | upstream candidate | pending |
| 19 | `65cc9998f81b` | soc: mediatek: MCUPM handshake driver + MT8196 node | upstream candidate (vendor) | pending; keep DT node in board DTS |
| 20 | `06035c5d1e76` | arm64: dts: mediatek: fix MT8196 Rauru DSC1 relay route | upstream DT | pending |
| 21 | `4979ca11438f` | arm64: dts: mediatek: add Navi board support | upstream DT | pending (base board + SKUs) |
| 22 | `83eef9dbd29f` | arm64: dts: mediatek: enable audio on Navi | upstream DT | pending with audio bindings review |
| 23 | `96752389fd00` | ASoC: mediatek: mt8196 drop unused Ext_Speaker_Amp pin | upstream cleanup | pending |
| 24 | `c8f7c1376194` | arm64: dts: mediatek: enable JPEG/video codecs on Navi | upstream DT | pending |
| 25 | `2ff35f6b00bb` | media: mediatek: vcodec release VCP feature on last close | upstream candidate | pending; fixes s2idle VCP |
| 26 | `4933338d602a` | media: mediatek: vcodec cache VCP decoder query | upstream candidate | pending |
| 27 | `2536fc4603c5` | arm64: dts: mediatek: enable fingerprint MCU on Navi SKU5 | upstream DT | pending |
| 28 | `4e4275742122` | remoteproc: mediatek: vcp: fix suspend/resume status register offsets | upstream candidate | pending; fixes s2idle VCP timeout warnings |
| 29 | `bdea7e9470d6` | drm/mediatek: keep EXDMA device runtime-resumed while active | upstream candidate | pending; fixes EXDMA LARB runtime PM for hardware cursor layer |
| 30 | `011883ea9c60` | arm64: dts: mediatek: fix MT8196 Rauru I2S3 off-state bias | upstream DT | pending; pre-existing Rauru R1R0 pull arg bug |
| 31 | `7b069dbfe45c` | drm/mediatek: allocate CMDQ slot lazily on CRTC enable | upstream candidate | pending; fixes active CRTCs (external path) falling back to unsynchronized CPU register-update fallback when the display graph has more paths than mutex slots |

Policy: keep upstream-ready commits first and local-only workarounds last so
dropping workarounds on a new baseline is simple. Before rebasing, run
`arch-navi/tools/check-kernel.sh`; after rebasing regenerate both patch series
and update `kernel/wip95-build/manifest.txt` + this table.
