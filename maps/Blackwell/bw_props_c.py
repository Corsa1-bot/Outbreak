# Blackwell props C: garden (airing court), front drive, debris + barricades.
from bw_kit import *
from bw_props_a import OAK, IRON, BRASS, STEEL, CANV, PAPER, PAINT, GLASS, bx, cy, legs4
from bw_props_b import CONC, rubble
import math, random
from pro_lib import rock_pts

HEDGE = lambda b=.5, s=0: S('hedge', base=b, up=.25, jit=.08, seed=s)
BRICK = lambda b=.5, s=0: S('brick', base=b, up=.08, jit=.05, seed=s)
STONE = lambda b=.66, s=0: S('concrete', base=b, up=.1, jit=.03, seed=s)


def hedge(L=10.0, H=4.0, D=3.0, seed=0):
    """clipped box hedge run along x, a season past its last trim: a bevelled box body, an uneven top of overgrown blocks,
    a few sprigs breaking the face, darker at the foot (lumpy hulls read as camo blobs, review 2026-12-09)"""
    P = Prop('Hedge%d_s%d' % (int(L), seed)); rng = random.Random(seed)
    P.add(at(box((L, H - .3, D), .35), (0, (H - .3) / 2 - .15, 0)), HEDGE(.4, seed))
    n = max(2, int(L / 3.0))
    for k in range(n):                                       # overgrown top: blocks of uneven height and width
        w = L / n * rng.uniform(.8, 1.05); x = -L / 2 + (k + .5) * L / n
        P.add(at(box((w, .55 + rng.uniform(0, .35), D - .3 + rng.uniform(0, .3)), .2), (x, H - .35 + rng.uniform(-.05, .1), rng.uniform(-.1, .1))), HEDGE(.46 + rng.uniform(-.03, .03), k))
    for k in range(max(1, int(L / 5))):                      # sprigs on the faces
        x = rng.uniform(-L / 2 + .6, L / 2 - .6); sd = rng.choice((-1, 1))
        P.add(at(box((.7, .6, .35), .12), (x, rng.uniform(1.2, H - .8), sd * (D / 2 + .05))), HEDGE(.5))
    P.add(at(box((L + .1, .5, D + .1), .1), (0, .1, 0)), HEDGE(.28))
    return P


def fountain():
    """dry stone fountain: octagonal basin with a moulded rim, a central pedestal + two dishes, a stained finial; the
    garden's loop island (R 7)"""
    P = Prop('Fountain'); R = 7.0
    P.add(at(lathe([(R, 0), (R, 1.6), (R + .4, 1.8), (R + .4, 2.3), (R - .6, 2.3), (R - .6, .6), (0, .6)], 8, rot0=math.pi / 8), (0, 0, 0)), STONE(.6), False)
    P.add(at(cyl(R - .6, .05, 8, 0, None, 0, math.pi / 8), (0, .62, 0)), S('concrete', base=.36))
    # four stone balls on dies over the rim's edge middles (octagon rot pi/8: the edges' middles sit at pi/4 + k pi/2, rim
    # top y 2.3 from R-.6 to R+.4 at the corners = x cos(pi/8) there). They sat 0.25 outside the rim, in the air (user 2026-12-12)
    rm = (R - .1) * math.cos(math.pi / 8)
    for k in range(4):
        t = k * math.pi / 2 + math.pi / 4; c, s_ = math.cos(t) * rm, math.sin(t) * rm
        P.add(at(box((.8, .3, .8), .05), (c, 2.3 + .15 - .02, s_), (0, -math.degrees(t), 0)), STONE(.62))      # die on the rim
        P.add(at(cyl(.22, .14, 8), (c, 2.3 + .28 - .02, s_)), STONE(.66))                                       # neck
        P.add(at(sphere(.5, 8, 5), (c, 2.3 + .28 + .14 + .46 - .04, s_)), STONE(.7))
    for k in range(6):
        t = k * 1.1; bx(P, (1.2, .2, .8), (math.cos(t) * 4.0, .75, math.sin(t) * 4.0), S('hedge', base=.25), .05, (0, math.degrees(t), 0))
    return P


