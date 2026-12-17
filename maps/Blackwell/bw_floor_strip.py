# Takes the hard-edged floor patches (floor_patches.luau) out of the shell meshes that are already in the place, and writes
# one GLB of just those floors. The patches are fans of triangles round one centre point, so nothing else is touched.
# floor_targets.txt = what Studio has: name, position, size, triangles, patch triangles. A mesh that differs is refused.
#   OUT_DIR=<upload-approved folder> PACKS=<dir;dir> blender -b --factory-startup --python bw_floor_strip.py
# -> BlackwellFloors.glb + src/server/Build/BlackwellFloorsKit.luau { name = { centre, size } }; BlackwellFloors applies it.
import bpy, bmesh, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); os.chdir(HERE)
sys.path.insert(0, os.path.expanduser('~/.claude/skills/roblox-map-builder') + '/scripts')
from pro_lib import KM
from mathutils import Vector as V
KMi = KM.inverted()
PATCH = [tuple(map(float, m)) for m in re.findall(r'\{ ([-\d.]+), ([-\d.]+), ([-\d.]+), [\d.]+, \w+ \}', open('floor_patches.luau').read())]
WANT = {p[0]: list(map(float, p[1:])) for p in (l.split() for l in open('floor_targets.txt')) if p}
box = lambda vs: ([min(v[i] for v in vs) for i in range(3)], [max(v[i] for v in vs) for i in range(3)])
bpy.ops.wm.read_factory_settings(use_empty=True); done, rows, why = [], {}, {}
for d in os.environ['PACKS'].split(';'):
    for f in sorted(os.listdir(d)):
        if not re.match(r'BlackwellPack\d\.glb$', f) or len(rows) == len(WANT): continue
        before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(d, f)); new = [o for o in bpy.data.objects if o not in before]
        for o in new:
            part = o.name.split('__')[-1].split('.')[0]
            if o.type != 'MESH' or part not in WANT or part in rows: continue
            w = WANT[part]; mw = o.matrix_world.copy(); bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(mw)
            lo, hi = box([KMi @ v.co for v in bm.verts]); size = [b - a for a, b in zip(lo, hi)]; off = V(w[:3]) - V([(a + b) / 2 for a, b in zip(lo, hi)])
            if max(abs(a - b) for a, b in zip(size, w[3:6])) > .02 or len(bm.faces) != w[6]: why[part] = (d[-40:], [round(s, 2) for s in size], len(bm.faces)); bm.free(); continue
            kill = []
            for fc in bm.faces:
                vs = [(KMi @ v.co) + off for v in fc.verts]
                if max(v.y for v in vs) - min(v.y for v in vs) < .01 and any(abs(v.x - p[0]) < .04 and abs(v.z - p[2]) < .04 and abs(v.y - p[1]) < .2 for v in vs for p in PATCH): kill.append(fc)
            if len(kill) != w[7]: why[part] = ('patch tris', len(kill), w[7]); bm.free(); continue
            bmesh.ops.delete(bm, geom=kill, context='FACES'); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
            lo, hi = box([(KMi @ v.co) + off for v in bm.verts]); me = bpy.data.meshes.new(part); bm.to_mesh(me); n = len(bm.faces); bm.free()
            ob = bpy.data.objects.new('F_' + part, me); bpy.context.scene.collection.objects.link(ob); done.append(ob)
            rows[part] = ([(a + b) / 2 for a, b in zip(lo, hi)], [b - a for a, b in zip(lo, hi)]); print('STRIP', part, 'faces', int(w[6]), '->', n, 'from', d[-34:])
        for o in new: bpy.data.objects.remove(o, do_unlink=True)
for p in WANT:
    if p not in rows: print('REFUSED', p, why.get(p))
bpy.ops.object.select_all(action='DESELECT')
for o in done: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(os.environ['OUT_DIR'], 'BlackwellFloors.glb'), use_selection=True, export_materials='NONE', export_yup=True, export_apply=True)
t = lambda v: 'Vector3.new(%s)' % ', '.join(('%.4f' % c).rstrip('0').rstrip('.') for c in v)
with open('../../src/server/Build/BlackwellFloorsKit.luau', 'w', encoding='utf-8', newline='\n') as f:
    f.write('-- Written by maps/Blackwell/bw_floor_strip.py: the floors without their hard-edged patches. name = { centre, size } in the map.\nreturn {\n')
    for p in sorted(rows): f.write('\t%s = { %s, %s },\n' % (p, t(rows[p][0]), t(rows[p][1])))
    f.write('}\n')
print('FLOORS', len(rows), 'of', len(WANT))
