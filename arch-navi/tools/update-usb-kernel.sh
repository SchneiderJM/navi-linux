#!/bin/bash
# Update/rollback boot assets on an existing Navi Arch USB disk or full GPT
# image file, using ChromeOS KernelA/KernelB A/B slots and the shared bootpart.
# Safe by default: --dry-run validates and prints actions without writing.
#
# Usage:
#   sudo arch-navi/tools/update-usb-kernel.sh TARGET --slot A|B [--kpart FILE]
#        [--bootpart FILE] [--backup DIR] [--dry-run]
#   sudo arch-navi/tools/update-usb-kernel.sh TARGET --rollback BACKUP_DIR [--dry-run]
#   arch-navi/tools/update-usb-kernel.sh --help
#
# TARGET is a whole unmounted USB disk (e.g. /dev/sdb) or a regular full GPT
# image file (e.g. arch-navi/arch-rootfs/navi-arch-kde.img). Internal disks are
# refused. A backup of the target kernel slot, bootpart and GPT kernel
# attributes is written before any modification; --rollback restores them.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"

usage() { sed -n '2,15p' "$0"; exit 2; }

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  sed -n '2,15p' "$0"; exit 0
fi
TARGET="${1:-}"
[ -n "$TARGET" ] || usage
shift
SLOT=""
KPAT="${ROOT}/boot/navi-arch.kpart"
BOOTPART=""
BACKUP=""
ROLLBACK=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --slot) SLOT="${2:?missing slot}"; shift 2 ;;
    --kpart) KPAT="${2:?missing kpart path}"; shift 2 ;;
    --bootpart) BOOTPART="${2:?missing bootpart image}"; shift 2 ;;
    --backup) BACKUP="${2:?missing backup dir}"; shift 2 ;;
    --rollback) ROLLBACK="${2:?missing backup dir}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage ;;
    *) echo "ERROR: unknown argument: $1" >&2; usage ;;
  esac
done

is_regular=0
is_block=0
if [ -f "$TARGET" ]; then
  is_regular=1
elif [ -b "$TARGET" ]; then
  is_block=1
else
  echo "ERROR: target is neither a regular image file nor a block device: $TARGET" >&2
  exit 1
fi

if [ "$is_block" = 1 ]; then
  if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: root required for block device target" >&2
    exit 1
  fi
  type="$(lsblk -dn -o TYPE "$TARGET" | tr -d ' ')"
  tran="$(lsblk -dn -o TRAN "$TARGET" | tr -d ' ')"
  [ "$type" = "disk" ] || { echo "ERROR: $TARGET is not a whole disk" >&2; exit 1; }
  [ "$tran" = "usb" ] || { echo "ERROR: refusing non-USB block device $TARGET (TRAN=$tran)" >&2; exit 1; }
  if lsblk -nr -o MOUNTPOINT "$TARGET" | sed '/^$/d' | grep -q .; then
    echo "ERROR: $TARGET or a partition is mounted" >&2
    exit 1
  fi
  ss="$(blockdev --getss "$TARGET")"
  [ "$ss" = 512 ] || { echo "ERROR: $TARGET logical sector size is $ss; expected 512" >&2; exit 1; }
fi

for tool in cgpt dd sha256sum stat awk; do
  command -v "$tool" >/dev/null || { echo "ERROR: missing required tool: $tool" >&2; exit 1; }
done

cgpt_part_info() {
  local part="$1" start size label
  read -r start size < <(cgpt show -i "$part" "$TARGET" |
    awk '$1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ {print $1, $2; exit}')
  [ -n "${start:-}" ] && [ -n "${size:-}" ] || {
    echo "ERROR: cannot read GPT partition $part from $TARGET" >&2
    exit 1
  }
  label="$(cgpt show -i "$part" "$TARGET" |
    sed -n 's/.*Label: "\([^"]*\)".*/\1/p' | head -1)"
  printf '%s %s %s\n' "$start" "$size" "$label"
}

cgpt_part_attrs() {
  cgpt show -i "$1" "$TARGET" | sed -n 's/.*Attr: \(.*\)$/\1/p' | head -1
}

