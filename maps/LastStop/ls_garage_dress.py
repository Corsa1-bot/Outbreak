# The garage's fit-out, inside and out (user 2026-12-15: "start on garage interior and exterior same way"). The shop's
# recipe: walls in layers (block dado, ribs, steel columns, girt), one theme wall (the tool bench) plus a tyre rack hung
# above the things already on the floor, furniture against the walls, lanes and window landings open, hardly any signs.
# WORLD coordinates: inner faces x -61.5 / -25.5, z -11.5 / 29.5, ceiling 14.6 (joists from 13.7); outer faces half a
# wall further (x -62.5 / -24.5, z -12.5 / 30.5), eaves 16. Text = SurfaceGuis in Build/GarageDress. KIT=garagedress.
# Left clear: the gunsmith bench + its spray (W z -11.2..-4), the Shotgun chalk (W z 10), the tally spray (W z 24..29,
# y 8.2..10.8), the Ranger chalk (outside E, z -2.5), both roll-up doors, the shop door (E z 16..24).
from ls_spawn_dress import *
from ls_spawn_dress import _fan, _blob
import ls_spawn_dress as sp

TOP = 14.58
DADO = 2.95


class Wall(At):
    """an At on a wall line; u(world coordinate) = its local x. O* = outer faces"""
    def __init__(self, P, side):
        o, yaw, self.sg = {'N': ((0, 0, -11.5), 180, -1), 'S': ((0, 0, 29.5), 0, 1), 'W': ((-61.5, 0, 0), -90, 1), 'E': ((-25.5, 0, 0), 90, -1),
                           'ON': ((0, 0, -12.5), 0, 1), 'OS': ((0, 0, 30.5), 180, -1), 'OW': ((-62.5, 0, 0), 90, -1), 'OE': ((-24.5, 0, 0), -90, 1)}[side]
        At.__init__(self, P, *o, yaw); self.side = side
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


def blocks(a, u0, u1, top, rng, d=.16, base=.56, foot=None):
    """painted cinder block, running bond: recessed joints, a kick course in another paint, corners knocked off"""
    n = max(1, round(top / .74)); h = top / n; foot = foot or (lambda s: GRN(.4, s))
    a.b((u1 - u0, top, .03), ((u0 + u1) / 2, top / 2, -.015), CN(.3), 0)
    for r in range(n):
        x = u0 - (.75 if r % 2 else 0)
        while x < u1:
            l, q = max(x, u0), min(x + 1.5, u1)
            if q - l > .1:
                sh = foot(r) if r == 0 else CR(base + rng.uniform(-.03, .03), r * 5 + int(x)); z = d - rng.uniform(0, .02)
                a.b((q - l - .05, h - .05, z), ((l + q) / 2, (r + .5) * h, -z / 2), sh, 0)
                if rng.random() < .1 and q - l > 1: a.add(at(_fan(_blob(rng, 0, 0, rng.uniform(.14, .3), rng.uniform(.1, .2), 7), 0), (l + rng.uniform(.3, q - l - .3), (r + rng.uniform(.25, .75)) * h, -d - .004)), CN(.46))
            x += 1.5
    a.b((u1 - u0, .12, d + .1), ((u0 + u1) / 2, top + .05, -(d + .1) / 2), CN(.5), .02)


def ribs(a, u0, u1, y0, y1, sh, step=1.5, off=0.0, w=.3, d=.07, skip=()):
    """folded ribs of the wall sheets; skip = (u0, u1, y0, y1) windows kept flat for sprays and chalk"""
    k = math.ceil((u0 + .16 - off) / step)
    while off + k * step < u1 - .16:
        u = off + k * step; k += 1; runs = [(y0, y1)]
        for s0, s1, t0, t1 in skip:
            if s0 - .1 < u < s1 + .1 and y0 < t1 and y1 > t0: runs = []            # (cut ribs looked like loose strips)
        for p, q in runs: a.b((w, q - p, d), (u, (p + q) / 2, -d / 2), sh, 0); a.b((w * .5, q - p, .03), (u, (p + q) / 2, -d - .015), sh, 0)


def column(a, x, w=.8, d=.62, top=TOP, band=False):
    """a rolled steel column: two flanges and a web, base plate on bolts, stiffeners"""
    sh = GRN(.46)
    a.b((w, top, .1), (x, top / 2, -.05), sh, 0); a.b((w, top, .1), (x, top / 2, -d + .05), sh, .02); a.b((.12, top, d - .15), (x, top / 2, -d / 2), sh, 0)
    a.b((w + .4, .1, d + .25), (x, .05, -d / 2 - .06), ST(.4), .02); det.bolts(a, [(x + e * (w / 2 + .1), .14, -d - .08) for e in (-1, 1)], None, .05)
    for y in (.5, 4.2, 8.6, 12.4): a.b((w - .06, .08, d - .16), (x, y, -d / 2), sh, 0)
    if band: a.b((w + .03, 3.1, .04), (x, 1.75, -d - .01), YE(.5), 0); det.chips(a, w, 3, x, 1.75, -d - .035, 7, 6, size=.12)


