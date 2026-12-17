# The pieces the Blackwell dressing is made of (bw_dress.py = the rooms, bw_facade.py = the courtyard side).
# Roblox space, WORLD coordinates (= bw_plan). At / W = a spot on a wall: items face -Z, back on z 0, feet on y 0.
from bw_kit import *
import bw_kit, bw_plan as PN, bw_place as BP
import math, random

N_ = 'BwDress'; bw_kit.ROUND = 2
BOXES = {}                                  # room: [(name, x0, x1, top, z0, z1)], written out for Build/BlackwellDress
PL = lambda b=.6, s=0: S('plaster', base=b, up=.06, jit=.03, seed=s)
PT = lambda b=.5, s=0: S('paint', base=b, up=.08, jit=.03, seed=s)
TL = lambda b=.76, s=0: S('tile', base=b, up=.06, jit=.02, seed=s)
OK = lambda b=.34, s=0: S('oak', base=b, up=.12, jit=.04, seed=s)
BR = lambda b=.48, s=0: S('brick', base=b, up=.05, jit=.04, seed=s)
IR = lambda b=.5, s=0: S('iron', base=b, up=.15, jit=.02, seed=s)
BS = lambda b=.55, s=0: S('brass', base=b, up=.2, jit=.02, seed=s)
ST = lambda b=.52, s=0: S('steel', base=b, up=.15, jit=.02, seed=s)
CV = lambda b=.55, s=0: S('canvas', base=b, up=.1, jit=.04, seed=s)
CN = lambda b=.5, s=0: S('concrete', base=b, up=.08, jit=.03, seed=s)
GL = lambda b=.3, s=0: S('glass', base=b, up=.1, jit=0, seed=s)
HG = lambda b=.46, s=0: S('hedge', base=b, up=.1, jit=.05, seed=s)
FWD = (-90, 0, 0)


class At:
    def __init__(s, P, x, y, z, yaw=0): s.P, s.o, s.yaw = P, (x, y, z), yaw
    def _t(s, bm): at(bm, (0, 0, 0), (0, s.yaw, 0)); return at(bm, s.o)
    def add(s, bm, sh, smooth=False): s.P.add(s._t(bm), sh, smooth)
    def b(s, size, pos, sh, bev=0, rot=(0, 0, 0)): s.add(at(box(size, bev), pos, rot), sh)
    def c(s, r, h, pos, sh, n=10, rot=(0, 0, 0), r2=None): s.add(at(cyl(r, h, n, 0, r2), pos, rot), sh, n > 7)
    def t(s, pts, r, sh, n=6): s.add(tube([V(*p) for p in pts], r, n, True, True), sh, True)
    def q(s, w, h, x, y, z, sh): s.add(quad(w, h, 'z', z, x, y), sh)
    def pt(s, x, y, z):
        v = at(box((.1, .1, .1), 0), (x, y, z)); v = s._t(v); n = len(v.verts)
        return tuple(sum(p.co[k] for p in v.verts) / n for k in range(3))
    def put(s, Q, u, out=0.0, y=0.0, yaw=0.0, name=None):
        """an existing kit prop baked in at local u, `out` from the wall; name = it gets a collision box"""
        if out is None:                                                          # its back against the wall, clear of rail and skirting
            c, n = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); out = max(-v[0] * n + v[2] * c for v in Q.solid.V) + .28
        BP.placed(Q, s.pt(u, y, -out), (0, s.yaw + yaw, 0)); M = s.P.solid
        for D in [Q.solid] + list(Q.glow.values()): o = len(M.V); M.V += D.V; M.F += [tuple(i + o for i in f) for f in D.F]; M.UV += D.UV; M.SM += D.SM
        if name: s.solid(name, Q.solid.V)
    def solid(s, name, pts):
        BOXES.setdefault(s.P.name[len(N_):].replace('Items', '').replace('Walls', ''), []).append((name, min(p[0] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts), min(p[2] for p in pts), max(p[2] for p in pts)))
    def hold(s, name, u0, u1, h, d, d0=0.0): s.solid(name, [s.pt(u, y, -z) for u in (u0, u1) for y in (0, h) for z in (d0, d)])


