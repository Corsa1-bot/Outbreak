# Last Stop v2 prop kit, part 8: remodelled cars + diner (user 2026-11-25). Cars: lofted body (crease, hood crown, cut
# arches with lips), curved glasshouse you can look into (seats, dash, wheel), curved chrome bumpers, recessed lights.
# Paint = the 'teal' ramp only, so Build/Remodel can colour each car; wrecks are made in Studio (sunk, burnt, no glass).
import bpy
from ls_props7 import *

PAINT = S('teal', base=.5, up=0, jit=0)
DARK = S('rubber', base=.22, up=0, jit=0)
CHROME = S('steel', base=.82, up=.12, jit=0)


_lathe = lathe


def lathe(prof, sides=12, closed=False, rot0=0.0):
    """kit lathe, faces outward: the profile runs bottom to top on an outer wall (recalc guesses wrong on open ones)"""
    bm = _lathe(prof, sides, closed, rot0); bm.normal_update(); s = 0
    for f in bm.faces:
        c = f.calc_center_median(); rad = V(c.x, 0, c.z); rad = rad.normalized() if rad.length > 1e-6 else V(0, 0, 0)
        ys = [(v.co.y, math.hypot(v.co.x, v.co.z)) for v in f.verts]
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            want = {(round(y0, 3), round(r0, 3)), (round(y1, 3), round(r1, 3))}
            if {(round(y, 3), round(q, 3)) for y, q in ys} <= want:
                n = rad * (y1 - y0) + V(0, r0 - r1, 0)
                s += f.normal.dot(n) * f.calc_area(); break
    if s < 0: bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    return bm


