# Blackwell floor plan (pure data). Map frame = the hall's: x east, y up, z NORTH (front doors face -z), 1 stud = 1 ft.
# Rooms are rectangles on WALL CENTRE-LINES (x0, x1, z0, z1); each room owns the inner 1 stud of every wall, so two rooms
# that share a line make a 2-stud wall. Rooms touching the hall use the hall's outer faces (x +-36, z -32 / 36).
# y = floor top, h = clear height. A sloped room has y = (y at z0, y at z1). zone = Z1..Z9 / WO (Warden) / VC (suite).
F1, F2, BS, SB = 0.0, 16.0, -18.0, -46.0
H1 = 14.0                     # clear storey height (ceiling 14, slab 14..16)

ROOMS = [
    # id        x0     x1     z0     z1     y      h     style     zone   name
    ('hall',   -36,    36,   -32,    36,   F1,   48,   'hall',    'Z1', 'Stair hall'),           # built by bw_hall
    ('work',   -62,   -36,   -32,    -4,   F1,   H1,   'work',    'Z1', "Porter's workshop"),
    # ---- east wing F1 (Z2)
    ('adm',     36,   140,   -14,    -2,   F1,   H1,   'adm',     'Z2', 'Admissions corridor'),
    ('day',     36,    90,    -2,    36,   F1,   H1,   'day',     'Z2', 'Day room'),
    ('porch',   36,    90,   -36,   -14,   F1,   H1,   'porch',   'Z2', 'Sun porch'),
    ('phx',     90,   102,    -2,    36,   F1,   H1,   'pharmc',  'Z2', 'Pharmacy corridor'),
    ('pharm',   90,   116,   -36,   -14,   F1,   H1,   'pharm',   'Z2', 'Pharmacy'),
    ('rec',    116,   140,   -36,   -14,   F1,   H1,   'office',  'Z2', 'Records'),
    ('staff',  102,   140,    -2,    36,   F1,   H1,   'staff',   'Z2', 'Staff room'),
    ('chapel', 140,   170,   -36,    48,   F1,   30,   'chapel',  'Z2', 'Chapel'),
    # ---- rear service ring F1 (Z6)
    ('rear',   -74,   140,    36,    48,   F1,   H1,   'service', 'Z6', 'Rear service corridor'),
    ('theatre', -36,   36,    48,   100,   F1,   30,   'theatre', 'Z6', 'Operating theatre'),
    ('laundry', 36,    84,    48,    84,   F1,   H1,   'laundry', 'Z6', 'Laundry'),
    ('lpassA',  84,    94,    48,    94,   F1,   H1,   'service', 'Z6', 'Laundry passage'),
    ('lpassB',  94,   140,    84,    94,   F1,   H1,   'service', 'Z6', 'Laundry passage'),
    ('kitchen', 94,   140,    48,    84,   F1,   H1,   'kitchen', 'Z6', 'Kitchen'),
    ('scrub',  -62,   -36,    72,   100,   F1,   H1,   'tile',    'Z6', 'Scrub room'),
    ('wstair', -62,   -36,    48,    72,   F1,   30,   'service', 'Z6', 'West stair'),
    # ---- west wing F1 (Z5)
    ('iso',   -110,   -36,    -4,     8,   F1,   H1,   'iso',     'Z5', 'Isolation corridor'),
    ('obsx',   -74,   -62,     8,    36,   F1,   H1,   'obs',     'Z5', 'Observation corridor'),
    ('cellN1',-110,   -74,     8,    22,   F1,   H1,   'cell',    'Z5', 'Seclusion dormitory'),
    ('cellN2',-110,   -74,    22,    36,   F1,   H1,   'cell',    'Z5', 'Seclusion dormitory'),
    ('bath',   -62,   -36,     8,    36,   F1,   H1,   'tile',    'Z5', 'Bathroom'),
    ('hydro', -134,  -110,   -32,    36,   F1,   H1,   'hydro',   'Z5', 'Hydrotherapy'),
    ('suite', -110,   -62,    48,   100,   F1,   28,   'suite',   'VC', 'Electrotherapy suite'),
] + [('cellS%d' % i, -110 + 8 * i, -102 + 8 * i, -32, -4, F1, H1, 'cell', 'Z5', 'Padded cell') for i in range(6)] + [
    # ---- Floor 2: Ward A (Z4)
    ('wardA',   36,   140,   -14,    -2,   F2,   H1,   'wardA',   'Z4', 'Ward A'),
    ('ra1',     36,    60,   -36,   -14,   F2,   H1,   'wardrm',  'Z4', 'Patient room'),
    ('ra2',     60,    84,   -36,   -14,   F2,   H1,   'wardrm',  'Z4', 'Patient room'),
    ('nurse',   84,   108,   -36,   -14,   F2,   H1,   'wardA',   'Z4', "Nurses' station"),
    ('ra3',    108,   124,   -36,   -14,   F2,   H1,   'wardrm',  'Z4', 'Patient room'),
    ('ra4',    124,   140,   -36,   -14,   F2,   H1,   'wardrm',  'Z4', 'Patient room'),
    ('ra5',     36,    63,    -2,    36,   F2,   H1,   'wardrm',  'Z4', 'Four-bed ward'),
    ('ra6',     63,    90,    -2,    36,   F2,   H1,   'wardrm',  'Z4', 'Four-bed ward'),
    ('slx',     90,   102,    -2,    36,   F2,   H1,   'tile',    'Z4', 'Sluice corridor'),
    ('ra7',    102,   121,    -2,    36,   F2,   H1,   'wardrm',  'Z4', 'Patient room'),
    ('ra8',    121,   140,    -2,    36,   F2,   H1,   'wardrm',  'Z4', 'Patient room'),
    # ---- Floor 2 rear (Z6) + offices
    ('docs',   -74,   140,    36,    48,   F2,   H1,   'docs',    'Z6', "Doctors' corridor"),
    ('library', 36,    70,    48,    84,   F2,   H1,   'office',  'Z6', 'Library'),
    ('off1',    70,   100,    48,    84,   F2,   H1,   'office',  'Z6', "Doctor's office"),
    ('off2',   100,   120,    48,    84,   F2,   H1,   'office',  'Z6', "Doctor's office"),
    ('headdoc',120,   140,    48,    84,   F2,   H1,   'office',  'Z6', "Head Doctor's office"),
    ('obsroom',-62,   -36,    72,   100,   F2,   H1,   'obs',     'VC', 'Observation room'),
    # ---- Floor 2 west: Ward B (Z7)
    ('wardB',  -74,   -36,   -14,    -2,   F2,   H1,   'wardB',   'Z7', 'Ward B'),
    ('wbr1',   -74,   -55,   -32,   -14,   F2,   H1,   'wardB',   'Z7', 'Patient room'),
    ('wbr2',   -55,   -36,   -32,   -14,   F2,   H1,   'wardB',   'Z7', 'Patient room'),
    ('wx',     -74,   -62,    -2,    36,   F2,   H1,   'wardB',   'Z7', 'West cross corridor'),
    ('wbr3',   -62,   -36,    -2,    20,   F2,   H1,   'wardB',   'Z7', 'Patient room'),
    ('wbr4',   -62,   -36,    20,    36,   F2,   H1,   'wardB',   'Z7', 'Linen room'),
    ('warden', -12,    12,   -46,   -32,   F2,   12,   'office',  'WO', "Warden's office"),
    # ---- basement (Z8) + Sub-Level B (Z9)
    ('morgue', -36,    36,    48,   100,   BS,   13,   'morgue',  'Z8', 'Morgue'),
    ('gen',     36,    62,    48,    72,   BS,   12,   'gen',     'Z8', 'Generator room'),
    ('chA',     -4,     4,   100,   126, (0, -9), 9,   'tunnel',  'Z8', 'Body chute'),
    ('chL',     -4,    12,   126,   136,   -9,    9,   'tunnel',  'Z8', 'Body chute'),
    ('chB',      4,    12,   100,   126, (-18, -9), 9, 'tunnel',  'Z8', 'Body chute'),
    ('stA',   -128,  -116,    36,    72, (0, -18), 9,  'tunnel',  'Z8', 'Steam tunnel stair'),
    ('stB',   -128,   -36,    72,    82,   BS,   10,   'tunnel',  'Z8', 'Steam tunnel'),
    ('subb',   -40,    40,    48,   122,   SB,   24,   'subb',    'Z9', 'Sub-Level B'),
]
ROOM = {r[0]: r for r in ROOMS}

