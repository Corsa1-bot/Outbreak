# The spawn shop's fit-out (user 2026-12-15: "the map lacks wall detail inside and outside aswell as depth in the rooms ...
# it feels empty ... looking full but spacious like the vault"). The vault's recipe: every wall is built in layers
# (skirting, boards, rail, piers, services, cornice), things stand against the walls, the middle stays open.
# Modelled in place in WORLD coordinates (Level1 is at the origin): inner faces x -24.5 / 24.5, z 8.5 / 47.5, ceiling 11.
# Free floor kept: 4 studs inside every zombie window, the buy boards, doors, and the lane west of gondola A.
# Text = SurfaceGuis in Build/SpawnDress. Export: KIT=spawndress in remodel_export.py.
from ls_bunker_dress import *
from ls_bunker_dress import _fan
from ls_bunker import _blob
import ls_bunker_detail as det

H = 10.95
BLK = lambda b=.3: RB(b)
WALLG = lambda b=.66, s=0: S('tile', base=b, up=.05, jit=.02, seed=s)          # tinted to the wall paint in Build/SpawnDress


class Wall(At):
    """an At on a wall line; u(world coordinate) = its local x"""
    def __init__(self, P, side):
        o, yaw, self.sg = {'N': ((0, 0, 8.5), 180, -1), 'S': ((0, 0, 47.5), 0, 1), 'W': ((-24.5, 0, 0), -90, 1), 'E': ((24.5, 0, 0), 90, -1), 'O': ((0, 0, 7.5), 0, 1)}[side]
        At.__init__(self, P, *o, yaw); self.side = side
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


# clear stretches of each wall (world a, b) and the stretches under its windows (a, b, sill)
FREE = {'N': [(-24.5, -19.45), (-12.55, -10.95), (-5.05, -4.1), (4.1, 5.05), (10.95, 12.55), (19.45, 24.5)],
        'S': [(-24.5, -17.7), (5.6, 12.85), (21.15, 24.5)], 'W': [(8.5, 15.85), (24.15, 38.55), (45.45, 47.5)], 'E': [(8.5, 32.55), (39.45, 47.5)]}
SILL = {'N': [(-19.45, -12.55, 2.66), (-10.95, -5.05, 2.14), (5.05, 10.95, 2.14), (12.55, 19.45, 2.66)], 'S': [], 'W': [(38.55, 45.45, 2.66)], 'E': [(32.55, 39.45, 2.66)]}
PIER = {'N': [-24.1, -11.75, 11.75, 24.1, -19.95, 19.95], 'S': [-24.1, -18.1, 6.0, 12.4, 24.1], 'W': [8.95, 15.4, 30.15, 38.1, 47.1], 'E': [8.95, 14.1, 25.0, 32.1, 39.9, 47.1]}
RAIL = 3.2


def boards(a, u0, u1, top, rng, rail=True):
    """painted tongue-and-groove up to the rail: every board its own tone, some cracked, some gone (dark battens behind)"""
    a.b((u1 - u0, top - .1, .02), ((u0 + u1) / 2, top / 2, -.01), WD(.12), 0)
    for y in (.95, top - .5): a.b((u1 - u0, .16, .03), ((u0 + u1) / 2, y, -.03), WD(.3), 0)
    n = max(1, round((u1 - u0) / .52)); w = (u1 - u0) / n; gone = -9
    for k in range(n):
        x, r = u0 + (k + .5) * w, rng.random()
        if r < .06 and gone < k - 5 and 1 < k < n - 2: gone = k; continue
        sh = CR(rng.uniform(.5, .6), k)
        if r < .14:                                                          # snapped: a stump, its splintered end
            h = rng.uniform(.9, top - 1.1)
            a.b((w - .035, h - .4, .07), (x, .4 + (h - .4) / 2, -.07), sh, .012)
            a.add(at(_fan([(-w / 2 + .02, 0), (w / 2 - .02, 0), (w / 2 - .02, .1), (w * .16, .36), (0, .12), (-w * .24, .44)], 0), (x, h, -.1)), WD(.66, k))
            continue
        a.b((w - .035, top - .46, .07), (x, .4 + (top - .46) / 2, -.07 - rng.uniform(0, .012)), sh, .012, (0, 0, rng.uniform(-.35, .35) if r > .9 else 0))
        if r > .8: a.add(at(_fan(_blob(rng, 0, 0, w * .3, rng.uniform(.14, .34), 7), 0), (x, rng.uniform(.7, top - .6), -.112)), WD(.5, k))    # paint off to the wood
    a.b((u1 - u0, .46, .13), ((u0 + u1) / 2, .23, -.065), WD(.3, 2), .02); a.b((u1 - u0, .07, .17), ((u0 + u1) / 2, .47, -.085), WD(.42, 1), .02)   # skirting
    if rail:
        a.b((u1 - u0, .2, .16), ((u0 + u1) / 2, top - .02, -.08), WD(.46, 3), .025); a.b((u1 - u0, .07, .26), ((u0 + u1) / 2, top + .1, -.13), WD(.58, 4), .025)


def broken(a, x, y, rx, ry, seed):
    """plaster fallen off: the brick behind it course by course, a thick ragged rim still hanging on"""
    rng = random.Random(seed); pts = _blob(rng, 0, 0, rx, ry, 15)
    a.add(at(_fan(pts, 0), (x, y, -.012)), CN(.22))
    def inside(px, py):
        t = math.atan2(py / ry, px / rx); return math.hypot(px / rx, py / ry) < .8
    r = 0; yy = -ry
    while yy < ry:
        xx = -rx + (.27 if r % 2 else 0)
        while xx < rx:
            if inside(xx, yy) and rng.random() > .05: a.b((.5, .2, .06), (x + xx, y + yy, -.035 - rng.uniform(0, .02)), S('red', base=rng.uniform(.16, .3), up=.06, jit=.02), 0)
            xx += .55
        yy += .25; r += 1
    m = len(pts)
    for k in range(m):                                                       # the broken edge: thin flakes in the wall's green, grey plaster core, bits lifting
        (x0, y0), (x1, y1) = pts[k], pts[(k + 1) % m]; L = math.hypot(x1 - x0, y1 - y0); an = math.degrees(math.atan2(y1 - y0, x1 - x0)); q = rng.randint(2, 3)
        for j in range(q):
            t = (j + .5) / q; cx, cy = x + x0 + (x1 - x0) * t, y + y0 + (y1 - y0) * t
            a.b((L / q + .03, rng.uniform(.06, .13), .07), (cx, cy, -.036), CN(rng.uniform(.5, .62), k), 0, (0, 0, an + rng.uniform(-12, 12)))
            if rng.random() < .55: o = 1 + .1 / max(rx, ry); a.b((L / q * rng.uniform(.7, 1.1), rng.uniform(.14, .3), .03), (x + (cx - x) * o, y + (cy - y) * o, -.055), WALLG(rng.uniform(.6, .72), k), 0, (rng.uniform(-9, 9), rng.uniform(-9, 9), an + rng.uniform(-20, 20)))
    for k in range(3):                                                       # cracks running off it
        t = rng.uniform(0, 6.28); px, py = math.cos(t) * rx * .95, math.sin(t) * ry * .95
        for j in range(5):
            t += rng.uniform(-.6, .6); qx, qy = px + math.cos(t) * .3, py + math.sin(t) * .24
            a.b((math.hypot(qx - px, qy - py) + .02, .035 - j * .005, .008), (x + (px + qx) / 2, y + (py + qy) / 2, -.006), CN(.12), 0, (0, 0, math.degrees(math.atan2(qy - py, qx - px)))); px, py = qx, qy


