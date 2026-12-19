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
WALL_LO = ('WallLoA', 'WallLoD', 'WallLoB', 'WallLoE', 'WallLoA', 'WallLoC', 'WallLoD', 'WallLoB', 'WallLoE')   # (5 kit variants, no device baked in: pass 1)   # (no two neighbours the same, the wrap too: map3 round 3 'pure repeats')
rng = random.Random(3)
# per-zone tint on the architecture kit (the props keep their own colours): decon clinical, wing cold, cafe warm, server dark
TINT = {1: (1, 1, 1), 2: (1.12, 1.12, 1.1), 3: (.86, .94, .98), 4: (1.08, 1.0, .9), 5: (.7, .76, .82), 6: (.9, .92, .92), 7: (.78, .8, .86),
        8: (.96, .98, .98), 9: (.8, .8, .8)}
MAIN, BACKUP = (205, 222, 255), (255, 150, 70)
ZLIGHT = {5: ((150, 188, 255), .55, .6)}   # per zone (Main colour, Main x, Backup x): the server room colder + lower (research V14)
ACCENT = {2: (170, 120, 255), 3: (60, 220, 200), 4: (255, 196, 140), 5: (60, 200, 255), 6: (70, 190, 255), 7: (255, 200, 150), 8: (255, 170, 80), 9: (255, 170, 80)}


def put(k, c, yaw=0.0, zone=0, sx=1.0, sy=1.0, kit='L', sz=1.0, **attrs):
    if k == 'Pilaster':   # .04 over + under its band: its caps never share the modules' band planes (preship zfight)
        t_ = math.radians(yaw); c = (c[0] - .12 * math.sin(t_), c[1] - .04, c[2] - .12 * math.cos(t_)); sy = sy + .08 / BH   # (+.12 proud: .07 still met the WallHi frame, pass 1: 198 pairs)
    if k == 'Lockers':    # their backs sat on the wall modules' face (preship zfight; map3 round 3 "lockers stuck in wall"): .3 off
        t_ = math.radians(yaw); c = (c[0] - .3 * math.sin(t_), c[1], c[2] - .3 * math.cos(t_))
    DRESS.append(dict(k=k, kit=kit, c=[round(v, 3) for v in c], yaw=round(yaw % 360, 3), sx=round(sx, 3), sy=round(sy, 3), sz=round(sz, 3), zone=zone, attrs=attrs or None))


def light(zone, group, pos, col, b, r, kind='Spot', face='Bottom', ang=110, sh=False, flicker=False, fix=None, yaw=0.0):
    """fix = the fixture Build/LabPolish draws at the light (cage: a caged lamp under a deck / on a wall; flood: a wall
    floodlight), yaw = which way a wall fixture faces (its back to the wall)"""
    LIGHTS.append(dict(zone=zone, group=group, pos=[round(v, 3) for v in pos], col=col, b=b, r=min(60, r), k=kind, sh=sh, n='Lab%s' % group,
                       face=face if kind != 'Point' else None, ang=ang if kind == 'Spot' else None, flicker=flicker, fix=fix, yaw=yaw if fix else None))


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
    # a wall with a DOOR in it is fitted round the door (map3 round 3: "above some doors theres a gap" - the bay a door cut
    # stayed bare up to the ceiling, and a joint pilaster ran through the door frame): bays between the openings, jamb
    # pilasters 1.5 clear of the frame, a lintel band from the door head to the band top
    if any(h[2] <= f + 1 and h[3] - h[2] >= 7 and h[3] < top - 2 for h in holes):
        return dress_wall2(name, zone, side, r, f, top, holes, 3.0)
    yaw, at, axis = SIDES[side]; line = at(r); dx, dz = INTO[side]
    u0, u1 = (r[0], r[1]) if axis == 'x' else (r[2], r[3])
    n = max(1, round((u1 - u0) / BW)); w = (u1 - u0) / n; sx = w / BW
    if sx < .78: return
    def pos(u, y, out=.03):
        return (u, y, line + dz * out) if axis == 'x' else (line + dx * out, y, u)
    tint_seed = int(abs(line) * 7 + u0)
    # a bay cut by a high opening (a core viewport: off the floor, 8+ tall) keeps the part beside it dressed (map3-leftovers:
    # HallB's 12 studs beside its viewport were bare); windows and doors keep their own surrounds
    vp = [h for h in holes if h[2] > f + 1 and h[3] - h[2] > 8]
    def fill(a, b, y, h, k):
        if blocked([h_ for h_ in holes if h_ not in vp], a, b, y, y + h): return
        for p, q in spans(a, b, y, y + h, vp, 1.0):
            if q - p >= .78 * BW: put(k, pos((p + q) / 2, y), yaw, zone, (q - p) / BW, h / BH)
            elif q - p >= 3: put('WallHiPlain', pos((p + q) / 2, y), yaw, zone, (q - p) / BW, h / BH)
    for i in range(n):
        a, b = u0 + i * w, u0 + (i + 1) * w; m = (a + b) / 2
        if not blocked(holes, a, b, f, f + BH):
            put(WALL_LO[(tint_seed + i) % len(WALL_LO)], pos(m, f), yaw, zone, sx)
        else: fill(a, b, f, BH, WALL_LO[(tint_seed + i) % len(WALL_LO)])
        y = f + BH
        while top - y >= .5:                                                  # (a short top band too: plain, .04 under the ceiling - the bare strip under it, pass 2 G24)
            h = min(BH, top - y); h = h if h >= 4.0 else h - .04; sy = h / BH
            k = ('WallHi', 'WallHiPlain')[(i + round((y - f) / BH)) % 2] if h >= 4.0 else 'WallHiPlain'   # (alternating along the row and up it: no identical neighbours, pass 1 R4)
            if not blocked(holes, a, b, y, y + h): put(k, pos(m, y), yaw, zone, sx, sy)
            else: fill(a, b, y, h, k)
            y += BH
    for i in range(n + 1):                                                    # pilasters on the bay joints (not the corners)
        u = u0 + i * w
        if i in (0, n) or any(h[0] - 1 < u < h[1] + 1 and h[2] < f + 2 for h in holes): continue
        y = f
        while top - y >= .5:
            h = min(BH, top - y); h = h if h >= 4.0 else h - .12          # (its +.04 caps stay under the ceiling)
            if not blocked(holes, u - 1, u + 1, y, y + h): put('Pilaster', pos(u, y), yaw, zone, 1, h / BH)
            y += BH


