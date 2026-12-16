# The diner's fit-out, inside and out (user 2026-12-15: "do the pump outside area now then the diner"). A 50s lunch car:
# tiled walls with a bright triple strip, framed panels, a pressed-tin ceiling with two fans, quilted steel behind the
# counter, fluted counter front; the empty east side gets a bench with two tables, a pie cooler and a coat stand. Outside:
# fluted steel skirt, enamel panels, rounded corners, awnings, a chrome-edged door canopy. Calm: no new writing, no wires.
# WORLD coordinates: inner faces x 40.5 / 79.5, z -39.5 / -6.5, ceiling 12.2; storeroom x 68.5.., z -17.5..; outer faces
# half a wall further. KIT=dinerdress. Left clear: windows (N x 49..55, 65..71; S x 41.5..47.5), doors (W z -28..-20,
# E z -34..-26, storeroom x 67.5 z -16..-8), the wall stain (W z -16), clipboard (W z -12), both sprays (E z -32 y 10.8;
# outside W z -32 y 7), the menu board (S x 58.6..66.2 y 6.5..9) and the cup shelf.
from ls_pumps_dress import *
from ls_pumps_dress import _fan, _blob
import ls_spawn_dress as sp

TOPD = 12.18
TEAL = lambda b=.34, s=0: S('teal', base=b, up=.05, jit=.02, seed=s)
CHR = lambda b=.74: ST(b)


class Wall(At):
    def __init__(self, P, side):
        o, yaw, self.sg = {'N': ((0, 0, -39.5), 180, -1), 'S': ((0, 0, -6.5), 0, 1), 'W': ((40.5, 0, 0), -90, 1), 'E': ((79.5, 0, 0), 90, -1), 'K': ((67.5, 0, 0), 90, -1), 'B': ((0, 0, -18.5), 0, 1),
                           'ON': ((0, 0, -40.5), 0, 1), 'OS': ((0, 0, -5.5), 180, -1), 'OW': ((39.5, 0, 0), 90, -1)}[side]
        At.__init__(self, P, *o, yaw); self.side = side
    def u(self, w): return w * self.sg
    def span(self, a, b): return tuple(sorted((self.u(a), self.u(b))))


def strip3(a, u0, u1, y, d=.12):
    """the diner's bright triple bead"""
    for k in (-1, 0, 1): a.b((u1 - u0, .07, d + .05), ((u0 + u1) / 2, y + k * .12, -(d + .05) / 2), CHR(), 0)
    a.b((u1 - u0, .34, d), ((u0 + u1) / 2, y, -d / 2), TEAL(.3), 0)


def tiles_(a, u0, u1, top, rng, d=.1):
    """glazed tiles on dark grout: a teal kick, cream field, a checker course, the bead and a cap over them"""
    w = .74; n = max(1, round((u1 - u0) / w)); w = (u1 - u0) / n; rows = max(2, round((top - .42) / .7)); h = (top - .42) / rows
    a.b((u1 - u0, top, .03), ((u0 + u1) / 2, top / 2, -.015), CN(.26), 0); a.b((u1 - u0, .42, d + .06), ((u0 + u1) / 2, .21, -(d + .06) / 2), TEAL(.24), .02)
    for r in range(rows):
        for k in range(n):
            if rng.random() < .012: continue
            sh = TEAL(.36, k) if r == rows - 1 and k % 2 else CR(rng.uniform(.64, .72), k * 3 + r)
            a.b((w - .035, h - .035, d - rng.uniform(0, .012)), (u0 + (k + .5) * w, .42 + (r + .5) * h, -d / 2), sh, 0)
    strip3(a, u0, u1, top + .2); a.b((u1 - u0, .08, .26), ((u0 + u1) / 2, top + .44, -.13), CHR(.6), .02)


def pilaster(a, x, w=.7, d=.34, top=11.4):
    a.b((w, top, d), (x, top / 2, -d / 2), CR(.6), .05); a.b((w + .12, .5, d + .1), (x, .25, -d / 2 - .02), TEAL(.24), .03)
    for e in (-1, 0, 1): a.b((.07, top - 4.4, .05), (x + e * .18, (top + 3.6) / 2 - .3, -d - .015), CHR(), 0)
    for y in (3.5, top - .5): a.b((w + .1, .3, d + .08), (x, y, -d / 2 - .03), CHR(.66), .03)


def frame(a, u0, u1, y0, y1):
    """a moulded panel: two steps of strip, the wall's own paint inside"""
    for m, w, d, sh in ((0, .14, .09, CR(.7)), (.2, .06, .05, CR(.5))):
        for y in (y0 + m, y1 - m): a.b((u1 - u0 - 2 * m, w, d), ((u0 + u1) / 2, y, -d / 2), sh, 0)
        for u in (u0 + m, u1 - m): a.b((w, y1 - y0 - 2 * m, d), (u, (y0 + y1) / 2, -d / 2), sh, 0)


