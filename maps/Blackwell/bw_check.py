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
ONLY = []

clean(); G.MATS.clear()
sc = bpy.context.scene
items = Z.build()
objs = []                                          # (item index, kind, name, bvh, verts in roblox space)
BOX = {}                                           # obj index -> aabb (x0, x1, y0, y1, z0, z1) for fast prefilters
for i, it in enumerate(items):
    before = set(bpy.data.objects)
    G.to_kit(it.P, sc.collection)
    for ob in set(bpy.data.objects) - before:
        if '_Glow_' in ob.name: continue
        me = ob.data
        vs = [Vector((-v.co.x, v.co.z, v.co.y)) for v in me.vertices]          # back to Roblox space (x, y up, z)
        polys = [list(p.vertices) for p in me.polygons]
        if not vs: continue
        objs.append((i, it.kind, it.name, BVHTree.FromPolygons(vs, polys, epsilon=0.0), vs, polys))
        BOX[len(objs) - 1] = (min(v.x for v in vs), max(v.x for v in vs), min(v.y for v in vs), max(v.y for v in vs), min(v.z for v in vs), max(v.z for v in vs))
print('CHECK objects', len(objs))
DOWN, UP = Vector((0, -1, 0)), Vector((0, 1, 0))
out = []


def cast(p, d, skip=None, maxd=60.0, nodoor=False):
    best = None
    for oi, (i, k, n, bvh, vs, ps) in enumerate(objs):
        if skip is not None and i == skip: continue
        if nodoor and k == 'door': continue
        b = BOX[oi]
        if not (b[0] - .01 <= p.x <= b[1] + .01 and b[4] - .01 <= p.z <= b[5] + .01): continue   # vertical rays only
        hit = bvh.ray_cast(p, d, maxd)
        if hit[0] is not None and (best is None or hit[3] < best[0]): best = (hit[3], hit[0], n)
    return best


def inside(bvh, p):
    loc, nrm, idx, dist = bvh.find_nearest(p)
    if loc is None: return 0.0
    return dist if (p - loc).dot(nrm) < 0 else 0.0


