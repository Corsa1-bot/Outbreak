# The bunker room's dressing (user 2026-12-15: "the room and the wires behind it are terrible made with the box on wall,
# fix the room up make it look nicer"): a switchgear wall + a cable ramp feeding the Vault Cell, a shelter side (bunks,
# lockers, stores), a comms / air-plant side, wall and ceiling fit-out, a steel portal at the stair mouth.
# Everything is modelled in place in the bunker's own frame (ls_bunker: x -14..14, z ZE..ZE+32, floor FLOOR), so every
# prop goes down at HEAD like BunkerRoom. Dressing stays within 2.7 of the walls (zombie lanes round the vault).
# Text = SurfaceGuis in Build/BunkerDress. Export: KIT=bunkerdress in remodel_export.py.
from ls_bunker import *
from ls_bunker import _fan
import random
import ls_bunker_detail as det                       # the detailed small props, cloth and wear (user 2026-12-19)

F, C = FLOOR, FLOOR + ROOM_H
X, Z0R, Z1R = ROOM_W / 2, ZE, ZE + ROOM_D
BEAMS = [Z0R + 3.2 + k * (ROOM_D - 6.4) / 4 for k in range(5)]
ST = lambda b=.5, s=0: S('steel', base=b, up=.1, jit=.03, seed=s)
GRN = lambda b=.5, s=0: S('teal', base=b, up=.1, jit=.03, seed=s)
CR = lambda b=.6, s=0: S('cream', base=b, up=.1, jit=.03, seed=s)
YE = lambda b=.5: S('yellow', base=b, up=.08, jit=.02)
RB = lambda b=.45: S('rubber', base=b, up=.12, jit=0)
RE = lambda b=.5: S('red', base=b, up=.1, jit=.02)
BL = lambda b=.5: S('blue', base=b, up=.1, jit=.02)
WD = lambda b=.5, s=0: S('wood', base=b, up=.1, jit=.05, seed=s)
CN = lambda b=.5, s=0: S('concrete', base=b, up=.1, jit=.03, seed=s)
OLV = det.OLV
BRS = lambda b=.6: S('yellow', base=b * .75, up=.15, jit=0)


class At:
    """a Prop seen from a wall spot: items are built facing -Z with their back on z 0 and their feet on y 0"""
    def __init__(self, P, x, y, z, yaw=0): self.P, self.o, self.yaw = P, (x, y, z), yaw
    def _t(self, bm): at(bm, (0, 0, 0), (0, self.yaw, 0)); return at(bm, self.o)
    def add(self, bm, sh, smooth=False): self.P.add(self._t(bm), sh, smooth)
    def gadd(self, bm, key): self.P.gadd(self._t(bm), key)
    def b(self, size, pos, sh, bev=.03, rot=(0, 0, 0)): self.add(at(box(size, bev if min(size) > .12 else 0), pos, rot), sh)
    def c(self, r, h, pos, sh, n=10, rot=(0, 0, 0)): self.add(at(cyl(r, h, n), pos, rot), sh, n > 7)
    def t(self, pts, r, sh, n=6, cap=True): self.add(tube([V(*p) for p in pts], r, n, cap, cap), sh, True)
    def q(self, w, h, x, y, z, sh): self.add(quad(w, h, 'z', z, x, y), sh)


def left(P, z): return At(P, -X, F, z, -90)      # local +x runs to +z
def right(P, z): return At(P, X, F, z, 90)       # local +x runs to -z
def back(P, x): return At(P, x, F, Z1R, 0)
FWD = (-90, 0, 0)                                # a cylinder turned to point out of the wall


def dial(a, x, y, z, r, ang, face=.86):
    a.c(r, .14, (x, y, z), ST(.35), 12, FWD); a.c(r * .84, .02, (x, y, z - .14), CR(face), 12, FWD)
    t = math.radians(ang)
    a.b((r * .09, r * .7, .02), (x + math.sin(t) * r * .28, y + math.cos(t) * r * .28, z - .175), RE(.45), 0, (0, 0, -ang))


def wheel(a, x, y, z, r=.4):
    a.add(at(ring_tube(V(0, 0, 0), r, .055, 12, 5, 'Z'), (x, y, z)), RE(.5), True)
    for k in range(3): a.b((2 * r, .07, .05), (x, y, z), RE(.5), 0, (0, 0, k * 60))
    a.c(.1, .4, (x, y, z + .3), ST(.4), 6, FWD)


def lamp(a, x, y, z, key='amber', r=.08): a.gadd(at(cyl(r, .06, 8), (x, y, z), FWD), key)


# ------------------------------------------------------------------ back wall: the switchgear line
CAB_W, CAB_H, CAB_D, PL_H = 2.5, 7.0, 1.5, .4
CAB_X = [-5.2, -2.6, 0, 2.6, 5.2]


