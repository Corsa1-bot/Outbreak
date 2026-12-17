# Fourth round (user 2026-12-17): Sub-Level B, the hall under the morgue where the run ends at the vault and Map 3 begins.
# "the vault needs to be more wow factor ... the base model is great", "the whole room needs that depth change ... too
# empty", "debris need fixing on floor", "the roof is slightly off -> too far down", "the stairs also need full rework make
# it more post apocalyptic and brutal". Export KIT=F. Takes the place of: the plaster coffers, the oak and terrazzo stair,
# the three rubble heaps, the two long pipes (one ran out through the east wall). The vault door itself stays as it is.
# Kept clear: the middle of the floor (Warden's fight, Map 3's spawn), the vault cutscene's cameras (x -10..1, z 88..118),
# the door's swing (hinge x 10.4, z 119.4; open it fills x 10..18, z 99..120), both ground spawns, the five cell gates.
from bw_dress3 import *
from bw_props_b import rock_pts
from bw_dress_kit import _ring

F, TOP = -46.0, -20.1                                                       # floor; the ceiling slab (it was -22 with beams down to -23.6)
RIB, GIR = -22.0, -22.35                                                    # underside of ribs (the lamps hang on it) and girders
X0, X1, Z0, Z1 = -39.0, 39.0, 49.0, 121.0
HOLE = (-30.0, -18.0, 56.0, 98.0)                                           # the stair's opening in the morgue floor
C1 = 1.2                                                                    # the lining round it
nose = lambda z: F + (98.0 - z) * 2 / 3                                     # the stair's line through its step edges


# user 2026-12-17, on the first picture: "remember the GRIME worn down post apocalyptic feel with darker colours and textures
# baked that we have across map": the palette here is the map's own, two steps darker, steel gone dull, rust brown not orange;
# the worn textures are the LK_ materials (Build/LookLibrary), the dirt is CARDS (Build/LookStains' images, placed below)
_IR, _ST, _BS, _CV, _PT = IR, ST, BS, CV, PT
def ST(b=.5, s=0): return _ST(b * .62, s)
def BS(b=.5, s=0): return _BS(b * .72, s)
def CV(b=.5, s=0): return _CV(b * .62, s)
def PT(b=.5, s=0): return _PT(b * .8, s)
def IR(b=.5, s=0): return _IR(b * .85, s)
def pc(b=.5, s=0): return CN(.06 + b * .62, s)
def RB(b=.3, s=0): return S('brick', base=b * .8 + .02, up=.05, jit=.07, seed=s) # rusted steel: the palette's brown; bw_dress_export makes it Metal in kit F


CARDS = []                                                                  # (image, centre, out, up, w, h, transparency)


def card(a, kind, u, y, d, w, h, tr=.2, lean=0.0):
    """a stain card on a face of this frame, d out from its wall; lean = degrees the face tips back"""
    if kind == 'damp' and len(CARDS) % 2: kind, tr = 'lime', tr + .22         # dark runs vanish on dark concrete: every other one is pale lime
    c = V(*a.pt(u, y, -d)); t = math.radians(lean); out = V(*a.pt(u, y + math.sin(t), -d - math.cos(t))) - c; up = V(*a.pt(u, y + math.cos(t), -d + math.sin(t))) - c
    CARDS.append((kind, tuple(c + out * .035), tuple(out), tuple(up), w, h, tr))


def floor_card(kind, x, z, w, h, yaw=0, tr=.2, y=F + .13):
    t = math.radians(yaw); CARDS.append((kind, (x, y + len(CARDS) % 31 * .003, z), (0, 1, 0), (math.sin(t), 0, math.cos(t)), w, h, tr))


def hx(a, pts, sh): a.add(hull([V(*p) for p in pts]), sh)


def slopebar(a, x0, x1, pts, sh):
    """a convex outline (z, y) swept across x"""
    hx(a, [(x, y, z) for x in (x0, x1) for z, y in pts], sh)


def rebar(a, p, d, L, rng, sh=None, bend=.35, r=.07):
    """a bent bar standing out of broken concrete: p = where it leaves, d = direction"""
    p, d = V(*p), V(*d).normalized(); pts = [p - d * .25]
    for i in range(1, 5):
        pts.append(pts[-1] + d * (L / 4)); d = (d + V(rng.uniform(-bend, bend), rng.uniform(-bend * 1.3, bend * .5), rng.uniform(-bend, bend))).normalized()
    a.t([tuple(q) for q in pts], r, sh or RB(.26), 5)


def down(a, x0, x1, z0, z1, y, sh):
    bm = quad(x1 - x0, z1 - z0, 'y', y, (x0 + x1) / 2, (z0 + z1) / 2); bm.normal_update()
    for f in bm.faces:
        if f.normal.y > 0: f.normal_flip()
    a.add(bm, sh)


def cut(p0, p1, gaps_):
    out = [(p0, p1)]
    for g0, g1 in gaps_:
        out = [q for a, b in out for q in ((a, min(b, g0)), (max(a, g1), b)) if q[1] - q[0] > .3]
    return out


def spall(a, x, y, rx, ry, seed, bars=5):
    """a ragged bite out of cast concrete: pale broken rim, dark rough core, the bars bare in it (no brick: this is cast)"""
    rng = random.Random(seed); n = 26; ph = [rng.uniform(0, 6.28) for _ in range(3)]
    def o(k): return [(x + math.cos(t) * rx * k * q, y + math.sin(t) * ry * k * q) for t in [i * math.tau / n for i in range(n)] for q in [1 + .17 * math.sin(2 * t + ph[0]) + .12 * math.sin(3 * t + ph[1]) + .07 * math.sin(9 * t + ph[2])]]
    _ring(a, o(1.0), o(.84), -.155, -.1, pc(.66, seed)); flat(a, o(.86), -.135, pc(.2, seed))
    for i in range(bars):
        u = (i + .5) / bars * 2 - 1; h = 2 * ry * .78 * math.sqrt(1 - u * u * .8); a.b((.1, h, .1), (x + u * rx * .74, y, -.2), RB(.27), 0, (0, 0, rng.uniform(-4, 4)))
    for i in range(max(0, bars - 2)): a.b((rx * 1.35, .08, .08), (x, y + (i - (bars - 3) / 2) * ry * .5, -.17), RB(.24), 0, (0, 0, rng.uniform(-3, 3)))


def boards(a, u, w, y0, n, seed=0):
    """concrete cast in boards: courses 1.2 high, every second one a little proud"""
    for k in range(n): a.b((w, 1.16, .07 + (k % 2) * .05), (u, y0 + .58 + k * 1.22, -.05), pc(.38 + (k * 7 % 5) * .025, k + seed))