def spans(u0, u1, y0, y1, holes, m):
    """the wall run u0..u1 in the band y0..y1 minus every hole crossing the band (widened by m for its jamb pilaster)"""
    out, a = [], u0
    for c0, c1 in sorted((h[0] - m, h[1] + m) for h in holes if h[2] < y1 - .3 and h[3] > y0 + .3):
        if c0 > a: out.append((a, min(c0, u1)))
        a = max(a, c1)
    if a < u1: out.append((a, u1))
    return [(p, q) for p, q in out if q - p > .5]


def dress_wall2(name, zone, side, r, f, top, holes, m=2.2):
    """dress_wall with the bays fitted to the runs BETWEEN openings (sx .78-1.25), a steel pilaster as the jamb at every
    opening edge, a lintel band over an opening that stops 4+ under the band top (lead review 2026-12-18: the hub W wall,
    the wing's piers by the S viewport and the kitchen were bare where the even 14-bay split hit a hole)"""
    yaw, at, axis = SIDES[side]; line = at(r); dx, dz = INTO[side]
    u0, u1 = (r[0], r[1]) if axis == 'x' else (r[2], r[3])
    def pos(u, y, out=.03):
        return (u, y, line + dz * out) if axis == 'x' else (line + dx * out, y, u)
    seed, band, y = int(abs(line) * 7 + u0), 0, f
    # one joint grid for every band (map3 round 3: "dorm-side pilasters aligned to the bay grid" - each band split its own
    # runs, so the pilasters of the band over a door row stood off the ones under them): the lowest band's joints + every
    # jamb line cut the bands above, so a pilaster runs floor to ceiling on one line
    grid = sorted({e for h_ in holes for e in (h_[0] - m / 2, h_[1] + m / 2) if u0 + 1 < e < u1 - 1})
    while top - y >= .5:
        h = min(BH, top - y); h = h if h >= 4.0 else h - .04; sy = h / BH; joints = []; ri = 0   # (ri: the bay count along the whole band, across the runs; a short top band plain, pass 2 G24)
        for p, q in spans(u0, u1, y, y + h, holes, m):
            cuts = [p] + [u for u in grid if p + 3 < u < q - 3] + [q]
            for a_, b_ in zip(cuts, cuts[1:]):
                L = b_ - a_; n = max(1, round(L / BW)); sx = L / n / BW
                if sx > 1.3: n += 1; sx = L / n / BW
                if sx < .78 and n > 1: n -= 1; sx = L / n / BW
                if a_ != p: put('Pilaster', pos(a_, y), yaw, zone, 1, sy); joints.append(a_)
                if sx < .5 or sx > 1.3:                                    # too short for a bay: one pilaster in its middle
                    put('Pilaster', pos((a_ + b_) / 2, y), yaw, zone, 1, sy); continue
                for i in range(n):
                    k = WALL_LO[(seed + ri) % len(WALL_LO)] if band == 0 else ('WallHi', 'WallHiPlain')[(ri + band) % 2] if h >= 4.0 else 'WallHiPlain'; ri += 1   # (no two identical neighbours along the band, across its runs: pass 1 R4)
                    put(k, pos(a_ + (i + .5) * L / n, y), yaw, zone, sx, 1 if band == 0 else sy)
                    if i: put('Pilaster', pos(a_ + i * L / n, y), yaw, zone, 1, sy); joints.append(a_ + i * L / n)
        if band == 0: grid = sorted(set(grid) | set(joints))
        for h_ in holes:
            if h_[2] < y + h - .3 and h_[3] > y + .3:
                for e in (h_[0] - m / 2, h_[1] + m / 2):                     # jamb pilasters
                    if u0 + 1 < e < u1 - 1: put('Pilaster', pos(e, y), yaw, zone, 1, sy)
                if y + h - h_[3] >= 4.0 and h_[3] > y:                       # the lintel band over the opening
                    put('WallHiPlain', pos((h_[0] + h_[1]) / 2, h_[3] + .06), yaw, zone, (h_[1] - h_[0] + m) / BW, (y + h - h_[3] - .06) / BH)   # (.06 over the door frame's head)
                if h_[2] - y >= 2.0 and h_[2] < y + h:                          # the apron band under a window / viewport
                    put('WallHiPlain', pos((h_[0] + h_[1]) / 2, y), yaw, zone, (h_[1] - h_[0] + m) / BW, (h_[2] - .06 - y) / BH)
        y += BH; band += 1


WALL2 = {('Wing', 'N')}                                                        # rooms whose side uses dress_wall2


