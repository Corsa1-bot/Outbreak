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
import lab_z1 as Z
F, DH, DW = Z.F, Z.DH, Z.DW
for p in ((-DW - 2.4, F + DH - .6, Z.ZA0 - 1.0), (DW + 3.0, F + DH - 1.0, Z.ZW1 + 1.0), (Z.XR + 1.0, F + Z.D2H + 1.6, sum(Z.DOOR2) / 2), (Z.AW - .6, Z.AC - .9, Z.ZA1 + .9), (-Z.AW + .6, Z.AC - .9, Z.ZW0 - .9)): lamp(p, 2600, RED, .4)
lamp((0, F + DH + 4.6, Z.ZA0 - 1.2), 5000, RED, .4)
for x in (-10, 10):
    for z in (Z.ZE + 12, Z.ZE + 30): lamp((x, -56, z), 1400, (.55, .9, .95), 2)
fill = [lamp((0, -30, 140), 9000, (.85, .9, 1), 8), lamp((0, -36, 166), 6000, (.85, .9, 1), 6), lamp((0, -34, 191), 7000, (.85, .9, 1), 8)]
SH = {'in': ((-1.5, -40.6, 119.0), (1.0, -40.0, 160), 18), 'red': ((-1.5, -40.6, 119.0), (1.0, -40.0, 160), 18),
      'bay': ((16, -40.5, 131), (-14, -34, 146), 16), 'bay2': ((-16, -40.5, 131), (14, -34, 146), 16), 'door': ((-3, -40.5, 136), (1, -38, 153), 17),
      'wall': ((10, -40.5, 145), (-24, -36, 140), 20), 'cat': ((-20.5, -28.6, 131), (-20, -30, 150), 16),
      'lock': ((-3.5, -40.5, 156), (2, -38, 178), 16), 'up': ((-.5, -45.2, 160), (.5, -28, 166), 14), 'back': ((-3, -40.5, 199), (0, -38, 178), 16),
      'redlock': ((-3.5, -40.5, 156), (2, -38, 178), 16), 'win': ((-3, -40.5, 184), (0, -46, 215), 17), 'over': ((18, -30.5, 184), (-8, -44, 192), 15)}
for n in shots:
    for L in fill: L.hide_render = n.startswith('red')
    loc, tgt, lens = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = lens; cam.data.clip_start = .1
    cam.location = r2b(loc); q = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y'); cam.rotation_euler = q.to_euler()
    if n.startswith('red'): t = lamp(loc, 3000, (1, .95, .85), .1, 'SPOT', q.to_euler())
    sc.render.filepath = os.path.join(OUT, 'LabZ1_%s.png' % n); bpy.ops.render.render(write_still=True)
