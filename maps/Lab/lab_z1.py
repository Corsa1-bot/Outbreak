# Map 3 zone 1, the Vault Antechamber (user 2026-12-17: layout "A · Airlock"; maps/Lab/DESIGN.md; the vault ending's room,
# assets/design/VaultEnding/SHOTLIST.md). Built in Blackwell's WORLD frame behind Sub-Level B's vault door (door centre
# (0, -35, 119), floor -46, the vault wall's room face z 121): Map 2 shows it in the cutscene, Map 3 places the same kit
# from the anchor ANCHOR (door axis on the floor) as its spawn room.
# Walking in (+Z): the round steel bore through the vault wall -> a tall receiving bay -> the soffit where the ceiling drops
# (the vent the Subject comes out of) -> the airlock's pressure frame, one leaf jammed -> the observation bay: the long
# window over the Specimen Wing (zone 3, below) and the sealed door to the Decontamination Halls (zone 2) on the right.
# Facing +Z your LEFT is +X. Lab white panels gone grey, steel, frost; red emergency lamps (lenses = the 'red' ramp, made
# Neon in Roblox). No text in geometry; no red streaks (moderation).
#   blender -b --factory-startup --python lab_z1_preview.py -- <shot>
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', 'Blackwell'))
from bw_dress4 import *                                                     # Prop, At, hx, cut, rebar, pc, RB, ST, IR, TL, GL, BS, bolts, dial ...

ANCHOR = (0.0, -46.0, 121.0)                                                # the door's axis on the floor, at the vault wall's room face
F = -46.0
CX, CY, R = 0.0, -35.0, 10.4                                                # the bore: centre and radius (the door is 10)
ZB0, ZB1 = 121.0, 127.5                                                     # the bore through the vault wall
XL, XR = 15.0, -15.0                                                        # +X = your left walking in
ZE = 157.0                                                                  # the window wall
TOP, LOW, SOFF = -23.0, -31.0, 134.0                                        # the slab; the dropped ceiling past the soffit
ZK = 144.0                                                                  # the pressure frame
DOOR2 = (146.5, 153.5, F, F + 9.2)                                          # the decon door in the -X wall (z0, z1, y0, y1)
PORTS = [(129.5, 133.5), (148.5, 152.5)]                                    # welded-over ports in the +X wall (z spans), sill +4
WIN = (-11.0, 11.0, F + 3.6, F + 12.2)                                      # the observation window (x0, x1, y0, y1)
VENT = (.5, 138.5)                                                          # where the Subject drops from
FLOOR_TOP = F
LT = lambda b=.6, s=0: S('tile', base=b, up=.06, jit=.025, seed=s)          # lab white, gone grey
HZ = lambda b=.72, s=0: S('brass', base=b, up=.05, jit=.02, seed=s)         # hazard yellow (dull, the brass ramp's light end)
RD = lambda b=.8, s=0: S('red', base=b, up=.0, jit=0, seed=s)               # lamp lenses only
FR = lambda b=.86, s=0: S('glass', base=b, up=.05, jit=.03, seed=s)         # frost / ice (pale glass ramp)


def rects(u0, u1, y0, y1, holes):
    """a wall face (u, y) minus rectangular holes -> rectangles"""
    us = sorted({u0, u1} | {h[i] for h in holes for i in (0, 1) if u0 < h[i] < u1})
    out = []
    for a, b in zip(us, us[1:]):
        m = (a + b) / 2; ys = [(y0, y1)]
        for h in holes:
            if h[0] < m < h[1]: ys = [q for p, r in ys for q in ((p, min(r, h[2])), (max(p, h[3]), r)) if q[1] - q[0] > .05]
        out += [(a, b, p, r) for p, r in ys]
    return out