def fountain_top():
    """the fountain's pedestal + two dishes + finial (same frame as fountain()). Collision none: the dish tops at 5.6 and
    8.3 were perches from the basin (review 2026-12-11); BuildBlackwell's FountainCore box stands in for the pedestal"""
    P = Prop('FountainTop')
    P.add(at(lathe([(1.6, 0), (1.2, .6), (.8, 1.2), (.8, 4.0), (2.8, 4.6), (3.0, 5.0), (.6, 5.1), (.5, 7.0), (1.6, 7.4), (1.7, 7.7), (.3, 7.8), (.35, 9.0), (0, 9.6)], 12), (0, .6, 0)), STONE(.66), True)
    return P


def iron_bench(seed=0):
    """cast-iron garden bench with oak slats (5 long). Support chain (user 2026-12-12: arms floated, back slats crooked):
    seat slats -> leg loops; back slats -> the two back posts (parallel to them, on their front face); arm -> front leg
    top + back post (it ends IN the post); a stretcher ties the leg loops"""
    P = Prop('IronBench_s%d' % seed); L = 5.0
    p0, p1 = V(0, 1.6, .7), V(0, 3.4, 1.1)                       # back post line (x per end)
    post_z = lambda y: p0.z + (y - p0.y) * (p1.z - p0.z) / (p1.y - p0.y)
    tilt = math.degrees(math.atan2(p1.z - p0.z, p1.y - p0.y))    # slats lean back WITH the posts
    for x in (-L / 2 + .3, L / 2 - .3):
        P.add(tube([V(x, 0, -.9), V(x, 1.6, -.7), V(x, 1.6, .7), V(x, 0, .9)], .1, 4, False, False), IRON(.3))
        P.add(tube([V(x, 1.6, .7), V(x, 3.4, 1.1), V(x, 3.6, 1.0)], .1, 4, False, False), IRON(.3))
        P.add(tube([V(x, 1.6, -.8), V(x, 2.4, -.8), V(x, 2.4, post_z(2.4) - .02)], .08, 4, False, False), IRON(.32))   # arm into the post
        for z in (-.9, .9): P.add(at(box((.36, .08, .36), 0), (x, .04, z)), IRON(.26))                                  # cast feet
        P.add(at(box((.2, .12, 1.0), .03), (x, 2.48, -.8 + .5 - .05)), OAK(.5, seed))                                   # oak arm cap
    P.add(tube([V(-L / 2 + .3, .9, -.79), V(L / 2 - .3, .9, -.79)], .06, 4, True, True), IRON(.3))                        # stretcher between the front legs
    for k in range(4): bx(P, (L, .1, .35), (0, 1.7, -.6 + k * .42), OAK(.42 + (k % 2) * .05, seed + k))
    for k in range(3):
        y = 2.3 + k * .45; bx(P, (L, .35, .1), (0, y, post_z(y) - .12), OAK(.44, seed + k), .02, (tilt, 0, 0))
    return P


