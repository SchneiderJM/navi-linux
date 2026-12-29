#!/bin/bash
# Provision a Navi Debian rootfs with the reproducible bring-up essentials.
#
# Runs as root on the target rootfs (normally over SSH on the running device).
# Payload files live next to this script under ./files/.
#
# Environment:
#   NAVI_USER=linux          login user
#   NAVI_PASSWORD=changeme   password to set for that user (empty = skip)
#   NAVI_HOSTNAME=changeme   hostname
#   NAVI_SKIP_APT=0          set 1 to fail/skip if kexec-tools is missing
#   NAVI_AUTHORIZED_KEYS=... optional public-key file (skipped if absent)
#   NAVI_INPUT_ACTIONS_BIN=... optional compiled helper (skipped if absent)
#   NAVI_FIRMWARE_DIR=...    local firmware tree (not redistributed in git)
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
FILES="$HERE/files"
NAVI_USER=${NAVI_USER:-linux}
NAVI_PASSWORD=${NAVI_PASSWORD-changeme}
NAVI_HOSTNAME=${NAVI_HOSTNAME:-changeme}
NAVI_SKIP_APT=${NAVI_SKIP_APT:-0}
NAVI_AUTHORIZED_KEYS=${NAVI_AUTHORIZED_KEYS:-$FILES/home/linux/.ssh/authorized_keys}
NAVI_INPUT_ACTIONS_BIN=${NAVI_INPUT_ACTIONS_BIN:-$FILES/usr/local/bin/navi-input-actions}
NAVI_FIRMWARE_DIR=${NAVI_FIRMWARE_DIR:-$FILES/lib/firmware}
FIXED_MACHINE_ID=0123456789abcdef0123456789abcdef

[ "$(id -u)" -eq 0 ] || { echo "provision-rootfs: must run as root" >&2; exit 1; }
[ -d "$FILES" ] || { echo "provision-rootfs: missing payload dir $FILES" >&2; exit 1; }

echo "== provisioning machine-id / hostname / user"
MID=/etc/machine-id
if [ ! -s "$MID" ] || [ "$(cat "$MID" 2>/dev/null || true)" = "uninitialized" ]; then
    printf '%s\n' "$FIXED_MACHINE_ID" > "$MID"
    chmod 644 "$MID"
fi
printf '%s\n' "$NAVI_HOSTNAME" > /etc/hostname
if grep -q '^127\.0\.1\.1[[:space:]]' /etc/hosts; then
    sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$NAVI_HOSTNAME/" /etc/hosts
else
    printf '127.0.1.1\t%s\n' "$NAVI_HOSTNAME" >> /etc/hosts
fi

if ! id "$NAVI_USER" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "$NAVI_USER"
fi
for g in sudo audio video render; do
    getent group "$g" >/dev/null 2>&1 && usermod -a -G "$g" "$NAVI_USER"
done
if [ -n "$NAVI_PASSWORD" ]; then
    printf '%s:%s\n' "$NAVI_USER" "$NAVI_PASSWORD" | chpasswd
fi

echo "== installing SSH authorization, sudoers, services and helper files"
if [ -f "$NAVI_AUTHORIZED_KEYS" ]; then
    install -d -m 0700 -o "$NAVI_USER" -g "$NAVI_USER" "/home/$NAVI_USER/.ssh"
    install -m 0600 -o "$NAVI_USER" -g "$NAVI_USER" \
        "$NAVI_AUTHORIZED_KEYS" "/home/$NAVI_USER/.ssh/authorized_keys"
    chown "$NAVI_USER:$NAVI_USER" "/home/$NAVI_USER/.ssh" "/home/$NAVI_USER/.ssh/authorized_keys"
    chmod 700 "/home/$NAVI_USER/.ssh"
    chmod 600 "/home/$NAVI_USER/.ssh/authorized_keys"
else
    echo "provision-rootfs: no authorized_keys at $NAVI_AUTHORIZED_KEYS (set NAVI_AUTHORIZED_KEYS); skipping SSH key install" >&2
fi

install -m 0440 -o root -g root "$FILES/etc/sudoers.d/90-navi-dev" /etc/sudoers.d/90-navi-dev
visudo -cf /etc/sudoers.d/90-navi-dev >/dev/null

install -d -m 0755 /usr/local/bin
HAVE_INPUT_ACTIONS=0
if [ -x "$NAVI_INPUT_ACTIONS_BIN" ]; then
    install -m 0755 "$NAVI_INPUT_ACTIONS_BIN" /usr/local/bin/navi-input-actions
    HAVE_INPUT_ACTIONS=1
