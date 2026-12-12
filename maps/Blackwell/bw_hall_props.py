# Blackwell Z1 props: the reception's furniture and fixtures (real parts at real scale, 1 stud ~ 1 ft).
# Every prop: origin bottom centre, front -Z; wall props have their back on z = 0 and face -z.
from bw_kit import *
import math, random

OAK = lambda b=.42, s=0: S('oak', base=b, up=.15, jit=.04, seed=s)
IRON = lambda b=.38, s=0: S('iron', base=b, up=.2, jit=.04, seed=s)
BRASS = lambda b=.55, s=0: S('brass', base=b, up=.22, jit=.04, seed=s)
PAPER = lambda b=.82, s=0: S('plaster', base=b, up=.05, jit=.06, seed=s)


def sheet(P, c, w, h, rot, sh):
    """one paper sheet / thin card: a flat quad, both sides"""
    for flip in (False, True):
        bm = quad(w, h, 'y', 0, 0, 0, flip); at(bm, (0, 0, 0), rot); at(bm, c); P.add(bm, sh)


def front_desk():
    """reception counter: panelled oak front + plinth, overhanging top; 12 long, counter 3.6. Its glazed screen + the
    bell, ledger, inkstand and cards is front_desk_screen() (a separate prop, collision none: its top at 8 was a perch
    reached from the counter, review 2026-12-11)"""
    P = Prop('FrontDesk'); L, D, H = 12.0, 2.6, 3.6; rng = random.Random(2)
    P.add(drop_bottom(at(box((L, .5, D), .04), (0, .25, 0))), OAK(.26))                                   # plinth
    P.add(at(box((L - .2, H - .7, D - .3), 0), (0, .5 + (H - .7) / 2, .1)), OAK(.36))                      # carcass
    for k in range(5):                                                                                     # front panels
        x = -L / 2 + (k + .5) * L / 5
        P.add(at(box((L / 5 - .6, H - 1.6, .08), .03), (x, 2.0, -D / 2 + .08)), OAK(.5, k))
        P.add(at(box((L / 5 - .3, H - 1.3, .05), 0), (x, 2.0, -D / 2 + .1)), OAK(.3, k))
        P.add(at(box((.3, H - .8, .12), .03), (-L / 2 + k * L / 5, 2.0, -D / 2 + .05)), OAK(.42))
    P.add(at(box((L + .5, .22, D + .4), .06), (0, H - .11, 0)), OAK(.56))                                  # top
    return P


def pigeonholes():
    """wall cabinet of pigeonholes (mail / patient files) behind the desk: 5 x 4 cells, some stuffed with papers"""
    P = Prop('Pigeonholes'); W, H, D = 6.0, 6.0, 1.3; rng = random.Random(4)
    P.add(at(box((W, .2, D), .03), (0, 2.0, -D / 2)), OAK(.4)); P.add(at(box((W + .3, .25, D + .15), .04), (0, 2.0 + H, -D / 2 - .05)), OAK(.5))
    P.add(at(box((W, H, .1), 0), (0, 2.0 + H / 2, -.05)), OAK(.24))
    for k in range(6): P.add(at(box((.12, H, D), 0), (-W / 2 + k * W / 5, 2.0 + H / 2, -D / 2)), OAK(.44))
    for j in range(1, 4): P.add(at(box((W, .1, D), 0), (0, 2.0 + j * H / 4, -D / 2)), OAK(.44))
    for i in range(5):
        for j in range(4):
            if rng.random() < .55:
                x = -W / 2 + (i + .5) * W / 5; y = 2.1 + j * H / 4
                for t in range(rng.randint(2, 5)):
                    P.add(at(box((.9, .04, 1.0), 0), (x, y + .05 + t * .06, -.6), (0, rng.uniform(-8, 8), rng.uniform(-3, 3))), PAPER(.7 + rng.uniform(-.1, .1), t))
    P.add(drop_bottom(at(box((W, 2.0, D), .03), (0, 1.0, -D / 2))), OAK(.34))      # base cupboard
    for s in (-1, 1): P.add(at(box((W / 2 - .3, 1.6, .06), .02), (s * W / 4, 1.0, -D - .02)), OAK(.48))
    return P


