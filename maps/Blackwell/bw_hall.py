# Blackwell Z1: the stair hall (reception). Frame = the elevator's: shaft centre at the origin, Floor 1 y 0, spawn side -Z.
# Hall x -34..34, z -30..34. Three storeys open round a central well (x -10..10) that holds the crashed elevator and the
# imperial grand stair (central flight up to a half landing under the tall arched window, two return flights to
# Floor 2). Floor 2 + 3 galleries wrap the well as a U (front arm over the entrance, side arms on cast-iron columns).
# Floor 3 is cut off: its flight from the Floor 2 east arm broke halfway (lower stub + the hanging upper part, rubble).
# Doors (openings + frames here; leaves / boards / buy prompts are game hooks): front double doors (boarded), west to
# the workshop (SW) + Isolation, east to Admissions + the garden side door (SE), two rear doors to the service corridor.
from bw_kit import *
from pro_lib import MB
import math, random

HX, ZF, ZB = 34.0, -30.0, 34.0         # inner faces of the hall walls
TW = 2.0                               # wall thickness
TOPY = 48.0                            # ceiling
F2, F3 = 16.0, 32.0                    # floor tops
SL = 1.4                               # slab depth
WELL = 10.0                            # half width of the well
ARM_Z = -16.0                          # front arm edge
RET = (9.8, 22.0)                      # return flights |x| range (12 wide: bosses fit every stair)
CEN = 9.8                              # central flight half width (20 wide)
FOOT, LAND0, LANDY = 14.0, 26.0, 8.0   # central flight foot z, landing front z, landing height
WIN = (6.0, 33.5, 40.5)                # back clerestory window (above the rear wing's flat roof): half width, sill, arch spring
DOOR_W, DOOR_H = 6.0, 10.0

# floor 2/3 slab pieces (x0, x1, z0, z1): U round the well, open over the return flights and the landing
SLABS = [(-HX, HX, ZF, ARM_Z), (-HX, -WELL, ARM_Z, FOOT), (WELL, HX, ARM_Z, FOOT), (-HX, -RET[1], FOOT, ZB), (RET[1], HX, FOOT, ZB)]
# wall openings: (wall, centre along the wall, width, sill, head)
DOORS = [('S', 0.0, 8.0, 0, 11.0), ('W', -22.5, 7.0, 0, DOOR_H), ('W', 8.0, 8.0, 0, 9.5), ('E', -20.5, 12.0, 0, 12.0),
         ('E', 12.0, 8.0, 0, 9.5), ('N', -26.0, 8.0, 0, 9.5), ('N', 26.0, 8.0, 0, 9.5)]
# Floor 2 is closed (user 2026-12-11: "a second floor is too much since we have basement"): its four gallery doors are
# walled up behind boarded leaves in their architraves (bw_hall_props.sealed_door), so they read as shut on purpose
SEALED = [('N', -26.0, 8.0, F2, F2 + 9.5), ('N', 26.0, 8.0, F2, F2 + 9.5), ('E', -6.0, 8.0, F2, F2 + 9.5), ('S', 0.0, DOOR_W, F2, F2 + DOOR_H)]
# front zombie windows (tall, round-headed, barred; planks are hooks) + the side windows of the gallery levels
WINDOWS = [('S', -21.0, 6.0, 3.0, 11.5), ('S', -11.0, 6.0, 3.0, 11.5), ('S', 11.0, 6.0, 3.0, 11.5), ('S', 21.0, 6.0, 3.0, 11.5),
           ('S', -18.0, 5.0, F2 + 3, F2 + 12), ('S', 18.0, 5.0, F2 + 3, F2 + 12), ('S', -18.0, 5.0, F3 + 3, F3 + 11), ('S', 18.0, 5.0, F3 + 3, F3 + 11)]

PL = lambda b=.6, s=0: S('plaster', base=b, up=.06, jit=.03, seed=s)
OAK = lambda b=.42, s=0: S('oak', base=b, up=.15, jit=.04, seed=s)
IRON = lambda b=.38, s=0: S('iron', base=b, up=.2, jit=.04, seed=s)
BRASS = lambda b=.6, s=0: S('brass', base=b, up=.2, jit=.04, seed=s)
TERR = lambda b=.5, s=0: S('terrazzo', base=b, up=.1, jit=.02, seed=s)


# ------------------------------------------------------------------ wall frame helpers
def wall_frame(w):
    """(origin x, z of the inner face at along = 0, along unit, inward normal, length range) per wall"""
    return {'S': (V(0, 0, ZF), V(1, 0, 0), V(0, 0, 1), (-HX, HX)), 'N': (V(0, 0, ZB), V(1, 0, 0), V(0, 0, -1), (-HX, HX)),
            'W': (V(-HX, 0, 0), V(0, 0, 1), V(1, 0, 0), (ZF, ZB)), 'E': (V(HX, 0, 0), V(0, 0, 1), V(-1, 0, 0), (ZF, ZB))}[w]


def wp(w, a, y, d=0.0):
    """point on wall w at along a, height y, d studs into the room"""
    o, u, n, _ = wall_frame(w); return o + u * a + V(0, y, 0) + n * d


def wbox(P, w, a0, a1, y0, y1, d0, d1, sh, bev=0.0):
    """axis box against wall w: along a0..a1, height y0..y1, depth d0..d1 into the room (negative = into the wall)"""
    o, u, n, _ = wall_frame(w)
    c = wp(w, (a0 + a1) / 2, (y0 + y1) / 2, (d0 + d1) / 2)
    size = (abs(a1 - a0), y1 - y0, abs(d1 - d0)) if abs(u.x) > .5 else (abs(d1 - d0), y1 - y0, abs(a1 - a0))
    if min(size) <= 0: return
    P.add(at(box(size, bev), c), sh)


def wquad(P, w, a, y, wd, h, d, sh):
    """a flat decal quad on wall w facing into the room"""
    o, u, n, _ = wall_frame(w); c = wp(w, a, y, d)
    bm = bmesh.new(); r = u * (wd / 2); t = V(0, h / 2, 0)
    vs = [bm.verts.new(c - r - t), bm.verts.new(c + r - t), bm.verts.new(c + r + t), bm.verts.new(c - r + t)]
    f = bm.faces.new(vs); f.normal_update()
    if f.normal.dot(n) < 0: f.normal_flip()
    P.add(bm, sh)


def stain(P, w, a, top, wd, L, d, sh, rng):
    """water stain bleeding down from a cornice: a soft wide head and ragged drip tongues of different lengths"""
    n = 9; bm = bmesh.new()
    c = bm.verts.new(wp(w, a, top - L * .12, d))
    pts = [(a - wd / 2, top), (a + wd / 2, top)]
    for i in range(n + 1):                      # ragged lower edge, right to left
        t = 1 - i / n; x = a - wd / 2 + wd * t
        edge = 1 - abs(t - .5) * 2
        y = top - L * (.35 + .65 * (edge ** .6) * rng.uniform(.6, 1.0)) if 0 < i < n else top - L * .12
        pts.append((x + rng.uniform(-.15, .15), y))
    vs = [bm.verts.new(wp(w, x, y, d)) for x, y in [pts[0]] + pts[2:] + [pts[1]]]
    vs = [bm.verts.new(wp(w, pts[0][0], pts[0][1], d))] + [bm.verts.new(wp(w, x, y, d)) for x, y in pts[2:]] + [bm.verts.new(wp(w, pts[1][0], pts[1][1], d))]
    _, _, nrm, _ = wall_frame(w)
    for i in range(len(vs) - 1):
        f = bm.faces.new((c, vs[i], vs[i + 1])); f.normal_update()
        if f.normal.dot(nrm) < 0: f.normal_flip()
    f = bm.faces.new((c, vs[-1], vs[0])); f.normal_update()
    if f.normal.dot(nrm) < 0: f.normal_flip()
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-4)
    P.add(bm, sh)


