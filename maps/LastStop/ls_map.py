# blender -b --factory-startup --python ls_map.py [-- norender | shots=a,b] -> Last Stop v2 (ls_map.blend) + previews\
# Roblox space (X east, Y up, Z south), 1 stud ~ 1 ft. Road runs east-west along the NORTH (z ~ -57), as in v1.
# Spawn (0, 0, 26) facing north toward the shop door, as in v1. Zones: Z1 Shop, Z2 Garage, Z3 Forecourt, Z4 Diner,
# Z5 Car Wash + back lot, Z6 Motel + Laundromat, Z7 Drive-in. Hooks -> anchors.json (kinds: vault/map-building.md).
import sys, os, math, random, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, bmesh
from mathutils import Vector, Matrix
import ls_props3 as FP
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

LIB = {}; COUNT = {}; TRIS = [0]; ANCHORS = []; LIGHTS = []; COLL = []
WALL_PROPS = ('CoolerBank', 'CigWall', 'Backbar', 'MotelUnit', 'WinFrame', 'DoorSlab', 'Rollup', 'PowerBox', 'Workbench', 'Coffee')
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
    key = key or fn
    meshes = kit(key, fn)
    R = Matrix.Rotation(math.radians(yaw), 3, 'Y'); Mr = (KM @ R @ KM.inverted()).to_4x4()
    obs = []
    for me in meshes.values():
        ob = bpy.data.objects.new(me.name, me); ob.matrix_world = Matrix.Translation(r2b((x, y, z))) @ Mr; sub(group).objects.link(ob); obs.append(ob)
        if '_Glow_' in me.name: ob.visible_shadow = False
    add_owner(obs)
    COUNT[key] = COUNT.get(key, 0) + 1; TRIS[0] += LIB[key][1]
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
DOOR = lambda c, h=9.0: (c, 6.0, 0.0, h)      # 6-wide doorway

def floor_rect(m, x0, x1, z0, z1, col, v, y=.02, n=(10, 5, .07)):
    g = FP.box((x1 - x0, .04, z1 - z0), 0); FP.at(g, ((x0 + x1) / 2, y - .02, (z0 + z1) / 2))
    g.normal_update(); bmesh.ops.delete(g, geom=[f for f in g.faces if f.normal.y < .9], context='FACES')
    m.add(g, shade(col, v, 0, n))
def tiles(m, x0, x1, z0, z1, s, colA, colB, y=.03, jitter=0.0, seed=1):
    rng = random.Random(seed); nx_ = int((x1 - x0) / s); nz_ = int((z1 - z0) / s)
    for i in range(nx_):
        for j in range(nz_):
            if (i + j) % 2: continue
            col, v = colB
            qd(m, s, s, 'y', y, x0 + s * (i + .5), z0 + s * (j + .5), col, v + rng.uniform(-jitter, jitter))
def slab(m, x0, x1, z0, z1, y, t, col, v, down=True):
    bx(m, (x1 - x0, t, z1 - z0), ((x0 + x1) / 2, y + t / 2, (z0 + z1) / 2), col, v, .05, (20, 7, .06), kill_down=False)

# ================================================================== layout constants
SHOP = (-25, 25, 8, 48); SH_H = 14.0; SH_CEIL = 11.0
GAR = (-62, -25, -12, 30); GA_H = 16.0
DIN = (40, 80, -40, -6); DI_H = 13.0
WASH = (31, 45, 6, 50); WA_H = 13.0
LAUN = (84, 106, -40, -16)
MOT_N = (106, 140, -40, -16); MOT_E = (140, 164, -40, 44); MO_L = 10.0
POOL = (96, 124, 2, 26)
DRIVE = (60, 164, 50, 118)
ROAD = (-80, 175, -68, -46)