def front_desk_screen():
    """the front desk's glazed screen on iron posts with an arched hatch + the counter clutter (same local frame as
    front_desk); collision none, the counter under it is the barrier"""
    P = Prop('DeskScreen'); L, D, H = 12.0, 2.6, 3.6
    # glazed screen: iron posts + head rail, wired glass panes, an arched hatch over the counter centre
    for k in range(5):
        x = -L / 2 + .2 + k * (L - .4) / 4
        P.add(at(box((.18, 4.2, .18), .03), (x, H + 2.1, .5)), IRON(.36))
    P.add(at(box((L, .3, .3), .04), (0, H + 4.3, .5)), IRON(.36))
    P.add(at(box((L, .16, .3), .02), (0, H + .3, .5)), IRON(.4))
    for k in range(4):
        x = -L / 2 + .2 + (k + .5) * (L - .4) / 4
        if k == 1:                                   # the hatch bay: arch head, open (glass gone)
            arc = [V(x + math.cos(t) * 1.0, H + 2.6 + math.sin(t) * 1.0, .5) for t in [math.pi * i / 10 for i in range(11)]]
            P.add(tube(arc, .08, 4, False, False), IRON(.4))
            for s in (-1, 1): P.add(at(box((.1, 2.2, .1), 0), (x + s * 1.0, H + 1.5, .5)), IRON(.4))
            continue
        P.add(quad((L - .4) / 4 - .25, 3.8, 'z', .48, x, H + 2.3), S('glass', base=.3, up=0, jit=.04, seed=k))
        P.add(quad((L - .4) / 4 - .25, 3.8, 'z', .52, x, H + 2.3, flip=True), S('glass', base=.26, up=0, jit=.04, seed=k))
        P.add(hull([V(x - .9, H + 3.9, .47), V(x - .2, H + 3.9, .47), V(x - .9, H + 3.0, .47), V(x - .9, H + 3.9, .465)]), S('glass', base=.55, up=0))  # sheen
        for j in range(1, 6):                       # wire grid of the wired glass
            P.add(quad((L - .4) / 4 - .25, .03, 'z', .46, x, H + .4 + j * .62), IRON(.5))
    rng = random.Random(2)
    # on the counter: bell, ledger (open), inkstand, scattered admission cards
    P.add(at(lathe([(.32, 0), (.32, .05), (.28, .1), (.26, .3), (.12, .42), (0, .44)], 10), (-2.2, H, -.5)), BRASS(.6), True)
    P.add(at(cyl(.05, .1, 6), (-2.2, H + .44, -.5)), BRASS(.7))
    for s in (-1, 1):
        P.add(at(box((.9, .12, 1.3), .02), (1.2 + s * .47, H + .06, -.4), (0, 0, s * -4)), PAPER(.78, s + 3))
    P.add(at(box((1.9, .08, 1.4), .02), (1.2, H + .02, -.4)), S('oak', base=.2))
    P.add(at(box((.6, .2, .4), .03), (3.6, H + .1, -.2)), BRASS(.42))
    for k in range(2): P.add(at(cyl(.1, .18, 6), (3.45 + k * .3, H + .2, -.2)), S('glass', base=.3))
    for k in range(6):
        P.add(settle(P, at(box((.55, .012, .8), 0), (rng.uniform(-5, 5), H + 1.0, rng.uniform(-1, .9)), (0, rng.uniform(0, 180), 0)), -(.002 + k * .003), H), PAPER(.85, k))   # closed cards, dropped on the counter / ledger / each other
    return P


