# Blackwell props B: service corridor, kitchen, laundry, theatre, isolation, hydrotherapy, electrotherapy suite,
# morgue + generator, Sub-Level B. Origin bottom centre, front -Z; wall props back on z 0.
from bw_kit import *
from bw_props_a import OAK, IRON, BRASS, STEEL, CANV, PAPER, PAINT, GLASS, bx, cy, legs4
import math, random, bmesh
from pro_lib import rock_pts

CONC = lambda b=.5, s=0: S('concrete', base=b, up=.08, jit=.05, seed=s)
TILE = lambda b=.75, s=0: S('tile', base=b, up=.08, jit=.03, seed=s)
MARBLE = lambda b=.78, s=0: S('terrazzo', base=b, up=.06, jit=.03, seed=s)


# ------------------------------------------------------------------ service / pipes
def pipe_run(L=12.0, seed=0, n=3):
    """ceiling pipe bundle along x (hang prop, origin = ceiling): hangers, 2-3 pipes with flanges + a valve wheel,
    one lagged (canvas wrapped) pipe"""
    P = Prop('PipeRun%d_s%d' % (int(L), seed)); rng = random.Random(seed)
    for x in [-L / 2 + 1 + k * 4 for k in range(int((L - 1) / 4) + 1)]:
        bx(P, (.15, 1.4, .15), (x, -.7, -.4), IRON(.3)); bx(P, (.15, .12, 2.4), (x, -1.45, .4), IRON(.32))
    for k in range(n):
        r = [.28, .2, .35][k]; z = -.4 + k * .75; y = -1.45 - r - .02
        P.add(at(cyl(r, L, 6, 0, None, -L / 2), (0, y, z), (0, 0, 90)), CANV(.6) if k == 2 else IRON(.36 + k * .05))
        for x in [-L / 2 + 3 + j * 12 for j in range(int((L - 3) / 12) + 1)]:
            P.add(at(cyl(r + .12, .25, 8, 0, None, -.125), (x, y, z), (0, 0, 90)), IRON(.3))
    vx = rng.uniform(-L / 3, L / 3)
    P.add(at(ring_tube(V(0, 0, 0), .45, .06, 10, 3), (vx, -2.5, -.4), (0, 0, 0)), S('brass', base=.4))
    cy(P, .06, .8, (vx, -2.5, -.4), IRON(.3), 4)
    for k in range(3): P.add(tube([V(vx, -2.5, -.4), V(vx + .45 * math.cos(k * 2.09), -2.5, -.4 + .45 * math.sin(k * 2.09))], .04, 3, False, False), S('brass', base=.4))   # wheel spokes
    return P


def laundry_cart(seed=0):
    """canvas laundry bin on a wheeled iron frame, half full of sheets"""
    P = Prop('LaundryCart_s%d' % seed); rng = random.Random(seed); W, L, H = 3.0, 4.4, 3.4
    for sx in (-1, 1):
        for sz in (-1, 1): cy(P, .06, H, (sx * W / 2, .35, sz * L / 2), IRON(.4), 5); cy(P, .2, .12, (sx * W / 2, .2, sz * L / 2), IRON(.25), 8, (90, 0, 0))
    for y in (1.0, H + .35):
        P.add(tube([V(-W / 2, y, -L / 2), V(W / 2, y, -L / 2), V(W / 2, y, L / 2), V(-W / 2, y, L / 2), V(-W / 2, y, -L / 2)], .06, 4, False, False), IRON(.42))
    P.add(hull([V(x * (W / 2 - .05) * s, y, z * (L / 2 - .05) * s) for x in (-1, 1) for z in (-1, 1) for (y, s) in ((1.0, .92), (H + .3, 1.0))]), CANV(.54, seed))
    for k in range(4): bx(P, (rng.uniform(1.5, 2.5), .6, rng.uniform(1.5, 2.5)), (rng.uniform(-.5, .5), H - .2 + k * .2, rng.uniform(-1, 1)), PAPER(.78, k), .2, (rng.uniform(-15, 15), rng.uniform(0, 90), rng.uniform(-15, 15)))
    return P


def washer():
    """industrial drum washer: riveted steel cabinet, round porthole door, gauge, drive belt guard, pipes up"""
    P = Prop('Washer')
    bx(P, (6.0, 5.6, 4.6), (0, 3.0, 0), STEEL(.48), .15); bx(P, (6.4, .4, 5.0), (0, .2, 0), CONC(.4))
    P.add(at(ring_tube(V(0, 0, 0), 1.5, .25, 16, 6), (-.6, 3.1, -2.35), (90, 0, 0)), STEEL(.66))
    P.add(at(cyl(1.4, .1, 16), (-.6, 3.1, -2.32), (90, 0, 0)), GLASS(.3))
    bx(P, (.6, .9, .3), (.95, 3.1, -2.5), STEEL(.7)); P.add(at(cyl(.4, .12, 10), (2.2, 4.6, -2.35), (90, 0, 0)), BRASS(.55)); P.add(at(cyl(.32, .05, 10), (2.2, 4.6, -2.42), (90, 0, 0)), PAPER(.86))
    for x in (-2.8, 2.8): [P.add(at(cyl(.07, .1, 5), (x, y, -2.32), (90, 0, 0)), IRON(.3)) for y in (1.0, 2.0, 3.0, 4.0, 5.0)]
    bx(P, (1.0, 3.0, 4.2), (3.5, 2.8, 0), PAINT(.38)); cy(P, .3, 6.0, (-2.0, 5.8, 1.6), IRON(.36), 8); cy(P, .22, 6.0, (-1.2, 5.8, 1.6), IRON(.4), 8)
    return P


def mangle():
    """laundry mangle: cast-iron side frames, two big rollers, crank wheel, feed table"""
    P = Prop('Mangle')
    for x in (-2.6, 2.6): P.add(hull([V(x + dx, y, z) for dx in (-.2, .2) for (y, z) in ((0, -1.6), (0, 1.6), (4.6, -.8), (4.6, .8))]), IRON(.3))
    for y in (2.8, 3.9): cy(P, .55, 5.2, (0, y, 0), PAPER(.72) if y < 3 else OAK(.5), 12, (0, 0, 90)) if False else P.add(at(cyl(.55, 5.2, 12, 0, None, -2.6), (0, y, 0), (0, 0, 90)), PAPER(.72) if y < 3 else OAK(.5))
    P.add(at(ring_tube(V(0, 0, 0), 1.6, .12, 14, 4), (2.95, 3.4, 0), (0, 0, 90)), IRON(.36))
    for k in range(4): t = k * math.pi / 2; P.add(tube([V(2.95, 3.4, 0), V(2.95, 3.4 + math.sin(t) * 1.6, math.cos(t) * 1.6)], .07, 4, False, False), IRON(.36))
    bx(P, (5.0, .15, 2.4), (0, 2.6, -2.0), OAK(.46)); bx(P, (.15, 1.6, .15), (-2.3, 1.8, -3.0), IRON(.3)); bx(P, (.15, 1.6, .15), (2.3, 1.8, -3.0), IRON(.3))
    return P


