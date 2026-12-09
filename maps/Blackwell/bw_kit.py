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