def bench(seed=0, n=3):
    """waiting bench: oak slat seat + back on cast-iron scroll ends and arm rests, seat dividers (n seats). Support chain
    (user 2026-12-12: arms floated, back panels crooked): the back leg runs STRAIGHT from the seat rail to the top, the
    back slats sit on its front face parallel to it; each arm ends in the back post, its oak cap from the front leg to it"""
    P = Prop('Bench%d_s%d' % (n, seed)); L = n * 2.0; rng = random.Random(seed)
    b0, b1 = V(0, 1.0, .55), V(0, 3.4, 1.0)                      # back post line
    post_z = lambda y: b0.z + (y - b0.y) * (b1.z - b0.z) / (b1.y - b0.y)
    tilt = math.degrees(math.atan2(b1.z - b0.z, b1.y - b0.y))
    for k in range(n + 1):
        x = -L / 2 + k * L / n
        # cast end / divider: front leg, back leg sweeping up into the back post, arm rest
        P.add(tube([V(x, -.1, -.9), V(x, .9, -.85), V(x, 1.6, -.7)], .1, 4), IRON(.36), True)
        P.add(tube([V(x, -.1, .7), V(x, 1.0, .55), V(x, 3.4, 1.0)], .1, 4), IRON(.36), True)
        P.add(tube([V(x, 1.6, -.7), V(x, 2.3, -.55), V(x, 2.35, .3), V(x, 2.25, post_z(2.25) - .02)], .08, 4), IRON(.4), True)
        za, zb = -.6, post_z(2.4) - .08
        P.add(at(box((.14, .1, zb - za), .03), (x, 2.42, (za + zb) / 2)), OAK(.55))
    for j in range(5):                                       # seat slats
        P.add(at(box((L + .2, .12, .3), .03), (0, 1.6, -.75 + j * .34)), OAK(.5 + rng.uniform(-.06, .06), j))
    for j in range(4):                                       # back slats, parallel to the posts, on their front face
        y = 2.1 + j * .38
        P.add(at(box((L + .1, .26, .1), .03), (0, y, post_z(y) - .12), (tilt, 0, 0)), OAK(.48 + rng.uniform(-.05, .05), j + 9))
    P.add(at(box((L + .3, .14, .14), .03), (0, 1.48, -.3)), IRON(.3))                # stretcher
    return P


def wall_clock():
    """stopped wall clock: deep oak case, glass bezel, cream face, 12 tick marks, hands at 3:47, pendulum box under"""
    P = Prop('WallClock'); R = 1.4; y = 2.4
    P.add(at(cyl(R + .2, .45, 18, .05), (0, y, -.45 / 2 - 0), (90, 0, 0)), OAK(.4), True)
    P.add(at(ring_tube(V(0, y, -.5), R + .05, .1, 18, 5, 'Z'), (0, 0, 0)), BRASS(.55))
    P.add(at(cyl(R, .04, 18), (0, y, -.47), (90, 0, 0)), S('plaster', base=.82, up=0, jit=0), True)
    for k in range(12):
        t = k * math.tau / 12; L = .3 if k % 3 == 0 else .16
        P.add(at(box((.07, L, .02), 0), (math.sin(t) * (R - .3), y + math.cos(t) * (R - .3), -.5), (0, 0, -math.degrees(t))), IRON(.2))
    for ang, L, w in ((-(3 + 47 / 60) * 30, .7, .09), (-47 * 6, 1.05, .06)):
        P.add(at(box((w, L, .02), 0), (math.sin(math.radians(-ang)) * L / 2, y + math.cos(math.radians(-ang)) * L / 2, -.53), (0, 0, ang)), IRON(.15))
    P.add(at(box((1.3, 2.1, .4), .05), (0, .55, -.2)), OAK(.36))
    P.add(at(box((.9, 1.5, .05), 0), (0, .6, -.42)), S('glass', base=.35, up=0))
    P.add(at(cyl(.3, .04, 10), (0, .3, -.3), (90, 0, 0)), BRASS(.5))
    return P