# Doors on wall centre-lines: (x, z, width, floor y, head height above floor, kind). kind: door (hook: leaves + buy),
# open (plain opening, no leaf), cell (padded cell door hook, 4 wide), chain (power-locked), debris (opening blocked by a
# debris hook), board (boarded facade, no opening). Hall doors are listed so the neighbours cut the same opening.
DOORS = [
    (0, -32, 8, F1, 11, 'front'), (29.5, -32, 6, F1, 10, 'door'),
    (36, -8, 6, F1, 10, 'door'), (-36, -22, 6, F1, 10, 'open'), (-36, 2, 6, F1, 10, 'door'), (-26, 36, 6, F1, 10, 'debris'), (26, 36, 6, F1, 10, 'debris'),
    (64, -2, 6, F1, 10, 'door'), (64, 36, 6, F1, 10, 'door'), (90, 20, 6, F1, 10, 'door'), (62, -14, 6, F1, 10, 'door'), (60, -36, 6, F1, 10, 'debris'),
    (96, -2, 10, F1, 11, 'open'), (100, -14, 6, F1, 10, 'door'), (128, -14, 6, F1, 10, 'door'), (116, -26, 6, F1, 10, 'door'),
    (122, -2, 6, F1, 10, 'door'), (102, 14, 6, F1, 10, 'door'), (140, -8, 6, F1, 10, 'door'), (96, 36, 10, F1, 11, 'open'),
    (140, 42, 6, F1, 10, 'door'), (-20, 48, 6, F1, 10, 'door'), (20, 48, 6, F1, 10, 'door'), (60, 48, 6, F1, 10, 'door'),
    (88, 48, 6, F1, 9, 'open'), (116, 48, 6, F1, 10, 'door'), (84, 72, 6, F1, 9, 'door'), (94, 89, 6, F1, 9, 'open'), (124, 84, 6, F1, 9, 'door'),
    (-43, 48, 6, F1, 10, 'door'), (-68, 48, 8, F1, 11, 'chain'), (-62, 86, 6, F1, 10, 'door'), (-36, 86, 6, F1, 10, 'door'), (0, 100, 6, F1, 9, 'debris'),
    (-68, 36, 10, F1, 11, 'open'), (-68, 8, 10, F1, 11, 'open'), (-110, 2, 6, F1, 10, 'door'), (-49, 8, 6, F1, 10, 'door'), (-49, -4, 6, F1, 10, 'door'),
    (-92, 8, 4, F1, 8, 'cell'), (-74, 26, 4, F1, 8, 'cell'), (-122, 36, 6, F1, 9, 'debris'),
] + [(-106 + 8 * i, -4, 4, F1, 8, 'cell') for i in range(6)] + [
    # Floor 2
    (36, -6, 6, F2, 10, 'door'), (-36, -6, 6, F2, 10, 'door'), (-26, 36, 6, F2, 10, 'open'), (26, 36, 6, F2, 10, 'open'), (0, -32, 6, F2, 10, 'door'),
    (48, -14, 6, F2, 10, 'door'), (72, -14, 6, F2, 10, 'door'), (96, -14, 22, F2, 11, 'open'), (116, -14, 6, F2, 10, 'door'), (132, -14, 6, F2, 10, 'door'),
    (50, -2, 6, F2, 10, 'door'), (76, -2, 6, F2, 10, 'door'), (96, -2, 10, F2, 11, 'open'), (112, -2, 6, F2, 10, 'door'), (130, -2, 6, F2, 10, 'door'),
    (96, 36, 10, F2, 11, 'open'), (52, 48, 6, F2, 10, 'door'), (85, 48, 6, F2, 10, 'door'), (110, 48, 6, F2, 10, 'door'), (130, 48, 6, F2, 10, 'door'),
    (140, 42, 6, F2, 10, 'door'), (-31, 48, 6, F2, 10, 'open'), (31, 48, 6, F2, 10, 'open'), (-55, 48, 6, F2, 10, 'open'), (-36, 86, 6, F2, 10, 'door'),
    (-68, 36, 10, F2, 11, 'open'), (-64, -14, 6, F2, 10, 'door'), (-45, -14, 6, F2, 10, 'door'), (-68, -2, 10, F2, 11, 'open'),
    (-49, -2, 6, F2, 10, 'door'), (-49, 36, 6, F2, 10, 'door'), (140, -8, 6, F2, 10, 'board'), (-74, -8, 6, F2, 10, 'board'),
    # basement
    (36, 60, 6, BS, 9, 'door'), (8, 100, 6, BS, 8, 'open'), (0, 126, 6, -9, 8, 'open'), (8, 126, 6, -9, 8, 'open'),
    (-122, 72, 6, BS, 7.9, 'open'), (-36, 77, 6, BS, 7.6, 'door'),
]

