# Preview of the car wash's fit-out and the shop's outside walls: blender -b --factory-startup --python carwash_preview.py -- <carwash|shopsides> <shot> ... -> studio/<Room>_<shot>.png
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
A = sys.argv[sys.argv.index('--') + 1:]; ROOM = A.pop(0)
import importlib
D = importlib.import_module('ls_%s_dress' % ROOM)
from ls_bunker_dress import G, S, Prop, at, box
from pro_lib import clean, r2b
import ls_props2, ls_props3
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)
clean(); G.MATS.clear(); sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.6, .7, .75, 1); bg.inputs[1].default_value = .5
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
P = Prop('Shell'); WL = S('cream', base=.6, up=.05, jit=0); GR = S('cream', base=.35, up=0, jit=0)
def B(x0, x1, y0, y1, z0, z1, sh): P.add(at(box((x1 - x0, y1 - y0, z1 - z0), 0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), sh)
B(-90, 120, -.2, .02, -70, 90, S('concrete', base=.4, up=0, jit=0))
def walls(axis, c, s0, s1, holes, sh):                                       # holes (a, b, y0, y1)
    u = s0
    for a, b, y0, y1 in sorted(holes) + [(s1, s1, 0, 0)]:
        for p, q, t0, t1 in ((u, a, 0, 13), (a, b, 0, y0), (a, b, y1, 13)):
            if q - p > .01 and t1 - t0 > .01: B(*((p, q, t0, t1, c - .5, c + .5) if axis == 'z' else (c - .5, c + .5, t0, t1, p, q)), sh)
        u = b
walls('z', 6, 32.5, 47.5, [(36, 44, 0, 9)], WL); walls('z', 50, 32.5, 47.5, [], WL); walls('x', 33, 6, 50, [(41, 49, 0, 9)], WL); walls('x', 47, 6, 50, [], WL)
B(32, 48, 13, 14, 5, 51, S('steel', base=.4, up=0, jit=0)); B(31.8, 48.2, 12.5, 15.5, 4.5, 5.1, S('blue', base=.3, up=0, jit=0))
for x0, x1, z0, z1 in ((33.5, 33.6, 6.5, 40.8), (46.4, 46.5, 6.5, 49.5), (33.6, 46.4, 49.4, 49.5)): B(x0, x1, 0, 4, z0, z1, S('cream', base=.7, up=0, jit=0))
B(37, 43, 6.7, 8.5, 49.4, 49.5, S('red', base=.4, up=0, jit=0))
walls('z', 8, -25.5, 25.5, [], WL); walls('z', 48, -25.5, 25.5, [(13, 21, 0, 9)], WL); walls('x', 25, 8, 48, [(33, 39, 3, 9)], WL); walls('x', -25, 8, 48, [(39, 45, 3, 9)], WL); B(-62, -25, 0, 16, 8, 30.5, WL); B(-26, 26, 13, 14.4, 7, 49, S('steel', base=.4, up=0, jit=0))
B(-13, -3, 6.5, 9.5, 48.5, 48.55, S('rubber', base=.3, up=0, jit=0)); B(-10.5, -3.5, 0, 2.6, 48.7, 51.3, S('teal', base=.5, up=0, jit=0))
G.to_kit(P, sc.collection)
def put(Q, x, z):
    n = set(bpy.data.objects); G.to_kit(Q, sc.collection)
    for o in [o for o in bpy.data.objects if o not in n]: o.location = r2b((x, 0, z))
for kind, z in (('spray', 11), ('brush', 18), ('mitter', 25), ('brush', 31.5), ('dryer', 37.5)): put(ls_props3.wash_arch(kind, 12.0, 12.4), 40, z)
put(ls_props2.conveyor_rail(40), 40, 28)
tot = 0
for fn, a, _ in D.JOBS: Q = fn(*a); tot += Q.tris; print('DRESS', Q.name, Q.tris); G.to_kit(Q, sc.collection)
print('TOTAL', tot)
def light(p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .95, .85); L.data.shadow_soft_size = .6; L.location = r2b(p); sc.collection.objects.link(L)
for z in (9, 14.5, 21.5, 28, 34.5, 44): light((40, 10, z), 420)
for p in ((40, 9, -3), (28, 9, 14), (28, 9, 34), (40, 10, 57), (30, 10, 56), (-40, 11, 44), (-32, 9, 40), (-20, 10, 60), (-4, 10, 60), (14, 10, 60), (28, 9, 24)): light(p, 1500)
SH = {'sback': ((-6, 7, 70), (-6, 6, 48)), 'sdoor': ((10, 6, 62), (18, 6, 48)), 'salley': ((30.5, 6, 52), (25.5, 6, 30)), 'swest': ((-40, 6.5, 50), (-25, 6, 38)), 'in': ((41.5, 6, 8.5), (40, 6, 30)), 'east': ((36, 6, 23), (46.5, 6.5, 14)), 'pump': ((37, 6.5, 40.5), (45, 5, 48)), 'back': ((42.5, 6, 41), (36, 6, 49.5)), 'start': ((41, 6, 14), (34, 5, 7)), 'front': ((36, 6, -8), (40, 8, 5.5)), 'alley': ((27, 6, 9), (32.5, 6, 26)), 'rear': ((30, 6.5, 60), (39, 6, 50.5))}
for n in (A or SH):
    loc, tgt = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 19
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, '%s_%s.png' % (ROOM.title(), n)); bpy.ops.render.render(write_still=True)