def notice_board(seed=0):
    """cork board in an oak frame with pinned notices (blank: text is a SurfaceGui), one sheet torn and hanging"""
    P = Prop('NoticeBoard_s%d' % seed); W, H = 5.0, 3.4; rng = random.Random(seed)
    P.add(at(box((W, H, .15), 0), (0, H / 2, -.08)), S('canvas', base=.42, up=0, jit=.03))
    for (w, h, x, y) in ((W + .3, .25, 0, 0), (W + .3, .25, 0, H), (.25, H, -W / 2, H / 2), (.25, H, W / 2, H / 2)):
        P.add(at(box((w, h, .25), .04), (x, y, -.12)), OAK(.42))
    for k in range(7):
        x, y = rng.uniform(-W / 2 + .7, W / 2 - .7), rng.uniform(.6, H - .6)
        w, h = rng.uniform(.7, 1.1), rng.uniform(.9, 1.3); rot = rng.uniform(-8, 8)
        P.add(at(quad(w, h, 'z', 0), (x, y, -.17 - k * .004), (0, 0, rot)), PAPER(.8 + rng.uniform(-.1, .08), k))
        P.add(at(cyl(.05, .05, 5), (x, y + h / 2 - .1, -.2 - k * .004), (90, 0, 0)), S('steel' if k % 3 == 0 else 'brass', base=.5))
    P.add(at(quad(.9, 1.2, 'z', 0), (1.5, .2, -.3), (25, 0, 32)), PAPER(.72))                # torn sheet hanging
    return P


def radiator(sections=10):
    """cast-iron column radiator on feet: rounded sections, top + bottom manifolds, a valve and pipe stub"""
    P = Prop('Radiator%d' % sections); L = sections * .3; H = 3.0
    for k in range(sections):
        x = -L / 2 + (k + .5) * .3
        for z in (-.35, -.65):
            P.add(at(cyl(.11, H - .4, 6), (x, .35, z)), IRON(.4 + (k % 2) * .03))
        P.add(at(box((.22, .2, .5), .04), (x, H - .15, -.5)), IRON(.45))
    for y in (.45, H - .3):
        P.add(at(box((L, .16, .2), .03), (0, y, -.5)), IRON(.36))
    for s in (-1, 1): P.add(drop_bottom(at(box((.25, .4, .7), .04), (s * (L / 2 - .3), .2, -.5))), IRON(.32))
    P.add(tube([V(L / 2, .45, -.5), V(L / 2 + .5, .45, -.5), V(L / 2 + .5, -.3, -.5)], .09, 6), IRON(.35), True)
    P.add(at(cyl(.16, .3, 8), (L / 2 + .25, .3, -.5)), BRASS(.4))
    P.add(at(cyl(.06, .3, 6), (L / 2 + .25, .6, -.5)), BRASS(.5)); P.add(at(cyl(.2, .06, 8), (L / 2 + .25, .9, -.5)), IRON(.3))
    return P


def battery_lamp():
    """emergency lighting unit: steel battery box on a bracket, two swivel lamp heads (amber glow), a test button"""
    P = Prop('BatteryLamp')
    P.add(at(box((1.6, .9, .7), .06), (0, .45, -.35)), S('paint', base=.4, up=.15, jit=.03))
    P.add(at(box((1.7, .12, .8), .03), (0, .9, -.35)), S('steel', base=.5))
    P.add(at(box((1.8, .15, .75), .03), (0, -.05, -.35)), S('steel', base=.4))
    for s in (-1, 1):
        x = s * .55
        P.add(at(cyl(.06, .35, 6), (x, .95, -.4)), S('steel', base=.45))
        head = at(lathe([(0, 0), (.1, 0), (.28, .12), (.32, .42)], 10), (0, 0, 0), (-105, s * 22, 0)); at(head, (x, 1.3, -.45))
        P.add(head, S('steel', base=.35, up=.2), True)
        g = at(cyl(.27, .03, 10), (0, .4, 0), (0, 0, 0)); at(g, (0, 0, 0), (-105, s * 22, 0)); at(g, (x, 1.3, -.45)); P.gadd(g, 'amber')
    P.add(at(cyl(.08, .06, 6), (.55, .45, -.72), (90, 0, 0)), S('red', base=.5))
    return P


