# The inside of Blackwell, dressed (user 2026-12-16: "we did the depth and reskin of the map1 so can we do the same but
# just for the inside of map2 ... it already has alot of depth so some things dont need as much work"). Adds to the map,
# replaces nothing: wall orders, ceilings, furniture against the walls, per room as much as it needed. Underground stays.
# Each room = <Room>Walls (flat, no collision) + <Room>Items (its boxes in BOXES). Left clear: zombie windows (4 studs),
# hatches, doors, wall buys, graffiti, pickups. Pieces: bw_dress_kit. Export: bw_dress_export.py.
from bw_dress_kit import *
from bw_dress_kit import _ring
import bw_props_a as A, bw_props_b as Bp


# ------------------------------------------------------------------ scrub room
def scrub_walls():
    P = Prop(N_ + 'ScrubWalls'); rng = random.Random(1); sh, ft, cp = PT(.62), PT(.34), PT(.5)
    for side, us in (('N', (-60.2, -53.2, -44.8, -37.8)), ('S', (-51, -37.8)), ('W', (74, 79, 93, 98)), ('E', (73.8, 80.8, 91.2, 98))):
        a = W(P, 'scrub', side); [pier(a, a.u(x), 0, 13.4, sh, ft, 1.2, .46, cp) for x in us]
        u0, u1 = a.span(*((-61, -37) if side in 'NS' else (73, 99))); c = (u0 + u1) / 2
        a.b((u1 - u0, .5, .62), (c, 13.72, -.31), cp); a.b((u1 - u0, .3, .36), (c, 13.32, -.18), cp)
    a = W(P, 'scrub', 'E'); broken(a, a.u(95), 9.6, 1.9, 1.5, 4, PT(.62)); a = W(P, 'scrub', 'N'); broken(a, a.u(-41.2), 9.9, 1.7, 1.2, 9, PT(.62))
    a = W(P, 'scrub', 'W'); pipes(a, 74.8, 92.2, 12.4, PT(.4), .16, 2, 4.5, 80.0)
    c = ceil(P, 'scrub'); [beam(c, 'x', z, -61, -37, sh, .9, .8, cp) for z in (79, 92.6)]
    duct(c, -41.5, 73.02, 98.98, 12.1, 2.0, 1.3); lath(c, -54, 96, 2.6, 1.7, rng, PT(.5))
    return P


def autoclave(a, u):
    """a steam steriliser: jacketed drum on an iron stand, a dished door with a spoked wheel, gauges, pipes into the wall"""
    r = 1.35; y = 3.3
    for e in (-1, 1):
        for z in (-.5, -2.0): a.b((.24, 2.3, .24), (u + e * .95, 1.15, z), IR(.46)); a.b((.5, .12, .5), (u + e * .95, .06, z), IR(.4))
        a.b((.16, .16, 1.6), (u + e * .95, .8, -1.25), IR(.46))
    a.b((2.2, .16, .16), (u, .8, -2.0), IR(.46)); a.b((2.5, .3, 2.0), (u, 2.2, -1.25), IR(.44))
    a.add(at(cyl(r, 2.1, 16), (u, y, -.2), FWD), ST(.62), True)
    for z in (-.5, -1.25, -2.0): a.add(at(cyl(r + .07, .16, 16), (u, y, z + .08), FWD), BS(.5), True)
    a.add(at(lathe([(0, .42), (.6, .36), (1.1, .2), (1.42, 0), (1.42, -.16), (0, -.16)], 16), (u, y, -2.36), FWD), ST(.7), True)
    wheel(a, u, y, -3.0, .78, IR(.5)); a.c(.16, .5, (u, y, -2.62), BS(.55), 8, FWD)
    for k in range(8): t = k * math.tau / 8; a.b((.2, .34, .24), (u + math.cos(t) * 1.4, y + math.sin(t) * 1.4, -2.45), BS(.5), 0, (0, 0, math.degrees(t) - 90))
    for e in (-1, 1):
        a.t([(u + e * .5, y + 1.2, -.9), (u + e * .5, 5.9, -.9), (u + e * .5, 6.1, -.7), (u + e * .5, 6.1, 0)], .1, BS(.5), 6); a.c(.2, .1, (u + e * .5, 6.1, 0), IR(.4), 8, FWD)
        a.c(.36, .16, (u + e * .5, 5.35, -.92), BS(.5), 12, FWD); a.c(.3, .02, (u + e * .5, 5.35, -1.08), PL(.9), 12, FWD); a.b((.04, .24, .02), (u + e * .5 + .04, 5.42, -1.11), IR(.2), 0, (0, 0, -30 * e))
    a.hold('Autoclave', u - 1.5, u + 1.5, 5.6, 3.0)


def scrub_items():
    P = Prop(N_ + 'ScrubItems'); rng = random.Random(2); a = W(P, 'scrub', 'N')
    autoclave(a, a.u(-58.2)); autoclave(a, a.u(-55.0)); shelf(a, a.u(-41.3), 5.2, 7.0, ST(.5), 1.5, 4, linen(rng), 'Linen')
    t = a.u(-49); a.b((5.4, .14, 1.9), (t, 2.9, -1.0), ST(.66)); a.b((5.0, .1, 1.6), (t, .8, -1.0), ST(.5))                  # a steel prep table under the window
    for e in (-1, 1):
        for z in (-.2, -1.8): a.b((.14, 2.9, .14), (t + e * 2.55, 1.45, z), ST(.56))
    for x, w_, h_ in ((-50.8, 1.5, .34), (-48.9, 1.1, .5)): a.b((w_, h_, .9), (a.u(x), 2.97 + h_ / 2, -1.0), ST(.74), 0, (0, 8, 0)); a.b((w_ + .08, .07, .98), (a.u(x), 3.0 + h_, -1.0), ST(.6), 0, (0, 8, 0))
    for k in range(4): z = -.7 - (k % 2) * .4; a.c(.14, .4, (a.u(-47.8 + k * .4), 2.97, z), GL(.6) if k % 2 else OK(.4), 7); a.c(.06, .14, (a.u(-47.8 + k * .4), 3.37, z), PL(.8), 6)
    a.hold('PrepTable', t - 2.7, t + 2.7, 3.2, 2.0)
    a = W(P, 'scrub', 'W')                                                        # gowns on their pegs by the observation glass
    a.b((3.6, .5, .12), (95.5, 6.6, -.14), OK(.4)); a.b((3.8, .12, .5), (95.5, 6.92, -.28), OK(.4))
    for k in range(4):
        x = 94.1 + k * .94; a.t([(x, 6.55, -.2), (x, 6.5, -.5), (x, 6.72, -.56)], .05, BS(.5), 5)
        if k != 2: a.b((.9, .16, .3), (x, 6.2, -.42), CV(.72)); cloth(a, x, 6.2, .9, 3.4 + (k % 2) * .5, CV(.72 if k else .6), rng, -.42, 4)
    a.put(A.med_cart(3), 76.5, None, 0, 8, 'MedCart')
    a = W(P, 'scrub', 'E'); a.put(A.iv_stand(1), a.u(93.0), 1.3, 0, 30); a.put(A.bedside_cabinet(2), a.u(96.0), None, 0, 0, 'Cabinet')
    return P


