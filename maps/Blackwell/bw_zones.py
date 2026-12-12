# Blackwell zone dressing + special structures (everything except the Z1 hall, which is bw_z1). Map frame = bw_plan's.
# Each zone function returns a list of bw_place Items; ALL_ZONES maps a zone id to its function.
from bw_kit import *
import bw_plan as PN, bw_shell as SH, bw_hall as H
import bw_props_a as A, bw_props_b as Bp, bw_props_c as C, bw_hall_props as HP
import bw_v2 as V2
from bw_place import *
import math, random

F2 = PN.F2
GY = -0.25                     # ground top outside (bw_shell.ground)
LIGHTS = []                    # (glow kind, (x, y, z)) for previews; the game regrades by fixture name
# contract spots for the server (bw_build -> anchors.json -> BlackwellHooks): (name, kind, Item | (x, y, z), yaw, attrs).
# An Item resolves to the top of the prop at its centre (table / desk / cart tops); a name ending '_' is numbered per name.
SPOTS = []


def fuse(zone, where, note=''):
    """a fuse candidate (Services/Progress picks 3 per match, a different zone each, and lays the fuse on the floor at
    the point): a floor point in zones 1-5 (never the basement / Sub-Level B), clear of zombie windows, cell doors and
    ground spawns, 3 per zone"""
    SPOTS.append(('FuseSpot_', 'fuse', where, 0.0, {'Zone': zone}))
    return where


def file_spot(zone, where):
    """a patient file pickup (PDF collectible: lore files, a badge for all)"""
    SPOTS.append(('FileSpot_', 'file', where, 0.0, {'Zone': zone}))
    return where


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
    # the Gunsmith: the bench is the shared Last Stop kit, spawned at runtime by the gunsmith code (user 2026-12-11: "across
    # all maps gunsmith model needs to be same identical"). Here only the anchor: the floor point at the bench's BACK centre
    # on the west wall face, yaw 270 = the bench front faces +x (east, into the room). Its footprint stays clear: 7.5 wide
    # (z -21.75..-14.25) x 4.5 deep (x to -56.5) x 8.5 tall, plus 4+ walkable in front (x to -52.5).
    SPOTS.append(('Gunsmith', 'gunsmith', onw('work', 'W', -18.0, 0.0), 270.0, {}))
    it.append(hang(A.work_light(), (-58.5, 14, -18))); LIGHTS.append(('amber', (-58.5, 11.2, -18)))
    it.append(W(A.parts_shelf(0), 'work', 'S', -57.5))
    it.append(W(A.parts_shelf(1), 'work', 'N', -57.0))
    it.append(W(A.lockers(4, 2), 'work', 'E', -10.0))
    it.append(prop(A.wood_chair(3), (-46.0, 0, -22.0), 70))
    it.append(W(A.parts_shelf(5), 'work', 'W', -10.0))
    it.append(W(A.filing_cabinet(9), 'work', 'E', -29.0)); it.append(W(A.filing_cabinet(10), 'work', 'E', -27.2))
    it.append(prop(A.desk(9), (-44.5, 0, -28.6), 0)); it.append(prop(A.wood_chair(5), (-44.5, 0, -26.2), 180))
    it.append(loose(HP.paper_drift(11), (-47, 0, -10), (0, 0, 0)))
    fuse(1, (-40.0, 0.0, -13.0))                                   # workshop floor by the lockers (22 from the zombie window)
    # (no kit planks in the zombie window: BuildBlackwell's window hook nails its own 6 boards there; both = doubled boards)
    it += lamp_row('work', 'bare', 30, seed=2)
    return it


# ------------------------------------------------------------------ Z2 east wing
GRAFFITI = []                  # painted words for the game's Graffiti module (anchors 'graffiti'); never blood


def graf(rid, w, a, y, size, text, style='SPRAY', colour='white', slant=0, d=.06):   # never red-ish (no blood look, user rule)
    """a graffiti patch on room rid's wall w, centred at along a, y above the floor (face d off the wall: .36 on the
    padded cells' .3 quilt + its .31 seams)"""
    p = onw(rid, w, a, y, d)
    GRAFFITI.append({'name': 'Graffiti_%s_%d' % (rid, len(GRAFFITI)), 'pos': p, 'yaw': YAW[w], 'size': (size[0], size[1], .05),
                     'text': text, 'style': style, 'colour': colour, 'slant': slant})


