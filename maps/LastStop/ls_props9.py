# Last Stop v2 prop kit, part 9: looted shop (user 2026-11-25: "looted shelves"). Mostly bare, dusty gondolas with a few
# properly modelled products left in clusters (no printed label pictures: labels are shapes), one toppled section, coolers with
# the doors forced, a spill on the floor. Products: Sub built at its bottom centre, front -Z; put() drops one into a prop.
from ls_props8 import *
from ls_props8 import _stack, _tray, _face, _loft

ALMOND, WORN = S('cream', base=.5, up=.12, jit=.02), S('cream', base=.4, up=.1, jit=.02)
METAL, SLOT = S('steel', base=.5, up=.12, jit=.01), S('rubber', base=.2, up=0, jit=0)
CARD, CARD_IN = S('laminate', base=.66, up=.1, jit=.02), S('laminate', base=.42, up=.05, jit=0)
PAPER = S('cream', base=.86, up=0, jit=0)


def C(col, v=.5, up=.06): return S(col, base=v, up=up, jit=0)


def put(P, sub, loc, yaw=0, tilt=(0, 0, 0)):
    sub.emit(P, loc, [tilt, (0, yaw, 0)] if any(tilt) else [(0, yaw, 0)])


def disc(r, n, z, t=.012, sx=1.0, sy=1.0, rot=0.0):
    return prism_z([(math.cos(rot + k * math.tau / n) * r * sx, math.sin(rot + k * math.tau / n) * r * sy) for k in range(n)], z - t, z)


def star(r, n, z, k=.45, t=.012):
    return prism_z([(math.cos(math.pi / 2 + i * math.pi / n) * (r if i % 2 == 0 else r * k), math.sin(math.pi / 2 + i * math.pi / n) * (r if i % 2 == 0 else r * k)) for i in range(2 * n)], z - t, z)


# ------------------------------------------------------------------ products
def chips(a='red', b='yellow', va=.46, vb=.66, kind=0):
    """puffed bag: crimped saw-tooth seams, colour band, logo, chips on the front"""
    s = Sub(); n = 8
    rows = [(.07, .38, .02), (.2, .4, .12), (.5, .41, .19), (.84, .4, .15), (1.06, .37, .02)]
    R = [[V(math.cos(t) * w, y, math.sin(t) * d * (1 + .12 * math.sin(3 * t + y * 5))) for t in [k * math.tau / n for k in range(n + 1)]] for y, w, d in rows]
    for i, (p, q) in enumerate(zip(R, R[1:])): s.add(grid([p, q], False, False, V(0, .55, 0)), C(b, vb) if i in (1,) else C(a, va), True)
    for y0, sg in ((.07, -1), (1.06, 1)):
        pts = [(-.38, y0)] + [(-.38 + k * .76 / 6, y0 + sg * (.07 if k % 2 else .1)) for k in range(7)] + [(.38, y0)]
        s.add(prism_z(pts if sg > 0 else pts[::-1], -.012, .012), C(b, vb))
    s.add(at(disc(.25, 10, 0, .02, 1.15, .62), (0, .74, -.17), (-4, 0, -8)), C('cream', .82))
    s.add(at(prism_z([(-.2, -.06), (.2, -.02), (.16, .08), (-.16, .05)], -.02, 0), (0, .74, -.185), (-4, 0, -8)), C(a, va * .8))
    for x, y, r in ((-.12, .42, 20), (.11, .44, -30)): s.add(at(disc(.12, 6, 0, .03, 1.2, .8), (x, y, -.19), (12, 0, r)), C('yellow', .7))
    return s


def cereal(a='blue', b='yellow', va=.4, vb=.7, kind=0, open_=True, h=1.12):
    """carton: chamfered body, printed front built from shapes (rays + bowl, or a star), side panel, torn top flaps"""
    s = Sub(); w, d = .78, .3
    _stack(s, [(0, w, d, .015), (h, w, d, .015)], C(a, va), not open_)
    z = -d / 2
    if kind == 0:
        for k in range(7):
            t = math.pi * (k + .5) / 7; s.add(prism_z([(math.cos(t - .12) * .16, .42 + math.sin(t - .12) * .16), (math.cos(t) * .48 * (.8 if abs(math.cos(t)) > .8 else 1), .42 + math.sin(t) * .5), (math.cos(t + .12) * .16, .42 + math.sin(t + .12) * .16)], z - .006, z), C(b, vb))
        s.add(prism_z([(math.cos(t) * .28, .44 - abs(math.sin(t)) * .26) for t in [math.pi * k / 8 for k in range(9)]], z - .02, z), C('cream', .86))
        s.add(at(disc(.28, 12, z - .004, .022, 1, .3), (0, .44, 0)), C('cream', .72))
        for x, y in ((-.14, .45), (.02, .43), (.14, .46), (-.04, .48)): s.add(at(disc(.06, 6, z - .02, .02), (x, y, 0)), C('yellow', .56))
    elif kind == 1:
        s.add(at(star(.3, 5, z), (0, .5, 0)), C(b, vb)); s.add(at(star(.17, 5, z - .012), (0, .5, 0)), C('red', .5))
    else:
        for k in range(3): s.add(prism_z([(-.39, .2 + k * .16), (.39, .34 + k * .16), (.39, .42 + k * .16), (-.39, .28 + k * .16)], z - .006, z), C(b, vb - k * .1))
        s.add(at(disc(.2, 10, z - .008), (0, .5, 0)), C('cream', .85)); s.add(at(disc(.11, 8, z - .02), (.02, .5, 0)), C('red', .48))
    s.add(prism_z([(-.33, h - .3), (.33, h - .25), (.3, h - .08), (-.3, h - .12)], z - .01, z), C('cream', .85))
    s.add(prism_z([(-.24, h - .22), (.24, h - .19), (.22, h - .14), (-.22, h - .165)], z - .018, z), C('red', .42))
    for sx in (-1, 1):
        s.add(quad(d - .06, h * .6, 'x', sx * (w / 2 + .004), 0, h * .45, flip=sx < 0), C('cream', .8))
        for k in range(4): s.add(quad(d - .12, .035, 'x', sx * (w / 2 + .008), 0, h * .25 + k * .12, flip=sx < 0), SLOT)
    if open_:
        s.add(quad(w - .04, d - .04, 'y', h - .16, 0, 0), C('laminate', .2, 0))
        for sg, a_ in ((-1, 48), (1, 70)):
            f = box((w - .02, .015, d * .8), 0); at(f, (0, 0, sg * d * .4)); at(f, (0, 0, 0), (sg * -a_, 0, 0)); s.add(at(f, (0, h, sg * d / 2)), CARD)
    return s


def can(a='red', b='cream', va=.46, vb=.78, kind=0, r=.2, h=.46, opened=False, dent=False):
    """food tin: rolled rims, ribbed paper label with a band + a round picture, lid peeled back if opened"""
    s = Sub(); n = 6
    s.add(lathe([(r * .9, 0), (r, .02), (r * .96, .06)], n), CHROME, True)
    s.add(lathe([(r * .96, .06), (r * .97, h * .3)], n), C(a, va), True)
    s.add(lathe([(r * .97, h * .3), (r * .97, h * .66)], n), C(b, vb), True)
    s.add(lathe([(r * .97, h * .66), (r * .96, h - .06)], n), C(a, va), True)
    top = [(r * .96, h - .06), (r, h - .03), (r * .9, h)]
    s.add(lathe(top + ([(r * .84, h * .5), (0, h * .5)] if opened else [(r * .86, h - .03), (0, h - .03)]), n), CHROME, True)
    s.add(at(disc(r * .5, 6, 0, .02), (0, h * .5, -r * .93)), C('red' if a != 'red' else 'yellow', .55))
    if opened: s.add(at(lathe([(0, 0), (r * .86, .0), (r * .86, .02), (0, .02)], n), (0, h + r * .62, r * .88), (78, 0, 0)), CHROME)
    return s


