# Zone preview renders (moonlit, before power):
#   blender -b --factory-startup --python bw_preview.py -- <zone module> <shot> [<shot> ...]   -> studio/<Zone>_<shot>.png
# The zone module gives build() (items), LIGHTS [(kind, Vector)], SHOTS {name: (eye, target[, lens])}, optional MOON.
import sys, os, math, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from bw_kit import *
from pro_lib import clean, r2b
A = sys.argv[sys.argv.index('--') + 1:]
Z = importlib.import_module(A[0]); SH = A[1:]
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)
LCOL = {'amber': ((1, .68, .38), 900), 'tube': ((.85, 1, .92), 700), 'bulk': ((1, .93, .7), 700), 'bare': ((1, .8, .5), 600),
        'pendant': ((1, .82, .6), 700), 'moon': ((.6, .7, 1), 500), 'vault': ((.5, .85, 1), 900), 'surgical': ((.95, .97, 1), 2500)}

clean(); G.MATS.clear()
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
try: sc.view_settings.look = 'AgX - Punchy'
except Exception: pass
w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']
bg.inputs[0].default_value = (.06, .075, .11, 1); bg.inputs[1].default_value = 3.0
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
for it in Z.build(): G.to_kit(it.P, sc.collection)
for m in bpy.data.materials: m.use_backface_culling = True      # Roblox draws one side: show what the game will
for (src, tgt, e, ang) in getattr(Z, 'MOON', []):           # moon through a window: a shadowed spot from outside
    M = bpy.data.objects.new('Moon', bpy.data.lights.new('Moon', 'SPOT')); M.data.energy = e; M.data.color = (.6, .7, 1)
    M.data.spot_size = math.radians(ang); M.data.spot_blend = .5; M.data.shadow_soft_size = 1.2
    M.location = r2b(src); d = r2b(tgt) - r2b(src); M.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(M)
for kind, p in Z.LIGHTS:
    col, e = LCOL.get(kind, ((1, .8, .6), 700))
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = col
    L.data.shadow_soft_size = .3; L.location = r2b((p[0], p[1], p[2])); sc.collection.objects.link(L)
tag = A[0].replace('bw_', '').upper()
for s in SH:
    v = Z.SHOTS[s]; eye, tgt = v[0], v[1]; lens = v[2] if len(v) > 2 else 22
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = lens; cam.location = r2b(eye); d = r2b(tgt) - r2b(eye); cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, '%s_%s.png' % (tag, s)); bpy.ops.render.render(write_still=True); print('SHOT', sc.render.filepath)