def z2_east():
    it = []
    # Sun loggia: an open arcade onto the airing court - wicker chairs, wheelchairs, benches looking at the garden
    it += lamp_row('loggia', 'pendant', 16)
    for k, x in enumerate((56, 72, 120)): it.append(W(HP.bench(10 + k), 'loggia', 'N', x))
    for k, (x, z, yaw) in enumerate(((46, -30, 160), (66, -16, 200), (110, -28, 150), (132, -18, 210))):
        it.append(prop(A.armchair(7 + k), (x, 0, z), yaw))
    it.append(loose(A.armchair(3), (112, 0, -21), (78, 40, 0)))   # clear of the N-wall bench at 120; it.append(prop(HP.wheelchair(5), (62, 0, -27), 30))
    t = prop(A.card_table(4), (100, 0, -16), 0); it.append(t); it.append(prop(A.wood_chair(14), (97.4, 0, -16), 90))
    fuse(2, (103.4, 0.0, -16.0)); fuse(2, (52.0, 0.0, -24.0))   # floor points (Progress lays the fuse on the floor)                        # the loggia card table; the floor by the west armchairs
    it.append(loose(HP.paper_drift(17), (78, 0, -30), (0, 0, 0)))
    graf('loggia', 'N', 110, 5.4, (7, 2.4), 'STAY IN\nTHE LIGHT', 'SPRAY', 'white', -3)
    # Recreation hall: the stage on the north wall, audience benches, the fireplace island, card tables, columns
    St = Prop('RecStage'); sx0, sx1, sz0, sz1 = 72, 106, 24, 35
    St.add(at(box((sx1 - sx0, 2.5, sz1 - sz0), .05), ((sx0 + sx1) / 2, 1.25, (sz0 + sz1) / 2)), SH.sh('oak', .32))
    St.add(quad(sx1 - sx0 - .2, sz1 - sz0 - .2, 'y', 2.51, (sx0 + sx1) / 2, (sz0 + sz1) / 2), SH.sh('oak', .4))
    for k, yy in enumerate((.8, 1.65)):                                                  # two steps up at the middle
        St.add(at(box((8, yy, 1.0), .03), ((sx0 + sx1) / 2, yy / 2, sz0 - .5 - (1 - k) * 1.0)), SH.sh('oak', .36 + k * .03))
    for x in (sx0 + .8, sx1 - .8):                                                      # proscenium posts + valance
        St.add(at(box((1.4, 11.0, 1.4), .05), (x, 2.5 + 5.5, sz0 + .8)), SH.sh('oak', .3))
    St.add(at(box((sx1 - sx0, 2.2, .6), .03), ((sx0 + sx1) / 2, 12.6, sz0 + .8)), S('canvas', base=.34, up=.1))
    for k in range(8):                                                                   # torn curtain drapes at the back
        St.add(at(box((3.6, 10.4 - (k % 3) * 1.4, .3), .02), (sx0 + 2.4 + k * 4.2, 2.5 + 11.2 - (10.4 - (k % 3) * 1.4) / 2, sz1 - .6)), S('canvas', base=.3 + (k % 2) * .05, up=.1, seed=k))
    it.append(static(St))
    pn = prop(A.upright_piano(), (sx0 + 7, 2.5, sz1 - 3.2), 0); it.append(pn); it.append(prop(A.wood_chair(33), (sx0 + 7, 2.5, sz1 - 6.4), 180))
    fuse(3, (sx0 + 16.0, 2.5, sz1 - 4.0)); file_spot(3, pn)        # on the stage floor; a patient file on the piano
    for row in range(3):                                                                 # audience benches facing the stage
        for k, x in enumerate((80, 98)):
            it.append(prop(HP.bench(20 + row * 2 + k), (x, 0, 16 - row * 4.6), 180))
    it.append(loose(HP.bench(27), (88, 0, 6.5), (84, 60, 0), 'toppled bench, on its back'))
    for yaw in (0, 180): it.append(prop(A.fireplace(), (52, 0, 6), yaw))
    for k, (x, z, yaw) in enumerate(((44, -4, 210), (46, 16, 340), (60, 15, 20), (60, -5, 160))):   # facing the hearth (52, 6)
        it.append(prop(A.armchair(k), (x, 0, z), yaw))
    for k, (x, z) in enumerate(((120, -4.6), (130, 18), (100, -4.6))):   # 2+ clear of the S-wall radiators
        t = prop(A.card_table(k), (x, 0, z), 15 * k); it.append(t)
        if k == 1: fuse(3, (x + 3.6, 0.0, z))
        t = math.radians(15 * k); c_, s_ = math.cos(t), math.sin(t)        # chairs in the table's frame: one pulled up to it, facing in
        it.append(prop(A.wood_chair(k), (x - 3.0 * c_, 0, z + 3.0 * s_), -90 + 15 * k))
        it.append(loose(A.wood_chair(k + 5), (x + 2.6 * c_, 0, z - 2.6 * s_), (0, (30, 45, -30)[k], -88)))   # the other knocked over away from it (s7 off the S wall)
    Cl = Prop('RecColumns'); Gr = Prop('RecGirders'); x0, x1 = inner('rec')[:2]
    for z in (2, 24):                                                     # a ceiling girder over each column pair, wall to wall
        Gr.add(at(box((x1 - x0, 1.0, H.GD), 0), ((x0 + x1) / 2, PN.H1 - .5, z)), SH.sh('plaster', .6))
        for x in (64, 112): H.column(Cl, (x, 0, z), PN.H1 - 1)
    it.append(static(Cl)); it.append(static(Gr))
    it.append(W(A.old_tv(), 'rec', 'S', 112)); it.append(W(A.bookcase(3), 'rec', 'S', 46)); it.append(W(A.bookcase(4), 'rec', 'S', 52.5))
    for x in (66, 104, 128): it.append(W(HP.radiator(10), 'rec', 'S', x))
    it.append(W(HP.notice_board(2), 'rec', 'W', 28, 4.2, .005)); it.append(W(HP.wall_clock(), 'rec', 'N', 130, 6.4))
    it.append(prop(HP.wheelchair(8), (124, 0, 4), 200)); it.append(loose(HP.paper_drift(7), (90, 0, -6), (0, 0, 0)))
    it.append(loose(HP.paper_drift(12), (70, 0, 10), (0, 0, 0)))
    it += lamp_row('rec', 'pendant', 18, off=-6) + lamp_row('rec', 'pendant', 18, off=4)   # between the ceiling girders (z 2, 24)
    graf('rec', 'S', 76, 5.6, (7, 2.0), "SHOW'S OVER", 'SPRAY', 'black', 4)
    return it


def z2_chapel():
    """the chapel: pews facing the altar (south), the organ loft over the north end. The east stair up to it is gone
    (user 2026-12-11: no playable upper floor; the loft was only reached by that stair, so it is closed: a rail across
    its whole front, the organ seen from below)"""
    it = []; x0, x1, z0, z1, y, hi = inner('chapel')
    P = Prop('ChapelLoft')
    P.add(at(box((x1 - x0, 1.4, z1 - 28), 0), ((x0 + x1) / 2, F2 - .7, (28 + z1) / 2)), SH.sh('oak', .4))
    P.add(quad(x1 - x0, z1 - 28, 'y', F2 + .005, (x0 + x1) / 2, (28 + z1) / 2), SH.sh('oak', .34))
    H._edge(P, (x0, 28), (x1, 28), F2, cheap=True)                # loft front rail, wall to wall
    H.girder(P, (x0, 28), (x1, 28), F2, (0, -1))                  # the loft's edge girder, the columns centred under it
    Cl = Prop('ChapelColumns')
    for x in (x0 + 6, (x0 + x1) / 2 - 3, x1 - 7): H.column(Cl, (x, 0, 28 + H.GD / 2), F2 - 1.4 - 1)
    it.append(static(P)); it.append(static(Cl))
    fuse(3, (164.0, 0.0, 12.0))                                     # the east aisle where the stair stood
    it.append(prop(A.altar(), ((x0 + x1) / 2 - 3, 0, z0 + 5), 0, 'Mystery Box home'))
    for k in range(5):
        z = z0 + 13 + k * 4.4
        it.append(prop(A.pew(k, 7.6), (145.2, 0, z), 0)); it.append(prop(A.pew(k + 9, 7.6), (160.4, 0, z), 0))   # centre aisle 7.4 to the altar (B3 >= 7), east 5.2
    it.append(loose(A.pew(20, 7.6), (151, 0, 21), (82, 25, 0), 'toppled pew'))
    it.append(prop(scaled(A.organ(), .78), (159, F2, z1 - 3.4), 0))
    for z in (-24, -4, 16): it.append(hang(A.pendant_globe(9.0), ((x0 + x1) / 2 - 3, hi, z))); LIGHTS.append(('pendant', ((x0 + x1) / 2 - 3, hi - 9, z)))
    return it


