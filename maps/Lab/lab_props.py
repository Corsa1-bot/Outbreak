# Map 3 "The Lab": the zone PROPS kit (KIT M of bw_dress_export). 17 modules, each authored AT THE ORIGIN in lab_z1's frame
# (Roblox x, y UP, z; floor y 0; "front" = local -Z, the side a player stands). Wall props: back face on the plane z = 0, all at
# z <= 0. Freestanding props: centred on x 0, z 0. The lead (S1 map build) places them in Studio; research brief:
# assets/design/Map3/research/03-props-vfx-core.md section A.
#
# Think-sheet (dawn-build 0):
# 1 What: the furnishing of an abandoned bio-lab: specimen tanks (intact + smashed), lab bench, gurney, lockers, canteen
#   (table, tipped table, serving counter, vending machine), server racks + control console, crates + drums, floor debris,
#   the freight lift (cage segment + platform) and the decontamination arch. Refs: BSL-4 lab furniture, Black Mesa / RE
#   Umbrella lab sets, hospital gurneys, canteen steam tables, 19-inch racks, goods-lift shaft frames, decon shower gates.
# 2 Held: every module stands on its own feet (plinth, legs, casters, base plates); wall props sit on the z 0 plane; shelves,
#   screens, hoses hang from a bracket or a fitting; nothing floats.
# 3 Seen: at 5-stud eye height from the front (-Z) and 3/4 from above; the back of freestanding props is dressed too.
# 4 Alive: the lead turns the pale colour groups to Neon: the LED group (lino ramp, cyan-green) = rack LEDs, tank lamp ring,
#   console screens, vending panel; the violet group (terrazzo ramp) = the decon UV tube. Glass: NONE built (tank glass is
#   the lead's); shards use the pale cyan-grey SmoothPlastic group.
# 5 Story: the specimen tank smashed, the canteen overturned, the freight lift left at the last floor.
# 6 Gates: lab_props_preview shots (maps/Lab/previews/LabProps_*.png), then the KIT=M export (PARTS <= 100).
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lab_z1 import *
import lab_z1 as LZ
F = 0.0                                                                     # this kit is authored at floor 0 (lab_z1's F is swapped in per job)

# the two glow-able colour groups live on ramps the Lab never uses (their material columns are SmoothPlastic / Granite):
#   lino -> pale cyan-grey (glass shards) .. cyan-green light (LEDs, screens);  terrazzo -> violet (the UV tube)
if os.environ.get('KIT', 'M') in ('M', 'N'):
    G.PAL.ramps['lino'] = ('#1c2a2c', '#86a8ac', '#2ff0c8'); G.PAL.ramps['terrazzo'] = ('#2a1458', '#7a3cf0', '#d0b0ff')
SHD = lambda b=.5, s=0: S('lino', base=b, up=0, jit=0, seed=s)              # glass shards, glassware: pale cyan-grey
LED = lambda b=.97, s=0: S('lino', base=b, up=0, jit=0, seed=s)             # LEDs, lamp rings: bright cyan-green
SCR = lambda b=.78, s=0: S('lino', base=b, up=0, jit=0, seed=s)             # lit screens, light panels: its own group
UVT = lambda b=.85, s=0: S('terrazzo', base=b, up=0, jit=0, seed=s)         # the UV tube


def kit(fn):
    """a job at floor 0: lab_z1's helpers (crate, drum, panel ...) read its F"""
    def job():
        old = LZ.F; LZ.F = 0.0
        try: return fn()
        finally: LZ.F = old
    job.__name__ = fn.__name__; job.__doc__ = fn.__doc__
    return job


class Tl(At):
    """a frame with a free pitch/yaw/roll about a pivot: everything drawn in it is tipped (a tipped table, a knocked cap);
    o = where the pivot lands, pv = the pivot in the drawn coordinates"""
    def __init__(s, P, o, rot=(0, 0, 0), pv=(0, 0, 0)): s.P, s.o, s.yaw, s.rot, s.pv = P, o, 0, rot, pv
    def _t(s, bm): at(bm, (-s.pv[0], -s.pv[1], -s.pv[2])); at(bm, (0, 0, 0), s.rot); return at(bm, s.o)



def ring(a, r0, r1, y0, y1, sh, n=24, sm=False):
    """a flat annulus (a gasket, a collar, a lamp ring)"""
    a.add(at(lathe([(r0, y0), (r1, y0), (r1, y1), (r0, y1)], n, True), (0, 0, 0)), sh, sm)


def radial(a, t, r, y, size, sh):
    """a box at polar (t, r) turned so its local x is the radius"""
    a.b(size, (math.cos(t) * r, y, math.sin(t) * r), sh, 0, (0, -math.degrees(t), 0))


def shard(a, rng, t, r, y0, h, wid=.4, sh=None, lean=.2):
    """a standing glass shard on a ring: a thin wedge with a broken, uneven tip"""
    sh = sh or SHD(.5); c, s = math.cos(t), math.sin(t); tc, ts = -s, c; k = rng.uniform(.3, .7)
    def p(rr, u, y): return (c * rr + tc * u, y, s * rr + ts * u)
    hx(a, [p(r, -wid / 2, y0), p(r, wid / 2, y0), p(r + .1, -wid / 2, y0), p(r + .1, wid / 2, y0),
           p(r + lean * h, -wid * .42, y0 + h), p(r + lean * h * .6, wid * .4, y0 + h * rng.uniform(.3, .6))], sh)


def floor_shard(a, rng, x, z, sz, y=0.0):
    sh = SHD(.5 + rng.uniform(-.04, .04)); n = rng.choice((3, 4)); t0 = rng.uniform(0, math.tau); pts = []
    for k in range(n):
        t = t0 + k * math.tau / n + rng.uniform(-.4, .4); rr = sz * rng.uniform(.5, 1)
        for h in (y + .01, y + .05 + rng.uniform(0, .04)): pts.append((x + math.cos(t) * rr, h, z + math.sin(t) * rr * .8))
    hx(a, pts, sh)


def bar(a, p0, p1, w, t, sh, up=(0, 1, 0)):
    """a flat bar from p0 to p1 (w wide across `up`'s plane, t thick): a hull of its eight corners, whatever the angle"""
    p0, p1 = V(*p0), V(*p1); d = (p1 - p0).normalized(); n = d.cross(V(*up))
    if n.length < .1: n = d.cross(V(1, 0, 0))
    n.normalize(); m = d.cross(n).normalized()
    hx(a, [tuple(p + n * sw * w / 2 + m * st * t / 2) for p in (p0, p1) for sw in (-1, 1) for st in (-1, 1)], sh)


def nut(a, p, sh, s=.13, rot=(0, 0, 0)):
    """a bolt head: a 12-tri box (cylinders cost 20+)"""
    a.b((s, s, s * .7), p, sh, 0, rot)


def rnut(a, t, r, y, sh, s=.13):
    """a bolt head on a round body, facing out"""
    a.b((s * .7, s, s), (math.cos(t) * r, y, math.sin(t) * r), sh, 0, (0, -math.degrees(t), 0))


def tap(a, x, y, z, r, rng, wheel_sh=None):
    """a light gate valve on a pipe running along x: flanges, body, bonnet, stem, a spoked handwheel"""
    for e in (-1, 1): a.c(r * 1.7, .1, (x + e * r * 1.5, y, z), IR(.3), 6, (0, 0, 90))
    a.c(r * 1.3, r * 3.0, (x + r * 1.5, y, z), IR(.3), 6, (0, 0, 90)); a.c(r * .8, r * 2.6, (x, y, z), IR(.3), 6)
    a.c(.04, r * 2.0, (x, y + r * 2.5, z), ST(.6), 4)
    for e in (0, 90): a.b((r * 3.2, .05, .07), (x, y + r * 4.5, z), wheel_sh or HZ(.55), 0, (0, e + rng.uniform(0, 30), 0))


# ======================================================================== 1 + 2 the specimen tank
def tank_base(a, rng, broken=False):
    P = a.P
    a.add(at(lathe([(0, 0), (3.55, 0), (3.55, .28), (3.35, .4), (0, .4)], 24), (0, 0, 0)), IR(.28), True)                # the foot
    a.add(at(lathe([(0, .35), (3.3, .35), (3.3, 1.5), (0, 1.5)], 24), (0, 0, 0)), ST(.36), True)                         # the drum
    a.add(at(lathe([(0, 1.42), (3.5, 1.42), (3.5, 1.8), (0, 1.8)], 24), (0, 0, 0)), SS(.42), True)                       # the rim
    a.add(at(lathe([(3.0, 1.8), (3.4, 1.8), (3.4, 2.1), (3.58, 2.1), (3.58, 2.45), (3.0, 2.45)], 20, True), (0, 0, 0)), IR(.22))   # glass gasket + clamp band in one
    for k in range(8): rnut(a, k * math.tau / 8 + .2, 3.58, 2.28, ST(.58), .16)                                              # clamp bolts
    ring(a, .3, .7, 1.8, 1.86, ST(.3), 10); a.c(.3, .02, (0, 1.8, 0), DK(.03), 8)                                          # the drain in the deck
    for q in range(2): a.b((1.5, .04, .07), (0, 1.84, 0), IR(.2), 0, (0, q * 90 + 30, 0))
    for k in range(6): nut(a, (math.cos(k * 1.05 + .5) * 2.4, 1.83, math.sin(k * 1.05 + .5) * 2.4), ST(.5), .16)
    for k in range(8): rnut(a, k * math.tau / 8, 3.52, 1.62, ST(.55), .14)                                                  # rim bolts
    for yw, vr in ((20, .17), (-125, .2)):                                                                                 # two valved bypass loops round the drum
        w = At(P, 0, 0, 0, yw)
        w.t([(-.85, .9, -3.2), (-.85, .9, -3.95), (.85, .9, -3.95), (.85, .9, -3.2)], .13, IR(.3), 5)
        tap(w, 0, .9, -3.95, vr, rng)
        for e in (-1, 1): w.b((.34, .34, .1), (e * .85, .9, -3.42), ST(.4))                                                # flanges where the pipe leaves the drum
    w = At(P, 0, 0, 0, 205); w.t([(0, 1.1, -3.2), (0, 1.1, -3.85), (.25, .7, -4.1)], .16, DK(.1), 5)                       # a hose stub capped with a quick coupling
    w.c(.22, .3, (.25, .7, -4.1), ST(.5), 6, (-30, 0, 0)); w.c(.27, .08, (.25, .55, -4.2), IR(.3), 6, (-30, 0, 0))
    for k in range(4):                                                                                                     # the posts: slim, with foot + head brackets, ties
        t = math.radians(45 + k * 90)
        if broken and k in (1, 2): continue
        radial(a, t, 3.42, 6.7, (.34, 9.8, .42), ST(.4 + k * .02))
        for y in (2.05, 11.35): radial(a, t, 3.42, y, (.5, .5, .7), IR(.3))
        for y in (5.0, 8.4): radial(a, t, 3.42, y, (.4, .14, .5), IR(.26))
        rnut(a, t, 3.7, 2.05, ST(.56), .14); rnut(a, t, 3.7, 11.35, ST(.56), .14)


def tank_cap(a, rng, lamp=True):
    """the top cap: collar, domed lid, conduit + hose stubs up to y 13, the lamp ring underneath"""
    a.add(at(lathe([(0, 11.55), (3.55, 11.55), (3.55, 12.0), (3.3, 12.12), (3.2, 12.4), (2.2, 12.6), (0, 12.6)], 24), (0, 0, 0)), SS(.4), True)
    for k in range(8): nut(a, (math.cos(k * .785) * 3.35, 12.15, math.sin(k * .785) * 3.35), ST(.56), .15)
    for x, z, h in ((1.3, .5, .4), (-1.0, 1.2, .35), (-.2, -1.5, .4)):
        a.c(.4, .08, (x, 12.6, z), IR(.3), 6); a.c(.22, h, (x, 12.6, z), ST(.5), 6); a.c(.28, .08, (x, 12.6 + h - .08, z), IR(.3), 6)
    a.t([(-1.9, 12.55, .2), (-1.9, 12.85, .2), (-1.5, 12.97, .2), (-.9, 12.85, .2), (-.7, 12.55, .2)], .1, DK(.1), 5)
    ring(a, 2.35, 2.9, 11.38, 11.55, LED(.97) if lamp else DK(.1), 20)                                                     # the lamp ring (its light = the LED group)
    for k in range(4): a.b((.14, .14, .6), (math.cos(k * 1.57 + .8) * 2.62, 11.5, math.sin(k * 1.57 + .8) * 2.62), IR(.2), 0, (0, -math.degrees(k * 1.57 + .8) + 90, 0))


def tank():
    P = Prop(N_ + 'LabKitTank'); a = At(P, 0, 0, 0); rng = random.Random(101)
    tank_base(a, rng); tank_cap(a, rng)
    return P


