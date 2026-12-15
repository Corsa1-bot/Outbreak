# Last Stop boarding cutscene: the ladder zombie's three clips, keyed in Blender on our real Walker1 rig.
#   blender -b --factory-startup --python tools/anim/evaczombie/evac_zombie.py -- <out dir> [render dir]
# The armature is built in ROBLOX coordinates (Y up, -Z = the zombie's face) under an object turned +90 deg about X for
# Blender's Z-up view: every bone's rest frame IS its Motor6D joint frame (Walker1's C0/C1 carry no rotation), so a pose
# bone's matrix_basis IS the Motor6D.Transform (Pose.CFrame) with no conversion.
# Clips (user 2026-12-15: "zombie ... jumping behind player with 1 arm on ladder struggling", "falls off back facing
# floor"): Leap (catch the rung with the RIGHT hand), Hang (one-arm struggle loop: legs kicking, left arm swiping up),
# Fall (head shot snap, lets go, falls backwards, lands on its back, settles). Keep anims simple: few keys, eased.
# The hand that holds the rung is pinned by an IK target at PIN (HRP space): the code hangs the root off the rung by it.
# Out: <out>/EvacZombie<Clip>.rbxmx (KeyframeSequence, for the Open Cloud Animation upload) + src/client/World/
# EvacZombieClips.luau (the same frames at 15 fps + PIN + the body's lowest point per frame: a fallback player and the
# fall's floor fit), and render strips into [render dir].
import bpy, json, math, os, sys
from mathutils import Matrix, Vector, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else os.path.join(HERE, "out")
RENDER = argv[1] if len(argv) > 1 else None
os.makedirs(OUT, exist_ok=True)
FPS = 30
rad = math.radians

rig = json.load(open(os.path.join(HERE, "walker1_rig.json")))
MOTORS = rig["motors"]
LIMBS = {k: Vector(v) for k, v in rig["limbs"].items()}
JOINT_OF = {m["p1"]: m["n"] for m in MOTORS}  # part -> its Motor6D name

# ---------------------------------------------------------------- scene + rig
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
world = bpy.data.worlds.new("W")
world.color = (0.05, 0.055, 0.06)
scene.world = world

turn = bpy.data.objects.new("RobloxSpace", None)  # Roblox (x, y, z) -> Blender (x, -z, y)
turn.rotation_euler = (rad(90), 0, 0)
scene.collection.objects.link(turn)

arm_data = bpy.data.armatures.new("Walker1")
arm = bpy.data.objects.new("Walker1", arm_data)
arm.parent = turn
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = {}
for m in MOTORS:
    head = LIMBS[m["p0"]] + Vector(m["c0"])
    b = arm_data.edit_bones.new(m["p1"])
    b.head = head
    b.tail = head + Vector((0, 0.25, 0))  # +Y, roll 0: the bone frame = the joint frame (identity rotation)
    b.roll = 0
    eb[m["p1"]] = b
for m in MOTORS:
    if m["p0"] in eb:
        eb[m["p1"]].parent = eb[m["p0"]]
        eb[m["p1"]].use_connect = False
# the IK effector: a helper bone whose tail sits in the right palm (not exported)
tip = arm_data.edit_bones.new("GripTip")
tip.head = LIMBS["RightHand"] + Vector((0, 0.12, 0))
tip.tail = LIMBS["RightHand"] + Vector((0, -0.05, 0))
tip.parent = eb["RightHand"]
bpy.ops.object.mode_set(mode="POSE")
for pb in arm.pose.bones:
    pb.rotation_mode = "QUATERNION"

# boxes for every visible part, parented to its limb's bone
def mat(name, rgb):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1)
    return m

