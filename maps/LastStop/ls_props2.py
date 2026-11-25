# Last Stop v2 prop kit, part 2: forecourt, garage, diner, car wash, motel + laundromat, drive-in, street.
# Origin bottom centre, front -Z, 1 stud ~ 1 ft. Wall-mounted props: back on z = 0.
from ls_props import *
from pro_lib import spike

def drum_bm(h=2.9, r=.95, sides=10):
    """steel 55-gal drum: rolled rims + two rolling hoops"""
    return lathe([(r - .05, 0), (r, .1), (r, h * .33), (r + .05, h * .33 + .06), (r, h * .33 + .12), (r, h * .66), (r + .05, h * .66 + .06),
                  (r, h * .66 + .12), (r, h - .1), (r - .08, h), (0, h - .05)], sides)

# ================================================================== forecourt
def dispenser(seed=1):
    """multi-product fuel dispenser: plinth, hydraulics cabinet with louvred doors, column, display head (2 screens,
    keypad, grade buttons), nozzle boots + nozzles + hoses on both faces, blank top sign box."""
    P = Prop('Dispenser_s%d' % seed); rng = random.Random(seed)
    W, D = 3.6, 1.9
    B(P, (W + .2, .4, D + .2), (0, .2, 0), 'concrete', .05, base=.5)
    B(P, (W, 2.6, D), (0, .4 + 1.3, 0), 'steel', .06, base=.62, up=.12)
    for sd in (-1, 1):
        for k in range(2):
            x = -W / 4 + k * W / 2
            P.add(at(box((W / 2 - .3, 2.2, .04), .02), (x, 1.7, sd * (D / 2 + .02))), S('steel', base=.55, up=0, jit=0))
            for j in range(6): P.add(quad(W / 2 - .6, .05, 'z', sd * (D / 2 + .045), x, 1.0 + j * .18, flip=sd > 0), S('rubber', base=.3, up=0, jit=0))
    B(P, (W - .4, 1.0, D - .5), (0, 3.0 + .5, 0), 'red', .05, base=.5)                                 # column band
    B(P, (W + .1, 2.4, D + .1), (0, 4.0 + 1.2, 0), 'cream', .08, base=.75, up=.1)                     # display head
    for sd in (-1, 1):
        zf = sd * (D / 2 + .06)
        P.add(at(box((1.3, .8, .06), .02), (-.7, 5.6, zf)), S('rubber', base=.4, up=0, jit=0))
        P.gadd(at(box((1.1, .6, .02), 0), (-.7, 5.6, zf + sd * .03)), 'display')
        P.add(at(box((.9, .9, .06), .02), (.9, 5.0, zf)), S('rubber', base=.45, up=0, jit=0))
        P.add(quad(.7, .7, 'z', zf + sd * .035, .9, 5.0, flip=sd > 0), S('steel', base=.75, up=0, jit=0))
        for g, col in enumerate(('yellow', 'blue', 'red')):
            P.add(at(box((.45, .3, .06), .02), (-1.3 + g * .55, 4.45, zf)), S(col, base=.6, up=0, jit=0))
        # nozzle boot + nozzle + hose looping to the ground
        for x in (-1.2, 1.2):
            B(P, (.5, .7, .3), (x, 2.6, zf + sd * .2), 'rubber', .05, base=.4)
            P.add(at(box((.18, .55, .18), .03), (x, 2.75, zf + sd * .35), (sd * 20, 0, 0)), S('rubber', base=.25, up=.1, jit=0))
            T(P, [V(x, 3.0, zf + sd * .3), V(x + .2 * sd, 1.6, zf + sd * .9), V(x - .1, 1.5, zf + sd * .35), V(x, 3.8, zf + sd * .1)], .07, 'rubber', 4)
    B(P, (W + .3, 1.0, .6), (0, 6.4 + .5, 0), 'red', .06, base=.55)                                    # top sign box
    for sd in (-1, 1): P.add(quad(W, .7, 'z', sd * .31, 0, 6.9, flip=sd > 0), S('cream', base=.8, up=0, jit=0))
    return P

def pump_island(L=14.0, seed=1):
    """6-in curb island with rounded ends, yellow nose bollards, trash + squeegee stand, dispenser centre."""
    P = Prop('PumpIsland_s%d' % seed); W = 3.6
    poly = [(math.cos(a) * W / 2 + (L / 2 - W / 2) * (1 if math.cos(a) > 0 else -1), math.sin(a) * W / 2)
            for a in [k * math.tau / 20 for k in range(20)]]
    isl = ngon_prism(poly, -.3, .5); P.add(isl, S('concrete', base=.62, up=.15, jit=.03))
    rim = ngon_prism([(x * 1.02, z * 1.04) for x, z in poly], -.3, .1); P.add(rim, S('yellow', base=.55, up=.05, jit=0))
    for s in (-1, 1):
        for dz in ((0,) if True else ()):
            x = s * (L / 2 - 1.0)
            P.add(lathe([(.33, -.3), (.33, 3.4), (.2, 3.6), (0, 3.62)], 8), S('yellow', base=.62, up=.2, jit=0), True) if False else None
            sub = Sub(); sub.add(lathe([(.33, -.3), (.33, 3.4), (.2, 3.6), (0, 3.62)], 8), S('yellow', base=.62, up=.2, jit=0), True)
            sub.add(at(cyl(.35, .25, 8), (0, 2.6, 0)), S('rubber', base=.3, up=.1, jit=0)); sub.emit(P, (x, .5, 0))
    # trash can + squeegee bucket stand
    tx = -L / 2 + 3.0
    P.add(at(cyl(.75, 2.8, 10, .05), (tx, .5, 0)), S('steel', base=.45, up=.15, jit=0), True)
    P.add(at(cyl(.8, .3, 10, .05), (tx, 3.3, 0)), S('red', base=.5, up=.2, jit=0), True)
    T(P, [V(tx + 1.0, .5, 0), V(tx + 1.0, 3.0, 0)], .06, 'steel', 6)
    P.add(at(cyl(.35, .6, 8), (tx + 1.0, 3.0, 0)), S('blue', base=.5, up=.2, jit=0), True)
    T(P, [V(tx + .95, 3.3, .05), V(tx + .8, 4.6, .2)], .04, 'rubber', 5)
    return P

def canopy(W=42.0, D=26.0, H=16.0, cols=((-12, -6), (12, -6), (-12, 6), (12, 6))):
    """forecourt canopy: clad square columns with base guards, steel deck with recessed light grid (sodium glow),
    deep fascia band (red stripe + blank sign panels), gutter + downpipe on one column. Origin = ground centre."""
    P = Prop('Canopy')
    for x, z in cols:
        B(P, (1.8, 1.2, 1.8), (x, .6, z), 'concrete', .08, base=.55)
        B(P, (1.4, H - 1.2, 1.4), (x, 1.2 + (H - 1.2) / 2, z), 'cream', .06, base=.7, up=.05)
        for y in (2.2, H - 1.4): B(P, (1.55, .25, 1.55), (x, y, z), 'red', .03, base=.5)
    T(P, [V(cols[0][0] + .75, H - .5, cols[0][1]), V(cols[0][0] + .75, .3, cols[0][1])], .14, 'steel', 6)
    deck = box((W, .6, D), 0); at(deck, (0, H + .3, 0)); P.add(deck, S('steel', base=.55, up=-.1, jit=.02))
    for i in range(6):
        for j in range(4):
            x = -W / 2 + W / 6 * (i + .5); z = -D / 2 + D / 4 * (j + .5)
            P.add(at(box((2.2, .1, 2.2), 0), (x, H - .03, z)), S('steel', base=.75, up=0, jit=0))
            b = box((1.8, .06, 1.8), 0); at(b, (x, H - .1, z)); P.gadd(b, 'sodium')
    # fascia: 3.5 tall band, red stripe, blank sign faces front + back
    for sd in (-1, 1):
        P.add(at(box((W + .6, 3.5, .4), .08), (0, H + 1.4, sd * (D / 2 + .2))), S('cream', base=.82, up=.05, jit=.02))
        P.add(at(box((W + .62, .6, .42), .02), (0, H + .2, sd * (D / 2 + .2))), S('red', base=.55, up=0, jit=0))
        P.add(quad(12, 2.2, 'z', sd * (D / 2 + .42), 0, H + 1.7, flip=sd > 0), S('red', base=.45, up=0, jit=0))
    for sx in (-1, 1):
        P.add(at(box((.4, 3.5, D + .8), .08), (sx * (W / 2 + .1), H + 1.4, 0)), S('cream', base=.82, up=.05, jit=.02))
        P.add(at(box((.42, .6, D + .82), .02), (sx * (W / 2 + .1), H + .2, 0)), S('red', base=.55, up=0, jit=0))
    return P

def bollard(h=3.5):
    P = Prop('Bollard'); P.add(lathe([(.3, -.4), (.3, h - .2), (.18, h), (0, h + .02)], 8), S('yellow', base=.6, up=.25, jit=0), True)
    P.add(at(cyl(.32, .3, 8), (0, h - .9, 0)), S('rubber', base=.3, up=.1, jit=0), True); return P

def price_pylon():
    """tall roadside price sign: two I-beam legs on footings, cabinet with blank price panels + lit header, no text"""
    P = Prop('PricePylon')
    for x in (-3.2, 3.2):
        B(P, (1.6, .8, 1.6), (x, .3, 0), 'concrete', .06, base=.5)
        P.add(at(ibeam(16, .8, .6, .1, .1, 'y'), (x, .7, 0)), S('steel', base=.45, up=.1, jit=0))
    B(P, (9, 6, 1.4), (0, 16 + 3, 0), 'red', .1, base=.45)
    for sd in (-1, 1):
        P.add(quad(8.2, 2.0, 'z', sd * .71, 0, 20.6, flip=sd > 0), S('cream', base=.82, up=0, jit=0))
        for r in range(3):
            P.add(quad(5.0, .9, 'z', sd * .71, .8, 18.6 - r * 1.15, flip=sd > 0), S('rubber', base=.25, up=0, jit=0))
            P.add(quad(1.8, .9, 'z', sd * .71, -2.9, 18.6 - r * 1.15, flip=sd > 0), S(('yellow', 'blue', 'red')[r], base=.6, up=0, jit=0))
    b = box((8.6, .12, .5), 0); at(b, (0, 22.1, 0)); P.gadd(b, 'sodium')
    return P

