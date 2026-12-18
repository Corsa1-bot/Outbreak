# Map 3 "The Lab": WHERE the kits go (the depth pass, the lights, the FX anchors), from the one layout (lab_layout.py).
#   python maps/Lab/lab_dress.py  ->  src/server/Build/LabDressLayout.luau (Dress, Parts, Lights, FX), placed by
#   Build/BuildLab.dress(): kit L (lab_kit.py: walls / ceilings / core) and kit M (lab_props.py: zone props) cloned many
#   times (one mesh each: instancing).
# Rules (dawn-build + the PLAN): every wall a player faces = 3 bands (WallLo dado + recessed tiled field, WallHi ribbed
# precast stacked to the roof) in bays of 12-16 with a steel pilaster between; ceilings = 3 layers (the shell slab, the
# CeilBay girder/ribs/tray/troffer, a duct run); light POOLS (every other bay lit, darkness between); per-zone light groups
# Backup (amber, dim, on at no power) / Main (cool white, the power state) / Accent (the zone's colour: tanks, racks, UV).
import math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import lab_layout as L
from lab_layout import CORE, R_IN, PIT, RING0, RING18, RING36, CROOF, COL_R, polar

DRESS, PARTS, LIGHTS, FX = [], [], [], []
BW, BH = 14.0, 10.0
WALL_LO = ('WallLoA', 'WallLoA', 'WallLoB', 'WallLoA', 'WallLoC', 'WallLoB')
rng = random.Random(3)
# per-zone tint on the architecture kit (the props keep their own colours): decon clinical, wing cold, cafe warm, server dark
TINT = {1: (1, 1, 1), 2: (1.12, 1.12, 1.1), 3: (.86, .94, .98), 4: (1.08, 1.0, .9), 5: (.7, .76, .82), 6: (.9, .92, .92), 7: (.78, .8, .86),
        8: (.96, .98, .98), 9: (.8, .8, .8)}
MAIN, BACKUP = (205, 222, 255), (255, 150, 70)
ACCENT = {2: (170, 120, 255), 3: (60, 220, 200), 4: (255, 196, 140), 5: (60, 200, 255), 6: (70, 190, 255), 7: (255, 200, 150), 8: (255, 170, 80), 9: (255, 170, 80)}


def put(k, c, yaw=0.0, zone=0, sx=1.0, sy=1.0, kit='L', sz=1.0, **attrs):
    DRESS.append(dict(k=k, kit=kit, c=[round(v, 3) for v in c], yaw=round(yaw % 360, 3), sx=round(sx, 3), sy=round(sy, 3), sz=round(sz, 3), zone=zone, attrs=attrs or None))


def light(zone, group, pos, col, b, r, kind='Spot', face='Bottom', ang=110, sh=False, flicker=False):
    LIGHTS.append(dict(zone=zone, group=group, pos=[round(v, 3) for v in pos], col=col, b=b, r=min(60, r), k=kind, sh=sh, n='Lab%s' % group,
                       face=face if kind != 'Point' else None, ang=ang if kind == 'Spot' else None, flicker=flicker))


def fx(kind, zone, c, s=(2, 2, 2), yaw=0.0, **attrs):
    FX.append(dict(n='FX_%s_%d' % (kind, len(FX)), kind=kind, zone=zone, c=[round(v, 3) for v in c], s=list(s), yaw=yaw, attrs=attrs or None))


def glass(name, zone, c, s, yaw=0.0, cyl=False, collide=True):
    PARTS.append(dict(n=name, zone=zone, c=[round(v, 3) for v in c], s=list(s), yaw=yaw, cyl=cyl, cc=collide, m='SmoothPlastic', col=(110, 150, 158), tr=.7))


def steel(name, zone, c, s, yaw=0.0, col=(70, 76, 82), m='Metal', collide=True):
    PARTS.append(dict(n=name, zone=zone, c=[round(v, 3) for v in c], s=list(s), yaw=yaw, cyl=False, cc=collide, m=m, col=col, tr=0))


# ----------------------------------------------------------------------------------------------- walls (3 bands, bays)
SIDES = {'N': (0, lambda r: r[3], 'x'), 'S': (180, lambda r: r[2], 'x'), 'W': (90, lambda r: r[1], 'z'), 'E': (270, lambda r: r[0], 'z')}
INTO = {'N': (0, -1), 'S': (0, 1), 'W': (-1, 0), 'E': (1, 0)}