def cabinet(a, x, kind, seed=0):
    y0, f = PL_H, -CAB_D
    a.b((CAB_W - .06, CAB_H, CAB_D), (x, y0 + CAB_H / 2, -CAB_D / 2), ST(.52, seed), .06)
    a.b((CAB_W + .02, .16, CAB_D + .1), (x, y0 + CAB_H + .06, -CAB_D / 2 - .03), ST(.36), .03)
    for e in (-1, 1):                                                       # frame stiles, corner bolts, the maker's plate, worn paint
        a.b((.09, CAB_H - .1, .06), (x + e * (CAB_W / 2 - .07), y0 + CAB_H / 2, f - .03), ST(.44, seed), .015)
        det.bolts(a, [(x + e * (CAB_W / 2 - .07), y0 + y, f - .06) for y in (.25, 2.3, 4.6, 6.8)])
        a.t([(x + e * .5, y0 + CAB_H + .14, -.3), (x + e * .5, y0 + CAB_H + .34, -.3), (x + e * .5, y0 + CAB_H + .34, -.75), (x + e * .5, y0 + CAB_H + .14, -.75)], .05, ST(.7), 7)
    det.chips(a, CAB_W - .2, CAB_H - .2, x, y0 + CAB_H / 2, f - .101, seed * 3 + 1, 16, size=.12)
    for k in range(3): det.run(a, x - .9 + k * .85, y0 + (1.0, 6.7, 2.15)[k], f - .101, (.6, .9, 1.1)[k], .09, seed * 5 + k)
    if kind == 'main':                                                      # the main switch
        a.b((CAB_W - .3, CAB_H - .4, .08), (x, y0 + CAB_H / 2, f - .04), CR(.5), .03)
        a.b((1.7, 2.7, .16), (x, y0 + 3.0, f - .14), ST(.3), .04)           # the blade board
        for sx in (-.5, 0, .5):
            for y in (4.05, 1.95): a.b((.22, .36, .3), (x + sx, y0 + y, f - .3), BRS(.8), .02)
            a.b((.1, 2.15, .12), (x + sx, y0 + 3.0, f - .44), BRS(.95), 0)
        a.b((1.5, .18, .2), (x, y0 + 3.55, f - .6), RB(.5), .03)            # the yoke + handle
        a.t([(x, y0 + 3.55, f - .62), (x, y0 + 3.75, f - 1.0)], .07, ST(.6))
        a.t([(x - .42, y0 + 3.75, f - 1.0), (x + .42, y0 + 3.75, f - 1.0)], .11, RE(.6), 8)
        dial(a, x - .55, y0 + 5.75, f - .08, .42, -40); dial(a, x + .55, y0 + 5.75, f - .08, .42, 25)
        for k in range(3):
            a.c(.12, .1, (x - .6 + k * .6, y0 + 4.85, f - .08), ST(.3), 8, FWD); lamp(a, x - .6 + k * .6, y0 + 4.85, f - .16)
        return
    # a framed door with hinges, a bar handle and louvres at the foot
    a.b((CAB_W - .34, CAB_H - .36, .1), (x, y0 + CAB_H / 2, f - .05), ST(.6, seed + 1), .04)
    for y in (1.1, 3.5, 5.9): a.c(.07, .4, (x - CAB_W / 2 + .13, y0 + y, f - .08), ST(.34), 6)
    a.t([(x + .88, y0 + 2.2, f - .1), (x + .88, y0 + 2.2, f - .26), (x + .88, y0 + 3.0, f - .26), (x + .88, y0 + 3.0, f - .1)], .05, ST(.75))
    a.b((1.7, 1.5, .03), (x - .1, y0 + 1.2, f - .105), ST(.3), 0)
    for k in range(6): a.b((1.5, .13, .05), (x - .1, y0 + .65 + k * .22, f - .14), ST(.56), 0, (34, 0, 0))
    for e in (-1, 1): a.b((.07, 1.5, .07), (x - .1 + e * .82, y0 + 1.2, f - .13), ST(.42), 0); a.b((1.7, .07, .07), (x - .1, y0 + 1.2 + e * .74, f - .13), ST(.42), 0)
    det.bolts(a, [(x - .1 + e * .82, y0 + 1.2 + g * .74, f - .165) for e in (-1, 1) for g in (-1, 1)], None, .035)
    a.c(.075, .06, (x + .88, y0 + 2.0, f - .1), BRS(.8), 10, FWD); a.b((.02, .06, .01), (x + .88, y0 + 2.0, f - .165), RB(.1), 0)
    if kind == 'meters':
        a.b((2.0, 2.5, .08), (x - .02, y0 + 5.3, f - .12), CR(.5), .02)
        for i in range(2):
            for j in range(2): dial(a, x - .5 + i, y0 + 5.85 - j * 1.1, f - .15, .38, (-50, 15, -10, 48)[i * 2 + j])
        for k in range(3): a.c(.13, .16, (x - .6 + k * .5, y0 + 3.5, f - .1), RB(.55) if k else RE(.6), 8, FWD)
    elif kind == 'breakers':
        a.b((1.9, 3.1, .1), (x - .05, y0 + 4.9, f - .12), ST(.28), .02)
        for r in range(3):
            for k in range(4):
                u, w = x - .72 + k * .45, y0 + 5.85 - r * .95
                a.b((.36, .72, .14), (u, w, f - .2), CR(.66, r * 4 + k), .02)
                a.b((.14, .26, .16), (u, w + (.13 if (r + k) % 4 else -.13), f - .32), RB(.4), 0)
    else:                                                                   # relays behind an open frame
        a.b((1.9, 2.9, .1), (x - .05, y0 + 5.0, f - .1), RB(.35), .02)
        for r in range(4):
            a.b((1.7, .06, .12), (x - .05, y0 + 3.85 + r * .72, f - .18), ST(.55), 0)
            for k in range(4):
                a.b((.3, .42, .14), (x - .68 + k * .42, y0 + 4.1 + r * .72, f - .2), BRS(.7) if (r * 3 + k) % 5 == 0 else ST(.68, r + k), .02)
        for s in (-1, 1):
            a.b((.1, 3.1, .2), (x - .05 + s * .98, y0 + 5.0, f - .16), ST(.4), 0); a.b((2.06, .1, .2), (x - .05, y0 + 5.0 + s * 1.5, f - .16), ST(.4), 0)


def dress_switchgear():
    P = Prop('BunkerDressPower'); a = back(P, 0)
    a.b((13.4, PL_H, CAB_D + .5), (0, PL_H / 2, -CAB_D / 2 - .1), CN(.5), .06)
    for i, (x, k) in enumerate(zip(CAB_X, ('breakers', 'meters', 'main', 'relays', 'breakers'))): cabinet(a, x, k, i)
    for k in range(11): a.q(.6, .2, -6.1 + k * 1.22, .2, -CAB_D - .362, YE(.6))                 # hazard blocks on the plinth
    ty = 10.4                                                                                  # risers into a ladder tray
    for x in CAB_X:
        if abs(x) < 1: continue
        for d in (-.55, 0, .55):
            a.t([(x + d, PL_H + CAB_H, -.75), (x + d, ty + .05, -.75)], .13, RB(.58 if d == 0 else .5), 8, False)
            a.c(.2, .22, (x + d, PL_H + CAB_H + .1, -.75), BRS(.6), 8)
    for s in (-1, 1): a.b((24, .2, .08), (0, ty, -.75 + s * .42), ST(.62), 0)
    for k in range(25): a.b((.1, .07, .84), (-12 + k, ty - .04, -.75), ST(.5), 0)
    for z, r, b in ((-.98, .11, .42), (-.72, .14, .55), (-.46, .1, .48)): a.t([(-12, ty + .12, z), (12, ty + .12, z)], r, RB(b), 6)
    for x in (-11, -6.6, 6.6, 11): a.t([(x, ty, -1.17), (x, ROOM_H, -1.17)], .045, ST(.5), 5, False)
    return P


