# Blackwell zone dressing + special structures (everything except the Z1 hall, which is bw_z1). Map frame = bw_plan's.
# Each zone function returns a list of bw_place Items; ALL_ZONES maps a zone id to its function.
from bw_kit import *
import bw_plan as PN, bw_shell as SH, bw_hall as H
import bw_props_a as A, bw_props_b as Bp, bw_props_c as C, bw_hall_props as HP
from bw_place import *
import math, random

F2 = PN.F2
GY = -0.25                     # ground top outside (bw_shell.ground)
LIGHTS = []                    # (glow kind, (x, y, z)) for previews; the game regrades by fixture name


def inner(rid):
    r = PN.ROOM[rid]; return r[1] + 1, r[2] - 1, r[3] + 1, r[4] - 1, PN.yfloor(r), PN.ybox(r)[1]


def woff(rid):
    return {'panel': .14, 'tile': .09, 'brick': .09, 'paint': .05, 'quilt': .32}[SH.STY[PN.ROOM[rid][7]]['low'][3]]


def onw(rid, w, a, y=0.0, d=None):
    """point on room rid's wall w (S/N/W/E), along a (world x for S/N, world z for W/E), y above the floor, d into the room.
    Default d: on the dado / tile face when the item starts inside the low zone, on the plaster above it"""
    r = PN.ROOM[rid]; sd = SH.Side(r, w)
    if d is None: d = woff(rid) if y < SH.STY[r[7]]['low'][2] - .05 else .01
    p = sd.p(a, PN.yfloor(r) + y, d); return (p.x, p.y, p.z)


def flush(P):
    """shift a prop so its back (local +z max) sits on z 0, the wall plane wall() expects"""
    zs = [v[2] for v in P.solid.V]
    if zs and abs(max(zs)) > .01: placed(P, (0, 0, -max(zs)))
    return P


def scaled(P, k):
    for mb in [P.solid] + list(P.glow.values()): mb.V = [(v[0] * k, v[1] * k, v[2] * k) for v in mb.V]
    return P


def debris(P, loc, note=''):
    """a rubble / board door hook resting on the floor (kind 'door': open on walk routes, its own hook in the export)"""
    it = loose(P, loc, (0, 0, 0), note); it.kind = 'door'; return it


def W(P, rid, w, a, y=0.0, d=None, note=''): return wall(flush(P), onw(rid, w, a, y, d), w, note)


def lamp_row(rid, kind, step=13.0, off=0.0, axis=None, seed=0):
    """ceiling fixtures down the middle of a room (or along `axis` line), one light point each"""
    x0, x1, z0, z1, y, hi = inner(rid); out = []
    along_x = (x1 - x0) >= (z1 - z0) if axis is None else axis == 'x'
    L = (x1 - x0) if along_x else (z1 - z0); n = max(1, int(L / step))
    for k in range(n):
        t = (k + .5) / n
        x = x0 + (x1 - x0) * t if along_x else (x0 + x1) / 2 + off
        z = (z0 + z1) / 2 + off if along_x else z0 + (z1 - z0) * t
        r = PN.ROOM[rid]
        if isinstance(r[5], tuple): hi = PN.yfloor(r, z) + r[6]
        if isinstance(r[5], tuple): hi -= .35                         # sloped ceiling: keep the fixture's top under it
        elif r[6] <= 20 and max(x1 - x0, z1 - z0) > 30 and min(x1 - x0, z1 - z0) < 14:   # plain beams every 12: hang between
            if along_x: x = x0 + 6 + 12 * max(0, min(int((x - x0) / 12), int((x1 - x0) / 12) - 1))
            else: z = z0 + 6 + 12 * max(0, min(int((z - z0) / 12), int((z1 - z0) / 12) - 1))
        if r[6] > 20:                                                 # coffered ceiling: hang in the middle of a cell
            x = x0 + 4 + 8 * max(0, min(int((x - x0) / 8), int((x1 - x0) / 8) - 1))
            z = z0 + 4 + 8 * max(0, min(int((z - z0) / 8), int((z1 - z0) / 8) - 1))
        if kind == 'pendant': P = A.pendant_globe(3.0); gk, gy = 'pendant', hi - 2.8; hi -= .25
        elif kind == 'bulk': P = A.bulkhead(); gk, gy = 'bulk', hi - .5
        elif kind == 'bare': P = A.bare_bulb(2.4, seed + k); gk, gy = 'bare', hi - 2.4
        elif kind == 'tube': P = A.tube_batten(1 if (k + seed) % 3 == 2 else 0); gk, gy = 'tube', hi - 1.2
        out.append(Item(P, 'hang', (x, hi, z), (0, 0 if along_x else 90, 0)))
        LIGHTS.append((gk, (x, gy - .6, z)))
    return out


