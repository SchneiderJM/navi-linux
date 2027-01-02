#!/bin/bash
# Offline preflight for the Arch + KDE workspace/image before flashing.
# Checks kernel config assertions, source/kernel sync, artifact hashes,
# rootfs contents/services, firmware sync, and boot assets without hardware.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
DIR="$ROOT/arch-rootfs"
R="$DIR/rootfs"
MAN="$DIR/navi-arch-manifest.env"
FAIL=0
R_DEV_CLEAN=0
cleanup_dev() { find "$R/dev" -mindepth 1 -maxdepth 1 -delete 2>/dev/null || true; }
trap cleanup_dev EXIT
ok()   { echo "OK   $*"; }
fail() { echo "FAIL $*" >&2; FAIL=$((FAIL+1)); }

echo "=== kernel / config / source sync ==="
"$ROOT/tools/check-navi-config.sh" "$ROOT/kernel/kernel.config-wip95" >/tmp/navi-cfg-check.log || { cat /tmp/navi-cfg-check.log; FAIL=$((FAIL+1)); }
grep -q '^OK:' /tmp/navi-cfg-check.log && ok "kernel config required built-ins"
"$ROOT/tools/check-kernel.sh" "$ROOT/kernel/linux-mtk-wip" >/tmp/navi-kernel-check.log || { cat /tmp/navi-kernel-check.log; FAIL=$((FAIL+1)); }
grep -q '^OK:' /tmp/navi-kernel-check.log && ok "kernel tree/patch series checks"

echo "=== manifest / artifacts ==="
[ -f "$MAN" ] || { echo "ERROR: missing $MAN" >&2; exit 1; }
# shellcheck disable=SC1090
. "$MAN"
check_sha() {
  local name="$1" file="$2" expected="$3" actual
  [ -f "$file" ] || { fail "$name missing: $file"; return; }
  actual="$(sha256sum "$file" | awk '{print $1}')"
  [ "$actual" = "$expected" ] && ok "$name sha256" || fail "$name sha256 got $actual expected $expected"
}
check_sha "rootfs image" "$DIR/navi-arch-rootfs.btrfs" "$ROOTFS_SHA256"
check_sha "bootpart image" "$ROOT/boot/bootpart-arch.img" "$BOOTPART_SHA256"
check_sha "kpart" "$ROOT/boot/navi-arch.kpart" "$KPART_SHA256"
check_sha "full image" "$DIR/navi-arch-kde.img" "$IMAGE_SHA256"
[ "$(stat -c%s "$DIR/navi-arch-kde.img")" = "$IMAGE_BYTES" ] && ok "full image size" || fail "full image size mismatch"
btrfs check --readonly "$DIR/navi-arch-rootfs.btrfs" >/tmp/navi-preflight-btrfs.log 2>&1 && ok "btrfs check clean" || { cat /tmp/navi-preflight-btrfs.log; fail "btrfs check failed"; }
futility vbutil_kernel --verify "$ROOT/boot/navi-arch.kpart" >/tmp/navi-preflight-kpart.log 2>&1 && grep -q 'Body verification succeeded' /tmp/navi-preflight-kpart.log && ok "kpart vboot verify" || fail "kpart verify"
e2fsck -fn "$ROOT/boot/bootpart-arch.img" >/tmp/navi-preflight-e2fsck.log 2>&1 && ok "bootpart e2fsck clean" || { cat /tmp/navi-preflight-e2fsck.log; fail "bootpart e2fsck failed"; }
# Verify ChromeOS kernel GPT attributes (depthcharge rejects priority=0)
get_attr() { sgdisk -i "$1" "$DIR/navi-arch-kde.img" | sed -n 's/^Attribute flags: //p'; }
[ "$(get_attr 1)" = "012A000000000000" ] && ok "image KernelA vboot attributes" || fail "image KernelA vboot attributes wrong/zero"
[ "$(get_attr 2)" = "001F000000000000" ] && ok "image KernelB vboot attributes" || fail "image KernelB vboot attributes wrong/zero"
[ "$(get_attr 3)" = "0000000000000004" ] && ok "image bootpart legacy_boot attribute" || fail "image bootpart legacy_boot attribute missing"
# Verify embedded partition payload hashes in full image
ROOT_SECT=$(( (ROOTFS_BYTES + 511) / 512 ))
START=1581056
for p in 1 2; do
  if [ "$p" = 1 ]; then skip=8192; else skip=270336; fi
  got="$(dd if="$DIR/navi-arch-kde.img" bs=512 skip="$skip" count=$((KPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
  [ "$got" = "$KPART_SHA256" ] && ok "image kernel${p} payload hash" || fail "image kernel${p} payload hash mismatch"
