# Outline trace at a building corner (notches, gaps, pockets): inward rays along both faces near the corner, in Blender.
# blender -b maps/Blackwell/bw_map.blend --python tools/review/corner_trace.py -- <corner x> <corner z> <outward sign x> <outward sign z> <y>
# Roblox coords. Prints where each ray first meets the mesh; a step in the hit line = a notch.
import bpy, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
args = sys.argv[sys.argv.index('--') + 1:]
cx, cz, sx, sz, y = map(float, args[:5])
trees = []
for ob in bpy.data.objects:
    if ob.type != 'MESH' or not ob.data.polygons: continue
    M = ob.matrix_world
    trees.append((ob, BVHTree.FromPolygons([M @ v.co for v in ob.data.vertices], [p.vertices[:] for p in ob.data.polygons])))
def R(x, y, z): return Vector((-x, z, y))
def cast(o, d):
    best = None
    for ob, tr in trees:
        h = tr.ray_cast(o, d, 30)
        if h[0] is not None and (best is None or h[3] < best[0]): best = (h[3], ob.name, h[0])
    return best
# rays travelling inward along -sx at lines z = cz + sz*t (t>0 = outward beyond the S/N face... we sample both sides)
print('TR rays along x (inward), at z:')
for i in range(-30, 11):
    z = cz + sz * i * 0.1
    b = cast(R(cx + sx * 8, y, z), R(-sx, 0, 0))
    print('TR  z %.2f -> x %s %s' % (z, '%.2f' % -b[2].x if b else '-', b[1] if b else ''))
print('TR rays along z (inward), at x:')
for i in range(-30, 11):
    x = cx + sx * i * 0.1
    c = cast(R(x, y, cz + sz * 8), R(0, 0, -sz))
    print('TR  x %.2f -> z %s %s' % (x, '%.2f' % c[2].y if c else '-', c[1] if c else ''))
