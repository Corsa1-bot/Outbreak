# Last Stop (Map 1): the derelict emergency radio relay tower in the drive-in lot beside the bunker. Design model only
# (not placed, not exported yet): players repair it with 4 boss-dropped parts at the base cabinet's REPAIR PANEL to call
# the evac helicopter. Think-sheet: BRIEF.md. Markers (sockets, beacon, light points, cable run): radio_tower().marks.
#
# Built with the installed roblox-map-builder skill (helpers imported by path through maps/LastStop/ls_kit.py, never
# copied). Roblox space: X east, Y up, Z south, 1 stud ~ 1 ft (player 5.1), origin = pad centre on the ground, FRONT
# (repair panel) = -Z. Seen from the front, +X is screen LEFT: Socket1 sits screen-left (+X), Socket4 screen-right.
# Place it in the lot near (156, 0, 106) yawed so local -Z points to the lot (-X/-Z); everything stays in 26 x 26.
#
# ONE model, two states: radio_tower() = the kit (every lamp lens, the beacon, the socket lamps and the panel lamp are
# their own glow meshes = Neon-ready parts the game switches; OFF = the game sets them dark Glass). radio_tower(lit=False)
# folds the same lenses into the solid mesh as dead dark glass, for OFF-state previews only.
import os, sys, math, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..', '..', '..', 'maps', 'LastStop')))
from ls_kit import *                      # G, Prop, S, at, B, CY, T, Sub, lathe, quad, ring_tube, V, PAL ...
import bmesh
from mathutils import Vector
from pro_lib import box, cyl, tube, hull, clip_rect

# glow keys (Neon-ready parts). Beacon = aviation red, mast lamps + panel = the map's amber accent.
GLOW_KEYS = {'Beacon': ('#ff2a20', 3.0)}
for _i in range(1, 9): GLOW_KEYS['Lens%d' % _i] = ('#ffb347', 2.6)
for _i in range(1, 5): GLOW_KEYS['SocketLamp%d' % _i] = ('#ffc35a', 2.4)
GLOW_KEYS['PanelLamp'] = ('#ffd9a0', 2.4)
for _k, (_h, _e) in GLOW_KEYS.items(): G.GLOW[_k] = _h; G.GLOW_E[_k] = _e

# ------------------------------------------------------------------ dimensions
PAD = 12.0                 # concrete pad, x/z +-6, top y .5
PAD_T = .5
Y0, YT = 1.1, 50.0         # mast legs: top of the pier footings .. top frame / deck
A0, A1 = 2.8, .9           # half leg spacing at the foot / at the top (square 4-leg lattice, tapered)
ZC = 1.5                   # mast centre z (the cabinet stands in front of it)
NSEC = 7                   # lattice sections
SEC = [Y0 + i * (YT - Y0) / NSEC for i in range(NSEC + 1)]
CORNERS = [(1, 1), (1, -1), (-1, -1), (-1, 1)]          # (sx, sz), walking round the mast
CAB = dict(x=2.6, zb=-2.0, zf=-4.2, y0=.9, y1=6.7)      # cabinet half width, back / front face z, body bottom / top
OPEN = dict(x=2.15, y0=2.5, y1=5.2)                     # repair bay opening in the cabinet front
ZREC = -3.4                                             # recess back (panel plate sits on it)
SOCK_Y = 3.85
SOCK_X = [1.5, .5, -.5, -1.5]                           # Socket1..4, screen left -> right
ANCH = [(8.5, -7.0), (-8.5, -7.0), (8.5, 9.5), (-8.5, 9.5)]   # guy anchors (all within r 12.8 -> any yaw fits 26 x 26)
GUY_Y = (24.0, 42.0)


def hw(y): return A0 + (A1 - A0) * (y - Y0) / (YT - Y0)
def corner(sx, sz, y): return V(sx * hw(y), y, ZC + sz * hw(y))


