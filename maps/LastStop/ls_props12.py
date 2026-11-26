# Last Stop v2 prop kit, part 12 (user 2026-11-25): motel window flicker fixed (glass / curtains / door panels / AC slats
# sat 0.01-0.02 off the faces behind them), open motel stairs on thin posts (no closed wedge under the flight), and the
# forecourt price pylon + the roadside motel sign rebuilt. Same prop names as before: Build/Remodel.renew swaps them in place.
from ls_props11 import *
import ls_props2 as _P2
from ls_props8 import _loft
from ls_props7 import _outward

RUST, RUST_D = S('dirt', base=.36, up=.05, jit=.03), S('dirt', base=.22, up=.03, jit=.02)


def _facing(pts, z):
    """a flat polygon in the X-Y plane at depth z, facing -z, fanned from its centre (no folds, no back)"""
    bm = bmesh.new(); cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    c = bm.verts.new((cx, cy, z)); vs = [bm.verts.new((x, y, z)) for x, y in pts]
    for i in range(len(vs)):
        f = bm.faces.new((c, vs[i], vs[(i + 1) % len(vs)])); f.normal_update()
        if f.normal.z > 0: f.normal_flip()
    return bm


class _Rec(Sub):
    """a Sub that text3d / other prop builders can write into, emitted later with a turn"""
    pass


# ------------------------------------------------------------------ motel room front, layered with real gaps
def motel_unit(level=0, door_open=False, seed=1):
    rng = random.Random(seed); P = Prop('MotelUnit_%d%s_s%d' % (level, '_open' if door_open else '', seed))
    dx = -3.4
    for sx in (-1, 1): B(P, (.3, 7.3, .3), (dx + sx * 1.7, 3.65, -.15), 'cream', .03, base=.9)
    B(P, (3.7, .4, .3), (dx, 7.1, -.15), 'cream', .03, base=.9)
    if door_open:
        P.add(quad(3.1, 6.9, 'z', -.04, dx, 3.45), S('rubber', base=.1, up=0, jit=0))
        lf = Sub(); lf.add(at(box((3.0, 6.8, .18), .03), (1.5, 3.45, 0)), S('teal', base=.5, up=.05, jit=.03, seed=seed))
        lf.add(at(cyl(.12, .2, 6), (2.6, 3.4, -.15), (90, 0, 0)), S('yellow', base=.7, up=.1, jit=0))
        lf.emit(P, (dx - 1.55, 0, -.32), [(0, 15, 0)])
        plate_z = -.34
    else:
        P.add(at(box((3.1, 6.9, .2), .03), (dx, 3.45, -.2)), S('teal', base=.5, up=.05, jit=.03, seed=seed))      # leaf: -.1 .. -.3
        for y in (1.6, 4.6): P.add(quad(2.4, 2.2, 'z', -.34, dx, y), S('teal', base=.42, up=0, jit=0))                 # panels 0.04 proud of the leaf
        P.add(at(cyl(.12, .2, 6), (dx + 1.2, 3.4, -.4), (90, 0, 0)), S('yellow', base=.7, up=.1, jit=0))
        plate_z = -.31
    P.add(quad(.8, .5, 'z', plate_z - .04, dx, 6.0), S('steel', base=.75, up=0, jit=0))
    # window: frame bars stand proud, the glass sits deep in it, curtains a clear step in front of the glass
    wx, wy, ww, wh = 2.4, 4.6, 5.4, 4.2
    for sy in (-1, 1): B(P, (ww, .3, .42), (wx, wy + sy * (wh / 2 - .15), -.21), 'cream', .0, base=.9)
    for sx in (-1, 1): B(P, (.3, wh - .6, .42), (wx + sx * (ww / 2 - .15), wy, -.21), 'cream', .0, base=.9)
    P.add(quad(ww - .5, wh - .5, 'z', -.06, wx, wy), S('glass', base=.25, up=0, jit=0))
    for k in range(3): P.add(quad(.7, 3.3, 'z', -.14 - k * .03, wx - 1.8 + k * .5 + rng.uniform(-.1, .1), wy), S(rng.choice(['cream', 'red', 'yellow']), base=.5, up=0, jit=0))
    P.add(at(box((.12, wh - .6, .1), 0), (wx, wy, -.26)), S('cream', base=.85, up=0, jit=0))
    B(P, (6.0, .25, .5), (wx, 2.45, -.45), 'concrete', .03, base=.65)
    B(P, (2.4, 1.4, 1.6), (wx + 1.2, 1.5, -.8), 'cream', .06, base=.65, up=.1)
    for k in range(6): P.add(quad(2.0, .07, 'z', -1.64, wx + 1.2, 1.0 + k * .17), S('rubber', base=.3, up=0, jit=0))
    P.add(at(lathe([(.3, 0), (.32, .5), (.18, .7), (0, .72)], 8), (dx + 2.3, 6.2, -.35)), S('rubber', base=.4, up=.2, jit=0), True)
    P.gadd(at(cyl(.22, .4, 8), (dx + 2.3, 6.1, -.35)), 'amber')
    if level == 0: B(P, (4.2, .35, 1.6), (dx, .1, -.8), 'concrete', .04, base=.6)
    return P


