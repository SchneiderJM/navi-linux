# Local build assets and redistribution notes

This repository contains source, configuration, kernel patches, and build
scripts only. Large generated artifacts and third-party blobs are intentionally
**not committed**. This page lists every external/local input needed to build
the Arch Linux ARM + KDE image, where to obtain it, and the exact files/hashes
validated for the checked-in snapshot.

Other downloaded packages, images, rootfs trees, kernel build outputs, and
personal device credentials are gitignored. Never commit `.env`, WiFi PSK
profiles, SSH keys, VPD contents, or firmware blobs.

## 1. Kernel source and build outputs

| Input | Source / link | Destination | Notes |
|---|---|---|---|
| Upstream kernel source | [Collabora MTK AIoT Linux](https://gitlab.collabora.com/mediatek/aiot/linux.git), branch `wip/mtk/mtk-staging`, baseline commit `f767ef494187f094c484e73756e1e54b49d86a6d` | `arch-navi/kernel/linux-mtk-wip/` (gitignored) | `arch-navi/tools/build-kernel.sh` fetches the baseline and applies the 31-patch local series if the tree is missing/at baseline. |
| Local kernel patch series | Tracked in this repo: `arch-navi/kernel/patch-series-audio_bringup/` | same | `git am` applied on top of baseline. See [KERNEL_PATCHES.md](KERNEL_PATCHES.md) and `arch-navi/kernel/UPSTREAM_STATUS.md`. |
| Kernel `Image` + `dtb-sku*.dtb` | Built from the above with `arch-navi/kernel/kernel.config-wip95` | `arch-navi/boot/Image-wip95`, `arch-navi/boot/dtb-sku*.dtb` (gitignored) | Produced by `arch-navi/tools/build-kernel.sh`; not redistributed as binaries. Requires an arm64 cross toolchain (`aarch64-linux-gnu-gcc`) or native arm64 build host. |

## 2. Arch Linux ARM rootfs

| Input | Source / link | Destination | Notes |
|---|---|---|---|
| ALARM aarch64 base tarball | [Arch Linux ARM downloads](https://archlinuxarm.org/download) / direct `http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz` | `arch-navi/arch-rootfs/cache/ArchLinuxARM-aarch64-latest.tar.gz` (gitignored) | Use `arch-navi/tools/fetch-arch-rootfs.sh`. The `latest` tarball changes; the snapshot used for the validated image had SHA-256 `42a4eeaa038994ffd31fa173256ef2f0ef511358eeb41b9ea1f8626391b9b319`. |
| Arch package set | Defined in `arch-navi/arch-rootfs/packages-explicit.txt` (exact snapshot versions in `packages.txt`) | built rootfs tree (gitignored) | `bootstrap-arch-rootfs.sh` installs packages from ALARM repositories at build time. Local `libfprint-crfpmoc` is built from its tracked PKGBUILD. |
| Initrd busybox | Arch ARM `busybox` package (installed into the rootfs via `packages-explicit.txt`) | `arch-navi/boot/initrd/bin/busybox` (gitignored, generated) | `build-arch-image.sh` copies the static `/usr/bin/busybox` from the rootfs into the initrd on every build. |
| vboot bootloader stub | Generated 4096-byte zero placeholder (SHA-256 `ad7facb2586fc6e966c004d7d1d16b024f5805ff7cb47c7a85dabd8b48892ca7`) | `arch-navi/boot/image-src/bootloader.bin` (gitignored, generated) | `build-arch-image.sh` creates it automatically if missing; no external blob is needed. |

## 2b. Live installer image (generated local artifacts)

`arch-navi/arch-rootfs/build-live-image.sh` generates the live/installer USB
image from the same rootfs tree and kernel/DTB/firmware inputs above, using
host `mksquashfs` (`squashfs-tools`) and ext4 tooling:

| Artifact | Tracked? | Notes |
|---|---|---|
| `arch-navi/arch-rootfs/navi-live.img` | no (gitignored) | Live USB GPT image (KernelA/KernelB + ext4 `navi-live` media containing squashfs live root and btrfs target payload) |
| `arch-navi/arch-rootfs/navi-live-manifest.env` | yes | Hashes/sizes for live image, squashfs, target rootfs, kparts, media |
| `work/live/navi-live-rootfs.squashfs` | no (gitignored) | Live squashfs rootfs (installer/live overlay only) |
| `work/live/navi-live-target-rootfs.btrfs` | no (gitignored) | Generic installed-target btrfs image (no live/installer files) |
| `work/live/navi-arch-live.kpart`, `navi-arch-ufs.kpart` | no (gitignored) | Signed live and internal-UFS kparts |
| `work/live/navi-live-payload.env` | no (gitignored) | Target/kpart hashes copied into the live rootfs installer payload |

The live image is generic-only: private WiFi/SSH files are stripped before
building and the installer creates the target account from user input. Do not
commit generated images/payloads; archive old image metadata before replacing
the manifest/image.

## 3. Firmware files

The kernel/rootfs need the following files under
`arch-navi/firmware/lib/firmware/` (gitignored; synced to
`/usr/lib/firmware` and the initrd). The exact validated snapshot was
extracted read-only from the device's ChromeOS ROOT-A / Linux firmware
packages; the hashes below are for reference and reproducibility.

### Public upstream firmware (retrievable)

`arch-navi/tools/fetch-firmware.sh` downloads these from the public
[`linux-firmware`](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git)
and [`wireless-regdb`](https://git.kernel.org/pub/scm/linux/kernel/git/sforshee/wireless-regdb.git)
repositories:

| Path under `arch-navi/firmware/lib/firmware/` | Upstream repository | Validated snapshot SHA-256 |
|---|---|---|
| `arm/mali/arch13.8/mali_csffw.bin` | linux-firmware | `0aa6e8c796b85215e18d1fae12a891c65523847f5531fa877c59363b1be29e6a` |
| `mediatek/mt7925/BT_RAM_CODE_MT7925_1_1_hdr.bin` | linux-firmware | `d6423564bc4ffbaa5c5252844942f77a6163f3b1ff22cb51d9adf829916f7b53` |
| `mediatek/mt7925/WIFI_MT7925_PATCH_MCU_1_1_hdr.bin` | linux-firmware | `089dd0252a7eb95feed55950ad0fd9e6f751a07b4cf22273de722b73fa50d49e` |
| `mediatek/mt7925/WIFI_RAM_CODE_MT7925_1_1.bin` | linux-firmware | `7e4ed27d1e9fe21cdefda35a22da32137b2473fada350617fb603489af19346a` |
| `mediatek/mt8196/vcp.img` | linux-firmware | `065a90bfeb64cf4ab71f48f91bfd5f59a5b9fb0a4e9ea536400222285344af6f` |
| `regulatory.db` | wireless-regdb | `d67150c8925a98a4783c2c9a3e652b5a21fcdf8119875e1d2860c7c180fa98f8` |
| `regulatory.db.p7s` | wireless-regdb | `704ba48e3b12a28d3ed9411e526f127870201ba5007ee0c17ae92dafe2444fa5` |
| `rtl_nic/rtl8153a-2.fw` | linux-firmware | `7d4f422ec0e8141576c1b486fe6b7c6ce8ec9ea1f650815fd4058878c038366d` |
| `rtl_nic/rtl8153a-3.fw` | linux-firmware | `c7099a1b0fc80e02ff7276aacbb08b5771e2f5c763fb76a7a8df3a89d58d8208` |
| `rtl_nic/rtl8153a-4.fw` | linux-firmware | `9cdafb4b6caa944c35b6ccb0ab7563ff377a36f38720b5b1eb35d90ecd756cd5` |
| `rtl_nic/rtl8153b-2.fw` | linux-firmware | `137c9c752e8648ecfcf3b74ffc7d675c098145c222e2969721e6257af31716bc` |
| `rtl_nic/rtl8153c-1.fw` | linux-firmware | `bbe5f74bd2625b71c9a70e0588472ef670b5eeb65f83b1202cd25b3381720a3f` |

> **Version note:** upstream firmware repositories change; the fetched
> versions may not match the validated snapshot hashes above. Exact
> device-tested copies can be extracted read-only from the ChromeOS ROOT-A
> recovery image matching the Navi board.

### TI TAS2563 audio firmware (not redistributed)

These two files are extracted read-only from the device/ChromeOS ROOT-A
firmware (or supplied by the vendor/your local ChromeOS image). They are not
included in this repository:

| Path under `arch-navi/firmware/lib/firmware/` | Where to get it | Validated snapshot SHA-256 |
|---|---|---|
| `tas2563RCA4.bin` | ChromeOS recovery image / ROOT-A `/lib/firmware` or `/opt/google` (read-only extraction), or your own licensed copy | `61eeb419abe57ccead0a8891582294e3f18be6ee3d52abf4d12dea847f48d6b3` |
| `tas2563_coef.bin` | same as above | `286c68866e0d9b896f00208486bbc0a3ff3489d0787b458ee90f1e7ba9880060` |

```bash
# Example: copy from a read-only mounted ChromeOS ROOT-A / extracted firmware tree
./arch-navi/tools/fetch-firmware.sh --chromeos-root /path/to/chromeos-root
# or if you already extracted the two TAS files into a directory:
./arch-navi/tools/fetch-firmware.sh --tas-dir /path/to/tas2563-files
```

## 4. Personal overlay files (never redistributed)

`arch-navi/overlay/private/` is gitignored. For a generic/redistributable image
use `NAVI_GENERIC=1` (build script `--generic`): it omits these files, removes
WiFi/SSH secrets, and locks root/linux accounts.

Examples are tracked for reference:

- `arch-navi/overlay/private.example/etc/NetworkManager/system-connections/wifi.nmconnection.example`
  → copy to `arch-navi/overlay/private/etc/NetworkManager/system-connections/wifi.nmconnection`
- `arch-navi/overlay/private.example/home/linux/.ssh/authorized_keys.example`
  → copy to `arch-navi/overlay/private/home/linux/.ssh/authorized_keys`

## 5. Other local-only state

- `work/` is local-only ignored development logs/archives; not needed to
  build. After the 2026-12-31 cleanup, old `work/archive/navi-arch-*` dirs are
  metadata-only (`SHA256SUMS`/manifest + `PRUNED.txt`), and the validated
  Debian fallback `work/navi-debian-wip95.img` is retained while Debian
  intermediate bases/snapshots and old build/FIT/initrd trees were pruned.
  `work/live/` holds generated live-installer payloads; `work/ufs-backup/`
  holds host-side pre-migration internal GPT/kernel backups; `work/archive/`
  holds docs snapshots including `docs-pre-live-installer-20270102/`.
- `arch-navi/arch-rootfs/rootfs/`, `arch-navi/arch-rootfs/cache/`,
  `arch-navi/boot/Image-*`, generated `*.kpart`, `*.dtb`, `*.img`, and
  rootfs tree/cache and built images are ignored/generated.
- `arch-navi/overlay/private/` WiFi/SSH credentials are only for a personal
  image and must never be pushed.
