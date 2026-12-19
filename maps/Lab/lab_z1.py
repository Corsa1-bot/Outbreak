# Map 3 zone 1, the Vault Antechamber (user 2026-12-17: layout "A · Airlock"; maps/Lab/DESIGN.md; the vault ending's room,
# assets/design/VaultEnding/SHOTLIST.md). v2 after the user's notes on v1 ("lacking alot of what we have ... depth",
# "poorly made ... for an airlock", the blast leaf "past the wall", "add vfx ... mist ... our particles"): built to Sub-Level
# B's bar (board-cast concrete, steel columns, layered panels, services overhead) and as a REAL airlock.
# Blackwell WORLD frame, behind Sub-Level B's vault door (door centre (0, -35, 119), floor -46, the vault wall's room face
# z 121); Map 3 places the same kit from ANCHOR as its spawn room. Facing +Z (walking in) your LEFT is +X.
#
# Think-sheet (dawn-build 0):
# 1 What: the inner side of the vault into a sealed bio-lab: a receiving bay (lockers, the door's bolt receivers
#   and pumps), a decontamination AIRLOCK (two interlocked sliding pressure doors in wall pockets, shower nozzles on every
#   panel frame, grated sump floor, coiled air hoses from ceiling reels, interlock panels + status lamps, gauges), then the
#   observation bay (long window over the Specimen Wing, the sealed door to the Decon Halls). Refs: BSL-4 suit airlocks,
#   bank-vault bolt receivers, Black Mesa / RE lab airlocks.
# 2 Held: leaves run in slots INSIDE the wall (pocket), framed on both faces; rams on brackets; hoses hang from reels;
#   nozzles on the panel frames; lockers on the floor against the wall; columns under the girders.
# 3 Seen: walking in at eye height (the cutscene), from the floor (the Subject pins you: looking UP at the airlock ceiling
#   + vent), back toward the vault (Map 3 spawn). Undersides of anything you walk under are closed.
# 4 Alive: red emergency lamps + ONE wall beacon per room, decon mist from the nozzles and over the sump, floor fog, dust
#   motes, drips, a sparking interlock (client World/LabZ1FX).
# 5 Story: the outer door jammed a crack, the inner door open, the vent grille torn down, the specimen tank smashed.
# 6 Scale + density (v3): every wall a player faces carries a services run (conduit, junction boxes, a wire loom on
#   hooks, drops to switches / dials / placards / breakers / intercoms), pipes with valves high up, catwalks and a hoist.
# 7 Gates: lab_z1_preview shots; Studio sweep after placing.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', 'Blackwell'))
from bw_dress4 import *                                                     # Prop, At, hx, cut, rebar, pc, RB, ST, IR, GL, CV, boards, spall, card ...
from bw_dress_kit import _clip
import bw_props_a as A, bw_props_b as Bp, bw_props_c as Cp                 # the map's own props, so the room matches Blackwell

ANCHOR = (0.0, -46.0, 121.0)
# v3 (user: "feels kind of small, the player should feel smaller"): a 5.5-stud player under 28-stud ceilings, 13 x 14 pressure
# doors, a 22-wide airlock 18 tall, a 48-wide bay with catwalks, a hoist and pendant lamps overhead (Blackwell has nothing
# below y -15 behind the vault wall: the room may rise to -18).
F = -46.0
CX, CY, R = 0.0, -35.0, 10.4                                                # the bore (the door is 10)
ZB0, ZB1 = 121.0, 127.5                                                     # through the vault wall
XL, XR = 24.0, -24.0                                                        # +X = left walking in
TOP = -18.0                                                                 # slab underside (28 over the floor)
ZA0, ZA1 = 152.0, 154.0                                                     # airlock wall A (the outer pressure door)
ZW0, ZW1 = 178.0, 180.0                                                     # airlock wall B (the inner door)
AW, AC = 11.0, -28.0                                                        # the airlock chamber: half width, ceiling (18 tall)
DW, DH = 6.5, 14.0                                                          # door half width, height
SLOT = 1.0                                                                  # the leaf's slot in the wall
ZE = 202.0                                                                  # the window wall
LOW = -28.0                                                                 # the observation bay's dropped ceiling (18 tall)
WIN = (-18.0, 18.0, F + 4.0, F + 13.0)
DOOR2 = (187.0, 195.0)                                                      # decon door, -X wall (z span), 12 tall
D2H = 12.0
VENT = (1.0, 166.0)                                                         # where the Subject drops from (airlock ceiling)
CAT = F + 12.0                                                              # the bay catwalks' deck
HX = 7.5                                                                    # the hoist runway's x (off the walk-in line)
LT = lambda b=.5, s=0: S('tile', base=b * .8, up=.06, jit=.03, seed=s)      # lab white gone grey-brown with years of nobody
HZ = lambda b=.7, s=0: S('brass', base=b, up=.04, jit=.02, seed=s)          # hazard yellow (the brass ramp's light end, dull)
RD = lambda b=.8, s=0: S('red', base=b, up=0, jit=0, seed=s)                # lamp lenses only (Neon in Roblox)
FR = lambda b=.86, s=0: S('tile', base=b, up=.03, jit=.03, seed=s)          # frost, ice (tile, not the glass ramp: that goes see-through)
SS = lambda b=.5, s=0: S('steel', base=b * .5, up=.15, jit=.02, seed=s)                                      # stainless (the airlock), a touch brighter than ST
DK = lambda b=.1, s=0: S('iron', base=b, up=.05, jit=.01, seed=s)           # rubber seals, the dark of a sump


def wall(P, side, c):
    """a wall face at coordinate c: local (u, y, -d) = d studs out into the room, (u, y, +t) = into the wall"""
    return {'N': lambda: At(P, 0, 0, c, 0), 'S': lambda: At(P, 0, 0, c, 180), 'W': lambda: At(P, c, 0, 0, -90), 'E': lambda: At(P, c, 0, 0, 90)}[side]()


U = {'N': lambda x, z: x, 'S': lambda x, z: -x, 'W': lambda x, z: z, 'E': lambda x, z: -z}   # world -> u on that wall


def rects(u0, u1, y0, y1, holes):
    """a face (u, y) minus rectangular holes -> rectangles"""
    us = sorted({u0, u1} | {h[i] for h in holes for i in (0, 1) if u0 < h[i] < u1}); out = []
    for a, b in zip(us, us[1:]):
        m = (a + b) / 2; ys = [(y0, y1)]
        for h in holes:
            if h[0] < m < h[1]: ys = [q for p, r in ys for q in ((p, min(r, h[2])), (max(p, h[3]), r)) if q[1] - q[0] > .05]
        out += [(a, b, p, r) for p, r in ys]
    return out


def backing(a, u0, u1, y0, y1, t, holes, sh):
    for p, q, r, s in rects(u0, u1, y0, y1, holes): a.b((q - p, s - r, t), ((p + q) / 2, (r + s) / 2, t / 2), sh)


def stripes(a, u0, u1, y0, y1, d0, d1, k=.55):
    """hazard stripes at 45 deg on a face rectangle, d0..d1 out from it (each a convex hull)"""
    for i in range(int((u1 - u0 + y1 - y0) / k) + 2):
        s = u0 - (y1 - y0) + i * k; poly = _clip([(s, y0), (s + k, y0), (s + k + (y1 - y0), y1), (s + (y1 - y0), y1)], u0, y0, u1, y1)
        if len(poly) >= 3: hx(a, [(u, y, -d) for u, y in poly for d in (d0, d1)], worn(i, u0 + y0))


def worn(i, seed, y=.72, scuff=.18):
    """hazard paint after years: black bands stay, yellow ones scuffed duller or chipped back to the steel"""
    if not i % 2: return IR(.16)
    r = random.Random(int(seed * 31) + i).random()
    return ST(.3) if r < .1 else HZ(y * .62) if r < .1 + scuff + .12 else HZ(y)


def floor_stripes(a, x0, x1, z0, z1, k=.6):
    for i in range(int((x1 - x0 + z1 - z0) / k) + 2):
        s = x0 - (z1 - z0) + i * k; poly = _clip([(s, z0), (s + k, z0), (s + k + (z1 - z0), z1), (s + (z1 - z0), z1)], x0, z0, x1, z1)
        if len(poly) >= 3: hx(a, [(x, F + h, z) for x, z in poly for h in (.0, .06)], worn(i, x0 + z0, .62, .3))


def module(a, u, y, w, h, face, rng, frame=None, d=0.0, b=None, st=None):
    """a panel: raised frame bars + an inset plate ~18% darker + four bolts (the depth the user asked for); st = damage"""
    b = b if b is not None else rng.uniform(.4, .54); fr = frame or face(min(.95, b * 1.2)); t = .16
    st = st if st is not None else rng.choice(['ok'] * 14 + ['holes', 'claw', 'dent'])
    for (uu, yy, ww, hh) in ((u, y + h / 2 - .1, w, .2), (u, y - h / 2 + .1, w, .2), (u - w / 2 + .1, y, .2, h - .4), (u + w / 2 - .1, y, .2, h - .4)):
        a.b((ww, hh, t), (uu, yy, -d - t / 2), fr, .03)
    bolts(a, [(u + e * (w / 2 - .1), y + f * (h / 2 - .1), -d - t) for e in (-1, 1) for f in (-1, 1)], ST(.55), .06, .04)
    pw, ph = w - .4, h - .4
    if st == 'gone':                                                        # torn off: the dark cavity, studs, insulation, a pipe
        a.b((pw, ph, .04), (u, y, -d + .1), DK(.05))
        for e in (-.3, .3): a.b((.12, ph, .3), (u + e * pw, y, -d - .05), ST(.3))
        a.b((pw * .52, ph * .9, .3), (u, y + ph * .02, -d - .04), CV(.5), .12); a.b((pw * .3, ph * .5, .22), (u + pw * .2, y - ph * .2, -d - .12), CV(.44), .1)   # insulation batts
        a.t([(u - pw / 2 + .1, y - ph * .2, -d - .26), (u + pw / 2 - .1, y - ph * .15, -d - .26)], .09, RB(.32), 6)
        for e in (-1, 1): hx(a, [(u + e * pw / 2, y + ph / 2 * f, -d - z) for f in (-1, 1) for z in (0, .06)] + [(u + e * (pw / 2 - .25), y + ph * .1, -d - .2)], face(b * .9))   # torn lips left in the frame
        return
    if st == 'bent':
        a.b((pw, ph * .55, .08), (u, y - ph * .22, -d - .04), face(b), .02)
        hx(a, [(u + e * pw / 2, y + ph * .06, -d - z) for e in (-1, 1) for z in (0, .08)] + [(u - pw / 2, y + ph / 2, -d - .6), (u + pw / 2, y + ph / 2, -d - 1.1), (u + pw / 2 - .06, y + ph / 2, -d - 1.02)], face(b * .92))
        a.b((pw, ph * .4, .04), (u, y + ph * .3, -d + .1), DK(.05)); return
    a.b((pw, ph, .08), (u, y, -d - .04), face(b), .02)
    if st == 'dent': hx(a, [(u + rng.uniform(-.2, .2) * pw + math.cos(k) * r * pw * .2, y + math.sin(k) * r * ph * .2, -d - .085 + (r < .5) * .03) for k in range(0, 7) for r in (.3, 1)], face(b * .8))
    if st == 'holes':                                                       # a burst of rounds: dark holes in a lighter ring
        cx, cy = u + rng.uniform(-.25, .25) * pw, y + rng.uniform(-.25, .25) * ph
        for k in range(rng.randint(3, 6)):
            x, yy = cx + rng.uniform(-.5, .5), cy + rng.uniform(-.5, .5); a.c(.1, .02, (x, yy, -d - .085), face(b * 1.35), 8, FWD); a.c(.055, .03, (x, yy, -d - .09), DK(.03), 6, FWD)
    if st == 'claw': claw(a, u + rng.uniform(-.15, .15) * pw, y, min(pw, ph) * .8, -d - .085, rng)


def claw(a, u, y, L, z, rng, n=3):
    """three raking slashes, steel bright at the torn lips (the Subject was in here)"""
    t = math.radians(rng.uniform(55, 75))
    for k in range(n):
        o = (k - (n - 1) / 2) * .28; x0, y0 = u + o * math.sin(t) - math.cos(t) * L / 2, y - o * math.cos(t) - math.sin(t) * L / 2
        x1, y1 = x0 + math.cos(t) * L * rng.uniform(.8, 1), y0 + math.sin(t) * L * rng.uniform(.8, 1); m = ((x0 + x1) / 2, (y0 + y1) / 2)
        hx(a, [(x0, y0, z), (x1, y1, z), (m[0] - .05 * math.sin(t), m[1] + .05 * math.cos(t), z), (m[0] + .05 * math.sin(t), m[1] - .05 * math.cos(t), z), (m[0], m[1], z + .03)], DK(.03))
        hx(a, [(x0 + .02, y0, z - .005), (x1, y1 + .02, z - .005), (m[0] + .09 * math.sin(t), m[1] - .09 * math.cos(t), z - .005), (m[0], m[1], z - .02)], ST(.62))