def pier(a, x, w=.8, d=.3, top=H):
    a.b((w, top, d), (x, top / 2, -d / 2), CN(.5, 1), .04)
    a.b((w + .18, .62, d + .12), (x, .31, -d / 2 - .04), WD(.3), .03); a.b((w + .12, .22, d + .1), (x, RAIL + .02, -d / 2 - .04), WD(.48), .03)
    a.b((w + .12, .12, d + .08), (x, 9.55, -d / 2 - .03), CN(.62), .03); a.b((w + .22, .3, d + .16), (x, top - .62, -d / 2 - .06), CN(.6), .04)
    a.b((w - .34, 5.4, .04), (x, 6.35, -d - .01), CN(.4), .015)


def spawn_walls():
    P = Prop('SpawnDressWalls'); rng = random.Random(21)
    for side in 'NSWE':
        a = Wall(P, side)
        for s0, s1 in FREE[side]: boards(a, *a.span(s0, s1), RAIL, rng)
        for s0, s1, sill in SILL[side]: boards(a, *a.span(s0, s1), sill - .2, rng, True)
        for x in PIER[side]: pier(a, a.u(x))
        ends = (-24.5, 24.5) if side in 'NS' else (8.5, 47.5); u0, u1 = a.span(*ends)                     # cornice: three steps right round the room
        for y, h, d in ((H - .14, .28, .46), (H - .36, .18, .32), (H - .52, .14, .2)): a.b((u1 - u0, h, d), ((u0 + u1) / 2, y, -d / 2), CR(.5 + d * .3), .025)
    for side, x, y, rx, ry, sd in (('W', 34.2, 8.1, 1.4, .62, 9), ('S', 9.6, 8.2, 1.5, .8, 6), ('W', 11.2, 8.2, 1.3, .8, 3), ('N', -22.1, 9.0, 1.2, .6, 8), ('S', -21.2, 6.6, 1.7, 1.3, 12), ('E', 43.4, 7.8, 1.6, 1.0, 15)):
        a = Wall(P, side); broken(a, a.u(x), y, rx, ry, sd)
    return P


def conduit(a, pts, r=.06, sh=None):
    a.t(pts, r, sh or ST(.6), 7)


def jbox(a, x, y, w=.5, h=.5, d=.24, sh=None):
    a.b((w, h, d), (x, y, -d / 2), sh or ST(.5), .03); a.b((w - .06, h - .06, .03), (x, y, -d - .01), sh or ST(.62), .01)
    det.bolts(a, [(x + i * (w / 2 - .08), y + j * (h / 2 - .08), -d - .025) for i in (-1, 1) for j in (-1, 1)], None, .025)


def outlet(a, x, y, switch=False):
    a.b((.36, .52, .03), (x, y, -.13), CR(.8), .012)
    if switch: a.b((.09, .2, .07), (x, y + .02, -.16), CR(.6), .01, (18, 0, 0))
    else:
        for k in (-1, 1): a.c(.1, .015, (x, y + k * .12, -.145), CR(.6), 10, FWD); [a.b((.018, .07, .01), (x + e * .035, y + k * .12, -.163), RB(.15), 0) for e in (-1, 1)]


def grille(a, x, y, w, h):
    a.b((w, h, .06), (x, y, -.03), ST(.46), .02); a.b((w - .2, h - .2, .02), (x, y, -.065), RB(.1), 0)
    n = int((h - .2) / .13)
    for k in range(n): a.b((w - .2, .09, .02), (x, y - (h - .2) / 2 + (k + .5) * (h - .2) / n, -.09), ST(.6), 0, (35, 0, 0))
    det.bolts(a, [(x + i * (w / 2 - .06), y + j * (h / 2 - .06), -.06) for i in (-1, 1) for j in (-1, 1)], None, .022)


def enamel(a, x, y, w, h, sh, seed=3):
    """a pressed enamel advert plate: rolled edge, screws, enamel knocked off to rust at the corners (text in Build/SpawnDress)"""
    a.b((w, h, .07), (x, y, -.06), sh, .03); a.b((w - .2, h - .2, .02), (x, y, -.1), CR(.82), 0); a.b((w - .3, h - .3, .02), (x, y, -.112), sh, 0)
    det.bolts(a, [(x + i * (w / 2 - .1), y + j * (h / 2 - .1), -.1) for i in (-1, 1) for j in (-1, 1)], None, .03); det.chips(a, w, h, x, y, -.124, seed, 11, size=.13); [det.run(a, x + e * (w / 2 - .12), y - h / 2 + .06, -.01, .7, .08, seed + e) for e in (-1, 1)]


def clips(a, xs, y, d=.1):
    for x in xs: a.b((.1, .22, d), (x, y, -d / 2), ST(.4), .01)


def spawn_services():
    """the runs over the rail: steel conduit, two water pipes, boxes, switches, the fuse panel left open, vents"""
    P = Prop('SpawnDressServices')
    a = Wall(P, 'W')
    for y, r, sh in ((9.05, .075, ST(.62)), (8.8, .05, S('red', base=.22, up=.1, jit=0))): conduit(a, [(24.2, y, -.42), (29, y, -.42), (34, y, -.42), (38.5, y, -.42)], r, sh)
    clips(a, (25.6, 27.6, 30.4, 32.6, 34.8, 37), 8.95, .5)
    a.t([(36.85, 9.05, -.42), (36.85, 8.9, -.3), (36.85, 7.4, -.16)], .06, ST(.6), 7)
    a.b((1.5, 2.2, .3), (36.85, 6.2, -.15), ST(.46), .04); a.b((1.26, 1.96, .03), (36.85, 6.2, -.3), RB(.14), 0)        # fuse panel, its door hanging open
    for k in range(5):
        for e in (-1, 1): a.b((.4, .2, .14), (36.85 + e * .28, 6.85 - k * .3, -.36), BLK(.36), .015); a.b((.1, .08, .08), (36.85 + e * (.16 if k != 2 else .38), 6.85 - k * .3, -.45), CR(.8) if (k + e) % 3 else RE(.5), .01)
    a.b((1.46, 2.16, .05), (37.6, 6.2, -.92), ST(.56), .02, (0, 64, 0)); a.t([(36.55, 5.35, -.3), (36.45, 5.0, -.5), (36.75, 4.5, -.42), (36.65, 4.1, -.6)], .025, RE(.4), 5); a.t([(36.95, 5.35, -.3), (37.15, 4.9, -.55), (37.05, 4.5, -.6)], .025, YE(.5), 5)
    outlet(a, 24.72, 4.9, True); outlet(a, 33.8, 1.2); grille(a, 12.2, 1.6, 1.8, 1.1)
    a = Wall(P, 'E')
    conduit(a, [(a.u(25.2), 9.2, -.12), (a.u(29), 9.2, -.12), (a.u(32), 9.2, -.12)]); conduit(a, [(a.u(10), 9.2, -.12), (a.u(12), 9.2, -.12), (a.u(14), 9.2, -.12)])
    jbox(a, a.u(9.9), 9.2); conduit(a, [(a.u(9.9), 8.9, -.12), (a.u(9.9), 7, -.12), (a.u(9.9), 5.4, -.12)]); outlet(a, a.u(9.9), 5.1); enamel(a, a.u(12.2), 7.5, 3.0, 1.5, RE(.42)); outlet(a, a.u(14.9), 5); outlet(a, a.u(41.4), 5.9, True)
    grille(a, a.u(42.2), 9.1, 2.2, 1.0); clips(a, [a.u(z) for z in (10.6, 13.2, 26.4, 28.2, 30.6)], 9.2, .17)
    a = Wall(P, 'S')
    conduit(a, [(6.6, 10.1, -.12), (6.6, 7.2, -.12), (6.6, 4.3, -.12)]); outlet(a, 6.6, 4.1, True); jbox(a, 11.7, 9.2, .7, .5)
    # a wall extinguisher on its bracket beside the back door
    a.b((.5, 1.5, .04), (11.6, 5.2, -.03), CR(.8), .01); a.add(at(lathe([(0, 0), (.2, .01), (.22, .06), (.22, 1.0), (.17, 1.14), (.07, 1.2), (.07, 1.28), (0, 1.28)], 14), (11.6, 4.5, -.28)), RE(.5), True)
    a.b((.5, .07, .3), (11.6, 4.9, -.16), ST(.4), .01); a.b((.3, .07, .1), (11.6, 5.86, -.32), ST(.6), .01, (0, 30, 12)); a.t([(11.68, 5.78, -.3), (11.95, 5.6, -.34), (11.94, 5.0, -.36), (11.9, 4.7, -.36)], .035, BLK(.2), 6)
    a.b((.28, .34, .01), (11.6, 5.1, -.505), CR(.85), 0)
    a = Wall(P, 'N')
    for x in (-4.6, 4.6): jbox(a, a.u(x), 5.4, .6, .8, .26)
    for x in (-4.6, 4.6): conduit(a, [(a.u(x), 5.8, -.12), (a.u(x), 8, -.12), (a.u(x), 10.2, -.12)])
    return P


