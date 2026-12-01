"""Lane B melee review: our first-person melee hold (block right fist + the simple straight left arm) at rest and through
its swings, rendered offline in Blender from the SAME numbers the game uses, plus a whole-arm clip scan (E10).
blender -b --factory-startup --python tools/anim/melee.py -- <spec.json> <out dir>
spec.json = list of shots {label, weapon, [hip], [hold], [fist], [shoulder], [move], [u], [side]}. hip / hold are Lua
CFrame expressions (as written in Viewmodel.luau, e.g. "CFrame.new(0.4, -0.5, -0.9) * CFrame.Angles(rad(5), 0, rad(-20))"),
fist / shoulder Vector3 lists; anything left out is read from Viewmodel.luau (HIP / HOLD / SIMPLE) and MeleeMoves.luau.
Weapon geometry = tools/anim/melee_dump/<weapon>.txt (the BUILT model from Studio, relative to its Grip attachment; the
kit alone misses BuildModels' reshaping). Arms = ModelKit Arms (tools/anim/kits.py), like review.py.
Writes <out>/<label>.png and <out>/trace.json: per shot every contact (SAT depth > 0.005, not only the worst; lessons
2026-11-28), screen spots (grip, head, left fist), the arm's screen cover and whether anything covers the crosshair."""
import sys, os, re, json, math
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kits