# Explicit windows: (x, z, width, sill above floor, head above floor, floor y, kind). zwin = zombie window (boarded
# hook, no bars), obs = interior wired-glass observation window. Barred windows on the facades are placed automatically.
WINDOWS = [
    (-21, -32, 6, 3, 14.5, F1, 'hallwin'), (-11, -32, 6, 3, 14.5, F1, 'hallwin'), (11, -32, 6, 3, 14.5, F1, 'hallwin'), (21, -32, 6, 3, 14.5, F1, 'hallwin'),
    (-18, -32, 5, 3, 14.5, F2, 'hallwin'), (18, -32, 5, 3, 14.5, F2, 'hallwin'), (-18, -32, 5, 3, 13.5, 32.0, 'hallwin'), (18, -32, 5, 3, 13.5, 32.0, 'hallwin'),
    (0, 36, 12, 33.5, 46.5, F1, 'arch'),
    (-49, -32, 6, 3, 10, F1, 'zwin'), (76, -36, 6, 3, 10, F1, 'zwin'),
    (-134, -14, 6, 3, 10, F1, 'zwin'), (-134, 16, 6, 3, 10, F1, 'zwin'),
    (140, 70, 6, 3, 10, F1, 'zwin'),
    (-74, 15, 8, 3, 8, F1, 'obs'), (-74, 32, 4, 3, 8, F1, 'obs'), (-62, 86, 16, 3, 9, F2, 'obs'),
]
# interior wall sides that are open (no wall): (room, side) - the nurses' station opens wide onto Ward A, etc.
OPEN_SIDES = set()
# rooms whose walls are not built here (hall: bw_hall; the double-height chapel / theatre / suite are normal rooms)
SKIP = {'hall'}

