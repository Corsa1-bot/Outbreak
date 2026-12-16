# The forecourt's fit-out (user 2026-12-15: "do the pump outside area now then the diner"). Same recipe as the shop and
# the garage: what is there gets its missing layers (canopy soffit, fascia, column jackets, pump masts), the empty edges
# get one clear thing each (propane tank on the west fence, air + vacuum island on the east, planted beds on the road),
# the drive lanes stay open. Only writing = pump numbers 1..4. WORLD coordinates. KIT=pumpsdress.
# There already: canopy x -18.3..24.3, z -34.4..-7.6, soffit y 16, columns x -7 / 13, z -26 / -16 (1.4 square, base 1.8);
# dispensers x -11 / 17 (4 x 1.9, top 7.9); islands x -14.2..-4.8 and 10.8..20.2; the box spots (3,-21) and (-57,-30).
import bmesh
from ls_garage_dress import *
from ls_garage_dress import _fan, _blob
import ls_spawn_dress as sp

CX, CZ = (-7, 13), (-26, -16)
LX = [-18 + 7 * (i + .5) for i in range(6)]
LZ = [-34 + 6.5 * (j + .5) for j in range(4)]
LEAF = lambda b=.4, s=0: S('teal', base=b, up=.14, jit=.04, seed=s)


def curve(pts, n=3):
    """a hose's path rounded off (Catmull-Rom)"""
    q = [pts[0]] + list(pts) + [pts[-1]]; out = []
    for k in range(1, len(q) - 2):
        for j in range(n):
            t = j / n; out.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(q[k - 1], q[k], q[k + 1], q[k + 2])))
    return out + [pts[-1]]


def faces(a, x, z):
    """the four sides of a column as small frames, each facing out: south, north, west, east"""
    for yaw in (0, 180, 90, -90): yield yaw, det.Sub(a, x, 0, z, yaw)