def tank_broken():
    """the same tank after the specimen got out: the cap knocked askew on its two good posts, one post snapped (stump + a
    bent top), one fallen, a jagged ring of glass left in the clamp, shards across the floor, a torn hose, dried residue"""
    P = Prop(N_ + 'LabKitTankBroken'); a = At(P, 0, 0, 0); rng = random.Random(102)
    tank_base(a, rng, broken=True)
    t1 = math.radians(135)
    radial(a, t1, 3.42, 4.6, (.34, 5.6, .42), ST(.42))                                                                      # the snapped post: a stump ...
    hx(a, [(math.cos(t1) * 3.42 + dx, 7.4 + dy, math.sin(t1) * 3.42 + dz) for dx, dy, dz in ((-.2, 0, -.2), (.2, 0, .2), (-.2, 0, .2), (.2, 0, -.2), (-.35, .6, .1), (.3, .45, -.1))], ST(.44))   # ... its torn end
    a.b((.34, 4.6, .42), (-4.4, .21, 2.7), ST(.4), 0, (90, -35, 0))                                                          # the other post, fallen
    radial(a, math.radians(225), 3.42, 2.05, (.5, .5, .7), IR(.3)); radial(a, math.radians(135), 3.42, 2.05, (.5, .5, .7), IR(.3))
    cap = Tl(P, (2.6, 11.5, 0), (0, 0, -12), (2.6, 11.5, 0))                                                                # the cap pivots on the two intact posts (x +2.4)
    tank_cap(cap, rng, lamp=False)
    a.t([(-1.1, 13.3, -3.2), (-1.6, 12.2, -4.5), (-2.7, 8.0, -5.1), (-3.6, 3.0, -5.5), (-4.3, .4, -5.1), (-5.2, .14, -4.3)], .15, DK(.1), 5)   # the torn feed hose, dragged to the floor
    a.c(.2, .36, (-5.2, .14, -4.3), ST(.5), 6, (80, 30, 0))
    for k in range(11):                                                                                                    # the glass left standing in the clamp ring
        t = 1.15 + k * (math.tau - 1.15) / 11 + rng.uniform(-.06, .06); h = rng.uniform(.25, 2.7) if k % 4 else rng.uniform(.1, .5)
        shard(a, rng, t, 3.12, 2.45, h, wid=rng.uniform(.5, 1.0), lean=rng.uniform(.0, .35))
    for k in range(14):                                                                                                    # on the floor, thrown
        t = rng.uniform(0, math.tau); rr = rng.uniform(3.9, 5.7)
        floor_shard(a, rng, math.cos(t) * rr, math.sin(t) * rr, rng.uniform(.18, .6))
    for k in range(4):                                                                                                     # on the rim (the plinth top)
        t = rng.uniform(0, math.tau); rr = rng.uniform(.9, 2.6); floor_shard(a, rng, math.cos(t) * rr, math.sin(t) * rr, rng.uniform(.2, .5), 1.8)
    hx(a, [(-4.6 + math.cos(t) * r, y, -4.9 + math.sin(t) * r * .8) for t, r in ((0, 1.1), (1.2, .8), (2.4, 1.3), (3.6, .9), (4.8, 1.2)) for y in (.0, .04)], PT(.08))   # dried residue, dark grey-green
    hx(a, [(3.9 + math.cos(t) * r, y, 2.2 + math.sin(t) * r * .7) for t, r in ((0, .9), (1.5, .6), (3.0, 1.0), (4.5, .7)) for y in (.0, .04)], PT(.09))
    return P


# ======================================================================== 3 the lab bench
def stool(a, x, z, yaw, rng, h=1.9):
    """a lab stool: padded seat on a steel ring, three splayed legs, a foot ring"""
    s = At(a.P, x, 0, z, yaw); s.c(.52, .14, (0, h - .14, 0), CV(.3), 10, bev=0) if False else s.c(.52, .14, (0, h - .14, 0), CV(.3), 10)
    s.c(.4, .08, (0, h - .22, 0), IR(.2), 8)
    for k in range(3):
        t = k * math.tau / 3 + .5; s.t([(math.cos(t) * .3, h - .22, math.sin(t) * .3), (math.cos(t) * .55, .06, math.sin(t) * .55)], .04, ST(.5), 4)
    s.t([(math.cos(q * .785) * .46, .75, math.sin(q * .785) * .46) for q in range(9)], .03, ST(.46), 4)


def bench():
    """a steel lab bench: two drawer pedestals on kick plates, a black epoxy top round a stainless sink with a gooseneck tap
    and a pair of cross taps, a microscope, a dead CRT, glassware, a clipboard and papers, a waste bin + carboy in the knee
    hole, the trap running into the back panel, a stool tucked in at the front"""
    P = Prop(N_ + 'LabKitLabBench'); a = At(P, 0, 0, 0); rng = random.Random(303); TOPY = 2.5
    for s in (-1, 1):
        x = s * 3.55
        a.b((1.8, .22, 2.2), (x, .11, 0), IR(.2)); a.b((1.9, 2.08, 2.3), (x, 1.26, 0), ST(.4), .02)
        a.b((.05, 1.7, 1.9), (s * 4.52, 1.26, 0), ST(.3)); a.b((.05, .06, 1.9), (s * 4.5, 2.3, 0), IR(.2))
        for k, yc in enumerate((.62, 1.27, 1.92)):
            module(a, x, yc, 1.7, .6, SS, rng, d=1.15, st='ok' if (s, k) != (1, 0) else 'dent')
            a.b((.8, .07, .12), (x, yc + .15, -1.15 - .16 - .06), ST(.6), .02)
    a.b((5.2, 1.95, .08), (0, 1.28, 1.1), ST(.32)); a.b((5.2, .12, .1), (0, 2.18, -1.0), ST(.36)); a.b((5.2, .1, .5), (0, .55, .85), ST(.3))   # modesty panel, stretcher, a low shelf at the back
    for px, pw, py in ((-2.5, 4.0, 0), (2.9, 3.2, 0)): a.b((pw, .2, 2.5), (px, 2.4, 0), IR(.12), .03)                          # epoxy top: left + right ...
    for z, d in ((-.925, .65), (.925, .65)): a.b((1.8, .2, d), (.4, 2.4, z), IR(.12), .03)                                      # ... and the strips round the sink
    a.b((9.0, .3, .1), (0, TOPY + .15, 1.2), ST(.38)); a.b((.1, .22, 2.4), (-4.45, TOPY + .11, 0), ST(.38)) if False else None
    sx, sz = .4, 0.0                                                                                                           # the sink
    for e in (-1, 1):
        a.b((.1, .05, 1.3), (sx + e * .95, TOPY + .02, 0), SS(.5)); a.b((.04, .62, 1.2), (sx + e * .9, TOPY - .3, 0), SS(.34))
        a.b((1.9, .05, .1), (sx, TOPY + .02, e * .65), SS(.5)); a.b((1.8, .62, .04), (sx, TOPY - .3, e * .6), SS(.34))
    a.b((1.8, .04, 1.2), (sx, TOPY - .6, 0), SS(.3)); a.c(.14, .02, (sx, TOPY - .58, 0), DK(.04), 6)
    a.t([(sx, TOPY - .6, 0), (sx, 1.3, 0), (sx, .9, .5), (sx, .9, 1.1)], .08, ST(.4), 5)                                      # the drain trap into the back panel
    a.c(.14, .3, (sx, TOPY, .9), SS(.5), 6); a.t([(sx, TOPY + .3, .9), (sx, TOPY + .9, .9), (sx, TOPY + .98, .55), (sx, TOPY + .75, .28)], .07, SS(.55), 6)   # gooseneck
    cross_tap(a, sx - .75, TOPY, .88, SS(.5)); cross_tap(a, sx + .75, TOPY, .88, SS(.5))
    mx = -2.6                                                                                                                  # the microscope
    a.b((.9, .12, 1.1), (mx, TOPY + .06, 0), IR(.2), .03)
    a.t([(mx, TOPY + .1, .4), (mx, TOPY + .6, .42), (mx, TOPY + .85, .15), (mx, TOPY + .75, -.05)], .1, IR(.22), 5)
    a.t([(mx, TOPY + .72, .12), (mx, TOPY + .9, -.1)], .08, ST(.3), 5); a.c(.06, .38, (mx, TOPY + .3, -.05), ST(.6), 5); a.b((.7, .05, .6), (mx, TOPY + .26, .02), IR(.18)); a.c(.18, .1, (mx, TOPY + .12, .32), ST(.5), 6)
    cx = 3.3                                                                                                                   # the CRT, dead
    hx(a, [(cx + sx_ * w, TOPY + y, z) for sx_ in (-1, 1) for w, y, z in ((.62, .08, -.05), (.62, .9, -.05), (.34, .25, .95), (.34, .7, .95))], IR(.24))
    a.b((.86, .66, .04), (cx, TOPY + .5, -.07), DK(.04)); a.b((.5, .08, .6), (cx, TOPY + .05, .3), IR(.2)); a.c(.04, .05, (cx + .4, TOPY + .12, -.06), LED(.9), 4)
    for k, (x, z) in enumerate(((-1.5, .3), (-1.0, .55))):                                                                    # glassware
        P.add(at(lathe([(0, 0), (.34, 0), (.3, .12), (.09, .6), (.1, .8), (0, .8)], 8), (x, TOPY, z)), SHD(.5), True)
    a.b((1.1, .08, .5), (-3.9, TOPY + .04, -.7), IR(.2))
    for k in range(5): a.c(.07, .6, (-4.3 + k * .24, TOPY + .06, -.7), SHD(.46), 4)
    a.b((.72, .04, .95), (1.9, TOPY + .02, -.35), OK(.3), 0, (0, 14, 0)); a.b((.62, .02, .8), (1.9, TOPY + .055, -.33), LT(.7), 0, (0, 14, 0)); a.b((.3, .05, .08), (1.9 + .05, TOPY + .06, .1), ST(.6), 0, (0, 14, 0))   # clipboard
    for k in range(5): a.b((.8, .015, 1.05), (rng.uniform(.9, 2.7), TOPY + .01 + k * .004, rng.uniform(-.8, .4)), LT(.72 - k * .02), 0, (0, rng.uniform(0, 180), 0))
    a.c(.45, .9, (-1.2, .22, -.2), IR(.25), 8); a.c(.5, .06, (-1.2, 1.12, -.2), ST(.4), 8)                                    # waste bin
    a.b((.9, 1.0, .55), (1.5, .72, .3), IR(.2), .03); a.c(.12, .1, (1.5, 1.27, .3), HZ(.55), 5); a.b((.5, .1, .06), (1.5, 1.3, .3), IR(.22))   # carboy under the sink side
    stool(a, 1.7, -1.0, 12, rng)
    return P


# ======================================================================== 4 the gurney
def gurney():
    """a steel gurney: perforated deck pan in an angle frame, raised guard rail on the front side (the back one folded down),
    a folded grey sheet + loose straps, an H base with four casters, a push handle, and an IV stand beside it with its bag"""
    P = Prop(N_ + 'LabKitGurney'); a = At(P, 0, 0, 0); rng = random.Random(304); zc = -.3
    a.b((6.4, .08, 1.9), (0, 2.55, zc), ST(.38)); a.b((6.6, .2, .12), (0, 2.43, zc - .95), SS(.45), .02); a.b((6.6, .2, .12), (0, 2.43, zc + .95), SS(.45), .02)
    for e in (-1, 1): a.b((.12, .2, 2.0), (e * 3.3, 2.43, zc), SS(.45), .02)
    for x in (-2.4, -.8, .8, 2.4): a.b((.1, .14, 1.8), (x, 2.37, zc), IR(.22))
    for k in range(8):
        for q in range(3): a.b((.22, .02, .22), (-2.6 + k * .74, 2.6, zc - .5 + q * .5), DK(.1))                                 # the perforations
    for e in (-1, 1):                                                                                                          # the base: legs, X bracing, rails
        x = e * 2.5
        for z in (zc - .85, zc + .85): a.b((.12, 1.95, .12), (x, 1.45, z), ST(.42)); a.b((.14, .5, .14), (x, 2.1, z), IR(.22))
        a.b((.14, .12, 2.0), (x, .5, zc), ST(.42)); bar(a, (x, .6, zc - .85), (x, 2.3, zc + .85), .1, .08, ST(.46), (1, 0, 0)); bar(a, (x, .6, zc + .85), (x, 2.3, zc - .85), .1, .08, ST(.46), (1, 0, 0))
    for z in (zc - .85, zc + .85):
        a.b((5.8, .12, .14), (0, .5, z), ST(.42))
        for e in (-1, 1):
            x = e * 2.85; a.b((.14, .08, .3), (x, .47, z), IR(.22)); a.b((.12, .36, .16), (x, .3, z), IR(.2))
            a.c(.28, .14, (x, .28, z - .07), IR(.1), 8, (90, 0, 0)); a.c(.08, .16, (x, .28, z - .08), ST(.5), 5, (90, 0, 0))
    a.t([(3.3, 2.5, zc - .8), (3.62, 2.95, zc - .8), (3.62, 2.95, zc + .3), (3.3, 2.5, zc + .3)], .05, ST(.55), 5)             # push handle
    a.t([(-2.5, 2.52, zc - .98), (-2.5, 3.0, zc - .98), (2.5, 3.0, zc - .98), (2.5, 2.52, zc - .98)], .05, SS(.5), 5)          # the raised guard rail (front)
    a.b((5.0, .06, .06), (0, 2.75, zc - .98), SS(.46)); [a.b((.06, .45, .06), (x, 2.75, zc - .98), SS(.46)) for x in (-1.6, 0, 1.6)]
    a.t([(-2.2, 2.4, zc + .98), (-2.2, 2.1, zc + 1.12), (2.2, 2.1, zc + 1.12), (2.2, 2.4, zc + .98)], .05, SS(.5), 5)           # the back one, folded down
    a.b((3.4, .13, 1.7), (-1.2, 2.66, zc), LT(.34), .03); a.b((1.6, .1, 1.5), (2.3, 2.64, zc), LT(.46), .03)                    # a bare pad, the folded sheet at the foot
    for k, (w, dz, yw) in enumerate(((1.5, 1.5, 3), (1.3, 1.4, -5), (1.0, 1.3, 8))): a.b((w, .12, dz), (2.3 - k * .05, 2.77 + k * .1, zc), LT(.5 + k * .03), .04, (0, yw, 0))
    for x in (-.4, .5): a.b((.2, .04, 1.4), (x, 2.72, zc + .3), IR(.2), 0, (0, 0, 0)); a.b((.14, .06, .14), (x, 2.75, zc - .3), ST(.6))   # loose straps + buckles
    for x in (-.4, .5): a.t([(x, 2.7, zc + 1.0), (x + .05, 2.3, zc + 1.25), (x, 1.4, zc + 1.3)], .08, IR(.2), 4)               # ... one hanging off the side
    ix, iz = -2.2, .95                                                                                                         # the IV stand
    for k in range(5):
        t = k * math.tau / 5 + .3; a.b((.5, .06, .1), (ix + math.cos(t) * .22, .2, iz + math.sin(t) * .22), ST(.4), 0, (0, -math.degrees(t), 0)); a.c(.07, .1, (ix + math.cos(t) * .45, .05, iz + math.sin(t) * .45), IR(.15), 4)
    a.c(.1, .2, (ix, .1, iz), IR(.25), 6); a.c(.045, 4.4, (ix, .2, iz), SS(.5), 5); a.c(.09, .2, (ix, 2.2, iz), ST(.5), 5)
    a.b((.8, .06, .06), (ix, 4.6, iz), SS(.5)); [a.b((.05, .12, .05), (ix + e * .38, 4.52, iz), SS(.5)) for e in (-1, 1)]
    a.b((.34, .6, .09), (ix + .38, 4.1, iz), SHD(.5), .02); a.b((.36, .06, .1), (ix + .38, 4.43, iz), ST(.5)); a.t([(ix + .38, 3.8, iz), (ix + .38, 3.2, iz - .05), (ix + .6, 2.8, iz - .5), (ix + 1.3, 2.7, iz - 1.0)], .025, SHD(.46), 4)
    return P