def blocked(holes, u0, u1, y0, y1):
    return any(h[0] < u1 - .3 and h[1] > u0 + .3 and h[2] < y1 - .3 and h[3] > y0 + .3 for h in holes)


def dress_wall(name, zone, side, r, f, top, holes):
    yaw, at, axis = SIDES[side]; line = at(r); dx, dz = INTO[side]
    u0, u1 = (r[0], r[1]) if axis == 'x' else (r[2], r[3])
    n = max(1, round((u1 - u0) / BW)); w = (u1 - u0) / n; sx = w / BW
    if sx < .78: return
    def pos(u, y, out=.03):
        return (u, y, line + dz * out) if axis == 'x' else (line + dx * out, y, u)
    tint_seed = int(abs(line) * 7 + u0)
    for i in range(n):
        a, b = u0 + i * w, u0 + (i + 1) * w; m = (a + b) / 2
        if not blocked(holes, a, b, f, f + BH):
            put(WALL_LO[(tint_seed + i) % len(WALL_LO)], pos(m, f), yaw, zone, sx)
        y = f + BH
        while top - y >= 4.0:
            h = min(BH, top - y); sy = h / BH
            if not blocked(holes, a, b, y, y + h): put('WallHi' if y < f + BH + 1 else 'WallHiPlain', pos(m, y), yaw, zone, sx, sy)
            y += BH
    for i in range(n + 1):                                                    # pilasters on the bay joints (not the corners)
        u = u0 + i * w
        if i in (0, n) or any(h[0] - 1 < u < h[1] + 1 and h[2] < f + 2 for h in holes): continue
        y = f
        while top - y >= 2.0:
            h = min(BH, top - y)
            if not blocked(holes, u - 1, u + 1, y, y + h): put('Pilaster', pos(u, y), yaw, zone, 1, h / BH)
            y += BH


# the wing's south wall is built by hand (LabZ1's window wall sits in it): its two wings + over the decon stair's mouth
dress_wall('Wing', 3, 'S', (-100.0, 90.0, L.WZ0, L.WZ1), L.WF, L.WR, [(-24.1, 24.1, L.WF - 1, L.WR + 2), (L.ST_X0 - 1, L.ST_X1 + 1, L.WF, L.WF + 12)])

# ----------------------------------------------------------------------------------------------- ceilings (layers 2 + 3)
CEILS = [b for b in L.BOXES if b['k'] == 'ceil' and b.get('shape') != 'cyl' and not b['yaw']]


def ceil_at(x, z, f):
    ys = [b['c'][1] - b['s'][1] / 2 for b in CEILS if abs(x - b['c'][0]) < b['s'][0] / 2 - .5 and abs(z - b['c'][2]) < b['s'][2] / 2 - .5]
    ys = [y for y in ys if y >= f + 9]
    return min(ys) if ys else None


def dress_ceiling(name, zone, r, f, lit=True):
    x0, x1, z0, z1 = r; W, D = x1 - x0, z1 - z0
    along_x = W >= D
    nu, nv = max(1, round((W if along_x else D) / BW)), max(1, round((D if along_x else W) / BW))
    su, sv = (W if along_x else D) / nu / BW, (D if along_x else W) / nv / BW
    if min(su, sv) < .7: return
    yaw = 0 if along_x else 90
    for i in range(nu):
        for j in range(nv):
            u, v = (i + .5) / nu, (j + .5) / nv
            x, z = (x0 + u * W, z0 + v * D) if along_x else (x0 + v * W, z0 + u * D)
            y = ceil_at(x, z, f)
            if y is None: continue
            put('CeilBay', (x, y - .02, z), yaw, zone, su if along_x else sv, 1)
            if not lit: continue
            h = y - f; lx, lz = (x - 3.0 * su, z - 3.5 * sv) if along_x else (x + 3.5 * sv, z - 3.0 * su)   # the troffer's lens
            if (i + j) % 2 == 0:
                light(zone, 'Main', (lx, y - 3.6, lz), MAIN, 1.1 if h < 26 else 1.6, h + 10, ang=100, sh=(i + j) % 6 == 0,
                      flicker=rng.random() < .16)
            elif (i + 2 * j) % 4 == 1:
                light(zone, 'Backup', (lx, y - 3.6, lz), BACKUP, .75, max(h + 18, 42), ang=120)
        if nv >= 2 and i % 1 == 0:                                           # one duct run down the room, a third across
            x, z = (x0 + (i + .5) / nu * W, z0 + D / 3) if along_x else (x0 + W * 2 / 3, z0 + (i + .5) / nu * D)
            y = ceil_at(x, z, f)
            if y is not None: put('Duct', (x, y - .06, z), 90 if along_x else 0, zone, 1, 1, sz=su if along_x else sv)