def pumps_canopy():
    P = Prop('PumpsDressCanopy'); a = At(P, 0, 0, 0, 0)
    for i in range(1, 6): a.b((.34, .34, 25.4), (-18 + 7 * i, 15.83, -21), ST(.52), 0); a.b((.5, .05, 25.4), (-18 + 7 * i, 15.64, -21), ST(.66), 0)
    for j in range(1, 4): a.b((41.4, .24, .3), (3, 15.88, -34 + 6.5 * j), ST(.5), 0)
    z = -33.6
    while z < -8.3:                                                          # ribs of the soffit pans, broken by the lights
        if min(abs(z - q) for q in LZ) > 1.42: a.b((41.4, .1, .12), (3, 15.95, z), ST(.6), 0)
        else:
            for i in range(6): [a.b((1.9, .1, .12), (LX[i] + e * 2.45, 15.95, z), ST(.6), 0) for e in (-1, 1)]
        z += .62
    for x in LX:                                                             # a deep trim and two bars on every light
        for z in LZ:
            for e in (-1, 1): a.b((2.5, .34, .16), (x, 15.84, z + e * 1.17), ST(.7), 0); a.b((.16, .34, 2.2), (x + e * 1.17, 15.84, z), ST(.7), 0); a.b((.05, .08, 2.2), (x + e * .36, 15.8, z), ST(.44), 0)
    for e in (-1, 1):
        a.b((42, .26, .55), (3, 15.56, -21 + e * 12.95), ST(.46), .02); a.b((.55, .26, 26), (3 + e * 20.9, 15.56, -21), ST(.46), .02)
        zf, xf = -21 + e * 13.4, 3 + e * 21.3                                # the fascia: panel joints, bright lines, a cap
        for y, h, d, sh in ((19.22, .24, .34, ST(.5)), (16.58, .1, .12, ST(.76)), (15.86, .1, .12, ST(.76)), (17.0, .12, .07, ST(.7))):
            a.b((43.1, h, d), (3, y, zf + e * .02), sh, 0); a.b((d, h, 27.2), (xf + e * .02, y, -21), sh, 0)
        for k in range(13):
            x = -18 + k * 3.5
            if not -3.4 < x < 9.4: a.b((.12, 2.2, .07), (x, 18.05, zf + e * .02), ST(.6), 0)
        for k in range(1, 8): a.b((.07, 2.2, .12), (xf + e * .02, 18.05, -34.4 + k * 3.35), ST(.6), 0)
        for k in (-1, 1): a.b((12.5, .18, .16), (3, 17.7 + k * 1.2, zf + e * .06), ST(.72), .01); a.b((.18, 2.5, .16), (3 + k * 6.2, 17.7, zf + e * .06), ST(.72), .01)
        s = det.Sub(a, 0, 0, zf, 0 if e < 0 else 180)
        for x in (-1.2, 7.2):                                                # a lamp arm over the sign panel
            u = x if e < 0 else -x; s.t([(u, 19.3, .1), (u, 19.75, -.4), (u, 19.7, -1.1)], .05, ST(.4), 6); s.b((2.4, .2, .34), (u, 19.62, -1.15), GRN(.34), .03); s.b((2.2, .04, .22), (u, 19.5, -1.15), CR(.95), 0)
    for k, (x, z) in enumerate((x, z) for x in CX for z in CZ):
        for yaw, s in faces(a, x, z):
            s.b((1.6, 3.5, .06), (0, 2.96, -.8), ST(.56), .01); [s.b((1.64, .12, .05), (0, y, -.84), ST(.74), 0) for y in (1.3, 3.0, 4.66)]
            det.bolts(s, [(i * .66, y, -.84) for i in (-1, 1) for y in (1.6, 4.36)], None, .05)
            for e in (-1, 1): s.b((.16, 9.4, .06), (e * .66, 9.5, -.73), ST(.62), 0)
            s.b((1.62, .5, .1), (0, 14.2, -.76), ST(.5), .02); s.add(at(prism_x([(-.7, 14.5), (-.7, 15.6), (-2.0, 15.6), (-2.0, 15.4)], -.07, .07), (0, 0, 0)), ST(.5))
            s.b((1.5, .1, .9), (0, 15.6, -1.4), ST(.56), 0)
            if yaw in (0, 180): s.add(at(cyl(.82, .06, 24), (0, 10.4, -.74), FWD), CR(.82), True); s.add(at(ring_tube(V(0, 0, 0), .82, .06, 24, 5, 'Z'), (0, 10.4, -.79)), GRN(.36), True)
        e = -1 if x < 0 else 1                                               # services on the side turned away from the pump
        s = det.Sub(a, x, 0, z, -90 if x < 0 else 90)
        if k % 2: s.t([(.3, 15.5, -.92), (.3, 8, -.92), (.3, .7, -.92), (.3, .3, -1.1)], .13, ST(.46), 8); [s.b((.4, .12, .3), (.3, y, -.85), ST(.36), .01) for y in (5.6, 9, 12.6)]
        else: s.t([(-.3, 15.5, -.88), (-.3, 10, -.88), (-.3, 5.9, -.88)], .06, ST(.62), 7); s.b((.8, 1.1, .34), (-.2, 5.5, -.92), ST(.5), .03); s.b((.7, 1.0, .04), (-.2, 5.5, -1.1), ST(.62), .01); s.b((.08, .3, .08), (.08, 5.5, -1.15), RB(.2), .01)
    return P


def hoop(a, x, z):
    """a bent steel guard at the end of an island"""
    a.t([(x, 0, z - 1.35), (x, 2.5, z - 1.35), (x, 2.95, z - 1.2), (x, 3.1, z - .85), (x, 3.1, z + .85), (x, 2.95, z + 1.2), (x, 2.5, z + 1.35), (x, 0, z + 1.35)], .17, YE(.5), 10)
    a.t([(x, 1.5, z - 1.35), (x, 1.5, z + 1.35)], .1, YE(.46), 8)
    for e in (-1, 1):
        a.b((.8, .1, .8), (x, .05, z + e * 1.35), ST(.44), .02); det.bolts(det.Sub(a, x, .11, z + e * 1.35, 0, 90), [(i * .28, j * .28, 0) for i in (-1, 1) for j in (-1, 1)], None, .05)
        a.add(at(lathe([(.175, 0), (.185, 0), (.185, .34), (.175, .34)], 12), (x, 2.0, z + e * 1.35)), BLK(.24), True); a.add(at(lathe([(.175, 0), (.185, 0), (.185, .34), (.175, .34)], 12), (x, .8, z + e * 1.35)), BLK(.24), True)


