"""The zombie pounce, keyframed (user 2026-11-26: "mark it out step by step, small keyframes, smooth eased in from the walk
and eased out into the walk by stumbling"). One source of truth:
  python tools/anim/leap.py            -> src/shared/Modules/LeapKeys.luau (the game reads it: Modules/LeapPath)
  blender -b --python tools/anim/leap.py -- strip <out.png>   -> a side-view strip of the whole move, one pose per 1/15 s

Reference beats (animal pounce / human lunge breakdowns: anticipation, push-off, reach, contact, absorb, recovery):
  walk -> a longer stride on the right foot (weight shifts forward) -> plants it and coils (knees bend, arms swing back,
  head drops) -> push-off (back leg extends, arms thrown forward, head up) -> flight (body stretched, claws reaching) ->
  claws come down, legs swing under -> contact (absorbs low, hands forward) -> stumbles a step on the left, a step on the
  right, rising -> walking again.
Times: seconds from the start of the move. AIR is filled in per leap (distance); keys after the jump are offset by it.
Angles: degrees, Roblox joint C0 offsets (x+ = limb forward / waist back / head up; z+ right arm out). Missing = 0.
Root: forward travel (studs) and height offset per key; the flight part is a separate arc (apex), see root_at().
"""
import json, math, os, sys

# 2026-11-26 v2, from Mortuus (official gameplay trailer, 0:10.34-0:10.50, stepped at 0.04 s): the zombie does not jump. It
# surges at you UPRIGHT, feet on the ground in a long running stride, BOTH ARMS THROWN UP HIGH AND OUT (claws up beside the
# head), closing ~6 studs in a tenth of a second, then the claws come down on you. Our version: a short dip, the surge
# (arms rise high + wide, a long stride, a slight lean, barely off the ground), the claws rake down, a stumble step, the walk.
PRE = [  # (time, root_fwd, root_dy, pitch_deg, joints): the tell, short
    (0.00, 0.00, 0.00, 0, {}),
    (0.06, 0.25, -0.06, 4, dict(Waist=(-8,), RightHip=(18,), RightKnee=(-20,), LeftHip=(-10,), LeftKnee=(-24,), RightShoulder=(20, 0, -10), LeftShoulder=(24, 0, 10), RightElbow=(30,), LeftElbow=(30,), Neck=(6,))),
    (0.13, 0.45, -0.22, 8, dict(Waist=(-14,), RightHip=(34,), RightKnee=(-40,), LeftHip=(-6,), LeftKnee=(-46,), RightShoulder=(60, 0, -30), LeftShoulder=(66, 0, 30), RightElbow=(55,), LeftElbow=(55,), Neck=(14,))),
    (0.20, 0.75, -0.14, 10, dict(Waist=(-10,), RightHip=(20,), RightKnee=(-24,), LeftHip=(-22,), LeftKnee=(-22,), RightShoulder=(110, 0, -42), LeftShoulder=(116, 0, 42), RightElbow=(70,), LeftElbow=(70,), Neck=(18,))),
]
LAUNCH = PRE[-1][0]  # the surge starts here
AIR = [  # (fraction of the surge 0..1, pitch_deg, joints): upright, arms high and wide, a long running stride
    (0.00, 10, PRE[-1][4]),
    (0.30, 12, dict(Waist=(-6,), RightHip=(-30,), RightKnee=(-34,), LeftHip=(40,), LeftKnee=(-18,), RightShoulder=(128, 0, -48), LeftShoulder=(134, 0, 48), RightElbow=(80,), LeftElbow=(80,), Neck=(20,))),
    (0.65, 14, dict(Waist=(-8,), RightHip=(36,), RightKnee=(-16,), LeftHip=(-30,), LeftKnee=(-38,), RightShoulder=(136, 0, -44), LeftShoulder=(140, 0, 44), RightElbow=(72,), LeftElbow=(72,), Neck=(22,))),
    (1.00, 12, dict(Waist=(-12,), RightHip=(26,), RightKnee=(-30,), LeftHip=(-10,), LeftKnee=(-34,), RightShoulder=(126, 0, -30), LeftShoulder=(130, 0, 30), RightElbow=(55,), LeftElbow=(55,), Neck=(20,))),
]
POST = [  # (time after the surge, extra fwd, root_dy, pitch_deg, joints): claws rake down, a stumble step, back into the walk
    (0.00, 0.00, 0.00, 12, AIR[-1][2]),
    (0.10, 0.45, -0.25, 18, dict(Waist=(-30,), RightHip=(30,), RightKnee=(-44,), LeftHip=(-8,), LeftKnee=(-36,), RightShoulder=(70, 0, -10), LeftShoulder=(64, 0, 12), RightElbow=(22,), LeftElbow=(26,), Neck=(26,))),
    (0.20, 0.80, -0.20, 14, dict(Waist=(-24,), RightHip=(6,), RightKnee=(-34,), LeftHip=(30,), LeftKnee=(-26,), RightShoulder=(30, 0, -6), LeftShoulder=(20, 0, 8), RightElbow=(24,), LeftElbow=(22,), Neck=(18,))),
    (0.32, 1.20, -0.06, 8, dict(Waist=(-14,), RightHip=(24,), RightKnee=(-16,), LeftHip=(-18,), LeftKnee=(-28,), RightShoulder=(-10,), LeftShoulder=(14,), RightElbow=(16,), LeftElbow=(14,), Neck=(10,))),
    (0.44, 1.55, 0.00, 3, dict(Waist=(-6,), RightHip=(-8,), RightKnee=(-20,), LeftHip=(12,), LeftKnee=(-8,), RightShoulder=(8,), LeftShoulder=(-6,), RightElbow=(8,), LeftElbow=(8,), Neck=(4,))),
    (0.54, 1.80, 0.00, 0, {}),
]
JOINTS = ["Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee"]


