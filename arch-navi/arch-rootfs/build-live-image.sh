#!/bin/bash
# Build the Navi live USB installer image:
#   - generic installed target rootfs (btrfs, label navi-root, no installer)
#   - live rootfs (squashfs, with Qt installer GUI/backend and live overlay)
#   - signed kparts: live cmdline root=LABEL=navi-live rootfstype=squashfs
#     and internal target cmdline root=LABEL=navi-root
#   - GPT USB image:
#       part1/2 KernelA/KernelB (live kpart, priority 15 successful)
#       part3 navi-live ext4 containing live/rootfs.squashfs and
#             target/rootfs.btrfs (raw btrfs image; installed system is btrfs)
#
# Output: arch-navi/arch-rootfs/navi-live.img + navi-live-manifest.env
# Local large intermediates: work/live/
# Env: NAVI_ROOTFS=DIR, NAVI_KREL=<release>,
#      NAVI_MKSQUASHFS=/path/to/mksquashfs
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
R="${NAVI_ROOTFS:-$DIR/rootfs}"
OUT="${NAVI_LIVE_OUT:-$PROJECT/work/live}"
IMG="$DIR/navi-live.img"
MAN="$DIR/navi-live-manifest.env"
KREL="${NAVI_KREL:-$(tr -d "[:space:]" < "$ROOT/kernel/kernel-release")}"
FW="$ROOT/firmware/lib/firmware"
BOOT="$ROOT/boot"
TMP="$OUT/.tmp.$$"
mkdir -p "$OUT" "$TMP"

while [ $# -gt 0 ]; do
  case "$1" in
    --rootfs) shift; R="$1" ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    *) echo "ERROR: unknown argument: $1" >&2; exit 1 ;;
  esac
  shift
done

[ -d "$R" ] || { echo "ERROR: rootfs not found: $R" >&2; exit 1; }
[ -n "$KREL" ] || { echo "ERROR: empty kernel release" >&2; exit 1; }
for f in "$BOOT/Image-wip95" "$BOOT/image-src/navi.its" \
         "$BOOT/image-src/navi-arch-ufs.cmdline" \
         "$BOOT/image-src/navi-arch-live.cmdline" \
         "$BOOT/initrd/init" "$R/usr/bin/busybox" \
         "$ROOT/installer/navi-installer.cpp" \
         "$ROOT/installer/install-backend.py"; do
  [ -e "$f" ] || { echo "ERROR: missing build input: $f" >&2; exit 1; }
done
for sku in 0 1 2 5; do
  [ -e "$BOOT/dtb-sku${sku}.dtb" ] || { echo "ERROR: missing DTB sku${sku}" >&2; exit 1; }
done
[ -d "$ROOT/overlay-live/files" ] || { echo "ERROR: missing overlay-live files" >&2; exit 1; }

MKSQUASHFS="${NAVI_MKSQUASHFS:-$(command -v mksquashfs || true)}"
[ -n "$MKSQUASHFS" ] && [ -x "$MKSQUASHFS" ] || {
  echo "ERROR: mksquashfs not found (install squashfs-tools or set NAVI_MKSQUASHFS)" >&2; exit 1;
}
for c in mkfs.btrfs btrfs futility mkimage sgdisk cgpt mkfs.ext4 e2fsck xz cpio; do
  command -v "$c" >/dev/null 2>&1 || { echo "ERROR: missing host tool: $c" >&2; exit 1; }
done

unshare_root() {
  unshare --user --map-users=0:$(id -u):1 --map-users=1:100000:65535 \
    --map-groups=0:$(id -g):1 --map-groups=1:100000:65535 \
    --mount --pid --fork bash -c "$@"
}
chroot_run() {
  NAVI_ROOTFS="$R" "$DIR/run-chroot.sh" "$@"
}
chroot_bash() {
  NAVI_ROOTFS="$R" "$DIR/run-chroot.sh" /bin/bash -c "$1"
}

MANAGED_PATHS=(
  etc/fstab etc/hostname etc/hosts etc/localtime etc/timezone
  etc/sddm.conf.d etc/sudoers.d
  etc/systemd/system/navi-grow-rootfs.service
  etc/NetworkManager/system-connections
  home/linux/.ssh
  usr/share/navi-installer usr/local/lib/navi-installer
  usr/share/applications/navi-installer.desktop
  home/linux/Desktop
)
MANAGED_STR="${MANAGED_PATHS[*]}"
BACKUP_TAR="$TMP/rootfs-managed-backup.tar"
ORIG_PRESENT="$TMP/rootfs-managed-present.txt"
RESTORE_NEEDED=0

