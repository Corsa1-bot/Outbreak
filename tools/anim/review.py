"""Anim Lab review scene: our first-person viewmodel (kit arms + kit gun) driven by a reload sampled from Poses.luau.
blender -b --factory-startup --python tools/anim/review.py -- <samples.json> <index> <out dir>
samples.json = tools/anim/sample.luau output (a list of reloads); index picks one. Writes <out dir>/f_###.png per frame
(tools/anim/sheet.py makes the contact sheet + preview). Camera = the player's (Roblox camera space, vertical FOV 75). Composition mirrors
Viewmodel.update: G = hip * ELBOW * grip * ELBOW^-1; slide / mag / posed left arm / straight block arm on top of it."""
import sys, os, re, json, math
import bpy
from mathutils import Matrix, Vector, Quaternion

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "design"))
import gunkit
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kits
kit = kits.load  # BuildModels' view of a kit (OVERRIDE / RECOLOR / DROP)

args = sys.argv[sys.argv.index("--") + 1:]
samples, index, out = json.load(open(args[0])), int(args[1]), args[2]
clip = samples[index]
gun_name = clip["gun"]
os.makedirs(out, exist_ok=True)
VM = open(os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau"), encoding="utf-8").read()
BUILD = os.path.join(ROOT, "src", "server", "Build")

# --- Roblox CFrame helpers (4x4 mathutils matrices in Roblox space) ---
def T(x, y, z):
    return Matrix.Translation((x, y, z))

def angles(rx, ry, rz):  # CFrame.Angles = Rx * Ry * Rz
    return Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")

def cframe12(c):
    x, y, z, *r = c
    return Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1)))

def kitcf(c):  # x, y, z, qx, qy, qz, qw
    m = Quaternion((c[6], c[3], c[4], c[5])).normalized().to_matrix().to_4x4()
    m.translation = Vector(c[:3])
    return m

NUM = r"(-?[\d.]+)"
def lua_cframe(expr):
    """CFrame.new(a, b, c) [* CFrame.Angles(rad(x), rad(y), rad(z))] -> Matrix"""
    m = re.search(r"CFrame\.new\(%s, %s, %s\)" % (NUM, NUM, NUM), expr)
    out = T(*map(float, m.groups())) if m else Matrix.Identity(4)
    a = re.search(r"CFrame\.Angles\(rad\(%s\), rad\(%s\), rad\(%s\)\)" % (NUM, NUM, NUM), expr)
    if a:
        out = out @ angles(*(math.radians(float(v)) for v in a.groups()))
    return out

def vm_line(pattern):
    return re.search(pattern, VM).group(1)

HIP = lua_cframe(vm_line(r"\n\t%s = (CFrame[^\n]*)" % gun_name) if re.search(r"\n\t%s = CFrame" % gun_name, VM)
                 else vm_line(r"local DEFAULT_HIP = (CFrame[^\n]*)"))
ELBOW = lua_cframe(vm_line(r"local ELBOW = (CFrame[^\n]*)"))
POSES = open(os.path.join(ROOT, "src", "client", "Combat", "Poses.luau"), encoding="utf-8").read()
BREAK_LOW = lua_cframe(re.search(r"\n\tlow = (CFrame\.new\([^)]*\))", POSES).group(1))
LOAD_TILT = lua_cframe(vm_line(r"local LOAD_TILT = (CFrame[^\n]*)"))
vec = lambda name: Vector(map(float, re.search(r"local %s = Vector3\.new\(%s, %s, %s\)" % (name, NUM, NUM, NUM), VM).groups()))
ARM_SHOULDER, ARM_HOLD = vec("ARM_SHOULDER"), vec("ARM_HOLD")
ARM_SHIFT, BREAK_SHOULDER = vec("ARM_SHIFT"), vec("BREAK_SHOULDER")
FIST = vec("FIST_SIZE")
FIST_AT = float(re.search(r"local FIST_AT = CFrame\.new\(0, 0, %s\)" % NUM, VM).group(1))
SLIDE_COCKED = float(re.search(r"local SLIDE_COCKED = %s" % NUM, VM).group(1))
GLOVE = tuple(int(v) for v in re.search(r"local GLOVE = Color3\.fromRGB\((\d+), (\d+), (\d+)\)", VM).groups())
HAND_PARTS = set(re.findall(r"(\w+) = true", re.search(r"local HAND_PARTS = \{([^}]*)\}", VM).group(1)))
TINT = {"6c7862": (86, 100, 92), "485241": (58, 70, 64), "69665a": (82, 80, 74), "7b7e81": (66, 68, 72)}