def gas_lamp():
    """Victorian garden gas lamp post, 12.2 tall (user 2026-12-12: needs hero quality, one lamp everywhere): stone footing,
    octagonal cast base with a service door, fluted lower shaft, brass-banded collar, slim upper shaft with a ladder bar
    (ball ends, a sleeve on the shaft), a capital, a tapered four-pane lantern (corner posts, bottom tray, top band, glow
    'pendant' glass), a pyramid roof with a vent cap + brass finial. Each piece seats on the one under it"""
    P = Prop('GasLamp'); oc = math.pi / 8
    P.add(at(box((1.6, .3, 1.6), .06), (0, .15, 0)), STONE(.6))                                                     # footing
    P.add(at(lathe([(.72, 0), (.72, .2), (.62, .3), (.62, 1.1), (.48, 1.3), (.4, 1.6), (.34, 1.8), (0, 1.8)], 8, rot0=oc), (0, .28, 0)), IRON(.3), True)
    P.add(at(box((.42, .62, .06), .02), (0, .95, -.62 * math.cos(oc) - .01)), IRON(.38))                           # service door
    P.add(at(cyl(.05, .05, 4), (.12, .95, -.62 * math.cos(oc) - .06), (90, 0, 0)), BRASS(.45))                     # its keyhole boss
    P.add(at(lathe([(.36, 0), (.31, .3), (.27, 3.6), (0, 3.6)], 8, rot0=oc), (0, 2.06, 0)), IRON(.33), True)       # fluted lower shaft
    P.add(at(lathe([(.29, 0), (.4, .12), (.4, .32), (.24, .46), (0, .46)], 8, rot0=oc), (0, 5.62, 0)), IRON(.4), True)   # collar
    P.add(at(cyl(.42, .1, 8, 0, None, 0, oc), (0, 5.78, 0)), BRASS(.42))                                            # brass band
    P.add(at(cyl(.2, 3.1, 8, 0, None, 0, oc), (0, 6.04, 0)), IRON(.32))                                             # upper shaft
    P.add(at(box((.36, .3, .36), .04), (0, 8.4, 0)), IRON(.36))                                                     # ladder-bar sleeve
    P.add(tube([V(-.95, 8.4, 0), V(.95, 8.4, 0)], .07, 4, True, True), IRON(.3))                                    # ladder bar
    for x in (-1.0, 1.0): P.add(at(sphere(.11, 6, 4), (x, 8.4, 0)), BRASS(.4))
    P.add(at(lathe([(.21, 0), (.32, .25), (.36, .4), (.16, .55), (0, .55)], 8, rot0=oc), (0, 9.1, 0)), IRON(.38), True)   # capital
    sq = lambda h, y: [V(x * h, y, z * h) for x in (-1, 1) for z in (-1, 1)]
    P.add(hull(sq(.3, 9.6) + sq(.48, 9.8)), IRON(.3))                                                               # bottom tray
    P.gadd(hull(sq(.4, 9.78) + sq(.57, 10.98)), 'pendant')                                                           # glass (glow)
    for x in (-1, 1):
        for z in (-1, 1): P.add(tube([V(x * .45, 9.76, z * .45), V(x * .62, 11.02, z * .62)], .05, 4, True, True), IRON(.28))   # corner posts
    P.add(hull(sq(.6, 10.96) + sq(.66, 11.12)), IRON(.34))                                                          # top band
    P.add(hull(sq(.74, 11.1) + sq(.7, 11.2) + sq(.14, 11.8)), IRON(.3))                                             # roof
    P.add(at(cyl(.17, .22, 8, 0, None, 0, oc), (0, 11.76, 0)), IRON(.36))                                           # vent cap
    P.add(at(cyl(.24, .05, 8, 0, None, 0, oc), (0, 11.98, 0)), IRON(.4))
    P.add(at(sphere(.12, 6, 4), (0, 12.12, 0)), BRASS(.45))                                                         # finial
    return P


def dead_tree(seed=0, H=16.0):
    """dead garden tree: tapered trunk with a lean, 4-6 bare limbs forking twice"""
    P = Prop('DeadTree_s%d' % seed); rng = random.Random(seed)
    lean = V(rng.uniform(-.1, .1), 1, rng.uniform(-.1, .1)).normalized()
    top = lean * H * .55
    P.add(tube([V(0, -.5, 0), lean * H * .2, top], [.9, .6, .4], 6, True, False), S('oak', base=.24, up=.1, jit=.06))
    def limb(p, d, L, r, depth):
        q = p + d * L
        P.add(tube([p, p.lerp(q, .5) + V(0, L * .05, 0), q], [r, r * .7, r * .4], 4, False, False), S('oak', base=.26, up=.1, jit=.06))
        if depth:
            for s in (-1, 1):
                nd = (d + V(rng.uniform(-.6, .6), rng.uniform(.0, .5), rng.uniform(-.6, .6)) * .8).normalized()
                limb(q, nd, L * .6, r * .55, depth - 1)
    for k in range(rng.randint(4, 6)):
        t = k * math.tau / 5 + rng.uniform(-.3, .3); d = V(math.cos(t), rng.uniform(.4, 1.0), math.sin(t)).normalized()
        limb(lean * H * rng.uniform(.35, .55), d, rng.uniform(3.5, 5.5), .3, 2)
    return P