class W(At):
    """one wall of a room: u(world coordinate) = local x"""
    def __init__(s, P, room, side):
        r = PN.ROOM[room]; x0, x1, z0, z1 = r[1:5]; y = r[5]
        o, yaw, s.sg = {'N': ((0, y, z1 - 1), 0, 1), 'S': ((0, y, z0 + 1), 180, -1), 'W': ((x0 + 1, y, 0), -90, 1), 'E': ((x1 - 1, y, 0), 90, -1)}[side]
        At.__init__(s, P, *o, yaw)
    def u(s, w): return w * s.sg
    def span(s, a, b): return tuple(sorted((a * s.sg, b * s.sg)))


# ------------------------------------------------------------------ walls
def pier(a, u, y0, y1, sh, foot, w=1.5, d=.5, cap=None):
    """a pilaster: two-step base, shaft with a raised margin, three-step capital"""
    cap = cap or sh; c = (y0 + y1) / 2
    a.b((w, y1 - y0, d), (u, c, -d / 2), sh)
    a.b((w + .4, 1.1, d + .26), (u, y0 + .55, -(d + .26) / 2), foot); a.b((w + .24, .3, d + .16), (u, y0 + 1.25, -(d + .16) / 2), foot)
    for e in (-1, 1): a.b((.2, y1 - y0 - 3.4, .09), (u + e * (w / 2 - .18), c + .2, -d - .045), cap)
    for y in (y0 + 1.85, y1 - 1.45): a.b((w - .16, .2, .1), (u, y, -d - .05), cap)
    for k, (h, p) in enumerate(((.22, .12), (.3, .24), (.34, .4))): a.b((w + p, h, d + p / 2 + .04), (u, y1 - .9 + (.11, .37, .69)[k], -(d + p / 2 + .04) / 2), cap)


def mould(a, u0, u1, y0, y1, sh, d=.13, w=.24):
    """a raised panel frame: an outer band with a thinner bead inside"""
    for g, ww, dd in ((0, w, d), (w + .05, .1, d * .6)):
        p0, p1, q0, q1 = u0 + g, u1 - g, y0 + g, y1 - g
        for y in (q0 + ww / 2, q1 - ww / 2): a.b((p1 - p0, ww, dd), ((p0 + p1) / 2, y, -dd / 2), sh)
        for x in (p0 + ww / 2, p1 - ww / 2): a.b((ww, q1 - q0 - 2 * ww, dd), (x, (q0 + q1) / 2, -dd / 2), sh)


def flat(a, pts, z, sh):
    """an outline in the wall plane at depth z, facing the room"""
    bm = bmesh.new(); bm.faces.new([bm.verts.new((x, y, z)) for x, y in pts]); bmesh.ops.triangulate(bm, faces=bm.faces); bm.normal_update()
    for f in bm.faces:
        if f.normal.z > 0: f.normal_flip()
    a.add(bm, sh)


def blind(a, u, w, y0, y1, sh, rng):
    """a tall walled-up steel window: deep surround, sill, keystone, glazing bars over black panes, some gone"""
    h = y1 - y0; c = (y0 + y1) / 2
    for e in (-1, 1): a.b((.55, h + .5, .5), (u + e * (w / 2 + .27), c, -.25), sh); a.b((.16, h, .3), (u + e * (w / 2 - .08), c, -.15), IR(.42))
    a.b((w + 1.5, .7, .62), (u, y1 + .35, -.31), sh); a.b((.8, 1.05, .78), (u, y1 + .45, -.39), sh); a.b((w + 1.6, .4, .95), (u, y0 - .2, -.48), sh); a.b((w + 1.0, .3, .5), (u, y0 - .55, -.25), sh)
    a.q(w, h, u, c, -.03, GL(.14)); nx, ny = 3, max(3, round(h / 2.2)); pw, ph = w / nx, h / ny
    for i in range(1, nx): a.b((.13, h, .2), (u - w / 2 + i * pw, c, -.12), IR(.42))
    for j in range(1, ny): a.b((w, .13, .17), (u, y0 + j * ph, -.11), IR(.42))
    for i in range(nx):
        for j in range(ny):
            r = rng.random(); x, y = u - w / 2 + (i + .5) * pw, y0 + (j + .5) * ph
            if r < .16: a.b((pw - .18, ph - .18, .05), (x, y, -.07), GL(.5))
            elif r < .32:
                pts = [(-.5, -.5), (.5, -.5), (.5, rng.uniform(-.3, .1)), (.2, rng.uniform(-.45, -.1)), (-.1, rng.uniform(-.1, .35)), (-.5, rng.uniform(-.4, .1))]
                flat(a, [(x + p * (pw - .16), y + q * (ph - .16)) for p, q in pts], -.08, GL(.58))


