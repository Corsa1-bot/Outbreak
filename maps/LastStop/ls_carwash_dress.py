# The car wash's fit-out, inside and out (user 2026-12-16: "do the carwash for now"). A 50s wash tunnel: glossy panels with
# a painted wave, steel posts and beams between the arches, three colour-coded lines (water, soap, wax) from the drums in
# the back corner to their arches, suds under the brushes; a stepped chrome portal on the front. No writing, no wires.
# WORLD coordinates: inner faces x 33.5 / 46.5, z 6.5 / 49.5, deck 13; outer faces half a wall further. KIT=carwashdress.
# Left clear: both doors (S x 36..44, W z 41..49, 9 high), the lane x 36..44, the spray on the back wall (x 37..43, y 7.6),
# the Patriot's chalk outside (back wall x 37..43, y 3.6..7.4) with the lamp over it, the strip lights (y 10.5).
from ls_diner_dress import *
from ls_diner_dress import _fan, _blob

BLU = lambda b=.42, s=0: S('blue', base=b, up=.05, jit=.02, seed=s)
PNL = lambda: S('tile', base=.64, up=0, jit=0)
POSTS = (6.95, 14.5, 21.5, 28.2, 34.4, 40.35); ARCH = (11, 18, 25, 31.5, 37.5); LIT = (10, 18, 26, 34, 42)


class Wall(At):
    def __init__(self, P, side):
        o, yaw, self.sg = {'W': ((33.5, 0, 0), -90, 1), 'E': ((46.5, 0, 0), 90, -1), 'N': ((0, 0, 49.5), 0, 1), 'S': ((0, 0, 6.5), 180, -1),
                           'OS': ((0, 0, 5.5), 0, 1), 'ON': ((0, 0, 50.5), 180, -1), 'OW': ((32.5, 0, 0), 90, -1)}[side]
        At.__init__(self, P, *o, yaw)
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


def wave(a, w0, w1, y, amp, sh, h, d, ph=0.0, L=7.0):
    """a painted wave: short slats that follow the curve"""
    n = max(2, round((w1 - w0) / .62)); s = (w1 - w0) / n
    for k in range(n):
        w = w0 + (k + .5) * s; f = lambda q: y + amp * math.sin(q * math.tau / L + ph); dy = f(w + s / 2) - f(w - s / 2)
        a.b((math.hypot(s, dy) + .06, h, .02), (a.u(w), f(w), -d), sh, 0, (0, 0, math.degrees(math.atan2(dy, s)) * a.sg))


def carwash_walls():
    P = Prop('CarwashDressWalls')
    for side, w0, w1 in (('E', 6.5, 49.5), ('W', 6.5, 40.6)):
        a = Wall(P, side); enamel(a, *a.span(w0, w1), 4.28, 10.05, 3.6)
        wave(a, w0, w1, 5.5, .42, BLU(.3), .62, .13); wave(a, w0, w1, 6.35, .42, BLU(.56), .34, .13, .5); wave(a, w0, w1, 6.95, .42, CR(.9), .16, .13, 1.0)
        u0, u1 = a.span(w0, w1); a.b((u1 - u0, .16, .2), ((u0 + u1) / 2, 10.12, -.1), CHR(), 0); a.b((u1 - u0, .5, .3), ((u0 + u1) / 2, 12.75, -.15), BLU(.34), .02)
        for z in POSTS:
            if z > w1: continue
            u = a.u(z); a.b((.62, 8.8, .3), (u, 8.6, -.15), ST(.56), .03); a.b((.86, 4.5, .44), (u, 2.25, -.22), ST(.44), .03); a.b((.96, .5, .54), (u, .25, -.27), CN(.5), .03)
            for y in (1.2, 3.2, 5.2, 8.0, 11.2): [a.c(.07, .06, (u + e * .22, y, -(.46 if y < 4 else .32)), ST(.74), 6, FWD) for e in (-1, 1)]
            a.b((.3, .9, .7), (u, 12.0, -.45), ST(.5), .02, (28, 0, 0))                # the knee under the beam
        for z in LIT:
            u = a.u(z); a.b((5.5, .1, .42), (u, 10.82, -.21), CHR(.6), 0); [a.b((.14, .5, .4), (u + e * 2.68, 10.55, -.2), CHR(.5), .02) for e in (-1, 1)]
    a = Wall(P, 'N')
    for w0, w1 in ((33.5, 36.5), (43.5, 46.5)): enamel(a, w0, w1, 4.28, 10.05, 3)
    frame(a, 36.6, 43.4, 4.4, 9.95); a.b((13, .16, .2), (40, 10.12, -.1), CHR(), 0); a.b((13, .5, .3), (40, 12.75, -.15), BLU(.34), .02); enamel(a, 33.5, 46.5, 10.25, 12.45, 4.3)
    a = Wall(P, 'S'); enamel(a, *a.span(33.5, 46.5), 10.25, 12.45, 4.3); a.b((13, .5, .3), (a.u(40), 12.75, -.15), BLU(.34), .02)
    for x in (34.5, 45.5): enamel(a, *a.span(x - 1, x + 1), 4.28, 10.05); tiles = a.b((2, 4.2, .08), (a.u(x), 2.1, -.04), CR(.62), 0); a.b((2, .2, .2), (a.u(x), 4.2, -.1), CHR(), 0)
    return P