def street_light(arm=6.0):
    """cobra-head street light: tapered pole on a base, mast arm, lamp head with sodium lens"""
    P = Prop('StreetLight')
    B(P, (1.6, .8, 1.6), (0, .2, 0), 'concrete', .08, base=.5)
    P.add(at(cyl(.32, 22, 8, 0, .18), (0, .6, 0)), S('steel', base=.5, up=.1, jit=0), True)
    T(P, [V(0, 21.5, 0), V(0, 22.4, -arm * .4), V(0, 22.6, -arm)], .14, 'steel', 6)
    P.add(at(hull([V(sx * .55, sy, sz) for sx in (-1, 1) for sy in (0, .5) for sz in (-1.4, .8)] + [V(0, .65, 0)]), (0, 22.1, -arm - .4)), S('steel', base=.6, up=.15, jit=0))
    b = box((.8, .05, 1.8), 0); at(b, (0, 22.08, -arm - .5)); P.gadd(b, 'sodium')
    return P

# ================================================================== vehicles
def car(kind='sedan', col='blue', seed=1, wreck=0):
    """late-70s/80s car: lofted body from Z-Y profiles (hood, cabin, trunk), glass band, bumpers, grille, lights,
    wheels with hubs + arches darkened, door seams. wreck: 1 = flat tyres + broken glass + dented, 2 = burnt."""
    rng = random.Random(seed); P = Prop('Car_%s_%s_%d_w%d' % (kind, col, seed, wreck))
    L = {'sedan': 16.0, 'wagon': 16.2, 'pickup': 17.5}[kind]; Wd = 6.2
    body = col if wreck < 2 else 'rubber'
    sink = .35 if wreck else 0
    # lower body: profile along z (front = -z), extruded across x
    lo = [(-L / 2, 1.1), (-L / 2 + .3, .75), (L / 2 - .3, .75), (L / 2, 1.15), (L / 2, 2.6), (L / 2 - 3.6 if kind != 'pickup' else L / 2, 2.85),
          (-L / 2 + 4.2, 2.95), (-L / 2, 2.6)]
    P.add(at(prism_x([(z, y - sink) for z, y in lo], -Wd / 2, Wd / 2), (0, 0, 0)), S(body, base=.5, up=.25, jit=.04, seed=seed))
    # cabin (glass band + roof)
    if kind == 'pickup': cab = [(-L / 2 + 4.6, 2.9), (-L / 2 + 5.8, 4.9), (-L / 2 + 8.4, 4.9), (-L / 2 + 8.6, 2.9)]
    elif kind == 'wagon': cab = [(-L / 2 + 4.4, 2.9), (-L / 2 + 6.4, 4.6), (L / 2 - .6, 4.6), (L / 2 - .2, 2.6)]
    else: cab = [(-L / 2 + 4.4, 2.9), (-L / 2 + 6.4, 4.5), (L / 2 - 5.0, 4.5), (L / 2 - 3.4, 2.85)]
    gl = prism_x([(z, y - sink) for z, y in cab], -Wd / 2 + .35, Wd / 2 - .35)
    P.add(gl, SF(lambda c, n: ('glass', .35 if not wreck else .25) if abs(n.y) < .9 else (body, .5), up=.2))
    roof = [(z, y + .12) for z, y in cab[1:3]]
    P.add(at(box((Wd - .6, .2, roof[1][0] - roof[0][0] + .2), .06), (0, roof[0][1] - sink, (roof[0][0] + roof[1][0]) / 2)), S(body, base=.55, up=.25, jit=0))
    for s in (-1, 1):   # pillars
        for z, y in (cab[1], cab[2]):
            pass
    if kind == 'pickup':    # bed walls
        for s in (-1, 1): B(P, (.25, 1.4, L / 2 - .4), (s * (Wd / 2 - .15), 3.3 - sink, L / 4 + .2), body, .04, base=.5)
        B(P, (Wd, 1.4, .25), (0, 3.3 - sink, L / 2 - .15), body, .04, base=.5)
        P.add(quad(Wd - .6, L / 2 - .6, 'y', 2.62 - sink, 0, L / 4 + .2), S('rubber', base=.35, up=0, jit=0))
    # bumpers, grille, lights, seams
    for zs in (-1, 1):
        P.add(at(box((Wd + .2, .5, .45), .12), (0, 1.25 - sink, zs * (L / 2 + .1))), S('steel', base=.72, up=.2, jit=0))
        for sx in (-1, 1):
            if zs < 0: P.add(quad(.9, .45, 'z', -L / 2 - .02, sx * 2.3, 2.1 - sink), S('cream' if not wreck else 'glass', base=.85, up=0, jit=0))
            else: P.add(quad(1.0, .4, 'z', L / 2 + .02, sx * 2.3, 2.1 - sink, flip=True), S('red', base=.55, up=0, jit=0))
    P.add(quad(3.2, .55, 'z', -L / 2 - .02, 0, 2.05 - sink), S('rubber', base=.25, up=0, jit=0))
    for sx in (-1, 1):
        for z in (-L / 2 + 6.4, -L / 2 + 10.0):
            if kind == 'pickup' and z > -L / 2 + 9: continue
            P.add(quad(.05, 1.8, 'x', sx * (Wd / 2 + .01), z, 1.9 - sink, flip=sx < 0), S('rubber', base=.3, up=0, jit=0))
        P.add(quad(.5, .08, 'x', sx * (Wd / 2 + .01), -L / 2 + 7.2, 2.3 - sink, flip=sx < 0), S('steel', base=.8, up=0, jit=0))
        P.add(quad(L - 1.0, .1, 'x', sx * (Wd / 2 + .012), 0, 2.62 - sink, flip=sx < 0), S('steel', base=.78, up=0, jit=0))        # beltline chrome
        P.add(quad(L - 1.2, .25, 'x', sx * (Wd / 2 + .012), 0, 1.0 - sink, flip=sx < 0), S('rubber', base=.3, up=0, jit=0))          # rocker shadow
        P.add(at(box((.5, .35, .25), .05), (sx * (Wd / 2 + .25), 3.15 - sink, -L / 2 + 4.6)), S(body, base=.45, up=.2, jit=0))      # mirror
    # wheels
    for sx in (-1, 1):
        for z in (-L / 2 + 2.9, L / 2 - 3.2):
            r = 1.25; flat = .3 if wreck else 0
            w = cyl(r, .8, 12, 0, None, -.4); at(w, (0, 0, 0), (0, 0, 90)); at(w, (sx * (Wd / 2 - .3), r - flat, z))
            if flat: [setattr(v, 'co', V(v.co.x, max(v.co.y, .02), v.co.z)) for v in w.verts]
            P.add(w, SF(lambda c, n: ('rubber', .3) if abs(n.x) < .9 else ('rubber', .45), up=0))
            hub = cyl(.6, .1, 8, 0, None, -.05); at(hub, (0, 0, 0), (0, 0, 90)); at(hub, (sx * (Wd / 2 + .12), r - flat, z))
            P.add(hub, S('steel', base=.75, up=.1, jit=0))
    if wreck == 2:
        for k in range(5): P.add(quad(rng.uniform(1, 2), rng.uniform(.6, 1.4), 'x', rng.choice((-1, 1)) * (Wd / 2 + .02), rng.uniform(-L / 3, L / 3), rng.uniform(1.4, 2.6) - sink), S('dirt', base=.3, up=0, jit=0))
    return P

def semi_wreck(seed=2):
    """jackknifed box trailer on its side + cab: closes a road end. Trailer 40 x 8.5 x 13, ribbed walls, rear doors, landing gear."""
    P = Prop('SemiWreck_s%d' % seed)
    TL, TW, TH = 40.0, 8.5, 12.5
    t = Sub()
    t.add(at(box((TW, TH, TL), .2), (0, TH / 2, 0)), S('cream', base=.72, up=.1, jit=.04, seed=seed))
    for k in range(13):
        z = -TL / 2 + 1.5 + k * 3.1
        for sx in (-1, 1): t.add(at(box((.2, TH - .6, .25), 0), (sx * (TW / 2 + .08), TH / 2, z)), S('cream', base=.6, up=.05, jit=0))
    t.add(at(box((TW + .3, .6, TL + .2), .06), (0, .6, 0)), S('steel', base=.4, up=.05, jit=0))
    t.add(quad(TW - .6, TH - 1, 'z', TL / 2 + .11, 0, TH / 2, flip=True), S('steel', base=.6, up=0, jit=0))
    t.add(quad(.12, TH - 1, 'z', TL / 2 + .12, 0, TH / 2, flip=True), S('rubber', base=.3, up=0, jit=0))
    for x in (-2.5, 2.5): t.add(at(box((.6, 3.2, .6), 0), (x, -1.6, -TL / 2 + 8)), S('steel', base=.4, up=.1, jit=0))
    for x in (-3.2, -1.3, 1.3, 3.2):
        for z in (TL / 2 - 5, TL / 2 - 8.5):
            w = cyl(1.6, 1.0, 10, 0, None, -.5); at(w, (0, 0, 0), (0, 0, 90)); at(w, (x, -1.2, z)); t.add(w, S('rubber', base=.3, up=0, jit=0))
    t.emit(P, (0, TW / 2 + .2, 0), [(0, 0, 90), (0, 18, 0)])        # on its side, slewed across the road
    # cab: boxy tractor nose + sleeper, upright, angled
    c = Sub()
    c.add(at(box((8.2, 7.0, 9.0), .3), (0, 4.5, 0)), S('red', base=.45, up=.2, jit=.03))
    c.add(at(box((8.0, 4.0, 6.0), .3), (0, 3.0, -7.0)), S('red', base=.5, up=.2, jit=.03))
    c.add(at(box((7.2, 2.6, .2), 0), (0, 6.5, -4.55)), S('glass', base=.3, up=0, jit=0))
    c.add(at(box((7.0, 2.4, .3), .05), (0, 2.8, -10.1)), S('steel', base=.7, up=.1, jit=0))
    for x in (-3.6, 3.6):
        for z in (-7.5, 2.5):
            w = cyl(1.8, 1.2, 10, 0, None, -.6); at(w, (0, 0, 0), (0, 0, 90)); at(w, (x, 1.8, z)); c.add(w, S('rubber', base=.3, up=0, jit=0))
        c.add(at(cyl(.3, 5, 6), (x * 1.18, 4, 4)), S('steel', base=.8, up=.2, jit=0))
    c.emit(P, (-10, 0, -TL / 2 - 4), [(0, -55, 0)])
    return P

