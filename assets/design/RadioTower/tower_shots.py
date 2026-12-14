# Radio tower QA shots beyond prop_studio's front/back: player-eye 3/4, a far view, the repair panel close-up, a view
# up the mast from under it, and the ON state at night. Same look set-up as the skill's prop_studio.py.
#   blender -b --factory-startup --python tower_shots.py -- --out <dir> [--res 900]
# Writes <dir>/RadioTower_<shot>.png and <dir>/markers.json (marker positions, Roblox prop-local studs).
import sys, os, math, json
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def arg(k, d=None):
    return A[A.index(k) + 1] if k in A else d
OUT = os.path.abspath(arg('--out', 'studio')); RES = int(arg('--res', '900'))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import tower_props as TP
from pro_lib import clean, r2b
os.makedirs(OUT, exist_ok=True)


def setup(night=False):
    clean(); TP.G.MATS.clear()
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'AgX'
    try: sc.view_settings.look = 'AgX - Punchy'
    except Exception: pass
    w = bpy.data.worlds.new('W'); sc.world = w; bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (.05, .07, .13, 1) if night else (.55, .7, .95, 1)
    bg.inputs[1].default_value = .35 if night else .75
    sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sc.collection.objects.link(sun)
    sun.data.energy = .7 if night else 4.2; sun.data.color = (.6, .7, 1) if night else (1, .92, .8)
    sun.data.angle = math.radians(6); sun.rotation_euler = (math.radians(52), 0, math.radians(35))
    b = TP.G.materials()['pal'].node_tree.nodes['Principled BSDF']
    b.inputs['Specular IOR Level'].default_value = .15; b.inputs['Roughness'].default_value = .92
    sc.render.resolution_x = sc.render.resolution_y = RES
    gm = bpy.data.meshes.new('Floor'); s = 200
    gm.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    fl = bpy.data.objects.new('Floor', gm); sc.collection.objects.link(fl)
    fm = bpy.data.materials.new('F'); fm.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.16, .16, .17, 1)
    gm.materials.append(fm)
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
    return sc, cam


# (shot, camera (Roblox prop-local), target, lens mm, lit, night)
SHOTS = [
    ('eye34', (-4.6, 5.0, -9.4), (0.2, 4.6, -2.5), 22, False, False),       # player eye, ~6 studs off the cabinet, 3/4
    ('far60', (-40.0, 5.0, -44.0), (0, 26.0, 1.5), 32, False, False),       # 60 studs out across the lot
    ('panel', (0.4, 4.4, -7.4), (0, 3.85, -3.45), 30, False, False),        # repair panel close-up
    ('under', (-5.0, 2.2, 3.0), (-0.5, 40.0, 1.0), 18, False, False),       # beside the mast, looking up it
    ('on_night', (-20.0, 5.0, -24.0), (0, 22.0, 1.5), 26, True, True),      # ON state: every Neon-ready part lit
]
for name, cp, tp, lens, lit, night in SHOTS:
    sc, cam = setup(night)
    P = TP.radio_tower(lit=lit); TP.kit(P, sc.collection)
    cam.data.lens = lens; cam.data.clip_start = .05
    cam.location = r2b(cp); cam.rotation_euler = (r2b(tp) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, 'RadioTower_%s.png' % name)
    bpy.ops.render.render(write_still=True); print('SHOT', name, P.tris)
json.dump({'prop': 'RadioTower', 'space': 'Roblox prop-local studs, origin pad centre on the ground, front -Z',
           'tris': P.tris, 'markers': P.marks}, open(os.path.join(OUT, 'markers.json'), 'w'), indent=1)
print('TRIS', P.tris, 'SOLID', P.solid.tris, 'GLOW', {k: m.tris for k, m in P.glow.items()})
