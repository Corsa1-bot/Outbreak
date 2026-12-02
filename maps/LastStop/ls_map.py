# blender -b --factory-startup --python ls_map.py [-- norender | shots=a,b] -> Last Stop v2 (ls_map.blend) + previews\
# Roblox space (X east, Y up, Z south), 1 stud ~ 1 ft. Road runs east-west along the NORTH (z ~ -57), as in v1.
# Spawn (0, 0, 26) facing north toward the shop door, as in v1. Zones: Z1 Shop, Z2 Garage, Z3 Forecourt, Z4 Diner,
# Z5 Car Wash + back lot, Z6 Motel + Laundromat, Z7 Drive-in. Hooks -> anchors.json (kinds: vault/map-building.md).
import re, sys, os, math, random, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, bmesh
from mathutils import Vector, Matrix
import ls_props5 as FP
F = FP.G
from pro_lib import clean, KM, r2b, nz, clamp, lerp, MB
from fitlib import add_owner
import ls_palette as CP

PREV = os.path.join(HERE, 'previews'); os.makedirs(PREV, exist_ok=True)
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
POWER = 'power' in ARGS          # preview the power-on state (power lights + screen picture)
clean(); F.MATS.clear()
SC = bpy.context.scene
KIT = bpy.data.collections.new('Kit'); SC.collection.children.link(KIT)
MAP = bpy.data.collections.new('Map'); SC.collection.children.link(MAP)
SUB = {}
def sub(name):
    if name not in SUB:
        c = bpy.data.collections.new(name); MAP.children.link(c); SUB[name] = c
    return SUB[name]

LIB = {}; COUNT = {}; TRIS = [0]; ANCHORS = []; LIGHTS = []; COLL = []; FENCE = []; FPOSTS = []
WALL_PROPS = ('CoolerBank', 'CigWall', 'Backbar', 'MotelUnit', 'PowerBox', 'Workbench', 'Coffee')   # never doors/frames/rollers: they stand free in openings (Z1)
HANGING = ('Troffer', 'CeilGrid', 'Pendant', 'NeonOwl', 'Canopy', 'Rail', 'Stair', 'WashArch')
def cull(meshes, name):
    tris = 0
    for me in meshes.values():
        bm = bmesh.new(); bm.from_mesh(me); bm.normal_update(); kill = []
        for f in bm.faces:
            zs = [v.co.z for v in f.verts]; ys = [v.co.y for v in f.verts]
            if f.normal.z < -.98 and max(zs) < .06 and min(zs) > -.06 and not name.startswith(HANGING): kill.append(f)
            elif name.startswith(WALL_PROPS) and f.normal.y > .98 and min(ys) > -.06: kill.append(f)
        tris += sum(len(f.verts) - 2 for f in kill)
        bmesh.ops.delete(bm, geom=kill, context='FACES'); bm.to_mesh(me); bm.free()
    return tris
def kit(key, fn):
    if key not in LIB:
        P = eval('FP.' + fn)
        meshes = F.to_kit(P, KIT); cut = cull(meshes, P.name)
        LIB[key] = (meshes, P.tris - cut, P.name)
    return LIB[key][0]
def place(fn, x, z, yaw=0.0, y=0.0, group='Props', key=None):
    if fn.startswith('chainlink(') and fn.count(',') == 1:      # drop a post where a neighbouring panel already has one
        L_ = float(fn[10:-1].split(',')[0]); a_ = math.radians(yaw)
        ends = [(x + s_ * (L_ - .5) / 2 * math.cos(a_), z - s_ * (L_ - .5) / 2 * math.sin(a_)) for s_ in (-1, 1)]
        keep = [not any((ex - px) ** 2 + (ez - pz) ** 2 < 1.3 ** 2 for px, pz in FPOSTS) for ex, ez in ends]
        FPOSTS.extend(e for e, k_ in zip(ends, keep) if k_)
        if not all(keep):
            fn = fn[:-1] + ', %s, %s)' % (keep[0], keep[1]); key = (key or 'cl') + '_%d%d' % tuple(keep)
    key = key or fn
    meshes = kit(key, fn)
    R = Matrix.Rotation(math.radians(yaw), 3, 'Y'); Mr = (KM @ R @ KM.inverted()).to_4x4()
    obs = []
    for me in meshes.values():
        ob = bpy.data.objects.new(me.name, me); ob.matrix_world = Matrix.Translation(r2b((x, y, z))) @ Mr; sub(group).objects.link(ob); obs.append(ob)
        if '_Glow_' in me.name: ob.visible_shadow = False
    add_owner(obs)
    COUNT[key] = COUNT.get(key, 0) + 1; TRIS[0] += LIB[key][1]
    if fn.startswith('chainlink('):                        # wire mesh is invisible to the navmesh: a solid body wall that shots pass
        L, H = [float(v) for v in fn[10:-1].split(',')[:2]]
        along_x = abs(math.cos(math.radians(yaw))) > .5
        FENCE.append(((x, y + H / 2, z), (L, H, 1.0) if along_x else (1.0, H, L)))
    return obs
def anchor(name, kind, group, x, y, z, yaw, size, **attrs):
    ANCHORS.append({'name': name, 'kind': kind, 'group': group, 'pos': [round(x, 2), round(y, 2), round(z, 2)],
                    'yaw': round(yaw % 360, 1), 'size': list(size), 'attrs': attrs})
def yaw_of(dx, dz): return math.degrees(math.atan2(-dx, -dz))      # local front (-z) along (dx, dz)
N_, S_, E_, W_ = yaw_of(0, -1), yaw_of(0, 1), yaw_of(1, 0), yaw_of(-1, 0)
def light(name, x, y, z, key, rng_, bright, zone, power=False, shadows=False, flicker=False):
    h = CP.GLOW[key][0]
    LIGHTS.append((x, y, z, key, rng_, bright, power))
    anchor(name, 'light', 'Lights', x, y, z, 0, (1, 1, 1), Color=h, Range=rng_, Brightness=bright, Zone=zone,
           Power=power, Shadows=shadows, Flicker=flicker)

# ================================================================== statics
U_ = FP.PAL.u
def shade(col, v, up=.05, n=None):
    return lambda f: [(U_(col), clamp(v + up * f.normal.y + (0 if n is None else (nz(l.vert.co.x, l.vert.co.y, l.vert.co.z, n[0], n[1]) - .5) * n[2]), .04, .96)) for l in f.loops]
MBS = {}
def mb(name):
    if name not in MBS: MBS[name] = MB()
    return MBS[name]
def bx(m, size, c, col, v, up=.05, n=None, kill_down=True):
    g = FP.box(size, 0); FP.at(g, c)
    if kill_down and c[1] - size[1] / 2 < .05:
        g.normal_update(); bmesh.ops.delete(g, geom=[f for f in g.faces if f.normal.y < -.9], context='FACES')
    m.add(g, shade(col, v, up, n))
def qd(m, w, h, axis, off, a, b, col, v, flip=False):
    m.add(FP.quad(w, h, axis, off, a, b, flip), shade(col, v, 0))

def wall(m, ax, at_, a, b, h, ops=(), out=1, ext=('wall', .5), inn=('wall', .62), t=1.0, y0=0.0, trim=True):
    """wall run along X (ax 'z': constant z = at_) or along Z (ax 'x': constant x = at_) from a to b, height h, with cut
    openings ops = [(centre, width, oy0, oy1)]. out = +1/-1: which side is outside (exterior skin). Two half skins so the
    inside and outside read as different finishes; a skirting band inside, a plinth band outside."""
    ops = sorted([(c - w / 2, c + w / 2, oy0, oy1) for c, w, oy0, oy1 in ops])
    def blk(a0, a1, ya, yb):
        if a1 - a0 < .05 or yb - ya < .05: return
        size = (a1 - a0, yb - ya, t) if ax == 'z' else (t, yb - ya, a1 - a0)       # exact box collider (navmesh-tight)
        c = ((a0 + a1) / 2, y0 + 0 + (ya + yb) / 2 - y0, at_) if ax == 'z' else (at_, (ya + yb) / 2, (a0 + a1) / 2)
        COLL.append((c, size))
        for side, (col, v) in ((out, ext), (-out, inn)):
            off = at_ + side * t / 4
            size = (a1 - a0, yb - ya, t / 2) if ax == 'z' else (t / 2, yb - ya, a1 - a0)
            c = ((a0 + a1) / 2, (ya + yb) / 2, off) if ax == 'z' else (off, (ya + yb) / 2, (a0 + a1) / 2)
            bx(m, size, c, col, v, .03, (14, 3, .08))
    cur = a
    for o0, o1, oy0, oy1 in ops:
        blk(cur, o0, y0, h); blk(o0, o1, y0, oy0); blk(o0, o1, oy1, h); cur = o1
    blk(cur, b, y0, h)
    if trim:
        segs = []; cur = a
        for o0, o1, oy0, oy1 in ops:
            segs.append((cur, o0, oy0 > .5)); cur = o1
        segs.append((cur, b, True))
        for s0, s1, _ in segs:
            if s1 - s0 < .2: continue
            for side, col, v, hh in ((-out, 'rubber', .3, .5), (out, 'concrete', .45, 1.2)):
                off = at_ + side * (t / 2 + .04)
                size = (s1 - s0, hh, .08) if ax == 'z' else (.08, hh, s1 - s0)
                c = ((s0 + s1) / 2, hh / 2, off) if ax == 'z' else (off, hh / 2, (s0 + s1) / 2)
                bx(m, size, c, col, v, .02)
        for o0, o1, oy0, oy1 in ops:          # opening reveals (jamb faces darker = depth)
            pass

WIN = lambda c: (c, 6.0, 3.0, 9.0)            # plank-window socket (contract: 6 wide, sill 3, head 9)
DOOR = lambda c, h=9.0: (c, 8.0, 0.0, h)      # 8-wide doorway (>= 7 clear between the frames)

def floor_rect(m, x0, x1, z0, z1, col, v, y=.02, n=(10, 5, .07)):
    g = FP.box((x1 - x0, .04, z1 - z0), 0); FP.at(g, ((x0 + x1) / 2, y - .02, (z0 + z1) / 2))
    g.normal_update(); bmesh.ops.delete(g, geom=[f for f in g.faces if f.normal.y < .9], context='FACES')
    m.add(g, shade(col, v, 0, n))
def tiles(m, x0, x1, z0, z1, s, colA, colB, y=.05, jitter=0.0, seed=1, origin=None):
    # checker on a grid anchored at `origin` (default: the rect's corner), clipped to the rect: edge cells are cut,
    # never dropped (a dropped column left plain strips along walls), and two calls with one origin line up
    rng = random.Random(seed); ox, oz = origin or (x0, z0)
    for i in range(math.floor((x0 - ox) / s + 1e-6), math.ceil((x1 - ox) / s - 1e-6)):
        for j in range(math.floor((z0 - oz) / s + 1e-6), math.ceil((z1 - oz) / s - 1e-6)):
            if (i + j) % 2: continue
            a0, a1 = max(x0, ox + i * s), min(x1, ox + (i + 1) * s); b0, b1 = max(z0, oz + j * s), min(z1, oz + (j + 1) * s)
            if a1 - a0 < .05 or b1 - b0 < .05: continue
            col, v = colB
            qd(m, a1 - a0, b1 - b0, 'y', y, (a0 + a1) / 2, (b0 + b1) / 2, col, v + rng.uniform(-jitter, jitter))
def slab(m, x0, x1, z0, z1, y, t, col, v, down=True):
    bx(m, (x1 - x0, t, z1 - z0), ((x0 + x1) / 2, y + t / 2, (z0 + z1) / 2), col, v, .05, (20, 7, .06), kill_down=False)

# ================================================================== layout constants
SHOP = (-25, 25, 8, 48); SH_H = 14.0; SH_CEIL = 11.0
GAR = (-62, -25, -12, 30); GA_H = 16.0
DIN = (40, 80, -40, -6); DI_H = 13.0
WASH = (33, 47, 6, 50); WA_H = 13.0          # shifted east 2: the alley beside the shop is 7 wide
LAUN = (84, 106, -40, -16)
MOT_N = (106, 140, -40, -16); MOT_E = (140, 164, -40, 44); MO_L = 10.0
POOL = (96, 124, 2, 26)
DRIVE = (60, 164, 50, 118)
ROAD = (-100, 175, -68, -46)                     # west end under the semi wreck (F3)

