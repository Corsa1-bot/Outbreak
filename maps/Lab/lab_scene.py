"""Map 3 (The Lab) preship scene: the Studio dump (tools/review/lab_dump.luau -> maps/Lab/out/dump) -> maps/Lab/out/lab.blend
in the layout preship.py reads (collection Static = the LabShell boxes, Props = everything else; Roblox -> Blender by the
skill's KM axis map; one material per Roblox material + variant + colour, so same-colour faces count as one).

    "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python maps/Lab/lab_scene.py
    ... -b maps/Lab/out/lab.blend --python maps/_gate/preship.py -- --config maps/Lab/preship.json --only zfight

The Lab is built in Studio from code (BuildLab / LabPolish / LabZ1), not in Blender: the dump is the only full copy of it.
"""
import bpy, bmesh, json, os, glob, math, re, sys
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
DUMP = os.path.join(HERE, 'out', 'dump')
sys.path.insert(0, os.path.join(os.path.expanduser('~/.claude/skills/roblox-map-builder'), 'scripts'))
import pro_lib                                                                      # skill, by path (KM axis map)
KM4 = pro_lib.KM.to_4x4()

for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes): bpy.data.meshes.remove(me)
cols = {}
for nm in ('Static', 'Props'):
    c = bpy.data.collections.new(nm); bpy.context.scene.collection.children.link(c); cols[nm] = c

MESH = {}
for f in sorted(glob.glob(os.path.join(DUMP, 'mesh_*.json'))):
    d = json.load(open(f)); v = d['v']
    pts = [Vector((v[i], v[i + 1], v[i + 2])) for i in range(0, len(v), 3)]
    if not pts: continue
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    MESH[d['id']] = (pts, [tuple(d['f'][i:i + 3]) for i in range(0, len(d['f']), 3)], (lo + hi) / 2, hi - lo)
print('[lab_scene] meshes', len(MESH), flush=True)

MATS = {}
def mat(m, c, t):
    k = '%s_%d_%d_%d%s' % (m.replace('/', '-'), c[0], c[1], c[2], '_t%d' % round(t * 100) if t > .01 else '')
    if k not in MATS:
        mt = bpy.data.materials.new(k); mt.diffuse_color = (c[0] / 255, c[1] / 255, c[2] / 255, 1 - t); MATS[k] = mt
    return MATS[k]

def prim(shape, s):
    bm = bmesh.new(); sx, sy, sz = s
    if shape == 'Cylinder':                                                         # axis = the part's X
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=.5, radius2=.5, depth=1.0)
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.radians(90), 3, 'Y'))
        d = min(sy, sz); bmesh.ops.scale(bm, vec=(sx, d, d), verts=bm.verts)
    elif shape == 'Ball':
        bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=.5); d = min(s); bmesh.ops.scale(bm, vec=(d, d, d), verts=bm.verts)
    elif shape in ('Wedge', 'CornerWedge'):                                         # bottom + back (+Z) full, slope to the front
        x, y, z = sx / 2, sy / 2, sz / 2
        V = [bm.verts.new(p) for p in ((-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (-x, y, z), (x, y, z))]
        for f in ((0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)): bm.faces.new([V[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    else:
        bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    return bm

DATA = {}
def mesh_for(rec):
    s = tuple(round(x, 3) for x in rec['s'])
    if rec.get('mesh'):
        md = MESH.get(rec['mesh'])
        if md is None: return None
        key = ('M', rec['mesh'], s)
        if key not in DATA:
            pts, faces, c, e = md
            sc = Vector(tuple(s[i] / e[i] if e[i] > 1e-6 else 0 for i in range(3)))
            me = bpy.data.meshes.new('m'); me.from_pydata([Vector(((p - c)[i] * sc[i] for i in range(3))) for p in pts], [], faces); me.update()
            DATA[key] = me
        return DATA[key]
    key = ('P', rec.get('shape', 'Block'), s)
    if key not in DATA:
        bm = prim(rec.get('shape', 'Block'), s); me = bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); DATA[key] = me
    return DATA[key]

n = 0
for f in sorted(glob.glob(os.path.join(DUMP, 'parts_*.json'))):
    for rec in json.load(open(f)):
        me = mesh_for(rec)
        if me is None: continue
        if rec['g'] == 'Static':                                                    # preship names statics by their mesh
            me = me.copy()
        x, y, z, a, b, c, d, e, f_, g, h, i = rec['cf']
        M = Matrix(((a, b, c, x), (d, e, f_, y), (g, h, i, z), (0, 0, 0, 1)))
        nm = re.sub(r'[^A-Za-z0-9_]', '_', (rec['n'] if rec['g'] == 'Static' else '%s__%s' % (rec['o'], rec['n'].replace('BwDressLabKit', ''))))
        ob = bpy.data.objects.new(nm, me)
        if rec['g'] == 'Static': me.name = nm
        ob.matrix_world = KM4 @ M
        if not me.materials: me.materials.append(None)
        if me.name in ('m', 'p') or re.match(r'^[mp]\.\d+$', me.name): me.name = nm                # a shared mesh: named after its first owner
        ob.material_slots[0].link = 'OBJECT'; ob.material_slots[0].material = mat(rec['m'], rec['c'], rec.get('t', 0))
        cols[rec['g']].objects.link(ob); n += 1
print('[lab_scene] objects', n, 'shared meshes', len(DATA), flush=True)
os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'out', 'lab.blend'))
print('[lab_scene] saved', os.path.join(HERE, 'out', 'lab.blend'), flush=True)