def soda(a='red', crushed=False, va=.46):
    s = Sub(); n = 6; r, h = .16, .42
    if crushed: prof = [(0, .02), (.12, 0), (.16, .05), (.11, .12), (.17, .17), (.1, .23), (.15, .27), (.12, .29), (0, .28)]
    else: prof = [(0, .02), (.11, 0), (.16, .06), (.16, .33), (.125, .4), (.125, .42), (0, .41)]
    k = 3 if crushed else 3
    s.add(lathe(prof[:k], n), CHROME, True); s.add(lathe(prof[k - 1:-3], n), C(a, va), True); s.add(lathe(prof[-4:], n), CHROME, True)
    if not crushed: s.add(at(prism_z([(-.1, -.1), (.02, -.02), (-.02, .01), (.1, .12), (-.03, .04), (.02, .01)], -.02, 0), (0, .2, -.155)), C('cream', .85))
    return s


def sixpack(a='blue', n=3):
    s = Sub()
    for k in range(n): put(s, soda(a), ((k % 3 - 1) * .33, 0, (k // 3 - .5) * .33), yaw=k * 40)
    for k in range(n): s.add(at(lathe([(.135, 0), (.19, .0)], 6), ((k % 3 - 1) * .33, .385, (k // 3 - .5) * .33)), C('glass', .7))
    return s


def bottle(a='red', liquid=('glass', .5), h=1.06, r=.19, va=.46, label=True):
    """2 litre bottle: petal foot, waist, label wrap, ribbed cap"""
    s = Sub(); n = 6
    s.add(lathe([(r * .7, 0), (r * .98, .07), (r, h * .2), (r * .9, h * .26)], n), C(*liquid), True)
    s.add(lathe([(r * .9, h * .26), (r * .92, h * .56)], n), C(a, va) if label else C(*liquid), True)
    s.add(lathe([(r * .92, h * .56), (r, h * .62), (r * .86, h * .76), (r * .4, h * .9), (r * .32, h * .93)], n), C(*liquid), True)
    s.add(lathe([(r * .4, h * .92), (r * .4, h), (0, h)], 6), C(a if a != 'cream' else 'blue', va), True)
    if label: s.add(at(prism_z([(-.13, -.07), (.12, -.02), (.13, .08), (-.12, .03)], -.015, 0), (0, h * .41, -r * .9)), C('cream', .86))
    return s


def jug(cap='blue', label='blue', v=.82):
    """gallon jug: chamfered body, sloped shoulders, hollow handle, label"""
    s = Sub()
    _stack(s, [(0, .5, .5, .1), (.05, .54, .54, .12), (.5, .54, .54, .12), (.74, .4, .42, .14), (.86, .2, .2, .07), (.9, .18, .18, .06)], C('cream', v))
    s.add(lathe([(.11, .88), (.11, .98), (0, .985)], 6) if False else at(lathe([(.11, 0), (.11, .1), (0, .105)], 6), (0, .88, 0)), C(cap, .5), True)
    s.add(tube([V(.1, .84, 0), V(.27, .86, 0), V(.31, .66, 0), V(.27, .46, 0)], .05, 5, False, False), C('cream', v - .06), True)
    _tray(s, .4, .3, 0, .28, -.27, .012, C(label, .5), .015)
    s.add(at(disc(.09, 8, 0, .012), (-.06, .28, -.285)), C('cream', .88))
    return s


def jar(a='red', full=True, va=.4):
    s = Sub(); n = 6
    s.add(lathe([(0, .0), (.15, 0), (.18, .04), (.18, .34), (.14, .4)], n), C(a, va) if full else C('glass', .55), True)
    s.add(lathe([(.183, .1), (.183, .27)], n), C('cream', .8), True)
    s.add(lathe([(.155, .39), (.155, .48), (.14, .5), (0, .5)], n), C('yellow', .56), True)
    return s


def soapbox(a='blue'):
    """detergent bottle: shouldered flat body, side handle hole, big cap"""
    s = Sub()
    _stack(s, [(0, .56, .3, .08), (.06, .62, .34, .1), (.5, .62, .34, .1), (.82, .4, .28, .1), (.9, .24, .22, .07)], C(a, .46))
    s.add(at(lathe([(.11, 0), (.12, .16), (0, .17)], 6), (-.02, .88, 0)), C('yellow', .6), True)
    s.add(tube([V(.1, .88, 0), V(.31, .8, 0), V(.34, .5, 0)], .055, 5, False, False), C(a, .4), True)
    _tray(s, .46, .36, -.02, .3, -.17, .012, C('cream', .84), .02)
    s.add(at(star(.14, 6, 0, .55), (-.02, .3, -.185)), C('red', .5))
    return s


def candytray(a='yellow', bars=2, va=.58):
    """counter display carton: die-cut back card, cut-down front, a couple of bars left"""
    s = Sub(); w, d = .95, .62
    s.add(quad(w, d, 'y', .02, 0, 0), CARD_IN)
    for sx in (-1, 1): s.add(at(prism_x([(-d / 2, 0), (d / 2, 0), (d / 2, .42), (d / 2 - .14, .42), (-d / 2, .16)], -.015, .015), (sx * w / 2, 0, 0)), C(a, va))
    s.add(at(box((w, .16, .025), 0), (0, .08, -d / 2)), C(a, va))
    s.add(prism_z([(-w / 2, 0), (w / 2, 0), (w / 2, .5), (.3, .62), (.14, .78), (-.14, .78), (-.3, .62), (-w / 2, .5)], d / 2 - .02, d / 2), C(a, va))
    s.add(at(star(.13, 8, d / 2 - .03, .6), (0, .58, 0)), C('red', .5)); s.add(at(star(.09, 5, -d / 2 - .014), (-.2, .085, 0)), C('cream', .85))
    for k in range(bars):
        b = Sub(); b.add(rbox((.13, .07, .44), .02, 1), C('red', .44)); b.add(at(box((.135, .075, .16), 0), (0, 0, 0)), C('cream', .82))
        for sz in (-1, 1): b.add(at(box((.13, .012, .06), 0), (0, 0, sz * .25)), C('red', .55))
        put(s, b, (-.28 + k * .2, .07 + (k % 3) * .04, .02), yaw=(-8, 14, 40, -30)[k % 4])
    return s


def roll(r=.21, h=.4):
    s = Sub(); n = 6
    s.add(lathe([(.07, 0), (r, 0), (r, h), (.07, h)], n), PAPER, True); s.add(lathe([(.065, h - .002), (.065, .002)], n), CARD_IN)
    return s


def case(w=1.5, h=.9, d=1.05, spill=None, tape=True):
    """shipping carton: open flaps at different angles, hand hole, tape, arrows; a few tins inside"""
    s = Sub(); t = .03
    for sg in (-1, 1):
        s.add(at(box((w, h, t), 0), (0, h / 2, sg * d / 2)), CARD); s.add(at(box((t, h, d), 0), (sg * w / 2, h / 2, 0)), CARD)
        s.add(at(prism_z([(-.16, -.05), (.16, -.05), (.16, .05), (-.16, .05)], -.004, .004), (0, h * .72, sg * (d / 2 + .018))), CARD_IN)
        f = box((w, t, d * .46), 0); at(f, (0, 0, sg * d * .23)); at(f, (0, 0, 0), (sg * (38 if sg > 0 else 62), 0, 0)); s.add(at(f, (0, h, sg * d / 2)), CARD)
        f = box((w * .4, t, d - .05), 0); at(f, (sg * w * .2, 0, 0)); at(f, (0, 0, 0), (0, 0, sg * (-55 if sg > 0 else -20))); s.add(at(f, (sg * w / 2, h, 0)), CARD)
    s.add(quad(w, d, 'y', .05, 0, 0), CARD_IN)
    for x in (-.5, .5): s.add(prism_z([(x - .05, .16), (x + .05, .16), (x + .05, .32), (x + .11, .32), (x, .44), (x - .11, .32), (x - .05, .32)], -d / 2 - .022, -d / 2 - .012), C('red', .38, 0))
    if tape: s.add(at(box((.18, h * .5, .006), 0), (w * .1, h * .25, -d / 2 - .02)), C('cream', .6, 0))
    for k in range(spill or 0): put(s, can('yellow' if k % 2 else 'red'), (-.4 + k * .42, .06, .1 * (k % 2)), yaw=k * 50)
    return s


def basket():
    """shopping basket: tapered, slotted sides, rim, two wire handles folded out"""
    s = Sub(); t, b_, h = (.8, .52), (.64, .4), .62
    def ring(a, b, y): return [V(x * a, y, z * b) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
    o = [ring(b_[0], b_[1], 0), ring(t[0], t[1], h)]
    s.add(grid(o, True, False, V(0, .3, 0)), C('red', .42)); s.add(grid([ring(t[0] - .03, t[1] - .03, h), ring(b_[0] - .02, b_[1] - .02, .04)], False, True, V(0, 5, 0)), C('red', .3))
    s.add(grid([ring(t[0] + .05, t[1] + .05, h - .06), ring(t[0] + .05, t[1] + .05, h + .02), ring(t[0] - .04, t[1] - .04, h + .02)], False, False, V(0, h - .2, 0)), C('red', .5))
    for k in range(7):
        x = -.54 + k * .18
        for sg in (-1, 1): s.add(at(box((.07, .34, .012), 0), (x, .3, sg * (b_[1] + (t[1] - b_[1]) * .48 + .012)), (sg * -11, 0, 0)), SLOT)
    for sg in (-1, 1): s.add(tube([V(-.55, h, sg * .5), V(-.45, h + .12, sg * .74), V(.45, h + .12, sg * .74), V(.55, h, sg * .5)], .035, 4, False, False), METAL, True)
    return s


PICK = {
    'chips_r': lambda: chips(), 'chips_b': lambda: chips('blue', 'cream', .42, .8), 'chips_t': lambda: chips('teal', 'yellow', .5, .66), 'chips_y': lambda: chips('yellow', 'red', .56, .46),
    'cer0': lambda: cereal(), 'cer1': lambda: cereal('red', 'yellow', .44, .7, 1), 'cer2': lambda: cereal('teal', 'cream', .5, .8, 2, False), 'cer3': lambda: cereal('yellow', 'blue', .56, .46, 1, False, .96),
    'can_r': lambda: can(), 'can_y': lambda: can('yellow', 'teal', .56, .5), 'can_b': lambda: can('blue', 'cream', .44, .8), 'can_o': lambda: can('teal', 'cream', .46, .8, opened=True), 'can_f': lambda: can('blue', 'yellow', .4, .6, r=.26, h=.26),
    'soda': lambda: soda(), 'crush': lambda: soda('red', True), 'crushb': lambda: soda('blue', True), 'six': lambda: sixpack(), 'six2': lambda: sixpack('red', 3),
    'cola': lambda: bottle('red', ('rubber', .3)), 'water': lambda: bottle('blue', ('glass', .72), .9, .16), 'lime': lambda: bottle('yellow', ('teal', .5)), 'empty': lambda: bottle('cream', ('glass', .6), .9, .16, .8),
    'jug': lambda: jug(), 'jug2': lambda: jug('red', 'red'), 'jar': lambda: jar(), 'jarg': lambda: jar('teal', True, .42), 'jare': lambda: jar('glass', False),
    'soap': lambda: soapbox(), 'soap2': lambda: soapbox('teal'), 'tray': lambda: candytray(), 'tray2': lambda: candytray('blue', 3, .46), 'tray0': lambda: candytray('red', 0, .42), 'roll': lambda: roll(),
}


# ------------------------------------------------------------------ fixtures
DECK = [1.55, 1.3, 1.15]; LEVEL = [.5, 1.98, 3.48]


def shelf_board(s, W, d, sd, tags, rng):
    """one shelf: folded tray, lipped front with a price channel + paper tags (some gone, one hanging), dust"""
    zf = sd * d
    s.add(at(box((W - .14, .06, d - .06), 0), (0, 0, sd * (d / 2 + .02))), ALMOND)
    s.add(at(prism_x([(0, -.11), (.07, -.09), (.1, .0), (.07, .09), (0, .1)] if sd > 0 else [(0, .1), (-.07, .09), (-.1, 0), (-.07, -.09), (0, -.11)], -W / 2 + .07, W / 2 - .07), (0, 0, zf - sd * .04)), C('red', .34))
    for k in range(tags):
        if rng.random() < .62: s.add(at(box((.26, .11, .012), 0), (-W / 2 + .5 + k * (W - 1) / max(1, tags - 1) + rng.uniform(-.12, .12), rng.choice((.0, .0, -.06)), zf + sd * .062), (0, 0, rng.choice((0, 0, 14)))), C('yellow', .72, 0))
    for x in (-W / 2 + .12, W / 2 - .12): s.add(at(prism_x([(0, -.03), (sd * d * .8, -.03), (sd * d * .8, -.07), (0, -.34)] if sd > 0 else [(0, -.34), (sd * d * .8, -.07), (sd * d * .8, -.03), (0, -.03)], -.025, .025), (x, 0, sd * .06)), METAL)


def dust(s, W, y, d, sd, rng, n):
    """clean marks where the stock stood"""
    for k in range(n):
        x, z = rng.uniform(-W / 2 + .4, W / 2 - .4), sd * rng.uniform(.4, max(.45, d - .35))
        if k % 2: s.add(at(lathe([(rng.uniform(.17, .22), 0), (0, .004)], 6), (x, y, z)), C('cream', .62, 0))
        else: s.add(quad(rng.uniform(.5, .8), rng.uniform(.25, .36), 'y', y + .004, x, z), C('cream', .6, 0))


def unit(W, sides, stock, rng, state=None, h=5.2, tags=4):
    """one gondola bay: base decks, slotted back, posts, shelves. stock[side][level] = [(product, x, dz, yaw, tilt)...];
    state[(side, level)] = 'gone' | 'hang'"""
    s = Sub(); state = state or {}
    s.add(at(box((W, h - .5, .12), 0), (0, .5 + (h - .5) / 2, 0)), S('cream', base=.44, up=0, jit=.02))
    for sd in sides:
        for y in (1.3, 2.8, 4.5): s.add(quad(W - .4, .035, 'z', sd * .066, 0, y, flip=sd > 0), SLOT)
    for x in (-W / 2, W / 2):
        s.add(at(box((.16, h, .3), 0), (x, h / 2, 0)), METAL)
        for sd in sides: s.add(quad(.05, h - .9, 'z', sd * .154, x, h / 2 + .2, flip=sd > 0), SLOT)
    s.add(at(prism_x([(-.2, 0), (.2, 0), (.2, .1), (.1, .16), (-.1, .16), (-.2, .1)], -W / 2 - .06, W / 2 + .06), (0, h - .04, 0)), C('red', .34))
    for sd in sides:
        dk = DECK[0]
        s.add(at(box((W, .12, dk), 0), (0, .44, sd * (dk / 2 + .05))), ALMOND)
        s.add(at(box((W, .4, .06), 0), (0, .2, sd * (dk - .06))), C('red', .3, 0))
        s.add(quad(W * .5, .16, 'z', sd * (dk - .028), rng.uniform(-.8, .8), .12, flip=sd > 0), SLOT)
        for lv in range(3):
            st = state.get((sd, lv), 'ok'); d = DECK[lv]; y = LEVEL[lv] + (.03 if lv else 0)
            if st == 'gone': continue
            b = Sub()
            if lv: shelf_board(b, W, d, sd, tags, rng)
            dust(b, W, .036 if lv else .004, d, sd, rng, 3)
            for name, x, dz, yaw, *tl in stock.get(sd, {}).get(lv, []):
                put(b, PICK[name](), (x, .036 if lv else .004, sd * dz), (180 if sd > 0 else 0) + yaw, tl[0] if tl else (0, 0, 0))
            if st == 'hang':                                                   # one bracket let go: that end drops, the stock slid down
                at_x = -W / 2 + .1; b2 = Sub()
                b.emit(b2, (-at_x, 0, 0)); b2.emit(s, (at_x, y, 0), [(0, 0, -15)])
            else: b.emit(s, (0, y, 0))
    return s


def header(s, ex, x, motif):
    """end-cap sign: arched board with a raised picture (cup, hot dog, bottle)"""
    b = Sub()
    b.add(prism_z([(-1.5, 0), (1.5, 0), (1.5, .55)] + [(math.cos(t) * 1.5, .55 + math.sin(t) * .5) for t in [math.pi * k / 8 for k in range(1, 8)]] + [(-1.5, .55)], -.05, .05), C('red', .4))
    for zz, g in ((-.056, 1), ):
        b.add(prism_z([(-1.36, .1), (1.36, .1), (1.36, .55)] + [(math.cos(t) * 1.36, .55 + math.sin(t) * .38) for t in [math.pi * k / 8 for k in range(1, 8)]] + [(-1.36, .55)], -.075, -.05), C('cream', .72))
    if motif == 0:                                                             # cup + straw, two bubbles
        b.add(prism_z([(-.2, .16), (.2, .16), (.28, .66), (-.28, .66)], -.11, -.07), C('red', .46)); b.add(prism_z([(-.24, .38), (.24, .38), (.26, .52), (-.26, .52)], -.125, -.07), C('cream', .85))
        b.add(prism_z([(-.33, .66), (.33, .66), (.3, .73), (-.3, .73)], -.12, -.07), C('steel', .6)); b.add(prism_z([(.02, .73), (.08, .73), (.2, .92), (.14, .92)], -.11, -.07), C('yellow', .62))
        for x_, y_, r_ in ((-.8, .5, .16), (.82, .42, .2), (.6, .72, .08), (-.55, .7, .07)): b.add(at(disc(r_, 8, -.07, .03), (x_, y_, 0)), C('blue', .5))
    else:                                                                      # hot dog
        b.add(prism_z([(-.8, .26), (.8, .26), (.9, .4), (.8, .5), (-.8, .5), (-.9, .4)], -.11, -.07), C('yellow', .6))
        b.add(prism_z([(-.95, .42), (.95, .42), (1.02, .52), (.95, .62), (-.95, .62), (-1.02, .52)], -.14, -.07), C('red', .42))
        z_ = [(-.8 + k * .2, .56 if k % 2 else .48) for k in range(9)]
        b.add(prism_z(z_ + [(x_, y_ + .06) for x_, y_ in z_[::-1]], -.155, -.13), C('yellow', .72))
    b.emit(s, (x, 4.15, 0), [(0, -90 * ex, 0)])


def endcap(ex, L, motif, stock, rng):
    s = Sub(); x0 = ex * L / 2
    s.add(at(box((1.0, .12, 3.1), 0), (x0 + ex * .55, .44, 0)), ALMOND)
    s.add(at(box((.06, .4, 2.9), 0), (x0 + ex * .98, .2, 0)), C('red', .3, 0))
    s.add(at(box((.1, 3.7, 3.0), 0), (x0 + ex * .06, 2.35, 0)), WORN)
    for y in (1.2, 2.5, 3.5): s.add(quad(2.6, .035, 'x', x0 + ex * .115, 0, y, flip=ex < 0), SLOT)
    for y in (1.7, 2.95):
        s.add(at(box((.86, .06, 3.0), 0), (x0 + ex * .52, y, 0)), ALMOND)
        s.add(at(box((.06, .17, 3.0), 0), (x0 + ex * .96, y, 0)), C('red', .34))
    for lv, y in ((0, .5), (1, 1.73), (2, 2.98)):
        for name, z, yaw, *tl in stock.get(lv, []): put(s, PICK[name](), (x0 + ex * .55, y + .004, z), -90 * ex + yaw, tl[0] if tl else (0, 0, 0))
    header(s, ex, x0 + ex * .06, motif)
    return s


L2, W2 = 9.8, 4.86
LAY = (0, 0, 90)


def gondola_a():
    P = Prop('LootGondola_a'); rng = random.Random(3)
    left = {-1: {0: [('case0', -1.3, .85, 12), ('jug', 1.5, .95, 20)], 1: [('cer0', -1.7, .8, 6), ('cer1', -.75, .78, -10), ('can_r', 1.5, .9, 0)], 2: [('chips_r', -1.4, .7, 8), ('chips_b', -.4, .66, -18), ('chips_r', 1.75, .6, 30)], 3: [('roll', 1.2, .6, 0), ('roll', 1.62, .66, 0)]},
            1: {0: [('soap', -1.6, .9, 14), ('soap2', -.7, .85, -22)], 1: [('can_y', 1.5, .9, 0), ('can_y', 1.05, .86, 40), ('can_r', 1.26, .5, 10), ('can_f', -.9, .8, 0)], 2: [('cer3', -1.2, .7, 10)], 3: [('tray0', .8, .55, 8)]}}
    right = {-1: {0: [('six', 1.2, .9, 12), ('cola', -1.6, .95, 0), ('cola', -1.1, .8, 0)], 1: [('jar', -1.5, .8, 0), ('jarg', -1.05, .74, 0), ('jare', .6, .9, 0, (84, 0, 0))], 2: [('tray', -1.2, .6, 6), ('tray2', .1, .62, -4)], 3: [('cer2', 1.5, .55, -12)]},
             1: {0: [('jug2', 1.4, .9, -14), ('water', .7, .9, 0), ('empty', -1.2, .9, 35, (90, 0, 0))], 1: [('cer1', -1.5, .8, 14, (0, 0, 0))], 2: [('can_b', 1.5, .8, 0), ('can_b', 1.02, .84, 20), ('can_o', .2, .7, -30)], 3: []}}
    PICK['case0'] = lambda: case(spill=2)
    unit(W2, (-1, 1), left, rng, {(1, 2): 'hang'}).emit(P, (-W2 / 2, 0, 0))
    unit(W2, (-1, 1), right, rng, {(-1, 2): 'gone'}).emit(P, (W2 / 2, 0, 0))
    endcap(1, L2, 0, {0: [('six2', -.6, 10), ('cola', .9, 0)], 1: [('chips_y', -.9, 10), ('chips_t', .2, -14)], 2: [('cer0', .8, 8)]}, rng).emit(P)
    endcap(-1, L2, 1, {0: [('jug', .8, 12)], 1: [('can_r', -.8, 0), ('can_y', -.35, 0)], 2: []}, rng).emit(P)
    return P


def gondola_b():
    """second aisle: one bay still standing, the other ripped off and thrown over onto its side, stock under it"""
    P = Prop('LootGondola_b'); rng = random.Random(8)
    up = {-1: {0: [('cer2', -1.3, .85, 10), ('chips_y', 1.2, .9, -20)], 1: [('can_y', 1.5, .8, 6), ('can_y', 1.06, .84, -10), ('can_f', -1.4, .9, 0), ('tray0', -.2, .75, 12)], 2: [('jar', 1.2, .7, 0), ('tray2', -.9, .66, 10)], 3: []},
          1: {0: [('case1', .8, .85, -14)], 1: [('soap', -1.4, .8, 24)], 2: [('cer1', 1.4, .7, 10), ('cer0', .5, .74, -6)], 3: [('roll', -1.2, .6, 0)]}}
    PICK['case1'] = lambda: case(1.3, .7, .9, 1)
    unit(W2, (-1, 1), up, rng, {(-1, 2): 'hang', (1, 2): 'gone'}).emit(P, (W2 / 2 + .05, 0, 0))
    endcap(1, L2 + .1, 1, {0: [('soap2', -.8, 10)], 1: [('can_b', .4, 0), ('can_b', .85, 20), ('can_o', -.2, 30)], 2: [('chips_r', -.6, 8)]}, rng).emit(P)
    s = Sub()
    s.add(at(box((.1, .5, 2.6), 0), (.03, .25, 0)), METAL)                        # torn base bracket + bent post left at the break
    s.add(tube([V(.02, 0, 0), V(.02, 1.6, .02), V(-.1, 2.5, .18), V(-.36, 2.9, .5)], .08, 4, False, True), METAL)
    s.emit(P)
    down = unit(W2, (-1, 1), {-1: {0: [], 1: [], 2: []}}, rng, {(1, 1): 'gone', (1, 2): 'gone'}, tags=3)
    down.emit(P, (-W2 / 2 - .3, 1.62, .45), [(0, 4, 0), (108, 0, 0)])
    f = Sub()                                                                  # what came off it
    for name, x, z, yaw, tl in (('cer1', -4.3, 5.6, 30, (90, 0, 0)), ('can_r', -1.2, 5.9, 20, LAY), ('can_y', -2.2, 6.4, 70, LAY), ('chips_b', -3.1, 6.1, 160, (80, 0, 0)), ('jug', -.4, 4.2, 40, LAY), ('crush', -.2, 2.4, 10, LAY), ('roll', -5.3, 3.4, 0, (0, 0, 0)), ('can_b', -5.5, 5.0, 130, LAY)):
        lift = {'cer1': .15, 'can_r': .2, 'can_y': .2, 'chips_b': .16, 'jug': .27, 'crush': .16, 'roll': 0, 'can_b': .2}[name]
        put(f, PICK[name](), (x, lift, z), yaw, tl)
    g = Sub(); shelf_board(g, W2, 1.22, 1, 4, rng); g.emit(f, (-2.4, .12, 6.3), [(6, 0, 0), (0, 12, 0)])      # a shelf flung clear
    f.emit(P)
    return P


def gondola_w(name='LootGondola_w', garage=False):
    """wall gondola, two bays; garage = oil, rags, spares instead of food"""
    P = Prop(name); rng = random.Random(5 if garage else 2)
    if garage:
        PICK['oil'] = lambda: soapbox('rubber'); PICK['oil2'] = lambda: soapbox('red'); PICK['tin'] = lambda: can('teal', 'cream', .4, .7, r=.28, h=.62); PICK['tin2'] = lambda: can('yellow', 'rubber', .5, .3, r=.28, h=.62)
        PICK['box'] = lambda: case(1.1, .6, .8, 0)
        a = {-1: {0: [('box', -1.2, .85, 8), ('tin', .9, .9, 0), ('tin2', 1.5, .86, 0)], 1: [('oil', -1.6, .8, 8), ('oil', -.85, .8, -10), ('oil2', .9, .8, 4)], 2: [('tin2', 1.2, .7, 0)], 3: []}}
        b = {-1: {0: [('jug', 1.2, .9, 12)], 1: [('tin', -1.3, .8, 0), ('tin', -.6, .84, 0)], 2: [('oil2', -1.2, .7, 8), ('oil', 1.1, .7, -18)], 3: [('roll', -.6, .6, 0), ('roll', -.1, .6, 0)]}}
        st = {(-1, 2): 'gone'}
    else:
        a = {-1: {0: [('jug', -1.1, .9, 14), ('jug2', -.4, .86, -20)], 1: [('cer0', 1.2, .8, 8), ('cer3', .4, .82, -12)], 2: [('can_r', -1.2, .75, 0), ('can_y', -.75, .7, 0), ('can_b', -1.0, .4, 0)], 3: []}}
        b = {-1: {0: [('soap', .9, .9, -16)], 1: [('chips_r', -1.1, .8, 10), ('chips_y', .9, .8, -14)], 2: [('tray', .6, .64, 6)], 3: [('roll', .4, .6, 0)]}}
        st = {}
    W = 3.96
    unit(W, (-1,), a, rng, st, tags=3).emit(P, (-W / 2, 0, 0)); unit(W, (-1,), b, rng, {}, tags=3).emit(P, (W / 2, 0, 0))
    return P


def cooler(doors, name, stock, states, seed=4):
    """reach-in cooler: aluminium frame, lit mullions, wire shelves, doors: shut / open / smashed / cracked; header sign with raised drops"""
    P = Prop(name); rng = random.Random(seed); DW = 2.5; W = doors * DW + .2; DH = 6.7; y0 = .45; zf = -3.0
    ALU, DK = C('steel', .5, .1), C('steel', .22, 0)
    P.add(drop_bottom(at(box((W, y0, .5), 0), (0, y0 / 2, zf + .2))), C('rubber', .4, 0))
    for k in range(int(W / .5)): P.add(quad(.34, .05, 'z', zf - .052, -W / 2 + .4 + k * .5, .22), SLOT)
    P.add(at(rbox((W + .4, 1.5, 3.2), .06, 1), (0, y0 + DH + .95, zf + 1.55)), C('steel', .44, .1))
    P.add(at(prism_x([(-.08, -.55), (.0, -.6), (0, .6), (-.16, .55)], -W / 2, W / 2), (0, y0 + DH + .95, zf - .05)), C('blue', .4, 0))
    for k in range(doors * 2):                                                 # raised ice crystals on the header
        x = -W / 2 + W * (k + .5) / (doors * 2)
        for r_ in (0, 60, 120): P.add(at(box((.6, .07, .04), 0), (x, y0 + DH + .97, zf - .17), (-8, 0, r_ + k * 10)), C('cream', .82, 0))
    P.add(quad(W, DH, 'z', -.06, 0, y0 + DH / 2), DK)
    for sx in (-1, 1):
        P.add(quad(3.0, DH, 'x', sx * (W / 2 - .01), zf / 2, y0 + DH / 2, flip=sx > 0), C('steel', .3, 0))
        P.add(at(box((.12, 7.6, 3.15), 0), (sx * (W / 2 + .26), 3.8, -1.55)), C('steel', .36, .05))
    P.add(quad(W, 3.0, 'y', y0, 0, zf / 2), C('steel', .3, 0))
    P.add(at(box((W + .6, .4, .12), 0), (0, 8.55, -4.6 + 1.4)), C('steel', .42, .1))
    for d in range(doors):
        x = -W / 2 + .1 + DW * (d + .5)
        for i in range(4):
            y = y0 + .15 + i * 1.62
            if (d, i) in states.get('gone', ()): continue
            b = Sub()
            SW = DW - .56
            for k in range(4): b.add(at(quad(SW, .03, 'y', .012), (0, 0, -.5 - k * .65)), C('steel', .6, .1))                  # wire bars: flat strips (budget)
            for xx in (-1, 1): b.add(at(quad(.03, 2.5, 'y', -.005), (xx * (SW / 2 - .02), 0, -1.5)), C('steel', .5, .1))
            b.add(at(box((SW, .1, .04), 0), (0, .03, -2.62)), C('steel', .7, .1))
            for nm, px, pz, yaw, *tl in stock.get((d, i), []): put(b, PICK[nm](), (px, .02, pz), yaw, tl[0] if tl else (0, 0, 0))
            b.emit(P, (x, y, 0), [(0, 0, 9)] if (d, i) in states.get('hang', ()) else [])
    for d in range(doors + 1):
        x = -W / 2 + .1 + d * DW
        P.add(at(box((.2, DH, .25), 0), (x, y0 + DH / 2, zf)), ALU)
        P.gadd(at(box((.05, DH - .4, .04), 0), (x, y0 + DH / 2, zf + .14)), 'cooler')
    for y in (y0 + .05, y0 + DH): P.add(at(box((W, .2, .25), 0), (0, y, zf)), ALU)
    for d in range(doors):
        x = -W / 2 + .1 + DW * (d + .5); st = states['door'][d]; hs = 1 if d % 2 else -1; g = Sub(); gw, gh = DW - .42, DH - .4
        for yy in (.12, DH - .12): g.add(at(box((DW - .2, .16, .12), 0), (0, yy, 0)), ALU)
        for xx in (-(DW / 2 - .16), DW / 2 - .16): g.add(at(box((.14, DH - .2, .12), 0), (xx, DH / 2, 0)), ALU)
        hx = (DW / 2 - .34) * hs
        g.add(tube([V(hx, DH / 2 - 1.5, -.06), V(hx, DH / 2 - 1.45, -.24), V(hx, DH / 2 + 1.85, -.24), V(hx, DH / 2 + 1.9, -.06)], .045, 5, False, False), C('steel', .8, .1), True)
        g.add(quad(DW - .2, .5, 'z', -.064, 0, .55) if False else at(box((gw, .4, .03), 0), (0, .4, 0)), C('steel', .5, .05))
        if st == 'smashed':
            for x0, n_ in ((-gw / 2, 1), (gw / 2, -1)):
                for k in range(4):
                    y_ = .6 + k * 1.5
                    g.add(prism_z([(x0, y_), (x0 + n_ * rng.uniform(.25, .7), y_ + rng.uniform(.2, .9)), (x0, y_ + rng.uniform(.9, 1.4))], -.012, .012), C('glass', .62, 0))
            for k in range(4):
                x_ = -gw / 2 + k * gw / 4
                g.add(prism_z([(x_, gh + .18), (x_ + gw / 4, gh + .18), (x_ + rng.uniform(.1, .5), gh - rng.uniform(.3, 1.3))], -.012, .012), C('glass', .62, 0))
                g.add(prism_z([(x_, .6), (x_ + rng.uniform(.1, .5), .6 + rng.uniform(.2, .9)), (x_ + gw / 4, .6)], -.012, .012), C('glass', .62, 0))
        else:
            g.add(at(box((gw, gh - .4, .03), 0), (0, DH / 2 + .2, 0)), C('glass', .6, 0))
            if st == 'cracked':
                cx, cy = rng.uniform(-.2, .2), DH * .55
                for k in range(11):
                    a_ = k * math.tau / 11 + rng.uniform(-.2, .2); l1 = rng.uniform(.4, .95); m = V(math.cos(a_ + .1) * l1 * .5, math.sin(a_ + .1) * l1 * .5, 0); e = V(math.cos(a_) * l1, math.sin(a_) * l1, 0)
                    g.add(prism_z([(cx, cy), (cx + m.x - .016 * math.sin(a_), cy + m.y + .016 * math.cos(a_)), (cx + e.x, cy + e.y), (cx + m.x + .016 * math.sin(a_), cy + m.y - .016 * math.cos(a_))], -.03, -.018), C('cream', .9, 0))
        if st in ('open', 'ajar'):
            hinge = -(DW / 2 - .1) * hs; g2 = Sub(); g.emit(g2, (-hinge, 0, 0))
            g2.emit(P, (x + hinge, y0 + .05, zf - .15), [(0, (78 if st == 'open' else 30) * hs, 0)])
        elif st == 'fallen': pass
        else: g.emit(P, (x, y0 + .05, zf - .15))
    return P


def cooler4():
    st = {(0, 0): [('jug', -.5, -2.2, 8), ('jug2', .35, -2.0, -14)], (0, 1): [('water', .6, -2.3, 0)], (0, 2): [('cola', -.6, -2.2, 0), ('cola', -.1, -2.3, 0)], (0, 3): [],
          (1, 0): [('six', .3, -2.0, 14)], (1, 1): [('lime', -.7, -2.2, 0), ('lime', -.2, -2.3, 0), ('lime', .35, -2.1, 0)], (1, 2): [], (1, 3): [('empty', .4, -2.0, 40, (90, 0, 0))],
          (2, 0): [('crush', -.4, -2.2, 0, LAY), ('water', .6, -2.0, 30, (90, 0, 0))], (2, 1): [], (2, 2): [('jug', .5, -2.2, 10)], (2, 3): [('soda', -.7, -2.3, 0), ('soda', -.3, -2.35, 0)],
          (3, 0): [('cola', .6, -2.3, 0)], (3, 1): [('six2', -.5, -2.1, -8)], (3, 2): [('water', -.8, -2.3, 0), ('water', -.4, -2.2, 0)], (3, 3): []}
    return cooler(4, 'LootCooler4', st, {'door': ['cracked', 'shut', 'smashed', 'open'], 'hang': [(2, 2)], 'gone': [(3, 3)]}, 4)


def cooler2():
    st = {(0, 0): [('jug2', .4, -2.1, 14)], (0, 1): [('lime', -.5, -2.2, 0)], (0, 2): [], (0, 3): [('water', .3, -2.3, 0)], (1, 0): [('six', -.2, -2.0, -10)], (1, 1): [('cola', .6, -2.2, 0), ('cola', .1, -2.3, 0)], (1, 2): [('jug', -.5, -2.2, 0)], (1, 3): []}
    return cooler(2, 'LootCooler2', st, {'door': ['ajar', 'cracked'], 'hang': [], 'gone': [(0, 2)]}, 9)


def spill_loot():
    """the floor by the aisles: dropped basket, burst cereal, broken jar, toilet paper run out across the tiles, papers"""
    P = Prop('LootSpill'); rng = random.Random(6); s = Sub()
    put(s, basket(), (-1.5, .5, .6), 24, (0, 0, 98))
    for nm, x, z, yaw, tl, y in (('can_r', -.3, 1.2, 40, LAY, .2), ('can_y', .25, .9, 100, LAY, .2), ('can_b', -.8, 1.7, 10, (0, 0, 0), 0), ('chips_r', .9, 1.7, 200, (82, 0, 0), .17), ('cer0', 1.2, -.2, 30, (90, 0, 0), .16), ('crush', 2.2, 1.0, 0, LAY, .16), ('crushb', -2.2, -.6, 50, LAY, .16), ('empty', -1.2, -1.2, 70, (90, 0, 0), .17), ('tray0', 2.0, -1.2, -30, (0, 0, 0), 0)):
        put(s, PICK[nm](), (x, y, z), yaw, tl)
    for k in range(9):                                                         # cereal
        a_, r_ = rng.uniform(-.7, .7) - .5, rng.uniform(.5, 1.5)
        s.add(at(lathe([(.03, 0), (.07, .01), (.07, .04), (.03, .05)], 5), (1.2 - math.cos(a_) * r_, .0, -.75 - abs(math.sin(a_)) * r_ * .6)), C('yellow', .56, .05))
    pts = [(math.cos(t) * .6 * rng.uniform(.6, 1.1), math.sin(t) * .42 * rng.uniform(.6, 1.1)) for t in [k * math.tau / 11 for k in range(11)]]   # sauce jar
    s.add(at(prism_z(pts, -.004, .008), (.2, .012, -1.5), (90, 0, 0)), C('red', .34, 0))
    for k in range(6):
        a_ = k * 1.1; s.add(at(prism_z([(-.1, 0), (.08, .02), (.02, .2)], -.012, .012), (.2 + math.cos(a_) * rng.uniform(.2, .6), .06, -1.5 + math.sin(a_) * rng.uniform(.15, .5)), (rng.uniform(40, 100), k * 60, 0)), C('glass', .66, 0))
    s.add(at(lathe([(.155, 0), (.155, .09), (0, .1)], 6), (.75, .0, -1.75)), C('yellow', .56), True)
    put(s, roll(), (-2.6, .21, 1.6), 30, LAY)                                  # paper unrolled over the floor
    path = [V(-2.6, .02, 1.5), V(-2.0, .02, .9), V(-1.0, .05, 2.4), V(.2, .02, 2.2), V(1.0, .03, 2.8), V(2.3, .02, 2.3), V(3.0, .02, 2.6)]
    pts = spline(path, 15); L_, R_ = [], []
    for p, q in zip(pts, pts[1:] + [pts[-1] + (pts[-1] - pts[-2])]):
        t = (q - p).normalized(); n_ = V(-t.z, 0, t.x) * .19; L_.append(p + n_); R_.append(p - n_)
    s.add(grid([L_, R_], False, False, V(0, -5, 1.8)), PAPER)
    for x, z, yw in ((2.6, .2, 20), (-2.9, .2, 80), (.5, .2, 140), (-.6, -.6, 50)): s.add(at(prism_z([(-.24, -.16), (.22, -.19), (.25, .15), (-.2, .18)], -.006, .006), (x, .03, z), (87, yw, 0)), PAPER)
    s.emit(P)
    return P


# ------------------------------------------------------------------ courtyard gate (user 2026-11-25: the barricade becomes a door to buy)
def court_gate():
    """brick piers + steel lintel round an 8 x 9 doorway in the chain-link: coping, hazard feet, caged lamps on both sides, a sign,
    razor wire over the top. Opening along X, front -Z (the pool); the door frame and leaves are the map's own."""
    P = Prop('CourtGate'); rng = random.Random(3)
    for sx in (-1, 1):
        x = sx * 4.55
        P.add(at(box((1.0, 9.6, 1.3), 0), (x, 4.8, 0)), S('red', base=.16, up=.04, jit=0))
        for k in range(15):                                                    # brick courses: every other one stands proud, with a vertical joint
            y = .95 + k * .58
            for sz in (-1, 1):
                P.add(quad(1.0, .05, 'z', sz * .655, x, y, flip=sz > 0), C('concrete', .3, 0))
                P.add(quad(.05, .53, 'z', sz * .655, x + (.18 if k % 2 else -.2), y + .29, flip=sz > 0), C('concrete', .3, 0))
            if rng.random() < .35:
                P.add(at(box((.44, .46, .06), 0), (x + rng.choice((-.26, .26)), y + .29, rng.choice((-1, 1)) * .65)), S('red', base=rng.choice((.1, .26)), up=0, jit=0))
        P.add(at(rbox((1.3, .8, 1.6), .06, 1), (x, .4, 0)), C('concrete', .45, .1))
        for sz in (-1, 1):
            for k in range(4): P.add(prism_z([(x - .65 + k * .34, .08), (x - .48 + k * .34, .08), (x - .34 + k * .34, .72), (x - .51 + k * .34, .72)], sz * .805 - .006, sz * .805 + .006), C('yellow', .48, 0))
        _st = Sub(); _stack(_st, [(0, 1.3, 1.6, .06), (.18, 1.4, 1.7, .08), (.34, 1.2, 1.5, .08), (.62, .3, .4, .06)], C('concrete', .5, .1)); _st.emit(P, (x, 9.55, 0))
        for sz in (-1, 1):                                                     # caged lamp: arm, plate, lens, four bars
            z = sz * .68
            P.add(at(box((.4, .55, .06), 0), (x, 7.2, z)), METAL)
            P.add(tube([V(x, 7.3, z), V(x, 7.42, z + sz * .4), V(x, 7.2, z + sz * .52)], .05, 4, False, False), METAL, True)
            P.add(at(lathe([(.26, 0), (.2, .18), (.06, .26), (0, .27)], 8), (x, 7.0, z + sz * .52)), C('steel', .35), True)
            P.gadd(at(lathe([(0, -.34), (.13, -.28), (.16, 0)], 7), (x, 7.0, z + sz * .52)), 'sodium')
            for k in range(3):
                a = k * math.tau / 3 + .4; c, s_ = math.cos(a) * .22, math.sin(a) * .22
                P.add(tube([V(x + c, 7.02, z + sz * .52 + s_), V(x + c, 6.72, z + sz * .52 + s_), V(x, 6.58, z + sz * .52)], .018, 3, False, False), METAL)
    P.add(tube([V(4.1, 7.1, .7), V(4.1, 9.3, .7), V(-4.2, 9.3, .7), V(-4.2, 7.1, .7)], .04, 4, False, False), METAL, True)
    for y, w, h in ((9.12, 1.1, .14), (9.95, 1.1, .14)): P.add(at(box((8.2, h, w), 0), (0, y, 0)), S('steel', base=.34, up=.1, jit=.02))      # I-beam
    P.add(at(box((8.2, .74, .2), 0), (0, 9.54, 0)), S('steel', base=.26, up=0, jit=.02))
    for x in (-3, -1, 1, 3):
        for sz in (-1, 1): P.add(at(box((.1, .74, .4), 0), (x, 9.54, sz * .3)), S('steel', base=.3, up=.05, jit=0))
    b = Sub()                                                                  # sign on the pool side, hung on two chains' worth of bracket
    b.add(at(rbox((5.0, 1.0, .14), .04, 1), (0, 0, 0)), C('red', .36)); b.add(at(box((4.7, .72, .05), 0), (0, 0, -.085)), C('cream', .62))
    b.emit(P, (0, 9.55, -.64))
    q = Prop('t'); text3d(q, 'COURTYARD', .62, .05, (0, 9.55, -.765), 'red', .36, res=1, bev=0)
    from ls_props3 import _merge
    _merge(P, q)
    coil = [V(-4.9 + t * 9.8, 10.62 + math.sin(t * math.tau * 7) * .36, math.cos(t * math.tau * 7) * .36) for t in [k / 49 for k in range(50)]]
    P.add(tube(coil, .03, 3, False, False), C('steel', .6, .1))
    for k in range(0, 49, 4):
        p = coil[k]; P.add(at(prism_z([(-.12, 0), (0, .025), (.12, 0), (0, -.025)], -.006, .006), tuple(p), (rng.uniform(0, 180), rng.uniform(0, 180), 0)), C('steel', .75, 0))
    for x in (-4.5, -1.5, 1.5, 4.5): P.add(tube([V(x, 10.0, 0), V(x, 10.3, 0)], .04, 4, False, False), METAL)
    for k, (x, z, r) in enumerate(((-5.0, -1.2, 8), (-4.1, -1.35, -12), (-4.6, -1.28, 4), (4.6, 1.25, 10))):      # sandbags at the feet
        P.add(at(rbox((.95, .36, .55), .14, 1), (x, .18 if k != 2 else .5, z), (0, r, 0)), S('dirt', base=.5, up=.15, jit=0), True)
    return P


# ------------------------------------------------------------------ poolside seats (user 2026-11-25: the lot is part of the pool)
def _chair(s, col='cream', v=.62):
    """stacking garden chair: sloped seat, curved slatted back, arms, splayed legs"""
    SH = S(col, base=v, up=.12, jit=0)
    s.add(at(prism_x([(-.72, 1.5), (.62, 1.36), (.62, 1.46), (-.72, 1.6)], -.66, .66), (0, 0, 0)), SH)
    for k in range(5):
        x = -.5 + k * .25
        s.add(prism_x([(.58, 1.4), (.66, 1.4), (1.0, 2.95), (.92, 2.97)], x - .08, x + .08), SH)
    s.add(at(prism_x([(.86, 2.86), (.98, 2.82), (1.06, 3.1), (.94, 3.12)], -.66, .66), (0, 0, 0)), SH)
    for sx in (-1, 1):
        s.add(tube([V(sx * .66, 0, -.82), V(sx * .68, 1.5, -.66), V(sx * .74, 2.2, -.6), V(sx * .74, 2.28, .3), V(sx * .66, 2.2, .78)], .07, 4, False, False), SH)
        s.add(tube([V(sx * .7, 0, .86), V(sx * .62, 1.45, .56)], .07, 4, False, False), SH)


def patio_set():
    """round table with a furled, torn parasol leaning off true, four plastic chairs (one on its back), a tray of old drinks"""
    P = Prop('PatioSet'); rng = random.Random(4)
    P.add(at(lathe([(1.62, 2.62), (1.7, 2.68), (1.66, 2.76), (.1, 2.78)], 14), (0, 0, 0)), C('cream', .6, .12), True)
    P.add(lathe([(.7, 0), (.66, .1), (.14, .22), (.1, 2.64)], 8), C('steel', .4, .1), True)
    u = Sub()                                                                  # parasol: pole, half-open canopy with a panel gone, finial
    u.add(tube([V(0, 2.5, 0), V(0, 8.0, 0)], .07, 5, False, True), C('steel', .6, .1), True)
    n = 8
    for k in range(n):
        if k == 5: continue
        a0, a1 = k * math.tau / n, (k + 1) * math.tau / n; am = (a0 + a1) / 2
        pts = lambda r, y, a: V(math.cos(a) * r, y, math.sin(a) * r)
        sh = C('teal', .5, .12) if k % 2 else C('cream', .66, .12)
        for side in (1, -1):
            rows = [[pts(.06, 7.9, a0), pts(.06, 7.9, a1)], [pts(1.3, 7.25, a0), pts(1.3, 7.25, a1)], [pts(2.3, 6.25, a0), pts(2.3, 6.25, a1)], [pts(2.34, 5.95, a0), pts(2.22, 5.8, am) * .5 + pts(2.34, 5.95, a1) * .5]]
            u.add(grid(rows, False, False, V(0, 5.5, 0) if side > 0 else pts(3, 9.5, am)), sh)
        u.add(tube([pts(.1, 7.86, a0), pts(1.28, 7.2, a0), pts(2.28, 6.2, a0)], .02, 3, False, False), C('steel', .5))
    u.add(at(lathe([(.1, 0), (.12, .1), (0, .26)], 6), (0, 7.95, 0)), C('red', .5))
    u.emit(P, (0, 0, 0), [(0, 0, 4)])
    for x, z, yaw, tilt in ((0, 2.6, 0, None), (2.7, -.2, 96, None), (-.4, -2.7, 172, None), (-3.0, 1.0, 250, (-88, 0, 0))):
        c = Sub(); _chair(c)
        c.emit(P, (x, 0 if tilt is None else 1.06, z), ([tilt] if tilt else []) + [(0, yaw, 0)])
    put(P, can('red', opened=False), (.6, 2.78, .5), 20); put(P, bottle('cream', ('glass', .6), .9, .16, .8), (-.5, 2.78, -.3), 0)
    put(P, soda('blue', True), (.1, 2.78, -.8), 40)
    return P


def patio_bench():
    """park bench: iron ends, five worn slats, one broken"""
    P = Prop('PatioBench'); W = 5.4
    for sx in (-1, 1):
        x = sx * (W / 2 - .35)
        P.add(tube([V(x, 0, -.62), V(x, 1.35, -.55), V(x, 1.5, .3), V(x, 3.0, .72)], .09, 4, False, True), C('rubber', .4, .1), True)
        P.add(tube([V(x, 0, .7), V(x, 1.45, .3)], .09, 4, False, False), C('rubber', .4, .1), True)
        P.add(tube([V(x, 1.4, -.55), V(x, 2.25, -.6), V(x, 2.3, .4)], .07, 4, False, False), C('rubber', .4, .1), True)
    for k in range(3): P.add(at(box((W, .12, .34), .02), (0, 1.52, -.42 + k * .38), (0, 0, 0)), S('wood', base=.46 - k * .04, up=.14, jit=.03))
    for k, (y, z) in enumerate(((2.1, .52), (2.6, .66))):
        if k == 0: P.add(at(box((W * .55, .34, .12), .02), (-W * .22, y, z), (16, 0, 0)), S('wood', base=.42, up=.12, jit=.03)); P.add(at(box((W * .35, .34, .12), .02), (W * .34, y - .22, z - .06), (16, 0, -13)), S('wood', base=.38, up=.12, jit=.03))
        else: P.add(at(box((W, .34, .12), .02), (0, y, z), (16, 0, 0)), S('wood', base=.44, up=.12, jit=.03))
    return P