# ================================================================== garage
def lift_2post(car_up=True, col='teal'):
    """two-post lift: posts with carriages, swing arms + pads, overhead bar, power unit, optional car raised 5.5 ft"""
    P = Prop('Lift%s' % ('_car' if car_up else ''))
    for sx in (-1, 1):
        x = sx * 5.6
        B(P, (1.4, .3, 1.8), (x, .15, 0), 'steel', .03, base=.4)
        B(P, (1.0, 12.0, 1.3), (x, 6.15, 0), 'red', .05, base=.5, up=.05)
        B(P, (.5, 12.0, .3), (x - sx * .55, 6.15, 0), 'steel', .02, base=.35)
        B(P, (.9, 1.8, 1.0), (x - sx * .9, 5.0, 0), 'steel', .05, base=.55)          # carriage
        for z in (-1, 1):
            arm = Sub(); arm.add(at(box((.45, .35, 4.2), .04), (0, 0, -2.1 * z)), S('steel', base=.6, up=.15, jit=0))
            arm.add(at(cyl(.45, .3, 8), (0, .17, -4.1 * z)), S('rubber', base=.3, up=.1, jit=0), True)
            arm.emit(P, (x - sx * 1.2, 4.4, 0), [(0, sx * z * 20, 0)])
    B(P, (12.2, .7, .7), (0, 12.4, 0), 'red', .05, base=.45)
    B(P, (1.0, 1.6, .9), (6.7, 3.0, .9), 'blue', .05, base=.45)
    T(P, [V(6.2, 3.8, .9), V(5.6, 11.8, .4), V(-5.6, 12.0, .4)], .06, 'rubber', 5)
    if car_up:
        c = car('sedan', col, 4, 0, 1); c2 = Sub()
        mb = c.solid
        for i, (x, y, z) in enumerate(mb.V): mb.V[i] = (x, y + 4.6, z)
        P.solid.merge(mb)
    return P

def tool_chest(seed=1):
    """roller tool chest + top box: drawers with pulls, castors, handle bar, lid; red with black trim"""
    P = Prop('ToolChest_s%d' % seed); rng = random.Random(seed)
    for x in (-1.8, 1.8):
        for z in (-.6, .6): CY(P, .18, .35, (x, 0, z), 'rubber', 6)
    B(P, (4.4, 3.2, 1.6), (0, .35 + 1.6, 0), 'red', .06, base=.5)
    ys = [.7, 1.1, 1.5, 1.9, 2.4, 3.0]
    for i, y in enumerate(ys[:-1]):
        h = ys[i + 1] - y - .05
        for c in ((-1.05, 2.0), (1.05, 2.0)) if i < 3 else ((0, 4.1),):
            P.add(quad(c[1], h, 'z', -.81, c[0], y + h / 2), S('red', base=.42, up=0, jit=0))
            P.add(at(box((c[1] * .6, .06, .1), 0), (c[0], y + h - .12, -.85)), S('steel', base=.82, up=.1, jit=0))
    B(P, (4.4, 2.0, 1.5), (0, 3.6 + 1.0, .05), 'red', .06, base=.55)
    for i in range(4): P.add(quad(4.0, .35, 'z', -.71, 0, 3.85 + i * .45), S('red', base=.42 + (i % 2) * .04, up=0, jit=0))
    B(P, (4.5, .2, 1.6), (0, 5.7, .05), 'rubber', .04, base=.4)
    T(P, [V(-2.4, 2.5, -.4), V(-2.6, 2.5, -.4), V(-2.6, 2.5, .4), V(-2.4, 2.5, .4)], .05, 'steel', 6, cap=False)
    return P

def workbench(L=8.0, seed=2):
    """steel-legged bench, timber top, lower shelf with boxes, vice, pegboard back panel with outlined tools"""
    P = Prop('Workbench_s%d' % seed); rng = random.Random(seed)
    for x in (-L / 2 + .3, L / 2 - .3):
        for z in (-.9, .9 - .1): B(P, (.2, 3.0, .2), (x, 1.5, z - .2), 'steel', .02, base=.4)
    B(P, (L, .25, 2.4), (0, 3.1, -.3), 'wood', .04, base=.55)
    B(P, (L - .4, .1, 2.0), (0, .8, -.3), 'steel', .02, base=.45)
    for k in range(3): B(P, (1.6, 1.0, 1.4), (-L / 2 + 1.4 + k * 2.6, 1.35, -.3), rng.choice(['cream', 'blue', 'red']), .03, base=.5)
    B(P, (L, 4.0, .15), (0, 3.2 + 2.0 + .1, .85), 'laminate', .02, base=.62)
    for k in range(9):
        x = -L / 2 + .8 + k * .85
        T(P, [V(x, 6.6, .74), V(x + rng.uniform(-.1, .1), 6.6 - rng.uniform(.8, 1.6), .74)], .05, rng.choice(['steel', 'red', 'rubber']), 4)
    B(P, (.7, .5, .6), (L / 2 - 1.0, 3.5, -1.2), 'blue', .05, base=.45)
    B(P, (.2, .2, 1.0), (L / 2 - 1.0, 3.6, -1.7), 'steel', .03, base=.7)
    return P

def compressor():
    """horizontal tank air compressor: tank on feet, motor + belt guard, pressure gauge, hose coil"""
    P = Prop('Compressor')
    t = lathe([(0, -3), (.9, -2.9), (1.1, -2.6), (1.1, 2.6), (.9, 2.9), (0, 3)], 12); at(t, (0, 0, 0), (0, 0, 90)); at(t, (0, 1.6, 0))
    P.add(t, S('red', base=.5, up=.25, jit=0), True)
    for x in (-2, 2): B(P, (.4, .6, 1.8), (x, .3, 0), 'steel', .03, base=.4)
    B(P, (1.6, 1.2, 1.4), (-.8, 3.2, 0), 'rubber', .06, base=.4)
    B(P, (.4, 1.4, 1.2), (.6, 3.3, 0), 'steel', .05, base=.55)
    P.add(at(cyl(.25, .1, 8), (1.6, 2.7, -.5), (90, 0, 0)), S('cream', base=.9, up=0, jit=0))
    T(P, [V(2.5, 1.2, -1.0)] + [V(2.5 + math.cos(a) * .9, .25 + .1 * k, -1.8 + math.sin(a) * .9) for k, a in enumerate([i * .7 for i in range(18)])], .07, 'yellow', 5, cap=False)
    return P

def tire_stack(n=4, seed=3):
    P = Prop('Tires%d_s%d' % (n, seed)); rng = random.Random(seed)
    for k in range(n):
        tr = lathe([(1.0, 0), (1.25, .1), (1.3, .4), (1.25, .7), (1.0, .8)], 12, closed=True)
        at(tr, (rng.uniform(-.15, .15), k * .8, rng.uniform(-.15, .15))); P.add(tr, S('rubber', base=.35, up=.3, jit=0), True)
    return P

def oil_drum(col='blue', seed=1):
    P = Prop('Drum_%s_%d' % (col, seed)); d = drum_bm(2.9, .95, 10); P.add(d, S(col, base=.45, up=.3, jit=.04, seed=seed), True)
    P.add(at(cyl(.12, .06, 6), (.45, 2.9, 0)), S('steel', base=.5, up=.2, jit=0)); return P

def rollup_door(W=12.0, H=11.0, open_=0.0):
    """sectional roll-up door in its frame: track rails, horizontal ribbed panels with a window row, bottom seal,
    header box. open_ 0..1 raises it. Back on z = 0 (wall plane), face -z."""
    P = Prop('Rollup%d_%d' % (int(W), int(open_ * 10)))
    for sx in (-1, 1): B(P, (.4, H + .5, .5), (sx * (W / 2 + .2), (H + .5) / 2, -.25), 'steel', .03, base=.45)
    B(P, (W + 1.2, 1.4, 1.2), (0, H + .9, -.4), 'steel', .05, base=.5)
    n = 5; ph = H / n; lift = open_ * (H - 1.5)
    for k in range(n):
        y = lift + k * ph
        if y + ph > H + .2: continue
        P.add(at(box((W, ph - .06, .2), .04), (0, y + ph / 2, -.15)), S('cream', base=.68 - .03 * (k % 2), up=.05, jit=.03, seed=k))
        P.add(quad(W - .6, .06, 'z', -.26, 0, y + ph * .35), S('cream', base=.5, up=0, jit=0))
        if k == 3:
            for j in range(4): P.add(quad(W / 4 - 1.2, ph * .45, 'z', -.27, -W / 2 + W / 8 + j * W / 4, y + ph * .55), S('glass', base=.3, up=0, jit=0))
    B(P, (W, .2, .3), (0, lift + .1, -.15), 'rubber', .02, base=.4)
    return P

def oil_stain(seed=1):
    rng = random.Random(seed); P = Prop('Stain_s%d' % seed)
    pts = [(math.cos(a) * rng.uniform(1.2, 2.4), math.sin(a) * rng.uniform(1.0, 2.0)) for a in [k * math.tau / 12 for k in range(12)]]
    P.add(ngon_prism(pts, .0, .03), S('wood', base=.2, up=0, jit=0)); return P             # dark brown oil, not pure black

# ================================================================== diner
def booth(seed=1):
    """diner booth pair facing a pedestal table: tufted red vinyl seats + backs on chrome-trim plinths, laminate table
    with steel edge band, condiment caddy, napkin box. Length along Z, against the wall at x = +."""
    P = Prop('Booth_s%d' % seed)
    for zs in (-1, 1):
        z = zs * 3.1
        B(P, (5.0, 1.5, 1.8), (0, .75, z), 'red', .12, base=.38)
        B(P, (5.0, .3, 1.8), (0, 1.6, z), 'red', .14, base=.55)
        back = box((5.0, 2.6, .7), .2); at(back, (0, 1.75 + 1.3, z + zs * .7)); P.add(back, S('red', base=.5, up=.1, jit=.02))
        for k in range(4): P.add(quad(.06, 2.2, 'z', z + zs * .34, -1.8 + k * 1.2, 3.05, flip=zs < 0), S('red', base=.3, up=0, jit=0))
        P.add(at(box((5.05, .12, 1.85), .02), (0, .1, z)), S('steel', base=.8, up=.1, jit=0))
        P.add(at(box((5.05, .15, .75), .03), (0, 4.4, z + zs * .7)), S('steel', base=.8, up=.15, jit=0))
    P.add(at(cyl(.2, 2.4, 8), (0, 0, 0)), S('steel', base=.75, up=.1, jit=0), True)
    P.add(at(cyl(.9, .1, 8), (0, 0, 0)), S('steel', base=.6, up=.1, jit=0), True)
    B(P, (4.4, .14, 2.8), (0, 2.5, 0), 'laminate', .03, base=.65)
    P.add(at(box((4.46, .1, 2.86), 0), (0, 2.43, 0)), S('steel', base=.82, up=0, jit=0))
    B(P, (.7, .5, .4), (1.5, 2.8, 0), 'steel', .04, base=.7)
    for k, col in enumerate(('red', 'yellow')): P.add(at(cyl(.1, .5, 6), (1.3 + k * .3, 2.57, .3)), S(col, base=.55, up=.2, jit=0))
    return P