args = sys.argv[sys.argv.index("--") + 1:]
shots, out = json.load(open(args[0])), args[1]
os.makedirs(out, exist_ok=True)
VM = open(os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau"), encoding="utf-8").read()
MM = open(os.path.join(ROOT, "src", "client", "Combat", "MeleeMoves.luau"), encoding="utf-8").read()
NUM = r"(-?[\d.]+)"


# --- Roblox CFrame helpers (4x4 mathutils matrices, Roblox axes) ---
def T(x, y, z):
    return Matrix.Translation((x, y, z))


def angles(rx, ry, rz):  # CFrame.Angles = Rx * Ry * Rz
    return Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")


def lua_num(s):
    s = s.strip()
    m = re.fullmatch(r"(?:math\.)?rad\((-?[\d.]+)\)", s)
    return math.radians(float(m.group(1))) if m else float(s)


def lua_cframe(expr):
    """a product of CFrame.new(x, y, z) / CFrame.Angles(a, b, c) terms (args numbers or rad(n)) -> Matrix"""
    m = Matrix.Identity(4)
    for kind, body in re.findall(r"CFrame\.(new|Angles)\(((?:[^()]|\([^()]*\))*)\)", expr):
        v = [lua_num(a) for a in body.split(",")]
        m = m @ (T(*v) if kind == "new" else angles(*v))
    return m


def vm_expr(table, key):
    """the CFrame expression of `key = ...` inside `local TABLE = {`"""
    i = VM.index("\nlocal %s = {" % table)
    m = re.compile(r"\n\t%s = (CFrame[^\n]*?),?\s*(--[^\n]*)?\n" % key).search(VM, i)
    return m.group(1) if m else None


def vec(name):
    return Vector(map(float, re.search(r"local %s = Vector3\.new\(%s, %s, %s\)" % (name, NUM, NUM, NUM), VM).groups()))


ELBOW = lua_cframe(re.search(r"local ELBOW = (CFrame[^\n]*)", VM).group(1))


def swing_from(weapon):
    """Viewmodel SWING_FROM[weapon] = { hip, hold } (the rest the #369 swings were keyed from), or None"""
    if "\nlocal SWING_FROM = {" not in VM:
        return None
    i = VM.index("\nlocal SWING_FROM = {")
    j = VM.index("\n}", i)
    m = re.search(r"\n\t%s = \{ hip = (CFrame.*?),\s*hold = (CFrame.*?)(?:,\s*hand = (CFrame.*?))? \}," % weapon, VM[i:j], re.S)
    if not m:
        return None
    return (lua_cframe(m.group(1)), lua_cframe(m.group(2)), lua_cframe(m.group(3)) if m.group(3) else None)


_sw = re.search(r"local SWING_IN, SWING_OUT = %s, %s" % (NUM, NUM), VM)
SWING_IN, SWING_OUT = (float(_sw.group(1)), float(_sw.group(2))) if _sw else (0.12, 0.15)


def cf_lerp(a, b, t):  # CFrame:Lerp (slerp the rotation, lerp the position)
    q = a.to_quaternion().slerp(b.to_quaternion(), t).to_matrix().to_4x4()
    q.translation = a.translation.lerp(b.translation, t)
    return q


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


ARM_HOLD = vec("ARM_HOLD")
FIST = vec("FIST_SIZE")
FIST_AT = float(re.search(r"local FIST_AT = CFrame\.new\(0, 0, %s\)" % NUM, VM).group(1))
GLOVE = tuple(int(v) for v in re.search(r"local GLOVE = Color3\.fromRGB\((\d+), (\d+), (\d+)\)", VM).groups())
HAND_PARTS = set(re.findall(r"(\w+) = true", re.search(r"local HAND_PARTS = \{([^}]*)\}", VM).group(1)))
DETAIL_HAND = set(re.findall(r"(\w+) = true", re.search(r"local DETAIL_HAND = \{([^}]*)\}", VM, re.S).group(1)))
HAND_SCALE = {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", re.search(r"local HAND_SCALE = \{([^}]*)\}", VM).group(1))}
GRIPS = json.load(open(os.path.join(ROOT, "tools", "anim", "grips.json")))  # tools/anim/grips.py: the closed right-hand grips
DETAILED = set(re.findall(r"(\w+) = true", re.search(r"local DETAILED_HAND = \{([^}]*)\}", VM).group(1)))  # melees on the posed hand


def simple(weapon):
    m = re.search(r"\n\t%s = \{ fist = Vector3\.(?:new\(%s, %s, %s\)|zero)([^\n]*)" % (weapon, NUM, NUM, NUM), VM)
    if not m:
        return None
    fist = Vector(map(float, m.groups()[:3])) if m.group(1) else Vector()
    h = re.search(r"hold = Vector3\.new\(%s, %s, %s\)" % (NUM, NUM, NUM), m.group(4))
    gd = re.search(r"guard = Vector3\.new\(%s, %s, %s\)" % (NUM, NUM, NUM), m.group(4))
    return {"fist": fist, "hold": Vector(map(float, h.groups())) if h else None, "away": "away = true" in m.group(4),
            "guard": Vector(map(float, gd.groups())) if gd else None}


# --- MeleeMoves: the keys + the same monotone Hermite as MeleeMoves.sample ---
def moves():
    out, name = {}, None
    for line in MM.split("\n"):
        m = re.match(r"MeleeMoves\.(\w+) = \{", line)
        if m:
            name = m.group(1); out[name] = []; continue
        k = re.match(r"\s*K\(([^)]*)\)", line)
        if name and k:
            v = [float(x) for x in k.group(1).split(",")] + [0, 0, 0, 0, 0, 0]
            out[name].append({"u": v[0], "p": Vector(v[1:4]), "r": Vector(v[4:7]), "t": v[7], "l": Vector(v[8:11]), "w": v[11], "y": v[12]})
        elif line.startswith("}"):
            name = None
    return out


MOVES = moves()


def mono(d0, d1):
    return 0 if d0 * d1 <= 0 else 2 * d0 * d1 / (d0 + d1)


def tangent(keys, i, f):
    if i == 0 or i == len(keys) - 1:
        return [0, 0, 0]
    a, k, b = keys[i - 1], keys[i], keys[i + 1]
    sc = f in ("t", "w", "y")
    va, vk, vb = [a[f]] if sc else a[f], [k[f]] if sc else k[f], [b[f]] if sc else b[f]
    return [mono((vk[j] - va[j]) / (k["u"] - a["u"]), (vb[j] - vk[j]) / (b["u"] - k["u"])) for j in range(len(va))]


def sample(keys, u):
    u = max(0, min(1, u))
    for i in range(1, len(keys)):
        a, b = keys[i - 1], keys[i]
        if u <= b["u"]:
            h = b["u"] - a["u"]
            t = (u - a["u"]) / h if h > 0 else 1
            t2, t3 = t * t, t * t * t
            h00, h10, h01, h11 = 2 * t3 - 3 * t2 + 1, t3 - 2 * t2 + t, -2 * t3 + 3 * t2, t3 - t2
            res = []
            for f in ("p", "r", "t", "l", "w", "y"):
                va = [a[f]] if f in ("t", "w", "y") else list(a[f])
                vb = [b[f]] if f in ("t", "w", "y") else list(b[f])
                ta, tb = tangent(keys, i - 1, f), tangent(keys, i, f)
                res.append([va[j] * h00 + ta[j] * h10 * h + vb[j] * h01 + tb[j] * h11 * h for j in range(len(va))])
            return Vector(res[0]), Vector(res[1]), res[2][0], Vector(res[3]), res[4][0], res[5][0]
    k = keys[-1]
    return k["p"], k["r"], k["t"], k["l"], k["w"], k["y"]


# --- the built weapon (Studio dump) ---
def load_weapon(name):
    parts, marks = [], {}
    for line in open(os.path.join(ROOT, "tools", "anim", "melee_dump", name + ".txt"), encoding="utf-8"):
        f = line.rstrip("\n").split("|")
        if f[0] == "A":
            marks[f[1]] = Vector(map(float, f[2].split(",")))
        elif len(f) == 5:
            c = list(map(float, f[3].split(",")))
            m = Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))
            parts.append({"name": f[0], "shape": f[1], "size": list(map(float, f[2].split(","))), "m": m, "color": f[4]})
    return parts, marks


