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
    'arch': ((-6, 5.5, -22), (40, 6.5, -20.5)), 'loggia': ((42, 5.5, -13), (130, 3, -30)), 'arcade': ((88, 6, -82), (88, 7, -30)),
    'rec': ((40, 5.5, -6), (100, 4, 28)), 'rec2': ((130, 5.5, 30), (60, 4, -6)), 'chapel': ((143, 5.5, 10), (156, 6, -30)),
    'ward': ((-40, 5.5, 10), (-100, 4, 26)), 'cell': ((-102, 6, -6), (-102, 2, -28)), 'great': ((40, F2 + 5.5, -30), (130, F2 + 2, 20)),
    'library': ((40, F2 + 5.5, 50), (80, F2 + 3, 80)), 'rear': ((90, 5.5, 42), (-60, 4, 42)), 'descent': ((79, 5.5, 40), (79, -10, 80)),
    'descent2': ((79, -12.5, 93), (79, -4, 55)), 'gen': ((68, -12.5, 92), (40, -15, 56)), 'laundry': ((70, 5.5, 50), (40, 3, 80)),
    'garden': ((40, 6, -40), (100, 3, -80)), 'theatre': ((-30, F2 + 5.5, 52), (14, 4, 92)), 'suite': ((-66, 5.5, 52), (-100, 6, 90)),
}
DOORS_PLAN = PN.DOORS
WALKS = [
    (0.0, (20, 52), (16, 66), (16, 92), (16, 95)),                       # theatre east pit stair to the gallery
    (0.0, (-16, 52), (-16, 66), (-16, 92), (-30, 92), (-30, 60)),        # west pit stair, along the gallery arm
    (0.0, (152.75, -28), (152.75, 1), (163, 1), (163, 30), (150, 33)),         # chapel aisle, east stair to the loft
    (0.0, (-43, 42), (-43, 50), (-43, 64), (-55, 64), (-55, 50), (-55, 44)),  # west stair to the doctors' landing
    (-18.0, (-24, 52), (-24, 56.5), (-24, 99), (-10, 104)),                # morgue -> Sub-Level B
    (0.0, (-4, 96), (-4, 101), (-4, 131), (8, 131), (8, 99), (8, 90)),        # theatre -> body chute -> morgue
    (0.0, (79, 40), (79, 50), (79, 90), (66, 90), (56, 84), (41, 76), (40, 60), (30, 60)),     # rear corridor -> grand descent -> generator hall -> morgue
    (0.0, (-2, -24), (20, -20.5), (40, -20.5), (88, -20.5), (88, -40), (88, -52)),   # hall -> grand arch -> loggia -> garden
    (0.0, (-2, -24), (26, -16), (26, 12), (60, 12), (70, 0), (100, 0), (106, 10), (130, 10), (143, 10), (152.75, 10), (152.75, -20)),  # hall -> recreation hall -> chapel
    (0.0, (-14, -20), (-14, 8), (-100, 8), (-102, -2), (-102, -20)),        # hall -> seclusion ward -> a padded cell
    (16.0, (30, -10), (30, -6), (50, -6), (88, -12), (100, -6)),             # gallery -> great ward
]
