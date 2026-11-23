# Last Stop v2 prop kit, part 5: the world beyond the playable edge (round 3). Cheap on purpose: these are seen through
# fog at 30-200 studs. Deep-forest pines are crossed silhouette cards (opaque, no alpha), undergrowth is low blobs.
from ls_props4 import *
import ls_props4

def pine_card(seed=1, h=24.0):
    """deep-forest pine impostor: ONE jagged silhouette card (front + back faces), placed facing the map, dark needles
    darkening to the base, trunk strip. ~24 tris: the fog does the rest."""
    rng = random.Random(seed); P = Prop('PineCard_s%d' % seed)
    tiers = 3; outline = [(0, h)]
    for k in range(tiers):
        t = (k + 1) / tiers; y = h * (1 - .2 * 0 - .84 * t); r = t ** .9 * h * .2 + .4
        outline.append((r * rng.uniform(.9, 1.1), y)); outline.append((r * .45, y + h * .06))
    outline = outline[:-1] + [(.35, h * .12), (.35, -.4)]
    pts = outline + [(-x, y) for x, y in reversed(outline[1:])]
    for side in (1, -1):
        bm = bmesh.new(); vs = [bm.verts.new((x, y, 0)) for x, y in pts]
        c = bm.verts.new((0, h * .45, 0))
        for i in range(len(vs)):
            a_, b_ = vs[i], vs[(i + 1) % len(vs)]
            bm.faces.new((c, a_, b_) if side > 0 else (c, b_, a_))
        P.add(bm, SF(lambda c_, n: ('teal', .34 + .16 * min(1, max(0, c_.y) / h)), up=0))   # never a black cut-out at night
    return P

def bush(seed=1, r=1.6):
    """undergrowth clump: one squashed low-poly blob + a smaller one, dark green with a lighter top (~30 tris)"""
    rng = random.Random(seed); P = Prop('Bush_s%d' % seed)
    for k in range(2):
        rr = r * (1 if k == 0 else .6); x, z = (0, 0) if k == 0 else (r * .7, r * .3)
        pts = [V(x + math.cos(a) * rr * rng.uniform(.8, 1.1), y * rr * .7, z + math.sin(a) * rr * rng.uniform(.8, 1.1))
               for a in [i * math.tau / 5 for i in range(5)] for y in (-.1, .5)] + [V(x, rr * .95, z)]
        P.add(hull(pts), SF(lambda c, n: ('teal', .46 + .16 * max(0, n.y)), up=0))
    return P

def wall_pack():
    """wall-pack security lamp: steel housing, sloped visor, sodium lens (glow); origin = back centre on the wall"""
    P = Prop('WallPackLamp')
    B(P, (1.2, .8, .6), (0, 0, -.3), 'steel', .05, base=.4)
    P.add(at(prism_z([(-.6, .4), (.6, .4), (.6, .5), (-.6, .62)], -.75, 0), (0, 0, 0)), S('steel', base=.35, up=.1, jit=0))
    g = box((.9, .45, .06), 0); at(g, (0, -.05, -.63)); P.gadd(g, 'sodium')
    return P

def dead_tree(seed=1, h=18.0):
    """bare dead tree: leaning trunk + 4 crooked limbs (4-sided tubes), grey-brown"""
    rng = random.Random(seed); P = Prop('DeadTree_s%d' % seed)
    lean = V(rng.uniform(-.08, .08), 1, rng.uniform(-.08, .08))
    top = V(lean.x * h, h, lean.z * h)
    T(P, [V(0, -.4, 0), V(top.x * .5, h * .5, top.z * .5), top], .45, 'wood', 4)
    for k in range(4):
        t = rng.uniform(.4, .85); a = rng.uniform(0, math.tau); L = h * rng.uniform(.18, .32)
        b0 = V(top.x * t, h * t, top.z * t)
        b1 = b0 + V(math.cos(a) * L * .6, L * .5, math.sin(a) * L * .6)
        b2 = b1 + V(math.cos(a + .5) * L * .4, L * .35, math.sin(a + .5) * L * .4)
        T(P, [b0, b1, b2], .16, 'wood', 3)
    return P

def rock(seed=1, r=1.8):
    rng = random.Random(seed); P = Prop('Rock_s%d' % seed)
    pts = [V(math.cos(a) * r * rng.uniform(.7, 1.15), rng.uniform(-.4, r * .8), math.sin(a) * r * rng.uniform(.7, 1.15)) for a in [i * math.tau / 7 for i in range(7)]]
    pts += [V(rng.uniform(-.3, .3), r * rng.uniform(.8, 1.1), rng.uniform(-.3, .3))]
    P.add(hull(pts), SF(lambda c, n: ('concrete', .22 + .15 * max(0, n.y)), up=0))
    return P

def billboard(seed=1, W=24.0, H=10.0):
    """roadside billboard: steel I-beam legs + catwalk + frame, a peeling printed face (atlas print), one panel torn"""
    rng = random.Random(seed); P = Prop('Billboard_s%d' % seed); y0 = 14.0
    for x in (-W / 3, W / 3): B(P, (.8, y0 + 1, .8), (x, (y0 + 1) / 2 - .5, 0), 'steel', .03, base=.35)
    B(P, (W + .6, H + .6, .5), (0, y0 + H / 2, .3), 'steel', .03, base=.3)
    B(P, (W, .2, 1.6), (0, y0 - .2, -.8), 'steel', .02, base=.4)                              # catwalk
    T(P, [V(-W / 2, y0 + .9, -1.5), V(W / 2, y0 + .9, -1.5)], .05, 'steel', 4)
    for k in range(3):                                                                    # three print panels, one torn away
        if k == 1 and seed % 2: continue
        x0 = -W / 2 + k * W / 3; q = quad(W / 3 - .1, H, 'z', .02, x0 + W / 6, y0 + H / 2)
        P.glow.setdefault('print', MB()).add(q, ls_props4._baked(q, planar_uv(PRINTS[seed % 4], (0, 1), (1, 1), -W / 2, W / 2, y0, y0 + H)))   # one picture per board
    for k in range(2): P.add(at(box((.2, 3, .3), 0), (rng.uniform(-W / 2, W / 2), y0 + H + .8, 0), (0, 0, rng.uniform(-30, 30))), S('steel', base=.35, up=0, jit=0))
    return P