parse_attr() {
  printf '%s\n' "$1" | tr ' ' '\n' | sed -n "s/^${2}=//p" | head -1
}

set_kernel_attrs() {
  local part="$1" mode="$2" cur priority tries successful error_counter
  cur="$(cgpt_part_attrs "$part")"
  if [ "$mode" = "new" ]; then
    priority=15; tries=1; successful=0; error_counter=0
  else
    priority=10; tries=2; successful=1; error_counter=0
  fi
  if [ "$cur" = "priority=$priority tries=$tries successful=$successful error_counter=$error_counter" ]; then
    echo "  Kernel partition $part attributes already $cur"
    return
  fi
  echo "  cgpt add -i $part -P $priority -T $tries -S $successful -E $error_counter"
  if [ "$DRY_RUN" = 0 ]; then
    cgpt add -i "$part" -P "$priority" -T "$tries" -S "$successful" -E "$error_counter" "$TARGET" >/dev/null
  fi
}

read -r ka_start ka_size ka_label < <(cgpt_part_info 1)
read -r kb_start kb_size kb_label < <(cgpt_part_info 2)
read -r bp_start bp_size bp_label < <(cgpt_part_info 3)
[ "$ka_label" = "KernelA" ] || { echo "ERROR: partition 1 label is '$ka_label', expected KernelA" >&2; exit 1; }
[ "$kb_label" = "KernelB" ] || { echo "ERROR: partition 2 label is '$kb_label', expected KernelB" >&2; exit 1; }
[ "$bp_label" = "bootpart" ] || { echo "ERROR: partition 3 label is '$bp_label', expected bootpart" >&2; exit 1; }

if [ -n "$ROLLBACK" ]; then
  [ -d "$ROLLBACK" ] || { echo "ERROR: backup directory not found: $ROLLBACK" >&2; exit 1; }
  [ -f "$ROLLBACK/manifest.env" ] || { echo "ERROR: missing $ROLLBACK/manifest.env" >&2; exit 1; }
  [ -f "$ROLLBACK/kernel-slot.img" ] || { echo "ERROR: missing $ROLLBACK/kernel-slot.img" >&2; exit 1; }
  # shellcheck disable=SC1090
  . "$ROLLBACK/manifest.env"
  if [ "${BACKUP_SLOT:-}" = "A" ]; then
    part="$ka_start"; part_size="$ka_size"; part_name=KernelA
  elif [ "${BACKUP_SLOT:-}" = "B" ]; then
    part="$kb_start"; part_size="$kb_size"; part_name=KernelB
  else
    echo "ERROR: invalid backup slot in manifest" >&2; exit 1
  fi
  for f in A_PRIORITY A_TRIES A_SUCCESSFUL A_ERROR_COUNTER B_PRIORITY B_TRIES B_SUCCESSFUL B_ERROR_COUNTER KERNEL_SHA; do
    v="BACKUP_$f"
    [ -n "${!v:-}" ] || { echo "ERROR: missing $v in manifest" >&2; exit 1; }
  done
  echo "Rollback $part_name from $ROLLBACK to $TARGET"
  if [ "$DRY_RUN" = 1 ]; then
    echo "DRY RUN: would restore $part_name partition content, bootpart image and GPT attributes"
    exit 0
  fi
  dd if="$ROLLBACK/kernel-slot.img" of="$TARGET" bs=512 seek="$part" conv=notrunc status=none
  if [ -f "$ROLLBACK/bootpart.img" ]; then
    [ -n "${BACKUP_BOOTPART_SHA:-}" ] || { echo "ERROR: missing bootpart hash in manifest" >&2; exit 1; }
    dd if="$ROLLBACK/bootpart.img" of="$TARGET" bs=512 seek="$bp_start" conv=notrunc status=none
    sync
    got_bp="$(dd if="$TARGET" bs=512 skip="$bp_start" count="$bp_size" status=none | sha256sum | awk '{print $1}')"
    [ "$got_bp" = "$BACKUP_BOOTPART_SHA" ] || { echo "ERROR: bootpart rollback readback mismatch" >&2; exit 1; }
  fi
  sync
  got_k="$(dd if="$TARGET" bs=512 skip="$part" count="$part_size" status=none | sha256sum | awk '{print $1}')"
  [ "$got_k" = "$BACKUP_KERNEL_SHA" ] || { echo "ERROR: kernel rollback readback mismatch" >&2; exit 1; }
  cgpt add -i 1 -P "$BACKUP_A_PRIORITY" -T "$BACKUP_A_TRIES" -S "$BACKUP_A_SUCCESSFUL" -E "$BACKUP_A_ERROR_COUNTER" "$TARGET" >/dev/null
  cgpt add -i 2 -P "$BACKUP_B_PRIORITY" -T "$BACKUP_B_TRIES" -S "$BACKUP_B_SUCCESSFUL" -E "$BACKUP_B_ERROR_COUNTER" "$TARGET" >/dev/null
  sync
  echo "Rollback complete."
  exit 0
