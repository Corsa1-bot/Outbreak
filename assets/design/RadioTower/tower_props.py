# Last Stop (Map 1): the derelict emergency radio relay tower in the drive-in lot beside the bunker. Design model only
# (not placed, not exported yet): players repair it with 4 boss-dropped parts at the base FUSE BOX to call the evac
# helicopter. Think-sheet: BRIEF.md. Markers (sockets, beacon, light points, cable run): radio_tower().marks.
# r2 (user 2026-12-14 "more like a fuse box", "too high graphically", "depth, cover, stains"): the repair box is an old
# outdoor fuse / breaker cabinet (door hanging open, throw lever, meter, conduits, ceramic fuse holders); everything is
# dull and derelict to match Last Stop (dark galvanised steel, rust bands, stains, faded chipped hazard paint, weeds,
# litter, cracked pad); a corrugated lean-to, sandbag half-ring, crates and a cable drum give cover.
#
# Built with the installed roblox-map-builder skill (helpers imported by path through maps/LastStop/ls_kit.py, never
# copied). Roblox space: X east, Y up, Z south, 1 stud ~ 1 ft (player 5.1), origin = pad centre on the ground, FRONT
# (fuse box) = -Z. Seen from the front, +X is screen LEFT: Socket1 sits screen-left (+X), Socket4 screen-right.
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
from pro_lib import box, cyl, tube, hull, clip_rect, ngon_prism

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
ZC = 1.5                   # mast centre z (the fuse box stands in front of it)
NSEC = 7                   # lattice sections
SEC = [Y0 + i * (YT - Y0) / NSEC for i in range(NSEC + 1)]
CORNERS = [(1, 1), (1, -1), (-1, -1), (-1, 1)]          # (sx, sz), walking round the mast
CAB = dict(x=2.2, zb=-2.0, zf=-3.6, y0=.9, y1=6.1)      # fuse box half width, back / front face z, body bottom / top
OPEN = dict(x=1.95, y0=1.35, y1=5.75)                   # door opening
ZREC = -2.4                                             # inside back wall (backboard sits on it)
SOCK_Y = 3.85
SOCK_X = [1.35, .45, -.45, -1.35]                       # Socket1..4, screen left -> right
ANCH = [(4.8, -9.5), (-4.8, -9.5), (4.8, 9.0), (-4.8, 9.0)]   # guy anchors: tight to the pad sides so the tower fits
# the 12.5-wide lot strip east of the last car row (in game at (160, 0, 95.5), yaw 0: x 154..166, z 85..105.5)
GUY_Y = (24.0, 42.0)
ROOF = dict(x=3.0, zr=-1.15, yr=8.3, zf=-5.15, yf=7.45)  # lean-to: rear edge on the front legs, front on 2 posts


def hw(y): return A0 + (A1 - A0) * (y - Y0) / (YT - Y0)
def corner(sx, sz, y): return V(sx * hw(y), y, ZC + sz * hw(y))
def yroof(z): return ROOF['yf'] + (z - ROOF['zf']) / (ROOF['zr'] - ROOF['zf']) * (ROOF['yr'] - ROOF['yf'])


# ------------------------------------------------------------------ shades (dull, derelict: Last Stop values)
GALV = lambda b=.62: S('steel', base=b * .66, up=.08, jit=.05)
RUST = lambda b=.4: S('laminate', base=b * .85, up=.05, jit=.05)
CONC = lambda b=.55, seed=0: S('concrete', base=b * .8, up=.08, jit=.06, seed=seed)
CABS = lambda b=.62: S('steel', base=b * .6, up=.06, jit=.04)
YEL = lambda b=.66: S('yellow', base=b * .68, up=.04, jit=.06)
BLK = lambda b=.2: S('rubber', base=b, up=.04, jit=0)
CRM = lambda b=.82: S('cream', base=b * .72, up=.04, jit=.03)
DIRT = lambda b=.3: S('dirt', base=b, up=.03, jit=.04)
WOOD = lambda b=.5, seed=0: S('wood', base=b, up=.08, jit=.06, seed=seed)
BRASS = lambda b=.55: S('yellow', base=b * .7, up=.15, jit=0)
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


def flat(pts, y):
    """flat polygon [(x, z)] lying at height y, facing up (stains, decals on the pad)"""
    bm = bmesh.new(); cx, cz = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    c = bm.verts.new((cx, y, cz)); vs = [bm.verts.new((x, y, z)) for x, z in pts]
    for i in range(len(vs)):
        f = bm.faces.new((c, vs[i], vs[(i + 1) % len(vs)])); f.normal_update()
        if f.normal.y < 0: f.normal_flip()
    return bm