# ------------------------------------------------------------------ Z3 garden + front drive
def z3_garden():
    it = []; gx0, gx1, gz0, gz1 = PN.GARDEN; cx, cz = (gx0 + gx1) / 2, (gz0 + gz1) / 2
    # walls: W run from the loggia's corner, S run with the gate gap (x 93.7 .. 106.3), E run up to the chapel
    # the W / E runs stop with their coping (.3 past the body) on the loggia's / chapel's brick face (gz1 - 1): they ran
    # 1.3 on, into the rooms (review r8: a brick strip inside the chapel)
    zn = gz1 - 1.3
    for (x, z, L, rot) in ((gx0, (gz0 - .5 + zn) / 2, zn - gz0 + .5, 90), ((gx0 + 93.7) / 2, gz0, 93.7 - gx0 + 1, 0),
                          ((106.3 + gx1) / 2, gz0, gx1 - 106.3 + 1, 0), (gx1, (gz0 - 1 + zn) / 2, zn - gz0 + 1, 90)):
        wl = C.garden_wall(L, 12, int(L + x)); placed(wl, (x, GY, z), (0, rot, 0)); it.append(static(wl))
    gate = C.iron_gate(8, 10); it.append(Item(gate, 'door', (100, GY, gz0), (0, 180, 0), 'boarded gate: zombies climb over (spawn behind)'))
    # the axis: from the grand arch's loggia bay straight down a gravel walk to the fountain; the cross walk east-west
    it.append(prop(C.gravel_path(gx1 - 3 - (gx0 + 12), 6, 1), ((gx0 + 12 + gx1 - 3) / 2, GY, cz)))
    it.append(Item(C.gravel_path(gz1 - gz0 - 4, 6, 2), 'prop', (cx, GY, cz), (0, 90, 0)))
    it.append(prop(C.fountain(), (cx, GY, cz), 0, 'loop island'))
    it.append(prop(C.fountain_top(), (cx, GY + .01, cz), 0))   # collision none (perch); .01 up: feet not coplanar
    for sx in (-1, 1):
        for sz in (-1, 1):
            bx_, bz = cx + sx * 24, cz + sz * 14
            if sx > 0 and sz < 0: continue                                     # the gazebo stands in the SE bed
            # two long runs + a short cross run closing the bed's outer end. The cross run stands BETWEEN the long runs'
            # inner faces, its outer face on their ends (it overlapped one run by 1.7 with two uneven tops through each
            # other, read as doubled meshes: user 2026-12-11)
            it.append(prop(C.hedge(24, 4.0, 3.0, 10 * (sx + 2) + sz), (bx_, GY, bz - sz * 7), 0))
            if sz < 0: it.append(prop(C.hedge(24, 4.0, 3.0, 10 * (sx + 2) + sz + 1), (bx_, GY, bz + sz * 6), 0))
            za = bz - sz * 7 + sz * 1.5                                        # inner face of the first run
            zb = (bz + sz * 6 - sz * 1.5) if sz < 0 else (za + sz * 7.7)       # the second run's inner face / open end (loggia side)
            it.append(prop(C.hedge(abs(zb - za), 4.0, 3.0, 10 * (sx + 2) + sz + 2), (bx_ - sx * 10.5, GY, (za + zb) / 2), 90))
    it.append(prop(C.gazebo(), (cx + 24, GY, cz - 14), 0, 'Mystery Box spot'))
    it.append(prop(C.colonnade(30), (gx0 + 1.8, GY, -66), -90, 'perk under the colonnade (W garden wall)'))
    fuse(2, (gx0 + 6.0, GY + .05, -56.0))                           # on the colonnade floor, north of the perk
    benches = ((cx - 9, cz + 6, -56), (cx + 9, cz - 6, 124), (120, gz1 - 5, 0), (gx1 - 3.4, -54, 90))
    for k, (x, z, yaw) in enumerate(benches):
        it.append(prop(C.iron_bench(k), (x, GY, z), yaw))
    # lamp posts stand at a bench's END, a step behind the seat line, never in front of it (user 2026-12-11: 'why are
    # the lamp posts in front of 2 benches'), clear of the 6-wide walks; the others light the walks' ends from beside them
    lamps = []
    for (x, z, yaw) in benches[:2]:
        a = math.radians(yaw); along, back = (math.cos(a), -math.sin(a)), (math.sin(a), math.cos(a))
        lamps.append((x + along[0] * 4.3 + back[0] * .3, z + along[1] * 4.3 + back[1] * .3))   # >= .5 clear of the bench (review: .22 at 4.0)
    lamps += [(gx0 + 6, gz1 - 7), (gx1 - 6, gz1 - 7), (gx1 - 6, cz - 5.5)]          # the last: beside the cross walk's east end
    for (x, z) in lamps:
        assert not (abs(x - cx) < 3.6 and gz0 < z < gz1) and not (abs(z - cz) < 3.6 and gx0 + 12 < x < gx1 - 3), 'lamp on a walk'
        it.append(prop(C.gas_lamp(), (x, GY, z))); LIGHTS.append(('pendant', (x, 10.4, z)))
    it.append(prop(C.dead_tree(3, 18), (gx1 - 16, GY, gz1 - 18))); it.append(prop(C.dead_tree(5, 15), (gx1 - 8, GY, gz0 + 8)))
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
    for k, x in enumerate((-30, 30)): it.append(prop(C.gas_lamp(), (x, GY, -60))); LIGHTS.append(('pendant', (x, 10.4, -60)))
    return it