# ------------------------------------------------------------------ electrotherapy suite
def suite_walls():
    P = Prop(N_ + 'SuiteWalls'); rng = random.Random(3); lo, up, ft, cp = TL(.7), PL(.56), PT(.34), PL(.66)
    for side, us in (('N', (-108.1, -97.5, -89.6, -82.3, -75.0, -63.9)), ('S', (-108.1, -96.0, -89.5, -77.2, -63.9)), ('W', (50, 69.2, 83, 98.1)), ('E', (50, 64.9, 78.8, 93.2, 98.1))):
        a = W(P, 'suite', side)
        for x in us: pier(a, a.u(x), 0, 13.3, lo, ft, 1.6, .5, TL(.6)); pier(a, a.u(x), 15.05, 26.6, up, cp, 1.5, .5, cp)
        xs = sorted(a.u(x) for x in us)
        for u0, u1 in zip(xs, xs[1:]):
            w = u1 - u0 - 1.6; c = (u0 + u1) / 2
            if w < 4.5: continue
            if side in 'NW': n = 2 if w > 11 else 1; [blind(a, c + (k - (n - 1) / 2) * w / n, 3.9, 17.4, 24.6, PL(.7), rng) for k in range(n)]
            else: mould(a, u0 + 1.5, u1 - 1.5, 16.4, 25.4, cp)
    a = W(P, 'suite', 'E'); broken(a, a.u(57.2), 11.2, 2.6, 1.4, 6, PL(.62)); a = W(P, 'suite', 'S'); broken(a, a.u(-83.4), 20.8, 3.4, 2.6, 8, PL(.62))
    a = W(P, 'suite', 'N'); pipes(a, -106, -65, 12.5, IR(.5), .2, 2, 6.5)
    return P


def fin(a, u, d=3.4, h=7.2):
    """a tiled bath partition with a rounded cap and a nickel post"""
    a.b((.5, h, d), (u, h / 2, -d / 2), TL(.74)); a.b((.62, .9, d + .06), (u, .45, -d / 2), PT(.36)); a.b((.66, .26, d + .1), (u, h + .1, -d / 2), TL(.6)); a.b((.56, .5, d + .03), (u, 5.2, -d / 2), PT(.42))
    for y in range(2, 7): a.b((.53, .035, d + .015), (u, y, -d / 2), TL(.5))
    a.c(.16, h + .5, (u, 0, -d - .1), ST(.66), 8); a.add(at(sphere(.26, 8, 6), (u, h + .62, -d - .1)), BS(.5), True)
    a.hold('BathFin', u - .33, u + .33, h + .3, d + .2)


def suite_items():
    P = Prop(N_ + 'SuiteItems'); rng = random.Random(7); a = W(P, 'suite', 'N')
    a.put(Bp.transformer_cage(), a.u(-103.2), 3.4, 0, 0, 'Transformer')
    for k, x in enumerate((-86.0, -78.7)): a.put(Bp.hydro_tub(k, k == 0), a.u(x), 4.6, 0, 180, 'Tub%d' % k); a.put(Bp.control_panel(), a.u(x), 0, 3.6)
    for x in (-82.3, -75.0): fin(a, a.u(x), 5.0)
    a.put(A.pharmacy_shelf(3), a.u(-69.6), None, 0, 0, 'Pharmacy')
    a = W(P, 'suite', 'W'); a.put(Bp.switchboard(), 76.0, 0, 0, 0, 'Switchboard')
    for x in (70.9, 81.1): a.t([(x, 10.4, -.5), (x, 12.6, -.5), (x, 12.8, -.3), (x, 12.8, 0)], .16, IR(.5), 6); a.c(.32, .12, (x, 12.8, 0), IR(.4), 8, FWD)
    a.put(A.lockers(4, 5), 54.0, None, 0, 0, 'Lockers')
    a = W(P, 'suite', 'S')                                                         # a recovery bay: two beds behind curtains (a third by the desk walled off the corner)
    for k, x in enumerate((-92.7, -85.6), 1):
        u = a.u(x); a.put(A.iron_bed(30 + k, k != 1), u, 4.2, 0, 180 + (0, 0, 7)[k], 'Bed%d' % k)
        a.t([(u - 2.7, 8.6, -.02), (u - 2.7, 8.6, -6.6), (u + 2.7, 8.6, -6.6), (u + 2.7, 8.6, -.02)], .08, ST(.6), 6)
        for e in (-1, 1): a.c(.2, .1, (u + e * 2.7, 8.6, 0), ST(.5), 8, FWD); a.t([(u + e * 2.7, 8.6, -6.6), (u + e * 2.7, 13.0, 0)], .035, ST(.5), 4)
        for e, z in (((1, -1.7), (-1, -1.9)), ((1, -1.8),), ((-1, -1.9),))[k]: cloth(At(P, *a.pt(u + e * 2.7, 0, z), a.yaw + 90), 0, 8.5, 2.2, 6.9, CV(.62, k), rng, 0, 6)
    a.put(A.bedside_cabinet(4), a.u(-96.6), None, 0, 0, 'Bedside'); a.put(A.gurney(21), a.u(-79.4), 2.2, 0, 90, 'Gurney')
    a = W(P, 'suite', 'E'); a.put(A.pharmacy_shelf(5), a.u(57.6), None, 0, 0, 'Cabinet'); a.put(A.med_cart(6), a.u(68.0), None, 0, -6, 'MedCart'); a.put(A.iv_stand(4), a.u(71.0), 1.4)
    return P


# ------------------------------------------------------------------ operating theatre
def theatre_walls():
    P = Prop(N_ + 'TheatreWalls'); rng = random.Random(4); lo, up, ft, cp = TL(.7), PL(.54), ST(.4), PL(.64)
    for side, us, ux in (('N', (-34.1, -28.2, -13.4, 7.2, 19, 30.4, 34.1), (-34.1, -28.4, -17.6, -6, 5, 19, 30.4, 34.1)), ('S', (-34.1, -10, 0, 10, 34.1), (-26.2, -13, 0, 13, 26.2)),
                         ('W', (50, 59, 70, 80), (50, 62, 74, 86, 98)), ('E', (50, 59, 70, 81, 98), (50, 62, 74, 86.6, 98))):
        a = W(P, 'theatre', side)
        for x in us: pier(a, a.u(x), 0, 13.4, lo, ft, 1.4, .46, TL(.6))
        for x in ux: pier(a, a.u(x), 16.2, 28.6, up, cp, 1.5, .5, cp)
        for x0, x1 in zip(ux, ux[1:]):
            if side == 'N' and x1 - x0 < 13 and x0 != -17.6 or side == 'E' and x0 == 86.6: continue
            if x1 - x0 > 9: u0, u1 = a.span(x0, x1); mould(a, u0 + 1.5, u1 - 1.5, 18.0, 27.2, cp)
    a = W(P, 'theatre', 'E'); broken(a, a.u(64.5), 10.8, 2.3, 1.4, 3, PL(.6)); broken(a, a.u(80.4), 22.5, 2.6, 2.4, 13, PL(.6)); a = W(P, 'theatre', 'S'); pipes(a, -9, 9, 11.6, ST(.56), .18, 2, 5)
    return P