for name, R in L.ROOMS.items():
    if not R.get('r') or R['zone'] in (1, 6) or name in ('Lift', 'DeconStair'): continue   # (the stair shaft runs under both corridors)
    r, f, top = R['r'], R['f'], R['top']; holes = R.get('holes') or {}; skip = R.get('skip', '')
    wf = R.get('wf'); f0 = f if wf is None or wf >= f else f   # walls start at the room's floor
    for sd in 'NSWE':
        if sd in skip: continue
        dress_wall(name, R['zone'], sd, r, f0, top, holes.get(sd, []))
    dress_ceiling(name, R['zone'], r, f)

# ----------------------------------------------------------------------------------------------- the Reactor Core
HOLE_TH = (0, 45, 90, 180, 270)
def near(th, lst, d): return any(abs((th - t + 180) % 360 - 180) < d for t in lst)
FLIGHTS = [(90, 52, 44, (RING0,)), (270, 52, 44, (RING0,)), (160, 52.5, 34, (RING0, RING18)), (340, 52.5, 34, (RING0, RING18)),
           (110, 56, 34, (RING18, RING36)), (250, 56, 34, (RING18, RING36))]
for ry, rin in ((RING0, 56.0), (RING18, 60.0), (RING36, 60.0)):
    chord = 2 * (rin + .3) * math.sin(math.radians(2.5))
    for k in range(72):
        th = 2.5 + k * 5
        if ry == RING0 and near(th, (45, 135, 225, 315), 6): continue
        if any(ry in rs and near(th, [ft], math.degrees((L_ / 2 + 10) / rc)) for ft, rc, L_, rs in FLIGHTS): continue
        put('Rail', polar(rin + .3, th, ry), th, 6, chord / 6.0)   # local x = the tangent
        if k % 6 == 0: light(6, 'Backup', polar(rin + .6, th, ry + 3.8), BACKUP, .7, 14, 'Point')
    if ry != RING0:
        for k in range(24):
            th = 7.5 + k * 15
            if near(th, HOLE_TH, 12): continue
            put('RingBrace', polar(R_IN - .05, th, ry - .8), th, 6)
for k in range(18):                                                            # wall ribs every 20 degrees, pit to roof
    th = 12.5 + k * 20
    if near(th, HOLE_TH, 12) or near(th, (0,), 28): continue
    y = PIT
    while CROOF - y >= 2:
        h = min(BH, CROOF - y); put('Pilaster', polar(R_IN * math.cos(math.radians(2.5)) - .03, th, y), th, 6, 1, h / BH); y += BH
# the containment column: 32 across, bolted bands, 12 steel ribs, tinted panels (collide: nobody walks into the cage)
for k in range(7): put('ColBand', (CORE[0], PIT + 4 + k * 18, CORE[1]), 0, 6)
for k in range(12):
    th = k * 30; c = polar(COL_R + .55, th, (PIT + CROOF) / 2); steel('ColRib_%d' % k, 6, c, (1.2, CROOF - PIT, 1.1), th)
for k in range(12):                                                            # the panes between the ribs
    th = k * 30 + 15; c = polar(COL_R * math.cos(math.radians(15)), th, (PIT + CROOF) / 2)
    glass('ColPane_%d' % k, 6, c, (2 * COL_R * math.sin(math.radians(15)) - 1.0, CROOF - PIT, .4), th)
for h in L.HOOKS:
    if h['kind'] == 'Clamp': put('Clamp', h['pos'], h['yaw'], 6, Hook=h['name'])
    if h['kind'] == 'Clamp':
        th = (h['yaw'] - 180) % 360; tip = polar(COL_R + .2, th, h['pos'][1])
        fx('Arcs', 6, h['pos'], (1, 1, 1), h['yaw'], To=tip, Rate=.7)