def diner_counter(L=24.0, seed=3):
    """diner counter: quilted steel front panels, laminate top with chrome edge, pedestal stools with red tops, pie case
    + napkin dispensers + sugar shakers on top. Customers on -z."""
    P = Prop('DinerCounter_s%d' % seed); rng = random.Random(seed); H = 3.5
    B(P, (L, .4, 2.2), (0, .2, .3), 'rubber', .02, base=.4)
    B(P, (L, H - .5, 2.0), (0, .4 + (H - .5) / 2, .3), 'cream', .03, base=.55)
    n = int(L / 2)
    for k in range(n):
        x = -L / 2 + 1 + k * 2
        P.add(at(box((1.9, H - 1.0, .05), .02), (x, .4 + (H - .5) / 2, -.73)), S('steel', base=.72 - .04 * (k % 2), up=0, jit=0))
        P.add(quad(1.7, .06, 'z', -.77, x, 1.6), S('steel', base=.45, up=0, jit=0))
    B(P, (L + .3, .16, 2.8), (0, H - .05, 0), 'laminate', .05, base=.6)
    P.add(at(box((L + .34, .12, .1), 0), (0, H - .08, -1.42)), S('steel', base=.85, up=.1, jit=0))
    for k in range(n - 1):     # stools
        x = -L / 2 + 2 + k * 2
        st = Sub()
        st.add(at(cyl(.75, .12, 10), (0, 0, 0)), S('steel', base=.6, up=.2, jit=0), True)
        st.add(at(cyl(.12, 2.2, 6), (0, .1, 0)), S('steel', base=.75, up=.1, jit=0), True)
        st.add(lathe([(.8, 0), (.85, .3), (.6, .42), (0, .45)], 10), S('red', base=.5, up=.3, jit=0), True)
        for b in st.items[-1:]: at(b[0], (0, 2.3, 0))
        st.emit(P, (x, 0, -2.4))
        if k % 3 == 1:
            P.add(at(box((.5, .55, .3), .04), (x, H + .3, -.6)), S('steel', base=.8, up=.15, jit=0))
            for j, col in enumerate(('cream', 'cream')): P.add(lathe([(.1, 0), (.1, .35), (.06, .45), (0, .45)], 6), S(col, base=.85, up=.1, jit=0), True) if False else None
    # pie case (dome on a stand) at one end
    P.add(at(cyl(.8, .1, 10), (L / 2 - 2.0, H + .05, .2)), S('steel', base=.8, up=.2, jit=0), True)
    P.add(lathe([(.75, 0), (.75, .5), (.55, .9), (.15, 1.05), (.2, 1.2), (0, 1.22)], 10), S('glass', base=.7, up=.2, jit=0), True) if False else None
    dome = lathe([(.75, 0), (.75, .5), (.55, .9), (.15, 1.05), (.2, 1.2), (0, 1.22)], 10); at(dome, (L / 2 - 2.0, H + .15, .2)); P.add(dome, S('glass', base=.7, up=.2, jit=0), True)
    pie = cyl(.55, .25, 10); at(pie, (L / 2 - 2.0, H + .15, .2)); P.add(pie, S('laminate', base=.75, up=.2, jit=0), True)
    return P

def backbar(L=20.0, seed=4, urns=True):
    """diner back bar against the wall: lower steel cabinets, coffee urns, shake mixer, cake stand, menu board (blank),
    shelf with mugs. Back on z = 0."""
    P = Prop('Backbar_s%d' % seed); rng = random.Random(seed)
    B(P, (L, 3.2, 2.2), (0, 1.6, -1.1), 'steel', .04, base=.6)
    for k in range(int(L / 2.5)):
        x = -L / 2 + 1.25 + k * 2.5
        P.add(quad(2.3, 2.6, 'z', -2.21, x, 1.6), S('steel', base=.5 + .05 * (k % 2), up=0, jit=0))
        P.add(at(box((.8, .06, .08), 0), (x, 2.7, -2.25)), S('steel', base=.85, up=0, jit=0))
    B(P, (L + .2, .14, 2.3), (0, 3.25, -1.1), 'laminate', .04, base=.55)
    for k in range(2 if urns else 0):         # coffee urns
        u = lathe([(.7, 0), (.7, .3), (.6, .4), (.6, 2.0), (.65, 2.1), (.4, 2.4), (.1, 2.5), (0, 2.55)], 10); at(u, (-L / 2 + 2 + k * 1.8, 3.32, -1.2))
        P.add(u, S('steel', base=.8, up=.2, jit=0), True)
        P.add(at(box((.12, .3, .3), .02), (-L / 2 + 2 + k * 1.8, 3.6, -1.95)), S('rubber', base=.3, up=0, jit=0))
    mx = -L / 2 + 6        # shake mixer: green base, 3 spindles, cups
    B(P, (1.6, .4, .8), (mx, 3.52, -1.3), 'teal', .05, base=.5)
    B(P, (.5, 1.8, .6), (mx, 3.32 + 1.3, -1.0), 'teal', .06, base=.55)
    B(P, (1.6, .5, .9), (mx, 4.6, -1.35), 'teal', .06, base=.55)
    for j in range(3): P.add(at(cyl(.22, .9, 8, 0, .26), (mx - .5 + j * .5, 3.72, -1.55)), S('steel', base=.85, up=.2, jit=0), True)
    B(P, (L * .5, 3.0, .15), (L * .2, 7.5, -.08), 'rubber', .03, base=.3)     # menu board (blank)
    for r in range(4): P.add(quad(L * .45, .12, 'z', -.17, L * .2, 6.5 + r * .65), S('cream', base=.55, up=0, jit=0))
    B(P, (L * .4, .12, .9), (-L * .25, 6.0, -.45), 'laminate', .02, base=.55)
    for k in range(8): P.add(at(cyl(.2, .4, 8), (-L * .25 - 3 + k * .8, 6.06, -.45)), S('cream', base=.85, up=.2, jit=0), True)
    return P

def jukebox():
    """arched-top jukebox: wood cabinet, chrome grille, glass dome window, glowing coloured tubes along the arch"""
    P = Prop('Jukebox')
    prof = [(-1.6, 0), (1.6, 0), (1.6, 3.6)] + [(math.cos(a) * 1.6, 3.6 + math.sin(a) * 1.4) for a in [k * math.pi / 10 for k in range(1, 10)]] + [(-1.6, 3.6)]
    body = prism_z(prof, -.9, .9); P.add(body, S('laminate', base=.45, up=.1, jit=.03))
    inner = [(x * .78, 3.6 + (y - 3.6) * .7) for x, y in prof[3:-1]]
    for k in range(len(inner) - 1):
        a, b = inner[k], inner[k + 1]
        P.gadd(at(box((max(.1, math.hypot(b[0] - a[0], b[1] - a[1])), .15, .1), 0), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, -.92), (0, 0, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])))), 'neon' if k % 2 else 'amber')
    P.add(quad(2.0, 1.4, 'z', -.92, 0, 3.6), S('glass', base=.4, up=0, jit=0))
    P.add(quad(2.4, 1.6, 'z', -.92, 0, 1.4), S('steel', base=.7, up=0, jit=0))
    for k in range(7): P.add(quad(2.2, .06, 'z', -.93, 0, .75 + k * .22), S('steel', base=.4, up=0, jit=0))
    for sx in (-1, 1): P.gadd(at(box((.12, 3.0, .12), 0), (sx * 1.35, 1.9, -.92)), 'amber')
    return P

def neon_owl(scale=1.0):
    """roof neon: an owl outline (head, ear tufts, eyes, wings, perch) as glowing tubes on a steel back frame + 2 posts"""
    P = Prop('NeonOwl'); s = scale
    B(P, (10 * s, 9 * s, .3), (0, 4.5 * s + 1.5, .2), 'steel', .05, base=.3)
    for x in (-3 * s, 3 * s): B(P, (.4, 1.6, .4), (x, .8, .3), 'steel', .03, base=.4)
    def tube_loop(pts, key, r=.13):
        pp = [V(x * s, y * s + 1.5, -.1) for x, y in pts]
        T(P, pp, r, 'steel', 5, cap=False) if False else None
        for a, b in zip(pp, pp[1:]):
            d = b - a; L = d.length
            if L < .01: continue
            bm = box((L, r * 2, r * 2), 0); at(bm, (0, 0, 0), (0, 0, math.degrees(math.atan2(d.y, d.x)))); at(bm, (a + b) / 2); P.gadd(bm, key)
    body = [(math.cos(a) * 2.6, 4.0 + math.sin(a) * 3.4) for a in [k * math.tau / 18 for k in range(19)]]
    tube_loop(body, 'neon')
    tube_loop([(-2.2, 6.6), (-2.8, 8.6), (-1.0, 7.2)], 'neon'); tube_loop([(2.2, 6.6), (2.8, 8.6), (1.0, 7.2)], 'neon')
    for ex in (-1.1, 1.1): tube_loop([(ex + math.cos(a) * .8, 5.6 + math.sin(a) * .8) for a in [k * math.tau / 10 for k in range(11)]], 'amber')
    tube_loop([(-.3, 4.9), (0, 4.4), (.3, 4.9)], 'amber')
    tube_loop([(-4.5, .6), (4.5, .6)], 'amber')
    tube_loop([(-2.4, 4.4), (-3.8, 2.4), (-2.2, 1.0)], 'neon'); tube_loop([(2.4, 4.4), (3.8, 2.4), (2.2, 1.0)], 'neon')
    return P

def pendant():
    """diner pendant: cord + enamel cone shade with an amber bulb glow; origin = ceiling point, hangs down 3"""
    P = Prop('Pendant'); T(P, [V(0, 0, 0), V(0, -2.4, 0)], .03, 'rubber', 4)
    sh = lathe([(.15, -2.3), (.25, -2.45), (1.0, -3.0), (1.05, -3.05), (0, -3.05)], 10); P.add(sh, S('red', base=.5, up=-.2, jit=0), True)
    P.gadd(at(cyl(.35, .12, 8), (0, -3.15, 0)), 'amber'); return P