def side_wall(a, x, s, holes, rng):
    """an X wall at x (s = +1: the room is on its -x side): concrete backing 1.2 thick, lab panels on the room face"""
    for z0, z1, y0, y1 in rects(ZB1, ZE, F, TOP, holes):
        a.b((1.2, y1 - y0, z1 - z0), (x + s * .6, (y0 + y1) / 2, (z0 + z1) / 2), pc(.42, int(z0)))
    fx = x - s * .02                                                        # the panel face sits just proud of the backing
    def free(z0, z1, y0, y1): return not any(h[0] < z1 and z0 < h[1] and h[2] < y1 and y0 < h[3] for h in holes)
    z = ZB1 + .2
    while z < ZE - .3:
        w = min(3.6, ZE - .2 - z); zc = z + w / 2
        if free(z, z + w, F, F + .95): a.b((.12, .95, w - .06), (fx - s * .06, F + .475, zc), ST(.36, int(z)))                 # kick plate
        for y0, y1 in ((F + 1.0, F + 4.6), (F + 4.7, F + 8.3)):
            if not free(z, z + w, y0, y1): continue
            r = rng.random()
            if r < .08: bolts(At(a.P, fx, 0, zc, -90 * s), [(q, (y0 + y1) / 2 + e, 0) for q in (-w / 2 + .3, w / 2 - .3) for e in (-1.2, 1.2)], ST(.5), .08, .05); continue   # gone: the backing + its bolts
            tilt = (0, 0, rng.uniform(-6, 6) * s) if r < .16 else (0, 0, 0)
            a.b((.1, y1 - y0 - .08, w - .1), (fx - s * .05, (y0 + y1) / 2, zc), LT(.5 + rng.uniform(-.06, .05), int(z * 3 + y0)), .02, tilt)
        if free(z, z + w, F + 3.9, F + 4.4): a.b((.3, .22, w), (fx - s * .2, F + 4.65, zc), ST(.42))                           # bump rail
        z += w
    a.b((.16, .3, ZE - ZB1), (fx - s * .08, F + 8.45, (ZB1 + ZE) / 2), ST(.34))                                                 # panel head
    for k, y in enumerate((-28.2, -28.9, -29.6)):                                                                              # pipes along the top, frosted at the joints
        if True:
            r = .22 if k else .32; a.t([(x - s * (.6 + k * .1 + r), y, ZB1 + .3), (x - s * (.6 + k * .1 + r), y, ZE - .3)], r, IR(.32 + k * .04), 10)
            for zz in range(int(ZB1) + 3, int(ZE), 5): a.c(r + .07, .5, (x - s * (.6 + k * .1 + r), y, zz), FR(.8, zz), 10, FWD)
    for zz in range(int(ZB1) + 2, int(ZE), 5): a.b((.9, .2, .3), (x - s * .5, -29.95, zz + .5), ST(.4)); a.b((.15, 2.2, .3), (x - s * .1, -29.0, zz + .5), ST(.4))


def lamp(a, x, y, z, s, sh_lens):
    """a caged red emergency lamp on an X wall (s = the wall side)"""
    a.b((.4, 1.1, .9), (x - s * .2, y, z), IR(.3), .05); a.add(at(lathe([(0, 0), (.36, 0), (.36, .3), (.26, .55), (0, .62)], 12), (x - s * .4, y, z), (0, 0, 90 * s)), sh_lens, True)
    for k in range(3): t = math.radians(k * 60); a.t([(x - s * (.4 + h), y + math.cos(t) * g, z + math.sin(t) * g) for g, h in ((.46, .05), (.4, .5), (0, .7), (-.4, .5), (-.46, .05))], .04, ST(.5), 5)


