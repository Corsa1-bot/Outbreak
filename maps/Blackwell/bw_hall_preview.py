# Hero-in-context preview: the crashed elevator in a BLOCKOUT stair hall (shell only, no dressing yet), moonlit.
#   blender -b --factory-startup --python bw_hall_preview.py -- spawn close gallery up   -> studio/Hall_<shot>.png
# Hall frame = the elevator's frame (shaft centre at the origin, Floor 1 y 0, spawn side = -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import bw_elev as E
from bw_kit import *
from pro_lib import clean, r2b
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['spawn']
OUT = os.path.abspath('studio'); os.makedirs(OUT, exist_ok=True)

HX, ZF, ZB = 34.0, -30.0, 30.0      # hall half width, front wall z, back wall z
WALL = .5 * 0 + 1.0
OPEN = 13.0                          # half size of the stair-well opening in the Floor 2 / 3 slabs round the shaft
PL = lambda b=.62, s=0: S('plaster', base=b, up=.05, jit=.03, seed=s)


def shell():
    P = Prop('HallShell')
    hole = E.SH + .45
    # Floor 1 terrazzo with the pit hole (4 slabs) + a dark border band
    for (x0, x1, z0, z1) in ((-HX, -hole, ZF, ZB), (hole, HX, ZF, ZB), (-hole, hole, ZF, -hole), (-hole, hole, hole, ZB)):
        P.add(at(box((x1 - x0, .4, z1 - z0), 0), ((x0 + x1) / 2, -.2, (z0 + z1) / 2)), S('terrazzo', base=.5, up=.12, jit=.05))
    for r, b in ((hole + 1.4, .3),):
        for (cx, cz, w, d) in ((0, -r, 2 * r, .8), (0, r, 2 * r, .8), (-r, 0, .8, 2 * r), (r, 0, .8, 2 * r)):
            P.add(quad(w, d, 'y', .005, cx, cz), S('terrazzo', base=b, up=0, jit=0))
    # Floor 2 + 3 slabs with the well opening, oak balustrade round it
    for fy in (16.0, 32.0):
        for (x0, x1, z0, z1) in ((-HX, -OPEN, ZF, ZB), (OPEN, HX, ZF, ZB), (-OPEN, OPEN, ZF, -OPEN), (-OPEN, OPEN, OPEN, ZB)):
            P.add(at(box((x1 - x0, 1.4, z1 - z0), 0), ((x0 + x1) / 2, fy - .7, (z0 + z1) / 2)), PL(.5 if fy < 20 else .42))
        for (a, b) in (((-OPEN, -OPEN), (OPEN, -OPEN)), ((OPEN, -OPEN), (OPEN, OPEN)), ((-OPEN, OPEN), (-OPEN, -OPEN))):
            a, b = V(a[0], fy, a[1]), V(b[0], fy, b[1]); d = (b - a); L = d.length; d.normalize()
            P.add(tube([a + V(0, 3.4, 0), b + V(0, 3.4, 0)], .22, 4, True, True, flat=(1.6, .7)), S('oak', base=.45))
            n = int(L / .9)
            for k in range(n + 1):
                q = a.lerp(b, k / n)
                P.add(at(lathe([(.14, 0), (.1, .6), (.18, 1.4), (.08, 2.4), (.12, 3.2), (0, 3.25)], 6), q), S('iron', base=.4))
        P.add(at(box((2 * OPEN + 2, 1.0, .6), .05), (0, fy - 1.6, -OPEN)), PL(.7))      # cornice under the slab edge
    # walls: plaster over a green-tile dado, ceiling
    for sx in (-1, 1):
        P.add(at(box((WALL, 48, ZB - ZF), 0), (sx * (HX + WALL / 2), 24, 0)), PL(.56, sx + 3))
        P.add(at(box((.2, 4.5, ZB - ZF), 0), (sx * (HX - .1), 2.25, 0)), S('paint', base=.42, up=0, jit=.03))
    P.add(at(box((2 * HX, 48, WALL), 0), (0, 24, ZF - WALL / 2)), PL(.56, 7))
    P.add(at(box((2 * HX, 1, ZB - ZF), 0), (0, 48.5, 0)), PL(.3, 8))
    # back wall with the tall arched window (opening x -6..6, y 18..40, round head), bars + mullions
    wx, y0, y1 = 6.0, 18.0, 36.0
    for (x0, x1) in ((-HX, -wx), (wx, HX)):
        P.add(at(box((x1 - x0, 48, WALL), 0), ((x0 + x1) / 2, 24, ZB + WALL / 2)), PL(.56, 9))
    P.add(at(box((2 * wx, y0, WALL), 0), (0, y0 / 2, ZB + WALL / 2)), PL(.56, 10))
    arch = [(-wx, y1)] + [(-math.cos(a) * wx, y1 + math.sin(a) * wx) for a in [k * math.pi / 12 for k in range(13)]] + [(wx, y1), (wx, 48), (-wx, 48)]
    P.add(prism_z(arch, ZB, ZB + WALL), PL(.56, 11))
    for x in (-3, 0, 3):
        P.add(at(box((.35, y1 - y0 + wx * math.sqrt(max(0, 1 - (x / wx) ** 2)), .35), 0), (x, (y0 + y1 + wx * math.sqrt(max(0, 1 - (x / wx) ** 2))) / 2, ZB + .3)), S('iron', base=.3))
    for y in (22, 26, 30, 34):
        P.add(at(box((2 * wx, .3, .3), 0), (0, y, ZB + .3)), S('iron', base=.3))
    P.add(at(box((2 * wx + 1.2, .6, 1.4), .05), (0, y0 - .3, ZB - .2)), PL(.7))         # sill
    # grand stair (imperial): central flight from the hall up to a half landing under the window, two return flights
    W = 14.0; rise = 8.0; z0s, z1s = 10.0, 22.0
    n = 12
    for k in range(n):
        y = (k + 1) * rise / n; z = z0s + k * (z1s - z0s) / n
        P.add(at(box((W, y, (z1s - z0s) / n), 0), (0, y / 2, z + (z1s - z0s) / n / 2)), S('terrazzo', base=.46 + (k % 2) * .03, up=.15, jit=0))
    P.add(at(box((W + 16, rise, ZB - z1s), 0), (0, rise / 2, (z1s + ZB) / 2)), S('terrazzo', base=.46, up=.15, jit=0))
    for sx in (-1, 1):
        for k in range(n):
            y = rise + (k + 1) * rise / n; z = ZB - 1 - k * (ZB - 1 - OPEN) / n
            P.add(at(box((7.5, .9, (ZB - 1 - OPEN) / n + .05), 0), (sx * (W / 2 + 4.6), y - .45, z)), S('terrazzo', base=.48, up=.15, jit=0))
            P.add(at(box((7.5, y - .9, .6), 0), (sx * (W / 2 + 4.6), (y - .9) / 2, z + .1)), PL(.4))
    # boarded front doors (spawn side) + the blank front desk
    for sx in (-1, 1):
        P.add(at(box((4, 11, .5), .05), (sx * 2.1, 5.5, ZF + .3)), S('oak', base=.35))
    for k in range(5):
        P.add(at(box((9.5, .8, .2), .03), (0, 2 + k * 2.1, ZF + .7), (0, 0, (k - 2) * 6)), S('oak', base=.5, seed=k))
    P.add(drop_bottom(at(box((12, 3.6, 3), .1), (-20, 1.8, -12))), S('oak', base=.4))
    return P


