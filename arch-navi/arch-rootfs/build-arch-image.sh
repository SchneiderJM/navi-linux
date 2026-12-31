#!/bin/bash
# Rebuild the Navi Arch + KDE rootfs image, boot assets, and full disk image
# from the self-contained arch-navi workspace.
#
# Default: apply canonical overlay + firmware to arch-navi/arch-rootfs/rootfs,
# clean transient state, verify required kernel config, then rebuild:
#   - arch-navi/arch-rootfs/navi-arch-rootfs.btrfs
#   - arch-navi/boot/navi-arch.kpart
#   - arch-navi/boot/bootpart-arch.img
#   - arch-navi/arch-rootfs/navi-arch-kde.img
#   - arch-navi/arch-rootfs/navi-arch-manifest.env
#
# Usage: build-arch-image.sh [--skip-overlay] [--generic] [--rootfs DIR]
# Env: NAVI_ROOTFS=DIR (or --rootfs), NAVI_GENERIC=1, NAVI_KREL=<release>
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
R="${NAVI_ROOTFS:-$DIR/rootfs}"
APPLY=1
GENERIC="${NAVI_GENERIC:-0}"
while [ $# -gt 0 ]; do
  case "$1" in
    --skip-overlay) APPLY=0 ;;
    --generic) GENERIC=1 ;;
    --rootfs) shift; R="$1" ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "ERROR: unknown argument: $1" >&2; exit 1 ;;
  esac
  shift
done

KREL="${NAVI_KREL:-$(tr -d "[:space:]" < "$ROOT/kernel/kernel-release")}"
[ -n "$KREL" ] || { echo "ERROR: empty kernel release (arch-navi/kernel/kernel-release)" >&2; exit 1; }
ROOTFS_IMG="$DIR/navi-arch-rootfs.btrfs"
BOOTPART_IMG="$ROOT/boot/bootpart-arch.img"
KPART="$ROOT/boot/navi-arch.kpart"
FULL_IMG="$DIR/navi-arch-kde.img"
MANIFEST="$DIR/navi-arch-manifest.env"
FW="$ROOT/firmware/lib/firmware"
BOOT="$ROOT/boot"
TMP="$DIR/.build-tmp.$$"
trap 'rm -rf "$TMP"' EXIT

[ -d "$R" ] || { echo "ERROR: rootfs not found: $R" >&2; exit 1; }
mkdir -p "$TMP"

unshare_root() {
  unshare --user --map-users=0:$(id -u):1 --map-users=1:100000:65535 \
    --map-groups=0:$(id -g):1 --map-groups=1:100000:65535 \
    --mount --pid --fork bash -c "$@"
}

echo "=== [1/7] Kernel config assertion ==="
"$ROOT/tools/check-navi-config.sh" "$ROOT/kernel/kernel.config-wip95"

if [ "$APPLY" = "1" ]; then
  echo "=== [2/7] Apply canonical overlay + firmware ==="
  NAVI_ROOTFS="$R" NAVI_GENERIC="$GENERIC" "$DIR/apply-arch-overlay.sh" "$R"
fi

