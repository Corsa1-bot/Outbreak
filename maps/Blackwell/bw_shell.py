# Blackwell room shells from bw_plan: walls with real openings, per-corridor style layers on the inner face, floors,
# ceilings, door + window trim, the brick facade skin where a wall faces outside (plinth, string course, eaves cornice,
# barred windows), slate roofs and the ground. One Prop per room: Shell_<id>.
from bw_kit import *
import bw_plan as PN
import math, random

T = 1.0                                   # each room owns 1 stud of every wall

# style: floor (ramp, base, pattern), low (ramp, base, top, kind), up (ramp, base), trim (ramp, base), ceil base, cornice, win
STY = {
    'work':    dict(floor=('concrete', .42, 'slab'), low=('brick', .46, 5.0, 'paint'), up=('paint', .5), trim=('oak', .32), ceil=.4, cornice=False),
    'adm':     dict(floor=('lino', .46, 'border'), low=('paint', .42, 4.6, 'tile'), up=('plaster', .66), trim=('oak', .36), ceil=.5, cornice=True),
    'day':     dict(floor=('oak', .36, 'boards'), low=('oak', .34, 3.4, 'panel'), up=('plaster', .6), trim=('oak', .4), ceil=.5, cornice=True),
    'porch':   dict(floor=('tile', .52, 'checker'), low=('brick', .5, 3.0, 'paint'), up=('paint', .74), trim=('paint', .82), ceil=.62, cornice=False, win=(3.0, 11.5, 6.0, 9.0)),
    'pharmc':  dict(floor=('lino', .52, 'border'), low=('tile', .78, 14.0, 'tile'), up=('tile', .78), trim=('steel', .5), ceil=.62, cornice=False),
    'pharm':   dict(floor=('lino', .5, 'plain'), low=('tile', .76, 6.0, 'tile'), up=('paint', .74), trim=('steel', .5), ceil=.6, cornice=False),
    'office':  dict(floor=('oak', .3, 'boards'), low=('oak', .3, 7.0, 'panel'), up=('plaster', .5), trim=('oak', .36), ceil=.42, cornice=True),
    'staff':   dict(floor=('lino', .42, 'plain'), low=('paint', .44, 4.6, 'paint'), up=('plaster', .62), trim=('oak', .36), ceil=.5, cornice=True),
    'chapel':  dict(floor=('oak', .32, 'boards'), low=('oak', .3, 4.4, 'panel'), up=('plaster', .64), trim=('oak', .36), ceil=.46, cornice=True, win=(5.0, 22.0, 5.0, 14.0)),
    'service': dict(floor=('concrete', .44, 'wet'), low=('brick', .44, 14.0, 'brick'), up=('brick', .44), trim=('iron', .4), ceil=.34, cornice=False),
    'laundry': dict(floor=('concrete', .48, 'wet'), low=('tile', .7, 6.0, 'tile'), up=('brick', .48), trim=('iron', .4), ceil=.4, cornice=False),
    'kitchen': dict(floor=('tile', .46, 'checker'), low=('tile', .74, 7.0, 'tile'), up=('plaster', .52), trim=('steel', .46), ceil=.42, cornice=False),
    'theatre': dict(floor=('terrazzo', .52, 'border'), low=('tile', .8, 8.0, 'tile'), up=('plaster', .6), trim=('steel', .5), ceil=.5, cornice=True, win=(6.0, 24.0, 6.0, 12.0)),
    'tile':    dict(floor=('tile', .5, 'checker'), low=('tile', .76, 7.0, 'tile'), up=('paint', .7), trim=('steel', .5), ceil=.56, cornice=False),
    'iso':     dict(floor=('concrete', .5, 'gutter'), low=('tile', .82, 14.0, 'tile'), up=('tile', .82), trim=('iron', .4), ceil=.58, cornice=False),
    'obs':     dict(floor=('lino', .36, 'plain'), low=('paint', .26, 4.6, 'paint'), up=('paint', .34), trim=('oak', .3), ceil=.34, cornice=False),
    'cell':    dict(floor=('canvas', .48, 'quilt'), low=('canvas', .58, 14.0, 'quilt'), up=('canvas', .58), trim=('canvas', .44), ceil=.5, cornice=False),
    'hydro':   dict(floor=('tile', .56, 'gutter'), low=('tile', .82, 9.0, 'tile'), up=('paint', .74), trim=('steel', .5), ceil=.58, cornice=False),
    'suite':   dict(floor=('tile', .62, 'checker'), low=('tile', .84, 9.0, 'tile'), up=('plaster', .66), trim=('paint', .4), ceil=.56, cornice=True, band=True),
    'wardA':   dict(floor=('lino', .5, 'border'), low=('paint', .5, 4.6, 'paint'), up=('paint', .76), trim=('paint', .36), ceil=.6, cornice=False),
    'wardrm':  dict(floor=('lino', .46, 'plain'), low=('paint', .5, 4.6, 'paint'), up=('paint', .74), trim=('paint', .36), ceil=.58, cornice=False),
    'wardB':   dict(floor=('oak', .36, 'boards'), low=('oak', .34, 4.0, 'panel'), up=('plaster', .5, 'paper'), trim=('oak', .36), ceil=.44, cornice=True),
    'docs':    dict(floor=('oak', .28, 'runner'), low=('oak', .3, 8.0, 'panel'), up=('plaster', .48), trim=('oak', .36), ceil=.4, cornice=True),
    'morgue':  dict(floor=('tile', .46, 'gutter'), low=('tile', .7, 7.0, 'tile'), up=('concrete', .5), trim=('steel', .46), ceil=.4, cornice=False),
    'gen':     dict(floor=('concrete', .4, 'wet'), low=('concrete', .46, 12.0, 'paint'), up=('concrete', .46), trim=('iron', .4), ceil=.36, cornice=False),
    'tunnel':  dict(floor=('concrete', .38, 'slab'), low=('brick', .38, 12.0, 'brick'), up=('brick', .38), trim=('iron', .36), ceil=.3, cornice=False),
    'descent': dict(floor=('tile', .44, 'slab'), low=('tile', .72, 7.0, 'tile'), up=('brick', .5), trim=('steel', .46), ceil=.4, cornice=False),
    'subb':    dict(floor=('concrete', .32, 'slab'), low=('concrete', .38, 30.0, 'paint'), up=('concrete', .38), trim=('iron', .36), ceil=.26, cornice=False),
}
STY['hall'] = dict(STY['office'])
NO_AUTO_WIN = {'descent', 'cell', 'obs', 'service', 'tunnel', 'subb', 'morgue', 'gen', 'iso', 'docs', 'suite'}
BRICK = lambda b=.5, s=0: S('brick', base=b, up=.08, jit=.05, seed=s)
STONE = lambda b=.66, s=0: S('concrete', base=b, up=.1, jit=.03, seed=s)
SLATE = lambda b=.42, s=0: S('iron', base=b, up=.12, jit=.05, seed=s)


