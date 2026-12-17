# Blackwell props A: light fixtures, wards, offices, library, day room, chapel, workshop, pharmacy, staff.
# Origin bottom centre, front -Z. Wall props: back on z = 0, body toward -z. Hanging props: origin = ceiling point, body below.
from bw_kit import *
import math, random

OAK = lambda b=.42, s=0: S('oak', base=b, up=.15, jit=.04, seed=s)
IRON = lambda b=.38, s=0: S('iron', base=b, up=.2, jit=.04, seed=s)
BRASS = lambda b=.55, s=0: S('brass', base=b, up=.22, jit=.04, seed=s)
STEEL = lambda b=.55, s=0: S('steel', base=b, up=.22, jit=.03, seed=s)
CANV = lambda b=.6, s=0: S('canvas', base=b, up=.12, jit=.05, seed=s)
PAPER = lambda b=.82, s=0: S('plaster', base=b, up=.05, jit=.06, seed=s)
PAINT = lambda b=.5, s=0: S('paint', base=b, up=.12, jit=.04, seed=s)
GLASS = lambda b=.36: S('glass', base=b, up=.15, jit=0)


def bx(P, size, loc, shd, bev=.04, rot=(0, 0, 0)):
    P.add(at(box(size, bev), loc, rot), shd)


def cy(P, r, h, loc, shd, sides=6, rot=(0, 0, 0), r2=None):
    P.add(at(cyl(r, h, sides, 0, r2), loc, rot), shd)


def legs4(P, w, d, h, r, shd, inset=.15, sides=5):
    for sx in (-1, 1):
        for sz in (-1, 1):
            cy(P, r, h, (sx * (w / 2 - inset), 0, sz * (d / 2 - inset)), shd, sides)


# ------------------------------------------------------------------ light fixtures (glow keys from bw_palette.GLOW)
def pendant_globe(drop=3.0):
    """brass ceiling rose, rod, gallery ring and an opal globe (glow 'pendant')"""
    P = Prop('PendantGlobe')
    P.add(at(lathe([(.45, 0), (.4, -.22), (.12, -.38), (0, -.4)], 8), (0, 0, 0)), BRASS(.5))
    cy(P, .05, drop - 1.2, (0, -drop + .8, 0), BRASS(.4), 5)
    P.add(at(lathe([(.1, 0), (.42, -.06), (.44, -.24), (.3, -.34)], 8), (0, -drop + .85, 0)), BRASS(.55))
    P.gadd(at(sphere(.55, 10, 7), (0, -drop + .2, 0)), 'pendant')
    return P


def bulkhead():
    """industrial bulkhead on the ceiling: cast oval body, a shallow glass lens (glow 'bulk') behind three PARALLEL guard
    bars + a rim (a crossed cage over a round dome read as a white face, review 2026-12-09)"""
    P = Prop('Bulkhead')
    P.add(at(box((1.5, .3, 1.0), .12), (0, -.15, 0)), IRON(.36))
    P.gadd(at(box((1.15, .16, .66), .06), (0, -.36, 0)), 'bulk')
    for z in (-.38, .38): P.add(at(box((1.3, .2, .1), 0), (0, -.38, z)), IRON(.3))   # guard frame, up against the body
    for x in (-.62, .62): P.add(at(box((.1, .2, .86), 0), (x, -.38, 0)), IRON(.3))
    for x in (-.3, 0, .3): P.add(at(box((.06, .06, .7), 0), (x, -.5, 0)), IRON(.28))  # bars end in the frame
    return P


def bulkhead_wall():
    """the bulkhead as a WALL fixture (user 2026-12-12: the ceiling one hung on walls floated + faced down): back plate on
    z 0 (bw_build snaps it to the visible wall face), oval cast body, lens (glow 'bulk') facing out along the wall normal,
    a guard frame round the lens with three bars, a cable gland on top with the conduit elbowing back into the wall"""
    P = Prop('BulkheadWall')
    P.add(at(box((1.7, 1.2, .08), .03), (0, 0, -.04)), IRON(.3))                       # back plate
    P.add(at(box((1.5, 1.0, .32), .12), (0, 0, -.22)), IRON(.36))                       # cast body
    P.gadd(at(box((1.15, .66, .16), .06), (0, 0, -.4)), 'bulk')                          # lens
    for y in (-.38, .38): P.add(at(box((1.3, .1, .2), 0), (0, y, -.46)), IRON(.3))      # guard frame
    for x in (-.62, .62): P.add(at(box((.1, .86, .2), 0), (x, 0, -.46)), IRON(.3))
    for x in (-.3, 0, .3): P.add(at(box((.06, .7, .06), 0), (x, 0, -.55)), IRON(.28))   # guard bars (vertical, parallel)
    P.add(at(cyl(.13, .14, 6), (0, .48, -.2)), BRASS(.4))                                # cable gland
    P.add(tube([V(0, .6, -.2), V(0, .86, -.2), V(0, .98, -.1), V(0, .98, -.02)], .07, 4, False, False), IRON(.26))   # conduit to the wall
    return P


def bare_bulb(drop=2.4, seed=0):
    """cloth flex hanging from a ceramic rose, brass socket, bare bulb (glow 'bare')"""
    P = Prop('BareBulb_s%d' % seed); rng = random.Random(seed); sw = rng.uniform(-.25, .25)
    P.add(at(cyl(.3, .15, 8), (0, -.15, 0)), PAPER(.8))
    P.add(tube([V(0, -.15, 0), V(sw * .5, -drop * .5, 0), V(sw, -drop + .5, 0)], .03, 3, False, False), IRON(.25))
    cy(P, .12, .35, (sw, -drop + .15, 0), BRASS(.45), 6)
    P.gadd(at(sphere(.22, 8, 5), (sw, -drop, 0)), 'bare')
    return P


def tube_batten(dead=0):
    """fluorescent batten: steel channel, two tubes (glow 'tube'), end caps, hanging on two chains; dead=1 drops one tube"""
    P = Prop('TubeBatten_d%d' % dead); L = 5.0
    for x in (-1.8, 1.8): cy(P, .035, .8, (x, -.8, 0), IRON(.3), 4)                       # drop rods
    bx(P, (L, .25, .6), (0, -.9, 0), STEEL(.62))
    for x in (-L / 2 + .1, L / 2 - .1): bx(P, (.2, .3, .5), (x, -1.12, 0), STEEL(.4))
    for k, z in enumerate((-.15, .15)):
        if dead and k == 1:
            P.add(at(cyl(.07, L - .3, 6), (0, 0, 0), (0, 0, 90)) if False else at(cyl(.07, 2.0, 6), (L / 2 - .3, -1.1, z), (0, 0, 110)), S('glass', base=.7, up=0))
            continue
        g = at(cyl(.08, L - .3, 6), (0, -(L - .3) / 2, 0)); at(g, (0, 0, 0), (0, 0, 90)); at(g, (0, -1.12, z)); P.gadd(g, 'tube')
    return P


def sconce():
    """brass wall sconce: back plate, swan-neck arm, frosted tulip shade (glow 'pendant'); back on z 0"""
    P = Prop('Sconce')
    P.add(at(lathe([(.35, 0), (.3, .08), (0, .1)], 8), (0, 0, 0), (-90, 0, 0)), BRASS(.45))
    P.add(tube([V(0, 0, -.1), V(0, -.15, -.5), V(0, .2, -.85), V(0, .45, -.9)], .05, 5, False, True), BRASS(.5))
    P.gadd(at(lathe([(.08, 0), (.3, .25), (.34, .55)], 8), (0, .45, -.9)), 'pendant')
    return P


