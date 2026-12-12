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
    'ward': ((-40, 5.5, 10), (-100, 4, 26)), 'cell': ((-102, 6, -6), (-102, 2, -28)), 'office': ((-30, F2 + 5.5, 44), (10, F2 + 3, 42)),
    'vcbay': ((30, -12.5, 60), (-4, -14, 80)), 'seal': ((-8, -12.5, 58), (-24, -18, 76)), 'landing': ((0, 6, -6), (0, 9, 30)), 'collapse': ((-4, 10.5, 28), (16, 4, 17)), 'rear': ((90, 5.5, 42), (-60, 4, 42)), 'descent': ((79, 5.5, 40), (79, -10, 80)),
    'descent2': ((79, -12.5, 93), (79, -4, 55)), 'gen': ((68, -12.5, 92), (40, -15, 56)), 'laundry': ((70, 5.5, 50), (40, 3, 80)),
    'garden': ((40, 6, -40), (100, 3, -80)), 'theatre': ((-30, F2 + 5.5, 52), (14, 4, 92)), 'suite': ((-66, 5.5, 52), (-100, 6, 90)),
}
DOORS_PLAN = PN.DOORS
WALKS = [
    (0.0, (20, 52), (16, 66), (16, 92), (16, 95)),                       # theatre east pit stair to the gallery
    (0.0, (-16, 52), (-16, 66), (-16, 92), (-30, 92), (-30, 60)),        # west pit stair, along the gallery arm
    (0.0, (152.75, -28), (152.75, 1), (163, 1), (163, 30)),                    # chapel aisle, the east aisle under the closed loft
    (0.0, (-43, 42), (-43, 54), (-43, 70), (-56, 70), (-56, 76), (-48, 86), (-38, 86), (-31, 86)),  # rear -> records store -> scrub -> theatre
    (-18.0, (-24, 52), (-24, 56.5), (-24, 99), (-10, 104)),                # morgue -> Sub-Level B (after the R15 boss: the hatch is a door hook)
    (0.0, (-4, 96), (-4, 101), (-4, 131), (8, 131), (8, 99), (8, 90)),        # theatre -> body chute -> morgue
    (0.0, (79, 40), (79, 50), (79, 90), (66, 90), (56, 84), (41, 76), (40, 60), (30, 60)),     # rear corridor -> grand descent -> generator hall -> morgue
    (-18.0, (34, 60), (6, 62), (6, 86), (-14, 86), (-14, 68), (4, 68)),   # morgue: round the Vault Cell plinth
    (0.0, (-2, -24), (20, -20.5), (40, -20.5), (88, -20.5), (88, -40), (88, -52)),   # hall -> grand arch -> loggia -> garden
    (0.0, (-2, -24), (26, -16), (26, 12), (60, 12), (70, 0), (100, 0), (106, 10), (130, 10), (143, 10), (152.75, 10), (152.75, -20)),  # hall -> recreation hall -> chapel
    (0.0, (-14, -20), (-14, 8), (-100, 8), (-102, -2), (-102, -20)),        # hall -> seclusion ward -> a padded cell
    (0.0, (-71, 42), (-71, 56), (-80, 70), (-90, 86)),                       # rear corridor -> the electrotherapy suite (open arch)
    (16.0, (-31, 60), (-31, 51), (-31, 42), (31, 42), (31, 51), (31, 60)),   # gallery -> Warden's gallery -> gallery (power doors)
    (16.0, (-30, 42), (-40, 42), (-46, 42)),                                  # into the Warden's office proper
    (0.0, (-2, -24), (-16, -18), (-16, 22)), (0.0, (-2, -24), (19, -20), (19, 10), (16, 22)),   # hall floor to the landing's moved fuse / file spots
]
