#!/bin/bash
# device/build.sh OUT: libA5sTouch.dylib, Skeuse's touch power fix alone. Their copy sits in the GPU library, which backboardd
# does not load with software rendering; without the fix touch dies after the screen has been locked.
set -euo pipefail; cd "$(dirname "$0")/.."; T=third_party/Skeuse/tools; B=${THEOS:-$HOME/theos}/toolchain/linux/iphone/bin; SDK=$(ls -d "$B"/../../../../sdks/iPhoneOS*.sdk | head -1); D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
"$B/clang" -target armv7s-apple-ios6.0 -isysroot "$SDK" -O1 -fno-stack-protector -w -c $T/skeuse_mtpower.c -o "$D/t.o"
"$B/ld" -arch armv7s -dylib -ios_version_min 6.0 -install_name /usr/lib/libA5sTouch.dylib -undefined dynamic_lookup -o "$1" "$D/t.o" $T/ondevice/tbd/{CoreFoundation,IOKit,libSystem}.tbd 2>/dev/null
"$B/ldid" -S "$1"