def chalkboard(a, x, y, w=6.1, h=4.0):
    """the dark board a wall weapon's chalk is drawn on, in a steel frame (thinner than the chalk card's gap)"""
    a.b((w, h, .03), (x, y, -.015), RB(.2), 0)
    for e in (-1, 1): a.b((.12, h + .24, .14), (x + e * (w / 2 + .06), y, -.07), CHR(.7), 0); a.b((w, .12, .14), (x, y + e * (h / 2 + .06), -.07), CHR(.7), 0)


DADO = 2.9
INN = {'N': [(40.5, 48.5, 0), (48.5, 55.5, 2.2), (55.5, 64.5, 0), (64.5, 71.5, 2.2), (71.5, 79.5, 0)], 'W': [(-39.5, -28.5, 0), (-19.5, -6.5, 0)], 'E': [(-39.5, -34.5, 0), (-25.5, -18.5, 0)],
       'S': [(40.5, 47.5, 2.2)], 'K': [(-18.5, -16.5, 0)], 'B': [(67.5, 79.5, 0)]}
PIL = {'N': [40.95, 48.0, 56.0, 64.0, 72.0, 79.05], 'W': [-39.05, -28.9, -19.1, -7.0], 'E': [-39.05], 'S': [40.95, 48.0, 67.05], 'B': [79.05]}
PAN = {'N': [(41.6, 47.4), (56.6, 63.4), (72.6, 78.4)], 'W': [(-38.4, -34.3), (-33.7, -29.6), (-18.5, -7.6)], 'E': [(-38.4, -35.2)], 'B': [(68.6, 73.2), (73.8, 78.4)]}


def diner_walls():
    P = Prop('DinerDressWalls'); rng = random.Random(17)
    for side in 'NWESKB':
        a = Wall(P, side)
        for w0, w1, sill in INN[side]: tiles_(a, *a.span(w0, w1), sill or DADO, rng)
        for x in PIL.get(side, ()): pilaster(a, a.u(x))
        for w0, w1 in PAN.get(side, ()): frame(a, *a.span(w0, w1), 3.9, 9.1)
        e0, e1 = {'N': (40.5, 79.5), 'S': (40.5, 67.5), 'W': (-39.5, -6.5), 'E': (-39.5, -18.5), 'K': (-18.5, -6.5), 'B': (67.5, 79.5)}[side]; u0, u1 = a.span(e0, e1); c = (u0 + u1) / 2
        for y, h, d, sh in ((12.02, .32, .62, CR(.66)), (11.78, .2, .44, CR(.56)), (11.62, .14, .3, TEAL(.34)), (11.5, .1, .2, CHR())): a.b((u1 - u0, h, d), (c, y, -d / 2), sh, 0)
    a = Wall(P, 'E'); chalkboard(a, a.u(-22), 6.4)                           # the Grinder's chalk (a wall buy: nothing in front of it)
    PAINT = S('tile', base=.64, up=0, jit=0); a = Wall(P, 'B'); a.b((12, 8.6, .03), (73.5, 7.3, -.015), PAINT, 0); a = Wall(P, 'K')         # the storeroom's grey walls take the room's paint
    for w0, w1, y0 in ((-18.5, -16.2, 3), (-16.2, -7.8, 7.7), (-7.8, -6.5, 3)): u0, u1 = a.span(w0, w1); a.b((u1 - u0, 11.6 - y0, .03), ((u0 + u1) / 2, (y0 + 11.6) / 2, -.015), PAINT, 0)
    c = At(P, 67.5, 0, -18.5, 0); c.b((.72, 11.4, .72), (.06, 5.7, .06), CR(.6), .06); c.b((.84, .5, .84), (.06, .25, .06), TEAL(.24), .03)      # the corner post
    for y in (3.5, 10.9): c.b((.82, .3, .82), (.06, y, .06), CHR(.66), .03)
    for k in (-.18, 0, .18): c.b((.07, 6.8, .05), (.06 + k, 7.2, -.32), CHR(), 0); c.b((.05, 6.8, .07), (-.32, 7.2, .06 + k), CHR(), 0)
    for side, w0, w1 in (('N', 40.5, 79.5), ('W', -39.5, -28.5), ('W', -19.5, -6.5), ('E', -25.5, -18.5), ('E', -39.5, -34.5), ('B', 67.5, 79.5)): a = Wall(P, side); u0, u1 = a.span(w0, w1); a.b((u1 - u0, .16, .14), ((u0 + u1) / 2, 9.55, -.07), CHR(.66), 0)
    return P


