# Player collision for Blackwell as plain boxes, measured from the VISIBLE build (bw_map.blend):
#   blender -b bw_map.blend --python bw_colliders.py   -> ../../src/server/Build/BlackwellColliders.luau
# Why: Roblox's convex decomposition of a whole room shell (floor + skirting + dado + walls in one mesh) spreads plates
# 0.7-3.3 studs over the drawn floor, and the ground mesh as a box seals the basement stairs. So shells + ground render
# only (collision "none") and these boxes collide instead:
#   floors  - 1-stud cells whose downward ray meets the drawn floor of the room (stair holes, shafts fall out by themselves)
#   walls   - every room side sampled each 0.5 at knee + head height; a run of hits = one box from the wall core to the
#             drawn inner face (doorways are misses, so they stay open); exterior sides also reach the drawn outer skin
#   ground  - 2-stud cells where the ray meets the Ground mesh at GY (the chute / tunnel stair holes stay open)
# Rooms with sloped floors (the chute) keep their shell's own collision.
import bpy, sys, os, math, json
HERE = os.path.dirname(os.path.abspath(bpy.data.filepath)); sys.path.insert(0, HERE); os.chdir(HERE)
from bw_kit import *                                   # sets up the skill path (MAPSKILL)
from pro_lib import KM
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bw_plan as PN, bw_shell as SH
KMi = KM.inverted()
GY = -0.25
PITS = {'chA', 'chB', 'chL', 'stA', 'stB'}                # ways down from the ground: never lidded

def bvh_of(objs):
    V, F, own = [], [], []
    for o in objs:
        me = o.data; b = len(V); Mw = o.matrix_world
        V.extend(KMi @ (Mw @ v.co) for v in me.vertices)
        me.calc_loop_triangles()
        for t in me.loop_triangles: F.append(tuple(b + i for i in t.vertices)); own.append(o.name)
    return BVHTree.FromPolygons(V, F, all_triangles=True), own
stat = [o for o in bpy.data.collections['Static'].objects if o.type == 'MESH' and '_Glow_' not in o.name]
BV, OWN = bvh_of(stat)
def ray(p, d, L):
    h = BV.ray_cast(Vector(p), Vector(d).normalized(), L)
    return (h[0], OWN[h[2]]) if h[0] is not None else (None, None)

def rects(cells):
    """greedy merge of a set of (i, j) grid cells into rectangles (i0, i1, j0, j1) inclusive"""
    cells = set(cells); out = []
    for (i, j) in sorted(cells):
        if (i, j) not in cells: continue
        j1 = j
        while (i, j1 + 1) in cells: j1 += 1
        i1 = i
        while all((i1 + 1, jj) in cells for jj in range(j, j1 + 1)): i1 += 1
        for ii in range(i, i1 + 1):
            for jj in range(j, j1 + 1): cells.discard((ii, jj))
        out.append((i, i1, j, j1))
    return out

BOX = []                                                # (name, cx, cy, cz, sx, sy, sz)
def add(name, x0, x1, y0, y1, z0, z1):
    if x1 - x0 < .05 or y1 - y0 < .05 or z1 - z0 < .05: return
    BOX.append((name, round((x0 + x1) / 2, 3), round((y0 + y1) / 2, 3), round((z0 + z1) / 2, 3), round(x1 - x0, 3), round(y1 - y0, 3), round(z1 - z0, 3)))

SLOPED = {r[0] for r in PN.ROOMS if isinstance(r[5], tuple)}           # keep their shell's own (precise) collision
KEEP = tuple('Shell_%s_' % r for r in SLOPED) + ('Shell_hallskin',)
FLOOR_OF = {}
for r in PN.ROOMS:
    rid, x0, x1, z0, z1 = r[:5]
    if rid in SLOPED or rid in PN.SKIP: continue
    yf = PN.yfloor(r); h = r[6]
    # ---- floor cells
    cells = set()
    for i in range(-1, int(x1 - x0) + 1):                  # one stud past each side: thresholds inside the wall band
        for j in range(-1, int(z1 - z0) + 1):
            x, z = x0 + i + .5, z0 + j + .5
            hp, nm = ray((x, yf + .6, z), (0, -1, 0), 1.2)
            if hp is not None and abs(hp.y - yf) < .3: cells.add((i, j))
    for (i0, i1, j0, j1) in rects(cells): add('Floor_' + rid, x0 + i0, x0 + i1 + 1, yf - 1.0, yf, z0 + j0, z0 + j1 + 1)
    FLOOR_OF[rid] = len(cells)
    # ---- wall runs per side
    for w in 'SNWE':
        sd = SH.Side(r, w); n = sd.n                     # n: +1 means the room lies on the + side of the wall line
        a0, a1 = sd.A
        samples = []
        a = a0 + .25
        while a < a1:
            hit_in, hit_out = None, None
            for hy in (1.0, 4.0):
                p = sd.p(a, yf + hy, .9)                 # 0.9 into the room from the structural inner face
                d = (0, 0, -n) if sd.ax == 'x' else (-n, 0, 0)
                hp, nm = ray(tuple(p), d, 2.2)
                if hp is not None:
                    c = hp.z if sd.ax == 'x' else hp.x
                    hit_in = c if hit_in is None else (max(hit_in, c) if n > 0 else min(hit_in, c))
            if hit_in is not None:
                q = sd.p(a, yf + 2.0, -2.6)              # from outside, toward the room: the outer skin
                d = (0, 0, n) if sd.ax == 'x' else (n, 0, 0)
                hp, nm = ray(tuple(q), d, 2.4)
                if hp is not None: hit_out = hp.z if sd.ax == 'x' else hp.x
            samples.append((a, hit_in, hit_out))
            a += .5
        run = []
        def close(run):
            if not run: return
            s0, s1 = run[0][0] - .25, run[-1][0] + .25
            s0, s1 = max(a0, s0), min(a1, s1)
            inner = max(x[1] for x in run) if n > 0 else min(x[1] for x in run)       # the most proud face in the run
            core = sd.line - n * .5
            outs = [x[2] for x in run if x[2] is not None]
            outer = (min(outs) if n > 0 else max(outs)) if outs else core
            outer = min(outer, core) if n > 0 else max(outer, core)
            c0, c1 = sorted((outer, inner))
            if sd.ax == 'x': add('Wall_%s_%s' % (rid, w), s0, s1, yf, yf + h, c0, c1)
            else: add('Wall_%s_%s' % (rid, w), c0, c1, yf, yf + h, s0, s1)
        for smp in samples:
            if smp[1] is None: close(run); run = []
            else: run.append(smp)
        close(run)

