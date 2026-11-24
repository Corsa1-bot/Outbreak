# Last Stop v2 prop kit, part 3: review fixes (2026-11-22). Real silhouettes for cars, tyres, pines, wash brushes;
# the drive-in screen is dull until power (separate glow prop); hanging shop lights. Overrides part 2 by name.
from ls_props2 import *
import ls_props2 as _P2
import bmesh
from mathutils import Matrix

def wheel_sub(r=1.25, w=.8, tread=True, rim_col='steel', flat=0.0, n=10):
    """tyre + rim on the X axis, centred at the origin: bulged sidewall, tread blocks round the crown, dished rim with
    lug nuts. flat squashes the bottom (a flat tyre)."""
    s = Sub(); hw = w / 2
    prof = [(r * .62, -hw), (r * .9, -hw - .02), (r * .98, -hw * .7), (r, -hw * .3), (r, hw * .3), (r * .98, hw * .7), (r * .9, hw + .02), (r * .62, hw)]
    s.add(lathe(prof, n, closed=True), S('rubber', base=.32, up=.15, jit=0), True)
    if tread:
        for k in range(n):
            a = k * 360 / n + 6
            b = box((.2, .1, w * .82), 0); at(b, (r + .03, 0, 0)); at(b, (0, 0, 0), (0, a, 0))   # crown is the XZ ring of a Y-axis lathe
            s.add(b, S('rubber', base=.2, up=0, jit=0))
    s.add(lathe([(r * .35, hw * .5), (r * .6, hw * .2), (r * .62, hw * .6), (r * .5, hw * .7), (r * .18, hw * .75), (0, hw * .8)], 8),
          S(rim_col, base=.72, up=.2, jit=0), True)
    out = Sub()
    for bm, sh, sm in s.items:
        at(bm, (0, 0, 0), (0, 0, -90))                       # lathe axis Y -> wheel axis X (outer face +X)
        if flat:
            for v in bm.verts:
                if v.co.y < -(r - flat): v.co.y = -(r - flat)
            bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=list(bm.edges))
        out.add(bm, sh, sm)
    return out