def ground():
    g = mb('Ground'); lines = mb('Ground_Lines')
    # road + verges + sidewalk
    slab(g, ROAD[0], ROAD[1], ROAD[2] + 4, ROAD[3], -.4, .4, 'asphalt', .56); slab(g, ROAD[0], ROAD[1], ROAD[2], ROAD[2] + 4, -.3, .3, 'concrete', .5)   # gravel shoulder (grey, reads at night)
    for x0, x1 in ((-260, ROAD[0]), (ROAD[1], 340)):                       # the highway runs on past the map (outskirts)
        slab(g, x0, x1, ROAD[2] + 4, ROAD[3], -.4, .4, 'asphalt', .56); slab(g, x0, x1, ROAD[2], ROAD[2] + 4, -.3, .3, 'concrete', .5); slab(g, x0, x1, -74, ROAD[2], -.3, .3, 'dirt', .35)   # + shoulder
        for x in range(int(x0) + 4, int(x1), 14): qd(lines, 7, .5, 'y', .03, x, -57, 'yellow', .45)
    for x in range(int(ROAD[0]) + 4, int(ROAD[1]), 14): qd(lines, 7, .5, 'y', .03, x, -57, 'yellow', .55)
    for z in (-62.5, -47.5): qd(lines, ROAD[1] - ROAD[0], .4, 'y', .03, (ROAD[0] + ROAD[1]) / 2, z, 'cream', .7)
    bx(g, (ROAD[1] - ROAD[0], .5, .8), ((ROAD[0] + ROAD[1]) / 2, .1, -45.6), 'concrete', .62)
    slab(g, ROAD[0], ROAD[1], -96, -68, -.3, .3, 'concrete', .5)                         # tree-line verge (same grey gravel as the shoulder)
    # forecourt apron (concrete slabs with joints), lots (asphalt)
    slab(g, -28, 36, -45.2, 8, -.2, .2, 'concrete', .52)
    for x in range(-28, 37, 8): qd(lines, .12, 53, 'y', .03, x, -18.6, 'concrete', .32)
    for z in range(-45, 8, 8): qd(lines, 64, .12, 'y', .03, 4, z, 'concrete', .32)
    slab(g, -70, -28, -45.2, 70, -.2, .2, 'asphalt', .55)          # west lot (garage apron + back-west lot)
    for a in ((36, 175, -45.2, POOL[2]), (36, 175, POOL[3], 50), (36, POOL[0], POOL[2], POOL[3]), (POOL[1], 175, POOL[2], POOL[3])):
        slab(g, *a, -.2, .2, 'asphalt', .55)                       # east lots, open over the drained pool
    slab(g, -28, 60, 48, 70, -.2, .2, 'asphalt', .5)               # back lot
    for xc in (-1, 29): slab(g, xc - 5.6, xc + 5.6, 70, 71.8, -.6, .6, 'asphalt', .5)   # aprons under the Window_5_1/5_2 barricade feet (terrain falls away past z 70)
    slab(g, 25, 38, 6, 50, -.2, .2, 'concrete', .45)               # alley + tunnel west strip (no gaps under walkable floor)
    slab(g, -28, 25, 8, 48, -.2, .2, 'concrete', .4)               # under the shop floor
    slab(g, 45, 175, 50, 130, -.2, .2, 'asphalt', .5)              # drive-in car park: flat asphalt (lines + wheel stops are props)
    for k in range(4): qd(lines, .4, 9, 'y', .03, -60 + k * 6, -30, 'cream', .7)
    for k in range(6): qd(lines, .4, 10, 'y', .01, 88 + k * 10, -52.5 + 4, 'cream', .6) if False else None
    for x in range(-70, -28, 9): qd(lines, .4, 12, 'y', .03, x, 40, 'cream', .55)
    for k in (5, 6): pass

def buildings():
    w = mb('Walls'); r = mb('Roofs'); fl = mb('Floors')
    x0, x1, z0, z1 = SHOP
    # ---- Shop (Z1): front faces the forecourt (north)
    wall(w, 'z', z0, x0 - .5, x1 + .5, SH_H, [WIN(-16), (-8, 5.0, 2.5, 9.0), DOOR(0), (8, 5.0, 2.5, 9.0), WIN(16)], out=-1)
    wall(w, 'z', z1, x0 - .5, x1 + .5, SH_H, [DOOR(17)], out=1)
    wall(w, 'x', x0, z0, z1, SH_H, [DOOR(20), WIN(42)], out=-1, ext=('wall', .45), inn=('wall', .62))
    wall(w, 'x', x1, z0, z1, SH_H, [WIN(36)], out=1)
    tiles(fl, x0 + .5, x1 - .5, z0 + .5, z1 - .5, 2.0, None, ('tile', .5), jitter=.06)
    floor_rect(fl, x0 + .5, x1 - .5, z0 + .5, z1 - .5, 'tile', .62, .02)
    slab(r, x0 - .45, x1 + 1, z0 - 1, z1 + 1, SH_H, 1.0, 'concrete', .35)        # west edge ends inside the shared wall (garage-side face x -25.5)
    slab(r, x0 + .5, x1 - .5, z0 + .5, z1 - .5, SH_CEIL + 1.4, .2, 'steel', .4)                      # plenum deck over the drop ceiling
    bx(r, (x1 - x0 + 1.65, 2.6, .6), (.375, SH_H - .2, z0 - 1.2), 'cream', .7)              # parapet / sign band
    qd(r, 26, 1.6, 'z', z0 - 1.52, 0, SH_H - .2, 'red', .5)                                 # blank sign face
    # ---- Garage (Z2): shares the shop's west wall (z 8..30); bays face the forecourt apron (north)
    gx0, gx1, gz0, gz1 = GAR
    wall(w, 'z', gz0, gx0 - .5, gx1 + .5, GA_H, [(-52, 12.4, 0, 11.2), (-36, 12.4, 0, 11.2)], out=-1, ext=('steel', .5), inn=('steel', .58))
    wall(w, 'z', gz1, gx0 - .5, gx1 + .5, GA_H, [], out=1, ext=('steel', .5), inn=('steel', .58))
    wall(w, 'x', gx0, gz0, gz1, GA_H, [WIN(0), WIN(20)], out=-1, ext=('steel', .5), inn=('steel', .58))
    wall(w, 'x', gx1, gz0, z0 - .5, GA_H, [], out=1, ext=('steel', .5), inn=('steel', .58))
    bx(w, (1.0, GA_H - SH_H, gz1 - z0), (x0, SH_H + (GA_H - SH_H) / 2, (z0 + gz1) / 2), 'steel', .45)
    floor_rect(fl, gx0 + .5, gx1 - .5, gz0 + .5, gz1 - .5, 'concrete', .55, .02, (6, 9, .12))
    for xb in (-52, -36):
        for s in (-1, 1): qd(fl, .3, 22, 'y', .04, xb + s * 6.5, 6, 'yellow', .55)
    slab(r, gx0 - 1, gx1 + .5, gz0 - 1, gz1 + 1, GA_H, 1.0, 'steel', .35)
    slab(r, gx0 + .5, gx1 - .5, gz0 + .5, gz1 - .5, GA_H - 1.4, .25, 'concrete', .5)                       # ceiling deck
    for x in range(int(gx0) + 4, int(gx1), 6): bx(r, (.5, .9, gz1 - gz0 - 1), (x, GA_H - 1.85, (gz0 + gz1) / 2), 'steel', .45, kill_down=False)   # roof joists
    # ---- Diner (Z4)
    dx0, dx1, dz0, dz1 = DIN
    wall(w, 'x', dx0, dz0, dz1, DI_H, [DOOR(-24)], out=-1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'z', dz0, dx0 - .5, dx1 + .5, DI_H, [WIN(52), WIN(68)], out=-1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'x', dx1, dz0, dz1, DI_H, [DOOR(-30)], out=1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'z', dz1, dx0 - .5, dx1 + .5, DI_H, [WIN(44.5), (74, 4.0, 4.0, 8.0)], out=1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'x', 68, -18, dz1, DI_H, [DOOR(-12, 7.5)], out=-1, ext=('wall', .5), inn=('wall', .5))           # storeroom
    wall(w, 'z', -18, 68, dx1, DI_H, [], out=-1, ext=('wall', .5), inn=('wall', .5))
    tiles(fl, dx0 + .5, dx1 - .5, dz0 + .5, -18.5, 2.0, None, ('rubber', .3), origin=(dx0 + .5, dz0 + .5))   # dining room, wall to wall
    tiles(fl, dx0 + .5, 67.5, -18.5, dz1 - .5, 2.0, None, ('rubber', .3), origin=(dx0 + .5, dz0 + .5))   # counter side (storeroom x 68+ has its own floor)
    floor_rect(fl, dx0 + .5, dx1 - .5, dz0 + .5, dz1 - .5, 'cream', .8, .02)
    slab(r, dx0 - 1.5, dx1 + 1.5, dz0 - 1.5, dz1 + 1.5, DI_H, 1.0, 'steel', .4)
    slab(r, dx0 + .5, dx1 - .5, dz0 + .5, dz1 - .5, DI_H - .8, .2, 'cream', .62)                          # diner ceiling
    for zz in (dz0 - 1.6, dz1 + 1.6): bx(r, (dx1 - dx0 + 3.2, 1.2, .5), ((dx0 + dx1) / 2, DI_H + .4, zz), 'steel', .75)  # chrome roof edge
    bx(r, (.5, 1.2, dz1 - dz0 + 3.2), (dx0 - 1.6, DI_H + .4, (dz0 + dz1) / 2), 'steel', .75)
    bx(w, (dx1 - dx0 + 1, .8, .2), ((dx0 + dx1) / 2, 10.3, dz0 - .6), 'red', .5)           # red band (road face), clear of the door frames
    bx(w, (.2, .8, dz1 - dz0 + 1), (dx0 - .6, 10.3, (dz0 + dz1) / 2), 'red', .5)
    # ---- Car wash tunnel (Z5): entry door north (forecourt), exit west near the south end into the alley
    wx0, wx1, wz0, wz1 = WASH
    wall(w, 'z', wz0, wx0 - .5, wx1 + .5, WA_H, [DOOR(40)], out=-1, ext=('concrete', .55), inn=('blue', .45))
    wall(w, 'z', wz1, wx0 - .5, wx1 + .5, WA_H, [], out=1, ext=('concrete', .55), inn=('blue', .45))
    wall(w, 'x', wx0, wz0, wz1, WA_H, [DOOR(45)], out=-1, ext=('concrete', .55), inn=('blue', .45))
    wall(w, 'x', wx1, wz0, wz1, WA_H, [], out=1, ext=('concrete', .55), inn=('blue', .45))
    floor_rect(fl, wx0 + .5, wx1 - .5, wz0 + .5, wz1 - .5, 'concrete', .3, .02, (4, 3, .12))
    slab(r, wx0 - 1, wx1 + 1, wz0 - 1, wz1 + 1, WA_H, 1.0, 'concrete', .4)
    bx(r, (wx1 - wx0 + 2.4, 3.0, .6), ((wx0 + wx1) / 2, WA_H + 1.0, wz0 - 1.2), 'blue', .5)
    for xw, sg, runs in ((wx0 + .5, 1, ((wz0 + .5, 40.8), (49.2, wz1 - .5))), (wx1 - .5, -1, ((wz0 + .5, wz1 - .5),))):
        for a0, a1 in runs:                                # wainscot: tiled band 0..4, steel bump rail on top, dirt line at the foot
            bx(w, (.1, 4.0, a1 - a0), (xw + sg * .05, 2.0, (a0 + a1) / 2), 'tile', .55, .0, (2, 2, .1), kill_down=False)
            bx(w, (.22, .3, a1 - a0), (xw + sg * .11, 4.1, (a0 + a1) / 2), 'steel', .6, .03, kill_down=False)
            bx(w, (.12, .35, a1 - a0), (xw + sg * .06, .17, (a0 + a1) / 2), 'dirt', .35, .0, kill_down=False)
    zw, a0, a1 = wz1 - .5, wx0 + .6, wx1 - .6                  # north (back) wall: the same band, so all three walls match
    bx(w, (a1 - a0, 4.0, .1), ((a0 + a1) / 2, 2.0, zw - .05), 'tile', .55, .0, (2, 2, .1), kill_down=False)
    bx(w, (a1 - a0, .3, .22), ((a0 + a1) / 2, 4.1, zw - .11), 'steel', .6, .03, kill_down=False)
    bx(w, (a1 - a0, .35, .12), ((a0 + a1) / 2, .17, zw - .06), 'dirt', .35, .0, kill_down=False)
    for z in range(int(wz0) + 4, int(wz1) - 2, 8):        # wall strip lights (glow), both sides
        for s in (-1, 1):
            g = FP.box((.12, .25, 5.0), 0); FP.at(g, ((wx0 + .6) if s < 0 else (wx1 - .6), 10.5, z)); mb('Glow_wash').add(g, lambda f: [(U_('white'), .5)] * len(f.loops))
    # ---- Laundromat (Z6, ground-floor end room) + breezeway to the diner
    lx0, lx1, lz0, lz1 = LAUN
    wall(w, 'x', lx0, lz0, lz1, MO_L, [DOOR(-30)], out=-1, ext=('cream', .6), inn=('teal', .6))
    wall(w, 'z', lz0, lx0 - .5, lx1, MO_L, [WIN(90), WIN(100)], out=-1, ext=('cream', .6), inn=('teal', .6))
    wall(w, 'z', lz1, lx0 - .5, lx1, MO_L, [DOOR(95), (102.6, 4.6, 3.0, 8.5)], out=1, ext=('cream', .6), inn=('teal', .6))
    wall(w, 'x', lx1, lz0, lz1, MO_L, [], out=1, ext=('cream', .6), inn=('teal', .6))
    for zz in (-35.5, -24.5): wall(w, 'z', zz, 80.5, 83.5, 9.0, [], out=1 if zz > -30 else -1, ext=('cream', .55), inn=('cream', .55), trim=False)
    slab(r, 80, 84, -36, -24, 9.0, .6, 'steel', .4)
    floor_rect(fl, 80.5, 83.5, -35, -25, 'tile', .55, .02)
    tiles(fl, lx0 + .5, lx1 - .5, lz0 + .5, lz1 - .5, 2.0, None, ('tile', .48))
    floor_rect(fl, lx0 + .5, lx1 - .5, lz0 + .5, lz1 - .5, 'tile', .66, .02)
    bx(fl, (1.1, .12, 8), (lx0, 0, -30), 'concrete', .5, .02)                              # sill under the annex doorway (no bare asphalt)
    # ---- Motel: north wing (x 106..140) + east wing (x 140..164): 2 storeys, solid blocks with unit facades
    for (ax, ay, bx_, bz) in ((MOT_N[0], MOT_N[2], MOT_N[1], MOT_N[3]), (MOT_E[0], MOT_E[2], MOT_E[1], MOT_E[3])):
        bx(w, (bx_ - ax, 2 * MO_L, bz - ay), ((ax + bx_) / 2, MO_L, (ay + bz) / 2), 'cream', .6, .03, (14, 3, .08))
        COLL.append((((ax + bx_) / 2, MO_L, (ay + bz) / 2), (bx_ - ax, 2 * MO_L, bz - ay)))
        for k in range(1, 3): bx(w, (bx_ - ax + .3, .5, bz - ay + .3), ((ax + bx_) / 2, k * MO_L - .25, (ay + bz) / 2), 'teal', .45)
    bx(w, (lx1 - lx0 + .5, MO_L, lz1 - lz0), ((lx0 + lx1) / 2, MO_L * 1.5, (lz0 + lz1) / 2), 'cream', .6, .03, (14, 3, .08))   # upper rooms over the laundromat
    slab(r, 83.5, 165, -41, -15.5, 2 * MO_L, 1.0, 'teal', .35); slab(r, 139.5, 165, -41, 45, 2 * MO_L, 1.0, 'teal', .35)
    # galleries: north deck along z -16..-11 (x 84..140), east deck along x 135..140 (z -11..44), posts + soffit
    slab(fl, 84, 140, -16, -11, MO_L - .6, .6, 'concrete', .6); slab(fl, 135, 140, -16, 44, MO_L - .6, .6, 'concrete', .6)
    for x in [84.4] + list(range(92, 140, 12)): bx(w, (.5, MO_L - .6, .5), (x, (MO_L - .6) / 2, -11.4), 'steel', .45, kill_down=False)
    for x in [84.4] + list(range(92, 140, 12)): COLL.append(((x, (MO_L - .6) / 2, -11.4), (.5, MO_L - .6, .5)))
    for z in range(-4, 45, 12): bx(w, (.5, MO_L - .6, .5), (135.4, (MO_L - .6) / 2, z), 'steel', .45, kill_down=False)
    for z in range(-4, 45, 12): COLL.append(((135.4, (MO_L - .6) / 2, z), (.5, MO_L - .6, .5)))
    slab(r, 84, 140, -16, -10.5, 2 * MO_L - .8, .8, 'teal', .4); slab(r, 134.5, 140, -16, 44, 2 * MO_L - .8, .8, 'teal', .4)
    # ---- courtyard deck + drained pool (sloped floor from 3 deep to 8 deep, coping, tiled walls)
    px0, px1, pz0, pz1 = POOL
    deck = mb('Pool')
    for (a0, a1, b0, b1) in ((84, 140, -11, pz0), (84, 140, pz1, 46), (84, px0, pz0, pz1), (px1, 135, pz0, pz1)):
        floor_rect(deck, a0, a1, b0, b1, 'concrete', .62, .1, (5, 4, .08))
    for sx, sz, L_ in ((px0, None, pz1 - pz0), (px1, None, pz1 - pz0)):
        pass
    def dep(z): return 3.0 + 5.0 * clamp((z - pz0 - 4) / (pz1 - pz0 - 8))
    bm = bmesh.new(); vs = []
    xs = [px0, px1]; zs = [pz0 + k * (pz1 - pz0) / 8 for k in range(9)]
    grid = [[bm.verts.new((x, -dep(z), z)) for x in xs] for z in zs]
    for j in range(8): bm.faces.new((grid[j][0], grid[j][1], grid[j + 1][1], grid[j + 1][0]))
    for f in bm.faces: f.normal_update();
    for f in bm.faces:
        if f.normal.y < 0: f.normal_flip()
    deck.add(bm, shade('teal', .5, .1, (6, 2, .1)))
    for j in range(8):                                                     # side walls (quads following the slope)
        for x, s in ((px0, 1), (px1, -1)):
            b2 = bmesh.new(); za, zb = zs[j], zs[j + 1]
            vv = [b2.verts.new(p) for p in ((x, .1, za), (x, .1, zb), (x, -dep(zb), zb), (x, -dep(za), za))]
            f = b2.faces.new(vv); f.normal_update()
            if (f.normal.x > 0) != (s > 0): f.normal_flip()
            deck.add(b2, shade('cream', .62, 0))
    for z, s in ((pz0, 1), (pz1, -1)):
        b2 = bmesh.new(); vv = [b2.verts.new(p) for p in ((px0, .1, z), (px1, .1, z), (px1, -dep(z), z), (px0, -dep(z), z))]
        f = b2.faces.new(vv); f.normal_update()
        if (f.normal.z > 0) != (s > 0): f.normal_flip()
        deck.add(b2, shade('cream', .62, 0))
    for (a0, a1, b0, b1) in ((px0 - 1, px1 + 1, pz0 - 1, pz0), (px0 - 1, px1 + 1, pz1, pz1 + 1), (px0 - 1, px0, pz0, pz1), (px1, px1 + 1, pz0, pz1)):
        bx(deck, (a1 - a0, .3, b1 - b0), ((a0 + a1) / 2, .25, (b0 + b1) / 2), 'cream', .78)
    qd(deck, px1 - px0, .6, 'x', px0 + .01, (pz0 + pz1) / 2, -.5, 'blue', .5)
    for k in range(4): bx(deck, (5.0, .6, 1.2), (px0 + 3, -(k + 1) * .75 + .1, pz0 + .6 + k * 1.2), 'concrete', .66)   # shallow-end steps
    # ---- drive-in field: three humped car ramps
    ramps = mb('Ramps')
    for zc in ():
        prof = [(zc - 6, -.2), (zc - 2, 1.4), (zc + 1, 1.6), (zc + 4, -.2)]
        g = FP.prism_x([(z, y) for z, y in prof], 72, 156); ramps.add(g, shade('dirt', .48, .2, (8, 4, .08)))

