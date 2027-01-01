#!/bin/bash
# Read-only backup of Navi internal UFS GPT headers/partition metadata.
# Usage: sudo arch-navi/tools/backup-ufs-gpt.sh [/dev/sda] OUTDIR
set -euo pipefail
DEV="${1:-/dev/sda}"
OUT="${2:?usage: backup-ufs-gpt.sh [/dev/sda] OUTDIR}"
[ -b "$DEV" ] || { echo "ERROR: not a block device: $DEV" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || { echo "ERROR: run as root (read-only access)" >&2; exit 1; }
BASE="$(basename "$DEV")"
SYS="/sys/class/block/$BASE"
SS="$(cat "$SYS/queue/logical_block_size")"
SIZE512="$(cat "$SYS/size")"
BYTES=$((SIZE512 * 512))
SECTORS=$((BYTES / SS))
[ "$SS" -ge 512 ] || { echo "ERROR: bad sector size: $SS" >&2; exit 1; }
[ "$SECTORS" -gt 68 ] || { echo "ERROR: disk too small" >&2; exit 1; }
mkdir -p "$OUT"
{
  echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "device=$DEV"
  echo "logical_sector_size=$SS"
  echo "size_bytes=$BYTES"
  echo "total_logical_sectors=$SECTORS"
  echo '--- lsblk ---'
  lsblk -o NAME,START,SIZE,TYPE,FSTYPE,LABEL,PARTLABEL,PARTUUID,PARTTYPE,UUID,MOUNTPOINTS "$DEV" 2>&1 || true
  echo '--- blkid ---'
  blkid "${DEV}"?* 2>&1 || true
  echo '--- sfdisk dump ---'
  sfdisk -d "$DEV" 2>&1 || true
  echo '--- fdisk -l ---'
  fdisk -l "$DEV" 2>&1 || true
} > "$OUT/${BASE}-metadata.txt"
# Primary + backup GPT (34 logical sectors each covers PMBR/GPT header/entries).
dd if="$DEV" of="$OUT/${BASE}-gpt-head.bin" bs="$SS" count=34 status=none
dd if="$DEV" of="$OUT/${BASE}-gpt-tail.bin" bs="$SS" skip=$((SECTORS - 34)) count=34 status=none
sha256sum "$OUT/${BASE}-metadata.txt" "$OUT/${BASE}-gpt-head.bin" "$OUT/${BASE}-gpt-tail.bin" \
  > "$OUT/${BASE}-SHA256SUMS"
echo "Read-only GPT backup saved to $OUT"
cat "$OUT/${BASE}-SHA256SUMS"