# ------------------------------------------------------------------ shades
GALV = lambda b=.62: S('steel', base=b, up=.12, jit=.04)
RUST = lambda b=.4: S('laminate', base=b, up=.06, jit=.04)
CONC = lambda b=.55, seed=0: S('concrete', base=b, up=.1, jit=.05, seed=seed)
CABS = lambda b=.62: S('wall', base=b, up=.1, jit=.03)
YEL = lambda b=.66: S('yellow', base=b, up=.08, jit=.02)
BLK = lambda b=.2: S('rubber', base=b, up=.05, jit=0)
CRM = lambda b=.82: S('cream', base=b, up=.05, jit=0)
DEAD = {'Beacon': S('red', base=.12, up=.15, jit=0), 'amber': S('laminate', base=.2, up=.2, jit=0)}


def glow(P, bm, key, lit):
    """a lens: its own Neon-ready mesh (lit) or dead dark glass folded into the solid (OFF preview)"""
    if lit: P.gadd(bm, key)
    else: P.add(bm, DEAD['Beacon'] if key == 'Beacon' else DEAD['amber'], True)


def member(P, a, b, r, sh, sides=4):
    P.add(tube([a, b], r, sides, False, False), sh)


def orient(bm, want):
    """flip faces so normals agree with want(centre) (open lathe cups: inner walls must face the axis)"""
    bm.normal_update()
    for f in bm.faces:
        if f.normal.dot(want(f.calc_center_median())) < 0: f.normal_flip()
    return bm


def fan(pts, z, flip=False):
    """flat polygon [(x, y)] at depth z, facing -z (+z with flip)"""
    bm = bmesh.new(); cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    c = bm.verts.new((cx, cy, z)); vs = [bm.verts.new((x, y, z)) for x, y in pts]
    for i in range(len(vs)):
        f = bm.faces.new((c, vs[i], vs[(i + 1) % len(vs)])); f.normal_update()
        if (f.normal.z > 0) != flip: f.normal_flip()
    return bm


def hazard(P, x0, x1, y0, y1, z, w=.24):
    """45-degree yellow/black hazard band on a -z facing surface, clipped to its rect (painted quads, 2 colours)"""
    H = y1 - y0; s = x0 - H; k = 0
    while s < x1:
        poly = [(s, y0), (s + w, y0), (s + w + H, y1), (s + H, y1)]
        c = clip_rect(poly, x0, x1, y0, y1)
        if len(c) >= 3: P.add(fan(c, z), YEL(.7) if k % 2 == 0 else BLK(.15))
        s += w; k += 1


# ------------------------------------------------------------------ pieces
def pad(P):
    P.add(at(box((PAD, PAD_T + .2, PAD), .15), (0, (PAD_T - .2) / 2, 0)), CONC(.56, 3))
    for x in (-2.0, 2.4):                                                     # saw-cut joints
        P.add(quad(.06, PAD - .5, 'y', PAD_T + .005, x, 0), CONC(.3))
    P.add(quad(PAD - .5, .06, 'y', PAD_T + .005, 0, -2.0), CONC(.3))
    hazard(P, -5.8, 5.8, .06, .33, -PAD / 2 - .01, w=.4)                       # painted trip edge on the lot side
    rng = random.Random(7)                                                    # tonal wear patches (no streaks)
    for _ in range(5):
        cx, cz = rng.uniform(-4.5, 4.5), rng.uniform(-5, 5); r = rng.uniform(.6, 1.3)
        pts = [(cx + math.cos(a) * r * rng.uniform(.7, 1.1), cz + math.sin(a) * r * rng.uniform(.5, .9)) for a in [k * math.tau / 8 for k in range(8)]]
        bm = bmesh.new(); c = bm.verts.new((cx, PAD_T + .008, cz)); vs = [bm.verts.new((x, PAD_T + .008, z)) for x, z in pts]
        for i in range(8):
            f = bm.faces.new((c, vs[i], vs[(i + 1) % 8])); f.normal_update()
            if f.normal.y < 0: f.normal_flip()
        P.add(bm, CONC(.42))


def footings(P):
    for sx, sz in CORNERS:
        c = corner(sx, sz, Y0)
        P.add(at(box((1.6, .62, 1.6), .1), (c.x, PAD_T + .3, c.z)), CONC(.62))
        P.add(at(box((1.0, .1, 1.0), .02), (c.x, Y0 + .03, c.z)), GALV(.45))
        for bx in (-.35, .35):
            for bz in (-.35, .35): CY(P, .06, .16, (c.x + bx, Y0 + .06, c.z + bz), 'steel', 6, base=.35)


