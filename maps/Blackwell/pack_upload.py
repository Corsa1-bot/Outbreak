# Packs every roblox/kit + roblox/static GLB into a few upload GLBs (out/upload/BlackwellPack<k>.glb), objects named
# <File>__<Part>, no materials (BlackwellSetup sets Material + Color per part name). Writes out/upload/pack.json:
# per object its file, part and world bbox centre (Roblox studs) so Studio can check / restore positions after LoadAsset.
#   blender -b --factory-startup --python pack_upload.py
import bpy, os, sys, json, glob
HERE = os.path.dirname(os.path.abspath(__file__)); os.chdir(HERE)
sys.path.insert(0, os.path.expanduser(os.environ.get('MAPSKILL', '~/.claude/skills/roblox-map-builder')) + '/scripts')
from pro_lib import KM
KMi = KM.inverted()
OUT = 'out/upload'; os.makedirs(OUT, exist_ok=True)
for f in glob.glob(OUT + '/BlackwellPack*.glb'): os.remove(f)
MAXV = int(os.environ.get('PACK_VERTS', '220000'))
files = sorted(glob.glob('roblox/kit/*.glb')) + sorted(glob.glob('roblox/static/*.glb'))
bpy.ops.wm.read_factory_settings(use_empty=True)
rows, packs, cur, verts = [], [], [], 0
def flush():
    global cur, verts
    if not cur: return
    k = len(packs); path = os.path.abspath('%s/BlackwellPack%d.glb' % (OUT, k))
    bpy.ops.object.select_all(action='DESELECT')
    for ob in cur: ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_materials='NONE', export_yup=True, export_apply=True)
    packs.append({'file': os.path.basename(path), 'objects': [ob.name for ob in cur], 'bytes': os.path.getsize(path)})
    for ob in cur: bpy.data.objects.remove(ob, do_unlink=True)
    cur, verts = [], 0
for fp in files:
    fname = os.path.splitext(os.path.basename(fp))[0]
    if fname == 'AxisProbe': continue
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=fp)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    for o in new:
        if o.type != 'MESH': continue
        mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
    for o in [o for o in new if o.type != 'MESH']: bpy.data.objects.remove(o, do_unlink=True)
    nv = sum(len(o.data.vertices) for o in meshes)
    if verts + nv > MAXV: flush()
    for o in meshes:
        part = o.name.split('.')[0]
        name = '%s__%s' % (fname, part)
        assert len(name) <= 63, name
        o.name = name
        vs = [KMi @ (o.matrix_world @ v.co) for v in o.data.vertices]
        lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]
        rows.append({'obj': o.name, 'file': fname, 'part': part, 'c': [round((a + b) / 2, 3) for a, b in zip(lo, hi)],
                     's': [round(b - a, 3) for a, b in zip(lo, hi)]})
        cur.append(o)
    verts += nv
flush()
dup = len(rows) - len({r['obj'] for r in rows})
json.dump({'packs': packs, 'rows': rows}, open(OUT + '/pack.json', 'w'), indent=0)
print('PACK', len(files), 'files', len(rows), 'objects', len(packs), 'packs', [round(p['bytes'] / 1e6, 1) for p in packs], 'dup names', dup)