# ================================================================== props + hooks
def _local(x, z, yaw, lx, lz):
    a = math.radians(yaw); return x + lx * math.cos(a) + lz * math.sin(a), z - lx * math.sin(a) + lz * math.cos(a)

def buy_door(name, x, z, yaw, cost, opens, W=8.0, H=9.0):
    """buyable door: hook + steel frame + two leaves hinged at the jambs (BuildLevel2 swings them into the zone they open)"""
    anchor(name, 'door', 'Buyables', x, 0, z, yaw, (W, H, 1), Kind='Door', Cost=cost, Label='OPEN DOOR', Opens=opens)
    place('door_frame(%g, %g)' % (W, H), x, z, yaw, 0, 'Frames', 'dframe8')
    for side, hand in ((-1, 1), (1, -1)):
        hx, hz = _local(x, z, yaw, side * (W / 2 - .36), 0)
        place('door_leaf(%g, %g, %d)' % (W / 2 - .38, H - .36, hand), hx, hz, yaw, 0, 'Buyables', 'leaf%d' % hand)

def barricade_set(x, z, yaw):
    """road closure: two sawhorse barricades end to end, four cones, barrier tape between the outer cones"""
    for k, lx in enumerate((-3.3, 3.3)):
        px, pz = _local(x, z, yaw, lx, 0); place('sawhorse(%d)' % (k + 1), px, pz, yaw + (k * 4 - 2), 0, 'Street', 'saw%d' % k)
    for k, lx in enumerate((-8.5, -7.0, 7.0, 8.5)):
        px, pz = _local(x, z, yaw, lx, -2.2 + (k % 2) * .8); place('cone(1)', px, pz, k * 37, 0, 'Street', 'cone')
    px, pz = _local(x, z, yaw, 0, -2.2); place('police_tape(16, .5)', px, pz, yaw, 0, 'Street', 'tape')

def barrier_window(name, x, z, yaw, zone, W=10.0):
    """zombie-only entry: plywood hoarding with a plank window socket (players can't pass, zombies climb in)"""
    place('barrier_wall(%g, 10, %d)' % (W, len(name)), x, z, yaw, 0, 'Barriers', 'barrier%d' % int(W))
    for sx in (-1, 1):                                    # braces: separate, collision none (players walked up them, N26)
        bx_, bz_ = _local(x, z, yaw, sx * (W / 2 - .5), 0)
        place('barrier_brace(10)', bx_, bz_, yaw, .38 if abs(bz_ + 45.6) < .9 else 0, 'Barriers', 'brace')
    anchor(name, 'window', 'Windows', x, 0, z, yaw, (6, 6, 1), Zone=zone)
    # the plywood is 0.12 thick: navmesh + physics need solid walls beside and under the 6-wide plank socket
    a = math.radians(yaw); along_x = abs(math.cos(a)) > .5; L = W / 2 - 3.3
    for lx, ln, yc, h in ((-(3.3 + L / 2), L, 5.0, 10.0), (3.3 + L / 2, L, 5.0, 10.0), (0, 6.6, 1.45, 2.9)):
        cx, cz = _local(x, z, yaw, lx, 0)
        COLL.append(((cx, yc, cz), (ln, h, 1.0) if along_x else (1.0, h, ln)))
    cx, cz = _local(x, z, yaw, 0, 0)                      # cap: nobody gets over the 10-tall hoarding (y 10..24)
    FENCE.append(((cx, 17.0, cz), (W, 14.0, 1.0) if along_x else (1.0, 14.0, W)))   # BulletPass: open air for shots