# --- scene ---
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox (x, y, z) -> Blender (x, -z, y)
mats = {}


def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)


def material(rgb):
    if rgb not in mats:
        m = bpy.data.materials.new("m%d" % len(mats))
        m.diffuse_color = (*lin(rgb), 1)
        m.roughness = 0.6
        mats[rgb] = m
    return mats[rgb]


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def make(name, shape, s, rgb):
    if shape == "Cylinder":
        bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=20, rotation=(0, math.pi / 2, 0))
        bpy.ops.object.transform_apply(rotation=True)
    elif shape == "Ball":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=16, ring_count=10)
    elif shape == "Wedge":  # Roblox wedge: slope from top-back (+Z) down to front-bottom... (box is close enough for review)
        bpy.ops.mesh.primitive_cube_add(size=1)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    for v in o.data.vertices:
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    o.data.materials.append(material(rgb))
    o.name = name
    o["half"] = [s[0] / 2, s[1] / 2, s[2] / 2]
    return o


# arms (ModelKit), in arm-grip space
arms = kits.load("Arms")
am = {g["group"]: Vector(g["marker"]) for g in arms if "marker" in g}
def kitcf(c):
    from mathutils import Quaternion
    m = Quaternion((c[6], c[3], c[4], c[5])).normalized().to_matrix().to_4x4()
    m.translation = Vector(c[:3])
    return m
rgrip = T(*am["RightGrip"])
left_group = next(g for g in arms if g.get("group") == "LeftArm")
fore = max(left_group["parts"], key=lambda p: p["size"][0] * p["size"][1] * p["size"][2])
fore_rest = rgrip.inverted() @ kitcf(fore["cf"])
ARM = []  # (object, kind "right" | "straight", rest)
for g in arms:
    if "parts" not in g or g["group"] == "Root":
        continue
    for p in g["parts"]:
        if p["name"] == "WatchGlass":
            continue
        rgb = GLOVE if p["slot"] == "Glove" else hexrgb(p["color"])
        rest = rgrip.inverted() @ kitcf(p["cf"])
        if g["group"] == "LeftArm":
            if p["name"] not in HAND_PARTS:
                ARM.append((make("L_" + p["name"], p["shape"], p["size"], rgb), "straight", fore_rest.inverted() @ rest))
        elif g["group"] == "RightFist":
            ARM.append((make("R_" + p["name"], p["shape"], p["size"], rgb), "rfist", rest))
        elif p["name"] in DETAIL_HAND:  # the posed, detailed gripping hand (Viewmodel DETAILED_HAND melees)
            ARM.append((make("R_" + p["name"], p["shape"], p["size"], rgb), "rhand", rest))
        else:
            ARM.append((make("R_" + p["name"], p["shape"], p["size"], rgb), "right", rest))
