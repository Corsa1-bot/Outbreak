"""Z-fight finder + auto-nudge (user 2026-12-12: chair seats, window glass and roofs flickered in Play).

Runs inside Blender on the built map (Blender world space). Shared by the build (bw_build.py calls nudge() after the props
are placed and before the save, so every rebuild applies it) and by the pre-ship gate (preship.py calls find(); it must
report 0 after the nudge).

A z-fight = two faces of different primitives (mesh islands) or objects, with different colours (palette atlas UV),
facing the same way (normal dot > .995), on planes under GAP apart, whose outlines overlap by more than AREA sq studs,
at a spot a camera can see (not buried inside a closed body or in a sealed pocket under .35 deep).

nudge(): for every such pair the SMALLER face (the overlay, inset or cap) moves along the shared normal until it sits
TARGET in front of the other face: only that face's vertices in its island move, so the primitive grows by the offset
and no seam opens (a translated cap would lift off its legs). Glass goes the other way: back into its frame. A kit mesh
shared by many instances is moved once, in its own space. Every nudge is logged per prop type.
"""
import bpy, math, re
from collections import defaultdict
from mathutils import Vector
from mathutils.bvhtree import BVHTree

GAP, AREA, TARGET, CELL, MAXMOVE = .03, .02, .04, 2.0, .2
SAME = False                                         # count same-colour pairs between DIFFERENT objects too (preship zfight_same_colour: two
                                                     # same-colour slabs with different UV tiling still flicker in Roblox - map3 pass 1 Z1, 72 sq)
MOVES = []                                           # (mesh, world offset, verts moved, where) of the last nudge()


class Src:
    __slots__ = ('ob', 'me', 'M', 'W', 'tris', 'isl', 'col', 'name')


def _clean(n): return re.sub(r'[^A-Za-z0-9_]', '_', n.replace('.', '_v'))


def collect(objs):
    out = []
    for ob in sorted(objs, key=lambda o: o.name):            # fixed order: the build's nudge and the gate see the same pairs
        if ob.type != 'MESH': continue
        me = ob.data; me.calc_loop_triangles()
        if not me.loop_triangles: continue
        s = Src(); s.ob, s.me, s.M = ob, me, ob.matrix_world.copy(); s.name = _clean(me.name)
        s.W = [s.M @ v.co for v in me.vertices]
        par = list(range(len(me.vertices)))
        def f(a):
            while par[a] != a:
                par[a] = par[par[a]]; a = par[a]
            return a
        for t in me.loop_triangles:
            a, b, c = t.vertices; ra = f(a); par[f(b)] = ra; par[f(c)] = ra
        uvl = me.uv_layers.active; slots = [ms.material.name if ms.material else '' for ms in ob.material_slots]
        s.tris, s.isl, s.col = [], [], []
        for t in me.loop_triangles:
            m_ = slots[t.material_index] if t.material_index < len(slots) else ''
            if uvl: uv = uvl.data[t.loops[0]].uv; m_ += '@%.3f,%.3f' % (uv[0], uv[1])
            s.tris.append(tuple(t.vertices)); s.isl.append(f(t.vertices[0])); s.col.append(m_)
        out.append(s)
    return out


def _clip(poly, a, b):
    out = []
    def side(p): return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
    for i in range(len(poly)):
        p, q = poly[i], poly[(i + 1) % len(poly)]; sp, sq = side(p), side(q)
        if sp >= 0: out.append(p)
        if (sp >= 0) != (sq >= 0):
            t = sp / (sp - sq); out.append((p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])))
    return out


def _area(poly): return .5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))


def _overlap(t1, t2):
    a1, a2 = _area(t1), _area(t2)
    if abs(a1) < 1e-6 or abs(a2) < 1e-6: return 0.0, None
    if a1 < 0: t1 = t1[::-1]
    if a2 < 0: t2 = t2[::-1]
    poly = list(t1)
    for i in range(3):
        poly = _clip(poly, t2[i], t2[(i + 1) % 3])
        if len(poly) < 3: return 0.0, None
    return abs(_area(poly)), (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))