def work_light():
    """caged work lamp hanging on a hook over the bench: enamel shade, cage, bulb (glow 'amber'), flex"""
    P = Prop('WorkLight')
    P.add(tube([V(0, 0, 0), V(0, -1.8, 0)], .03, 3, False, False), IRON(.25))
    P.add(at(lathe([(.12, 0), (.25, -.15), (.75, -.6), (.8, -.7)], 12), (0, -1.8, 0)), PAINT(.32), True)
    cy(P, .14, .34, (0, -1.98, 0), IRON(.3), 8)                                              # lamp holder: flex -> shade
    P.gadd(at(sphere(.25, 8, 5), (0, -2.55, 0)), 'amber')
    for k in range(4):
        t = k * math.pi / 2; arc = [V(math.cos(t) * .78 * math.cos(a), -2.5 - .45 * math.sin(a), math.sin(t) * .78 * math.cos(a)) for a in [math.pi * i / 6 for i in range(7)]]
        P.add(tube(arc, .03, 3, False, False), IRON(.3))
    return P


# ------------------------------------------------------------------ wards
def iron_bed(seed=0, made=True):
    """hospital bed: iron tube head + foot frames with bars, spring base, thin striped mattress, pillow, rumpled sheet.
    7 long (z), 3.2 wide, mattress top 2.3"""
    P = Prop('IronBed_s%d' % seed); rng = random.Random(seed); L, W = 7.0, 3.2
    for z, h in ((L / 2, 4.2), (-L / 2, 3.2)):
        for x in (-W / 2, W / 2): cy(P, .1, h, (x, 0, z), IRON(.4), 6)
        P.add(tube([V(-W / 2, h - .1, z), V(-W / 2 + .3, h + .05, z), V(W / 2 - .3, h + .05, z), V(W / 2, h - .1, z)], .08, 5, False, False), IRON(.42))
        P.add(tube([V(-W / 2, 1.6, z), V(W / 2, 1.6, z)], .07, 5, False, False), IRON(.4))
        for k in range(1, 5): P.add(tube([V(-W / 2 + k * W / 5, 1.6, z), V(-W / 2 + k * W / 5, h - .05, z)], .04, 3, False, False), IRON(.36))
        for x in (-W / 2, W / 2): P.add(at(sphere(.13, 6, 4), (x, h, z)), BRASS(.5))
    for x in (-W / 2, W / 2): P.add(tube([V(x, 1.75, -L / 2), V(x, 1.75, L / 2)], .07, 4, False, False), IRON(.38))
    bx(P, (W - .2, .12, L - .2), (0, 1.75, 0), IRON(.3), 0)
    tilt = rng.uniform(-3, 3)
    bx(P, (W - .3, .5, L - .4), (0, 2.05, 0), CANV(.62, seed), .12, (0, tilt, 0))
    for k in range(3): P.add(quad(.12, L - .5, 'y', 2.31, -W / 2 + .7 + k * .9, 0), CANV(.5))
    bx(P, (1.8, .4, 1.0), (rng.uniform(-.3, .3), 2.45, L / 2 - .9), CANV(.78), .15, (0, rng.uniform(-10, 10), 0))
    if made:
        P.add(hull([V(x, y, z) for x in (-W / 2 + .05, W / 2 - .05) for (y, z) in ((2.35, -L / 2 + .3), (2.55, -.5), (2.42, 1.4))] +
                   [V(-W / 2 + .05, 1.6, -L / 2 + .3), V(W / 2 - .05, 1.6, -L / 2 + .3)]), PAPER(.74, seed))
    for x in (-W / 2, W / 2):
        for z in (-L / 2, L / 2): P.add(at(cyl(.15, .15, 6), (x, .05, z), (90, 0, 0)), IRON(.25))
    return P


def bedside_cabinet(seed=0):
    P = Prop('BedsideCab_s%d' % seed); rng = random.Random(seed)
    bx(P, (1.6, 2.4, 1.4), (0, 1.3, 0), PAINT(.62, seed))
    bx(P, (1.7, .12, 1.5), (0, 2.56, 0), PAINT(.7))
    bx(P, (1.4, .5, .05), (0, 2.1, -.72), PAINT(.56)); bx(P, (1.4, 1.2, .05), (0, 1.05, -.72), PAINT(.56))
    cy(P, .06, .1, (0, 2.1, -.78), BRASS(.5), 5, (90, 0, 0))
    legs4(P, 1.5, 1.3, .2, .06, IRON(.3))
    cy(P, .15, .5, (rng.uniform(-.4, .4), 2.62, rng.uniform(-.3, .3)), GLASS(.5), 6)          # bottle
    bx(P, (.7, .15, .5), (.3, 2.69, .2), PAPER(.7), .02, (0, 20, 0))                               # book
    return P


def curtain_screen(seed=0, L=6.0):
    """bed screen: chrome frame on castors with canvas panels in soft folds (floor standing), 6 long, 6 tall"""
    P = Prop('CurtainScreen_s%d' % seed); rng = random.Random(seed)
    for x in (-L / 2, 0, L / 2):
        cy(P, .06, 5.9, (x, .1, 0), STEEL(.6), 5); bx(P, (.5, .1, .8), (x, .05, 0), STEEL(.5))   # feet on the floor
    P.add(tube([V(-L / 2, 6.0, 0), V(L / 2, 6.0, 0)], .06, 4, False, False), STEEL(.62))
    n = 14; pts_top = [V(-L / 2 + L * i / n, 5.85, math.sin(i * 1.7 + seed) * .2) for i in range(n + 1)]
    bm = bmesh.new(); top = [bm.verts.new(p) for p in pts_top]; bot = [bm.verts.new(p + V(0, -5.0 + rng.uniform(-.2, .2), 0)) for p in pts_top]
    for i in range(n): bm.faces.new((top[i], top[i + 1], bot[i + 1], bot[i]))
    P.add(bm, CANV(.66, seed))
    bm2 = bmesh.new(); top = [bm2.verts.new(p + V(0, 0, .01)) for p in pts_top]; bot = [bm2.verts.new(p + V(0, -5.0, .01)) for p in pts_top]
    for i in range(n): bm2.faces.new((top[i + 1], top[i], bot[i], bot[i + 1]))
    P.add(bm2, CANV(.6, seed))
    return P


