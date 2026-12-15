# Detail pass for the bunker dressing (user 2026-12-15: "the boxes dont look good enough same as smaller props not enough
# detail ... textures, depth on mostly everything", "it looks too clean", "the hazmat suits need full remake").
# Small props built the way the real thing is made: planked crates with gaps and nails, pressed jerry cans, rimmed tins,
# cartons with flaps and tape, ammo tins with clasps, lofted cloth with folds. Plus wear that IS geometry: paint chips
# along edges, rust runs under bolts. All drawn through ls_bunker_dress.At (front -Z, feet y 0).
from ls_bunker import *
from ls_bunker import _fan, _blob
import random

ST = lambda b=.5, s=0: S('steel', base=b, up=.1, jit=.03, seed=s)
CR = lambda b=.6, s=0: S('cream', base=b, up=.1, jit=.03, seed=s)
YE = lambda b=.5: S('yellow', base=b, up=.08, jit=.02)
RB = lambda b=.45: S('rubber', base=b, up=.12, jit=0)
RE = lambda b=.5: S('red', base=b, up=.1, jit=.02)
WD = lambda b=.5, s=0: S('wood', base=b, up=.1, jit=.05, seed=s)
BRS = lambda b=.6: S('yellow', base=b * .75, up=.15, jit=0)
GRN = lambda b=.5, s=0: S('teal', base=b, up=.1, jit=.03, seed=s)
CARD = lambda b=.6, s=0: S('laminate', base=b, up=.1, jit=.03, seed=s)
RUST = lambda b=.1: S('yellow', base=b, up=.05, jit=.04)
DIRT = lambda b=.35: S('dirt', base=b, up=.05, jit=.04)
OLV = lambda b=.55, s=0: S('dirt', base=b, up=.12, jit=.03, seed=s)
FWD = (-90, 0, 0)


class Sub:
    """a turned and moved corner of another At: loose props that don't stand square"""
    def __init__(self, a, x, y, z, yaw=0, pitch=0, roll=0): self.a, self.p, self.r = a, (x, y, z), (pitch, yaw, roll)
    def add(self, bm, sh, smooth=False): self.a.add(at(at(bm, (0, 0, 0), self.r), self.p), sh, smooth)
    def gadd(self, bm, key): self.a.gadd(at(at(bm, (0, 0, 0), self.r), self.p), key)
    def b(self, size, pos, sh, bev=.02, rot=(0, 0, 0)): self.add(at(box(size, bev if min(size) > .05 else 0), pos, rot), sh)
    def c(self, r, h, pos, sh, n=10, rot=(0, 0, 0)): self.add(at(cyl(r, h, n), pos, rot), sh, n > 7)
    def t(self, pts, r, sh, n=6, cap=True): self.add(tube([V(*p) for p in pts], r, n, cap, cap), sh, True)


def bolts(a, pts, sh=None, r=.055):
    """washer + hex head on a -Z face at each (x, y, z)"""
    for x, y, z in pts:
        a.c(r * 1.5, .015, (x, y, z), ST(.34), 8, FWD); a.c(r, .05, (x, y, z - .015), sh or ST(.66), 6, FWD)


def nails(a, pts, r=.026):
    for x, y, z in pts: a.c(r, .018, (x, y, z), ST(.3), 5, FWD)


def chips(a, w, h, x, y, z, seed=0, n=7, sh=None, edge=True, size=.13):
    """paint chipped off a w x h face centred on (x, y) at depth z: ragged flakes crowding its edges and corners"""
    rng = random.Random(seed)
    for k in range(n):
        if edge:
            if rng.random() < .5: u, v = rng.choice((-1, 1)) * w / 2, rng.uniform(-h / 2, h / 2)
            else: u, v = rng.uniform(-w / 2, w / 2), rng.choice((-1, 1, -1)) * h / 2
        else: u, v = rng.uniform(-w * .45, w * .45), rng.uniform(-h * .45, h * .45)
        rx, ry = size * rng.uniform(.4, 1.3), size * rng.uniform(.4, 1.5)
        pts = [(min(w / 2, max(-w / 2, px)), min(h / 2, max(-h / 2, py))) for px, py in _blob(rng, u, v, rx, ry, 7)]
        a.add(at(_fan(pts, 0), (x, y, z - .006 - .001 * (k % 3))), sh or (RUST(.1) if k % 3 else ST(.42)))


