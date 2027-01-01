#!/bin/bash
# Build internal-UFS rootfs and kpart assets without touching the current USB
# image/manifest. Outputs go to work/ufs by default (override NAVI_UFS_OUT).
#
# Internal rootfs label is "navi-root" (distinct from USB "rootpart"); fstab
# mounts / by LABEL=navi-root and has no separate bootpart mount. The kpart
# uses the same initrd script with root=LABEL=navi-root.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
R="${NAVI_ROOTFS:-$DIR/rootfs}"
OUT="${NAVI_UFS_OUT:-$PROJECT/work/ufs}"
ROOT_LABEL="navi-root"
KREL="${NAVI_KREL:-$(tr -d "[:space:]" < "$ROOT/kernel/kernel-release")}"
FW="$ROOT/firmware/lib/firmware"
BOOT="$ROOT/boot"
TMP="$OUT/.tmp.$$"
FSTAB="$R/etc/fstab"
mkdir -p "$OUT" "$TMP"
cp -a "$FSTAB" "$TMP/fstab.orig"
trap 'cp -a "$TMP/fstab.orig" "$FSTAB" 2>/dev/null || true; rm -rf "$TMP"' EXIT

[ -d "$R" ] || { echo "ERROR: rootfs not found: $R" >&2; exit 1; }
[ -n "$KREL" ] || { echo "ERROR: empty kernel release" >&2; exit 1; }
for f in "$BOOT/Image-wip95" "$BOOT/image-src/navi.its" \
         "$BOOT/image-src/navi-arch-ufs.cmdline" \
         "$BOOT/initrd/init" "$R/usr/bin/busybox"; do
  [ -e "$f" ] || { echo "ERROR: missing build input: $f" >&2; exit 1; }
done
for sku in 0 1 2 5; do
  [ -e "$BOOT/dtb-sku${sku}.dtb" ] || { echo "ERROR: missing DTB sku${sku}" >&2; exit 1; }
done

unshare_root() {
  unshare --user --map-users=0:$(id -u):1 --map-users=1:100000:65535 \
    --map-groups=0:$(id -g):1 --map-groups=1:100000:65535 \
    --mount --pid --fork bash -c "$@"
}

echo "=== [1/5] Patch rootfs fstab for internal UFS ==="
cat > "$FSTAB" <<EOF
LABEL=$ROOT_LABEL / btrfs rw,noatime,nodiratime,compress-force=zstd:3,ssd,noacl 0 0
EOF
chmod 0644 "$FSTAB"

echo "=== [2/5] Build internal rootfs btrfs image (label $ROOT_LABEL) ==="
ROOTFS_TMP="$TMP/navi-arch-ufs-rootfs.btrfs"
truncate -s 8G "$ROOTFS_TMP"
unshare_root 'set -e; mkfs.btrfs -f -L "$3" --compress zstd:3 --shrink -r "$1" "$2"' \
  bash "$R" "$ROOTFS_TMP" "$ROOT_LABEL"
cp -a "$TMP/fstab.orig" "$FSTAB"
btrfs check --readonly "$ROOTFS_TMP" >/tmp/navi-ufs-btrfs-check.log 2>&1 || {
  cat /tmp/navi-ufs-btrfs-check.log; exit 1
}
[ "$(blkid -p -s LABEL -o value "$ROOTFS_TMP" 2>/dev/null || true)" = "$ROOT_LABEL" ] || {
  echo "ERROR: generated rootfs label is not $ROOT_LABEL" >&2; exit 1
}

echo "=== [3/5] Build initrd ==="
mkdir -p "$TMP/initrd/bin" "$TMP/initrd/lib/firmware" \
  "$TMP/initrd/proc" "$TMP/initrd/sys" "$TMP/initrd/dev" "$TMP/initrd/newroot"
cp -a "$BOOT/initrd/init" "$TMP/initrd/init"
chmod 0755 "$TMP/initrd/init"
cp -a "$FW/." "$TMP/initrd/lib/firmware/"
cp "$R/usr/bin/busybox" "$TMP/initrd/bin/busybox"
chmod 0755 "$TMP/initrd/bin/busybox"
INITRD_XZ="$TMP/navi-debug-initrd.img.xz"
(cd "$TMP/initrd" && find . -print0 | LC_ALL=C sort -z | \
  cpio --null -o --format=newc --owner=root:root --reproducible 2>/dev/null | \
  xz --check=crc32 -9e -T1 > "$INITRD_XZ")