def sh(ramp, base, s=0, jit=.03): return S(ramp, base=base, up=.06, jit=jit, seed=s)


# ------------------------------------------------------------------ side frames
class Side:
    def __init__(s, r, w):
        s.r, s.w = r, w; x0, x1, z0, z1 = r[1:5]
        s.ax = 'x' if w in 'SN' else 'z'
        s.line = {'S': z0, 'N': z1, 'W': x0, 'E': x1}[w]
        s.n = 1 if w in 'SW' else -1
        s.inner = s.line + s.n * T
        s.A = (x0, x1) if s.ax == 'x' else (z0, z1)
        s.Ai = (s.A[0] + T, s.A[1] - T)

    def p(s, a, y, d=0.0):
        c = s.inner + s.n * d
        return V(a, y, c) if s.ax == 'x' else V(c, y, a)

    def box(s, P, a0, a1, y0, y1, d0, d1, shd, bev=0.0):
        if a1 - a0 < .02 or y1 - y0 < .02: return
        lo, hi = min(d0, d1), max(d0, d1); c = s.p((a0 + a1) / 2, (y0 + y1) / 2, (lo + hi) / 2)
        size = (a1 - a0, y1 - y0, hi - lo) if s.ax == 'x' else (hi - lo, y1 - y0, a1 - a0)
        P.add(at(box(size, bev), c), shd)

    def prism(s, P, prof, a0, a1, shd):
        if a1 - a0 < .05: return
        pts = [(s.inner + s.n * d, y) for d, y in prof]
        P.add(prism_x(pts, a0, a1) if s.ax == 'x' else prism_z(pts, a0, a1), shd)

    def quad(s, P, a0, a1, y0, y1, d, shd):
        bm = bmesh.new(); vs = [bm.verts.new(s.p(a, y, d)) for a, y in ((a0, y0), (a1, y0), (a1, y1), (a0, y1))]
        f = bm.faces.new(vs); f.normal_update()
        nrm = V(0, 0, s.n) if s.ax == 'x' else V(s.n, 0, 0)
        if f.normal.dot(nrm) < 0: f.normal_flip()
        P.add(bm, shd)


def gaps(a0, a1, cuts):
    spans, x = [], a0
    for c0, c1 in sorted(cuts):
        if c0 > x: spans.append((x, c0))
        x = max(x, c1)
    if x < a1: spans.append((x, a1))
    return spans


def openings(sd):
    """[(a0, a1, y0, y1, kind, src)] cut in this side, absolute y"""
    r = sd.r; lo, hi = PN.ybox(r); out = []
    for d in PN.DOORS:
        x, z, w, y, hh, kind = d
        a, c = (x, z) if sd.ax == 'x' else (z, x)
        if abs(c - sd.line) < 1.1 and sd.A[0] < a < sd.A[1] and lo - .5 <= y <= hi - 2:
            if kind == 'board': continue
            out.append((a - w / 2, a + w / 2, y, y + hh, kind, d))
    for wd in PN.WINDOWS:
        x, z, w, s0, s1, y, kind = wd
        a, c = (x, z) if sd.ax == 'x' else (z, x)
        if abs(c - sd.line) < 1.1 and sd.A[0] < a < sd.A[1] and lo - .5 <= y <= hi - 2:
            out.append((a - w / 2, a + w / 2, y + s0, y + s1, kind, wd))
    return out


def exterior_spans(sd, y0, y1):
    """spans of this side (centre-line range) with nothing on the other side between y0 and y1"""
    out, cur = [], None; a = sd.A[0]; ym = (y0 + y1) / 2
    while a < sd.A[1] - 1e-6:
        b = min(a + 1.0, sd.A[1]); m = (a + b) / 2
        q = sd.line - sd.n * 1.5
        x, z = (m, q) if sd.ax == 'x' else (q, m)
        ext = PN.room_at(x, z, ym, skip=sd.r[0]) is None and not (sd.r[0] != 'hall' and _in_hall(x, z, ym))
        if ext:
            cur = (cur[0], b) if cur else (a, b)
        elif cur: out.append(cur); cur = None
        a = b
    if cur: out.append(cur)
    return out


def _in_hall(x, z, y): return -36 < x < 36 and -32 < z < 36 and 0 <= y <= 50


def _outer_corner(sd, a, k, ym):
    """1.0 if span end a (k 0 = start, 1 = end) is an outer corner of the building at height ym (nothing beyond it)"""
    if abs(a - sd.A[k]) > .01: return 0.0
    aa = a - 1.5 if k == 0 else a + 1.5; q = sd.line - sd.n * 1.5
    x, z = (aa, q) if sd.ax == 'x' else (q, aa)
    return 1.0 if PN.room_at(x, z, ym, skip=sd.r[0]) is None and not (sd.r[0] != 'hall' and _in_hall(x, z, ym)) else 0.0


# ------------------------------------------------------------------ one wall side
def wall_side(P, sd, st, rng, auto_wins, skin_only=False):
    r = sd.r; lo, hi = PN.ybox(r); sloped = isinstance(r[5], tuple)
    yb, yt = lo - 1.0, hi + 2.0
    if sloped and sd.ax == 'z':                       # tunnel side walls follow the slope
        (ya, yb_), h = r[5], r[6]; za, zb = sd.A
        P.add(hull([sd.p(z, y, d) for (z, y) in ((za, ya - 1), (zb, yb_ - 1), (zb, yb_ + h + 1), (za, ya + h + 1)) for d in (-T, 0)]), sh('brick', .38))
        for k in range(1, int((zb - za) / 2)):                  # brick courses as darker lines
            pass
        return
    ops = openings(sd) + auto_wins
    # storey bands for the outside test: one per 16-stud storey
    edges = [yb] + [lo + 16 * k for k in range(1, 8) if lo + 16 * k < yt - .5] + [yt]
    bands = list(zip(edges, edges[1:]))
    ext = [(bb, exterior_spans(sd, bb[0] + 1, bb[1] - 1)) for bb in bands] if (hi > 0 and not sloped) else []
    ys = sorted({yb, yt} | {y for o in ops for y in (o[2], o[3]) if yb < y < yt} | {bb[1] for bb in bands})
    up = STY[r[7]]['up']
    # z-fight gate (user 2026-12-12): no two boxes may share a face. W/E bodies stop at the S/N bodies (the corner block
    # was built twice), and a wall stops under the floor slab of a room stacked on it (its top sat in that floor).
    b0_, b1_ = (sd.A[0] + T, sd.A[1] - T) if sd.ax == 'z' else sd.A
    caps_b, caps_s = _caps(sd, hi, -T / 2), _caps(sd, hi, -1.5 * T)
    for y0, y1 in zip(ys, ys[1:]):
        cuts = [(o[0], o[1]) for o in ops if o[2] < y1 - 1e-3 and o[3] > y0 + 1e-3]
        for a0, a1 in gaps(sd.A[0], sd.A[1], cuts):
            if not skin_only:
                for c0, c1, top in _capped(max(a0, b0_), min(a1, b1_), caps_b):
                    if y0 < top - .02: sd.box(P, c0, c1, y0, min(y1, top), -T, 0, sh(up[0], up[1] * .92, int(y0)))
            for (b0, b1), spans in ext:                                       # brick skin outside
                if not (b0 <= y0 + 1e-3 and y1 <= b1 + 1e-3): continue
                for e0, e1 in spans:
                    s0, s1 = max(a0, e0), min(a1, e1)
                    if sd.ax == 'x':                          # S/N skin fills the outer corner square (review r9: a 1x1 notch
                        ym_ = (b0 + b1) / 2                   # up every outer corner, a pocket under the cornice)
                        s0 -= T * _outer_corner(sd, s0, 0, ym_); s1 += T * _outer_corner(sd, s1, 1, ym_)
                    for c0, c1, top in _capped(s0, s1, caps_s):
                        if c1 - c0 > .01 and y0 < top - .02: sd.box(P, c0, c1, y0, min(y1, top), -2 * T, -T, BRICK(.5, int(c0 / 7)))
    if not skin_only:
        _inner_layers(P, sd, st, ops, lo, hi, rng)
        _trim(P, sd, st, ops, lo, hi, ext)
    for (b0, b1), spans in ext:
        _facade(P, sd, spans, b0, b1, ops, lo, hi, r)


