# Blackwell hero: the crashed cage elevator in the stair hall (brief "Elevator (hero)").
# Story: the machine beam at the top of the shaft gave way; sheave, car and cables fell three floors into the pit.
# Two props share ONE origin (shaft centre on the Floor 1 floor, y 0), front (spawn side) = -Z:
#   ElevShaft  - corner posts, landing girders, ornamental diamond lattice (F1 torn + bowed out), landing gates
#                (F1 torn off, F2 hanging open, F3 folded), guide rails, pit liner, broken machine-beam stubs, call plates
#   ElevCar    - the wrecked car (oak + lattice, caved roof, bent crosshead) tilted into the pit, the fallen sheave on
#                its roof with slack cables coiled over it, the toppled counterweight, the F1 gate twisted on the floor
from bw_kit import *
import math, random

SH = 5.0                     # half the shaft (post centres)
FL = (0.0, 16.0, 32.0)       # landings (Floor 1, 2, 3)
TOP = 46.0                   # machine beam level
PIT = -3.2                   # pit floor
GW, GH = 6.0, 8.4            # landing gate opening
IRON = lambda b=.42, s=0: S('iron', base=b, up=.18, jit=.05, seed=s)
BRASS = lambda b=.6, s=0: S('brass', base=b, up=.2, jit=.05, seed=s)
BRONZE = lambda s=0: S('brass', base=.3, up=.22, jit=.05, seed=s)      # cage lattice: dark statuary bronze (user pick A, 2026-12-09)
OAK = lambda b=.5, s=0: S('oak', base=b, up=.15, jit=.06, seed=s)

SIDES = {   # start corner (x, z), along-side unit (x, z), outward normal (x, z)
    'front': ((-SH, -SH), (1, 0), (0, -1)),
    'back':  ((SH, SH), (-1, 0), (0, 1)),
    'left':  ((-SH, SH), (0, -1), (-1, 0)),
    'right': ((SH, -SH), (0, 1), (1, 0)),
}


def bar(P, pts, r, sh, sides=4, rot0=math.pi / 4):
    if len(pts) >= 2: P.add(tube([V(*p) if not isinstance(p, Vector) else p for p in pts], r, sides, False, False, rot0=rot0), sh)


def flat(P, a, b, w, t, sh, n):
    """a flat strap from a to b, w wide across the panel, t thick along the normal n"""
    a, b, n = V(*a), V(*b), V(*n)
    d = (b - a); L = d.length; d.normalize(); s = d.cross(n).normalized()
    bm = box((1, 1, 1), 0)
    for v in bm.verts:
        p = v.co.copy(); v.co = a + d * (p.x + .5) * L + s * p.y * w + n * p.z * t
    bm.normal_update(); P.add(bm, sh)


def lattice(P, c0, U, N, w, h, y0, pitch=1.45, r=.07, sh=None, bow=0.0, hole=None, frame=True, frieze=True, seed=0, bend=0.0):
    """ornamental diamond lattice panel: corner c0 (x, z) at height y0, width w along U, height h, outward normal N.
    bow = outward bulge at the centre (torn F1 panels); hole(u, v) -> True where the lattice is ripped out (cut bar ends
    curl outward); bend = extra outward curl of torn ends."""
    sh = sh or BRONZE(seed)
    rng = random.Random(seed)
    U3, N3 = V(U[0], 0, U[1]), V(N[0], 0, N[1])
    def p(u, v):
        b = bow * math.sin(math.pi * clamp(u / w)) * math.sin(math.pi * clamp(v / h)) if bow else 0.0
        return V(c0[0], y0, c0[1]) + U3 * u + V(0, v, 0) + N3 * b
    nseg = 5 if (bow or hole) else 1
    def run(ua, va, ub, vb):
        pts = []
        for k in range(nseg + 1):
            t = k / nseg; u, v = ua + (ub - ua) * t, va + (vb - va) * t
            pts.append((u, v, hole(u, v) if hole else False))
        piece = []
        def bar3(pp): bar(P, pp, r, sh, 3, math.pi / 2)
        for i, (u, v, cut) in enumerate(pts):
            if cut:
                if piece:
                    piece.append(piece[-1] + N3 * (bend * rng.uniform(.4, 1.0)) + V(0, rng.uniform(-.3, .3), 0)); bar3(piece)
                piece = []
            else:
                q = p(u, v)
                if not piece and i > 0 and pts[i - 1][2]: piece.append(q + N3 * (bend * rng.uniform(.4, 1.0)))
                piece.append(q)
        bar3(piece)
    # diagonals both ways, clipped to the panel
    c = -h
    while c < w:
        ua, va = max(0, c), max(0, -c); ub = min(w, h + c); vb = ub - c
        if ub - ua > .05: run(ua, va, ub, vb)
        c += pitch
    c = pitch / 2
    while c < w + h:
        ua, va = max(0, c - h), c - max(0, c - h); ub = min(w, c); vb = c - ub
        if ub - ua > .05: run(ua, va, ub, vb)
        c += pitch
    if frame:
        for (ua, va, ub, vb) in ((0, 0, w, 0), (0, h, w, h), (0, 0, 0, h), (w, 0, w, h)):
            if hole and (hole((ua + ub) / 2, (va + vb) / 2) and ua != ub): continue
            k = 6 if bow else 1
            bar(P, [p(ua + (ub - ua) * i / k, va + (vb - va) * i / k) for i in range(k + 1)], r * 1.7, sh, 4, 0)
    if frieze and h > 3:      # a row of iron rings under the top rail (the cage's ornament)
        n = max(2, int(w / 1.1)); rr = w / n / 2 * .82
        for i in range(n):
            u = (i + .5) * w / n
            if hole and hole(u, h - rr - .1): continue
            q = p(u, h - rr - .12)
            P.add(ring_tube(q, rr, r * .8, 6, 3, 'X' if abs(U[0]) < .5 else 'Z'), sh)