def med_cart(seed=0):
    """steel medicine trolley: two trays with raised lips, drawer stack, push handle, castors, bottles + a kidney dish"""
    P = Prop('MedCart_s%d' % seed); rng = random.Random(seed); W, D = 2.6, 1.8
    for y in (1.0, 3.1):
        bx(P, (W, .08, D), (0, y, 0), STEEL(.62));
        for (sx, sz, w, d) in ((0, -D / 2, W, .06), (0, D / 2, W, .06), (-W / 2, 0, .06, D), (W / 2, 0, .06, D)): bx(P, (w, .25, d), (sx, y + .12, sz), STEEL(.55), .01)
    for sx in (-1, 1):
        for sz in (-1, 1): cy(P, .05, 3.1, (sx * (W / 2 - .05), .35, sz * (D / 2 - .05)), STEEL(.5), 5); cy(P, .14, .1, (sx * (W / 2 - .1), .14, sz * (D / 2 - .1)), IRON(.25), 6, (90, 0, 0))
    for k in range(3): bx(P, (W - .4, .5, D - .3), (0, 1.4 + k * .55, 0), PAINT(.6, k)); bx(P, (.5, .06, .06), (0, 1.4 + k * .55, -D / 2 + .1), STEEL(.7))
    P.add(tube([V(-W / 2 + .2, 3.1, D / 2), V(-W / 2 + .2, 3.7, D / 2 + .3), V(W / 2 - .2, 3.7, D / 2 + .3), V(W / 2 - .2, 3.1, D / 2)], .05, 4, False, False), STEEL(.66))
    for k in range(rng.randint(2, 5)):
        cy(P, rng.uniform(.1, .18), rng.uniform(.3, .6), (rng.uniform(-1, 1), 3.15, rng.uniform(-.6, .6)), GLASS(rng.uniform(.3, .6)), 6)
    P.add(at(lathe([(0, 0), (.4, .02), (.5, .15)], 8), (.6, 3.15, .3)), STEEL(.7))
    return P


def iv_stand(seed=0):
    P = Prop('IVStand_s%d' % seed)
    for k in range(5): t = k * math.tau / 5; P.add(tube([V(0, .3, 0), V(math.cos(t) * 1.0, .12, math.sin(t) * 1.0)], .05, 4, False, False), STEEL(.55)); cy(P, .1, .1, (math.cos(t), 0.0, math.sin(t)), IRON(.25), 5)
    cy(P, .05, 6.2, (0, .3, 0), STEEL(.62), 5)
    P.add(tube([V(-.6, 6.6, 0), V(-.6, 6.4, 0), V(.6, 6.4, 0), V(.6, 6.6, 0)], .03, 3, False, False), STEEL(.6))
    P.add(hull([V(x, y, z) for x in (.4, .8) for y in (5.4, 6.3) for z in (-.1, .1)]), GLASS(.55))
    P.add(tube([V(.6, 5.4, 0), V(.5, 3.5, .2), V(.3, 1.0, .5)], .025, 3, False, False), GLASS(.6))
    return P


def gurney(seed=0, tipped=False):
    """wheeled stretcher: tube frame, canvas pad, side rails, four castors, a folded blanket"""
    P = Prop('Gurney_s%d' % seed); L, W, H = 6.6, 2.4, 3.0
    for sx in (-1, 1):
        for sz in (-1, 1):
            cy(P, .06, H - .45, (sx * (W / 2 - .2), .4, sz * (L / 2 - .3)), STEEL(.55), 5)
            cy(P, .18, .12, (sx * (W / 2 - .2), .18, sz * (L / 2 - .3)), IRON(.25), 8, (90, 0, 0))
    for sx in (-1, 1): P.add(tube([V(sx * W / 2, H, -L / 2), V(sx * W / 2, H, L / 2)], .06, 4, False, False), STEEL(.6))
    for sz in (-1, 1): P.add(tube([V(-W / 2, H, sz * L / 2), V(W / 2, H, sz * L / 2)], .06, 4, False, False), STEEL(.6))
    P.add(tube([V(-W / 2 + .2, 1.0, -L / 2 + .3), V(-W / 2 + .2, 1.0, L / 2 - .3)], .05, 4, False, False), STEEL(.5))
    P.add(tube([V(W / 2 - .2, 1.0, -L / 2 + .3), V(W / 2 - .2, 1.0, L / 2 - .3)], .05, 4, False, False), STEEL(.5))
    bx(P, (W - .2, .3, L - .2), (0, H + .15, 0), CANV(.56, seed), .1)
    bx(P, (W - .6, .25, 1.4), (0, H + .42, L / 2 - 1.2), CANV(.4, seed + 1), .08)
    for sx in (-1, 1): P.add(tube([V(sx * W / 2, H + .02, -1.8), V(sx * W / 2, H + .9, -1.6), V(sx * W / 2, H + .9, 1.6), V(sx * W / 2, H + .02, 1.8)], .04, 3, False, False), STEEL(.62))   # rails stand on the frame
    return P


def nurses_station():
    """round nurses' station island: an oak ring counter (outer R 5, counter 1 deep) with panelled front, a raised
    ledge, a gap to walk in, inside: chair, files, a telephone, a desk lamp; the loop island of Ward A"""
    P = Prop('NursesStation'); R0, R1 = 3.8, 1.6; n = 20; gap = (math.radians(250), math.radians(290))   # R0 5: a 7-wide loop round it
    angs = [i * math.tau / n for i in range(n + 1)]
    for i in range(n):
        a0, a1 = angs[i], angs[i + 1]
        if gap[0] < (a0 + a1) / 2 < gap[1]: continue
        def pp(r, a, y): return V(math.cos(a) * r, y, math.sin(a) * r)
        P.add(hull([pp(r, a, y) for r in (R0 - .3, R1 + 1.4) for a in (a0, a1) for y in (0, 3.4)]), OAK(.34, i))           # counter body
        P.add(hull([pp(r, a, y) for r in (R0 + .2, R1 + 1.0) for a in (a0, a1) for y in (3.4, 3.62)]), OAK(.56))          # top
        P.add(hull([pp(r, a, y) for r in (R0 - .35, R0 - .3) for a in (a0 + .03, a1 - .03) for y in (.9, 2.9)]), OAK(.46, i + 3))  # panel
        P.add(hull([pp(r, a, y) for r in (R0 - .2, R0 + .15) for a in (a0, a1) for y in (4.4, 4.62)]), OAK(.5))           # ledge
        if i % 2 == 0: P.add(hull([pp(r, a0 + .05, y) for r in (R0 - .15, R0 + .05) for y in (3.6, 4.4)] + [pp(r, a0 + .1, y) for r in (R0 - .15, R0 + .05) for y in (3.6, 4.4)]), OAK(.4))
        P.add(hull([pp(r, a, y) for r in (R1 + 1.4, R1 + 1.6) for a in (a0, a1) for y in (0, 2.6)]), OAK(.3))          # desk under-face
    rng = random.Random(4)
    for k in range(7):
        a = rng.uniform(0, math.tau)
        if gap[0] - .2 < a < gap[1] + .2: continue
        r = rng.uniform(R1 + 1.6, R0 - .4)
        bx(P, (1.0, .12 + .06 * (k % 3), .7), (math.cos(a) * r, 3.68, math.sin(a) * r), PAPER(.76, k), .02, (0, math.degrees(a) + rng.uniform(-20, 20), 0))
    bx(P, (.8, .35, .6), (0, 3.8, R1 + 2.2), IRON(.3)); P.add(tube([V(-.35, 4.0, R1 + 2.2), V(0, 4.3, R1 + 2.2), V(.35, 4.0, R1 + 2.2)], .1, 4, True, True), IRON(.32))
    cy(P, .1, 1.4, (1.8, 3.62, 3.9), BRASS(.45), 5); P.add(at(lathe([(.1, 0), (.5, -.35), (.55, -.4)], 8), (1.8, 5.2, 3.9), (180, 0, 0)), PAINT(.35))
    return P