ARM.append((make("L_Fist", "Block", list(FIST), GLOVE), "straight", T(0, 0, FIST_AT)))
fs = fore["size"]
# melee sleeves (Viewmodel SLEEVE_MELEE / SLEEVE_RIGHT): the arms run on back past the elbow, never a cut-off box mid-view
SLEEVE_MELEE, SLEEVE_RIGHT = (float(re.search(r"local SLEEVE_GUN, SLEEVE_MELEE, SLEEVE_RIGHT = [\d.]+, ([\d.]+), ([\d.]+)", VM).group(i)) for i in (1, 2))
ARM.append((make("L_Sleeve", "Block", [fs[0], fs[1], SLEEVE_MELEE], hexrgb(fore["color"])), "straight", T(0, 0, -fs[2] / 2 - SLEEVE_MELEE / 2)))
rs = next(p for g in arms if g.get("group") == "RightArm" for p in g["parts"] if p["name"] == "Sleeve")
rs_rest = rgrip.inverted() @ kitcf(rs["cf"])
to_grip = rs_rest.inverted() @ Vector((0, 0, 0))
ARM.append((make("R_SleeveExt", "Block", [rs["size"][0], rs["size"][1], SLEEVE_RIGHT], hexrgb(rs["color"])), "right",
            rs_rest @ T(0, 0, (-1 if to_grip.z > 0 else 1) * (rs["size"][2] / 2 + SLEEVE_RIGHT / 2))))

# the plain Knife's R6 arm (Viewmodel r6Arms, user 2026-12-01): one sleeve-coloured block along FORE_GRIP with a glove end
# round the grip; the posed right arm and hand are hidden for it
_fg = Vector(tuple(float(v) for v in re.search(r"local FORE_GRIP = Vector3\.new\(([^)]*)\)", VM).group(1).split(","))).normalized()
_r6 = [float(v) for v in re.search(r"local R6_W, R6_END, R6_LEN = ([\d.]+), ([\d.]+), ([\d.]+)", VM).groups()]
# (Viewmodel R6_FORE: the Knife along FORE_GRIP, the Hawk along its posed forearm's line)
R6_FORE = {"Knife": _fg, "Hawk": Vector((-0.166, 0.412, -0.726)).normalized()}
R6_HANG = {"Hawk": 1.6}  # Viewmodel R6_SHOULDER: hung from a shoulder this far back along the rest line
for _w, _f in R6_FORE.items():
    _z = -_f
    _x = (Vector((1, 0, 0)) - _z * _z.x).normalized()
    _y = _z.cross(_x)
    _ax = Matrix(((_x.x, _y.x, _z.x, 0), (_x.y, _y.y, _z.y, 0), (_x.z, _y.z, _z.z, 0), (0, 0, 0, 1)))
    if _w in R6_HANG:
        _ax = Matrix.Identity(4)  # (its frame is the fist -> shoulder line, set per shot)
    _wd = _r6[0] * {"Hawk": 0.9}.get(_w, 1.0)  # Viewmodel R6_THIN
    ARM.append((make("R6_End_" + _w, "Block", [_wd, _wd, _r6[1]], GLOVE), "r6" + _w, _ax))
    ARM.append((make("R6_Arm_" + _w, "Block", [_wd, _wd, _r6[2]], hexrgb(rs["color"])), "r6" + _w, _ax @ T(0, 0, _r6[1] / 2 + _r6[2] / 2)))

WEAPONS = {}


def weapon(name):
    if name not in WEAPONS:
        parts, marks = load_weapon(name)
        WEAPONS[name] = ([(make("W_" + p["name"], p["shape"], p["size"], hexrgb(p["color"])), p) for p in parts], marks)
    return WEAPONS[name]


# camera + light (review.py's)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
sc.collection.objects.link(cam)
cam.data.sensor_fit = "VERTICAL"
cam.data.angle_y = math.radians(75)
cam.data.clip_start = 0.1
cam.matrix_world = Matrix.Rotation(math.pi / 2, 4, "X")
sc.camera = cam
sc.render.engine = "BLENDER_WORKBENCH"
sh = sc.display.shading
sh.light, sh.color_type = "STUDIO", "MATERIAL"
sh.show_shadows, sh.shadow_intensity, sh.show_cavity = True, 0.35, True
sc.world = bpy.data.worlds.new("W")
sc.render.resolution_x, sc.render.resolution_y = (640, 360) if not os.environ.get("MELEE_HI") else (1920, 1080)  # MELEE_HI=1: close-up reads (grips)
sh.background_type = "VIEWPORT"
sh.background_color = (0.32, 0.43, 0.58)
from bpy_extras.object_utils import world_to_camera_view


