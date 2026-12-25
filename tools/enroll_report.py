#!/usr/bin/env python3
"""enroll_report.py LOG: what each fingerprint enrollment in /var/tmp/biometrickitd10.log did.

One line per accepted picture: the SEP's raw progress (255 = done, 0 = given up) and the picture's quality.
Progress that only creeps up by 1-2 (plus a step of about 14 at pictures 3 and 8) means that the SEP joined no picture to
another one: it then gives up at picture 10. A joined pair shows as one big jump."""
import re, sys
t = re.sub(r'<CFString 0x[0-9a-f]+ \[0x[0-9a-f]+\]>\{contents = ("[^"]*")\}', r'\1', open(sys.argv[1], errors="replace").read())
val, cur, n, dirt, rej, attempt = "", {}, 0, 0, 0, 0
for l in t.split("\n"):
    if m := re.match(r"D Event: O:\d+, S:\d+, K:\d+, V:([-\d.e+]+)", l): val = m[1]
    elif m := re.search(r'"Add".*"com\.apple\.fingerprint(?:Main)?\.([\w.]+)"', l): cur[m[1].split(".")[-1]] = val
    elif m := re.match(r'D \d+ \("\??(\w+)(?:: (\d+))?"\)', l):
        k = m[1]
        dirt += k == "DirtOnSensorDetected"; rej += k == "ImageRejected"
        end = k in ("EnrollmentFailed", "EnrollmentCompleted", "EnrollmentCancelled", "EnrollmentTimeout")
        if k == "EnrollmentProgress" or end:
            if k == "EnrollmentProgress": n += 1
            q = " ".join(f"{a} {float(cur[a]):.4f}" for a in ("contrast", "brightness", "featureStrength") if a in cur)
            print(f"  {'== ' + k if end else f'picture {n}: {m[2]}'}  {q}  dirt {dirt} rejected {rej}")
            cur, dirt, rej = {}, 0, 0
            if end: n = 0
