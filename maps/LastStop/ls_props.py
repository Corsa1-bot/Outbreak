# Last Stop v2 prop kit, part 1: the convenience store (Z1). Real fixtures at real scale (1 stud ~ 1 ft), see REFERENCES.md.
# Every prop: origin bottom centre, front -Z. Wall props: back on z = 0, face toward -z.
# Lean: faces on the floor / against walls are not built; product detail = label quads, not geometry.
from ls_kit import *
import math, random

PROD_COLS = ['red', 'blue', 'yellow', 'teal', 'cream', 'red', 'blue', 'yellow']

# ------------------------------------------------------------------ products
def product(s, rng, kind, x, y, z, col, face=-1, tip=False):
    """one product facing on a shelf at (x, y, z); face = -1 front toward -z, +1 toward +z. Lean: no bevels, no bottoms."""
    rot = (0, 0 if face < 0 else 180, 0); lift = 0.0
    if tip: rot = (0, rng.uniform(-60, 60), 90); lift = .12
    sub = Sub()
    if kind == 'box':           # cereal / snack box: carton + label band + price sticker
        w, h, d = rng.uniform(.34, .48), rng.uniform(.6, .95), rng.uniform(.18, .26)
        sub.add(drop_bottom(at(box((w, h, d), 0), (0, h / 2, 0))), S(col, base=.52, up=.2, jit=.05, seed=rng.randint(0, 99)))
        sub.add(quad(w * .8, h * .34, 'z', -d / 2 - .006, 0, h * .55), S(rng.choice(['cream', 'yellow', 'red']), base=.75, up=0, jit=0))
    elif kind == 'bottle':      # soda bottle: 5-sided lathe, label band by height, cap
        r = rng.uniform(.1, .13); h = rng.uniform(.75, 1.0)
        b = lathe([(r, 0), (r, h * .58), (r * .34, h * .84), (r * .34, h), (0, h)], 5)
        sub.add(b, SF(lambda c, n, h=h, col=col: (col, .55) if h * .15 < c.y < h * .5 else ((col, .4) if c.y > h * .9 else ('glass', .62)), up=.15), True)
    elif kind == 'can':
        r = .11; h = .4
        sub.add(lathe([(r, 0), (r, h - .04), (r * .8, h), (0, h)], 5), S(col, base=.58, up=.25, jit=0), True)
    elif kind == 'bag':         # chip bag: pillow hull
        w, h = rng.uniform(.4, .55), rng.uniform(.55, .8)
        pts = [V(sx * w / 2 * k, h * t, sz * .12 * (1 - abs(t - .5) * 1.4) * k) for t in (.02, .5, .98) for sx in (-1, 1) for sz in (-1, 1) for k in (1, .8)]
        sub.add(hull(pts), S(col, base=.55, up=.25, jit=.06, seed=rng.randint(0, 99)))
        sub.add(quad(w * .55, h * .3, 'z', -.13, 0, h * .55), S('cream', base=.85, up=0, jit=0))
    elif kind == 'jug':         # milk / juice jug
        w = .32; h = .78
        sub.add(drop_bottom(at(box((w, h, w), 0), (0, h / 2, 0))), S('cream', base=.82, up=.15, jit=0))
        sub.add(at(cyl(.07, .1, 5), (0, h, 0)), S(col, base=.5, up=.2, jit=0))
        sub.add(quad(w * .8, h * .35, 'z', -w / 2 - .006, 0, h * .45), S(col, base=.55, up=0, jit=0))
    sub.emit(s, (x, y + lift, z), [rot])
    return {'box': .5, 'bottle': .3, 'can': .26, 'bag': .56, 'jug': .38}[kind]

def stock_shelf(s, rng, x0, x1, y, zc, face=-1, kinds=('box', 'bag', 'box', 'bottle'), fill=.86, depth_rows=1, dz=.35):
    """fill a shelf from x0 to x1 with facing groups (2-4 of one product), random gaps; zc = row centre"""
    x = x0 + .08
    while x < x1 - .3:
        kind = rng.choice(kinds); col = rng.choice(PROD_COLS); n = rng.randint(2, 4)
        for _ in range(n):
            if x > x1 - .3: break
            if rng.random() > fill:               # looted gap
                x += .45; continue
            for r in range(depth_rows):
                tip = rng.random() < .05 and r == 0
                w = product(s, rng, kind, x + .22, y, zc + face * (-r * dz), col, face, tip)
            x += w + .04

