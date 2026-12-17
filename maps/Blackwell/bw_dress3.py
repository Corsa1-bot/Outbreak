# Third round on the Blackwell dressing (user 2026-12-16 "now continue building in room where vault cell is"): the morgue,
# where the Vault Cell stands. Export KIT=E. The machine, its plinth and its sight line from the generator hall stay clear;
# nothing new stands in the loop round it but the four insulators at the plinth's corners.
from bw_dress2 import *

FL = -18.0


def insulator(P, x, z, rng):
    """a high-tension post: cast foot on four bolts, a stack of porcelain sheds, a copper cap and ball"""
    a = At(P, x, FL, z, rng.uniform(-8, 8)); a.b((1.3, .16, 1.3), (0, .08, 0), IR(.34)); a.add(at(lathe([(.56, .16), (.5, .3), (.3, .5), (.28, .75), (0, .75)], 12)), IR(.4), True)
    bolts(a, [(e * .48, .16, f * .48) for e in (-1, 1) for f in (-1, 1)], IR(.52), .08, .1, (0, 0, 0))
    pr = [(.22, .72)]
    for k in range(5): y = .84 + k * .4; r = .52 - k * .045; pr += [(.22, y), (r, y + .03), (r + .02, y + .1), (.24, y + .27)]
    a.add(at(lathe(pr + [(.2, 2.86), (0, 2.86)], 14)), EN(.72), True)
    a.add(at(lathe([(0, 2.8), (.27, 2.8), (.27, 3.0), (.12, 3.08), (.1, 3.2), (0, 3.2)], 10)), BS(.44), True); a.add(at(sphere(.26, 10, 7), (0, 3.36, 0)), BS(.56), True)
    a.solid('Post', [(x + e * .6, y, z + f * .6) for e in (-1, 1) for f in (-1, 1) for y in (FL, FL + 3.6)])


