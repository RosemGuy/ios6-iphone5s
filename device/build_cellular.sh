#!/bin/bash
# device/build_cellular.sh ROOT OUT: the iOS 6 side of cellular for the 5s: Skeuse's three CoreTelephony tweaks and mobile data tool, plus copies of
# the iOS 6 programs under ROOT that talk to CommCenter, signed again with the entitlement iOS 10's CommCenter asks for. ROOT is not changed.
set -e; cd "$(dirname "$0")/.."; R=$(realpath "$1"); mkdir -p "$2"; O=$(realpath "$2"); C=third_party/Skeuse/tools/ondevice/commcenter; S=third_party/Skeuse/tools/ondevice/tbd; B=~/theos/toolchain/linux/iphone/bin; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
cc(){ "$B/clang" -target armv7s-apple-ios6.0 -marm -O2 -ffreestanding -fblocks -w -c "$1" -o "$D/o.o"; }
for f in SkeuseCTShared.m SkeuseCTSignal.c SkeuseCTSMS.c; do n=${f%.*}; cc $C/$f; "$B/ld" -arch armv7s -ios_version_min 6.0 -dylib -install_name /Library/MobileSubstrate/DynamicLibraries/$n.dylib -o "$O/$n.dylib" "$D/o.o" $C/{Foundation,CoreTelephony,libobjc}.tbd $S/{CoreFoundation,libSystem}.tbd 2>/dev/null; "$B/ldid" -S "$O/$n.dylib"; cp $C/$n.plist "$O/"; done
cc $C/skeuse_data.c; "$B/ld" -arch armv7s -ios_version_min 6.0 -bind_at_load -e _main -o "$O/skeuse_data" "$D/o.o" $C/SystemConfiguration.tbd $S/{CoreFoundation,libSystem}.tbd 2>/dev/null; "$B/ldid" -S "$O/skeuse_data"
SDK=$(ls -d ~/theos/sdks/iPhoneOS*.sdk | head -1); "$B/clang" -target armv7s-apple-ios6.0 -isysroot "$SDK" -O2 -w -fno-stack-protector -c $C/../skeuse_ccwait.c -o "$D/o.o"; "$B/ld" -arch armv7s -ios_version_min 6.0 -syslibroot "$SDK" -o "$O/skeuse_ccwait" "$D/o.o" -lSystem 2>/dev/null; "$B/ldid" -S "$O/skeuse_ccwait"
# CommCenter's own launcher. The one other daemons use answers "no such service" after 2 s once asked often; CommCenter asks for iOS 10's nehelper twice
# on every question about mobile data and holds its lock meanwhile, so SpringBoard, Mail and Phone froze for 4 s each time. This name is answered at once.
python3 -I - $C/../skeuse_xpc6launch.c "$D/l.c" <<'P'
import sys; s=open(sys.argv[1]).read(); k="else if (miss > 8 && pthread_create"; assert s.count(k)==1
open(sys.argv[2],"w").write(s.replace(k,'else if (miss > 8 && !(is_commcenter && !strcmp(name, "com.apple.nehelper")) && pthread_create'))
P
"$B/clang" -target armv7s-apple-ios6.0 -isysroot "$SDK" -O1 -marm -w -fno-builtin -fno-stack-protector -D_FORTIFY_SOURCE=0 -c "$D/l.c" -o "$D/o.o"; "$B/ld" -arch armv7s -ios_version_min 6.0 -bind_at_load -syslibroot "$SDK" -e _main -o "$O/skeuse_cc_launch" "$D/o.o" -lSystem 2>/dev/null; "$B/ldid" -S "$O/skeuse_cc_launch"
rm -rf "$O/clients"; python3 -I -c "import runpy;[print(k) for k in runpy.run_path('$C/authorize_clients.py')['CLIENTS']]" | while read -r f; do mkdir -p "$O/clients/$(dirname "$f")"; cp "$R/$f" "$O/clients/$f"; done
LDID="$B/ldid" python3 -I $C/authorize_clients.py "$O/clients"; ls -la "$O"
