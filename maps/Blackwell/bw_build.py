# Blackwell export build: bw_map items -> bw_map.blend in the skill exporter's layout (Kit + Map collections),
# material_map.json, anchors.json (gameplay hooks), previews/map_stats.json.
#   blender -b --factory-startup --python bw_build.py
# then: blender -b bw_map.blend --python <skill>/scripts/roblox_export.py -- --name Blackwell --materials --budget 230000
#       --prop-budget 6000 --hero-budget 20000 --float-ok "<hang regex>"   (see SETUP.md)
import sys, os, math, json, hashlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector, Matrix, Euler
from bw_kit import *
from pro_lib import clean, KM, r2b
import bw_map, bw_plan as PN, bw_zones as BZ
from bw_place import placed

clean(); G.MATS.clear()
SC = bpy.context.scene
KIT = bpy.data.collections.new('Kit'); SC.collection.children.link(KIT)
MAP = bpy.data.collections.new('Map'); SC.collection.children.link(MAP)
SUB = {}


def sub(name):
    if name not in SUB:
        c = bpy.data.collections.new(name); MAP.children.link(c); SUB[name] = c
    return SUB[name]


GROUP = {'static': 'Static', 'prop': 'Props', 'wall': 'Props', 'hang': 'Fixtures', 'loose': 'Props', 'door': 'Doors'}
LIB = {}; COUNT = {}; TRIS = [0, 0]; NAMES = {}; STRIS = {}


def _local(P, loc, rot):
    """undo bw_place.placed(): world-baked verts back to the prop's own frame"""
    e = Euler([math.radians(a) for a in rot], 'YXZ').to_matrix(); ei = e.inverted(); o = Vector(loc)
    for mb in [P.solid] + list(P.glow.values()): mb.V = [tuple(ei @ (Vector(v) - o)) for v in mb.V]


