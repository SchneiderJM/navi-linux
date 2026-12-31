#!/bin/bash
# Populate arch-navi/firmware/lib/firmware/ from public upstream firmware
# sources. TI TAS2563 firmware is device-specific and not redistributed here;
# copy it from a read-only mounted ChromeOS ROOT-A image with --chromeos-root.
#
# Usage: fetch-firmware.sh [--chromeos-root DIR] [--tas-dir DIR] [--force]
#   --chromeos-root DIR  directory containing lib/firmware or usr/lib/firmware
#                        from a ChromeOS ROOT-A/recovery image (read-only)
#   --tas-dir DIR        directory directly containing tas2563RCA4.bin and
#                        tas2563_coef.bin
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
FW="$ROOT/firmware/lib/firmware"
CHROMEOS_ROOT=""
TAS_DIR=""
FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --chromeos-root) shift; CHROMEOS_ROOT="$1" ;;
    --tas-dir) shift; TAS_DIR="$1" ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "ERROR: unknown argument: $1" >&2; exit 1 ;;
  esac
  shift
done

LF="https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/plain"
WR="https://git.kernel.org/pub/scm/linux/kernel/git/sforshee/wireless-regdb.git/plain"
UPSTREAM_FILES=(
  "arm/mali/arch13.8/mali_csffw.bin"
  "mediatek/mt7925/BT_RAM_CODE_MT7925_1_1_hdr.bin"
  "mediatek/mt7925/WIFI_MT7925_PATCH_MCU_1_1_hdr.bin"
  "mediatek/mt7925/WIFI_RAM_CODE_MT7925_1_1.bin"
  "mediatek/mt8196/vcp.img"
  "rtl_nic/rtl8153a-2.fw"
  "rtl_nic/rtl8153a-3.fw"
  "rtl_nic/rtl8153a-4.fw"
  "rtl_nic/rtl8153b-2.fw"
  "rtl_nic/rtl8153c-1.fw"
)
mkdir -p "$FW"
command -v curl >/dev/null || { echo "ERROR: curl not found" >&2; exit 1; }
download() {
  local url="$1" rel="$2" dst="$FW/$2"
  if [ -f "$dst" ] && [ "$FORCE" = "0" ]; then
    echo "keep $rel"
    return
  fi
  mkdir -p "$(dirname "$dst")"
  echo "fetch $rel"
  curl -fsSL --retry 3 --connect-timeout 20 "$url/$rel" -o "$dst.tmp"
  mv "$dst.tmp" "$dst"
}
for f in "${UPSTREAM_FILES[@]}"; do download "$LF" "$f"; done
download "$WR" "regulatory.db"
download "$WR" "regulatory.db.p7s"

# TI TAS2563 firmware is extracted read-only from the device's ChromeOS image.
if [ -z "$TAS_DIR" ] && [ -n "$CHROMEOS_ROOT" ]; then
  for cand in "$CHROMEOS_ROOT/lib/firmware" "$CHROMEOS_ROOT/usr/lib/firmware" "$CHROMEOS_ROOT/opt/google" "$CHROMEOS_ROOT"; do
    if [ -f "$cand/tas2563RCA4.bin" ] && [ -f "$cand/tas2563_coef.bin" ]; then
      TAS_DIR="$cand"; break
    fi
  done
  if [ -z "$TAS_DIR" ]; then
    TAS_DIR="$(find "$CHROMEOS_ROOT" -maxdepth 6 -type f \( -name tas2563RCA4.bin -o -name tas2563_coef.bin \) -printf '%h\n' 2>/dev/null | sort -u | head -1 || true)"
  fi
fi
if [ ! -f "$FW/tas2563RCA4.bin" ] || [ ! -f "$FW/tas2563_coef.bin" ]; then
  if [ -n "$TAS_DIR" ] && [ -f "$TAS_DIR/tas2563RCA4.bin" ] && [ -f "$TAS_DIR/tas2563_coef.bin" ]; then
    cp "$TAS_DIR/tas2563RCA4.bin" "$TAS_DIR/tas2563_coef.bin" "$FW/"
    echo "copied TI TAS2563 firmware from $TAS_DIR"
  else
    echo "WARNING: TI TAS2563 firmware not found." >&2
    echo "Not redistributed in this repo; extract read-only from a matching ChromeOS ROOT-A image" >&2
    echo "(or pass --tas-dir DIR). Expected: tas2563RCA4.bin and tas2563_coef.bin in $FW" >&2
    echo "See docs/ASSETS.md for details and hashes." >&2
    exit 2
  fi
fi
echo "Firmware ready in $FW"
echo "Note: upstream linux-firmware/wireless-regdb files may be newer than the"
echo "exact versions validated on device; expected hashes are documented in docs/ASSETS.md."
