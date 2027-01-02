# Navi (MT8196) Linux bring-up

Unofficial, independent Linux bring-up and Arch Linux ARM + KDE Plasma build
scripts for the Lenovo Chromebook 14 Plus (Google Navi SKU5, MediaTek MT8196 /
Rauru).

Unofficial project: not affiliated with Google, Lenovo, MediaTek, Collabora,
or upstream Linux maintainers. Report issues here only — see
[SUPPORT.md](SUPPORT.md).

## Build quick start

Tested on an Arch Linux/CachyOS host with unprivileged user namespaces and
`qemu-aarch64` binfmt support. Full prerequisites and notes are in
[docs/BUILDING.md](docs/BUILDING.md); local-only asset links and hashes are in
[docs/ASSETS.md](docs/ASSETS.md).

```bash
# 1. Arch Linux ARM base rootfs tarball
./arch-navi/tools/fetch-arch-rootfs.sh

# 2. Firmware: public files + TI TAS2563 from a ChromeOS ROOT-A/extracted dir
./arch-navi/tools/fetch-firmware.sh --chromeos-root /path/to/chromeos-root

# 3. Kernel Image + DTBs (fetch baseline, apply local patches, build)
./arch-navi/tools/build-kernel.sh

# 4. Bootstrap the rootfs
./arch-navi/arch-rootfs/bootstrap-arch-rootfs.sh \
  --out arch-navi/arch-rootfs/rootfs

# 5. Build a generic disk image (use without --generic for personal image)
./arch-navi/arch-rootfs/build-arch-image.sh --generic

# 6. Check inputs and run offline preflight
./arch-navi/tools/check-build-inputs.sh
./arch-navi/tools/preflight-arch.sh

# 7. Flash to a USB device (replace /dev/sdX)
sudo ./arch-navi/tools/flash-navi-arch-image.sh /dev/sdX \
  arch-navi/arch-rootfs/navi-arch-kde.img
```


### Live installer USB (alternative)

The live USB image boots a passwordless KDE live session with a desktop
**Install Navi Linux** icon; the Qt installer configures user/password,
hostname and timezone, writes a normal btrfs rootfs to internal UFS `sda1`,
installs the signed kernel kpart to internal `KERN-A/B`, and keeps ChromeOS
recovery/root/OEM/EFI partitions intact. Developer mode is required. The
installed system contains no squashfs/live/installer files (squashfs is only
the live USB root).

```bash
# Host needs squashfs-tools (mksquashfs) in addition to the packages above.
./arch-navi/arch-rootfs/build-live-image.sh
./arch-navi/tools/preflight-live.sh
sudo ./arch-navi/tools/flash-navi-live-image.sh /dev/sdX \
  arch-navi/arch-rootfs/navi-live.img
sudo ./arch-navi/tools/verify-navi-live-usb.sh /dev/sdX
```

Details: [docs/ARCH_KDE.md](docs/ARCH_KDE.md#live-usb-installer-and-stock-chromeos-installation-validated-2027-01-02).

Details: [docs/BUILDING.md](docs/BUILDING.md) ·
[docs/ASSETS.md](docs/ASSETS.md) · [docs/ARCH_KDE.md](docs/ARCH_KDE.md) ·
[docs/FINGERPRINT.md](docs/FINGERPRINT.md) ·
[dev_mode_tweaks/README.md](dev_mode_tweaks/README.md) ·
[docs/CHECKPOINT.md](docs/CHECKPOINT.md) ·
[CONTRIBUTING.md](CONTRIBUTING.md)

## No warranty

This project is provided "as is", without warranty of any kind, express or
implied, including but not limited to the warranties of merchantability,
fitness for a particular purpose, and noninfringement. In no event shall the
authors or copyright holders be liable for any claim, damages, or other
liability, whether in an action of contract, tort, or otherwise, arising from,
out of, or in connection with the project or the use or other dealings in the
project. Use at your own risk.
