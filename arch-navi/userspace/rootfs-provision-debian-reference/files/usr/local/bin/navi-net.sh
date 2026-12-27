#!/bin/sh
BB=/usr/bin/busybox
while :; do
    for n in /sys/class/net/*; do
        [ -e "$n" ] || continue
        iface=${n##*/}
        case "$iface" in
            enx*|eth*|usb*) ;;
            *) continue ;;
        esac
        [ -e "/sys/class/net/$iface/device" ] || continue
        if $BB ifconfig "$iface" 2>/dev/null | grep -q 'inet addr:'; then
            continue
        fi
        $BB ifconfig "$iface" up 2>/dev/null
        i=0
        while [ "$i" -lt 5 ]; do
            [ "$($BB cat "/sys/class/net/$iface/carrier" 2>/dev/null)" = "1" ] && break
            $BB sleep 1
            i=$((i + 1))
        done
        $BB udhcpc -i "$iface" -s /usr/local/bin/navi-udhcpc.sh -n -q -t 5 -T 2 >/dev/null 2>&1
    done
    $BB sleep 5
done
