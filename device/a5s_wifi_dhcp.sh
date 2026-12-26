#!/bin/sh
# iOS 6 configd on this port can leave en0 associated without starting DHCP after a fresh boot.
# Keep asking IPConfiguration for DHCP while en0 has no usable IPv4 address. The first retries
# are fast so an automatic join gets an address promptly; later ones are spaced out.
PATH=/bin:/usr/bin:/sbin:/usr/sbin
echo "$(date) a5s_wifi_dhcp started"
n=0
while :; do
    ip=$(/usr/sbin/ipconfig getifaddr en0 2>/dev/null)
    case "$ip" in
        ''|169.254.*)
            /usr/sbin/ipconfig set en0 DHCP >/dev/null 2>&1
            [ "$n" -eq 0 ] && echo "$(date) en0 has no IPv4 address; requesting DHCP"
            n=$((n + 1))
            if [ "$n" -lt 5 ]; then sleep 5; else sleep 15; fi
            ;;
        *)
            [ "$n" -ne 0 ] && echo "$(date) en0 has IPv4: $ip"
            n=0
            sleep 30
            ;;
    esac
done