# ------------------------------------------------------------------ gondola
def gondola(sections=3, h=5.2, double=True, seed=1, endcaps=True, looted=.8):
    """island / wall gondola: base decks + kick plates, slotted back panel on uprights, 3 shelves with lip + price
    channel + tags, top cap rail, end caps (double runs). Length = sections x 4 along X, front toward -Z."""
    rng = random.Random(seed); L = sections * 4.0
    P = Prop('Gondola%d%s_s%d' % (sections, 'D' if double else 'W', seed))
    sides = (-1, 1) if double else (-1,)
    spine = .12
    # spine: back panel per side (light steel, "pegboard"), uprights at the section joints, top cap rail
    for sd in sides:
        z = sd * (spine / 2 + .03)
        P.add(at(box((L, h - .5, .06), 0), (0, .5 + (h - .5) / 2, z)), S('steel', base=.78, up=.05, jit=.02))
        for k in range(sections):          # slot rows (pegboard read) as thin dark seams
            for yy in (1.4, 2.5, 3.6, 4.7):
                if yy < h - .2: P.add(quad(3.7, .03, 'z' if sd < 0 else 'z', sd * (spine / 2 + .065), -L / 2 + 2 + k * 4, yy, flip=sd > 0), S('steel', base=.45, up=0, jit=0))
    for k in range(sections + 1):
        x = -L / 2 + k * 4
        B(P, (.14, h, spine + .2), (x, h / 2, 0), 'steel', .02, base=.4)
    B(P, (L + .1, .12, spine + .3), (0, h + .06, 0), 'steel', .03, base=.55)
    # base deck, kick plate, shelves (lip + price channel + tags), stock
    shelves = [1.75, 2.85, 3.95] if h > 4.5 else [1.75, 2.85]
    for sd in sides:
        dk = 1.55
        zc = sd * (spine / 2 + dk / 2 + .05)
        P.add(drop_bottom(at(box((L, .5, dk), .02), (0, .25, zc))), S('steel', base=.35, up=.05, jit=.02))          # base
        P.add(quad(L, .42, 'z', sd * (spine / 2 + dk + .052), 0, .25, flip=sd > 0), S('rubber', base=.55, up=0, jit=0))  # kick plate
        stock_shelf(P, rng, -L / 2, L / 2, .5, sd * (spine / 2 + dk - .35), sd, fill=looted, depth_rows=1)
        for i, y in enumerate(shelves):
            d = 1.35 - .12 * i; zf = sd * (spine / 2 + d + .05)
            P.add(at(box((L - .1, .07, d), 0), (0, y, sd * (spine / 2 + d / 2 + .05))), S('steel', base=.62, up=.2, jit=0))
            P.add(at(box((L - .1, .2, .05), 0), (0, y + .02, zf)), S('steel', base=.7, up=.2, jit=0))                    # lip
            P.add(quad(L - .3, .1, 'z', zf + sd * .03, 0, y + .03, flip=sd > 0), S('cream', base=.88, up=0, jit=0))     # price channel
            for k in range(sections):
                x = -L / 2 + 2 + k * 4
                for t in range(3):
                    if rng.random() < .7:
                        P.add(quad(.22, .08, 'z', zf + sd * .036, x - 1.4 + t * 1.3 + rng.uniform(-.2, .2), y + .03, flip=sd > 0), S('yellow', base=.8, up=0, jit=0))
                # brackets under the shelf
            stock_shelf(P, rng, -L / 2, L / 2, y + .035, sd * (spine / 2 + d * .55), sd, fill=looted, depth_rows=1)
    # end caps: 3-ft wide panel facing +-X with 3 shelves of stock
    if endcaps:
        dep = (spine / 2 + 1.6) * (2 if double else 1)
        zc0 = 0 if double else -(spine / 2 + 1.6) / 2
        for ex in (-1, 1):
            x = ex * (L / 2 + .55)
            B(P, (1.1, .5, dep), (x, .25, zc0), 'steel', .02, base=.35)
            B(P, (.06, h - .5, dep), (ex * (L / 2 + .07), .5 + (h - .5) / 2, zc0), 'steel', .01, base=.7)
            for y in [.5] + shelves[:2]:
                if y > .6: B(P, (1.0, .07, dep), (x, y, zc0), 'steel', .01, base=.62)
                sub = Sub()
                stock_shelf(sub, rng, -dep / 2, dep / 2, y + .035, -.15, -1, kinds=('box', 'bag', 'can'), fill=looted)
                sub.emit(P, (x, 0, zc0), [(0, -90 * ex, 0)])
            import ls_props4 as _p4                                         # printed header card (atlas picture)
            q = quad(dep * .8, .8, 'x', ex * (L / 2 + .105), zc0, h - .6, flip=ex < 0)
            P.glow.setdefault('print', _p4.MB()).add(q, _p4._baked(q, _p4.planar_uv(_p4.PRINTS[(seed + ex) % 4], (2, -ex), (1, 1), zc0 - dep * .4 if ex < 0 else -zc0 - dep * .4, zc0 + dep * .4 if ex < 0 else -zc0 + dep * .4, h - 1.0, h - .2)))
    return P

