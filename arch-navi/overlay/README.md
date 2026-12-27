# Navi canonical userland overlay (Arch phase)

This directory is the single source of truth for Navi-specific rootfs files:
- `files/` — shared root-owned overlay installed into `/`
- `private/` — per-unit secrets NOT for distribution:
  - `etc/NetworkManager/system-connections/wifi.nmconnection` (WiFi PSK)
  - `home/linux/.ssh/authorized_keys`

`arch-navi/arch-rootfs/apply-arch-overlay.sh` installs this overlay, syncs
`arch-navi/firmware/lib/firmware/` into `/usr/lib/firmware`, configures
services, and can omit `private/` with `NAVI_GENERIC=1`.

Debian-only items intentionally not ported to the KDE image:
- `greetd`/`tuigreet`, `navi-sway-session`, `/etc/navi/sway.conf`:
  replaced by KDE `plasmalogin` + Plasma Wayland.
- `navi-net.sh`/`navi-udhcpc.sh`: replaced by NetworkManager; systemd-networkd
  is disabled.
- `navi-input-actions` (brightness/keyboard-backlight hotkey daemon):
  Plasma/KWin handles brightness/media keys natively; binary kept reference
  only in `arch-navi/userspace/`.