def nozzle(s, x, y, z, yaw=0, pitch=0, roll=0):
    n = det.Sub(s, x, y, z, yaw, pitch, roll)
    n.b((.2, .62, .24), (0, 0, 0), GRN(.38), .05); n.t([(0, .24, -.06), (0, .5, -.3), (0, .46, -.62), (0, .2, -.86)], .055, ST(.78), 7); n.t([(0, .1, .1), (0, -.2, .34), (0, -.42, .12)], .035, ST(.5), 5); n.c(.1, .16, (0, .3, -.14), BLK(.3), 8)


def pumps_islands():
    """the pumps themselves: bright corner trim, a vent band, a cap, a hose mast each side; hoops at the island ends"""
    P = Prop('PumpsDressIslands'); a = At(P, 0, 0, 0, 0)
    for i, x0 in enumerate((-11, 17)):
        for j, z0 in enumerate(CZ):
            for ex in (-1, 1):
                for ez in (-1, 1): a.b((.14, 6.2, .14), (x0 + ex * 1.88, 4.1, z0 + ez * 1.03), ST(.74), .02)
                a.b((.05, 1.5, 1.2), (x0 + ex * 1.86, 2.1, z0), ST(.44), 0); [a.b((.08, .07, 1.1), (x0 + ex * 1.89, 1.5 + k * .24, z0), ST(.62), 0) for k in range(6)]
            a.b((4.1, .16, 1.1), (x0, 8.0, z0), ST(.56), .03); a.b((4.0, .14, 2.3), (x0, 6.98, z0), ST(.66), .02)
            for e in (-1, 1):
                s = det.Sub(a, x0, 0, z0, 0 if e < 0 else 180)               # s: -Z is the lane on this side
                s.b((3.7, .1, .1), (0, 4.54, -1.06), ST(.74), 0); s.b((3.7, .1, .1), (0, 3.5, -1.0), ST(.74), 0)
                s.b((.7, .5, .1), (.9, 6.3, -1.05), BLK(.3), .02); s.b((.5, .06, .06), (.9, 6.2, -1.12), ST(.75), 0)                  # card slot
                s.t([(1.5, 7.3, -.5), (1.5, 8.7, -.5), (1.5, 9.05, -.75), (1.5, 9.1, -1.25)], .07, ST(.6), 7); s.add(at(ring_tube(V(0, 0, 0), .17, .05, 12, 5, 'X'), (1.5, 9.0, -1.35)), ST(.5), True)
                loose = (i, j, e) == (1, 0, -1)
                if not loose: s.t(curve([(1.5, 8.85, -1.35), (1.52, 6.6, -1.75), (1.45, 3.2, -1.95), (1.2, 1.7, -1.85), (.8, 1.5, -1.7), (.75, 2.2, -1.55), (1.15, 3.3, -1.4)]), .075, BLK(.28), 6)
                else:                                                        # one was pulled off and dropped in the lane
                    s.t(curve([(1.5, 8.85, -1.35), (1.6, 6.2, -1.8), (1.75, 3, -2.0), (1.9, .6, -2.3), (2.3, .1, -3.1), (3.3, .1, -3.9), (4.3, .1, -3.5), (4.6, .1, -2.7)]), .075, BLK(.28), 7); nozzle(s, 4.62, .13, -2.3, 170, 0, 90)
            for ex in (-1, 1): hoop(a, (-9.5 if i == 0 else 15.5) + ex * 5.45, z0)
    for x, z, yaw in ((-7, -16, 180), (13, -26, 0)):                          # an extinguisher box on two of the columns, lane side
        s = det.Sub(a, x, 0, z, yaw); s.b((1.0, 1.9, .5), (0, 6.2, -.98), RE(.42), .04); s.b((.76, 1.5, .03), (0, 6.2, -1.24), S('glass', base=.4, up=.1, jit=0), 0); s.b((.1, .3, .08), (.42, 6.2, -1.27), ST(.7), .01)
    for x, z, yaw in ((-7, -26, 0), (13, -16, 180)):                          # paper towels and the washer bucket on the others
        s = det.Sub(a, x, 0, z, yaw); s.b((.9, 1.0, .5), (0, 6.3, -.98), BL(.42), .05); s.b((.66, .5, .02), (0, 5.72, -1.1), CR(.9), 0, (8, 0, 3)); s.add(at(lathe([(0, 0), (.26, 0), (.32, .6), (.28, .6), (.26, .5), (0, .5)], 12), (0, 4.75, -1.25)), BL(.45), True)
        s.t([(.05, 4.9, -1.25), (.12, 5.7, -1.45)], .035, WD(.5), 5); s.b((.7, .1, .12), (.14, 5.8, -1.48), BLK(.25), .01, (0, 0, 8))
    return P


