# Bent-joint check of the kit, offline: blender -b --factory-startup --python tools/design/zombie_pose_view.py -- out.png [front|side|back] [Model,Model|all] [Waist|LeftHip|RightHip|Neck]
# poses.txt: the worst frame of each joint in the real walk / run / attack animations, sampled in Play
import bpy, json, math, sys
from mathutils import Matrix, Vector
D = 'assets/design/ZombieMesh/'
a = sys.argv[sys.argv.index('--') + 1:]
geo, kit = json.load(open(D + 'out/geo.json')), json.load(open(D + 'out/kit.json'))
only = a[2].split(',') if len(a) > 2 and a[2] != 'all' else list(kit)
key = a[3] if len(a) > 3 else 'Waist'
def cf(t):
    t = [float(v) for v in t]; return Matrix(((t[3], t[4], t[5], t[0]), (t[6], t[7], t[8], t[1]), (t[9], t[10], t[11], t[2]), (0, 0, 0, 1)))
J = {}
for l in open(D + 'joints.txt'):
    m, j, p0, p1, c0, c1 = l.strip().split('|'); J.setdefault(m, []).append((j, p0, p1, cf(c0.split(',')), cf(c1.split(','))))
ry, rx, rz = lambda d: Matrix.Rotation(math.radians(d), 4, 'Y'), lambda d: Matrix.Rotation(math.radians(d), 4, 'X'), lambda d: Matrix.Rotation(math.radians(d), 4, 'Z')
POSES = {}
for l in open(D + 'poses.txt'):
    t, w, _, p = l.strip().split('|')
    if w == key:
        for q in p.split(';'):
            n, *v = q.split(); v = [float(x) for x in v]; POSES.setdefault(t, {})[n] = Matrix.Translation(v[3:]) @ ry(v[1]) @ rx(v[0]) @ rz(v[2])
B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # y up -> z up; front (-Z) -> +Y
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
mats = {}
def mat(c):
    if c not in mats:
        m = bpy.data.materials.new(c); m.use_nodes = True; n = m.node_tree.nodes; b = n['Principled BSDF']; b.inputs['Roughness'].default_value = 0.9
        rgb = [(int(c[i:i+2], 16) / 255) ** 2.2 for i in (0, 2, 4)]
        v = n.new('ShaderNodeVertexColor'); v.layer_name = 'c'; x = n.new('ShaderNodeVectorMath'); x.operation = 'MULTIPLY'; x.inputs[1].default_value = rgb
        m.node_tree.links.new(v.outputs[0], x.inputs[0]); m.node_tree.links.new(x.outputs[0], b.inputs['Base Color']); mats[c] = m
    return mats[c]
yaw = {'front': 200, 'side': 265, 'back': 20}[a[1] if len(a) > 1 else 'front']
cols = min(7, len(only)); src = [l.rstrip('\n').split('|') for l in open(D + 'source.txt')]
shape = {}
for f in src:
    if f[0] == 'P': shape.setdefault((f[1], f[2], f[3]), []).append(f[4] if f[5] == '0' else 'Ball' if f[4] == 'Ball' else f[4])
for i, name in enumerate(only):
    base = Matrix.Translation(((i % cols) * 5.2, 0, -(i // cols) * 7.6)) @ Matrix.Rotation(math.radians(yaw), 4, 'Z') @ B
    at = {'HumanoidRootPart': Matrix()}; POSE = POSES[name.replace('Zombie', '').rstrip('123')]
    for _ in range(10):
        for j, p0, p1, c0, c1 in J[name]:
            if p0 in at and p1 not in at: at[p1] = at[p0] @ c0 @ POSE.get(j, Matrix()) @ c1.inverted()
    for m in kit[name]['meshes']:
        g = geo[m['id']]; me = bpy.data.meshes.new('m'); n = len(g['nor'])
        me.from_pydata(g['pos'], [], [(3*k, 3*k+1, 3*k+2) for k in range(n)]); ca = me.color_attributes.new('c', 'FLOAT_COLOR', 'CORNER')
        for k, c in enumerate(g['col']): ca.data[k].color = ((c/255)**2.2,)*3 + (1,)
        me.materials.append(mat(m['color'])); o = bpy.data.objects.new('o', me); o.matrix_world = base @ at[m['limb']] @ Matrix.Translation(m['at']); S.collection.objects.link(o)
    for k in kit[name]['keeps']:
        sh = shape[(name, k['limb'], k['name'])][k['n'] - 1]
        if sh == 'Ball': bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.5)
        elif sh == 'Cylinder': bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.5, depth=1, rotation=(0, math.pi/2, 0)); bpy.ops.object.transform_apply()
        else: bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.object; o.data.color_attributes.new('c', 'FLOAT_COLOR', 'CORNER')
        for q in o.data.color_attributes['c'].data: q.color = (1, 1, 1, 1)
        o.data.materials.append(mat(k['color'])); o.matrix_world = base @ at[k['limb']] @ cf(k['cf']) @ Matrix.Diagonal((*k['size'], 1))
rows = (len(only) - 1) // cols + 1
w = S.world = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .6, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .7
l = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); l.data.energy = 3.5; l.rotation_euler = (math.radians(50), math.radians(-15), 0); S.collection.objects.link(l)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); c.data.type = 'ORTHO'; W, H = cols * 5.2, rows * 7.6; c.data.ortho_scale = max(W, H); c.location = ((cols-1)*2.6, -60, -(rows-1)*3.8 - .3); c.rotation_euler = (math.pi/2, 0, 0); S.collection.objects.link(c); S.camera = c
r = S.render; px = 1900 / max(W, H); r.resolution_x, r.resolution_y = int(W * px), int(H * px); r.filepath = a[0]
r.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in r.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'; S.view_settings.view_transform = 'Standard'; bpy.ops.render.render(write_still=True)
