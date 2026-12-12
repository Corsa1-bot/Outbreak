# Blackwell floor plan (pure data). Map frame = the hall's: x east, y up, z NORTH (front doors face -z), 1 stud = 1 ft.
# Rooms are rectangles on WALL CENTRE-LINES (x0, x1, z0, z1); each room owns the inner 1 stud of every wall, so two rooms
# that share a line make a 2-stud wall. Rooms touching the hall use the hall's outer faces (x +-36, z -32 / 36).
# y = floor top, h = clear height. A sloped room has y = (y at z0, y at z1). zone = Z1..Z9 / WO (Warden's office) /
# X = closed (user 2026-12-11 rework: no playable Floor 2; the shells stay so the outside still reads two storeys, but no
# doors, props, lights, zone volumes or anchors go in them).
F1, F2, BS, SB = 0.0, 16.0, -18.0, -46.0
H1 = 14.0                     # clear storey height (ceiling 14, slab 14..16)

ROOMS = [
    # id        x0     x1     z0     z1     y      h     style     zone   name
    # v2 (2026-12-10): fewer, bigger, named spaces - every room is a place players can name and remember
    ('hall',   -36,    36,   -32,    36,   F1,   48,   'hall',    'Z1', 'Stair hall'),           # built by bw_hall
    ('work',   -62,   -36,   -32,    -4,   F1,   H1,   'work',    'Z1', "Porter's workshop"),
    # ---- Z2: the sun loggia (open arcade onto the airing court) - through the grand arch off the hall
    ('loggia',  36,   140,   -36,   -10,   F1,   H1,   'porch',   'Z2', 'Sun loggia'),
    # ---- Z3: recreation hall (stage, piano, fireplace) + chapel
    ('rec',     36,   140,   -10,    36,   F1,   H1,   'day',     'Z3', 'Recreation hall'),
    ('chapel', 140,   170,   -36,    48,   F1,   30,   'chapel',  'Z3', 'Chapel'),
    # ---- Z4: seclusion ward (one open ward of cages) + three padded cells
    ('ward',  -110,   -36,    -4,    36,   F1,   H1,   'iso',     'Z4', 'Seclusion ward'),
] + [('cellS%d' % i, -110 + 16 * i, -94 + 16 * i, -32, -4, F1, H1, 'cell', 'Z4', 'Padded cell') for i in range(3)] + [
    # ---- Z5: rear service corridor, operating theatre, laundry, west stair, scrub room
    ('rear',   -80,    96,    36,    48,   F1,   H1,   'service', 'Z5', 'Rear service corridor'),
    ('theatre', -36,   36,    48,   100,   F1,   30,   'theatre', 'Z5', 'Operating theatre'),
    ('laundry', 36,    72,    48,    84,   F1,   H1,   'laundry', 'Z5', 'Laundry'),
    ('scrub',  -62,   -36,    72,   100,   F1,   H1,   'tile',    'Z5', 'Scrub room'),
    # the old west stair hall: the stair is gone (2026-12-11), a double-height records store (archive stacks) instead
    ('records', -62,  -36,    48,    72,   F1,   30,   'office',  'Z5', 'Records store'),
    # the old electrotherapy suite: its Vault Cell moved to the morgue (2026-12-11); the room joins Z5 (open arch)
    ('suite', -110,   -62,    48,   100,   F1,   28,   'suite',   'Z5', 'Electrotherapy suite'),
    # ---- Floor 2: closed shells (X). The doctors' landing is split: its middle (over the rear corridor, between the
    # hall and the theatre) is the Warden's office, reached from the theatre gallery (a kept raised part), locked until power
    ('great',   36,   140,   -36,    36,   F2,   H1,   'wardA',   'X',  'Great ward (closed)'),
    ('docsW',  -74,   -62,    36,    48,   F2,   H1,   'docs',    'X',  "Doctors' landing (closed)"),
    ('warden', -62,   -36,    36,    48,   F2,   H1,   'office',  'WO', "Warden's office"),            # desk, seal, recorder
    ('wardenhall', -36, 36,   36,    48,   F2,   H1,   'office',  'WO', "Warden's gallery"),           # through-route, 2 doors
    ('docsE',   36,    96,    36,    48,   F2,   H1,   'docs',    'X',  "Doctors' landing (closed)"),
    ('library', 36,    86,    48,    84,   F2,   H1,   'office',  'X',  'Library (closed)'),
    ('porchrm', -12,   12,   -46,   -32,   F2,   12,   'office',  'X',  'Porch office (closed)'),
    # ---- basement (Z8): the grand descent off the rear corridor, generator hall, morgue, body chute; Sub-Level B (Z9)
    ('descent', 72,    86,    48,    96,   BS,   32,   'descent', 'Z8', 'Grand descent'),
    ('gen',     36,    72,    48,    96,   BS,   12,   'gen',     'Z8', 'Generator hall'),
    ('morgue', -36,    36,    48,   100,   BS,   13,   'morgue',  'Z8', 'Morgue'),
    # the chute: two 12-wide ramps (9.5 clear, 10 tall; they were 8 wide = 5.5 clear: user 2026-12-11 'corridors not
    # wide/high enough') joined by a landing passage
    ('chA',    -10,     2,   100,   126, (0, -10), 10, 'tunnel',  'Z8', 'Body chute'),
    ('chL',    -10,    14,   126,   138,  -10,   10,  'tunnel',  'Z8', 'Body chute'),
    ('chB',      2,    14,   100,   126, (-18, -10), 10, 'tunnel', 'Z8', 'Body chute'),
    ('subb',   -40,    40,    48,   122,   SB,   24,   'subb',    'Z9', 'Sub-Level B'),
]
ROOM = {r[0]: r for r in ROOMS}

