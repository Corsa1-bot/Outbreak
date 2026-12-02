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
    'Fog': ((0.012, 0.016, 0.024), 'SmoothPlastic', 0.72), 'FogDeep': ((0.008, 0.01, 0.016), 'SmoothPlastic', 0.55),
    'Char': ((0.03, 0.025, 0.02), 'Wood'), 'Iron': ((0.06, 0.06, 0.065), 'Metal'), 'Lamp': ((1.0, 0.6, 0.25), 'Neon'),
    'OliveDark': ((0.09, 0.1, 0.06), 'Fabric'), 'Stencil': ((0.45, 0.4, 0.28), 'SmoothPlastic'), 'Moss': ((0.03, 0.05, 0.025), 'Grass'),
}


def box(name, slot, size, pos, rot=(0, 0, 0)):
    P.append(('Block', name, slot, size, pos, rot))


def cyl(name, slot, length, diameter, pos, rot=(0, 0, 0)):
    # Roblox cylinder: axis along X
    P.append(('Cylinder', name, slot, (length, diameter, diameter), pos, rot))


def wedge(name, slot, size, pos, rot=(0, 0, 0)):
    P.append(('Wedge', name, slot, size, pos, rot))


def ball(name, slot, d, pos):
    P.append(('Ball', name, slot, (d, d, d), pos, (0, 0, 0)))


# ── ground: a dirt clearing ringed by grass, leaf litter
box('Ground', 'Grass', (140, 1, 140), (0, -0.5, 10))
cyl('Clearing', 'Dirt', 0.2, 34, (0, 0.05, 0), (0, 0, 90))
for i in range(40):
    a, r = rnd.uniform(0, 6.28), rnd.uniform(4, 22)
    box(f'Leaf{i}', 'Leaves', (rnd.uniform(0.35, 0.8), 0.05, rnd.uniform(0.3, 0.6)), (math.cos(a) * r, 0.17, math.sin(a) * r), (0, rnd.uniform(0, 180), 0))

# ── campfire: two rings of rough stones, an ash bed, charred logs, a teepee of split logs, embers, a cooking tripod
cyl('AshBed', 'Ash', 0.15, 4.4, (0, 0.2, 0), (0, 0, 90))
for ring, (rad_, n, sz) in enumerate([(2.6, 13, 1.0), (3.15, 9, 0.7)]):
    for i in range(n):
        a = (i + ring * 0.5) / n * math.tau
        s_ = rnd.uniform(0.8, 1.2) * sz
        box(f'Ring{ring}_{i}', 'Stone' if (i + ring) % 3 else 'StoneDark', (1.15 * s_, 0.75 * s_, 0.9 * s_),
            (math.cos(a) * rad_, 0.32 * s_, math.sin(a) * rad_), (rnd.uniform(-10, 10), -math.degrees(a) + rnd.uniform(-12, 12), rnd.uniform(-8, 8)))
        box(f'RingCap{ring}_{i}', 'StoneDark', (0.8 * s_, 0.2 * s_, 0.6 * s_), (math.cos(a) * rad_, 0.7 * s_, math.sin(a) * rad_), (0, -math.degrees(a) + 20, 0))
def along(name, slot, d, p0, p1):
    # a cylinder from p0 to p1 (Roblox CFrame.Angles(0, yaw, roll): its X axis along the segment)
    dx, dy, dz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
    L = math.sqrt(dx * dx + dy * dy + dz * dz)
    yaw, roll = math.degrees(math.atan2(-dz, dx)), math.degrees(math.asin(dy / L))
    cyl(name, slot, L, d, ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2), (0, yaw, roll))


# charred logs in the ash, then the teepee of split logs leaning in over the embers
for i in range(3):
    a = i / 3 * math.tau + 0.9
    along(f'CharLog{i}', 'Char', 0.5, (math.cos(a) * 1.6, 0.35, math.sin(a) * 1.6), (-math.cos(a) * 0.6, 0.3, -math.sin(a) * 0.6))
for i in range(8):
    a = i / 8 * math.tau + 0.3
    along(f'FireLog{i}', ('BarkDark', 'Bark', 'Char')[i % 3], 0.36 + 0.06 * (i % 2), (math.cos(a) * 1.55, 0.25, math.sin(a) * 1.55), (math.cos(a) * 0.1, 2.6, math.sin(a) * 0.1))
for i in range(9):
    a, r = rnd.uniform(0, 6.28), rnd.uniform(0.2, 1.4)
    box(f'Ember{i}', 'Ember', (rnd.uniform(0.25, 0.55), 0.16, rnd.uniform(0.25, 0.55)), (math.cos(a) * r, 0.32, math.sin(a) * r), (0, rnd.uniform(0, 90), 0))