bpy.ops.object.mode_set(mode="OBJECT")
mesh = bpy.data.meshes.new("unit")
v = [(x, y, z) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
mesh.from_pydata(v, [], f)
for limb, name, size, pos, col in rig["parts"]:
    o = bpy.data.objects.new(limb + "_" + name, mesh.copy())
    o.data.materials.append(mat(limb + name, col))
    o.color = (col[0] / 255, col[1] / 255, col[2] / 255, 1)
    scene.collection.objects.link(o)
    o.parent = arm
    o.parent_type = "BONE"
    o.parent_bone = limb if limb in eb else "LowerTorso"
    bone = arm_data.bones[o.parent_bone]
    # bone parenting hangs the child off the bone's TAIL in armature space: undo that with the parent inverse
    rest = bone.matrix_local @ Matrix.Translation((0, bone.length, 0))
    o.matrix_parent_inverse = rest.inverted()
    o.matrix_basis = Matrix.Translation(pos) @ Matrix.Diagonal((*size, 1))

# the ladder (context for the renders): rungs along the zombie's X, in front of it
def box(name, size, pos, col):
    o = bpy.data.objects.new(name, mesh.copy())
    o.data.materials.append(mat(name, col))
    o.color = (col[0] / 255, col[1] / 255, col[2] / 255, 1)
    scene.collection.objects.link(o)
    o.parent = turn
    o.matrix_basis = Matrix.Translation(pos) @ Matrix.Diagonal((*size, 1))
    return o

# ---------------------------------------------------------------- pose helpers
def R(x=0, y=0, z=0):  # = CFrame.Angles(rad x, rad y, rad z) (X then Y then Z, intrinsic)
    return Matrix.Rotation(rad(x), 4, "X") @ Matrix.Rotation(rad(y), 4, "Y") @ Matrix.Rotation(rad(z), 4, "Z")

def T(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))

ROOT_J = LIMBS["HumanoidRootPart"] + Vector(MOTORS[0]["c0"])  # the Root joint (HRP space)

def about(p, rot):  # LowerTorso's Transform that turns the whole body by rot about the HRP-space point p
    d = p - ROOT_J
    return T(*d) @ rot @ T(*(-d))

# hang pin: the right palm with the arm raised over the head (fitted below from a reference pose)
REF = {"RightUpperArm": R(172, 0, -2), "RightLowerArm": R(4), "LowerTorso": R(0, 0, 17)}

def apply(pose):
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    for k, m in pose.items():
        arm.pose.bones[k].matrix_basis = m
    bpy.context.view_layer.update()

def palm():
    pb = arm.pose.bones["GripTip"]
    return (pb.matrix @ Matrix.Translation((0, pb.length, 0))).to_translation()  # armature (Roblox HRP) space

apply(REF)
PIN = palm().copy()
print("PIN", tuple(round(c, 4) for c in PIN))
LADDER_Z = PIN.z  # the rung runs through the fist
for k in range(-3, 4):
    box("Rung%d" % k, (2.2, 0.15, 0.15), (PIN.x - 0.4, PIN.y - k * 2.238, LADDER_Z), (120, 92, 60))
for sx in (-1, 1):
    box("Rope%d" % sx, (0.12, 16, 0.12), (PIN.x - 0.4 + sx * 1.1, PIN.y, LADDER_Z), (150, 140, 110))
box("Floor", (30, 0.2, 30), (0, -3.1 - 9.0, 0), (70, 66, 60))  # the lot, ~9 under the hang (renders only)

target = bpy.data.objects.new("PinTarget", None)
target.parent = arm
target.location = PIN
scene.collection.objects.link(target)
ik = arm.pose.bones["GripTip"].constraints.new("IK")
ik.target = target
ik.chain_count = 4  # GripTip, RightHand, RightLowerArm, RightUpperArm
ik.use_stretch = False

