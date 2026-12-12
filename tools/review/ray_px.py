# Which mesh a capture pixel shows (Studio raycasts skip the render-only shells): cast the camera ray in Blender.
# blender -b maps/Blackwell/bw_map.blend --python tools/review/ray_px.py -- <cam x,y,z> <look-at x,y,z> <px,py> [...]
# Roblox coords; pixels in a 1914 x 741 capture, FOV 70 (edit asp/t for other sizes). Prints the first 4 hits per pixel.
import bpy, math, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
args = sys.argv[sys.argv.index('--') + 1:]
cam = Vector(tuple(map(float, args[0].split(',')))); tgt = Vector(tuple(map(float, args[1].split(','))))
pxs = [tuple(map(float, p.split(','))) for p in args[2:]]
trees = []
for ob in bpy.data.objects:
    if ob.type != 'MESH' or not ob.data.polygons: continue
    M = ob.matrix_world
    trees.append((ob, BVHTree.FromPolygons([M @ v.co for v in ob.data.vertices], [p.vertices[:] for p in ob.data.polygons])))
def R(v): return Vector((-v[0], v[2], v[1]))
def B(v): return (-v.x, v.z, v.y)
f = (tgt - cam).normalized(); up = Vector((0, 1, 0)); right = f.cross(up).normalized(); u = right.cross(f)
t = math.tan(math.radians(35)); asp = 1914 / 741
for sx, sy in pxs:
    nx = sx / 1914 * 2 - 1; ny = 1 - 2 * sy / 741
    d = (f + right * nx * t * asp + u * ny * t).normalized()
    o = R(cam); db = Vector((-d.x, d.z, d.y))
    hits = []
    for ob, tr in trees:
        h = tr.ray_cast(o, db, 80)
        if h[0] is not None: hits.append((h[3], ob.name, B(h[0])))
    hits.sort()
    print('PX', sx, sy, ' | '.join('%s %.2f (%.2f,%.2f,%.2f)' % (n, dd, *p) for dd, n, p in hits[:4]))