# the wing's south wall is built by hand (LabZ1's window wall sits in it): its two wings + over the decon stair's mouth
# (map3 round 3: its middle, LabZ1's back, was a bare 48 x 44 slab under the observation window and the bays either side
# of it were dropped - "new walls are undressed by the Specimen Wing": now bays fitted between the window + the stair mouth)
dress_wall2('Wing', 3, 'S', (-100.0, 90.0, L.WZ0, L.WZ1), L.WF, L.WR, [(-18.6, 18.6, L.F + 3.4, L.F + 13.6), (L.ST_X0 - 1, L.ST_X1 + 1, L.WF, L.WF + 12)])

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
    if lit and (D if along_x else W) <= 24: nv = 1                          # (a hall up to 24 wide: one bay across, its light on the centre line - pass 1 L6-L8)
    su, sv = (W if along_x else D) / nu / BW, (D if along_x else W) / nv / BW
    if min(su, sv) < .7: return
    yaw = 0 if along_x else 90
    for i in range(nu):
        for j in range(nv):
            u, v = (i + .5) / nu, (j + .5) / nv
            x, z = (x0 + u * W, z0 + v * D) if along_x else (x0 + v * W, z0 + u * D)
            y = ceil_at(x, z, f)
            if y is None: continue
            # (local X runs along the room, local Z across it: sx = su, sz = sv. The across scale was never applied, so in a
            # 12-wide hall the 14-wide bay ran 1 stud into each wall: map3 published review "a ceiling light clips the left wall")
            hall = nv == 1 and lit                                           # (a hall: LabPolish centres the troffer across it)
            # (.04 short at each end: its ends sat on the wall bays' joint planes and its neighbours' - round 3 zfight)
            put('CeilBay', (x, y - .02, z), yaw, zone, su - .08 / BW, 1, sz=sv, **({'Hall': True} if hall else {}))
            if not lit: continue
            h = y - f; lx, lz = (x - 2.91 * su, z + 3.32 * sv) if along_x else (x + 3.32 * sv, z + 2.91 * su)   # the troffer's lens
            # (it was mirrored: every bay light hung 6.7 from its lens - checked in Studio, map3 round 3)
            if hall: lx, lz = (lx, z) if along_x else (x, lz)               # map3 round 3: "roof lights are not centered in the hallways"
            mc, mk, bk = ZLIGHT.get(zone, (MAIN, 1, 1))
            if (i + j) % 2 == 0:
                light(zone, 'Main', (lx, y - 3.6, lz), mc, (1.1 if h < 26 else 1.6) * mk, h + 10, ang=100, sh=(i + j) % 6 == 0,
                      flicker=rng.random() < .16)
            elif (i + 2 * j) % 4 == 1:
                light(zone, 'Backup', (lx, y - 3.6, lz), BACKUP, .75 * bk, max(h + 18, 42), ang=120)
        if nv >= 2 and i % 1 == 0:                                           # one duct run down the room, a third across
            x, z = (x0 + (i + .5) / nu * W, z0 + D / 3) if along_x else (x0 + W * 2 / 3, z0 + (i + .5) / nu * D)
            y = ceil_at(x, z, f)
            if y is not None: put('Duct', (x, y - .06, z), 90 if along_x else 0, zone, 1, 1, sz=su if along_x else sv)


# every stair flight is lit along its run (map3 pass 1 L9: the decon flight's ceiling was a flat dark slab): two caged
# lamps over it, 1/3 and 2/3 down, 1.5 under whatever ceiling is above that tread
def stair_lights():
    for s_ in L.STAIRS:
        zone_ = L.ROOMS[s_['name'].split('_')[0]]['zone'] if s_['name'].split('_')[0] in L.ROOMS else None
        if zone_ is None or not s_['name'].endswith('Flight'): continue
        x0, x1, z0, z1 = s_['r']
        for t in (1 / 3, 2 / 3):
            x, z = ((x0 + x1) / 2, z0 + t * (z1 - z0)) if s_['axis'][0] == 'z' else (x0 + t * (x1 - x0), (z0 + z1) / 2)
            lo = s_['ya'] + (s_['yb'] - s_['ya']) * (t if s_['axis'][1] == '+' else 1 - t)
            ys = [b['c'][1] - b['s'][1] / 2 for b in CEILS if abs(x - b['c'][0]) < b['s'][0] / 2 and abs(z - b['c'][2]) < b['s'][2] / 2]
            ys = [y for y in ys if y > lo + 6]
            if ys: light(zone_, 'Backup', (x, min(ys) - 1.5, z), BACKUP, .8, 24, ang=110, fix='cage')


# a wall beside a flight (map3 round 3: "the stair side-wall dressing intersects the flights"): its kit bays start STAIR_UP
# over the flight's top; under them Build/LabPolish stairWalls lays the stringer, wainscot, stepped panels + wall rail
STAIR_UP = 4.5
def stair_top(nm): s_ = next(q for q in L.STAIRS if q['name'] == nm); return max(s_['ya'], s_['yb']) + STAIR_UP
STAIR_WALL = {('CafeStair', 'E'): stair_top('CafeStair_Flight'), ('CafeStair', 'N'): L.F}   # (N: the top landing's wall)

stair_lights()
for name, R in L.ROOMS.items():
    if not R.get('r') or R['zone'] in (1, 6) or name in ('Lift', 'DeconStair'): continue   # (the stair shaft runs under both corridors)
    r, f, top = R['r'], R['f'], R['top']; holes = R.get('holes') or {}; skip = R.get('skip', '')
    wf = R.get('wf'); f0 = f if wf is None or wf >= f else f   # walls start at the room's floor
    for sd in 'NSWE':
        if sd in skip: continue
        (dress_wall2 if (name, sd) in WALL2 else dress_wall)(name, R['zone'], sd, r, STAIR_WALL.get((name, sd), f0), top, holes.get(sd, []))
# the cafe stair's +x wall (no room wall: CafeStair_WW), over its flight; its door (Door_Cafe) cut out
    dress_ceiling(name, R['zone'], r, f)
dress_wall('CafeStair', 4, 'W', L.ROOMS['CafeStair']['r'], stair_top('CafeStair_Flight'), L.ROOMS['CafeStair']['top'],
           [(d_['pos'][2] - d_['w'] / 2, d_['pos'][2] + d_['w'] / 2, L.F, L.F + d_['h']) for d_ in L.DOORS if d_['name'] == 'Door_Cafe'])   # (from the door: pass 1 moved it)

dress_wall2('DeconHub', 2, 'W', (-126.0, -106.0, 165.0, 217.0), L.F, L.DR, [(185, 197, L.F, L.F + 12)])   # the hub's W wall (Decon_HubLine)

# ----------------------------------------------------------------------------------------------- the Reactor Core
HOLE_TH = (0, 45, 90, 180, 270)
BRIDGE_TH_ = (45, 135, 225, 315)
def near(th, lst, d): return any(abs((th - t + 180) % 360 - 180) < d for t in lst)
FLIGHTS = [(90, 52, 44, (RING0,)), (270, 52, 44, (RING0,)), (155, 52.5, 34, (RING0, RING18)), (325, 52.5, 34, (RING0, RING18)),
           (50, 56, 34, (RING18, RING36)), (230, 56, 34, (RING18, RING36))]   # (= lab_layout's flights: pass 1 moved them off the viewport axes)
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
    th = k * 30 + 15; c = polar(COL_R + .55, th, (PIT + CROOF) / 2); steel('ColRib_%d' % k, 6, c, (1.12, CROOF - PIT, 1.02), th)   # (.04 inside the clamps' bore faces)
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
# light pools on the decks (lead review 2026-12-18: the core read as the column only): caged lamps under ring +18 over ring
# 0 and under ring +36 over ring +18, floods on the core wall over ring +36 (Main cool / Backup amber by turns, so both power
# states have pools), and a lamp under ring +18's inner edge at each bridge's outer end. Fixtures: Build/LabPolish (fix).
for ry, yl in ((RING0, RING18 - 1.4), (RING18, RING36 - 1.4)):
    for k in range(8):
        th = 22.5 + k * 45; main = k % 2 == 0
        light(6, 'Main' if main else 'Backup', polar(64.5, th, yl), MAIN if main else BACKUP, 1.0 if main else .6, 22, ang=115, fix='cage')