def range_island():
    """kitchen range island: a long cast-iron range with oven doors + brass rails, hob plates, big pots, and a hood on
    chains above (hood part of the prop, top at 13): the kitchen's loop island; 14 x 5"""
    P = Prop('RangeIsland'); L, D = 14.0, 5.0
    bx(P, (L, 3.2, D), (0, 1.6, 0), IRON(.2), .1); bx(P, (L + .4, .3, D + .4), (0, .15, 0), CONC(.4))
    bx(P, (L + .2, .3, D + .2), (0, 3.35, 0), IRON(.32))
    for sz in (-1, 1):
        for k in range(4):
            x = -L / 2 + 1.75 + k * 3.5; bx(P, (2.8, 2.0, .15), (x, 1.6, sz * (D / 2 + .05)), IRON(.28, k)); cy(P, .1, .3, (x, 2.3, sz * (D / 2 + .25)), BRASS(.5), 6, (90, 0, 0))
        P.add(tube([V(-L / 2, 2.9, sz * (D / 2 + .5)), V(L / 2, 2.9, sz * (D / 2 + .5))], .06, 5, True, True), BRASS(.55))
    for k in range(6): P.add(at(cyl(.9, .08, 8), (-L / 2 + 1.6 + k * 2.15, 3.5, -.9 if k % 2 else .9)), IRON(.4))
    rng = random.Random(3)
    for k in range(3):
        # stock pots: a real wall (rolled rim, inside + base you can see into), two lug handles, a lid on one
        x = -L / 2 + 1.6 + (2 * k + 1) * 2.15; r = (.8, 1.05, .9)[k]; h = r * 1.25; z = .9 if k % 2 == 0 else -.9
        P.add(at(lathe([(0, 0), (r, 0), (r, h), (r + .1, h + .06), (r - .08, h), (r - .08, .12), (0, .12)], 10), (x, 3.55, z)), STEEL(.5, k))
        for sx in (-1, 1): P.add(at(box((.3, .14, .4), 0), (x + sx * (r + .12), 3.55 + h - .25, z)), STEEL(.4))
        if k == 1: P.add(at(lathe([(r + .04, 0), (r * .5, .25), (.15, .3), (.15, .45), (0, .47)], 10), (x, 3.55 + h + .02, z)), STEEL(.6))
    for sx in (-1, 1):
        for sz in (-1, 1): P.add(tube([V(sx * (L / 2 - 1), 10.5, sz * 1.8), V(sx * (L / 2 - 1), 14, sz * 1.8)], .04, 3, False, False), IRON(.3))
    P.add(hull([V(x, 10.5, z) for x in (-L / 2 - .3, L / 2 + .3) for z in (-D / 2 - .3, D / 2 + .3)] + [V(x, 12.2, z) for x in (-L / 2 + 1.5, L / 2 - 1.5) for z in (-1.2, 1.2)]), STEEL(.42))
    return P


def prep_table(seed=0):
    P = Prop('PrepTable_s%d' % seed); rng = random.Random(seed)
    bx(P, (8.0, .2, 3.0), (0, 3.2, 0), STEEL(.62)); bx(P, (7.6, .1, 2.6), (0, 1.0, 0), STEEL(.5)); legs4(P, 7.8, 2.8, 3.1, .1, STEEL(.5), .15)
    for k in range(rng.randint(2, 4)): P.add(at(lathe([(0, 0), (.5, 0), (.55, .5)], 8), (rng.uniform(-3, 3), 3.3, rng.uniform(-.8, .8))), STEEL(.55))
    bx(P, (1.6, .15, 1.0), (-2.0, 3.37, .3), OAK(.5))
    return P


# ------------------------------------------------------------------ theatre
def operating_table():
    """cast-iron pedestal operating table: hydraulic column, wide foot, padded top in two hinged sections, head rest,
    side rails, a strap; empty"""
    P = Prop('OperatingTable')
    P.add(at(lathe([(1.6, 0), (1.6, .3), (1.2, .5), (.5, .7), (.45, 2.6), (.8, 2.9), (0, 3.0)], 10), (0, 0, 0)), IRON(.3), True)
    bx(P, (2.4, .3, 7.0), (0, 3.15, 0), STEEL(.55)); bx(P, (2.2, .35, 6.6), (0, 3.5, -.2), CANV(.36), .12)
    bx(P, (1.4, .3, 1.2), (0, 3.55, 3.6), CANV(.36), .1, (12, 0, 0))
    for sx in (-1, 1): P.add(tube([V(sx * 1.25, 3.2, -3.2), V(sx * 1.25, 3.2, 3.2)], .05, 4, False, False), STEEL(.66))
    bx(P, (2.5, .08, .5), (0, 3.7, -1.0), CANV(.5)); bx(P, (.3, .2, .2), (1.2, 3.7, -1.0), BRASS(.5))
    return P


def surgical_lamp():
    """theatre lamp hanging from the ceiling (origin = ceiling): a ring of 5 reflector heads round a big centre dome on a
    yoke + counterweighted arm (glow 'surgical' under each head)"""
    P = Prop('SurgicalLamp')
    P.add(at(cyl(.6, .3, 10), (0, -.3, 0)), STEEL(.6)); cy(P, .15, 3.0, (0, -3.3, 0), STEEL(.55), 8)
    P.add(tube([V(0, -3.3, 0), V(1.6, -3.6, 0), V(1.6, -4.4, 0)], .12, 6, False, False), STEEL(.58))
    c = V(1.6, -4.6, 0)
    P.add(at(lathe([(0, 0), (1.3, -.1), (1.7, -.6), (1.75, -.75)], 14), c), STEEL(.72), True)
    P.gadd(at(cyl(1.5, .04, 14), c + V(0, -.78, 0)), 'surgical')
    for k in range(5):
        t = k * math.tau / 5; q = c + V(math.cos(t) * 2.6, -.3, math.sin(t) * 2.6)
        P.add(tube([c, q], .07, 4, False, False), STEEL(.6))
        P.add(at(lathe([(0, 0), (.55, -.05), (.7, -.45)], 10), q), STEEL(.68))
        P.gadd(at(cyl(.6, .03, 10), q + V(0, -.47, 0)), 'surgical')
    return P


def instrument_trolley(seed=0):
    P = Prop('InstrTrolley_s%d' % seed); rng = random.Random(seed)
    for y in (1.2, 3.3): bx(P, (2.8, .08, 1.6), (0, y, 0), STEEL(.66))
    legs4(P, 2.7, 1.5, 3.3, .05, STEEL(.55), .05); [cy(P, .12, .1, (sx * 1.3, .12, sz * .7), IRON(.25), 6, (90, 0, 0)) for sx in (-1, 1) for sz in (-1, 1)]
    P.add(hull([V(x, 3.38, z) for x in (-1.0, 1.0) for z in (-.5, .5)] + [V(x, 3.6, z) for x in (-.9, .9) for z in (-.45, .45)]), STEEL(.72))
    for k in range(7): bx(P, (.05, .03, .9), (-.8 + k * .26, 3.65, rng.uniform(-.2, .2)), STEEL(.8), 0, (0, rng.uniform(-10, 10), 0))
    P.add(at(lathe([(0, 0), (.45, .02), (.55, .18)], 8), (.6, 1.235, 0)), STEEL(.7))
    return P


def scrub_sink(n=3):
    """long glazed scrub trough (wall prop) on iron pedestals, surgeon's wall taps (plate, valve, elbow levers, gooseneck
    spout), a waste trap per bowl, tiled splashback"""
    P = Prop('ScrubSink%d' % n); L = n * 3.0
    bx(P, (L, 1.6, 2.2), (0, 3.3, -1.1), PAPER(.86), .15); bx(P, (L - .4, 1.0, 1.6), (0, 3.7, -1.1), PAPER(.6))
    for x in (-L / 2 + .5, L / 2 - .5): bx(P, (.5, 2.5, 1.8), (x, 1.25, -1.0), IRON(.34))
    bx(P, (L, 3.0, .1), (0, 5.6, -.05), TILE(.82))
    for k in range(n):
        # a surgeon's wall tap (user 2026-12-12: the taps were bare bent tubes): chrome base plate on the tiles, a valve body
        # out of it, two long elbow levers on bosses, a tall gooseneck spout ending in a nozzle over the bowl; under the
        # trough a waste pipe with a trap back into the wall (the old knee-tap box hung in the air)
        x = -L / 2 + 1.5 + k * 3.0
        bx(P, (1.1, .55, .08), (x, 4.95, -.14), STEEL(.62), .03)                                          # base plate
        P.add(at(cyl(.13, .34, 8), (x, 4.95, -.16), (-90, 0, 0)), STEEL(.7))                               # valve body
        P.add(at(cyl(.16, .08, 8), (x, 4.95, -.46), (-90, 0, 0)), STEEL(.6))                               # its front cap
        P.add(tube([V(x, 5.0, -.36), V(x, 5.62, -.4), V(x, 5.82, -.62), V(x, 5.7, -.9), V(x, 5.4, -1.08)], .065, 6, False, False), STEEL(.74))
        P.add(at(cyl(.09, .16, 6), (x, 5.28, -1.1)), STEEL(.6))                                             # nozzle
        for sx in (-1, 1):
            P.add(at(cyl(.1, .16, 6), (x + sx * .38, 4.95, -.16), (-90, 0, 0)), STEEL(.66))                 # lever boss
            P.add(tube([V(x + sx * .38, 4.95, -.3), V(x + sx * .5, 4.98, -.55), V(x + sx * .58, 5.02, -.95)], .045, 4, False, False), STEEL(.7))
            P.add(at(sphere(.08, 6, 4), (x + sx * .58, 5.02, -.97)), PAPER(.9))                              # porcelain lever tip
        P.add(tube([V(x, 2.55, -1.1), V(x, 1.7, -1.1), V(x, 1.45, -.9), V(x, 1.7, -.6), V(x, 1.75, -.06)], .1, 5, False, False), IRON(.3))   # waste + trap
        P.add(at(cyl(.18, .1, 6), (x, 1.75, -.005), (-90, 0, 0)), IRON(.34))                                 # wall flange
    return P