def run(a, x, y, z, L=.8, w=.1, seed=0, sh=None):
    """a rust / oil run-off hanging from (x, y)"""
    rng = random.Random(seed); d = rng.uniform(-.06, .06)
    pts = [(x - w / 2, y), (x + w / 2, y), (x + w * .4 + d * .5, y - L * .5), (x + w * .24 + d, y - L * .88), (x + d, y - L), (x - w * .2 + d, y - L * .9), (x - w * .42 + d * .5, y - L * .5)]
    a.add(_fan(pts, z - .007), sh or RUST(.07))


# ------------------------------------------------------------------ boxes
def crate(a, x, y, z, w, h, d, yaw=0, seed=0, lid=True):
    """planked: every board its own piece with a gap and a tone, battens, steel corners, nails, rope handles"""
    rng = random.Random(seed * 7 + 3); s = Sub(a, x, y, z, yaw)
    s.b((w - .16, h - .12, d - .16), (0, h / 2, 0), WD(.16, seed), 0)                      # the dark inside seen in the gaps
    n = max(3, round(h / .42)); ph = h / n
    for k in range(n):
        yy = (k + .5) * ph
        for sg in (-1, 1):
            s.b((w - .02 - rng.uniform(0, .05), ph - .045, .07), (rng.uniform(-.015, .015), yy, sg * (d / 2 - .035)), WD(rng.uniform(.4, .68), k), .012, (rng.uniform(-1.2, 1.2), 0, rng.uniform(-.5, .5)))
            s.b((.07, ph - .045, d - .14), (sg * (w / 2 - .035), yy, 0), WD(rng.uniform(.38, .62), k + 9), .012)
    if lid:
        m = max(3, round(d / .45)); pd = d / m
        for k in range(m): s.b((w + .06, .07, pd - .04), (0, h + .035, -d / 2 + (k + .5) * pd), WD(rng.uniform(.5, .74), k + 4), .012, (0, rng.uniform(-.7, .7), rng.uniform(-.4, .4)))
        for e in (-1, 1): s.b((.22, .06, d - .1), (e * w * .32, h + .095, 0), WD(.6, 3), .012)
    f = -d / 2
    for e in (-1, 1):
        s.b((.2, h - .04, .06), (e * (w / 2 - .12), h / 2, f - .03), WD(.7, seed), .012)
        nails(s, [(e * (w / 2 - .12) + o, (k + .5) * ph, f - .06) for k in range(n) for o in (-.05, .05)])
        for yy in (.12, h - .12):                                                         # folded steel corner straps
            s.b((.36, .16, .02), (e * (w / 2 - .16), yy, f - .068), ST(.36), 0); s.b((.02, .16, .36), (e * (w / 2 + .012), yy, f + .16), ST(.36), 0)
            nails(s, [(e * (w / 2 - .26), yy, f - .078)], .034)
    s.b((math.hypot(w - .5, h - .3) * .92, .17, .05), (0, h / 2, f - .026), WD(.62, seed + 2), .012, (0, 0, math.degrees(math.atan2(h - .3, w - .5)) * (1 if seed % 2 else -1)))
    for e in (-1, 1):                                                                     # rope handles on the ends
        u = e * (w / 2 + .03); s.t([(u, h * .66, -.3), (u + e * .1, h * .55, -.24), (u + e * .13, h * .5, 0), (u + e * .1, h * .55, .24), (u, h * .66, .3)], .035, CR(.45), 5)


