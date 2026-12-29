#!/bin/bash
# Rebuild a flashable Navi Debian image from the tracked source inputs.
#
# Usage:
#   work/build-navi-image.sh <name> [options]
#
# Options:
#   --base PATH          rootfs/full-image base (default work/navi-debian-provisioned-base.img)
#   --bootpart-base PATH bootpart ext4 base (default work/bootpart-display17.img)
#   --initrd-src DIR     initrd staging dir (default work/fixed-debug-initrd)
#   --image-src DIR      canonical ITS/cmdline/bootloader (default work/image-src)
#   --skip-kernel        skip make Image dtbs (reuse existing build output)
#
# Outputs:
#   work/navi-debian-<name>.img
#   work/bootpart-<name>.img
#   work/fit-<name>/
#   work/builds/<name>/  (manifest, kernel config, source patch, small input copies)
#
# The source tree linux-mtk-wip, initrd staging and image-src are the source of
# truth; the script never patches the running device rootfs. For rootfs changes
# made over SSH, snapshot the rootfs partition to a new base image and pass
# --base, or encode the configuration in a provisioning script.

set -euo pipefail
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-0}"
export TZ=UTC

NAME=""
BASE_IMAGE=""
BOOTPART_BASE=""
INITRD_SRC=""
IMAGE_SRC=""
SKIP_KERNEL=0

while [ $# -gt 0 ]; do
    case "$1" in
        --base) BASE_IMAGE="$2"; shift 2 ;;
        --bootpart-base) BOOTPART_BASE="$2"; shift 2 ;;
        --initrd-src) INITRD_SRC="$2"; shift 2 ;;
        --image-src) IMAGE_SRC="$2"; shift 2 ;;
        --skip-kernel) SKIP_KERNEL=1; shift ;;
        -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
        -*) echo "unknown option: $1" >&2; exit 1 ;;
        *)
            if [ -n "$NAME" ]; then echo "unexpected argument: $1" >&2; exit 1; fi
            NAME="$1"; shift ;;
    esac
done

if [ -z "$NAME" ]; then
    echo "usage: $0 <name> [--base PATH] [--bootpart-base PATH] [--initrd-src DIR] [--image-src DIR] [--skip-kernel]" >&2
    exit 1
fi

ROOT=$(cd "$(dirname "$0")/.." && pwd)
relpath() { realpath --relative-to="$ROOT" "$1"; }
WORK="$ROOT/work"
KDIR="$ROOT/linux-mtk-wip"
BASE_REF=${NAVI_BASE_REF:-f767ef494187f094c484e73756e1e54b49d86a6d}
BUILD="$WORK/navi-kbuild-wip"
BASE_IMAGE=${BASE_IMAGE:-$WORK/navi-debian-provisioned-base.img}
BOOTPART_BASE=${BOOTPART_BASE:-$WORK/bootpart-display17.img}
INITRD_SRC=${INITRD_SRC:-$WORK/fixed-debug-initrd}
IMAGE_SRC=${IMAGE_SRC:-$WORK/image-src}
CROSS=${CROSS_COMPILE:-aarch64-linux-gnu-}
FIT_DIR="$WORK/fit-$NAME"
OUT_IMAGE="$WORK/navi-debian-$NAME.img"
OUT_BOOTPART="$WORK/bootpart-$NAME.img"
MANIFEST_DIR="$WORK/builds/$NAME"
KRELEASE_FILES="/usr/share/vboot/devkeys/kernel.keyblock /usr/share/vboot/devkeys/kernel_data_key.vbprivk"

for f in "$BASE_IMAGE" "$BOOTPART_BASE" "$KDIR/Makefile" "$BUILD/.config" \
         "$INITRD_SRC/init" "$IMAGE_SRC/navi.its" "$IMAGE_SRC/navi-debug.cmdline" \
         "$IMAGE_SRC/bootloader.bin" $KRELEASE_FILES; do
    [ -e "$f" ] || { echo "missing required input: $f" >&2; exit 1; }
done

mkdir -p "$MANIFEST_DIR"
rm -rf "$FIT_DIR"
mkdir -p "$FIT_DIR"