def gazebo():
    """octagonal iron gazebo (Mystery Box spot): stone plinth with a step, 8 slender columns, scroll brackets, a
    lead roof with a finial; R 7, open all round"""
    P = Prop('Gazebo'); R = 7.0; H = 9.0
    P.add(at(lathe([(R + .6, 0), (R + .6, .5), (R, .5), (R, 1.0), (0, 1.0)], 8, rot0=math.pi / 8), (0, 0, 0)), STONE(.6))
    for k in range(8):
        t = k * math.tau / 8 + math.pi / 8; q = V(math.cos(t) * (R - .5), 1.0, math.sin(t) * (R - .5))
        P.add(at(lathe([(.3, 0), (.3, .3), (.15, .5), (.13, H - .8), (.3, H - .5), (.32, H)], 6), q), IRON(.34))
        qq = V(math.cos(t + math.tau / 8) * (R - .5), 1.0, math.sin(t + math.tau / 8) * (R - .5))
        arc = [q.lerp(qq, i / 6) + V(0, H - .2 - math.sin(math.pi * i / 6) * 1.2, 0) for i in range(7)]
        P.add(tube(arc, .07, 3, False, False), IRON(.34))
        P.add(tube([q + V(0, 1.0 + 1.2, 0), qq + V(0, 1.0 + 1.2, 0)], .06, 3, False, False), IRON(.34))
    # the roof is a CLOSED lathe (it started at the eave ring: from below the cone's inside showed sky through the one-
    # sided roof, user 2026-12-12); under it a boarded ceiling ring, 8 ribs from the column heads to a centre boss
    P.add(at(lathe([(0, 0), (R + .8, 0), (R + .8, .4), (R * .4, 3.6), (.6, 4.6), (.3, 5.4), (0, 5.6)], 8, rot0=math.pi / 8), (0, H + 1.0, 0)), S('iron', base=.42, up=.1), False)
    P.add(at(cyl(R + .1, .15, 8, 0, None, 0, math.pi / 8), (0, H + .87, 0)), OAK(.4))                  # ceiling boards
    for k in range(8):
        t = k * math.tau / 8 + math.pi / 8
        P.add(tube([V(0, H + .78, 0), V(math.cos(t) * (R - .5), H + .78, math.sin(t) * (R - .5))], .12, 4, True, True), IRON(.32))
    P.add(at(lathe([(.5, 0), (.5, .2), (.3, .45), (0, .55)], 8), (0, H + .87, 0), (180, 0, 0)), IRON(.36))   # centre boss
    P.add(at(sphere(.45, 8, 5), (0, H + 6.7, 0)), BRASS(.4))
    return P


def garden_wall(L=20.0, H=12.0, seed=0):
    """12-ft airing-court wall run along x: brick body (2 thick), piers every 10, stone coping, a damp moss band at the foot"""
    P = Prop('GardenWall%d_s%d' % (int(L), seed)); rng = random.Random(seed)
    bx(P, (L, H + .5, 2.0), (0, (H + .5) / 2 - .5, 0), BRICK(.46, seed), 0)
    for x in [-L / 2 + k * 10 for k in range(int(L / 10) + 1)]: bx(P, (2.4, H + .9, 2.6), (x, (H + .9) / 2 - .5, 0), BRICK(.42), 0)
    bx(P, (L + .6, .5, 2.6), (0, H + .25, 0), STONE(.62)); P.add(prism_x([(-1.3, H + .5), (1.3, H + .5), (0, H + 1.2)], -L / 2, L / 2), STONE(.58))
    bx(P, (L, 1.4, 2.5), (0, .4, 0), STONE(.5), .06)                         # projecting plinth course
    # no ivy masses (hull blobs read as blobs, review 2026-12-09): a damp moss band along the foot, varying height
    for k in range(max(1, int(L / 10))):
        x0 = -L / 2 + k * 10; w = min(10, L / 2 - x0) - 1.3; hh = rng.uniform(.6, 1.3)
        if w > 1: [bx(P, (w, hh, .06), (x0 + 1.2 + w / 2, hh / 2 + .9, sz * 1.02), HEDGE(.3, k), 0) for sz in (-1, 1)]
    return P