def panel(a, u, y, rng, kind='lock', d=0.0):
    """a control panel worth a close look: hooded steel box, bezel-ringed pilot lamps (one lit red, one amber, one dead), a
    mushroom stop on its yellow collar, a key switch, three guarded toggles, a cracked status screen, blank label plates,
    the conduit down to a junction box; kind 'keypad': 12 raised keys + a card slot instead of the toggles"""
    W, H, D = 1.7, 2.6, .42; z = -d
    a.b((W, H, D), (u, y, z - D / 2), IR(.24), .06); a.b((W - .24, H - .24, .05), (u, y, z - D - .02), IR(.17))
    hx(a, [(u + e * (W / 2 + .06), y + H / 2 + f, z - g) for e in (-1, 1) for f, g in ((0, 0), (0, D + .5), (.18, 0))], IR(.28))    # rain hood
    for e in (-1, 1): bolts(a, [(u + e * (W / 2 - .12), y + f * (H / 2 - .12), z - D - .02) for f in (-1, 1)], ST(.55), .05, .04)
    zf = z - D - .05; top = y + H / 2 - .45
    for i, sh in enumerate((RD(.85), HZ(.8), DK(.15))):                                     # pilot lamps
        x = u - .5 + i * .5; a.c(.15, .06, (x, top, zf), ST(.6), 12, FWD); a.add(at(lathe([(0, 0), (.11, 0), (.11, .06), (.07, .13), (0, .15)], 10), (x, top, zf - .06), FWD), sh, True)
    a.b((1.2, .7, .04), (u, top - .65, zf - .02), DK(.04)); a.b((1.3, .8, .03), (u, top - .65, zf), ST(.4))                     # screen + frame
    for k in range(3): hx(a, [(u - .3 + k * .25, top - .45, zf - .045), (u - .2 + k * .2, top - .9, zf - .045), (u - .18 + k * .2, top - .9, zf - .05)], ST(.55))
    for k in range(2): a.b((.5, .12, .03), (u - .3 + k * .6, top - 1.12, zf - .015), LT(.75))                                     # label plates (no text)
    yb = y - H / 2 + .55
    if kind == 'keypad':
        for q in range(12): a.b((.2, .16, .08), (u - .5 + (q % 3) * .26, yb + .55 - (q // 3) * .21, zf - .04), ST(.48), .02)
        a.b((.35, .7, .12), (u + .45, yb + .3, zf - .06), IR(.3), .03); a.b((.05, .5, .05), (u + .45, yb + .35, zf - .12), DK(.03))
    else:
        a.b((.55, .55, .04), (u - .35, yb + .25, zf - .02), HZ(.72)); a.c(.17, .12, (u - .35, yb + .25, zf - .06), ST(.5), 12, FWD)       # stop: collar, stem, mushroom
        a.add(at(lathe([(0, 0), (.24, 0), (.26, .06), (.22, .14), (0, .16)], 14), (u - .35, yb + .25, zf - .12), FWD), RD(.5), True)
        for q in range(3):
            x = u + .1 + q * .2; a.b((.16, .3, .06), (x, yb + .45, zf - .03), ST(.4)); a.c(.03, .22, (x, yb + .45, zf - .05), ST(.7), 6, (-90 + (40 if q != 1 else -40), 0, 0))
        a.c(.11, .08, (u + .35, yb - .1, zf - .04), ST(.6), 10, FWD); a.b((.02, .1, .03), (u + .35, yb - .1, zf - .09), DK(.03))         # key switch
    a.t([(u + .4, y - H / 2, z - .2), (u + .4, y - H / 2 - .6, z - .2), (u + .45, F + 1.3, z - .2)], .07, IR(.3), 6)
    a.b((.6, .7, .35), (u + .45, F + 1.0, z - .18), IR(.22), .04); bolts(a, [(u + .45 + e * .2, F + 1.0, z - .36) for e in (-1, 1)], ST(.55), .04, .03)


def lamp(a, u, y, lens, d=0.0):
    """a caged red emergency lamp on a wall frame"""
    a.b((.9, 1.1, .4), (u, y, -d - .2), IR(.3), .05); a.add(at(lathe([(0, 0), (.36, 0), (.36, .3), (.26, .55), (0, .62)], 12), (u, y, -d - .4), FWD), lens, True)
    for k in range(3):
        t = math.radians(k * 60 + 30); a.t([(u + math.cos(t) * g, y + math.sin(t) * g, -d - .4 - h) for g, h in ((.46, .05), (.4, .5), (0, .7), (-.4, .5), (-.46, .05))], .04, ST(.5), 5)


def beacon(a, u, y, lens):
    """ONE wall beacon per room (lessons/vfx): plate flat on the wall, dome into the room (its light spins in World/LabZ1FX)"""
    a.b((1.5, 1.5, .2), (u, y, -.1), IR(.3), .05); a.c(.6, .35, (u, y, -.2), ST(.4), 14, FWD)
    a.add(at(lathe([(0, 0), (.55, 0), (.55, .45), (.42, .8), (0, .92)], 16), (u, y, -.55), FWD), lens, True)
    for k in range(4): t = k * math.pi / 2 + .4; a.t([(u + math.cos(t) * .62, y + math.sin(t) * .62, -.55), (u + math.cos(t) * .5, y + math.sin(t) * .5, -1.35), (u, y, -1.5)], .04, ST(.5), 5)


def gauge_cluster(a, u, y, rng, n=3):
    a.b((n * .95 + .4, 1.4, .18), (u, y, -.09), ST(.34), .04)
    for i in range(n): dial(At(a.P, *a.pt(u - (n - 1) * .475 + i * .95, y + .1, -.18), a.yaw), 0, 0, 0, .34, rng, ST(.5))
    a.t([(u + n * .5, y - .5, -.25), (u + n * .5 + .5, y - 1.0, -.25), (u + n * .5 + .5, F + 1.0, -.25)], .08, IR(.3), 6)



# ------------------------------------------------------------------ small services (v3: "lacking detail on small props like dials and wires")
WIRE = (lambda: IR(.16), lambda: IR(.24), lambda: CV(.22), lambda: IR(.12), lambda: HZ(.5), lambda: CV(.3))


def jbox(a, u, y, rng, d=0.0, w=.8, h=1.0, lid=None):
    """a junction / pull box: cast body, lid on four screws, a gland under it; lid 'open' = swung on its hinge, wires out"""
    D = .38; z = -d; a.b((w, h, D), (u, y, z - D / 2), IR(rng.uniform(.2, .3)), .03)
    if lid == 'open':
        a.b((w - .1, h - .1, .04), (u, y, z - D + .03), DK(.05))
        a.b((.04, h - .06, w - .06), (u - w / 2 - .02, y, z - D - (w - .06) / 2), IR(.26), 0, (0, -20, 0))
        for k in range(3): a.t([(u - .2 + k * .2, y - .1, z - D + .05), (u - .25 + k * .25, y - h / 2 - .3, z - D - .25), (u - .2 + k * .3, y - h / 2 - .9 - k * .2, z - D - .15)], .035, WIRE[k](), 5)
    else:
        a.b((w - .08, h - .08, .05), (u, y, z - D - .02), IR(.27)); bolts(a, [(u + e * (w / 2 - .1), y + f * (h / 2 - .1), z - D - .05) for e in (-1, 1) for f in (-1, 1)], ST(.55), .04, .03)
        a.b((w * .55, .14, .02), (u, y + h * .22, z - D - .06), LT(.72))
    a.c(.1, .14, (u, y - h / 2 - .07, z - D / 2), ST(.5), 8)


def run(a, u0, u1, y, d=.25, r=.09, sh=None, every=1.6, ends=True):
    """a conduit along a wall: couplings every few studs, saddle straps, both ends elbowed into the wall"""
    sh = sh or IR(.3); z = -d - r
    pts = ([(u0, y, -.02), (u0, y, z + .2), (u0 + .2, y, z)] if ends else [(u0, y, z)]) + ([(u1 - .2, y, z), (u1, y, z + .2), (u1, y, -.02)] if ends else [(u1, y, z)])
    a.t(pts, r, sh, 6)
    for k in range(1, int((u1 - u0) / every)):
        u = u0 + k * every; a.b((.1, r * 2 + .1, d + r + .05), (u, y, -(d + r + .05) / 2), ST(.42))
        if k % 2: a.c(r * 1.35, .22, (u + every / 2, y, z), ST(.38), 6, (0, 0, 90))


def drop(a, u, y0, y1, d=.25, r=.07, sh=None):
    sh = sh or IR(.3); a.t([(u, y0, -d - r), (u, y1, -d - r)], r, sh, 6)
    for y in [y0 + (y1 - y0) * f for f in (.3, .75)]: a.b((r * 2 + .1, .1, d + r), (u, y, -(d + r) / 2), ST(.42))


def loom(a, u0, u1, y, rng, d=.5, n=4, every=2.4, loose=True):
    """a wire loom on J-hooks: n cables sagging between hooks, now and then one cut and hanging"""
    m = max(1, round((u1 - u0) / every)); hs = [u0 + (u1 - u0) * k / m for k in range(m + 1)]
    for u in hs: a.b((.08, .08, d + .1), (u, y + .1, -(d + .1) / 2), ST(.4)); a.b((.08, .3, .08), (u, y - .05, -d - .1), ST(.4))
    for i in range(n):
        r = rng.uniform(.035, .07); sh = WIRE[(i + int(u0 * 7)) % len(WIRE)](); dz = -d + .05 - i * .09; pts = []
        for k in range(m):
            sag = rng.uniform(.18, .5) * (hs[k + 1] - hs[k]) / 2.4
            for f in (0, .25, .5, .75):
                u = hs[k] + (hs[k + 1] - hs[k]) * f; pts.append((u, y + r - i * .015 - sag * 4 * f * (1 - f), dz))
        pts.append((hs[-1], y + r, dz)); a.t(pts, r, sh, 5)
    if loose and m > 2 and rng.random() < .5:
        k = rng.randrange(m); u = (hs[k] + hs[k + 1]) / 2
        a.t([(u, y, -d + .1), (u + .2, y - .9, -d - .1), (u + .05, y - 1.8, -d - .05), (u + .3, y - 2.2, -d - .2)], .05, WIRE[k % len(WIRE)](), 5)


def switchbox(a, u, y, rng, d=.0):
    a.b((.5, .75, .32), (u, y, -d - .16), IR(.28), .03); a.b((.18, .3, .1), (u, y + .05, -d - .36), ST(.4))
    a.b((.07, .32, .07), (u, y + .05 + rng.choice((.12, -.12)), -d - .48), ST(.6), 0, (rng.choice((25, -25)), 0, 0))
    a.b((.4, .12, .02), (u, y - .27, -d - .33), LT(.72))


def placard(a, u, y, rng, d=.0, w=1.2, h=.8):
    """a warning sign with no words: yellow plate, black border, a pale panel, four rivets; some bent at a corner"""
    tilt = rng.choice((0, 0, 4, -6)); a.b((w, h, .04), (u, y, -d - .02), IR(.14), 0, (0, 0, tilt))
    a.b((w - .1, h - .1, .03), (u, y, -d - .05), HZ(rng.uniform(.5, .7)), 0, (0, 0, tilt)); a.b((w * .45, h * .5, .02), (u - w * .15, y, -d - .07), LT(.7), 0, (0, 0, tilt))
    hx(a, [(u + w * .2 + p, y + q, -d - .07) for p, q in ((-.18, -.2), (.18, -.2), (0, .18))], IR(.14))


def breaker(a, u, y, rng, d=.0):
    """a breaker cabinet, its door hanging open: two columns of breakers (a few tripped), the cable glands on top"""
    W, H, D = 1.6, 2.4, .45; z = -d; a.b((W, H, D), (u, y, z - D / 2), IR(.24), .04); a.b((W - .16, H - .16, .04), (u, y, z - D + .03), DK(.06))
    for c in (-1, 1):
        a.b((.42, H - .5, .06), (u + c * .36, y, z - D + .07), ST(.36))
        for k in range(8): yy = y + H / 2 - .45 - k * .23; a.b((.3, .16, .1), (u + c * .36, yy, z - D + .12), ST(.5)); a.b((.06, .08, .08), (u + c * .36, yy + (.03 if (k * 3 + c) % 7 else -.03), z - D + .2), DK(.1) if (k + c) % 5 else HZ(.7))
    a.b((.05, H - .04, W - .04), (u - W / 2 - .03, y, z - D - (W - .04) / 2 * .9), IR(.26), 0, (0, -25, 0))
    for k in range(3): a.c(.09, .18, (u - .4 + k * .4, y + H / 2 + .09, z - D / 2), ST(.5), 8)


def intercom(a, u, y, rng, d=.0):
    """a wall intercom: grille box, call button, the handset off its hook on a stretched coil"""
    a.b((.8, 1.1, .3), (u, y, -d - .15), IR(.3), .04)
    for k in range(5): a.b((.5, .04, .04), (u, y + .3 - k * .1, -d - .31), DK(.06))
    a.c(.08, .06, (u, y - .25, -d - .32), RD(.5) if rng.random() < .3 else ST(.55), 8, FWD)
    a.b((.15, .6, .18), (u + .5, y, -d - .12), IR(.2), .04)
    hy = y - 2.6 + rng.uniform(-.4, .4); a.b((.16, .7, .2), (u + .7, hy, -d - .3), IR(.18), .04, (0, 0, 20))
    pts = [(u + .5 + math.sin(t) * .06 * 0 + .04 * math.cos(t * 6), y - .3 - t * (y - .6 - hy) / 6.3, -d - .2 + .06 * math.sin(t * 6)) for t in [k * .21 for k in range(31)]]
    a.t(pts, .025, DK(.1), 4)


def valve(a, u, y, d, r, rng):
    """a gate valve on a run of pipe: flanged body, bonnet, stem and the handwheel"""
    z = -d; a.c(r * 1.9, .14, (u - .3, y, z), IR(.3), 10, (0, 0, 90)); a.c(r * 1.9, .14, (u + .3, y, z), IR(.3), 10, (0, 0, 90))
    a.add(at(sphere(r * 1.6, 10, 6), (u, y, z)), IR(.28), True); a.c(r * .9, r * 2.6, (u, y, z), IR(.3), 8)
    a.c(.04, .5, (u, y + r * 2.6, z), ST(.6), 6); wheel(a, u, y + r * 2.6 + .5, z, .36, HZ(.55) if rng.random() < .5 else IR(.3))


def gauges(a, u, y, rng, d=.0, n=2):
    a.b((n * .95 + .3, 1.3, .16), (u, y, -d - .08), ST(.34), .04)
    for i in range(n): dial(At(a.P, *a.pt(u - (n - 1) * .475 + i * .95, y + .05, -d - .16), a.yaw), 0, 0, 0, .34, rng, ST(.5))


def services(a, u0, u1, y, rng, d0=.0, holes=(), drop_to=None, kinds=None, every=(6.5, 9.0), loom_n=3, loom_up=.75):
    """the dense layer every wall a player faces gets (Sub-Level B count): a conduit with junction boxes, a loom above it on
    hooks, and from the boxes drops to a device each (switch / dials / placard / breaker / intercom / open box);
    drop_to = the device height (None: devices hang 1.6 under the run)"""
    kinds = kinds or ('switch', 'gauges', 'placard', 'switch', 'intercom', 'breaker', 'open', 'gauges')
    for p, q in cut(u0, u1, list(holes)):
        if q - p < 1.2: continue
        run(a, p, q, y, d=d0 + .25); loom(a, p + .2, q - .2, y + loom_up, rng, d0 + .55, loom_n)
        u = p + rng.uniform(.9, 1.6)
        while u < q - .9:
            kind = kinds[rng.randrange(len(kinds))]
            lid = 'open' if kind == 'open' else None
            jbox(a, u, y, rng, d0 + .12, lid=lid)
            yd = drop_to if drop_to is not None else y - 1.9
            if kind not in ('open',) and y - yd > 1.0:
                ytop = {'switch': yd + .38, 'gauges': yd + .65, 'placard': yd + .4, 'intercom': yd + .55, 'breaker': yd + 1.2}[kind]
                drop(a, u, y - .55, ytop, d0 + .2)
                if kind == 'switch': switchbox(a, u, yd, rng, d0)
                elif kind == 'gauges': gauges(a, u, yd, rng, d0)
                elif kind == 'placard': placard(a, u, yd, rng, d0)
                elif kind == 'intercom': intercom(a, u, yd, rng, d0)
                elif kind == 'breaker': breaker(a, u, yd - .1, rng, d0)
            u += rng.uniform(*every)


def pendant(a, x, y, z, rng, state='ok'):
    """a high-bay lamp on a rod from the slab (v2, user 2026-12-18: the first one z-fought - a closed disc 0.02 under a second
    shell - and read "disjointed"): ONE enamel dome with real thickness (a closed lathe, no stacked shells), the cap, socket +
    bulb, a four-wire guard from the rim to a ring under the bulb, the power cable taped to the rod. y = the cap's top.
    'broken' = dead bulb, one guard wire sprung; 'hang' = it swings 20 deg off one bracket"""
    tl = math.radians(20 if state == 'hang' else 0); yaw = rng.uniform(0, 90)
    def P_(px, py, pz):                                                                 # lamp space (cap top = origin) -> world
        cy, sy = math.cos(tl), math.sin(tl); py, pz = py * cy - pz * sy, py * sy + pz * cy
        cw, sw = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); return (x + px * cw + pz * sw, y + py, z - px * sw + pz * cw)
    rot = (math.degrees(tl), yaw, 0)
    a.add(at(lathe([(0, .8), (.3, .78), (.5, .62), (1.2, .04), (1.32, 0), (1.3, .1), (.95, .5), (.42, .98), (0, 1.1)], 18), P_(0, -1.36, 0), rot), LT(.5), True)   # the dome, thick
    a.add(at(cyl(.28, .26, 12, 0), P_(0, -.13, 0), rot), IR(.3), True)                                                   # cap
    a.add(at(cyl(.16, .3, 10, 0), P_(0, -.71, 0), rot), IR(.24), True)                                     # socket
    a.add(at(sphere(.3, 12, 8), P_(0, -1.11, 0), rot), DK(.12) if state == 'broken' else GL(.5), True)    # bulb
    yr = -1.36 - .62
    for k in range(4):
        t = k * math.pi / 2 + .4; c, s_ = math.cos(t), math.sin(t); bend = .35 if (state == 'broken' and k == 1) else 0
        a.t([P_(c * (1.26 + bend * f * 2) * (1 - f) ** .8 + c * .28 * f, -1.32 + (yr + 1.32) * math.sin(f * math.pi / 2), s_ * (1.26 + bend * f * 2) * (1 - f) ** .8 + s_ * .28 * f) for f in [q / 6 for q in range(7)]], .03, ST(.5), 4)
    a.t([P_(math.cos(t) * .28, yr, math.sin(t) * .28) for t in [q * math.tau / 10 for q in range(11)]], .03, ST(.5), 4)
    top = P_(0, 0, 0); a.b((.7, .14, .7), (top[0], TOP - .07, top[2]), IR(.3))
    a.t([top, (top[0], TOP - .1, top[2])], .05, ST(.45), 6)                                                              # the rod, straight up to the slab
    a.t([(top[0] + .09, top[1], top[2]), (top[0] + .09, TOP - .12, top[2])], .03, DK(.12), 4)
    for f in (.25, .5, .75): a.c(.1, .08, (top[0] + .04, top[1] + (TOP - top[1]) * f, top[2]), DK(.1), 6)               # tape round rod + cable



def chain(a, x, y0, y1, z, sh, pitch=.34):
    """a run of oval links, each turned 90 deg to the last"""
    for k in range(max(1, int((y0 - y1) / pitch))):
        yc = y0 - pitch / 2 - k * pitch
        pts = [((x + .1 * math.cos(t), yc + .2 * math.sin(t), z) if k % 2 else (x, yc + .2 * math.sin(t), z + .1 * math.cos(t))) for t in [q * math.tau / 8 for q in range(9)]]
        a.t(pts, .035, sh, 4)


def crate(P, x, z, yaw, rng, h0=0.0, S_=4.0, lid=False):
    """a shipping crate with depth (user 2026-12-18: "texturising and depth on ... boxes"): plank faces with dark seams,
    a frame board proud round every edge, a diagonal brace on two faces, steel corner caps, rope handles, a stencil plate;
    lid = the lid slid half off, the straw packing showing"""
    c = At(P, x, F + h0, z, yaw); h = S_ / 2; t = .16; wd = CV(.3 + rng.uniform(-.03, .03))
    c.b((S_ - .1, S_ - .1, S_ - .1), (0, h, 0), CV(.24))
    for f in range(4):
        q = At(P, *c.pt(0, 0, 0), yaw + f * 90)
        for k in range(1, 5): q.b((.05, S_ - .5, .04), (-h + k * S_ / 5, h, -h + .02), DK(.08))                           # plank seams
        for y in (.18, S_ - .18): q.b((S_, .36, t), (0, y, -h - t / 2 + .02), wd)                                            # frame rails
        for u in (-h + .18, h - .18): q.b((.36, S_ - .72, t), (u, h, -h - t / 2 + .02), wd)
        if f % 2 == 0: hx(q, [(-h + .35, .45, -h - .02), (-h + .7, .36, -h - .02), (h - .35, S_ - .45, -h - .02), (h - .7, S_ - .36, -h - .02), (-h + .35, .45, -h - .14), (h - .35, S_ - .45, -h - .14)], wd)
        else:
            q.b((1.5, .9, .03), (0, h + .4, -h - .03), HZ(.5)); q.b((1.1, .2, .02), (0, h + .4, -h - .05), IR(.12)); q.b((.5, .2, .02), (-.3, h + .1, -h - .05), IR(.12))
            q.t([(-.45, h + .9, -h - .05), (-.3, h + .6, -h - .25), (.3, h + .6, -h - .25), (.45, h + .9, -h - .05)], .05, CV(.5), 5)
    for e in (-1, 1):
        for f in (-1, 1):
            for y in (.15, S_ - .15): c.b((.4, .3, .4), (e * (h - .1), y, f * (h - .1)), IR(.3), .03)
    if lid:
        c.b((S_ - .6, .08, S_ - .6), (0, S_ - .02, 0), CV(.5, 7)); c.b((S_, .2, S_), (.9, S_ + .12, -.5), wd, .03, (0, 14, 3))
    else:
        for u in (-1.2, 0, 1.2): c.b((.36, t, S_), (u, S_ + .06, 0), wd)


def drum(P, x, z, rng, sh, tipped=False, yaw=0.0):
    """a 55-gallon drum: rolled chimes top and bottom, two rolling hoops, the lid with its two bungs; tipped = on its side"""
    rot = (0, yaw, 90) if tipped else (0, yaw, 0); o = (x, F + (1.0 if tipped else 0), z)
    P_ = At(P, *o, 0)
    P_.add(at(lathe([(0, 0), (.95, 0), (1.0, .08), (.97, .16), (.97, 1.0), (1.02, 1.06), (.97, 1.12), (.97, 2.0), (1.02, 2.06), (.97, 2.12), (.97, 2.86), (1.0, 2.94), (.95, 3.0), (0, 3.0)], 16), (1.5 if tipped else 0, 0, 0), rot), sh, True)                                                   # tipped: the axis lies along x, centred, resting on the floor
    if not tipped:
        for e in ((.5, .2), (-.45, -.3)): P_.c(.12, .08, (e[0], 3.03, e[1]), ST(.45), 8)


# ------------------------------------------------------------------ the bore + the vault's mechanism on its inner face
def bore():
    """the vault's throat: riveted liner + ribs, the deck; on the room face the collar with the 12 bolt receivers the door's
    bolts drive into, two hydraulic pumps that work them, their pipes and gauges"""
    P = Prop(N_ + 'LabBore'); a = At(P, 0, 0, 0); n = 32; ymin = F + 1.5; rng = random.Random(5)
    def band(z0, z1, r0, r1, sh):
        for k in range(n):
            t0, t1 = k * math.tau / n, (k + 1) * math.tau / n
            if CY + math.sin(t0) * r0 < ymin and CY + math.sin(t1) * r0 < ymin: continue
            hx(a, [(CX + math.cos(t) * r, max(ymin, CY + math.sin(t) * r), z) for t in (t0, t1) for r in (r0, r1) for z in (z0, z1)], sh)
    band(ZB0 - .1, ZB1, R, R + .5, ST(.34))
    for z in (ZB0 + .6, ZB0 + 1.9, ZB0 + 3.2, ZB0 + 4.5, ZB0 + 5.8):
        band(z - .18, z + .18, R - .24, R, ST(.42))
        for k in range(n):
            t = (k + .5) * math.tau / n; y = CY + math.sin(t) * (R - .26)
            if y > ymin + .3: a.c(.06, .05, (CX + math.cos(t) * (R - .26), y, z), ST(.56), 6, (0, 0, math.degrees(t) + 90))
    w = math.sqrt(R * R - (CY - ymin) ** 2)
    for sx in (-1, 1): a.b((.5, ymin - F, ZB1 - ZB0), (sx * (w + .25), (F + ymin) / 2, (ZB0 + ZB1) / 2), ST(.3))
    a.b((2 * w + 1, .3, ZB1 - ZB0), (0, F - .15, (ZB0 + ZB1) / 2), IR(.2))
    for i in range(int((ZB1 - ZB0) / .5)): a.b((2 * w - .1, .06, .14), (0, F + .03, ZB0 + .25 + i * .5), ST(.34 + (i % 3) * .02))
    a.t([(-w + .3, ymin + .4, ZB0 + .2), (-w + .3, ymin + .4, ZB1 - .2)], .16, IR(.3), 8)
    for k in range(5): a.t([(w - .3, ymin + .3 + k * .12, ZB0 + .2), (w - .3 - (k % 2) * .05, ymin + .25 + k * .12, (ZB0 + ZB1) / 2), (w - .3, ymin + .3 + k * .12, ZB1 - .2)], .05, WIRE[k % 6](), 5)   # a loom along the other foot
    m = 48                                                                                                                  # the collar (room face)
    for k in range(m):
        t0, t1 = k * math.tau / m, (k + 1) * math.tau / m
        if CY + math.sin(t0) * R < F + .2 and CY + math.sin(t1) * R < F + .2: continue
        for r0, r1, d0, d1, sh in ((R, R + 1.7, 0, .55, ST(.38)), (R + 1.7, R + 2.5, 0, .3, (HZ(.68) if k % 4 < 2 else IR(.16)))):
            hx(a, [(CX + math.cos(t) * r, max(F, CY + math.sin(t) * r), ZB1 + d) for t in (t0, t1) for r in (r0, r1) for d in (d0, d1)], sh)
    for k in range(12):                                                                                                     # bolt receivers: block, socket, gusset, its own lube line
        t = k * math.tau / 12 + math.tau / 24; x, y = CX + math.cos(t) * (R + 1.0), CY + math.sin(t) * (R + 1.0)
        if y < F + 1.2: continue
        rot = (0, 0, math.degrees(t)); a.b((1.5, 1.1, .9), (x, y, ZB1 + .95), ST(.3), .08, rot)
        a.c(.48, .1, (x, y, ZB1 + 1.4), ST(.5), 12, (90, 0, 0)); a.c(.36, .12, (x, y, ZB1 + 1.42), DK(.05), 12, (90, 0, 0))
        xo, yo = CX + math.cos(t) * (R + 2.0), CY + math.sin(t) * (R + 2.0)
        hx(a, [(xo + math.cos(t) * e, yo + math.sin(t) * e, ZB1 + z) for e in (-.5, .6) for z in (.55, .6)] + [(xo - math.cos(t) * .5, yo - math.sin(t) * .5, ZB1 + 1.35)], ST(.34))
        a.c(.08, .2, (x + math.cos(t) * .55, y + math.sin(t) * .55, ZB1 + 1.45), BS(.5), 6, (90, 0, 0))
    for s in (-1, 1):                                                                                                       # the pumps: base, tank, motor, pipes to the collar
        x = s * 12.4; a.b((3.4, .5, 2.6), (x, F + .25, ZB1 + 1.5), IR(.22), .06)
        a.add(at(lathe([(0, 0), (1.05, 0), (1.15, .2), (1.15, 2.8), (1.0, 3.1), (0, 3.2)], 18), (x, F + .5, ZB1 + 1.5)), SS(.46), True)
        mx = x - s * 1.8; a.c(.7, 1.6, (mx + .8, F + 1.3, ZB1 + 1.5), IR(.34), 14, (0, 0, 90))
        for q in range(5): a.c(.76, .08, (mx + .7 - q * .32, F + 1.3, ZB1 + 1.5), IR(.2), 14, (0, 0, 90))
        dial(At(P, x, F + 3.0, ZB1 + .38, 180), 0, 0, 0, .3, rng, ST(.5))
        y0 = F + 3.7; xs = s * (R + 2.2)
        a.t([(x, y0, ZB1 + 1.5), (x, y0 + 1.6, ZB1 + 1.5), (x - s * .6, y0 + 2.2, ZB1 + 1.2), (xs, y0 + 2.2, ZB1 + 1.0)], .17, IR(.34), 8)
        a.t([(x + s * .5, y0, ZB1 + 1.8), (x + s * .5, y0 + 5.0, ZB1 + 1.8), (x - s * .4, y0 + 6.2, ZB1 + 1.4), (s * (R + 1.6), CY + 6.6, ZB1 + 1.3)], .13, IR(.3), 8)
        for yy in (y0 + 1.0, y0 + 4.0): a.c(.24, .3, (x + s * .5, yy, ZB1 + 1.8), ST(.5), 10)
        sw = At(P, 0, 0, ZB1, 180); switchbox(sw, -(x + s * 1.9), F + 4.2, rng, .15)                                         # its starter, the cable down to the motor
        a.t([(x + s * 1.9, F + 3.85, ZB1 + .4), (x + s * 1.9, F + 2.0, ZB1 + .5), (mx + .8 + s * .9, F + 1.6, ZB1 + 1.3)], .06, IR(.2), 5)
    return P


# ------------------------------------------------------------------ the receiving bay
def colm(a, x, z, h0, h1, sh=None, W=1.6, Dp=1.1):
    """a steel I-column (two flanges, web, base plate on four bolts, cap plate, a stiffener every 6 studs)"""
    sh = sh or ST(.36)
    for e in (-Dp / 2, Dp / 2): a.b((W, h1 - h0, .16), (x, (h0 + h1) / 2, z + e), sh)
    a.b((.14, h1 - h0, Dp), (x, (h0 + h1) / 2, z), sh)
    a.b((W + .6, .14, Dp + .8), (x, h0 + .07, z), IR(.22), .03); bolts(a, [(x + e * (W / 2 + .1), h0 + .16, z + f * (Dp / 2 + .25)) for e in (-1, 1) for f in (-1, 1)], ST(.5), .08, .1, (0, 0, 0))
    a.b((W + .3, .16, Dp + .3), (x, h1 - .08, z), sh)
    for y in range(int(h0) + 6, int(h1) - 1, 6):
        for e in (-1, 1): a.b((W / 2 - .1, .1, Dp - .3), (x + e * W / 4, y, z), ST(.4))


def girder(a, x0, x1, y, z, h=2.2, sh=None):
    sh = sh or ST(.32)
    a.b((x1 - x0, .18, 1.2), ((x0 + x1) / 2, y - .09, z), sh); a.b((x1 - x0, .18, 1.2), ((x0 + x1) / 2, y - h + .09, z), sh); a.b((x1 - x0, h - .3, .14), ((x0 + x1) / 2, y - h / 2, z), sh)
    for x in [x0 + 2.0 + k * 4.0 for k in range(int((x1 - x0 - 2) / 4.0))]:
        for e in (-1, 1): a.b((.1, h - .4, .5), (x, y - h / 2, z + e * .32), ST(.38))
        bolts(a, [(x + e * .3, y - h + .2, z + f * .45) for e in (-1, 1) for f in (-1, 1)], ST(.5), .05, .06, (0, 0, 0))


def catwalk(P, side, rng):
    """a steel walkway along a side wall at CAT: channel stringers, see-through bar grating, cantilever arms + knee braces off
    the columns, hanger rods to the slab, a three-rail guard with toe board, a cage ladder down at the airlock end"""
    a = At(P, 0, 0, 0); s = 1 if side == 'E' else -1; xw = s * (abs(XL) - 1.9); xi = s * (abs(XL) - 5.0); z0, z1 = ZB1 + .8, ZA0 - .8
    xm = (xw + xi) / 2; W = abs(xw - xi)
    for x in (xw, xi): a.b((.2, .6, z1 - z0), (x, CAT - .3, (z0 + z1) / 2), ST(.34))
    for k in range(7): a.b((.06, .4, z1 - z0), (xw - s * (.3 + k * W / 7.5), CAT - .2, (z0 + z1) / 2), ST(.38))
    for k in range(int((z1 - z0) / .6)): a.b((W, .06, .06), (xm, CAT - .03, z0 + .3 + k * .6), ST(.42))
    for z in (ZB1 + 1.2, (ZB1 + ZA0) / 2, ZA0 - 1.2):                                                                      # arms off the columns + braces
        ax0 = s * (abs(XL) - 1.8); a.b((abs(ax0 - xi) + .2, .5, .3), ((ax0 + xi) / 2, CAT - .85, z), ST(.3)); hx(a, [(s * (abs(XL) - 1.0), CAT - 4.0, z + e) for e in (-.12, .12)] + [(s * (abs(XL) - 1.0), CAT - 3.4, z + e) for e in (-.12, .12)] + [(xi + s * .4, CAT - 1.1, z + e) for e in (-.12, .12)] + [(xi + s * 1.0, CAT - 1.1, z + e) for e in (-.12, .12)], ST(.32))
    for z in [z0 + 4.0 + k * 8.0 for k in range(3)]: a.c(.07, TOP - CAT, (xi + s * .15, (CAT + TOP) / 2, z), ST(.5), 6); a.b((.5, .2, .5), (xi + s * .15, TOP - .1, z), IR(.3))
    lz = ZA0 - 3.4                                                                                                          # the ladder gap in the rail
    for z in [z0 + .1 + k * 2.0 for k in range(int((z1 - z0) / 2.0) + 1)]:
        if abs(z - lz) < 1.0: continue
        a.b((.14, 3.3, .14), (xi, CAT + 1.65, z), ST(.44))
    for y, r in ((CAT + 3.3, .08), (CAT + 2.1, .06), (CAT + 1.0, .06)):
        for p, q in cut(z0, z1, [(lz - .9, lz + .9)]): a.t([(xi, y, p), (xi, y, q)], r, HZ(.6) if y > CAT + 3 else ST(.42), 6)
    for p, q in cut(z0, z1, [(lz - .9, lz + .9)]): a.b((.06, .4, q - p), (xi, CAT + .2, (p + q) / 2), HZ(.5))
    lx = xi - s * .5                                                                                                        # ladder (v2, user: "they go up too far"): stiles stop at the deck,
    for e in (-.55, .55):                                                                                                   # goose-neck grab rails curl over onto it
        a.b((.14, CAT - F, .2), (lx, (F + CAT) / 2, lz + e), ST(.44))
        a.t([(lx, CAT - .2, lz + e), (lx, CAT + .9, lz + e), (lx + s * .25, CAT + 1.2, lz + e), (xi + s * .35, CAT + 1.2, lz + e), (xi + s * .6, CAT + .9, lz + e), (xi + s * .6, CAT + .05, lz + e)], .06, ST(.5), 6)
    for k in range(int((CAT - F - .5) / .9)): a.c(.05, 1.1, (lx, F + .7 + k * .9, lz), ST(.55), 6, (90, 0, 0))
    for k in range(3):
        y = CAT - 6.6 + k * 2.4
        a.t([(lx, y, lz - .7), (lx - s * 1.1, y, lz - .7), (lx - s * 1.4, y, lz), (lx - s * 1.1, y, lz + .7), (lx, y, lz + .7)], .05, ST(.45), 5)
    for e in (-.6, 0, .6): a.b((.08, 4.9, .08), (lx - s * (1.4 if e == 0 else 1.1), CAT - 4.15, lz + e), ST(.45))


def hoist(P, rng):
    """an overhead runway beam down the middle on hanger pairs, a trolley + chain block, the chain down to a hook and a sling"""
    a = At(P, HX, 0, 0); y = TOP - 3.4; z0, z1 = ZB1 + 2.4, ZA0 - 1.2
    a.b((1.0, .16, z1 - z0), (0, y, (z0 + z1) / 2), ST(.34)); a.b((1.0, .16, z1 - z0), (0, y - 1.3, (z0 + z1) / 2), ST(.34)); a.b((.14, 1.2, z1 - z0), (0, y - .65, (z0 + z1) / 2), ST(.32))
    for z in (z0 + .8, (z0 + z1) / 2, z1 - .8):
        for e in (-.35, .35): a.b((.12, TOP - y, .12), (e, (y + TOP) / 2, z), ST(.48))
        a.b((1.2, .12, .5), (0, y + .14, z), ST(.4))
    for zz in (z0 + .15, z1 - .15): a.b((.9, .9, .3), (0, y - 1.95, zz), HZ(.6), .04)                                  # end stops, painted
    tz = ZB1 + 9.0; tr = At(P, HX, y - 1.3, tz, 0)                                                                            # trolley
    for e in (-1, 1):
        tr.b((.2, 1.1, 1.6), (e * .75, .2, 0), IR(.3), .04)
        for f in (-.5, .5): tr.c(.28, .2, (e * .62, .55, f), ST(.5), 10, (0, 0, 90))
    tr.b((1.7, .3, .8), (0, -.6, 0), IR(.3), .04)
    tr.add(at(lathe([(0, 0), (.6, 0), (.7, .3), (.7, 1.3), (.55, 1.6), (0, 1.6)], 14), (0, -2.4, 0)), HZ(.55), True)
    tr.c(.5, .4, (.75, -1.6, 0), IR(.3), 12, (0, 0, 90)); tr.b((.3, .5, .3), (-.8, -1.4, 0), IR(.25))
    hy = F + 10.5 - (y - 1.3)                                                                                               # (v2, user: "make the crane hanging look better")
    chain(tr, 0, -2.4, hy + 1.65, 0, ST(.42))                                                                               # the load chain, real links
    tr.b((.75, 1.0, .5), (0, hy + 1.15, 0), HZ(.55), .06); tr.c(.36, .56, (0, hy + 1.1, 0), IR(.3), 14, (90, 0, 0))       # bottom block: cheeks + sheave
    for e in (-1, 1): bolts(tr, [(e * .22, hy + 1.45, -.26), (e * .22, hy + .85, -.26)], ST(.55), .05, .04)
    tr.c(.13, .3, (0, hy + .5, 0), ST(.5), 10)                                                                                # swivel
    hk = [(0, hy + .4, 0), (0, hy - .2, 0)] + [(.38 + math.cos(t) * .38, hy - .55 + math.sin(t) * .38, 0) for t in [math.pi * (1 + q / 8) for q in range(1, 12)]]
    tr.add(tube([V(*p) for p in hk], [.14, .14] + [.14 - .07 * q / 10 for q in range(11)], 8, True, True), IR(.3), True)      # the forged J hook, tapering to its tip
    tr.b((.05, .55, .06), (.36, hy - .02, 0), ST(.6), 0, (0, 0, -42))                                                       # safety latch
    tr.t([(.12, hy - .82, -.1), (.02, hy - 1.9, -.2), (.18, hy - 2.9, -.12), (.55, hy - 3.15, 0), (.92, hy - 2.7, .1), (.86, hy - 1.7, .16), (.62, hy - .84, .1)], .09, HZ(.5), 8)   # round sling over the bowl, slack
    tr.b((.32, .42, .04), (.06, hy - 1.6, -.3), LT(.7), 0, (0, 0, 6))                                                       # its tag
    L = F + 5.6 - (y - 1.3)
    tr.t([(.95, -1.85, .3), (1.0, L + .4, .34), (1.06, L, .28), (1.12, L + .4, .18), (1.1, -1.85, .12)], .03, ST(.5), 4)    # the hand chain loop


def bay():
    """board-cast concrete on three sides (spalled to the bars), I-columns and girders, a catwalk on each side wall, the hoist
    down the middle, pendant lamps, a cable tray + a duct + a pipe rack overhead, services along every wall, lockers and a
    bench on -X, crates + drums on +X, a poured floor in bays"""
    P = Prop(N_ + 'LabBay'); a = At(P, 0, 0, 0); rng = random.Random(11); zm = (ZB1 + ZA0) / 2
    for side, c, u0, u1 in (('W', XR, ZB1, ZA0), ('E', XL, -ZA0, -ZB1)):
        w = wall(P, side, c); backing(w, u0, u1, F, TOP, 1.2, [], pc(.38)); n = int((TOP - F - .4) / 1.22)
        for k in range(int((u1 - u0) / 2.4)): boards(w, u0 + 1.2 + k * 2.4, 2.36, F + .4, n, int(abs(u0) + k))
        w.b((u1 - u0, .4, .3), ((u0 + u1) / 2, F + .2, -.15), pc(.3))
        spall(w, u0 + (u1 - u0) * (.3 if side == 'W' else .7), F + 19.5, 1.8, 1.3, 9 if side == 'W' else 13, 5)
        services(w, u0 + 2.2, u1 - 2.2, F + 10.2, rng, .15, [(U[side](0, zm) - 1.3, U[side](0, zm) + 1.3)], F + 8.6, ('switch', 'gauges', 'placard', 'switch', 'intercom', 'open'))
        pipes(w, u0 + .3, u1 - .3, F + 23.5, IR(.3), .32, 3, 4.0)
        for k, u in enumerate((u0 + 5.0, u1 - 7.0)): valve(w, u, F + 23.5 - k * 1.02, .5, .32, rng)
    sw = wall(P, 'S', ZB1)                                                                                                  # the vault wall's room face round the collar
    for x0, x1, y0, y1 in rects(XR, XL, F, TOP, [(-R - 2.6, R + 2.6, F - 1, CY + R + 2.6)]):
        yb = y0 if y0 > F else F + .4; n = int((y1 - yb) / 1.22)
        for k in range(int((x1 - x0) / 2.4)): boards(sw, -(x0 + 1.2 + k * 2.4), 2.36, yb, n, int(abs(x0) + k + 3))
    spall(sw, 19.0, F + 18.0, 1.6, 1.2, 7, 5)
    for x in (XR + 1.0, XL - 1.0):
        for z in (ZB1 + 1.2, zm, ZA0 - 1.2): colm(a, x, z, F, TOP - 2.2)
    for z in (ZB1 + 1.2, zm, ZA0 - 1.2): girder(a, XR, XL, TOP, z)
    a.b((XL - XR + 2.4, 1.2, ZA1 - ZB0 + .4), (0, TOP + .6, (ZB0 + ZA1) / 2), pc(.22))
    for k in range(int((ZA0 - ZB1 - 2.4) / 2.0)): a.b((XL - XR, .7, .6), (0, TOP - .35, ZB1 + 2.2 + k * 2.0), pc(.28))   # slab ribs
    ty = TOP - 4.6                                                                                                          # cable tray on +X: rails, rungs, cables, hangers
    for x in (13.0, 17.0): a.b((.1, .6, ZA0 - ZB1), (x, ty, zm), ST(.42))
    for z in [ZB1 + .4 + k * .9 for k in range(int((ZA0 - ZB1) / .9))]: a.b((4.0, .08, .14), (15.0, ty - .24, z), ST(.4))
    for k in range(8): a.t([(13.4 + k * .48, ty - .1, ZB1 + .1), (13.4 + k * .48 + rng.uniform(-.1, .1), ty - .12, zm), (13.4 + k * .48, ty - .1, ZA0 - .1)], .08 + (k % 3) * .03, WIRE[k % 6](), 6)
    for z in (ZB1 + 3.0, zm + 4.0, ZA0 - 3.0):
        for x in (13.0, 17.0): a.b((.1, TOP - ty, .1), (x, (ty + TOP) / 2, z), ST(.4))
        a.b((4.4, .12, .2), (15.0, ty - .36, z), ST(.4))
    for k in range(3):                                                                                                      # cables looping down off the tray
        z = ZB1 + 5.0 + k * 7.0; a.t([(16.6, ty - .2, z), (16.9, ty - 1.6 - k * .4, z + .8), (17.0, ty - .3, z + 1.8)], .07, WIRE[k](), 5)
    dx = -14.5; dy = TOP - 5.5; a.b((4.6, 3.0, ZA0 - ZB1), (dx, dy, zm), ST(.36), .06)                                       # duct on -X, flanged, hung, a damper box
    for z in [ZB1 + .8 + k * 2.4 for k in range(int((ZA0 - ZB1) / 2.4))]: a.b((4.9, 3.3, .24), (dx, dy, z), ST(.42), .03)
    for z in (ZB1 + 3.0, zm, ZA0 - 3.0):
        for e in (-2.0, 2.0): a.b((.1, TOP - dy - 1.5, .1), (dx + e, (dy + 1.5 + TOP) / 2, z), ST(.5))
        a.b((5.2, .16, .3), (dx, dy - 1.6, z), ST(.42))
    a.b((1.6, 1.0, 1.4), (dx + 3.1, dy, zm + 2.0), IR(.26), .04); a.t([(dx + 3.9, dy, zm + 2.0), (dx + 4.6, dy + .4, zm + 2.0), (XR + 8.0, TOP - .2, zm + 2.2)], .06, IR(.3), 5)
    for x, z, st in ((-5.0, ZB1 + 6.0, 'ok'), (1.5, ZB1 + 12.0, 'broken'), (-5.0, ZA0 - 6.0, 'hang'), (12.0, ZA0 - 5.0, 'ok')): pendant(a, x, TOP - 7.6, z, rng, st)
    catwalk(P, 'W', rng); catwalk(P, 'E', rng); hoist(P, rng)
    a.b((XL - XR + 2.4, .6, ZA0 - ZB1), (0, F - .34, zm), pc(.36))   # (top F - .04: under the poured bays' F + .03, the gate's zfight)                                                          # floor: poured bays, one patched, a drain
    for i in range(4):
        for j in range(2):
            x0 = XR + i * 12.0; z0 = ZB1 + j * (ZA0 - ZB1) / 2
            a.b((11.88, .1, (ZA0 - ZB1) / 2 - .12), (x0 + 6.0, F - .02, z0 + (ZA0 - ZB1) / 4), pc(.4 + (.06 if (i, j) == (2, 1) else 0) - ((i + j) % 2) * .03, i * 2 + j))
    a.b((1.6, .06, 1.6), (-3.0, F + .03, zm), ST(.3)); [a.b((1.4, .06, .08), (-3.0, F + .07, zm - .6 + q * .3), DK(.1)) for q in range(5)]
    floor_stripes(a, -DW - 1.6, DW + 1.6, ZA0 - 1.6, ZA0 - .2)
    for i in range(6):                                                                                                      # lockers along -X, one hanging open
        z = ZB1 + 3.0 + i * 1.75 if i < 3 else zm + 2.0 + (i - 3) * 1.75; ox = XR + 2.3
        a.b((1.9, 7.2, 1.7), (ox, F + 3.75, z), SS(.4, i), .04); a.b((2.0, .25, 1.8), (ox, F + .12, z), IR(.2))
        if i == 1:
            a.b((.08, 6.8, 1.5), (ox + .9, F + 3.8, z), DK(.08)); a.b((.08, 6.8, 1.55), (ox + 1.62, F + 3.8, z - 1.2), SS(.46), 0, (0, -55, 0))
            for q in range(3): a.b((1.4, .06, 1.4), (ox + .1, F + 1.0 + q * 2.0, z), ST(.4))
        else:
            a.b((.08, 6.8, 1.55), (ox + .98, F + 3.8, z), SS(.48, i))
            for q in range(3): a.b((.04, .07, 1.0), (ox + 1.03, F + 6.4 + q * .22, z), IR(.08))
            a.b((.1, .6, .14), (ox + 1.05, F + 3.6, z + .55), ST(.6)); a.b((.06, .7, 1.1), (ox + 1.03, F + 5.0, z), LT(.7))
    z = ZB1 + 3.0 + 1.75; sx = XR + 1.9                                                                                     # the suit in the open locker
    hx(a, [(sx + e, y, z + d) for e in (0, .6) for y, d in ((F + 6.2, -.55), (F + 6.2, .55), (F + 3.0, -.7), (F + 3.0, .7))], HZ(.6)); a.c(.42, .55, (sx + .3, F + 6.25, z), HZ(.62), 12)
    a.c(.3, .06, (sx + .62, F + 6.5, z), GL(.4), 12, (0, 0, 90))
    for e in (-1, 1): a.t([(sx + .3, F + 3.0, z + e * .35), (sx + .4, F + .9, z + e * .45)], .25, HZ(.58), 8)
    for zc in (ZB1 + 5.0, ZA0 - 8.6): a.b((1.4, 1.6, 4.6), (XR + 4.7, F + .8, zc), IR(.25), .05); a.b((1.5, .25, 4.8), (XR + 4.7, F + 1.7, zc), CV(.34))   # benches
    crate(P, 14.5, ZA0 - 6.0, 8, rng); crate(P, 14.3, ZA0 - 6.1, -6, rng, 4.0, 4.0, True); crate(P, 9.8, ZA0 - 5.0, 22, rng, 0, 3.0)   # crates by the door, banded
    for k, (x, z, tp) in enumerate(((18.2, ZA0 - 9.6, False), (19.9, ZA0 - 10.2, False), (18.9, ZA0 - 11.8, False), (12.2, ZA0 - 9.8, True))):
        drum(P, x, z, rng, (HZ(.5 - k * .03) if k != 1 else IR(.3)), tp, 30 * k)
    sw.put(A.parts_shelf(3), 18.5, None, F, 0)                                                                            # the map's own: a parts shelf on the vault wall,
    At(P, -14.0, F, ZA0 - 4.0, 8).put(Cp.barricade(7, 8.0), 0, 0, 0, 0)                                                    # the survivors' barricade at the outer door
    for x, k in ((20.0, 'rust'), (-19.0, 'damp'), (11.0, 'soot')): card(sw, k, -x, F + (16.0 if k != 'rust' else 19.5), .2, 3.4, 4.2, .1)
    return P


# ------------------------------------------------------------------ the two pressure walls (A outer, B inner)
def pressure_wall(z0, z1, leaf_x0, pk, name):
    """a 2.0 wall with a DW x DH opening; its leaf runs in a slot INSIDE the wall into a pocket (pk = +1: the +X side);
    leaf_x0 = where its leading edge stands. Framed on both faces: steel jambs with hazard stripes, rubber seal, head beam,
    the ram on one face, threshold plate. The leaf: two faces of inset panels in three rows, a round port each side,
    chevrons + a seal down its leading edge, a lifting eye on top."""
    P = Prop(N_ + name); a = At(P, 0, 0, 0); zm = (z0 + z1) / 2; s0, s1 = zm - SLOT / 2, zm + SLOT / 2
    px0, px1 = sorted((pk * DW, pk * (3 * DW + 1.0)))                                                                     # the pocket's x span
    hole = (-DW, DW, F - 1, F + DH)
    for zz0, zz1 in ((z0, s0), (s1, z1)): backing(At(P, 0, 0, zz0, 0), XR, XL, F, TOP, zz1 - zz0, [hole], pc(.36))           # two skins
    backing(At(P, 0, 0, s0, 0), XR, XL, F, TOP, SLOT, [hole, (px0, px1, F - 1, F + DH + .4)], pc(.36))                       # the core, cut for the slot
    lw = 2 * DW + .6; lx1 = leaf_x0 + pk * lw; L = At(P, (leaf_x0 + lx1) / 2, F, zm, 0)
    L.b((lw, DH + .3, .7), (0, (DH + .3) / 2, 0), SS(.4))
    port = -pk * (lw / 2 - 2.2); rows = ((.5, DH / 3 - .1), (DH / 3 + .1, 2 * DH / 3 - .1), (2 * DH / 3 + .1, DH - .3))
    for fz in (-1, 1):
        for y0, y1 in rows:
            for x0, x1 in ((-lw / 2 + .5, -.4), (.4, lw / 2 - .5)):
                if abs((x0 + x1) / 2 - port) < 2.2 and y0 > DH * .6: continue
                L.b((x1 - x0, y1 - y0, .06), ((x0 + x1) / 2, (y0 + y1) / 2, fz * .38), SS(.3))
                bolts(L, [((x0 + x1) / 2 + e * ((x1 - x0) / 2 - .2), (y0 + y1) / 2 + f * ((y1 - y0) / 2 - .2), fz * .42) for e in (-1, 1) for f in (-1, 1)], ST(.55), .05, .04, (fz * 90, 0, 0))
        L.add(at(lathe([(0, 0), (1.15, 0), (1.15, .14), (.9, .24), (0, .24)], 20), (port, DH * .76, fz * .35), (fz * 90, 0, 0)), ST(.5), True)
        L.c(.86, .05, (port, DH * .76, fz * .42), GL(.5), 20, (fz * 90, 0, 0))
        for k in range(8): t = k * math.tau / 8; L.c(.06, .06, (port + math.cos(t) * 1.02, DH * .76 + math.sin(t) * 1.02, fz * .5), ST(.6), 6, (fz * 90, 0, 0))
    lead = -pk * lw / 2
    for k in range(int(DH / .7)): hx(L, [(lead + pk * e, .1 + k * .7 + h, z) for e in (.05, .5) for h in (0, .35) for z in (-.37, .37)], HZ(.7) if k % 2 else IR(.16))
    L.b((.16, DH, .74), (lead + pk * .02, DH / 2, 0), DK(.08))
    for fz, side in ((-1, 'N'), (1, 'S')):
        zf = z0 if fz < 0 else z1; w = wall(P, side, zf); u = U[side]
        for uj in (u(-DW, 0), u(DW, 0)):
            sg = 1 if uj > 0 else -1; w.b((1.8, DH + .2, .4), (uj + sg * .9, F + (DH + .2) / 2, -.2), ST(.34), .05)
            stripes(w, min(uj + sg * .1, uj + sg * 1.7), max(uj + sg * .1, uj + sg * 1.7), F + .3, F + DH - .2, .4, .44)
            w.b((.24, DH, .3), (uj - sg * .02, F + DH / 2, -.14), DK(.06))
            for y in (F + 3.0, F + DH - 3.0): w.b((.5, 1.4, .3), (uj + sg * 1.95, y, -.15), ST(.3), .03); bolts(w, [(uj + sg * 1.95, y + e * .45, -.32) for e in (-1, 1)], ST(.55), .06, .04)   # hinge-less guide blocks
        w.b((2 * DW + 3.8, 2.0, .5), (0, F + DH + 1.0, -.25), ST(.32), .06); stripes(w, -DW - 1.7, DW + 1.7, F + DH + .3, F + DH + 1.7, .5, .54)
        w.b((2 * DW + 4.4, .4, .9), (0, F + DH + 2.2, -.45), ST(.4))
        if (fz < 0) == (name == 'LabWallA'):                                                                               # the ram over the pocket side
            pu = u(pk * (DW + 4.4), 0); sg = 1 if pu > 0 else -1; ry = F + DH + 3.4
            w.c(.6, 8.0, (pu + sg * 4.0, ry, -.8), SS(.5), 16, (0, 0, 90 * sg)); w.c(.22, 2.2, (pu - sg * 4.0, ry, -.8), ST(.66), 10, (0, 0, 90 * sg))
            for e in (4.2, -5.0): w.b((.7, 1.3, .9), (pu + sg * e, ry, -.45), ST(.3)); bolts(w, [(pu + sg * e + f * .2, ry - .5, -.92) for f in (-1, 1)], ST(.55), .05, .04)
            for e in (2.8, -1.8): w.c(.66, .2, (pu + sg * e, ry, -.8), ST(.4), 16, (0, 0, 90))
            w.t([(pu + sg * 3.4, ry + .55, -.8), (pu + sg * 2.8, ry + 2.0, -.7), (pu + sg * 2.8, TOP - .2, -.6)], .14, IR(.3), 6)
            w.t([(pu - sg * 1.4, ry + .55, -.8), (pu - sg * 1.0, ry + 2.4, -.6), (pu - sg * 1.0, TOP - .2, -.5)], .11, IR(.24), 6)
            dial(At(P, *w.pt(pu + sg * 1.2, ry - 1.2, -.3), w.yaw), 0, 0, 0, .3, random.Random(3), ST(.5))
    a.b((2 * DW + .4, .12, z1 - z0 + .8), (0, F + .06, zm), ST(.5))
    for q in range(6): a.b((2 * DW, .04, .1), (0, F + .14, z0 - .3 + q * .52), ST(.6))
    return P


def wall_a():
    """outer pressure door (bay side): jammed open, 2.6 of the leaf showing at the +X jamb (pocket +X); interlock panel with
    its conduit split (it sparks), the beacon over the door, services both sides, pipes across above the ram"""
    P = pressure_wall(ZA0, ZA1, DW - 2.6, 1, 'LabWallA'); rng = random.Random(21); w = wall(P, 'N', ZA0); n = int((TOP - F - .4) / 1.22)
    for k in range(int((XL - XR) / 2.4)):
        u = XR + 1.2 + k * 2.4
        if abs(u) < DW + 4.4: boards(w, u, 2.36, F + DH + 2.8, int((TOP - F - DH - 3.2) / 1.22), k * 7)
        else: boards(w, u, 2.36, F + .4, n, k * 5)
    for x, y in ((-18.0, F + 14.5), (19.0, F + 24.0)): spall(w, x, y, 1.5 + rng.random() * .4, 1.1, int(abs(x) * 3), 5)
    lamp(w, -DW - 2.4, F + DH - .6, RD(.85), .2); beacon(w, 0, F + DH + 4.6, RD(.85))
    ux = -DW - 2.6; panel(w, ux, F + 4.8, rng, 'lock', .2)                                                                   # the interlock: its conduit split (it sparks)
    w.b((.5, .4, .3), (ux - .4, F + 3.2, -.83), IR(.2), 0, (0, 0, 30)); w.t([(ux - .4, F + 3.4, -.8), (ux - .7, F + 2.6, -1.03), (ux - .5, F + 2.0, -1.18)], .05, RB(.3), 5)
    soot = (ux, F + 4.6)
    gauge_cluster(w, DW + 6.0, F + 5.6, rng)
    for p, q in ((XR + 2.4, -DW - 4.6), (DW + 8.4, XL - 2.4)): services(w, p, q, F + 10.6, rng, .15, (), F + 8.8)
    pipes(w, XR + .3, XL - .3, F + 25.4, IR(.28), .3, 2, 4.0); valve(w, -12.0, F + 25.4, .5, .3, rng)
    card(w, 'damp', -17.0, F + 16.0, .2, 3.6, 5.0, .1); card(w, 'rust', DW + 1.4, F + DH + 2.4, .5, 2.2, 1.6, .2); card(w, 'soot', soot[0], soot[1] + 1.6, .6, 2.2, 3.0, .15)
    claw(w, DW + 2.0, F + 5.6, 2.6, -.66, rng)
    return P


def wall_b():
    """inner pressure door: open, its leaf in the -X pocket, chevroned edge at the jamb; lab panels on the observation side"""
    P = pressure_wall(ZW0, ZW1, -DW - .05, -1, 'LabWallB'); rng = random.Random(23); w = wall(P, 'S', ZW1)
    ys = ((F + 1.0, F + 5.15), (F + 5.25, F + 9.4), (F + 9.5, F + 13.6))
    for x0, x1, y0, y1 in rects(XR + .2, XL - .2, F + 1.0, F + 13.6, [(-DW - 2.2, DW + 2.2, F - 1, F + DH + 2.6)]):
        n = max(1, round((x1 - x0) / 2.6)); ww = (x1 - x0) / n
        for k in range(n):
            xc = x0 + ww * (k + .5)
            for ya, yb in ys:
                if ya >= y0 - .01 and yb <= y1 + .01: module(w, -xc, (ya + yb) / 2, ww - .06, yb - ya - .05, LT, rng)
    for x0, x1 in ((XR + .2, -DW - 2.2), (DW + 2.2, XL - .2)): w.b((x1 - x0, .95, .14), (-(x0 + x1) / 2, F + .5, -.07), ST(.34))
    lamp(w, -(DW + 3.0), F + DH - 1.0, RD(.85), .2)
    return P


# ------------------------------------------------------------------ inside the airlock
def airlock():
    """steel chamber 22 wide, 18 tall: three rows of panel modules with shower nozzles on the frame crosses, a services band
    above them (feed main, loom, boxes), a grated floor over a sump, the ceiling grid with its nozzles, dead light boxes, the
    exhaust vent the Subject tore open, coiled air hoses on reels, interlock + status lamp at both doors, red corner lamps"""
    P = Prop(N_ + 'LabAirlock'); a = At(P, 0, 0, 0); rng = random.Random(31); zA, zB = ZA1, ZW0; L_ = zB - zA; vx, vz = VENT
    n = 9; ROWS = ((F + .95, F + 5.1), (F + 5.15, F + 9.3), (F + 9.35, F + 13.5)); NZ = (F + 2.6, F + 5.125, F + 7.2, F + 9.325, F + 11.4)
    DMG = {('E', 4, 1): 'gone', ('W', 6, 1): 'bent', ('W', 2, 0): 'claw', ('E', 6, 0): 'holes', ('W', 4, 2): 'holes', ('E', 1, 2): 'dent', ('W', 7, 0): 'claw'}
    for side, c, u0, u1 in (('W', -AW, zA, zB), ('E', AW, -zB, -zA)):
        w = wall(P, side, c); backing(w, u0, u1, F - 1.4, AC, 1.2, [], pc(.3)); mw = (u1 - u0) / n
        for k in range(n):
            uc = u0 + mw * k + mw / 2; w.b((mw - .06, .9, .14), (uc, F + .45, -.07), ST(.3))
            for r, (ya, yb) in enumerate(ROWS): module(w, uc, (ya + yb) / 2, mw - .06, yb - ya - .05, SS, rng, ST(.5), st=DMG.get((side, k, r), 'ok' if rng.random() < .8 else None))
            w.b((mw - .06, AC - F - 13.55, .12), (uc, (F + 13.55 + AC) / 2, -.06), ST(.28))
        for k in range(n + 1):
            uc = u0 + mw * k
            for y in NZ:                                                                                                    # nozzles on the frame crosses
                if not (0 < k < n) and y not in (F + 5.125, F + 9.325): continue
                w.c(.12, .3, (uc, y, -.16), ST(.6), 8, FWD); w.add(at(cyl(.09, .2, 8, 0, .2), (uc, y, -.46), (-110, 0, 0)), ST(.66), True)
        w.t([(u0 + .3, F + 14.1, -.45), (u1 - .3, F + 14.1, -.45)], .2, SS(.56), 10)                                       # the feed main + its risers to the nozzle columns
        for k in range(1, n): w.t([(u0 + mw * k, F + 14.1, -.45), (u0 + mw * k, F + 11.55, -.2)], .05, SS(.6), 6)
        valve(w, u0 + mw * 1.5, F + 14.1, .45, .2, rng)
        services(w, u0 + .6, u1 - .6, F + 16.0, rng, .15, (), F + 16.0)
    for side, c in (('S', zA), ('N', zB)):                                                                                 # the end faces round each door
        w = wall(P, side, c); u = U[side]
        for x0, x1 in ((-AW, -DW - 2.2), (DW + 2.2, AW)):
            p, q = sorted((u(x0, 0), u(x1, 0)))
            for yc in (F + 3.0, F + 7.2, F + 11.4): module(w, (p + q) / 2, yc, q - p - .06, 4.1, SS, rng, ST(.5))
        w.b((2 * AW, AC - F - DH - 2.4, .1), (0, (F + DH + 2.4 + AC) / 2, -.05), ST(.28))
        panel(w, u(-DW - 3.2, 0), F + 4.6, rng, 'lock', .16)
    a.b((2 * AW + 2.4, .5, L_ + 1.0), (0, F - 1.7, (zA + zB) / 2), pc(.2))                                                 # the sump: floor, water, pipes
    a.b((2 * AW, .08, L_), (0, F - 1.3, (zA + zB) / 2), DK(.04))
    for x in (-5.8, -1.0, 4.1): a.t([(x, F - 1.0, zA + .1), (x, F - 1.0, zB - .1)], .26, IR(.25), 10)
    NX, NZ_ = 8, 9; gw, gl = 2 * AW / NX, L_ / NZ_
    for i in range(1, NX): a.b((.3, 1.0, L_), (-AW + i * gw, F - .7, (zA + zB) / 2), ST(.3))                               # joists
    for i in range(NX):                                                                                                    # grating: bearing bars + cross bars, one panel lifted out
        x0 = -AW + i * gw
        for j in range(NZ_):
            z0 = zA + j * gl
            if (i, j) == (5, 4): continue
            tilt = (0, 0, 3) if (i, j) == (2, 6) else (0, 0, 0)
            a.b((gw - .04, .1, gl - .06), (x0 + gw / 2, F - .14, z0 + gl / 2), ST(.34), 0, tilt)
            for q in range(5): a.b((.08, .14, gl - .06), (x0 + .25 + q * (gw - .5) / 4, F - .02, z0 + gl / 2), ST(.4), 0, tilt)
            for q in range(3): a.b((gw - .1, .1, .06), (x0 + gw / 2, F - .04, z0 + .4 + q * (gl - .8) / 2), ST(.38), 0, tilt)
    a.b((gw - .04, .1, gl - .06), (-AW + 5 * gw + .6, F + .4, zA + 4 * gl + gl + .6), ST(.34), 0, (-22, 15, 0))              # the lifted panel, leant on the next
    for zz in (zA + .15, zB - .15): a.b((2 * AW, .2, .3), (0, F - .1, zz), ST(.5))
    floor_stripes(a, -DW, DW, zA + .35, zA + 1.35); floor_stripes(a, -DW, DW, zB - 1.35, zB - .35)
    for x0, x1, zz0, zz1 in rects(-AW - 1.2, AW + 1.2, zA - .1, zB + .1, [(vx - 2.4, vx + 2.4, vz - 2.4, vz + 2.4)]):        # ceiling plate, cut for the vent
        a.b((x1 - x0, .6, zz1 - zz0), ((x0 + x1) / 2, AC + .3, (zz0 + zz1) / 2), pc(.24))
    for x in [-AW + k * gw for k in range(NX + 1)]:
        for z0_, z1_ in cut(zA, zB, [(vz - 2.4, vz + 2.4)] if abs(x - vx) < 2.4 else []): a.b((.14, .2, z1_ - z0_), (x, AC - .1, (z0_ + z1_) / 2), ST(.4))
    for z in [zA + k * gl for k in range(NZ_ + 1)]:
        for x0_, x1_ in cut(-AW, AW, [(vx - 2.4, vx + 2.4)] if abs(z - vz) < 2.4 else []): a.b((x1_ - x0_, .2, .14), ((x0_ + x1_) / 2, AC - .1, z), ST(.4))
    for i in range(NX):
        for j in range(NZ_):
            x0, z0 = -AW + i * gw, zA + j * gl
            if abs(x0 + gw / 2 - vx) < 2.6 and abs(z0 + gl / 2 - vz) < 2.6: continue
            a.b((gw - .14, .06, gl - .14), (x0 + gw / 2, AC - .05, z0 + gl / 2), SS(.42 + rng.uniform(-.05, .05), i * 9 + j))
            if (i + j) % 2 == 0: a.c(.1, .2, (x0 + gw / 2, AC - .25, z0 + gl / 2), ST(.6), 8); a.add(at(cyl(.07, .14, 8, 0, .18), (x0 + gw / 2, AC - .45, z0 + gl / 2)), ST(.66), True)
    for x, z in ((-6.5, zA + 3.0), (-6.5, zB - 3.0), (6.5, zA + 3.0), (6.5, zB - 3.0)):                                     # dead light boxes
        a.b((1.6, .45, 2.6), (x, AC - .28, z), ST(.36), .04); a.b((1.3, .06, 2.3), (x, AC - .52, z), GL(.4))
    vs = 2.4
    for s in (-1, 1): a.b((.25, 3.0, 2 * vs + .25), (vx + s * vs, AC + 1.5, vz), ST(.3)); a.b((2 * vs + .25, 3.0, .25), (vx, AC + 1.5, vz + s * vs), ST(.3))   # the vent throat
    a.b((2 * vs, .1, 2 * vs), (vx, AC + 2.95, vz), DK(.03)); a.c(.3, .3, (vx, AC + 2.4, vz), ST(.4), 10); a.b((.14, .5, 2 * vs - .2), (vx, AC + 2.6, vz), ST(.4))
    for k in range(5): a.b((1.9, .06, .45), (vx + math.cos(k * 1.256) * .95, AC + 2.25, vz + math.sin(k * 1.256) * .95), ST(.44), 0, (12, -math.degrees(k * 1.256), 0))
    for s in (-1, 1): a.b((2 * vs + .2, .16, .16), (vx, AC - .08, vz + s * vs), ST(.5)); a.b((.16, .16, 2 * vs + .2), (vx + s * vs, AC - .08, vz), ST(.5))
    g = At(P, vx - vs + .1, AC - .1, vz, 0)                                                                                # the grille, on its last hinge
    for k in range(8): g.b((.08, 4.2, .12), (.1, -2.15, -1.75 + k * .5), ST(.5), 0, (0, 0, 8))
    g.b((.1, .14, 4.2), (.4, -4.2, 0), ST(.46), 0, (0, 0, 8)); g.b((.1, .14, 4.2), (.0, -.15, 0), ST(.46))
    for q in (-1.5, .1, 1.6): rebar(a, (vx + vs - .1, AC - .1, vz + q), (.1, -1, .2), 1.0, rng, ST(.5), .25, .035)          # torn tabs on the far side
    for x, z in ((AW - 3.0, zA + 3.6), (-(AW - 3.0), zB - 3.6)):                                                            # hose reels + coiled hoses
        a.b((.3, 1.0, .3), (x, AC - .5, z), ST(.4)); a.c(.75, .9, (x + .45, AC - 1.2, z), IR(.26), 16, (0, 0, 90))
        for e in (.45, -.45): a.c(.85, .1, (x + e + (.05 if e > 0 else 0), AC - 1.2, z), ST(.5), 16, (0, 0, 90))
        pts = [(x + math.cos(t * 1.2) * .55, AC - 2.0 - t * .3, z + math.sin(t * 1.2) * .55) for t in [k * .5 for k in range(34)]]
        a.t([(x, AC - 1.9, z)] + pts + [(x + .3, pts[-1][1] - .8, z + .2), (x + .25, pts[-1][1] - 1.4, z + .1)], .1, HZ(.64), 6)
        a.c(.17, .45, (x + .25, pts[-1][1] - 1.85, z + .1), ST(.6), 10)
    for x, z in ((AW - .6, zA + .9), (-AW + .6, zB - .9)):                                                                  # red lamps in two upper corners
        a.b((.8, .6, .8), (x, AC - .3, z), IR(.3)); a.add(at(lathe([(0, 0), (.34, 0), (.34, .28), (.25, .5), (0, .55)], 12), (x, AC - .6, z), (180, 0, 0)), RD(.85), True)
    floor_card('splash', 0, (zA + zB) / 2, 9, 12, 0, .45, F - 1.2)
    return P


# ------------------------------------------------------------------ the observation bay
def obs():
    """lab panels (frame + inset) on three walls with a services band above, the window with its shutter part down and the
    console, the decon door, the dropped ceiling with tiles gone and cables down, the smashed specimen tank, a gurney"""
    P = Prop(N_ + 'LabObs'); a = At(P, 0, 0, 0); rng = random.Random(41); z0, z1 = ZW1, ZE; d0, d1 = DOOR2
    for side, c, u0, u1 in (('W', XR, z0, z1), ('E', XL, -z1, -z0)):
        w = wall(P, side, c); dh = [(d0 - .8, d1 + .8, F - 1, F + D2H + 1.6)] if side == 'W' else []
        backing(w, u0, u1, F, TOP, 1.2, [(d0, d1, F - 1, F + D2H)] if side == 'W' else [], pc(.36))
        for p, q, ya, yb in rects(u0 + .1, u1 - .1, F, F + 9.4, dh):
            n = max(1, round((q - p) / 2.6)); ww = (q - p) / n
            for k in range(n):
                uc = p + ww * (k + .5)
                if ya < F + 1:
                    w.b((ww - .04, .95, .14), (uc, F + .48, -.07), ST(.34))
                    for yy0, yy1 in ((F + 1.0, F + 5.15), (F + 5.25, yb)):
                        if yy1 - yy0 < .8: continue
                        if rng.random() < .07: bolts(w, [(uc + e * (ww / 2 - .3), (yy0 + yy1) / 2 + f, 0) for e in (-1, 1) for f in (-1.2, 1.2)], ST(.5), .07, .05); continue
                        module(w, uc, (yy0 + yy1) / 2, ww - .06, yy1 - yy0 - .05, LT, rng)
                elif yb - ya > .8: module(w, uc, (ya + yb) / 2, ww - .06, yb - ya - .05, LT, rng)
        for p, q in cut(u0, u1, [(d0 - .9, d1 + .9)] if side == 'W' else []):
            w.b((q - p, .25, .3), ((p + q) / 2, F + 4.0, -.35), ST(.46)); w.b((q - p, .2, .16), ((p + q) / 2, F + 9.5, -.08), ST(.36))
            for u_ in [p + 1.0 + k * 3.0 for k in range(int((q - p - .5) / 3.0) + 1) if p + 1.0 + k * 3.0 < q - .3]: w.b((.3, .35, .3), (u_, F + 4.0, -.15), ST(.4))
            services(w, p + .5, q - .5, F + 12.6, rng, .1, (), F + 10.8)
        w.b((u1 - u0, LOW - F - 9.6, .1), ((u0 + u1) / 2, (F + 9.6 + LOW) / 2, -.05), pc(.34))
    nw = wall(P, 'N', ZE); backing(nw, XR, XL, F, TOP, 1.2, [WIN], pc(.36))                                                 # the window wall
    x0, x1, y0, y1 = WIN
    for p, q, ya, yb in rects(XR + .1, XL - .1, F, F + 13.6, [(x0 - .8, x1 + .8, F - 1, y1 + 3.0)]):
        if q - p > .8 and yb - ya > .8:
            for yy0, yy1 in ((ya, min(yb, F + 5.15)), (max(ya, F + 5.25), min(yb, F + 9.4)), (max(ya, F + 9.5), yb)):
                if yy1 - yy0 > .8: module(nw, (p + q) / 2, (yy0 + yy1) / 2, q - p - .06, yy1 - yy0 - .06, LT, rng)
    for x in (x0 - .4, x1 + .4): nw.b((.8, y1 - y0 + .8, .8), (x, (y0 + y1) / 2, -.2), ST(.34), .05)
    for y in (y0 - .4, y1 + .4): nw.b((x1 - x0 + 1.6, .8, .8), ((x0 + x1) / 2, y, -.2), ST(.34), .05)
    NW = 5
    for i in range(1, NW): nw.b((.5, y1 - y0, .6), (x0 + i * (x1 - x0) / NW, (y0 + y1) / 2, -.1), ST(.38))
    for i in range(NW):
        # each pane fills its opening and tucks .1 into the frame / mullion channel, mid-depth in the frame (z .05-.15: no
        # face on a frame face). Map3 round 3: "the glass on the windows by spawn isnt on properly some gaps in the sides"
        # (the panes stopped .25 short of the outer frame and sat behind it, coplanar with the shell's glass)
        u0 = x0 - .1 if i == 0 else x0 + i * (x1 - x0) / NW + .15
        u1 = x1 + .1 if i == NW - 1 else x0 + (i + 1) * (x1 - x0) / NW - .15
        ya, yb = y0 - .1, y1 + .1
        if i != 3: nw.b((u1 - u0, yb - ya, .1), ((u0 + u1) / 2, (ya + yb) / 2, .1), GL(.62, i))
        else:                                                                                                              # one pane cracked through, a shard left in the frame
            hx(nw, [(u0, ya, .05), (u1, ya, .05), (u0, ya + 3.3, .05), (u1, ya + 1.7, .05), (u0, ya, .15), (u1, ya, .15), (u0, ya + 3.3, .15)], GL(.62, i))
            hx(nw, [(u0, yb, .05), (u0 + 2.2, yb, .05), (u0, yb - 2.7, .05), (u0, yb, .15), (u0 + 2.2, yb, .15)], GL(.62, i))
        for y in (y0 + .2, y1 - .2): nw.b((u1 - u0, .12, .12), ((u0 + u1) / 2, y, .3), DK(.06))
    nw.b((x1 - x0 + 2.6, 2.0, 2.0), ((x0 + x1) / 2, y1 + 1.6, -1.0), ST(.28), .06)                                           # shutter box + slats part down + guides
    for k in range(5): nw.b((x1 - x0 + .2, .5, .12), ((x0 + x1) / 2, y1 - .1 - k * .52, -1.6), ST(.3 + (k % 2) * .03))
    for s in (-1, 1): nw.b((.3, y1 - y0 + 2.0, .4), (s * (x1 - x0 + .6) / 2, (y0 + y1) / 2 + 1.0, -1.6), ST(.4))
    # the observation console (map3 round 3: "in spawn room these controls need way more work"): a plinth + kick recess, a
    # panelled body with louvred service doors, a sloped work top with a rubber lip, a low instrument riser under the
    # window (dead CRT screens, button banks, gauges, red lamps), keyboards, log sheets, a clipboard, a mug, a handset on
    # its cord, two swivel chairs pushed back. Local: x along the wall, y up from the floor, -z out into the room.
    c = At(P, 0, F, ZE - .2, 0); cw = x1 - x0 - 4.0; nm = int(cw / 2.1); mw = cw / nm
    c.b((cw - .6, .32, 1.9), (0, .16, -1.15), DK(.08))                                                                    # plinth (the kick recess in front)
    c.b((cw, 2.25, 2.25), (0, 1.445, -1.325), ST(.3), .03)                                                                # the body
    hx(c, [(x, y, -d) for x in (-cw / 2 - .1, cw / 2 + .1) for y, d in ((2.55, 2.72), (2.69, 2.72), (2.95, 1.28), (2.81, 1.28))], ST(.36))   # the sloped top
    c.b((cw + .2, .16, .12), (0, 2.6, -2.76), DK(.06))                                                                    # rubber lip
    hx(c, [(x, y, -d) for x in (-cw / 2, cw / 2) for y, d in ((2.8, .2), (2.8, 1.32), (3.86, .92), (3.86, .2))], ST(.27))  # the riser
    sl = math.radians(21); ny, nz = math.sin(sl), -math.cos(sl)                                                           # riser face normal (y, z)
    def rf(u, t, out):                                                                                                   # a point on the riser face
        y = 2.8 + t * 1.06; z = -(1.32 - t * .4)
        return (u, y + ny * out, z + nz * out)
    for i in range(nm):
        u = -cw / 2 + mw * (i + .5)
        c.b((mw - .25, 1.75, .06), (u, 1.42, -2.49), ST(.34))                                                             # a service door, proud of the body
        for k in range(4): c.b((mw * .5, .06, .05), (u, .75 + k * .16, -2.53), DK(.06))                                    # its louvres
        c.b((.08, .35, .08), (u + mw / 2 - .35, 1.7, -2.55), ST(.55))                                                     # its pull
        kind = ('screen', 'buttons', 'gauges', 'buttons', 'screen', 'switches')[(i + 1) % 6]
        if kind == 'screen':
            c.b((1.6, .82, .1), rf(u, .5, .06), ST(.22), .03, (-21, 0, 0)); c.b((1.3, .6, .03), rf(u, .5, .12), GL(.12, i), 0, (-21, 0, 0))
        elif kind == 'buttons':
            c.b((1.7, .8, .05), rf(u, .5, .03), DK(.1), 0, (-21, 0, 0))
            for r_ in range(3):
                for q in range(6):
                    sh = RD(.8) if (i + q + r_) % 7 == 0 else HZ(.6) if (q + r_) % 5 == 0 else LT(.7) if r_ == 0 else ST(.5)
                    c.c(.07, .06, rf(u - .62 + q * .25, .25 + r_ * .25, .08), sh, 8, (69, 0, 0))
        elif kind == 'gauges':
            for q in range(3):
                x_, y_, z_ = rf(u - .55 + q * .55, .5, .02); dial(At(P, 0, F, ZE - .2, 0), x_, y_, z_, .22, rng, ST(.5))
        else:
            c.b((1.7, .8, .05), rf(u, .5, .03), ST(.4), 0, (-21, 0, 0))
            for q in range(5): c.b((.06, .22, .06), rf(u - .6 + q * .3, .5, .14), ST(.6), 0, (-40 + (q % 2) * 40, 0, 0))
        if i % 4 == 1: c.c(.1, .08, rf(u + .78, .85, .06), RD(.85), 10, (69, 0, 0))                                      # a red status lamp
        if i % 2 == 0:                                                                                                   # a keyboard on the top
            c.b((1.3, .08, .5), (u, 2.82, -2.0), DK(.08), 0, (12, 0, 0))
            for q in range(3): c.b((1.15, .03, .1), (u, 2.87 - q * .02, -1.88 - q * .12), LT(.55), 0, (12, 0, 0))
    for k in range(5): c.b((.85, .02, 1.15), (-cw / 2 + 2.6 + k * 6.3 + rng.uniform(-.6, .6), 2.84, -1.75), LT(.82, k), 0, (12, rng.uniform(-35, 35), 0))   # log sheets
    c.b((.9, .05, 1.25), (5.2, 2.86, -1.7), CV(.35), 0, (12, 18, 0)); c.b((.5, .06, .12), (5.1, 2.89, -1.2), ST(.6), 0, (12, 18, 0))   # clipboard
    c.c(.16, .34, (-7.6, 3.0, -1.6), LT(.7), 12); c.c(.12, .02, (-7.6, 3.17, -1.6), DK(.05), 12)                            # a mug
    c.b((.25, .2, .95), (11.2, 2.92, -1.5), DK(.1), .04, (12, 0, 0)); c.t([(11.2, 2.9, -1.0), (11.0, 2.2, -2.9), (11.4, 1.0, -3.0)], .03, DK(.06), 5)   # handset + cord
    for k in range(3): c.t([(-cw / 2 + 2 + k * 6, 0, -2.4), (-cw / 2 + 2.3 + k * 6, 0.05, -3.4), (-cw / 2 + 3.4 + k * 6, .05, -3.9)], .07, WIRE[k](), 5)
    for cx, dz, yw in ((-5.5, 4.2, 25), (6.5, 4.6, -40)):                                                                # two swivel chairs, pushed back
        ch = At(P, cx, F, ZE - .2 - dz, yw)
        for k in range(5):
            t = math.radians(k * 72); ch.b((.9, .09, .12), (math.cos(t) * .45, .18, math.sin(t) * .45), DK(.08), 0, (0, -k * 72, 0)); ch.c(.09, .14, (math.cos(t) * .88, .08, math.sin(t) * .88), DK(.05), 8, (90, 0, 0))
        ch.c(.07, 1.1, (0, .75, 0), ST(.55), 8); ch.c(.15, .3, (0, .5, 0), DK(.1), 8)
        ch.b((1.5, .28, 1.4), (0, 1.42, 0), CV(.22), .1); ch.b((1.4, .08, 1.3), (0, 1.27, 0), DK(.08))
        ch.b((1.4, 1.55, .22), (0, 2.45, .78), CV(.22), .1, (-8, 0, 0)); ch.b((.12, .9, .12), (0, 1.8, .74), ST(.5))
        for e in (-1, 1): ch.b((.12, .5, .12), (e * .72, 1.75, .2), ST(.5)); ch.b((.18, .1, .8), (e * .72, 2.0, .1), DK(.1))
    dw = wall(P, 'W', XR)                                                                                                    # the decon door (zone 2)
    for u_ in (d0 - .4, d1 + .4): dw.b((.8, D2H + .6, .6), (u_, F + (D2H + .6) / 2, -.3), IR(.22), .05); stripes(dw, u_ - .38, u_ + .38, F + .3, F + D2H + .2, .6, .64)
    dw.b((d1 - d0 + 1.6, 1.0, .6), ((d0 + d1) / 2, F + D2H + .5, -.3), IR(.22)); stripes(dw, d0 - .7, d1 + .7, F + D2H + .1, F + D2H + .9, .6, .64)
    # (no door leaves baked here: the buy door's own shutter is the door. Map3 published review: "the first door stays there
    # when opened" - a modelled double door stood in the opening and never moved)
    panel(dw, d1 + 1.9, F + 4.8, rng, 'keypad')
    lamp(dw, (d0 + d1) / 2, F + D2H + 1.6, RD(.85))
    NXc, NZc = int((XL - XR) / 3.0), int((z1 - z0) / 3.0); zc0 = z0 + ((z1 - z0) - NZc * 3.0) / 2
    for x in [XR + k * 3.0 for k in range(NXc + 1)]: a.b((.12, .14, z1 - z0), (x, LOW + .07, (z0 + z1) / 2), ST(.5))      # dropped ceiling
    for z in [zc0 + k * 3.0 for k in range(NZc + 1)]: a.b((XL - XR, .14, .12), (0, LOW + .07, z), ST(.5))
    gone = {(3, 1), (9, 2), (10, 2), (6, 4), (13, 5), (12, 1)}
    for i in range(NXc):
        for j in range(NZc):
            xa, za = XR + i * 3.0, zc0 + j * 3.0
            if (i, j) in gone: continue
            if (i, j) in ((9, 1), (4, 5)): a.b((2.9, .08, 2.9), (xa + 1.5, LOW - 1.3, za + 1.5), LT(.42), 0, (36, 0, 8)); continue
            a.b((2.9, .08, 2.9), (xa + 1.5, LOW + .08, za + 1.5), LT(.44 + rng.uniform(-.07, .05), i * 9 + j))   # (tops .02 under the grid's)
    for i, j in gone:                                                                                                      # above the holes: the slab, cables and a duct down
        xa, za = XR + i * 3.0 + 1.5, zc0 + j * 3.0 + 1.5
        for q in range(3): a.t([(xa - .8 + q * .8, LOW + 3, za), (xa - .4 + q * .9, LOW - 1.5 - q * 1.2, za + .4), (xa - .2 + q * .7, LOW - 2.4 - q * 1.6, za + .2)], .07, WIRE[q](), 5)
    a.b((XL - XR, 1.6, 2.4), (0, LOW + 2.6, (z0 + z1) / 2), ST(.3))
    for z in (z0 + 5.0, z1 - 5.0):
        for x in (-12.0, 12.0): a.b((1.4, .3, 3.6), (x, LOW - .16, z), ST(.36)); a.b((1.2, .05, 3.3), (x, LOW - .32, z), GL(.42))
    a.b((XL - XR + 2.4, .6, z1 - z0), (0, F - .34, (z0 + z1) / 2), pc(.34)); a.b((XL - XR + 2.4, 1.0, z1 - z0 + 1.2), (0, TOP + .5, (z0 + z1) / 2), pc(.2))
    for i in range(int((XL - XR) / 6.0)): a.b((6.0 - .06, .1, z1 - z0 - .06), (XR + 3.0 + i * 6.0, F - .02, (z0 + z1) / 2), LT(.36 + (i % 2) * .03, i))   # epoxy floor in bays
    tx, tz = 13.0, ZW1 + 10.0                                                                                               # the smashed specimen tank
    a.add(at(lathe([(0, 0), (2.9, 0), (2.9, .7), (2.5, .9), (2.5, 1.5), (0, 1.5)], 22), (tx, F, tz)), ST(.34), True)
    for q in range(6): a.c(.2, .6, (tx + math.cos(q) * 2.7, F + .7, tz + math.sin(q) * 2.7), ST(.5), 8)
    for k in range(16):
        t0, t1 = k * math.tau / 16, (k + 1) * math.tau / 16; h = rng.uniform(.3, 3.4) if k % 3 else rng.uniform(.1, .5)
        hx(a, [(tx + math.cos(t) * r, F + 1.5 + hh, tz + math.sin(t) * r) for t in (t0, t1) for r in (2.3, 2.4) for hh in (0, h * (1 if t == t0 else rng.uniform(.4, 1)))], GL(.7))
    a.c(2.35, .06, (tx, F + 1.52, tz), FR(.82), 22)
    a.add(at(lathe([(0, 0), (2.7, 0), (2.7, .5), (2.4, .7), (.8, .9), (0, .95)], 22), (tx - 5.0, F + .45, tz + 2.6), (14, 30, -9)), ST(.4), True)
    for q in (-.9, .9): a.c(.22, .9, (tx - 5.0 + q, F + 1.2, tz + 2.3), IR(.3), 8, (14, 30, -9))
    for q in range(5):
        x, z = tx + rng.uniform(-1, 1), tz + rng.uniform(-1, 1)
        a.t([(x, LOW + .2, z), (x + rng.uniform(-.5, .5), LOW - 4.5, z + rng.uniform(-.4, .4)), (x + rng.uniform(-1, 1), F + 4.0 + q * .8, z + rng.uniform(-1, 1))], .1, (CV(.3) if q % 2 else IR(.22)), 6)
    for k in range(30): x, z = tx + rng.uniform(-6, 5), tz + rng.uniform(-6, 5); a.b((rng.uniform(.2, .7), .04, rng.uniform(.15, .5)), (x, F + .03, z), GL(.72), 0, (0, rng.uniform(0, 180), 0))
    g = At(P, -10.0, F, ZW1 + 6.5, -20)                                                                                     # overturned gurney
    g.b((2.4, .2, 6.2), (0, 1.3, 0), ST(.46), .05, (0, 0, 80)); g.b((2.2, .18, 6.0), (.35, 1.3, 0), CV(.42), 0, (0, 0, 80))
    for z in (-2.6, 2.6): g.t([(-.9, .3, z), (.8, 2.2, z)], .07, ST(.5), 6); g.c(.25, .12, (.9, 2.4, z), IR(.2), 10, (0, 0, 90))
    ew = wall(P, 'E', XL)                                                                                                    # the map's own furniture: bench + pegboard, cabinets
    ew.put(A.workbench(), -192.0, None, F, 0); ew.put(A.pegboard(5, 8.0, 4.5), -192.0, None, F + 4.4, 0)
    for k, zz in enumerate((182.6, 184.4)): ew.put(A.filing_cabinet(11 + k, 4, 2 if k else -1), -zz, None, F, 0)
    wall(P, 'W', XR).put(A.filing_cabinet(14, 3, 1), 182.8, None, F, 0)
    card(ew, 'damp', -(ZW1 + 6.0), F + 9.5, .3, 3.0, 4.5, .15)
    floor_card('scuff', 0, (z0 + z1) / 2, 16, 10, 5, .25); floor_card('splash', tx - 1, tz - 2.8, 7, 5, 20, .4)
    return P


# ------------------------------------------------------------------ the Specimen Wing below the window (zone 3's first look)
def wing():
    P = Prop(N_ + 'LabWing'); a = At(P, 0, 0, 0); rng = random.Random(51); f, top, z0, z1 = F - 20.0, TOP - 2.0, ZE + 1.2, ZE + 50.0; HW = 28.0
    a.b((2 * HW, .6, z1 - z0), (0, f - .3, (z0 + z1) / 2), pc(.3)); a.b((2 * HW, .6, z1 - z0), (0, top + .3, (z0 + z1) / 2), pc(.2))
    for s in (-1, 1):
        sd = 'E' if s > 0 else 'W'; w = wall(P, sd, s * HW); u0, u1 = sorted((U[sd](0, z0), U[sd](0, z1)))
        backing(w, u0, u1, f, top, .8, [], LT(.36))
        for k in range(int((u1 - u0) / 3.2)):
            for yy in (f + 3.0, f + 8.0, f + 13.0, f + 18.0): w.b((3.1, 4.8, .16), (u0 + 1.6 + k * 3.2, yy, -.08), ST(.4)); w.b((2.7, 4.4, .1), (u0 + 1.6 + k * 3.2, yy, -.2), LT(rng.uniform(.38, .5)))   # seen through glass: frame + inset only
    a.b((2 * HW, top - f, .6), (0, (f + top) / 2, z1 + .3), LT(.36)); a.b((2 * HW, F - f + 4.0, .6), (0, (f + F + 4.0) / 2, z0 - .3), pc(.32))
    a.b((7.0, .3, z1 - z0), (0, f + .15, (z0 + z1) / 2), ST(.3))
    for s in (-1, 1):
        a.b((.12, .12, z1 - z0), (s * 3.5, f + 3.2, (z0 + z1) / 2), ST(.5))
        for z in range(int(z0) + 1, int(z1), 3): a.b((.1, 3.2, .1), (s * 3.5, f + 1.6, z), ST(.5))
        for k in range(6):
            x, z = s * 11.0, z0 + 5.0 + k * 8.0; br = k == 1 and s > 0
            a.add(at(lathe([(0, 0), (3.2, 0), (3.2, 1.2), (2.8, 1.5), (0, 1.5)], 12), (x, f, z)), ST(.34), True)
            a.add(at(lathe([(0, 0), (3.0, 0), (3.0, 1.0), (1.3, 1.9), (0, 2.0)], 12), (x, f + 14.5, z)), ST(.34), True)
            for q in range(4): a.b((.3, 13.0, .3), (x + math.cos(q * 1.57 + .78) * 2.7, f + 8.0, z + math.sin(q * 1.57 + .78) * 2.7), ST(.44))
            if not br: a.c(2.5, 13.0, (x, f + 1.5, z), GL(.55), 14)
            a.c(2.3, 11.6 if not br else 1.4, (x, f + 1.55, z), S('tile', base=.92), 10)
            for q in range(3): a.t([(x + (q - 1) * .9, f + 16.5, z), (x + (q - 1) * 1.0, top - .2, z + (q - 1) * .7)], .16, IR(.25), 6)
    return P


# ------------------------------------------------------------------ what was left behind (the post-apocalyptic layer)
def debris():
    """loose things on every floor, each with a reason: the last stand at the outer door (casings, a crate), the
    decon chamber where it came down (ceiling panels, a hazmat helmet, a torn glove), the papers and vials of the people
    who ran; then the placed dirt: trodden paths, decon water lines, rust runs under the nozzles"""
    P = Prop(N_ + 'LabDebris'); a = At(P, 0, 0, 0); rng = random.Random(61); zA, zB = ZA1, ZW0; zm = (ZB1 + ZA0) / 2
    for k in range(22):                                                                                                     # casings by the outer door
        x, z = rng.uniform(-8, 4), rng.uniform(ZA0 - 7, ZA0 - 2.0); a.c(.045, .2, (x, F + .1, z), BS(.6, k), 6, (0, rng.uniform(0, 180), 90))
    for k in range(3): x = rng.uniform(-10, 10); z = rng.uniform(ZB1 + 3, ZA0 - 3); a.b((1.2, .3, .8), (x, F + .15, z), CV(.3), .03, (0, rng.uniform(0, 90), 0))   # dropped cases
    vx, vz = VENT                                                                                                           # the airlock: under the vent
    a.b((2.6, .06, 2.5), (vx - 3.0, F + .35, vz + 2.0), SS(.38), 0, (14, 32, -9)); a.b((2.6, .06, 2.5), (vx + 2.0, F + .2, vz - 3.2), SS(.36), 0, (-6, -20, 5))
    h = At(P, -3.5, F + .05, zA + 3.0, 40); h.add(at(lathe([(0, 0), (.55, 0), (.62, .3), (.55, .7), (.3, .95), (0, 1.0)], 14), (0, 0, 0), (0, 0, 70)), HZ(.55), True)
    h.b((.05, .5, .6), (.45, .55, 0), GL(.4), 0, (0, 0, 70))
    hx(a, [(3.5 + rng.uniform(-.4, .4), F + .08 + rng.uniform(0, .12), zB - 4.0 + rng.uniform(-.3, .3)) for _ in range(12)], HZ(.5))             # a torn glove
    for k in range(16):                                                                                                     # papers
        x, z = (rng.uniform(-AW + .5, AW - .5), rng.uniform(zA + .5, zB - .5)) if k < 4 else (rng.uniform(-20, 20), rng.uniform(ZW1 + 1, ZE - 5)) if k < 12 else (rng.uniform(-12, 12), rng.uniform(ZB1 + 2, ZA0 - 2))
        a.b((.85, .02, 1.1), (x, F + .07 + k * .004, z), LT(.82 - k * .01), 0, (rng.uniform(-6, 6), rng.uniform(0, 180), 0))
    for k in range(12):                                                                                                     # a tray of vials, dropped
        x, z = -3.0 + rng.uniform(-1.4, 1.4), ZW1 + 14.0 + rng.uniform(-1, 1); a.c(.09, .5, (x, F + .1, z), GL(.65), 6, (0, rng.uniform(0, 180), 90))
    a.b((1.6, .1, 1.1), (-3.4, F + .25, ZW1 + 13.7), ST(.45), .02, (0, 20, 9))
    ch = At(P, 6.0, F, ZW1 + 14.5, -50)                                                                                     # office chair, over
    ch.b((1.6, .25, 1.6), (0, .9, .3), CV(.28), .05, (90, 0, 0)); ch.b((1.6, 1.6, .25), (0, .3, -.6), CV(.26), .05); ch.c(.1, 1.3, (0, .9, .9), ST(.5), 8, (90, 0, 0))
    for q in range(5): ch.t([(0, .9, 1.55), (math.cos(q * 1.26) * .9, .9 + math.sin(q * 1.26) * .9, 1.6)], .05, ST(.4), 5)
    # placed dirt (cards; seated on the real faces by the export)
    floor_card('scuff', 0, zm, 16, 9, 4, .15, F + .08); floor_card('splash', -6.0, ZA0 - 3.0, 6, 5, 30, .3, F + .08); floor_card('scuff', -14.0, zm - 4, 8, 6, 60, .2, F + .08)
    floor_card('splash', 0, (zA + zB) / 2, 8, 10, 10, .35, F + .1); floor_card('scuff', 1.0, (ZW1 + ZE) / 2, 16, 10, -6, .2, F + .08)
    for side, c_, u0 in (('W', -AW, zA), ('E', AW, -zB)):
        w = wall(P, side, c_); mw = (zB - zA) / 9
        # (user 2026-12-18: "same stain across these walls, vary it and not so many"): a few, each its own kind, size and
        # height, never on a panel rhythm, and the two walls differ
        for kind, m_, y, cw, chh, tr in ((('damp', 1.3, 2.2, 3.4, 3.0, .3), ('soot', 6.2, 9.5, 2.0, 2.6, .35)) if side == 'W' else
                                          (('tide', 2.7, 1.3, 4.6, 1.4, .3), ('fade', 5.4, 6.8, 1.8, 3.2, .4), ('scuff', 7.8, 2.0, 1.4, 1.1, .35))):
            card(w, kind, u0 + mw * m_, F + y, .22, cw, chh, tr)
    for side, c_, u0, u1 in (('W', XR, ZB1, ZA0), ('E', XL, -ZA0, -ZB1)):
        w = wall(P, side, c_); card(w, 'lime', (u0 + u1) / 2 + 3.5, F + 19.0, .25, 2.6, 4.0, .2)
    return P

JOBS_Z1 = [(bore, 8), (bay, 14), (wall_a, 10), (wall_b, 8), (airlock, 14), (obs, 14), (wing, 8), (debris, 10)]
