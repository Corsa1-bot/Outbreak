# Blackwell ambience placement for World/Mist (client): ash tiles over the open ground, ground mist on the airing court,
# the front drive and the lawn round the wings, a misty wall along the grounds' edge, halos under the gas lamps, mist
# where zombies come over the garden gate, thin floor haze in Sub-Level B, and the roofed rects that count as indoors.
# Pure data: plan rects from bw_plan.py (no Blender); lamps + outdoor zombie spawns from a READ-ONLY place dump
# (tools/map/atmos_dump.luau -> maps/Blackwell/atmos_place.json), so a lamp the user moved or deleted follows the place.
# Run: python maps/Blackwell/bw_atmos.py   -> src/shared/Config/BlackwellMist.luau
import json, math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bw_plan as PN

GY = -0.25                                         # ground top outside (bw_zones.GY)
# World/Backdrop: the painted woods on a superellipse round the grounds (every corner of the lawn inside, mid-sides
# ~45 out), and a far-ground frame of the lawn's own grass out under it so no void shows between them
BD_C, BD_A, BD_B, BD_N = ((PN.GROUND[0] + PN.GROUND[1]) / 2, (PN.GROUND[2] + PN.GROUND[3]) / 2), 250.0, 216.0, 6
FAR = 100                                          # far-ground frame width past the lawn edge


def backdrop_k(x, z):
    return abs((x - BD_C[0]) / BD_A) ** BD_N + abs((z - BD_C[1]) / BD_B) ** BD_N
gx0, gx1, gz0, gz1 = PN.GROUND
TILE = 24                                          # ash tiles: small so none reaches in under an eave
ROOFS = [(r[0], r[1], r[2], r[3], r[4]) for r in PN.ROOFS]


def roofed(x0, x1, z0, z1, pad=0.0):
    return any(x0 < r[1] + pad and x1 > r[0] - pad and z0 < r[3] + pad and z1 > r[2] - pad for r in ROOFS)


def dist_roof(x, z):
    best = 1e9
    for r in ROOFS:
        dx = max(r[0] - x, 0, x - r[1]); dz = max(r[2] - z, 0, z - r[3]); best = min(best, math.hypot(dx, dz))
    return best


def in_garden(x, z, pad=0.0):
    a, b, c, d = PN.GARDEN
    return a - pad < x < b + pad and c - pad < z < d + pad


def in_hole(x, z, pad=0.0):
    return any(a - pad < x < b + pad and c - pad < z < d + pad for a, b, c, d in PN.GROUND_HOLES)


# ---- place dump (read-only Studio script) or the plan's own lamps (bw_zones: garden + front drive gas lamps)
dump_path = os.path.join(HERE, 'atmos_place.json')
if os.path.exists(dump_path):
    dump = json.load(open(dump_path))
    lamps = [(l['name'], l['pos'], l.get('color', '#ffd9a0'), l.get('power', True)) for l in dump['lamps']]
    # window spawns only: the garden's own ground spawns stand in a walkable corner (a spawn bank there washed the
    # gazebo out grey in Play 2026-12-14); the court has its ground mist already
    spawns = [tuple(s) for s in dump['spawns'] if not in_garden(s[0], s[2])]
    src = 'place dump'
else:
    pts = [(81.16, -54.27), (94.84, -73.73), (42, -43), (134, -43), (134, -69.5), (-30, -60), (30, -60)]
    lamps = [('Light_pendant_%d' % (121 + i), (x, 10.4, z), '#ffd9a0', True) for i, (x, z) in enumerate(pts)]
    spawns = [(100, GY, -100)]                     # behind the boarded garden gate (zombies climb over it)
    src = 'plan fallback'

