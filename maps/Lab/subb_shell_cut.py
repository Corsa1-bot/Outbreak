# Sub-Level B's vault wall gets the round doorway behind the vault door (Vault Antechamber, maps/Lab/lab_z1.py: the bore).
# The wall is part of the merged shell meshes Shell_subb_concrete_0_C0 / _C2 (lessons/map: CSG fails on them), so this
# rebuilds those two meshes from data/subb_shell_concrete.txt (read from Studio) with the wall faces cut round the hole,
# the same box-projected UVs, and writes one GLB (two meshes) to upload; Build/LabZ1.cutWall ApplyMesh-es them in Edit.
#   OUT_DIR=<upload-approved folder> blender -b --factory-startup --python subb_shell_cut.py
import os, math, bpy
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get('OUT_DIR', HERE + '/out'); os.makedirs(OUT, exist_ok=True)
C = (0.0, -33.5, 85.0)                                                      # mesh space = world - C
R, CY, YCUT, XS, YF = 10.6, -35 - C[1], -44.5 - C[1], 4.6, -46 - C[1]       # hole: radius, centre y, where the bore's cheeks start, their x, floor

def hole():
    a0 = math.asin((YCUT - CY) / R); n = 48; pts = [(-XS, YF), (XS, YF), (XS, YCUT)]
    for k in range(n + 1):
        t = a0 + (math.pi - 2 * a0) * k / n; pts.append((math.cos(t) * R, CY + math.sin(t) * R))
    return pts + [(-XS, YCUT)]

H = hole(); HX = sorted({p[0] for p in H})

def span(x):
    """the hole's y interval on the vertical line x (it is convex), or None"""
    ys = []
    for (x0, y0), (x1, y1) in zip(H, H[1:] + H[:1]):
        if min(x0, x1) - 1e-9 <= x <= max(x0, x1) + 1e-9 and abs(x1 - x0) > 1e-9: ys.append(y0 + (y1 - y0) * (x - x0) / (x1 - x0))
    return (min(ys), max(ys)) if ys else None

def cut(x0, x1, y0, y1):
    """rect minus the hole -> quads (x-strips)"""
    xs = sorted({x0, x1} | {x for x in HX if x0 < x < x1}); out = []
    for a, b in zip(xs, xs[1:]):
        sa, sb = span(a + 1e-7), span(b - 1e-7)
        if not sa or not sb or (a + b) / 2 <= HX[0] or (a + b) / 2 >= HX[-1]: out.append(((a, y0), (b, y0), (b, y1), (a, y1))); continue
        lo = (max(y0, min(y1, sa[0])), max(y0, min(y1, sb[0]))); hi = (min(y1, max(y0, sa[1])), min(y1, max(y0, sb[1])))
        if max(lo) - y0 > 1e-6: out.append(((a, y0), (b, y0), (b, lo[1]), (a, lo[0])))
        if y1 - min(hi) > 1e-6: out.append(((a, hi[0]), (b, hi[1]), (b, y1), (a, y1)))
    return out

def sub(p, q): return [p[i] - q[i] for i in range(3)]
def cross(u, v): return [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]

meshes, cur = {}, None
for line in open(HERE + '/data/subb_shell_concrete.txt'):
    line = line.strip()
    if not line or line.startswith('#'): continue
    if line in ('C0', 'C2'): cur = meshes.setdefault(line, []); continue
    cur.append([tuple(float(v) for v in t.split(',')) for t in line.split()])

for name, tris in meshes.items():
    keep, rects = [], {}
    for t in tris:
        n = cross(sub(t[1], t[0]), sub(t[2], t[0])); L = math.sqrt(sum(c * c for c in n)) or 1; n = [c / L for c in n]
        z = t[0][2]
        if abs(abs(n[2]) - 1) < 1e-3 and z > 35 and all(abs(p[2] - z) < 1e-4 for p in t):
            rects.setdefault((z, n[2] > 0), []).append(t); continue
        keep.append(t)
    cuts = 0
    for (z, pos), ts in rects.items():                                     # pair the triangles back into rects
        left = list(ts)
        while left:
            t = left.pop(0); bb = (min(p[0] for p in t), max(p[0] for p in t), min(p[1] for p in t), max(p[1] for p in t))
            mate = next((u for u in left if (min(p[0] for p in u), max(p[0] for p in u), min(p[1] for p in u), max(p[1] for p in u)) == bb), None)
            if mate: left.remove(mate)
            x0, x1, y0, y1 = bb
            if x1 < HX[0] or x0 > HX[-1] or y1 < YF or y0 > max(p[1] for p in H) or not mate:
                print("  keep", name, z, pos, bb, bool(mate)) if z > 35 else None; keep.append(t); mate and keep.append(mate); continue
            cuts += 1; print("  cut", name, z, pos, bb)
            for q in cut(x0, x1, y0, y1):
                for a, b, c in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
                    P = [(a[0], a[1], z), (b[0], b[1], z), (c[0], c[1], z)]
                    nz = cross(sub(P[1], P[0]), sub(P[2], P[0]))[2]
                    if abs(nz) < 1e-9: continue
                    keep.append(P if (nz > 0) == pos else [P[0], P[2], P[1]])
    print(name, 'tris', len(tris), '->', len(keep), 'rects cut', cuts)
    meshes[name] = keep

def uv(p, n):
    ax = max(range(3), key=lambda i: abs(n[i]))
    return (p[2] / 8, (8 - p[1]) / 8) if ax == 0 else (-p[0] / 8, (8 - p[2]) / 8) if ax == 1 else (-p[0] / 8, (8 - p[1]) / 8)

bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; obs = []
for name, tris in meshes.items():
    V, Fc, UV = [], [], []
    for t in tris:
        n = cross(sub(t[1], t[0]), sub(t[2], t[0])); i = len(V)
        for p in t: V.append((-p[0], p[2], p[1])); UV.append(uv(p, n))                      # Roblox (x, y, z) -> Blender (-x, z, y)
        Fc.append((i, i + 1, i + 2))
    me = bpy.data.meshes.new('Shell_subb_concrete_0_' + name); me.from_pydata(V, [], Fc); me.update()
    lay = me.uv_layers.new(); [setattr(lay.data[k], 'uv', (UV[k][0], 1 - UV[k][1])) for k in range(len(UV))]
    ob = bpy.data.objects.new(me.name, me); sc.collection.objects.link(ob); obs.append(ob)
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
bpy.ops.export_scene.gltf(filepath=OUT + '/SubbShellCut.glb', export_format='GLB', use_selection=True, export_yup=True, export_texcoords=True, export_normals=True, export_materials='NONE')
print('WROTE', OUT + '/SubbShellCut.glb')