def door_boards(w=8.0, h=11.0, seed=0):
    """planks nailed across the boarded front doors + an iron bar through the handles with a padlocked chain"""
    P = Prop('DoorBoards_s%d' % seed); rng = random.Random(seed)
    ys = [1.5, 3.6, 5.4, 7.6, 9.4]
    for k, y in enumerate(ys):
        L = w + rng.uniform(.6, 1.4); rot = rng.uniform(-14, 14)
        P.add(at(box((L, .75, .16), .03), (rng.uniform(-.3, .3), y, -.2 - k * .02), (0, 0, rot)), OAK(.42 + rng.uniform(-.08, .08), k))
        for s in (-1, 1):
            q = V(s * (L / 2 - .4) * math.cos(math.radians(rot)), y + s * (L / 2 - .4) * math.sin(math.radians(rot)), -.3 - k * .02)
            P.add(at(cyl(.05, .04, 5), q, (90, 0, 0)), IRON(.5))
    P.add(at(box((w + 1.4, .3, .3), .04), (0, 4.6, -.5)), IRON(.3))
    # the chain: links .24 apart along the sag (each through the next; at .6 apart they hung apart in the air)
    knots = [V(-.6, 4.6, -.55), V(-.3, 4.0, -.6), V(0, 3.7, -.62), V(.3, 4.0, -.6), V(.6, 4.6, -.55)]
    pts = []
    for a, b in zip(knots, knots[1:]):
        n = max(1, int((b - a).length / .24 + .5)); pts += [a.lerp(b, i / n) for i in range(n)]
    pts.append(knots[-1])
    for i, p in enumerate(pts):
        P.add(ring_tube(p, .16, .04, 8, 3, 'X' if i % 2 else 'Z'), IRON(.45))
    P.add(at(box((.4, .5, .2), .05), (0, 3.4, -.65)), BRASS(.4))
    return P


def sealed_door(w=8.0, h=9.5, seed=0):
    """a walled-up Floor 2 doorway seen from the hall well (2026-12-11 rework): the oak double leaves shut flush in the
    architrave (bw_hall trims it), a steel hasp bar across + planks nailed jamb to jamb, a stencilled plate left blank
    (no text in geometry). Back on z 0 (the wall face), front -z."""
    P = Prop('SealedDoor_s%d' % seed); rng = random.Random(seed + 40)
    for k, sx in enumerate((-1, 1)):
        x = sx * w / 4
        P.add(at(box((w / 2 - .08, h - .05, .2), .03), (x, (h - .05) / 2, -.1)), OAK(.36, k))
        for yy, hh in ((h * .62, h * .3), (h * .2, h * .3)):
            P.add(at(box((w / 2 - .9, hh, .06), .02), (x, yy + hh / 2 - h * .02, -.23)), OAK(.46, k + 2))
        P.add(at(box((.22, 1.1, .06), 0), (x - sx * (w / 4 - .5), h * .5, -.24)), BRASS(.45))
    ys = [1.4, 3.3, 5.6, 7.7]
    for k, y in enumerate(ys):
        L = w + rng.uniform(.8, 1.3); rot = rng.uniform(-12, 12)
        P.add(at(box((L, .7, .16), .03), (rng.uniform(-.2, .2), y, -.42 - k * .02), (0, 0, rot)), OAK(.4 + rng.uniform(-.06, .06), k + 5))
        for s_ in (-1, 1):
            q = V(s_ * (L / 2 - .4) * math.cos(math.radians(rot)), y + s_ * (L / 2 - .4) * math.sin(math.radians(rot)), -.52 - k * .02)
            P.add(at(cyl(.05, .04, 5), q, (90, 0, 0)), IRON(.5))
    P.add(at(box((w + 1.0, .32, .26), .04), (0, h * .47, -.72)), IRON(.32))                    # hasp bar over the boards
    for sx in (-1, 1): P.add(at(box((.5, .8, .3), .04), (sx * (w / 2 + .2), h * .47, -.6)), IRON(.28))
    P.add(at(box((.45, .55, .22), .05), (0, h * .47 - .45, -.9)), BRASS(.4))                   # padlock
    return P