# ------------------------------------------------------------------ walk-in cooler doors
def cooler_bank(doors=4, seed=3, dead=(2,)):
    """reach-in cooler wall section: aluminium frame, glass doors with vertical bar handles, LED strip on every mullion,
    5 wire shelves of drinks behind, kick base, blank header panel. Back at z = 0 (walk-in box behind), face -z."""
    rng = random.Random(seed); DW = 2.5; W = doors * DW + .2; DH = 6.7; y0 = .45
    P = Prop('CoolerBank%d_s%d' % (doors, seed))
    zf = -3.0                                                        # door plane (3 ft deep box behind)
    P.add(drop_bottom(at(box((W, y0, .5), .02), (0, y0 / 2, zf + .2))), S('rubber', base=.5, up=.05, jit=0))      # kick base
    P.add(at(box((W + .4, 1.5, 3.2), .03), (0, y0 + DH + .2 + .75, zf + 1.55)), S('steel', base=.55, up=.1, jit=.02))  # header box
    P.add(quad(W, 1.1, 'z', zf - .06, 0, y0 + DH + .95), S('cream', base=.7, up=0, jit=0))                          # blank header sign face
    # interior: back + side walls (dark), shelves + drinks
    P.add(quad(W, DH, 'z', -.02, 0, y0 + DH / 2, flip=True), S('steel', base=.25, up=0, jit=0))
    for sx in (-1, 1): P.add(quad(3.0, DH, 'x', sx * W / 2, zf / 2, y0 + DH / 2, flip=sx > 0), S('steel', base=.3, up=0, jit=0))
    P.add(quad(W, 3.0, 'y', y0, 0, zf / 2), S('steel', base=.3, up=0, jit=0))
    for i in range(4):
        y = y0 + .15 + i * 1.62
        for d in range(doors):
            x = -W / 2 + .1 + DW * (d + .5)
            P.add(quad(DW - .1, 2.4, 'y', y, x, -1.5), S('steel', base=.5, up=0, jit=0))              # wire shelf
            P.add(at(box((DW - .1, .06, .04), 0), (x, y + .03, -2.7)), S('steel', base=.65, up=.1, jit=0))
            stock_shelf(P, rng, x - DW / 2 + .05, x + DW / 2 - .05, y + .01, -2.45, -1, kinds=('bottle', 'bottle', 'jug', 'can'),
                        fill=.45 if d in dead else .6, depth_rows=1)
    # frame: mullions + rails (aluminium), doors (glass), handles, LED strips (glow)
    for d in range(doors + 1):
        x = -W / 2 + .1 + d * DW
        B(P, (.2, DH, .25), (x, y0 + DH / 2, zf), 'steel', .02, base=.72, up=.1)
        if d not in dead or d == 0: glowbox(P, (.05, DH - .4, .04), (x, y0 + DH / 2, zf + .14), 'cooler')
    for y in (y0 + .05, y0 + DH):
        B(P, (W, .2, .25), (0, y, zf), 'steel', .02, base=.72, up=.1)
    for d in range(doors):
        x = -W / 2 + .1 + DW * (d + .5); hx = x + (DW / 2 - .35) * (1 if d % 2 else -1)
        ajar = d == doors - 1
        g = Sub()
        g.add(at(quad(.35, DH - .6, 'z', -.01, 0, DH / 2), (0, 0, 0), (0, 0, 0)), S('glass', base=.75, up=0, jit=0))   # glare streak
        for yy in (.12, DH - .12): g.add(at(box((DW - .2, .14, .1), .01), (0, yy, .02)), S('steel', base=.7, up=.1, jit=0))
        for xx in (-(DW / 2 - .1), DW / 2 - .1): g.add(at(box((.12, DH - .2, .1), .01), (xx, DH / 2, .02)), S('steel', base=.7, up=.1, jit=0))
        hxl = (DW / 2 - .35) * (1 if d % 2 else -1)
        g.add(at(box((.08, 3.6, .08), .02), (hxl, DH / 2 + .2, -.22)), S('steel', base=.85, up=.1, jit=0))
        for yy in (DH / 2 - 1.5, DH / 2 + 1.9): g.add(at(box((.06, .06, .2), 0), (hxl, yy, -.12)), S('steel', base=.6, up=.1, jit=0))
        if ajar:      # swung open 35 deg about its hinge edge
            hinge = -(DW / 2 - .1) * (1 if d % 2 else -1)
            g2 = Sub(); [g2.items.append(it) for it in g.items]
            for bm, sh, sm in g2.items: at(bm, (-hinge, 0, 0))
            g2.emit(P, (x + hinge, y0 + .05, zf - .15), [(0, 35 if d % 2 else -35, 0)])
        else:
            g.emit(P, (x, y0 + .05, zf - .15))
    return P