def tank(a, x, r=1.15, h=6.4):
    z = -r - .35
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2; a.b((.18, 1.0, .18), (x + math.cos(t) * r * .8, .5, z + math.sin(t) * r * .8), ST(.4), 0)
    a.add(at(lathe([(0, .75), (r * .6, .82), (r * .93, 1.1), (r, 1.5), (r, h - .75), (r * .93, h - .35), (r * .6, h - .07), (0, h)], 16), (x, 0, z)), GRN(.62), True)
    for y in (1.9, h * .52, h - 1.15): a.add(at(lathe([(r, 0), (r + .06, .03), (r + .06, .21), (r, .24)], 16), (x, y, z)), ST(.5), True)
    a.add(at(lathe([(r - .01, 0), (r + .02, .01), (r + .02, .49), (r - .01, .5)], 16), (x, h * .62, z)), YE(.6), True)
    dial(a, x, h - 1.55, z - r + .02, .34, 35)
    for yy in (1.9, h * .52, h - 1.15):                                     # strap lugs + bolts, rust weeping under them
        a.b((.34, .34, .16), (x + .42, yy + .12, z - r * .93 - .02), ST(.42), .02); det.bolts(a, [(x + .42, yy + .12, z - r * .93 - .1)])
        det.run(a, x + .42, yy - .06, z - r * .945, .75, .16, int(yy * 9 + x))
    for k in range(10):                                                     # the manhole flange's bolt circle
        t = k * math.tau / 10; a.c(.045, .07, (x + math.cos(t) * .4, h - .06, z + math.sin(t) * .4), ST(.72), 6)
    a.c(.5, .06, (x, h - .1, z), ST(.5), 18)
    a.t([(x, h - .05, z), (x, h + .5, z), (x, h + 1.0, z + .35), (x, 10.3, z + .35)], .16, ST(.66), 8, False); a.c(.28, .16, (x, h + .05, z), ST(.42), 8)
    a.t([(x, .95, z - .3), (x, .62, z - r - .02), (x, .62, z - r - .12)], .12, ST(.6), 8); wheel(a, x, .62, z - r - .2, .34)


def dress_coolant():
    """left of the switchgear: two coolant tanks; right: the battery rack"""
    P = Prop('BunkerDressCoolant'); a = back(P, 0)
    for x in (-12.4, -9.5): tank(a, x)
    a.b((5.7, .22, 2.9), (-10.95, .11, -1.45), CN(.46), .04)
    x0, w = 10.5, 5.6                                                       # three tiers of cells, red / black caps, links
    for x in (x0 - w / 2, x0, x0 + w / 2):
        for z in (-.15, -1.75): a.b((.18, 6.1, .18), (x, 3.05, z), ST(.42), 0)
    for t, y in enumerate((.7, 2.75, 4.8)):
        a.b((w + .1, .14, 1.8), (x0, y, -.95), ST(.56), 0); a.b((w + .1, .3, .08), (x0, y + .12, -1.86), YE(.55) if t == 1 else ST(.46), 0)
        for k in range(5):
            u = x0 - w / 2 + .62 + k * 1.09
            a.b((.9, 1.15, 1.35), (u, y + .65, -.95), GRN(.56, k) if t == 1 else CR(.5, k + t), .05); a.b((.96, .2, 1.41), (u, y + 1.28, -.95), RB(.5), .03)
            for s, sh in ((-1, RE(.6)), (1, RB(.35))): a.c(.1, .18, (u + s * .25, y + 1.38, -1.3), sh, 6)
            for j in range(3): a.c(.075, .06, (u - .26 + j * .26, y + 1.38, -.75), YE(.6) if t != 1 else RE(.5), 8)      # filler caps
            for e in (-1, 1): a.b((.05, .95, 1.1), (u + e * .455, y + .6, -.95), RB(.35), 0)
            a.b((.6, .42, .015), (u, y + .78, -1.632), CR(.82), 0); a.b((.5, .07, .02), (u, y + .88, -1.634), RE(.5), 0); a.b((.36, .03, .02), (u - .05, y + .72, -1.634), RB(.4), 0)
            det.chips(a, .86, 1.0, u, y + .62, -1.626, k + t * 7, 4, det.DIRT(.3), True, .08)
            a.c(.17, .03, (u - .25, y + 1.37, -1.3), S('cream', base=.95, up=0, jit=.1), 7)                              # acid crust
            if k < 4: a.t([(u + .25, y + 1.5, -1.3), (u + .55, y + 1.62, -1.3), (u + .84, y + 1.5, -1.3)], .05, RB(.5), 5, False)
    a.t([(x0 - w / 2 + .3, 6.2, -1.3), (x0 - w / 2 - .4, 6.7, -1.0), (x0 - w / 2 - .4, 10.4, -.75)], .12, RB(.55), 6, False)
    return P


# ------------------------------------------------------------------ the floor cable ramp from the switchgear to the vault
def dress_cables():
    P = Prop('BunkerDressCables'); cx, w = .35, 2.7; z0, z1 = 49.4, Z1R - CAB_D - .55; L = z1 - z0; m = (z0 + z1) / 2
    def bx(size, loc, sh, bev=0.0, rot=(0, 0, 0)): P.add(at(box(size, bev), (cx + loc[0], F + loc[1], loc[2]), rot), sh)
    bx((w, .05, L), (0, .025, m), ST(.3))
    for s in (-1, 1):                                                       # sloped kerbs with yellow dashes
        P.add(prism_z([(cx + s * (w / 2 + u), F + y) for u, y in ((-.06, 0), (.4, 0), (.08, .3), (-.06, .3))], z0, z1), ST(.56))
        for k in range(int(L / 1.1)): P.add(quad(.13, .55, 'y', F + .312, cx + s * (w / 2 + .01), z0 + .6 + k * 1.1), YE(.62))
    for x, r, sh in ((-.9, .17, RB(.5)), (-.46, .2, RB(.62)), (0, .17, RE(.42)), (.44, .2, RB(.5)), (.9, .17, YE(.42))):
        P.add(tube([V(cx + x, F + .05 + r, z0 - .1), V(cx + x, F + .05 + r, m), V(cx + x, F + .05 + r, z1 + .2)], r, 8, False, False), sh, True)
    n = 4                                                                   # chequer-plate lids, the cables bare between them
    for k in range(n):
        zc = z0 + (k + .5) * L / n; d = L / n - 1.1
        bx((w - .1, .07, d), (0, .5, zc), ST(.5))
        for i in range(4):
            for j in range(3): bx((.36, .02, .08), ((i - 1.5) * .58, .545, zc + (j - 1) * .48), ST(.72), 0, (0, 35 if (i + j) % 2 else -35, 0))
        for s in (-1, 1):
            bx((w - .05, .1, .1), (0, .51, zc + s * d / 2), YE(.55))
            for e in (-1, 1): bx((.12, .46, .12), (s * (w / 2 - .12), .25, zc + e * (d / 2 - .2)), ST(.4))
    # the coupling block against the vault's back: the cables turn up into bolted glands
    bx((3.3, 2.5, .9), (0, 1.25, z0 - .65), ST(.46), .08); bx((3.5, .16, 1.1), (0, 2.55, z0 - .65), ST(.34), .03); bx((2.9, 1.5, .08), (0, 1.6, z0 - .17), CR(.5), .02)
    for x in (-.95, -.32, .32, .95):
        P.add(at(cyl(.24, .2, 10), (cx + x, F + 1.9, z0 - .14), (90, 0, 0)), BRS(.8), True)
        P.add(tube([V(cx + x, F + 1.9, z0), V(cx + x, F + 1.85, z0 + .25), V(cx + x, F + 1.5, z0 + .42), V(cx + x * .96, F + .6, z0 + .46), V(cx + x * .94, F + .28, z0 + .75)], .15, 8, False, True), RB(.55) if abs(x) > .5 else RE(.42), True)
    for s in (-1, 1): P.gadd(at(cyl(.09, .06, 8), (cx + s * 1.25, F + 2.2, z0 - .13), (90, 0, 0)), 'amber')
    return P


