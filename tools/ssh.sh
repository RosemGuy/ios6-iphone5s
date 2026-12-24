# sourced: R CMD... runs CMD on the phone's SSH ramdisk. Picks the 5s when another iPhone is connected too.
K=${KIT:-$HOME/Legacy-iOS-Kit}; B=$K/bin/linux/x86_64
R() {
  if ! ss -ltn | grep -q ':2242 '; then
    local u; u=$(for d in /sys/bus/usb/devices/*; do [ "$(cat "$d/idVendor" 2>/dev/null)" = 05ac ] && [ "$(cat "$d/bcdDevice" 2>/dev/null)" = 0601 ] && cat "$d/serial"; done | head -1 || true)
    [ -n "$u" ] || return 1
    setsid iproxy -s 127.0.0.1 -u "$u" 2242:22 >/dev/null 2>&1 </dev/null & sleep 1
  fi
  SSHPASS=alpine "$B/sshpass" -e ssh -F /dev/null -p 2242 -o ConnectTimeout=5 -o ServerAliveInterval=15 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
    -o IdentitiesOnly=yes -o PreferredAuthentications=password -o HostKeyAlgorithms=+ssh-rsa root@127.0.0.1 "$@"
}
