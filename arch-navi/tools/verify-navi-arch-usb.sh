#!/bin/bash
# Verify the flashed Navi Arch + KDE USB image (layout, GPT, partition payloads).
# Reads expected hashes/sizes from arch-navi/arch-rootfs/navi-arch-manifest.env.
# Usage: sudo arch-navi/tools/verify-navi-arch-usb.sh /dev/sdb
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV="${1:-/dev/sdb}"
MANIFEST="$ROOT/arch-rootfs/navi-arch-manifest.env"
KPART="$ROOT/boot/navi-arch.kpart"
[ -f "$MANIFEST" ] || { echo "ERROR: manifest missing: $MANIFEST" >&2; exit 1; }
# shellcheck disable=SC1090
. "$MANIFEST"
KPART_BYTES="${KPART_BYTES:-$(stat -c%s "$KPART")}"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: must run as root (sudo)" >&2; exit 1
fi
[ -b "$DEV" ] || { echo "ERROR: not a block device: $DEV" >&2; exit 1; }

fail=0
check_sha() {
  local name="$1" dev="$2" expected="$3" actual
  actual="$(sha256sum "$dev" | awk '{print $1}')"
  if [ "$actual" = "$expected" ]; then echo "OK   $name: $actual"; else echo "FAIL $name: got $actual expected $expected" >&2; fail=1; fi
}

echo "=== block layout ==="
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS "$DEV"
echo "=== GPT check ==="
sgdisk -v "$DEV"
sgdisk -p "$DEV" | sed -n '1,40p'
echo "=== ChromeOS kernel GPT attributes (required by depthcharge) ==="
check_attr() {
  local part="$1" want="$2" got
  got="$(sgdisk -i "$part" "$DEV" | sed -n 's/^Attribute flags: //p')"
  if [ "$got" = "$want" ]; then echo "OK   p$part attribute flags $got"; else echo "FAIL p$part attribute flags got $got expected $want" >&2; fail=1; fi
}
check_attr 1 012A000000000000
check_attr 2 001F000000000000
check_attr 3 0000000000000004

echo "=== partition hashes (from manifest) ==="
ROOTFS_ACTUAL="$(dd if="${DEV}4" bs=512 iflag=count_bytes,fullblock count="$ROOTFS_BYTES" status=none | sha256sum | awk '{print $1}')"
if [ "$ROOTFS_ACTUAL" = "$ROOTFS_SHA256" ]; then echo "OK   rootfs first $ROOTFS_BYTES bytes: $ROOTFS_ACTUAL"; else echo "FAIL rootfs first $ROOTFS_BYTES bytes: got $ROOTFS_ACTUAL expected $ROOTFS_SHA256" >&2; fail=1; fi
check_sha "bootpart partition (${DEV}3)" "${DEV}3" "$BOOTPART_SHA256"
for p in 1 2; do
  actual="$(dd if="${DEV}${p}" bs=512 iflag=count_bytes,fullblock count="$KPART_BYTES" status=none | sha256sum | awk '{print $1}')"
  if [ "$actual" = "$KPART_SHA256" ]; then echo "OK   kernel${p} first $KPART_BYTES bytes: $actual"; else echo "FAIL kernel${p} first $KPART_BYTES bytes: got $actual expected $KPART_SHA256" >&2; fail=1; fi
done
if [ "$(sha256sum "${DEV}1" | awk '{print $1}')" = "$(sha256sum "${DEV}2" | awk '{print $1}')" ]; then echo "OK   kernelA and kernelB full partitions match"; else echo "FAIL kernelA and kernelB full partitions differ" >&2; fail=1; fi
echo "=== filesystem labels ==="
[ "$(blkid -s LABEL -o value "${DEV}3" 2>/dev/null)" = "bootpart" ] && echo "OK   ${DEV}3 label bootpart" || { echo "FAIL ${DEV}3 label is not bootpart" >&2; fail=1; }
[ "$(blkid -s LABEL -o value "${DEV}4" 2>/dev/null)" = "rootpart" ] && echo "OK   ${DEV}4 label rootpart" || { echo "FAIL ${DEV}4 label is not rootpart" >&2; fail=1; }
if [ "$fail" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "VERIFICATION FAILED" >&2; exit 1; fi