# ------------------------------------------------------------------ against the walls
def jug(a, x, y, z, sh, yaw=0):
    """a moulded oil jug: shoulders, side grip, cap, label"""
    s = det.Sub(a, x, y, z, yaw)
    s.b((.42, .56, .24), (0, .28, 0), sh, .05); s.b((.3, .14, .2), (-.04, .62, 0), sh, .04); s.c(.07, .1, (.1, .66, 0), BLK(.5), 8)
    s.t([(-.18, .6, 0), (-.16, .8, 0), (.02, .8, 0), (.06, .68, 0)], .035, sh, 5); s.b((.3, .3, .012), (0, .27, -.124), CR(.86), 0); s.b((.3, .07, .014), (0, .32, -.126), RE(.5), 0)


def tyre(a, x, y, z, r=1.05, rot=(0, 0, 0)):
    """tread blocks, sidewall step, a bare steel rim"""
    s = det.Sub(a, x, y, z, *[rot[i] for i in (1, 0, 2)]); w = .62
    s.add(at(lathe([(r * .58, .06), (r * .64, 0), (r * .86, 0), (r * .96, .08), (r * .97, w - .08), (r * .86, w), (r * .64, w), (r * .58, w - .06)], 24), (0, 0, 0)), BLK(.34), True)
    for k in range(24):
        t = k * math.tau / 24
        for e in (0, 1): s.b((.16, .24, .07), (math.cos(t + e * .13) * r * .985, .16 + e * .3, math.sin(t + e * .13) * r * .985), BLK(.26), 0, (0, 90 - math.degrees(t + e * .13), 0))