# ---------------------------------------------------------------- the clips
def hang_pose(t, k=1.0):
    """the one-arm struggle at loop time t (2.0 s loop); k scales the struggle (0 = still)"""
    w = math.pi * t  # period 2 s
    sx = 9 * math.sin(w) + 3 * math.sin(2 * w + 0.7)  # pendulum toward / away from the ladder (deg)
    sz = 6 * math.sin(w + 1.3)
    tw = 12 * math.sin(w + 0.4)
    body = about(PIN, R(sx * k, tw * 0.5 * k, sz * k)) @ R(0, 0, 17)
    kickR = math.sin(2 * w) * 0.8 + 0.2 * math.sin(3 * w + 1)
    kickL = math.sin(2 * w + 2.4) * 0.8 + 0.2 * math.sin(3 * w + 2.2)
    swipe = (0.5 + 0.5 * math.sin(2 * w + 1.0)) ** 1.5  # two swipes up at the climber a loop (fast up, slower back)
    return {
        "LowerTorso": body,
        "UpperTorso": R(-8 + 6 * math.sin(2 * w) * k, tw * k, -6 * k),
        "Head": R(56 + 12 * math.sin(2 * w + 2.0) * k, 16 * math.sin(w + 0.3) * k, -10 + 8 * math.sin(2 * w) * k),
        "RightUpperArm": R(172, 0, -2),
        "RightLowerArm": R(4),
        "LeftUpperArm": R(70 + 125 * swipe * k, 0, -30 + 14 * swipe),
        "LeftLowerArm": R(85 - 75 * swipe * k),
        "LeftHand": R(-30 * swipe),
        "RightUpperLeg": R(8 + 38 * kickR * k, 0, 8),
        "RightLowerLeg": R(-34 - 46 * max(-kickR, 0) * k - 12 * k),
        "RightFoot": R(-24 * kickR * k),
        "LeftUpperLeg": R(4 + 40 * kickL * k, 0, -10),
        "LeftLowerLeg": R(-30 - 48 * max(-kickL, 0) * k - 12 * k),
        "LeftFoot": R(-24 * kickL * k),
    }

CLIPS = {}

# LEAP 1.0 s: crouch on the heap -> launch -> the right arm up, reaching -> the catch (IK on at 0.8) -> the hang
CLIPS["Leap"] = {
    "len": 1.0,
    "keys": [
        (0.0, {"LowerTorso": T(0, -0.85, 0) @ R(-24), "UpperTorso": R(-18), "Head": R(36),
               "RightUpperArm": R(-38, 0, 10), "LeftUpperArm": R(-42, 0, -10), "RightLowerArm": R(24), "LeftLowerArm": R(28),
               "RightUpperLeg": R(72, 0, 6), "LeftUpperLeg": R(66, 0, -6), "RightLowerLeg": R(-112), "LeftLowerLeg": R(-104),
               "RightFoot": R(34), "LeftFoot": R(30)}),
        (0.2, {"LowerTorso": T(0, 0.15, 0) @ R(-8), "UpperTorso": R(4), "Head": R(48),
               "RightUpperArm": R(150, 0, 6), "LeftUpperArm": R(118, 0, -14), "RightLowerArm": R(18), "LeftLowerArm": R(30),
               "RightUpperLeg": R(-6, 0, 4), "LeftUpperLeg": R(-2, 0, -4), "RightLowerLeg": R(-8), "LeftLowerLeg": R(-14),
               "RightFoot": R(-34), "LeftFoot": R(-30)}),
        (0.5, {"LowerTorso": T(0, 0.1, 0) @ R(-4, 0, 6), "UpperTorso": R(-10, 6), "Head": R(52, 8),
               "RightUpperArm": R(176, 0, -6), "LeftUpperArm": R(138, 0, -30), "RightLowerArm": R(4), "LeftLowerArm": R(44),
               "RightUpperLeg": R(46, 0, 6), "LeftUpperLeg": R(30, 0, -6), "RightLowerLeg": R(-78), "LeftLowerLeg": R(-60),
               "RightFoot": R(10), "LeftFoot": R(0)}),
        (0.8, None),  # = the hang at 0 with a jolt: filled below
        (1.0, None),
    ],
    "ik": [(0.0, 0.0), (0.7, 0.0), (0.8, 1.0), (1.0, 1.0)],
}
jolt = hang_pose(0.0)
jolt["LowerTorso"] = about(PIN, R(-14, 0, 5)) @ R(0, 0, 17)  # the catch: the body swings in under the rung
jolt["RightUpperLeg"], jolt["LeftUpperLeg"] = R(40, 0, 6), R(28, 0, -8)
jolt["RightLowerLeg"], jolt["LeftLowerLeg"] = R(-70), R(-55)
CLIPS["Leap"]["keys"][3] = (0.8, jolt)
CLIPS["Leap"]["keys"][4] = (1.0, hang_pose(0.0))

