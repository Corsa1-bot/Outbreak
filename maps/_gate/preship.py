"""Pre-ship gate (vault/preship.md section 1): offline checks on a built map .blend, BEFORE upload.

Run headless from the repo root:
    blender -b maps/<Map>/<map>.blend --python maps/_gate/preship.py -- --config maps/<Map>/preship.json [--out <dir>]

It reads the placed props + static meshes from the .blend, the generated Setup (collision kinds, part materials and
colours), anchors.json (walls / fences / borders / windows / doors / zones / buyables) and the terrain grid module.
The skill's pro_lib is imported BY PATH (never copied into this repo) for the Roblox <-> Blender axis map.
Writes <out>/preship.md + preship.json and exits 1 when any check has hits (EXPORT-style: fix all hits, re-run).
All coordinates in the report are Roblox studs (X east, Y up, Z south).
"""
import bpy, bmesh, sys, os, re, json, math, argparse, colorsys, time
from collections import defaultdict, deque
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
ap = argparse.ArgumentParser(); ap.add_argument('--config', required=True); ap.add_argument('--out', default=None)
ap.add_argument('--only', default=None, help='comma list of check names to run')
A = ap.parse_args(argv)
CFG_PATH = os.path.abspath(A.config); MAPDIR = os.path.dirname(CFG_PATH)
CFG = json.load(open(CFG_PATH))
def P(rel): return rel if os.path.isabs(rel) else os.path.normpath(os.path.join(MAPDIR, rel))
SKILL = os.path.expanduser(CFG.get('skill', '~/.claude/skills/roblox-map-builder'))
sys.path.insert(0, os.path.join(SKILL, 'scripts'))
import pro_lib                                                                      # skill, by path (KM axis map)
KMi = pro_lib.KM.inverted(); KM = pro_lib.KM
ONLY = set(A.only.split(',')) if A.only else (set(CFG['only']) if CFG.get('only') else None)   # a map may limit its checks (Lab: zfight)
T0 = time.time()
def log(*a): print('[preship %5.1fs]' % (time.time() - T0), *a, flush=True)
def rx(c):
    if not c: return lambda s: False
    return lambda s: bool(re.search(c, s))

# ------------------------------------------------------------------ generated Setup: collision + materials + colours
SETUP = open(P(CFG['setup']), encoding='utf8').read()
def lua_table(name):
    m = re.search(r'M\.%s = \{(.*?)\}\n' % name, SETUP, re.S); return m.group(1) if m else ''
COLL_KIND = dict(re.findall(r'\[?"?([A-Za-z0-9_]+)"?\]? = "(none|box|hull|precise)"', lua_table('Collision')))
PART_MAT = dict(re.findall(r'\["([A-Za-z0-9_]+)"\] = "([A-Za-z]+)"', lua_table('PartMaterial')))
PART_COL = {k: (int(r), int(g), int(b)) for k, r, g, b in re.findall(r'\["([A-Za-z0-9_]+)"\] = Color3\.fromRGB\((\d+), (\d+), (\d+)\)', lua_table('PartColor'))}
ANCH = json.load(open(P(CFG['anchors'])))
ANCHORS = ANCH['anchors']; SPAWN = ANCH.get('spawn', [0, 0, 0])

# ------------------------------------------------------------------ terrain grid (same heights the Roblox terrain uses)
TER = None
if CFG.get('terrain'):
    src = open(P(CFG['terrain']), encoding='utf8').read()
    hd = dict(re.findall(r'(X0|Z0|STEP|NX|NZ) = (-?[\d.]+)', src))
    cols = [[float(v) for v in s.split(',')] for s in re.findall(r'^\t"([^"]+)",?$', src, re.M)]
    TER = dict(x0=float(hd['X0']), z0=float(hd['Z0']), s=float(hd['STEP']), nx=int(hd['NX']), nz=int(hd['NZ']), H=cols)
def HT(x, z):
    if not TER: return CFG.get('ground_y', 0.0)
    t = TER; fx = min(max((x - t['x0']) / t['s'], 0), t['nx'] - 1.001); fz = min(max((z - t['z0']) / t['s'], 0), t['nz'] - 1.001)
    i, j = int(fx), int(fz); u, v = fx - i, fz - j; H = t['H']
    return H[i][j] * (1 - u) * (1 - v) + H[i + 1][j] * u * (1 - v) + H[i][j + 1] * (1 - u) * v + H[i + 1][j + 1] * u * v

# ------------------------------------------------------------------ scene -> Roblox-space instances
def clean(n): return re.sub(r'[^A-Za-z0-9_]', '_', n.replace('.', '_v'))
def prop_of(meshname): return clean(re.sub(r'_Glow_[^.]+', '', meshname))
SKIP_COLL = set(CFG.get('skip_collections', ['Kit']))
class Inst:
    __slots__ = ('name', 'group', 'objs', 'static', 'verts', 'tris', 'lo', 'hi', 'R', 'pos', 'kind', 'glow', 'id')
INST = {}
for ob in bpy.data.objects:
    if ob.type != 'MESH' or not ob.users_collection: continue
    grp = ob.users_collection[0].name
    if grp in SKIP_COLL: continue
    static = grp == 'Static'
    name = clean(ob.data.name) if static else prop_of(ob.data.name)
    key = (name, tuple(round(v, 2) for v in ob.matrix_world.translation)) if not static else (name, ob.name)
    it = INST.get(key)
    if it is None:
        it = Inst(); it.name, it.group, it.objs, it.static, it.glow = name, grp, [], static, False
        M3 = ob.matrix_world.to_3x3(); it.R = KMi @ M3 @ KM; it.pos = KMi @ ob.matrix_world.translation
        it.kind = 'precise' if static else COLL_KIND.get(name, 'hull')
        INST[key] = it
    it.objs.append(ob)
INST = list(INST.values())
for i, it in enumerate(INST):
    it.id = i; vs, ts = [], []
    for ob in it.objs:
        me = ob.data; Mw = ob.matrix_world; b = len(vs)
        vs.extend(KMi @ (Mw @ v.co) for v in me.vertices)
        me.calc_loop_triangles()
        ts.extend((b + t.vertices[0], b + t.vertices[1], b + t.vertices[2]) for t in me.loop_triangles)
    it.verts, it.tris = vs, ts
    if vs:
        it.lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
        it.hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    else: it.lo = it.hi = Vector()
INST = [it for it in INST if it.verts]
log('instances', len(INST), 'props', sum(not i.static for i in INST), 'statics', sum(i.static for i in INST))

is_floor_static = rx(CFG.get('floor_statics', r'^Static_(Ground|Floors|Pool)'))
def solid(it): return it.kind != 'none' and not re.search(CFG.get('noncolliding', r'_Glow_|^Static_Glow'), it.name)

def build_bvh(insts, terrain=False):
    V, F, OWN = [], [], []
    for it in insts:
        b = len(V); V.extend(it.verts); F.extend((a + b, c + b, d + b) for a, c, d in it.tris); OWN.extend([it.id] * len(it.tris))
    if terrain and TER:
        x0, x1, z0, z1 = CFG['bounds']; s = TER['s']; b = len(V)
        xs = [x0 - 8 + k * s for k in range(int((x1 - x0 + 16) / s) + 2)]; zs = [z0 - 8 + k * s for k in range(int((z1 - z0 + 16) / s) + 2)]
        for x in xs:
            for z in zs: V.append(Vector((x, HT(x, z), z)))
        nz = len(zs)
        for i in range(len(xs) - 1):
            for j in range(nz - 1):
                a = b + i * nz + j; F.append((a, a + nz, a + 1)); F.append((a + 1, a + nz, a + nz + 1)); OWN.extend([-1, -1])
    return BVHTree.FromPolygons(V, F, all_triangles=True), OWN
SOLID = [it for it in INST if solid(it)]
BV_ALL, OWN_ALL = build_bvh(INST, terrain=True)                 # everything visible + terrain
BV_SOL, OWN_SOL = build_bvh(SOLID)                              # what blocks a player
BV_FLR, OWN_FLR = build_bvh([it for it in INST if it.static and is_floor_static(it.name)], terrain=True)
def is_doorprop(it):                                                        # the prop sitting in a buyable door / debris spot
    c = (it.lo + it.hi) / 2
    for a in ANCHORS:
        if a['kind'] not in ('door', 'debris'): continue
        p, sz, yaw = a['pos'], a['size'], math.radians(a.get('yaw', 0)); dx, dz = c.x - p[0], c.z - p[2]
        lx, lz = dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw)
        if abs(lx) <= sz[0] / 2 + .5 and abs(lz) <= sz[2] / 2 + 1.5: return True
    return False
BV_GRD, OWN_GRD = build_bvh([it for it in SOLID if not is_doorprop(it)])     # bought doors/debris vanish: LOCK mask covers them
log('bvh built')

