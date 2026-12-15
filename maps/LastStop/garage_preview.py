# Preview of the garage's fit-out: blender -b --factory-startup --python garage_preview.py -- <shot> ... -> studio/Garage_<shot>.png
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import ls_garage_dress as D
from ls_bunker_dress import G, S, Prop, at, box
from pro_lib import clean, r2b
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)
clean(); G.MATS.clear(); sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.6, .7, .75, 1); bg.inputs[1].default_value = .45
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
P = Prop('Shell'); WL = S('steel', base=.5, up=.05, jit=0); GR = S('cream', base=.35, up=0, jit=0)
def B(x0, x1, y0, y1, z0, z1, sh): P.add(at(box((x1 - x0, y1 - y0, z1 - z0), 0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), sh)
for x0, x1, y0, y1 in ((-62.5, -58.2, 0, 16), (-45.8, -42.2, 0, 16), (-29.8, -24.5, 0, 16), (-62.5, -24.5, 11.2, 16)): B(x0, x1, y0, y1, -12.5, -11.5, WL)
for x in (-52, -36): B(x - 6.85, x + 6.85, 0, 12.9, -12.6, -12.0, GR)
B(-62.5, -24.5, 0, 16, 29.5, 30.5, WL)
for z0, z1, y0, y1 in ((-12.5, -3, 0, 16), (-3, 3, 0, 3), (-3, 3, 9, 16), (3, 17, 0, 16), (17, 23, 0, 3), (17, 23, 9, 16), (23, 30.5, 0, 16)): B(-62.5, -61.5, y0, y1, z0, z1, WL)
for z0, z1, y0, y1 in ((-12.5, 16, 0, 16), (16, 24, 9, 16), (24, 30.5, 0, 16)): B(-25.5, -24.5, y0, y1, z0, z1, WL)
B(-80, 0, -.2, .02, -50, 60, S('concrete', base=.4, up=0, jit=0)); B(-62, -25, 14.6, 14.8, -12, 30, WL); B(-63.5, -24.5, 16, 17, -13.5, 31.5, WL)
for x in (-58, -52, -46, -40, -34, -28): B(x - .25, x + .25, 13.7, 14.6, -11.5, 29.5, WL)
for b in ((-28.1, -25.5, 0, 5.9, -10.5, -3.1), (-60.5, -56.4, 0, 3.3, 25.5, 27.5), (-41, -30.4, 3, 7, -2, 14), (-44.3, -36, 0, 5.3, 27.75, 29.5), (-33.8, -27.6, 0, 3, 26, 28.8), (-58.3, -53.8, 0, 5.3, 27.4, 29.5), (-49.2, -45.7, 0, 6.6, 25.9, 28.9), (-61.5, -58.8, 0, 8.3, -10, -4.4)): B(*b, GR)
G.to_kit(P, sc.collection); tot = 0
for fn, a, _ in D.JOBS: Q = fn(*a); tot += Q.tris; print('DRESS', Q.name, Q.tris); G.to_kit(Q, sc.collection)
print('TOTAL', tot)
def light(p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .95, .85); L.data.shadow_soft_size = .6; L.location = r2b(p); sc.collection.objects.link(L)
for x in (-55, -44, -31): [light((x, 11, z), 900) for z in (-6, 10, 22)]
for p in ((-52, 12, -24), (-33, 12, -24), (-14, 11, -6), (-55, 12, 42), (-36, 12, 42), (-72, 11, 8)): light(p, 2600)
SH = {'south': ((-46, 6.5, 8), (-40, 6.5, 29)), 'bench': ((-34, 6, 14.5), (-25.5, 5.2, 11)), 'benchc': ((-29.6, 5.8, 11.9), (-25.5, 4.9, 11.9)), 'north': ((-45, 6, 14), (-46, 6.5, -11)), 'west': ((-34, 6.5, 18), (-61, 5.5, 8)), 'east': ((-52, 6.5, 6), (-26, 6, 12)), 'hoist': ((-47, 5.5, 20), (-51.5, 3.6, 28)), 'reel': ((-55.5, 6, 8), (-61.5, 6.4, 5.2)),
      'outn': ((-44, 6, -38), (-44, 8, -12)), 'oute': ((-8, 6, -14), (-25, 7, -3)), 'outs': ((-40, 6.5, 52), (-46, 7, 30)), 'outw': ((-76, 6.5, 34), (-62, 6, 8)), 'lots': ((-40, 5, 41), (-46, 3, 31))}
for n in A:
    loc, tgt = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 19
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, 'Garage_%s.png' % n); bpy.ops.render.render(write_still=True)