def fan_(a, x, z):
    """a ceiling fan: rod, motor drum with a bright band, five blades on irons, a schoolhouse globe"""
    a.add(at(lathe([(0, 0), (.36, .02), (.3, .26), (.07, .34), (.07, 1.5)], 14), (x, 12.2, z), (180, 0, 0)), CHR(.6), True); y = 10.45
    a.add(at(lathe([(0, -.1), (.4, -.1), (.62, .04), (.66, .12), (.66, .3), (.5, .42), (.16, .48), (0, .48)], 18), (x, y, z)), CR(.62), True); a.add(at(lathe([(.665, .14), (.69, .14), (.69, .28), (.665, .28)], 18), (x, y, z)), CHR(), True)
    for k in range(5):
        s = det.Sub(a, x, y + .06, z, k * 72 + 14); s.b((.16, .06, 1.0), (0, 0, -.9), BRS(.5), 0); s.b((.62, .05, 2.5), (0, .03, -2.35), WD(.42, k), 0, (0, 0, 9)); s.b((.4, .07, .3), (0, .0, -1.28), BRS(.5), 0, (0, 0, 9))
    a.add(at(sphere(.36, 14, 8), (x, y - .38, z)), CR(.92), True); a.t([(x + .3, y - .1, z), (x + .3, y - .9, z)], .015, CHR(), 4); a.add(at(sphere(.05, 6, 4), (x + .3, y - .93, z)), BRS(.6), True)


def diner_ceiling():
    """pressed tin: a bead grid with a raised square in every field, two fans, two air grilles"""
    P = Prop('DinerDressCeiling'); a = At(P, 0, 0, 0, 0); Y = 12.19
    def tin(x0, x1, z0, z1):
        nx, nz = round((x1 - x0) / 3), round((z1 - z0) / 3); sx, sz = (x1 - x0) / nx, (z1 - z0) / nz
        for i in range(nx + 1): a.b((.16, .09, z1 - z0), (x0 + i * sx, Y - .045, (z0 + z1) / 2), CR(.62), 0)
        for j in range(nz + 1): a.b((x1 - x0, .09, .16), ((x0 + x1) / 2, Y - .045, z0 + j * sz), CR(.62), 0)
        for i in range(nx):
            for j in range(nz): c = (x0 + (i + .5) * sx, z0 + (j + .5) * sz); a.b((sx - .75, .05, sz - .75), (c[0], Y - .025, c[1]), CR(.54, i + j), 0); a.b((.9, .06, .9), (c[0], Y - .07, c[1]), CR(.64), 0, (0, 45, 0))
    tin(41.1, 78.9, -38.9, -19.1); tin(41.1, 66.9, -19.1, -7.1)
    for x, z in ((52, -27.5), (69, -28)): fan_(a, x, z)
    for x, z in ((60.6, -22.5), (44.6, -27.5)):
        a.b((1.9, .14, 1.9), (x, Y - .1, z), CHR(.5), .02); a.b((1.6, .03, 1.6), (x, Y - .18, z), RB(.1), 0); [a.b((1.6, .05, .14), (x, Y - .2, z - .7 + k * .23), CHR(.66), 0, (30, 0, 0)) for k in range(7)]
    return P


def diner_counter():
    """behind and in front of the counter: quilted steel, a ticket rail, two shelf lamps; fluted front with a foot rail"""
    P = Prop('DinerDressCounter'); a = Wall(P, 'S'); x0, x1, y0, y1 = 48.5, 66.6, 3.34, 6.2
    a.b((x1 - x0, y1 - y0, .04), ((x0 + x1) / 2, (y0 + y1) / 2, -.02), CHR(.52), 0); q = .72
    for k in range(int((x1 - x0) / q)):
        for j in range(int((y1 - y0) / q)):
            for o in (0, .5):
                u, v = x0 + (k + .5 + o) * q, y0 + (j + .5 + o) * q
                if u + q / 2 <= x1 and v + q / 2 <= y1: a.add(at(_pyr(q / 2 - .02, .05), (u, v, -.04)), CHR(.6 + .05 * ((k + j) % 2)), False)
    for y in (y0 + .02, y1): a.b((x1 - x0, .12, .09), ((x0 + x1) / 2, y, -.05), CHR(), 0)
    a.b((x1 - x0, .07, .07), ((x0 + x1) / 2, 9.75, -.1), CHR(.6), 0)
    for k, x in enumerate((50.6, 55.6)):                                      # two reflector lamps over the machine, off the wall
        a.c(.17, .06, (x, 10.6, 0), CHR(.5), 12, FWD); a.t(curve([(x, 10.6, -.05), (x, 10.75, -.5), (x, 10.6, -.95), (x, 10.2, -1.05)]), .045, CHR(.5), 6); a.add(at(lathe([(.08, .46), (.15, .42), (.42, .08), (.46, 0), (.41, .04), (.12, .36)], 16), (x, 9.72, -1.05)), TEAL(.34), True); a.add(at(sphere(.13, 10, 6), (x, 9.82, -1.05)), CR(.95), True)
    # a steel order shelf between the board and the corner, plates on edge
    f = At(P, 0, 0, -16.73, 0)                                                # the customers' side of the counter
    n = 46
    for k in range(n): f.b((.2, 2.5, .07), (45.15 + (k + .5) * 14.7 / n, 1.85, -.05), CHR(.56 + .08 * (k % 2)), 0)
    f.b((15.0, .5, .12), (52.5, .28, -.04), TEAL(.22), 0); strip3(f, 45.0, 60.0, 3.22, .12)
    f.add(tube([V(45.3, .85, -.75), V(59.7, .85, -.75)], .085, 10), CHR(.78), True)
    for k in range(6): x = 45.8 + k * 2.68; f.t([(x, .85, -.75), (x, .62, -.4), (x, .6, -.05)], .05, CHR(.6), 6); f.c(.13, .05, (x, .6, -.04), CHR(.6), 10, FWD)
    for e in (45.3, 59.7): f.add(at(sphere(.14, 10, 6), (e, .85, -.75)), CHR(.8), True)
    return P


