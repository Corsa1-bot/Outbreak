# Map 3 "The Lab": the ONE layout (assets/design/Map3/PLAN.md, research 01 sections 2a-2d). Every number the shell builder
# (src/server/Build/BuildLab.luau), the Blender kit placer (lab_dress.py) and the hooks contract (assets/design/Map3/HOOKS.md)
# use comes from here.  python maps/Lab/lab_layout.py  -> src/server/Build/LabLayout.luau (generated, do not hand-edit)
# World frame = LabZ1's (Blackwell's): antechamber floor F = -46, +X = LEFT walking in (= WEST), the spine = x 0 running
# +Z north. Rooms are axis rects (x0, x1, z0, z1) with a floor and a roof; walls stand OUTSIDE the rect (T thick), so two
# rooms that share a wall sit T apart and ONE of them owns it (skip on the other). The core is a circle round CORE.
import math, os, json

F = -46.0
T = 2.0                     # wall thickness
CORE = (0.0, 354.0)         # the reactor core's centre (x, z)
R_IN, R_OUT = 70.0, 76.0    # its wall
PIT, RING0, RING18, RING36, CROOF = -70.0, -46.0, -28.0, -10.0, 44.0
COL_R = 16.0                # the containment column (32 across)
OBS_Y = 0.0                 # Director's Observatory floor (+46 over ring 0)

BOXES, HOOKS, SPAWNS, ZONES, DOORS, LIGHTS, FX, STAIRS = [], [], [], [], [], [], [], []

# palette per zone (shell pass; the kit dresses over it). (material, r, g, b)
PAL = {
    'decon_wall': ('SmoothPlastic', 176, 180, 178), 'decon_floor': ('CeramicTiles', 150, 154, 152), 'decon_ceil': ('SmoothPlastic', 120, 124, 124),
    'wing_wall': ('SmoothPlastic', 58, 66, 70), 'wing_floor': ('CeramicTiles', 44, 50, 52), 'wing_ceil': ('Concrete', 50, 54, 56),
    'cafe_wall': ('Plaster', 116, 110, 100), 'cafe_floor': ('Concrete', 112, 108, 100), 'cafe_ceil': ('SmoothPlastic', 140, 136, 128),
    'server_wall': ('SmoothPlastic', 46, 52, 58), 'server_floor': ('DiamondPlate', 60, 64, 68), 'server_ceil': ('Concrete', 30, 33, 36),
    'core_wall': ('Concrete', 78, 82, 84), 'core_floor': ('Concrete', 66, 70, 72), 'core_ceil': ('Concrete', 44, 48, 50),
    'hall_wall': ('SmoothPlastic', 96, 104, 106), 'hall_floor': ('Concrete', 70, 74, 74), 'hall_ceil': ('Concrete', 52, 56, 58),
    'obs_wall': ('SmoothPlastic', 40, 45, 50), 'obs_floor': ('Concrete', 68, 70, 72), 'obs_ceil': ('SmoothPlastic', 48, 52, 56),
    'power_wall': ('SmoothPlastic', 54, 52, 48), 'power_floor': ('DiamondPlate', 58, 56, 52), 'power_ceil': ('Concrete', 34, 33, 31),
    'quarters_wall': ('SmoothPlastic', 74, 80, 82), 'quarters_floor': ('CeramicTiles', 70, 72, 70), 'quarters_ceil': ('Concrete', 48, 52, 54),
    'vault_wall': ('SmoothPlastic', 44, 42, 52), 'vault_floor': ('DiamondPlate', 52, 50, 58), 'vault_ceil': ('Concrete', 30, 30, 36),
    'vport': ('Metal', 60, 64, 68), 'vport_sill': ('DiamondPlate', 56, 60, 64),   # the core viewports' reveals (were the pale room walls)
    'steel': ('SmoothPlastic', 88, 94, 100), 'grate': ('DiamondPlate', 70, 76, 82), 'rail': ('SmoothPlastic', 196, 160, 52),
    'glass': ('Glass', 150, 184, 196), 'fill': ('Concrete', 60, 62, 64), 'lab1': ('SmoothPlastic', 150, 150, 146),
}


def box(name, room, kind, c, s, pal, yaw=0.0, collide=True, pitch=0.0):
    """c = centre (x, y, z), s = size (x, y, z) in the box's own frame, yaw degrees about +Y, then pitch about its own X"""
    m, r, g, b = PAL[pal]
    BOXES.append(dict(n=name, room=room, k=kind, c=[round(v, 3) for v in c], s=[round(v, 3) for v in s], yaw=round(yaw, 3), m=m, col=(r, g, b), cc=collide,
                      **({'pitch': round(pitch, 3)} if pitch else {})))


def holes_cut(u0, u1, y0, y1, holes):
    """a wall face (u, y) minus holes (u0, u1, y0, y1) -> rectangles"""
    us = sorted({u0, u1} | {h[i] for h in holes for i in (0, 1) if u0 < h[i] < u1}); out = []
    for a, b in zip(us, us[1:]):
        m = (a + b) / 2; ys = [(y0, y1)]
        for h in holes:
            if h[0] < m < h[1]: ys = [q for p, r in ys for q in ((p, min(r, h[2])), (max(p, h[3]), r)) if q[1] - q[0] > .05]
        # the buried strip under a doorway (wall from F - 1, hole from F): its top .04 under the floor, never on its plane
        out += [(a, b, p, r - .04 if p == y0 and r - p <= 1.01 and any(abs(r - h[2]) < 1e-6 for h in holes) else r) for p, r in ys]
    return out


def wall_x(name, room, z0, z1, x, y0, y1, holes, pal, side):
    """a wall along z at x (side +1: it stands x..x+T, -1: x-T..x); holes in z"""
    xc = x + side * T / 2
    for i, (a, b, p, q) in enumerate(holes_cut(z0, z1, y0, y1, holes)):
        box('%s_%d' % (name, i), room, 'wall', (xc, (p + q) / 2, (a + b) / 2), (T, q - p, b - a), pal)


def wall_z(name, room, x0, x1, z, y0, y1, holes, pal, side):
    zc = z + side * T / 2
    for i, (a, b, p, q) in enumerate(holes_cut(x0, x1, y0, y1, holes)):
        box('%s_%d' % (name, i), room, 'wall', ((a + b) / 2, (p + q) / 2, zc), (b - a, q - p, T), pal)


ROOMS = {}

# ----------------------------------------------------------------------------- barricade windows (Maps 1/2 contract)
# A boarded service hatch in a wall bay: a 6 x 6 opening (sill 3, head 9) into a dark maintenance void behind the wall
# (10 wide, 12 deep, closed), where the window's two spawns stand. BuildLab.windows() builds the hatch surround over the
# bay's lower band (the kit's WallLo is skipped there: the hole blocks it), the Windows model (Block, Outside, Inside, 6
# planks, Repair prompt) and the spawns (attrs Window, Zone). Per room: (side, u near the bay wanted).
WIN_SILL, WIN_TOP, WIN_W, POCKET_W, POCKET_D, POCKET_H = 3.0, 9.0, 6.0, 10.0, 12.0, 11.0
WIN_SPEC = {'DeconC2': [('S', -71)], 'DeconHub': [('S', -116)], 'Wing': [('E', 252), ('W', 210)], 'Cafe': [('W', 336), ('S', 140)],
            'Server': [('N', 74), ('W', 483)], 'Power': [('E', 280)], 'Quarters': [('E', 346), ('W', 306)], 'VaultLift': [('E', 450)]}
WINDOWS = []
BAY = 14.0                                                              # lab_dress.BW: the kit's bay width


