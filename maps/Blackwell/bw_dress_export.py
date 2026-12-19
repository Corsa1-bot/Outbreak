# The Blackwell dressing -> GLB + material/colour/centre per part (the same recipe as maps/LastStop/remodel_export.py):
#   KIT=A (scrub, suite, theatre, chapel, loggia) | B (the other rooms) | C (the garden front) | D (bw_dress2: baths, cells, power room) | E (bw_dress3: the morgue) | F (bw_dress4: Sub-Level B) | G (the generator alone, in its own space: Build/BlackwellPropFixes.generator) | H (maps/Lab/lab_z1: the Vault Antechamber, Build/LabZ1) | M (maps/Lab/lab_props: the Lab zone props kit) | N (lab_props JOBS_NEW: the Lab wreck layer, cafe/kitchen/server)
#   OUT_DIR=<upload-approved folder> KIT=A blender -b --factory-startup --python bw_dress_export.py
# -> BlackwellDress<KIT>.glb + src/server/Build/BlackwellDressKit<KIT>.luau (Parts, Boxes). One upload each (< 100 meshes);
# Build/Remodel.assemble(imported, kit, "BlackwellDressKitA") groups them, Build/BlackwellDress places them.
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); os.chdir(HERE)
import bpy, bmesh
import bw_dress as D, bw_facade as F, bw_props_b as BB
sys.path.insert(0, os.path.join(HERE, '..', 'Lab')); import lab_z1 as LZ; import lab_props as LP; import lab_kit as LK
G = D.G; bpy.ops.wm.read_factory_settings(use_empty=True); G.MATS.clear(); sc = bpy.context.scene
MAP = json.load(open('material_map.json')); KIT = os.environ.get('KIT', 'A'); OUT = os.environ.get('OUT_DIR', 'out'); os.makedirs(OUT, exist_ok=True)
jobs = {'A': D.JOBS[:10], 'B': D.JOBS[10:], 'C': F.JOBS, 'D': D.JOBS2, 'E': D.JOBS3, 'F': D.JOBS4, 'G': [(BB.generator, 9)], 'H': LZ.JOBS_Z1, 'M': LP.JOBS_PROPS, 'N': LP.JOBS_NEW, 'L': LK.JOBS_KIT}[KIT]; PARTS, done, TRIS = {}, [], 0


def warm(c): return c[0] - c[2]                                            # brass never joins steel


def split(ob, limit):
    me = ob.data; img = me.materials[0].node_tree.nodes['Image Texture'].image; w, h = img.size; px = list(img.pixels); uvl = me.uv_layers.active.data; groups = {}
    for p in me.polygons:
        uv = uvl[p.loop_indices[0]].uv; mat = MAP['columns'].get(str(min(15, int(uv.x * 16))), 'SmoothPlastic'); mat = 'Metal' if KIT in 'FHMLN' and mat in ('Brick', 'Plaster') else mat; mat = 'SmoothPlastic' if mat == 'CeramicTiles' and ob.name.startswith(('BwDressBath', 'BwDressCage', 'BwDressGen', 'BwDressMorgueItems')) else mat
        i = (int(min(.999, max(0, uv.y)) * (h - 1)) * w + int(min(.999, max(0, uv.x)) * (w - 1))) * 4
        groups.setdefault((mat, tuple(min(255, round(px[i + k] * 255 / 18) * 18) for k in range(3))), []).append(p.index)
    while len(groups) > limit:                                             # merge the two closest groups, same material first, small ones first
        keys = list(groups); pair = min(((a, b) for i, a in enumerate(keys) for b in keys[:i]), key=lambda ab: (0 if ab[0][0] == ab[1][0] else 200) + (150 if abs(warm(ab[0][1]) - warm(ab[1][1])) > 22 else 0) + sum(abs(x - y) for x, y in zip(ab[0][1], ab[1][1])) + min(len(groups[ab[0]]), len(groups[ab[1]])) * .05)
        a, b = sorted(pair, key=lambda k: -len(groups[k])); groups[a] += groups.pop(b)
    for ci, key in enumerate(sorted(groups, key=lambda k: -len(groups[k]))):
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); keep = set(groups[key]); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context='FACES')
        uv = bm.loops.layers.uv.active; k = 3.2 if key[0] == 'Brick' else 8
        for f in bm.faces:
            ax = max(range(3), key=lambda a: abs(f.normal[a])); a2, b2 = [i for i in range(3) if i != ax]
            for l in f.loops: l[uv].uv = (l.vert.co[a2] / k, l.vert.co[b2] / k)
        nm = '%s_C%d' % (ob.name, ci); nme = bpy.data.meshes.new(nm); bm.to_mesh(nme); bm.free(); m = bpy.data.materials.new(nm); m.diffuse_color = (*[x / 255 for x in key[1]], 1); nme.materials.append(m)
        no = bpy.data.objects.new(nm, nme); sc.collection.objects.link(no); done.append(no); cs = [v.co for v in nme.vertices]; c = [(min(v[k] for v in cs) + max(v[k] for v in cs)) / 2 for k in range(3)]
        PARTS[nm] = (key[0], key[1], (-c[0], c[2], c[1])); print('PART', nm, key, len(nme.polygons))
    bpy.data.objects.remove(ob)