# ------------------------------------------------------------------ open steel stair on thin posts
def stair(H=10.0, W=4.5):
    """two channel stringers, concrete treads with yellow nosing, handrails; the flight stands on slim square posts
    with base plates and a cross beam each (open underneath, like a real motel stair). Runs up toward -z, origin = foot."""
    P = Prop('Stair%d' % int(H)); n = int(H / .65); run = n * .95
    def y_at(z): return .5 + (.3 - z) / (.3 + run) * H                  # stringer centre line
    STEEL, DARK = S('steel', base=.45, up=.1, jit=0), S('steel', base=.3, up=.05, jit=0)
    for sx in (-1, 1):
        x = sx * (W / 2 + .15)
        P.add(tube([V(x, .5, .3), V(x, H + .5, -run)], .2, 4), STEEL)                                   # web
        for dy in (-.24, .24): P.add(tube([V(x - sx * .1, .5 + dy, .3), V(x - sx * .1, H + .5 + dy, -run)], .07, 4), DARK)   # flanges
        T(P, [V(sx * (W / 2 + .2), 3.6, .3), V(sx * (W / 2 + .2), H + 3.6, -run)], .08, 'teal', 6)
        for k in range(0, n + 1, 3): T(P, [V(sx * (W / 2 + .2), k * .65 + .7, -k * .95), V(sx * (W / 2 + .2), k * .65 + 3.6, -k * .95)], .06, 'steel', 4)
    for t in (.3, .66):                                                  # posts: ground -> under the stringers
        z = .3 - t * (.3 + run); top = y_at(z) - .25
        for sx in (-1, 1):
            x = sx * (W / 2 + .15)
            P.add(at(box((.26, top + .3, .26), .02), (x, (top - .3) / 2, z)), STEEL)
            P.add(at(box((.7, .08, .7), .02), (x, .04, z)), DARK)
        P.add(at(box((W + .3, .3, .3), .02), (0, top - .5, z)), STEEL)
        P.add(tube([V(-(W / 2 + .15), .6, z), V(W / 2 + .15, top - .3, z)], .06, 4), DARK)                     # one diagonal brace
    for k in range(n):
        B(P, (W, .18, 1.0), (0, (k + 1) * .65, -k * .95 - .45), 'concrete', .03, base=.62)
        P.add(at(box((W, .06, .06), 0), (0, (k + 1) * .65 + .09, -k * .95 - .95)), S('yellow', base=.6, up=.2, jit=0))
    return P


