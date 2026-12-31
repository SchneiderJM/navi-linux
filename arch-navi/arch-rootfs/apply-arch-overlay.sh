#!/bin/bash
# Apply the canonical arch-navi/overlay, firmware, and service enablement to
# the Arch rootfs tree. Ownership is preserved for target uid/gid via userns.
# Usage: apply-arch-overlay.sh [rootfs-dir]
# Env: NAVI_GENERIC=1  omit private secrets (WiFi profile, SSH key) and lock
#                      root/linux passwords (for distribution/testing).
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/../.." && pwd)"
R="${1:-$DIR/rootfs}"
OV="$ROOT/arch-navi/overlay"
FW="$ROOT/arch-navi/firmware/lib/firmware"
GENERIC="${NAVI_GENERIC:-0}"

[ -d "$R" ] || { echo "ERROR: rootfs not found: $R" >&2; exit 1; }
[ -d "$OV/files" ] || { echo "ERROR: overlay not found: $OV/files" >&2; exit 1; }
[ -d "$FW" ] || { echo "ERROR: firmware not found: $FW" >&2; exit 1; }

echo "=== Applying overlay files ==="
cp -a --remove-destination "$OV/files/." "$R/"

echo "=== Syncing firmware ==="
mkdir -p "$R/usr/lib/firmware"
cp -a --remove-destination "$FW/." "$R/usr/lib/firmware/"

echo "=== Building Navi battery charge-limit KCM plugin ==="
"$ROOT/arch-navi/tools/build-navi-battery-kcm.sh" "$R" \
  "$R/usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_navi_battery.so"

echo "=== Staging private files ==="
mkdir -p "$R/tmp/navi-private"
if [ "$GENERIC" = "1" ]; then
  echo "NAVI_GENERIC=1: skipping per-unit private files"
else
  cp -a --remove-destination "$OV/private/." "$R/tmp/navi-private/"
fi

echo "=== Applying permissions, users, services in chroot ==="
NAVI_ROOTFS="$R" NAVI_GENERIC="$GENERIC" "$DIR/run-chroot.sh" /bin/bash -c '
set -euo pipefail
GENERIC="${NAVI_GENERIC:-0}"
# Root-owned helper/config files
chown root:root \
  /etc/hostname /etc/hosts /etc/locale.conf /etc/locale.gen /etc/vconsole.conf \
  /etc/fstab /etc/resolv.conf /etc/nsswitch.conf \
  /etc/pam.d/sddm /etc/sddm.conf.d/10-navi.conf \
  /etc/sudoers.d/90-navi-dev /etc/navi/battery-charge-limit.conf \
  /etc/systemd/system/navi-audio-init.service \
  /etc/systemd/system/navi-battery-charge-limit.service \
  /etc/systemd/system/navi-grow-rootfs.service \
  /etc/systemd/logind.conf.d/90-navi-suspend.conf \
  /etc/systemd/journald.conf.d/90-navi-size.conf \
  /etc/systemd/system/systemd-journald.service.d/10-navi-no-watchdog.conf \
  /usr/local/lib/navi-battery/ec_charge.py \
  /usr/local/lib/navi-audio/navi_audio_alsa.py \
  /usr/local/bin/navi-audio-init /usr/local/bin/navi-audio-status \
  /usr/local/bin/navi-battery-status /usr/local/bin/navi-grow-rootfs \
  /usr/local/bin/navi-smoke \
  /etc/udev/rules.d/90-navi-cros-ec.rules \
  /usr/share/applications/kcm_navi_battery.desktop \
  /usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_navi_battery.so
chmod 0644 /etc/udev/rules.d/90-navi-cros-ec.rules \
  /etc/pam.d/sddm /etc/sddm.conf.d/10-navi.conf \
  /usr/share/applications/kcm_navi_battery.desktop
chmod 0755 /usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_navi_battery.so
chmod 0440 /etc/sudoers.d/90-navi-dev
chmod 0755 /usr/local/bin/navi-audio-init /usr/local/bin/navi-audio-status \
  /usr/local/bin/navi-battery-status /usr/local/bin/navi-grow-rootfs \
  /usr/local/bin/navi-smoke /usr/local/bin/navi-smoke
