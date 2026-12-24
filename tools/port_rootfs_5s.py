#!/usr/bin/env python3
"""iPhone 5s (N51AP/N53AP, A7) hardware step for a staged Skeuse iOS 6.1.4 tree.

port_rootfs_5s.py --stage DIR --ios10 DIR --owners owners.json
--ios10 is the 5s's own iOS 10.2.1 system. Conservative first-boot setup: software rendering, no A9-only daemons."""
import argparse, json, os, plistlib, shutil, stat
ap = argparse.ArgumentParser(); [ap.add_argument(x, required=True) for x in ("--stage", "--ios10", "--owners")]; a = ap.parse_args()
own = json.load(open(a.owners)); S = lambda r: os.path.join(a.stage, r); T = lambda r: os.path.join(a.ios10, r); warn = []
SB, MT, TUN = "System/Library/CoreServices/SpringBoard.app", "System/Library/Frameworks/MediaToolbox.framework", "Library/Audio/Tunings"
LD, OFF = "System/Library/LaunchDaemons", "System/Library/LaunchDaemons.a5s-off"
def put(rel, data, mode=0o644):
    os.makedirs(os.path.dirname(S(rel)), exist_ok=True)
    if os.path.lexists(S(rel)): os.remove(S(rel))
    open(S(rel), "wb").write(data); os.chmod(S(rel), mode); own[rel] = [0, 0, mode, stat.S_IFREG]
def link(rel, to):
    if os.path.lexists(S(rel)): os.remove(S(rel))
    os.symlink(to, S(rel)); own[rel] = [0, 0, 0o755, stat.S_IFLNK]
caps = open(S(f"{SB}/N69AP.plist"), "rb").read(); plistlib.loads(caps)
for n in ("N51AP", "N51DEV", "N53AP", "N53DEV", "iPhone6,1", "iPhone6,2"): put(f"{SB}/{n}.plist", caps)
for n in ("N51", "N53"):
    for d in (MT, TUN): link(f"{d}/{n}", "N69")
print("capabilities, MediaToolbox, audio tunings: N51/N53 <- N69")
fw = "usr/share/firmware/multitouch"; got = []
for n in sorted(os.listdir(T(fw))) if os.path.isdir(T(fw)) else []:
    if n.upper().startswith(("N51", "N53")):
        d = open(T(f"{fw}/{n}"), "rb").read()
        try:
            p = plistlib.loads(d)
            ctl = [v for v in p.values() if isinstance(v, dict)]
            for v in ctl: v["DisablePowerForUILock"] = True
            ctl or warn.append(f"{n}: no touch controller entries"); d = plistlib.dumps(p)
        except Exception: warn.append(f"{n}: not a plist, copied as is")
        put(f"{fw}/{n}", d); got.append(n)
print("multitouch:", got); got or warn.append("no N51/N53 multitouch file in the 5s system")
w = "usr/share/firmware/wifi"; n = 0
for r, ds, fs in os.walk(T(w)):
    for f in fs:
        rel = os.path.relpath(os.path.join(r, f), a.ios10); p = os.path.join(r, f)
        if os.path.islink(p): os.makedirs(os.path.dirname(S(rel)), exist_ok=True); link(rel, os.readlink(p))
        elif not os.path.lexists(S(rel)): put(rel, open(p, "rb").read()); n += 1
print("wifi firmware files added:", n, sorted(os.listdir(T(w))) if os.path.isdir(T(w)) else "NONE")
DSC = "System/Library/Caches/com.apple.dyld/dyld_shared_cache_armv7s"
with open(S(DSC), "r+b") as f:
    for off, what in ((0x165CC5E, "CoreLocation"), (0x17770E1, "CoreMotion")):
        f.seek(off); cur = f.read(4)
        if cur == b"N69\0": f.seek(off); f.write(b"N51\0"); print("board id patched:", what)
        else: warn.append(f"{what}: unexpected bytes {cur!r}, skipped")
warn.append("locationd / VirtualAudio keep the N69 id (they need re-signing); affects location and audio routing only")
p = f"{LD}/com.apple.backboardd.plist"; d = plistlib.load(open(S(p), "rb")); d["EnvironmentVariables"].update(CA_NO_ACCEL="1", CA_ENABLE_OGL="0"); put(p, plistlib.dumps(d)); print("backboardd: software rendering")
os.makedirs(S(OFF), exist_ok=True); own[OFF] = [0, 0, 0o755, stat.S_IFDIR]
for x in ("com.skeuse.seploader", "com.skeuse.aoploader", "com.skeuse.mtlcd"):
    if os.path.exists(S(f"{LD}/{x}.plist")): os.rename(S(f"{LD}/{x}.plist"), S(f"{OFF}/{x}.plist")); own[f"{OFF}/{x}.plist"] = own.pop(f"{LD}/{x}.plist"); print("disabled:", x)
json.dump(own, open(a.owners, "w")); print("\n".join("WARNING: " + x for x in warn))