# ------------------------------------------------------------------ Z1 workshop (the Gunsmith by spawn)
def z1_workshop():
    it = []
    it.append(W(A.workbench(), 'work', 'W', -18, 0, .4, 'Gunsmith + key jig'))
    it.append(W(A.pegboard(0), 'work', 'W', -18, 4.9))   # above the vice + bench clutter
    it.append(hang(A.work_light(), (-58.5, 14, -18))); LIGHTS.append(('amber', (-58.5, 11.2, -18)))
    it.append(W(A.parts_shelf(0), 'work', 'S', -57.5))
    it.append(W(A.parts_shelf(1), 'work', 'N', -57.0))
    it.append(W(A.lockers(4, 2), 'work', 'E', -10.0))
    it.append(prop(A.wood_chair(3), (-55.0, 0, -14.5), 70))
    it.append(W(A.parts_shelf(5), 'work', 'W', -10.0))
    it.append(W(A.filing_cabinet(9), 'work', 'E', -29.0)); it.append(W(A.filing_cabinet(10), 'work', 'E', -27.2))
    it.append(prop(A.desk(9), (-42.5, 0, -28.6), 0)); it.append(prop(A.wood_chair(5), (-42.5, 0, -26.2), 180))
    it.append(loose(HP.paper_drift(11), (-47, 0, -10), (0, 0, 0)))
    it.append(Item(flush(C.planks(1, 7.2, 7.4)), 'door', onw('work', 'S', -49, 2.8, .35), (0, YAW['S'], 0), 'zombie window boards (hook)'))
    it += lamp_row('work', 'bare', 30, seed=2)
    return it


# ------------------------------------------------------------------ Z2 east wing
def z2_east():
    it = []
    # Admissions corridor: pendant globes, waiting benches, the survivors' barricade, toppled wheelchairs + gurney
    it += lamp_row('adm', 'pendant', 16)
    for k, x in enumerate((44, 114)):
        it.append(W(HP.bench(10 + k), 'adm', 'N' if k % 2 else 'S', x))
    it.append(loose(C.barricade(1, 9.0), (73.5, 0, -4.3), (0, 0, 0), 'survivors barricade against the S wall (7+ clear)'))
    it.append(loose(HP.wheelchair(3), (108.5, 0, 30), (0, 30, 80)))   # tipped in the staff room (in the corridor it left < 7 clear)
    it.append(loose(HP.paper_drift(7), (90, 0, -8), (0, 0, 0)))
    # Day room: the fireplace island (loop), armchairs, card tables, piano, TV, bookcase
    for yaw in (0, 180): it.append(prop(A.fireplace(), (63, 0, 17), yaw))
    for k, (x, z, yaw) in enumerate(((52, 8, 30), (56, 4, -20), (74, 9, 160), (73, 27, 200), (50, 28, 120))):
        it.append(prop(A.armchair(k), (x, 0, z), yaw))
    for k, (x, z) in enumerate(((44, 3), (82, 28))):
        it.append(prop(A.card_table(k), (x, 0, z), 15 * k))
        it.append(prop(A.wood_chair(k), (x - 2.6, 0, z), 90)); it.append(loose(A.wood_chair(k + 5), (x + 2.8, 0, z + .5), (0, 30, 88)))
    it.append(W(A.upright_piano(), 'day', 'W', 26, 0, .1))
    it.append(W(A.old_tv(), 'day', 'E', 8))
    it.append(W(A.bookcase(3), 'day', 'N', 46))
    it.append(W(HP.radiator(10), 'day', 'S', 46))
    it += lamp_row('day', 'pendant', 18, off=-8) + lamp_row('day', 'pendant', 18, off=8)
    # Sun porch: moonlight, broken wicker (armchairs), a wheelchair, the debris door to the garden
    it.append(prop(A.armchair(7), (46, 0, -26), 160)); it.append(loose(A.armchair(8), (70, 0, -20), (0, 40, -85)))
    it.append(prop(HP.wheelchair(5), (82, 0, -28), 30))
    it.append(prop(A.card_table(4), (54, 0, -20), 0))
    it.append(debris(Bp.rubble(4, 3.2, .5), (60, 0, -33.2), 'garden debris door (hook)'))
    # Pharmacy: dispensary shelving, the caged counter, spilled bottles
    for z in (-30, -20): it.append(W(A.pharmacy_shelf(z), 'pharm', 'W', z))
    it.append(prop(A.dispensary_counter(), (99, 0, -25), -90))
    it.append(loose(A.pill_spill(1), (107, 0, -21), (0, 0, 0)))
    it.append(prop(A.med_cart(2), (110, 0, -31), 20))
    it += lamp_row('pharm', 'tube', 12, axis='z', off=4)
    # Records: filing cabinets wall, catalogue, desk
    for k in range(8): it.append(W(A.filing_cabinet(k, 4, 2 if k == 5 else -1), 'rec', 'E', -33 + k * 2.0))
    it.append(prop(A.card_catalogue(), (126, 0, -26), 90))
    it.append(prop(A.desk(1), (121, 0, -31), 0)); it.append(prop(A.office_chair(1), (121, 0, -28.6), 180))
    it.append(loose(HP.paper_drift(8), (126, 0, -19), (0, 0, 0)))
    it += lamp_row('rec', 'pendant', 30)
    # Pharmacy corridor: tubes, a med cart
    it += lamp_row('phx', 'tube', 12)
    # Staff room: lockers, table + chairs, armchairs
    for x in (110, 118): it.append(W(A.lockers(5, x), 'staff', 'N', x))
    it.append(prop(A.card_table(6), (124, 0, 14), 0))
    for k, (dx, dz, yaw) in enumerate(((-2.6, 0, 90), (2.6, 0, -90), (0, 2.6, 180))): it.append(prop(A.wood_chair(20 + k), (124 + dx, 0, 14 + dz), yaw))
    it.append(prop(A.armchair(11), (134, 0, 28), 210)); it.append(W(A.old_tv(), 'staff', 'E', 6))
    it.append(prop(A.card_table(1), (112, 0, 22), 15))
    for k, (dx, dz, yaw) in enumerate(((-2.6, 0, 90), (2.6, .4, -80), (0, -2.6, 0))): it.append(prop(A.wood_chair(41 if k % 2 else 5), (112 + dx, 0, 22 + dz), yaw))
    it.append(prop(A.armchair(8), (130, 0, 10), 250)); it.append(prop(A.armchair(0), (128, 0, 22), 200))
    for k, z in enumerate((6, 8)): it.append(W(A.filing_cabinet(k), 'staff', 'W', z))
    it.append(W(HP.notice_board(1), 'staff', 'W', 22, 4.2, .005))
    it.append(loose(HP.paper_drift(12), (118, 0, 26.5), (0, 0, 0)))
    it += lamp_row('staff', 'pendant', 18)
    return it