# a cooking tripod straddling the fire with a pot on a chain
for i in range(3):
    a = i / 3 * math.tau + 0.5
    along(f'Tripod{i}', 'Iron', 0.12, (math.cos(a) * 3.4, 0.05, math.sin(a) * 3.4), (0, 4.6, 0))
along('PotChain', 'Iron', 0.05, (0, 4.6, 0), (0, 4.35, 0))
cyl('Pot', 'Iron', 0.7, 0.9, (0, 4.0, 0), (0, 0, 90))
cyl('PotRim', 'Iron', 0.08, 1.0, (0, 4.36, 0), (0, 0, 90))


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

# ── tent behind the smoker: a ridge tent built in its own frame (x across, z along the ridge), turned by TY
tx, tz, TY = 8.2, 13.5, 58
cT, sT = math.cos(math.radians(TY)), math.sin(math.radians(TY))
def T(x, y, z):
    # tent-local -> world (Roblox yaw: x' = x cos + z sin, z' = -x sin + z cos)
    return (tx + x * cT + z * sT, y, tz - x * sT + z * cT)


H, HW, L2 = 5.2, 2.7, 4.3  # ridge height, half width at the ground, half length
slope = math.degrees(math.atan2(HW, H))
roofL = math.sqrt(H * H + HW * HW)
box('TentGround', 'CanvasDark', (2 * HW + 0.6, 0.08, 2 * L2 + 0.6), T(0, 0.06, 0), (0, TY, 0))
for side in (-1, 1):
    for k, zc in enumerate((-2.87, 0, 2.87)):
        # three panels a side with a slight sag between them (alternate shade)
        box(f'Roof{side}_{k}', 'Canvas' if k != 1 else 'CanvasDark', (0.1, roofL, 2.86), T(side * HW / 2, H / 2, zc), (0, TY, side * slope))
    for k in range(2):  # seams over the panel joins
        box(f'Seam{side}_{k}', 'CanvasDark', (0.13, roofL, 0.08), T(side * HW / 2, H / 2, -1.435 + k * 2.87), (0, TY, side * slope))
    # the hem along the bottom edge, pegged out
    box(f'Hem{side}', 'CanvasDark', (0.2, 0.25, 2 * L2), T(side * (HW - 0.05), 0.15, 0), (0, TY, 0))
    for k in range(4):
        zc = -L2 + k * (2 * L2 / 3)
        cyl(f'Peg{side}_{k}', 'Steel', 0.5, 0.08, T(side * (HW + 0.35), 0.2, zc), (0, 0, 75))
# the back wall: a triangle from two wedges (their slopes meet at the ridge)
for side in (-1, 1):
    wedge(f'BackWall{side}', 'Canvas', (0.1, H, HW), T(side * HW / 2, H / 2, L2), (0, TY + side * 90, 0))
# front: the door flaps rolled up at both sides, a dark inside, a sleeping bag poking out
for side in (-1, 1):
    along(f'Flap{side}', 'CanvasDark', 0.35, T(side * 0.6, H - 1.2, -L2), T(side * (HW - 0.3), 0.3, -L2))
box('Inside', 'Char', (2 * HW - 0.6, 0.06, 2 * L2 - 0.4), T(0, 0.1, 0), (0, TY, 0))
cyl('Bedroll', 'OliveDark', 2.6, 0.9, T(0.4, 0.45, -L2 + 0.6), (0, TY, 0))
for k in range(2):
    cyl(f'BedrollStrap{k}', 'Rope', 0.1, 0.95, T(0.4 - 0.7 + k * 1.4, 0.45, -L2 + 0.6), (0, TY, 0))
# poles: an A at each end, the ridge pole
for e in (-1, 1):
    for side in (-1, 1):
        along(f'Pole{e}_{side}', 'Steel', 0.12, T(side * HW, 0, e * (L2 + 0.05)), T(0, H + 0.1, e * (L2 + 0.05)))
along('RidgePole', 'Steel', 0.14, T(0, H + 0.12, -L2 - 0.4), T(0, H + 0.12, L2 + 0.4))
# guy lines from the pole tops to stakes, and a lantern hanging at the door
for e in (-1, 1):
    along(f'Guy{e}', 'Rope', 0.04, T(0, H + 0.1, e * (L2 + 0.3)), T(0, 0.1, e * (L2 + 3.4)))
    cyl(f'Stake{e}', 'Steel', 0.6, 0.1, T(0, 0.25, e * (L2 + 3.4)), (0, 0, 70))