def office_chair(seed=0):
    """bentwood office chair: round seat, curved back hoop, splayed legs"""
    P = Prop('BentChair_s%d' % seed)
    P.add(at(cyl(.9, .2, 12, .05), (0, 1.8, 0)), OAK(.45, seed))
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2; P.add(tube([V(math.cos(t) * .65, 1.8, math.sin(t) * .65), V(math.cos(t) * .9, 0, math.sin(t) * .9)], .07, 4, False, False), OAK(.35))
    P.add(ring_tube(V(0, .9, 0), .75, .04, 12, 3), OAK(.32))
    arc = [V(math.cos(t) * .85, 3.5, -math.sin(t) * .85) for t in [math.pi * (1.15 + .7 * i / 8) for i in range(9)]]
    P.add(tube([arc[0] + V(0, -1.6, 0)] + arc + [arc[-1] + V(0, -1.6, 0)], .07, 4, False, False), OAK(.4))
    return P


# ------------------------------------------------------------------ offices / library
def desk(seed=0):
    """twin-pedestal oak desk with a leather top, drawers + brass pulls, papers, an inkstand and a blotter; 6 x 3, top 3"""
    P = Prop('Desk_s%d' % seed); rng = random.Random(seed)
    for sx in (-1, 1):
        bx(P, (1.8, 2.7, 2.8), (sx * 2.0, 1.35, 0), OAK(.34, seed))
        for k in range(3): bx(P, (1.55, .75, .06), (sx * 2.0, .5 + k * .85, -1.42), OAK(.46, k)); cy(P, .08, .08, (sx * 2.0, .5 + k * .85, -1.48), BRASS(.5), 5, (90, 0, 0))
    bx(P, (2.2, .5, .06), (0, 2.45, -1.42), OAK(.46))
    bx(P, (6.2, .18, 3.1), (0, 2.82, 0), OAK(.5, seed)); P.add(quad(5.0, 2.2, 'y', 2.95, 0, 0), S('hedge', base=.3, up=0))   # blotter .04 over the top (z-fight)
    for k in range(rng.randint(2, 3)):     # side by side on the blotter (2.95), .035 over it: stacked sheets under .03 apart
        bx(P, (.85, .02, 1.1), (-2.0 + k * 1.2 + rng.uniform(-.1, .1), 2.995, rng.uniform(-.3, .3)), PAPER(.8, k), 0, (0, rng.uniform(-12, 12), 0))   # set off the z-fight nudge cascade (floated)
    bx(P, (1.0, .15, .5), (1.8, 3.0, .9), BRASS(.4)); cy(P, .12, .2, (1.6, 3.1, .9), GLASS(.3), 6)
    return P


def filing_cabinet(seed=0, drawers=4, open_k=-1):
    P = Prop('FilingCab%d_s%d' % (drawers, seed)); h = drawers * 1.15 + .2
    bx(P, (1.6, h, 2.3), (0, h / 2, 0), PAINT(.36, seed))
    for k in range(drawers):
        y = .25 + (k + .5) * 1.15; o = 1.2 if k == open_k else 0
        bx(P, (1.45, 1.0, .08), (0, y, -1.18 - o), PAINT(.44, k))
        bx(P, (.5, .1, .1), (0, y + .2, -1.26 - o), BRASS(.45)); bx(P, (.35, .2, .03), (0, y - .1, -1.23 - o), PAPER(.8))
        if o: bx(P, (1.35, .8, 1.2), (0, y, -1.14 - o + .6), PAINT(.4)); [bx(P, (1.2, .75, .04), (0, y + .1, -1.0 - o + i * .25), PAPER(.78, i), 0) for i in range(4)]
    return P


def book(bw, bh, bd):
    """one shelved book as its seen faces (spine -z, top, two covers; its foot on y 0 and back on the shelf's dark block
    are never seen): origin = its foot's +x front... back corner line (x 0 = right cover, y 0 = foot), centred in z"""
    bm = bmesh.new(); z0, z1 = -bd / 2, bd / 2
    v = {(i, j, k): bm.verts.new((-bw * i, bh * j, (z0, z1)[k])) for i in (0, 1) for j in (0, 1) for k in (0, 1)}
    for f in (((0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0)), ((0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)),
              ((0, 0, 0), (0, 1, 0), (0, 1, 1), (0, 0, 1)), ((1, 0, 0), (1, 0, 1), (1, 1, 1), (1, 1, 0))):
        bm.faces.new([v[q] for q in f])
    bm.normal_update()
    for f in bm.faces:                                     # outward: away from the book's centre
        c = f.calc_center_median(); m = Vector((-bw / 2, bh / 2, 0))
        if f.normal.dot(c - m) < 0: f.normal_flip()
    return bm


def bookcase(seed=0, w=6.0, h=9.0, back=False):
    """tall oak bookcase (wall prop): carcass, cornice, 5 shelves of books in runs of colours, some fallen / leaning"""
    P = Prop('Bookcase_s%d' % seed); rng = random.Random(seed); D = 1.6
    bx(P, (w, h, .15), (0, h / 2, -.08), OAK(.3))
    for x in (-w / 2, w / 2): bx(P, (.2, h, D), (x, h / 2, -D / 2), OAK(.38))
    bx(P, (w + .5, .45, D + .3), (0, h + .2, -D / 2 - .1), OAK(.48))
    bx(P, (w + .2, .5, D + .1), (0, .25, -D / 2), OAK(.32))
    ns = 5; pitch = (h - .6) / ns; bd = D - .4                     # book depth: spine at z -D + .2, back on the dark block
    for k in range(ns):
        y = .5 + k * pitch; bx(P, (w - .4, pitch - .25, .1), (0, y + .06 + (pitch - .25) / 2, -.2), OAK(.16))   # dark back of the books
        bx(P, (w - .2, .12, D - .1), (0, y, -D / 2), OAK(.44))
        # books are real blocks standing ON the board (y + .06), backs on the dark block (user 2026-12-12: book tops and
        # covers floated - they were a spine card + a top card); a leaning one rests its foot on the board and its top
        # corner on the book before it, never in the air
        x = -w / 2 + .3; prev = None
        while x < w / 2 - .5:
            if rng.random() < .12: x += rng.uniform(.4, 1.0); prev = None; continue
            bw = rng.uniform(.18, .35); bh = min(rng.uniform(.9, 1.35), pitch - .3)
            col = rng.choice(['oak', 'paint', 'canvas', 'brick', 'iron'])
            shd = S(col, base=rng.uniform(.25, .55), up=.1, jit=.05, seed=int(x * 7))
            if prev is not None and rng.random() < .15:              # leans left: foot corner on the board, side on prev's top
                th = math.radians(rng.uniform(8, 16)); ph = prev[1]
                px = prev[0] + (bh * math.sin(th) if ph >= bh * math.cos(th) else ph * math.tan(th))
                if px + bw * math.cos(th) < w / 2 - .3:
                    P.add(at(at(book(bw, bh, bd), (bw, 0, 0)), (px, y + .06, -D / 2), (0, 0, math.degrees(th))), shd)
                    x = px + bw * math.cos(th) + .04 + rng.uniform(.2, .6); prev = None; continue
            P.add(at(book(bw, bh, bd), (x + bw, y + .06, -D / 2)), shd)
            x += bw + .02; prev = (x - .02, bh)
    if back:                                        # a toppled one shows its back: boarded planks, two battens, a split
        for k in range(int(w / 1.0)): bx(P, (.92, h - .3, .06), (-w / 2 + .5 + k, h / 2, .03), OAK(.26 + .05 * (k % 3), k + seed))
        for y in (1.6, h - 1.6): bx(P, (w - .2, .5, .12), (0, y, .09), OAK(.36))
        bx(P, (.08, h * .45, .08), (.4, h * .6, .07), OAK(.1))
    return P