def gallery_rail(L=10.0):
    """theatre gallery rail: iron posts + oak top rail + lower rail and a modesty kick plate (x run, centred)"""
    P = Prop('GalleryRail%d' % int(L))
    n = int(L / 2)
    for k in range(n + 1): bx(P, (.2, 3.6, .2), (-L / 2 + k * L / n, 1.8, 0), IRON(.34))
    P.add(tube([V(-L / 2, 3.7, 0), V(L / 2, 3.7, 0)], .22, 6, True, True, flat=(1.4, .7)), OAK(.48))
    P.add(tube([V(-L / 2, 1.8, 0), V(L / 2, 1.8, 0)], .06, 4, True, True), IRON(.36))
    bx(P, (L, .8, .1), (0, .4, 0), IRON(.3))
    return P


# ------------------------------------------------------------------ isolation + hydro
def cell_door(seed=0, open_deg=0, W=4.0, H=8.0):
    """padded cell door (door hook stand-in): heavy oak leaf sheathed in steel, a T observation slot with a sliding
    cover, a food hatch, two big bolts + a lock box; W wide, H tall (6 x 9: bed width, review 2026-12-11), origin =
    bottom centre of the opening"""
    P = Prop('CellDoor_s%d' % seed)
    leaf = Prop('t')
    bx(leaf, (W - .1, H - .05, .35), (0, H / 2, 0), STEEL(.42, seed))
    for k in range(4): bx(leaf, (W - .3, .06, .04), (0, 1.0 + k * 2.0, -.2), STEEL(.32))
    bx(leaf, (1.6, .35, .05), (0, 6.2, -.19), IRON(.1)); bx(leaf, (.35, 1.3, .05), (0, 5.4, -.19), IRON(.1))
    bx(leaf, (1.8, .5, .08), (0, 6.2, -.24), STEEL(.55)); bx(leaf, (1.4, .7, .06), (0, 3.4, -.22), STEEL(.5))
    # free (lock) end at -x, hinge end at +x: the game swings the leaf about its +x end in Roblox axes (review 2026-12-11:
    # hinges were on the free edge, bolts on the jamb edge)
    E = -1
    for y in (2.2, 6.9): bx(leaf, (1.4, .25, .2), (E * (W / 2 - .9), y, -.3), IRON(.4)); bx(leaf, (.25, .5, .25), (E * (W / 2 - .2), y, -.3), IRON(.35))
    bx(leaf, (.7, .9, .3), (E * (W / 2 - .7), 4.5, -.3), IRON(.32))
    for k in range(4): bx(leaf, (W - .3, .06, .04), (0, 1.0 + k * 2.0, .2), STEEL(.32))                  # ward face: straps
    bx(leaf, (1.9, .55, .05), (0, 6.2, .2), STEEL(.5)); bx(leaf, (1.5, .8, .05), (0, 3.4, .2), STEEL(.46))   # slot + hatch frames
    for y in (1.2, 4.5, 7.8):                                                                         # three strap hinges on the jamb end
        for z in (-.2, .2): bx(leaf, (1.8, .3, .06), (-E * (W / 2 - .9), y, z), IRON(.3))
        P_ = leaf; P_.add(at(cyl(.12, .8, 8), (-E * (W / 2 - .02), y - .4, 0)), IRON(.3))           # knuckle on the edge
    leaf.add(tube([V(E * (W / 2 - .7), 3.9, .2), V(E * (W / 2 - .7), 3.9, .5), V(E * (W / 2 - .7), 5.1, .5), V(E * (W / 2 - .7), 5.1, .2)], .06, 4, True, True), IRON(.4))   # pull, free end
    import bw_place
    if open_deg: bw_place.placed(leaf, (0, 0, 0), (0, open_deg, 0))
    P.solid = leaf.solid
    return P


def security_gate(W=12.0, H=11.0, gap=8.0):
    """steel security gate across a corridor: flat-bar frame, round bars, a wicket door standing open, chain + padlock
    hanging, warning plate (blank)"""
    P = Prop('SecurityGate%d' % int(W))
    for x in (-W / 2, W / 2): bx(P, (.4, H, .5), (x, H / 2, 0), IRON(.34))
    dx0, dx1 = -W / 2 + .5, -W / 2 + .5 + gap                           # one leaf swung open (bosses fit)
    bx(P, (W + .4, .5, .5), (0, H - .25, 0), IRON(.34)); bx(P, (W / 2 - dx1, .3, .3), ((dx1 + W / 2) / 2, 3.6, 0), IRON(.3))
    x = -W / 2 + .5
    while x < W / 2 - .3:
        if not (dx0 < x < dx1): cy(P, .07, H - .5, (x, 0, 0), IRON(.4), 5)
        x += .6
    for k in range(int(gap / .6)): cy(P, .07, H - .8, (dx0 - .1 + k * .6 * math.cos(math.radians(80)), 0, -k * .6 * math.sin(math.radians(80))), IRON(.42), 5)
    for y in (1.0, 3.6, H - 1.0): P.add(tube([V(dx0 - .1, y, 0), V(dx0 - .1 + gap * math.cos(math.radians(80)), y, -gap * math.sin(math.radians(80)))], .1, 4, True, True), IRON(.36))
    for k in range(6): P.add(at(ring_tube(V(0, 0, 0), .16, .045, 6, 3), (dx1 + .3, 4.2 - k * .28, -.35), (0 if k % 2 else 90, 0, 0)), STEEL(.55))
    bx(P, (.45, .55, .2), (dx1 + .3, 2.4, -.35), BRASS(.45))
    pw = min(2.4, W / 2 - dx1 - .4); bx(P, (pw, 1.4, .06), ((dx1 + W / 2) / 2, 8.5, -.3), PAPER(.78))
    return P