for k in range(8):
    th = 22.5 + k * 45; main = k % 2 == 1           # between the wall openings
    yf = RING36 + (7 if near(th, (0,), 26) else 9)   # (the Observatory's opening (0 +-25) starts at OBS_Y - 1: its floods stay on the wall under it)
    light(6, 'Main' if main else 'Backup', polar(R_IN - .9, th, yf), MAIN if main else BACKUP, 1.1 if main else .6, 26, ang=120, fix='flood', yaw=th)
for th in BRIDGE_TH_:
    light(6, 'Backup', polar(61.5, th, RING18 - 1.4), BACKUP, .7, 30, ang=100, fix='cage')
    light(6, 'Main', polar(23.2, th + 10, RING0 + 4.3), MAIN, .9, 24, 'Point', fix='post')           # a lamp post on the collar beside the bridge's root
    light(6, 'Backup', polar(23.2, th + 10, RING0 + 4.2), BACKUP, .5, 18, 'Point')
    # the deck itself (map3-leftovers: its pools read faint): two lamps on the handrails over the middle of the span, cool
    # Main + amber Backup on opposite rails so both power states light it; spots straight down, a tight bright pool on the
    # grating, short range so the pit stays dark
    t = math.radians(th); px, pz = math.cos(t), -math.sin(t)                          # across the deck
    for r_, side, main in ((31.0, -1, False), (43.0, 1, True)):
        c = polar(r_, th, RING0 + 2.83)                                              # (inside the deck's smash box: it falls with it)
        light(6, 'Main' if main else 'Backup', (c[0] + px * side * 3.25, c[1], c[2] + pz * side * 3.25), MAIN if main else BACKUP,
              1.6 if main else 1.1, 16, ang=120, fix='rail', yaw=th)
light(6, 'Accent', polar(COL_R + 3, 0, PIT + .6), ACCENT[6], 2.4, 50, face='Top', ang=80, sh=True)
light(6, 'Accent', polar(COL_R + 3, 180, PIT + .6), ACCENT[6], 2.4, 50, face='Top', ang=80)
fx('PoolGlow', 6, (CORE[0], PIT + 4, CORE[1]), (90, 8, 90))
fx('Fog', 6, (CORE[0], PIT + 1.5, CORE[1]), (100, 3, 100))
fx('Dust', 6, (CORE[0], -10, CORE[1]), (120, 60, 120), Rate=.6)
for th in (30, 150, 210, 330): fx('Steam', 6, polar(R_IN - .6, th, RING18 + 9), (1, 1, 1), th, Rate=.8)
for th in (75, 285): fx('Drip', 6, polar(64, th, RING36 - 1), (1, 1, 1), Floor=RING18)
for th in (100, 260): fx('Beacon', 6, polar(R_IN - .4, th, RING0 + 12), (1, 1.2, 1), th)
put('Crates', polar(66, 30, RING0), 210, 6, kit='M'); put('DebrisA', polar(62, 200, RING0), 40, 6, kit='M'); put('DebrisB', polar(30, 300, PIT), 0, 6, kit='M')

# ----------------------------------------------------------------------------------------------- zone 1 power groups
# (lead review 2026-12-18) the Vault Antechamber's lamps follow the power states like every zone: Main = its pendant
# high-bays (lab_z1 pendant(): bulbs at y -26.7) + a cold fill in the airlock + the observation bay;
# Backup = LabZ1's own red lamps + cold fill (tagged in place by Build/LabPolish); Accent = the window's glow on the tanks.
for x, z, fl in ((-5.0, 133.5, False), (-5.0, 146.0, True), (12.0, 147.0, False)):
    light(1, 'Main', (x, -27.0, z), MAIN, 1.1, 32, ang=110, flicker=fl)
for x, z in ((0, 162), (0, 174), (-11, 190), (11, 190)): light(1, 'Main', (x, -30.0, z), MAIN, .55, 22, 'Point')   # airlock + bay fill
light(1, 'Accent', (0, -40, 199), (60, 220, 200), .5, 14, 'Point')

# ----------------------------------------------------------------------------------------------- zone props + their FX
F, WF = L.F, L.WF
# 2 Decon Halls: shower arches down c1 / c2 / U1, lockers + a gurney in the control hub, UV accent
for x in (-44, -62, -80):
    put('DeconArch', (x, F + .06, 191), 90, 2, kit='M'); fx('Shower', 2, (x, F + 6, 191), (3, 12, 12), 90)
    light(2, 'Accent', (x, F + 11, 191), ACCENT[2], .45, 10, 'Point')
for x in (-62, -80): put('DeconArch', (x, F + .06, 159), 90, 2, kit='M')   # (+.06: its foot plate over the floor stripes, never on their plane); fx('Shower', 2, (x, F + 6, 159), (3, 12, 12), 90)
put('DeconArch', (-98, F + .06, 176), 0, 2, kit='M'); fx('Shower', 2, (-98, F + 6, 176), (12, 12, 3))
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
# (no lockers by the CAFETERIA way sign: map3 round 3 "remove them since they are stuck in wall")
put('Crates', (-92, WF, 212), 30, 3, kit='M'); put('Crates', (58, WF, 208), -20, 3, kit='M')  # (off the wing W window's landing)
for x, z in ((-56, 226), (38, 242), (-18, 262), (70, 226)): put('DebrisA' if x % 2 else 'DebrisB',  # (off the tanks' plinths: lab_props)
    (x, WF, z), rng.uniform(0, 360), 3, kit='M')