echo "=== [4/5] Build internal-root kpart ==="
KSTAGE="$TMP/kstage"
mkdir -p "$KSTAGE"
if [ ! -e "$BOOT/image-src/bootloader.bin" ]; then
  truncate -s 4096 "$BOOT/image-src/bootloader.bin"
fi
cp "$BOOT/image-src/navi.its" "$BOOT/image-src/bootloader.bin" \
   "$BOOT/image-src/navi-arch-ufs.cmdline" "$KSTAGE/"
cp "$BOOT/Image-wip95" "$KSTAGE/Image"
xz --format=lzma -6 -c "$KSTAGE/Image" > "$KSTAGE/Image.lzma"
for sku in 0 1 2 5; do cp "$BOOT/dtb-sku${sku}.dtb" "$KSTAGE/dtb-sku${sku}.dtb"; done
cp "$INITRD_XZ" "$KSTAGE/navi-debug-initrd.img.xz"
(cd "$KSTAGE" && mkimage -f navi.its navi-debug.itb >/dev/null && \
  futility vbutil_kernel --pack "$TMP/navi-arch-ufs.kpart" \
    --keyblock /usr/share/vboot/devkeys/kernel.keyblock \
    --signprivate /usr/share/vboot/devkeys/kernel_data_key.vbprivk \
    --version 1 --config navi-arch-ufs.cmdline --bootloader bootloader.bin \
    --vmlinuz navi-debug.itb --arch arm64 >/dev/null)
futility vbutil_kernel --verify "$TMP/navi-arch-ufs.kpart" >/tmp/navi-ufs-kpart-verify.log 2>&1 || {
  cat /tmp/navi-ufs-kpart-verify.log; exit 1
}
grep -q 'Body verification succeeded' /tmp/navi-ufs-kpart-verify.log
KPART_BYTES="$(stat -c%s "$TMP/navi-arch-ufs.kpart")"
[ "$KPART_BYTES" -le 33554432 ] || { echo "ERROR: kpart exceeds 32 MiB internal slot" >&2; exit 1; }
futility dump_kernel_config "$TMP/navi-arch-ufs.kpart" 2>/dev/null | grep -q 'root=LABEL=navi-root' || {
  echo "ERROR: kpart cmdline missing root=LABEL=navi-root" >&2; exit 1
}

echo "=== [5/5] Install assets and manifest ==="
ROOTFS_BYTES="$(stat -c%s "$ROOTFS_TMP")"
ROOTFS_SHA="$(sha256sum "$ROOTFS_TMP" | awk '{print $1}')"
KPART_SHA="$(sha256sum "$TMP/navi-arch-ufs.kpart" | awk '{print $1}')"
mv "$ROOTFS_TMP" "$OUT/navi-arch-ufs-rootfs.btrfs"
mv "$TMP/navi-arch-ufs.kpart" "$OUT/navi-arch-ufs.kpart"
printf '%s  %s\n' "$ROOTFS_SHA" "$OUT/navi-arch-ufs-rootfs.btrfs" > "$OUT/navi-arch-ufs-rootfs.btrfs.sha256"
printf '%s  %s\n' "$KPART_SHA" "$OUT/navi-arch-ufs.kpart" > "$OUT/navi-arch-ufs.kpart.sha256"
cat > "$OUT/navi-arch-ufs-manifest.env" <<MAN
# Generated by build-ufs-assets.sh (UTC $(date -u +%Y-%m-%dT%H:%M:%SZ))
UFS_ROOTFS_LABEL="$ROOT_LABEL"
UFS_ROOTFS_BYTES="$ROOTFS_BYTES"
UFS_ROOTFS_SHA256="$ROOTFS_SHA"
UFS_KPART_BYTES="$KPART_BYTES"
UFS_KPART_SHA256="$KPART_SHA"
UFS_ROOT_CMDLINE="root=LABEL=$ROOT_LABEL"
KERNEL_RELEASE="$KREL"
MAN
echo "Built internal-UFS assets in $OUT:"
cat "$OUT/navi-arch-ufs-manifest.env"