# ---- outdoor ground (2-stud cells on the Ground mesh)
g = next(o for o in stat if o.name.startswith('Ground'))
gx = [KMi @ (g.matrix_world @ Vector(c)) for c in g.bound_box]
X0, X1 = min(v.x for v in gx), max(v.x for v in gx); Z0, Z1 = min(v.z for v in gx), max(v.z for v in gx)
S = 2.0; cells = set()
for i in range(int((X1 - X0) / S)):
    for j in range(int((Z1 - Z0) / S)):
        x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S
        hp, nm = ray((x, GY + .5, z), (0, -1, 0), 1.0)
        if hp is not None and nm.startswith(('Ground', 'Shell_')) and abs(hp.y - GY) < .3 and not any(
                r[1] - 1 <= x <= r[2] + 1 and r[3] - 1 <= z <= r[4] + 1 for r in PN.ROOMS if r[0] in PITS): cells.add((i, j))
for (i0, i1, j0, j1) in rects(cells): add('Ground', X0 + i0 * S, X0 + (i1 + 1) * S, GY - 2.0, GY, Z0 + j0 * S, Z0 + (j1 + 1) * S)

# ---- the exporter's fall-through rule, against these boxes: every up-facing face of a render-only static (shells, ground)
# needs a collider top within 1.5 below it (the exporter is told --no-walk for them; this is the proof)
NONE = [o for o in stat if o.name.startswith(('Shell_', 'Ground', 'Puddle')) and not o.name.startswith(KEEP)]
COLL_BV, _ = bvh_of([o for o in stat if o not in NONE])
def under(p):
    for b in BOX:
        _, cx, cy, cz, sx, sy, sz = b
        if abs(p.x - cx) <= sx / 2 + .05 and abs(p.z - cz) <= sz / 2 + .05 and -0.05 <= p.y - (cy + sy / 2) <= 1.5: return True
    if COLL_BV.ray_cast(p + Vector((0, .05, 0)), Vector((0, -1, 0)), 1.5)[0] is not None: return True   # a colliding static (stair)
    return COLL_BV.ray_cast(p - Vector((0, .05, 0)), Vector((0, 1, 0)), .4)[0] is not None              # covered by one (drive)
def floor_level(p):                                     # walkable = at a room's floor or on the outdoor ground (sills, rails: no)
    for (hx0, hx1, hz0, hz1) in [h for hs in SH.HOLES.values() for h in hs]:
        if hx0 <= p.x <= hx1 and hz0 <= p.z <= hz1: return False                                  # broken boards round a floor hole
    if abs(p.y - GY) < .3: return not any(r[1] <= p.x <= r[2] and r[3] <= p.z <= r[4] for r in PN.ROOMS if r[0] in PITS)
    for r in PN.ROOMS:
        if r[1] <= p.x <= r[2] and r[3] <= p.z <= r[4] and abs(p.y - PN.yfloor(r, p.z)) < .3: return True
    return False
GAPS = []
for o in NONE:
    Mw = o.matrix_world
    ups = [KMi @ (Mw @ f.center) for f in o.data.polygons if (KMi.to_3x3() @ (Mw.to_3x3() @ f.normal)).normalized().y > .7 and f.area > .04]
    ups = [p for p in ups if floor_level(p)]
    ups = ups[::max(1, len(ups) // 200)]
    bad = [p for p in ups if not under(p)]
    if ups and len(bad) > .05 * len(ups): GAPS.append((o.name, len(bad), len(ups), tuple(round(c, 1) for c in bad[0])))
for g_ in GAPS: print('COLLIDER_GAP %s %d of %d up-faces have no collider within 1.5 below, first at %s' % g_)
print('COLLIDER_GAPS', len(GAPS))

rows = ',\n'.join('\t{ "%s", %s, %s, %s, %s, %s, %s }' % b for b in BOX)
out = ('-- GENERATED by maps/Blackwell/bw_colliders.py from bw_map.blend. Do not hand-edit.\n'
       '-- Invisible player collision boxes { name, cx, cy, cz, sx, sy, sz } (Roblox studs); BlackwellPolish builds them.\n'
       'return {\n' + rows + '\n}\n')
open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'BlackwellColliders.luau'), 'w', encoding='utf8', newline='\n').write(out)
from collections import Counter
print('COLLIDERS', len(BOX), dict(Counter(b[0].split('_')[0] for b in BOX)), 'empty floors', [k for k, v in FLOOR_OF.items() if v == 0])