fx('Fog', 3, (-5, WF + 1.5, 236), (180, 3, 60)); fx('Steam', 3, (-99.4, WF + 30, 240), (1, 1, 1), 270); fx('Steam', 3, (89.4, WF + 30, 228), (1, 1, 1), 90)
fx('Sparks', 3, (60, WF + 20, 269.4), (1, 1, 1), 0, Floor=WF); fx('Beacon', 3, (-99.4, WF + 14, 215), (1, 1.2, 1), 270)
fx('Coolant', 3, (-88, WF + 12, 268.6), (1, 1, 1), 0, Floor=WF)
# 4 Cafeteria (lead review 2026-12-18: "a huge empty floor"): the break room, overrun. The middle stays a clear ring round
# the Mystery Box (BoxCafe 124,340: no prop within RING_R, the kite loop) - the story: the survivors dragged the tables out of
# it into a barricade across the south end (front to the entrance), held it, and lost it through the breach. The rest:
# tables pushed to the walls (some tipped), chairs thrown, trays on the floor, the kitchen behind its pass (range + hood,
# shelving, prep table), a lit notice board and a vending machine on the partition by the pass, tiles hanging at the
# broken rim of the dropped ceiling with the fallen ones under it. Kept clear: the door lane (z 298..310 from x 84), the
# N lane to the server door (x 110..126), PerkCafe (162,300) 10 round, CoolantC (150,380), the W viewport (x < 94), the
# lead's barricade windows (W 164,340 / S 144,290: a 4-stud landing) + the wall-buy board (S 104,290.7).
RING_C, RING_R = (124.0, 340.0), 25.0
KITCHEN = (134.0, 164.0, 360.0, 390.0)


def cafe(k, x, z, yaw, kit='N', **a):
    inside = KITCHEN[0] <= x <= KITCHEN[1] and KITCHEN[2] <= z <= KITCHEN[3]
    assert inside or math.hypot(x - RING_C[0], z - RING_C[1]) >= RING_R, (k, x, z)
    put(k, (x, F, z), yaw, 4, kit=kit, **a)


cafe('Barricade', 106.0, 312.5, 0); cafe('Barricade', 140.5, 311.5, -3)                         # the last stand, breached in the middle
cafe('CafeTableTipped', 118.0, 294.0, 172, 'M')   # (clear of the Shotgun board at x 104)
for x, z, yw in ((116, 304, 40), (129, 300, 200), (138, 303, 120), (98.8, 327, 75), (99, 381, 200), (127, 368, 250), (152, 338, 20), (155, 376, 30)):
    cafe('ChairTipped', x, z, yw)
for x, z, yw in ((110, 298, 15), (98.5, 321, 100), (107, 381, 330), (96, 366, 60), (151.5, 330, 300), (162, 351, 260)):
    cafe('Chair', x, z, yw)
for x, z, yw, k in ((92, 324, 90, 'CafeTable'), (90.5, 378, 90, 'CafeTable'), (157, 324, 92, 'CafeTable'), (103, 371, 150, 'CafeTableTipped'), (154.5, 354, 75, 'CafeTableTipped')):
    cafe(k, x, z, yw + rng.uniform(-3, 3), 'M')
for x, z, yw in ((122, 305, 30), (93, 333, 0), (127.5, 386, 80), (153, 368, 10)): cafe('FoodTrays', x, z, yw)
for x, z, yw in ((101, 360, 30), (150, 318, 0), (104, 324, 70)): cafe('DebrisA', x, z, yw, 'M')
cafe('Crates', 160, 316, 6, 'M')
put('Counter', (131.4, F, 376), 90, 4, kit='M')
for x in (95, 100.5): put('Vending', (x, F, L.CZ1), 0, 4, kit='M'); light(4, 'Accent', (x, F + 5, L.CZ1 - 2.5), (190, 230, 255), .6, 8, 'Point')
put('Vending', (159, F, 360), 0, 4, kit='M'); light(4, 'Accent', (159, F + 5, 357.5), (190, 230, 255), .6, 8, 'Point')     # on the partition by the pass
put('NoticeBoard', (139, F, 360), 0, 4, kit='N'); light(4, 'Backup', (139, F + 7.55, 359.0), (255, 196, 140), .9, 12, 'Point')   # its caged lamp
put('KitchenRange', (136, F, 377), 270, 4, kit='N'); put('Shelving', (136, F, 367.5), 270, 4, kit='N'); put('Shelving', (159, F, 362), 180, 4, kit='N')
put('PrepTable', (145, F, 372), 0, 4, kit='N')
light(4, 'Backup', (138.5, F + 6.9, 377), (255, 170, 90), .5, 10, 'Point')                          # a dim lamp under the hood (kitchen)
for x, z, yw in ((102.5, 328, 90), (145.5, 351, 270), (115, 318.5, 0), (136, 361.5, 180)): put('CeilTileHang', (x, L.CR - .02, z), yw, 4, kit='N')
fx('Steam', 4, (163.4, F + 14, 372), (1, 1, 1), 90); fx('Drip', 4, (110, L.CR - .5, 352), Floor=F); fx('Dust', 4, (124, F + 20, 340), (36, 24, 36), Rate=.7)
fx('Sparks', 4, (100.5, F + 7.5, L.CZ1 - 3.2), (1, 1, 1), 0, Floor=F)
# 5 Server Room: two blocks of rack rows (cold aisles between), cross-aisles kept for the routes, consoles at the terminals.
# Polish (lead review 2026-12-18): racks v2 (near-black, ~600 tris) with a few left open, perforated cold-aisle tiles with a
# dim cold glow under them, ladder cable trays over every rack row (P44), colder + lower Main light (ZLIGHT).
nrack = 0
for z0 in (450.0, 474.0):
    for x0, x1 in ((-18.0, -5.0), (5.0, 30.0), (50.0, 68.0), (78.0, 96.0)):
        x = x0
        while x <= x1:
            for zz, yw in ((z0, 180), (z0 + 8, 0)):
                put('RackOpen' if nrack % 11 == 7 else 'Rack', (x, F, zz), yw, 5, kit='M'); nrack += 1
            if nrack % 10 not in (4, 6): put('AisleTile', (x, F, z0 + 4), 0, 5, kit='N')
            x += 2.7
        fx('ColdAisle', 5, ((x0 + x1) / 2, F + 1.5, z0 + 4), (x1 - x0 + 2, 3, 4))
        light(5, 'Accent', ((x0 + x1) / 2, F + 9.6, z0 + 4), ACCENT[5], .8, 14, 'Point')
        Lr = x1 - x0 + 2.5; n = max(1, round(Lr / 14)); sxr = min(1.25, Lr / n / 14)
        for zz in (z0, z0 + 8):
            for i in range(n): put('CableTray', (x0 - 1.25 + (i + .5) * Lr / n, F + 14, zz), 0, 5, sxr, kit='N')