# --- kits (BuildModels order: BoxKit wins, then ArmouryKit, then ModelKit) ---

arms, gunk = kit("Arms"), kit(gun_name)
markers = lambda groups: {g["group"]: Vector(g["marker"]) for g in groups if "marker" in g}
def biggest(parts):
    return max(parts, key=lambda p: p["size"][0] * p["size"][1] * p["size"][2])

# --- scene ---
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox (x, y, z) -> Blender (x, -z, y)
PI = P.inverted()
mats = {}

def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)

def material(rgb, metal):
    key = (rgb, metal)
    if key not in mats:
        m = bpy.data.materials.new("m%d" % len(mats))
        m.diffuse_color = (*lin(rgb), 1)
        m.metallic = 0.5 if metal else 0
        m.roughness = 0.45 if metal else 0.7
        mats[key] = m
    return mats[key]

def make(p, rgb=None):
    s = p["size"]
    if p["shape"] == "Cylinder":
        bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=20, rotation=(0, math.pi / 2, 0))
        bpy.ops.object.transform_apply(rotation=True)
    elif p["shape"] == "Ball":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=16, ring_count=10)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    for v in o.data.vertices:  # bake the size (Roblox axes), so the object matrix is a pure rigid transform
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    col = rgb or TINT.get(p["color"]) or tuple(int(p["color"][i:i + 2], 16) for i in (0, 2, 4))
    o.data.materials.append(material(col, p["slot"] in ("Steel", "SteelDark", "Brass", "SteelWorn")))
    o.name = p["name"]
    o.rotation_mode = "QUATERNION"
    o["half"] = [s[0] / 2, s[1] / 2, s[2] / 2]
    return o

def place(o, m):  # m = Roblox camera-space matrix
    o.matrix_world = P @ m  # vertices are in Roblox part axes

parts = []  # (object, kind, rest matrix in its frame)
gm = markers(gunk)
grip0 = T(*gm.get("Grip", Vector()))
slide_main = bolt_main = None
CYLINDER_SWING = math.radians(float(re.search(r"local CYLINDER_SWING = rad\(%s\)" % NUM, VM).group(1)))
_co = re.search(r"local CYLINDER_OUT = %s" % NUM, VM)
CYLINDER_OUT = float(_co.group(1)) if _co else 0.0  # swung out this much further off the frame (grip X); the loader goes with it
BOLT_PULL = float(re.search(r"local BOLT_KICK, BOLT_PULL = %s, %s" % (NUM, NUM), VM).group(2))
for g in gunk:
    if "parts" not in g:
        continue
    kind = g["group"] if g["group"] in ("Slide", "Mag", "Bolt", "Cylinder", "Loader", "Barrels", "Shell1", "Shell2") else "gun"
    if kind == "Slide":
        slide_main = grip0.inverted() @ kitcf(biggest(g["parts"])["cf"])
    if kind == "Bolt":
        bolt_main = grip0.inverted() @ kitcf(biggest(g["parts"])["cf"])
    for p in g["parts"]:
        if re.match(r"^Sling\d|^SlingBuckle$|^SlingKeeper$", p["name"]):
            continue  # Combat/Strap hides the kit sling and draws its own rope
        o = make(p)
        if kind == "Cylinder" and re.match(r"^BulletTip\d|^CaseRim\d|^Primer\d", p["name"]):
            o["round"] = True  # a chambered round: gone while the cylinder is dumped
        parts.append((o, kind, grip0.inverted() @ kitcf(p["cf"])))

am = markers(arms)
rgrip = T(*am["RightGrip"])
left_group = next(g for g in arms if g.get("group") == "LeftArm")
fore = biggest(left_group["parts"])
fore_rest = rgrip.inverted() @ kitcf(fore["cf"])
for g in arms:
    if "parts" not in g or g["group"] in ("Root", "RightFist"):
        continue
    for p in g["parts"]:
        if p["name"] == "WatchGlass":
            continue
        rgb = GLOVE if p["slot"] == "Glove" else None
        rest = rgrip.inverted() @ kitcf(p["cf"])
        if g["group"] == "LeftArm":
            parts.append((make(p, rgb), "posed", rest))
            if p["name"] not in HAND_PARTS:
                parts.append((make(p, rgb), "straight", fore_rest.inverted() @ rest))
        else:
            parts.append((make(p, rgb), "right", rest))