def _pyr(r, h):
    """a shallow diamond cushion facing -Z"""
    bm = bmesh.new(); v = [bm.verts.new(c) for c in ((-r, 0, 0), (0, -r, 0), (r, 0, 0), (0, r, 0))]; t = bm.verts.new((0, 0, -h))
    for k in range(4): bm.faces.new((t, v[k], v[(k + 1) % 4]))
    bm.normal_update()
    if bm.faces[0].normal.z > 0 if bm.faces.ensure_lookup_table() is None else False: [f.normal_flip() for f in bm.faces]
    return bm


def chair(a, x, y, z, yaw=0, pitch=0, roll=0):
    """a kitchen-set chair: bent chrome tube, a padded seat and back"""
    s = det.Sub(a, x, y, z, yaw, pitch, roll)
    for e in (-1, 1):
        s.t(curve([(e * .62, 0, .62), (e * .62, .9, .6), (e * .62, 1.72, .56), (e * .62, 2.4, .66), (e * .58, 3.5, .8)], 2), .05, CHR(.76), 6); s.t([(e * .62, 0, -.62), (e * .62, 1.0, -.6), (e * .62, 1.66, -.5), (e * .62, 1.72, .5)], .05, CHR(.76), 6)
        for q in (-.62, .62): s.c(.075, .08, (e * .62, 0, q), BLK(.25), 8)
    s.b((1.36, .24, 1.36), (0, 1.82, 0), TEAL(.36), .09); s.b((1.4, .08, 1.4), (0, 1.69, 0), CHR(.7), .02); s.b((1.3, .95, .2), (0, 3.1, .74), TEAL(.36), .08, (10, 0, 0)); s.b((1.34, .07, .24), (0, 2.6, .66), CHR(.7), .01, (10, 0, 0))


def table(a, x, z, w=2.5, d=2.2):
    a.add(at(lathe([(0, 0), (.82, 0), (.84, .05), (.5, .14), (.16, .26), (.13, .5), (.13, 2.55), (.4, 2.66), (0, 2.66)], 18), (x, .05, z)), CHR(.68), True)
    a.b((w, .14, d), (x, 2.8, z), CR(.74), .05); a.b((w + .06, .05, d + .06), (x, 2.75, z), CHR(.6), .02); a.b((w + .06, .05, d + .06), (x, 2.85, z), CHR(.8), .02); a.b((w - .1, .02, d - .1), (x, 2.885, z), CR(.8), 0)


def setting(a, x, z, seed):
    """what's left on a table: napkin box, sauce bottles, a plate and a cup"""
    rng = random.Random(seed); y = 2.9
    a.b((.4, .5, .3), (x - .7, y + .25, z + .7), CHR(.72), .04); a.b((.24, .3, .02), (x - .7, y + .26, z + .54), CR(.9), 0)
    for k, sh in enumerate((RE(.45), YE(.55))): a.add(at(lathe([(0, 0), (.11, 0), (.12, .3), (.05, .44), (.02, .6), (0, .6)], 10), (x - .3 + k * .28, y, z + .74)), sh, True)
    for k in range(1 + seed % 2): a.add(at(lathe([(0, .02), (.24, .02), (.4, .08), (.42, .1), (.38, .05), (.2, 0), (0, 0)], 18), (x + .4 - k * .9, y, z - .4 + k * .1)), CR(.88), True)
    det.mug(a, x + .8, y, z + .3, CR(.85), rng.uniform(0, 360)); a.b((.06, .02, .5), (x + .86, y + .01, z - .4), CHR(.8), 0, (0, 12, 0))