def portrait(seed=0, w=3.0, h=4.0):
    """gilt-framed portrait whose face was painted out (a pale smear where it was), back on z 0"""
    P = Prop('Portrait_s%d' % seed); rng = random.Random(seed)
    bx(P, (w, h, .1), (0, h / 2, -.05), S('oak', base=.2, up=.1))
    for (cx, cy_, ww, hh) in ((0, h - .15, w + .3, .3), (0, .15, w + .3, .3), (-w / 2, h / 2, .3, h), (w / 2, h / 2, .3, h)):
        bx(P, (ww, hh, .25), (cx, cy_, -.12), BRASS(.38, seed))
    P.add(hull([V(x * .9, h * .25 + y * 1.0, -.11) for x in (-1, 1) for y in (0, .7)] + [V(0, h * .25 + 1.3, -.11)] + [V(x * .5, h * .25 + 1.3, -.11) for x in (-1, 1)]), S('oak', base=.32))   # shoulders
    bm = bmesh.new(); cc = V(0, h * .64, -.115); n = 14
    ring = [bm.verts.new(cc + V(math.cos(t) * .62 * rng.uniform(.85, 1.1), math.sin(t) * .78 * rng.uniform(.85, 1.1), 0)) for t in [i * math.tau / n for i in range(n)]]
    f = bm.faces.new(ring); f.normal_update()
    if f.normal.z > 0: f.normal_flip()
    P.add(bm, S('oak', base=.5, up=0, jit=0))                       # the face: a flat pale scrape of bare ground paint
    return P


def card_catalogue():
    P = Prop('CardCatalogue')
    bx(P, (4.0, 3.2, 2.0), (0, 2.0, 0), OAK(.36)); legs4(P, 3.8, 1.8, .5, .12, OAK(.3))
    for i in range(5):
        for j in range(4):
            bx(P, (.65, .65, .06), (-1.6 + i * .8, 1.0 + j * .75, -1.02), OAK(.5, i + j)); bx(P, (.2, .06, .08), (-1.6 + i * .8, 1.0 + j * .75, -1.08), BRASS(.5))
    bx(P, (4.3, .15, 2.2), (0, 3.65, 0), OAK(.52))
    return P


def typewriter():
    P = Prop('Typewriter')
    P.add(hull([V(x, y, z) for x in (-.9, .9) for (y, z) in ((0, -.7), (0, .6), (.35, -.7), (.75, .6))]), IRON(.3))
    P.add(at(cyl(.15, 2.2, 8, 0, None, -1.1), (0, .95, .55), (0, 0, 90)), IRON(.4))
    for i in range(4):
        for j in range(8): P.add(at(cyl(.06, .05, 5), (-.7 + j * .2, .2 + i * .1, -.55 + i * .12)), PAPER(.8))
    bx(P, (.9, 1.0, .02), (0, 1.3, .55), PAPER(.85), 0, (-15, 0, 0))
    return P


# ------------------------------------------------------------------ day room / staff
def fireplace():
    """chimney breast with a cast-iron grate, marble surround + mantel, an overmantel mirror (dark), clock; back on z 0
    (the loop island in the day room uses two back to back)"""
    P = Prop('Fireplace'); W = 7.0
    # chimney breast: full width to the mantel, stepped in above it (a sloped corbel), skirting, picture rail, cornice,
    # a patch of bare brick where the plaster fell (one flat slab read as a primitive block, review 2026-12-09)
    bx(P, (W, 5.4, 2.4), (0, 2.7, -1.2), S('plaster', base=.56, up=.05))
    P.add(hull([V(x, 5.4, z) for x in (-W / 2, W / 2) for z in (-.03, -2.4)] + [V(x, 6.4, z) for x in (-2.8, 2.8) for z in (-.03, -1.9)]), S('plaster', base=.58))
    bx(P, (5.6, 7.6, 1.9), (0, 10.2, -.95), S('plaster', base=.54, up=.05))
    bx(P, (W + .1, .5, 2.5), (0, .25, -1.2), OAK(.3)); bx(P, (5.7, .2, 2.0), (0, 8.9, -1.0), OAK(.4))
    bx(P, (6.0, .45, 2.15), (0, 13.55, -1.05), S('plaster', base=.66))
    bx(P, (1.6, 1.3, .1), (1.6, 11.0, -1.92), S('brick', base=.4))
    bx(P, (5.6, 4.6, .5), (0, 2.3, -2.55), S('terrazzo', base=.62)); bx(P, (2.8, 2.6, .6), (0, 1.3, -2.6), IRON(.12))
    bx(P, (6.4, .35, 1.2), (0, 4.75, -2.7), S('terrazzo', base=.7))
    for x in (-2.4, 2.4): bx(P, (.7, 4.6, .7), (x, 2.3, -2.75), S('terrazzo', base=.66))
    bx(P, (2.4, .5, .8), (0, .25, -2.3), IRON(.3)); [bx(P, (.12, .7, .7), (-.9 + i * .3, .8, -2.4), IRON(.22), 0) for i in range(7)]
    bx(P, (4.4, 3.2, .2), (0, 7.0, -2.5), BRASS(.35)); bx(P, (3.9, 2.7, .05), (0, 7.0, -2.62), GLASS(.24))
    bx(P, (6.8, .3, 3.4), (0, -.0 + .15, -3.2), S('terrazzo', base=.5))                         # hearth
    P.add(at(lathe([(.5, 0), (.5, .2), (.35, .3), (.35, .9), (0, 1.2)], 8), (1.8, 4.92, -2.7)), OAK(.4))
    return P


def armchair(seed=0):
    """day-room wingback armchair (r9 detail pass): turned front legs + square back legs on a plinth rail, a loose seat
    cushion with a piped edge, rolled arms with scroll fronts, a buttoned back, wings, a worn darker seat"""
    P = Prop('Armchair_s%d' % seed); rng = random.Random(seed); b = .42 + rng.uniform(-.06, .06)
    c, cd = CANV(b, seed), CANV(b - .08, seed)
    for sx in (-1, 1):
        P.add(at(lathe([(.12, 0), (.16, .12), (.12, .3), (.15, .45), (.11, .6)], 6), (sx * 1.2, 0, -1.05)), OAK(.3))   # turned front legs
        bx(P, (.22, .6, .22), (sx * 1.2, .3, 1.1), OAK(.28), 0)
    bx(P, (3.0, .35, 2.7), (0, .78, 0), OAK(.32), 0)                                                        # plinth rail
    bx(P, (2.9, .75, 2.6), (0, 1.3, .05), c, .2)                                                            # seat base
    bx(P, (2.2, .42, 2.0), (0, 1.88, -.22), cd, .18)                                                        # loose cushion
    bx(P, (2.24, .06, .06), (0, 1.88, -1.23), c, 0)                                                         # piping
    for sx in (-1, 1):                                                                                      # arms: panel + roll + scroll
        bx(P, (.45, 1.2, 2.5), (sx * 1.3, 1.9, 0), c, .15)
        P.add(at(cyl(.32, 2.6, 8, 0, None, -1.3), (sx * 1.35, 2.55, -.05), (90, 0, 0)), c)
        P.add(at(cyl(.36, .1, 8), (sx * 1.35, 2.55, -1.35), (90, 0, 0)), cd)
        P.add(at(cyl(.2, .04, 6), (sx * 1.35, 2.55, -1.42), (90, 0, 0)), OAK(.36))
    P.add(hull([V(x, y, z) for x in (-1.15, 1.15) for (y, z) in ((1.6, 1.0), (1.6, 1.4), (4.6, 1.25), (4.7, 1.7))]), c)   # raked back
    P.add(hull([V(x, y, z) for x in (-1.0, 1.0) for (y, z) in ((2.1, .85), (2.1, 1.05), (4.2, 1.0), (4.3, 1.25))]), cd)  # back cushion
    for x in (-.55, .55):
        for y in (2.9, 3.7): P.add(at(cyl(.06, .05, 5), (x, y, 1.02 + (y - 2.1) * .07 - .06), (-82, 0, 0)), OAK(.2))   # buttons
    for sx in (-1, 1):                                                                                      # wings
        P.add(hull([V(sx * x, y, z) for x in (1.1, 1.45) for (y, z) in ((2.9, .2), (3.6, -.1), (4.5, .6), (4.6, 1.6), (2.9, 1.5))]), c)
    return P