fist = make({"name": "LeftFist", "shape": "Block", "size": list(FIST), "color": "000000", "slot": "Glove"}, GLOVE)
parts.append((fist, "straight", T(0, 0, FIST_AT)))
fs = fore["size"]
sleeve_rgb = TINT.get(fore["color"]) or tuple(int(fore["color"][i:i + 2], 16) for i in (0, 2, 4))
sleeve = make({"name": "LeftSleeve", "shape": "Block", "size": [fs[0], fs[1], 1.4], "color": fore["color"], "slot": "Sleeve"}, sleeve_rgb)
parts.append((sleeve, "straight", T(0, 0, -fs[2] / 2 - 0.7)))

# Sovereign-style two-handed holds: Viewmodel.leftHold (LEFT[gun] elbow/offset), applied to the posed left arm
left_hold = Matrix.Identity(4)
lm = re.search(r"\n\t%s = \{ elbow = Vector3\.new\(%s, %s, %s\), offset = Vector3\.new\(%s, %s, %s\)" % ((gun_name,) + (NUM,) * 6), VM)
if lm and "LeftGrip" in gm:
    v = list(map(float, lm.groups()))
    elbow, offset = Vector(v[:3]), Vector(v[3:])
    rest_hand, rest_elbow = am["LeftGrip"] - am["RightGrip"], fore_rest.translation
    target = gm["LeftGrip"] - gm.get("Grip", Vector()) + offset
    frm, to = (rest_hand - rest_elbow).normalized(), -elbow.normalized()
    axis = frm.cross(to)
    turn = Matrix.Rotation(math.acos(max(-1, min(1, frm.dot(to)))), 4, axis.normalized()) if axis.length > 1e-4 else Matrix.Identity(4)
    left_hold = T(*target) @ turn @ T(*(-rest_hand))

# camera + light
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
sc.collection.objects.link(cam)
cam.data.sensor_fit = "VERTICAL"
cam.data.angle_y = math.radians(75)
cam.data.clip_start = 0.1  # Roblox near plane
cam.matrix_world = Matrix.Rotation(math.pi / 2, 4, "X")  # looks along Blender +Y (Roblox -Z), up +Z
sc.camera = cam
sc.render.engine = "BLENDER_WORKBENCH"
sh = sc.display.shading
sh.light, sh.color_type = "STUDIO", "MATERIAL"
sh.show_shadows, sh.shadow_intensity = True, 0.35
sh.show_cavity = True
sc.display.shading.show_specular_highlight = True
sc.world = bpy.data.worlds.new("W")
sc.render.resolution_x, sc.render.resolution_y = 640, 360
sc.render.film_transparent = False
sh.background_type = "VIEWPORT"
sh.background_color = (0.32, 0.43, 0.58)

# --- drive it ---
BELT = re.compile(r"^Link\d+|^Round\d+(Case|Bullet)")