def kick(P, c0, U, N, w, y0, h=2.5):
    """pressed-iron kick panel under the lattice: sheet + raised border moulding + a centre boss"""
    u, n = V(U[0], 0, U[1]), V(N[0], 0, N[1]); a = V(c0[0], y0, c0[1])
    dims = lambda L, hh, t: (L, hh, t) if abs(U[0]) > .5 else (t, hh, L)
    mid = a + u * w / 2 + V(0, h / 2, 0)
    P.add(at(box(dims(w, h, .08), 0), mid), IRON(.36))
    for dy in (-h / 2 + .18, h / 2 - .18):
        P.add(at(box(dims(w - .2, .12, .06), .02), mid + V(0, dy, 0) + n * .06), BRONZE())
    for du in (-w / 2 + .18, w / 2 - .18):
        P.add(at(box(dims(.12, h - .3, .06), .02), mid + u * du + n * .06), BRONZE())
    if w > 3:
        P.add(at(box(dims(w * .55, h * .45, .06), .05), mid + n * .07), IRON(.44))


def rivets(P, a, b, n, nrm, sh, s=.11):
    a, b = V(*a), V(*b)
    for i in range(n):
        q = a.lerp(b, (i + .5) / n) + V(*nrm) * .02
        P.add(at(box((s, s, s), 0), q), sh)


def scissor_gate(P, x0, y0, z, w, h, folded=True, sh=None, nrm=(0, 0, -1), seed=0):
    """collapsible landing gate in the X-Y plane at z: vertical flats + X straps; folded = bunched up at x0"""
    sh = sh or IRON(.36, seed)
    n = 11; step = .3 if folded else w / (n - 1)
    xs = [x0 + i * step for i in range(n)]
    for x in xs: flat(P, (x, y0, z), (x, y0 + h, z), .13, .05, sh, nrm)
    for i in range(n - 1):
        for k in range(3):
            ya, yb = y0 + .3 + k * (h - .6) / 3, y0 + .3 + (k + 1) * (h - .6) / 3
            flat(P, (xs[i], ya, z + .04), (xs[i + 1], yb, z + .04), .12, .04, sh, nrm)
            flat(P, (xs[i], yb, z + .08), (xs[i + 1], ya, z + .08), .12, .04, sh, nrm)
    for y in (y0 + .1, y0 + h - .1):           # top + bottom track
        flat(P, (xs[0] - .1, y, z - .06), (xs[-1] + .1, y, z - .06), .14, .1, sh, nrm)
    CY(P, .1, .4, (xs[-1], y0 + h * .5, z - .2), 'brass', 6, rot=(90, 0, 0))     # handle


# ------------------------------------------------------------------ shaft
def _posts(P):
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * SH, sz * SH
            # angle-iron post: two legs (L section), outside corner
            B(P, (.62, TOP + 1 - PIT, .12), (x - sx * .25, (TOP + 1 + PIT) / 2, z), 'iron', 0, base=.36)
            B(P, (.12, TOP + 1 - PIT, .62), (x, (TOP + 1 + PIT) / 2, z - sz * .25), 'iron', 0, base=.32)
            for fy in FL + (TOP,):                     # cast collars at every landing
                B(P, (.82, .5, .82), (x - sx * .1, fy + .9, z - sz * .1), 'iron', .06, base=.46)
                B(P, (.9, .14, .9), (x - sx * .1, fy + 1.2, z - sz * .1), 'brass', .03, base=.52)