def carwash_ceiling():
    P = Prop('CarwashDressCeiling'); a = At(P, 0, 0, 0, 0)
    for k in range(43): a.b((13, .12, .42), (40, 12.94, 7 + k), CN(.62), 0)
    for z in POSTS[1:]:
        a.b((13, .12, .8), (40, 12.28, z), ST(.5), 0); a.b((13, .62, .16), (40, 12.6, z), ST(.42), 0)
        for x in (37, 40, 43): a.b((.08, .6, .7), (x, 12.6, z), ST(.5), 0)
    for z in (16.2, 29.9, 44.5):                                             # steam hoods: a steel skirt round a dark grille
        a.b((3.4, .3, 1.9), (40, 12.75, z), CHR(.52), .03); a.b((3.0, .04, 1.5), (40, 12.59, z), RB(.1), 0); [a.b((3.0, .05, .16), (40, 12.56, z - .66 + k * .22), CHR(.66), 0, (35, 0, 0)) for k in range(7)]
    return P


DRUMS = ((44.75, 'blue', 11, 11.7), (46.4, 'cream', 18, 12.0), (48.05, 'yellow', 25, 12.3))


def carwash_pump():
    """the chemical corner: three drums in a spill tray, each feeds its own line along the wall to its own arch"""
    P = Prop('CarwashDressPump'); a = At(P, 0, 0, 0, 0); x = 45.35
    COL = {'blue': BLU(.46), 'cream': CR(.84), 'yellow': YE(.5)}
    a.b((2.3, .3, 5.6), (x, .15, 46.4), ST(.36), .04)
    for e in (-1, 1): a.b((.1, .62, 5.6), (x + e * 1.12, .31, 46.4), YE(.46), 0); a.b((2.3, .62, .1), (x, .31, 46.4 + e * 2.78), YE(.46), 0)
    for z, c, az, y in DRUMS:
        sh = COL[c]; r = .74
        a.add(at(lathe([(0, 0), (r, 0), (r, .9), (r + .05, .95), (r, 1.0), (r, 1.9), (r + .05, 1.95), (r, 2.0), (r, 2.86), (r + .04, 2.9), (r, 2.95), (r - .07, 2.95), (r - .07, 2.88), (0, 2.88)], 22), (x, .3, z)), sh, True)
        a.add(at(lathe([(r + .006, 1.15), (r + .012, 1.15), (r + .012, 1.75), (r + .006, 1.75)], 22), (x, .3, z)), CR(.9), True)
        a.b((.5, .62, .5), (x + .12, 3.5, z), ST(.44), .05); a.c(.2, .5, (x - .3, 3.55, z), ST(.6), 12, (0, 0, 90)); s = det.Sub(a, x - .56, 3.55, z, 90); dial(s, 0, .48, .2, .17, 40)
        px = 46.2; pts = [(x + .12, 3.75, z), (x + .12, 4.5, z), (px, 5.0, z), (px, y - .3, z), (px, y, z - .3), (px, y, az)]
        a.t(pts, .115, sh, 8)
        for q in (5.6, 8.2): a.b((.3, .16, .42), (px + .12, q, z), ST(.6), .02)
        a.add(at(ring_tube(V(0, 0, 0), .26, .045, 14, 5, 'X'), (px - .34, 6.9, z)), sh, True); a.c(.05, .36, (px - .17, 6.9, z), ST(.7), 6, (0, 0, 90)); a.b((.05, .46, .06), (px - .34, 6.9, z), ST(.7), 0); a.b((.36, .4, .36), (px, 6.9, z), ST(.5), .04)
        a.b((.62, 1.15, .8), (46.2, 12.0, az), ST(.46), .05); a.c(.16, .1, (45.86, 12.0, az), sh, 12, (0, 0, 90))      # the valve box on its arch
    for z in POSTS[1:]: a.b((.5, 1.0, .18), (46.22, 12.0, z - .5), ST(.6), .02)                                                                   # clamps
    for z in (45.6, 47.2): a.b((.3, .3, .5), (x - .9, .5, z), ST(.5), .03)
    return P