restore_rootfs() {
  [ "$RESTORE_NEEDED" = "1" ] || return 0
  RESTORE_NEEDED=0
  set +e
  chroot_bash "for p in $MANAGED_STR; do rm -rf \"/\$p\"; done"
  if [ -s "$BACKUP_TAR" ]; then
    chroot_bash 'tar -C / -xf -' < "$BACKUP_TAR"
  fi
  for p in "${MANAGED_PATHS[@]}"; do
    if ! grep -qxF "$p" "$ORIG_PRESENT" 2>/dev/null; then
      chroot_bash "rm -rf '/$p'"
    fi
  done
}
cleanup() {
  rc=$?
  set +e
  restore_rootfs
  rm -rf "$TMP"
  exit "$rc"
}
trap cleanup EXIT

echo "=== [1/9] Backing up managed rootfs files and stripping private secrets ==="
chroot_bash "for p in $MANAGED_STR; do if [ -e \"/\$p\" ] || [ -L \"/\$p\" ]; then echo \"\$p\"; fi; done" > "$ORIG_PRESENT"
chroot_bash "mapfile -t ap < <(for p in $MANAGED_STR; do if [ -e \"/\$p\" ] || [ -L \"/\$p\" ]; then printf '%s\\n' \"\$p\"; fi; done); if [ \"\${#ap[@]}\" -gt 0 ]; then tar -C / -cf - -- \"\${ap[@]}\"; fi" > "$BACKUP_TAR"
RESTORE_NEEDED=1

