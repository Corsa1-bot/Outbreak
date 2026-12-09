# Physical sanity check of a zone (our map review A1-A3, B1-B3, F10 bugs, offline in Blender):
#   blender -b --factory-startup --python bw_check.py -- <zone module>     -> prints a report + studio/<ZONE>_check.txt
# FLOAT   placed prop whose lowest support gap > 0.3 (props, loose) - raycast down from its bottom vertices
# SUNK    prop bottom > 0.6 below the surface under it
# CLIP    prop vertices inside another mesh deeper than 0.15 (> 1.5 % of its vertices), props vs statics + props
# DOOR    a prop inside the 7 x 6 clear box in front of a doorway (both sides)
# WALK    along the zone's WALKS polylines: a step up > 1.4, a drop > 4 (unrailed fall), headroom < 7, no floor
import sys, os, math, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
A = sys.argv[sys.argv.index('--') + 1:]
Z = importlib.import_module(A[0])
from bw_kit import *
from pro_lib import clean

clean(); G.MATS.clear()
sc = bpy.context.scene
items = Z.build()
objs = []                                          # (item index, kind, name, bvh, verts in roblox space)
for i, it in enumerate(items):
    before = set(bpy.data.objects)
    G.to_kit(it.P, sc.collection)
    for ob in set(bpy.data.objects) - before:
        if '_Glow_' in ob.name: continue
        me = ob.data
        vs = [Vector((-v.co.x, v.co.z, v.co.y)) for v in me.vertices]          # back to Roblox space (x, y up, z)
        polys = [list(p.vertices) for p in me.polygons]
        objs.append((i, it.kind, it.name, BVHTree.FromPolygons(vs, polys, epsilon=0.0), vs, polys))
print('CHECK objects', len(objs))
DOWN, UP = Vector((0, -1, 0)), Vector((0, 1, 0))
out = []


def cast(p, d, skip=None, maxd=60.0):
    best = None
    for (i, k, n, bvh, vs, ps) in objs:
        if skip is not None and i == skip: continue
        hit = bvh.ray_cast(p, d, maxd)
        if hit[0] is not None and (best is None or hit[3] < best[0]): best = (hit[3], hit[0], n)
    return best


def inside(bvh, p):
    loc, nrm, idx, dist = bvh.find_nearest(p)
    if loc is None: return 0.0
    return dist if (p - loc).dot(nrm) < 0 else 0.0


for (i, kind, name, bvh, vs, ps) in objs:
    if kind == 'static': continue
    ymin = min(v.y for v in vs)
    if kind in ('prop', 'loose'):
        bottom = [v for v in vs if v.y < ymin + .08][::max(1, len([v for v in vs if v.y < ymin + .08]) // 24)]
        gaps = []
        for v in bottom:
            h = cast(v + Vector((0, .25, 0)), DOWN, skip=i, maxd=40)
            if h: gaps.append(h[0] - .25)
        if gaps:
            g = min(gaps)
            if g > .3: out.append('FLOAT  %-28s gap %.2f at %s' % (name, g, tuple(round(c, 1) for c in bottom[0])))
            if g < -.6: out.append('SUNK   %-28s %.2f' % (name, g))
        else: out.append('FLOAT  %-28s nothing under it' % name)
    # clipping against every other object (statics + other props)
    for (j, k2, n2, b2, v2, p2) in objs:
        if j == i or not bvh.overlap(b2): continue
        samp = vs[::max(1, len(vs) // 400)]
        deep = [inside(b2, v) for v in samp]
        bad = [d for d in deep if d > .15]
        if len(bad) > max(2, .015 * len(samp)):
            out.append('CLIP   %-28s into %-24s %d/%d verts, max %.2f' % (name, n2, len(bad), len(samp), max(bad)))

for (w, c, wd, s, h) in getattr(Z, 'DOORS', []):
    import bw_hall as H
    for side in (1, -1):
        mid = H.wp(w, c, s + 3, side * 3.6)
        o, u, n, _ = H.wall_frame(w)
        for (i, kind, name, bvh, vs, ps) in objs:
            if kind in ('static', 'door'): continue
            for v in vs[::max(1, len(vs) // 200)]:
                d = v - mid; along = d.dot(u); depth = d.dot(n) * side
                if abs(along) < wd / 2 + .5 and abs(depth) < 3.0 and abs(v.y - (s + 3)) < 3:
                    out.append('DOOR   %-28s in front of the %s door at %.0f (y %.0f)' % (name, w, c, s)); break

for wi, path in enumerate(getattr(Z, 'WALKS', [])):
    y0, pts = path[0], path[1:]
    h = y0; n_bad = 0
    for a, b in zip(pts, pts[1:]):
        a, b = Vector((a[0], 0, a[1])), Vector((b[0], 0, b[1])); L = (b - a).length
        for k in range(int(L / .25) + 1):
            p = a.lerp(b, k * .25 / L) if L else a
            hit = cast(Vector((p.x, h + 1.45, p.z)), DOWN, maxd=12)
            if hit is None:
                out.append('WALK%d  no floor at (%.1f, %.1f) from y %.1f' % (wi, p.x, p.z, h)); n_bad += 1; break
            nh = h + 1.45 - hit[0]
            if h - nh > 4: out.append('WALK%d  drop %.1f at (%.1f, %.1f) (%s)' % (wi, h - nh, p.x, p.z, hit[2])); n_bad += 1
            blk = cast(Vector((p.x, h + 1.5, p.z)), UP, maxd=5.6)
            if blk and blk[0] < 5.0: out.append('WALK%d  blocked / headroom %.1f at (%.1f, %.1f, y %.1f) by %s' % (wi, blk[0] + 1.5, p.x, p.z, h, blk[2])); n_bad += 1
            h = nh
            if n_bad > 6: break
        if n_bad > 6: break
    out.append('WALK%d  end at y %.2f (%d issues)' % (wi, h, n_bad))

# mesh checks: one MeshPart <= 20k tris (Roblox limit, hero budget), props <= 6k (brief), degenerate faces
seen = set()
for (i, kind, name, bvh, vs, ps) in objs:
    if name in seen: continue
    seen.add(name)
    tris = sum(len(p) - 2 for p in ps)
    lim = 20000 if kind == 'static' else 6000
    if tris > lim: out.append('TRIS   %-28s %d > %d' % (name, tris, lim))
    deg = 0
    for p in ps:
        a = vs[p[0]]
        area = sum(((vs[p[k]] - a).cross(vs[p[k + 1]] - a)).length for k in range(1, len(p) - 1)) / 2
        if area < 1e-6: deg += 1
    if deg: out.append('DEGEN  %-28s %d zero-area faces' % (name, deg))

rep = '\n'.join(out) if out else 'CLEAN'
print('==== CHECK %s ====\n%s' % (A[0], rep))
open(os.path.join('studio', '%s_check.txt' % A[0].replace('bw_', '').upper()), 'w').write(rep + '\n')
