"""print a melee.py trace.json compactly: python tools/anim/melee_trace.py <out dir>"""
import json, sys, os
for s in json.load(open(os.path.join(sys.argv[1], "trace.json"))):
    print(s["label"], "grip", s["grip"][:2], "far", s["far"][:2], s["farPart"], "cover", s["cover"], "xhair", s["crosshair"], "Lfist", (s.get("leftFist") or [None])[:2], "wraps", s.get("wraps"), s.get("wrapMax"), "tip", (s.get("Tip") or s.get("EdgeMid") or [None])[:2])
    for c in s["contacts"]:
        print("   ", c)