def card_table(seed=0):
    P = Prop('CardTable_s%d' % seed); rng = random.Random(seed)
    bx(P, (3.4, .15, 3.4), (0, 2.6, 0), OAK(.42, seed)); P.add(quad(3.0, 3.0, 'y', 2.68, 0, 0), S('hedge', base=.35, up=0))
    legs4(P, 3.2, 3.2, 2.55, .1, OAK(.34))
    for k in range(rng.randint(5, 12)):
        bx(P, (.4, .01, .6), (rng.uniform(-1.3, 1.3), 2.69 + k * .004, rng.uniform(-1.3, 1.3)), PAPER(.85, k), 0, (0, rng.uniform(0, 180), 0))
    return P


def wood_chair(seed=0, fallen=False):
    """institution chair (r9 detail pass): turned legs with rings, an H stretcher, a dished seat with a rounded front,
    back posts rising from the back legs, a curved top rail and three spindles"""
    P = Prop('WoodChair_s%d' % seed); o = OAK(.42, seed); od = OAK(.34, seed)
    for sx in (-1, 1):
        P.add(at(lathe([(.08, 0), (.09, .1), (.07, .5), (.1, .62), (.07, .75), (.075, 1.7)], 5), (sx * .62, 0, -.6)), od)   # front legs
        P.add(at(lathe([(.08, 0), (.07, 1.7), (.075, 2.0), (.06, 3.5), (.08, 3.6)], 5), (sx * .62, 0, .62)), od)           # back leg + post
        P.add(tube([V(sx * .62, .55, -.6), V(sx * .62, .55, .62)], .045, 4, True, True), od)                                 # side stretchers
    P.add(tube([V(-.62, .55, 0), V(.62, .55, 0)], .045, 4, True, True), od)                                                  # H cross, into the side stretchers
    P.add(at(cyl(.85, .16, 10, 0, .8), (0, 1.7, 0)), o)                                                                      # dished seat
    bx(P, (1.62, .16, 1.4), (0, 1.78, .12), o, 0)
    P.add(tube([V(-.66, 3.3, .66), V(-.3, 3.42, .74), V(.3, 3.42, .74), V(.66, 3.3, .66)], [.11, .12, .12, .11], 5, True, True, flat=(1.0, 1.9)), o)   # top rail
    for x in (-.3, 0, .3): P.add(tube([V(x, 1.86, .66), V(x, 3.2, .73)], .04, 4, True, True), od)                            # spindles
    return P


def old_tv():
    """walnut console television on legs: curved dark screen, speaker cloth, two knobs, rabbit-ear aerial"""
    P = Prop('OldTV')
    bx(P, (3.4, 3.0, 2.4), (0, 2.5, 0), OAK(.34), .15); legs4(P, 3.0, 2.0, 1.0, .1, OAK(.28))
    P.add(hull([V(x, y, -1.22) for x in (-1.3, .6) for y in (1.6, 3.6)] + [V(x, y, -1.4) for x in (-1.1, .4) for y in (1.8, 3.4)]), GLASS(.2))
    bx(P, (.7, 2.0, .05), (1.2, 2.5, -1.22), CANV(.34)); [cy(P, .15, .15, (1.2, 3.4 - i * .4, -1.3), BRASS(.4), 6, (90, 0, 0)) for i in range(2)]
    for s in (-1, 1): P.add(tube([V(0, 4.0, .3), V(s * 1.0, 5.6, .5)], .025, 3, False, False), STEEL(.6))
    return P


def upright_piano():
    P = Prop('UprightPiano')
    bx(P, (5.0, 4.8, 2.0), (0, 2.4, .3), OAK(.22), .08); bx(P, (5.0, .25, 1.0), (0, 2.6, -1.1), OAK(.28))   # case down to the floor (it hung .4 up on the front legs)
    bx(P, (4.6, .5, .1), (0, .25, -.72), OAK(.16)); bx(P, (5.1, .14, .1), (0, .55, -.74), OAK(.3))      # kick board + its moulding
    for x in (-.45, 0, .45): bx(P, (.22, .06, .5), (x, .7, -.9), BRASS(.55)); bx(P, (.12, .3, .12), (x, .55, -.72), IRON(.2))   # three pedals
    for x in (-2.1, 2.1): P.add(at(cyl(.05, .5, 5), (x, 3.9, -.75), (60, 0, 0)), BRASS(.5)); P.add(at(cyl(.18, .08, 6), (x, 4.1, -1.0)), BRASS(.55))   # candle sconces
    for i in range(36): bx(P, (.12, .08, .7), (-2.2 + i * .126, 2.78, -1.1), PAPER(.86) if i % 7 not in (1, 3, 5) else PAPER(.84))
    for i in range(25): bx(P, (.07, .1, .4), (-2.1 + i * .175, 2.85, -.95), IRON(.15))
    bx(P, (5.2, .3, 2.2), (0, 4.9, .3), OAK(.3)); bx(P, (1.6, .12, .5), (0, 3.3, -.75), OAK(.32), 0, (-70, 0, 0))
    for x in (-2.3, 2.3): bx(P, (.4, 2.4, .4), (x, 1.2, -1.3), OAK(.26))
    return P


def lockers(n=5, seed=0, shut=False):
    """steel staff lockers (wall prop): louvred doors, number plates, one door hanging open"""
    P = Prop('Lockers%d_s%d%s' % (n, seed, 'c' if shut else '')); rng = random.Random(seed); w = 1.5
    bx(P, (n * w, 6.5, 1.6), (0, 3.6, -.8), PAINT(.4, seed)); bx(P, (n * w + .1, .3, 1.7), (0, .15, -.85), PAINT(.3))
    for k in range(n):
        x = -n * w / 2 + (k + .5) * w; op = rng.random() < .25 and not shut
        if op:
            bx(P, (w - .15, 6.0, .08), (x - w / 2 - .4, 3.6, -2.2), PAINT(.46, k), .02, (0, 60, 0)); bx(P, (w - .3, 5.8, .1), (x, 3.6, -1.55), IRON(.16))
        else:
            bx(P, (w - .15, 6.0, .08), (x, 3.6, -1.64), PAINT(.46, k), .02)
            for j in range(4): bx(P, (w - .6, .06, .05), (x, 5.8 - j * .2, -1.69), PAINT(.3))
            bx(P, (.08, .4, .06), (x + w / 2 - .3, 3.6, -1.7), STEEL(.6))
        bx(P, (.4, .2, .03), (x, 6.4, -1.69), BRASS(.5))
    return P