def ibeam(a, u0, u1, y, z, h=.8, w=.7, sh=None):
    sh = sh or GRN(.46); L, c = u1 - u0, (u0 + u1) / 2
    for e in (-1, 1): a.b((L, .1, w), (c, y + e * (h / 2 - .05), z), sh, 0)
    a.b((L, h - .18, .12), (c, y, z), sh, 0); n = int(L / 6)
    for k in range(1, n): [a.b((.08, h - .2, w * .44), (u0 + L * k / n, y, z + e * w * .25), sh, 0) for e in (-1, 1)]


INN = {'N': [(-61.5, -58.95, 0), (-45.05, -42.95, 0), (-29.05, -25.5, 0)], 'S': [(-61.5, -25.5, 0)], 'E': [(-11.5, 7.3, 0), (8.9, 15.8, 0), (24.2, 29.5, 0)],
       'W': [(-4.35, -3.45, 0), (3.45, 16.55, 0), (23.45, 29.5, 0), (-3.45, 3.45, 2.4), (16.55, 23.45, 2.4)]}
COL = {'N': [(-61.0, 0), (-44.0, 0), (-27.3, 0)], 'S': [(-61.0, 0), (-46.0, 0), (-34.0, 0), (-26.0, 0)], 'E': [(-11.0, 0), (15.2, 1), (24.8, 1), (29.0, 0)], 'W': [(3.95, 0), (15.2, 0)]}         # none beside the two sprays: a column hid their first letters


def garage_walls():
    P = Prop('GarageDressWalls'); rng = random.Random(41)
    for side in 'NSWE':
        a = Wall(P, side)
        for w0, w1, sill in INN[side]: blocks(a, *a.span(w0, w1), sill or DADO, rng)
        for w, band in COL[side]: column(a, a.u(w), band=bool(band))
    a = Wall(P, 'S'); ribs(a, -61.5, -25.5, DADO + .12, 12.4, WALLG(.6), 1.5, -61.2, skip=[(-53.4, -49.6, 6.8, 10.6)])
    a = Wall(P, 'E')
    for w0, w1, y0 in ((-11.5, 7.3, DADO + .12), (8.9, 15.8, 7.6), (15.8, 24.2, 9.4), (24.2, 29.5, DADO + .12)): ribs(a, *a.span(w0, w1), y0, 12.4, WALLG(.6), 1.5, .4, skip=[(*a.span(1, 5), 2, 6.4), (*a.span(25, 28), 3, 6.2)])
    a = Wall(P, 'W')
    for w0, w1, y0 in ((-4, 3.5, 9.6), (3.5, 7, DADO + .12), (13, 16.5, DADO + .12), (16.5, 23.5, 9.6), (23.5, 29.5, DADO + .12)): ribs(a, w0, w1, y0, 12.4, WALLG(.6), 1.5, .4, skip=[(-11.5, -3.8, 9.5, 12.6), (24, 29.3, 8, 11)])
    for side, p in (('S', (-61.5, -25.5)), ('E', (-11.5, 29.5)), ('W', (-11.5, 29.5))):                      # the girt round the top: a channel
        a = Wall(P, side); u0, u1 = a.span(*p); c = (u0 + u1) / 2
        a.b((u1 - u0, .5, .08), (c, 12.75, -.26), GRN(.4), 0); [a.b((u1 - u0, .08, .26), (c, 12.75 + e * .24, -.13), GRN(.46), 0) for e in (-1, 1)]
    return P


def coil(a, x, w=12.6):
    """the roll-up's barrel over its door: the wound curtain between two end plates, chain hoist at one side"""
    y, z = 12.35, -1.25
    a.add(at(lathe([(0, 0), (.86, 0), (.86, w), (0, w)], 18), (x - w / 2, y, z), (0, 0, -90)), CR(.5), True)
    for k in range(7): t = k * math.tau / 7; a.b((w - .1, .05, .05), (x, y + math.sin(t) * .865, z + math.cos(t) * .865), CR(.4), 0)
    for e in (-1, 1):
        a.add(at(prism_x([(0, 11.2), (-.6, 11.2), (-2.2, 11.9), (-2.2, 13.0), (-1.7, 13.4), (0, 13.4)], -.05, .05), (x + e * (w / 2 + .1), 0, 0)), GRN(.42)); a.c(.24, .16, (x + e * (w / 2 + .24) - .08, y, z), ST(.6), 10, (0, 0, -90))
    u = x - w / 2 - .22                                                      # chain wheel and its loop of chain
    for q in (-.3, .3): a.t([(u, y, z + q), (u, 8, z + q), (u, 4.6, z + q * .8)], .03, ST(.6), 5)
    a.t([(u, 4.6, z - .24), (u, 4.35, z), (u, 4.6, z + .24)], .03, ST(.6), 5); a.add(at(ring_tube(V(0, 0, 0), .32, .05, 14, 5, 'X'), (u, y, z)), YE(.5), True)


