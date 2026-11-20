# Icons for the newest tools, rendered the same way as the rest of the pack's (ortho, Standard view, pale sky).
# Run: blender --background --factory-startup --python render_tool_icons.py   -> BergExport\ToolIcons\raw\*.png
# Then: python -I ..\Icons\finish_icons.py ..\BergExport\ToolIcons  -> final\*.png
import math
import os

import bpy
from mathutils import Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
# (2026-11-18) the weapons pack; earlier runs: MODELS BergExport\Models, VIEWS HeatGun / IceVacuum (118, 16, 28)
MODELS = os.path.join(HERE, "..", "BergPack5", "BergBreakers_Roblox", "Models", "Tools")
RAW = os.path.join(HERE, "..", "BergExport", "ToolIcons", "raw")
FORWARD, UPRIGHT = (118, 16, 28), (28, 14, -42)  # tools held pointing forward / long tools held upright, laid diagonal
VIEWS = {"KnuckleDusters": FORWARD, "Flamethrower": FORWARD, "Crowbar": UPRIGHT, "Sledgehammer": UPRIGHT}


def sun(s, name, energy, rot):
    d = bpy.data.lights.new(name, "SUN")
    d.energy, d.angle = energy, math.radians(8)
    o = bpy.data.objects.new(name, d)
    o.rotation_euler = [math.radians(a) for a in rot]
    s.collection.objects.link(o)


os.makedirs(RAW, exist_ok=True)
s = bpy.context.scene
for o in list(s.collection.all_objects):
    bpy.data.objects.remove(o, do_unlink=True)
s.render.engine = "CYCLES"
s.cycles.device, s.cycles.samples, s.cycles.use_denoising = "CPU", 64, False
s.render.threads_mode, s.render.threads = "FIXED", 4
s.render.resolution_x = s.render.resolution_y = 768
s.render.film_transparent = True
s.render.image_settings.file_format, s.render.image_settings.color_mode = "PNG", "RGBA"
s.view_settings.view_transform, s.view_settings.look = "Standard", "None"
w = bpy.data.worlds.new("IconWorld")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
s.world = w
sun(s, "Key", 2.6, (50, -25, 20))
sun(s, "Fill", 0.8, (70, 40, -60))
for name, view in VIEWS.items():
    before = set(s.collection.all_objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"))
    new = [o for o in s.collection.all_objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    yaw, pitch, roll = (math.radians(a) for a in view)
    mid = sum(pts, Vector()) / len(pts)
    back = Vector((math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
    q = (-back).to_track_quat("-Z", "Y") @ Quaternion((0, 0, 1), roll)
    loc = [q.inverted() @ (p - mid) for p in pts]
    x0, x1 = min(p.x for p in loc), max(p.x for p in loc)
    y0, y1 = min(p.y for p in loc), max(p.y for p in loc)
    cd = bpy.data.cameras.new("IconCam")
    cd.type, cd.ortho_scale, cd.clip_end = "ORTHO", max(x1 - x0, y1 - y0) * 1.06, 200
    cam = bpy.data.objects.new("IconCam", cd)
    cam.rotation_mode, cam.rotation_quaternion = "QUATERNION", q
    cam.location = mid + q @ Vector(((x0 + x1) / 2, (y0 + y1) / 2, 0)) + back * 40
    s.collection.objects.link(cam)
    s.camera = cam
    s.render.filepath = os.path.join(RAW, name + ".png")
    bpy.ops.render.render(write_still=True)
    for o in new + [cam]:
        bpy.data.objects.remove(o, do_unlink=True)
print("rendered", sorted(os.listdir(RAW)))