# ------------------------------------------------------------------ Z4 Ward A (Floor 2)
def z4_wardA():
    it = []; x0, x1, z0, z1, y, hi = inner('great')
    it += lamp_row('great', 'tube', 16, off=-14, seed=1) + lamp_row('great', 'tube', 16, off=14, seed=2)
    Cl = Prop('WardColumns')
    for x in (54, 72, 104, 122):
        for z in (-12, 12): H.column(Cl, (x, F2, z), PN.H1 - 1)
    it.append(static(Cl))
    # bed rows, heads to the long walls, every 8: curtain screens between some, a cabinet by each
    for side, zz, yaw in ((-1, z0 + 3.7, 180), (1, z1 - 3.7, 0)):
        for k, x in enumerate(range(42, 136, 8)):
            if side < 0 and 84 < x < 96: continue                                  # the hall door side stays clear (x 36 wall)
            made = (k + side) % 3 != 0
            it.append(prop(A.iron_bed(k * 3 + side + 40, made), (x, F2, zz), yaw))
            if k % 3 == 1: it.append(prop(A.curtain_screen(k + side), (x + 4, F2, zz - side * 2.2), 90))
            elif k % 4 == 0: it.append(prop(A.bedside_cabinet(k), (x + 3.2, F2, zz + side * 1.4), yaw))
    it.append(prop(A.nurses_station(), (88, F2, 0), 0, 'perk at the nurses station; loop island in the middle of the great ward'))
    it.append(prop(A.office_chair(4), (88, F2, 0), 40))
    it.append(prop(A.med_cart(3), (66, F2, 4), 30)); it.append(prop(A.iv_stand(1), (110, F2, -6))); it.append(prop(A.iv_stand(4), (46, F2, 8)))
    it.append(loose(A.gurney(6, True), (118, F2, 4), (0, 70, 0))); it.append(prop(HP.wheelchair(9), (60, F2, -22), 120))
    it.append(loose(HP.paper_drift(21), (98, F2, 8), (0, 0, 0)))
    graf('great', 'E', 0, 5.2, (8, 2.4), 'WE WAITED\nFOR DAWN', 'SPRAY', 'white', -2)
    return it


# ------------------------------------------------------------------ Z5 Isolation (Floor 1 west)
def _cage(W=12.0, D=8.0, Hh=10.0, seed=0):
    """a barred cage bay against a wall: front + two sides of bars, top rail, the door leaf hanging open"""
    P = Prop('CageBay_s%d' % seed); sh = S('iron', base=.3, up=.18, jit=.04, seed=seed)
    for (ax, L, c, off) in (('x', W, 0, -D), ('z', D, -W / 2, -D / 2), ('z', D, W / 2, -D / 2)):
        n = int(L / .6)
        for k in range(n + 1):
            u = -L / 2 + k * L / n
            if ax == 'x' and abs(u) < 2.0: continue                                     # the door gap
            p = (u, 0, off) if ax == 'x' else (c, 0, off + u)
            P.add(at(cyl(.06, Hh, 4), p), sh)
        for yy in (.3, Hh - .2, Hh * .5):
            P.add(at(box((L, .16, .16) if ax == 'x' else (.16, .16, L), .02), ((0, yy, off) if ax == 'x' else (c, yy, off))), sh)
    # the leaf swung out: 7 bars held by a top + bottom rail that run on to the hinge bar on the door gap (its bars hung
    # .3 over the floor on nothing, user 2026-12-12)
    pk = [V(-2.0 - k * .55 * .3, 0, -D - .4 - k * .55) for k in range(7)]
    for p in pk: P.add(at(cyl(.05, Hh - .6, 4), (p.x, .3, p.z)), sh)
    for yy in (.5, Hh - .8): P.add(tube([V(-2.0, yy, -D), V(pk[-1].x, yy, pk[-1].z)], .08, 4, True, True), sh)
    return P


def z5_iso():
    it = []; x0, x1, z0, z1, y, hi = inner('ward')
    it += lamp_row('ward', 'bulk', 14, off=-8) + lamp_row('ward', 'bulk', 14, off=10)
    for k, (bx0, bx1) in enumerate(((-101, -89), (-87, -75), (-58, -46))):           # cage bays on the north wall (clear of ZWindow13's way in)
        cx = (bx0 + bx1) / 2
        it.append(prop(_cage(bx1 - bx0, 8.0, 10.0, k), (cx, 0, z1), 0))
        # the same layout in every bay (user 2026-12-11: 'beds in cells placed randomly'): the bed head to the back wall,
        # its long side 0.6 off the east bars, clear of the door gap; the slop bucket in the back west corner
        it.append(prop(A.iron_bed(70 + k, k == 1), (cx + (bx1 - bx0) / 2 - 2.2, 0, z1 - 3.7), 0))
        it.append(prop(_bucket(20 + k), (cx - (bx1 - bx0) / 2 + 1.4, 0, z1 - 1.4)))
    for k, x in enumerate((-94, -78)):                     # restraint beds: heads to the south wall, one between each pair of
        it.append(prop(A.iron_bed(80 + k, False), (x, 0, -3 + 3.7), 180))    # cell doors (the MG wall-buy keeps x -63..-57 clear)
    d = prop(A.desk(7), (-42.4, 0, 26), 90); it.append(d); it.append(prop(A.office_chair(7), (-44.6, 0, 26), -90))   # outside the cage lattice (x -45.9)
    fuse(4, (-40.0, 0.0, 21.5)); fuse(4, (-94.0, 0.0, 7.5)); fuse(4, (-62.0, 0.0, 8.0))   # the desk; the floor past the restraint beds (clear of the cell doors)
    it.append(W(A.filing_cabinet(15), 'ward', 'E', 30)); it.append(W(HP.notice_board(4), 'ward', 'E', 22, 4.2, .005))
    it.append(prop(HP.wheelchair(11), (-84, 0, 14), 40)); it.append(loose(A.gurney(12, True), (-66, 0, 16), (0, 20, 0)))
    it.append(loose(HP.paper_drift(19), (-70, 0, 26), (0, 0, 0)))
    graf('ward', 'W', 17, 5.4, (10, 2.0), 'THEY HEAR YOU', 'SPRAY', 'white', -4)
    for i in range(3):                                                       # padded cells: canvas mattress, straps, a bulb
        rid = 'cellS%d' % i; cx0, cx1, cz0, cz1, cy, chi = inner(rid)
        it.append(prop(_mattress(0), (cx0 + .32 + 1.8, 0, cz0 + .32 + 3.6), 0))    # same spot in every cell: along the west wall, head to the back
        it.append(Item(Bp.cell_door(i, 0, 6.0, 9.0), 'door', ((cx0 + cx1) / 2, 0, -4.0), (0, 180, 0), 'cell door: bursts at round start (spawn)'))
        it.append(hang(A.bulkhead(), ((cx0 + cx1) / 2, chi, (cz0 + cz1) / 2))); LIGHTS.append(('bulk', ((cx0 + cx1) / 2, chi - .8, (cz0 + cz1) / 2)))
        graf(rid, 'W', -18, 4.0, (5, 2.2), ('IIII IIII\nIIII II', 'LET ME\nOUT', 'DAY 41')[i], 'CHALK', 'chalk', (0, 3, -2)[i], .36)
    return it