class Vis:
    """camera-visibility of a spot in front of a face: winding count along 5 rays (in/out of closed bodies), coincident
    back-to-back faces counted once per body and plane; a sealed pocket under .35 deep counts as hidden"""
    def __init__(s, srcs, extra=(), bv=None, own=None):
        if bv is not None: s.bv, s.own = bv, own; return
        V, F, OWN = [], [], []
        for k, sr in enumerate(srcs):
            b = len(V); V.extend(sr.W); F.extend((a + b, c + b, d + b) for a, c, d in sr.tris); OWN.extend([k] * len(sr.tris))
        for tri in extra:
            b = len(V); V.extend(tri); F.append((b, b + 1, b + 2)); OWN.append(-1)
        s.bv = BVHTree.FromPolygons(V, F, all_triangles=True); s.own = OWN

    def wind(s, o, d_):
        w = 0; p = o; near = None; first = 0
        for _k in range(80):
            r = s.bv.ray_cast(p, d_, 400.0)
            if r[0] is None: break
            hp = r[0]; seen = set(); sg = 0
            for co, nn, idx, _dd in s.bv.find_nearest_range(hp, 2e-3):
                dt = nn.dot(d_)
                if abs(dt) < .3: continue
                key = (s.own[idx], round(nn.x, 2), round(nn.y, 2), round(nn.z, 2), round(nn.dot(co), 2))
                if key not in seen: seen.add(key); sg += 1 if dt > 0 else -1
            if not seen: sg = 1 if r[1].dot(d_) > 0 else -1
            if near is None: near = (hp - o).length; first = (sg > 0) - (sg < 0)
            w += sg; p = hp + d_ * 3e-3
        return max(w, first), near if near is not None else 1e9

    def seen(s, q, n):
        o = q + n * .02; t1 = n.orthogonal().normalized(); t2 = n.cross(t1); inside = near = 0
        for d_ in (n, n + t1 * .7, n - t1 * .7, n + t2 * .7, n - t2 * .7):
            w, nr = s.wind(o, d_.normalized())
            if w > 0: inside += 1
            if nr < .35: near += 1
        return inside < 3 and near < 5


def find(srcs, skip=lambda name: False, vis=None, loose=False):
    """[pair]: dict(a, b = (src index, island), n, area, pos (world), faces = {side: [tri indices]})"""
    TRI = []; BUCK = defaultdict(list)
    for si, sr in enumerate(srcs):
        if skip(sr.name): continue
        for ti, (a, b, c) in enumerate(sr.tris):
            p0, p1, p2 = sr.W[a], sr.W[b], sr.W[c]
            n = (p1 - p0).cross(p2 - p0); L = n.length
            if L < 2e-4: continue
            n = n / L; d = n.dot(p0)
            ax = max(range(3), key=lambda k: abs(n[k])); u, v = [k for k in range(3) if k != ax]
            TRI.append((si, sr.isl[ti], [(p[u], p[v]) for p in (p0, p1, p2)], n, d, sr.col[ti], ti, L / 2))
            BUCK[(round(n.x * 25), round(n.y * 25), round(n.z * 25), math.floor(d / GAP))].append(len(TRI) - 1)
    PAIRS = {}
    for key, idx in BUCK.items():
        cand = idx + BUCK.get(key[:3] + (key[3] + 1,), [])
        if len(cand) < 2: continue
        grid = defaultdict(list)
        for i in cand:
            pts = TRI[i][2]
            for gx in range(math.floor(min(p[0] for p in pts) / CELL), math.floor(max(p[0] for p in pts) / CELL) + 1):
                for gy in range(math.floor(min(p[1] for p in pts) / CELL), math.floor(max(p[1] for p in pts) / CELL) + 1): grid[(gx, gy)].append(i)
        nidx = set(idx); done = set()
        for cell in grid.values():
            if len(cell) < 2: continue
            for x in range(len(cell)):
                i = cell[x]
                for y in range(x + 1, len(cell)):
                    j = cell[y]
                    if i not in nidx and j not in nidx: continue
                    pr = (i, j) if i < j else (j, i)
                    if pr in done: continue
                    done.add(pr)
                    A, B = TRI[i], TRI[j]
                    if A[0] == B[0] and A[1] == B[1]: continue                  # one primitive
                    if A[5] == B[5] and not (SAME and A[0] != B[0]): continue   # one colour: identical pixels (in one object)
                    if A[3].dot(B[3]) < .995 or abs(A[4] - B[4]) >= GAP: continue
                    ar, c2 = _overlap(A[2], B[2])
                    if ar <= 1e-4: continue
                    if (A[0], A[1]) > (B[0], B[1]): A, B = B, A
                    k = ((A[0], A[1]), (B[0], B[1]), round(A[4] / GAP))
                    e = PAIRS.get(k)
                    if e is None:
                        e = PAIRS[k] = dict(a=(A[0], A[1]), b=(B[0], B[1]), n=A[3], da=A[4], db=B[4], area=0.0, samples=[], fa=set(), fb=set(), cols=(A[5], B[5]))
                    e['area'] += ar; e['fa'].add(A[6]); e['fb'].add(B[6])
                    if len(e['samples']) < 16 and (ar > .002 or not e['samples']):
                        ax = max(range(3), key=lambda kk: abs(A[3][kk])); u, v = [kk for kk in range(3) if kk != ax]
                        q = [0.0, 0.0, 0.0]; q[u], q[v] = c2; q[ax] = (A[4] - A[3][u] * c2[0] - A[3][v] * c2[1]) / A[3][ax]
                        e['samples'].append(Vector(q))
    out = []; hidden = 0
    if vis is None: vis = Vis(srcs)
    GRP = defaultdict(float)                          # the area threshold counts per object pair and plane, like the eye does
    for k, e in PAIRS.items(): GRP[(k[0][0], k[1][0], k[2])] += e['area']
    for k, e in PAIRS.items():
        if GRP[(k[0][0], k[1][0], k[2])] <= AREA or e['area'] < 1e-3: continue
        sv = [q for q in e['samples'] if vis.seen(q, e['n']) or (loose and vis.seen(q + e['n'] * (e['db'] - e['da']), e['n']))]
        if (not loose and len(sv) < min(2, len(e['samples']))) or not sv: hidden += 1; continue
        e['pos'] = sv[0] if sv else (e['samples'][0] if e['samples'] else None)
        out.append(e)
    return out, hidden, len(TRI)


