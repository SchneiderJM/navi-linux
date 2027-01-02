MediaTek Genio Pro 5100 (MT8894) Mainline Kernel Support
======================================

> **UNOFFICIAL REFERENCE SNAPSHOT — DO NOT CONTACT COLLABORA OR UPSTREAM
> AUTHORS ABOUT THIS REPOSITORY.** This table is preserved only as an upstream
> status reference. Navi bring-up here is an independent project, not a
> Collabora/upstream project. For issues with this repository's images,
> scripts, local patches, or configuration, use **this repository's issues
> only** (see `../SUPPORT.md`).

> **Local Navi audit note:** this file is the upstream Collabora status-table
> snapshot. For actual Navi (Lenovo Chromebook 14 Plus, MT8196) status and
> caveats, see `COLLABORA_STATUS_AUDIT.md` (branch **audio_bringup**, 31
> commits; **Debian wip95 full-flash validated 2026-12-26**; Arch ARM + KDE
> image `cd3816a6...` archived; previous `9ca0e2fa...` carried audio/BT/Vulkan
> validation and is archived; validation live on `e33431b0...` (archived);
> `83ef5209...` booted 2026-12-29 (Vulkan enumerate + #30 boot warning check
> passed) and is archived; intermediate `20d71ad5...` and `95227762...`
> archived; **current image `424c0400...` built 2026-12-31 UTC with kernel
> build #60 / 31 commits (#31 lazy CMDQ slot fix + #28/#29/#30) +
> config-only `CONFIG_BT_RFCOMM=y`/`CONFIG_INPUT_UINPUT=y` (102 built-ins),
> baked DP audio overlay + DTB #30 + Vulkan + battery KCM/CLI +
> fingerprint stack (`fprintd` + local `libfprint-crfpmoc`), preflight passed,
> live-validated 2026-12-31 (adds SDDM 0.21 password/fingerprint login with
> `pam_permit.so` PAM fix; KDE enrollment + KScreenLocker unlock confirmed);
> previous `e480f9e3...` was live-validated
> 2026-12-31 (KDE fingerprint enrollment, verify-match, KScreenLocker
> unlock); `0d9f019d...` (battery KCM, 2026-12-31) and `91607fc7...`
> (2026-12-29) archived; **live installer `49ab77b7...` installed to internal
> UFS 2027-01-02 (`1dc8a11b...` target rootfs / `ee674eb3...` target kpart)**):
> 27 working, 3 hardware N/A, 1 hardware-blocked USB Gadget.
>
> Debian wip95 validated boot/VPD cache/battery service 78/82/media tools/VCP
> rootfs firmware/desktop login (greetd+tuigreet → Sway+foot+Xwayland)/camera/
> media/FP/EC/s2idle. Audio stack uses ChromeOS-parity UCM ceilings (Speaker
> 231 / -6 dB, DAC1 127 / 0 dB, CBJ 28, STO1 24; stock PipeWire cubic curve,
> no extra service); wired headset/media keys/speaker stress (cautious 84 s
> full-scale, PASS) and Bluetooth A2DP/reconnect/post-s2idle validated; HFP/HSP
> proven with temporary rfcomm.ko and permanently enabled in `9ca0e2fa...`
> reflashed/validated 2026-12-28 (HFP mSBC/CVSD + capture, A2DP reconnect,
> BT/HFP s2idle, wired headset mic clean). Vulkan live-tested on `9ca0e2fa...`:
> `vulkan-panfrost` gives panvk/Mali-G925 (`vulkaninfo`, `vkcube` rc=0);
> packages `vulkan-panfrost` + `vulkan-mesa-implicit-layers` were validated
> live on `91607fc7...` (2026-12-29) and remain baked into current
> `424c0400...`. Battery KCM/CLI (pkexec/udev) live-validated 2026-12-31 on
> `0d9f019d...` and carried into `e480f9e3...`/`424c0400...`. Fingerprint
> stack (`fprintd` + local `libfprint-crfpmoc`, crfpmoc MOC driver for
> `/dev/cros_fp`) was live-validated on `e480f9e3...` 2026-12-31 (KDE System
> Settings enrollment, `verify-match`, KScreenLocker unlock; immediate-tap
> worker-start race documented in `FINGERPRINT.md`); `424c0400...` adds SDDM
> 0.21 login with password/fingerprint PAM, live-validated 2026-12-31
> (password login, fingerprint login, KDE enrollment, KScreenLocker unlock).
> Display external-monitor unplug hardware-cursor corruption fixed by commit
> #29 (EXDMA layer runtime PM) and validated on `e33431b0...`: hardware cursor
> active, LARB21 active, no SMMU faults/vblank timeout; external monitor
> plug/unplug clean. External hardware-cursor bottom-band/right-stretch artifact
> on `83ef5209...` root-caused to external CRTC-4 lacking a CMDQ slot (CPU
> fallback writes) and fixed by #31 lazy CMDQ slot allocation; validated live
> on `91607fc7...` (external hardware cursor artifact gone; internal event 0x57
> / external event 0x58). JPEG/H.264/H.265 media validated;
> HEVC encode remains broken (`cores=0 dpb=0`, do not use), VCP suspend
> status-register timeout fixed by #28 (included current #60). Camera UVC and
> `/dev/cros_fp` fingerprint MCU via userspace `fprintd` + local
> `libfprint-crfpmoc` stack live-validated 2026-12-31 (KDE enrollment,
> KScreenLocker, SDDM password/fingerprint login). EC RGB IIO and standard
> Linux charge-threshold sysfs are not implemented by decision (battery
> sustainer works via userspace boot service 78/82). Navi is
> `s2idle`-only; production suspend/lid/RTC soak validated. Volume-safety
> policy accepted as-is 2026-12-28 (no clamp service; raw ALSA/>100% residual
> documented). ANX7625 DP audio validated 2026-12-28/29 with dock+monitor
> (UCM HDMI + WirePlumber S24_32LE rule; HDMI Jack/sink on, cue rc=0 width 24
> no ASoC errors, audible on monitor 3.5 mm jack, physical unplug/replug
> re-enumerated sink, RTC s2idle post-resume cue rc=0); overlay baked into
> live-validated `91607fc7...`; pinctrl I2S3 off-state bug fixed by DT #30 in current
> image (validated live on 2026-12-29). Vulkan runtime (`vulkaninfo` +
> `vkcube --c 180` rc=0) validated live on 2026-12-29; 3/3 RTC s2idle cycles
> and 4 clamshell cycles clean (cosmetic crtc0 vblank timeout only, 0 SMMU
> faults). Internal UFS install via the live USB installer is validated
> (2027-01-02; quiet fresh-ChromeOS install test); internal update/rollback
> workflow remains planned (`UFS_MIGRATION_PLAN.md`, `UPDATE_ROLLBACK_PLAN.md`;
> `update-usb-kernel.sh` image-copy verified). Pending audio gates: optional
> longer soak and final sign-off.

