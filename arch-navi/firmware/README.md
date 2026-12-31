# Local firmware directory

The `lib/firmware/` payload here is **gitignored** and not redistributed in
this repository. Populate it before building with
`arch-navi/tools/fetch-firmware.sh`; see `docs/ASSETS.md` for the full table
of required files, upstream links, provenance, and validated SHA-256 hashes.

Required files (relative to `lib/firmware/`):

- `arm/mali/arch13.8/mali_csffw.bin`
- `mediatek/mt7925/BT_RAM_CODE_MT7925_1_1_hdr.bin`
- `mediatek/mt7925/WIFI_MT7925_PATCH_MCU_1_1_hdr.bin`
- `mediatek/mt7925/WIFI_RAM_CODE_MT7925_1_1.bin`
- `mediatek/mt8196/vcp.img`
- `regulatory.db`, `regulatory.db.p7s`
- `rtl_nic/rtl8153a-2.fw`, `rtl8153a-3.fw`, `rtl8153a-4.fw`,
  `rtl8153b-2.fw`, `rtl8153c-1.fw`
- `tas2563RCA4.bin`, `tas2563_coef.bin` (extract read-only from a matching
  ChromeOS ROOT-A/recovery image; not redistributed here)

`build-arch-image.sh` / `apply-arch-overlay.sh` sync this directory into the
rootfs `/usr/lib/firmware` and the initrd. Firmware blobs stay local/gitignored.