def grid(rings, cap0=False, cap1=False, out=None):
    """skin between rings of equal length (open profiles); faces turned away from `out` (a point inside)"""
    bm = bmesh.new()
    R = [[bm.verts.new(p) for p in r] for r in rings]
    for a, b in zip(R, R[1:]):
        for i in range(len(a) - 1):
            try: bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
            except ValueError: pass
    if cap0: bm.faces.new(R[0])
    if cap1: bm.faces.new(R[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if out is not None:
        bm.normal_update()
        s = sum((f.calc_center_median() - out).dot(f.normal) * f.calc_area() for f in bm.faces)
        if s < 0: bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    return bm


def lerp_tab(tab, z):
    for (z0, v0), (z1, v1) in zip(tab, tab[1:]):
        if z <= z1:
            t = max(0, min(1, (z - z0) / (z1 - z0)))
            return v0 + (v1 - v0) * t
    return tab[-1][1]


def wheel2(P, x, y, z, side, lod):
    r, hw = 1.2, .42
    n = (12, 8, 7)[lod]
    prof = [(.72, -hw), (1.16, -hw * .8), (1.2, 0), (1.16, hw * .8), (.74, hw)] if lod < 1 else [(1.15, -hw), (1.2, 0), (1.12, hw), (.74, hw)]
    hub = [(.76, hw * .92), (.66, hw * .5), (.32, hw * .62), (.2, hw * .95), (0, hw)] if lod < 1 else [(.76, hw * .92), (.6, hw * .5), (.2, hw * .9), (0, hw)] if lod < 2 else [(.76, hw * .92), (.6, hw * .5), (0, hw * .9)]
    for pr, sh, sm in ((prof, S('rubber', base=.45, up=.1, jit=0), True), (hub, S('steel', base=.72, up=.1, jit=0), False)):
        P.add(at(at(lathe(pr, n), (0, 0, 0), (0, 0, -90 if side > 0 else 90)), (x, y, z)), sh, sm)


def car2(kind='sedan', lod=0):
    P = Prop('CarB_%s_l%d' % (kind, lod))
    Ln = {'sedan': 16.4, 'wagon': 16.4, 'pickup': 17.6}[kind]; h = Ln / 2; W = 3.1
    zf, zr, ar, ay = -h + 3.15, h - 3.4, 1.42, 1.08
    cowl = -h + 5.1                                                           # base of the windscreen
    top = [(-h, 2.3), (-h + .35, 2.52), (-h + 2, 2.7), (cowl, 2.86), (h - 3.6, 2.86), (h - 1.2, 2.78), (h - .3, 2.66), (h, 2.5)]
    wid = [(-h, 2.72), (-h + .3, 2.92), (-h + 1.6, 3.05), (0, W), (h - 1.6, 3.06), (h - .3, 2.94), (h, 2.78)]
    an = (8, 5, 4)[lod]
    def arch(zc): return [zc - math.cos(math.pi * k / an) * ar for k in range(an + 1)]
    zs = sorted(set([round(v, 3) for v in [-h, -h + .3, -h + 1.0] + arch(zf) + [cowl] + ([0] if lod < 2 else []) + arch(zr) + [h - 1.0, h - .3, h]]))
    def low(z):
        y = .78 + (.35 * max(0, (abs(z) - (h - .9)) / .9))
        for zc in (zf, zr):
            if abs(z - zc) < ar - 1e-3: y = max(y, ay + math.sqrt(ar * ar - (z - zc) ** 2))
        return y
    rings = []
    for z in zs:
        w, yt, yb = lerp_tab(wid, z), lerp_tab(top, z), low(z)
        yc = max(1.92, yb + .03)
        pts = [(w * .955 if yb < 1.2 else w, yb)]
        if lod == 0: pts.append((w * .99, (yb + yc) / 2))
        pts += [(w + .035, min(yc, yt - .25)), (w * .985, max(yt - .2, min(yc, yt - .25) + .02)), (w * .9, yt - .02)]
        if lod < 2: pts.append((w * .5, yt + .05))
        pts.append((0, yt + .07))
        rings.append([V(x, y, z) for x, y in pts] + [V(-x, y, z) for x, y in pts[-2::-1]])
    P.add(grid(rings, True, True, V(0, 1.8, 0)), PAINT, lod < 2)
    B(P, (5.4, .25, Ln - 1.2), (0, .86, 0), 'rubber', 0, base=.12)
    for zc in (zf, zr):                                                        # dark wells: inner wall + arch roof, chrome lips
        P.add(at(box((4.2, 1.75, ar * 2 - .1), 0), (0, 1.7, zc)), S('rubber', base=.1, up=0, jit=0))
        for sx in (-1, 1):
            a_ = [math.pi * k / an for k in range(an + 1)]
            P.add(grid([[V(sx * 2.05, ay + math.sin(a) * ar, zc - math.cos(a) * ar) for a in a_], [V(sx * 3.06, ay + math.sin(a) * ar, zc - math.cos(a) * ar) for a in a_]], out=V(sx * 2.5, 6, zc)), S('rubber', base=.1, up=0, jit=0))
            if lod < 2: T(P, [V(sx * 3.1, ay + math.sin(a) * (ar + .03), zc - math.cos(a) * (ar + .03)) for a in a_], .07, 'steel', 3, .7, cap=False)
            wheel2(P, sx * 2.62, 1.2, zc, sx, lod)
    # ---- glasshouse: belt, shoulder, roof edge
    if kind == 'sedan': z0, z1, t0, t1, yr = cowl - .1, h - 3.3, cowl + 2.25, h - 5.5, 4.62
    elif kind == 'wagon': z0, z1, t0, t1, yr = cowl - .1, h - .75, cowl + 2.25, h - 1.5, 4.72
    else: z0, z1, t0, t1, yr = cowl - .1, cowl + 4.35, cowl + 1.7, cowl + 3.95, 4.95
    yb = 2.84
    def loop(x, za, zb, y, bow):
        m = (za + zb) / 2 + (0 if kind != 'wagon' else -.6)
        half = [(0, za - bow), (x * .62, za - bow * .7), (x, za + .12), (x + .04, m), (x, zb - .12), (x * .62, zb + bow * .6), (0, zb + bow)]
        return [V(a, y, z) for a, z in half] + [V(-a, y, z) for a, z in half[-2::-1]]
    mid = .55
    L0, L1, L2 = loop(2.82, z0, z1, yb, .3), loop(2.62, z0 + (t0 - z0) * mid, z1 + (t1 - z1) * mid, yb + (yr - yb) * mid, .26), loop(2.28, t0, t1, yr - .06, .18)
    ctr = V(0, 3.4, (z0 + z1) / 2)
    P.add(grid([L0, L1, L2] if lod < 2 else [L0, L2], out=ctr), S('glass', base=.42, up=0, jit=0), True)
    L3 = [V(p.x * .72, yr + .12, (t0 + t1) / 2 + (p.z - (t0 + t1) / 2) * .78) for p in L2]
    L2o = [V(p.x * 1.03, p.y - .05, (t0 + t1) / 2 + (p.z - (t0 + t1) / 2) * 1.04) for p in L2]
    P.add(grid([L2o, [V(p.x * .98, yr + .04, p.z) for p in L2], L3], False, True, V(0, 3, (t0 + t1) / 2)), PAINT, lod < 2)
    n = len(L0)
    posts = [2, 10, 4, 8] + ([3, 9] if kind != 'pickup' else [])
    for i in posts:                                                            # A / B / C pillars
        P.add(tube([L0[i] * 1.005, L1[i] * 1.005, L2[i]] if lod < 2 else [L0[i], L2[i]], .13 if i not in (3, 9) else .1, 4 if lod == 0 else 3, False, False), PAINT)
    if lod == 0: T(P, [p + V(0, .03, 0) for p in L2o], .05, 'steel', 4, .8, cap=False)                   # drip rail
    T(P, [p + V(0, .02, 0) for p in L0], .055 if lod < 2 else .07, 'steel', 3, .75, cap=False)                    # belt trim
    # ---- inside: benches, dash, wheel
    if lod < 2:
        seats = [cowl + 2.9] + ([cowl + 5.8] if kind != 'pickup' else [])
        for z in seats:
            P.add(at(rbox((4.5, .5, 1.5), .16, 1) if lod == 0 else box((4.5, .5, 1.5), 0), (0, 2.55, z)), S('laminate', base=.35, up=.1, jit=0))
            P.add(at(rbox((4.5, 1.5, .5), .16, 1) if lod == 0 else box((4.5, 1.5, .5), 0), (0, 3.2, z + .75), (-12, 0, 0)), S('laminate', base=.42, up=.1, jit=0))
        P.add(at(box((4.8, .4, .7), .0), (0, 2.85, cowl + .85)), DARK)
        c = V(-1.15, 3.1, cowl + 1.65)
        P.add(tube([c + V(math.cos(a) * .48, math.sin(a) * .42, math.sin(a) * .2) for a in [k * math.tau / 8 for k in range(9)]], .05, 3, False, False), DARK)
    # ---- bumpers: curved, wrapped round the corners
    for s in (-1, 1):
        z = s * (h + .12); sg = -s
        pl = [(-3.16, sg * 1.15), (-3.08, sg * .35), (-2.5, sg * .06), (0, -sg * .06), (2.5, sg * .06), (3.08, sg * .35), (3.16, sg * 1.15)]
        pts = [V(x, 1.12, z + d) for x, d in (pl if lod < 2 else pl[::2])]
        sec = [V(p.x, 0, 0) for p in pts]
        P.add(grid([[p + V(0, -.26, 0) for p in pts], [V(p.x * 1.02, p.y - .1, p.z + s * .12) for p in pts], [V(p.x * 1.02, p.y + .12, p.z + s * .12) for p in pts], [p + V(0, .26, 0) for p in pts]], out=V(0, 1.12, 0)), CHROME, False)
        if lod == 0: T(P, [V(p.x * 1.03, 1.13, p.z + s * .15) for p in pts], .05, 'rubber', 3, .3, cap=False)
        if lod == 0:
            for x in (-1.3, 1.3): P.add(at(box((.28, .7, .3), 0), (x, 1.14, z + s * .16)), CHROME)
        P.add(at(box((1.15, .5, .05), 0), (0, 1.12 if s < 0 else 1.75, s * (h + (.28 if s < 0 else .04)))), S('cream', base=.75, up=0, jit=0))
    # ---- nose: recessed grille, framed lamps
    zn = -h - .02
    P.add(at(box((3.1, .72, .1), 0), (0, 1.86, zn)), S('rubber', base=.08, up=0, jit=0))
    for k in range((5, 3, 0)[lod]): P.add(at(box((3.0, .045, .08), 0), (0, 1.6 + k * (.13 if lod == 0 else .26), zn - .06)), CHROME)
    if lod < 2:
        for y in (1.48, 2.24): P.add(at(box((3.25, .07, .14), 0), (0, y, zn - .05)), CHROME)
    for sx in (-1, 1):
        P.add(at(box((.98, .72, .16), 0), (sx * 2.2, 1.88, zn)), CHROME)
        P.add(at(box((.8, .54, .04), 0), (sx * 2.2, 1.88, zn - .08)), DARK)
        P.add(at(box((.66, .42, .06), 0), (sx * 2.2, 1.88, zn - .1)), S('cream', base=.9, up=0, jit=0))
        if lod < 2: P.add(at(box((.5, .22, .06), 0), (sx * 2.2, 1.36, zn + .02)), S('yellow', base=.5, up=0, jit=0))
        P.add(at(box((1.15, .52, .1), 0), (sx * 2.1, 2.05, h + .02)), S('red', base=.42, up=0, jit=0))
        if lod == 0: P.add(at(box((.3, .4, .06), 0), (sx * 1.85, 2.05, h + .08)), S('cream', base=.7, up=0, jit=0))
        # flank: rub strip, seams, handles, mirror
        if lod < 2:
            T(P, [V(sx * 3.13, 1.62, z) for z in (zf + ar + .25, 0, zr - ar - .25)], .06, 'steel', 3, .7)
            doors = (cowl + .6, cowl + 3.2, cowl + 6.0) if kind != 'pickup' else (cowl + .6, cowl + 4.0)
            for z in doors:
                if abs(z - zr) > ar + .1 and abs(z - zf) > ar + .1:
                    w = lerp_tab(wid, z)
                    P.add(grid([[V(sx * (w * .975 + .012), .95, z + d), V(sx * (w + .05), 1.93, z + d), V(sx * (w * .99 + .02), 2.62, z + d)] for d in (-.03, .03)], out=V(0, 1.8, z)), S('rubber', base=.15, up=0, jit=0))
            for z in doors[1:]:
                P.add(at(box((.12, .14, .55), 0), (sx * 3.13, 2.36, z - .55)), CHROME)
            T(P, spline([(sx * 2.8, 2.95, cowl + 1.0), (sx * 3.05, 3.05, cowl + .95), (sx * 3.25, 3.2, cowl + .95)], 3), .05, 'steel', 3, .6)
            P.add(at(box((.5, .4, .28), .0 if lod else .06), (sx * 3.35, 3.3, cowl + .95)), PAINT)
    if lod < 2:
        for x in (-.9, .9): T(P, [V(x - .6, 2.96, cowl - .25), V(x + .55, 3.22, cowl + .12)], .03, 'rubber', 3, .2)              # wipers
        T(P, [V(-1.9, .75, h - 1.2), V(-1.9, .72, h + .25)], .12, 'steel', 5, .4)                                                # exhaust
    if lod == 0:                                                               # hood seams + ornament, fuel cap, aerial
        for sx in (-1, 1): P.add(grid([[V(sx * x, lerp_tab(top, z) + .045, z) for z in (-h + .5, -h + 2.5, cowl - .5)] for x in (2.3, 2.36)], out=V(0, 0, 0)), DARK)
        P.add(at(lathe([(.26, 0), (.26, .05), (.2, .08), (0, .08)], 8), (3.07, 2.3, zr + 1.9 if zr + 1.9 < h - .4 else zr), (0, 0, -90)), CHROME)
        T(P, spline([(2.55, 2.8, cowl - .7), (2.58, 3.8, cowl - .5), (2.5, 4.8, cowl - .2)], 4), .02, 'rubber', 3, .4)
    if kind == 'pickup':
        zb0, zb1 = cowl + 4.75, h - .08; m, ln = (zb0 + zb1) / 2, zb1 - zb0
        for sx in (-1, 1):
            P.add(at(rbox((.3, 1.15, ln), .1, 1), (sx * 2.88, 3.3, m)), PAINT)
            if lod < 2: T(P, [V(sx * 2.88, 3.92, zb0 + .1), V(sx * 2.88, 3.92, zb1 - .1)], .09, 'steel', 4, .55)
        P.add(at(rbox((5.6, 1.15, .28), .1, 1), (0, 3.3, zb1 - .1)), PAINT)
        P.add(at(rbox((5.6, 1.3, .22), .08, 1), (0, 3.35, zb0)), PAINT)
        P.add(at(box((5.5, .06, ln), 0), (0, 2.96, m)), DARK)
        if lod < 2:
            for k in range(4): P.add(at(box((.18, .07, ln - .3), 0), (-1.8 + k * 1.2, 3.02, m)), S('rubber', base=.5, up=0, jit=0))
    if kind == 'wagon' and lod < 2:
        for sx in (-1, 1): T(P, spline([(sx * 1.7, 4.8, t0 + 1), (sx * 1.7, 5.05, t0 + 1.3), (sx * 1.7, 5.05, t1 - 1.3), (sx * 1.7, 4.8, t1 - 1)], 6), .06, 'steel', 4, .8)
        for z in (t0 + 2.2, t1 - 2.2): T(P, [V(-1.7, 5.05, z), V(1.7, 5.05, z)], .05, 'steel', 4, .8)
    return P


def cruiser2():
    P = car2('sedan', 1); P.name = 'CarB_cruiser_l1'
    P.add(at(rbox((4.0, .22, .9), .08, 1), (0, 4.88, -.2)), S('steel', base=.35, up=0, jit=0))
    for sx, key in ((-1, 'emerg'), (1, 'neon')): P.gadd(at(rbox((1.6, .36, .75), .12, 1), (sx * 1.1, 5.14, -.2)), key)
    for sx in (-1, 1):
        P.add(grid([[V(sx * 3.06, .95, z), V(sx * 3.16, 1.93, z), V(sx * 3.09, 2.6, z)] for z in (-1.9, .3, 2.6)], out=V(0, 1.8, 0)), S('cream', base=.9, up=0, jit=0))
        T(P, spline([(sx * 1.5, .8, -8.4), (sx * 1.5, 1.2, -8.75), (sx * 1.5, 2.1, -8.7), (sx * 1.35, 2.5, -8.5)], 6), .12, 'steel', 5, .35)
    for y in (1.3, 2.1): T(P, [V(-2.6, y, -8.75), V(2.6, y, -8.75)], .1, 'steel', 5, .35)
    P.add(at(lathe([(.2, 0), (.22, .25), (.12, .35), (0, .36)], 8), (-2.9, 3.1, -2.6), (-90, 0, 0)), CHROME)
    return P


def lift2(y=4.6):
    """two-post lift with a sedan up (replaces Lift_car): rounded columns, cable guards, swing arms under the sills"""
    P = Prop('LiftB')
    for sx in (-1, 1):
        x = sx * 5.6
        P.add(at(rbox((1.8, .3, 2.2), .08, 1), (x, .15, 0)), S('steel', base=.4, up=.1, jit=0))
        P.add(at(prism_z([(-.5, -.65), (.5, -.65), (.5, .65), (-.5, .65)], -.01, .01), (0, -9, 0)), DARK) if False else None
        P.add(at(rbox((.95, 12.0, 1.3), .16, 1), (x, 6.2, 0)), S('red', base=.5, up=.05, jit=0))
        P.add(at(box((.2, 11.6, .5), 0), (x - sx * .42, 6.2, 0)), S('rubber', base=.1, up=0, jit=0))
        P.add(at(rbox((.7, 2.0, 1.1), .12, 1), (x - sx * .75, y - .2, 0)), S('steel', base=.55, up=.1, jit=0))
        for k in range(4): bolt(P, x + (-.7 if k % 2 else .7), .3, -.85 if k < 2 else .85, .1)
        for z in (-1, 1):
            a, e = V(x - sx * .9, y - .35, z * .3), V(sx * 2.6, y - .2, z * 3.1)
            P.add(tube([a, a.lerp(e, .5) + V(0, -.03, 0), e], [.26, .22, .18], 5, True, True), S('steel', base=.6, up=.1, jit=0))
            P.add(at(lathe([(.42, -.2), (.45, .05), (.4, .25), (0, .25)], 8), tuple(e + V(0, .15, 0))), S('rubber', base=.3, up=.1, jit=0))
    P.add(at(rbox((12.2, .6, .8), .15, 1), (0, 12.4, 0)), S('red', base=.45, up=.05, jit=0))
    P.add(at(rbox((.9, 1.7, 1.0), .15, 1), (6.55, 3.2, .4)), S('blue', base=.45, up=.1, jit=0))
    P.add(at(lathe([(.42, 0), (.46, .1), (.46, .8), (.4, .9), (0, .95)], 8), (6.55, 4.05, .4)), S('steel', base=.5, up=.1, jit=0), True)
    T(P, spline([(6.3, 4.9, .4), (6.2, 8, .7), (5.9, 11.5, .5), (4, 12.0, .4), (0, 11.95, .35), (-5.4, 11.9, .3)], 8), .06, 'rubber', 4, .3)
    car2_at = car2('sedan', 1)
    for i, (x, yy, z) in enumerate(car2_at.solid.V): car2_at.solid.V[i] = (x, yy + y - .75, z)
    P.solid.merge(car2_at.solid)
    return P


# ------------------------------------------------------------------ diner
def cushion(P, w, hgt, d, loc, rot, channels, col=('red', .46)):
    """vinyl pad with rounded vertical channels (front face -Z), thickness d"""
    s = Sub(); n = channels * 2
    front = [V(-w / 2 + w * k / n, 0, -d / 2 - (.2 if k % 2 else .02)) for k in range(n + 1)]
    rows = [(0, .12), (.12, 0), (hgt - .14, 0), (hgt, .16)]
    s.add(grid([[V(p.x, y, -d / 2 + .1) if k in (0, len(rows) - 1) else V(p.x, y, p.z + inn) for p in front] for k, (y, inn) in enumerate(rows)], out=V(0, hgt / 2, 5)), S(col[0], base=col[1], up=.12, jit=0), True)
    s.add(at(rbox((w, hgt, d), .1, 1), (0, hgt / 2, .06)), S(col[0], base=col[1] - .06, up=.1, jit=0))
    s.emit(P, loc, [rot])


def booth2():
    P = Prop('Booth_b')
    for zs in (-1, 1):
        z = zs * 3.1; yw = 0 if zs > 0 else 180
        P.add(at(rbox((5.0, 1.35, 1.75), .1, 1), (0, .78, z)), S('cream', base=.5, up=.05, jit=0))
        P.add(at(box((5.04, .3, 1.79), 0), (0, .16, z)), S('rubber', base=.3, up=0, jit=0))
        seat = rbox((5.0, .42, 1.95), .18, 1); P.add(at(seat, (0, 1.62, z - zs * .08)), S('red', base=.5, up=.12, jit=0), True)
        P.add(at(box((5.04, .08, .06), 0), (0, 1.36, z - zs * .92)), CHROME)
        cushion(P, 4.9, 2.7, .5, (0, 1.75, z + zs * .68), (0, yw, 0), 6)
        P.add(tube([V(-2.5, 4.48, z + zs * .74), V(2.5, 4.48, z + zs * .74)], .14, 6, True, True), CHROME, True)
        for x in (-2.52, 2.52): P.add(at(box((.1, 2.9, .8), 0), (x, 2.95, z + zs * .72)), S('cream', base=.5, up=.05, jit=0))
    P.add(at(lathe([(.95, 0), (.9, .08), (.3, .16), (.17, .4), (.15, 2.2), (.4, 2.36), (.9, 2.4)], 10), (0, 0, 0)), CHROME, True)
    top = [(x, zz) for x, zz in [(-2.1, -1.35), (2.1, -1.35), (2.28, -1.15), (2.28, 1.15), (2.1, 1.35), (-2.1, 1.35), (-2.28, 1.15), (-2.28, -1.15)]]
    for y0, y1, g, sh in ((2.38, 2.52, 1.0, CHROME), (2.52, 2.57, .985, S('laminate', base=.68, up=0, jit=0))):
        P.add(grid([[V(x * g, y, zz * g) for x, zz in top + top[:1]] for y in (y0, y1)], False, True, V(0, (y0 + y1) / 2, 0)), sh)
    _table_set(P, 1.45, 2.57, 0)
    return P


def _table_set(P, x, y, z, menu=True):
    P.add(at(rbox((.5, .62, .42), .08, 1), (x, y + .31, z)), CHROME)
    P.add(at(box((.36, .08, .44), 0), (x, y + .45, z - .01)), S('cream', base=.9, up=0, jit=0))
    for k, c in enumerate(('red', 'yellow')):
        P.add(at(lathe([(.13, 0), (.13, .42), (.06, .52), (.03, .72)], 6), (x - .42 + k * .0, y, z - .22 + k * .42)), S(c, base=.5, up=.2, jit=0), True)
    if menu: P.add(at(box((.05, .75, .55), 0), (x + .36, y + .38, z), (0, 0, -8)), S('cream', base=.8, up=0, jit=0))


def counter2(L=15.0):
    P = Prop('DinerCounter_b'); H = 3.5
    B(P, (L, .4, 2.0), (0, .2, .35), 'rubber', 0, base=.4)
    n = 10; w = L / n
    front = []
    for k in range(n * 3 + 1):                                                 # padded front: shallow scallops
        t = k / 3 % 1
        front.append(V(-L / 2 + L * k / (n * 3), 0, -.68 - (.0 if k % 3 == 0 else .16)))
    P.add(grid([[V(p.x, .4, p.z + .1) for p in front], [V(p.x, .62, p.z) for p in front], [V(p.x, 2.95, p.z) for p in front], [V(p.x, 3.15, p.z + .1) for p in front]], out=V(0, 1.8, 6)), S('steel', base=.7, up=.1, jit=0), True)
    B(P, (L, 2.9, 1.9), (0, 1.8, .4), 'cream', 0, base=.5)
    for y in (.56, 3.04): P.add(tube([V(-L / 2 - .02, y, -.86), V(L / 2 + .02, y, -.86)], .07, 4, True, True), CHROME)
    e = [V(-L / 2, 0, 1.4)] + [V(-L / 2 - .12 - math.sin(a) * .25, 0, -.95 - math.cos(a) * .55 + .1) for a in [math.pi / 2 - k * math.pi / 8 for k in range(5)]]
    edge = e + [V(-p.x, 0, p.z) for p in e[::-1]]
    P.add(grid([[V(p.x, y, p.z) for p in edge] for y in (H - .2, H - .02)], out=V(0, H - .1, .2)), CHROME, True)
    P.add(grid([[V(p.x * .995, H - .02, p.z) for p in edge], [V(p.x * .97, H + .05, p.z * .97) for p in edge]], False, True, V(0, 2, 0)), S('red', base=.42, up=0, jit=0))
    for k in range(6):                                                         # stools: domed seats, flared feet, foot rings
        x = -L / 2 + 1.6 + k * (L - 3.2) / 5
        P.add(at(lathe([(.72, 0), (.66, .09), (.14, .3), (.12, 2.05), (.74, 2.24)], 8), (x, 0, -2.35)), CHROME, True)
        P.add(at(lathe([(.74, 2.22), (.81, 2.34), (.76, 2.54), (.5, 2.66), (0, 2.7)], 8), (x, 0, -2.35)), S('red', base=.5, up=.15, jit=0), True)
        P.add(tube([V(x + math.cos(a) * .42, .85, -2.35 + math.sin(a) * .42) for a in [j * math.tau / 6 for j in range(7)]], .05, 3, False, False), CHROME)
    _table_set(P, -3.4, H + .05, -.4); _table_set(P, 3.6, H + .05, -.4)
    # pie stand under a glass dome, coffee cups, register
    P.add(at(lathe([(.5, 0), (.12, .08), (.1, .4), (.95, .46), (.95, .52), (0, .52)], 10), (.2, H + .05, .1)), CHROME, True)
    P.add(at(lathe([(.7, .52), (.74, .7), (.6, .84), (0, .86)], 10), (.2, H + .05, .1)), S('laminate', base=.6, up=.1, jit=0), True)
    P.add(at(lathe([(.88, .53), (.88, .9), (.7, 1.25), (0, 1.5)], 10), (.2, H + .05, .1)), S('glass', base=.6, up=0, jit=0), True)
    P.add(at(lathe([(.12, 1.49), (.14, 1.58), (0, 1.66)], 6), (.2, H + .05, .1)), CHROME)
    for x, z in ((-5.6, -.5), (-5.1, -.2), (5.4, -.5)):
        P.add(at(lathe([(0, 0), (.2, 0), (.28, .4), (.24, .4), (.16, .05)], 8), (x, H + .05, z)), S('cream', base=.85, up=.1, jit=0), True)
    cr = V(6.1, H + .05, .55)
    P.add(at(prism_x([(-.7, 0), (.7, 0), (.7, 1.35), (.3, 1.45), (-.35, .75), (-.7, .6)], -.75, .75), tuple(cr)), S('steel', base=.5, up=.15, jit=0))
    for r_ in range(3):
        for c_ in range(4): P.add(at(box((.22, .08, .12), 0), (cr.x - .45 + c_ * .3, cr.y + .68 + r_ * .1, cr.z - .5 + r_ * .13)), S('cream', base=.85, up=0, jit=0))
    P.add(at(box((1.0, .42, .12), 0), (cr.x, cr.y + 1.55, cr.z + .45)), DARK)
    P.gadd(at(box((.8, .22, .02), 0), (cr.x, cr.y + 1.56, cr.z + .38)), 'display')
    return P


def jukebox2():
    P = Prop('JukeboxB'); W, D = 1.55, .85
    def arch(w, y0, yc, n=8): return [(-w, y0)] + [(-w * math.cos(math.pi * k / n), yc + w * math.sin(math.pi * k / n)) for k in range(n + 1)] + [(w, y0)]
    P.add(at(prism_z(arch(W, .25, 3.45), -D, D), (0, 0, 0)), S('laminate', base=.4, up=.1, jit=0))
    P.add(at(rbox((3.3, .4, 1.9), .12, 1), (0, .2, 0)), CHROME)
    for w, r, key in ((1.42, .075, 'amber'), (1.16, .06, 'neon')):                # two lit tubes round the arch
        pts = [V(-w, .55, -D - .06)] + [V(-w * math.cos(math.pi * k / 10), 3.45 + w * math.sin(math.pi * k / 10), -D - .06) for k in range(11)] + [V(w, .55, -D - .06)]
        P.gadd(tube(pts, r, 5, True, True), key)
        pts2 = [V(p.x * 1.1, p.y if p.y < 3.4 else 3.45 + (p.y - 3.45) * 1.1, p.z + .05) for p in pts]
        P.add(tube(pts2, .05, 4, False, False), CHROME)
    P.add(at(prism_z(arch(.98, 2.7, 3.45), -.03, .03), (0, 0, -D - .04)), S('glass', base=.55, up=0, jit=0))
    P.add(at(box((1.9, .5, .3), 0), (0, 2.95, -D + .02)), S('cream', base=.8, up=0, jit=0))
    for k in range(5): P.add(at(box((.3, .34, .04), 0), (-.72 + k * .36, 2.97, -D - .14)), S('red' if k % 2 else 'cream', base=.6, up=0, jit=0))
    P.add(at(rbox((2.3, .42, .55), .1, 1), (0, 2.5, -D - .18), (-18, 0, 0)), CHROME)
    for k in range(8): P.add(at(box((.14, .06, .16), 0), (-.84 + k * .24, 2.72, -D - .3), (-18, 0, 0)), S('red', base=.6, up=0, jit=0))
    P.add(at(prism_z([(-.95, .6), (.95, .6), (.95, 1.9), (.6, 2.2), (-.6, 2.2), (-.95, 1.9)], -.04, .04), (0, 0, -D - .03)), S('rubber', base=.15, up=0, jit=0))
    for k in range(5):                                                          # fan grille
        a = math.radians(-50 + k * 25)
        P.add(tube([V(0, .65, -D - .1), V(math.sin(a) * 1.0, .65 + math.cos(a) * 1.35, -D - .1)], .05, 3, False, False), CHROME)
    P.add(at(lathe([(.3, 0), (.3, .06), (.15, .14), (0, .14)], 10), (0, .75, -D - .08), (-90, 0, 0)), CHROME, True)
    for sx in (-1, 1): P.add(at(box((.06, 2.6, 1.3), 0), (sx * (W + .01), 1.7, 0)), S('teal', base=.35, up=0, jit=0))
    return P


def pendant2():
    P = Prop('PendantB')
    T(P, [V(0, 0, 0), V(0, -2.3, 0)], .03, 'rubber', 3)
    P.add(at(lathe([(.3, 0), (.26, -.12), (.08, -.16)][::-1], 8), (0, 0, 0)), CHROME)
    P.add(lathe([(1.04, -3.12), (1.08, -3.04), (.98, -2.86), (.7, -2.58), (.3, -2.34), (.1, -2.12), (0, -2.1)], 9), S('red', base=.5, up=-.1, jit=0), True)
    P.add(lathe([(0, -2.5), (.5, -2.62), (1.03, -3.1)], 9), S('cream', base=.9, up=0, jit=0), True)
    P.gadd(at(lathe([(0, -.28), (.24, -.1), (.16, .24)], 7), (0, -2.92, 0)), 'amber')
    return P


# ------------------------------------------------------------------ forecourt (user 2026-11-25: lighter pumps)
def _tray(s, w, h, x, y, z, t, sh, inn=.04):
    """plate on a -Z face: front, four bevelled edges, no back"""
    bm = bmesh.new(); c = V(x, y, z + t)
    o = [bm.verts.new((x + a * w / 2, y + b * h / 2, z)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = [bm.verts.new((x + a * (w / 2 - inn), y + b * (h / 2 - inn), z - t)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for vs in [f] + [(o[k], o[(k + 1) % 4], f[(k + 1) % 4], f[k]) for k in range(4)]:
        p = bm.faces.new(vs); p.normal_update()
        if (p.calc_center_median() - c).dot(p.normal) < 0: p.normal_flip()
    s.add(bm, sh)


def _face(w, h, x, y, z):
    bm = bmesh.new()
    p = bm.faces.new([bm.verts.new((x + a * w / 2, y + b * h / 2, z)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); p.normal_update()
    if p.normal.z > 0: p.normal_flip()
    return bm


def _stack(s, rows, sh, top=True):
    """chamfered box skin through rows of (y, width, depth, corner)"""
    rings = []
    for y, w, d, c in rows:
        a, b = w / 2, d / 2
        r = [V(a - c, y, -b), V(a, y, -b + c), V(a, y, b - c), V(a - c, y, b), V(-a + c, y, b), V(-a, y, b - c), V(-a, y, -b + c), V(-a + c, y, -b)]
        rings.append(r + r[:1])
    s.add(grid(rings, False, top, V(0, (rows[0][0] + rows[-1][0]) / 2, 0)), sh)


def _dispenser_face(s):
    z = -.95
    for x in (-.86, .86):                                                      # cabinet doors: plate, louvres
        _tray(s, 1.6, 2.1, x, 1.75, z, .05, S('steel', base=.5, up=0, jit=0))
        for k in range(3): s.add(_face(1.1, .09, x, 1.05 + k * .24, z - .055), S('rubber', base=.2, up=0, jit=0))
    _tray(s, 2.7, 1.2, 0, 5.75, z - .05, .09, S('rubber', base=.22, up=0, jit=0))   # price window: dark bezel, two lit rows
    for y in (6.0, 5.5):
        s.gadd(_face(1.5, .34, .42, y, z - .145), 'display')
        s.add(_face(.62, .26, -.85, y, z - .145), S('steel', base=.6, up=0, jit=0))
    _tray(s, 2.7, .56, 0, 4.76, z - .05, .06, S('steel', base=.4, up=0, jit=0))        # grade buttons
    for k, col in enumerate(('yellow', 'cream', 'red')): s.add(_face(.7, .36, -.86 + k * .86, 4.76, z - .115), S(col, base=.62, up=0, jit=0))
    _tray(s, .56, .62, 1.3, 3.5, z + .2, .08, S('rubber', base=.28, up=0, jit=0))      # card slot
    s.add(_face(.36, .06, 1.3, 3.58, z + .115), S('steel', base=.85, up=0, jit=0))
    for x in (-1.15, .55):                                                     # boot, nozzle (spout into the boot, body, lever guard), hose
        _tray(s, .62, 1.0, x, 3.5, z + .2, .16, S('steel', base=.3, up=0, jit=0), .08)
        s.add(tube([V(x, 3.98, z - .32), V(x, 3.1, z + .0)], .085, 4, False, False), CHROME, True)
        b = box((.2, .62, .24), 0)
        for v in b.verts:
            if v.co.y < 0: v.co.x *= .7; v.co.z *= .7
        s.add(at(b, (x, 3.95, z - .28), (18, 0, 0)), S('rubber', base=.3, up=.1, jit=0))
        s.add(tube([V(x, 4.1, z - .42), V(x, 3.76, z - .58), V(x, 3.62, z - .24)], .035, 3, False, False), S('rubber', base=.35, up=0, jit=0))
        side = 1 if x > 0 else -1
        s.add(tube([V(x, 4.2, z - .4), V(x + side * .12, 3.3, z - .64), V(x + side * .22, 2.0, z - .7), V(x + side * .34, 1.3, z - .55),
                    V(x + side * .46, 1.6, z - .3), V(x + side * .48, 2.9, z - .2), V(x + side * .45, 4.1, z + .1)], .08, 3, False, False), DARK, True)


def pumps2(L=16.0):
    """pump island: rounded kerb with a yellow nose stripe, two dispensers (lit price rows, hung nozzles), bollards, bin, squeegee"""
    P = Prop('PumpStation_b'); W, D = 3.6, 1.9
    ring = [(math.cos(a) * W / 2 + (L / 2 - W / 2) * (1 if math.cos(a) > 0 else -1), math.sin(a) * W / 2) for a in [(k + .5) * math.tau / 16 for k in range(16)]]
    def skin(rows, sh, top): P.add(grid([[V(x * (1 + (g - 1) * .25), y, z * g) for x, z in ring + ring[:1]] for y, g in rows], False, top, V(0, .1, 0)), sh)
    skin([(-.3, 1.0), (.44, 1.0)], S('yellow', base=.5, up=0, jit=0), False)
    skin([(.44, 1.0), (.5, .965)], S('concrete', base=.62, up=.1, jit=0), True)
    for x in (-4.5, 4.5):
        s = Sub()
        _stack(s, [(0, 3.9, 2.2, .12), (.4, 3.7, 2.0, .12)], S('concrete', base=.5, up=0, jit=0), False)
        _stack(s, [(.4, W, D, .14), (2.95, W, D, .14), (3.06, W - .1, D - .1, .14)], S('steel', base=.62, up=.1, jit=0))
        _stack(s, [(3.0, 3.2, 1.5, .12), (4.15, 3.2, 1.5, .12)], S('red', base=.5, up=0, jit=0), False)
        _stack(s, [(4.05, 3.45, 1.75, .2), (4.2, 3.7, 2.0, .2), (6.5, 3.7, 2.0, .2), (6.62, 3.5, 1.8, .2)], S('cream', base=.62, up=.05, jit=0))
        _stack(s, [(6.6, 3.6, .9, .16), (7.5, 3.9, .9, .16)], S('red', base=.52, up=.05, jit=0))
        s.emit(P, (x, .5, 0))
        for yaw in (0, 180):
            f = Sub(); _dispenser_face(f)
            _tray(f, 3.2, .56, 0, 7.06, -.45, .05, S('cream', base=.8, up=0, jit=0))
            f.emit(P, (x, .5, 0), [(0, yaw, 0)])
    for x in (-L / 2 + 1, L / 2 - 1):
        P.add(at(lathe([(.33, 0), (.33, 3.1), (.2, 3.32), (0, 3.36)], 7), (x, .5, 0)), S('yellow', base=.6, up=.2, jit=0), True)
        P.add(at(lathe([(.345, 2.5), (.345, 2.76)], 7), (x, .5, 0)), S('rubber', base=.3, up=0, jit=0), True)
    tx = -1.74   # (the canopy column stands on x = 0)                                                                 # bin with a hooded lid, squeegee bucket
    P.add(at(lathe([(.62, 0), (.72, 2.4)], 7), (tx, .5, .3)), S('steel', base=.42, up=.1, jit=0), True)
    P.add(at(lathe([(.78, 2.35), (.78, 2.6), (.5, 3.05), (0, 3.12)], 7), (tx, .5, .3)), S('red', base=.45, up=.15, jit=0), True)
    P.add(at(box((.5, .34, .5), 0), (tx, 3.2, -.05)), S('rubber', base=.2, up=0, jit=0))
    P.add(at(lathe([(.26, 0), (.34, .55), (.24, .55), (.22, .3), (0, .3)], 7), (1.75, 2.3, -.5)), S('blue', base=.5, up=.1, jit=0), True)
    P.add(tube([V(1.75, .5, -.5), V(1.75, 2.3, -.5)], .06, 4, False, False), S('steel', base=.5, up=0, jit=0))
    P.add(tube([V(1.8, 2.5, -.5), V(1.95, 3.7, -.35)], .04, 3, False, True), S('rubber', base=.3, up=0, jit=0))
    return P


# ------------------------------------------------------------------ where the mystery box is NOT (user 2026-11-25): the crow that carries it
# off sits on a crossed-out sign over its pallet, beside a nest of stolen shiny things; snapped chains, feathers
def _loft(s, rings, sh, smooth=True, c0=True, c1=True):
    mid = sum((sum(r, V(0, 0, 0)) / len(r) for r in rings), V(0, 0, 0)) / len(rings)
    s.add(grid([r + r[:1] for r in rings], c0, c1, mid), sh, smooth)


def _crow(s):
    """standing crow, feet at the origin, beak -Z, about 1.5 tall"""
    INK, SHEEN, HORN = S('rubber', base=.16, up=.12, jit=0), S('steel', base=.18, up=.1, jit=0), S('rubber', base=.3, up=.1, jit=0)
    def ring(c, rx, ry, tilt, n=8):
        t = math.radians(tilt); up = V(0, math.cos(t), math.sin(t)); out = []
        for k in range(n):
            a = math.tau * k / n
            out.append(V(*c) + V(math.sin(a) * rx, 0, 0) + up * (math.cos(a) * ry))
        return out
    _loft(s, [ring((0, .62, .62), .1, .07, 40), ring((0, .68, .42), .25, .2, 35), ring((0, .78, .12), .34, .33, 28), ring((0, .95, -.14), .31, .33, 30),
              ring((0, 1.14, -.32), .2, .22, 45), ring((0, 1.24, -.37), .17, .17, 60)], INK)
    _loft(s, [ring((0, 1.2, -.2), .12, .14, 10), ring((0, 1.3, -.32), .19, .2, 5), ring((0, 1.34, -.48), .19, .18, 0), ring((0, 1.31, -.62), .12, .11, 0), ring((0, 1.29, -.67), .085, .075, 0)], INK)
    _loft(s, [ring((0, 1.3, -.64), .08, .07, 0, 6), ring((0, 1.3, -.82), .06, .055, 0, 6), ring((0, 1.25, -.98), .02, .02, 0, 6)], HORN)                                   # beak, open a crack
    _loft(s, [ring((0, 1.22, -.62), .06, .03, 0, 6), ring((0, 1.17, -.78), .045, .02, 0, 6), ring((0, 1.13, -.9), .012, .01, 0, 6)], HORN)
    for sx in (-1, 1):
        s.gadd(at(lathe([(0, -.035), (.035, 0), (0, .035)], 6), (sx * .165, 1.37, -.53)), 'amber')
        for k, (y, z, L, w, r) in enumerate(((.98, -.12, .62, .2, 22), (.88, .02, .72, .18, 26), (.78, .16, .8, .15, 30))):                                             # folded wing: three overlapping feathers
            s.add(at(prism_x([(-L / 2, -w * .3), (-L * .3, -w / 2), (L / 2, -w * .12), (L / 2 + .06, .02), (L * .2, w / 2), (-L * .4, w / 2)], -.035, .035), (sx * (.31 + k * .02), y - .06, z + .12), (r, sx * 6, sx * -8)), SHEEN if k % 2 else INK)
        s.add(tube([V(sx * .13, .58, .06), V(sx * .15, .3, -.02), V(sx * .15, .03, 0)], .035, 4, False, False), HORN)
        for a in (-35, 0, 35): s.add(tube([V(sx * .15, .04, 0), V(sx * .15 + math.sin(math.radians(a)) * .16, .02, -math.cos(math.radians(a)) * .16)], .022, 3, False, True), HORN)
        s.add(tube([V(sx * .15, .04, 0), V(sx * .15, .02, .12)], .022, 3, False, True), HORN)
    for k in range(5):                                                         # tail fan
        a = (k - 2) * 9
        s.add(at(prism_x([(0, -.02), (.62, -.05), (.66, 0), (.6, .03), (0, .03)], -.06, .06), (math.sin(math.radians(a)) * .08, .62 - abs(a) * .002, .56), (26, a, 0)), SHEEN if k % 2 else INK)
    for k in range(4): s.add(at(box((.05, .02, .16), 0), ((k - 1.5) * .06, 1.05, -.55 + abs(k - 1.5) * .03), (-38, 0, 0)), SHEEN)   # ruffled throat


def box_empty2():
    P = Prop('BoxEmpty'); rng = random.Random(7)
    WOOD, DKW, RUST = S('wood', base=.34, up=.15, jit=.05), S('wood', base=.2, up=.1, jit=.03), S('steel', base=.3, up=.1, jit=0)
    for z in (-1.1, 0, 1.1): P.add(at(box((6.8, .26, .3), 0), (0, .14, z)), DKW)
    for k in range(9):
        x = -3.1 + k * .775
        if k == 5: continue
        if k == 2:                                                             # snapped board
            P.add(at(box((.6, .09, 1.2), 0), (x, .33, -.66), (4, 3, 0)), WOOD); P.add(at(box((.6, .09, .9), 0), (x + .05, .42, .82), (-14, -5, 3)), WOOD)
            continue
        P.add(at(box((.62, .09, 2.6), 0), (x + rng.uniform(-.03, .03), .32, rng.uniform(-.04, .04)), (0, rng.uniform(-1.5, 1.5), 0)), S('wood', base=rng.uniform(.28, .4), up=.15, jit=.04))
    # stake + crossed-out board
    s = Sub()
    s.add(at(box((.3, 3.5, .3), .04), (0, 1.75, 0)), DKW); s.add(at(prism_z([(-.15, 0), (.15, 0), (.06, .22), (-.1, .12)], -.15, .15), (0, 3.48, 0)), DKW)
    for y, w, r in ((2.95, 2.5, 2), (2.25, 2.3, -3)):
        e = [(-w / 2, -.33), (w / 2 - .06, -.33), (w / 2, -.1), (w / 2 - .12, .04), (w / 2 - .02, .33), (-w / 2 + .1, .33), (-w / 2 + .02, .12), (-w / 2 + .12, -.05)]
        s.add(at(prism_z(e, -.06, .06), (0, y, -.22), (0, 0, r)), S('wood', base=.42, up=.12, jit=.04))
        for x in (-.95, .95): s.add(at(lathe([(.05, 0), (.03, .03)], 5), (x, y, -.285), (-90, 0, 0)), RUST)
    q = Prop('t'); text3d(q, '?', 1.25, .06, (0, 2.6, -.3), 'cream', .7, res=1, bev=0)
    s.emit(P, (1.9, .3, .55), [(0, -8, 3)])
    from ls_props3 import _merge
    for i, (x, y, z) in enumerate(q.solid.V):                                  # the mark leans with the board
        a, b = math.radians(-8), math.radians(3)
        x, y = x * math.cos(b) - y * math.sin(b), x * math.sin(b) + y * math.cos(b)
        x, z = x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)
        q.solid.V[i] = (x + 1.9, y + .3, z + .55)
    _merge(P, q)
    x_ = Sub()
    for rz, L in ((34, 2.5),):                                                   # one slap of red paint across it
        x_.add(at(prism_z([(-L / 2, -.07), (-L * .2, -.1), (L / 2, -.06), (L / 2 + .12, .02), (L * .3, .1), (-L / 2 - .08, .06)], -.02, .02), (0, 2.6, -.36), (0, 0, rz)), S('red', base=.5, up=0, jit=0))
    x_.emit(P, (1.9, .3, .55), [(0, -8, 3)])
    c = Sub(); _crow(c); c.emit(P, (1.72, 3.86, .5), [(0, 28, 0)])
    # nest with the loot
    nx, nz = -1.35, .1
    for k in range(22):
        a = k / 22 * math.tau * 2 + rng.uniform(-.1, .1); rr = rng.uniform(.62, .95); y = .42 + (k % 4) * .07 + rng.uniform(0, .05)
        P.add(at(box((.05, .05, rng.uniform(.7, 1.1)), 0), (nx + math.cos(a) * rr, y, nz + math.sin(a) * rr * .85), (rng.uniform(-9, 9), math.degrees(-a) + rng.uniform(-18, 18), 0)), S('wood', base=rng.uniform(.14, .3), up=.1, jit=0))
    P.add(at(lathe([(.75, 0), (.6, .02), (0, .05)], 10), (nx, .4, nz)), S('wood', base=.1, up=0, jit=0))
    for k in range(6):                                                         # coins, casings, a shard of mirror
        a = rng.uniform(0, math.tau); rr = rng.uniform(0, .45)
        P.add(at(lathe([(.15, 0), (.15, .04), (0, .05)], 7), (nx + math.cos(a) * rr, .46 + rng.uniform(0, .08), nz + math.sin(a) * rr), (rng.uniform(-35, 35), 0, rng.uniform(-35, 35))), S('yellow', base=.62, up=.15, jit=0))
    for k in range(4):
        a = rng.uniform(0, math.tau); rr = rng.uniform(.1, .5)
        P.add(at(lathe([(.06, 0), (.06, .26), (0, .27)], 5), (nx + math.cos(a) * rr, .5, nz + math.sin(a) * rr), (80, math.degrees(a), rng.uniform(-20, 20))), S('yellow', base=.48, up=.2, jit=0))
    P.add(at(prism_z([(-.2, 0), (.22, .05), (.1, .42), (-.12, .3)], -.02, .02), (nx + .2, .5, nz + .25), (-30, 40, 8)), S('glass', base=.75, up=0, jit=0))
    # snapped chains + the open padlock
    chain(P, [(-3.3, .45, 1.2), (-2.6, .42, .9), (-2.5, .42, .2), (-2.9, .42, -.5)], .13, 'steel', .4, .36)
    chain(P, [(3.3, .45, -1.1), (2.8, .42, -.7), (2.1, .42, -.9)], .13, 'steel', .4, .36)
    P.add(at(rbox((.4, .36, .16), .04, 1), (.7, .42, -1.0), (90, 20, 0)), S('yellow', base=.4, up=.2, jit=0))
    P.add(tube([V(.62, .42, -1.2), V(.6, .42, -1.45), V(.74, .42, -1.56), V(.9, .42, -1.46)], .045, 5, True, True), RUST, True)
    for k in range(6):                                                         # feathers
        x, z = rng.uniform(-3.2, 3.2), rng.uniform(-1.25, 1.2); yw = rng.uniform(0, 360)
        P.add(at(prism_z([(-.3, 0), (-.1, .07), (.2, .055), (.32, 0), (.2, -.05), (-.1, -.06)], -.008, .008), (x, .39, z), (90, 0, yw)), S('rubber', base=.14, up=.1, jit=0))
    return P


# ------------------------------------------------------------------ drive-in snack bar (user 2026-11-25): trash can, condiment stand
def _cup(s, c, rot, col, scale=1.0, straw=True):
    """paper soda cup: tapered wall, stripe, domed lid, straw"""
    k = scale
    def put(bm): return at(bm, c, rot)
    s.add(put(lathe([(0, 0), (.17 * k, 0), (.2 * k, .16 * k)], 8)), S('cream', base=.8, up=0, jit=0), True)
    s.add(put(lathe([(.2 * k, .16 * k), (.225 * k, .34 * k)], 8)), S(col, base=.55, up=0, jit=0), True)
    s.add(put(lathe([(.225 * k, .34 * k), (.25 * k, .5 * k)], 8)), S('cream', base=.8, up=0, jit=0), True)
    s.add(put(lathe([(.275 * k, .5 * k), (.275 * k, .55 * k), (.2 * k, .6 * k), (0, .62 * k)], 8)), S('cream', base=.9, up=0, jit=0), True)
    if straw: s.add(put(tube([V(.05 * k, .55 * k, 0), V(.09 * k, .92 * k, .02), V(.22 * k, 1.02 * k, .04)], .025 * k, 3, False, False)), S('red', base=.6, up=0, jit=0))


def trash_can2():
    """oil drum bin: rolled hoops, dented and rust-eaten at the foot, painted band, hooded lid with a push flap hanging open,
    the bag's rim folded over, rubbish pushed up through the mouth and dropped round it"""
    P = Prop('TrashCan_b'); rng = random.Random(4); n = 14
    GREEN, LIP = S('teal', base=.42, up=.1, jit=.02), S('teal', base=.56, up=.1, jit=0)
    prof = [(1.0, 0, 0), (1.04, .07, 0), (1.0, .14, 0), (1.0, .5, 1), (1.0, .92, 1), (1.06, .99, 2), (1.06, 1.08, 2), (1.0, 1.15, 1), (1.0, 1.5, 3), (1.0, 1.95, 3), (1.06, 2.02, 2), (1.06, 2.11, 2), (1.0, 2.18, 1),
            (1.0, 2.62, 1), (1.05, 2.68, 2), (1.05, 2.76, 2)]
    def dent(a, y):                                                            # two kicks in the wall
        d = 0
        for a0, y0, w, h, k in ((.7, .55, .5, .4, .16), (3.9, 1.65, .55, .35, .12)):
            da = (a - a0 + math.pi) % math.tau - math.pi
            d += k * max(0, 1 - (da / w) ** 2) * max(0, 1 - ((y - y0) / h) ** 2)
        return d
    rings = [[V(math.sin(a) * (r - dent(a, y)), y, math.cos(a) * (r - dent(a, y))) for a in [k * math.tau / n for k in range(n + 1)]] for r, y, _ in prof]
    for (r0, y0, k0), (r1, y1, k1), a, b in zip(prof, prof[1:], rings, rings[1:]):
        kind = max(k0, k1) if not (k0 == 3 and k1 == 3) else 3
        sh = S('wood', base=.24, up=.08, jit=.05) if kind == 0 or y1 < .6 and kind == 1 else S('cream', base=.62, up=.05, jit=.03) if kind == 3 and k0 == 3 and k1 == 3 else LIP if kind == 2 else GREEN
        P.add(grid([a, b], False, False, V(0, (y0 + y1) / 2, 0)), sh, True)
    for a, y, w, h in ((.4, .72, .34, .36), (2.3, .62, .5, .24), (5.1, .7, .28, .44), (3.9, 1.32, .3, .18)):      # rust blooms eaten up the paint
        pts = [(math.cos(t) * w * rng.uniform(.6, 1), math.sin(t) * h * rng.uniform(.6, 1)) for t in [k * math.tau / 8 for k in range(8)]]
        bm = bmesh.new()
        vs = [bm.verts.new((math.sin(a + x) * (1.015 - dent(a + x, y + z)), y + z, math.cos(a + x) * (1.015 - dent(a + x, y + z)))) for x, z in pts]
        c = bm.verts.new((math.sin(a) * (1.02 - dent(a, y)), y, math.cos(a) * (1.02 - dent(a, y))))
        for i in range(8):
            f = bm.faces.new((c, vs[i], vs[(i + 1) % 8])); f.normal_update()
            if f.normal.dot(V(math.sin(a), 0, math.cos(a))) < 0: f.normal_flip()
        P.add(bm, S('wood', base=.2, up=0, jit=.04))
    # the bag: folded over the rim, crumpled edge
    bag = [[V(math.sin(a) * r, y + (rng.uniform(-.12, .05) if y < 2.6 else rng.uniform(-.02, .03)), math.cos(a) * r) for a in [k * math.tau / 18 for k in range(18)]] for r, y in ((1.1, 2.42), (1.12, 2.72), (1.03, 2.86), (.92, 2.78), (.86, 2.5))]
    P.add(grid([r + r[:1] for r in bag], False, False, V(0, 2.6, 0)), S('rubber', base=.3, up=.2, jit=.03), True)
    P.add(at(lathe([(.9, 0), (.5, .1), (0, .14)], 10), (0, 2.5, 0)), S('rubber', base=.1, up=0, jit=0), True)
    # hooded lid on two straps: a dome with its front cut out, knocked askew
    s = Sub(); m = 12
    dome = [(1.12, 0), (1.13, .12), (1.06, .5), (.86, .86), (.5, 1.1), (.16, 1.18)]
    cols = [k * math.tau / m for k in range(m + 1)]
    for (r0, y0), (r1, y1) in zip(dome, dome[1:]):
        for i in range(m):
            a0, a1 = cols[i], cols[i + 1]; mid = (a0 + a1) / 2
            if .1 < y0 < .7 and math.cos(mid) < -.6: continue                   # the mouth (-Z)
            bm = bmesh.new()
            f = bm.faces.new([bm.verts.new(v) for v in (V(math.sin(a0) * r0, y0, math.cos(a0) * r0), V(math.sin(a1) * r0, y0, math.cos(a1) * r0), V(math.sin(a1) * r1, y1, math.cos(a1) * r1), V(math.sin(a0) * r1, y1, math.cos(a0) * r1))])
            f.normal_update()
            if f.normal.dot(f.calc_center_median() - V(0, .3, 0)) < 0: f.normal_flip()
            s.add(bm, S('steel', base=.46, up=.16, jit=.02), True)
    s.add(at(lathe([(.16, 0), (.13, .08), (0, .1)], 8), (0, 1.18, 0)), S('steel', base=.6, up=.1, jit=0), True)
    s.add(at(lathe([(1.15, -.05), (1.17, .02), (1.15, .1)], 14), (0, 0, 0)), S('steel', base=.6, up=.1, jit=0), True)
    s.add(at(lathe([(.98, -.02), (.4, .02), (.36, .5), (0, .55)], 10), (0, 0, .3)), S('rubber', base=.08, up=0, jit=0), True)   # dark inside
    fl = [V(math.sin(a) * 1.07, 0, math.cos(a) * 1.07) for a in [math.pi + x for x in (-.8, -.4, 0, .4, .8)]]
    hinge = grid([[V(v.x, .84, v.z * .86 - .02) for v in fl], [V(v.x * .94, .56, v.z * .62) for v in fl], [V(v.x * .88, .34, v.z * .38) for v in fl]], False, False, V(0, 1.2, .9))
    s.add(hinge, S('red', base=.42, up=.08, jit=0), True)                       # push flap, jammed open
    for x in (-.5, .5): s.add(at(lathe([(.06, -.1), (.06, .1)], 6), (x, .86, -.83), (0, 0, 90)), S('steel', base=.7, up=0, jit=0))
    s.emit(P, (.05, 2.8, 0), [(0, 14, 0), (4, 0, -5)])
    r = Sub()                                                                  # rubbish through the mouth
    _cup(r, (.12, 3.02, -.78), (-66, 20, 10), 'red', .9)
    b = box((.5, .5, .36), 0)
    for v in b.verts:
        if v.co.y > 0: v.co.x *= 1.25; v.co.z *= 1.25
    r.add(at(b, (-.38, 3.06, -.92), (-35, -18, 24)), S('cream', base=.72, up=0, jit=0))
    for x in (-.12, .12): r.add(at(box((.08, .505, .365), 0), (-.38 + x, 3.06 - x * .4, -.925), (-35, -18, 24)), S('red', base=.5, up=0, jit=0))
    for k in range(6): r.add(at(lathe([(.06, 0), (.07, .06), (0, .1)], 5), (-.6 + rng.uniform(-.16, .16), 3.28 + rng.uniform(0, .1), -1.2 + rng.uniform(-.1, .1)), (rng.uniform(0, 90), 0, 0)), S('cream', base=.82, up=0, jit=0))
    r.add(at(prism_z([(-.3, -.1), (-.05, -.22), (.28, -.12), (.32, .1), (.02, .2), (-.26, .12)], -.03, .03), (.5, 2.98, -1.0), (-30, 30, 20)), S('yellow', base=.55, up=0, jit=0))
    # dropped round it
    _cup(r, (.9, .2, -1.35), (90, 40, 0), 'blue', .95)
    r.add(at(lathe([(0, 0), (.15, 0), (.16, .04), (.13, .2), (.16, .36), (.14, .4), (0, .4)], 8), (-.95, .13, -1.15), (90, 60, 0)), S('steel', base=.65, up=.1, jit=0), True)
    for x, z, yw in ((-.4, -1.5, 20), (1.35, -.5, 70), (-1.4, -.3, 130)):       # wrappers, one boat tray
        r.add(at(prism_z([(-.26, -.12), (.02, -.2), (.27, -.1), (.2, .14), (-.05, .1), (-.24, .18)], -.012, .012), (x, .04, z), (84, yw, 0)), S('cream', base=.66, up=0, jit=0))
    tray = grid([[V(x * .32, 0, z * .18) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))], [V(x * .42, .17, z * .27) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]], True, False, V(0, .6, 0))
    r.add(at(tray, (-1.25, .19, .75), (180, 35, 0)), S('red', base=.5, up=0, jit=0))
    r.emit(P, (0, 0, 0))
    return P


def condiments2():
    """snack-bar condiment stand: panelled cabinet, stainless top with a backsplash, striped awning on two poles; three pump
    jars in a chilled rail, squeeze bottles, napkin box, cup stack, straws; spills run down the front"""
    P = Prop('Condiments_b'); rng = random.Random(11)
    W, D, H = 3.6, 1.7, 2.75
    s = Sub()
    _stack(s, [(0, W - .24, D - .24, .04), (.28, W - .24, D - .24, .04)], S('rubber', base=.2, up=0, jit=0), False)               # toe kick
    _stack(s, [(.26, W, D, .06), (H - .12, W, D, .06)], S('red', base=.4, up=0, jit=.02), False)
    _stack(s, [(H - .16, W + .22, D + .22, .08), (H - .06, W + .3, D + .3, .1), (H, W + .22, D + .22, .08)], S('steel', base=.7, up=.14, jit=0))
    z = -D / 2
    for k, x in enumerate((-.9, .9)):                                          # two doors: frame, beadboard, pull
        _tray(s, 1.6, 2.0, x, 1.45, z, .05, S('cream', base=.6, up=0, jit=0), .05)
        _tray(s, 1.24, 1.64, x, 1.45, z - .035, .03, S('cream', base=.72, up=0, jit=0), .03)
        for j in range(5): s.add(_face(.035, 1.5, x - .5 + j * .25, 1.45, z - .07), S('cream', base=.4, up=0, jit=0))
        s.add(tube([V(x + (.62 if k == 0 else -.62), 1.75, z - .05), V(x + (.62 if k == 0 else -.62), 1.75, z - .16), V(x + (.62 if k == 0 else -.62), 1.3, z - .16), V(x + (.62 if k == 0 else -.62), 1.3, z - .05)], .035, 4, False, False), CHROME, True)
    for sx in (-1, 1):                                                         # side panels with a vent
        for j in range(4): s.add(at(box((.05, .07, .8), 0), (sx * (W / 2 + .01), .7 + j * .18, .1)), S('rubber', base=.3, up=0, jit=0))
    s.emit(P, (0, 0, 0))
    b = Sub()                                                                  # backsplash + pump rail
    b.add(at(rbox((W, .9, .12), .03, 1), (0, H + .44, D / 2 - .1)), S('steel', base=.62, up=.1, jit=0))
    b.add(at(rbox((2.35, .5, .78), .04, 1), (-.5, H + .22, .3)), S('steel', base=.52, up=.12, jit=0))
    for x in (-1.28, -.5, .28): b.add(at(lathe([(.34, 0), (.36, .03), (.31, .06)], 10), (x, H + .46, .3)), CHROME, True)
    for x, col, v in ((-1.28, 'red', .5), (-.5, 'yellow', .72), (.28, 'cream', .85)):   # pump jars: tub, lid, neck, plunger, spout with a drip
        b.add(at(lathe([(.29, 0), (.3, .5), (.27, .6)], 10), (x, H + .46, .3)), S(col, base=v, up=.06, jit=0), True)
        b.add(at(lathe([(.31, .56), (.31, .66), (.12, .74), (.1, .9), (.06, .92), (.06, 1.14), (.17, 1.16), (.17, 1.22), (0, 1.25)], 10), (x, H + .46, .3)), CHROME, True)
        b.add(tube([V(x, H + 1.3, .25), V(x, H + 1.36, -.05), V(x, H + 1.28, -.3), V(x, H + 1.12, -.36)], .055, 5, False, True), CHROME, True)
        b.add(at(lathe([(0, 0), (.04, .05), (0, .12)], 5), (x, H + .98, -.36)), S(col, base=v, up=0, jit=0))
        pts = [(math.cos(t) * rng.uniform(.1, .2), math.sin(t) * rng.uniform(.09, .16)) for t in [k * math.tau / 9 for k in range(9)]]
        b.add(at(prism_z(pts, -.01, .012), (x, H + .012, -.42), (90, 0, 0)), S(col, base=v * .9, up=0, jit=0))
    for x, col, v, L in ((-1.2, 'red', .42, .55), (-.62, 'yellow', .62, .34), (-1.34, 'red', .42, .3)):       # runs down the front edge
        b.add(at(prism_z([(-.07, .14), (.07, .14), (.05, -.1), (.035, -L), (0, -L - .07), (-.03, -L), (-.05, -.1)], -.012, .012), (x, H - .16, z - .165)), S(col, base=v, up=0, jit=0))
    b.emit(P, (0, 0, 0))
    q = Sub()
    for x, zz, col, v, rot in ((.86, -.35, 'red', .48, (0, 0, 0)), (1.14, -.5, 'yellow', .7, (0, 0, 0)), (-.1, -.52, 'teal', .6, (0, 0, 90))):    # squeeze bottles, one on its side
        y = H if rot[0] == 0 else H + .16
        q.add(at(lathe([(0, 0), (.15, 0), (.16, .04), (.16, .46), (.12, .55)], 9), (x, y, zz), rot), S(col, base=v, up=.05, jit=0), True)
        q.add(at(lathe([(.125, .54), (.125, .6), (.05, .72), (.02, .86), (0, .87)], 8), (x, y, zz), rot), S(col, base=min(.9, v + .16), up=.05, jit=0), True)
        q.add(at(lathe([(.163, .16), (.163, .34)], 9), (x, y, zz), rot), S('cream', base=.85, up=0, jit=0), True)
    q.add(at(rbox((.62, .62, .5), .05, 1), (1.2, H + .31, .22), (0, -12, 0)), CHROME)                                  # napkin box, two pulled out
    q.add(at(box((.44, .4, .03), 0), (1.15, H + .31, -.04), (0, -12, 0)), S('rubber', base=.14, up=0, jit=0))
    for yw, rx in ((-12, 24), (4, 40)): q.add(at(prism_z([(-.19, -.16), (.19, -.16), (.15, .18), (.02, .12), (-.14, .2)], -.008, .008), (1.13, H + .28, -.12), (rx, yw, 0)), S('cream', base=.92, up=0, jit=0))
    for k in range(5): q.add(at(lathe([(.17 + k * .004, 0), (.2 + k * .004, .12)], 8), (-1.42, H + k * .11, -.36)), S('red' if k % 2 else 'cream', base=.6 if k % 2 else .85, up=0, jit=0), True)     # cup stack
    q.add(at(lathe([(.16, 0), (.17, .46), (.14, .46), (.13, .1), (0, .1)], 8), (.62, H, .05)), S('glass', base=.6, up=0, jit=0), True)
    for k in range(7):
        a = k * 2.1
        q.add(tube([V(.62 + math.cos(a) * .07, H + .1, .05 + math.sin(a) * .07), V(.62 + math.cos(a) * .16, H + .86, .05 + math.sin(a) * .16)], .022, 3, False, True), S('red' if k % 2 else 'cream', base=.55 if k % 2 else .9, up=0, jit=0))
    for x, zz, yw in ((.3, -1.3, 30), (-1.0, -1.5, 100), (1.5, -1.15, 0)): q.add(at(prism_z([(-.2, -.2), (.2, -.17), (.18, .2), (-.16, .18)], -.008, .008), (x, .03, zz), (87, yw, 0)), S('cream', base=.75, up=0, jit=0))
    q.emit(P, (0, 0, 0))
    a = Sub()                                                                  # poles + scalloped awning, sagging at one end
    for x in (-W / 2 + .12, W / 2 - .12): a.add(tube([V(x, H, D / 2 - .1), V(x, 6.6, D / 2 - .1)], .07, 6, False, True), S('steel', base=.6, up=.1, jit=0), True)
    n, aw = 8, W + .5
    for k in range(n):
        x0, x1 = -aw / 2 + k * aw / n, -aw / 2 + (k + 1) * aw / n; sag = lambda x: -.22 * max(0, x / aw) ** 1.5 * 2
        sh = S('red', base=.46, up=.1, jit=0) if k % 2 == 0 else S('cream', base=.7, up=.1, jit=0)
        rows = [[V(x, 6.6 + sag(x) * .3, D / 2 - .05) for x in (x0, x1)], [V(x, 6.3 + sag(x) * .6, -.2) for x in (x0, x1)], [V(x, 5.8 + sag(x), -1.25) for x in (x0, x1)]]
        a.add(grid(rows, False, False, V((x0 + x1) / 2, 4.5, .4)), sh)
        a.add(grid([list(r) for r in rows], False, False, V((x0 + x1) / 2, 9, -.6)), S('rubber', base=.5, up=0, jit=0))
        y0, y1 = 5.8 + sag(x0), 5.8 + sag(x1); xm = (x0 + x1) / 2
        prof = [(x0, y0), (x1, y1), (x1, y1 - .22), (xm + (x1 - xm) * .6, (y0 + y1) / 2 - .4), (xm, (y0 + y1) / 2 - .46), (xm - (x1 - xm) * .6, (y0 + y1) / 2 - .4), (x0, y0 - .22)]
        a.add(at(prism_z(prof, -.015, .015), (0, 0, -1.25)), sh)
    for x in (-W / 2 + .12, W / 2 - .12): a.add(tube([V(x, 5.5, D / 2 - .1), V(x, 5.75 - (.3 if x > 0 else 0), -1.15)], .04, 4, False, False), S('steel', base=.5, up=0, jit=0))
    a.emit(P, (0, 0, 0))
    return P