def moulding(P, w, prof, a0, a1, sh):
    """profile [(depth into room, y)] run along wall w from a0 to a1"""
    o, u, n, _ = wall_frame(w)
    pts = [(d, y) for d, y in prof]
    if abs(u.x) > .5:      # wall along x: profile in z-y, extrude x
        bm = prism_x([(o.z + n.z * d, y) for d, y in pts], a0, a1)
    else:
        bm = prism_z([(o.x + n.x * d, y) for d, y in pts], a0, a1)
    P.add(bm, sh)


def openings(w, lo=-1e9, hi=1e9):
    out = [(c - wd / 2, c + wd / 2, s, h, 'door') for (ww, c, wd, s, h) in DOORS if ww == w]
    out += [(c - wd / 2, c + wd / 2, s, h, 'sealed') for (ww, c, wd, s, h) in SEALED if ww == w]   # trim + mouldings stop, wall stays
    out += [(c - wd / 2, c + wd / 2, s, h + wd / 2, 'win') for (ww, c, wd, s, h) in WINDOWS if ww == w]
    if w == 'N': out.append((-WIN[0], WIN[0], WIN[1], WIN[2] + WIN[0], 'arch'))
    return [o for o in out if o[3] > lo and o[2] < hi]


def gaps(a0, a1, cuts):
    """split a0..a1 by cuts [(c0, c1)] -> solid spans"""
    spans, x = [], a0
    for c0, c1 in sorted(cuts):
        if c0 > x: spans.append((x, c0))
        x = max(x, c1)
    if x < a1: spans.append((x, a1))
    return spans


# ------------------------------------------------------------------ walls (shell)
def _wall_body(P, w):
    """the wall slab with real openings: per horizontal band, solid spans between the openings that cut that band"""
    o, u, n, (A0, A1) = wall_frame(w)
    A0, A1 = A0 - TW, A1 + TW
    ops = [o for o in openings(w) if o[4] != 'sealed']
    ys = sorted({0.0, TOPY} | {y for op in ops for y in (op[2], op[3])})
    for y0, y1 in zip(ys, ys[1:]):
        cuts = [(op[0], op[1]) for op in ops if op[2] < y1 - 1e-3 and op[3] > y0 + 1e-3]
        for a0, a1 in gaps(A0, A1, cuts):
            wbox(P, w, a0, a1, y0, y1, -TW, 0, PL(.58, len(w)))        # one shade per wall: per-band / per-wedge seeds read as half-discs
    for op in ops:                          # round heads: fill the corners above the arch springing
        if op[4] in ('win', 'arch'):
            r = (op[1] - op[0]) / 2; c = (op[0] + op[1]) / 2; ys0 = op[3] - r
            k = 8
            for i in range(k):
                a_, b_ = math.pi * i / k, math.pi * (i + 1) / k
                xa, ya = c - math.cos(a_) * r, ys0 + math.sin(a_) * r
                xb, yb = c - math.cos(b_) * r, ys0 + math.sin(b_) * r
                pts = []
                for (x, y) in ((xa, ya), (xb, yb), (xb, op[3]), (xa, op[3])):
                    for d in (-TW, 0):
                        pts.append(wp(w, x, y, d))
                P.add(hull(pts), PL(.58, len(w)))


def _dado(P, w):
    """oak panelled dado (0 .. 4.6): skirting, raised panels per bay, dado rail; skipped across openings"""
    o, u, n, (A0, A1) = wall_frame(w)
    cuts = [(op[0] - .6, op[1] + .6) for op in openings(w, hi=4.6)]
    for a0, a1 in gaps(A0, A1, cuts):
        if a1 - a0 < 1: continue
        wbox(P, w, a0, a1, 0, 4.6, 0, .12, OAK(.34, int(a0)))
        moulding(P, w, [(0, 0), (.3, 0), (.3, .7), (.18, .85), (0, .85)], a0, a1, OAK(.26))          # skirting
        moulding(P, w, [(0, 4.3), (.28, 4.35), (.34, 4.5), (.22, 4.68), (0, 4.7)], a0, a1, OAK(.55))  # dado rail
        nb = max(1, int((a1 - a0) / 3.6)); bw = (a1 - a0) / nb
        for k in range(nb):
            c = a0 + (k + .5) * bw
            wbox(P, w, c - bw / 2 + .35, c + bw / 2 - .35, 1.2, 3.9, .12, .2, OAK(.4, k))            # bolection frame
            wbox(P, w, c - bw / 2 + .55, c + bw / 2 - .55, 1.4, 3.7, .2, .26, OAK(.5, k + 7))       # raised field


def _upper(P, w, rng):
    """plaster above the dado: pilasters between bays, picture rail, deep cornice under each slab + the ceiling, stains"""
    o, u, n, (A0, A1) = wall_frame(w)
    for (y0, y1) in ((4.7, F2 - SL), (F2, F3 - SL), (F3, TOPY)):
        # cornice at the top of each storey, picture rail
        cuts = [(op[0] - .4, op[1] + .4) for op in openings(w, y1 - 1.6, y1)]
        for a0, a1 in gaps(A0, A1, cuts):
            moulding(P, w, [(0, y1 - 1.8), (.25, y1 - 1.6), (.3, y1 - 1.2), (.7, y1 - .9), (1.0, y1 - .35), (1.2, y1), (0, y1)], a0, a1, PL(.74))
        cuts = [(op[0] - .3, op[1] + .3) for op in openings(w, y0 + 8.4, y0 + 8.8)]
        for a0, a1 in gaps(A0, A1, cuts):
            moulding(P, w, [(0, y0 + 8.4), (.16, y0 + 8.45), (.16, y0 + 8.7), (0, y0 + 8.75)], a0, a1, OAK(.4))
        # pilasters every ~12 studs where no opening is
        a = A0 + 6
        while a < A1 - 4:
            if not any(op[0] - 1.6 < a < op[1] + 1.6 for op in openings(w, y0, y1)):
                wbox(P, w, a - .8, a + .8, y0 + (0 if y0 > 5 else 0), y1 - 1.8, 0, .35, PL(.66, int(a)))
                wbox(P, w, a - 1.05, a + 1.05, y1 - 2.4, y1 - 1.8, 0, .55, PL(.72))                 # capital
                wbox(P, w, a - 1.0, a + 1.0, y0, y0 + .7, 0, .5, PL(.5) if y0 > 5 else OAK(.3))     # base
            a += 12
        # no stains under the cornice: any lobed drip there reads as a bat (user, twice; review 2026-12-09)


