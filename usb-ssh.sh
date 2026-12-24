#!/bin/bash
# The system usbmuxd hides a phone without lockdownd (our SSH ramdisk). Run it without that check.
#   ./usb-ssh.sh        switch (asks for the sudo password)        ./usb-ssh.sh undo   back to normal
set -euo pipefail
if [ "${1:-}" = undo ]; then sudo pkill -x usbmuxd || true; sleep 1; sudo systemctl start usbmuxd; echo "normal usbmuxd is back"; exit; fi
pgrep -af '^(/usr/bin/)?usbmuxd .*--no-preflight' >/dev/null && { echo "already switched"; exit; }
sudo systemctl stop usbmuxd; sleep 1; sudo pkill -x usbmuxd || true; sudo /usr/bin/usbmuxd --no-preflight --user usbmux; sleep 2
pgrep -af 'usbmuxd .*--no-preflight' >/dev/null && echo "usbmuxd switched" || { echo "usbmuxd did not start"; exit 1; }