# ================================================================== car wash
def wash_arch(kind='brush', W=16.0, H=12.0):
    """tunnel equipment over the 8-ft lane: steel portal frame + kind: 'brush' (2 side wrap brushes = stacked foam
    discs), 'mitter' (curtain of hanging cloth strips), 'dryer' (blower nozzles), 'spray' (pipe arch with nozzles)."""
    P = Prop('WashArch_%s' % kind)
    for sx in (-1, 1):
        B(P, (.6, H, .6), (sx * (W / 2 - .5), H / 2, 0), 'steel', .03, base=.55)
        B(P, (1.4, .3, 1.4), (sx * (W / 2 - .5), .15, 0), 'steel', .03, base=.4)
    B(P, (W, .7, .7), (0, H - .35, 0), 'steel', .04, base=.6)
    if kind == 'brush':
        for sx in (-1, 1):
            T(P, [V(sx * 4.6, H - .7, 0), V(sx * 4.6, .8, 0)], .12, 'steel', 6)
            for k in range(12):
                d = lathe([(.3, 0), (1.6, .05), (1.75, .3), (1.6, .55), (.3, .6)], 8, closed=True); at(d, (sx * 4.6, .9 + k * .78, 0), (0, k * 9, 0))
                P.add(d, S('blue' if k % 2 else 'red', base=.5, up=.25, jit=0), True)
    elif kind == 'mitter':
        B(P, (W - 2, .3, 4.0), (0, H - 1.0, 0), 'steel', .03, base=.5)
        for i in range(18):
            for z in (-1.5, 0, 1.5):
                x = -6.8 + i * .8
                P.add(at(box((.6, 7.0, .05), 0), (x, H - 1.2 - 3.5, z), (0, 0, (i * 7) % 11 - 5)), S('cream' if (i + int(z)) % 3 else 'blue', base=.55, up=0, jit=.06, seed=i))
    elif kind == 'dryer':
        for sx in (-1, 1):
            B(P, (1.2, 7.0, 1.2), (sx * 5.5, 3.5 + 1.0, 0), 'cream', .1, base=.65)
            for k in range(3): P.add(at(cyl(.4, .9, 8, 0, .25), (sx * 4.8, 2 + k * 2.5, 0), (0, 0, sx * 90)), S('rubber', base=.35, up=.1, jit=0))
        B(P, (W - 4, 1.4, 1.4), (0, H - 1.8, 0), 'cream', .1, base=.65)
    else:
        T(P, [V(-W / 2 + 1, 1, -.6), V(-W / 2 + 1, H - 1.4, -.6), V(W / 2 - 1, H - 1.4, -.6), V(W / 2 - 1, 1, -.6)], .14, 'blue', 6)
        for k in range(10): P.add(at(cyl(.08, .25, 5), (-6 + k * 1.3, H - 1.65, -.6)), S('steel', base=.8, up=0, jit=0))
    return P

def conveyor_rail(L=40.0):
    """car wash conveyor along the lane: steel channel, roller pins, side guide rail, floor drain grate"""
    P = Prop('Conveyor%d' % int(L))
    B(P, (1.2, .3, L), (0, .1, 0), 'steel', .03, base=.4)
    for k in range(int(L / 3)): P.add(at(cyl(.2, .3, 6), (0, .2, -L / 2 + 1.5 + k * 3)), S('yellow', base=.55, up=.2, jit=0))
    B(P, (.4, .5, L), (3.0, .25, 0), 'steel', .03, base=.55)
    for k in range(int(L / 4)): P.add(quad(1.6, 2.4, 'y', .02, -2.0, -L / 2 + 2 + k * 4), S('rubber', base=.3, up=0, jit=0))
    return P

def pay_kiosk():
    """car wash entry pay station on a pedestal: angled head with screen + keypad + card slot, hood, bollard beside"""
    P = Prop('PayKiosk')
    B(P, (1.6, .4, 1.6), (0, .2, 0), 'concrete', .05, base=.5)
    B(P, (1.0, 3.2, 1.0), (0, .4 + 1.6, 0), 'steel', .05, base=.5)
    P.add(at(prism_x([(-.9, 0), (.8, 0), (.8, 2.4), (-.3, 2.4)], -1.1, 1.1), (0, 3.6, 0)), S('blue', base=.45, up=.1, jit=0))
    P.gadd(at(box((1.2, .8, .02), 0), (0, 5.0, -.62), (-14, 0, 0)), 'display')
    B(P, (2.6, .2, 2.0), (0, 6.2, -.1), 'steel', .05, base=.6)
    bl = bollard(4.0); P.solid.merge(bl.solid) if False else None
    return P

# ================================================================== motel + laundromat
def washer(seed=1):
    """front-load coin washer: white cabinet, round door with chrome ring + dark glass, control panel, coin slide"""
    P = Prop('Washer_s%d' % seed)
    B(P, (2.25, 3.6, 2.5), (0, 1.8, 0), 'cream', .08, base=.82, up=.1, jit=.02)
    B(P, (2.25, .7, .5), (0, 3.95, .9), 'teal', .06, base=.5)
    d = cyl(.85, .14, 14); at(d, (0, 0, 0), (90, 0, 0)); at(d, (0, 2.0, -1.25)); P.add(d, S('steel', base=.8, up=.1, jit=0), True)
    g = cyl(.65, .06, 14); at(g, (0, 0, 0), (90, 0, 0)); at(g, (0, 2.0, -1.35)); P.add(g, S('glass', base=.25, up=0, jit=0), True)
    B(P, (.5, .25, .15), (.65, 3.3, -1.28), 'steel', .03, base=.75)
    P.gadd(at(box((.4, .14, .02), 0), (-.55, 3.3, -1.27)), 'display')
    return P

def dryer_stack(seed=1):
    """stacked dryer pair: two drums with square chrome doors, top control strip, lint panel"""
    P = Prop('DryerStack_s%d' % seed)
    B(P, (2.6, 7.2, 2.6), (0, 3.6, 0), 'cream', .08, base=.78, up=.1, jit=.02)
    for y in (1.9, 5.2):
        P.add(at(box((1.8, 1.9, .14), .1), (0, y, -1.33)), S('steel', base=.8, up=.1, jit=0))
        P.add(at(box((1.4, 1.5, .05), .08), (0, y, -1.4)), S('glass', base=.22, up=0, jit=0))
        P.add(at(box((.12, .7, .12), .03), (.75, y, -1.45)), S('steel', base=.5, up=0, jit=0))
    B(P, (2.6, .5, .3), (0, 6.95, -1.25), 'teal', .04, base=.5)
    for y in (3.4, 6.65): P.gadd(at(box((.5, .14, .02), 0), (-.6, y, -1.42)), 'display')
    return P

def fold_table(L=8.0):
    P = Prop('FoldTable%d' % int(L))
    B(P, (L, .2, 2.6), (0, 3.0, 0), 'laminate', .05, base=.62)
    for x in (-L / 2 + .4, L / 2 - .4):
        for z in (-1.0, 1.0): B(P, (.15, 2.9, .15), (x, 1.45, z), 'steel', .02, base=.55)
    T(P, [V(-L / 2 + .4, .6, -1.0), V(L / 2 - .4, .6, -1.0)], .05, 'steel', 5)
    B(P, (1.4, .8, 1.0), (-1.5, 3.5, .2), 'blue', .2, base=.55)
    B(P, (1.2, .3, .9), (1.2, 3.25, -.2), 'cream', .05, base=.8)
    return P

def laundry_cart():
    P = Prop('LaundryCart')
    for x in (-.9, .9):
        for z in (-.9, .9): CY(P, .15, .3, (x, 0, z), 'rubber', 6); T(P, [V(x, .3, z), V(x, 2.8, z)], .05, 'steel', 5)
    for y in (1.2, 2.8): T(P, [V(-.9, y, -.9), V(.9, y, -.9), V(.9, y, .9), V(-.9, y, .9), V(-.9, y, -.9)], .04, 'steel', 5, cap=False)
    P.add(hull([V(sx * .85, y, sz * .85) for sx in (-1, 1) for sz in (-1, 1) for y in (1.25, 2.6)] + [V(0, 3.1, 0)]), S('blue', base=.5, up=.2, jit=.05))
    T(P, [V(-.9, 2.8, -.9), V(-.9, 5.2, -.9), V(.9, 5.2, -.9), V(.9, 2.8, -.9)], .05, 'steel', 5, cap=False)
    return P

def change_machine():
    P = Prop('ChangeMachine')
    B(P, (2.2, 6.0, 1.6), (0, 3.0, .8 - .8), 'steel', .06, base=.5)
    P.add(quad(1.6, 1.4, 'z', -.81, 0, 4.4), S('cream', base=.75, up=0, jit=0))
    B(P, (.9, .5, .3), (0, 2.6, -.9), 'steel', .04, base=.75)
    P.gadd(at(box((.6, .2, .02), 0), (0, 3.4, -.82)), 'display')
    B(P, (1.2, .6, .5), (0, 1.0, -.95), 'rubber', .05, base=.35)
    return P

def motel_unit(level=0, door_open=False, seed=1):
    """one motel room front (12 wide, back on z = 0): door with frame + blank number plate, picture window with
    frame + curtain, through-wall AC unit under it, porch lamp (amber glow), concrete step. Wall itself is static."""
    rng = random.Random(seed); P = Prop('MotelUnit_%d%s_s%d' % (level, '_open' if door_open else '', seed))
    dx = -3.4
    for sx in (-1, 1): B(P, (.3, 7.3, .3), (dx + sx * 1.7, 3.65, -.15), 'cream', .03, base=.9)   # door frame: jambs + head
    B(P, (3.7, .4, .3), (dx, 7.1, -.15), 'cream', .03, base=.9)
    if door_open:                                                     # dark room beyond + the leaf swung out on its hinge
        P.add(quad(3.1, 6.9, 'z', -.02, dx, 3.45), S('rubber', base=.1, up=0, jit=0))        # dark gap behind the ajar door
        lf = Sub(); lf.add(at(box((3.0, 6.8, .18), .03), (1.5, 3.45, 0)), S('teal', base=.5, up=.05, jit=.03, seed=seed))
        lf.add(at(cyl(.12, .2, 6), (2.6, 3.4, -.15), (90, 0, 0)), S('yellow', base=.7, up=.1, jit=0))
        lf.emit(P, (dx - 1.55, 0, -.32), [(0, 15, 0)])                                # left ajar
    else:
        P.add(at(box((3.1, 6.9, .2), .03), (dx, 3.45, -.35)), S('teal', base=.5, up=.05, jit=.03, seed=seed))
        for y in (1.6, 4.6): P.add(quad(2.4, 2.2, 'z', -.46, dx, y), S('teal', base=.42, up=0, jit=0))
        P.add(at(cyl(.12, .2, 6), (dx + 1.2, 3.4, -.5), (90, 0, 0)), S('yellow', base=.7, up=.1, jit=0))
    P.add(quad(.8, .5, 'z', -.32, dx, 6.0), S('steel', base=.75, up=0, jit=0))         # blank number plate
    wx = 2.4
    B(P, (5.4, 4.2, .3), (wx, 4.6, -.15), 'cream', .03, base=.9)
    P.add(quad(4.8, 3.6, 'z', -.32, wx, 4.6), S('glass', base=.25, up=0, jit=0))
    for k in range(3): P.add(quad(.7, 3.3, 'z', -.33, wx - 1.8 + k * .5 + rng.uniform(-.1, .1), 4.6), S(rng.choice(['cream', 'red', 'yellow']), base=.5, up=0, jit=0))
    P.add(at(box((.12, 3.6, .1), 0), (wx, 4.6, -.35)), S('cream', base=.85, up=0, jit=0))
    B(P, (6.0, .25, .5), (wx, 2.45, -.4), 'concrete', .03, base=.65)
    B(P, (2.4, 1.4, 1.6), (wx + 1.2, 1.5, -.8), 'cream', .06, base=.65, up=.1)           # AC unit
    for k in range(6): P.add(quad(2.0, .06, 'z', -1.61, wx + 1.2, 1.0 + k * .17), S('rubber', base=.3, up=0, jit=0))
    P.add(at(lathe([(.3, 0), (.32, .5), (.18, .7), (0, .72)], 8), (dx + 2.3, 6.2, -.35)), S('rubber', base=.4, up=.2, jit=0), True)
    P.gadd(at(cyl(.22, .4, 8), (dx + 2.3, 6.1, -.35)), 'amber')
    if level == 0: B(P, (4.2, .35, 1.6), (dx, .1, -.8), 'concrete', .04, base=.6)
    return P