def ground():
    g = mb('Ground'); lines = mb('Ground_Lines')
    # road + verges + sidewalk
    slab(g, ROAD[0], ROAD[1], ROAD[2], ROAD[3], -.4, .4, 'asphalt', .45)
    for x in range(int(ROAD[0]) + 4, int(ROAD[1]), 14): qd(lines, 7, .5, 'y', .03, x, -57, 'yellow', .55)
    for z in (-66.5, -47.5): qd(lines, ROAD[1] - ROAD[0], .4, 'y', .03, (ROAD[0] + ROAD[1]) / 2, z, 'cream', .7)
    bx(g, (ROAD[1] - ROAD[0], .5, .8), ((ROAD[0] + ROAD[1]) / 2, .1, -45.6), 'concrete', .62)
    slab(g, ROAD[0], ROAD[1], -96, -68, -.3, .3, 'dirt', .35)                            # tree-line verge
    # forecourt apron (concrete slabs with joints), lots (asphalt)
    slab(g, -28, 36, -45.2, 8, -.2, .2, 'concrete', .52)
    for x in range(-28, 37, 8): qd(lines, .12, 53, 'y', .01, x, -18.6, 'concrete', .32)
    for z in range(-45, 8, 8): qd(lines, 64, .12, 'y', .01, 4, z, 'concrete', .32)
    slab(g, -70, -28, -45.2, 70, -.2, .2, 'asphalt', .55)          # west lot (garage apron + back-west lot)
    slab(g, 36, 175, -45.2, 50, -.2, .2, 'asphalt', .55)           # east lots (diner, service lane, courtyard base)
    slab(g, -28, 60, 48, 70, -.2, .2, 'asphalt', .5)               # back lot
    slab(g, 25, 36, 6, 50, -.2, .2, 'concrete', .45)               # alley + tunnel west strip (no gaps under walkable floor)
    slab(g, -28, 25, 8, 48, -.2, .2, 'concrete', .4)               # under the shop floor
    slab(g, 45, 175, 50, 130, -.2, .2, 'dirt', .42)                # drive-in field
    for k in range(4): qd(lines, .4, 9, 'y', .01, -60 + k * 6, -30, 'cream', .7)
    for k in range(6): qd(lines, .4, 10, 'y', .01, 88 + k * 10, -52.5 + 4, 'cream', .6) if False else None
    for x in range(-70, -28, 9): qd(lines, .4, 12, 'y', .01, x, 40, 'cream', .55)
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
    slab(r, x0 - 1, x1 + 1, z0 - 1, z1 + 1, SH_H, 1.0, 'concrete', .35)
    bx(r, (x1 - x0 + 2.4, 2.6, .6), (0, SH_H - .2, z0 - 1.2), 'cream', .7)                # parapet / sign band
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
    # ---- Diner (Z4)
    dx0, dx1, dz0, dz1 = DIN
    wall(w, 'x', dx0, dz0, dz1, DI_H, [DOOR(-24)], out=-1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'z', dz0, dx0 - .5, dx1 + .5, DI_H, [WIN(52), WIN(68)], out=-1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'x', dx1, dz0, dz1, DI_H, [DOOR(-30)], out=1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'z', dz1, dx0 - .5, dx1 + .5, DI_H, [WIN(44.5), (74, 4.0, 4.0, 8.0)], out=1, ext=('cream', .62), inn=('cream', .7))
    wall(w, 'x', 68, -18, dz1, DI_H, [DOOR(-12, 7.5)], out=-1, ext=('wall', .5), inn=('wall', .5))           # storeroom
    wall(w, 'z', -18, 68, dx1, DI_H, [], out=-1, ext=('wall', .5), inn=('wall', .5))
    tiles(fl, dx0 + .5, 68, dz0 + .5, dz1 - .5, 2.0, None, ('rubber', .3))
    floor_rect(fl, dx0 + .5, dx1 - .5, dz0 + .5, dz1 - .5, 'cream', .8, .02)
    slab(r, dx0 - 1.5, dx1 + 1.5, dz0 - 1.5, dz1 + 1.5, DI_H, 1.0, 'steel', .4)
    for zz in (dz0 - 1.6, dz1 + 1.6): bx(r, (dx1 - dx0 + 3.2, 1.2, .5), ((dx0 + dx1) / 2, DI_H + .4, zz), 'steel', .75)  # chrome roof edge
    bx(r, (.5, 1.2, dz1 - dz0 + 3.2), (dx0 - 1.6, DI_H + .4, (dz0 + dz1) / 2), 'steel', .75)
    bx(w, (dx1 - dx0 + 1, .8, .2), ((dx0 + dx1) / 2, 9.4, dz0 - .6), 'red', .5)            # red band (road face)
    bx(w, (.2, .8, dz1 - dz0 + 1), (dx0 - .6, 9.4, (dz0 + dz1) / 2), 'red', .5)
    # ---- Car wash tunnel (Z5): entry door north (forecourt), exit west near the south end into the alley
    wx0, wx1, wz0, wz1 = WASH
    wall(w, 'z', wz0, wx0 - .5, wx1 + .5, WA_H, [DOOR(38)], out=-1, ext=('concrete', .55), inn=('blue', .45))
    wall(w, 'z', wz1, wx0 - .5, wx1 + .5, WA_H, [], out=1, ext=('concrete', .55), inn=('blue', .45))
    wall(w, 'x', wx0, wz0, wz1, WA_H, [DOOR(45)], out=-1, ext=('concrete', .55), inn=('blue', .45))
    wall(w, 'x', wx1, wz0, wz1, WA_H, [], out=1, ext=('concrete', .55), inn=('blue', .45))
    floor_rect(fl, wx0 + .5, wx1 - .5, wz0 + .5, wz1 - .5, 'concrete', .3, .02, (4, 3, .12))
    slab(r, wx0 - 1, wx1 + 1, wz0 - 1, wz1 + 1, WA_H, 1.0, 'concrete', .4)
    bx(r, (wx1 - wx0 + 2.4, 3.0, .6), ((wx0 + wx1) / 2, WA_H + 1.0, wz0 - 1.2), 'blue', .5)
    for z in range(int(wz0) + 4, int(wz1) - 2, 8):        # wall strip lights (glow), both sides
        for s in (-1, 1):
            g = FP.box((.12, .25, 5.0), 0); FP.at(g, ((wx0 + .6) if s < 0 else (wx1 - .6), 10.5, z)); mb('Glow_wash').add(g, lambda f: [(U_('white'), .5)] * len(f.loops))
    # ---- Laundromat (Z6, ground-floor end room) + breezeway to the diner
    lx0, lx1, lz0, lz1 = LAUN
    wall(w, 'x', lx0, lz0, lz1, MO_L, [DOOR(-30)], out=-1, ext=('cream', .6), inn=('teal', .6))
    wall(w, 'z', lz0, lx0 - .5, lx1, MO_L, [WIN(90), WIN(100)], out=-1, ext=('cream', .6), inn=('teal', .6))
    wall(w, 'z', lz1, lx0 - .5, lx1, MO_L, [DOOR(95), (101.5, 5.0, 3.0, 8.5)], out=1, ext=('cream', .6), inn=('teal', .6))
    wall(w, 'x', lx1, lz0, lz1, MO_L, [], out=1, ext=('cream', .6), inn=('teal', .6))
    for zz in (-33.5, -26.5): wall(w, 'z', zz, 80.5, 83.5, 9.0, [], out=1 if zz > -30 else -1, ext=('cream', .55), inn=('cream', .55), trim=False)
    slab(r, 80, 84, -34, -26, 9.0, .6, 'steel', .4)
    tiles(fl, lx0 + .5, lx1 - .5, lz0 + .5, lz1 - .5, 2.0, None, ('tile', .48))
    floor_rect(fl, lx0 + .5, lx1 - .5, lz0 + .5, lz1 - .5, 'tile', .66, .02)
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
    for z in range(-4, 45, 12): bx(w, (.5, MO_L - .6, .5), (135.4, (MO_L - .6) / 2, z), 'steel', .45, kill_down=False)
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
    for zc in (62, 80, 98):
        prof = [(zc - 6, -.2), (zc - 2, 1.4), (zc + 1, 1.6), (zc + 4, -.2)]
        g = FP.prism_x([(z, y) for z, y in prof], 72, 156); ramps.add(g, shade('dirt', .48, .2, (8, 4, .08)))