def garage_roof():
    """what hangs overhead: two beams under the joists, the door barrels, a unit heater on rods with its flue through the roof"""
    P = Prop('GarageDressRoof'); a = At(P, 0, 0, 0, 0)
    for z in (15.2, -3.95): ibeam(a, -61.4, -25.6, 13.28, z)
    for x in (-58, -52, -46, -40, -34, -28):
        for z in (15.2, -3.95): a.b((.62, .06, .5), (x, 13.71, z), ST(.5), 0)
    e_ = Wall(P, 'E'); e_.add(at(prism_x([(0, 11.5), (0, 12.88), (-1.1, 12.88)], -.1, .1), (e_.u(-3.95), 0, 0)), GRN(.46))         # bracket over the compressor, where a column won't fit
    w_ = Wall(P, 'W'); w_.add(at(prism_x([(0, 11.9), (0, 12.88), (-1.1, 12.88)], -.1, .1), (-3.8, 0, 0)), GRN(.46))
    n_ = Wall(P, 'N'); [coil(n_, n_.u(x)) for x in (-52, -36)]
    s = det.Sub(a, -30.2, 10.6, 20, 90)                                       # heater: blows west into the room
    s.b((2.6, 2.1, 1.7), (0, 1.05, 0), BL(.42), .08); s.b((2.3, 1.7, .06), (0, 1.05, -.88), RB(.1), 0)
    for k in range(8): s.b((2.3, .17, .03), (0, .32 + k * .21, -.93), ST(.62), 0, (32, 0, 0))
    s.c(.75, .1, (0, 1.05, .95), RB(.14), 16, FWD); [s.add(at(ring_tube(V(0, 0, 0), r, .025, 18, 4, 'Z'), (0, 1.05, 1.0)), ST(.6), True) for r in (.76, .5, .24)]
    for i in (-1, 1): [s.c(.03, 1.9, (i * 1.1, 2.1, j * .65), ST(.6), 5) for j in (-1, 1)]
    x = .45; s.t([(x, 2.0, .2), (x, 2.8, .2), (x, 4.0, .2)], .24, ST(.62), 12); s.add(at(lathe([(.24, 0), (.5, 0), (.5, .08), (.24, .08)], 14), (x, 3.9, .2)), ST(.5), True); s.add(at(lathe([(.25, 0), (.29, 0), (.29, .12), (.25, .12)], 14), (x, 2.9, .2)), ST(.45), True)
    return P


def spanner(a, x, y, L, z=-.34):
    a.b((L * .13, L * .72, .05), (x, y, z), ST(.75), .01); a.add(at(ring_tube(V(0, 0, 0), L * .11, L * .045, 10, 4, 'Z'), (x, y - L * .42, z)), ST(.75), True)
    for e in (-1, 1): a.b((L * .07, L * .2, .05), (x + e * L * .08, y + L * .42, z), ST(.75), 0, (0, 0, -e * 14))
    a.c(.025, .12, (x, y + L * .36, -.24), ST(.5), 5, FWD)


