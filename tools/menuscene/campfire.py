"""DAWN main-menu backdrop: a night forest clearing, a campfire, two logs, a tent and gear (user 2026-12-02).
One scene spec -> (a) a Blender preview render, (b) Luau part data for Roblox (src/shared/Config/MenuScene.luau).
Pieces are Box / Cylinder / Ball only (the game builds everything from Parts). 1 unit = 1 stud, Y up,
the camera looks along +Z from behind the gun player (the fire is at the origin).

Run:  python campfire.py lua            -> writes the Luau data
      blender -b --factory-startup --python campfire.py -- render <out.png>
"""
import math, random, sys, os

rnd = random.Random(7)
P = []  # (shape, name, slot, size(x,y,z), pos(x,y,z), rot(deg x,y,z))

SLOTS = {
    'Dirt': ((0.105, 0.085, 0.06), 'Ground'), 'Grass': ((0.06, 0.08, 0.045), 'Grass'), 'Leaves': ((0.09, 0.055, 0.03), 'Ground'),
    'Bark': ((0.16, 0.11, 0.07), 'Wood'), 'BarkDark': ((0.09, 0.065, 0.045), 'Wood'), 'WoodCut': ((0.42, 0.32, 0.2), 'Wood'),
    'Pine': ((0.045, 0.075, 0.05), 'Grass'), 'PineDark': ((0.03, 0.05, 0.035), 'Grass'),
    'Stone': ((0.25, 0.25, 0.26), 'Slate'), 'StoneDark': ((0.14, 0.14, 0.15), 'Slate'),
    'Ember': ((0.85, 0.12, 0.01), 'Neon'), 'Ash': ((0.08, 0.075, 0.07), 'Ground'),
    'Canvas': ((0.2, 0.2, 0.13), 'Fabric'), 'CanvasDark': ((0.11, 0.115, 0.07), 'Fabric'),
    'Steel': ((0.25, 0.26, 0.27), 'Metal'), 'Olive': ((0.16, 0.18, 0.11), 'Fabric'), 'Crate': ((0.18, 0.2, 0.12), 'WoodPlanks'),
    'Rope': ((0.35, 0.3, 0.2), 'Fabric'),
}


def box(name, slot, size, pos, rot=(0, 0, 0)):
    P.append(('Block', name, slot, size, pos, rot))


def cyl(name, slot, length, diameter, pos, rot=(0, 0, 0)):
    # Roblox cylinder: axis along X
    P.append(('Cylinder', name, slot, (length, diameter, diameter), pos, rot))


def ball(name, slot, d, pos):
    P.append(('Ball', name, slot, (d, d, d), pos, (0, 0, 0)))


# ── ground: a dirt clearing ringed by grass, leaf litter
box('Ground', 'Grass', (140, 1, 140), (0, -0.5, 10))
cyl('Clearing', 'Dirt', 0.2, 34, (0, 0.05, 0), (0, 0, 90))
for i in range(40):
    a, r = rnd.uniform(0, 6.28), rnd.uniform(4, 22)
    box(f'Leaf{i}', 'Leaves', (rnd.uniform(0.35, 0.8), 0.05, rnd.uniform(0.3, 0.6)), (math.cos(a) * r, 0.17, math.sin(a) * r), (0, rnd.uniform(0, 180), 0))

# ── campfire: stone ring, ash bed, a teepee of split logs, glowing embers
cyl('AshBed', 'Ash', 0.15, 4.4, (0, 0.2, 0), (0, 0, 90))
for i in range(11):
    a = i / 11 * math.tau
    s = rnd.uniform(0.8, 1.15)
    box(f'Ring{i}', 'Stone' if i % 3 else 'StoneDark', (1.2 * s, 0.8 * s, 0.9 * s), (math.cos(a) * 2.6, 0.35 * s, math.sin(a) * 2.6), (rnd.uniform(-8, 8), -math.degrees(a), rnd.uniform(-6, 6)))
def along(name, slot, d, p0, p1):
    # a cylinder from p0 to p1 (Roblox CFrame.Angles(0, yaw, roll): its X axis along the segment)
    dx, dy, dz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
    L = math.sqrt(dx * dx + dy * dy + dz * dz)
    yaw, roll = math.degrees(math.atan2(-dz, dx)), math.degrees(math.asin(dy / L))
    cyl(name, slot, L, d, ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2), (0, yaw, roll))


# a teepee of split logs leaning in to a point over the embers
for i in range(6):
    a = i / 6 * math.tau + 0.3
    along(f'FireLog{i}', 'BarkDark' if i % 2 else 'Bark', 0.42, (math.cos(a) * 1.5, 0.25, math.sin(a) * 1.5), (math.cos(a) * 0.12, 2.5, math.sin(a) * 0.12))
for i in range(7):
    a, r = rnd.uniform(0, 6.28), rnd.uniform(0.2, 1.3)
    box(f'Ember{i}', 'Ember', (rnd.uniform(0.3, 0.6), 0.18, rnd.uniform(0.3, 0.6)), (math.cos(a) * r, 0.33, math.sin(a) * r), (0, rnd.uniform(0, 90), 0))