def z2_chapel():
    """the chapel: pews facing the altar (south), the east stair up to the organ loft at the north end"""
    it = []; x0, x1, z0, z1, y, hi = inner('chapel')
    P = Prop('ChapelLoft')
    P.add(at(box((x1 - x0, 1.4, z1 - 28), 0), ((x0 + x1) / 2, F2 - .7, (28 + z1) / 2)), SH.sh('oak', .4))
    P.add(quad(x1 - x0, z1 - 28, 'y', F2 + .005, (x0 + x1) / 2, (28 + z1) / 2), SH.sh('oak', .34))
    H._edge(P, (x0, 28), (x1 - 12.4, 28), F2, cheap=True)        # loft front rail (stair arrives at x 157..169)
    for x in (x0 + 6, (x0 + x1) / 2 - 3, x1 - 13): H.column(P, (x, 0, 28.6), F2 - 1.4 - 1)
    H._flight(P, x1 - 12, x1, 4, 28, 0, F2, 24, rail_sides=(-1,), cheap=True)
    it.append(static(P))
    it.append(prop(A.altar(), ((x0 + x1) / 2 - 3, 0, z0 + 5), 0, 'Mystery Box home'))
    for k in range(5):
        z = z0 + 13 + k * 4.4
        it.append(prop(A.pew(k, 8), (150, 0, z), 0)); it.append(prop(A.pew(k + 9, 8), (162, 0, z), 0))
    it.append(loose(A.pew(20, 8), (150, 0, z0 + 40), (0, 25, 80), 'toppled pew'))
    it.append(prop(scaled(A.organ(), .78), (159, F2, z1 - 3.4), 0))
    for z in (-24, -4, 16): it.append(hang(A.pendant_globe(9.0), ((x0 + x1) / 2 - 3, hi, z))); LIGHTS.append(('pendant', ((x0 + x1) / 2 - 3, hi - 9, z)))
    return it


# ------------------------------------------------------------------ Z3 garden + front drive
def z3_garden():
    it = []; gx0, gx1, gz0, gz1 = PN.GARDEN; cx, cz = (gx0 + 10 + gx1) / 2, (gz0 + gz1) / 2       # cross centred east of the hall strip
    # W run: 0.9 west of the line so its end pier (1.3) clears the hall side door jamb (x 26.5), and running up to the
    # facade plinth (pier face z -33.1) - a gap there let players walk round both the door and the gate (review r5)
    for (x, z, L, rot) in ((gx0 - .9, (gz0 - 1 - 34.4) / 2, -34.4 - gz0 + 1, 90),
                          ((gx0 + 93.7) / 2, gz0, 93.7 - gx0 + 1, 0), ((106.3 + gx1) / 2, gz0, gx1 - 106.3 + 1, 0), (gx1, (gz0 + gz1) / 2, gz1 - gz0 + 2, 90)):
        wl = C.garden_wall(L, 12, int(L + x)); placed(wl, (x, GY, z), (0, rot, 0)); it.append(static(wl))
    gate = C.iron_gate(8, 10); it.append(Item(gate, 'door', (100, GY, gz0), (0, 180, 0), 'boarded gate: zombies climb over (spawn behind)'))
    # gravel cross + perimeter walk, hedges in the four beds, fountain loop at the centre
    it.append(prop(C.gravel_path(gx1 - 3 - 38, 6, 1), ((38 + gx1 - 3) / 2, GY, cz)))
    it.append(Item(C.gravel_path(gz1 - gz0 - 4, 6, 2), 'prop', (cx, GY, cz), (0, 90, 0)))
    it.append(prop(C.fountain(), (cx, GY, cz), 0, 'loop island'))
    rng = random.Random(12)
    for sx in (-1, 1):
        for sz in (-1, 1):
            bx_, bz = cx + sx * 26, cz + sz * 14
            if sx > 0 and sz < 0: continue                                     # the gazebo stands in the SE bed
            for k, (dx, dz, L, yaw) in enumerate(((0, -sz * 7, 26, 0), (0, sz * 6, 26, 0), (-sx * 12, -sz * .5, 9.4, 90))):   # U: the end piece fits between
                it.append(prop(C.hedge(L, 4.0, 3.0, 10 * (sx + 2) + sz + k), (bx_ + dx, GY, bz + dz), yaw))
    it.append(prop(C.gazebo(), (cx + 26, GY, cz - 14), 0, 'Mystery Box spot'))
    it.append(prop(C.colonnade(30), (gx0 + 1.8, GY, -64), -90, 'perk under the colonnade (W garden wall)'))
    for k, (x, z, yaw) in enumerate(((cx - 9, cz + 6, -56), (cx + 9, cz - 6, 124), (120, gz1 - 3.4, 0), (42, -60, -90))):
        it.append(prop(C.iron_bench(k), (x, GY, z), yaw))
    for k, (x, z) in enumerate(((cx - 6, cz + 6), (cx + 6, cz - 6), (gx0 + 6, gz1 - 6), (gx1 - 6, gz1 - 6), (gx1 - 6, gz0 + 30))):
        it.append(prop(C.gas_lamp(), (x, GY, z))); LIGHTS.append(('pendant', (x, 10, z)))
    it.append(prop(C.dead_tree(3, 18), (gx1 - 18, GY, gz1 - 18))); it.append(prop(C.dead_tree(5, 15), (44, GY, -80)))
    return it