def iron_gate(W=8.0, H=10.0):
    """boarded iron garden gate between two brick piers: bars with spear tops, planks nailed across (zombies come over)"""
    P = Prop('IronGate'); rng = random.Random(2)
    for x in (-W / 2 - 1.3, W / 2 + 1.3): bx(P, (2.6, H + 2, 2.6), (x, (H + 2) / 2, 0), BRICK(.44)); bx(P, (3.0, .6, 3.0), (x, H + 2.3, 0), STONE(.62)); P.add(at(sphere(.9, 8, 5), (x, H + 3.3, 0)), STONE(.6))
    for k in range(13):
        x = -W / 2 + .3 + k * (W - .6) / 12; cy(P, .08, H - .5, (x, 0, 0), IRON(.34), 4); P.add(at(lathe([(.18, 0), (0, .6)], 4), (x, H - .5, 0)), IRON(.36))
    for y in (1.5, 5.0, H - 1.5): bx(P, (W, .25, .15), (0, y, 0), IRON(.32))
    for k in range(5): bx(P, (W + .6, .9, .25), (0, 2.0 + k * 1.5, -.3), OAK(.4 + rng.uniform(-.05, .05), k), .03, (0, 0, rng.uniform(-6, 6)))
    return P


def gravel_path(L, W, seed=0):
    """gravel walk (along x) with brick edging"""
    P = Prop('Gravel%dx%d_s%d' % (int(L), int(W), seed))
    P.add(quad(L, W, 'y', .04, 0, 0), S('concrete', base=.55, up=0, jit=.05, seed=seed))
    for z in (-W / 2, W / 2): bx(P, (L, .3, .4), (0, .1, z), BRICK(.4), 0)
    return P


def colonnade(L=30.0, seed=0):
    """open colonnade along the garden wall (perk spot): stone columns every 6 carrying an architrave, a boarded ceiling
    on joists from the architrave to a wall plate, a lean-to slate roof over it sloping back to the wall; 8 deep, back on
    z 0 (the wall's face is .8 behind: every back piece runs on to z .9, into the wall), front toward -z.
    Closed from below (user 2026-12-12: up-looks under it saw slots and sky): ceiling + end beams + end infill"""
    P = Prop('Colonnade%d' % int(L)); D, H = 8.0, 10.0; E = L / 2 + .7; ZB = .9
    for x in [-L / 2 + k * 6 for k in range(int(L / 6) + 1)]:
        P.add(at(lathe([(.9, 0), (.9, .6), (.6, .9), (.5, H - 1.2), (.8, H - .6), (.9, H)], 8), (x, 0, -D)), STONE(.64))
    bx(P, (2 * E, 1.2, 1.4), (0, H + .6, -D), STONE(.6))                                          # architrave
    for sx in (-1, 1): bx(P, (1.0, 1.2, D + ZB - .7), (sx * (E - .5), H + .6, (-D + .7 + ZB) / 2 - .02), STONE(.58))   # end beams to the wall
    bx(P, (2 * E, 1.0, .7), (0, H + .7, ZB - .35), STONE(.56))                                    # wall plate
    for k in range(int(L / 3)):                                                                    # joists, architrave -> wall plate
        x = -L / 2 + 1.5 + k * 3.0
        if abs(abs(x) - (E - .5)) < .8: continue
        bx(P, (.35, .45, 7.6), (x, H + .98, -3.55), OAK(.34, seed + k), .03)
    bx(P, (2 * E, .2, D + .7 + ZB), (0, H + 1.3, (-D - .7 + ZB) / 2), OAK(.42, seed))                # boarded ceiling
    for k in range(int(2 * E / 1.2)):                                                              # board joints (seen from below)
        P.add(quad(.04, D + .6, 'y', H + 1.16, -E + .6 + k * 1.2, (-D - .7 + ZB) / 2, flip=True), OAK(.28))
    yu = lambda z: H + 1.2 + (z + D + .9) * 2.4 / (D + .9 + ZB)                                    # roof underside line
    P.add(hull([V(x, y, z) for x in (-E - .2, E + .2) for (y, z) in ((H + 1.2, -D - .9), (H + 1.8, -D - .9), (yu(ZB) + .6, ZB), (yu(ZB), ZB))]), S('iron', base=.42, up=.1))
    for sx in (-1, 1):                                                                             # end infill under the roof slope
        P.add(hull([V(sx * x, y, z) for x in (E - .25, E - .05) for (y, z) in ((H + 1.35, -D - .6), (H + 1.35, ZB), (yu(ZB) + .05, ZB), (yu(-D - .6) + .05, -D - .6))]), STONE(.6))
    P.add(quad(L + 1, D + ZB, 'y', .05, 0, (-D + ZB) / 2), STONE(.5))
    return P