def _clip(poly, x0, y0, x1, y1):
    for ax, lim, sg in ((0, x0, 1), (0, x1, -1), (1, y0, 1), (1, y1, -1)):
        out = []
        for k in range(len(poly)):
            p, q = poly[k - 1], poly[k]; dp, dq = (p[ax] - lim) * sg, (q[ax] - lim) * sg
            if (dp >= 0) != (dq >= 0): t = dp / (dp - dq); out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
            if dq >= 0: out.append(q)
        poly = out
        if len(poly) < 3: return []
    return poly


def _ring(a, p, q, zp, zq, sh):
    bm = bmesh.new(); A_ = [bm.verts.new((x, y, zp)) for x, y in p]; B_ = [bm.verts.new((x, y, zq)) for x, y in q]; n = len(p)
    for k in range(n):
        f = bm.faces.new((A_[k], A_[(k + 1) % n], B_[(k + 1) % n], B_[k])); f.normal_update()
        if f.normal.z > 0: f.normal_flip()
    a.add(bm, sh, True)


def broken(a, x, y, rx, ry, seed, skin, z0=0.0, bare=False):
    """plaster (or tile) fallen off in one ragged patch: lifting rim, thick pale edge, scratch coat, brick courses
    (bare = an outside wall: only the outer bricks gone, the rough core behind)"""
    rng = random.Random(seed); n = 40; ph = [rng.uniform(0, 6.28) for _ in range(5)]
    def outline(k, rough):
        out = []
        for i in range(n):
            t = i * math.tau / n; r = 1 + .16 * math.sin(2 * t + ph[0]) + .12 * math.sin(3 * t + ph[1]) + .07 * math.sin(5 * t + ph[2]) + rough * math.sin(11 * t + ph[3]) + rough * .8 * math.sin(17 * t + ph[4])
            out.append((x + math.cos(t) * rx * r * k, y + math.sin(t) * ry * r * k))
        return out
    paint, edge, lip, coat = outline(1.1, .035), outline(1.022, .03), outline(1.0, .03), outline(.87, .05)
    if not bare: _ring(a, paint, edge, z0 - .006, z0 - .13, skin); _ring(a, edge, lip, z0 - .13, z0 - .125, PL(.8)); _ring(a, lip, outline(.985, .03), z0 - .125, z0 - .02, PL(.7)); _ring(a, outline(.99, .03), coat, z0 - .02, z0 - .016, CN(.6))
    flat(a, coat, z0 - .01, CN(.16 if bare else .36)); bw, bh, r, yy = .95, .36, 0, y - ry * 1.4
    while yy < y + ry * 1.4:
        xx = x - rx * 1.5 + (bw / 2 if r % 2 else 0)
        while xx < x + rx * 1.5:
            c = _clip(coat, xx + .025, yy + .025, xx + bw - .025, yy + bh - .025)
            if c and rng.random() > (.4 if bare else .05):
                z = z0 - .055 - rng.uniform(0, .05); bm = bmesh.new(); F_ = [bm.verts.new((px, py, z)) for px, py in c]; K = [bm.verts.new((px, py, z0 - .008)) for px, py in c]; m = len(c)
                try:
                    bm.faces.new(F_)
                    for k in range(m): bm.faces.new((F_[k], F_[(k + 1) % m], K[(k + 1) % m], K[k]))
                    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.normal_update()
                    if bm.faces[:][0].normal.z > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
                    bmesh.ops.triangulate(bm, faces=bm.faces); a.add(bm, BR(rng.choice((.4, .5, .58))))
                except ValueError: pass
            xx += bw
        yy += bh; r += 1


def crumbs(a, u, w, d, sh, rng, n=16):
    """what fell off it, on the floor under the patch"""
    for _ in range(n):
        s = rng.uniform(.14, .5); x = u + rng.gauss(0, w * .3); z = -rng.uniform(.15, 1) ** 1.6 * d - .2
        a.b((s * 1.5, s * .55, s), (x, s * .24, z), rng.choice((sh, BR(.46), PL(.74))), 0, (rng.uniform(-14, 14), rng.uniform(0, 180), rng.uniform(-14, 14)))