def lattice(P):
    for sx, sz in CORNERS:                                                    # legs: rust band at the foot, collars
        a, b = corner(sx, sz, Y0), corner(sx, sz, YT + .6)
        P.add(tube([a, b], [.21, .17], 6, False, True), GALV(.64))
        P.add(tube([a, corner(sx, sz, Y0 + 1.4)], .225, 6, False, False), RUST(.38))
        for y in SEC[1:-1]:
            c = corner(sx, sz, y)
            P.add(tube([c - V(0, .2, 0), c + V(0, .2, 0)], .27, 6), GALV(.5))
            if y < 16: P.add(tube([c - V(0, .24, 0), c - V(0, .2, 0)], .28, 6, False, False), RUST(.34))
    for i in range(4):                                                        # 4 faces: horizontals + X braces
        (ax, az), (bx, bz) = CORNERS[i], CORNERS[(i + 1) % 4]
        for k in range(NSEC):
            y0, y1 = SEC[k], SEC[k + 1]
            member(P, corner(ax, az, y1), corner(bx, bz, y1), .1, GALV(.58))
            member(P, corner(ax, az, y0 + .2), corner(bx, bz, y1 - .2), .075, GALV(.66))
            member(P, corner(bx, bz, y0 + .2), corner(ax, az, y1 - .2), .075, GALV(.6))
        member(P, corner(ax, az, Y0 + .4), corner(bx, bz, Y0 + .4), .1, RUST(.4))
    for k in (2, 4, 6):                                                       # plan diaphragms (diagonal ties)
        y = SEC[k]
        member(P, corner(1, 1, y), corner(-1, -1, y), .07, GALV(.5))


def deck(P):
    h = 1.85; y = YT
    for sx in (-1, 1):                                                        # channel frame
        P.add(at(box((.22, .34, 2 * h + .22), .02), (sx * h, y, ZC)), GALV(.55))
        P.add(at(box((2 * h, .34, .22), .02), (0, y, ZC + sx * h)), GALV(.55))
    n = 13
    for k in range(n):                                                        # grating slats along x, hatch at +X
        z = ZC - h + .2 + k * (2 * h - .4) / (n - 1)
        x1 = 1.0 if abs(z - ZC) < .85 else h - .1
        P.add(at(box((x1 + h - .1, .08, .12), 0), ((x1 - h + .1) / 2, y + .1, z)), GALV(.4))
    for sz in (-1, 1): P.add(at(box((.8, .1, .1), 0), (1.42, y + .1, ZC + sz * .88)), GALV(.5))   # hatch trims
    posts = [(sx * h, sz * h) for sx in (-1, 1) for sz in (-1, 1)] + [(0, -h), (0, h), (-h, 0)]
    for px, pz in posts: P.add(tube([V(px, y + .1, ZC + pz), V(px, y + 3.5, ZC + pz)], .07, 6), YEL(.55))
    ring = [V(h, 0, ZC + h), V(h, 0, ZC - h), V(-h, 0, ZC - h), V(-h, 0, ZC + h), V(h, 0, ZC + h)]
    for ry, r in ((3.45, .075), (2.0, .055)):
        P.add(tube([p + V(0, y + ry, 0) for p in ring], r, 6), YEL(.6))
    for sx in (-1, 1):                                                        # toe boards
        P.add(at(box((.06, .35, 2 * h), 0), (sx * (h + .14), y + .35, ZC)), GALV(.48))
        P.add(at(box((2 * h, .35, .06), 0), (0, y + .35, ZC + sx * (h + .14))), GALV(.48))