# ── seat logs: the gun player's (camera side, -Z) and the smoker's (far side, +Z)
def log(name, x, z, yaw, length=7.5, d=1.5):
    cyl(name, 'Bark', length, d, (x, d / 2 + 0.05, z), (0, yaw, 0))
    ca, sa = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    for e in (-1, 1):
        cyl(name + f'Cut{e}', 'WoodCut', 0.08, d - 0.15, (x + ca * e * length / 2, d / 2 + 0.05, z - sa * e * length / 2), (0, yaw, 0))
    for k in range(4):  # bark bands
        t = (k / 3 - 0.5) * (length - 1)
        cyl(name + f'Band{k}', 'BarkDark', 0.25, d + 0.06, (x + ca * t, d / 2 + 0.05, z - sa * t), (0, yaw, 0))


log('LogGun', 0.4, -5.2, 4)
log('LogSmoke', -0.6, 5.6, -8, 6.5, 1.4)

# ── tent behind the smoker (A-frame), guy lines, a ridge pole
tx, tz = 7.5, 13
TY = math.radians(58)
for s in (-1, 1):
    # the roof panels: offset across the tent (its local X), turned with it
    ox, oz = math.cos(TY) * s * 2.1, -math.sin(TY) * s * 2.1
    box(f'TentSide{s}', 'Canvas', (0.15, 6.4, 8), (tx + ox, 2.6, tz + oz), (0, 58, s * 33))
box('TentFloor', 'CanvasDark', (4.6, 0.1, 8.2), (tx, 0.1, tz), (0, 58, 0))
cyl('TentPole', 'Steel', 8.6, 0.16, (tx, 5.3, tz), (0, 58 + 90, 0))
for s in (-1, 1):
    box(f'Guy{s}', 'Rope', (0.05, 0.05, 4.2), (tx + s * 4.4, 1.6, tz - 4.6), (35, 58, 0))

# ── gear: ammo crate (a seat/table) beside the gun player, a backpack against the smoker's log, a jerrycan
box('AmmoCrate', 'Olive', (2.2, 1.3, 1.4), (4.6, 0.65, -4.4), (0, 12, 0))
box('AmmoLid', 'Olive', (2.3, 0.18, 1.5), (4.6, 1.38, -4.4), (0, 12, 0))
box('AmmoLatch', 'Steel', (0.3, 0.35, 0.08), (4.45, 1.1, -5.15), (0, 12, 0))
box('Pack', 'Olive', (1.8, 2.2, 1.1), (-4.2, 1.1, 6.6), (-12, -20, 0))
box('PackFlap', 'CanvasDark', (1.6, 0.9, 1.15), (-4.2, 2.05, 6.55), (-12, -20, 0))
box('PackPouch', 'Olive', (1.1, 0.9, 0.5), (-4.0, 0.8, 6.0), (-12, -20, 0))
box('Jerry', 'Olive', (1.1, 1.6, 0.6), (-6.6, 0.8, -3.0), (0, 40, 0))
box('JerryCap', 'Steel', (0.25, 0.3, 0.25), (-6.85, 1.75, -3.2), (0, 40, 0))

# ── rocks
for i in range(9):
    a, r = rnd.uniform(0, 6.28), rnd.uniform(10, 17)
    s = rnd.uniform(0.8, 2)
    box(f'Rock{i}', 'Stone' if i % 2 else 'StoneDark', (2 * s, 1.1 * s, 1.6 * s), (math.cos(a) * r, 0.4 * s, math.sin(a) * r), (rnd.uniform(-10, 10), rnd.uniform(0, 180), rnd.uniform(-10, 10)))


# ── pines: a trunk and stacked, rotated tiers; a dense ring with a gap toward the camera
def pine(name, x, z, h):
    cyl(name + 'Trunk', 'BarkDark', h * 0.45, 0.8 + h * 0.02, (x, h * 0.2, z), (0, 0, 90))
    tiers = 6
    for t in range(tiers):
        f = t / tiers
        w = (1 - f * 0.85) * h * 0.26
        y = h * (0.3 + f * 0.6)
        yaw = rnd.uniform(0, 90)
        box(name + f'T{t}', 'Pine' if t % 2 else 'PineDark', (w, h * 0.13, w), (x, y, z), (0, yaw, 0))
        box(name + f'U{t}', 'PineDark' if t % 2 else 'Pine', (w * 0.72, h * 0.1, w * 0.72), (x, y + h * 0.05, z), (0, yaw + 45, 0))


k = 0
for ring, (r0, r1, n) in enumerate([(22, 30, 26), (31, 44, 34)]):
    for i in range(n):
        a = (i + rnd.uniform(-0.3, 0.3)) / n * math.tau
        # keep the view out over the gun player's shoulder open (camera sits at -Z)
        if ring == 0 and abs(math.atan2(math.sin(a - (-math.pi / 2)), math.cos(a - (-math.pi / 2)))) < 0.5:
            continue
        r = rnd.uniform(r0, r1)
        pine(f'Pine{k}', math.cos(a) * r, math.sin(a) * r + 6, rnd.uniform(26, 40))
        k += 1

