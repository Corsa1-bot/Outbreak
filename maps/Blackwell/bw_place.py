# Blackwell placement helpers shared by every zone module (pure Python + mathutils; no bpy at import).
# A zone module exposes build() -> list of Item: structure pieces (kind 'static', built in map space) and placed props
# (kind 'prop' grounded on a floor, 'wall' hung flush on a wall, 'hang' hung from a ceiling, 'loose' lying on a surface).
import math
from mathutils import Vector, Euler

YAW = {'S': 180, 'N': 0, 'W': -90, 'E': 90}        # yaw that turns a wall prop (faces -z, back on z 0) into a room off wall w
# (a wall on the room's S side has the room to its north: the prop must face +z -> yaw 180, etc.)


class Item:
    def __init__(self, P, kind='prop', loc=(0, 0, 0), rot=(0, 0, 0), note=''):
        self.P, self.kind, self.loc, self.rot, self.note = P, kind, tuple(loc), tuple(rot), note
        if kind != 'static' and (any(loc) or any(rot)): placed(P, loc, rot)

    @property
    def name(self): return self.P.name


def placed(P, loc, rot=(0, 0, 0)):
    """bake a placement into the prop's meshes (previews + checks; the export keeps kit + CFrame rows instead)"""
    e = Euler([math.radians(a) for a in rot], 'YXZ').to_matrix(); o = Vector(loc)
    for mb in [P.solid] + list(P.glow.values()):
        mb.V = [tuple(e @ Vector(v) + o) for v in mb.V]
    return P


def static(P): return Item(P, 'static')
def prop(P, loc, yaw=0.0, note=''): return Item(P, 'prop', loc, (0, yaw, 0), note)
def wall(P, loc, w, note=''): return Item(P, 'wall', loc, (0, YAW[w], 0), note)
def _hull2(pts):
    pts = sorted(set(pts))
    if len(pts) < 3: return pts
    def cr(o, a, b): return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], p) <= 0: lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cr(hi[-2], hi[-1], p) <= 0: hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def centre(V, F):
    """surface-area weighted centre (a spindle's many verts must not outweigh a seat board)"""
    sx = sz = sa = 0.0
    for f in F:
        a = Vector(V[f[0]])
        for i in range(1, len(f) - 1):
            b, c = Vector(V[f[i]]), Vector(V[f[i + 1]]); ar = (b - a).cross(c - a).length / 2
            sx += ar * (a.x + b.x + c.x) / 3; sz += ar * (a.z + b.z + c.z) / 3; sa += ar
    if sa <= 0: return sum(v[0] for v in V) / len(V), sum(v[2] for v in V) / len(V)
    return sx / sa, sz / sa


def rest_fault(V, F):
    """None when the body rests: its XZ centre inside the support polygon of its lowest points (within .06), else why.
    A toppled bench balanced on one corner fails (user 2026-12-11: 'floating benches')."""
    if not V: return None
    y0 = min(v[1] for v in V)
    sup = _hull2([(round(v[0], 3), round(v[2], 3)) for v in V if v[1] < y0 + .06])
    cx, cz = centre(V, F)
    if len(sup) < 3: return 'line support (%d pts)' % len(sup)
    n = len(sup); area = 0.0; m = 1e9
    for i in range(n):
        a, b = sup[i], sup[(i + 1) % n]
        area += a[0] * b[1] - b[0] * a[1]
        L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
        m = min(m, ((b[0] - a[0]) * (cz - a[1]) - (b[1] - a[1]) * (cx - a[0])) / L)
    if abs(area) < .02: return 'no support area'
    if m < .05: return 'centre (%.1f, %.1f) outside its feet' % (cx, cz)
    return None


def _tipped(V, rx, rz):
    e = Euler((math.radians(rx), 0, math.radians(rz)), 'YXZ').to_matrix()
    return [tuple(e @ Vector(v)) for v in V]


def loose(P, loc, rot, note=''):
    """a knocked-over / dropped prop: tipped about ONE of its own axes (rot x or z), then turned (rot y), then lowered or
    lifted so its lowest point rests on loc.y. (Euler YXZ turned first and tipped about a WORLD axis after: a bench or
    chair yawed 60 then tipped 84 came to rest on one corner, balanced in the air: user 2026-12-11.) bw_rest.py proves
    every loose prop rests on a support polygon round its centre."""
    rx, ry, rz = rot
    assert not (rx and rz), 'tip about one axis only (%s)' % P.name
    if rx or rz:                                  # settle: the nearest tip angle (within 45) at which it rests on 3+ points
        for d in [0] + [s * k for k in range(1, 46) for s in (1, -1)]:
            a, b = (rx + d, rz) if rx else (rx, rz + d)
            if rest_fault(_tipped(P.solid.V, a, b), P.solid.F) is None: rx, rz = a, b; break
        else: raise AssertionError('%s never settles tipped %s' % (P.name, rot))
        placed(P, (0, 0, 0), (rx, 0, rz))
    if ry: placed(P, (0, 0, 0), (0, ry, 0))
    ys = [v[1] for v in P.solid.V]; dy = loc[1] - (min(ys) if ys else 0)
    placed(P, (loc[0], dy, loc[2]))
    return Item(P, 'loose', (0, 0, 0), (0, 0, 0), note)


WALL_OFF = .36       # wall furniture stands off the oak dado (panels .26 + rail .34 proud)
def hang(P, loc, yaw=0.0, note=''): return Item(P, 'hang', loc, (0, yaw, 0), note)