# ------------------------------------------------------------------ the roof
def roof():
    """a ribbed concrete slab on four girders that stand on the pillars, every rib run into a wall; the lining round the stair"""
    P = Prop(N_ + 'SubbRoof'); a = At(P, 0, 0, 0); rng = random.Random(41); hx0, hx1, hz0, hz1 = HOLE; L = C1
    for x0, x1, z0, z1 in ((X0, X1, Z0, hz0 - L), (X0, X1, hz1 + L, Z1), (X0, hx0 - L, hz0 - L, hz1 + L), (hx1 + L, X1, hz0 - L, hz1 + L)): down(a, x0, x1, z0, z1, TOP, pc(.34))
    over = lambda z: [(hx0 - L + .1, hx1 + L - .1)] if hz0 - L < z < hz1 + L else []
    ribs = [54.4, 59.6, 64.8, 75.2, 80.4, 85.6, 90.8, 101.2, 106.4, 111.6, 116.8]
    for z in ribs:
        gone = [(26.4, 34.2)] if z in (54.4, 59.6) else []
        for x0, x1 in cut(X0, X1, over(z) + gone): a.b((x1 - x0, TOP - RIB, 1.3), ((x0 + x1) / 2, (TOP + RIB) / 2, z), pc(.46 + (ribs.index(z) % 3) * .02, int(z)))
        for x, s in ((26.4, 1), (34.2, -1)) if gone else ():                 # the two ribs that came down: broken ends, bars hanging
            hx(a, [(x - s * .05, y, z + q) for y in (RIB, TOP) for q in (-.65, .65)] + [(x + s * rng.uniform(.3, 1.1), y, z + q) for y, q in ((TOP, -.5), (TOP, .55), (-21.2, .1))], pc(.56, int(x)))
            for q in (-.35, 0, .35): rebar(a, (x + s * .2, RIB + .35 + abs(q), z + q), (s, -.35, 0), rng.uniform(1.6, 3.0), rng)
    for k in range(9): a.b((.09, .05, 4.1), (27.2 + k * .8, TOP - .05, 57.0), RB(.24), 0, (0, rng.uniform(-2, 2), 0))          # the mat of bars bare over the fall
    for z in (70.0, 96.0):
        for x0, x1 in cut(X0, X1, over(z)): a.b((x1 - x0, TOP - GIR, 2.6), ((x0 + x1) / 2, (TOP + GIR) / 2, z), pc(.5))
    for x in (-12.0, 12.0): a.b((2.6, TOP - GIR + .04, Z1 - Z0), (x, (TOP + GIR - .04) / 2, (Z0 + Z1) / 2), pc(.52))
    for s in (-1, 1): a.b((.9, 2.5, Z1 - Z0), (s * (X1 - .45), TOP - 1.25, 85), pc(.42)); a.b((X1 - X0, 2.5, .9), (0, TOP - 1.25, 85 + s * (36 - .45)), pc(.42))   # the wall head
    y0, y1 = -22.75, -18.98; h, y = y1 - y0, (y0 + y1) / 2                                                                  # the lining, a steel angle on its lip
    for x, s in ((hx0, -1), (hx1, 1)):
        a.b((L, h, hz1 - hz0 + 2 * L), (x + s * L / 2, y, 77), pc(.48))
        a.b((.16, .5, hz1 - hz0 - .2), (x - s * .02, y0 + .22, 77), RB(.32)); a.b((.5, .12, hz1 - hz0 - .2), (x + s * .2, y0 - .04, 77), RB(.32))
    for z, s in ((hz0, -1), (hz1, 1)): a.b((hx1 - hx0, h, L), (-24, y, z + s * L / 2), pc(.47))
    a.b((11.9, .5, .16), (-24, y0 + .22, hz1 - .02), RB(.32))
    for x, yaw, spots in ((hx1 - .01, 90, ((-71.0, 2.6, 1.35), (-88.5, 1.9, 1.1))), (hx0 + .01, -90, ((79.0, 3.0, 1.3), (92.0, 1.5, 1.0)))):      # seen going down: the lining cast in boards, bitten to the bars
        w = At(P, x, 0, 0, yaw)
        for u, rx, ry in spots: spall(w, u, -20.9, rx, ry, int(abs(u)), 7)
        for yy in (-21.55, -20.3): w.b((41.6, .1, .05), (-77 if yaw > 0 else 77, yy, -.03), pc(.3))
    return P


