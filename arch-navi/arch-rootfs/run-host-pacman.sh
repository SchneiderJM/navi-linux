#!/bin/bash
# Run pacman against the Arch rootfs chroot (qemu-aarch64 binfmt), with a
# temporary sandbox/checkspace-safe pacman config. Kept name for compatibility;
# this avoids host-pacman keyring/userns issues and needs no parent paths.
# Usage: run-host-pacman.sh [pacman args...]
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
R="${NAVI_ROOTFS:-$DIR/rootfs}"
export NAVI_ROOTFS="$R"
exec "$DIR/run-chroot.sh" /bin/bash -c '
set -e
cp /etc/pacman.conf /etc/pacman.conf.navi-tmp
cleanup() { cp /etc/pacman.conf.navi-tmp /etc/pacman.conf; rm -f /etc/pacman.conf.navi-tmp; }
trap cleanup EXIT
sed -i "s/^CheckSpace/#CheckSpace/" /etc/pacman.conf
sed -i "s/^DownloadUser = alpm/DownloadUser = root/" /etc/pacman.conf
sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
pacman "$@"
' bash "$@"