else
    echo "provision-rootfs: no navi-input-actions binary at $NAVI_INPUT_ACTIONS_BIN (set NAVI_INPUT_ACTIONS_BIN); skipping helper" >&2
fi
install -m 0755 "$FILES/usr/local/bin/navi-net.sh" /usr/local/bin/navi-net.sh
install -m 0755 "$FILES/usr/local/bin/navi-udhcpc.sh" /usr/local/bin/navi-udhcpc.sh
install -m 0755 "$FILES/usr/local/bin/navi-grow-rootfs" /usr/local/bin/navi-grow-rootfs
install -m 0755 "$FILES/usr/local/bin/navi-sway-session" /usr/local/bin/navi-sway-session
install -d -m 0755 /usr/local/lib/navi-audio
install -m 0644 "$FILES/usr/local/lib/navi-audio/navi_audio_alsa.py" \
    /usr/local/lib/navi-audio/navi_audio_alsa.py
install -m 0755 "$FILES/usr/local/bin/navi-audio-init" /usr/local/bin/navi-audio-init
install -m 0755 "$FILES/usr/local/bin/navi-audio-status" /usr/local/bin/navi-audio-status
install -d -m 0755 /usr/local/lib/navi-battery
install -m 0755 "$FILES/usr/local/lib/navi-battery/ec_charge.py" \
    /usr/local/lib/navi-battery/ec_charge.py
install -m 0755 "$FILES/usr/local/bin/navi-battery-status" /usr/local/bin/navi-battery-status
install -d -m 0755 /etc/navi
install -m 0644 "$FILES/etc/navi/sway.conf" /etc/navi/sway.conf
install -m 0644 "$FILES/etc/navi/battery-charge-limit.conf" \
    /etc/navi/battery-charge-limit.conf
install -d -m 0755 /etc/greetd
install -m 0644 "$FILES/etc/greetd/config.toml" /etc/greetd/config.toml

# Navi UCM profile for WirePlumber/PipeWire (RT5682S + quad TAS2563 + DMIC).
install -d -m 0755 /usr/share/alsa/ucm2/MediaTek/mt8196-navi
install -m 0644 \
    "$FILES/usr/share/alsa/ucm2/MediaTek/mt8196-navi/mt8196_tas2563_5682.conf" \
    /usr/share/alsa/ucm2/MediaTek/mt8196-navi/mt8196_tas2563_5682.conf
install -m 0644 \
    "$FILES/usr/share/alsa/ucm2/MediaTek/mt8196-navi/HiFi.conf" \
    /usr/share/alsa/ucm2/MediaTek/mt8196-navi/HiFi.conf
for d in mt8196_tas2563_ mt8196-nau8825; do
    install -d -m 0755 "/usr/share/alsa/ucm2/conf.d/$d"
    for f in mt8196_tas2563_5682.conf mt8196_tas2563_.conf mt8196-nau8825.conf; do
        ln -sfn ../../MediaTek/mt8196-navi/mt8196_tas2563_5682.conf \
            "/usr/share/alsa/ucm2/conf.d/$d/$f"
    done
done

# Use PipeWire/WirePlumber; keep removed PulseAudio daemon masked as a
# global user-manager fallback. PipeWire sockets/services start per user.
install -d -m 0755 /etc/systemd/user/default.target.wants \
    /etc/systemd/user/sockets.target.wants
rm -f /etc/systemd/user/default.target.wants/pulseaudio.service \
    /etc/systemd/user/sockets.target.wants/pulseaudio.socket
ln -sfn /dev/null /etc/systemd/user/pulseaudio.service
ln -sfn /dev/null /etc/systemd/user/pulseaudio.socket
ln -sfn /usr/lib/systemd/user/pipewire.service \
    /etc/systemd/user/default.target.wants/pipewire.service
ln -sfn /usr/lib/systemd/user/wireplumber.service \
    /etc/systemd/user/default.target.wants/wireplumber.service
ln -sfn /usr/lib/systemd/user/pipewire-pulse.service \
    /etc/systemd/user/default.target.wants/pipewire-pulse.service
ln -sfn /usr/lib/systemd/user/pipewire.socket \
    /etc/systemd/user/sockets.target.wants/pipewire.socket
ln -sfn /usr/lib/systemd/user/pipewire-pulse.socket \
    /etc/systemd/user/sockets.target.wants/pipewire-pulse.socket
if [ -f /etc/pulse/client.conf ]; then
    sed -i 's/^;*autospawn *=.*/autospawn = no/' /etc/pulse/client.conf
    grep -q '^autospawn *= *no' /etc/pulse/client.conf || \
        printf 'autospawn = no\n' >> /etc/pulse/client.conf