def ladder(P):
    """vertical caged ladder on the +X face, standing off the face by .5, following its taper"""
    lx = lambda y: hw(y) + .5
    top = YT + 3.4
    for sz in (-.7, .7):
        P.add(tube([V(lx(PAD_T), PAD_T, ZC + sz), V(lx(top), top, ZC + sz)], .075, 4), GALV(.6))
        P.add(at(box((.3, .06, .3), 0), (lx(PAD_T), PAD_T + .03, ZC + sz)), GALV(.4))
    P.add(tube([V(lx(top), top, ZC - .7), V(lx(top) + .25, top + .35, ZC - .7), V(lx(top) + .25, top + .35, ZC + .7), V(lx(top), top, ZC + .7)], .07, 4), GALV(.6))
    y = 1.5
    while y < YT - .3:
        member(P, V(lx(y), y, ZC - .7), V(lx(y), y, ZC + .7), .05, GALV(.5)); y += 1.0
    for y in SEC[1:]:                                                         # stand-offs to the horizontals
        for sz in (-.7, .7): member(P, V(hw(y), y, ZC + sz), V(lx(y), y, ZC + sz), .05, GALV(.45))
    hoops = [8.0 + k * 3.0 for k in range(14)]
    arc = lambda y, t: V(lx(y) + 1.3 * math.cos(t), y, ZC + .82 * math.sin(t))
    ts = [math.radians(-90 + k * 22.5) for k in range(9)]
    for y in hoops: P.add(tube([arc(y, t) for t in ts], .06, 4, False, False), GALV(.55))
    for t in ts[1:-1:2] + [0.0]:
        P.add(tube([arc(hoops[0], t), arc(hoops[-1] + .01, t)], .05, 4, False, False), GALV(.5))


def antennas(P, lit):
    # dish on the -X face (screen right), aimed out and a little down the highway
    d = Sub()
    d.add(lathe([(0, .0), (.5, .04), (1.0, .16), (1.3, .3), (1.36, .34), (1.34, .26), (1.0, .08), (.5, -.02), (0, -.06)], 16, closed=True), CRM(.8), True)
    for a in (0, 120, 240):
        p = V(math.cos(math.radians(a)) * 1.15, .26, math.sin(math.radians(a)) * 1.15)
        d.add(tube([p, V(0, 1.15, 0)], .035, 4), GALV(.5))
    d.add(at(cyl(.13, .35, 8), (0, 1.0, 0)), BLK(.25))
    d.add(at(box((.7, .6, .7), .05), (0, -.32, 0)), GALV(.45))
    for it in d.items: bmesh.ops.scale(it[0], vec=Vector((1.3, 1.3, 1.3)), verts=it[0].verts)
    d.emit(P, (-hw(40) - 1.1, 40, ZC), [(0, 0, 90), (0, -18, 0), (-6, 0, 0)])
    for sy in (-.35, .35): member(P, V(-hw(40 + sy), 40 + sy, ZC), V(-hw(40) - .66, 40 + sy, ZC), .09, GALV(.5))
    # panel (sector) antennas on the front, back and +X faces
    for fx, fz, yy in ((0, -1, 45.5), (0, 1, 45.5), (-1, 0, 44.6)):
        out = V(fx, 0, fz); r = hw(yy + 1.5) + .75
        c = V(0, yy, ZC) + out * r
        rot = (0, 90 if fx else 0, 0)
        P.add(at(box((.75, 3.2, .3), .08), c + V(0, 1.6, 0), rot), CRM(.86))
        for e in (.08, 3.12): P.add(at(box((.8, .12, .34), .03), c + V(0, e, 0), rot), BLK(.3))
        for ey in (.6, 2.6): member(P, c + V(0, ey, 0) - out * .12, V(0, yy + ey, ZC) + out * hw(yy + ey), .06, GALV(.5))
    # top pole: crossed dipole, beacon, lightning rod
    P.add(tube([V(0, YT, ZC), V(0, 56.0, ZC)], [.24, .2], 8, False, True), GALV(.6))
    for k in (0, 1):
        a = V(1.1, 0, 0) if k == 0 else V(0, 0, 1.1)
        P.add(tube([V(0, 53.6 + k * .2, ZC) - a, V(0, 53.6 + k * .2, ZC) + a], .045, 6), GALV(.7))
        for s in (-1, 1): P.add(at(cyl(.08, .22, 6), V(0, 53.5 + k * .2, ZC) + a * s), BLK(.3))
    P.add(at(cyl(.44, .28, 12), (0, 56.0, ZC)), GALV(.4))
    glow(P, at(lathe([(.34, 0), (.4, .34), (.3, .66), (0, .76)], 12), (0, 56.28, ZC)), 'Beacon', lit)
    P.add(at(lathe([(.42, 0), (.42, .08), (.2, .14), (0, .16)], 12), (0, 57.02, ZC)), BLK(.25), True)
    for k in range(4):                                                        # lens cage bars
        a = k * math.pi / 2 + math.pi / 4
        P.add(tube([V(math.cos(a) * .42, 56.28, ZC + math.sin(a) * .42), V(math.cos(a) * .45, 56.62, ZC + math.sin(a) * .45), V(math.cos(a) * .36, 57.04, ZC + math.sin(a) * .36)], .025, 4, False, False), BLK(.3))
    P.add(tube([V(0, 57.15, ZC), V(0, 59.5, ZC)], [.05, .03], 6, False, True), GALV(.75))
    # whips on two deck corners with base coils
    for sx, sz in ((-1, 1), (1, -1)):
        b = V(sx * 1.45, YT + .15, ZC + sz * 1.45)
        P.add(at(cyl(.12, .5, 8), b), BLK(.3))
        P.add(tube([b + V(0, .5, 0), b + V(0, 6.3, 0)], [.05, .02], 5, False, True), BLK(.35))


