#!/bin/bash
# Unprivileged userns + qemu-aarch64 binfmt chroot into arch-navi/arch-rootfs/rootfs.
set -euo pipefail
DIR=$(cd "$(dirname "$0")" && pwd)
R="${NAVI_ROOTFS:-$DIR/rootfs}"
if [ ${1:-} = "--check" ]; then
  unshare -Urmpf --mount-proc="$R/proc" chroot "$R" /bin/bash
  exit $?
fi
exec unshare --user --map-users=0:$(id -u):1 --map-users=1:100000:65535 --map-groups=0:$(id -g):1 --map-groups=1:100000:65535 --mount --pid --fork --mount-proc="$R/proc" bash -c '
set -euo pipefail
R="$1"; shift
mkdir -p "$R/dev"
for n in null zero full random urandom tty; do
  [ -e "$R/dev/$n" ] || touch "$R/dev/$n"
  mount --bind "/dev/$n" "$R/dev/$n" 2>/dev/null || true
done
ln -sfn /proc/self/fd "$R/dev/fd"
ln -sfn /proc/self/fd/0 "$R/dev/stdin"
ln -sfn /proc/self/fd/1 "$R/dev/stdout"
ln -sfn /proc/self/fd/2 "$R/dev/stderr"
exec chroot "$R" "$@"
' bash "$R" "$@"