echo "==> building kernel Image + dtbs from $KDIR"
if [ "$SKIP_KERNEL" -eq 0 ]; then
    make -C "$KDIR" O="$BUILD" ARCH=arm64 CROSS_COMPILE="$CROSS" -j4 Image dtbs
else
    echo "    (skipped by --skip-kernel)"
fi

KRELEASE=$(cat "$BUILD/include/config/kernel.release" 2>/dev/null || true)
[ -n "$KRELEASE" ] || { echo "cannot determine kernel release" >&2; exit 1; }
echo "==> kernel release: $KRELEASE"

echo "==> packing reproducible initrd from $INITRD_SRC"
(
    cd "$INITRD_SRC"
    find . -print0 | LC_ALL=C sort -z | \
        cpio --null -o --format=newc --owner=root:root --reproducible 2>"$MANIFEST_DIR/cpio.log" | \
        xz --check=crc32 -9e -T1 > "$FIT_DIR/navi-debug-initrd.img.xz"
)

echo "==> staging FIT"
cp "$IMAGE_SRC/navi.its" "$FIT_DIR/navi.its"
cp "$IMAGE_SRC/navi-debug.cmdline" "$FIT_DIR/navi-debug.cmdline"
cp "$IMAGE_SRC/bootloader.bin" "$FIT_DIR/bootloader.bin"
cp "$BUILD/arch/arm64/boot/Image" "$FIT_DIR/Image"
xz --format=lzma -6 -c "$FIT_DIR/Image" > "$FIT_DIR/Image.lzma"
for sku in 0 1 2 5; do
    cp "$BUILD/arch/arm64/boot/dts/mediatek/mt8196-rauru-navi-sku${sku}.dtb" \
       "$FIT_DIR/dtb-sku${sku}.dtb"
done

(
    cd "$FIT_DIR"
    mkimage -f navi.its navi-debug.itb >/dev/null
    futility vbutil_kernel --pack navi-debug.kpart \
        --keyblock /usr/share/vboot/devkeys/kernel.keyblock \
        --signprivate /usr/share/vboot/devkeys/kernel_data_key.vbprivk \
        --version 1 --config navi-debug.cmdline --bootloader bootloader.bin \
        --vmlinuz navi-debug.itb --arch arm64 >/dev/null
)

echo "==> building bootpart ($OUT_BOOTPART)"
cp --reflink=never "$BOOTPART_BASE" "$OUT_BOOTPART"
CMDS="$MANIFEST_DIR/bootpart-update.cmds"
cat > "$CMDS" <<CMDS_EOF
rm /initrd.img-debug-${KRELEASE}
write ${FIT_DIR}/navi-debug-initrd.img.xz /initrd.img-debug-${KRELEASE}
rm /vmlinux.kpart-debug-${KRELEASE}
write ${FIT_DIR}/navi-debug.kpart /vmlinux.kpart-debug-${KRELEASE}
CMDS_EOF
debugfs -w -f "$CMDS" "$OUT_BOOTPART" >"$MANIFEST_DIR/debugfs.log" 2>&1

echo "==> building full image ($OUT_IMAGE)"
cp --reflink=never "$BASE_IMAGE" "$OUT_IMAGE"
dd if="$FIT_DIR/navi-debug.kpart" of="$OUT_IMAGE" bs=512 seek=8192 conv=notrunc status=none
dd if="$FIT_DIR/navi-debug.kpart" of="$OUT_IMAGE" bs=512 seek=270336 conv=notrunc status=none
dd if="$OUT_BOOTPART" of="$OUT_IMAGE" bs=512 seek=532480 conv=notrunc status=none