def lamps(P, lit):
    """6 obstruction lamps up the legs + 2 on the deck rail: housing + lens (Lens1..8) -> LightPoint markers"""
    marks = []
    spots = [(6.5, 3), (13.0, 1), (19.5, 2), (27.0, 0), (34.0, 3), (46.0, 1)]
    for i, (y, ci) in enumerate(spots):
        sx, sz = CORNERS[ci]; c = corner(sx, sz, y); out = V(sx, 0, sz).normalized()
        base = c + out * .42
        member(P, c, base, .06, GALV(.45))
        P.add(at(cyl(.24, .22, 8), base - V(0, .11, 0)), BLK(.3))
        glow(P, at(lathe([(.2, 0), (.22, .16), (.13, .32), (0, .36)], 8), base + V(0, .11, 0)), 'Lens%d' % (i + 1), lit)
        marks.append(base + V(0, .27, 0))
    for i, (sx, sz) in enumerate(((-1, -1), (1, 1))):
        b = V(sx * 1.85, YT + 3.5, ZC + sz * 1.85)
        P.add(at(cyl(.24, .2, 8), b), BLK(.3))
        glow(P, at(lathe([(.2, 0), (.22, .16), (.13, .32), (0, .36)], 8), b + V(0, .2, 0)), 'Lens%d' % (7 + i), lit)
        marks.append(b + V(0, .37, 0))
    return marks


def guys(P):
    for ax, az in ANCH:
        sx, sz = (1 if ax > 0 else -1), (1 if az > ZC else -1)
        base = V(ax, 0, az)
        P.add(at(box((2.0, .7, 2.0), .12), (ax, .15, az)), CONC(.6, int(ax + az)))
        d = (corner(sx, sz, 30) - base); d.y = 0; d.normalize()
        P.add(at(box((.14, .9, .7), .03), base + V(0, .9, 0), (0, math.degrees(math.atan2(d.x, d.z)), 0)), GALV(.45))
        for gy in GUY_Y:
            top = corner(sx, sz, gy); eye = base + V(0, 1.2, 0)
            u = (top - eye).normalized()
            P.add(tube([eye, eye + u * .3], .03, 4, False, False), GALV(.4))
            P.add(tube([eye + u * .3, eye + u * 1.0], .085, 6), RUST(.42))       # turnbuckle
            P.add(tube([eye + u * 1.0, top], .04, 3, False, False), GALV(.5))
            P.add(at(box((.36, .36, .36), .04), top), GALV(.45))               # guy bracket on the leg


