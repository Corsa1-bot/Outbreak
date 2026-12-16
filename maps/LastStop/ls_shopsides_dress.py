# The shop's other three outside walls (user 2026-12-16: "you didnt do rest of outside walls of the gas station itself?"):
# the front's block plinth, lap siding, piers and lamps carried round to the alley, the back lot and the west lot.
# WORLD coordinates: outer faces x 25.5 (alley), z 48.5 (back), x -25.5 (west, z 30.5.. past the garage). KIT=shopsidesdress.
# Left clear: windows (E z 33..39, W z 39..45, y 3..9), back door x 13..21, the spray HELP US (x -13..-3, y 6.5..9.5), the
# mystery box spot (x -10.5..-3.5, 3 deep). In the 7-wide alley nothing below 9 sticks out more than .45.
from ls_garage_dress import *
from ls_garage_dress import _fan, _blob

TOPS = 13.0


class Wall(At):
    def __init__(self, P, side):
        o, yaw, self.sg = {'E': ((25.5, 0, 0), -90, 1), 'B': ((0, 0, 48.5), 180, -1), 'W': ((-25.5, 0, 0), 90, -1)}[side]
        At.__init__(self, P, *o, yaw)
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


def plinth(a, x0, x1, top, rng):
    n = round(top / .42); h = top / n; a.b((x1 - x0, top, .04), ((x0 + x1) / 2, top / 2, -.02), CN(.22), 0)
    for r in range(n):
        x = x0 - (.45 if r % 2 else 0)
        while x < x1:
            l, q = max(x, x0), min(x + .9, x1)
            if q - l > .12 and rng.random() > .02: a.b((q - l - .05, h - .05, .16), ((l + q) / 2, (r + .5) * h, -.08 - rng.uniform(0, .025)), S('red', base=rng.uniform(.14, .26), up=.06, jit=.02), 0)
            x += .9
    a.b((x1 - x0, .14, .34), ((x0 + x1) / 2, top + .06, -.17), CN(.6), .03)


def siding(a, x0, x1, y0, y1, rng):
    n = round((y1 - y0) / .46); h = (y1 - y0) / n
    a.b((x1 - x0, y1 - y0, .015), ((x0 + x1) / 2, (y0 + y1) / 2, -.008), WD(.1), 0)
    for r in range(n):
        x = x0
        while x < x1 - .02:
            q = min(x1, x + rng.uniform(3.4, 6.2)); q = x1 if x1 - q < 1 else q
            if rng.random() > .04: a.b((q - x - .03, h + .02, .04), ((x + q) / 2, y0 + (r + .5) * h, -.062), CR(rng.uniform(.4, .5), r * 7 + int(x)), 0, (-11, 0, rng.uniform(-.25, .25)))
            x = q


def pier(a, u):
    a.b((.9, TOPS - .3, .3), (u, (TOPS - .3) / 2, -.15), CR(.62), .04); a.b((1.1, 2.3, .44), (u, 1.15, -.22), CN(.5), .05); a.b((1.06, .3, .42), (u, TOPS - .45, -.21), CR(.7), .04); a.b((.5, 8.6, .04), (u, 7, -.31), CR(.5), .01)


def drain(a, u):
    a.t([(u, TOPS - .2, -.22), (u, 2.6, -.22), (u, .5, -.34), (u, .2, -.6)], .13, ST(.46), 9); [a.b((.4, .1, .4), (u, y, -.2), ST(.36), .01) for y in (3.4, 6.6, 9.9)]


def ac(a, u):
    a.b((2.5, 2.4, 1.2), (u, 1.5, -1.0), ST(.6), .06); a.b((2.6, .12, 1.3), (u, 2.74, -1.0), ST(.7), .03); a.c(.98, .03, (u, 1.5, -1.6), RB(.14), 22, FWD)
    for r in (.95, .72, .48, .25): a.add(at(ring_tube(V(0, 0, 0), r, .022, 22, 4, 'Z'), (u, 1.5, -1.66)), ST(.72), True)
    for k in range(4): a.b((1.9, .04, .03), (u, 1.5, -1.68), ST(.72), 0, (0, 0, k * 45))
    for e in (-1, 1): a.b((.3, .3, 1.3), (u + e * .9, .15, -1.0), CN(.5), .03)
    a.t([(u - .8, 2.2, -.45), (u - .8, 3.4, -.25), (u - .8, 3.6, 0)], .09, ST(.5), 7); a.b((.42, .42, .08), (u - .8, 3.6, -.12), ST(.44), .02)