def _caps(sd, hi, d):
    """[(a0, a1, top)]: where another room's floor sits within this wall's 2-stud run above the ceiling, the wall at
    depth d stops at that room's slab bottom (lo - 1), so its top is not a second face in that floor"""
    out = []; a = sd.A[0]
    while a < sd.A[1] - 1e-6:
        b = min(a + .5, sd.A[1]); m = (a + b) / 2; q = sd.inner + sd.n * d
        x, z = (m, q) if sd.ax == 'x' else (q, m); top = None
        for u in PN.ROOMS:
            if u[0] == sd.r[0] or isinstance(u[5], tuple): continue
            ulo = PN.ybox(u)[0]
            if u[1] < x < u[2] and u[3] < z < u[4] and hi < ulo <= hi + 2.01: top = min(top or 1e9, ulo - 1.0)
        if top is not None:
            if out and out[-1][2] == top and abs(out[-1][1] - a) < 1e-6: out[-1] = (out[-1][0], b, top)
            else: out.append((a, b, top))
        a = b
    return out


def _capped(a0, a1, caps):
    """split [a0, a1] by the cap spans: [(c0, c1, top)] (top 1e9 = uncapped)"""
    if a1 - a0 < .02: return []
    out, x = [], a0
    for c0, c1, top in caps:
        if c1 <= x or c0 >= a1: continue
        if c0 > x: out.append((x, c0, 1e9))
        out.append((max(x, c0), min(a1, c1), top)); x = min(a1, c1)
    if x < a1: out.append((x, a1, 1e9))
    return [o for o in out if o[1] - o[0] > .02]


def _inner_layers(P, sd, st, ops, lo, hi, rng):
    r = sd.r; low = st['low']; up = st['up']; top_low = min(lo + low[2], hi)
    kind = low[3]
    LD = {'panel': .12, 'quilt': .3, 'tile': .08, 'brick': .08}.get(kind, .04)        # the low layer's depth
    ai0, ai1 = sd.Ai
    if sd.ax == 'z': ai0, ai1 = ai0 + LD, ai1 - LD       # W/E layers butt into the S/N layers (z-fight: no shared corner)
    if isinstance(r[5], tuple): return                    # tunnels: bare brick body only + a skirting
    floor_y = lo
    def spans_at(y0, y1, pad=0.0):
        cuts = [(o[0] - pad - (JP if o[4] in DOORISH else 0), o[1] + pad + (JP if o[4] in DOORISH else 0)) for o in ops if o[2] < y1 and o[3] > y0]
        return [(a0, a1) for a0, a1 in gaps(ai0, ai1, cuts) if a1 - a0 > .4]
    # lower zone (dado / tile / paint band / quilt), in height bands split at window sills / heads: under a window the
    # dado and skirting run on (they were cut floor to rail, leaving a bare plaster slot under every window: r9 review)
    cuts_y = sorted({floor_y, top_low} | {y for o in ops for y in (o[2], o[3]) if floor_y + .05 < y < top_low - .05})
    for y0, y1 in zip(cuts_y, cuts_y[1:]):
        for a0, a1 in spans_at(y0 + .01, y1 - .01):
            if kind == 'panel':
                sd.box(P, a0, a1, y0, y1, 0, .12, sh(low[0], low[1], int(a0)))
                f0, f1 = max(y0, floor_y + 1.0), min(y1, top_low - .7)
                if f1 - f0 > .5:
                    nb = max(1, int((a1 - a0) / 3.6)); bw = (a1 - a0) / nb
                    for k in range(nb):
                        c = a0 + (k + .5) * bw
                        sd.quad(P, c - bw / 2 + .4, c + bw / 2 - .4, f0, f1, .16, sh(low[0], low[1] + .1, k))   # raised panel face (.04 proud)
            elif kind == 'quilt':
                sd.box(P, a0, a1, y0, y1, 0, .3, sh(low[0], low[1], int(a0)))
                for y in range(int(floor_y) + 2, int(top_low), 2):
                    if y0 < y < y1: sd.quad(P, a0, a1, y - .06, y + .06, .34, sh(low[0], low[1] - .14))
                a = a0 + 1.5
                while a < a1 - .5:
                    sd.quad(P, a - .06, a + .06, max(y0, floor_y + .4), min(y1, top_low - .4), .38, sh(low[0], low[1] - .14)); a += 2.0
            else:
                d = .08 if kind in ('tile', 'brick') else .04
                sd.box(P, a0, a1, y0, y1, 0, d, sh(low[0], low[1], int(a0)))
                if kind == 'tile':                                 # joint lines every 1 (horizontal) + a cap row
                    for y in range(int(floor_y) + 1, int(top_low)):
                        if y0 < y < y1: sd.quad(P, a0, a1, y - .03, y + .03, d + .04, sh(low[0], low[1] - .2))
                if kind == 'brick':
                    for y in [floor_y + .7 * i for i in range(1, int((top_low - floor_y) / .7))]:
                        if y0 < y < y1: sd.quad(P, a0, a1, y - .04, y + .04, d + .04, sh(low[0], low[1] - .16))
    # rail + skirting stop behind wall-backed kit fixtures (the shared gunsmith bench: its pegboard sat 0.21 into the rail)
    fx = [(a0, a1) for (rid, w, a0, a1) in PN.FIXTURE_CUTS if rid == r[0] and w == sd.w]
    def spans_at(y0, y1, pad=0.0, _s=spans_at):
        out = []
        for a0, a1 in _s(y0, y1, pad):
            cut = [(max(a0, c0), min(a1, c1)) for c0, c1 in fx if c1 > a0 and c0 < a1]
            out += [(b0, b1) for b0, b1 in gaps(a0, a1, cut) if b1 - b0 > .4]
        return out
    for c0, c1 in fx:                                  # behind the fixture the face stays on the low layer's plane (d .04)
        if top_low < lo + 8.6: sd.box(P, c0, c1, top_low, lo + 8.6, 0, .04, sh(up[0], up[1] * .92))   # up to its 8.5 top: flush
    if top_low < hi - .5 and kind != 'quilt':
        for a0, a1 in spans_at(top_low - .1, top_low + .3):
            sd.prism(P, [(0, top_low - .1), (.22, top_low - .05), (.26, top_low + .2), (0, top_low + .3)], a0, a1, sh(*STY[r[7]]['trim']))  # rail / cap
    for a0, a1 in spans_at(floor_y, floor_y + .7):
        sd.prism(P, [(0, floor_y), (.25, floor_y), (.25, floor_y + .6), (0, floor_y + .7)], a0, a1, sh(st['trim'][0], st['trim'][1] - .08))  # skirting
    if st.get('band'):                                          # green tile band in the suite
        for a0, a1 in spans_at(lo + 5, lo + 6):
            sd.box(P, a0, a1, lo + 5.0, lo + 5.8, .08, .16, sh('paint', .45))
    if len(up) > 2 and up[2] == 'paper':                         # Ward B: faded wallpaper stripes
        for a0, a1 in spans_at(top_low, hi - 1):
            a = a0 + .6
            while a < a1 - .3:
                sd.quad(P, a - .12, a + .12, top_low + .35, hi - 1.6, .04, sh('plaster', up[1] - .1)); a += 1.4
    if st['cornice'] and hi - lo < 20:
        for a0, a1 in spans_at(hi - 1.4, hi, .3):
            sd.prism(P, [(0, hi - 1.5), (.25, hi - 1.35), (.35, hi - 1.0), (.8, hi - .6), (1.0, hi), (0, hi)], a0, a1, sh('plaster', .72))
    elif st['cornice']:
        for yy in (lo + 15.0, hi):
            for a0, a1 in spans_at(yy - 1.4, yy, .3):
                sd.prism(P, [(0, yy - 1.5), (.3, yy - 1.3), (.9, yy - .6), (1.1, yy), (0, yy)], a0, a1, sh('plaster', .72))
    # no wall stains: every lobed dark mark on a wall read as a bat in review (user complaint, twice). Grime lives on floors.


