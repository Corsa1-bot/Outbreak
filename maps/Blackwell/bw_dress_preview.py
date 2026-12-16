# Preview of the dressing over the built map: blender -b <bw_map.blend> --python bw_dress_preview.py -- <shot> ... -> previews/Dress_<shot>.png
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
import bw_dress as D
from pro_lib import r2b
OUT = os.path.join(HERE, 'previews'); os.makedirs(OUT, exist_ok=True); sc = bpy.context.scene
for o in [o for o in sc.objects if o.type == 'LIGHT']: bpy.data.objects.remove(o)
for w in bpy.data.worlds:
    if w.node_tree and 'Background' in w.node_tree.nodes: w.node_tree.nodes['Background'].inputs[1].default_value = .35
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1000, 600, 100; sc.view_settings.view_transform = 'AgX'
for o in [o for o in sc.objects if o.name.startswith(('CageBay', 'GrandDescent_oak', 'GrandDescent_iron', 'GrandDescent_brass', 'IronBed_s8'))]: bpy.data.objects.remove(o)      # what BlackwellDress takes out
T = 0; jobs = list(D.JOBS) + list(D.JOBS2) + list(D.JOBS3)
if os.path.exists(os.path.join(HERE, 'bw_facade.py')):
    import bw_facade; jobs += bw_facade.JOBS
for fn, _ in jobs: Q = fn(); T += Q.tris; print('DRESS', Q.name, Q.tris); D.G.to_kit(Q, sc.collection)
print('TOTAL', T)
for r, bs in D.BOXES.items(): print('BOX', r, ' '.join('%s[%.1f..%.1f|%.1f..%.1f h%.1f]' % (b[0], b[1], b[2], b[4], b[5], b[3]) for b in bs))
SH = {'scrub': ((-39, 6, 74.5), (-58, 6, 99)), 'scrub2': ((-59, 6, 97), (-40, 7, 76)), 'suite': ((-66, 7, 53), (-100, 11, 98)), 'suite2': ((-70, 7, 95), (-98, 8, 50)), 'theatre': ((-31, 6, 52), (30, 9, 80)), 'theatre2': ((-32, 21.5, 52), (34, 20, 90)), 'theatre3': ((30, 6, 96), (-33, 6, 60)),
      'chapel': ((154, 6, 26), (150, 13, -34)), 'chapel2': ((160, 6, -30), (143, 10, 24)), 'loggia': ((42, 6, -32), (100, 7, -11)), 'loggia2': ((136, 6, -14), (60, 8, -30)), 'rec': ((42, 6, -2), (138, 6, 34)), 'rec2': ((134, 6, 30), (60, 6, -9)), 'ward': ((-40, 6, 10), (-100, 7, 0)), 'cell': ((-102, 6, -6), (-96, 4, -20)),
      'laundry': ((52, 6, 51), (62, 8, 83)), 'work': ((-58, 6, -8), (-38, 7, -30)), 'work2': ((-57, 6, -29), (-38, 7, -7)), 'records': ((-39, 6, 69), (-60, 12, 52)), 'rear': ((30, 6, 42), (-40, 7, 42)), 'hall': ((10, 8, -10), (-34, 9, 20)),
      'bath': ((-82.6, 7, 86), (-82.2, 4.5, 98)), 'bath2': ((-72, 8, 87), (-79, 3.5, 96)), 'bath3': ((-88.6, 6.5, 89), (-85.4, 4, 98.6)), 'cage': ((-76, 6.5, 20), (-84, 4.5, 34)), 'cage2': ((-95, 6, 24), (-96.5, 4, 35)), 'pad': ((-86, 6, -6), (-88, 4.5, -30)),
      'gen': ((69, -10, 93), (40, -13, 58)), 'gen2': ((39, -10, 92), (62, -13, 52)), 'gen3': ((58, -11, 72), (38, -13, 78)), 'gen4': ((56, -11, 80), (64, -13, 95)), 'gen5': ((52, -11, 58), (44, -13, 49)), 'stairs': ((79, 6, 50), (79, -12, 84)),
      'm1': ((33, -9, 97), (-20, -14, 64)), 'm2': ((-14, -10, 53), (12, -13, 90)), 'm3': ((22, -11, 66), (26, -13, 49)), 'm4': ((20, -11, 78), (35, -13, 76)), 'm5': ((-13, -11, 84), (-12, -13, 99)), 'm6': ((-14, -10, 92), (4, -14, 72)), 'm7': ((20, -11, 70), (12, -14, 80)), 'm8': ((2, -11, 70), (-18, -12, 49)),
      'fac': ((60, 12, -88), (92, 13, -36)), 'fac2': ((120, 6, -70), (80, 14, -36)), 'fac3': ((50, 6, -52), (100, 16, -38))}


def light(p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .95, .86); L.data.shadow_soft_size = .8; L.location = r2b(p); sc.collection.objects.link(L); return L


for n in sys.argv[sys.argv.index('--') + 1:]:
    loc, tgt = SH[n]; out = 'fac' in n
    ls = [light(tuple(loc[i] + (tgt[i] - loc[i]) * k + (3.0 if i == 1 else 0) for i in range(3)), 9000 if out else 2500) for k in (.12, .45, .8)]
    if out: s = bpy.data.objects.new('S', bpy.data.lights.new('S', 'SUN')); s.data.energy = 2.5; s.rotation_euler = (.9, .3, 2.6); sc.collection.objects.link(s); ls.append(s)
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 18
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, 'Dress_%s.png' % n); bpy.ops.render.render(write_still=True)
    for l in ls: bpy.data.objects.remove(l)