def carton(a, x, y, z, w, h, d, yaw=0, seed=0, open_=False):
    """corrugated box: creased body, flaps that don't quite close, a tape strip, label, crushed corner"""
    rng = random.Random(seed + 40); s = Sub(a, x, y, z, yaw); b = rng.uniform(.5, .74)
    s.b((w, h, d), (0, h / 2, 0), CARD(b, seed), .035)
    s.b((w + .012, .025, d + .012), (0, h * .985, 0), CARD(b - .18), 0); s.b((w + .01, .02, d + .01), (0, .03, 0), CARD(b - .2), 0)
    for sg in (-1, 1):
        if open_: s.b((w - .03, .025, d * .46), (0, h + .13, sg * (d / 2 + d * .19)), CARD(b + .1), 0, (sg * 32, 0, 0)); s.b((w * .42, .025, d - .05), (sg * (w / 2 + w * .17), h + .12, 0), CARD(b + .06), 0, (0, 0, -sg * 36))
        else: s.b((w - .02, .022, d / 2 - .012), (0, h + .02, sg * d / 4), CARD(b + .08, 2), 0, (sg * rng.uniform(.6, 3.5), 0, 0))
    if open_: s.b((w - .12, .02, d - .12), (0, h - .06, 0), CARD(.16), 0)
    else:
        s.b((.16, .012, d + .02), (0, h + .045, 0), CR(.5), 0)
        s.b((.16, h * .3, .012), (0, h * .85, -d / 2 - .008), CR(.5), 0)
    s.b((w * .34, h * .26, .012), (-w * .22, h * .42, -d / 2 - .007), CR(.86), 0); s.b((w * .28, h * .03, .014), (-w * .22, h * .47, -d / 2 - .008), RB(.4), 0); s.b((w * .2, h * .03, .014), (-w * .25, h * .4, -d / 2 - .008), RB(.4), 0)


def ammo(a, x, y, z, yaw=0, seed=0, k=1.0):
    """steel ammunition tin: pressed sides, lipped lid, front clasp, folding handle, stencil bar"""
    s = Sub(a, x, y, z, yaw); w, h, d = .62 * k, .78 * k, 1.2 * k
    s.b((w, h, d), (0, h / 2, 0), OLV(.55, seed), .04); s.b((w + .07, .13 * k, d + .07), (0, h + .02, 0), OLV(.66, seed), .025)
    for sg in (-1, 1): s.b((.03, h * .5, d * .72), (sg * (w / 2 + .008), h * .46, 0), OLV(.68, seed), 0); s.b((.035, h * .32, d * .56), (sg * (w / 2 + .012), h * .46, 0), OLV(.44, seed), 0)
    s.b((w * .42, .34 * k, .05), (0, h * .84, -d / 2 - .03), OLV(.4), .01); s.t([(-w * .2, h * .95, -d / 2 - .06), (-w * .2, h * .72, -d / 2 - .09), (w * .2, h * .72, -d / 2 - .09), (w * .2, h * .95, -d / 2 - .06)], .018, ST(.6), 5)
    s.t([(0, h + .08, -d * .27), (0, h + .2, -d * .22), (0, h + .2, d * .22), (0, h + .08, d * .27)], .028, ST(.4), 5)
    s.b((w * .64, .05, .012), (0, h * .42, -d / 2 - .006), YE(.66), 0); s.b((w * .44, .05, .012), (0, h * .31, -d / 2 - .006), YE(.66), 0)
    chips(s, w, h, 0, h / 2, -d / 2, seed, 4, size=.07)


def jerry(a, x, y, z, yaw=0, seed=0, sh=None):
    """pressed jerry can: the X swaged into both faces, a welded seam, three-bar handle, hinged cap"""
    s = Sub(a, x, y, z, yaw); sh = sh or OLV(.52, seed); w, h, d = 1.0, 1.28, .46
    s.add(at(ngon_prism([(-w / 2, 0), (-w / 2, -h * .9), (-w * .38, -h), (w * .36, -h), (w / 2, -h * .86), (w / 2, 0)], -d / 2, d / 2, .05), (0, 0, 0), (90, 0, 0)), sh)
    s.b((w + .03, .03, .05), (0, .03, 0), ST(.3), 0)
    for sg in (-1, 1): s.b((.04, h * .84, .05), (sg * (w / 2 + .008), h * .44, 0), OLV(.36, seed), 0)
    for f in (-1, 1):
        for r in (-1, 1): s.b((math.hypot(w * .74, h * .62), .075, .035), (0, h * .46, f * (d / 2 + .01)), OLV(.7, seed), .008, (0, 0, r * 42))
        s.add(at(ring_tube(V(0, 0, 0), .17, .03, 12, 5, 'Z'), (0, h * .46, f * (d / 2 + .018))), OLV(.7, seed), True)
    for k in (-1, 0, 1): s.t([(-.3, h - .02, k * .11), (-.26, h + .16, k * .11), (.16, h + .16, k * .11), (.2, h - .02, k * .11)], .03, OLV(.46, seed), 5)
    s.c(.1, .12, (.38, h - .04, 0), ST(.42), 10); s.c(.12, .06, (.38, h + .08, 0), ST(.56), 10); s.b((.1, .05, .22), (.38, h + .15, .04), ST(.5), .01)
    chips(s, w, h * .9, 0, h * .46, -d / 2, seed + 5, 6, size=.08)


