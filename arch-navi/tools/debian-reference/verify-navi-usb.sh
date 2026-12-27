#!/bin/bash
# Verify the flashed Navi USB full image (layout, GPT, partition contents).
# Usage: sudo work/verify-navi-usb.sh /dev/sdb
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEV="${1:-/dev/sdb}"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: must run as root (sudo)" >&2
  exit 1
fi
[ -b "$DEV" ] || { echo "ERROR: not a block device: $DEV" >&2; exit 1; }

KPART="$ROOT/work/fit-wip95/navi-debug.kpart"
ROOTFS_SHA="c6534c9de01e9da42cb2b547cd1e0ea58b87cc6d3a9afc059a45ad414ffefe09"
ROOTFS_BYTES="3270508544"
BOOTPART_SHA="627c3e36ad7a4610a74904eb9e7153be93cffcf483f25520e21a516f26ab65f8"
KPART_SHA="a4afb65fe6bcb9594db4990887b54c0f431ba30b3aee7678a966fef4752d845d"
KPART_BYTES="$(stat -c%s "$KPART")"

fail=0
check_sha() {
  local name="$1" dev="$2" expected="$3"
  local actual
  actual="$(sha256sum "$dev" | awk '{print $1}')"
  if [ "$actual" = "$expected" ]; then
    echo "OK   $name: $actual"
  else
    echo "FAIL $name: got $actual expected $expected" >&2
    fail=1
  fi
}

echo "=== block layout ==="
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS "$DEV"

echo "=== GPT check ==="
sgdisk -v "$DEV"
sgdisk -p "$DEV" | sed -n '1,40p'

echo "=== partition hashes ==="
ROOTFS_ACTUAL="$(dd if="${DEV}4" bs=1M iflag=count_bytes,fullblock count="$ROOTFS_BYTES" status=none | sha256sum | awk '{print $1}')"
if [ "$ROOTFS_ACTUAL" = "$ROOTFS_SHA" ]; then
  echo "OK   rootfs first $ROOTFS_BYTES bytes: $ROOTFS_ACTUAL"
else
  echo "FAIL rootfs first $ROOTFS_BYTES bytes: got $ROOTFS_ACTUAL expected $ROOTFS_SHA" >&2
  fail=1
fi
check_sha "bootpart partition ($DEV""3)" "${DEV}3" "$BOOTPART_SHA"

for p in 1 2; do
  actual="$(dd if="${DEV}${p}" bs=1M iflag=count_bytes,fullblock count="$KPART_BYTES" status=none | sha256sum | awk '{print $1}')"
  if [ "$actual" = "$KPART_SHA" ]; then
    echo "OK   kernel${p} first $KPART_BYTES bytes: $actual"
  else
    echo "FAIL kernel${p} first $KPART_BYTES bytes: got $actual expected $KPART_SHA" >&2
    fail=1
  fi
done

if [ "$(sha256sum "${DEV}1" | awk '{print $1}')" = "$(sha256sum "${DEV}2" | awk '{print $1}')" ]; then
  echo "OK   kernelA and kernelB full partitions match"
else
  echo "FAIL kernelA and kernelB full partitions differ" >&2
  fail=1
fi

if [ "$fail" -eq 0 ]; then
  echo "VERIFY PASS"
else
  echo "VERIFY FAIL" >&2
  exit 1
fi
