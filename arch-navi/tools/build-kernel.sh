#!/bin/bash
# Fetch the upstream MTK Genio/Navi kernel baseline, apply the local series in
# arch-navi/kernel/patch-series-audio_bringup/, build Image + DTBs, and copy
# them into arch-navi/boot/ for build-arch-image.sh.
#
# Usage: build-kernel.sh [--src DIR] [--build DIR] [--jobs N]
# Env:   NAVI_KERNEL_SRC (default arch-navi/kernel/linux-mtk-wip)
#        NAVI_KERNEL_UPSTREAM (default https://gitlab.collabora.com/mediatek/aiot/linux.git)
#        CROSS_COMPILE (default aarch64-linux-gnu-)
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
SRC="${NAVI_KERNEL_SRC:-$ROOT/kernel/linux-mtk-wip}"
BUILD="${NAVI_KERNEL_BUILD:-$ROOT/kernel/build-wip}"
UPSTREAM="${NAVI_KERNEL_UPSTREAM:-https://gitlab.collabora.com/mediatek/aiot/linux.git}"
JOBS="$(nproc 2>/dev/null || echo 4)"
while [ $# -gt 0 ]; do
  case "$1" in
    --src) shift; SRC="$1" ;;
    --build) shift; BUILD="$1" ;;
    --jobs) shift; JOBS="$1" ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "ERROR: unknown argument: $1" >&2; exit 1 ;;
  esac
  shift
done

BASE="$(tr -d '[:space:]' < "$ROOT/kernel/kernel-baseline")"
CONFIG="$ROOT/kernel/kernel.config-wip95"
SERIES="$ROOT/kernel/patch-series-audio_bringup"
OUT="$ROOT/boot"
CROSS="${CROSS_COMPILE:-aarch64-linux-gnu-}"
[ -n "$BASE" ] && [ -f "$CONFIG" ] || { echo "ERROR: kernel metadata/config missing" >&2; exit 1; }
command -v git >/dev/null || { echo "ERROR: git not found" >&2; exit 1; }
command -v "${CROSS}gcc" >/dev/null || { echo "ERROR: cross compiler ${CROSS}gcc not found (set CROSS_COMPILE)" >&2; exit 1; }

if [ ! -d "$SRC/.git" ]; then
  echo "=== Cloning upstream kernel baseline $BASE ==="
  mkdir -p "$(dirname "$SRC")"
  git clone --filter=blob:none --no-checkout "$UPSTREAM" "$SRC"
  if ! git -C "$SRC" cat-file -e "$BASE^{commit}" 2>/dev/null; then
    git -C "$SRC" fetch --depth=200 origin "$BASE" 2>/dev/null || git -C "$SRC" fetch origin
  fi
  git -C "$SRC" checkout --detach "$BASE"
fi

if ! compgen -G "$SERIES/0001-*.patch" >/dev/null; then
  echo "ERROR: patch series missing: $SERIES" >&2; exit 1
fi

HEAD="$(git -C "$SRC" rev-parse HEAD 2>/dev/null || true)"
if [ "$HEAD" = "$BASE" ]; then
  echo "=== Applying local patch series on baseline $BASE ==="
  git -C "$SRC" am --3way "$SERIES"/0*.patch
elif [ -n "$HEAD" ] && git -C "$SRC" merge-base --is-ancestor "$BASE" HEAD 2>/dev/null; then
  echo "=== Using existing kernel tree at $HEAD (contains baseline $BASE) ==="
else
  echo "ERROR: $SRC is not at baseline $BASE or a descendant; reset/fetch it or pass --src" >&2
  exit 1
fi

echo "=== Building kernel Image + DTBs ==="
mkdir -p "$BUILD" "$OUT"
cp "$CONFIG" "$BUILD/.config"
make -C "$SRC" O="$BUILD" ARCH=arm64 CROSS_COMPILE="$CROSS" olddefconfig
make -C "$SRC" O="$BUILD" ARCH=arm64 CROSS_COMPILE="$CROSS" -j"$JOBS" Image dtbs

cp "$BUILD/arch/arm64/boot/Image" "$OUT/Image-wip95"
for sku in 0 1 2 5; do
  dtb="$BUILD/arch/arm64/boot/dts/mediatek/mt8196-rauru-navi-sku${sku}.dtb"
  if [ -f "$dtb" ]; then
    cp "$dtb" "$OUT/dtb-sku${sku}.dtb"
  elif [ -f "$BUILD/arch/arm64/boot/dts/mediatek/mt8196-rauru-navi.dtb" ] && [ "$sku" = 5 ]; then
    cp "$BUILD/arch/arm64/boot/dts/mediatek/mt8196-rauru-navi.dtb" "$OUT/dtb-sku5.dtb"
  else
    echo "ERROR: expected DTB missing: $dtb" >&2; exit 1
  fi
done
echo "Kernel artifacts installed: $OUT/Image-wip95 and $OUT/dtb-sku{0,1,2,5}.dtb"