def rubble(seed=0, r=4.0, flat=.45):
    """fallen ceiling + floor rubble mound: plaster slabs, lath strips, bricks, dust. The core sits on y 0 and every
    other piece is dropped onto the heap (bw_kit.settle) so it rests where it landed (user 2026-12-12: rubble floated:
    the core's bottom was at -1.1, so loose() lifted the whole heap and every piece placed for a floor at 0 hung in the air)"""
    P = Prop('Rubble_s%d' % seed); rng = random.Random(seed)
    core = hull(rock_pts((r * .8, r * flat * .8, r * .65), n=18, seed=seed))
    core.verts.ensure_lookup_table(); y0 = min(v.co.y for v in core.verts)
    bmesh.ops.translate(core, vec=V(0, -y0, 0), verts=core.verts)                     # flat on the floor (y 0)
    P.add(core, CONC(.5))
    for k in range(9):                                       # mixed lumps over the core (one big hull read as a blob)
        a = rng.uniform(0, math.tau); d = rng.uniform(.2, .75) * r; q = rng.uniform(.35, .8) * r * .5
        P.add(settle(P, at(rock((q, q * .6, q * .85), seed=seed * 31 + k, n=12, flat=.4), (math.cos(a) * d, 0, math.sin(a) * d), (0, rng.uniform(0, 360), 0)), .08),
              S(('plaster', 'concrete', 'terrazzo')[k % 3], base=rng.uniform(.38, .6), up=.2, jit=.06, seed=k))
    for k in range(7):                                       # plaster slabs, tipped as they fell
        a = rng.uniform(0, math.tau); d = rng.uniform(.3, r * .9)
        P.add(settle(P, at(box((rng.uniform(1, 2.8), .25, rng.uniform(.8, 2.0)), .03), (math.cos(a) * d, 0, math.sin(a) * d), (rng.uniform(-18, 18), rng.uniform(0, 180), rng.uniform(-18, 18))), .05),
              S('plaster', base=rng.uniform(.5, .7)))
    for k in range(10):                                      # loose bricks
        a = rng.uniform(0, math.tau); d = rng.uniform(.5, r * 1.1)
        P.add(settle(P, at(box((.7, .35, .35), .03), (math.cos(a) * d, 0, math.sin(a) * d), (0, rng.uniform(0, 180), 0)), .04),
              S('brick', base=rng.uniform(.4, .55)))
    for k in range(5):                                       # lath strips lying on the heap
        a = rng.uniform(0, math.tau)
        P.add(settle(P, at(box((.1, .08, rng.uniform(2, 4)), 0), (math.cos(a) * r * .5, 0, math.sin(a) * r * .5), (rng.uniform(-12, 12), rng.uniform(0, 180), 0)), .03), OAK(.4))
    return P


def hydro_tub(seed=0, covered=True):
    """continuous-bath tub: porcelain tub on a plinth, a canvas cover laced over it with a head hole, taps + thermometer"""
    P = Prop('HydroTub_s%d' % seed); L, W = 7.0, 3.2
    bx(P, (W + .6, .5, L + .6), (0, .25, 0), TILE(.6))
    P.add(hull([V(x * s, y, z * s2) for x in (-W / 2, W / 2) for z in (-L / 2, L / 2) for (y, s, s2) in ((.5, .85, .9), (2.8, 1.0, 1.0))]), PAPER(.88), True)
    P.add(at(box((W - .5, .1, L - .5), 0), (0, 2.7, 0)), PAPER(.6))
    if covered:
        P.add(hull([V(x, y, z) for x in (-W / 2 - .05, W / 2 + .05) for (y, z) in ((2.9, -L / 2 - .05), (3.1, L / 2 - 1.4))]), CANV(.6, seed))
        P.add(at(ring_tube(V(0, 0, 0), .6, .1, 10, 4), (0, 3.15, L / 2 - 1.0)), CANV(.5))
        for z in [-L / 2 + .6 + k * .9 for k in range(7)]: [bx(P, (.06, .5, .06), (sx * (W / 2 + .1), 2.75, z), CANV(.4), 0) for sx in (-1, 1)]
    for x in (-.5, .5): P.add(tube([V(x, 2.6, L / 2 + .3), V(x, 3.6, L / 2 + .3), V(x, 3.6, L / 2 - .1)], .07, 5, False, True), BRASS(.55))
    cy(P, .12, 1.4, (1.2, 2.8, L / 2 + .25), GLASS(.6), 6)
    return P


def control_panel():
    """hydrotherapy wall control panel (wall prop): marble board, brass valve wheels, two dial gauges, pipes down"""
    P = Prop('HydroPanel')
    bx(P, (4.0, 3.0, .3), (0, 5.0, -.15), MARBLE(.8))
    for k, x in enumerate((-1.2, 0, 1.2)):
        P.add(at(ring_tube(V(0, 0, 0), .35, .05, 10, 3), (x, 4.3, -.5), (90, 0, 0)), BRASS(.55)); cy(P, .06, .3, (x, 4.3, -.5), BRASS(.45), 5, (90, 0, 0))
    for x in (-.8, .8): P.add(at(cyl(.45, .15, 12), (x, 5.8, -.35), (90, 0, 0)), BRASS(.5)); P.add(at(cyl(.38, .05, 12), (x, 5.8, -.44), (90, 0, 0)), PAPER(.86))
    for x in (-1.2, 0, 1.2): cy(P, .12, 3.5, (x, 0, -.25), IRON(.4), 6)
    return P


# ------------------------------------------------------------------ electrotherapy suite (Vault Cell room)
def switchboard(W=12.0):
    """marble switchboard (wall prop, W wide, 10 tall): slate frame, three marble panels with knife switches, round dial
    gauges (glow 'gauge' faces after power), fuse rows, a brass rail, cloth cables out of the top in cleats"""
    P = Prop('Switchboard'); H = 10.0; rng = random.Random(6)
    bx(P, (W + .6, H + .6, .5), (0, H / 2 + .3, -.25), IRON(.26))
    n = 3; pw = W / n
    for i in range(n):
        x0 = -W / 2 + i * pw
        bx(P, (pw - .3, H - .4, .25), (x0 + pw / 2, H / 2 + .3, -.6), MARBLE(.8, i))
        for k in range(2):
            gx = x0 + pw / 2 + (k - .5) * 1.8
            P.add(at(cyl(.7, .3, 14), (gx, 8.2, -.85), (90, 0, 0)), BRASS(.45))
            P.gadd(at(cyl(.58, .05, 14), (gx, 8.2, -.88), (90, 0, 0)), 'gauge')                       # face in the bezel (it stood .1 proud)
            P.add(at(box((.05, .5, .04), 0), (gx + .1, 8.35, -.905), (0, 0, rng.uniform(-60, 60))), IRON(.1))
        for k in range(3):                                            # knife switches: base, blades (two thrown open), handle
            sx = x0 + .9 + k * (pw - 1.8) / 2; up = rng.random() < .6
            bx(P, (.9, 1.6, .2), (sx, 5.2, -.8), PAPER(.3))
            for b in (-.2, .2):
                if up: bx(P, (.08, 1.4, .12), (sx + b, 5.8, -.95), BRASS(.6), 0)
                else: bx(P, (.08, 1.4, .12), (sx + b, 5.0, -1.4), BRASS(.6), 0, (-70, 0, 0))
            bx(P, (.6, .2, .3), (sx, 6.6 if up else 5.0, -1.05 if up else -2.0), PAPER(.2))
        for k in range(6): cy(P, .14, .4, (x0 + .6 + k * (pw - 1.2) / 5, 2.6, -.75), PAPER(.85), 6, (90, 0, 0))
    P.add(tube([V(-W / 2, 1.4, -1.3), V(W / 2, 1.4, -1.3)], .07, 5, True, True), BRASS(.55))
    for x in (-W / 2 + .5, 0, W / 2 - .5): P.add(tube([V(x, 1.4, -1.3), V(x, 1.4, -.5)], .05, 4, True, True), BRASS(.45))   # rail standoffs into the frame
    for k in range(6):
        x = -W / 2 + 1 + k * (W - 2) / 5; P.add(tube([V(x, H, -.6), V(x, H + 1.5, -.5), V(x + rng.uniform(-1, 1), H + 3.0, -.3)], .12, 5, False, False), CANV(.3))
    return P