def glowbox(P, size, loc, key, rot=(0, 0, 0)):
    b = box(size, 0); at(b, loc, rot); P.gadd(b, key)

# ------------------------------------------------------------------ checkout counter
def checkout(seed=5):
    """L counter beside the door, 3.5 high, laminate top with a bullnose edge, panelled front, kick base; lottery case,
    register + cash drawer, card reader on a stalk, impulse racks, roller grill under a sneeze guard. Front (-z) = customers."""
    rng = random.Random(seed); P = Prop('Checkout_s%d' % seed)
    L, D, H = 9.0, 2.6, 3.5
    P.add(drop_bottom(at(box((L, .35, D - .3), .02), (0, .175, .15))), S('rubber', base=.5, up=0, jit=0))                 # kick
    P.add(at(box((L, H - .45, D - .2), .03), (0, .35 + (H - .45) / 2, .1)), S('cream', base=.55, up=.1, jit=.02))         # body
    for k in range(6):                                                                                                   # front panels
        x = -L / 2 + .75 + k * 1.5
        P.add(at(box((1.32, H - 1.0, .06), .02), (x, .35 + (H - .45) / 2, -D / 2 + .08)), S('laminate', base=.5, up=.05, jit=.03, seed=k))
        P.add(quad(1.0, .06, 'z', -D / 2 + .04, x, H - .5), S('steel', base=.75, up=0, jit=0))
    P.add(at(box((L + .3, .14, D + .2), .06), (0, H - .03, 0)), S('laminate', base=.62, up=.15, jit=.02))                 # top
    P.add(at(prism_x([(-.07, -.07), (.07, -.07), (.07, .07), (-.07, .07)], -L / 2 - .15, L / 2 + .15), (0, H - .03, -D / 2 - .14)), S('steel', base=.7, up=.2, jit=0))  # bullnose trim
    # lottery case (glass top, ticket rows)
    lx = -2.2
    P.add(at(box((2.6, .5, 1.4), .02), (lx, H + .3, -.3)), S('steel', base=.5, up=.1, jit=0))
    P.add(quad(2.4, 1.2, 'y', H + .56, lx, -.3), S('glass', base=.5, up=0, jit=0))
    for k in range(3): P.add(quad(.25, 1.2, 'y', H + .565, lx - .8 + k * .35, -.3), S('glass', base=.85, up=0, jit=0))
    for k in range(3):                                                                                                  # staff side: open cubbies
        x = -L / 2 + 1.5 + k * 3
        P.add(quad(2.6, 2.2, 'z', D / 2 + .01, x, 1.6, flip=True), S('rubber', base=.35, up=0, jit=0))
        P.add(at(box((2.6, .08, .6), 0), (x, 1.6, D / 2 - .2)), S('laminate', base=.5, up=.2, jit=0))
        for j in range(3): B(P, (.6, .5, .5), (x - .8 + j * .8, 1.9 + (j % 2) * .02, D / 2 - .3), rng.choice(['cream', 'laminate', 'blue']), 0, base=.55)
    for r in range(3):
        for c in range(6):
            P.add(quad(.32, .28, 'y', H + .54, lx - 1.0 + c * .4, -.7 + r * .38), S(rng.choice(['yellow', 'blue', 'red', 'teal']), base=.65, up=0, jit=0))
    # register: drawer, body, screen on a hinge, keypad; card reader on a stalk
    rx = 1.0
    B(P, (1.6, .3, 1.4), (rx, H + .2, .1), 'rubber', .03, base=.45)
    B(P, (1.2, .45, 1.0), (rx, H + .55, .15), 'rubber', .04, base=.5)
    P.add(at(box((1.0, .7, .08), .03), (rx, H + 1.1, .55), (-18, 0, 0)), S('rubber', base=.4, up=.1, jit=0))
    P.add(at(box((.86, .55, .02), 0), (rx, H + 1.1, .5), (-18, 0, 0)), S('glass', base=.3, up=0, jit=0))
    for i in range(3):
        for j in range(4): P.add(quad(.16, .12, 'y', H + .785, rx - .3 + j * .2, -.1 + i * .16), S('steel', base=.75, up=0, jit=0))
    T(P, [V(2.6, H, -.6), V(2.6, H + .5, -.6), V(2.55, H + .8, -.75)], .04, 'steel', 6)
    P.add(at(box((.35, .5, .12), .03), (2.55, H + .95, -.8), (-30, 0, 0)), S('rubber', base=.5, up=.1, jit=0))
    P.add(at(box((.26, .14, .02), 0), (2.55, H + 1.07, -.86), (-30, 0, 0)), S('glass', base=.4, up=0, jit=0))
    # impulse racks (candy/gum tiers) at the front edge
    for ix in (-3.8, 3.4):
        for t in range(3):
            B(P, (1.1, .05, .35), (ix, H + .1 + t * .28, -1.05 + t * .25), 'steel', .01, base=.6)
            for c in range(4):
                B(P, (.22, .18, .28), (ix - .4 + c * .27, H + .2 + t * .28, -1.05 + t * .25), rng.choice(PROD_COLS), .01, base=.6, up=.25, seed=c)
        for sx in (-.55, .55): B(P, (.04, .9, .9), (ix + sx, H + .45, -.75), 'steel', .01, base=.5)
    # roller grill under a sneeze guard
    gx = -L / 2 + .9
    B(P, (1.6, .55, 1.2), (gx, H + .3, .2), 'steel', .03, base=.7, up=.15)
    for r in range(7):
        T(P, [V(gx - .65, H + .62, -.2 + r * .13), V(gx + .65, H + .62, -.2 + r * .13)], .045, 'steel' if r % 3 else 'laminate', 6)
    P.add(at(prism_x([(-.55, 0), (.55, 0), (.55, .06), (-.3, .65), (-.36, .65)], gx - .8, gx + .8), (0, H + .62, .2)), S('glass', base=.6, up=.1, jit=0))
    return P

