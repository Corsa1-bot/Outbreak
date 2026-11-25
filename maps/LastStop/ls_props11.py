# Last Stop v2 prop kit, part 11: floors (user 2026-11-25): the back lot and the alley as overgrown ground instead of two fighting asphalt
# sheets, and a grime pass over the shop's and the diner's tiles. Modelled in place; colours by column: rubber = dark film (see-through
# in Studio), dirt = brown film, laminate = trodden earth, teal = grass, yellow = dry grass, concrete / tile = opaque bits.
from ls_props10 import *


def blob(rng, x, z, rx, rz, n=9, rough=.3, rot=None):
    rot = rng.uniform(0, math.pi) if rot is None else rot; out = []
    for k in range(n):
        a = k * math.tau / n; r = rng.uniform(1 - rough, 1 + rough); px, pz = math.cos(a) * rx * r, math.sin(a) * rz * r
        out.append((x + px * math.cos(rot) - pz * math.sin(rot), z + px * math.sin(rot) + pz * math.cos(rot)))
    return out


def ribbon(rng, pts, w, jag=.35, step=2.4):
    """a ragged path through (x, z) points: list of quads"""
    sp = []
    for (ax, az), (bx, bz) in zip(pts, pts[1:]):
        n = max(1, round(math.hypot(bx - ax, bz - az) / step)); sp += [(ax + (bx - ax) * k / n, az + (bz - az) * k / n) for k in range(n)]
    sp.append(pts[-1]); L, R_ = [], []
    for i, (x, z) in enumerate(sp):
        x2, z2 = sp[min(i + 1, len(sp) - 1)]; x1, z1 = sp[max(i - 1, 0)]; d = V(x2 - x1, 0, z2 - z1).normalized(); nx, nz = -d.z, d.x
        a, b = w * rng.uniform(1 - jag, 1 + jag) / 2, w * rng.uniform(1 - jag, 1 + jag) / 2; L.append((x + nx * a, z + nz * a)); R_.append((x - nx * b, z - nz * b))
    return [[L[i], L[i + 1], R_[i + 1], R_[i]] for i in range(len(sp) - 1)]


def clip(poly, r):
    """Sutherland-Hodgman against an (x0, x1, z0, z1) rectangle"""
    for ax, lim, sg in ((0, r[0], 1), (0, r[1], -1), (1, r[2], 1), (1, r[3], -1)):
        out = []
        for i in range(len(poly)):
            p, q = poly[i - 1], poly[i]; ip, iq = sg * (p[ax] - lim) >= 0, sg * (q[ax] - lim) >= 0
            if ip != iq:
                t = (lim - p[ax]) / (q[ax] - p[ax]); out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
            if iq: out.append(q)
        poly = out
        if len(poly) < 3: return []
    return poly


def lay(P, poly, r, y, sh):
    c = clip(poly, r)
    if len(c) >= 3:
        # n-gons from a ragged outline can fold: fan from the centre
        cx, cz = sum(p[0] for p in c) / len(c), sum(p[1] for p in c) / len(c)
        bm = bmesh.new(); o = bm.verts.new(W3(cx, y, cz)); vs = [bm.verts.new(W3(x, y, z)) for x, z in c]
        for i in range(len(vs)):
            try: f = bm.faces.new((o, vs[i], vs[(i + 1) % len(vs)]))
            except ValueError: continue
            f.normal_update()
            if f.normal.y < 0: f.normal_flip()
        P.add(bm, sh)


def back_ground():
    P = Prop('BackGround'); rng = random.Random(31)
    LOT, ALLEY = (-27.6, 60.2, 48.55, 70.2), (25.55, 32.45, 6.2, 50.2)
    GR, GR2, DRY, EARTH, WETM = C('teal', .3, 0), C('teal', .22, 0), C('yellow', .24, 0), C('laminate', .3, 0), C('laminate', .18, 0)
    for r in (LOT,):
        for k in range(5):
            a, b = r[0] + (r[1] - r[0]) * k / 5, r[0] + (r[1] - r[0]) * (k + 1) / 5; flat([(a, r[2]), (b, r[2]), (b, r[3]), (a, r[3])], .055, GR, P)
    flat([(ALLEY[0], ALLEY[2]), (ALLEY[1], ALLEY[2]), (ALLEY[1], ALLEY[3]), (ALLEY[0], ALLEY[3])], .06, GR, P)
    def tuft(x, z, h, y=.05, n=2):
        for _ in range(n):
            a = rng.uniform(0, 180); P.add(at(prism_z([(-.1, 0), (.12, 0), (.34, h * .8), (.06, h * .5), (-.02, h), (-.1, h * .45), (-.34, h * .75)], -.004, .004), tuple(W3(x + rng.uniform(-.2, .2), y, z + rng.uniform(-.2, .2))), (rng.uniform(-12, 12), a, 0)), C('teal', rng.choice((.3, .36, .44)), .1))
    for k in range(17): tuft(rng.choice((25.9, 32.1)) + rng.uniform(-.15, .15), 7.5 + k * 2.5 + rng.uniform(-.8, .8), rng.uniform(.6, 1.3))
    for k in range(20):
        e = rng.randrange(3); x, z = (rng.uniform(-26, 59), 69.3) if e == 0 else (rng.uniform(-26, 24), 49.2) if e == 1 else (59.3, rng.uniform(51, 60))
        if not 13 < x < 21 or z > 55: tuft(x, z, rng.uniform(.7, 1.5))
    # edges: a kerb where the forecourt concrete stops at the alley, a threshold at the car wash door
    wbox(P, (7.0, .18, .5), (29, .06, 6.1), C('concrete', .44, .05)); wbox(P, (1.1, .1, 8.0), (32.95, .07, 45), C('concrete', .36, .05)); wbox(P, (.5, .16, 8.0), (60.2, .06, 65), C('concrete', .4, .05))
    return P


