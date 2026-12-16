# Second round on the Blackwell dressing (user 2026-12-16): the hydrotherapy baths again, properly ("look terrible ... we
# lack the depth"), the barred cells and the padded cells, and the power room ("more depth and design like the rest").
# Export KIT=D. Pieces: bw_dress_kit. Wall lamps must stay clear: bw_dress_clash.py checks every piece against the map.
from bw_dress_kit import *

EN = lambda b=.84, s=0: S('tile', base=b, up=.1, jit=.02, seed=s)           # enamel, dial faces (smooth, not tiled: bw_dress_export)
MB = lambda b=.74, s=0: S('terrazzo', base=b, up=.08, jit=.03, seed=s)


def rrect(w, l, r, n=4):
    """a rounded rectangle outline, counter-clockwise"""
    out = []
    for sx, sz, t0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n + 1): t = math.radians(t0 + 90 * k / n); out.append((sx * (w / 2 - r) + math.cos(t) * r, sz * (l / 2 - r) + math.sin(t) * r))
    return out


def loft(a, c, rings, sh, smooth=True):
    """a closed body through outlines [(points, y)], capped at both ends"""
    bm = bmesh.new(); R = [[bm.verts.new((c[0] + x, y, c[1] + z)) for x, z in pts] for pts, y in rings]; n = len(R[0])
    for p, q in zip(R, R[1:]):
        for k in range(n): bm.faces.new((p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]))
    bm.faces.new(R[0]); bm.faces.new(R[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); a.add(bm, sh, smooth)


def sheet(a, f, nu, nv, away, sh):
    """an open cloth surface f(u, v) -> point, its faces turned away from the point `away(p)`"""
    bm = bmesh.new(); G_ = [[bm.verts.new(f(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu): bm.faces.new((G_[j][i], G_[j][i + 1], G_[j + 1][i + 1], G_[j + 1][i]))
    bm.normal_update()
    for q in bm.faces:
        c = q.calc_center_median()
        if q.normal.dot(c - V(*away(c))) < 0: q.normal_flip()
    a.add(bm, sh, True)


def bolts(a, pts, sh, r=.07, h=.06, rot=FWD):
    for p in pts: a.c(r, h, p, sh, 6, rot)


def dial(a, x, y, z, r, rng, rim=None):
    """a gauge: turned bezel, white face, ticks, needle, glass glint left out"""
    a.add(at(lathe([(0, 0), (r + .1, 0), (r + .1, .14), (r, .22), (r - .05, .12), (0, .12)], 16), (x, y, z), FWD), rim or BS(.5), True); a.c(r - .06, .02, (x, y, z - .12), EN(.88), 16, FWD)
    for k in range(7): t = math.radians(-120 + k * 40); a.b((.03, .12, .02), (x + math.sin(t) * (r - .16), y + math.cos(t) * (r - .16), z - .15), IR(.14), 0, (0, 0, -math.degrees(t)))
    t = rng.uniform(-100, 60); a.b((.045, r * .85, .02), (x - math.sin(math.radians(t)) * r * .3, y + math.cos(math.radians(t)) * r * .3, z - .17), IR(.08), 0, (0, 0, t)); a.c(.06, .06, (x, y, z - .14), BS(.4), 6, FWD)


def cross_tap(a, x, y, z, sh, r=.26):
    a.c(.09, .24, (x, y, z), sh, 8)
    for e in (0, 90): a.b((r * 2, .07, .07), (x, y + .24, z), sh, 0, (0, e + 20, 0))
    for k in range(4): t = math.radians(k * 90 - 20); a.add(at(sphere(.07, 6, 4), (x + math.cos(t) * r, y + .24, z + math.sin(t) * r)), sh, True)
    a.c(.08, .05, (x, y + .28, z), EN(.86), 8)


# ------------------------------------------------------------------ hydrotherapy baths
def bath(a, u, k, rng):
    """a continuous-flow bath: roll-top enamel tub on claw feet with dark water in it, the canvas sheet laced over half of
    it under two leather straps, a brass mixer at the foot, its own waste, towel and duckboard"""
    L, w0, zc = 7.0, 3.3, -4.85; o = (u, zc)
    prof = ((2.2, 5.6, .86), (2.65, 6.1, 1.0), (2.98, 6.55, 1.55), (3.18, 6.82, 2.35), (3.28, 6.94, 2.9), (3.56, 7.2, 2.96), (3.74, 7.38, 3.08), (3.66, 7.3, 3.24), (3.4, 7.04, 3.28), (3.12, 6.78, 3.14), (3.02, 6.66, 2.6), (2.8, 6.4, 1.9), (2.3, 5.7, 1.2))
    loft(a, o, [(rrect(w, l, .9 - .25 * (y < 1.1), 4), y) for w, l, y in prof], EN(.82, k))
    loft(a, o, [(rrect(3.06, 6.7, .88), 2.44), (rrect(3.06, 6.7, .88), 2.47)], GL(.2), False)                           # the water, and the line it left
    band = [(rrect(3.1, 6.74, .9), y) for y in (2.5, 2.62)]; bm = bmesh.new(); R = [[bm.verts.new((o[0] + x * .985, y, o[1] + z * .99)) for x, z in p] for p, y in band]
    for i in range(len(R[0])):
        f = bm.faces.new((R[0][i], R[0][(i + 1) % len(R[0])], R[1][(i + 1) % len(R[0])], R[1][i])); f.normal_update(); c = f.calc_center_median()
        if f.normal.dot(V(o[0], c.y, o[1]) - c) < 0: f.normal_flip()
    a.add(bm, OK(.3), True)
    a.b((4.5, .16, 7.9), (u, .08, zc), TL(.6), .03); a.b((4.1, .12, 7.5), (u, .2, zc), TL(.74), .03)                                          # tiled stand, two steps
    for i in range(1, 7): a.b((4.1, .138, .03), (u, .2, zc - 3.75 + i * 1.07), TL(.44))
    for i in (-1, 0, 1): a.b((.03, .128, 7.49), (u + i * 1.03, .2, zc), TL(.44))
    for ex in (-1, 1):
        for ez in (-1, 1):                                                                                                                          # claw and ball
            x, z = u + ex * 1.18, zc + ez * 2.45; a.add(hull([V(x + ex * p, y, z + ez * q) for p, y, q in ((-.28, 1.25, -.3), (.3, 1.3, -.3), (-.28, 1.25, .3), (.3, 1.3, .3), (.34, .95, .12), (.34, .95, -.12), (.12, .5, -.1), (.12, .5, .1), (.4, .5, 0))]), IR(.34), True)
            a.add(at(sphere(.24, 8, 6), (x + ex * .24, .44, z)), IR(.34), True); [a.b((.07, .3, .1), (x + ex * (.24 + math.cos(t) * .2), .5, z + math.sin(t) * .2), IR(.28), 0, (0, -math.degrees(t), 12)) for t in (-.9, 0, .9)]
    for i in range(5 + k * 2):                                                                                                                      # chipped enamel
        t = rng.uniform(0, math.tau); x, z = u + math.cos(t) * 1.8, zc + max(-3.4, min(3.4, math.sin(t) * 4.4)); a.add(at(hull([V(rng.uniform(-.14, .14), rng.uniform(-.02, .03), rng.uniform(-.12, .12)) for _ in range(7)]), (max(u - 1.78, min(u + 1.78, x)), 3.24, z)), IR(.2))
    # the sheet: laced to hooks under the rim, sagging between the straps, its free end rolled
    z0, z1 = zc + 3.55, zc + (.1 if k == 0 else -1.0); hang_ = 2.75; ph = rng.uniform(0, 6)
    def prof_(s, z, lift=0.0):
        x = s * hang_
        if abs(x) <= 1.9: return V(u + x, 3.34 + lift - .2 * (1 - (x / 1.9) ** 2) * (1.1 + .4 * math.sin(z * 1.7 + ph)) + .035 * math.sin(x * 5 + z * 2.3 + ph), z)
        d = abs(x) - 1.9; return V(u + math.copysign(1.95 + lift + .05 * math.sin(z * 4 + ph) * d, x), 3.32 - d * (1 + .07 * math.sin(z * 3.1 + ph)), z)
    sheet(a, lambda p, q: prof_(p * 2 - 1, z0 + (z1 - z0) * q), 16, 12, lambda c: (u, 1.5, c.z), CV(.6, k))
    a.t([prof_(s / 8, z1 - .03, .04) for s in range(-8, 9)], .1, CV(.5), 6); a.t([prof_(s / 8, z0, .02) for s in range(-8, 9)], .06, CV(.46), 5)
    for zz in (zc + 2.5, zc + .9 - k * .7):                                                                                                         # leather straps
        sheet(a, lambda p, q: prof_(p * 2.04 - 1.02, zz - .2 + .4 * q, .06), 16, 1, lambda c: (u, 1.5, c.z), BR(.3)); t_ = u + .8 - k * 1.5
        a.b((.5, .07, .56), (t_, 3.36, zz), BS(.55)); a.b((.3, .09, .36), (t_, 3.36, zz), BR(.24)); a.b((.05, .1, .46), (t_ + .04, 3.4, zz), BS(.62))
    for e in (-1, 1):
        pts = []
        for i in range(8): zz = z0 - .25 - i * (z0 - z1 - .5) / 7; pts += [(u + e * 2.02, 2.56, zz), (u + e * 1.84, 2.1, zz - .18)]; a.add(at(ring_tube(V(0, 0, 0), .07, .022, 6, 3, 'X'), (u + e * 2.0, 2.58, zz)), BS(.5)); a.t([(u + e * 1.55, 2.14, zz - .18), (u + e * 1.86, 2.06, zz - .18), (u + e * 1.9, 2.18, zz - .18)], .035, IR(.4), 4)
        a.t(pts, .028, CV(.74), 4)
    # brass at the foot: two risers with cross handles, the bar, a swan neck over the rim, a hand spray on its hook, the waste
    y = 4.1; zt = -.82
    for e in (-1, 1):
        a.t([(u + e * .62, .26, zt), (u + e * .62, y, zt)], .1, BS(.46), 8); a.c(.24, .1, (u + e * .62, .26, zt), BS(.5), 10); cross_tap(a, u + e * .62, y + .08, zt, BS(.58)); a.c(.17, .3, (u + e * .62, y - .16, zt), BS(.54), 8); a.c(.15, .16, (u + e * .62, 2.0, zt), BS(.54), 8)
    a.t([(u - .62, y, zt), (u + .62, y, zt)], .11, BS(.5), 8); a.c(.2, .34, (u, y - .17, zt), BS(.56), 10)
    a.t([(u, y, zt), (u, y + .75, zt), (u, y + 1.02, zt - .18), (u, y + 1.05, zt - .6), (u, y + .88, zt - .95), (u, y + .55, zt - 1.02)], .12, BS(.52), 8); a.c(.16, .14, (u, y + .42, zt - 1.02), BS(.6), 8)
    a.t([(u + .25, y, zt - .05), (u + 1.0, y - .9, zt - .1), (u + 1.5, y - .6, zt - .05), (u + 1.25, y + .5, zt)], .06, IR(.3), 6); a.t([(u + 1.25, y + .3, zt), (u + 1.25, y + .95, zt - .1)], .08, EN(.8), 7); a.add(at(cyl(.2, .1, 10, 0, .26), (u + 1.25, y + .95, zt - .12), (-50, 0, 0)), BS(.55), True)
    a.b((.1, .1, .7), (u + 1.25, y + .35, -.4), BS(.5)); a.t([(u - 1.35, 2.7, zt - .5), (u - 1.35, 2.7, zt - .02), (u - 1.35, 2.5, zt + .06), (u - 1.35, .2, zt + .06)], .13, BS(.44), 8); a.c(.26, .1, (u - 1.35, .2, zt + .06), BS(.5), 10)
    # a towel over the side, the duckboard, a pail under the rim
    e = 1 if k else -1; cz = zc - 2.5
    sheet(a, lambda p, q: V(u + e * (1.3 + min(p * 1.6, .62) + (.05 * math.sin(q * 9) * p if p > .4 else 0)), 3.36 + .03 * math.sin(q * 11) - max(0, p * 2.5 - .9), cz + (q - .5) * 1.3), 10, 6, lambda c: (u + e * .8, 2.4, c.z), EN(.7))
    for i in range(6): a.b((.2, .08, 4.4), (u - e * (2.36 + i * .23), .17, zc - .6), OK(.46, i))
    for z in (-1.8, 0, 1.8): a.b((1.4, .1, .24), (u - e * 2.94, .08, zc - .6 + z), OK(.36))
    a.hold('Bath%d' % k, u - 1.95, u + 1.95, 3.4, 8.6, .6)


def valve_board(a, u, rng):
    """the mixing station over a bath: a bevelled marble slab in a nickel frame, three dials, two wheel valves on a brass
    manifold, a tube thermometer, its pipes down to the bath's foot. Top y 8.3: the wall lamp hangs at 9.0"""
    a.b((4.7, 3.5, .16), (u, 6.5, -.08), IR(.3)); a.b((4.4, 3.2, .22), (u, 6.5, -.2), MB(.74), .05)
    for e in (-1, 1): a.b((.16, 3.6, .2), (u + e * 2.32, 6.5, -.2), ST(.66), .03); a.b((4.8, .16, .2), (u, 6.5 + e * 1.74, -.2), ST(.66), .03); [a.add(at(lathe([(0, .16), (.1, .14), (.15, .05), (.15, 0)], 8), (u + e * 1.95, 6.5 + f * 1.38, -.31), FWD), BS(.56), True) for f in (-1, 1)]
    for x, r in ((-1.15, .48), (0, .4), (1.15, .48)): dial(a, u + x, 7.35, -.31, r, rng)
    y = 5.75; a.t([(u - 1.6, y, -.62), (u + 1.6, y, -.62)], .13, BS(.5), 8); [a.c(.19, .14, (u + x, y, -.62), BS(.58), 8, (0, 0, 90)) for x in (-1.5, -.55, .7, 1.64)]
    for e in (-1, 1):
        x = u + e * 1.05; a.c(.2, .4, (x, y, -.5), BS(.54), 8, FWD); a.t([(x, y, -.7), (x, y, -1.05)], .06, BS(.56), 6); wheel(a, x, y, -1.05, .4, IR(.36) if e < 0 else BS(.46)); a.c(.1, .08, (x, y, -1.04), BS(.6), 8, FWD)
        a.b((.12, .12, .4), (u + e * 1.6, y, -.45), BS(.5)); a.t([(x, y, -.62), (x, 4.9, -.62), (u + e * .62, 4.55, -.7), (u + e * .62, 4.2, -.82)], .09, BS(.46), 7)
    a.c(.1, 1.3, (u, 5.55, -.42), GL(.5), 8); a.c(.14, .16, (u, 5.45, -.42), BS(.56), 8); a.c(.14, .12, (u, 6.8, -.42), BS(.56), 8); a.b((.34, 1.1, .03), (u, 6.2, -.325), EN(.84))


def slab(a, u, rng, curtain):
    """a bath partition: marble slabs between nickel posts on a tiled kerb, a curtain rail round the bay tied to the wall"""
    z0, z1 = -.95, -6.2; a.b((.6, .5, z0 - z1 + .3), (u, .25, (z0 + z1) / 2), PT(.34), .04)
    for k in range(2): zc = z0 - .15 - (k + .5) * 2.5; a.b((.2, 5.4, 2.34), (u, 3.3, zc), MB(.7, k), .05); a.b((.3, .1, 2.2), (u, .62, zc), ST(.5))
    for z in (z0, -3.6, z1): a.c(.13, 7.0 if z == z1 else 6.4, (u, .5, z), ST(.62), 8); a.c(.24, .14, (u, .5, z), ST(.52), 8); [a.b((.34, .18, .3), (u, y, z), ST(.56), .03) for y in (1.5, 5.3)]
    a.t([(u, 6.3, z0), (u, 6.3, z1)], .1, ST(.64), 7); a.add(at(sphere(.2, 8, 6), (u, 6.95, z0)), ST(.6), True)
    a.t([(u, 7.4, z1), (u, 8.5, z1)], .09, ST(.62), 7); a.t([(u, 8.5, -.04), (u, 8.5, z1 - 2.4)], .09, ST(.62), 7); a.c(.22, .1, (u, 8.5, 0), ST(.5), 8, FWD); a.t([(u, 8.5, z1 - 2.3), (u, 12.6, -.04)], .035, ST(.5), 4)
    n = 7 if curtain else 5
    for i in range(n): z = z1 - .25 - i * (.3 if curtain else .26); a.add(at(ring_tube(V(0, 0, 0), .15, .03, 7, 3, 'X'), (u, 8.42, z)), BS(.5)); h = rng.uniform(6.2, 6.6); a.add(hull([V(u + e * (.1 if t else .17) + (.09 if i % 2 else -.09), 8.3 - (0 if t else h), z + f * (.12 if t else .19)) for e in (-1, 1) for f in (-1, 1) for t in (0, 1)]), CV((.62, .56)[i % 2]))
    a.hold('Slab', u - .32, u + .32, 7.4, 6.4, .5)


def bath_items():
    P = Prop(N_ + 'BathItems'); rng = random.Random(77); a = W(P, 'suite', 'N')
    for k, x in enumerate((-86.0, -78.7)): bath(a, a.u(x), k, rng); valve_board(a, a.u(x), rng)
    slab(a, a.u(-82.3), rng, False); slab(a, a.u(-75.0), rng, True)
    for x in (-86.0, -78.7):                                                                                   # a slotted gutter across the foot of the bay
        a.b((6.2, .05, .9), (x, .035, -9.2), IR(.3)); [a.b((.1, .05, .7), (x - 2.9 + i * .36, .06, -9.2), IR(.5)) for i in range(17)]
    x = a.u(-89.0); a.b((1.5, .16, 1.2), (x, 2.2, -8.4), OK(.46), .04)                                         # the attendant's stool
    a.hold('Stool', x - .75, x + .75, 2.3, 9.0, 7.8)
    for e in (-1, 1):
        for f in (-1, 1): a.b((.14, 2.2, .14), (x + e * .56, 1.1, -8.4 + f * .42), OK(.36), 0, (f * -5, 0, e * 5))
    return P


# ------------------------------------------------------------------ the barred cells
def chain(a, pts, sh, r=.11):
    """links along a path, every other one turned"""
    k = 0; step = r * 1.75
    for p, q in zip(pts, pts[1:]):
        d = q - p; n = max(1, round(d.length / step)); yaw = math.degrees(math.atan2(d.x, d.z)); pitch = -math.degrees(math.asin(max(-1, min(1, d.y / max(d.length, 1e-6)))))
        for i in range(n): c = p + d * ((i + .5) / n); L = ring_tube(V(0, 0, 0), r, r * .27, 7, 4, 'Y' if k % 2 else 'X'); bmesh.ops.scale(L, vec=(1, 1, 1.35), verts=L.verts); a.add(at(L, (c.x, c.y, c.z), (pitch, yaw, 0)), sh); k += 1


def cage(P, cx, k, rng):
    """a barred cell in place of the map's CageBay (bars only, one ran across its own open door): corner posts and jambs on
    bolted feet, round bars through riveted straps, kick plates, a barred roof, the door shut on its hinges, lock and
    chain, a meal hatch, and what is left inside. Nobody gets in, shots pass (Build/BlackwellDress)"""
    a = At(P, cx, 0, 35.0); fr = IR(.36); pl = IR(.28, k); D_ = -8.0
    for x, z in ((-6, D_), (6, D_), (-2.05, D_), (2.05, D_)):
        a.b((.42, 10.3, .42), (x, 5.15, z), fr, .04); a.b((.9, .14, .9), (x, .07, z), fr); bolts(a, [(x + e * .33, .14, z + f * .33) for e in (-1, 1) for f in (-1, 1)], IR(.5), .07, .07, (0, 0, 0))
        a.add(at(lathe([(0, .5), (.1, .46), (.2, .3), (.14, .12), (.26, .06), (.26, 0)], 8), (x, 10.3, z)), fr, True)
    for x in (-6, 6): a.b((.4, 10.2, .3), (x, 5.1, -.16), fr)
    for s, (x0, x1) in ((-1, (-5.8, -2.25)), (1, (2.25, 5.8))):                                                 # front panels: kick plate, strap, head
        c, w_ = (x0 + x1) / 2, x1 - x0; a.b((w_, 1.5, .14), (c, 1.0, D_), pl); a.b((w_, .14, .24), (c, 1.78, D_), fr); a.b((w_, .34, .22), (c, 5.0, D_), fr); a.b((w_, .34, .22), (c, 8.6, D_), fr)
        bolts(a, [(x0 + .25 + i * (w_ - .5) / 5, y, D_ - .07 - (.04 if y > 3 else 0)) for i in range(6) for y in (.45, 1.5, 5.0, 8.6)], IR(.48))
    a.b((12.4, .5, .5), (0, 10.0, D_), fr, .04); a.b((4.1, .9, .18), (0, 9.4, D_), pl); bolts(a, [(x, y, D_ - .09) for x in (-1.8, -.9, .9, 1.8) for y in (9.15, 9.65)], IR(.48))
    a.add(at(cyl(.36, .06, 16), (0, 9.4, D_ - .09), FWD), EN(.76), True); a.b((.3, .34, .03), (0, 9.4, D_ - .16), IR(.14))                                             # an enamel number plate, worn off
    for e in (-1, 1):                                                                                             # the sides
        a.b((.14, 1.5, 7.4), (e * 6, 1.0, -4.1), pl); a.b((.22, .34, 7.4), (e * 6, 5.0, -4.1), fr); a.b((.36, .36, 7.7), (e * 6, 10.0, -4.0), fr); bolts(a, [(e * 6.07, y, -.9 - i * 1.28) for i in range(6) for y in (.5, 1.5)], IR(.48), .07, .07, (0, 0, -90 * e))
    for s, (x0, x1) in ((-1, (-5.79, -2.26)), (1, (2.26, 5.79))): [a.c(.085, 8.3, (x0 + (i + .5) * (x1 - x0) / 6, 1.7, D_), IR(.4), 6) for i in range(6)]
    for e in (-1, 1): [a.c(.085, 8.3, (e * 6, 1.7, -.7 - i * .58), IR(.4), 6) for i in range(12)]
    # the door: its own frame, hung on three hinges at x -1.85, bars through a lock rail
    for x in (-1.68, 1.68): a.b((.26, 8.5, .2), (x, 4.6, D_ - .02), fr, .02)
    for y, h in ((.45, .3), (4.5, .5), (8.72, .3)): a.b((3.5, h, .2), (0, y, D_ - .02), fr, .02)
    a.b((3.1, 1.2, .1), (0, 1.15, D_), pl); bolts(a, [(x, y, D_ - .05) for x in (-1.35, -.45, .45, 1.35) for y in (.75, 1.6)], IR(.48)); [a.c(.085, 6.9, (-1.15 + i * .46, 1.7, D_), IR(.4), 6) for i in range(6)]
    for y in (1.6, 4.6, 7.8): a.c(.13, .6, (-1.86, y - .3, D_ - .16), IR(.46), 8); a.b((.9, .22, .07), (-1.45, y, D_ - .15), IR(.46))
    for i in range(1, 12): a.c(.07, 7.8, (-6 + i, 10.02, -.1), IR(.3), 5, FWD)                                # barred roof
    for z in (-2.7, -5.4): a.b((12, .12, .3), (0, 10.14, z), fr)
    # lock case on the jamb, a chain hung from it; the meal hatch in the other panel
    a.b((.7, 1.3, .62), (1.5, 4.5, D_ - .04), ST(.36), .05); a.b((.3, .5, .05), (1.46, 4.6, D_ - .37), BS(.46)); a.b((.07, .2, .03), (1.46, 4.55, D_ - .41), IR(.08)); bolts(a, [(1.5 + e * .25, 4.5 + f * .52, D_ - .35) for e in (-1, 1) for f in (-1, 1)], IR(.5), .05)
    path = [V(1.38, 3.3, D_ - .34), V(1.7, 3.12, D_ - .4), V(2.05, 3.1, D_ - .42), V(2.4, 3.2, D_ - .3), V(2.46, 3.26, D_), V(2.1, 3.28, D_ + .34), V(1.5, 3.3, D_ + .3), V(1.3, 3.32, D_)]   # a chain round door and jamb
    chain(a, path + path[:1], ST(.48)); chain(a, [V(1.95, 3.05, D_ - .42), V(1.98, 2.3, D_ - .4), V(1.96, 1.7, D_ - .42)], ST(.46))
    a.b((.5, .56, .22), (1.95, 2.72, D_ - .52), BS(.36), .04); a.t([(1.81, 2.98, D_ - .52), (1.81, 3.2, D_ - .5), (2.09, 3.2, D_ - .5), (2.09, 2.98, D_ - .52)], .045, ST(.6), 5)
    x = -4.0; a.b((2.1, 1.3, .12), (x, 3.4, D_ - .06), pl); a.b((1.7, .8, .06), (x, 3.45, D_ - .13), IR(.1)); a.b((2.0, .1, .9), (x, 2.9, D_ - .52), fr); [a.b((.1, .5, .1), (x + e * .85, 2.65, D_ - .3), fr, 0, (40, 0, 0)) for e in (-1, 1)]
    a.c(.4, .06, (x - .3, 2.96, D_ - .5), ST(.56), 10, (0, 0, 0), .5); a.c(.16, .34, (x + .5, 2.95, D_ - .5), ST(.5), 8)                                              # tin plate, cup
    # inside: an iron basin on its bracket, a plank shelf, the wall ring with cuffs, tally marks, a heap of bedding
    x = -2.6; a.add(at(lathe([(0, 0), (.5, .05), (.85, .4), (.95, .75), (.82, .75), (.7, .42), (0, .2)], 12), (x, 2.6, -.95)), EN(.6), True); a.b((1.9, 1.1, .12), (x, 3.9, -.06), EN(.62), .03); a.t([(x, 2.65, -.95), (x, 2.0, -.95), (x, 1.8, -.7), (x, 1.8, 0)], .1, IR(.34), 7); a.t([(x, 3.9, -.1), (x, 3.9, -.5), (x, 3.65, -.6)], .07, BS(.42), 6); a.b((.36, .07, .07), (x, 4.05, -.35), BS(.46))
    a.add(hull([V(x + p, 3.28 + q, -.1) for p, q in ((-.1, .5), (.12, .48), (.05, -.2), (-.03, -.25))] + [V(x, 3.3, -.13)]), OK(.3))                                              # rust below the tap
    x = .4; a.b((2.4, .14, .8), (x, 5.6, -.42), OK(.34), .02); [a.b((.1, .7, .1), (x + e * 1.0, 5.3, -.2), fr, 0, (35, 0, 0)) for e in (-1, 1)]; a.c(.14, .3, (x - .7, 5.67, -.4), ST(.5), 8); [a.b((.5 - i * .04, .12, .66), (x + .5, 5.73 + i * .12, -.4), (BR(.36), PT(.4), OK(.5))[i], 0, (0, rng.uniform(-12, 12), 0)) for i in range(3)]
    a.b((.5, .5, .1), (x, 3.3, -.05), fr); a.add(at(ring_tube(V(0, 0, 0), .2, .05, 8, 4, 'Z'), (x, 3.15, -.16)), IR(.5))
    for e in (-1, 1):
        for i in range(8): a.add(at(ring_tube(V(0, 0, 0), .1, .028, 6, 3, 'Z' if i % 2 else 'X'), (x + e * (.06 + i * .045), 2.95 - i * .15, -.2)), ST(.44))
        a.add(at(ring_tube(V(0, 0, 0), .22, .06, 9, 4, 'Y'), (x + e * .42, 1.66, -.3)), ST(.5))
    for g in range(3 + k):
        gx, gy = 1.9 + (g % 3) * .75, 6.6 - (g // 3) * .7
        for i in range(4): a.b((.04, .46, .02), (gx + i * .12, gy, -.1), IR(.14), 0, (0, 0, rng.uniform(-6, 6)))
        a.b((.04, .62, .02), (gx + .18, gy, -.115), IR(.14), 0, (0, 0, 62))
    for i in range(7): a.add(at(hull([V(rng.uniform(-.7, .7), rng.uniform(0, .34), rng.uniform(-.5, .5)) for _ in range(12)]), (-4.7 + rng.uniform(-.5, .5), .02, -3.4 + rng.uniform(-1.1, 1.1)), (0, rng.uniform(0, 180), 0)), (CV(.46), CV(.36), PT(.34))[i % 3], True)
    a.b((1.5, .05, 1.5), (-.6, .04, -4.4), IR(.28)); [a.b((1.3, .05, .09), (-.6, .07, -4.9 + i * .25), IR(.46)) for i in range(5)]
    a.hold('Cage%d' % k, -6.2, 6.2, 10.3, 8.2)


def cage_items():
    P = Prop(N_ + 'CageItems'); rng = random.Random(88)
    for k, cx in enumerate((-95, -81, -52)): cage(P, cx, k, rng)
    return P


def pillow(a, x0, x1, y0, y1, z, sh, btn, d=.36):
    """one stuffed square of cell padding, tufted at its middle"""
    g = .05; bm = bmesh.new(); R = []
    for i, dz in ((0, 0), (.1, .6), (.34, 1.0)): R.append([bm.verts.new((x, y, z - dz * d)) for x, y in ((x0 + g + i, y0 + g + i), (x1 - g - i, y0 + g + i), (x1 - g - i, y1 - g - i), (x0 + g + i, y1 - g - i))])
    c = bm.verts.new(((x0 + x1) / 2, (y0 + y1) / 2, z - d * .62))
    for p, q in zip(R, R[1:]):
        for k in range(4): bm.faces.new((p[k], p[(k + 1) % 4], q[(k + 1) % 4], q[k]))
    for k in range(4): bm.faces.new((R[2][k], R[2][(k + 1) % 4], c))
    bm.normal_update()
    for f in bm.faces:
        m = f.calc_center_median(); out = V((m.x - (x0 + x1) / 2) * .3, (m.y - (y0 + y1) / 2) * .3, -1)
        if f.normal.dot(out) < 0: f.normal_flip()
    a.add(bm, sh, True); a.c(.1, .06, ((x0 + x1) / 2, (y0 + y1) / 2, z - d * .6), btn, 5, FWD)


def cell_walls():
    """the padded cells really padded: a stuffed square on every stitch of the quilting, some burst or gone"""
    P = Prop(N_ + 'CellWalls')
    for k, rx in enumerate((-110, -94, -78)):
        rid = 'cellS%d' % k; rng = random.Random(400 + k); torn = {0: ('E', -9.5, 5.2), 1: ('W', -15.6, 6.6), 2: ('E', -12.5, 4.6)}[k]
        for side in 'SWE':
            a = W(P, rid, side); lo, hi = a.span(*((rx + 1.4, rx + 14.6) if side == 'S' else (-30.6, -5.4))); n = round((hi - lo) / 2); w = (hi - lo) / n
            for i in range(n):
                for j in range(6):
                    u, y = lo + (i + .5) * w, 1.1 + j * 2.0; wz = u * a.sg
                    if side == torn[0] and abs(wz - torn[1]) < 2.4 and abs(y - torn[2]) < 2.7: continue
                    if side == 'W' and -21.4 < wz < -14.6 and 2.4 < y < 5.8: continue                             # the writing
                    if side == 'W' and wz < -23 and y < 2: continue                                              # the mattress
                    if side == 'S' and rng.random() < .05: a.b((w - .2, 1.8, .1), (u, y, -.42), OK(.2)); cloth(a, u, y + .8, w - .4, 1.5, CV(.46), rng, -.6, 3); continue
                    pillow(a, u - w / 2, u + w / 2, y - 1.0, y + 1.0, -.4, CV(.5 if y < 2 else (.58, .62, .66)[(i * 7 + j * 3) % 3]), BR(.3))
    return P


# ------------------------------------------------------------------ the power room (floor y -18, 12 high)
def stanchion(a, u, h, sh):
    """a riveted steel I column on a bolted foot, with a knee bracket under the ceiling beam"""
    a.b((1.5, 1.0, 1.15), (u, .5, -.58), CN(.5), .06); a.b((1.25, .14, 1.0), (u, 1.07, -.55), sh); bolts(a, [(u + e * .48, 1.14, -.55 + f * .34) for e in (-1, 1) for f in (-1, 1)], IR(.52), .08, .1, (0, 0, 0))
    a.b((.16, h - 1.1, .7), (u, 1.1 + (h - 1.1) / 2, -.55), sh)
    for z in (-.18, -.92): a.b((.95, h - 1.1, .12), (u, 1.1 + (h - 1.1) / 2, z), sh)
    bolts(a, [(u + e * .33, 1.7 + i * 1.35, -.98) for e in (-1, 1) for i in range(int((h - 2) / 1.35) + 1)], IR(.5), .07, .05)
    for y in (3.9, 7.4): a.b((.9, .1, .66), (u, y, -.55), sh)
    a.add(hull([V(u + e * .06, y, z) for e in (-1, 1) for y, z in ((h - .05, -.95), (h - .05, -2.5), (h - 1.9, -.95))]), sh); a.b((.5, .1, 1.7), (u, h - .02, -1.7), sh)


def girder(c, z, x0, x1, sh):
    """a ceiling I beam along x with rivets on its web"""
    T_ = c.top_; L, m = x1 - x0, (x0 + x1) / 2; c.b((L, 1.0, .18), (m, T_ - .55, z), sh); [c.b((L, .12, .9), (m, y, z), sh) for y in (T_ - .06, T_ - 1.06)]
    for i in range(int(L / 2.2)): [c.c(.06, .05, (x0 + 1 + i * 2.2, T_ - .55, z + e * .09), IR(.5), 5, (90 * e, 0, 0)) for e in (-1, 1)]


def tray(a, pts, w, rng, n=5):
    """a cable ladder through local points along one wall, loaded with cloth and lead cables"""
    for p, q in zip(pts, pts[1:]):
        p, q = V(*p), V(*q); d = q - p; L = d.length; m = (p + q) / 2; up = abs(d.y) > abs(d.x)
        for e in (-1, 1): a.b((.08, L, .3) if up else (L, .08, .3), (m.x + (e * w / 2 if up else 0), m.y + (0 if up else e * w / 2), m.z), ST(.46))
        for i in range(int(L / .9)): t = p + d * ((i + .5) / int(L / .9)); a.b((w, .07, .07) if up else (.07, w, .07), (t.x, t.y, t.z + .08), ST(.42))
        for i in range(max(2, int(L / 4.5))): t = p + d * ((i + .5) / max(2, int(L / 4.5))); a.b((w + .3, .16, .3) if up else (.16, w + .3, .3), (t.x, t.y, t.z / 2 + .02), IR(.4))
    for i in range(n):
        o = (i + .5) / n - .5; path = []
        for j, p in enumerate(pts):
            q = pts[j + 1] if j + 1 < len(pts) else pts[j - 1]; up = abs(q[1] - p[1]) > abs(q[0] - p[0]); pv = pts[j - 1] if j else q; upv = abs(pv[1] - p[1]) > abs(pv[0] - p[0])
            path.append((p[0] + (o * w * .86 if up or upv else 0), p[1] + (o * w * .86 if not (up and upv) else 0), p[2] - .16 - (i % 2) * .05))
        a.t(path, rng.choice((.08, .1, .12)), (IR(.18), CV(.36), IR(.28), BR(.26), PT(.3))[i % 5], 6)


def fan(a, u, y, r, sh):
    """the extraction fan: a steel ring in a framed wall opening, five dished blades, a guard, louvres gone to rust"""
    a.b((r * 2 + 1.3, r * 2 + 1.3, .2), (u, y, -.1), IR(.36), .04); a.add(at(lathe([(r + .34, 0), (r + .34, .5), (r + .16, .62), (r, .5), (r, .02)], 24), (u, y, -.12), FWD), sh, True); a.c(r + .02, .04, (u, y, -.18), IR(.06), 24, FWD)
    bolts(a, [(u + e * (r + .42), y + f * (r + .42), -.2) for e in (-1, 1) for f in (-1, 1)], IR(.52), .12, .1)
    for k in range(5): t = k * 72 + 12; a.b((r * .46, r * .84, .07), (u - math.sin(math.radians(t)) * r * .52, y + math.cos(math.radians(t)) * r * .52, -.42), ST(.42), .02, (0, 28, t))
    a.c(.36, .34, (u, y, -.3), IR(.4), 12, FWD); a.c(.2, .1, (u, y, -.64), BS(.4), 8, FWD)
    for q in (r * .45, r * .8): a.add(at(ring_tube(V(0, 0, 0), q, .035, 20, 3, 'Z'), (u, y, -.8)), IR(.46))
    for k in range(4): a.b((r * 2.1, .07, .05), (u, y, -.78), IR(.46), 0, (0, 0, k * 45))


def gen_walls():
    P = Prop(N_ + 'GenWalls'); rng = random.Random(90); s1, s2 = PT(.36), PT(.3); H_ = 11.0; n, s, w, e = (W(P, 'gen', q) for q in 'NSWE'); c = ceil(P, 'gen')
    Z_ = (51.4, 66.9, 81.6); C_ = {'W': (51.4, 66.9, 81.6, 94.0), 'E': (51.4, 66.9, 81.6)}
    for q, a in (('W', w), ('E', e)):
        for z in C_[q]: stanchion(a, a.u(z), H_, s1); a.hold('Col%s%d' % (q, z), a.u(z) - .75, a.u(z) + .75, H_, 1.16)
    for z in Z_: girder(c, z, 37, 71, s2)
    # glazed brick to shoulder height with a bullnose, then the concrete's shutter lines; openings and fixtures left clear
    def dado(a, spans, h=4.4):
        for u0, u1 in spans:
            u0, u1 = a.span(u0, u1); L, m = u1 - u0, (u0 + u1) / 2; a.b((L, h, .2), (m, h / 2, -.1), PT(.4)); a.b((L, .34, .34), (m, h + .1, -.17), PT(.26), .05); a.b((L, .6, .3), (m, .3, -.15), IR(.26))
            for j in range(1, int(h / .72)): a.b((L, .035, .21), (m, .3 + j * .72, -.1), PT(.24))
            for j in range(1, int(h / .72)):
                for i in range(int(L / 1.6)): a.b((.035, .7, .212), (u0 + (i + .5 + (j % 2) * .5) * L / int(L / 1.6), .66 + (j - 1) * .72 + .36, -.1), PT(.24)) if u0 + .1 < u0 + (i + .5 + (j % 2) * .5) * L / int(L / 1.6) < u1 - .1 else None
    dado(w, ((49, 54.2), (66, 95))); dado(e, ((49, 55.8), (66.2, 85.2))); dado(s, ((37, 71),)); dado(n, ((37, 45.4), (58.6, 71)))
    for a, (u0, u1) in ((w, (66, 95)), (e, (67.5, 85.2)), (s, (37, 71))):
        u0, u1 = a.span(u0, u1)
        for y in (6.7, 9.0): a.b((u1 - u0, .1, .08), ((u0 + u1) / 2, y, -.04), CN(.3))
    broken(w, w.u(74.4), 7.5, 1.9, 1.2, 91, CN(.5)); crumbs(w, w.u(74.4), 2.4, 1.2, CN(.5), rng, 8); broken(s, s.u(52.6), 7.6, 1.9, 1.1, 93, CN(.5))
    fan(s, s.u(66.8), 8.0, 1.75, ST(.5))
    # cables: from the switchboard's top round the west wall, and from the transformer up to the same run
    tray(n, [(45.0, 10.0, -.35), (37.5, 10.0, -.35)], 1.1, rng); tray(w, [(w.u(94.6), 10.0, -.35), (w.u(68.0), 10.0, -.35)], 1.1, rng); tray(n, [(59.4, 10.0, -.35), (70.6, 10.0, -.35)], 1.1, rng)
    tray(e, [(e.u(85), 10.0, -.35), (e.u(80.6), 10.0, -.35), (e.u(80.6), 1.0, -.35)], .9, rng, 4)
    pipes(s, s.u(38), s.u(62.6), 10.4, IR(.4), .2, 2, 6.0, s.u(49.5))
    return P


def accumulators(a, u, rng):
    """the station battery: two oak tiers of glass jars, lead plates in them, copper straps from jar to jar"""
    for y, d, z in ((1.0, 1.5, -1.65), (3.3, 1.3, -.72)):
        a.b((8.4, .2, d), (u, y, z), OK(.34), .02); a.b((8.4, .3, .1), (u, y + .02, z - d / 2), OK(.28))
        for i in range(7):
            x = u - 3.6 + i * 1.2; gone = rng.random() < .16
            if gone: a.b((.9, .05, .9), (x, y + .13, z), IR(.2)); [a.add(at(hull([V(rng.uniform(-.2, .2), rng.uniform(0, .14), rng.uniform(-.15, .15)) for _ in range(6)]), (x + rng.uniform(-.3, .3), y + .12, z + rng.uniform(-.3, .3))), GL(.5)) for _ in range(4)]; continue
            a.b((1.0, 1.3, 1.0), (x, y + .76, z), GL(.36), .06); a.b((1.06, .1, 1.06), (x, y + 1.42, z), GL(.52), .02); a.b((.9, .08, .9), (x, y + 1.36, z), IR(.16)); [a.b((.08, .95, .04), (x - .32 + j * .16, y + .7, z - .515), IR(.34)) for j in range(5)]
            for f in (-1, 1): a.c(.07, .26, (x + f * .28, y + 1.42, z), ST(.4), 6)
            if i < 6: a.b((.68, .05, .12), (x + .6, y + 1.66, z), BR(.5))
    for x in (u - 4.0, u - .02, u + 4.0): a.b((.24, 3.4, .24), (x, 1.7, -.3), OK(.28)); a.b((.24, 3.4, .24), (x, 1.7, -1.3), OK(.28)); a.b((.24, 1.0, .24), (x, .5, -2.2), OK(.28)); a.b((.2, .24, 2.2), (x, .78, -1.3), OK(.28))
    a.hold('Battery', u - 4.25, u + 4.25, 4.8, 2.5)


def desk(a, u, rng):
    """the attendant's desk: a sloped steel console with dials, lamps, throws and knobs, a raised meter board behind"""
    w = 6.6; a.add(hull([V(u + e * w / 2, y, z) for e in (-1, 1) for y, z in ((.3, -.1), (3.3, -2.5), (.3, -2.2), (3.9, -1.2), (3.9, -.1))]), PT(.36)); a.b((w - .3, .3, 1.9), (u, .15, -1.15), IR(.26))
    a.b((w + .1, 2.9, .9), (u, 5.2, -.5), PT(.32), .06); a.b((w + .3, .2, 1.1), (u, 6.72, -.55), PT(.26), .04); a.b((w + .14, .16, 1.34), (u, 3.94, -.66), IR(.3))
    for i in range(5): dial(a, u - 2.5 + i * 1.25, 5.65, -.95, .44, rng, IR(.3) if i % 2 else None); a.b((.5, .16, .04), (u - 2.5 + i * 1.25, 4.96, -.96), BS(.5))
    for i in range(3): x = u - 2.2 + i * 2.2; a.b((1.98, 1.9, .06), (x, 1.8, -2.36), PT(.3), 0, (7, 0, 0)); a.b((.4, .1, .12), (x + .6, 2.2, -2.44), BS(.4)); [a.b((1.3, .06, .05), (x, 1.2 + j * .18, -2.31), IR(.16)) for j in range(3)]
    sl = math.degrees(math.atan2(.6, 1.3))
    def top(x, t, h=0.0): return (u + x, 3.9 - .6 * t + h, -1.2 - 1.3 * t)
    for i in range(6):                                                                                                                                # throws in slotted plates
        x = -2.7 + i * .6; p = top(x, .42, .03); a.b((.42, .05, .95), p, IR(.2), 0, (-sl, 0, 0)); f = rng.choice((-24, 18, 22)); q = top(x, .42, .1); ty = math.radians(f - 10); tip = (q[0], q[1] + math.cos(ty) * .75, q[2] + math.sin(ty) * .75); a.t([q, tip], .045, ST(.6), 5); a.add(at(sphere(.12, 8, 5), tip), IR(.1), True)
    for i in range(10): p = top(1.1 + (i % 5) * .42, .28 + (i // 5) * .36, .02); a.add(at(lathe([(0, .16), (.1, .13), (.12, 0)], 8), p, (-sl, 0, 0)), (PT(.6), BS(.6), EN(.7))[i % 3], True)
    a.b((1.5, .04, 1.1), top(-1.0, .86, .04), EN(.8), 0, (-sl, 8, 0)); a.t([(u + 2.8, 6.8, -.5), (u + 2.8, 7.7, -.6), (u + 2.5, 8.0, -1.2)], .05, BS(.42), 5); a.add(at(cyl(.2, .5, 10, 0, .5), (u + 2.5, 7.45, -1.3)), PT(.3), True)
    a.hold('Desk', u - w / 2 - .1, u + w / 2 + .1, 6.8, 2.6)


def bench(a, u, rng):
    """a fitter's bench: thick scarred top, drawers, an engineer's vice, tools on the board, a can and rags"""
    w = 8.0; [a.b((w, .26, .6), (u, 3.1, -.35 - i * .61), OK((.36, .42, .32, .4)[i]), .02) for i in range(4)]; a.b((w - .3, .5, .12), (u, 2.75, -2.3), OK(.28)); a.b((w - .6, .14, 1.9), (u, .7, -1.2), OK(.3))
    for e in (-1, 1):
        for z in (-.3, -2.2): a.b((.36, 3.0, .36), (u + e * (w / 2 - .3), 1.5, z), OK(.28), .02)
    a.b((1.8, 2.0, 2.0), (u + 2.4, 1.9, -1.25), OK(.32)); [(a.b((1.6, .52, .08), (u + 2.4, 1.25 + j * .62, -2.28), OK(.4)), a.b((.5, .08, .12), (u + 2.4, 1.3 + j * .62, -2.36), BS(.4))) for j in range(3)]
    x = u - 2.8; a.c(.5, .2, (x, 3.23, -1.9), IR(.36), 10); a.b((.7, .5, .9), (x, 3.65, -1.8), IR(.36), .06); [a.b((1.1, .6, .26), (x, 4.05, z), IR(.42), .04) for z in (-1.9, -2.45)]; a.t([(x, 3.75, -2.5), (x, 3.75, -3.0)], .08, ST(.6), 7); a.t([(x - .5, 3.75, -2.95), (x + .5, 3.75, -2.95)], .05, ST(.6), 5)
    # (the board stands clear of the dado's bullnose: their faces shared one plane and flickered, user 2026-12-16)
    a.b((w - .4, 3.0, .12), (u, 5.3, -.44), OK(.26)); [a.b((w - .2, .16, .2), (u, 5.3 + e * 1.52, -.46), OK(.34)) for e in (-1, 1)]
    for i in range(6): x = u - 3.2 + i * .62; h = 1.9 - i * .2; a.b((.16, h, .07), (x, 5.9 - h / 2 + .4, -.56), ST(.56)); [a.add(at(ring_tube(V(0, 0, 0), .16, .05, 7, 3, 'Z'), (x, y, -.56)), ST(.56)) for y in (6.3 + .06, 6.3 - h - .06)]        # spanners, big to small
    for x, l in ((1.0, 1.9), (1.7, 1.5)): a.b((.13, l, .13), (u + x, 5.1, -.58), OK(.5)); a.b((.75, .32, .32), (u + x, 5.1 + l / 2, -.62), ST(.4), .04)
    a.add(hull([V(u + 2.3 + p, 4.8 + q, z) for p, q in ((0, 1.2), (.5, 1.25), (1.3, -.6), (1.15, -.65))for z in (-.52, -.56)]), ST(.6)); a.b((.6, .5, .12), (u + 2.5, 6.15, -.56), OK(.46), .04)
    a.c(.32, .7, (u + .6, 3.23, -1.0), PT(.34), 10); a.c(.3, .3, (u + .6, 3.93, -1.0), PT(.34), 10, (0, 0, 0), .06); a.t([(u + .6, 4.2, -1.0), (u + 1.0, 4.5, -1.2)], .035, BS(.5), 5)
    for i in range(4): a.add(at(hull([V(rng.uniform(-.35, .35), rng.uniform(0, .16), rng.uniform(-.3, .3)) for _ in range(9)]), (u - .6 + i * .22, 3.23, -1.3 + (i % 2) * .3)), CV((.4, .54)[i % 2]), True)
    a.hold('Bench', u - w / 2, u + w / 2, 6.9, 2.6)


def drum(P, x, z, k, rng, lying=False):
    c = At(P, x, -18.0 + (1.0 if lying else 0), z, rng.uniform(0, 360)); r = (0, 0, 90) if lying else (0, 0, 0); body = [(0, .06), (.86, .06), (.86, 0), (.96, 0), (.96, .12), (.9, .16)] + [q for y in (.98, 1.96) for q in ((.9, y - .08), (.97, y), (.9, y + .08))] + [(.9, 2.8), (.96, 2.86), (.96, 2.98), (.86, 2.98), (.86, 2.9), (0, 2.9)]
    c.add(at(lathe(body, 16), (1.5, 0, 0) if lying else (0, 0, 0), r), (PT(.34), BR(.4), IR(.36))[k % 3], True); c.add(at(cyl(.14, .1, 8), (1.5 - 2.9, .5, 0) if lying else (.5, 2.9, 0), r), BS(.44), True)


def gen_items():
    P = Prop(N_ + 'GenItems'); rng = random.Random(95); n, s, w, e = (W(P, 'gen', q) for q in 'NSWE'); f = At(P, 0, -18.0, 0)
    accumulators(w, w.u(74.3), rng); bench(s, s.u(44.4), rng); desk(n, 64.4, rng)
    # plates over the cable trench: generator -> switchboard, one lifted off and leaning on the plinth
    x0, z0, z1 = 47.4, 68.6, 91.4
    for q in (-1, 1): f.b((.22, .1, z1 - z0), (x0 + q * 1.15, .05, (z0 + z1) / 2), IR(.42))
    f.b((2.1, .03, z1 - z0), (x0, .02, (z0 + z1) / 2), IR(.06)); m = 10; d = (z1 - z0) / m
    for i in range(m):
        z = z0 + (i + .5) * d
        if i == 4: [f.t([(x0 + o, .1, z - d / 2 - .1), (x0 + o + .06, .1, z + d / 2 + .1)], .08, (IR(.2), BR(.28), CV(.36))[j], 6) for j, o in enumerate((-.5, 0, .5))]; continue
        f.b((2.0, .06, d - .08), (x0, .09, z), ST(.4)); [f.b((.34, .025, .07), (x0 - .72 + (j % 4) * .48, .13, z - d / 2 + .34 + (j // 4) * .4), ST(.52), 0, (0, 45 if (j + j // 4) % 2 else -45, 0)) for j in range(16)]
    # worn yellow round the generator's plinth
    X0, X1, Z0, Z1 = 43.0, 57.0, 60.6, 67.4
    for i in range(14): t = X0 + .5 + i * 1.0; [f.b((.96, .03, .42), (t, .02, z), BS(.8) if i % 2 else IR(.16)) for z in (Z0 - .3, Z1 + .5)]
    for i in range(7): t = Z0 + .5 + i * 1.0; [f.b((.42, .03, .96), (x, .02, t), BS(.8) if i % 2 else IR(.16)) for x in (X0 - .3, X1 + .3)]
    for k, (x, z) in enumerate(((68.9, 82.6), (69.0, 84.7), (66.9, 83.9))): drum(P, x, z, k, rng)
    f.solid('Drums', [(x, y, z) for x in (65.9, 70) for y in (-18, -15.0) for z in (81.6, 85.7)])
    # fire buckets on a rail by the door, sand still in them
    u = w.u(90.0); w.b((4.2, .3, .16), (u, 5.6, -.28), OK(.3)); w.b((4.2, .1, .5), (u, 6.2, -.45), OK(.3))
    for i in range(3): x = u - 1.4 + i * 1.4; w.t([(x, 5.6, -.3), (x, 5.55, -.7), (x, 5.7, -.78)], .05, IR(.5), 5); w.t([(x - .42, 4.9, -.78), (x - .3, 5.35, -.78), (x, 5.62, -.78), (x + .3, 5.35, -.78), (x + .42, 4.9, -.78)], .03, ST(.5), 4); w.add(at(lathe([(0, 0), (.3, 0), (.46, .9), (.5, .94), (.46, .98), (.42, .84), (0, .78)], 12), (x, 3.95, -.78)), (PT(.4), ST(.46), PT(.4))[i], True)
    return P


JOBS2 = [(bath_items, 14), (cage_items, 11), (cell_walls, 7), (gen_walls, 12), (gen_items, 16)]