def cig_wall(seed=6, W=10.0):
    """overhead + back-wall tobacco/merch rack behind the counter: steel frame, pusher rows of small packs, blank header,
    lower cabinet with doors. Back at z = 0, face -z."""
    rng = random.Random(seed); P = Prop('CigWall_s%d' % seed)
    B(P, (W, 3.0, 1.8), (0, 1.5, -.9), 'laminate', .03, base=.45)                                   # lower cabinet
    for k in range(5):
        x = -W / 2 + 1 + k * 2
        P.add(at(box((1.85, 2.4, .05), .02), (x, 1.55, -1.82)), S('laminate', base=.55, up=.05, jit=.03, seed=k))
        B(P, (.05, .5, .08), (x + .7, 1.9, -1.88), 'steel', .01, base=.8)
    B(P, (W + .1, .12, 1.9), (0, 3.06, -.95), 'laminate', .03, base=.62)
    B(P, (W, 4.6, .15), (0, 3.1 + 2.3, -.07), 'steel', .02, base=.35)                               # back panel
    rows = 6
    for r in range(rows):
        y = 3.4 + r * .7
        B(P, (W, .05, .9), (0, y, -.5), 'steel', .01, base=.55)
        B(P, (W, .14, .03), (0, y + .06, -.96), 'steel', .01, base=.7)
        x = -W / 2 + .15
        while x < W / 2 - .2:
            col = rng.choice(['red', 'cream', 'blue', 'yellow', 'teal', 'cream'])
            n = rng.randint(3, 6)
            for _ in range(n):
                if x > W / 2 - .2: break
                if rng.random() < .88:
                    P.add(drop_bottom(at(box((.26, .4, .55), 0), (x + .13, y + .23, -.62)), y + .03), S(col, base=.55, up=.2, jit=.05, seed=rng.randint(0, 50)))
                x += .29
    P.add(at(box((W + .3, .9, .4), .03), (0, 3.1 + 4.6 + .45, -.25)), S('red', base=.5, up=.1, jit=0))   # header
    P.add(quad(W - .4, .6, 'z', -.46, 0, 3.1 + 4.6 + .45), S('cream', base=.75, up=0, jit=0))            # blank sign face
    return P