def _girders(P):
    for fy in FL + (TOP,):
        for nm, (c0, U, N) in SIDES.items():
            a = V(c0[0], fy, c0[1]); b = a + V(U[0], 0, U[1]) * 2 * SH; n = V(N[0], 0, N[1])
            mid = (a + b) / 2 + n * .05
            L = 2 * SH + .7
            size = (L, .9, .3) if abs(U[0]) > .5 else (.3, .9, L)
            P.add(at(box(size, .04), mid + V(0, 0, 0)), IRON(.34, int(fy)))
            if fy < 1 and nm != 'back':       # rivet rows where the eye is close
                off = n * .17
                rivets(P, a + off + V(0, .2, 0), b + off + V(0, .2, 0), 9, (N[0], 0, N[1]), IRON(.5))
        # head band over the gate + floor dial (brass semicircle, needle)
        if fy < TOP:
            B(P, (GW + 1.0, .7, .26), (0, fy + GH + .45, -SH - .05), 'iron', .04, base=.38)
            d = at(cyl(.9, .08, 10, 0, None, 0, 0), (0, fy + GH + 1.65, -SH - .14), (90, 0, 0))
            P.add(d, BRASS(.56))
            P.add(at(box((.06, .75, .04), 0), (0, fy + GH + 1.65, -SH - .2), (0, 0, 35 + fy * 2)), IRON(.2))


def _f1_hole(u, v):          # the big rip in the right side (F1), where the car's corner punched through
    du, dv = (u - 4.6) / 3.4, (v - 3.4) / 3.0
    return du * du + dv * dv + .18 * math.sin(u * 3.1) * math.cos(v * 2.3) < 1


def _f1_hole_back(u, v):
    du, dv = (u - 2.6) / 2.0, (v - 2.0) / 1.8
    return du * du + dv * dv + .2 * math.sin(u * 4.1 + v) < 1


def _lattices(P):
    w = 2 * SH - .5
    for li, fy in enumerate(FL):
        h = (FL[li + 1] if li + 1 < len(FL) else TOP) - fy - .9
        for nm, (c0, U, N) in SIDES.items():
            cc = (c0[0] + U[0] * .25 + N[0] * -.08, c0[1] + U[1] * .25 + N[1] * -.08)
            y = fy + .45
            if nm == 'front':          # strips beside the gate + band above
                sw = (w - GW) / 2
                for k, c in enumerate((cc, (cc[0] + U[0] * (sw + GW), cc[1] + U[1] * (sw + GW)))):
                    if li == 0:            # the car's front corners shoved these strips out: bowed, torn at the gate edge
                        edge = sw if k == 0 else 0.0
                        hole = (lambda e: lambda u, v: abs(u - e) < .9 + .5 * math.sin(v * 1.7) and 1.0 < v < 6.8)(edge)
                        lattice(P, c, U, N, sw, h, y, bow=.8, hole=hole, bend=1.1, frieze=False, seed=li * 10 + 1 + k)
                        continue
                    kick(P, c, U, N, sw, y)
                    lattice(P, c, U, N, sw, h - 2.6, y + 2.6, frieze=False, seed=li * 10 + 1 + k,
                            pitch=2.0 if li == 2 else 1.45)
                lattice(P, (cc[0] + U[0] * sw, cc[1] + U[1] * sw), U, N, GW, h - GH - .9, y + GH + .9, seed=li * 10 + 3,
                        frieze=li < 2, bow=.5 if li == 0 else 0.0)
                continue
            if li == 0 and nm == 'right':
                lattice(P, cc, U, N, w, h, y, bow=1.5, hole=_f1_hole, bend=1.3, seed=7)
            elif li == 0 and nm == 'back':
                lattice(P, cc, U, N, w, h, y, bow=.5, hole=_f1_hole_back, bend=.9, seed=8)
            elif li == 0 and nm == 'left':
                lattice(P, cc, U, N, w, h, y, bow=.7, seed=9)
            else:
                kick(P, cc, U, N, w, y)
                lattice(P, cc, U, N, w, h - 2.6, y + 2.6, seed=li * 10 + 5, pitch=2.0 if li == 2 else 1.45, frieze=li < 2)


def _gates(P):
    z = -SH - .3
    # F1: gate torn off (lies on the floor, ElevCar); the stub of the track hangs off the left jamb
    flat(P, (-GW / 2, GH - .1, z), (-GW / 2 + 1.6, GH - 1.0, z - .4), .16, .1, IRON(.3), (0, 0, -1))
    # F2: folded at the left jamb, the right leaf torn half out and hanging over the void at an angle
    y = FL[1] + .5
    scissor_gate(P, -GW / 2 + .1, y, z, GW, GH - .6, True, seed=21)
    hang = Prop('tmp'); scissor_gate(hang, 0, 0, 0, 2.6, GH - 1.4, False, seed=22)
    P.solid.merge(_moved(hang, (GW / 2 - .3, y + 2.0, z - .2), (0, -38, -14)))
    # F3: folded, untouched
    scissor_gate(P, -GW / 2 + .1, FL[2] + .5, z, GW, GH - .6, True, seed=31)