# HANG 2.0 s loop (sampled densely from hang_pose: it is a function already)
CLIPS["Hang"] = {"len": 2.0, "keys": [(i / 8, hang_pose(i / 8)) for i in range(17)], "ik": [(0.0, 1.0), (2.0, 1.0)], "loop": True}

# FALL 1.8 s: the head snaps back (the shot), the hand opens, the body tips back off the rung, lands flat on its back
# at 0.7 (the code times the drop to that key), a bounce, then limp
lie = 90
CLIPS["Fall"] = {
    "len": 1.8,
    "keys": [
        (0.0, hang_pose(0.0)),
        (0.07, {**hang_pose(0.0), "Head": R(78, -10, 6), "UpperTorso": R(14, 6), "LowerTorso": about(PIN, R(12, 0, 2)) @ R(0, 0, 17),
                "LeftUpperArm": R(150, 0, -40), "LeftLowerArm": R(30)}),
        (0.3, {"LowerTorso": R(42, 0, 6), "UpperTorso": R(10), "Head": R(40, -14),
               "RightUpperArm": R(150, 0, 48), "LeftUpperArm": R(140, 0, -52), "RightLowerArm": R(40), "LeftLowerArm": R(36),
               "RightUpperLeg": R(52, 0, 8), "LeftUpperLeg": R(34, 0, -8), "RightLowerLeg": R(-46), "LeftLowerLeg": R(-62)}),
        (0.7, {"LowerTorso": R(lie, 0, 4), "UpperTorso": R(4), "Head": R(14, -10),
               "RightUpperArm": R(120, 0, 70), "LeftUpperArm": R(112, 0, -74), "RightLowerArm": R(26), "LeftLowerArm": R(30),
               "RightUpperLeg": R(30, 0, 8), "LeftUpperLeg": R(22, 0, -8), "RightLowerLeg": R(-36), "LeftLowerLeg": R(-44)}),
        (0.84, {"LowerTorso": T(0, 0.12, 0) @ R(lie - 8, 0, 3), "UpperTorso": R(-6), "Head": R(30, -16),
                "RightUpperArm": R(110, 0, 78), "LeftUpperArm": R(104, 0, -80), "RightLowerArm": R(40), "LeftLowerArm": R(46),
                "RightUpperLeg": R(46, 0, 8), "LeftUpperLeg": R(40, 0, -8), "RightLowerLeg": R(-58), "LeftLowerLeg": R(-70)}),
        (1.1, {"LowerTorso": R(lie, 0, 2), "UpperTorso": R(0), "Head": R(6, 26, 4),
               "RightUpperArm": R(98, 0, 82), "LeftUpperArm": R(94, 0, -86), "RightLowerArm": R(28), "LeftLowerArm": R(52),
               "RightUpperLeg": R(10, 0, 8), "LeftUpperLeg": R(42, 0, -10), "RightLowerLeg": R(-18), "LeftLowerLeg": R(-74)}),
        (1.8, {"LowerTorso": R(lie, 0, 2), "UpperTorso": R(0), "Head": R(4, 34, 6),
               "RightUpperArm": R(96, 0, 84), "LeftUpperArm": R(92, 0, -88), "RightLowerArm": R(24), "LeftLowerArm": R(46),
               "RightUpperLeg": R(8, 0, 8), "LeftUpperLeg": R(24, 0, -10), "RightLowerLeg": R(-14), "LeftLowerLeg": R(-46)}),
    ],
    "ik": [(0.0, 1.0), (0.06, 1.0), (0.12, 0.0), (1.8, 0.0)],
}

EXPORT = [m["p1"] for m in MOTORS]