def scene():
    clean(); G.MATS.clear()
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
    w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (.06, .075, .11, 1); bg.inputs[1].default_value = 1.6
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    for fn in (E.elev_shaft, E.elev_car, shell):
        G.to_kit(fn(), sc.collection)
    sun = bpy.data.objects.new('Moon', bpy.data.lights.new('Moon', 'SUN')); sun.data.energy = 1.6; sun.data.color = (.62, .72, 1)
    sun.data.angle = math.radians(2)
    d = r2b((0, -1.0, -1.25)) - r2b((0, 0, 0)); sun.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.collection.objects.link(sun)
    # moon through the arched window: a cool shadowed spot from outside the window onto the cage (Roblox: SpotLight, Shadows)
    M = bpy.data.objects.new('MoonWin', bpy.data.lights.new('MoonWin', 'SPOT')); M.data.energy = 60000; M.data.color = (.6, .7, 1)
    M.data.spot_size = math.radians(38); M.data.spot_blend = .5; M.data.shadow_soft_size = 1.5
    M.location = r2b((0, 50, ZB + 26)); d = r2b((0, 2, -2)) - r2b((0, 50, ZB + 26)); M.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.collection.objects.link(M)
    for p, e in (((-HX + 1.2, 9, -14), 600), ((HX - 1.2, 9, 6), 500), ((-12, 24, -OPEN - 2), 300)):    # amber battery lamps
        L = bpy.data.objects.new('L', bpy.data.lights.new('L', 'POINT')); L.data.energy = e; L.data.color = (1, .7, .4)
        L.data.shadow_soft_size = .3; L.location = r2b(p); sc.collection.objects.link(L)
    L = bpy.data.objects.new('S', bpy.data.lights.new('S', 'POINT')); L.data.energy = 6; L.data.color = (.75, .85, 1)
    L.location = r2b((-3.9, 5.1, -E.SH - .6)); sc.collection.objects.link(L)                                          # call-lamp spark
    return sc


def shot(sc, name, loc, tgt, lens=22):
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = lens; cam.location = r2b(loc)
    d = r2b(tgt) - r2b(loc); cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, 'Hall_%s.png' % name); bpy.ops.render.render(write_still=True)
    print('SHOT', sc.render.filepath)


sc = scene()
SHOTS = {'spawn': ((-3, 5.5, -27), (0, 7, 0)), 'close': ((-11, 5.5, -11), (0, 3.5, 0)),
         'gallery': ((11, 21.5, -11), (0, 8, 1)), 'up': ((2.5, 5.0, -9), (0, 40, 0)), 'side': ((22, 5.5, -16), (0, 5, 0))}
for a in A: shot(sc, a, *SHOTS[a])
