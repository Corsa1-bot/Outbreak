# Blackwell's shadow core: ONE simple mesh hidden inside the walls, floors and roofs. It casts the building's shadow, so the
# ~390 visible wall / roof pieces (brick, stone, plaster, paint, tile: each drawn again per shadow layer) don't have to.
# Built from the same plan as bw_shell (same openings), every face sunk INSET into the solid it stands for: never seen.
#   OUT_DIR=<upload-approved folder> blender -b --factory-startup --python bw_core.py  -> BlackwellCore.glb
# In Studio: Build/BlackwellShadows.placeCore(imported). Rebuild it when bw_plan's rooms, doors, windows or roofs change.
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); os.chdir(HERE)
import bpy, bmesh
from mathutils import Vector, Matrix
import bw_plan as PN, bw_shell as SH
INSET, OPEN = .22, .07                                                     # into a wall's face; back from an opening's edge
T = SH.T; BOX = []; OUT = os.environ.get('OUT_DIR', 'out'); os.makedirs(OUT, exist_ok=True)


def slab(x0, x1, y0, y1, z0, z1):
    if min(x1 - x0, y1 - y0, z1 - z0) > .03: BOX.append((x0, x1, y0, y1, z0, z1))


def put(sd, a0, a1, y0, y1, d0, d1):
    c0, c1 = sorted((sd.inner + sd.n * d0, sd.inner + sd.n * d1))
    slab(a0, a1, y0, y1, c0, c1) if sd.ax == 'x' else slab(c0, c1, y0, y1, a0, a1)


def side(r, w, skin_only=False):
    sd = SH.Side(r, w); st = SH.STY[r[7]]; lo, hi = PN.ybox(r); yb, yt = max(lo - .8, -.9), hi + 1.9   # (outside reaches the ground)
    ops = [(o[0] - OPEN, o[1] + OPEN, o[2] - OPEN, o[3] + OPEN) for o in SH.openings(sd) + ([] if skin_only else SH.auto_windows(sd, st))]
    edges = [lo - 1.0] + [lo + 16 * k for k in range(1, 8) if lo + 16 * k < hi + 1.5] + [hi + 2.0]
    ext = [(a, b, SH.exterior_spans(sd, a + 1, b - 1)) for a, b in zip(edges, edges[1:])]
    ys = sorted({yb, yt} | {y for o in ops for y in o[2:4] if yb < y < yt} | {b for _a, b, _s in ext if yb < b < yt})
    cb, cs = SH._caps(sd, hi, -T / 2), SH._caps(sd, hi, -1.5 * T)
    for y0, y1 in zip(ys, ys[1:]):
        cuts = [(o[0], o[1]) for o in ops if o[2] < y1 - 1e-3 and o[3] > y0 + 1e-3]
        for a0, a1 in SH.gaps(sd.A[0], sd.A[1], cuts):
            if not skin_only:
                for c0, c1, top in SH._capped(max(a0, sd.A[0] + INSET), min(a1, sd.A[1] - INSET), cb): put(sd, c0, c1, y0, min(y1, top), -T, -INSET)
            ym = (y0 + y1) / 2
            for b0, b1, spans in ext:
                if not b0 <= ym <= b1: continue
                for e0, e1 in spans:
                    s0, s1 = max(a0, e0), min(a1, e1); k0, k1 = SH._outer_corner(sd, s0, 0, (b0 + b1) / 2), SH._outer_corner(sd, s1, 1, (b0 + b1) / 2)
                    for c0, c1, top in SH._capped(s0 - (T - INSET) * k0, s1 + (T - INSET) * k1, cs):
                        put(sd, c0, c1, y0, min(y1, top), INSET - 2 * T, (-T - .3 if skin_only else -T) + .01)


for r in PN.ROOMS:
    lo, hi = PN.ybox(r)
    if isinstance(r[5], tuple) or hi <= 0: continue                         # underground: the ground's own business
    for w in 'SNWE': side(r, w, r[0] == 'hall')
    if lo >= 10: slab(r[1] + .2, r[2] - .2, lo - .8, lo - INSET, r[3] + .2, r[4] - .2)      # an upper floor's slab

bm = bmesh.new()
for x0, x1, y0, y1, z0, z1 in BOX:
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ Matrix.Diagonal((x1 - x0, y1 - y0, z1 - z0, 1)))


def sink(src):                                                             # each convex piece of a roof: every plane moves in by INSET
    seen = set()
    for v0 in src.verts:
        if v0 in seen: continue
        isle, todo = [], [v0]; seen.add(v0)
        while todo:
            v = todo.pop(); isle.append(v)
            for e in v.link_edges:
                o = e.other_vert(v)
                if o not in seen: seen.add(o); todo.append(o)
        size = [max(v.co[i] for v in isle) - min(v.co[i] for v in isle) for i in range(3)]
        if min(size) < .75: continue                                        # ridge caps, trims
        mid = sum((v.co for v in isle), Vector()) / len(isle); new = {}
        for v in isle:
            ns = []
            for f in v.link_faces:
                n = f.normal if f.normal.dot(f.calc_center_median() - mid) > 0 else -f.normal
                if not any(n.dot(m) > .999 for m in ns): ns.append(n.copy())
            A = Matrix(((0,) * 3,) * 3); b = Vector((0, 0, 0))              # least squares: n . d = -INSET for each plane
            for n in ns:
                for i in range(3):
                    b[i] -= n[i] * INSET
                    for j in range(3): A[i][j] += n[i] * n[j]
            for i in range(3): A[i][i] += 1e-4
            new[v] = bm.verts.new(v.co + A.inverted() @ b)
        for f in {f for v in isle for f in v.link_faces}:
            out = f.normal.dot(f.calc_center_median() - mid) > 0
            bm.faces.new([new[v] for v in (f.verts if out else reversed(f.verts))])


class Catch:                                                               # stands in for Prop: hands the raw pieces over
    def __init__(self, _name): pass
    def add(self, piece, *_a, **_k): piece.normal_update(); sink(piece)


SH.Prop = Catch
for i, rf in enumerate(PN.ROOFS): SH.roof(*rf, i=i)
for v in bm.verts: v.co = Vector((-v.co.x, v.co.z, v.co.y))                 # Roblox -> Blender (a turn, not a mirror: faces stay outward)
cs = [v.co for v in bm.verts]; lo, hi = [[f(c[i] for c in cs) for i in range(3)] for f in (min, max)]
me = bpy.data.meshes.new('BwShadowCore'); bm.to_mesh(me)
m = bpy.data.materials.new('core'); m.diffuse_color = (.2, .2, .2, 1); me.materials.append(m)
ob = bpy.data.objects.new('BwShadowCore', me); bpy.context.scene.collection.objects.link(ob)
for o in bpy.context.scene.objects: o.select_set(o is ob)
bpy.context.view_layer.objects.active = ob
bpy.ops.export_scene.gltf(filepath=OUT + '/BlackwellCore.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_normals=True)
c = [(lo[i] + hi[i]) / 2 for i in range(3)]
print('CORE boxes %d tris %d centre (%.3f, %.3f, %.3f) size (%.3f, %.3f, %.3f)' % (len(BOX), sum(len(p.vertices) - 2 for p in me.polygons), -c[0], c[2], c[1], hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