def garage_bench():
    """the theme wall, east z 9.1..14.7: drawers under a timber top, the tool board, vice, grinder, lamp; the air line feeds it"""
    P = Prop('GarageDressBench'); a = Wall(P, 'E'); c = a.u(11.9); L = 5.6
    a.b((L, .25, 1.5), (c, .125, -.95), RB(.2), 0)
    for k in (0, 2):                                                         # two drawer units, an open bay between
        x = c + (k - 1) * 1.88; a.b((1.8, 2.5, 1.7), (x, 1.5, -1.0), RE(.36), .04); y = .34
        for j, h in enumerate((.74, .56, .4, .34, .28)):
            o = .22 if (k, j) == (2, 2) else 0
            a.b((1.66, h - .05, .07), (x, y + h / 2, -1.88 - o), RE(.44), .015); a.b((1.3, .06, .08), (x, y + h - .1, -1.95 - o), ST(.7), 0); y += h
        det.chips(a, 1.6, 2.2, x, 1.5, -1.925, k + 3, 7, size=.1)
    a.b((1.9, .08, 1.6), (c, .7, -1.0), ST(.5), 0); a.b((1.9, 2.4, .05), (c, 1.5, -.25), RB(.12), 0)
    a.b((.95, .66, .62), (c - .4, 1.07, -1.1), BLK(.3), .03); a.b((.97, .1, .64), (c - .4, 1.4, -1.1), BL(.4), .02); [a.c(.07, .12, (c - .4 + e * .3, 1.44, -1.1), ST(.75), 8) for e in (-1, 1)]; sp.jug(a, c + .45, .74, -1.2, YE(.5), 10)
    for k in range(5): a.b((L + .1, .18, .37), (c, 2.86, -.24 - k * .385), WD(.4 + (k * 37 % 5) * .03, k), .02)
    a.b((L + .12, .22, .07), (c, 2.84, -2.0), ST(.45), .01)
    y0, y1 = 3.3, 7.3                                                         # the board
    a.b((L, y1 - y0, .07), (c, (y0 + y1) / 2, -.2), GRN(.4), 0)
    for e in (-1, 1): a.b((.14, y1 - y0 + .1, .2), (c + e * L / 2, (y0 + y1) / 2, -.18), WD(.5), .02); a.b((L + .28, .14, .2), (c, (y0 + y1) / 2 + e * 2.0, -.18), WD(.5), .02)
    for k in range(8): spanner(a, c - 2.4 + k * .36, 6.15 - k * .03, 1.35 - k * .1)
    for k in range(2):                                                       # hammers
        x = c + .75 + k * .6; a.b((.09, 1.25, .09), (x, 5.95, -.32), WD(.6), .02); a.b((.5 - k * .1, .19, .19), (x, 6.6, -.32), ST(.6), .04); [a.c(.03, .16, (x + e * .1, 6.42, -.24), ST(.7), 5, FWD) for e in (-1, 1)]
    a.add(at(_fan([(-.75, .2), (.75, .06), (.75, -.1), (-.75, -.3)], 0), (c + 1.75, 4.15, -.3)), ST(.75)); a.b((.45, .6, .1), (c + .85, 4.1, -.3), WD(.5), .05, (0, 0, 10))         # saw
    for k in range(6): x = c - 2.35 + k * .3; a.c(.07, .4, (x, 4.5, -.34), (RE(.5), YE(.55), RE(.5), BL(.5), YE(.55), BL(.5))[k], 7); a.c(.028, .5 - k * .03, (x, 4.05 + k * .03, -.34), ST(.78), 5)
    a.b((2.0, .07, .2), (c - 1.6, 4.46, -.3), WD(.5), 0)
    for k, r in enumerate((.36, .3)): a.add(at(lathe([(r - .05, 0), (r, 0), (r, .05), (r - .05, .05)], 16), (c + 2.3, 5.75, -.28 - k * .06), FWD), BLK(.28), True)
    x = c + 1.9                                                              # vice on the corner
    a.c(.34, .16, (x, 2.95, -1.4), BL(.4), 12); a.b((.42, .4, .9), (x, 3.3, -1.35), BL(.42), .06); a.b((.56, .26, .16), (x, 3.6, -1.62), ST(.6), .02); a.b((.56, .26, .16), (x, 3.6, -1.95), ST(.6), .02); a.b((.4, .34, .2), (x, 3.36, -2.02), BL(.42), .04); a.c(.06, .4, (x, 3.36, -2.1), ST(.7), 8, FWD); a.b((.7, .05, .05), (x, 3.36, -2.45), ST(.75), .01, (0, 0, 24))
    x = c - 2.0                                                              # bench grinder
    a.b((.5, .12, .5), (x, 3.0, -1.1), ST(.4), .02); a.add(at(cyl(.24, .7, 14), (x - .35, 3.36, -1.1), (0, 0, -90)), GRN(.46), True)
    for e in (-1, 1): a.add(at(cyl(.31, .12, 16), (x + e * .5 - .06, 3.36, -1.1), (0, 0, -90)), CN(.5), True); a.b((.22, .3, .5), (x + e * .5, 3.56, -1.02), GRN(.4), .05)
    det.carton(a, c - .75, 2.95, -.95, .8, .38, .6, 14, 4, True); det.tin(a, c + .1, 2.95, -.7, .15, .4, RE(.45), 30, 2); det.tin(a, c + .5, 2.95, -.85, .13, .34, YE(.55), 120, 3)
    sp.gooseneck(a, c, 8.25)
    # the air line: compressor, up, along the wall, down to a regulator beside the board
    z = -.55; pts = [(a.u(-7.2), 4.4, -1.1), (a.u(-7.2), 5.4, z), (a.u(-7.2), 11.2, z), (a.u(-6.6), 11.6, z), (a.u(2), 11.6, z), (a.u(8), 11.6, z), (a.u(8.5), 11.2, z), (a.u(8.75), 8, -.4), (a.u(8.75), 5.6, -.4)]
    a.t(pts, .075, BL(.46), 8)
    for w in (-4.6, -1.4, 1.8, 5): a.b((.12, .3, .5), (a.u(w), 11.6, -.25), ST(.5), .01)
    for y in (6.4, 9): a.b((.3, .12, .5), (a.u(-7.2), y, -.25), ST(.5), .01)
    x = a.u(8.75); a.c(.17, .5, (x, 5.1, -.4), CR(.7), 10); a.b((.34, .3, .34), (x, 5.7, -.4), ST(.5), .04); dial(a, x, 5.72, -.58, .17, 50); a.t([(x, 5.1, -.4), (x + .05, 4.2, -.6), (x - .3, 3.5, -.9), (x - .75, 3.1, -1.0)], .05, YE(.5), 6)
    return P


def wheel_tyre(a, x, y, z, r=1.0, lie=False, seed=0):
    """a lighter tyre for stacks: lathe sidewalls, a block tread; lie = flat on the floor, else standing with its face to +-x"""
    w = .62; s = det.Sub(a, x, y, z, seed * 40 if lie else 0, 0, 0 if lie else 90)
    s.add(lathe([(r * .56, .08), (r * .64, 0), (r * .86, 0), (r * .97, .1), (r * .97, w - .1), (r * .86, w), (r * .64, w), (r * .56, w - .08)], 20), BLK(.32), True)
    for k in range(20):
        t = (k + (seed % 3) / 3) * math.tau / 20
        for e in (0, 1): q = t + e * .157; s.b((.15, .24, .05), (math.cos(q) * r * .985, .16 + e * .3, math.sin(q) * r * .985), BLK(.24), 0, (0, 90 - math.degrees(q), 0))