def _moved(prop, loc, rot):
    """copy of a temp prop's solid mesh, rotated (pitch, yaw, roll) then moved"""
    from mathutils import Euler
    e = Euler([math.radians(a) for a in rot], 'YXZ').to_matrix()
    mb = prop.solid
    mb.V = [tuple(e @ V(*v) + V(*loc)) for v in mb.V]
    return mb


def _pit_and_rails(P):
    i = SH - .15
    for nm, (c0, U, N) in SIDES.items():            # pit liner: rough concrete walls + a sill angle at the floor edge
        n = V(N[0], 0, N[1]); u = V(U[0], 0, U[1])
        mid = n * (i + .2) + V(0, (PIT + 0) / 2, 0)
        size = (2 * i + .8, -PIT, .4) if abs(U[0]) > .5 else (.4, -PIT, 2 * i + .8)
        P.add(at(box(size, 0), mid), S('concrete', base=.34, up=.1, jit=.06, seed=hash(nm) % 99))
        sz = (2 * SH + .9, .16, .7) if abs(U[0]) > .5 else (.7, .16, 2 * SH + .9)
        P.add(at(box(sz, .02), n * (SH + .1) + V(0, -.02, 0)), IRON(.42))
    P.add(drop_bottom(at(box((2 * i, .2, 2 * i), 0), (0, PIT - .1, 0))), S('concrete', base=.26, up=.1, jit=.05))
    for sx in (-1, 1):                               # buffer springs (one crushed)
        h = 1.4 if sx < 0 else .5
        P.add(at(cyl(.5, h, 8), (sx * 2.2, PIT, 1.5)), IRON(.38))
        for k in range(int(h / .25)):
            P.add(ring_tube(V(sx * 2.2, PIT + .15 + k * .25, 1.5), .55, .06, 8, 3), IRON(.48))
    for sx in (-1, 1):                               # car guide rails (T) on the side walls, counterweight rails at the back
        B(P, (.14, TOP - PIT, .32), (sx * (SH - .35), (TOP + PIT) / 2, 0), 'steel', .02, base=.38)
        B(P, (.36, TOP - PIT, .1), (sx * (SH - .5), (TOP + PIT) / 2, 0), 'steel', .02, base=.32)
        B(P, (.1, TOP - PIT, .24), (2.6 + sx * .7, (TOP + PIT) / 2, SH - .3), 'steel', .02, base=.36)


def _top(P):
    # the machine beams broke: two stubs left in the wall pockets, torn ends; one beam still hangs from its far pocket
    for sx in (-1, 1):
        B(P, (2.4, 1.1, .6), (sx * (SH - .9), TOP + 1.6, -1.0), 'iron', .04, base=.34)
        P.add(hull([V(sx * (SH - 2.1), TOP + 1.05, -1.3), V(sx * (SH - 2.1), TOP + 2.15, -1.3), V(sx * (SH - 2.1), TOP + 1.05, -.7),
                    V(sx * (SH - 2.8), TOP + 1.7, -1.0), V(sx * (SH - 2.5), TOP + 1.3, -.8)]), IRON(.5))
    bm = ibeam(9.0, 1.0, .55, .1, .12, 'x')
    at(bm, (0, 0, 0), (0, 0, -62)); at(bm, (SH - .6, TOP + 1.4, 1.6))
    P.add(bm, IRON(.32))
    # the sheave's broken bearing bracket still bolted to the stub
    B(P, (.9, .7, .9), (-(SH - 1.4), TOP + .8, -1.0), 'iron', .05, base=.4)


def _call_plate(P, fy):
    x, z = -GW / 2 - .9, -SH - .25
    B(P, (.55, 1.2, .08), (x, fy + 4.2, z), 'brass', .03, base=.55)
    for k, y in enumerate((4.5, 3.9)):
        CY(P, .12, .08, (x, fy + y, z - .04), 'iron', 8, rot=(90, 0, 0))
    if fy < 1:
        lamp = at(cyl(.07, .06, 6), (x, fy + 5.0, z - .06), (90, 0, 0)); P.gadd(lamp, 'spark')


def elev_shaft():
    P = Prop('ElevShaft')
    _posts(P); _girders(P); _lattices(P); _gates(P); _pit_and_rails(P); _top(P)
    for fy in FL: _call_plate(P, fy)
    return P


# ------------------------------------------------------------------ car (built upright in car space, then wrecked)
CW, CD, CH = 7.4, 7.4, 8.6