def car(kind='sedan', col='blue', seed=1, wreck=0, lod=0):
    """late-70s/80s car: side profile with cut wheel arches + dark wells, raked glasshouse with A/B/C pillars, wrap
    chrome bumpers with over-riders, grille with bars, recessed head/tail lights, door seams + handles, beltline chrome,
    mirrors, real tyres. wreck 1 = flats + grime; 2 = burnt shell."""
    rng = random.Random(seed); P = Prop('Car_%s_%s_%d_w%d%s' % (kind, col, seed, wreck, ('_lod%d' % lod if lod > 1 else '_lod') if lod else ''))
    L = {'sedan': 16.0, 'wagon': 16.2, 'pickup': 17.5}[kind]; Wd = 6.2
    body = col if wreck < 2 else 'dirt'                                   # charred rust, not a black slab
    sink = .3 if wreck == 1 else (.5 if wreck == 2 else 0)
    zf, zr = -L / 2 + 3.0, L / 2 - 3.3; ar, ay = 1.5, 1.15
    def arch(zc): return [(zc + math.cos(a) * ar, ay + math.sin(a) * ar) for a in [math.pi - k * math.pi / 8 for k in range(9)]]
    hood = 2.85 if kind != 'pickup' else 3.0
    lo = [(-L / 2, 1.0), (-L / 2 + .25, .7), (zf - ar, .7)] + arch(zf) + [(zf + ar, .7), (zr - ar, .7)] + arch(zr) + \
         [(zr + ar, .7), (L / 2 - .25, .7), (L / 2, 1.05), (L / 2, 2.55), (L / 2 - .3, 2.75 if kind != 'pickup' else 3.1),
          (-L / 2 + 4.0, hood), (-L / 2 + .2, 2.6), (-L / 2, 2.4)]
    lo = [(z, y - sink) for z, y in lo]
    bodybm = prism_x(lo, -Wd / 2, Wd / 2)
    side = [e for e in bodybm.edges if all(abs(abs(v.co.x) - Wd / 2) < 1e-3 for v in e.verts) and abs(e.verts[0].co.x - e.verts[1].co.x) < 1e-3
            and not any(abs(v.co.y - (.7 - sink)) < 1e-3 and abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-3 for v in e.verts)]
    if not lod:
        try: bmesh.ops.bevel(bodybm, geom=side, offset=.22, offset_type='OFFSET', segments=2, profile=.5, affect='EDGES', clamp_overlap=True)
        except Exception: pass
    P.add(bodybm, S(body, base=.5, up=.2, jit=.03, seed=seed), True)
    for sx in ((-1, 1) if not lod else ()):                        # wheel-arch lips
        for zc in (zf, zr):
            T(P, [V(sx * (Wd / 2 + .02), ay + math.sin(a) * (ar + .05) - sink, zc + math.cos(a) * (ar + .05)) for a in [k * math.pi / 8 for k in range(9)]], .09, body, 5, cap=False)
    for zc in (zf, zr):
        P.add(at(box((Wd - .4, .1, ar * 2 - .2), 0), (0, ay + ar - .15 - sink, zc)), S('rubber', base=.12, up=0, jit=0))
    if kind == 'pickup': cab = [(-L / 2 + 4.6, hood), (-L / 2 + 6.2, 5.0), (-L / 2 + 8.5, 5.0), (-L / 2 + 8.7, hood)]
    elif kind == 'wagon': cab = [(-L / 2 + 4.2, hood), (-L / 2 + 6.6, 4.75), (L / 2 - .7, 4.75), (L / 2 - .35, 2.75)]
    else: cab = [(-L / 2 + 4.2, hood), (-L / 2 + 6.6, 4.6), (L / 2 - 5.2, 4.6), (L / 2 - 3.4, 2.75)]
    cab = [(z, y - sink) for z, y in cab]
    glass = 'glass' if wreck == 0 else 'rubber'
    cabbm = prism_x(cab, -Wd / 2 + .4, Wd / 2 - .4)
    if not lod:
        try: bmesh.ops.bevel(cabbm, geom=[e for e in cabbm.edges if abs(e.verts[0].co.x - e.verts[1].co.x) < 1e-3], offset=.12, offset_type='OFFSET', segments=1, profile=.5, affect='EDGES', clamp_overlap=True)
        except Exception: pass
    P.add(cabbm, SF(lambda c, n: (glass, .38) if abs(n.y) < .9 else (body, .6), up=.15))
    for sx in ((-1, 1) if not lod else ()):                        # window rubber round the side glass
        T(P, [V(sx * (Wd / 2 - .37), y, z) for z, y in cab], .06, 'rubber', 4, cap=False)
    P.add(at(box((Wd - .7, .14, cab[2][0] - cab[1][0] + .3), .05), (0, cab[1][1] + .07, (cab[1][0] + cab[2][0]) / 2)), S(body, base=.62, up=.2, jit=0))
    tops = [cab[1][0], (cab[1][0] + cab[2][0]) / 2, cab[2][0]] if kind != 'pickup' else [cab[1][0], cab[2][0]]
    feet = [cab[0][0], (cab[1][0] + cab[2][0]) / 2, cab[3][0]] if kind != 'pickup' else [cab[0][0], cab[3][0]]
    for sx in (-1, 1):
        for zt, zb in zip(tops, feet):
            T(P, [V(sx * (Wd / 2 - .38), hood - sink, zb), V(sx * (Wd / 2 - .38), cab[1][1] - .05, zt)], .13, body, 4)
    if kind == 'pickup':
        for s_ in (-1, 1): B(P, (.25, 1.3, L / 2 - .2), (s_ * (Wd / 2 - .15), 3.35 - sink, L / 4 + .3), body, .04, base=.5)
        B(P, (Wd, 1.3, .25), (0, 3.35 - sink, L / 2 - .15), body, .04, base=.5)
        P.add(quad(Wd - .6, L / 2 - .6, 'y', 2.66 - sink, 0, L / 4 + .3), S('rubber', base=.35, up=0, jit=0))
    for zs in (-1, 1):
        bb = prism_x([(-.35, 0), (.35, 0), (.42, .5), (-.28, .56)], -Wd / 2 - .15, Wd / 2 + .15)
        if not lod:
            try: bmesh.ops.bevel(bb, geom=list(bb.edges), offset=.06, offset_type='OFFSET', segments=1, profile=.5, affect='EDGES', clamp_overlap=True)
            except Exception: pass
        P.add(at(bb, (0, .8 - sink, zs * (L / 2 + .18))), S('steel', base=.78, up=.25, jit=0), True)
        P.add(quad(Wd + .2, .12, 'z', zs * (L / 2 + .6), 0, 1.07 - sink, flip=zs > 0), S('rubber', base=.25, up=0, jit=0))
        for sx in ((-1, 1) if lod < 2 else ()): P.add(at(box((.5, .5, 1.2), .08), (sx * (Wd / 2 - .05), 1.1 - sink, zs * (L / 2 - .3))), S('steel', base=.72, up=.2, jit=0))
        P.add(quad(1.4, .55, 'z', zs * (L / 2 + .42), 0, 1.15 - sink, flip=zs > 0), S('cream', base=.75, up=0, jit=0))
    P.add(quad(3.0, .7, 'z', -L / 2 - .01, 0, 1.95 - sink), S('rubber', base=.18, up=0, jit=0))
    for k in range(4 if lod < 2 else 0): P.add(quad(2.9, .06, 'z', -L / 2 - .02, 0, 1.68 - sink + k * .18), S('steel', base=.65, up=0, jit=0))
    for sx in (-1, 1):
        P.add(at(box((.9, .6, .1), .03), (sx * 2.35, 1.95 - sink, -L / 2 + .02)), S('steel', base=.7, up=0, jit=0))
        P.add(quad(.7, .42, 'z', -L / 2 - .04, sx * 2.35, 1.95 - sink), S('cream' if wreck == 0 else 'rubber', base=.85, up=0, jit=0))
        P.add(quad(1.1, .45, 'z', L / 2 + .02, sx * 2.3, 2.0 - sink, flip=True), S('red', base=.45, up=0, jit=0))
        for z in (((-L / 2 + 6.4, -L / 2 + 10.4) if kind != 'pickup' else (-L / 2 + 6.0, -L / 2 + 8.9)) if lod < 2 else ()):
            P.add(quad(.05, 1.6, 'x', sx * (Wd / 2 + .01), z, 1.95 - sink, flip=sx < 0), S('rubber', base=.25, up=0, jit=0))
        P.add(quad(.45, .08, 'x', sx * (Wd / 2 + .012), -L / 2 + 7.0, 2.4 - sink, flip=sx < 0), S('steel', base=.85, up=0, jit=0))
        P.add(quad(L - 1.2, .09, 'x', sx * (Wd / 2 + .012), 0, 2.62 - sink, flip=sx < 0), S('steel', base=.78, up=0, jit=0))
        if lod < 2: P.add(at(box((.45, .32, .3), .05), (sx * (Wd / 2 + .22), hood + .3 - sink, -L / 2 + 4.6)), S(body, base=.45, up=.2, jit=0))
        for zc in (zf, zr):
            fl = .35 if wreck == 1 and rng.random() < .7 else 0
            wheel_sub(1.25, .85, not lod, 'steel' if wreck < 2 else 'rubber', fl, 5 if lod >= 2 else (6 if lod else 10)).emit(P, (sx * (Wd / 2 - .45), 1.25 - fl, zc), [(0, 0 if sx > 0 else 180, 0)])
    if wreck == 1 and seed % 2 == 0:                                # driver's door flung open
        door = Sub(); door.add(at(box((.16, 1.9, 3.4), .03), (0, 1.95 - sink, -1.7)), S(body, base=.45, up=.1, jit=0))
        door.add(quad(1.5, 1.0, 'x', -.09, -1.7, 2.6 - sink), S('rubber', base=.12, up=0, jit=0))
        door.emit(P, (Wd / 2 + .05, 0, -L / 2 + 6.0), [(0, -50, 0)])
    if wreck:
        for k in range(4 if wreck == 1 else 7):
            P.add(quad(rng.uniform(.8, 1.8), rng.uniform(.5, 1.2), 'x', rng.choice((-1, 1)) * (Wd / 2 + .02), rng.uniform(-L / 3, L / 3), rng.uniform(1.3, 2.4) - sink),
                  S('dirt' if wreck == 1 else 'rubber', base=.28, up=0, jit=0))
    return P
