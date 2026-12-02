# DAWN "Standard" tactical glove: a concept model to approve before it goes on the first-person hands.
# Chunky low-poly, Mortuus-style kit: olive fabric back, darker leather palm + fingertip caps, a padded back panel,
# a hard polymer knuckle guard, joint pads, a wrist strap with a velcro pull tab, contrast stitching.
# Run: blender -b --factory-startup --python glove_basic.py -- <out_dir>
import bpy, math, sys, os
from mathutils import Euler

OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def mat(name, rgb, rough=0.85, metal=0.0, spec=0.3):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*rgb, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    return m


FABRIC = mat('Fabric', (0.105, 0.115, 0.075), 0.92)
FABRIC_D = mat('FabricDark', (0.065, 0.07, 0.048), 0.95)
LEATHER = mat('Leather', (0.085, 0.06, 0.045), 0.7)
PLATE = mat('Plate', (0.035, 0.036, 0.04), 0.45, 0.1)
STITCH = mat('Stitch', (0.32, 0.29, 0.2), 0.8)
VELCRO = mat('Velcro', (0.04, 0.042, 0.035), 1.0)
SKIN = mat('Skin', (0.42, 0.29, 0.22), 0.6)

root = bpy.data.objects.new('Glove', None)
scene.collection.objects.link(root)


def box(name, size, loc, m, rot=(0, 0, 0), bevel=0.025, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    o.location = loc
    o.rotation_euler = Euler([math.radians(a) for a in rot])
    if bevel > 0:
        bv = o.modifiers.new('bevel', 'BEVEL')
        bv.width = bevel
        bv.segments = 2
        bv.limit_method = 'ANGLE'
    o.data.materials.append(m)
    o.parent = parent or root
    for p in o.data.polygons:
        p.use_smooth = False
    return o


# palm block (X across, Z up toward fingers, -Y = back of the hand)
box('Palm', (0.92, 0.34, 0.86), (0, 0, 0.07), LEATHER)
box('BackShell', (0.94, 0.12, 0.88), (0, -0.14, 0.07), FABRIC)
# padded back panel: four pads with gaps
for i, (x, z) in enumerate([(-0.2, 0.25), (0.2, 0.25), (-0.2, -0.1), (0.2, -0.1)]):
    box(f'Pad{i}', (0.36, 0.07, 0.32), (x, -0.215, z), FABRIC_D, bevel=0.03)
# stitching round the panel
box('StitchL', (0.02, 0.02, 0.8), (-0.45, -0.205, 0.07), STITCH, bevel=0)
box('StitchR', (0.02, 0.02, 0.8), (0.45, -0.205, 0.07), STITCH, bevel=0)
box('StitchMid', (0.86, 0.02, 0.02), (0, -0.255, 0.075), STITCH, bevel=0)

# hard knuckle guard: a bar + a raised plate per knuckle
box('KnuckleBar', (0.96, 0.12, 0.16), (0, -0.2, 0.47), PLATE, bevel=0.035)
FINGERS = [(-0.34, 0.86), (-0.115, 1.0), (0.115, 0.96), (0.34, 0.78)]  # x, length scale (index .. pinky)
for i, (x, k) in enumerate(FINGERS):
    box(f'Knuckle{i}', (0.19, 0.1, 0.13), (x, -0.27, 0.5), PLATE, bevel=0.035)

# fingers: three segments each, curling a little; joint pads on the middle segment, leather tip caps
for i, (x, k) in enumerate(FINGERS):
    z, y = 0.5, 0.0
    curl = 0
    seg = [0.46 * k, 0.34 * k, 0.27 * k]
    for s, L in enumerate(seg):
        curl += [8, 14, 12][s]
        a = math.radians(curl)
        cz, cy = z + math.cos(a) * L / 2, y + math.sin(a) * L / 2
        o = box(f'F{i}S{s}', (0.2, 0.25 - s * 0.015, L + 0.03), (x, cy, cz), FABRIC if s < 2 else LEATHER, rot=(curl, 0, 0), bevel=0.04)
        if s == 1:
            box(f'F{i}Pad', (0.16, 0.06, L * 0.6), (x, cy - 0.13 * math.cos(a), cz + 0.13 * math.sin(a)), PLATE, rot=(curl, 0, 0), bevel=0.02)
        z, y = z + math.cos(a) * L, y + math.sin(a) * L
    # a sliver of seam between the fingers
    box(f'F{i}Seam', (0.012, 0.2, 0.3), (x + 0.105, 0, 0.62), FABRIC_D, bevel=0)

# thumb: from the lower inside edge, angled out and forward
th = bpy.data.objects.new('Thumb', None)
scene.collection.objects.link(th)
th.parent = root
th.location = (-0.46, 0.05, -0.12)
th.rotation_euler = Euler((math.radians(-25), math.radians(-10), math.radians(38)))
box('ThumbBase', (0.26, 0.28, 0.42), (0, 0, 0.12), LEATHER, bevel=0.05, parent=th)
box('ThumbMid', (0.23, 0.25, 0.32), (0, 0.03, 0.46), FABRIC, rot=(12, 0, 0), bevel=0.045, parent=th)
box('ThumbTip', (0.21, 0.23, 0.26), (0, 0.09, 0.72), LEATHER, rot=(22, 0, 0), bevel=0.045, parent=th)
box('ThumbPad', (0.15, 0.06, 0.2), (0, -0.11, 0.46), PLATE, rot=(12, 0, 0), bevel=0.02, parent=th)

# cuff + wrist strap with a velcro pull tab, and a skin sliver of wrist above it
box('Cuff', (1.0, 0.44, 0.44), (0, 0, -0.55), FABRIC, bevel=0.04)
box('CuffLip', (1.04, 0.48, 0.06), (0, 0, -0.77), FABRIC_D, bevel=0.02)
box('Strap', (1.06, 0.5, 0.2), (0, 0, -0.47), FABRIC_D, bevel=0.03)
box('Tab', (0.42, 0.08, 0.22), (0.35, -0.27, -0.47), VELCRO, bevel=0.03)
for r in range(5):
    box(f'Ridge{r}', (0.36, 0.012, 0.015), (0.35, -0.315, -0.55 + r * 0.04), FABRIC_D, bevel=0)
box('TabLoop', (0.1, 0.1, 0.24), (0.58, -0.25, -0.47), PLATE, bevel=0.02)
box('Wrist', (0.82, 0.36, 0.45), (0, 0.02, -0.98), SKIN, bevel=0.06)

# ── look: dark backdrop, warm key, cool rim
world = bpy.data.worlds.new('W')
scene.world = world
world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.012, 0.013, 0.016, 1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value = 1

bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 3, 0), rotation=(math.radians(90), 0, 0))
bpy.context.active_object.data.materials.append(mat('Wall', (0.03, 0.032, 0.036), 0.95))


