# Blackwell's garden front (user 2026-12-16: "the only outside part to be done is where the courtyard is"): laid over the
# plain brick wall at z -37 between x 36 and 141, nothing replaced. Stone dressings round the five openings, corner quoins,
# upper-storey brick strips, hoods, a stepped gable over the middle, gutter and downpipes, a fire escape, dead ivy, and the
# damage: brick fallen out, boards on two windows, a gutter length hanging. All above head height or flush: no collision.
from bw_dress_kit import *

F = -37.0                                    # the brick face
OPEN = (56, 72, 88, 104, 120)                # ground openings, 10 wide, 11 high, a stone lintel to 12.2
WIN = (46, 60, 74, 88, 102, 116, 130)        # upper windows 4.4 wide, y 19.5..27, keystone to 28.3
SN = lambda b=.6, s=0: S('concrete', base=b, up=.1, jit=.05, seed=s)


def quoins(a, x, y0, y1, sg, w=(1.5, .95), h=.95, d=.26):
    """alternating dressed blocks up one edge; sg = the side they run to"""
    n = round((y1 - y0) / h); h = (y1 - y0) / n
    for k in range(n): ww = w[k % 2]; a.b((ww, h - .07, d), (x + sg * ww / 2, y0 + (k + .5) * h, -d / 2 + .02), SN(.6, k), 0)


def facade_stone():
    P = Prop(N_ + 'FacadeStone'); a = At(P, 0, 0, F)
    for x in OPEN:
        for e in (-1, 1): quoins(a, x + e * 5.02, 1.4, 11.0, e)
        for k in (-2, -1, 1, 2): a.b((1.5, 1.5, .34), (x + k * 1.9, 11.9, -.36), SN(.62, k), 0, (0, 0, -k * 5))                              # voussoirs over the lintel
        a.b((1.5, 2.3, .62), (x, 12.1, -.42), SN(.68)); a.b((1.2, .3, .8), (x, 13.35, -.42), SN(.7))
    for x, e in ((37.2, 1), (140.6, -1)): quoins(a, x, 1.4, 14.8, e, (2.0, 1.3)); quoins(a, x, 16.2, 30.8, e, (2.0, 1.3))
    for k in range(52): a.b((.8, .5, .34), (39 + k * 1.97, 14.66, -.17), SN(.56, k))                                               # a dentil course under the string
    for x in WIN:                                                                   # bracketed hoods, aprons
        a.b((6.6, .34, 1.1), (x, 28.6, -.55), SN(.66)); a.b((6.2, .26, .8), (x, 28.3, -.4), SN(.6))
        for e in (-1, 1): a.b((.5, 1.3, .7), (x + e * 2.75, 27.6, -.35), SN(.62)); a.b((.42, .5, .44), (x + e * 2.75, 26.8, -.22), SN(.62)); a.b((.5, .7, .4), (x + e * 2.2, 18.75, -.2), SN(.6))
        a.b((4.6, 1.5, .16), (x, 17.8, -.08), SN(.54)); mould(a, x - 2.1, x + 2.1, 17.2, 18.4, SN(.62), .24, .18)
    g = 88; steps = ((9.0, 31.9, 34.4), (6.6, 34.4, 36.6), (4.0, 36.6, 38.8))                          # the gable: steps with copings, its clock
    for w, y0, y1 in steps: a.b((2 * w + .5, .3, 1.9), (g, y1 + .1, .35), SN(.64)); a.b((2 * w + .2, .24, 1.6), (g, y1 - .14, .35), SN(.58))
    a.add(at(ring_tube(V(0, 0, 0), 1.9, .3, 24, 8, 'Z'), (g, 35.2, -.55)), SN(.68), True); a.c(1.86, .1, (g, 35.2, -.4), S('plaster', base=.66, up=0, jit=0), 24, FWD)
    for k in range(12): t = k * math.tau / 12; a.b((.14, .42, .05), (g + math.sin(t) * 1.45, 35.2 + math.cos(t) * 1.45, -.53), IR(.2), 0, (0, 0, -math.degrees(t)))
    a.b((.18, 1.15, .05), (g + .3, 35.6, -.56), IR(.2), 0, (0, 0, -37)); a.b((.14, 1.6, .05), (g - .55, 34.75, -.58), IR(.2), 0, (0, 0, 49 - 180)); a.c(.16, .1, (g, 35.2, -.5), IR(.3), 8, FWD)
    a.c(.5, .5, (g, 38.95, .35), SN(.6), 8); a.add(at(sphere(.75, 10, 8), (g, 40.0, .35)), SN(.66), True)
    return P