# core lights: high bays round the roof, the pit glow (Accent), the column's under-light
for k in range(8):
    th = 22.5 + k * 45; light(6, 'Main', polar(46, th, CROOF - 2), MAIN, 2.2, 60, ang=70, sh=k % 2 == 0, flicker=k == 5)
light(6, 'Accent', polar(COL_R + 3, 0, PIT + .6), ACCENT[6], 2.4, 50, face='Top', ang=80, sh=True)
light(6, 'Accent', polar(COL_R + 3, 180, PIT + .6), ACCENT[6], 2.4, 50, face='Top', ang=80)
fx('PoolGlow', 6, (CORE[0], PIT + 4, CORE[1]), (90, 8, 90))
fx('Fog', 6, (CORE[0], PIT + 1.5, CORE[1]), (100, 3, 100))
fx('Dust', 6, (CORE[0], -10, CORE[1]), (120, 60, 120), Rate=.6)
for th in (30, 150, 210, 330): fx('Steam', 6, polar(R_IN - .6, th, RING18 + 9), (1, 1, 1), th, Rate=.8)
for th in (75, 285): fx('Drip', 6, polar(64, th, RING36 - 1), (1, 1, 1), Floor=RING18)
for th in (100, 260): fx('Beacon', 6, polar(R_IN - .4, th, RING0 + 12), (1, 1.2, 1), th)
put('Crates', polar(66, 30, RING0), 210, 6, kit='M'); put('DebrisA', polar(62, 200, RING0), 40, 6, kit='M'); put('DebrisB', polar(30, 300, PIT), 0, 6, kit='M')

# ----------------------------------------------------------------------------------------------- zone props + their FX
F, WF = L.F, L.WF
# 2 Decon Halls: shower arches down c1 / c2 / U1, lockers + a gurney in the control hub, UV accent
for x in (-44, -62, -80):
    put('DeconArch', (x, F, 191), 90, 2, kit='M'); fx('Shower', 2, (x, F + 6, 191), (3, 12, 12), 90)
    light(2, 'Accent', (x, F + 11, 191), ACCENT[2], .45, 10, 'Point')
for x in (-62, -80): put('DeconArch', (x, F, 159), 90, 2, kit='M'); fx('Shower', 2, (x, F + 6, 159), (3, 12, 12), 90)
put('DeconArch', (-98, F, 176), 0, 2, kit='M'); fx('Shower', 2, (-98, F + 6, 176), (12, 12, 3))
for z in (174, 183): put('Lockers', (-126, F, z), 270, 2, kit='M')
put('Gurney', (-112, F, 208), 75, 2, kit='M'); put('DebrisA', (-118, F, 196), 20, 2, kit='M'); put('DebrisB', (-70, F, 160), 90, 2, kit='M')
fx('Drip', 2, (-55, L.DR - .5, 189), Floor=F); fx('Sparks', 2, (-104.5, F + 9, 205), (1, 1, 1), 270, Floor=F); fx('Dust', 2, (-116, F + 10, 190), (18, 16, 48), Rate=.5)
fx('Gas', 2, (-40, F - 17, 196), (10, 3, 10))                                # the stair well's sump
# 3 Specimen Wing: the tanks on their hooks (the burst ones broken), benches between the rows, fog on the sunken floor
BURST = {(round(s['pos'][0]), round(s['pos'][2])) for s in L.SPAWNS if s['attrs'].get('Burst')}
for h in L.HOOKS:
    if h['kind'] not in ('Tank', 'TankBig'): continue
    x, y, z = h['pos']; big = h['kind'] == 'TankBig'; sc = 2.6 if big else 1.0
    if (round(x), round(z)) in BURST:
        put('TankBroken', (x, y, z), rng.uniform(0, 360), 3, kit='M', Hook=h['name']); fx('Gas', 3, (x, y + 1, z), (10, 2, 10), Rate=.6)
        fx('Drip', 3, (x + 2, y + 11.5, z), Floor=y)
    else:
        put('Tank', (x, y, z), rng.choice((0, 90, 180, 270)), 3, sc, sc, kit='M', sz=sc, Hook=h['name'])
        glass('TankGlass_' + h['name'], 3, (x, y + 6.7 * sc, z), (9.8 * sc, 6.4 * sc, 6.4 * sc), 0, cyl=True)
        fx('TankLife', 3, (x, y + 6.7 * sc, z), (5.6 * sc, 9.2 * sc, 5.6 * sc), Rate=1.4 if big else 1)
        light(3, 'Accent', (x, y + 1.2 * sc, z), ACCENT[3], 1.2 if big else .7, 12 * sc, 'Point')