_P2.car = car

def tire_stack(n=4, seed=3):
    P = Prop('Tires%d_s%d' % (n, seed)); rng = random.Random(seed)
    for k in range(n):
        wheel_sub(1.25, .8, False, 'rubber', 0, 8).emit(P, (rng.uniform(-.15, .15), .42 + k * .82, rng.uniform(-.15, .15)), [(0, 0, 90), (0, rng.uniform(0, 40), 0)])
    return P

def pine(seed=1, h=26.0):
    """roadside pine: flared tapered trunk + 8 drooping jagged branch whorls (star fans with long/short tips that sag),
    slight lean; dark needles so it reads as a silhouette against the fog."""
    rng = random.Random(seed); P = Prop('Pine_s%d' % seed); lean = rng.uniform(-.03, .03)
    P.add(lathe([(1.0, -.6), (.75, .2), (.55, .8), (.42, h * .4), (.2, h * .85), (0, h * .9)], 7), S('wood', base=.3, up=0, jit=.03), True)
    tiers = 6
    for k in range(tiers):
        t = k / (tiers - 1); y = h * (.2 + .72 * t); R = (1 - t) ** .9 * h * .21 + .9; drop = R * .45; n = 7
        bm = bmesh.new(); top = bm.verts.new((lean * y, y + R * .18, 0)); bot = bm.verts.new((lean * y, y - drop * .55, 0)); ring = []
        a0 = rng.uniform(0, math.tau)
        for i in range(2 * n):
            a = a0 + i * math.pi / n; rr = R * (1 if i % 2 == 0 else .5) * rng.uniform(.85, 1.1)
            ring.append(bm.verts.new((lean * y + math.cos(a) * rr, y - drop * (rr / R) ** 1.4, math.sin(a) * rr)))
        for i in range(2 * n):
            a, b = ring[i], ring[(i + 1) % (2 * n)]
            bm.faces.new((top, b, a)); bm.faces.new((bot, a, b))
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        P.add(bm, S('teal', base=.52 + .14 * t, up=.2, jit=.05, seed=k + seed))            # needles: mid green, readable at night
    return P

