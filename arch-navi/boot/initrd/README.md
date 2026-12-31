# Minimal Navi initramfs

`init` is the tracked init script. It is packed into the FIT image by
`arch-navi/arch-rootfs/build-arch-image.sh` along with:

- `bin/busybox` — generated at build time by copying the static
  `/usr/bin/busybox` from the bootstrapped Arch Linux ARM rootfs (the
  `busybox` package is in `arch-navi/arch-rootfs/packages-explicit.txt`).
  `bin/`, `lib/`, and firmware copies in this directory are gitignored.
- `lib/firmware/` — synced from `arch-navi/firmware/lib/firmware/` at build
  time.

`init` mounts proc/sys/devtmpfs, waits for `LABEL=rootpart`, mounts it as
btrfs, and `switch_root`s to `/sbin/init`. The kernel release string in the
banner is informational; the actual kernel/DTBs come from
`arch-navi/boot/Image-wip95` and `dtb-sku*.dtb` produced by
`arch-navi/tools/build-kernel.sh`.
