# Last Stop kit helpers: the skill's warehouse helpers (imported by path, never copied) + our palette.
# Roblox space (X east, Y up, Z south), 1 stud ~ 1 ft (avatar 5.5), origin bottom centre, front -Z.
import sys, os
SK = os.environ.get('MAPSKILL', os.path.join(os.path.expanduser('~'), '.claude', 'skills', 'roblox-map-builder'))
sys.path.insert(0, os.path.join(SK, 'examples', 'warehouse'))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kitlib
from kitlib import *            # G, Prop, S, at, B, CY, T, Sub, lathe, prism_x, prism_z, quad, rbox, drop_bottom, SF, sphere ...
import ls_palette as CP
from pro_lib import Palette

G.PAL = Palette({k: v for k, v in CP.BASE.items()})
kitlib.PAL = G.PAL; PAL = G.PAL
G.GLOW.clear(); G.GLOW.update({k: v[0] for k, v in CP.GLOW.items()})
G.GLOW_E.clear(); G.GLOW_E.update({k: v[1] for k, v in CP.GLOW.items()})
