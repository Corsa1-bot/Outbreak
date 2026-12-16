# Preview of the laundromat, the motel fronts and the wreckage: blender -b --factory-startup --python yard_preview.py -- <shot> ... -> studio/Yard_<shot>.png
import sys, os, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
A = sys.argv[sys.argv.index('--') + 1:]
from ls_bunker_dress import G, S, Prop, at, box
from pro_lib import clean, r2b
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)
clean(); G.MATS.clear(); sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.6, .7, .75, 1); bg.inputs[1].default_value = .5
sc.render.resolution_x, sc.render.resolution_y = 1100, 620
P = Prop('Shell'); TL = S('teal', base=.4, up=0, jit=0); WL = S('cream', base=.5, up=0, jit=0); FL = S('concrete', base=.35, up=0, jit=0); DK = S('rubber', base=.2, up=0, jit=0)
def B(x0, x1, y0, y1, z0, z1, sh): P.add(at(box((x1 - x0, y1 - y0, z1 - z0), 0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), sh)
B(-70, 160, -.2, 0, -60, 80, FL)
for x0, x1, y0, y1, z0, z1 in ((84, 106, 0, 10, -40, -39.5), (105.5, 106, 0, 10, -40, -16), (84, 84.5, 0, 10, -40, -34), (84, 84.5, 0, 10, -26, -16), (84, 91, 0, 10, -16.5, -16.02), (99, 100.6, 0, 10, -16.5, -16.02), (104.6, 106, 0, 10, -16.5, -16.02), (100.6, 104.6, 0, 3, -16.5, -16.02), (91, 106, 9, 10, -16.5, -16.02)): B(x0, x1, y0, y1, z0, z1, TL)
B(84, 106, 9.9, 10, -40, -16, WL); B(84, 140, 10, 19.9, -17, -16, WL); B(106, 140, 0, 10, -17, -16, WL); B(140, 141, 0, 19.9, -16, 44, WL); B(84, 140, 9.5, 10, -16, -11, FL); B(135, 140, 9.5, 10, -16, 44, FL)
for x in (88.9, 91.5, 94.1, 96.7): B(x, x + 2.2, 0, 4.3, -30.2, -27.6, WL)
B(93.9, 96.1, 0, 4.3, -38.8, -36.1, WL); B(102.8, 105.4, 0, 7.2, -37.4, -29, WL); B(84.4, 86.6, 0, 6, -21, -19, DK)
for x in (112, 124): [B(x - 5, x + 5, y, y + 7, -16, -15.6, DK) for y in (0, 10)]
for z in (-4, 8, 20, 32): [B(139.6, 140, y, y + 7, z - 5, z + 5, DK) for y in (0, 10)]
G.to_kit(P, sc.collection)
for m in ('laundry', 'motel', 'ruin'):
    for fn, a, _ in importlib.import_module('ls_%s_dress' % m).JOBS: Q = fn(*a); print('DRESS', Q.name, Q.tris); G.to_kit(Q, sc.collection)
def light(p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .95, .85); L.data.shadow_soft_size = .6; L.location = r2b(p); sc.collection.objects.link(L)
for p, e in (((90, 8.6, -25), 420), ((100, 8.6, -25), 420), ((95, 8.6, -34), 420), ((112, 14, 4), 4000), ((122, 14, 26), 4000), ((115, 6, -6), 900), ((132, 6, 10), 900)): light(p, e)
SH = {'lin': ((103.5, 6, -18), (88, 4, -36)), 'lout': ((89, 6, -33.5), (103, 4, -18)), 'north': ((112, 6, 12), (112, 8, -16)), 'east': ((116, 6, 14), (140, 8, 8)), 'under': ((110, 5, -8), (96, 7, -16)), 'heap': ((110, 4.5, -8), (104.5, 0, -15))}
for n in (A or SH):
    loc, tgt = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 19
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, 'Yard_%s.png' % n); bpy.ops.render.render(write_still=True)