# ---------------------------------------------------------------- key, sample, write
def key_clip(clip):
    act = bpy.data.actions.new(clip)
    arm.animation_data_create()
    arm.animation_data.action = act
    c = CLIPS[clip]
    prev = {}
    for t, pose in c["keys"]:
        fr = 1 + round(t * FPS)
        full = {n: Matrix.Identity(4) for n in EXPORT}
        full.update(pose)
        for n, m in full.items():
            pb = arm.pose.bones[n]
            pb.matrix_basis = m
            q = pb.rotation_quaternion.copy()
            if n in prev and prev[n].dot(q) < 0:
                pb.rotation_quaternion = -q
            prev[n] = pb.rotation_quaternion.copy()
            pb.keyframe_insert("location", frame=fr)
            pb.keyframe_insert("rotation_quaternion", frame=fr)
    for t, w in c["ik"]:
        ik.influence = w
        ik.keyframe_insert("influence", frame=1 + round(t * FPS))
    return act

def sample(clip, fps):
    """every frame's Transform (from the evaluated pose: IK baked in) + the palm + the body's lowest point, HRP space"""
    c = CLIPS[clip]
    n = round(c["len"] * fps)
    frames = []
    parts = [o for o in scene.objects if o.parent == arm]
    for i in range(n + 1):
        t = i / fps
        scene.frame_set(1 + int(t * FPS), subframe=(t * FPS) % 1)
        bpy.context.view_layer.update()
        tr = {}
        for name in EXPORT:
            pb = arm.pose.bones[name]
            # the visual local transform (constraints included) = rest-relative, parent-relative
            local = arm.convert_space(pose_bone=pb, matrix=pb.matrix, from_space="POSE", to_space="LOCAL")
            tr[name] = local
        low = 1e9
        for o in parts:
            mw = arm.matrix_world.inverted() @ o.matrix_world  # HRP space
            for corner in ((x, y, z) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)):
                low = min(low, (mw @ Vector(corner)).y)
        frames.append({"t": t, "tr": tr, "palm": palm().copy(), "low": low})
    return frames

def cf_xml(m):
    p = m.to_translation()
    r = m.to_3x3()
    vals = [p.x, p.y, p.z] + [r[i][j] for i in range(3) for j in range(3)]
    tags = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"]
    return "".join("<%s>%.6f</%s>" % (tg, vl, tg) for tg, vl in zip(tags, vals))

def write_rbxmx(clip, frames):
    ref = [0]
    def nref():
        ref[0] += 1
        return "RBX%d" % ref[0]
    children = {}
    for m in MOTORS:
        children.setdefault(m["p0"], []).append(m["p1"])
    def pose_xml(part, tr):
        m = tr.get(part, Matrix.Identity(4))
        s = '<Item class="Pose" referent="%s"><Properties><CoordinateFrame name="CFrame">%s</CoordinateFrame>' % (nref(), cf_xml(m))
        s += '<token name="EasingDirection">0</token><token name="EasingStyle">0</token><string name="Name">%s</string><float name="Weight">1</float></Properties>' % part
        for ch in children.get(part, []):
            s += pose_xml(ch, tr)
        return s + "</Item>"
    loop = "true" if CLIPS[clip].get("loop") else "false"
    s = ['<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" version="4">']
    s.append('<Item class="KeyframeSequence" referent="%s"><Properties><bool name="Loop">%s</bool><token name="Priority">5</token><string name="Name">EvacZombie%s</string></Properties>' % (nref(), loop, clip))
    for fr in frames:
        s.append('<Item class="Keyframe" referent="%s"><Properties><float name="Time">%.5f</float><string name="Name">Keyframe</string></Properties>' % (nref(), fr["t"]))
        s.append(pose_xml("HumanoidRootPart", fr["tr"]))
        s.append("</Item>")
    s.append("</Item></roblox>")
    path = os.path.join(OUT, "EvacZombie%s.rbxmx" % clip)
    open(path, "w").write("".join(s))
    return path