# ------------------------------------------------------------------ forecourt price pylon
def price_pylon():
    """tall roadside fuel price sign, abandoned: brick planter with weeds, two square columns on bolted plates, a lit
    header box with raised FUEL letters and a drop emblem, a price board with three grade rows a side (one row's numbers
    gone, one panel hanging), floodlights on goosenecks, rust running down the red frame. Two faces (-z and +z)."""
    P = Prop('PricePylon'); rng = random.Random(12)
    # planter
    for x0, z0, w, d in ((-4.7, -1.6, 9.4, .5), (-4.7, 1.1, 9.4, .5), (-4.7, -1.1, .5, 2.2), (4.2, -1.1, .5, 2.2)):
        for k in range(3):
            P.add(at(box((w, .42, d), 0), (x0 + w / 2, -.1 + k * .44 + .21, z0 + d / 2)), S('red', base=.32 + .04 * ((k + int(x0)) % 2), up=.05, jit=.04, seed=k))
        P.add(at(box((w + .1, .14, d + .1), .03), (x0 + w / 2, 1.33, z0 + d / 2)), S('concrete', base=.6, up=.1, jit=0))
    P.add(at(box((8.4, .1, 2.2), 0), (0, 1.0, 0)), S('dirt', base=.3, up=.05, jit=.05))
    for k in range(6):
        x, z = rng.uniform(-3.8, 3.8), rng.uniform(-.8, .8)
        if abs(abs(x) - 3.2) < .7: continue
        for j in range(1): P.add(at(prism_z([(-.1, 0), (.1, 0), (.3, .8), (.04, .5), (-.04, 1.0), (-.08, .5), (-.3, .7)], -.004, .004), (x, 1.05, z), (rng.uniform(-10, 10), rng.uniform(0, 180), 0)), C('teal', rng.choice((.24, .32)), .1))
    # columns
    for x in (-3.2, 3.2):
        P.add(at(box((1.3, .1, 1.3), .02), (x, 1.12, 0)), S('steel', base=.3, up=.05, jit=0))
        P.add(at(rbox((.9, 14.4, .9), .08, 1), (x, 1.12 + 7.2, 0)), S('steel', base=.42, up=.15, jit=0))
        for y in (2.0, 8.2): P.add(at(box((1.05, .2, 1.05), .02), (x, y, 0)), S('steel', base=.36, up=.05, jit=0))
        P.add(quad(.5, 4.0, 'z', -.46, x + .1, 6.0), RUST_D); P.add(quad(.5, 4.0, 'z', .46, x - .1, 5.0, flip=True), RUST_D)
    # price board: red frame, recessed black board, three rows per face
    Y0, BW, BH = 9.4, 8.8, 5.8
    P.add(at(rbox((BW, BH, 1.3), .12, 1), (0, Y0 + BH / 2, 0)), S('red', base=.42, up=.12, jit=.02))
    for sd in (-1, 1):                                                   # each face built for a viewer at -z (+x = their left), turned for +z
        f = _Rec()
        f.add(at(box((BW - .7, BH - .7, .06), 0), (0, Y0 + BH / 2, -.68)), S('rubber', base=.16, up=0, jit=0))
        for r in range(3):
            y = Y0 + BH - 1.25 - r * 1.62
            f.add(at(box((1.9, 1.2, .08), .02), (-2.85, y, -.75)), S(('yellow', 'blue', 'red')[r], base=.6, up=.05, jit=0))         # grade tag (viewer's right)
            f.add(at(box((1.5, .14, .02), 0), (-2.85, y + .28, -.80)), S('cream', base=.85, up=0, jit=0))
            f.add(at(box((1.1, .14, .02), 0), (-2.75, y - .05, -.80)), S('cream', base=.85, up=0, jit=0))
            f.add(at(box((4.6, 1.3, .06), .02), (1.25, y, -.74)), S('rubber', base=.24, up=.05, jit=0))                             # digit window
            if (sd, r) == (1, 1): continue                                                                                             # numbers gone
            d = Sub()
            for k in range(3):                                                                                                       # 7-segment digits, read left to right
                cx = 1.5 - k * 1.15 - (.35 if k else 0)
                segs = [(0, .45, .62, .1), (0, 0, .62, .1), (0, -.45, .62, .1), (.31, .22, .1, .42), (-.31, .22, .1, .42), (.31, -.22, .1, .42), (-.31, -.22, .1, .42)]
                on = [(1, 1, 1, 0, 1, 1, 0), (1, 1, 1, 1, 0, 0, 1), (1, 1, 1, 1, 1, 0, 1)][(k + r) % 3]
                for (ox, oy, sw, sh), o in zip(segs, on):
                    if o: d.add(quad(sw, sh, 'z', 0, cx + ox, oy), S('cream', base=.82, up=0, jit=0))
            d.add(quad(.12, .12, 'z', 0, 1.0, -.48), S('cream', base=.82, up=0, jit=0))                                    # decimal point
            d.add(quad(.5, .12, 'z', 0, -1.85, .3), S('cream', base=.82, up=0, jit=0))                                     # the 9/10
            if (sd, r) == (-1, 2): d.emit(f, (1.25, y - .2, -.84), [(0, 0, -11)])                                                     # panel hanging
            else: d.emit(f, (1.25, y, -.80))
        for k in range(3): f.add(quad(.25, rng.uniform(.8, 2.2), 'z', -.73, rng.uniform(-3.8, 3.8), Y0 + BH - .9), RUST)
        f.emit(P, (0, 0, 0), [] if sd < 0 else [(0, 180, 0)])
    # header: cream box with a red band, raised letters, a drop emblem, sodium strip (one tube dead)
    HY = Y0 + BH + .3
    P.add(at(rbox((9.6, 4.0, 1.6), .2, 1), (0, HY + 2.0, 0)), S('cream', base=.74, up=.12, jit=.02))
    for sd in (-1, 1):
        zf = sd * .82
        P.add(at(box((9.2, .7, .06), 0), (0, HY + .55, zf)), S('red', base=.46, up=0, jit=0))
        P.add(at(box((9.2, .2, .06), 0), (0, HY + 3.6, zf)), S('red', base=.46, up=0, jit=0))
        drop = [(0, 1.2)] + [(math.cos(math.pi / 4 - k * 1.5 * math.pi / 10) * .72, -.15 + math.sin(math.pi / 4 - k * 1.5 * math.pi / 10) * .72) for k in range(11)]
        r = _Rec(); r.add(prism_z(drop, -.08, 0), S('red', base=.5, up=.05, jit=0)); r.gadd(_facing([(x * .55, y * .55 - .05) for x, y in drop], -.1), 'sodium')     # one flat face toward the viewer (a prism showed half culled)
        r.emit(P, (-3.3, HY + 2.1, zf), [] if sd < 0 else [(0, 180, 0)])
        t = _Rec(); text3d(t, 'FUEL', 1.7, .22, (0, 0, 0), 'red', .45, face=('red', .55), res=1, bev=0)
        t.emit(P, (1.0, HY + 2.1, zf), [] if sd < 0 else [(0, 180, 0)])
    P.gadd(at(box((3.6, .12, .3), 0), (-2.6, HY + 4.08, 0)), 'sodium'); P.add(at(box((3.6, .12, .3), 0), (2.6, HY + 4.08, 0)), S('cream', base=.5, up=0, jit=0))
    for sd in (-1, 1):                                                                                                        # floodlights
        for x in (-2.8, 2.8):
            P.add(tube([V(x, Y0 - .1, sd * .6), V(x, Y0 - .6, sd * 1.4), V(x, Y0 - .5, sd * 2.0)], .06, 5), S('steel', base=.4, up=.1, jit=0), True)
            sh = lathe([(.0, .45), (.3, .4), (.34, 0), (.0, .05)], 8); at(sh, (0, 0, 0), (-60 * sd, 0, 0)); at(sh, (x, Y0 - .45, sd * 2.0))
            P.add(sh, S('steel', base=.3, up=.1, jit=0), True)
    return P