_DONE = set()
DOORISH = ('door', 'open', 'chain', 'debris', 'cell', 'front', 'power')
JP = .17                                                  # layers run .17 into a door jamb (their end was on its face)


def _trim(P, sd, st, ops, lo, hi, ext):
    tr = st['trim']; dj = .44 if st['low'][3] == 'quilt' else .28          # jambs stand proud of the low layer
    for (a0, a1, y0, y1, kind, src) in ops:
        if kind in DOORISH:
            j = .35 if kind != 'cell' else .5
            if kind == 'door' and a1 - a0 > 10:                 # the grand arch brings its own stone surround (bw_v2)
                sd.box(P, a0, a1, y0 - .02, y0 + .05, -T, 0, S('iron', base=.42, up=0)); continue
            for a in (a0 - j, a1 + j):
                sd.box(P, a - j, a + j, y0, y1 + .2, 0, dj, sh(tr[0], tr[1]))
            # head: .05 under the soffit line and .05 past the jambs (it shared both faces with them + the wall layer)
            sd.box(P, a0 - 2 * j - .05, a1 + 2 * j + .05, y1 - .05, y1 + .7, 0, dj + .04, sh(tr[0], tr[1] + .06))
            sd.box(P, a0, a1, y0 - .02, y0 + .05, -T, 0, S('iron', base=.42, up=0))            # threshold strip (own half)
        else:                                       # windows: sill inside, reveal liner; glass / bars only once (dedupe)
            sd.box(P, a0 - .4, a1 + .4, y0 - .35, y0 + .05, -T, .4, STONE(.7))      # .05 over the opening floor (z-fight)
            key = src
            if key in _DONE: continue
            _DONE.add(key)
            nb = max(3, int((a1 - a0) / 1.2))
            if kind in ('win', 'hallwin', 'auto'):
                sd.box(P, a0, a1, y0, y1, -T - .05, -T + .05, S('glass', base=.32, up=.12, jit=0))      # dark pane
                for k in range(1, nb):
                    a = a0 + k * (a1 - a0) / nb
                    P.add(tube([sd.p(a, y0, -T - .55), sd.p(a, y1, -T - .55)], .1, 4, False, False), S('iron', base=.58))   # lighter than the pane, or they vanish
                for y in (y0 + (y1 - y0) / 3, y0 + 2 * (y1 - y0) / 3):
                    sd.box(P, a0 - .1, a1 + .1, y - .07, y + .07, -T - .62, -T + .1, S('iron', base=.55))   # ends buried in the reveal
            elif kind == 'obs':
                sd.box(P, a0, a1, y0, y1, -T - .04, -T + .04, S('glass', base=.4, up=.15, jit=0))
                for dd, sg in ((-T - .06, -1), (-T + .06, 1)):          # wire grid: one face per side of the glass
                    q = lambda b0_, b1_, c0_, c1_: _quad_side(P, sd, b0_, b1_, c0_, c1_, dd, sg, S('steel', base=.5))
                    for k in range(1, nb):
                        a = a0 + k * (a1 - a0) / nb; q(a - .03, a + .03, y0, y1)
                    for y in [y0 + .9 * i for i in range(1, int((y1 - y0) / .9))]: q(a0, a1, y - .03, y + .03)


def _quad_side(P, sd, a0, a1, y0, y1, d, sg, shd):
    """a quad on the wall plane at depth d facing sg (+1 = into the room)"""
    bm = bmesh.new(); vs = [bm.verts.new(sd.p(a, y, d)) for a, y in ((a0, y0), (a1, y0), (a1, y1), (a0, y1))]
    f = bm.faces.new(vs); f.normal_update()
    nrm = (V(0, 0, sd.n) if sd.ax == 'x' else V(sd.n, 0, 0)) * sg
    if f.normal.dot(nrm) < 0: f.normal_flip()
    P.add(bm, shd)