for x, z, yaw in ((-37, 227, 0), (37, 227, 0), (-55, 245, 180), (55, 245, 180), (-73, 263, 180), (19, 263, 180)):
    put('LabBench', (x, WF, z), yaw, 3, kit='M')
put('Gurney', (-12, WF, 226), 15, 3, kit='M'); put('Gurney', (70, WF, 262), 100, 3, kit='M')
for x in (-72, -62): put('Lockers', (x, WF, L.WZ0), 180, 3, kit='M')
put('Crates', (-92, WF, 212), 30, 3, kit='M'); put('Crates', (82, WF, 210), -20, 3, kit='M')
for x, z in ((-50, 230), (30, 248), (-18, 262), (62, 236)): put('DebrisA' if x % 2 else 'DebrisB', (x, WF, z), rng.uniform(0, 360), 3, kit='M')
fx('Fog', 3, (-5, WF + 1.5, 236), (180, 3, 60)); fx('Steam', 3, (-99.4, WF + 30, 240), (1, 1, 1), 270); fx('Steam', 3, (89.4, WF + 30, 228), (1, 1, 1), 90)
fx('Sparks', 3, (60, WF + 20, 269.4), (1, 1, 1), 0, Floor=WF); fx('Beacon', 3, (-99.4, WF + 14, 215), (1, 1.2, 1), 270)
fx('Coolant', 3, (-88, WF + 12, 268.6), (1, 1, 1), 0, Floor=WF)
# 4 Cafeteria: tables (two overturned), the counter on the kitchen wall, vending machines, the kitchen's steam
for x, z, k in ((98, 326, 'CafeTable'), (98, 344, 'CafeTable'), (98, 374, 'CafeTableTipped'), (140, 318, 'CafeTable'), (152, 334, 'CafeTable'),
                (140, 348, 'CafeTableTipped'), (110, 300, 'CafeTable')):
    put(k, (x, F, z), rng.uniform(-6, 6) if k == 'CafeTable' else rng.uniform(0, 360), 4, kit='M')
put('Counter', (131.4, F, 376), 90, 4, kit='M')
for x in (95, 100.5): put('Vending', (x, F, L.CZ1), 0, 4, kit='M'); light(4, 'Accent', (x, F + 5, L.CZ1 - 2.5), (190, 230, 255), .6, 8, 'Point')
put('Crates', (156, F, 370), 0, 4, kit='M'); put('DebrisB', (122, F, 310), 30, 4, kit='M')
fx('Steam', 4, (163.4, F + 14, 372), (1, 1, 1), 90); fx('Drip', 4, (110, L.CR - .5, 352), Floor=F); fx('Dust', 4, (124, F + 20, 340), (36, 24, 36), Rate=.7)
fx('Sparks', 4, (100.5, F + 7.5, L.CZ1 - 3.2), (1, 1, 1), 0, Floor=F)
# 5 Server Room: two blocks of rack rows (cold aisles between), cross-aisles kept for the routes, consoles at the terminals
for z0 in (450.0, 474.0):
    for x0, x1 in ((-18.0, -5.0), (5.0, 30.0), (50.0, 68.0), (78.0, 96.0)):
        x = x0
        while x <= x1:
            put('Rack', (x, F, z0), 180, 5, kit='M'); put('Rack', (x, F, z0 + 8), 0, 5, kit='M'); x += 2.7
        fx('ColdAisle', 5, ((x0 + x1) / 2, F + 1.5, z0 + 4), (x1 - x0 + 2, 3, 4))
        light(5, 'Accent', ((x0 + x1) / 2, F + 9.6, z0 + 4), ACCENT[5], .8, 14, 'Point')
for h in L.HOOKS:
    if h['kind'] == 'Terminal':
        x, y, z = h['pos']; t = math.radians(h['yaw'])
        put('Console', (x - math.sin(t) * 3, y, z - math.cos(t) * 3), h['yaw'] + 180, 5, kit='M', Hook=h['name'])
        fx('Screen', 5, (x - math.sin(t) * 3.5, y + 4.2, z - math.cos(t) * 3.5), (5, 1.6, .2), h['yaw'] + 180)