def facade_brick():
    P = Prop(N_ + 'FacadeBrick'); a = At(P, 0, 0, F)
    for x in (53, 67, 81, 95, 109, 123): a.b((1.6, 14.6, .34), (x, 23.6, -.17), BR(.5, x)); a.b((2.0, .5, .46), (x, 16.5, -.23), BR(.44)); a.b((2.0, .34, .5), (x, 30.5, -.25), BR(.44)); a.b((1.8, .3, .42), (x, 30.1, -.21), BR(.48))
    for k in range(46): a.b((.9, .42, .3), (39.4 + k * 2.2, 30.75, -.15), BR(.46, k))                                              # corbel table under the eaves
    for w, y0, y1 in ((9.0, 31.9, 34.4), (6.6, 34.4, 36.6), (4.0, 36.6, 38.8)): a.b((2 * w, y1 - y0, 1.3), (88, (y0 + y1) / 2, .35), BR(.5)); [a.b((1.0, y1 - y0, 4.4), (88 + e * (w - .5), (y0 + y1) / 2, 3.0), BR(.46)) for e in (-1, 1)]
    for x, y, rx, ry, sd in ((97.6, 22.6, 1.9, 2.6, 5), (53.0, 13.0, 2.2, 1.2, 8)): broken(a, x, y, rx, ry, sd, BR(.5), 0, True)
    rng = random.Random(3); crumbs(a, 96, 5.5, 4.0, BR(.5), rng, 34)
    for k in range(9): a.b((.95, .36, .45), (96 + rng.gauss(0, 1.3), .18, -rng.uniform(.6, 3.4)), BR(.5, k), 0, (0, rng.uniform(0, 180), rng.uniform(-8, 8)))
    return P


