import sys, os
sys.path.insert(0, os.getcwd())
import bpy, math
from mathutils import Vector
import ls_props8 as L
from ls_kit import G
OUT = os.environ['EYE_OUT']
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
km = lambda x, y, z: Vector((-x, z, y))
def mat(name, c, r=.9):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; return m
bpy.ops.mesh.primitive_plane_add(size=200); bpy.context.object.data.materials.append(mat('f', (.14, .135, .125)))
def put(P, x, y, z, yaw=0):
    before = set(bpy.data.objects)
    G.to_kit(P, sc.collection)
    for o in [o for o in bpy.data.objects if o not in before]:
        o.location = km(x, y, z); o.rotation_euler = (0, 0, math.radians(yaw))
        for m in o.data.materials: m.use_backface_culling = True
    print('PUT', P.name, P.tris)
put(L.car2('sedan', 0), 0, 0, 0); put(L.car2('wagon', 1), 12, 0, 0); put(L.car2('pickup', 1), 24, 0, 0)
put(L.car2('sedan', 2), 36, 0, 0); put(L.cruiser2(), 48, 0, 0); put(L.lift2(), 0, 0, 40)
put(L.car2('sedan', 1), 60, 0, 0); put(L.car2('wagon', 2), 72, 0, 0); put(L.car2('pickup', 2), 84, 0, 0)
put(L.booth2(), 0, 0, -40); put(L.counter2(), 16, 0, -40); put(L.jukebox2(), 30, 0, -40); put(L.pendant2(), 36, 8, -40)
def lamp(x, y, z, e, c, s=2):
    d = bpy.data.lights.new('l', 'POINT'); d.energy = e; d.color = c; d.shadow_soft_size = s
    o = bpy.data.objects.new('l', d); o.location = km(x, y, z); sc.collection.objects.link(o)
for x in (0, 24, 48, 72): lamp(x - 8, 14, -14, 5200, (1, .96, .9)); lamp(x + 8, 14, 12, 3600, (.8, .9, 1))
for x in (-4, 16, 32): lamp(x, 11, -50, 3400, (1, .96, .9))
lamp(-8, 14, 24, 5000, (1, .96, .9))
w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.06, .07, .09, 1); sc.world = w
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
sc.render.engine = 'CYCLES'; sc.cycles.samples = 20; sc.cycles.use_denoising = True
sc.view_settings.view_transform = 'AgX'; sc.view_settings.exposure = .9
sc.render.resolution_x, sc.render.resolution_y = 900, 560
# see-through-from-behind like Roblox: backfaces transparent
for m in bpy.data.materials:
    if m.use_nodes and m.name != 'f':
        nt = m.node_tree; out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None)
        if out and out.inputs['Surface'].links:
            src = out.inputs['Surface'].links[0].from_socket
            geo, mix, tr = nt.nodes.new('ShaderNodeNewGeometry'), nt.nodes.new('ShaderNodeMixShader'), nt.nodes.new('ShaderNodeBsdfTransparent')
            nt.links.new(geo.outputs['Backfacing'], mix.inputs[0]); nt.links.new(src, mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs['Surface'])
def shot(n, p, t, lens=30):
    cam.lens = lens; co.location = km(*p); co.rotation_euler = (km(*t) - km(*p)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(OUT, n + '.png'); bpy.ops.render.render(write_still=True)
shot('c1_front', (-11, 6, -15), (0, 2, 0)); shot('c2_rear', (11, 6, 16), (0, 2, 0)); shot('c3_wagon_pick', (8, 7, -17), (18, 2, 0), 24)
shot('c4_pick_rear', (34, 7, 17), (24, 2.4, 1)); shot('c5_cruiser', (38, 6, -15), (47, 2.2, 0)); shot('c6_lods', (56, 8, -22), (72, 2, 0), 26)
shot('c7_lift', (-12, 7, 22), (0, 6, 40)); shot('d1_booth', (-9, 5.5, -43), (0, 2.2, -39.5)); shot('c8_wheel', (-9, 2.6, -11), (-3, 1.6, -5), 40); shot('d2_counter', (12, 6.5, -52), (16.5, 2.2, -40)); shot('d3_juke', (30, 4, -50), (31.5, 3.2, -40), 34)
