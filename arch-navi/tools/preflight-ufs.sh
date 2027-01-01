#!/bin/bash
# Offline preflight for internal-UFS rootfs/kpart assets (work/ufs by default).
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
OUT="${1:-${NAVI_UFS_OUT:-$PROJECT/work/ufs}}"
MAN="$OUT/navi-arch-ufs-manifest.env"
FAIL=0
ok()   { echo "OK   $*"; }
fail() { echo "FAIL $*" >&2; FAIL=$((FAIL+1)); }

[ -f "$MAN" ] || { echo "ERROR: missing $MAN" >&2; exit 1; }
# shellcheck disable=SC1090
. "$MAN"
[ "${UFS_ROOTFS_LABEL:-}" = "navi-root" ] || fail "unexpected rootfs label: ${UFS_ROOTFS_LABEL:-}"
[ "${UFS_ROOT_CMDLINE:-}" = "root=LABEL=navi-root" ] || fail "unexpected root cmdline: ${UFS_ROOT_CMDLINE:-}"

ROOTFS_IMG="$OUT/navi-arch-ufs-rootfs.btrfs"
KPART="$OUT/navi-arch-ufs.kpart"
[ -f "$ROOTFS_IMG" ] || fail "missing rootfs image: $ROOTFS_IMG"
[ -f "$KPART" ] || fail "missing kpart: $KPART"

if [ -f "$ROOTFS_IMG" ]; then
  [ "$(stat -c%s "$ROOTFS_IMG")" = "${UFS_ROOTFS_BYTES:-x}" ] && ok "rootfs size" || fail "rootfs size mismatch"
  [ "$(sha256sum "$ROOTFS_IMG" | awk '{print $1}')" = "${UFS_ROOTFS_SHA256:-x}" ] && ok "rootfs sha256" || fail "rootfs sha256 mismatch"
  btrfs check --readonly "$ROOTFS_IMG" >/tmp/navi-preflight-ufs-btrfs.log 2>&1 && ok "rootfs btrfs check" || { cat /tmp/navi-preflight-ufs-btrfs.log; fail "rootfs btrfs check failed"; }
  [ "$(blkid -p -s LABEL -o value "$ROOTFS_IMG" 2>/dev/null || true)" = "navi-root" ] && ok "rootfs label navi-root" || fail "rootfs label is not navi-root"
fi

if [ -f "$KPART" ]; then
  [ "$(stat -c%s "$KPART")" = "${UFS_KPART_BYTES:-x}" ] && ok "kpart size" || fail "kpart size mismatch"
  [ "$(sha256sum "$KPART" | awk '{print $1}')" = "${UFS_KPART_SHA256:-x}" ] && ok "kpart sha256" || fail "kpart sha256 mismatch"
  [ "${UFS_KPART_BYTES:-999999999}" -le 33554432 ] && ok "kpart fits 32 MiB internal slot" || fail "kpart exceeds 32 MiB"
  futility vbutil_kernel --verify "$KPART" >/tmp/navi-preflight-ufs-kpart.log 2>&1 && grep -q 'Body verification succeeded' /tmp/navi-preflight-ufs-kpart.log && ok "kpart vboot verify" || fail "kpart vboot verify failed"
  futility dump_kernel_config "$KPART" 2>/dev/null | grep -q 'root=LABEL=navi-root' && ok "kpart cmdline root=LABEL=navi-root" || fail "kpart cmdline missing root=LABEL=navi-root"
  ! futility dump_kernel_config "$KPART" 2>/dev/null | grep -q 'bootpart' && ok "kpart cmdline has no bootpart dependency" || fail "kpart cmdline references bootpart"
  futility dump_kernel_config "$KPART" 2>/dev/null | grep -q 'systemd.gpt_auto=0' && ok "kpart cmdline has systemd.gpt_auto=0" || fail "kpart cmdline missing systemd.gpt_auto=0"
fi

if [ "$FAIL" -eq 0 ]; then echo "UFS ASSET PREFLIGHT PASSED"; else echo "UFS ASSET PREFLIGHT FAILED ($FAIL)" >&2; exit 1; fi