class Warp:
    """collects car parts, then bends (lean + crush), tilts and drops them into the pit"""
    def __init__(self): self.items = []
    def add(self, bm, sh, smooth=False): self.items.append((bm, sh, smooth))
    def gadd(self, bm, key): self.items.append((bm, key, 'glow'))
    @property
    def solid(self): return self
    def emit(self, P, rot, loc, floor_y):
        """returns f(p): car space -> prop space (for things resting on the wreck)"""
        from mathutils import Euler
        e = Euler([math.radians(a) for a in rot], 'YXZ').to_matrix()
        def bend(p):
            k = clamp(p.y / CH); return e @ V(p.x + k * k * .75, p.y, p.z - k * .35)     # frame racked: top leans + forward
        lo = min(bend(v.co).y for bm, _, _ in self.items for v in bm.verts)
        off = V(loc[0], floor_y - lo, loc[1])
        f = lambda p: bend(V(*p)) + off
        for bm, sh, sm in self.items:
            for v in bm.verts: v.co = f(v.co)
            if sm == 'glow': P.gadd(bm, sh)
            else: P.add(bm, sh, sm)
        return f


def _car_box(W):
    hx, hz = CW / 2, CD / 2
    # underframe + platform
    for s in (-1, 1):
        W.add(at(box((CW, .5, .3), .03), (0, .25, s * (hz - .15))), IRON(.3))
        W.add(at(box((.3, .5, CD), .03), (s * (hx - .15), .25, 0)), IRON(.3))
    W.add(at(box((CW - .3, .26, CD - .3), 0), (0, .62, 0)), OAK(.42, 3))
    for i in range(1, 12):                         # floor boards
        W.add(quad(CW - .4, .05, 'y', .755, 0, -hz + .2 + i * (CD - .4) / 12), S('oak', base=.24, up=0, jit=0))
    # posts
    for sx in (-1, 1):
        for sz in (-1, 1):
            W.add(at(box((.3, CH - .5, .3), .04), (sx * (hx - .15), .5 + (CH - .5) / 2, sz * (hz - .15))), IRON(.34))
    # 3 walls: oak dado with raised panels + chair rail, lattice above; front open with a folded car gate
    walls = {'back': ((hx - .3, hz - .1), (-1, 0), (0, 1)), 'left': ((-hx + .1, hz - .3), (0, -1), (-1, 0)),
             'right': ((hx - .1, -hz + .3), (0, 1), (1, 0))}
    for nm, (c0, U, N) in walls.items():
        L = CW - .6; u = V(U[0], 0, U[1]); n = V(N[0], 0, N[1]); a = V(c0[0], 0, c0[1])
        mid = a + u * L / 2
        dims = lambda t, h: (L, h, t) if abs(U[0]) > .5 else (t, h, L)
        W.add(at(box(dims(.14, 2.9), 0), mid + V(0, .75 + 1.45, 0)), OAK(.4, len(nm)))
        for k in range(3):                         # raised panels (inside face) + bolection moulding
            pc = a + u * (L * (k + .5) / 3) - n * .09 + V(0, 2.1, 0)
            pw = L / 3 - .45
            W.add(at(box((pw, 2.0, .05) if abs(U[0]) > .5 else (.05, 2.0, pw), .02), pc), OAK(.56, k))
            W.add(at(box((pw + .2, 2.2, .03) if abs(U[0]) > .5 else (.03, 2.2, pw + .2), 0), pc + n * .015), OAK(.3, k))
        W.add(at(box(dims(.24, .18), .03), mid + V(0, 3.68, 0) - n * .03), OAK(.6, 5))
        lattice(W, (c0[0], c0[1]), U, N, L, CH - 4.4, 3.8, pitch=.95, r=.05, seed=40 + len(nm))
        # brass handrail on brackets
        hr = [a + u * .3 - n * .35 + V(0, 3.15, 0), a + u * (L - .3) - n * .35 + V(0, 3.15, 0)]
        W.add(tube(hr, .07, 6, True, True), BRASS(.62), True)
        for t in (.1, .5, .9):
            q = a + u * (L * t) + V(0, 3.15, 0)
            W.add(tube([q - n * .02, q - n * .35], .04, 4, False, False), BRASS(.5))
    # cornice band + brass trim
    for s in (-1, 1):
        W.add(at(box((CW + .2, .55, .2), .03), (0, CH - .2, s * hz)), IRON(.36))
        W.add(at(box((.2, .55, CD + .2), .03), (s * hx, CH - .2, 0)), IRON(.36))
        W.add(at(box((CW + .24, .08, .06), 0), (0, CH - .38, s * (hz + .1))), BRASS(.6))
        W.add(at(box((.06, .08, CD + .24), 0), (s * (hx + .1), CH - .38, 0)), BRASS(.6))
    # car gate, folded at the left of the open front
    scissor_gate(W, -hx + .4, .8, -hz + .05, CW - 1.0, CH - 1.4, True, seed=50)
    # operator's controller: a brass drum box with a lever, on the front-right post (inside)
    W.add(at(box((.5, .9, .4), .05), (hx - .6, 4.2, -hz + .5)), BRASS(.5))
    W.add(at(cyl(.06, .7, 6), (hx - .6, 4.5, -hz + .3), (40, 0, 0)), IRON(.3))
    W.add(at(sphere(.12, 8, 5), (hx - .6, 4.95, -hz - .05)), S('oak', base=.3))
    # dead ceiling lamp
    W.add(at(lathe([(0, 0), (.45, .05), (.4, .35), (0, .4)], 10), (0, CH - .95, 0)), S('glass', base=.5, up=.1, jit=0))


