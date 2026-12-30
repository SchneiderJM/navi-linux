# Navi canonical userland overlay (Arch phase)

This directory is the single source of truth for Navi-specific rootfs files:
- `files/` — shared root-owned overlay installed into `/`
- `private/` — per-unit secrets NOT for distribution:
  - `etc/NetworkManager/system-connections/*.nmconnection` (WiFi PSK)
  - `home/linux/.ssh/authorized_keys`

`arch-navi/arch-rootfs/apply-arch-overlay.sh` installs this overlay, syncs
the local-only/gitignored `arch-navi/firmware/lib/firmware/` into
`/usr/lib/firmware`, builds the battery charge-limit KCM plugin from
`arch-navi/kde-kcm/navi-battery-kcm/` into
`/usr/lib/qt6/plugins/plasma/kcms/systemsettings/`, configures services, and
can omit `private/` with `NAVI_GENERIC=1`. Firmware blobs and private
profiles/keys are never tracked. Battery KCM status is unprivileged via the
`90-navi-cros-ec.rules` udev rule (group `power`); changes use `pkexec`
polkit authentication, not passwordless sudo.

Debian-only items intentionally not ported to the KDE image:
- `greetd`/`tuigreet`, `navi-sway-session`, `/etc/navi/sway.conf`:
  replaced by KDE `plasmalogin` + Plasma Wayland.
- `navi-net.sh`/`navi-udhcpc.sh`: replaced by NetworkManager; systemd-networkd
  is disabled.
- `navi-input-actions` (brightness/keyboard-backlight hotkey daemon):
  Plasma/KWin handles brightness/media keys natively; the compiled helper is
  local-only/gitignored (not in repo or history).
