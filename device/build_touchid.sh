#!/bin/bash
# device/build_touchid.sh IOS10_ROOT OUT: Touch ID for iOS 6 on the 5s, built on Linux (Skeuse's tools/touchid/build_touchid.sh needs macOS).
# Skeuse's sources are used as they are; the Apple parts (biometrickitd, AppleMesaLib) come from the iOS 10.2.1 root you extracted.
set -e; cd "$(dirname "$0")/.."; I=$(realpath "$1"); mkdir -p "$2"; O=$(realpath "$2"); T=third_party/Skeuse/tools/touchid; B=~/theos/toolchain/linux/iphone/bin; SDK=$(ls -d ~/theos/sdks/iPhoneOS*.sdk | head -1)
R="python3 -I third_party/Skeuse/tools/ondevice/macho64_relink.py"; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
b64(){ "$B/clang" -target arm64-apple-ios10.0 -O1 -w -c "$1" -o "$D/o.o"; local out=$2; shift 2; "$B/ld" -arch arm64 -ios_version_min 10.0 -e _main -o "$out" "$D/o.o" "$@"; }
# On this sensor a broken-off enrollment arrives only as status 67 (failed) or 68 (timed out), so the Settings page waited for ever: tell it.
python3 -I - $T/daemon/skeuse_touchidd.c "$D/touchidd.c" <<'P'
import sys; s=open(sys.argv[1]).read(); k='busy_enroll?"ENROLL_STATUS":"STATUS", m); broadcast(b); }'; assert s.count(k)==1
open(sys.argv[2],"w").write(s.replace(k,k[:-1]+'if(busy_enroll && (m==67||m==68)){ busy_enroll=0; broadcast("ENROLL_FAIL"); if(want_match) rearm_later(0.5); } }').replace("static id mgr;","static void rearm_later(double secs); static id mgr;",1))
P
b64 "$D/touchidd.c" "$O/skeuse_touchidd" $T/daemon/{libSystem,libobjc,CoreFoundation}.tbd; $R "$O/skeuse_touchidd" /usr/lib/libSkeuSELog10.dylib; "$B/ldid" -S$T/daemon/touchidd.ents "$O/skeuse_touchidd"
b64 $T/daemon/tidctl.c "$O/tidctl" $T/daemon/libSystem_ctl.tbd; $R "$O/tidctl"; "$B/ldid" -S "$O/tidctl"
cp "$I/usr/libexec/biometrickitd" "$O/skeuse_biometrickitd10"; "$B/ldid" -e "$O/skeuse_biometrickitd10" > "$D/bk.ents"; $R "$O/skeuse_biometrickitd10" /usr/lib/libSkeuSELog10.dylib; "$B/ldid" -S"$D/bk.ents" "$O/skeuse_biometrickitd10"
rm -rf "$O/AppleMesaLib.plugin"; cp -R "$I/System/Library/Extensions/AppleBiometricSensor.kext/PlugIns/AppleMesaLib.plugin" "$O/"
F=$I/System/Library/PrivateFrameworks/BiometricKitUI.framework/Bundles/TwoSteps.fpenroll
if [ -f "$F/drawing.svg" ]; then python3 -I $T/tools/svg2ridges.py "$F/drawing.svg" "$F/extended.svg" > "$D/r"; python3 -I $T/tools/ridges_for_bundle.py "$D/r" > "$O/touchid_ridges.txt"; else echo "no fingerprint drawing in this root ($F)"; fi
"$B/clang" -target arm64-apple-ios10.0 -isysroot "$SDK" -O1 -w -c device/a5s_keybag.c -o "$D/o.o"; "$B/ld" -arch arm64 -ios_version_min 10.0 -bind_at_load -syslibroot "$SDK" -e _main -o "$O/a5s_keybag" "$D/o.o" -lSystem -framework CoreFoundation -framework IOKit 2>/dev/null
python3 -I -c 'import sys;p=sys.argv[1];b=bytearray(open(p,"rb").read());i=b.index(b"/usr/lib/dyld\0");b[i:i+16]=b"/usr/lib/dyld64\0";open(p,"wb").write(b)' "$O/a5s_keybag"; "$B/ldid" -Sdevice/a5s_keybag.ent "$O/a5s_keybag"
# iOS 6 tweaks. Preferences is private and not in the SDK: the few names used are looked up at run time.
tweak(){ local n=$1 l=$2; shift 2; local o=(); for s in "$@"; do "$B/clang" -target armv7-apple-ios6.0 -isysroot "$SDK" -I$T/ios6/common -I$T/ios6/prefs -O1 -fno-objc-arc -fno-stack-protector -w -c $T/ios6/$s.m -o "$D/$(basename $s).o"; o+=("$D/$(basename $s).o"); done
  "$B/ld" -arch armv7 -dylib -ios_version_min 6.0 -undefined dynamic_lookup -install_name /Library/MobileSubstrate/DynamicLibraries/$n.dylib -syslibroot "$SDK" -o "$O/$n.dylib" "${o[@]}" $l -lobjc -lSystem -framework Foundation -framework CoreFoundation -framework UIKit -framework CoreGraphics -framework AudioToolbox -framework Security; "$B/ldid" -S "$O/$n.dylib"; }
tweak SkeuseTouchIDSB "" springboard/SkeuseTouchIDSB common/SKTouchIDClient common/SKPasscodeStore
tweak SkeuseTouchIDPasscode "" common/SKPasscodeStore prefs/SKPasscodeHook prefs/SKTouchIDListController prefs/SKEnrollController prefs/SKFingerprintView common/SKTouchIDClient
cp $T/ios6/springboard/SkeuseTouchIDSB.plist $T/ios6/prefs/SkeuseTouchIDPasscode.plist $T/daemon/com.skeuse.*.plist "$O/"; ls -la "$O"