def _openings_trim(P, w):
    """oak architraves round the doors, stone reveals + iron bars + broken sashes in the windows"""
    for (a0, a1, s, h, kind) in openings(w):
        if kind in ('door', 'sealed'):
            for a in (a0 - .35, a1 + .35):
                wbox(P, w, a - .35, a + .35, s, h + .2, 0, .3, OAK(.36))
            wbox(P, w, a0 - .9, a1 + .9, h, h + .8, 0, .36, OAK(.4))
            moulding(P, w, [(0, h + .8), (.5, h + .9), (.55, h + 1.15), (0, h + 1.2)], a0 - 1.1, a1 + 1.1, OAK(.55))   # cornice
            if kind == 'door': wbox(P, w, a0, a1, s - .02, s + .06, -TW, .2, S('iron', base=.45))      # threshold
        elif kind in ('win', 'arch'):
            r = (a1 - a0) / 2; c = (a0 + a1) / 2; ys0 = h - r
            wbox(P, w, a0 - .5, a1 + .5, s - .5, s, -TW, .5, PL(.7))                                  # sill
            # bars outside, iron frame + transoms inside the reveal
            nb = max(3, int((a1 - a0) / 1.1))
            for k in range(1, nb):
                a = a0 + k * (a1 - a0) / nb; top = ys0 + math.sqrt(max(0, r * r - (a - c) ** 2))
                P.add(tube([wp(w, a, s, -TW + .3), wp(w, a, top, -TW + .3)], .09, 5, False, False), IRON(.3))
            for y in [s + 2.5 * i for i in range(1, int((ys0 - s) / 2.5) + 1)]:
                P.add(tube([wp(w, a0, y, -TW + .6), wp(w, a1, y, -TW + .6)], .07, 4, False, False), IRON(.35))
            arc = [wp(w, c - math.cos(t) * (r - .1), ys0 + math.sin(t) * (r - .1), -TW + .6) for t in [math.pi * i / 10 for i in range(11)]]
            P.add(tube(arc, .1, 4, False, False), IRON(.35))
            wbox(P, w, a0 - .5, a0, s, ys0, -TW, .3, PL(.7)); wbox(P, w, a1, a1 + .5, s, ys0, -TW, .3, PL(.7))     # stone jambs


def hall_walls():
    P = Prop('HallWalls'); rng = random.Random(5)
    for w in 'SNWE':
        _wall_body(P, w); _dado(P, w); _upper(P, w, rng); _openings_trim(P, w)
    return P


# ------------------------------------------------------------------ floors
def hall_floor():
    """terrazzo: a dark border band, brass divider grid, a compass medallion at the spawn, grime + dust patches; the pit hole"""
    P = Prop('HallFloor'); rng = random.Random(9)
    hole = 5.45
    for (x0, x1, z0, z1) in ((-HX, -hole, ZF, ZB), (hole, HX, ZF, ZB), (-hole, hole, ZF, -hole), (-hole, hole, hole, ZB)):
        P.add(drop_bottom(at(box((x1 - x0, .5, z1 - z0), 0), ((x0 + x1) / 2, -.25, (z0 + z1) / 2)), -.48), TERR(.5))
    y = .006
    def band(cx, cz, w, d, b): P.add(quad(w, d, 'y', y, cx, cz), TERR(b))
    for (cx, cz, w, d) in ((0, ZF + 1.6, 2 * HX - 2, 1.4), (0, ZB - 1.6, 2 * HX - 2, 1.4), (-HX + 1.6, 0, 1.4, ZB - ZF - 2), (HX - 1.6, 0, 1.4, ZB - ZF - 2)):
        band(cx, cz, w, d, .26)
    for r in (hole + 1.0,):           # border round the pit
        for (cx, cz, w, d) in ((0, -r, 2 * r + .9, .9), (0, r, 2 * r + .9, .9), (-r, 0, .9, 2 * r), (r, 0, .9, 2 * r)):
            band(cx, cz, w, d, .3)
    for x in range(int(-HX + 4), int(HX - 3), 6):          # brass divider strips (6-stud squares)
        for (z0, z1) in ((ZF + 2.4, -hole - 1.6), (hole + 1.6, FOOT - .2)):
            if abs(x) < hole + 1.6 and z1 > -8: continue
            P.add(quad(.08, z1 - z0, 'y', y + .002, x, (z0 + z1) / 2), S('brass', base=.45, up=0, jit=0))
    for z in range(int(ZF + 4), int(FOOT), 6):
        P.add(quad(2 * HX - 6, .08, 'y', y + .002, 0, z), S('brass', base=.45, up=0, jit=0))
    # compass medallion inside the front doors (spawn): ring + 8 points
    c = V(0, y + .004, -21)
    for k, (r0, r1, b) in enumerate(((3.6, 3.2, .26), (3.2, 2.9, .62), (1.0, 0.0, .3))):
        n = 24; bm = bmesh.new()
        outer = [bm.verts.new(c + V(math.cos(t) * r0, k * .002, math.sin(t) * r0)) for t in [i * math.tau / n for i in range(n)]]
        if r1 > 0:
            inner = [bm.verts.new(c + V(math.cos(t) * r1, k * .002, math.sin(t) * r1)) for t in [i * math.tau / n for i in range(n)]]
            for i in range(n): bm.faces.new((outer[i], outer[(i + 1) % n], inner[(i + 1) % n], inner[i]))
        else: bm.faces.new(outer)
        for f in bm.faces:
            f.normal_update()
            if f.normal.y < 0: f.normal_flip()
        P.add(bm, TERR(b))
    for k in range(8):
        t = k * math.tau / 8; L = 2.8 if k % 2 == 0 else 1.8; s_ = .45
        bm = bmesh.new()
        p0 = c + V(math.cos(t) * L, .008, math.sin(t) * L); pa = c + V(math.cos(t + 1.57) * s_, .008, math.sin(t + 1.57) * s_)
        pb = c + V(math.cos(t - 1.57) * s_, .008, math.sin(t - 1.57) * s_)
        f = bm.faces.new((bm.verts.new(p0), bm.verts.new(pa), bm.verts.new(c + V(0, .008, 0)))); f2 = bm.faces.new((bm.verts.new(p0), bm.verts.new(c + V(0, .009, 0)), bm.verts.new(pb)))
        for ff in (f, f2):
            ff.normal_update()
            if ff.normal.y < 0: ff.normal_flip()
        P.add(bm, S('brass', base=.55 if k % 2 == 0 else .35, up=0, jit=0))
    # grime: dark wet patches + plaster dust drifts (irregular fans)
    for k in range(26):
        x, z = rng.uniform(-HX + 2, HX - 2), rng.uniform(ZF + 2, FOOT - 1)
        if abs(x) < 7 and abs(z) < 7: continue
        r = rng.uniform(1.2, 3.5); n = 9; bm = bmesh.new()
        cc = bm.verts.new((x, y + .01 + k * .0004, z))
        ring = [bm.verts.new((x + math.cos(t) * r * rng.uniform(.5, 1), y + .01 + k * .0004, z + math.sin(t) * r * rng.uniform(.5, 1))) for t in [i * math.tau / n for i in range(n)]]
        for i in range(n): bm.faces.new((cc, ring[i], ring[(i + 1) % n]))
        for f in bm.faces:
            f.normal_update()
            if f.normal.y < 0: f.normal_flip()
        P.add(bm, S('terrazzo', base=.4, up=0, jit=.02, seed=k) if k % 3 else S('plaster', base=.55, up=0, jit=.04, seed=k))
    return P


