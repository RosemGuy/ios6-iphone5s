#!/bin/bash
# device/build.sh OUT: libA5sInstall.dylib (next to OUT; own IPAs, see a5s_install.c) and libA5sTouch.dylib, Skeuse's touch power fix alone. Their copy sits in the GPU library, which backboardd
# does not load with software rendering; without the fix touch dies after the screen has been locked.
set -euo pipefail; cd "$(dirname "$0")/.."; T=third_party/Skeuse/tools; B=${THEOS:-$HOME/theos}/toolchain/linux/iphone/bin; SDK=$(ls -d "$B"/../../../../sdks/iPhoneOS*.sdk | head -1); D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
"$B/clang" -target armv7s-apple-ios6.0 -isysroot "$SDK" -O1 -fno-stack-protector -w -c $T/skeuse_mtpower.c -o "$D/t.o"
"$B/ld" -arch armv7s -dylib -ios_version_min 6.0 -install_name /usr/lib/libA5sTouch.dylib -undefined dynamic_lookup -o "$1" "$D/t.o" $T/ondevice/tbd/{CoreFoundation,IOKit,libSystem}.tbd 2>/dev/null
"$B/ldid" -S "$1"
openssl req -x509 -newkey rsa:2048 -nodes -keyout /dev/null -subj "/CN=Installed from your computer" -days 9000 -outform DER -out "$D/c.der" 2>/dev/null
{ echo "static const unsigned char a5s_cert[] = {"; od -An -v -tx1 "$D/c.der" | sed 's/ \([0-9a-f][0-9a-f]\)/0x\1,/g'; echo "};"; } > "$D/a5s_cert.h"
echo "--- !tapi-tbd
tbd-version: 4
targets: [ armv7s-ios ]
install-name: /usr/lib/libmis.dylib
exports:
  - targets: [ armv7s-ios ]
    symbols: [ _MISValidateSignatureAndCopyInfo, _kMISValidationInfoEntitlements, _kMISValidationInfoSignerCertificate, _kMISValidationInfoSigningID ]
..." > "$D/libmis.tbd"
"$B/clang" -target armv7s-apple-ios6.0 -isysroot "$SDK" -I"$D" -O1 -fno-stack-protector -w -c device/a5s_install.c -o "$D/i.o"; O="$(dirname "$1")/libA5sInstall.dylib"
"$B/ld" -arch armv7s -dylib -ios_version_min 6.0 -install_name /usr/lib/libA5sInstall.dylib -syslibroot "$SDK" -o "$O" "$D/i.o" "$D/libmis.tbd" -framework CoreFoundation -lSystem 2>/dev/null
"$B/ldid" -S "$O"
"$B/clang" -target armv7s-apple-ios6.0 -isysroot "$SDK" -O1 -fno-stack-protector -w -c device/a5s_lockbot.c -o "$D/l.o"; O="$(dirname "$1")/libA5sLockbot.dylib"
"$B/ld" -arch armv7s -dylib -ios_version_min 6.0 -install_name /usr/lib/libA5sLockbot.dylib -syslibroot "$SDK" -o "$O" "$D/l.o" -lSystem 2>/dev/null
"$B/ldid" -S "$O"