def front_drive():
    it = []
    P = Prop('FrontPorch')                          # porch under the Warden's office: columns, floor, steps
    P.add(at(box((26, .6, 14), .05), (0, -.3, -39)), SH.STONE(.6))
    it.append(static(P))
    for x in (-11, 11):
        for z in (-44.6, -38.5): it.append(prop(C.porch_column(14.7), (x, 0, z)))   # whole base on the porch slab, capital under the room above
    D = Prop('Drive'); D.add(quad(22, 104, 'y', -.15, 0, -98),   # runs up to the porch slab
     S('concrete', base=.5, up=0, jit=.04)); it.append(static(D))
    for x in (-15, 15): it.append(prop(C.drive_pillar(), (x, GY, -150)))
    for s in (-1, 1):
        for k in range(4): it.append(prop(C.iron_fence(20, 8, k), (s * (27 + k * 20), GY, -150)))
    for k, (x, z) in enumerate(((-60, -70), (55, -110), (-110, -120))): it.append(prop(C.dead_tree(10 + k, 16 + k), (x, GY, z)))
    for k, (x, z, h) in enumerate(((84, -101, 38), (122, -104, 36), (103, -113, 32))): it.append(prop(C.dead_tree(20 + k, h), (x, GY, z)))   # layered, tall: crowns over the garden's S wall + behind the gate
    for k, x in enumerate((-30, 30)): it.append(prop(C.gas_lamp(), (x, GY, -60))); LIGHTS.append(('pendant', (x, 10, -60)))
    return it


# ------------------------------------------------------------------ Z4 Ward A (Floor 2)
def z4_wardA():
    it = []
    it += lamp_row('wardA', 'tube', 16, seed=1)
    # the corridor stays clear: walls take 1.25 of its 12, so even a gurney left < 7 (the Orderly's straight)
    it.append(prop(A.iv_stand(1), (66, F2, -4.5)))
    for rid in ('ra1', 'ra2', 'ra3', 'ra4'):
        x0, x1, z0, z1, y, hi = inner(rid); cx = (x0 + x1) / 2
        it.append(prop(A.iron_bed(len(rid) * 7 + int(x0) % 13), (cx - 3.5, F2, z0 + 3.7), 180))
        it.append(prop(A.bedside_cabinet(1), (cx - 6.2, F2, z0 + 1.2), 180))
        if x1 - x0 > 18: it.append(prop(A.iron_bed(int(x0) % 17 + 1, False), (cx + 4.5, F2, z0 + 3.7), 180)); it.append(prop(A.curtain_screen(2), (cx + .6, F2, z0 + 4.2), 90))
        it += lamp_row(rid, 'tube', 40, seed=len(rid) % 3)
    for rid in ('ra5', 'ra6', 'ra7', 'ra8'):
        x0, x1, z0, z1, y, hi = inner(rid); n = 2 if x1 - x0 > 20 else 1
        for row in range(2 if rid in ('ra5', 'ra6') else 1):
            for k in range(n):
                x = x0 + (k + .5) * (x1 - x0) / n; z = z0 + 10 + row * 14
                it.append(prop(A.iron_bed(row * 7 + k + int(x0), (row + k) % 2 == 0), (x0 + 3.7, F2, z0 + 8 + row * 12 + k * 6), -90))
        it.append(prop(A.bedside_cabinet(2), (x0 + .9, F2, z0 + 11), -90))
        it.append(prop(A.iv_stand(3), (x0 + 9, F2, z0 + 20)))
        it += lamp_row(rid, 'tube', 14, seed=int(x0))
    # the bay is open 22 wide onto Ward A: the loop runs round the station and back through the corridor (review 2026-12-09)
    it.append(prop(A.nurses_station(), (96, F2, -22.8), 0, 'perk at the nurses station; loop island off the Ward A corridor'))
    it.append(prop(A.office_chair(4), (96, F2, -22.8), 40))     # no cart in the bay: the loop's corners stay 7 wide
    it += lamp_row('nurse', 'tube', 20, axis='x', off=-9, seed=2)
    it += lamp_row('slx', 'tube', 14, seed=3)
    it.append(W(Bp.scrub_sink(2), 'slx', 'E', 14))
    return it