def _facade(P, sd, spans, b0, b1, ops, lo, hi, r):
    """outside face (d -2 .. -2.4): stone plinth, string course at the slab, cornice + eaves at the top of the wall,
    stone sills + lintels on the windows"""
    ym = (b0 + b1) / 2
    def corner(a, k): return _outer_corner(sd, a, k, ym)
    # bands wrap outer corners (review r8: the eaves cornice was notched and the string course stopped short at every
    # corner): S/N run over the corner square (T) plus their own depth, W/E stop on the S/N skin's face (a butt joint,
    # no overlap = no coplanar faces); where a span meets a neighbour's wall the bands stop flush (no poke into it)
    SN = sd.ax == 'x'
    for e0, e1 in spans:
        k0, k1 = corner(e0, 0), corner(e1, 1)
        def ext(depth): return (e0 - k0 * (T + (depth if SN else 0)), e1 + k1 * (T + (depth if SN else 0)))
        if b0 < lo + 1 and lo < 1:                            # plinth (ground storey), cut at ground-level doors (no kerb)
            cuts = sorted((a0, a1) for (a0, a1, y0, y1, kind, src) in ops if y0 < lo + 1 and kind in ('door', 'debris', 'open', 'chain', 'front'))
            c, end = ext(.35)
            for a0, a1 in cuts:
                if a1 <= c or a0 >= end: continue
                if a0 > c: sd.box(P, c, a0, -1.0, lo + 1.4, -2 * T - .35, -2 * T, STONE(.56))
                c = max(c, a1)
            if c < end: sd.box(P, c, end, -1.0, lo + 1.4, -2 * T - .35, -2 * T, STONE(.56))
        sd.box(P, *ext(.3), b1 - 1.0, b1, -2 * T - .3, -2 * T, STONE(.64))                   # string course / eaves band
        sd.prism(P, [(-2 * T, b1 - .2), (-2 * T - .9, b1 - .05), (-2 * T - .9, b1 + .35), (-2 * T, b1 + .4)], *ext(.9), STONE(.6)) if b1 >= hi + 1 else None
    for (a0, a1, y0, y1, kind, src) in ops:
        if not any(e0 - .1 <= a0 and a1 <= e1 + .1 for e0, e1 in spans) or not (b0 <= y0 < b1): continue
        if kind in ('win', 'auto', 'hallwin', 'zwin'):
            sd.box(P, a0 - .5, a1 + .5, y0 - .45, y0, -2 * T - .5, -2 * T, STONE(.68))                  # sill
            sd.box(P, a0 - .7, a1 + .7, y1, y1 + 1.0, -2 * T - .25, -2 * T, STONE(.64))                  # lintel
            sd.box(P, (a0 + a1) / 2 - .4, (a0 + a1) / 2 + .4, y1 - .06, y1 + 1.3, -2 * T - .4, -2 * T, STONE(.72))  # keystone (.06 under the lintel)
        elif kind in ('door', 'debris', 'open', 'chain', 'front'):
            sd.box(P, a0 - 1, a1 + 1, y1, y1 + 1.2, -2 * T - .35, -2 * T, STONE(.66))


def auto_windows(sd, st):
    """barred windows on the facade every ~14 studs where the wall faces outside"""
    r = sd.r; lo, hi = PN.ybox(r)
    if r[7] in NO_AUTO_WIN or lo < 0 or isinstance(r[5], tuple): return []
    s0, s1, w, step = st.get('win', (3.5, 11.0, 4.5, 14.0))
    ops = openings(sd); out = []
    for e0, e1 in exterior_spans(sd, lo + 2, lo + 12):
        n = int((e1 - e0 - 4) / step)
        if n < 1: continue
        pad = (e1 - e0 - n * step) / 2 + step / 2
        for k in range(n):
            a = e0 + pad + k * step
            if any(o[0] - 3 < a < o[1] + 3 for o in ops if o[2] < lo + s1 and o[3] > lo + s0): continue
            if a - w / 2 < sd.A[0] + 2 or a + w / 2 > sd.A[1] - 2: continue
            nw = PN.NOWIN.get((r[0], sd.w))
            if nw and nw[0] <= a <= nw[1]: continue
            x, z = (a, sd.line) if sd.ax == 'x' else (sd.line, a)
            out.append((a - w / 2, a + w / 2, lo + s0, lo + s1, 'auto', ('auto', round(x, 1), round(z, 1), lo)))
    return out