def grate(a, x0, x1, z, w=1.1):
    L, c = x1 - x0, (x0 + x1) / 2
    a.b((L, .03, w + .3), (c, .035, z), CN(.36), 0); a.b((L, .02, w), (c, .05, z), RB(.06), 0); n = round(L / .42)
    for k in range(n): a.b((.15, .035, w), (x0 + (k + .5) * L / n, .075, z), ST(.5), 0)
    for e in (-1, 1): a.b((L, .045, .12), (c, .075, z + e * w / 2), ST(.6), 0)


def painted(a, pts, y=.045, sh=None):
    """road paint: a flat worn shape [(x, z)]"""
    a.add(at(_fan(pts, 0), (0, y, 0), (90, 0, 0)), sh or CR(.72))


def pumps_ground():
    """drains, tank lids, lane paint: flat things that tell what the concrete is for"""
    P = Prop('PumpsDressGround'); a = At(P, 0, 0, 0, 0); rng = random.Random(8)
    grate(a, -17, 23, -36.6); grate(a, -23, -5.4, 3.0, .8); grate(a, 5.4, 24, 3.0, .8)
    for k, (x, z, sh) in enumerate(((-25.5, -31, RE(.4)), (-25.5, -27.2, YE(.46)), (-25.5, -23.4, BL(.4)))):        # filler lids in their collars
        a.b((2.9, .04, 2.9), (x, .03, z), CN(.56), 0); a.add(at(lathe([(0, .06), (.92, .06), (.95, .04), (1.12, .04), (1.12, 0)], 24), (x, .03, z)), sh, True)
        a.add(at(lathe([(0, .085), (.76, .085), (.8, .05)], 24), (x, .03, z)), ST(.4), True)
        for q in range(5): a.b((1.0 - abs(q - 2) * .16, .02, .06), (x, .12, z - .4 + q * .2), ST(.52), 0)
        a.b((.1, .03, .34), (x + .52, .12, z), RB(.1), 0)
    for z in (-21, ):
        for e, x in ((1, -15.6), (-1, 21.4)):                                # two worn lane arrows
            for k in range(5): u = x + e * k * .62; a.b((.5, .012, .34), (u, .05, z), CR(rng.uniform(.6, .74)), 0)
            t = x + e * 3.3; a.add(at(prism_x([(-.9, 0), (.9, 0), (0, .02)], 0, .01), (t, .05, z)), CR(.7)) if False else None
            for k in range(4): w = 1.7 - k * .42; a.b((.3, .012, w), (t - e * .3 + e * k * .32, .05, z), CR(rng.uniform(.62, .74)), 0)
    for zc in CZ:                                                            # a yellow line down each side of the islands
        for e in (-1, 1):
            for x0, x1 in ((-15.4, -3.6), (9.6, 21.4)):
                u = x0
                while u < x1:
                    l = rng.uniform(1.0, 2.4); q = min(x1, u + l)
                    if rng.random() > .14: a.b((q - u - .04, .012, .22), ((u + q) / 2, .05, zc + e * 2.75), YE(rng.uniform(.4, .5)), 0)
                    u = q
    return P


