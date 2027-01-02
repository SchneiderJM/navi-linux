# Building the Navi Arch Linux ARM + KDE image

This repository is an **unofficial, independent** bring-up workspace for the
Lenovo Chromebook 14 Plus (Google Navi, MT8196 / Rauru). The build is
reproducible from this repo plus a small set of local/generated inputs
documented in [ASSETS.md](ASSETS.md). Paths below are relative to the
repository root.

## Host requirements

The validated build host was Arch Linux/CachyOS (x86_64) with unprivileged
user namespaces (subuid/subgid mapping for uid 1000) and binfmt_misc
`qemu-aarch64` support for executing the aarch64 chroot.

Install roughly (package names on Arch/CachyOS):

```bash
sudo pacman -S --needed base-devel git curl python qemu-user-static-binfmt \
  vboot-utils u-boot-tools btrfs-progs e2fsprogs gptfdisk squashfs-tools \
  cpio xz libarchive clang lld qt6-base
```

Kernel builds additionally need an arm64 cross toolchain
(`aarch64-linux-gnu-gcc`, e.g. from your distro/AUR) or an arm64 host. The
battery KCM host build needs `clang++`, `ld.lld`, and Qt 6 `moc`.

## 1. Prepare local inputs

See [ASSETS.md](ASSETS.md) for the full provenance/hash table.

```bash
# 1. Arch Linux ARM base rootfs tarball (gitignored cache)
./arch-navi/tools/fetch-arch-rootfs.sh

# 2. Public firmware files (linux-firmware + wireless-regdb)
#    TI TAS2563 files must be copied from a read-only ChromeOS ROOT-A/recovery
#    image (or --tas-dir DIR); they are not redistributed here.
./arch-navi/tools/fetch-firmware.sh --chromeos-root /path/to/chromeos-root

# 3. Kernel Image + DTBs (clones baseline, applies local 31-patch series, builds)
#    If you already have a prepared linux-mtk-wip tree, pass --src DIR instead.
./arch-navi/tools/build-kernel.sh

# Optional sanity check of local inputs:
./arch-navi/tools/check-build-inputs.sh
```

The kernel baseline is `f767ef494187f094c484e73756e1e54b49d86a6d` from the
public [Collabora MTK AIoT Linux repository](https://gitlab.collabora.com/mediatek/aiot/linux.git)
(`wip/mtk/mtk-staging`). `build-kernel.sh` applies the tracked patch series in
`arch-navi/kernel/patch-series-audio_bringup/` and installs `Image-wip95` and
`dtb-sku*.dtb` into `arch-navi/boot/`.

## 2. Bootstrap the Arch rootfs

```bash
./arch-navi/arch-rootfs/bootstrap-arch-rootfs.sh \
  --out arch-navi/arch-rootfs/rootfs
```

This extracts the cached ALARM tarball, initializes the Arch Linux ARM keyring,
installs the explicit package set from
`arch-navi/arch-rootfs/packages-explicit.txt` (including stock `fprintd`,
`sddm`, Plasma/KDE, Plasma Wayland), removes the stock kernel/firmware, creates
the `linux`/`root` users, and applies the tracked overlay and local
`libfprint-crfpmoc` package. Local private WiFi/SSH files are not required.

## 3. Build the image

```bash
# Personal/development image: uses arch-navi/overlay/private/ if present.
./arch-navi/arch-rootfs/build-arch-image.sh

# Generic/redistributable image: excludes WiFi/SSH secrets, locks accounts.
./arch-navi/arch-rootfs/build-arch-image.sh --generic
```

Outputs (all gitignored):

- `arch-navi/arch-rootfs/navi-arch-kde.img` — full GPT disk image
- `arch-navi/arch-rootfs/navi-arch-rootfs.btrfs` — rootfs partition
- `arch-navi/boot/navi-arch.kpart`, `arch-navi/boot/bootpart-arch.img`
- `arch-navi/arch-rootfs/navi-arch-manifest.env` — hashes/sizes

`build-arch-image.sh` applies the documented overlay (including SDDM +
fingerprint PAM, battery KCM, UCM, services), cleans transient state, builds
the battery KCM against the rootfs Qt6/KF6, verifies the 102 required kernel
config symbols, builds the initrd with the rootfs's static `busybox` (and
generates the 4096-byte zero `bootloader.bin` stub if absent), builds the
vboot kpart and ext4 bootpart, and assembles the GPT image with required
ChromeOS/depthcharge vboot attributes.

## 3b. Build the live installer USB image