# ------------------------------------------------------------------ the stair
def stair():
    """cast-concrete flight: worn steps under steel noses, solid cheek walls with a pipe rail, one bitten through to the bars;
    the body under it stands on thick fins with service bays between them"""
    P = Prop(N_ + 'SubbStair'); a = At(P, 0, 0, 0); rng = random.Random(7); x0, x1 = HOLE[0], HOLE[1]; dy = 2 / 3
    for k in range(42):
        z, y = 98.0 - k, F + (k + 1) * dy; u = x0
        a.b((12.0, dy, .74), (-24, y - dy / 2, z - .63), pc(.5 + (k % 2) * .03, k))
        while u < x1 - .05:                                                 # the front edge in lengths, some broken off
            w = min(rng.uniform(2.2, 4.6), x1 - u); w = x1 - u if x1 - u - w < 1 else w; c = u + w / 2
            if rng.random() < .34 and 1 < k < 41:
                m = 5; pts = [(u + w * i / m, rng.uniform(.0, .24), rng.uniform(.26, .62)) for i in range(m + 1)]
                hx(a, [(p, y - dy, z - f) for p, f, _ in pts] + [(p, y - d, z - .22) for p, _, d in pts] + [(p, y - dy, z - .27) for p, _, d in pts], pc(.64, k))
                if w > 2.4: a.b((w - .3, .09, .09), (c, y - .3, z - .13), RB(.26), 0, (0, rng.uniform(-3, 3), rng.uniform(-2, 2)))
            else:
                a.b((w, dy, .27), (c, y - dy / 2, z - .135), pc(.52 + (k % 2) * .03, k + 3))
                a.b((w - .06, .07, .17), (c, y + .012, z - .075), (RB(.2) if rng.random() < .35 else ST(.2 + rng.uniform(-.05, .04)))); a.b((w - .06, .2, .05), (c, y - .09, z + .012), ST(.24))
            u += w
    slopebar(a, x0 + .05, x1 - .05, [(98, F), (56, -18.1), (56, F)], pc(.4))                                                # the body
    n = lambda z, o: nose(z) + o; hi = -22.6
    for s, xc in ((1, x1), (-1, x0)):                                       # cheek walls: out over the body, up into the lining
        xo = xc + s * 1.1; lo = [(98.4, F), (98.4, F + 2.7), (98.0, n(98.0, 2.7)), (84.4, n(84.4, 2.7)), (84.4, n(84.4, -1.9)), (95.15, F)]
        if s > 0:                                                           # the open side is bitten through
            slopebar(a, xc, xo, [(66.95, hi), (60.05, hi), (80.6, n(80.6, -1.9)), (80.6, n(80.6, 2.7))], pc(.56)); slopebar(a, xc, xo, lo, pc(.56))
            slopebar(a, xc, xo, [(80.6, n(80.6, -1.9)), (84.4, n(84.4, -1.9)), (84.4, n(84.4, .3)), (82.9, n(82.9, -.5)), (81.6, n(81.6, .2)), (80.6, n(80.6, .9))], pc(.66))
            for q in (.28, .55, .84): a.t([(xc + q, n(80.4, 1.3 + q * .6), 80.4), (xc + q + rng.uniform(-.1, .5), n(81.8, 1.1 + q * .6), 81.8), (xc + q + rng.uniform(-.1, .6), n(83.2, 1.0 + q * .7), 83.2), (xc + q, n(84.7, 1.3 + q * .6), 84.7)], .075, RB(.26), 5)
            for z, d in ((80.7, 1), (84.3, -1)): [rebar(a, (xc + q, n(z, o), z), (.2, .1, d), 1.2, rng) for q, o in ((.3, 2.3), (.8, 2.0))]
        else: slopebar(a, xc, xo, [(66.95, hi), (60.05, hi), lo[5], lo[0], lo[1], lo[2]], pc(.54))
        for za, zb in ((96.6, 84.9), (80.1, 68.2)) if s > 0 else ((96.6, 68.2),):                                          # coping, pipe rail on welded posts
            slopebar(a, xc - s * .12, xc + s * 1.28, [(za, n(za, 2.66)), (zb, n(zb, 2.66)), (zb, n(zb, 2.98)), (za, n(za, 2.98))], pc(.64)); m = max(2, round(abs(za - zb) / 4.6))
            for i in range(m + 1): z = za + (zb - za) * (i + .04) / (m + .08); a.b((.5, .1, .6), (xc + s * .55, n(z, 3.02), z), ST(.36), 0, (33.7, 0, 0)); a.b((.16, 1.0, .16), (xc + s * .55, n(z, 3.45), z), ST(.4))
        if s > 0:
            a.t([(xc + .55, n(96.8, 3.95), 96.8), (xc + .55, n(86.5, 3.95), 86.5), (xc + .75, n(84.2, 3.6), 84.2), (xc + 1.5, n(82.4, 2.7), 82.4), (xc + 1.9, n(81.4, 1.5), 81.4)], .17, ST(.44), 8)
            a.t([(xc + .55, n(80.6, 3.95), 80.6), (xc + .55, n(68.0, 3.95), 68.0)], .17, ST(.44), 8)
        else: a.t([(xc - .55, n(96.8, 3.95), 96.8), (xc - .55, n(68.0, 3.95), 68.0)], .17, ST(.44), 8)
        xm = xc + s * .55; a.b((2.5, .9, 3.2), (xm, F + .45, 99.4), pc(.42), .06); a.b((2.1, 4.3, 2.8), (xm, F + 3.05, 99.4), pc(.56), .1); a.b((2.5, .5, 3.2), (xm, F + 5.4, 99.4), pc(.62), .08)     # the foot blocks
        a.b((2.2, .5, 2.9), (xm, F + 1.7, 99.4), RB(.34)); bolts(a, [(xm - .7 + i * .7, F + 1.7, 100.86) for i in range(3)], ST(.5), .1, .08, (90, 0, 0))
    for s, xc, fins in ((1, x1, (60.5, 67.0, 73.5, 80.0, 86.5)), (-1, x0, (73.5, 80.0, 86.5))):                              # the side: fins under the cheek
        for z in fins: t = min(nose(z - .8) - 1.2, -22.7); hx(a, [(xc + s * d, y, z + q) for y, d0 in ((F, 2.0), (F + 5.5, 1.1), (t, 1.02)) for d in (0, d0) for q in (-.8, .8)], pc(.5, int(z)))
        y = F + .95; k = 0
        while y < -23.4:                                                    # cast in boards behind them, up to the cheek's underside
            z1 = min(96.0, 98 - (y + 1.0 - F + 1.2) * 1.5); z0 = 56.0
            if z1 - z0 > 2: a.b((.08 + (k % 2) * .05, 1.16, z1 - z0), (xc + s * .05, y + .58, (z0 + z1) / 2), pc(.38 + (k * 7 % 5) * .025, k))
            y += 1.22; k += 1
        a.b((.5, .95, 38.0), (xc + s * .25, F + .475, 75.0), pc(.36))
    bay = lambda z: At(P, x1 + .14, F, z, -90)                              # the bays, facing east
    b = bay(63.75); b.b((4.2, 8.6, .3), (0, 4.75, -.15), IR(.34)); b.b((3.5, 7.9, .2), (0, 4.55, -.36), ST(.34)); [b.b((3.1, .14, .1), (0, y, -.5), ST(.28)) for y in (1.6, 4.5, 7.6)]; b.c(.16, 1.4, (1.2, 4.0, -.62), ST(.5), 8)
    for y in (2.2, 7.0): b.c(.2, .7, (-1.85, y, -.5), IR(.42), 8)
    b = bay(70.25)                                                          # risers and a hand-wheel
    for i, (u, r) in enumerate(((-1.4, .42), (-.2, .3), (.75, .3), (1.6, .2))):
        b.c(r, 18.6 - i * .4, (u, .9, -.62), (ST(.42), RB(.34), PT(.36), IR(.4))[i], 10); [b.b((r * 2 + .5, .3, .7), (u, y, -.35), IR(.34)) for y in (4.0 + i * .2, 10.5, 16.0)]; b.c(r + .14, .3, (u, 7.2 + i * .7, -.62), IR(.46), 10)
    wheel(b, -.2, 5.4, -1.02, .75, RB(.4))
    b = bay(76.75); b.b((4.4, 4.2, .3), (0, 7.2, -.15), IR(.3)); b.b((3.7, 3.5, .06), (0, 7.2, -.31), IR(.06)); [b.b((3.7, .1, .5), (0, 5.6 + i * .42, -.42), ST(.36), 0, (-32, 0, 0)) for i in range(9)]
    b = bay(83.25); spall(b, 0, 5.2, 1.9, 2.5, 12)
    k_ = At(P, x1 + 1.1, F, 0, -90)                                         # the cheek's outer face
    for z, k, cw, ch, tr in ((95.0, 'mould', 3.2, 2.8, .1), (90.5, 'damp', 4.6, 3.3, .05), (87.0, 'rust', 2.2, 3.1, .15), (77.2, 'damp', 3.6, 3.3, .05), (72.0, 'damp', 3.0, 3.0, .1)):
        u = z if abs(k_.pt(1, 0, 0)[2] - 1) < .01 else -z; card(k_, k, u, (98 - z) * 2 / 3 + .55, .0, cw * .8, ch * .85, tr)
    for z, y, k, cw, ch, tr in ((70.25, 13.5, 'damp', 4.6, 6, .1), (76.75, 2.8, 'damp', 4.0, 3.6, .05), (83.25, 1.9, 'mould', 4.4, 1.8, .1)): card(bay(z), k, 0, y, .02, cw, ch, tr)
    q = At(P, -24, F, 56, 0); boards(q, 0, 11.9, 1.0, 17)                    # the back of the flight, towards the south wall
    for i in (-1, 0, 1): q.b((1.4, 22.8, .9), (i * 5.2, 11.4, -.45), pc(.48))
    return P


def parapet():
    """round the opening upstairs: a thick concrete parapet under a steel channel, a corner knocked off, one pipe rail over it"""
    P = Prop(N_ + 'SubbParapet'); a = At(P, 0, 0, 0); rng = random.Random(3); B = -18.0; h = 2.7; x = -17.84
    for (cx, cz, w, d) in ((x, 72.6, 1.0, 14.44), (x, 91.1, 1.0, 14.36), (-24.1, 98.16, 11.6, 1.0)):
        a.b((w, h, d), (cx, B + h / 2, cz), pc(.56)); a.b((w + (.3 if w < 2 else -.05), .7, d + (.3 if d < 2 else -.05)), (cx, B + .35, cz), pc(.44)); a.b((w + .16 * (w < 2), .22, d + .16 * (d < 2)), (cx, B + h + .1, cz), ST(.36))
    hx(a, [(x + e * .47, B, z) for e in (-1, 1) for z in (79.7, 84.0)] + [(x + e * .47, B + t, z) for e in (-1, 1) for z, t in ((79.7, 2.1), (80.8, 1.5), (82.6, 1.2), (84.0, 1.9))], pc(.66))
    for q, o in ((-.3, 2.2), (.02, 1.95), (.3, 2.3)): a.t([(x + q, B + o, 79.6), (x + q + rng.uniform(-.1, .2), B + o - .1, 81.2), (x + q + rng.uniform(-.2, .2), B + o + .1, 82.7), (x + q, B + o, 84.1)], .07, RB(.27), 5)
    for cx, cz in ((x, 64.6), (x - .82, 98.16), (-30.1, 98.16)): a.b((1.7, 4.1, 1.7), (cx, B + 2.05, cz), pc(.6), .1); a.b((2.06, .74, 2.06), (cx, B + .37, cz), pc(.46), .06); a.b((1.9, .3, 1.9), (cx, B + 4.2, cz), ST(.38))
    for pts in ([(x, B + 3.6, 65.2), (x, B + 3.6, 97.5)], [(-18.5, B + 3.6, 98.16), (-29.4, B + 3.6, 98.16)]): a.t(pts, .16, ST(.46), 8)
    for z in (70, 75.5, 79.2, 84.6, 91): a.b((.16, .9, .16), (x, B + 3.2, z), ST(.4))
    for u in (-21.5, -26.5): a.b((.16, .9, .16), (u, B + 3.2, 98.16), ST(.4))
    return P