def sign_tower(seed=1, h=42.0):
    """highway gas-station sign: tall steel pole, two-sided lit box sign (glow, half the tubes dead), price board below"""
    P = Prop('SignTower_s%d' % seed)
    T(P, [V(0, -.5, 0), V(0, h - 6, 0)], .7, 'steel', 8)
    B(P, (9, 7, 1.6), (0, h - 3, 0), 'red', .08, base=.45)
    for sd in (-1, 1):
        P.add(quad(8.2, 6.2, 'z', sd * .82, 0, h - 3, flip=sd > 0), S('cream', base=.35, up=0, jit=0))
        g = box((7.6, .25, .08), 0); at(g, (0, h - 1.2, sd * .9)); P.gadd(g, 'sodium')
    B(P, (7, 3.5, 1.0), (0, h - 9, 0), 'steel', .05, base=.35)
    for sd in (-1, 1):
        for k in range(3): P.add(quad(6.2, .7, 'z', sd * .52, 0, h - 8 + k * -1.0 + .2, flip=sd > 0), S('cream', base=.45, up=0, jit=0))
    B(P, (2.4, 1.2, 2.4), (0, .6, 0), 'concrete', .05, base=.45)
    return P

def cruiser(seed=1):
    """crashed police cruiser: the sedan body in black/white, light bar on the roof (red/blue glow), push bar, doors
    flung open, one flat"""
    P = ls_props3.car('sedan', 'rubber', 50 + seed, 1, 1); P.name = 'Cruiser_s%d' % seed
    for zs in (-1, 1):                                                                     # white doors band
        for sx in (-1, 1): P.add(quad(5.4, 1.3, 'x', sx * 3.12, zs * 1.2 + .4, 1.85, flip=sx < 0), S('cream', base=.85, up=0, jit=0))
    B(P, (3.6, .35, .9), (0, 4.95, .3), 'steel', .04, base=.35)
    for sx, key in ((-1, 'emerg'), (1, 'emergB')):
        g = box((1.6, .3, .7), .04); at(g, (sx * .9, 5.2, .3)); P.gadd(g, 'emerg' if sx < 0 else 'neon')
    B(P, (5.6, .25, .25), (0, 1.3, -8.9), 'steel', .03, base=.4)                              # push bar
    for x in (-2, 2): B(P, (.25, 1.4, .25), (x, 1.1, -8.7), 'steel', .03, base=.4)
    door = Sub(); door.add(at(box((.18, 1.8, 3.4), .04), (0, 1.9, -1.7)), S('rubber', base=.4, up=.1, jit=0))
    door.add(quad(1.6, 1.0, 'x', -.1, -1.7, 2.6), S('rubber', base=.15, up=0, jit=0))
    door.emit(P, (3.1, 0, -2.4), [(0, -55, 0)])
    return P

def luggage(seed=1):
    """abandoned suitcase + duffel + backpack, one suitcase burst open with clothes"""
    rng = random.Random(seed); P = Prop('Luggage_s%d' % seed)
    B(P, (2.2, .8, 1.5), (0, .4, 0), rng.choice(['blue', 'red', 'teal']), .1, base=.35)
    P.add(at(box((2.2, .1, 1.5), .03), (-.1, 1.0, -1.1), (-70, 0, 0)), S('blue', base=.3, up=.1, jit=0))  # lid flung open
    for k in range(4): P.add(at(box((rng.uniform(.6, 1.1), .08, rng.uniform(.5, .9)), .04), (rng.uniform(-1.5, 1.5), .04, rng.uniform(-1.8, -.6)), (0, rng.uniform(0, 90), 0)), S(rng.choice(['cream', 'red', 'yellow']), base=.5, up=0, jit=.05))
    P.add(at(cyl(.55, 2.0, 8), (0, 0, 0), (0, 0, 90)), S('teal', base=.3, up=.1, jit=0)) if False else None
    duf = lathe([(.0, -1.0), (.5, -.9), (.6, 0), (.5, .9), (0, 1.0)], 8); at(duf, (0, 0, 0), (0, 0, 90)); at(duf, (1.8, .55, .9)); P.add(duf, S('rubber', base=.35, up=.1, jit=0), True)
    B(P, (.9, 1.2, .5), (-1.9, .5, .8), 'red', .12, base=.3)
    return P

def flare(seed=1):
    """burning road flare: red stick lying on the ground, glowing tip (Lane B / BuildLevel2 adds the light + sparks)"""
    P = Prop('Flare_s%d' % seed)
    s = cyl(.08, 1.0, 6); at(s, (0, 0, 0), (0, 0, 90)); at(s, (0, .09, 0)); P.add(s, S('red', base=.5, up=.1, jit=0), True)
    g = cyl(.09, .2, 6); at(g, (0, 0, 0), (0, 0, 90)); at(g, (-.55, .09, 0)); P.gadd(g, 'emerg')
    return P