def blobpts(rng, cx, cz, rx, rz, n=9):
    return [(cx + math.cos(a) * rx * rng.uniform(.6, 1.1), cz + math.sin(a) * rz * rng.uniform(.6, 1.1))
            for a in [k * math.tau / n + rng.uniform(-.15, .15) for k in range(n)]]


def hazard(P, x0, x1, y0, y1, z, w=.24, seed=1):
    """faded 45-degree yellow/black band on a -z facing surface, clipped to its rect; some stripes chipped off"""
    rng = random.Random(seed); H = y1 - y0; s = x0 - H; k = 0
    while s < x1:
        if rng.random() > .16:
            poly = [(s, y0), (s + w, y0), (s + w + H, y1), (s + H, y1)]
            if rng.random() < .25:                                            # chipped: stripe stops short
                cut = rng.uniform(.35, .75)
                poly = [(s, y0), (s + w, y0), (s + w + H * cut, y0 + H * cut), (s + H * cut, y0 + H * cut)]
            c = clip_rect(poly, x0, x1, y0, y1)
            if len(c) >= 3: P.add(fan(c, z), YEL(.62) if k % 2 == 0 else BLK(.3))
        s += w; k += 1


def drips(P, x0, x1, ytop, z, rng, n=3, face='z', sign=-1, sh=None):
    """straight tapered water/dirt stain bands running down a vertical face from a top edge (never lobed, never red)"""
    for _ in range(n):
        x = rng.uniform(x0, x1); w = rng.uniform(.25, .6); L = rng.uniform(1.2, 2.6)
        pts = [(x - w / 2, ytop), (x + w / 2, ytop), (x + w * .15, ytop - L), (x - w * .2, ytop - L * .9)]
        if face == 'z':
            P.add(fan(pts, z, flip=sign > 0), sh or DIRT(.22))
        else:                                                                 # face on a +-x side: pts are (z, y)
            bm = fan(pts, 0, flip=False)
            for v in bm.verts: v.co = Vector((z, v.co.y, v.co.x))
            bm.normal_update()
            for f in bm.faces:
                if f.normal.x * sign < 0: f.normal_flip()
            P.add(bm, sh or DIRT(.22))


# ------------------------------------------------------------------ pieces
def pad(P):
    """cracked concrete pad: broken front-left corner (+X, -Z) with the chunk lying off it, joints, stains, oil"""
    h = PAD / 2
    poly = [(-h, -h), (4.3, -h), (4.9, -5.55), (5.25, -5.4), (5.6, -4.85), (h, -4.3), (h, h), (-h, h)]
    P.add(ngon_prism(poly, -.2, PAD_T, .12), CONC(.56, 3))
    P.add(at(hull([V(x, y, z) for x, y, z in ((0, 0, 0), (.9, 0, .1), (.5, 0, .8), (.1, .32, .2), (.7, .38, .4), (.4, .3, .7))]), (5.4, -.05, -6.3), (4, 30, 8)), CONC(.5))
    for x in (-2.0, 2.4):                                                     # saw-cut joints
        P.add(quad(.06, PAD - .5, 'y', PAD_T + .005, x, 0), CONC(.3))
    P.add(quad(PAD - .5, .06, 'y', PAD_T + .005, 0, -2.0), CONC(.3))
    cr = [(5.25, -5.1), (4.7, -4.4), (4.75, -3.6), (4.2, -2.9)]               # crack running in from the corner
    for a, b in zip(cr, cr[1:]):
        d = V(b[0] - a[0], 0, b[1] - a[1]); n = V(-d.z, 0, d.x).normalized() * .035
        P.add(flat([(a[0] - n.x, a[1] - n.z), (b[0] - n.x, b[1] - n.z), (b[0] + n.x, b[1] + n.z), (a[0] + n.x, a[1] + n.z)], PAD_T + .007), BLK(.15))
    hazard(P, -5.8, 4.2, .06, .38, -h - .01, w=.4, seed=4)                    # painted trip edge on the lot side
    rng = random.Random(7)                                                    # damp / dirt patches, darker near edges
    for cx, cz, r in ((-4.6, -4.8, 1.3), (4.6, 4.2, 1.5), (-4.8, 4.6, 1.2), (0.5, 4.9, 1.0), (-2.6, -5.2, .9), (3.4, -1.0, .8)):
        P.add(flat(blobpts(rng, cx, cz, r, r * .8), PAD_T + .009), CONC(.36))
    P.add(flat(blobpts(rng, -.6, -4.6, 1.2, .8, 11), PAD_T + .012), S('dirt', base=.1, up=0, jit=0))   # oil under the box
    P.add(flat(blobpts(rng, -.2, -5.3, .45, .3, 7), PAD_T + .014), S('rubber', base=.12, up=0, jit=0))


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