def hall_slabs():
    """Floor 2 + 3 galleries: slab, fascia with a deep cornice under the well edge, coffered soffit beams, balustrades"""
    P = Prop('HallSlabs')
    for fy in (F2, F3):
        for (x0, x1, z0, z1) in SLABS:
            P.add(at(box((x1 - x0, SL, z1 - z0), 0), ((x0 + x1) / 2, fy - SL / 2, (z0 + z1) / 2)), PL(.5 if fy < 20 else .44))
            P.add(quad(x1 - x0, z1 - z0, 'y', fy + .005, (x0 + x1) / 2, (z0 + z1) / 2), S('lino' if fy < 20 else 'concrete', base=.44, up=0, jit=0))
        for (a, b) in _well_edges(fy):
            _edge(P, a, b, fy)
        # edge girders over the columns (front arm + both side arms), then the soffit beams up to them (every 8 studs)
        girder(P, (-WELL - GD, ARM_Z), (WELL + GD, ARM_Z), fy, (0, 1))
        for s in (-1, 1): girder(P, (s * WELL, ARM_Z), (s * WELL, FOOT), fy, (-s, 0))
        for z in range(int(ARM_Z) + 6, int(FOOT), 8):
            for s in (-1, 1):
                P.add(at(box((HX - WELL - GD, 1.0, .9), 0), (s * (HX + WELL + GD) / 2, fy - SL - .5, z)), PL(.6))
        for x in range(-28, 29, 8):
            z1_ = ARM_Z - GD if abs(x) < WELL + GD + .5 else ARM_Z
            P.add(at(box((.9, 1.0, z1_ - ZF), 0), (x, fy - SL - .5, (z1_ + ZF) / 2)), PL(.6))
    return P


def hall_columns():
    """cast-iron columns under the well corners of the arms (Floor 1 + Floor 2), each centred under its edge girder
    (2026-12-12: they stood on the slab edge line, half the plinth over the well, the abacus 1.1 past the edge and 1 under
    the slab). Their own static, so bw_check's COLUMN gate can test what is over + under each one"""
    P = Prop('HallColumns')
    for fy0, fy1 in ((0, F2 - SL - 1), (F2, F3 - SL - 1)):
        for s in (-1, 1):
            column(P, (s * (WELL + GD / 2), fy0, ARM_Z - GD / 2), fy1 - fy0)
            column(P, (s * (WELL + GD / 2), fy0, -1.0), fy1 - fy0)
    return P


def _well_edges(fy):
    """balustraded edges of the U: (a, b) segments along the open sides. On Floor 2 the tops of the return flights
    (z = FOOT, |x| 10..22) stay open and the outer edges only run beside the landing (the flights carry their own rails)"""
    e = [((-WELL, ARM_Z), (WELL, ARM_Z)), ((-WELL, ARM_Z), (-WELL, FOOT)), ((WELL, ARM_Z), (WELL, FOOT))]
    if fy >= F3:
        return e + [((-RET[1], FOOT), (-WELL, FOOT)), ((WELL, FOOT), (RET[1], FOOT)), ((-RET[1], FOOT), (-RET[1], ZB)), ((RET[1], FOOT), (RET[1], ZB))]
    # Floor 2: no return flights any more (one stairway, 2026-12-12): rails close both of their old tops + the slab edges
    return e + [((-RET[1], FOOT), (-WELL, FOOT)), ((WELL, FOOT), (RET[1], FOOT)), ((-RET[1], FOOT), (-RET[1], ZB)), ((RET[1], FOOT), (RET[1], ZB))]


def _edge(P, a, b, fy, gap=None, fascia=True, cheap=False, newels=(True, True)):
    a, b = V(a[0], fy, a[1]), V(b[0], fy, b[1]); d = b - a; L = d.length; d.normalize(); n = V(-d.z, 0, d.x)
    def strip(prof, sh):            # profile [(out, y)] swept along the edge, both sides out (it is a free edge)
        bm = bmesh.new(); rows = []
        for p in (a - d * .3, b + d * .3):
            rows.append([bm.verts.new(p + n * o + V(0, y - fy, 0)) for o, y in prof])
        for i in range(len(prof) - 1):
            bm.faces.new((rows[0][i], rows[0][i + 1], rows[1][i + 1], rows[1][i]))
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)); P.add(bm, sh)
    for sg in ((-1, 1) if fascia else ()):            # fascia + cornice, mirrored to both faces of the slab edge
        strip([(sg * 0.0, fy - SL), (sg * .5, fy - SL - .1), (sg * .6, fy - SL - .5), (sg * .3, fy - SL - .9), (sg * .0, fy - SL - 1.0)], PL(.72))
    # balustrade: plinth, turned iron balusters, oak handrail, newel posts at the ends
    P.add(tube([a + V(0, .25, 0), b + V(0, .25, 0)], .3, 4, True, True, flat=(1.0, .9), rot0=math.pi / 4), PL(.55))
    P.add(tube([a + V(0, 3.4, 0), b + V(0, 3.4, 0)], .26, 6, True, True, flat=(1.4, .7)), OAK(.5), True)
    nb = int(L / 1.0)
    for k in range(1, nb):
        q = a.lerp(b, k / nb) + V(0, .5, 0)
        if fy < F3 and not cheap: P.add(at(lathe([(.12, 0), (.17, .9), (.07, 1.8), (.12, 2.6), (0, 2.85)], 4, rot0=math.pi / 4), q), IRON(.42))
        else: P.add(drop_bottom(at(box((.16, 2.85, .16), 0), q + V(0, 1.42, 0)), q.y + .02), IRON(.4))
    for q in [q for q, on in zip((a, b), newels) if on]:                # (one newel per corner: two would z-fight)
        P.add(at(box((.8, 4.0, .8), .06), q + V(0, 2.0, 0)), OAK(.4)); P.add(at(box((1.0, .3, 1.0), .06), q + V(0, 4.1, 0)), OAK(.55))


GD = 2.2                               # edge girder depth (= the column abacus): columns stand centred under it
COLUMNS = []                           # (prop name, x, base y, z, top y): bw_check COLUMN gate


def girder(P, a, b, fy, out):
    """the plastered girder that carries a gallery's free edge over its columns: under the slab (fy - SL - 1 .. fy - SL),
    its outer face on the edge line a-b, GD deep into the slab side (out = the unit (x, z) pointing over the drop)"""
    (ax, az), (bx_, bz), (ox, oz) = a, b, out
    cx, cz = (ax + bx_) / 2 - ox * GD / 2, (az + bz) / 2 - oz * GD / 2
    sx, sz = (abs(bx_ - ax) or GD), (abs(bz - az) or GD)
    P.add(at(box((sx, 1.0, sz), 0), (cx, fy - SL - .5, cz)), PL(.6))


def column(P, base, h):
    """cast-iron column: square plinth, round base, fluted shaft (12-sided), bell capital, square abacus"""
    x, y, z = base
    COLUMNS.append((P.name, x, y, z, y + h))
    P.add(at(box((1.8, .8, 1.8), .06), (x, y + .4, z)), IRON(.34))
    P.add(at(lathe([(.9, 0), (.9, .2), (.72, .45), (.62, .6), (0, .6)], 10), (x, y + .8, z)), IRON(.44), True)
    P.add(at(cyl(.55, h - 3.2, 12, 0, .48), (x, y + 1.4, z)), IRON(.4), True)
    P.add(at(lathe([(.48, 0), (.55, .2), (.9, .9), (1.0, 1.1), (0, 1.1)], 10), (x, y + h - 1.8, z)), IRON(.5), True)
    P.add(at(box((2.2, .5, 2.2), .05), (x, y + h - .45, z)), IRON(.36))
    P.add(at(box((1.9, .2, 1.9), 0), (x, y + h - .75, z)), S('brass', base=.45))


