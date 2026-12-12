# Blackwell v2 landmarks (2026-12-10 user review: "doorways to new wings are small and not recognisable", "the garden
# entrance needs to be a main feature", "access to lower floors needs to be way more memorable"):
#   grand_arch   - the stone arch round the 12-wide garden opening off the hall (both faces) + its iron gate leaves
#   portal       - a lit stone frame round every 8-wide wing door (Last Stop double doors go in it in game)
#   descent      - the grand descent: a 12-wide stair from the rear corridor down to the generator hall
# Map frame = bw_plan's. Props are built front -Z, back on z 0 (wall props).
from bw_kit import *
import bw_plan as PN, bw_shell as SH, bw_hall as H
import bw_props_a as A, bw_props_b as Bp
from bw_place import *
import math

F2, BS = PN.F2, PN.BS
STONE = lambda b=.62, s=0: S('concrete', base=b, up=.1, jit=.03, seed=s)
IRON = lambda b=.3, s=0: S('iron', base=b, up=.18, jit=.04, seed=s)


def _b(P, size, loc, shd, bev=.04): P.add(at(box(size, bev), loc), shd)


# ------------------------------------------------------------------ the grand arch (garden entrance)
def grand_arch(W=12.0, Hh=12.0, cap=99.0, seed=0):
    """rusticated pilasters, a stepped arch head with a keystone and a cornice; nothing above `cap` (room ceiling)"""
    P = Prop('GrandArch_c%d' % int(min(cap, 99))); pw = 2.2; top = min(Hh + 3.4, cap - .2)
    for sx in (-1, 1):
        x = sx * (W / 2 + .35 + pw / 2)
        _b(P, (pw + .3, 1.4, 1.1), (x + sx * .15, .7, -.55), STONE(.5, seed))                                # plinth
        for k in range(int((Hh - 1.4) / 1.3)):                                                    # rusticated blocks
            y = 1.4 + k * 1.3; wk = pw if k % 2 else pw - .3
            _b(P, (wk, 1.18, .8), (x + sx * (pw - wk) / 2 * -1, y + .62, -.4), STONE(.6 + (k % 3) * .03, seed + k), .08)
        _b(P, (pw + .5, .6, 1.0), (x, Hh + .3, -.5), STONE(.66, seed))                            # impost / capital
    span = W + 2 * (.35 + pw)
    n = 9                                                                                         # voussoirs over the head
    for k in range(n):
        t = (k + .5) / n; xx = -W / 2 - .35 + t * (W + .7)
        rise = math.sin(t * math.pi) * min(1.6, top - Hh - 1.4)
        h = (top - Hh - .6) - rise * .4
        _b(P, (W / n - .08, max(.6, h), .9), (xx, Hh + .6 + h / 2, -.45), STONE(.58 + (k % 2) * .05, seed + 20 + k), .05)
    kh = top - Hh - .2
    _b(P, (1.4, kh, 1.2), (0, Hh + .1 + kh / 2, -.6), STONE(.7, seed))                             # keystone
    _b(P, (span + 1.0, .45, 1.3), (0, top - .22, -.65), STONE(.64, seed))                          # cornice
    return P


def gate_leaf(w=6.0, h=12.0, side=1, seed=0):
    """one wrought-iron gate leaf (hinge at local x 0, opening along +x*side), bars + rails + spear tips + scrolls"""
    P = Prop('GrandGate_%s' % ('R' if side > 0 else 'L')); sh = IRON(.28, seed)
    def x(u): return side * u
    for u in (.12, w - .12): _b(P, (.24, h, .24), (x(u), h / 2, 0), sh, .02)                       # stiles
    for y in (.4, h * .45, h - 2.2): _b(P, (w, .22, .2), (x(w / 2), y, 0), sh, .02)                # rails
    nb = int(w / .5)
    for k in range(1, nb):
        u = k * w / nb; P.add(at(cyl(.06, h - .5, 5), (x(u), .25, 0)), sh)
        P.add(at(cyl(.14, .5, 5, 0, .01), (x(u), h - .25, 0)), IRON(.4))                                  # spear tips
    for k in range(3):                                                                            # scroll rings in the frieze
        u = (k + .5) * w / 3; P.add(tube([V(x(u) + .55 * math.cos(t * math.tau / 12), h - 1.2 + .55 * math.sin(t * math.tau / 12), 0) for t in range(13)], .06, 4), IRON(.36))
    _b(P, (.4, 1.4, .1), (x(w - .5), h * .45, -.16), S('brass', base=.4))                          # latch plate
    return P