# Doors on wall centre-lines: (x, z, width, floor y, head height above floor, kind). kind: door (hook: Last Stop double
# doors, 8 x 9, or the 12-wide garden gate), open (plain opening, no leaf), cell (padded cell door hook, 4 wide), chain
# (power-locked), debris (opening blocked by a debris hook), board (boarded facade, no opening), power (a door hook that
# only the generator opens: the Warden's office). Hall doors are listed so
# the neighbours cut the same opening (bw_hall.DOORS cuts the hall's own side).
# wall-backed kit fixtures spawned at runtime: (room, wall, along0, along1) where the dado rail + skirting stop. The shared
# gunsmith bench (Last Stop kit, 7.5 wide, back on the workshop west wall at z -18; its pegboard is 7.02 wide)
FIXTURE_CUTS = [('work', 'W', -21.8, -14.2)]
DW, DH = 8.0, 9.5                       # wing doors: Last Stop's double doors (two 3.8 x 8.6 leaves) in a 8 x 9.5 opening
DOORS = [
    (0, -32, 8, F1, 11, 'front'),
    (36, -20.5, 12, F1, 12, 'door'),                                         # THE GRAND ARCH: hall -> sun loggia + garden
    (-36, -22.5, 7, F1, 10, 'open'), (-36, 8, DW, F1, DH, 'door'), (36, 12, DW, F1, DH, 'door'),
    (-26, 36, DW, F1, DH, 'debris'), (26, 36, DW, F1, DH, 'debris'),
] + [(x, -36, 10, F1, 11, 'open') for x in (56, 72, 88, 104, 120)] + [          # loggia arcade onto the garden
    (88, -10, DW, F1, DH, 'door'), (140, 10, 10, F1, 11, 'open'), (64, 36, DW, F1, DH, 'door'),
    (54, 48, 10, F1, 11, 'open'), (79, 48, DW, F1, DH, 'door'),             # laundry; the grand descent (Z8 buy)
    (-20, 48, 8, F1, 10, 'open'), (20, 48, 8, F1, 10, 'open'), (-43, 48, 8, F1, 10, 'open'),
    (-71, 48, DW, F1, DH, 'open'), (-36, 86, 8, F1, 10, 'open'), (-4, 100, 7, F1, 9.5, 'debris'),
    (-56, 72, DW, F1, DH, 'open'),                                           # records store -> scrub room (a loop)
    (-68, 36, DW, F1, DH, 'door'), (-49, -4, DW, F1, DH, 'door'),
] + [(-102 + 16 * i, -4, 6, F1, 9, 'cell') for i in range(3)] + [
    # Floor 2 is closed (its hall openings are walled + boarded in bw_hall); only the Warden's office opens, from the two
    # theatre gallery arms (two doors: no dead end), when the power comes on
    (-31, 48, 6, F2, 9, 'power'), (31, 48, 6, F2, 9, 'power'), (-36, 42, DW, F2, DH, 'open'),
    # basement
    (36, 60, 10, BS, 10, 'open'), (72, 90, 8, BS, 10, 'open'), (8, 100, 8, BS, 9.5, 'open'), (-4, 126, 8, -10, 9.5, 'open'), (8, 126, 8, -10, 9.5, 'open'),
]