def light(kind, loc, energy, rgb, size=1.0, target=(0, 0, 0)):
    d = bpy.data.lights.new(kind + str(loc), kind)
    d.energy = energy
    d.color = rgb
    if kind == 'AREA':
        d.size = size
    o = bpy.data.objects.new(d.name, d)
    o.location = loc
    scene.collection.objects.link(o)
    c = o.constraints.new('TRACK_TO')
    t = bpy.data.objects.new('t' + d.name, None)
    t.location = target
    scene.collection.objects.link(t)
    c.target = t
    c.track_axis = 'TRACK_NEGATIVE_Z'
    c.up_axis = 'UP_Y'


light('AREA', (-3, -4, 3), 900, (1.0, 0.86, 0.68), 3)
light('AREA', (3.5, 2.5, 2), 600, (0.55, 0.7, 1.0), 2)
light('AREA', (1, -3, -2.5), 120, (0.9, 0.8, 0.7), 3)

scene.render.engine = 'BLENDER_EEVEE'
scene.render.resolution_x, scene.render.resolution_y = 900, 1000
try:
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - Punchy'
except Exception:
    pass


def shot(name, loc, target=(0, 0, 0.1), lens=55):
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    cam = bpy.data.objects.new(name, cd)
    cam.location = loc
    scene.collection.objects.link(cam)
    c = cam.constraints.new('TRACK_TO')
    t = bpy.data.objects.new('t' + name, None)
    t.location = target
    scene.collection.objects.link(t)
    c.target = t
    c.track_axis = 'TRACK_NEGATIVE_Z'
    c.up_axis = 'UP_Y'
    scene.camera = cam
    scene.render.filepath = os.path.join(OUT, name + '.png')
    bpy.ops.render.render(write_still=True)


root.rotation_euler = Euler((0, 0, math.radians(-12)))
shot('glove_back', (1.4, -5.2, 1.6))
shot('glove_side', (-4.6, -2.4, 1.0))
print('done', OUT)