def light_box(a, u, n=3):
    """an X-ray viewer: steel case, ground-glass panes, films still clipped in"""
    a.b((n * 1.7 + .4, 2.5, .4), (u, 6.1, -.3), ST(.5)); a.b((n * 1.7 + .6, .18, .56), (u, 7.4, -.36), ST(.4)); a.b((n * 1.7 + .6, .18, .56), (u, 4.82, -.36), ST(.4))
    for k in range(n):
        x = u + (k - (n - 1) / 2) * 1.7; a.b((1.5, 2.0, .05), (x, 6.1, -.51), PL(.86)); a.b((.3, .12, .12), (x, 7.12, -.56), BS(.5))
        if k == 1: continue
        a.b((1.15, 1.5, .03), (x, 6.2, -.55), GL(.16), 0, (0, 0, 3 - k * 2))
        for j in range(-2, 3):
            for e in (-1, 1): a.b((.5 - abs(j) * .07, .07, .02), (x + e * .27, 6.2 + j * .2, -.575), GL(.62), 0, (0, 0, e * 14))


def theatre_items():
    P = Prop(N_ + 'TheatreItems'); a = W(P, 'theatre', 'E')
    a.put(A.pharmacy_shelf(7), a.u(54.5), None, 0, 0, 'Cabinet1'); a.put(A.pharmacy_shelf(8), a.u(75.6), None, 0, 0, 'Cabinet2')
    a = W(P, 'theatre', 'W'); light_box(a, 64.6, 4); a.b((6.6, .16, 1.3), (64.6, 3.1, -.75), ST(.62)); a.b((6.6, .5, .12), (64.6, 2.8, -1.3), ST(.5))
    for e in (-1, 1): a.b((.2, 3.0, 1.1), (64.6 + e * 3.1, 1.5, -.7), ST(.5))
    a.hold('ViewBench', 61.3, 67.9, 3.3, 1.5); a.put(A.pharmacy_shelf(9), 54.5, None, 0, 0, 'Cabinet3')
    for k in range(3): x = 72.2 + k * 1.3; a.c(.5, 1.5, (x, 0, -.9), ST(.62), 12); a.c(.54, .1, (x, 1.5, -.9), ST(.7), 12); a.c(.2, .3, (x, 1.55, -.9), IR(.4), 8)   # dressing drums
    a.hold('Drums', 71.6, 75.4, 1.8, 1.5)
    a = W(P, 'theatre', 'N'); autoclave(a, -17.6); autoclave(a, 18.9 - 3.6)
    a.put(A.gurney(31), 24.6, 2.0, 0, 90, 'Gurney'); a.put(A.curtain_screen(9, 5.0), -31.2, 2.6, 0, 14, 'Screen')
    c = At(P, 0, 0, 0); c.put(A.iv_stand(6), 3.4, -60.6, 0, 20); c.put(A.iv_stand(7), -3.6, -67.8, 0, -50)           # round the table: drips, the gas cart, a kick bucket
    for k, (x, sh) in enumerate(((-3.4, PT(.4)), (-2.65, IR(.5)))): c.c(.32, 3.4, (x, .3, 56.6), sh, 10); c.add(at(lathe([(.32, 0), (.22, .26), (.1, .34), (.1, .6)], 10), (x, 3.7, 56.6)), sh, True); c.b((.3, .16, .3), (x, 4.35, 56.6), BS(.5))
    c.b((1.8, .2, 1.0), (-3.0, .3, 56.6), IR(.42)); c.b((1.7, .1, .1), (-3.0, 2.4, 56.22), IR(.42)); c.solid('GasCart', [(-3.9, 0, 56.0), (-2.1, 4.4, 57.2)])
    for e in (-1, 1):
        for f in (-1, 1): c.add(at(cyl(.2, .12, 8), (-3.0 + e * .8, .2, 56.6 + f * .4), (0, 0, 90)), IR(.3))
    c.add(at(lathe([(0, .1), (.5, .1), (.62, .9), (.66, .9), (.54, .04), (0, .04)], 12), (2.5, 0, 66.4)), ST(.6), True)
    return P


# ------------------------------------------------------------------ chapel
def lancet(a, u, w, y0, ys, sh, field):
    """a blind gothic arch: rolls round a sunk field, little capitals at the springing, a sill"""
    def path(k):
        r = w * k; pts = [(u - r / 2, y0), (u - r / 2, ys)]
        for i in range(1, 8): t = math.radians(60 * i / 7); pts.append((u + r / 2 - r * math.cos(t), ys + r * math.sin(t)))
        return pts + [(2 * u - x, y) for x, y in reversed(pts[:-1])]
    flat(a, path(.93), -.03, field)
    for k, z, r, n in ((1.0, -.2, .24, 8), (.86, -.12, .11, 6), (1.16, -.1, .1, 6)): a.t([(x, y, z) for x, y in path(k)], r, sh, n)
    for e in (-1, 1): a.b((.8, .36, .6), (u + e * w / 2, ys, -.3), sh); a.b((.66, .2, .5), (u + e * w / 2, ys - .28, -.25), sh); a.b((.8, .5, .6), (u + e * w / 2, y0 + .25, -.3), sh)
    a.b((w + 1.6, .3, .8), (u, y0 - .12, -.4), sh); a.b((w + 1.1, .26, .5), (u, y0 - .4, -.25), sh)


def brace(a, u, y0, y1, out, sh):
    """a curved roof brace off the wall: post, arched spandrel, a pendant boss at its tip"""
    n = 9; arc = []
    for i in range(n + 1): t = math.radians(90 * i / n); arc.append((-.5 - (out - .6) * (1 - math.cos(t)), y0 + 1.0 + (y1 - y0 - 2.4) * math.sin(t)))
    for (z0, q0), (z1, q1) in zip(arc, arc[1:]): a.add(hull([V(u + e * .4, q, z) for e in (-1, 1) for z, q in ((z0, q0), (z1, q1), (z0 + .35, q0 + .95), (z1 + .35, q1 + .95))]), sh)
    a.b((.9, y1 - y0, .7), (u, (y0 + y1) / 2, -.35), sh); a.b((.8, .8, out), (u, y1 - .4, -out / 2), sh); a.b((1.1, .9, .9), (u, y1 - .6, -out + .1), sh)
    a.add(at(lathe([(0, 0), (.1, 0), (.42, .7), (0, .7)], 8), (u, y1 - 1.75, -out + .1)), sh); a.add(at(sphere(.24, 8, 6), (u, y1 - 1.85, -out + .1)), BS(.45), True)
    a.b((1.2, .4, 1.0), (u, y0 - .1, -.5), sh); a.b((.9, .5, .7), (u, y0 - .5, -.35), sh)