def garage_rack():
    """south wall, above what stands on the floor: a two-tier rack on the columns, tyres below, boxes and exhausts on top"""
    P = Prop('GarageDressRack'); a = Wall(P, 'S'); x0, x1 = -45.4, -27.0; d = 2.1; up = (x0 + .2, -40, -34.8, x1 - .2)
    for y in (7.5, 10.15):
        for z in (-.5, -d): a.b((x1 - x0, .2, .12), ((x0 + x1) / 2, y, z), YE(.46) if z == -d else GRN(.42), .015)
        n = 9
        for k in range(n): a.b(((x1 - x0) / n - .05, .06, d - .5), (x0 + (k + .5) * (x1 - x0) / n, y + .1, -d / 2 - .3), WD(.44 + .03 * (k % 4), k), 0)
        for x in up: a.add(at(prism_x([(-.1, y - .1), (-d, y - .1), (-.1, y - 1.2)], -.05, .05), (x, 0, 0)), GRN(.42))
    for x in up: a.b((.16, 4.6, .16), (x, 9.4, -d), GRN(.42), .01); a.b((.16, 4.6, .12), (x, 9.0, -.2), GRN(.42), 0)
    u = x0 + 1.15; k = 0
    while u < x1 - 1:
        if not any(abs(u - .3 - q) < .5 for q in up) and k % 6 != 4: wheel_tyre(a, u, 8.6, -1.28, 1.0, False, k)
        u += .78 if k % 6 != 4 else 1.1; k += 1
    det.crate(a, -43.9, 10.28, -1.3, 2.2, 1.3, 1.4, 2, 6); det.carton(a, -41.6, 10.28, -1.25, 1.4, 1.1, 1.3, -5, 7); det.carton(a, -38.2, 10.28, -1.3, 1.7, 1.2, 1.4, 4, 8); det.carton(a, -36.4, 10.28, -1.2, 1.2, .8, 1.2, -9, 9, True)
    for k in range(3):                                                       # exhausts laid along the top
        z = -.75 - k * .42; a.t([(-33.8, 10.4, z), (-31, 10.4, z), (-28.4, 10.4, z + .1), (-27.4, 10.7, z + .1)], .09, ST(.6 - .08 * k), 7); a.add(at(lathe([(0, 0), (.2, .02), (.24, .12), (.24, 1.3), (.2, 1.4), (0, 1.42)], 12), (-32.2 + k * .5, 10.5, z), (0, 0, -90)), ST(.5), True)
    return P


def garage_hoist():
    """south wall between the chests: an engine crane with a V8 hanging off it"""
    P = Prop('GarageDressHoist'); a = Wall(P, 'S'); x = -51.5; R_ = YE(.48)
    for e in (-1, 1):
        a.add(tube([V(x + e * .9, .42, -1.2), V(x + e * 1.35, .42, -4.9)], .13, 6), R_); [a.c(.2, .16, (x + e * (.9 if z > -3 else 1.35) - .08, .2, z), BLK(.2), 10, (0, 0, -90)) for z in (-1.2, -4.8)]
    a.b((2.3, .26, .3), (x, .44, -1.2), R_, .03); a.b((.34, 5.6, .34), (x, 3.2, -1.2), R_, .04)
    for e in (-1, 1): a.add(tube([V(x + e * .85, .55, -1.2), V(x, 3.4, -1.2)], .07, 6), R_)
    a.add(tube([V(x, 5.85, -.9), V(x, 6.6, -4.2)], .17, 8), R_); a.add(tube([V(x, 2.3, -1.4), V(x, 4.6, -2.0)], .16, 10), BLK(.3)); a.add(tube([V(x, 4.6, -2.0), V(x, 6.05, -2.4)], .08, 8), ST(.8))
    a.t([(x, 6.5, -4.1), (x, 5.8, -4.1), (x, 5.2, -4.1)], .035, ST(.7), 5); a.add(at(ring_tube(V(0, 0, 0), .13, .035, 10, 5, 'Z'), (x, 5.1, -4.1)), ST(.7), True)
    for i in (-1, 1): [a.add(tube([V(x, 5.0, -4.1), V(x + i * .5, 4.25, -4.1 + j * .55)], .025, 5), ST(.7)) for j in (-1, 1)]
    s = det.Sub(a, x, 2.55, -4.1, 12)                                         # the engine
    s.b((1.2, .9, 1.7), (0, .55, 0), ST(.4), .07); s.b((.8, .4, 1.5), (0, -.05, 0), BLK(.26), .08)
    for e in (-1, 1):
        s.b((.6, .5, 1.6), (e * .6, 1.15, 0), ST(.46), .04, (0, 0, -e * 42)); s.b((.42, .2, 1.56), (e * .86, 1.42, 0), RE(.4), .05, (0, 0, -e * 42))
        for k in range(4): s.t([(e * .8, .95, -.6 + k * .4), (e * 1.1, .8, -.6 + k * .4), (e * 1.12, .4, -.5 + k * .34)], .075, S('dirt', base=.4, up=.1, jit=.02), 6)
    s.b((.7, .3, 1.1), (0, 1.35, 0), ST(.62), .04); s.c(.42, .26, (0, 1.5, 0), ST(.72), 14); s.c(.3, .12, (0, .5, -.86), ST(.5), 12, FWD); s.add(at(lathe([(.36, 0), (.42, .04), (.42, .1), (.36, .14)], 16), (0, .95, -.95), FWD), BLK(.3), True)
    for q in range(3): s.b((.12, .8, .03), (0, .95, -1.06), CR(.6), 0, (0, 10, q * 60))
    for y in (.5, .95): s.c(.16, .1, (.42, y, -.86), ST(.6), 10, FWD)
    return P