def bollard(a, x, z, h=3.5):
    a.add(at(lathe([(0, 0), (.34, 0), (.34, h - .24), (.28, h - .08), (.14, h), (0, h + .02)], 14), (x, 0, z)), YE(.5), True); a.b((1.0, .08, 1.0), (x, .04, z), CN(.46), .02)
    for y in (h - 2, h - 1): a.add(at(lathe([(.345, 0), (.352, 0), (.352, .34), (.345, .34)], 14), (x, y, z)), BLK(.24), True)


def pumps_tank():
    """the propane tank along the west fence: on two saddles, domed ends, valve hood, its pipe, bollards in front"""
    P = Prop('PumpsDressTank'); x, zc, R, L, y = -58.4, -21, 1.55, 7.2, 3.0; a = At(P, 0, 0, 0, 0)
    a.b((4.6, .34, 11.4), (x, .12, zc), CN(.5), .05)
    prof = [(0, 0), (.6, .06), (1.1, .26), (1.42, .62), (R, 1.1)]; n = len(prof)
    s = det.Sub(a, x, y, zc - L / 2 - 1.1, 0, 90)                            # axis +y -> +z
    s.add(lathe(prof + [(r, L + 2.2 - h) for r, h in reversed(prof)], 28), CR(.8), True)
    for h in (1.1, 1.1 + L / 2, 1.1 + L): s.add(at(lathe([(R, 0), (R + .035, 0), (R + .035, .14), (R, .14)], 28), (0, h - .07, 0)), CR(.66), True)
    for h in (2.6, 1.1 + L - 1.7): s.add(at(lathe([(R, 0), (R + .02, 0), (R + .02, .5), (R, .5)], 28), (0, h, 0)), GRN(.38), True)
    for e in (-1, 1):
        z = zc + e * 2.55
        a.b((2.9, 1.5, .7), (x, .95, z), CN(.56), .05); a.b((3.1, .2, .8), (x, 1.78, z), ST(.42), .02)
        for q in (-1, 1): a.b((.5, 1.1, .6), (x + q * 1.25, 2.2, z), ST(.42), .03, (0, 0, -q * 24))
    a.add(at(lathe([(0, 0), (.62, 0), (.62, .5), (.5, .74), (0, .86)], 18), (x, y + R - .06, zc)), CR(.62), True); a.b((.3, .1, .16), (x + .58, y + R + .42, zc), ST(.6), .02)
    for e in (-1, 1): a.c(.09, .5, (x, y + R - .02, zc + e * 1.5), BRS(.6), 8); a.add(at(ring_tube(V(0, 0, 0), .18, .035, 12, 5, 'Y'), (x, y + R + .5, zc + e * 1.5)), RE(.45), True)
    a.t([(x, y + R + .3, zc + 1.5), (x + .7, y + R + .25, zc + 1.6), (x + 1.75, y + .9, zc + 1.9), (x + 1.95, 2.4, zc + 1.9), (x + 1.95, .3, zc + 1.9)], .08, ST(.6), 8); a.b((.4, .5, .4), (x + 1.95, 1.9, zc + 1.9), GRN(.4), .04); d_ = det.Sub(a, x + 2.15, 1.95, zc + 1.9, -90); dial(d_, 0, 0, 0, .16, 30)
    for k in range(4): a.add(tube([V(x + 1.62, .9 + k * .8, zc - .5), V(x + 1.62, .9 + k * .8, zc + .5)], .045, 6), ST(.6))      # step irons
    for e in (-1, 1): a.b((.08, 3.6, .14), (x + 1.62, 2.2, zc + e * .5), ST(.5), .01)
    for z in (-26.2, -21, -15.8): bollard(a, x + 3.1, z)
    for z0, z1 in ((-26.2, -21), (-21, -15.8)):
        for y_ in (1.15, 2.35): a.add(tube([V(x + 3.1, y_, z0), V(x + 3.1, y_, z1)], .08, 8), ST(.56))
    return P