def side(pts, x, sign):
    """flat polygon [(z, y)] on a side wall at x, facing sign * X"""
    bm = fan(pts, 0)
    for v in bm.verts: v.co = Vector((x, v.co.y, v.co.x))
    bm.normal_update()
    for f in bm.faces:
        if f.normal.x * sign < 0: f.normal_flip()
    return bm


def bolt_icon(cx, cy, s):
    """a lightning-bolt pictogram outline (x, y), no text"""
    p = [(-.1, .5), (.25, .5), (.05, .08), (.28, .08), (-.18, -.55), (-.02, -.05), (-.25, -.05)]
    return [(cx + a * s, cy + b * s) for a, b in p]


def cables(P):
    """coax bundle out of the fuse box top, up through the lean-to and along the front-right leg (screen right = -X);
    a rigid conduit up the front-left leg to a junction box; the loose cut cable. -> run + spark marks"""
    off = lambda y: corner(-1, -1, y) + V(0, 0, -.32)
    y1 = CAB['y1'] + .14
    start = V(-1.3, y1, -2.6)
    for k, (dx, dz) in enumerate(((-.1, 0), (.1, 0), (0, -.1))):
        o = V(dx, 0, dz)
        P.add(tube([start + o, start + V(0, 3.4, 0) + o, off(11.5) + o, off(YT - .2) + o], .065, 6, False, False), BLK(.22 + k * .04))
    P.add(at(cyl(.2, .14, 6), start), GALV(.4))                                # gland
    P.add(at(cyl(.24, .26, 8), V(start.x, yroof(start.z) - .05, start.z)), BLK(.3))   # roof boot
    for y in range(15, 50, 5):
        c = off(y); P.add(tube([c + V(0, 0, -.12), corner(-1, -1, y)], .09, 4), GALV(.45))
    runs = [off(y) for y in (12.0, 20.5, 29.0, 37.5, 46.0)]
    # rigid conduit (+X) to a junction box clamped on the front-left leg
    cs = V(1.0, y1, -2.75); lj = corner(1, -1, 11.5) + V(0, 0, -.34)
    P.add(tube([cs, cs + V(0, 3.6, 0), lj, lj + V(0, 2.2, 0)], .1, 8, False, False), GALV(.5))
    P.add(at(cyl(.18, .12, 6), cs), RUST(.45))
    P.add(at(cyl(.22, .26, 8), V(cs.x, yroof(cs.z) - .05, cs.z)), BLK(.3))
    P.add(at(box((.7, .9, .45), .05), lj + V(0, 2.6, -.05)), GALV(.42))
    P.add(at(box((.72, .12, .47), .02), lj + V(0, 2.25, -.05)), RUST(.4))
    for y in (13.0, 15.5): P.add(tube([lj + V(0, y - 11.5, -.1), corner(1, -1, y)], .07, 4), GALV(.4))
    # loose cable: torn off the clamp at y 13, hanging beside the box (screen right), frayed copper end
    s = off(13.0) + V(-.12, 0, 0)
    pts = [s, s + V(-.35, -.8, -.05), s + V(-.7, -3.0, -.25), s + V(-.85, -6.5, -.45), s + V(-.8, -9.4, -.6), s + V(-.55, -10.2, -.85)]
    P.add(tube(pts, .07, 6, True, False), BLK(.26))
    e = pts[-1]; spark = e + V(.12, .05, -.3)
    for a in (-.35, -.1, .15, .4):
        P.add(tube([e, e + V(.12 + a * .2, .05 + a * .12, -.3)], .022, 3, False, False), S('laminate', base=.7, up=.1, jit=0))
    P.add(at(cyl(.09, .08, 6), e - V(0, .04, 0)), BLK(.12))
    return runs, spark


