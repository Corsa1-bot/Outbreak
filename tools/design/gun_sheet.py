"""Contact renders of gun kits: blender -b --factory-startup --python gun_sheet.py -- <kit.luau> <out dir> <Gun> [<Gun> ...]
Per gun: <Gun>_L.png (left side), <Gun>_Q.png (rear-left quarter, about what the player sees), <Gun>_F.png (front-left quarter)."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Quaternion, Matrix
import gunkit
args = sys.argv[sys.argv.index("--") + 1:]
kit, out, names = args[0], args[1], args[2:]
guns = gunkit.load(kit)
VIEWS = os.environ.get("VIEWS", "LQF")
TINT = {"7b7e81": (66, 68, 72), "6c7862": (86, 100, 92), "485241": (58, 70, 64), "69665a": (82, 80, 74)}
METAL = {"Steel", "SteelDark", "Brass", "SteelWorn"}


def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)


for name in names:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    mats = {}
    lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
    K = lambda v: Vector((-v[0], v[2], v[1]))
    R = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
    for g in guns[name]:
        for p in g.get("parts", []):
            s = p["size"]; c = p["cf"]
            if p["shape"] == "Block":
                bpy.ops.mesh.primitive_cube_add(size=1)
            elif p["shape"] == "Cylinder":
                bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=24, rotation=(0, math.pi / 2, 0)); bpy.ops.object.transform_apply(rotation=True)
            else:
                bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=20, ring_count=12)
            o = bpy.context.object
            q = Quaternion((c[6], c[3], c[4], c[5])).normalized().to_matrix()
            for v in o.data.vertices:
                w = q @ Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) + Vector(c[:3])
                v.co = K(w)
                for k in range(3):
                    lo[k] = min(lo[k], v.co[k]); hi[k] = max(hi[k], v.co[k])
            if p["shape"] == "Block":
                b = o.modifiers.new("b", "BEVEL"); b.width = min(.004, min(s) * .2)
            else:
                for f in o.data.polygons: f.use_smooth = len(f.vertices) == 4
            key = (p["color"], p["slot"], p["glow"])
            if key not in mats:
                m = bpy.data.materials.new("m"); m.use_nodes = True; bs = m.node_tree.nodes["Principled BSDF"]
                col = TINT.get(p["color"]) or tuple(int(p["color"][i:i + 2], 16) for i in (0, 2, 4))
                bs.inputs["Base Color"].default_value = (*lin(col), 1)
                bs.inputs["Roughness"].default_value = .42 if p["slot"] in METAL else .65
                bs.inputs["Metallic"].default_value = .55 if p["slot"] in METAL else 0
                if p["glow"]:
                    bs.inputs["Emission Color"].default_value = (*lin(col), 1); bs.inputs["Emission Strength"].default_value = 2.5
                if p["slot"] in ("Glass", "Visor"): bs.inputs["Alpha"].default_value = .25
                mats[key] = m
            o.data.materials.append(mats[key])
    mid = (lo + hi) / 2; span = (hi - lo).length
    def lamp(off, e):
        d = bpy.data.lights.new("l", "AREA"); d.energy = e; d.size = span
        o = bpy.data.objects.new("l", d); o.location = mid + Vector(off) * span; o.rotation_euler = (mid - o.location).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
    e = 40 * span * span
    lamp((1.2, -.3, 1.2), e); lamp((.8, 1, .4), e * .6); lamp((-1, -1, .8), e * .5); lamp((1, .2, -1), e * .25)
    w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.16, .17, .19, 1); sc.world = w
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 1000, 520
    for v in VIEWS:
        d = {"L": (1, 0, .05), "Q": (.75, .95, .55), "F": (.8, -.75, .3), "R": (-1, 0, .05), "B": (.05, 1, .14)}[v]
        cam.type = "ORTHO" if v in "LR" else "PERSP"; cam.ortho_scale = float(os.environ["ORTHO"]) if os.environ.get("ORTHO") else max((hi - lo).y * 1.08, (hi - lo).z * 2.05); cam.lens = 60  # ORTHO: a fixed scale for size lineups
        co.location = mid + Vector(d).normalized() * span * 1.75
        co.rotation_euler = (mid - co.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(out, "%s_%s.png" % (name, v)); bpy.ops.render.render(write_still=True)
    print("SHEET", name, sum(len(g.get("parts", [])) for g in guns[name]), [round(x, 3) for x in lo], [round(x, 3) for x in hi])