def wash_brush(H=10.0):
    """wrap-around tunnel brush: shaft on a bottom bearing, gear-motor housing on top, dense cloth strips radiating and
    sagging (washed blue foam + grey), splash guard ring at the foot."""
    s = Sub()
    s.add(at(cyl(.18, H, 8), (0, .4, 0)), S('steel', base=.7, up=.1, jit=0), True)
    s.add(at(box((1.4, 1.2, 1.4), .1), (0, H + 1.0, 0)), S('cream', base=.6, up=.15, jit=0))
    s.add(at(cyl(.45, .5, 8), (0, H + 1.6, 0)), S('steel', base=.45, up=.1, jit=0), True)
    for k in range(int((H - 1.2) / .9)):
        y = 1.0 + k * .9
        for i in range(6):
            a = i * 360 / 6 + (k % 2) * 30
            strip = box((1.5, .05, .4), 0); at(strip, (.85, -.15, 0), (0, 0, -12)); at(strip, (0, 0, 0), (0, a, 0)); at(strip, (0, y, 0))
            s.add(strip, S('steel' if (i + k) % 3 else 'teal', base=.42 if (i + k) % 3 else .3, up=.05, jit=.08, seed=i + k))
    s.add(lathe([(1.8, .3), (1.85, .5), (1.7, .55), (.2, .55)], 10), S('steel', base=.5, up=.1, jit=0), True)
    return s

