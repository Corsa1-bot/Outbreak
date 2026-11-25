# Last Stop v2 prop kit, part 10: the pool terrace (user 2026-11-25: the lot must be a proper part of the pool area). World layout:
# the lot is x 47.5..84, z -2.4..49.4, the pool surround east of it. Pieces are modelled in place round ORIGIN = (66, 0, 24).
from ls_props9 import *
from ls_props3 import _merge
from ls_props8 import _stack, _tray, _face, _dispenser_face

OX, OZ = 66.0, 24.0


def W3(x, y, z): return V(x - OX, y, z - OZ)


def flat(pts, y, sh, P):
    """one upward polygon through world (x, z) points"""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new(W3(x, y, z)) for x, z in pts]); f.normal_update()
    if f.normal.y < 0: f.normal_flip()
    P.add(bm, sh)


def wallpoly(pts, x, sh, P):
    """a polygon on the car wash wall (faces +X), world (z, y) points"""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new(W3(x, y, z)) for z, y in pts]); f.normal_update()
    if f.normal.x < 0: f.normal_flip()
    P.add(bm, sh)


def wbox(P, size, c, sh, rot=(0, 0, 0)): P.add(at(box(size, 0), tuple(W3(*c)), rot), sh)


DECK = (48.2, 60.0, 10.0, 36.0, .32)                                           # x0 x1 z0 z1 top
COURT = (69.0, 76.0, 8.0, 38.0)
POOLR = (94.8, 125.2, .8, 27.2)


