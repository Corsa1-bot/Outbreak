# Last Stop v2 prop kit, part 6: broken floors + live wires (user 2026-11-25). Heaved slab cracks with bent rebar and a
# snapped conduit, torn ceilings with a hanging junction box, bundled cable swags with a broken line. Every cable is a
# smooth spline (never straight segments); every cut end is stripped to splayed copper. P.tips = spark points.
from ls_props5 import *

COPPER = ('laminate', .86)
SHEATH = [('rubber', .5), ('red', .62), ('blue', .6), ('yellow', .62), ('cream', .62), ('rubber', .75)]


def spline(ctrl, n=14):
    """Catmull-Rom through the control points, sampled by length + bend"""
    c = [V(*p) for p in ctrl]
    c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
    dense = []
    for i in range(1, len(c) - 2):
        p0, p1, p2, p3 = c[i - 1:i + 3]
        for k in range(10):
            t = k / 10
            dense.append(.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    dense.append(c[-2])
    L = [0]                                                                                # length weighted by bend: tight curves get more rings
    for i, (a, b) in enumerate(zip(dense, dense[1:])):
        bend = (b - a).angle(dense[i + 2] - b, 0) if i + 2 < len(dense) and (b - a).length > 1e-6 and (dense[i + 2] - b).length > 1e-6 else 0
        L.append(L[-1] + (b - a).length + bend * .55)
    out, j = [], 0
    for i in range(n + 1):
        s = L[-1] * i / n
        while j < len(L) - 2 and L[j + 1] < s: j += 1
        f = (s - L[j]) / max(1e-6, L[j + 1] - L[j])
        out.append(dense[j].lerp(dense[j + 1], f))
    return out


def fray(P, tip, d, r, rng, strands=3, L=.34):
    """stripped end: pale inner insulation, then copper strands curling apart"""
    d = d.normalized()
    side = d.orthogonal().normalized()
    up = d.cross(side)
    T(P, [tip - d * .02, tip + d * .16], r * .62, 'cream', 5, .72)
    tip = tip + d * .14
    for k in range(strands):
        a = k * math.tau / strands + rng.uniform(-.4, .4)
        o = side * math.cos(a) + up * math.sin(a)
        s = rng.uniform(.7, 1.2)
        T(P, [tip, tip + d * L * .4 * s + o * L * .12, tip + d * L * .75 * s + o * L * .4 * s, tip + d * L * .8 * s + o * L * .75 * s], r * .2, COPPER[0], 3, COPPER[1])
    P.tips.append([round(v, 3) for v in tip + d * L * .5])


Q = .62                                                                                    # sweep resolution (map budget)


def wire(P, ctrl, r, col, rng, n=14, sides=5, end=True, q=Q):                              # q = 1 for spirals (they go zigzag)
    n, sides = max(8, round(n * q)), 4 if r < .06 else sides
    pts = spline(ctrl, n)
    T(P, pts, r, col[0], sides, col[1], cap=not end)
    if end: fray(P, pts[-1], pts[-1] - pts[-2], r, rng)
    return pts


def curl(a, d, r, turns, pitch, n=7):
    """control points of a pigtail spiral hanging from a along d"""
    a = V(*a)
    d = V(*d).normalized()
    s = d.orthogonal().normalized()
    u = d.cross(s)
    return [tuple(a + d * pitch * (k / n) + (s * math.cos(k * math.tau / n) + u * math.sin(k * math.tau / n)) * r * min(1, .35 + k / n)) for k in range(1, int(turns * n) + 1)]


def flex(P, ctrl, r, n=26, col='steel', base=.55):
    """corrugated flexible conduit: ridged tube along a spline, torn mouth"""
    pts = spline(ctrl, round(n * .75))
    P.add(tube(pts, [r * (1.12 if i % 2 else .9) for i in range(len(pts))], 6, True, False), S(col, base=base, up=.2, jit=0), False)
    d = pts[-1] - pts[-2]
    P.add(tube([pts[-1] - d * .6, pts[-1] + d * .05], r * .86, 7, True, True), S('rubber', base=.06, up=0, jit=0))
    return pts


def slab(P, top, bot, sh):
    """prism between two matching polygons, chamfered top rim"""
    bm = bmesh.new()
    c = sum(top, V(0, 0, 0)) / len(top)
    inner = [p + (c - p).normalized() * min(.05, (c - p).length * .2) + V(0, .022, 0) for p in top]
    R = [[bm.verts.new(p) for p in ring] for ring in (bot, top, inner)]
    n = len(top)
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(R[2])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if max(bm.faces, key=lambda f: f.calc_center_median().y).normal.y < 0: bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    P.add(bm, sh)


def _fissure(P, pts, wid, mat, base, rng, heave, reach):
    """one crack run: dark gap strip + heaved slabs both sides (inner edge lifted, outer edge dies into the floor)"""
    n = len(pts)
    dirs = [(pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized() for i in range(n)]
    nor = [V(-d.z, 0, d.x) for d in dirs]
    strip = bmesh.new()
    Lp = [strip.verts.new(pts[i] + nor[i] * (wid[i] + .05) + V(0, .02, 0)) for i in range(n)]
    Rp = [strip.verts.new(pts[i] - nor[i] * (wid[i] + .05) + V(0, .02, 0)) for i in range(n)]
    for i in range(n - 1): strip.faces.new((Lp[i], Lp[i + 1], Rp[i + 1], Rp[i]))
    bmesh.ops.recalc_face_normals(strip, faces=list(strip.faces))
    if list(strip.faces)[0].normal.y < 0: bmesh.ops.reverse_faces(strip, faces=list(strip.faces))
    P.add(strip, S('rubber', base=.03, up=0, jit=0))
    for s in (1, -1):
        lift = [heave * (1 if s > 0 else .38) * (wid[i] / max(wid)) * rng.uniform(.6, 1.2) for i in range(n)]
        out = [reach * (.35 + .65 * wid[i] / max(wid)) * rng.uniform(.75, 1.3) for i in range(n)]
        for i in range(n - 1):
            a, b = pts[i].lerp(pts[i + 1], .03), pts[i].lerp(pts[i + 1], .97)
            tw = rng.uniform(-.25, .25) * heave
            h0, h1 = max(.02, lift[i] + tw), max(.02, lift[i + 1] - tw)
            i0 = a + nor[i] * s * wid[i]
            i1 = b + nor[i + 1] * s * wid[i + 1]
            o0 = a + nor[i] * s * (wid[i] + out[i])
            o1 = b + nor[i + 1] * s * (wid[i + 1] + out[i + 1])
            m = (o0 + o1) / 2 + nor[i] * s * rng.uniform(-.1, .22)
            top = [i0 + V(0, h0, 0), i1 + V(0, h1, 0), o1 + V(0, .012, 0), m + V(0, .012, 0), o0 + V(0, .012, 0)]
            bot = [i0 + nor[i] * s * .07 + V(0, -.12, 0), i1 + nor[i + 1] * s * .07 + V(0, -.12, 0), o1 + V(0, -.12, 0), m + V(0, -.12, 0), o0 + V(0, -.12, 0)]
            tone = base + rng.uniform(-.05, .05)
            slab(P, top, bot, SF(lambda c_, nn, t=tone: (mat, t) if nn.y > .6 else ('concrete', t * .62), up=.08))


def floor_crack(seed=1, L=9.0, mat='concrete', base=.46, wires=3):
    """heaved floor crack: a wandering fissure with two branches, lifted slabs, bent rebar, a snapped conduit and wires"""
    rng = random.Random(seed * 13 + 5)
    P = Prop('FloorCrack_%s_s%d' % (mat, seed))
    P.tips = []
    k = 8
    pts = [V(-L / 2 + L * i / k, 0, math.sin(i * 1.25 + seed) * .55 + rng.uniform(-.28, .28)) for i in range(k + 1)]
    wid = [.03 + .52 * max(0, math.sin(math.pi * i / k)) ** .8 * rng.uniform(.75, 1.2) for i in range(k + 1)]
    wid[0] = wid[-1] = .015
    _fissure(P, pts, wid, mat, base, rng, .34, .8)
    for j, sg in ((2, 1), (5, -1)):
        br = [pts[j] + V(0, 0, sg * (wid[j] + .62))]
        ang = math.radians(sg * rng.uniform(40, 65))
        for q in range(4):
            br.append(br[-1] + V(math.cos(ang) * .62, 0, math.sin(ang) * .62) + V(rng.uniform(-.12, .12), 0, rng.uniform(-.12, .12)))
            ang += rng.uniform(-.3, .3)
        _fissure(P, br, [.2, .15, .11, .06, .015], mat, base, rng, .12, .34)
    for q in range(3):                                                                     # bent rebar across the gap
        j = 3 + q
        c = pts[j] + V(rng.uniform(-.3, .3), 0, 0)
        w = wid[j] + .12
        b = rng.uniform(.25, .6)
        T(P, spline([c + V(-.08, -.06, -w), c + V(0, .12, -w * .4), c + V(.06, .2 + b * .5, w * .25), c + V(.24, .28 + b, w * .55)], 7), .045, 'dirt', 5, .42)
    c = pts[4] + V(.35, -.1, 0)                                                            # snapped conduit, then the wires out of its mouth
    fx = flex(P, [c, c + V(.05, .35, .05), c + V(.3, .72, .2), c + V(.72, .86, .42), c + V(1.02, .78, .58)], .15)
    m, d = fx[-1], (fx[-1] - fx[-2]).normalized()
    for w in range(wires):
        col = SHEATH[(w + seed) % len(SHEATH)]
        a = (w - (wires - 1) / 2) * .75
        f = V(d.x * math.cos(a) - d.z * math.sin(a), 0, d.x * math.sin(a) + d.z * math.cos(a))
        R = rng.uniform(.8, 1.35)
        up = rng.uniform(.25, .75)
        wire(P, [m - d * .15, m + d * .12, m + f * R * .4 + V(0, up * .8, 0), m + f * R * .8 + V(0, up * .75, 0), m + f * R * 1.08 + V(0, up * .1, 0), m + f * R * 1.25 + V(0, -.42, 0),
                 m + f * R * 1.5 + V(f.z * .1, -.56, -f.x * .1), m + f * R * 1.78 + V(f.z * .3, -.4, -f.x * .3), m + f * R * 1.9 + V(f.z * .5, -.12, -f.x * .5)], .046, col, rng, 22)
    c = pts[2] + V(0, .02, 0)                                                              # a loose loop lying over the slabs
    wire(P, [c + V(0, -.08, 0), c + V(-.06, .38, .12), c + V(-.32, .62, .34), c + V(-.75, .58, .5), c + V(-1.1, .42, .3), c + V(-1.14, .38, -.12), c + V(-.82, .46, -.5),
             c + V(-.36, .4, -.86), c + V(.1, .22, -1.2), c + V(.5, .1, -1.62), c + V(.95, .14, -1.78)], .055, ('rubber', .42), rng, 28)
    for q in range(12):                                                                    # chips
        j = rng.randrange(1, k)
        s = rng.choice((-1, 1))
        r = rng.uniform(.06, .17)
        o = pts[j] + V(rng.uniform(-.4, .4), 0, s * (wid[j] + rng.uniform(.9, 1.9)))
        P.add(hull([o + V(rng.uniform(-r, r), rng.uniform(0, r * 1.1), rng.uniform(-r, r)) for _ in range(7)] + [o + V(dx * r, 0, dz * r) for dx, dz in ((-1, 0), (1, 0), (0, 1))]),
              S(mat, base=base * .9, up=.15, jit=.04))
    return P


def ceiling_burst(seed=1, drop=5.0, mat='concrete', base=.5):
    """torn ceiling (origin = ceiling plane, hangs down): dark hole with broken lips, junction box swinging on flexible
    conduit, long S-curved cables, pigtail spirals and one loop going back up"""
    rng = random.Random(seed * 7 + 3)
    P = Prop('CeilBurst_hang_s%d' % seed)
    P.tips = []
    n = 9
    R = [rng.uniform(.95, 1.45) for _ in range(n)]
    ring = [V(math.cos(i * math.tau / n) * R[i], 0, math.sin(i * math.tau / n) * R[i] * .8) for i in range(n)]
    hole = bmesh.new()
    f = hole.faces.new([hole.verts.new(p + V(0, -.015, 0)) for p in ring])
    f.normal_update()
    if f.normal.y > 0: bmesh.ops.reverse_faces(hole, faces=[f])
    P.add(hole, S('rubber', base=.04, up=0, jit=0))
    for i in range(n):                                                                     # broken lips folding down round the rim
        a, b = ring[i], ring[(i + 1) % n]
        mid = (a + b) / 2
        inw = -mid.normalized()
        a2, b2 = a.lerp(b, .06), a.lerp(b, .94)
        t = mid + inw * rng.uniform(.3, .62) + V(0, -rng.uniform(.18, .62), 0)
        low = [a2, b2, t + (b2 - mid) * rng.uniform(.25, .6), t + (a2 - mid) * rng.uniform(.25, .6)]
        bm = bmesh.new()
        A = [bm.verts.new(p) for p in low]
        Bv = [bm.verts.new(p + V(0, -.1, 0) - inw * .02) for p in low]
        bm.faces.new(A)
        bm.faces.new(Bv)
        for q in range(4): bm.faces.new((A[q], A[(q + 1) % 4], Bv[(q + 1) % 4], Bv[q]))
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        tone = base + rng.uniform(-.05, .05)
        P.add(bm, SF(lambda c_, nn, t_=tone: (mat, t_) if abs(nn.y) > .5 else ('concrete', t_ * .6), up=.06))
    jb = V(rng.uniform(-.2, .2), -drop * .42, rng.uniform(-.15, .15))                       # junction box on its conduit
    flex(P, [V(.1, .05, 0), V(.22, -drop * .12, .12), V(-.18, -drop * .24, -.1), jb + V(.05, .36, 0)], .11, 24)
    box_ = Sub()
    box_.add(at(box((.78, .78, .34), .05), (0, 0, 0)), S('steel', base=.5, up=.12, jit=0))
    box_.add(at(box((.62, .62, .03), .01), (0, 0, -.17)), S('rubber', base=.08, up=0, jit=0))
    for dx in (-.33, .33):
        for dy in (-.33, .33): box_.add(at(box((.06, .06, .05), .01), (dx, dy, -.2)), S('steel', base=.8, up=.1, jit=0))
    box_.add(at(box((.8, .8, .04), .02), (.52, -.12, -.36), (0, -62, 9)), S('steel', base=.58, up=.15, jit=0))          # cover swung off one screw
    for x_, y_ in ((0, .42), (-.22, -.42), (.2, -.42)):
        box_.add(tube([V(x_, y_ - .07, 0), V(x_, y_ + .07, 0)], .11, 8, True, True), S('steel', base=.72, up=.1, jit=0))
    box_.emit(P, tuple(jb), [(rng.uniform(-8, 8), 0, rng.uniform(-14, 14)), (0, rng.uniform(0, 360), 0)])
    for w, shape in enumerate(('J', 'S', 'hook', 'short')):                                # drops: four different hangs, never a cage
        a = w * 2.2 + rng.uniform(-.4, .4) + seed
        o = V(math.cos(a), 0, math.sin(a))
        s = V(-o.z, 0, o.x)
        l = drop * {'J': 1.0, 'S': .82, 'hook': .6, 'short': .4}[shape] * rng.uniform(.92, 1.05)
        st = V(o.x * .5, .06, o.z * .42)
        if shape == 'J':                                                                   # falls straight, sweeps round in one wide curve
            c = [st, st + V(0, -l * .3, 0) + o * .1, st + V(0, -l * .62, 0) + o * .12 - s * .1, st + V(0, -l * .86, 0) + o * .28, st + V(0, -l * .99, 0) + o * .62 + s * .12,
                 st + V(0, -l * .97, 0) + o * 1.02 + s * .3, st + V(0, -l * .84, 0) + o * 1.3 + s * .42]
        elif shape == 'S':                                                                 # lazy S
            c = [st, st + V(0, -l * .2, 0) + o * .22, st + V(0, -l * .44, 0) + o * .5 + s * .2, st + V(0, -l * .66, 0) + o * .3 + s * .1, st + V(0, -l * .84, 0) + o * .05 - s * .12, st + V(0, -l, 0) + o * .12 - s * .32]
        elif shape == 'hook':                                                              # kicks out then hangs back
            c = [st, st + V(0, -l * .12, 0) + o * .3, st + V(0, -l * .3, 0) + o * .68, st + V(0, -l * .6, 0) + o * .82 + s * .16, st + V(0, -l * .86, 0) + o * .6 + s * .34, st + V(0, -l, 0) + o * .28 + s * .36]
        else:
            c = [st, st + V(0, -l * .35, 0) - s * .06, st + V(0, -l * .75, 0) - s * .24 + o * .1, st + V(0, -l, 0) - s * .52 + o * .14]
        wire(P, c, {'J': .062, 'S': .05, 'hook': .045, 'short': .06}[shape], SHEATH[(w + seed) % len(SHEATH)], rng, {'J': 24, 'S': 22, 'hook': 20, 'short': 10}[shape], 5)
    for w in range(2):                                                                     # pigtails out of the box
        s0 = jb + V(-.16 + w * .32, -.4, 0)
        wire(P, [s0, s0 + V(0, -.18, 0)] + curl(s0 + V(0, -.3, 0), (rng.uniform(-.2, .2), -1, rng.uniform(-.2, .2)), .16, 2.5 + w, .22, 6), .035,
             SHEATH[(w * 2 + seed + 1) % len(SHEATH)], rng, 26 + 8 * w, 4, q=1)
    a0, a1 = V(-.75, .05, .35), V(.8, .05, -.5)                                            # a heavy loop that never came down
    wire(P, [a0, a0 + V(-.12, -.5, .1), V(-.35, -drop * .3, .55), V(.15, -drop * .34, .35), V(.7, -drop * .2, -.25), a1 + V(.08, -.35, 0), a1], .09, ('rubber', .5), rng, 18, 6, end=False)
    return P


def _hook(P, x, z, r=.2):
    """ceiling J-hook on a screwed plate"""
    B(P, (.42, .06, .42), (x, -.03, z), 'steel', .02, base=.5)
    T(P, spline([(x, -.02, z), (x, -.34, z), (x, -.52, z + r * .6), (x, -.6, z - r * .1), (x, -.46, z - r * .75)], 8), .045, 'steel', 5, .7)


def cable_swag(seed=1, span=12.0, sag=1.6):
    """bundled cables strung between ceiling hooks along X (origin = ceiling plane, centre): three sags of different depth,
    zip ties, and one snapped line whose two ends hang and curl"""
    rng = random.Random(seed * 11 + 1)
    P = Prop('CableSwag%d_hang_s%d' % (int(span), seed))
    P.tips = []
    xs = [-span / 2, rng.uniform(-.8, .8), span / 2]
    for x in xs: _hook(P, x, 0)

    def sagline(x0, x1, dip, z, k=5):
        return [(x0 + (x1 - x0) * i / k, -.5 - dip * 4 * (i / k) * (1 - i / k), z * math.sin(math.pi * i / k)) for i in range(k + 1)]
    ties = []
    for w, (dip, z, r, col) in enumerate(((sag, .0, .085, ('rubber', .5)), (sag * .8, .16, .06, SHEATH[(seed + 1) % 6]), (sag * 1.16, -.15, .06, SHEATH[(seed + 2) % 6]))):
        sp = wire(P, sagline(xs[0], xs[1], dip * .9, z) + sagline(xs[1], xs[2], dip, z)[1:], r, col, rng, 26, 5, end=False)
        if w == 0: ties = [sp[round(f * (len(sp) - 1))] for f in (.12, .38, .62, .88)]
        for e, sx in ((sp[0], -1), (sp[-1], 1)):                                           # tails run up into the ceiling
            T(P, spline([e, e + V(sx * .3, .1, z * .3), e + V(sx * .5, .52, z * .3)], 5), r, col[0], 5, col[1])
    for c in ties:
        T(P, [c + V(0, math.cos(i * math.tau / 8) * .2, math.sin(i * math.tau / 8) * .2) for i in range(9)], .03, 'rubber', 4, .7, cap=False)
        T(P, [c + V(0, .2, 0), c + V(.06, .34, .08)], .025, 'rubber', 4, .7)
    x1, z, y0 = xs[1], .32, -.5                                                            # the snapped line
    wire(P, [(x1, y0, z * .3), (x1 + span * .05, y0 - sag * .5, z), (x1 + span * .09, y0 - sag * 1.25, z + .25), (x1 + span * .07, y0 - sag * 1.9, z + .05),
             (x1 + span * .085, y0 - sag * 2.3, z + .1), (x1 + span * .115, y0 - sag * 2.5, z + .3), (x1 + span * .15, y0 - sag * 2.42, z + .55)], .058, ('red', .6), rng, 24)
    e = V(xs[2], y0, z * .3)
    wire(P, [e, e + V(-span * .06, -sag * .6, .2), e + V(-span * .1, -sag * 1.2, -.1), e + V(-span * .085, -sag * 1.5, 0)]
         + curl(e + V(-span * .085, -sag * 1.62, 0), (0, -1, .12), .26, 2.5, .3, 8), .058, ('red', .6), rng, 40, q=1)
    return P