def dress():
    rng = random.Random(7)
    x0, x1, z0, z1 = SHOP
    # ---- Z1 Shop interior
    place('cooler_bank(2, 3, (1,), (0,), (1,))', -14.55, z1 - .5, 0, 0, 'Shop', 'coolerA')     # 2 doors, west edge x -17.6: Window_1_4's landing point keeps 1.8+ (box collision)                # 2 cracked, 1 smashed
    place('glass_shards(4, 1.4, 14)', -15.55, z1 - 4.6, 0, 0, 'Glass', 'shardsC')
    place('cooler_bank(4, 4, (1,), (0, 2), (1,))', -6.2, z1 - .5, 0, 0, 'Shop', 'coolerB')                # 2 cracked, 1 smashed
    place('glass_shards(5, 1.4, 14)', -7.45, z1 - 4.6, 0, 0, 'Glass', 'shardsC')
    place('gondola(2, 5.2, True, 1, True, .62)', -17, 31, 90, 0, 'Shop', 'gondA')
    place('gondola(2, 5.2, True, 2, True, .6)', -7, 31, 90, 0, 'Shop', 'gondB')
    place('checkout()', 15.5, 19.5, E_, 0, 'Shop')
    place('cig_wall()', x1 - .5, 19.5, W_, 0, 'Shop')
    place('coffee_station()', 2.4, z1 - .5, 0, 0, 'Shop')                                 # leaves x 5.5..11.5 clear for the Hornet board
    # (slush machine removed: a countertop machine with no free counter read as dropped on the floor)
    place('news_rack()', x0 + 1.2, 12.5, E_, 0, 'Shop')
    for k, x in enumerate((-8, 8)): place('boarded_glass(5, 6.5, %d)' % (k + 1), x, z0, 0, 2.5, 'Shop', 'bglass%d' % k)
    place('gondola(2, 5.2, False, 5, False, .66)', x1 - .6, 44.2, W_, 0, 'Shop', 'gondW1')
    place('gondola(2, 5.2, False, 6, False, .62)', x0 + .6, 33.5, E_, 0, 'Shop', 'gondW2')
    place('shipper_display(1)', -13, 19.5, 15, 0, 'Shop')
    for x in (-17, -7): place('aisle_sign()', x, 31, 90, SH_CEIL, 'ShopCeil', 'asign')
    place('convex_mirror()', -24.45, 8.52, yaw_of(1, 1), SH_CEIL - .4, 'Shop')                  # plates flush in the corner (walls x -24.47, z 8.5)
    for k, (x, z, yw) in enumerate(((-21.5, z0 + .45, 180), (21.8, z0 + .45, 180), (x0 + .45, 13.8, E_), (x1 - .45, 27.5, W_), (23.0, z1 - .45, 0))):
        if k == 3: continue                                                              # east wall patch is the Coachgun board's (seen from spawn)
        place('poster(2.6, 3.6, %d)' % (k + 1), x, z, yw, 4.2 if k < 4 else 5.8, 'Shop', 'poster%d' % k)   # k=4 clears the wall gondola
    place('ice_chest()', -8.0, z0 - 2.0, 0, 0, 'Shop')
    for i, x in enumerate(range(-21, 25, 8)):
        for j, z in enumerate(range(12, 48, 8)):
            k = i * 10 + j
            miss = (1,) if k in (12, 31) else (); drop = (2,) if k in (22,) else ()
            place('ceiling_grid(8, 8, %s, %s)' % (miss, drop), x, z, 0, SH_CEIL, 'ShopCeil', 'ceil%d%d' % (len(miss), len(drop)))
    for (x, z, dead, hang) in ((-17, 16, 0, 0), (-1, 16, 0, 0), (15, 32, 0, 0), (-17, 40, 1, 0), (-1, 40, 0, 1), (15, 16, 0, 0), (-1, 28, 0, 0), (-17, 28, 1, 0)):
        place('troffer(%s, %s)' % (bool(dead), bool(hang)), x, z, 0, SH_CEIL - .02, 'ShopCeil')
    light('ShopTube1', -1, 10.2, 16, 'tube', 16, .7, 1); light('ShopTube2', 15, 10.2, 30, 'tube', 14, .6, 1)
    light('ShopTube3', -1, 10.2, 40, 'tube', 14, .5, 1, flicker=True); light('DrinksFridge', -12, 6, 44, 'cooler', 12, .5, 1)
    # Z1 hooks
    anchor('PlayerSpawn', 'spawn', 'Spawn', 0, 0, 26, yaw_of(-.45, 1), (6, 1, 6))
    anchor('Zone1_Shop', 'zone', 'Zones', 0, 7, 28, 0, (50, 14, 40), Zone=1, Open=True)
    for n, (x, z, out) in enumerate(((-16, z0, N_), (16, z0, N_), (x1, 36, E_), (x0, 42, W_)), 1):
        anchor('Window_1_%d' % n, 'window', 'Windows', x, 0, z, out, (6, 6, 1), Zone=1)
        place('window_frame(6, 6, "shop")', x, z, out, 3.0, 'Frames', 'wfshop')
    # ---- Z2 Garage
    gx0, gx1, gz0, gz1 = GAR
    place('lift_2post(True, "teal")', -36, 6, 0, 0, 'Garage')
    place('rollup_door(12.4, 11.2, 0.0)', -52, gz0, N_ if False else 0, 0, 'Garage', 'rollC')
    place('workbench(7, 2)', gx0 + 1.5, -7.9, W_ + 180, 0, 'Garage')                     # ends short of Window_2_1
    place('tool_chest2(1)', -56, gz1 - 1.6, S_ + 180, 0, 'Garage'); place('tool_chest2(2)', -47.5, gz1 - 2.2, S_ + 180, 0, 'Garage')
    place('tire_stack(4, 3)', -29, 27, 0, 0, 'Garage'); place('tire_stack(3, 5)', -32.4, 27.5, 0, 0, 'Garage')
    place('compressor()', -26.9, -6, 90, 0, 'Garage')
    place('clipboard(1)', gx0 + .55, 14, E_, 5.0, 'Garage')
    place('flyer_cluster(2, 4)', gx1 - .48, 3, W_, 3.6, 'Garage', 'fly2')
    place('gondola(2, 5.2, False, 9, False, .55)', -40, gz1 - .6, 0, 0, 'Garage', 'gondG')
    for k in range(int((gx1 - gx0) / 1.5)):          # corrugated cladding ribs on the inside faces (N + S)
        for zz, sd in ((gz0 + .55, 1), (gz1 - .55, -1)):
            x = gx0 + .8 + k * 1.5
            if zz < 0 and any(abs(x - c) < 6.5 for c in (-52, -36)): continue
            qd(mb('GarageRibs'), .18, GA_H - 1.4, 'z', zz + sd * .01, x, (GA_H + 1.0) / 2, 'steel', .28, flip=sd > 0)
    place('oil_drum("blue", 1)', -59.5, 26.5, 0, 0, 'Garage'); place('oil_drum("red", 2)', -57.4, 26.5, 0, 0, 'Garage')
    for x, z, key in ((-36, 6, 'tube'), (-52, 8, 'tube'), (-44, 22, 'amber')): place('shop_light(8, "%s")' % key, x, z, 90, GA_H - .2, 'Garage', 'slt_' + key)
    light('GarageWorkLamp', -36, 12.6, 6, 'tube', 20, 1.0, 2, shadows=True); light('GarageFill', -52, 12.8, 8, 'tube', 14, .6, 2, flicker=True)
    light('DropLight', -31, 5, 9, 'amber', 10, .7, 2)
    anchor('Zone2_Garage', 'zone', 'Zones', (gx0 + gx1) / 2, 8, (gz0 + gz1) / 2, 0, (gx1 - gx0, 16, gz1 - gz0), Zone=2, Open=False)
    buy_door('Door_Garage', x0, 20, W_, 750, 2)
    anchor('Shutter_Garage', 'door', 'Buyables', -36, 0, gz0, N_, (12.4, 11.2, 1), Kind='Door', Cost=1000, Label='RAISE SHUTTER', Opens=3)
    place('rollup_door(12.4, 11.2, 0.0)', -36, gz0, 0, 0, 'Buyables', 'rollC')
    for n, z in enumerate((0, 20), 1):
        anchor('Window_2_%d' % n, 'window', 'Windows', gx0, 0, z, W_, (6, 6, 1), Zone=2)
        place('window_frame(6, 6, "garage")', gx0, z, W_, 3.0, 'Frames', 'wfgar')
    # ---- Z3 Forecourt: canopy, 4 islands x 2 dispensers, pylon, street lights, wrecks
    place('canopy(42, 26, 16, ((-10, -5), (10, -5), (-10, 5), (10, 5)))', 3, -21, 0, 0, 'Forecourt', 'canopy')
    for (ix, iz) in ((-7, -26), (13, -26), (-7, -16), (13, -16)):
        place('pump_island_full(16, 1)', ix, iz, 0, 0, 'Forecourt', 'pumps')
    place('price_pylon()', -22, -42, 20, 0, 'Forecourt')
    for x in (-40, 10, 44): place('street_light(6)', x, -44.5, 0, 0, 'Street', 'slight')                    # arm over the road (user 2026-12-02: 180 faced the forecourt)
    for x in (110, 150): place('street_light(6)', x, -46.6, 0, 0, 'Street', 'slight')                   # arm over the road (180 hit the motel roof)
    place('semi_wreck(2)', -92, -57, 70, -.3, 'Street'); barricade_set(-45, -49, 0)   # semi: tyres sunk, no corner over the verge dip
    place('car("sedan","blue",11,1,1)', -40, -63, 75, 0, 'Street', 'carA')
    place('car("wagon","cream",12,1,1)', 63.5, -58, -100, 0, 'Street', 'carB'); barricade_set(100, -57, 90)
    place('car("pickup","red",13,2,1)', -12, -60, 98, 0, 'Street', 'carC')
    place('car("sedan","teal",14,1)', 28.5, -37, -20, .16, 'Forecourt', 'carD')
    place('trash_bags(1, 4)', -21.5, 4, 0, .18, 'Forecourt', 'bags')
    taken = [(px, -70) for px in (-50, 30, 105, 160)]
    for k, x in enumerate(range(-76, 176, 13)):
        for zz in (-74, -84, -92):
            px_, pz_ = x + rng.uniform(-4, 4), zz + rng.uniform(-3, 3)
            if any((px_ - a) ** 2 + (pz_ - b) ** 2 < 100 for a, b in taken): continue   # canopies ~13 wide (I15)
            taken.append((px_, pz_))
            if rng.random() < .5:
                if zz == -74: place('pine(%d, %d)' % (k % 4, 22 + (k * 7 + int(zz)) % 9), px_, pz_, rng.uniform(0, 360), 0, 'Trees', 'pine%d' % (k % 4))   # front row real
                else: place('pine_card(%d, %d)' % (k % 5, 22 + k % 9), px_, pz_, yaw_of(-px_ + 50, 0) * 0 + rng.uniform(-20, 20), 0, 'Trees', 'pcard%d' % (k % 5))
    for x in (-50, 30, 105, 160): place('power_pole(1)', x, -70, 0, 0, 'Street', 'pole')
    for k, x in enumerate(range(-66, 172, 7)):                                                       # undergrowth row on the verge
        if all(abs(x - px) > 3 for px in (-50, 30, 105, 160)): place('bush(%d)' % (k % 4), x + rng.uniform(-1.5, 1.5), -72.5 + rng.uniform(-1, 1), rng.uniform(0, 360), 0, 'Trees', 'bush%d' % (k % 4))
    light('CanopyLight1', -5, 15, -21, 'sodium', 16, .9, 3, shadows=True); light('CanopyLight2', 11, 15, -21, 'sodium', 16, .8, 3)
    light('StreetLight1', 10, 21.5, -51, 'sodium', 16, .5, 3); light('RoadLamp1', -45, 4, -49, 'sodium', 12, .6, 3); light('RoadLamp2', 100, 4, -57, 'sodium', 12, .5, 3); light('StreetLight2', -40, 21.5, -51, 'sodium', 14, .4, 3)
    anchor('Zone3_Forecourt', 'zone', 'Zones', -15, 8, -28, 0, (102, 16, 46), Zone=3, Open=False)
    anchor('Debris_Forecourt', 'debris', 'Buyables', 0, 0, z0, N_, (8, 9, 2), Kind='Debris', Cost=1000, Label='CLEAR DEBRIS', Opens=3)
    place('debris_pile(1, 8.5)', 0, z0 - 2.0, 0, 0, 'Buyables', 'debA')
    place('door_frame(8, 9)', 0, z0, 0, 0, 'Frames', 'dframe8')
    anchor('BoxSpot', 'box', 'Buyables', 3, 0, -21, E_, (5, 3, 2.5))
    for n, (x, z, yw) in enumerate(((6, -64, S_), (40, -64, S_)), 1):            # inside the tree-line zombie wall
        anchor('GroundSpawn_3_%d' % n, 'zspawn', 'Spawns', x, 0, z, yw, (2, 2, 2), Zone=3)
    barrier_window('Window_3_1', -62, -56.6, W_, 3, 23); barrier_window('Window_3_2', 80, -56.6, E_, 3, 23)
    # zombie-proof edges round the road zone so the plank windows are the ONLY zombie way in (N9): tree line south,
    # garage-apron west line, diner corner east. Colliders block everyone; players are held by the borders anyway.
    for c, sz in (((9, 12, -69.3), (144, 24, 2)), ((-62, 12, -28.6), (2, 24, 34.4)), ((80, 12, -42.6), (2, 24, 6.4))): FENCE.append((c, sz))   # BulletPass: shots fly through
    for z in (-40.2, -30.2, -20.2): place('chainlink(10, 7)', -62, z, 90, 0, 'Street', 'cl10')            # visible fence on the x -62 zombie wall
    place('chainlink(5, 7)', 80.3, -42.45, 90, 0, 'Street', 'cl5e')                                   # visible fence: east road end, barrier to the diner corner
    place('chainlink(3.3, 7)', -62, -13.75, 90, 0, 'Street', 'cl3w')                                    # ends at the garage corner (z -12)
    # ---- Z4 Diner
    dx0, dx1, dz0, dz1 = DIN
    place('diner_counter(15, 3)', 52.5, -16, 180, 0, 'Diner')                                # ends at x 60: the way to the power room is 7.5 wide
    place('backbar(14, 4)', 57.5, dz1 - .5, 0, 0, 'Diner')
    for x in (45.5, 58.5): place('booth(1)', x, -34.8, 0, 0, 'Diner', 'booth')        # off the Window_4_1 / 4_2 spans (zombies land there)        # x 75 blocked the motel door by the Grinder
    place('jukebox()', dx1 - 2.15, -37.0, W_, 0, 'Diner')                               # its back reached 0.7 into the wall
    for x in (46.5, 52.5, 58.5): place('pendant()', x, -16, 0, DI_H - .1, 'Diner', 'pend')
    for x in (45.5, 58.5): place('pendant()', x, -35.5, 0, DI_H - .1, 'Diner', 'pend')
    place('neon_owl(1.2)', 60, dz0 - 1.2, 0, DI_H + .9, 'Diner')
    place('power_box()', dx1 - .5, -11.7, W_, 0, 'Diner')
    lx_, lz_ = _local(dx1 - .5, -11.7, W_, 1.9, -.95); place('power_lever()', lx_, lz_, W_, 4.5, 'Power')
    place('fuse_glow()', dx1 - .5, -11.7, W_, 0, 'PowerGlow')                                               # lights up with power   # pulled DOWN by Unlocks
    for k in range(3): place('tire_stack(1, %d)' % (k + 9), 72 + k * 2.6, -8.5, 0, 0, 'Diner', 'tire1') if False else None
    place('oil_drum("teal", 3)', 69.6, -16.3, 0, 0, 'Diner'); place('steel_shelving(6, 7, 3)', 74.3, -16.4, 180, 0, 'Diner')
    place('cable_spool(1)', 75.8, -8.4, 70, 0, 'Diner')
    place('flyer_cluster(3, 3)', 77.6, -6.48, 0, 3.5, 'Diner', 'fly3')           # on wall, clear of the pane
    light('DinerPendant1', 55, 9.8, -16, 'amber', 14, .7, 4, power=True, shadows=True); light('DinerPendant2', 60, 9.8, -35, 'amber', 14, .6, 4, power=True)
    light('DinerEmergency', 74, 11, -12, 'emerg', 10, .6, 4); light('Storeroom', dx1 - 1.2, 8.4, -11.7 - 4.0, 'tube', 12, .7, 4, power=True); light('NeonOwlSign', 60, 18, -44, 'neon', 16, .8, 4, power=True)
    anchor('Zone4_Diner', 'zone', 'Zones', 60, 6.5, -23, 0, (40, 13, 34), Zone=4, Open=False)
    buy_door('Door_Diner', dx0, -24, W_, 1250, 4)
    anchor('PowerSwitch', 'power', 'Buyables', dx1 - 1.2, 4.4, -12, W_, (1.5, 2.5, 1))
    for n, (x, z, out) in enumerate(((52, dz0, N_), (68, dz0, N_), (44.5, dz1, S_)), 1):
        anchor('Window_4_%d' % n, 'window', 'Windows', x, 0, z, out, (6, 6, 1), Zone=4)
        place('window_frame(6, 6, "diner")', x, z, out, 3.0, 'Frames', 'wfdin')
    # ---- Z5 Car wash + alley + back lot
    wx0, wx1, wz0, wz1 = WASH
    for z, kind in ((11, 'spray'), (18, 'brush'), (25, 'mitter'), (31.5, 'brush'), (37.5, 'dryer')):   # exit z 41..49 kept clear
        place('wash_arch("%s", 12.0, 12.4)' % kind, 40, z, 0, 0, 'CarWash', 'arch_' + kind)
    place('conveyor_rail(40)', 40, 28, 0, 0, 'CarWash')
    place('car("wagon","blue",15,1)', 50, 22, 10, 0, 'Lane', 'carE') if False else None
    place('chainlink(7, 7)', 29, 7.5, 0, 0, 'Lane', 'cl7'); place('jersey_barrier(6)', 29, 6.2, 0, 0, 'Lane', 'jer6')
    for k in range(9):
        if k in (2, 5): continue                    # zombie gaps (player-only border below)
        place('chainlink(10, 7)', -21 + k * 10, 70, 0, 0, 'BackLot', 'cl10')
    place('chainlink(13.2, 7)', 54.35, 50, 0, 0, 'BackLot', 'cl132')                     # back lot / service lane
    for x in (52.5, 62.5, 72.5): place('chainlink(10, 7)', x, -3, 0, 0, 'Lane', 'cl10')            # forecourt / service lane
    place('chainlink(6.5, 7)', 80.75, -3, 0, 0, 'Lane', 'cl65')
    place('chainlink(11.5, 7)', 47.6, .25, 90, 0, 'Lane', 'cl115')                                        # closes the diner squeeze (G5)
    place('chainlink(10, 7)', -26, 53, 90, 0, 'BackLot', 'cl10'); place('chainlink(12, 7)', -26, 64, 90, 0, 'BackLot', 'cl12')   # runs into the NW corner (z 70)
    place('dumpster("teal")', -10, 64, 180, 0, 'BackLot'); place('dumpster("blue")', 8, 60.5, 175, 0, 'BackLot')        # 6 clear to the back fence (Window_5_1 route)
    place('trash_bags(2, 5)', 15, 63, 0, .15, 'BackLot'); place('trash_bags(3, 3)', -18, 54, 0, .16, 'BackLot')
    place('car("sedan","red",16,2,1)', 44, 61.0, 90, 0, 'BackLot', 'carF')                    # east of Window_5_2 (players repair it) and the lane stays 7+ wide
    light('WashStrip1', 40, 10.5, 18, 'wash', 14, .6, 5); light('WashStrip2', 40, 10.5, 38, 'wash', 14, .5, 5, flicker=True)
    light('WallPack', 5, 12, 50, 'sodium', 14, .5, 5); light('WallPack3', 40, 8.6, 51.8, 'sodium', 22, .55, 5); place('wall_pack()', 40, 50.5, S_, 9.0, 'BackLot'); light('WallPack2', -14, 9, 66, 'sodium', 12, .4, 5)
    anchor('Zone5_CarWash', 'zone', 'Zones', 20, 7, 40, 0, (90, 14, 66), Zone=5, Open=False)
    buy_door('Door_CarWash', 40, wz0, N_, 1250, 5)
    buy_door('Door_ShopBack', 17, z1, S_, 1250, 5)
    barrier_window('Window_5_1', -1, 70, S_, 5); barrier_window('Window_5_2', 29, 70, S_, 5)
    # ---- Z6 Laundromat + motel + pool
    lx0, lx1, lz0, lz1 = LAUN
    place('washer(1)', 95.0, lz0 + 2.5, 180, 0, 'Laundry', 'washer1')                     # the only clear wall between Window_6_1 and 6_2   # clear under Window_6_1 (N22)
    for k in range(3): place('dryer_stack(1)', 104.2, -36 + k * 2.8, W_, 0, 'Laundry', 'dryer')
    place('laundry_cart()', 92, -21, 20, 0, 'Laundry')
    place('change_machine()', lx0 + 1.3, -20, E_, 0, 'Laundry')
    for k in range(4): place('washer(%d)' % (k % 2), 90 + k * 2.6, -29.0, 180, 0, 'Laundry', 'washer%d' % (k % 2))   # 6+ aisle to the north-wall washer
    for k, x in enumerate((112, 124)):
        for lvl in (0, 1): place('motel_unit(%d, %s, %d)' % (lvl, k == 1 and lvl == 0, k + lvl * 3), x, MOT_N[3], S_, lvl * MO_L, 'Motel', 'mu%d%d' % (k, lvl))
    for k, z in enumerate((-4, 8, 20, 32)):
        for lvl in (0, 1): place('motel_unit(%d, %s, %d)' % (lvl, False, k + 5 + lvl), MOT_E[0], z, W_ + 180 + 180, lvl * MO_L, 'Motel', 'me%d%d' % (k % 2, lvl))
    for lvl in (0, 1): place('motel_unit(%d, False, 9)' % lvl, 96, lz1, 180, MO_L if lvl else -100, 'Motel', 'ml%d' % lvl) if lvl else None
    place('ice_vend_alcove()', 133.7, MOT_N[3] + 2.0, 180, 0, 'Motel'); place('vend_glass()', 133.7, MOT_N[3] + 2.0, 180, 0, 'Glass')
    for x in range(97, 130, 12): place('gallery_rail(11.8)', x, -11.1, 0, MO_L, 'Motel', 'rail')        # gap at stair A (x 84..91)
    place('gallery_rail(7.6)', 131.0, -11.1, 0, MO_L, 'Motel', 'rail7')                                  # x 126.9..134.6: no gap after the last 11.8
    place('gallery_rail(2)', 85.1, -11.1, 0, MO_L, 'Motel', 'rail2')
    for x in (136.6, 138.8): place('gallery_rail(2)', x, 43.9, 0, MO_L, 'Motel', 'rail2')               # east deck S end (N3)
    for z in (-14.9, -12.7): place('gallery_rail(2)', 84.1, z, 90, MO_L, 'Motel', 'rail2')               # north deck W end (N4)                                    # stair A side (M5)                                # ends at the east deck (x 134.6)
    for z in range(-10, 34, 12): place('gallery_rail(11.8)', 134.9, z + 6, 90, MO_L, 'Motel', 'rail')        # gap at stair B (z 38..44)
    place('gallery_rail(0.8)', 134.9, -10.45, 90, MO_L, 'Motel', 'rail1')                                   # NE corner (was a 1.0 gap)
    place('stair(10, 4.5)', 88.5, 4.5, 0, -.24, 'Motel', 'stairA')
    COLL.append(((88.5, 9.75, -10.5), (4.6, .5, 2.2)))
    COLL.append(((85.15, 3.5, -2.6), (1.9, 7, 14.6)))
    place('oil_drum("blue", 1)', 85.15, 3.6, 20, 0, 'Motel', 'drumS1'); place('oil_drum("red", 2)', 85.15, -8.6, 0, 0, 'Motel', 'drumS2')   # the blocked strip reads closed                                        # strip between the pool fence and the stair-A skirt: no wedging
    bx(MBS['Floors'], (4.7, .4, 1.5), (88.5, 9.8, -10.4), 'steel', .5, .03, kill_down=False)          # visible landing plate: stair A top -> gallery
    COLL.append(((87.5, 15, -16.6), (7.2, 10, .8)))                                       # no walking off the stair-A landing into the laundromat                                   # landing: stair A top -> north gallery (navmesh link)
    place('stair(10, 4.5)', 120.5, 41.0, yaw_of(1, 0), -.24, 'Motel', 'stairB')                      # runs up east onto the east gallery
    COLL.append(((127.6, 3.5, 44.5), (14.4, 7, 2.0)))
    place('chainlink(1.6, 7)', 140.2, 45.25, 90, 0, 'Courtyard', 'cl16')   # visual stop in the Edge_G2 slot (motel SE corner to the fence)
    place('oil_drum("teal", 3)', 121.5, 44.5, 0, 0, 'Motel', 'drumS3'); place('oil_drum("blue", 1)', 133.8, 44.5, 50, 0, 'Motel', 'drumS4')                                        # strip beside the stair-B skirt: no wedging
    for c, sz in (((110, 1.5, POOL[3] + .3), (29, 3, .6)), ((POOL[0] - .3, 1.5, 14), (.6, 3, 25)), ((POOL[1] + .3, 1.5, 14), (.6, 3, 25)),
                  ((115, 1.5, POOL[2] - .3), (19, 3, .6))): FENCE.append((c, sz))              # pool edge (steps gap x 96..105 on the north side)
    for k, (x, z, yw) in enumerate(((102, POOL[3] + 2.9, 0), (115, POOL[3] + 2.9, 0), (POOL[1] + 2.9, 7, 90), (POOL[0] - 2.9, 18, 90), (115, POOL[2] - 2.9, 0))):
        place('sawhorse(%d)' % (k % 2 + 1), x, z, yw, 0, 'Pool', 'saw%d' % (k % 2))           # barricades round the drained pool
    place('pool_ladder()', POOL[1] - 4, POOL[3] + .4, 180, .1, 'Pool'); place('diving_board()', 110, POOL[3] + 3.5, 0, .1, 'Pool')
    for k, (x, z, yw) in enumerate(((85.3, 12, 0), (127.2, 14, 0), (102, -9, 90))):              # east lounger against the pool edge              # west lounger against the fence
        place('lounger(%d)' % (k % 2 + 1), x, z, yw, .02, 'Pool', 'loung%d' % (k % 2))
    place('vacancy_sign()', 158, -50, 0, 0, 'Motel')
    for x in (89, 99, 119, 129): place('chainlink(10, 7)', x, 46, 0, 0, 'Courtyard', 'cl10')          # south run (debris gap at 109)
    place('chainlink(6.6, 7)', 136.8, 46, 0, 0, 'Courtyard', 'cl66')                                      # ends flush on the east wing (x 140)
    for z in (-6, 4, 14, 24): place('chainlink(10, 7)', 84, z, 90, 0, 'Courtyard', 'cl10')            # west run (barrier window at z 34)
    place('chainlink(7, 7)', 84, 42.5, 90, 0, 'Courtyard', 'cl7')
    light('LaundryTube', 95, 9, -28, 'tube', 14, .6, 6, flicker=True); light('PoolLamp', 110, 6, 14, 'amber', 16, .5, 6, power=True)
    light('GalleryLamp', 124, 8.5, -13, 'amber', 10, .5, 6); light('GalleryLamp2', 137.5, 8.5, 20, 'amber', 10, .5, 6); light('VacancySign', 150, 18, -50, 'vacancy', 14, .6, 6)
    anchor('Zone6_Motel', 'zone', 'Zones', 115, 10, 2, 0, (82, 20, 90), Zone=6, Open=False)
    buy_door('Door_Motel', DIN[1], -30, E_, 1500, 6)
    anchor('PerkSpot', 'perk', 'Buyables', 130, 0, -6, W_, (3, 7, 3))
    for n, x in enumerate((90, 100), 1):
        anchor('Window_6_%d' % n, 'window', 'Windows', x, 0, lz0, N_, (6, 6, 1), Zone=6)
        place('window_frame(6, 6, "motel")', x, lz0, 0, 3.0, 'Frames', 'wfmot')
    barrier_window('Window_6_3', 84, 34, W_, 6)
    # ---- Z7 Drive-in
    place('screen_tower(64, 30)', 114, DRIVE[3] - 4, 0, 0, 'DriveIn')
    place('screen_glow(64, 30)', 114, DRIVE[3] - 4, 0, 9.0, 'PowerGlow')
    cols = ['blue', 'cream', 'red', 'teal', 'yellow']
    for j, zc in enumerate((61, 96)):
        for i, x in enumerate(range(90, 156, 12)):
            if (i + j) % 3 == 2 or (i, j) in ((4, 0), (1, 2)) or i == 0: continue                                                # empty bay (no post: budget)
            kind = ['sedan', 'wagon', 'pickup'][(i * 2 + j) % 3]; col = cols[(i + 2 * j) % 5]
            place('car("%s","%s",%d,%d,2)' % (kind, col, i + j * 7, 2 if (i + j) % 5 == 4 else 1), x, zc - 1 + (1.5 if (i, j) == (1, 0) else 0), 180 + rng.uniform(-2, 2), 0, 'DriveIn', 'dc_%s_%s_%d' % (kind, col, (i + j) % 2))
            if i % 2 == 0: place('speaker_post()', x, zc + 9.4, 0, 0, 'DriveIn', 'spk')           # at the bay head, out of the lanes
    place('concession_hut(1)', 72, 82, 180, 0, 'DriveIn')                                                # hatch faces the screen side
    for k, (x, z) in enumerate(((72, 68.5), (83, 70))): place('picnic_table(%d)' % (k + 1), x, z, 90 * k, 0, 'DriveIn', 'picnic')   # gate + hut clear
    place('condiment_cart()', 84.5, 84, 90, 0, 'DriveIn'); place('trash_can(1)', 63.2, 74.2, 0, 0, 'DriveIn', 'tcan'); place('trash_can(2)', 85, 75, 0, 0, 'DriveIn', 'tcan')
    for x in (65.5, 75.5): place('chainlink(10, 7)', x, 50, 0, 0, 'DriveIn', 'cl10')                       # north fence (G1)
    place('chainlink(4, 7)', 82.5, 50, 0, 0, 'DriveIn', 'cl4'); place('chainlink(4, 7)', 84, 48, 90, 0, 'DriveIn', 'cl4')
    place('chainlink(10, 7)', 145, 46, 0, 0, 'DriveIn', 'cl10'); place('chainlink(16.4, 7)', 157.65, 46, 0, 0, 'DriveIn', 'cl164')   # SE corner (G2/G3)
    place('chainlink(4.6, 7)', 166, 48.3, 90, 0, 'DriveIn', 'cl46')
    place('chainlink(3.6, 7)', 84, -13.2, 90, 0, 'Courtyard', 'cl36')                                       # NW slot (G5)
    for j, zc in enumerate((61, 96)):                                                                       # parking lines + wheel stops
        for x in range(84, 162, 12): place('parking_line(16)', x, zc - 1, 0, 0, 'DriveIn', 'pline')
        for x in range(90, 156, 12): place('wheel_stop(5)', x, zc + 10.4, 0, 0, 'DriveIn', 'wstop')
    for k in range(10):
        if k not in (0, 9): place('chainlink(10, 7)', 66 + k * 10 + (.55 if k == 1 else (-.3 if k == 8 else 0)), DRIVE[3] + 2, 0, 0, 'DriveIn', 'cl10')   # zombie gaps at both screen ends
    for z in range(55, 120, 10):
        if z not in (65, 95): place('chainlink(10, 7)', 61, z, 90, 0, 'DriveIn', 'cl10')
        place('chainlink(10, 7)', 166, z, 90, 0, 'DriveIn', 'cl10')
    light('ScreenGlow', 114, 22, DRIVE[3] - 12, 'screen', 16, .6, 7, power=True); light('ConcessionLamp', 72, 9, 73, 'sodium', 14, .6, 7)
    light('StreetLight3', 120, 18, 72, 'sodium', 16, .6, 7); light('StreetLight4', 120, 18, 92, 'sodium', 16, .5, 7)
    anchor('Zone7_DriveIn', 'zone', 'Zones', 113, 15, 85, 0, (106, 30, 70), Zone=7, Open=False)
    anchor('Debris_DriveIn', 'debris', 'Buyables', 109, 0, 46, S_, (8, 9, 2), Kind='Debris', Cost=2000, Label='CLEAR DEBRIS', Opens=7)
    place('debris_pile(2, 9)', 109, 47, 180, 0, 'Buyables', 'debB')
    anchor('Debris_DriveInGate', 'debris', 'Buyables', 60, 0, 65, E_, (8, 9, 2), Kind='Debris', Cost=2000, Label='CLEAR DEBRIS', Opens=7)
    place('debris_pile(3, 9)', 59, 64.7, 90, 0, 'Buyables', 'debC')
    place('chainlink(6.2, 7)', 163.05, DRIVE[3] + 2, 0, 0, 'DriveIn', 'cl62')                                 # SE: from the Window_7_2 barrier to the corner
    barrier_window('Window_7_1', 66.45, DRIVE[3] + 2, S_, 7, 10); barrier_window('Window_7_2', 155.4, DRIVE[3] + 2, S_, 7, 9)
    barrier_window('Window_7_3', 61, 95, W_, 7)
    # ---- wall guns (Config/WallBuys spots): chalk boards on clear wall faces, facing into the room
    for nm, x, z, yw in (('WallBuy_SMG', 11.0, SHOP[3] - .6, N_), ('WallBuy_Shotgun', GAR[0] + .6, 10.0, E_), ('WallBuy_MG', DIN[1] - .6, -21.0, W_)):
        anchor(nm, 'wallbuy', 'Buyables', x, 5, z, yw, (5, 2, .2))
    # ---- glass: cracked panes in the non-plank windows, shards under every plank window, spills, paper
    place('pane(4.6, 5.5, 3)', 102.6, LAUN[3], 180, 3.0, 'Glass', 'paneL')
    place('pane(3.9, 3.9, 4)', 74, DIN[3], 0, 4.05, 'Glass', 'paneS')
    for a in [a for a in ANCHORS if a['kind'] == 'window']:
        out = math.radians(a['yaw']); dx, dz = -math.sin(out), -math.cos(out)
        place('glass_shards(%d, 1.6, 7)' % (len(a['name']) % 3 + 1), a['pos'][0] - dx * 2.6, a['pos'][2] - dz * 2.6, a['yaw'], 0, 'Glass', 'shards%d' % (len(a['name']) % 3))
    place('spill(1)', -2.4, 29.5, 90, 0, 'Shop', 'spill1')                                  # spilled off gondola B; place('spill(2, 12, 2.4)', 57, -18.8, 0, 0, 'Diner', 'spill2')                         # at the counter foot
    place('spill(3, 10, 2.0)', 97, -21, 0, 0, 'Laundry', 'spill3')
    place('flyer_cluster(4, 5)', SHOP[1] - .48, 12.4, W_, 3.4, 'Shop', 'fly4'); place('flyer_cluster(5, 4)', LAUN[0] + .48, -36, E_, 3.6, 'Laundry', 'fly5')
    place('clipboard(2)', DIN[0] + .55, -12, E_, 5.0, 'Diner', 'clip2')
    for k, (x, z) in enumerate(((-19, 66), (-22, 62), (100, 36), (128, 34))): place('wheelie_bin("%s", %d)' % (('teal', 'blue', 'teal', 'red')[k], k), x, z, 180 if z > 50 else 0, 0, 'Bins', 'wb%d' % k)
    # ---- player-only borders (zombies pass): road ends, tree line, east road cut, back-west lot
    for nm, x, z, sx, sz in (('Edge_RoadW', -70, -57, 1, 30), ('Edge_RoadE', 82, -53.75, 1, 36.5), ('Edge_Trees', 6, -70, 152, 1),
                             ('Edge_BackW', -26, 58, 1, 22), ('Edge_DriveS', 113, 120, 110, 1), ('Edge_BackS', 15, 70, 92, 1),
                             ('Edge_GarageW', -66, -12, 8, 1), ('Edge_WestLot', -71, 14, 1, 112), ('Edge_BackSW', -50, 70, 40, 1),
                             ('Edge_East', 168, 25, 1, 190), ('Edge_CourtS1', 94, 46.6, 20, .6), ('Edge_CourtS2', 140, 46.6, 52, .6),
                             ('Edge_CourtW', 83.4, 15, .6, 62), ('Edge_G2', 140.5, 45, 1, 2), ('Edge_DriveN', 72, 49.4, 24, .6),
                             ('Edge_DriveWN', 59.4, 55.5, .6, 11), ('Edge_DriveW', 59.4, 95, .6, 50)):
        anchor(nm, 'border', 'Border', x, 12, z, 0, (sx, 24, sz))