# roofs (slate): (x0, x1, z0, z1, eave y, rise, kind) kind hip | gable_z | gable_x | flat
ROOFS = [
    (-36, 36, -32, 36, 50, 16, 'hip'), (36, 140, -36, 36, 32, 12, 'hip'), (-74, 140, 36, 48, 32, 0, 'flat'),
    (36, 140, 48, 84, 32, 12, 'hip'), (84, 140, 84, 94, 16, 3, 'flat'), (140, 170, -36, 48, 32, 16, 'gable_z'),
    (-36, 36, 48, 100, 32, 12, 'hip'), (-74, -36, -32, 36, 32, 12, 'hip'), (-110, -74, -32, 36, 16, 8, 'hip'),
    (-134, -110, -32, 36, 16, 8, 'hip'), (-110, -62, 48, 100, 30, 12, 'hip'), (-62, -36, 48, 100, 32, 10, 'gable_z'),
    (-12, 12, -46, -32, 30, 8, 'gable_z'), (-5, 13, 100, 116, 9.5, 0, 'flat'), (-129, -115, 36, 52, 9.5, 0, 'flat'),
]
NOWIN = {('chapel', 'E'): (18, 50), ('chapel', 'W'): (-99, 99), ('theatre', 'S'): (-99, 99)}
GARDEN = (26, 140, -92, -36)          # walled airing court (wall centre-lines)
GROUND = (-200, 230, -170, 190)
GROUND_HOLES = [(-4, 4, 100, 126), (-4, 12, 126, 134), (-128, -116, 36, 54)]       # tunnel tops that rise to the surface


def yfloor(r, z=None):
    y = r[5]
    if isinstance(y, tuple):
        if z is None: return min(y)
        t = (z - r[3]) / (r[4] - r[3]); return y[0] + (y[1] - y[0]) * t
    return y


def ybox(r):
    """(lowest floor, highest ceiling) of a room"""
    y = r[5]; lo = min(y) if isinstance(y, tuple) else y; hi = (max(y) if isinstance(y, tuple) else y) + r[6]
    return lo, hi


def room_at(x, z, y, skip=None):
    for r in ROOMS:
        if r[0] == skip: continue
        lo, hi = ybox(r)
        if r[1] < x < r[2] and r[3] < z < r[4] and lo - .5 <= y <= hi + 2.5: return r
    return None
