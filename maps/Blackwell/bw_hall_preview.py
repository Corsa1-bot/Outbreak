# Z1 stair-hall preview: shell (bw_hall) + elevator (bw_elev) + props (bw_hall_props), moonlit, before power.
#   blender -b --factory-startup --python bw_hall_preview.py -- spawn close desk stair gallery up   -> studio/Hall_<shot>.png
# Frame = the elevator's (shaft centre at the origin, Floor 1 y 0, spawn side -Z). Door leaves here are preview stand-ins
# (in game the doors are buyable door hooks).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Euler
import bw_elev as E
import bw_hall as H
import bw_hall_props as HP
F2 = H.F2
from bw_kit import *
from pro_lib import clean, r2b
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['spawn']
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)

YAW = {'S': 180, 'N': 0, 'W': -90, 'E': 90}        # yaw that turns a wall prop (faces -z) to face into the room off wall w


def placed(P, loc, rot=(0, 0, 0)):
    e = Euler([math.radians(a) for a in rot], 'YXZ').to_matrix(); o = Vector(loc)
    for mb in [P.solid] + list(P.glow.values()):
        mb.V = [tuple(e @ Vector(v) + o) for v in mb.V]
    return P


def on_wall(w, a, y, d=0.0):
    p = H.wp(w, a, y, d); return (p.x, p.y, p.z)


def leaves(w, a0, a1, s, h, seed=0):
    """preview stand-in: oak double door, wired-glass upper panes, push plates"""
    P = Prop('Leaves_%s_%d' % (w, seed)); wd = (a1 - a0) / 2
    for k, sx in enumerate((-1, 1)):
        x = sx * wd / 2
        P.add(at(box((wd - .1, h - s, .25), .03), (x, (h - s) / 2, -.6)), S('oak', base=.38, seed=k))
        P.add(at(box((wd - .9, (h - s) * .38, .05), 0), (x, (h - s) * .66, -.75)), S('glass', base=.3, up=0))
        P.add(at(box((wd - .7, (h - s) * .3, .06), .02), (x, (h - s) * .22, -.74)), S('oak', base=.5, seed=k + 3))
        P.add(at(box((.25, 1.2, .05), 0), (x - sx * (wd / 2 - .5), (h - s) * .48, -.78)), S('brass', base=.5))
    return placed(P, on_wall(w, (a0 + a1) / 2, s, 0), (0, YAW[w], 0))


def props():
    out = [E.elev_shaft(), E.elev_car()]
    for fn in (H.hall_walls, H.hall_floor, H.hall_slabs, H.grand_stair, H.broken_flight, H.hall_ceiling): out.append(fn())
    for i, (w, c, wd, s, h) in enumerate(H.DOORS):
        out.append(leaves(w, c - wd / 2, c + wd / 2, s, h, i))
    out.append(placed(HP.door_boards(), on_wall('S', 0, 0, .1), (0, 180, 0)))
    out.append(placed(HP.front_desk(), (-24.5, 0, -2), (0, -90, 0)))
    out.append(placed(HP.pigeonholes(), on_wall('W', -2, 0), (0, YAW['W'], 0)))
    out.append(placed(HP.notice_board(1), on_wall('W', 9, 5.2, .15), (0, YAW['W'], 0)))
    out.append(placed(HP.wall_clock(), on_wall('E', -17, 5.6, .1), (0, YAW['E'], 0)))
    for k, (z, yaw) in enumerate(((-22, 90), (-14, 90))):
        out.append(placed(HP.bench(k), (27.5, 0, z), (0, yaw, 0)))
    out.append(placed(HP.bench(5), (20.5, .9, -3.5), (0, 120, 86)))                       # toppled bench
    out.append(placed(HP.wheelchair(1), (17, 0, -12), (0, 150, 0)))
    for a in (-21, -11, 11, 21):
        out.append(placed(HP.radiator(10), on_wall('S', a, 0, 0), (0, YAW['S'], 0)))
    for (w, a, y) in LAMPS:
        out.append(placed(HP.battery_lamp(), on_wall(w, a, y, 0), (0, YAW[w], 0)))
    for k, (x, z) in enumerate(((-19, 2), (7, 11), (9, -24), (-6, -9))):
        out.append(placed(HP.paper_drift(k), (x, 0, z)))
    return out


LAMPS = [('S', 6.0, 9.0), ('W', -6, 9.0), ('E', 6, 9.0), ('N', -12, 19.0), ('S', -24, F2 + 8)]


def scene():
    clean(); G.MATS.clear()
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
    try: sc.view_settings.look = 'AgX - Punchy'
    except Exception: pass
    w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (.06, .075, .11, 1); bg.inputs[1].default_value = 3.0
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    for P in props(): G.to_kit(P, sc.collection)
    # moon through the arched window (Roblox: a shadowed SpotLight outside the window)
    M = bpy.data.objects.new('MoonWin', bpy.data.lights.new('MoonWin', 'SPOT')); M.data.energy = 70000; M.data.color = (.6, .7, 1)
    M.data.spot_size = math.radians(40); M.data.spot_blend = .5; M.data.shadow_soft_size = 1.2
    src = (0, 52, H.ZB + 30); M.location = r2b(src); d = r2b((0, 0, -4)) - r2b(src); M.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.collection.objects.link(M)
    for (wl, a, y) in LAMPS:                                   # amber battery lamps
        p = H.wp(wl, a, y + 1.2, 1.4)
        L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = 900; L.data.color = (1, .68, .38)
        L.data.shadow_soft_size = .3; L.location = r2b((p.x, p.y, p.z)); sc.collection.objects.link(L)
    L = bpy.data.objects.new('Sp', bpy.data.lights.new('Sp', 'POINT')); L.data.energy = 4; L.data.color = (.75, .85, 1)
    L.location = r2b((-3.9, 5.0, -E.SH - .6)); sc.collection.objects.link(L)
    return sc


def shot(sc, name, loc, tgt, lens=22):
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = lens; cam.location = r2b(loc)
    d = r2b(tgt) - r2b(loc); cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, 'Hall_%s.png' % name); bpy.ops.render.render(write_still=True)
    print('SHOT', sc.render.filepath)


sc = scene()
SHOTS = {'spawn': ((-2, 5.5, -26), (0, 8, 4)), 'close': ((-12, 5.5, -11), (0, 3.5, 0)),
         'desk': ((-12, 5.5, -12), (-26, 4, 2)), 'stair': ((-8, 5.5, 4), (0, 11, 30)),
         'gallery': ((-14, F2 + 5.5 if False else 21.5, -22), (8, 14, 10)), 'up': ((2.5, 5.0, -9), (0, 40, 0)),
         'benches': ((6, 5.5, -26), (28, 3, -8)), 'wide': ((-26, 21.5, -25), (5, 9, 14))}
for a in A: shot(sc, a, *SHOTS[a])