def fusebox(P, lit):
    """old outdoor fuse / breaker cabinet: grey steel box on a plinth, door hanging open on one hinge, throw lever (down =
    off) + meter on the +X side, conduits, knockouts, warning plates; inside: busbars, 4 ceramic fuse holders with brass
    clips and distinct empty cavities (Socket1-4), status lamps, terminal strip, a work lamp under the top."""
    rng = random.Random(21)
    x, zb, zf, y0, y1 = CAB['x'], CAB['zb'], CAB['zf'], CAB['y0'], CAB['y1']
    ox, oy0, oy1 = OPEN['x'], OPEN['y0'], OPEN['y1']
    zm = (zb + zf) / 2
    P.add(at(box((2 * x + .5, .42, zb - zf + .6), .08), (0, PAD_T + .2, zm)), CONC(.62))        # plinth .49 .. .91
    hazard(P, -x - .1, x + .1, PAD_T + .1, PAD_T + .32, zm - (zb - zf + .6) / 2 - .01, w=.3, seed=9)
    # shell: back wall + walls round the door opening (overlap .02, no shared faces) + a cap with a drip overhang
    P.add(at(box((2 * x, y1 - y0, zb - ZREC), .06), (0, (y0 + y1) / 2, (zb + ZREC) / 2)), CABS())
    fz0 = ZREC + .02; fzc, fd = (fz0 + zf) / 2, fz0 - zf
    P.add(at(box((2 * x, oy0 - y0, fd), .05), (0, (y0 + oy0) / 2, fzc)), CABS(.6))
    P.add(at(box((2 * x, y1 - oy1, fd), .05), (0, (oy1 + y1) / 2, fzc)), CABS(.6))
    for s in (-1, 1): P.add(at(box((x - ox, oy1 - oy0 + .04, fd), .03), (s * (x + ox) / 2, (oy0 + oy1) / 2, fzc)), CABS(.58))
    P.add(at(box((2 * x + .3, .14, zb - zf + .32), .04), (0, y1 + .07, zm - .06)), CABS(.5))
    # door frame lip (proud of the face) + black gasket inside it
    for s in (-1, 1):
        P.add(at(box((.12, oy1 - oy0 + .24, .06), .015), (s * (ox + .06), (oy0 + oy1) / 2, zf - .03)), CABS(.48))
        P.add(at(box((.05, oy1 - oy0, .04), 0), (s * (ox - .03), (oy0 + oy1) / 2, zf + .02)), BLK(.2))
    for yy in (oy0 - .06, oy1 + .06): P.add(at(box((2 * ox + .24, .12, .06), .015), (0, yy, zf - .03)), CABS(.48))
    # wear: rust band at the foot, water/dirt drips down the front and both sides, rust ring round the cap
    P.add(quad(2 * x - .1, .3, 'z', zf - .012, 0, y0 + .18), RUST(.4))
    P.add(quad(2 * x - .15, .16, 'z', zf - .012, 0, y1 - .1), DIRT(.2))                     # grime under the cap
    drips(P, zf + .2, zb - .2, y1 - .02, x + .012, rng, 3, face='x', sign=1)
    drips(P, zf + .2, zb - .2, y1 - .02, -x - .012, rng, 3, face='x', sign=-1)
    drips(P, -x + .3, x - .3, y1 - .02, zb + .012, rng, 3, sign=1)
    for s in (-1, 1): P.add(side([(zf + .1, y0 + .05), (zb - .1, y0 + .05), (zb - .1, y0 + .4), (zf + .1, y0 + .32)], s * (x + .013), s), RUST(.38))
    # inside: brown phenolic backboard, busbars on insulators, 4 ceramic fuse holders, lamps, labels, terminal strip
    P.add(at(box((2 * ox - .1, oy1 - oy0 - .1, .06), .01), (0, (oy0 + oy1) / 2, ZREC - .04)), S('laminate', base=.42, up=.04, jit=.04))
    zp = ZREC - .07
    for k, yy in enumerate((5.05, 5.25, 5.45)):
        P.add(at(box((3.3, .09, .07), .01), (0, yy, zp - .25)), S('laminate', base=.62 - .05 * k, up=.15, jit=0))
    for sx in (-1.45, 1.45):
        for yy in (5.05, 5.25, 5.45): P.add(at(cyl(.06, .22, 8), (sx, yy, zp), (-90, 0, 0)), CRM(.85))
    shapes = [('round', 14, .3, .23, (1, 1), 0), ('square', 4, .34, .26, (1, 1), math.pi / 4),
              ('hex', 6, .31, .24, (1, 1), 0), ('slot', 4, .25, .18, (.52, 1.75), math.pi / 4)]
    socks = []
    for i, (kind, n, ro, ri, sc, r0) in enumerate(shapes):
        sx = SOCK_X[i]
        P.add(at(box((.78, 1.5, .4), .07), (sx, SOCK_Y, zp - .2)), CRM(.86 - .03 * (i % 2)))    # ceramic block
        zh = zp - .4
        for sy in (-1, 1):                                                    # brass clips + screws
            P.add(at(box((.44, .14, .16), .02), (sx, SOCK_Y + sy * .6, zh - .06)), BRASS(.6))
            CY(P, .05, .05, (sx, SOCK_Y + sy * .6, zh - .14), 'steel', 6, rot=(-90, 0, 0), base=.3)
        dep = .3
        col = lathe([(ro, 0), (ro, dep), (ri, dep)], n, rot0=r0)
        inn = lathe([(ri, dep), (ri, .05), (0, .05)], n, rot0=r0)
        for bm in (col, inn): bmesh.ops.scale(bm, vec=Vector((sc[0], 1, sc[1])), verts=bm.verts)
        orient(col, lambda c: Vector((c.x, 0, c.z)) if c.y < dep - .01 else Vector((0, 1, 0)))
        orient(inn, lambda c: Vector((-c.x, 0, -c.z)) if c.y > .06 else Vector((0, 1, 0)))
        for bm, sh in ((col, BLK(.34)), (inn, BLK(.08))): P.add(at(bm, (sx, SOCK_Y, zh), (-90, 0, 0)), sh)
        P.add(at(box((.6, .18, .03), .01), (sx, SOCK_Y - .98, zp - .015)), CRM(.95))      # blank label (SurfaceGui)
        P.add(at(cyl(.1, .06, 10), (sx, SOCK_Y + .98, zp), (-90, 0, 0)), BLK(.3))
        glow(P, at(lathe([(.075, 0), (.07, .05), (0, .07)], 10), (sx, SOCK_Y + .98, zp - .055), (-90, 0, 0)), 'SocketLamp%d' % (i + 1), lit)
        P.add(tube([V(sx + .33, 2.5, zp - .12), V(sx + .33, SOCK_Y - .76, zp - .12)], .045, 5, False, False), BLK(.22 + .05 * i))
        socks.append(V(sx, SOCK_Y, zh - (dep + .05) / 2))
    P.add(at(box((3.5, .3, .22), .03), (0, 2.35, zp - .11)), BLK(.28))                       # terminal strip
    for k in range(10): CY(P, .045, .04, (-1.55 + k * .345, 2.35, zp - .22), 'steel', 6, rot=(-90, 0, 0), base=.35)
    P.add(tube([V(ox - .1, oy0 + .14, zp - .06), V(-ox + .1, oy0 + .14, zp - .06)], .05, 6), BLK(.25))
    for a in (-.2, .15):                                                      # cut wires dangling at the slot holder
        e = V(SOCK_X[3] + a, SOCK_Y - 1.2, zp - .55)
        P.add(tube([V(SOCK_X[3] + a * .5, SOCK_Y - .76, zp - .15), e], .035, 4, False, False), BLK(.2))
        P.add(tube([e, e + V(a * .2, -.12, -.03)], .02, 3, False, False), S('laminate', base=.7, up=.1, jit=0))
    P.add(at(box((1.0, .14, .3), .03), (0, oy1 - .07, zf + .45)), GALV(.42))                  # work lamp under the top
    glow(P, at(box((.8, .04, .2), .01), (0, oy1 - .16, zf + .45)), 'PanelLamp', lit)
    # door: hangs open ~165 deg on its two remaining hinges (the middle one is gone), sagging 3 deg at the free end
    W, H = 2 * ox + .2, oy1 - oy0 + .2
    d = Sub()
    d.add(at(box((W, H, .1), .03), (W / 2, 0, 0)), CABS(.56))
    for yy in (-1, 1): d.add(at(box((W, .1, .18), .02), (W / 2, yy * (H / 2 - .05), .13)), CABS(.5))
    for xx in (.05, W - .05): d.add(at(box((.1, H, .18), .02), (xx, 0, .13)), CABS(.5))
    d.add(quad(1.6, 2.0, 'z', .051, W / 2 + .2, .5, flip=True), CRM(.6))                     # blank wiring chart (inside)
    d.add(at(box((1.3, .7, .14), .02), (W / 2, -1.4, .12)), CABS(.42))                       # drawing pocket
    d.add(fan([(W / 2 - .5, .5), (W / 2 + .5, .5), (W / 2, 1.35)], -.056), YEL(.66))           # outside: warning triangle
    d.add(fan(bolt_icon(W / 2, .82, .55), -.058), BLK(.18))
    d.add(fan([(W / 2 - .6, -.1), (W / 2 + .6, -.1), (W / 2 + .6, -.6), (W / 2 - .6, -.6)], -.056), CRM(.55))
    for k in range(4): d.add(quad(1.4, .06, 'z', -.056, W / 2, -1.2 - k * .2), BLK(.15))       # vent slots
    d.add(quad(W - .1, .35, 'z', -.055, W / 2, -H / 2 + .2), RUST(.4))
    d.add(at(box((.12, .55, .08), .02), (W + .02, .1, -.06), (0, 0, 14)), RUST(.5))           # bent hasp leaf
    d.emit(P, (-x - .02, (oy0 + oy1) / 2, zf - .1), [(0, 0, -3), (0, 165, 0)])
    for yy in (oy0 + .35, oy1 - .35): P.add(at(cyl(.08, .45, 8), (-x - .02, yy - .22, zf - .1)), GALV(.4))
    P.add(at(cyl(.08, .12, 8), (-x - .02, 3.55, zf - .1)), RUST(.35))                         # snapped middle knuckle
    P.add(at(box((.1, .32, .16), .02), (ox + .14, 3.55, zf - .08)), GALV(.45))                # hasp staple on the frame
    # +X side: main throw lever (down = OFF) in its housing, meter with a round window above
    P.add(at(box((.4, 1.5, 1.0), .05), (x + .2, 3.7, zm)), CABS(.5))
    P.add(side([(zm - .1, 3.1), (zm + .1, 3.1), (zm + .1, 4.3), (zm - .1, 4.3)], x + .41, 1), BLK(.12))
    P.add(at(cyl(.15, .15, 10), (x + .4, 4.0, zm), (0, 0, -90)), GALV(.35))
    P.add(tube([V(x + .5, 4.0, zm), V(x + .5, 2.65, zm - .55)], .075, 6), BLK(.3))
    P.add(tube([V(x + .45, 2.65, zm - .55), V(x + .9, 2.65, zm - .55)], .1, 8), YEL(.55))
    P.add(at(box((.36, .9, .8), .04), (x + .18, 5.25, zm)), CABS(.52))
    P.add(at(cyl(.27, .05, 14), (x + .36, 5.3, zm), (0, 0, -90)), S('glass', base=.32, up=.1, jit=0))
    P.add(at(box((.02, .22, .03), 0), (x + .42, 5.36, zm), (32, 0, 0)), BLK(.1))
    # -X side: knockout plugs, warning plates, bottom conduits elbowing into the pad
    for yy, zz in ((5.3, -2.45), (5.3, -3.15), (4.75, -2.45)): P.add(at(cyl(.13, .04, 10), (-x, yy, zz), (0, 0, 90)), GALV(.35))
    P.add(at(box((.03, .9, 1.0), .01), (-x - .015, 3.4, zm)), CRM(.5))
    P.add(side([(zm - .42, 3.05), (zm + .42, 3.05), (zm, 3.8)], -x - .032, -1), YEL(.6))
    P.add(side([(zm + a * .4, 3.33 + b * .4) for a, b in [(-.1, .5), (.25, .5), (.05, .08), (.28, .08), (-.18, -.55), (-.02, -.05), (-.25, -.05)]], -x - .034, -1), BLK(.18))
    for zz in (-2.45, -3.15):
        P.add(tube([V(-x, 1.3, zz), V(-x - .35, 1.3, zz), V(-x - .5, 1.1, zz), V(-x - .5, PAD_T - .05, zz)], .09, 8, False, False), GALV(.45))
        P.add(at(cyl(.15, .1, 6), (-x - .05, 1.3, zz), (0, 0, 90)), RUST(.45))
    # the cut padlock lying on the pad under the box
    P.add(at(box((.34, .14, .4), .04), (1.4, PAD_T + .07, zf - .9), (0, 25, 0)), YEL(.45))
    P.add(at(ring_tube(V(0, 0, 0), .14, .035, 8, 4, 'Y'), (1.52, PAD_T + .05, zf - 1.15), (0, 25, 0)), GALV(.7))
    return socks, V(0, SOCK_Y, zp)


