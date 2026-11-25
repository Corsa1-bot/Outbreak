import sys, os
sys.path.insert(0, os.getcwd())
import bpy, math
from mathutils import Vector
import ls_props7 as L
from ls_kit import G
OUT = os.environ['EYE_OUT']
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
km = lambda x, y, z: Vector((-x, z, y))
def mat(name, c, r=.9):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; return m
def plane(size, loc, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_plane_add(size=size, location=loc, rotation=rot); o = bpy.context.object; o.data.materials.append(m)
def put(P, x, y, z, yaw=0):
    before = set(bpy.data.objects)
    G.to_kit(P, sc.collection)
    made = [o for o in bpy.data.objects if o not in before]
    if not made:
        for c in bpy.data.collections: pass
    for o in made: o.location = km(x, y, z); o.rotation_euler = (0, 0, math.radians(yaw)); o.hide_render = False
    print('PUT', P.name, P.tris, 'tips', len(getattr(P, 'tips', [])), 'objs', len(made))
plane(60, (0, 0, 0), mat('f', (.16, .155, .145)))
plane(60, (0, 12, 5), mat('w', (.2, .25, .22)), (math.radians(90), 0, 0))
put(L.mystery_box_body(), -9, 0, 2); put(L.mystery_box_lid(), -9, 2.05, 3.25)
put(L.barricade(1), 3, 0, 4)
put(L.buy_door(1), 10.2, 0, 3); put(L.buy_door(-1), 14.2, 0, 3)
put(L.chainlink2(), -20, 0, 6)
put(L.espresso(), -1.5, 3, -6)
put(L.sign_board('Sign_snacks', ['SNACKS'], 8, 2, 1.25), -9, 8, 8)
put(L.sign_board('Sign_hot', ['HOT FOOD', 'COLD DRINKS'], 11, 3.4, 1.15, 'teal', ('yellow', .75)), 5, 8.6, 8)
def lamp(x, y, z, e, c):
    d = bpy.data.lights.new('l', 'POINT'); d.energy = e; d.color = c; d.shadow_soft_size = .4
    o = bpy.data.objects.new('l', d); o.location = km(x, y, z); sc.collection.objects.link(o)
lamp(-6, 11, -8, 1800, (.85, 1, .95)); lamp(7, 11, -8, 1600, (1, .9, .75)); lamp(-18, 9, -6, 1200, (1, .95, .85)); lamp(0, 12, 2, 600, (.6, .75, 1))
w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.03, .04, .06, 1); sc.world = w
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co; cam.lens = 24
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True
sc.view_settings.view_transform = 'AgX'; sc.view_settings.exposure = 1.4
sc.render.resolution_x, sc.render.resolution_y = 900, 560
def shot(n, p, t, lens=24):
    cam.lens = lens; co.location = km(*p); co.rotation_euler = (km(*t) - km(*p)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, n + '.png'); bpy.ops.render.render(write_still=True)
shot('box', (-9.5, 5, -6), (-9, 1.6, 2), 34)
shot('barricade', (3, 4.5, -9), (3, 3.4, 4), 26)
shot('door', (12, 5, -7), (12.2, 4.6, 3), 26)
shot('fence', (-19, 4.5, -6), (-20, 4, 6), 28)
shot('coffee', (-2.6, 6.3, -12), (-1.5, 4.4, -6), 36)
shot('signs', (-2, 8, -5), (-2, 9.2, 8), 24)