# ================================================================== look: dark night, light pools
def look():
    w = bpy.data.worlds.new('Night'); SC.world = w; bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (.05, .07, .1, 1); bg.inputs[1].default_value = .55
    sun = bpy.data.objects.new('Moon', bpy.data.lights.new('Moon', 'SUN')); SC.collection.objects.link(sun)
    sun.data.energy = .45; sun.data.color = (.62, .72, .95); sun.data.angle = math.radians(2)
    d = Vector((.35, .85, .4)).normalized(); sun.rotation_euler = (-r2b(d)).to_track_quat('-Z', 'Y').to_euler()
    for x, y, z, key, rr, br, pw in LIGHTS:
        if pw and not POWER: continue
        h = CP.GLOW[key][0]; c = tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
        L = bpy.data.lights.new('PL', 'POINT'); L.energy = 900 * br * (rr / 16) ** 2; L.color = c; L.shadow_soft_size = .5
        try: L.use_custom_distance = True; L.cutoff_distance = rr * 1.6
        except Exception: pass
        ob = bpy.data.objects.new('PL', L); SC.collection.objects.link(ob); ob.location = r2b((x, y, z))
    vol = bpy.data.materials.new('Haze'); vol.use_nodes = True; nt = vol.node_tree; nt.nodes.clear()
    pv = nt.nodes.new('ShaderNodeVolumePrincipled'); pv.inputs['Density'].default_value = .0035; pv.inputs['Color'].default_value = (.28, .36, .38, 1)
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(pv.outputs[0], o.inputs['Volume'])
    me = bpy.data.meshes.new('HazeBox'); ob = bpy.data.objects.new('HazeBox', me); SC.collection.objects.link(ob)
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.to_mesh(me); ob.scale = (360, 300, 80); ob.location = r2b((45, 30, 10)); me.materials.append(vol)
    SC.render.engine = 'BLENDER_EEVEE'; SC.view_settings.view_transform = 'AgX'
    try: SC.view_settings.look = 'AgX - Medium High Contrast'
    except Exception: pass
    try: SC.eevee.use_shadows = True; SC.eevee.use_volumetric_shadows = False
    except Exception: pass