def kerb_island(a, x, z, w, L, h=.5):
    pts = [(x + math.cos(t) * w / 2, z + (L / 2 - w / 2) * (1 if math.sin(t) >= 0 else -1) + math.sin(t) * w / 2) for t in [k * math.tau / 24 for k in range(24)]]
    a.add(ngon_prism(pts, 0, h), CN(.58)); a.add(ngon_prism([(x + (p - x) * 1.04, z + (q - z) * 1.02) for p, q in pts], 0, h - .16), YE(.44))


def pumps_service():
    """air and vacuum, the forecourt's east side: a kerbed island with a tyre-air post, a drum vacuum, a bin and a twin lamp"""
    P = Prop('PumpsDressService'); X, Z = 31.5, -12.5; a = At(P, 0, 0, 0, 0); kerb_island(a, X, Z, 3.0, 11.0)
    s = det.Sub(a, X, .5, Z - 2.6, 90)                                        # air post, its face to the pumps (-x)
    s.b((1.5, .2, 1.2), (0, .1, 0), ST(.4), .02); s.b((1.3, 4.4, 1.0), (0, 2.3, 0), GRN(.4), .07); s.b((1.1, 1.1, .05), (0, 3.6, -.52), CR(.8), .01); dial(s, 0, 3.6, -.56, .42, 60)
    s.b((1.4, .5, 1.1), (0, 4.75, 0), CR(.72), .08); s.b((.9, 1.2, .04), (0, 1.5, -.52), GRN(.3), .01); [s.b((.8, .05, .05), (0, 1.1 + k * .18, -.55), ST(.6), 0) for k in range(5)]
    s.b((.34, .16, .08), (0, 2.6, -.54), ST(.75), .01); s.b((.04, .1, .03), (0, 2.6, -.6), RB(.1), 0)
    for e in (-1, 1):
        s.add(at(lathe([(0, 0), (.5, 0), (.52, .04), (.5, .08), (.2, .1), (.2, .3), (.5, .32), (.52, .36), (.5, .4), (0, .4)], 18), (e * .67 + (0 if e > 0 else -.4), 2.9, 0), (0, 0, -90)), ST(.5), True)
        for k in range(3): s.add(at(ring_tube(V(0, 0, 0), .34, .055, 16, 5, 'X'), (e * .87 + (k - 1) * .09, 2.9, 0)), (RE(.45), BL(.45))[e > 0], True)
        s.t(curve([(e * .87, 2.56, -.1), (e * .9, 1.6, -.3), (e * .95, .8, -.4), (e * .8, .3, -.7), (e * .6, .4, -.8)]), .05, (RE(.45), BL(.45))[e > 0], 6)
    s = det.Sub(a, X, .5, Z + 1.0, 90)                                        # the vacuum: a drum under a domed head, hose on its hook
    s.add(at(lathe([(0, 0), (.95, 0), (.95, .3), (.82, .36), (.82, 2.9), (.92, 2.95), (.92, 3.15), (.86, 3.2), (.8, 3.7), (.52, 4.1), (.2, 4.25), (0, 4.28)], 20), (0, 0, 0)), ST(.64), True)
    s.add(at(lathe([(.83, 0), (.86, 0), (.86, .7), (.83, .7)], 20), (0, 1.5, 0)), GRN(.38), True); s.b((.6, .7, .2), (0, 2.5, -.86), BLK(.3), .03); s.b((.3, .1, .06), (0, 2.6, -.98), ST(.75), 0)
    for e in (-1, 1): s.b((.1, .4, .12), (e * .86, 3.05, 0), ST(.45), .01)
    s.t(curve([(.6, 3.5, -.4), (1.1, 3.6, -.6), (1.35, 2.6, -.5), (1.3, 1.2, -.6), (.9, .5, -.95), (.1, .35, -1.1), (-.7, .6, -1.0), (-1.1, 1.6, -.6), (-1.02, 2.4, -.2)]), .13, BLK(.3), 8); s.t([(-1.02, 2.3, -.2), (-.98, 3.3, -.1)], .11, YE(.46), 8)
    s = det.Sub(a, X, .5, Z + 3.5, 0); s.add(at(lathe([(0, 0), (.66, 0), (.7, .06), (.7, 2.4), (.62, 2.46), (.6, 2.3), (0, 2.3)], 18), (0, 0, 0)), GRN(.36), True)        # bin with slats and a hood
    for k in range(18): t = k * math.tau / 18; s.b((.15, 2.0, .05), (math.sin(t) * .72, 1.25, math.cos(t) * .72), GRN(.44), 0, (0, math.degrees(t), 0))
    s.add(at(lathe([(.76, 2.4), (.76, 2.55), (.6, 2.95), (0, 3.1)], 18), (0, 0, 0)), ST(.5), True); s.b((.7, .3, .1), (0, 2.72, -.68), RB(.1), 0, (-30, 0, 0))
    y = .5; a.add(at(lathe([(0, 0), (.5, 0), (.5, .16), (.3, .3), (.22, .9), (.17, 11), (0, 11)], 14), (X, y, Z - .9)), ST(.44), True)         # the lamp
    for e in (-1, 1):
        a.t([(X, 10.9, Z - .9), (X + e * .7, 11.5, Z - .9), (X + e * 1.9, 11.5, Z - .9)], .09, ST(.44), 7); a.b((1.7, .26, .9), (X + e * 2.5, 11.5, Z - .9), GRN(.32), .06); a.b((1.4, .05, .66), (X + e * 2.5, 11.35, Z - .9), CR(.95), 0)
    for e in (-1, 1): bollard(a, X, Z + e * 6.4)
    return P


