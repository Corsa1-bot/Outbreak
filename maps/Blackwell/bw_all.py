# Whole-building shell view (structure only): every room shell + the hall + roofs + ground. Zone dressing lives in bw_z*.py.
from bw_kit import *
import bw_plan as PN, bw_shell as SH
from bw_place import *

ROOF = True


def build():
    import bw_z1
    it = [i for i in bw_z1.build()]
    it += [static(SH.room_shell(r[0])) for r in PN.ROOMS if r[0] not in PN.SKIP]
    it.append(static(SH.hall_skin()))
    if ROOF:
        it += [static(SH.roof(*rf, i=i)) for i, rf in enumerate(PN.ROOFS)]
    it.append(static(SH.ground()))
    return it


LIGHTS = []
for r in PN.ROOMS:                 # preview fill: one lamp per 14 studs along each room (geometry check, not the look)
    lo, hi = PN.ybox(r); L = max(r[2] - r[1], r[4] - r[3]); n = max(1, int(L / 16))
    for k in range(n):
        t = (k + .5) / n
        x = r[1] + (r[2] - r[1]) * (t if r[2] - r[1] >= r[4] - r[3] else .5); z = r[3] + (r[4] - r[3]) * (t if r[2] - r[1] < r[4] - r[3] else .5)
        LIGHTS.append(('tube', (x, PN.yfloor(r, z) + min(r[6] - 2, 11), z)))
MOON = [((-120, 160, -220), (40, 0, 20), 9000000, 60)]
SHOTS = {'aerial': ((-170, 150, -230), (30, 0, 20), 30), 'aerial2': ((260, 140, 220), (20, 0, 20), 30),
         'front': ((0, 8, -120), (0, 20, 0), 24),
         'adm': ((40, 5.5, -8), (140, 4, -8)), 'iso': ((-40, 5.5, 2), (-110, 4, 2)), 'rear': ((130, 5.5, 42), (-60, 4, 42)),
         'wardA': ((40, 21.5, -8), (140, 20, -8)), 'docs': ((-60, 21.5, 42), (140, 20, 42)), 'theatre': ((-30, 21.5, 52), (20, 4, 96)),
         'chapel': ((155, 5.5, -32), (155, 8, 40)), 'suite': ((-70, 5.5, 52), (-100, 8, 96)), 'morgue': ((30, -12.5, 52), (-20, -16, 96)),
         'chute': ((0, 5, 101), (0, -6, 126)), 'day': ((40, 5.5, 0), (88, 3, 34)), 'cellS': ((-80, 5.5, -6), (-80, 3, -30)),
         'subb': ((-36, -40, 52), (30, -44, 118)), 'wardB': ((-40, 21.5, -8), (-74, 20, -8))}
ROOF = False