# ------------------------------------------------------------------ left: the shelter side
def bunk(a, x):
    L, D = 6.6, 2.5
    for s in (-1, 1):
        for z in (-.12, -D + .05): a.t([(x + s * L / 2, 0, z), (x + s * L / 2, 6.4, z)], .09, ST(.6), 6)
        for y in (1.5, 4.4, 6.2): a.t([(x + s * L / 2, y, -.12), (x + s * L / 2, y, -D + .05)], .06, ST(.55), 5)
    for k, y in enumerate((1.5, 4.4)):
        a.b((L, .14, D - .1), (x, y, -D / 2), ST(.45), 0)
        a.b((L - .3, .5, D - .3), (x, y + .32, -D / 2), CR(.66, k), .14)
        for yy in (.12, .52): a.t([(x - L / 2 + .25, y + yy, -D + .16), (x + L / 2 - .25, y + yy, -D + .16)], .025, CR(.45), 5)      # piping
        for j in range(9): a.b((.05, .05, D - .1), (x - L / 2 + .5 + j * .7, y - .09, -D / 2), ST(.6), 0)                           # slats
        for e in (-1, 1): det.bolts(a, [(x + e * (L / 2 - .12), y, -D + .04)])
        rng = random.Random(k + int(abs(x)))
        for j in range(7):                                                  # folds lying across the blanket and over its edge
            u = x - .95 + j * .62 + rng.uniform(-.1, .1); w2 = rng.uniform(.035, .07)
            a.t([(u, y + .645, -.25), (u + rng.uniform(-.18, .18), y + .66, -D * .55), (u + rng.uniform(-.1, .1), y + .63, -D + .16), (u + .03, y + .3, -D + .05), (u, y + .17, -D + .06)], w2, GRN(.56) if k else BL(.5), 6)
        a.b((4.0, .5, D - .16), (x + .9, y + .39, -D / 2), GRN(.5) if k else BL(.42), .06)                # blanket, tucked
        a.b((.6, .52, D - .14), (x - 1.3, y + .4, -D / 2), CR(.82), .06)                                  # its turned sheet
        a.b((1.1, .36, 1.6), (x - L / 2 + .85, y + .72, -D / 2), CR(.9), .14, (0, 6 - 11 * k, 0))
    a.t([(x - L / 2, 5.3, -D + .05), (x + L / 2 - 1.25, 5.3, -D + .05)], .05, ST(.6), 5)
    for k in range(5): a.t([(x + L / 2 - 1.25, .9 + k * .85, -D - .02), (x + L / 2 - .05, .9 + k * .85, -D - .02)], .045, ST(.66), 5)
    a.t([(x + L / 2 - 1.25, 0, -D - .02), (x + L / 2 - 1.25, 5.3, -D - .02)], .055, ST(.66), 5)
    s = det.Sub(a, x - 1.6, 0, -D + .8, 0); rng = random.Random(5)            # planked foot locker, steel corners, hasp + padlock
    s.b((2.2, .72, 1.3), (0, .4, 0), OLV(.5), .03); s.b((2.26, .24, 1.36), (0, .88, 0), OLV(.6), .05); s.b((2.28, .03, 1.38), (0, .765, 0), RB(.2), 0)
    for e in (-1, 1):
        for yy in (.12, .68): s.b((.3, .2, .03), (e * .97, yy, -.66), ST(.45), 0); det.nails(s, [(e * .9, yy, -.675), (e * 1.04, yy, -.675)], .03)
        s.b((.14, .5, .04), (e * .5, .7, -.665), ST(.5), 0)
    s.b((.3, .34, .05), (0, .74, -.69), BRS(.7), .01); s.b((.18, .16, .09), (0, .5, -.71), BRS(.9), .02); s.t([(-.055, .57, -.71), (-.055, .68, -.71), (.055, .68, -.71), (.055, .57, -.71)], .016, ST(.8), 5)
    det.chips(s, 2.1, .68, 0, .4, -.65, 8, 9, size=.1); det.lantern(s, -.7, 1.0, .1); det.papers(s, .4, 1.0, 0, 3, 2, .25)


def locker_row(a, x, n=4, w=1.35):
    a.b((n * w + .1, .3, 1.5), (x, .15, -.75), ST(.34), 0)
    for k in range(n):
        u = x - n * w / 2 + (k + .5) * w
        a.b((w - .03, 6.1, 1.5), (u, 3.35, -.75), GRN(.5, k), .03); a.b((w - .16, 5.8, .07), (u, 3.35, -1.53), GRN(.6, k), 0)
        for j in range(4):
            for y in (5.75, 1.3): a.b((w - .6, .07, .05), (u, y - j * .2, -1.585), GRN(.34), 0)
        a.b((.2, .7, .03), (u + w / 2 - .25, 3.3, -1.575), ST(.4), 0); a.b((.07, .42, .07), (u + w / 2 - .25, 3.3, -1.65), ST(.8), .015)
        a.b((.5, .24, .015), (u, 4.75, -1.572), CR(.85), 0); a.b((.56, .3, .01), (u, 4.75, -1.567), ST(.6), 0)
        a.b((w - .34, 5.3, .018), (u, 3.35, -1.572), GRN(.52, k), 0)                                                   # the pressed inner panel
        for yy in (.75, 3.35, 5.95): a.c(.045, .34, (u - w / 2 + .05, yy - .17, -1.56), ST(.5), 7)                      # hinge knuckles
        if k != 1: a.b((.17, .15, .08), (u + w / 2 - .25, 2.86, -1.64), BRS(.85), .02); a.t([(u + w / 2 - .3, 2.93, -1.64), (u + w / 2 - .3, 3.04, -1.64), (u + w / 2 - .2, 3.04, -1.64), (u + w / 2 - .2, 2.93, -1.64)], .015, ST(.8), 5)
        det.chips(a, w - .2, 5.7, u, 3.35, -1.584, k * 4 + 2, 12, size=.12); det.run(a, u - .3 + .2 * k, 5.0 - k * .3, -1.584, .8, .07, k)
    a.b((n * w + .06, .1, 1.6), (x, 6.45, -.76), ST(.4), 0)
    det.carton(a, x - 1.6, 6.5, -.8, 1.5, .85, 1.1, 6, 3); det.carton(a, x - .1, 6.5, -.75, 1.1, .7, 1.0, -9, 4, True); det.ammo(a, x + 1.3, 6.5, -.8, 78, 2); det.ammo(a, x + 2.1, 6.5, -.75, 8, 5)