# ------------------------------------------------------------------ floors + ceilings
def floor_ceiling(P, r, st, holes=()):
    x0, x1, z0, z1 = r[1] + T, r[2] - T, r[3] + T, r[4] - T
    fr, fb, pat = st['floor']; lo, hi = PN.ybox(r)
    if isinstance(r[5], tuple):                          # ramp (chute) or steps (steam stair)
        ya, yb = r[5]; za, zb = z0 - T, z1 + T
        if r[0] == 'stA':
            n = 24; dz = (zb - za) / n; dy = (yb - ya) / n
            for k in range(n):
                y = ya + (k + 1) * dy if dy > 0 else ya + k * dy
                P.add(at(box((x1 - x0, .8, dz + .02), 0), ((x0 + x1) / 2, y - .4, za + (k + .5) * dz)), sh('concrete', .44 + (k % 2) * .03, k))
        else:
            P.add(hull([V(x, y + o, z) for x in (x0, x1) for (z, y) in ((za, ya), (zb, yb)) for o in (0, -1)]), sh('tile', .46))
            for k in range(1, int((zb - za) / 2)):                 # cleats on the chute slope
                z = za + k * 2; y = ya + (yb - ya) * (z - za) / (zb - za)
                P.add(at(box((x1 - x0 - 1, .12, .2), 0), ((x0 + x1) / 2, y + .05, z)), S('iron', base=.36))
        P.add(hull([V(x, y + r[6] + o, z) for x in (x0 - T + .06, x1 + T - .06) for (z, y) in ((za, ya), (zb, yb)) for o in (0, 1)]), sh('concrete', .3))
        return
    rects = _subtract((x0, x1, z0, z1), holes)
    for (a0, a1, c0, c1) in rects:
        P.add(at(box((a1 - a0, 1.0, c1 - c0), 0), ((a0 + a1) / 2, lo - .5, (c0 + c1) / 2)), sh(fr, fb))
    y = lo + .04; rng = random.Random(sum(map(ord, r[0])))     # overlays .04 over the slab, grime .04 over them (z-fight gate)
    if pat == 'checker':
        for i in range(int((x1 - x0) / 3)):
            for j in range(int((z1 - z0) / 3)):
                if (i + j) % 2: continue
                cx, cz = x0 + 1.5 + i * 3, z0 + 1.5 + j * 3
                if any(h[0] - 1.5 < cx < h[1] + 1.5 and h[2] - 1.5 < cz < h[3] + 1.5 for h in holes): continue
                P.add(quad(3, 3, 'y', y, cx, cz), sh(fr, fb - .14, 0, 0))
    elif pat == 'boards':
        along_x = (x1 - x0) > (z1 - z0)
        if along_x:
            for z in [z0 + .9 * k for k in range(1, int((z1 - z0) / .9))]: P.add(quad(x1 - x0, .05, 'y', y, (x0 + x1) / 2, z), sh(fr, fb - .12, 0, 0))
        else:
            for x in [x0 + .9 * k for k in range(1, int((x1 - x0) / .9))]: P.add(quad(.05, z1 - z0, 'y', y, x, (z0 + z1) / 2), sh(fr, fb - .12, 0, 0))
    elif pat == 'border':
        for (cx, cz, w, d) in (((x0 + x1) / 2, z0 + .8, x1 - x0 - .4, .6), ((x0 + x1) / 2, z1 - .8, x1 - x0 - .4, .6), (x0 + .8, (z0 + z1) / 2, .6, z1 - z0 - .4), (x1 - .8, (z0 + z1) / 2, .6, z1 - z0 - .4)):
            P.add(quad(w, d, 'y', y, cx, cz), sh(fr, fb - .16, 0, 0))
    elif pat == 'runner':
        if (x1 - x0) > (z1 - z0): P.add(quad(x1 - x0 - 2, 5, 'y', y, (x0 + x1) / 2, (z0 + z1) / 2), sh('canvas', .3, 0, 0))
        else: P.add(quad(5, z1 - z0 - 2, 'y', y, (x0 + x1) / 2, (z0 + z1) / 2), sh('canvas', .3, 0, 0))
    elif pat == 'gutter':
        if (x1 - x0) > (z1 - z0): P.add(quad(x1 - x0, .8, 'y', y, (x0 + x1) / 2, z0 + 1.2), S('iron', base=.3, up=0))
        else: P.add(quad(.8, z1 - z0, 'y', y, x0 + 1.2, (z0 + z1) / 2), S('iron', base=.3, up=0))
    elif pat == 'quilt':
        for z in range(int(z0) + 2, int(z1), 2): P.add(quad(x1 - x0, .1, 'y', y, (x0 + x1) / 2, z), sh(fr, fb - .14, 0, 0))
    if pat in ('wet', 'slab', 'border', 'plain', 'boards', 'gutter', 'checker'):   # grime + wet patches
        placed = []
        for k in range(int((x1 - x0) * (z1 - z0) / 220) + 1):
            cx, cz = rng.uniform(x0 + 2, x1 - 2), rng.uniform(z0 + 2, z1 - 2)
            if any(h[0] - 2 < cx < h[1] + 2 and h[2] - 2 < cz < h[3] + 2 for h in holes): continue
            rr = rng.uniform(1.0, 3.0); n = 7; bm = bmesh.new(); yy = y + .04
            if any(math.hypot(cx - px, cz - pz) < rr + pr + .1 for px, pz, pr in placed): bm.free(); continue   # one level: never stacked
            placed.append((cx, cz, rr))
            cc = bm.verts.new((cx, yy, cz)); ring = [bm.verts.new((cx + math.cos(t) * rr * rng.uniform(.5, 1), yy, cz + math.sin(t) * rr * rng.uniform(.5, 1))) for t in [i * math.tau / n for i in range(n)]]
            for i in range(n): bm.faces.new((cc, ring[i], ring[(i + 1) % n]))
            for f in bm.faces:
                f.normal_update()
                if f.normal.y < 0: f.normal_flip()
            P.add(bm, sh(fr, fb - .1 if k % 2 else fb + .06, k, 0))
    # ceiling (faces down) + plain beams across long rooms
    if True:
        for (a0, a1, c0, c1) in _subtract((x0 - T, x1 + T, z0 - T, z1 + T), CEIL_HOLES.get(r[0], ())):
            bm = quad(a1 - a0, c1 - c0, 'y', hi, (a0 + a1) / 2, (c0 + c1) / 2)
            for f in bm.faces:
                f.normal_update()
                if f.normal.y > 0: f.normal_flip()
            P.add(bm, sh('plaster', st['ceil']))
        if r[6] > 20:                                         # tall rooms: deep coffer beams both ways
            ch = CEIL_HOLES.get(r[0], ())
            for x in [x0 + 8 * k for k in range(1, int((x1 - x0) / 8) + 1) if x0 + 8 * k < x1 - 2]:
                for c0, c1 in gaps(z0, z1, [(h[2] - .6, h[3] + .6) for h in ch if h[0] - .6 < x < h[1] + .6]):
                    P.add(at(box((1.2, 1.6, c1 - c0), 0), (x, hi - .8, (c0 + c1) / 2)), sh('plaster', st['ceil'] + .1))
            for z in [z0 + 8 * k for k in range(1, int((z1 - z0) / 8) + 1) if z0 + 8 * k < z1 - 2]:
                for a0, a1 in gaps(x0, x1, [(h[0] - .6, h[1] + .6) for h in ch if h[2] - .6 < z < h[3] + .6]):
                    P.add(at(box((a1 - a0, 1.6, 1.2), 0), ((a0 + a1) / 2, hi - .8, z)), sh('plaster', st['ceil'] + .1))
        elif max(x1 - x0, z1 - z0) > 30 and min(x1 - x0, z1 - z0) < 14:
            along_x = (x1 - x0) > (z1 - z0); L = (x1 - x0) if along_x else (z1 - z0)
            for k in range(1, int(L / 12)):
                if along_x: P.add(at(box((.9, .9, z1 - z0), 0), (x0 + k * 12, hi - .45, (z0 + z1) / 2)), sh('plaster', st['ceil'] + .08))
                else: P.add(at(box((x1 - x0, .9, .9), 0), ((x0 + x1) / 2, hi - .45, z0 + k * 12)), sh('plaster', st['ceil'] + .08))


def _subtract(rc, holes):
    out = [rc]
    for h in holes:
        nxt = []
        for (a0, a1, c0, c1) in out:
            if h[1] <= a0 or h[0] >= a1 or h[3] <= c0 or h[2] >= c1: nxt.append((a0, a1, c0, c1)); continue
            if h[0] > a0: nxt.append((a0, h[0], c0, c1))
            if h[1] < a1: nxt.append((h[1], a1, c0, c1))
            m0, m1 = max(a0, h[0]), min(a1, h[1])
            if h[2] > c0: nxt.append((m0, m1, c0, h[2]))
            if h[3] < c1: nxt.append((m0, m1, h[3], c1))
        out = nxt
    return out


HOLES = {'morgue': [(-30, -18, 56, 98)]}
CEIL_HOLES = {'subb': [(-30, -18, 56, 98)]}