def wash_arch(kind='brush', W=16.0, H=12.0):
    """tunnel portal frame over the lane + kind: 'brush' (2 wrap brushes on swing arms), 'mitter' (curtain of cloth
    strips), 'dryer' (blower towers + top nozzle), 'spray' (pipe arch with nozzles)."""
    P = Prop('WashArch_%s' % kind)
    for sx in (-1, 1):
        B(P, (.6, H, .6), (sx * (W / 2 - .5), H / 2, 0), 'steel', .03, base=.55)
        B(P, (1.4, .3, 1.4), (sx * (W / 2 - .5), .15, 0), 'steel', .03, base=.4)
    B(P, (W, .7, .7), (0, H - .35, 0), 'steel', .04, base=.6)
    if kind == 'brush':
        for sx in (-1, 1):
            B(P, (2.6, .35, .35), (sx * (W / 2 - 1.8), H - 1.2, 0), 'steel', .03, base=.5)
            wash_brush(H - 2.8).emit(P, (sx * 4.4, 0, 0))
    elif kind == 'mitter':
        B(P, (W - 2, .3, 4.0), (0, H - 1.0, 0), 'steel', .03, base=.5)
        n = int((W - 2.4) / .8)
        for i in range(n):
            for z in (-1.5, 0, 1.5):
                P.add(at(box((.6, 7.0, .05), 0), (-(n - 1) * .4 + i * .8, H - 1.2 - 3.5, z), (0, 0, (i * 7) % 11 - 5)), S('steel' if (i + int(z)) % 3 else 'blue', base=.55, up=0, jit=.06, seed=i))
    elif kind == 'dryer':
        for sx in (-1, 1):
            B(P, (1.2, 7.0, 1.2), (sx * 5.5, 4.5, 0), 'cream', .1, base=.65)
            for k in range(3): P.add(at(cyl(.4, .9, 8, 0, .25), (sx * 4.8, 2 + k * 2.5, 0), (0, 0, sx * 90)), S('rubber', base=.35, up=.1, jit=0))
        B(P, (W - 4, 1.4, 1.4), (0, H - 1.8, 0), 'cream', .1, base=.65)
    else:
        T(P, [V(-W / 2 + 1, 1, -.6), V(-W / 2 + 1, H - 1.4, -.6), V(W / 2 - 1, H - 1.4, -.6), V(W / 2 - 1, 1, -.6)], .14, 'blue', 6)
        for k in range(10): P.add(at(cyl(.08, .25, 5), (-6 + k * 1.3, H - 1.65, -.6)), S('steel', base=.8, up=0, jit=0))
    return P