for h in L.HOOKS:
    if h['kind'] == 'Terminal':
        x, y, z = h['pos']; t = math.radians(h['yaw'])
        # T2 on the catwalk (deck z 486..496): against its back wall, not over the edge, the walkway kept clear (review)
        k, d, yw = (-1, 3, h['yaw'] + 180) if y < F + 8 else (1, 5.75, h['yaw'])
        put('Console', (x + k * math.sin(t) * d, y, z + k * math.cos(t) * d), yw, 5, kit='M', Hook=h['name'])
        fx('Screen', 5, (x + k * math.sin(t) * (d + .5), y + 4.2, z + k * math.cos(t) * (d + .5)), (5, 1.6, .2), yw)
fx('Sparks', 5, (-59.4, F + 16, 480), (1, 1, 1), 270, Floor=F); fx('Steam', 5, (129.4, F + 26, 450), (1, 1, 1), 90); fx('Beacon', 5, (60, F + 20, 495.4), (1, 1.2, 1), 0)
fx('Dust', 5, (35, F + 24, 466), (150, 30, 50), Rate=.5)
# the catwalk (x -38..112, z 486..496): its open edge railed up to the stair rails (Build/LabPolish builds the stairs + their
# rails at x0 - .2 / x1 + .2), both open ends railed (they dropped 16 to the floor)
CAT_RUNS = [((-38.0, -30.4), 486.3, 0), ((-21.6, 103.6), 486.3, 0), ((486.6, 496.0), 111.7, 90), ((486.6, 496.0), -37.7, 90)]
for (u0, u1), at_, yw in CAT_RUNS:
    n = max(1, round((u1 - u0) / 6)); w = (u1 - u0) / n
    for i in range(n):
        u = u0 + (i + .5) * w
        put('Rail', (u, L.CW, at_) if yw == 0 else (at_, L.CW, u), yw, 5, w / 6.0)
# 6 the Rod Bay's two turned walls (map3 pass 2 G15: 960 + 672 sq bare - dress_wall only knew square rooms): the wall kit
# laid along each inner face (bays + joint pilasters, a lower band, the upper bands, a plain top), Build/LabFinish adds the
# pipe runs, the rod racks + the floor hazard bands
def dress_line(zone, a, b, nrm, f, top, seed):
    """the kit along a straight wall face a -> b (x, z) whose front looks along nrm (into the room), any angle"""
    yaw = math.degrees(math.atan2(-nrm[0], -nrm[1]))
    d = (b[0] - a[0], b[1] - a[1]); Ln = math.hypot(*d); d = (d[0] / Ln, d[1] / Ln)
    n = max(1, round(Ln / BW)); w = Ln / n; sx = w / BW
    def pos(u, y, out=.03): return (a[0] + d[0] * u + nrm[0] * out, y, a[1] + d[1] * u + nrm[1] * out)
    y, band = f, 0
    while top - y >= .5:
        h = min(BH, top - y); h = h if h >= 4.0 else h - .04
        for i in range(n):
            k = WALL_LO[(seed + i) % len(WALL_LO)] if band == 0 else ('WallHi', 'WallHiPlain')[(i + band) % 2] if h >= 4.0 else 'WallHiPlain'
            put(k, pos((i + .5) * w, y), yaw, zone, sx, 1 if band == 0 else h / BH)
            if i: put('Pilaster', pos(i * w, y), yaw, zone, 1, (h if h >= 4.0 else h - .08) / BH)
        y += BH; band += 1


for o in (-L.ROD_HW, L.ROD_HW):
    sg = 1 if o > 0 else -1
    nrm = (-sg * L.uz, sg * L.ux)                                              # (toward the bay's centre line)
    t1 = (L.SW_Z - L.CORE[1] + L.ux * o) / L.uz - .4                            # (where the face meets the server wall)
    a_, b_ = L.spoke_pt(L.R_OUT + .4, o), L.spoke_pt(t1, o)
    dress_line(6, (a_[0], a_[2]), (b_[0], b_[2]), nrm, F, L.RB_Y1, 3 if o > 0 else 6)

# 7 Observatory: consoles along the glass, its screens; 9 the lift cage + platform
for x in (-14, 0, 14):
    put('Console', (x, L.OBS_Y, 402), 180, 7, kit='M'); fx('Screen', 7, (x, L.OBS_Y + 4.2, 401.5), (5, 1.6, .2), 180)
light(7, 'Accent', (0, L.OBS_Y + 2, 399), ACCENT[7], .8, 16, 'Point')
# (map3 pass 2 #7: "3 consoles in a 60 x 34 room") a control room: a chair at each console, the supervisor's desk on the
# dais (lab_layout Obs_Dais) with its chair, instrument racks on the -x wall, the coffee counter on the +x wall. Build/LabFinish
# adds the monitors, the status board, filing cabinets, the coffee machine + the cable trays. Lanes kept: entrance (x -30..-18,
# N wall) -> lift (x -7..7) along z 424..432, entrance -> the glass down x -24..-18, the console row z 404..407.
orng = random.Random(77)
for x in (-14, 0, 14):
    put('Chair', (x + orng.uniform(-.5, .5), L.OBS_Y, 405.6), 180 + orng.uniform(-18, 18), 7, kit='N')