# ------------------------------------------------------------------ roadside motel sign
def vacancy_sign():
    """tall roadside motel sign: footing, one stout pole with collars and a service ladder, a teal arrow cabinet with a
    recessed cream face, raised neon MOTEL letters both sides, chaser bulbs round the arrow (a few dead or gone), a
    starburst on a mast on top, and a VACANCY box below with an unlit NO. Origin = pole foot, faces -z and +z."""
    P = Prop('VacancySign'); rng = random.Random(5)
    TEAL, TEAL_D = S('teal', base=.42, up=.12, jit=.02), S('teal', base=.28, up=.05, jit=0)
    B(P, (3.2, 1.0, 3.2), (0, .3, 0), 'concrete', .08, base=.5)
    P.add(at(cyl(.62, 20.2, 12, 0, .5), (0, .8, 0)), S('steel', base=.42, up=.15, jit=0), True)
    for y in (1.0, 8.0, 14.6): P.add(at(cyl(.75, .3, 12), (0, y, 0)), S('steel', base=.3, up=.05, jit=0), True)
    for k in range(10):                                                                                                       # ladder on the back
        P.add(at(box((.9, .06, .06), 0), (0, 4.0 + k * .6, .8)), S('steel', base=.45, up=.1, jit=0))
    for sx in (-1, 1): P.add(at(box((.08, 7, .08), 0), (sx * .45, 6.9, .8)), S('steel', base=.4, up=.1, jit=0))
    # arrow cabinet
    Y = 15.0
    prof = [(-6.0, 0), (3.6, 0), (3.6, -1.0), (7.4, 3.0), (3.6, 7.0), (3.6, 6.0), (-6.0, 6.0)]
    P.add(at(prism_z(prof, -.8, .8), (0, Y, 0)), TEAL)
    inner = [(-5.5, .5), (3.1, .5), (3.1, .2), (6.5, 3.0), (3.1, 5.8), (3.1, 5.5), (-5.5, 5.5)]
    for sd in (-1, 1):
        zf = sd * .81
        P.add(at(prism_z(inner, -.02, .02), (0, Y, zf + sd * .03)), S('cream', base=.66, up=.05, jit=.02))
        rec = _Rec(); text3d(rec, 'MOTEL', 2.3, .2, (0, 0, 0), 'red', .4, glow='vacancy', spacing=1.1, res=1, bev=0)
        rec.emit(P, (-1.2, Y + 3.0, zf), [] if sd < 0 else [(0, 180, 0)])
        for a, b in zip(prof, prof[1:] + prof[:1]):                                                                          # chaser bulbs on the rim
            L = math.hypot(b[0] - a[0], b[1] - a[1]); m = int(L / .9)
            for k in range(m):
                t = (k + .5) / m; x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                bulb = quad(.24, .24, 'z', zf + sd * .03, x, Y + y, flip=sd > 0)
                roll = rng.random()
                if roll < .12: continue                                                                                      # bulb gone
                if roll < .3: P.add(bulb, S('cream', base=.35, up=0, jit=0))                                                 # dead
                else: P.gadd(bulb, 'amber')
        for k in range(3): P.add(quad(.3, rng.uniform(1, 2.5), 'z', zf + sd * .02, rng.uniform(-5, 2), Y + .5, flip=sd > 0), RUST)
    # starburst on top
    P.add(at(cyl(.15, 3.0, 6), (-1.0, Y + 6.0, 0)), S('steel', base=.4, up=.1, jit=0))
    P.add(at(star(1.5, 8, .12, .4, .24), (-1.0, Y + 10.0, 0)), S('yellow', base=.55, up=.1, jit=0))
    P.gadd(_outward(at(star(.7, 8, .14, .4, .04), (-1.0, Y + 10.0, 0))), 'amber'); P.gadd(_outward(at(star(.7, 8, -.1, .4, .04), (-1.0, Y + 10.0, 0))), 'amber')
    # VACANCY box under the arrow
    VY = Y - 3.0
    P.add(at(rbox((7.2, 2.2, 1.0), .12, 1), (0, VY, 0)), TEAL_D)
    for sd in (-1, 1):
        zf = sd * .51
        P.add(at(box((6.8, 1.8, .04), 0), (0, VY, zf + sd * .02)), S('rubber', base=.14, up=0, jit=0))
        a = _Rec(); text3d(a, 'NO', .9, .14, (0, 0, 0), 'red', .3, face=('red', .3), res=1, bev=0); a.emit(P, (-sd * 2.9, VY, zf), [] if sd < 0 else [(0, 180, 0)])
        b = _Rec(); text3d(b, 'VACANCY', .9, .14, (0, 0, 0), 'red', .4, glow='vacancy', res=1, bev=0); b.emit(P, (sd * .8, VY, zf), [] if sd < 0 else [(0, 180, 0)])
    for sx in (-2.4, 2.4): P.add(at(box((.2, 1.2, .2), 0), (sx, VY + 1.6, 0)), S('steel', base=.4, up=.1, jit=0))
    return P