def shot(name, loc, tgt, lens=24, res=(1600, 900)):
    cam = bpy.data.objects.get('Cam') or bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
    if cam.name not in SC.collection.objects: SC.collection.objects.link(cam)
    SC.camera = cam; cam.data.lens = lens; cam.data.clip_end = 3000; cam.data.clip_start = .2
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    SC.render.resolution_x, SC.render.resolution_y = res
    SC.render.filepath = os.path.join(PREV, name); bpy.ops.render.render(write_still=True)

# ================================================================== outskirts: terrain shape + forest + roadside
# Flat (y -0.3) under every slab, then a ditch, a berm and rolling hills further out. The SAME grid drives the Blender
# placement here and the Roblox terrain (src/server/Build/LastStopTerrain.luau, generated below).
KEEP = [(-260, 340, -96, -45), (-70, -28, -45.2, 70), (-28, 36, -45.2, 8), (36, 175, -45.2, 50), (-28, 60, 48, 70),
        (25, 38, 6, 50), (-28, 25, 8, 48), (45, 175, 50, 130), (-128, -100, -88, -24)]
TX0, TZ0, TS, TN = -280, -300, 4, (166, 166)               # terrain grid: x -280..380, z -300..360, 4 studs
def _dkeep(x, z):
    best = 1e9
    for x0, x1, z0, z1 in KEEP:
        dx = max(x0 - x, 0, x - x1); dz = max(z0 - z, 0, z - z1); best = min(best, math.hypot(dx, dz))
    return best
def _noise(x, z):
    return (.5 + .22 * math.sin(x * .031 + 1.3) * math.cos(z * .027 - .7) + .18 * math.sin((x + z) * .017 + 2.1)
            + .1 * math.sin(x * .09 - z * .07 + .4))
def _hraw(x, z):
    if 92 <= x <= 128 and -2 <= z <= 30: return -14.0                              # the drained pool stays carved out
    d = _dkeep(x, z)
    if -128 <= x <= -100 and -88 <= z <= -24: return 0.0                             # semi wreck on road level
    if d <= 3.0: return -.3
    h = -.3
    if d < 9: h -= 1.3 * math.sin(math.pi * clamp((d - 3) / 6))                    # drainage ditch
    if 9 < d < 22: h += 4.0 * math.sin(math.pi * (d - 9) / 13) ** 2                 # berm
    k = clamp((d - 16) / 45); k = k * k * (3 - 2 * k)
    return h + k * (4 + 16 * _noise(x, z))                                          # rolling hills, higher further out
HGRID = [[round(_hraw(TX0 + i * TS, TZ0 + j * TS), 1) for j in range(TN[1])] for i in range(TN[0])]
def HT(x, z):
    fx = clamp((x - TX0) / TS, 0, TN[0] - 1.001); fz = clamp((z - TZ0) / TS, 0, TN[1] - 1.001)
    i, j = int(fx), int(fz); u, v = fx - i, fz - j
    return (HGRID[i][j] * (1 - u) * (1 - v) + HGRID[i + 1][j] * u * (1 - v) + HGRID[i][j + 1] * (1 - u) * v + HGRID[i + 1][j + 1] * u * v)

