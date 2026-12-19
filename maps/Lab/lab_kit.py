# Map 3 "The Lab": the shared ARCHITECTURE kit (KIT L of bw_dress_export): the modules every zone's walls, ceilings and
# the Reactor Core are dressed with, placed many times by Build/LabDress from maps/Lab/lab_dress.py (instancing: one upload,
# one mesh each, hundreds of copies). Authored AT THE ORIGIN in lab_z1's frame (Roblox x, y UP, z). Wall modules: the wall
# face is the plane z 0, everything at z <= 0 (room side = local -Z = the placed CFrame's LookVector), bottom at y 0,
# centred on x 0. Ceiling modules hang DOWN from y 0. The zone props are KIT M (lab_props.py).
#
# Think-sheet (dawn-build 0):
# 1 What: a sealed 1970s-90s underground bio-lab gone dark: a three-band wall bay (steel dado + kick plate, a RECESSED
#   tiled field framed by concrete lips with the services run in it, ribbed precast above with pipes), steel pilasters
#   between bays, the ceiling's middle layers (I-girders, slab ribs, a cable tray, a troffer lamp on rods; a duct run);
#   the core's catwalk railing, ring knee-braces, the containment column's bolted bands and the six clamps.
#   Refs: Black Mesa / Half-Life Alyx Vault labs, RE Umbrella NEST, BSL-4 corridors, reactor halls (polar crane, rails).
# 2 Held: dado panels bolted to the backing, the recess lips are cast with the wall, conduits on saddle straps, pipes on
#   brackets, the girder on the slab, tray + lamp on hanger rods, rails on posts on the deck edge, braces off the wall.
# 3 Seen: eye height (5) and from below (the ceilings: closed undersides); the core from every ring, across 140 studs.
# 4 Alive: troffer lenses + rail lamps are a glow group (Neon in Studio); Build/LabDress puts the light parts at the lenses.
# 5 Story: variant C is the wall a fight happened at: a dado panel torn off, tiles gone, claw marks.
# 6 Gates: lab_kit_preview shots, the KIT=L export (PARTS <= 100), then the Studio route gate + one Play check.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lab_props import *                                                     # lab_z1 helpers + kit(), LED/SCR glow ramps, ibeam()
import lab_z1 as LZ

if os.environ.get('KIT') == 'L':                                           # the same glow ramp hook as KIT M
    G.PAL.ramps['lino'] = ('#1c2a2c', '#86a8ac', '#2ff0c8'); G.PAL.ramps['terrazzo'] = ('#2a1458', '#7a3cf0', '#d0b0ff')
LENS = lambda b=.97, s=0: S('tile', base=b, up=0, jit=0, seed=s)           # troffer diffuser: near-white (LabDress: Neon)
BW, BH = 14.0, 10.0                                                         # a wall bay: 14 wide, a band 10 tall


def dado(a, rng, gone=-1, vent=False, vent_k=1):
    """0..4.4: kick plate, two steel panel modules, a chair rail"""
    a.b((BW, .6, .3), (0, .3, -.15), IR(.18), .03)
    a.b((BW, 3.6, .1), (0, 2.4, -.05), SS(.34))
    for k, u in enumerate((-3.45, 3.45)):
        if vent and k == vent_k:                                                 # a louvred return-air grille in the dado
            a.b((6.6, 3.0, .2), (u, 2.35, -.2), ST(.3), .03); a.b((6.0, 2.5, .05), (u, 2.35, -.12), DK(.06))
            for q in range(9): a.b((5.9, .12, .26), (u, 1.25 + q * .28, -.25), ST(.36), 0, (-35, 0, 0))
            continue
        module(a, u, 2.35, 6.7, 3.1, SS, rng, d=.1, st='gone' if k == gone else None)
    a.b((BW, .32, .42), (0, 4.24, -.21), ST(.44), .04)