def plates(f, p0, p1, axis, gone, rng):
    """chequer plates over a cable trench in the floor, one lifted out"""
    L = p1 - p0; m = max(3, round(L / 2.2)); d = L / m
    def put(size, u, y, c, sh, rot=0): f.b(size if axis == 'z' else (size[2], size[1], size[0]), (c, y, u) if axis == 'z' else (u, y, c), sh, 0, (0, rot, 0))
    def run(c, cut=None, cap0=False):
        # cut = (side, u0, u1): no rail there (another run joins); cap0 = an end rail at p0 (the corner's outside)
        for q in (-1, 1):
            for a, b in (((p0, cut[1]), (cut[2], p1)) if cut and cut[0] == q else ((p0, p1),)):
                if b - a > .05: put((.2, .1, b - a), (a + b) / 2, .05, c + q * 1.0, IR(.42))
        if cap0: put((2.2, .1, .2), p0 + .1, .05, c, IR(.42))
        put((1.82, .03, L - .06), (p0 + p1) / 2, .02, c, IR(.06))
        for i in range(m):
            u = p0 + (i + .5) * d
            if i == gone: [put((.18, .12, d), u, .09 + j * .012, c + o, (IR(.2), BR(.28), CV(.36))[j]) for j, o in enumerate((-.5, 0, .5))]; continue
            put((1.78, .06, d - .08), u, .085, c, ST(.4)); [put((.32, .025, .07), u - d / 2 + .36 + (j // 4) * .44, .12, c - .63 + (j % 4) * .42, ST(.52), 45 if (j + j // 4) % 2 else -45) for j in range(16) if .36 + (j // 4) * .44 < d - .2]
    return run


def evaporator(a, u, rng):
    """the cooler on a drawer bank's roof: a ribbed steel case, two guarded fans, a drip tray, frost-pale header pipes"""
    y, z = 9.46, -5.9; a.b((8.4, .16, 2.5), (u, y + .08, z), ST(.36)); a.b((8.0, 1.75, 2.0), (u, y + 1.05, z), ST(.5), .05); a.b((8.3, .12, 2.3), (u, y + 1.98, z), ST(.4))
    for e in (-1, 1):
        x = u + e * 2.0; a.add(at(lathe([(.74, 0), (.74, .16), (.64, .22), (.6, .02)], 18), (x, y + 1.05, z - 1.0), FWD), ST(.42), True); a.c(.62, .03, (x, y + 1.05, z - 1.0), IR(.08), 18, FWD)
        for k in range(4): a.b((.3, .52, .04), (x - math.sin(math.radians(k * 90 + 20)) * .32, y + 1.05 + math.cos(math.radians(k * 90 + 20)) * .32, z - 1.08), ST(.4), 0, (0, 24, k * 90 + 20))
        a.c(.15, .12, (x, y + 1.05, z - 1.04), BS(.42), 8, FWD)
        for k in range(3): a.b((1.34, .045, .04), (x, y + 1.05, z - 1.22), IR(.46), 0, (0, 0, k * 60))
    for i in range(9): a.b((.07, 1.4, .1), (u - .9 + i * .225, y + 1.05, z - 1.04), ST(.62))
    for e in (-1, 1): [a.b((.09, 1.4, .1), (u + e * (3.1 + i * .26), y + 1.05, z - 1.04), ST(.6)) for i in range(3)]


def header(a, x0, x1, drop):
    """the pale lagged mains behind the coolers, taken down the wall to the compressor"""
    x0, x1 = sorted((x0, x1)); m = max(2, round((x1 - x0) / 5))
    for k, (y, r, sh) in enumerate(((11.75, .24, EN(.66)), (11.1, .13, BS(.4)))):
        a.t([(x0, y, -.02), (x0, y, -.75), (x1, y, -.75), (x1, y, -.02)], r, sh, 8)
        for i in range(m): x = x0 + (i + .5) * (x1 - x0) / m; a.c(r + .05, .2, (x - .1, y, -.75), IR(.4), 8, (0, 0, -90)); a.b((.12, .12, .78), (x, y - r - .05, -.39), IR(.4))
        a.t([(drop + k * .8, y, -.75), (drop + k * .8, 4.5, -.75), (drop + k * .8, 4.15, -1.1), (drop + k * .8, 3.45, -1.1)], r, sh, 8); [a.b((.3 + r, .16, .7), (drop + k * .8, yy, -.4), IR(.4)) for yy in (9.0, 5.6)]


def compressor(a, u, rng):
    """the ammonia compressor: bed plate, twin ribbed cylinders, a spoked flywheel and belt to its motor, a pressure dial"""
    a.b((3.2, .7, 2.9), (u, .35, -1.65), CN(.46), .06); a.b((2.9, .16, 2.6), (u, .78, -1.65), IR(.3)); bolts(a, [(u + e * 1.28, .86, -1.65 + f * 1.12) for e in (-1, 1) for f in (-1, 1)], IR(.52), .09, .12, (0, 0, 0))
    a.b((1.5, 1.2, 1.3), (u + .45, 1.45, -1.1), PT(.36), .08); a.b((1.7, .14, 1.5), (u + .45, 2.1, -1.1), PT(.28))
    for e in (-1, 1):
        x = u + .45 + e * .4; a.c(.28, 1.25, (x, 2.15, -1.1), PT(.36), 12); [a.c(.37, .06, (x, 2.3 + i * .16, -1.1), PT(.3), 12) for i in range(6)]; a.c(.34, .16, (x, 3.36, -1.1), IR(.4), 10)
    zf = -2.15; a.c(.16, 1.3, (u + .45, 1.5, -1.5), ST(.5), 10, FWD)                                                                              # crank shaft, flywheel
    a.add(at(lathe([(.86, -.14), (1.0, -.14), (1.0, .14), (.86, .14), (.86, -.14)], 22), (u + .45, 1.95, zf), FWD), IR(.32), True); [a.b((1.8, .14, .1), (u + .45, 1.95, zf), IR(.36), 0, (0, 0, k * 60 + 12)) for k in range(3)]; a.c(.2, .34, (u + .45, 1.95, zf + .17), IR(.42), 10, FWD)
    a.c(.5, 1.2, (u - 1.0, 1.5, -1.0), PT(.3), 14, FWD); [a.b((.06, .1, 1.1), (u - 1.0 + math.cos(t) * .5, 1.5 + math.sin(t) * .5, -1.6), PT(.38), 0, (0, 0, math.degrees(t) - 90)) for t in [i * math.tau / 12 for i in range(12)]]; a.b((.8, .3, 1.0), (u - 1.0, 1.0, -1.6), IR(.3)); a.c(.3, .24, (u - 1.0, 1.5, -2.2 + .17), IR(.4), 12, FWD)
    for s_ in (1, -1): p, q = V(u - 1.0, 1.5 + s_ * .31, zf), V(u + .45, 1.95 + s_ * 1.02, zf); d = q - p; a.b((d.length, .05, .2), tuple((p + q) / 2), IR(.12), 0, (0, 0, math.degrees(math.atan2(d.y, d.x))))
    dial(a, u - 1.0, 4.6, -.1, .42, rng); a.t([(u - 1.0, 4.1, -.14), (u - 1.0, 3.2, -.14), (u - .1, 2.6, -.4)], .05, BS(.5), 5)
    a.hold('Compressor', u - 1.6, u + 1.6, 4.0, 3.15)


def cold_door(a, u, rng):
    """the cold store: a thick enamelled door in a steel frame, strap hinges, a bar latch, a thermometer"""
    w, h = 4.6, 7.9
    for e in (-1, 1): a.b((.55, h + .5, .5), (u + e * (w / 2 + .27), (h + .5) / 2, -.25), ST(.42), .04)
    a.b((w + 1.5, .6, .56), (u, h + .5, -.28), ST(.42), .04); a.b((w + 1.1, .12, 1.2), (u, .06, -.6), ST(.36)); [a.b((w + .9, .03, .08), (u, .135, -.25 - i * .22), ST(.54)) for i in range(4)]
    a.b((w, h, .5), (u, h / 2 + .12, -.3), EN(.7), .05); a.b((w - .7, h - .8, .16), (u, h / 2 + .15, -.6), EN(.76), .06); mould(At(a.P, *a.pt(u, 0, -.67), a.yaw), -1.5, 1.5, 4.3, 7.2, EN(.66), .07, .12); a.b((w - .9, 1.3, .06), (u, 1.15, -.7), ST(.46)); bolts(a, [(u + x, y, -.73) for x in (-1.7, -.57, .57, 1.7) for y in (.65, 1.65)], ST(.6), .06, .04)
    for y in (1.9, 4.0, 6.7): a.b((2.5, .34, .12), (u - w / 2 + 1.15, y, -.76), ST(.5), .03); a.c(.17, .62, (u - w / 2 - .12, y - .31, -.66), ST(.44), 10); bolts(a, [(u - w / 2 + .5 + i * .6, y, -.82) for i in range(4)], ST(.64), .07, .05)
    x = u + w / 2 - .5; a.b((.6, 1.5, .18), (x, 4.2, -.74), ST(.44), .04); a.c(.15, .3, (x, 4.2, -.8), BS(.5), 10, FWD); a.t([(x, 4.2, -1.05), (x - .15, 4.2, -1.2), (x - 1.35, 3.95, -1.2), (x - 1.55, 3.92, -1.12)], .09, ST(.62), 8); a.b((.5, .36, .5), (u + w / 2 + .25, 4.2, -.66), ST(.5), .04)
    dial(a, u - .2, 5.75, -.67, .5, rng)
    a.b((1.5, .5, .08), (u, 9.35, -.05), ST(.4)); a.b((1.3, .34, .05), (u, 9.35, -.1), EN(.74))


def slop_sink(a, u, rng):
    """a deep porcelain mortuary sink on iron legs: apron, two bowls, a splash back, swan taps, a hose on its hook"""
    w = 3.7; y = 3.3; a.b((w - .08, .24, 2.26), (u, y - .9, -1.2), EN(.66)); a.b((w - .04, 2.2, .24), (u, y + .55, -.13), EN(.76), .05)
    for z, d, ww in ((-2.26, .2, w), (-.36, .24, w - .12)): a.b((ww, 1.1, d), (u, y - .35, z), EN(.8), .05)
    for x in (-w / 2 + .1, 0, w / 2 - .1): a.b((.2, 1.06, 1.9), (u + x, y - .36, -1.3), EN(.78))
    a.b((w + .2, .16, .34), (u, y + .22, -2.28), EN(.84), .04)
    for e in (-1, 1): a.b((.34, .16, 2.1), (u + e * w / 2, y + .22, -1.25), EN(.84), .04); a.c(.16, .04, (u + e * .9, y - .78, -1.3), IR(.2), 8); a.t([(u + e * .9, y - 1.0, -1.3), (u + e * .9, 1.2, -1.3), (u + e * .7, .8, -1.1), (u + e * .4, 1.0, -.8), (u + e * .4, 1.0, -.02)], .13, IR(.4), 8)
    for e in (-1, 1):
        for z in (-.4, -2.15): a.add(at(lathe([(.2, 0), (.1, .2), (.1, 1.8), (.2, 2.2), (.2, 2.32)], 8), (u + e * 1.65, 0, z)), IR(.36), True)
        x = u + e * .9; a.t([(x, y + 1.15, -.24), (x, y + 1.15, -.6), (x, y + 1.6, -.8), (x, y + 1.6, -1.2), (x, y + 1.2, -1.32)], .09, BS(.52), 8); [cross_tap(a, x + f * .42, y + 1.2, -.42, BS(.56), .2) for f in (-1, 1)]; a.t([(x - .42, y + 1.15, -.42), (x + .42, y + 1.15, -.42)], .08, BS(.48), 7)
    a.b((1.5, .14, .7), (u, y + 2.2, -.4), ST(.5)); [a.c(.16, .55, (u - .5 + i * .42, y + 2.27, -.4), (GL(.5), BR(.4), EN(.7))[i], 8) for i in range(3)]
    a.hold('Sink', u - w / 2 - .1, u + w / 2 + .1, 5.0, 2.5)


def specimens(a, u, rng):
    """a glazed specimen case: plinth, four shelves of stoppered jars gone cloudy, one door hanging open, a pane broken"""
    w, h, d = 6.2, 8.4, 1.5; s = OK(.28); a.b((w + .2, .6, d + .1), (u, .3, -d / 2), OK(.22), .03); a.b((w - .06, h - .6, .12), (u, h / 2 + .3, -.06), OK(.2)); a.b((w + .4, .34, d + .3), (u, h + .1, -d / 2 - .03), s, .05); a.b((w + .16, .16, d + .14), (u, h - .14, -d / 2), OK(.36))
    for x in (-w / 2 + .1, w / 2 - .1): a.b((.2, h - .6, d - .1), (u + x, h / 2 + .3, -d / 2), s)
    for k in range(5):
        y = .68 + k * 1.52; a.b((w - .36, .1, d - .26), (u, y, -d / 2), OK(.34))
        x = -w / 2 + .5
        while k < 5 and x < w / 2 - .4 and y < h - 1.2:
            r, jh = rng.uniform(.2, .34), rng.uniform(.6, 1.05)
            if rng.random() > .16:
                z = -.72 + rng.uniform(-.16, .16); a.add(at(lathe([(0, 0), (r, 0), (r, jh * .8), (r * .62, jh * .92), (r * .62, jh), (0, jh)], 12), (u + x, y + .05, z)), rng.choice((GL(.46), GL(.62), BR(.4), CV(.5))), True); a.c(r * .7, .12, (u + x, y + .05 + jh, z), rng.choice((OK(.5), IR(.3))), 10); a.b((r * 1.1, .26, .03), (u + x, y + jh * .42, z - r - .0), EN(.76))
            x += r * 2 + rng.uniform(.16, .4)
    for i, x in enumerate((-w / 2 + .12, 0, w / 2 - .12)): a.b((.2, h - 1.2, .12), (u + x, h / 2 + .25, -d + .02), s)
    for y in (.82, h - .42): a.b((w, .22, .1), (u, y, -d + .02), s)
    o = At(a.P, *a.pt(u + w / 2 - .1, 0, -d - .06), a.yaw + 62); L = w / 2 - .25                                                                                     # the open leaf
    for x in (-.1, -L + .1): o.b((.2, h - 1.3, .1), (x, h / 2 + .25, 0), OK(.34))
    for y in (.95, 4.6, h - .56): o.b((L, .2, .1), (-L / 2, y, 0), OK(.34))
    o.c(.09, .16, (-L + .1, 4.2, -.05), BS(.56), 8, FWD)
    for i in range(6): a.add(at(hull([V(rng.uniform(-.26, .26), rng.uniform(0, .03), rng.uniform(-.2, .2)) for _ in range(6)]), (u + rng.uniform(-.4, 2.4), .02, -d - rng.uniform(.3, 1.3))), GL(.66))
    a.hold('Specimens', u - w / 2 - .1, u + w / 2 + .1, h + .3, d + .2)


def aprons(a, u, rng):
    """rubber aprons on a hook rail"""
    a.b((3.8, .4, .16), (u, 6.6, -.08), OK(.34), .03)
    for i in range(4):
        x = u - 1.35 + i * .9; a.t([(x, 6.65, -.14), (x, 6.6, -.46), (x, 6.8, -.54)], .05, BS(.5), 6)
        if i == 2: continue
        sh = (CV(.36), IR(.3), CV(.46), PT(.28))[i]; b_ = rng.uniform(2.0, 2.5); sheet(a, lambda p, q, x=x, b_=b_: V(x + (p - .5) * (.28 + .72 * min(1, q * 2.4)), 6.55 - q * (6.55 - b_), -.36 - .1 * math.sin(p * 9 + i) * q - .05 * q), 8, 8, lambda c: (c.x, c.y, 0), sh)


def tags(a, u, rng):
    """the drawer register: a framed slate with rows of brass hooks, a card on most of them"""
    a.b((3.6, 2.6, .1), (u, 5.9, -.06), IR(.16)); [a.b((3.9, .2, .18), (u, 5.9 + e * 1.35, -.09), OK(.34), .02) for e in (-1, 1)]; [a.b((.2, 2.9, .18), (u + e * 1.85, 5.9, -.09), OK(.34), .02) for e in (-1, 1)]
    for j in range(3):
        for i in range(6):
            x, y = u - 1.4 + i * .56, 6.75 - j * .82; a.c(.04, .16, (x, y, -.1), BS(.56), 6, FWD)
            if rng.random() > .25: a.b((.34, .5, .02), (x + .02, y - .26, -.16 - rng.uniform(0, .03)), (EN(.72), CV(.62), EN(.6))[rng.randrange(3)], 0, (0, 0, rng.uniform(-9, 9)))
    a.b((3.4, .12, .5), (u, 4.35, -.28), OK(.3)); a.t([(u - .6, 4.46, -.3), (u + .1, 4.46, -.36)], .05, EN(.8), 5)


def stretchers(a, u, rng):
    """three canvas stretchers strapped upright against the wall"""
    for y in (2.0, 6.6): a.b((6.6, .3, .14), (u, y, -.07), OK(.3), .02)
    for k in range(3):
        x = u - 2.2 + k * 2.2
        for e in (-1, 1): a.t([(x + e * .72, .05, -.62), (x + e * .72, 8.1, -.34)], .085, OK(.46), 8); a.c(.11, .5, (x + e * .72, 7.75, -.36), CV(.4), 8)
        sheet(a, lambda p, q, x=x: V(x + (p - .5) * 1.44, .95 + q * 6.1, -.6 + .24 * q + .13 * math.sin(p * math.pi)), 6, 6, lambda c: (c.x, c.y, 2), CV((.56, .48, .6)[k]))
        for y in (2.0, 6.6): a.b((1.8, .16, .05), (x, y, -.78 + .03 * y), BR(.3)); a.b((.26, .28, .06), (x + .3, y, -.81 + .03 * y), BS(.52))
    a.hold('Stretchers', u - 3.2, u + 3.2, 8.2, .9)


def morgue_walls():
    P = Prop(N_ + 'MorgueWalls'); rng = random.Random(120); n, s, w, e = (W(P, 'morgue', q) for q in 'NSWE'); c = ceil(P, 'morgue'); sh, ft, cp = TL(.66), CN(.36), CN(.5)
    for a, us in ((n, (-12.3, 14.6, 25.0, 33.9)), (s, (-33.9, -23.4, -12.3, 5.0, 22.2, 33.9)), (e, (50.2, 66.8, 80.6, 91.4, 97.9)), (w, (50.2,))):
        for x in us: pier(a, a.u(x), 0 if a in (n, s) else .014, 12.96 if a in (n, s) else 12.95, sh, ft, 1.25, .5, cp)
    for x in (-12.3, 5.0, 18.4, 32.2): beam(c, 'z', x, 49, 99, CN(.44), 1.0, .72, CN(.36))
    for a, spans in ((n, ((-17.6, -10.6), (12.6, 35))), (s, ((-35, 35),)), (e, ((49, 99),))):                 # cornice
        for p in spans: u0, u1 = a.span(*p); a.b((u1 - u0, .34, .42), ((u0 + u1) / 2, 12.79, -.21), cp); a.b((u1 - u0, .22, .26), ((u0 + u1) / 2, 12.52, -.13), cp)
    duct(c, 11.6, 56.3, 84.0, c.top_ - 1.02, 2.2, 1.3); c.b((1.7, 1.2, 1.5), (11.6, c.top_ - .92, 55.7), ST(.46)); lath(c, 27.2, 70.5, 2.3, 1.9, rng, CN(.4))
    broken(n, 29.4, 10.1, 1.9, 1.05, 121, CN(.4)); broken(s, s.u(-28.6), 9.9, 2.1, 1.15, 123, CN(.4)); crumbs(s, s.u(-28.6), 2.2, 1.5, CN(.42), rng, 8)
    header(s, s.u(-10.4), s.u(26.0), s.u(24.85))
    return P


def morgue_items():
    P = Prop(N_ + 'MorgueItems'); rng = random.Random(130); n, s, w, e = (W(P, 'morgue', q) for q in 'NSWE'); f = At(P, 0, FL, 0)
    for x, z in ((-11.2, 70.9), (3.1, 70.9), (-11.2, 85.2), (3.1, 85.2)): insulator(P, x, z, rng)
    for x in (-4, 14): evaporator(s, s.u(x), rng)
    compressor(s, s.u(24.9), rng); cold_door(s, s.u(29.6), rng); stretchers(s, s.u(-17.85), rng)
    specimens(e, e.u(71.6), rng); aprons(e, e.u(77.4), rng); tags(e, e.u(94.6), rng)
    plates(f, 84.5, 93.3, 'z', 2, rng)(-4.0); plates(f, -5.1, 16.6, 'x', -1, rng)(94.4, (-1, -5.1, -2.9), True)  # one L corner (user 2026-12-17)                       # board -> machine, board -> transformer
    X0, X1, Z0, Z1 = -10.4, 2.3, 71.7, 84.4                                                                     # worn warning band round the plinth
    for i in range(13): x = X0 + .5 + i * .98; [f.b((.94, .03, .4), (x, .02, z), BS(.8) if i % 2 else IR(.16)) for z in (Z0 - .35, Z1 + .35) if not (z > Z1 and -5.2 < x < -2.8)]
    for i in range(13): z = Z0 + .5 + i * .98; [f.b((.4, .03, .94), (x, .02, z), BS(.8) if i % 2 else IR(.16)) for x in (X0 - .35, X1 + .35)]
    # a slotted gutter between the two rows of tables, every pedestal's waste run into it
    f.b((20.4, .05, .9), (19.0, .035, 81.4), IR(.3)); [f.b((.12, .04, .68), (9.2 + i * .4, .07, 81.4), IR(.52)) for i in range(50)]
    for x, z in ((14, 76), (26, 74), (12, 88), (24, 88)): k = 1 if z < 81 else -1; f.t([(x, 2.6, z + k * .42), (x, .9, z + k * .55), (x, .16, z + k * .9), (x, .12, 81.4 - k * .5)], .13, IR(.4), 8); f.c(.22, .14, (x, 2.5, z + k * .42), BS(.46), 10)
    # on the tables (bed 3.35 over the floor, rim 3.68)
    def table(x, z, yaw): return At(P, x, FL + 3.35, z, yaw)
    for x, z, yaw in ((14, 76, 180), (26, 74, 0), (12, 88, 180)):
        t = table(x, z, yaw); t.b((1.7, .34, .62), (0, .17, -2.5), OK(.4), .04); t.b((1.2, .1, .5), (0, .38, -2.5), OK(.46))
    t = table(14, 76, 180)                                                                                         # a sheet thrown back over the side
    sheet(t, lambda p, q: V(-1.1 + min(p * 4.2, 2.68) + .0, .12 + .1 * math.sin(p * 7 + q * 5) + .07 * math.sin(q * 13) + (.34 if 1.9 < p * 4.2 else .1 * p) - max(0, p * 4.2 - 2.68) * 1.15, .2 + q * 2.6 + .1 * math.sin(p * 8)), 18, 12, lambda c: (c.x - (3 if c.x > 1.45 else 0), c.y - 3, c.z), CV(.7))
    t = table(26, 74, 0); t.b((1.5, .08, 2.0), (.1, .06, .6), ST(.56)); [t.b(q, p, ST(.5)) for q, p in (((1.5, .16, .06), (.1, .12, -.4)), ((1.5, .16, .06), (.1, .12, 1.6)), ((.06, .16, 2.0), (-.65, .12, .6)), ((.06, .16, 2.0), (.85, .12, .6)))]
    for i in range(6): t.b((.9 - (i % 3) * .14, .05, .08), (.06, .14, -.15 + i * .28), ST(.68), 0, (0, rng.uniform(-12, 12), 0)); t.b((.3, .07, .11), (.42, .14, -.15 + i * .28), (OK(.3), BS(.5))[i % 2], 0, (0, rng.uniform(-8, 8), 0))
    t = table(12, 88, 180); t.add(at(lathe([(0, 0), (.4, 0), (.62, .34), (.66, .36), (.6, .4), (.36, .08), (0, .06)], 14), (.4, .01, 1.0)), EN(.8), True); [t.b((1.0, .1, .8), (-.5, .06 + i * .1, 1.6), CV((.66, .58, .7)[i]), 0, (0, rng.uniform(-6, 6), 0)) for i in range(3)]
    return P


JOBS3 = [(morgue_walls, 12), (morgue_items, 18)]