def spawn_auto():
    """east wall z 25.5..31.7: the motor counter: pegboard full of belts, hoses and blades, oil on the shelves, tyres"""
    P = Prop('SpawnDressAuto'); a = Wall(P, 'E'); rng = random.Random(5); c = a.u(28.5); L = 6.0
    # base cabinet with sliding doors, one pulled off its track
    a.b((L, .3, 1.35), (c, .15, -.8), BLK(.22), .02); a.b((L, 2.3, 1.5), (c, 1.45, -.85), ST(.44), .03); a.b((L + .16, .14, 1.72), (c, 2.67, -.88), WD(.46), .03); a.b((L + .18, .06, 1.75), (c, 2.67, -.885), ST(.7), .01)
    for k in range(3):
        x = c - 2 + k * 2
        if k == 1: a.b((1.8, 1.96, .04), (x, 1.45, -1.6), RB(.1), 0); a.b((1.7, .05, .9), (x, 1.35, -1.2), ST(.5), 0); [jug(a, x - .55 + j * .52, .55, -1.35, (BL(.4), YE(.5), RE(.4))[j], rng.uniform(-14, 14)) for j in range(3)]
        else: a.b((1.86, 2.02, .07), (x, 1.45, -1.62), S('blue', base=.36, up=.1, jit=.02), .03); a.b((1.5, 1.66, .03), (x, 1.45, -1.665), S('blue', base=.44, up=.1, jit=.02), .02); a.b((.1, .5, .07), (x + .7 * (1 if k else -1), 1.6, -1.7), ST(.75), .02); det.chips(a, 1.86, 2.0, x, 1.45, -1.69, k + 4, 10, size=.09)
    # pegboard in a frame
    y0, y1 = 2.8, 6.9
    a.b((L, y1 - y0, .08), (c, (y0 + y1) / 2, -.22), S('laminate', base=.5, up=.1, jit=.02), .01)
    for k in range(int(L / .5) - 1):
        for j in range(int((y1 - y0) / .5) - 1): a.c(.03, .006, (c - L / 2 + .5 + k * .5, y0 + .5 + j * .5, -.262), RB(.1), 5, FWD)
    for e in (-1, 1): a.b((.16, y1 - y0 + .1, .24), (c + e * L / 2, (y0 + y1) / 2, -.2), ST(.5), .02)
    a.b((L + .3, .16, .3), (c, y1 + .05, -.22), ST(.5), .02)
    a.b((L + .3, 1.0, .34), (c, y1 + .66, -.24), S('blue', base=.34, up=.08, jit=.02), .04); a.b((L + .1, .07, .05), (c, y1 + .26, -.43), CR(.8), 0); a.b((L + .1, .07, .05), (c, y1 + 1.06, -.43), CR(.8), 0)     # header
    # shelf with oil, tins, spray cans
    a.b((L - .2, .06, .72), (c, 4.1, -.6), ST(.62), .01); a.b((L - .2, .16, .03), (c, 4.12, -.97), S('blue', base=.4, up=0, jit=0), 0)
    for e in (-2.4, 0, 2.4): a.add(at(prism_x([(-.24, 4.07), (-.9, 4.07), (-.24, 3.6)], -.02, .02), (c + e, 0, 0)), ST(.4))
    x = c - 2.7
    while x < c + 2.7:
        r = rng.random()
        if r < .38: jug(a, x, 4.13, -.62, (BL(.42), YE(.55), RE(.42), GRN(.4))[rng.randrange(4)], rng.uniform(-12, 12)); x += .5
        elif r < .7: det.tin(a, x, 4.13, -.6, .16, .44, (RE(.45), YE(.6), BL(.45))[rng.randrange(3)], rng.uniform(0, 360), int(x * 9)); x += .38
        else: x += .6
    # hung goods: fan belts, hoses, wiper blades, jump leads, a steering-wheel cover
    for k, (u, r) in enumerate(((-2.4, .5), (-1.9, .42), (-1.4, .55))): a.add(at(lathe([(r - .05, 0), (r, 0), (r, .05), (r - .05, .05)], 18), (c + u, 6.0 - r * .6, -.34 - k * .05), (-90, 0, 0)), BLK(.28), True); a.c(.025, .3, (c + u, 6.0 + r * .36, -.26), ST(.75), 5, FWD)
    for k in range(6): a.b((.06, 1.5, .05), (c - .5 + k * .16, 5.7, -.32), BLK(.25), 0, (0, 0, rng.uniform(-1.5, 1.5))); a.b((.1, .34, .03), (c - .5 + k * .16, 6.3, -.35), (YE(.6), CR(.8))[k % 2], 0)
    for k in range(3): a.add(at(ring_tube(V(0, 0, 0), .36, .05, 14, 5, 'Z'), (c + 1.0, 5.75 - k * .03, -.33 - k * .09)), (RE(.45), BLK(.3), RE(.45))[k], True)
    for k in range(4): a.b((.42, .62, .05), (c + 1.75 + (k % 2) * .5, 6.2 - (k // 2) * .8, -.3), CR(.82), .01); a.b((.34, .34, .07), (c + 1.75 + (k % 2) * .5, 6.12 - (k // 2) * .8, -.33), (GRN(.5), YE(.55), RE(.45), BL(.5))[k], .02)
    # on the counter: a battery, a funnel, rag, an open box of plugs
    a.b((.95, .62, .6), (c - 2.2, 3.05, -1.0), BLK(.3), .03); a.b((.97, .1, .62), (c - 2.2, 3.36, -1.0), RE(.4), .02); [a.c(.07, .12, (c - 2.2 + e * .32, 3.4, -1.0), ST(.75), 8) for e in (-1, 1)]
    a.add(at(lathe([(.04, 0), (.05, .3), (.28, .6), (.3, .6), (.07, .28), (.06, 0)], 14), (c - 1.2, 2.74, -1.1)), RE(.5), True)
    det.carton(a, c + .4, 2.74, -1.0, .9, .4, .7, 12, 3, True); det.toolbox(a, c + 2.0, 2.74, -1.0, -8)
    for k in range(3): det.tin(a, c - .5 + k * .3, 2.74, -1.3 + (k % 2) * .25, .13, .34, (BL(.5), RE(.45), BL(.5))[k], 40 * k, k)
    return P


def vending(a, x):
    """a 60s bottle vendor: rounded cabinet, recessed glass column of bottles, coin gear, kick plate torn loose"""
    w, h, d = 2.4, 6.5, 2.0; f = -d
    a.b((w, h - .3, d - .1), (x, .3 + (h - .3) / 2, -d / 2), S('blue', base=.42, up=.1, jit=.01), .16); a.b((w - .2, .34, d - .4), (x, .17, -d / 2 + .1), BLK(.2), .02)
    a.b((w + .04, .12, d), (x, 2.2, -d / 2 - .02), ST(.75), .03); a.b((w + .04, .12, d), (x, 5.1, -d / 2 - .02), ST(.75), .03)
    a.b((w - .16, 1.1, .12), (x, 5.72, f - .02), CR(.82), .05); a.b((w - .5, .12, .05), (x, 5.35, f - .1), RE(.5), 0)
    a.b((.8, 2.6, .04), (x - .62, 3.65, f + .02), RB(.1), 0)                                                  # the bottle column
    for k in range(7):
        a.b((.74, .05, .2), (x - .62, 2.5 + k * .36, f - .02), ST(.6), 0)
        if k not in (1, 4): a.c(.1, .16, (x - .62, 2.68 + k * .36, f), (GRN(.4), S('laminate', base=.3, up=.1, jit=0))[k % 2], 10, FWD); a.c(.07, .04, (x - .62, 2.68 + k * .36, f - .15), ST(.8), 8, FWD)
    for e in (-1, 1): a.b((.1, 2.7, .16), (x - .62 + e * .44, 3.65, f - .05), ST(.78), .02)
    a.b((.09, 2.5, .2), (x - .12, 3.65, f - .12), ST(.7), .03); a.b((.84, 1.6, .1), (x + .62, 4.0, f - .03), ST(.66), .03); a.b((.5, .05, .03), (x + .62, 4.5, f - .09), BLK(.1), 0); a.c(.12, .1, (x + .62, 4.15, f - .08), ST(.8), 12, FWD); a.b((.4, .3, .06), (x + .62, 3.5, f - .09), BLK(.12), .02)
    a.b((1.9, .5, .16), (x, 1.5, f - .02), ST(.5), .03); a.b((1.7, .34, .06), (x, 1.5, f - .1), BLK(.1), 0); a.b((2.1, .7, .04), (x + .06, .75, f - .16), ST(.62), .01, (9, 0, 3))
    det.chips(a, w - .1, h - .5, x, h / 2 + .1, f - .051, 8, 16, size=.14); [det.run(a, x + q, 2.14, f - .052, .9, .1, i) for i, q in enumerate((-1, -.2, .9))]


def soda_crate(a, x, y, z, yaw=0, seed=0, full=True):
    """a wooden bottle case: slatted sides, hand holes, dividers, the bottles left in it"""
    s = det.Sub(a, x, y, z, yaw); rng = random.Random(seed); col = (RE(.36), YE(.45), GRN(.36))[seed % 3]
    s.b((1.5, .06, 1.0), (0, .03, 0), WD(.36), 0)
    for e in (-1, 1):
        s.b((1.5, .26, .06), (0, .18, e * .47), col, .012); s.b((1.5, .18, .06), (0, .47, e * .47), col, .012); s.b((.06, .56, .9), (e * .72, .29, 0), WD(.5, seed), .012); s.b((.02, .11, .34), (e * .755, .44, 0), RB(.1), 0)
    for k in (-1, 0, 1): s.b((.025, .3, .88), (k * .36, .2, 0), WD(.6), 0)
    s.b((1.38, .3, .025), (0, .2, 0), WD(.58), 0)
    if full:
        for i in range(4):
            for j in (-1, 1):
                if rng.random() < .62: det.bottle(s, -.54 + i * .36, .06, j * .23, rng.randrange(2))


def spawn_corners():
    P = Prop('SpawnDressCorners'); rng = random.Random(31)
    vending(Wall(P, 'W'), 10.0)
    a = Wall(P, 'S')                                                        # SW corner: bottle cases stacked by the drinks fridge, mop and bucket
    for k, (x, y, yaw) in enumerate(((-21.6, 0, 3), (-21.5, .58, -5), (-21.65, 1.16, 2), (-21.55, 1.74, 9), (-19.6, 0, -4), (-19.5, .58, 6))): soda_crate(a, x, y, -.95, yaw, k + 2, k in (3, 5))
    det.carton(a, -19.6, 1.17, -.95, 1.2, .8, .9, -8, 5, True)
    a.add(at(lathe([(0, 0), (.42, 0), (.5, .08), (.58, .95), (.62, .98), (.62, 1.02), (.54, 1.0), (.46, .12), (0, .12)], 16), (-23.5, .12, -1.0)), YE(.5), True); a.add(at(cyl(.5, .02, 14), (-23.5, .75, -1.0)), S('dirt', base=.2, up=0, jit=0), True)
    for e in (-1, 1): a.c(.09, .1, (-23.5 + e * .32, 0, -1.3), BLK(.2), 8)
    a.b((.7, .3, .4), (-23.5, 1.12, -.8), ST(.5), .03); a.t([(-23.4, .6, -1.0), (-23.65, 3.2, -.6), (-23.9, 5.9, -.25)], .05, WD(.6), 7)
    for k in range(9): t = k * .7; a.t([(-23.4, .95, -1.0), (-23.4 + math.cos(t) * .2, .8, -1.0 + math.sin(t) * .2), (-23.4 + math.cos(t) * .28, .5, -1.0 + math.sin(t) * .26)], .035, CR(.5, k), 5)
    a = Wall(P, 'N')                                                        # NE corner: the delivery nobody unpacked, on its pallet
    c = a.u(22.2); det.pallet(a, c, 4.0)
    det.crate(a, c - 1.15, .3, -1.15, 1.5, 1.3, 1.5, 2, 3); det.carton(a, c + .4, .3, -1.1, 1.3, 1.1, 1.3, -4, 8); det.carton(a, c + .45, 1.42, -1.1, 1.1, .8, 1.0, 9, 9); det.carton(a, c - 1.1, 1.72, -1.1, 1.3, .9, 1.1, -7, 11, True); det.carton(a, c + 1.5, .3, -.9, .8, .7, 1.0, 4, 12)
    a = Wall(P, 'E')                                                        # the swing bin under the flyers, overfull
    x = a.u(12.4); a.add(at(lathe([(0, 0), (.62, 0), (.66, .06), (.74, 2.3), (.78, 2.34), (.78, 2.42), (.7, 2.42), (.6, .1), (0, .1)], 18), (x, .05, -1.0)), ST(.5), True)
    for yy in (.7, 1.4): a.add(at(ring_tube(V(0, 0, 0), .68 + yy * .035, .03, 18, 5, 'Y'), (x, yy, -1.0)), ST(.36), True)
    for k in range(9): t = k * 2.4; a.add(at(sphere(rng.uniform(.18, .3), 7, 5), (x + math.cos(t) * .36, 2.4 + (k % 3) * .1, -1.0 + math.sin(t) * .36), (k * 40, k * 70, 0)), (CR(.75), S('laminate', base=.5, up=.1, jit=.05), RE(.4))[k % 3])
    a = Wall(P, 'W')                                                        # west wall: notice board over a bench, the pay phone
    x = 32.35; a.b((3.2, 2.6, .1), (x, 5.9, -.05), S('laminate', base=.44, up=.05, jit=.03), 0)
    for e in (-1, 1): a.b((.16, 2.84, .2), (x + e * 1.64, 5.9, -.1), WD(.5), .025); a.b((3.44, .16, .2), (x, 5.9 + e * 1.36, -.1), WD(.5), .025)
    for k in range(13):
        u, v, w, h = -1.24 + (k % 5) * .62 + rng.uniform(-.1, .1), .85 - (k // 5) * .85 + rng.uniform(-.12, .12), rng.uniform(.4, .62), rng.uniform(.5, .74)
        s = det.Sub(a, x + u, 5.9 + v, -.115 - k * .004, 0, 0, rng.uniform(-9, 9)); s.b((w, h, .008), (0, 0, 0), (CR(.88), CR(.74), YE(.8), S('blue', base=.75, up=0, jit=0))[k % 4], 0)
        if k % 3 == 0: s.b((w * .7, h * .42, .006), (0, h * .16, -.006), (ST(.4), GRN(.4), RE(.4))[k % 3], 0)
        for j in range(3): s.b((w * (.74 - .16 * (j == 2)), .03, .006), (-.02, -h * .1 - j * .09, -.006), RB(.4), 0)
        s.c(.03, .03, (0, h * .42, -.004), (RE(.5), YE(.6), BL(.5))[k % 3], 6, FWD)
    for k in range(4): a.b((3.5, .08, .2), (x, 1.5, -.22 - k * .235), WD(.42 + k * .05, k), .02, (0, rng.uniform(-.3, .3), 0))
    for e in (-1, 1): a.b((.12, 1.4, .12), (x + e * 1.6, .76, -.9), ST(.32), .015); a.b((.12, .12, .9), (x + e * 1.6, 1.4, -.5), ST(.32), .015); a.t([(x + e * 1.6, .5, -.85), (x + e * 1.6, 1.1, -.5), (x + e * 1.6, 1.4, -.2)], .04, ST(.32), 5)
    det.carton(a, x + 1.1, 1.55, -.55, .8, .5, .7, 10, 21, True); det.papers(a, x - .6, 1.55, -.55, 4, 6, .25)
    x = 35.1; a.b((1.3, 2.5, .12), (x, 5.2, -.06), ST(.4), .03); a.b((1.0, 1.7, .5), (x, 5.25, -.34), BLK(.34), .06); a.b((.86, .62, .04), (x, 5.72, -.6), ST(.72), .02)
    for k in range(12): a.b((.13, .09, .05), (x - .17 + (k % 3) * .17, 5.36 - (k // 3) * .13, -.61), ST(.76), .01)
    a.b((.3, .05, .03), (x + .24, 5.84, -.63), BLK(.1), 0); a.b((.4, .24, .05), (x + .1, 4.62, -.6), ST(.5), .015)
    a.b((.16, .84, .2), (x - .66, 5.4, -.46), BLK(.26), .05, (0, 0, 3)); [a.c(.13, .16, (x - .66 + .02 * e, 5.4 + e * .34, -.5), BLK(.24), 10, FWD) for e in (-1, 1)]
    a.t([(x - .66, 4.95, -.46), (x - .7, 4.2, -.5), (x - .3, 3.8, -.52), (x, 4.2, -.5), (x, 4.45, -.4)], .03, ST(.7), 6)
    for e in (-1, 1): a.b((.06, 2.7, .95), (x + e * .86, 5.3, -.48), S('blue', base=.36, up=.05, jit=0), .02)
    a.b((1.78, .4, .98), (x, 6.8, -.49), S('blue', base=.36, up=.05, jit=0), .04); a.b((1.5, .06, .7), (x, 3.96, -.4), ST(.56), .015); a.b((.7, .16, .5), (x - .2, 4.07, -.4), CR(.6), .02, (0, 8, 0))
    return P


def radiator(a, x, w=4.6):
    n = int(w / .34)
    for k in range(n):
        u = x - w / 2 + (k + .5) * w / n
        for z in (-.36, -.62): a.t([(u, .42, z), (u, 1.1, z), (u, 1.78, z)], .075, ST(.62), 6)
        for y in (.38, 1.82): a.b((w / n - .05, .2, .46), (u, y, -.49), ST(.62), .05)
    for e in (-1, 1): a.b((.14, .34, .4), (x + e * (w / 2 - .5), .17, -.49), ST(.4), .02)
    a.t([(x + w / 2, .36, -.49), (x + w / 2 + .3, .36, -.49), (x + w / 2 + .36, .1, -.49)], .055, ST(.5), 7); a.add(at(ring_tube(V(0, 0, 0), .11, .03, 10, 5, 'Y'), (x + w / 2 + .18, .56, -.49)), RE(.45), True); a.c(.03, .2, (x + w / 2 + .18, .38, -.49), ST(.7), 6)
    for k in range(3): det.run(a, x - 1.4 + k * 1.3, .4, -.73, .3, .08, k)


def gumball(a, x, z, sh):
    a.add(at(lathe([(0, 0), (.36, 0), (.38, .06), (.1, .16), (.07, .24), (.07, 1.9), (.12, 1.96), (.3, 2.0), (.3, 2.06), (0, 2.06)], 14), (x, 0, z)), ST(.4), True)
    a.b((.56, .62, .5), (x, 2.36, z), sh, .05); a.b((.3, .16, .06), (x, 2.2, z - .27), ST(.75), .02); a.c(.09, .08, (x, 2.46, z - .25), ST(.78), 10, FWD); a.b((.18, .04, .04), (x, 2.46, z - .35), ST(.6), 0, (0, 0, 30))
    a.add(at(sphere(.33, 14, 10), (x, 2.98, z)), S('glass', base=.7, up=.1, jit=0), True)
    rng = random.Random(int(x * 10))
    for k in range(16): t = k * 2.4; r = .1 + .2 * (k % 3) / 2; a.add(at(sphere(.075, 6, 4), (x + math.cos(t) * r * 1.12, 2.78 + (k // 6) * .1, z + math.sin(t) * r * 1.12)), (RE(.5), YE(.65), BL(.5), GRN(.6), CR(.85))[k % 5], True)
    a.add(at(lathe([(.26, 0), (.27, .03), (.12, .12), (0, .13)], 14), (x, 3.22, z)), sh, True)


def spawn_front():
    """the shop front: a radiator and a magazine rack under the boarded panes, gum machines, postcards, baskets, the mats"""
    P = Prop('SpawnDressFront'); a = Wall(P, 'N'); rng = random.Random(77)
    radiator(a, a.u(-8))
    x = a.u(8); a.b((5.0, .16, 1.1), (x, .16, -.6), WD(.3), .02)
    for k in range(2):
        y, z = .5 + k * .8, -.95 + k * .36
        a.b((5.0, .05, .4), (x, y - .12, z), ST(.5), 0, (14, 0, 0)); a.b((5.0, .14, .03), (x, y, z - .2), ST(.6), 0)
        for j in range(9):
            if rng.random() < .25: continue
            u = x - 2.2 + j * .55; s = det.Sub(a, u, y + .36, z + .02, 0, 14, rng.uniform(-5, 5)); c = (RE(.45), BL(.5), YE(.6), GRN(.5), CR(.8))[rng.randrange(5)]
            s.b((.46, .68, .035), (0, 0, 0), c, 0); s.b((.4, .12, .01), (0, .24, -.02), CR(.88), 0); s.b((.28, .3, .01), (.02, -.06, -.02), (S('laminate', base=.6, up=0, jit=0), ST(.4))[j % 2], 0)
    for e in (-1, 1): a.add(at(prism_x([(-.1, .1), (-1.2, .1), (-1.2, .62), (-.1, 2.0)], -.04, .04), (x + e * 2.5, 0, 0)), ST(.42))
    for k, (u, sh) in enumerate(((11.35, RE(.45)), (12.05, YE(.5)))): gumball(a, a.u(u), -.75, sh)
    x = a.u(-11.75); a.add(at(lathe([(0, 0), (.5, 0), (.52, .05), (.08, .12), (.05, .2), (.05, 5.0), (.09, 5.04), (0, 5.12)], 14), (x, 0, -1.0)), ST(.5), True)        # postcard spinner
    for q in range(4):
        t = q * 90 + 24; s = det.Sub(a, x, 0, -1.0, t)
        for y in range(5):
            yy = 1.5 + y * .72; s.b((.5, .02, .12), (0, yy - .26, -.38), ST(.65), 0); s.b((.5, .1, .012), (0, yy - .2, -.44), ST(.65), 0)
            if rng.random() > .2: s.b((.42, .56, .02), (0, yy + .04, -.4), (CR(.85), S('blue', base=.6, up=0, jit=0), YE(.6), GRN(.6))[(q + y) % 4], 0, (8, 0, rng.uniform(-6, 6)))
    for k in range(4):                                                      # hand baskets stacked by the door
        s = det.Sub(a, a.u(5.55), .05 + k * .16, -3.0, 90 + rng.uniform(-4, 4)); w, d = 1.5, 1.0
        for e in (-1, 1):
            s.b((w, .07, .04), (0, .55, e * d / 2), BL(.45), 0); s.b((.04, .07, d), (e * w / 2, .55, 0), BL(.45), 0)
            if k == 3: [s.b((.035, .5, .03), (-.6 + j * .24, .28, e * d * .48), BL(.4), 0) for j in range(6)]; [s.b((.03, .5, .035), (e * w * .48, .28, -.32 + j * .21), BL(.4), 0) for j in range(4)]
        if k == 0: s.b((w - .1, .04, d - .1), (0, .02, 0), BL(.35), 0); [s.b((.04, .55, .04), (i * (w / 2 - .02), .28, j * (d / 2 - .02)), BL(.4), 0) for i in (-1, 1) for j in (-1, 1)]
        if k == 3: s.t([(-.5, .55, .48), (-.4, .9, .2), (.4, .9, .2), (.5, .55, .48)], .025, ST(.7), 5)
    W = At(P, 0, 0, 0, 0)                                                   # mats, flat on the tiles
    for mx, mz, w, d, yaw in ((0, 13.6, 5.2, 2.6, 1.5), (12.4, 19.6, 1.9, 5.0, -1)):
        s = det.Sub(W, mx, 0, mz, yaw); s.b((w, .07, d), (0, .075, 0), BLK(.22), .02); s.b((w - .3, .03, d - .3), (0, .115, 0), BLK(.34), 0)
        n = int((d if w > d else w) / .26)
        for k in range(n):
            if w > d: s.b((w - .5, .025, .09), (0, .135, -d / 2 + .3 + k * (d - .6) / (n - 1)), BLK(.26), 0)
            else: s.b((.09, .025, d - .5), (-w / 2 + .3 + k * (w - .6) / (n - 1), .135, 0), BLK(.26), 0)
    return P


def spawn_counter():
    """over the till: an open canopy frame on rods, so the counter reads as its own place (light falls through it)"""
    P = Prop('SpawnDressCounter'); a = At(P, 15.5, 0, 19.5, 0); y, w, d = 8.75, 4.6, 10.4
    for e in (-1, 1):
        a.b((.26, 1.0, d), (e * w / 2, y, 0), S('blue', base=.34, up=.08, jit=.01), .04); a.b((w - .2, 1.0, .26), (0, y, e * d / 2), S('blue', base=.34, up=.08, jit=.01), .04)
        for q in (-1, 1): a.b((.34, .1, d + .1), (e * w / 2, y + q * .5, 0), CR(.78), .03); a.b((w + .3, .1, .34), (0, y + q * .5, e * d / 2), CR(.78), .03)
        for q in (-1, 0, 1): a.c(.045, H - y - .4, (e * (w / 2 - .02), y + .5, q * (d / 2 - .5)), ST(.7), 7); a.c(.14, .05, (e * (w / 2 - .02), H - .06, q * (d / 2 - .5)), ST(.6), 10)
    for k in range(5): a.b((w - .2, .14, .14), (0, y + .3, -4 + k * 2), WD(.46, k), .015)
    for k in range(9): a.b((.06, .62, .05), (-w / 2 - .15, y, -4.4 + k * 1.1), CR(.7), 0)
    det.chips(At(P, 15.5 - w / 2 - .13, 0, 19.5, 90), d - .2, .9, 0, y, 0, 7, 22, size=.12)
    for k in range(3):                                                       # lamps under the rim
        z = -3 + k * 3; a.c(.02, .7, (0, y - .4, z), BLK(.2), 5); a.add(at(lathe([(.06, .42), (.12, .4), (.4, .06), (.42, 0), (.38, .02), (.1, .34)], 16), (0, y - .8, z)), GRN(.4), True); a.add(at(sphere(.13, 10, 7), (0, y - .68, z)), CR(.9), True)
    return P


def duct(a, pts, r):
    a.t(pts, r, ST(.6), 14)


def spawn_ceiling():
    """the air duct: a round main over the fridges with a square branch up the east aisle, straps, vents, cut wires"""
    P = Prop('SpawnDressCeiling'); a = At(P, 0, 0, 0, 0); y, z = 9.95, 46.2
    n = 16; x0, x1 = -23.8, 10.2
    a.add(at(lathe([(0, 0), (.62, 0), (.62, x1 - x0), (0, x1 - x0)], n), (x0, y, z), (0, 0, -90)), ST(.58), True)
    k = x0 + .6
    while k < x1: a.add(at(lathe([(.62, 0), (.67, .02), (.67, .1), (.62, .12)], n), (k, y, z), (0, 0, -90)), ST(.7), True); k += 1.7
    for x in (-20, -13, -6, 1, 7): a.b((.12, .9, .02), (x, 10.6, z - .64), ST(.45), 0); a.b((.12, .9, .02), (x, 10.6, z + .64), ST(.45), 0); a.add(at(lathe([(.63, 0), (.66, 0), (.66, .14), (.63, .14)], n), (x - .07, y, z), (0, 0, -90)), ST(.42), True)
    for x in (-21.6, -9.5, 4.2): a.b((1.5, .5, .5), (x, y - .05, z - .75), ST(.5), .03); a.b((1.3, .36, .03), (x, y - .05, z - 1.01), RB(.12), 0); [a.b((1.3, .05, .05), (x, y - .2 + j * .1, z - 1.03), ST(.66), 0) for j in range(4)]
    bx, z0, z1 = 9.4, 13.0, 45.7                                             # the branch
    a.b((1.5, .95, z1 - z0), (bx, 10.3, (z0 + z1) / 2), ST(.54), .04)
    k = z0 + .1
    while k < z1: a.b((1.64, 1.07, .1), (bx, 10.3, k), ST(.68), .015); k += 2.9
    for zz in (16, 23, 30, 37, 43): a.b((1.9, .1, .16), (bx, 9.72, zz), ST(.42), .01); [a.c(.03, 1.2, (bx + e * .9, 9.72, zz), ST(.7), 5) for e in (-1, 1)]
    for zz in (19.5, 33.5): a.b((1.1, .08, 1.1), (bx, 9.79, zz), CR(.6), .02); [a.b((.9, .03, .05), (bx, 9.74, zz - .4 + j * .16), BLK(.15), 0) for j in range(6)]
    a.b((1.1, .9, .06), (bx, 10.3, z0 - .04), RB(.12), 0); a.b((1.5, .9, .05), (bx + .3, 9.75, z0 - .5), ST(.5), 0, (58, 0, 12))          # the end plate hanging by a screw
    for k, (x, zz, l, sh) in enumerate(((-5.2, 27.2, 1.5, BLK(.2)), (-4.9, 27.5, 1.1, RE(.4)), (-5.4, 27.7, 1.8, BLK(.2)), (-12.6, 19.4, 1.2, BLK(.2)), (-12.3, 19.7, .9, YE(.5)))):
        a.t([(x, H, zz), (x + .1, H - l * .4, zz + .06), (x - .08, H - l * .8, zz), (x + .12, H - l, zz + .1)], .028, sh, 5)
    return P


def spawn_floor():
    """what people dropped on the way out, kept to the edges and round the gondolas"""
    P = Prop('SpawnDressFloor'); a = At(P, 0, .06, 0, 0); rng = random.Random(12)
    for k, (x, z) in enumerate(((-21.4, 27.6), (-20.6, 33.8), (6.8, 12.4), (-9.4, 13.2), (11.6, 26.2), (20.4, 33.0), (8.8, 43.6), (-12.8, 24.0))): det.papers(a, x, 0, z, 4, k + 50, .8)
    for k, (x, z) in enumerate(((-20.9, 30.4), (-13.0, 33.4), (4.6, 41.0), (12.0, 24.8), (20.6, 29.6), (-10.2, 22.6), (-21.8, 25.6))):
        s = det.Sub(a, x, .17, z, rng.uniform(0, 360), 90); det.tin(s, 0, 0, 0, .17, .4, (RE(.45), YE(.55), GRN(.45), BL(.45))[k % 4], 0, k)
    for k, (x, z) in enumerate(((5.8, 24.6), (-11.8, 39.6), (21.2, 26.0))): s = det.Sub(a, x, .14, z, k * 70, 90); det.bottle(s, 0, 0, 0, k)
    det.carton(a, -23.6, 0, 27.9, 1.0, .8, 1.3, 6, 60, True); det.carton(a, 11.9, 0, 46.7, 1.1, .6, .8, 8, 62)            # (against walls: a box in a lane gets walked through)
    for k in range(22):                                                      # plaster that came off the walls, at their feet
        x, z = ((24.0, 26 + rng.uniform(0, 5)) if k % 4 == 9 else (9.6 + rng.uniform(-1.6, 1.6), 46.9 - rng.uniform(0, .8))) if k % 2 else (-24 + rng.uniform(0, .9), 11 + rng.uniform(2.8, 4.4) if k % 4 else 29.6 + rng.uniform(0, .3))
        a.add(at(sphere(rng.uniform(.08, .22), 6, 4), (x, .05, z), (rng.uniform(0, 90), rng.uniform(0, 360), 0)), CR(rng.uniform(.55, .75), k))
    return P


OUT = [(-25.5, -19.45), (-12.55, -10.95), (-5.05, -4.12), (4.12, 5.05), (10.95, 12.55), (19.45, 25.5)]         # solid wall between the openings
UNDER = [(-19.45, -12.55, 2.6), (-10.95, -5.05, 2.1), (5.05, 10.95, 2.1), (12.55, 19.45, 2.6)]


def awning(a, x, w, seed):
    """a pressed-steel awning on brackets: striped pans, a scalloped lip, one pan gone"""
    rng = random.Random(seed); n = round(w / .62); pw = w / n; y, d, dr = 10.55, 1.75, .95; L = math.hypot(d, dr); tilt = math.degrees(math.atan2(dr, d)); gone = rng.randrange(1, n - 1)
    for k in range(n):
        u = x - w / 2 + (k + .5) * pw; sh = (CR(.66, k), S('teal', base=.34, up=.1, jit=.02, seed=k))[k % 2]
        if k == gone: continue
        sag = rng.uniform(-2, 2) if k != gone + 1 else -9
        a.b((pw - .02, .05, L), (u, y - dr / 2, -d / 2), sh, 0, (-tilt + sag * .3, 0, 0)); a.b((.06, .1, L), (u - pw / 2 + .02, y - dr / 2 + .05, -d / 2), sh, 0, (-tilt + sag * .3, 0, 0))
        a.b((pw - .03, .34, .04), (u, y - dr - .16, -d - .01), sh, 0, (sag, 0, 0))
    a.b((w + .1, .12, .16), (x, y + .04, -.1), ST(.5), .02); a.b((w + .06, .07, .07), (x, y - dr - .02, -d + .06), ST(.5), .01)
    for e in (-1, 0, 1): u = x + e * (w / 2 - .15); a.t([(u, y - dr, -d + .1), (u, y - dr - .02, -.05)], .035, ST(.45), 5); a.t([(u, y - dr, -d + .1), (u, y - .1, -.05)], .035, ST(.45), 5)


def gooseneck(a, x, y):
    a.c(.2, .06, (x, y, 0), ST(.4), 12, FWD); a.t([(x, y, -.05), (x, y + .35, -.5), (x, y + .42, -1.0), (x, y + .2, -1.35), (x, y, -1.4)], .05, ST(.4), 7)
    a.add(at(lathe([(.08, .5), (.16, .46), (.5, .1), (.56, 0), (.5, .03), (.12, .4)], 16), (x, y - .46, -1.4)), S('teal', base=.3, up=.1, jit=0), True); a.add(at(sphere(.15, 10, 7), (x, y - .3, -1.4)), CR(.92), True)


def spawn_outside():
    """the front, road side: block plinth, lap siding with boards off, piers, awnings, lamps, meters, the gas-bottle cage"""
    P = Prop('SpawnDressOutside'); a = Wall(P, 'O'); rng = random.Random(90)
    for x0, x1, top in [(p, q, 2.1) for p, q in OUT] + [(p, q, min(2.1, t - .5)) for p, q, t in UNDER]:
        n = round(top / .42); h = top / n; a.b((x1 - x0, top, .04), ((x0 + x1) / 2, top / 2, -.02), CN(.22), 0)
        for r in range(n):
            x = x0 - (.45 if r % 2 else 0)
            while x < x1:
                l, q = max(x, x0), min(x + .9, x1)
                if q - l > .12 and rng.random() > .02: a.b((q - l - .05, h - .05, .16), ((l + q) / 2, (r + .5) * h, -.08 - rng.uniform(0, .025)), S('red', base=rng.uniform(.14, .26), up=.06, jit=.02), 0)
                x += .9
        a.b((x1 - x0, .14, .34), ((x0 + x1) / 2, top + .06, -.17), CN(.6), .03)
    def siding(x0, x1, y0, y1):
        n = round((y1 - y0) / .46); h = (y1 - y0) / n
        a.b((x1 - x0, y1 - y0, .015), ((x0 + x1) / 2, (y0 + y1) / 2, -.008), WD(.1), 0)
        for r in range(n):
            x = x0
            while x < x1 - .02:
                q = min(x1, x + rng.uniform(3.4, 6.2)); q = x1 if x1 - q < 1 else q
                if rng.random() > .05: a.b((q - x - .03, .05, .05), ((x + q) / 2, y0 + r * h - .012, -.03), WD(.1), 0); a.b((q - x - .03, h + .02, .04), ((x + q) / 2, y0 + (r + .5) * h, -.062), CR(rng.uniform(.4, .5), r * 7 + int(x)), 0, (-11, 0, rng.uniform(-.2, .2) if q - x < 5 else 0))
                x = q
    for x0, x1 in OUT: siding(x0, x1, 2.25, 9.3)
    siding(-25.5, 25.5, 9.3, 12.4)
    for x in (-25.1, -11.75, 11.75, 25.1):
        a.b((.9, 12.4, .3), (x, 6.2, -.15), CR(.62), .04); a.b((1.1, 2.3, .44), (x, 1.15, -.22), CN(.5), .05); a.b((1.06, .3, .42), (x, 12.1, -.21), CR(.7), .04); a.b((.5, 8.6, .04), (x, 7, -.31), CR(.5), .01)
    a.b((51, .3, .3), (0, 9.34, -.15), WD(.34), .03); a.b((51.2, .26, .42), (0, 12.42, -.2), CR(.6), .03)
    for k, x in enumerate((-16, -8, 8, 16)): awning(a, x, 6.6 if abs(x) > 10 else 5.8, k + 2)
    for x in (-22.4, 0, 22.4): gooseneck(a, x, 10.9)
    for x in (-11.75, 11.75):                                                # downpipes
        a.t([(x + .62, 12.3, -.2), (x + .62, 8, -.2), (x + .62, 2.6, -.2), (x + .62, .5, -.34), (x + .62, .2, -.7)], .13, ST(.46), 9); [a.b((.4, .1, .4), (x + .62, y, -.2), ST(.36), .01) for y in (3.4, 6.6, 9.9)]
    # right: meters and the condenser
    for x in (21.4, 22.3): a.b((.7, .9, .3), (x, 4.3, -.2), ST(.5), .05); a.c(.3, .16, (x, 4.45, -.35), CR(.8), 14, FWD); a.c(.33, .08, (x, 4.45, -.33), ST(.7), 14, FWD); a.b((.22, .05, .02), (x, 4.5, -.52), BLK(.2), 0)
    a.b((2.4, .12, .2), (21.85, 3.7, -.14), ST(.4), .02); conduit(a, [(21.4, 3.8, -.2), (21.4, 2.6, -.3), (21.4, .1, -.4)], .07); conduit(a, [(22.3, 3.8, -.2), (22.3, 2.6, -.3), (22.3, .1, -.4)], .07); conduit(a, [(21.85, 4.8, -.18), (21.85, 5.5, -.18), (21.85, 6.2, -.18)], .06)
    a.b((2.5, 2.4, 1.2), (23.2, 1.5, -1.0), ST(.6), .06); a.b((2.6, .12, 1.3), (23.2, 2.74, -1.0), ST(.7), .03); a.c(.98, .03, (23.05, 1.5, -1.6), BLK(.14), 22, FWD)
    for r in (.95, .72, .48, .25): a.add(at(ring_tube(V(0, 0, 0), r, .022, 22, 4, 'Z'), (23.05, 1.5, -1.66)), ST(.72), True)
    for k in range(4): a.b((1.9, .04, .03), (23.05, 1.5, -1.68), ST(.72), 0, (0, 0, k * 45)); a.b((.75, .3, .02), (23.05 + math.cos(k * 1.57) * .42, 1.5 + math.sin(k * 1.57) * .42, -1.635), ST(.4), 0, (0, 0, 90 * k + 20))
    for e in (-1, 1): a.b((.3, .3, 1.3), (23.2 + e * .9, .15, -1.0), CN(.5), .03)
    det.chips(a, 2.4, 2.3, 23.2, 1.5, -1.606, 3, 12, size=.12)
    # left: the gas-bottle cage
    x, w, h, d = -22.4, 4.0, 3.7, 1.5
    for e in (-1, 1):
        for z in (-.15, -d - .1): a.b((.12, h, .12), (x + e * w / 2, h / 2, z), S('blue', base=.4, up=.1, jit=0), .015)
    for y in (.2, h / 2, h): a.b((w + .12, .1, .1), (x, y, -d - .1), S('blue', base=.4, up=.1, jit=0), .015); [a.b((.1, .1, d), (x + e * w / 2, y, -d / 2 - .1), S('blue', base=.4, up=.1, jit=0), .015) for e in (-1, 1)]
    a.b((w + .3, .08, d + .3), (x, h + .08, -d / 2 - .1), ST(.5), 0, (-3, 0, 0)); a.b((w, .06, d), (x, .24, -d / 2 - .1), ST(.4), 0); a.b((w, .05, d), (x, h / 2, -d / 2 - .1), ST(.4), 0)
    for k in range(17): a.b((.025, h - .2, .025), (x - w / 2 + .2 + k * (w - .4) / 16, h / 2 + .1, -d - .12), ST(.66), 0)
    for k in range(9): a.b((w - .1, .025, .025), (x, .5 + k * .36, -d - .14), ST(.66), 0)
    for yy, row in ((.27, (0, 1, 3)), (h / 2 + .03, (1, 2))):
        for k in row:
            u = x - 1.45 + k * .97
            a.add(at(lathe([(.3, 0), (.32, .08), (.4, .14), (.42, .3), (.42, .86), (.36, 1.04), (.2, 1.12), (0, 1.14)], 14), (u, yy, -d / 2 - .1)), (CR(.75), RE(.4))[(k + (yy > 1)) % 2], True); a.add(at(ring_tube(V(0, 0, 0), .24, .035, 12, 5, 'Y'), (u, yy + 1.3, -d / 2 - .1)), ST(.6), True)
            for q in (0, 2.1, 4.2): a.c(.03, .2, (u + math.cos(q) * .24, yy + 1.08, -d / 2 - .1 + math.sin(q) * .24), ST(.6), 5)
    enamel(a, x, h + .75, 2.6, .9, RE(.42), 5)
    return P


JOBS = [(spawn_walls, (), 12), (spawn_services, (), 13), (spawn_auto, (), 16), (spawn_corners, (), 18), (spawn_front, (), 15), (spawn_counter, (), 8), (spawn_ceiling, (), 9), (spawn_floor, (), 10), (spawn_outside, (), 14)]