along('LanternHook', 'Iron', 0.04, T(0, H - 0.2, -L2 - 0.1), T(0, H - 1.0, -L2 - 0.1))
box('LanternBody', 'Iron', (0.4, 0.55, 0.4), T(0, H - 1.3, -L2 - 0.1), (0, TY, 0))
box('Lantern', 'Lamp', (0.28, 0.36, 0.28), T(0, H - 1.3, -L2 - 0.1), (0, TY, 0))


# ── gear, facing the camera: an ammo crate beside the gun player, a jerrycan, a pack against the smoker's log
def crate(name, x, z, yaw):
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    W = lambda lx, ly, lz: (x + lx * c + lz * s_, ly, z - lx * s_ + lz * c)
    box(name + 'Body', 'Olive', (2.2, 1.2, 1.3), W(0, 0.62, 0), (0, yaw, 0))
    box(name + 'Lid', 'OliveDark', (2.28, 0.2, 1.38), W(0, 1.3, 0), (0, yaw, 0))
    for k in (-1, 1):  # ribs + rope handles on the ends
        box(name + f'Rib{k}', 'OliveDark', (0.12, 1.22, 1.34), W(k * 0.75, 0.62, 0), (0, yaw, 0))
        box(name + f'Handle{k}', 'Rope', (0.08, 0.3, 0.6), W(k * 1.16, 0.85, 0), (0, yaw, 0))
    box(name + 'Stencil', 'Stencil', (1.0, 0.22, 0.02), W(0, 0.7, -0.66), (0, yaw, 0))
    box(name + 'Latch', 'Steel', (0.28, 0.32, 0.06), W(0, 1.1, -0.68), (0, yaw, 0))
    box(name + 'LatchPin', 'Iron', (0.08, 0.12, 0.08), W(0, 1.18, -0.73), (0, yaw, 0))


crate('Ammo', 4.4, -4.0, -18)  # front (-Z, the latch) toward the camera
# jerrycan with its three handles and the X pressing
jx, jz, jy = -6.4, -3.2, 30
box('Jerry', 'Olive', (1.15, 1.55, 0.55), (jx, 0.78, jz), (0, jy, 0))
for k in (-1, 1):
    box(f'JerryX{k}', 'OliveDark', (0.06, 1.3, 0.04), (jx + 0.01 * k, 0.75, jz - 0.29), (0, jy, k * 32))
box('JerryHandle', 'OliveDark', (0.7, 0.14, 0.2), (jx, 1.65, jz), (0, jy, 0))
box('JerrySpout', 'Iron', (0.22, 0.26, 0.22), (jx + 0.38, 1.66, jz), (0, jy, 0))
# the pack leaning on the smoker's log
px_, pz_ = -4.2, 6.6
box('Pack', 'Olive', (1.7, 2.1, 1.0), (px_, 1.05, pz_), (-12, -20, 0))
box('PackLid', 'OliveDark', (1.6, 0.55, 1.08), (px_, 2.05, pz_ - 0.1), (-12, -20, 0))
box('PackPouch', 'Olive', (1.0, 0.8, 0.45), (px_ + 0.1, 0.8, pz_ - 0.65), (-12, -20, 0))
for k in (-1, 1):
    box(f'PackStrap{k}', 'Rope', (0.1, 1.8, 0.05), (px_ + 0.45 * k, 1.1, pz_ - 0.53), (-12, -20, 0))
cyl('PackRoll', 'CanvasDark', 1.7, 0.5, (px_, 2.5, pz_ + 0.05), (0, -20, 0))


# ── rocks
for i in range(9):
    a, r = rnd.uniform(0, 6.28), rnd.uniform(10, 17)
    s = rnd.uniform(0.8, 2)
    box(f'Rock{i}', 'Stone' if i % 2 else 'StoneDark', (2 * s, 1.1 * s, 1.6 * s), (math.cos(a) * r, 0.4 * s, math.sin(a) * r), (rnd.uniform(-10, 10), rnd.uniform(0, 180), rnd.uniform(-10, 10)))