def coffee_station(seed=7):
    """3-brewer coffee bar on a laminate cabinet: brewers with pots on warmers, cup towers, lid caddy, creamer bowl."""
    rng = random.Random(seed); P = Prop('Coffee_s%d' % seed); W, D, H = 6.0, 2.2, 3.0
    B(P, (W, H - .3, D), (0, .3 + (H - .3) / 2, -D / 2), 'laminate', .03, base=.5)
    P.add(drop_bottom(at(box((W - .2, .3, D - .2), 0), (0, .15, -D / 2 + .1))), S('rubber', base=.5, up=0, jit=0))
    for k in range(3): P.add(at(box((1.85, H - .6, .05), .02), (-W / 2 + 1 + k * 2, .3 + (H - .3) / 2, -D - .02)), S('laminate', base=.6, up=0, jit=.03, seed=k))
    B(P, (W + .2, .12, D + .15), (0, H + .06, -D / 2), 'cream', .04, base=.72)
    for i in range(3):
        x = -1.9 + i * 1.3
        B(P, (1.0, 2.2, .9), (x, H + .12 + 1.1, -.55), 'steel', .03, base=.35)            # brewer tower
        B(P, (1.0, .25, 1.4), (x, H + .12 + 2.05, -.8), 'steel', .03, base=.45)            # brew head
        B(P, (.9, .08, 1.0), (x, H + .16, -.95), 'rubber', .01, base=.5)                   # warmer plate
        sub = Sub(); sub.add(lathe([(0, 0), (.24, 0), (.3, .25), (.26, .55), (.14, .7), (.18, .78), (0, .78)], 8), S('glass', base=.45, up=.2, jit=0), True)
        sub.add(at(cyl(.2, .14, 8), (0, .7, 0)), S('rubber', base=.4, up=.2, jit=0))
        sub.add(at(box((.06, .35, .2), .02), (.32, .45, 0)), S('rubber', base=.4, up=.2, jit=0))
        sub.emit(P, (x, H + .2, -1.05))
        glowbox(P, (.12, .05, .02), (x + .3, H + 2.0, -1.51), 'display')
    for c in range(3):           # cup towers
        x = 2.3 + (c - 1) * .3
        P.add(at(cyl(.13, .9 + c * .15, 8, 0, .16), (x, H + .12, -.6 - (c % 2) * .3)), S('cream', base=.85, up=.2, jit=0), True)
    B(P, (1.2, .35, .6), (-2.5, H + .3, -1.6), 'rubber', .02, base=.45)                    # lid caddy
    for k in range(4): B(P, (.24, .05, .24), (-2.9 + k * .27, H + .5, -1.6), 'cream', 0, base=.8)
    return P

def slush_machine():
    """2-bowl frozen drink machine: stainless base, clear domed bowls with coloured slush, drip tray, lit top lid"""
    P = Prop('Slush'); B(P, (2.0, 1.2, 1.7), (0, .6, 0), 'steel', .04, base=.6, up=.15)
    for i, col in enumerate(('red', 'blue')):
        x = -.5 + i
        sub = Sub()
        sub.add(lathe([(.42, 0), (.45, .3), (.45, .95), (.3, 1.0), (0, 1.0)], 10), S(col, base=.62, up=.25, jit=0), True)        # slush seen through
        sub.add(lathe([(.45, .95), (.45, 1.25), (.38, 1.45), (0, 1.5)], 10), S('glass', base=.7, up=.2, jit=0), True)            # clear dome
        sub.add(at(cyl(.47, .08, 10), (0, .95, 0)), S('steel', base=.8, up=.2, jit=0), True)
        sub.emit(P, (x, 1.2, -.05))
        B(P, (.24, .3, .3), (x, 1.0, -.95), 'rubber', .04, base=.4)
        P.gadd(at(box((.5, .18, .5), .02), (x, 2.75, -.05)), 'display')
    B(P, (1.9, .1, .5), (0, .55, -1.0), 'steel', .02, base=.4)
    return P

