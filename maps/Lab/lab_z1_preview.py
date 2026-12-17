# Vault Antechamber preview: blender -b --factory-startup --python lab_z1_preview.py -- <shot> ... -> previews/LabZ1_<shot>.png
# shots: in (the walk-in from the bore), red (same, emergency light only + torch), back (to the bore), win (the window), drop (under the vent)
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
import lab_z1 as D
from pro_lib import r2b
OUT = os.path.join(HERE, 'previews'); os.makedirs(OUT, exist_ok=True); sc = bpy.context.scene
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = .02
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = 1280, 720; sc.view_settings.view_transform = 'AgX'
T = 0
for fn, _ in D.JOBS_Z1: Q = fn(); T += Q.tris; print('Z1', Q.name, Q.tris); D.G.to_kit(Q, sc.collection)
print('TOTAL', T)
shots = sys.argv[sys.argv.index('--') + 1:]


def lamp(p, e, col, r=.5, kind='POINT', rot=None):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', kind)); L.data.energy = e; L.data.color = col; L.data.shadow_soft_size = r; L.location = r2b(p); sc.collection.objects.link(L)
    if rot: L.rotation_euler = rot; L.data.spot_size = .9; L.data.spot_blend = .6
    return L


RED = (1, .12, .08)
for x, z in ((14, 131), (14, 151), (-14, 131), (-14, 141)): lamp((x, -36.4, z), 2500, RED, .4)
lamp((0, -25.5, 128.6), 4000, RED, .4); lamp((-14, -33.5, 150), 400, RED, .3)
for x in (-9, 9):
    for z in (168, 183): lamp((x, -60, z), 900, (.55, .9, .95), 2)
fill = [lamp((0, -36, 140), 5000, (.85, .9, 1), 8), lamp((0, -36, 128), 2500, (.85, .9, 1), 6)]
SH = {'in': ((-1.5, -40.6, 119.0), (1.0, -41.5, 150), 19), 'back': ((2, -40, 153), (0, -38, 122), 18), 'win': ((-3, -40.5, 140), (0, -44, 175), 18),
      'drop': ((3, -41, 134), (.5, -31, 138.5), 18), 'over': ((12, -25, 129.5), (-4, -44, 148), 14), 'red': ((-1.5, -40.6, 119.0), (1.0, -41.5, 150), 19)}
for n in shots:
    for L in fill: L.hide_render = n == 'red'
    loc, tgt, lens = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = lens; cam.data.clip_start = .1
    cam.location = r2b(loc); q = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y'); cam.rotation_euler = q.to_euler()
    if n == 'red': t = lamp(loc, 3000, (1, .95, .85), .1, 'SPOT', q.to_euler())
    sc.render.filepath = os.path.join(OUT, 'LabZ1_%s.png' % n); bpy.ops.render.render(write_still=True)
