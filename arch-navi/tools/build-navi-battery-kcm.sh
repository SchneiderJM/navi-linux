#!/bin/bash
# Build the Navi battery charge-limit KDE System Settings (KCM) plugin.
#
# The plugin uses the public KF6 KCModule / KPluginFactory API and is built
# from source at image/overlay apply time so it stays ABI-matched to whatever
# Qt6/KF6 versions are in the rootfs tree. Compiled output is installed as an
# extra file under /usr/lib/qt6/plugins/plasma/kcms/systemsettings/ and is not
# owned by any KDE package, so KDE package updates do not overwrite it.
#
# Usage:
#   build-navi-battery-kcm.sh [--host [OUTPUT]] [ROOTFS_DIR [OUTPUT_SO]]
#   --host builds a native x86_64 plugin for development/offline smoke tests.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$ROOT/kde-kcm/navi-battery-kcm"
HOST=0
if [ "${1:-}" = "--host" ]; then
  HOST=1
  shift
fi

if [ ! -d "$SRC" ] || [ ! -f "$SRC/navi_battery_kcm.cpp" ]; then
  echo "ERROR: KCM source not found: $SRC" >&2
  exit 1
fi

if [ "$HOST" = "1" ]; then
  ROOTFS=""
  OUT="${1:-/tmp/kcm_navi_battery.so}"
else
  ROOTFS="${1:-$ROOT/arch-rootfs/rootfs}"
  OUT="${2:-$ROOTFS/usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_navi_battery.so}"
  [ -d "$ROOTFS/usr/include" ] && [ -d "$ROOTFS/usr/lib" ] || {
    echo "ERROR: target rootfs not complete: $ROOTFS" >&2
    exit 1
  }
fi

CXX="${CXX:-clang++}"
command -v "$CXX" >/dev/null 2>&1 || {
  echo "ERROR: host $CXX not found (needed to cross-build the KCM plugin)" >&2
  exit 1
}

MOC=""
for cand in /usr/lib/qt6/moc moc-qt6 /usr/lib/qt6/libexec/moc moc; do
  if [ -x "$cand" ] || command -v "$cand" >/dev/null 2>&1; then
    path="$cand"
    command -v "$path" >/dev/null 2>&1 || path="$cand"
    ver="$("$path" --version 2>&1 || true)"
    case "$ver" in
      *"moc 6."*) MOC="$path"; break ;;
    esac
  fi
done
if [ -z "$MOC" ]; then
  echo "ERROR: Qt6 moc not found (need Qt6 moc, e.g. /usr/lib/qt6/moc)" >&2
  exit 1
fi

KPREFIX=""
if [ "$HOST" = "1" ]; then
  KPREFIX="/usr"
else
  KPREFIX="$ROOTFS/usr"
fi

QT_INCS=(
  -I"$KPREFIX/include/qt6"
  -I"$KPREFIX/include/qt6/QtCore"
  -I"$KPREFIX/include/qt6/QtGui"
  -I"$KPREFIX/include/qt6/QtWidgets"
)
KF_INCS=(
  -I"$KPREFIX/include/KF6/KCMUtils"
  -I"$KPREFIX/include/KF6/KCMUtilsCore"
  -I"$KPREFIX/include/KF6/KCoreAddons"
)

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

MOC_ARGS=("${QT_INCS[@]}" "${KF_INCS[@]}" -I"$SRC")
"$MOC" "${MOC_ARGS[@]}" "$SRC/navi_battery_kcm.h" -o "$TMP/moc_navi_battery_kcm.cpp"
"$MOC" "${MOC_ARGS[@]}" "$SRC/navi_battery_kcm.cpp" -o "$TMP/navi_battery_kcm.moc"

COMMON=( -std=c++20 -fPIC -shared -O2 -I"$SRC" -I"$TMP" "${QT_INCS[@]}" "${KF_INCS[@]}" )
LIBS=( -lKF6KCMUtils -lKF6KCMUtilsCore -lKF6CoreAddons -lQt6Widgets -lQt6Gui -lQt6Core )

if [ "$HOST" = "1" ]; then
  "$CXX" "${COMMON[@]}" \
    "$SRC/navi_battery_kcm.cpp" "$TMP/moc_navi_battery_kcm.cpp" \
    -o "$TMP/kcm_navi_battery.so" "${LIBS[@]}"
else
  CXXROOT="$(ls -d "$ROOTFS/usr/include/c++"/* 2>/dev/null | head -1 || true)"
  CXXARCH=""
  if [ -n "$CXXROOT" ]; then
    CXXARCH="$(find "$CXXROOT" -maxdepth 1 -mindepth 1 -type d -name 'aarch64*' | head -1 || true)"
  fi
  [ -n "$CXXROOT" ] && [ -n "$CXXARCH" ] || {
    echo "ERROR: aarch64 libstdc++ headers not found under $ROOTFS/usr/include/c++" >&2
    exit 1
  }
  "$CXX" --target=aarch64-unknown-linux-gnu --sysroot="$ROOTFS" -fuse-ld=lld \
    "${COMMON[@]}" \
    -isystem "$CXXROOT" -isystem "$CXXARCH" -isystem "$ROOTFS/usr/include" \
    "$SRC/navi_battery_kcm.cpp" "$TMP/moc_navi_battery_kcm.cpp" \
    -L"$ROOTFS/usr/lib" -Wl,--sysroot="$ROOTFS" \
    -Wl,-rpath-link,"$ROOTFS/usr/lib" \
    -o "$TMP/kcm_navi_battery.so" "${LIBS[@]}"
fi

mkdir -p "$(dirname "$OUT")"
install -m 0755 "$TMP/kcm_navi_battery.so" "$OUT"
echo "Built battery KCM plugin: $OUT"