def frame_mats(f):
    u, grip, left, hidden, hand, fist_on, slide, mag_at, arm = f[:9]
    bolt = f[9] if len(f) > 9 else 0
    brk = f[10] if clip.get("kind") == "breakAction" else None
    if brk:  # break-action: the block fist from its hold to the held palm (+ ARM_SHIFT, camera space) as the arm reaches in
        open_, reach, low = brk[0], brk[1], brk[2]
        drop = Matrix.Translation(BREAK_LOW.translation * low)
        G0 = drop @ HIP @ ELBOW @ cframe12(grip) @ ELBOW.inverted()
        shift = G0.to_3x3().inverted() @ ARM_SHIFT
        rest_v, piv = Vector(clip["rest"]), Vector(clip["pivot"])
        hand = list(rest_v.lerp(piv + shift, reach) + Vector(left))
        fist_on, arm = True, reach
    if clip.get("kind") in ("magSwap", "shellIn"):  # the simple arm is always out: the block fist at the hold (belt) + offset
        fist_on, hand = True, [clip["rest"][i] + left[i] for i in range(3)]
    tilt = LOAD_TILT if clip.get("kind") == "shellIn" else Matrix.Identity(4)  # Viewmodel: the shotgun tilts its port in while loading
    G = HIP @ ELBOW @ tilt @ cframe12(grip) @ ELBOW.inverted()
    if brk:
        G = G0
    slide_m = G @ slide_main @ T(0, 0, SLIDE_COCKED * slide) @ slide_main.inverted() if slide_main else G
    mag_m = G @ T(*(mag_at or (0, 0, 0)))
    posed = G @ T(*left) @ left_hold
    straight = None
    if fist_on and hand:
        point = (G @ Vector((*hand, 1))).to_3d()
        shoulder = ARM_HOLD.lerp(BREAK_SHOULDER if brk else ARM_SHOULDER, arm)
        d = (point - shoulder).normalized()
        x = Vector((0, 1, 0)).cross(d).normalized()
        y = d.cross(x)
        pos = point - d * FIST_AT
        straight = Matrix(((x.x, y.x, d.x, pos.x), (x.y, y.y, d.y, pos.y), (x.z, y.z, d.z, pos.z), (0, 0, 0, 1)))
    bolt_m = G @ bolt_main @ T(0, 0, BOLT_PULL * bolt) @ bolt_main.inverted() if bolt_main else G
    cyl_m = load_m = G
    bar_m = sh1 = sh2 = G
    if brk:
        h = gm["Hinge"] - gm.get("Grip", Vector())
        rot = T(*h) @ Matrix.Rotation(-clip["breakAngle"] * brk[0], 4, "X") @ T(*(-h))
        bar_m = G @ rot
        sh1 = G @ T(*(brk[5] or (0, 0, 0))) @ rot
        sh2 = G @ T(*(brk[6] or (0, 0, 0))) @ rot
    if len(f) > 10 and clip.get("kind") == "revolver":  # revolver: the cylinder swings about the crane (bore axis), the ejector pushes, the loader rides the hand
        swing, eject, _, _, off = f[10][:5]
        c = gm.get("Crane", Vector()) - gm.get("Grip", Vector())
        cyl_m = G @ T(CYLINDER_OUT * swing, 0, 0) @ T(*c) @ Matrix.Rotation(CYLINDER_SWING * swing, 4, Vector((0, 0, -1))) @ T(*(-c)) @ T(0, 0, -0.04 * eject)
        load_m = G @ T(CYLINDER_OUT, 0, 0) @ T(*(off or (0, 0, 0)))
    return {"gun": G, "right": G, "Slide": slide_m, "Mag": mag_m, "Bolt": bolt_m, "Cylinder": cyl_m, "Loader": load_m, "Barrels": bar_m, "Shell1": sh1, "Shell2": sh2, "posed": posed, "straight": straight}, hidden, fist_on

from bpy_extras.object_utils import world_to_camera_view

def obb_depth(ma, ha, mb, hb):
    """SAT overlap depth of two boxes (matrices + half sizes), 0 = apart"""
    ra, rb = ma.to_3x3(), mb.to_3x3()
    A = [ra.col[i].normalized() for i in range(3)]
    B = [rb.col[i].normalized() for i in range(3)]
    d = mb.translation - ma.translation
    axes = A + B + [a.cross(b) for a in A for b in B]
    best = 9.0
    for ax in axes:
        if ax.length < 1e-6:
            continue
        ax = ax.normalized()
        pa = sum(ha[i] * abs(ax.dot(A[i])) for i in range(3))
        pb = sum(hb[i] * abs(ax.dot(B[i])) for i in range(3))
        o = pa + pb - abs(d.dot(ax))
        if o <= 0:
            return 0.0
        best = min(best, o)
    return best

ARM_BOXES = [(rest, Vector(o["half"])) for o, kind, rest in parts if kind == "straight"]
def arm_cover(F, aspect):
    """vault baseline: a 24x14 ray grid vs the straight arm's boxes -> (% of cells hit, hits in the 48 centre cells)"""
    t = math.tan(math.radians(75) / 2)
    boxes = [((F @ rest).inverted(), h) for rest, h in ARM_BOXES]
    hit = centre = 0
    for i in range(24):
        for j in range(14):
            d = Vector((((i + 0.5) / 24 * 2 - 1) * t * aspect, (1 - (j + 0.5) / 14 * 2) * t, -1))
            for inv, h in boxes:
                o, v = inv @ Vector((0, 0, 0)), inv.to_3x3() @ d
                lo, hi = 0.0, 1e9
                for k in range(3):
                    if abs(v[k]) < 1e-9:
                        if abs(o[k]) > h[k]:
                            break
                        continue
                    a, b = (-h[k] - o[k]) / v[k], (h[k] - o[k]) / v[k]
                    lo, hi = max(lo, min(a, b)), min(hi, max(a, b))
                    if lo > hi:
                        break
                else:
                    if hi > 0.1:  # past the near plane
                        hit += 1
                        centre += 8 <= i < 16 and 4 <= j < 10
                        break
    return [round(hit / 336 * 100, 1), centre]