|                   | MT8196/MT8894 | Google Rauru/Navi | Genio Pro 5100 | Notes         |
| -                 | ------------- | ----------------- | -------------- | ------------- |
| Basic boot        | Dev-Ready     | Dev-Ready         | Dev-Ready      |               |
| AuxADC            | TODO          |                   |                |               |
| Audio - I2S/PCM   | {+ 7.2 +}     |                   |                |               |
| Audio - DSP       |               |                   |                |               |
| Audio - Output    |               |                   |                |               |
| Audio - Input     |               |                   |                |               |
| Audio - HDMI      |               |                   |                |               |
| Bluetooth         | `N/A`         | Dev-Ready         | Dev-Ready      |               |
| Camera            |               |                   |                |               |
| Clocks            | {+ 6.18 +}    | Dev-Ready         | Dev-Ready      | [Patch MT8196 v3](https://lore.kernel.org/all/20251215-mtk-pll-rpm-v3-0-5afb3191e869@collabora.com/), [Patch MT8196 v1](https://lore.kernel.org/all/20260210053708.17239-1-aford173@gmail.com/) |
| CPUFreq           | {+ 6.18 +}    | Dev-Ready         | Dev-Ready      |               |
| Crypto            |               |                   |                |               |
| Disp - DSI Video  | Sent          | Dev-Ready         | Dev-Ready      | MT8196 DSI PHY supported in 7.3, [Patch MT8189/MT8196 v8](https://lore.kernel.org/all/20260915084148.11385-1-angelogioacchino.delregno@collabora.com/)|
| Disp - DSI Cmd    |               |                   |                |               |
| Disp - eDP/DP     | Sent          | Dev-Ready         | Dev-Ready      | [Patch MT8189/MT8196 v2](https://lore.kernel.org/all/20260714114414.184512-1-angelogioacchino.delregno@collabora.com/), [Patch MT8196 v4](https://lore.kernel.org/all/20260709113148.49090-1-angelogioacchino.delregno@collabora.com/) |
| Disp - HDMI       | Dev-Ready     | Dev-Ready         | Dev-Ready      |               |
| Disp - LVDS       |               |                   |                |               |
| Disp - PWM        | Dev-Ready     | Dev-Ready         | Dev-Ready      |               |
| DVFS              | {+ 7.0 +}     | Dev-Ready         | Dev-Ready      | dt-bindings not in upstream [Patch MT8196 v2](https://lore.kernel.org/all/176786452995.11151.4722650468329780903.b4-ty@collabora.com/) |
| HS-DMA            |               |                   |                |               |
| UART DMA          | {+ OK +}      | Dev-Ready         | Dev-Ready      |               |
| eFuse             | {+ OK +}      |                   |                |               |
| Ethernet          | Dev-Ready     | Dev-Ready         | Dev-Ready      | Airoha AN8801 supported in 7.2, both 1Gb and 2.5Gb Ethernet port supported on Genio 5100 Pro |
| GPU               | {+ 7.1 +}     | Dev-Ready         | Dev-Ready      | GPUEB DVFS upstream in v6.19 |
| I2C               | {+ OK +}      | Dev-Ready         | Dev-Ready      | Same IP as MT8188 |
| SPI               | {+ 6.17 +}    | Dev-Ready         | Dev-Ready      |                   |
| SPI NOR           | {+ OK +}      |                   |                | Same IP as MT8186 |
| IOMMU             | Dev-Ready     | Dev-Ready         | Dev-Ready      | IOMMU WIP, SMI patchset on mailing list [Patch MT8196 v1](https://lore.kernel.org/all/20250320073625.25225-4-xueqi.zhang@mediatek.com/) |
| Mailbox           | {+ 7.0 +}     | WIP               | WIP            | VCP support work in progress |
| SYSIRQ            | {+ OK +}      |                   |                | Handled in firmware |
| JPEG Decoder      | Sent          |                   |                | [Patch MT8196 v18](https://lore.kernel.org/all/cover.1791614327.git.kyrie.wu@mediatek.com/) |
| JPEG Encoder      | Sent          |                   |                | [Patch MT8196 v18](https://lore.kernel.org/all/cover.1791614327.git.kyrie.wu@mediatek.com/) |
| Video Decoders    | Sent          |                   |                | [Patch MT8196 v8](https://lore.kernel.org/all/cover.1791619742.git.kyrie.wu@mediatek.com/), [Patch MT8196 v4](https://lore.kernel.org/all/20260427111446.22955-1-xiangzhi.tang@mediatek.com/) |
| Video Encoders    | Sent          |                   |                | [Patch MT8196 v8](https://lore.kernel.org/all/20260914073423.16131-1-irui.wang@mediatek.com/) |
| PCI-Express       | {+ 6.18 +}    | Dev-Ready         | Dev-Ready      | PCIE Gen4 S-PHY queued for v7.4-rc1, [Patch MT8196 v4](https://lore.kernel.org/all/20260720152654.92216-1-angelogioacchino.delregno@collabora.com/), [Patch MT8196 v1](https://lore.kernel.org/20260716113142.46742-1-angelogioacchino.delregno@collabora.com) |
| XSPHY             | {+ OK +}      | Dev-Ready         | Dev-Ready      | dt-bindings not in upstream [Patch MT8196 v1](https://lore.kernel.org/all/20260826-mtk-usb2-repeater-usb2-v1-0-e8e48e2fd6d8@collabora.com/) |
| Pinctrl           | {+ 6.16 +}    | Dev-Ready         | Dev-Ready      |               |
| PMIC Wrapper      | `N/A`         |                   |                |               |
| SPMI Bus          | {+ 7.0 +}     | Dev-Ready         | Dev-Ready      | Additional fixes in v7.4-rc1, [Patch MT8196 v1](https://lore.kernel.org/all/20260701121908.19327-1-angelogioacchino.delregno@collabora.com/) |
| Power Domains     | {+ 6.19 +}    | Dev-Ready         | Dev-Ready      | Additional fixes in v7.3 |
| GP PWM            | {+ 6.16 +}    | Dev-Ready         | Dev-Ready      | Additional driver fixes not upstream |
| Keypad            |               |                   |                |               |
| Regulator         | {+ 6.19 +}    | Dev-Ready         | Dev-Ready      | [Patch MT8196 v12](https://lore.kernel.org/all/20260511101355.122478-1-angelogioacchino.delregno@collabora.com/) |
| RNG               |               |                   |                |               |
| RTC               |               | Dev-Ready         | Dev-Ready      |               |
| SATA              | `N/A`         |                   |                |               |
| Soc Info          | TODO          |                   |                |               |
| Thermal           | {+ 7.0 +}     | Dev-Ready         | Dev-Ready      | Additional fixes in v7.3 |
| Timers            | {+ OK +}      |                   |                |               |
| UART              | {+ OK +}      | Dev-Ready         | Dev-Ready      |               |
| USB Host          |  Sent         | Dev-Ready         | Dev-Ready      | [Patch v3 MT8196](https://lore.kernel.org/all/20250215100615.808-1-chunfeng.yun@mediatek.com/) |
| USB Gadget (MTU3) | {+ 7.3 +}     | Dev-Ready         | Dev-Ready      |               |
| Watchdog          | {+ OK +}      | Dev-Ready         | Dev-Ready      |               |
| eMMC              | {+ 6.13 +}    |                   | `N/A`          |               |
| SDcard            | {+ 6.13 +}    | Dev-Ready         | Dev-Ready      |               |
| UFS               | Sent          | Dev-Ready         | Dev-Ready      | [Patch MT8196 v14](https://lore.kernel.org/all/20261016-mt8196-ufs-v14-0-e8d565e0cd45@collabora.com/) |
| Wifi              | `N/A`         | Dev-Ready         | Dev-Ready      |               |