crate, barrel, pallet = det.crate, det.barrel, det.pallet


def stores(a, x):
    W, D = 5.4, 1.9
    for s in (-1, 0, 1):
        for z in (-.1, -D + .1): a.b((.14, 6.2, .14), (x + s * W / 2, 3.1, z), ST(.46), 0)
    for y in (.45, 2.35, 4.25, 6.1): a.b((W + .1, .1, D), (x, y, -D / 2), ST(.58), 0); a.b((W + .1, .2, .06), (x, y - .03, -D - .01), ST(.44), 0)
    for sx in (-1, 0, 1):                                                   # punched uprights, gusset plates, shelf bolts
        for z in (-D + .1,):
            for k in range(14): a.c(.026, .012, (x + sx * W / 2, .5 + k * .42, z - .07), RB(.15), 6, FWD)
            det.bolts(a, [(x + sx * (W / 2 - (.12 if sx else 0)), y - .03, -D - .04) for y in (.45, 2.35, 4.25, 6.1)], None, .04)
    for y in (.45, 2.35, 4.25):
        for e in (-1, 1): a.t([(x + e * W / 2, y + .1, -.1), (x, y + 1.7, -.1)], .03, ST(.4), 5)                      # back bracing
    rng = random.Random(11); cols = (RE(.5), CR(.5), GRN(.6), YE(.55), BL(.55))
    for k in range(11):                                                     # tins two deep, some stacked, one tipped over
        u = x - W / 2 + .34 + k * .47
        if k in (4, 9): continue
        for zz in (-1.45, -.92): det.tin(a, u + rng.uniform(-.03, .03), .5, zz, .2, rng.choice((.5, .5, .62)), cols[(k // 2) % 5], rng.uniform(0, 360), k)
        if k % 3 == 0: det.tin(a, u, 1.01, -1.4, .2, .5, cols[(k // 2 + 1) % 5], k * 40, k)
    det.tin(det.Sub(a, x - .48, .71, -1.5, 25, 0, 90), 0, 0, 0, .2, .5, cols[0])
    for k in range(4): det.jerry(a, x - W / 2 + .68 + k * 1.14, 2.4, -1.05, 4 - 3 * k, k, (OLV(.5), OLV(.58), BL(.45), OLV(.46))[k])
    for k in range(3): det.bottle(a, x + W / 2 - .5 + .0 * k, 2.4, -.5 - k * .42, k)
    det.carton(a, x - 1.95, 4.3, -.95, 1.25, 1.0, 1.35, 2, 1); det.carton(a, x - .62, 4.3, -1.0, 1.05, .72, 1.2, -5, 2); det.carton(a, x - .62, 5.04, -.9, .9, .5, .9, 12, 6)
    det.medkit(a, x + .75, 4.3, -1.05, -6); det.ammo(a, x + 1.72, 4.3, -1.0, 4, 1); det.ammo(a, x + 2.4, 4.3, -1.0, -5, 3)
    crate(a, x - 1.3, 6.15, -.95, 1.9, .95, 1.5, 3, 4); det.rope_coil(a, x + .6, 6.15, -.95, .42, 4); det.lantern(a, x + 1.5, 6.15, -1.1); det.toolbox(a, x + 2.1, 6.15, -.6, 80)


def dress_shelter():
    P = Prop('BunkerDressShelter')
    bunk(left(P, 36.75), 0); locker_row(left(P, 43.1), 0)
    return P


def dress_stores():
    P = Prop('BunkerDressStores'); stores(left(P, 49.5), 0)
    a = left(P, 54.9); pallet(a, 0); barrel(a, -1.0, -1.1, BL(.5), .3, 1); barrel(a, 1.0, -1.1, BL(.46), .3, 2); det.rope_coil(a, -1.0, 3.22, -1.1, .5, 3, RB(.5))
    return P


# ------------------------------------------------------------------ right: comms + air plant
def dress_comms():
    P = Prop('BunkerDressComms'); a = right(P, 38.2); W = 6.8
    a.b((W, .16, 2.5), (0, 2.85, -1.25), S('laminate', base=.5, up=.1, jit=.03), .04); a.b((W + .06, .12, .1), (0, 2.85, -2.5), ST(.7), 0)
    for s in (-1, 1):
        u = s * (W / 2 - .95); a.b((1.7, 2.75, 2.2), (u, 1.38, -1.15), GRN(.5), .04)
        for k in range(3): a.b((1.5, .8, .06), (u, .5 + k * .88, -2.28), GRN(.6, k), 0); a.b((.5, .08, .1), (u, .62 + k * .88, -2.33), ST(.8), 0)
    a.b((W - 3.4, 1.9, .08), (0, 1.8, -.2), ST(.4), 0)
    for i, (x, w, h) in enumerate(((-2.25, 2.0, 2.3), (0, 2.2, 2.7), (2.2, 1.9, 2.0))):                   # radio sets
        y = 2.93
        a.b((w, h, 1.2), (x, y + h / 2, -.75), ST(.4, i), .05); a.b((w - .16, h - .16, .06), (x, y + h / 2, -1.37), RB(.6) if i == 1 else ST(.56), 0)
        for s in (-1, 1):
            u = x + s * (w / 2 - .06); a.t([(u, y + h * .3, -1.38), (u, y + h * .3, -1.56), (u, y + h * .7, -1.56), (u, y + h * .7, -1.38)], .035, ST(.75), 5)
        if i == 1:
            a.b((1.24, .56, .05), (x, 5.05, -1.4), ST(.25), 0); a.gadd(at(box((1.1, .42, .03), 0), (x, 5.05, -1.435)), 'display')
            for u in (-.5, .45): a.c(.34, .14, (x + u, 4.2, -1.4), RB(.35), 12, FWD); a.c(.1, .06, (x + u, 4.2, -1.54), ST(.8), 8, FWD)
            for k in range(5): a.c(.07, .12, (x - .7 + k * .35, 3.45, -1.4), CR(.8) if k % 2 else RE(.6), 6, FWD)
        else:
            for u, g in ((-.45, 30 - 70 * (i > 0)), (.42, -35)): dial(a, x + u, y + h - .62, -1.38, .34, g)
            for k in range(6): a.b((.09, .24, .12), (x - .7 + k * .28, 3.5, -1.44), CR(.8) if (k + i) % 3 else RE(.6), 0)
            lamp(a, x + w / 2 - .3, 4.0, -1.4)
    a.c(.3, .08, (.9, 2.93, -2.0), RB(.4), 10); a.t([(.9, 2.95, -2.0), (.9, 3.3, -2.0), (.75, 3.85, -2.1)], .04, ST(.7), 5); a.c(.16, .28, (.75, 3.8, -2.1), ST(.4), 8, (20, 0, 0))   # desk mic
    a.b((1.1, .03, .8), (-.75, 2.96, -1.95), CR(.9), 0, (0, 12, 0)); a.b((.9, .12, 1.1), (-1.95, 3.0, -1.95), RE(.36), .02, (0, -8, 0))
    a.c(.65, .1, (.3, .02, -2.6), ST(.4), 8); a.c(.1, 1.5, (.3, .1, -2.6), ST(.6), 8); a.c(.72, .24, (.3, 1.55, -2.6), RE(.36), 12)      # stool
    det.mug(a, -1.35, 2.93, -2.2, CR(.85), 40); det.papers(a, -.7, 2.96, -1.95, 4, 3, .22); det.papers(a, 2.1, 2.94, -2.0, 5, 7, .25)
    for k, (w, sh) in enumerate(((.95, BL(.4)), (.88, RE(.4)), (.98, GRN(.45)))): s = det.Sub(a, 3.0, 2.93 + k * .13, -1.9, 12 * k - 8); s.b((w * .7, .12, w), (0, .06, 0), sh, .015); s.b((w * .66, .08, w - .04), (.03, .06, 0), CR(.85), 0)     # log books
    s = det.Sub(a, .05, 2.93, -2.1, 25)                                       # headphones, laid down
    s.t([(-.24, .08, 0), (-.28, .1, .2), (0, .12, .42), (.28, .1, .2), (.24, .08, 0)], .03, ST(.5), 6)
    for e in (-1, 1): s.c(.14, .1, (e * .25, .02, -.05), RB(.4), 12); s.c(.1, .04, (e * .25, .12, -.05), ST(.6), 12)
    a.t([(.3, 2.98, -2.05), (.6, 2.96, -2.3), (1.1, 2.95, -2.1), (1.3, 3.1, -1.4)], .022, RB(.35), 5)
    for k in range(4): a.t([(-2.4 + k * 1.5, 3.4, -.16), (-2.1 + k * 1.5, 2.3 - .2 * (k % 2), -.12), (-1.4 + k * 1.4, 1.6, -.14), (-.8 + k * .5, .1, -.14)], .035, RB(.4 + .05 * k), 5)                      # leads behind the sets
    for i, (x, w, h) in enumerate(((-2.25, 2.0, 2.3), (0, 2.2, 2.7), (2.2, 1.9, 2.0))):                   # rack screws, vents on top, worn corners
        det.bolts(a, [(x + e * (w / 2 - .16), 2.93 + yy, -1.4) for e in (-1, 1) for yy in (.18, h - .18)], None, .035)
        for k in range(6): a.b((w * .6, .02, .05), (x, 2.94 + h, -1.1 + k * .12), RB(.15), 0)
        det.chips(a, w - .1, h - .1, x, 2.93 + h / 2, -1.401, i + 30, 8, ST(.72), True, .07)
    for s_ in (-1, 1):
        u = s_ * (W / 2 - .95); det.chips(a, 1.6, 2.6, u, 1.38, -2.311, 50 + s_, 9, size=.1)
        for k in range(3): a.b((.5, .2, .012), (u, .34 + k * .88, -2.312), CR(.8), 0)
    b = right(P, 32.6)                                                      # filing cabinets at the portal end
    for k in range(2):
        x = -.9 + k * 1.75; b.b((1.65, 4.6, 2.1), (x, 2.3, -1.05), ST(.5, k), .04)
        for j in range(4): b.b((1.48, 1.0, .07), (x, .62 + j * 1.1, -2.13), ST(.62, j), 0); b.b((.5, .09, .12), (x, .8 + j * 1.1, -2.2), ST(.82), 0); b.q(.4, .2, x, .5 + j * 1.1, -2.175, CR(.85))
        det.chips(b, 1.5, 4.4, x, 2.35, -2.167, 60 + k, 11, size=.1)
    det.toolbox(b, .85, 4.6, -1.05, 7); det.papers(b, -.9, 5.23, -1.0, 2, 4, .2)
    return P


def flange(P, c, r, up=False): P.add(at(cyl(r, .16, 12, 0, None, -.08), c, (0, 0, 0) if up else (90, 0, 0)), ST(.42), True)


def dress_air():
    P = Prop('BunkerDressAir'); a = right(P, 45.9)
    # the air-filter plant: a ribbed housing, two filter drums with clamps, a fan behind its guard
    a.b((6.6, .35, 2.6), (0, .17, -1.3), CN(.48), .05)
    a.b((6.2, 3.6, 2.2), (0, 2.15, -1.15), GRN(.56), .08)
    for k in range(5): a.b((.14, 3.4, .14), (-2.95 + k * 1.475, 2.15, -2.3), GRN(.42), 0)
    for x in (-2.21, -.74):
        a.c(.6, .4, (x, 2.5, -2.2), ST(.56), 14, FWD); a.c(.48, .05, (x, 2.5, -2.6), CR(.6), 14, FWD); a.c(.14, .12, (x, 2.5, -2.64), ST(.8), 8, FWD)
        for k in range(4):
            t = k * math.pi / 2 + .78; a.b((.14, .28, .2), (x + math.cos(t) * .6, 2.5 + math.sin(t) * .6, -2.48), BRS(.8), 0, (0, 0, math.degrees(t) - 90))
        a.q(.8, .3, x, 1.35, -2.262, CR(.8))
    a.c(.95, .12, (1.45, 2.1, -2.2), ST(.36), 16, FWD); a.c(.82, .04, (1.45, 2.1, -2.32), RB(.3), 16, FWD)
    det.bolts(a, [(-2.95 + k * 1.475, yy, -2.37) for k in range(5) for yy in (.6, 2.0, 3.7)])
    det.chips(a, 6.0, 3.5, 0, 2.15, -2.251, 77, 22, size=.13)
    for k in range(5): det.run(a, -2.8 + k * 1.3, 3.4 - .5 * (k % 2), -2.253, .9, .1, 70 + k)
    for x in (-2.21, -.74):
        for q in (.42, .5): a.add(at(ring_tube(V(0, 0, 0), q, .02, 18, 4, 'Z'), (x, 2.5, -2.655)), ST(.5), True)
    a.t([(-2.95, .9, -2.36), (-3.2, .9, -2.4), (-3.25, 2.2, -2.4), (-3.2, 3.6, -2.2), (-2.6, 4.1, -1.6)], .07, ST(.6), 8)
    for k in range(5):                                                      # fan blades behind the guard
        t = k * math.tau / 5; a.b((.28, .62, .03), (1.45 + math.sin(t) * .42, 2.1 + math.cos(t) * .42, -2.36), ST(.48), 0, (0, 22, -math.degrees(t)))
    for r in (.3, .56, .84): a.add(at(ring_tube(V(0, 0, 0), r, .03, 14, 4, 'Z'), (1.45, 2.1, -2.42)), ST(.76), True)
    for k in range(3): a.b((1.7, .05, .05), (1.45, 2.1, -2.4), ST(.76), 0, (0, 0, k * 60))
    a.b((1.3, .75, .1), (1.45, 3.5, -2.28), CR(.5), .02); dial(a, 1.2, 3.5, -2.33, .28, 20); lamp(a, 1.8, 3.5, -2.34)
    # plenum, then the duct up and along the ceiling to the front wall
    dx, dz, dy = X - 1.2, 47.5, C - 1.75                                     # riser in room space
    a.b((2.4, .8, 1.9), (-1.6, 4.3, -1.2), ST(.52), .06); a.b((2.6, .14, 2.1), (-1.6, 3.98, -1.2), ST(.4), 0)
    P.add(tube([V(dx, F + 4.6, dz), V(dx, dy - .9, dz), V(dx - .25, dy - .3, dz), V(dx - 1.0, dy, dz), V(dx - 1.6, dy, dz), V(dx - 2.2, dy, dz - .35), V(dx - 2.5, dy, dz - 1.1), V(dx - 2.5, dy, Z0R + .02)], .62, 12, False, False), ST(.66), True)
    flange(P, (dx, F + 4.8, dz), .76, True); flange(P, (dx, dy - 1.1, dz), .74, True)
    for z in (45.0, 41.6, 37.2, 32.6, 30.45): flange(P, (dx - 2.5, dy, z), .73)
    for z in (43.2, 35.0):                                                  # outlets underneath
        P.add(at(box((1.0, .3, 1.5), .04), (dx - 2.5, dy - .66, z)), ST(.46))
        for k in range(4): P.add(at(box((.9, .05, .12), 0), (dx - 2.5, dy - .83, z - .52 + k * .35), (30, 0, 0)), ST(.7))
    for z in BEAMS[:2]:
        for s in (-1, 1): P.add(at(box((.06, 1.2, .2), 0), (dx - 2.5 + s * .64, dy + .45, z)), ST(.45))
    b = right(P, 52.3)                                                      # supplies further back
    crate(b, 1.1, 0, -1.15, 2.4, 1.9, 2.0, 0, 1); crate(b, -1.35, 0, -1.2, 2.2, 1.6, 1.9, 5, 2); crate(b, .8, 1.92, -1.1, 1.9, 1.4, 1.6, -7, 3)
    det.ammo(b, -1.75, 1.78, -1.3, 8, 7); det.ammo(b, -1.0, 1.78, -1.2, -14, 8); det.ammo(b, -1.35, 2.6, -1.25, 70, 9); det.lantern(b, 1.5, 3.46, -1.3); det.papers(b, .5, 3.46, -1.1, 3, 5, .2)
    c = right(P, 56.7); pallet(c, 0, 4.0); barrel(c, .95, -1.1, YE(.5), .3, 3); barrel(c, -.95, -1.1, YE(.46), .3, 4); det.ammo(c, -.95, 3.22, -1.05, 24, 6)
    return P


# ------------------------------------------------------------------ the shell: pilasters, cladding, rails, portal, ceiling
def dress_walls():
    P = Prop('BunkerDressWalls')
    for s in (-1, 1):
        a = (left if s < 0 else right)(P, 0); sg = 1 if s < 0 else -1        # local x = sg * z
        for k, z in enumerate(BEAMS):
            if k == 2:                                                      # a wall lamp sits on this line
                a.b((1.0, 6.3, .36), (sg * z, 3.15, -.18), CN(.56), .05); a.b((1.2, .22, .5), (sg * z, 6.4, -.25), CN(.64), .04); a.b((1.0, 1.4, .36), (sg * z, 9.75, -.18), CN(.56), .05)
            else: a.b((1.0, ROOM_H, .36), (sg * z, ROOM_H / 2, -.18), CN(.56, k), .05)
            a.b((1.3, .8, .6), (sg * z, ROOM_H - 1.25, -.3), CN(.64), .06); a.b((1.2, .5, .5), (sg * z, .25, -.25), CN(.46), .04)
        edges = [Z0R] + BEAMS + [Z1R]
        for z0, z1 in zip(edges, edges[1:]):                                # steel wainscot panels between them
            lo, hi = z0 + (.55 if z0 != Z0R else .05), z1 - (.55 if z1 != Z1R else .05); n = max(1, round((hi - lo) / 1.8)); w = (hi - lo) / n
            for i in range(n): a.b((w - .08, 2.85, .13), (sg * (lo + (i + .5) * w), 1.98, -.065), GRN(.6, i), .04)
            L, m = hi - lo, (lo + hi) / 2
            a.b((L, .5, .2), (sg * m, .25, -.1), CN(.4), 0); a.b((L, .2, .26), (sg * m, 3.52, -.13), CR(.72), .03)
            a.q(L, .05, sg * m, 6.35, -.014, CN(.28)); a.q(.05, 7.0, sg * m, 7.2, -.015, CN(.28))            # formwork joints
        for j, y in enumerate((8.95, 9.25)): a.t([(sg * Z0R, y, -.5), (sg * Z1R, y, -.5)], .075, ST(.64 - .12 * j), 6, False)
        for z in (36.0, 42.8, 49.2, 55.6): a.b((.7, .8, .4), (sg * z, 9.1, -.4), ST(.5), .04)
    b = back(P, 0)
    for y in (6.35, 9.0): b.q(ROOM_W, .05, 0, y, -.014, CN(.28))
    for x in (-7.2, 7.2): b.b((.9, ROOM_H, .3), (x, ROOM_H / 2, -.15), CN(.56), .05)
    for z in BEAMS: P.add(quad_top(ROOM_W, .06, F + .008, z), CN(.26))        # slab joints
    for s in (-1, 1):
        P.add(quad_top(.18, ROOM_D - 6, F + .014, 45.5, s * 10.7), YE(.45))   # lane line
        P.add(quad_top(.9, 20, F + .012, 46, s * 7.2), RB(.3))                # grated channel
        for k in range(50): P.add(quad_top(.8, .16, F + .035, 36.2 + k * .4, s * 7.2), ST(.5))
        for e in (-1, 1): P.add(at(box((.1, .05, 20.1), 0), (s * 7.2 + e * .45, F + .02, 46)), ST(.6))
    return P


def dress_portal():
    """steel frame round the stair mouth, inside the room: hazard posts, a riveted lintel, knee braces; fire point + suits"""
    P = Prop('BunkerDressPortal'); z = Z0R + .02; top = min(ceil_y(ZE + .2) - F, ROOM_H - 1.2)
    def bx(size, loc, sh, bev=0.0): P.add(at(box(size, bev), loc), sh)
    for s in (-1, 1):
        x = s * (SH + .57); bx((1.1, top + .5, .5), (x, F + (top + .5) / 2, z + .25), ST(.46), .05)
        for e in (-1, 1): bx((.14, top + .5, .3), (x + e * .48, F + (top + .5) / 2, z + .6), ST(.6))
        bx((1.5, .3, 1.1), (x, F + .15, z + .5), ST(.38), .04)
        for k in range(14):                                                 # hazard bars up the post
            y, w = F + .4 + k * .33, .4
            P.add(_fan([(x - w, y), (x + w, y + .3), (x + w, y + .63), (x - w, y + .33)], z + .512, True), RB(.4) if k % 2 else YE(.66))
        P.add(prism_z([(s * (SH + .02), F + top - .05), (s * (SH - 1.3), F + top - .05), (s * (SH + .02), F + top - 1.4)], z + .1, z + .5), ST(.5))
    bx((2 * SH + 2.6, 1.1, .55), (0, F + top + .5, z + .28), ST(.5), .05)
    for e in (-1, 1): bx((2 * SH + 2.6, .14, .34), (0, F + top + .5 + e * .5, z + .64), ST(.62))
    for k in range(12): P.add(at(cyl(.08, .08, 6), (-4.95 + k * .9, F + top + .16, z + .55), (90, 0, 0)), ST(.74))
    a = At(P, -9.7, F, Z0R, 180)                                            # hose cabinet + extinguisher
    a.b((2.3, 3.0, .6), (0, 4.6, -.3), RE(.5), .05); a.b((1.9, 2.6, .06), (0, 4.6, -.62), RE(.62), 0)
    for r, t, b in ((.62, .16, .66), (.34, .13, .56)): a.add(at(ring_tube(V(0, 0, 0), r, t, 14, 6, 'Z'), (0, 4.7, -.76)), CR(b), True)
    a.c(.15, .3, (0, 4.7, -.62), ST(.7), 8, FWD)
    a.b((.9, .12, .9), (2.1, .84, -.45), ST(.5), 0); a.c(.4, 1.8, (2.1, .9, -.6), RE(.6), 12); a.add(at(lathe([(.4, 0), (.3, .22), (.12, .34), (.12, .5)], 12), (2.1, 2.7, -.6)), RE(.6), True)
    a.b((.5, .14, .3), (2.1, 3.25, -.7), RB(.4), 0); a.t([(2.1, 3.1, -.7), (2.55, 2.8, -.8), (2.55, 1.6, -.8)], .06, RB(.45), 5)
    b = At(P, 9.2, F, Z0R, 180)                                             # coat rail with two protective suits
    b.b((4.2, .4, .16), (0, 5.9, -.1), WD(.55), .03)
    for k in range(5): b.t([(-1.8 + k * .9, 5.85, -.15), (-1.8 + k * .9, 5.8, -.45), (-1.8 + k * .9, 6.0, -.5)], .045, ST(.75), 5)
    return P


def dress_suits():
    P = Prop('BunkerDressSuits'); b = At(P, 9.2, F, Z0R, 180)
    det.hazmat(b, -1.2, .57, 1); det.hazmat(b, 1.05, .57, 4)
    det.gasmask(b, -.08, 5.35, -.42, 8, 6); det.airtank(b, -2.15, 0, -.5); det.airtank(b, 2.15, 0, -.45, ST(.6))
    return P


def dress_ceiling():
    P = Prop('BunkerDressCeiling'); y = C - .9
    def bx(size, loc, sh, bev=0.0): P.add(at(box(size, bev), loc), sh)
    for x, r, sh, yy in ((-12.3, .26, ST(.64), y - .45), (-11.5, .19, YE(.46), y - .52), (-10.9, .15, RE(.46), y - .56)):   # pipes on hangers
        P.add(tube([V(x, yy, Z0R + .02), V(x, yy, 46), V(x, yy, 59.6)], r, 8, True, True), sh, True)
        for z in (33.0, 39.0, 45.2, 51.6, 57.6): P.add(at(cyl(r + .07, .2, 8, 0, None, -.1), (x, yy, z), (90, 0, 0)), ST(.44), True)
    for z in BEAMS:
        bx((2.4, .1, .24), (-11.6, y - .78, z), ST(.55))
        for s in (-1, 1): bx((.06, .8, .06), (-11.6 + s * 1.15, y - .4, z), ST(.55))
    return P


def dress_clutter():
    """things left lying about, hugging the walls (inside the furniture's own footprint, nothing in the lanes)"""
    P = Prop('BunkerDressClutter')
    det.carton(right(P, 32.6), -.9, 4.6, -1.0, 1.2, .6, 1.5, 4, 9)           # on the filing cabinets
    b = back(P, 0)
    det.toolbox(b, -3.9, 0, -2.5, 12); det.rope_coil(b, -2.6, 0, -2.5, .42, 3, RB(.5)); det.papers(b, 4.2, .01, -2.6, 5, 9, .5); det.mug(b, 3.4, .0, -2.4, GRN(.6), 20)
    s = det.Sub(b, -3.0, .05, -2.75, 28); s.b((.1, .07, 1.2), (0, 0, 0), RE(.5), .02); s.b((.34, .08, .22), (0, 0, -.66), RE(.5), .02)       # a pipe wrench
    for k, (x, z, r) in enumerate(((7.1, -2.3, 20), (6.9, -1.7, -8))): det.ammo(b, x, 0, z, r, 20 + k)
    d = At(P, -12.2, F, Z0R, 180); det.jerry(d, .9, 0, -.8, 8, 12, RE(.5)); det.carton(d, -.4, 0, -.9, 1.5, 1.0, 1.2, -6, 14, True); det.papers(d, -.2, .01, -2.0, 4, 15, .4)
    return P


JOBS = [(dress_switchgear, (), 12), (dress_coolant, (), 14), (dress_cables, (), 8), (dress_shelter, (), 14), (dress_stores, (), 15), (dress_comms, (), 14),
        (dress_air, (), 14), (dress_walls, (), 8), (dress_portal, (), 10), (dress_suits, (), 9), (dress_clutter, (), 9), (dress_ceiling, (), 7)]