fi

install -d -m 0755 /etc/systemd/logind.conf.d /etc/systemd/journald.conf.d \
    /etc/systemd/system/systemd-journald.service.d \
    /etc/systemd/system/multi-user.target.wants
install -m 0644 "$FILES/etc/systemd/logind.conf.d/90-navi-suspend.conf" \
    /etc/systemd/logind.conf.d/90-navi-suspend.conf
install -m 0644 "$FILES/etc/systemd/journald.conf.d/90-navi-size.conf" \
    /etc/systemd/journald.conf.d/90-navi-size.conf
install -m 0644 "$FILES/etc/systemd/system/systemd-journald.service.d/10-navi-no-watchdog.conf" \
    /etc/systemd/system/systemd-journald.service.d/10-navi-no-watchdog.conf
if [ "$HAVE_INPUT_ACTIONS" = 1 ]; then
    install -m 0644 "$FILES/etc/systemd/system/navi-input-actions.service" \
        /etc/systemd/system/navi-input-actions.service
fi
install -m 0644 "$FILES/etc/systemd/system/navi-net.service" \
    /etc/systemd/system/navi-net.service
install -m 0644 "$FILES/etc/systemd/system/navi-grow-rootfs.service" \
    /etc/systemd/system/navi-grow-rootfs.service
install -m 0644 "$FILES/etc/systemd/system/navi-audio-init.service" \
    /etc/systemd/system/navi-audio-init.service
install -m 0644 "$FILES/etc/systemd/system/navi-battery-charge-limit.service" \
    /etc/systemd/system/navi-battery-charge-limit.service
if [ "$HAVE_INPUT_ACTIONS" = 1 ]; then
    ln -sf ../navi-input-actions.service \
        /etc/systemd/system/multi-user.target.wants/navi-input-actions.service
fi
ln -sf ../navi-net.service \
    /etc/systemd/system/multi-user.target.wants/navi-net.service
ln -sf ../navi-grow-rootfs.service \
    /etc/systemd/system/multi-user.target.wants/navi-grow-rootfs.service
ln -sf ../navi-audio-init.service \
    /etc/systemd/system/multi-user.target.wants/navi-audio-init.service
ln -sf ../navi-battery-charge-limit.service \
    /etc/systemd/system/multi-user.target.wants/navi-battery-charge-limit.service
# Login manager (greetd/tuigreet) owns tty1; console getty moves off tty1.
rm -f /etc/systemd/system/getty.target.wants/getty@tty1.service
ln -sfn /usr/lib/systemd/system/greetd.service \
    /etc/systemd/system/multi-user.target.wants/greetd.service
ln -sfn /usr/lib/systemd/system/greetd.service \
    /etc/systemd/system/display-manager.service
ln -sf /usr/lib/systemd/system/ssh.service \
    /etc/systemd/system/multi-user.target.wants/ssh.service

echo "== installing Mali, MT7925, VCP and TAS2563 firmware and cleaning deprecated debug/OP-TEE files"
[ -d "$NAVI_FIRMWARE_DIR" ] || { echo "provision-rootfs: missing firmware dir $NAVI_FIRMWARE_DIR (not in git; set NAVI_FIRMWARE_DIR)" >&2; exit 1; }
install -d -m 0755 /lib/firmware/arm/mali/arch13.8
install -m 0644 "$NAVI_FIRMWARE_DIR/arm/mali/arch13.8/mali_csffw.bin" \
    /lib/firmware/arm/mali/arch13.8/mali_csffw.bin
install -d -m 0755 /lib/firmware/mediatek/mt7925
install -m 0644 \
    "$NAVI_FIRMWARE_DIR/mediatek/mt7925/BT_RAM_CODE_MT7925_1_1_hdr.bin" \
    "$NAVI_FIRMWARE_DIR/mediatek/mt7925/WIFI_MT7925_PATCH_MCU_1_1_hdr.bin" \
    "$NAVI_FIRMWARE_DIR/mediatek/mt7925/WIFI_RAM_CODE_MT7925_1_1.bin" \
    /lib/firmware/mediatek/mt7925/
install -d -m 0755 /lib/firmware/mediatek/mt8196
install -m 0644 "$NAVI_FIRMWARE_DIR/mediatek/mt8196/vcp.img" \
    /lib/firmware/mediatek/mt8196/vcp.img
install -m 0644 \
    "$NAVI_FIRMWARE_DIR/tas2563RCA4.bin" \
    "$NAVI_FIRMWARE_DIR/tas2563_coef.bin" \
    /lib/firmware/