# Explicit windows: (x, z, width, sill above floor, head above floor, floor y, kind). zwin = zombie window (boarded
# hook, no bars), obs = interior wired-glass observation window. Barred windows on the facades are placed automatically.
WINDOWS = [
    (-21, -32, 6, 3, 14.5, F1, 'hallwin'), (-11, -32, 6, 3, 14.5, F1, 'hallwin'), (11, -32, 6, 3, 14.5, F1, 'hallwin'), (21, -32, 6, 3, 14.5, F1, 'hallwin'),
    (-18, -32, 5, 3, 14.5, F2, 'hallwin'), (18, -32, 5, 3, 14.5, F2, 'hallwin'), (-18, -32, 5, 3, 13.5, 32.0, 'hallwin'), (18, -32, 5, 3, 13.5, 32.0, 'hallwin'),
    (0, 36, 12, 33.5, 46.5, F1, 'arch'),
    (-49, -32, 6, 3, 10, F1, 'zwin'), (118, 36, 6, 3, 10, F1, 'zwin'), (170, -20, 6, 3, 10, F1, 'zwin'),
    (-110, 8, 6, 3, 10, F1, 'zwin'), (-110, 26, 6, 3, 10, F1, 'zwin'), (58, 84, 6, 3, 10, F1, 'zwin'),
    (-62, 86, 12, 3, 9, F1, 'obs'),                                        # scrub room looks into the Vault Cell suite
]
# interior wall sides that are open (no wall): (room, side) - the nurses' station opens wide onto Ward A, etc.
OPEN_SIDES = set()
# rooms whose walls are not built here (hall: bw_hall; the double-height chapel / theatre / suite are normal rooms)
SKIP = {'hall'}

# roofs (slate): (x0, x1, z0, z1, eave y, rise, kind) kind hip | gable_z | gable_x | flat
ROOFS = [
    (-36, 36, -32, 36, 50, 16, 'hip'), (36, 140, -36, 36, 32, 12, 'hip'), (-74, 96, 36, 48, 32, 0, 'flat'), (-80, -74, 36, 48, 16, 0, 'flat'),
    (36, 86, 48, 84, 32, 10, 'hip'), (72, 86, 84, 96, 16, 0, 'flat'), (140, 170, -36, 48, 32, 16, 'gable_z'),
    (-36, 36, 48, 100, 32, 12, 'hip'), (-110, -36, -32, 36, 16, 8, 'hip'),
    (-110, -62, 48, 100, 30, 12, 'hip'), (-62, -36, 48, 72, 32, 8, 'hip'), (-62, -36, 72, 100, 16, 6, 'hip'),
    (-12, 12, -46, -32, 30, 8, 'gable_z'), (-11, 15, 100, 126, 11.9, 0, 'flat'),
]
NOWIN = {('chapel', 'E'): (18, 50), ('chapel', 'W'): (-99, 99), ('theatre', 'S'): (-99, 99), ('loggia', 'S'): (-99, 99)}
GARDEN = (36, 140, -92, -36)          # walled airing court (wall centre-lines), opening off the loggia arcade
GROUND = (-180, 230, -170, 180)
GROUND_HOLES = [(-10, 2, 100, 126), (-10, 14, 126, 136), (72, 86, 48, 96)]       # the chute tops that rise to the surface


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