fx('Sparks', 5, (-59.4, F + 16, 480), (1, 1, 1), 270, Floor=F); fx('Steam', 5, (129.4, F + 26, 450), (1, 1, 1), 90); fx('Beacon', 5, (60, F + 20, 495.4), (1, 1.2, 1), 0)
fx('Dust', 5, (35, F + 24, 466), (150, 30, 50), Rate=.5)
for x in [-34.5 + k * 5.6 for k in range(24)]:                              # the catwalk's open edge (stair mouths left open)
    if 98 < x < 114 or -33 < x < -19: continue
    put('Rail', (x, L.CW, 486.3), 0, 5, 5.6 / 6.0)
# 7 Observatory: consoles along the glass, its screens; 9 the lift cage + platform
for x in (-14, 0, 14):
    put('Console', (x, L.OBS_Y, 402), 180, 7, kit='M'); fx('Screen', 7, (x, L.OBS_Y + 4.2, 401.5), (5, 1.6, .2), 180)
light(7, 'Accent', (0, L.OBS_Y + 2, 399), ACCENT[7], .8, 16, 'Point')
for k in range(6): put('LiftCage', (0, L.OBS_Y + k * 10, 447), 0, 9, kit='M')
put('LiftPlatform', (0, L.OBS_Y, 447), 0, 9, kit='M', Hook='LiftPlatform')
light(9, 'Main', (0, L.OBS_Y + 58, 447), MAIN, 1.4, 60, ang=60, sh=True); light(9, 'Backup', (11, L.OBS_Y + 8, 458), BACKUP, .6, 12, 'Point')
fx('Sparks', 9, (12.4, L.OBS_Y + 30, 450), (1, 1, 1), 90, Floor=L.OBS_Y); fx('Dust', 9, (0, L.OBS_Y + 30, 447), (22, 56, 22), Rate=.5)
# 8 East Long Hall: a gurney, debris, drips, a beacon at the blast door
put('Gurney', (-93.4, F, 360), 90, 8, kit='M'); put('DebrisA', (-117, F, 268), 0, 8, kit='M'); put('DebrisB', (-89, F, 420), 60, 8, kit='M')
fx('Drip', 8, (-117, L.HR - .5, 250), Floor=F); fx('Drip', 8, (-89, L.HR - .5, 336), Floor=F); fx('Beacon', 8, (-110.6, F + 16, 222), (1, 1.2, 1), 90)
fx('Fog', 8, (-89, F + 1.5, 380), (14, 3, 120)); fx('Sparks', 8, (-82.6, F + 11, 400), (1, 1, 1), 90, Floor=F)


GRIME = [[R['r'][0], R['r'][1], R['r'][2], R['r'][3], R['f']] for n, R in L.ROOMS.items() if R.get('r') and R['zone'] != 1]


def lua(v):
    return L.lua(v)


if __name__ == '__main__':
    out = ['-- GENERATED by maps/Lab/lab_dress.py: the kit placements (L = lab_kit.py, M = lab_props.py), extra parts (glass, column),',
           '-- the light groups (Backup / Main / Accent per zone) and the FX anchors. Consumed by Build/BuildLab.dress().', 'local D = {}']
    out.append('-- Dress rows: {module, kit, x, y, z, yaw, sx, sy, sz, zone, attrs?}')
    out += ['D.Dress = {'] + ['\t{"%s", "%s", %s},' % (d['k'], d['kit'], ', '.join(lua(round(v, 2)) for v in (*d['c'], d['yaw'], d['sx'], d['sy'], d['sz'], d['zone']))
                                                       + (', ' + lua(d['attrs']) if d['attrs'] else '')) for d in DRESS] + ['}']
    out.append('D.GrimeAreas = %s' % lua(GRIME))
    for key, arr in (('Parts', PARTS), ('Lights', LIGHTS), ('FX', FX)):
        out += ['D.%s = {' % key] + ['\t%s,' % lua(e) for e in arr] + ['}']
    out.append('return D')
    open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'LabDressLayout.luau'), 'w', encoding='utf-8', newline='\n').write('\n'.join(out) + '\n')
    from collections import Counter
    print('dress', len(DRESS), dict(Counter(d['k'] for d in DRESS)), 'parts', len(PARTS), 'lights', len(LIGHTS), dict(Counter(l['group'] for l in LIGHTS)), 'fx', len(FX))