rm -f /lib/firmware/optee/tee.bin
rmdir /lib/firmware/optee 2>/dev/null || true

# Remove the old 512M swapfile; 16G RAM and compact rootfs need the space.
if [ -e /swap/file.0 ]; then
    /sbin/swapoff /swap/file.0 2>/dev/null || true
    rm -f /swap/file.0
    sed -i '/^\/swap\/file\.0[[:space:]]/d' /etc/fstab 2>/dev/null || true
    rmdir /swap 2>/dev/null || true
fi

# Converge away old debug-only rootfs artifacts from pre-wip76 images.
rm -f /usr/local/bin/navi-dp-test /usr/local/bin/navi-key-test \
    /usr/local/bin/navi-suspend-test.sh /usr/local/bin/navi-suspend-dump.sh \
    /usr/local/bin/navi-audit.sh /usr/local/bin/navi-i2c-scan \
    /usr/local/bin/navi-busybox
rm -f /etc/systemd/system/navi-dp-test.service \
    /etc/systemd/system/navi-key-test.service \
    /etc/systemd/system/navi-suspend-test.service \
    /etc/systemd/system/navi-multiuser-marker.service \
    /etc/systemd/system/navi-userspace-marker.service \
    /etc/systemd/system/navi-watchdog-pet.service
rm -f /etc/systemd/system/multi-user.target.wants/navi-dp-test.service \
    /etc/systemd/system/multi-user.target.wants/navi-key-test.service \
    /etc/systemd/system/multi-user.target.wants/navi-suspend-test.service \
    /etc/systemd/system/multi-user.target.wants/navi-multiuser-marker.service \
    /etc/systemd/system/sysinit.target.wants/navi-userspace-marker.service \
    /etc/systemd/system/sysinit.target.wants/navi-watchdog-pet.service
rm -f /navi-*.log /navi-journal-prev.raw /navi-suspend-test-* /navi-prod-* /navi-soak-*

echo "== checking SSH host keys and kexec-tools"
if [ ! -e /etc/ssh/ssh_host_ed25519_key ]; then
    ssh-keygen -A >/dev/null
fi
if ! command -v kexec >/dev/null 2>&1; then
    if [ "$NAVI_SKIP_APT" = 1 ]; then
        echo "provision-rootfs: kexec-tools missing and NAVI_SKIP_APT=1" >&2
        exit 1
    fi
    echo "== installing kexec-tools via apt"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --fix-missing kexec-tools
fi

echo "== checking GPU, Wayland/Sway and audio userspace packages"
GPU_PKGS="mesa-utils libgl1-mesa-dri libegl-mesa0 mesa-libgallium mesa-vulkan-drivers libglx-mesa0 libgbm1 mesa-va-drivers mesa-vdpau-drivers glmark2-es2-drm glmark2-drm kmscube vulkan-tools"
SWAY_PKGS="sway swaybg foot grim wayland-utils seatd"
LOGIN_PKGS="greetd tuigreet xwayland"
AUDIO_PKGS="pipewire-audio"
MEDIA_TEST_PKGS="v4l-utils gstreamer1.0-tools"
if [ "$NAVI_SKIP_APT" = 1 ]; then
    missing=0
    for p in $GPU_PKGS $SWAY_PKGS $LOGIN_PKGS $AUDIO_PKGS $MEDIA_TEST_PKGS; do
        if ! dpkg -s "$p" >/dev/null 2>&1; then
            echo "provision-rootfs: missing package $p (NAVI_SKIP_APT=1)" >&2
            missing=1
        fi
    done
    [ "$missing" -eq 0 ] || exit 1
else
    echo "== installing GPU userspace packages from trixie-backports"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends -t trixie-backports $GPU_PKGS
    echo "== installing Wayland/Sway compositor packages"
    apt-get install -y --no-install-recommends $SWAY_PKGS
    echo "== installing login manager packages (greetd/tuigreet + Xwayland)"
    apt-get install -y --no-install-recommends $LOGIN_PKGS
    echo "== installing PipeWire audio userspace packages"
    apt-get install -y --no-install-recommends $AUDIO_PKGS
    echo "== installing V4L2/GStreamer media test tools"
    apt-get install -y --no-install-recommends $MEDIA_TEST_PKGS
fi
if [ -d /run/systemd/system ]; then
    systemctl enable seatd >/dev/null 2>&1 || true
fi

if [ -d /run/systemd/system ]; then
    systemctl daemon-reload
fi

echo "== provisioning complete"
echo "   user=$NAVI_USER hostname=$NAVI_HOSTNAME kexec=$(command -v kexec)"