def ice_chest():
    """outdoor ice merchandiser: insulated white box, 2 lift lids, kick base, compressor grille, blank front panel"""
    P = Prop('IceChest'); W, H, D = 5.0, 4.2, 2.4
    B(P, (W, .3, D - .2), (0, .15, 0), 'rubber', .02, base=.5)
    B(P, (W, H - .3, D), (0, .3 + (H - .3) / 2, 0), 'cream', .1, base=.85, up=.1, jit=.03)
    for x in (-W / 4, W / 4):
        B(P, (W / 2 - .2, .18, D + .05), (x, H + .05, 0), 'cream', .06, base=.78)
        B(P, (.8, .12, .12), (x, H - .3, -D / 2 - .1), 'steel', .03, base=.6)
    P.add(quad(W - .8, 1.6, 'z', -D / 2 - .01, 0, 2.4), S('blue', base=.55, up=0, jit=0))
    for k in range(8): P.add(quad(.9, .05, 'z', -D / 2 - .01, W / 2 - .7, .55 + k * .1), S('rubber', base=.3, up=0, jit=0))
    return P

def troffer(dead=False, hanging=False):
    """2 x 4 ft recessed fluorescent troffer: steel housing, prismatic lens (glow tube), end caps. Built hanging from y 0
    downward (origin = ceiling plane). hanging = one end dropped on its chains."""
    P = Prop('Troffer%s%s' % ('_dead' if dead else '', '_hang' if hanging else ''))
    sub = Sub()
    sub.add(at(box((2.0, .3, 4.0), .02), (0, -.15, 0)), S('steel', base=.75, up=0, jit=0))
    if dead: sub.add(quad(1.8, 3.8, 'y', -.31, 0, 0, flip=True), S('steel', base=.4, up=0, jit=0))
    else:
        b = box((1.75, .02, 3.75), 0); at(b, (0, -.31, 0)); sub.gadd(b, 'tube')
    for z in (-1.0, 0, 1.0): sub.add(at(box((1.8, .03, .04), 0), (0, -.33, z)), S('steel', base=.85, up=0, jit=0))
    if hanging:
        sub.emit(P, (0, -1.3, 1.6), [(38, 0, 0)])
        for x in (-.9, .9): T(P, [V(x, 0, 0), V(x, -1.2, -.05)], .02, 'steel', 4)
    else:
        sub.emit(P)
    return P

def ceiling_grid(W=8.0, D=8.0, missing=(), drop=()):
    """drop-ceiling patch 2 x 4 grid at origin plane: T-bars + tiles; missing tiles show the dark plenum + a dangling wire."""
    P = Prop('CeilGrid');
    for i in range(int(W / 2) + 1): P.add(at(box((.08, .06, D), 0), (-W / 2 + i * 2, -.03, 0)), S('steel', base=.8, up=0, jit=0))
    for j in range(int(D / 4) + 1): P.add(at(box((W, .06, .08), 0), (0, -.03, -D / 2 + j * 4)), S('steel', base=.8, up=0, jit=0))
    k = 0
    for i in range(int(W / 2)):
        for j in range(int(D / 4)):
            x = -W / 2 + 1 + i * 2; z = -D / 2 + 2 + j * 4
            if k in missing:
                T(P, [V(x, .2, z), V(x + .2, -.8, z + .3), V(x - .1, -1.6, z + .5)], .03, 'rubber', 4)
            elif k in drop:
                P.add(at(box((1.9, .06, 3.9), 0), (x, -.5, z), (0, 0, 14)), S('cream', base=.6, up=0, jit=.05))
            else:
                P.add(quad(1.9, 3.9, 'y', -.01, x, z, flip=True), S('cream', base=.62, up=0, jit=.06, seed=k))
            k += 1
    return P

def mop_bucket():
    """yellow mop bucket on castors with wringer + mop, and a folding wet-floor sign (no text: a slip icon is decal-free)"""
    P = Prop('MopBucket')
    B(P, (1.4, .9, 1.1), (0, .65, 0), 'yellow', .12, base=.6)
    for x in (-.55, .55):
        for z in (-.4, .4): CY(P, .1, .12, (x, .05, z), 'rubber', 6)
    B(P, (.9, .5, .6), (.15, 1.3, 0), 'yellow', .06, base=.5)
    T(P, [V(-.2, .7, 0), V(-.35, 4.6, .3)], .06, 'steel', 6)
    P.add(hull([V(-.25 + dx, .6 + dy, dz) for dx in (-.3, .3) for dy in (0, .5) for dz in (-.3, .3)]), S('cream', base=.6, up=.2, jit=.08))
    for sx in (-1, 1):   # wet floor sign: two hinged boards
        P.add(at(box((1.0, 2.4, .06), .03), (2.0, 1.1, sx * .35), (sx * 12, 0, 0)), S('yellow', base=.7, up=.1, jit=0))
        P.add(quad(.6, .6, 'z' if sx < 0 else 'z', sx * .52, 2.0, 1.35, flip=sx > 0), S('rubber', base=.3, up=0, jit=0))
    return P