def outskirts():
    rng = random.Random(23)
    # ---- forest: kit pines on the first rows, crossed cards deeper, dead trees + undergrowth; nothing on keep areas
    taken = [(bx_ + o, bz_) for bx_, bz_ in ((-150, -36), (250, -80), (176, 136)) for o in (-9, 0, 9)] + [(215, -36), (196, -61)]   # billboards, sign, police
    def free(x, z, r):
        return all((x - a) ** 2 + (z - b) ** 2 >= r * r for a, b in taken)
    for x in range(-276, 376, 14):
        for z in range(-296, 356, 14):
            px, pz = x + rng.uniform(-2.5, 2.5), z + rng.uniform(-2.5, 2.5)
            d = _dkeep(px, pz)
            if d < 3.5 or d > 42 or not free(px, pz, 7.5): continue                  # no bare band at the verge                    # beyond ~40 the fog hides it
            taken.append((px, pz)); y = HT(px, pz) - .4; yw = rng.uniform(0, 360)
            r = rng.random()
            if r < .045: place('dead_tree(%d)' % (len(taken) % 4), px, pz, yw, y, 'Forest', 'dead%d' % (len(taken) % 4))
            else:                                                                   # impostor card turned to face the map
                yw = yaw_of(50 - px, 30 - pz) + 180 + rng.uniform(-25, 25)
                place('pine_card(%d, %d)' % (len(taken) % 5, 22 + len(taken) % 9), px, pz, yw, y, 'Forest', 'pcard%d' % (len(taken) % 5))
            if d < 22 and rng.random() < (.65 if d < 12 else .3):                                        # undergrowth at the forest edge
                bx_, bz_ = px + rng.uniform(-4, 4), pz + rng.uniform(-4, 4)
                if _dkeep(bx_, bz_) > 4: place('bush(%d)' % (len(taken) % 4), bx_, bz_, rng.uniform(0, 360), HT(bx_, bz_) - .3, 'Forest', 'bush%d' % (len(taken) % 4))
    for k in range(0):                                                                # (rocks: sit on Roblox terrain only, removed)
        a = rng.uniform(0, math.tau); px, pz = 50 + math.cos(a) * rng.uniform(150, 230), 20 + math.sin(a) * rng.uniform(140, 210)
        if _dkeep(px, pz) > 9: place('rock(%d)' % (k % 4), px, pz, rng.uniform(0, 360), HT(px, pz) - .5, 'Forest', 'rock%d' % (k % 4))
    # ---- the highway beyond the map: wrecks, a crashed police scene, billboards, a gas-station sign, power lines
    for k, (x, z, yw, kind) in enumerate(((-138, -61, 75, 'sedan'), (-190, -53, 200, 'wagon'), (236, -62, 110, 'wagon'))):
        place('car("%s","%s",%d,2,2)' % (kind, ('blue', 'red', 'cream')[k % 3], 60 + k), x, z, yw, 0, 'Roadside', 'wreck%d' % k)
    place('cruiser(1)', 196, -61, 128, 0, 'Roadside')
    for k, (x, z) in enumerate(((188, -66), (184, -58), (192, -50))): place('flare(%d)' % (k + 1), x, z, rng.uniform(0, 360), 0, 'Roadside', 'flare')
    place('police_tape(14)', 186, -54, 75, 0, 'Roadside', 'tapeR'); place('luggage(1)', 200, -52, 30, 0, 'Roadside')
    place('billboard(1)', -150, -36, 8, HT(-150, -36), 'Roadside', 'bb1'); place('billboard(2)', 250, -80, 174, HT(250, -80), 'Roadside', 'bb2')
    place('billboard(3)', 176, 136, yaw_of(-1, -1), HT(176, 136), 'Roadside', 'bb3')        # SE of the lot, seen past the screen
    place('sign_tower(1)', 215, -36, 200, HT(215, -36), 'Roadside')
    for x in list(range(-260, -100, 64)) + list(range(208, 340, 64)): place('power_pole(1)', x, -70, 0, 0, 'Roadside', 'pole')
    for k, (x, z, yw) in enumerate(()):                                                     # (field wreck: budget)
        place('car("%s","%s",%d,2,2)' % (('sedan', 'pickup', 'wagon')[k], ('teal', 'yellow', 'red')[k], 70 + k), x, z, yw, HT(x, z) - .3, 'Roadside', 'fwreck%d' % k)
    # ---- zombies walk out of the forest to the plank windows; bosses prefer these spawns
    for name, x, z, zone in (('Window_3_1', -96, -82, 3), ('Window_3_2', 192, -88, 3), ('Window_2_1', -98, -6, 2), ('Window_2_2', -100, 30, 2),
                             ('Window_5_1', -8, 104, 5), ('Window_5_2', 30, 104, 5), ('Window_7_1', 70, 146, 7), ('Window_7_2', 150, 146, 7),
                             ('Window_7_3', 20, 96, 7)):
        anchor('ForestSpawn_%s' % name[7:], 'fspawn', 'Spawns', x, HT(x, z), z, 0, (2, 2, 2), Zone=zone, Window=name, Forest=True)
    # ---- terrain module (Roblox side): same grid
    rows = ['\t"%s",' % ','.join('%g' % v for v in col) for col in HGRID]
    src = ('-- GENERATED by maps/LastStop/ls_map.py (outskirts): terrain heights, %d x %d samples, %d studs, origin (%d, %d).\n'
           '-- require(...).build() writes it (chunked, yields); flat -0.3 under every slab, ditch, berm, hills beyond.\n'
           'local M = { X0 = %d, Z0 = %d, STEP = %d, NX = %d, NZ = %d }\nM.H = {\n%s\n}\n' % (TN[0], TN[1], TS, TX0, TZ0, TX0, TZ0, TS, TN[0], TN[1], '\n'.join(rows)))
    src += LUA_TERRAIN
    open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'LastStopTerrain.luau'), 'w', encoding='utf8').write(src)

LUA_TERRAIN = r"""
-- column i (x) as numbers
local cols = {}
local function col(i)
	local c = cols[i]
	if not c then
		c = {}
		for v in string.gmatch(M.H[i], "[^,]+") do
			table.insert(c, tonumber(v))
		end
		cols[i] = c
	end
	return c
end

function M.height(x: number, z: number): number
	local fx = math.clamp((x - M.X0) / M.STEP, 0, M.NX - 1.001)
	local fz = math.clamp((z - M.Z0) / M.STEP, 0, M.NZ - 1.001)
	local i, j = math.floor(fx), math.floor(fz)
	local u, v = fx - i, fz - j
	local a, b = col(i + 1), col(i + 2)
	return a[j + 1] * (1 - u) * (1 - v) + b[j + 1] * u * (1 - v) + a[j + 2] * (1 - u) * v + b[j + 2] * u * v
end

-- Smooth terrain: occupancy per 4-stud voxel so the surface lands on height(). (WriteVoxels puts the surface ~2
-- studs above the occupancy top, hence the -2.) Material: mud in the ditch, leafy grass on berms, grass on hills.
function M.build(onProgress)
	local T = workspace.Terrain
	local Y0, Y1 = -28, 44
	for i = 0, M.NX - 2, 8 do
		local x0 = M.X0 + i * M.STEP
		local x1 = math.min(x0 + 8 * M.STEP, M.X0 + (M.NX - 1) * M.STEP)
		local reg = Region3.new(Vector3.new(x0, Y0, M.Z0), Vector3.new(x1, Y1, M.Z0 + (M.NZ - 1) * M.STEP)):ExpandToGrid(4)
		local mats, occ = T:ReadVoxels(reg, 4)
		local o = reg.CFrame.Position - reg.Size / 2
		for a = 1, #mats do
			for c = 1, #mats[a][1] do
				local x, z = o.X + (a - 0.5) * 4, o.Z + (c - 0.5) * 4
				local top = M.height(x, z) - 2
				local h0 = M.height(x - 4, z)
				local slope = math.abs(M.height(x + 4, z) - h0) + math.abs(M.height(x, z + 4) - M.height(x, z - 4))
				local mat = (top < -2.6 and Enum.Material.Mud) or (slope > 5 and Enum.Material.Ground) or (top > 6 and Enum.Material.Grass) or Enum.Material.LeafyGrass
				for b = 1, #mats[a] do
					local yb = o.Y + (b - 1) * 4
					local f = math.clamp((top - yb) / 4, 0, 1)
					if f <= 0 then
						mats[a][b][c], occ[a][b][c] = Enum.Material.Air, 0
					else
						mats[a][b][c], occ[a][b][c] = (f < 1 and mat or Enum.Material.Ground), f
					end
				end
			end
		end
		T:WriteVoxels(reg, 4, mats, occ)
		if onProgress then
			onProgress(i / (M.NX - 1))
		end
		task.wait()
	end
end

return M
"""

# ================================================================== apocalypse dressing (built by BuildLevel2 from hooks)
BLOOD = {'splat': 'rbxassetid://123329288563384', 'pool': 'rbxassetid://113257650686403', 'drag': 'rbxassetid://94064921820824', 'oil': 'rbxassetid://126633283993580'}
def blood(tag, kind, x, y, z, w, h, yaw=0.0, face='Top'):
    anchor('Blood_%s' % tag, 'decal', 'Decals', x, y, z, yaw, (w, .05, h) if face == 'Top' else (w, h, .05), Tex=BLOOD[kind], Face=face)
def graffiti(tag, text, x, y, z, yaw, w, h, color='#c8262a', rot=0):
    anchor('Graffiti_%s' % tag, 'graffiti', 'Decals', x, y, z, yaw, (w, h, .05), Text=text, Color=color, Rot=rot)
def fx(tag, kind, x, y, z, size=4.0):
    anchor('FX_%s' % tag, 'fx', 'FX', x, y, z, 0, (size, size, size), Kind=kind)

def apocalypse():
    # blood: floors (Top) and walls (Front = the anchor faces the room)
    blood('shopPool', 'pool', 5, .07, 35.5, 5, 4.5, 20); blood('shopDrag', 'drag', 15, .07, 41, 3.6, 8, 160)
    blood('shopWall', 'splat', -24.45, 4.2, 27, 3.5, 3.5, E_, 'Front')                 # bare wall between the garage door and the wall gondola
    blood('foreDrag', 'drag', -8, .06, -33, 4, 10, 70); blood('forePool', 'pool', 8, .06, -22, 6, 5, 0)
    graffiti('garTally', 'NO FUEL\nNO HELP', -61.45, 9.5, 26.6, E_, 5, 2.6, '#e3c84a', -2); blood('garSplat', 'splat', -44, .06, 4, 5, 5, 0)
    blood('oil1', 'oil', -52, .05, 4, 6, 5, 0); blood('oil2', 'oil', -36, .05, 2, 5, 4.5, 40); blood('oil3', 'oil', 8, .05, -28, 6, 5, 20); blood('garWall', 'splat', -51.5, 8.7, 29.45, 3.5, 3.5, N_, 'Front')
    blood('dinWall', 'splat', 40.55, 5.0, -16, 3.2, 3.2, E_, 'Front'); graffiti('dinner', 'DINNER IS SERVED', 79.45, 10.8, -32, W_, 8, 1.8, '#c8262a', -2)
    blood('dinPool', 'pool', 58, .08, -27, 5, 4, 30); blood('dinDrag', 'drag', 47, .08, -21, 3.6, 8, -80)
    blood('backSplat', 'splat', 10, .06, 58, 5, 5, 0); blood('lauPool', 'pool', 95, .08, -27, 4, 3.5, 0)
    blood('deckDrag', 'drag', 112, .16, -2, 3.6, 8, 90); blood('drivePool', 'pool', 92, .06, 73, 5, 4, 0)
    blood('roadDrag', 'drag', 22, .03, -55, 4.5, 12, 95); blood('roadPool', 'pool', -22, .03, -60, 6, 5, 0)
    # graffiti (SurfaceGui, PermanentMarker) on clear wall
    graffiti('help', 'HELP', -22.3, 7.5, 7.45, N_, 5, 2.4, '#d9d9d0', -3)                 # clear of Window_1_1
    graffiti('noway', 'NO WAY OUT', 22.2, 7.6, 7.45, N_, 4.4, 2.2, '#c8262a', 2)          # shop front, clear of Window_1_2
    graffiti('arrow', '→ MOTEL\nSAFE?', 39.45, 7, -32, W_, 7, 4, '#e3c84a', -2)
    graffiti('tally', '|||| |||| |||| ||', 84.55, 7.3, -23.3, E_, 3.5, 1.4, '#d9d9d0', 0)
    graffiti('dont', "DON'T GO IN", 40.0, 7.6, 49.45, N_, 6, 1.8, '#c8262a', 3)          # east wall, past the arches
    graffiti('hear', 'THEY HEAR YOU', 105.45, 8.6, -21.5, W_, 7, 2.0, '#c8262a', -2)        # laundromat east wall (flat)
    graffiti('helpB', 'HELP US', -8, 8, 48.55, S_, 10, 3, '#d9d9d0', 2)
    graffiti('days', 'DAY 9', 70.3, 6.5, -6.55, N_, 3.0, 1.5, '#d9d9d0', 0)              # beside the pane, clear of the side wall
    # cars: smoke + small fires, headlights still on (two lamps each), flare glow
    fx('carC', 'Smoke', -12, 3.5, -60); fx('carF', 'Smoke', 44, 3.5, 60); fx('semi', 'Fire', -96, 2.0, -58, 5)
    fx('wreck0', 'Fire', -138, 2.0, -61, 4); fx('wreck0s', 'Smoke', -138, 4.0, -61)
    for tag, (x, z, yw, L) in (('carD', (28.5, -37, -20, 16.0)), ('cruiser', (196, -61, 128, 16.0))):
        for sx in (-1, 1):
            hx, hz = _local(x, z, yw, sx * 2.35, -L / 2 - .1)
            anchor('Headlight_%s_%d' % (tag, sx), 'headlight', 'FX', hx, 1.95 + (.16 if tag == 'carD' else 0), hz, yw, (.7, .45, .2))
    for k, (x, z) in enumerate(((188, -66), (184, -58), (192, -50))): fx('flare%d' % k, 'Flare', x, .3, z, 1)
    fx('cruiserBar', 'Siren', 196, 5.3, -61, 1)