def chapel_walls():
    P = Prop(N_ + 'ChapelWalls'); rng = random.Random(6); sh, ft, cp = PL(.52), OK(.3), PL(.6)
    for side, us, up in (('W', (-34, -15.6, -1.4, 18.6), (-28, -15.6, -1.4, 18.6)), ('E', (-34, -14.2, -1.2, 11.6, 25.4), (-28, -14.2, -1.2, 11.6, 24.4))):
        a = W(P, 'chapel', side)
        for x in us: pier(a, a.u(x), 0, 13.4, sh, ft, 1.5, .55, cp)
        for x in up: brace(a, a.u(x), 15.9, 29.0, 5.4, OK(.36))
    a = W(P, 'chapel', 'W')
    for z in (-24.8, -8.5): lancet(a, z, 4.4, 5.6, 8.6, PL(.66), PL(.36))
    for z in (-21.8, -8.5, 8.6): lancet(a, z, 4.8, 16.4, 21.6, PL(.6), PL(.34))
    a = W(P, 'chapel', 'S')
    for x in (147.4, 162.6): pier(a, a.u(x), 0, 13.4, sh, ft, 1.5, .55, cp)
    for x in (146.2, 163.8): lancet(a, a.u(x), 4.6, 16.4, 21.6, PL(.6), PL(.34))
    a = W(P, 'chapel', 'E'); broken(a, a.u(18.4), 9.4, 2.2, 2.2, 5, PL(.62)); crumbs(a, a.u(18.4), 3.4, 2.4, PL(.6), rng)
    return P


def confessional(a, u):
    """an oak confessional: priest's door between two curtained stalls, pierced panels, a stepped cornice, a small cross"""
    w, h, d = 7.6, 8.4, 2.3; s = OK(.36); t = OK(.46); rng = random.Random(3)
    a.b((w, h, .2), (u, h / 2, -.12), s); a.b((w + .3, .6, d + .2), (u, .3, -d / 2 - .1), OK(.28)); a.b((w, .2, d), (u, h - .1, -d / 2), s)
    for x in (-w / 2, -w / 6, w / 6, w / 2): a.b((.4, h, d), (u + x, h / 2, -d / 2), s); a.b((.5, .4, .16), (u + x, 7.0, -d - .06), t); a.c(.13, 5.6, (u + x, 1.0, -d - .08), t, 8)
    for k, (hh, p) in enumerate(((.4, .2), (.3, .5), (.36, .8))): a.b((w + p, hh, d + p / 2), (u, h + .2 + (0, .35, .68)[k], -(d + p / 2) / 2), t if k != 1 else s)
    a.b((2.0, 5.9, .16), (u, 3.6, -d + .12), t); a.b((1.5, 2.2, .1), (u, 2.0, -d), s); a.b((1.5, 2.3, .06), (u, 5.0, -d + .02), OK(.12))
    for i in range(5):
        for e in (-1, 1): a.b((.06, 2.3, .05), (u - .4 + i * .2, 5.0, -d - .03 - e * .012), t, 0, (0, 0, 25 * e))
    a.add(at(sphere(.13, 8, 6), (u + .8, 3.4, -d - .06)), BS(.6), True)
    for e in (-1, 1): x = u + e * w / 3; a.t([(x - 1.05, 6.6, -d + .25), (x + 1.05, 6.6, -d + .25)], .06, BS(.5), 6); cloth(a, x + (.4 if e > 0 else 0), 6.6, 1.2 if e > 0 else 2.0, 5.4, CV(.3), rng, -d + .3, 5); a.b((2.1, .14, 1.0), (x, 1.7, -.8), t)
    a.b((.8, .3, .6), (u, h + 1.2, -d / 2), t); a.b((.2, 1.5, .2), (u, h + 1.9, -d / 2), t); a.b((.95, .2, .2), (u, h + 2.1, -d / 2), t)
    a.hold('Confessional', u - w / 2, u + w / 2, 9.4, d + .2)


def pulpit(a, u, out):
    """an octagonal oak pulpit on a turned stem, panelled sides, a reading desk"""
    o8 = math.pi / 8; s = OK(.38); t = OK(.48)
    a.add(at(lathe([(0, 0), (1.5, 0), (1.5, .3), (1.1, .5), (.7, .9), (.62, 2.0), (1.0, 2.5), (1.7, 3.1), (1.9, 3.2), (1.9, 3.5), (0, 3.5)], 8, False, o8), (u, 0, -out)), s)
    a.add(at(lathe([(1.5, 3.5), (1.75, 3.5), (1.75, 6.3), (1.5, 6.3), (1.5, 3.5)], 8, False, o8), (u, 0, -out)), s); a.add(at(lathe([(1.45, 6.3), (2.05, 6.3), (2.05, 6.6), (1.45, 6.6), (1.45, 6.3)], 8, False, o8), (u, 0, -out)), t)
    for k in range(8):
        m = At(a.P, *a.pt(u, 0, -out), a.yaw + k * 45); r = 1.75 * math.cos(o8); m.b((1.0, 2.0, .08), (0, 4.9, -r - .03), t); m.b((.7, 1.6, .06), (0, 4.9, -r - .07), s); m.c(.09, 2.9, (1.75 * math.sin(o8), 3.5, -r), t, 6)
    a.b((1.5, .12, 1.1), (u, 7.05, -out - 1.5), t, 0, (24, 0, 0)); a.b((.2, .7, .2), (u, 6.75, -out - 1.5), t); a.b((1.2, .22, .8), (u, 7.22, -out - 1.5), PL(.78), 0, (24, 4, 0))
    a.hold('Pulpit', u - 1.9, u + 1.9, 6.8, out + 1.9, out - 1.9)


def candles(a, u):
    """an iron votive stand, three tiers of burnt-down candles"""
    rng = random.Random(8)
    for e in (-1, 1): a.b((.12, 3.4, .12), (u + e * 1.6, 1.7, -.9), IR(.46)); a.b((.14, .12, 1.4), (u + e * 1.6, .08, -.9), IR(.46)); a.b((.1, .12, 1.3), (u + e * 1.6, 2.86, -.95), IR(.46), 0, (48, 0, 0))
    for k in range(3):
        y, z = 2.4 + k * .5, -1.4 + k * .45; a.b((3.4, .08, .4), (u, y, z), IR(.5)); a.b((3.4, .16, .05), (u, y + .04, z - .2), BS(.45))
        for i in range(9):
            h = rng.uniform(.1, .5)
            if rng.random() > .2: a.c(.1, h, (u - 1.45 + i * .36, y + .04, z), PL(.88), 6); a.b((.02, .07, .02), (u - 1.45 + i * .36, y + .07 + h, z), IR(.1))
    a.hold('Candles', u - 1.7, u + 1.7, 3.9, 1.7)


def chapel_items():
    P = Prop(N_ + 'ChapelItems'); a = W(P, 'chapel', 'W'); confessional(a, 23.6); pulpit(a, -29.4, 2.6); candles(W(P, 'chapel', 'S'), -165.6)
    f = At(P, 165.4, 0, 22.6)                                                        # the font
    f.add(lathe([(0, 0), (1.5, 0), (1.5, .4), (1.0, .7), (.55, 1.0), (.5, 2.2), (.9, 2.7), (1.45, 3.0), (1.5, 3.7), (1.2, 3.7), (1.0, 3.2), (0, 3.1)], 8, False, math.pi / 8), PL(.62)); f.solid('Font', [(164, 0, 21.2), (166.8, 3.7, 24.0)])
    return P