def facade_iron():
    """gutter, hoppers and downpipes, the fire escape, boards and broken panes on the upper windows"""
    P = Prop(N_ + 'FacadeIron'); a = At(P, 0, 0, F); rng = random.Random(6)
    for x0, x1 in ((37, 78.6), (97.4, 112), (119.2, 140.8)):
        a.t([(x0, 32.15, -1.2), (x1, 32.15, -1.2)], .3, IR(.46), 8)
        for k in range(int((x1 - x0) / 4)): a.b((.12, .66, .7), (x0 + 2 + k * 4, 32.0, -.95), IR(.4))
    a.t([(112.2, 32.05, -1.2), (118.9, 29.3, -1.35)], .3, IR(.46), 8)                                                                 # one length let go at its east end
    for x in (64, 80, 112, 126.4):
        a.b((1.1, 1.0, .9), (x, 29.9, -.75), IR(.46)); a.b((1.3, .2, 1.1), (x, 30.45, -.75), IR(.42)); a.t([(x, 31.9, -1.2), (x, 30.6, -.9)], .2, IR(.46), 7)
        a.t([(x, 29.5, -.55), (x, 16.9, -.55), (x, 16.3, -1.0), (x, 14.0, -1.0), (x, 13.4, -.55), (x, 1.9, -.55), (x, 1.2, -.9), (x, .1, -.95)], .23, IR(.46), 8)
        for y in (26, 21, 17.6, 12.2, 7.6, 3): a.c(.32, .3, (x, y, -.55), IR(.4), 8); a.b((.9, .22, .12), (x, y + .15, -.1), IR(.4)); a.b((.16, .2, .5), (x, y + .15, -.3), IR(.4))
    L, Rr, y, d = 127.6, 137.2, 16.9, 4.4                                                                                            # the fire escape
    for e, x in ((0, L), (1, Rr)): a.b((.2, .3, d), (x, y - .2, -d / 2), IR(.46)); a.b((.16, .16, 5.6), (x, y - 1.9, -2.0), IR(.46), 0, (40, 0, 0)); a.b((.5, .8, .14), (x, y - 3.6, -.1), IR(.42))
    a.b((Rr - L, .3, .2), ((L + Rr) / 2, y - .2, -d), IR(.46)); a.b((Rr - L, .3, .2), ((L + Rr) / 2, y - .2, -.42), IR(.46))
    for k in range(13):
        if k in (4,): continue
        a.b((Rr - L, .09, .22), ((L + Rr) / 2, y, -.5 - k * .31), IR(.5))
    for yy in (y + 1.7, y + 3.4):
        a.t([(L, yy, 0), (L, yy, -d), (131.0, yy, -d)], .07, IR(.5), 5); a.t([(133.6, yy, -d), (Rr, yy, -d), (Rr, yy, 0)], .07, IR(.5), 5)
    for k in range(17):
        x = L + k * (Rr - L) / 16
        if not 131.1 < x < 133.5: a.b((.08, 3.4, .08), (x, y + 1.7, -d), IR(.48))
    for k in range(1, 7):
        for x in (L, Rr): a.b((.08, 3.4, .08), (x, y + 1.7, -k * d / 7), IR(.48))
    for x in (131.2, 133.4): a.b((.14, 12.4, .14), (x, y - 1.4, -d - .2), IR(.5))                                                         # its ladder, hung up out of reach
    for k in range(10): a.b((2.2, .1, .1), (132.3, y - 7.2 + k * 1.15, -d - .2), IR(.5))
    for n, x in enumerate(WIN):                                                     # the windows: frames, broken panes, boards on two
        z = -.06
        for e in (-1, 1): a.b((.26, 7.5, .3), (x + e * 2.07, 23.25, z), PT(.6))
        for yy in (19.64, 23.3, 26.86): a.b((4.4, .24, .28), (x, yy, z), PT(.6))
        for e in (-.7, .7): a.b((.12, 7.3, .2), (x + e, 23.25, z), PT(.56))
        if n in (2, 5):
            for k in range(5): a.b((5.2 - rng.uniform(0, .6), .8, .14), (x + rng.uniform(-.2, .2), 20.5 + k * 1.35, -.32 - (k % 2) * .05), OK(.5 + (k % 3) * .06, k), 0, (0, 0, rng.uniform(-7, 7)))
    return P


def facade_ivy():
    """ivy let go: up the west corner over the string course, a thinner one by the fire escape"""
    P = Prop(N_ + 'FacadeIvy'); a = At(P, 0, 0, F); rng = random.Random(12); quads = []
    for x0, x1, top, n in ((38.2, 50.2, 27.5, 15), (139.8, 126.6, 15.0, 8)):
        for k in range(n):
            x = x0 + (x1 - x0) * (k / n) ** 1.2 + rng.uniform(-.3, .3); y = 0.0; hh = top * (1 - .62 * abs(x - x0) / abs(x1 - x0)) * rng.uniform(.75, 1); pts = []
            while y < hh:
                out = -.2 - (.45 if 14.2 < y < 16.6 else 0) - (.4 if y < 1.8 else 0); pts.append((x, y, out)); y += 1.1; x += rng.uniform(-.5, .5)
            if len(pts) < 3: continue
            a.t(pts, [.16 * (1 - .75 * i / len(pts)) for i in range(len(pts))], OK(.42), 5)
            for i, (px, py, pz) in enumerate(pts[1:]):
                for _ in range(9 if i > 1 else 4): quads.append((px + rng.gauss(0, .62), py + rng.gauss(0, .6), pz - rng.uniform(.08, .5), rng.uniform(.42, .8)))
    for x, y, z, s in quads:
        if y < .3 or x < 37.4: continue
        if 18.6 < y < 27.6 and 43.6 < x < 48.4 and rng.random() < .8 or 2.8 < y < 11.6 and 129.8 < x < 136.2: continue                                     # (windows show through)
        a.add(at(quad(s, s, 'z', 0, 0, 0), (x, y, z), (rng.uniform(-35, 20), rng.uniform(-40, 40), rng.uniform(0, 360))), HG(rng.choice((.36, .5, .62))) if rng.random() > .14 else OK(.56))
    return P


JOBS = [(facade_stone, 5), (facade_brick, 4), (facade_iron, 6), (facade_ivy, 5)]