def tin(a, x, y, z, r, h, sh, yaw=0, seed=0, dent=False):
    """food tin: rolled rims top and bottom, beaded body, paper label with a band, lid ring"""
    s = Sub(a, x, y, z, yaw, 0, 0)
    s.add(lathe([(0, 0), (r, 0), (r * 1.04, .015), (r * 1.04, .04), (r * .97, .055), (r * .97, h - .055), (r * 1.04, h - .04), (r * 1.04, h - .012), (r * .95, h), (r * .9, h - .03), (0, h - .03)], 14), ST(.7), True)
    s.add(at(lathe([(r * .965, 0), (r * .99, .004), (r * .99, h * .72), (r * .965, h * .724)], 14), (0, h * .14, 0)), sh, True)
    s.add(at(lathe([(r * .98, 0), (r * 1.0, .003), (r * 1.0, h * .2), (r * .98, h * .203)], 14), (0, h * .4, 0)), CR(.84), True)


def bottle(a, x, y, z, seed=0):
    sh = S('teal', base=.4, up=.2, jit=0) if seed % 2 else S('laminate', base=.35, up=.2, jit=0)
    a.add(at(lathe([(0, 0), (.13, 0), (.14, .03), (.14, .42), (.1, .55), (.05, .62), (.05, .78), (.065, .79), (.065, .83), (0, .83)], 10), (x, y, z)), sh, True)
    a.add(at(lathe([(.138, 0), (.146, .003), (.146, .2), (.138, .203)], 10), (x, y + .12, z)), CR(.75), True)


def medkit(a, x, y, z, yaw=0):
    s = Sub(a, x, y, z, yaw)
    s.b((1.15, .34, .8), (0, .17, 0), CR(.82), .05); s.b((1.18, .035, .83), (0, .36, 0), CR(.4), 0); s.b((1.15, .28, .8), (0, .52, 0), CR(.88), .05)
    for q in ((.5, .14), (.14, .5)): s.b((q[0], .02, q[1]), (0, .665, 0), RE(.55), 0); s.b((q[0] * .6, q[1] * .6, .02), (0, .36, -.415), RE(.55), 0)
    for e in (-1, 1): s.b((.14, .2, .05), (e * .4, .36, -.42), ST(.66), .01)
    s.t([(-.2, .46, -.41), (-.2, .56, -.5), (.2, .56, -.5), (.2, .46, -.41)], .03, RB(.5), 5)


def barrel(a, x, z, sh, y=.3, seed=0, label=True):
    """55-gallon drum: rolled chimes, three swaged hoops, two bungs, bolt ring, a hazard label, rust at the rims"""
    pts = [(0, .05), (.76, .05), (.79, 0), (.86, .02), (.86, .09), (.82, .13)]
    for yy in (.62, 1.06, 1.94, 2.4): pts += [(.82, yy - .08), (.885, yy - .03), (.885, yy + .03), (.82, yy + .08)]
    pts += [(.82, 2.86), (.87, 2.9), (.87, 2.98), (.82, 3.01), (.78, 2.98), (.77, 2.9), (0, 2.9)]
    a.add(at(lathe(pts, 20), (x, y, z)), sh, True)
    for r0, yy, hh in ((.875, 2.885, .05), (.865, .03, .05)): a.add(at(lathe([(r0 - .01, 0), (r0 + .012, .008), (r0 + .012, hh), (r0 - .01, hh + .008)], 20), (x, y + yy, z)), RUST(.12), True)
    for u, v, r in ((.42, .2, .13), (-.46, -.24, .09)): a.c(r, .06, (x + u, y + 2.9, z + v), ST(.6), 10); a.b((r * 1.3, .05, .05), (x + u, y + 2.98, z + v), ST(.45), 0, (0, 30 + seed * 40, 0))
    rng = random.Random(seed + 2)
    if label:                                                                             # a curved label on the front, a torn corner
        bm = bmesh.new(); n = 6; R = .832
        col = []
        for i in range(n + 1):
            t = math.radians(-118 + i * 56 / n); col.append([bm.verts.new((x + math.cos(t) * R, y + yy, z + math.sin(t) * R)) for yy in (1.2, 1.82)])
        for i in range(n): bm.faces.new((col[i][0], col[i][1], col[i + 1][1], col[i + 1][0]))
        bm.normal_update()
        for f in bm.faces:
            c = f.calc_center_median();
            if f.normal.dot(V(c.x - x, 0, c.z - z)) < 0: f.normal_flip()
        a.add(bm, CR(.8))
        t = math.radians(-90); a.add(at(_fan([(-.2, -.2), (.2, -.2), (0, .18)], 0), (x, y + 1.5, z - .85)), YE(.7)); a.add(at(_fan([(-.025, -.12), (.025, -.12), (.04, .08), (-.04, .08)], 0), (x, y + 1.5, z - .857)), RB(.3))