def garage_corners():
    P = Prop('GarageDressCorners')
    a = Wall(P, 'N'); x = a.u(-44)                                            # welding bottles strapped to their trolley, between the doors
    a.b((1.5, .1, .9), (x, .34, -1.3), ST(.4), .01); a.b((1.4, 3.6, .08), (x, 2.2, -.86), RE(.36), .02); [a.add(tube([V(x + e * .66, .3, -.86), V(x + e * .66, 4.6, -.86)], .05, 6), RE(.4)) for e in (-1, 1)]; a.add(tube([V(x - .66, 4.6, -.86), V(x + .66, 4.6, -.86)], .05, 6), RE(.4))
    for e in (-1, 1): a.c(.32, .16, (x + e * .84 - .08, .32, -.95), BLK(.24), 14, (0, 0, -90))
    for e, r, h, sh in ((-.36, .27, 3.7, GRN(.4)), (.34, .31, 3.1, RE(.4))):
        a.add(at(lathe([(0, 0), (r, 0), (r, h), (r * .8, h + .22), (r * .35, h + .34), (r * .35, h + .42), (0, h + .42)], 14), (x + e, .4, -1.3)), sh, True); a.c(.07, .3, (x + e, h + .8, -1.3), BRS(.6), 8); a.b((.4, .08, .08), (x + e, h + .98, -1.42), BRS(.6), .01); dial(a, x + e - .12, h + 1.12, -1.5, .13, 40); dial(a, x + e + .18, h + .98, -1.5, .11, -30)
    for y in (1.4, 2.9): a.b((1.36, .1, .03), (x, y, -1.62), ST(.5), 0)
    for k, sh in enumerate((RE(.45), GRN(.45))): a.add(at(ring_tube(V(0, 0, 0), .42 - k * .05, .05, 16, 5, 'Z'), (x + .2, 3.3, -1.7 - k * .1)), sh, True)
    a = Wall(P, 'W'); x = 5.7                                                # hose reel on its bracket, the extinguisher under it
    a.b((.7, 1.1, .1), (x, 8.0, -.12), ST(.45), .02); a.b((.16, .3, .9), (x, 8.0, -.5), ST(.45), .02)
    for z in (-.42, -.98): a.add(at(lathe([(0, 0), (.86, 0), (.9, .03), (.86, .06), (0, .06)], 20), (x, 8.0, z), FWD), RE(.42), True)
    for k in range(5): a.add(at(ring_tube(V(0, 0, 0), .6, .07, 18, 5, 'Z'), (x, 8.0, -.52 - k * .1)), YE(.5), True)
    a.t([(x + .6, 8.0, -.7), (x + .62, 6.6, -.7), (x + .5, 5.4, -.6), (x + .3, 5.1, -.55), (x + .1, 5.4, -.6), (x + .1, 5.9, -.65)], .06, YE(.5), 6); a.t([(x, 8.3, -.2), (x, 10, -.2), (x, 12.5, -.2)], .06, BL(.46), 7)
    a.add(at(lathe([(0, 0), (.2, .01), (.22, .06), (.22, 1.0), (.17, 1.14), (.07, 1.2), (.07, 1.28), (0, 1.28)], 14), (x - .4, 3.3, -.36)), RE(.5), True); a.b((.5, .07, .3), (x - .4, 3.7, -.2), ST(.4), .01); a.b((.3, .07, .1), (x - .4, 4.66, -.4), ST(.6), .01, (0, 30, 12)); a.t([(x - .32, 4.58, -.38), (x - .05, 4.4, -.42), (x - .06, 3.8, -.44), (x - .1, 3.5, -.44)], .035, BLK(.2), 6)
    a = At(P, 0, 0, 0, 0)                                                    # the drain down the empty bay: steel frame, bars, dark under
    a.b((1.5, .03, 9.6), (-52, .035, 13.2), ST(.4), 0); a.b((1.2, .02, 9.3), (-52, .05, 13.2), RB(.06), 0)
    for k in range(31): a.b((1.2, .035, .11), (-52, .07, 8.7 + k * .3), ST(.58), 0)
    for e in (-1, 1): a.b((.12, .04, 9.6), (-52 + e * .68, .07, 13.2), ST(.62), 0)
    for k, (tx, tz) in enumerate(((-58.4, 25.0), (-35.4, 26.2))): s = det.Sub(a, tx, .17, tz, 50 + k * 80, 90); det.tin(s, 0, 0, 0, .17, .4, (BL(.45), YE(.55))[k], 0, k)
    return P