def lean_to(P):
    """corrugated rain hood over the fuse box: front beam on two posts, rear beam clamped to the front legs"""
    R = ROOF; x = R['x']
    for s in (-1, 1):
        px, pz = s * 2.85, -4.85; top = yroof(pz) - .27
        P.add(at(box((.22, top - PAD_T, .22), .02), (px, (top + PAD_T) / 2, pz)), GALV(.45))
        P.add(at(box((.6, .08, .6), .02), (px, PAD_T + .04, pz)), RUST(.4))
        P.add(at(box((.24, .4, .24), 0), (px, PAD_T + .2, pz)), RUST(.38))
    P.add(at(box((2 * x + .2, .25, .22), .02), (0, yroof(-4.85) - .15, -4.85)), GALV(.42))
    zr = ZC - hw(8.2) - .33
    P.add(at(box((2 * hw(8.2) + .7, .25, .22), .02), (0, yroof(zr) - .15, zr)), GALV(.42))
    for s in (-1, 1): P.add(at(box((.5, .5, .5), .03), (s * hw(8.2), yroof(zr) - .15, ZC - hw(8.2))), GALV(.38))
    L = math.hypot(R['yr'] - R['yf'], R['zr'] - R['zf']); ang = math.degrees(math.atan2(R['yr'] - R['yf'], R['zr'] - R['zf']))
    sh = Sub(); rng = random.Random(5)
    sh.add(at(box((2 * x, .04, L), 0), (0, 0, 0)), GALV(.48))
    for k in range(13):
        xx = -x + .2 + k * (2 * x - .4) / 12
        sh.add(at(box((.12, .08, L), .02), (xx, .05, 0)), RUST(.42) if rng.random() < .3 else GALV(.52))
    sh.add(at(box((2 * x + .02, .1, .45), 0), (0, .04, -L / 2 + .22)), RUST(.36))           # rusted drip edge
    sh.add(at(box((1.6, .1, .9), 0), (-x + 1.2, .045, L / 2 - .7)), RUST(.32))               # rust patch near the top
    sh.emit(P, (0, (R['yr'] + R['yf']) / 2 + .02, (R['zr'] + R['zf']) / 2), [(-ang, 0, 0)])