def room_shell(rid):
    r = PN.ROOM[rid]; st = STY[r[7]]; P = Prop('Shell_' + rid); rng = random.Random(len(rid) * 31 + int(r[1]))
    for w in 'SNWE':
        sd = Side(r, w)
        wall_side(P, sd, st, rng, auto_windows(sd, st))
    floor_ceiling(P, r, st, HOLES.get(rid, ()))
    return P


# ------------------------------------------------------------------ roofs + ground
EQ = 2.5          # eave heights this close count as one roof line (user 2026-12-11: "mesh problems ... the roof")
SIDES = 'SNWE'


def _shared(a, b):
    """[(side of a, overlap length, side length)] where roof rect b stands against roof rect a"""
    x0, x1, z0, z1 = a[:4]; u0, u1, v0, v1 = b[:4]; out = []
    if abs(z0 - v1) < .01 and u0 < x1 and u1 > x0: out.append(('S', min(x1, u1) - max(x0, u0), x1 - x0))
    if abs(z1 - v0) < .01 and u0 < x1 and u1 > x0: out.append(('N', min(x1, u1) - max(x0, u0), x1 - x0))
    if abs(x0 - u1) < .01 and v0 < z1 and v1 > z0: out.append(('W', min(z1, v1) - max(z0, v0), z1 - z0))
    if abs(x1 - u0) < .01 and v0 < z1 and v1 > z0: out.append(('E', min(z1, v1) - max(z0, v0), z1 - z0))
    return out


def _height(rf, x, z):
    """roof surface height of plan roof rf at (x, z) from its wall rect (no eaves: a little low, so hiding is safe)"""
    x0, x1, z0, z1, ey, rise, kind = rf[:7]
    if not (x0 <= x <= x1 and z0 <= z <= z1): return None
    dx, dz = min(x - x0, x1 - x), min(z - z0, z1 - z)
    if kind == 'flat': return ey + .8
    if kind == 'hip': hw = min(x1 - x0, z1 - z0) / 2; return ey + rise * min(dx, dz, hw) / hw
    if kind == 'gable_z': return ey + rise * dx / ((x1 - x0) / 2)
    return ey + rise * dz / ((z1 - z0) / 2)


def _ridge_x(rf):
    return (rf[1] - rf[0]) >= (rf[3] - rf[2])


def _eaves(rf, bare, o=1.6):
    x0, x1, z0, z1 = rf[:4]
    return (x0 - (0 if 'W' in bare else o), x1 + (0 if 'E' in bare else o), z0 - (0 if 'S' in bare else o), z1 + (0 if 'N' in bare else o))


def _ext_len(a, b, side, c0, c1, ey, yr):
    """how far a's ridge runs on past `side` before its whole cross-section is under roof b (None: never)"""
    x0, x1, z0, z1 = a[:4]; cz = (c0 + c1) / 2; hd = (c1 - c0) / 2
    lo, hi = (max(c0, b[2]) + .3, min(c1, b[3]) - .3) if side in 'WE' else (max(c0, b[0]) + .3, min(c1, b[1]) - .3)
    span = (b[1] - b[0]) if side in 'WE' else (b[3] - b[2])
    d = .5
    while d < span - .5:
        ok = True
        for k in range(11):
            t = lo + (hi - lo) * k / 10
            h = ey + (yr - ey) * max(0.0, 1 - abs(t - cz) / hd)
            if side == 'E': q = (x1 + d, t)
            elif side == 'W': q = (x0 - d, t)
            elif side == 'N': q = (t, z1 + d)
            else: q = (t, z0 - d)
            nb = _height(b, *q)
            if nb is None or h > nb - .4 * min(1.0, (h - ey) / 2): ok = False; break   # (eave lines may meet: no margin there)
        if ok: return d, lo, hi
        d += .5
    return None


def roof_plan():
    """Per roof: sides with no eave + plate, hip ends that run on into a neighbour (valley joins), the rise / kind used.
    Two roofs on one eave line used to both overhang and hip down at their shared wall: V troughs, slopes crossing,
    the chapel ridge stabbing the ward roof (user 2026-12-11). Now: a side with an equal-height neighbour along >= 40%
    of it has no eave; a lower-ridged hip whose whole SHORT end meets another roof runs its ridge on under that roof
    (rise eased down to 60% until it fits there); a small block that can't fit between two roofs becomes a flat link."""
    R = PN.ROOFS; plan = {i: {'bare': set(), 'ext': [], 'rise': R[i][5], 'kind': R[i][6]} for i in range(len(R))}
    for i, a in enumerate(R):
        for j, b in enumerate(R):
            if i == j or abs(a[4] - b[4]) > EQ: continue
            for side, ov, ln in _shared(a, b):
                if a[6] == 'flat' or ov >= .4 * ln: plan[i]['bare'].add(side)
                ridge_a, ridge_b = a[4] + a[5], b[4] + b[5]
                short = side in ('WE' if _ridge_x(a) else 'SN')
                if a[6] != 'hip' or not short or ridge_a > ridge_b or (ridge_a == ridge_b and i > j) or ov < ln - .01: continue
                plan[i]['ext'].append((side, j)); plan[i]['bare'].add(side)
    for i, p in plan.items():
        if not p['ext']: continue
        a = R[i]; a0, a1, c0, c1 = _eaves(a, p['bare']); alongx = (a1 - a0) >= (c1 - c0)
        span = (c0, c1) if alongx else (a0, a1)
        for rise in range(int(a[5]), int(math.ceil(a[5] * .6)) - 1, -1):
            got = [_ext_len(a, R[j], side, *span, a[4], a[4] + rise) for side, j in p['ext']]
            if all(got):
                p['rise'] = rise; p['ext'] = [(side, j) + g for (side, j), g in zip(p['ext'], got)]
                break
        else:
            p['kind'], p['rise'], p['ext'] = 'flat', 0, []
            for j, b in enumerate(R):
                if j != i and abs(a[4] - b[4]) <= EQ:
                    p['bare'] |= {sd for sd, _o, _l in _shared(a, b)}
    return plan


PLAN = roof_plan()