def screen(p):
    v = world_to_camera_view(sc, cam, (P @ Vector((*p, 1))).to_3d())
    return [round(v.x, 3), round(1 - v.y, 3), round(v.z, 3)]


def sat(ma, ha, mb, hb):
    """overlap depth of two oriented boxes (0 = apart), all 15 SAT axes"""
    ra, rb = ma.to_3x3(), mb.to_3x3()
    A = [ra.col[i].normalized() for i in range(3)]
    B = [rb.col[i].normalized() for i in range(3)]
    d = mb.translation - ma.translation
    best = 9.0
    for ax in A + B + [a.cross(b) for a in A for b in B]:
        if ax.length < 1e-6:
            continue
        ax = ax.normalized()
        o = sum(ha[i] * abs(ax.dot(A[i])) for i in range(3)) + sum(hb[i] * abs(ax.dot(B[i])) for i in range(3)) - abs(d.dot(ax))
        if o <= 0:
            return 0.0
        best = min(best, o)
    return best


def ray_box(inv, h, d):
    o, v = inv @ Vector((0, 0, 0)), inv.to_3x3() @ d
    lo, hi = 0.0, 1e9
    for k in range(3):
        if abs(v[k]) < 1e-9:
            if abs(o[k]) > h[k]:
                return False
            continue
        a, b = (-h[k] - o[k]) / v[k], (h[k] - o[k]) / v[k]
        lo, hi = max(lo, min(a, b)), min(hi, max(a, b))
        if lo > hi:
            return False
    return hi > 0.1


import melee_2d


def lm2d(G, hold, tw, name):
    tip = (G @ hold @ Matrix.Rotation(math.radians(tw), 4, "Z") @ Vector((*melee_2d.HEAD[name], 1))).to_3d()
    return melee_2d.landmarks(list(G.translation), list(tip))


