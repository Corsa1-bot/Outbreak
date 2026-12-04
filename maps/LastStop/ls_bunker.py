# Last Stop: the government bunker at the drive-in's east end (user 2026-12-04, ref refs/bunker-bench/ss1_bunker_outside).
# Concrete headwall (weathered off-white paint, rust streaks, arched coping) with splayed wing walls holding the earth
# mound, a layered door surround, recessed rusty-green double doors, a pipe run, a blank sign board (text = SurfaceGui
# in Studio), two beacon housings on the coping and a sloped concrete apron.
# Local frame of every prop: front (the lot side) = -Z, the headwall's front face on z = 0, ground y = 0.
from ls_props12 import *
import math, random
import pro_lib as PL

# lead review 2026-12-04: the doors are the hero target (~8 x 8, ~40 % of the wall width), the wall tight round them
SY, DT, DW = 1.0, 9.2, 4.1           # door sill, door head, half the door opening
HW, YS, YC = 10.0, 11.0, 12.4        # half the headwall, shoulder height, crown height
DEPTH = 3.0                          # wall thickness (z 0 .. 3)
WING = (6.0, -5.0)                   # wing tip offset from the headwall end (x out, z forward)

PAINT = lambda seed=0: S('cream', base=.78, up=.06, jit=.04, seed=seed)
RAW = lambda seed=0: S('concrete', base=.5, up=.08, jit=.05, seed=seed)


def arch_y(x):
    t = max(0.0, 1 - (x / HW) ** 2)
    return YS + (YC - YS) * t


def _fan(pts, z, flip=False):
    """flat polygon in the X-Y plane at depth z facing -z (+z with flip), fanned from its centre"""
    bm = bmesh.new(); cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    c = bm.verts.new((cx, cy, z)); vs = [bm.verts.new((x, y, z)) for x, y in pts]
    for i in range(len(vs)):
        f = bm.faces.new((c, vs[i], vs[(i + 1) % len(vs)])); f.normal_update()
        if (f.normal.z > 0) != flip: f.normal_flip()
    return bm


def _blob(rng, cx, cy, rx, ry, n=9):
    return [(cx + math.cos(a) * rx * rng.uniform(.6, 1.1), cy + math.sin(a) * ry * rng.uniform(.6, 1.1))
            for a in [k * math.tau / n + rng.uniform(-.2, .2) for k in range(n)]]


def _streak(P, x, y0, L, w, z, col='red', base=.3, seed=0):
    """a rust run-off streak hanging down from (x, y0): wide at the top, a thin tail"""
    rng = random.Random(seed); drift = rng.uniform(-.08, .08); w *= 1.3        # (review: hard wedges read as stakes)
    pts = [(x - w / 2, y0), (x + w / 2, y0), (x + w * .46 + drift * .5, y0 - L * .55), (x + w * .3 + drift, y0 - L * .9),
           (x + drift, y0 - L), (x - w * .3 + drift, y0 - L * .9), (x - w * .46 + drift * .5, y0 - L * .55)]
    P.add(_fan(pts, z), S(col, base=base, up=0, jit=.03, seed=seed))


def _strip(P, outer, inner, z, shade, flip=False):
    """a jagged band between two point rows (outer edge, inner edge) on the plane z, facing -z (+z with flip)"""
    bm = bmesh.new()
    vo = [bm.verts.new((x, y, z)) for x, y in outer]; vi = [bm.verts.new((x, y, z)) for x, y in inner]
    for i in range(len(vo) - 1):
        f = bm.faces.new((vo[i], vo[i + 1], vi[i + 1], vi[i])); f.normal_update()
        if (f.normal.z > 0) != flip: f.normal_flip()
    P.add(bm, shade)


def _peel(P, a, b, n, depth, z, seed, step=.35, shade=None):
    """paint peeling back from an edge a -> b (2D), eaten inward along n by up to `depth`, ragged"""
    rng = random.Random(seed); L = math.hypot(b[0] - a[0], b[1] - a[1]); k = max(2, int(L / step))
    outer, inner = [], []
    bite = 0.0
    for i in range(k + 1):
        t = i / k; x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        bite = bite * .55 + rng.uniform(.15, 1.0) * .45
        d = depth * bite * (1.6 if rng.random() < .12 else 1) * min(1, 4 * t, 4 * (1 - t) + .25)
        outer.append((x, y)); inner.append((x + n[0] * d, y + n[1] * d))
    _strip(P, outer, inner, z, shade or S('concrete', base=.6, up=0, jit=.03, seed=seed))


def _grime(P, x0, x1, z, seed, y0=0.0):
    """a soft dirt splash fading up from the ground: three overlapping bands, each a little darker and lower"""
    rng = random.Random(seed); n = max(2, int(abs(x1 - x0) / .6))
    for i, (h, base) in enumerate(((1.25, .66), (.8, .58), (.42, .5))):
        ph, outer, inner = rng.uniform(0, 6), [], []
        for k in range(n + 1):
            t = k / n; x = x0 + (x1 - x0) * t
            outer.append((x, y0)); inner.append((x, y0 + h * (.82 + .14 * math.sin(ph + t * 6.5) + rng.uniform(-.04, .04))))
        _strip(P, outer, inner, z - .001 * i, S('concrete', base=base, up=0, jit=0, seed=seed + i))