def _face_verts(sr, isl, n, d):
    """vertices of island isl's faces lying on plane (n, d) (what moves), their area, and the island's thickness along n"""
    vs = set(); ar = 0.0; iv = set()
    for ti, (a, b, c) in enumerate(sr.tris):
        if sr.isl[ti] != isl: continue
        iv.update((a, b, c))
        p0, p1, p2 = sr.W[a], sr.W[b], sr.W[c]
        nn = (p1 - p0).cross(p2 - p0); L = nn.length
        if L < 2e-4: continue
        nn = nn / L
        if nn.dot(n) > .995 and abs(nn.dot(p0) - d) < 1e-3: vs.update((a, b, c)); ar += L / 2
    hs = [n.dot(sr.W[i]) for i in iv]
    return vs, ar, (max(hs) - min(hs)) if hs else 0.0


def kind_of(name):                                   # prop type for the log (Chair_s12_v3 -> Chair)
    return re.sub(r'(_s\d+c?|_v\d+|_Glow_.*|_\d+|\d+)+$', '', name)


def nudge(objs, glass_u=None, skip=lambda name: False, passes=10, log=print):
    """move the smaller face of every visible z-fight pair TARGET in front of the other (glass: behind). Returns the
    per-type nudge counts and the pairs still left after the last pass."""
    glass = None if glass_u is None else '@%.3f,' % glass_u
    done = {}                                        # (mesh name, frozenset verts) -> local offset already applied
    per = defaultdict(int); left = []; del MOVES[:]
    for ps in range(passes):
        srcs = collect(objs)
        pairs, _h, _n = find(srcs, skip, Vis(srcs), loose=True)    # loose: one visible sample from either plane is enough (the gate needs 2)
        if not pairs: left = []; break
        moved = 0; left = []; this = set()
        for e in pairs:
            n = e['n']; A, B = srcs[e['a'][0]], srcs[e['b'][0]]
            va, ara, tha = _face_verts(A, e['a'][1], n, e['da']); vb, arb, thb = _face_verts(B, e['b'][1], n, e['db'])
            ga = bool(glass and glass in e['cols'][0]); gb = bool(glass and glass in e['cols'][1])
            # the mover: glass if one side is glass (it steps back into its frame); else the thinner piece along the
            # normal (the overlay / inset / cap: it steps forward and stays on top); same thickness: the smaller face
            if ga != gb: mv_a = ga
            elif abs(tha - thb) > .1 * max(tha, thb, 1e-3): mv_a = tha < thb
            else: mv_a = ara <= arb
            S, vs, dm, do = (A, va, e['da'], e['db']) if mv_a else (B, vb, e['db'], e['da'])
            back = glass and glass in (e['cols'][0] if mv_a else e['cols'][1])
            delta = (do - TARGET - dm) if back else (do + TARGET - dm)
            if not vs or abs(delta) < 1e-5: e['why'] = 'noverts' if not vs else 'nodelta'; e['who'] = S.name; left.append(e); continue
            loc = (S.M.to_3x3().inverted() @ (n * delta))
            key = (S.me.name, frozenset(vs))
            if key in this: e['why'] = 'again next pass'; e['who'] = S.name; left.append(e); continue   # geometry above is stale
            prev = done.get(key)
            if prev is not None and (prev.dot(loc) < -1e-9 or (prev + loc).length > MAXMOVE):
                e['why'] = 'would undo / over %.2f: ' % MAXMOVE + str(tuple(round(c, 3) for c in prev)); e['who'] = S.name; left.append(e); continue
            for i in vs: S.me.vertices[i].co += loc
            S.me.update(); done[key] = (prev or Vector()) + loc; this.add(key)
            moved += 1; per[kind_of(S.name)] += 1
            MOVES.append((S.name, tuple(round(c, 3) for c in n * delta), len(vs), tuple(round(c, 2) for c in e['pos']) if e.get('pos') is not None else None))
        log('[zfight] pass %d: %d pairs, %d nudged' % (ps + 1, len(pairs), moved))
        if not moved: break
    for k, c in sorted(per.items(), key=lambda kv: -kv[1]): log('[zfight] nudged %-34s %d' % (k, c))
    srcs = collect(objs)
    for e in left[:400]:
        log('[zfight] left %s vs %s @ %s n %s gap %.3f: %s %s' % (srcs[e['a'][0]].name, srcs[e['b'][0]].name, tuple(round(c, 2) for c in e['pos']) if e.get('pos') is not None else None,
            tuple(round(c, 2) for c in e['n']), e['db'] - e['da'], e.get('who', ''), e.get('why', '')))
    return per, left