def sandbags(P):
    """low sandbag half-ring off the back of the pad (+Z): 4 staggered rows, burlap tones"""
    rng = random.Random(11); cx, cz, R = 0.0, ZC, 6.4
    rows = [(-36.5, 6), (-29.2, 5), (-21.9, 4), (-14.6, 3)]
    for r, (a0, n) in enumerate(rows):
        for i in range(n):
            a = math.radians(a0 + i * 14.6 + rng.uniform(-2, 2))
            px, pz = cx + R * math.sin(a), cz + R * math.cos(a)
            tx, tz = math.cos(a), -math.sin(a)
            yaw = math.degrees(math.atan2(-tz, tx)) + rng.uniform(-6, 6)
            L, Wd, Hh = rng.uniform(1.3, 1.45), rng.uniform(.75, .85), .46
            pts = []
            for k in range(10):
                t = k * math.tau / 10; ex, ez = math.cos(t), math.sin(t)
                for yy, sq in ((0, .82), (Hh * .5, 1.0), (Hh, .78)):
                    pts.append(V(ex * L / 2 * sq * (1 if abs(ex) > .7 else .96), yy, ez * Wd / 2 * sq))
            col = rng.choice([('dirt', .46), ('laminate', .5), ('cream', .4), ('dirt', .38)])
            P.add(at(hull(pts), (px, r * .43 - .03, pz), (rng.uniform(-3, 3), yaw, rng.uniform(-3, 3))), S(col[0], base=col[1], up=.12, jit=.05, seed=r * 10 + i))


