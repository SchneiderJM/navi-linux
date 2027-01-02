#!/bin/bash
# Build the Navi live installer Qt6 Widgets GUI for the aarch64 rootfs.
# Usage: build-navi-installer.sh [ROOTFS_DIR [OUTPUT]]
# Default output: <ROOTFS>/usr/local/lib/navi-installer/navi-installer
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$ROOT/installer/navi-installer.cpp"
ROOTFS="${1:-$ROOT/arch-rootfs/rootfs}"
OUT="${2:-$ROOTFS/usr/local/lib/navi-installer/navi-installer}"

[ -f "$SRC" ] || { echo "ERROR: installer source not found: $SRC" >&2; exit 1; }
[ -d "$ROOTFS/usr/include" ] && [ -d "$ROOTFS/usr/lib" ] || {
  echo "ERROR: target rootfs not complete: $ROOTFS" >&2; exit 1
}
CXX="${CXX:-clang++}"
command -v "$CXX" >/dev/null 2>&1 || { echo "ERROR: host $CXX not found" >&2; exit 1; }

QT_INCS=(
  -I"$ROOTFS/usr/include/qt6"
  -I"$ROOTFS/usr/include/qt6/QtCore"
  -I"$ROOTFS/usr/include/qt6/QtGui"
  -I"$ROOTFS/usr/include/qt6/QtWidgets"
)
LIBS=( -lQt6Widgets -lQt6Gui -lQt6Core )

CXXROOT="$(ls -d "$ROOTFS/usr/include/c++"/* 2>/dev/null | head -1 || true)"
CXXARCH=""
if [ -n "$CXXROOT" ]; then
  CXXARCH="$(find "$CXXROOT" -maxdepth 1 -mindepth 1 -type d -name 'aarch64*' | head -1 || true)"
fi
[ -n "$CXXROOT" ] && [ -n "$CXXARCH" ] || {
  echo "ERROR: aarch64 libstdc++ headers not found under $ROOTFS/usr/include/c++" >&2
  exit 1
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$(dirname "$OUT")"
"$CXX" --target=aarch64-unknown-linux-gnu --sysroot="$ROOTFS" -fuse-ld=lld \
  -std=c++20 -O2 -fPIC -I"$ROOTFS/usr/include" \
  "${QT_INCS[@]}" \
  -isystem "$CXXROOT" -isystem "$CXXARCH" \
  "$SRC" \
  -L"$ROOTFS/usr/lib" -Wl,--sysroot="$ROOTFS" \
  -Wl,-rpath-link,"$ROOTFS/usr/lib" \
  -o "$TMP/navi-installer" "${LIBS[@]}"
install -m 0755 "$TMP/navi-installer" "$OUT"
echo "Built Navi installer: $OUT"