HITS = defaultdict(list)
def hit(check, msg, pos=None, **kw):
    HITS[check].append(dict(msg=msg, pos=[round(c, 2) for c in pos] if pos is not None else None, **kw))
def run(name): return ONLY is None or name in ONLY
def ray(bvh, own, o, d, dist, skip=None):
    """first hit not owned by skip; returns (pos, normal, owner, distance) or None"""
    o = Vector(o); d = Vector(d).normalized(); left = dist
    for _ in range(8):
        r = bvh.ray_cast(o, d, left)
        if r[0] is None: return None
        if skip is None or own[r[2]] != skip: return r[0], r[1], own[r[2]], dist - left + r[3]
        o = r[0] + d * 1e-3; left -= r[3] + 1e-3
        if left <= 0: return None
    return None
def zone_of(p):
    for a in ANCHORS:
        if a['kind'] == 'zone':
            c, s = a['pos'], a['size']
            if abs(p[0] - c[0]) <= s[0] / 2 and abs(p[2] - c[2]) <= s[2] / 2: return a
    return None

# ================================================================== 1. contact: every foot corner on a surface
is_hanging = rx(CFG.get('hanging'))
is_foliage = rx(CFG.get('foliage'))
is_wall_item = rx(CFG.get('wall_items'))
if run('contact'):
    TOL = CFG.get('contact_tol', 0.05)
    for it in INST:
        if it.static or is_hanging(it.name) or is_wall_item(it.name) or re.search(r'_Glow_', it.name): continue
        if is_foliage(it.name) and CFG.get('foliage_snapped'): continue          # snapped to the real surface at build
        ymin = it.lo.y
        band = [v for v in it.verts if v.y < ymin + .12]
        if not band: continue
        ext = {}
        for v in band:                                                      # 8 footprint extremes (corners + mids)
            for k, (ax, az) in enumerate(((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1))):
                s = v.x * ax + v.z * az
                if k not in ext or s > ext[k][0]: ext[k] = (s, v)
        worst = None
        for _, v in ext.values():
            pr = CFG.get('contact_probe', .6)
            hf = BV_FLR.ray_cast(Vector((v.x, v.y + pr, v.z)), Vector((0, -1, 0)), 7.0)          # floors + terrain (never self)
            if hf[0] is None and BV_FLR.ray_cast(Vector((v.x, v.y, v.z)), Vector((0, 1, 0)), 4.0)[0] is not None: continue   # buried below the surface
            hp = ray(BV_ALL, OWN_ALL, (v.x, v.y + pr, v.z), (0, -1, 0), 7.0, skip=it.id)      # or resting on another prop
            ys = [r[0].y for r in (hf, hp) if r and r[0] is not None]
            h = hp if (hp and (hf[0] is None or hp[0].y > hf[0].y)) else ((hf[0], hf[1], OWN_FLR[hf[2]], hf[3]) if hf[0] is not None else None)
            gap = (v.y - max(ys)) if ys else v.y - HT(v.x, v.z)                    # off the terrain mesh: the grid formula
            if gap > TOL + (CFG.get('foliage_tol', .3) if is_foliage(it.name) else 0) and (worst is None or gap > worst[0]): worst = (gap, v, h)
        if worst:
            g, v, h = worst; under = (INST[h[2]].name if h and h[2] >= 0 else ('terrain' if h else 'nothing within 6'))
            hit('contact', '%s foot %.2f over %s' % (it.name, g, under), (v.x, v.y, v.z), group=it.group)
    log('contact', len(HITS['contact']))

# ================================================================== 2. wall flush + facing
if run('wall_flush'):
    TOL = CFG.get('wall_tol', 0.05)
    BV_W, OWN_W = build_bvh([it for it in INST if not is_wall_item(it.name) and (it.static or solid(it))])   # walls, never the item itself
    for it in INST:
        if it.static or not is_wall_item(it.name) or re.search(r'_Glow_', it.name): continue
        back = (it.R @ Vector((0, 0, 1))).normalized()
        c = (it.lo + it.hi) / 2
        bp = max(v.dot(back) for v in it.verts)                              # back plane along the back normal
        r = BV_W.ray_cast(c, back, 3.0)
        h = (r[0], r[1], OWN_W[r[2]], r[3]) if r[0] is not None else None
        if not h: hit('wall_flush', '%s: no wall behind it within 3' % it.name, c, group=it.group); continue
        gap = h[0].dot(back) - bp
        if gap > TOL: hit('wall_flush', '%s %.3f off %s' % (it.name, gap, INST[h[2]].name), c, group=it.group)
        elif gap < -CFG.get('wall_sink', .15): hit('wall_flush', '%s sunk %.3f into %s' % (it.name, -gap, INST[h[2]].name), c, group=it.group)
        if h[1].dot(back) > 0.3: hit('wall_flush', '%s faces INTO the wall' % it.name, c, group=it.group)
    log('wall_flush', len(HITS['wall_flush']))

# ================================================================== 3. overlap: static pieces inside a NEIGHBOUR building
if run('overlap'):
    B = CFG.get('buildings', [])
    for it in INST:
        if not (it.static and re.search(CFG.get('overlap_statics', r'^Static_(Roofs|Walls)'), it.name)): continue
        par = list(range(len(it.verts)))
        def f(a):
            while par[a] != a: par[a] = par[par[a]]; a = par[a]
            return a
        for t in it.tris:
            ra, rb, rc = f(t[0]), f(t[1]), f(t[2]); par[rb] = ra; par[f(rc)] = ra
        isl = defaultdict(list)
        for i, v in enumerate(it.verts): isl[f(i)].append(v)
        for vs in isl.values():
            lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))); hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            for b in B:
                x0, x1, z0, z1 = b['rect']; w = b.get('wall', .5); H = b['h']
                own = lo.x >= x0 - b.get('over', 2.0) and hi.x <= x1 + b.get('over', 2.0) and lo.z >= z0 - b.get('over', 2.0) and hi.z <= z1 + b.get('over', 2.0)
                if own: continue
                dx = min(hi.x, x1 - w) - max(lo.x, x0 + w); dz = min(hi.z, z1 - w) - max(lo.z, z0 + w); dy = min(hi.y, H) - max(lo.y, 0.0)
                if dx > CFG.get('overlap_tol', .15) and dz > .05 and dy > .05:
                    hit('overlap', '%s piece (%.1f..%.1f, %.1f..%.1f, %.1f..%.1f) reaches %.2f x %.2f into %s' % (it.name, lo.x, hi.x, lo.y, hi.y, lo.z, hi.z, dx, dz, b['name']),
                        ((max(lo.x, x0 + w) + min(hi.x, x1 - w)) / 2, (max(lo.y, 0) + min(hi.y, H)) / 2, (max(lo.z, z0 + w) + min(hi.z, z1 - w)) / 2))
    log('overlap', len(HITS['overlap']))