def _mattress(i):
    """padded-cell floor mattress (head +z): a low pallet under a rolled-edge canvas tick with ticking stripes and
    tufting buttons, a pillow roll, a grey blanket kicked down over the foot, two restraint straps with buckles hanging
    to the floor (r9 detail pass: it was one box + three bars)"""
    P = Prop('CellMattress_s%d' % i); rng = random.Random(i); L, W = 6.4, 3.2
    for x in (-1.2, 0, 1.2): P.add(at(box((.5, .18, L - .2), 0), (x, .09, 0)), A.OAK(.3))                 # pallet bearers
    P.add(at(box((W - .1, .06, L - .1), 0), (0, .21, 0)), A.OAK(.36))
    P.add(at(box((W, .55, L), .2), (0, .5, 0)), A.CANV(.62, i))                                              # the tick, rolled edges
    for k in range(5): P.add(quad(.1, L - .5, 'y', .781, -1.2 + k * .6, 0), A.CANV(.52))                     # ticking stripes
    for x in (-.8, .8):
        for z in (-2.2, -.7, .8, 2.2): P.add(at(cyl(.08, .05, 5), (x, .76, z)), A.CANV(.45))               # tufts
    P.add(at(box((2.4, .45, .9), .2), (0, .95, L / 2 - .7)), A.CANV(.74))                                    # pillow roll
    P.add(hull([V(x, y, z) for x in (-W / 2 - .05, W / 2 + .05) for (y, z) in ((.78, -L / 2 + 2.0), (.95, -L / 2 + 1.1), (.8, -L / 2 + .05), (.35, -L / 2 - .1))]), S('concrete', base=.42, up=.05))   # blanket over the foot
    for z in (-.6, 1.4):                                                                                     # straps over + down both sides
        P.add(quad(W + .1, .35, 'y', .79, 0, z), A.CANV(.36))
        for s in (-1, 1):
            P.add(at(box((.04, .7, .35), 0), (s * (W / 2 + .03), .42, z)), A.CANV(.36))
            P.add(at(box((.06, .3, .3), 0), (s * (W / 2 + .06), .45, z)), A.BRASS(.5))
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
    H.girder(G, (xa, z0), (xa, zf), GY, (1, 0)); H.girder(G, (xb, z0), (xb, zf), GY, (-1, 0))   # edge girders
    Cg = Prop('TheatreColumns')                                               # (centred under them, 2026-12-12)
    for z in (z0 + 10, z0 + 24, z0 + 38):
        for x in (xa - H.GD / 2, xb + H.GD / 2): H.column(Cg, (x, 0, z), GY - 1.4 - 1)
    it.append(static(Cg))
    for s in (-1, 1):                                                         # two pit stairs up to the north gallery
        xa_, xb_ = (9, 21) if s > 0 else (-21, -9)
        H._flight(G, xa_, xb_, zf - 24, zf, 0, GY, 24, rail_sides=(-1, 1), cheap=True)
    it.append(static(G))
    it.append(prop(Bp.operating_table(), (0, 0, 64), 0, 'Head Doctor arena centre'))
    R = Prop('LampRod'); R.add(at(cyl(.2, hi - 12.0, 8), (0, 12.0, 64)), A.STEEL(.5)); it.append(static(R))
    it.append(hang(Bp.surgical_lamp(), (0, 12.0, 64), 90)); LIGHTS.append(('surgical', (1.6, 7.0, 64)))
    for k, (x, z, yaw) in enumerate(((-6, 60, 20), (6, 70, -30))): it.append(prop(Bp.instrument_trolley(k), (x, 0, z), yaw))
    # (no benches on the gallery arms: they left 4.3 between bench and rail, under the boss's 4.6; review 2026-12-11)
    for z in (z0 + 8, z0 + 30): LIGHTS.append(('bulk', (0, 22, z)))
    # the gallery is a kept raised part (2 pit stairs, 12 wide): the Warden's office opens off both side arms (power),
    # a fuse candidate on the west arm, a patient file on the east arm, a wall-buy on the west wall (WallBuysBlackwell)
    fuse(5, (x0 + 4.0, GY, 82.0)); file_spot(5, (x1 - 4.0, GY, 88.0))
    it += [Item(A.bulkhead(), 'hang', (x, hi - 1.6, z)) for x in (-20, 20) for z in (60, 84)]
    return it


def z6_service():
    it = []
    it += lamp_row('rear', 'bare', 15, seed=5)
    # one continuous bundle end wall to end wall, off the north-wall door lamps (12-long stubs with gaps between read as
    # random pieces stuck on the wall: user 2026-12-11)
    it.append(hang(Bp.pipe_run(172, 3, 3), (8, 14, 44.0)))
    it.append(W(A.lockers(4, 2, shut=True), 'rear', 'S', 50))
    it.append(W(HP.notice_board(1), 'rear', 'S', 40, 4.2, .005))
    for x in (-58, 88): it.append(W(HP.radiator(10), 'rear', 'N', x))
    it.append(loose(HP.paper_drift(9), (10, 0, 42), (0, 0, 0)))
    for k, x in enumerate((6, 8.2, 93.6)): it.append(W(A.filing_cabinet(4 if k < 2 else 7), 'rear', 'N', x))
    it.append(prop(_bucket(1), (36, 0, 45.5))); it.append(loose(HP.paper_drift(10), (70, 0, 44), (0, 0, 0)))
    graf('rear', 'S', 79, 4.6, (8, 2.2), '↓ GENERATOR', 'STENCIL', 'yellow', 0)        # opposite the grand descent's door
    # laundry: washers along the north wall (the zombie window at x 54 stays clear), the mangle, carts, pipes
    for k, x in enumerate((40.5, 47.5, 66)): it.append(prop(Bp.washer(), (x, 0, 80.2), 0))
    fuse(5, (50.0, 0.0, 70.0))                                      # laundry floor (11 from the zombie window)
    it.append(prop(Bp.mangle(), (58, 0, 64), 0)); it.append(prop(Bp.laundry_cart(9), (66, 0, 56), 30)); it.append(prop(Bp.laundry_cart(10), (42, 0, 58), -15))
    it += lamp_row('laundry', 'bare', 16, seed=7)
    it.append(hang(Bp.pipe_run(30, 4, 2), (69.0, 14, 64), 90))
    graf('laundry', 'W', 70, 4.4, (5, 2.2), 'SAFE?', 'CHALK', 'chalk', 3, .1)     # under the iron rail cap (6.0), on the tile face
    # scrub room
    it.append(W(Bp.scrub_sink(3), 'scrub', 'S', -45))           # east of the records-store doorway (x -60..-52)
    it.append(W(A.lockers(4, 9), 'scrub', 'E', 77, 0)); it += lamp_row('scrub', 'tube', 30)
    it += z5_records()
    it += V2.descent_items()
    return it


