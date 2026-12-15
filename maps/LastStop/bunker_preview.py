# Interior / placed preview renders of the bunker (closed shells hide the inside in prop_studio):
#   blender -b --factory-startup --python bunker_preview.py -- <shot> ...   -> studio/BunkerShot_<shot>.png
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import ls_bunker as K
import ls_bunker_dress as D
from pro_lib import clean, r2b
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['shaft', 'room', 'front']
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)

def scene():
    clean(); K.G.MATS.clear()
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
    w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (.05, .07, .1, 1); bg.inputs[1].default_value = .4
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720; FILL = 1
    for fn in (K.bunker_head, K.bunker_shaft, K.bunker_room, K.bunker_apron) + (() if 'nomound' in os.environ.get('PV', '') else (K.bunker_mound, K.bunker_rocks)):
        K.G.to_kit(fn(), sc.collection)
    if 'nodress' not in os.environ.get('PV', ''):
        for fn, a, _ in D.JOBS:
            P = fn(*a); print('DRESS', P.name, P.tris); K.G.to_kit(P, sc.collection)
        for x in ():
            for z in (38.2, 54.4): light(sc, (x, K.FLOOR + 9, z), 160)
        P = K.Prop('VaultStandIn'); K.B(P, (8, 8, 7.1), (.35, K.FLOOR + 4, 44.3), 'steel', .1); K.G.to_kit(P, sc.collection)
    for s in (-1, 1):
        P = K.Prop('B%d' % s); x = s * K.BEACON_X; K.beacon(P, x, K.arch_y(x) + .85, .4); K.G.to_kit(P, sc.collection)
    if any(a.startswith('front') or a == 'open' for a in A):          # a moonlit key + a fill for the outside shots
        sun = bpy.data.objects.new('S', bpy.data.lights.new('S', 'SUN')); sun.data.energy = 2.2; sun.data.color = (.8, .86, 1)
        sun.rotation_euler = (math.radians(55), 0, math.radians(-30)); sc.collection.objects.link(sun)
        light(sc, (0, 7, -9), 900)
    for s in (-1, 1) if 'open' not in A else ():
        P = K.Prop('L%d' % s); K.leaf(P, s, s * (K.LEAF_W / 2 + .05), .95); K.G.to_kit(P, sc.collection)
    for p_ in ((0, K.FLOOR + 8.5, 36), (0, K.FLOOR + 8.5, 54), (7, K.FLOOR + 7, 40), (-7, K.FLOOR + 7, 48)): light(sc, p_, 420)
    for z, y in K.SHAFT_LAMPS: light(sc, (K.SH - .8, y, z), 120)
    for x, y, z in K.ROOM_LAMPS: light(sc, (x - (1 if x > 0 else -1) * .8, y, z), 260)
    return sc

def light(sc, p, e):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .8, .55)
    L.location = r2b(p); sc.collection.objects.link(L)

def shot(sc, name, loc, tgt, lens=20):
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = lens; cam.location = r2b(loc)
    d = r2b(tgt) - r2b(loc); cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, 'BunkerShot_%s.png' % name); bpy.ops.render.render(write_still=True)
    print('SHOT', sc.render.filepath)

sc = scene()
F = K.FLOOR
SHOTS = {'shaft': ((0, K.SY + 5.2, 3.6), (0, F + 2, K.ZE)), 'room': ((0, F + 5.2, K.ZE + 1.5), (0, F + 2.5, K.ZE + K.ROOM_D)),
         'front': ((0, 6.0, -30), (0, 6.2, 2)), 'open': ((1.5, 6.0, -3.5), (0, -5, 18)), 'front3q': ((-17, 7.0, -24), (0, 5.5, 2)),
         'left': ((8, F + 6.5, 40), (-14, F + 3, 46)), 'right': ((-8, F + 6.5, 38), (14, F + 3, 44)), 'backwall': ((5.5, F + 6, 50.5), (-1, F + 4, 62)),
         'backl': ((-6, F + 5.5, 50), (-12, F + 4, 62)), 'backr': ((6, F + 5.5, 50), (12, F + 3.5, 62)),
         'suits': ((8.6, F + 4.6, 38), (9.2, F + 3.4, 30.5)), 'stores': ((-6.5, F + 4.5, 50.5), (-14, F + 3.2, 50.2)), 'crates': ((6.5, F + 4.6, 54), (14, F + 2, 53.6)), 'bunks': ((-6, F + 5, 39), (-14, F + 3, 38)), 'desk': ((7, F + 5.2, 38), (14, F + 3.6, 37.5)),
         'portal': ((6, F + 5.5, 39.5), (-1.5, F + 4.5, 30.3)), 'corner': ((11.2, F + 6, 59), (-6, F + 3, 38)),
         'roomback': ((-10, F + 5.2, K.ZE + K.ROOM_D - 2), (6, F + 2, K.ZE + 2)), 'up': ((1.5, F + 5.2, K.ZE + 2), (0, K.SY + 4, 2))}
for a in A: shot(sc, a, *SHOTS[a])
