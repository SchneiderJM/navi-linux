#!/bin/bash
# Verify the flashed Navi live/installer USB image (GPT, kparts, media
# filesystem, embedded live squashfs and target btrfs image).
# Usage: sudo arch-navi/tools/verify-navi-live-usb.sh /dev/sdb
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV="${1:-/dev/sdb}"
MAN="$ROOT/arch-rootfs/navi-live-manifest.env"
[ -f "$MAN" ] || { echo "ERROR: manifest missing: $MAN" >&2; exit 1; }
# shellcheck disable=SC1090
. "$MAN"
if [ "$(id -u)" -ne 0 ]; then echo "ERROR: must run as root (sudo)" >&2; exit 1; fi
[ -b "$DEV" ] || { echo "ERROR: not a block device: $DEV" >&2; exit 1; }

fail=0
failmsg() { echo "FAIL $*" >&2; fail=1; }
check_sha() {
  local label="$1" path="$2" want="$3" got
  got="$(sha256sum "$path" | awk '{print $1}')"
  if [ "$got" = "$want" ]; then echo "OK   $label: $got"; else failmsg "$label: got $got expected $want"; fi
}
check_prefix_sha() {
  local label="$1" dev="$2" bytes="$3" want="$4" got
  got="$(dd if="$dev" bs=1M iflag=count_bytes,fullblock count="$bytes" status=none | sha256sum | awk '{print $1}')"
  if [ "$got" = "$want" ]; then echo "OK   $label first $bytes bytes: $got"; else failmsg "$label: got $got expected $want"; fi
}
check_attr() {
  local part="$1" want="$2" got
  got="$(sgdisk -i "$part" "$DEV" | sed -n 's/^Attribute flags: //p')"
  if [ "$got" = "$want" ]; then echo "OK   p$part attribute flags $got"; else failmsg "p$part attribute flags got $got expected $want"; fi
}

echo "=== block layout ==="
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS "$DEV"
echo "=== GPT check ==="
sgdisk -v "$DEV"
sgdisk -p "$DEV" | sed -n '1,40p'
echo "=== partition attributes ==="
check_attr 1 010F000000000000
check_attr 2 010F000000000000

echo "=== partition payload hashes ==="
check_prefix_sha "KernelA live kpart" "${DEV}1" "$LIVE_KPART_BYTES" "$LIVE_KPART_SHA256"
check_prefix_sha "KernelB live kpart" "${DEV}2" "$LIVE_KPART_BYTES" "$LIVE_KPART_SHA256"
check_prefix_sha "live media ext4" "${DEV}3" "$MEDIA_BYTES" "$MEDIA_SHA256"
[ "$(blkid -s LABEL -o value "${DEV}3" 2>/dev/null)" = "navi-live" ] && echo "OK   ${DEV}3 label navi-live" || failmsg "${DEV}3 label is not navi-live"

echo "=== embedded media files ==="
MNT="$(mktemp -d)"
cleanup() { umount "$MNT" 2>/dev/null || true; rmdir "$MNT" 2>/dev/null || true; }
trap cleanup EXIT
mount -t ext4 -o ro,noload "${DEV}3" "$MNT"
check_sha "live/rootfs.squashfs" "$MNT/live/rootfs.squashfs" "$LIVE_SQ_SHA256"
check_sha "target/rootfs.btrfs" "$MNT/target/rootfs.btrfs" "$TARGET_SHA256"

if [ "$fail" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "VERIFICATION FAILED" >&2; exit 1; fi