def brickbed(a, w, d, h, seed):
    """a planted bed: two courses of brick with a stone cap round dark soil"""
    rng = random.Random(seed); a.b((w - .5, h - .12, d - .5), (0, (h - .12) / 2, 0), S('dirt', base=.22, up=.05, jit=.03), 0)
    for yaw, L, o in ((0, w, d / 2), (180, w, d / 2), (90, d, w / 2), (-90, d, w / 2)):
        s = det.Sub(a, 0, 0, 0, yaw); n = round(h / .28); hh = (h - .16) / n
        s.b((L - .06, h - .1, .3), (0, (h - .1) / 2, -o + .2), CN(.34), 0)
        for r in range(n):
            x = -L / 2 - (.4 if r % 2 else 0)
            while x < L / 2:
                l, q = max(x, -L / 2), min(x + .8, L / 2); x += .8
                if q - l > .15 and rng.random() > .03: s.b((q - l - .05, hh - .05, .16), ((l + q) / 2, (r + .5) * hh, -o + .06), S('red', base=rng.uniform(.3, .42), up=.04, jit=.02, seed=r), 0)
        s.b((L + .16, .16, .56), (0, h - .06, -o + .22), CN(.62), .03)


def pumps_beds():
    """brick: the pylon's bed with a pier round each of its legs, and a low one under the street lamp"""
    P = Prop('PumpsDressBeds'); a = At(P, -22, 0, -42, 20); brickbed(a, 10.4, 4.2, 1.1, 3)
    for x in (-3.2, 3.2):
        for yaw in (0, 90, 180, 270):
            s = det.Sub(a, x, 0, 0, yaw)
            for r in range(8):
                for k in range(3): s.b((.62, .26, .12), (-.66 + k * .66, 1.2 + r * .31, -1.0), S('red', base=.32 + (k * 5 + r * 3) % 4 * .03, up=.03, jit=.02, seed=k), 0)
            s.b((1.96, 2.5, .08), (0, 2.4, -.94), CN(.36), 0)
        a.b((2.4, .24, 2.4), (x, 3.74, 0), CN(.62), .05)
    a.add(tube([V(-3.2, 5.0, 0), V(3.2, 12.4, 0)], .1, 6), ST(.46)); a.add(tube([V(3.2, 5.0, 0), V(-3.2, 12.4, 0)], .1, 6), ST(.46)); a.c(.34, .12, (0, 8.7, -.06), ST(.5), 10, FWD)
    a.b((1.0, 1.4, .5), (3.2, 5.4, -.7), ST(.5), .04); a.t([(3.2, 6.1, -.6), (3.2, 10, -.55), (3.2, 15.8, -.5)], .07, ST(.6), 7)
    b = At(P, 3.5, 0, -42.3, 0); brickbed(b, 15, 3.0, .9, 5)
    return P