def z5_records():
    """the records store (the old west stair hall, stair removed 2026-12-11; walled at the old Floor 2 door): archive
    stacks to the ceiling on the west wall, a run of filing cabinets on the east, the clerk's desk + card catalogue in
    the middle; a loop rear corridor -> records -> scrub room -> theatre. Fuse candidate on the desk."""
    it = []; x0, x1, z0, z1, y, hi = inner('records')
    for k, z in enumerate((52.5, 59.0, 65.5)):
        it.append(W(A.bookcase(80 + k, 6.0, 12.0), 'records', 'W', z))
    for k, z in enumerate((54.5, 56.3, 58.1, 61.5, 63.3, 65.1, 66.9)):
        it.append(W(A.filing_cabinet(60 + k, 4, 2 if k == 4 else -1), 'records', 'E', z))
    d = prop(A.desk(21), (-49.0, 0, 57.5), 90); it.append(d); it.append(prop(A.office_chair(21), (-51.4, 0, 57.5), -90))
    cc = prop(A.card_catalogue(), (-49.0, 0, 65.0), 90); it.append(cc)
    it.append(loose(HP.paper_drift(31), (-44.0, 0, 62.0), (0, 0, 0)))
    fuse(5, (-55.0, 0.0, 52.0)); file_spot(5, cc)
    for (w, a, yl) in (('W', 60.5, 17.2), ('E', 59.0, 9.6), ('S', -55.0, 9.6)):   # W: on the brick over the 13.5-16 cornice, clear of the 12.4 stacks (review: buried in one)
        it.append(W(A.bulkhead_wall(), 'records', w, a, yl, .02)); LIGHTS.append(('bulk', onw('records', w, a, yl - .6, .6)))
    graf('records', 'E', 59.0, 5.6, (5, 1.8), 'NO FILES\nPAST 1952', 'STENCIL', 'white', 0, .2)
    return it


def z6_upper():
    it = []
    rng = random.Random(21); x0, x1, z0, z1, y, hi = inner('docs')
    for k, x in enumerate(range(int(x0) + 8, int(x1) - 4, 12)):          # sconces both sides, portraits between
        side = 'S' if k % 2 else 'N'
        if any(abs(x - d[0]) < 7 and abs(d[1] - (36 if side == 'S' else 48)) < 2 and d[3] == F2 for d in PN.DOORS): continue
        it.append(W(A.sconce(), 'docs', side, x, 7.0)); LIGHTS.append(('pendant', (x, F2 + 7.8, 42 + (-4.5 if side == 'S' else 4.5))))
        xp = x + 6
        if not any(abs(xp - d[0]) < 7.5 and d[3] == F2 and abs(d[1] - (36 if side == 'N' else 48)) < 2 for d in PN.DOORS) and xp < x1 - 3:
            it.append(W(A.portrait(k, 3, 4), 'docs', 'N' if side == 'S' else 'S', xp, 4.6))   # eye level, under the sconces
    # the library: wall cases, free-standing stacks, reading tables, the toppled case + spilled books
    for k, x in enumerate((42, 48.5, 72, 78.5)): it.append(W(A.bookcase(30 + k), 'library', 'N', x))
    for k, z in enumerate((58, 64.5, 71, 77.5)): it.append(W(A.bookcase(40 + k), 'library', 'W', z))
    for k, z in enumerate((60, 70)): it.append(W(A.bookcase(44 + k), 'library', 'E', z))
    for x in (50, 72):                                                   # free-standing stacks, back to back
        it.append(prop(A.bookcase(64), (x, F2, 66.92), 0)); it.append(prop(A.bookcase(67), (x, F2, 67.08), 180))
    it.append(prop(A.card_catalogue(), (61, F2, 76), 180))
    for k, (x, z) in enumerate(((46.5, 56), (75.5, 56))):              # 7+ clear either side of the toppled case
        it.append(prop(A.desk(5 + k), (x, F2, z), 0)); it.append(prop(A.office_chair(6 + k), (x, F2, z + 2.4), 180))
    it.append(prop(A.typewriter(), (45.3, F2 + 3.0, 56.2), 170))
    it.append(loose(A.bookcase(50, 6, 9, back=True), (61, F2, 63), (-90, 0, 0), 'toppled bookcase, flat on its face')); it.append(prop(HP.book_spill(1), (61, F2, 66.6), 180))
    it += lamp_row('library', 'pendant', 16, off=-6) + lamp_row('library', 'pendant', 16, off=8)
    graf('library', 'E', 77, 5.4, (5, 2.2), 'SHHH', 'SPRAY', 'white', 5)
    return it


# ------------------------------------------------------------------ Z7 Ward B (Floor 2 west, roof leak)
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


# ------------------------------------------------------------------ the electrotherapy suite (Z5; its Vault Cell moved to the morgue)
def z5_suite():
    """the old Vault Cell room: the machine, its plinth, the switchboard, transformer cage and cables went down to the
    morgue (user 2026-12-11); the treatment gear stays (couches, shock carts, a screen, the doctor's desk), open from
    the rear corridor (Z5). A patient file on the shock cart."""
    it = []; x0, x1, z0, z1, y, hi = inner('suite'); cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    it.append(prop(Bp.treatment_couch(), (x1 - 3.6, 0, z1 - 17), 0)); ec = prop(Bp.ect_cart(), (x1 - 3.4, 0, z1 - 23.5), 180); it.append(ec)
    it.append(prop(Bp.treatment_couch(), (cx - 8, 0, cz + 4), 0)); it.append(prop(Bp.ect_cart(), (cx - 8, 0, cz - 3.0), 180))
    it.append(prop(A.curtain_screen(31), (cx - 3.5, 0, cz + 4), 90))
    it.append(prop(A.desk(31), (x0 + 3.0, 0, z0 + 10), -90)); it.append(prop(A.office_chair(31), (x0 + 5.4, 0, z0 + 10), 90))
    it.append(W(A.filing_cabinet(33), 'suite', 'W', z0 + 16)); it.append(W(A.filing_cabinet(34), 'suite', 'W', z0 + 17.8))
    it.append(prop(HP.wheelchair(31), (cx + 6, 0, z0 + 8), 150)); it.append(loose(HP.paper_drift(33), (cx + 2, 0, cz - 8), (0, 0, 0)))
    for (w, a) in (('W', cz - 10), ('W', cz + 12), ('N', cx), ('S', cx - 12)):
        it.append(W(A.bulkhead_wall(), 'suite', w, a, 9.6, .02)); LIGHTS.append(('bulk', onw('suite', w, a, 9.0, .6)))
    file_spot(5, ec)
    return it


