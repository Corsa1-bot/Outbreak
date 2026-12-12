# Z1 layout: the stair hall (shell + crashed elevator + reception dressing). Map frame = the hall's (origin = shaft centre).
from bw_kit import *
import bw_elev as E
import bw_hall as H
import bw_hall_props as HP
from bw_place import *

LAMPS = [('S', 6.0, 9.0), ('W', -6, 9.0), ('E', -1, 9.0), ('N', -12, 19.0), ('S', -24, H.F2 + 8)]


def on_wall(w, a, y, d=0.0):
    p = H.wp(w, a, y, d); return (p.x, p.y, p.z)


def leaves(w, a0, a1, s, h, seed=0):
    """preview stand-in for a door hook: oak double door, wired-glass upper panes, push plates (back on z 0)"""
    P = Prop('Leaves_%s_%d' % (w, seed)); wd = (a1 - a0) / 2
    for k, sx in enumerate((-1, 1)):
        x = sx * wd / 2
        P.add(at(box((wd - .1, h - s, .25), .03), (x, (h - s) / 2, 0)), S('oak', base=.38, seed=k))
        P.add(at(box((wd - .9, (h - s) * .38, .05), 0), (x, (h - s) * .66, -.14)), S('glass', base=.3, up=0))
        P.add(at(box((wd - .7, (h - s) * .3, .06), .02), (x, (h - s) * .22, -.14)), S('oak', base=.5, seed=k + 3))
        P.add(at(box((.25, 1.2, .05), 0), (x - sx * (wd / 2 - .5), (h - s) * .48, -.16)), S('brass', base=.5))
    return P


def build():
    it = [static(E.elev_shaft()), static(E.elev_car())]
    for fn in (H.hall_walls, H.hall_floor, H.hall_slabs, H.hall_columns, H.grand_stair, H.hall_ceiling):   # one stairway (2026-12-12): no collapsed / broken flights
        it.append(static(fn()))
    for k, (w, c, wd, s, h) in enumerate(H.SEALED):          # the walled-up Floor 2 doors (closed floor), in their architraves
        it.append(wall(HP.sealed_door(wd, h - s, k), on_wall(w, c, s, 0.0), w))
    for i, (w, c, wd, s, h) in enumerate(H.DOORS):           # leaves sit inside the wall reveal (z -0.6 .. -0.35 from the face)
        if wd > 10: continue                                  # the grand arch has its own iron gate (bw_v2)
        if i: continue                                        # only the boarded front door keeps leaves (Build drops the rest)
        it.append(Item(leaves(w, c - wd / 2, c + wd / 2, s, h, i), 'door', on_wall(w, c, s, -1.0), (0, YAW[w], 0)))
    it.append(Item(HP.door_boards(), 'door', on_wall('S', 0, 0, .05), (0, YAW['S'], 0), 'front doors'))
    it.append(prop(HP.front_desk(), (-24.5, 0, -6), -90))
    it.append(prop(HP.front_desk_screen(), (-24.5, .01, -6), -90))   # screen + counter clutter, collision none (.01 up: no coplanar feet)
    it.append(wall(HP.pigeonholes(), on_wall('W', -6.5, 0, WALL_OFF), 'W'))
    it.append(wall(HP.wall_clock(), on_wall('E', 4, 5.6, .225), 'E'))
    for k, z in enumerate((-4,)):
        it.append(prop(HP.bench(k), (30.5, 0, z), 90))
    it.append(loose(HP.bench(5), (21.5, 0, -1.5), (84, 120, 0), 'toppled bench, on its back'))
    it.append(prop(HP.wheelchair(1), (17, 0, -12), 150))
    for a in (-21, -11, 11, 21):
        it.append(wall(HP.radiator(10), on_wall('S', a, 0, WALL_OFF), 'S'))   # stands on its feet off the skirting, like a real one
    for (w, a, y) in LAMPS:
        it.append(wall(HP.battery_lamp(), on_wall(w, a, y, .19 if y > 20 else 0), w))
    for k, (x, z) in enumerate(((-19, 2), (5, -12), (9, -24), (-6, -9))):
        it.append(loose(HP.paper_drift(k), (x, 0, z), (0, 0, 0)))
    return it


LIGHTS = [('amber', H.wp(w, a, y + 1.2, 1.4)) for (w, a, y) in LAMPS]
MOON = [((0, 52, H.ZB + 30), (0, 0, -4), 70000, 40)]
SHOTS = {'pit': ((7, 4.5, -11), (1, 0, -2)), 'spawn': ((-2, 5.5, -26), (0, 8, 4)), 'close': ((-12, 5.5, -11), (0, 3.5, 0)),
         'desk': ((-12, 5.5, -12), (-26, 4, 2)), 'stair': ((-14, 5.5, 4), (0, 10, 26)), 'stair2': ((8, 5.5, -2), (16, 8, 14)),
         'landing': ((-2, 13.5, 28), (16, 9, 18)), 'gallery': ((-26, 21.5, -25), (5, 9, 14)),
         'benches': ((6, 5.5, -26), (28, 3, -8)), 'broken': ((14, H.F2 + 5.5, -8), (30, 22, 12))}
DOORS = H.DOORS
# walk routes (start floor y, then (x, z) points): spawn loop round the wreck, the grand stair to both arms, the front arm
WALKS = [(0.0, (0, -26), (-14, -8), (-14, 10), (14, 10), (14, -8), (0, -26)),
         # centre flight up to the landing, across it, down the west flight; onto the collapsed east stub (dead end, capped)
         (0.0, (0, -12), (-14, -6), (-14, 10), (0, 12), (0, 30), (-16, 30), (-16, 12), (-16, 6), (-24, 6)),
         (0.0, (0, 10), (0, 30), (16, 30), (16, 24))]