def roof(x0, x1, z0, z1, ey, rise, kind, i=0):
    P = Prop('Roof_%d' % i); o = 1.6                         # eaves overhang
    pl = PLAN.get(i, {'bare': set(), 'ext': [], 'rise': rise, 'kind': kind}); rise, kind = pl['rise'], pl['kind']
    def abut(side):                                           # a taller block stands against this edge: no eave / plate there
        if side in pl['bare']: return True
        for (u0, u1, v0, v1, ey2, *_r) in PN.ROOFS:
            if ey2 <= ey + EQ: continue
            if side == 'S' and abs(v1 - z0) < .01 and u0 < x1 and u1 > x0: return True
            if side == 'N' and abs(v0 - z1) < .01 and u0 < x1 and u1 > x0: return True
            if side == 'W' and abs(u1 - x0) < .01 and v0 < z1 and v1 > z0: return True
            if side == 'E' and abs(u0 - x1) < .01 and v0 < z1 and v1 > z0: return True
        return False
    oS, oN, oW, oE = (0.0 if abut(s) else o for s in 'SNWE')
    pS, pN, pW, pE = (0.0 if abut(s) else 1.0 for s in 'SNWE')
    a0, a1, c0, c1 = x0 - oW, x1 + oE, z0 - oS, z1 + oN
    g = .06                                                   # z-fight: .06 inside every wall face, over the ceiling, under the eave
    P.add(at(box((x1 - x0 + pW + pE - 2 * g, 2.0 - 2 * g, z1 - z0 + pS + pN - 2 * g), 0), ((x0 - pW + x1 + pE) / 2, ey - 1.0, (z0 - pS + z1 + pN) / 2)), STONE(.5))   # wall plate / slab
    if kind == 'flat':
        b0_, b1_, d0_, d1_ = a0 + (g if oW == 0 else 0), a1 - (g if oE == 0 else 0), c0 + (g if oS == 0 else 0), c1 - (g if oN == 0 else 0)
        P.add(at(box((b1_ - b0_, .8, d1_ - d0_), 0), ((b0_ + b1_) / 2, ey + .4, (d0_ + d1_) / 2)), SLATE(.34))   # bare sides .06 short of the wall
        tun = [r for r in PN.ROOMS if isinstance(r[5], tuple) and x0 - 1.5 <= r[1] and r[2] <= x1 + 1.5 and z0 - .1 <= r[3] < z1]
        if tun and ey < 12:                                   # a house over a tunnel mouth: walls up to the plate (no wedge gap)
            gy, top = -.75, ey - 2.0
            # the mouth end abuts a room's wall (the theatre): start outside its brick skin (line + T), so no side wall or
            # quoin stands inside that wall's window openings (review r8: a quoin showed in a theatre window)
            zm = z0 + (T if PN.room_at((x0 + x1) / 2, z0 - 1.5, 3.0) is not None else 0.0)
            for xa, xb in ((x0 - pW, x0), (x1, x1 + pE)):     # sides, open at the mouth end (zm)
                P.add(at(box((xb - xa, top - gy, z1 - zm + pN - g), 0), ((xa + xb) / 2, (gy + top) / 2, (zm + z1 + pN - g) / 2)), BRICK(.46))
            ceil = max(PN.yfloor(r, z1 + pN) + r[6] for r in tun) - .5   # back wall rests on the tunnel ceiling below it
            yb = max(gy, ceil)
            P.add(at(box((x1 - x0, top - yb, pN - g), 0), ((x0 + x1) / 2, (yb + top) / 2, z1 + (pN - g) / 2)), BRICK(.44))   # .06 off the wall behind
            for xa in (x0 - pW, x1):                          # stone quoins at the mouth
                P.add(at(box((pW + .3, top - gy - g, .5), .04), (xa + (pW / 2 if xa < x0 else pE / 2), (gy + top - g) / 2, zm + .25)), STONE(.6))   # top .06 under the walls'
        return P
    yr = ey + rise; cx, cz = (a0 + a1) / 2, (c0 + c1) / 2
    if kind == 'hip':
        hw = min(a1 - a0, c1 - c0) / 2
        alongx = (a1 - a0) >= (c1 - c0)
        if alongx: ridge = [V(a0 + hw, yr, cz), V(a1 - hw, yr, cz)]
        else: ridge = [V(cx, yr, c0 + hw), V(cx, yr, c1 - hw)]
        pts = [V(a0, ey, c0), V(a1, ey, c0), V(a1, ey, c1), V(a0, ey, c1)]
        for side, j, d, lo, hi in pl['ext']:                  # valley join: this end runs on under the neighbour's roof
            skirt = min(ey, PN.ROOFS[j][4]) - .2              # a lower neighbour: close the gap down to its eave line
            if side == 'E': e = x1 + d; ridge[1] = V(e, yr, cz); pts += [V(e, ey, lo), V(e, ey, hi), V(x1, skirt, max(z0, lo)), V(x1, skirt, min(z1, hi))]
            elif side == 'W': e = x0 - d; ridge[0] = V(e, yr, cz); pts += [V(e, ey, lo), V(e, ey, hi), V(x0, skirt, max(z0, lo)), V(x0, skirt, min(z1, hi))]
            elif side == 'N': e = z1 + d; ridge[1] = V(cx, yr, e); pts += [V(lo, ey, e), V(hi, ey, e), V(max(x0, lo), skirt, z1), V(min(x1, hi), skirt, z1)]
            else: e = z0 - d; ridge[0] = V(cx, yr, e); pts += [V(lo, ey, e), V(hi, ey, e), V(max(x0, lo), skirt, z0), V(min(x1, hi), skirt, z0)]
        P.add(hull(pts + ridge), SLATE(.4, i))
    elif kind == 'gable_z':
        P.add(hull([V(a0, ey, c0), V(a1, ey, c0), V(a1, ey, c1), V(a0, ey, c1), V(cx, yr, c0), V(cx, yr, c1)]), SLATE(.4, i))
        for z in (z0, z1):
            P.add(hull([V(x0, ey, z + s) for s in (-1, 1)] + [V(x1, ey, z + s) for s in (-1, 1)] + [V(cx, yr - .8, z + s) for s in (-1, 1)]), BRICK(.48))
    else:
        P.add(hull([V(a0, ey, c0), V(a1, ey, c0), V(a1, ey, c1), V(a0, ey, c1), V(a0, yr, cz), V(a1, yr, cz)]), SLATE(.4, i))
    if kind != 'flat':
        if kind == 'gable_z': P.add(tube([V(cx, yr + .2, c0 - .08), V(cx, yr + .2, c1 + .08)], .35, 4, True, True), SLATE(.3))   # caps past the gable face
        elif kind == 'gable_x': P.add(tube([V(a0 - .08, yr + .2, cz), V(a1 + .08, yr + .2, cz)], .35, 4, True, True), SLATE(.3))
        else: P.add(tube([ridge[0] + V(0, .2, 0), ridge[1] + V(0, .2, 0)], .35, 4, True, True), SLATE(.3))
    return P


def hall_skin():
    """brick facade on the hall's outside faces (its walls + openings are bw_hall's)"""
    P = Prop('Shell_hallskin'); r = PN.ROOM['hall']; rng = random.Random(3)
    for w in 'SNWE':
        wall_side(P, Side(r, w), STY['office'], rng, [], skin_only=True)
    return P


def ground():
    P = Prop('Ground')
    for (a0, a1, c0, c1) in _subtract(PN.GROUND, PN.GROUND_HOLES):
        P.add(at(box((a1 - a0, 1.0, c1 - c0), 0), ((a0 + a1) / 2, -.75, (c0 + c1) / 2)), S('hedge', base=.3, up=.05, jit=.06))
    return P
