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

PRE = [  # (time, root_fwd, root_dy, pitch_deg, joints)
    (0.00, 0.00, 0.00, 0, {}),
    (0.07, 0.35, 0.05, 4, dict(Waist=(-6,), RightHip=(22,), RightKnee=(-18,), LeftHip=(-16,), LeftKnee=(-22,), RightShoulder=(-18,), LeftShoulder=(20,), Neck=(4,))),
    (0.14, 0.85, 0.10, 8, dict(Waist=(-10,), RightHip=(34,), RightKnee=(-8,), LeftHip=(-26,), LeftKnee=(-30,), RightShoulder=(-28,), LeftShoulder=(30,), RightElbow=(14,), LeftElbow=(20,), Neck=(6,))),
    (0.21, 1.25, -0.10, 14, dict(Waist=(-22,), RightHip=(30,), RightKnee=(-28,), LeftHip=(-20,), LeftKnee=(-42,), RightShoulder=(-30,), LeftShoulder=(-10,), RightElbow=(22,), LeftElbow=(24,), Neck=(14,))),
    (0.28, 1.45, -0.42, 20, dict(Waist=(-34,), RightHip=(44,), RightKnee=(-62,), LeftHip=(10,), LeftKnee=(-70,), RightShoulder=(-38,), LeftShoulder=(-36,), RightElbow=(28,), LeftElbow=(28,), Neck=(24,))),
    (0.34, 1.55, -0.48, 22, dict(Waist=(-38,), RightHip=(50,), RightKnee=(-72,), LeftHip=(18,), LeftKnee=(-78,), RightShoulder=(-42,), LeftShoulder=(-40,), RightElbow=(30,), LeftElbow=(30,), Neck=(28,))),
    (0.40, 1.80, -0.20, 26, dict(Waist=(-20,), RightHip=(18,), RightKnee=(-30,), LeftHip=(-26,), LeftKnee=(-14,), RightShoulder=(70,), LeftShoulder=(60,), RightElbow=(26,), LeftElbow=(30,), Neck=(30,))),
]
LAUNCH = PRE[-1][0]  # the arc starts here
AIR = [  # (fraction of the flight 0..1, pitch_deg, joints): poses through the air
    (0.00, 26, PRE[-1][4]),
    (0.25, 34, dict(Waist=(-6,), RightHip=(-24,), RightKnee=(-26,), LeftHip=(-12,), LeftKnee=(-50,), RightShoulder=(118, 0, -8), LeftShoulder=(112, 0, 10), RightElbow=(10,), LeftElbow=(16,), Neck=(36,))),
    (0.55, 36, dict(Waist=(-4,), RightHip=(-18,), RightKnee=(-34,), LeftHip=(-6,), LeftKnee=(-58,), RightShoulder=(124, 0, -12), LeftShoulder=(120, 0, 14), RightElbow=(8,), LeftElbow=(12,), Neck=(34,))),
    (0.80, 24, dict(Waist=(-14,), RightHip=(22,), RightKnee=(-38,), LeftHip=(30,), LeftKnee=(-44,), RightShoulder=(92, 0, -16), LeftShoulder=(96, 0, 18), RightElbow=(30,), LeftElbow=(26,), Neck=(30,))),
    (1.00, 14, dict(Waist=(-24,), RightHip=(42,), RightKnee=(-56,), LeftHip=(46,), LeftKnee=(-58,), RightShoulder=(72, 0, -18), LeftShoulder=(76, 0, 20), RightElbow=(30,), LeftElbow=(28,), Neck=(28,))),
]
POST = [  # (time after landing, extra fwd, root_dy, pitch_deg, joints): absorb, stumble two steps, back to the walk
    (0.00, 0.00, 0.00, 14, AIR[-1][2]),
    (0.08, 0.30, -0.55, 18, dict(Waist=(-34,), RightHip=(56,), RightKnee=(-82,), LeftHip=(50,), LeftKnee=(-78,), RightShoulder=(50, 0, -20), LeftShoulder=(56, 0, 22), RightElbow=(34,), LeftElbow=(30,), Neck=(30,))),
    (0.18, 0.62, -0.40, 16, dict(Waist=(-30,), RightHip=(38,), RightKnee=(-60,), LeftHip=(10,), LeftKnee=(-62,), RightShoulder=(30, 0, -16), LeftShoulder=(-10, 0, 18), RightElbow=(26,), LeftElbow=(30,), Neck=(26,))),
    (0.30, 1.10, -0.12, 12, dict(Waist=(-22,), RightHip=(-14,), RightKnee=(-26,), LeftHip=(34,), LeftKnee=(-20,), RightShoulder=(20,), LeftShoulder=(-20,), RightElbow=(22,), LeftElbow=(18,), Neck=(18,))),
    (0.42, 1.55, -0.04, 8, dict(Waist=(-14,), RightHip=(28,), RightKnee=(-16,), LeftHip=(-22,), LeftKnee=(-30,), RightShoulder=(-16,), LeftShoulder=(18,), RightElbow=(16,), LeftElbow=(16,), Neck=(10,))),
    (0.54, 1.95, 0.00, 4, dict(Waist=(-8,), RightHip=(-12,), RightKnee=(-24,), LeftHip=(16,), LeftKnee=(-10,), RightShoulder=(10,), LeftShoulder=(-10,), RightElbow=(10,), LeftElbow=(10,), Neck=(4,))),
    (0.66, 2.30, 0.00, 0, {}),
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


def pose_at(t, air, dist, apex=1.6):
    """(root fwd, root up, pitch, {joint: (x,y,z)}) at t for a leap of `dist` studs (launch to landing) taking `air` s"""
    land = LAUNCH + air
    if t <= LAUNCH:
        fwd, dy, pitch = sample(PRE, t, lambda k: [k[1], k[2], k[3]])
        js = {n: sample(PRE, t, lambda k, n=n: ang(k[4], n)) for n in JOINTS}
    elif t <= land:
        a = (t - LAUNCH) / air
        e = 0.25 * a + 0.75 * a * a                                   # picks up speed off the ground, arrives hard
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
def strip(out, air=0.42, dist=9.0):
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