# ------------------------------------------------------------------ Z5 Isolation (Floor 1 west)
def z5_iso():
    it = []
    it += lamp_row('iso', 'bulk', 14)
    it.append(Item(Bp.security_gate(10, 11, 7.4), 'prop', (-102, 0, 2), (0, -90, 0), 'security gate, one leaf swung open (7.4 clear)'))
    for i in range(6):                                                       # padded cells: canvas mattress, straps, a bulb
        rid = 'cellS%d' % i; x0, x1, z0, z1, y, hi = inner(rid)
        if i != 5: it.append(loose(_mattress(i), ((x0 + x1) / 2, 0, z0 + 6), (0, 12 * (i % 3) - 12, 0)))
        it.append(Item(Bp.cell_door(i, 0), 'door', ((x0 + x1) / 2, 0, -4.0), (0, 180, 0), 'cell door: bursts at round start (spawn)'))
        it.append(hang(A.bulkhead(), ((x0 + x1) / 2, hi, (z0 + z1) / 2))); LIGHTS.append(('bulk', ((x0 + x1) / 2, hi - .8, (z0 + z1) / 2)))
    it.append(loose(Bp.rubble(7, 3.0, .6), (-66, 0, -24), (0, 0, 0), 'rubble under the Ward B floor hole'))
    for rid in ('cellN1', 'cellN2'):
        x0, x1, z0, z1, y, hi = inner(rid)
        for k, bxx in enumerate((-104, -84)): it.append(prop(A.iron_bed(60 + k + len(rid), False), (bxx, 0, (z0 + z1) / 2), 0))
        it.append(hang(A.bulkhead(), ((x0 + x1) / 2, hi, (z0 + z1) / 2))); LIGHTS.append(('bulk', ((x0 + x1) / 2, hi - .8, (z0 + z1) / 2)))
    for k, (x, z) in enumerate(((-92, 8), (-74, 26))):
        it.append(Item(Bp.cell_door(10 + k, 0), 'door', (x, 0, z), (0, 0 if k == 0 else -90, 0), 'cell door (spawn)'))
    it.append(prop(A.wood_chair(40), (-64, 0, 14), -90))
    # bathroom: tubs + basins; hydrotherapy: covered tubs, control panels, pipes
    it.append(prop(Bp.hydro_tub(1, False), (-56, 0, 22), 0)); it.append(prop(Bp.hydro_tub(2, False), (-44, 0, 22), 0))
    it.append(W(Bp.scrub_sink(3), 'bath', 'N', -49))
    it += lamp_row('bath', 'bulk', 30)
    for k in range(3): it.append(prop(Bp.hydro_tub(3 + k, True), (-122, 0, -22 + k * 14), 90))
    for z in (-24, 14): it.append(W(Bp.control_panel(), 'hydro', 'E', z))
    it.append(hang(Bp.pipe_run(22, 1), (-127, 14, 26), 90))   # clear of the bulkhead row
    it += lamp_row('hydro', 'bulk', 18)
    it.append(debris(Bp.rubble(9, 3.0, .5), (-122, 0, 33.4), 'steam tunnel debris door (hook)'))
    return it


def _mattress(i):
    P = Prop('CellMattress_s%d' % i); rng = random.Random(i)
    P.add(at(box((3.2, .5, 6.4), .15), (0, .25, 0)), A.CANV(.6, i))
    for z in (-1.8, 0, 1.8): P.add(at(box((3.6, .12, .35), .03), (0, .52, z)), A.CANV(.42))
    return P


# ------------------------------------------------------------------ Z6 theatre, rear corridors, kitchen, laundry, offices
def z6_theatre():
    it = []; x0, x1, z0, z1, y, hi = inner('theatre')
    G = Prop('TheatreGallery'); arm = 8.0; GY = F2
    for (a0, a1, c0, c1) in ((x0, x0 + arm, z0, z1), (x1 - arm, x1, z0, z1), (x0 + arm, x1 - arm, z1 - arm, z1)):
        G.add(at(box((a1 - a0, 1.4, c1 - c0), 0), ((a0 + a1) / 2, GY - .7, (c0 + c1) / 2)), SH.sh('plaster', .5))
        G.add(quad(a1 - a0, c1 - c0, 'y', GY + .005, (a0 + a1) / 2, (c0 + c1) / 2), SH.sh('terrazzo', .46))
    xa, xb, zf = x0 + arm, x1 - arm, z1 - arm
    H._edge(G, (xa, z0 + .2), (xa, zf), GY, cheap=True); H._edge(G, (xb, z0 + .2), (xb, zf), GY, cheap=True)
    H._edge(G, (xa, zf), (-21, zf), GY, cheap=True); H._edge(G, (-9, zf), (9, zf), GY, cheap=True); H._edge(G, (21, zf), (xb, zf), GY, cheap=True)
    for z in (z0 + 10, z0 + 24, z0 + 38):
        for x in (xa, xb): H.column(G, (x, 0, z), GY - 1.4 - 1)
    for s in (-1, 1):                                                         # two pit stairs up to the north gallery
        xa_, xb_ = (9, 21) if s > 0 else (-21, -9)
        H._flight(G, xa_, xb_, zf - 24, zf, 0, GY, 24, rail_sides=(-1, 1), cheap=True)
    it.append(static(G))
    it.append(prop(Bp.operating_table(), (0, 0, 64), 0, 'Head Doctor arena centre'))
    R = Prop('LampRod'); R.add(at(cyl(.2, hi - 12.0, 8), (0, 12.0, 64)), A.STEEL(.5)); it.append(static(R))
    it.append(hang(Bp.surgical_lamp(), (0, 12.0, 64), 90)); LIGHTS.append(('surgical', (1.6, 7.0, 64)))
    for k, (x, z, yaw) in enumerate(((-6, 60, 20), (6, 70, -30))): it.append(prop(Bp.instrument_trolley(k), (x, 0, z), yaw))
    for s in (-1, 1):
        for k in range(2): it.append(prop(HP.bench(40 + k + s), (s * (x1 - 2.2), GY, z0 + 10 + k * 14), 90 * s))
    for z in (z0 + 8, z0 + 30): LIGHTS.append(('bulk', (0, 22, z)))
    it += [Item(A.bulkhead(), 'hang', (x, hi - 1.6, z)) for x in (-20, 20) for z in (60, 84)]
    return it