# ------------------------------------------------------------------ headwall
def _arch_poly(x0, x1, y_off=0.0, step=1.2):
    n = max(2, int(abs(x1 - x0) / step))
    return [(x0 + (x1 - x0) * k / n, arch_y(x0 + (x1 - x0) * k / n) + y_off) for k in range(n + 1)]


def _wall(P):
    # the slab, cut round the door: two piers + the block over the head + the threshold under the sill
    for s in (-1, 1):
        top = _arch_poly(s * HW, s * DW)
        poly = [(s * HW, -1.5), (s * DW, -1.5)] + list(reversed(top))
        if s > 0: poly = list(reversed(poly))
        P.add(prism_z(poly, 0, DEPTH), PAINT(s + 2))
    top = _arch_poly(DW, -DW)
    P.add(prism_z([(-DW, DT), (DW, DT)] + top, 0, DEPTH), PAINT(5))
    P.add(at(box((2 * DW, SY + 1.5, DEPTH), 0), (0, (SY - 1.5) / 2, DEPTH / 2)), RAW(6))
    # coping: an arched band proud of both faces, dark weathered top
    up = _arch_poly(-HW - .3, HW + .3, .55); lo = _arch_poly(HW + .3, -HW - .3, -.05)
    P.add(prism_z(up + lo, -.35, DEPTH + .35), RAW(7))
    # the reveal: concrete returns inside the opening, a rusty steel stop frame where the leaves shut
    stop = S('steel', base=.24, up=.05, jit=.03)
    for s in (-1, 1):
        B(P, (.32, DT - SY, .22), (s * (DW - .16), (SY + DT) / 2, .62), 'steel', .02, base=.26)
    B(P, (2 * DW, .32, .22), (0, DT - .16, .62), 'steel', .02, base=.26)
    # surround: a proud concrete frame round the opening (jambs, a deep head, a sill nosing)
    for s in (-1, 1):
        B(P, (1.1, DT + .1, .45), (s * (DW + .55), DT / 2 + .05, -.22), 'concrete', .07, base=.62)
    B(P, (2 * DW + 2.2, 1.5, .62), (0, DT + .75, -.3), 'concrete', .08, base=.64)
    B(P, (2 * DW + 2.6, .22, .8), (0, DT + 1.55, -.32), 'concrete', .04, base=.5)      # drip cap on the head
    # footing strip either side of the opening
    for s in (-1, 1):
        w = HW - DW - 1.1
        B(P, (w, .85, .6), (s * (DW + 1.1 + w / 2), -.08, -.3), 'concrete', .06, base=.42)


def _wings(P):
    dx, dz = WING; L = math.hypot(dx, dz)
    yaw = math.degrees(math.atan2(-dz, dx))          # turn about Y so +u runs out along the wing
    for s in (-1, 1):
        poly = [(-.6, -1.5), (L, -1.5), (L, 2.2), (L - .9, 2.4), (-.6, YS - 1.2)]
        sub = Sub()
        sub.add(prism_z(poly, 0, 1.4), PAINT(11 + s))
        # sloped coping along the top
        cap = [(-.7, YS - 1.15), (L + .1, 2.35), (L + .1, 2.9), (-.7, YS - .55)]
        sub.add(prism_z(cap, -.25, 1.65), RAW(13 + s))
        # paint peeling back from the edges: the foot, the tip and under the cap (lead: edges + base, never spots)
        _grime(sub, -.5, L - .05, -.012, 40 + s, -.2)                       # (review: the jagged foot band read as a mountain range)
        _peel(sub, (L - .02, .1), (L - .02, 2.1), (-1, 0), .7, -.012, 42 + s)
        _peel(sub, (L - .2, 2.2), (-.4, YS - 1.25), (0, -1), .8, -.012, 44 + s)
        if s > 0:
            sub.emit(P, (HW - .1, 0, .2), [(0, yaw, 0)])
        else:
            m = Sub()
            for bm, sh, sm in sub.items:
                b2 = bm.copy()
                for v in b2.verts: v.co.x = -v.co.x
                bmesh.ops.reverse_faces(b2, faces=list(b2.faces))
                m.add(b2, sh, sm)
            m.emit(P, (-HW + .1, 0, .2), [(0, -yaw, 0)])


YT = 11.1                            # the pipe's top run (clears the drip cap, under the coping's front edge)