def diner_bench():
    """the empty east side: a long tufted bench on the storeroom's back wall, two tables, chairs"""
    P = Prop('DinerDressBench'); a = Wall(P, 'B'); u0, u1 = 68.6, 75.0; c, L = (u0 + u1) / 2, u1 - u0
    a.b((L, 1.0, 1.7), (c, .62, -1.05), CR(.6), .03); a.b((L, .22, 1.5), (c, .12, -.95), TEAL(.22), 0)
    for k in range(3): a.b((L + .02, .05, .04), (c, .55 + k * .2, -1.92), CHR(), 0)
    n = 4
    for k in range(n):
        x = u0 + (k + .5) * L / n
        a.b((L / n - .05, .46, 1.9), (x, 1.34, -1.15), TEAL(.36, k), .13)
        for j in range(4): a.b((L / n / 4 - .03, 2.35, .42), (x + (j - 1.5) * L / n / 4, 2.75, -.36), TEAL(.36, j), .1, (-5, 0, 0))
    a.add(tube([V(u0, 4.02, -.36), V(u1, 4.02, -.36)], .13, 10), CHR(.78), True)
    for e in (u0, u1): a.b((.2, 3.9, 1.0), (e, 1.95, -.55), CR(.66), .05); a.b((.2, 1.9, 2.1), (e, .95, -1.1), CR(.66), .05); a.b((.24, .08, 2.15), (e, 1.92, -1.12), CHR(), .02)
    w = At(P, 0, .03, 0, 0)
    for k, x in enumerate((71.8,)): table(w, x, -21.7); setting(w, x, -21.7, k + 1)
    chair(w, 71.7, 0, -23.75, 172)
    f = Wall(P, 'B')                                                         # a sunburst mirror in each wall panel
    for x, r in ((70.9, .72), (76.1, .72)):
        m = det.Sub(f, x, 6.6, -.06, 0)
        for k in range(24): t = k * math.tau / 24; l = (.95, .5)[k % 2]; q = r + l / 2; m.b((.09, l, .05), (math.sin(t) * q, math.cos(t) * q, -.03), (BRS(.6), CHR(.7))[k % 2], 0, (0, 0, -math.degrees(t)))
        m.add(at(cyl(r, .07, 24), (0, 0, 0), FWD), CHR(.6), True); m.add(at(ring_tube(V(0, 0, 0), r, .07, 24, 6, 'Z'), (0, 0, -.07)), BRS(.6), True); m.add(at(cyl(r - .06, .02, 24), (0, 0, -.07), FWD), S('glass', base=.5, up=.2, jit=0), True)
    return P


def pie_cooler(a, x):
    """a glass-fronted pie cooler: curved steel top, lit shelves, cakes and slices"""
    W_, D_ = 2.8, 1.9
    a.b((W_, 1.5, D_), (x, .8, -D_ / 2 - .1), CHR(.56), .06); a.b((W_ - .3, .16, D_ - .2), (x, .08, -D_ / 2 - .1), BLK(.2), 0); [a.b((W_ - .5, .07, .05), (x, .5 + k * .18, -D_ - .12), CHR(.4), 0) for k in range(5)]
    for e in (-1, 1): a.b((.14, 4.2, D_), (x + e * (W_ / 2 - .07), 3.6, -D_ / 2 - .1), CHR(.7), .03)
    a.b((W_ - .2, 4.2, .08), (x, 3.6, -.16), CR(.85), 0); a.b((W_, .9, D_ + .06), (x, 6.1, -D_ / 2 - .12), TEAL(.36), .14); [a.b((W_ + .02, .06, .05), (x, 5.9 + k * .2, -D_ - .16), CHR(), 0) for k in range(3)]
    a.b((W_ - .3, .07, .12), (x, 5.6, -D_ + .1), CR(.97), 0)
    for k in range(4):
        y = 1.62 + k * 1.0; a.b((W_ - .3, .05, D_ - .3), (x, y, -D_ / 2 - .1), CHR(.78), 0)
        if k == 3: continue
        for j in (-1, 1):
            c = (x + j * .62, y + .03, -D_ / 2 - .2); a.add(at(lathe([(0, 0), (.26, 0), (.12, .1), (.5, .16), (.52, .2), (0, .2)], 16), c), CR(.9), True)
            if (k + j) % 3: a.add(at(lathe([(0, .2), (.42, .2), (.44, .24), (.44, .48), (.38, .54), (0, .56)], 16), c), (WD(.5), CR(.8), RE(.4), YE(.6), WD(.34))[(k * 2 + j) % 5], True); [a.add(at(sphere(.07, 6, 4), (c[0] + math.cos(t) * .3, c[1] + .56, c[2] + math.sin(t) * .3)), CR(.92), True) for t in (0, 1.26, 2.5, 3.77, 5.03)]
    a.b((.07, 3.9, .07), (x, 3.55, -D_ - .08), CHR(.8), 0); a.b((.08, .9, .12), (x + .18, 3.4, -D_ - .14), CHR(.8), .02)


