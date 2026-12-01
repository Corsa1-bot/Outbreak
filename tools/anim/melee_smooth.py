"""Melee smoothness check (user 2026-12-01: swings "not smooth at all and kind of defying physics"): reads a dense
melee.py trace (one norender shot per 60 fps frame of each move, labels "<Move>|<frame>") and prints per move the
weapon tip's top screen speed, its worst one-frame velocity change (a jerk / pop), the blade's worst on-screen turn
per frame, and how many times the tip reverses direction on screen (a hitch / "defying physics").
  python tools/anim/melee_smooth.py <trace dir> [--mid]"""
import sys, os, json, math
from collections import defaultdict

tr = json.load(open(os.path.join(sys.argv[1], "trace.json")))
moves = defaultdict(list)
for t in tr:
    n, f = t["label"].split("|")
    moves[n].append((int(f), t))
ASPECT = 16 / 9
for n, rows in moves.items():
    rows.sort()
    pts, ang = [], []
    for f, t in rows:
        tip = t.get("Tip") or t["far"]
        g = t["grip"]
        if "--mid" in sys.argv:  # a long blade (katana): its middle, the tip is off the screen most of the time
            tip = [g[0] + 0.45 * (tip[0] - g[0]), g[1] + 0.45 * (tip[1] - g[1]), tip[2]]
        pts.append((tip[0] * ASPECT, tip[1], tip[2] > 0))
        ang.append(math.degrees(math.atan2(tip[1] - g[1], (tip[0] - g[0]) * ASPECT)))
    dt = 1 / 60
    vmax, jerk, jat, turn, tat, rev = 0, 0, 0, 0, 0, 0
    prev = None
    for i in range(2, len(pts)):
        a, b, c = pts[i - 2], pts[i - 1], pts[i]
        on = all(0 <= p[1] <= 1 and abs(p[0] - ASPECT / 2) <= ASPECT / 2 and p[2] for p in (a, b, c))
        v1 = ((b[0] - a[0]) / dt, (b[1] - a[1]) / dt)
        v2 = ((c[0] - b[0]) / dt, (c[1] - b[1]) / dt)
        sp = math.hypot(*v2)
        if on:
            vmax = max(vmax, sp)
            dv = math.hypot(v2[0] - v1[0], v2[1] - v1[1])
            if dv > jerk:
                jerk, jat = dv, i / (len(pts) - 1)
            d = abs((ang[i] - ang[i - 1] + 180) % 360 - 180)
            if d > turn:
                turn, tat = d, i / (len(pts) - 1)
            if sp > 0.6 and math.hypot(*v1) > 0.6 and (v1[0] * v2[0] + v1[1] * v2[1]) < 0:
                rev += 1
    print("%-15s frames %3d  top %.1f scr/s  worst jerk %.1f at u %.2f  worst turn %.0f deg/frame at u %.2f  reversals %d"
          % (n, len(pts), vmax, jerk, jat, turn, tat, rev))