chroot_bash '
set -e
# Guard against a damaged rootfs tree: user home must be owned by linux
# (uid/gid 1000), otherwise live/installed desktops cannot write their config.
[ -d /home/linux ] && [ "$(stat -c %u /home/linux)" = "1000" ] && [ "$(stat -c %g /home/linux)" = "1000" ] || {
  echo "ERROR: rootfs /home/linux must be owned by 1000:1000" >&2
  exit 1
}
# Generic target image: remove per-unit secrets and dev NOPASSWD rule.
rm -f /etc/NetworkManager/system-connections/*.nmconnection 2>/dev/null || true
rm -f /home/linux/.ssh/authorized_keys 2>/dev/null || true
rm -rf /home/alarm 2>/dev/null || true
rm -f /etc/sudoers.d/90-navi-dev
# Target rootfs is internal-UFS only.
cat > /etc/fstab <<EOF
LABEL=navi-root / btrfs rw,noatime,nodiratime,compress-force=zstd:3,ssd,noacl 0 0
EOF
chmod 0644 /etc/fstab
echo navi > /etc/hostname
printf "127.0.0.1 localhost\n::1 localhost\n127.0.1.1 navi.localdomain navi\n" > /etc/hosts
chmod 0644 /etc/hostname /etc/hosts
passwd -l root >/dev/null 2>&1 || true
passwd -l linux >/dev/null 2>&1 || true
# Clean transient state from the rootfs tree.
rm -rf /tmp/* /var/tmp/* /run/* /var/log/journal/* /var/cache/pacman/pkg/* \
  /var/lib/plasmalogin /var/lib/sddm /var/lib/systemd/random-seed \
  /root/.cache /home/linux/.cache /home/linux/.config 2>/dev/null || true
rm -f /etc/ssh/ssh_host_* /boot/* 2>/dev/null || true
: > /etc/machine-id
find /usr/local -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
'

echo "=== [2/9] Build generic target rootfs btrfs image (label navi-root) ==="
TARGET_IMG="$TMP/navi-target-rootfs.btrfs"
truncate -s 8G "$TARGET_IMG"
unshare_root 'set -e; mkfs.btrfs -f -L "$3" --compress zstd:3 --shrink -r "$1" "$2"' \
  bash "$R" "$TARGET_IMG" "navi-root"
btrfs check --readonly "$TARGET_IMG" >/tmp/navi-live-target-btrfs-check.log 2>&1 || {
  cat /tmp/navi-live-target-btrfs-check.log; exit 1
}
[ "$(blkid -p -s LABEL -o value "$TARGET_IMG" 2>/dev/null || true)" = "navi-root" ] || {
  echo "ERROR: target rootfs image label is not navi-root" >&2; exit 1
}
TARGET_BYTES="$(stat -c%s "$TARGET_IMG")"
TARGET_SHA="$(sha256sum "$TARGET_IMG" | awk '{print $1}')"

echo "=== [3/9] Build initrd and both kparts ==="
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
if [ ! -e "$BOOT/image-src/bootloader.bin" ]; then
  truncate -s 4096 "$BOOT/image-src/bootloader.bin"
fi

build_kpart() {
  local cmdline_file="$1"
  local out="$2"
  local kstage="$TMP/kstage-$(basename "$out" .kpart)"
  mkdir -p "$kstage"
  cp "$BOOT/image-src/navi.its" "$BOOT/image-src/bootloader.bin" \
     "$cmdline_file" "$kstage/"
  cp "$BOOT/Image-wip95" "$kstage/Image"
  xz --format=lzma -6 -c "$kstage/Image" > "$kstage/Image.lzma"
  for sku in 0 1 2 5; do cp "$BOOT/dtb-sku${sku}.dtb" "$kstage/dtb-sku${sku}.dtb"; done
  cp "$INITRD_XZ" "$kstage/navi-debug-initrd.img.xz"
  (cd "$kstage" && mkimage -f navi.its navi-debug.itb >/dev/null && \
    futility vbutil_kernel --pack "$out" \
      --keyblock /usr/share/vboot/devkeys/kernel.keyblock \
      --signprivate /usr/share/vboot/devkeys/kernel_data_key.vbprivk \
      --version 1 --config "$(basename "$cmdline_file")" \
      --bootloader bootloader.bin --vmlinuz navi-debug.itb --arch arm64 >/dev/null)
  futility vbutil_kernel --verify "$out" >/tmp/navi-live-kpart-verify.log 2>&1 || {
    cat /tmp/navi-live-kpart-verify.log; return 1
  }
  grep -q 'Body verification succeeded' /tmp/navi-live-kpart-verify.log
}
TARGET_KPART="$TMP/navi-arch-ufs.kpart"
LIVE_KPART="$TMP/navi-arch-live.kpart"
build_kpart "$BOOT/image-src/navi-arch-ufs.cmdline" "$TARGET_KPART"
build_kpart "$BOOT/image-src/navi-arch-live.cmdline" "$LIVE_KPART"
[ "$(stat -c%s "$TARGET_KPART")" -le 33554432 ] || { echo "ERROR: target kpart > 32 MiB" >&2; exit 1; }
futility dump_kernel_config "$TARGET_KPART" 2>/dev/null | grep -q 'root=LABEL=navi-root' || {
  echo "ERROR: target kpart cmdline wrong" >&2; exit 1
}
futility dump_kernel_config "$LIVE_KPART" 2>/dev/null | grep -q 'root=LABEL=navi-live' || {
  echo "ERROR: live kpart cmdline wrong" >&2; exit 1
}
futility dump_kernel_config "$LIVE_KPART" 2>/dev/null | grep -q 'rootfstype=squashfs' || {
  echo "ERROR: live kpart missing rootfstype=squashfs" >&2; exit 1
}
TARGET_KPART_BYTES="$(stat -c%s "$TARGET_KPART")"
TARGET_KPART_SHA="$(sha256sum "$TARGET_KPART" | awk '{print $1}')"
LIVE_KPART_BYTES="$(stat -c%s "$LIVE_KPART")"
LIVE_KPART_SHA="$(sha256sum "$LIVE_KPART" | awk '{print $1}')"

echo "=== [4/9] Install live overlay, installer GUI/backend and target payload ==="
cp -a "$ROOT/overlay-live/files/." "$R/"
mkdir -p "$R/usr/share/navi-installer" "$R/usr/local/lib/navi-installer"
cp "$TARGET_KPART" "$R/usr/share/navi-installer/navi-arch-ufs.kpart"
cp "$ROOT/installer/install-backend.py" "$R/usr/local/lib/navi-installer/install-backend.py"
chmod 0755 "$R/usr/local/lib/navi-installer/install-backend.py"
"$ROOT/tools/build-navi-installer.sh" "$R" "$R/usr/local/lib/navi-installer/navi-installer"
cat > "$TMP/payload.env" <<EOF
# Generated by build-live-image.sh (UTC $(date -u +%Y-%m-%dT%H:%M:%SZ))
TARGET_SOURCE="/run/navi-live/media/target/rootfs.btrfs"
TARGET_BYTES="$TARGET_BYTES"
TARGET_SHA256="$TARGET_SHA"
TARGET_KPART_BYTES="$TARGET_KPART_BYTES"
TARGET_KPART_SHA256="$TARGET_KPART_SHA"
EOF
cp "$TMP/payload.env" "$R/usr/share/navi-installer/payload.env"
chroot_bash '
set -e
# Live session: passwordless user (autologin + empty password if the greeter
# is shown) and live-only NOPASSWD sudo. The installed target gets a normal
# passworded account and sudo instead.
/usr/bin/passwd -u linux >/dev/null 2>&1 || true
/usr/bin/passwd -d linux >/dev/null 2>&1 || true
# Put the installer icon on the live desktop (not autostarted on boot).
install -d -o linux -g linux -m 0755 /home/linux/Desktop
install -o linux -g linux -m 0755 /usr/share/applications/navi-installer.desktop \
  "/home/linux/Desktop/Install Navi Linux.desktop"
[ "$(stat -c %u /home/linux)" = "1000" ] && [ "$(stat -c %u /home/linux/Desktop)" = "1000" ] || {
  echo "ERROR: live home/Desktop ownership wrong" >&2
  exit 1
}
chown root:root /etc/sudoers.d/90-navi-dev \
  /usr/share/navi-installer /usr/share/navi-installer/* \
  /usr/local/lib/navi-installer /usr/local/lib/navi-installer/* \
  /usr/share/applications/navi-installer.desktop \
  /etc/sddm.conf.d/20-live.conf /etc/hostname /etc/hosts /etc/fstab
chmod 0440 /etc/sudoers.d/90-navi-dev
chmod 0755 /usr/local/lib/navi-installer /usr/local/lib/navi-installer/navi-installer \
  /usr/local/lib/navi-installer/install-backend.py
chmod 0644 /usr/share/navi-installer/* \
  /usr/share/applications/navi-installer.desktop \
  /etc/sddm.conf.d/20-live.conf /etc/hostname /etc/hosts /etc/fstab
# Live root is ephemeral: do not run the btrfs grow service.
ln -sfn /dev/null /etc/systemd/system/navi-grow-rootfs.service
rm -rf /tmp/* /var/tmp/* /run/* /var/log/journal/* /var/cache/pacman/pkg/* \
  /var/lib/sddm /var/lib/systemd/random-seed 2>/dev/null || true
rm -f /etc/ssh/ssh_host_* 2>/dev/null || true
: > /etc/machine-id
find /usr/local -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
'

echo "=== [5/9] Build live squashfs rootfs ==="
LIVE_SQ="$TMP/navi-live-rootfs.squashfs"
# Run mksquashfs inside the mapped userns so rootfs ownership (root=0,
# linux=1000, etc.) is preserved; running it on the host would see shifted
# host IDs, and -all-root would break /home/linux and user services.
unshare_root 'exec "$1" "$2" "$3" -noappend -comp zstd -Xcompression-level 3 -no-xattrs -quiet -no-progress' \
  bash "$MKSQUASHFS" "$R" "$LIVE_SQ" >/tmp/navi-live-mksquashfs.log 2>&1 || {
    cat /tmp/navi-live-mksquashfs.log; exit 1
  }
LIVE_SQ_BYTES="$(stat -c%s "$LIVE_SQ")"
LIVE_SQ_SHA="$(sha256sum "$LIVE_SQ" | awk '{print $1}')"

echo "=== [6/9] Restore canonical rootfs tree ==="
restore_rootfs

echo "=== [7/9] Build live media ext4 (squashfs + target btrfs payload) ==="
MEDIA_STAGE="$TMP/media"
mkdir -p "$MEDIA_STAGE/live" "$MEDIA_STAGE/target"
cp "$LIVE_SQ" "$MEDIA_STAGE/live/rootfs.squashfs"
cp "$TARGET_IMG" "$MEDIA_STAGE/target/rootfs.btrfs"
MEDIA_BYTES=$(( LIVE_SQ_BYTES + TARGET_BYTES ))
MEDIA_BYTES=$(( MEDIA_BYTES + 268435456 + MEDIA_BYTES / 50 ))
MEDIA_BYTES=$(( ((MEDIA_BYTES + 1048575) / 1048576) * 1048576 ))
MEDIA_IMG="$TMP/navi-live-media.ext4"
truncate -s "$MEDIA_BYTES" "$MEDIA_IMG"
mkfs.ext4 -q -F -L navi-live -d "$MEDIA_STAGE" "$MEDIA_IMG"
e2fsck -fn "$MEDIA_IMG" >/tmp/navi-live-e2fsck.log 2>&1 || {
  cat /tmp/navi-live-e2fsck.log; exit 1
}
MEDIA_BYTES="$(stat -c%s "$MEDIA_IMG")"
MEDIA_SHA="$(sha256sum "$MEDIA_IMG" | awk '{print $1}')"

echo "=== [8/9] Assemble live USB GPT image ==="
MEDIA_SECT=$(( (MEDIA_BYTES + 511) / 512 ))
START=532480
END=$(( START + MEDIA_SECT - 1 ))
TOTAL=$(( END + 2048 ))
IMG_BYTES=$(( TOTAL * 512 ))
IMG_TMP="$TMP/navi-live.img"
truncate -s "$IMG_BYTES" "$IMG_TMP"
sgdisk -o "$IMG_TMP" >/dev/null
sgdisk -n 1:8192:270335 -t 1:7F00 -c 1:KernelA \
       -n 2:270336:532479 -t 2:7F00 -c 2:KernelB \
       -n 3:${START}:${END} -t 3:8300 -c 3:navi-live \
       "$IMG_TMP" >/dev/null
cgpt add -i 1 -P 15 -T 0 -S 1 -E 0 "$IMG_TMP" >/dev/null
cgpt add -i 2 -P 15 -T 0 -S 1 -E 0 "$IMG_TMP" >/dev/null
sgdisk -v "$IMG_TMP" >/tmp/navi-live-sgdisk-verify.log || {
  cat /tmp/navi-live-sgdisk-verify.log; exit 1
}
[ "$(sgdisk -i 1 "$IMG_TMP" | sed -n 's/^Attribute flags: //p')" = "010F000000000000" ] || {
  echo "ERROR: live KernelA attributes not set" >&2; exit 1;
}
[ "$(sgdisk -i 2 "$IMG_TMP" | sed -n 's/^Attribute flags: //p')" = "010F000000000000" ] || {
  echo "ERROR: live KernelB attributes not set" >&2; exit 1;
}
dd if="$LIVE_KPART" of="$IMG_TMP" bs=512 seek=8192 conv=notrunc status=none
dd if="$LIVE_KPART" of="$IMG_TMP" bs=512 seek=270336 conv=notrunc status=none
dd if="$MEDIA_IMG" of="$IMG_TMP" bs=512 seek="$START" conv=notrunc status=none
sync
IMG_SHA="$(sha256sum "$IMG_TMP" | awk '{print $1}')"
got="$(dd if="$IMG_TMP" bs=512 skip=8192 count=$((LIVE_KPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$LIVE_KPART_SHA" ] || { echo "ERROR: KernelA payload hash mismatch" >&2; exit 1; }
got="$(dd if="$IMG_TMP" bs=512 skip=270336 count=$((LIVE_KPART_BYTES/512)) status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$LIVE_KPART_SHA" ] || { echo "ERROR: KernelB payload hash mismatch" >&2; exit 1; }
got="$(dd if="$IMG_TMP" bs=512 skip="$START" count="$MEDIA_SECT" status=none | sha256sum | awk '{print $1}')"
[ "$got" = "$MEDIA_SHA" ] || { echo "ERROR: live media payload hash mismatch" >&2; exit 1; }

echo "=== [9/9] Install artifacts and manifest ==="
cp "$TARGET_KPART" "$OUT/navi-arch-ufs.kpart"
cp "$LIVE_KPART" "$OUT/navi-arch-live.kpart"
mv "$TARGET_IMG" "$OUT/navi-live-target-rootfs.btrfs"
mv "$LIVE_SQ" "$OUT/navi-live-rootfs.squashfs"
cp "$TMP/payload.env" "$OUT/navi-live-payload.env"
mv "$IMG_TMP" "$IMG"
cat > "$MAN" <<MAN
# Generated by build-live-image.sh (UTC $(date -u +%Y-%m-%dT%H:%M:%SZ))
IMAGE_NAME="navi-live.img"
IMAGE_BYTES="$IMG_BYTES"
IMAGE_SHA256="$IMG_SHA"
MEDIA_BYTES="$MEDIA_BYTES"
MEDIA_SHA256="$MEDIA_SHA"
LIVE_SQ_BYTES="$LIVE_SQ_BYTES"
LIVE_SQ_SHA256="$LIVE_SQ_SHA"
TARGET_BYTES="$TARGET_BYTES"
TARGET_SHA256="$TARGET_SHA"
LIVE_KPART_BYTES="$LIVE_KPART_BYTES"
LIVE_KPART_SHA256="$LIVE_KPART_SHA"
TARGET_KPART_BYTES="$TARGET_KPART_BYTES"
TARGET_KPART_SHA256="$TARGET_KPART_SHA"
LIVE_CMDLINE="root=LABEL=navi-live rootfstype=squashfs"
TARGET_CMDLINE="root=LABEL=navi-root"
KERNEL_RELEASE="$KREL"
GENERIC=1
MAN
printf '%s  %s\n' "$IMG_SHA" "$IMG" > "$DIR/navi-live.img.sha256"
echo "Built:"
cat "$MAN"
echo "Live image: $IMG ($IMG_BYTES bytes)"