done
got="$(dd if="$DIR/navi-arch-kde.img" bs=512 skip=532480 count=$((BOOTPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$BOOTPART_SHA256" ] && ok "image bootpart payload hash" || fail "image bootpart payload hash mismatch"
got="$(dd if="$DIR/navi-arch-kde.img" bs=512 skip="$START" count="$ROOT_SECT" status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$ROOTFS_SHA256" ] && ok "image rootfs payload hash" || fail "image rootfs payload hash mismatch"

echo "=== firmware sync (canonical == initrd == rootfs) ==="
diff -qr "$ROOT/firmware/lib/firmware" "$ROOT/boot/initrd/lib/firmware" >/tmp/navi-fw1.log 2>&1 && ok "initrd firmware matches canonical" || { cat /tmp/navi-fw1.log; fail "initrd firmware drift"; }
diff -qr "$ROOT/firmware/lib/firmware" "$R/usr/lib/firmware" >/tmp/navi-fw2.log 2>&1 && ok "rootfs firmware matches canonical" || { cat /tmp/navi-fw2.log; fail "rootfs firmware drift"; }

echo "=== rootfs tree hygiene ==="
cleanup_dev
[ -e "$R/dev/null" ] && fail "transient /dev/null file baked into rootfs tree" || ok "no /dev placeholder files in rootfs tree"
if [ -f "$R/usr/share/applications/kcm_navi_battery.desktop" ]; then
  ok "battery charge-limit KCM desktop entry"
else
  fail "battery charge-limit KCM desktop entry missing"
fi
if [ -f "$R/etc/udev/rules.d/90-navi-cros-ec.rules" ] && grep -q 'KERNEL=="cros_ec"' "$R/etc/udev/rules.d/90-navi-cros-ec.rules"; then
  ok "battery EC read-only udev rule"
else
  fail "battery EC read-only udev rule missing"
fi
if [ -x "$R/usr/lib/fprintd" ] && [ -f "$R/usr/lib/security/pam_fprintd.so" ] && [ -f "$R/usr/lib/libfprint-2.so.2" ] && grep -aq crfpmoc "$R/usr/lib/libfprint-2.so.2.0.0"; then
  ok "fingerprint stack (fprintd + pam_fprintd + libfprint crfpmoc)"
else
  fail "fingerprint stack incomplete (need fprintd, pam_fprintd, libfprint crfpmoc)"
fi
if [ -x "$R/usr/bin/sddm" ] && grep -q 'pam_fprintd.so' "$R/etc/pam.d/sddm" && grep -q 'pam_unix.so' "$R/etc/pam.d/sddm"; then
  ok "SDDM display manager with password+fingerprint PAM"
else
  fail "SDDM display manager or PAM config missing"
fi
KCM_SO="$R/usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_navi_battery.so"
if [ -f "$KCM_SO" ] && python3 - "$KCM_SO" <<'PYCHECK'
import struct, sys
h = open(sys.argv[1], "rb").read(20)
sys.exit(0 if len(h) >= 20 and h[:4] == b"\x7fELF" and struct.unpack_from("<H", h, 18)[0] == 183 else 1)
PYCHECK
then
  ok "battery charge-limit KCM plugin (aarch64 ELF)"
else
  fail "battery charge-limit KCM plugin missing or wrong architecture"
fi

echo "=== rootfs chroot smoke ==="
NAVI_ROOTFS="$R" "$DIR/run-chroot.sh" /bin/bash -c '
set -e
for u in navi-grow-rootfs.service navi-audio-init.service navi-battery-charge-limit.service NetworkManager.service sshd.service sshdgenkeys.service bluetooth.service sddm.service; do
  systemctl is-enabled -q "$u"