def crates_and_drum(P):
    rng = random.Random(3)
    def crate(c, size, yaw, seed):
        sx, sy, sz = size; sub = Sub()
        sub.add(at(box(size, .04), (0, sy / 2, 0)), WOOD(.5, seed))
        for k in range(1, 3): sub.add(quad(sx - .1, .04, 'z', -sz / 2 - .005, 0, k * sy / 3), WOOD(.25))
        for ex in (-1, 1):
            for ez in (-1, 1): sub.add(at(box((.14, sy + .02, .14), .02), (ex * (sx / 2 - .05), sy / 2, ez * (sz / 2 - .05))), WOOD(.36, seed + 1))
        for yy in (.07, sy - .07): sub.add(at(box((sx + .02, .14, sz + .02), .02), (0, yy, 0)), WOOD(.4, seed + 2))
        sub.add(quad(sx * .5, sy * .35, 'z', -sz / 2 - .03, 0, sy * .5), S('dirt', base=.55, up=0, jit=0))   # blank stencil patch
        sub.emit(P, c, [(0, yaw, 0)])
    crate(V(4.85, PAD_T, 4.75), (1.7, 1.4, 1.4), 8, 1)
    crate(V(4.75, PAD_T + 1.42, 4.7), (1.2, 1.0, 1.0), -14, 4)
    # cable drum standing on its flanges (axis X), black cable wound on it, a loose tail to the pad
    c = V(-4.75, PAD_T + 1.0, 4.75)
    for s in (-1, 1):
        P.add(at(cyl(1.0, .12, 16), c + V(-.6 if s < 0 else .48, 0, 0), (0, 0, -90)), WOOD(.45, 7))
    P.add(at(cyl(.72, .98, 14), c + V(-.49, 0, 0), (0, 0, -90)), BLK(.22))
    P.add(at(cyl(.2, 1.4, 8), c + V(-.7, 0, 0), (0, 0, -90)), GALV(.4))
    P.add(tube([c + V(.2, .7, -.1), c + V(.4, .3, -.85), c + V(.5, -.6, -1.2), V(c.x + .7, PAD_T + .07, c.z - 1.8), V(c.x + 1.4, PAD_T + .07, c.z - 2.0)], .07, 6, False, True), BLK(.2))