PARTS12 = [(lambda: motel_unit(0, True, 1), 9), (lambda: motel_unit(0, False, 0), 9), (lambda: motel_unit(0, False, 5), 9), (lambda: motel_unit(0, False, 6), 9),
           (lambda: motel_unit(1, False, 3), 9), (lambda: motel_unit(1, False, 4), 9), (lambda: motel_unit(1, False, 6), 9), (lambda: motel_unit(1, False, 7), 9),
           (lambda: motel_unit(1, False, 9), 9), (lambda: stair(10, 4.5), 7), (price_pylon, 14), (vacancy_sign, 12)]


# ------------------------------------------------------------------ flying crow (mystery box move: a flock bursts off the crate)
CROW_INK, CROW_SHEEN, CROW_HORN = S('rubber', base=.16, up=.12, jit=0), S('steel', base=.2, up=.1, jit=0), S('rubber', base=.3, up=.1, jit=0)


def _ringz(c, rx, ry, n=8):
    return [V(c[0] + math.sin(math.tau * k / n) * rx, c[1] + math.cos(math.tau * k / n) * ry, c[2]) for k in range(n)]


def crow_fly():
    """body of a crow in flight: level, beak -Z, origin = body centre; the wings are their own props (CrowWingL/R) so
    the client can flap them about the shoulders at (+-.2, .06, -.12). About 1.7 long."""
    P = Prop('CrowFly'); s = Sub()
    _loft(s, [_ringz((0, .02, .52), .07, .05), _ringz((0, .02, .32), .19, .15), _ringz((0, .03, .06), .26, .23), _ringz((0, .05, -.2), .24, .22),
              _ringz((0, .1, -.38), .17, .17), _ringz((0, .12, -.5), .15, .14), _ringz((0, .12, -.6), .09, .08)], CROW_INK)
    _loft(s, [_ringz((0, .11, -.6), .07, .055, 6), _ringz((0, .1, -.76), .05, .035, 6), _ringz((0, .08, -.9), .014, .01, 6)], CROW_HORN)
    for sx in (-1, 1): s.gadd(at(lathe([(0, -.03), (.03, 0), (0, .03)], 6), (sx * .13, .17, -.5)), 'amber')
    for k in range(5):                                                         # tail fan
        a = (k - 2) * 11
        s.add(at(prism_x([(0, -.015), (.58, -.03), (.62, 0), (.56, .02), (0, .02)], -.065, .065), (math.sin(math.radians(a)) * .05, .02, .45), (0, a, 0)), CROW_SHEEN if k % 2 else CROW_INK)
    for sx in (-1, 1): s.add(tube([V(sx * .09, -.12, .2), V(sx * .1, -.16, .45)], .025, 3, False, True), CROW_HORN)   # tucked legs
    s.emit(P)
    return P


