#!/bin/bash
# Build and install the local libfprint-crfpmoc package inside a bootstrapped
# Arch Linux ARM rootfs (aarch64 chroot under qemu/binfmt).
# Usage: build-in-rootfs.sh ROOTFS_DIR
# Network access is required for temporary build deps and the pinned git source.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$DIR/../../.." && pwd)"
R="${1:-$REPO/arch-navi/arch-rootfs/rootfs}"
[ -d "$R" ] || { echo "ERROR: rootfs not found: $R" >&2; exit 1; }
R="$(cd "$R" && pwd)"
[ -x "$R/usr/bin/pacman" ] || { echo "ERROR: rootfs not bootstrapped: $R" >&2; exit 1; }
export NAVI_ROOTFS="$R"
CHROOT="$REPO/arch-navi/arch-rootfs/run-chroot.sh"
PACMAN="$REPO/arch-navi/arch-rootfs/run-host-pacman.sh"

before="$(NAVI_ROOTFS="$R" "$CHROOT" /bin/bash -c 'LC_ALL=C pacman -Qq | LC_ALL=C sort')"
CLEANED=0
cleanup_build_deps() {
  [ "$CLEANED" = "1" ] && return 0
  CLEANED=1
  local after added
  after="$(NAVI_ROOTFS="$R" "$CHROOT" /bin/bash -c 'LC_ALL=C pacman -Qq | LC_ALL=C sort')" || return 0
  mapfile -t added < <(LC_ALL=C comm -13 <(printf '%s\n' "$before") <(printf '%s\n' "$after") | grep -vx 'libfprint-crfpmoc' || true)
  if [ "${#added[@]}" -gt 0 ]; then
    NAVI_ROOTFS="$R" "$PACMAN" -Rns --noconfirm "${added[@]}"
  fi
}
trap 'cleanup_build_deps || true' EXIT

echo "=== libfprint-crfpmoc: installing temporary build toolchain in rootfs ==="
NAVI_ROOTFS="$R" "$PACMAN" -S --noconfirm --needed --asdeps \
  base-devel git glib2-devel meson ninja zstd

echo "=== libfprint-crfpmoc: building package in chroot (aarch64) ==="
NAVI_ROOTFS="$R" "$CHROOT" /bin/bash -c 'rm -rf /tmp/fp-pkg'
mkdir -p "$R/tmp/fp-pkg"
cp "$DIR/PKGBUILD" "$R/tmp/fp-pkg/PKGBUILD"
NAVI_ROOTFS="$R" "$CHROOT" /bin/bash -c '
set -euo pipefail
cp /etc/pacman.conf /etc/pacman.conf.navi-fp
trap "cp /etc/pacman.conf.navi-fp /etc/pacman.conf; rm -f /etc/pacman.conf.navi-fp" EXIT
sed -i "s/^CheckSpace/#CheckSpace/; s/^DownloadUser = alpm/DownloadUser = root/" /etc/pacman.conf
sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
chown -R linux:linux /tmp/fp-pkg
# Run makepkg as the unprivileged build user (makepkg refuses root).
runuser -u linux -- bash -lc "cd /tmp/fp-pkg && makepkg --noconfirm --nodeps"
pkg="$(ls /tmp/fp-pkg/libfprint-crfpmoc-*.pkg.tar.* | head -1)"
[ -f "$pkg" ] || { echo "ERROR: local package not produced" >&2; exit 1; }
if pacman -Qq 2>/dev/null | grep -qx libfprint; then
  pacman -Rdd --noconfirm libfprint
fi
if pacman -Qq 2>/dev/null | grep -qx libfprint-crfpmoc; then
  pacman -Rdd --noconfirm libfprint-crfpmoc
fi
pacman -U --noconfirm "$pkg"
rm -rf /tmp/fp-pkg
'

echo "=== libfprint-crfpmoc: removing temporary build packages ==="
cleanup_build_deps
trap - EXIT
# final sanity
NAVI_ROOTFS="$R" "$CHROOT" /bin/bash -c '
set -e
pacman -Q libfprint-crfpmoc >/dev/null
test -f /usr/lib/libfprint-2.so.2
grep -aq crfpmoc /usr/lib/libfprint-2.so.2.0.0
echo "OK: libfprint-crfpmoc installed in rootfs"
'