def transformer_cage():
    """transformer in a steel mesh cage: finned oil tank, three ceramic bushings with insulators, cage door ajar"""
    P = Prop('TransformerCage'); W, D, H = 6.0, 5.0, 8.0
    bx(P, (W + .4, .4, D + .4), (0, .2, 0), CONC(.42))
    for sx in (-1, 1):
        for sz in (-1, 1): bx(P, (.2, H, .2), (sx * W / 2, H / 2 + .4, sz * D / 2), STEEL(.44))
    for y in (.6, H + .3): P.add(tube([V(-W / 2, y, -D / 2), V(W / 2, y, -D / 2), V(W / 2, y, D / 2), V(-W / 2, y, D / 2), V(-W / 2, y, -D / 2)], .07, 4, False, False), STEEL(.5))
    for side in ('W', 'E', 'N'):
        for k in range(12):
            t = k / 11
            if side == 'N': cy(P, .03, H - .2, (-W / 2 + t * W, .5, D / 2), STEEL(.5), 3)
            else: cy(P, .03, H - .2, ((-1 if side == 'W' else 1) * W / 2, .5, -D / 2 + t * D), STEEL(.5), 3)
    for k in range(12):                                                 # door ajar on the front
        t = k / 11; cy(P, .03, H - .2, (-W / 2 + t * 2.8 * math.cos(math.radians(35)), .5, -D / 2 - t * 2.8 * math.sin(math.radians(35))), STEEL(.5), 3)
    bx(P, (3.4, 4.0, 2.4), (0, 2.4, .3), PAINT(.3)); [bx(P, (.08, 3.4, .6), (-1.6 + i * .32, 2.4, -1.15), PAINT(.26), 0) for i in range(11)]
    for k in range(3):
        x = -1.0 + k; P.add(at(lathe([(.25, 0), (.3, .2), (.18, .3), (.28, .5), (.15, .6), (.25, .8), (.06, 1.4)], 8), (x, 4.4, .4)), PAPER(.82))
    return P


def treatment_couch():
    """electrotherapy couch (r9 detail pass): turned oak legs on brass-forked castors, a rail frame with a lower shelf,
    a three-part buttoned leather pad (head raised on a ratchet), a rubber bite block, a tilt crank at the foot, three
    restraint straps lying across the pad and hanging straight down both sides with buckles (empty)"""
    P = Prop('TreatCouch'); L, W = 7.0, 2.6; LEATH = lambda b=.3: S('brick', base=b, up=.12, jit=.03)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (W / 2 - .25), sz * (L / 2 - .3)
            P.add(at(lathe([(.14, .45), (.2, .55), (.2, .7), (.13, .9), (.13, 1.7), (.19, 1.85), (.19, 2.05), (.15, 2.3)], 6), (x, 0, z)), OAK(.34))
            bx(P, (.08, .3, .3), (x, .3, z), BRASS(.5), 0); P.add(at(cyl(.17, .14, 8), (x, .17, z), (90, 0, 0)), IRON(.22))   # fork + wheel
    for sx in (-1, 1): bx(P, (.2, .45, L - .2), (sx * (W / 2 - .1), 2.3, 0), OAK(.38), 0)                      # side rails
    for sz in (-1, 1): bx(P, (W, .45, .2), (0, 2.3, sz * (L / 2 - .1)), OAK(.38), 0)
    bx(P, (W - .5, .1, L - .8), (0, .95, 0), OAK(.3), 0)                                                     # lower shelf
    bx(P, (W - .3, .1, L - .4), (0, 2.55, 0), OAK(.26), 0)
    segs = ((-L / 2 + .2, -.6, 0), (-.6, 1.6, 0), (1.6, L / 2 - .2, 14))                                    # foot, middle, head (tilt)
    for k, (z0, z1, tilt) in enumerate(segs):
        zc, ln = (z0 + z1) / 2, z1 - z0 - .06
        if tilt:
            pz, py = z0, 2.62
            P.add(at(at(box((W - .1, .5, ln), .12), (0, .25, ln / 2), (-tilt, 0, 0)), (0, py, pz)), LEATH(.3))
            for sx in (-1, 1): P.add(tube([V(sx * .9, 2.6, pz + .4), V(sx * .9, 2.6 + math.sin(math.radians(tilt)) * 1.0, pz + 1.2)], .05, 4, True, True), BRASS(.45))   # ratchet arms
            t_ = math.radians(tilt)
            for (u, v) in ((-.6, .6), (.6, .6), (0, 1.3)):                                             # buttons in the tilted pad top
                w_ = v - ln / 2; P.add(at(cyl(.07, .04, 5, 0, None, -.01), (u, py + .25 + .25 * math.cos(t_) + w_ * math.sin(t_), pz + ln / 2 - .25 * math.sin(t_) + w_ * math.cos(t_)), (-tilt, 0, 0)), LEATH(.2))   # (the pad turns about its own centre)
            t, d = math.radians(tilt), ln - .45                                                             # bite block ON the head pad
            w_ = d - ln / 2; ct, st = math.cos(t), math.sin(t)                                              # (the pad turns about its own centre)
            P.add(at(box((.9, .3, .45), 0), (0, py + .25 + .39 * ct + w_ * st, pz + ln / 2 - .39 * st + w_ * ct), (-tilt, 0, 0)), IRON(.14))
        else:
            P.add(at(box((W - .1, .5, ln), .12), (0, 2.62, zc)), LEATH(.32 + k * .02))
            for u in (-.6, .6):
                for v in ([-.7, .7] if ln < 3 else [-1.0, 0, 1.0]): P.add(at(cyl(.07, .04, 5), (u, 2.85, zc + v)), LEATH(.2))   # buttons IN the pad top (2.87; they hung .25 over it)
    bx(P, (W + .02, .08, .5), (0, 2.88, -L / 2 + .45), LEATH(.24), 0)                                       # piping at the foot
    for z in (-2.3, -.1):                                                                                   # straps: flat on the pad, straight down the sides
        P.add(quad(W + .1, .32, 'y', 2.9, 0, z), CANV(.42))                                                # on the pad top (2.87)
        for sx in (-1, 1):
            bx(P, (.04, 1.27, .32), (sx * (W / 2 + .07), 2.265, z), CANV(.42), 0)
            bx(P, (.08, .26, .36), (sx * (W / 2 + .1), 1.7, z), BRASS(.55), 0)
            bx(P, (.04, .5, .26), (sx * (W / 2 + .07), 1.35, z), CANV(.38), 0)
    P.add(tube([V(0, 1.6, -L / 2 - .05), V(0, 1.6, -L / 2 - .45)], .05, 4, True, True), IRON(.3))           # tilt crank
    P.add(tube([V(0, 1.6, -L / 2 - .45), V(0, 1.15, -L / 2 - .45), V(0, 1.15, -L / 2 - .7)], .04, 4, True, True), IRON(.3))
    P.add(at(cyl(.08, .25, 5), (0, 1.15, -L / 2 - .7), (90, 0, 0)), OAK(.3))
    return P