def ang(j, k):
    v = j.get(k)
    return list(v) + [0] * (3 - len(v)) if v else [0, 0, 0]


def export():
    """the key tracks as Luau tables"""
    def track(keys, tcol, extra):
        rows = []
        for k in keys:
            j = k[-1]
            rows.append('{ t = %g, %s, j = { %s } }' % (k[tcol], extra(k), ', '.join('%s = {%g, %g, %g}' % ((n,) + tuple(ang(j, n))) for n in JOINTS)))
        return '{\n\t\t' + ',\n\t\t'.join(rows) + ',\n\t}'
    out = ['-- generated by tools/anim/leap.py: the zombie pounce keys (see that file for the beats). Do not edit.', 'return {',
           '\tLaunch = %g,' % LAUNCH,
           '\tPre = ' + track(PRE, 0, lambda k: 'fwd = %g, dy = %g, pitch = %g' % (k[1], k[2], k[3])) + ',',
           '\tAir = ' + track(AIR, 0, lambda k: 'pitch = %g' % k[1]) + ',',
           '\tPost = ' + track(POST, 0, lambda k: 'fwd = %g, dy = %g, pitch = %g' % (k[1], k[2], k[3])) + ',',
           '}', '']
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
    open(os.path.join(root, 'src', 'shared', 'Modules', 'LeapKeys.luau'), 'w', encoding='utf-8', newline='\n').write('\n'.join(out))


# ---------------------------------------------------------------- the same maths as Modules/LeapPath (Catmull-Rom through keys)
def cr(p0, p1, p2, p3, u):
    return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u)


def sample(keys, t, get):
    """Catmull-Rom through the keys' values at time t (ends clamped)"""
    ts = [k[0] for k in keys]
    if t <= ts[0]: return get(keys[0])
    if t >= ts[-1]: return get(keys[-1])
    i = max(i for i in range(len(ts) - 1) if ts[i] <= t)
    u = (t - ts[i]) / (ts[i + 1] - ts[i])
    a, b, c, d = keys[max(i - 1, 0)], keys[i], keys[i + 1], keys[min(i + 2, len(keys) - 1)]
    return [cr(*(get(x)[n] for x in (a, b, c, d)), u) for n in range(len(get(b)))]


def pose_at(t, air, dist, apex=0.25):
    """(root fwd, root up, pitch, {joint: (x,y,z)}) at t for a leap of `dist` studs (launch to landing) taking `air` s"""
    land = LAUNCH + air
    if t <= LAUNCH:
        fwd, dy, pitch = sample(PRE, t, lambda k: [k[1], k[2], k[3]])
        js = {n: sample(PRE, t, lambda k, n=n: ang(k[4], n)) for n in JOINTS}
    elif t <= land:
        a = (t - LAUNCH) / air
        e = 1 - (1 - a) * (1 - a) * (1 - 0.35 * a)                   # bursts off the mark, eases into the grab
        fwd = PRE[-1][1] + dist * e
        dy = PRE[-1][2] * (1 - a) + 4 * apex * a * (1 - a)
        pitch = sample(AIR, a, lambda k: [k[1]])[0]
        js = {n: sample(AIR, a, lambda k, n=n: ang(k[2], n)) for n in JOINTS}
    else:
        r = t - land
        fwd, dy, pitch = sample(POST, r, lambda k: [k[1], k[2], k[3]])
        fwd += PRE[-1][1] + dist
        js = {n: sample(POST, r, lambda k, n=n: ang(k[4], n)) for n in JOINTS}
    return fwd, dy, pitch, js