def _sig(P):
    h = hashlib.md5()
    for mb in [P.solid] + [P.glow[k] for k in sorted(P.glow)]:
        h.update(str(len(mb.V)).encode())
        for v in mb.V[::max(1, len(mb.V) // 64)]: h.update(('%.2f,%.2f,%.2f;' % v).encode())
    return h.hexdigest()[:10]


def _cull(P, kind):
    """drop faces nobody sees: bottoms of grounded props (on y 0), backs of wall props (on z 0)"""
    for mb in [P.solid]:
        keep_F, keep_UV, keep_SM = [], [], []
        for f, uv, sm in zip(mb.F, mb.UV, mb.SM):
            vs = [Vector(mb.V[i]) for i in f]
            nrm = (vs[1] - vs[0]).cross(vs[2] - vs[0])
            if nrm.length > 1e-9:
                nrm.normalize()
                if kind in ('prop', 'loose') and nrm.y < -.98 and max(abs(v.y) for v in vs) < .06: continue
                if kind == 'wall' and nrm.z > .98 and max(abs(v.z) for v in vs) < .06: continue
            keep_F.append(f); keep_UV.append(uv); keep_SM.append(sm)
        mb.F, mb.UV, mb.SM = keep_F, keep_UV, keep_SM


SAME = {}      # (name, cull class, vertex counts) -> [(vertex lists, sig)]: one kit mesh per shape, whatever the float noise


def _verts(P): return [P.solid.V] + [P.glow[k].V for k in sorted(P.glow)]


def _same(va, vb, tol=.02):
    for a, b in zip(va, vb):
        for p, q in zip(a, b):
            if abs(p[0] - q[0]) > tol or abs(p[1] - q[1]) > tol or abs(p[2] - q[2]) > tol: return False
    return True


def kit(P, kind):
    """one kit mesh per distinct shape. The md5 of rounded coords split one shape into up to 10 meshes (Bulkhead ..
    Bulkhead_v10: un-baking a placement leaves ~1e-6 noise that flips a %.2f digit): a tolerance match against the
    shapes already kept (same name, same cull class, same counts) catches those duplicate meshes"""
    sig = _sig(P)
    cls = 'g' if kind in ('prop', 'loose') else ('w' if kind == 'wall' else 'n')
    key = (P.name, cls, tuple(len(v) for v in _verts(P)), tuple(sorted(P.glow)))
    if sig not in LIB:
        for vs, s2 in SAME.get(key, []):
            if _same(vs, _verts(P)): return LIB[s2]
    if sig not in LIB:
        SAME.setdefault(key, []).append(([list(v) for v in _verts(P)], sig))
        n = NAMES.get(P.name, 0); NAMES[P.name] = n + 1
        if n: P.name = '%s_v%d' % (P.name, n + 1)
        _cull(P, kind)
        meshes = G.to_kit(P, KIT)
        for ob in list(KIT.objects):
            if ob.data in meshes.values(): ob.hide_render = True
        LIB[sig] = (meshes, P.tris, P.name)
    return LIB[sig]


def _ucol(uv):
    u = uv[0] if isinstance(uv[0], (int, float)) else uv[0][0]
    import pro_lib; return min(len(G.PAL.names) - 1, int(u * pro_lib.NCOL))


def split_ramps(P):
    """one static object per palette ramp (<Name>_<ramp>): the exporter caps a mesh at 8 (material, colour) parts and merges
    the rest into the nearest colour of ANY material (lino floors came out Brick), so a static never mixes ramps"""
    cols = {}
    for f, uv, sm in zip(P.solid.F, P.solid.UV, P.solid.SM): cols.setdefault(_ucol(uv), []).append((f, uv, sm))
    if len(cols) <= 1: return [P]
    out = []
    for c, faces in sorted(cols.items()):
        Q = Prop('%s_%s' % (P.name, G.PAL.names[c])); remap = {}
        for f, uv, sm in faces:
            nf = []
            for i in f:
                if i not in remap: remap[i] = len(Q.solid.V); Q.solid.V.append(P.solid.V[i])
                nf.append(remap[i])
            Q.solid.F.append(tuple(nf)); Q.solid.UV.append(uv); Q.solid.SM.append(sm)
        out.append(Q)
    out[0].glow = P.glow
    return out


items = bw_map.build()


def _top(it):
    """world point on top of a placed prop at its footprint centre (a table / desk / cart top): highest vertex within
    0.8 of the centre (the item's verts are still world-baked here)"""
    V = it.P.solid.V
    xs, zs = [v[0] for v in V], [v[2] for v in V]
    cx, cz = (min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2
    ys = [v[1] for v in V if abs(v[0] - cx) < .8 and abs(v[2] - cz) < .8]
    return (cx, max(ys) if ys else max(v[1] for v in V), cz)


SPOT_POS = []                                   # resolved before the kit loop un-bakes the items' verts
for (name, kind, where, yaw, attrs) in BZ.SPOTS:
    SPOT_POS.append((name, kind, where if isinstance(where, tuple) else _top(where), yaw, attrs))


def rests(it):
    import bw_place
    return bw_place.rest_fault(it.P.solid.V, it.P.solid.F)


bad_rest = []
for it in items:
    if it.kind in ('loose', 'prop') and not it.P.name.startswith(('Puddle', 'Gravel', 'Paper', 'BookSpill', 'Hedge', 'DeadTree', 'Rubble', 'PillSpill')):
        why = rests(it)
        if why: bad_rest.append('%s @ (%.1f, %.1f, %.1f): %s' % (it.P.name, *(it.loc if any(it.loc) else [sum(v[i] for v in it.P.solid.V) / len(it.P.solid.V) for i in range(3)]), why))
for b in bad_rest: print('REST', b)
print('RESTS_UNSTABLE', len(bad_rest))
# ---- wall fixtures onto the VISIBLE wall face (dawn-build R2.3; user 2026-12-12: bulkheads floated off the walls): each
# BulkheadWall's back plane moves along its back normal onto the first static face behind it (rays from its back corners
# + centre, the nearest hit wins). preship wall_flush then proves gap <= .05.
from mathutils.bvhtree import BVHTree
SNAP_WALL = ('BulkheadWall',)
_SBVH = {}
def _static_bvh(k, it):
    if k not in _SBVH:
        V = [Vector(v) for v in it.P.solid.V]
        _SBVH[k] = (BVHTree.FromPolygons(V, it.P.solid.F), Vector([min(v[i] for v in V) for i in range(3)]), Vector([max(v[i] for v in V) for i in range(3)]))
    return _SBVH[k]
STATICS = [(k, it) for k, it in enumerate(items) if it.kind == 'static' and it.P.solid.V]
def cast_static(o, d, dist):
    best = None
    for k, it in STATICS:
        b, lo, hi = _static_bvh(k, it)
        if not all(min(o[i], o[i] + d[i] * dist) - .1 <= hi[i] and max(o[i], o[i] + d[i] * dist) + .1 >= lo[i] for i in range(3)): continue
        h = b.ray_cast(o, d, dist)
        if h[0] is not None and (best is None or h[3] < best[3]): best = h
    return best
SNAPPED = []
for it in items:
    if it.kind != 'wall' or not it.P.name.startswith(SNAP_WALL): continue
    n = (Euler([math.radians(a) for a in it.rot], 'YXZ').to_matrix() @ Vector((0, 0, 1))).normalized()
    V = [Vector(v) for v in it.P.solid.V]; bp = max(v.dot(n) for v in V)
    back = [v for v in V if v.dot(n) > bp - .02]
    c = sum(back, Vector()) / len(back); pts = [c] + sorted(back, key=lambda v: -(v - c).length)[:4]
    hs = [cast_static(p - n * .5, n, 4.0) for p in pts]
    gaps = [h[0].dot(n) - bp for h in hs if h]
    if not gaps: print('SNAP_MISS', it.P.name, tuple(round(x, 1) for x in c)); continue
    g = (hs[0][0].dot(n) - bp) if hs[0] else min(gaps)   # the centre ray = the wall face (a corner ray can catch a rail / cornice)
    if max(gaps) - min(gaps) > .1: print('SNAP_UNEVEN', it.P.name, tuple(round(x, 1) for x in c), [round(x, 2) for x in gaps])
    placed(it.P, tuple(n * g)); SNAPPED.append(round(g, 2))
    if any(it.loc) or any(it.rot): it.loc = tuple(Vector(it.loc) + n * g)          # (all-zero = verts baked: the kit pivots on the bbox)
print('SNAP_WALL', len(SNAPPED), 'moved', SNAPPED)
# ceiling fixtures (R2.3: a pendant's rose, a bulkhead's back, a work light's flex reach the ceiling; review 2026-12-12:
# pendants hung .25 under it, theatre bulkheads 1.6): every 'hang' item moves up onto the first static face over its top
SNAPPED = []
for it in items:
    if it.kind != 'hang' or not it.P.solid.V or not it.P.name.startswith(('PendantGlobe', 'Bulkhead', 'BareBulb', 'TubeBatten', 'WorkLight', 'PipeRun')): continue
    V = [Vector(v) for v in it.P.solid.V]; top = max(v.y for v in V)
    tv = [v for v in V if v.y > top - .02]; c = sum(tv, Vector()) / len(tv)
    hs = [h for h in (cast_static(p - Vector((0, .3, 0)), Vector((0, 1, 0)), 4.0) for p in [c] + tv[:6]) if h]
    if not hs: continue
    g = min(h[0].y for h in hs) - top
    if .03 < g < 3.6:
        placed(it.P, (0, g - .02, 0)); SNAPPED.append(round(g, 2))
        if any(it.loc) or any(it.rot): it.loc = (it.loc[0], it.loc[1] + g - .02, it.loc[2])
print('SNAP_CEIL', len(SNAPPED), 'moved', SNAPPED)

# ---- door clear openings (dawn-build R3.3; user 2026-12-12: gaps at the leaves' sides and top): the visible jambs + head
# of every double-door opening measured with rays in the leaves' depth band; BuildBlackwell fills them (gap .05)
DOOR_GEO = [(k, it) for k, it in enumerate(items) if it.kind not in ('door', 'hang') and it.P.solid.V]
def cast_any(o, d, dist, near):
    best = None
    for k, it in near:
        b, lo, hi = _static_bvh(k, it)
        h = b.ray_cast(o, d, dist)
        if h[0] is not None and (best is None or h[3] < best[3]): best = h
    return best
def door_clear(x, y, z, yaw, w, hh):
    r = Vector((math.cos(math.radians(yaw)), 0, -math.sin(math.radians(yaw)))); n = Vector((-math.sin(math.radians(yaw)), 0, -math.cos(math.radians(yaw))))
    o = Vector((x, y, z)); near = []
    for k, it in DOOR_GEO:
        b, lo, hi = _static_bvh(k, it)
        if lo.x <= x + w and hi.x >= x - w and lo.z <= z + w and hi.z >= z - w and lo.y <= y + hh + 2 and hi.y >= y: near.append((k, it))
    cl = cr = top = None
    for d in (-.3, 0.0, .3, .55):
        for yy in [1.0 + k * (hh - 2.0) / 4 for k in range(5)]:
            for sg in (-1, 1):
                h = cast_any(o + n * d + Vector((0, yy, 0)), r * sg, w, near)
                dd = h[3] if h else w / 2 + 1
                if sg > 0: cr = dd if cr is None else min(cr, dd)
                else: cl = dd if cl is None else min(cl, dd)
        for u in [-w / 2 + .4 + k * (w - .8) / 4 for k in range(5)]:
            h = cast_any(o + n * d + r * u + Vector((0, 1.0, 0)), Vector((0, 1, 0)), hh + 2, near)
            tt = (h[3] + 1.0) if h else hh
            top = tt if top is None else min(top, tt)
    return round(cl, 3), round(cr, 3), round(top, 3)
_BB = {k: (min(v[0] for v in it.P.solid.V), max(v[0] for v in it.P.solid.V), min(v[2] for v in it.P.solid.V), max(v[2] for v in it.P.solid.V)) for k, it in DOOR_GEO}
for (x, z, w, y, hh, kind) in PN.DOORS:                        # BVHs now: the kit loop below un-bakes the props' verts
    for k, it in DOOR_GEO:
        b = _BB[k]
        if b[0] <= x + w and b[1] >= x - w and b[2] <= z + w and b[3] >= z - w: _static_bvh(k, it)
DOOR_GEO = [(k, it) for k, it in DOOR_GEO if k in _SBVH]

for it in items:
    if it.kind == 'static':
        for Q in split_ramps(it.P): G.to_kit(Q, sub('Static'))
        TRIS[1] += it.P.tris; STRIS[it.P.name] = STRIS.get(it.P.name, 0) + it.P.tris; continue
    P = it.P
    if it.kind in ('loose', 'door') or (not any(it.loc) and not any(it.rot)):         # rotation baked: pivot at the footprint centre
        V = P.solid.V or [v for mb in P.glow.values() for v in mb.V]
        xs, ys, zs = [v[0] for v in V], [v[1] for v in V], [v[2] for v in V]
        loc, rot = ((min(xs) + max(xs)) / 2, min(ys), (min(zs) + max(zs)) / 2), (0, 0, 0)
    else:
        loc, rot = it.loc, it.rot
    _local(P, loc, rot)
    meshes, tris, nm = kit(P, it.kind)
    R = Euler([math.radians(a) for a in rot], 'YXZ').to_matrix()
    M = Matrix.Translation(r2b(loc)) @ (KM @ R @ KM.inverted()).to_4x4()
    for me in meshes.values():
        ob = bpy.data.objects.new(me.name, me); ob.matrix_world = M; sub(GROUP[it.kind]).objects.link(ob)
        if '_Glow_' in me.name: ob.visible_shadow = False
    COUNT[nm] = COUNT.get(nm, 0) + 1; TRIS[0] += tris
bpy.context.view_layer.layer_collection.children['Kit'].exclude = True

# ---- z-fight auto-nudge (user 2026-12-12: seats, glass, roofs flickered): every visible pair of same-facing coplanar
# faces of two primitives gets its thinner / smaller face moved .04 in front (glass .04 back into its frame), on the mesh
# itself, so every rebuild applies it; preship's zfight check must then find 0 (maps/_gate/zfight.py)
sys.path.insert(0, os.path.join(HERE, '..', '_gate'))
import zfight as ZF
bpy.context.view_layer.update()                                # world matrices current before the world-space test
ZF_PER, ZF_LEFT = ({}, []) if os.environ.get('ZF_OFF') else ZF.nudge([o for o in MAP.all_objects if o.type == 'MESH'], glass_u=G.PAL.u('glass'))   # ZF_OFF=1: measure without
print('ZFIGHT_NUDGED', sum(ZF_PER.values()), 'LEFT', len(ZF_LEFT))
json.dump(ZF.MOVES, open(os.path.join(HERE, 'previews', 'zfight_moves.json'), 'w'))

# ---- Roblox materials per palette ramp (scripts/roblox_materials.py)
import roblox_materials as RM
MATERIALS = {'plaster': 'Plaster', 'paint': 'Plaster', 'tile': 'Ceramic Tiles', 'terrazzo': 'Marble', 'lino': 'SmoothPlastic',
             'oak': 'Wood', 'brick': 'Brick', 'iron': 'Metal', 'brass': 'Metal', 'steel': 'DiamondPlate', 'canvas': 'Fabric',
             'concrete': 'Concrete', 'glass': 'Glass', 'hedge': 'LeafyGrass', 'red': 'SmoothPlastic'}
MATERIALS = {k: v.replace(' ', '') if v != 'Ceramic Tiles' else 'CeramicTiles' for k, v in MATERIALS.items()}
MATERIALS['steel'] = 'Metal'
MATERIALS['terrazzo'] = 'Granite'        # Marble's normal map read as rippled water at night (review 2026-12-09)
OVERRIDES = {'Roof_': {'iron': 'Slate', 'concrete': 'Slate'}, 'Ground': {'hedge': 'Grass'}, 'Gravel': {'concrete': 'Pebble'},
             'Bookcase': {'brick': 'Fabric', 'red': 'Fabric'}, 'PharmShelf': {'brick': 'Fabric', 'red': 'Fabric'},   # cloth book spines
             'TreatCouch': {'brick': 'Leather', 'red': 'Leather'}, 'Armchair': {'brick': 'Fabric'},
             'ElevCar': {'brick': 'Concrete'}, 'Rubble_': {'brick': 'Concrete'}, 'CollapsedFlight': {'brick': 'Concrete'}, 'DoorBarricade': {'brick': 'Concrete'}}   # loose bricks: Brick stripes read as meat on lumps
RM.write_map(G.PAL, MATERIALS, os.path.join(HERE, 'material_map.json'), overrides=OVERRIDES)

# ---- gameplay hooks (vault/map-building.md kinds): zone doors with costs, zombie windows, spawns, stations, lights
A = []
def anchor(name, kind, group, pos, yaw=0.0, size=(1, 1, 1), **attrs):
    A.append({'name': name, 'kind': kind, 'group': group, 'pos': [round(c, 2) for c in pos], 'yaw': round(yaw % 360, 1),
              'size': list(size), 'attrs': attrs})
# zones after the 2026-12-11 rework: Floor 2 is closed (X: no zone), the suite joined Z5, the Warden's office is zone 6
# (opened by the power, never bought); 750 -> 1000 -> 1250 -> basement 1500; Sub-Level B (9) only after the R15 boss
ZORDER = {'Z1': 1, 'Z2': 2, 'Z3': 3, 'Z4': 4, 'Z5': 5, 'WO': 6, 'Z8': 8, 'Z9': 9, 'X': 0}
COST = {2: 750, 3: 1000, 4: 1000, 5: 1250, 6: 0, 8: 1500, 9: 0}
def zone_at(x, z, y):
    """zone number at a point: its room's zone; the walled garden (airing court) is zone 2 with the loggia; other outdoors 0"""
    r = PN.room_at(x, z, y)
    if r: return ZORDER.get(r[8], 0)
    gx0, gx1, gz0, gz1 = PN.GARDEN
    return 2 if (gx0 < x < gx1 and gz0 < z < gz1 and y < 8) else 0
def opening(x, z, y):
    """the two zones either side of a wall opening + the yaw whose LookVector points from side a to side b
    (z-wall: probes along z; x-wall: probes along x). LookVector = (-sin yaw, 0, -cos yaw)."""
    za, zb = zone_at(x + .01, z + 1.5, y + 2), zone_at(x + .01, z - 1.5, y + 2)     # a: +z, b: -z
    if PN.room_at(x + .01, z + 1.5, y + 2) is not PN.room_at(x + .01, z - 1.5, y + 2) and (za or zb):
        return za, zb, 0.0                                                        # +z -> -z
    za, zb = zone_at(x + 1.5, z + .01, y + 2), zone_at(x - 1.5, z + .01, y + 2)     # a: +x, b: -x
    return za, zb, 90.0                                                           # +x -> -x
for k, (x, z, w, y, hh, kind) in enumerate(PN.DOORS):
    za, zb, yaw = opening(x, z, y)
    if not (za and zb): continue                                                  # to the unplayable outdoors: stays shut
    hi_z = max(za, zb)
    if kind == 'power':                                                           # Warden's office: only the generator opens it
        cl, cr, ct = door_clear(x, y, z, yaw, w, hh); print('DOOR_CLEAR', k, (x, z), w, hh, '->', cl, cr, ct)
        anchor('Door%d_Z%d' % (k, hi_z), 'door', 'Doors', (x, y, z), yaw, size=(w, hh, 1), Zone=hi_z, Opens=hi_z, Cost=0, Kind='power', ClearL=cl, ClearR=cr, ClearTop=ct)
    elif kind in ('door', 'open', 'front', 'cell'):
        if za != zb and kind != 'cell':
            cl, cr, ct = door_clear(x, y, z, yaw, w, hh); print('DOOR_CLEAR', k, (x, z), w, hh, '->', cl, cr, ct)
            anchor('Door%d_Z%d' % (k, hi_z), 'door', 'Doors', (x, y, z), yaw, size=(w, hh, 1), Zone=hi_z, Opens=hi_z, Cost=COST.get(hi_z, 1000), Kind=kind, ClearL=cl, ClearR=cr, ClearTop=ct)
    elif kind in ('debris', 'chain', 'board'):
        anchor('Debris%d_Z%d' % (k, hi_z), 'debris', 'Doors', (x, y, z), yaw, size=(w, hh, 1), Zone=hi_z, Opens=hi_z, Cost=COST.get(hi_z, 1000), Kind=kind)
for k, (x, z, w, s0, s1, y, kind) in enumerate(PN.WINDOWS):
    if kind == 'zwin':
        za, zb, yaw = opening(x, z, y)
        a_in = bool(za) and PN.room_at(x + (0 if yaw == 0 else 1.5), z + (1.5 if yaw == 0 else 0), y + 2) is not None   # is the + side a room?
        inside = za if a_in else zb
        if not a_in: yaw = (yaw + 180) % 360                                      # LookVector a->b; it must point OUT of the room
        anchor('ZWindow%d' % k, 'zwindow', 'Windows', (x, y + s0, z), yaw, size=(w, s1 - s0, 1), Zone=inside or 1, Boards=6)
for it in items:
    n = it.note.lower()
    if not n: continue
    p = it.loc if any(it.loc) else (0, 0, 0)
    if 'mystery box' in n: anchor('BoxSpot_%s' % it.name, 'box', 'Stations', p, 180 if it.name == 'Gazebo' else it.rot[1])  # Gazebo box faces north into the garden (user 2026-12-14)
    if 'perk' in n: anchor('Perk_%s' % it.name, 'perk', 'Stations', p, it.rot[1])
    if 'gunsmith' in n: anchor('Gunsmith', 'gunsmith', 'Stations', p, it.rot[1])
    if 'generator' in n: anchor('Generator', 'power', 'Stations', p, it.rot[1])
    if 'vault cell' in n: anchor('VaultCell', 'vaultcell', 'Stations', (p[0], p[1] + 1.0, p[2]), it.rot[1])   # on the plinth top (1.0)
    if 'vault door' in n: anchor('VaultDoor', 'exit', 'Stations', p, it.rot[1])
    if 'spawn' in n and 'cell door' in n: anchor('CellSpawn_%d' % len(A), 'zspawn', 'Spawns', p, it.rot[1], Burst=True)
anchor('PlayerSpawn', 'spawn', 'Spawns', (0, 0, -20), 180)   # faces +Z, into the hall (user 2026-12-14: spawned looking the wrong way)
# contract spots (bw_zones.SPOTS): fuse candidates, Sub-Level B seal, Warden's office key part + tape recorder, patient
# files, the landing perk. Numbered per kind (FuseSpot_1..n); 'seal' / single spots keep their own names
NUM = {}
for (name, kind, p, yaw, attrs) in SPOT_POS:
    if name.endswith('_'): NUM[name] = NUM.get(name, 0) + 1; name = '%s%d' % (name, NUM[name])
    size = attrs.pop('Size', (1, 1, 1))
    anchor(name, kind, 'Stations', p, yaw, size=size, **attrs)
for r in PN.ROOMS:                                             # zone volumes: one Bounds box per room (Zone<N>_<room>)
    if not ZORDER.get(r[8]): continue                          # closed rooms (Floor 2 shells) are in no zone
    y0 = min(r[5]) if isinstance(r[5], tuple) else r[5]; y1 = (max(r[5]) if isinstance(r[5], tuple) else r[5]) + r[6]
    anchor('Zone%d_%s' % (ZORDER.get(r[8], 1), r[0]), 'zone', 'Zones', ((r[1] + r[2]) / 2, y0, (r[3] + r[4]) / 2), 0,
           size=(r[2] - r[1], y1 - y0, r[4] - r[3]), Zone=ZORDER.get(r[8], 1), Label=r[9])
gx0, gx1, gz0, gz1 = PN.GARDEN                                 # the walled garden: zone 2 with the loggia (the grand arch opens both)
anchor('Zone2_garden', 'zone', 'Zones', ((gx0 + gx1) / 2, -.25, (gz0 + gz1) / 2), 0, size=(gx1 - gx0, 24, gz1 - gz0), Zone=2, Label='Airing court')
for g in BZ.GRAFFITI:                                          # painted words (Shared.Modules.Graffiti): SPRAY / STENCIL / CHALK
    anchor(g['name'], 'graffiti', 'Decals', g['pos'], g['yaw'], size=g['size'], Text=g['text'], Style=g['style'], Colour=g['colour'], Slant=g.get('slant', 0))
for kind, p in BZ.LIGHTS + [l for l in bw_map.LIGHTS if l not in BZ.LIGHTS]:
    anchor('Light_%s_%d' % (kind, len(A)), 'light', 'Lights', p, Kind=kind, Power=kind not in ('moon', 'emerg', 'battery'))
json.dump({'anchors': A, 'spawn': [0, 0, -20]}, open(os.path.join(HERE, 'anchors.json'), 'w'), indent=1)

os.makedirs(os.path.join(HERE, 'previews'), exist_ok=True)
json.dump({'instances': COUNT, 'total_instances': sum(COUNT.values()), 'kit_props': len(LIB), 'tris_placed_props': TRIS[0],
           'tris_static': TRIS[1], 'tris_total': TRIS[0] + TRIS[1], 'kit_tris': {v[2]: v[1] for v in LIB.values()}, 'static_tris': STRIS},
          open(os.path.join(HERE, 'previews', 'map_stats.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'bw_map.blend'))
print('STATS kit', len(LIB), 'instances', sum(COUNT.values()), 'props', TRIS[0], 'static', TRIS[1], 'total', TRIS[0] + TRIS[1], 'anchors', len(A))