# ------------------------------------------------------------------ Z8 morgue + generator, chute, steam tunnel
def z8_morgue():
    """the morgue (Z8, bought with points: the generator is next door). 2026-12-11 rework: the Vault Cell stands here on
    its raised tiled plinth beside the shaft down to Sub-Level B, with the suite's signature gear round it (the marble
    switchboard with knife switches + dials behind it, cloth cables in cleats over to it and to the transformer cage);
    the shaft is SEALED under a steel hatch until the R15 boss dies (SubLevelSeal anchor: BuildBlackwell's collider)."""
    it = []; x0, x1, z0, z1, y, hi = inner('morgue'); BS = PN.BS
    for x in (-4, 14): it.append(W(Bp.drawer_bank(4, 3), 'morgue', 'S', x, 0, .1))
    # tables clear of the sight line from the generator-hall door (36, 60) to the Vault Cell (-4, 78): their lamp arms hid it
    for k, (x, z) in enumerate(((14, 76), (26, 74), (12, 88), (24, 88))):
        t = prop(Bp.autopsy_table(), (x, BS, z), 0 if k % 2 else 180); it.append(t)
        it.append(prop(Bp.morgue_scale(), (x, BS, z), 0 if k % 2 else 180))
        if k == 3: file_spot(8, t)
    it.append(prop(Bp.instrument_trolley(8), (19, BS, 82), 40)); it.append(prop(A.gurney(9), (31, BS, 93.5), 10))
    it += lamp_row('morgue', 'tube', 22, axis='x', off=-12, seed=1) + lamp_row('morgue', 'tube', 22, axis='x', off=12, seed=2)
    # the stair down to Sub-Level B, rails round the hole; sealed: the steel hatch covers the whole hole (+ its wheel)
    St = Prop('SubBStair')
    YM = BS - 10 * (BS - PN.SB) / 42                                # the flight split 10 treads down: no handrails above
    H._flight(St, -30, -18, 98, 66, PN.SB, YM, 32, rail_sides=(-1, 1), solid=True, base=PN.SB, panel_sides=(), cheap=True)
    H._flight(St, -30, -18, 66, 56, YM, BS, 10, rail_sides=(), solid=True, base=PN.SB, panel_sides=(), cheap=True)   # (they would poke through the hatch)
    # rails: east from z 64 (the head stays open 8 deep: walkers wedged at the old rail end, 4 of 6), north end; the
    # west edge is the hatch housing's face
    H._edge(St, (-18, 64), (-18, 98), BS, fascia=False, cheap=True); H._edge(St, (-30, 98), (-18, 98), BS, fascia=False, cheap=True)
    it.append(static(St))
    # Services/Progress builds the hatch from SubLevelSeal (a diamond-plate slab the size of the opening) and slides it
    # along its local +X by its width when the R15 boss dies: yaw 180 sends it west, into the pocket housing that fills
    # the strip between the hole and the morgue's west wall (no floor there to perch on or clear, no rail to pass through).
    # The slab stops 0.4 short of each rail (east, north) so it never runs under them.
    it.append(prop(Bp.seal_housing(5.0, 42.0), (-32.5, BS, 77.0), 0, 'the Sub-Level B hatch pocket'))
    it.append(static(Bp.subb_hazard()))
    it.append(wall(Bp.subb_wheel(), (-30.0, BS + 4.6, 59.5), 'W', 'the hatch hand-wheel, on the pocket housing'))
    it.append(static(Bp.seal_trim()))                   # steel lips over the slits beside the slab (east head, north end)
    SPOTS.append(('SubLevelSeal', 'seal', (-24.2, BS, 76.7), 180.0, {'Opens': 9, 'Size': (11.6, 0.5, 41.4)}))
    GRAFFITI.append({'name': 'Graffiti_subbSealed', 'pos': (-29.86, BS + 5.8, 73.5), 'yaw': YAW['W'], 'size': (6.4, 2.8, .05),
                     'text': 'SUB-LEVEL B\nSEALED', 'style': 'STENCIL', 'colour': 'yellow', 'slant': 0})
    # the Vault Cell bay: plinth 7.6+ clear of the shaft rail, the machine faces east (the generator-hall door)
    it.append(prop(Bp.vault_plinth(10.0), (-4.0, BS, 78.0), 90, 'Vault Cell stands on top (machine hook)'))
    it.append(W(Bp.switchboard(12), 'morgue', 'N', -4.0, 0, .1))
    it.append(prop(Bp.transformer_cage(), (20.0, BS, 95.0), 0))
    it.append(static(Bp.cable_run([(-6.6, BS + 12.4, 98.4), (-6.6, BS + 12.4, 78.0), (-6.6, BS + 7.4, 78.0)])))   # switchboard -> the machine's top (it stands x -5.9..-2.1)
    it.append(static(Bp.cable_run([(2.4, BS + 11.6, 98.6), (17.0, BS + 11.6, 98.6), (17.0, BS + 8.8, 98.6)])))     # -> the transformer
    graf('morgue', 'E', 86.0, 5.2, (8, 2.4), "DON'T OPEN\nTHE DRAWERS", 'SPRAY', 'black', 3, .14)
    # generator room
    gx0, gx1, gz0, gz1, gy, ghi = inner('gen')
    it.append(prop(Bp.generator(), (50, BS, 64), 180, 'generator 2000: power switch + fuse slots (hooks)'))
    it.append(prop(Bp.day_tank(), (58, BS, 52), 90))
    it.append(hang(Bp.pipe_run(20, 6, 2), (49, ghi, 70.5)))
    it.append(W(Bp.switchboard(12), 'gen', 'N', 52, 0, .1)); it.append(prop(Bp.transformer_cage(), (66, BS, 76), 90))
    it.append(prop(Bp.day_tank(), (42, BS, 88), 0)); it.append(hang(Bp.pipe_run(30, 7, 3), (58, ghi, 80), 90))
    it += lamp_row('gen', 'bare', 16, seed=3)
    # the shared power box (Last Stop's panel + lever, Build/PowerBox kit) on the east wall: frame = back-centre on the
    # visible paint face (.04 off the wall), front into the hall; the graffiti where Last Stop's is (kit x .3, y 9.1)
    SPOTS.append(('PowerBox', 'powerbox', onw('gen', 'E', 62.0, 0.0, .04), 90.0, {}))
    graf('gen', 'E', 61.7, 9.1, (4.2, 2.4), 'POWER\n↓', 'SPRAY', 'white', -4)
    for rid in ('chA', 'chL', 'chB'): it += lamp_row(rid, 'bulk', 14, seed=len(rid))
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
    file_spot(9, (14.0, SB, 112.0))
    return it