def recess(a, rng, lost=.06, kinds=(), claws=False, jb=False):
    """4.4..10: the recessed tiled field between cast concrete lips (.7 proud), the services run inside it"""
    for e in (-1, 1): a.b((1.3, 5.6, .7), (e * 6.35, 7.2, -.35), pc(.4), .06)
    a.b((BW, .62, .7), (0, 9.69, -.35), pc(.4), .06); a.b((BW, .12, .5), (0, 4.46, -.25), pc(.34))
    a.b((11.4, 5.0, .04), (0, 6.95, -.02), pc(.2))                        # grout / the bed behind the tiles
    for i in range(8):
        for j in range(4):
            u, y = -4.9 + i * 1.4, 5.15 + j * 1.25
            if rng.random() < lost: continue                               # a tile gone: the dark bed shows
            a.b((1.34, 1.19, .07), (u, y, -.075), LT(rng.uniform(.5, .62), i + j * 8), .015)
    run(a, -5.6, 5.6, 8.75, .12, .085, IR(.3), 1.8)
    if jb: jbox(a, 2.4, 8.75, rng, .22)
    for k, kind in enumerate(kinds):
        u = -2.6 + k * 4.0
        drop(a, u, 8.6, 6.9, .2); {'switch': switchbox, 'gauges': gauges, 'placard': placard, 'intercom': intercom, 'breaker': breaker}[kind](a, u, 6.4, rng, .12)
    if claws: claw(a, -1.5, 6.6, 3.2, -.16, rng, 4)


def wall_lo(tag, seed, gone=-1, vent=False, lost=.06, kinds=(), claws=False, vent_k=1):
    # (map3 pass 1: no device baked into a bay any more - the switch / gauges / placard / intercom / breaker / junction box
    # were on every one of 751 bays ("each wall device kind on about 5 bays map-wide"): LabPolish.wallDevices places a few)
    def fn():
        P = Prop(N_ + 'LabKitWallLo' + tag); a = At(P, 0, 0, 0); rng = random.Random(seed)
        dado(a, rng, gone, vent, vent_k); recess(a, rng, lost, kinds, claws); return P
    fn.__name__ = 'wall_lo_' + tag; return fn


def wall_hi(services=True):
    """10 tall of ribbed precast: a belt course, ribs every 2.33, (services) two pipes on brackets near the top. The plain
    variant (no form-panel faces, no pipes: ~1/5 the triangles) stacks above the first band of the tall rooms"""
    P = Prop(N_ + 'LabKitWallHi' + ('' if services else 'Plain')); a = At(P, 0, 0, 0); rng = random.Random(41)
    a.b((BW, BH, .1), (0, BH / 2, -.05), pc(.34))
    a.b((BW, .5, .55), (0, .25, -.27), pc(.4), .05)
    for k in range(6):
        u = -BW / 2 + 1.17 + k * 2.33; a.b((.5, BH - .5, .32), (u, (BH + .5) / 2, -.16), pc(.37 + (k % 2) * .02), .04)
        if services:
            for j in range(3): a.b((1.7, 2.9, .05), (u + 1.165, 1.9 + j * 3.1, -.12), pc(.31 + rng.uniform(0, .04)), .02)   # form-panel faces
    if not services: return P
    pipes(a, -BW / 2 + .5, BW / 2 - .5, 8.6, IR(.3), .26, 2, 4.6)
    valve(a, 3.0, 8.6, .55, .26, rng)
    return P


def pilaster():
    """a steel I-section pilaster between bays, 10 tall, splice plate + bolts at its foot (stacks)"""
    P = Prop(N_ + 'LabKitPilaster'); a = At(P, 0, 0, 0)
    for e in (-.08, -1.12): a.b((1.6, BH, .16), (0, BH / 2, e), ST(.36))
    a.b((.16, BH, 1.04), (0, BH / 2, -.6), ST(.34))
    a.b((1.9, .5, 1.3), (0, .25, -.65), IR(.22), .03)
    bolts(a, [(e * .62, .3, -1.32) for e in (-1, 1)], ST(.5), .07, .08)
    return P