def diner_corners():
    """the small pieces: the pie cooler between the windows, a coat stand, a potted plant, the clock over the door"""
    P = Prop('DinerDressCorners'); a = Wall(P, 'N'); pie_cooler(a, a.u(62.6))
    x = a.u(73.2); a.add(at(lathe([(0, 0), (.7, 0), (.72, .06), (.12, .18), (.07, .3), (.07, 6.0), (.12, 6.1), (0, 6.2)], 16), (x, 0, -1.2)), CHR(.6), True)
    for k in range(4):
        s = det.Sub(a, x, 5.5, -1.2, k * 90 + 20); s.t(curve([(0, 0, 0), (0, .1, -.35), (0, .5, -.55), (0, .7, -.4)]), .04, CHR(.7), 6); s.t(curve([(0, -.3, 0), (0, -.36, -.3), (0, -.1, -.45)]), .035, CHR(.7), 6)
    s = det.Sub(a, x, 0, -1.2, 110)
    det.cloth(s, [(5.75, .16, .1, 0, -.42), (5.5, .46, .2, 0, -.46), (4.6, .5, .24, 0, -.48), (3.4, .52, .26, 0, -.5), (2.6, .56, .28, 0, -.5)], 18, 3, .05, 3, TEAL(.26), (True, False), 6)
    s = det.Sub(a, x, 0, -1.2, 250); s.add(at(lathe([(0, .3), (.3, .28), (.34, .06), (.62, .02), (.62, 0), (0, 0)], 18), (0, 6.12, -.35), (12, 0, 0)), WD(.3), True)
    c = Wall(P, 'W'); u = c.u(-24); s = det.Sub(c, u, 10.6, -.02, 0)          # the clock
    s.add(at(lathe([(0, 0), (.98, 0), (1.02, .1), (.96, .2), (.84, .22), (.84, .12), (0, .12)], 28), (0, 0, 0), FWD), CHR(.74), True); s.add(at(cyl(.84, .02, 28), (0, 0, -.12), FWD), CR(.92), True); s.add(at(ring_tube(V(0, 0, 0), .93, .05, 28, 6, 'Z'), (0, 0, -.22)), TEAL(.4), True)
    for k in range(12): t = k * math.tau / 12; s.b((.05, .2 if k % 3 == 0 else .12, .02), (math.sin(t) * .68, math.cos(t) * .68, -.15), BLK(.15), 0, (0, 0, -math.degrees(t)))
    for L, w, t in ((.42, .07, 100), (.62, .045, 222)): q = math.radians(t); s.b((w, L, .02), (math.sin(q) * L * .42, math.cos(q) * L * .42, -.17), BLK(.12), 0, (0, 0, -t))
    s.c(.06, .04, (0, 0, -.16), RE(.45), 10, FWD)
    w_ = At(P, 0, .03, 0, 0)                                                 # an umbrella stand just inside the door, against the wall
    w_.add(at(lathe([(0, 0), (.4, 0), (.42, 1.5), (.46, 1.54), (.38, 1.5), (.36, .1), (0, .1)], 16), (41.35, 0, -18.4)), TEAL(.3), True)
    for k in range(2): w_.t([(41.2 + k * .25, .2, -18.4), (41.05 + k * .5, 2.5, -18.3 - k * .2)], .07, (BLK(.2), RE(.36))[k], 7); w_.t(curve([(41.05 + k * .5, 2.5, -18.3 - k * .2), (41.03 + k * .52, 2.8, -18.3 - k * .2), (41.15 + k * .52, 2.92, -18.2 - k * .2), (41.27 + k * .5, 2.75, -18.2 - k * .2)]), .04, WD(.4), 6)
    return P


def diner_store():
    """the storeroom round the power switch: a plain block dado, a pipe run up its back corner, flour sacks"""
    P = Prop('DinerDressStore'); rng = random.Random(9)
    class SW(Wall):
        def __init__(self, side): o, yaw, self.sg = {'s': ((0, 0, -6.5), 0, 1), 'n': ((0, 0, -17.5), 180, -1), 'w': ((68.5, 0, 0), -90, 1)}[side]; At.__init__(self, P, *o, yaw)
    for side, w0, w1, t in (('s', 68.5, 71.6, 2.95), ('s', 71.6, 76.4, 2.95), ('s', 76.4, 79.5, 2.95), ('n', 68.5, 79.5, 2.95), ('w', -17.5, -16.4, 2.95), ('w', -7.6, -6.5, 2.95)): a = SW(side); blocks(a, *a.span(w0, w1), t, rng, .12, .5)
    a = SW('s')
    for k, (x, y, yaw) in enumerate(((69.9, 0, 8), (70.15, .62, -12), (69.8, 1.22, 20))):
        s = det.Sub(a, x, y + .05, -1.1, yaw); s.add(at(sphere(1, 12, 8), (0, .33, 0)), CR(.6, k)) if False else s.b((1.7, .62, 1.15), (0, .31, 0), S('laminate', base=.62, up=.05, jit=.03, seed=k), .2); s.b((.8, .02, .6), (0, .625, 0), TEAL(.4), 0)
    return P


# ------------------------------------------------------------------ outside
def flutes(a, u0, u1, y0, y1, step=.44):
    """the fluted steel skirt"""
    a.b((u1 - u0, y1 - y0, .05), ((u0 + u1) / 2, (y0 + y1) / 2, -.025), CHR(.4), 0); n = round((u1 - u0) / step); w = (u1 - u0) / n
    for k in range(n): a.b((w * .6, y1 - y0 - .04, .1), (u0 + (k + .5) * w, (y0 + y1) / 2, -.1), CHR(.58 + .05 * (k % 2)), 0)


def enamel(a, u0, u1, y0, y1, pitch=3.3):
    """enamel panels: each a tone of its own, steel joints between"""
    if u1 - u0 < .3: return
    n = max(1, round((u1 - u0) / pitch)); w = (u1 - u0) / n
    for k in range(n): a.b((w - .1, y1 - y0 - .06, .09), (u0 + (k + .5) * w, (y0 + y1) / 2, -.045), S('tile', base=.64, up=0, jit=0), 0)
    for k in range(n + 1): a.b((.09, y1 - y0, .12), (u0 + k * w, (y0 + y1) / 2, -.06), CHR(.6), 0)