def _pipe(P):
    # along the top, down the right side past the sign, then out (screen right = -x) into the wing (ref shape)
    r, zf = .22, -.6
    def bend(a, b, c, k=.45):            # round the corner at b
        pa = V(*b) + (V(*a) - V(*b)).normalized() * k; pc = V(*b) + (V(*c) - V(*b)).normalized() * k
        return [pa, V(*b) * .5 + (pa + pc) * .25, pc]
    pts = [(8.6, YT, .3), (8.6, YT, zf), (-9.65, YT, zf), (-9.65, 3.0, zf), (-11.2, 3.0, zf), (-11.2, 3.0, .4)]
    path = [V(*pts[0])]
    for i in range(1, len(pts) - 1): path += bend(pts[i - 1], pts[i], pts[i + 1])
    path.append(V(*pts[-1]))
    P.add(tube(path, r, 8), S('steel', base=.2, up=.15, jit=0), True)
    # couplings + wall straps with bolts
    for x in (4.9, -.3, -5.2):
        P.add(at(cyl(r + .06, .35, 8), (x - .17, YT, zf), (0, 0, 90)), S('steel', base=.3, up=.1, jit=0), True)
    P.add(at(cyl(r + .06, .35, 8), (-9.65, 6.6, zf)), S('steel', base=.3, up=.1, jit=0), True)
    P.add(at(cyl(r + .16, .14, 10), (-10.75, 3.0, zf), (0, 0, 90)), S('steel', base=.26, up=.1, jit=0), True)   # wall collar into the wing
    for x, y, vert in ((7.2, YT, 0), (2.4, YT, 0), (-2.6, YT, 0), (-7.4, YT, 0), (-9.65, 8.6, 1), (-9.65, 4.8, 1)):
        if vert: B(P, (.7, .22, .62), (x, y, -.31), 'steel', .02, base=.3)
        else: B(P, (.22, .7, .62), (x, y, -.31), 'steel', .02, base=.3)
        if not (abs(x) < DW + 1.2):                       # (no streak across the door surround)
            _streak(P, x, y - .35, random.Random(int(x * 10 + y)).uniform(1.4, 3.0), .42, -.014, 'laminate', .3, int(x * 7 + y))
    _streak(P, -9.65, 2.7, 1.8, .5, -.015, 'laminate', .26, 3)


SIGN = (-7.35, 8.4, 4.0, 3.4)        # centre x, y, width, height (upper right pier, like the ref)