# ======================================================================== 5 the lockers (wall prop)
def lockers():
    """four steel lockers on a plinth under a cap, back on the wall: the second one's door hangs wide open against its
    neighbour with a yellow hazmat suit still on its hook, the fourth stands ajar, the rest are shut and dented"""
    P = Prop(N_ + 'LabKitLockers'); a = At(P, 0, 0, 0); rng = random.Random(305); D = 1.15; H = 7.2
    a.b((8.0, 6.9, .06), (0, 3.75, -.03), IR(.2)); a.b((8.0, .3, D + .1), (0, .15, -(D + .1) / 2), IR(.2), .03); a.b((8.0, .3, D + .12), (0, H - .15, -(D + .12) / 2), ST(.3), .03)
    for k in range(5): a.b((.07, 6.6, D), (-4 + k * 2.0 - (.04 if k == 4 else 0) + (.04 if k == 0 else 0), 3.75, -D / 2), ST(.38))
    for k in range(4):
        cx = -3 + k * 2.0
        if k != 1: a.b((1.9, .05, D - .1), (cx, 5.3, -D / 2), ST(.34))                                                       # shelf
        for q in range(3): a.b((.08, .2, .12), (cx - .6 + q * .6, 6.3 if k != 1 else 6.8, -.12), ST(.5))                         # coat hooks
        a.b((1.7, .5, D - .2), (cx, .55, -D / 2), IR(.15)) if False else None
    def door(f, w, face_in=False):
        f.b((w, 6.5, .07), (-w / 2, 3.6, -.04), SS(.46), .02)
        for q in range(4): f.b((w * .62, .05, .03), (-w / 2, 6.35 - q * .17, -.09), IR(.08))                                    # vent slits
        for q in range(3): f.b((w * .62, .05, .03), (-w / 2, 1.0 + q * .17, -.09), IR(.08))
        for y in (2.3, 4.6): f.b((w - .3, .1, .04), (-w / 2, y, -.1), SS(.38))                                                  # stiffener ribs
        f.b((.1, .6, .14), (-w + .35, 3.5, -.16), ST(.62)); f.b((.3, .5, .03), (-w + .35, 3.5, -.1), LT(.6)); f.b((.9, .3, .03), (-w / 2, 5.9, -.1), LT(.74))
        f.b((.03, 6.4, .12), (-.04, 3.6, -.06), ST(.3)); [f.b((.09, .35, .1), (-.05, y, -.06), ST(.42)) for y in (1.0, 3.6, 6.2)]  # the hinge side
    for k in (0, 2, 3):
        cx = -3 + k * 2.0
        if k == 3:                                                                                                             # ajar, hanging off its lower hinge
            f = Tl(P, (cx + .95, 0, -D), (0, 14, 0)); door(f, 1.9)
            f.b((1.7, .06, .5), (-.95, 3.2, .26), IR(.2), 0, (0, 0, 0)) if False else None
        else:
            f = At(P, cx + .95, 0, -D, 0); door(f, 1.9)
            if k == 0: f.b((.7, .8, .05), (-.8, 3.9, -.12), SS(.34), .02, (0, 0, 8)); f.b((.7, .8, .03), (-.8, 3.9, -.14), SS(.5), 0, (0, 0, 8))   # a dent
    f = Tl(P, (-1 + .95, 0, -D), (0, -158, 0)); door(f, 1.9)                                                                  # the open one: its inside faces us now
    f.b((1.5, 3.0, .03), (-.95, 4.4, .09), LT(.5)); f.b((1.6, .1, .06), (-.95, 5.5, .08), ST(.4))
    cx = -1                                                                                                                   # the hazmat suit on its hook
    a.b((.3, .1, .3), (cx, 6.8, -.2), ST(.5)); a.t([(cx, 6.8, -.2), (cx, 6.55, -.3)], .03, ST(.5), 4)
    a.add(at(sphere(.3, 8, 5), (cx, 6.3, -.4)), HZ(.82), True); a.b((.34, .2, .05), (cx, 6.3, -.7), DK(.06))
    hx(a, [(cx + e * w, y, -.4 + e2 * d) for e in (-1, 1) for e2 in (-1, 1) for y, w, d in ((6.05, .5, .25), (4.5, .38, .22))], HZ(.8))
    a.c(.14, .2, (cx - .12, 5.55, -.72), DK(.1), 6, (90, 0, 0)); a.b((.22, .3, .03), (cx + .15, 5.6, -.7), LT(.7))
    for e in (-1, 1):
        a.t([(cx + e * .55, 5.95, -.4), (cx + e * .66, 5.0, -.36), (cx + e * .62, 4.3, -.3)], .13, HZ(.78), 5)
        a.t([(cx + e * .2, 4.5, -.4), (cx + e * .22, 2.8, -.42), (cx + e * .22, 1.1, -.4)], .17, HZ(.8), 5); a.b((.32, .22, .55), (cx + e * .22, .43, -.5), IR(.2), .03)
    return P


# ======================================================================== 6 + 7 the canteen table
def tray(a, x, y, z, yaw, rng, spill=False):
    """a moulded grey tray: base, a lip all round, two dividers, a bowl of grey mush, a spoon, a paper cup"""
    t = At(a.P, x, y, z, yaw); t.b((1.6, .06, 1.15), (0, .03, 0), IR(.2), .02)
    for e in (-1, 1): t.b((1.6, .12, .06), (0, .1, e * .55), IR(.26)); t.b((.06, .12, 1.15), (e * .77, .1, 0), IR(.26))
    t.b((.05, .08, .95), (.1, .08, 0), IR(.24)); t.b((.7, .08, .05), (-.45, .08, .1), IR(.24))
    t.add(at(lathe([(0, 0), (.3, 0), (.38, .16), (.32, .2), (0, .2)], 8), (-.45, .06, -.22)), LT(.6), True)
    t.add(at(lathe([(0, .17), (.31, .17), (.3, .22), (0, .27)], 8), (-.45, .06, -.22)), PT(.17), True)
    t.b((.55, .03, .09), (.45, .08, -.3), ST(.55), 0, (0, 20, 0)); t.add(at(lathe([(0, 0), (.17, 0), (.14, .34), (0, .34)], 7), (.45, .06, .25)), LT(.78), True)


def bench_arm(a, s, whole):
    """the bolted bench arm off a trestle leg: whole, or snapped off short with a torn end"""
    for x in (-3.3, 3.3):
        if whole: a.b((.2, .18, 2.1), (x, 1.55, s * 2.15), ST(.4)); a.b((.2, 1.5, .2), (x, .85, s * 3.1), ST(.4)); a.b((.46, .08, .46), (x, .04, s * 3.1), IR(.22))
        else:
            a.b((.2, .18, .3), (x, 1.55, s * 1.3), ST(.4)); hx(a, [(x + e, 1.46 + y, s * (1.45 + d)) for e in (-.1, .1) for y, d in ((0, 0), (.18, 0), (0, .08), (.18, -.05))], ST(.44))


def canteen(a, benches=(-1, 1), items=True):
    """a canteen table 8 x 3 on two trestles, a bench bolted on each side (benches = which are still there): laminate top in
    a steel edge band, channel frame under it, trestle legs with foot plates + a stretcher, slatted benches"""
    a.b((7.8, .14, 2.9), (0, 2.72, 0), LT(.42), .04)
    for s in (-1, 1): a.b((8.0, .22, .1), (0, 2.7, s * 1.5), ST(.4)); a.b((.1, .22, 3.0), (s * 3.95, 2.7, 0), ST(.4))
    for z in (-1.0, 1.0): a.b((7.4, .2, .12), (0, 2.5, z), IR(.24))
    for x in (-3.3, 0, 3.3): a.b((.12, .18, 2.0), (x, 2.5, 0), IR(.24))
    for x in (-3.3, 3.3):
        for z in (-1.15, 1.15): a.b((.22, 2.45, .22), (x, 1.3, z), ST(.38)); a.b((.5, .1, .5), (x, .05, z), IR(.22)); nut(a, (x + .2, .12, z), ST(.55), .12)
        a.b((.14, .14, 2.3), (x, .9, 0), ST(.42))
    for s in (-1, 1):
        bench_arm(a, s, s in benches)
        if s in benches:
            for z in (2.85, 3.35): a.b((7.4, .14, .46), (0, 1.7, s * z), ST(.36) if z > 3 else ST(.42), .02)
            a.b((7.4, .12, .08), (0, 1.58, s * 3.1), IR(.22))
    if items:
        tray(a, -1.8, 2.79, -.55, 6, random.Random(601)); tray(a, 1.4, 2.79, .6, -170, random.Random(602))
        for x, z in ((.2, -.9), (.45, -.75)): a.add(at(lathe([(0, 0), (.14, 0), (.19, .36), (0, .36)], 7), (x, 2.79, z)), LT(.8), True)
        a.add(at(lathe([(0, 0), (.14, 0), (.19, .36), (0, .36)], 7), (2.9, 2.93, -.3), (0, 0, 80)), LT(.76), True)


def cafe_table():
    P = Prop(N_ + 'LabKitCafeTable'); a = At(P, 0, 0, 0); canteen(a)
    return P


def cafe_table_tipped():
    """the canteen overturned on its long edge, top facing the room, one bench torn off and lying askew behind it, the
    spilled tray on the floor with its mush, a cup rolled away, a dent in the top"""
    P = Prop(N_ + 'LabKitCafeTableTipped'); rng = random.Random(603)
    t = Tl(P, (0, 1.5, 0), (-90, 0, 0)); canteen(t, benches=(1,), items=False)
    t.b((.9, .05, .8), (1.4, 2.82, .2), LT(.3), 0, (0, 0, 0))                                                                # a dent in the top
    a = At(P, 0, 0, 0)
    tray(a, -1.7, .0, -3.6, 18, rng)                                                                                         # the tray, on the floor
    for x, w, z in ((-2.4, .3, .1), (.3, .22, -.5), (2.2, .34, .3)): t.b((w, .012, 1.3), (x, 2.806, z), PT(.14))             # food run down the top
    hx(a, [(-3.4 + math.cos(q) * r, y, -3.9 + math.sin(q) * r * .7) for q, r in ((0, 1.0), (1.3, .9), (2.6, 1.3), (3.9, .8), (5.2, 1.1)) for y in (0, .05)], PT(.17))      # the mush
    hx(a, [(-.4 + math.cos(q) * r, y, -4.0 + math.sin(q) * r * .7) for q, r in ((0, .5), (2, .6), (4, .4)) for y in (0, .04)], PT(.12))
    for x, z, yw in ((.9, -3.6, 0), (2.8, -3.2, 40)): a.add(at(lathe([(0, 0), (.14, 0), (.19, .36), (0, .36)], 7), (x, .19, z), (0, yw, 90)), LT(.8), True)   # cups rolled
    b = Tl(P, (0, .15, 3.0), (0, 8, -5)); b.b((7.4, .14, .46), (0, 1.7, 0), ST(.42), .02); b.b((7.4, .14, .46), (0, 1.7, .5), ST(.36), .02)   # the torn bench, seat up, one end down
    for x in (-3.3, 3.3):
        b.b((.2, 1.5, .2), (x, .85, .25), ST(.4)); b.b((.46, .08, .46), (x, .04, .25), IR(.22)); b.b((.2, .18, .6), (x, 1.55, -.1), ST(.4))
    return P


