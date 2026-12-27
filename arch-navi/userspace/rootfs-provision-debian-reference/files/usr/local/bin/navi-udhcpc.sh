#!/bin/sh
BB=/usr/bin/busybox
IFACE="${interface:-$2}"
case "$1" in
deconfig)
    [ -n "$IFACE" ] && $BB ifconfig "$IFACE" 0.0.0.0 2>/dev/null
    ;;
bound|renew)
    [ -n "$IFACE" ] || exit 0
    $BB ifconfig "$IFACE" "$ip" netmask "${subnet:-255.255.255.0}" up
    if [ -n "$router" ]; then
        $BB route del default 2>/dev/null || true
        $BB route add default gw "$router" dev "$IFACE" 2>/dev/null || true
    fi
    if [ -n "$dns" ]; then
        : > /etc/resolv.conf
        for d in $dns; do echo "nameserver $d" >> /etc/resolv.conf; done
    fi
    ;;
esac