def carwash_items():
    P = Prop('CarwashDressItems'); rng = random.Random(5)
    w = Wall(P, 'W'); u = w.u(8.9)                                           # towels and bottles on a shelf
    for y in (5.4, 7.3):
        w.b((3.0, .1, 1.0), (u, y, -.6), ST(.6), .02); [w.b((.08, .6, .7), (u + e * 1.2, y - .3, -.45), ST(.42), 0, (0, 0, 0)) for e in (-1, 1)]
    for k, (n, sh) in enumerate(((4, BLU(.5)), (5, CR(.86)), (3, TEAL(.44)))): [w.b((.78, .2, .72), (u - 1 + k * .98 + rng.uniform(-.03, .03), 5.56 + j * .21, -.6), sh, .06, (0, rng.uniform(-4, 4), 0)) for j in range(n)]
    for k in range(6):
        q = u - 1.2 + k * .47; sh = (BLU(.46), YE(.5), CR(.86))[k % 3]
        w.add(at(lathe([(0, 0), (.17, 0), (.17, .5), (.07, .68), (.07, .8), (0, .8)], 10), (q, 7.35, -.6)), sh, True); w.c(.08, .12, (q, 8.2, -.6), BLK(.24), 8)
    a = At(P, 0, 0, 0, 0); x, z = 34.65, 8.2                                 # bucket and mop
    a.add(at(lathe([(0, .12), (.5, .12), (.62, 1.1), (.66, 1.1), (.66, 1.18), (.58, 1.18), (.5, .9), (0, .9)], 16), (x, 0, z)), YE(.5), True); a.add(at(lathe([(0, 0), (.56, 0)], 14), (x, .95, z)), ST(.8))
    for e in (-1, 1): [a.c(.09, .1, (x + e * .35, .09, z + f * .35), BLK(.2), 8, (90, 0, 0)) for f in (-1, 1)]
    a.t([(x + .1, .7, z), (x - .85, 5.0, z - 1.0)], .05, WD(.5), 6); a.b((.7, .4, .3), (x + .3, 1.3, z), ST(.5), .04)
    for k, (cx, cz, y) in enumerate(((45.5, 8.3, 0), (45.5, 8.3, .42), (45.5, 8.3, .84))):      # stacked cones
        a.b((1.1, .1, 1.1), (cx, y + .05, cz), BLK(.22), .02, (0, k * 13, 0)); a.add(at(lathe([(.42, 0), (.1, 1.7), (0, 1.72)], 14), (cx, y + .1, cz)), YE(.5), True); a.add(at(lathe([(.315, .5), (.235, .85)], 14), (cx, y + .1, cz)), CR(.92), True)
    n = Wall(P, 'N'); m = det.Sub(n, 35.0, 6.4, 0, 0)                         # hose reel with its lance
    m.b((1.0, 1.6, .12), (0, 0, -.06), ST(.5), .03); m.c(.2, .9, (0, 0, -.5), ST(.6), 12, FWD)
    for q in (-.2, -.86): m.add(at(lathe([(.3, 0), (.95, 0), (.95, .05), (.3, .05)], 22), (0, 0, q), FWD), BLU(.4), True)
    for k in range(4): m.add(at(ring_tube(V(0, 0, 0), .62 + .07 * (k % 2), .1, 20, 6, 'Z'), (0, 0, -.32 - k * .14)), BLK(.22), True)
    m.t(curve([(.68, 0, -.55), (.75, -1.6, -.5), (.35, -2.5, -.45), (-.2, -1.9, -.4), (-.35, -1.2, -.35)], 4), .08, BLK(.24), 6); m.t([(-.35, -1.2, -.35), (-.75, -2.6, -.3)], .06, CHR(.7), 8); m.b((.2, .5, .24), (-.38, -1.3, -.35), YE(.5), .04)
    return P