def screen_tower(W=64.0, H=30.0):
    """drive-in screen: dull weathered panelled face (unlit; the picture is the separate 'screen_glow' prop the power
    system shows), water stains, braced lattice behind, footings, catwalk + rail, header beam."""
    P = Prop('ScreenTower'); y0 = 8.0; rng = random.Random(4)
    face = box((W, H, .5), 0); at(face, (0, y0 + H / 2, 0)); P.add(face, SF(lambda c, n: ('cream', .3) if n.z < -.5 else ('concrete', .5), up=0))
    for k in range(1, 8): P.add(quad(.12, H - .4, 'z', -.27, -W / 2 + k * W / 8, y0 + H / 2), S('cream', base=.18, up=0, jit=0))
    # back: weathered panel seams + a perimeter frame, so the back reads as a built screen, not a black slab
    for k in range(1, 16): P.add(quad(.18, H - .6, 'z', .27, -W / 2 + k * W / 16, y0 + H / 2, flip=True), S('concrete', base=.36, up=0, jit=0))
    for k in range(1, 4): P.add(quad(W - .6, .18, 'z', .27, 0, y0 + k * H / 4, flip=True), S('concrete', base=.36, up=0, jit=0))
    for (sx, sy, px, py) in ((W, .5, 0, y0 + .25), (W, .5, 0, y0 + H - .25), (.5, H, -W / 2 + .25, y0 + H / 2), (.5, H, W / 2 - .25, y0 + H / 2)):
        B(P, (sx, sy, .3), (px, py, .4), 'steel', .03, base=.55)
    for k in range(1, 4): P.add(quad(W - .4, .12, 'z', -.27, 0, y0 + k * H / 4), S('cream', base=.18, up=0, jit=0))
    for k in range(14): P.add(quad(rng.uniform(1.5, 5), rng.uniform(2, 8), 'z', -.28, rng.uniform(-W / 2 + 3, W / 2 - 3), rng.uniform(y0 + 3, y0 + H - 3)), S('dirt', base=.3, up=0, jit=0))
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

def screen_glow(W=64.0, H=30.0):
    """the projected picture: glow panel just in front of the screen face; shown only after power (PowerNeon)."""
    P = Prop('ScreenGlow'); g = box((W - 2, H - 2, .1), 0); at(g, (0, 8.0 + H / 2, -.33)); P.gadd(g, 'screen'); return P

def shop_light(L=8.0, key='tube'):
    """hanging 8-ft strip fixture: steel channel, two tubes (glow), two chains. Origin = ceiling point."""
    P = Prop('ShopLight_%s' % key)
    for x in (-L / 2 + .5, L / 2 - .5): T(P, [V(x, 0, 0), V(x, -2.4, 0)], .03, 'steel', 4)
    P.add(at(box((L, .25, 1.1), .03), (0, -2.55, 0)), S('steel', base=.6, up=-.2, jit=0))
    for z in (-.25, .25):
        g = cyl(.08, L - .4, 6, 0, None, -(L - .4) / 2); at(g, (0, 0, 0), (0, 0, 90)); at(g, (0, -2.75, z)); P.gadd(g, key)
    return P

def _wire(a_, b_, r=.03):
    """thin square wire between two XY points, no end caps (8 tris)"""
    d = b_ - a_; L = d.length
    bm = box((L, r * 2, r), 0)
    bm.normal_update(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.x) > .9], context='FACES')
    at(bm, (0, 0, 0), (0, 0, math.degrees(math.atan2(d.y, d.x)))); at(bm, (a_ + b_) / 2)
    return bm

def chainlink(L=10.0, H=7.0, lp=True, rp=True):
    """chain-link panel: posts with caps, top + bottom rails, diamond mesh (+-45 deg wires every 1.3, clipped to the
    panel, cap-less so the mesh stays cheap). lp/rp False = no post at that end (the neighbour's post stands there)."""
    P = Prop('Chainlink%d%s' % (int(L), '' if lp and rp else ('_nl' if rp else ('_nr' if lp else '_np')))); L = L - .5
    for x in [x for x, keep in ((-L / 2, lp), (L / 2, rp)) if keep]:
        P.add(at(cyl(.15, H + .5, 6), (x, -.5, 0)), S('steel', base=.6, up=.1, jit=0), True)
        P.add(at(cyl(.2, .2, 6), (x, H, 0)), S('steel', base=.55, up=.1, jit=0))
    xl, xr = -L / 2 + (0 if lp else .25), L / 2 - (0 if rp else .25)      # stop short of the neighbour's post
    c_ = (xl + xr) / 2; L = xr - xl
    T(P, [V(xl, H - .2, 0), V(xr, H - .2, 0)], .08, 'steel', 5)
    T(P, [V(xl, .1, 0), V(xr, .1, 0)], .05, 'steel', 4)                  # bottom rail on the ground
    y0, y1, sp = .3, H - .2, 2.2
    for k in range(-int((y1 - y0) / sp) - 1, int(L / sp) + 2):
        for d in (-1, 1):
            x0 = -L / 2 + k * sp; ya, yb = y0, y1
            if d > 0: ya = max(ya, y0 + (-L / 2 - x0)); yb = min(yb, y0 + (L / 2 - x0))
            else: ya = max(ya, y0 + (x0 - L / 2)); yb = min(yb, y0 + (x0 + L / 2))
            if yb - ya < .2: continue
            P.add(_wire(V(c_ + x0 + d * (ya - y0), ya, 0), V(c_ + x0 + d * (yb - y0), yb, 0)), S('steel', base=.55, up=0, jit=0))
    return P