chmod 0755 /usr/local/lib/navi-battery/ec_charge.py /usr/local/lib/navi-audio/navi_audio_alsa.py
chmod 0644 /etc/navi/battery-charge-limit.conf /etc/systemd/logind.conf.d/90-navi-suspend.conf \
  /etc/systemd/journald.conf.d/90-navi-size.conf

# UCM files (Navi profile + conf.d symlinks)
if [ -d /usr/share/alsa/ucm2/MediaTek/mt8196-navi ]; then
  chown -R root:root /usr/share/alsa/ucm2/MediaTek/mt8196-navi \
    /usr/share/alsa/ucm2/conf.d/mt8196_nau8825 /usr/share/alsa/ucm2/conf.d/mt8196_tas2563_
fi

# Private per-unit secrets
if [ "$GENERIC" = "1" ]; then
  find /etc/NetworkManager/system-connections -maxdepth 1 -type f \
    -name '*.nmconnection' -delete 2>/dev/null || true
  rm -f /home/linux/.ssh/authorized_keys
  passwd -l root >/dev/null 2>&1 || true
  passwd -l linux >/dev/null 2>&1 || true
  echo "Generic mode: private secrets removed; root/linux passwords locked."
else
  if [ -d /tmp/navi-private/etc/NetworkManager/system-connections ]; then
    install -d -o root -g root -m 0755 /etc/NetworkManager/system-connections
    for f in /tmp/navi-private/etc/NetworkManager/system-connections/*.nmconnection; do
      [ -f "$f" ] || continue
      install -o root -g root -m 0600 "$f" \
        "/etc/NetworkManager/system-connections/$(basename "$f")"
    done
  fi
  if [ -f /tmp/navi-private/home/linux/.ssh/authorized_keys ]; then
    mkdir -p /home/linux/.ssh
    install -o linux -g linux -m 0600 \
      /tmp/navi-private/home/linux/.ssh/authorized_keys \
      /home/linux/.ssh/authorized_keys
  fi
  chown -R linux:linux /home/linux
  chmod 0700 /home/linux /home/linux/.ssh
fi
rm -rf /tmp/navi-private

# Services: GUI login manager is SDDM (Plasma Login Manager is kept installed but disabled);
# networking is NetworkManager only.
systemctl disable getty@tty1.service >/dev/null 2>&1 || true
systemctl disable plasmalogin.service >/dev/null 2>&1 || true
systemctl set-default graphical.target >/dev/null
systemctl enable sddm.service NetworkManager.service sshd.service \
  sshdgenkeys.service bluetooth.service \
  navi-audio-init.service navi-battery-charge-limit.service \
  navi-grow-rootfs.service >/dev/null
# Remove systemd-networkd (base image default) to avoid conflict with NM.
systemctl disable systemd-networkd.service systemd-networkd.socket \
  systemd-networkd-wait-online.service >/dev/null 2>&1 || true
rm -f /etc/systemd/system/multi-user.target.wants/systemd-networkd.service \
  /etc/systemd/system/sockets.target.wants/systemd-networkd.socket \
  /etc/systemd/system/sockets.target.wants/systemd-networkd-varlink.socket \
  /etc/systemd/system/sockets.target.wants/systemd-networkd-varlink-metrics.socket \
  /etc/systemd/system/sockets.target.wants/systemd-networkd-resolve-hook.socket \
  /etc/systemd/system/network-online.target.wants/systemd-networkd-wait-online.service
# display-manager alias should point at sddm
ln -sfn /usr/lib/systemd/system/sddm.service /etc/systemd/system/display-manager.service
# Keep machine-id empty and SSH host keys absent for first boot generation.
: > /etc/machine-id
rm -f /etc/ssh/ssh_host_*
# Clean transient state and caches created by chroot work.
rm -rf /tmp/* /var/tmp/* /run/* /var/log/journal/* \
  /root/.cache /home/linux/.cache /home/linux/.config 2>/dev/null || true
find /usr/local -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
' 2>&1 | tee /tmp/apply-arch-overlay.log
# Never leave /dev bind placeholder files in the rootfs tree.
find "$R/dev" -mindepth 1 -maxdepth 1 -delete 2>/dev/null || true
sync
echo "Overlay applied to $R"