fi

[ "$SLOT" = "A" ] || [ "$SLOT" = "B" ] || { echo "ERROR: --slot A|B is required (or use --rollback)" >&2; exit 1; }
[ -f "$KPAT" ] || { echo "ERROR: kpart not found: $KPAT" >&2; exit 1; }
command -v futility >/dev/null || { echo "ERROR: futility missing" >&2; exit 1; }
futility vbutil_kernel --verify "$KPAT" >/tmp/navi-update-kpart-verify.log 2>&1 || {
  cat /tmp/navi-update-kpart-verify.log
  exit 1
}
grep -q 'Body verification succeeded' /tmp/navi-update-kpart-verify.log || {
  echo "ERROR: kpart verification failed" >&2
  exit 1
}
KPAT_BYTES="$(stat -c%s "$KPAT")"
if [ "$SLOT" = "A" ]; then
  k_start="$ka_start"; k_size="$ka_size"; tpart=1
else
  k_start="$kb_start"; k_size="$kb_size"; tpart=2
fi
[ "$KPAT_BYTES" -le $((k_size * 512)) ] || {
  echo "ERROR: kpart ($KPAT_BYTES B) does not fit partition ($((k_size * 512)) B)" >&2
  exit 1
}

if [ -n "$BOOTPART" ]; then
  [ -f "$BOOTPART" ] || { echo "ERROR: bootpart image not found: $BOOTPART" >&2; exit 1; }
  BP_BYTES="$(stat -c%s "$BOOTPART")"
  [ "$BP_BYTES" -le $((bp_size * 512)) ] || { echo "ERROR: bootpart image does not fit partition 3" >&2; exit 1; }
  if command -v blkid >/dev/null; then
    [ "$(blkid -p -s LABEL -o value "$BOOTPART" 2>/dev/null || true)" = "bootpart" ] || {
      echo "ERROR: bootpart image does not have label 'bootpart'" >&2
      exit 1
    }
  fi
  if command -v e2fsck >/dev/null; then
    e2fsck -fn "$BOOTPART" >/dev/null 2>&1 || { echo "ERROR: bootpart image e2fsck failed" >&2; exit 1; }
  fi
fi

if [ "$DRY_RUN" = 1 ]; then
  echo "DRY RUN: target=$TARGET slot=$SLOT partition=$tpart start=$k_start size=$k_size"
  echo "  would verify & write $KPAT ($KPAT_BYTES B)"
  [ -n "$BOOTPART" ] && echo "  would write bootpart $BOOTPART ($BP_BYTES B) to partition 3 at $bp_start"
  echo "  would set Kernel$SLOT priority=15 tries=1 successful=0 and the other slot priority=10 tries=2 successful=1"
  echo "  would save backup to ${BACKUP:-work/backups/update-<timestamp>}"
  exit 0
fi

if [ -z "$BACKUP" ]; then
  BACKUP="$PROJECT/work/backups/update-$(date -u +%Y%m%dT%H%M%SZ)"
fi
if [ -e "$BACKUP" ] && [ -n "$(ls -A "$BACKUP" 2>/dev/null || true)" ]; then
  echo "ERROR: backup directory exists and is not empty: $BACKUP" >&2
  exit 1