# ------------------------------------------------------------------ the bore through the vault wall
def bore():
    """the vault's own throat: a riveted steel liner (ribs every 1.3), a flat deck where its foot would be, the collar"""
    P = Prop(N_ + 'LabBore'); a = At(P, 0, 0, 0); n = 32; ymin = F + 1.5
    pts = [(CX + math.cos(t) * R, CY + math.sin(t) * R) for t in [k * math.tau / n for k in range(n + 1)]]
    def band(z0, z1, r0, r1, sh):
        for k in range(n):
            t0, t1 = k * math.tau / n, (k + 1) * math.tau / n
            if CY + math.sin(t0) * r0 < ymin and CY + math.sin(t1) * r0 < ymin: continue
            hx(a, [(CX + math.cos(t) * r, max(ymin, CY + math.sin(t) * r), z) for t in (t0, t1) for r in (r0, r1) for z in (z0, z1)], sh)
    band(ZB0 - .1, ZB1, R, R + .5, ST(.34))
    for z in (ZB0 + .6, ZB0 + 1.9, ZB0 + 3.2, ZB0 + 4.5, ZB0 + 5.8): band(z - .18, z + .18, R - .22, R, ST(.42))
    w = math.sqrt(R * R - (CY - ymin) ** 2)
    for sx in (-1, 1): a.b((.5, ymin - F, ZB1 - ZB0), (sx * (w + .25), (F + ymin) / 2, (ZB0 + ZB1) / 2), ST(.3))          # the cheeks under the liner
    a.b((2 * w, .3, ZB1 - ZB0), (0, F + .15, (ZB0 + ZB1) / 2), IR(.3))                                                    # deck, ribbed
    for i in range(int((ZB1 - ZB0) / .5)): a.b((2 * w - .2, .06, .14), (0, F + .33, ZB0 + .25 + i * .5), ST(.36 + (i % 3) * .02))
    for s_ in (-1, 1):                                                                                                     # the rails the vault door's back would ride
        a.b((.25, .12, ZB1 - ZB0), (s_ * (w - .7), F + .4, (ZB0 + ZB1) / 2), HZ(.6))
    m = 40                                                                                                                 # the collar on the room face: steel ring + hazard band + bolts
    for k in range(m):
        t0, t1 = k * math.tau / m, (k + 1) * math.tau / m
        if CY + math.sin(t0) * R < ymin - .3 and CY + math.sin(t1) * R < ymin - .3: continue
        for r0, r1, d0, d1, sh in ((R, R + 1.5, ZB1 - .05, ZB1 + .45, ST(.4)), (R + 1.5, R + 2.4, ZB1 - .05, ZB1 + .25, (HZ(.7) if k % 4 < 2 else IR(.18)))):
            hx(a, [(CX + math.cos(t) * r, max(F, CY + math.sin(t) * r), z) for t in (t0, t1) for r in (r0, r1) for z in (d0, d1)], sh)
        if k % 2 == 0: c = (CX + math.cos(t0) * (R + .75), CY + math.sin(t0) * (R + .75)); (c[1] > F + .4) and a.c(.13, .14, (c[0], c[1], ZB1 + .45), ST(.55), 6, (90, 0, 0))
    return P


