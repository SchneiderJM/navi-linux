# Canonical Navi FIT/image source inputs

Text ITS/cmdline files are tracked and are the canonical image inputs:

- `navi.its` — FIT template (`Image`, `dtb-sku{0,1,2,5}`, `ramdisk-1`, `fdt`)
- `navi-debug.cmdline` — debug kernel command line (verbose serial/loglevel=7;
  also used for debug kpart builds)
- `navi-arch.cmdline` — production USB Arch image command line
  (`root=LABEL=rootpart`)
- `navi-arch-ufs.cmdline` — internal-UFS command line (`root=LABEL=navi-root`
  plus `systemd.gpt_auto=0` to avoid 4K-sector EFI-SYSTEM auto-mount at `/boot`)
- `navi-arch-live.cmdline` — live USB command line (`root=LABEL=navi-live`
  with `rootfstype=squashfs` + `systemd.gpt_auto=0`; initrd mounts the ext4
  live media, loop-mounts `live/rootfs.squashfs`, and overlays tmpfs)
- `navi-kexec.cmdline` — clean command line used when testing a raw Image via
  kexec
- Production cmdlines (`navi-arch.cmdline`, `navi-arch-ufs.cmdline`,
  `navi-arch-live.cmdline`) deliberately omit `console=ttyS0,115200`/`earlycon`
  and use `console=tty1` + `loglevel=4`: verbose serial logging added ~16s of
  UART output to boot. Keep serial/`loglevel=7` only in debug/kexec cmdlines.

Generated/local inputs (not committed):

- `bootloader.bin` — 4096-byte vboot bootloader stub used by
  `vbutil_kernel`. For this ARM64 FIT image it is a zero placeholder
  (SHA-256 `ad7facb2586fc6e966c004d7d1d16b024f5805ff7cb47c7a85dabd8b48892ca7`);
  `build-arch-image.sh` creates it automatically if missing.
- `../Image-wip95` and `../dtb-sku*.dtb` — built from the upstream kernel
  baseline + tracked patch series by `arch-navi/tools/build-kernel.sh`
  (see `docs/BUILDING.md`).