fi
mkdir -p "$BACKUP"

A_ATTR="$(cgpt_part_attrs 1)"
B_ATTR="$(cgpt_part_attrs 2)"
dd if="$TARGET" of="$BACKUP/kernel-slot.img" bs=512 skip="$k_start" count="$k_size" status=none
KERNEL_OLD_SHA="$(sha256sum "$BACKUP/kernel-slot.img" | awk '{print $1}')"
BOOTPART_OLD_SHA=""
if [ -n "$BOOTPART" ]; then
  dd if="$TARGET" of="$BACKUP/bootpart.img" bs=512 skip="$bp_start" count="$bp_size" status=none
  BOOTPART_OLD_SHA="$(sha256sum "$BACKUP/bootpart.img" | awk '{print $1}')"
fi
{
  echo "BACKUP_SLOT=\"$SLOT\""
  echo "BACKUP_TARGET_TYPE=\"$([ "$is_regular" = 1 ] && echo image || echo usb)\""
  echo "BACKUP_KERNEL_BYTES=\"$((k_size * 512))\""
  echo "BACKUP_BOOTPART_BYTES=\"$((bp_size * 512))\""
  echo "BACKUP_BOOTPART_SHA=\"$BOOTPART_OLD_SHA\""
  for s in A B; do
    if [ "$s" = "A" ]; then a="$A_ATTR"; else a="$B_ATTR"; fi
    echo "BACKUP_${s}_PRIORITY=\"$(parse_attr "$a" priority)\""
    echo "BACKUP_${s}_TRIES=\"$(parse_attr "$a" tries)\""
    echo "BACKUP_${s}_SUCCESSFUL=\"$(parse_attr "$a" successful)\""
    echo "BACKUP_${s}_ERROR_COUNTER=\"$(parse_attr "$a" error_counter)\""
  done
  echo "BACKUP_KERNEL_SHA=\"$KERNEL_OLD_SHA\""
} > "$BACKUP/manifest.env"
sha256sum "$KPAT" | awk '{print $1"  new-kpart"}' > "$BACKUP/new-kpart.sha256"
if [ -n "$BOOTPART" ]; then
  sha256sum "$BOOTPART" | awk '{print $1"  new-bootpart"}' > "$BACKUP/new-bootpart.sha256"
  BOOTPART_NEW_SHA="$(awk '{print $1}' "$BACKUP/new-bootpart.sha256")"
fi

echo "Backup written to $BACKUP"
echo "Writing Kernel$SLOT ($KPAT, $KPAT_BYTES B) ..."
dd if=/dev/zero of="$TARGET" bs=512 seek="$k_start" count="$k_size" conv=notrunc status=none
dd if="$KPAT" of="$TARGET" bs=512 seek="$k_start" conv=notrunc status=none
sync
got="$(dd if="$TARGET" bs=512 skip="$k_start" count=$(( (KPAT_BYTES + 511) / 512 )) status=none | head -c "$KPAT_BYTES" | sha256sum | awk '{print $1}')"
[ "$got" = "$(sha256sum "$KPAT" | awk '{print $1}')" ] || { echo "ERROR: kernel slot readback mismatch" >&2; exit 1; }
if [ -n "$BOOTPART" ]; then
  echo "Writing bootpart ($BOOTPART) ..."
  dd if="$BOOTPART" of="$TARGET" bs=512 seek="$bp_start" conv=notrunc status=none
  sync
  got_bp="$(dd if="$TARGET" bs=512 skip="$bp_start" count="$bp_size" status=none | sha256sum | awk '{print $1}')"
  [ "$got_bp" = "$BOOTPART_NEW_SHA" ] || { echo "ERROR: bootpart readback mismatch" >&2; exit 1; }
fi
if [ "$SLOT" = "A" ]; then
  set_kernel_attrs 1 new
  set_kernel_attrs 2 fallback
else
  set_kernel_attrs 2 new
  set_kernel_attrs 1 fallback
fi
sync
echo "Kernel slot $SLOT updated. Backup: $BACKUP"
echo "Rollback: sudo $0 $TARGET --rollback $BACKUP"
