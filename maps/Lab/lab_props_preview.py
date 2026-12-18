# Lab props kit preview: blender -b --factory-startup --python lab_props_preview.py -- <shot> ...  -> previews/LabProps_<shot>.png
# shots: rowA rowA3 rowB rowB3 rowC rowC3 rowD rowD3 rowE rowE3 (the three rows, eye height + 3/4), <module> / <module>3 (close-up from the front at 5 studs / 3/4)
# every module is laid in one line along +X at z 0 (wall props with their back on z 0), so a row shot is a window of that line
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
import lab_props as LP
from pro_lib import r2b
from mathutils import Vector
OUT = os.path.join(HERE, 'previews'); os.makedirs(OUT, exist_ok=True); sc = bpy.context.scene
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = .35
w.node_tree.nodes['Background'].inputs[0].default_value = (.12, .14, .16, 1)
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = 1280, 720; sc.view_settings.view_transform = 'AgX'
args = sys.argv[sys.argv.index('--') + 1:]
ROWS = {'rowA': ('tank', 'tank_broken', 'bench', 'gurney', 'lockers'), 'rowB': ('cafe_table', 'cafe_table_tipped', 'counter', 'vending', 'rack', 'console'),
        'rowC': ('crates', 'debris_a', 'debris_b', 'lift_platform', 'decon_arch', 'lift_cage'),
        'rowD': ('rack', 'rack_open', 'chair', 'chair_tipped', 'barricade', 'food_trays', 'aisle_tile'),
        'rowE': ('kitchen_range', 'prep_table', 'shelving', 'notice_board', 'ceil_tile_hang', 'cable_tray')}
JOBS = {fn.__name__: fn for fn, _ in LP.JOBS_PROPS + LP.JOBS_NEW}
XS, BOX, T = {}, {}, 0
x = 0.0
for row in ROWS.values():
    x += 8.0
    for nm in row:
        if nm not in JOBS: continue
        P = JOBS[nm](); V = P.solid.V
        lo = [min(v[k] for v in V) for k in range(3)]; hi = [max(v[k] for v in V) for k in range(3)]
        x += -lo[0] + 3.0; before = set(bpy.data.objects); LP.G.to_kit(P, sc.collection)
        for o in set(bpy.data.objects) - before: o.location = r2b((x, 0, 0))
        BOX[nm] = (x + lo[0], x + hi[0], lo[1], hi[1], lo[2], hi[2]); XS[nm] = x; x += hi[0] + 3.0; T += P.tris
        print('MOD', nm, P.name, 'tris', P.tris, 'size %.1f x %.1f x %.1f' % (hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]), 'x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f' % (lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]))
print('TOTAL tris', T)
bpy.ops.mesh.primitive_plane_add(size=1000); fl = bpy.context.object; m = bpy.data.materials.new('floor'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.07, .075, .08, 1); m.node_tree.nodes['Principled BSDF'].inputs[2].default_value = .9
fl.data.materials.append(m); fl.location = r2b((0, -.02, 0))


def light(kind, p, e, tgt=(0, 0, 0), col=(1, 1, 1), size=.5):
    L = bpy.data.objects.new('L', bpy.data.lights.new('L', kind)); L.data.energy = e; L.data.color = col; sc.collection.objects.link(L); L.location = r2b(p)
    L.rotation_euler = (r2b(tgt) - r2b(p)).to_track_quat('-Z', 'Y').to_euler()
    if kind == 'SUN': L.data.angle = .1
    return L


light('SUN', (60, 120, -90), 2.2, (0, 0, 0), (.9, .95, 1)); light('SUN', (-80, 60, -60), .8, (0, 0, 0), (1, .85, .7))
shots = {}
for a_ in args:
    three = a_.endswith('3'); k = a_[:-1] if three and a_[:-1] in ROWS | {n: 0 for n in BOX} else a_
    if k in ROWS:
        names = [n for n in ROWS[k] if n in BOX]; x0 = min(BOX[n][0] for n in names); x1 = max(BOX[n][1] for n in names); W = x1 - x0; xc = (x0 + x1) / 2
        hh = max(BOX[n][3] for n in names)
        if three: cam, tgt, lens = (xc + W * .25, W * .4, -W * .95), (xc, hh * .25, 0), 28
        else: cam, tgt, lens = (xc, 5.0, -W * .95), (xc, hh * .4, 0), 26
    else:
        x0, x1, y0, y1, z0, z1 = BOX[k]; W = max(x1 - x0, y1 - y0, 6); xc = (x0 + x1) / 2
        if three: cam, tgt, lens = (xc + W * .75, y1 * 1.1 + W * .35, z0 - W * .95), (xc, y1 * .4, (z0 + z1) / 2), 32
        else: cam, tgt, lens = (xc, 5.0, z0 - W * 1.5), (xc, y1 * .45, (z0 + z1) / 2), 26
    shots[a_] = (cam, tgt, lens)
for n, (loc, tgt, lens) in shots.items():
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = lens; cam.data.clip_start = .1; cam.data.clip_end = 600
    cam.location = r2b(loc); cam.rotation_euler = (r2b(tgt) - r2b(loc)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, 'LabProps_%s.png' % n); bpy.ops.render.render(write_still=True); print('SHOT', n)
