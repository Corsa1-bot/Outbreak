# The laundromat's fit-out (user 2026-12-16: "do the rest of the map like this", darker and ruined, few parts). WORLD
# coordinates: inner faces x 84.5 / 105.5, z -39.5 / -16.5, ceiling 9.9. KIT=laundrydress. Left clear: windows (N x 87..93,
# 97..103; S x 100.6..104.6), doors (W z -34..-26, S x 91..99 open), both sprays (W z -23 y 7.3, E z -22 y 8.6), the
# Speakeasy's board (E z -26..-20 y 3.3..7.4), flyers (W z -36), machines (washers z -30.2, dryers E z -37.4..-29).
from ls_diner_dress import *
from ls_diner_dress import _fan, _blob

TOPL = 9.88


class Wall(At):
    def __init__(self, P, side):
        o, yaw, self.sg = {'N': ((0, 0, -39.5), 180, -1), 'S': ((0, 0, -16.5), 0, 1), 'W': ((84.5, 0, 0), -90, 1), 'E': ((105.5, 0, 0), 90, -1)}[side]
        At.__init__(self, P, *o, yaw)
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


def tile(a, u0, u1, top, rng):
    """square tiles on dark grout, some gone, a cap over them"""
    w = 1.02; n = max(1, round((u1 - u0) / w)); w = (u1 - u0) / n; rows = max(2, round(top / 1.0)); h = top / rows
    a.b((u1 - u0, top, .03), ((u0 + u1) / 2, top / 2, -.015), CN(.22), 0)
    for r in range(rows):
        for k in range(n):
            if rng.random() < .07: continue
            t = rng.uniform(-2.2, 2.2) if rng.random() < .1 else 0
            a.b((w - .05, h - .05, .1), (u0 + (k + .5) * w, (r + .5) * h, -.05), TEAL(.28) if r == 0 else CR(.56, k * 3 + r), 0, (0, 0, t))
    a.b((u1 - u0, .16, .2), ((u0 + u1) / 2, top + .06, -.1), TEAL(.28), .02)


def post(a, x): a.b((.6, TOPL, .28), (x, TOPL / 2, -.14), CR(.52), .04); a.b((.74, .46, .38), (x, .23, -.19), TEAL(.28), .03); a.b((.7, .2, .36), (x, 4.2, -.17), TEAL(.28), .02)


def laundry_walls():
    P = Prop('LaundryDressWalls'); rng = random.Random(5)
    for side, runs in (('N', ((84.5, 86.8, 4), (86.8, 93.2, 2), (93.2, 96.8, 4), (96.8, 103.2, 2), (103.2, 105.5, 4))), ('W', ((-39.5, -34.2, 4), (-25.8, -16.5, 4))),
                       ('S', ((84.5, 90.8, 4), (99.2, 105.5, 2))), ('E', ((-29, -26.5, 4), (-26.5, -19.5, 3), (-19.5, -16.5, 4)))):
        a = Wall(P, side)
        for w0, w1, top in runs: tile(a, *a.span(w0, w1), top, rng)
        e0, e1 = {'N': (84.5, 105.5), 'S': (84.5, 105.5), 'W': (-39.5, -16.5), 'E': (-39.5, -16.5)}[side]; u0, u1 = a.span(e0, e1); c = (u0 + u1) / 2
        a.b((u1 - u0, .3, .4), (c, TOPL - .15, -.2), CR(.52), 0); a.b((u1 - u0, .16, .24), (c, TOPL - .38, -.12), TEAL(.28), 0)
    for side, xs in (('N', (84.8, 95, 105.2)), ('W', (-39.2, -34.6, -25.4, -16.8)), ('S', (84.8, 90.4, 99.6, 105.2)), ('E', (-39.2, -28.2, -16.8))):
        a = Wall(P, side); [post(a, a.u(x)) for x in xs]
    return P


def laundry_ceiling():
    """timber-cased beams, half of the ceiling boards left between them, the dryers' duct out through the north wall"""
    P = Prop('LaundryDressCeiling'); a = At(P, 0, 0, 0, 0); rng = random.Random(3)
    for z in (-34, -28, -22): a.b((21, .5, .7), (95, TOPL - .25, z), CR(.46), .04); a.b((21, .08, .84), (95, TOPL - .52, z), TEAL(.26), 0)
    for z0 in (-39.1, -33.5, -27.5, -21.5):
        for i in range(7):
            if rng.random() < .3: continue
            t = -rng.uniform(9, 16) if rng.random() < .12 else 0                # one corner hanging
            a.b((2.8, .08, 4.8), (86.2 + i * 2.93, TOPL - .06 + t * .03, z0 + 2.6), CR(.5, i), 0, (0, 0, t))
    for z in (-36.0, -33.2, -30.4): a.t([(104.2, 7.1, z), (104.2, 8.75, z)], .3, ST(.46), 10)
    a.t([(104.2, 8.75, -29.6), (104.2, 8.75, -39.5)], .42, ST(.46), 12); a.b((1.2, 1.2, .14), (104.2, 8.75, -39.42), ST(.36), .03); a.b((.95, .95, .12), (104.2, 8.75, -29.6), ST(.36), .03)
    for z in (-37.6, -32): a.b((1.0, .07, .16), (104.2, 8.28, z), ST(.36), 0); a.b((.06, 1.2, .1), (103.74, 9.0, z), ST(.36), 0)
    for x, z in ((90, -25), (99, -25)):                                        # tube lights between the beams
        a.b((4.4, .2, .7), (x, TOPL - .22, z), ST(.5), .03); [a.t([(x - 2, TOPL - .38, z + e * .18), (x + 2, TOPL - .38, z + e * .18)], .07, CR(.95), 8) for e in (-1, 1)]
    return P