# ------------------------------------------------------------------ outside
FOOT = lambda s: GRN(.36, s)


def sheet(a, u0, u1, y0, y1, rng, step=1.0):
    """box-rib siding: each sheet its own tone, the ribs on it"""
    if u1 - u0 < .2: return
    x = u0
    while x < u1 - .02:
        q = min(u1, x + 4.0); q = u1 if u1 - q < 1 else q
        a.b((q - x - .02, y1 - y0, .05), ((x + q) / 2, (y0 + y1) / 2, -.025), CR(rng.uniform(.46, .54), int(x)), 0); x = q
    ribs(a, u0, u1, y0, y1, CR(.52), step, .5, .24, .13)


def louvre(a, x, y, w=3.0, h=2.0):
    a.b((w + .3, h + .3, .22), (x, y, -.11), ST(.46), .02); a.b((w, h, .05), (x, y, -.21), RB(.08), 0); n = int(h / .28)
    for k in range(n): a.b((w, .05, .3), (x, y - h / 2 + (k + .5) * h / n, -.28), ST(.58), 0, (-36, 0, 0))
    a.b((w + .5, .07, .7), (x, y + h / 2 + .2, -.4), ST(.5), 0, (-14, 0, 0))


def downpipe(a, x, top=15.5):
    a.t([(x, top, -.5), (x, top - .8, -.3), (x, 8, -.3), (x, 1, -.3), (x, .45, -.42), (x, .2, -.8)], .15, ST(.48), 9)
    for y in (2.9, 6.6, 10.3, 13.6): a.b((.46, .12, .5), (x, y, -.25), ST(.36), .01)


def corner(a, x, w=.7): a.b((w, 15.9, .26), (x, 7.95, -.13), CR(.66), .03); a.b((w + .16, 2.7, .36), (x, 1.35, -.18), CN(.5), .04)


