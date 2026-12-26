#!/bin/bash
# The system usbmuxd hides a phone without lockdownd (our SSH ramdisk). Run it without that check.
#   ./usb-ssh.sh        switch (asks for the sudo password)        ./usb-ssh.sh undo   back to normal
set -euo pipefail
if [ "${1:-}" = undo ]; then sudo pkill -x usbmuxd || true; sleep 1; sudo systemctl start usbmuxd; echo "normal usbmuxd is back"; exit; fi
U=$(command -v usbmuxd || true)
if [ -z "$U" ]; then
  for c in /usr/sbin/usbmuxd /usr/bin/usbmuxd; do
    if [ -x "$c" ]; then U=$c; break; fi
  done
fi
[ -n "$U" ] || { echo "usbmuxd not found (install the usbmuxd package)" >&2; exit 1; }
if pgrep -af 'usbmuxd .*--no-preflight' >/dev/null; then echo "already switched"; exit 0; fi
sudo systemctl stop usbmuxd; sleep 1; sudo pkill -x usbmuxd || true; sleep 1
sudo "$U" --no-preflight --user usbmux; sleep 2
pgrep -af 'usbmuxd .*--no-preflight' >/dev/null && echo "usbmuxd switched" || { echo "usbmuxd did not start"; exit 1; }