The live/installer image is built from the same canonical rootfs tree and
kernel/DTB inputs. It builds a generic installed-target btrfs image (no
installer/live files, no private secrets, default accounts locked), a live
squashfs rootfs containing the Qt installer GUI/backend, and an ext4 live
media partition holding both payloads inside the USB image:

```bash
./arch-navi/arch-rootfs/build-live-image.sh
./arch-navi/tools/preflight-live.sh
```

Outputs (gitignored except the manifest):

- `arch-navi/arch-rootfs/navi-live.img` — live installer USB GPT image
- `arch-navi/arch-rootfs/navi-live-manifest.env` — image/partition hashes
- `work/live/` — local intermediate payloads/kparts/squashfs used by preflight

The live session autologins as `linux` with no password, shows an
**Install Navi Linux** desktop icon (no autostart), and the installer detects
stock ChromeOS storage vs an existing Navi Linux install. It writes the real
btrfs target rootfs to internal `sda1`, configures user/password/hostname/
timezone with normal wheel sudo, installs the signed UFS kpart into internal
`KERN-A`/`KERN-B`, backs up GPT metadata + old kernel slots under
`/var/backups/navi-installer-*` in the target, and preserves ChromeOS
recovery/root/OEM/EFI partitions. The installed target contains **no
squashfs**: squashfs is only the live USB root. Stock ChromeOS hosting
requires developer mode. See
[ARCH_KDE.md](ARCH_KDE.md#live-usb-installer-and-stock-chromeos-installation-validated-2027-01-02).

## 4. Offline preflight and checks

```bash
./arch-navi/tools/check-docs.sh
./arch-navi/tools/check-build-inputs.sh
./arch-navi/tools/preflight-arch.sh
./arch-navi/tools/preflight-live.sh
./arch-navi/tools/check-public-repo.sh
```

`preflight-arch.sh` verifies kernel/config/patch-series sync, image/partition
hashes and metadata, btrfs/e2fsck/vboot verification, firmware sync, rootfs
services/config (including SDDM + fingerprint stack and `/home/linux`
ownership), generic-vs-personal secret checks, and docs. `preflight-live.sh`
verifies the live image/manifest, embedded live squashfs, target btrfs image,
kpart cmdlines/signatures and partition attrs. `check-public-repo.sh` runs
shell/Python syntax and unit tests (including installer backend tests) and
hygiene checks without large assets.

## 5. Flash and verify

Flashing **erases the target USB device**. Always verify the device path:

```bash
# Full Arch system image on USB (USB-root boot)
sudo umount /dev/sdb?* 2>/dev/null || true
sudo ./arch-navi/tools/flash-navi-arch-image.sh /dev/sdb arch-navi/arch-rootfs/navi-arch-kde.img
sudo ./arch-navi/tools/verify-navi-arch-usb.sh /dev/sdb

# Live installer image (live KDE session -> install to internal UFS)
sudo ./arch-navi/tools/flash-navi-live-image.sh /dev/sdb arch-navi/arch-rootfs/navi-live.img
sudo ./arch-navi/tools/verify-navi-live-usb.sh /dev/sdb
```

Details, hashes, generic-image warnings, device SSH/validation notes, and
hardware caveats are in [ARCH_KDE.md](ARCH_KDE.md) and [CHECKPOINT.md](CHECKPOINT.md).

## Kernel-only development

```bash
cd arch-navi/kernel
make -C linux-mtk-wip O="$PWD/build-wip" ARCH=arm64 \
  CROSS_COMPILE=aarch64-linux-gnu- KCONFIG_CONFIG="$PWD/kernel.config-wip95" olddefconfig
make -C linux-mtk-wip O="$PWD/build-wip" ARCH=arm64 \
  CROSS_COMPILE=aarch64-linux-gnu- -j4 Image dtbs
```

Before rebuilding the image, keep `arch-navi/kernel/UPSTREAM_STATUS.md`, the
patch series, and the build records in sync (`./arch-navi/tools/check-kernel.sh`).
See [KERNEL_PATCHES.md](KERNEL_PATCHES.md).

## SDDM, fingerprint, and generic image notes

- The login manager is **SDDM 0.21** with Breeze theme; the tracked PAM stack
  `/etc/pam.d/sddm` tries typed password first (preserving KWallet unlock),
  or uses `pam_fprintd` when the empty password field is submitted (Enter).
  See [FINGERPRINT.md](FINGERPRINT.md).
- `--generic` omits `arch-navi/overlay/private/`, deletes WiFi profiles/SSH
  keys, and locks root/linux passwords in the resulting image.
- Do not redistribute a personal image: it can contain WiFi PSKs and SSH keys.
