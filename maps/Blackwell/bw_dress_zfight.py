# Which faces of the dressing share a plane and flicker? blender -b --factory-startup --python bw_dress_zfight.py [-- JobName]
# Flat faces facing the same way in the same plane (within .004) that overlap and differ in colour, from different pieces.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from collections import defaultdict
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
import bw_dress as D
want = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else None


ROOMS = [(r[1] + 1, r[2] - 1, r[5] if not isinstance(r[5], tuple) else min(r[5]), r[6], r[3] + 1, r[4] - 1) for r in D.PN.ROOMS]


def seen(M, p, n, bvh):                                                  # in the open: inside a room, nothing of ours right on it
    q = p + n * .02
    if not any(a < q.x < b and lo < q.y < lo + h - .02 and c < q.z < d for a, b, lo, h, c, d in ROOMS): return False
    h = bvh.ray_cast(q, n, .25); return h[0] is None


def clip(p, q):                                                          # area of two convex 2D polygons' overlap
    def sg(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    def area(r): return sum(r[i - 1][0] * r[i][1] - r[i][0] * r[i - 1][1] for i in range(len(r))) / 2
    if area(q) < 0: q = q[::-1]
    out = p
    for i in range(len(q)):
        a, b = q[i - 1], q[i]; new = []
        for k in range(len(out)):
            s, e = out[k - 1], out[k]; ds, de = sg(a, b, s), sg(a, b, e)
            if (ds >= 0) != (de >= 0): t = ds / (ds - de); new.append((s[0] + (e[0] - s[0]) * t, s[1] + (e[1] - s[1]) * t))
            if de >= 0: new.append(e)
        out = new
        if len(out) < 3: return 0, None
    return abs(area(out)), (sum(x for x, _ in out) / len(out), sum(y for _, y in out) / len(out))


for fn, _ in list(D.JOBS) + list(D.JOBS2) + list(D.JOBS3) + list(D.JOBS4):
    if want and not any(w in fn.__name__ for w in want): continue
    P = fn(); M = P.solid; planes = defaultdict(list); bvh = BVHTree.FromPolygons([V(v) for v in M.V], M.F)
    for i, f in enumerate(M.F):
        pts = [V(M.V[k]) for k in f]; n = V((0, 0, 0))
        for k in range(len(pts)): n += pts[k - 1].cross(pts[k])
        if n.length < .02: continue
        n.normalize(); ax = max(range(3), key=lambda a: abs(n[a]))
        if abs(n[ax]) < .9999: continue
        o = [a for a in range(3) if a != ax]; planes[(ax, n[ax] > 0)].append((sum(p[ax] for p in pts) / len(pts), [(p[o[0]], p[o[1]]) for p in pts], M.UV[i]))
    hits = []
    for (ax, up), L in planes.items():
        if ax == 1 and not up: continue                                        # undersides: nobody sees them
        L.sort(key=lambda t: t[0])
        for i, (d, p, c) in enumerate(L):
            bx = (min(x for x, _ in p), max(x for x, _ in p), min(y for _, y in p), max(y for _, y in p))
            for d2, q, c2 in L[i + 1:]:
                if d2 - d > .004: break
                if min(x for x, _ in q) >= bx[1] or max(x for x, _ in q) <= bx[0] or min(y for _, y in q) >= bx[3] or max(y for _, y in q) <= bx[2] or c[0] == c2[0]: continue
                ar, m = clip(p, q)
                if ar > .03:
                    o = [a for a in range(3) if a != ax]; at_ = V((0, 0, 0)); at_[ax] = d + (.004 if up else -.004); at_[o[0]], at_[o[1]] = m; nn = V((0, 0, 0)); nn[ax] = 1 if up else -1
                    if not seen(M, at_, nn, bvh): continue
                    hits.append((round(ar * (max(abs(c[0][k] - c2[0][k]) for k in (0, 1)) > .04), 2), 'xyz'[ax], round(d, 2), tuple(round(v, 1) for v in m)))
    hits.sort(reverse=True); hits = [h for h in hits if h[0]]; print('ZF', fn.__name__, len(hits), hits[:14])