def _sign(P):
    # a white enamel plate: red header band, thin red border, 4 bolts on stand-offs (text = SurfaceGui in Studio)
    cx, cy, w, h = SIGN
    B(P, (w, h, .08), (cx, cy, -.2), 'cream', .015, base=.95)
    zf = -.245
    P.add(quad(w - .3, h * .3, 'z', zf, cx, cy + h / 2 - .15 - h * .15), S('red', base=.58, up=0, jit=0))   # header band
    bw = .09
    for sy in (-1, 1): P.add(quad(w - .12, bw, 'z', zf - .001, cx, cy + sy * (h / 2 - .06 - bw / 2)), S('red', base=.5, up=0, jit=0))
    for sx in (-1, 1): P.add(quad(bw, h - .12, 'z', zf - .001, cx + sx * (w / 2 - .06 - bw / 2), cy), S('red', base=.5, up=0, jit=0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.add(at(cyl(.07, .06, 6), (cx + sx * (w / 2 - .18), cy + sy * (h / 2 - .18), -.27), (90, 0, 0)), S('steel', base=.35, up=0, jit=0))
            B(P, (.18, .18, .16), (cx + sx * (w / 2 - .4), cy + sy * (h / 2 - .4), -.08), 'steel', 0, base=.25)
    for sx in (-1, 1):                                                               # rust weeping from the bottom bolts
        _streak(P, cx + sx * (w / 2 - .18), cy - h / 2, random.Random(5 + sx).uniform(1.2, 2.0), .3, -.016, 'laminate', .3, 5 + sx)


def _weather(P):
    rng = random.Random(21)
    sx0, sy0, sw, sh = SIGN
    def free(x, y, m=.4):
        return (abs(x) > DW + 1.1 + m or y > DT + 1.6 + m) and not (sx0 - sw / 2 - m < x < sx0 + sw / 2 + m and sy0 - sh / 2 - m < y < sy0 + sh / 2 + m)
    # paint peeling back from the edges and the foot (lead review: follow edges + base, no random spots)
    for s in (-1, 1):
        x0, x1 = s * (DW + 1.1), s * HW
        _peel(P, (x0, .3), (x1, .3), (0, 1), .9, -.008, 30 + s)                          # the foot, above the footing
        _grime(P, x0, x1, -.010, 46 + s, .3)
        _peel(P, (s * (HW - .02), .4), (s * (HW - .02), arch_y(HW) - .2), (-s, 0), 1.1, -.009, 32 + s)   # outer edges
        _peel(P, (s * (DW + 1.12), 1.0), (s * (DW + 1.12), DT + 1.2), (s, 0), .7, -.009, 34 + s)      # round the surround
        P.add(quad(.08, YS - .4, 'z', -.011, s * 7.6, (YS - .4) / 2 + .3), S('concrete', base=.4, up=0, jit=0))
    top = _arch_poly(-HW + .1, HW - .1, -.08, .5)                                          # under the coping
    for i in range(0, len(top) - 4, 4):
        _peel(P, top[i], top[i + 4], (0, -1), .8, -.009, 36 + i)
    for x in [-8.6, -5.9, 5.9, 8.6]:
        for y in (2.6, 5.4, 8.2, 11.0):
            if y < arch_y(x) - .6 and free(x, y, .2):
                P.add(quad(.2, .2, 'z', -.018, x, y), S('rubber', base=.35, up=0, jit=0))
                if rng.random() < .25: _streak(P, x, y - .1, rng.uniform(.8, 2.2), .16, -.017, 'laminate', .3, int(x * 13 + y * 7))
    # rust bleeding from the steel lintel + frame corners, water stains under the coping
    for x in (-DW - .9, DW + .9):
        _streak(P, x, DT + .02, rng.uniform(1.2, 2.4), .6, -.47 if abs(x) > DW else -.65, 'laminate', .28, int(x * 11))
    for s in (-1, 1):                                                  # rust weeping from the hinge side of the frame
        for y in (SY + 1.0, SY + 3.8, SY + 6.6):
            _streak(P, s * (DW + .3), y, rng.uniform(.8, 1.6), .22, -.46, 'laminate', .3, int(y * 17 + s))
    for k in range(9):
        x = rng.uniform(-HW + .8, HW - .8)
        if free(x, arch_y(x) - .4, .1):
            _streak(P, x, arch_y(x) - .08, rng.uniform(1.5, 3.8), rng.uniform(1.0, 1.8), -.009, 'cream', .62, 70 + k)


BEACON_X = 7.6


def headwall(P):
    _wall(P); _wings(P); _pipe(P); _sign(P); _weather(P)
    for s in (-1, 1):                                                                 # beacon pads on the coping
        x = s * BEACON_X
        B(P, (1.5, .3, 1.5), (x, arch_y(x) + .55 + .15, .4), 'steel', .03, base=.3)


def bunker_head():
    P = Prop('BunkerHead'); headwall(P); return P


# ------------------------------------------------------------------ door leaves
LEAF_W, LEAF_H, LEAF_T = DW - .16, DT - SY - .2, .3   # 3.94 x 8.0
GREEN = lambda base=.48, seed=0: S('teal', base=base, up=.05, jit=.04, seed=seed)


def leaf(P, side, x0=0.0, z0=0.0):
    """one leaf, hinge on the outer edge; side -1 = left leaf (hinge at -x), +1 = right. Centre at (x0, sill, z0)."""
    rng = random.Random(3 + side)
    hx = x0 + side * LEAF_W / 2; mx = x0 - side * LEAF_W / 2             # hinge edge, meeting edge
    yc = SY + LEAF_H / 2; f = z0 - LEAF_T / 2
    B(P, (LEAF_W, LEAF_H, LEAF_T), (x0, yc, z0), 'teal', .03, base=.46, seed=side + 4)
    # perimeter flat bars + panel bars, proud of the face
    for sy in (-1, 1): B(P, (LEAF_W, .32, .08), (x0, yc + sy * (LEAF_H / 2 - .16), f - .04), 'teal', .015, base=.52)
    for sx in (-1, 1): B(P, (.32, LEAF_H - .64, .08), (x0 + sx * (LEAF_W / 2 - .16), yc, f - .04), 'teal', .015, base=.52)
    for y in (SY + 2.2, SY + 6.0):
        B(P, (LEAF_W - .64, .42, .14), (x0, y, f - .07), 'teal', .02, base=.4)
        for k in range(5):
            P.add(at(cyl(.05, .05, 6), (x0 - LEAF_W / 2 + .55 + k * (LEAF_W - 1.1) / 4, y, f - .16), (90, 0, 0)), S('steel', base=.3, up=0, jit=0))
    B(P, (.22, LEAF_H - 1.2, .06), (x0 - side * .1, yc, f - .03), 'teal', .01, base=.42)      # a vertical stiffener
    # hinge straps + knuckles on the hinge edge
    for y in (SY + 1.2, SY + 4.0, SY + 6.8):
        B(P, (1.7, .34, .07), (hx - side * .85, y, f - .1), 'steel', .015, base=.28)
        _streak(P, hx - side * rng.uniform(.5, 1.4), y - .18, min(rng.uniform(.9, 2.0), y - .28 - SY), .26, f - .012, 'laminate', .3, int(y * 13) + side)
        P.add(at(cyl(.17, .9, 8), (hx + side * .05, y - .45, f + .02)), S('steel', base=.26, up=.1, jit=0), True)
        for k in (.3, .75, 1.2):
            P.add(at(cyl(.045, .04, 6), (hx - side * k, y, f - .15), (90, 0, 0)), S('steel', base=.4, up=0, jit=0))
    # pull handle near the meeting edge
    hxm = mx + side * .55
    P.add(tube([(hxm, SY + 3.3, f - .02), (hxm, SY + 3.3, f - .32), (hxm, SY + 4.7, f - .32), (hxm, SY + 4.7, f - .02)], .06, 6), S('steel', base=.3, up=.1, jit=0), True)
    if side < 0:                                                         # astragal over the meeting gap
        B(P, (.34, LEAF_H - .1, .1), (mx + .08, yc, f - .05), 'teal', .015, base=.44)
    else:                                                                # the lock / hatch box (ref: boxed housing, left leaf)
        bx, by = x0 - .2, SY + 4.0
        B(P, (1.5, 1.3, .55), (bx, by, f - .27), 'teal', .05, base=.5)
        B(P, (1.36, .1, .04), (bx, by + .2, f - .56), 'teal', 0, base=.34)
        B(P, (.3, .4, .1), (bx - .45, by - .2, f - .58), 'steel', .02, base=.3)
        _streak(P, bx + .4, by - .66, 1.6, .4, f - .012, 'laminate', .28, 80)
    # rust patches, bleeds and the dirty foot
    for k in range(4):
        cx, cy = x0 + rng.uniform(-1.5, 1.5), SY + rng.uniform(.4, 7.4)
        P.add(_fan(_blob(rng, cx, cy, rng.uniform(.2, .5), rng.uniform(.18, .4), 7), f - .01),
              S('laminate', base=rng.uniform(.26, .4), up=0, jit=0, seed=k))
    for k in range(1):
        _streak(P, x0 + rng.uniform(-1.4, 1.4), SY + rng.uniform(3, 7.4), rng.uniform(1.2, 2.6), rng.uniform(.25, .4), f - .011, 'laminate', .3, 90 + k + side * 10)
    P.add(quad(LEAF_W - .1, .9, 'z', f - .009, x0, SY + .5), S('dirt', base=.42, up=0, jit=0))


def bunker_leaf(side):
    P = Prop('BunkerDoor%s' % ('L' if side < 0 else 'R')); leaf(P, side, 0, 0); return P


# ------------------------------------------------------------------ apron
AP_L, AP_W = 9.0, 2 * HW - 1.0     # lead review: a broad slab nearly as wide as the wall


def apron_y(z):            # top of the ramp at depth z (z 0 = the door line, -AP_L = the lot end)
    return .06 + (SY - .06) * (1 + z / AP_L)


def apron(P):
    P.add(prism_x([(.2, -.7), (.2, SY), (-AP_L, .06), (-AP_L, -.7)], -AP_W / 2, AP_W / 2), RAW(50))
    for s in (-1, 1):                                                    # chamfered side edges
        P.add(prism_x([(.2, SY - .08), (.2, SY + .04), (-AP_L, .14), (-AP_L, .02)], s * AP_W / 2 - .14, s * AP_W / 2 + .02), S('concrete', base=.6, up=.1, jit=.02))
    rng = random.Random(55)
    for k in range(11):                                                  # chipped edges: broken-off bites along the sides + the lot end
        if k < 7:
            s = 1 if k % 2 else -1; z = rng.uniform(-AP_L + .6, -.8); x = s * (AP_W / 2 - rng.uniform(.0, .25))
        else:
            x = rng.uniform(-AP_W / 2 + 1, AP_W / 2 - 1); z = -AP_L + rng.uniform(0, .25)
        w, d = rng.uniform(.6, 1.5), rng.uniform(.4, .9)
        y = apron_y(z)
        P.add(at(box((w, .35, d), .05), (x, y - .12, z), (rng.uniform(-14, 14), rng.uniform(0, 90), rng.uniform(-14, 14))), S('concrete', base=.36, up=0, jit=.03, seed=k))
    def deck(pts, col, base, lift=.012, seed=0):
        bm = bmesh.new(); vs = [bm.verts.new((x, apron_y(z) + lift, z)) for x, z in pts]
        fc = bm.faces.new(vs); fc.normal_update()
        if fc.normal.y < 0: fc.normal_flip()
        P.add(bm, S(col, base=base, up=0, jit=0, seed=seed))
    rng = random.Random(51)
    for k in range(3):                                                   # rust run-off from the leaves
        x = rng.uniform(-3.5, 3.5); w = rng.uniform(.5, 1.1)
        deck([(x - w / 2, -.05), (x + w / 2, -.05), (x + w * .3, -rng.uniform(3, 6.5)), (x - w * .3, -rng.uniform(3, 6.5))], 'laminate', .3, .012, k)
    for k in range(5):                                                   # cracks + scuffs
        x = rng.uniform(-AP_W / 2 + 1, AP_W / 2 - 1); z = rng.uniform(-8, -1); a = rng.uniform(-.6, .6)
        dx, dz = math.sin(a) * rng.uniform(1, 2.4), math.cos(a) * rng.uniform(1, 2.4)
        deck([(x, z), (x + .07, z), (x + dx + .03, z - dz), (x + dx, z - dz)], 'rubber', .3, .014, 60 + k)
    for x in (-2.4, 2.4):                                                # tyre-worn tracks
        deck([(x - .5, -1), (x + .5, -1), (x + .5, -AP_L + .3), (x - .5, -AP_L + .3)], 'concrete', .38, .01, 70)
    B(P, (2 * DW, .16, .4), (0, SY + .02, -.05), 'steel', .02, base=.24)                    # the steel sill plate


def bunker_apron():
    P = Prop('BunkerApron'); apron(P); return P


# ------------------------------------------------------------------ beacon housing (the lamp + rotor are Studio parts)
def beacon(P, x=0.0, y=0.0, z=0.0):
    P.add(at(cyl(.55, .3, 10, .04), (x, y, z)), S('steel', base=.3, up=.15, jit=0), True)
    P.add(at(cyl(.42, .35, 10), (x, y + .3, z)), S('red', base=.32, up=.1, jit=0), True)
    for k in range(6):                                                   # wire cage
        a = k * math.tau / 6
        P.add(at(cyl(.035, 1.0, 5), (x + math.cos(a) * .5, y + .6, z + math.sin(a) * .5)), S('steel', base=.35, up=0, jit=0))
    P.add(ring_tube(V(x, y + 1.15, z), .5, .04, 12, 5), S('steel', base=.35, up=.1, jit=0))
    P.add(ring_tube(V(x, y + .9, z), .5, .03, 12, 5), S('steel', base=.35, up=.1, jit=0))
    P.add(at(cyl(.5, .1, 10, 0, .2), (x, y + 1.6, z)), S('steel', base=.3, up=.15, jit=0), True)
    for k in range(6):
        a = k * math.tau / 6
        P.add(tube([(x + math.cos(a) * .5, y + 1.15, z + math.sin(a) * .5), (x + math.cos(a) * .2, y + 1.62, z + math.sin(a) * .2)], .03, 4), S('steel', base=.35, up=0, jit=0))
    P.gadd(at(cyl(.36, .85, 10, 0, .3), (x, y + .65, z)), 'emerg')        # the red dome (dim until power)


def bunker_beacon():
    P = Prop('BunkerBeacon'); beacon(P); return P


# ------------------------------------------------------------------ preview: the whole front as one prop (renders only)
def bunker_front():
    P = Prop('BunkerFront_preview')
    headwall(P)
    for s in (-1, 1):
        leaf(P, s, s * (LEAF_W / 2 + .05), .95)
        x = s * BEACON_X; beacon(P, x, arch_y(x) + .85, .4)
    apron(P)
    return P


# ------------------------------------------------------------------ stair shaft (behind the door, down to the room)
FLOOR = -16.0                        # room floor
RISE, RUN = .739, 1.1                # 23 steps: sill 1.0 -> -16
NSTEP = 23
Z0 = 5.0                             # first riser (the landing runs from the wall's back face z 3 to here)
ZE = Z0 + NSTEP * RUN                # foot of the stairs = the room's front wall line (30.3)
SH = 4.5                             # half the shaft's inside width
SLOPE = RISE / RUN
ROOM_D, ROOM_W, ROOM_H = 32.0, 28.0, 11.0


def stair_y(z):                      # the nosing line (top of the stairs) at depth z
    return SY if z <= Z0 else max(FLOOR, SY - (z - Z0) * SLOPE)


def ceil_y(z):                       # the shaft ceiling underside: the door head, then parallel to the stairs
    return DT if z <= Z0 else DT - (z - Z0) * SLOPE


def _band(P, x, z0, z1, lo, hi, col, base, side, seed=0):
    """a painted band on a shaft wall's inside face (x), between heights stair+lo and stair+hi"""
    pts = []
    zs = [z0, Z0, z1] if z0 < Z0 < z1 else [z0, z1]
    pts = [(z, stair_y(z) + lo) for z in zs] + [(z, stair_y(z) + hi) for z in reversed(zs)]
    bm = prism_x(pts, x - .01 * side - .005, x - .01 * side + .005)
    P.add(bm, S(col, base=base, up=0, jit=.02, seed=seed))


def _cage_lamp(P, at_pos, facing, key='amber'):
    """a bulkhead lamp on a wall: base plate, glass + wire cage; facing = +1 (faces +x) / -1"""
    x, y, z = at_pos
    B(P, (.12, .9, .9), (x, y, z), 'steel', .02, base=.3)
    P.gadd(at(box((.4, .5, .5), .06), (x + facing * .26, y, z)), key)
    for dy in (-.3, 0, .3):
        B(P, (.06, .06, .7), (x + facing * .5, y + dy, z), 'steel', 0, base=.35)
    for dy in (-.38, .38):
        B(P, (.5, .08, .72), (x + facing * .28, y + dy, z), 'steel', 0, base=.32)


SHAFT_LAMPS = [(z, stair_y(z) + 6.2) for z in (7.0, 15.5, 24.0)]   # on the right (+x) wall, (z, y)


def shaft(P):
    # the stairs: one stepped solid
    prof = [(2.8, SY), (Z0, SY)]
    for i in range(NSTEP):
        z = Z0 + i * RUN; y = SY - (i + 1) * RISE
        prof += [(z, y), (z + RUN, y)]
    prof += [(ZE + .2, FLOOR), (ZE + .2, FLOOR - 1.2), (Z0, SY - 1.8), (2.8, SY - 1.8)]
    P.add(prism_x(prof, -SH, SH), RAW(80))
    for i in range(NSTEP):                                                # worn steel nosings
        z = Z0 + i * RUN; y = SY - (i + 1) * RISE
        B(P, (2 * SH - .4, .06, .22), (0, y + .03, z + .11), 'steel', 0, base=.3)
    B(P, (2 * SH - .4, .06, .3), (0, SY + .03, Z0 - .15), 'yellow', 0, base=.42)
    # walls + ceiling (outside faces never seen: the mound / terrain hides them)
    for s in (-1, 1):
        wall = [(2.8, SY - 1.8), (ZE + .2, FLOOR - 1.2), (ZE + .2, ceil_y(ZE) + .02), (Z0, DT), (2.8, DT)]
        P.add(prism_x(wall, s * SH if s > 0 else -SH - 1, s * SH + 1 if s > 0 else -SH), RAW(81 + s))
        _band(P, s * SH, 2.8, ZE, 0, 3.4, 'teal', .3, s, 82 + s)                 # old green dado paint
        _band(P, s * SH, 2.8, ZE, 3.4, 3.62, 'cream', .62, s, 84 + s)
    ceil = [(2.8, DT), (Z0, DT), (ZE + .2, ceil_y(ZE + .2)), (ZE + .2, ceil_y(ZE + .2) + 1), (Z0, DT + 1), (2.8, DT + 1)]
    P.add(prism_x(ceil, -SH - 1, SH + 1), S('concrete', base=.4, up=0, jit=.04, seed=86))
    for k, z in enumerate((6.5, 12.5, 18.5, 24.5)):                       # ribs across the ceiling
        y = ceil_y(z) - .25
        P.add(at(box((2 * SH, .5, .6), .05), (0, y + .03, z), (math.degrees(math.atan(SLOPE)), 0, 0)), S('concrete', base=.46, up=0, jit=.03, seed=87 + k))
    # conduit + cable tray along the left ceiling corner, handrail on the left wall
    c0, c1 = V(-SH + .35, DT - .35, 2.8), V(-SH + .35, ceil_y(ZE) - .35, ZE)
    P.add(tube([c0, c1], .14, 6), S('steel', base=.3, up=.1, jit=0), True)
    P.add(tube([c0 + V(.35, 0, 0), c1 + V(.35, 0, 0)], .09, 6), S('steel', base=.3, up=.1, jit=0), True)
    r0, r1 = V(-SH + .3, SY + 3.0, Z0 - .5), V(-SH + .3, FLOOR + 3.0, ZE - .3)
    P.add(tube([V(-SH + .02, SY + 3.0, Z0 - .9), r0, r1, V(-SH + .02, FLOOR + 3.0, ZE + .1)], .09, 6), S('steel', base=.36, up=.1, jit=0), True)
    for t in (.1, .4, .7, .95):
        p = r0.lerp(r1, t)
        P.add(tube([V(-SH + .02, p.y - .35, p.z), V(-SH + .3, p.y - .35, p.z), V(-SH + .3, p.y - .05, p.z)], .045, 5), S('steel', base=.3, up=0, jit=0), True)
    for z, y in SHAFT_LAMPS:
        _cage_lamp(P, (SH - .06, y, z), -1)
    # hazard stripes on the first riser + a stencil plate (text = SurfaceGui)
    for k in range(6):
        x0 = -SH + .4 + k * (2 * SH - .8) / 6
        P.add(quad((2 * SH - .8) / 12, .5, 'z', Z0 - .01, x0 + (2 * SH - .8) / 24, SY - .37), S('rubber', base=.3, up=0, jit=0))


def bunker_shaft():
    P = Prop('BunkerShaft'); shaft(P); return P


# ------------------------------------------------------------------ room shell (greybox until the user's interior ref)
ROOM_LAMPS = [(sx * (ROOM_W / 2 - .06), FLOOR + 7.6, ZE + d) for sx in (-1, 1) for d in (8.0, 16.0, 24.0)]


def room(P):
    x0, x1, z0, z1, f, c = -ROOM_W / 2, ROOM_W / 2, ZE, ZE + ROOM_D, FLOOR, FLOOR + ROOM_H
    B(P, (ROOM_W + 2, 1.2, ROOM_D + 2), (0, f - .6, (z0 + z1) / 2), 'concrete', 0, base=.42)       # floor slab
    B(P, (ROOM_W + 2, .8, ROOM_D + 2), (0, c + .4, (z0 + z1) / 2), 'concrete', 0, base=.36)        # ceiling slab
    for s in (-1, 1):                                                       # side walls
        B(P, (1, ROOM_H, ROOM_D + 2), (s * (ROOM_W / 2 + .5), f + ROOM_H / 2, (z0 + z1) / 2), 'concrete', 0, base=.5)
    B(P, (ROOM_W + 2, ROOM_H, 1), (0, f + ROOM_H / 2, z1 + .5), 'concrete', 0, base=.5)              # back wall
    for s in (-1, 1):                                                       # front wall either side of the stair mouth
        w = ROOM_W / 2 - SH - 1
        B(P, (w, ROOM_H, 1), (s * (SH + 1 + w / 2), f + ROOM_H / 2, z0 - .5), 'concrete', 0, base=.5)
    B(P, (2 * SH + 2, c - ceil_y(ZE + .2), 1), (0, (c + ceil_y(ZE + .2)) / 2, z0 - .5), 'concrete', 0, base=.5)
    # dado paint, kick strip, ceiling beams, floor markings
    for s in (-1, 1):
        P.add(quad(ROOM_D, 3.4, 'x', s * (ROOM_W / 2 - .01), (z0 + z1) / 2, f + 1.7, flip=s > 0), S('teal', base=.3, up=0, jit=0))
        P.add(quad(ROOM_D, .22, 'x', s * (ROOM_W / 2 - .012), (z0 + z1) / 2, f + 3.5, flip=s > 0), S('cream', base=.62, up=0, jit=0))
    P.add(quad(ROOM_W, 3.4, 'z', z1 - .01, 0, f + 1.7, flip=True), S('teal', base=.3, up=0, jit=0))
    for k in range(5):
        z = z0 + 3.2 + k * (ROOM_D - 6.4) / 4
        B(P, (ROOM_W, .9, .8), (0, c - .45, z), 'concrete', .05, base=.44)
    # a painted square round the middle (where the machine stands) + a drain
    m = (z0 + z1) / 2
    for dx, dz, w, d in ((0, -4.2, 8.6, .25), (0, 4.2, 8.6, .25), (-4.2, 0, .25, 8.6), (4.2, 0, .25, 8.6)):
        P.add(quad_top(w, d, f + .012, m + dz, dx), S('yellow', base=.42, up=0, jit=0))
    P.add(quad_top(1.4, 1.4, f + .012, z1 - 4, 8), S('rubber', base=.32, up=0, jit=0))
    for x, y, z in ROOM_LAMPS:
        _cage_lamp(P, (x, y, z), -1 if x > 0 else 1)


def bunker_room():
    P = Prop('BunkerRoom'); room(P); return P


# ------------------------------------------------------------------ the earth mound over the shaft + rocks
def wing_top(ax):                    # the wing coping height at |x| = ax (root 12 -> tip 18)
    t = min(1, max(0, (ax - HW) / WING[0]))
    return (YS - .55) + (2.9 - (YS - .55)) * t


def wing_z(ax):                      # the wing's back face line (z) at |x| = ax
    t = min(1, max(0, (ax - HW) / WING[0]))
    return .2 + WING[1] * t + 1.5


def mound_h(x, z, seed=4):
    ax = abs(x)
    f = 1.0 if z < 7 else max(0.0, 1 - ((z - 7) / 23) ** 2)
    g = max(0.0, 1 - (ax / 25) ** 2.2)
    h = 15.6 * f * g + 1.2 * PL.nz(x * .18, 0, z * .18, 1, seed) - .4
    front = 2.7 if ax < HW else wing_z(ax)
    if ax < HW and 0 <= z < front:
        # inside the headwall's thickness: the coping height, so the grid's rise to the heap happens above the coping
        # (Play check 2026-12-04: from -2.5 it made a steep face right across the landing behind the doors)
        return arch_y(ax) + .5
    if z < front: return -2.5
    if ax > HW - 1: h = min(h, wing_top(ax) + .2 + .9 * (z - front))
    if ax > HW + WING[0]: h = min(h, (z - (WING[1] + 1.5)) * .8 + .3)
    return max(-2.5, h)


def mound(P):
    def shade(c, n):
        return ('teal', .38) if n.y > .55 else ('dirt', .42)
    bm = PL.grid(-27, 27, -4, 33, 36, 28, mound_h)
    # no grid faces inside / in front of the headwall: seen through the door opening they made a wall across the landing
    cut = [f for f in bm.faces if abs(f.calc_center_median().x) < HW and f.calc_center_median().z < 2.7]
    bmesh.ops.delete(bm, geom=cut, context='FACES')
    P.add(bm, SF(shade, up=.08))


# lead review: big chunky faceted grey boulders stacked on and round the headwall, varied sizes, a couple
# overhanging the coping, so the bunker sits IN the hill. (x, z, rx, ry, rz, seed, on): on = coping | mound | ground
ROCKS = [(3.4, .7, 2.4, 1.8, 2.1, 1, 'coping'), (-3.0, 1.3, 3.0, 2.1, 2.5, 2, 'coping'), (-9.6, .9, 1.9, 1.5, 1.8, 3, 'coping'),
         (.4, 5.2, 4.2, 2.8, 3.4, 4, 'mound'), (7.6, 4.6, 3.6, 2.4, 3.0, 5, 'mound'), (-7.8, 5.0, 3.8, 2.6, 3.1, 6, 'mound'),
         (12.6, 1.8, 3.2, 2.2, 2.7, 7, 'mound'), (-12.8, 2.2, 3.4, 2.3, 2.8, 8, 'mound'), (4.0, 11.0, 3.0, 2.0, 2.6, 9, 'mound'),
         (-5.0, 12.0, 3.4, 2.2, 2.8, 10, 'mound'), (13.4, 11.0, 2.6, 1.8, 2.2, 11, 'mound'), (-14.0, 12.4, 2.8, 1.9, 2.4, 12, 'mound'),
         (15.2, -6.6, 3.0, 2.1, 2.6, 13, 'ground'), (-15.6, -6.2, 3.4, 2.3, 2.8, 14, 'ground'), (18.4, -3.0, 2.0, 1.4, 1.8, 15, 'ground'),
         (-18.8, -2.6, 2.2, 1.5, 1.9, 16, 'ground'), (12.6, -7.8, 1.5, 1.0, 1.3, 17, 'ground'), (-12.4, -7.6, 1.6, 1.1, 1.4, 18, 'ground')]


def rocks(P):
    for x, z, rx, ry, rz, sd, on in ROCKS:
        if on == 'coping':
            y = arch_y(x) + .55 + ry * .55            # sitting on the coping, poking out over the front face
        elif on == 'mound':
            y = max(0.0, mound_h(x, z)) - ry * .3
        else:
            y = -ry * .3
        P.add(at(PL.rock((rx, ry, rz), sd, 14, .5), (x, y, z), (0, sd * 37, 0)), S('concrete', base=.5, up=.18, jit=.06, seed=sd))


def bunker_mound():
    P = Prop('BunkerMound'); mound(P); return P


def bunker_rocks():
    P = Prop('BunkerRocks'); rocks(P); return P


def bunker_all():
    P = Prop('BunkerAll_preview')
    headwall(P)
    for s in (-1, 1):
        leaf(P, s, s * (LEAF_W / 2 + .05), .95)
        x = s * BEACON_X; beacon(P, x, arch_y(x) + .85, .4)
    apron(P); mound(P); rocks(P)
    return P


JOBS = [(bunker_head, (), 12), (bunker_leaf, (-1,), 8), (bunker_leaf, (1,), 8), (bunker_apron, (), 6), (bunker_beacon, (), 5),
        (bunker_shaft, (), 10), (bunker_room, (), 8), (bunker_mound, (), 3), (bunker_rocks, (), 3)]