# ------------------------------------------------------------------ sun loggia
def trough(a, u, w, rng, name):
    """a brick planter on feet, its ferns long dead"""
    a.b((w, 1.5, 1.5), (u, 1.0, -1.0), BR(.6)); a.b((w + .24, .3, 1.74), (u, 1.85, -1.0), BR(.66)); a.b((w - .3, .1, 1.2), (u, 1.98, -1.0), CN(.22))
    for e in (-1, 1): a.b((.4, .3, 1.3), (u + e * (w / 2 - .5), .15, -1.0), CN(.5)); a.b((w * .36, .8, .06), (u + e * w * .23, 1.0, -1.77), BR(.5))
    for k in range(int(w * 2.6)):
        x = u + rng.uniform(-w / 2 + .5, w / 2 - .5); t = rng.uniform(0, math.tau); L = rng.uniform(1.0, 2.0); h = rng.uniform(1.2, 2.6); dx, dz = math.cos(t) * L, math.sin(t) * L * .42
        a.t([(x, 1.9, -1.0), (x + dx * .35, 1.9 + h * .8, -1.0 + dz * .35), (x + dx * .75, 1.9 + h * .85, -1.0 + dz * .75), (x + dx, 1.9 + h * .45, -1.0 + dz)], [.07, .05, .04, .015], rng.choice((OK(.5), OK(.62), HG(.5))), 4)
        for j in (.45, .65, .85): a.b((.42 * (1.2 - j), .02, .5), (x + dx * j, 1.9 + h * (.83 if j < .8 else .68), -1.0 + dz * j), OK(.56), 0, (rng.uniform(-30, 30), math.degrees(-t) + 90, rng.uniform(-30, 30)))
    a.hold(name, u - w / 2, u + w / 2, 2.1, 1.9)


def lounger(a, u, seed):
    """a slatted invalid's chaise on wheels, its back raised, a blanket left on it; head to the wall"""
    s = OK(.52); m = At(a.P, *a.pt(u, 0, -3.6), a.yaw + 90)                        # its local -x = the head = the wall
    for e in (-1, 1):
        m.b((6.2, .2, .18), (0, 1.5, e * 1.05), s); m.b((.2, 1.5, .18), (2.8, .75, e * 1.05), s); m.b((2.4, .16, .16), (-.5, 2.75, e * 1.14), s); m.b((.14, 1.3, .14), (.5, 2.1, e * 1.14), s); m.b((.14, 1.3, .14), (-1.5, 2.1, e * 1.14), s)
        wheel(m, -2.2, .76, e * 1.3, .7, IR(.46)); m.b((.16, 3.0, .14), (-2.25, 2.5, e * .95), s, 0, (0, 0, 38))
    m.t([(-2.2, .76, -1.3), (-2.2, .76, 1.3)], .08, IR(.46), 6)
    for k in range(11):
        if k != 4: m.b((.3, .08, 2.1), (2.9 - k * .4, 1.63, 0), s)
    for k in range(8): m.b((.3, .08, 2.0), (-1.45 - k * .22, 1.68 + k * .28, 0), s, 0, (0, 0, -52))
    m.b((2.2, .14, 1.9), (1.5, 1.76, 0), CV(.5), 0, (0, 4, 0)); m.b((1.7, .95, .08), (1.5, 1.32, -1.2), CV(.5), 0, (3, 4, 0))
    a.hold('Chaise%d' % seed, u - 1.4, u + 1.4, 2.8, 6.8, .4)


def loggia_walls():
    P = Prop(N_ + 'LoggiaWalls'); rng = random.Random(7); sh, ft, cp = PT(.72), PT(.4), PT(.84); a = W(P, 'loggia', 'N')
    free = (37.9, 50.6, 61.4, 67.4, 79.6, 95.6, 104.4, 115.2, 124.8, 138.1)
    for x in free: pier(a, x, 0, 13.0, sh, ft, 1.3, .46, cp)
    for x0, x1 in zip(free, free[1:]):
        if x0 == 79.6 or x1 - x0 < 5.5: continue
        mould(a, x0 + 1.2, x1 - 1.2, 8.9 if x0 in (95.6, 104.4) else 4.3, 12.2, cp)
    a.b((102, .5, .6), (88, 13.4, -.3), cp); a.b((102, .34, .36), (88, 13.0, -.18), cp)
    e = W(P, 'loggia', 'E'); [pier(e, e.u(z), 0, 13.0, sh, ft, 1.3, .46, cp) for z in (-34, -27.5, -18.5, -12)]; mould(e, e.u(-19.7), e.u(-26.3), 4.3, 12.2, cp); e.b((24, .5, .6), (e.u(-23), 13.4, -.3), cp)
    s = W(P, 'loggia', 'S')
    for x in (44, 64, 80, 96, 112): w = 4 if x == 44 else 1.6; mould(s, s.u(x) - w, s.u(x) + w, 4.3, 11.6, cp)
    s.b((102, .5, .6), (s.u(88), 13.4, -.3), cp)
    broken(a, 73.5, 7.9, 2.4, 1.7, 11, PT(.72)); broken(s, s.u(43.2), 7.6, 1.9, 1.8, 14, PT(.72)); crumbs(s, s.u(43.2), 2.6, 2.2, PT(.6), rng)
    c = ceil(P, 'loggia')
    for x in (37.9, 54, 71, 88, 105, 122, 138.1):
        beam(c, 'z', x, -35, -11, sh, 1.0, .8, cp)
        if x in (54, 71, 105, 122):
            for z, sg in ((-11, -1), (-35, 1)): c.b((.8, 1.3, .9), (x, 12.6, z + sg * .9), cp); c.b((.66, .7, .5), (x, 11.9, z + sg * .6), cp)
    xs = (37.9, 54, 71, 88, 105, 122, 138.1)
    for x0, x1 in zip(xs, xs[1:]):
        for k in (.27, .73): c.b((.34, .34, 24), (x0 + (x1 - x0) * k, c.top_ - .17, -23), sh)
    lath(c, 109.6 + 3.9, -27.6, 2.4, 2.6, rng, PT(.62))
    return P


def loggia_items():
    P = Prop(N_ + 'LoggiaItems'); rng = random.Random(8); a = W(P, 'loggia', 'N')
    trough(a, 42.6, 6.0, rng, 'Planter1'); trough(a, 133.4, 7.0, rng, 'Planter2'); lounger(a, 64.4, 1); lounger(a, 127.4, 3)
    x0, x1 = 38.9, 46.9                                                              # a trellis up the wall over the planter, its vine dead
    for k in range(6): a.b((.12, 7.4, .1), (x0 + .3 + k * (x1 - x0 - .6) / 5, 8.0, -.28), OK(.6))
    for k in range(5): a.b((x1 - x0, .12, .1), ((x0 + x1) / 2, 4.8 + k * 1.55, -.36), OK(.6))
    for k in range(5):
        x = x0 + 1.0 + k * 1.3; pts = [(x, 2.0, -.8), (x + .1, 3.6, -.5)]
        for j in range(6): pts.append((pts[-1][0] + rng.uniform(-.8, .8), pts[-1][1] + rng.uniform(.8, 1.4), -.46))
        pts = [(min(x1, max(x0, p[0])), min(11.4 + i * .05, p[1]), p[2]) for i, p in enumerate(pts)]; a.t(pts, [.1, .09, .08, .07, .06, .05, .04, .02], OK(.42), 5)
        for p in pts[2:]:
            for _ in range(3): a.b((.4, .5, .03), (p[0] + rng.uniform(-.5, .5), p[1] + rng.uniform(-.5, .3), p[2] - .06), rng.choice((OK(.56), HG(.46))), 0, (rng.uniform(-25, 25), rng.uniform(-30, 30), rng.uniform(0, 180)))
    return P