def cables(P):
    """coax bundle from the cabinet up the front-right leg (screen right = -X) + the loose cut cable. -> run + spark marks"""
    off = lambda y: corner(-1, -1, y) + V(0, 0, -.32)
    start = V(-1.9, CAB['y1'] + .2, CAB['zb'] - .35)
    runs = []
    for k, (dx, dz) in enumerate(((-.1, 0), (.1, 0), (0, -.1))):
        o = V(dx, 0, dz)
        pts = [start + o, start + V(-.2, 1.0, .1) + o, off(9.0) + o, off(YT - .2) + o]
        P.add(tube(pts, .065, 6, False, False), BLK(.22 + k * .04))
    for y in range(10, 50, 5):
        c = off(y); P.add(tube([c + V(0, 0, -.12), corner(-1, -1, y)], .09, 4), GALV(.45))
    for y in (9.0, 18.0, 27.0, 36.0, 45.0): runs.append(off(y))
    P.add(at(box((.5, .2, .5), .03), start - V(0, .12, 0)), BLK(.3))           # cable gland on the cabinet top
    # loose cable: torn off the clamp at y 13, hanging down beside the cabinet (screen right), frayed copper end
    s = off(13.0) + V(-.12, 0, 0)
    pts = [s, s + V(-.35, -.8, -.05), s + V(-.7, -3.0, -.25), s + V(-.85, -6.5, -.45), s + V(-.8, -9.4, -.6), s + V(-.55, -10.2, -.85)]
    P.add(tube(pts, .07, 6, True, False), BLK(.26))
    e = pts[-1]; spark = e + V(.12, .05, -.3)
    for a in (-.35, -.1, .15, .4):
        P.add(tube([e, e + V(.12 + a * .2, .05 + a * .12, -.3)], .022, 3, False, False), S('laminate', base=.75, up=.1, jit=0))
    P.add(at(cyl(.09, .08, 6), e - V(0, .04, 0)), BLK(.12))
    return runs, spark