def gallery_rail(L=12.0):
    """upper gallery railing: steel posts + top rail + mid rail + balusters + kick plate; on the deck edge (z = 0)"""
    P = Prop('Rail%d' % int(L))
    for k in range(int(L / 6) + 1): B(P, (.25, 3.6, .25), (-L / 2 + k * 6, 1.8, 0), 'steel', .02, base=.45)
    B(P, (L, .2, .35), (0, 3.6, 0), 'teal', .03, base=.5)
    B(P, (L, .1, .1), (0, 1.8, 0), 'steel', .01, base=.45)
    for k in range(int(L / .75)): P.add(at(box((.06, 3.2, .06), 0), (-L / 2 + .375 + k * .75, 1.9, 0)), S('steel', base=.45, up=0, jit=0))   # 0.75 spacing (budget)
    return P

def stair(H=10.0, W=4.5):
    """open steel stair: two stringers, treads with nosing, handrails on posts. Runs up toward -z; origin = foot centre."""
    P = Prop('Stair%d' % int(H)); n = int(H / .65); run = n * .95
    for sx in (-1, 1):
        P.add(at(prism_x([(0, 0), (-run, H), (-run, H - 1.2), (.4, -.6 + .6)], -.15, .15), (sx * (W / 2 + .15), 0, 0)), S('steel', base=.45, up=.1, jit=0)) if False else None
        st = prism_z([(-.15, 0), (.15, 0), (.15, 1.0), (-.15, 1.0)], 0, 1)
        T(P, [V(sx * (W / 2 + .15), .5, .3), V(sx * (W / 2 + .15), H + .5, -run)], .2, 'steel', 4)
        T(P, [V(sx * (W / 2 + .2), 3.6, .3), V(sx * (W / 2 + .2), H + 3.6, -run)], .08, 'teal', 6)
        for k in range(0, n + 1, 3): T(P, [V(sx * (W / 2 + .2), k * .65 + .5, -k * .95), V(sx * (W / 2 + .2), k * .65 + 3.6, -k * .95)], .06, 'steel', 4)
    for sx in (-1, 1):                                                   # closed steel skirts under the stringers: nobody wedges under the flight
        sk = prism_x([(.3, 0), (-run, 0), (-run, H - .5), (.3, .2)], -.05, .05); at(sk, (sx * (W / 2 + .1), 0, 0)); P.add(sk, S('steel', base=.38, up=.05, jit=0))
    B(P, (W + .3, H - .5, .1), (0, (H - .5) / 2, -run + .05), 'steel', .02, base=.38)   # back panel under the top
    for k in range(n):
        B(P, (W, .18, 1.0), (0, (k + 1) * .65, -k * .95 - .45), 'concrete', .03, base=.62)
        P.add(at(box((W, .06, .06), 0), (0, (k + 1) * .65 + .09, -k * .95 - .95)), S('yellow', base=.6, up=.2, jit=0))
    return P

def vacancy_sign():
    """roadside motel sign: twin poles, arrow-shaped cabinet (blank face) with red neon border + chaser bulbs, small
    lower box with a neon bar (the 'vacancy' bar, no letters)."""
    P = Prop('VacancySign')
    for x in (-2.0, 2.0): P.add(at(cyl(.35, 26, 8), (x, 0, 0)), S('steel', base=.45, up=.1, jit=0), True)
    prof = [(-5, 0), (4, 0), (6.5, 3), (4, 6), (-5, 6)]
    cab = prism_z(prof, -.7, .7); at(cab, (0, 17, 0)); P.add(cab, S('teal', base=.45, up=.1, jit=0))
    for sd in (-1, 1): P.add(at(quad(8.4, 5.0, 'z', sd * .72, -.4, 3.0, flip=sd > 0), (0, 17, 0)), S('cream', base=.7, up=0, jit=0))
    for a, b in zip(prof, prof[1:] + prof[:1]):
        d = V(b[0] - a[0], b[1] - a[1], 0); L = d.length
        bm = box((L, .25, .25), 0); at(bm, (0, 0, 0), (0, 0, math.degrees(math.atan2(d.y, d.x)))); at(bm, ((a[0] + b[0]) / 2, 17 + (a[1] + b[1]) / 2, -.85)); P.gadd(bm, 'vacancy')
    B(P, (6.0, 2.0, 1.0), (0, 13.5, 0), 'rubber', .05, base=.35)
    P.gadd(at(box((4.6, .5, .1), 0), (0, 13.5, -.55)), 'vacancy')
    return P

def ice_vend_alcove():
    """vending + ice machine pair: tall glass-front snack machine (spiral rows), soda machine with blank lit panel."""
    P = Prop('VendPair'); rng = random.Random(4)
    B(P, (3.2, 6.4, 2.8), (-1.8, 3.2, 0), 'rubber', .06, base=.35)
    P.add(quad(2.2, 4.6, 'z', -1.41, -2.1, 3.6), S('glass', base=.3, up=0, jit=0))
    for r in range(5):
        for c in range(4): P.add(quad(.4, .5, 'z', -1.42, -2.9 + c * .55, 1.8 + r * .9), S(rng.choice(PROD_COLS), base=.6, up=0, jit=0))
    B(P, (3.2, 6.4, 2.8), (1.8, 3.2, 0), 'red', .06, base=.5)
    P.gadd(at(box((2.2, 3.6, .04), 0), (1.6, 3.9, -1.42)), 'tube')
    for k in range(6): B(P, (.5, .3, .15), (2.9, 4.8 - k * .45, -1.45), 'steel', .02, base=.8)
    return P

def pool_ladder():
    P = Prop('PoolLadder')
    for x in (-.9, .9): T(P, [V(x, -6, .6), V(x, .2, .4), V(x, 1.6, 0), V(x, 2.6, -.6), V(x, 1.2, -1.4), V(x, 0, -1.4)], .1, 'steel', 6, cap=False)
    for k in range(4): B(P, (1.8, .12, .5), (0, -1.0 - k * 1.2, .65), 'steel', .02, base=.75)
    return P

def diving_board():
    P = Prop('DivingBoard')
    B(P, (2.4, 1.6, 2.4), (0, .8, 3.0), 'concrete', .06, base=.6)
    P.add(at(box((2.0, .3, 12.0), .12), (0, 1.75, -2.0), (-2, 0, 0)), S('cream', base=.75, up=.2, jit=.03))
    B(P, (1.2, .9, .9), (0, 1.1, -.5), 'blue', .04, base=.5)
    return P

def lounger(seed=1):
    rng = random.Random(seed); P = Prop('Lounger_s%d' % seed)
    for x in (-1.0, 1.0): T(P, [V(x, .1, 3.0), V(x, 1.2, 2.6), V(x, 1.2, -1.0), V(x, 3.0, -2.8), V(x, .1, -2.6)], .07, 'steel', 5, cap=False)
    for k in range(10): B(P, (1.9, .1, .45), (0, 1.25, 2.6 - k * .45), 'teal' if k % 2 else 'cream', .02, base=.55)
    P.add(at(box((1.9, .1, 2.2), .02), (0, 2.1, -1.9), (-40, 0, 0)), S('teal', base=.5, up=.1, jit=0))
    return P

# ================================================================== drive-in
def screen_tower(W=64.0, H=30.0):
    """drive-in screen: panelled screen face (glow 'screen' area set as a key so power can light it), braced steel
    lattice behind, concrete footings, catwalk with a rail along the bottom edge. Face toward -z."""
    P = Prop('ScreenTower')
    y0 = 8.0
    face = box((W, H, .5), 0); at(face, (0, y0 + H / 2, 0)); P.add(face, SF(lambda c, n: ('cream', .58) if n.z < -.5 else ('steel', .4), up=0))
    for k in range(1, 8): P.add(quad(.12, H - .4, 'z', -.27, -W / 2 + k * W / 8, y0 + H / 2), S('cream', base=.45, up=0, jit=0))
    for k in range(1, 4): P.add(quad(W - .4, .12, 'z', -.27, 0, y0 + k * H / 4), S('cream', base=.45, up=0, jit=0))
    sc = box((W - 2, H - 2, .1), 0); at(sc, (0, y0 + H / 2, -.31)); P.gadd(sc, 'screen')
    for k in range(9):
        x = -W / 2 + k * W / 8
        B(P, (2.4, 1.2, 2.4), (x, .6, 4.0), 'concrete', .06, base=.55)
        P.add(at(ibeam(y0 + H - 1, .9, .7, .12, .12, 'y'), (x, 1.2, 4.0)), S('steel', base=.4, up=.05, jit=0))
        T(P, [V(x, 1.2, 4.0), V(x, y0 + H * .6, .6)], .16, 'steel', 4)
        if k < 8:
            for y in (y0 * .5, y0 + H * .35, y0 + H * .75):
                T(P, [V(x, y, 3.8), V(x + W / 8, y + 6, 3.8)], .12, 'steel', 4)
                T(P, [V(x, y, 3.8), V(x + W / 8, y, 3.8)], .12, 'steel', 4)
    B(P, (W, .3, 3.0), (0, y0 - .6, 1.3), 'steel', .03, base=.45)
    for k in range(int(W / 4) + 1): T(P, [V(-W / 2 + k * 4, y0 - .45, 2.7), V(-W / 2 + k * 4, y0 + 3, 2.7)], .05, 'steel', 4)
    T(P, [V(-W / 2, y0 + 3, 2.7), V(W / 2, y0 + 3, 2.7)], .06, 'steel', 4)
    B(P, (W + 1, 1.2, 1.2), (0, y0 + H + .4, 0), 'red', .06, base=.45)
    return P