def ect_cart():
    """wheeled shock-treatment cart (r9 detail pass): a panelled oak cabinet with two doors, brass pulls and a moulded
    top on castors; a bakelite machine case with a sloped panel (one big dial with a needle, two small dials, knobs,
    toggles, a pilot lamp), a carrying handle; the paddle leads coiled on a side hook and the paddles in a tray"""
    P = Prop('ECTCart'); D = 1.8
    bx(P, (2.6, 2.3, D), (0, 1.55, 0), OAK(.34), .06)
    bx(P, (2.8, .14, D + .2), (0, 2.77, 0), OAK(.42), 0); bx(P, (2.7, .1, D + .1), (0, .42, 0), OAK(.28), 0)
    for sx in (-1, 1):                                                                                      # two panelled doors
        bx(P, (1.18, 1.95, .06), (sx * .62, 1.55, -D / 2 - .02), OAK(.38), 0)
        bx(P, (.86, 1.55, .04), (sx * .62, 1.55, -D / 2 - .06), OAK(.3), 0)
        bx(P, (.08, .4, .1), (sx * .15, 1.6, -D / 2 - .1), BRASS(.6), 0)
        for sz in (-1, 1):
            P.add(at(cyl(.14, .12, 8), (sx * 1.1, .14, sz * .7), (90, 0, 0)), IRON(.22)); bx(P, (.06, .3, .26), (sx * 1.1, .3, sz * .7), BRASS(.5), 0)
    BAK = lambda b=.14: S('iron', base=b, up=.1, jit=.02)
    P.add(hull([V(x, y, z) for x in (-1.15, 1.15) for (y, z) in ((2.84, -.75), (2.84, .75), (3.55, -.45), (4.0, .75))]), BAK(.14))   # sloped case
    ang = math.degrees(math.atan2(4.0 - 3.55 + .3, 1.2)); nx = (-.45 - -.75)
    def onpanel(u, t, lift=.02):      # point on the sloped face: u across, t up the slope (0..1)
        y = 2.84 + t * (3.55 - 2.84) + lift; z = -.75 + t * (-.45 + .75) - lift * .9; return (u, y, z)
    P.add(at(cyl(.38, .06, 12), onpanel(-.45, .55), (-67, 0, 0)), S('plaster', base=.84, up=0))               # big dial face
    P.add(at(ring_tube(V(0, 0, 0), .4, .04, 12, 4), onpanel(-.45, .55, .05), (-67, 0, 0)), BRASS(.55))
    P.add(at(box((.03, .3, .02), 0), onpanel(-.42, .62, .06), (-67, 0, -35)), IRON(.1))                      # needle
    for k, u in enumerate((.35, .75)):
        P.add(at(cyl(.16, .05, 8), onpanel(u, .7), (-67, 0, 0)), S('plaster', base=.8, up=0))
        P.add(at(ring_tube(V(0, 0, 0), .17, .03, 8, 3), onpanel(u, .7, .04), (-67, 0, 0)), BRASS(.5))
    for k, u in enumerate((-.75, -.25, .25, .7)): P.add(at(cyl(.09, .12, 6), onpanel(u, .2), (-67, 0, 0)), IRON(.08 + .04 * (k % 2)))   # knobs
    for u in (-.9, .95): bx(P, (.06, .2, .06), onpanel(u, .45, .1), STEEL(.6), 0, (-30, 0, 0))                 # toggles
    P.gadd(at(sphere(.08, 6, 4), onpanel(.95, .2, .06)), 'amber')                                             # pilot lamp
    P.add(tube([V(-.6, 4.0, .3), V(-.6, 4.4, .3), V(.6, 4.4, .3), V(.6, 4.0, .3)], .05, 4, False, False), IRON(.3))   # handle
    P.add(at(box((1.6, .08, .9), 0), (0, 2.88, .3)), STEEL(.4))                                               # paddle tray (back half)
    for s in (-1, 1):
        P.add(at(cyl(.3, .08, 8), (s * .45, 2.96, .3)), STEEL(.62)); P.add(at(cyl(.08, .5, 5), (s * .45, 3.0, .3), (0, 0, 90)), OAK(.3))   # paddles
    P.add(tube([V(1.3, 2.4, .2), V(1.42, 2.4, .2), V(1.42, 2.55, .2)], .04, 4, True, True), BRASS(.5))       # side hook
    P.add(at(ring_tube(V(0, 0, 0), .32, .05, 10, 4, 'X'), (1.42, 2.15, .2)), CANV(.24))                       # coiled lead
    P.add(at(ring_tube(V(0, 0, 0), .26, .05, 10, 4, 'X'), (1.45, 2.1, .25)), CANV(.28))
    return P


def cable_run(pts, r=.12):
    """cloth-covered cables in porcelain cleats along a wall path (static: built in map space)"""
    P = Prop('CableRun'); vs = [V(*p) for p in pts]
    for off in (-.25, 0, .25):
        P.add(tube([v + V(0, off, 0) for v in vs], r, 4, False, False), CANV(.24))
    for a, b in zip(vs, vs[1:]):
        L = (b - a).length
        for k in range(1, int(L / 3)):
            q = a.lerp(b, k * 3 / L); P.add(at(cyl(.22, .5, 6), q + V(0, -.25, 0)), PAPER(.82))
    return P


def vault_plinth(T=14.0):
    """the raised tiled floor where the Vault Cell stands (loop round it): two steps, brass nosing, a cable trench grate
    to the back (+z); T x T top, top 1.0 (14 in the old suite; 10 in the morgue, 2026-12-11)"""
    P = Prop('VaultPlinth' if T == 14 else 'VaultPlinth%d' % T); B = T + 2
    bx(P, (B, .5, B), (0, .25, 0), TILE(.7)); bx(P, (T, .5, T), (0, .75, 0), TILE(.78))
    for (w, y) in ((B, .5), (T, 1.0)):
        for (cx, cz, ww, dd) in ((0, -w / 2, w, .15), (0, w / 2, w, .15), (-w / 2, 0, .15, w), (w / 2, 0, .15, w)): bx(P, (ww + .1, .08, dd + .1), (cx, y - .02, cz), BRASS(.5), 0)
    for k in range(int(T / 2)): P.add(quad(2, 2, 'y', 1.006, -T / 2 + 1 + k * 2, 0), TILE(.68)) if k % 2 else None
    # cable trench grate from the plinth edge to the machine's BACK (local -z = world -x at yaw 90; the machine stands
    # z -2.0..+5.95 from the centre, front +z). It ran under the front floor plate at the same top height = z-fight
    # (user 2026-12-13 "part glitch"); Build/BlackwellPropFixes moves it in the place until the next kit export
    bx(P, (1.2, .06, T * .3), (0, 1.02, -T * .35), IRON(.25))
    return P


def seal_housing(W=5.0, L=42.0, H=12.9):
    """the pocket the Sub-Level B hatch slides into (Services/Progress slides its slab west by its width): a riveted steel
    casing from the morgue's west wall to the hole's edge, floor to ceiling, a dark slot at its foot along the hole with a
    hazard-banded steel lip, two inspection doors, bolted plate seams. Local: x across (+x = the hole side face, at
    x = W/2), z along. Box collider (the slot is a skin: the slab stops colliding while it moves)."""
    P = Prop('SealHousing'); f = W / 2
    bx(P, (W, H, L), (0, H / 2, 0), S('plaster', base=.62, up=.15, jit=.04, seed=2), 0)
    bx(P, (.12, H - 1.4, L - .4), (f + .06, 1.4 + (H - 1.4) / 2, 0), STEEL(.42), .02)                 # steel face
    for k in range(1, 6): bx(P, (.06, H - 1.6, .25), (f + .14, 1.5 + (H - 1.6) / 2, -L / 2 + k * L / 6), IRON(.3), 0)   # seam straps
    for y in (2.2, H - .6):
        bx(P, (.1, .3, L - .4), (f + .14, y, 0), IRON(.3), 0)
        for k in range(int(L / 1.4)): P.add(at(cyl(.07, .06, 5), (f + .2, y, -L / 2 + .7 + k * 1.4), (0, 0, 90)), IRON(.42))
    bx(P, (.04, .7, L - .2), (f + .02, .55, 0), S('concrete', base=.06, up=0, jit=0), 0)               # the slot (dark)
    bx(P, (.3, .2, L - .2), (f + .1, 1.0, 0), STEEL(.5), .02)                                          # its lip
    n = int(L / .9)
    for k in range(n):                                                                                 # hazard band on the lip
        P.add(quad(L / n - .04, .18, 'x', f + .255, -L / 2 + (k + .5) * L / n, 1.0), (BRASS(.95) if k % 2 else IRON(.2)))
    for zc in (-L / 4, L / 4):                                                                         # inspection doors
        bx(P, (.08, 6.0, 3.0), (f + .15, 5.6, zc), STEEL(.5, 3), .03)                                   # on the steel face (it stood .06 off)
        bx(P, (.12, .5, .25), (f + .23, 5.6, zc + 1.1), IRON(.3), .02)
        for y in (3.0, 8.2): bx(P, (.14, .5, .3), (f + .23, y, zc - 1.45), IRON(.28), .02)
    return P