def cabinet(P, lit):
    """equipment shelter cabinet with the REPAIR BAY: an open top-hinged flap over a recessed panel with 4 sockets"""
    x, zb, zf, y0, y1 = CAB['x'], CAB['zb'], CAB['zf'], CAB['y0'], CAB['y1']
    ox, oy0, oy1 = OPEN['x'], OPEN['y0'], OPEN['y1']
    zm = (zb + zf) / 2
    P.add(at(box((2 * x + .5, .42, zb - zf + .6), .08), (0, PAD_T + .2, zm)), CONC(.66))        # plinth .5 .. .92
    hazard(P, -x - .2, x + .2, PAD_T + .08, PAD_T + .32, zf - .31, w=.3)
    # body: rear box (back .. recess back) + front frame pieces round the opening (overlap .02, no shared faces)
    P.add(at(box((2 * x, y1 - y0, zb - ZREC), .08), (0, (y0 + y1) / 2, (zb + ZREC) / 2)), CABS())
    fz0, fz1 = ZREC + .02, zf; fzc, fd = (fz0 + fz1) / 2, fz0 - fz1
    P.add(at(box((2 * x, oy0 - y0, fd), .06), (0, (y0 + oy0) / 2, fzc)), CABS(.6))
    P.add(at(box((2 * x, y1 - oy1, fd), .06), (0, (oy1 + y1) / 2, fzc)), CABS(.6))
    for s in (-1, 1): P.add(at(box((x - ox, oy1 - oy0 + .04, fd), .04), (s * (x + ox) / 2, (oy0 + oy1) / 2, fzc)), CABS(.6))
    # seams + lower door outline on the front (dark .015 proud strips)
    for s in (-1, 1): P.add(quad(.05, oy0 - y0 - .6, 'z', zf - .012, s * 1.2, (y0 + oy0 - .3) / 2), CABS(.3))
    P.add(quad(2.45, .05, 'z', zf - .012, 0, oy0 - .45), CABS(.3))
    P.add(at(box((.5, .14, .12), .03), (0, 1.8, zf - .06)), GALV(.4))                        # lower door pull
    # hazard frame round the bay (the highlight that says "work here")
    hz = zf - .013
    hazard(P, -ox - .32, ox + .32, oy1 + .02, oy1 + .3, hz)
    hazard(P, -ox - .32, ox + .32, oy0 - .3, oy0 - .02, hz)
    for s in (-1, 1): hazard(P, min(s * ox, s * (ox + .32)), max(s * ox, s * (ox + .32)), oy0 - .02, oy1 + .02, hz)
    # rain hood + drip lip
    P.add(at(box((2 * x + .5, .16, zb - zf + .75), .04), (0, y1 + .1, zm - .2)), GALV(.55))
    P.add(at(box((2 * x + .5, .3, .08), .02), (0, y1 - .02, zf - .58)), GALV(.5))
    # side louvres (fins proud of the side) + rust band at the foot of the body
    for s in (-1, 1):
        for k in range(5):
            P.add(at(box((.1, .08, 1.3), 0), (s * (x + .05), 4.2 + k * .3, zm), (0, 0, s * -35)), CABS(.45))
        P.add(at(box((.04, 1.7, 1.55), .01), (s * (x + .02), 5.0, zm)), CABS(.5))
        P.add(at(box((.04, .45, zb - zf - .1), 0), (s * (x + .021), y0 + .25, zm)), RUST(.42))
    for s in (-1, 1): P.add(quad(.05, y1 - y0 - .5, 'z', zb + .012, s * 1.25, (y0 + y1) / 2, flip=True), CABS(.3))
    P.add(at(box((1.6, .9, .08), .02), (0, 5.4, zb + .04)), CABS(.45))
    for k in range(4): P.add(at(box((1.4, .07, .06), 0), (0, 5.08 + k * .2, zb + .1)), CABS(.3))
    # breaker / meter box on the -X side (screen right) with conduit into the plinth
    P.add(at(box((.6, 1.5, 1.1), .06), (-x - .3, 3.4, zm)), GALV(.5))
    P.add(at(cyl(.22, .08, 10), (-x - .6, 3.75, zm), (0, 0, 90)), S('glass', base=.4, up=.1, jit=0))
    P.add(tube([V(-x - .3, 2.65, zm), V(-x - .3, PAD_T + .02, zm)], .1, 6, False, False), GALV(.45))
    # recessed REPAIR PANEL: light plate, 4 distinct sockets on yellow mount plates, blank label plates, socket lamps
    P.add(at(box((2 * ox - .1, oy1 - oy0 - .1, .06), .01), (0, (oy0 + oy1) / 2, ZREC - .04)), CRM(.84))
    zp = ZREC - .07                                                           # plate front face
    shapes = [('round', 14, .36, .28, (1, 1), 0), ('square', 4, .42, .32, (1, 1), math.pi / 4),
              ('hex', 6, .38, .29, (1, 1), 0), ('slot', 4, .3, .22, (.52, 1.75), math.pi / 4)]
    socks = []
    for i, (kind, n, ro, ri, sc, r0) in enumerate(shapes):
        sx = SOCK_X[i]
        P.add(at(box((.86, 1.62, .05), .015), (sx, SOCK_Y - .1, zp - .02)), YEL(.6 + .04 * (i % 2)))
        for bx in (-.33, .33):
            for by in (-.86, .62): CY(P, .045, .05, (sx + bx, SOCK_Y + by, zp - .045), 'steel', 6, rot=(-90, 0, 0), base=.4)
        dep = .42
        col = lathe([(ro, 0), (ro, dep), (ri, dep)], n, rot0=r0)
        inn = lathe([(ri, dep), (ri, .06), (0, .06)], n, rot0=r0)
        for bm in (col, inn):
            bmesh.ops.scale(bm, vec=Vector((sc[0], 1, sc[1])), verts=bm.verts)
        orient(col, lambda c: Vector((c.x, 0, c.z)) if c.y < dep - .01 else Vector((0, 1, 0)))
        orient(inn, lambda c: Vector((-c.x, 0, -c.z)) if c.y > .07 else Vector((0, 1, 0)))
        for bm, sh in ((col, GALV(.7)), (inn, BLK(.1))):
            P.add(at(bm, (sx, SOCK_Y, zp - .045), (-90, 0, 0)), sh)
        P.add(at(box((.62, .2, .03), .01), (sx, SOCK_Y - .75, zp - .06)), CRM(.95))   # label plate (SurfaceGui)
        P.add(at(cyl(.1, .06, 10), (sx, SOCK_Y + .6, zp - .045), (-90, 0, 0)), BLK(.3))
        glow(P, at(lathe([(.075, 0), (.07, .05), (0, .07)], 10), (sx, SOCK_Y + .6, zp - .1), (-90, 0, 0)), 'SocketLamp%d' % (i + 1), lit)
        socks.append(V(sx, SOCK_Y, zp - .045 - (dep + .06) / 2))
    # bundle of cut wires feeding the empty slot 4 (a "this is broken" read) + loom along the plate bottom
    P.add(tube([V(2.0, oy0 + .12, zp - .06), V(-2.0, oy0 + .12, zp - .06)], .045, 6), BLK(.25))
    # top-hinged flap, swung up 110 deg into a hood over the bay; gas struts; work lamp under it
    hy, hzz, L, ang = oy1 + .35, zf - .06, 2.95, math.radians(110)
    def flap_pt(px, d, n=0.0):    # point on the flap: d along it from the hinge, n out of its inner face
        return V(px, hy - d * math.cos(ang) + n * math.sin(ang), hzz - d * math.sin(ang) - n * math.cos(ang) + 0)
    fl = Sub()
    fl.add(at(box((2 * x - .1, L, .08), .02), (0, -L / 2, 0)), CABS(.6))
    for s in (-1, 1): fl.add(at(box((.1, L, .22), .02), (s * (x - .1), -L / 2, .11)), CABS(.5))
    fl.add(at(box((2 * x - .1, .1, .22), .02), (0, -L + .05, .11)), CABS(.5))
    fl.add(quad(2 * x - .5, L - .4, 'z', .045, 0, -L / 2 - .05, flip=True), CRM(.75))
    fl.emit(P, (0, hy, hzz), [(110, 0, 0)])
    P.add(tube([V(x - .05, hy, hzz), V(-x + .05, hy, hzz)], .08, 8), GALV(.45))
    for s in (-1, 1):
        a = V(s * (ox + .2), oy1 - .25, zf - .05); b = flap_pt(s * (ox + .2), 1.6, -.12)
        m = a.lerp(b, .55)
        P.add(tube([a, m], .06, 6), BLK(.3)); P.add(tube([m - (m - a).normalized() * .05, b], .035, 6), GALV(.7))
    lamp_c = flap_pt(0, .75, -.15)
    P.add(at(box((1.6, .18, .26), .03), lamp_c, (110, 0, 0)), GALV(.4))
    glow(P, at(box((1.4, .12, .04), .01), flap_pt(0, .75, -.3), (110, 0, 0)), 'PanelLamp', lit)
    # the cut padlock + hasp lying on the pad under the bay (story: someone already broke in)
    P.add(at(box((.34, .14, .4), .04), (1.05, PAD_T + .07, zf - .7), (0, 25, 0)), YEL(.45))
    P.add(at(ring_tube(V(0, 0, 0), .14, .035, 8, 4, 'Y'), (1.05 + .12, PAD_T + .05, zf - .95), (0, 25, 0)), GALV(.7))
    return socks, V(0, (oy0 + oy1) / 2, zp)