def sat_gap(ma, ha, mb, hb):
    """separation of two oriented boxes (matrix, half extents): > 0 apart, < 0 overlapping (SAT, all 15 axes)"""
    ra, rb = ma.to_3x3(), mb.to_3x3()
    A = [ra.col[i].normalized() for i in range(3)]
    B = [rb.col[i].normalized() for i in range(3)]
    d = mb.translation - ma.translation
    axes = A + B + [a.cross(b) for a in A for b in B]
    sep = -9.0
    for ax in axes:
        if ax.length < 1e-6:
            continue
        ax = ax.normalized()
        pa = sum(ha[i] * abs(ax.dot(A[i])) for i in range(3))
        pb = sum(hb[i] * abs(ax.dot(B[i])) for i in range(3))
        sep = max(sep, abs(d.dot(ax)) - pa - pb)
    return sep


muzzle = gm.get("Muzzle", Vector()) - gm.get("Grip", Vector())
def screen(m_point):  # Roblox camera-space point -> (x, y) in 0..1 from the top left
    v = world_to_camera_view(sc, cam, (P @ Vector((*m_point, 1))).to_3d())
    return [round(v.x, 4), round(1 - v.y, 4), round(v.z, 3)]
frames = clip["frames"]
trace = []
for i, f in enumerate(frames):
    ms, hidden, fist_on = frame_mats(f)
    out_now = bool(f[7]) and any(abs(x) > 1e-4 for x in f[7])  # the box is out: the belt goes with it (Viewmodel arg.out1)
    for o, kind, rest in parts:
        frame = ms[kind]
        if frame is not None:
            place(o, frame @ rest)
        rev = f[10] if len(f) > 10 and clip.get("kind") == "revolver" else None
        if clip.get("kind") == "breakAction" and kind in ("Shell1", "Shell2"):
            b = f[10]
            o.hide_render = not (b[0] > 0.02 and (b[3] or b[4]))
            continue
        o.hide_render = frame is None or (rev is not None and ((kind == "Loader" and (not rev[3] or (re.match(r"^Round(Case|Tip)", o.name) is not None and len(rev) > 5 and not rev[5]))) or (o.get("round") and rev[2]))) or (kind == "Mag" and (hidden or (out_now and BELT.match(o.name) is not None))) or (kind == "posed" and fist_on)
    G = ms["gun"]
    tr = {"muzzle": screen((G @ Vector((*muzzle, 1))).to_3d()), "grip": screen(G.translation)}
    # the visible left hand (the block fist when it's out, else the posed hand): tools/anim/handspeed.py, review E16
    if ms["straight"] is not None and fist_on:
        tr["lhand"] = screen((ms["straight"] @ Vector((0, 0, FIST_AT, 1))).to_3d())
    elif ms["posed"] is not None:
        tr["lhand"] = screen(ms["posed"].translation)
    if ms["straight"] is not None:
        tr["fist"] = screen((ms["straight"] @ Vector((0, 0, FIST_AT, 1))).to_3d())
        tr["elbow"] = screen((ms["straight"] @ Vector((0, 0, -fs[2] / 2, 1))).to_3d())
        # nearest on-screen point of the straight arm (fist to sleeve end): the vault rule wants >= 0.25 from the eye
        near = 9
        for k in range(41):
            z = FIST_AT - (FIST_AT + fs[2] / 2 + 1.4) * k / 40
            for dx, dy in ((0, 0), (0.16, 0.16), (-0.16, 0.16), (0.16, -0.16), (-0.16, -0.16)):
                q = (ms["straight"] @ Vector((dx, dy, z, 1))).to_3d()
                v = screen(q)
                if v[2] > 0 and 0 <= v[0] <= 1 and 0 <= v[1] <= 1:
                    near = min(near, -q.z)
        tr["armDepth"] = round(near, 3)
        tr["cover"] = {k: arm_cover(ms["straight"], a) for k, a in (("16:9", 16 / 9), ("21:9", 21 / 9))}
        # the fist vs the mag it carries: SAT gap to the nearest visible mag part (negative = overlap). A carried mag
        # must sit ON the fist (LMG review: the Hammer's box floated 0.03 off it, touching only at a corner)
        fm = ms["straight"] @ T(0, 0, FIST_AT)
        best = (9.0, "")
        for o, kind, rest in parts:
            if kind == "Mag" and not o.hide_render:
                g = sat_gap(fm, Vector(FIST) / 2, ms["Mag"] @ rest, Vector(o["half"]))
                if g < best[0]:
                    best = (g, o.name)
        tr["fistMag"] = [round(best[0], 3), best[1]]
        # the rest of the straight arm (cuff, watch, sleeve) vs the mag and the gun: a wrist can sit inside a drum while
        # the fist is fine (specials review: the Mauler's GloveCuff 0.10 into its drum at the resting hold)
        worst = {"armMag": (9.0, ""), "armGun": (9.0, ""), "fistGun": (9.0, "")}
        for a, ka, ra in parts:
            if ka != "straight" or a.hide_render:
                continue
            am_ = ms["straight"] @ ra
            for b, kb, rb in parts:
                if kb not in ("Mag", "gun", "Slide", "Bolt") or b.hide_render:
                    continue
                g = sat_gap(am_, Vector(a["half"]), ms[kb] @ rb, Vector(b["half"]))
                key = "fistGun" if a.name.startswith("LeftFist") else ("armMag" if kb == "Mag" else "armGun")
                if key == "fistGun" and kb == "Mag":
                    continue
                if g < worst[key][0]:
                    worst[key] = (g, a.name + "x" + b.name)
        for k, v in worst.items():
            tr[k] = [round(v[0], 3), v[1]]
        # the mag vs the right arm (Kestrel review K2: a bullpup well behind the right wrist, the mag went into the glove)
        mr = (9.0, "")
        for a, ka, ra in parts:
            if ka != "Mag" or a.hide_render:
                continue
            for b, kb, rb in parts:
                if kb != "right" or b.hide_render:
                    continue
                g = sat_gap(ms["Mag"] @ ra, Vector(a["half"]), ms["right"] @ rb, Vector(b["half"]))
                if g < mr[0]:
                    mr = (g, a.name + "x" + b.name)
        tr["magRight"] = [round(mr[0], 3), mr[1]]
        # the block fist vs the right arm and the gun (reviewer E2: it sank into the right cuff at the seat)
        fist_m = ms["straight"] @ T(0, 0, FIST_AT)
        worst = (0.0, "")
        for o2, kind2, rest2 in parts:
            if kind2 in ("right", "gun", "Slide", "Barrels") and ms.get(kind2) is not None:
                d2 = obb_depth(fist_m, FIST / 2, ms[kind2] @ rest2, Vector(o2["half"]))
                if d2 > worst[0]:
                    worst = (d2, kind2 + ":" + o2.name)
        tr["fistHit"] = [round(worst[0], 3), worst[1]]
    # a revolver's swung-out cylinder and its loader vs the frame (Warden review A3: rims 0.009, loader 0.014 into it);
    # the crane is hinged to the frame by design
    if clip.get("kind") == "revolver":
        worst = {"loaderGun": (9.0, ""), "cylGun": (9.0, "")}
        for a, ka, ra in parts:
            if ka not in ("Loader", "Cylinder") or a.hide_render or a.name.startswith("Crane"):
                continue
            am_ = ms[ka] @ ra
            key = "loaderGun" if ka == "Loader" else "cylGun"
            for b, kb, rb in parts:
                if kb != "gun" or b.hide_render:
                    continue
                g = sat_gap(am_, Vector(a["half"]), ms["gun"] @ rb, Vector(b["half"]))
                if g < worst[key][0]:
                    worst[key] = (g, a.name + "x" + b.name)
        for k, v in worst.items():
            tr[k] = [round(v[0], 3), v[1]]
    if ms.get("Mag") is not None:
        tr["mag"] = screen(ms["Mag"].translation)  # the mag's origin on screen (is the mag work in view?)
    trace.append(tr)
    if os.environ.get("ANIMLAB_TRACE_ONLY"):  # numbers only (pose tuning): skip the renders
        continue
    sc.render.filepath = os.path.join(out, "f_%03d.png" % i)
    bpy.ops.render.render(write_still=True)
json.dump(trace, open(os.path.join(out, "trace.json"), "w"))
print("ANIMLAB done", len(frames), "frames ->", out)