def drive_pillar():
    """entrance gate pillar: stone plinth, brick shaft, cornice cap, stone ball"""
    P = Prop('DrivePillar')
    bx(P, (3.6, 1.2, 3.6), (0, .6, 0), STONE(.6)); bx(P, (3.0, 9.0, 3.0), (0, 5.7, 0), BRICK(.44))
    bx(P, (3.8, .7, 3.8), (0, 10.5, 0), STONE(.64)); P.add(at(sphere(1.2, 10, 6), (0, 12.0, 0)), STONE(.66))
    return P


def iron_fence(L=20.0, H=8.0, seed=0):
    """railings along x on a low brick dwarf wall: spear-top bars, two rails, a post every 10"""
    P = Prop('IronFence%d_s%d' % (int(L), seed))
    bx(P, (L - .02, 1.6, 1.4), (0, .8 - .3, 0), BRICK(.44, seed), 0); bx(P, (L - .02, .3, 1.7), (0, 1.45, 0), STONE(.62))   # runs butt, never overlap
    n = int(L / 1.25)                                          # a bar every 1.25
    for k in range(n):
        x = -L / 2 + k * L / n; cy(P, .06, H - 2, (x, 1.6, 0), IRON(.3), 4); P.add(at(lathe([(.14, 0), (0, .5)], 4), (x, H - .4, 0)), IRON(.32))
    for y in (2.4, H - 1.0): bx(P, (L, .2, .12), (0, y, 0), IRON(.3))
    return P


def front_steps(W=14.0):
    """three stone steps up to the front porch (along x, rising to -z ... toward the doors at +z), cheek walls"""
    P = Prop('FrontSteps%d' % int(W))
    for k in range(3): bx(P, (W, .65 * (k + 1), (3 - k) * 1.2), (0, .65 * (k + 1) / 2, -(3 - k) * .6), STONE(.6 - k * .02), .03)
    return P


def porch_column(H=14.0):
    P = Prop('PorchColumn%d' % int(H))
    P.add(at(lathe([(1.1, 0), (1.1, .8), (.8, 1.2), (.7, H - 1.6), (1.0, H - 1.0), (1.2, H - .4), (1.2, H)], 10), (0, 0, 0)), STONE(.66), True)
    return P