def _car_roof(W):
    """roof sheet caved in by the falling sheave: a 6 x 6 grid pushed down toward an off-centre dent, torn flap, two-sided"""
    hx, hz = CW / 2 + .1, CD / 2 + .1; n = 6; dc = V(.6, 0, .3)
    bm = bmesh.new(); grid = []
    rng = random.Random(4)
    for i in range(n + 1):
        row = []
        for j in range(n + 1):
            x = -hx + 2 * hx * i / n; z = -hz + 2 * hz * j / n
            edge = min(i, j, n - i, n - j) == 0
            d = math.hypot(x - dc.x, z - dc.z)
            y = CH + .05 if edge else CH + .05 - 1.7 * max(0, 1 - d / 4.6) ** 1.4 + rng.uniform(-.12, .12)
            if i == n and j <= 1: y += 1.1                 # torn corner flap bent up
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for i in range(n):
        for j in range(n):
            bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    for f in bm.faces:
        if f.normal.y < 0: f.normal_flip()
    under = bm.copy()
    for v in under.verts: v.co.y -= .08
    for f in under.faces: f.normal_flip()
    W.add(bm, S('iron', base=.4, up=.22, jit=.08, seed=6)); W.add(under, S('iron', base=.22, up=0, jit=.04))
    # crosshead beam, bent down into the dent, cable hitch plate
    pts = [V(-hx - .2, CH + .9, .3), V(-2, CH + .6, .3), V(.2, CH - .3, .3), V(2.2, CH + .4, .3), V(hx + .2, CH + .9, .3)]
    W.add(tube(pts, .32, 4, True, True, flat=(1.4, .8), rot0=math.pi / 4), IRON(.3, 2))
    for s in (-1, 1): W.add(at(box((.5, 1.2, .5), .04), (s * (hx - .1), CH + .4, .3)), IRON(.36))


DENT = (.6, .3)


def roof_y(x, z):
    d = math.hypot(x - DENT[0], z - DENT[1])
    return CH + .05 - 1.7 * max(0, 1 - d / 4.6) ** 1.4


def _sheave(P, loc, rot, f=None):
    """the fallen sheave wheel on its broken bracket (built flat, then placed)"""
    T = Prop('tmp')
    prof = [(.3, -.35), (1.55, -.35), (1.6, -.2), (1.45, -.08), (1.45, .08), (1.6, .2), (1.55, .35), (.3, .35)]
    T.add(lathe(prof, 16, True), IRON(.44, 9), True)
    for g in (-.08, 0, .08):                      # rope grooves
        T.add(ring_tube(V(0, g, 0), 1.47, .05, 16, 3), IRON(.22))
    for k in range(6):                            # spokes
        a = k * math.tau / 6
        T.add(tube([V(math.cos(a) * .35, 0, math.sin(a) * .35), V(math.cos(a) * 1.4, 0, math.sin(a) * 1.4)], .11, 4, False, False), IRON(.38))
    T.add(cyl(.35, 1.4, 8, 0, None, -.7), IRON(.5))                 # hub + axle
    T.add(at(box((3.6, .6, .7), .05), (0, 0, 1.9)), IRON(.34))      # bracket half, torn
    T.add(hull([V(1.8, -.3, 1.6), V(1.8, .3, 1.6), V(2.5, 0, 2.4), V(1.8, -.3, 2.2), V(2.3, .25, 2.2)]), IRON(.5))
    mb = _moved(T, loc, rot)
    if f: mb.V = [tuple(f(v)) for v in mb.V]
    P.solid.merge(mb)


def _cable(P, pts, r=.075, seed=0):
    P.add(tube([V(*p) for p in pts], r, 5, True, True), S('steel', base=.3, up=.15, jit=.04, seed=seed), True)


