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
def loose(P, loc, rot, note=''):
    """a knocked-over / dropped prop: rotated, then lowered or lifted so its lowest point rests on loc.y"""
    placed(P, (0, 0, 0), rot)
    ys = [v[1] for v in P.solid.V]; dy = loc[1] - (min(ys) if ys else 0)
    placed(P, (loc[0], dy, loc[2]))
    return Item(P, 'loose', (0, 0, 0), (0, 0, 0), note)


WALL_OFF = .36       # wall furniture stands off the oak dado (panels .26 + rail .34 proud)
def hang(P, loc, yaw=0.0, note=''): return Item(P, 'hang', loc, (0, yaw, 0), note)