# ------------------------------------------------------------------ grand stair
def _flight(P, x0, x1, za, zb, ya, yb, n, rail_sides=(-1, 1), solid=True, inset=0.0, panel_sides=(-1, 1), base=0.0, cheap=False):
    """straight flight from (za, ya) to (zb, yb): terrazzo treads with a rounded nosing, dark risers, plaster
    stringers with a moulded string, oak rail on iron balusters (one per tread) on the given open sides"""
    dz = (zb - za) / n; dy = (yb - ya) / n; sg = 1 if dz > 0 else -1
    cx, w = (x0 + x1) / 2, x1 - x0
    for k in range(n):
        y = ya + (k + 1) * dy; z = za + k * dz
        P.add(at(box((w, dy, abs(dz) + .02), 0), (cx, y - dy / 2, z + dz / 2)), TERR(.45 + (k % 2) * .02, k))
        P.add(at(cyl(.12, w, 5, 0, None, -w / 2), (cx, y - .1, z + .05 * sg), (0, 0, 90)), TERR(.62))          # nosing
        P.add(quad(w - .2, dy - .1, 'z', z + .02 * sg, cx, y - dy / 2, flip=sg < 0), TERR(.32))                  # riser shade
    # under-body: solid down to the floor (nobody walks under a flight: no low wedge to get stuck in), else a soffit
    lo = (lambda y: base) if solid else (lambda y: max(base, y - 1.6))
    pts = [V(x, y, z) for x in (x0, x1) for (z, y) in ((za, ya), (zb, yb), (zb, lo(yb)), (za, lo(ya)))]
    P.add(hull(pts), PL(.55))
    if solid:                                  # panelled stair sides: oak dado, sloped string moulding, raised plaster panels
        for sgn in panel_sides:
            xx = x0 if sgn < 0 else x1
            side = lambda pts, sh: P.add(hull([V(xx + sgn * o, y, z) for (z, y) in pts for o in (0, .14)]), sh)
            yt = lambda z: ya + (yb - ya) * (z - za) / (zb - za)
            zl, zh = min(za, zb), max(za, zb)
            side([(zl, 0), (zh, 0), (zh, min(4.6, yt(zh) - .3)), (zl, min(4.6, yt(zl) - .3))], OAK(.32))          # dado
            P.add(hull([V(xx + sgn * o, y, z) for (z, y) in ((za, ya - 1.5), (zb, yb - 1.5), (zb, yb - .9), (za, ya - .9)) for o in (0, .3)]), PL(.74))  # string
            nb = max(1, int(abs(zb - za) / 4.2)); L = (zh - zl) / nb
            for k in range(nb):
                z0p, z1p = zl + k * L + .6, zl + (k + 1) * L - .6
                top0, top1 = yt(z0p) - 2.6, yt(z1p) - 2.6
                if min(top0, top1) < 6.0: continue
                P.add(hull([V(xx + sgn * o, y, z) for (z, y) in ((z0p, 5.4), (z1p, 5.4), (z1p, top1), (z0p, top0)) for o in (0, .12)]), PL(.64, k))
                P.add(hull([V(xx + sgn * o, y, z) for (z, y) in ((z0p + .35, 5.75), (z1p - .35, 5.75), (z1p - .35, top1 - .35), (z0p + .35, top0 - .35)) for o in (.12, .2)]), PL(.7, k + 4))
    for side in rail_sides:
        x = (x0 if side < 0 else x1) - side * inset
        P.add(hull([V(x + side * s, y, z) for s in (0, .45) for (z, y) in ((za, ya - 1.2), (zb, yb - 1.2), (zb, yb + .5), (za, ya + .5))]), PL(.66))
        P.add(tube([V(x, ya + 3.6, za), V(x, yb + 3.6, zb)], .24, 6, True, True, flat=(.7, 1.3)), OAK(.5), True)
        for k in range(n):
            y = ya + (k + 1) * dy; z = za + (k + .5) * dz
            if cheap: P.add(drop_bottom(at(box((.15, 2.7, .15), 0), (x, y + 1.35, z)), y + .02), IRON(.42))
            else: P.add(at(lathe([(.11, 0), (.15, .9), (.06, 1.8), (.11, 2.6), (0, 2.7)], 4, rot0=math.pi / 4), (x, y, z)), IRON(.42))
        q = V(x, ya, za)
        if ya < base + 1 or inset:                                         # carved oak newel with a brass finial at the foot
            P.add(at(box((1.1, 4.6, 1.1), .08), q + V(0, 2.3, 0)), OAK(.38))
            for yy, s in ((.5, 1.35), (4.4, 1.35)): P.add(at(box((s, .3, s), .06), q + V(0, yy, 0)), OAK(.52))
            P.add(at(sphere(.42, 10, 6), q + V(0, 5.0, 0)), S('brass', base=.5, up=.25, jit=0), True)