# ------------------------------------------------------------------ the rest of the inside (lighter touch)
def rec_walls():
    P = Prop(N_ + 'RecWalls'); rng = random.Random(9); sh, ft, cp = PL(.52), OK(.32), PL(.62)
    for side, us, skip in (('S', (57.0, 70.6, 80.6, 95.4, 108.2, 115.8, 124.4, 138.2), (70.6, 80.6, 124.4)), ('N', (37.9, 47.6, 56.8, 71.2, 107.2, 114.2, 121.9, 128.0, 138.1), (56.8, 71.2, 114.2, 121.9, 128.0)),
                           ('W', (-8.1, 4.9, 18.9, 26.5, 34.1), (4.9, 18.9 + 7.6)), ('E', (-8.1, 3.4, 16.6, 25.4, 34.1), (3.4, 16.6, 25.4))):
        a = W(P, 'rec', side)
        for x in us: pier(a, a.u(x), 0, 12.5, sh, ft, 1.3, .46, cp)
        for x0, x1 in zip(us, us[1:]):
            if x0 not in skip and x1 - x0 > 4.5: u0, u1 = a.span(x0, x1); mould(a, u0 + 1.2, u1 - 1.2, 4.7, 11.6, cp)
    a = W(P, 'rec', 'E'); broken(a, a.u(-2.4), 8.2, 2.2, 1.7, 21, PL(.6)); a = W(P, 'rec', 'N'); broken(a, 42.6, 8.4, 2.1, 1.6, 23, PL(.6)); crumbs(a, 42.6, 3, 2, PL(.6), rng)
    return P


def rec_items():
    P = Prop(N_ + 'RecItems'); a = W(P, 'rec', 'N')
    for k, x in enumerate((109.4, 112.0)):                                           # chairs stacked away
        for j in range(3): a.put(A.wood_chair(40 + k + j * 4), x + (0, .05, -.04)[j], 1.5, j * .62, (0, -4, 6)[j] + k * 5, 'Stack%d' % k if j == 2 else None)
    a.put(A.card_catalogue(), 51.8, None, 0, 0, 'Catalogue'); a = W(P, 'rec', 'W'); a.put(A.bookcase(21, 6.0, 9.0), 30.3, None, 0, 0, 'Books1')
    a = W(P, 'rec', 'E'); a.put(A.bookcase(22, 6.0, 9.0), a.u(29.8), None, 0, 0, 'Books2'); a.put(A.bookcase(23, 6.0, 9.0), a.u(21.0), None, 0, 0, 'Books3')
    a = W(P, 'rec', 'S'); u = a.u(120.1); a.b((3.6, 4.4, .18), (u, 5.8, -.16), OK(.4)); a.b((3.8, .2, .6), (u, 3.5, -.34), OK(.46)); a.b((3.8, .26, .5), (u, 7.7, -.3), OK(.46))     # the cue rack
    for k in range(6):
        if k != 3: a.c(.07, 4.9, (u - 1.4 + k * .56, 3.6, -.46), OK(.6), 6, (0, 0, 0), .035)
    return P


def ward_walls():
    P = Prop(N_ + 'WardWalls'); rng = random.Random(11); sh, ft, cp = TL(.72), PT(.34), TL(.62)
    for side, us in (('S', (-108.1, -97.6, -90.4, -81.6, -74.4, -65.2, -41.6, -37.9)), ('N', (-108.1, -88, -74.9, -61.2, -44.8, -37.9)), ('W', (-2.1, 12.9, 21.1, 34.1)), ('E', (-2.1, 15.4, 34.1))):
        a = W(P, 'ward', side)
        for x in us: pier(a, a.u(x), 0, 13.2, sh, ft, 1.2, .46, cp)
        u0, u1 = a.span(*((-109, -37) if side in 'NS' else (-3, 35))); a.b((u1 - u0, .5, .6), ((u0 + u1) / 2, 13.5, -.3), cp)
    a = W(P, 'ward', 'S'); broken(a, a.u(-78), 9.6, 1.9, 1.5, 31, TL(.74)); pipes(a, a.u(-56.6), a.u(-98), 12.3, PT(.4), .17, 2, 6); a = W(P, 'ward', 'E'); broken(a, a.u(27.8), 10.6, 2.2, 1.3, 33, TL(.74))
    c = ceil(P, 'ward'); [beam(c, 'z', x, -3, 35, sh, .9, .75, cp) for x in (-95, -80.2, -65.9, -51.5)]; lath(c, -73, 17, 2.6, 2.2, rng, PL(.62))
    return P


def ward_items():
    P = Prop(N_ + 'WardItems'); a = W(P, 'ward', 'S'); a.put(A.med_cart(12), a.u(-94.4), None, 0, 5, 'MedCart'); a.put(A.iv_stand(12), a.u(-92.0), 1.3); a.put(A.pharmacy_shelf(13, 5.4), a.u(-78.0), None, 0, 0, 'Cabinet')
    for k, x0 in enumerate((-110, -94, -78)):                                          # cells: torn padding, its stuffing on the floor, a drain
        b = W(P, 'cellS%d' % k, 'EWE'[k]); rng = random.Random(40 + k); u = b.u((-9.5, -24.6 + 9, -12.5)[k]); y = (5.2, 6.6, 4.6)[k]
        n = 22; ph = rng.uniform(0, 6); rag = [(u + math.cos(i * math.tau / n) * (1.15 + .25 * math.sin(i * 1.9 + ph) + rng.uniform(-.12, .12)), y + math.sin(i * math.tau / n) * (1.5 + .3 * math.cos(i * 1.3 + ph) + rng.uniform(-.14, .14))) for i in range(n)]
        flat(b, rag, -.4, OK(.16)); _ring(b, [(u + (p - u) * 1.12, y + (q - y) * 1.1) for p, q in rag], rag, -.39, -.5, CV(.5))            # the canvas lifted round the tear
        for i in range(70): t, r = rng.uniform(0, math.tau), rng.random() ** .5; b.add(at(hull([V(rng.uniform(-.22, .22), rng.uniform(-.14, .14), rng.uniform(-.1, .04)) for _ in range(7)]), (u + math.cos(t) * r * .95, y + math.sin(t) * r * 1.25, -.44)), rng.choice((OK(.3), OK(.42), CV(.3))))
        cloth(b, u + .15, y - 1.15, 1.7, 2.3, CV(.5), rng, -.6, 4)
        for i in range(16): b.add(at(hull([V(rng.uniform(-.24, .24), rng.uniform(0, .16), rng.uniform(-.2, .2)) for _ in range(8)]), (u + rng.gauss(0, .9), .02, -rng.uniform(.6, 2.4))), rng.choice((OK(.34), CV(.36))))
        c = At(P, x0 + 8, 0, -11); c.b((1.5, .04, 1.5), (0, .05, 0), IR(.34)); [c.b((1.3, .05, .09), (0, .08, -.5 + i * .25), IR(.5)) for i in range(5)]
    return P