# ---- ash tiles: open ground within 30 of a building or in the garden / front drive, never touching a roof rect
tiles = []
zs = PN.GARDEN[3] - TILE * ((PN.GARDEN[3] - gz0) // TILE)   # rows aligned to the loggia's arcade line: the last row ends on it
for x in range(gx0 + (PN.GARDEN[0] - gx0) % TILE, gx1, TILE):
    for z in range(int(zs), gz1, TILE):
        cx, cz = x + TILE / 2, z + TILE / 2
        if roofed(x, x + TILE, z, z + TILE, 1.0):
            continue
        near = dist_roof(cx, cz) < 30 or in_garden(cx, cz, 12) or (-70 < cx < 70 and -160 < cz < -40)
        if near:
            tiles.append((cx, cz))

# ---- ground mist: the airing court on an even grid (clear of the loggia arcade), the front drive, a sparse lawn band
ground = []


def add_ground(x, z, sp):
    if roofed(x - 3, x + 3, z - 3, z + 3, 2.0) or in_hole(x, z, 6):
        return
    if all((x - a) ** 2 + (z - b) ** 2 >= sp * sp for a, b in ground):
        ground.append((x, z))


a, b, c, d = PN.GARDEN
nx, nz = 5, 3
for i in range(nx):
    for j in range(nz):
        add_ground(a + 4 + (i + .5) * (b - a - 8) / nx, c + 4 + (j + .5) * (d - 12 - c - 4) / nz, 12)
for x in range(-60, 61, 20):                       # the front drive + lawn in front of the porch (seen from the hall)
    for z in range(-140, -50, 22):
        add_ground(x, z, 16)
for x in range(gx0 + 12, gx1 - 11, 26):             # lawn band round the wings (seen through the barred windows)
    for z in range(gz0 + 12, gz1 - 11, 26):
        if 8 < dist_roof(x, z) < 50 and not in_garden(x, z, 4):
            add_ground(x, z, 20)

# ---- misty wall along the grounds' edge: ring 1 on the lawn's last strip, rings 2-3 past it (over the backdrop's foot)
forest = []
for ring, (off, sp) in enumerate(((-6, 16), (10, 22), (24, 30)), 1):
    x0, x1, z0, z1 = gx0 - off, gx1 + off, gz0 - off, gz1 + off
    for (ax, az, bx, bz, ox, oz) in ((x0, z0, x1, z0, 0, -1), (x1, z0, x1, z1, 1, 0), (x1, z1, x0, z1, 0, 1), (x0, z1, x0, z0, -1, 0)):
        L = math.hypot(bx - ax, bz - az); n = max(1, int(L // sp))
        for k in range(n):
            t = (k + .5) / n; x, z = ax + (bx - ax) * t, az + (bz - az) * t
            # the corners lean out diagonally so the wall rolls in from both sides there
            ex, ez = ox, oz
            if t < .12 or t > .88:
                cxn = (1 if x > (gx0 + gx1) / 2 else -1); czn = (1 if z > (gz0 + gz1) / 2 else -1)
                ex, ez = cxn * .71, czn * .71
            if backdrop_k(x, z) < 0.92:                # behind the painted woods a puff only costs fill rate
                forest.append((ring, x, GY, z, ex, ez))

# ---- windows for moonlight shafts: every glazed window of a playable room (bw_shell's own auto facade windows + the
# hall's front windows) and the loggia's open arcade; { x, y, z (inner face, upper pane), inward x, inward z, width,
# pane height }. World/Mist keeps only the ones on the moon's side and aims each shaft from the live moon direction.
import types
sys.modules.setdefault('bw_kit', types.ModuleType('bw_kit'))       # bw_shell's geometry helpers need Blender; not used here
import bw_shell as SH
windows = []
for r in PN.ROOMS:
    if r[8] in ('X', 'WO') or r[0] == 'hall':                     # (the Warden's office keeps its pilot moonlight)
        continue
    st = SH.STY.get(r[7])
    if st is None:
        continue
    for w in 'SNWE':
        sd = SH.Side(r, w)
        ops = SH.auto_windows(sd, st) + [o for o in SH.openings(sd) if o[4] == 'hallwin']
        if r[0] == 'loggia' and w == 'S':
            ops += [o for o in SH.openings(sd) if o[4] == 'open']
        for a0, a1, y0, y1, kind, _ in ops:
            a = (a0 + a1) / 2; yt = y1 - min(2.0, (y1 - y0) * .25)
            x, z = (a, sd.inner) if sd.ax == 'x' else (sd.inner, a)
            nx, nz = (0, sd.n) if sd.ax == 'x' else (sd.n, 0)
            windows.append((x, yt, z, nx, nz, a1 - a0, y1 - y0, PN.ybox(r)[0]))
for x, z, w, s0, s1, y, kind in PN.WINDOWS:                      # the stair hall's tall front windows (bw_hall)
    if kind == 'hallwin' and -36 < x < 36 and z == -32:
        windows.append((x, y + s1 - 2.0, -31.0, 0, 1, w, s1 - s0, 0.0 if y < 8 else 16.0))   # F2+ lands on the gallery deck

# ---- ceilings for the dust that sifts down: playable rooms { x0, x1, z0, z1, ceiling y } (inset off the walls)
ceilings = []
for r in PN.ROOMS:
    if r[8] == 'X' or r[0] in ('hall', 'chA', 'chB', 'chL'):
        continue
    lo, hi = PN.ybox(r)
    ceilings.append((r[1] + 2, r[2] - 2, r[3] + 2, r[4] - 2, lo, hi - .2))
ceilings.append((-34, 34, -30, 34, 0.0, 14.0))                     # the hall: under the gallery deck (F2 slab ~14)

# ---- Sub-Level B: thin floor haze (indoor, cold), a 3 x 3 grid inside the room rect
subb = PN.ROOM['subb']
floor = [(subb[1] + (i + .5) * (subb[2] - subb[1]) / 3, PN.SB, subb[3] + (j + .5) * (subb[4] - subb[3]) / 3) for i in range(3) for j in range(3)]

f = lambda v: '%g' % round(v, 2)
out = ['-- GENERATED by maps/Blackwell/bw_atmos.py (%s): placement for World/Mist (client). Do not hand-edit.' % src,
       'local M = {}',
       'M.Bounds = { %d, %d, %d, %d } -- grounds x0, x1, z0, z1' % (gx0, gx1, gz0, gz1),
       'M.TileSize = %d -- ash tiles (open ground only)' % TILE,
       'M.Tiles = {\n' + '\n'.join('\t{ %s, %s },' % (f(x), f(z)) for x, z in tiles) + '\n}',
       '-- misty wall: { ring (1 = edge .. 3 = deep), x, ground y, z, outward x, outward z }',
       'M.Forest = {\n' + '\n'.join('\t{ %d, %s, %s, %s, %s, %s },' % (r, f(x), f(y), f(z), f(ox), f(oz)) for r, x, y, z, ox, oz in forest) + '\n}',
       'M.Spawns = {\n' + '\n'.join('\tVector3.new(%s, %s, %s),' % tuple(f(v) for v in s) for s in spawns) + '\n}',
       'M.Ground = {\n' + '\n'.join('\tVector3.new(%s, %s, %s),' % (f(x), f(GY), f(z)) for x, z in ground) + '\n}',
       '-- outdoor lamps with a fixture: { name, position, colour, power-gated, light shaft }',
       'M.Lamps = {\n' + '\n'.join('\t{ "%s", Vector3.new(%s, %s, %s), Color3.fromHex("%s"), %s, true },' % (n, f(p[0]), f(p[1]), f(p[2]), c, 'true' if pw else 'false') for n, p, c, pw in lamps) + '\n}',
       'M.Fires = {}',
       '-- World/Backdrop: superellipse { centre x, centre z, half x, half z, power }, panels, and the far-ground frame',
       'M.Backdrop = { %s, %s, %s, %s, %d }' % (f(BD_C[0]), f(BD_C[1]), f(BD_A), f(BD_B), BD_N),
       'M.BackdropPanels = 12',
       'M.FarGround = { %d, %d, %d, %d, %s, %d } -- lawn x0, x1, z0, z1, top y, frame width (Grass, the lawn colour)' % (gx0, gx1, gz0, gz1, f(GY - 0.02), FAR),
       '-- windows (moonlight shafts): { x, y, z, inward x, inward z, width, pane height, floor y }',
       'M.Windows = {\n' + '\n'.join('\t{ %s, %s, %s, %s, %s, %s, %s, %s },' % tuple(f(v) for v in w) for w in windows) + '\n}',
       '-- ceilings (sifting dust): { x0, x1, z0, z1, floor y, ceiling y }',
       'M.Ceilings = {\n' + '\n'.join('\t{ %s, %s, %s, %s, %s, %s },' % tuple(f(v) for v in c) for c in ceilings) + '\n}',
       '-- indoor floor haze (Sub-Level B)',
       'M.Floor = {\n' + '\n'.join('\tVector3.new(%s, %s, %s),' % (f(x), f(y), f(z)) for x, y, z in floor) + '\n}',
       '-- roofed blocks: { x0, x1, z0, z1, roof y }; the last row = everything underground (the basement, the chute, Sub-Level B)',
       'M.Roofs = {\n' + '\n'.join('\t{ %s, %s, %s, %s, %s },' % tuple(f(v) for v in r) for r in ROOFS) + '\n\t{ -400, 400, -400, 400, -1 },\n}',
       'return M\n']
open(os.path.join(HERE, '..', '..', 'src', 'shared', 'Config', 'BlackwellMist.luau'), 'w', encoding='utf8').write('\n'.join(out))
print('BW ATMOS (%s) tiles %d ground %d forest %d lamps %d spawns %d floor %d windows %d ceilings %d' % (src, len(tiles), len(ground), len(forest), len(lamps), len(spawns), len(floor), len(windows), len(ceilings)))