def window_trim(a, x, w=6.9, y0=2.55, y1=9.45):
    for e in (-1, 1): a.b((.22, y1 - y0, .3), (x + e * w / 2, (y0 + y1) / 2, -.15), CHR(.7), .03)
    a.b((w + .4, .22, .5), (x, y0, -.25), CHR(.7), .03); a.b((w + .3, .2, .3), (x, y1, -.15), CHR(.7), .03)


def canopy_(a, x, w):
    """the door's flat canopy: rounded ends, three bright lines on its edge, tie rods, two round lamps under it"""
    d, y, r = 3.0, 9.7, 1.0; pts = [(x - w / 2, 0)] + [(x - w / 2 + r - math.cos(t) * r, -d + r - math.sin(t) * r) for t in [k * math.pi / 12 for k in range(7)]] + [(x + w / 2 - r + math.sin(t) * r, -d + r - math.cos(t) * r) for t in [k * math.pi / 12 for k in range(7)]] + [(x + w / 2, 0)]
    a.add(at(ngon_prism(pts, 0, .5), (0, y, 0)), TEAL(.3))
    for k in range(3):
        o = [V(px + (px - x) / abs(px - x) * .02, y + .1 + k * .15, pz - (.02 if pz < -.1 else 0)) for px, pz in pts]; a.add(tube(o, .045, 5), CHR(.8), True)
    a.b((w - .6, .04, d - .5), (x, y - .02, -d / 2), CR(.8), 0)
    for e in (-1, 1):
        u = x + e * (w / 2 - 1.2); a.t([(u, y + .5, -d + .8), (u, 12.2, -.05)], .05, CHR(.76), 6); a.b((.3, .3, .08), (u, 12.2, -.06), CHR(.6), .02); a.c(.14, .05, (u, y + .5, -d + .8), CHR(.6), 10)
        a.add(at(lathe([(0, 0), (.42, 0), (.46, .06), (.46, .12), (0, .12)], 18), (x + e * 2.2, y - .13, -1.5)), CHR(.6), True); a.add(at(lathe([(0, -.1), (.2, -.08), (.36, 0), (0, 0)], 16), (x + e * 2.2, y - .12, -1.5)), CR(.96), True)


def newsbox(a, x, z, sh):
    s = det.Sub(a, x, 0, z, 0)
    for i in (-1, 1): [s.b((.1, 1.2, .1), (i * .6, .6, j * .5), BLK(.25), 0) for j in (-1, 1)]
    s.b((1.5, 2.0, 1.3), (0, 2.15, 0), sh, .07); s.b((1.2, .9, .05), (0, 2.55, -.66), S('glass', base=.4, up=.15, jit=0), 0); s.b((1.04, .66, .02), (0, 2.5, -.645), CR(.8), 0)
    for y in (2.06, 3.04): s.b((1.3, .08, .09), (0, y, -.67), CHR(.7), 0)
    s.b((.7, .08, .12), (0, 1.9, -.72), CHR(.75), .01); s.b((.5, .5, .4), (.35, 3.35, .2), sh, .05); s.b((.2, .05, .02), (.35, 3.45, -.01), CHR(.8), 0)