def speaker_post():
    """drive-in speaker post: concrete foot, steel pole, junction box with two hanging speakers + coiled cords"""
    P = Prop('SpeakerPost')
    P.add(lathe([(.6, -.3), (.6, .4), (.35, .7), (0, .72)], 6), S('concrete', base=.6, up=.2, jit=0), True)
    P.add(at(cyl(.12, 3.6, 6), (0, .7, 0)), S('steel', base=.55, up=.1, jit=0), True)
    B(P, (.9, .7, .6), (0, 4.5, 0), 'steel', .05, base=.5)
    for sx in (-1, 1):
        sp = box((.9, .9, .4), .12); at(sp, (sx * .75, 4.0, 0)); P.add(sp, S('teal', base=.45, up=.15, jit=0))
        P.add(quad(.6, .6, 'z', -.21, sx * .75, 4.0), S('rubber', base=.25, up=0, jit=0))

    return P

def concession_hut(seed=1):
    """drive-in snack bar + projection booth: block walls, serving hatch with a propped shutter + counter, projector port
    with a lens (screen glow side), roof with overhang + vent stack, menu panel (blank), litter bin."""
    P = Prop('Concession_s%d' % seed)
    W, D, H = 18.0, 12.0, 10.0
    shell = box((W, H, D), .1); at(shell, (0, H / 2, 0)); P.add(shell, S('cream', base=.62, up=.05, jit=.03))
    for k in range(int(H / .7)): P.add(quad(W + .02, .04, 'z', -D / 2 - .01, 0, .5 + k * .7), S('cream', base=.45, up=0, jit=0))
    P.add(quad(8.0, 3.6, 'z', -D / 2 - .02, -3.0, 5.0), S('rubber', base=.12, up=0, jit=0))                   # hatch
    P.add(at(box((8.4, .2, 3.8), .04), (-3.0, 7.3, -D / 2 - 1.6), (-40, 0, 0)), S('red', base=.5, up=.1, jit=0))
    B(P, (8.6, .3, 1.4), (-3.0, 3.3, -D / 2 - .5), 'laminate', .04, base=.6)
    P.add(quad(4.0, 3.0, 'z', -D / 2 - .02, 5.5, 5.0), S('cream', base=.8, up=0, jit=0))
    B(P, (W + 2.4, .6, D + 2.4), (0, H + .3, 0), 'teal', .1, base=.4)
    B(P, (6, 4, 6), (0, H + .6 + 2, 1.5), 'cream', .08, base=.55)                                          # projection booth
    for x in (-1.2, 1.2):
        P.add(at(cyl(.5, .4, 10), (x, 0, 0), (90, 0, 0)) if False else at(cyl(.5, .4, 10), (0, -.2, 0), (90, 0, 0)), S('rubber', base=.35, up=0, jit=0)) if False else None
    port = cyl(.6, .5, 10); at(port, (0, -.25, 0), (-90, 0, 0)); at(port, (0, H + 2.8, 4.6)); P.add(port, S('rubber', base=.3, up=0, jit=0))
    P.gadd(at(cyl(.35, .1, 10), (0, 0, 0), (-90, 0, 0)) if False else at(at(cyl(.35, .1, 10), (0, -.05, 0), (-90, 0, 0)), (0, H + 2.8, 4.9)), 'screen')
    P.add(at(cyl(.4, 3.0, 8), (-6.0, H + .6, 3.0)), S('steel', base=.5, up=.1, jit=0), True)
    return P

# ================================================================== street + edges
def dumpster(col='teal'):
    P = Prop('Dumpster_%s' % col)
    prof = [(-3.2, .5), (3.2, .5), (3.6, 4.6), (-3.6, 4.6)]
    P.add(prism_z(prof, -3.0, 3.0), S(col, base=.42, up=.15, jit=.04))
    for x in (-2.0, 0, 2.0): B(P, (.3, 3.4, .25), (x, 2.6, -3.1), col, .02, base=.35)
    P.add(at(box((7.4, .2, 3.2), .05), (0, 4.75, -1.5), (6, 0, 0)), S('rubber', base=.3, up=.1, jit=0))
    P.add(at(box((7.4, .2, 3.2), .05), (0, 5.6, 2.2), (-40, 0, 0)), S('rubber', base=.3, up=.1, jit=0))
    for x in (-2.6, 2.6):
        for z in (-2.4, 2.4): CY(P, .25, .5, (x, 0, z), 'rubber', 6)
    return P

def trash_bags(seed=1, n=4):
    rng = random.Random(seed); P = Prop('Bags_s%d' % seed)
    for k in range(n):
        r = rng.uniform(.9, 1.3); c = V(rng.uniform(-1.6, 1.6), r * .7, rng.uniform(-1.2, 1.2))
        P.add(at(G.blob(r, rng.randint(0, 99)), c), S('teal', base=.24, up=.3, jit=.05))       # dark green bags, not black lumps
        P.add(at(spike(.25, .5, 5), c + V(0, r * .7, 0)), S('rubber', base=.35, up=.2, jit=0))
    return P

def jersey_barrier(L=10.0):
    P = Prop('Jersey%d' % int(L))
    prof = [(-1.0, 0), (1.0, 0), (1.0, .3), (.45, 1.0), (.3, 2.7), (-.3, 2.7), (-.45, 1.0), (-1.0, .3)]
    b = prism_x([(z, y) for z, y in prof], -L / 2, L / 2); P.add(b, S('concrete', base=.65, up=.15, jit=.04))
    for x in (-L / 4, L / 4): P.add(quad(1.2, .4, 'z', -1.01, x, .2), S('rubber', base=.2, up=0, jit=0))
    return P

def chainlink(L=10.0, H=7.0):
    """chain-link fence panel: posts with caps, top rail, mesh (2 crossed diagonal line sets as thin quads), barbed top"""
    P = Prop('Chainlink%d' % int(L))
    for x in (-L / 2, L / 2):
        P.add(at(cyl(.15, H + .5, 6), (x, -.5, 0)), S('steel', base=.6, up=.1, jit=0), True)
        P.add(at(cyl(.2, .2, 6), (x, H, 0)), S('steel', base=.55, up=.1, jit=0))
    T(P, [V(-L / 2, H - .2, 0), V(L / 2, H - .2, 0)], .08, 'steel', 5)
    T(P, [V(-L / 2, .3, 0), V(L / 2, .3, 0)], .05, 'steel', 4)
    # diamond mesh: +-45 deg wires clipped to the panel (x in +-L/2, y in .3..H-.2)
    y0, y1 = .3, H - .2
    for k in range(-int((y1 - y0) / .9) - 1, int(L / .9) + 2):
        for d in (-1, 1):
            x0 = -L / 2 + k * .9
            # line: x = x0 + d * (y - y0); clip
            ya, yb = y0, y1
            if d > 0: ya = max(ya, y0 + (-L / 2 - x0)); yb = min(yb, y0 + (L / 2 - x0))
            else: ya = max(ya, y0 + (x0 - L / 2)); yb = min(yb, y0 + (x0 + L / 2))
            if yb - ya < .2: continue
            a_ = V(x0 + d * (ya - y0), ya, 0); b_ = V(x0 + d * (yb - y0), yb, 0)
            seg = box(((b_ - a_).length, .05, .02), 0); at(seg, (0, 0, 0), (0, 0, math.degrees(math.atan2(b_.y - a_.y, b_.x - a_.x)))); at(seg, (a_ + b_) / 2)
            P.add(seg, S('steel', base=.55, up=0, jit=0))
    return P

def pine(seed=1, h=26.0):
    """low-poly roadside pine silhouette: trunk + 5 star-section cone tiers, dark (reads against the fog)"""
    rng = random.Random(seed); P = Prop('Pine_s%d' % seed)
    P.add(at(cyl(.6, h * .3, 6, 0, .4), (0, -.5, 0)), S('wood', base=.3, up=0, jit=0))
    for k in range(5):
        t = k / 5; r = (1 - t) * h * .2 + 1.2; y = h * (.18 + t * .7)
        cone = spike(r, h * .26, 7, 0, 0, rng.uniform(0, 1)); at(cone, (0, y, 0)); P.add(cone, S('dirt', base=.22 + t * .08, up=.12, jit=.05, seed=k))
    return P

def power_pole(seed=1):
    P = Prop('PowerPole_s%d' % seed)
    P.add(at(cyl(.5, 30, 7, 0, .35), (0, -1, 0)), S('wood', base=.35, up=.05, jit=.03), True)
    for y in (26.5, 24.0):
        B(P, (8.0 if y > 25 else 5.0, .4, .45), (0, y, 0), 'wood', .03, base=.4)
        for x in ((-3.5, -1.2, 1.2, 3.5) if y > 25 else (-2.2, 2.2)): P.add(at(cyl(.15, .5, 6), (x, y + .2, 0)), S('cream', base=.7, up=.1, jit=0))
    P.add(at(cyl(.8, 2.2, 8), (.9, 20.0, 0)), S('steel', base=.45, up=.1, jit=0), True)
    return P

def power_box():
    """POWER switch: grey electrical panel with conduit to the ceiling, big red throw lever on the side, warning stripe."""
    P = Prop('PowerBox')
    B(P, (2.4, 3.2, .7), (0, 4.4, -.35), 'steel', .05, base=.5)
    P.add(quad(2.0, 2.8, 'z', -.71, 0, 4.4), S('steel', base=.42, up=0, jit=0))
    B(P, (.25, .25, .25), (.85, 4.4, -.8), 'steel', .03, base=.7)
    T(P, [V(-.6, 6.0, -.3), V(-.6, 12, -.3)], .15, 'steel', 6); T(P, [V(.6, 6.0, -.3), V(.6, 12, -.3)], .15, 'steel', 6)
    B(P, (.5, 1.2, .5), (1.45, 4.4, -.4), 'steel', .04, base=.45)
    lv = Sub(); lv.add(at(box((.18, 1.8, .18), .04), (0, .9, 0)), S('red', base=.55, up=.2, jit=0))
    lv.add(at(box((.5, .35, .35), .08), (0, 1.8, 0)), S('rubber', base=.35, up=.1, jit=0))
    lv.emit(P, (1.75, 4.4, -.4), [(0, 0, -30)])
    P.add(quad(2.4, .3, 'z', -.72, 0, 2.6), S('yellow', base=.7, up=0, jit=0))
    return P