# ------------------------------------------------------------------ the prop
def radio_tower(lit=True):
    P = Prop('RadioTower')
    pad(P); footings(P); lattice(P); deck(P); ladder(P); antennas(P, lit); guys(P)
    lights = lamps(P, lit); runs, spark = cables(P); socks, panel = cabinet(P, lit)
    M = {'RepairPanel': panel, 'TopSpark': V(0, 59.5, ZC), 'Beacon': V(0, 56.65, ZC), 'SparkWire': spark}
    for i, p in enumerate(socks): M['Socket%d' % (i + 1)] = p
    for i, p in enumerate(lights): M['LightPoint%d' % (i + 1)] = p
    for i, p in enumerate(runs): M['CableRun%d' % (i + 1)] = p
    P.marks = {k: tuple(round(c, 3) for c in v) for k, v in M.items()}
    return P


def kit(P, coll):
    """meshes (RadioTower + RadioTower_Glow_<key>) + one empty per marker (RadioTower_<Marker>), Roblox->Blender space"""
    import bpy
    from pro_lib import r2b
    out = G.to_kit(P, coll)
    for k, p in P.marks.items():
        e = bpy.data.objects.new('RadioTower_' + k, None); e.empty_display_type = 'SPHERE'; e.empty_display_size = .3
        e.location = r2b(p); coll.objects.link(e)
    return out