def laundry_items():
    """the walls' furniture: a folding table, detergent shelf, a seat row, the sink and the boiler; the middle stays open"""
    P = Prop('LaundryDressItems'); rng = random.Random(9)
    a = Wall(P, 'W')                                                          # by the change machine: a seat row under the tally
    s = det.Sub(a, a.u(-24.0), 0, -1.1, 0)
    for k in (-1, 0, 1): s.b((1.15, .1, 1.1), (k * 1.25, 1.5, 0), TEAL(.34), .04, (4, 0, 0)); s.b((1.15, 1.2, .1), (k * 1.25, 2.2, .52), TEAL(.34), .04, (-9, 0, 0))
    s.b((3.6, .12, .14), (0, 1.36, .1), ST(.4), 0)
    for e in (-1, 1): s.b((.1, 1.36, .1), (e * 1.3, .68, .1), ST(.4), 0); s.b((.12, .07, 1.2), (e * 1.3, .04, 0), ST(.4), 0)
    a = Wall(P, 'S')                                                          # folding table under the little window
    a.b((5.4, .14, 1.7), (102.4, 2.5, -1.0), CR(.56), .02); a.b((5.4, .1, 1.5), (102.4, .7, -1.0), ST(.4), 0)
    for x in (99.9, 104.9):
        for z in (-.3, -1.7): a.b((.14, 2.46, .14), (x, 1.23, z), ST(.4), 0)
    for x, y, n, t in ((100.7, 2.58, 4, 5), (102.4, 2.58, 2, -8), (104, .76, 5, 3), (101.4, .76, 3, 12)):
        for k in range(n): a.b((1.1 - k * .03, .13, .9), (x + rng.uniform(-.04, .04), y + .07 + k * .14, -1.0), (CR(.6), TEAL(.34), RE(.3))[(k + n) % 3], .03, (0, t + rng.uniform(-4, 4), 0))
    a = Wall(P, 'N')                                                          # soap shelf between the windows, over the odd washer
    for y in (5.0, 6.7): a.b((3.2, .1, .9), (a.u(95), y, -.48), WD(.36), .015); [a.b((.08, .5, .7), (a.u(95) + e * 1.3, y - .28, -.36), ST(.4), 0) for e in (-1, 1)]
    for k, x in enumerate((94.0, 94.55, 95.2, 96.1)): a.b((.46, .78, .3), (a.u(x), 5.44, -.5), (RE(.34), TEAL(.36), CR(.6), RE(.34))[k], .015, (0, rng.uniform(-14, 14), 0))
    for k, x in enumerate((94.2, 95.6)): jug(a, a.u(x), 6.75, -.5, (TEAL(.36), CR(.6))[k], 10 - k * 30)
    a.b((.46, .78, .3), (a.u(96.2), 6.95, -.5), RE(.34), .015, (0, 0, 84))
    a.add(at(lathe([(0, 0), (.86, 0), (.92, .1), (.92, 5.2), (.8, 5.5), (.3, 5.66), (0, 5.7)], 18), (a.u(85.9), .3, -1.2)), CR(.5), True)      # the boiler, its two pipes up into the ceiling
    a.add(at(lathe([(.94, 0), (.97, 0), (.97, .16), (.94, .16)], 18), (a.u(85.9), 1.4, -1.2)), ST(.4), True); a.add(at(lathe([(.94, 0), (.97, 0), (.97, .16), (.94, .16)], 18), (a.u(85.9), 4.6, -1.2)), ST(.4), True)
    for e in (-1, 1): a.t([(a.u(85.9) + e * .4, 5.8, -1.2), (a.u(85.9) + e * .4, TOPL, -1.2)], .09, ST(.46), 8); a.b((.16, .3, .16), (a.u(85.9) + e * .6, .15, -1.2), ST(.4), 0)
    a.b((.7, .8, .16), (a.u(85.9), 1.0, -2.1), ST(.4), .02)
    s = det.Sub(At(P, 0, 0, 0, 0), 87.9, 0, -23.6, 14)                           # a plastic basket left on the floor
    for y in (.1, .5, .9):
        for e in (-1, 1): s.b((1.5 + y * .2, .16, .05), (0, y, e * (.5 + y * .08)), TEAL(.36), 0); s.b((.05, .16, 1.0 + y * .16), (e * (.74 + y * .1), y, 0), TEAL(.36), 0)
    for k in range(5): s.b((1.0, .14, .7), (rng.uniform(-.12, .12), .2 + k * .16, 0), CR(.6) if k % 2 else RE(.3), .04, (rng.uniform(-10, 10), rng.uniform(-30, 30), rng.uniform(-10, 10)))
    return P


JOBS = [(laundry_walls, (), 4), (laundry_ceiling, (), 4), (laundry_items, (), 7)]