def carwash_suds():
    """foam where the brushes and the cloths dripped"""
    P = Prop('CarwashDressSuds'); a = At(P, 0, 0, 0, 0); rng = random.Random(31)
    for cx, cz, n, R in ((35.4, 19.8, 9, 1.1), (44.5, 16.4, 8, 1.0), (44.9, 33.3, 9, 1.1), (35.3, 30.0, 7, .9), (44.6, 26.4, 6, .8), (35.2, 23.6, 6, .8), (44.2, 12.4, 5, .6)):
        for k in range(n):
            t = rng.uniform(0, math.tau); q = R * math.sqrt(rng.random()); r = rng.uniform(.2, .46) * (1.2 - q / R * .6)
            px = min(45.95, max(34.05, cx + math.cos(t) * q)); a.add(at(sphere(r, 8, 5), (px, r * .25, cz + math.sin(t) * q)), CR(.95), True)
    return P


def carwash_ground():
    P = Prop('CarwashDressGround'); a = At(P, 0, 0, 0, 0)
    for z in (14.5, 28.2, 40.0): grate(a, 34.0, 36.9, z, .9); grate(a, 43.4, 46.0, z, .9)
    for e in (-1, 1):                                                        # the lane's edge lines, worn
        rng = random.Random(40 + e); z = 8
        while z < 40:
            l = rng.uniform(1.2, 3); q = min(40, z + l)
            if rng.random() > .2: a.b((.2, .012, q - z - .05), (40 + e * 3.7, .04, (z + q) / 2), YE(rng.uniform(.4, .5)), 0)
            z = q
    return P


def gutter(a, u0, u1, y=12.45): a.b((u1 - u0, .5, .5), ((u0 + u1) / 2, y, -.25), CHR(.56), .04); a.b((u1 - u0, .1, .62), ((u0 + u1) / 2, y + .25, -.31), CHR(.7), 0)
def pipe_(a, u, top=12.3):
    a.t([(u, top, -.3), (u, .75, -.3), (u, .35, -.75)], .17, CHR(.62), 8); [a.b((.5, .14, .4), (u, y, -.2), ST(.44), .02) for y in (2.2, 6.2, 10.2)]