def ceil_bay():
    """the ceiling's middle layers for a 14 x 14 bay, hanging down from the slab at y 0: an I-girder along x (z 0), slab
    ribs, a cable tray along z on +x, a troffer lamp on two rods (its lens is the glow group)"""
    P = Prop(N_ + 'LabKitCeilBay'); a = At(P, 0, 0, 0); rng = random.Random(7)
    girder(a, -7.0, 7.0, 0.0, 0.0, 1.8, ST(.32))
    for k in range(5): a.b((BW, .5, .5), (0, -.25, -5.6 + k * 2.8 + 1.4), pc(.27))
    ty = -2.4
    for x in (3.4, 5.6): a.b((.08, .5, BW), (x, ty, 0), ST(.4))
    for k in range(10): a.b((2.2, .07, .12), (4.5, ty - .22, -6.3 + k * 1.4), ST(.38))
    for k in range(4): a.t([(3.7 + k * .5, ty - .1, -7), (3.7 + k * .5, ty - .14, 0), (3.7 + k * .5, ty - .1, 7)], .07 + (k % 2) * .03, WIRE[k](), 5)
    for z in (-4.5, 4.5):
        for x in (3.4, 5.6): a.b((.08, -ty - 1.8, .08), (x, (ty - 1.8) / 2, z), ST(.42))
    lx, ly, lz = -3.0, -3.2, 3.5                                            # the troffer
    a.b((1.3, .32, 4.2), (lx, ly, lz), SS(.42), .04); a.b((1.05, .06, 3.9), (lx, ly - .17, lz), LENS())
    for z in (lz - 1.6, lz + 1.6): a.b((.06, -ly - 1.8 - .16, .06), (lx, (ly + .16 - 1.8) / 2, z), ST(.45))
    return P


def duct():
    """a 14-long rectangular duct run along z, flanged, hung on rods from y 0 (centre 3.4 down)"""
    P = Prop(N_ + 'LabKitDuct'); a = At(P, 0, 0, 0); dy = -3.4
    a.b((3.6, 2.4, BW), (0, dy, 0), ST(.36), .06)
    for k in range(4): a.b((3.9, 2.7, .22), (0, dy, -5.25 + k * 3.5), ST(.42), .03)
    for z in (-3.5, 3.5):
        for e in (-1.9, 1.9): a.b((.08, -dy - 1.2, .08), (e, (dy + 1.2) / 2, z), ST(.5))
        a.b((4.3, .14, .3), (0, dy - 1.3, z), ST(.42))
    a.b((1.6, 1.0, 1.4), (2.6, dy, 2.0), IR(.26), .04)                     # a damper box
    return P


def rail():
    """catwalk edge railing, 6 long along x: posts, top + mid rail, a hazard kick plate (deck top = y 0)"""
    P = Prop(N_ + 'LabKitRail'); a = At(P, 0, 0, 0)
    for x in (-2.95, 0, 2.95): a.b((.18, 3.6, .18), (x, 1.8, 0), HZ(.6), .02); a.b((.4, .1, .4), (x, .05, 0), ST(.4))
    a.t([(-3, 3.55, 0), (3, 3.55, 0)], .1, HZ(.62), 6); a.t([(-3, 1.9, 0), (3, 1.9, 0)], .07, HZ(.56), 6)
    stripes(At(P, 0, 0, .05), -3, 3, .02, .32, 0, .05)
    return P


