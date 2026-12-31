# libfprint-crfpmoc (local package)

Local fork of libfprint 1.94.100 adding the `crfpmoc` match-on-chip driver for
ChromeOS fingerprint MCUs (`/dev/cros_fp`) on Navi. Stock Arch `libfprint`
does not include this driver. Source: `lugnut42/libfprint` commit
`e0cebe40636941b7684666d63e1068cec527f105` (downstream of libfprint MR !512).

- `PKGBUILD` — aarch64/x86_64 Arch package recipe (`provides
  libfprint=1.94.100`, conflicts stock `libfprint`); builds only
  `-D drivers=crfpmoc -D introspection=false -D doc=false -D installed-tests=false`.
  Uses `meson setup` directly (no `arch-meson` dependency).
- `build-in-rootfs.sh ROOTFS` — used by
  `arch-navi/arch-rootfs/bootstrap-arch-rootfs.sh`: installs temporary build
  dependencies in the bootstrapped rootfs chroot, runs `makepkg` as the
  unprivileged `linux` build user, replaces stock `libfprint` with the local
  package, removes temporary build packages, and verifies the
  `libfprint-2.so.2` binary contains `crfpmoc`.

For a clean build, `bootstrap-arch-rootfs.sh` excludes
`libfprint-crfpmoc` from the repository package install list and invokes the
builder after creating the `linux` user. The resulting rootfs contains
`fprintd` 1.94.5 + `libfprint-crfpmoc` 1.94.100 and the KDE/SDDM fingerprint
integration. See `docs/FINGERPRINT.md` at the repository root for usage,
enrollment, SDDM login, and limitations.