def shrub(a, x, y, z, r, seed):
    """a low bush: a few faceted cores under a coat of pointed leaves"""
    rng = random.Random(seed)
    for k in range(3):
        t = k * 2.1 + seed; q = r * (1, .74, .62)[k]; cx, cz = (0, 0) if k == 0 else (math.cos(t) * r * .62, math.sin(t) * r * .5)
        a.add(at(sphere(q, 8, 5), (x + cx, y + q * .55, z + cz), (rng.uniform(-9, 9), rng.uniform(0, 90), 0)), LEAF(.26 + .04 * k, k))
        for j in range(34):                                                  # leaves stand off the core, tips out and a little down
            u, w = rng.uniform(0, math.tau), rng.uniform(.1, 1.35); l = q * rng.uniform(.5, .75); d = V(math.cos(u) * math.sin(w), math.cos(w), math.sin(u) * math.sin(w))
            o = V(x + cx, y + q * .55, z + cz) + d * q * .8; tip = o + d * l * .8 + V(0, -l * .18, 0); side = V(-math.sin(u), 0, math.cos(u)) * l * .26; mid = (o + tip) / 2 + V(0, l * .12, 0)
            bm = bmesh.new(); v = [bm.verts.new(c) for c in (o, mid + side, tip, mid - side)]; bm.faces.new((v[0], v[1], v[2])); bm.faces.new((v[0], v[2], v[3]))
            for f in list(bm.faces): f2 = [bm.verts.new(c.co.copy()) for c in reversed(f.verts)]; bm.faces.new(f2)
            a.add(bm, LEAF(rng.uniform(.34, .52), j))


def tuft(a, x, y, z, seed, h=.9):
    rng = random.Random(seed)
    for k in range(9):
        u = rng.uniform(0, 360); w = rng.uniform(.05, .08); t = h * rng.uniform(.6, 1.1); a.add(at(_fan([(-w, 0), (w, 0), (w * .6, t * .6), (0, t), (-w * .6, t * .6)], 0), (x + rng.uniform(-.2, .2), y, z + rng.uniform(-.2, .2)), (rng.uniform(8, 30), u, 0)), LEAF(rng.uniform(.4, .56), k))


def pumps_plants():
    P = Prop('PumpsDressPlants'); a = At(P, -22, 0, -42, 20); rng = random.Random(4)
    for k, (x, z, r) in enumerate(((0, .1, 1.15), (-1.5, -.7, .7), (1.5, .6, .75), (-4.55, .2, .55), (4.5, -.2, .6))): shrub(a, x, .95, z, r, k + 2)
    for k in range(10): tuft(a, rng.uniform(-4.7, 4.7), .95, rng.choice((-1.5, 1.45)), k)
    b = At(P, 3.5, 0, -42.3, 0)
    for k, x in enumerate((-6.1, -4.3, -1.2, .6, 3.6, 5.9)): shrub(b, x, .74, rng.uniform(-.2, .3), (.95, .7, 1.05, .75, .95, .8)[k], k + 20)
    for k in range(14): tuft(b, rng.uniform(-7, 7), .74, rng.choice((-.95, .95)), k + 30, .8)
    return P


JOBS = [(pumps_canopy, (), 9), (pumps_islands, (), 13), (pumps_ground, (), 9), (pumps_tank, (), 12), (pumps_service, (), 14), (pumps_beds, (), 7), (pumps_plants, (), 4)]