def arch_items():
    """the arch on both faces of the hall's east opening (z -24) + the gate leaves inside it (door hooks)"""
    it = []; a, W, Hh = -20.5, 12.0, 12.0
    p = H.wp('E', a, 0, .4); it.append(wall(grand_arch(W, Hh, 13.6, 1), (p.x, p.y, p.z), 'E', 'grand arch, hall face'))
    it.append(W_(grand_arch(W, Hh, PN.H1, 2), 'loggia', 'W', a, 0, .09, 'grand arch, loggia face'))
    for side, z in ((-1, a + W / 2 - .05), (1, a - W / 2 + .05)):                                  # hinge at each jamb, gate shut
        leaf = gate_leaf(W / 2 - .1, Hh - .3, 1, 7 + side)           # spear tips (h + .25) .05 under the head (R3.3)
        leaf.name = 'GrandGate_%s' % ('L' if side < 0 else 'R')
        it.append(Item(leaf, 'door', (35.0, 0, z), (0, 90 if side < 0 else -90, 0), 'garden gate leaf (Z2 door hook)'))
    for x in (31.0, 41.0):                                                                         # a lantern each side
        it.append(hang(A.pendant_globe(2.6), (x, PN.H1 if x > 36 else 14.6, a))); LIGHTS_add(('pendant', (x, 10.6, a)))
    return it


# ------------------------------------------------------------------ wing portals
def portal(W=8.0, Hh=9.5, cap=99.0, seed=0, gap=.8):
    """stone frame round a wing door: plinths, flat pilasters, a lintel with a keystone; a caged lamp sits above"""
    P = Prop('WingPortal_%d' % int(min(cap, 99))); pw = 1.1; top = min(Hh + 1.6, cap - .3)
    for sx in (-1, 1):
        x = sx * (W / 2 + gap + pw / 2)                         # clear of the shell's door architrave (jamb to W/2 + .7; at + .72
        # the rec / loggia frames read 5% inside it in the exporter clip check, 2026-12-12)
        _b(P, (pw + .1, 1.0, .7), (x + sx * .05, .5, -.35), STONE(.48, seed))
        _b(P, (pw, Hh - 1.0, .5), (x, 1.0 + (Hh - 1.0) / 2, -.25), STONE(.6, seed + 1), .06)
        for y in (3.0, 6.0): _b(P, (pw + .08, .12, .56), (x + sx * .04, y, -.28), STONE(.5))       # banding (flush with the inner edge: it reached .02 into the architrave)
    _b(P, (W + 2 * (gap + pw) + .3, top - Hh, .7), (0, Hh + (top - Hh) / 2, -.35), STONE(.62, seed + 2), .06)
    _b(P, (1.0, top - Hh + .3, .9), (0, Hh + (top - Hh) / 2 - .1, -.45), STONE(.72))                # keystone
    return P


def W_(P, rid, w, a, y=0.0, d=None, note=''):
    import bw_zones as BZ
    return BZ.W(P, rid, w, a, y, d, note)


def _side_rooms(d):
    x, z, w, y, hh, kind = d
    for (dx, dz, wa, wb) in ((0, 1.6, 'S', 'N'), (1.6, 0, 'W', 'E')):
        ra, rb = PN.room_at(x + dx + (.01 if dz else 0), z + dz + (.01 if dx else 0), y + 2), PN.room_at(x - dx + (.01 if dz else 0), z - dz + (.01 if dx else 0), y + 2)
        if ra is not rb and (ra or rb): return ((ra, wa), (rb, wb)), ('x' if dz else 'z')
    return (), None