def subb_hazard(x0=-30.0, x1=-18.0, z0=56.0, z1=98.0, y=-18.0):
    """hazard stripes painted on the morgue floor along the hole's open sides (the head, the east side), a band 1 wide
    0.6 out from the slab's edge (the slab: Services/Progress). World coordinates (a static)."""
    P = Prop('SubBHatch'); k = 0
    def band(a, b, fixed, along_x):
        nonlocal k
        L = b - a; n = int(L / 1.1)
        for i in range(n):
            u = a + (i + .5) * L / n; k += 1
            if along_x: P.add(quad(L / n - .1, 1.0, 'y', y + .012, u, fixed), (BRASS(.95) if k % 2 else IRON(.2)))
            else: P.add(quad(1.0, L / n - .1, 'y', y + .012, fixed, u), (BRASS(.95) if k % 2 else IRON(.2)))
    band(x0, x1 + 1.6, z0 - 1.1, True)            # across the head
    band(z0 - .6, 63.4, x1 + 1.1, False)          # down the open east side to the rail
    return P


def subb_wheel():
    """the hatch's locking hand-wheel mounted on the pocket housing (review 2026-12-11: on a pedestal it read as a side
    table): a bolted back plate, a gearbox, a spindle and an upright 4-spoke wheel. Back on z 0, front -z (wall())."""
    P = Prop('SubBWheel')
    bx(P, (2.0, 2.0, .2), (0, 0, -.1), IRON(.28), .04)
    for sx in (-1, 1):
        for sy in (-1, 1): P.add(at(cyl(.1, .08, 6), (sx * .8, sy * .8, -.2), (90, 0, 0)), IRON(.45))
    bx(P, (1.0, 1.0, .6), (0, 0, -.5), IRON(.34), .06)
    P.add(at(cyl(.14, .6, 8), (0, 0, -1.35), (90, 0, 0)), STEEL(.6))          # spindle: gearbox -> wheel hub (it ran back into the plate)
    rim = [V(math.cos(t) * 1.1, math.sin(t) * 1.1, -1.3) for t in [math.tau * i / 16 for i in range(17)]]
    P.add(tube(rim, .1, 5, False, False), STEEL(.62))
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        P.add(tube([V(0, 0, -1.3), V(math.cos(a) * 1.05, math.sin(a) * 1.05, -1.3)], .07, 5, False, False), STEEL(.55))
    P.add(at(cyl(.22, .2, 8), (0, 0, -1.4), (90, 0, 0)), BRASS(.45))
    return P


def seal_trim(BS=-18.0):
    """fixed steel lips over the two slits the sliding slab leaves at the hole's edge (review 2026-12-11: stair parts
    showed through 0.45 at the open east head, the north end looked down to Sub-Level B). World coordinates, sitting
    on the morgue floor line (the slab x -30..-18.4, z 56..97.4, slides west, away from both)"""
    P = Prop('SealTrim')
    bx(P, (.58, .08, 8.8), (-18.09, BS + .04, 60.3), STEEL(.42), .0)           # east, the open head (x -18.38..-17.8)
    bx(P, (12.2, .08, .5), (-24.2, BS + .04, 97.66), STEEL(.42), .0)           # north end (z 97.41..97.91)
    for k in range(6): P.add(at(cyl(.07, .03, 5), (-17.95, BS + .08, 56.6 + k * 1.5)), IRON(.4))
    return P


# ------------------------------------------------------------------ morgue + generator
def drawer_bank(cols=4, rows=3):
    """morgue body-drawer wall (wall prop): steel cabinet face, cols x rows square doors with latch handles + card
    holders, one drawer pulled out (empty tray) - zombie spawn doors are hooks"""
    P = Prop('DrawerBank%dx%d' % (cols, rows)); w, h = 3.2, 2.8; W, H = cols * w, rows * h + .6
    bx(P, (W + .4, H + .4, 7.5), (0, (H + .4) / 2, -3.75), STEEL(.46))
    for sx in (-1, 1):                         # sides: angle-iron frame, three riveted panels, a cooling pipe (side-on read)
        xs = sx * (W / 2 + .2)
        for z in (-.2, -7.3): bx(P, (.2, H + .4, .3), (xs + sx * .08, (H + .4) / 2, z), IRON(.3))
        for y in (.3, H + .1): bx(P, (.16, .3, 7.4), (xs + sx * .06, y, -3.75), IRON(.32))
        for k in range(3): bx(P, (.1, H - .6, 2.0), (xs + sx * .03, (H + .4) / 2, -1.25 - k * 2.5), STEEL(.4, k + 7))
        P.add(tube([V(xs + sx * .3, H - .4, -.4), V(xs + sx * .3, H - .4, -7.1), V(xs + sx * .3, .9, -7.1)], .14, 6, True, True), STEEL(.6))   # clipped to the frame
    for i in range(cols):
        for j in range(rows):
            x = -W / 2 + (i + .5) * w; y = .5 + (j + .5) * h; out = (i == 1 and j == 0)
            if out:
                bx(P, (w - .4, h - .4, .1), (x, y, -7.55), IRON(.12)); bx(P, (w - .5, .2, 6.0), (x, y - .6, -10.5), STEEL(.66)); bx(P, (w - .3, h - .3, .2), (x, y, -13.55), STEEL(.56))
            else:
                bx(P, (w - .3, h - .3, .15), (x, y, -7.6), STEEL(.56, i + j))
                bx(P, (.9, .2, .25), (x, y + .5, -7.75), STEEL(.72)); bx(P, (.6, .4, .03), (x - .7, y - .6, -7.69), PAPER(.82))
    return P


def autopsy_table():
    """porcelain autopsy table: drain lip all round, a drain hole, central pedestal, a hanging scale beside on a stand"""
    P = Prop('AutopsyTable'); L, W = 7.0, 2.8
    P.add(at(lathe([(1.0, 0), (1.0, .3), (.4, .5), (.4, 2.7), (.9, 3.0), (0, 3.1)], 8), (0, 0, 0)), PAPER(.8))
    bx(P, (W, .3, L), (0, 3.2, 0), PAPER(.86), .08)
    for (cx, cz, w, d) in ((0, -L / 2, W, .2), (0, L / 2, W, .2), (-W / 2, 0, .2, L), (W / 2, 0, .2, L)): bx(P, (w, .35, d), (cx, 3.5, cz), PAPER(.84), .04)
    P.add(at(cyl(.2, .02, 8), (0, 3.36, L / 2 - .6)), IRON(.1))
    return P


def morgue_scale():
    """the hanging scale on its stand beside an autopsy table (same local frame as autopsy_table). Collision none: as
    part of the table's hull its 6.6 post top was a perch (review 2026-12-11)"""
    P = Prop('MorgueScale'); W = 2.8
    bx(P, (.15, 6.6, .15), (W / 2 + 1.2, 3.3, -2.0), STEEL(.55)); bx(P, (1.2, .15, .15), (W / 2 + .7, 6.5, -2.0), STEEL(.55))
    bx(P, (1.9, .1, 1.0), (W / 2 + .95, .05, -2.0), STEEL(.4))      # foot plate under post + pan (rest check)
    P.add(at(cyl(.5, .2, 12), (W / 2 + .2, 5.6, -2.0), (90, 0, 0)), BRASS(.5)); P.add(at(lathe([(0, 0), (.7, .05), (.8, .25)], 10), (W / 2 + .2, 4.3, -2.0)), STEEL(.7))
    cy(P, .04, .4, (W / 2 + .2, 6.08, -2.0), STEEL(.5), 4)                                              # hanger rod: arm -> dial
    for k in range(3): P.add(tube([V(W / 2 + .2, 5.15, -2.0), V(W / 2 + .2 + math.cos(k * 2.1) * .76, 4.5, -2.0 + math.sin(k * 2.1) * .76)], .02, 3, False, False), STEEL(.5))
    return P