def diner_outside():
    P = Prop('DinerDressOutside'); rng = random.Random(33)
    for side in ('ON', 'OW'):
        a = Wall(P, side)
        if side == 'ON': solid, under, full = [(40.1, 48.5), (55.5, 64.5), (71.5, 79.9)], [(48.5, 55.5, 2.45), (64.5, 71.5, 2.45)], (40.1, 79.9)
        else: solid, under, full = [(-39.9, -35.8), (-28.2, -28.9), (-19.2, -6.1)], [(-35.8, -28.9, 3.0)], (-39.9, -6.1)
        for w0, w1 in solid + [(p, q) for p, q, _ in under]:
            if abs(w1 - w0) < 1: continue
            u0, u1 = a.span(w0, w1); t = next((h for p, q, h in under if p == w0), 3.0); flutes(a, u0, u1, .4, t); a.b((u1 - u0, .4, .2), ((u0 + u1) / 2, .2, -.1), TEAL(.2), 0)
            if t == 3.0: a.b((u1 - u0, .14, .24), ((u0 + u1) / 2, 3.04, -.12), CHR(.78), .02)
        for w0, w1 in solid:
            if w0 == -19.2:                                                  # round the Coachgun's chalk (a wall buy, z -13..-7)
                enamel(a, *a.span(-19.2, -13.2), 3.12, 9.86, 3); enamel(a, *a.span(-13.2, -6.8), 7.7, 9.86, 3.2); a.b((6.4, .22, .09), (a.u(-10), 3.28, -.045), S('tile', base=.64, up=0, jit=0), 0); chalkboard(a, a.u(-10), 5.5)
            elif w1 - w0 > 1: enamel(a, *a.span(w0, w1), 3.12, 9.86)
        u0, u1 = a.span(*full); c = (u0 + u1) / 2
        enamel(a, u0, u1, 10.74, 12.95, 3.3)
        for y in (9.9, 10.7): a.b((u1 - u0, .1, .3), (c, y, -.15), CHR(.78), .02)
    a = Wall(P, 'ON')
    for x in (52, 68): window_trim(a, x); sp.awning(a, x, 7.4, int(x))
    a = Wall(P, 'OW'); canopy_(a, a.u(-24), 9.6)
    u0, u1 = a.span(-35.7, -28.9)                                             # the sprayed wall keeps its paint, in a steel frame
    for y in (3.2, 9.75): a.b((u1 - u0, .16, .16), ((u0 + u1) / 2, y, -.08), CHR(.66), 0)
    for u in (u0, u1): a.b((.16, 6.7, .16), (u, 6.5, -.08), CHR(.66), 0)
    for e in (-28.6, -19.4): a.b((.3, 9.3, .3), (a.u(e), 4.65, -.15), CHR(.72), .03)
    w = At(P, 0, 0, 0, 0)
    for x, z in ((39.6, -40.4), (80.4, -40.4), (39.6, -5.6)):                # rounded corners, fluted
        w.add(at(lathe([(0, 0), (.62, 0), (.62, 12.95), (0, 12.95)], 16), (x, 0, z)), CHR(.5), True)
        for k in range(16): t = k * math.tau / 16; w.b((.12, 12.9, .07), (x + math.sin(t) * .64, 6.47, z + math.cos(t) * .64), CHR(.7), 0, (0, math.degrees(t), 0))
        for y in (3.04, 9.9, 10.7): w.add(at(lathe([(.64, 0), (.74, 0), (.74, .14), (.64, .14)], 16), (x, y - .07, z)), CHR(.8), True)
    for k, sh in enumerate((BL(.36), YE(.46))): newsbox(a, a.u(-17.3 + k * 1.75), -.95, sh)         # by the door, under the enamel wall
    x = a.u(-32.2)                                                           # a slatted bench
    for e in (-1, 1): a.t(curve([(x + e * 2.2, 0, -1.9), (x + e * 2.2, 1.5, -1.8), (x + e * 2.2, 1.6, -.9), (x + e * 2.2, 3.2, -.45)], 2), .09, BLK(.26), 7); a.t([(x + e * 2.2, 0, -.5), (x + e * 2.2, 1.55, -.8)], .08, BLK(.26), 7)
    for k in range(4): a.b((5.4, .12, .3), (x, 1.72, -1.8 + k * .33), WD(.46, k), .02)
    for k in range(3): a.b((5.4, .3, .1), (x, 2.2 + k * .42, -.72 + k * .1), WD(.44, k + 4), .02, (14, 0, 0))
    a = Wall(P, 'OS')                                                        # the service lane behind: block foot, sheets, the kitchen's air
    for w0, w1, t in ((48.3, 71.6, 2.45), (71.6, 76.4, 2.45), (76.4, 80.3, 2.45), (41, 48.3, 2.3)): blocks(a, *a.span(w0, w1), t, rng, .16, .5, FOOT)
    for w0, w1 in ((48.3, 71.6), (76.4, 80.3)): sheet(a, *a.span(w0, w1), 2.6, 12.9, rng, 1.5)
    x = a.u(56); a.b((2.4, 2.6, 2.0), (x, 5.2, -1.05), CHR(.5), .05); a.add(tube([V(x, 6.4, -1.05), V(x, 12.6, -1.05), V(x, 14.6, -1.9)], .55, 14), CHR(.6), True); [a.b((1.5, .1, 1.3), (x, y, -.7), CHR(.44), .02) for y in (8, 11)]; [a.b((2.0, .1, .05), (x, 4.4 + k * .3, -2.08), CHR(.36), 0, (30, 0, 0)) for k in range(6)]
    x = a.u(63.5); a.b((3.2, 2.6, 1.5), (x, 1.5, -1.0), CHR(.54), .05); a.b((3.4, .2, 1.7), (x, .12, -1.0), CN(.5), .02); s = det.Sub(a, x, 1.5, -1.77, 0); s.c(1.05, .04, (0, 0, 0), RB(.1), 20, FWD); [s.add(at(ring_tube(V(0, 0, 0), r, .03, 20, 4, 'Z'), (0, 0, -.06)), CHR(.6), True) for r in (.3, .55, .8, 1.05)]
    r = At(P, 0, 0, 0, 0)                                                    # on the roof: two air units, seen over the edge from the road
    for x, z in ((50, -30), (72, -24)):
        r.b((4.4, .3, 3.4), (x, 14.1, z), CHR(.36), 0); r.b((4.0, 2.2, 3.0), (x, 15.3, z), CHR(.54), .08); [r.b((3.4, .07, .05), (x, 14.6 + k * .24, z - 1.53), CHR(.4), 0) for k in range(7)]; r.add(at(lathe([(0, 0), (.9, 0), (.9, .3), (0, .3)], 18), (x - .6, 16.4, z)), CHR(.44), True)
    return P


JOBS = [(diner_walls, (), 10), (diner_ceiling, (), 8), (diner_counter, (), 8), (diner_bench, (), 10), (diner_corners, (), 14), (diner_store, (), 7), (diner_outside, (), 14)]
