# Render a kit JSON (tools/design/kit_dump.mjs) in Blender: front and back three-quarter views on a dark backdrop.
# blender -b --factory-startup --python kit_render.py -- <in.json> <out_prefix>
import bpy, json, math, sys
from mathutils import Quaternion, Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
data = json.load(open(argv[0]))
prefix = argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # three.js (x, y up, z) -> Blender (x, -z, y)
mats = {}
lo = Vector((1e9,) * 3)
hi = Vector((-1e9,) * 3)
for e in data:
    key = tuple(round(c, 3) for c in e['color']) + (e['emissive'],)
    if key not in mats:
        m = bpy.data.materials.new('m')
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        # three.js colours are linear already
        b.inputs['Base Color'].default_value = (*e['color'], 1)
        b.inputs['Roughness'].default_value = 0.8
        if e['emissive']:
            b.inputs['Emission Color'].default_value = (*e['color'], 1)
            b.inputs['Emission Strength'].default_value = 3
        mats[key] = m
    sx, sy, sz = e['size']
    if e['shape'] == 'box':
        bpy.ops.mesh.primitive_cube_add(size=1)
    elif e['shape'] == 'cyl':
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.5, depth=1, rotation=(math.radians(-90), 0, 0))
        bpy.ops.object.transform_apply(rotation=True)  # axis along Blender -Y, i.e. three.js Y after C
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=12, ring_count=8)
    o = bpy.context.active_object
    # build in three.js local axes: scale (sx, sy, sz) then rotate by quat, then C
    q = Quaternion(e['quat'])
    if e['shape'] == 'cyl':
        # undo: the cylinder was laid along Blender Y; express its scale in three.js axes via C
        pass
    S = Matrix.Diagonal((sx, sy, sz, 1))
    if e['shape'] == 'cyl':
        # a Blender cylinder rotated -90 about X has its axis along +Y (Blender) = three.js -Z... rebuild simply:
        bpy.ops.object.delete()
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.5, depth=1)
        o = bpy.context.active_object
        # Blender cylinder axis = Blender Z; in three.js local frame its axis must be Y: map local three Y -> local Blender Z
        L = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # swap Y/Z of the mesh into three's frame
        S = Matrix.Diagonal((sx, sy, sz, 1)) @ L
    R = q.to_matrix().to_4x4()
    T = Matrix.Translation(Vector(e['pos']))
    M3 = T @ R @ S
    o.matrix_world = C.to_4x4() @ M3 if e['shape'] != 'cyl' else C.to_4x4() @ M3
    o.data.materials.append(mats[key])
    p = C @ Vector(e['pos'])
    lo = Vector(map(min, lo, p))
    hi = Vector(map(max, hi, p))

center = (lo + hi) / 2
height = hi.z - lo.z
w = bpy.data.worlds.new('W')
sc.world = w
w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.02, 0.022, 0.026, 1)
bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, lo.z - 0.02))


def light(loc, energy, rgb, size=3):
    d = bpy.data.lights.new('L', 'AREA')
    d.energy, d.color, d.size = energy, rgb, size
    o = bpy.data.objects.new('L', d)
    o.location = loc
    sc.collection.objects.link(o)
    o.rotation_euler = (center - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()


light(center + Vector((-6, -8, 6)), 2500, (1, 0.9, 0.78), 5)
light(center + Vector((7, 6, 4)), 1800, (0.6, 0.72, 1), 4)
light(center + Vector((2, -6, -1)), 400, (1, 1, 1), 6)
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 900, 1200
try:
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Punchy'
except Exception:
    pass
for name, d in (('front', Vector((0.45, 1, 0.12))), ('back', Vector((-0.45, -1, 0.12)))):
    cd = bpy.data.cameras.new(name)
    cd.lens = 70
    cam = bpy.data.objects.new(name, cd)
    cam.location = center + d.normalized() * height * 2.9
    sc.collection.objects.link(cam)
    cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.filepath = f'{prefix}_{name}.png'
    bpy.ops.render.render(write_still=True)
print('done')