# ── the forest: proper conifers (a trunk, then 8 tiers that each pair an octagon of two turned slabs with a smaller
# drooping skirt below), three rings getting denser and simpler with distance, undergrowth, fog walls between the
# rows so the forest fades into the dark (user 2026-12-02: "dense forest ... fog from that forest side ... the
# outskirts very dark so the menu pops out")
def pine(name, x, z, h, tiers):
    trunkD = 0.6 + h * 0.016
    cyl(name + 'Trunk', 'BarkDark', h * 0.5, trunkD, (x, h * 0.25, z), (0, 0, 90))
    lean = rnd.uniform(-2, 2)
    for t in range(tiers):
        f = t / tiers
        w = (1 - f * 0.9) * h * 0.2
        y = h * (0.34 + f * 0.62)
        yaw = rnd.uniform(0, 45)
        tone = ('PineDark', 'Pine')[(t + int(x)) % 2]
        box(name + f'T{t}', tone, (w, h * 0.07, w), (x, y, z), (lean, yaw, 0))
        box(name + f'U{t}', tone, (w, h * 0.07, w), (x, y, z), (lean, yaw + 45, 0))
        if tiers >= 6:
            box(name + f'S{t}', 'PineDark', (w * 1.08, h * 0.025, w * 1.08), (x, y - h * 0.045, z), (lean, yaw + 22.5, 0))
    box(name + 'Top', 'PineDark', (h * 0.03, h * 0.08, h * 0.03), (x, h * 0.97, z), (0, 0, 0))


def blocked(a):
    # keep the view over the gun player's shoulder open (the camera sits at -Z, a little left)
    return abs(math.atan2(math.sin(a - (-math.pi / 2 - 0.15)), math.cos(a - (-math.pi / 2 - 0.15)))) < 0.42


k = 0
for ring, (r0, r1, n, tiers) in enumerate([(21, 28, 34, 8), (29, 38, 50, 6), (39, 56, 70, 4)]):
    for i in range(n):
        a = (i + rnd.uniform(-0.35, 0.35)) / n * math.tau
        if ring == 0 and blocked(a):
            continue
        r = rnd.uniform(r0, r1)
        pine(f'Pine{k}', math.cos(a) * r, math.sin(a) * r + 5, rnd.uniform(24, 38) + ring * 4, tiers)
        k += 1
# undergrowth: low bushes and ferns at the forest edge
for i in range(36):
    a, r = rnd.uniform(0, math.tau), rnd.uniform(15, 24)
    if blocked(a) and r < 20:
        continue
    s_ = rnd.uniform(0.8, 1.8)
    cyl(f'Bush{i}', 'Moss', s_ * 1.2, s_ * 2.2, (math.cos(a) * r, s_ * 0.5, math.sin(a) * r + 5), (0, rnd.uniform(0, 90), 90))
    box(f'BushTop{i}', 'Pine', (s_ * 1.4, s_ * 0.5, s_ * 1.4), (math.cos(a) * r, s_ * 1.05, math.sin(a) * r + 5), (0, rnd.uniform(0, 90), 0))
# fog walls: rings of tall dark see-through panels facing the fire between the rows, denser further out
for ring, (r, n, slot) in enumerate([(24, 26, 'Fog'), (33, 34, 'Fog'), (44, 42, 'FogDeep'), (58, 52, 'FogDeep')]):
    for i in range(n):
        a = i / n * math.tau
        if ring == 0 and blocked(a):
            continue
        w = math.tau * r / n * 1.05
        box(f'Fog{ring}_{i}', slot, (w, 46, 0.2), (math.cos(a) * r, 22, math.sin(a) * r + 5), (0, 90 - math.degrees(a), 0))


# markers the game uses (not parts): where the two sitters go, the camera, the fire light
MARKERS = {
    'GunSeat': (0.4, 1.55, -5.2, 4),        # x, y (seat top), z, yaw facing +Z (toward the fire)
    'SmokeSeat': (-0.6, 1.45, 5.6, 172),    # faces -Z (toward the fire and the camera)
    'Fire': (0, 1.2, 0, 0),
    'Camera': (-4.4, 4.1, -13.0, 0),        # behind the gun player's LEFT shoulder: the rifle on his knees shows
    'CameraLook': (0.9, 2.0, 2.5, 0),
}


def lua(path):
    n = lambda v: f'{round(v, 3):g}'
    out = ['-- Generated by tools/menuscene/campfire.py (the main-menu campfire backdrop). Do not edit by hand.',
           '-- { shape, name, slot, size {x,y,z}, pos {x,y,z}, rot {deg x,y,z} }; slots -> colour + Roblox material.', 'return {', '\tSlots = {']
    for k_, v in SLOTS.items():
        rgb, matname = v[0], v[1]
        c = ','.join(str(int(min(1, x * 1.0) ** (1 / 2.2) * 255)) for x in rgb)
        alpha = f', {v[2]}' if len(v) > 2 else ''
        out.append(f'\t\t{k_} = {{ {c}, "{matname}"{alpha} }},')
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
    for k_, v in SLOTS.items():
        rgb = v[0]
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
        if shape in ('Block', 'Wedge'):
            if slot in ('Fog', 'FogDeep'):
                continue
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