# ======================================================================== 8 the serving counter
def counter():
    """a canteen serving counter 12 x 3: steel front in four riveted panels, a tray slide rail on the customer side, a steel
    top with four bain-marie wells (lid on, ladled, dry, lid half off), and the sneeze-guard FRAME above (no glass)"""
    P = Prop(N_ + 'LabKitCounter'); a = At(P, 0, 0, 0); rng = random.Random(801); ZF = -.9; TY = 3.2
    a.b((12.0, 2.55, 2.3), (0, 1.5, .25), ST(.34), .03); a.b((12.0, .3, .3), (0, .15, ZF + .1), IR(.2)); a.b((12.0, .3, 2.2), (0, .15, .4), IR(.18))
    for k, st in enumerate(('ok', 'holes', 'ok', 'dent')): module(a, -4.5 + k * 3.0, 1.5, 2.8, 2.0, SS, rng, d=-ZF, st=st)
    a.b((.06, 2.5, 2.3), (-6.03, 1.5, .25), ST(.3)); a.b((.06, 2.5, 2.3), (6.03, 1.5, .25), ST(.3))
    for z in (ZF - .45, ZF - .2):                                                                                              # tray slide rails + arms
        a.t([(-5.9, 2.62, z), (5.9, 2.62, z)], .05, SS(.52), 5)
    for x in (-5.5, -2.8, -.1, 2.6, 5.3): a.b((.1, .1, .62), (x, 2.55, ZF - .3), ST(.42)); a.b((.1, .22, .1), (x, 2.45, ZF - .56), ST(.4))
    a.b((12.0, .2, .45), (0, TY - .1, ZF + .225), SS(.46), .02); a.b((12.0, .2, .55), (0, TY - .1, 1.225), SS(.46), .02); a.b((12.0, .06, .06), (0, TY + .01, ZF + .03), SS(.55))
    xs = (-4.5, -1.5, 1.5, 4.5)
    for k, x in enumerate(xs):
        a.b((.5, .2, 1.4), (x + 1.5 if k < 3 else 5.875, TY - .1, .25), SS(.44), .02) if k < 3 else a.b((.25, .2, 1.4), (5.875, TY - .1, .25), SS(.44))
        for e in (-1, 1): a.b((.04, .7, 1.4), (x + e * 1.27, TY - .35, .25), SS(.3)); a.b((2.5, .7, .04), (x, TY - .35, .25 + e * .68), SS(.3))
        a.b((2.5, .04, 1.4), (x, TY - .72, .25), SS(.26)); a.b((2.54, .05, .08), (x, TY - .02, ZF + .55), SS(.55)) if False else None
    a.b((.25, .2, 1.4), (-5.875, TY - .1, .25), SS(.44))
    a.b((2.48, .09, 1.36), (xs[0], TY + .04, .25), SS(.4), .02); a.b((.9, .06, .1), (xs[0], TY + .14, .25), ST(.6)); [a.b((.1, .1, .1), (xs[0] + e * 1.1, TY + .05, .96), ST(.56)) for e in (-1, 1)]   # 1: lid on
    for k in (1, 3):                                                                                                           # 2 + 4: mush in the pan
        x = xs[k]; hx(a, [(x + e * 1.15, y, .25 + e2 * .62) for e in (-1, 1) for e2 in (-1, 1) for y in (TY - .66, TY - .38 + (0 if k == 1 else .05))], PT(.18 if k == 1 else .14))
    a.t([(xs[1] + .6, TY + .9, .0), (xs[1] + .5, TY + .15, .1), (xs[1] + .3, TY - .3, .2)], .04, ST(.6), 4); a.add(at(lathe([(0, 0), (.2, 0), (.22, .1), (0, .14)], 6), (xs[1] + .6, TY + .78, -.02), (0, 0, 20)), ST(.55), True)   # the ladle
    a.b((2.4, .09, 1.3), (xs[3] + .5, TY + .08, .25), SS(.38), .02, (0, 0, -9)); a.b((.1, .06, .9), (xs[3] - .3, TY + .15, .1), ST(.58))                    # 4: lid half off
    for e in (-1, 1): a.c(.07, .1, (xs[3] + e * 1.2, TY - .02, 1.0), ST(.5), 5)
    a.b((2.4, .05, 1.3), (xs[2], TY - .55, .25), DK(.05))                                                                      # 3: dry, black residue
    for q in range(4): a.b((.3, .04, .3), (xs[2] + rng.uniform(-.8, .8), TY - .68, .25 + rng.uniform(-.4, .4)), PT(.12), 0, (0, rng.uniform(0, 90), 0))
    zp = -.45                                                                                                                  # sneeze-guard frame: posts, a slanting top frame, cross ties
    for x in (-5.9, -2.0, 2.0, 5.9):
        a.b((.14, 2.3, .14), (x, TY + 1.15, zp), ST(.46)); a.b((.34, .08, .34), (x, TY + .04, zp), IR(.22)); nut(a, (x, TY + .1, zp - .18), ST(.55), .1)
        bar(a, (x, TY + 2.3, zp), (x, 5.95, .95), .16, .09, ST(.42), (1, 0, 0)); a.b((.18, .18, .18), (x, 5.95, .95), IR(.24))
    a.b((12.0, .1, .1), (0, TY + 2.3, zp), ST(.44)); a.b((12.0, .1, .1), (0, 5.95, .95), ST(.44)); a.b((11.8, .06, .06), (0, TY + .5, zp), ST(.5))
    for x in (-4.0, 0, 4.0): bar(a, (x, TY + 2.3, zp), (x, 5.95, .95), .07, .06, ST(.5), (1, 0, 0))
    for x in (-3.5, 3.5): a.b((1.2, .3, .5), (x, 5.78, .6), IR(.22), .04); a.b((1.0, .04, .4), (x, 5.6, .6), DK(.1))                # heat-lamp housings (dead)
    for k in range(3): a.b((1.5, .04, 1.1), (-4.6 + k * .06, 1.05 + k * .05, .55), IR(.2), 0, (0, 5 * k, 0))                      # trays under the counter, staff side
    return P