def weeds_and_litter(P):
    rng = random.Random(17)
    def tuft(x, y, z, h, n=7, col=('dirt', .55)):
        bm = bmesh.new()
        for _ in range(n):
            a = rng.uniform(0, math.tau); r = rng.uniform(.03, .14); hh = h * rng.uniform(.55, 1.1)
            bx, bz = x + math.cos(a) * r, z + math.sin(a) * r
            lean = rng.uniform(.1, .35) * hh; la = a + rng.uniform(-.6, .6)
            w = .055; pa = (bx - math.sin(a) * w, y - .02, bz + math.cos(a) * w); pb = (bx + math.sin(a) * w, y - .02, bz - math.cos(a) * w)
            tip = (bx + math.cos(la) * lean, y + hh, bz + math.sin(la) * lean)
            vs = [bm.verts.new(p) for p in (pa, pb, tip)]; bm.faces.new(vs)
            vs2 = [bm.verts.new(p) for p in (pb, pa, tip)]; bm.faces.new(vs2)
        P.add(bm, S(col[0], base=col[1] + rng.uniform(-.08, .08), up=.1, jit=.06, seed=rng.randint(0, 99)))
    spots = [(-6.1, 0, -3.5), (-6.15, 0, 2.0), (6.1, 0, 1.5), (6.1, 0, -2.6), (-3.0, 0, -6.15), (2.4, 0, -6.15), (3.6, 0, -6.2),
             (4.95, PAD_T, -5.0), (4.7, PAD_T, -4.1), (4.4, PAD_T, -3.1), (-5.8, PAD_T, 5.8), (5.8, PAD_T, -3.9),
             (5.9, 0, -9.0), (-5.9, 0, -9.0), (5.9, 0, 9.6), (-5.9, 0, 9.6), (-2.6, 0, 8.0), (2.8, 0, 8.2), (-6.15, 0, 5.2),
             (-3.9, PAD_T, -2.4), (3.9, PAD_T, -2.5)]
    for x, y, z in spots: tuft(x, y, z, rng.uniform(.45, .9), col=rng.choice([('dirt', .55), ('dirt', .62), ('wall', .42)]))
    # litter: crushed cans, newspaper sheets, a bottle on its side, an old tyre at the pad corner
    for x, z, col in ((-1.9, -5.4, 'blue'), (3.2, -5.6, 'teal'), (-5.3, 2.8, 'cream'), (5.5, 3.0, 'blue')):
        y = PAD_T if abs(x) < 6 and abs(z) < 6 else 0
        P.add(at(cyl(.11, .28, 8), (x, y + .09, z), (rng.uniform(80, 100), rng.uniform(0, 180), 0), (1, 1, .7)), S(col, base=.42, up=.15, jit=.03), True)
    for x, z in ((-3.8, -5.5), (1.9, -6.5), (-5.6, -6.6), (5.9, 2.0), (-5.6, 7.2)):
        y = (PAD_T if abs(x) < 6 and abs(z) < 6 else 0) + .012 + rng.uniform(0, .01)
        a = rng.uniform(0, math.pi); w, l = .9, .65
        pts = [(x + math.cos(a) * dx - math.sin(a) * dz, z + math.sin(a) * dx + math.cos(a) * dz) for dx, dz in ((-w / 2, -l / 2), (w / 2, -l / 2), (w / 2, l / 2), (-w / 2, l / 2))]
        P.add(flat(pts, y), CRM(.55 + rng.uniform(-.08, .08)))
    P.add(at(lathe([(.12, 0), (.12, .4), (.05, .55), (.05, .7), (0, .7)], 8), (-5.0, PAD_T + .12, -1.5), (0, 60, 90)), S('glass', base=.4, up=.2, jit=0), True)
    P.add(at(ring_tube(V(0, 0, 0), .8, .28, 14, 6, 'Y'), (-3.6, .22, -7.6), (8, 0, 4)), BLK(.18))


# ------------------------------------------------------------------ the prop
def radio_tower(lit=True):
    P = Prop('RadioTower')
    pad(P); footings(P); lattice(P); deck(P); ladder(P); antennas(P, lit); guys(P)
    lights = lamps(P, lit); runs, spark = cables(P); socks, panel = fusebox(P, lit)
    lean_to(P); sandbags(P); crates_and_drum(P); weeds_and_litter(P)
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