def run(a, solid, under, w0, w1, seed, holes=()):
    """one wall: plinth + siding on the solid stretches, a low plinth under windows, siding over everything up to the eave"""
    rng = random.Random(seed)
    for p, q in solid: plinth(a, *a.span(p, q), 2.1, rng); siding(a, *a.span(p, q), 2.25, 9.3, rng)
    for p, q in under: plinth(a, *a.span(p, q), 2.1, rng)
    u0, u1 = a.span(w0, w1); siding(a, u0, u1, 9.4, TOPS - .1, rng); a.b((u1 - u0, .3, .3), ((u0 + u1) / 2, 9.34, -.15), WD(.34), .03); a.b((u1 - u0, .26, .42), ((u0 + u1) / 2, TOPS, -.2), CR(.6), .03)


def sides_east():
    P = Prop('ShopSidesDressOutsideEast'); a = Wall(P, 'E')
    run(a, ((7.6, 32.6), (39.4, 48.5)), ((32.6, 39.4),), 7.6, 48.5, 12)
    for z in (8.0, 20.2, 32.1, 39.9, 48.05): pier(a, a.u(z))
    for z in (20.95, 47.3): drain(a, a.u(z))
    for z in (14.2, 26.2): louvre(a, a.u(z), 7.4, 2.8, 1.8)
    for z in (14.2, 28.5, 44): sp.gooseneck(a, a.u(z), 11.2)
    return P


def sides_back():
    P = Prop('ShopSidesDressOutsideBack'); a = Wall(P, 'B'); rng = random.Random(6)
    u0, u1 = a.span(-13.4, -2.6)                                             # the boards are off round the writing, the bare wall stays
    for p, q in ((-25.5, -13.4), (-2.6, 12.8), (21.2, 25.5)): plinth(a, *a.span(p, q), 2.1, rng); siding(a, *a.span(p, q), 2.25, 9.3, rng)
    plinth(a, u0, u1, 2.1, rng); siding(a, u0, u1, 2.25, 6.0, rng)
    for e in (u0, u1): a.b((.26, 3.5, .16), (e, 7.65, -.08), WD(.34), .02)
    a.b((u1 - u0, .24, .18), ((u0 + u1) / 2, 6.0, -.09), WD(.34), .02)
    v0, v1 = a.span(-25.5, 25.5); siding(a, v0, v1, 9.4, TOPS - .1, rng); a.b((51, .3, .3), (0, 9.34, -.15), WD(.34), .03); a.b((51.2, .26, .42), (0, TOPS, -.2), CR(.6), .03)
    for x in (-25.05, -14.2, -1.8, 12.2, 21.8, 25.05): pier(a, a.u(x))
    for x in (-15.0, 11.4): drain(a, a.u(x))
    for x in (-8, 5): sp.gooseneck(a, a.u(x), 11.3)
    u = a.u(17); a.b((9.6, .16, 2.4), (u, 10.5, -1.2), ST(.5), .02, (-7, 0, 0)); a.b((9.6, .34, .1), (u, 10.3, -2.4), S('teal', base=.34, up=.1, jit=0), .02)     # the door's steel hood
    for e in (-1, 1): a.t([(u + e * 4.4, 10.35, -2.2), (u + e * 4.4, 9.55, -.1)], .06, ST(.42), 6)
    louvre(a, a.u(-19.8), 7.4, 3.0, 2.0); louvre(a, a.u(7.8), 7.4, 2.8, 1.8)
    for x in (-22.8, -19.6): ac(a, a.u(x))
    b = At(P, 0, 0, 0, 0)                                                    # bottle crates by the door
    for k, (x, z, y, t) in enumerate(((23.4, 49.6, 0, 4), (23.45, 49.55, 1.02, -6), (2.2, 49.5, 0, -5))):
        s = det.Sub(b, x, y, z, t); c = (BL(.4), YE(.46), BL(.36))[k]
        s.b((1.7, .08, 1.3), (0, .08, 0), c, 0); [s.b((1.7, .22, .07), (0, yy, e * .62), c, 0) for yy in (.2, .56, .9) for e in (-1, 1)]; [s.b((.07, .22, 1.3), (e * .82, yy, 0), c, 0) for yy in (.2, .56, .9) for e in (-1, 1)]; [s.b((.12, .96, .12), (e * .8, .5, f * .6), c, 0) for e in (-1, 1) for f in (-1, 1)]
    return P


def sides_west():
    P = Prop('ShopSidesDressOutsideWest'); a = Wall(P, 'W')
    run(a, ((30.6, 38.6), (45.4, 48.5)), ((38.6, 45.4),), 30.6, 48.5, 33)
    for z in (38.1, 45.9, 48.05): pier(a, a.u(z))
    louvre(a, a.u(34.2), 7.2, 2.8, 1.8); sp.gooseneck(a, a.u(34.2), 11.2); sp.awning(a, a.u(42), 6.6, 4)
    return P


JOBS = [(sides_east, (), 8), (sides_back, (), 12), (sides_west, (), 11)]
