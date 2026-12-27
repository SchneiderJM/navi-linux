#!/bin/bash
# Safely flash the Navi Arch + KDE full-disk image to a USB device.
# Usage: sudo arch-navi/tools/flash-navi-arch-image.sh /dev/sdX [image]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV="${1:?Usage: sudo $0 /dev/sdX [image]}"
IMAGE="${2:-$ROOT/arch-rootfs/navi-arch-kde.img}"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: must run as root (sudo)" >&2
  exit 1
fi
[ -b "$DEV" ] || { echo "ERROR: not a block device: $DEV" >&2; exit 1; }
[ -f "$IMAGE" ] || { echo "ERROR: image not found: $IMAGE" >&2; exit 1; }

TYPE="$(lsblk -dn -o TYPE "$DEV" | tr -d ' ')"
TRAN="$(lsblk -dn -o TRAN "$DEV" | tr -d ' ')"
[ "$TYPE" = "disk" ] || { echo "ERROR: $DEV is not a whole disk" >&2; exit 1; }
[ "$TRAN" = "usb" ] || { echo "ERROR: $DEV transport is '$TRAN', expected 'usb'" >&2; exit 1; }

if lsblk -nr -o MOUNTPOINT "$DEV" | sed '/^$/d' | grep -q .; then
  echo "ERROR: $DEV or a partition is mounted:" >&2
  lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$DEV" >&2
  exit 1
fi

IMG_BYTES="$(stat -c%s "$IMAGE")"
DEV_BYTES="$(blockdev --getsize64 "$DEV")"
if [ "$DEV_BYTES" -lt "$IMG_BYTES" ]; then
  echo "ERROR: device ($DEV_BYTES bytes) smaller than image ($IMG_BYTES bytes)" >&2
  exit 1
fi

echo "Target device:"
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS "$DEV"
echo "Image: $IMAGE ($IMG_BYTES bytes)"
IMG_SHA="$(sha256sum "$IMAGE" | awk '{print $1}')"
echo "Image sha256: $IMG_SHA"
if [ -z "${EXPECTED_SHA256:-}" ] && [ -f "$ROOT/arch-rootfs/navi-arch-manifest.env" ]; then
  # shellcheck disable=SC1091
  . "$ROOT/arch-rootfs/navi-arch-manifest.env"
  EXPECTED_SHA256="${IMAGE_SHA256:-}"
fi
if [ -n "${EXPECTED_SHA256:-}" ] && [ "$IMG_SHA" != "$EXPECTED_SHA256" ]; then
  echo "ERROR: image sha256 mismatch (expected $EXPECTED_SHA256)" >&2
  exit 1
fi

echo "Writing image to $DEV ..."
dd if="$IMAGE" of="$DEV" bs=4M conv=fsync status=progress
sync

echo "Verifying readback of first $IMG_BYTES bytes ..."
READ_SHA="$(dd if="$DEV" bs=1M iflag=count_bytes,fullblock count="$IMG_BYTES" status=none | sha256sum | awk '{print $1}')"
echo "Readback sha256: $READ_SHA"
if [ "$READ_SHA" != "$IMG_SHA" ]; then
  echo "ERROR: readback sha256 mismatch" >&2
  exit 1
fi
echo "Readback matches image."

if command -v sgdisk >/dev/null 2>&1; then
  echo "Moving backup GPT to end of device ..."
  sgdisk -e "$DEV" >/dev/null
  if command -v parted >/dev/null 2>&1; then
    echo "Growing rootfs partition 4 to end of device ..."
    parted -s "$DEV" resizepart 4 100%
  fi
  sgdisk -v "$DEV" || true
fi
partprobe "$DEV" 2>/dev/null || true
sync
echo "Done. Final layout:"
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS "$DEV"