def carwash_outside():
    P = Prop('CarwashDressOutside'); a = Wall(P, 'OS')
    for w0, w1 in ((32.5, 34.75), (45.25, 47.5)): flutes(a, w0, w1, .05, 3.0); a.b((w1 - w0, .16, .22), ((w0 + w1) / 2, 3.08, -.11), CHR(), 0); enamel(a, w0, w1, 3.16, 12.45, 2.4)
    enamel(a, 34.75, 45.25, 10.6, 12.45, 3.5)
    for k, (m, d, sh) in enumerate(((4.15, .62, BLU(.36)), (4.5, .46, CHR(.74)), (4.8, .34, BLU(.5)), (5.1, .24, CHR(.66)))):       # the stepped portal
        for e in (-1, 1): a.b((.34, 9.15 + k * .34, d), (40 + e * m, (9.15 + k * .34) / 2, -d / 2), sh, .03)
        a.b((2 * m + .34, .34, d), (40, 9.3 + k * .34, -d / 2), sh, .03)
    f = At(P, 0, 0, 4.5, 0)                                                  # the blue fascia: bright edges, a wave and bubbles
    for y in (12.62, 14.0, 15.38): f.b((16.5, .16, .16), (40, y, -.08), CHR(), .02) if y != 14.0 else None
    f.sg = 1; f.u = lambda w: w; wave(f, 32.2, 47.8, 13.35, .24, BLU(.62), .3, .04, 0, 5.2); wave(f, 32.2, 47.8, 13.75, .24, CR(.92), .14, .04, .4, 5.2)
    for x, y, r in ((40, 14.1, 1.15), (41.75, 14.75, .42), (38.3, 14.85, .34), (42.5, 14.0, .26), (37.5, 14.2, .22)):
        f.add(at(cyl(r, .12, 24), (x, y, -.12), FWD), (CR(.92) if r > 1 else BLU(.62)), True); f.add(at(ring_tube(V(0, 0, 0), r, .07, 24, 6, 'Z'), (x, y, -.18)), CHR(), True)
    drop = [(math.sin(t) * .62, -math.cos(t) * .62) for t in [math.radians(q) for q in range(-125, 126, 14)]] + [(0, 1.0)]
    f.add(at(ngon_prism(drop, 0, .07), (40, 13.95, -.19), (-90, 0, 0)), BLU(.36))
    for e in (-1, 1):                                                        # clearance bar on two rods, bollards
        f.t([(40 + e * 3.4, 12.5, .3), (40 + e * 3.4, 10.1, .3)], .045, CHR(.6), 6)
    f.c(.2, 8.2, (44.1, 10.0, .3), YE(.5), 12, (0, 0, 90)); [f.add(at(cyl(.206, .5, 12), (40.25 - 3.6 + k * 1.2, 10.0, .3), (0, 0, 90)), BLK(.22), True) for k in range(7)]
    w = At(P, 0, 0, 0, 0); bollard(w, 34.3, 3.9); bollard(w, 45.7, 3.9)
    for side, runs in (('OW', ((5.5, 40.6), (49.4, 50.5))), ('ON', ((32.5, 47.5),))):
        a = Wall(P, side)
        for w0, w1 in runs: u0, u1 = a.span(w0, w1); flutes(a, u0, u1, .05, 3.0, .5); a.b((u1 - u0, .16, .22), ((u0 + u1) / 2, 3.08, -.11), CHR(), 0); (enamel(a, u0, u1, 3.16, 12.2, 4.2) if side == 'OW' else None)
    a = Wall(P, 'OW'); gutter(a, *a.span(5.2, 50.8)); enamel(a, *a.span(40.6, 49.4), 9.6, 12.2, 4.4); [pipe_(a, a.u(z)) for z in (14.2, 30.4, 40.2)]
    for e in (-1, 1): a.b((.36, 9.5, .3), (a.u(45) + e * 4.25, 4.75, -.15), CHR(.6), .03)
    a.b((8.9, .36, .3), (a.u(45), 9.4, -.15), CHR(.6), .03); u = a.u(45); a.b((.5, .3, .9), (u, 10.6, -.45), BLU(.34), .04); a.add(at(lathe([(0, 0), (.5, -.05), (.62, -.35), (.56, -.35), (0, -.1)], 16), (u, 10.5, -.9)), BLU(.34), True); a.add(at(sphere(.24, 10, 6), (u, 10.25, -.9)), CR(.96), True)
    for z in (22, 35.5): louvre(a, a.u(z), 10.2, 2.6, 1.6)
    a = Wall(P, 'ON'); gutter(a, *a.span(32.2, 47.8)); chalkboard(a, a.u(40), 5.5)
    for w0, w1 in ((32.5, 36.7), (43.3, 47.5)): enamel(a, *a.span(w0, w1), 3.16, 12.2, 4.2)
    enamel(a, *a.span(36.7, 43.3), 7.75, 12.2, 3.3); pipe_(a, a.u(46.9))
    x, z, r = 34.4, 52.0, 1.15                                               # the rinse water tank on its stand, piped into the wall
    for p in (-1, 1): [w.b((.22, 2.2, .22), (x + p * .85, 1.1, z + q * .85), ST(.44), .02) for q in (-1, 1)]
    w.b((2.2, .18, 2.2), (x, 2.25, z), ST(.5), .03); w.add(at(lathe([(0, 0), (r, 0), (r, 1.5), (r + .04, 1.55), (r, 1.6), (r, 3.2), (r + .04, 3.25), (r, 3.3), (r, 4.8), (.5, 5.25), (.4, 5.4), (0, 5.4)], 26), (x, 2.34, z)), BLU(.5), True)
    for y in (2.6, 6.7): w.add(at(lathe([(r + .005, 0), (r + .03, 0), (r + .03, .16), (r + .005, .16)], 26), (x, y, z)), CHR(.7), True)
    w.t([(x + .5, 2.3, z - .3), (x + .5, 1.5, z - .3), (x + .5, 1.2, z - .7), (x + .5, 1.2, 50.55)], .13, CHR(.62), 8); w.add(at(ring_tube(V(0, 0, 0), .24, .04, 12, 5, 'Y'), (x + .5, 1.62, z - .9)), BLU(.5), True); w.c(.05, .4, (x + .5, 1.42, z - .9), ST(.6), 6)
    return P


JOBS = [(carwash_walls, (), 12), (carwash_ceiling, (), 10), (carwash_pump, (), 12), (carwash_items, (), 14), (carwash_suds, (), 5), (carwash_ground, (), 8), (carwash_outside, (), 16)]