SV, SF = [], []
NUDGED = [0, 0]
ZF = None
if KIT in 'HLMN' and not os.environ.get('ZF_OFF'):
    sys.path.insert(0, os.path.join(HERE, '..', '_gate')); import zfight as ZF


def seat(cards):
    """stain cards onto the real (battered, stepped) faces: five rays per card, the middle hit decides; none = an old wall, stays"""
    from mathutils import Vector as V
    from mathutils.bvhtree import BVHTree
    bvh, out, moved = BVHTree.FromPolygons(SV, SF), [], 0
    for k, p, o, u, w, h, t in cards:
        p, o, u = V(p), V(o), V(u); s = o.cross(u); hits = []
        for a, b in ((0, 0), (.3, .3), (-.3, .3), (.3, -.3), (-.3, -.3)):
            q, n, _, d = bvh.ray_cast(p + s * a * w + u * b * h + o * 2.2, -o, 3.4); hits.append((2.2 - d, n) if q else (0, None))
        d, n = sorted(hits, key=lambda e: e[0])[2]
        if n is not None and abs(o.y) < .9:
            n = n if n.dot(o) > 0 else -n
            if n.dot(o) > .85: p, o, u = p + o * (d + .035), n, (u - n * u.dot(n)).normalized(); moved += abs(d) > .1
        out.append((k, tuple(p), tuple(o), tuple(u), w, h, t))
    print('CARDS', len(out), 'moved', moved); return out


for fn, lim in jobs:
    P = fn(); TRIS += P.tris; n0 = len(SV); SV += [tuple(v) for v in P.solid.V]; SF += [tuple(n0 + k for k in f) for f in P.solid.F]; before = set(bpy.data.objects); G.to_kit(P, sc.collection)
    new = [o for o in bpy.data.objects if o not in before]
    if ZF and new:                                                         # the Lab kits: one module's coplanar faces stepped apart BEFORE the split (the atlas UV is the colour; map3 pass 1: 977 kit-internal pairs)
        per, left = ZF.nudge(new, log=lambda *a: None); NUDGED[0] += sum(per.values()); NUDGED[1] += len(left)
    for ob in new: split(ob, lim)
for o in sc.objects: o.select_set(o in done)
bpy.context.view_layer.objects.active = done[0]
bpy.ops.export_scene.gltf(filepath=OUT + '/BlackwellDress%s.glb' % KIT, export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=True, export_normals=True, export_materials='EXPORT')
print('PARTS', len(PARTS), 'TRIS', TRIS, 'NUDGED', NUDGED[0], 'LEFT', NUDGED[1]); assert len(PARTS) <= 100
if KIT in 'DEF':                                                             # rounding tints cloth pink, green and blue by turns: back to one worn canvas
    cell = [sum(c) / 3 for n, (m, c, _) in PARTS.items() if m == 'Fabric' and 'CellWalls' in n]; mean = sum(cell) / max(1, len(cell))
    for n, (m, c, p) in list(PARTS.items()):
        if m == 'Fabric': l = sum(c) / 3; l = mean + (l - mean) * .45 if 'CellWalls' in n else l; PARTS[n] = (m, tuple(min(255, round(l * k)) for k in (1.07, 1.0, .85)), p)
lua = ['-- generated by maps/Blackwell/bw_dress_export.py (KIT=%s): material, colour, centre of every part; the furniture boxes per room' % KIT, 'local M = {}', 'M.Parts = {']
for n, (m, c, p) in sorted(PARTS.items()): lua.append('\t["%s"] = { "%s", %d, %d, %d, %.4f, %.4f, %.4f },' % ((n, m) + tuple(c) + p))
lua += ['}', 'M.Boxes = {']
for r, bs in D.BOXES.items(): lua += ['\t%s = {' % r] + ['\t\t{ "%s", %.2f, %.2f, %.2f, %.2f, %.2f },' % b for b in bs] + ['\t},']
if KIT in 'FH': lua += ['}', 'M.Cards = { -- image, centre, out, up, w, h, transparency'] + ['\t{ "%s", %s, %.2f, %.2f, %.2f },' % (k, ', '.join('%.3f' % v for v in (*p, *o, *u)), w, h, t) for k, p, o, u, w, h, t in seat(LZ.CARDS if KIT == 'H' else D.CARDS)]
open('../../src/server/Build/BlackwellDressKit%s.luau' % KIT, 'w', encoding='utf-8', newline='\n').write('\n'.join(lua + ['}', 'return M', '']))