def crow_wing(sx):
    """one spread wing, shoulder at the origin, span along sx*X (about 1.25), chord along Z; arm panel + coverts + six
    primaries fanned back, a slight dihedral"""
    P = Prop('CrowWing%s' % ('R' if sx > 0 else 'L')); _wing(sx).emit(P)
    return P


def _wing(sx):
    s = Sub()
    def span(x0, x1): return (x0, x1) if sx > 0 else (-x1, -x0)
    s.add(prism_x([(-.16, -.015), (.24, -.02), (.26, .015), (-.14, .03)], *span(0, .6)), CROW_INK)                     # arm
    s.add(at(prism_x([(-.1, 0), (.12, -.005), (.1, .02), (-.1, .03)], *span(0, .5)), (0, .02, -.04)), CROW_SHEEN)       # coverts
    for k in range(6):                                                         # primaries: roots along the hand, splayed back
        yaw = -sx * (4 + k * 9)
        f = prism_x([(-.045, -.01), (.05, -.01), (.04, .012), (-.05, .012)], *span(0, .62 - k * .03))
        s.add(at(f, (sx * .52, -.005 * k, -.12 + k * .065), (0, yaw, 0)), CROW_SHEEN if k % 2 else CROW_INK)
    for k in range(5):                                                         # secondaries along the trailing edge
        s.add(at(prism_x([(0, -.008), (.2, -.012), (.22, 0), (.2, .01), (0, .01)], *span(0, .11)), (sx * (.05 + k * .1), -.01, .2), (0, 0, 0)), CROW_INK)
    w = Sub(); s.emit(w, (0, 0, 0), [(0, 0, sx * 6)])                        # dihedral
    return w


def crow_preview(flap=18):
    """QA only: body + both wings at the shoulders"""
    P = crow_fly(); P.name = 'CrowPreview'
    for sx in (-1, 1): _wing(sx).emit(P, (sx * .2, .06, -.12), [(0, 0, sx * flap)])
    return P


PARTS12 += [(crow_fly, 6), (lambda: crow_wing(1), 3), (lambda: crow_wing(-1), 3)]