def wheel(a, u, y, z, r, sh):
    a.add(at(ring_tube(V(0, 0, 0), r, r * .12, 12, 5, 'Z'), (u, y, z)), sh, True)
    for e in (0, 60, 120): a.b((r * 1.9, r * .15, r * .12), (u, y, z), sh, 0, (0, 0, e))


def pipes(a, u0, u1, y, sh, r=.17, n=2, every=5.0, drop=None):
    """heating mains along a wall on cast brackets, both ends into wall flanges; drop = a leg down to the floor with a valve"""
    u0, u1 = min(u0, u1), max(u0, u1)
    for k in range(n):
        yy = y - k * r * 3.2; z = -.5
        a.t([(u0, yy, -.02), (u0, yy, z + .12), (u0 + .12, yy, z), (u1 - .12, yy, z), (u1, yy, z + .12), (u1, yy, -.02)], r, sh, 8)
        for u in (u0, u1): a.c(r * 1.9, .12, (u, yy, 0), IR(.4), 8, FWD)
    m = max(2, round((u1 - u0) / every))
    for i in range(m):
        u = u0 + (i + .5) * (u1 - u0) / m; a.b((.16, r * 3.2 * n + .3, .1), (u, y - r * 1.6 * (n - 1), -.05), IR(.4))
        for k in range(n): a.b((.14, .1, .74), (u, y - k * r * 3.2 - r - .05, -.37), IR(.4)); a.b((.22, r * 2.5, .1), (u, y - k * r * 3.2, -.5 - r - .03), IR(.4))
    if drop is not None:
        a.t([(drop, y - (n - 1) * r * 3.2, -.5), (drop, .1, -.5)], r, sh, 8); a.c(r * 1.9, .16, (drop, 0, -.5), IR(.4), 8)
        a.c(r * 1.7, .3, (drop, 4.2, -.5), BS(.5), 8); wheel(a, drop, 4.35, -.95, .34, BS(.45)); a.t([(drop, 4.35, -.6), (drop, 4.35, -.95)], .05, BS(.5), 5)


# ------------------------------------------------------------------ ceilings
def ceil(P, room): a = At(P, 0, PN.ROOM[room][5], 0, 0); a.top_ = PN.ROOM[room][6] - .02; return a


def beam(a, axis, c, p0, p1, sh, w=.9, h=.75, trim=None):
    """a cased ceiling beam along x or z, its under-board a step wider"""
    top = a.top_; L, m = p1 - p0, (p0 + p1) / 2; trim = trim or sh
    for hh, ww, y, s in ((h, w, top - h / 2, sh), (.12, w + .3, top - h - .04, trim), (.2, w + .36, top - .1, trim)):
        a.b((L, hh, ww) if axis == 'x' else (ww, hh, L), (m, y, c) if axis == 'x' else (c, y, m), s)


def duct(a, x, z0, z1, y, w=2.0, h=1.4):
    """a riveted sheet duct along z: flanged joints, straps up to the ceiling, two grilles below"""
    L = z1 - z0; n = max(2, round(L / 5))
    for i in range(n):
        c = z0 + (i + .5) * L / n; a.b((w, h, L / n - .06), (x, y, c), ST(.5))
        if i: a.b((w + .24, h + .24, .16), (x, y, z0 + i * L / n), ST(.4))
        for e in (-1, 1): a.b((.1, a.top_ - y + .02, .16), (x + e * (w / 2 + .06), (y + a.top_) / 2, c), IR(.4))
        a.b((w + .24, .1, .16), (x, y - h / 2 - .08, c), IR(.4))
    for z in (z0 + .08, z1 - .08): a.b((w + .5, h + .5, .16), (x, y, z), ST(.4))
    for z in (z0 + L * .28, z0 + L * .72):
        a.b((w - .3, .14, 1.9), (x, y - h / 2 - .1, z), IR(.34))
        for k in range(6): a.b((w - .5, .05, .14), (x, y - h / 2 - .19, z - .75 + k * .3), ST(.5), 0, (28, 0, 0))


