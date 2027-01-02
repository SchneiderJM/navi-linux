#!/bin/bash
# Offline preflight for the live/installer USB image and payload assets.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
OUT="${NAVI_LIVE_OUT:-$PROJECT/work/live}"
MAN="$ROOT/arch-rootfs/navi-live-manifest.env"
IMG="$ROOT/arch-rootfs/navi-live.img"
FAIL=0
ok()   { echo "OK   $*"; }
fail() { echo "FAIL $*" >&2; FAIL=$((FAIL+1)); }

[ -f "$MAN" ] || { echo "ERROR: missing $MAN" >&2; exit 1; }
# shellcheck disable=SC1090
. "$MAN"
[ -f "$IMG" ] || fail "missing live image: $IMG"
[ "$(stat -c%s "$IMG" 2>/dev/null || echo 0)" = "${IMAGE_BYTES:-x}" ] && ok "image size" || fail "image size mismatch"
[ "$(sha256sum "$IMG" | awk '{print $1}')" = "${IMAGE_SHA256:-x}" ] && ok "image sha256" || fail "image sha256 mismatch"

TARGET="$OUT/navi-live-target-rootfs.btrfs"
LIVE_SQ="$OUT/navi-live-rootfs.squashfs"
LIVE_KPART="$OUT/navi-arch-live.kpart"
TARGET_KPART="$OUT/navi-arch-ufs.kpart"
for f in "$TARGET" "$LIVE_SQ" "$LIVE_KPART" "$TARGET_KPART"; do
  [ -f "$f" ] || fail "missing local live asset: $f"
done

if [ -f "$TARGET" ]; then
  [ "$(stat -c%s "$TARGET")" = "$TARGET_BYTES" ] && ok "target rootfs size" || fail "target rootfs size mismatch"
  [ "$(sha256sum "$TARGET" | awk '{print $1}')" = "$TARGET_SHA256" ] && ok "target rootfs sha256" || fail "target rootfs sha256 mismatch"
  btrfs check --readonly "$TARGET" >/tmp/navi-preflight-live-btrfs.log 2>&1 && ok "target rootfs btrfs check" || { tail -20 /tmp/navi-preflight-live-btrfs.log; fail "target rootfs btrfs check failed"; }
  [ "$(blkid -p -s LABEL -o value "$TARGET" 2>/dev/null || true)" = "navi-root" ] && ok "target rootfs label navi-root" || fail "target rootfs label is not navi-root"
fi
if [ -f "$LIVE_SQ" ]; then
  [ "$(stat -c%s "$LIVE_SQ")" = "$LIVE_SQ_BYTES" ] && ok "live squashfs size" || fail "live squashfs size mismatch"
  [ "$(sha256sum "$LIVE_SQ" | awk '{print $1}')" = "$LIVE_SQ_SHA256" ] && ok "live squashfs sha256" || fail "live squashfs sha256 mismatch"
fi
for pair in "live kpart:$LIVE_KPART:$LIVE_KPART_BYTES:$LIVE_KPART_SHA256:root=LABEL=navi-live:rootfstype=squashfs" \
            "target kpart:$TARGET_KPART:$TARGET_KPART_BYTES:$TARGET_KPART_SHA256:root=LABEL=navi-root:systemd.gpt_auto=0"; do
  IFS=: read -r label kp bytes sha req1 req2 <<< "$pair"
  [ -f "$kp" ] || continue
  [ "$(stat -c%s "$kp")" = "$bytes" ] && ok "$label size" || fail "$label size mismatch"
  [ "$(sha256sum "$kp" | awk '{print $1}')" = "$sha" ] && ok "$label sha256" || fail "$label sha256 mismatch"
  futility vbutil_kernel --verify "$kp" >/tmp/navi-preflight-live-kpart.log 2>&1 && grep -q 'Body verification succeeded' /tmp/navi-preflight-live-kpart.log && ok "$label vboot verify" || fail "$label vboot verify failed"
  cfg="$(futility dump_kernel_config "$kp" 2>/dev/null || true)"
  grep -q "$req1" <<<"$cfg" && ok "$label cmdline $req1" || fail "$label cmdline missing $req1"
  grep -q "$req2" <<<"$cfg" && ok "$label cmdline $req2" || fail "$label cmdline missing $req2"
done
grep -q 'rootfstype=' "$ROOT/boot/initrd/init" && grep -q 'overlay' "$ROOT/boot/initrd/init" && ok "initrd supports live squashfs overlay root" || fail "initrd missing live overlay support"

if [ -f "$IMG" ]; then
  echo "$IMG" | grep -q . || true
  GPT="$(sfdisk -d "$IMG" 2>/dev/null || true)"
  for spec in 'KernelA' 'KernelB' 'navi-live'; do
    grep -q "name=\"$spec\"" <<<"$GPT" && ok "image partition label $spec" || fail "image partition label $spec missing"
  done
  attr1="$(sgdisk -i 1 "$IMG" 2>/dev/null | sed -n 's/^Attribute flags: //p')"
  attr2="$(sgdisk -i 2 "$IMG" 2>/dev/null | sed -n 's/^Attribute flags: //p')"
  [ "$attr1" = "010F000000000000" ] && ok "image KernelA attrs" || fail "image KernelA attrs: $attr1"
  [ "$attr2" = "010F000000000000" ] && ok "image KernelB attrs" || fail "image KernelB attrs: $attr2"
  [ "$(blkid -p -O $((532480*512)) -s LABEL -o value "$IMG" 2>/dev/null || true)" = "navi-live" ] && ok "image media label navi-live" || fail "image media label is not navi-live"
  got="$(dd if="$IMG" bs=512 skip=8192 count=$((LIVE_KPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
  [ "$got" = "$LIVE_KPART_SHA256" ] && ok "image KernelA payload" || fail "image KernelA payload mismatch"
  got="$(dd if="$IMG" bs=512 skip=270336 count=$((LIVE_KPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
  [ "$got" = "$LIVE_KPART_SHA256" ] && ok "image KernelB payload" || fail "image KernelB payload mismatch"
  got="$(dd if="$IMG" bs=512 skip=532480 count=$((MEDIA_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
  [ "$got" = "$MEDIA_SHA256" ] && ok "image media payload" || fail "image media payload mismatch"
fi

if [ "$FAIL" -eq 0 ]; then echo "LIVE ASSET PREFLIGHT PASSED"; else echo "LIVE ASSET PREFLIGHT FAILED ($FAIL)" >&2; exit 1; fi