def z6_service():
    it = []
    it += lamp_row('rear', 'bare', 15, seed=5)
    for k, x in enumerate(range(-66, 136, 28)):
        if -40 < x < 40 and k % 2: continue
        it.append(hang(Bp.pipe_run(12, k, 3), (x, 14, 45.3)))
    for k, x in enumerate((52, 108)): it.append(W(A.lockers(4, (2, 9)[k], shut=True), 'rear', 'S', x))      # staff lockers (carts left < 7)
    it.append(W(HP.notice_board(1), 'rear', 'S', 40, 4.2, .005))
    for x in (-54, 126): it.append(W(HP.radiator(10), 'rear', 'N', x))
    it.append(loose(HP.paper_drift(9), (10, 0, 42), (0, 0, 0)))
    for k, x in enumerate((6, 8.2, 78)): it.append(W(A.filing_cabinet(4 if k < 2 else 7), 'rear', 'N', x))
    it.append(prop(_bucket(1), (36, 0, 45.5))); it.append(loose(HP.paper_drift(10), (72, 0, 44), (0, 0, 0)))
    # laundry: washers along the north wall, the mangle, carts, pipes
    for k, x in enumerate((44, 54, 64)): it.append(prop(Bp.washer(), (x, 0, 80.2), 0))
    it.append(prop(Bp.mangle(), (58, 0, 62), 0)); it.append(prop(Bp.laundry_cart(9), (72, 0, 55), 30)); it.append(prop(Bp.laundry_cart(10), (46, 0, 56), -15))
    it += lamp_row('laundry', 'bare', 16, seed=7) + lamp_row('lpassA', 'bare', 12, off=-1.2, seed=8) + lamp_row('lpassB', 'bare', 12, off=-1.2, seed=9)
    it.append(hang(Bp.pipe_run(32, 4, 2), (89.0, 14, 66), 90)); it.append(hang(Bp.pipe_run(44, 5, 2), (116, 14, 89.0)))
    # kitchen: range island loop, prep tables, pots
    it.append(prop(Bp.range_island(), (116, 0, 66), 0, 'loop island'))
    it.append(prop(Bp.prep_table(1), (100, 0, 54), 0)); it.append(prop(Bp.prep_table(2), (132, 0, 78), 90))
    it.append(W(A.parts_shelf(4), 'kitchen', 'N', 104))
    it += lamp_row('kitchen', 'tube', 24, axis='x', off=-10, seed=4) + lamp_row('kitchen', 'tube', 24, axis='x', off=10, seed=5)
    # scrub room
    it.append(W(Bp.scrub_sink(3), 'scrub', 'S', -49));   # the N wall is glazed it.append(prop(Bp.instrument_trolley(5), (-44, 0, 80), 30))
    it.append(W(A.lockers(4, 9), 'scrub', 'W', 78, 0)); it += lamp_row('scrub', 'tube', 30)
    # west stair (dog-leg 12 wide): flight A up east side, landing at the back, flight B up west side to the Floor 2 door
    S_ = Prop('WestStair'); wx0, wx1, wz0, wz1, wy, whi = inner('wstair')
    H._flight(S_, -49, wx1, wz0, 61, 0, 8, 12, rail_sides=(), panel_sides=(), cheap=True)
    S_.add(at(box((wx1 - wx0, 8, wz1 - 61), 0), ((wx0 + wx1) / 2, 4, (61 + wz1) / 2)), SH.sh('plaster', .5))
    S_.add(quad(wx1 - wx0, wz1 - 61, 'y', 8.01, (wx0 + wx1) / 2, (61 + wz1) / 2), SH.sh('concrete', .42))
    H._flight(S_, wx0, -49, 61, wz0, 8, F2, 12, rail_sides=(1,), panel_sides=(1,), cheap=True)
    it.append(static(S_)); it += lamp_row('wstair', 'bare', 30, seed=11)
    return it