for oi, (i, kind, name, bvh, vs, ps) in enumerate(objs):
    if kind == 'static': continue
    if ONLY and not any(o in name for o in ONLY) and kind != 'prop' and kind != 'loose': pass
    ymin = min(v.y for v in vs)
    if kind in ('prop', 'loose'):
        bottom = [v for v in vs if v.y < ymin + .08][::max(1, len([v for v in vs if v.y < ymin + .08]) // 24)]
        gaps = []
        for v in bottom:
            h = cast(v + Vector((0, .25, 0)), DOWN, skip=i, maxd=40)
            if h and h[0] - .25 <= .3: gaps.append(h[0] - .25); continue
            h2 = cast(v + Vector((0, 1.0, 0)), DOWN, skip=i, maxd=1.0)     # vertex buried under a surface (roots, posts)
            if h2: gaps.append(h2[0] - 1.0)
            elif h: gaps.append(h[0] - .25)
        if gaps:
            g = min(gaps)
            if g > .3: out.append('FLOAT  %-28s gap %.2f at %s' % (name, g, tuple(round(c, 1) for c in bottom[0])))
            if g < -.6: out.append('SUNK   %-28s %.2f' % (name, g))
        else: out.append('FLOAT  %-28s nothing under it' % name)
    # clipping against every other object (statics + other props)
    a = BOX[oi]
    for oj, (j, k2, n2, b2, v2, p2) in enumerate(objs):
        b = BOX[oj]
        if name.startswith('Hedge') and n2.startswith('Hedge'): continue
        if n2 in ('Ground',) or n2.startswith('Puddle'): continue          # ground sink = FLOAT/SUNK's job; puddles are decals
        if j == i or a[1] < b[0] or b[1] < a[0] or a[3] < b[2] or b[3] < a[2] or a[5] < b[4] or b[5] < a[4]: continue
        if not bvh.overlap(b2): continue
        samp = vs[::max(1, len(vs) // 400)]
        deep = [inside(b2, v) for v in samp]
        if k2 == 'static': deep = [d if d < 2.0 else 0.0 for d in deep]     # behind a one-sided ceiling/floor quad far away
        bad = [d for d in deep if d > .15]
        if len(bad) > max(2, .015 * len(samp)):
            k = deep.index(max(bad)); v = samp[k]; loc, nrm, _, _ = b2.find_nearest(v)
            out.append('CLIP   %-28s into %-24s %d/%d verts, max %.2f  at (%.1f, %.1f, %.1f) face n (%.1f, %.1f, %.1f)' % (
                name, n2, len(bad), len(samp), max(bad), v.x, v.y, v.z, nrm.x, nrm.y, nrm.z))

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

def _plan_door_axis(x, z):
    import bw_plan as PN
    for r in PN.ROOMS:
        if abs(r[3] - z) < .01 or abs(r[4] - z) < .01:
            if r[1] - .01 <= x <= r[2] + .01: return 'z'
    return 'x'


for (x, z, wd, y, head, kind) in getattr(Z, 'DOORS_PLAN', []):
    ax = _plan_door_axis(x, z)
    for (i, kind_, name, bvh, vs, ps) in objs:
        if kind_ in ('static', 'door', 'hang'): continue
        for v in vs[::max(1, len(vs) // 200)]:
            along, depth = (v.x - x, v.z - z) if ax == 'z' else (v.z - z, v.x - x)
            if abs(along) < wd / 2 + .3 and abs(depth) < 3.0 and y + .3 < v.y < y + 6:
                out.append('DOOR   %-28s in the %s door at (%.0f, %.0f, y %.0f)' % (name, kind, x, z, y)); break

for wi, path in enumerate(getattr(Z, 'WALKS', [])):
    y0, pts = path[0], path[1:]
    h = y0; n_bad = 0
    for a, b in zip(pts, pts[1:]):
        a, b = Vector((a[0], 0, a[1])), Vector((b[0], 0, b[1])); L = (b - a).length
        for k in range(int(L / .25) + 1):
            p = a.lerp(b, k * .25 / L) if L else a
            hit = cast(Vector((p.x, h + 1.45, p.z)), DOWN, maxd=12, nodoor=True)
            if hit is None:
                out.append('WALK%d  no floor at (%.1f, %.1f) from y %.1f' % (wi, p.x, p.z, h)); n_bad += 1; break
            nh = h + 1.45 - hit[0]
            if h - nh > 4: out.append('WALK%d  drop %.1f at (%.1f, %.1f) (%s)' % (wi, h - nh, p.x, p.z, hit[2])); n_bad += 1
            blk = cast(Vector((p.x, h + 1.5, p.z)), UP, maxd=5.6, nodoor=True)
            if blk and blk[0] < 4.7: out.append('WALK%d  blocked / headroom %.1f at (%.1f, %.1f, y %.1f) by %s' % (wi, blk[0] + 1.5, p.x, p.z, h, blk[2])); n_bad += 1
            h = nh
            if n_bad > 6: break
        if n_bad > 6: break
    out.append('WALK%d  end at y %.2f (%d issues)' % (wi, h, n_bad))

# COLUMN: every iron column (bw_hall.column registry) carries something and stands on something (R1.4 / R2.1, user
# 2026-12-12: the hall + theatre columns stood on the slab edge line, their abacus 1.1 past the edge, 1 under the slab,
# half the plinth over the drop). Its own static is skipped: up from 4 abacus corners + centre, down from 4 plinth
# corners, the next surface must be within 0.1 (a beam or slab over the whole abacus, a floor under the whole plinth)
import bw_hall as _H
_owner = {}
for i, it in enumerate(items): _owner.setdefault(it.P.name, i)
ncol = 0
for (pn, x, y, z, top) in _H.COLUMNS:
    oi = _owner.get(pn)
    if oi is None: continue
    ncol += 1
    ups = [cast(Vector((x + dx, top - .1, z + dz)), UP, oi, 4.0) for dx, dz in ((0, 0), (-1.0, -1.0), (-1.0, 1.0), (1.0, -1.0), (1.0, 1.0))]
    dns = [cast(Vector((x + dx, y + .1, z + dz)), DOWN, oi, 4.0) for dx, dz in ((-.85, -.85), (-.85, .85), (.85, -.85), (.85, .85))]
    gu = max((h[0] - .1) if h else 9.9 for h in ups); gd = max((h[0] - .1) if h else 9.9 for h in dns)
    if gu > .1 or gd > .1: out.append('COLUMN %-22s (%.1f, %.1f, %.1f) top gap %.2f, foot gap %.2f' % (pn, x, y, z, gu, gd))
print('COLUMNS checked', ncol)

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


# inverted closed parts (Roblox draws one side only: an inside-out piece is invisible from outside)
def _islands(ps, nv):
    par = list(range(nv))
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for p in ps:
        for k in range(1, len(p)): par[f(p[k])] = f(p[0])
    g = {}
    for fi, p in enumerate(ps): g.setdefault(f(p[0]), []).append(fi)
    return list(g.values())


seen = set()
for (i, kind, name, bvh, vs, ps) in objs:
    if name in seen: continue
    seen.add(name); bad = []; good = 0
    for isl in _islands(ps, len(vs)):
        ec = {}
        for fi in isl:
            p = ps[fi]
            for k in range(len(p)):
                e = (p[k], p[(k + 1) % len(p)]); ec[e] = ec.get(e, 0) + 1
        if any(ec.get((b, a), 0) != 1 for (a, b) in ec): continue          # not closed + consistently wound: skip
        vol = 0.0; o = vs[ps[isl[0]][0]]
        for fi in isl:
            p = ps[fi]; a = vs[p[0]] - o
            for k in range(1, len(p) - 1): vol += a.dot((vs[p[k]] - o).cross(vs[p[k + 1]] - o)) / 6
        if vol < -1e-5: bad.append(vs[ps[isl[0]][0]])
        elif vol > 1e-5: good += 1
    if bad: out.append('FLIP   %-28s %d inside-out closed parts (of %d), e.g. at (%.1f, %.1f, %.1f)' % (name, len(bad), len(bad) + good, bad[0].x, bad[0].y, bad[0].z))

rep ='\n'.join(out) if out else 'CLEAN'
print('==== CHECK %s ====\n%s' % (A[0], rep))
open(os.path.join('studio', '%s_check.txt' % A[0].replace('bw_', '').upper()), 'w').write(rep + '\n')
