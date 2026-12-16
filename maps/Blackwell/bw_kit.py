# Blackwell kit helpers: the skill's warehouse helpers (imported by path, never copied) + our palette.
# Roblox space (X east, Y up, Z south), 1 stud ~ 1 ft (avatar 5.5), origin bottom centre, front -Z.
import sys, os
SK = os.environ.get('MAPSKILL', os.path.join(os.path.expanduser('~'), '.claude', 'skills', 'roblox-map-builder'))
sys.path.insert(0, os.path.join(SK, 'examples', 'warehouse'))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kitlib
from kitlib import *            # G, Prop, S, at, B, CY, T, Sub, lathe, prism_x, prism_z, quad, rbox, drop_bottom, SF, sphere ...
import bw_palette as CP
from pro_lib import Palette

G.PAL = Palette({k: v for k, v in CP.BASE.items()})
kitlib.PAL = G.PAL; PAL = G.PAL
G.GLOW.clear(); G.GLOW.update({k: v[0] for k, v in CP.GLOW.items()})
G.GLOW_E.clear(); G.GLOW_E.update({k: v[1] for k, v in CP.GLOW.items()})


# ---- winding guard: Roblox draws one side, so an inside-out closed piece (a box with a negative size, a lathe profile
# drawn top-down, a mirrored transform) would be invisible from outside. Every closed island is turned outward on add.
import bmesh as _bmesh


def fix_winding(bm):
    bm.faces.ensure_lookup_table(); done = set(); flipped = 0
    for f0 in bm.faces:
        if f0.index in done: continue
        isl, stack = [], [f0]; done.add(f0.index); closed = True
        while stack:
            f = stack.pop(); isl.append(f)
            for e in f.edges:
                if len(e.link_faces) != 2: closed = False
                for g in e.link_faces:
                    if g.index not in done: done.add(g.index); stack.append(g)
        if not closed: continue
        vol = 0.0; o = isl[0].verts[0].co.copy()                 # local origin: float32 coords far from 0 swamp small parts
        for f in isl:
            a = f.verts[0].co - o
            for k in range(1, len(f.verts) - 1): vol += a.dot((f.verts[k].co - o).cross(f.verts[k + 1].co - o))
        if vol < -1e-6: _bmesh.ops.reverse_faces(bm, faces=isl); flipped += 1
    return flipped


_prop_add, _prop_gadd = Prop.add, Prop.gadd
def _add(self, bm, *a, **k): fix_winding(bm); return _prop_add(self, bm, *a, **k)
def _gadd(self, bm, *a, **k): fix_winding(bm); return _prop_gadd(self, bm, *a, **k)
Prop.add, Prop.gadd = _add, _gadd


# ---- detail by size (phone budget, map <= 230k placed tris): small parts lose bevels and get fewer sides. Big forms keep
# theirs. BW_LOD=0 turns it off for close-up comparisons.
import pro_lib as _pl
ROUND = 1                           # bw_dress_kit sets 2: what stands at arm's length is round, not six-sided
if os.environ.get('BW_LOD', '1') == '1':
    _box, _cyl, _tube, _lathe, _sphere = _pl.box, _pl.cyl, _pl.tube, kitlib.lathe, kitlib.sphere

    def _cap(r, steps):
        for lim, n in steps:
            if r < lim: return n * ROUND
        return None

    def box(size, bev=0.0):
        if bev and min(abs(c) for c in size) < .8: bev = 0.0
        return _box(size, bev)

    def cyl(r, h, sides=6, bev=0.0, r2=None, y0=0.0, rot0=0.0):
        c = _cap(max(abs(r), abs(r2 or 0)), ((.12, 4), (.3, 5), (.8, 6), (2.0, 10)))
        if c: sides = min(sides, c)
        if bev and (abs(r) < .4 or abs(h) < .3): bev = 0.0
        return _cyl(r, h, sides, bev, r2, y0, rot0)

    def tube(pts, radii, sides=6, *a, **k):
        rm = max(radii) if isinstance(radii, (list, tuple)) else radii
        c = _cap(abs(rm), ((.12, 4), (.3, 5), (.8, 6)))
        return _tube(pts, radii, min(sides, c) if c else sides, *a, **k)

    def lathe(prof, sides=12, *a, **k):
        c = _cap(max(abs(p[0]) for p in prof), ((.2, 4), (.5, 6), (1.0, 6), (2.5, 8)))
        bm = _lathe(prof, min(sides, c) if c else sides, *a, **k)
        # the side walls face AWAY from the axis (2026-12-12: a waisted open profile - colonnade columns - came out
        # inside out from the normal heuristic: Roblox culls back faces, so the column showed its far inside; preship
        # undersides saw it as back faces from under the roof)
        ys = [p[1] for p in prof]; rm = max(abs(p[0]) for p in prof)
        if abs(prof[0][0]) < 1e-4 or abs(prof[-1][0]) < 1e-4 or max(ys) - min(ys) < 2 * rm: return bm   # bowls, shades, dishes: as built
        bm.normal_update(); s = 0.0
        for f in bm.faces:
            if abs(f.normal.y) < .7:
                cc = f.calc_center_median(); s += f.normal.x * cc.x + f.normal.z * cc.z
        if s < 0:
            _bmesh.ops.reverse_faces(bm, faces=list(bm.faces)); bm.normal_update()
        return bm

    def sphere(r, n=10, rings=7, *a, **k):
        if r < .3: n, rings = min(n, 6), min(rings, 4)
        elif r < 1.0: n, rings = min(n, 8), min(rings, 5)
        return _sphere(r, n, rings, *a, **k)

    for _m in (_pl, kitlib):
        for _n, _f in (('box', box), ('cyl', cyl), ('tube', tube)):
            if hasattr(_m, _n): setattr(_m, _n, _f)
    kitlib.lathe, kitlib.sphere = lathe, sphere


# ---- settle: drop a loose piece straight down onto what the prop already holds (or its floor, y 0) until it touches,
# then sink it `sink` so it beds in. Heaps (rubble, debris) are built piece by piece with it: no lump in the air
# (user 2026-12-12: the Vault Cell / Sub-Level B rubble floated; dawn-build R2.1, preship 'assembly').
from mathutils.bvhtree import BVHTree as _BVH
from mathutils import Vector as _V


def settle(P, bm, sink=.04, floor=0.0):
    bvh = _BVH.FromPolygons([_V(v) for v in P.solid.V], P.solid.F) if P.solid.F else None
    drop = None
    for v in bm.verts:
        s = floor
        if bvh:
            h = bvh.ray_cast(_V((v.co.x, 200.0, v.co.z)), _V((0, -1, 0)), 400.0)
            if h[0] is not None: s = max(s, h[0].y)
        d = v.co.y - s
        drop = d if drop is None else min(drop, d)
    if drop is not None:
        dy = -(drop + sink); lo = min(v.co.y for v in bm.verts)
        if lo + dy < floor: dy = floor - lo                    # never under the floor (loose() would lift the whole heap)
        _bmesh.ops.translate(bm, vec=_V((0, dy, 0)), verts=bm.verts)
    return bm