def z6_upper():
    it = []
    rng = random.Random(21); x0, x1, z0, z1, y, hi = inner('docs')
    for k, x in enumerate(range(int(x0) + 8, int(x1) - 4, 12)):          # sconces both sides, portraits between
        side = 'S' if k % 2 else 'N'
        if any(abs(x - d[0]) < 5 and abs(d[1] - (36 if side == 'S' else 48)) < 2 and d[3] == F2 for d in PN.DOORS): continue
        it.append(W(A.sconce(), 'docs', side, x, 7.0)); LIGHTS.append(('pendant', (x, F2 + 7.8, 42 + (-4.5 if side == 'S' else 4.5))))
        xp = x + 6
        if not any(abs(xp - d[0]) < 5.5 and d[3] == F2 and abs(d[1] - (36 if side == 'N' else 48)) < 2 for d in PN.DOORS) and xp < x1 - 3:
            it.append(W(A.portrait(k, 3, 4), 'docs', 'N' if side == 'S' else 'S', xp, 4.6))   # eye level, under the sconces
    for k, x in enumerate((44, 60)): it.append(W(A.bookcase(30 + k), 'library', 'N', x))
    for k, z in enumerate((60, 74)): it.append(W(A.bookcase(40 + k), 'library', 'W', z))
    it.append(prop(A.card_catalogue(), (60, F2, 58), 180)); it.append(prop(A.desk(5), (56, F2, 70), 90)); it.append(prop(A.office_chair(6), (53.4, F2, 70), -90))
    it.append(loose(A.bookcase(50, 6, 9, back=True), (49.5, F2, 64), (-88, 0, 0), 'toppled bookcase, flat on its face')); it.append(prop(HP.book_spill(1), (49.5, F2, 66.4), 180))
    for x in (46, 62):                                                   # free-standing stacks, back to back
        it.append(prop(A.bookcase(64), (x, F2, 76.92), 0)); it.append(prop(A.bookcase(67), (x, F2, 77.08), 180))
    it += lamp_row('library', 'pendant', 16)
    for rid in ('off1', 'off2', 'headdoc'):
        x0, x1, z0, z1, y, hi = inner(rid); cx = (x0 + x1) / 2; s = len(rid)
        it.append(prop(A.desk(s), (cx, F2, z0 + 22), 180)); it.append(prop(A.office_chair(s), (cx, F2, z0 + 24.6), 0))
        it.append(prop(A.typewriter(), (cx - 1.8, F2 + 3.0, z0 + 22.3), 160))
        it.append(W(A.bookcase(s + 60, 6, 9), rid, 'N', cx - 4.5)); it.append(W(A.filing_cabinet(s, 4), rid, 'N', cx + 3.5))
        it.append(W(A.portrait(s + 9, 3, 4), rid, 'W', z0 + 20, 7.4))   # above the 7-stud dado
        it += lamp_row(rid, 'pendant', 40)
    for k in range(3): it.append(prop(A.wood_chair(70 + k), (-56 + k * 5, F2, 92), 90))
    it.append(prop(A.desk(9), (-44, F2, 80), 90)); it += lamp_row('obsroom', 'bulk', 30)
    return it


# ------------------------------------------------------------------ Z7 Ward B (Floor 2 west, roof leak)
def z7_wardB():
    it = []
    x0, x1, z0, z1, y, hi = inner('wardB')
    it.append(hang(A.pendant_globe(3.0), (-55, hi, -8))); LIGHTS.append(('pendant', (-55, hi - 3.4, -8)))
    for k, (x, z) in enumerate(((-61, -4.0), (-50, -12.0), (-70, -12.0))):          # against the walls (7 rule)
        it.append(prop(_bucket(k), (x, F2, z))); it.append(static(_puddle((x + 1.9, F2, z + 1.0), k)))
    pass                                                       # Ward B corridor clear (7 rule)
    for rid in ('wbr1', 'wbr2', 'wbr3'):
        rx0, rx1, rz0, rz1, ry, rhi = inner(rid); n = len(rid) * 3
        it.append(prop(A.iron_bed(n + int(rx0), rid != 'wbr1'), (rx1 - 2.2, F2, (rz0 + rz1) / 2 + 1), 0))
        it.append(prop(_bucket(n), (rx0 + 4, F2, rz1 - 3))); it.append(static(_puddle((rx0 + 6.0, F2, rz1 - 4.2), n)))
        it.append(hang(A.pendant_globe(3.0), ((rx0 + rx1) / 2, rhi, (rz0 + rz1) / 2)))
    it.append(loose(Bp.rubble(11, 2.4, .35), (-60.6, F2, -28.6), (0, 0, 0), 'SE edge of the floor hole, clear of the bed'))
    for k, z in enumerate((24, 31)): it.append(W(A.parts_shelf(30 + k), 'wbr4', 'W', z))
    it.append(prop(Bp.laundry_cart(30), (-50, F2, 28), 40))
    it += lamp_row('wx', 'pendant', 40)
    return it


def _bucket(seed):
    P = Prop('Bucket_s%d' % seed)
    P.add(at(lathe([(0, 0), (.6, 0), (.75, 1.3), (.72, 1.35)], 10), (0, 0, 0)), S('steel', base=.48, up=.2, jit=.04, seed=seed), True)
    P.add(at(cyl(.62, .02, 10), (0, .9, 0)), S('glass', base=.25, up=0))
    P.add(tube([V(-.72, 1.3, 0), V(0, 2.0, 0), V(.72, 1.3, 0)], .03, 3, False, False), S('iron', base=.3))
    return P


def _puddle(c, seed):
    P = Prop('Puddle_s%d' % seed); rng = random.Random(seed); n = 10; r = rng.uniform(1.0, 2.0)
    bm = bmesh.new(); cc = bm.verts.new((c[0], c[1] + .012, c[2]))
    ring = [bm.verts.new((c[0] + math.cos(t) * r * rng.uniform(.6, 1), c[1] + .012, c[2] + math.sin(t) * r * rng.uniform(.6, 1))) for t in [i * math.tau / n for i in range(n)]]
    for i in range(n):
        f = bm.faces.new((cc, ring[i], ring[(i + 1) % n])); f.normal_update()
        if f.normal.y < 0: f.normal_flip()
    P.add(bm, S('glass', base=.22, up=0, jit=0)); return P