def barricade(seed=0, W=10.0):
    """survivors' barricade: a toppled gurney, two wheelchairs, a mattress and planks jammed across (loose pile)"""
    P = Prop('Barricade_s%d' % seed); rng = random.Random(seed)
    for k in range(5):
        bx(P, (rng.uniform(5, W), .3, .9), (rng.uniform(-1, 1), rng.uniform(.5, 4.5), rng.uniform(-.3, .3)), OAK(.4 + rng.uniform(-.05, .05), k), .03, (rng.uniform(-8, 8), rng.uniform(-10, 10), rng.uniform(-4, 4)))   # jammed flat: < 3 deep
    bx(P, (6.5, .5, 3.0), (rng.uniform(-2, 2), 1.6, 0), CANV(.6), .15, (78, 0, 0))   # mattress on its edge
    for k in range(3):
        bx(P, (2.0, 2.5, 1.4), (-W / 2 + 2 + k * 3, 1.25, rng.uniform(-.2, .2)), PAINT(.4, k), .05, (0, rng.uniform(-10, 10), rng.uniform(-10, 10)))
    return P


def _graft(P, Q, steps):
    """bake Q's solid into P after a list of ('rot', (rx, ry, rz)) / ('rest', (x, y, z)) steps (rest: lowest point on y)"""
    import bw_place
    for kind, v in steps:
        if kind == 'rot': bw_place.placed(Q, (0, 0, 0), v)
        else:
            y0 = min(p[1] for p in Q.solid.V); bw_place.placed(Q, (v[0], v[1] - y0, v[2]))
    o = len(P.solid.V); P.solid.V += Q.solid.V
    P.solid.F += [tuple(i + o for i in f) for f in Q.solid.F]; P.solid.UV += Q.solid.UV; P.solid.SM += Q.solid.SM