def q4(m):
    q = m.to_quaternion()
    p = m.to_translation()
    return q, p

def luau_clip(clip, frames):
    lines = ["\t%s = {" % clip, "\t\tlen = %.3f, fps = 15, loop = %s," % (CLIPS[clip]["len"], "true" if CLIPS[clip].get("loop") else "false")]
    lines.append("\t\tpalm = { %s }," % ", ".join("{ %.3f, %.3f, %.3f }" % tuple(f["palm"]) for f in frames))
    lines.append("\t\tlow = { %s }," % ", ".join("%.3f" % f["low"] for f in frames))
    lines.append("\t\tjoints = {")
    for name in EXPORT:
        seq = []
        prevq = None
        for f in frames:
            q, p = q4(f["tr"][name])
            if prevq is not None and prevq.dot(q) < 0:
                q = -q
            prevq = q
            seq.append("%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f" % (p.x, p.y, p.z, q.x, q.y, q.z, q.w))
        lines.append("\t\t\t%s = { %s }," % (JOINT_OF[name], ", ".join(seq)))
    lines.append("\t\t},")
    lines.append("\t},")
    return lines

luau = [
    "-- GENERATED by tools/anim/evaczombie/evac_zombie.py (Blender, our Walker1 rig): the Last Stop ladder zombie's clips at",
    "-- 15 fps. joints[<Motor6D name>] = flat { px, py, pz, qx, qy, qz, qw } per frame (the Transform); palm = the right palm",
    "-- (the rung hand) and low = the body's lowest point, both in HumanoidRootPart space per frame. Uploaded as Animation",
    "-- assets too (ids in World/EvacCutscene); this table is the fallback player + the hang / floor fit. Do not edit by hand.",
    "return {",
    "\tpin = { %.4f, %.4f, %.4f }," % tuple(PIN),
]
for clip in ("Leap", "Hang", "Fall"):
    key_clip(clip)
    hi = sample(clip, FPS)
    path = write_rbxmx(clip, hi)
    lo = sample(clip, 15)
    luau += luau_clip(clip, lo)
    print("CLIP", clip, "frames", len(hi), "->", path, "palm drift (hang)", max((f["palm"] - PIN).length for f in hi[-5:]))
    if RENDER:
        os.makedirs(RENDER, exist_ok=True)
        cams = {
            "side": ((13.0, 0.5, 0.0), (0, -0.5, 0)),  # from the zombie's right, Roblox coords
            "back": ((7.0, 3.5, 10.0), (0.3, -0.3, -0.2)),  # 3/4 from behind (its back is +Z)
            "pov": ((0.9, 10.0, 4.5), (0.4, -0.5, -0.2)),  # the climber's look down over the shoulder (above + behind it)
        }
        scene.render.engine = "BLENDER_WORKBENCH"
        scene.display.shading.color_type = "OBJECT"
        scene.display.shading.light = "STUDIO"
        scene.render.resolution_x, scene.render.resolution_y = 420, 560
        for cname, (eye, look) in cams.items():
            cam = bpy.data.objects.get("Cam_" + cname) or bpy.data.objects.new("Cam_" + cname, bpy.data.cameras.new("C" + cname))
            if cam.name not in scene.collection.objects:
                scene.collection.objects.link(cam)
            ew = turn.matrix_world @ Vector(eye)
            lw = turn.matrix_world @ Vector(look)
            cam.location = ew
            cam.rotation_euler = (lw - ew).to_track_quat("-Z", "Y").to_euler()
            cam.data.lens = 40
            scene.camera = cam
            n = len(hi)
            step = max(1, n // 8)
            for i in range(0, n, step):
                scene.frame_set(1 + i)
                scene.render.filepath = os.path.join(RENDER, "%s_%s_%02d.png" % (clip, cname, i))
                bpy.ops.render.render(write_still=True)
luau.append("}")
dst = os.path.join(ROOT, "src", "client", "World", "EvacZombieClips.luau")
open(dst, "w").write("\n".join(luau) + "\n")
print("WROTE", dst)