def pallet(a, x, w=4.2):
    rng = random.Random(int(w * 10))
    for k in range(6):
        a.b((w + rng.uniform(-.08, .04), .075, .3), (x + rng.uniform(-.03, .03), .262, -.2 - k * .37), WD(rng.uniform(.42, .68), k), .012, (0, rng.uniform(-.9, .9), rng.uniform(-.4, .4)))
        for u in (-1, 0, 1): a.c(.028, .02, (x + u * (w / 2 - .2), .298, -.2 - k * .37), ST(.28), 5)
    for u in (-1, 0, 1):
        a.b((.28, .2, 2.15), (x + u * (w / 2 - .2), .13, -1.12), WD(.38, u + 2), .02)
    for k in range(3): a.b((w, .05, .32), (x, .025, -.25 - k * .88), WD(.4, k), 0)


def rope_coil(a, x, y, z, r=.36, n=4, sh=None):
    for k in range(n): a.add(at(ring_tube(V(0, 0, 0), r - .03 * (k % 2), .055, 16, 5, 'Y'), (x + .02 * (k % 2), y + .055 + k * .095, z)), sh or CR(.42, k), True)


def papers(a, x, y, z, n=5, seed=0, spread=.5):
    rng = random.Random(seed)
    for k in range(n):
        s = Sub(a, x + rng.uniform(-spread, spread), y + .006 + k * .006, z + rng.uniform(-spread, spread), rng.uniform(0, 180))
        s.b((.46, .006, .62), (0, 0, 0), CR(rng.uniform(.74, .95), k), 0)
        for j in range(4): s.b((.34 - .07 * (j == 3), .004, .02), (-.02, .005, .2 - j * .1), RB(.5), 0)


def mug(a, x, y, z, sh=None, yaw=0):
    s = Sub(a, x, y, z, yaw)
    s.add(lathe([(0, 0), (.12, 0), (.13, .02), (.13, .28), (.115, .285), (.11, .06), (0, .05)], 12), sh or GRN(.6), True)
    s.t([(.12, .23, 0), (.21, .22, 0), (.22, .1, 0), (.12, .07, 0)], .02, sh or GRN(.6), 5, False)


def lantern(a, x, y, z):
    a.add(at(lathe([(0, 0), (.24, 0), (.26, .04), (.26, .22), (.16, .3), (.14, .34)], 12), (x, y, z)), RE(.45), True)
    a.add(at(lathe([(.13, 0), (.19, .1), (.2, .24), (.13, .4)], 12), (x, y + .34, z)), CR(.9), True)
    a.add(at(lathe([(.16, 0), (.18, .05), (.1, .14), (.1, .2), (.13, .24), (0, .26)], 12), (x, y + .73, z)), RE(.45), True)
    for s in (-1, 1): a.t([(x + s * .22, y + .2, z), (x + s * .24, y + .5, z), (x + s * .14, y + .8, z)], .02, ST(.5), 5)
    a.t([(x - .14, y + .86, z), (x - .2, y + 1.1, z), (x, y + 1.24, z), (x + .2, y + 1.1, z), (x + .14, y + .86, z)], .014, ST(.6), 5)