echo "=== [3/7] Clean rootfs transient state and record package manifest ==="
NAVI_ROOTFS="$R" "$DIR/run-chroot.sh" /bin/bash -c '
set -e
rm -rf /tmp/* /var/tmp/* /run/* /var/log/journal/* /var/cache/pacman/pkg/* \
  /var/lib/plasmalogin /var/lib/sddm /var/lib/systemd/random-seed \
  /root/.cache /home/linux/.cache /home/linux/.config 2>/dev/null || true
rm -f /etc/ssh/ssh_host_* /boot/* 2>/dev/null || true
find /usr/local -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
: > /etc/machine-id
# keep package manifests outside the image for the build record
pacman -Q > /build-packages.txt
pacman -Qeq > /build-packages-explicit.txt
'
mv "$R/build-packages.txt" "$DIR/packages.txt"
mv "$R/build-packages-explicit.txt" "$DIR/packages-explicit.txt"
# run-chroot creates bind-mount placeholder files in /dev; never bake them in.
find "$R/dev" -mindepth 1 -maxdepth 1 -delete 2>/dev/null || true
mkdir -p "$TMP"

echo "=== [4/7] Build btrfs rootfs image (zstd:3, shrink) ==="
ROOTFS_TMP="$TMP/navi-arch-rootfs.btrfs"
truncate -s 8G "$ROOTFS_TMP"
unshare_root 'set -e; mkfs.btrfs -f -L rootpart --compress zstd:3 --shrink -r "$1" "$2"' \
  bash "$R" "$ROOTFS_TMP"
btrfs check --readonly "$ROOTFS_TMP" >/tmp/navi-btrfs-check.log 2>&1 || { cat /tmp/navi-btrfs-check.log; exit 1; }
echo "btrfs check clean"
ROOTFS_BYTES="$(stat -c%s "$ROOTFS_TMP")"
ROOTFS_SHA="$(sha256sum "$ROOTFS_TMP" | awk '{print $1}')"

echo "=== [5/7] Build initrd, kpart, and clean ext4 bootpart ==="
# Keep boot/initrd firmware and static busybox in sync with rootfs/firmware.
mkdir -p "$BOOT/initrd/lib/firmware" "$BOOT/initrd/bin"
cp -a --remove-destination "$FW/." "$BOOT/initrd/lib/firmware/"
if [ -x "$R/usr/bin/busybox" ]; then
  cp --remove-destination "$R/usr/bin/busybox" "$BOOT/initrd/bin/busybox"
  chmod 0755 "$BOOT/initrd/bin/busybox"
else
  echo "ERROR: busybox missing from rootfs (add busybox to packages-explicit.txt)" >&2
  exit 1
fi
INITRD_XZ="$TMP/navi-debug-initrd.img.xz"
(cd "$BOOT/initrd" && find . -print0 | LC_ALL=C sort -z | \
  cpio --null -o --format=newc --owner=root:root --reproducible 2>/dev/null | \
  xz --check=crc32 -9e -T1 > "$INITRD_XZ")

KSTAGE="$TMP/kstage"
mkdir -p "$KSTAGE"
# The vboot bootloader stub is a 4096-byte zero placeholder for this ARM64
# depthcharge FIT image; generate it if missing (safe/redistributable).
if [ ! -e "$BOOT/image-src/bootloader.bin" ]; then
  truncate -s 4096 "$BOOT/image-src/bootloader.bin"
fi
cp "$BOOT/image-src/navi.its" "$BOOT/image-src/bootloader.bin" \
   "$BOOT/image-src/navi-arch.cmdline" "$KSTAGE/"
cp "$BOOT/Image-wip95" "$KSTAGE/Image"
xz --format=lzma -6 -c "$KSTAGE/Image" > "$KSTAGE/Image.lzma"
for sku in 0 1 2 5; do cp "$BOOT/dtb-sku${sku}.dtb" "$KSTAGE/dtb-sku${sku}.dtb"; done
cp "$INITRD_XZ" "$KSTAGE/navi-debug-initrd.img.xz"
(cd "$KSTAGE" && mkimage -f navi.its navi-debug.itb >/dev/null && \
  futility vbutil_kernel --pack "$TMP/navi-arch.kpart" \
    --keyblock /usr/share/vboot/devkeys/kernel.keyblock \
    --signprivate /usr/share/vboot/devkeys/kernel_data_key.vbprivk \
    --version 1 --config navi-arch.cmdline --bootloader bootloader.bin \
    --vmlinuz navi-debug.itb --arch arm64 >/dev/null)
futility vbutil_kernel --verify "$TMP/navi-arch.kpart" >/tmp/navi-kpart-verify.log 2>&1 || { cat /tmp/navi-kpart-verify.log; exit 1; }
grep -q 'Body verification succeeded' /tmp/navi-kpart-verify.log

BSTAGE="$TMP/bootstage"
mkdir -p "$BSTAGE/dtb-$KREL"
cp "$BOOT/Image-wip95" "$BSTAGE/Image-$KREL"
cp "$INITRD_XZ" "$BSTAGE/initrd.img-debug-$KREL"
cp "$TMP/navi-arch.kpart" "$BSTAGE/vmlinux.kpart-debug-$KREL"
cp "$BOOT/image-src/navi-arch.cmdline" "$BSTAGE/cmdline-debug-$KREL"
cp "$BOOT/dtb-sku"*.dtb "$BSTAGE/dtb-$KREL/"
BOOTPART_TMP="$TMP/bootpart-arch.img"
truncate -s 512M "$BOOTPART_TMP"
unshare_root 'set -e; mkfs.ext4 -q -F -L bootpart -d "$1" "$2"' bash "$BSTAGE" "$BOOTPART_TMP"
e2fsck -fn "$BOOTPART_TMP" >/tmp/navi-e2fsck.log 2>&1 || { cat /tmp/navi-e2fsck.log; exit 1; }
BOOTPART_BYTES="$(stat -c%s "$BOOTPART_TMP")"
BOOTPART_SHA="$(sha256sum "$BOOTPART_TMP" | awk '{print $1}')"
KPART_BYTES="$(stat -c%s "$TMP/navi-arch.kpart")"
KPART_SHA="$(sha256sum "$TMP/navi-arch.kpart" | awk '{print $1}')"

echo "=== [6/7] Build full GPT disk image from scratch ==="
ROOT_SECT=$(( (ROOTFS_BYTES + 511) / 512 ))
START=1581056
END=$(( START + ROOT_SECT - 1 ))
TOTAL=$(( END + 2048 ))
IMG_BYTES=$(( TOTAL * 512 ))
IMG_TMP="$TMP/navi-arch-kde.img"
truncate -s "$IMG_BYTES" "$IMG_TMP"
sgdisk -o "$IMG_TMP" >/dev/null
sgdisk -n 1:8192:270335 -t 1:7F00 -c 1:KernelA \
       -n 2:270336:532479 -t 2:7F00 -c 2:KernelB \
       -n 3:532480:1581055 -t 3:8300 -c 3:bootpart \
       -n 4:${START}:${END} -t 4:8300 -c 4:rootpart \
       "$IMG_TMP" >/dev/null
# ChromeOS/depthcharge vboot kernel attributes are REQUIRED: priority>0,
# tries>0, successful flag (and legacy_boot on bootpart as in the original image).
cgpt add -i 1 -P 10 -T 2 -S 1 -E 0 "$IMG_TMP" >/dev/null
cgpt add -i 2 -P 15 -T 1 -S 0 -E 0 "$IMG_TMP" >/dev/null
cgpt add -i 3 -B 1 "$IMG_TMP" >/dev/null
sgdisk -v "$IMG_TMP" >/tmp/navi-sgdisk-verify.log || { cat /tmp/navi-sgdisk-verify.log; exit 1; }
[ "$(sgdisk -i 1 "$IMG_TMP" | sed -n 's/^Attribute flags: //p')" = "012A000000000000" ] || { echo "ERROR: KernelA vboot attributes not set" >&2; exit 1; }
[ "$(sgdisk -i 2 "$IMG_TMP" | sed -n 's/^Attribute flags: //p')" = "001F000000000000" ] || { echo "ERROR: KernelB vboot attributes not set" >&2; exit 1; }
[ "$(sgdisk -i 3 "$IMG_TMP" | sed -n 's/^Attribute flags: //p')" = "0000000000000004" ] || { echo "ERROR: bootpart legacy_boot attribute not set" >&2; exit 1; }
dd if="$TMP/navi-arch.kpart" of="$IMG_TMP" bs=512 seek=8192 conv=notrunc status=none
dd if="$TMP/navi-arch.kpart" of="$IMG_TMP" bs=512 seek=270336 conv=notrunc status=none
dd if="$BOOTPART_TMP" of="$IMG_TMP" bs=512 seek=532480 conv=notrunc status=none
dd if="$ROOTFS_TMP" of="$IMG_TMP" bs=512 seek="$START" conv=notrunc status=none
sync
IMG_SHA="$(sha256sum "$IMG_TMP" | awk '{print $1}')"
# Verify partition payloads inside the built image
for p in 1 2; do
  if [ "$p" = 1 ]; then skip=8192; else skip=270336; fi
  got="$(dd if="$IMG_TMP" bs=512 skip="$skip" count=$((KPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
  [ "$got" = "$KPART_SHA" ] || { echo "ERROR: kernel${p} payload hash mismatch" >&2; exit 1; }
done
got="$(dd if="$IMG_TMP" bs=512 skip=532480 count=$((BOOTPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$BOOTPART_SHA" ] || { echo "ERROR: bootpart payload hash mismatch" >&2; exit 1; }
got="$(dd if="$IMG_TMP" bs=512 skip="$START" count="$ROOT_SECT" status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$ROOTFS_SHA" ] || { echo "ERROR: rootfs payload hash mismatch" >&2; exit 1; }

echo "=== [7/7] Install artifacts and write manifest ==="
mv "$ROOTFS_TMP" "$ROOTFS_IMG"
mv "$BOOTPART_TMP" "$BOOTPART_IMG"
mv "$TMP/navi-arch.kpart" "$KPART"
mv "$IMG_TMP" "$FULL_IMG"
cat > "$MANIFEST" <<MAN
# Generated by build-arch-image.sh (UTC $(date -u +%Y-%m-%dT%H:%M:%SZ))
IMAGE_NAME="navi-arch-kde.img"
IMAGE_BYTES="$IMG_BYTES"
IMAGE_SHA256="$IMG_SHA"
ROOTFS_BYTES="$ROOTFS_BYTES"
ROOTFS_SHA256="$ROOTFS_SHA"
BOOTPART_BYTES="$BOOTPART_BYTES"
BOOTPART_SHA256="$BOOTPART_SHA"
KPART_BYTES="$KPART_BYTES"
KPART_SHA256="$KPART_SHA"
KERNEL_RELEASE="$KREL"
GENERIC="$GENERIC"
MAN
printf '%s  %s\n' "$IMG_SHA" "$FULL_IMG" > "$DIR/navi-arch-kde.img.sha256"
printf '%s  %s\n' "$ROOTFS_SHA" "$ROOTFS_IMG" > "$DIR/navi-arch-rootfs.btrfs.sha256"
echo "Built:"
cat "$MANIFEST"
echo "Full image: $FULL_IMG ($IMG_BYTES bytes)"