def grime(name, rect, holes, origin, seed, lanes, wet, counts, tilev, wallw=1.0):
    """dirt over a 2-stud tile floor: films along the walls, trodden lanes, blotches, drips, lifted and cracked tiles, scraps"""
    P = Prop(name); rng = random.Random(seed); x0, x1, z0, z1 = rect
    FILM, MUD, GLUE, CRK = C('rubber', .2, 0), C('dirt', .36, 0), C('concrete', .22, 0), C('rubber', .08, 0)
    def free(x, z, m=0.0): return x0 + m < x < x1 - m and z0 + m < z < z1 - m and not any(a - m < x < b + m and c - m < z < d + m for a, b, c, d in holes)
    k = 0
    while k < counts[1]:                                                       # tile gone: glue bed, two or three shards still there
        i, j = rng.randrange(int((x1 - x0) / 2)), rng.randrange(int((z1 - z0) / 2)); a, b = origin[0] + i * 2, origin[1] + j * 2
        if not (free(a + 1, b + 1, 1.0)): continue
        k += 1; flat([(a + .04, b + .04), (a + 1.96, b + .04), (a + 1.96, b + 1.96), (a + .04, b + 1.96)], .08, GLUE, P)
        for _ in range(rng.randrange(1, 4)):
            lay(P, blob(rng, a + rng.uniform(.5, 1.5), b + rng.uniform(.5, 1.5), rng.uniform(.25, .6), rng.uniform(.2, .4), 5, .35), (a, a + 2, b, b + 2), .098, C('tile', tilev + rng.uniform(-.05, .08), 0))
    k = 0
    while k < counts[2]:                                                       # cracks across tiles
        x, z, a = rng.uniform(x0 + 2, x1 - 2), rng.uniform(z0 + 2, z1 - 2), rng.uniform(0, math.tau)
        if not free(x, z, 2): continue
        k += 1; px, pz = x, z
        for s_ in range(rng.randrange(3, 6)):
            a += rng.uniform(-.7, .7); L = rng.uniform(.6, 1.3); qx, qz = px + math.cos(a) * L, pz + math.sin(a) * L; w = .035
            lay(P, [(px - math.sin(a) * w, pz + math.cos(a) * w), (qx - math.sin(a) * w * .5, qz + math.cos(a) * w * .5), (qx + math.sin(a) * w * .5, qz - math.cos(a) * w * .5), (px + math.sin(a) * w, pz - math.cos(a) * w)], rect, .1, CRK); px, pz = qx, qz
    k = 0
    while k < counts[3]:                                                       # scraps: chips, receipts, a crushed can
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
        if not free(x, z, .6): continue
        k += 1
        if k % 3 == 0: P.add(at(prism_z([(-.22, -.14), (.2, -.17), (.24, .12), (-.18, .16)], -.005, .005), tuple(W3(x, .09, z)), (87, rng.uniform(0, 180), 0)), C('cream', .6, 0))
        else: lay(P, blob(rng, x, z, rng.uniform(.06, .16), rng.uniform(.05, .12), 4, .3), rect, .1, C('tile', tilev + .06, 0))
    return P


def grime_shop():
    holes = [(-19, -15, 25.5, 36.5), (-9, -1.6, 25.6, 36.4), (-17.6, -.6, 42.6, 47.6), (14, 17, 14.8, 24.2), (23.4, 25, 14, 25), (-.8, 5.6, 45.2, 47.6), (22.4, 25, 40, 48)]
    lanes = [([(0, 9), (1, 18), (3, 24), (9, 31), (15, 40), (17, 47)], 3.2), ([(-24, 20), (-16, 20.5), (-8, 20), (1, 19)], 3.0), ([(-12, 22), (-12, 31), (-12, 40)], 2.4), ([(3, 24), (12, 24.5), (19, 27), (20, 19), (19.5, 12)], 2.2), ([(-12, 40), (0, 41), (10, 40), (15, 40)], 2.4)]
    return grime('GrimeShop', (-24.4, 24.4, 8.6, 47.4), holes, (-24.5, 8.5), 5, lanes, [(-9.5, 41.2, 2.6, 1.1), (12, 12.5, 1.6, 1.2), (-20, 37.5, 1.3, 1.8)], (22, 8, 7, 14), .42)


def grime_diner():
    holes = [(67.4, 80, -18.6, -6), (40, 67.4, -9.8, -6), (44, 66, -14.6, -10.2), (44.6, 49.8, -40, -31.5), (57.4, 62.6, -40, -31.5)]
    lanes = [([(41, -24), (48, -24.5), (58, -23), (70, -27), (79, -30)], 3.4), ([(54, -24), (54, -30), (54, -38)], 2.4), ([(58, -23), (61, -18.5), (66, -16.5), (67, -12)], 2.4), ([(44, -24), (43, -16), (43, -11)], 2.2), ([(70, -27), (71, -34), (68, -38.5)], 2.4)]
    return grime('GrimeDiner', (40.6, 79.4, -39.4, -6.6), holes, (40.5, -39.5), 9, lanes, [(64, -27, 1.5, 1.2), (47, -20, 2.0, 1.0), (75, -22, 1.4, 1.4)], (20, 6, 6, 12), .5)


FLOORS = [(back_ground, 9), (grime_shop, 8), (grime_diner, 8)]
