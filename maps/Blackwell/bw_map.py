# The whole Blackwell map (or a subset of zones for checks/previews): BW_ZONES=Z2,Z4 ... (default ALL), BW_ROOF=0/1.
import os
from bw_kit import *
import bw_plan as PN, bw_shell as SH, bw_zones as BZ, bw_z1
from bw_place import *

ZS = os.environ.get('BW_ZONES', 'ALL'); ROOF = os.environ.get('BW_ROOF', '1') == '1'
LIGHTS = BZ.LIGHTS


def build():
    del LIGHTS[:]
    it = bw_z1.build()
    LIGHTS.extend(bw_z1.LIGHTS)
    it += [static(SH.room_shell(r[0])) for r in PN.ROOMS if r[0] not in PN.SKIP]
    it.append(static(SH.hall_skin())); it.append(static(SH.ground()))
    if ROOF: it += [static(SH.roof(*rf, i=i)) for i, rf in enumerate(PN.ROOFS)]
    for z, fn in BZ.ALL_ZONES.items():
        if ZS == 'ALL' or z in ZS.split(','): it += fn()
    return it


MOON = [((-120, 160, -220), (40, 0, 20), 9000000, 60)]
F2 = PN.F2
SHOTS = {
    'aerial': ((-170, 150, -230), (30, 0, 20), 30), 'aerial2': ((260, 140, 220), (20, 0, 20), 30), 'front': ((0, 8, -125), (0, 18, 0), 24),
    'work': ((-40, 5.5, -10), (-60, 4, -24)), 'adm': ((40, 5.5, -8), (140, 4, -8)), 'day': ((40, 5.5, 0), (80, 3, 30)),
    'porch': ((40, 5.5, -16), (88, 3, -34)), 'pharm': ((112, 5.5, -16), (92, 4, -30)), 'rec': ((118, 5.5, -16), (138, 3, -30)),
    'staff': ((104, 5.5, 0), (136, 3, 30)), 'chapel': ((155, 5.5, -32), (155, 10, 40)), 'chapel2': ((166, 21.5, 44), (146, 6, -20)),
    'garden': ((30, 6, -38), (100, 3, -80)), 'garden2': ((130, 6, -88), (60, 4, -50)), 'drive': ((20, 6, -110), (-10, 14, -32)),
    'wardA': ((40, F2 + 5.5, -8), (140, F2 + 4, -8)), 'nurse': ((86, F2 + 5.5, -6), (100, F2 + 2, -28)), 'ra5': ((40, F2 + 5.5, 0), (60, F2 + 2, 30)),
    'iso': ((-40, 5.5, 2), (-110, 4, 2)), 'cell': ((-64.2, 6, -21), (-68, 1, -27.5)), 'obsx': ((-68, 5.5, 34), (-68, 3, 10)), 'hydro': ((-112, 5.5, 34), (-130, 3, -20)),
    'theatre': ((-30, F2 + 5.5, 52), (14, 4, 92)), 'pit': ((20, 5.5, 50), (0, 6, 92)), 'rear': ((130, 5.5, 42), (-60, 4, 42)),
    'laundry': ((80, 5.5, 50), (44, 3, 80)), 'kitchen': ((94, 5.5, 50), (130, 3, 80)), 'wstair': ((-43, 5.5, 49), (-50, 10, 70)),
    'docs': ((-60, F2 + 5.5, 42), (140, F2 + 4, 42)), 'library': ((38, F2 + 5.5, 50), (66, F2 + 3, 80)), 'office': ((72, F2 + 5.5, 50), (96, F2 + 3, 78)),
    'wardB': ((-40, F2 + 5.5, -8), (-74, F2 + 3, -8)), 'wbr1': ((-58, F2 + 5.5, -16), (-70, F2, -26)),
    'suite': ((-66, 5.5, 52), (-100, 6, 90)), 'obsroom': ((-40, F2 + 5.5, 96), (-62, F2 + 2, 80)),
    'morgue': ((30, -12.5, 52), (-24, -16, 96)), 'gen': ((38, -12.5, 50), (58, -14, 68)), 'chute': ((0, 5, 101), (0, -6, 126)),
    'subb': ((10, -40, 54), (-22, -40, 96)), 'vault': ((0, -40, 100), (0, -36, 122)), 'tunnel': ((-40, -12.5, 76), (-128, -14, 76)),
}
DOORS_PLAN = PN.DOORS
WALKS = [
    (0.0, (20, 52), (16, 66), (16, 92), (16, 95)),                       # theatre east pit stair to the gallery
    (0.0, (-16, 52), (-16, 66), (-16, 92), (-30, 92), (-30, 60)),        # west pit stair, along the gallery arm
    (0.0, (156, -28), (156, 1), (163, 1), (163, 30), (150, 33), (141.5, 42)),  # chapel aisle, east stair to the loft
    (0.0, (-43, 42), (-43, 50), (-43, 64), (-55, 64), (-55, 50), (-55, 44)),  # west stair to the doctors' corridor
    (-18.0, (-24, 52), (-24, 56.5), (-24, 99), (-10, 104)),                # morgue -> Sub-Level B
    (0.0, (0, 96), (0, 101), (0, 129), (8, 129), (8, 99), (8, 90)),        # theatre -> body chute -> morgue
    (0.0, (-122, 30), (-122, 37), (-122, 76), (-100, 76), (-38, 76), (-33, 76), (-33, 54), (-24, 52)),  # hydro -> steam tunnel -> morgue
    (0.0, (0, -24), (40, -8), (138, -8), (143.5, -8), (143.5, -26)),       # hall -> admissions -> chapel side aisle
    (0.0, (0, -24), (-16, -24), (-16, -14), (-30, -14), (-30, 2), (-108, 2), (-122, 2)),  # hall -> isolation -> hydro
    (-0.25, (29.5, -28), (29.5, -39), (96, -39), (96, -64), (130, -64)),      # hall -> garden
]