# ------------------------------------------------------------------ chapel
def pew(seed=0, L=10.0):
    P = Prop('Pew%d_s%d' % (int(L), seed))
    for x in (-L / 2, 0, L / 2): P.add(hull([V(x + dx, y, z) for dx in (-.12, .12) for (y, z) in ((0, -.9), (0, 1.0), (1.9, -.9), (1.9, .9), (3.8, 1.3), (3.8, .9))]), OAK(.3, seed))
    bx(P, (L, .2, 1.8), (0, 1.8, 0), OAK(.42, seed)); bx(P, (L, 1.6, .15), (0, 2.7, 1.05), OAK(.38, seed), .02, (-10, 0, 0))
    bx(P, (L, .15, .5), (0, 3.6, 1.2), OAK(.48)); bx(P, (L, .1, .6), (0, 2.4, 1.45), OAK(.36))     # hymn shelf on the back
    return P


def altar():
    """oak altar table with a linen cloth, two brass candlesticks, a cross-less plain lectern stand; the Mystery Box home"""
    P = Prop('Altar')
    bx(P, (8.0, 3.4, 3.0), (0, 1.9, 0), OAK(.3), .06); bx(P, (8.6, .3, 3.4), (0, 3.6, 0), OAK(.5))
    for k in range(4): bx(P, (1.6, 2.2, .06), (-3.0 + k * 2.0, 1.9, -1.52), OAK(.44, k))
    P.add(hull([V(x, y, z) for x in (-4.2, 4.2) for (y, z) in ((3.76, -1.7), (3.76, 1.7), (2.4, -1.78))]), PAPER(.8))
    bx(P, (9.4, .5, 4.4), (0, .25, 0), S('terrazzo', base=.5))                                    # step
    for x in (-3.6, 3.6):
        P.add(at(lathe([(.4, 0), (.35, .15), (.1, .3), (.12, 1.4), (.25, 1.55), (.1, 1.65)], 8), (x, 3.75, .8)), BRASS(.5))
        cy(P, .1, .8, (x, 5.4, .8), PAPER(.86), 6)
    return P


def organ():
    """organ in the loft: a casework of tin pipes in three flats (tallest in the middle), console with stops + keys, bench"""
    P = Prop('Organ'); rng = random.Random(8)
    bx(P, (16.0, 6.0, 4.0), (0, 3.0, 1.0), OAK(.3)); bx(P, (16.6, .5, 4.6), (0, 6.2, 1.0), OAK(.46))
    for k, (cx, n, h0) in enumerate(((-5.4, 7, 6.0), (0, 9, 9.0), (5.4, 7, 6.0))):
        for i in range(n):
            x = cx + (i - (n - 1) / 2) * .62; h = h0 - abs(i - (n - 1) / 2) * .5 + rng.uniform(-.2, .2)
            cy(P, .26, h, (x, 6.4, .2), STEEL(.62, i), 8); P.add(at(cyl(.27, .6, 8, 0, .05), (x, 6.4, .2)), STEEL(.45))
            bx(P, (.24, .05, .02), (x, 7.2, -.07), IRON(.2), 0)
        bx(P, (n * .62 + .5, .5, 1.4), (cx, 6.4 + h0 + .3, .4), OAK(.4)); bx(P, (.4, h0 + .8, 1.2), (cx - n * .31 - .25, 6.4 + h0 / 2, .4), OAK(.36)); bx(P, (.4, h0 + .8, 1.2), (cx + n * .31 + .25, 6.4 + h0 / 2, .4), OAK(.36))
    bx(P, (6.0, 3.2, 2.0), (0, 1.6, -2.0), OAK(.34)); bx(P, (5.6, .2, 1.0), (0, 3.0, -2.8), PAPER(.85)); bx(P, (5.6, .2, .9), (0, 3.4, -2.5), PAPER(.82))
    bx(P, (5.8, .9, .2), (0, 3.65, -1.95), OAK(.38))                                                    # stop jamb on the console
    for i in range(10): cy(P, .1, .3, (-2.6 + i * .58, 3.7, -2.2), PAPER(.8) if i % 2 else S('brick', base=.36), 6, (90, 0, 0))
    bx(P, (5.0, .3, 1.2), (0, 2.0, -4.0), OAK(.42)); legs4(P, 4.8, 1.0, 1.9, .12, OAK(.3))
    return P


# ------------------------------------------------------------------ workshop / gunsmith
def workbench():
    """porter's steel-topped workbench: oak frame, steel top with a lip, a big vise, drawer, tool tray, oily rag, an
    iron clamp frame at one end (dressing only: the key jig gameplay was cut 2026-12-13); 10 long, top 3.4; the Gunsmith station"""
    P = Prop('Workbench'); L, D = 10.0, 3.2
    for x in (-L / 2 + .3, -1.5, L / 2 - .3):
        for z in (-D / 2 + .3, D / 2 - .3): bx(P, (.4, 3.2, .4), (x, 1.6, z), OAK(.32))
    bx(P, (L - .4, .3, D - .6), (0, .8, 0), OAK(.36)); bx(P, (L, .3, D), (0, 3.25, 0), OAK(.42))
    bx(P, (L + .1, .12, D + .1), (0, 3.45, 0), STEEL(.5)); bx(P, (L + .1, .3, .12), (0, 3.4, -D / 2 - .05), STEEL(.4))
    bx(P, (2.6, .9, .1), (1.4, 2.6, -D / 2 - .1), OAK(.46)); bx(P, (.6, .1, .1), (1.4, 2.6, -D / 2 - .2), BRASS(.5))
    vx = -3.4                                                          # vise
    bx(P, (1.2, .5, 1.0), (vx, 3.75, -1.2), IRON(.36)); bx(P, (1.2, .9, .4), (vx, 4.4, -1.6), IRON(.4)); bx(P, (1.2, .9, .4), (vx, 4.4, -.6), IRON(.4))
    cy(P, .1, 2.2, (vx, 4.2, -2.6), STEEL(.6), 6, (90, 0, 0)); cy(P, .07, 1.4, (vx - .7, 4.2, -2.7), STEEL(.66), 5, (0, 0, 90))
    bx(P, (3.0, .3, 1.4), (1.0, 3.66, .7), STEEL(.42))
    for k in range(4): bx(P, (.9, .12, .2), (.1 + k * .6, 3.9, .7), S(['steel', 'iron', 'brass', 'oak'][k], base=.5), .02, (0, 15 * k, 0))
    P.add(hull([V(x, 3.52, z) for x in (2.6, 3.6) for z in (-.5, .3)] + [V(3.0, 3.75, -.1)]), CANV(.5))
    jx = 3.9                                                            # clamp frame + plate (dressing)
    bx(P, (1.6, .2, 2.0), (jx, 3.62, .2), IRON(.3)); [bx(P, (.2, 1.6, .2), (jx + sx * .7, 4.4, .2 + sz * .8), IRON(.36)) for sx in (-1, 1) for sz in (-1, 1)]
    bx(P, (1.6, .25, 2.0), (jx, 5.2, .2), IRON(.34)); cy(P, .12, 1.0, (jx, 4.3, .2), BRASS(.5), 6)
    return P