trace = []
P0 = P
for shot in shots:
    name = shot["weapon"]
    wparts, marks = weapon(name)
    hip = lua_cframe(shot.get("hip") or vm_expr("HIP", name))
    # shot "run" (0..1): the melee run pose (Viewmodel MELEE_RUN: a camera-space offset + a turn about the fist), applied to
    # everything in view, like Viewmodel's drop
    P = P0
    m = shot.get("run") and re.search(r"\n\t%s = \{ at = Vector3\.new\(([^)]*)\), turn = (CFrame[^}]*?) \}" % name, VM)
    if m:
        at = [float(v) for v in m.group(1).split(",")]
        hp = hip.translation
        P = P0 @ T(*at) @ T(*hp) @ lua_cframe(m.group(2).strip()) @ T(*(-hp))  # (the full pose: run = 1)
    hold_expr = shot.get("hold") or vm_expr("HOLD", name)
    hold = lua_cframe(hold_expr) if hold_expr else Matrix.Identity(4)
    sp = simple(name)
    if sp and shot.get("fist") is not None:
        sp["fist"] = Vector(shot["fist"])
    if sp and shot.get("shoulder") is not None:
        sp["hold"] = Vector(shot["shoulder"])
    if sp and shot.get("away") is not None:
        sp["away"] = shot["away"]
    tw, pose, one, lkey, wf, wy = 0.0, Matrix.Identity(4), False, Vector(), 0.0, 0.0
    if shot.get("move"):
        side = shot.get("side", 1)
        p, r, tw, lkey, wf, wy = sample(MOVES[shot["move"]], shot.get("u", 0))
        wy *= side
        lkey = Vector((lkey.x * side, lkey.y, lkey.z))
        tw *= side
        pose = T(p.x * side, p.y, p.z) @ angles(math.radians(r.x), math.radians(r.y * side), math.radians(r.z * side))
        sf = None if shot.get("noSwingFrom") else swing_from(name)
        if sf:  # Viewmodel: ease from the rest into the #369 path (weapon = old hip * E * K * E^-1 * old hold) and back
            u = shot.get("u", 0)
            hand = lua_cframe(shot["swingHand"]) if shot.get("swingHand") else (sf[2] or hold)  # the grip on the handle mid-swing
            A = ELBOW.inverted() @ hip.inverted() @ sf[0] @ ELBOW
            C = ELBOW.inverted() @ sf[1] @ hand.inverted() @ ELBOW
            w = smooth(u / SWING_IN) * (1 - smooth((u - 1 + SWING_OUT) / SWING_OUT))
            pose = cf_lerp(Matrix.Identity(4), A @ pose @ C, w)
            hold = cf_lerp(hold, hand, w)
        one = shot.get("oneHand", False)
    G = hip @ ELBOW @ pose @ ELBOW.inverted()
    FLEX = Matrix.Rotation(math.radians(wf), 4, "X") @ Matrix.Rotation(math.radians(wy), 4, "Y")  # the wrist bend (MeleeMoves wf, wy)
    if shot.get("spinOut") and "Ring" in marks:  # the inspect's ring spin (Viewmodel: grip * SPIN * flex * hold)
        ring = (hold @ Vector((*marks["Ring"], 1))).to_3d()
        h = (hold.to_3x3() @ Vector((1, 0, 0))).normalized()
        b = shot["spinOut"]
        ax = h
        if shot.get("spinAxisCam"):  # (the pull-out: round the camera's vertical, Viewmodel MeleeMoves.spinAxis)
            ax = (hip.to_3x3().inverted() @ Vector(shot["spinAxisCam"])).normalized()
        SP = T(*(ring + h * 0.05 * b)) @ Matrix.Rotation(math.radians(shot.get("spin", 0)), 4, ax) @ T(*(-ring))
        FLEX = SP @ FLEX
    W = G @ FLEX @ hold @ Matrix.Rotation(math.radians(tw), 4, "Z")
    for o, p in wparts:
        o.matrix_world = P @ W @ p["m"]
        o.hide_render = False
    for other, (lst, _) in WEAPONS.items():
        if other != name:
            for o, _ in lst:
                o.hide_render = True
    # the straight left arm (SIMPLE weapons, not one-handed)
    straight = None
    if sp and sp.get("guard") is not None and not one:  # a camera-space guard fist (Viewmodel SIMPLE guard)
        point = sp["guard"].copy()
        slide = Vector((lkey.x, lkey.y, lkey.z)) if shot.get("move") else Vector()  # a move's keyed left slide (camera space)
        point = point + slide
        d = (point - ((sp["hold"] or ARM_HOLD) + slide)).normalized()
        x = Vector((0, 1, 0)).cross(d).normalized()
        y = d.cross(x)
        pos = point - d * FIST_AT
        straight = Matrix(((x.x, y.x, d.x, pos.x), (x.y, y.y, d.y, pos.y), (x.z, y.z, d.z, pos.z), (0, 0, 0, 1)))
    elif sp and not sp["away"] and not one and "LeftGrip" in marks:
        lshift = Vector(shot.get("lshift", (0, 0, 0)))  # grip space, on top of the rest (a move's left-hand key)
        if shot.get("move") and not shot.get("nolkey"):
            pass
        point = (G @ FLEX @ ((hold @ marks["LeftGrip"].to_4d()).to_3d() + sp["fist"] + lshift).to_4d()).to_3d()
        if shot.get("move") and not shot.get("nolkey"):
            point = point + lkey  # the move's keyed left-hand slide is in CAMERA space (Viewmodel)
        point = point + Vector(shot.get("lcam", (0, 0, 0)))  # a trial camera-space left slide (search tools)
        shoulder = sp["hold"] or ARM_HOLD
        if not shot.get("fixedShoulder"):  # Viewmodel carryShoulder: the shoulder rides with the right hand
            shoulder = (G @ (hip.inverted() @ shoulder.to_4d())).to_3d()
            shoulder.y = min(shoulder.y, shot.get("shoulderMaxY", -1.2))  # kept below the screen: the arm rises from the bottom
        if shot.get("move") and not shot.get("nolkey"):
            shoulder = shoulder + lkey  # the keyed left slide moves the whole arm, shoulder too (Viewmodel)
        d = (point - shoulder).normalized()
        x = Vector((0, 1, 0)).cross(d).normalized()
        y = d.cross(x)
        pos = point - d * FIST_AT
        straight = Matrix(((x.x, y.x, d.x, pos.x), (x.y, y.y, d.y, pos.y), (x.z, y.z, d.z, pos.z), (0, 0, 0, 1)))
    detailed = name in DETAILED or name == "Knife"  # the plain knife keeps the posed hand (Viewmodel wantsFist)
    frames = {"right": G, "straight": straight, "rhand": G if detailed else None, "rfist": None if detailed else G}
    for _w in R6_FORE:
        frames["r6" + _w] = None
    if name in R6_FORE:  # R6 arm: the block, no posed arm or hand
        frames.update({"right": None, "rhand": None, "rfist": None, "r6" + name: G})
        if name in R6_HANG:  # from the fist to the shoulder (Viewmodel R6_SHOULDER), +Z toward the shoulder
            sh = (hip.translation - hip.to_3x3() @ R6_FORE[name] * R6_HANG[name])
            fp = G.translation
            zz = (sh - fp).normalized()
            xx = Vector((0, 1, 0)).cross(zz).normalized()
            yy = zz.cross(xx)
            frames["r6" + name] = Matrix(((xx.x, yy.x, zz.x, fp.x), (xx.y, yy.y, zz.y, fp.y), (xx.z, yy.z, zz.z, fp.z), (0, 0, 0, 1)))
    hk = HAND_SCALE.get(name, 1.0) if detailed else 1.0  # Viewmodel HAND_SCALE: the detailed hand grown about the grip
    gp = GRIPS.get(shot.get("grip") or name, {}) if detailed else {}  # shot "grip": a variant (KarambitOpen)
    over = {}  # object name -> (grip-space matrix, half size): the closed grip's re-seated fingers
    for n, v in gp.items():
        M = Matrix.Identity(4)
        c = v["cf"]
        for i in range(3):
            M[i][3] = c[i]
            for j in range(3):
                M[i][j] = c[3 + i * 3 + j]
        over["R_" + n] = (M, Vector(v["size"]) / 2)
    if os.environ.get("GRIP_DEBUG"):
        print("GRIPDBG", name, detailed, sorted(over), sorted(o.name for o, k, r in ARM if k == "rhand"))
    for o, kind, rest in ARM:
        f = frames[kind]
        o.hide_render = f is None
        if f is not None:
            if kind == "rhand" and o.name in over:
                M, half = over[o.name]
                o.matrix_world = P @ f @ M @ Matrix.Diagonal((half.x / o["half"][0], half.y / o["half"][1], half.z / o["half"][2], 1))
            elif kind == "rhand" and hk != 1.0:
                r2 = rest.copy()
                r2.translation = rest.translation * hk
                o.matrix_world = P @ f @ r2 @ Matrix.Scale(hk, 4)
            else:
                o.matrix_world = P @ f @ rest
    if os.environ.get("GRIP_DEBUG"):
        for o, k, rest in ARM:
            if k in ("rhand", "right") and not o.hide_render:
                v = world_to_camera_view(sc, cam, o.matrix_world.translation)
                print("PART", shot["label"], o.name, round(v.x, 3), round(1 - v.y, 3), [round(c, 3) for c in o.dimensions])
    # contacts: every arm box vs every weapon box (and left vs right), deeper than 0.005
    boxes_w = [(W @ p["m"], Vector(o["half"]), p["name"]) for o, p in wparts]
    boxes_a = [(frames[k] @ (over[o.name][0] if k == "rhand" and o.name in over else rest),
                over[o.name][1] if k == "rhand" and o.name in over else Vector(o["half"]), o.name, k)
               for o, k, rest in ARM if frames[k] is not None]
    hits, wraps = [], []
    for ma, ha, na, ka in boxes_a:
        for mb, hb, nb in boxes_w:
            if (ma.translation - mb.translation).length > 1.5 + max(hb) * 2:
                continue
            dpt = sat(ma, ha, mb, hb)
            if dpt > 0.005:
                # the fist closed round the handle is the hold, not a clip: a fist block vs a weapon part centred within
                # 0.22 of the fist's centre (a handle segment through it). Everything else (cuffs, sleeves, the fist vs
                # a head / guard / body) is a contact to fix.
                wrap = False
                if na[2:] in DETAIL_HAND and na.startswith("R_"):
                    wrap = True  # the detailed fingers closed round the handle: the hold itself
                elif na in ("R_FistBlock", "R_Knuckles", "L_Fist"):  # the part runs THROUGH the fist (a handle / haft)
                    q = mb.inverted() @ ma.translation
                    ax = sorted(range(3), key=lambda k: hb[k])
                    wrap = all(abs(q[k]) < hb[k] + 0.07 for k in ax[:2]) and abs(q[ax[2]]) < hb[ax[2]] + 0.02
                mid = screen((ma.translation + mb.translation) / 2)  # on screen? (contacts below the edge can't be seen)
                seen = 0 <= mid[0] <= 1 and 0 <= mid[1] <= 1 and mid[2] > 0.1
                (wraps if wrap else hits).append([round(dpt, 3), na, nb] + ([] if seen else ["offscreen"]))
        if ka == "straight":
            for mb, hb, nb, kb in boxes_a:
                if kb in ("right", "rfist", "rhand"):
                    dpt = sat(ma, ha, mb, hb)
                    if dpt > 0.005:
                        hits.append([round(dpt, 3), na, nb])
    hits.sort(reverse=True)
    # screen: grip, the far end of the weapon (head / tip / bar), the left fist; crosshair + arm cover (16:9 ray grid)
    far = max(boxes_w, key=lambda b: (G.inverted() @ b[0].translation).length)
    t = math.tan(math.radians(75) / 2)
    every = [(m.inverted(), h, "w") for m, h, _ in boxes_w] + [(m.inverted(), h, "a") for m, h, _, _ in boxes_a]
    cover = {"w": 0, "a": 0}
    centre = []
    for i in range(32):
        for j in range(18):
            d = Vector((((i + 0.5) / 32 * 2 - 1) * t * 16 / 9, (1 - (j + 0.5) / 18 * 2) * t, -1))
            for inv, h, k in every:
                if ray_box(inv, h, d):
                    cover[k] += 1
                    if 14 <= i < 18 and 7 <= j < 11:
                        centre.append(k)
                    break
    tr = {"label": shot["label"], "grip": screen(G.translation), "far": screen(far[0].translation), "farPart": far[2],
          "cover": {k: round(v / 576 * 100, 1) for k, v in cover.items()}, "crosshair": sorted(set(centre)),
          # the front points OUT into the world (user 2026-11-28): grip->tip (weapon -Z) and the edge normal (weapon -Y)
          # dotted with the camera's look (-Z); the gate wants tip > 0.5 at rest + swing start/end, edge > 0
          "tipDot": round(-(W.to_3x3() @ Vector((0, 0, -1))).z, 3), "edgeDot": round(-(W.to_3x3() @ Vector((0, -1, 0))).z, 3),
          "lm": lm2d(G @ FLEX, hold, tw, name),  # 2D landmarks (review E18): grip / tip screen fractions, angle, length
          "lfTouch": max([h[0] for h in hits + wraps if h[1] == "L_Fist"] or [0]),  # the left fist still on the haft?
          "contacts": hits[:40], "wraps": len(wraps), "wrapMax": max([w[0] for w in wraps] or [0])}
    for mk in ("Tip", "EdgeMid", "Pick"):  # the edge / blade spots (contact should put the edge on the crosshair)
        if mk in marks:
            tr[mk] = screen((W @ marks[mk].to_4d()).to_3d())
    if straight is not None:
        tr["leftFist"] = screen((straight @ Vector((0, 0, FIST_AT, 1))).to_3d())
    trace.append(tr)
    if not shot.get("norender"):  # searches only want the trace
        sc.render.filepath = os.path.join(out, shot["label"] + ".png")
        bpy.ops.render.render(write_still=True)
json.dump(trace, open(os.path.join(out, "trace.json"), "w"), indent=1)
print("MELEE done", len(shots), "->", out)