def toolbox(a, x, y, z, yaw=0):
    s = Sub(a, x, y, z, yaw)
    s.b((1.5, .55, .7), (0, .28, 0), RE(.5), .03); s.add(at(prism_x([(-.35, .55), (.35, .55), (.16, .78), (-.16, .78)], -.75, .75), (0, 0, 0)), RE(.6))
    s.b((1.54, .035, .74), (0, .555, 0), RE(.28), 0)
    for e in (-1, 1): s.b((.14, .24, .04), (e * .48, .5, -.37), ST(.7), .01); s.t([(e * .34, .77, 0), (e * .3, .95, 0), (0, .95, 0)], .03, ST(.5), 6)
    chips(s, 1.5, .55, 0, .28, -.35, 4, 8, size=.07)


# ------------------------------------------------------------------ cloth
def cloth(a, rings, n=22, sub=5, fold=.04, seed=0, sh=None, close=(True, True), folds=7, yawed=None):
    """a hanging garment: rings = [(y, rx, rz, cx, cz)] lofted on a smooth curve, vertical folds that deepen to the hem and
    sideways creases; superelliptic section so it hangs flat like cloth, not like a pipe"""
    rng = random.Random(seed); ph = [rng.uniform(0, 6.28) for _ in range(4)]
    prof = []
    for i in range(len(rings) - 1):
        p0, p1, p2, p3 = rings[max(0, i - 1)], rings[i], rings[i + 1], rings[min(len(rings) - 1, i + 2)]
        for k in range(sub):
            t = k / sub; prof.append(tuple(.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in range(5)))
    prof.append(tuple(rings[-1])); bm = bmesh.new(); rows = []; y0, y1 = prof[0][0], prof[-1][0]
    for i, (y, rx, rz, cx, cz) in enumerate(prof):
        u = (y - y0) / ((y1 - y0) or 1); row = []
        for k in range(n):
            t = k * math.tau / n; c, s_ = math.cos(t), math.sin(t); e = .78
            px, pz = math.copysign(abs(c) ** e, c), math.copysign(abs(s_) ** e, s_)
            f = fold * ((.35 + .9 * u) * math.sin(folds * t + ph[0] + 1.6 * math.sin(u * 4 + ph[1])) + .55 * math.sin(u * 23 + 2.2 * math.sin(t * 2 + ph[2]) + ph[3]))
            row.append(bm.verts.new((cx + px * (rx + f), y + fold * .4 * math.sin(3 * t + ph[2]), cz + pz * (rz + f))))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n): bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
    for flag, r in ((close[0], rows[0]), (close[1], rows[-1])):
        if flag:
            c = bm.verts.new(sum((v.co for v in r), V(0, 0, 0)) / n)
            for k in range(n): bm.faces.new((c, r[k], r[(k + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); a.add(bm, sh, True)


def limb(a, pts, sh, n=12, sub=4, fold=.025, seed=0):
    """a sleeve: a tube along pts [(x, y, z, r)] with bunched creases across it"""
    rng = random.Random(seed); ph = rng.uniform(0, 6); out, rad = [], []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
        for k in range(sub):
            t = k / sub; q = [.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in range(4)]
            out.append(V(*q[:3])); rad.append(q[3] + fold * math.sin((i + t) * 5.3 + ph))
    out.append(V(*pts[-1][:3])); rad.append(pts[-1][3]); a.add(tube(out, rad, n, True, True), sh, True)


def gasmask(a, x, y, z, yaw=0, pitch=0):
    """full-face respirator: moulded face piece, two glass eyes in steel rims, side canisters, head straps"""
    s = Sub(a, x, y, z, yaw, pitch)
    s.add(at(sphere(.36, 16, 12), (0, 0, 0), (0, 0, 0)), RB(.55), True)
    s.add(at(lathe([(.0, 0), (.2, 0), (.22, .05), (.17, .16), (.12, .2), (0, .2)], 14), (0, -.17, -.28), FWD), RB(.42), True)
    for e in (-1, 1):
        s.add(at(ring_tube(V(0, 0, 0), .125, .03, 16, 6, 'Z'), (e * .155, .08, -.31), (0, e * 16, 0)), ST(.72), True)
        s.add(at(cyl(.12, .03, 16), (e * .155, .08, -.3), (-90, e * -16, 0)), S('glass', base=.3, up=.2, jit=0), True)
        s.add(at(lathe([(0, 0), (.17, 0), (.18, .03), (.18, .2), (.15, .24), (0, .24)], 14), (e * .27, -.24, -.2), (-90, e * -42, 0)), OLV(.5), True)
        for k in range(3): s.add(at(ring_tube(V(0, 0, 0), .182, .012, 14, 4, 'Y'), (e * (.27 + .038 + k * .03), -.24, -.245 - k * .036), (-90, e * -42, 0)), OLV(.36), True)
        s.t([(e * .33, .1, -.08), (e * .37, .16, .1), (e * .2, .3, .3)], .025, RB(.3), 5)
    s.t([(0, .34, -.1), (0, .4, .08), (0, .3, .28)], .03, RB(.3), 5)


def boots(a, x, z, sh, yaw=0):
    """a pair of rubber boots standing under the suit"""
    for e in (-1, 1):
        s = Sub(a, x + e * .28, 0, z, yaw + e * 9)
        s.b((.4, .09, .98), (0, .045, -.14), RB(.25), .03); s.b((.41, .05, .4), (0, .11, .12), RB(.25), 0)
        s.add(at(ngon_prism([(-.18, .3), (-.2, -.2), (-.17, -.5), (-.07, -.62), (.07, -.62), (.17, -.5), (.2, -.2), (.18, .3)], .09, .36, .05), (0, 0, 0)), sh)
        cloth(s, [(.28, .19, .24, 0, .08), (.7, .17, .19, 0, .12), (1.15, .2, .21, 0, .12)], 14, 3, .008, 3, sh, (True, False), 4)
        s.add(at(ring_tube(V(0, 0, 0), .2, .03, 14, 5, 'Y'), (0, 1.15, .12)), RB(.35), True); s.b((.34, .02, .34), (0, 1.05, .12), RB(.12), 0)


def hazmat(a, x, v=.56, seed=0):
    """a one-piece protective suit on a hanger: shoulders draped, a slumped hood with a visor, creased sleeves ending in
    taped gloves, a storm flap over the zip, waist belt, legs hanging empty; mask on the next hook, boots below"""
    y, z = 5.62, -.74; sk = lambda b=0: S('yellow', base=v, up=0, jit=0)   # one tone: a shade per face split the suit into camouflage
    a.t([(x, y + .22, -.5), (x, y + .34, z + .1), (x, y + .12, z), (x, y, z)], .03, ST(.75), 6)                                 # hook
    a.t([(x - .66, y - .3, z), (x - .1, y - .02, z), (x + .1, y - .02, z), (x + .66, y - .3, z)], .05, WD(.6), 7)              # hanger
    cloth(a, [(5.46, .16, .12, x, z), (5.36, .4, .17, x, z), (5.16, .68, .21, x, z - .02), (4.7, .68, .25, x, z - .03), (4.1, .65, .24, x, z - .03), (3.64, .58, .2, x, z), (3.3, .66, .25, x, z), (2.8, .69, .25, x, z)], 34, 6, .05, seed, sk(), (True, True), 9)   # body: flat, empty
    for e in (-1, 1):
        cloth(a, [(3.0, .34, .24, x + e * .33, z), (2.35, .33, .22, x + e * .36, z - .02), (1.75, .29, .2, x + e * (.35 + .03 * e), z + .02), (1.42, .31, .22, x + e * .37, z), (1.2, .3, .2, x + e * .38, z)], 22, 6, .045, seed + 3 + e, sk(-.03), (True, True), 7)   # legs, empty and creased
        lean = .05 * (e if seed % 2 else -e)
        limb(a, [(x + e * .38, 5.12, z, .13), (x + e * .62, 5.04, z, .19), (x + e * .79, 4.66, z - .03, .19), (x + e * (.85 + lean), 4.05, z - .07, .175), (x + e * (.87 + lean), 3.5, z - .13, .172), (x + e * (.86 + lean), 2.98, z - .19, .16)], sk(.02), 16, 6, .034, seed + e + 8)    # sleeves
        hx, hz = x + e * (.86 + lean), z - .2
        a.add(at(lathe([(.17, 0), (.185, .02), (.185, .17), (.17, .19)], 14), (hx, 2.86, hz)), ST(.62), True)                   # the tape at the cuff
        a.add(at(sphere(.17, 12, 8), (hx, 2.66, hz)), RB(.5), True)                                                             # glove: palm + hanging fingers
        for k in range(4): a.t([(hx + (k - 1.5) * .085, 2.6, hz), (hx + (k - 1.5) * .095, 2.42, hz - .02), (hx + (k - 1.5) * .085, 2.27 + .03 * abs(k - 1.5), hz - .06)], .048, RB(.5), 6)
        a.t([(hx - e * .13, 2.68, hz - .06), (hx - e * .2, 2.52, hz - .12), (hx - e * .17, 2.42, hz - .15)], .05, RB(.5), 6)
    # the hood folded forward off the collar, its clear visor and gasket
    cloth(a, [(5.28, .34, .2, x, z - .05), (5.48, .42, .3, x, z - .13), (5.72, .43, .34, x, z - .2), (5.95, .34, .3, x + .02, z - .23), (6.06, .12, .13, x + .03, z - .2)], 26, 6, .035, seed + 20, sk(.04), (False, True), 6)
    h = Sub(a, x, 5.64, z - .62, 0, 20)
    h.b((.56, .34, .04), (0, 0, 0), S('glass', base=.25, up=.2, jit=0), .02)
    for e in (-1, 1): h.b((.66, .06, .08), (0, e * .19, -.01), RB(.35), .02); h.b((.06, .44, .08), (e * .31, 0, -.01), RB(.35), .02); bolts(h, [(e * .31, g * .19, -.05) for g in (-1, 1)], None, .022)
    f = z - .29
    a.b((.17, 2.0, .045), (x + .06, 4.15, f - .02), sk(.14), .015, (1.5, 0, 0)); a.b((.03, 1.9, .05), (x - .05, 4.15, f - .015), RB(.4), 0, (1.5, 0, 0))     # storm flap, zip
    for k in range(5): a.c(.035, .03, (x + .06, 3.35 + k * .4, f - .04), ST(.75), 8, FWD)
    a.b((1.28, .15, .54), (x, 3.62, z - .01), RB(.42), .06); a.b((.26, .22, .05), (x - .24, 3.62, f - .05), ST(.68), .02)      # belt + buckle
    a.b((.42, .4, .06), (x + .36, 4.5, f - .03), sk(.1), .02); a.b((.44, .12, .07), (x + .36, 4.68, f - .04), sk(.18), .02)                                     # chest pocket
    a.c(.17, .02, (x - .34, 4.62, f - .02), RB(.3), 18, FWD); a.c(.15, .02, (x - .34, 4.62, f - .035), YE(.75), 18, FWD)                                      # trefoil patch
    for k in range(3):
        t = math.pi / 2 + k * math.tau / 3; pts = [(.04 * math.cos(t - .52), .04 * math.sin(t - .52)), (.13 * math.cos(t - .52), .13 * math.sin(t - .52)), (.135 * math.cos(t), .135 * math.sin(t)), (.13 * math.cos(t + .52), .13 * math.sin(t + .52)), (.04 * math.cos(t + .52), .04 * math.sin(t + .52))]
        a.add(at(_fan(pts, 0), (x - .34, 4.62, f - .06)), RB(.3))
    boots(a, x + .04, -.86, OLV(.34), 10 - 6 * (seed % 3))


def airtank(a, x, y, z, sh=None):
    """a breathing-air cylinder with its frame, straps, valve and hose"""
    a.add(at(lathe([(0, 0), (.22, .02), (.31, .12), (.32, .25), (.32, 1.7), (.28, 1.92), (.12, 2.06), (.1, 2.16), (0, 2.16)], 16), (x, y, z)), sh or YE(.6), True)
    for yy in (.5, 1.35): a.add(at(lathe([(.32, 0), (.34, .01), (.34, .13), (.32, .14)], 16), (x, y + yy, z)), RB(.4), True); a.b((.16, .18, .06), (x, y + yy + .07, z - .35), ST(.7), .01)
    a.c(.08, .16, (x, y + 2.14, z), BRS(.9), 8); a.add(at(ring_tube(V(0, 0, 0), .1, .03, 10, 5, 'Y'), (x, y + 2.36, z)), RE(.55), True)
    a.t([(x + .06, y + 2.22, z), (x + .34, y + 2.2, z - .08), (x + .44, y + 1.7, z - .2), (x + .38, y + .9, z - .28), (x + .2, y + .5, z - .38)], .04, RB(.45), 6)
    a.b((.5, .1, .4), (x, y + .03, z), ST(.35), .02)
