# Navi live-session overlay

Scope: files applied only when building the live/installer squashfs; never
included in the installed internal target rootfs.

- `files/etc/sddm.conf.d/20-live.conf` — autologin as `linux` on Plasma,
  `EnableEmptyPassword=true` (live user has an empty password).
- `files/etc/sudoers.d/90-navi-dev` — live-only passwordless sudo for `linux`
  so the installer GUI can start the root backend; removed/not present in the
  installed target (normal `%wheel` sudo rule is created by the installer).
- `files/etc/fstab` — no persistent mounts on the live overlay root.
- `files/etc/hostname`, `hosts` — `navi-live` identity.
- `files/usr/share/applications/navi-installer.desktop` — app-menu entry.
  `build-live-image.sh` also installs a copy as
  `/home/linux/Desktop/Install Navi Linux.desktop` (no autostart entry).

`build-live-image.sh` temporarily applies this overlay, builds the live
squashfs, then restores the canonical `arch-navi/overlay/` rootfs tree state.
