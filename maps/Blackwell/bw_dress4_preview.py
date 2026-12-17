# Sub-Level B preview: blender -b <bw_map.blend> --python bw_dress4_preview.py -- <shot> ... -> previews/Subb_<shot>.png
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
import bw_dress4 as D
from pro_lib import r2b
OUT = os.path.join(HERE, 'previews'); os.makedirs(OUT, exist_ok=True); sc = bpy.context.scene
for o in [o for o in sc.objects if o.type == 'LIGHT']: bpy.data.objects.remove(o)
for w in bpy.data.worlds:
    if w.node_tree and 'Background' in w.node_tree.nodes: w.node_tree.nodes['Background'].inputs[1].default_value = .12
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1280, 720, 100; sc.view_settings.view_transform = 'AgX'
GONE = ('SubBStair', 'Shell_subb_plaster', 'Rubble_s30', 'Rubble_s31', 'Rubble_s32', 'PipeRun60_s20', 'PipeRun60_s21')     # what the kit takes the place of
for o in [o for o in sc.objects if o.name.startswith(GONE)]: bpy.data.objects.remove(o)
print('LEFT', [o.name for o in sc.objects if 'ubb' in o.name or 'SubB' in o.name or 'Vault' in o.name][:30]); T = 0
for fn, _ in D.JOBS4: Q = fn(); T += Q.tris; print('DRESS', Q.name, Q.tris); D.G.to_kit(Q, sc.collection)
print('TOTAL', T)
for r, bs in D.BOXES.items(): print('BOX', r, ' '.join('%s[%.1f..%.1f|%.1f..%.1f top %.1f]' % (b[0], b[1], b[2], b[4], b[5], b[3]) for b in bs))
m = bpy.data.materials.new('Glow'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (.35, .9, .8, 1); b.inputs['Emission Strength'].default_value = 5
for o in [o for o in sc.objects if o.name.startswith('BwDressSubbGlow')]: o.data.materials.clear(); o.data.materials.append(m)


def lamp(p, e, col=(1, .78, .5), r=.5):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = col; L.data.shadow_soft_size = r; L.location = r2b(p); sc.collection.objects.link(L)


for x in (5, 21):
    for z in (69, 101): lamp((x, -23.6, z), 2600)
for s in (-1, 1): lamp((s * 17.8, -33, 114.5), 900, (1, .55, .2)); lamp((s * 11, -44, 114), 700, (.5, .95, .85))
lamp((-24, -15, 60), 1800, (.8, .9, 1)); lamp((-24, -26, 100), 1200, (.7, .8, 1)); lamp((0, -30, 85), 2500, (.75, .85, 1), 3); lamp((-34, -32, 80), 900, (.75, .85, 1)); lamp((-6, -8, 90), 2200, (1, .95, .9)); lamp((-8, -31, 104), 2600, (.8, .88, 1), 3); lamp((30, -30, 110), 1800, (.9, .85, .7), 2); lamp((20, -32, 62), 1500, (.8, .85, 1), 2)
SH = {'vault': ((0, -41, 74), (0, -35, 120), 18), 'vault2': ((-7, -41, 92), (3, -34, 120), 16), 'left': ((8, -41, 98), (-34, -38, 119), 18), 'right': ((4, -41, 98), (36, -37, 116), 18), 'stair': ((4, -40, 104), (-24, -36, 76), 18), 'side': ((2, -40, 62), (-20, -35, 84), 18),
      'down': ((-24, -13, 54), (-24, -44, 100), 18), 'up': ((-24, -40, 105), (-24, -24, 66), 18), 'east': ((-8, -40, 70), (38, -36, 92), 16), 'south': ((6, -40, 96), (12, -36, 50), 16), 'fall': ((20, -40, 68), (32, -43, 53), 22), 'roof': ((20, -42, 62), (6, -20, 92), 16),
      'morgue': ((-6, -10, 60), (-22, -15, 82), 18), 'bite': ((-9, -38, 86), (-18, -35, 81), 24), 'hero': ((-2.5, -40.5, 80), (1.5, -35.5, 120), 19), 'stair2': ((-15.5, -38.5, 112), (-23.5, -35, 80), 17), 'west': ((-35, -40, 112), (-34, -36, 64), 16)}
for n in sys.argv[sys.argv.index('--') + 1:]:
    loc, tgt, lens = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = lens; cam.data.clip_start = .1
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, 'Subb_%s.png' % n); bpy.ops.render.render(write_still=True)