echo "==> verifying"
sgdisk -v "$OUT_IMAGE" >"$MANIFEST_DIR/sgdisk.log"
tail -n 3 "$MANIFEST_DIR/sgdisk.log"
futility vbutil_kernel --verify "$FIT_DIR/navi-debug.kpart" >"$MANIFEST_DIR/kpart-verify.log"
grep -q 'Body verification succeeded' "$MANIFEST_DIR/kpart-verify.log"
VERIFY_TMP=$(mktemp -d)
trap 'rm -rf "$VERIFY_TMP"' EXIT
for pair in "0:kernel" "5:initrd"; do
    idx=${pair%%:*}; label=${pair##*:}
    dumpimage -T flat_dt -p "$idx" -o "$VERIFY_TMP/$label" "$FIT_DIR/navi-debug.itb" >/dev/null
done
[ "$(sha256sum "$VERIFY_TMP/kernel" | awk '{print $1}')" = "$(sha256sum "$FIT_DIR/Image.lzma" | awk '{print $1}')" ]
[ "$(sha256sum "$VERIFY_TMP/initrd" | awk '{print $1}')" = "$(sha256sum "$FIT_DIR/navi-debug-initrd.img.xz" | awk '{print $1}')" ]
python3 - "$OUT_IMAGE" "$FIT_DIR/navi-debug.kpart" <<'PY'
import sys
from pathlib import Path
img=Path(sys.argv[1]); k=Path(sys.argv[2]).read_bytes()
with img.open('rb') as f:
    for name,start in [('KernelA',8192),('KernelB',270336)]:
        f.seek(start*512)
        if f.read(len(k)) != k:
            raise SystemExit(f'{name} copy mismatch')
print('kernel copies verified: KernelA/KernelB')
PY

echo "==> writing manifest"
cp "$BUILD/.config" "$MANIFEST_DIR/kernel.config"
cp "$INITRD_SRC/init" "$MANIFEST_DIR/init"
cp "$IMAGE_SRC/navi.its" "$MANIFEST_DIR/navi.its"
cp "$IMAGE_SRC/navi-debug.cmdline" "$MANIFEST_DIR/navi-debug.cmdline"
cp "$IMAGE_SRC/bootloader.bin" "$MANIFEST_DIR/bootloader.bin"
(
    cd "$INITRD_SRC"
    find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum
) > "$MANIFEST_DIR/initrd-files.sha256"
git -C "$KDIR" status --short >"$MANIFEST_DIR/git-status.txt"
git -C "$KDIR" rev-parse HEAD >"$MANIFEST_DIR/git-head.txt"
# Capture the full source delta relative to the upstream baseline even when
# logical patches are committed on the Navi branch (and include any dirty
# working-tree changes for iteration builds).
git -C "$KDIR" diff --binary "$BASE_REF" >"$MANIFEST_DIR/kernel-source.patch"

{
    echo "name=$NAME"
    echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "kernel_release=$KRELEASE"
    echo "git_head=$(cat "$MANIFEST_DIR/git-head.txt")"
    echo "git_base_ref=$BASE_REF"
    echo "git_diff_sha256=$(sha256sum "$MANIFEST_DIR/kernel-source.patch" | awk '{print $1}')"
    echo "base_image=$(relpath "$BASE_IMAGE")"
    echo "base_image_sha256=$(sha256sum "$BASE_IMAGE" | awk '{print $1}')"
    echo "bootpart_base=$(relpath "$BOOTPART_BASE")"
    echo "bootpart_base_sha256=$(sha256sum "$BOOTPART_BASE" | awk '{print $1}')"
    echo "--- artifacts ---"
    (
        cd "$ROOT"
        sha256sum "$(relpath "$FIT_DIR/Image")" "$(relpath "$FIT_DIR/Image.lzma")" \
            "$(relpath "$FIT_DIR/dtb-sku0.dtb")" "$(relpath "$FIT_DIR/dtb-sku1.dtb")" \
            "$(relpath "$FIT_DIR/dtb-sku2.dtb")" "$(relpath "$FIT_DIR/dtb-sku5.dtb")" \
            "$(relpath "$FIT_DIR/navi-debug-initrd.img.xz")" "$(relpath "$FIT_DIR/navi-debug.kpart")" \
            "$(relpath "$OUT_BOOTPART")" "$(relpath "$OUT_IMAGE")"
    )
    echo "--- kernel Image md5 ---"
    ( cd "$ROOT" && md5sum "$(relpath "$FIT_DIR/Image")" )
} > "$MANIFEST_DIR/manifest.txt"

echo
cat "$MANIFEST_DIR/manifest.txt"
echo
echo "DONE: $OUT_IMAGE"
echo "Manifest/source copies: $MANIFEST_DIR/"