def generator():
    """diesel generator set on a concrete plinth: engine block, radiator grille end, alternator drum, exhaust riser,
    control box with the 3 fuse slots (fuse hook), fly-wheel guard; the power switch is a hook"""
    P = Prop('Generator'); L = 12.0
    bx(P, (L + 1, 1.0, 5.6), (0, .5, 0), CONC(.46))
    bx(P, (6.0, 4.0, 3.6), (-2.0, 3.0, 0), PAINT(.32), .15); bx(P, (5.4, .6, 3.0), (-2.0, 5.3, 0), PAINT(.28), .1)
    for k in range(6): cy(P, .35, .6, (-4.2 + k * .9, 5.6, 0), IRON(.3), 8)
    bx(P, (1.4, 4.6, 4.4), (-5.6, 3.3, 0), IRON(.3)); [bx(P, (.1, 3.9, .12), (-6.34, 3.3, -1.8 + i * .4), STEEL(.4), 0) for i in range(10)]
    # (the ten fins were 3.8 wide EACH, fanned out to one black board 7.4 across: user 2026-12-17 "remove this board")
    for sz in (-1, 1): bx(P, (.2, 4.6, .24), (-6.36, 3.3, sz * 2.08), PAINT(.34), 0); bx(P, (.2, .24, 3.92), (-6.36, 3.3 + sz * 2.18, 0), PAINT(.34), 0)
    cy(P, .3, .3, (-5.6, 5.6, 0), BRASS(.45), 10)
    P.add(at(cyl(1.7, 4.0, 14, 0, None, 0), (1.2, 2.9, 0), (0, 0, -90)), PAINT(.38), True)
    P.add(at(cyl(2.0, .6, 14, 0, None, 0), (3.4, 2.9, 0), (0, 0, -90)), IRON(.34))
    P.add(tube([V(-3.5, 5.6, 1.2), V(-3.5, 7.0, 1.2), V(-3.5, 9.0, 2.0), V(-3.5, 14.0, 2.0)], .45, 8, False, False), IRON(.24))
    bx(P, (2.4, 3.2, 1.2), (4.6, 3.2, -2.4), PAINT(.42)); [P.add(at(cyl(.3, .15, 10), (4.0 + k * .6, 4.1, -3.05), (90, 0, 0)), BRASS(.5)) for k in range(2)]
    for k in range(3): bx(P, (.4, .8, .2), (3.9 + k * .7, 2.8, -3.05), PAPER(.2)); bx(P, (.28, .6, .1), (3.9 + k * .7, 2.8, -3.18), IRON(.1))
    # engine detail so it doesn't read as a box: rocker cover with bolts, cylinder-head fins, an exhaust manifold into the
    # riser with a silencer drum, a fuel line down to the plinth, mounting feet, a belt guard (review 2026-12-09)
    bx(P, (5.0, .35, 1.4), (-2.0, 5.75, -.6), IRON(.22), .08)
    for k in range(6): cy(P, .09, .12, (-4.0 + k * .8, 5.95, -.6), BRASS(.4), 6)
    for k in range(5): bx(P, (5.6, .08, .2), (-2.0, 3.6 + k * .4, -1.9), PAINT(.26), 0)
    P.add(tube([V(-4.6 + k * 1.1, 4.4, 1.85) for k in range(4)] + [V(-3.5, 4.8, 1.85), V(-3.5, 5.6, 1.2)], .22, 6, True, True), IRON(.2))
    P.add(at(cyl(.85, 2.6, 10, 0, None, 0), (-3.5, 8.8, 2.0)), IRON(.28), True)
    P.add(tube([V(-.5, 1.6, 1.9), V(-.5, 1.1, 2.3), V(-.5, 1.05, 2.75)], .07, 4, True, True), BRASS(.45))
    for x in (-4.6, .6): bx(P, (.8, .5, 4.4), (x, 1.25, 0), IRON(.3))
    bx(P, (.5, 2.6, 4.2), (2.95, 2.9, 0), PAINT(.3), .1)
    return P


def day_tank():
    """stand-in only: the place swaps it for the Parts-built diesel day tank (Build/BlackwellPropFixes.dayTanks, user
    2026-12-13 'model by generator needs work'), same pivot + footprint; BuildBlackwell runs it after every build"""
    P = Prop('DayTank')
    for x in (-1.6, 1.6): bx(P, (.3, 4.0, .3), (x, 2.0, -1.0), IRON(.34)); bx(P, (.3, 4.0, .3), (x, 2.0, 1.0), IRON(.34))
    P.add(at(cyl(1.4, 5.0, 12, 0, None, -2.5), (0, 5.4, 0), (0, 0, 90)), PAINT(.36), True)
    cy(P, .3, .4, (0, 6.8, 0), BRASS(.45), 8); cy(P, .15, 5.0, (1.0, 0, 1.2), IRON(.35), 6)
    return P


# ------------------------------------------------------------------ Sub-Level B
def cell_gate(W=10.0, H=12.0, seed=0):
    """heavy iron cell gate (Sub-Level B): riveted frame, square bars, cross straps, a hinge side; bent bars on one"""
    P = Prop('CellGate%d_s%d' % (int(W), seed)); rng = random.Random(seed)
    for x in (-W / 2, W / 2): bx(P, (.6, H, .6), (x, H / 2, 0), IRON(.3))
    bx(P, (W + .6, .6, .6), (0, H - .3, 0), IRON(.3))
    for y in (2.0, 6.0, 9.5): bx(P, (W, .35, .25), (0, y, 0), IRON(.36))
    n = int(W / .7); bent = rng.randint(2, n - 3)
    for k in range(1, n):
        x = -W / 2 + k * W / n
        if k in (bent, bent + 1): P.add(tube([V(x, 0, 0), V(x, 3.0, 0), V(x + (k - bent - .5) * 1.4, 4.5, -.5), V(x, 6.5, 0), V(x, H - .5, 0)], .1, 4, False, False), IRON(.42))
        else: bx(P, (.16, H - .6, .16), (x, (H - .6) / 2, 0), IRON(.42), 0)
    return P


def vault_door():
    """the round vault door to Map 3 (hero, ~20 across): a stepped concrete surround, a thick steel door disc with a
    brass locking ring of 12 bolts, a central spoked wheel, hinge block; set in the north wall (back on z 0)"""
    P = Prop('VaultDoor'); R = 10.0
    P.add(at(lathe([(R + 3.0, 0), (R + 3.0, .8), (R + 1.6, 1.2), (R + 1.4, 2.0)], 32), (0, R + 1.0, 0), (-90, 0, 0)), CONC(.5))
    P.add(at(lathe([(0, 0), (R, 0), (R, 1.4), (R - .6, 2.0), (R - 1.6, 2.1), (R - 2.0, 2.6), (2.0, 2.7), (0, 2.8)], 32), (0, R + 1.0, -.6), (-90, 0, 0)), STEEL(.5), True)
    P.add(at(ring_tube(V(0, 0, 0), R - 1.0, .35, 32, 6), (0, R + 1.0, -2.7), (90, 0, 0)), BRASS(.45))
    for k in range(12):
        t = k * math.tau / 12; P.add(at(cyl(.5, 1.6, 8), (math.cos(t) * (R - .4), R + 1.0 + math.sin(t) * (R - .4), -1.6), (90, 0, 0)), STEEL(.66))
    P.add(at(ring_tube(V(0, 0, 0), 2.6, .3, 20, 6), (0, R + 1.0, -3.8), (90, 0, 0)), STEEL(.62))
    for k in range(6):
        t = k * math.tau / 6; P.add(tube([V(0, R + 1.0, -3.6), V(math.cos(t) * 2.6, R + 1.0 + math.sin(t) * 2.6, -3.8)], .2, 5, False, False), STEEL(.6))
    P.add(at(cyl(.8, 1.4, 12), (0, R + 1.0, -2.5), (90, 0, 0)), BRASS(.5))
    bx(P, (2.6, 6.0, 2.4), (R + .8, R + 1.0, -1.4), STEEL(.42), .1)
    bx(P, (2 * R + 8, 1.0, 4.0), (0, .5, -2.0), CONC(.4))
    return P
