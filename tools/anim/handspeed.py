"""Anim Lab offline hand-speed gate (review E22), the offline twin of tools/anim/handspeed.luau: reads review.py's
trace.json ("lhand" = the visible left hand on screen, 0..1 from the top left) for a reload sampled over <dur> seconds
and reports the worst screen move in any 0.05 s (x by width, y by height) against LIMIT, plus the u where it happens.
Moves between two points both off screen (outside -0.1..1.1) don't count. The blend after the action ends is NOT in an
offline trace (the in-game gate covers it); a trace whose last frame isn't at the hold is flagged instead.
python tools/anim/handspeed.py <trace.json> <dur s> [<label>]"""
import sys, json, math

LIMIT, WINDOW = 0.15, 0.05
path, dur = sys.argv[1], float(sys.argv[2])
label = sys.argv[3] if len(sys.argv) > 3 else path
t = json.load(open(path))
n = len(t) - 1
pts = [f.get("lhand") for f in t]


def off(p):
    return p[0] < -0.1 or p[0] > 1.1 or p[1] < -0.1 or p[1] > 1.1


worst, at, step = 0.0, 0.0, max(1, round(WINDOW / (dur / n)))
for i in range(n + 1):
    a = pts[i]
    if not a:
        continue
    for j in range(i + 1, min(n, i + step) + 1):
        b = pts[j]
        if b and not (off(a) and off(b)):
            d = math.hypot(b[0] - a[0], b[1] - a[1])
            if d > worst:
                worst, at = d, i / n
end = pts[-1] and pts[0] and math.hypot(pts[-1][0] - pts[0][0], pts[-1][1] - pts[0][1])
print("%-12s %s worst %.3f/0.05s at u %.3f | end vs start %.3f%s" % (label, "FAIL" if worst > LIMIT else "ok  ", worst, at,
      end or 0, "  (NOT back at the hold)" if end and end > 0.02 else ""))
