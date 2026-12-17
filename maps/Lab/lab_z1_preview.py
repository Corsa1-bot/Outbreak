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
for p in ((-6.4, -37.4, 135.6), (6.4, -34.8, 152.4), (-14.4, -34.8, 158.5), (6.0, -35.9, 138.5), (-6.0, -35.9, 149.5)): lamp(p, 1600, RED, .4)
lamp((0, -32.8, 134.6), 3500, RED, .4)
for x in (-9, 9):
    for z in (172, 187): lamp((x, -60, z), 900, (.55, .9, .95), 2)
fill = [lamp((0, -36, 131), 3000, (.85, .9, 1), 6), lamp((0, -39, 144), 2500, (.85, .9, 1), 5), lamp((0, -36, 158), 3500, (.85, .9, 1), 6)]
SH = {'in': ((-1.5, -40.6, 119.0), (1.0, -41.5, 150), 19), 'red': ((-1.5, -40.6, 119.0), (1.0, -41.5, 150), 19),
      'bay': ((11, -40, 128.5), (-12, -41, 134), 17), 'bay2': ((-11, -40, 129), (12, -40, 134), 17), 'door': ((-2, -40.5, 129.5), (1, -41, 137), 18),
      'lock': ((-2.5, -40.5, 139), (1.5, -41, 152), 17), 'up': ((-.5, -45.2, 140.5), (.5, -35, 144), 16), 'back': ((-3, -40, 162.5), (0, -40, 150), 17),
      'redlock': ((-2.5, -40.5, 139), (1.5, -41, 152), 17), 'win': ((-2, -40.5, 156), (0, -46, 178), 18), 'over': ((12, -33.5, 162.5), (-6, -44, 154), 15)}
for n in shots:
    for L in fill: L.hide_render = n.startswith('red')
    loc, tgt, lens = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = lens; cam.data.clip_start = .1
    cam.location = r2b(loc); q = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y'); cam.rotation_euler = q.to_euler()
    if n.startswith('red'): t = lamp(loc, 3000, (1, .95, .85), .1, 'SPOT', q.to_euler())
    sc.render.filepath = os.path.join(OUT, 'LabZ1_%s.png' % n); bpy.ops.render.render(write_still=True)