# markers the game uses (not parts): where the two sitters go, the camera, the fire light
MARKERS = {
    'GunSeat': (0.4, 1.55, -5.2, 4),        # x, y (seat top), z, yaw facing +Z (toward the fire)
    'SmokeSeat': (-0.6, 1.45, 5.6, 172),    # faces -Z (toward the fire and the camera)
    'Fire': (0, 1.2, 0, 0),
    'Camera': (4.8, 4.6, -14.5, 0),         # over the gun player's right shoulder, looking past him at the fire
    'CameraLook': (-1.2, 2.4, 3.5, 0),
}


def lua(path):
    n = lambda v: f'{round(v, 3):g}'
    out = ['-- Generated by tools/menuscene/campfire.py (the main-menu campfire backdrop). Do not edit by hand.',
           '-- { shape, name, slot, size {x,y,z}, pos {x,y,z}, rot {deg x,y,z} }; slots -> colour + Roblox material.', 'return {', '\tSlots = {']
    for k_, (rgb, matname) in SLOTS.items():
        c = ','.join(str(int(min(1, x * 1.0) ** (1 / 2.2) * 255)) for x in rgb)
        out.append(f'\t\t{k_} = {{ {c}, "{matname}" }},')
    out.append('\t},\n\tParts = {')
    for shape, name, slot, size, pos, rot in P:
        out.append('\t\t{ "%s", "%s", "%s", { %s }, { %s }, { %s } },' % (shape, name, slot, ', '.join(map(n, size)), ', '.join(map(n, pos)), ', '.join(map(n, rot))))
    out.append('\t},\n\tMarkers = {')
    for k_, v in MARKERS.items():
        out.append(f'\t\t{k_} = {{ {", ".join(map(n, v))} }},')
    out.append('\t},\n}\n')
    open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
    print('parts', len(P))


def render(path):
    import bpy
    from mathutils import Euler, Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    mats = {}
    for k_, (rgb, _) in SLOTS.items():
        m = bpy.data.materials.new(k_)
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (*rgb, 1)
        b.inputs['Roughness'].default_value = 0.85
        if k_ == 'Ember':
            b.inputs['Emission Color'].default_value = (1, 0.35, 0.05, 1)
            b.inputs['Emission Strength'].default_value = 8
        mats[k_] = m
    # Roblox space (x, y up, z) -> Blender (x, -z, y)
    for shape, name, slot, size, pos, rot in P:
        if shape == 'Block':
            bpy.ops.mesh.primitive_cube_add(size=1)
        elif shape == 'Cylinder':
            bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.5, depth=1, rotation=(0, math.radians(90), 0))
            bpy.ops.object.transform_apply(rotation=True)
        else:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=10, ring_count=8)
        o = bpy.context.active_object
        o.name = name
        o.scale = (size[0], size[2], size[1])
        bpy.ops.object.transform_apply(scale=True)
        # Roblox CFrame.Angles(x, y, z) = Rx * Ry * Rz in Roblox space; C maps Roblox -> Blender axes
        from mathutils import Matrix
        rx, ry, rz = (math.radians(a) for a in rot)
        R = Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rz, 3, 'Z')
        C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
        B = C @ R @ C.inverted()
        o.matrix_world = Matrix.Translation((pos[0], -pos[2], pos[1])) @ B.to_4x4()
        o.data.materials.append(mats[slot])
    # fire light + moon
    ld = bpy.data.lights.new('Fire', 'POINT')
    ld.energy, ld.color, ld.shadow_soft_size = 9000, (1, 0.55, 0.22), 1.2
    lo = bpy.data.objects.new('Fire', ld)
    lo.location = (0, 0, 3.4)
    sc.collection.objects.link(lo)
    md = bpy.data.lights.new('Moon', 'SUN')
    md.energy, md.color = 0.35, (0.55, 0.65, 1.0)
    mo = bpy.data.objects.new('Moon', md)
    mo.rotation_euler = Euler((math.radians(50), 0, math.radians(140)))
    sc.collection.objects.link(mo)
    w = bpy.data.worlds.new('W')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.008, 0.012, 0.025, 1)
    # camera
    cx, cy, cz, _ = MARKERS['Camera']
    lx, ly, lz, _ = MARKERS['CameraLook']
    cd = bpy.data.cameras.new('Cam')
    cd.lens = 32
    cam = bpy.data.objects.new('Cam', cd)
    cam.location = (cx, -cz, cy)
    sc.collection.objects.link(cam)
    d = Vector((lx, -lz, ly)) - cam.location
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    try:
        sc.view_settings.view_transform = 'AgX'
        sc.view_settings.look = 'AgX - Punchy'
    except Exception:
        pass
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print('rendered', path)


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    if argv and argv[0] == 'render':
        render(argv[1])
    else:
        lua(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Config', 'MenuScene.luau'))