def _coil(cx, cz, R, turns, f, lift=.1, seed=0, n=28):
    """slack cable loops draped over the caved roof (car space, mapped to the wreck by f)"""
    rng = random.Random(seed); out = []
    for k in range(int(n * turns) + 1):
        a = k * math.tau / n + seed
        rr = R * (1 + .16 * math.sin(a * 2.3 + seed)) * rng.uniform(.96, 1.04)
        x, z = cx + math.cos(a) * rr, cz + math.sin(a) * rr
        x = clamp(x, -CW / 2 + .2, CW / 2 - .2); z = clamp(z, -CD / 2 + .2, CD / 2 - .2)
        out.append(tuple(f((x, roof_y(x, z) + lift + .09 * (k / n), z))))
    return out


def _counterweight(P):
    T = Prop('tmp'); h = 7.0
    for s in (-1, 1): T.add(at(box((.22, h, .5), .03), (s * .75, h / 2, 0)), IRON(.3))
    for y in (0.2, h - .2): T.add(at(box((1.8, .4, .55), .03), (0, y, 0)), IRON(.36))
    for k in range(9): T.add(at(box((1.3, .62, .42), .05), (0, .55 + k * .66, 0)), IRON(.24 + (k % 3) * .05, k))
    T.add(at(box((.3, .5, .3), .04), (0, h + .25, 0)), IRON(.45))
    P.solid.merge(_moved(T, (3.2, PIT + .4, .6), (0, 25, -36)))


def _gate_on_floor(P):
    T = Prop('tmp'); scissor_gate(T, -2.6, 0, 0, 5.4, 7.2, False, seed=61)
    mb = T.solid
    rng = random.Random(3)
    # twist: lay it down, bend one end up over a plaster chunk
    from mathutils import Euler
    e = Euler((math.radians(-86), math.radians(24), math.radians(4)), 'YXZ').to_matrix()
    out = []
    for v in mb.V:
        p = V(*v); p = e @ p
        p.y += max(0, (p.x + 1.0)) ** 2 * .05 + .15
        out.append(tuple(p + V(-1.6, 0, -SH - 5.2)))
    mb.V = out; P.solid.merge(mb)


def _debris(P, f):
    rng = random.Random(12)
    spots = [(-3.8, 0, -6.8, .9), (2.6, 0, -6.3, .6), (5.8, 0, -2.0, .8),
             (6.4, 0, 1.8, .5), (-6.0, 0, -5.6, .55), (.6, 0, -8.6, .45)]
    for i, (x, y, z, r) in enumerate(spots):          # fallen plaster + lath chunks (flat-bottomed)
        bm = rock((r, r * .6, r * .8), seed=i + 3, n=14, flat=.45)
        P.add(at(bm, (x, y + r * .2, z), (0, rng.uniform(0, 360), 0)), S('plaster', base=.5 + rng.uniform(-.08, .1), up=.3, jit=.08, seed=i))
    for i in range(14):                               # broken glass shards from the landing doors
        x, z = rng.uniform(-6, 6), rng.uniform(-9.5, -5.6); s = rng.uniform(.18, .4)
        bm = bmesh.new(); vs = [bm.verts.new((x + math.cos(a) * s * rng.uniform(.5, 1), .03, z + math.sin(a) * s * rng.uniform(.5, 1)))
                               for a in (0, 2.1, 4.2)]
        bm.faces.new(vs); bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        for fc in bm.faces:
            if fc.normal.y < 0: fc.normal_flip()
        P.add(bm, S('glass', base=.75, up=.1, jit=.05))
    for i, (x, z, r) in enumerate(((-1.2, -2.2, .7), (2.4, -1.9, .5), (-2.5, 2.0, .6))):   # plaster on the roof
        q = f((x, roof_y(x, z) + r * .15, z))
        P.add(at(rock((r, r * .6, r * .8), seed=i + 30, n=14, flat=.45), q, (0, rng.uniform(0, 360), 0)), S('plaster', base=.55, up=.3, jit=.08, seed=i))
    # a chunk of the Floor 3 slab (concrete + bent rebar) jammed on the roof edge
    slab = hull([V(-1.4, 0, -.8), V(1.5, 0, -.9), V(1.3, 0, .9), V(-1.2, 0, .8), V(-1.2, .9, -.7), V(1.2, .8, -.6), V(1.0, .7, .7), V(-1.0, .9, .6)])
    at(slab, (-2.4, CH - .35, -1.9), (10, 30, 14))
    for v in slab.verts: v.co = f(v.co)
    P.add(slab, S('concrete', base=.55, up=.25, jit=.06, seed=5))
    for k in range(3):
        _cable(P, [f((-2.0 + k * .4, CH + .3, -2.4)), f((-1.6 + k * .5, CH + 1.2, -3.0)), f((-1.0 + k * .3, CH + 1.6, -3.5))], .04, k)


