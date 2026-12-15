# Interior preview of the spawn shop's fit-out: blender -b --factory-startup --python spawn_preview.py -- <shot> ... -> studio/Spawn_<shot>.png
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import ls_spawn_dress as D
from ls_bunker_dress import G, S, Prop, at, box
from pro_lib import clean, r2b
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)
clean(); G.MATS.clear(); sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.6, .7, .7, 1); bg.inputs[1].default_value = .35
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
P = Prop('Shell'); WL = S('teal', base=.75, up=.05, jit=0)
def B(x0, x1, y0, y1, z0, z1, sh): P.add(at(box((x1 - x0, y1 - y0, z1 - z0), 0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), sh)
for x0, x1, y0, y1 in ((-25, -19, 0, 11), (-19, -13, 0, 3), (-13, -10.5, 0, 11), (-10.5, -5.5, 0, 2.5), (-5.5, -4, 0, 11), (4, 5.5, 0, 11), (5.5, 10.5, 0, 2.5), (10.5, 13, 0, 11), (13, 19, 0, 3), (19, 25, 0, 11), (-25, 25, 9, 11)): B(x0, x1, y0, y1, 7.5, 8.5, WL)
for x0, x1, y0, y1 in ((-25, 13, 0, 11), (21, 25, 0, 11), (13, 21, 9, 11)): B(x0, x1, y0, y1, 47.5, 48.5, WL)
for z0, z1, y0, y1 in ((8, 16, 0, 11), (16, 24, 9, 11), (24, 39, 0, 11), (39, 45, 0, 3), (39, 45, 9, 11), (45, 48, 0, 11)): B(-25.5, -24.5, y0, y1, z0, z1, WL)
for z0, z1, y0, y1 in ((8, 33, 0, 11), (33, 39, 0, 3), (33, 39, 9, 11), (39, 48, 0, 11)): B(24.5, 25.5, y0, y1, z0, z1, WL)
B(-25, 25, -.2, .05, 8, 48, S('concrete', base=.4, up=0, jit=0)); B(-25, 25, 11, 11.2, 8, 48, S('cream', base=.5, up=0, jit=0))
GR = S('cream', base=.35, up=0, jit=0)                                       # stand-ins for what is already in the room
for b in ((-18.75, -15.3, 0, 5.3, 25, 37), (-8.6, -3.7, 0, 5.3, 25, 36.6), (14.1, 17, 0, 3.4, 14.85, 24.15), (22.6, 24.5, 0, 8.6, 14.35, 24.65), (-17.5, -.75, 0, 8.85, 43, 47.5), (-.7, 5.5, 0, 5.3, 45.2, 47.5), (22.7, 24.5, 0, 5.3, 40.1, 47.5), (6.2, 10.8, 4, 6.3, 47.3, 47.5), (-24.1, -23.1, 0, 4.3, 11.4, 13.6)): B(*b, GR)
G.to_kit(P, sc.collection); tot = 0
for fn, a, _ in D.JOBS: Q = fn(*a); tot += Q.tris; print('DRESS', Q.name, Q.tris); G.to_kit(Q, sc.collection)
print('TOTAL', tot)
def light(p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .95, .85); L.data.shadow_soft_size = .6; L.location = r2b(p); sc.collection.objects.link(L)
light((-12, 11, -8), 1500); light((12, 11, -8), 1500)
for x in (-18, -1, 14): [light((x, 9, z), 520) for z in (15, 28, 40)]
SH = {'nw': ((4, 5.5, 30), (-20, 4, 9)), 'ne': ((-2, 5.5, 30), (20, 4, 10)), 'east': ((8, 5.5, 33), (24, 4.5, 26)), 'auto': ((17.5, 5.2, 29.5), (24.5, 4.2, 28.4)), 'west': ((-13, 6, 22), (-24.5, 4.5, 33)), 'phone': ((-19.5, 5.2, 31.5), (-24.5, 5, 33.4)),
      'south': ((2, 5.5, 22), (2, 5.5, 47)), 'sw': ((-14, 5.5, 40.5), (-22.5, 3, 47)), 'vend': ((-18, 5, 14), (-24, 3.8, 10)), 'front': ((9, 4.6, 16), (8.4, 2.2, 8.5)), 'hole': ((16, 6.8, 41), (24.5, 7.8, 43.4)), 'hole2': ((-20, 6, 40), (-21.2, 6.6, 47.5)), 'duct': ((1, 6.5, 36), (8, 10, 46.5)), 'duct2': ((4, 6.5, 20), (9.4, 10, 8.5)), 'out': ((2, 6.5, -17), (0, 5.8, 8)), 'outl': ((-14, 5.5, -3), (-21, 4.5, 8)), 'outr': ((14, 5.5, -3), (21, 4.5, 8)), 'spawn': ((1.5, 5, 27), (3, 4.6, 8)), 'rad': ((-9.5, 4.8, 15), (-9, 2, 8.5))}
for n in A:
    loc, tgt = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 19 if n not in ('hole', 'hole2', 'auto', 'phone', 'vend', 'front', 'rad') else 22
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, 'Spawn_%s.png' % n); bpy.ops.render.render(write_still=True)