def ring_brace():
    """a knee brace under a catwalk ring off the core wall (wall = z 0 plane, deck underside at y 0): a wall plate, a 9-long
    arm under the deck, a diagonal strut"""
    P = Prop(N_ + 'LabKitRingBrace'); a = At(P, 0, 0, 0)
    a.b((1.6, 7.0, .3), (0, -3.5, -.15), IR(.24), .03); bolts(a, [(e * .5, -.6 - k * 2.0, -.32) for e in (-1, 1) for k in range(4)], ST(.5), .07, .08)
    a.b((.9, 1.0, 9.0), (0, -.5, -4.8), ST(.34))
    a.t([(0, -6.6, -.4), (0, -1.0, -8.6)], .22, ST(.32), 8)
    a.b((.7, .5, .7), (0, -1.1, -8.7), IR(.3))
    return P


def col_band():
    """a bolted steel band round the containment column (r 16..17.1, 1.8 tall), with lugs every 30 degrees"""
    P = Prop(N_ + 'LabKitColBand'); a = At(P, 0, 0, 0)
    ring(a, 15.95, 17.0, 0, 1.8, ST(.34), 48)
    ring(a, 16.9, 17.25, .15, .45, IR(.25), 48); ring(a, 16.9, 17.25, 1.35, 1.65, IR(.25), 48)
    for k in range(12):
        t = math.radians(k * 30); radial(a, t, 17.4, .9, (1.0, 1.4, .7), IR(.28))
        for e in (-.22, .22): a.c(.09, .2, (math.cos(t) * 17.95, .9 + e * 2, math.sin(t) * 17.95), ST(.5), 6, (0, 0, 90))
    return P


def clamp():
    """a containment clamp: a curved shoe against the column (local +Z = toward the column), two hydraulic rams out along
    -Z to a yoke, an I-strut on to the ring edge (38 long), an amber status lamp (glow)"""
    P = Prop(N_ + 'LabKitClamp'); a = At(P, 0, 0, 0)
    a.b((6.0, 6.0, 1.6), (0, 0, .2), IR(.28), .1); a.b((6.6, 1.0, 2.0), (0, 2.9, -.3), ST(.36), .05); a.b((6.6, 1.0, 2.0), (0, -2.9, -.3), ST(.36), .05)
    stripes(At(P, 0, 0, -.62), -3.0, 3.0, -2.3, 2.3, 0, .06)
    for e in (-1.6, 1.6):
        a.c(.55, 7.0, (e, 0, -4.4), ST(.5), 12, (90, 0, 0)); a.c(.36, 4.0, (e, 0, -9.0), SS(.62), 10, (90, 0, 0))
    a.b((5.4, 3.6, 2.2), (0, 0, -11.8), IR(.26), .08)
    a.b((1.8, 2.8, 38.0), (0, 0, -31.9), ST(.32)); a.b((2.4, .3, 38.0), (0, 1.55, -31.9), ST(.36)); a.b((2.4, .3, 38.0), (0, -1.55, -31.9), ST(.36))
    for k in range(6): a.b((.12, 2.8, .8), (1.0, 0, -16 - k * 6.2), ST(.4)); a.b((.12, 2.8, .8), (-1.0, 0, -16 - k * 6.2), ST(.4))
    a.b((4.0, 6.0, .6), (0, 0, -51.0), IR(.26), .05)
    a.c(.4, .5, (0, 3.6, -11.8), IR(.2), 10); a.c(.3, .35, (0, 4.0, -11.8), LED(), 10)
    return P


JOBS_KIT = [(kit(wall_lo('A', 11)), 6), (kit(wall_lo('B', 23, vent=True)), 6),
            (kit(wall_lo('C', 37, gone=0, lost=.3, claws=True)), 6), (kit(wall_lo('D', 41, vent=True, vent_k=0, lost=.12)), 6),
            (kit(wall_lo('E', 53, gone=1, lost=.18)), 6), (kit(wall_hi), 4), (kit(lambda: wall_hi(False)), 3), (kit(pilaster), 3),
            (kit(ceil_bay), 6), (kit(duct), 3), (kit(rail), 4), (kit(ring_brace), 3), (kit(col_band), 3), (kit(clamp), 5)]
