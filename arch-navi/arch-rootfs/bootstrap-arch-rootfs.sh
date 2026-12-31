#!/bin/bash
# Bootstrap a fresh Arch ARM64 + KDE rootfs tree from the cached ALARM tarball
# and the canonical overlay. This replaces manual host-pacman steps.
#
# Usage: bootstrap-arch-rootfs.sh [--out DIR] [--force]
# Default output: arch-navi/arch-rootfs/rootfs.bootstrap
# After bootstrap, build images with:
#   ./arch-navi/arch-rootfs/build-arch-image.sh --rootfs <DIR> --skip-overlay
# Requirements: host is Arch/CachyOS with bsdtar, qemu-aarch64-static binfmt,
# unshare/userns (subuid/subgid mapping for 1000), pacman, network access.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
TAR="$DIR/cache/ArchLinuxARM-aarch64-latest.tar.gz"
TAR_SHA_FILE="$TAR.sha256"
OUT="$DIR/rootfs.bootstrap"
FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --out) shift; OUT="$1" ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "ERROR: unknown argument: $1" >&2; exit 1 ;;
  esac
  shift
done
if [ -e "$OUT" ]; then
  [ "$FORCE" = "1" ] || { echo "ERROR: $OUT exists (use --force or --out)" >&2; exit 1; }
  # Files may be owned by subuids mapped in the userns; remove from userns root.
  unshare --user --map-users=0:$(id -u):1 --map-users=1:100000:65535 \
    --map-groups=0:$(id -g):1 --map-groups=1:100000:65535 \
    bash -c 'rm -rf "$1"' bash "$OUT" 2>/dev/null || rm -rf "$OUT"
fi
[ -f "$TAR" ] || { echo "ERROR: cached tarball missing: $TAR" >&2; exit 1; }
if [ -f "$TAR_SHA_FILE" ]; then
  (cd "$(dirname "$TAR")" && sha256sum -c "$(basename "$TAR_SHA_FILE")")
fi

echo "=== Extracting ALARM tarball to $OUT ==="
mkdir -p "$OUT"
# ALARM tarball carries security.capability xattrs on newuidmap/newgidmap;
# unprivileged extraction cannot restore them (same as original manual build).
bsdtar --no-xattrs --no-acls -xpf "$TAR" -C "$OUT" ||   echo "NOTE: bsdtar reported xattr warnings (security.capability ignored)"
[ -x "$OUT/usr/bin/pacman" ] || { echo "ERROR: tarball extraction incomplete" >&2; exit 1; }
chmod -R u+rwX "$OUT" 2>/dev/null || true
chmod 0755 "$OUT"

echo "=== Base DNS / mirror configuration ==="
rm -f "$OUT/etc/resolv.conf"
cat > "$OUT/etc/resolv.conf" <<'RESOLV'
nameserver 1.1.1.1
nameserver 8.8.8.8
RESOLV
mkdir -p "$OUT/etc/pacman.d"
cp -a "$ROOT/overlay/files/etc/pacman.d/mirrorlist" "$OUT/etc/pacman.d/mirrorlist"

export NAVI_ROOTFS="$OUT"
CHROOT() { "$DIR/run-chroot.sh" "$@"; }
cp "$DIR/packages-explicit.txt" "$OUT/packages-explicit.txt"

echo "=== Initialize Arch Linux ARM keyring ==="
CHROOT /bin/bash -c 'set -e; if [ ! -d /etc/pacman.d/gnupg ]; then pacman-key --init; fi; pacman-key --populate archlinuxarm'

echo "=== Update base and install package set ==="
CHROOT /bin/bash -c '
set -e
cp /etc/pacman.conf /etc/pacman.conf.navi-orig
trap "cp /etc/pacman.conf.navi-orig /etc/pacman.conf; rm -f /etc/pacman.conf.navi-orig" EXIT
sed -i "s/^#CheckSpace/CheckSpace/" /etc/pacman.conf
sed -i "s/^CheckSpace/#CheckSpace/" /etc/pacman.conf
sed -i "s/^DownloadUser = alpm/DownloadUser = root/" /etc/pacman.conf
sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
# ALARM base ships linux-aarch64 + mkinitcpio hooks; disable initcpio hook
# during package install (stock kernel is removed below; custom initrd is used).
mkdir -p /tmp/navi-alpm-hooks
mv /usr/share/libalpm/hooks/*mkinitcpio*.hook /tmp/navi-alpm-hooks/ 2>/dev/null || true
pacman -Syu --noconfirm --disable-download-timeout
mapfile -t PKGS < <(grep -vE "^\s*(#|$)" /packages-explicit.txt | grep -vx 'libfprint-crfpmoc')
pacman -S --needed --noconfirm --disable-download-timeout "${PKGS[@]}"
mv /tmp/navi-alpm-hooks/*mkinitcpio*.hook /usr/share/libalpm/hooks/ 2>/dev/null || true
rmdir /tmp/navi-alpm-hooks 2>/dev/null || true
cp /etc/pacman.conf.navi-orig /etc/pacman.conf
rm -f /etc/pacman.conf.navi-orig
trap - EXIT
' 2>&1 | tee /tmp/navi-bootstrap-pacman.log

echo "=== Remove stock kernel/firmware and set up Navi user ==="
CHROOT /bin/bash -c '
set -e
for p in $(pacman -Qq | grep -E "^(linux-aarch64|linux-firmware($|-))" || true); do
  pacman -R --noconfirm "$p" >/dev/null 2>&1 || true
done
rm -rf /boot/* /etc/mkinitcpio.d/linux-aarch64.preset /var/lib/sddm /etc/sddm.conf* 2>/dev/null || true
userdel -r alarm >/dev/null 2>&1 || true
rm -rf /home/alarm
if ! id linux >/dev/null 2>&1; then
  useradd -m -u 1000 -s /bin/bash -G wheel,audio,video,render,storage,power,network,input linux
fi
echo "linux:changeme" | chpasswd
echo "root:changeme" | chpasswd
systemd-sysusers >/dev/null 2>&1 || true
systemd-tmpfiles --create >/dev/null 2>&1 || true
rm -f /packages-explicit.txt
'

echo "=== Build/install local libfprint-crfpmoc package ==="
"$ROOT/packages/libfprint-crfpmoc/build-in-rootfs.sh" "$OUT"

echo "=== Apply canonical overlay/firmware and service enablement ==="
NAVI_ROOTFS="$OUT" "$DIR/apply-arch-overlay.sh" "$OUT"

echo "=== Locale and final base state ==="
CHROOT /bin/bash -c '
set -e
locale-gen >/tmp/navi-locale-gen.log 2>&1 || { cat /tmp/navi-locale-gen.log; exit 1; }
rm -rf /tmp/* /var/tmp/* /run/* /var/log/journal/* /var/cache/pacman/pkg/* \
  /var/lib/systemd/random-seed /root/.cache /home/linux/.cache /home/linux/.config 2>/dev/null || true
: > /etc/machine-id
rm -f /etc/ssh/ssh_host_*
find /usr/local -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
'
find "$OUT/dev" -mindepth 1 -maxdepth 1 -delete 2>/dev/null || true
CHROOT /bin/bash -c 'pacman -Q > /packages.txt; pacman -Qeq > /packages-explicit.txt'
mv "$OUT/packages.txt" "$DIR/packages.txt"
mv "$OUT/packages-explicit.txt" "$DIR/packages-explicit.txt"
echo "Bootstrap complete: $OUT"
echo "Next: ./arch-navi/arch-rootfs/build-arch-image.sh --rootfs $OUT --skip-overlay"
