#!/bin/bash
# Quick non-destructive check of local build inputs required by
# build-arch-image.sh. Prints how to obtain anything missing.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
MISS=0
need() { [ -e "$1" ] || { echo "MISSING $2"; MISS=$((MISS+1)); }; }
need "$ROOT/arch-rootfs/rootfs/usr/bin/pacman" "rootfs tree (bootstrap-arch-rootfs.sh)"
need "$ROOT/boot/Image-wip95" "kernel Image (tools/build-kernel.sh)"
for sku in 0 1 2 5; do need "$ROOT/boot/dtb-sku${sku}.dtb" "kernel DTB sku$sku (tools/build-kernel.sh)"; done
for f in \
  arm/mali/arch13.8/mali_csffw.bin \
  mediatek/mt7925/BT_RAM_CODE_MT7925_1_1_hdr.bin \
  mediatek/mt7925/WIFI_MT7925_PATCH_MCU_1_1_hdr.bin \
  mediatek/mt7925/WIFI_RAM_CODE_MT7925_1_1.bin \
  mediatek/mt8196/vcp.img \
  regulatory.db regulatory.db.p7s \
  rtl_nic/rtl8153a-2.fw rtl_nic/rtl8153a-3.fw rtl_nic/rtl8153a-4.fw \
  rtl_nic/rtl8153b-2.fw rtl_nic/rtl8153c-1.fw \
  tas2563RCA4.bin tas2563_coef.bin; do
  need "$ROOT/firmware/lib/firmware/$f" "firmware/$f (tools/fetch-firmware.sh, docs/ASSETS.md)"
done
if ! command -v mksquashfs >/dev/null 2>&1; then
  echo "NOTE: mksquashfs not found (needed for build-live-image.sh; install squashfs-tools)" >&2
fi
if [ "$MISS" -gt 0 ]; then
  echo "Missing build inputs: $MISS (see docs/BUILDING.md and docs/ASSETS.md)" >&2
  exit 1
fi
echo "OK: local build inputs present"