# ================================================================== grid: floor, body band, headroom, colliders
GS = CFG.get('grid', .5)
X0, X1, Z0, Z1 = CFG['bounds']; NX = int((X1 - X0) / GS) + 1; NZ = int((Z1 - Z0) / GS) + 1
def cxz(i, j): return X0 + i * GS, Z0 + j * GS
def cell(x, z): return int(round((x - X0) / GS)), int(round((z - Z0) / GS))
NEED_GRID = any(run(n) for n in ('closure', 'walkway', 'wedge', 'fence_cover', 'windows'))
if NEED_GRID:
    STEP, BODY, HEAD = CFG.get('step', 1.1), CFG.get('body', 3.0), CFG.get('avatar', 5.0)
    FLOOR = [[0.0] * NZ for _ in range(NX)]; MESH = bytearray(NX * NZ); LOWH = bytearray(NX * NZ); LOWH_OWN = {}
    for i in range(NX):
        for j in range(NZ):
            x, z = cxz(i, j)
            h = BV_FLR.ray_cast(Vector((x, CFG.get('floor_probe', 1.2), z)), Vector((0, -1, 0)), 30)
            fy = h[0].y if h[0] is not None else HT(x, z); FLOOR[i][j] = fy
            r = BV_GRD.ray_cast(Vector((x, fy + STEP, z)), Vector((0, 1, 0)), HEAD - STEP)
            if r[0] is not None:
                d = r[3] + STEP
                if d <= BODY: MESH[i * NZ + j] = 1
                elif r[1].y < -.3: LOWH[i * NZ + j] = 1; LOWH_OWN[i * NZ + j] = (OWN_GRD[r[2]], d)
    # thin panels (doors, fences, roll-ups < one cell thick) sit BETWEEN cell centres: test every step between neighbours
    EX = bytearray(NX * NZ); EZ = bytearray(NX * NZ)
    hs = CFG.get('edge_heights', [1.5, 2.8])
    for i in range(NX):
        for j in range(NZ):
            k = i * NZ + j
            if MESH[k]: continue
            x, z = cxz(i, j); fy = FLOOR[i][j]
            for y in hs:
                if i + 1 < NX and not EX[k] and BV_GRD.ray_cast(Vector((x, fy + y, z)), Vector((1, 0, 0)), GS)[0] is not None: EX[k] = 1
                if j + 1 < NZ and not EZ[k] and BV_GRD.ray_cast(Vector((x, fy + y, z)), Vector((0, 0, 1)), GS)[0] is not None: EZ[k] = 1
    def edge_blocked(k, di, dj):
        if di == 1: return EX[k]
        if di == -1: return EX[k - NZ]
        if dj == 1: return EZ[k]
        return EZ[k - 1]
    log('grid rays', NX, 'x', NZ)
    COLL = bytearray(NX * NZ); LOCK = bytearray(NX * NZ); WIN = bytearray(NX * NZ); CSRC = {}
    def raster(a, mask, tag):
        c, s, yaw = a['pos'], a['size'], math.radians(a.get('yaw', 0))
        if c[1] - s[1] / 2 > 3 and a['kind'] in ('collider',): return                   # high colliders (landings, rails) don't block the ground
        ca, sa = math.cos(yaw), math.sin(yaw); hx, hz = s[0] / 2, s[2] / 2
        rr = math.hypot(hx, hz); i0, j0 = cell(c[0] - rr, c[2] - rr); i1, j1 = cell(c[0] + rr, c[2] + rr)
        for i in range(max(i0, 0), min(i1, NX - 1) + 1):
            for j in range(max(j0, 0), min(j1, NZ - 1) + 1):
                x, z = cxz(i, j); dx, dz = x - c[0], z - c[2]
                lx, lz = dx * ca - dz * sa, dx * sa + dz * ca
                if abs(lx) <= hx + GS / 2 and abs(lz) <= hz + GS / 2: mask[i * NZ + j] = 1; CSRC[i * NZ + j] = tag
    for a in ANCHORS:
        if a['kind'] in ('collider', 'border'): raster(a, COLL, a['name'])
        elif a['kind'] == 'window': raster(a, WIN, a['name'])
        elif a['kind'] in ('door', 'debris'): raster(a, LOCK, a['name'])
    def los(p, k):                                                          # nothing solid between the target and the cell (no reaching through walls)
        x, z = cxz(*divmod(k, NZ)); a = Vector((p[0], FLOOR[k // NZ][k % NZ] + 2.5, p[2])); b = Vector((x, a.y, z)); d = b - a
        if d.length < 1e-3: return True
        r = BV_GRD.ray_cast(a, d.normalized(), d.length)
        return r[0] is None or r[3] > d.length - .3
    PARENT = {}
    def flood(starts, blocked, keep=False):
        seen = bytearray(NX * NZ); q = deque()
        if keep: PARENT.clear()
        for s in starts:
            if 0 <= s < NX * NZ and not blocked(s): seen[s] = 1; q.append(s)
        while q:
            k = q.popleft(); i, j = divmod(k, NZ)
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ii, jj = i + di, j + dj
                if 0 <= ii < NX and 0 <= jj < NZ:
                    n = ii * NZ + jj
                    if not seen[n] and not blocked(n) and abs(FLOOR[ii][jj] - FLOOR[i][j]) < 2.2 and not edge_blocked(k, di, dj):
                        seen[n] = 1; q.append(n)
                        if keep: PARENT[n] = k
        return seen
    def clearance(blk):
        INF = 1 << 20; D = [INF] * (NX * NZ); q = deque()
        for k in range(NX * NZ):
            if blk(k): D[k] = 0; q.append(k)
        while q:
            k = q.popleft(); i, j = divmod(k, NZ)
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    ii, jj = i + di, j + dj
                    if (di or dj) and 0 <= ii < NX and 0 <= jj < NZ:
                        n = ii * NZ + jj
                        if D[n] > D[k] + 1: D[n] = D[k] + 1; q.append(n)
        return D
    D_OPEN = clearance(lambda k: MESH[k] or COLL[k] or WIN[k])
    D_SHUT = clearance(lambda k: MESH[k] or COLL[k] or WIN[k] or LOCK[k])
    PR = CFG.get('player_w', 2.2) / 2 / GS                                     # a cell is passable if the player's half-width fits
    si, sj = cell(SPAWN[0], SPAWN[2]); START = [si * NZ + sj]
    REACH = flood(START, lambda k: D_OPEN[k] < PR)                                     # every door bought
    THIN = flood(START, lambda k: MESH[k] or COLL[k] or WIN[k])                       # a player squeezes where the 2.2 agent can't
    log('reach (doors open)', sum(REACH))

# ================================================================== 4. boundary closure: escapes + paid-door bypasses
if run('closure'):
    bx0, bx1, bz0, bz1 = CFG.get('play_bounds', CFG['bounds'])
    esc = [k for k in range(NX * NZ) if REACH[k] and not (bx0 <= cxz(*divmod(k, NZ))[0] <= bx1 and bz0 <= cxz(*divmod(k, NZ))[1] <= bz1)]
    edge = [k for k in range(NX * NZ) if REACH[k] and (k // NZ in (0, NX - 1) or k % NZ in (0, NZ - 1))]
    for k in (esc + edge)[:1]:
        x, z = cxz(*divmod(k, NZ)); hit('closure', 'LEAK: the player reaches outside the play area (%d cells)' % (len(esc) + len(edge)), (x, FLOOR[k // NZ][k % NZ], z))
    sz = CFG.get('spawn_zone')
    if sz:
        za = next(a for a in ANCHORS if a['name'] == sz); c, s = za['pos'], za['size']; m = CFG.get('zone_margin', 1.0)
        R0 = flood(START, lambda k: D_SHUT[k] < PR)
        out = [k for k in range(NX * NZ) if R0[k] and not (abs(cxz(*divmod(k, NZ))[0] - c[0]) <= s[0] / 2 + m and abs(cxz(*divmod(k, NZ))[1] - c[2]) <= s[2] / 2 + m)]
        if out:
            pts = [cxz(*divmod(k, NZ)) for k in out]; px = sum(p[0] for p in pts) / len(pts); pz = sum(p[1] for p in pts) / len(pts)
            hit('closure', 'BYPASS: with every door closed the player leaves %s (%d cells, around here)' % (sz, len(out)), (px, 0, pz))
    zones = [a for a in ANCHORS if a['kind'] == 'zone']
    def inbox(a, x, z, m=0.0): return abs(x - a['pos'][0]) <= a['size'][0] / 2 + m and abs(z - a['pos'][2]) <= a['size'][2] / 2 + m
    def excl(k, a):                                                          # cell only inside zone a (boxes overlap)
        x, z = cxz(*divmod(k, NZ)); return inbox(a, x, z) and not any(inbox(o, x, z, .5) for o in zones if o is not a)
    CLOSED = lambda k: D_SHUT[k] < PR
    for zk in zones:                                                         # every lock closed: no zone leaks into another
        cand = [k for k in range(NX * NZ) if REACH[k] and excl(k, zk)]
        if not cand: continue
        c = zk['pos']; seed = min(cand, key=lambda k: math.hypot(cxz(*divmod(k, NZ))[0] - c[0], cxz(*divmod(k, NZ))[1] - c[2]))
        Rk = flood([seed], CLOSED, keep=True)
        for zj in zones:
            if zj is zk: continue
            zn = zk.get('attrs', {}).get('Zone')
            if zn is not None and zn == zj.get('attrs', {}).get('Zone'): continue   # rooms of one bought zone: open doorways by design
            got = [k for k in range(NX * NZ) if Rk[k] and excl(k, zj)]
            if len(got) > CFG.get('bypass_cells', 20):
                k = got[0]; cross = k                                                # walk back to where the path leaves zk
                while k in PARENT:
                    x, z = cxz(*divmod(k, NZ))
                    if inbox(zk, x, z): break
                    cross = k; k = PARENT[k]
                if os.environ.get('PRESHIP_DEBUG'):
                    k = got[0]; trail = []
                    while k in PARENT: trail.append(k); k = PARENT[k]
                    for k in trail[::-1][:400]:
                        x, z = cxz(*divmod(k, NZ)); print('PATH', zk['name'], zj['name'], x, z, 'D', D_SHUT[k], 'mesh', MESH[k], 'coll', COLL[k], 'lock', LOCK[k])
                x, z = cxz(*divmod(cross, NZ))
                hit('closure', 'BYPASS: %s leaks into %s with every door closed (%d cells); the path leaves %s here' % (zk['name'], zj['name'], len(got), zk['name']), (x, FLOOR[cross // NZ][cross % NZ], z))
    log('closure', len(HITS['closure']))

# ================================================================== 5. fence/edge cover: no see-through slot, no invisible wall
if run('fence_cover'):
    is_lattice = rx(CFG.get('lattice', r'(?i)chainlink|fence|barrier|jersey|rail'))
    allow = rx(CFG.get('invisible_ok'))
    props = [it for it in INST if not it.static]
    statics = [it for it in INST if it.static and not is_floor_static(it.name)]
    BV_ST, OWN_ST = build_bvh(statics)
    STEPL = .1; SLOT = CFG.get('slot', .7); LAT = CFG.get('cover_lateral', 2.0); DBG = set(filter(None, os.environ.get('PRESHIP_DEBUG_COVER', '').split(',')))
    for a in ANCHORS:
        if a['kind'] not in ('collider', 'border') or allow(a['name']): continue
        if not (a['kind'] == 'border' or re.match(CFG.get('cover_colliders', r'^Fence'), a['name'])): continue
        c, s, yaw = Vector(a['pos']), a['size'], math.radians(a.get('yaw', 0))
        along_x = s[0] >= s[2]; L = max(s[0], s[2]); T = min(s[0], s[2])
        ax = Vector((math.cos(yaw), 0, -math.sin(yaw))) if along_x else Vector((math.sin(yaw), 0, math.cos(yaw)))
        nrm = Vector((-ax.z, 0, ax.x))
        ivs = []
        cxz0 = Vector((c.x, 0, c.z))
        for it in props:
            if it.hi.y < .5 or it.lo.y > 4: continue
            if not is_lattice(it.name): continue                              # see-through lattice: rays slip through its holes
            # quick reject on the footprint, then the prop's REAL vertices next to the line (no giant AABBs)
            cs = [Vector((x, 0, z)) - cxz0 for x in (it.lo.x, it.hi.x) for z in (it.lo.z, it.hi.z)]
            ds = [v.dot(nrm) for v in cs]
            if min(ds) > T / 2 + LAT or max(ds) < -T / 2 - LAT: continue
            ts = [(Vector((v.x, 0, v.z)) - cxz0).dot(ax) for v in it.verts
                  if .4 <= v.y - c.y + s[1] / 2 <= 4.5 and abs((Vector((v.x, 0, v.z)) - cxz0).dot(nrm)) <= T / 2 + LAT]
            if not ts: continue
            ivs.append((min(ts) - .05, max(ts) + .05))
            if a['name'] in DBG: print('COVER-IV', a['name'], it.name, round(min(ts), 2), round(max(ts), 2))
        n = int(L / STEPL) + 1; cov = [False] * n
        for k in range(n):
            t = -L / 2 + k * STEPL
            if any(a0 <= t <= a1 for a0, a1 in ivs): cov[k] = True; continue
            p = c + ax * t
            for y in (1.5, 3.5):
                fy = HT(p.x, p.z) if not NEED_GRID else FLOOR[min(max(cell(p.x, p.z)[0], 0), NX - 1)][min(max(cell(p.x, p.z)[1], 0), NZ - 1)]
                o = Vector((p.x, fy + y, p.z)) - nrm * (T / 2 + LAT)              # solid blockers: props, walls, pool edges, terrain
                if BV_ALL.ray_cast(o, nrm, T + 2 * LAT)[0] is not None: cov[k] = True; break
        k = 0
        while k < n:
            if cov[k]: k += 1; continue
            k0 = k
            while k < n and not cov[k]: k += 1
            run_len = (k - k0) * STEPL
            if a['name'] in DBG: print('COVER-RUN', a['name'], round(-L / 2 + k0 * STEPL, 2), round(run_len, 2))
            if run_len < SLOT: continue
            mid = c + ax * (-L / 2 + (k0 + k) / 2 * STEPL)
            touch = False                                                   # only where a player can stand next to it
            if NEED_GRID:
                for sd in (-1, 1):
                    for off in (T / 2 + .5, T / 2 + 1.0):
                        q = mid + nrm * sd * off; ii, jj = cell(q.x, q.z)
                        if 0 <= ii < NX and 0 <= jj < NZ and THIN[ii * NZ + jj]: touch = True
            if not touch: continue
            if any(b[0] <= mid.x <= b[1] and b[2] <= mid.z <= b[3] for b in CFG.get('invisible_ok_boxes', [])): continue
            what = 'INVISIBLE WALL' if run_len > 3 else 'see-through slot'
            hit('fence_cover', '%s %.2f wide on %s' % (what, run_len, a['name']), (mid.x, 3.0, mid.z))
    log('fence_cover', len(HITS['fence_cover']))

# ================================================================== 6. walkways: width < 6 + agent (r 1.8) reachability
if run('walkway'):
    D = D_OPEN
    W = CFG.get('min_walk', 6.0); allow = CFG.get('narrow_ok', [])
    import heapq
    PAR = [-1] * (NX * NZ); DIST = [1e18] * (NX * NZ); hq = []
    for st in START: DIST[st] = 0; heapq.heappush(hq, (0, st))
    while hq:                                                               # Dijkstra that prefers clearance (stays mid-corridor)
        dd, k = heapq.heappop(hq)
        if dd > DIST[k]: continue
        i, j = divmod(k, NZ)
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ii, jj = i + di, j + dj
            if 0 <= ii < NX and 0 <= jj < NZ:
                n = ii * NZ + jj
                if not REACH[n]: continue
                nd = dd + 1 + 40.0 / max(D[n], 1) ** 2
                if nd < DIST[n]: DIST[n] = nd; PAR[n] = k; heapq.heappush(hq, (nd, n))
    TGT = [a for a in ANCHORS if a['kind'] in tuple(CFG.get('route_targets', ['door', 'debris', 'wallbuy', 'box', 'perk', 'power', 'window']))]
    narrow = {}
    def faces(a):                                                           # stand 1.5 off either face of a door / window / board
        c = a['pos']; yw = math.radians(a.get('yaw', 0)); n = (-math.sin(yw), -math.cos(yw))
        return [c] + [[c[0] + sd * 1.5 * n[0], c[1], c[2] + sd * 1.5 * n[1]] for sd in (-1, 1)]
    for a in TGT:
        c = a['pos']; best = None
        for f in faces(a):
            for dx in range(-10, 11):
                for dz in range(-10, 11):
                    ii, jj = cell(f[0] + dx * GS, f[2] + dz * GS)
                    if 0 <= ii < NX and 0 <= jj < NZ and REACH[ii * NZ + jj] and (best is None or DIST[ii * NZ + jj] < DIST[best]) and los(f, ii * NZ + jj): best = ii * NZ + jj
        if best is None: hit('walkway', 'no walkable route reaches %s (nothing within 5 with line of sight)' % a['name'], c); continue
        k = best; n_ = 0
        while k is not None and k >= 0 and n_ < 100000:
            i0, j0 = divmod(k, NZ); x, z = cxz(i0, j0); pk = PAR[k]
            if pk is None or pk < 0: k = pk; n_ += 1; continue
            step_x = abs(pk // NZ - i0) == 1
            perp = ((i0, j0 + 1), (i0, j0 - 1)) if step_x else ((i0 + 1, j0), (i0 - 1, j0))
            medial = all(not (0 <= a_ < NX and 0 <= b_ < NZ) or D[a_ * NZ + b_] <= D[k] for a_, b_ in perp)
            w = 2 * D[k] * GS if medial else 1e9
            near_tgt = math.hypot(x - c[0], z - c[2]) < CFG.get('target_free', 5.0)
            if w < W and not near_tgt and not any(math.hypot(x - p[0], z - p[1]) <= p[2] for p in allow):
                key = (round(x / 4), round(z / 4))
                if key not in narrow or w < narrow[key][2]: narrow[key] = (x, z, w, a['name'])
            if os.environ.get('PRESHIP_DEBUG_ROUTE') == a['name'] and n_ % 4 == 0: print('ROUTE', a['name'], round(x, 1), round(z, 1), 'w', round(w, 1))
            k = PAR[k]; n_ += 1
    seen = []
    for x, z, w, nm in sorted(narrow.values(), key=lambda t: t[2]):
        if any(math.hypot(x - a, z - b) < 6 for a, b, _ in seen): continue
        seen.append((x, z, w)); hit('walkway', 'route to %s only %.1f wide (< %.0f)' % (nm, w, W), (x, 0, z))
    AG = CFG.get('agent_r', 1.8) / GS
    ARE = flood(START, lambda k: D[k] < AG)
    for a in ANCHORS:
        if a['kind'] not in ('door', 'debris', 'wallbuy', 'box', 'perk', 'power', 'zspawn') and not (a['kind'] == 'window' and CFG.get('agent_windows')): continue
        c = a['pos']; ok = False
        for f in faces(a):
            for dx in range(-8, 9):
                for dz in range(-8, 9):
                    ii, jj = cell(f[0] + dx * GS, f[2] + dz * GS)
                    if 0 <= ii < NX and 0 <= jj < NZ and ARE[ii * NZ + jj] and math.hypot(dx, dz) * GS <= 4.0 and los(f, ii * NZ + jj): ok = True; break
                if ok: break
            if ok: break
        if not ok and a['kind'] != 'zspawn': hit('walkway', 'agent r%.1f cannot reach %s' % (CFG.get('agent_r', 1.8), a['name']), c)
    log('walkway', len(HITS['walkway']))

# ================================================================== 7. wedge spaces: reachable, roofed lower than the avatar
if run('wedge'):
    allow = rx(CFG.get('wedge_ok')); GR = CFG.get('wedge_grad', .6); LOW = CFG.get('wedge_low', 4.0)
    def hr(k): return LOWH_OWN[k][1] if LOWH[k] else (0 if MESH[k] else HEAD)
    seen = bytearray(NX * NZ)
    for k0 in range(NX * NZ):
        if not LOWH[k0] or seen[k0] or not THIN[k0]: continue
        i, j = divmod(k0, NZ)
        entry = any(0 <= i + a < NX and 0 <= j + b < NZ and THIN[(i + a) * NZ + j + b] and not LOWH[(i + a) * NZ + j + b] and not MESH[(i + a) * NZ + j + b]
                    and HEAD - hr(k0) <= GR for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if not entry: continue
        reg, q = [k0], deque([k0]); seen[k0] = 1                               # follow the ceiling down while it drops gently
        while q:
            k = q.popleft(); i, j = divmod(k, NZ)
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ii, jj = i + a, j + b
                if 0 <= ii < NX and 0 <= jj < NZ:
                    n = ii * NZ + jj
                    if LOWH[n] and THIN[n] and not seen[n] and abs(hr(n) - hr(k)) <= GR: seen[n] = 1; reg.append(n); q.append(n)
        lo = min(hr(k) for k in reg); rs = set(reg)
        if not any(all(n in rs for n in (k + NZ, k - NZ, k + 1, k - 1)) for k in reg): continue   # a thin line under a handrail is no pocket
        nm = INST[LOWH_OWN[reg[0]][0]].name if LOWH_OWN[reg[0]][0] >= 0 else 'terrain'
        if lo > LOW or allow(nm) or len(reg) < CFG.get('wedge_min_cells', 6): continue
        px = sum(cxz(*divmod(k, NZ))[0] for k in reg) / len(reg); pz = sum(cxz(*divmod(k, NZ))[1] for k in reg) / len(reg)
        hit('wedge', 'wedge: ceiling of %s slopes from open space down to %.1f headroom (%d cells)' % (nm, lo, len(reg)), (px, 0, pz))
    log('wedge', len(HITS['wedge']))

# ================================================================== 8. stair / rail joins
if run('joins'):
    is_stair = rx(CFG.get('stairs', r'^Stair')); is_rail = rx(CFG.get('rails', r'(?i)rail'))
    for it in INST:
        if it.static: continue
        if is_stair(it.name):
            run_d = (it.R @ Vector((0, 0, -1))).normalized(); exl = (it.R @ Vector((1, 0, 0))).normalized()
            lxs = [(v - it.pos).dot(exl) for v in it.verts]; half = (max(lxs) - min(lxs)) / 2
            inner = [v for v, lx in zip(it.verts, lxs) if abs(lx) < half - .6]            # treads only: stringers + handrails sit outside
            if not inner: continue
            tread = max(v.y for v in inner)
            tv = [v for v in inner if tread - .25 <= v.y <= tread]
            p = max(tv, key=lambda v: v.dot(run_d))
            q = Vector((p.x, 0, p.z)) + run_d * .25
            h = ray(BV_SOL, OWN_SOL, (q.x, tread + .8, q.z), (0, -1, 0), 1.6, skip=it.id)
            if not h or abs(h[0].y - tread) > .2: hit('joins', '%s top: no landing within 0.25 past the last tread (%s)' % (it.name, 'drop %.2f' % (tread - h[0].y) if h else 'nothing'), (q.x, tread, q.z))
        elif is_rail(it.name) and not re.search(CFG.get('rails_skip', r'(?i)guard|grab'), it.name):
            ax = (it.R @ Vector((1, 0, 0))).normalized(); top = it.hi.y
            tv = [v for v in it.verts if v.y > top - .25]
            if not tv: continue
            for e in (max(tv, key=lambda v: v.dot(ax)), min(tv, key=lambda v: v.dot(ax))):
                near = BV_ALL.find_nearest_range(e, CFG.get('rail_join', .3))
                post = any(math.hypot(v.x - e.x, v.z - e.z) < .3 and v.y < e.y - 1.0 for v in it.verts)
                if not post and not any(OWN_ALL[n[2]] != it.id for n in near):
                    hit('joins', '%s end meets nothing within %.1f' % (it.name, CFG.get('rail_join', .3)), (e.x, e.y, e.z))
    log('joins', len(HITS['joins']))

# ================================================================== 9. glass / hollow fronts
if run('glass'):
    is_glass = rx(CFG.get('glass_names', r'(?i)glass|pane|window|shards'))
    glass_parts = {re.sub(r'_C\d+$', '', k) for k, m in PART_MAT.items() if m == 'Glass'}
    is_hollow = rx(CFG.get('hollow', r'^(CoolerBank|VendPair)'))
    gl = [it for it in INST if is_glass(it.name)]
    for it in INST:
        if is_hollow(it.name) and it.name not in glass_parts and not any(g.lo.x >= it.lo.x - .2 and g.hi.x <= it.hi.x + .2 and g.lo.z >= it.lo.z - .2 and g.hi.z <= it.hi.z + .2 for g in gl):
            hit('glass', '%s: hollow front with no separate glass prop in front' % it.name, (it.lo + it.hi) / 2)
    log('glass', len(HITS['glass']))

# ================================================================== 10. free-standing panels: see-through seams + single-sided faces
if run('panels'):
    is_panel = rx(CFG.get('panels', r'^(Rollup|DoorPanel|Shutter)'))
    is_ds = rx(CFG.get('double_sided', r'^(Rollup|DoorPanel|Shutter|DoorFrame)'))
    for it in INST:
        if it.static: continue
        if is_panel(it.name):
            bv = BVHTree.FromPolygons(it.verts, it.tris, all_triangles=True)
            ex, ey, ez = (it.R @ Vector((1, 0, 0))).normalized(), Vector((0, 1, 0)), (it.R @ Vector((0, 0, 1))).normalized()
            loc = [((v - it.pos).dot(ex), (v - it.pos).dot(ey), (v - it.pos).dot(ez)) for v in it.verts]
            lx0, lx1 = min(p[0] for p in loc), max(p[0] for p in loc); ly0, ly1 = min(p[1] for p in loc), max(p[1] for p in loc); lz0, lz1 = min(p[2] for p in loc), max(p[2] for p in loc)
            miss, first = 0, None; m = CFG.get('panel_inset', .4)
            yy = ly0 + m
            while yy < ly1 - m:
                xx = lx0 + m
                while xx < lx1 - m:
                    o = it.pos + ex * xx + ey * yy + ez * (lz0 - .5)
                    if bv.ray_cast(o, ez, (lz1 - lz0) + 1.0)[0] is None and BV_ALL.ray_cast(o, ez, (lz1 - lz0) + 1.0)[0] is None:
                        miss += 1; first = first or o + ez * .5
                    xx += .1
                yy += .05
            if miss: hit('panels', '%s: %d see-through rays (seams between slats)' % (it.name, miss), first)
        if is_ds(it.name):
            bm = bmesh.new()
            for v in it.verts: bm.verts.new(v)
            bm.verts.ensure_lookup_table()
            for t in it.tris:
                try: bm.faces.new([bm.verts[i] for i in t])
                except ValueError: pass
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
            yb = min(v.co.y for v in bm.verts) + CFG.get('open_edge_floor', .15)
            open_e = sum(1 for e in bm.edges if len(e.link_faces) == 1 and min(e.verts[0].co.y, e.verts[1].co.y) > yb); bm.free()
            if open_e > CFG.get('open_edge_max', 0): hit('panels', '%s: %d open edges (single-sided surface)' % (it.name, open_e), (it.lo + it.hi) / 2)
    log('panels', len(HITS['panels']))

# ================================================================== 11. night colour (palette under the game Look)
if run('night'):
    fol = rx(CFG.get('foliage')); hx = CFG.get('foliage_hue', [.2, .45]); vmin = CFG.get('ground_vmin', .25)
    for part, (r, g, b) in PART_COL.items():
        prop = re.sub(r'_C\d+$', '', part)
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if fol(prop) and g > r + 12:
            if CFG.get('foliage_fix'): h = .29                                 # BuildLevel2 recolours needles + leaves
            if not hx[0] <= h <= hx[1]: hit('night', '%s foliage hue %.2f (teal, not green)' % (part, h))
        if re.match(CFG.get('ground_statics', r'^Static_Ground'), prop) and v < vmin:
            hit('night', '%s ground/verge colour too dark (V %.2f < %.2f) under the night Look' % (part, v, vmin))
    log('night', len(HITS['night']))

# ================================================================== 12. window approach: zombies land + players repair here
if run('windows'):
    allow = rx(CFG.get('window_ok_props'))
    is_bar = rx(CFG.get('window_parts', r'(?i)barrier|brace|boarded|plank|winframe|pane|glass|shards|frame|tape|sawhorse|cone|flare'))
    DEPTH, LAND = CFG.get('window_depth', 4.0), CFG.get('window_land', 3.0)
    for a in ANCHORS:
        if a['kind'] != 'window': continue
        c = Vector(a['pos']); yw = math.radians(a.get('yaw', 0)); W = a['size'][0]
        out = Vector((-math.sin(yw), 0, -math.cos(yw))); inn = -out; side = Vector((math.cos(yw), 0, -math.sin(yw)))
        blockers = {}; land_hit = None
        for k in range(int(DEPTH / .5)):
            d = .9 + k * .5
            for m in range(int((W + 1) / .5) + 1):
                u = -(W + 1) / 2 + m * .5
                p = c + inn * d + side * u
                fy = HT(p.x, p.z) if not NEED_GRID else FLOOR[min(max(cell(p.x, p.z)[0], 0), NX - 1)][min(max(cell(p.x, p.z)[1], 0), NZ - 1)]
                r = BV_GRD.ray_cast(Vector((p.x, fy + .4, p.z)), Vector((0, 1, 0)), 4.0)
                if r[0] is None: continue
                o = OWN_GRD[r[2]]; nm = INST[o].name if o >= 0 else 'terrain'
                if INST[o].static or is_bar(nm) or allow(nm): continue
                blockers.setdefault(nm, []).append((d, u))
                if abs(d - LAND) <= 1.0 and abs(u) <= 1.5: land_hit = nm
        # landing point (zombies drop in here): a disc of radius window_clear around it, tested against each prop's
        # COLLISION shape: box-fidelity props block with their whole bounding box, not the visual mesh
        L = c + inn * CFG.get('window_land_at', 3.5); R = CFG.get('window_clear', 1.8)
        for it in INST:
            if it.static or not solid(it) or is_bar(it.name) or allow(it.name) or it.hi.y < .4 or it.lo.y > 4.5: continue
            if it.kind == 'box':
                dx = max(it.lo.x - L.x, 0, L.x - it.hi.x); dz = max(it.lo.z - L.z, 0, L.z - it.hi.z)
                d = math.hypot(dx, dz)
            else:
                if it.hi.x < L.x - R - 1 or it.lo.x > L.x + R + 1 or it.hi.z < L.z - R - 1 or it.lo.z > L.z + R + 1: continue
                d = min((math.hypot(v.x - L.x, v.z - L.z) for v in it.verts if .4 <= v.y <= 4.5), default=99)
            if d < R:
                hit('windows', '%s: landing point (%.1f, %.1f) only %.2f from %s (%s collision; needs %.1f)' % (a['name'], L.x, L.z, d, it.name, it.kind, R), (L.x, 0, L.z))
        for nm, pts in blockers.items():
            dmin = min(p[0] for p in pts)
            what = 'LANDING POINT blocked' if nm == land_hit else 'repair space blocked'
            hit('windows', '%s: %s by %s (%d samples, nearest %.1f in)' % (a['name'], what, nm, len(pts), dmin), (c.x + inn.x * dmin, 0, c.z + inn.z * dmin))
    log('windows', len(HITS['windows']))

# ================================================================== 13. wall-buy boards: flush, readable, nothing over them
if run('wallbuys') and CFG.get('wallbuys'):
    src = open(P(CFG['wallbuys']), encoding='utf8').read()
    spots = re.findall(r'Weapon = "(\w+)", Pos = Vector3\.new\(([-\d.]+), ([-\d.]+), ([-\d.]+)\), Normal = Vector3\.new\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)', src)
    BW, BH, READ = CFG.get('board_w', 4.6), CFG.get('board_h', 2.3), CFG.get('board_read', 6.0)
    BV_WB, OWN_WB = build_bvh([it for it in INST if not is_wall_item(it.name) and (it.static or solid(it))])
    for nm, x, y, z, nx, ny, nz in spots:
        p0 = Vector((float(x), float(y), float(z))); n = Vector((float(nx), float(ny), float(nz))).normalized(); t = Vector((0, 1, 0)).cross(n).normalized()
        # flush: the wall right behind every corner
        for u in (-BW / 2, 0, BW / 2):
            for v in (-BH / 2, BH / 2):
                r = BV_WB.ray_cast(p0 + t * u + Vector((0, v, 0)) + n * .5, -n, 1.0)
                if r[0] is None or abs(r[3] - .5) > .08:
                    hit('wallbuys', '%s board not flush at (%.1f, %.1f): %s' % (nm, u, v, 'open' if r[0] is None else '%.2f off' % (r[3] - .5)), p0); break
        # readable: no prop (collision shape) inside the volume in front of the board out to board_read studs
        for it in INST:
            if it.static or is_wall_item(it.name) or re.search(r'_Glow_', it.name): continue
            pts = [it.lo, it.hi, Vector((it.lo.x, it.lo.y, it.hi.z)), Vector((it.hi.x, it.hi.y, it.lo.z))] if it.kind == 'box' else it.verts
            inside = 0
            for v in (pts if it.kind != 'box' else [Vector((xx, yy, zz)) for xx in (it.lo.x, it.hi.x) for yy in (it.lo.y, it.hi.y) for zz in (it.lo.z, it.hi.z)]):
                d = (v - p0).dot(n); u = (v - p0).dot(t); h = v.y - p0.y
                if 0.05 < d < READ and abs(u) < BW / 2 and abs(h) < BH / 2: inside += 1
            if it.kind == 'box':                                            # AABB overlap with the reading box
                cs = [Vector((xx, yy, zz)) for xx in (it.lo.x, it.hi.x) for yy in (it.lo.y, it.hi.y) for zz in (it.lo.z, it.hi.z)]
                ds = [(c - p0).dot(n) for c in cs]; us = [(c - p0).dot(t) for c in cs]; hs = [c.y - p0.y for c in cs]
                inside = int(min(ds) < READ and max(ds) > .05 and min(us) < BW / 2 and max(us) > -BW / 2 and min(hs) < BH / 2 and max(hs) > -BH / 2)
            if inside: hit('wallbuys', '%s board blocked by %s within %.0f in front' % (nm, it.name, READ), p0)
        # no poster / flyer / other wall item on the board's patch
        for it in INST:
            if it.static or not is_wall_item(it.name): continue
            c = (it.lo + it.hi) / 2; off = c - p0
            ext = max(it.hi.x - it.lo.x, it.hi.z - it.lo.z) / 2; eh = (it.hi.y - it.lo.y) / 2
            if abs(off.dot(n)) < 1.0 and abs(off.dot(t)) < BW / 2 + ext + .3 and abs(off.y) < BH / 2 + eh + .3:
                hit('wallbuys', '%s board overlapped by wall item %s' % (nm, it.name), p0)
        # nothing painted over it, nothing too close to a door / window
        for a in ANCHORS:
            c = Vector(a['pos']); off = c - p0
            if a['kind'] in ('graffiti', 'decal', 'sign') and abs(off.dot(n)) < 1.0:
                sz = a['size']; hw = max(sz[0], sz[2]) / 2 if len(sz) > 2 else sz[0] / 2; hh = sz[1] / 2
                if abs(off.dot(t)) < BW / 2 + hw + CFG.get('board_margin', 1.0) and abs(off.y) < BH / 2 + hh + CFG.get('board_margin', 1.0):
                    hit('wallbuys', '%s board overlapped by %s %s (keep %.0f clear)' % (nm, a['kind'], a['name'], CFG.get('board_margin', 1.0)), p0)
            if a['kind'] in ('door', 'debris', 'window') and abs(off.dot(n)) < 3 and abs(off.dot(t)) < BW / 2 + a['size'][0] / 2 + CFG.get('board_door', 2.0) and abs(off.y - 0) < 12:
                hit('wallbuys', '%s board within %.1f of %s' % (nm, CFG.get('board_door', 2.0), a['name']), p0)
    log('wallbuys', len(HITS['wallbuys']))

# ================================================================== 14. decals / graffiti: bare wall behind the whole patch
if run('decals'):
    BV_D, OWN_D = build_bvh([it for it in INST if not is_wall_item(it.name)])   # visible geometry incl. glow strips + trims
    for a in ANCHORS:
        if a['kind'] not in ('graffiti', 'decal', 'sign'): continue
        c = Vector(a['pos']); yw = math.radians(a.get('yaw', 0)); sz = a['size']
        n = Vector((-math.sin(yw), 0, -math.cos(yw))); t = Vector((math.cos(yw), 0, -math.sin(yw)))
        if a['kind'] == 'decal' and abs(sz[1]) < .2: continue                    # floor decals (blood pools) lie flat
        bad = {}
        for u in (-.45, -.25, 0, .25, .45):
            for v in (-.45, 0, .45):
                q = c + t * (u * sz[0]) + Vector((0, v * sz[1], 0))
                for sd in (1, -1):                                           # the face is on whichever side has the wall
                    r = BV_D.ray_cast(q + n * sd * .6, -n * sd, 1.2)
                    if r[0] is None: continue
                    o = OWN_D[r[2]]; nm = INST[o].name if o >= 0 else 'terrain'
                    if r[3] < .5 and not nm.startswith('Static_Walls'): bad[nm] = bad.get(nm, 0) + 1
                    break
        for nm, k in bad.items():
            if k >= CFG.get('decal_hits', 2): hit('decals', '%s %s is crossed by %s (%d of 15 samples)' % (a['kind'], a['name'], nm, k), c)
        # seen from the room: sight lines from each sample out to 7 studs at 0 and +-40 degrees must be clear of props
        face = None
        for sd in (1, -1):                                                  # the room side = the side facing away from a wall
            r = BV_D.ray_cast(c + n * sd * .6, -n * sd, 1.2)
            if r[0] is not None and OWN_D[r[2]] >= 0 and INST[OWN_D[r[2]]].name.startswith('Static_Walls'): face = n * sd; break
        if face is None: continue                                           # mounted on a prop (signs): no wall to read it on
        vis = tot = 0; who = {}
        for u in (-.45, -.25, 0, .25, .45):
            for v in (-.45, 0, .45):
                q = c + t * (u * sz[0]) + Vector((0, v * sz[1], 0)) + face * .05
                for ang in (0, 40, -40):
                    d = Matrix.Rotation(math.radians(ang), 3, 'Y') @ face
                    rr = BV_D.ray_cast(q, d, CFG.get('decal_view', 7.0)); tot += 1
                    if rr[0] is None: vis += 1
                    else:
                        o = OWN_D[rr[2]]; nm = INST[o].name if o >= 0 else 'terrain'
                        if nm.startswith('Static_'): vis += 1          # walls / floors at a grazing angle are not 'in front'
                        else: who[nm] = who.get(nm, 0) + 1
        if tot and vis / tot < CFG.get('decal_visible', 0.9):
            hit('decals', '%s %s only %d%% visible from the room (blocked by %s)' % (a['kind'], a['name'], 100 * vis // tot, ', '.join(sorted(who, key=who.get, reverse=True)[:2])), c)
    log('decals', len(HITS['decals']))

# ================================================================== 15. facing: appliances turn their front (-Z) to the room, not the wall
if run('facing'):
    is_app = rx(CFG.get('appliances', r'^(Washer|Dryer|Vend|Cooler|Jukebox|Backbar|Coffee|Slush|IceChest|Change|Arcade|Gondola2W|Workbench|ToolChest)'))
    BV_F, OWN_F = build_bvh([it for it in INST if it.static and re.match(r'^Static_Walls', it.name)])
    for it in INST:
        if it.static or not is_app(it.name): continue
        front = (it.R @ Vector((0, 0, -1))).normalized(); c = (it.lo + it.hi) / 2
        half = max(abs((it.hi - it.lo).dot(front)), .5) / 2
        rf = BV_F.ray_cast(c, front, half + 1.2); rb = BV_F.ray_cast(c, -front, half + 1.2)
        if rf[0] is not None and (rb[0] is None or rf[3] < rb[3]):
            hit('facing', '%s faces the wall (front %.1f from it): turn it 180' % (it.name, rf[3] - half), c)
    log('facing', len(HITS['facing']))

# ================================================================== 16. z-fighting: same-facing coplanar faces that overlap
# (user 2026-12-12: chair seats, window glass, roofs flickered in Play). zfight.py (next to this file) finds them: faces of
# two different primitives (mesh islands) or objects, different colours, facing the same way, planes under .03 apart,
# outlines overlapping > .02 sq studs, at a spot a camera can see. The build's auto-nudge (zfight.nudge) moves the smaller
# face .04 in front (glass .04 back); this check must then find 0.
if run('zfight') and CFG.get('zfight'):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import zfight as ZF
    ZF.SAME = bool(CFG.get('zfight_same_colour'))
    OB2I = {ob.name: it for it in INST for ob in it.objs}
    ZSRC = ZF.collect([ob for it in INST for ob in it.objs])
    skip_zf = rx(CFG.get('zfight_skip'))
    keep = [s_ for s_ in ZSRC if not skip_zf(OB2I[s_.ob.name].name)]
    pairs, hidden, ntri = ZF.find(keep, vis=ZF.Vis(ZSRC))
    # interior maps (Lab): a face a camera can't reach doesn't flicker for anyone. zfight_zones: only faces with a sample
    # inside a zone anchor (the play volume; outside the shell = never seen). zfight_pressed: a face whose normal runs into
    # other geometry within that distance (a module's back pressed to its wall, a slab top under the next floor) is hidden.
    if CFG.get('zfight_zones') or CFG.get('zfight_pressed'):
        ZB = [(a['pos'], a['size']) for a in ANCHORS if a['kind'] == 'zone']; PR = CFG.get('zfight_pressed', 0)
        def in_zone(q):
            r = KMi @ q
            return any(abs(r.x - c[0]) <= s_[0] / 2 + .5 and c[1] - .5 <= r.y <= c[1] + s_[1] + .5 and abs(r.z - c[2]) <= s_[2] / 2 + .5 for c, s_ in ZB)
        def open_(q, n):
            return not PR or BV_ALL.ray_cast(q + n * 1e-3, n, PR)[0] is None
        kept = []
        for e in pairs:
            qs = [q for q in e['samples'] if (not ZB or in_zone(q)) and open_(q, e['n'])]
            if qs: e['pos'] = qs[0]; kept.append(e)
            else: hidden += 1
        pairs = kept
    AGG = {}
    for e in pairs:
        ia, ib = OB2I[keep[e['a'][0]].ob.name], OB2I[keep[e['b'][0]].ob.name]
        k = (min(ia.id, ib.id), max(ia.id, ib.id), ia.id == ib.id)
        g = AGG.setdefault(k, dict(area=0.0, e=e, ia=ia, ib=ib)); g['area'] += e['area']
    ZCLASS = defaultdict(int)
    cls = lambda s_: re.sub(r'(_s\d+c?|_v\d+|_\d+|\d+)+$', '', s_)
    for g in sorted(AGG.values(), key=lambda g: -g['area']):
        A_, B_, e = g['ia'], g['ib'], g['e']; n = KMi @ e['n']
        ZCLASS[cls(A_.name) if A_ is B_ else '%s / %s' % tuple(sorted((cls(A_.name), cls(B_.name))))] += 1
        what = A_.name + ' (two of its parts)' if A_ is B_ else '%s vs %s' % (A_.name, B_.name)
        hit('zfight', '%s: %.2f sq studs coplanar, same facing (n %.2f %.2f %.2f)' % (what, g['area'], n.x, n.y, n.z),
            KMi @ e['pos'] if e['pos'] is not None else None, colours=list(e['cols']))
    for k, c in sorted(ZCLASS.items(), key=lambda kv: -kv[1]): log('zfight class %-40s %d' % (k, c))
    log('zfight', len(HITS['zfight']), 'from', ntri, 'faces;', hidden, 'hidden pairs skipped')

# ================================================================== assembly (dawn-build R2.1): every piece held
# A prop's mesh islands (its primitives) form a contact graph: two islands touch when their surfaces intersect or a
# sample point (vertex, edge middle, face centre) of one lies within assembly_tol of the other. Each connected group of
# pieces must touch the world (floor, wall, ceiling, a neighbour prop) the same way. A group touching neither = a
# floating piece (bench arm short of the back post, book top over the books, rubble lumps in the air, balls off the bowl).
def _islands_of(vs, ts):
    par = list(range(len(vs)))
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for t in ts:
        ra = f(t[0]); par[f(t[1])] = ra; par[f(t[2])] = ra
    g = defaultdict(list)
    for t in ts: g[f(t[0])].append(t)
    out = []
    for tl in g.values():
        idx = sorted({i for t in tl for i in t}); m = {i: k for k, i in enumerate(idx)}
        pv = [vs[i] for i in idx]; pt = [(m[a], m[b], m[c]) for a, b, c in tl]
        S = list(pv) + [(pv[a] + pv[b] + pv[c]) / 3 for a, b, c in pt] + [(pv[a] + pv[b]) / 2 for a, b, c in pt] + [(pv[b] + pv[c]) / 2 for a, b, c in pt]
        S = S[::max(1, len(S) // 400)]
        lo = Vector((min(v.x for v in pv), min(v.y for v in pv), min(v.z for v in pv))); hi = Vector((max(v.x for v in pv), max(v.y for v in pv), max(v.z for v in pv)))
        out.append(dict(bvh=BVHTree.FromPolygons(pv, pt, all_triangles=True), S=S, lo=lo, hi=hi))
    return out
def _near(a, b, tol):
    return all(a['lo'][k] - tol <= b['hi'][k] and b['lo'][k] - tol <= a['hi'][k] for k in range(3))
_AX = [Vector(v) for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
def _enclosed(bvh, p, reach):
    # p inside y's shell even when the shell is open on one side (a spear tip cone over its bar, a lamp shade over its
    # bulb, a cap on a post): 5 of 6 axis rays meet it
    return sum(1 for d in _AX if bvh.ray_cast(p, d, reach)[0] is not None) >= 5
def _touch(a, b, tol):
    if not _near(a, b, tol): return False
    if a['bvh'].overlap(b['bvh']): return True
    for (x, y) in ((a, b), (b, a)):
        inb = [p for p in x['S'] if y['lo'].x - tol <= p.x <= y['hi'].x + tol and y['lo'].y - tol <= p.y <= y['hi'].y + tol and y['lo'].z - tol <= p.z <= y['hi'].z + tol]
        for p in inb:
            if y['bvh'].find_nearest(p, tol)[0] is not None: return True
        reach = (y['hi'] - y['lo']).length
        for p in inb[::max(1, len(inb) // 24)]:
            if _enclosed(y['bvh'], p, reach): return True
    return False
_IBVH = {}
def _inst_isl(it):
    if it.id not in _IBVH:
        _IBVH[it.id] = dict(bvh=BVHTree.FromPolygons(it.verts, it.tris, all_triangles=True), S=[], lo=it.lo, hi=it.hi)
    return _IBVH[it.id]
if run('assembly') and CFG.get('assembly'):
    TOL = CFG.get('assembly_tol', .05); skip_a = rx(CFG.get('assembly_skip'))
    KITC = {}; NFLOAT = defaultdict(int)
    for it in INST:
        if it.static or skip_a(it.name) or len(it.tris) > 20000: continue
        isl = _islands_of(it.verts, it.tris)
        mounted = is_hanging(it.name) or is_wall_item(it.name)                # fixtures: the whole body must touch its wall / ceiling
        if len(isl) < 2 and not mounted: continue
        n = len(isl); par = list(range(n))
        def f(a):
            while par[a] != a: par[a] = par[par[a]]; a = par[a]
            return a
        for i in range(n):
            for j in range(i + 1, n):
                if f(i) != f(j) and _touch(isl[i], isl[j], TOL): par[f(j)] = f(i)
        comps = defaultdict(list)
        for i in range(n): comps[f(i)].append(i)
        if len(comps) < 2 and not mounted: continue                              # one held-together body on a floor: contact's job
        nb = [o for o in INST if o.id != it.id and all(o.lo[k] - TOL <= it.hi[k] and it.lo[k] - TOL <= o.hi[k] for k in range(3))]
        for c in comps.values():
            if any(_touch(isl[i], _inst_isl(o), TOL) for i in c for o in nb if _near(isl[i], _inst_isl(o), TOL)): continue
            lo = isl[c[0]]['lo']; NFLOAT[it.name] += 1
            if NFLOAT[it.name] <= 3:
                hit('assembly', '%s: %d piece(s) touching nothing (%.1f x %.1f x %.1f)' % (it.name, len(c), *(isl[c[0]]['hi'] - lo)), lo, group=it.group)
    for k, v in sorted(NFLOAT.items(), key=lambda kv: -kv[1]): log('assembly %-32s %d floating groups' % (k, v))
    log('assembly', len(HITS['assembly']), 'hits,', sum(NFLOAT.values()), 'floating groups in', len(NFLOAT), 'props')

# ================================================================== undersides (R3.1): closed from below
# For every shelter prop (colonnade, gazebo, porch): eye points on its floor under its roof look up at points just over
# the roof inside its footprint. Each sight line must meet a FRONT face (normal toward the eye) before it gets there: no
# sky through a slit, no back face of a one-sided roof cone, no open beam end.
if run('undersides') and CFG.get('shelters'):
    is_sh = rx(CFG['shelters'])
    for it in INST:
        if not is_sh(it.name): continue
        me = _inst_isl(it); top = it.hi.y + .5; bad = 0; tot = 0; ex = None; exs = []
        gx = [it.lo.x + (it.hi.x - it.lo.x) * (k + .5) / 8 for k in range(8)]; gz = [it.lo.z + (it.hi.z - it.lo.z) * (k + .5) / 8 for k in range(8)]
        tg = []; eyes = []
        for x in gx:
            for z in gz:
                hd = me['bvh'].ray_cast(Vector((x, top, z)), Vector((0, -1, 0)), top - it.lo.y + 1)
                if hd[0] is None: continue
                tg.append(Vector((x, top, z)))
                fl = ray(BV_ALL, OWN_ALL, (x, it.lo.y + 3.0, z), (0, -1, 0), 6.0)
                if fl:
                    e = fl[0] + Vector((0, 5.0, 0)); up = me['bvh'].ray_cast(e, Vector((0, 1, 0)), 40)
                    # (an eye inside a solid - a grid point in a column - is no player view: every look from it hits that
                    # solid's back faces; skip it)
                    ins = any((lambda h: h is not None and h[1].dot(Vector(dv)) > 0)(ray(BV_ALL, OWN_ALL, e, dv, 2.0)) for dv in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)))
                    if up[0] is not None and up[0].y - e.y > .5 and not ins: eyes.append(e)
        for e in eyes[::max(1, len(eyes) // 12)]:
            for t in tg:
                d = t - e
                if d.y < .3 * d.length: continue                                 # 17 deg+ up only (flat looks out of the open sides)
                tot += 1; r = ray(BV_ALL, OWN_ALL, e, d, d.length)
                if r is None or r[1].dot(d) > 0:
                    bad += 1; ex = ex or ((r[0] if r else t), 'sky' if r is None else 'back face of %s' % INST[r[2]].name)
                    if r is not None: exs.append((round(r[0].x, 1), round(r[0].y, 1), round(r[0].z, 1)))
        if bad: hit('undersides', '%s: %d of %d up-looks see %s (hits %s)' % (it.name, bad, tot, ex[1], sorted(set(exs))[:8]), ex[0], group=it.group)
        else: log('undersides %s: %d up-looks closed' % (it.name, tot))
    log('undersides', len(HITS['undersides']))

# ------------------------------------------------------------------ report
OUT = os.path.abspath(A.out or os.path.join(MAPDIR, 'preship'))
os.makedirs(OUT, exist_ok=True)
total = sum(len(v) for v in HITS.values())
lines = ['# Pre-ship gate: %s' % CFG.get('name', os.path.basename(MAPDIR)), '',
         'Verdict: **%s** (%d hits). Coordinates are Roblox studs.' % ('PASS' if total == 0 else 'FAIL', total), '']
NAMES = ['contact', 'wall_flush', 'overlap', 'closure', 'fence_cover', 'walkway', 'wedge', 'joins', 'glass', 'panels', 'night', 'windows', 'wallbuys', 'decals', 'facing', 'zfight', 'assembly', 'undersides']
for n in NAMES:
    if not run(n): continue
    lines.append('## %s: %d' % (n, len(HITS[n])))
    for h in HITS[n][:CFG.get('max_list', 60)]:
        lines.append('- %s%s' % (h['msg'], ' @ (%s)' % ', '.join('%g' % c for c in h['pos']) if h['pos'] else ''))
    if len(HITS[n]) > CFG.get('max_list', 60): lines.append('- ... %d more in preship.json' % (len(HITS[n]) - CFG.get('max_list', 60)))
    lines.append('')
open(os.path.join(OUT, 'preship.md'), 'w', encoding='utf8').write('\n'.join(lines))
json.dump({n: HITS[n] for n in NAMES}, open(os.path.join(OUT, 'preship.json'), 'w'), indent=1)
print('\n'.join(lines))
print('PRESHIP_%s hits=%d -> %s' % ('OK' if total == 0 else 'FAILED', total, OUT), flush=True)
sys.exit(0 if total == 0 else 1)