def z6_warden():
    """the Warden's office suite (zone 6; PDF: key part 2 'Warden's Seal' + the tape-recorder egg), on Floor 2 over the
    rear corridor, reached only from the theatre gallery (a kept raised part) through two doors, one off each side arm,
    both locked until the power comes on (door hook Kind 'power'). The gallery room between the hall and the theatre is
    the through-route (7+ clear: shallow cases on the hall side only); the office proper opens off its west end (desk
    with the seal + the recorder, the Warden's bookcase, cabinets)."""
    it = []; x0, x1, z0, z1, y, hi = inner('wardenhall')
    for k, x in enumerate((-26.0, -19.5, 19.5, 26.0)): it.append(W(A.bookcase(90 + k), 'wardenhall', 'S', x))
    for k, x in enumerate((-9.0, -7.2, 7.2, 9.0)): it.append(W(A.filing_cabinet(70 + k), 'wardenhall', 'S', x))
    it.append(W(A.portrait(41, 3.5, 4.5), 'wardenhall', 'S', 0.0, 4.4))
    for k, x in enumerate((-14.0, 14.0)): it.append(W(A.portrait(43 + k, 3, 4), 'wardenhall', 'N', x, 4.6))
    it.append(W(HP.wall_clock(), 'wardenhall', 'N', 0.0, 6.6, .01)); it.append(loose(HP.paper_drift(41), (-20.0, F2, 43.0), (0, 0, 0)))
    for x in (-21.0, 21.0):
        it.append(W(A.sconce(), 'wardenhall', 'N', x, 7.0)); LIGHTS.append(('pendant', (x, F2 + 7.8, 46.0)))
    it += lamp_row('wardenhall', 'pendant', 24)
    graf('wardenhall', 'N', 6.0, 5.2, (7, 2.0), 'HE KNEW', 'SPRAY', 'white', -3, .2)
    # the office proper (x -62..-36): the desk faces the way in (east), the Warden's chair behind it
    d = prop(A.desk(41), (-50.0, F2, 42.0), -90); it.append(d)
    it.append(prop(A.office_chair(41), (-52.6, F2, 42.0), -100))
    it.append(prop(_tape_recorder(), (-49.6, F2 + 2.94, 40.2), -80))
    SPOTS.append(('TapeRecorder_1', 'tape', (-49.6, F2 + 3.0, 40.2), 280.0, {}))
    SPOTS.append(('KeyPart2Spot', 'keypart', (-49.8, F2 + 3.0, 43.6), 0.0, {'Part': 2}))
    it.append(W(A.bookcase(95), 'warden', 'W', 42.0))
    for k, x in enumerate((-46.0, -44.2)): it.append(W(A.filing_cabinet(75 + k, 4, 2 if k else -1), 'warden', 'S', x))
    it.append(W(A.portrait(46, 3, 4), 'warden', 'N', -50.0, 4.6)); it.append(prop(A.armchair(41), (-57.0, F2, 44.6), 150))   # clear of the N wall face (a foot sat in it: contact gate, Studio float sweep)
    it.append(W(A.sconce(), 'warden', 'N', -56.0, 7.0)); LIGHTS.append(('pendant', (-56.0, F2 + 7.8, 46.0)))
    it += lamp_row('warden', 'pendant', 30)
    return it


def _tape_recorder():
    """a reel-to-reel tape recorder (the PDF egg): leatherette case, two reels with tape between, a head cover, keys"""
    P = Prop('TapeRecorder')
    A.bx(P, (1.7, .4, 1.2), (0, .2, 0), S('canvas', base=.26, up=.08), .05); A.bx(P, (1.6, .04, 1.1), (0, .41, 0), A.STEEL(.5))
    for x in (-.45, .45):
        P.add(at(cyl(.36, .06, 14), (x, .43, -.1)), A.STEEL(.62)); P.add(at(cyl(.24, .08, 12), (x, .45, -.1)), S('canvas', base=.18, up=0))
        P.add(at(cyl(.06, .14, 6), (x, .45, -.1)), A.STEEL(.7))
    A.bx(P, (.5, .1, .2), (0, .46, -.1), S('canvas', base=.16, up=0), 0)
    A.bx(P, (.5, .12, .22), (0, .47, .32), A.STEEL(.45), .02)
    for k in range(4): A.bx(P, (.14, .06, .14), (-.36 + k * .24, .44, .46), PAPER_(.8 if k else .3))
    return P


def PAPER_(b): return S('paint', base=b, up=.05)


def landing_items():
    """the grand stair's half landing is out of reach since the stair collapsed (one stairway, 2026-12-12): its fuse
    candidate + patient file moved down to the hall floor, on the old return flights' footprints either side of the heap"""
    # (a perk here failed the pre-ship walkway gate: its grid is one ground plane and the landing body is solid under it;
    # the old Ward A perk moved to the rec hall floor instead, right under where it stood)
    fuse(1, (16.0, 0.0, 22.0)); file_spot(1, (-16.0, 0.0, 22.0))
    SPOTS.append(('Perk_RecHall', 'perk', (48.0, 0.0, 33.4), 0.0, {}))      # N wall, west of the stage
    fuse(1, (30.0, 0.0, -20.0))                                     # the hall's east side by the grand arch
    return []


def barricades():
    """a DoorBarricade in every debris door (BuildBlackwell moves it into the door's hook; clearing flings it). It is
    built on the -z / -x side: the buyer's side of every debris door (hall -> rear corridor, yard -> chute)"""
    it = []
    for d in PN.DOORS:
        if d[5] != 'debris': continue
        _, ax = V2._side_rooms(d)
        it.append(Item(C.door_barricade(d[2], d[4]), 'door', (d[0], d[3], d[1]), (0, 0 if ax == 'x' else 90, 0), 'debris door barricade'))
    return it


# 2026-12-11 rework: no Floor 2 dressing (z4_wardA / z6_upper are closed shells now), no Vault Cell route signs
ALL_ZONES = {'Z1W': z1_workshop, 'Z1L': landing_items, 'Z2': z2_east, 'Z2C': z2_chapel, 'Z3': z3_garden, 'EXT': front_drive,
             'Z5': z5_iso, 'Z6T': z6_theatre, 'Z6S': z6_service, 'SU': z5_suite, 'WO': z6_warden,
             'Z8': z8_morgue, 'Z9': z9_subb, 'V2': lambda: V2.arch_items() + V2.portal_items() + barricades()}