def terrace_floor():
    """laid paving: running-bond slabs (four tones, some cracked, chipped, sunk or gone with weeds through), brick border and bands,
    a slot drain where the old fence stood, a shuffleboard court painted on it, bigger slabs round the pool"""
    P = Prop('TerraceFloor'); rng = random.Random(21)
    TONE = [C('concrete', v, 0) for v in (.36, .44, .52, .6)]
    BRICK, GROUT, WEED = C('red', .2, 0), C('concrete', .16, 0), C('dirt', .4, 0)
    def slab(x0, x1, z0, z1, y=.05, g=.07):
        if x1 - x0 < .5 or z1 - z0 < .5: return
        x0 += g; x1 -= g; z0 += g; z1 -= g; r = rng.random(); sh = TONE[min(3, int(abs(rng.gauss(1.5, .9))))]
        if r < .035:                                                           # gone: earth + weeds
            flat([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y - .03, WEED, P)
            for _ in range(5):
                x, z, a = rng.uniform(x0, x1), rng.uniform(z0, z1), rng.uniform(0, 180)
                P.add(at(prism_z([(-.12, 0), (.12, 0), (.2, .5), (0, .3), (-.16, .62)], -.004, .004), tuple(W3(x, .02, z)), (0, a, 0)), C('teal', .34))
        elif r < .13:                                                          # cracked in two or three, pieces a touch apart
            c = rng.uniform(.3, .7); d = rng.uniform(.3, .7); k = .05; xa, xb = x0 + (x1 - x0) * c, x0 + (x1 - x0) * d; xm, zm = (xa + xb) / 2 + rng.uniform(-.5, .5), (z0 + z1) / 2
            flat([(x0, z0), (xa - k, z0), (xm - k, zm), (xb - k, z1), (x0, z1)], y, sh, P)
            flat([(xa + k, z0), (x1, z0), (x1, z1), (xb + k, z1), (xm + k, zm)], y - .015, sh, P)
        elif r < .21:                                                          # a corner broken off
            k = rng.uniform(.4, .9); co = rng.randrange(4); q = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]; sg = [(1, 1), (-1, 1), (-1, -1), (1, -1)][co]; px, pz = q[co]
            e = [(px + sg[0] * k, pz), (px, pz + sg[1] * k)] if co in (1, 3) else [(px, pz + sg[1] * k), (px + sg[0] * k, pz)]
            flat(q[:co] + e + q[co + 1:], y, sh, P)
        else: flat([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y, sh, P)
    def brick_run(x0, x1, z0, z1, along, n=None):                              # header course: one strip with joints as gaps
        L = (x1 - x0) if along == 'x' else (z1 - z0); n = n or max(1, round(L / 2.4))
        for k in range(n):
            a, b = k * L / n + .03, (k + 1) * L / n - .03
            q = [(x0 + a, z0), (x0 + b, z0), (x0 + b, z1), (x0 + a, z1)] if along == 'x' else [(x0, z0 + a), (x1, z0 + a), (x1, z0 + b), (x0, z0 + b)]
            flat(q, .06, C('red', rng.choice((.16, .2, .25)), 0), P)
    X0, X1, Z0, Z1 = 47.7, 83.6, -2.0, 49.1
    flat([(X0, Z0), (X1, Z0), (X1, Z1), (X0, Z1)], .025, GROUT, P)
    bw = 1.3
    brick_run(X0, X1, Z0, Z0 + bw, 'x'); brick_run(X0, X1, Z1 - bw, Z1, 'x'); brick_run(X0, X0 + bw, Z0 + bw, Z1 - bw, 'z'); brick_run(X1 - bw, X1, Z0 + bw, Z1 - bw, 'z')
    for x0, x1, z0, z1 in ((67.4, 68.6, Z0 + bw, Z1 - bw),): brick_run(x0, x1, z0, z1, 'z')      # a band down the middle
    s = 4.0
    for bx0, bx1 in ((X0 + bw, 67.4), (68.6, X1 - bw)):
        j = 0; z = Z0 + bw
        while z < Z1 - bw - .3:
            z1 = min(z + s, Z1 - bw); x = bx0 - (s / 2 if j % 2 else 0)
            while x < bx1 - .3:
                a, b = max(x, bx0), min(x + s, bx1)
                inside = a >= DECK[0] - .9 and b <= DECK[1] + .1 and z >= DECK[2] - .1 and z1 <= DECK[3] + .1
                court = b > 68.66 and a < 77.9 and z1 > COURT[2] and z < COURT[3]
                if inside: pass
                elif court:                                                    # the slab's part outside the court
                    for p0, p1, q0, q1 in ((max(a, 77.9), b, z, z1), (a, min(b, 77.9), z, min(z1, COURT[2])), (a, min(b, 77.9), max(z, COURT[3]), z1)):
                        if p1 - p0 > .5 and q1 - q0 > .5: slab(p0, p1, q0, q1)
                else: slab(a, b, z, z1)
                x += s
            z += s; j += 1
    # the court: smooth slab, painted scoring triangle at both ends, dead lines, numbers as shapes
    cx0, cx1, cz0, cz1 = COURT; cm = (cx0 + cx1) / 2; PAINT, RED_P = C('cream', .7, 0), C('red', .36, 0)
    for k in range(5):
        a, b = cz0 + k * (cz1 - cz0) / 5 + .04, cz0 + (k + 1) * (cz1 - cz0) / 5 - .04
        flat([(68.66, a), (77.9, a), (77.9, b), (68.66, b)], .052, C('teal', .3 + .03 * (k % 2), 0), P)
    def line(x0, z0, x1, z1, w=.16, sh=PAINT):
        d = V(x1 - x0, 0, z1 - z0).normalized(); n = V(-d.z, 0, d.x) * w / 2
        flat([(x0 + n.x, z0 + n.z), (x1 + n.x, z1 + n.z), (x1 - n.x, z1 - n.z), (x0 - n.x, z0 - n.z)], .064, sh, P)
    for a, b in (((cx0, cz0), (cx1, cz0)), ((cx1, cz0), (cx1, cz1)), ((cx1, cz1), (cx0, cz1)), ((cx0, cz1), (cx0, cz0))): line(*a, *b, .2)
    for e, sg in ((cz0, 1), (cz1, -1)):
        tip, base = e + sg * 1.6, e + sg * 8.6
        line(cm, tip, cx0 + .7, base); line(cm, tip, cx1 - .7, base); line(cx0 + .7, base, cx1 - .7, base); line(cm, tip + sg * 2.4, cm, base)
        for t in (.36, .68):
            z = tip + sg * 7 * t; h = 2.8 * t; line(cm - h, z, cm + h, z)
        line(cx0, base + sg * 1.7, cx1, base + sg * 1.7, .2)
        flat([(cm - .45, tip + sg * 1.1), (cm, tip + sg * .5), (cm + .45, tip + sg * 1.1), (cm, tip + sg * 1.7)], .066, RED_P, P)
        for x in (cm - 1.3, cm + 1.3):
            for k in range(6):
                a0, a1 = k * math.tau / 6, (k + 1) * math.tau / 6; z = tip + sg * 5.9
                flat([(x + math.cos(a0) * .42, z + math.sin(a0) * .42), (x + math.cos(a1) * .42, z + math.sin(a1) * .42), (x + math.cos(a1) * .28, z + math.sin(a1) * .28), (x + math.cos(a0) * .28, z + math.sin(a0) * .28)], .066, RED_P, P)
    for x, z, col in ((cm - .6, cz0 + 6.1, 'red'), (cm + 1.2, cz0 + 11.4, 'yellow'), (cm + .2, cz1 - 5.2, 'red'), (cm - 1.6, cz1 - 8, 'yellow')):      # pucks left lying
        P.add(at(lathe([(.36, 0), (.38, .06), (.34, .14), (.22, .16), (0, .1)], 9), tuple(W3(x, .07, z))), C(col, .46), True)
    # slot drain along the old fence line
    for k in range(20):
        z = Z0 + 1 + k * 2.5
        flat([(84.1, z - 1.2), (84.95, z - 1.2), (84.95, z + 1.2), (84.1, z + 1.2)], .13, C('steel', .3, 0), P)
        for j in range(3): flat([(84.22, z - 1.0 + j * .75), (84.83, z - 1.0 + j * .75), (84.83, z - .8 + j * .75), (84.22, z - .8 + j * .75)], .145, C('rubber', .14, 0), P)
    wbox(P, (.45, .16, Z1 - Z0), (83.85, .06, (Z0 + Z1) / 2), C('concrete', .56, .05))
    # pool surround: 6 x 6 slabs, left out under the stairs' feet and the pool, tiled band round the coping
    rng2 = random.Random(5)
    x = 85.4
    while x < 139:
        z = -12.6
        while z < 45:
            a, b, c, d = x, min(x + 6, 139.6), z, min(z + 6, 45.6)
            over = b > POOLR[0] - 1.6 and a < POOLR[1] + 1.6 and d > POOLR[2] - 1.6 and c < POOLR[3] + 1.6
            stair = (a < 92 and c < 6) or (a > 128 and c > 24 and c < 46)
            if not over: slab(a, b, c, d, .135, .09)
            else:
                for p0, p1, q0, q1 in ((a, min(b, POOLR[0] - 1.6), c, d), (max(a, POOLR[1] + 1.6), b, c, d), (max(a, POOLR[0] - 1.6), min(b, POOLR[1] + 1.6), c, min(d, POOLR[2] - 1.6)), (max(a, POOLR[0] - 1.6), min(b, POOLR[1] + 1.6), max(c, POOLR[3] + 1.6), d)):
                    if p1 - p0 > .6 and q1 - q0 > .6: slab(p0, p1, q0, q1, .135, .09)
            z += 6
        x += 6
    def tiles(x0, x1, z0, z1, along):
        L = (x1 - x0) if along == 'x' else (z1 - z0); n = max(2, round(L / 1.6))
        for k in range(n):
            a, b = k * L / n + .05, (k + 1) * L / n - .05; col = C('blue', .4, 0) if k % 3 == 0 else C('cream', .56, 0)
            flat([(x0 + a, z0), (x0 + b, z0), (x0 + b, z1), (x0 + a, z1)] if along == 'x' else [(x0, z0 + a), (x1, z0 + a), (x1, z0 + b), (x0, z0 + b)], .145, col, P)
    a, b, c, d = POOLR
    tiles(a - 1.5, b + 1.5, c - 1.5, c - .2, 'x'); tiles(a - 1.5, b + 1.5, d + .2, d + 1.5, 'x'); tiles(a - 1.5, a - .2, c - .2, d + .2, 'z'); tiles(b + .2, b + 1.5, c - .2, d + .2, 'z')
    return P


def terrace_deck():
    """timber deck along the car wash wall: boards (uneven, two sprung, two missing over dark joists), skirt, step nosing, posts with string lights"""
    P = Prop('TerraceDeck'); rng = random.Random(8); x0, x1, z0, z1, top = DECK
    P.add(quad(x1 - x0, z1 - z0, 'y', .1, (x0 + x1) / 2 - OX, (z0 + z1) / 2 - OZ), C('rubber', .12, 0))
    n = 13; bw = (x1 - x0) / n
    for k in range(n):
        xa = x0 + k * bw + .035; xb = xa + bw - .07; z = z0 - rng.uniform(0, .05); cuts = sorted([z0 + rng.uniform(6, 11), z0 + rng.uniform(15, 21)])
        for a, b in zip([z] + cuts, cuts + [z1]):
            if (k, int(a)) in ((4, 10),) or rng.random() < .045: continue
            v = .3 + rng.uniform(-.05, .09); tilt = (rng.uniform(-.3, .3), 0, rng.uniform(-.6, .6))
            if rng.random() < .05: tilt = (rng.choice((-1.6, 1.6)), 0, 0)
            P.add(drop_bottom(at(box((xb - xa, .1, b - a - .06), 0), tuple(W3((xa + xb) / 2, top - .05, (a + b) / 2)), tilt), -1) if False else at(box((xb - xa, .1, b - a - .06), 0), tuple(W3((xa + xb) / 2, top - .05, (a + b) / 2)), tilt), S('wood', base=v, up=.08, jit=.02))
    for a in ((x1 + .05, z0, x1 + .05, z1), (x0, z0 - .08, x1 + .1, z0 - .08), (x0, z1 + .05, x1 + .1, z1 + .05)):
        wbox(P, (max(.1, a[2] - a[0]), .28, max(.1, a[3] - a[1])), ((a[0] + a[2]) / 2, .14, (a[1] + a[3]) / 2), S('wood', base=.22, up=.05, jit=.02))
    for z in (z0 + .5, z1 - .5):                                               # two light poles on the deck's outer corners
        x = x1 - .5
        P.add(at(prism_z([(-.17, 0), (.17, 0), (.13, 10.4), (-.13, 10.4)], -.16, .16), tuple(W3(x, top, z))), S('wood', base=.36, up=.08, jit=.02))
        P.add(at(lathe([(.62, 0), (.74, .5), (.72, 1.0), (.62, 1.02), (.58, .9), (0, .9)], 10), tuple(W3(x, top, z))), S('wood', base=.28, up=.1, jit=.02), True)
        for y in (.25, .75): P.add(at(lathe([(.7, 0), (.75, .05), (.7, .1)], 10), tuple(W3(x, top + y, z))), METAL, True)
    return P


def string_lights():
    """catenary runs with bulbs (a few dead), hooks on the wall; one run has come down"""
    P = Prop('StringLights'); rng = random.Random(4)
    wallh = [W3(47.75, 10.6, 10.5), W3(47.75, 10.6, 23), W3(47.75, 10.6, 35.5)]
    pn, ps = W3(59.5, 10.5, 10.5), W3(59.5, 10.5, 35.5); bar = W3(61.2, 9.6, 5.6); pine = W3(83.0, 10.6, -.4); ps2 = W3(83.0, 10.6, 47.4)
    for p in wallh: P.add(at(box((.3, .3, .3), 0), tuple(p)), METAL)
    def run(a, b, sag, n, dead=.18):
        pts = [a.lerp(b, k / 10) - V(0, sag * 4 * (k / 10) * (1 - k / 10), 0) for k in range(11)][::2] if n < 9 else [a.lerp(b, k / 8) - V(0, sag * 4 * (k / 8) * (1 - k / 8), 0) for k in range(9)]
        P.add(tube(pts, .03, 3, False, False), C('rubber', .24, 0))
        for k in range(n):
            t = (k + .5) / n; p = a.lerp(b, t) - V(0, sag * 4 * t * (1 - t), 0)
            g = lathe([(0, -.42), (.14, -.28), (.03, 0)], 4)
            if rng.random() < dead: P.add(at(g, tuple(p)), C('glass', .5, 0))
            else: P.gadd(at(g, tuple(p)), 'amber')
    run(wallh[0], pn, 1.1, 5); run(pn, wallh[1], 1.3, 6); run(wallh[1], ps, 1.3, 6); run(ps, wallh[2], 1.1, 5)
    run(pn, ps, 1.6, 10); run(bar, pine, 2.0, 9); run(ps, ps2, 2.2, 10)
    d = [W3(59.5, 10.2, 35.4), W3(59.9, 6.5, 36.4), W3(60.2, 1.0, 37.2), W3(60.8, .12, 38.2), W3(62.4, .1, 39.4), W3(63.8, .1, 38.9)]   # the fallen one
    P.add(tube(spline(d, 4), .03, 3, False, False), C('rubber', .24, 0))
    for p in (d[1], d[3] + V(.4, 0, .5), d[4], d[5]): P.add(at(lathe([(0, -.2), (.12, -.08), (.03, .08)], 4), tuple(p + V(0, .16, 0))), C('glass', .55, 0))
    return P


def mural():
    """the car wash wall behind the deck: tiled wainscot with a bullnose, a sun-and-waves mural faded and flaking, downpipe, hose bib, towel hooks"""
    P = Prop('TerraceWall'); rng = random.Random(12); X = 47.5
    z0, z1 = 6.2, 49.2
    n = 18
    for k in range(n):                                                         # wainscot: big tiles in two rows, some off the wall
        for r in range(2):
            if rng.random() < .06: continue
            a, b = z0 + (z1 - z0) * k / n + .03, z0 + (z1 - z0) * (k + 1) / n - .03
            wallpoly([(a, .35 + r * 1.3), (b, .35 + r * 1.3), (b, 1.6 + r * 1.3), (a, 1.6 + r * 1.3)], X + .05, C('tile', .4 + .05 * ((k + r) % 2) + rng.uniform(-.02, .03), 0), P)
    wbox(P, (.06, 3.0, z1 - z0), (X - .01, 1.5, (z0 + z1) / 2), C('concrete', .24, 0))
    wbox(P, (.22, .22, z1 - z0), (X + .1, 3.05, (z0 + z1) / 2), C('cream', .56, .08))
    wbox(P, (.16, .35, z1 - z0), (X + .08, .17, (z0 + z1) / 2), C('concrete', .3, .05))
    zc, yc = 26.0, 5.4                                                         # sun
    def ring(r0, r1, a0, a1, sh, dx, seg=12):
        for k in range(seg):
            t0, t1 = a0 + (a1 - a0) * k / seg, a0 + (a1 - a0) * (k + 1) / seg
            wallpoly([(zc + math.cos(t0) * r0, yc + math.sin(t0) * r0), (zc + math.cos(t1) * r0, yc + math.sin(t1) * r0), (zc + math.cos(t1) * r1, yc + math.sin(t1) * r1), (zc + math.cos(t0) * r1, yc + math.sin(t0) * r1)], X + dx, sh, P)
    wallpoly([(z0 + .6, 3.2), (z1 - 9, 3.2), (z1 - 9, 12.2), (z0 + .6, 12.2)], X + .02, C('cream', .44, 0), P)
    wallpoly([(zc + math.cos(math.pi * k / 14) * 2.7, yc + math.sin(math.pi * k / 14) * 2.7) for k in range(15)], X + .035, C('yellow', .56, 0), P)
    ring(3.0, 3.5, 0, math.pi, C('red', .34, 0), .035); ring(3.75, 4.15, 0, math.pi, C('yellow', .42, 0), .035); ring(4.4, 4.7, .12, math.pi - .5, C('red', .26, 0), .035, 10)
    for k in range(11):                                                        # rays
        t = math.pi * (k + .5) / 11; r0, r1 = 5.0, 6.1 + (k % 2) * .6 + (3.4 if k in (0, 1, 9, 10) else 0); w = .075
        pts = [(zc + math.cos(t - w) * r0, yc + math.sin(t - w) * r0), (zc + math.cos(t + w) * r0, yc + math.sin(t + w) * r0), (zc + math.cos(t + w * .55) * r1, yc + math.sin(t + w * .55) * r1), (zc + math.cos(t - w * .55) * r1, yc + math.sin(t - w * .55) * r1)]
        if max(p[1] for p in pts) < 12.1: wallpoly(pts, X + .035, C('red' if k % 2 else 'yellow', .36 if k % 2 else .5, 0), P)
    for i, (y, amp, h, col, v) in enumerate(((4.5, .34, 1.0, 'teal', .5), (3.8, .3, .95, 'blue', .46), (3.16, .18, .8, 'teal', .36))):      # waves
        m = 26
        for k in range(m):
            a, b = z0 + .6 + (z1 - 9.6 - z0) * k / m, z0 + .6 + (z1 - 9.6 - z0) * (k + 1) / m; f = lambda z: y + amp * math.sin(z * .62 + i * 1.9)
            wallpoly([(a, max(3.16, f(a) - h)), (b, max(3.16, f(b) - h)), (b, f(b)), (a, f(a))], X + .045 + i * .008, C(col, v, 0), P)
    tz = 13.0                                                                  # a palm on an island
    wallpoly([(tz - 3.2, 4.7), (tz + 3.2, 4.7), (tz + 1.7, 5.7), (tz - 1.2, 5.9)], X + .04, C('laminate', .5, 0), P)
    for k in range(5): wallpoly([(tz + .18 * k - .22, 5.6 + k * .95), (tz + .18 * k + .24, 5.6 + k * .95), (tz + .18 * k + .38, 6.55 + k * .95), (tz + .18 * k, 6.55 + k * .95)], X + .05, C('wood', .4 + .05 * (k % 2), 0), P)
    for a in (-160, -130, -60, -20, 20, 60, 120, 165):
        t = math.radians(a); L = 2.5; cx, cy = tz + .95, 10.35
        mid = (cx + math.cos(t) * L * .55, cy + math.sin(t) * L * .4 + .35); end = (cx + math.cos(t) * L, cy + math.sin(t) * L * .5 - .5)
        wallpoly([(cx, cy - .1), (mid[0], mid[1] - .28), end, (mid[0], mid[1] + .28)], X + .055, C('teal', .4, 0), P)
    for z, y, s_ in ((31, 10.2, 1.0), (34.2, 9.2, .7), (19.6, 10.8, .8)):        # gulls
        for sg in (-1, 1): wallpoly([(z, y), (z + sg * .8 * s_, y + .5 * s_), (z + sg * 1.5 * s_, y + .28 * s_), (z + sg * .8 * s_, y + .28 * s_)], X + .05, C('cream', .78, 0), P)
    for _ in range(22):                                                        # flaked off: the red wall shows
        z, y, r = rng.uniform(z0 + 1, z1 - 10), rng.choice((rng.uniform(3.4, 5), rng.uniform(11, 12.1), rng.uniform(3.4, 12))), rng.uniform(.12, .42); pts = []
        for k in range(7): t = k * math.tau / 7; pts.append((z + math.cos(t) * r * rng.uniform(.7, 1.9), y + math.sin(t) * r * rng.uniform(.4, .9)))
        wallpoly(pts, X + .072, C('dirt', .34, 0), P)
    P.add(tube([W3(X + .3, 12.9, 37.6), W3(X + .3, .2, 37.6)], .16, 6, False, False), C('steel', .36), True)        # downpipe
    for y in (2.2, 6.5, 10.8): wbox(P, (.36, .16, .5), (X + .2, y, 37.6), METAL)
    # outdoor shower by the south corner: tiled pier, pipe, rose, drain
    wbox(P, (1.5, 7.4, .5), (48.3, 3.7, 48.4), C('tile', .42, .02))
    for k in range(4): wbox(P, (1.52, .05, .52), (48.3, 1.4 + k * 1.6, 48.4), C('cream', .6, 0))
    wbox(P, (1.7, .16, .7), (48.3, 7.46, 48.4), C('cream', .6, .1))
    P.add(tube([W3(48.4, 2.6, 48.05), W3(48.4, 6.9, 48.05), W3(48.4, 7.1, 47.7), W3(48.4, 6.9, 47.1)], .06, 5, False, False), CHROME, True)
    P.add(at(lathe([(.05, .16), (.3, .02), (.28, -.04), (0, -.04)], 9), tuple(W3(48.4, 6.8, 47.05))), CHROME, True)
    P.add(at(lathe([(0, 0), (.2, 0), (.2, .1), (0, .12)], 7), tuple(W3(48.4, 3.4, 48.1)), (-90, 0, 0)), C('red', .46), True)
    for k in range(4):                                                         # towel pegs, two towels still on them
        z = 8.2 + k * .95 if k < 4 else 0
        P.add(at(lathe([(.07, 0), (.05, .3), (.1, .36), (0, .4)], 6), tuple(W3(X + .02, 6.0, z - 1.4)), (0, 0, -90)), CHROME)
    for z, col, L in ((7.0, 'red', 2.6), (8.7, 'cream', 2.1)):
        wbox(P, (.1, L, .72), (X + .28, 6.0 - L / 2, z), C(col, .5, 0))
        for k in (0, 1): wbox(P, (.11, .12, .73), (X + .28, 6.0 - L + .3 + k * .3, z), C('blue', .42, 0))
    return P


def pool_bar():
    """thatched pool bar in the north-west corner: log posts, two-tier thatch, plank counter with a bullnose, stools, bottle shelf, sign, menu"""
    P = Prop('PoolBar'); rng = random.Random(6); cx, cz = 56.0, 3.2; wx, wz = 5.2, 3.0
    WD = lambda v: S('wood', base=v, up=.1, jit=.02)
    for sx in (-1, 1):
        for sz in (-1, 1): P.add(tube([W3(cx + sx * wx, 0, cz + sz * wz), W3(cx + sx * wx * 1.0, 4, cz + sz * wz), W3(cx + sx * wx * .97, 7.4, cz + sz * wz * .97)], [.28, .24, .22], 7, False, False), WD(.34), True)
    for sz in (-1, 1): P.add(tube([W3(cx - wx - .6, 7.2, cz + sz * wz), W3(cx + wx + .6, 7.2, cz + sz * wz)], .17, 6, True, True), WD(.3), True)
    # thatch: two hip tiers, ragged fringe built as teeth, a lighter sun-bleached top
    def tier(hx, hz, y0, tx, tz, y1, v, teeth):
        ring = lambda a, b, y: [W3(cx + x * a, y, cz + z * b) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        lo, hi = ring(hx, hz, y0), ring(tx, tz, y1)
        for k in range(4):
            a, b, c_, d = lo[k], lo[(k + 1) % 4], hi[(k + 1) % 4], hi[k]; m = 5 if k % 2 == 0 else 3
            for j in range(m):                                                 # each face in strips: shaggy steps
                p0, p1, q1, q0 = a.lerp(b, j / m), a.lerp(b, (j + 1) / m), d.lerp(c_, (j + 1) / m), d.lerp(c_, j / m); lift = V(0, 0, 0)
                bm = bmesh.new(); f = bm.faces.new([bm.verts.new(p) for p in (p0 + lift, p1 + lift, q1, q0)]); f.normal_update()
                if f.normal.y < 0: f.normal_flip()
                P.add(bm, S('yellow', base=v + rng.uniform(-.05, .05), up=.08, jit=0))
                h0, h1 = p0.lerp(q0, .5), p1.lerp(q1, .5); nrm = (p1 - p0).cross(q0 - p0).normalized(); nrm = nrm if nrm.y > 0 else -nrm
                for u in range(teeth):
                    e0, e1 = h0.lerp(h1, u / teeth) + nrm * .03, h0.lerp(h1, (u + 1) / teeth) + nrm * .03; tip = e0.lerp(e1, rng.uniform(.3, .7)) + (p0 - q0).normalized() * rng.uniform(.35, .6) + nrm * .16
                    bm = bmesh.new(); f = bm.faces.new([bm.verts.new(p) for p in (e0, e1, tip)]); f.normal_update()
                    if f.normal.dot(nrm) < 0: f.normal_flip()
                    P.add(bm, S('yellow', base=min(.9, v + .1), up=.05, jit=0))
                for u in range(teeth):
                    t0, t1 = j / m + u / (m * teeth), j / m + (u + 1) / (m * teeth); e0, e1 = a.lerp(b, t0) + lift, a.lerp(b, t1) + lift
                    bm = bmesh.new(); f = bm.faces.new([bm.verts.new(p) for p in (e0, e1, e0.lerp(e1, rng.uniform(.3, .7)) - V(0, rng.uniform(.3, .75), 0))]); f.normal_update()
                    out = (e0 + e1) / 2 - W3(cx, (e0.y), cz)
                    if f.normal.dot(out) < 0: f.normal_flip()
                    P.add(bm, S('yellow', base=max(.05, v - .04), up=0, jit=0))
    tier(wx + 1.7, wz + 1.7, 7.0, wx - .6, wz - .6, 9.2, .2, 3); tier(wx + .2, wz + .2, 8.7, 2.6, .25, 11.2, .26, 2)
    P.add(tube([W3(cx - 2.9, 11.2, cz), W3(cx + 2.9, 11.2, cz)], .3, 6, True, True), S('yellow', base=.14, up=.04, jit=0), True)
    # dark ceiling so the underside reads
    P.add(quad((wx + 1.6) * 2, (wz + 1.6) * 2, 'y', 7.02, cx - OX, cz - OZ, flip=True), C('wood', .16, 0))
    # counter: front (+Z) and both sides, bamboo-slat face, plank top
    def counter(x0, z0, x1, z1, along):
        L = (x1 - x0) if along == 'x' else (z1 - z0); m = max(3, round(L / .62))
        wbox(P, (L if along == 'x' else .5, 3.2, .5 if along == 'x' else L), ((x0 + x1) / 2, 1.6, (z0 + z1) / 2), WD(.2))
        for k in range(m):
            t = -L / 2 + (k + .5) * L / m; sg = 1
            if along == 'x': P.add(at(prism_z([(-.27, 0), (.27, 0), (.27, 3.1), (-.27, 3.1)], 0, .07), tuple(W3((x0 + x1) / 2 + t, .06, z0 + .25))), WD(rng.choice((.36, .42, .48))))
            else: wbox(P, (.1, 3.0, .52), (x0 + (.27 if x0 > cx else -.27), 1.56, (z0 + z1) / 2 + t), WD(rng.choice((.36, .42, .48))))
        wbox(P, (L + .5 if along == 'x' else 1.5, .2, 1.5 if along == 'x' else L + .3), ((x0 + x1) / 2, 3.3, (z0 + z1) / 2), WD(.5))
        wbox(P, (L + .52 if along == 'x' else 1.56, .08, 1.56 if along == 'x' else L + .3), ((x0 + x1) / 2, 3.2, (z0 + z1) / 2), WD(.3))
    counter(cx - wx + .3, cz + wz - .1, cx + wx - .3, cz + wz - .1, 'x')
    counter(cx - wx + .1, cz - .6, cx - wx + .1, cz + wz - .9, 'z'); counter(cx + wx - .1, cz - .6, cx + wx - .1, cz + wz - .9, 'z')
    # back bar: shelves with the few bottles left, cupboard, broken mirror
    bz = cz - wz + .2
    wbox(P, (9.4, 3.0, .9), (cx, 1.5, bz), WD(.26)); wbox(P, (9.6, .16, 1.1), (cx, 3.06, bz), WD(.46))
    for x in (-3.1, 0, 3.1): wbox(P, (2.7, 2.2, .06), (cx + x, 1.5, bz + .47), WD(.36));
    wbox(P, (9.4, 3.9, .12), (cx, 5.1, bz - .35), WD(.22))
    for y in (4.2, 5.5): wbox(P, (9.0, .12, .7), (cx, y, bz - .05), WD(.44))
    for nm, x, y, tl in (('lime', -3.8, 4.26, None), ('cola', -3.2, 4.26, None), ('jar', 3.4, 4.26, None), ('empty', -1.0, 5.56, None), ('lime', 2.8, 5.56, None)):
        put(P, PICK[nm](), tuple(W3(cx + x, y, bz)), 180, tl or (0, 0, 0))
    for nm, x, tl, y in (('empty', .9, LAY, 3.56), ('soda', 2.2, None, 3.4), ('crush', 2.7, LAY, 3.55)):
        put(P, PICK[nm](), tuple(W3(cx + x, y, cz + wz - .1)), 180 + x * 20, tl or (0, 0, 0))
    for k, x in enumerate((-3.4, -1.2, 1.0, 3.6)):                              # stools: one knocked over
        s = Sub()
        s.add(lathe([(.62, 2.3), (.64, 2.44), (0, 2.55)], 8), C('red', .2, .1), True)
        for j in range(3):
            a = j * math.tau / 3; s.add(tube([V(math.cos(a) * .22, 2.35, math.sin(a) * .22), V(math.cos(a) * .66, 0, math.sin(a) * .66)], .07, 4, False, False), WD(.36))
        if k == 2: s.emit(P, tuple(W3(cx + x - 1.2, .7, cz + wz + 1.5)), [(90, 0, 0), (0, 205, 0)])
        else: s.emit(P, tuple(W3(cx + x, .06, cz + wz + 1.5)))
    b = Sub()                                                                  # sign hung from the beam
    b.add(prism_z([(-2.4, -.62), (2.3, -.7), (2.45, -.1), (2.35, .62), (-2.3, .7), (-2.48, .2)], -.08, .08), WD(.4))
    for x in (-1.8, 1.8): b.add(tube([V(x, .6, 0), V(x, 1.15, 0)], .03, 3, False, False), METAL)
    b.emit(P, tuple(W3(cx, 5.9, cz + wz + 1.5)), [(0, 0, 3)])
    q = Prop('t'); text3d(q, 'POOL BAR', .95, .08, (0, 0, 0), 'yellow', .5, res=1, bev=0)
    o = W3(cx, 5.9, cz + wz + 1.62); a = math.radians(3)
    for i, (x, y, z) in enumerate(q.solid.V):                                   # turned to face south, hung at the board's angle
        x, z = -x, -z; q.solid.V[i] = (o.x + x * math.cos(a) - y * math.sin(a), o.y + x * math.sin(a) + y * math.cos(a), o.z + z)
    _merge(P, q)
    for x in (-3.6, 3.6): P.add(tube([W3(cx + x, 7.0, cz), W3(cx + x, 6.2, cz)], .03, 3, False, False), METAL); P.add(at(lathe([(.42, 0), (.3, .3), (.1, .42)], 8), tuple(W3(cx + x, 5.8, cz))), S('yellow', base=.22, up=0, jit=0), True); P.gadd(at(lathe([(0, -.1), (.17, .02), (.1, .16)], 6), tuple(W3(cx + x, 5.86, cz))), 'amber')
    return P


def palm(P, x, z, h, seed, lean=(.8, .3), dead=False):
    """leaning ringed trunk, arching fronds of folded leaf blades, a few brown ones hanging"""
    rng = random.Random(seed); pts = [W3(x + lean[0] * t * t * 2, t * h, z + lean[1] * t * t * 2) for t in (0, .2, .4, .6, .8, 1)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        for j in range(2):
            p, q = a.lerp(b, j / 2), a.lerp(b, (j + 1) / 2); r = .46 - .2 * (i + j / 2) / 5
            P.add(tube([p, q], [r * .86, r], 5, False, False), S('wood', base=.3 + .05 * (j % 2), up=.05, jit=.02))
    top = pts[-1]
    for k in range(8):
        a = k * math.tau / 8 + rng.uniform(-.2, .2); up = rng.uniform(.2, .9); L = rng.uniform(3.4, 4.6); brown = dead or k % 4 == 3
        d = V(math.cos(a), 0, math.sin(a)); n = V(-d.z, 0, d.x); droop = 2.2 if brown else 1.0
        sp = [top + d * L * t + V(0, up * 2.2 * t - droop * 2.6 * t * t, 0) for t in (0, .3, .62, 1)]
        wd = (.16, .72, .6, .05)
        sh = S('dirt' if brown else 'teal', base=.5 if brown else .36 + rng.uniform(-.04, .06), up=.1, jit=0)
        for sg in (-1, 1):
            L_ = [p for p in sp]; R_ = [p + n * sg * w - V(0, w * .42, 0) for p, w in zip(sp, wd)]
            for i in range(3):
                for flip in (False, True):
                    bm = bmesh.new(); f = bm.faces.new([bm.verts.new(v) for v in (L_[i], L_[i + 1], R_[i + 1], R_[i])])
                    f.normal_update()
                    if (f.normal.y < 0) != flip: f.normal_flip()
                    P.add(bm, sh)


def planters():
    """raised brick planters along both fences (coping, soil, shrubs gone wild, three palms), rolled towels and a bin of pool rings between"""
    P = Prop('TerracePlanters'); rng = random.Random(15)
    def bed(x0, x1, z, d=2.2, h=1.45):
        L = x1 - x0; xm = (x0 + x1) / 2
        wbox(P, (L, h, d), (xm, h / 2, z), C('red', .19, .03))
        for r in range(2):
            for sz in (-1, 1): P.add(quad(L, .04, 'z', z + sz * (d / 2 + .006) - OZ, xm - OX, .48 + r * .48, flip=sz > 0), C('concrete', .26, 0))
        for sz in (-1, 1): wbox(P, (L + .2, .16, .42), (xm, h + .06, z + sz * (d / 2 - .12)), C('concrete', .5, .1))
        for sx in (-1, 1): wbox(P, (.42, .16, d), (xm + sx * (L / 2 - .12), h + .06, z), C('concrete', .5, .1))
        P.add(quad(L - .5, d - .5, 'y', h - .02, xm - OX, z - OZ), C('dirt', .26, 0))
        x = x0 + .9
        while x < x1 - .6:
            r = rng.uniform(.55, 1.0); sh = S('teal', base=rng.choice((.26, .32, .4)), up=.16, jit=0)
            bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
            for v in bm.verts: v.co = V(v.co.x * r * rng.uniform(.8, 1.2), (v.co.y * .5 + .42) * r * 1.5 * rng.uniform(.8, 1.15), v.co.z * .86 * r)
            if rng.random() < .75: P.add(at(bm, tuple(W3(x, h - .1, z + rng.uniform(-.2, .2)))), sh)
            for _ in range(2):
                a = rng.uniform(0, 180); P.add(at(prism_z([(-.1, 0), (.1, 0), (.26, 1.5), (.02, .9), (-.3, 1.8)], -.005, .005), tuple(W3(x + rng.uniform(-.6, .6), h, z + rng.uniform(-.6, .6))), (rng.uniform(-14, 14), a, 0)), S('teal', base=.44, up=.1, jit=0))
            x += rng.uniform(1.5, 2.6)
    bed(64.5, 73.2, -.9); bed(75.2, 83.6, -.9); bed(51.0, 60.4, 48.0); bed(73.0, 83.6, 48.0)
    palm(P, 82.2, -.9, 11.5, 2, (.5, .9)); palm(P, 82.2, 48.0, 10.8, 5, (-.5, -.9)); palm(P, 65.6, -.9, 8.6, 9, (-.3, .8), False)
    return P


def fire_pit():
    """stone fire pit with charred logs, three curved log benches round it, a cooler, marshmallow sticks"""
    P = Prop('FirePit'); rng = random.Random(3); cx, cz = 66.4, 42.0
    for k in range(11):
        a = k * math.tau / 11; s = rng.uniform(.9, 1.1)
        bm = rbox((.86 * s, .62 * s, .7), .1, 1) if k % 3 == 0 else box((.86 * s, .58 * s, .68), 0); P.add(at(bm, tuple(W3(cx + math.cos(a) * 1.75, .34, cz + math.sin(a) * 1.75)), (rng.uniform(-6, 6), -math.degrees(a) + 90, rng.uniform(-6, 6))), S('concrete', base=rng.uniform(.3, .5), up=.12, jit=0))
    P.add(at(lathe([(1.5, 0), (.9, .16), (0, .2)], 10), tuple(W3(cx, .08, cz))), C('rubber', .16, 0), True)
    for a in (10, 75, 140, 215, 300): P.add(tube([W3(cx + math.cos(math.radians(a)) * 1.1, .2, cz + math.sin(math.radians(a)) * 1.1), W3(cx - math.cos(math.radians(a)) * .1, .9, cz - math.sin(math.radians(a)) * .1)], .15, 5, True, True), C('rubber', .24, .06))
    for mid in (205, 300, 70):                                                  # halved logs on stumps
        pts = [W3(cx + math.cos(math.radians(mid + d)) * 4.3, 1.28, cz + math.sin(math.radians(mid + d)) * 4.3) for d in (-34, -17, 0, 17, 34)]
        P.add(tube(pts, .42, 6, True, True, flat=(1, .6)), S('wood', base=.36, up=.14, jit=.02), True)
        for p in (pts[0].lerp(pts[1], .5), pts[-1].lerp(pts[-2], .5)): P.add(at(lathe([(.44, 0), (.4, 1.15)], 7), (p.x, .05, p.z)), S('wood', base=.24, up=.05, jit=.02), True)
    s = Sub(); _stack(s, [(0, 1.5, 1.0, .1), (.9, 1.6, 1.1, .1)], C('blue', .42)); _stack(s, [(.9, 1.7, 1.2, .12), (1.14, 1.64, 1.14, .14)], C('cream', .7, .1)); s.emit(P, tuple(W3(cx + 5.4, .06, cz + 2.4)), [(0, 30, 0)])
    return P


def sun_beds():
    """four loungers in pairs facing the pool (padded, backs at different angles, one collapsed), side tables, a folded parasol, pool rings"""
    P = Prop('SunBeds'); rng = random.Random(7)
    def bed(z, back, col, down=False):
        s = Sub(); FR = C('cream', .58, .1)
        for sx in (-1, 1): s.add(tube([V(sx * .85, .95, -2.6), V(sx * .85, .95, 1.0)], .07, 3, True, True), FR)
        for x in (-.85, .85):
            for zz in (-2.2, .8): s.add(tube([V(x, .95, zz), V(x, 0, zz * 1.04)], .06, 3, False, False), FR)
        for k in range(4): s.add(at(box((1.62, .2, .84), 0), (0, 1.08, -2.1 + k * .88)), C(col if k % 2 else 'cream', .24 if k % 2 else .54, .1))
        t = math.radians(back)
        for k in range(3): s.add(at(box((1.62, .2, .8), 0), (0, 1.1 + math.sin(t) * (.45 + k * .84), 1.0 + math.cos(t) * (.45 + k * .84)), (-back, 0, 0)), C(col if k % 2 else 'cream', .24 if k % 2 else .54, .1))
        s.emit(P, tuple(W3(80.4, .06 if not down else -.12, z)), [(0, 0, -7 if down else 0), (0, -90 + rng.uniform(-9, 9), 0)])
    bed(12.4, 34, 'teal'); bed(16.0, 52, 'red'); bed(24.6, 8, 'teal', True); bed(28.4, 40, 'red')
    for z in (14.2, 26.5):
        P.add(at(lathe([(.5, 0), (.1, .1), (.08, 1.3)], 7), tuple(W3(79.2, .06, z))), C('steel', .4), True); P.add(at(lathe([(.72, 0), (.74, .08), (0, .09)], 10), tuple(W3(79.2, 1.34, z))), C('cream', .62, .1), True)
    put(P, PICK['empty'](), tuple(W3(79.3, 1.43, 14.0)), 20); put(P, PICK['crush'](), tuple(W3(79.0, 1.6, 26.6)), 10, LAY)
    for x, z, y, rot, col in ((78.6, 20.6, .22, (4, 0, 0), 'red'), (87.4, 24.0, .62, (0, 20, 66), 'yellow')):       # pool rings
        R_ = [V(math.cos(a) * 1.0, 0, math.sin(a) * 1.0) for a in [k * math.tau / 10 for k in range(11)]]
        for k in range(10): P.add(at(tube([R_[k], R_[k + 1]], .3, 5, False, False), tuple(W3(x, y + .1, z)), rot), C(col if (k // 2) % 2 else 'cream', .46 if (k // 2) % 2 else .7, .12), True)
    s = Sub()                                                                  # fallen parasol
    s.add(tube([V(0, 0, 0), V(0, 7, 0)], .07, 5, True, True), C('steel', .6)); s.add(lathe([(.1, 3.0), (.46, 3.6), (.34, 5.6), (.06, 6.8)], 7), C('blue', .4), False)
    for k in (0, 3, 5): s.add(at(prism_z([(0, 3.0), (.5, 3.3), (.6, 4.2), (.1, 4.6)], -.01, .01), (0, 0, 0), (0, k * 51, 0)), C('cream', .66))
    s.emit(P, tuple(W3(82.4, .42, 33.0)), [(90, 0, 0), (0, 62, 0)])
    return P


def life_chair():
    """lifeguard chair over the pool's west edge: splayed timber legs, ladder rungs, seat with a faded cross, umbrella ring, ring buoy"""
    P = Prop('LifeChair'); WD = lambda v: S('cream', base=v, up=.1, jit=.02)
    for sx in (-1, 1):
        for sz, top in ((-1, -.7), (1, .7)): P.add(tube([V(sx * 1.5, 0, sz * 1.7), V(sx * .95, 5.2, top)], .16, 4, False, True), WD(.6))
        P.add(tube([V(sx * 1.28, 2.0, 1.36), V(sx * 1.28, 2.0, -1.36)], .1, 4, True, True), WD(.52))
        P.add(tube([V(sx * .95, 5.2, .7), V(sx * .95, 7.6, 1.1)], .13, 4, False, True), WD(.6)); P.add(tube([V(sx * .95, 5.9, -.7), V(sx * .95, 6.0, .8)], .09, 4, True, True), WD(.56))
    for k in range(4): P.add(at(box((2.7 - k * .2, .14, .3), 0), (0, .9 + k * 1.05, -1.5 + k * .24)), WD(.56))
    P.add(at(box((2.2, .16, 1.7), 0), (0, 5.24, 0)), WD(.66))
    for k in range(3): P.add(at(box((2.1, .5, .1), 0), (0, 5.8 + k * .6, .84 + k * .1), (9, 0, 0)), WD(.64))
    for a in (0, 90): P.add(at(box((.9, .26, .05), 0), (0, 6.4, .84), (9, 0, 0 + a)), C('red', .42, 0))
    R_ = [V(math.cos(a) * .62, math.sin(a) * .62, 0) for a in [k * math.tau / 8 for k in range(9)]]
    for k in range(8): P.add(at(tube([R_[k], R_[k + 1]], .18, 4, False, False), (0, 3.4, -1.32), (12, 0, 0)), C('red' if k % 3 == 0 else 'cream', .44 if k % 3 == 0 else .72, .1), True)
    return P


def patio_light():
    """deck table set, lighter than PatioSet: slatted table, parasol, two chairs up, one down"""
    P = Prop('DeckTable')
    P.add(at(lathe([(1.62, 2.62), (1.7, 2.7), (.1, 2.74)], 12), (0, 0, 0)), C('cream', .6, .12), True)
    P.add(lathe([(.7, 0), (.6, .12), (.12, .22), (.1, 2.64)], 7), C('steel', .4, .1), True)
    u = Sub(); u.add(tube([V(0, 2.5, 0), V(0, 8.2, 0)], .07, 5, False, True), C('steel', .6, .1), True); n = 6; pt = lambda r, y, a: V(math.cos(a) * r, y, math.sin(a) * r)
    for k in range(n):
        a0, a1 = k * math.tau / n, (k + 1) * math.tau / n; am = (a0 + a1) / 2; sh = C('red', .22, .1) if k % 2 else C('cream', .52, .1)
        for side in (1, -1): u.add(grid([[pt(.06, 8.1, a0), pt(.06, 8.1, a1)], [pt(1.7, 7.5, a0), pt(1.7, 7.5, a1)], [pt(3.1, 6.5, a0), pt(3.1, 6.5, a1)], [pt(3.12, 6.1, a0), pt(3.12, 6.1, a1)]], False, False, V(0, 5.0, 0) if side > 0 else pt(4, 10, am)), sh)
    u.emit(P, (0, 0, 0), [(0, 0, 3)])
    for x, z, yaw, tilt in ((0, 2.7, 4, None), (2.7, -.6, 102, None), (-3.0, .6, 240, (-88, 0, 0))):
        c = Sub(); _chair2(c); c.emit(P, (x, 0 if tilt is None else 1.06, z), ([tilt] if tilt else []) + [(0, yaw, 0)])
    put(P, PICK['can_r'](), (.6, 2.74, .5), 20); put(P, PICK['empty'](), (-.5, 2.74, -.3), 0)
    return P


def _chair2(s):
    SH = S('cream', base=.46, up=.12, jit=0)
    s.add(at(prism_x([(-.72, 1.5), (.62, 1.36), (.62, 1.46), (-.72, 1.6)], -.66, .66), (0, 0, 0)), SH)
    for k in range(3): s.add(prism_x([(.58, 1.4), (.66, 1.4), (1.0, 2.95), (.92, 2.97)], -.46 + k * .46 - .13, -.46 + k * .46 + .13), SH)
    s.add(prism_x([(.86, 2.86), (.98, 2.82), (1.06, 3.1), (.94, 3.12)], -.66, .66), SH)
    for sx in (-1, 1):
        s.add(tube([V(sx * .66, 0, -.82), V(sx * .68, 1.5, -.66), V(sx * .74, 2.2, -.6), V(sx * .74, 2.24, .72)], .07, 3, False, False), SH)
        s.add(tube([V(sx * .7, 0, .86), V(sx * .62, 1.45, .56)], .07, 3, False, False), SH)


def pump_one():
    """pump island with ONE dispenser (user 2026-11-25: one per pillar): the column stands at x = 0, the dispenser on +X"""
    P = Prop('PumpOne'); W, D = 3.6, 1.9; a0, a1 = -2.2, 7.2
    ring = [(((a1 - W / 2) if math.cos(a) > 0 else (a0 + W / 2)) + math.cos(a) * W / 2, math.sin(a) * W / 2) for a in [(k + .5) * math.tau / 16 for k in range(16)]]
    mid = (a0 + a1) / 2
    def skin(rows, sh, top): P.add(grid([[V(mid + (x - mid) * (1 + (g - 1) * .25), y, z * g) for x, z in ring + ring[:1]] for y, g in rows], False, top, V(mid, .1, 0)), sh)
    skin([(-.3, 1.0), (.44, 1.0)], S('yellow', base=.5, up=0, jit=0), False); skin([(.44, 1.0), (.5, .965)], S('concrete', base=.62, up=.1, jit=0), True)
    x = 4.0; s = Sub()
    _stack(s, [(0, 3.9, 2.2, .12), (.4, 3.7, 2.0, .12)], S('concrete', base=.5, up=0, jit=0), False)
    _stack(s, [(.4, W, D, .14), (2.95, W, D, .14), (3.06, W - .1, D - .1, .14)], S('steel', base=.62, up=.1, jit=0))
    _stack(s, [(3.0, 3.2, 1.5, .12), (4.15, 3.2, 1.5, .12)], S('red', base=.5, up=0, jit=0), False)
    _stack(s, [(4.05, 3.45, 1.75, .2), (4.2, 3.7, 2.0, .2), (6.5, 3.7, 2.0, .2), (6.62, 3.5, 1.8, .2)], S('cream', base=.62, up=.05, jit=0))
    _stack(s, [(6.6, 3.6, .9, .16), (7.5, 3.9, .9, .16)], S('red', base=.52, up=.05, jit=0))
    s.emit(P, (x, .5, 0))
    for yaw in (0, 180):
        f = Sub(); _dispenser_face(f); _tray(f, 3.2, .56, 0, 7.06, -.45, .05, S('cream', base=.8, up=0, jit=0)); f.emit(P, (x, .5, 0), [(0, yaw, 0)])
    P.add(at(lathe([(.33, 0), (.33, 3.1), (.2, 3.32), (0, 3.36)], 7), (6.55, .5, 0)), S('yellow', base=.6, up=.2, jit=0), True)
    P.add(at(lathe([(.345, 2.5), (.345, 2.76)], 7), (6.55, .5, 0)), S('rubber', base=.3, up=0, jit=0), True)
    P.add(at(lathe([(.62, 0), (.72, 2.4)], 7), (-1.55, .5, 0)), S('steel', base=.42, up=.1, jit=0), True)
    P.add(at(lathe([(.78, 2.35), (.78, 2.6), (.5, 3.05), (0, 3.12)], 7), (-1.55, .5, 0)), S('red', base=.45, up=.15, jit=0), True)
    return P

TERRACE = [(terrace_floor, 12), (terrace_deck, 7), (string_lights, 4), (mural, 14), (pool_bar, 13), (planters, 10), (fire_pit, 8), (sun_beds, 10)]