def laundry_walls():
    P = Prop(N_ + 'LaundryWalls'); sh, ft, cp = BR(.5), CN(.42), CN(.56)
    for side, us in (('S', (37.9, 47.8, 60.2, 70.1)), ('W', (49.9, 60.6, 76.0)), ('E', (49.9, 60.6, 70.2, 76.0)), ('N', (53.2, 62.4))):
        a = W(P, 'laundry', side); [pier(a, a.u(x), 0, 12.7, sh, ft, 1.4, .5, cp) for x in us]
        u0, u1 = a.span(*((37, 71) if side in 'NS' else (49, 83))); a.b((u1 - u0, .5, .5), ((u0 + u1) / 2, 12.9, -.25), cp)
    c = ceil(P, 'laundry'); [beam(c, 'x', z, 37, 71, CN(.5), .9, .7, CN(.42)) for z in (54.5, 61, 71.4, 77)]
    y, z = 11.9, 74.2                                                                  # the line shaft over the washers, its belts still on
    c.t([(37, y, z), (71, y, z)], .13, ST(.56), 8)
    for x in (39, 44.4, 55, 62, 69): c.b((.4, c.top_ - y, .5), (x, (c.top_ + y) / 2, z), IR(.42)); c.b((.5, .7, .7), (x, y, z), IR(.46)); c.b((1.1, .16, 1.0), (x, c.top_ - .1, z), IR(.42))
    for x, r in ((40.9, 1.1), (47.9, 1.1), (66.4, 1.1), (58.2, .8)):
        c.add(at(cyl(r, .5, 18), (x - .25, y, z), (0, 0, -90)), IR(.5), True); c.add(at(cyl(r + .06, .12, 18), (x - .06, y, z), (0, 0, -90)), IR(.42), True)
        if r > 1:
            for e in (-1, 1): c.add(hull([V(x + f * .19, yy, zz) for f in (-1, 1) for yy, zz in ((y, z + e * r), (y, z + e * (r + .05)), (6.75, 79.4 + e * .5), (6.75, 79.4 + e * .55))]), OK(.3))
            c.add(at(cyl(.5, .5, 12), (x - .25, 6.75, 79.4), (0, 0, -90)), IR(.5), True); [c.b((.14, 1.1, .5), (x + e * .34, 6.3, 79.4), IR(.42)) for e in (-1, 1)]; c.b((1.0, .12, .9), (x, 5.84, 79.4), IR(.42))
    return P


def laundry_items():
    P = Prop(N_ + 'LaundryItems'); rng = random.Random(13); a = W(P, 'laundry', 'E'); u = a.u(65.4)      # twin glazed sinks
    for e in (-1, 1):
        x = u + e * 1.75; a.b((3.3, 1.7, 2.0), (x, 2.45, -1.05), TL(.8)); a.b((2.8, .1, 1.5), (x, 3.28, -1.05), TL(.34)); a.b((.5, 1.6, 1.6), (x, .8, -1.0), BR(.44))
        for z in (-.15, -1.95): a.b((3.3, .16, .24), (x, 3.36, z), TL(.8))
        for f in (-1, 1): a.b((.24, .16, 1.8), (x + f * 1.53, 3.36, -1.05), TL(.8))
        a.t([(x, 5.0, 0), (x, 5.0, -.6), (x, 4.6, -.75)], .09, BS(.5), 6); a.b((.5, .1, .1), (x, 5.2, -.4), BS(.5)); a.b((.08, .24, .08), (x, 5.1, -.4), BS(.5))
    a.hold('Sinks', u - 3.5, u + 3.5, 3.5, 2.1); shelf(a, a.u(55.2), 7.0, 7.4, OK(.4), 1.6, 4, linen(rng), 'Linen')
    shelf(W(P, 'laundry', 'W'), 63.7, 3.4, 7.4, OK(.4), 1.6, 4, linen(rng), 'Baskets'); c = ceil(P, 'laundry')              # two pulley airers, sheets still over them
    for x0, z0 in ((45.4, 57.8), (63.4, 57.8)):
        for k in range(5): c.b((6.4, .12, .12), (x0, 9.6, z0 - 1.4 + k * .7), OK(.56))
        for x in (x0 - 2.6, x0 + 2.6): c.b((.16, .4, 3.4), (x, 9.5, z0), IR(.46)); c.t([(x, 9.7, z0 - 1.4), (x, 11.4, z0), (x, 9.7, z0 + 1.4)], .04, CV(.6), 4); c.t([(x, 11.4, z0), (x, c.top_, z0)], .04, CV(.6), 4); c.b((.3, .4, .2), (x, c.top_ - .2, z0), IR(.4))
        for k, (dx, w_, h_) in enumerate(((-1.4, 2.0, 2.2), (1.2, 2.2, 1.6))):
            s = At(P, x0 + dx, 0, z0 - .7 + k * 1.4); cloth(s, 0, 9.7, w_, h_, CV(.74), rng, -.2, 5); cloth(s, 0, 9.7, w_, h_ * .7, CV(.74), rng, .2, 5); s.b((w_, .1, .5), (0, 9.72, 0), CV(.74))
    return P


def work_walls():
    P = Prop(N_ + 'WorkWalls'); sh, ft, cp = PT(.5), BR(.4), PT(.4)
    for side, us in (('S', (-60.1, -53.6, -44.4, -37.9)), ('N', (-60.1, -41.6, -37.9)), ('W', (-30.1, -22.9, -13.4)), ('E', (-30.1, -27.4, -17.6, -13.8))):
        a = W(P, 'work', side); [pier(a, a.u(x), 0, 13.0, sh, ft, 1.2, .46, cp) for x in us]
    a = W(P, 'work', 'W'); broken(a, -26.5, 9.8, 1.9, 1.5, 51, PT(.56)); c = ceil(P, 'work'); [beam(c, 'x', z, -61, -37, OK(.34), .8, .9, OK(.28)) for z in (-27.5, -22.6, -13.4, -8.6)]
    z = -20.2; c.b((24, .7, .16), (-49, 12.7, z), IR(.44)); [c.b((24, .12, .6), (-49, y, z), IR(.48)) for y in (12.3, 13.1)]                       # a hoist rail, its block and chain
    for x in (-60.6, -37.4): c.b((.6, 1.1, 1.0), (x, 12.6, z), IR(.4))
    for x in (-55, -43): c.b((.3, .9, .3), (x, 13.55, z), IR(.4))
    c.b((1.2, .7, .9), (-42.6, 11.9, z), IR(.5)); c.add(at(cyl(.4, .5, 12), (-42.85, 11.4, z), (0, 0, -90)), BS(.5), True)
    for k in range(11): c.add(at(ring_tube(V(0, 0, 0), .12, .035, 6, 4, 'Z' if k % 2 else 'X'), (-42.6, 11.0 - k * .19, z)), IR(.56))
    c.t([(-42.6, 9.0, z), (-42.6, 8.6, z), (-42.35, 8.35, z), (-42.6, 8.15, z), (-42.85, 8.35, z)], .08, IR(.56), 6)
    return P