def window_frame(W=6.0, Hh=6.0, kind='shop'):
    """frame for a plank window socket (opening sill 3, head 9): head + jambs + sill (proud both sides), broken glass
    shards left in the corners. Origin at the opening's bottom centre, wall plane z = 0, thickness 1."""
    P = Prop('WinFrame_%s' % kind); T_ = 1.2
    col = {'shop': 'steel', 'diner': 'steel', 'motel': 'cream', 'garage': 'steel'}.get(kind, 'steel')
    B(P, (W + .6, .3, T_ + .5), (0, -.15, 0), 'concrete', .04, base=.6)
    B(P, (W + .6, .3, T_), (0, Hh + .15, 0), col, .03, base=.6)
    for sx in (-1, 1): B(P, (.3, Hh, T_), (sx * (W / 2 + .15), Hh / 2, 0), col, .03, base=.6)
    for sx, sy in ((-1, 1), (1, -1), (1, 1)):
        sh = ngon_prism([(0, 0), (sx * -1.2, 0), (0, sy * 1.6)], -.03, .03); at(sh, (0, 0, 0), (90, 0, 0))
        at(sh, (sx * (W / 2), Hh / 2 + sy * Hh / 2, 0)); P.add(sh, S('glass', base=.6, up=0, jit=0))
    return P

def door_slab(W=6.0, H=9.0, kind='metal'):
    """buyable door (sinks into the floor when bought): steel door leaf pair with push bars + kick plates + a red
    stripe (buyable accent). Origin bottom centre in the wall plane."""
    P = Prop('DoorSlab_%s' % kind)
    for sx in (-1, 1):
        x = sx * W / 4
        B(P, (W / 2 - .05, H, .35), (x, H / 2, 0), 'steel' if kind == 'metal' else 'teal', .04, base=.45, up=.05)
        P.add(quad(W / 2 - .5, 1.0, 'z', -.18, x, .7), S('steel', base=.72, up=0, jit=0))
        B(P, (W / 2 - .7, .25, .3), (x, 3.6, -.3), 'steel', .05, base=.75)
        P.add(quad(W / 2 - .6, 1.8, 'z', -.18, x, 6.4), S('glass', base=.25, up=0, jit=0))
    for sd in (-1, 1): P.add(quad(W - .2, .5, 'z', sd * .18, 0, 4.6, flip=sd > 0), S('red', base=.6, up=0, jit=0))
    return P

def debris_pile(seed=1, W=8.0):
    """buyable debris: overturned shelf, pallets, tyres, crates, a mattress and planks jammed in a gap; red tape."""
    rng = random.Random(seed); P = Prop('Debris_s%d' % seed)
    P.add(at(box((W, .4, 3.0), .04), (0, .2, 0)), S('wood', base=.45, up=.2, jit=.05))
    for k in range(3): P.add(at(box((W * .9, .25, .5), .03), (0, .6, -1.0 + k * 1.0)), S('wood', base=.55, up=.2, jit=.05, seed=k))
    P.add(at(box((W * .8, 5.0, .5), .05), (0, 2.8, .4), (12, 0, 4)), S('steel', base=.45, up=.1, jit=.03))
    for k in range(4):
        x = rng.uniform(-W / 2 + 1, W / 2 - 1)
        P.add(at(box((1.8, 1.6, 1.6), .06), (x, 1.6 + rng.uniform(0, 2.5), rng.uniform(-1, 0)), (rng.uniform(-15, 15), rng.uniform(0, 60), rng.uniform(-15, 15))), S('wood', base=.5, up=.2, jit=.06, seed=k))
    P.add(at(box((W * .7, 4.5, .9), .3), (0, 3.6, -.6), (-14, 0, 6)), S('cream', base=.6, up=.15, jit=.06))
    for k in range(2):
        tr = lathe([(1.0, 0), (1.25, .1), (1.3, .4), (1.25, .7), (1.0, .8)], 12, closed=True); at(tr, (0, -.4, 0), (80, 0, 0)); at(tr, (W / 2 - 1.4 - k * 2.0, 1.4, -1.6)); P.add(tr, S('rubber', base=.35, up=.25, jit=0), True)
    for k, y in enumerate((5.6, 6.6, 7.6)): P.add(at(box((W + 1.0, .5, .25), .04), (0, y, -1.3), (0, 0, rng.uniform(-10, 10))), S('wood', base=.5, up=.2, jit=.05, seed=k))
    P.add(at(box((W + .6, .3, .06), 0), (0, 4.5, -1.6), (0, 0, 6)), S('red', base=.65, up=0, jit=0))
    P.add(at(box((W + .6, .3, .06), 0), (0, 3.7, -1.6), (0, 0, -5)), S('yellow', base=.7, up=0, jit=0))
    return P

# ================================================================== shop detail pass
def boarded_glass(W=5.0, H=6.5, seed=1):
    """fixed storefront pane, cracked, with plywood sheets + 2x4 battens screwed over most of it. Origin = opening bottom
    centre (sill at y 0 of the opening), wall plane z = 0."""
    rng = random.Random(seed); P = Prop('BoardedGlass_s%d' % seed)
    B(P, (W + .5, .3, 1.4), (0, -.15, 0), 'steel', .03, base=.6)
    B(P, (W + .5, .3, 1.2), (0, H + .15, 0), 'steel', .03, base=.6)
    for sx in (-1, 1): B(P, (.25, H, 1.2), (sx * (W / 2 + .12), H / 2, 0), 'steel', .03, base=.6)
    P.add(at(box((W, H, .06), 0), (0, H / 2, .1)), S('glass', base=.4, up=0, jit=0))
    for k in range(2):     # plywood sheets (outside face, -z)
        w = W * rng.uniform(.45, .6); x = (-1 if k == 0 else 1) * (W / 2 - w / 2) * rng.uniform(.6, 1)
        P.add(at(box((w, H * rng.uniform(.7, .95), .1), .02), (x, H * .5, -.4), (0, 0, rng.uniform(-3, 3))), S('wood', base=.62 + .05 * k, up=0, jit=.04, seed=k))
    for y in (H * .25, H * .7): P.add(at(box((W + .6, .35, .2), .03), (0, y, -.55), (0, 0, rng.uniform(-6, 6))), S('wood', base=.45, up=0, jit=.04))
    return P

def case_stack(seed=1):
    """floor display: drink 12-pack cases stacked on a low pallet with a blank price card on a stand"""
    rng = random.Random(seed); P = Prop('CaseStack_s%d' % seed)
    B(P, (3.6, .4, 3.0), (0, .2, 0), 'wood', .03, base=.5)
    for L in range(3):
        for i in range(3):
            for j in range(2):
                if L == 2 and rng.random() < .3: continue
                col = ['red', 'blue', 'yellow'][(i + L) % 3]
                P.add(drop_bottom(at(box((1.1, .7, 1.4), .02), (-1.2 + i * 1.2, .4 + .35 + L * .72, -.72 + j * 1.44))), S(col, base=.5, up=.25, jit=.05, seed=i + j))
                if j == 0: P.add(quad(.8, .3, 'z', -.72 - .71, -1.2 + i * 1.2, .4 + .4 + L * .72), S('cream', base=.85, up=0, jit=0))
    T(P, [V(1.9, 0, -1.6), V(1.9, 3.2, -1.6)], .04, 'steel', 4)
    P.add(at(box((1.2, .9, .05), .02), (1.9, 3.5, -1.6)), S('yellow', base=.75, up=0, jit=0))
    return P

def aisle_sign():
    """hanging double-sided aisle marker (blank faces) on two wires; origin = ceiling point"""
    P = Prop('AisleSign')
    for x in (-1.2, 1.2): T(P, [V(x, 0, 0), V(x, -2.0, 0)], .02, 'steel', 4)
    P.add(at(box((3.2, 1.0, .12), .03), (0, -2.5, 0)), S('red', base=.5, up=0, jit=0))
    for sd in (-1, 1): P.add(quad(2.8, .7, 'z', sd * .065, 0, -2.5, flip=sd > 0), S('cream', base=.8, up=0, jit=0))
    return P

def convex_mirror():
    P = Prop('ConvexMirror')
    # origin = the room corner; front -z points diagonally into the room, the two walls run off at local +-45 deg
    for sx in (-1, 1): P.add(at(at(box((.9, .5, .05), .01), (0, 0, 0), (0, -sx * 45, 0)), (sx * .33, 0, -.33)), S('steel', base=.55, up=.1, jit=0))   # corner plates flush on both walls
    T(P, [V(0, 0, -.3), V(0, -.2, -1.45)], .05, 'steel', 4)
    d = lathe([(1.0, 0), (.9, .25), (.5, .42), (0, .46)], 12); at(d, (0, 0, 0), (-90, 0, 0)); at(d, (0, -.7, -1.55)); P.add(d, S('steel', base=.85, up=.15, jit=0), True)   # chrome dome, not a black disc
    r = cyl(1.05, .1, 12); at(r, (0, 0, 0), (-90, 0, 0)); at(r, (0, -.7, -1.5)); P.add(r, S('rubber', base=.3, up=0, jit=0), True)
    return P

def poster(W=3.0, H=4.0, seed=1):
    """wall promo poster / notice: blank colour blocks (no text), curled corner, tape. Back on z = 0."""
    rng = random.Random(seed); P = Prop('Poster_s%d' % seed)
    base = rng.choice(['red', 'blue', 'yellow', 'teal'])
    P.add(at(box((W, H, .03), 0), (0, H / 2, -.02)), S('cream', base=.82, up=0, jit=0))
    P.add(quad(W * .85, H * .45, 'z', -.04, 0, H * .65), S(base, base=.55, up=0, jit=0))
    for k in range(3): P.add(quad(W * rng.uniform(.4, .8), .18, 'z', -.04, 0, H * (.3 - k * .08)), S('rubber', base=.35, up=0, jit=0))
    P.add(at(ngon_prism([(0, 0), (-.6, 0), (0, .6)], -.01, .01), (0, 0, 0), (90, 0, 0)) if False else at(box((.5, .5, .02), 0), (W / 2 - .2, .2, -.1), (0, 25, 45)), S('cream', base=.7, up=0, jit=0))
    return P