def atm():
    """free-standing ATM: plinth, body with sloped fascia, screen hood, keypad, card slot, receipt slot, blank top panel"""
    P = Prop('ATM')
    B(P, (2.2, .3, 2.0), (0, .15, 0), 'steel', .03, base=.35)
    B(P, (2.0, 4.0, 1.8), (0, 2.3, .1), 'blue', .06, base=.4)
    P.add(at(prism_x([(-.9, 0), (.2, 0), (.2, 1.0), (-.4, 1.0)], -.95, .95), (0, 3.0, 0)), S('steel', base=.55, up=.1, jit=0))
    P.add(at(box((1.1, .8, .04), 0), (0, 3.7, -.75), (-28, 0, 0)), S('glass', base=.3, up=0, jit=0))
    P.gadd(at(box((.9, .6, .02), 0), (0, 3.7, -.78), (-28, 0, 0)), 'display')
    for i in range(4):
        for j in range(3): P.add(quad(.14, .12, 'y', 3.02, -.2 + j * .2, -.65 + i * .15), S('steel', base=.8, up=0, jit=0))
    P.add(quad(.4, .06, 'z', -.82, .55, 3.5), S('rubber', base=.2, up=0, jit=0))
    B(P, (2.0, .7, 1.8), (0, 4.65, .1), 'red', .06, base=.5)
    return P

def news_rack():
    """wire newspaper / magazine rack: 3 tiers of angled slots with blank publications"""
    rng = random.Random(9); P = Prop('NewsRack')
    for x in (-1.1, 1.1): T(P, [V(x, 0, -.6), V(x, 4.2, -.1), V(x, 4.2, .3), V(x, 0, .3)], .04, 'steel', 6, cap=False)
    for t in range(4):
        y = .6 + t * 1.0; z = -.5 + t * .15
        T(P, [V(-1.1, y, z), V(1.1, y, z)], .03, 'steel', 6)
        T(P, [V(-1.1, y + .3, z - .2), V(1.1, y + .3, z - .2)], .03, 'steel', 6)
        for k in range(4):
            P.add(at(box((.48, .7, .04), 0), (-.8 + k * .53, y + .35, z + .05), (-20, rng.uniform(-3, 3), 0)), S(rng.choice(['cream', 'cream', 'red', 'blue', 'yellow']), base=.72, up=.1, jit=.06, seed=k))
    return P

def fallen_gondola(seed=11):
    """a 2-section wall gondola knocked onto its back, stock spilled around it"""
    P = Prop('FallenGondola_s%d' % seed); rng = random.Random(seed)
    g = gondola(2, 5.2, False, seed, endcaps=False, looted=.5)
    # re-emit the gondola's mesh: Prop.solid is an MB; build it lying back (rot about X) via a Sub of its pieces
    P.solid = g.solid; P.glow = g.glow
    a = math.radians(80); c, s_ = math.cos(a), math.sin(a)
    mbs = [P.solid] + list(P.glow.values())                         # labels fall WITH the shelf (they floated upright)
    lo = min(y * c - z * s_ for m in mbs for (x, y, z) in m.V)
    for m in mbs:
        for f in range(len(m.V)):
            x, y, z = m.V[f]
            # rotate -80 deg about X (falls back toward +z), lowest point on the floor
            y2 = y * c - z * s_; z2 = y * s_ + z * c
            m.V[f] = (x, y2 - lo + .004, z2 - .2)
    for k in range(14):                                             # stock slid out over the front edge: a band at its foot
        kind = rng.choice(['box', 'bag', 'bottle', 'can'])
        d = rng.random() ** 1.5
        product(P, rng, kind, rng.uniform(-3.8, 3.8), 0, -.6 - d * 2.4, rng.choice(PROD_COLS), -1, tip=True)
    return P