def work_items():
    P = Prop(N_ + 'WorkItems'); rng = random.Random(15); a = W(P, 'work', 'E'); u = a.u(-9.6)                        # a timber rack over the lockers
    for e in (-1, 0, 1): a.b((.16, 3.2, .16), (u + e * 2.9, 9.0, -.1), IR(.46)); [a.b((.16, .16, 1.9), (u + e * 2.9, y, -.95), IR(.46)) for y in (8.0, 10.0)]
    for y in (8.08, 10.08):
        for k in range(7): h = rng.uniform(.16, .28); a.b((rng.uniform(6.2, 7.2), h, rng.uniform(.26, .4)), (u + rng.uniform(-.2, .2), y + h / 2 + (k // 4) * .28, -.35 - (k % 4) * .42), OK(rng.uniform(.4, .62), k), 0, (0, rng.uniform(-1, 1), 0))
    a = W(P, 'work', 'S'); u = a.u(-41.2)                                                                          # pillar drill
    a.b((2.2, .3, 1.8), (u, .15, -1.1), IR(.42)); a.c(.22, 7.0, (u, .3, -.8), ST(.6), 10); a.c(.34, .5, (u, .3, -.8), IR(.46), 10); a.c(.8, .16, (u, 3.0, -1.3), IR(.5), 14); a.b((.5, .5, .9), (u, 2.8, -.9), IR(.46))
    a.b((.9, 1.5, 2.2), (u, 6.4, -1.2), PT(.4)); a.b((1.1, .9, 2.4), (u, 7.5, -1.3), PT(.34)); a.c(.2, 1.0, (u, 4.8, -1.75), ST(.6), 8); a.c(.05, .6, (u, 4.25, -1.75), ST(.7), 6)
    for k in range(3): t = math.radians(k * 120 + 20); p = (u + .62, 5.9 + math.sin(t) * .9, -1.3 + math.cos(t) * .9); a.t([(u + .4, 5.9, -1.3), p], .05, ST(.66), 5); a.add(at(sphere(.11, 6, 4), p), IR(.3))
    a.hold('Drill', u - 1.1, u + 1.1, 7.6, 2.4); a = W(P, 'work', 'W')
    for k in range(3): x, z = -28.4 + k * .95, -.8 - (k % 2) * .3; a.c(.42, 1.2, (x, 0, z), (PT(.36), ST(.5), BR(.5))[k], 12); a.c(.45, .08, (x, 1.2, z), ST(.6), 12)
    a.hold('Drums', -28.9, -26.0, 1.4, 1.5)
    return P


def records_walls():
    P = Prop(N_ + 'RecordsWalls'); rng = random.Random(16); up, cp = PL(.46), PL(.56)
    for side, us in (('N', (-60.1, -49, -37.9)), ('S', (-60.1, -49, -37.9)), ('W', (49.9, 56.4, 63.6, 70.1)), ('E', (49.9, 60, 70.1))):
        a = W(P, 'records', side); xs = sorted(a.u(x) for x in us)
        for u in xs: pier(a, u, 15.1, 28.6, up, cp, 1.4, .5, cp)
        for u0, u1 in zip(xs, xs[1:]): blind(a, (u0 + u1) / 2, 3.4, 18.0, 25.6, PL(.64), rng) if side == 'W' else mould(a, u0 + 1.4, u1 - 1.4, 16.8, 27.2, cp)
    return P


def filebox(a, x, y, z, rng, w=1.3):
    a.b((w, .8, 1.5), (x, y + .4, z), rng.choice((OK(.6), CV(.5), OK(.52))), 0, (0, rng.uniform(-8, 8), 0)); a.b((w + .06, .2, 1.56), (x, y + .74, z), OK(.5), 0, (0, rng.uniform(-8, 8), 0)); a.b((.6, .28, .04), (x, y + .36, z - .82), PL(.8))


def records_items():
    P = Prop(N_ + 'RecordsItems'); rng = random.Random(17); a = W(P, 'records', 'W'); s = OK(.46)                         # a rail along the cases and its rolling ladder
    a.t([(50, 10.6, -2.3), (68, 10.6, -2.3)], .1, BS(.5), 8); [a.b((.14, .14, .7), (x, 10.6, -2.0), BS(.45)) for x in (50.4, 56, 62, 67.6)]
    for e in (-1, 1): a.b((.2, 11.4, .34), (66.0 + e * .8, 5.7, -2.95), s, 0, (7.5, 0, 0)); a.c(.2, .14, (66.0 + e * .8 - .07, .2, -3.65), IR(.4), 8, (0, 0, -90))
    for k in range(9): y = 1.0 + k * 1.1; a.b((1.6, .12, .4), (66.0, y, -2.95 - (5.7 - y) * .1317), s)
    e = W(P, 'records', 'E')
    for z, m in ((54.5, 1), (56.3, 2), (58.1, 1), (61.5, 2), (65.1, 1), (66.9, 2)): [filebox(e, e.u(z), 4.8 + j * .86, -1.3, rng) for j in range(m)]
    n = W(P, 'records', 'N')
    for x, m in ((-48.4, 4), (-46.9, 3), (-45.4, 2)): [filebox(n, x, j * .86, -1.2, rng) for j in range(m)]
    n.hold('Boxes', -49.2, -44.6, 2.8, 2.0)
    return P


def rear_walls():
    P = Prop(N_ + 'RearWalls'); sh, ft, cp = BR(.46), CN(.42), CN(.54); n, s = W(P, 'rear', 'N'), W(P, 'rear', 'S'); c = ceil(P, 'rear')
    for x in (-54.6, -33.6, -8.6, 13.2, 33.6, 45.4):
        if x != 33.6: pier(n, x, 0, 13.1, sh, ft, 1.5, .55, cp)
        if x not in (33.6, 45.4, -33.6): pier(s, s.u(x), 0, 13.1, sh, ft, 1.5, .55, cp)
        beam(c, 'z', x, 37, 47, CN(.48), 1.1, .6, CN(.4))
    return P


def hall_walls():
    """two plaster falls only: the hall has everything else"""
    P = Prop(N_ + 'HallWalls'); rng = random.Random(18); a = W(P, 'hall', 'E'); a.o = (33.98, 0, 0); broken(a, a.u(-4.6), 11.2, 2.0, 1.5, 71, PL(.56))
    a = W(P, 'hall', 'W'); a.o = (-33.98, 0, 0); broken(a, 19.0, 11.4, 2.4, 1.6, 73, PL(.56)); crumbs(a, 19.0, 3.2, 2.0, PL(.6), rng, 18)
    return P


JOBS = [(scrub_walls, 7), (scrub_items, 8), (suite_walls, 8), (suite_items, 13), (theatre_walls, 8), (theatre_items, 11), (chapel_walls, 7), (chapel_items, 9), (loggia_walls, 8), (loggia_items, 8),
        (rec_walls, 7), (rec_items, 7), (ward_walls, 8), (ward_items, 9), (laundry_walls, 6), (laundry_items, 9), (work_walls, 8), (work_items, 8), (records_walls, 6), (records_items, 7), (rear_walls, 5), (hall_walls, 6)]