# ======================================================================== 9 the vending machine (wall prop)
def vending():
    """a vending machine on the wall: shell + header light box (lit = its own pale colour group), a product window with five
    coil rows (one empty), a selector column (lit display, keypad, coin slot, return), a delivery bay with its flap, a kick
    skirt with a dent"""
    P = Prop(N_ + 'LabKitVending'); a = At(P, 0, 0, 0); rng = random.Random(901); ZF = -2.65
    a.b((.14, 7.6, 3.0), (-1.93, 4.1, -1.5), ST(.3), .02); a.b((.14, 7.6, 3.0), (1.93, 4.1, -1.5), ST(.3), .02)
    for x0, x1, y0, y1 in ((-1.86, 1.86, 6.75, 7.6), (-1.86, 1.86, .6, 2.35), (.6, 1.86, 2.35, 6.75), (-1.86, -1.9, 2.35, 6.75)): a.b((x1 - x0, y1 - y0, .1), ((x0 + x1) / 2, (y0 + y1) / 2, ZF + .0), ST(.26), .02)   # the fascia round the window
    a.b((4.0, .35, 3.0), (0, 7.8, -1.5), ST(.3), .03); a.b((3.8, .6, 2.8), (0, .3, -1.5), IR(.18), .02); a.b((3.8, 7.2, .08), (0, 4.1, -.04), DK(.08))
    a.b((3.7, .22, 2.9), (0, 7.62, -1.5), ST(.3))
    for k in range(5): a.b((.05, 7.0, .1), (-1.5 + k * .75, 4.1, -.5), IR(.12)) if False else None
    a.b((3.7, 1.0, .22), (0, 7.1, ZF + .05), IR(.22), .03); a.b((3.3, .72, .06), (0, 7.1, ZF - .08), SCR(.82)); a.b((3.4, .06, .08), (0, 6.7, ZF - .1), ST(.4))   # the header light box (lit)
    for e in (-1, 1): a.b((.12, .8, .1), (e * 1.7, 7.1, ZF - .1), ST(.4))
    a.b((2.5, 4.5, .22), (-.65, 4.5, ZF + .05), IR(.2), .03)                                                                    # the product window: frame, inside dark
    a.b((2.2, 4.1, .05), (-.65, 4.5, -.8), DK(.05))
    a.b((2.5, .14, .1), (-.65, 6.8, ZF - .06), ST(.4)); a.b((2.5, .14, .1), (-.65, 2.2, ZF - .06), ST(.4)); a.b((.14, 4.6, .1), (-1.9, 4.5, ZF - .06), ST(.4)); a.b((.14, 4.6, .1), (.6, 4.5, ZF - .06), ST(.4))
    cols = (LT(.7), HZ(.62), ST(.55), LT(.5), HZ(.78), IR(.3))
    for r, y in enumerate((6.35, 5.55, 4.75, 3.95, 3.15)):
        a.b((2.2, .06, 1.7), (-.65, y - .14, -1.75), ST(.3))
        for c, x in enumerate((-1.4, -.65, .1)):
            a.t([(x, y - .05, ZF + .3), (x, y - .05, -1.0)], .03, ST(.6), 4); a.b((.06, .14, .06), (x - .1, y - .02, ZF + .5), ST(.5))
            if r != 3: a.b((.5, .66, .4), (x, y + .2, ZF + .6 + (c % 2) * .15), cols[(r * 3 + c) % 6], .03, (0, (r + c) * 7 % 20 - 8, 0))
    a.b((1.2, 6.2, .18), (1.3, 4.0, ZF + .05), IR(.2), .03)                                                                    # selector column
    a.b((.8, .4, .06), (1.3, 6.3, ZF - .08), SCR(.9)); a.b((.9, .5, .05), (1.3, 6.3, ZF - .05), IR(.12))
    for q in range(12): a.b((.2, .15, .08), (1.0 + (q % 3) * .3, 5.7 - (q // 3) * .24, ZF - .1), ST(.52 + (q % 5) * .02))
    a.b((.34, .7, .08), (1.3, 4.55, ZF - .1), IR(.12)); a.b((.04, .42, .06), (1.3, 4.6, ZF - .15), DK(.02)); a.c(.1, .06, (1.0, 4.0, ZF - .08), ST(.58), 6, FWD)
    module(a, 1.3, 3.2, 1.0, 1.5, SS, rng, d=-ZF + .0, st='dent')
    a.b((3.0, 1.9, .5), (-.2, 1.65 + .0, ZF + .15), DK(.04)); a.b((2.8, .12, .12), (-.2, 2.6, ZF - .12), IR(.2)); a.b((2.7, 1.4, .06), (-.2, 1.7, ZF - .12), ST(.28), 0, (-12, 0, 0)); a.b((.9, .1, .12), (-.2, 2.2, ZF - .35), ST(.6))   # delivery bay + its flap
    a.b((3.8, .5, .12), (0, .3, ZF + .05), IR(.14)); nut(a, (-1.7, 1.0, ZF - .02), ST(.5), .14); nut(a, (1.7, 1.0, ZF - .02), ST(.5), .14)
    a.b((3.6, .05, .5), (0, 7.28, ZF - .05), HZ(.55)) if False else None
    for y in (1.0, 6.9): bolts(a, [(-1.88 + e * 3.76, y, ZF + .0) for e in (0, 1)], ST(.5), .06, .05)
    return P


# ======================================================================== 10 the server rack
# v2 (lead review 2026-12-18, perf): 2524 -> ~600 tris (116 placed: the biggest triangle cost of the map). Four colour groups
# by role so the export never merges a pale group into the body (it rendered near-white lavender): near-black body, dark-grey
# units + cables, steel-mid door frame + slats + top (lessons: repeated slats read as one board unless steel-mid with
# visible gaps and a frame round them), the LED group. BuildLab.finish() sets the true colours by that order (RACK_ROLES).
RK_BODY, RK_UNIT, RK_FRAME = (lambda: IR(.08)), (lambda: IR(.6)), (lambda: ST(.62))


def rack_cabinet(a, P):
    """the cabinet: plinth, one closed body (sides, top, back), louvre panels on the sides, top cap + grommet, the units
    behind the door as five blocks with a switch port strip, an LED column down each mounting rail, the back's PDU strips"""
    a.b((2.5, .3, 3.8), (0, .15, 0), RK_UNIT())                                                                  # plinth
    a.b((2.42, 8.15, 3.35), (0, 4.37, .1), RK_BODY())                                                             # body z -1.575..1.775
    for x in (-1.235, 1.235):
        for y in (2.3, 6.4): a.b((.05, 3.2, 2.7), (x, y, .1), RK_UNIT())                                         # louvre panels (a step lighter)
    a.b((2.56, .14, 3.9), (0, 8.52, 0), RK_FRAME())                                                              # top cap
    a.b((1.3, .06, .9), (.1, 8.62, .2), RK_UNIT())                                                               # brush grommet
    for y, h in ((1.35, 1.3), (2.75, 1.0), (4.2, 1.5), (5.85, 1.3), (7.35, 1.1)):                                # the units: five blocks, gaps between
        a.b((2.1, h, .12), (0, y, -1.62), RK_UNIT())
    a.b((1.6, .16, .05), (-.1, 3.35, -1.7), LED(.95))                                                             # the switch port row (lit)
    for x, segs in ((-1.04, ((.9, 2.4), (2.9, 4.6), (5.3, 7.9))), (1.04, ((.8, 1.9), (2.6, 5.4), (6.0, 7.2), (7.6, 8.0)))):
        for y0, y1 in segs: a.b((.07, y1 - y0, .05), (x, (y0 + y1) / 2, -1.71), LED(.97))                          # LED columns (a few dead stretches)
    for x in (-.75, .75): a.b((.24, 6.2, .14), (x, 4.6, 1.84), RK_UNIT())                                         # PDU strips on the back
    a.t([(-.75, 2.0, 1.92), (-.35, 1.4, 2.05), (.35, 1.6, 2.05), (.75, 2.4, 1.92)], .07, RK_UNIT(), 4)            # a patch loop
    for k, (x, z) in enumerate(((-.35, .0), (.45, .35))):                                                         # two cable bundles out of the top, down the back
        a.t([(x, 8.6, z), (x, 9.05, z + .4), (x + .1 * (k * 2 - 1), 8.9, 1.6), (x + .15 * (k * 2 - 1), 7.4 - k, 2.0)], .16, RK_UNIT(), 5)


def rack_door(d):
    """the perforated front door in its own frame (d = the door's frame: hinge stile at local x 0, door spans -x): stiles,
    three rails, eight steel-mid slats with clear gaps, the handle, two hinge knuckles"""
    for x in (-.08, -2.32): d.b((.16, 8.1, .1), (x, 4.4, 0), RK_FRAME())
    for y in (.45, 4.4, 8.3): d.b((2.4, .16, .1), (-1.2, y, 0), RK_FRAME())
    for y in [.95 + k * .78 for k in range(4)] + [4.9 + k * .78 for k in range(4)]: d.b((2.08, .07, .06), (-1.2, y, -.01), RK_FRAME())
    d.b((.1, .5, .14), (-2.15, 4.4, -.09), RK_UNIT())                                                             # the handle
    for y in (1.6, 7.2): d.b((.16, .5, .16), (.04, y, .02), RK_UNIT())                                            # hinge knuckles on the hinge stile


def rack():
    """a 19-inch rack, 2.5 wide, 9 tall: plinth, a near-black cabinet with louvred sides, the units behind a perforated
    steel-mid door, an LED column down each mounting rail (the cyan-green group), cable bundles over the top, PDU strips +
    a patch loop on the back"""
    P = Prop(N_ + 'LabKitRack'); a = At(P, 0, 0, 0)
    rack_cabinet(a, P); rack_door(At(P, 1.2, 0, -1.85))
    return P


def rack_open():
    """the same rack with its door swung open ~110 deg on the +x hinge, a unit pulled half out on its rails, a cable loom
    spilled from it to the floor (rows at two rotations + a few open ones: no copy-paste rows, R1.6)"""
    P = Prop(N_ + 'LabKitRackOpen'); a = At(P, 0, 0, 0)
    rack_cabinet(a, P); rack_door(At(P, 1.2, 0, -1.85, -112))
    a.b((2.0, .5, 1.6), (0, 4.6, -2.25), RK_UNIT()); a.b((2.02, .06, .06), (0, 4.88, -3.0), LED(.95))           # the unit out on its rails
    for x in (-.6, .3):
        a.t([(x, 4.5, -3.0), (x + .2, 3.2, -3.3), (x + .5, .8, -3.4), (x + .9, .08, -2.9), (x + 1.6, .08, -2.2)], .09, RK_UNIT(), 4)
    return P


# ======================================================================== 11 the control console
def console():
    """a control desk 6 wide: two drawer pedestals under a sloped panel, a keyboard + switch banks + buttons + a gauge, three
    angled screens on a gantry facing the operator (their faces are the screen colour group), cables to the floor, an office
    chair half pulled under it"""
    P = Prop(N_ + 'LabKitConsole'); a = At(P, 0, 0, 0); rng = random.Random(1101); SL = .38
    def yz(z): return 2.5 + (z + .6) * SL
    for s in (-1, 1):
        x0, x1 = (1.7, 3.0) if s > 0 else (-3.0, -1.7)
        hx(a, [(x, y, z) for x in (x0, x1) for z, y in ((-.5, .22), (-.5, 2.45), (1.5, yz(1.5) - .1), (1.5, .22))], ST(.34)); a.b((1.4, .22, 2.1), ((x0 + x1) / 2, .11, .5), IR(.18))
        module(a, (x0 + x1) / 2, 1.3, 1.1, 1.9, SS, rng, d=.5, st='ok' if s > 0 else 'holes')
        a.b((.8, .1, .1), ((x0 + x1) / 2, 2.0, -.68), ST(.6), .02)
    hx(a, [(x, y, z) for x in (-3.0, 3.0) for z, y in ((-.6, 2.5), (-.6, 2.36), (1.5, yz(1.5) - .14), (1.5, yz(1.5)))], ST(.3))      # the sloped panel
    a.b((4.0, 1.9, .08), (0, 1.3, 1.2), ST(.3)); a.b((3.4, .12, 1.4), (0, .5, .7), IR(.2)); a.b((3.4, .1, .1), (0, 2.1, -.05), ST(.36))
    a.b((6.0, .1, .12), (0, 2.45, -.62), IR(.2))
    kb = At(P, 0, yz(-.15) + .08, -.15, 0); kb.add(at(box((1.7, .09, .6), .02), (0, 0, 0), (-21, 0, 0)), IR(.22))
    for r in range(3):
        for c in range(8): kb.add(at(box((.16, .05, .16)), (-.65 + c * .19, .07 + r * .07, -.2 + r * .22 - .02 * 0), (-21, 0, 0)), ST(.5 + ((r + c) % 3) * .03))
    cx = 1.0                                                                                                                  # switch bank + buttons on the slope
    for k in range(8):
        x = -2.3 + k * .38 + (.0 if k < 4 else .5)
        sw = At(P, x, yz(.85) + .04, .85, 0); sw.add(at(box((.22, .06, .3), 0), (0, 0, 0), (-21, 0, 0)), IR(.2)); sw.add(at(box((.06, .3, .06)), (0, .14, 0), (-21 + (25 if k % 3 else -25), 0, 0)), ST(.62))
    for k in range(5):
        x = 1.3 + k * .3; b_ = At(P, x, yz(.5) + .03, .5, 0); b_.add(at(cyl(.1, .07, 5), (0, 0, 0), (-21, 0, 0)), (LED(.95) if k == 1 else HZ(.6) if k == 3 else ST(.5)))
    dial(At(P, -2.4, yz(-.1) + .1, -.1, 0), 0, 0, 0, .3, rng, ST(.5)) if False else None
    a.c(.5, .02, (-.2, 2.52, -.3), DK(.1), 8) if False else None
    for x in (-2.95, 2.95):                                                                                                    # the gantry
        a.b((.14, 1.7, .14), (x, 3.3 + .85 - .4, 1.4), IR(.22)); a.b((.34, .08, .34), (x, 3.3 - .3, 1.4), IR(.2))
    a.b((6.0, .14, .14), (0, 3.9, 1.35), IR(.22))
    for k, x in enumerate((-2.0, 0.0, 2.0)):
        yaw = (14, 0, -14)[k]; sc = Tl(P, (x, 4.55, .95), (-10, yaw, 0))
        sc.b((1.9, 1.35, .38), (0, 0, 0), IR(.2), .04); sc.b((1.55, 1.05, .05), (0, 0, -.2), SCR(.8 if k != 2 else .5)); sc.b((.2, .3, .32), (0, 0, .33), IR(.2))
        sc.b((1.9, .12, .12), (0, -.7, -.22), ST(.4)); sc.c(.03, .04, (.8, -.66, -.2), LED(.97), 4, FWD)
        a.b((.16, .5, .5), (x, 4.1, 1.2), IR(.2)); a.b((.22, .08, .22), (x, 3.9, 1.35), ST(.5))
    a.t([(-1.5, 3.6, 1.45), (-1.7, 3.0, 1.6), (-1.6, 1.0, 1.65), (-1.2, .06, 1.5)], .07, IR(.2), 4); a.t([(1.2, 3.6, 1.45), (1.0, 2.6, 1.6), (1.4, .06, 1.6)], .07, WIRE[2](), 4)
    ch = At(P, .6, 0, -.95, 25)                                                                                                # the chair, half under the desk edge
    for k in range(5):
        t = k * math.tau / 5 + .3; ch.b((.55, .06, .1), (math.cos(t) * .28, .22, math.sin(t) * .28), IR(.2), 0, (0, -math.degrees(t), 0)); ch.c(.07, .08, (math.cos(t) * .55, .06, math.sin(t) * .55), DK(.08), 4)
    ch.c(.08, 1.0, (0, .24, 0), ST(.5), 5); ch.b((.95, .22, .9), (0, 1.35, 0), DK(.14), .05); ch.b((.9, 1.0, .16), (0, 2.0, .5), DK(.16), .05, (-8, 0, 0)); ch.b((.3, .12, .2), (0, 1.12, 0), IR(.2))
    for e in (-1, 1): ch.t([(e * .5, 1.45, .0), (e * .55, 1.9, .1)], .04, IR(.2), 4)
    return P


# ======================================================================== 12 crates + drums
def drum_(P, x, z, sh, tipped=False):
    """a 55-gallon drum, light (10 sides): chimes, one rolling hoop, two bungs; tipped = on its side (lab_z1's drum() costs 2x)"""
    prof = [(0, 0), (.95, 0), (1.0, .1), (.97, .2), (.97, 1.4), (1.03, 1.5), (.97, 1.6), (.97, 2.8), (1.0, 2.9), (.95, 3.0), (0, 3.0)]
    bm = at(lathe(prof, 10), (0, 0, 0), (0, 0, 90) if tipped else (0, 0, 0)); at(bm, (x + (1.5 if tipped else 0), 1.0 if tipped else 0, z)); P.add(bm, sh, True)
    if not tipped:
        for e in ((.5, .2), (-.45, -.3)): At(P, x, 0, z).c(.12, .08, (e[0], 3.03, e[1]), ST(.45), 6)
    else:
        At(P, x, 0, z).c(.12, .08, (-.1, 1.5, .55), ST(.45), 6, (90, 0, 0))


def crates():
    """three shipping crates (two on the floor, one stacked and its lid slid off) and three drums, one on its side"""
    P = Prop(N_ + 'LabKitCrates'); rng = random.Random(1201)
    crate(P, -1.8, 1.3, 5, rng, 0.0, 3.6); crate(P, 2.0, 1.0, -8, rng, 0.0, 3.2); crate(P, -1.7, 1.2, 18, rng, 3.6, 3.0, lid=True)
    drum_(P, -3.0, -2.8, HZ(.5)); drum_(P, 2.9, -2.4, HZ(.46)); drum_(P, -.3, -3.0, IR(.3), True)
    return P


# ======================================================================== 13 + 14 floor debris
def tile_(P, x, z, yaw, tilt, sz, rng, sh, cut=True, y=0.0, pitch=0.0):
    """a fallen ceiling tile: a square slab with a corner broken off, bedded down onto whatever is already on the floor"""
    s = sz / 2; pts = [(-s, -s), (s, -s), (s, s * .15 if cut else s), (s * .3 if cut else s, s), (-s, s)]
    bm = hull([V(px, h, pz) for px, pz in pts for h in (.0, .09)]); at(bm, (x, .5, z), (pitch, yaw, tilt)); P.add(settle(P, bm, .03, 0.0), sh)


def debris_a():
    """ceiling debris: three fallen tiles on each other, the broken T-bar grid, a light fitting off its hook with its cable
    coiled on the floor, a dented duct piece, glass tube fragments, papers, plaster grit (everything bedded onto what lies
    under it, < 1.2 tall, inside 6 x 6)"""
    P = Prop(N_ + 'LabKitDebrisA'); a = At(P, 0, 0, 0); rng = random.Random(1301)
    for k in range(10):                                                                                                        # plaster grit first: the bed
        t, d = rng.uniform(0, math.tau), math.sqrt(rng.random()) * 2.5; chunk(P, math.cos(t) * d, math.sin(t) * d, rng.uniform(.12, .3), rng, pc(rng.uniform(.5, .66), k), .55, 0.0)
    tile_(P, -.6, .4, 14, 0, 2.4, rng, LT(.4)); tile_(P, .9, -.5, -22, 3, 2.2, rng, LT(.46)); tile_(P, -.2, -.3, 48, -5, 2.0, rng, LT(.36), pitch=4); tile_(P, -1.9, -1.7, 70, 0, 1.3, rng, LT(.42), cut=False)
    for k, (x, z, yw, L) in enumerate(((-2.2, -1.2, 20, 2.6), (2.0, 1.4, -35, 2.2), (1.4, -2.2, 80, 1.8), (-1.0, 2.2, 8, 1.6))):
        bm = at(box((L, .1, .16)), (x, .5, z), (0, yw, 0)); P.add(settle(P, bm, .02, 0.0), ST(.42))                              # T-bar
        bm = at(box((.16, .1, L * .5)), (x + math.cos(math.radians(yw)) * L * .3, .5, z - math.sin(math.radians(yw)) * L * .3 + .3), (0, yw + 90, 0)); P.add(settle(P, bm, .02, 0.0), ST(.4))
    bm = at(hull([V(sx * 1.0, y, sz * .32) for sx in (-1, 1) for y in (0, .62) for sz in (-1, 1)] + [V(1.1, .3, .2), V(-1.1, .15, -.2)]), (-1.8, .5, 1.3), (0, 30, 6)); P.add(settle(P, bm, .02, 0.0), ST(.36))   # the duct piece
    lt = Tl(P, (1.0, .4, 1.4), (0, 25, 4)); lt.b((.55, .2, 2.8), (0, .1, 0), ST(.34), .03); lt.b((.45, .04, 2.6), (0, .22, 0), SHD(.54)); lt.b((.62, .08, .12), (0, .1, 1.35), IR(.22))
    for q in (-.1, .1): lt.c(.05, 2.4, (q, .26, -1.2), LT(.82), 5, (90, 0, 0))
    a.t([(1.6, .06, 2.4), (2.4, .06, 2.0), (2.7, .06, 1.0), (2.0, .07, .3), (1.3, .07, .2)], .05, IR(.14), 4)
    a.t([(-2.0 + .5 * math.cos(q * .6), .07 + .05 * (q // 12), -2.3 + .5 * math.sin(q * .6)) for q in range(16)], .045, WIRE[1](), 4)   # a loose coil
    for k in range(5):
        bm = at(cyl(.04, rng.uniform(.4, 1.0), 4), (rng.uniform(-2.4, 2.4), .5, rng.uniform(-2.4, 2.4)), (90, rng.uniform(0, 180), 0)); P.add(settle(P, bm, .0, 0.0), SHD(.55))
    for k in range(6):
        bm = at(box((.8, .015, 1.0)), (rng.uniform(-2.4, 2.4), .4, rng.uniform(-2.4, 2.4)), (0, rng.uniform(0, 180), rng.uniform(-3, 3))); P.add(settle(P, bm, .0, 0.0), LT(.7 - k * .02))
    for k in range(14):
        t, d = rng.uniform(0, math.tau), math.sqrt(rng.random()) * 2.7; chunk(P, math.cos(t) * d, math.sin(t) * d, rng.uniform(.08, .2), rng, pc(rng.uniform(.5, .66), k), .55, 0.0)
    return P


def debris_b():
    """wall debris: a wall panel torn off, one edge on a heap of rubble and the other on the floor, the insulation spilled out,
    broken concrete with its rebar sprung, a bent conduit, a vent grille, two dead tubes, a clipboard (inside 6 x 6, < 1.2 tall)"""
    P = Prop(N_ + 'LabKitDebrisB'); a = At(P, 0, 0, 0); rng = random.Random(1401)
    for k, (x, z, r) in enumerate(((-1.9, -.2, .62), (-1.4, .7, .56), (-2.2, .9, .5), (-1.2, -.6, .5), (-2.5, -.6, .45))): chunk(P, x, z, r, rng, pc(rng.uniform(.5, .66), k), .6, 0.0)    # the heap under the high edge
    for k in range(10):
        t, d = rng.uniform(0, math.tau), math.sqrt(rng.random()) * 2.6; chunk(P, math.cos(t) * d, math.sin(t) * d, rng.uniform(.1, .3), rng, pc(rng.uniform(.5, .66), k + 5), .55, 0.0)
    pn = Tl(P, (1.5, .1, .3), (2, 6, -9), (1.7, 0, 0))
    pn.b((3.4, .08, 2.3), (0, 0, 0), SS(.38), .02)
    for e in (-1, 1): pn.b((3.4, .16, .12), (0, .06, e * 1.1), SS(.5)); pn.b((.12, .16, 2.3), (e * 1.64, .06, 0), SS(.5))
    for k in range(4): pn.b((.1, .1, .1), (-1.4 + k * .9, .1, -.9), ST(.56)); pn.b((.1, .1, .1), (-1.4 + k * .9, .1, .9), ST(.56))
    pn.b((1.2, .06, .8), (.6, .06, .3), IR(.12), .02)                                                                          # a dent
    pn.b((3.0, .03, .06), (0, .05, 0), IR(.2)); pn.b((.06, .03, 2.0), (-.5, .05, 0), IR(.2))
    for k in range(5):                                                                                                         # insulation batts spilled from behind it
        bm = hull([V(rng.uniform(-.5, .5), h, rng.uniform(-.4, .4)) for h in (.0, .2) for _ in range(5)]); at(bm, (-.2 + k * .55, 0, -1.6 - k * .12)); P.add(settle(P, bm, .0, 0.0), LT(.8 - k * .03))
    for x, z, k in ((1.3, -1.6, 0), (2.2, -2.2, 1)):
        chunk(P, x, z, .55, rng, pc(.6, 20 + k), .6, 0.0)
        for q in range(3): rebar(a, (x + (q - 1) * .25, .45, z), (rng.uniform(-.3, .3), 1, rng.uniform(-.3, .3)), rng.uniform(.6, 1.1), rng, ST(.5), .3, .04)
    a.t([(2.4, .45, 2.4), (1.2, .4, 2.5), (.0, .15, 2.7), (-1.4, .12, 2.5), (-2.1, .3, 2.2)], .09, ST(.34), 6); a.c(.15, .3, (-1.4, .14, 2.5), IR(.3), 6, (0, 0, 90)); a.t([(-1.4, .12, 2.5), (-1.8, .1, 2.9), (-2.4, .2, 2.9)], .04, WIRE[1](), 4)
    gr = Tl(P, (1.5, .08, 1.3), (0, -30, 2)); gr.b((1.6, .06, 1.1), (0, 0, 0), ST(.36))
    for k in range(7): gr.b((1.4, .04, .05), (0, .04, -.42 + k * .14), IR(.12))
    for q, (x, z, yw) in enumerate(((-.3, .5, 70), (.2, .9, 82))): a.c(.06, 2.4, (x, .07, z), LT(.82), 5, (90, yw, 0))
    a.b((.7, .04, .95), (-.6, .02, 1.6), OK(.3), 0, (0, 40, 0)); a.b((.6, .02, .8), (-.6, .05, 1.6), LT(.7), 0, (0, 40, 0))
    for k in range(5): a.b((.8, .015, 1.0), (rng.uniform(-2.4, 2.4), .02 + k * .004, rng.uniform(-2.6, 2.6)), LT(.68 - k * .03), 0, (0, rng.uniform(0, 180), 0))
    return P


# ======================================================================== 15 + 16 the freight lift
def ibeam(a, x, z, y0, y1, w=1.6, d=1.0, t=.16, sh=None):
    """a steel I-post: two flanges, a web, base + cap plates on bolts (the splice every stack has)"""
    sh = sh or ST(.36); h = y1 - y0; yc = (y0 + y1) / 2
    for e in (-1, 1): a.b((w, h, t), (x, yc, z + e * (d / 2 - t / 2)), sh)
    a.b((t, h, d - 2 * t), (x, yc, z), sh)
    for y, e in ((y0, 0), (y1, 1)):
        a.b((w + .4, .14, d + .4), (x, y - .07 + e * .14, z), IR(.22), .02)
        for sx in (-1, 1):
            for sz in (-1, 1): nut(a, (x + sx * (w / 2 + .05), y + (.19 if not e else -.19) * (1 if not e else 1), z + sz * (d / 2 + .1)), ST(.55), .12) if False else None
        for sx in (-1, 1): nut(a, (x + sx * (w / 2 + .06), y + (.18 if not e else .0), z - d / 2 - .12 if False else z), ST(.55), .12)
    for y in (y0 + h * .33, y0 + h * .66):
        for e in (-1, 1): a.b((w / 2 - .1, .1, d - .3), (x + e * w / 4, y, z), ST(.42))


def lift_cage():
    """a freight-lift shaft SEGMENT 26 x 10 x 26 (stacks every 10): four I-posts, girts top + bottom, X bracing in two bays on
    the +X, -X and +Z faces with gusset plates, guide rails with brackets on +Z, and the open door side (-Z) with a header,
    jamb guides, a threshold sill and hazard-banded posts"""
    P = Prop(N_ + 'LabKitLiftCage'); a = At(P, 0, 0, 0); rng = random.Random(1501); H = 10.0; C = 12.2
    for sx in (-1, 1):
        for sz in (-1, 1): ibeam(a, sx * C, sz * C, 0.14, H - .14)
    def fbox(face, u0, u1, y0, y1, t, off, sh, bev=0):
        yc, uc = (y0 + y1) / 2, (u0 + u1) / 2
        if face in 'EW': a.b((t, y1 - y0, u1 - u0), ((C if face == 'E' else -C) + off * (1 if face == 'E' else -1), yc, uc), sh, bev)
        else: a.b((u1 - u0, y1 - y0, t), (uc, yc, C + off), sh, bev)
    for face in 'EWN':
        n = {'E': (1, 0, 0), 'W': (-1, 0, 0), 'N': (0, 0, 1)}[face]
        pt = (lambda u, y, o=0: (C + o, y, u)) if face == 'E' else (lambda u, y, o=0: (-C - o, y, u)) if face == 'W' else (lambda u, y, o=0: (u, y, C + o))
        for y0, y1 in ((.3, .9), (9.1, 9.7)): fbox(face, -C + .8, C - .8, y0, y1, .5, 0, ST(.34)); fbox(face, -C + .8, C - .8, y0 + .05, y1 - .05, .6, 0, IR(.22)) if False else None
        fbox(face, -.25, .25, .9, 9.1, .5, 0, ST(.38))                                                                            # the mid stud
        for u0, u1 in ((-C + .8, -.25), (.25, C - .8)):
            bar(a, pt(u0, .9), pt(u1, 9.1), .7, .16, ST(.4 + rng.uniform(-.04, .04)), n); bar(a, pt(u0, 9.1), pt(u1, .9), .7, .16, RB(.3) if (face, u0) == ('W', .25) else ST(.4 + rng.uniform(-.04, .04)), n)
            for y in (.9, 9.1):
                for u in (u0, u1): a.b((.9, .9, .9) if False else ((.14, .8, .8) if face in 'EW' else (.8, .8, .14)), pt(u + (.4 if u == u0 else -.4), y + (.4 if y < 5 else -.4), .12), IR(.24))
            m = (u0 + u1) / 2; a.b((.14, .9, .9) if face in 'EW' else (.9, .9, .14), pt(m, 5.0, .12), IR(.24)); nut(a, pt(m, 5.0, .24), ST(.55), .14)
        for y in (.3, 9.1):
            for u in (-C + 1.4, C - 1.4): nut(a, pt(u, y + .3, .3), ST(.55), .14)
    for x in (-5.0, 5.0):                                                                                                      # guide rails on +Z
        a.b((.3, H - .4, .7), (x, H / 2, C - 1.25), ST(.34)); a.b((1.0, H - .4, .16), (x, H / 2, C - 1.55), ST(.38)); a.b((1.0, H - .4, .16), (x, H / 2, C - .95), ST(.38))
        for y in (1.6, 5.0, 8.4): a.b((.5, .5, .9), (x, y, C - .4), IR(.22)); nut(a, (x + .3, y, C - 1.7), ST(.55), .13)
    a.b((2 * C - 1.6, .6, .5), (0, 9.7, -C), ST(.34)); a.b((2 * C - 1.6, .12, .8), (0, .06, -C), IR(.22)); a.b((2 * C - 1.6, .5, .12), (0, 9.5, -C + .3), ST(.4))       # door side: header, sill
    for sx in (-1, 1):
        a.b((.2, H - 1, .4), (sx * (C - 1.1), H / 2, -C + .2), ST(.4)); a.b((.5, .4, .5), (sx * (C - 1.1), 9.4, -C), IR(.22))
        for i in range(5): a.b((1.64, .3, .2), (sx * C, .3 + i * .6, -C - .6), HZ(.6) if i % 2 else IR(.16))                  # hazard band on the -Z posts
    a.t([(-C + 1.2, 9.0, C - .35), (-C + 1.2, 6.0, C - .35), (-C + 1.2, 5.3, C - .6)], .09, IR(.28), 5); jbox(a, 0, 0, rng, 0) if False else None                  # a conduit drop + box on the back
    a.b((.8, 1.0, .4), (-C + 1.2, 5.0, C - .45), IR(.24), .03); nut(a, (-C + 1.2, 5.3, C - .66), ST(.55), .1)
    return P


def lift_platform():
    """a freight lift platform 22 x 22: a framed deck, see-through bar grating (top at y 0) with a hazard border and one
    bent bar, four corner posts 8 tall with a head frame + lifting lugs, three-rail gate rails + toe boards on +X, -X, +Z
    (the -Z door side is open) and a control box on a post"""
    P = Prop(N_ + 'LabKitLiftPlatform'); a = At(P, 0, 0, 0); rng = random.Random(1601); K = 10.55
    for e in (-1, 1):
        a.b((22.0, .6, .9), (0, -.3, e * K), ST(.32), .03); a.b((.9, .6, 20.2), (e * K, -.3, 0), ST(.32), .03)
        a.b((21.0, .2, .3), (0, -.7, e * 9.0), IR(.2)); a.b((.3, .2, 19.0), (e * 9.0, -.7, 0), IR(.2))                          # joists underneath
    a.b((20.2, .04, 20.2), (0, -.52, 0), DK(.04))
    for k in range(21):
        x = -10.0 + k
        if 4 <= k - 10 + 10 <= 0: continue
        a.b((.08, .42, 20.2), (x, -.2, 0), ST(.38))
    for k in range(9): a.b((20.2, .1, .08), (0, -.05, -9.6 + k * 2.4), ST(.34))
    a.b((1.0, .4, 3.0), (6.0, -.2, 6.5), IR(.1), 0, (0, 0, 0)) if False else None
    for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        x, z = sx * K, sz * K; a.b((.9, 8.0, .9), (x, 4.0, z), ST(.36), .04); a.b((1.5, .15, 1.5), (x, .07, z), IR(.22), .02)
        for e in (-1, 1): a.b((.12, 1.2, .5), (x + e * .62, .75, z), IR(.24)); a.b((.5, 1.2, .12), (x, .75, z + e * .62), IR(.24))
        for y in (2.6, 5.4): a.b((1.05, .14, 1.05), (x, y, z), IR(.22))
        nut(a, (x - sx * .0, 7.8, z - .5 if sz > 0 else z + .5), ST(.55), .14)
    for e in (-1, 1):                                                                                                          # the head frame
        a.b((22.0, .5, .6), (0, 7.75, e * K), ST(.34)) if e > 0 or True else None
        a.b((.6, .5, 20.2), (e * K, 7.75, 0), ST(.34))
    a.b((22.0, .6, .8), (0, 7.5, 0), IR(.24), .03)
    for e in (-1, 1): a.b((.6, .8, 1.0), (e * 3.0, 8.1, 0), IR(.2), .03); a.t([(e * 3.0 - .3 * 0, 8.35, 0), (e * 3.0, 8.45, .35), (e * 3.0, 8.45, -.35), (e * 3.0, 8.35, 0)], .12, ST(.5), 6)   # lifting lugs
    for side in (-1, 1):                                                                                                       # side gate rails: +X, -X (z span) and +Z (x span)
        for y, r in ((3.6, .08), (2.3, .07)): a.t([(side * K, y, -K), (side * K, y, K)], r, ST(.42), 5)
        a.b((.12, .8, 20.4), (side * K, .4, 0), HZ(.5), 0)
        for z in (-8.0, -2.7, 2.7, 8.0): a.b((.14, 3.7, .14), (side * K, 1.85, z), ST(.44))
    for y, r in ((3.6, .08), (2.3, .07)): a.t([(-K, y, K), (K, y, K)], r, ST(.42), 5)
    a.b((20.4, .8, .12), (0, .4, K), HZ(.5)); [a.b((.14, 3.7, .14), (x, 1.85, K), ST(.44)) for x in (-8.0, -2.7, 2.7, 8.0)]
    floor_stripes(a, -10.9, 10.9, -10.9, -10.0, 1.6); floor_stripes(a, -10.9, 10.9, 10.0, 10.9, 1.6); floor_stripes(a, -10.9, -10.0, -10.0, 10.0, 1.6); floor_stripes(a, 10.0, 10.9, -10.0, 10.0, 1.6)
    cb = At(P, K - .45, 0, -K + .9, 0)                                                                                           # the control box on the -Z/+X post
    cb.b((.5, 1.6, .9), (0, 3.4, 0), IR(.2), .04); cb.b((.1, 1.4, .06), (-.3, 3.4, 0), ST(.3)); cb.t([(.1, 2.6, 0), (.1, 1.4, .2), (.1, .1, .3)], .06, IR(.3), 5)
    for k, sh in enumerate((RD(.55), HZ(.7), LED(.9))): cb.c(.14, .1, (-.27, 3.8 - k * .45, 0), sh, 6, (0, 0, 90))
    return P


# ======================================================================== 17 the decon arch
def mini_panel(a, u, y, rng):
    """a light interlock panel on a post: hooded box, three pilot lamps (lit, amber, dead), a mushroom stop on its collar, two
    toggles, a label plate, the conduit down to a junction box"""
    a.b((1.1, 1.8, .36), (u, y, -.18), IR(.24), .05); a.b((1.2, .12, .5), (u, y + .95, -.25), IR(.28), .02)
    for i, sh in enumerate((RD(.85), HZ(.8), DK(.15))): a.b((.2, .2, .1), (u - .3 + i * .3, y + .55, -.4), sh)
    a.b((.8, .3, .04), (u, y + .1, -.38), DK(.05)); a.c(.16, .08, (u - .28, y - .4, -.38), HZ(.7), 6, FWD); a.c(.12, .12, (u - .28, y - .4, -.44), RD(.5), 6, FWD)
    for q in range(2): a.b((.1, .22, .08), (u + .12 + q * .24, y - .4, -.42), ST(.6), 0, (25 if q else -25, 0, 0))
    a.b((.7, .14, .03), (u, y - .7, -.38), LT(.72)); a.t([(u + .4, y - .9, -.2), (u + .45, y - 1.5, -.2), (u + .45, 1.3, -.2)], .06, IR(.3), 5); a.b((.5, .6, .3), (u + .45, 1.0, -.16), IR(.22), .03)


def decon_arch():
    """a decontamination shower gate 12 x 12 x 3: two steel posts (six inward nozzles each on a riser), a header with a UV tube
    in a slotted housing (the violet colour group), a floor sump grate, an interlock panel + a status lamp on one post"""
    P = Prop(N_ + 'LabKitDeconArch'); a = At(P, 0, 0, 0); rng = random.Random(1701); X = 5.2
    for s in (-1, 1):
        a.b((1.2, 10.6, 1.2), (s * X, 5.45, 0), SS(.4), .06); a.b((2.0, .15, 2.4), (s * X, .075, 0), IR(.22), .02)
        for e in (-1, 1):
            for f in (-1, 1): nut(a, (s * X + e * .8, .19, f * 1.0), ST(.55), .14)
        a.b((.5, .3, 1.4), (s * X + s * .1, 10.75, 0), IR(.22))
        xi = s * (X - .72)                                                                                                     # the inner face: a riser + six nozzles
        a.t([(xi, .3, 0), (xi, 10.5, 0)], .13, IR(.3), 6)
        for k, y in enumerate((1.6, 3.4, 5.2, 7.0, 8.8, 10.0)):
            z = .3 if k % 2 else -.3; a.b((.3, .36, .26), (xi, y, 0), IR(.26))
            a.c(.1, .55, (xi, y, z), ST(.5), 5, (0, 0, 90 * s)); a.c(.28, .12, (xi - s * .55, y, z), ST(.64), 6, (0, 0, 90 * s))
    a.b((12.0, 1.3, 2.6), (0, 11.35, 0), SS(.38), .05); a.b((12.2, .14, 3.0), (0, 12.02, 0), IR(.22), .02); a.b((11.4, .3, 3.0), (0, 10.72, 0), IR(.2), .02)
    for x in (-3.0, 3.0): module(a, x, 11.35, 5.2, 1.0, SS, rng, d=1.3)
    a.b((9.6, .12, 1.0), (0, 10.3, 0), IR(.2)); [a.b((9.6, .42, .1), (0, 10.05, e * .46), IR(.22)) for e in (-1, 1)]               # the UV housing: a slotted channel
    a.c(.26, 9.4, (-4.7, 10.04, 0), UVT(.85), 8, (0, 0, -90))
    for x in (-4.9, -2.4, 0, 2.4, 4.9): a.b((.14, .6, 1.0), (x, 10.1, 0), IR(.26))
    for e in (-1, 1): a.b((.3, .5, .5), (e * 4.9, 10.04, 0), ST(.5))
    a.b((11.8, .02, 2.8), (0, .03, 0), DK(.03))                                                                                  # the sump grate
    for e in (-1, 1): a.b((12.0, .1, .22), (0, .05, e * 1.39), ST(.34)); a.b((.22, .1, 3.0), (e * 5.89, .05, 0), ST(.34))
    for k in range(16): a.b((.07, .09, 2.6), (-3.75 + k * .5, .05, 0), ST(.38))
    a.b((1.2, .1, .5), (0, .05, 0), IR(.2))
    fp = At(P, 0, 0, -.6, 0)                                                                                                    # interlock panel + a status lamp on the -X post
    mini_panel(fp, -X, 4.4, rng); lamp(fp, -X, 8.2, RD(.85), 0.0)
    module(fp, X, 5.0, .9, 4.6, SS, rng, d=0.0, st='ok'); a.b((.5, .3, .04), (X, 8.2, -.66), LT(.72))
    return P

JOBS_PROPS = [(kit(tank), 6), (kit(tank_broken), 7), (kit(bench), 7), (kit(gurney), 5), (kit(lockers), 6), (kit(cafe_table), 5), (kit(cafe_table_tipped), 5), (kit(counter), 6), (kit(vending), 6), (kit(rack), 4), (kit(rack_open), 4), (kit(console), 7), (kit(crates), 5), (kit(debris_a), 5), (kit(debris_b), 5), (kit(lift_cage), 4), (kit(lift_platform), 5), (kit(decon_arch), 6)]


# ================================================================================================ KIT N (lead review 2026-12-18)
# The wreck layer for the Cafeteria + kitchen and the Server Room's ceiling + floor: the same frame and rules as kit M (origin
# bottom centre, front -Z; wall props back on z 0; hanging props origin = the ceiling point, drawn at y <= 0). Exported as its
# own kit (KIT=N, LabKitN: kit M is at its 100-part cap). Think-sheet per prop in its docstring (what, held by, seen from).
def chair_frame(a):
    """a canteen stacking chair: four steel tube legs + side rails, a moulded green shell seat with a rolled front lip, two back
    uprights holding the reclined back shell (all touch: legs -> rails -> seat; uprights -> rails + back)"""
    SH, FR = PT(.4), ST(.55)
    for x in (-.68, .68):
        for z in (-.62, .62): a.t([(x * 1.07, 0, z * 1.08), (x, 1.56, z)], .055, FR, 4)
        a.t([(x, 1.56, -.66), (x, 1.56, .66)], .055, FR, 4)
        a.t([(x, 1.56, .62), (x * .96, 3.25, .86)], .055, FR, 4)
        a.b((.16, .06, .16), (x * 1.07, .03, -.67), DK(.1)); a.b((.16, .06, .16), (x * 1.07, .03, .67), DK(.1))   # glides
    a.b((1.5, .12, 1.42), (0, 1.67, 0), SH); a.b((1.5, .14, .12), (0, 1.69, -.73), SH)
    a.b((1.44, .95, .1), (0, 2.75, .86), SH, 0, (-8, 0, 0)); a.b((1.44, .1, .14), (0, 3.22, .92), SH, 0, (-8, 0, 0))


def chair():
    P = Prop(N_ + 'LabKitChair'); chair_frame(At(P, 0, 0, 0))
    return P


def chair_tipped():
    """the same chair knocked onto its back: back shell + the back legs' rail end on the floor, the legs up toward -Z"""
    P = Prop(N_ + 'LabKitChairTipped'); chair_frame(Tl(P, (0, .27, 0), (82, 0, 0), (0, 3.25, .95)))
    return P


def barricade():
    """the survivors' last stand, 13 long (front -Z = the side it held against): a canteen table on its long edge with its
    top to the front, a crate at one end with a drum, four planks nailed across both, behind it: an ammo can, spent casings,
    a dropped torch and a tipped chair (no blood: the moderation rule)"""
    P = Prop(N_ + 'LabKitBarricade'); rng = random.Random(1501)
    t = Tl(P, (-1.6, 1.5, 1.0), (-90, 0, 0)); canteen(t, benches=(), items=False); t.b((1.0, .05, .9), (-1.8, 2.82, .3), LT(.3))                                  # table: top faces -Z
    crate(P, 4.4, -.2, 8, rng, 0.0, 3.4)
    drum_(P, 4.9, 2.9, HZ(.42))
    for k, (x0, y0, x1, y1) in enumerate(((-5.2, 1.0, 1.6, 2.6), (-4.6, 3.1, 2.2, 1.8), (.4, .7, 6.1, 2.9), (1.0, 3.0, 6.0, 1.3))):
        z = -2.1 - (k % 2) * .09 if x1 < 3 else -2.05 - (k % 2) * .09                                             # planks across the front faces
        P_at = At(P, 0, 0, 0); bar(P_at, (x0, y0, z), (x1, y1, z), .55, .12, OK(.34 + k * .03), (0, 0, 1))
        for x, y in ((x0 + .3, y0 + (y1 - y0) * .05), (x1 - .3, y1 - (y1 - y0) * .05)): P_at.b((.08, .08, .08), (x, y, z - .08), ST(.6))
    a = At(P, 0, 0, 0)
    a.b((1.1, .7, .55), (-2.6, .35, 2.4), PT(.3), .03); a.b((.5, .08, .1), (-2.6, .74, 2.4), IR(.2))             # ammo can (lid latch)
    for k in range(9): a.c(.04, .2, (-3.8 + rng.uniform(0, 2.6), .04, 1.6 + rng.uniform(0, 1.6)), HZ(.72), 4, (90, rng.uniform(0, 180), 0))   # casings
    a.c(.13, .9, (-.6, .14, 2.6), IR(.25), 6, (0, 0, 90))                                                         # the torch, dropped
    chair_frame(Tl(P, (1.6, .27, 1.6), (82, 0, 0), (0, 3.25, .95)))
    return P


def kitchen_range():
    """a commercial range on the kitchen wall (back z 0): a stainless body on a dark kick, two oven doors (frame, dark
    window, bar handle), a knob rail, six burner grates (one carrying a stockpot, one a pan), the backsplash + its plate
    shelf, and the canopy hood on wall brackets with grease filters, its duct riser to the ceiling (y 22) on a band clamp"""
    P = Prop(N_ + 'LabKitKitchenRange'); a = At(P, 0, 0, 0); rng = random.Random(1601)
    a.b((6.0, .4, 2.7), (0, .2, -1.45), IR(.14)); a.b((6.0, 2.6, 2.8), (0, 1.7, -1.4), SS(.5), .03)            # kick + body
    for x in (-1.5, 1.5):                                                                                        # oven doors
        a.b((2.7, 1.7, .1), (x, 1.5, -2.84), SS(.6), .02); a.b((1.9, .8, .05), (x, 1.6, -2.9), DK(.06))
        a.t([(x - 1.0, 2.5, -2.98), (x + 1.0, 2.5, -2.98)], .05, ST(.7), 5)
        for e in (-1, 1): a.b((.1, .1, .14), (x + e * .95, 2.5, -2.92), ST(.6))
    a.b((6.0, .45, .3), (0, 2.75, -2.75), SS(.42))                                                              # knob rail
    for k in range(6): a.c(.12, .1, (-2.5 + k, 2.75, -2.9), IR(.18), 6, FWD)
    a.b((6.0, .1, 2.8), (0, 3.05, -1.4), IR(.12))                                                               # cooktop
    for k in range(6):                                                                                          # grates
        x, z = -2.0 + (k % 3) * 2.0, -2.05 + (k // 3) * 1.3
        for r in (0, 90): a.b((1.6, .08, .1), (x, 3.14, z), IR(.2), 0, (0, r + 45, 0))
        a.c(.32, .04, (x, 3.1, z), DK(.06), 6)
    a.add(at(lathe([(0, 0), (.7, 0), (.72, 1.0), (.78, 1.08), (.66, 1.08), (.64, .1), (0, .1)], 10), (-2.0, 3.18, -2.05)), SS(.55), True)   # stockpot
    a.c(.55, .16, (2.0, 3.18, -.75), IR(.16), 8); a.b((.12, .08, 1.2), (2.3, 3.3, -1.6), IR(.16), 0, (0, 20, 0))   # pan
    a.b((6.0, 2.6, .1), (0, 4.4, -.05), SS(.45)); a.b((6.0, .1, .7), (0, 5.4, -.4), SS(.55))                       # splash + shelf
    a.b((1.3, .5, .6), (-1.8, 5.7, -.4), ST(.4)); a.b((.9, .3, .5), (1.6, 5.6, -.4), ST(.45))                      # plates, a tin on the shelf
    hx(a, [(-3.2, 7.0, -3.6), (3.2, 7.0, -3.6), (-3.2, 7.0, 0), (3.2, 7.0, 0), (-2.6, 8.8, -1.4), (2.6, 8.8, -1.4), (-2.6, 8.8, 0), (2.6, 8.8, 0)], SS(.48))   # canopy
    a.b((6.5, .25, .12), (0, 6.95, -3.62), SS(.6))                                                              # drip lip
    for k in range(4): a.b((1.4, .05, 2.6), (-2.25 + k * 1.5, 7.08, -1.95), IR(.2), 0, (0, 0, 0))                 # filters (dark)
    a.b((1.6, 13.2, 1.6), (0, 15.4, -.9), SS(.42)); a.b((1.8, .3, 1.8), (0, 9.2, -.9), ST(.55)); a.b((1.8, .3, 1.8), (0, 15.0, -.9), ST(.55))
    return P


def prep_table():
    """a stainless prep table 6 x 2.6 (top at 3): top with a rolled edge, four tube legs on bullet feet, an undershelf, a
    chopping board with a cleaver left on it, a stockpot, a mixing bowl with its whisk, a ladle; trays + a box under it"""
    P = Prop(N_ + 'LabKitPrepTable'); a = At(P, 0, 0, 0); rng = random.Random(1701)
    a.b((6.0, .1, 2.6), (0, 3.0, 0), SS(.55), .02); a.b((6.1, .2, .08), (0, 2.93, -1.31), SS(.6)); a.b((6.1, .2, .08), (0, 2.93, 1.31), SS(.6))
    for x in (-2.8, 2.8):
        for z in (-1.1, 1.1): a.c(.1, 2.9, (x, .1, z), ST(.55), 6); a.c(.14, .12, (x, 0, z), IR(.2), 6)
    a.b((5.8, .06, 2.3), (0, 1.0, 0), SS(.45))
    a.b((2.0, .1, 1.3), (-1.5, 3.1, -.2), OK(.42), .02); a.b((.9, .03, .4), (-1.3, 3.17, -.3), ST(.7), 0, (0, 25, 0)); a.b((.4, .06, .1), (-.8, 3.18, -.05), DK(.1), 0, (0, 25, 0))
    a.add(at(lathe([(0, 0), (.55, 0), (.57, .8), (.62, .86), (.52, .86), (.5, .08), (0, .08)], 10), (1.6, 3.05, .3)), SS(.6), True)
    a.add(at(lathe([(0, 0), (.25, 0), (.55, .35), (.5, .38), (.2, .06), (0, .06)], 10), (.3, 3.05, .5)), SS(.66), True)
    a.t([(.3, 3.3, .5), (.5, 3.9, .7)], .03, ST(.7), 4)
    a.t([(2.5, 3.06, -.9), (1.7, 3.06, -.6), (1.45, 3.12, -.5)], .03, ST(.65), 4); a.c(.16, .08, (1.4, 3.06, -.5), ST(.65), 6)
    for k in range(3): a.b((1.6, .05, 1.1), (1.6 + k * .05, 1.06 + k * .06, .2), IR(.22), 0, (0, 4 * k, 0))
    a.b((1.4, 1.0, 1.2), (-1.6, 1.53, .1), CV(.4), .04)
    return P


def shelving():
    """kitchen wall shelving 6 wide, 7 tall (back z 0): four steel uprights, four shelves with front lips, tins, cartons and
    flour sacks; the third shelf's front clip gone so it hangs at one end, its tins slid off onto the floor"""
    P = Prop(N_ + 'LabKitShelving'); a = At(P, 0, 0, 0); rng = random.Random(1801); D = 1.8
    for x in (-2.95, 2.95):
        for z in (-.1, -D + .1): a.b((.14, 7.0, .14), (x, 3.5, z), ST(.48)); a.b((.3, .06, .3), (x, .03, z), IR(.2))
    def shelf(y, tilt=0.0):
        s = Tl(P, (2.95, y, -D / 2), (0, 0, tilt), (2.95, y, -D / 2))
        s.b((5.9, .07, D), (0, y, -D / 2), ST(.42)); s.b((5.9, .16, .06), (0, y + .05, -D + .03), ST(.55)); s.b((5.9, .16, .06), (0, y + .05, -.03), ST(.5))
        return s
    for y in (.5, 2.3, 5.9): shelf(y)
    s3 = shelf(4.1, -9)
    def tins(s, x0, n, y, sh):
        for k in range(n): s.c(.24, .5, (x0 + k * .52, y + .04, -.5 - (k % 2) * .6), sh, 6)
    tins(a, -2.6, 6, .5, HZ(.5)); tins(a, .6, 4, .5, LT(.6))
    for k in range(3): a.b((1.4, 1.1, 1.3), (-2.0 + k * 1.55, 2.33 + .55, -.9), CV(.38 + k * .05), .04, (0, k * 4 - 4, 0))   # cartons
    tins(s3, -2.4, 4, 4.1, IR(.3))
    for k in range(2): hx(a, [(x, y, z) for x in (-.6 + k * 1.4, .6 + k * 1.4) for y in (5.96, 6.8 - k * .2) for z in (-.2, -1.5)] + [(.0 + k * 1.4, 7.0 - k * .2, -.85)], CV(.62))   # flour sacks
    for k in range(5): a.c(.24, .5, (-2.0 + rng.uniform(-.4, 3.5), .24, -2.4 - rng.uniform(0, 1.2)), IR(.3), 6, (90, rng.uniform(0, 180), 0))   # tins on the floor
    return P


def notice_board():
    """a cork notice board on the wall (back z 0, board centre y 5.2): a timber frame, the cork, pinned sheets (one curled,
    one torn, one half fallen), a clipboard on a nail, and a caged wall lamp over it on a bracket fed by a conduit up the
    wall (the bulb is the only glow; no text anywhere: lead rule)"""
    P = Prop(N_ + 'LabKitNoticeBoard'); a = At(P, 0, 0, 0); rng = random.Random(1901); Y = 5.2
    a.b((5.0, 3.4, .1), (0, Y, -.05), OK(.55)); a.b((5.0, 3.4, .04), (0, Y, -.11), OK(.62))                       # backing + cork
    for y in (Y - 1.75, Y + 1.75): a.b((5.3, .22, .2), (0, y, -.1), OK(.3), .02)
    for x in (-2.6, 2.6): a.b((.22, 3.7, .2), (x, Y, -.1), OK(.3), .02)
    for k, (x, y, w, h, r) in enumerate(((-1.6, Y + .7, .85, 1.1, 4), (-.5, Y + .6, .85, 1.1, -3), (.7, Y + .8, 1.1, .8, 2), (1.8, Y + .4, .8, 1.1, -6),
                                         (-1.4, Y - .8, 1.1, .85, -2), (.2, Y - .6, .85, 1.1, 5))):
        a.b((w, h, .02), (x, y, -.15 - k * .006), LT(.82 - (k % 3) * .06), 0, (0, 0, r))
        a.b((.07, .07, .06), (x, y + h / 2 - .1, -.18), HZ(.7) if k % 2 else IR(.3))
        if k in (1, 3): a.b((w * .45, h * .3, .01), (x - w * .12, y + h * .12, -.165 - k * .006), IR(.28), 0, (0, 0, r))   # a photo
    hx(a, [(1.5, Y - .5, -.17), (2.3, Y - .5, -.17), (1.5, Y - 1.4, -.17), (2.3, Y - 1.3, -.4), (1.9, Y - 1.45, -.45)], LT(.76))   # a sheet half off its pin, curling
    a.b((.8, 1.1, .05), (3.3, Y - .4, -.03), OK(.35)); a.b((.7, .9, .02), (3.3, Y - .45, -.065), LT(.8)); a.b((.3, .12, .08), (3.3, Y + .1, -.09), ST(.55))   # clipboard
    a.b((.9, .5, .14), (0, 8.0, -.07), IR(.25), .02); a.b((.14, .14, .9), (0, 8.0, -.55), IR(.25))                   # lamp: wall plate + arm
    a.add(at(lathe([(0, 0), (.32, 0), (.36, .12), (0, .14)], 8), (0, 7.95, -1.0), (180, 0, 0)), IR(.3), True)       # its cap
    a.add(at(lathe([(0, 0), (.16, .0), (.22, .22), (.16, .45), (0, .5)], 8), (0, 7.3, -1.0)), LED(.97), True)   # the bulb (the LED group: BuildLab.finish makes it a warm Neon)
    for k in range(4):
        t = k * math.pi / 2 + .4; a.b((.04, .7, .04), (math.cos(t) * .32, 7.45, -1.0 + math.sin(t) * .32), IR(.25))   # the cage
    a.add(at(lathe([(.3, 0), (.36, 0), (.36, .05), (.3, .05)], 8, True), (0, 7.12, -1.0)), IR(.25))
    a.t([(0, 8.25, -.06), (0, 10.0, -.06)], .07, IR(.25), 4)                                                     # its conduit up the wall
    return P


def ceil_tile_hang():
    """the dropped ceiling given way at the edge of the hole (origin = the ceiling point, all below y 0): a T-bar cell, one
    cross bar snapped and bent down, a tile hanging from one corner on its wire, another sagging out of the grid, an
    insulation batt drooping"""
    P = Prop(N_ + 'LabKitCeilTileHang'); a = At(P, 0, 0, 0); rng = random.Random(2001)
    for z in (-2.0, 2.0): a.b((6.0, .1, .14), (0, -.05, z), ST(.42))
    a.b((.14, .1, 4.0), (-2.0, -.05, 0), ST(.42))
    bar(a, (2.0, -.05, -2.0), (2.0, -1.6, -.4), .14, .1, ST(.42), (1, 0, 0))                                        # the snapped bar, hanging
    t1 = Tl(P, (1.9, -.32, 1.9), (-78, 10, 0), (1.0, 0, 1.0)); t1.b((1.95, .08, 1.95), (0, 0, 0), LT(.45))           # tile on its wire
    a.t([(1.9, -.05, 1.9), (1.92, -.5, 1.88)], .02, ST(.5), 4)
    t2 = Tl(P, (-2.0, -.12, -1.0), (0, 0, -28), (-1.0, 0, 0)); t2.b((1.95, .08, 1.95), (0, 0, 0), LT(.5)); t2.b((1.95, .08, 1.95), (0, -.02, 2.0), LT(.42))
    hx(a, [(-.5, -.1, .2), (.9, -.1, .4), (-.3, -.1, 1.6), (.8, -.1, 1.5), (-.1, -1.3, .9), (.4, -1.1, 1.0)], CV(.6))   # insulation
    return P


def food_trays():
    """the meal left on the floor (inside 5 x 4, < .5 tall): three trays at angles (one upside down), a cup, a carton, a
    spoon, the grey-green mush spilled from a bowl"""
    P = Prop(N_ + 'LabKitFoodTrays'); a = At(P, 0, 0, 0); rng = random.Random(2101)
    tray(a, -1.2, .0, .3, 25, rng); tray(a, 1.3, .0, -.7, -40, rng)
    a.b((1.6, .06, 1.15), (.6, .26, 1.2), IR(.22), .02, (0, 70, 8)); a.b((1.6, .12, .06), (.6, .2, 1.75), IR(.26), 0, (0, 70, 8))   # one upside down
    a.add(at(lathe([(0, 0), (.14, 0), (.19, .36), (0, .36)], 7), (-2.0, .19, -1.0), (0, 30, 90)), LT(.8), True)
    a.b((.3, .5, .3), (2.2, .17, 1.0), LT(.7), 0, (90, 20, 0)); a.b((.55, .03, .09), (-.2, .02, -1.5), ST(.55), 0, (0, 70, 0))
    hx(a, [(-.4 + math.cos(q) * r, y, -1.2 + math.sin(q) * r * .7) for q, r in ((0, .8), (1.3, .6), (2.6, .9), (3.9, .5), (5.2, .7)) for y in (0, .04)], PT(.15))
    return P


def cable_tray():
    """an overhead ladder cable tray, 14 long along x, 3 wide (origin = its underside centre; the hanger rods run up 28 to
    the server ceiling): two channel side rails, rungs, three colour-coded bundles (yellow, grey, beige) sagging between the
    rungs, trapeze hangers at both ends, one bundle dropping down into a rack top (P44)"""
    P = Prop(N_ + 'LabKitCableTray'); a = At(P, 0, 0, 0)
    for z in (-1.5, 1.5): a.b((14.0, .5, .1), (0, .25, z), ST(.45)); a.b((14.0, .06, .3), (0, .03, z - .1 * (1 if z > 0 else -1)), ST(.45))
    for k in range(8): a.b((.12, .08, 3.0), (-6.1 + k * 1.75, .04, 0), ST(.4))
    for z, r, sh in ((-.85, .26, HZ(.56)), (0, .22, IR(.3)), (.8, .24, CV(.5))):
        a.t([(-7, .3, z), (-3.5, .26, z + .05), (0, .3, z), (3.5, .26, z - .05), (7, .3, z)], r, sh, 5)
    for x in (-6.3, 6.3):
        a.b((.14, .14, 3.6), (x, -.08, 0), IR(.25))
        for z in (-1.7, 1.7): a.c(.05, 28.1, (x, -.15, z), IR(.3), 4)
    a.t([(4.4, .3, 0), (4.6, -.3, .0), (4.6, -4.8, .1)], .2, IR(.3), 5)
    return P


def aisle_tile():
    """a cold-aisle raised-floor panel pair, 2 along the aisle (x) by 4 across (z): a dark frame, two perforated tiles (bars
    over gaps) with the cold glow under them (the LED group, set dim teal by BuildLab.finish)"""
    P = Prop(N_ + 'LabKitAisleTile'); a = At(P, 0, 0, 0)
    a.b((1.9, .02, 3.9), (0, .025, 0), LED(.92))
    for z in (-1.95, 0, 1.95): a.b((2.0, .1, .12), (0, .05, z), IR(.2))
    for x in (-.95, .95): a.b((.12, .1, 3.9), (x, .05, 0), IR(.2))
    for t in (-1, 1):
        for k in range(5): a.b((1.78, .08, .17), (0, .06, t * (.27 + k * .35)), ST(.36))
    return P


JOBS_NEW = [(kit(chair), 3), (kit(chair_tipped), 3), (kit(barricade), 6), (kit(kitchen_range), 5), (kit(prep_table), 4), (kit(shelving), 5),
            (kit(notice_board), 6), (kit(ceil_tile_hang), 3), (kit(food_trays), 4), (kit(cable_tray), 4), (kit(aisle_tile), 3)]