def grand_stair():
    """ONE stairway (user 2026-12-12: "just the stairs need blocking and as 1 stairway not 2 it looks bad"; concept A):
    the centre flight from the hall floor toward the half landing under the arched window, collapsed by the crash. The
    bottom 3 treads stand (rails, newels), a torn tread block behind them, then a heap of mixed rubble lumps, fallen
    terrazzo treads and broken oak timbers up to the landing's torn front; an oak stringer hangs from the torn edge with
    rebar at the tear; hazard tape on two stakes across the foot. The landing stays as a balcony (balustrade on all its
    open edges, oak dado on its front); nobody gets up (BuildBlackwell HeapBlock). Every heap piece sits on ONE analytic slope
    (a fan, no stacking). The return flights are gone (their floor is open hall floor)."""
    P = Prop('GrandStair'); rng = random.Random(44)
    ZT = FOOT + 3; YT = 3 * LANDY / 12                                    # the 3 intact treads end at z 17, top 2
    _flight(P, -CEN, CEN, FOOT, ZT, 0, YT, 3, inset=.5, panel_sides=(-1, 1))
    # half landing (full width, solid), terrazzo top, balustrade on its sides + its front beside the tear
    P.add(at(box((2 * RET[1], LANDY, ZB - LAND0), 0), (0, LANDY / 2, (LAND0 + ZB) / 2)), PL(.52))
    P.add(quad(2 * RET[1], ZB - LAND0, 'y', LANDY + .01, 0, (LAND0 + ZB) / 2), TERR(.5))
    for s in (-1, 1):
        _edge(P, (s * RET[1], LAND0 + .1), (s * RET[1], ZB - .1), LANDY, fascia=False)
        _edge(P, (s * RET[1], LAND0 + .1), (s * (CEN + .3), LAND0 + .1), LANDY, fascia=False, newels=(False, True))
        x0_, x1_ = sorted((s * CEN, s * RET[1]))                           # oak dado + string on the landing front
        P.add(at(box((x1_ - x0_, 4.6, .14), 0), ((x0_ + x1_) / 2, 2.3, LAND0 - .07)), OAK(.32))
        P.add(at(box((x1_ - x0_, .3, .3), 0), ((x0_ + x1_) / 2, 4.6, LAND0 - .15)), OAK(.55))
        P.add(at(box((x1_ - x0_, .6, .3), 0), ((x0_ + x1_) / 2, LANDY - .5, LAND0 - .15)), PL(.74))
        for k in range(3):                                                  # raised panels
            xa_ = x0_ + .5 + k * (x1_ - x0_ - 1.0) / 3; xb_ = xa_ + (x1_ - x0_ - 1.0) / 3 - .5
            P.add(at(box((xb_ - xa_, 2.8, .1), .03), ((xa_ + xb_) / 2, 2.3, LAND0 - .19)), OAK(.42, k))
    # the heap: built on its own so each piece settles on the broken body + the pieces under it (not on the landing top)
    Hp = Prop('tmp')
    sy = lambda z: (z - FOOT) * LANDY / (LAND0 - FOOT)                    # the old flight's slope line
    zs = [ZT + k * (LAND0 + .2 - ZT) / 8 for k in range(9)]
    for sgn in (-1, 1):                                                     # broken stair body: plaster sides, torn top
        xx = sgn * CEN
        tops = [(z, max(YT - .2, sy(z) - rng.uniform(1.2, 2.6))) for z in zs]
        for (za_, ya_), (zb_, yb_) in zip(tops, tops[1:]):
            Hp.add(hull([V(xx - sgn * o, y, z) for o in (0, .6) for (z, y) in ((za_, 0), (zb_, 0), (zb_, yb_), (za_, ya_))]), PL(.55))
            Hp.add(hull([V(xx + sgn * o, y, z) for o in (0, .14) for (z, y) in ((za_, 0), (zb_, 0), (zb_, min(4.6, yb_ - .2)), (za_, min(4.6, ya_ - .2)))]), OAK(.32))
    # the heap is ONE sloped fan (review 2026-12-12: lumps settled on lumps stacked into two cairns with upright timbers):
    # a dark wedge from the tear (z LAND0, y ~7.4) down to just behind the 3rd tread (y ~2.6), crowned across, wider
    # at the foot; every lump / tread / timber is placed on that analytic slope (never on another piece), so no columns
    Z0H, Y0H, Y1H = ZT + .4, YT + .6, LANDY - .6
    def surf(x, z):
        u = min(1.0, max(0.0, (z - Z0H) / (LAND0 - Z0H)))
        return Y0H + u * (Y1H - Y0H) - 1.1 * (x / (CEN - .2)) ** 2
    SLOPE = math.degrees(math.atan2(Y1H - Y0H, LAND0 - Z0H))
    gx = [-(CEN - .4) + i * 2 * (CEN - .4) / 8 for i in range(9)]; gz = [Z0H - .3 + j * (LAND0 - Z0H + .3) / 6 for j in range(7)]
    for xa_, xb_ in zip(gx, gx[1:]):                                        # the dark broken core, under the lumps
        for za_, zb_ in zip(gz, gz[1:]):
            Hp.add(hull([V(x, y, z) for x in (xa_, xb_) for z in (za_, zb_) for y in (0, surf(x, z) - .35)]), S('concrete', base=.3, up=.1, jit=.05, seed=4))
    Hp.add(at(box((2 * CEN - 1.2, 3.0, .9), 0), (-.4, 1.5, ZT + .5), (0, 0, 2)), TERR(.42))   # torn tread block behind the 3 treads (front z 17.05)
    Hp.add(settle(Hp, at(box((7.2, .55, 1.1), 0), (4.6, 30.0, ZT + 1.0), (-24, -5, -4)), .1), TERR(.46))   # a tread snapped onto it
    MATS = ('plaster', 'terrazzo', 'concrete', 'plaster', 'concrete')
    for k in range(104):                                                     # rubble lumps bedded in the slope, big ones roll to the foot
        r = (1.9, 1.5, 1.2, 1.0, .8, .6, .5)[min(6, k // 15)] * rng.uniform(.8, 1.15)
        u = rng.random() ** (1.7 if r > 1.1 else 1.0)
        z = max(ZT + .3 + .5 * r, Z0H - .2 + u * (LAND0 - Z0H - .3 * r))
        hw = (CEN - .6) - u * 3.2                                             # the fan: full width at the foot, ~6 at the tear
        x = rng.uniform(-hw + .8 * r, hw - .8 * r)
        lump = at(rock((r, r * .62, r * .85), seed=k + 500, n=12, flat=.4), (x, surf(x, z) - r * .62 * rng.uniform(.3, .55), z),
                  (rng.uniform(-18, 18) - SLOPE * .6, rng.uniform(0, 360), rng.uniform(-18, 18)))
        Hp.add(lump, S(MATS[k % 5], base=rng.uniform(.34, .6), up=.2, jit=.06, seed=k))
    for k in range(6):                                                      # fallen treads lying down the slope
        x = rng.uniform(-5, 5); z = rng.uniform(Z0H + 1.5, LAND0 - 1.5)
        Hp.add(at(box((rng.uniform(3.5, 5.5), .55, 1.0), .05), (x, surf(x, z) + .05, z), (-SLOPE + rng.uniform(-6, 6), rng.uniform(-25, 25), rng.uniform(-10, 10))), TERR(.42 + k * .02, k))
    for k, (x, z, yaw, el, L) in enumerate(((-6.4, 18.6, 30, 28, 5.0), (4.8, 19.4, -25, 34, 5.6), (-1.6, 21.2, 12, 30, 4.2),   # oak timbers
                                            (7.0, 21.8, -35, 38, 3.6), (-3.6, 18.2, -40, 46, 4.0), (2.0, 17.9, 50, 44, 3.4))):
        a = V(x, surf(x, z) - .25, z)                                       # lower end bedded, running up the slope (25-46 deg)
        d = V(math.sin(math.radians(yaw)) * math.cos(math.radians(el)), math.sin(math.radians(el)), math.cos(math.radians(yaw)) * math.cos(math.radians(el)))
        b = a + d * L; b.x = max(-CEN + .7, min(CEN - .7, b.x)); b.z = min(LAND0 - .3, b.z)
        w = rng.uniform(.24, .34)
        Hp.add(tube([a, b], w, 4, True, True, rot0=math.pi / 4), OAK(rng.uniform(.26, .4), k))
        Hp.add(at(box((w * 1.2, .5, w * 1.2), 0), b + d * .2, (rng.uniform(-30, 30), rng.uniform(0, 90), rng.uniform(-30, 30))), OAK(.5, k))   # splintered end
    for k in range(6):                                                      # a few small lumps spilled past the tape onto the hall floor
        r = rng.uniform(.3, .55); x = rng.uniform(-5.2, 5.2); z = rng.uniform(FOOT - 3.4, FOOT - 1.6)
        Hp.add(at(rock((r, r * .55, r * .85), seed=k + 700, n=10, flat=.4), (x, r * .55 * .45, z), (0, rng.uniform(0, 360), 0)), S(MATS[k % 5], base=.5, up=.2, jit=.06, seed=k + 70))
    # the torn landing edge: sheared slab chunks + rebar out of the tear
    for k in range(7):
        x = -CEN + 1.2 + k * (2 * CEN - 2.4) / 6 + rng.uniform(-.4, .4)
        Hp.add(at(box((rng.uniform(1.6, 2.8), .9, rng.uniform(.6, 1.2)), 0), (x, LANDY - .55, LAND0 + .15), (rng.uniform(-12, 12), rng.uniform(-10, 10), rng.uniform(-8, 8))), TERR(.4 + k * .02))
    for k in range(22):
        x = rng.uniform(-CEN + 1.2, CEN - 1.2); y0 = LANDY - rng.uniform(.3, 1.1)
        Hp.add(tube([V(x, y0, LAND0 + .3), V(x + rng.uniform(-.5, .5), y0 - rng.uniform(.2, 1.0), LAND0 - rng.uniform(.4, 1.0)),
                     V(x + rng.uniform(-.8, .8), y0 - rng.uniform(1.0, 3.0), LAND0 - rng.uniform(1.0, 2.2))], .06, 4, False, False), S('brick', base=.3, up=.1))
    # the hanging oak stringer, readable from the hall: light oak against the dark heap, bolted on at the torn edge on
    # the west side (the side the hall approach sees past the lift), hanging diagonally down to rest on the heap
    top = V(-7.4, LANDY - .3, LAND0 + .2); bot = V(-4.4, surf(-4.4, LAND0 - 5.0) + .15, LAND0 - 5.0)
    Hp.add(tube([top, bot], .46, 4, True, True, flat=(.45, 1.0), rot0=math.pi / 4), OAK(.66))
    for k in range(3):
        q = top.lerp(bot, .22 + k * .25)
        Hp.add(at(box((rng.uniform(1.8, 2.8), .35, .95), 0), (q.x + 1.2, q.y + .25, q.z), (-30 + k * 8, 0, rng.uniform(-6, 6))), TERR(.5, k))
        Hp.add(at(cyl(.08, .6, 5), (q.x - .25, q.y, q.z), (0, 0, 90)), IRON(.4))           # bolts through the stringer
    P.solid.merge(Hp.solid)
    # hazard tape across the foot: two iron stakes in weighted bases, two sagging striped bands tied between them
    zt = FOOT - 1.1
    for x in (-6.5, 6.5):
        P.add(at(cyl(.55, .45, 8), (x, 0, zt)), S('concrete', base=.46))
        P.add(at(cyl(.08, 4.4, 5), (x, .45, zt)), IRON(.36))
        for y in (3.9, 3.35): P.add(at(box((.24, .2, .24), 0), (x, y, zt)), BRASS(.9))      # the knots
    for y0 in (3.9, 3.35):
        pts = [V(-6.5 + 13.0 * i / 8, y0 - .35 * math.sin(math.pi * i / 8), zt) for i in range(9)]
        for i, (p0, p1) in enumerate(zip(pts, pts[1:])):
            d = p1 - p0; ang = math.degrees(math.atan2(d.y, d.x))
            P.add(at(box((d.length + .02, .26, .03), 0), (p0 + p1) / 2, (0, 0, ang)), BRASS(.95) if i % 2 else IRON(.2))
    return P


def collapsed_flight():
    """the east return flight, collapsed: a 3-tread stub torn off at the landing, the upper flight hanging from the
    Floor 2 slab edge at a sag, and the heap it dropped filling the floor under the gap (mixed lumps, fallen treads,
    a bent rail). BuildBlackwell puts one invisible block over the gap + heap (no jump across, nobody under it)."""
    P = Prop('CollapsedFlight'); rng = random.Random(33); x0, x1 = RET[0], RET[1]; cx = (x0 + x1) / 2
    _flight(P, x0, x1, LAND0, LAND0 - 3, LANDY, LANDY + 2.0, 3, rail_sides=(), panel_sides=(1,), cheap=True)
    for k in range(4):                                     # torn tread ends at the break
        P.add(at(box((x1 - x0 - rng.uniform(1.5, 4), .35, .9), 0), (cx + rng.uniform(-1.5, 1.5), LANDY + 1.6 - k * .45, LAND0 - 3.2 - k * .35),
                 (rng.uniform(-10, 10), rng.uniform(-8, 8), rng.uniform(-12, 12))), TERR(.42 + k * .02))
    T = Prop('tmp'); _flight(T, x0, x1, FOOT + 5, FOOT, F2 - 5 * 2 / 3, F2, 5, rail_sides=(1,), solid=False, cheap=True)
    # oak stringers on both sides with the tread / riser profile cut in their top edge (review: the hanging part read as a
    # plain grey box), the free end splintered
    za_, ya_, n_ = FOOT + 5, F2 - 5 * 2 / 3, 5; dz_, dy_ = -1.0, 2 / 3
    for xx in (x0 - .16, x1 + .02):
        for k in range(n_):
            zt, yt_ = za_ + k * dz_, ya_ + (k + 1) * dy_
            pts = [V(xx + o, y, z) for o in (0, .14) for (z, y) in ((zt, yt_ - dy_ - 1.7), (zt + dz_, yt_ - 1.7), (zt + dz_, yt_ + .06), (zt, yt_ + .06))]
            T.add(hull(pts), OAK(.3 + (k % 2) * .02))
        for j in range(3):                                   # splintered end of the stringer
            T.add(at(box((.12, .16, rng.uniform(.6, 1.2)), 0), (xx + .07, ya_ - .4 - j * .45, za_ + .35), (rng.uniform(-25, 25), 0, rng.uniform(-10, 10))), OAK(.48))
    from mathutils import Euler
    e = Euler((math.radians(16), 0, math.radians(-4)), 'YXZ').to_matrix()
    hinge = V(cx, F2, FOOT)
    T.solid.V = [tuple(e @ (V(*v) - hinge) + hinge) for v in T.solid.V]
    P.solid.merge(T.solid)
    for k in range(3):                                     # splintered tread ends dangling from the hanging part
        P.add(at(box((rng.uniform(2, 5), .3, .8), 0), (cx + rng.uniform(-3, 3), F2 - 4.6 - k * .5, FOOT + 4.6 + k * .2),
                 (rng.uniform(20, 40), rng.uniform(-10, 10), rng.uniform(-15, 15))), TERR(.44))
    # the heap under the gap: a low rounded mound (no flat top) + lumps on its surface + fallen treads + a bent rail,
    # spread to the block's edges (x 10..22, z 14..23)
    # (review 2026-12-11: one big faceted core read as a single grey hull: the core is lower + smaller, buried in lumps)
    hz0, hz1 = FOOT, LAND0 - 3; cz = (hz0 + hz1) / 2 + .4; RX, RY, RZ, FL = 5.6, 2.0, 4.2, .2   # r4: core top lowered under the lumps
    def surf(x, z):
        u = ((x - cx) / RX) ** 2 + ((z - cz) / RZ) ** 2
        return RY * FL + RY * math.sqrt(max(0.0, 1 - u)) if u < 1 else 0.0
    P.add(drop_bottom(at(rock((RX, RY, RZ), seed=91, n=20, flat=FL), (cx, RY * FL, cz)), 0.0), S('concrete', base=.4, up=.15, jit=.07, seed=3))   # dark core
    for k in range(16):                                      # a skirt of lumps + shards round the foot (review r2: core flank showed)
        a = k * math.tau / 16 + rng.uniform(-.15, .15); r = rng.uniform(.6, 1.1)
        x = cx + math.cos(a) * (RX - .3); z = cz + math.sin(a) * (RZ - .3)
        P.add(at(rock((r, r * .7, r * .85), seed=k + 300, n=12, flat=.4), (x, surf(x, z) * .5, z), (0, rng.uniform(0, 360), 0)),
              S(('plaster', 'terrazzo', 'concrete')[k % 3], base=rng.uniform(.36, .56), up=.2, jit=.06, seed=k + 9))
        if k % 2: P.add(at(box((rng.uniform(1.0, 1.8), .2, rng.uniform(.7, 1.2)), 0), (x + math.cos(a) * .6, .35, z + math.sin(a) * .6),
                            (rng.uniform(-25, 25), rng.uniform(0, 180), rng.uniform(-20, 20))), S('plaster', base=rng.uniform(.5, .66)))
    for k in range(30):
        r = (1.6, 1.2, .9, .6)[k % 4] * rng.uniform(.8, 1.15); a = rng.uniform(0, math.tau); d = rng.uniform(.75, 1.0) * rng.uniform(0, 1) ** .5
        x = cx + math.cos(a) * d * (RX - .6); z = cz + math.sin(a) * d * (RZ - .6)
        P.add(at(rock((r, r * .6, r * .85), seed=k + 120, n=12, flat=.4), (x, surf(x, z) - r * .2, z), (0, rng.uniform(0, 360), 0)),
              S(('plaster', 'terrazzo', 'concrete')[k % 3], base=rng.uniform(.36, .6), up=.2, jit=.06, seed=k))
    for k, (x, z, r) in enumerate(((13.6, 16.3, 1.3), (14.9, 15.9, .9), (16.1, 16.4, 1.15), (14.4, 17.3, .75), (15.2, 18.0, 1.15), (14.6, 17.6, 1.0), (12.1, 17.7, .8))):
        yy = {4: 2.0, 5: 1.7, 6: .5}.get(k)                 # r4: between the slab and the top lumps, west foot
        # the south-west flank faces the hall approach (9.8, 5.4, 13.5): r3 still saw a 4 x 1.8 core face at z ~16.5
        P.add(at(rock((r, r * .75, r * .85), seed=k + 400, n=12, flat=.35), (x, yy if yy is not None else max(.3, surf(x, z) * .55), z), (0, rng.uniform(0, 360), 0)),
              S(('terrazzo', 'plaster', 'concrete', 'plaster', 'terrazzo', 'concrete', 'plaster')[k], base=rng.uniform(.38, .58), up=.2, jit=.06, seed=k + 40))
    for k, (dx, dz, ry, rz) in enumerate(((-2.6, -2.2, 25, 16), (2.9, .9, -40, -20), (.4, 2.4, 70, 10), (-3.3, 2.6, -15, 24))):
        x, z = cx + dx, cz + dz
        P.add(at(box((5.2, .55, 1.0), .05), (x, surf(x, z) + .1, z), (rz, ry, 0)), TERR(.45 + k * .02))     # fallen treads, bedded in
    rx_ = x1 - 1.4
    P.add(tube([V(rx_, surf(rx_, hz0 + 1.2) + .3, hz0 + 1.2), V(rx_ - .6, surf(rx_ - .6, hz0 + 4) + 1.0, hz0 + 4), V(rx_ - 1.2, surf(rx_ - 1.2, hz0 + 7) + 1.6, hz0 + 7)], .2, 6, True, True), OAK(.45))  # handrail
    for k in range(4):
        x, z = rx_ - .3 - k * .3, hz0 + 2.2 + k * 1.3
        P.add(at(box((.16, 2.2, .16), 0), (x, surf(x, z) + .6, z), (0, 0, 40 + k * 7)), IRON(.4))                    # bent balusters
    return P


def _stair_end(P, s):
    """the front end of a return flight's closed body (z = FOOT, 12 wide x 16 tall, faces the hall): oak dado, a
    panelled service door under a blind arch with a keystone, a cornice at the gallery line"""
    x0, x1 = (RET[0], RET[1]) if s > 0 else (-RET[1], -RET[0]); cx = (x0 + x1) / 2; z = FOOT
    def fb(xa, xb, ya_, yb_, d0, d1, sh): P.add(at(box((xb - xa, yb_ - ya_, d1 - d0), 0), ((xa + xb) / 2, (ya_ + yb_) / 2, z - (d0 + d1) / 2)), sh)
    fb(x0, x1, 0, 4.6, 0, .12, OAK(.32)); fb(x0, x1, 4.4, 4.75, 0, .3, OAK(.55)); fb(x0, x1, 0, .8, .12, .3, OAK(.24))
    dw, dh = 4.4, 8.0
    fb(cx - dw / 2 - .5, cx + dw / 2 + .5, 0, dh + .5, 0, .2, OAK(.4))                       # architrave block
    for k, sx in enumerate((-1, 1)):                                                         # two narrow leaves, panels
        fb(cx + (sx - 1) * dw / 4 + .05, cx + (sx + 1) * dw / 4 - .05, .1, dh, .2, .32, OAK(.36, k))
        for yy in (1.2, 4.9):
            fb(cx + (sx - 1) * dw / 4 + .4, cx + (sx + 1) * dw / 4 - .4, yy, yy + 2.6, .32, .4, OAK(.5, k + 2))
    P.add(at(sphere(.15, 6, 4), (cx + .5, 4.3, z - .45)), S('brass', base=.55)); P.add(at(sphere(.15, 6, 4), (cx - .5, 4.3, z - .45)), S('brass', base=.55))
    r = 3.6; yc = dh + .8                                                                   # blind arch over the door
    arc = [V(cx - math.cos(t) * r, yc + math.sin(t) * r, z - .2) for t in [math.pi * i / 12 for i in range(13)]]
    P.add(tube([V(cx - r, 4.75, z - .2)] + arc + [V(cx + r, 4.75, z - .2)], .32, 4, False, False, flat=(1.4, .6)), PL(.74))
    P.add(hull([V(cx + dx, y, z - d) for dx in (-.55, .55) for y in (yc + r - .5, yc + r + .7) for d in (.1, .55)]), PL(.8))   # keystone
    fb(x0 - .2, x1 + .2, F2 - SL - 1.0, F2 - SL, 0, .55, PL(.72))                            # cornice under the gallery line


def broken_flight():
    """the Floor 2 -> Floor 3 flight on the east arm: the lower stub ends in torn treads, the upper half hangs from the
    Floor 3 landing at a sag, rubble + a fallen tread on Floor 2 below the gap (players can't cross it)"""
    P = Prop('BrokenFlight'); rng = random.Random(21)
    x0, x1 = HX - 8, HX - .2
    _flight(P, x0, x1, 0, 6, F2, F2 + 4.0, 6, rail_sides=(-1,), solid=False)
    for k in range(3):                                     # torn tread ends at the break
        P.add(at(box((x1 - x0 - rng.uniform(1, 3), .35, .8), 0), ((x0 + x1) / 2 + rng.uniform(-1, 1), F2 + 4.0 + k * .2, 6.4 + k * .5), (rng.uniform(-8, 8), rng.uniform(-6, 6), rng.uniform(-10, 10))), TERR(.42))
    T = Prop('tmp'); _flight(T, x0, x1, 12, 19, F2 + 7.5, F3, 7, rail_sides=(-1,), solid=False)
    from mathutils import Euler
    e = Euler((math.radians(-14), 0, math.radians(5)), 'YXZ').to_matrix()
    hinge = V((x0 + x1) / 2, F3, 19)
    T.solid.V = [tuple(e @ (V(*v) - hinge) + hinge) for v in T.solid.V]
    P.solid.merge(T.solid)
    for k in range(7):                                     # rubble on Floor 2 under the gap
        r = rng.uniform(.4, 1.0)
        P.add(at(rock((r, r * .55, r * .8), seed=k + 60, n=12, flat=.4), ((x0 + x1) / 2 + rng.uniform(-3, 3), F2 + r * .2, rng.uniform(7, 13)), (0, rng.uniform(0, 360), 0)),
              S('plaster' if k % 2 else 'terrazzo', base=.5, up=.25, jit=.06, seed=k))
    P.add(at(box((5.0, .5, 1.1), .05), ((x0 + x1) / 2 - .5, F2 + .5, 10.0), (8, 25, -12)), TERR(.45))
    return P


def hall_ceiling():
    """plaster ceiling over the well with a deep coved cornice and a ceiling rose (the chandelier fell long ago)"""
    P = Prop('HallCeiling')
    P.add(at(box((2 * HX + 2 * TW, 1.2, ZB - ZF + 2 * TW), 0), (0, TOPY + .6, (ZF + ZB) / 2)), PL(.4))
    P.add(at(lathe([(2.4, 0), (2.2, -.3), (1.5, -.5), (.6, -.6), (.3, -1.2), (0, -1.2)], 14), (0, TOPY, 0)), PL(.72), True)
    for (x0, x1, z0, z1) in SLABS:                         # gallery ceilings under Floor 2/3 are the slab soffits (hall_slabs)
        pass
    return P


def hall_shell():
    """everything structural in one preview prop (the map script places the pieces separately)"""
    P = Prop('HallShell')
    for fn in (hall_walls, hall_floor, hall_slabs, hall_columns, grand_stair, hall_ceiling):
        Q = fn(); P.solid.merge(Q.solid)
        for k, m in Q.glow.items(): P.glow.setdefault(k, MB()).merge(m)
    return P
