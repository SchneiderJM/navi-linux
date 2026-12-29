#!/bin/bash
# Refresh generated kernel metadata after commits/rebase:
#   - regenerates git-format-patch series into work/ and arch-navi/ mirrors
#   - writes the current baseline..HEAD diff into the recorded kernel-source.patch files
#   - runs check-kernel.sh
# Does not touch kernel source, images, or the device.
# Usage: arch-navi/tools/refresh-kernel-metadata.sh [kernel-tree]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
K="${1:-$ROOT/kernel/linux-mtk-wip}"
BASELINE_FILE="$ROOT/kernel/kernel-baseline"
BASELINE="$(tr -d '[:space:]' < "$BASELINE_FILE")"
WORK_SERIES="$PROJECT/work/patch-series-audio_bringup"
ARCH_SERIES="$ROOT/kernel/patch-series-audio_bringup"
SOURCE_PATCH="$ROOT/kernel/wip95-build/kernel-source.patch"
WORK_PATCH="$PROJECT/work/builds/wip95/kernel-source.patch"

[ -d "$K/.git" ] || { echo "ERROR: not a git tree: $K" >&2; exit 1; }
[ -z "$(git -C "$K" status --porcelain)" ] || { echo "ERROR: kernel tree not clean: $K" >&2; exit 1; }
[ "${#BASELINE}" = 40 ] || { echo "ERROR: invalid baseline SHA in $BASELINE_FILE" >&2; exit 1; }

mkdir -p "$WORK_SERIES" "$ARCH_SERIES" "$(dirname "$SOURCE_PATCH")"
find "$WORK_SERIES" -maxdepth 1 -name '*.patch' -delete
find "$ARCH_SERIES" -maxdepth 1 -name '*.patch' -delete
git -C "$K" format-patch --no-signature -o "$WORK_SERIES" "$BASELINE..HEAD" >/dev/null
cp -a "$WORK_SERIES"/*.patch "$ARCH_SERIES"/
git -C "$K" diff "$BASELINE"..HEAD > "$SOURCE_PATCH"
if [ -d "$PROJECT/work/builds/wip95" ]; then
  cp "$SOURCE_PATCH" "$WORK_PATCH"
fi

sha256sum "$SOURCE_PATCH"
"$ROOT/tools/check-kernel.sh" "$K"