def signs():
    for k, x in enumerate((-17, -7)):                       # aisle signs hang at yaw 90: faces point -x / +x
        for sd, yw in ((-1, W_), (1, E_)):
            anchor('Sign_aisle%d%s' % (k, 'w' if sd < 0 else 'e'), 'sign', 'Decals', x + sd * .08, SH_CEIL - 2.5, 31, yw, (2.7, .65, .05),
                   Text=('SNACKS  DRINKS', 'CANDY  CHIPS')[k], Color='#f4efe2', Font='GothamBold')
    for sd in (-1, 1):                                      # gas sign box: faces at local z -+0.85 of a tower turned 200
        gx, gz = _local(215, -36, 200, 0, sd * .86)
        anchor('Sign_gas%d' % sd, 'sign', 'Decals', gx, HT(215, -36) + 39, gz, 200 if sd < 0 else 20, (7.8, 5.8, .05), Text='GAS', Color='#c8262a', Font='GothamBlack')

    anchor('Sign_hut', 'sign', 'Decals', 72, 8.4, 76.0, N_, (6.5, 1.3, .05), Text='SNACK BAR', Color='#e3c84a', Font='GothamBlack')
    anchor('Sign_lightbox', 'sign', 'Decals', 66.8, 7.8, 88.66, S_, (4.8, .6, .05), Text='HOT FOOD  COLD DRINKS', Color='#5a1410', Font='GothamBlack')   # the amber menu lightbox (screen side)   # wall facing the entrance
    anchor('Sign_menu', 'sign', 'Decals', 72, 4.6, 75.98, N_, (4.2, 2.6, .05), Text='HOT DOG  1.50\nNACHOS  1.25\nSODA  .75', Color='#f4efe2', Font='GothamBold')

ground(); buildings(); dress(); outskirts(); apocalypse(); signs()
for i, (c, s) in enumerate(COLL):
    anchor('Wall%03d' % i, 'collider', 'Colliders', c[0], c[1], c[2], 0, [round(v, 3) for v in s])
for i, (c, s) in enumerate(FENCE):
    anchor('Fence%03d' % i, 'collider', 'Colliders', c[0], c[1], c[2], 0, [round(v, 3) for v in s], BulletPass=True)
for name, m in MBS.items():
    if not m.F: continue                                   # e.g. no drive-in ramps any more
    if name.startswith('Glow_'):
        me = F.mesh_from('Static_Glow_' + name[5:], m, F.materials()[name[5:]])
    else:
        me = F.mesh_from('Static_' + name, m, F.materials()['pal'])
    ob = bpy.data.objects.new(me.name, me); sub('Static').objects.link(ob); add_owner([ob])
bpy.context.view_layer.layer_collection.children['Kit'].exclude = True
static_tris = sum(len(ob.data.polygons) for ob in SUB['Static'].objects)
look()
if not POWER and 'PowerGlow' in SUB:
    for ob in SUB['PowerGlow'].objects: ob.hide_render = True
import roblox_materials as RM
RM.LOOK.update({'Rubber': (None, 0, 0, .8, 0, .2), 'Plastic': (None, 0, 0, .35, 0, .5), 'Glass': (None, 0, 0, .04, 0, .5),
                'Fabric': ('noise', 20., .1, .95, 0, .1), 'Plaster': ('noise', 8., .06, .9, 0, .15), 'CorrodedMetal': ('noise', 4., .2, .6, .6, .3)})
MATERIALS = {'tile': 'SmoothPlastic', 'wall': 'Plaster', 'concrete': 'Concrete', 'asphalt': 'Asphalt', 'steel': 'Metal', 'laminate': 'Wood',
             'wood': 'WoodPlanks', 'red': 'Plastic', 'teal': 'Plastic', 'cream': 'Plaster', 'yellow': 'Plastic', 'blue': 'Plastic',
             'rubber': 'Rubber', 'glass': 'Glass', 'dirt': 'Ground'}
OVERRIDES = {'Gondola': {'steel': 'SmoothPlastic'}, 'CoolerBank': {'steel': 'Metal'}, 'Booth': {'red': 'Fabric'}, 'Car_': {'blue': 'SmoothPlastic', 'red': 'SmoothPlastic',
             'cream': 'SmoothPlastic', 'teal': 'SmoothPlastic', 'yellow': 'SmoothPlastic'}, 'Static_Walls': {'steel': 'Metal'},
             'Static_Floors': {'tile': 'SmoothPlastic'}, 'Static_Pool': {'teal': 'Concrete', 'cream': 'Concrete'}}
try:
    RM.preview(FP.PAL, F.materials()['pal'], MATERIALS, skip=('Sky',), overrides=OVERRIDES)
except Exception as e: print('RM preview skipped', e)
RM.write_map(FP.PAL, MATERIALS, os.path.join(HERE, 'material_map.json'), overrides=OVERRIDES)
json.dump({'anchors': ANCHORS, 'spawn': [0, 0, 26]}, open(os.path.join(HERE, 'anchors.json'), 'w'), indent=1)

# ---- atmosphere data for the client (World/Mist): forest mist rings, spawn mist, ground mist, lamp halos, fires,
# building footprints (ash thins under a roof). Same height grid + keep-distance field as the terrain.
def atmos_data():
    def grad(x, z, e=2.0):                                                         # outward = keep distance grows
        gx = _dkeep(x + e, z) - _dkeep(x - e, z); gz = _dkeep(x, z + e) - _dkeep(x, z - e); n = math.hypot(gx, gz) or 1
        return gx / n, gz / n
    rings = []
    for ring, (d0, d1, sp) in enumerate(((1, 10, 16), (10, 24, 22), (24, 50, 30)), 1):
        pts = []
        for x in range(-150, 262, 6):
            for z in range(-160, 222, 6):
                d = _dkeep(x, z)
                if not d0 <= d < d1: continue
                if 92 <= x <= 128 and -2 <= z <= 30: continue
                if all((x - a_) ** 2 + (z - b_) ** 2 >= sp * sp for a_, b_ in pts):
                    pts.append((x, z))
        for x, z in pts:
            ox, oz = grad(x, z); rings.append((ring, x, HT(x, z), z, ox, oz))
    for x in range(-70, 180, 18):                                                   # the hand-placed tree band across the road
        rings.append((1, x, 0.0, -72, 0.0, -1.0)); rings.append((2, x + 9, 0.0, -88, 0.0, -1.0))   # ring 1 in FRONT of the first row (z -74)   # (z -70..-95) sits inside the road keep
    ground = []
    def add_ground(x, z, sp):
        if all((x - a_) ** 2 + (z - b_) ** 2 >= sp * sp for _, a_, _y, b_ in ground):
            ground.append((len(ground), x, HT(x, z) if _dkeep(x, z) > 3 else 0.0, z))
    for x in range(-110, 230, 8):                                                   # ditches + low ground at the verge
        for z in range(-130, 190, 8):
            d = _dkeep(x, z)
            if 3 < d < 12 and HT(x, z) < -.7: add_ground(x, z, 16)
    for (x0, x1, z0, z1) in ((-26, 58, 50, 69), (62, 164, 52, 118), (88, 134, -8, 36), (-60, 30, -44, -10)):   # back lot, drive-in, pool deck + courtyard, forecourt
        nx, nz = max(1, round((x1 - x0) / 20)), max(1, round((z1 - z0) / 20))       # even grid of cell centres: a shallow rect still gets a row
        for i in range(nx):
            for j in range(nz): add_ground(x0 + (i + .5) * (x1 - x0) / nx, z0 + (j + .5) * (z1 - z0) / nz, 15)
    outdoor = re.compile(r'^(StreetLight|WallPack|PoolLamp|ConcessionLamp|CanopyLight|RoadLamp|GalleryLamp|VacancySign)')
    fill = {'StreetLight1', 'StreetLight2', 'StreetLight3', 'StreetLight4', 'PoolLamp', 'WallPack', 'WallPack2', 'WallPack3', 'ConcessionLamp', 'GalleryLamp', 'GalleryLamp2'}               # fill lights with no fixture modelled: no halo (it would glow from nowhere)
    glow_only = re.compile(r'^(RoadLamp|VacancySign)')                              # flashers on sawhorses + the sign: glow, no light cone
    lamps = [(a_['name'], a_['pos'], a_['attrs'].get('Color', '#ffad55'), a_['attrs'].get('Power', False), not glow_only.match(a_['name']))
             for a_ in ANCHORS if a_['kind'] == 'light' and outdoor.match(a_['name']) and a_['name'] not in fill]
    # halos + shafts sit on the MODELLED lamp heads (measured in Studio 2026-11-24): the light anchors are 3-13 studs off them, and a
    # shaft with no lamp on top read as a beam floating in the sky
    lamps += [('StreetLight%d' % i, (x, 22, z), '#ffad55', False, True) for i, (x, z) in enumerate(((10, -51), (-40, -51), (44, -51), (110, -53.1), (150, -53.1)), 1)]
    lamps += [('WallPack3', (40, 8.9, 51.2), '#ffad55', False, True), ('GalleryLamp', (125.1, 6.3, -15.5), '#ffcc88', False, False), ('GalleryLamp2', (139.4, 6.3, 21.1), '#ffcc88', False, False)]
    fires = [a_['pos'] for a_ in ANCHORS if a_['kind'] == 'fx' and a_['attrs'].get('Kind') == 'Fire']
    spawns = [a_['pos'] for a_ in ANCHORS if a_['kind'] == 'fspawn']
    rooms = [(SHOP, SH_H), (GAR, GA_H), (DIN, DI_H), (WASH, WA_H), (LAUN, MO_L), (MOT_N, 2 * MO_L), (MOT_E, 2 * MO_L)]
    f = lambda v: '%g' % round(v, 2)
    out = ['-- GENERATED by maps/LastStop/ls_map.py atmos_data(): placement for World/Mist (client). Do not hand-edit.',
           'local M = {}', 'M.Bounds = { %d, %d, %d, %d } -- playable x0, x1, z0, z1' % (-75, 172, -74, 125)]
    out.append('-- forest mist: { ring (1 = edge .. 3 = deep), x, ground y, z, outward x, outward z }')
    out.append('M.Forest = {\n' + '\n'.join('\t{ %d, %s, %s, %s, %s, %s },' % (r, f(x), f(y), f(z), f(ox), f(oz)) for r, x, y, z, ox, oz in rings) + '\n}')
    out.append('M.Spawns = {\n' + '\n'.join('\tVector3.new(%s, %s, %s),' % tuple(f(v) for v in p_) for p_ in spawns) + '\n}')
    out.append('M.Ground = {\n' + '\n'.join('\tVector3.new(%s, %s, %s),' % (f(x), f(y), f(z)) for _, x, y, z in ground) + '\n}')
    out.append('-- outdoor lamps with a fixture: { name, position, colour, power-gated, light shaft }')
    out.append('M.Lamps = {\n' + '\n'.join('\t{ "%s", Vector3.new(%s, %s, %s), Color3.fromHex("%s"), %s, %s },' % (n, f(p_[0]), f(p_[1]), f(p_[2]), c, 'true' if pw else 'false', 'true' if sh else 'false') for n, p_, c, pw, sh in lamps) + '\n}')
    out.append('M.Fires = {\n' + '\n'.join('\tVector3.new(%s, %s, %s),' % tuple(f(v) for v in p_) for p_ in fires) + '\n}')
    out.append('-- roofed buildings: { x0, x1, z0, z1, roof y } (ash thins under these)')
    out.append('M.Roofs = {\n' + '\n'.join('\t{ %s, %s, %s, %s, %s },' % (f(r_[0][0]), f(r_[0][1]), f(r_[0][2]), f(r_[0][3]), f(r_[1])) for r_ in rooms) + '\n}')
    out.append('return M\n')
    open(os.path.join(HERE, '..', '..', 'src', 'shared', 'Config', 'LastStopMist.luau'), 'w', encoding='utf8').write('\n'.join(out))
    print('ATMOS rings', len(rings), 'ground', len(ground), 'lamps', len(lamps), 'fires', len(fires), 'spawns', len(spawns))
atmos_data()
json.dump({'instances': COUNT, 'total_instances': sum(COUNT.values()), 'tris_placed_props': TRIS[0], 'tris_static': static_tris,
           'tris_total': TRIS[0] + static_tris, 'kit_tris': {k: v[1] for k, v in LIB.items()}}, open(os.path.join(PREV, 'map_stats.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'ls_map.blend'))
print('STATS props', TRIS[0], 'static', static_tris, 'total', TRIS[0] + static_tris, 'lights', len(LIGHTS))
SHOTS = {
    'spawn': ((0, 5.5, 26), (-12, 4.5, 50), 22),
    'spawn_door': ((0, 5.5, 30), (0, 5, 6), 22),
    'shop_back': ((14, 6.5, 12), (-14, 4, 44), 20),
    'forecourt': ((-24, 7, 4), (14, 6, -30), 22),
    'garage': ((-30, 7, 26), (-52, 4, -6), 20),
    'diner': ((44, 6, -10), (74, 4, -36), 20),
    'carwash': ((38, 5.5, 8), (38, 5, 48), 22),
    'motel': ((92, 14, 42), (130, 6, -14), 22),
    'drivein': ((110, 9, 52), (114, 18, 118), 22),
    'overview': ((-90, 160, 190), (50, 0, 10), 26),
    'top': ((45, 330, 25.1), (45, 0, 25), 30),
}
want = [a.split('=')[1].split(',') for a in ARGS if a.startswith('shots=')]
want = want[0] if want else list(SHOTS)
if 'norender' not in ARGS:
    for k in want:
        if k in ('overview', 'top'):
            for ob in SUB.get('Static', []).objects if 'Static' in SUB else []:
                if ob.name.startswith('Static_Roofs'): ob.hide_render = True
            for g in ('ShopCeil',):
                for ob in SUB[g].objects: ob.hide_render = True
        loc, tgt, lens = SHOTS[k]; shot('map_%s%s.png' % (k, '_power' if POWER else ''), loc, tgt, lens)
print('MAP_OK', sum(COUNT.values()), TRIS[0])