# ------------------------------------------------------------------ the walls
def fin(w, u, half, foot, seed):
    """a battered wall fin, floor to roof, on its foot block"""
    hx(w, [(u + e * half, y, -d) for e in (-1, 1) for y, d0 in ((0, foot), (4.5, 1.9), (24.0, 1.5)) for d in (0, d0)], pc(.54, seed))
    w.b((half * 2 + .4, 1.1, foot + .4), (u, .55, -(foot + .4) / 2), pc(.4), .06)
    q = random.Random(seed * 7 + 1); L = 1.18; f = lambda y: 1.9 - (y - 4.5) * .4 / 19.5
    y = q.uniform(19.5, 20.5); card(w, 'damp', u, y, f(y), half * 1.9, q.uniform(5, 6.5), q.uniform(.05, .2), L)
    y = q.uniform(10.2, 11.3); card(w, q.choice(('rust', 'damp', 'damp')), u, y, f(y), half * q.uniform(1.2, 1.8), q.uniform(2.6, 4.4), q.uniform(.05, .25), L)
    card(w, 'mould', u, 6.2, f(6.2), half * 1.9, 3.0, q.uniform(.1, .3), L)


def walls():
    """deep portals round the cell gates: battered fins to the roof, a cast hood, vents above; mains along the east side"""
    P = Prop(N_ + 'SubbWalls'); rng = random.Random(19)
    for side, gates in (('E', (64, 84, 104)), ('W', (84, 104))):
        w = W(P, 'subb', side)
        for z in gates:
            c = w.u(z)
            for s in (-1, 1): u = w.u(z + s * 6.45); fin(w, u, .95, 2.5, int(z + s)); w.b((2.04, .4, 1.98), (u, 13.9, -.99), RB(.3))
            w.b((11.2, 1.9, 1.5), (c, 13.4, -.75), pc(.58)); w.b((11.2, .5, 2.0), (c, 14.5, -1.0), pc(.64)); bolts(w, [(c + i * 1.9, 13.4, -1.52) for i in range(-2, 3)], ST(.46), .14, .1)
            boards(w, c, 11.0, 14.8, 7)                                     # boards up to the roof, a vent in them
            w.b((4.6, 2.5, .34), (c, 18.9, -.2), IR(.32)); w.b((3.9, 1.8, .04), (c, 18.9, -.39), IR(.06)); [w.b((3.9, .08, .4), (c, 18.2 + i * .36, -.44), ST(.36), 0, (-30, 0, 0)) for i in range(5)]
            z == 84 or card(w, 'rust', c + (.5 if z > 84 else -.7), 16.7 if z > 84 else 16.4, .13, 3.0 if z > 84 else 2.1, 2.2 if z > 84 else 3.0, .1); card(w, 'soot', c, 21.4, .13, 6.5, 3.4, .15); card(w, 'damp', c - 3.2, 13.3, 1.5, 2.6, 1.8, .1); card(w, 'damp', c + 3.5, 13.35, 1.5, 2.2, 1.7, .25)
    e = W(P, 'subb', 'E')                                                   # between the portals
    for z in (74.0, 94.0): boards(e, e.u(z), 5.0, 1.0, 18, 2)
    card(e, 'damp', e.u(94.0) + .4, 16.5, .13, 4.4, 5.5, .05); card(e, 'mould', e.u(94.0), 9.6, .13, 4.6, 3.0, .15); card(e, 'damp', e.u(74.0) + 2.0, 15.0, .13, 1.6, 6.0, .1)
    u = e.u(74.0)
    for i, (d, r, sh) in enumerate(((-1.3, .5, RB(.36)), (0, .36, ST(.42)), (1.1, .36, PT(.36)))):
        e.c(r, 21.8, (u + d, 0, -.75), sh, 12); [e.b((2 * r + .5, .34, .85), (u + d, y + i * .3, -.42), IR(.34)) for y in (3.2, 9.6, 16.4)]; e.c(r + .2, .4, (u + d, 0, -.75), IR(.4), 12); e.c(r + .16, .34, (u + d, 12.4 - i * 1.2, -.75), IR(.44), 12)
    wheel(e, u - 1.3, 5.4, -1.3, .95, RB(.42)); dial(e, u + .55, 7.4, -1.15, .5, rng)
    u = e.u(94.0); e.b((4.4, 7.2, 1.4), (u, 3.9, -.75), PT(.34), .05)        # steel lockers, one door hanging open
    for i in range(3):
        x = u - 1.45 + i * 1.45
        if i == 1: e.b((1.2, 6.5, .06), (x, 3.95, -1.46), IR(.07)); e.b((.08, 6.5, 1.25), (x + .62, 3.9, -2.05), PT(.42), 0, (0, 12, 0)); e.b((1.2, .08, .5), (x, 5.8, -1.3), PT(.3))
        else: e.b((1.32, 6.6, .1), (x, 3.95, -1.5), PT(.42)); [e.b((.8, .07, .05), (x, 6.2 + j * .22, -1.57), PT(.2)) for j in range(4)]; e.b((.14, .5, .12), (x + .45, 3.9, -1.6), ST(.55))
    e.hold('Lockers', u - 2.3, u + 2.3, 7.6, 1.6)
    for y, r, sh in ((20.6, .8, ST(.4)), (18.9, .34, RB(.36))):                 # two mains down the whole east side, into both end walls
        e.t([(e.u(Z0 + .2), y, -2.9), (e.u(Z1 - .2), y, -2.9)], r, sh, 14)
        for z, f, t in [(q, .4, .5) for q in (Z0 + .35, Z1 - .35)] + [(q, .18, .3) for q in (61.5, 72.0, 82.0, 92.0, 101.0, 112.0)]: e.add(at(cyl(r + f, t, 14), (e.u(z), y, -2.9), (0, 0, 90)), IR(.4), True)
    for z in (57.55, 70.45, 77.55, 90.45, 97.55, 110.45):                   # on brackets off the fins
        u = e.u(z); e.b((.5, .4, 3.4), (u, 18.35, -1.8), RB(.3)); e.b((.5, 3.2, .24), (u, 19.7, -3.82), RB(.3)); hx(e, [(u + q, y, d) for q in (-.12, .12) for y, d in ((18.2, -1.4), (18.2, -3.3), (16.2, -1.4))], RB(.28))
    w = W(P, 'subb', 'W')                                                   # the bare stretches of the old walls
    for z, y, k, cw, ch, tr in ((53.5, 19.5, 'damp', 6, 7.5, .05), (60.5, 4.2, 'mould', 7, 4.5, .1), (67.0, 18.5, 'damp', 7, 8, .1), (72.5, 6.0, 'fade', 6.5, 5.5, .2), (94.0, 18.5, 'damp', 5, 8, .05), (94.2, 4.0, 'mould', 5.4, 4, .1), (116.0, 17.0, 'damp', 6, 8, .1), (115.5, 4.4, 'mould', 6, 4.4, .2)): card(w, k, w.u(z), y, .0, cw, ch, tr)
    for z, y, k, cw, ch, tr in ((52.8, 13.5, 'damp', 5.5, 8, .05), (115.5, 15.0, 'damp', 6.5, 8, .1), (116.2, 4.5, 'mould', 6, 4.5, .1)): card(e, k, e.u(z), y, .0, cw, ch, tr)
    s = W(P, 'subb', 'S'); u = s.u(4.0)
    for x, y, k, cw, ch, tr in ((-35.0, 17.5, 'damp', 6, 8, .05), (-34.0, 4.0, 'mould', 7, 4.5, .1), (-9.4, 18.0, 'damp', 7.5, 7.5, .05), (-9.6, 5.0, 'mould', 8, 5, .1), (17.6, 18.0, 'damp', 7.5, 7, .1), (34.5, 17.5, 'damp', 5.5, 8, .05), (27.5, 8.5, 'fade', 7, 5, .2)): card(s, k, s.u(x), y, .13 if -14 < x < 15 else .0, cw, ch, tr)
    for x, y, k, cw, ch, tr in ((4.0, 19.6, 'soot', 11, 6, .05), (4.6, 4.0, 'rust', 6, 5.0, .05), (9.6, 13.5, 'damp', 4, 6, .15)): card(s, k, s.u(x), y, .15, cw, ch, tr)
    u = s.u(4.0); boards(s, s.u(.5), 30.0, .4, 19, 4)  # the south wall: the blast fan between two fins
    for x in (-14.6, -4.2, 12.2, 22.4): fin(s, s.u(x), 1.0, 2.6, int(x))
    s.add(at(lathe([(6.2, 0), (6.2, .6), (5.3, 1.6), (4.7, 1.6), (4.5, .3)], 32), (u, 12.0, 0), FWD), pc(.6), True); s.add(at(cyl(4.7, .1, 32), (u, 12.0, -.2), FWD), IR(.05))
    for k in range(6): t = k * math.tau / 6; s.b((1.7, 3.7, .12), (u + math.sin(t) * 2.4, 12.0 + math.cos(t) * 2.4, -.75), ST(.36), 0, (0, 26, -math.degrees(t)))
    s.add(at(lathe([(1.0, 0), (1.0, .7), (.6, 1.1), (0, 1.15)], 16), (u, 12.0, -.4), FWD), IR(.4), True)
    for r in (4.3, 3.0, 1.7): s.add(at(ring_tube(V(0, 0, 0), r, .07, 28, 5), (u, 12.0, -1.5), (90, 0, 0)), ST(.46), True)
    for k in range(4): s.b((9.2, .16, .12), (u, 12.0, -1.56), ST(.46), 0, (0, 0, k * 45 + 10))
    bolts(s, [(u + math.cos(t) * 5.75, 12.0 + math.sin(t) * 5.75, -1.1) for t in [i * math.tau / 16 for i in range(16)]], ST(.5), .17, .16)
    return P