def pegboard(seed=0, w=8.0, h=4.5):
    """tool pegboard (wall prop): board, hooks, painted tool outlines + hanging tools (hammer, saw, spanners, pliers)"""
    P = Prop('Pegboard_s%d' % seed); rng = random.Random(seed)
    bx(P, (w, h, .15), (0, h / 2, -.08), S('concrete', base=.6)); bx(P, (w + .2, .2, .25), (0, h, -.12), OAK(.4))
    x = -w / 2 + .6
    while x < w / 2 - .6:
        kind = rng.choice(['hammer', 'spanner', 'saw', 'pliers', 'empty'])
        y = rng.uniform(1.6, h - .8)
        P.add(at(cyl(.04, .3, 4), (x, y + .5, -.15), (90, 0, 0)), STEEL(.5))
        if kind == 'hammer': bx(P, (.12, 1.3, .1), (x, y - .1, -.25), OAK(.5)); bx(P, (.6, .2, .18), (x, y + .5, -.25), IRON(.35))
        elif kind == 'spanner': bx(P, (.14, 1.1, .05), (x, y, -.22), STEEL(.62)); P.add(at(ring_tube(V(0, 0, 0), .16, .05, 8, 3), (x, y + .6, -.22), (90, 0, 0)), STEEL(.6))
        elif kind == 'saw': P.add(hull([V(x - .25, y - 1.2, -.2), V(x + .25, y - 1.2, -.2), V(x - .3, y + .3, -.2), V(x + .25, y + .3, -.2), V(x, y - 1.2, -.24)]), STEEL(.7)); bx(P, (.5, .5, .15), (x, y + .5, -.24), OAK(.45))
        elif kind == 'pliers': P.add(tube([V(x - .15, y - .7, -.22), V(x, y + .2, -.22), V(x + .05, y + .5, -.22)], .05, 3, False, False), STEEL(.55)); P.add(tube([V(x + .15, y - .7, -.22), V(x, y + .2, -.22), V(x - .05, y + .5, -.22)], .05, 3, False, False), PAINT(.3))
        else: P.add(quad(.4, 1.1, 'z', -.17, x, y, True), S('concrete', base=.4))
        x += rng.uniform(.8, 1.3)
    return P


def parts_shelf(seed=0):
    """steel parts rack (wall prop): angle uprights, 4 shelves, tins, boxes, coiled wire, a jerrycan"""
    P = Prop('PartsShelf_s%d' % seed); rng = random.Random(seed); W, D, H = 5.0, 1.8, 7.0
    for x in (-W / 2, W / 2):
        for z in (-.1, -D + .1): bx(P, (.15, H, .15), (x, H / 2, z), STEEL(.42))
    for k in range(4):
        y = .4 + k * 2.0; bx(P, (W, .1, D), (0, y, -D / 2), STEEL(.5))
        x = -W / 2 + .4
        while x < W / 2 - .5:
            kind = rng.random(); w_ = rng.uniform(.5, 1.0)
            if kind < .4: cy(P, w_ * .35, w_ * .6, (x + w_ / 2, y + .05, -D / 2), S(rng.choice(['paint', 'steel', 'brass']), base=rng.uniform(.3, .5)), 8)
            elif kind < .8: hb = rng.uniform(.4, .9); bx(P, (w_, hb, D - .6), (x + w_ / 2, y + .05 + hb / 2 - .01, -D / 2), CANV(rng.uniform(.38, .55), int(x * 9)), .03)   # on the shelf
            x += w_ + .15
    P.add(at(ring_tube(V(0, 0, 0), .45, .12, 10, 4), (1.4, 2.65, -.9)), BRASS(.45))
    return P


# ------------------------------------------------------------------ pharmacy
def pharmacy_shelf(seed=0, w=8.0):
    """tall dispensary shelving (wall prop): oak, 6 shelves of brown + clear bottles, some knocked over, labels as card"""
    P = Prop('PharmShelf_s%d' % seed); rng = random.Random(seed); H, D = 9.0, 1.4
    bx(P, (w, H, .12), (0, H / 2, -.06), OAK(.34))
    for x in (-w / 2, w / 2): bx(P, (.2, H, D), (x, H / 2, -D / 2), OAK(.4))
    bx(P, (w + .3, .4, D + .2), (0, H + .2, -D / 2), OAK(.48))
    for k in range(6):
        y = .6 + k * 1.4; bx(P, (w - .2, .1, D - .1), (0, y, -D / 2), OAK(.46))
        x = -w / 2 + .35
        while x < w / 2 - .35:
            if rng.random() < .18: x += .5; continue
            r = rng.uniform(.13, .22); h = rng.uniform(.5, .9)
            if rng.random() < .1: cy(P, r, h, (x, y + .06 + r, -D / 2 + rng.uniform(-.2, .2)), GLASS(.4), 6, (90, rng.uniform(0, 90), 0))
            else: cy(P, r, h, (x, y + .05, -D / 2 + rng.uniform(-.2, .2)), S('glass', base=rng.choice([.25, .3, .55]), up=.1, jit=0) if rng.random() < .7 else S('brick', base=.4), 6)
            x += 2 * r + .08
    return P


def dispensary_counter():
    """pharmacy hatch counter with a steel grille (shutter half down), a ledger, bell; 10 long (wall-to-wall piece)"""
    P = Prop('DispensaryCounter'); L = 10.0
    bx(P, (L, 3.6, 2.0), (0, 1.8, 0), OAK(.34)); bx(P, (L + .3, .2, 2.4), (0, 3.7, 0), OAK(.5))
    for k in range(5): bx(P, (1.6, 2.4, .06), (-L / 2 + 1 + k * 2, 1.8, -1.02), OAK(.46, k))
    for k in range(int(L / .5) + 1): cy(P, .04, 5.0, (-L / 2 + k * .5, 3.8, .3), IRON(.4), 4)
    bx(P, (L, .2, .2), (0, 8.9, .3), IRON(.36))
    for j in range(5): bx(P, (L, .45, .05), (0, 6.6 + j * .47, .45), STEEL(.5, j))                   # shutter slats, half down
    bx(P, (1.2, .1, .9), (-2.0, 3.85, -.4), PAPER(.75)); P.add(at(lathe([(.3, 0), (.25, .2), (0, .3)], 8), (2.5, 3.8, -.5)), BRASS(.55))
    return P


def pill_spill(seed=0):
    """spilled pill bottles + loose pills + a split cardboard box on the floor"""
    P = Prop('PillSpill_s%d' % seed); rng = random.Random(seed)
    for k in range(7):
        r = rng.uniform(.13, .2); cy(P, r, rng.uniform(.5, .8), (rng.uniform(-1.6, 1.6), r, rng.uniform(-1.2, 1.2)), S('glass', base=rng.choice([.28, .5]), up=.1, jit=0), 6, (90, rng.uniform(0, 180), 0))
    for k in range(20): bx(P, (.1, .06, .1), (rng.uniform(-1.8, 1.8), .03, rng.uniform(-1.4, 1.4)), PAPER(.88), 0)
    P.add(hull([V(x, y, z) for x in (-.5, .5) for y in (0, .8) for z in (-.4, .4)] + [V(.9, .3, .3)]), CANV(.55))
    return P