# ------------------------------------------------------------------ Vault Cell suite + observation
def vc_suite():
    it = []; x0, x1, z0, z1, y, hi = inner('suite'); cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    it.append(prop(Bp.vault_plinth(), (cx, 0, cz), 0, 'Vault Cell stands on top (machine hook)'))
    it.append(W(Bp.switchboard(12), 'suite', 'W', cz))
    it.append(prop(Bp.transformer_cage(), (x0 + 5, 0, z1 - 5), 90))
    it.append(prop(Bp.treatment_couch(), (x1 - 8, 0, z0 + 12), 0)); it.append(prop(Bp.ect_cart(), (x0 + 10, 0, z0 + 8), 200))
    it.append(static(Bp.cable_run([(x0 + .5, 11.5, cz - 4), (x0 + .5, 11.5, z0 + 4), (cx - 4, 11.5, z0 + .5)])))
    it.append(static(Bp.cable_run([(x0 + .5, 11.0, cz + 4), (x0 + .5, 11.0, z1 - 10), (x0 + 5, 11.0, z1 - 8)])))
    return it


# ------------------------------------------------------------------ Z8 morgue + generator, chute, steam tunnel
def z8_morgue():
    it = []; x0, x1, z0, z1, y, hi = inner('morgue'); BS = PN.BS
    for x in (-4, 14): it.append(W(Bp.drawer_bank(4, 3), 'morgue', 'S', x, 0, .1))
    for k, (x, z) in enumerate(((2, 72), (14, 72), (26, 72), (-10, 86))): it.append(prop(Bp.autopsy_table(), (x, BS, z), 0 if k % 2 else 180))
    it.append(prop(Bp.instrument_trolley(8), (20, BS, 82), 40)); it.append(prop(A.gurney(9), (28, BS, 92), 10))
    it += lamp_row('morgue', 'tube', 22, axis='x', off=-12, seed=1) + lamp_row('morgue', 'tube', 22, axis='x', off=12, seed=2)
    # the stair down to Sub-Level B (hatch hook at the top until the R15 boss opens it), rails round the hole
    St = Prop('SubBStair')
    H._flight(St, -30, -18, 98, 56, PN.SB, BS, 42, rail_sides=(-1, 1), solid=True, base=PN.SB, panel_sides=(), cheap=True)
    H._edge(St, (-18, 56), (-18, 98), BS, fascia=False, cheap=True); H._edge(St, (-30, 56), (-30, 98), BS, fascia=False, cheap=True); H._edge(St, (-30, 98), (-18, 98), BS, fascia=False, cheap=True)
    it.append(static(St))
    it.append(debris(Bp.rubble(14, 3.0, .4), (-24, BS, 53.0), 'Sub-Level B hatch (hook) sits here'))
    # generator room
    gx0, gx1, gz0, gz1, gy, ghi = inner('gen')
    it.append(prop(Bp.generator(), (50, BS, 64), 180, 'generator 2000: power switch + fuse slots (hooks)'))
    it.append(prop(Bp.day_tank(), (58, BS, 52), 90))
    it.append(hang(Bp.pipe_run(20, 6, 2), (49, ghi, 70.5)))
    it += lamp_row('gen', 'bare', 30, seed=3)
    for rid in ('chA', 'chL', 'chB', 'stB', 'stA'): it += lamp_row(rid, 'bulk', 14, seed=len(rid))
    sx0, sx1, sz0, sz1, sy, shi = inner('stB')                          # the steam tunnel: its pipes, along the S wall
    it.append(hang(Bp.pipe_run(60, 24, 2), (-96, shi, sz1 - 1.8))); it.append(hang(Bp.pipe_run(28, 25, 2), (-51.6, shi, sz1 - 1.8)))   # tight to the ceiling: 7+ headroom
    return it


# ------------------------------------------------------------------ Z9 Sub-Level B
def z9_subb():
    it = []; x0, x1, z0, z1, y, hi = inner('subb'); SB = PN.SB
    it.append(W(Bp.vault_door(), 'subb', 'N', 0.0, 0, .1, 'vault door to Map 3 (hook)'))
    for k, z in enumerate((64, 84, 104)):
        it.append(W(Bp.cell_gate(10, 12, k), 'subb', 'E', z, 0, .4))
        if z > 70: it.append(W(Bp.cell_gate(10, 12, k + 5), 'subb', 'W', z, 0, .4))
    P = Prop('SubBPillars')
    for x in (-12, 12):
        for z in (70, 96):
            P.add(at(box((3.5, hi - y, 3.5), .1), (x, (y + hi) / 2, z)), SH.sh('concrete', .42))
            P.add(at(box((4.4, 1.0, 4.4), .1), (x, hi - .5, z)), SH.sh('concrete', .36))
    it.append(static(P))
    for k, x in enumerate((-6, 26)): it.append(hang(Bp.pipe_run(60, 20 + k, 3), (x, hi - 1.9, 88), 90))
    it += lamp_row('subb', 'bulk', 30, axis='z', off=2) + lamp_row('subb', 'bulk', 30, axis='z', off=20)
    for k, (x, z) in enumerate(((10, 60), (-6, 110), (30, 116))): it.append(loose(Bp.rubble(30 + k, 3.4, .4), (x, SB, z), (0, 0, 0)))
    return it


ALL_ZONES = {'Z1W': z1_workshop, 'Z2': z2_east, 'Z2C': z2_chapel, 'Z3': z3_garden, 'EXT': front_drive, 'Z4': z4_wardA,
             'Z5': z5_iso, 'Z6T': z6_theatre, 'Z6S': z6_service, 'Z6U': z6_upper, 'Z7': z7_wardB, 'VC': vc_suite,
             'Z8': z8_morgue, 'Z9': z9_subb}