done
if systemctl is-enabled -q systemd-networkd.service 2>/dev/null; then echo "systemd-networkd still enabled"; exit 1; fi
[ "$(systemctl get-default)" = graphical.target ]
[ "$(readlink -f /etc/systemd/system/display-manager.service)" = /usr/lib/systemd/system/sddm.service ]
[ -x /usr/bin/sddm ] && [ -x /usr/bin/sddm-greeter ] && [ -x /usr/bin/btrfs ] && [ -x /usr/local/bin/navi-grow-rootfs ]
[ -x /usr/local/bin/navi-smoke ]
[ "$(stat -c %u /home/linux)" = "1000" ] && [ "$(stat -c %g /home/linux)" = "1000" ]
grep -q "systemctl is-enabled sddm.service" /usr/local/bin/navi-smoke
! grep -q "plasmalogin" /usr/local/bin/navi-smoke
[ -x /usr/bin/startplasma-wayland ] && [ -x /usr/bin/kwin_wayland ]
test -f /etc/pam.d/sddm && grep -q 'pam_fprintd.so' /etc/pam.d/sddm && grep -q 'pam_unix.so' /etc/pam.d/sddm
test -f /etc/sddm.conf.d/10-navi.conf
test -f /etc/systemd/logind.conf.d/90-navi-suspend.conf
for m in bluez.conf i2c-tools.conf ddcutil.conf; do
  [ -L "/etc/modules-load.d/$m" ] && [ "$(readlink "/etc/modules-load.d/$m")" = /dev/null ]
done
test -f /etc/systemd/journald.conf.d/90-navi-size.conf
test -f /etc/systemd/system/systemd-journald.service.d/10-navi-no-watchdog.conf
test -f /usr/share/alsa/ucm2/MediaTek/mt8196-navi/mt8196_tas2563_5682.conf
test "$(readlink /usr/share/alsa/ucm2/conf.d/mt8196_nau8825/mt8196-nau8825.conf)" = "../../MediaTek/mt8196-navi/mt8196_tas2563_5682.conf"
grep -q "LABEL=rootpart / btrfs" /etc/fstab
grep -q "LABEL=bootpart /boot ext4" /etc/fstab
! grep -q "^Passwd" /etc/passwd
echo rootfs-chroot-ok
' >/tmp/navi-preflight-chroot.log 2>&1 && ok "rootfs services/config/chroot checks" || { tail -60 /tmp/navi-preflight-chroot.log; fail "rootfs chroot checks"; }

if [ "${GENERIC:-0}" = "1" ]; then
  if find "$R/etc/NetworkManager/system-connections" -maxdepth 1 -type f -name '*.nmconnection' -print -quit 2>/dev/null | grep -q .; then fail "generic: WiFi profile still present"; else ok "generic: no WiFi PSK profile"; fi
  [ ! -e "$R/home/linux/.ssh/authorized_keys" ] && ok "generic: no authorized_keys" || fail "generic: SSH key still present"
else
  if find "$R/etc/NetworkManager/system-connections" -maxdepth 1 -type f -name '*.nmconnection' -print -quit 2>/dev/null | grep -q .; then ok "personal image includes WiFi profile (do not distribute)"; else fail "missing WiFi profile"; fi
  [ -f "$ROOT/overlay/private/home/linux/.ssh/authorized_keys" ] && ok "personal overlay includes SSH authorized key" || fail "missing private SSH key in overlay"
fi

echo "=== tools / docs checks ==="
if [ -x "$ROOT/tools/check-docs.sh" ]; then
  "$ROOT/tools/check-docs.sh" >/tmp/navi-preflight-docs.log 2>&1 && ok "docs sync/stale checks" || { cat /tmp/navi-preflight-docs.log; fail "docs checks"; }
fi
if [ "$FAIL" -eq 0 ]; then echo "ALL ARCH PREFLIGHT CHECKS PASSED"; else echo "ARCH PREFLIGHT FAILED ($FAIL)" >&2; exit 1; fi