# ---------------------------------------------------------------- Blender strip: a blocky R15 walker posed at each step
def strip(out, air=0.3, dist=6.0):
    import bpy
    from mathutils import Matrix, Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    # R15 walker in Roblox space (root at the origin, floor at y = -3); parts: (name, parent joint, joint pos in parent space, size, centre offset from the joint)
    PARTS = [
        ('LowerTorso', 'Root', None, (0, -0.2, 0), (2, 0.4, 1), (0, 0, 0)),
        ('UpperTorso', 'Waist', 'LowerTorso', (0, 0.2, 0), (2, 1.6, 1), (0, 0.8, 0)),
        ('Head', 'Neck', 'UpperTorso', (0, 1.6, 0), (1.2, 1.2, 1.2), (0, 0.6, 0)),
        ('RightUpperArm', 'RightShoulder', 'UpperTorso', (1.25, 1.45, 0), (0.5, 1.2, 0.5), (0, -0.55, 0)),
        ('RightLowerArm', 'RightElbow', 'RightUpperArm', (0, -1.1, 0), (0.45, 1.1, 0.45), (0, -0.55, 0)),
        ('LeftUpperArm', 'LeftShoulder', 'UpperTorso', (-1.25, 1.45, 0), (0.5, 1.2, 0.5), (0, -0.55, 0)),
        ('LeftLowerArm', 'LeftElbow', 'LeftUpperArm', (0, -1.1, 0), (0.45, 1.1, 0.45), (0, -0.55, 0)),
        ('RightUpperLeg', 'RightHip', 'LowerTorso', (0.5, -0.2, 0), (0.6, 1.3, 0.6), (0, -0.65, 0)),
        ('RightLowerLeg', 'RightKnee', 'RightUpperLeg', (0, -1.3, 0), (0.55, 1.3, 0.55), (0, -0.65, 0)),
        ('LeftUpperLeg', 'LeftHip', 'LowerTorso', (-0.5, -0.2, 0), (0.6, 1.3, 0.6), (0, -0.65, 0)),
        ('LeftLowerLeg', 'LeftKnee', 'LeftUpperLeg', (0, -1.3, 0), (0.55, 1.3, 0.55), (0, -0.65, 0)),
    ]
    rad = math.radians

    def rot(x, y, z):
        return Matrix.Rotation(rad(x), 4, 'X') @ Matrix.Rotation(rad(y), 4, 'Y') @ Matrix.Rotation(rad(z), 4, 'Z')

    def to_b(m):  # Roblox space -> Blender (x -> -x, y -> z, z -> y)
        S = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        return S @ m   # the boxes are built in Roblox axes: only the result is converted

    mats = {}
    for i, (name, col) in enumerate((('skin', (0.42, 0.48, 0.38)), ('cloth', (0.3, 0.28, 0.24)), ('ghost', (0.6, 0.62, 0.66)))):
        m = bpy.data.materials.new(name); m.diffuse_color = (*col, 1); mats[name] = m
        m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (*col, 1)
    steps = [k / 15 for k in range(int((LAUNCH + air + POST[-1][0]) * 15) + 1)]
    for si, t in enumerate(steps):
        fwd, dy, pitch, js = pose_at(t, air, dist)
        base = Matrix.Translation(Vector((0, 3 + dy, 0))) @ rot(-pitch, 0, 0)   # travel is printed under each pose
        world = {'Root': base}
        frame = {}
        for name, joint, parent, jpos, size, off in PARTS:
            parentM = world[parent] if parent else base
            a = js.get(joint, [0, 0, 0])
            M = parentM @ Matrix.Translation(Vector(jpos)) @ rot(*a)
            world[name] = M
            mesh = bpy.data.meshes.new(name)
            import bmesh
            bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
            bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts); bmesh.ops.translate(bm, vec=Vector(off), verts=bm.verts)
            bm.to_mesh(mesh); bm.free()
            ob = bpy.data.objects.new('%s_%d' % (name, si), mesh); sc.collection.objects.link(ob)
            # spread the poses out along +x so each step stands on its own (travel is kept in z)
            ob.matrix_world = Matrix.Translation(Vector((-si * 3.2, 0, 0))) @ Matrix.Rotation(math.radians(-90), 4, 'Z') @ to_b(M)   # facing -x: seen side on
            ob.data.materials.append(mats['cloth' if 'Torso' in name or 'Upper' in name and 'Leg' in name else 'skin'])
        lab = bpy.data.curves.new('t%d' % si, 'FONT'); lab.body = '%.2f  %.1f' % (t, fwd); lab.size = 0.45
        lo = bpy.data.objects.new('lab%d' % si, lab); sc.collection.objects.link(lo); lo.location = (-si * 3.2 - 0.6, -3, 0.2); lo.rotation_euler = (math.pi / 2, 0, 0)
    # floor + light + a camera looking from the side (Roblox +x side: Blender -x... the strip runs along Blender -x)
    bpy.ops.mesh.primitive_plane_add(size=1); fl = bpy.context.object; fl.scale = (len(steps) * 3.2 + 6, 40, 1); fl.location = (-len(steps) * 1.6, 8, 0)
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sc.collection.objects.link(sun); sun.rotation_euler = (0.9, 0.2, 0.6); sun.data.energy = 3
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.5, 0.55, 0.6, 1)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = len(steps) * 3.2 + 4
    cam.location = (-len(steps) * 1.6 + 1.6, -40, 4); cam.rotation_euler = (math.pi / 2, 0, 0); sc.camera = cam
    sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x = 3000; sc.render.resolution_y = 560
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if args and args[0] == 'strip':
        strip(args[1])
    else:
        export(); print('wrote LeapKeys.luau')