def lath(a, x, z, rx, rz, rng, sh):
    """a hole in a plaster ceiling: ragged pale edge, the laths bare behind it, two flaps hanging"""
    T_ = a.top_; n = 26; ph = [rng.uniform(0, 6.28) for _ in range(3)]
    def o(k):
        out = []
        for i in range(n):
            t = i * math.tau / n; r = k * (1 + .16 * math.sin(2 * t + ph[0]) + .1 * math.sin(5 * t + ph[1])); out.append((x + math.cos(t) * rx * r, z + math.sin(t) * rz * r))
        return out
    def down(bm, s_):
        bm.normal_update()
        for f in bm.faces:
            if f.normal.y > 0: f.normal_flip()
        a.add(bm, s_)
    def ring(p, q, y0, y1, s_):
        bm = bmesh.new(); A_ = [bm.verts.new((u, y0, v)) for u, v in p]; B_ = [bm.verts.new((u, y1, v)) for u, v in q]
        for k in range(n): bm.faces.new((A_[k], A_[(k + 1) % n], B_[(k + 1) % n], B_[k]))
        down(bm, s_)
    ring(o(1.12), o(1.02), T_, T_ - .2, sh); ring(o(1.02), o(.97), T_ - .2, T_ - .03, PL(.78))
    bm = bmesh.new(); bm.faces.new([bm.verts.new((p, T_ - .03, q)) for p, q in o(.98)]); bmesh.ops.triangulate(bm, faces=bm.faces); down(bm, CN(.14))
    hole = o(.95); zz = z - rz * 1.3
    while zz < z + rz * 1.3:
        c = _clip(hole, x - rx * 2, zz, x + rx * 2, zz + .2)
        if c and rng.random() > .14:
            # the slat is as wide as the hole along BOTH its edges (user 2026-12-17: the first and last slats stuck out past the hole)
            e0, e1 = _clip(hole, x - rx * 2, zz + .01, x + rx * 2, zz + .03), _clip(hole, x - rx * 2, zz + .17, x + rx * 2, zz + .19)
            p0 = max(min(p[0] for p in e) for e in (e0, e1)) + .06 if e0 and e1 else 0
            p1 = min(max(p[0] for p in e) for e in (e0, e1)) - .06 if e0 and e1 else 0
            if rng.random() < .25: p1 = p0 + (p1 - p0) * rng.uniform(.3, .7)
            r_ = rng.uniform(-1.5, 1.5)
            if p1 - p0 > .5: a.b((p1 - p0, .06, .17), ((p0 + p1) / 2, T_ - .09, zz + .1), OK(.55), 0, (0, 0, r_))
        zz += .36
    for k, (dx, dz, t) in enumerate(((rx * .95, 0, -38), (-rx * .85, rz * .4, 30))): a.b((1.7, .12, 1.3 - k * .4), (x + dx, T_ - .5 + k * .12, z + dz), sh, 0, (6, k * 20, t))


# ------------------------------------------------------------------ cloth, racks
def cloth(a, u, y, w, h, sh, rng, z=-.4, n=5):
    """hanging cloth: gathers of different length"""
    for k in range(n):
        x = u - w / 2 + (k + .5) * w / n; hh = h - rng.uniform(0, .25)
        a.add(hull([V(x + e * w / n * (.46 if t else .62), y - (0 if t else hh), z + f * (.07 if t else .15) + (.07 if k % 2 else -.07)) for e in (-1, 1) for f in (-1, 1) for t in (0, 1)]), sh)


def shelf(a, u, w, h, sh, d=1.6, n=4, fill=None, name='Shelf'):
    """an open rack of posts and boards; fill(a, u, y, w, d) dresses each board"""
    for e in (-1, 1):
        for z in (-.12, -d + .12): a.b((.18, h, .18), (u + e * (w / 2 - .1), h / 2, z), sh)
        a.b((.1, .14, d - .3), (u + e * (w / 2 - .1), h - .4, -d / 2), sh)
    for k in range(n):
        y = .5 + k * (h - .9) / (n - 1); a.b((w, .12, d), (u, y, -d / 2), sh); a.b((w, .26, .08), (u, y + .02, -d + .03), sh)
        if fill: fill(a, u, y + .06, w - .5, d)
    a.hold(name, u - w / 2, u + w / 2, h, d)


def linen(rng):
    def f(a, u, y, w, d):
        x = u - w / 2 + .1
        while x < u + w / 2 - .9:
            m = rng.choice((0, 2, 3, 4)); ww = min(rng.uniform(1.0, 1.3), u + w / 2 - x)
            for i in range(m): a.b((ww, .24, d * .72), (x + ww / 2, y + .13 + i * .25, -d / 2), rng.choice((CV(.8), CV(.66), CV(.8))), 0, (0, rng.uniform(-5, 5), 0))
            x += ww + rng.uniform(.1, .5)
    return f