def bay_at(u0, u1, want, inner=False):
    """the dressing's bay (lab_dress.dress_wall: n = round(L / 14) equal bays) holding u = want -> (a, b). inner (windows):
    never an end bay when there are 3+: its frame (stiles at the bay's ends) met the corner wall + that wall's kit panels (map3 fix 3, user:
    "this zombie way is partly stuck in wall" - Window_Quarters_2 in the corner bay)"""
    n = max(1, round((u1 - u0) / BAY)); w = (u1 - u0) / n; i = min(n - 1, max(0, int((want - u0) // w)))
    if inner and n >= 3: i = min(n - 2, max(1, i))
    return u0 + i * w, u0 + (i + 1) * w


def win_plan(name, zone, r, f, holes):
    """add each window's hole to holes; record it (+ its void's boxes) in WINDOWS / BOXES"""
    x0, x1, z0, z1 = r
    for k, (sd, want) in enumerate(WIN_SPEC.get(name, [])):
        u0, u1 = (x0, x1) if sd in 'NS' else (z0, z1)
        a, b = bay_at(u0, u1, want); u = (a + b) / 2
        holes.setdefault(sd, []).append((u - WIN_W / 2, u + WIN_W / 2, f + WIN_SILL, f + WIN_TOP))
        line = {'N': z1, 'S': z0, 'W': x1, 'E': x0}[sd]
        out = {'N': (0, 1), 'S': (0, -1), 'W': (1, 0), 'E': (-1, 0)}[sd]                       # outward (into the void)
        yaw = {'N': 180, 'S': 0, 'W': 270, 'E': 90}[sd]                                          # LookVector = outward
        pos = (u, f, line) if sd in 'NS' else (line, f, u)
        wn = 'Window_%s_%d' % (name, k + 1)
        WINDOWS.append(dict(name=wn, zone=zone, pos=[round(v, 3) for v in pos], yaw=yaw, bay=[round(a, 3), round(b, 3)], side=sd))
        # the void: floor, back, two sides, lid (outside the wall: wall line + T .. + T + POCKET_D)
        d0, d1 = T, T + POCKET_D; dm = (d0 + d1) / 2
        def P(along, depth, y): return (u + along, y, line + out[1] * depth) if sd in 'NS' else (line + out[0] * depth, y, u + along)
        def S(w_along, w_depth, h): return (w_along, h, w_depth) if sd in 'NS' else (w_depth, h, w_along)
        box(wn + '_VFloor', name, 'floor', P(0, dm, f - .5), S(POCKET_W + 2 * T, POCKET_D, 1), 'fill')
        box(wn + '_VLid', name, 'ceil', P(0, dm, f + POCKET_H + .5), S(POCKET_W + 2 * T, POCKET_D, 1), 'fill')
        box(wn + '_VBack', name, 'wall', P(0, d1 + T / 2, f + POCKET_H / 2), S(POCKET_W + 2 * T, T, POCKET_H + 2), 'fill')
        for s in (-1, 1):
            box('%s_VSide%d' % (wn, s), name, 'wall', P(s * (POCKET_W / 2 + T / 2), dm, f + POCKET_H / 2), S(T, POCKET_D, POCKET_H + 2), 'fill')


# ----------------------------------------------------------------------------- wall-buys (Config/WallBuysLab, generated)
# (room, side, u near the bay wanted, weapon): the chalk board on the centre of a bay's lower band, 5.4 over the floor.
# The board's plane = the shell wall's inner face + WB_OUT (the kit WallLo field's face; measured in Studio).
WB_SPEC = [('DeconC1', 'N', -32, 'SMG'), ('DeconHub', 'W', 208, 'Patriot'), ('Wing', 'E', 222, 'Ranger'), ('Cafe', 'S', 100, 'Shotgun'),
           ('Server', 'S', 38, 'MG'), ('Quarters', 'N', -145, 'Coachgun'), ('Obs', 'W', 420, 'Speakeasy')]
WB_OUT = .7
WALLBUYS = []


def room(name, zone, x0, x1, z0, z1, floor, roof, pal, skip='', holes=None, floor_slab=True, roof_slab=True, label=None, wall_floor=None):
    """holes: {'N'|'S'|'E'|'W': [(u0, u1, y0, y1)]} with u = x on N/S walls, z on E/W walls (absolute). N = +z, S = -z,
    W = +x (west, left walking in), E = -x"""
    holes = {k: list(v) for k, v in (holes or {}).items()}
    win_plan(name, zone, (x0, x1, z0, z1), floor, holes)
    ROOMS[name] = dict(zone=zone, r=(x0, x1, z0, z1), f=floor, top=roof, skip=skip, holes=holes, wf=wall_floor, pal=pal)
    # walls stop under their own roof slab (it covers them, T over every side): never a 1-stud strip of wall on the slab's
    # edge plane / top (the Observatory's roof edge flickered against its side walls, map3-leftovers)
    y0, y1 = (wall_floor if wall_floor is not None else floor) - 1.0, roof + (0.0 if roof_slab else 1.0)

    def ext(side, at):            # does side's wall close the corner at u = at?
        return side not in skip and not any(h[0] - .01 <= at <= h[1] + .01 for h in holes.get(side, []))
    for sd, z, sg in (('S', z0, -1), ('N', z1, 1)):
        if sd not in skip: wall_z(name + '_W' + sd, name, x0 - T * ext('E', z), x1 + T * ext('W', z), z, y0, y1, holes.get(sd, []), pal + '_wall', sg)
    if 'E' not in skip: wall_x(name + '_WE', name, z0, z1, x0, y0, y1, holes.get('E', []), pal + '_wall', -1)
    if 'W' not in skip: wall_x(name + '_WW', name, z0, z1, x1, y0, y1, holes.get('W', []), pal + '_wall', 1)
    if floor_slab: box(name + '_Floor', name, 'floor', ((x0 + x1) / 2, floor - .5, (z0 + z1) / 2), (x1 - x0, 1, z1 - z0), pal + '_floor')
    if roof_slab: box(name + '_Roof', name, 'ceil', ((x0 + x1) / 2, roof + .5, (z0 + z1) / 2), (x1 - x0 + 2 * T, 1, z1 - z0 + 2 * T), pal + '_ceil')
    ZONES.append(dict(name=name, zone=zone, c=[(x0 + x1) / 2, floor, (z0 + z1) / 2], s=[x1 - x0, roof - floor, z1 - z0], label=label or name))


def stair(name, room_, x0, x1, z0, z1, ya, yb, axis, pal, rise=.55):
    """straight flight on a rect: ya at the low end of the axis, yb at the high end (axis 'z+' climbs toward +z etc.);
    solid treads (closed under-body: nobody wedges under it)"""
    n = max(1, int(math.ceil(abs(yb - ya) / rise))); dy = (yb - ya) / n
    L = (z1 - z0) if axis[0] == 'z' else (x1 - x0); run = L / n; sgn = 1 if axis[1] == '+' else -1
    low = min(ya, yb) - 1.0
    for i in range(n):
        top = ya + dy * (i + 1) if dy > 0 else ya + dy * i         # (a flight going down starts level with its floor: no .54 drop at its head, map3 pass 1 T2)
        a = i * run
        if axis[0] == 'z':
            zz0 = z0 + a if sgn > 0 else z1 - a - run
            box('%s_T%d' % (name, i), room_, 'stair', ((x0 + x1) / 2, (top + low) / 2, zz0 + run / 2), (x1 - x0, top - low, run + .02), pal)
        else:
            xx0 = x0 + a if sgn > 0 else x1 - a - run
            box('%s_T%d' % (name, i), room_, 'stair', (xx0 + run / 2, (top + low) / 2, (z0 + z1) / 2), (run + .02, top - low, z1 - z0), pal)
    # the walk surface: a hidden ramp on the line through the tread noses (map3 pass 2 N1: the navmesh had a hole across
    # the cafe stair's middle - zombies went 886 studs round the map; a smooth ramp joins every flight's two halves)
    lo_hi = sgn if dy > 0 else -sgn                      # +1: the flight climbs toward +axis
    u0, u1 = (z0, z1) if axis[0] == 'z' else (x0, x1)
    if lo_hi > 0: ua, ub, y_a, y_b = u0 - run, u1 - run, min(ya, yb), max(ya, yb)    # (one run toward the foot: the plane
    else: ua, ub, y_a, y_b = u0 + run, u1 + run, max(ya, yb), min(ya, yb)           #  through every nose, the top tread flat)
    ln = math.hypot(ub - ua, y_b - y_a); th = -math.atan2(y_b - y_a, ub - ua)
    um, ym = (ua + ub) / 2 - .5 * math.sin(th), (y_a + y_b) / 2 - .5 * math.cos(th)   # (the slab hangs under the line: its centre .5 down its own up)
    if axis[0] == 'z': box(name + '_Ramp', room_, 'ramp', ((x0 + x1) / 2, ym, um), (x1 - x0 - .1, 1, ln), pal, pitch=math.degrees(th))
    else: box(name + '_Ramp', room_, 'ramp', (um, ym, (z0 + z1) / 2), (z1 - z0 - .1, 1, ln), pal, yaw=90, pitch=math.degrees(th))
    STAIRS.append(dict(name=name, r=(x0, x1, z0, z1), ya=ya, yb=yb, axis=axis))


def hook(kind, name, pos, yaw=0.0, **attrs):
    HOOKS.append(dict(kind=kind, name=name, pos=[round(v, 3) for v in pos], yaw=yaw, attrs=attrs))


def spawn(name, zone, pos, burst=False, **attrs):
    SPAWNS.append(dict(name=name, pos=[round(v, 3) for v in pos], attrs=dict(Zone=zone, Ground=True, **({'Burst': True} if burst else {}), **attrs)))


def door(name, opens, cost, pos, yaw, w, h, kind='Door', zone_from=None, style=None):
    """a buy door: shutter in the opening (pos = floor centre of the opening, yaw: LookVector = toward the zone it opens);
    style 'swing' = a painted swing-door pair (the staff side) instead of the security shutter"""
    DOORS.append(dict(name=name, opens=opens, cost=cost, pos=[round(v, 3) for v in pos], yaw=yaw, w=w, h=h, kind=kind, style=style))


def light(zone, group, pos, color, bright, rng, kind='Point', shadows=False, name='LabLamp', face=None, angle=None):
    LIGHTS.append(dict(zone=zone, group=group, pos=[round(v, 3) for v in pos], col=color, b=bright, r=rng, k=kind, sh=shadows, n=name, face=face, ang=angle))


def polar(r, th, y=0.0):
    """core frame: th degrees from +Z (north) toward +X (west)"""
    t = math.radians(th); return (CORE[0] + r * math.sin(t), y, CORE[1] + r * math.cos(t))


# =====================================================================================================  zone 1 (LabZ1)
# The antechamber is LabZ1's kit (render-only meshes): its colliders + the closed vault leaf live here.
A = 'Ante'
ROOMS[A] = dict(zone=1, r=(-24, 24, 121, 202), f=F, top=-18)
box('Ante_Floor', A, 'floor', (0, F - .6, 161.5), (52, 1, 81), 'fill')   # (.06 under kit H's slab tops (F - .04); .1 under kit H's floor plates and grate: never on their plane)
for s in (-1, 1):
    x = s * 25
    if s < 0:  # the -X (east) wall: the decon door z 187-195, 12 tall
        for i, (a, b, p, q) in enumerate(holes_cut(121, 202, F, -18, [(187, 195, F, F + 12)])):
            box('Ante_WallE_%d' % i, A, 'wall', (x, (p + q) / 2, (a + b) / 2), (2, q - p, b - a), 'fill')
    else:
        box('Ante_WallW', A, 'wall', (x, (F - 18) / 2, 161.5), (2, 28, 81), 'fill')
box('Ante_Ceil', A, 'ceil', (0, -17.5, 161.5), (52, 1, 85), 'fill')
for z0, z1 in ((152, 154), (178, 180)):                               # pressure walls A + B: a 13 x 14 doorway
    for i, (a, b, p, q) in enumerate(holes_cut(-24, 24, F, -18, [(-6.5, 6.5, F, F + 14)])):
        box('Ante_P%d_%d' % (z0, i), A, 'wall', ((a + b) / 2, (p + q) / 2, (z0 + z1) / 2), (b - a, q - p, z1 - z0), 'fill')
box('Ante_LeafA', A, 'wall', (5.2, F + 7.025, 153), (2.6, 13.95, 1.0), 'fill')   # (.05 off the kit's floor plane)   # the jammed outer leaf's 2.6 at the +X jamb
for s in (-1, 1):                                                     # the airlock chamber is 22 wide: filler both sides
    box('Ante_LockFill%d' % s, A, 'wall', (s * 17.5, (F - 18) / 2, 166), (13, 28, 24), 'fill')
box('Ante_LockCeil', A, 'ceil', (0, -27.5, 166), (22, 1, 24), 'fill')
box('Ante_ObsCeil', A, 'ceil', (0, -27.5, 191), (48, 1, 22), 'fill')
for i, (a, b, p, q) in enumerate(holes_cut(-24, 24, F, -18, [(-18, 18, F + 4, F + 13)])):     # the window wall (z 202..203.2)
    box('Ante_Win_%d' % i, A, 'wall', ((a + b) / 2, (p + q) / 2, 202.6), (b - a, q - p, 1.2), 'fill')
box('Ante_WinGlass', A, 'glass', (0, F + 8.5, 202.6), (36, 9, .3), 'glass')
box('Ante_Vault', A, 'wall', (0, (F - 18) / 2, 120), (52, 28, 2), 'fill')    # behind the bore: the vault wall + the closed leaf
hook('marker', 'PlayerSpawn', (0, F, 140), 180)
ZONES.append(dict(name='Ante', zone=1, c=[0, F, 161.5], s=[48, 28, 81], label='Vault Antechamber'))

# =====================================================================================================  zone 2 Decon Halls
# c1 east from the decon door, U1 south, c2 west, the stair down north UNDER c1 into the Specimen Wing; the hub (decon
# control) off c1's east end: the STAFF door north into the Staff Hall (bought; the Power Station is two doors on, map3
# published review "power is found way too early"), the window into the Power Station kept (it is seen early). Floors -46, roofs 20.
DR = F + 20
room('DeconC1', 2, -92, -26, 185, 197, F, DR, 'decon', skip='WE', label='Decon Halls')
room('DeconU1', 2, -104, -92, 153, 197, F, DR, 'decon', skip='E', holes={'W': [(185, 197, F, DR), (153, 165, F, DR)]})
room('DeconC2', 2, -92, -46, 153, 165, F, DR, 'decon', skip='WE')
PW_WIN = (191.0, 204.0)                                                # the hub's E wall: the window into the Power Station
STAFF_DOOR = (-122.0, -112.0, 11.0)                                    # the hub's N wall: the staff swing doors (x0, x1, height)
room('DeconHub', 2, -126, -106, 165, 217, F, DR, 'decon', skip='W', holes={'N': [(STAFF_DOOR[0], STAFF_DOOR[1], F, F + STAFF_DOOR[2])],
     'E': [(PW_WIN[0], PW_WIN[1], F + 3.5, F + 13)]}, label='Decon Control')
box('DeconHub_PowerGlass', 'DeconHub', 'glass', (-127, F + 8.25, sum(PW_WIN) / 2), (.3, 9.5, PW_WIN[1] - PW_WIN[0]), 'glass')
wall_x('Decon_HubLine', 'DeconHub', 151, 219, -106, F - 1, DR + 1, [(185, 197, F, F + 12)], 'decon_wall', 1)
# the stair: landing -46 (z 153..163), flight down to -66 (z 163..200), foot z 200..202; under c1's slab from z 183
ST_X0, ST_X1 = -46.0, -34.0
ROOMS['DeconStair'] = dict(zone=2, r=(ST_X0, ST_X1, 153, 202), f=F, top=DR)
ZONES.append(dict(name='DeconStair', zone=2, c=[(ST_X0 + ST_X1) / 2, F - 20, 177.5], s=[ST_X1 - ST_X0, DR - F + 20, 49], label='Decon Halls'))
for sd, x, sg, hl in (('E', ST_X0, -1, [(153, 165, F, DR)]), ('W', ST_X1, 1, [])):     # its side walls stop under c1's slab
    wall_x('DeconStair_W%sHi' % sd, 'DeconStair', 151, 183, x, F - 21, DR + 1, hl, 'decon_wall', sg)
    wall_x('DeconStair_W%sLo' % sd, 'DeconStair', 183, 201.9, x, F - 21, F - 1, [], 'decon_wall', sg)   # (.1 short of the Wing wall it meets: map3 pass 1 Z6)
wall_z('DeconStair_WS', 'DeconStair', ST_X0 - T, ST_X1 + T, 153, F - 1, DR + 1, [], 'decon_wall', -1)
box('DeconStair_Landing', 'DeconStair', 'floor', ((ST_X0 + ST_X1) / 2, F - .5, 158), (12, 1, 10), 'decon_floor')
stair('DeconStair_Flight', 'DeconStair', ST_X0, ST_X1, 163, 200, F, F - 20, 'z+', 'decon_floor')
box('DeconStair_Foot', 'DeconStair', 'floor', ((ST_X0 + ST_X1) / 2, F - 20.5, 201), (12, 1, 2), 'wing_floor')
box('DeconStair_RoofHi', 'DeconStair', 'ceil', ((ST_X0 + ST_X1) / 2, DR + .5, 168), (16, 1, 30), 'decon_ceil')
box('DeconStair_RoofLo', 'DeconStair', 'ceil', ((ST_X0 + ST_X1) / 2, F - 2.0, 192.5), (12, 1, 19), 'decon_ceil')   # under c1's floor slab
door('Door_Decon', 2, 750, (-25.0, F, 191), 90, 8, 12)                # LabZ1's decon door (x -24, z 187..195)
door('Door_Wing', 3, 1000, ((ST_X0 + ST_X1) / 2, F - 20, 202.2), 180, 12, 12)
hook('CoolantSpot', 'CoolantB', (-98, F, 160), 0, Spot='B')
light(2, 'Main', (-60, DR - 1.2, 191), (205, 225, 255), 1.4, 15, 'Surface', face='Bottom', angle=100)

# =====================================================================================================  zone 3 Specimen Wing
WF, WR = F - 20, F + 24                                                # floor -66, roof -22 (44 tall)
WZ0, WZ1 = 203.2, 270.0
VP = 10.0                                                              # viewport half angle (two 5-degree core segments a side)
VPW = R_OUT * math.sin(math.radians(VP))                               # its half width at the core's outer face (13.2)
room('Wing', 3, -100, 90, WZ0, WZ1, WF, WR, 'wing', skip='S',
     holes={'N': [(-VPW, VPW, WF, WF + 40), (70, 82, WF, WF + 16)]}, label='Specimen Wing')
for i, (a, b, p, q) in enumerate(holes_cut(-102, 92, WF - 1, WR + 1, [(-24.1, 24.1, F - 1, WR + 2), (ST_X0, ST_X1, WF, WF + 12)])):
    box('Wing_WS_%d' % i, 'Wing', 'wall', ((a + b) / 2, (p + q) / 2, 202.2), (b - a, q - p, 2), 'wing_wall')
box('Wing_WS_Under', 'Wing', 'wall', (0, (WF - 1 + F) / 2, 202.6), (48.2, F - WF + 1, 1.2), 'wing_wall')   # below LabZ1's window wall
# the S viewport: a 26 x 40 glass bay through to the core (z 272..279), the coolant rig in front
SVZ = CORE[1] - R_OUT * math.cos(math.radians(VP)) + .3                # the outer face at the bay's sides (279.5)
box('Wing_SVPortGlass', 'Wing', 'glass', (0, WF + 20, CORE[1] - R_OUT - .3), (2 * VPW, 40, .3), 'glass')
for s in (-1, 1): box('Wing_SVPortSide%d' % s, 'Wing', 'wall', (s * (VPW + 1), WF + 20.5, (272 + SVZ) / 2), (2, 41, SVZ - 272), 'vport')
box('Wing_SVPortHead', 'Wing', 'wall', (0, WF + 40.98, (272 + SVZ) / 2), (2 * VPW + 4, 2.04, SVZ - 272), 'vport')
box('Wing_SVPortSill', 'Wing', 'floor', (0, WF - .5, (270 + CORE[1] - R_OUT) / 2), (2 * VPW, 1, CORE[1] - R_OUT - 270), 'vport_sill')
hook('Viewport', 'ViewportS', (0, WF + 20, CORE[1] - R_OUT - .3), 0, Dir='S')
hook('CoolantRig', 'CoolantRig', (0, WF, 274.5), 0)
hook('TankBig', 'TankBig', (0, WF, 244), 0, Row=0)
TANKS = []
for row, z in ((1, 218.0), (2, 236.0), (3, 254.0)):
    for x in (-82, -64, -46, -28, 28, 46, 64, 80):
        if row == 2 and abs(x) == 28: continue                           # the lane round the big tank
        TANKS.append((x, z, row)); hook('Tank', 'Tank_%d_%d' % (row, x), (x, WF, z), 0, Row=row)
hook('CoolantSpot', 'CoolantD', (-90, WF, 262), 0, Spot='D')
light(3, 'Main', (0, WR - 1.5, 236), (205, 225, 255), 1.0, 24, 'Spot', shadows=True, face='Bottom', angle=60)

# =====================================================================================================  zone 4 Cafeteria
CX0, CX1, CZ0, CZ1 = 84.0, 164.0, 290.0, 390.0
CR = F + 22
# (map3 pass 1 T1: the door sat beside the flight's top 8 steps, only 4 of its 12 over the landing: the walk stopped
# at the landing's end wall. Now a 14-deep landing past the top tread and the whole door over it, 1 clear of the flight)
room('CafeStair', 4, 70, 82, 272, 320, WF, CR, 'cafe', skip='SW', floor_slab=False, label='Cafeteria Stair')
stair('CafeStair_Flight', 'CafeStair', 70, 82, 272, 306, WF, F, 'z+', 'cafe_floor')
box('CafeStair_Top', 'CafeStair', 'floor', (76, F - .5, 313), (12, 1, 14), 'cafe_floor')
wall_x('CafeStair_WWlo', 'CafeStair', 290, 320, 82, WF - 1, F - 1, [], 'cafe_wall', 1)   # (under the cafe floor beside the flight: the cafe's wall starts at its floor; lab_sky)
box('CafeStair_Under', 'CafeStair', 'floor', (76, WF - .5, 289), (12, 1, 34), 'cafe_floor')   # (the floor under the flight: its open risers showed the void, map3 published review 'sky beside the cafe stair'; lab_sky)
wall_x('CafeStair_WW', 'CafeStair', 272, 290, 82, WF - 1, CR, [], 'cafe_wall', 1)    # (its +x side south of the cafe: was open to the void, map3 published review)
room('Cafe', 4, CX0, CX1, CZ0, CZ1, F, CR, 'cafe', roof_slab=False,
     holes={'E': [(307, 319, F, F + 12), (CORE[1] - VPW, CORE[1] + VPW, F + 2, F + 18)], 'N': [(112, 124, F, F + 12)]}, label='Cafeteria')
# the roof: the dropped ceiling broken open to +34 over the middle (x 104..144, z 320..360)
for nm, (x0, x1, z0, z1) in (('S', (CX0 - T, CX1 + T, CZ0 - T, 320)), ('N', (CX0 - T, CX1 + T, 360, CZ1 + T)), ('E', (CX0 - T, 104, 320, 360)), ('W', (144, CX1 + T, 320, 360))):
    box('Cafe_Roof' + nm, 'Cafe', 'ceil', ((x0 + x1) / 2, CR + .5, (z0 + z1) / 2), (x1 - x0, 1, z1 - z0), 'cafe_ceil')
for nm, (x0, x1, z0, z1) in (('S', (102, 146, 318, 320)), ('N', (102, 146, 360, 362)), ('E', (102, 104, 320, 360)), ('W', (144, 146, 320, 360))):
    box('Cafe_Well' + nm, 'Cafe', 'wall', ((x0 + x1) / 2, CR + 7, (z0 + z1) / 2), (x1 - x0, 12, z1 - z0), 'cafe_wall')  # (standing ON the roof slab: its sides never overlap the slab's edge faces - round 3 zfight)
box('Cafe_RoofHi', 'Cafe', 'ceil', (124, CR + 13.5, 340), (44, 1, 44), 'cafe_ceil')
# the kitchen (x 136..164, z 362..390): a partition with a 10-wide pass (the choke)
wall_z('Cafe_KitS', 'Cafe', 134, CX1, 362, F - 1, CR, [(144, 154, F, F + 10)], 'cafe_wall', -1)
wall_x('Cafe_KitE', 'Cafe', 362, CZ1, 136, F - 1, CR, [], 'cafe_wall', -1)
# the W viewport: a short reveal from the cafe wall to the core's outer face, glass at the core
VWX = CORE[0] + R_OUT * math.cos(math.radians(VP)) - .3
for s in (-1, 1): box('Cafe_VPortSide%d' % s, 'Cafe', 'wall', ((VWX + 82) / 2, F + 10, CORE[1] + s * (VPW + 1)), (82 - VWX, 18, 2), 'vport')
box('Cafe_VPortGlass', 'Cafe', 'glass', (CORE[0] + R_OUT + .3, F + 10, CORE[1]), (.3, 16, 2 * VPW), 'glass')
box('Cafe_VPortSill', 'Cafe', 'floor', ((VWX + 82) / 2, F + 1.52, CORE[1]), (82 - VWX, 1.04, 2 * VPW + 2), 'vport_sill')   # (.04 over the core wall's cut: never its plane)
box('Cafe_VPortHead', 'Cafe', 'wall', ((VWX + 82) / 2, F + 18.48, CORE[1]), (82 - VWX, 1.04, 2 * VPW + 2), 'vport')
door('Door_Cafe', 4, 1000, (83.0, F, 313), 270, 12, 12)
hook('Viewport', 'ViewportW', (CORE[0] + R_OUT + .3, F + 10, CORE[1]), 270, Dir='W')
hook('BoxSpot', 'BoxCafe', (124, F, 340), 0)
hook('CoolantSpot', 'CoolantC', (150, F, 380), 0, Spot='C')
hook('PerkSpot', 'PerkCafe', (162.0, F, 300), 90)
light(4, 'Main', (124, CR + 12.5, 340), (255, 200, 150), 1.6, 18, 'Spot', shadows=True, face='Bottom', angle=110)

# =====================================================================================================  zone 5 Server Room
SX0, SX1, SZ0, SZ1 = -60.0, 130.0, 436.0, 496.0
SR = F + 42                                                            # roof underside -4; its slab -4..0 is the upper floor
ROD_TH = 45.0
ROD_HW = 12.0                                                          # the Rod Bay: 24 clear (its walls close the core's 20-degree cut)
ux, uz = math.sin(math.radians(ROD_TH)), math.cos(math.radians(ROD_TH))
t_wall = (SZ0 - T - CORE[1]) / uz                                       # where the spoke's centre line meets the server S wall
rod_x = CORE[0] + ux * t_wall
rod_hw = (ROD_HW + T) / uz + 1.0                                         # half its footprint along the server wall
room('ServerHall', 5, 112, 124, 392, 434, F, F + 14, 'server', skip='SN', label='Server Corridor')
room('Server', 5, SX0, SX1, SZ0, SZ1, F, SR, 'server', roof_slab=False,
     holes={'S': [(112, 124, F, F + 12), (rod_x - ROD_HW, rod_x + ROD_HW, F, F + 16), (-VPW, VPW, F + 4, F + 22)], 'E': [(446, 460, F, F + 14)]},
     label='Server Room')
TX0, TX1, TZ0, TZ1 = -60.0, -44.0, 466.0, 496.0                       # the stair tower in the server's NE corner (zone 7)
box('Server_RoofA', 'Server', 'ceil', ((SX0 - T + TX1 + T) / 2, SR + 2, (SZ0 - T + TZ0 - T) / 2), (TX1 - SX0 + 2 * T, 4, TZ0 - SZ0), 'server_ceil')
box('Server_RoofB', 'Server', 'ceil', ((TX1 + T + SX1 + T) / 2, SR + 1.98, (SZ0 + SZ1) / 2), (SX1 - TX1, 3.96, SZ1 - SZ0 + 2 * T), 'server_ceil')
door('Door_Server', 5, 1250, (118, F, 391), 180, 12, 12)
# the N viewport reveal (z 430..434) under T3
VNZ = CORE[1] + R_OUT * math.cos(math.radians(VP)) - .3
for s in (-1, 1): box('Server_VPortSide%d' % s, 'Server', 'wall', (s * (VPW + 1), F + 13, (VNZ + SZ0 - T) / 2), (2, 18, SZ0 - T - VNZ), 'vport')
box('Server_VPortGlass', 'Server', 'glass', (0, F + 13, CORE[1] + R_OUT + .3), (2 * VPW, 18, .3), 'glass')
box('Server_VPortSill', 'Server', 'floor', (0, F + 3.52, (VNZ + SZ0 - T) / 2), (2 * VPW + 2, 1.04, SZ0 - T - VNZ), 'vport_sill')
box('Server_VPortHead', 'Server', 'wall', (0, F + 22.48, (VNZ + SZ0 - T) / 2), (2 * VPW + 2, 1.04, SZ0 - T - VNZ), 'vport')
# the cold-aisle catwalk (+16) along the N wall with two stairs
CW = F + 16
box('Server_Catwalk', 'Server', 'floor', (37, CW - .4, 491), (150, .8, 10), 'grate')
stair('Server_CatStairA', 'Server', 104, 112, 452, 486, F, CW, 'z+', 'grate')
stair('Server_CatStairB', 'Server', -30, -22, 452, 486, F, CW, 'z+', 'grate')
hook('Terminal', 'T1', (40, F, 466), 90, Id='T1')
hook('Terminal', 'T2', (20, CW, 488.5), 0, Id='T2')
hook('Terminal', 'T3', (0, F, 440), 0, Id='T3')
hook('Viewport', 'ViewportN', (0, F + 13, CORE[1] + R_OUT + .3), 180, Dir='N')
hook('PerkSpot', 'PerkServer', (128.0, F, 466), 90)
hook('BoxSpot', 'BoxServer', (-36, F, 444), 270)
light(5, 'Main', (25, F + 0.3, 466), (205, 225, 255), 1.0, 10, 'Surface', face='Top', angle=120)

# the Rod Bay spoke (zone 6): 24 clear at 45 deg (NW), from the core wall (r 76) to the server room's S wall, where the
# story door (RodBayDoor, Opens 6) stands square IN that wall (map3 published review: "the rod bay is completely out of
# place breaking the map": the turned box ran 9 studs into the server room on one side and stopped 8 short of the wall on
# the other). Each side wall ends inside the server wall (z 434..436); the floor runs on under the server floor (.04 lower:
# hidden there); the roof is the turned slab to t 99 + a square slab over the mouth's wedge (.04 higher: no shared plane)
def spoke_pt(t, o, y=0.0): return (CORE[0] + ux * t + uz * o, y, CORE[1] + uz * t - ux * o)
RB_Y0, RB_Y1 = F, F + 24
ROOMS['RodBay'] = dict(zone=6, r=None, f=F, top=RB_Y1)
RB_T0 = R_OUT - 3
SW_Z = SZ0 - T                                                         # the server wall's south face (434)
for s in (-1, 1):
    o = s * (ROD_HW + 1)
    t_end = (SW_Z + .5 - CORE[1] + ux * (o - s)) / uz                    # (its inner corner .5 into the server wall)
    a = spoke_pt((RB_T0 + t_end) / 2, o)
    box('RodBay_Wall%d' % s, 'RodBay', 'wall', (a[0], (RB_Y0 + RB_Y1) / 2 - .02, a[2]), (2, RB_Y1 - RB_Y0 + 1.96, t_end - RB_T0), 'core_wall', yaw=ROD_TH)   # (top .04 under the roof's top)
RB_T1 = (SW_Z + 2 - CORE[1] + ux * ROD_HW) / uz                         # the floor's far end: past the bay's last corner
m = spoke_pt((RB_T0 + RB_T1) / 2, 0)
box('RodBay_Floor', 'RodBay', 'floor', (m[0], F - .6, m[2]), (2 * ROD_HW, 1, RB_T1 - RB_T0), 'core_floor', yaw=ROD_TH)
RB_TR = (SW_Z - CORE[1] - ux * (ROD_HW + 2)) / uz                        # the turned roof stops before it reaches the server wall
m = spoke_pt((RB_T0 + RB_TR) / 2, 0)
box('RodBay_Roof', 'RodBay', 'ceil', (m[0], RB_Y1 + .5, m[2]), (2 * ROD_HW + 4.08, 1, RB_TR - RB_T0), 'core_ceil', yaw=ROD_TH)
box('RodBay_RoofMouth', 'RodBay', 'ceil', ((59 + 102) / 2, RB_Y1 + .54, (412 + SW_Z + 1) / 2), (102 - 59, 1, SW_Z + 1 - 412), 'core_ceil')   # (clear of the core: r > 80)
hook('RodBayDoor', 'RodBayDoor', (rod_x, F, SZ0 - T / 2), 0, Opens=6, Width=2 * ROD_HW, Height=16)
ZONES.append(dict(name='RodBay', zone=6, c=list(spoke_pt((R_OUT + t_wall) / 2, 0, F)), s=[2 * ROD_HW, 24, t_wall - R_OUT], yaw=ROD_TH, label='Rod Bay'))
hook('PA', 'PA_RodBay', spoke_pt(R_OUT + 14, 0, F + 20), 0, Zone=6)

# =====================================================================================================  zone 8 Staff block
# (map3 rework, user 2026-12-18 "too many long corridors ... players have no clue where they are"): the short hall off the
# hub (HallA, kept) opens into the STAFF QUARTERS (canteen, bunks, showers, the big window into the core), its north door
# into the VAULT CELL LIFT room (an open cage lift down to the Vault Cell pit, a back stair), a short link to the server
# room. Zone 10 = the POWER STATION beside them (turbines, the shared Build/PowerBox = the backup power), bought from the Staff Hall.
HR = F + 24
QX0, QX1, QZ0, QZ1 = -180.0, -82.0, 300.0, 392.0
VX0, VX1, VZ0, VZ1 = -140.0, -82.0, 394.0, 460.0
PITF = F - 20                                                          # the Vault Cell pit floor (-66)
PX0, PX1, PZ0, PZ1 = -134.0, -100.0, 400.0, 440.0                       # the pit
LIFT_C = (-105.0, 435.0)                                               # the cage lift's car centre (10 x 10, the pit's NW corner)
room('HallA', 8, -124, -110, 219, 300, F, HR, 'hall', skip='SN', holes={'E': [(262, 270, F, F + 12)]}, label='Staff Hall')
room('Quarters', 8, QX0, QX1, QZ0, QZ1, F, HR, 'quarters', holes={'S': [(-124, -110, F, HR)], 'W': [(CORE[1] - VPW, CORE[1] + VPW, F + 2, F + 18)],
     'N': [(-122, -110, F, F + 12)]}, label='Staff Quarters')
VEX = CORE[0] - R_OUT * math.cos(math.radians(VP)) + .3
for s_ in (-1, 1): box('Hall_VPortSide%d' % s_, 'Quarters', 'wall', ((VEX - 80) / 2, F + 10, CORE[1] + s_ * (VPW + 1)), (VEX + 80, 18, 2), 'vport')
box('Hall_VPortGlass', 'Quarters', 'glass', (CORE[0] - R_OUT - .3, F + 10, CORE[1]), (.3, 16, 2 * VPW), 'glass')
box('Hall_VPortSill', 'Quarters', 'floor', ((VEX - 80) / 2, F + 1.52, CORE[1]), (VEX + 80, 1.04, 2 * VPW + 2), 'vport_sill')
box('Hall_VPortHead', 'Quarters', 'wall', ((VEX - 80) / 2, F + 18.48, CORE[1]), (VEX + 80, 1.04, 2 * VPW + 2), 'vport')
# the shower block: a walled cell in the quarters' NE corner (x -180..-160, z 364..392), its door on the W side; partitions
# floor to ceiling (map3 published review: "the walls in dormitory are all half walls, make them full walls up")
wall_z('Quarters_ShowerS', 'Quarters', -180, -158, 364, F - 1, HR, [], 'quarters_wall', -1)
wall_x('Quarters_ShowerW', 'Quarters', 364, 392, -160, F - 1, HR, [(372, 380, F, F + 9)], 'quarters_wall', 1)
# the dormitory (x -180..-130, z 300..362): partition walls with two doorways to the canteen side + one north
DORM_E, DORM_N = [(310, 318, F, F + 10), (340, 348, F, F + 10)], [(-150, -142, F, F + 10)]
wall_x('Quarters_DormE', 'Quarters', 300, 362, -130, F - 1, HR, DORM_E, 'quarters_wall', 1)
wall_z('Quarters_DormN', 'Quarters', -158, -128, 362, F - 1, HR, DORM_N, 'quarters_wall', 1)
# the Vault Cell lift room: a deck at -46 round the pit (-66); the pit's walls under the deck (the pit is lift-only)
room('VaultLift', 8, VX0, VX1, VZ0, VZ1, F, F + 28, 'vault', skip='S', floor_slab=False, wall_floor=PITF,
     holes={'W': [(446, 460, F, F + 14)]}, label='Vault Cell Lift')
for nm, (x0, x1, z0, z1) in (('S', (VX0, VX1, VZ0, PZ0)), ('N', (VX0, VX1, PZ1, VZ1)), ('E', (VX0, PX0, PZ0, PZ1)), ('W', (PX1, VX1, PZ0, PZ1))):
    box('VaultLift_Deck' + nm, 'VaultLift', 'floor', ((x0 + x1) / 2, F - .5, (z0 + z1) / 2), (x1 - x0, 1, z1 - z0), 'vault_floor')
box('VaultPit_Floor', 'VaultLift', 'floor', ((PX0 + PX1) / 2, PITF - .5, (PZ0 + PZ1) / 2), (PX1 - PX0, 1, PZ1 - PZ0), 'vault_floor')
for nm, c, sz in (('S', ((PX0 + PX1) / 2, PZ0 - T / 2), (PX1 - PX0 + 2 * T, PZ0 - (PZ0 - T))), ('N', ((PX0 + PX1) / 2, PZ1 + T / 2), (PX1 - PX0 + 2 * T, T)),
                  ('E', (PX0 - T / 2, (PZ0 + PZ1) / 2), (T, PZ1 - PZ0)), ('W', (PX1 + T / 2, (PZ0 + PZ1) / 2), (T, PZ1 - PZ0))):
    box('VaultPit_W' + nm, 'VaultLift', 'wall', (c[0], (PITF - 1 + F - 1) / 2, c[1]), (sz[0], F - PITF, sz[1]), 'vault_wall')
# (no stair: the lift is the only way down, map3 published review; zombies come out of the vent in the pit's S wall)
ZONES.append(dict(name='VaultPit', zone=8, c=[(PX0 + PX1) / 2, PITF, (PZ0 + PZ1) / 2], s=[PX1 - PX0, F - PITF, PZ1 - PZ0], label='Vault Cell Pit'))
hook('VaultLift', 'VaultLift', (LIFT_C[0], PITF, LIFT_C[1]), 0, Top=F, Bottom=PITF, Width=10)
# the Vault Cell in the middle of the pit floor, its front to the lift car (map3 fix 3, user: "the vault cells position isn't
# central"); Services/VaultCell turns the spot 180: its front = (sin yaw, cos yaw)
VC_AT = ((PX0 + PX1) / 2, (PZ0 + PZ1) / 2)
hook('VaultCellSpot', 'VaultCellSpot', (VC_AT[0], PITF, VC_AT[1]), round(math.degrees(math.atan2(LIFT_C[0] - VC_AT[0], LIFT_C[1] - VC_AT[1])), 1))
# the short link to the server room (where HallC met it)
room('VaultLink', 8, -80, -62, 446, 460, F, HR, 'vault', skip='EW', label='Vault Cell Lift')
box('VaultLink_CornerN', 'VaultLink', 'wall', (-81, (F - 1 + F + 28) / 2, 461), (2, 29, 2), 'vault_wall')   # (the corner post between the lift room's N wall and the link's: a 2-wide slot to the void, map3 published review 'slot by the server door'; lab_sky)
door('Door_VaultLink', 8, 1000, (-61.0, F, 453), 90, 12, 12)                # from the server room (zone 5) into the lift room
door('Door_Staff', 8, 750, ((STAFF_DOOR[0] + STAFF_DOOR[1]) / 2, F, 218), 180, STAFF_DOOR[1] - STAFF_DOOR[0], STAFF_DOOR[2], style='swing')   # decon control -> the staff hall
door('Door_PowerHall', 10, 750, (-125.0, F, 266), 90, 8, 12)               # the staff hall -> the power station (its only way in)
hook('Viewport', 'ViewportE', (CORE[0] - R_OUT - .3, F + 10, CORE[1]), 90, Dir='E')
light(8, 'Main', (-131, HR - 1, 346), (225, 232, 240), 1.2, 22, 'Surface', face='Bottom', angle=110)
light(8, 'Main', (-117, PITF + 26, 420), (190, 150, 255), 1.0, 26, 'Spot', shadows=True, face='Bottom', angle=80)

# =====================================================================================================  zone 10 Power Station
PWX0, PWX1, PWZ0, PWZ1, PWR = -180.0, -126.0, 190.0, 298.0, F + 40
room('Power', 10, PWX0, PWX1, PWZ0, PWZ1, F, PWR, 'power', skip='WNS', label='Power Station')
wall_z('Power_WS', 'Power', PWX0 - T, -128, PWZ0, F - 1, PWR, [], 'power_wall', -1)
box('Power_WHi0', 'Power', 'wall', (-127, (DR + 1 + PWR) / 2, (PWZ0 - T + 219) / 2), (T, PWR - DR - 1, 219 - PWZ0 + T), 'power_wall')
box('Power_WHi1', 'Power', 'wall', (-125, (HR + 1 + PWR) / 2, (219 + QZ0) / 2), (T, PWR - HR - 1, QZ0 - 219), 'power_wall')
box('Power_NHi', 'Power', 'wall', ((PWX0 - T + PWX1 + T) / 2, (HR + 1 + PWR) / 2, PWZ1 + T / 2), (PWX1 - PWX0 + 2 * T, PWR - HR - 1, T), 'power_wall')
hook('PowerSwitch', 'PowerSwitch', (-176.6, F, 250.75), 270)                # the shared PowerBox's prompt spot (Build/LabRework moves it onto PowerBox.spot)
light(10, 'Main', (-153, PWR - 1, 250), (255, 186, 110), 1.4, 30, 'Spot', shadows=True, face='Bottom', angle=100)

# =====================================================================================================  zone 6 Reactor Core
ZONES.append(dict(name='Core', zone=6, c=[CORE[0], PIT, CORE[1]], s=[2 * R_IN, CROOF - PIT, 2 * R_IN], label='Reactor Core'))
NSEG = 72                                                               # 5-degree wall segments: viewports cut whole segments
VPORTS = {0: (F + 4, F + 22), 90: (F + 2, F + 18), 180: (WF - 1, WF + 40), 270: (F + 2, F + 18)}   # th: (y0, y1), half angle VP
OBS_HA = 25.0


def seg_holes(th0, th1):
    """wall holes in the segment th0..th1 (whole segments: the hole edges sit on segment joints)"""
    out = []; mid = (th0 + th1) / 2

    def inside(c, ha): return abs((mid - c + 180) % 360 - 180) < ha
    for th, (y0, y1) in VPORTS.items():
        if inside(th, VP): out.append((y0, y1))
    if inside(ROD_TH, VP): out.append((F - .14, RB_Y1 + .06))   # (off the bay's floor top / roof underside / the ring deck's two levels, odd segments .04 further: no coplanar faces)
    if inside(0, OBS_HA): out.append((OBS_Y - 1, OBS_Y + 15))
    return out


for i in range(NSEG):
    th0, th1 = i * 360 / NSEG, (i + 1) * 360 / NSEG; th = (th0 + th1) / 2; rm = (R_IN + R_OUT) / 2; w = 2 * R_OUT * math.tan(math.pi / NSEG) + .05
    ys = [(PIT - 1, CROOF + 1)]
    for h0, h1 in seg_holes(th0, th1): ys = [q for p_, r_ in ys for q in ((p_, min(r_, h0)), (max(p_, h1), r_)) if q[1] - q[0] > .05]
    c = polar(rm, th)
    if i % 2: ys = [(y0 + .04, y1 - .04) for y0, y1 in ys]   # (neighbours overlap at the joints: their tops / cut edges .04 apart, pass 1 zfight)
    for j, (y0, y1) in enumerate(ys): box('Core_Wall_%d_%d' % (i, j), 'Core', 'wall', (c[0], (y0 + y1) / 2, c[2]), (w, y1 - y0, R_OUT - R_IN), 'core_wall', yaw=th)
box('Core_Pit', 'Core', 'floor', (CORE[0], PIT - 1, CORE[1]), (2, 2 * R_OUT, 2 * R_OUT), 'core_floor'); BOXES[-1]['shape'] = 'cyl'
box('Core_Roof', 'Core', 'ceil', (CORE[0], CROOF + 1, CORE[1]), (2, 2 * R_OUT + 2, 2 * R_OUT + 2), 'core_ceil'); BOXES[-1]['shape'] = 'cyl'


def ring(name, y, r0, r1, n, pal='grate'):
    for i in range(n):
        # (every other slab's top .04 down: neighbours overlap at their wedge joints, and two same-colour tops within .03
        # flicker too - the gate counts same-colour pairs since pass 1. Bridges stand .04 over the deck, landings .08)
        th = (i + .5) * 360 / n; w = 2 * r1 * math.tan(math.pi / n) + .1; c = polar((r0 + r1) / 2, th, y - .4 - (i % 2) * .04)
        box('%s_%d' % (name, i), 'Core', 'floor', c, (w, .8, r1 - r0), pal, yaw=th)


ring('Core_Ring0', RING0, 56, R_IN + .5, 48)
# (map3 pass 1 V4/V5: a ring deck crossing a viewport's glass height read as a wide dark band across the window: a steel
# transom on the glass at each deck line, the window reads as two panes)
for b_ in [b for b in BOXES if b['k'] == 'glass' and 'VPort' in b['n']]:
    g0, g1 = b_['c'][1] - b_['s'][1] / 2, b_['c'][1] + b_['s'][1] / 2
    for y_ in (RING0, RING18, RING36):
        if g0 + 1 < y_ - .4 < g1 - 1:
            s_ = list(b_['s']); th_ = min(range(3), key=lambda k: s_[k]); s_[th_] = .7; s_[1] = 1.6
            box(b_['n'].replace('Glass', 'Transom%d' % int(-y_)), b_['room'], 'wall', (b_['c'][0], y_ - .4, b_['c'][2]), s_, 'vport')
ring('Core_Ring18', RING18, 60, R_IN + .5, 48)
ring('Core_Ring36', RING36, 60, R_IN + .5, 48)
ring('Core_Collar', RING0, COL_R, COL_R + 8, 24)
BRIDGE_TH = (45, 135, 225, 315)
for k, th in enumerate(BRIDGE_TH):
    r0, r1 = COL_R + 7.8, 56.2; c = polar((r0 + r1) / 2, th, RING0 - .36)
    box('Core_Bridge%d' % (k + 1), 'Core', 'floor', c, (8, .8, r1 - r0), 'grate', yaw=th)
    hook('Bridge', 'Bridge%d' % (k + 1), polar((r0 + r1) / 2, th, RING0), th, Id=k + 1, Length=round(r1 - r0, 2), Width=8)


def flight(name, th, rc, ya, yb, length, width=6.0, land=(True, True)):
    """a straight flight hung tangent to the ring at angle th, centred at radius rc, climbing ya -> yb toward +th; a
    landing at each end reaching out over the deck's inner edge"""
    c = polar(rc, th); t = math.radians(th); tang = (math.cos(t), -math.sin(t))
    n = int(math.ceil(abs(yb - ya) / .55)); dy = (yb - ya) / n; run = length / n
    for i in range(n):
        o = -length / 2 + run * (i + .5); top = ya + dy * (i + .5) + dy / 2
        if min(abs(top - ya), abs(top - yb)) < .03: top -= .08                     # (the tread level with the lower deck: .08 under its plane (the deck's slabs alternate 0 / -.04) - zfight; it still bridges the gap)
        box('%s_T%d' % (name, i), 'Core', 'stair', (c[0] + tang[0] * o, top - .4, c[2] + tang[1] * o), (width, .8, run + .05), 'grate', yaw=th + 90)
    sh = -run if dy > 0 else run; th_r = -math.atan2(yb - ya, length)              # the hidden ramp through the noses (pass 2 N1)
    o = sh - .5 * math.sin(th_r)
    box('%s_Ramp' % name, 'Core', 'ramp', (c[0] + tang[0] * o, (ya + yb) / 2 - .5 * math.cos(th_r), c[2] + tang[1] * o), (width - .1, 1, math.hypot(length, yb - ya)), 'grate', yaw=th + 90, pitch=math.degrees(th_r))
    for k, (end, y) in enumerate(((-1, ya), (1, yb))):
        if not land[k]: continue
        o = end * (length / 2 + 2.5); p = (c[0] + tang[0] * o + math.sin(t) * 2.5, y - .32, c[2] + tang[1] * o + math.cos(t) * 2.5)   # 2.5 outward: it laps the deck's inner edge
        box('%s_L%d' % (name, k), 'Core', 'floor', p, (width + 8, .8, 5.2), 'grate', yaw=th + 90)
    STAIRS.append(dict(name=name, th=th, rc=rc, ya=ya, yb=yb, L=length))


flight('Core_FlightPitW', 90, 52.0, PIT, RING0, 44, land=(False, True))       # pit <-> ring 0 (west + east)
flight('Core_FlightPitE', 270, 52.0, RING0, PIT, 44, land=(True, False))
# (map3 pass 1 V3: the high +36 flights sit mid-quadrant (50 / 230), never over a viewport's sightline: Flight36W at 110
# was the lumpy dark shape across the top of the cafe viewport. The 18 flights' feet lap a bridge (135) or stand alone on
# the ring edge: a foot landing a stud from another flight's landing left an unrailed slot - lab_drops)
flight('Core_Flight18S', 155, 52.5, RING0, RING18, 34)                         # ring 0 -> +18 (rc 52.5: the agent clears ring 18's inner edge over the top half)
flight('Core_Flight18N', 325, 52.5, RING18, RING0, 34)
flight('Core_Flight36W', 50, 56.0, RING18, RING36, 34)                         # +18 -> +36
flight('Core_Flight36E', 230, 56.0, RING36, RING18, 34)
hook('CoreCentre', 'CoreCentre', (CORE[0], PIT, CORE[1]), 0, Radius=COL_R, PitY=PIT, Ring0=RING0, Ring18=RING18, Ring36=RING36, Roof=CROOF)
for k in range(6):
    th = k * 60 + 45; y = PIT + 14 + (k % 3) * 16                         # (15 off every viewport axis: an axial clamp arm, seen end-on, was a black block on the column - pass 1 V1/V2)
    hook('Clamp', 'Clamp%d' % (k + 1), polar(COL_R + 1.0, th, y), th + 180, Id=k + 1)
for k, th in enumerate((90, 270)): hook('ChainAnchor', 'ChainAnchor%d' % (k + 1), polar(61.5, th, RING18 + 1), th, Id=k + 1)
hook('RodSlot', 'RodSlot', polar(COL_R + 5, ROD_TH, RING0), ROD_TH)
hook('RodCrane', 'RodCrane', polar(COL_R + 5, ROD_TH, RING36 + 30), ROD_TH)
hook('RodLever', 'RodLever', polar(65, ROD_TH + 14, RING36), ROD_TH + 14)
hook('PA', 'PA_Core', polar(0, 0, CROOF - 8), 0, Zone=6)
light(6, 'Main', polar(COL_R + 2, 0, PIT + 1), (80, 210, 255), 3, 60, 'Spot', shadows=True, face='Top', angle=70)

# =====================================================================================================  zone 7 Observatory
OX0, OX1, OZ0, OZ1 = -30.0, 30.0, 398.0, 432.0
OR = OBS_Y + 14
room('ObsTower', 7, TX0, TX1, TZ0, TZ1, F, OR, 'obs', skip='NE', holes={'S': [(-58, -50, F, F + 10)], 'W': [(466, 474, OBS_Y, OBS_Y + 10)]}, label='Observatory Stair')
box('ObsTower_NHi', 'ObsTower', 'wall', ((TX0 - T + TX1 + T) / 2, (SR + OR + 1) / 2, TZ1 + T / 2 - .05), (TX1 - TX0 + 2 * T, OR + 1 - SR, T - .1), 'obs_wall')   # (.1 off the server's N wall plane)
box('ObsTower_EHi', 'ObsTower', 'wall', (TX0 - T / 2 - .02, (SR + OR + 1) / 2, (TZ0 + TZ1 + T) / 2), (T - .04, OR + 1 - SR, TZ1 - TZ0 + T), 'obs_wall')
for k, (x0, x1, ya, yb, ax) in enumerate(((-60, -52, F, F + 11.5, 'z+'), (-52, -44, F + 11.5, F + 23, 'z-'), (-60, -52, F + 23, F + 34.5, 'z+'), (-52, -44, F + 34.5, OBS_Y, 'z-'))):
    stair('ObsTower_F%d' % k, 'ObsTower', x0, x1, 474, 492, ya, yb, ax, 'obs_floor')
for k, (za, zb, y) in enumerate(((492, 496, F + 11.5), (466, 474, F + 23), (492, 496, F + 34.5), (466, 474, OBS_Y))):
    box('ObsTower_Land%d' % k, 'ObsTower', 'floor', (-52 + (k == 3), y - .5, (za + zb) / 2), (16 + 2 * (k == 3), 1, zb - za), 'obs_floor')
hook('ObsStair', 'ObsStair', (-54, F, 465), 180, Opens=7, Width=8, Height=10)
box('Obs_Dais', 'Obs', 'floor', (0, OBS_Y + .225, 417), (16, .45, 7), 'obs_floor')   # the supervisor's dais (map3 pass 2 #7; Build/LabFinish edges it)
room('ObsP1', 7, -42, -18, 465, 475, OBS_Y, OBS_Y + 12, 'obs', skip='E', holes={'S': [(-30, -18, OBS_Y, OBS_Y + 12)]}, floor_slab=False, label='Observatory Walk')
room('ObsP2', 7, -30, -18, 434, 465, OBS_Y, OBS_Y + 12, 'obs', skip='NS', floor_slab=False)
room('Obs', 7, OX0, OX1, OZ0, OZ1, OBS_Y, OR, 'obs', skip='S', holes={'N': [(-30, -18, OBS_Y, OBS_Y + 10), (-7, 7, OBS_Y, OBS_Y + 10)]}, label="Director's Observatory")
box('Obs_NSill', 'Obs', 'floor', (-12, OBS_Y - .5, OZ1 + 1), (38, 1, 2), 'obs_floor')
box('Obs_Glass', 'Obs', 'glass', (0, OBS_Y + 7, OZ0 - 1.0), (2 * OX1 + 2 * T, 12.6, .3), 'glass')
box('Obs_Sill', 'Obs', 'wall', (0, OBS_Y + .4, OZ0 - 1.0), (2 * OX1 + 2 * T, .8, 1.4), 'obs_wall')
box('Obs_Head', 'Obs', 'wall', (0, OR, OZ0 - 1.0), (2 * OX1 + 2 * T, 1.4, 1.4), 'obs_wall')
hook('PA', 'PA_Obs', (0, OR - 1, 420), 0, Zone=7)
hook('PerkSpot', 'PerkObs', (-28.0, OBS_Y, 410), 270)
light(7, 'Main', (0, OR - 1, 420), (255, 214, 170), 1.2, 14, 'Spot', face='Bottom', angle=90)

# =====================================================================================================  zone 9 Freight Lift
room('Lift', 9, -13.05, 13.05, 434, 460, OBS_Y, OBS_Y + 60, 'obs', skip='S', floor_slab=False, label='Freight Lift')
hook('LiftPlatform', 'LiftPlatform', (0, OBS_Y, 447), 180, Width=22, Depth=22)
hook('LiftDoor', 'LiftDoor', (0, OBS_Y, 433), 180, Width=14, Height=10)
hook('LiftTop', 'LiftTop', (0, OBS_Y + 60, 447), 180)
hook('LiftKeySlot', 'LiftKeySlot', (9.5, OBS_Y + 4, 431.6), 0)

# =====================================================================================================  boards, PAs, spawns
for z, pos, yaw in ((1, (-23.8, F + 9, 135), 270), (2, (-60, F + 9, 196.9), 0), (3, (-40, WF + 14, 269.9), 0), (4, (100, F + 10, 389.9), 0),
                    (5, (40, F + 24, 495.9), 0), (6, polar(69.9, 180, RING18 + 6), 180), (7, (18, OBS_Y + 7, 431.9), 0), (8, (-179.9, F + 9, 312), 270), (10, (-150, F + 9, 190.1), 180)):
    hook('Board', 'Board_Z%d' % z, pos, yaw, Zone=z)
for z, pos in ((1, (0, -20, 160)), (2, (-60, DR - 1, 159)), (3, (0, WR - 2, 236)), (4, (124, CR - 1, 300)), (5, (25, SR - 1, 466)), (8, (-131, HR - 1, 330)), (10, (-153, PWR - 1, 270))):
    hook('PA', 'PA_Z%d' % z, pos, 0, Zone=z)
hook('CoolantSpot', 'CoolantA', (18, F, 135), 0, Spot='A')

# ground spawns: vents, floor grates, tank bases, drains, out of the main sight lines (map rules)
for i, (z, pos, burst) in enumerate((
        (1, (-20, F, 131), False), (1, (20, F, 196), False),
        (2, (-100, F, 158), False), (2, (-88, F, 190), False), (2, (-120, F, 212), False), (2, (-50, F, 156), False),
        (3, (-95, WF, 208), False), (3, (85, WF, 265), False), (3, (-82, WF, 236), True), (3, (64, WF, 218), True), (3, (-28, WF, 254), True), (3, (46, WF, 254), True),
        (4, (160, F, 294), False), (4, (160, F, 386), False), (4, (88, F, 386), False),
        (5, (-56, F, 440), False), (5, (126, F, 492), False), (5, (-10, F, 480), False), (5, (60, F, 442), False),
        (8, (-120, F, 226), False), (8, (-88, F, 452), False), (8, (-172, F, 312), False), (8, (-100, F, 386), False),
        (10, (-176, F, 196), False), (10, (-140, F, 294), False),
        (6, polar(62, 200, RING0), False), (6, polar(62, 300, RING0), False), (6, polar(40, 120, PIT), False), (6, polar(40, 250, PIT), False),
        (6, spoke_pt(R_OUT + 20, 4, F), False),
        (7, (-24, OBS_Y, 428), False), (7, (24, OBS_Y, 428), False))):
    spawn('Spawn_Z%d_%d' % (z, i), z, pos, burst)
# the Vault Cell pit is lift-only: its zombies crawl out of the vent in the pit's S wall (LabRework.pitVent), and only
# while someone is down there (attr PlayerBelow: Services/Zombies), so the pit is never a safe camp nor a dead end
spawn('Spawn_Z8_Pit', 8, (-112.0, PITF, 402.5), False, PlayerBelow=PITF + 8)

# =====================================================================================================  coplanar faces
# map3 round 3 (CLASS: "no two visible faces share a plane"): two shell boxes whose same-facing faces lie on one plane and
# overlap (a floor slab over another room's floor, a roof slab over its wall's top, a landing on a wall face) flickered.
# The smaller box's face steps .04 back into it (its size shrinks .04 on that side), map-wide, before the export.
def abuts(b, ax, sg, bx):
    f = b['c'][ax] + sg * b['s'][ax] / 2; o = [k for k in range(3) if k != ax]
    for q in bx:
        if q is b or abs(q['c'][ax] - sg * q['s'][ax] / 2 - f) > .01: continue
        ov = 1.0
        for k in o: ov *= max(0.0, min(b['c'][k] + b['s'][k] / 2, q['c'][k] + q['s'][k] / 2) - max(b['c'][k] - b['s'][k] / 2, q['c'][k] - q['s'][k] / 2))
        if ov > .01: return True
    return False


kept = []
def _coplanar_pass():
    bx = [b for b in BOXES if not b['yaw'] and b.get('shape') != 'cyl' and b['k'] not in ('glass', 'stair', 'ramp') and min(b['s']) > .2
          and not (b['room'] == 'Ante' and b['k'] in ('wall', 'ceil'))]
    n, done, moves = 0, set(), []
    for i, A_ in enumerate(bx):
        for B_ in bx[i + 1:]:
            lo_a = [A_['c'][k] - A_['s'][k] / 2 for k in range(3)]; hi_a = [A_['c'][k] + A_['s'][k] / 2 for k in range(3)]
            lo_b = [B_['c'][k] - B_['s'][k] / 2 for k in range(3)]; hi_b = [B_['c'][k] + B_['s'][k] / 2 for k in range(3)]
            for ax in range(3):
                o = [k for k in range(3) if k != ax]
                ov = 1.0
                for k in o: ov *= max(0.0, min(hi_a[k], hi_b[k]) - max(lo_a[k], lo_b[k]))
                if ov < .25: continue
                for sg, fa, fb in ((1, hi_a[ax], hi_b[ax]), (-1, lo_a[ax], lo_b[ax])):
                    if abs(fa - fb) > .01: continue
                    sm = A_ if A_['s'][o[0]] * A_['s'][o[1]] < B_['s'][o[0]] * B_['s'][o[1]] else B_
                    # (never open a slit: a face that a neighbour abuts on its plane stays; then the other box steps back)
                    if abuts(sm, ax, sg, bx): sm = B_ if sm is A_ else A_
                    if abuts(sm, ax, sg, bx): kept.append((A_['n'], B_['n'])); trims.append((A_, B_, o)); continue
                    key = (id(sm), ax, sg)
                    if key in done: continue                                   # (each face steps back once)
                    done.add(key); moves.append((sm, ax, sg)); n += 1
    for sm, ax, sg in moves:                                                   # (applied after the scan: every pair sees the plan's planes)
        sm['s'][ax] = round(sm['s'][ax] - .04, 3); sm['c'][ax] = round(sm['c'][ax] - sg * .02, 3)
    # both faces abutted (two roofs over a hall junction: 72 sq, map3 pass 1 Z1): cut the overlap off one box instead, where
    # the other covers it across the whole cut (no hole opens)
    # (a box that covered a cut is never cut itself afterwards: cut against a cover that was then cut, a hole opened -
    # the ObsP1 roof let the sky in, pass 1 lab_sky)
    cover = set()
    for A_, B_, o in trims:
        for sm, bg in sorted(((A_, B_), (B_, A_)), key=lambda p: p[0]['s'][o[0]] * p[0]['s'][o[1]]):
            if id(sm) in cover: continue
            if trim(sm, bg, o): TRIMMED.append(sm['n']); cover.add(id(bg)); break
        else:
            # (no clean cut: two roofs / floors over a junction - the smaller one moves .05 off the shared plane, away from
            # the room: a ceiling up, a floor down; it still overlaps the other in plan, no slit opens)
            ax = [k for k in range(3) if k not in o][0]
            if ax == 1 and A_['k'] == B_['k'] and A_['k'] in ('ceil', 'floor') and id(A_) not in cover and id(B_) not in cover:
                sm = min((A_, B_), key=lambda b: b['s'][0] * b['s'][2])
                sm['c'][1] = round(sm['c'][1] + (.05 if sm['k'] == 'ceil' else -.05), 3); SHIFTED.append(sm['n']); cover.add(id(sm))
    return n


def trim(sm, bg, o):
    for k, k2 in ((o[0], o[1]), (o[1], o[0])):
        ls, hs = sm['c'][k] - sm['s'][k] / 2, sm['c'][k] + sm['s'][k] / 2
        lb, hb = bg['c'][k] - bg['s'][k] / 2, bg['c'][k] + bg['s'][k] / 2
        # (the strip cut off must lie inside bg on BOTH other axes, the faces' normal too: a wall end only 2 thick had a
        # whole 28-wide roof strip cut over it - the sky came in, pass 1 lab_sky)
        if not all(bg['c'][q] - bg['s'][q] / 2 <= sm['c'][q] - sm['s'][q] / 2 + .01 and bg['c'][q] + bg['s'][q] / 2 >= sm['c'][q] + sm['s'][q] / 2 - .01
                   for q in range(3) if q != k): continue
        ol, oh = max(ls, lb), min(hs, hb)
        if ol <= ls + .01 and oh < hs - .5: lo, hi = oh, hs
        elif oh >= hs - .01 and ol > ls + .5: lo, hi = ls, ol
        else: continue
        sm['c'][k] = round((lo + hi) / 2, 3); sm['s'][k] = round(hi - lo, 3); return True
    return False


trims, TRIMMED, SHIFTED = [], [], []


def ceiling_seams():
    """a side a room skips (its neighbour's wall stands there) runs to THIS room's ceiling too: where the neighbour's wall
    stops lower (its own lower roof), a seam wall fills from the neighbour's wall top to this roof (map3 fix 3, user: "by
    staff quarters there's a gap in the roof" - HallA's ceiling is 4 over the hub's, the hub's N wall stopped at the hub's,
    and the strip over the Staff door looked into the dark over the hub's roof). Gate: tools/review/lab_ceiling."""
    added = []
    for name, R in list(ROOMS.items()):
        if R.get('r') is None: continue
        x0, x1, z0, z1 = R['r']; top = R['top']
        for sd in R.get('skip', ''):
            if sd in 'NS':
                line = (z0 - T / 2) if sd == 'S' else (z1 + T / 2); a, b = x0, x1
                segs = [bx for bx in BOXES if bx['k'] == 'wall' and not bx.get('yaw') and abs(bx['c'][2] - line) < .6 and bx['s'][2] <= T + .1
                        and bx['c'][0] - bx['s'][0] / 2 < b - .1 and bx['c'][0] + bx['s'][0] / 2 > a + .1]
            else:
                line = (x0 - T / 2) if sd == 'E' else (x1 + T / 2); a, b = z0, z1
                segs = [bx for bx in BOXES if bx['k'] == 'wall' and not bx.get('yaw') and abs(bx['c'][0] - line) < .6 and bx['s'][0] <= T + .1
                        and bx['c'][2] - bx['s'][2] / 2 < b - .1 and bx['c'][2] + bx['s'][2] / 2 > a + .1]
            if not segs: continue
            wtop = max(bx['c'][1] + bx['s'][1] / 2 for bx in segs)
            if top - wtop < .3: continue
            pal = R.get('pal') or 'hall'
            c = ((a + b) / 2, (wtop + top) / 2, line) if sd in 'NS' else (line, (wtop + top) / 2, (a + b) / 2)
            s_ = (b - a, top - wtop, T) if sd in 'NS' else (T, top - wtop, b - a)
            box('%s_Seam%s' % (name, sd), name, 'wall', c, s_, pal + '_wall'); added.append('%s_Seam%s %.1f' % (name, sd, top - wtop))
    return added


print('ceiling seams', ceiling_seams())
print('coplanar shell faces stepped back', _coplanar_pass(), 'shifted', SHIFTED, 'both abutted', len(kept), 'trimmed', len(TRIMMED), [k for k in TRIMMED if 'Roof' in k][:6])
for b_ in BOXES:                                                              # (kit H's obs slab ends on x -24: this roof's end on that plane flickered, pass 1 Z3)
    if b_['n'] == 'DeconC1_Roof' and b_['c'][0] + b_['s'][0] / 2 > -24.06: d_ = b_['c'][0] + b_['s'][0] / 2 + 24.06; b_['s'][0] -= d_; b_['c'][0] -= d_ / 2


_dup = [n_ for n_ in {b['n'] for b in BOXES} if sum(1 for b in BOXES if b['n'] == n_) > 1]
assert not _dup, 'two shell boxes share a name (the build makes both: a coplanar copy, pass 1): %s' % _dup


# =====================================================================================================  export
def lua(v):
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return ('%.3f' % v).rstrip('0').rstrip('.') if isinstance(v, float) else str(v)
    if isinstance(v, str): return '"%s"' % v
    if isinstance(v, (list, tuple)): return '{' + ','.join(lua(x) for x in v) + '}'          # (compact: a Studio Source caps at 200k)
    if isinstance(v, dict): return '{' + ','.join('%s=%s' % (k, lua(x)) for k, x in v.items() if x is not None) + '}'
    return 'nil'


for rn, sd, want, weapon in WB_SPEC:
    R = ROOMS[rn]; x0, x1, z0, z1 = R['r']
    a, b = bay_at(*((x0, x1) if sd in 'NS' else (z0, z1)), want); u = (a + b) / 2
    assert not any(h[0] < b and h[1] > a and h[2] < R['f'] + 10 for h in R['holes'].get(sd, [])), 'wall-buy bay has a hole: %s %s' % (rn, sd)
    line = {'N': z1, 'S': z0, 'W': x1, 'E': x0}[sd]; into = {'N': (0, -1), 'S': (0, 1), 'W': (-1, 0), 'E': (1, 0)}[sd]
    p = (u, R['f'] + 5.4, line + into[1] * WB_OUT) if sd in 'NS' else (line + into[0] * WB_OUT, R['f'] + 5.4, u)
    # never under a systems Board (the containment screen sat on the SMG board's top edge: review)
    assert not any(h['kind'] == 'Board' and abs(h['pos'][0] - p[0]) < 6 and abs(h['pos'][2] - p[2]) < 6 for h in HOOKS), 'wall-buy under a Board: %s' % weapon
    WALLBUYS.append(dict(weapon=weapon, pos=[round(v, 3) for v in p], n=[into[0], 0, into[1]], where='%s %s wall, bay %.1f..%.1f' % (rn, sd, a, b)))


def window_clear(margin=.5, kit=1.0):
    """every barricade's frame span (its bay a..b along the wall) + margin, from the wall face to kit + .4 into the room, at
    window height, clear of every wall box standing ACROSS it (a corner wall, a partition) - the kit's panels on that wall
    stand `kit` off it, so the span keeps margin + kit off its face (map3 fix 3; Studio gate tools/review/lab_windows)"""
    bad = []
    for w in WINDOWS:
        sd, (a, b) = w['side'], w['bay']; x, f, z = w['pos']
        into = {'N': (0, -1), 'S': (0, 1), 'W': (-1, 0), 'E': (1, 0)}[sd]
        for bx in BOXES:
            if bx['k'] != 'wall' or bx['n'].startswith(w['name']) or bx.get('yaw'): continue
            cx, cy, cz = bx['c']; sx, sy, sz = bx['s']
            if cy - sy / 2 > f + WIN_TOP - .3 or cy + sy / 2 < f + WIN_SILL + .3: continue
            if sd in 'NS':
                if sx >= sz: continue                                          # (along the window's own wall)
                lo, hi = cx - sx / 2 - kit, cx + sx / 2 + kit
                d0, d1 = (cz - sz / 2 - z) * into[1], (cz + sz / 2 - z) * into[1]
            else:
                if sz >= sx: continue
                lo, hi = cz - sz / 2 - kit, cz + sz / 2 + kit
                d0, d1 = (cx - sx / 2 - x) * into[0], (cx + sx / 2 - x) * into[0]
            if max(d0, d1) < .1 or min(d0, d1) > kit + .4: continue
            if lo < b + margin and hi > a - margin: bad.append((w, lo - margin, hi + margin, bx['n']))
    return bad


def window_fit():
    """a frame that meets a cross wall shrinks round its opening (symmetric: the hatch is drawn centred on it) to clear it;
    one that can't keep its plates (bay < 9.5) is a layout error: move it (WIN_SPEC)"""
    moved = []
    for w, lo, hi, n in window_clear():
        a, b = w['bay']; u = w['pos'][0] if w['side'] in 'NS' else w['pos'][2]
        half = min(u - a, b - u)
        if hi <= u: half = min(half, u - hi)
        elif lo >= u: half = min(half, lo - u)
        else: half = 0
        if 2 * half < 9.5: raise SystemExit('window %s: its frame meets %s and cannot shrink round its opening: move it in WIN_SPEC' % (w['name'], n))
        w['bay'] = [round(u - half, 3), round(u + half, 3)]; moved.append('%s %.1f' % (w['name'], 2 * half))
    return moved


if __name__ == '__main__':
    print('window frames shrunk clear of a cross wall', window_fit(), 'still clipping', len(window_clear()))
    HERE = os.path.dirname(os.path.abspath(__file__))
    # the preship gate's play volume (maps/Lab/preship.json zfight_zones): every zone box, a yawed one as its bounding box
    anc = []
    for z in ZONES:
        sx, sy, sz = z['s']; t = math.radians(z.get('yaw', 0)); ax, az = abs(math.cos(t)), abs(math.sin(t))
        anc.append(dict(kind='zone', name=z['name'], zone=z['zone'], pos=z['c'], size=[sx * ax + sz * az, sy, sx * az + sz * ax]))
    # + the viewport tunnels (between a room and the core: the box between each VPortSide pair) and the cafe's broken-out well
    sides = {b_['n']: b_ for b_ in BOXES if 'VPortSide' in b_['n']}
    for nm, b_ in sides.items():
        if not nm.endswith('Side1'): continue
        o = sides.get(nm[:-1] + '-1')
        if not o: continue
        lo = [min(q['c'][k] - q['s'][k] / 2 for q in (b_, o)) for k in range(3)]; hi = [max(q['c'][k] + q['s'][k] / 2 for q in (b_, o)) for k in range(3)]
        anc.append(dict(kind='zone', name=nm[:-5] + 'Tunnel', zone=0, pos=[(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2], size=[hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]]))
    anc.append(dict(kind='zone', name='Cafe_Well', zone=4, pos=[124, CR, 340], size=[40, 13, 40]))
    json.dump(dict(anchors=anc, spawn=[0, F, 140], _note='GENERATED by lab_layout.py: zone boxes for the preship zfight gate'),
              open(os.path.join(HERE, 'anchors.json'), 'w'), indent=1)
    wb = ['-- GENERATED by maps/Lab/lab_layout.py (WB_SPEC): wall-buy spots on MAP 3 (The Lab): the board plane on the centre of a wall',
          '-- bay\'s lower band (kit WallLo field) + its normal (into the room). Prices in Config/Weapons. Services/WallBuys picks this',
          '-- list when workspace.Map.Level1 has attr Map = "Lab". Do not hand-edit: change lab_layout.py and run it.', 'return {']
    wb += ['\t{ Weapon = "%s", Pos = Vector3.new(%s), Normal = Vector3.new(%s) }, -- %s' % (w['weapon'], ', '.join('%g' % v for v in w['pos']),
                                                                                           ', '.join('%g' % v for v in w['n']), w['where']) for w in WALLBUYS]
    open(os.path.join(HERE, '..', '..', 'src', 'shared', 'Config', 'WallBuysLab.luau'), 'w', encoding='utf-8', newline='\n').write('\n'.join(wb + ['}']) + '\n')
    out = ['-- GENERATED by maps/Lab/lab_layout.py (Map 3 "The Lab" layout: shell boxes, hooks, spawns, zones, buy doors, lights).',
           '-- Do not hand-edit: change lab_layout.py and run it. Consumed by Build/BuildLab.', 'local L = {}']
    for key, arr in (('Boxes', BOXES), ('Hooks', HOOKS), ('Spawns', SPAWNS), ('Zones', ZONES), ('Doors', DOORS), ('Lights', LIGHTS), ('Windows', WINDOWS)):
        out.append('L.%s = {' % key)
        out += ['\t%s,' % lua(e) for e in arr]
        out.append('}')
    out.append('return L')
    open(os.path.join(HERE, '..', '..', 'src', 'server', 'Build', 'LabLayout.luau'), 'w', encoding='utf-8', newline='\n').write('\n'.join(out) + '\n')
    json.dump(dict(rooms=ROOMS, stairs=STAIRS, hooks=HOOKS, spawns=SPAWNS, doors=DOORS), open(os.path.join(HERE, 'data', 'lab_layout.json'), 'w'), indent=0, default=str)

    # assets/design/Map3/HOOKS.md: the contract S2 (objectives) and S3 (the core giant) read
    md = ['# Map 3 "The Lab": hooks contract, as built (GENERATED by maps/Lab/lab_layout.py; do not hand-edit)', '',
          'Everything lives under `workspace.Map.Level1` (attr `Map = "Lab"`, Version 2), built by `Build/BuildLab.build()` in the',
          'Lab place (local file `C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab.rbxl`). World frame = LabZ1 / Blackwell: antechamber',
          'floor y -46, +X = WEST (left walking in), the spine = x 0 running +Z (north). Yaw: `CFrame.Angles(0, rad(yaw), 0)`, so',
          'LookVector = (-sin yaw, 0, -cos yaw): yaw 0 faces -Z (south), 180 faces +Z (north), 90 faces -X (east), 270 faces +X (west).',
          '',
          '## Layout numbers', '',
          '| What | Value |', '|---|---|',
          '| Antechamber (zone 1) floor | y %g, x -24..24, z 121..202 (LabZ1 kit H) |' % F,
          '| Decon Halls (2) | floor %g, roof %g; c1 z 185..197, U1, c2, the stair down to the wing (x -46..-34), hub x -126..-106 |' % (F, DR),
          '| Specimen Wing (3) | floor %g, roof %g, x -100..90, z %g..%g |' % (WF, WR, WZ0, WZ1),
          '| Cafeteria (4) | floor %g, roof %g (well to %g), x %g..%g, z %g..%g; kitchen x 136..164, z 362..390 |' % (F, CR, CR + 13, CX0, CX1, CZ0, CZ1),
          '| Server Room (5) | floor %g, roof %g (slab to 0), x %g..%g, z %g..%g; catwalk y %g along z 486..496 |' % (F, SR, SX0, SX1, SZ0, SZ1, CW),
          '| Reactor Core (6) | centre x %g z %g; wall r %g..%g; pit y %g; ring 0 y %g (r 56..70), +18 y %g, +36 y %g (r 60..70); roof y %g; column r %g |' % (CORE[0], CORE[1], R_IN, R_OUT, PIT, RING0, RING18, RING36, CROOF, COL_R),
          '| Rod Bay (6) | spoke at %g deg (from +Z toward +X), 24 clear, from the core wall to the server room S wall |' % ROD_TH,
          '| Observatory (7) | floor y %g, roof %g, x %g..%g, z %g..%g (glass front at z %g over the core); stair tower x -60..-44, z 466..496 |' % (OBS_Y, OR, OX0, OX1, OZ0, OZ1, OZ0 - 1),
          '| Staff block (8) | floor %g, roof %g; Staff Hall x -124..-110 z 219..300, Quarters x %g..%g z %g..%g, Vault Cell Lift x %g..%g z %g..%g (pit %g), link x -80..-62 z 446..460 |' % (F, HR, QX0, QX1, QZ0, QZ1, VX0, VX1, VZ0, VZ1, PITF),
          '| Power Station (10) | floor %g, roof %g; x %g..%g z %g..%g; bought from the Staff Hall only (Door_PowerHall); Decon Control sees it through a window |' % (F, PWR, PWX0, PWX1, PWZ0, PWZ1),
          '| Freight Lift (9) | shaft x -13..13, z 434..460, from y %g up |' % OBS_Y,
          '',
          '## Level1.LabHooks (invisible anchored parts, CanCollide/CanQuery off; attr `Kind` + the attrs below)', '',
          'Doors/viewports/boards/PAs/bridges/clamps/anchors/crane: the part CENTRE is the point; the rest stand on it (centre = point + half height).', '',
          '| Name | Kind | Position (x, y, z) | Yaw | Attrs |', '|---|---|---|---|---|']
    for h in HOOKS:
        if h['kind'] == 'marker': continue
        md.append('| %s | %s | (%s) | %g | %s |' % (h['name'], h['kind'], ', '.join('%g' % v for v in h['pos']), h['yaw'], ', '.join('%s=%s' % kv for kv in h['attrs'].items())))
    md += ['', 'CoolantRig has child Attachments `Socket1..3` (local x -2.6, 0, +2.6, y +0.5). PlayerSpawn: (0, -46, 140) facing +Z.', '',
           '## Buy doors (Blackwell contract: `Structure.<Name>` Model with a `Shutter` leaf (Open = "Roll") or swing leaves + `Seal`, attrs Kind/Cost;',
           '`Buyables.Buy_<Name>` with the ProximityPrompt (Kind, Cost, Label), attrs Target, Opens)', '',
           '| Name | Opens | Cost | Floor point | Yaw (faces the zone it opens) | Size |', '|---|---|---|---|---|---|']
    for d in DOORS:
        md.append('| %s | %d | %d | (%s) | %g | %g x %g |' % (d['name'], d['opens'], d['cost'], ', '.join('%g' % v for v in d['pos']), d['yaw'], d['w'], d['h']))
    md += ['', 'Door_Staff is a swing pair (`style = "swing"`: two `Leaf` models, Open = "Swing", SwingDir +-1; hinge = the pivot).', '',
           'Story doors are NOT bought: RodBayDoor (6), ObsStair (7), LiftDoor (9) are hooks; the map builds their',
           'door models closed + a collider (`Structure.Story_<Hook>`, attr `Opens`); the objective system opens them with',
           '`Unlocks.openZone(n)` and hides/animates `Story_<Hook>` (its `Leaf` model slides; `Seal` = the collider).', '',
           '## Zones (`Structure.Zone_<Room>` Models: attrs Zone, Open (zone 1 open), Label; child `Bounds` ghost box)', '',
           '| Model | Zone | Label |', '|---|---|---|']
    for z in sorted(ZONES, key=lambda z: z['name']):
        md.append('| Zone_%s | %d | %s |' % (z['name'], z['zone'], z['label']))
    md += ['', '## Spawns (`Level1.Spawns`: attrs Zone, Ground = true, Burst on the tank bases)', '',
           '| Name | Zone | Position | Burst |', '|---|---|---|---|']
    for s_ in SPAWNS:
        md.append('| %s | %d | (%s) | %s |' % (s_['name'], s_['attrs']['Zone'], ', '.join('%g' % v for v in s_['pos']), 'yes' if s_['attrs'].get('Burst') else ''))
    md += ['', '## Barricade windows (`Level1.Windows`: Maps 1/2 contract, Services/Windows) + their spawns', '',
           'Boarded service hatches (6 x 6, sill 3) into a closed void behind the wall; each has 2 spawns (attrs Window, Zone) 9 studs',
           'out in the void. Floor point = the opening\'s centre on the wall\'s inner face; yaw: LookVector = outward (into the void).', '',
           '| Window | Zone | Floor point | Yaw |', '|---|---|---|---|']
    md += ['| %s | %d | (%s) | %g |' % (w['name'], w['zone'], ', '.join('%g' % v for v in w['pos']), w['yaw']) for w in WINDOWS]
    md += ['', '## Wall-buys (`Config/WallBuysLab`, generated; Services/WallBuys)', '', '| Weapon | Board point | Where |', '|---|---|---|']
    md += ['| %s | (%s) | %s |' % (w['weapon'], ', '.join('%g' % v for v in w['pos']), w['where']) for w in WALLBUYS]
    md += ['', '## Lights (power states)', '',
           '`Level1.Lights.Z<n>` holds every fixture of zone n: a ghost Part with the light, attrs `Group` = `Backup` | `Main` |',
           '`Accent` and `Zone`. Build state = no power: `Backup` lit, `Main` lit but meant to be switched OFF by the objective',
           'system at match start and ON at backup / full power as it decides; `Accent` = emissive set pieces (tanks, screens).',
           'Until then the existing client `World/Power` drives them by workspace attr `Power`: Main parts are tagged `PowerLight`,',
           'Backup `EmergencyLight`, the ceiling troffer lenses `PowerNeon`. Fixtures with attr `Flicker = true` stutter (World/LabFX).', '',
           '## Dressing (`Structure.LabDress.Z<n>`, Build/BuildLab.dress() from maps/Lab/lab_dress.py)', '',
           'Kit models carry attr `Zone`; the ones that stand on a hook carry attr `Hook` = the hook name: `Tank` / `TankBroken`',
           '(Tank_*, TankBig; intact tanks also get `TankGlass_<hook>` parts), `Console` (Terminal hooks T1..T3), `LiftPlatform`',
           '(the platform mesh: move it with the LiftPlatform hook), `Clamp` (Clamp1..6). Props players bump into have one',
           'invisible `Collider` box child. The containment column = `ColRib_*` + `ColPane_*` parts (collide) + `ColBand` meshes.', '',
           '## FX anchors (`Level1.FX`, client World/LabFX)', '',
           'Ghost parts `FX_<Kind>_<n>`: attr `FX` (Steam, Coolant, Sparks, Beacon, Shower, Gas, Drip, TankLife, Screen, ColdAisle,',
           'PoolGlow, Arcs, Dust, Cryo, Fog), `Zone`, optional `Floor`, `To` (Arcs), `Rate`, `Off` (true = stopped: e.g. a coolant',
           'leak once its cell is in). Size = the volume; LookVector = the jet / pour direction (Steam leaks from the back face).', '']
    open(os.path.join(HERE, '..', '..', 'assets', 'design', 'Map3', 'HOOKS.md'), 'w', encoding='utf-8', newline='\n').write('\n'.join(md) + '\n')
    print('boxes', len(BOXES), 'hooks', len(HOOKS), 'spawns', len(SPAWNS), 'zones', len(ZONES), 'doors', len(DOORS), 'windows', len(WINDOWS), 'wallbuys', len(WALLBUYS))