put('LabBench', (0, L.OBS_Y + .45, 416.0), 180, 7, kit='M')   # (its drawers + stool on the +z side: the supervisor faces the glass)
for z, k in ((403.2, 'Rack'), (405.9, 'Rack'), (409.1, 'RackOpen'), (412.3, 'Rack')):    # (inside the bay z 398..415: the joint pilaster at 415)
    put(k, (-27.0, L.OBS_Y, z), 270, 7, kit='M')
put('Counter', (28.3, L.OBS_Y, 406.5), 90, 7, kit='M')
for k in range(6): put('LiftCage', (0, L.OBS_Y + k * 10, 447), 0, 9, kit='M')
put('LiftPlatform', (0, L.OBS_Y, 447), 0, 9, kit='M', Hook='LiftPlatform')
light(9, 'Main', (0, L.OBS_Y + 58, 447), MAIN, 1.4, 60, ang=60, sh=True); light(9, 'Backup', (11, L.OBS_Y + 8, 458), BACKUP, .6, 12, 'Point')
fx('Sparks', 9, (12.4, L.OBS_Y + 30, 450), (1, 1, 1), 90, Floor=L.OBS_Y); fx('Dust', 9, (0, L.OBS_Y + 30, 447), (22, 56, 22), Rate=.5)
# 8 Staff block (map3 rework): the staff hall (debris, a drip, the beacon at the blast door), the QUARTERS (canteen by the core
# window: counter, long tables, vending; the lockers bank + bunks east; the shower cell NE: Build/LabRework draws the bunks,
# showers, the Map 1 hazmat suits and the door / sign / stripe wayfinding), the VAULT CELL LIFT room
put('DebrisA', (-117, F, 248), 0, 8, kit='M'); fx('Drip', 8, (-117, L.HR - .5, 236), Floor=F); fx('Beacon', 8, (-110.6, F + 16, 222), (1, 1.2, 1), 90)
put('Counter', (-88.5, F, 386), 0, 8, kit='M'); put('FoodTrays', (-97.5, F, 383.5), 10, 8, kit='N')   # (clear of the counter: lab_props)
for x in (-98, -103.5): put('Vending', (x, F, L.QZ1), 0, 8, kit='M'); light(8, 'Accent', (x, F + 5, L.QZ1 - 2.5), (190, 230, 255), .5, 8, 'Point')
for z in (318, 330, 374):                                                      # long tables: two end to end, benches of chairs
    for x in (-98, -90):
        put('CafeTable', (x, F, z), 90, 8, kit='M')
        for e in (-1, 1): put('Chair', (x + rng.uniform(-1.2, 1.2), F, z + e * 3.2), 180 if e > 0 else 0 + rng.uniform(-25, 25), 8, kit='N')
put('CafeTableTipped', (-106, F, 344), 120, 8, kit='M'); put('ChairTipped', (-109, F, 352), 40, 8, kit='N')
for x in (-150, -142): put('Lockers', (x, F, L.QZ0), 180, 8, kit='M')
put('Crates', (-170, F, 303), 10, 8, kit='M'); put('DebrisB', (-128, F, 380), 60, 8, kit='M')
fx('Fog', 8, (-131, F + 1.5, 346), (90, 3, 84), Rate=.4)
light(8, 'Backup', (-160, L.HR - 1.5, 330), BACKUP, .7, 20, ang=110, fix='cage'); light(8, 'Backup', (-96, L.HR - 1.5, 350), BACKUP, .7, 20, ang=110, fix='cage')
# (review: the quarters read as a dark hangar before power) warm emergency pools over the canteen tables, each dorm bay, the
# showers, the hall in: the rooms as bright as the hub before power (lower-half luminance ~ the hub's)
for x, z in ((-94, 320), (-94, 372), (-112, 346), (-142, 312), (-166, 312), (-142, 344), (-166, 344), (-170, 378), (-117, 240), (-117, 280)):
    light(8, 'Backup', (x, L.HR - 1.5, z), BACKUP, .8, 30, ang=115, fix='cage')
# the lift room: lockers + the suits on the N wall (user: "copy map1s hazmats in the vault cell area"), crates, violet accents in the pit
for x in (-134, -126): put('Lockers', (x, F, L.VZ1), 0, 8, kit='M')
put('Crates', (-88, F, 404), 20, 8, kit='M'); put('Crates', (-128, L.PITF, 438), 0, 8, kit='M')
for x, z in ((-104, 404), (-128, 404) ):
    light(8, 'Accent', (x + 2, L.PITF + 2, z), (170, 120, 255), .7, 14, 'Point')
light(8, 'Backup', (-122, F + 26, 426), BACKUP, .8, 30, ang=90, fix='cage'); light(8, 'Main', (-90, F + 24, 450), MAIN, .9, 22, ang=110, fix='cage')
# (review: the pit read pitch black from the deck) a work spot on the Vault Cell + lamps down the pit walls, all on Backup
light(8, 'Backup', (L.VC_AT[0], F + 12, L.VC_AT[1]), (255, 214, 170), 1.3, 40, ang=60, fix='cage')   # (over the Vault Cell, on a cable to the roof)
for x, z in ((-133, 410), (-133, 430), (-101, 410), (-117, 401)):
    light(8, 'Backup', (x, L.PITF + 9, z), BACKUP, .9, 22, 'Point')
fx('Gas', 8, (-117, L.PITF + 1, 420), (30, 2, 36), Rate=.3); fx('Sparks', 8, (-139.4, F + 11, 430), (1, 1, 1), 270, Floor=F)
# 10 POWER STATION: the turbine hall (Build/LabRework draws the 2 turbines (plain machinery), the shared PowerBox, the pipes), amber work lights
for z in (204, 232, 262, 290):
    light(10, 'Main', (-153, L.PWR - 2, z), (255, 176, 96), 1.1, 26, ang=110, fix='cage'); light(10, 'Backup', (-178.6, F + 14, z), BACKUP, .7, 18, ang=120, fix='flood', yaw=270)
# (review: dark + empty before power) amber pools on both turbines + the power box: the station reads amber from the hub window
for x, z, b, r in ((-153, 224, 1.2, 40), (-153, 278, 1.2, 40), (-168, 250, 1.1, 30), (-138, 206, .9, 30)):
    light(10, 'Backup', (x, F + 22, z), (255, 150, 70), b, r, ang=80, fix='cage')