def door_barricade(W=8.0, H=9.5, seed=0):
    """what blocks a debris door in Blackwell (r9, user 2026-12-11: the Last Stop junk piles floated in the openings): a
    white-enamelled hospital bed tipped on its side across the doorway (side rail on the floor, its wire spring deck
    upright and see-through, head + foot frames with bars sticking out toward the buyer, legs back into the reveal), the
    striped mattress slumped off it: one half flat on the floor, folded up against the springs; boards nailed jamb to
    jamb across the reveal behind; a heap of fallen bricks off one jamb. Origin = bottom centre of the opening on the
    wall centre line; front (-z) = buyer. Reads as a bed at 12-15 studs (review r2: the old one read as a black cabinet)"""
    P = Prop('DoorBarricade%d' % int(W)); rng = random.Random(seed)
    EN = lambda b=.82, s_=0: S('tile', base=b, up=.18, jit=.05, seed=s_)       # chipped white enamel
    SP = S('steel', base=.62, up=.15, jit=.04)
    Lb = min(6.8, W - .4); hx = Lb / 2; zd = -2.8; yb, yt = .2, 3.3             # deck plane z, side rails (floor / top)
    for y in (yb, yt):                                                           # the two long side rails
        P.add(tube([V(-hx, y, zd), V(hx, y, zd)], .12, 6, True, True), EN())
    for x in (-hx, hx):                                                          # head (x-) + foot (x+) frames
        out = 2.6 if x < 0 else 1.7                                              # head stands taller than the foot
        for y in (yb, yt):                                                       # posts: legs back to the wall, frame out to the buyer
            P.add(tube([V(x, y, zd + 1.3), V(x, y, zd - out)], .13, 6, True, True), EN(.78))
            P.add(at(cyl(.2, .18, 8), (x, y, zd + 1.3), (90, 0, 0)), S('iron', base=.3))   # castor bosses on the leg ends
        P.add(tube([V(x, yb, zd - out), V(x, yb + .35, zd - out - .25), V(x, yt - .35, zd - out - .25), V(x, yt, zd - out)], .12, 6, True, True), EN())
        for k in range(1, 6):                                                    # bars
            y = yb + k * (yt - yb) / 6
            P.add(tube([V(x, y, zd - .1), V(x, y, zd - out - .15)], .05, 4, True, True), EN(.74))
        P.add(tube([V(x, yb, zd - out * .55), V(x, yt, zd - out * .55)], .07, 4, True, True), EN(.8))   # cross rail
    for k in range(9):                                                           # wire spring deck: verticals + diagonals
        x = -hx + .4 + k * (Lb - .8) / 8
        P.add(tube([V(x, yb + .1, zd), V(x, yt - .1, zd)], .035, 4, True, True), SP)
    for k in range(4):
        y = yb + .5 + k * (yt - yb - 1.0) / 3
        P.add(tube([V(-hx + .1, y, zd), V(hx - .1, y, zd)], .035, 4, True, True), SP)
    for k in range(7):
        x = -hx + .3 + k * (Lb - .6) / 6
        P.add(tube([V(x, yb + .2, zd + .02), V(min(hx - .1, x + 1.0), yt - .2, zd + .02)], .025, 3, True, True), SP)
    # the mattress slumped off: a flat half on the floor and a half folded up against the springs, a roll at the fold
    MW, MT = Lb - .9, .5; MC = S('canvas', base=.74, up=.12, jit=.04)
    bx(P, (MW, MT, 2.0), (0, MT / 2 + .02, zd - 1.5), MC, .18, (0, 2, 0))
    up = hull([V(sx * MW / 2, y, z) for sx in (-1, 1) for (y, z) in ((.3, zd - .55), (.75, zd - 1.0), (2.2, zd - .3), (2.3, zd - .8))])
    P.add(up, MC)
    P.add(tube([V(-MW / 2, .55, zd - .8), V(MW / 2, .55, zd - .8)], .38, 8, True, True), S('canvas', base=.66, up=.1))   # the fold
    for k in range(6):                                                           # blue-grey ticking on the flat half + the fold
        x = -MW / 2 + .5 + k * (MW - 1.0) / 5
        P.add(quad(.14, 1.9, 'y', MT + .025, x, zd - 1.5), S('glass', base=.5, up=0))
    for sx in (-1, 1): bx(P, (.3, 9.0, .15), (sx * (W / 2 - 1.2), 4.5, -1.6), OAK(.36, seed + sx), 0)     # two uprights the boards are nailed to (floor up)
    for k, (y, tilt) in enumerate(((3.85, 2), (5.0, -4), (6.1, 5), (7.3, -2), (8.5, 4))):                       # boards across the reveal
        L = W - .1; c = 0.0
        bx(P, (L, .75, .2), (c, y, -1.42), OAK(.44 + rng.uniform(-.06, .06), k + seed), 0, (0, 0, tilt))
        for sx in (-1, 1):
            ex = c + sx * (L / 2 - .25); ey = y + sx * math.sin(math.radians(tilt)) * (L / 2 - .25)
            for dy in (-.18, .18): P.add(at(cyl(.06, .06, 4), (ex, ey + dy, -1.52), (90, 0, 0)), IRON(.22))
    z0 = zd - 2.9
    cx_ = rng.choice((-1, 1)) * W / 4                                                                 # fallen bricks: one heap off a jamb
    for k in range(6):                                                                                 # (buyer side only: a ramp may fall away behind)
        a = rng.uniform(0, math.tau); d = rng.uniform(0, 1.3) ** 1.5
        x = max(-W / 2 + .5, min(W / 2 - .5, cx_ + math.cos(a) * d)); z = z0 - .3 - abs(math.sin(a)) * d
        bx(P, (.7, .35, .35), (x, .175, z), S('brick', base=rng.uniform(.4, .55)), 0, (rng.uniform(-6, 6), rng.uniform(0, 180), rng.uniform(-6, 6)))
    return P


def planks(seed=0, w=6.0, h=7.0):
    """boards nailed over an opening (wall prop, back on z 0)"""
    P = Prop('Planks_s%d' % seed); rng = random.Random(seed)
    for k in range(int(h / 1.3)):
        bx(P, (w + rng.uniform(.4, 1.0), .9, .25), (rng.uniform(-.2, .2), .8 + k * 1.3, -.15), OAK(.42 + rng.uniform(-.06, .06), k), .03, (0, 0, rng.uniform(-8, 8)))
    return P