# ------------------------------------------------------------------ the room shell
def shell():
    """the vault wall's back, two side walls with lab panels, the window wall, the slab, the soffit and the dropped ceiling"""
    P = Prop(N_ + 'LabShell'); a = At(P, 0, 0, 0); rng = random.Random(3)
    # the vault wall's room face (z ZB1) round the bore: concrete in board courses, the round hole cut as wedges
    half = 15.0
    for x0, x1, y0, y1 in rects(-half, half, F, TOP, [(-R - .2, R + .2, F - 1, CY + R + .2)]): a.b((x1 - x0, y1 - y0, ZB1 - ZB0), ((x0 + x1) / 2, (y0 + y1) / 2, (ZB0 + ZB1) / 2), pc(.4))
    n = 32
    for k in range(n):
        t0, t1 = k * math.tau / n, (k + 1) * math.tau / n; p0 = (math.cos(t0) * R, CY + math.sin(t0) * R); p1 = (math.cos(t1) * R, CY + math.sin(t1) * R)
        if max(p0[1], p1[1]) < F: continue
        cx_ = (R + .2) * (1 if math.cos((t0 + t1) / 2) > 0 else -1); cy_ = (CY + R + .2) if math.sin((t0 + t1) / 2) > 0 else F
        hx(a, [(x, max(F, y), z) for x, y in (p0, p1, (cx_, cy_), (p0[0], cy_), (p1[0], cy_), (cx_, p0[1]), (cx_, p1[1])) if abs(x) <= R + .21 for z in (ZB0, ZB1)], pc(.4))
    for y in (F + 7.2, F + 14.4):                                                                                       # pour lines, stopping at the collar
        e = math.sqrt(max(0, (R + 2.5) ** 2 - (y - CY) ** 2))
        for x0, x1 in ((-half, -e), (e, half)): a.b((x1 - x0, .12, .08), ((x0 + x1) / 2, y, ZB1 + .04), pc(.3))
    side_wall(a, XL, 1, [(p0, p1, F + 4.0, F + 7.6) for p0, p1 in PORTS], rng)
    side_wall(a, XR, -1, [(DOOR2[0], DOOR2[1], DOOR2[2], DOOR2[3])], rng)
    # the window wall
    for x0, x1, y0, y1 in rects(XR, XL, F, TOP, [WIN]): a.b((x1 - x0, y1 - y0, 1.2), ((x0 + x1) / 2, (y0 + y1) / 2, ZE + .6), pc(.42, int(x0)))
    for x0, x1, y0, y1 in rects(XR + .2, XL - .2, F, F + 8.3, [(WIN[0] - .6, WIN[1] + .6, WIN[2] - .6, WIN[3] + 1.4)]):
        if y1 - y0 > .3: a.b((x1 - x0 - .06, y1 - y0 - .06, .1), ((x0 + x1) / 2, (y0 + y1) / 2, ZE - .05), LT(.52, int(x0)), .02)
    # floor: steel deck plates on a sunk drain down the middle
    for i in range(8):
        for j in range(8):
            x0 = XR + i * 3.75; z0 = ZB1 + j * 3.69
            if abs(x0 + 1.875) < 1.2: continue
            a.b((3.69, .2, 3.63), (x0 + 1.875, F - .1, z0 + 1.845), ST(.3 + (i * 7 + j * 3) % 5 * .02, i * 8 + j))
            for q in range(6): a.b((.3, .03, .07), (x0 + .6 + (q % 3) * 1.25, F + .01, z0 + .9 + (q // 3) * 1.8), ST(.42), 0, (0, 45 if (q + i + j) % 2 else -45, 0))
    a.b((1.6, .3, ZE - ZB1), (0, F - .45, (ZB1 + ZE) / 2), IR(.1))
    for i in range(int((ZE - ZB1) / .45)): a.b((1.5, .08, .16), (0, F - .08, ZB1 + .2 + i * .45), ST(.28 + (i % 4) * .02))
    a.b((XL - XR + 2.4, .6, ZE - ZB0 + 1.2), (0, F - .5, (ZB0 + ZE) / 2), pc(.3))                                           # the slab under it
    # the roof slab and beams over the tall bay
    a.b((XL - XR + 2.4, 1.0, ZE - ZB0 + 1.2), (0, TOP + .5, (ZB0 + ZE) / 2), pc(.24))
    for z in (129.6, 132.4): a.b((XL - XR, 1.6, .8), (0, TOP - .8, z), ST(.28)); a.b((XL - XR, .2, 1.6), (0, TOP - 1.6, z), ST(.3))
    a.b((XL - XR, TOP - LOW, .8), (0, (TOP + LOW) / 2, SOFF), pc(.36)); a.b((XL - XR, .3, 1.0), (0, LOW - .15, SOFF), ST(.36))   # the soffit
    # the dropped ceiling: T-bar grid, panels, some gone (the ducts show), one hanging
    for x in [XR + k * 3.0 for k in range(11)]: a.b((.12, .14, ZE - SOFF), (x, LOW + .07, (SOFF + ZE) / 2), ST(.5))
    for z in [SOFF + k * 3.0 for k in range(8)]: a.b((XL - XR, .14, .12), (0, LOW + .07, z), ST(.5))
    for i in range(10):
        for j in range(7):
            x0, z0 = XR + i * 3.0, SOFF + j * 3.0
            if (i, j) in ((4, 1), (5, 1), (4, 2), (5, 2), (2, 4), (7, 3), (8, 5)): continue                        # gone (4-5,1-2 = round the vent)
            if (i, j) == (2, 3): a.b((2.9, .08, 2.9), (x0 + 1.5, LOW - .9, z0 + 1.5), LT(.44), 0, (38, 0, 9)); continue
            a.b((2.9, .08, 2.9), (x0 + 1.5, LOW + .1, z0 + 1.5), LT(.46 + rng.uniform(-.08, .05), i * 9 + j))
    a.b((4.0, 2.4, ZE - SOFF), (VENT[0] + 3.5, LOW + 3.4, (SOFF + ZE) / 2), ST(.32))                                         # the duct over it (the Subject's way)
    a.b((6.0, 1.8, 4.2), (VENT[0], LOW + 2.8, VENT[1]), ST(.3)); a.b((.2, 1.8, 4.2), (VENT[0] + 3.1, LOW + 2.8, VENT[1]), ST(.3))
    a.b((3.4, .05, 3.4), (VENT[0], LOW + 1.95, VENT[1]), IR(.05))                                                                  # the dark inside
    for k in range(6): a.b((.08, .12, 3.1), (VENT[0] - 1.3 + k * .52, LOW + .55, VENT[1] - 1.9), ST(.46), 0, (70, 0, 0))     # the grille hanging off its hinge
    a.b((3.3, .14, .14), (VENT[0], LOW + .5, VENT[1] - 1.6), ST(.4)); [rebar(a, (VENT[0] + q, LOW + 1.0, VENT[1] + 1.4), (0, -1, -.3), 1.4, rng, ST(.4), .2, .04) for q in (-1.2, .4, 1.3)]
    return P


# ------------------------------------------------------------------ the airlock's pressure frame
def frame():
    """a steel bulkhead across the room: the opening with a hazard collar, a port each side, one leaf jammed a third shut"""
    P = Prop(N_ + 'LabFrame'); a = At(P, 0, 0, 0); hw, top = 5.0, F + 9.4
    for x0, x1, y0, y1 in rects(XR, XL, F, LOW, [(-hw, hw, F - 1, top), (-10.5, -7.5, F + 4.6, F + 7.4), (7.5, 10.5, F + 4.6, F + 7.4)]):
        a.b((x1 - x0, y1 - y0, 1.0), ((x0 + x1) / 2, (y0 + y1) / 2, ZK), ST(.3 + abs(x0) % 3 * .01))
    for x in [XR + 1.5 + k * 3.0 for k in range(10)]: a.b((.5, LOW - F, .3), (x, (F + LOW) / 2, ZK - .62), ST(.36)) if abs(x) > hw + .6 else None
    for s in (-1, 1):                                                                                                     # collar: hazard jambs and head
        a.b((.9, top - F, 1.5), (s * (hw + .45), (F + top) / 2, ZK), IR(.2))
        for k in range(int((top - F) / .9)): a.b((.92, .45, 1.52), (s * (hw + .45), F + .225 + k * .9, ZK), HZ(.7), 0, (0, 0, 0))
        a.add(at(lathe([(0, 0), (1.5, 0), (1.5, .3), (1.3, .5), (0, .5)], 16), (s * 9, F + 6.0, ZK - .5), FWD), ST(.48), True)
        a.c(1.2, .08, (s * 9, F + 6.0, ZK - .2), GL(.52), 16, FWD)
    a.b((2 * hw + 1.8, .9, 1.5), (0, top + .45, ZK), IR(.2))
    for k in range(int((2 * hw + 1.8) / .9)): a.b((.45, .92, 1.52), (-hw - .9 + .225 + k * .9, top + .45, ZK), HZ(.7))
    a.b((3.6, top - F - .2, .45), (hw - 1.4, (F + top) / 2 + .1, ZK + .2), ST(.38), .05, (0, 0, -1.5))                         # the jammed leaf (comes from +X)
    for y in (F + 1.5, F + 4.5, F + 7.5): a.b((3.0, .12, .1), (hw - 1.4, y, ZK - .06), ST(.3))
    a.b((.4, .5, .4), (hw - 3.3, F + .25, ZK + .2), IR(.2))                                                                    # what jammed it
    return P


# ------------------------------------------------------------------ the observation window and the decon door
def window():
    """three wired-glass panes in a heavy steel frame, the shutter box over it, the console under it"""
    P = Prop(N_ + 'LabWindow'); a = At(P, 0, 0, 0); x0, x1, y0, y1 = WIN; rng = random.Random(9)
    for x in (x0 - .35, x1 + .35): a.b((.7, y1 - y0 + .7, 1.4), (x, (y0 + y1) / 2, ZE + .2), ST(.36))
    for y in (y0 - .35, y1 + .35): a.b((x1 - x0 + 1.4, .7, 1.4), ((x0 + x1) / 2, y, ZE + .2), ST(.36))
    for x in (x0 + (x1 - x0) / 3, x0 + 2 * (x1 - x0) / 3): a.b((.5, y1 - y0, 1.2), (x, (y0 + y1) / 2, ZE + .2), ST(.4))
    for i in range(3):
        u0 = x0 + i * (x1 - x0) / 3 + .25; u1 = x0 + (i + 1) * (x1 - x0) / 3 - .25
        a.b((u1 - u0, y1 - y0 - .1, .12), ((u0 + u1) / 2, (y0 + y1) / 2, ZE + .45), GL(.62, i))
    a.b((x1 - x0 + 2.4, 2.0, 1.8), ((x0 + x1) / 2, y1 + 1.4, ZE - .4), ST(.28), .06)                                         # the shutter box
    for k in range(9): a.b((x1 - x0 + 2.2, .12, .1), ((x0 + x1) / 2, y1 + .45 + k * .22, ZE - 1.32), ST(.32))
    c = At(P, 0, F, ZE - 1.0)                                                                                              # the console
    hx(c, [(x, y, -d) for x in (-8.0, 8.0) for y, d in ((0, 0), (0, 2.4), (2.4, 2.6), (3.2, 1.6), (3.2, 0))], ST(.3))
    for i in range(7): dial(At(P, -6 + i * 2.0, F + 2.75, ZE - 1.0 - 2.1, 0), 0, 0, 0, .34, rng, IR(.4)) if i % 2 else c.b((1.2, .14, .7), (-6 + i * 2.0, 3.22, -1.0), IR(.14))
    return P


def decon_door():
    """the way on (Map 3 zone 2): a white sliding pair with slot windows in a hazard-banded frame, keypad, lamp over it"""
    P = Prop(N_ + 'LabDecon'); z0, z1, y0, y1 = DOOR2; a = At(P, 0, 0, 0); x = XR; zc = (z0 + z1) / 2
    for z in (z0 - .5, z1 + .5): a.b((1.6, y1 - y0 + 1.0, 1.0), (x + .3, (y0 + y1 + 1) / 2, z), IR(.22))
    a.b((1.6, 1.0, z1 - z0 + 2.0), (x + .3, y1 + .5, zc), IR(.22))
    for k in range(int((y1 - y0 + 1) / .9)):
        for z in (z0 - .5, z1 + .5): a.b((1.62, .45, 1.02), (x + .3, y0 + .225 + k * .9, z), HZ(.68))
    for s, w in ((-1, 3.5), (1, 3.5)):
        zz = zc + s * w / 2; a.b((.4, y1 - y0, w - .04), (x + .7, (y0 + y1) / 2, zz), LT(.66, s + 2), .04)
        a.b((.1, 3.0, .5), (x + .95, y0 + 5.6, zz + s * .6), GL(.4)); a.b((.1, 3.3, .8), (x + .92, y0 + 5.6, zz + s * .6), ST(.4))
        a.b((.12, .9, .12), (x + .95, y0 + 3.6, zc + s * .2), ST(.55))
    a.b((.3, 1.4, 1.0), (x + .25, F + 4.6, z1 + 1.8), IR(.2)); a.b((.1, .25, .5), (x + .42, F + 5.1, z1 + 1.8), RD(.8))       # keypad + its LED
    for q in range(9): a.b((.08, .16, .16), (x + .42, F + 4.0 + (q // 3) * .26, z1 + 1.55 + (q % 3) * .25), ST(.5))
    lamp(a, x + 1.2, y1 + 1.7, zc, -1, RD(.85))
    return P


# ------------------------------------------------------------------ the welded ports, the broken tank, the lockers, the lamps
def items():
    P = Prop(N_ + 'LabItems'); a = At(P, 0, 0, 0); rng = random.Random(17)
    for z0, z1 in PORTS:                                                                                                   # +X wall: plates welded over the ports
        zc = (z0 + z1) / 2; a.b((.5, 4.4, 4.8), (XL - .25, F + 5.8, zc), ST(.32), .04, (0, 0, rng.uniform(-2, 2)))
        for k in range(10): a.b((.2, .2, .3), (XL - .5, F + 3.7 + (k % 5) * 1.05 if k < 5 else F + 8.0, z0 - .15 + (k - 5) * 1.0 if k >= 5 else z0 - .2), IR(.3))
        for q in (-1.6, 1.6): a.b((.3, 4.8, .3), (XL - .55, F + 5.8, zc + q), RB(.3))
    # the smashed specimen tank (left of the walk, near the bore): plinth, glass stumps, cap fallen, tubes hanging
    tx, tz = 9.2, 137.0
    a.add(at(lathe([(0, 0), (2.4, 0), (2.4, .6), (2.0, .8), (2.0, 1.3), (0, 1.3)], 20), (tx, F, tz), (0, 0, 0)), ST(.34), True)
    for k in range(14):
        t0, t1 = k * math.tau / 14, (k + 1) * math.tau / 14; h = rng.uniform(.2, 2.6) if k % 3 else rng.uniform(.1, .5)
        hx(a, [(tx + math.cos(t) * r, F + 1.3 + hh, tz + math.sin(t) * r) for t in (t0, t1) for r in (1.82, 1.92) for hh in (0, h * (1 if t == t0 else rng.uniform(.4, 1)))], GL(.7))
    a.add(at(lathe([(0, 0), (2.25, 0), (2.25, .45), (2.0, .6), (.6, .75), (0, .8)], 20), (tx - 4.4, F + .35, tz + 1.8), (14, 30, -9)), ST(.4), True)
    for q in (-.8, .8): a.c(.2, .7, (tx - 4.4 + q, F + 1.0, tz + 1.6), IR(.3), 8, (14, 30, -9))
    a.c(2.05, .06, (tx, F + 1.32, tz), FR(.82), 20)                                                                         # frozen spill in it
    hx(a, [(tx + math.cos(t) * r, F + .03, tz + 2.2 + math.sin(t) * r * .7) for t in [k * .7 for k in range(9)] for r in (3.2,)] + [(tx, F + .07, tz + 2.2)], FR(.84))
    for q in range(4):
        x = tx + rng.uniform(-1, 1); z = tz + rng.uniform(-1, 1); a.t([(x, LOW + .2, z), (x + rng.uniform(-.5, .5), LOW - 3.5, z + rng.uniform(-.4, .4)), (x + rng.uniform(-1, 1), F + 4.2 + q * .7, z + rng.uniform(-1, 1))], .1, (CV(.3) if q % 2 else IR(.22)), 6)
    for k in range(22): x, z = tx + rng.uniform(-4.5, 4.5), tz + rng.uniform(-3.5, 5.5); a.b((rng.uniform(.2, .7), .04, rng.uniform(.15, .5)), (x, F + .03, z), GL(.72), 0, (0, rng.uniform(0, 180), 0))
    # lockers on the -X wall by the bore: four, one open, a hazmat suit on its hook
    for i in range(4):
        z = ZB1 + 1.6 + i * 2.15; ox = XR + 1.2
        a.b((2.0, 7.4, 2.05), (ox, F + 3.7, z), LT(.55, i), .04); a.b((.1, 6.9, 1.9), (ox + 1.02, F + 3.8, z) if i != 2 else (ox + 1.8, F + 3.8, z - 1.3), ST(.4) if i != 2 else ST(.36), 0, (0, 0 if i != 2 else -62, 0))
        for y in (F + 6.6, F + 6.9, F + 7.2): a.b((.04, .08, 1.3), (ox + 1.08, y, z), IR(.1)) if i != 2 else None
    z = ZB1 + 1.6 + 2 * 2.15; a.t([(XR + 1.4, F + 6.6, z), (XR + 1.5, F + 6.2, z)], .05, ST(.5), 5)
    hx(a, [(XR + 1.0 + e, y, z + d) for e in (0, .7) for y, d in ((F + 6.2, -.6), (F + 6.2, .6), (F + 3.0, -.8), (F + 3.0, .8))], HZ(.62)); a.c(.45, .5, (XR + 1.3, F + 6.5, z), HZ(.64), 10)
    for s in (-1, 1): a.t([(XR + 1.35, F + 3.0, z + s * .4), (XR + 1.45, F + .9, z + s * .5)], .26, HZ(.6), 8)
    # an overturned gurney on the +X side past the tank
    g = At(P, 9.5, F, 150.0, 25)
    g.b((2.4, .2, 6.2), (0, 1.3, 0), ST(.46), .05, (0, 0, 80)); g.b((2.2, .18, 6.0), (.35, 1.3, 0), CV(.42), 0, (0, 0, 80))
    for z in (-2.6, 2.6): g.t([(-.9, .3, z), (.8, 2.2, z)], .07, ST(.5), 6); g.c(.25, .12, (.9, 2.4, z), IR(.2), 10, (0, 0, 90))
    # the red lamps: two each side + a beacon over the bore
    lens = RD(.85)
    for z in (131.0, 151.0): lamp(a, XL, F + 9.4, z, 1, lens)
    for z in (131.0, 141.0): lamp(a, XR, F + 9.4, z, -1, lens)
    a.b((1.2, .6, 1.0), (0, TOP - 2.3, ZB1 + .5), IR(.25)); a.add(at(lathe([(0, 0), (.55, 0), (.55, .6), (.4, .9), (0, 1.0)], 14), (0, TOP - 1.95, ZB1 + .5), (180, 0, 0)), lens, True)
    for s in (-1, 1): a.b((.12, 1.6, .12), (s * .55, TOP - 1.6, ZB1 + .5), ST(.5))
    # frost: on the bore collar's foot, the frame's foot, the window sill
    for x0, x1, z0 in ((-6, 6, ZB1 + .9), (-9, 9, ZK - 1.4), (-10, 10, ZE - 3.3)):
        hx(a, [(x, F + .02, z0 + d) for x in (x0, x1) for d in (0, .9)] + [(x0 + 1, F + .1, z0 + .4), (x1 - 1, F + .1, z0 + .5)], FR(.86))
    return P


# ------------------------------------------------------------------ the Specimen Wing, seen through the glass (zone 3's first look)
def wing():
    """a deep hall below the window: two rows of tanks on a walkway, pale liquid (glow), pipes up into the dark"""
    P = Prop(N_ + 'LabWing'); a = At(P, 0, 0, 0); f, top, z0, z1 = F - 16.0, TOP - 2.0, ZE + 1.2, ZE + 40.0
    for x0, x1, y0, y1, z, d in ((-22, 22, f, top, (z0 + z1) / 2, 0),):
        a.b((44, .6, z1 - z0), (0, f - .3, (z0 + z1) / 2), pc(.3)); a.b((44, .6, z1 - z0), (0, top + .3, (z0 + z1) / 2), pc(.2))
        for s in (-1, 1): a.b((.6, top - f, z1 - z0), (s * 22.3, (f + top) / 2, (z0 + z1) / 2), LT(.42))
        a.b((44, top - f, .6), (0, (f + top) / 2, z1 + .3), LT(.4))
        a.b((44, F - f + 3.6, .6), (0, (f + F + 3.6) / 2, z0 - .3), pc(.32))                                                 # under the window
    a.b((6.0, .3, z1 - z0), (0, f + .15, (z0 + z1) / 2), ST(.3))
    for s in (-1, 1): a.b((.12, .12, z1 - z0), (s * 3.0, f + 3.2, (z0 + z1) / 2), ST(.5)); [a.b((.1, 3.2, .1), (s * 3.0, f + 1.6, z), ST(.5)) for z in range(int(z0) + 1, int(z1), 3)]
    for s in (-1, 1):
        for k in range(5):
            x, z = s * 9.0, z0 + 5.0 + k * 7.5; br = k == 1 and s > 0
            a.add(at(lathe([(0, 0), (2.6, 0), (2.6, 1.0), (2.2, 1.3), (0, 1.3)], 18), (x, f, z)), ST(.34), True)
            a.add(at(lathe([(0, 0), (2.4, 0), (2.4, .8), (1.0, 1.6), (0, 1.7)], 18), (x, f + 11.6, z)), ST(.34), True)
            if not br: a.c(2.05, 10.3, (x, f + 1.3, z), GL(.55), 18)
            a.c(1.9, 9.2 if not br else 1.2, (x, f + 1.35, z), S('tile', base=.92), 14)                                      # the liquid (lit from below in Roblox)
            for q in range(3): a.t([(x + (q - 1) * .8, f + 13.3, z), (x + (q - 1) * .9, top - .2, z + rng_off(q))], .14, IR(.25), 6)
    return P


def rng_off(q): return (q - 1) * .6


JOBS_Z1 = [(bore, 6), (shell, 14), (frame, 6), (window, 8), (decon_door, 6), (items, 12), (wing, 8)]