def garage_outside():
    """block plinth, box-rib siding, steel corners, gutter and downpipes, a rain hood + lamp over each roll-up, bollards; the
    lot side gets a roof ladder, a tyre heap and pallets; the Ranger's chalk keeps its dark wall inside a frame"""
    P = Prop('GarageDressOutside'); rng = random.Random(61); PL = 2.45
    a = Wall(P, 'ON')
    for w0, w1 in ((-62.5, -58.9), (-45.1, -42.9), (-29.1, -24.5)): blocks(a, w0, w1, PL, rng, .2, .5, FOOT); sheet(a, w0, w1, PL + .12, 13.1, rng)
    sheet(a, -62.5, -24.5, 13.1, 15.4, rng)
    for x in (-52, -36):                                                     # hood: tilted pans on brackets, a drip edge
        for k in range(7): a.b((1.98, .07, 1.75), (x - 6 + k * 2, 13.42, -.95), GRN(.36, k), 0, (-13, 0, 0)); a.b((.1, .13, 1.75), (x - 6.95 + k * 2, 13.48, -.95), GRN(.3), 0, (-13, 0, 0))
        a.b((14.1, .24, .07), (x, 13.14, -1.82), GRN(.3), .01)
        for e in (-1, -.33, .33, 1): a.add(tube([V(x + e * 6.8, 13.1, -1.7), V(x + e * 6.8, 13.05, -.1)], .05, 5), ST(.45))
        gooseneck(a, x, 14.6)
    for x in (-59.5, -44.0, -28.4):
        a.add(at(lathe([(0, 0), (.34, 0), (.34, 3.3), (.28, 3.46), (.14, 3.54), (0, 3.56)], 14), (x, 0, -1.6)), YE(.5), True); a.b((1.0, .08, 1.0), (x, .04, -1.6), CN(.46), .02)
        for y in (1.5, 2.5): a.add(at(lathe([(.345, 0), (.352, 0), (.352, .34), (.345, .34)], 14), (x, y, -1.6)), BLK(.24), True)
    corner(a, -62.2); corner(a, -24.85); downpipe(a, -43.2)
    for side, w0, w1 in (('ON', -63.5, -24.5), ('OS', -63.5, -25.6)):
        a = Wall(P, side); u0, u1 = a.span(w0, w1); c = (u0 + u1) / 2; a.b((u1 - u0, .42, .08), (c, 15.7, -.8), ST(.5), .02); a.b((u1 - u0, .07, .6), (c, 15.5, -.5), ST(.44), 0)
        for k in range(10): a.b((.08, .34, .7), (u0 + .5 + k * (u1 - u0 - 1) / 9, 15.66, -.45), ST(.4), 0)
    # road side of the shop corner
    a = Wall(P, 'OE'); blocks(a, -12.5, 7.4, PL, rng, .2, .5, FOOT)
    f0, f1, t0, t1 = -6.6, 1.6, 2.9, 8.3
    for u0, u1, y0, y1 in ((-12.5, f0, PL + .12, 15.6), (f1, 7.4, PL + .12, 15.6), (f0, f1, t1, 15.6)): sheet(a, u0, u1, y0, y1, rng)
    for x in (f0, f1): a.b((.24, t1 - t0 + .4, .26), (x, (t0 + t1) / 2, -.13), CR(.66), .02)
    for y in (t0 - .15, t1 + .1): a.b((f1 - f0 + .5, .24, .3), ((f0 + f1) / 2, y, -.15), CR(.66), .02)
    corner(a, -12.2); corner(a, 7.0, .5); louvre(a, -2.5, 12.2, 3.4, 1.9); a.b((20, .3, .3), (-2.6, 15.6, -.15), CR(.66), .03); gooseneck(a, -9.5, 10.4)
    conduit(a, [(4.4, 2.6, -.22), (4.4, 6, -.22), (4.4, 9.6, -.22)], .07); jbox(a, 4.4, 6.2, .7, .9, .34); clips(a, (4.4,), 4.2, .3); clips(a, (4.4,), 8.4, .3)
    # the west alley
    a = Wall(P, 'OW')
    for w0, w1, t in ((-12.5, -3.5, PL), (3.5, 16.5, PL), (23.5, 30.5, PL), (-3.5, 3.5, 2.3), (16.5, 23.5, 2.3)): blocks(a, *a.span(w0, w1), t, rng, .2, .5, FOOT)
    for w0, w1, y0 in ((-12.5, -3.5, PL + .12), (3.5, 16.5, PL + .12), (23.5, 30.5, PL + .12), (-3.5, 3.5, 9.5), (16.5, 23.5, 9.5)): sheet(a, *a.span(w0, w1), y0, 15.6, rng)
    for w in (0, 20):
        x = a.u(w); a.b((7.8, .08, 1.3), (x, 9.75, -.62), GRN(.36), 0, (-15, 0, 0))
        for e in (-1, 1): a.add(tube([V(x + e * 3.6, 9.55, -1.1), V(x + e * 3.6, 9.5, -.1)], .045, 5), ST(.45))
    corner(a, a.u(-12.2)); corner(a, a.u(30.2)); downpipe(a, a.u(14.8)); louvre(a, a.u(9), 11.6, 3.4, 1.9); gooseneck(a, a.u(10), 8.8)
    # the back lot
    a = Wall(P, 'OS'); blocks(a, *a.span(-62.5, -25.6), PL, rng, .2, .5, FOOT); sheet(a, *a.span(-62.5, -25.6), PL + .12, 15.4, rng)
    corner(a, a.u(-62.2)); corner(a, a.u(-25.9), .5); downpipe(a, a.u(-60.8)); downpipe(a, a.u(-29.0)); louvre(a, a.u(-50), 11.4, 3.8, 2.2); louvre(a, a.u(-38), 11.4, 3.8, 2.2); gooseneck(a, a.u(-44), 11.6)
    x = a.u(-56.2)                                                           # roof ladder in its hoops
    for e in (-1, 1): a.b((.12, 14.2, .2), (x + e * .62, 8.9, -.75), YE(.46), .01); [a.b((.1, .1, .7), (x + e * .62, y, -.38), YE(.4), 0) for y in (2.6, 6.4, 10.2, 14)]
    for k in range(14): a.add(tube([V(x - .62, 2.1 + k, -.75), V(x + .62, 2.1 + k, -.75)], .05, 6), ST(.6))
    for k in range(4): y = 8.4 + k * 2.1; a.t([(x - .62, y, -.8), (x - .9, y, -1.5), (x - .5, y, -2.15), (x + .5, y, -2.15), (x + .9, y, -1.5), (x + .62, y, -.8)], .045, YE(.46), 5, False)
    for u in (-.88, 0, .88): a.b((.1, 6.5, .05), (x + u, 11.6, -2.17 if u == 0 else -1.5), YE(.46), 0)
    x = a.u(-49.6)                                                           # tyre heap
    for k, (u, y, z, r) in enumerate(((-1.5, 0, -1.4, 1.05), (-1.4, .62, -1.35, 1.0), (-1.55, 1.24, -1.45, 1.05), (.65, 0, -1.4, 1.05), (.75, .62, -1.3, 1.0))): wheel_tyre(a, x + u, y, z, r, True, k + 1)
    x = a.u(-39.5)                                                           # pallets, a box, two drums
    for k in range(4): s = det.Sub(a, x + (.1, -.12, .05, -.04)[k], k * .33, -.35, (1, -2, 2, -1)[k]); det.pallet(s, 0, 4.0)
    det.carton(a, x + .9, 1.34, -1.2, 1.4, .9, 1.2, 8, 31); det.barrel(a, x + 3.2, -1.2, BL(.4), 0, 5); det.barrel(a, x + 4.95, -1.25, RE(.36), 0, 6, False)
    return P


JOBS = [(garage_walls, (), 12), (garage_roof, (), 13), (garage_bench, (), 16), (garage_rack, (), 18), (garage_hoist, (), 15), (garage_corners, (), 9), (garage_outside, (), 14)]
