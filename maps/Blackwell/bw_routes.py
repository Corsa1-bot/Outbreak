# Route clear-width check:  blender -b bw_map.blend --python bw_routes.py   -> ROUTE lines + ROUTES_NARROW <n>
# For every corridor room: slices across the short axis every 1 stud; a 0.5 cell is blocked when a ray down from
# floor + 5.5 hits a COLLIDING prop or static above floor + 1.0 (skirting and kerbs are stepped over). Clear width = the longest free run in the slice
# (one that a player can walk through end to end is not needed: a pinch anywhere is what the reviewer finds).
# Reports every run of slices under MIN with the props that pinch it.
import bpy, os, re, sys, json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE = os.path.dirname(os.path.abspath(bpy.data.filepath)); sys.path.insert(0, HERE)
sys.path.insert(0, os.path.expanduser(os.environ.get('MAPSKILL', '~/.claude/skills/roblox-map-builder')) + '/scripts')
from pro_lib import KM
import bw_plan as PN
KMi = KM.inverted()
MIN = 7.0
ROOMS = ('adm', 'rear', 'wardA', 'nurse', 'slx', 'phx', 'wardB', 'wx', 'lpassA', 'lpassB', 'stB', 'chL', 'docs', 'obsx', 'iso')
setup = open(os.path.join(HERE, 'roblox', 'BlackwellSetup.lua'), encoding='utf8').read()
COLL = dict(re.findall(r'(\w+) = "(none|box|hull|precise)"', setup.split('M.Collision = ', 1)[1].split('\n', 1)[0]))
objs = []
for cn in ('Props', 'Static'):
    for o in bpy.data.collections[cn].objects:
        if o.type != 'MESH' or '_Glow_' in o.name: continue
        base = o.name.split('.')[0]
        if base.startswith(('Shell_', 'Ground')) and not base.startswith(('Shell_chA_', 'Shell_chB_', 'Shell_stA_', 'Shell_hallskin_')): continue   # render only: their collision is the boxes below
        if COLL.get(base, 'hull') == 'none': continue
        Mw = o.matrix_world
        vs = [KMi @ (Mw @ v.co) for v in o.data.vertices]
        if not vs: continue
        objs.append((base, BVHTree.FromPolygons(vs, [tuple(p.vertices) for p in o.data.polygons]),
                     (min(v.x for v in vs), max(v.x for v in vs), min(v.y for v in vs), max(v.y for v in vs), min(v.z for v in vs), max(v.z for v in vs))))
# the walls players actually meet: the collider boxes BlackwellPolish builds (bw_colliders.py)
WALLS = [tuple(float(v) for v in m.groups()) for m in re.finditer(r'\{ "Wall_[^"]+", ([-\d.e]+), ([-\d.e]+), ([-\d.e]+), ([-\d.e]+), ([-\d.e]+), ([-\d.e]+) \}',
         open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'BlackwellColliders.luau'), encoding='utf8').read())]
def blocked(x, z, yf):
    for (cx, cy, cz, sx, sy, sz) in WALLS:
        if abs(x - cx) < sx / 2 and abs(z - cz) < sz / 2 and cy - sy / 2 < yf + 5.5 and cy + sy / 2 > yf + 1.0: return 'collider wall'
    for (n, bv, b) in objs:
        if not (b[0] <= x <= b[1] and b[4] <= z <= b[5] and b[3] > yf + 1.0 and b[2] < yf + 5.5): continue
        h = bv.ray_cast(Vector((x, yf + 5.5, z)), Vector((0, -1, 0)), 5.0)
        if h[0] is not None and h[0].y > yf + 1.0: return n
    return None
bad = 0
for r in PN.ROOMS:
    if r[0] not in ROOMS or isinstance(r[5], tuple): continue                   # routes: corridors, passages, tunnels
    rid, x0, x1, z0, z1, yf = r[:6]
    along_x = (x1 - x0) >= (z1 - z0)
    L0, L1, W0, W1 = (x0, x1, z0, z1) if along_x else (z0, z1, x0, x1)
    run = []
    def flush():
        global bad
        if run:
            ws = [w for _, w, _ in run]; names = sorted({n for _, _, ns in run for n in ns})
            print('ROUTE %s %s %.0f..%.0f clear %.1f (min) pinched by %s' % (rid, 'x' if along_x else 'z', run[0][0], run[-1][0], min(ws), ', '.join(names[:5])))
            bad += 1; run.clear()
    a = L0 + 1.5
    while a < L1 - 1.5:
        best = cur = 0.0; names = set(); c = W0 - 1.25
        while c < W1 + 1.25:
            x, z = (a, c) if along_x else (c, a)
            n = blocked(x, z, yf)
            if n: names.add(n); cur = 0.0
            else: cur += .5; best = max(best, cur)
            c += .5
        if best < MIN and names: run.append((a, best, names))
        else: flush()
        a += 1.0
    flush()
print('ROUTES_NARROW', bad)