def screen_glow(W=64.0, H=30.0):
    """the projected picture (shown only after power, PowerNeon): a glow panel with a dark film frame over it (letterbox
    bars, a jagged night horizon + a lone road sign silhouette) so it reads as a movie still, not a white slab."""
    P = Prop('ScreenGlow'); y0 = -1.0; rng = random.Random(11)
    g = box((W - 2, H - 2, .1), 0); at(g, (0, y0 + H / 2, -.33)); P.gadd(g, 'screen')
    z = -.4
    for sy in (-1, 1): P.add(at(box((W - 2, 3.2, .05), 0), (0, y0 + H / 2 + sy * (H / 2 - 2.6), z)), S('rubber', base=.15, up=0, jit=0))
    pts_y0 = y0 + 4.2
    pts = [(-W / 2 + 1, y0 + 4.2)]
    for k in range(17):
        x = -W / 2 + 1 + (k + 1) * (W - 2) / 18
        pts.append((x, y0 + 4.2 + rng.uniform(2.5, 8.5) * (1 if k % 3 else .6)))
    pts.append((W / 2 - 1, y0 + 4.2))
    for a, b in zip(pts, pts[1:]):
        poly = [(a[0], y0 + 4.2), (b[0], y0 + 4.2), (b[0], b[1]), (a[0], a[1])]
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, z)) for x, y in poly]); f.normal_update()
        if f.normal.z > 0: f.normal_flip()
        P.add(bm, S('rubber', base=.2, up=0, jit=0))
    P.add(at(box((.4, 8, .05), 0), (12, y0 + 10, z - .01)), S('rubber', base=.12, up=0, jit=0))
    P.add(at(box((4.0, 2.4, .05), 0), (12, y0 + 14.5, z - .01)), S('rubber', base=.12, up=0, jit=0))
    return P

def _merge(P, Q, off=(0, 0, 0)):
    """merge prop Q (solid + glows) into P, translated by off"""
    mb = Q.solid
    for i, v in enumerate(mb.V): mb.V[i] = (v[0] + off[0], v[1] + off[1], v[2] + off[2])
    P.solid.merge(mb)
    for k, g in Q.glow.items():
        for i, v in enumerate(g.V): g.V[i] = (v[0] + off[0], v[1] + off[1], v[2] + off[2])
        if k in P.glow: P.glow[k].merge(g)
        else: P.glow[k] = g

def pump_island_full(L=16.0, seed=1):
    """one pump island with its two dispensers (one prop, so they never count as clipping each other)"""
    P = Prop('PumpStation_s%d' % seed)
    _merge(P, pump_island(L, seed))
    for dx in (-4.5, 4.5): _merge(P, dispenser(seed), (dx, .5, 0))
    return P

def power_box():
    """POWER switch: grey panel on a floor-standing conduit + strut, conduits up to the ceiling, big red throw lever."""
    P = _P2.power_box()
    T(P, [V(-.9, 0, -.25), V(-.9, 3.0, -.25)], .12, 'steel', 6); T(P, [V(.9, 0, -.25), V(.9, 3.0, -.25)], .12, 'steel', 6)
    return P