put('Shelving', (-160, F, 190), 180, 10, kit='N'); put('Crates', (-132, F, 286), 30, 10, kit='M'); put('Console', (-140, F, 250), 90, 10, kit='M')
fx('Dust', 10, (-153, F + 16, 244), (50, 30, 100), Rate=.5); fx('Steam', 10, (-153, F + 22, 230), (6, 6, 6)); fx('Steam', 10, (-153, F + 22, 272), (6, 6, 6))
# walls the room loop leaves (shared shells): the power station's W (two shells: the hub's, the staff hall's) + S, the pit,
# the decon stair's shaft (review A12: stair wells dressed like the halls)
dress_wall('Power', 10, 'W', (L.PWX0, -128.0, L.PWZ0, 217.0), F, L.PWR, [(L.PW_WIN[0], L.PW_WIN[1], F + 3.5, F + 13)])   # (no door from the hub: map3 published review)
dress_wall('Power', 10, 'W', (L.PWX0, -126.0, 219.0, L.PWZ1), F, L.PWR, [(262, 270, F, F + 12)])
dress_wall('Power', 10, 'S', (L.PWX0, -128.0, L.PWZ0, L.PWZ1), F, L.PWR, [])
dress_wall('Power', 10, 'N', (L.PWX0, -124.0, L.PWZ0, L.PWZ1), F, L.PWR, [])
# (dress_wall2: the even 14-bay split put a door hole in every bay of these short partitions -> they stayed bare grey; review)
# (floor to ceiling since the map3 published review: "the walls in dormitory are all half walls")
dress_wall2('Dorm', 8, 'W', (-180.0, -130.0, 300.0, 362.0), F, L.HR, L.DORM_E); dress_wall2('Dorm', 8, 'E', (-128.0, -82.0, 300.0, 362.0), F, L.HR, L.DORM_E)
dress_wall2('Dorm', 8, 'N', (-158.0, -130.0, 300.0, 362.0), F, L.HR, L.DORM_N); dress_wall2('Dorm', 8, 'S', (-158.0, -128.0, 364.0, 392.0), F, L.HR, L.DORM_N)
# the shower cell's own walls (full height since the map3 published review), inside: its S wall + its E partition (x -160)
dress_wall2('Showers', 8, 'S', (-180.0, -160.0, 364.0, 392.0), F, L.HR, []); dress_wall2('Showers', 8, 'W', (-180.0, -160.0, 364.0, 392.0), F, L.HR, [(372.0, 380.0, F, F + 9)])
for sd in 'NWSE': dress_wall('VaultPit', 8, sd, (L.PX0, L.PX1, L.PZ0, L.PZ1), L.PITF, F - .2, [(428.0, 441.0, L.PITF, F)] if sd == 'W' else [])   # (E: the back stair is gone; W: the lift's rails + counterweight)
# (review: the upper flight's walls were bare) the high shaft over the flight: kit bays from STAIR_UP over its top (under
# the corridors, z 183-202, the shaft is lower than that: LabPolish stairWalls' panels alone)
dress_wall('DeconStair', 2, 'E', (L.ST_X0, L.ST_X1, 165.0, 183.0), stair_top('DeconStair_Flight'), L.DR, [])
dress_wall('DeconStair', 2, 'W', (L.ST_X0, L.ST_X1, 163.0, 183.0), stair_top('DeconStair_Flight'), L.DR, [])
dress_wall('DeconStair', 2, 'W', (L.ST_X0, L.ST_X1, 153.0, 163.0), F, L.DR, [])
light(2, 'Backup', (-40, L.DR - 1.5, 175), BACKUP, .8, 34, ang=110, fix='cage')
# the Observatory stair tower: lamps on its landings (review: near black)
for y, z in ((F + 11.5, 494), (F + 23, 470), (F + 34.5, 494)):
    light(7, 'Backup', (-52, y + 7, z), BACKUP, .8, 22, 'Point')


GRIME = [[R['r'][0], R['r'][1], R['r'][2], R['r'][3], R['f']] for n, R in L.ROOMS.items() if R.get('r') and R['zone'] != 1]


def lua(v):
    return L.lua(v)


if __name__ == '__main__':
    out = ['-- GENERATED by maps/Lab/lab_dress.py: the kit placements (L = lab_kit.py, M = lab_props.py), extra parts (glass, column),',
           '-- the light groups (Backup / Main / Accent per zone) and the FX anchors. Consumed by Build/BuildLab.dress().', 'local D = {}']
    out.append('-- Dress rows: {module, kit, x, y, z, yaw, sx, sy, sz, zone, attrs?}')
    rows = ['{"%s","%s",%s},' % (d['k'], d['kit'], ','.join(lua(round(v, 2)) for v in (*d['c'], d['yaw'], d['sx'], d['sy'], d['sz'], d['zone']))
                                  + (',' + lua(d['attrs']) if d['attrs'] else '')) for d in DRESS]
    # a Studio Source caps at 200k chars: the Dress rows past the first 1400 go to LabDressRows2 (BuildLab appends them)
    SPLIT = 1400
    out += ['D.Dress = {'] + rows[:SPLIT] + ['}']
    open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'LabDressRows2.luau'), 'w', encoding='utf-8', newline='\n').write(
        '\n'.join(['-- GENERATED by maps/Lab/lab_dress.py: the Dress rows past the first %d (a Studio Source caps at 200k chars).' % SPLIT,
                   '-- Appended to LabDressLayout.Dress by Build/BuildLab.', 'return {'] + rows[SPLIT:] + ['}']) + '\n')
    out.append('D.GrimeAreas = %s' % lua(GRIME))
    for key, arr in (('Parts', PARTS), ('Lights', LIGHTS), ('FX', FX)):
        out += ['D.%s = {' % key] + ['\t%s,' % lua(e) for e in arr] + ['}']
    out.append('return D')
    open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'LabDressLayout.luau'), 'w', encoding='utf-8', newline='\n').write('\n'.join(out) + '\n')
    from collections import Counter
    print('dress', len(DRESS), dict(Counter(d['k'] for d in DRESS)), 'parts', len(PARTS), 'lights', len(LIGHTS), dict(Counter(l['group'] for l in LIGHTS)), 'fx', len(FX))
