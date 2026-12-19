import os
# Offline look at the boss models in real poses (boss_poses.luau), old blocks or the new meshes:
#   blender -b --factory-startup --python tools/design/boss_view.py -- out.png <old|new|both> <Model,Model|all> <Pose,Pose> [yaw] [limb filter]
import bpy, json, math, sys, re
from mathutils import Matrix, Vector
D = 'assets/design/BossMesh/'
a = sys.argv[sys.argv.index('--') + 1:]
MODELS = ['Boss', 'BossBoulder', 'BossBloat', 'BossAbom', 'OrderlyBoss', 'HeadDoctorBoss', 'PatientBoss', 'WardenBoss', 'NightGuardBoss', 'ContainmentChiefBoss', 'OvergrownBoss', 'DirectorBoss']
which = ['old', 'new'] if a[1] == 'both' else [a[1]]
only = MODELS if a[2] == 'all' else a[2].split(','); poses = a[3].split(','); yaw = float(a[4]) if len(a) > 4 else 205
limbs = a[5] if len(a) > 5 else ''
def cf(t):
    t = [float(v) for v in (t.split(',') if isinstance(t, str) else t)]; return Matrix(((t[3], t[4], t[5], t[0]), (t[6], t[7], t[8], t[1]), (t[9], t[10], t[11], t[2]), (0, 0, 0, 1)))
POSES = json.load(open(D + 'poses.json')); J = {}; BODY = {}; PARTS = {}
for l in open(D + 'joints.txt'):
    m, j, p0, p1, c0, c1 = l.strip().split('|'); J.setdefault(m, []).append((j, p0, p1, cf(c0), cf(c1)))
for l in open(D + 'source.txt'):
    f = l.rstrip('\n').split('|')
    if f[0] == 'B': BODY[f[1], f[2]] = cf(f[4])
    else: PARTS.setdefault(f[1], []).append(dict(limb=f[2], name=f[3], sh=f[4], size=[float(v) for v in f[6].split(',')], cf=cf(f[7]), c=f[8], mat=f[9], tr=float(f[10])))
if 'new' in which: geo, kit = json.load(open(D + 'out/geo.json')), json.load(open(D + 'out/kit.json'))
B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
mats = {}
def mat(c, m):
    if (c, m) not in mats:
        M = bpy.data.materials.new(c); M.use_nodes = True; n = M.node_tree.nodes; b = n['Principled BSDF']; b.inputs['Roughness'].default_value = 0.85
        rgb = [(int(c[i:i+2], 16) / 255) ** 2.2 for i in (0, 2, 4)]
        v = n.new('ShaderNodeVertexColor'); v.layer_name = 'c'; x = n.new('ShaderNodeVectorMath'); x.operation = 'MULTIPLY'; x.inputs[1].default_value = rgb
        M.node_tree.links.new(v.outputs[0], x.inputs[0]); M.node_tree.links.new(x.outputs[0], b.inputs['Base Color'])
        if m == 'Neon': b.inputs['Emission Color'].default_value = (*rgb, 1); b.inputs['Emission Strength'].default_value = 1.5
        mats[c, m] = M
    return mats[c, m]
def mesh(key, pos, col):
    me = bpy.data.meshes.new('m'); me.from_pydata(pos, [], [(k, k+1, k+2) for k in range(0, len(pos), 3)]); ca = me.color_attributes.new('c', 'FLOAT_COLOR', 'CORNER')
    for k, c in enumerate(col): ca.data[k].color = ((c/255)**2.2,)*3 + (1,)
    return me
base = {}
def prim(sh):
    if sh not in base:
        if sh == 'Ball': bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=9, radius=0.5)
        elif sh == 'Cylinder': bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.5, depth=1, rotation=(0, math.pi/2, 0)); bpy.ops.object.transform_apply()
        else: bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.object; o.data.color_attributes.new('c', 'FLOAT_COLOR', 'CORNER')
        for q in o.data.color_attributes['c'].data: q.color = (1, 1, 1, 1)
        base[sh] = o.data.copy(); bpy.data.objects.remove(o)
    return base[sh]
def put(me, m, w):
    me = me.copy(); me.materials.clear(); me.materials.append(m); o = bpy.data.objects.new('o', me); o.matrix_world = w; S.collection.objects.link(o)
W, H = int(os.environ.get('CELL', 14)), 17.5
cells = [(m, w, p) for m in only for w in which for p in poses]; cols = len(poses) * len(which) if len(only) > 1 else max(len(poses), 1)
if len(cells) // cols > cols and len(only) > 1: cols *= 2
cols = min(cols, len(cells))
for i, (name, w, p) in enumerate(cells):
    root = Matrix.Translation(((i % cols) * W, 0, -(i // cols) * H)) @ Matrix.Rotation(math.radians(yaw), 4, 'Z') @ B
    at = {'HumanoidRootPart': Matrix()}; P = POSES[name].get(p, {})
    J2 = J[name]
    if w == 'new':
        J2 = []
        for j, p0, p1, c0, c1 in J[name]:
            dx = kit[name]['armIn']
            if 'Shoulder' in j: c0 = Matrix.Translation((dx if 'Left' in j else -dx, 0, 0)) @ c0
            if j == 'Neck' and kit[name].get('neck'): c0 = Matrix.Translation(kit[name]['neck']) @ c0
            J2.append((j, p0, p1, c0, c1))
    for _ in range(12):
        for j, p0, p1, c0, c1 in J2:
            if p0 in at and p1 not in at: at[p1] = at[p0] @ c0 @ (cf(P[j]) if j in P else Matrix()) @ c1.inverted()
    nth = {}
    if w == 'old':
        for q in PARTS[name]:
            if q['limb'] in at and re.search(limbs, q['limb']) and q['tr'] < 1: put(prim(q['sh']), mat(q['c'], q['mat']), root @ at[q['limb']] @ BODY[name, q['limb']].inverted() @ q['cf'] @ Matrix.Diagonal((*q['size'], 1)))
    else:
        for m in kit[name]['meshes']:
            if re.search(limbs, m['limb']): g = geo[m['id']]; put(mesh(0, g['pos'], g['col']), mat(m['color'], m['mat']), root @ at[m['limb']] @ Matrix.Translation(m['at']))
        src = {}
        for q in PARTS[name]: k = (q['limb'], q['name']); nth[k] = nth.get(k, 0) + 1; src[(*k, nth[k])] = q
        for k in kit[name]['keeps']:
            q = src[k['limb'], k['name'], k['n']]
            if re.search(limbs, k['limb']) and k['limb'] in at: put(prim(q['sh']), mat(k['color'], q['mat']), root @ at[k['limb']] @ cf(k['cf']) @ Matrix.Diagonal((*k['size'], 1)))
rows = (len(cells) - 1) // cols + 1
w = S.world = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .6, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .7
l = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); l.data.energy = 3.5; l.rotation_euler = (math.radians(50), math.radians(-15), 0); S.collection.objects.link(l)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); c.data.type = 'ORTHO'; w, h = cols * W, rows * H; c.data.ortho_scale = max(w, h); c.location = ((cols-1)*W/2, -90, -(rows-1)*H/2 + 1.2); c.rotation_euler = (math.pi/2, 0, 0); c.data.clip_end = 500; S.collection.objects.link(c); S.camera = c
r = S.render; px = 1900 / max(w, h); r.resolution_x, r.resolution_y = int(w * px), int(h * px); r.filepath = a[0]
r.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in r.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'; S.view_settings.view_transform = 'Standard'; bpy.ops.render.render(write_still=True)