# ------------------------------------------------------------------ the vault wall
def vault():
    """what the door sits in: two battered buttresses, a cast lintel, five hydraulic clamps on the ring, the floor it swings over"""
    P = Prop(N_ + 'SubbPortal'); n = W(P, 'subb', 'N'); cy_ = 11.0
    for s in (-1, 1):
        hx(n, [(s * u, y, -d) for u in (15.3, 20.3) for y, d0 in ((0, 5.4), (6, 4.5), (25.8, 3.2)) for d in (0, d0)], pc(.6, 3 + s))
        n.b((5.8, 1.5, 6.2), (s * 17.8, .75, -3.1), pc(.46), .1); n.b((5.4, .5, 5.8), (s * 17.8, 1.75, -2.9), pc(.54), .06)
        hx(n, [(s * u, y, -d) for u in (20.2, 24.4) for y, t in ((0, 3.4), (13.0, 1.4)) for d in (0, t)] + [(s * 20.2, 19.0, 0), (s * 20.2, 19.0, -1.0), (s * 24.4, 14.5, 0)], pc(.5, 8 + s))                  # a lower step outside
        for y, d in ((4.4, 4.8), (10.2, 4.3), (16.0, 3.9), (21.6, 3.55)):    # riveted straps round the buttress
            n.b((5.3, .9, .2), (s * 17.8, y, -d), RB(.36)); n.b((.2, .9, d), (s * 15.22, y, -d / 2), RB(.34)); n.b((.2, .9, d), (s * 20.38, y, -d / 2), RB(.34)); bolts(n, [(s * 17.8 + i * 1.1, y, -d - .1) for i in range(-2, 3)], ST(.48), .16, .12)
        hx(n, [(s * u, y, -d) for u, y in ((15.36, 24.2), (15.36, 17.6), (8.6, 24.2)) for d in (0, 2.3)], pc(.5)); hx(n, [(s * u, y, -d) for u, y in ((15.27, 23.9), (15.27, 19.6), (10.8, 23.9)) for d in (2.2, 2.9)], RB(.32))   # corner plates
        bolts(n, [(s * 14.6, 20.8, -2.92), (s * 14.6, 23.2, -2.92), (s * 12.1, 23.3, -2.92)], ST(.5), .18, .14)
        g = lambda y: 4.5 - (y - 6) * 1.3 / 19.8
        for y, k, cw, ch, tr in (((19.2, 'rust', 3.4, 4.4, .05), (13.9, 'soot', 4.6, 4.0, .1), (8.0, 'damp', 4.4, 3.8, .05)) if s < 0 else ((18.9, 'damp', 4.4, 4.2, .0), (13.9, 'soot', 4.4, 3.6, .1), (9.6, 'rust', 2.6, 2.6, .1))): card(n, k, s * 17.8 + s * .2, y, g(y), cw, ch, tr, 3.76)
        card(n, 'mould', s * 17.8, 3.9, 5.4 - 3.9 * .15, 4.7, 2.6, .1, 8.5)
        card(n, 'damp', s * 29.0, 18.8, .0, 8, 9, .05)
    for x, k, cw in ((-11, 'damp', 4.5), (-3.2, 'rust', 5), (5.5, 'damp', 5), (12.5, 'damp', 4)): card(n, k, x, 25.1, 4.6, cw, 1.6, .1)
    n.b((31.0, 1.75, 4.6), (0, 25.05, -2.3), pc(.62)); n.b((31.0, .34, 4.9), (0, 24.3, -2.45), RB(.34)); n.b((31.0, .2, .7), (0, 25.95, -4.75), pc(.5))
    for i in range(-7, 8): n.b((.26, 1.5, .5), (i * 2.0, 25.1, -4.75), RB(.3))
    ends = []                                                               # the clamps: jaw on the ring, rod, cylinder, bracket; hoses between them
    for deg in (36, -34, 144, 180, 214):
        t = math.radians(deg); c, s_ = math.cos(t), math.sin(t); R0 = lambda r, o=0.0: (c * r - s_ * o, cy_ + s_ * r + c * o); rot = (0, 0, deg); z = -2.0
        x, y = R0(12.5); n.b((1.5, 2.4, 2.9), (x, y, -1.6), RB(.38), .1, rot); x, y = R0(11.75); n.b((.5, 1.9, .9), (x, y, -2.75), ST(.5), 0, rot)
        x, y = R0(13.1); n.add(at(cyl(.36, 1.3, 12), (x, y, z), (0, 0, deg - 90)), ST(.72), True); x, y = R0(14.1); n.add(at(cyl(.82, 2.6, 16), (x, y, z), (0, 0, deg - 90)), PT(.4), True)
        for r in (14.05, 16.5): x, y = R0(r); n.add(at(cyl(.98, .36, 16), (x, y, z), (0, 0, deg - 90)), IR(.42), True)
        x, y = R0(15.4); n.b((.8, 2.4, 2.2), (x, y, -1.1), IR(.36), 0, rot); ends.append(R0(15.0, 1.0))
    for p, q in ((0, 1), (2, 3), (3, 4)): (x, y), (x2, y2) = ends[p], ends[q]; n.t([(x, y, -2.6), ((x + x2) / 2, (y + y2) / 2, -3.1), (x2, y2, -2.6)], .13, IR(.2), 6)
    for i in range(7):                                                      # chequer plate in front of the sill
        n.b((3.9, .1, 4.4), (-12.0 + i * 4.0, .1, -6.4), ST(.38 + (i % 2) * .03)); [n.b((.34, .03, .08), (-13.4 + i * 4.0 + (j % 4) * .93, .16, -5.0 - (j // 4) * .9), ST(.5), 0, (0, 45 if (j + j // 4) % 2 else -45, 0)) for j in range(16)]
    for r, w, sh, y in ((20.6, .5, ST(.5), .17), (20.6, 1.5, IR(.2), .13), (12.5, .3, ST(.48), .16)):                        # the rails the door's foot runs on
        pts = [(10.4 - math.cos(t) * r, 1.6 + math.sin(t) * r) for t in [math.radians(14 + i * 4) for i in range(23)]]
        for (x, d), (x2, d2) in zip(pts, pts[1:]): L = math.hypot(x2 - x, d2 - d); n.b((L + .05, .06, w), ((x + x2) / 2, y, -(d + d2) / 2), sh, 0, (0, math.degrees(math.atan2(d2 - d, x2 - x)), 0))
    o = At(P, 0, F, 0)                                                      # two drains that lead the eye to the door
    for x in (-8.2, 8.2):
        o.b((1.5, .05, 40.0), (x, .1, 72.0), IR(.03)); [o.b((.16, .1, 40.0), (x + e * .8, .12, 72.0), ST(.3)) for e in (-1, 1)]; [o.b((.1, .1, 40.0), (x + e * .26, .125, 72.0), ST(.26)) for e in (-1, 1)]
        for i in range(88): o.b((1.42, .07, .2), (x, .145, 52.3 + i * .45), ST(.24 + (i % 5) * .03))
    for s in (-1, 1):                                                       # caged warning lamps (the lit lens: lenses())
        x, y, d = s * 17.8, 13.1, 4.1; n.b((1.5, 1.9, .5), (x, y, -d), IR(.34), .05); n.c(.62, .3, (x, y, -d - .2), IR(.4), 14, FWD)
        for k in range(3): t = k * math.pi / 3; n.t([(x + math.cos(t) * g, y + math.sin(t) * g, -d - h) for g, h in ((.58, .4), (.42, 1.1), (0, 1.25), (-.42, 1.1), (-.58, .4))], .05, ST(.5), 5)
    for nm, u0, u1, h, d in (('ButtL', -20.7, -14.9, 25, 5.6), ('ButtR', 14.9, 20.7, 25, 5.6), ('StepL', -24.4, -20.7, 15, 3.2), ('StepR', 20.7, 24.4, 15, 3.2)): n.hold(nm, u0, u1, h, d)
    return P


def lenses():
    """the two warning lamps' glass and the light that leaks round the door (Neon, set by Build/BlackwellDress)"""
    P = Prop(N_ + 'SubbGlow'); n = W(P, 'subb', 'N')
    for s in (-1, 1): n.add(at(lathe([(.4, 0), (.42, .3), (.3, .55), (0, .66)], 12), (s * 17.8, 13.1, -4.6), FWD), BS(.9), True)
    for a0, a1 in ((8, 62), (70, 133), (146, 171), (186, 208), (221, 262), (279, 318), (330, 350)):                          # leaks between the clamps, never one clean ring
        m = max(2, round((a1 - a0) / 7)); q = [math.radians(a0 + (a1 - a0) * i / m) for i in range(m + 1)]; w = [.05 + .27 * math.sin(math.pi * i / m) for i in range(m + 1)]
        for i in range(m): flat(n, [(math.cos(q[k]) * r, 11 + math.sin(q[k]) * r) for k, r in ((i, 10.03), (i + 1, 10.03), (i + 1, 10.03 + w[i + 1]), (i, 10.03 + w[i]))], -.2, GL(.9))
    return P


def items():
    """the control stand left of the vault, the pressure vessels that work the clamps right of it, bunks by the south wall"""
    P = Prop(N_ + 'SubbItems'); n = W(P, 'subb', 'N'); rng = random.Random(31); c = -31.0
    n.b((9.6, 1.0, 1.4), (c, .5, -.75), pc(.42)); n.b((9.4, 10.2, .9), (c, 6.1, -.5), PT(.34), .06); n.b((9.8, .5, 1.3), (c, 11.4, -.65), PT(.26), .05); n.b((8.6, 4.6, .12), (c, 8.5, -1.0), ST(.3))
    for i in range(5): dial(n, c - 3.5 + i * 1.75, 9.6, -1.06, .66, rng)
    for i in range(7): x = c - 3.6 + i * 1.2; n.b((.5, 1.3, .12), (x, 7.4, -1.1), IR(.12)); n.b((.16, .95, .2), (x, 7.4 + (.25 if i % 3 else -.3), -1.22), BS(.5)); n.c(.15, .12, (x, 8.35, -1.06), (BS(.8) if i in (1, 4) else IR(.2)), 8, FWD)
    for s in (-1, 1): n.b((4.2, 4.4, .12), (c + s * 2.25, 3.7, -1.0), PT(.4)); [n.b((3.2, .09, .06), (c + s * 2.25, 2.4 + j * .3, -1.08), PT(.2)) for j in range(5)]; n.b((.2, .7, .14), (c + s * .5, 4.2, -1.1), ST(.55))
    n.hold('Board', c - 4.9, c + 4.9, 11.6, 1.5)
    z = -5.6; hx(n, [(c + e * 4.2, y, z + d) for e in (-1, 1) for y, d in ((.4, -1.2), (.4, 1.2), (3.0, -1.5), (4.1, 1.2), (3.0, 1.2))], PT(.36)); n.b((8.0, .5, 2.2), (c, .25, z), IR(.2))        # the desk
    sl = At(P, c, F + 3.62, Z1 + z - .15, 0); tilt = math.atan2(1.1, 2.7)
    def on(x, d, h, size, sh, r=0): sl.b(size, (x, d * math.sin(tilt) + h, d * math.cos(tilt)), sh, 0, (-math.degrees(tilt), r, 0))
    on(0, 0, .06, (8.0, .08, 2.6), ST(.36)); on(-2.2, -.6, .16, (1.9, .12, .8), CV(.7), 8)
    for i in range(6): on(-3.4 + i * .55, .5, .2, (.34, .18, .34), (BS(.7) if i == 2 else IR(.16 + .06 * (i % 3))))
    for i in range(4): on(.6 + i * .75, -.1, .35, (.12, .6, .12), ST(.6)); on(.6 + i * .75, -.1, .68, (.2, .2, .2), IR(.14))
    n.hold('Desk', c - 4.3, c + 4.3, 4.2, 7.2, 4.1)
    st = At(P, c + 1.6, F, 111.0, 25); st.b((1.8, .2, 1.9), (0, .12, 0), CV(.34), .05); st.b((1.8, 1.7, .2), (0, 1.05, 1.0), CV(.3), .05); [st.b((.13, .13, 1.7), (e * .75, y, 1.9), ST(.44)) for e in (-1, 1) for y in (.35, 1.75)]     # the chair, on its back
    for k, x in enumerate((27.0, 31.0, 35.0)):                              # pressure vessels
        zc = -2.6; n.b((3.9, .9, 4.0), (x, .45, zc), pc(.44), .05); n.add(at(lathe([(1.2, .9), (1.55, 1.1), (1.55, 11.8), (1.35, 12.7), (.75, 13.3), (0, 13.45)], 20), (x, 0, zc)), PT(.38 + k * .03), True)
        for y in (2.4, 6.6, 10.8): n.add(at(lathe([(1.5, 0), (1.66, 0), (1.66, .45), (1.5, .45)], 20), (x, y, zc)), RB(.34), True); n.b((.8, .45, 1.4), (x, y + .22, zc + 1.9), IR(.36))
        dial(n, x, 5.2, zc - 1.62, .5, rng); n.c(.3, 1.2, (x, 13.3, zc), IR(.42), 10); n.t([(x, 14.4, zc), (x, 15.6, zc)], .22, RB(.38), 8); n.c(.16, .9, (x + 1.0, 1.0, zc - 1.4), BS(.5), 8)
        for i in range(8): t = i * math.tau / 8; n.c(.1, .16, (x + math.cos(t) * 1.75, .86, zc + math.sin(t) * 1.75), ST(.5), 6)
    n.t([(36.2, 15.6, -2.6), (24.8, 15.6, -2.6), (24.0, 14.8, -2.6), (24.0, 7.4, -4.0), (23.2, 6.8, -5.0), (17.6, 6.8, -5.3), (17.2, 6.2, -4.6)], .26, RB(.38), 8); n.hold('Vessels', 24.9, 37.1, 13.4, 4.6)
    for x in (25.2, 33.0): n.b((.5, .3, 2.9), (x, 15.2, -1.5), IR(.36))
    s = W(P, 'subb', 'S')                                                   # bunks, three high
    for i, x in enumerate((15.6, 19.6)):
        u = s.u(x); d = -2.1
        for e in (-1, 1):
            for f in (-1, 1): s.b((.2, 9.0, .2), (u + e * 1.85, 4.5, d + f * 1.3), ST(.36)); s.b((.4, .1, .4), (u + e * 1.85, .05, d + f * 1.3), ST(.3))
            s.b((.12, .12, 2.6), (u + e * 1.85, 8.8, d), ST(.36))
        for j, y in enumerate((1.5, 4.3, 7.1)):
            [s.b((3.7, .16, .16), (u, y, d + f * 1.3), ST(.4)) for f in (-1, 1)]
            if i == 1 and j == 2: continue
            s.b((3.5, .34, 2.4), (u, y + .22, d), CV(.5 + .06 * ((i + j) % 3), j), .06)
            if (i + j) % 2: s.b((1.0, .34, 1.8), (u - 1.1, y + .52, d), CV(.72), .08, (0, rng.uniform(-9, 9), 0))
        s.hold('Bunk%d' % i, u - 2.0, u + 2.0, 9.0, 3.6)
    return P


# ------------------------------------------------------------------ pillars
def pillars():
    """the four pillars get spread heads under the girders, plated corners, heavy feet; one has lost a corner"""
    P = Prop(N_ + 'SubbPillars'); rng = random.Random(5)
    for k, (x, z) in enumerate(((-12, 70), (12, 70), (-12, 96), (12, 96))):
        a = At(P, x, F, z); H = GIR - F; four = [(e, f) for e in (-1, 1) for f in (-1, 1)]
        hx(a, [(e * r, y, f * r) for e, f in four for y, r in ((18.6, 1.8), (22.6, 3.5), (H - .06, 3.5))], pc(.56, k)); a.b((7.2, .5, 7.2), (0, 22.5, 0), pc(.62)); a.b((4.0, .5, 4.0), (0, 18.5, 0), RB(.32))
        a.b((4.5, .9, 4.5), (0, .45, 0), pc(.42), .08); hx(a, [(e * r, y, f * r) for e, f in four for y, r in ((.85, 2.15), (2.0, 1.85))], pc(.5))
        for e, f in four:
            if k == 1 and e < 0 and f < 0: continue
            h = 6.2; a.b((.9, h, .12), (e * 1.36, 2.0 + h / 2, f * 1.8), RB(.34)); a.b((.12, h, .9), (e * 1.8, 2.0 + h / 2, f * 1.36), RB(.34)); bolts(a, [(e * 1.36, 3.0 + i * 1.7, f * 1.87) for i in range(3)], ST(.48), .1, .08, (90 * f, 0, 0))
        for f, yw in enumerate((0, 90, 180, 270)):                          # each face its own dirt
            s_ = At(P, x, F, z, yw); t = [(16.8 + rng.uniform(-.3, .3), 'damp', 3.2, 3.1), (11.8, rng.choice(('damp', 'damp', 'rust')), rng.uniform(2.2, 3.2), rng.uniform(3.0, 5.6))]
            for y, kd, cw, ch in t[:1 + (f + k) % 2]: card(s_, kd, 0, y, 1.78, cw, ch, rng.uniform(.02, .2))
            card(s_, 'mould', 0, 3.4, 1.9, 1.7, 2.4, .1)
        for y in (8.6, 15.0): [a.b((3.64, .18, .1), (0, y, f * 1.76), pc(.36)) for f in (-1, 1)]; [a.b((.1, .18, 3.64), (f * 1.76, y, 0), pc(.36)) for f in (-1, 1)]
        if k == 1:                                                          # the bare corner
            for i in range(3): a.t([(-1.9 + i * .28, 2.0, -1.88), (-2.0 + i * .28 + rng.uniform(-.1, .1), 4.4, -2.0), (-1.9 + i * .28, 6.6, -1.86)], .07, RB(.26), 5)
            spall(At(P, x, F, z - 1.76), -.95, 4.4, .75, 2.1, 6, 0); spall(At(P, x - 1.76, F, z, 90), .95, 4.4, .75, 2.1, 9, 0)
    return P


# ------------------------------------------------------------------ debris
def patch(a, x, z, rx, rz, rng, sh, y=.115, n=22):
    """dust on the floor: one ragged flat shape, kept inside the walls"""
    ph = [rng.uniform(0, 6.28) for _ in range(3)]; bm = bmesh.new(); vs = []
    for i in range(n):
        t = i * math.tau / n; r = 1 + .2 * math.sin(2 * t + ph[0]) + .13 * math.sin(3 * t + ph[1]) + .07 * math.sin(7 * t + ph[2])
        vs.append(bm.verts.new((min(X1 - .1, max(X0 + .1, x + math.cos(t) * rx * r)), y, min(Z1 - .1, max(Z0 + .1, z + math.sin(t) * rz * r)))))
    bm.faces.new(vs); bmesh.ops.triangulate(bm, faces=bm.faces); bm.normal_update()
    for f in bm.faces:
        if f.normal.y < 0: f.normal_flip()
    a.add(bm, sh)


def chunk(P, x, z, r, rng, sh, flat=.55, floor=F):
    """one broken lump lying on its widest side"""
    bm = hull(rock_pts((r, r * flat, r * rng.uniform(.6, .95)), n=11, seed=rng.randrange(9999))); bm = at(bm, (0, 0, 0), (0, rng.uniform(0, 360), 0)); bm.verts.ensure_lookup_table()
    bed = min(v.co.y for v in bm.verts) + r * flat * .45
    bm = at(hull([V(v.co.x, max(v.co.y, bed), v.co.z) for v in bm.verts]), (x, 0, z)); P.add(settle(P, bm, .03, floor), sh)          # a flat bed, so it lies instead of balancing


def debris():
    """what really fell: two ribs and a slab off the roof in the south-east corner, spall at the bitten cheek and the bare
    pillar, grit in the corners. Big pieces where they dropped, small ones thrown further, dust under all of it"""
    P = Prop(N_ + 'SubbDebris'); a = At(P, 0, F, 0); rng = random.Random(77)
    J = [-39, -26.2, -13.1, 0, 13.1, 26.2, 39]; K = [49.0, 61, 73, 85, 97, 109, 121]                                # the floor was poured in bays: dark joints, some bays patched later
    for x in J[1:-1]: a.b((.17, .04, 72.0), (x, .08, 85), IR(.03))
    for z in K[1:-1]: a.b((78.0, .04, .17), (0, .083, z), IR(.03))
    for i, j, t in ((0, 4, .30), (1, 1, .44), (2, 3, .28), (3, 1, .32), (3, 4, .42), (4, 2, .30), (4, 4, .26), (5, 3, .42), (5, 1, .27), (2, 0, .42)): a.b((J[i + 1] - J[i] - .5, .04, K[j + 1] - K[j] - .5), ((J[i] + J[i + 1]) / 2, .06, (K[j] + K[j + 1]) / 2), pc(t, i + j))
    cx, cz = 31.0, 54.6; patch(a, cx, cz + .4, 6.3, 4.6, rng, pc(.16)); patch(a, cx - .4, cz - .2, 4.6, 3.4, rng, pc(.1), .15)
    for x, z, w, h, t in ((cx - 4.6, cz + 2.2, 8, 7, 20), (cx + 3.6, cz + 3.4, 8, 6, 140), (cx - .5, cz + 4.4, 10, 5, 75)): floor_card('soot', x, z, w, h, t, .0, F + .2)
    P.add(settle(P, at(box((7.4, .8, 5.0), .04), (32.6, 0, 52.2), (38, 8, 0)), .06, F), pc(.6, 1))                           # the slab, leaning back on the wall
    for k, (x, z, L, yaw, tip) in enumerate(((28.0, 56.6, 5.2, 64, 4), (33.6, 57.6, 4.2, -18, -3))):
        bm = hull([V(sx * L / 2 + rng.uniform(-.5, .5), y, q) for sx in (-1, 1) for y in (0, 1.35) for q in (-.65, .65)] + [V(L / 2 + .5, .6, .1), V(-L / 2 - .45, .7, -.1)])
        bm = settle(P, at(bm, (x, 0, z), (0, yaw, tip)), .08, F); y = min(v.co.y for v in bm.verts); P.add(bm, pc(.55, k)); c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        for e in (-1, 1): [rebar(At(P, 0, 0, 0), (x + c * e * L / 2, y + .4 + i * .35, z - s * e * L / 2), (c * e, .15, -s * e), rng.uniform(1.0, 2.2), rng) for i in range(2)]
    for k in range(15): t, d = rng.uniform(0, math.tau), rng.uniform(.5, 1.0); chunk(P, cx - .6 + math.cos(t) * 5.4 * d, max(50.2, cz + 1.0 + math.sin(t) * 3.4 * d), rng.uniform(.4, 1.05), rng, pc(rng.uniform(.5, .66), k))
    def grit(x, z, rx, rz, n, r0=.12, r1=.4, dust=True):
        if dust: patch(a, x, z, rx * .95, rz * .95, rng, pc(.14)); floor_card('soot', x, z, rx * 3.0, rz * 3.0, rng.uniform(0, 360), .0, F + .18)
        for k in range(n):
            t, d = rng.uniform(0, math.tau), math.sqrt(rng.random()); q, w = x + math.cos(t) * rx * d, z + math.sin(t) * rz * d
            if X0 + .4 < q < X1 - .4 and Z0 + .4 < w < Z1 - .4: chunk(P, q, w, rng.uniform(r0, r1), rng, pc(rng.uniform(.5, .68), k))
    grit(cx - 2, cz + 3, 8.5, 5.5, 26, dust=False)
    grit(-14.4, 82.6, 2.0, 2.8, 14, .2, .75); grit(9.2, 67.4, 1.5, 1.7, 9, .15, .5); grit(-37.2, 116.5, 1.3, 3.0, 8); grit(-14.8, 100.8, 1.2, 1.2, 6)
    grit(37.4, 92, 1.0, 4.0, 7); grit(-36.8, 94, 1.4, 3.0, 8, .15, .55); grit(22.6, 117.0, 1.0, 1.0, 4, dust=False); grit(8.6, 53.2, 3.0, .9, 8)
    for k in range(3, 40):                                                  # what came off the stair lies on it, along both cheeks
        for side in (-1, 1):
            if rng.random() < .62:
                for _ in range(rng.choice((1, 1, 2, 3))): chunk(P, -24 + side * rng.uniform(4.3, 5.7), 97.45 - k + rng.uniform(-.12, .15), rng.uniform(.12, .34), rng, pc(rng.uniform(.5, .68), k), .6, F + (k + 1) * 2 / 3)
    # the floor: trodden dirt from the stair to the vault, oil under the machines, water stains along the drains, soot by the fall
    for k, x, z, cw, ch, yw, tr in (('scuff', -22.5, 103.5, 8, 6, 20, .05), ('scuff', -14, 108, 8, 6, 60, .1), ('scuff', -3, 111, 9, 6, 85, .1), ('splash', 30.5, 112.5, 7, 5, 10, .05), ('soot', -30.5, 109.8, 7, 5.5, 80, .1), ('tide', -8.6, 88, 5, 7, 0, .1), ('tide', 8.8, 60.5, 5, 6, 15, .1),
                                ('splash', -3.5, 76, 8, 8, 40, .1), ('soot', 24.5, 60.5, 9, 8, 30, .1), ('damp', 20, 85, 9, 8, 10, .1), ('scuff', 33.0, 84, 6, 8, 5, .1), ('scuff', 33.0, 103.5, 6, 8, 8, .15), ('soot', 1.5, 97, 9, 7, 70, .15), ('splash', -33.5, 90, 6, 7, 0, .1), ('damp', -34.0, 68, 7, 9, 0, .1),
                                ('damp', 2.5, 56, 9, 7, 90, .1), ('splash', 15.5, 108, 6, 6, 50, .15), ('rust', 13.6, 112.3, 4, 4, 0, .1), ('rust', -13.6, 112.3, 4, 4, 0, .1), ('mould', 17.6, 55.0, 8, 3, 90, .1), ('soot', -26, 51.5, 8, 4, 90, .1)): floor_card(k, x, z, cw, ch, yw, tr)
    q = random.Random(5)                                                    # wide soft dirt under it all, so no bay reads clean
    for i in range(6):
        for j in range(5): floor_card(q.choice(('soot', 'damp', 'mould', 'mould')), -32 + i * 12.8 + q.uniform(-3, 3), 55 + j * 14.5 + q.uniform(-3, 3), q.uniform(11, 17), q.uniform(10, 15), q.uniform(0, 360), q.uniform(.05, .3))
    for k, x, z, cw, ch, tr in (('damp', 21, 72.6, 8, 3.6, .05), ('soot', 5, 69.8, 5, 3.4, .1), ('soot', 21, 103.8, 6, 3.6, .1), ('damp', -5, 88.2, 9, 3.6, .05), ('damp', 5, 104, 7, 3.6, .1), ('mould', 30, 88, 8, 3.6, .1), ('tide', -20, 109, 4, 3.6, .1), ('damp', 0, 62.2, 8, 3.6, .1), ('damp', 30, 62.2, 8, 3.6, .02)):
        CARDS.append((k, (x, TOP - .03, z), (0, -1, 0), (0, 0, 1), cw, ch, tr))                                            # the roof between the ribs
    for nm, u0, u1, h, w0, w1 in (('Fall', 27.6, 36.6, 4.2, 49, 55.6), ('FallA', 25.6, 30.6, 1.5, 54.4, 59.2), ('FallB', 31.4, 35.9, 1.5, 56.4, 58.8)): a.solid(nm, [(x, y, z) for x in (u0, u1) for y in (F, F + h) for z in (w0, w1)])
    return P


JOBS4 = [(roof, 7), (stair, 14), (parapet, 5), (walls, 12), (vault, 13), (lenses, 2), (items, 15), (pillars, 6), (debris, 6)]
# the cards' half width runs along out x up; Build/BlackwellDress lays them (M.Cards)
