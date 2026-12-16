# The motel's two fronts over the pool (user 2026-12-16: "large open places like by the pool we dont need as much detail").
# Only what is seen from the court: bay piers, a block foot, bands over and under the windows, the gallery's joists, a tired
# eave. No backs, no roof tops. WORLD coordinates: north front z -16 (x 84..140), east front x 140 (z -16..44); gallery
# y 9.5..10 out to z -11 / x 135; parapet top 19.9. KIT=moteldress. Units are 11 wide at x 96 (up), 112, 124; z -4, 8, 20, 32.
from ls_shopsides_dress import *
from ls_shopsides_dress import _fan, _blob

TOPM = 19.9


class Wall(At):
    def __init__(self, P, side):
        o, yaw, self.sg = {'N': ((0, 0, -16), 180, -1), 'E': ((140, 0, 0), 90, -1)}[side]
        At.__init__(self, P, *o, yaw)
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


def bay(a, u, y0=0):
    for p, q in ((y0, 9.45), (10.0, TOPM - .5)):
        if q > p: a.b((.8, q - p, .3), (u, (p + q) / 2, -.15), CR(.5), .04); a.b((1.0, 1.5 if p < 1 else .5, .42), (u, p + (.75 if p < 1 else .25), -.21), CN(.42), .05)
    a.b((1.0, .3, .42), (u, TOPM - .75, -.21), CR(.5), .04)


def bare(a, x, y, rx, ry, seed):
    """plaster fallen off: the block wall shows, a ragged lip round it"""
    rng = random.Random(seed); b = _blob(rng, 0, 0, rx, ry, 13); a.add(at(_fan(b, 0), (x, y, -.03)), CN(.3))
    for p, q in zip(b, b[1:] + b[:1]): a.b((math.hypot(q[0] - p[0], q[1] - p[1]) + .05, .12, .07), (x + (p[0] + q[0]) / 2, y + (p[1] + q[1]) / 2, -.035), CR(.5), 0, (0, 0, math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))))
    for r in range(int(ry * 2 / .6)):
        yy = -ry + .3 + r * .6; w = rx * math.sqrt(max(0, 1 - (yy / ry) ** 2)) * .8; u = -w + (.6 if r % 2 else 0)
        while u < w - .5: a.b((1.1, .5, .05), (x + u + .5, y + yy, -.05), CN(.42), 0); u += 1.2


def front(side, w0, w1, bays, foot, joists, seed, holes):
    P = Prop('MotelDressOutside' + {'N': 'North', 'E': 'East'}[side]); a = Wall(P, side); rng = random.Random(seed); u0, u1 = a.span(w0, w1); c = (u0 + u1) / 2
    for p, q in foot: f0, f1 = a.span(p, q); plinth(a, f0, f1, 1.3, rng)
    for u, low in bays: bay(a, a.u(u), 0 if low else 20)
    for y, h, d, sh in ((8.55, .3, .2, CR(.5)), (9.2, .5, .34, WD(.26)), (17.9, .26, .2, CR(.5)), (TOPM - .35, .4, .46, CR(.5)), (TOPM - .02, .14, .7, ST(.36))): a.b((u1 - u0, h, d), (c, y, -d / 2), sh, 0)
    j0, j1 = a.span(*joists); n = round((j1 - j0) / 3)                          # the gallery's joists and its rusty edge
    for k in range(n + 1): a.b((.24, .44, 4.7), (j0 + (j1 - j0) * k / n, 9.22, -2.5), WD(.26), 0)
    a.b((j1 - j0, .62, .12), ((j0 + j1) / 2, 9.6, -5.08), ST(.36), 0)
    n = round((u1 - u0) / 4)
    for k in range(n): a.b((.2, .5, .56), (u0 + (k + .5) * (u1 - u0) / n, TOPM - .72, -.28), WD(.26), 0)      # eave brackets
    for x, y, rx, ry, s in holes: bare(a, a.u(x), y, rx, ry, s)
    for x in ({'N': (105.3,), 'E': (2.9, 38.9)}[side]): v = a.u(x); a.t([(v, TOPM - .5, -.32), (v, 1.2, -.32), (v, .5, -.5), (v, .25, -.8)], .14, ST(.36), 8); [a.b((.42, .12, .44), (v, y, -.24), ST(.36), 0) for y in (3.4, 7.8, 13, 17.2)]
    return P


JOBS = [(front, ('N', 84, 139.6, ((84.5, 1), (106, 1), (118, 1), (130, 1)), ((99.4, 106), (117.6, 118.6), (129.4, 130.3), (84, 90.8)), (85, 140), 4, ((103.3, 14.6, 1.3, 2.0, 5),)), 6),
        (front, ('E', -15.6, 44, ((-10, 1), (2, 1), (14, 1), (26, 1), (38, 1), (43.5, 1)), ((-12, -9.4), (1.6, 2.6), (13.6, 14.6), (25.6, 26.6), (37.6, 44)), (-10.5, 43.5), 8, ((41, 6.2, 1.7, 1.5, 9),)), 6)]
