# Navi canonical userland overlay (Arch phase)

This directory is the single source of truth for Navi-specific rootfs files
installed systems share. Live-session-only configuration lives separately in
`../overlay-live/` and is never installed into the target rootfs:

- `files/` — shared root-owned overlay installed into `/`
- `private/` — per-unit secrets (gitignored, NOT for distribution):
  - `etc/NetworkManager/system-connections/*.nmconnection` (WiFi PSK)
  - `home/linux/.ssh/authorized_keys`
- `private.example/` — tracked placeholder examples for `private/` files.
  See `../../docs/ASSETS.md` for details.

`arch-navi/arch-rootfs/apply-arch-overlay.sh` installs this overlay, syncs the
local-only/gitignored `arch-navi/firmware/lib/firmware/` into
`/usr/lib/firmware`, builds the battery charge-limit KCM plugin from
`arch-navi/kde-kcm/navi-battery-kcm/` into
`/usr/lib/qt6/plugins/plasma/kcms/systemsettings/`, configures services
(including **SDDM** as the display manager with Plasma Breeze theme), and can
omit `private/` with `NAVI_GENERIC=1`. Firmware blobs and private
profiles/keys are never tracked. Battery KCM status is unprivileged via the
`90-navi-cros-ec.rules` udev rule (group `power`); changes use `pkexec`
polkit authentication, not passwordless sudo.

## Login manager and fingerprint

- SDDM 0.21 starts the Plasma Wayland session from
  `/usr/share/wayland-sessions/plasma.desktop`.
- `/etc/pam.d/sddm` supports password login (first line, so KWallet unlocks
  automatically) and fingerprint login via `pam_fprintd.so` when the empty
  password field is submitted. Password fallback remains.
- `fprintd` + local `libfprint-crfpmoc` provide ELAN/Nuvoton FPMCU support;
  KDE System Settings enrollment and KScreenLocker fingerprint unlock also
  work. See `../../docs/FINGERPRINT.md`.
- Plasma Login Manager (`plasmalogin`) remains installed but is disabled in
  favour of SDDM.

Debian-only items intentionally not ported to the KDE image:

- `greetd`/`tuigreet`, `navi-sway-session`, `/etc/navi/sway.conf`:
  replaced by KDE Plasma + SDDM.
- `navi-net.sh`/`navi-udhcpc.sh`: replaced by NetworkManager; systemd-networkd
  is disabled.
- `navi-input-actions` (brightness/keyboard-backlight hotkey daemon):
  Plasma/KWin handles brightness/media keys natively; the compiled helper is
  local-only/gitignored (not in repo or history).