def wheelchair(seed=0):
    """1930s wooden wheelchair: cane seat + back in a bentwood frame, two big spoked wheels, small front castors, footrest"""
    P = Prop('Wheelchair_s%d' % seed)
    for s in (-1, 1):
        x = s * 1.05
        P.add(ring_tube(V(x, 1.6, .2), 1.55, .07, 14, 4, 'X'), S('iron', base=.2))
        P.add(ring_tube(V(x - s * .1, 1.6, .2), 1.35, .05, 12, 3, 'X'), IRON(.45))
        for k in range(6):
            t = k * math.tau / 6
            P.add(tube([V(x, 1.6, .2), V(x, 1.6 + math.sin(t) * 1.5, .2 + math.cos(t) * 1.5)], .03, 3, False, False), IRON(.5))
        P.add(at(cyl(.15, .3, 8), (x, 1.6, .2), (0, 0, 90)), IRON(.4))
        P.add(ring_tube(V(s * .75, .3, -1.4), .3, .05, 10, 4, 'X'), IRON(.25))
        P.add(tube([V(s * .8, 2.0, -1.2), V(s * .8, .6, -1.4)], .06, 5), OAK(.4))
        P.add(tube([V(s * .8, 1.9, -1.1), V(s * .8, 2.0, .3), V(s * .8, 4.4, .75)], .08, 5), OAK(.45), True)
        P.add(tube([V(s * .8, 1.95, -1.12), V(s * .8, 2.8, -1.0), V(s * .8, 2.9, .44)], .07, 5), OAK(.5))   # arm: front post up, back into the frame
    P.add(at(box((1.6, .12, 1.4), .03), (0, 2.0, -.45)), S('canvas', base=.55))
    P.add(at(box((1.6, 2.0, .1), .03), (0, 3.2, .55), (-14, 0, 0)), S('canvas', base=.5))
    P.add(at(box((1.4, .1, .6), .02), (0, .7, -1.75), (20, 0, 0)), OAK(.4))
    return P


def book_spill(seed=0, n=14, r=2.6):
    """books fallen out of a toppled case: lying flat, some open (two leaves), a few stacked"""
    P = Prop('BookSpill_s%d' % seed); rng = random.Random(seed)
    for k in range(n):
        a = rng.uniform(-1.2, 1.2); d = r * math.sqrt(rng.random()); c = (math.sin(a) * d * 1.6, 0, -math.cos(a) * d)
        col = S(rng.choice(['oak', 'paint', 'canvas', 'brick']), base=rng.uniform(.25, .5), up=.1, jit=.05, seed=k)
        bw, bh, bt = rng.uniform(.7, 1.0), rng.uniform(.9, 1.3), rng.uniform(.18, .3); yaw = rng.uniform(0, 180)
        if k % 4 == 0:                              # open, face down: two leaves in a shallow tent
            for s in (-1, 1): P.add(at(box((bw, .08, bh), 0), (c[0] + s * bw * .45, .1, c[2]), (0, yaw, s * 10)), col)
        else: P.add(at(box((bw, bt, bh), .02), (c[0], bt / 2 + (bt if k % 5 == 1 else 0), c[2]), (0, yaw, 0)), col)
    return P


def paper_drift(seed=0, n=18, r=3.0):
    """loose papers + file folders spilled on the floor"""
    P = Prop('Papers_s%d' % seed); rng = random.Random(seed)
    for k in range(n):
        a = rng.uniform(0, math.tau); d = r * math.sqrt(rng.random())
        c = (math.cos(a) * d, .012 + k * .0008, math.sin(a) * d)               # all within .03 of the floor (no sheet in the air)
        if k % 5 == 0: P.add(at(box((.9, .05, 1.2), 0), c, (rng.uniform(-3, 3), rng.uniform(0, 180), 0)), S('canvas', base=.62, seed=k))
        else: sheet(P, c, .6, .85, (rng.uniform(-.7, .7), rng.uniform(0, 180), rng.uniform(-.7, .7)), PAPER(.82 + rng.uniform(-.1, .06), k))
    return P