# ================================================================== props + hooks
def dress():
    rng = random.Random(7)
    x0, x1, z0, z1 = SHOP
    # ---- Z1 Shop interior
    place('cooler_bank(4, 3, (2,))', -16.8, z1 - .5, 0, 0, 'Shop', 'coolerA')
    place('cooler_bank(4, 4, (1,))', -6.4, z1 - .5, 0, 0, 'Shop', 'coolerB')
    place('gondola(2, 5.2, True, 1)', -17, 31, 90, 0, 'Shop', 'gondA')
    place('gondola(2, 5.2, True, 2, True, .7)', -7, 31, 90, 0, 'Shop', 'gondB')
    place('checkout()', 15.5, 19.5, E_, 0, 'Shop')
    place('cig_wall()', x1 - .5, 19.5, W_, 0, 'Shop')
    place('coffee_station()', 4.5, z1 - .5, 0, 0, 'Shop')
    place('slush_machine()', 9.0, z1 - 2.4, 0, 3.0, 'Shop') if False else place('slush_machine()', 22.5, 30.0, W_, 0, 'Shop')
    place('fallen_gondola()', 8, 38, 15, 0, 'Shop')
    place('news_rack()', x0 + 1.2, 12.5, E_, 0, 'Shop')
    place('atm()', x0 + 1.5, 27.5, E_, 0, 'Shop')
    place('mop_bucket()', 2.0, 41.0, -30, 0, 'Shop')
    for k, x in enumerate((-8, 8)): place('boarded_glass(5, 6.5, %d)' % (k + 1), x, z0, 0, 2.5, 'Shop', 'bglass%d' % k)
    place('gondola(2, 5.2, False, 5, False, .8)', x1 - .6, 43, W_, 0, 'Shop', 'gondW1')
    place('gondola(2, 5.2, False, 6, False, .75)', x0 + .6, 33.5, E_, 0, 'Shop', 'gondW2')
    place('case_stack(1)', -13, 19.5, 15, 0, 'Shop'); place('case_stack(2)', 5, 31.5, -10, 0, 'Shop')
    for x in (-17, -7): place('aisle_sign()', x, 31, 90, SH_CEIL, 'ShopCeil', 'asign')
    place('convex_mirror()', x0 + 1.2, 9.2, yaw_of(1, 1), SH_CEIL - .2, 'Shop')
    for k, (x, z, yw) in enumerate(((-21.5, z0 + .55, 180), (10.6, z0 + .55, 180), (x0 + .55, 14.5, E_ + 180), (x1 - .55, 27.5, W_ + 180), (-1, z1 - .55, 0))):
        place('poster(2.6, 3.6, %d)' % (k + 1), x, z, yw, 4.2, 'Shop', 'poster%d' % k)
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
        place('window_frame(6, 6, "shop")', x, z, out if out in (N_, S_) else out, 0, 'Frames', 'wfshop')
    # ---- Z2 Garage
    gx0, gx1, gz0, gz1 = GAR
    place('lift_2post(True, "teal")', -36, 6, 0, 0, 'Garage')
    place('oil_stain(1)', -52, 4, 0, 0, 'Garage'); place('oil_stain(2)', -36, 2, 40, 0, 'Garage')
    place('rollup_door(12.4, 11.2, 0.0)', -52, gz0, N_ if False else 0, 0, 'Garage', 'rollC')
    place('workbench(8, 2)', gx0 + .5, 10, W_ + 180, 0, 'Garage')
    for k, x in enumerate((-56, -47)): place('tool_chest(%d)' % (k + 1), x, gz1 - 1.6, S_ + 180, 0, 'Garage')
    place('tire_stack(4, 3)', -29, 27, 0, 0, 'Garage'); place('tire_stack(3, 5)', -31.6, 27.5, 0, 0, 'Garage')
    place('compressor()', -28.5, -6, 90, 0, 'Garage')
    place('gondola(2, 5.2, False, 9, False, .55)', -40, gz1 - .6, 0, 0, 'Garage', 'gondG')
    for k in range(int((gx1 - gx0) / 1.5)):          # corrugated cladding ribs on the inside faces (N + S)
        for zz, sd in ((gz0 + .55, 1), (gz1 - .55, -1)):
            x = gx0 + .8 + k * 1.5
            if zz < 0 and any(abs(x - c) < 6.5 for c in (-52, -36)): continue
            qd(mb('GarageRibs'), .18, GA_H - 1.4, 'z', zz + sd * .01, x, (GA_H + 1.0) / 2, 'steel', .28, flip=sd > 0)
    place('oil_drum("blue", 1)', -59.5, 26.5, 0, 0, 'Garage'); place('oil_drum("red", 2)', -59.5, 23.8, 0, 0, 'Garage')
    for x, z, key in ((-36, 6, 'tube'), (-52, 8, 'tube'), (-44, 22, 'amber')): place('shop_light(8, "%s")' % key, x, z, 90, GA_H - .2, 'Garage', 'slt_' + key)
    light('GarageWorkLamp', -36, 12.6, 6, 'tube', 20, 1.0, 2, shadows=True); light('GarageFill', -52, 12.8, 8, 'tube', 14, .6, 2, flicker=True)
    light('DropLight', -31, 5, 9, 'amber', 10, .7, 2)
    anchor('Zone2_Garage', 'zone', 'Zones', (gx0 + gx1) / 2, 8, (gz0 + gz1) / 2, 0, (gx1 - gx0, 16, gz1 - gz0), Zone=2, Open=False)
    anchor('Door_Garage', 'door', 'Buyables', x0, 0, 20, W_, (6, 9, 1), Kind='Door', Cost=750, Label='OPEN DOOR', Opens=2)
    place('door_slab(6, 9, "metal")', x0, 20, W_, 0, 'Buyables', 'doorM')
    anchor('Shutter_Garage', 'door', 'Buyables', -36, 0, gz0, N_, (12.4, 11.2, 1), Kind='Door', Cost=1000, Label='RAISE SHUTTER', Opens=3)
    place('rollup_door(12.4, 11.2, 0.0)', -36, gz0, 0, 0, 'Buyables', 'rollC')
    for n, z in enumerate((0, 20), 1):
        anchor('Window_2_%d' % n, 'window', 'Windows', gx0, 0, z, W_, (6, 6, 1), Zone=2)
        place('window_frame(6, 6, "garage")', gx0, z, W_, 0, 'Frames', 'wfgar')
    # ---- Z3 Forecourt: canopy, 4 islands x 2 dispensers, pylon, street lights, wrecks
    place('canopy(42, 26, 16, ((-10, -5), (10, -5), (-10, 5), (10, 5)))', 3, -21, 0, 0, 'Forecourt', 'canopy')
    for (ix, iz) in ((-7, -26), (13, -26), (-7, -16), (13, -16)):
        place('pump_island_full(16, 1)', ix, iz, 0, 0, 'Forecourt', 'pumps')
    place('price_pylon()', -22, -42, 20, 0, 'Forecourt')
    for x in (-40, 10, 60, 110, 150): place('street_light(6)', x, -44.5, S_ + 180 if False else 180, 0, 'Street', 'slight')
    place('semi_wreck(2)', -66, -58, 70, 0, 'Street'); place('car("sedan","blue",11,1)', -40, -63, 75, 0, 'Street', 'carA')
    place('car("wagon","cream",12,1)', 68, -58, -100, 0, 'Street', 'carB'); place('jersey_barrier(10)', 82, -50, 90, 0, 'Street')
    place('jersey_barrier(10)', 82, -61, 95, 0, 'Street'); place('car("pickup","red",13,2)', -12, -60, 98, 0, 'Street', 'carC')
    place('car("sedan","teal",14,1)', 26, -36, -20, 0, 'Forecourt', 'carD')
    place('trash_bags(1, 4)', -26, 4, 0, 0, 'Forecourt', 'bags')
    for k, x in enumerate(range(-76, 176, 13)):
        for zz in (-74, -84, -92):
            if rng.random() < .8: place('pine(%d, %d)' % (k % 4, 22 + (k * 7 + int(zz)) % 9), x + rng.uniform(-4, 4), zz + rng.uniform(-3, 3), rng.uniform(0, 360), 0, 'Trees', 'pine%d' % (k % 4))
    for x in (-50, 30, 105, 160): place('power_pole(1)', x, -70, 0, 0, 'Street', 'pole')
    light('CanopyLight1', -5, 15, -21, 'sodium', 16, .9, 3, shadows=True); light('CanopyLight2', 11, 15, -21, 'sodium', 16, .8, 3)
    light('StreetLight1', 10, 21.5, -51, 'sodium', 16, .5, 3); light('StreetLight2', -40, 21.5, -51, 'sodium', 14, .4, 3)
    anchor('Zone3_Forecourt', 'zone', 'Zones', -15, 8, -28, 0, (102, 16, 46), Zone=3, Open=False)
    anchor('Debris_Forecourt', 'debris', 'Buyables', 0, 0, z0, N_, (6, 9, 2), Kind='Debris', Cost=1000, Label='CLEAR DEBRIS', Opens=3)
    place('debris_pile(1, 7)', 0, z0 - 1.6, 0, 0, 'Buyables', 'debA')
    anchor('BoxSpot', 'box', 'Buyables', 3, 0, -21, E_, (5, 3, 2.5))
    for n, (x, z, yw) in enumerate(((-72, -57, E_), (6, -78, S_), (40, -78, S_), (78, -56, W_)), 1):
        anchor('GroundSpawn_3_%d' % n, 'zspawn', 'Spawns', x, 0, z, yw, (2, 2, 2), Zone=3)
    # ---- Z4 Diner
    dx0, dx1, dz0, dz1 = DIN
    place('diner_counter(20, 3)', 55, -16, 180, 0, 'Diner')
    place('backbar(14, 4)', 57.5, dz1 - .5, 0, 0, 'Diner')
    for x in (46, 60, 75): place('booth(1)', x, -35.5, 0, 0, 'Diner', 'booth')
    place('jukebox()', dx1 - 1.5, -21, W_, 0, 'Diner')
    for x in (47, 55, 63): place('pendant()', x, -16, 0, DI_H - .1, 'Diner', 'pend')
    for x in (46, 60, 75): place('pendant()', x, -35.5, 0, DI_H - .1, 'Diner', 'pend')
    place('neon_owl(1.2)', 60, dz0 - 1.2, 0, DI_H + .9, 'Diner')
    place('power_box()', dx1 - .5, -12, W_, 0, 'Diner')
    for k in range(3): place('tire_stack(1, %d)' % (k + 9), 72 + k * 2.6, -8.5, 0, 0, 'Diner', 'tire1') if False else None
    place('oil_drum("teal", 3)', 77, -16, 0, 0, 'Diner'); place('fold_table(6)', 72, -8.2, 0, 0, 'Diner')
    light('DinerPendant1', 55, 9.8, -16, 'amber', 14, .7, 4, power=True, shadows=True); light('DinerPendant2', 60, 9.8, -35, 'amber', 14, .6, 4, power=True)
    light('DinerEmergency', 74, 11, -12, 'emerg', 10, .6, 4); light('NeonOwlSign', 60, 18, -44, 'neon', 16, .8, 4, power=True)
    anchor('Zone4_Diner', 'zone', 'Zones', 60, 6.5, -23, 0, (40, 13, 34), Zone=4, Open=False)
    anchor('Door_Diner', 'door', 'Buyables', dx0, 0, -24, W_, (6, 9, 1), Kind='Door', Cost=1250, Label='OPEN DOOR', Opens=4)
    place('door_slab(6, 9, "metal")', dx0, -24, W_, 0, 'Buyables', 'doorM')
    anchor('PowerSwitch', 'power', 'Buyables', dx1 - 1.2, 4.4, -12, W_, (1.5, 2.5, 1))
    for n, (x, z, out) in enumerate(((52, dz0, N_), (68, dz0, N_), (44.5, dz1, S_)), 1):
        anchor('Window_4_%d' % n, 'window', 'Windows', x, 0, z, out, (6, 6, 1), Zone=4)
        place('window_frame(6, 6, "diner")', x, z, out, 0, 'Frames', 'wfdin')
    # ---- Z5 Car wash + alley + back lot
    wx0, wx1, wz0, wz1 = WASH
    for z, kind in ((12, 'spray'), (20, 'brush'), (28, 'mitter'), (35, 'brush'), (43, 'dryer')):
        place('wash_arch("%s", 13.0, 12.4)' % kind, 38, z, 0, 0, 'CarWash', 'arch_' + kind)
    place('conveyor_rail(40)', 38, 28, 0, 0, 'CarWash')
    place('pay_kiosk()', 34, 1.5, 0, 0, 'CarWash'); place('bollard(3.5)', 41.5, 2, 0, 0, 'CarWash', 'boll')
    place('car("wagon","blue",15,1)', 50, 22, 10, 0, 'Lane', 'carE') if False else None
    place('chainlink(6, 7)', 28, 7.5, 0, 0, 'Lane', 'cl6'); place('jersey_barrier(6)', 28, 6.2, 0, 0, 'Lane', 'jer6')
    for k in range(9):
        if k in (2, 5): continue                    # zombie gaps (player-only border below)
        place('chainlink(10, 7)', -21 + k * 10, 70, 0, 0, 'BackLot', 'cl10')
    place('chainlink(14, 7)', 53.2, 50, 0, 0, 'BackLot', 'cl14')                     # back lot / service lane
    for k in range(4): place('chainlink(10, 7)', 50 + k * 10, -3, 0, 0, 'Lane', 'cl10')            # forecourt / service lane
    for z in (53, 63): place('chainlink(10, 7)', -26, z, 90, 0, 'BackLot', 'cl10')
    place('dumpster("teal")', -10, 64, 180, 0, 'BackLot'); place('dumpster("blue")', 4, 64.5, 175, 0, 'BackLot')
    place('trash_bags(2, 5)', 12, 63, 0, 0, 'BackLot'); place('trash_bags(3, 3)', -18, 54, 0, 0, 'BackLot')
    place('car("sedan","red",16,2)', 30, 60, 80, 0, 'BackLot', 'carF')
    light('WashStrip1', 38, 10.5, 18, 'wash', 14, .6, 5); light('WashStrip2', 38, 10.5, 38, 'wash', 14, .5, 5, flicker=True)
    light('WallPack', 5, 12, 50, 'sodium', 14, .4, 5)
    anchor('Zone5_CarWash', 'zone', 'Zones', 20, 7, 40, 0, (90, 14, 66), Zone=5, Open=False)
    anchor('Door_CarWash', 'door', 'Buyables', 38, 0, wz0, N_, (6, 9, 1), Kind='Door', Cost=1250, Label='OPEN DOOR', Opens=5)
    place('door_slab(6, 9, "metal")', 38, wz0, 0, 0, 'Buyables', 'doorM')
    anchor('Door_ShopBack', 'door', 'Buyables', 17, 0, z1, S_, (6, 9, 1), Kind='Door', Cost=1250, Label='OPEN DOOR', Opens=5)
    place('door_slab(6, 9, "metal")', 17, z1, 0, 0, 'Buyables', 'doorM')
    for n, (x, z) in enumerate(((-6, 76), (24, 76), (44, 66)), 1):
        anchor('GroundSpawn_5_%d' % n, 'zspawn', 'Spawns', x, 0, z, N_, (2, 2, 2), Zone=5)
    # ---- Z6 Laundromat + motel + pool
    lx0, lx1, lz0, lz1 = LAUN
    for k in range(4): place('washer(%d)' % (k % 2), 86.5 + k * 2.6, lz0 + 2, 0, 0, 'Laundry', 'washer%d' % (k % 2))
    for k in range(3): place('dryer_stack(1)', 104.5, -36 + k * 2.8, W_, 0, 'Laundry', 'dryer')
    place('fold_table(8)', 100.5, -24, 90, 0, 'Laundry'); place('laundry_cart()', 92, -21, 20, 0, 'Laundry')
    place('change_machine()', lx0 + 1, -20, E_, 0, 'Laundry')
    for k in range(4): place('washer(%d)' % (k % 2), 90 + k * 2.6, -30.5, 180, 0, 'Laundry', 'washer%d' % (k % 2))
    for k, x in enumerate((112, 124)):
        for lvl in (0, 1): place('motel_unit(%d, %s, %d)' % (lvl, k == 1 and lvl == 0, k + lvl * 3), x, MOT_N[3], S_, lvl * MO_L, 'Motel', 'mu%d%d' % (k, lvl))
    for k, z in enumerate((-4, 8, 20, 32)):
        for lvl in (0, 1): place('motel_unit(%d, %s, %d)' % (lvl, False, k + 5 + lvl), MOT_E[0], z, W_ + 180 + 180, lvl * MO_L, 'Motel', 'me%d%d' % (k % 2, lvl))
    for lvl in (0, 1): place('motel_unit(%d, False, 9)' % lvl, 96, lz1, 180, MO_L if lvl else -100, 'Motel', 'ml%d' % lvl) if lvl else None
    place('ice_vend_alcove()', 134.5, MOT_N[3] + 1.5, 180, 0, 'Motel')
    for x in range(97, 140, 12): place('gallery_rail(11.8)', x, -11.1, 0, MO_L, 'Motel', 'rail')        # gap at stair A (x 84..91)
    for z in range(-10, 34, 12): place('gallery_rail(11.8)', 134.9, z + 6, 90, MO_L, 'Motel', 'rail')        # gap at stair B (z 38..44)
    place('stair(10, 4.5)', 88.5, 4.5, 0, 0, 'Motel', 'stairA')
    COLL.append(((88.5, 9.75, -10.5), (4.6, .5, 2.2)))                                   # landing: stair A top -> north gallery (navmesh link)
    place('stair(10, 4.5)', 120.5, 41.0, yaw_of(1, 0), 0, 'Motel', 'stairB')                      # runs up east onto the east gallery
    place('pool_ladder()', POOL[1] - 4, POOL[3] + .4, 180, .1, 'Pool'); place('diving_board()', 110, POOL[3] + 3.5, 0, .1, 'Pool')
    for k, (x, z, yw) in enumerate(((90, 8, 90), (90, 16, 90), (129, 6, -90), (129, 14, -100), (102, -6, 0))):
        place('lounger(%d)' % (k % 2 + 1), x, z, yw, .1, 'Pool', 'loung%d' % (k % 2))
    place('vacancy_sign()', 150, -50, 0, 0, 'Motel')
    for k in range(6): place('chainlink(10, 6)', 89 + k * 10, 46, 0, 0, 'Courtyard', 'cl10b') if k != 2 else None
    for z in (-6, 4, 14, 24, 41): place('chainlink(10, 6)', 84, z, 90, 0, 'Courtyard', 'cl10b')   # gap at z 34: zombies
    light('LaundryTube', 95, 9, -28, 'tube', 14, .6, 6, flicker=True); light('PoolLamp', 110, 6, 14, 'amber', 16, .5, 6, power=True)
    light('GalleryLamp', 124, 8.5, -13, 'amber', 10, .4, 6); light('VacancySign', 150, 18, -50, 'vacancy', 14, .6, 6)
    anchor('Zone6_Motel', 'zone', 'Zones', 115, 10, 2, 0, (82, 20, 90), Zone=6, Open=False)
    anchor('Door_Motel', 'door', 'Buyables', DIN[1], 0, -30, E_, (6, 9, 1), Kind='Door', Cost=1500, Label='OPEN DOOR', Opens=6)
    place('door_slab(6, 9, "metal")', DIN[1], -30, E_, 0, 'Buyables', 'doorM')
    anchor('PerkSpot', 'perk', 'Buyables', 130, 0, -6, W_, (3, 7, 3))
    for n, x in enumerate((90, 100), 1):
        anchor('Window_6_%d' % n, 'window', 'Windows', x, 0, lz0, N_, (6, 6, 1), Zone=6)
        place('window_frame(6, 6, "motel")', x, lz0, 0, 0, 'Frames', 'wfmot')
    for n, (x, z) in enumerate(((76, 20), (76, 38), (150, 52)), 1):
        anchor('GroundSpawn_6_%d' % n, 'zspawn', 'Spawns', x, 0, z, E_, (2, 2, 2), Zone=6)
    # ---- Z7 Drive-in
    place('screen_tower(64, 30)', 114, DRIVE[3] - 4, 0, 0, 'DriveIn')
    place('screen_glow(64, 30)', 114, DRIVE[3] - 4, 0, 9.0, 'PowerGlow')
    cols = ['blue', 'cream', 'red', 'teal', 'yellow']
    for j, zc in enumerate((62, 80, 98)):
        for i, x in enumerate(range(78, 156, 12)):
            if (i + j) % 3 == 2: place('speaker_post()', x + 6, zc - 4.5, 0, 0, 'DriveIn', 'spk'); continue
            kind = ['sedan', 'wagon', 'pickup'][(i * 2 + j) % 3]; col = cols[(i + 2 * j) % 5]
            place('car("%s","%s",%d,%d,1)' % (kind, col, i + j * 7, 1 + (i + j) % 2), x, zc - 1 + rng.uniform(-.5, .5), 180 + rng.uniform(-8, 8), 1.2, 'DriveIn', 'dc_%s_%s_%d' % (kind, col, (i + j) % 2))
            place('speaker_post()', x + 6, zc - 4.5, 0, 0, 'DriveIn', 'spk')
    place('concession_hut(1)', 73, 58, 0, 0, 'DriveIn')
    for k in range(10):
        if k not in (0, 9): place('chainlink(10, 7)', 66 + k * 10, DRIVE[3] + 2, 0, 0, 'DriveIn', 'cl10')   # zombie gaps at both screen ends
    for z in range(55, 120, 10):
        if z not in (55, 95): place('chainlink(10, 7)', 61, z, 90, 0, 'DriveIn', 'cl10')
        place('chainlink(10, 7)', 166, z, 90, 0, 'DriveIn', 'cl10')
    light('ScreenGlow', 114, 22, DRIVE[3] - 12, 'screen', 16, .6, 7, power=True); light('ConcessionLamp', 70, 7, 51, 'sodium', 12, .5, 7)
    anchor('Zone7_DriveIn', 'zone', 'Zones', 113, 15, 85, 0, (106, 30, 70), Zone=7, Open=False)
    anchor('Debris_DriveIn', 'debris', 'Buyables', 109, 0, 46, S_, (8, 9, 2), Kind='Debris', Cost=2000, Label='CLEAR DEBRIS', Opens=7)
    place('debris_pile(2, 9)', 109, 47, 180, 0, 'Buyables', 'debB')
    anchor('Debris_DriveInGate', 'debris', 'Buyables', 60, 0, 58, E_, (8, 9, 2), Kind='Debris', Cost=2000, Label='CLEAR DEBRIS', Opens=7)
    place('debris_pile(3, 9)', 59, 58, 90, 0, 'Buyables', 'debC')
    for n, (x, z) in enumerate(((68, 124), (158, 124), (52, 96)), 1):
        anchor('GroundSpawn_7_%d' % n, 'zspawn', 'Spawns', x, 0, z, N_, (2, 2, 2), Zone=7)
    # ---- wall guns (Config/WallBuys spots): chalk boards on clear wall faces, facing into the room
    for nm, x, z, yw in (('WallBuy_SMG', 11.0, SHOP[3] - .6, N_), ('WallBuy_Shotgun', GAR[1] - .6, -3.0, W_), ('WallBuy_MG', DIN[0] + .6, -34.0, E_)):
        anchor(nm, 'wallbuy', 'Buyables', x, 5, z, yw, (5, 2, .2))
    # ---- player-only borders (zombies pass): road ends, tree line, east road cut, back-west lot
    for nm, x, z, sx, sz in (('Edge_RoadW', -70, -57, 1, 30), ('Edge_RoadE', 82, -57, 1, 30), ('Edge_Trees', 6, -70, 152, 1),
                             ('Edge_BackW', -26, 58, 1, 22), ('Edge_DriveS', 113, 120, 110, 1), ('Edge_BackS', 14, 70, 90, 1),
                             ('Edge_CourtW', 84, 34, 1, 10), ('Edge_DriveW', 61, 95, 1, 10), ('Edge_GarageW', -66, -12, 8, 1)):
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

ground(); buildings(); dress()
for i, (c, s) in enumerate(COLL):
    anchor('Wall%03d' % i, 'collider', 'Colliders', c[0], c[1], c[2], 0, [round(v, 3) for v in s])
for name, m in MBS.items():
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
             'cream': 'SmoothPlastic', 'teal': 'SmoothPlastic', 'yellow': 'SmoothPlastic'}, 'Static_Walls': {'steel': 'CorrodedMetal'},
             'Static_Floors': {'tile': 'SmoothPlastic'}, 'Static_Pool': {'teal': 'Concrete', 'cream': 'Concrete'}}
try:
    RM.preview(FP.PAL, F.materials()['pal'], MATERIALS, skip=('Sky',), overrides=OVERRIDES)
except Exception as e: print('RM preview skipped', e)
RM.write_map(FP.PAL, MATERIALS, os.path.join(HERE, 'material_map.json'), overrides=OVERRIDES)
json.dump({'anchors': ANCHORS, 'spawn': [0, 0, 26]}, open(os.path.join(HERE, 'anchors.json'), 'w'), indent=1)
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
