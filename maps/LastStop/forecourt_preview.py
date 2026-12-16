# Preview of the pumps' and the diner's fit-out: blender -b --factory-startup --python forecourt_preview.py -- <pumps|diner> <shot> ... -> studio/<Room>_<shot>.png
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
w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.6, .7, .75, 1); bg.inputs[1].default_value = .45 if ROOM == 'diner' else .6
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
P = Prop('Shell'); WL = S('cream', base=.6, up=.05, jit=0); GR = S('cream', base=.35, up=0, jit=0)
def B(x0, x1, y0, y1, z0, z1, sh): P.add(at(box((x1 - x0, y1 - y0, z1 - z0), 0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), sh)
B(-90, 120, -.2, .02, -70, 40, S('concrete', base=.4, up=0, jit=0))
def walls(axis, c, s0, s1, holes, sh):                                       # holes (a, b, y0, y1)
    u = s0
    for a, b, y0, y1 in sorted(holes) + [(s1, s1, 0, 0)]:
        for p, q, t0, t1 in ((u, a, 0, 13), (a, b, 0, y0), (a, b, y1, 13)):
            if q - p > .01 and t1 - t0 > .01: B(*((p, q, t0, t1, c - .5, c + .5) if axis == 'z' else (c - .5, c + .5, t0, t1, p, q)), sh)
        u = b
walls('z', -40, 39.5, 80.5, [(49, 55, 3, 9), (65, 71, 3, 9)], WL); walls('z', -6, 39.5, 80.5, [(41.5, 47.5, 3, 9), (72, 76, 4, 8)], WL)
walls('x', 40, -40, -6, [(-28, -20, 0, 9)], WL); walls('x', 80, -40, -6, [(-34, -26, 0, 9)], WL); walls('x', 68, -18, -6, [(-16, -8, 0, 7.5)], WL); walls('z', -18, 68, 80, [], WL)
B(38.5, 81.5, 13, 14, -41.5, -4.5, S('steel', base=.4, up=0, jit=0))
if ROOM == 'diner':
    B(40, 80, 12.2, 12.4, -40, -6, WL)
    for i in range(20):
        for j in range(17): B(40 + i * 2, 42 + i * 2, .02, .05, -40 + j * 2, -38 + j * 2, S(('rubber', 'cream')[(i + j) % 2], base=(.25, .7)[(i + j) % 2], up=0, jit=0))
    for b in ((45, 60, 0, 4.2, -16.5, -14.6), (47.5, 67.5, 0, 3.3, -8.8, -6.5), (43, 48, 0, 4.4, -39, -30.6), (56, 61, 0, 4.4, -39, -30.6), (76.6, 78.9, 0, 5, -38.8, -35.3), (47.9, 52.1, 3.3, 6.3, -8.7, -6.5)): B(*b, GR)
    B(58.6, 66.2, 6.5, 9, -6.7, -6.5, S('rubber', base=.2, up=0, jit=0))
else: B(-25.5, -24.5, 0, 16, -12.5, 7, WL); B(-62.5, -24.5, 0, 16, -12.5, -11.5, WL); B(-25, 39, 0, 12, 7, 8, WL)
B(1, 5, 0, 2.6, -23, -19, S('wood', base=.3, up=0, jit=0))
G.to_kit(P, sc.collection)
if ROOM == 'pumps':
    def put(Q, x, z, yaw, y=0):
        n = set(bpy.data.objects); G.to_kit(Q, sc.collection)
        import math
        for o in [o for o in bpy.data.objects if o not in n]: o.location = r2b((x, y, z)); o.rotation_euler = (0, 0, math.radians(yaw))
    put(ls_props2.canopy(cols=((-10, -5), (10, -5), (-10, 5), (10, 5))), 3, -21, 0); put(ls_props2.price_pylon(), -22, -42, 20)
    for x in (-11, 17):
        for z in (-26, -16): put(ls_props2.dispenser(1), x, z, 0, .5)
tot = 0
for fn, a, _ in D.JOBS: Q = fn(*a); tot += Q.tris; print('DRESS', Q.name, Q.tris); G.to_kit(Q, sc.collection)
print('TOTAL', tot)
def light(p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .95, .85); L.data.shadow_soft_size = .6; L.location = r2b(p); sc.collection.objects.link(L)
if ROOM == 'diner':
    for x in (46, 57, 69): [light((x, 9.5, z), 800) for z in (-33, -24)]
    light((56, 9.5, -12), 900); light((74, 8, -12), 500)
    for p in ((34, 10, -30), (34, 10, -14), (50, 10, -50), (70, 10, -50), (60, 9, 4)): light(p, 2200)
else:
    for p in ((-7, 13, -21), (13, 13, -21), (3, 13, -30), (3, 12, -12), (-50, 12, -24), (32, 14, -14), (-22, 9, -52), (6, 9, -52), (-30, 12, -30)): light(p, 2600)
SH = {'pumps': {'front': ((-14, 6, -56), (4, 8, -24)), 'under': ((4, 5.5, -11), (-9, 8, -24)), 'island': ((10, 6, -36), (17, 5, -25)), 'tank': ((-44, 6, -28), (-58, 3, -21)), 'air': ((20, 6, -17), (31.5, 4.5, -12.5)), 'pylon': ((-34, 6, -54), (-21, 4, -42)), 'sign': ((30, 10, -50), (3, 16, -28))},
      'diner': {'counter': ((58, 6.5, -27), (55, 6, -6.5)), 'east': ((47, 6.5, -24), (79, 6, -24)), 'west': ((70, 6.5, -27), (40, 6, -24)), 'bench': ((66, 6, -30), (74, 4, -19)), 'north': ((62, 6.5, -19), (60, 6, -39.5)), 'outw': ((18, 6.5, -36), (40, 6.5, -20)), 'outn': ((40, 7, -60), (62, 6, -40)), 'outs': ((52, 7, 10), (60, 6, -6)), 'door': ((27, 6, -18), (39, 6, -22))}}[ROOM]
for n in (A or SH):
    loc, tgt = SH[n]; cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 19
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, '%s_%s.png' % (ROOM.title(), n)); bpy.ops.render.render(write_still=True)