def portal_items():
    """a lit stone portal on both faces of every wing door (8 wide: door / debris / chain) - recognisable from far off"""
    import bw_zones as BZ
    it = []
    for d in PN.DOORS:
        x, z, w, y, hh, kind = d
        if kind not in ('door', 'debris', 'chain') or abs(w - PN.DW) > .1: continue
        sides, ax = _side_rooms(d)
        a = x if ax == 'x' else z
        for (r, wl) in sides:
            if r is None: continue
            yy = y - PN.yfloor(r); cap = PN.ybox(r)[1] - y
            if r[0] == 'hall':
                hw = {'x': ('N' if z > 0 else 'S'), 'z': ('E' if x > 0 else 'W')}[ax]
                if hw in ('E', 'W'):                                        # the N doors sit by the return flights: lamp only
                    p = H.wp(hw, a, yy + .0, .4); it.append(wall(portal(w, hh, 99), (p.x, p.y, p.z), hw, 'wing portal'))
                q = H.wp(hw, a, yy + hh + 2.4, .5); it.append(wall(A.bulkhead_wall(), (q.x, q.y, q.z), hw))
                BZ.LIGHTS.append(('bulk', (q.x, q.y - .6, q.z)))
            else:
                it.append(BZ.W(portal(w, hh, cap, gap=.72 if r[0] == 'descent' else .8), r[0], wl, a, yy, .02, 'wing portal'))   # (descent: .8 put a plinth over the stair drop)
                if cap > hh + 3.4:
                    it.append(BZ.W(A.bulkhead_wall(), r[0], wl, a, yy + hh + 2.2, .02))
                    p = BZ.onw(r[0], wl, a, yy + hh + 1.6, .6); BZ.LIGHTS.append(('bulk', p))
    return it


# ------------------------------------------------------------------ the grand descent
def descent_items():
    it = []; x0, x1, z0, z1 = 73.0, 85.0, 49.0, 95.0
    P = Prop('GrandDescent')
    _b(P, (x1 - x0, 1.0, 4.0), ((x0 + x1) / 2, -.5, z0 + 2.0), SH.sh('terrazzo', .5), 0)          # top landing (F1)
    P.add(quad(x1 - x0, 4.0, 'y', .005, (x0 + x1) / 2, z0 + 2.0), SH.sh('terrazzo', .44))
    H._flight(P, x0, x1, 87.0, 51.0, BS, 0.0, 36, rail_sides=(-1, 1), solid=True, base=BS, panel_sides=(), cheap=True)
    it.append(static(P))
    # hazard bands on the top + bottom treads, and a row of caged lamps stepping down the east wall
    Hz = Prop('DescentBands')
    for (zz, yy) in ((51.6, .01), (86.4, BS + .01)):
        for k in range(12):
            Hz.add(quad(.9, .5, 'y', yy + .004, x0 + .5 + k, zz), S('paint', base=.82 if k % 2 else .18, up=0))
    it.append(static(Hz))
    for k in range(4):
        z = 56 + k * 9; y = 0.0 - (z - 51) * .5 + 8.5
        it.append(BZ_W(A.bulkhead_wall(), 'descent', 'E', z, y - BS, .02)); LIGHTS_add(('bulk', (84.4, y - .6, z)))
    it.append(hang(A.pendant_globe(6.0), ((x0 + x1) / 2, 14.0 - .1, 70.0))); LIGHTS_add(('pendant', ((x0 + x1) / 2, 7.4, 70.0)))
    it.append(hang(A.pendant_globe(4.0), ((x0 + x1) / 2, 14.0 - .1, 90.0))); LIGHTS_add(('pendant', ((x0 + x1) / 2, 9.4, 90.0)))
    it.append(hang(Bp.pipe_run(40, 33, 2), (73.8, 13.4, 72), 90))
    for (z, w_) in ((95.0, 'N'),):                                                               # lamp over the foot's door
        it.append(BZ_W(A.work_light(), 'descent', w_, 79.0, 12.0 - BS - 2.0, .02)) if False else None
    it.append(BZ_W(A.bulkhead_wall(), 'descent', 'W', 90.0, 10.6, .2)); LIGHTS_add(('amber', (73.6, BS + 10.0, 90.0)))
    return it


def BZ_W(*a, **k):
    import bw_zones as BZ
    return BZ.W(*a, **k)


def LIGHTS_add(l):
    import bw_zones as BZ
    BZ.LIGHTS.append(l)