def elev_car():
    P = Prop('ElevCar')
    W = Warp(); _car_box(W); _car_roof(W)
    f = W.emit(P, rot=(-14, 9, -4), loc=(-.1, -1.0), floor_y=PIT + .05)
    _sheave(P, (DENT[0] - .3, roof_y(*DENT) + .55, DENT[1]), (70, 20, 8), f)
    # slack hoist cables: three loose coils over the caved roof, one run spilling over the pit edge onto the floor
    for k in range(3):
        _cable(P, _coil(DENT[0] + k * .2, DENT[1] - k * .2, 1.9 + k * .5, 1.5, f, .12 + k * .1, seed=k), seed=k)
    a = f((CW / 2 - .4, CH + .05, -1.0))
    _cable(P, [tuple(a), (a.x + 1.0, a.y + .2, a.z - .9), (4.7, 1.2, -4.6), (4.9, .12, -5.6), (5.2, .12, -7.2), (3.8, .1, -8.4), (2.0, .1, -7.9)], seed=7)
    b = f((-CW / 2 + .4, CH + .05, 1.6))
    _cable(P, [tuple(b), (b.x - .8, b.y - .3, b.z + .6), (-4.5, -.5, 4.3), (-4.2, PIT + .2, 3.8), (-3.0, PIT + .1, 3.2)], seed=8)
    _counterweight(P); _gate_on_floor(P); _debris(P, f); _pit_fill(P)
    return P


def _pit_fill(P):
    """the plaster + brick that came down the shaft with the car, heaped in the shaft front under the car's leaning nose
    (r9: a player stepping into the shaft walked under the nose into a 3.2-high wedge, preship 'wedge'). A low core
    fills the pit; on it a mound of mixed lumps (plaster, concrete, brick clumps), loose bricks and two broken joists,
    so the top is uneven and the gap left under the nose stays under 3 (review r2: it read as one flat cream slab)"""
    rng = random.Random(21)
    pts = [V(x, PIT, z) for x in (-4.5, 4.5) for z in (-4.75, -1.4)] + [V(x, .4, z) for x in (-4.2, 4.2) for z in (-4.5, -1.7)]
    P.add(hull(pts), S('concrete', base=.4, up=.3, jit=.08, seed=21))
    mats = [lambda k: S('plaster', base=rng.uniform(.42, .66), up=.3, jit=.08, seed=k), lambda k: S('concrete', base=rng.uniform(.36, .52), up=.3, jit=.08, seed=k),
            lambda k: S('terrazzo', base=rng.uniform(.34, .5), up=.25, jit=.08, seed=k)]   # no brick lumps: they read as striped meat
    k = 0
    for gx in (-3.0, -1.0, 1.0, 3.0):                                       # 4 x 3 lumps, sizes and heights varied
        for gz in (-4.0, -3.1, -2.2):
            r = rng.uniform(.9, 1.4); x = gx + rng.uniform(-.4, .4); z = gz + rng.uniform(-.25, .25)
            top = rng.uniform(1.5, 2.7) - .15 * abs(x)
            P.add(at(rock((r, r * rng.uniform(.55, .85), r * .8), seed=80 + k, n=16, flat=.4), (x, top - r * .7, z), (rng.uniform(-15, 15), rng.uniform(0, 360), rng.uniform(-15, 15))), mats[k % 3](k))
            k += 1
    for k in range(10):                                                    # loose bricks scattered over it, tilted
        x, z = rng.uniform(-3.2, 3.2), rng.uniform(-4.3, -1.9)
        P.add(at(box((.7, .35, .35), .03), (x, 2.2 + rng.uniform(-.5, .3) - .15 * abs(x), z), (rng.uniform(-30, 30), rng.uniform(0, 180), rng.uniform(-25, 25))), S('brick', base=rng.uniform(.4, .56)))
    for (x, z, a, b) in ((-1.6, -3.4, 25, 18), (1.8, -2.6, -40, -14)):         # two broken floor joists poking out of it
        P.add(at(box((.45, .6, 4.2), .04), (x, 2.1, z), (b, a, 6)), S('oak', base=.34, up=.2, jit=.06))
        P.add(at(box((.45, .6, .5), 0), (x + .2, 2.3, z - 2.0), (b + 30, a, 10)), S('oak', base=.5))  # splintered end, lighter
    return P


def elev_preview():
    """both halves in one prop (prop_studio framing only)"""
    P = elev_shaft(); C = elev_car(); P.solid.merge(C.solid)
    for k, m in C.glow.items(): P.glow.setdefault(k, m)
    P.name = 'ElevWreck'
    return P


if __name__ == '__main__':
    pass
