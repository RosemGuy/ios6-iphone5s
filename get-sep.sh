#!/bin/bash
# ./get-sep.sh ECID: makes boot/sep-firmware.img4 for Touch ID experiments. SENDS THE ECID (the chip's unique number) TO APPLE's signing server:
# the secure coprocessor only starts firmware signed for this very chip. iOS 10.3.3 (14G60) OTA is the version Apple still signs for the 5s.
set -euo pipefail; cd "$(dirname "$0")"; K=${KIT:-$HOME/Legacy-iOS-Kit}; B=$K/bin/linux/x86_64; F=$K/saved/iPhone6,1; [ $# = 1 ] || { sed -n 2,3p "$0"; exit 1; }
[ -s "$F/14G60.plist" ] && [ -s "$F/sep-firmware.n51.RELEASE-14G60.im4p" ] || { echo "Legacy iOS Kit has not downloaded the 10.3.3 files for iPhone6,1 yet"; exit 1; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
"$B/tsschecker" -d iPhone6,1 -B n51ap -e "$1" -m "$F/14G60.plist" -o -b -s -E --save-path "$D" > "$D/log" || { tail -5 "$D/log"; exit 1; }
"$B/img4tool" -e -s "$D"/*.shsh* -m "$D/im4m" >/dev/null
"$B/img4tool" -c boot/sep-firmware.img4 -m "$D/im4m" -p "$F/sep-firmware.n51.RELEASE-14G60.im4p" >/dev/null; chmod 600 boot/sep-firmware.img4; ls -la boot/sep-firmware.img4
