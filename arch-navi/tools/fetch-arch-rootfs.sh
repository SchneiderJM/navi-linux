#!/bin/bash
# Download the official Arch Linux ARM aarch64 rootfs tarball into the
# gitignored cache used by bootstrap-arch-rootfs.sh.
# Usage: fetch-arch-rootfs.sh [--force]
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
CACHE="$ROOT/arch-rootfs/cache"
TAR="$CACHE/ArchLinuxARM-aarch64-latest.tar.gz"
URL="${NAVI_ALARM_URL:-http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz}"
FORCE=0
case "${1:-}" in
  --force) FORCE=1 ;;
  -h|--help) echo "Usage: fetch-arch-rootfs.sh [--force]"; exit 0 ;;
  "") ;;
  *) echo "ERROR: unknown argument: $1" >&2; exit 1 ;;
esac
mkdir -p "$CACHE"
if [ -f "$TAR" ] && [ "$FORCE" = "0" ]; then
  echo "Already present: $TAR"
else
  command -v curl >/dev/null || { echo "ERROR: curl not found" >&2; exit 1; }
  echo "Downloading $URL"
  curl -fL --retry 3 --connect-timeout 20 -o "$TAR.tmp" "$URL"
  mv "$TAR.tmp" "$TAR"
fi
(cd "$CACHE" && sha256sum "$(basename "$TAR")" > "$(basename "$TAR").sha256")
echo "Tarball: $TAR"
cat "$TAR.sha256"
echo "Note: the ALARM 'latest' tarball changes over time; bootstrap resolves packages from the repositories at build time."
