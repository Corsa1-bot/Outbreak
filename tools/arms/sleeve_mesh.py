# The sleeve meshes: blender -b --factory-startup --python sleeve_mesh.py -- [preview]   -> OUT_DIR/ArmSleeves.glb, out/sleeve_preview.png
# SleeveLong / SleeveMid: the straight R6 arm (0.24 wide). SleeveFore: the R15 forearm, tapering from the elbow to the wrist.
# One piece each: a rounded block with the cloth's folds, the hem at the glove end (Roblox +Z), open and turned in there.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); os.chdir(os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh, numpy as np
import sleeve_tex as T
OUT = os.environ.get('OUT_DIR', 'out'); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
mat = bpy.data.materials.new('Sleeve'); mat.use_nodes = True; nt = mat.node_tree; bs = nt.nodes['Principled BSDF'] if 'Principled BSDF' in nt.nodes else nt.nodes.new('ShaderNodeBsdfPrincipled')
def img(f, data):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.abspath('out/' + f)); t.image.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; return t
nt.links.new(img('sleeve_color.png', 0).outputs[0], bs.inputs['Base Color'])
nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(img('sleeve_normal.png', 1).outputs[0], nm.inputs[1]); nt.links.new(nm.outputs[0], bs.inputs['Normal'])
sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(img('sleeve_rough.png', 1).outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], bs.inputs['Roughness']); nt.links.new(sp.outputs[2], bs.inputs['Metallic'])


def sleeve(name, L, width, depth, nu=44, step=.034, e=.42):
    """width(d) = the block's width d studs behind the hem; depth = how far the folds stand off it"""
    nv = max(20, round(L / step)); bm = bmesh.new(); uvl = bm.loops.layers.uv.new('UV'); rows = []; ds = [0, .004] + [L * k / nv for k in range(1, nv + 1)]
    ds = sorted(set(round(d, 4) for d in ds))
    for d in ds:
        v = d / T.LEN; v = v if v < 1 else T.HEM + (v - 1) % (1 - T.HEM); row = []
        for k in range(nu):
            u = k / nu; t = -u * math.tau; c, s = math.cos(t), math.sin(t)          # u .75 = the underside seam
            f = float(T.folds(np.float64(u), np.float64(v)) * T.calm(np.float64(min(d / T.LEN, 1)))) * depth; w = width(d) / 2 * (.985 if d == 0 else 1)
            px, pz = math.copysign(abs(c) ** e, c), math.copysign(abs(s) ** e, s); n = math.hypot(px, pz) if 0 else 1
            row.append(bm.verts.new((px * (w + f), -d, pz * (w + f))))
        rows.append(row)
    inner = [bm.verts.new((v.co.x * .9, -.03, v.co.z * .9)) for v in rows[0]]         # the hem turns in to the glove
    def face(vs, uvs):
        f = bm.faces.new(vs); f.smooth = True
        for l, q in zip(f.loops, uvs): l[uvl].uv = q
    for i in range(len(rows) - 1):
        v0, v1 = ds[i] / T.LEN, ds[i + 1] / T.LEN
        while (v0 + v1) / 2 > 1: v0 -= 1 - T.HEM; v1 -= 1 - T.HEM
        for k in range(nu):
            j = (k + 1) % nu; u0, u1 = k / nu, (k + 1) / nu
            face((rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k]), ((u0, 1 - v0), (u1, 1 - v0), (u1, 1 - v1), (u0, 1 - v1)))
    for k in range(nu):
        j = (k + 1) % nu; face((inner[k], inner[j], rows[0][j], rows[0][k]), ((k / nu, .985), ((k + 1) / nu, .985), ((k + 1) / nu, 1), (k / nu, 1)))
    c = bm.verts.new((0, -L, 0))
    for k in range(nu): face((rows[-1][k], rows[-1][(k + 1) % nu], c), ((k / nu, .5), (k / nu, .5), (k / nu, .5)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(name); bm.to_mesh(me); me.materials.append(mat)
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); cs = [v.co for v in me.vertices]
    print('SLEEVE', name, 'tris', sum(len(p.vertices) - 2 for p in me.polygons), 'size', [round(max(c[k] for c in cs) - min(c[k] for c in cs), 4) for k in range(3)]); return ob


def taper(d): t = min(1, max(0, (d - .30) / .34)); return .254 + (.315 - .254) * t * t * (3 - 2 * t)
obs = [sleeve('SleeveLong', 3.4, lambda d: .24, .024), sleeve('SleeveMid', 1.7, lambda d: .24, .024), sleeve('SleeveFore', 1.06, taper, .024, step=.026)]
for o in obs: o.select_set(True)
if 'preview' in sys.argv:
    sc.render.engine = 'BLENDER_EEVEE'; w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.12, .13, .15, 1)
    for k, o in enumerate(obs): o.location.x = (k - 1) * .6
    for loc, e in (((1.5, 1.5, 2.2), 60), ((-2, .5, 1), 25)):
        l = bpy.data.lights.new('L', 'AREA'); l.energy = e; l.size = .6; lo = bpy.data.objects.new('L', l); lo.location = loc; sc.collection.objects.link(lo)
        from mathutils import Vector; lo.rotation_euler = (Vector((0, -.6, 0)) - lo.location).to_track_quat('-Z', 'Y').to_euler()
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam; cam.location = (0, .5, 2.0); cam.rotation_euler = (Vector((0, -.6, 0)) - cam.location).to_track_quat('-Z', 'Y').to_euler(); cam.data.lens = 36
    sc.render.resolution_x, sc.render.resolution_y = 1400, 900; sc.render.filepath = os.path.abspath('out/sleeve_preview.png'); bpy.ops.render.render(write_still=True)
    for o in obs: o.location.x = 0
bpy.ops.object.select_all(action='DESELECT') if 0 else None
for o in sc.objects: o.select_set(o in obs)
bpy.ops.export_scene.gltf(filepath=OUT + '/ArmSleeves.glb', export_format='GLB', use_selection=True, export_yup=True, export_texcoords=True, export_normals=True, export_tangents=False, export_materials='EXPORT')
