# assets/design/ZombieMesh/out/geo.json -> one GLB (one node per mesh, flat normals, grey vertex colours, no materials).
#   python tools/design/zombie_glb.py glb <out.glb>
#   python tools/design/zombie_glb.py learn <ids.txt>    (lines: mesh name, asset number; from Studio after the upload)
#   python tools/design/zombie_glb.py kit                -> src/server/Build/ZombieMeshKit.luau
import json, struct, sys, hashlib, os
SET = os.environ.get('MESH', 'ZombieMesh')  # MESH=BossMesh: the bosses (boss_meshes.py) -> BossMeshKit.luau
D = 'assets/design/%s/out/' % SET
geo = json.load(open(D + 'geo.json'))
IDS = 'assets/design/%s/ids.json' % SET  # shape hash -> uploaded mesh number: only new shapes need an upload
ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
def key(g): return hashlib.md5(json.dumps([g['pos'], g['col']]).encode()).hexdigest()[:12]
if sys.argv[1] == 'glb': geo = {k: v for k, v in geo.items() if key(v) not in ids}
if len(sys.argv) > 3: geo = {k: v for k, v in geo.items() if k.split('_')[0] in sys.argv[3].split(',')}  # only these models: the importer fails on all 478 at once, ~100 per file is fine
def glb(path):
    b = bytearray(); views = []; acc = []; meshes = []; nodes = []
    def add(data, target, **a):
        while len(b) % 4: b.append(0)
        views.append(dict(buffer=0, byteOffset=len(b), byteLength=len(data), target=target)); b.extend(data)
        acc.append(dict(bufferView=len(views) - 1, **a)); return len(acc) - 1
    nv = nt = 0
    for i, name in enumerate(sorted(geo)):
        g = geo[name]; key = {}; V = []; idx = []
        for t in range(len(g['nor'])):
            n = g['nor'][t]
            for k in range(3):
                p = g['pos'][t * 3 + k]; c = g['col'][t * 3 + k]
                # glTF faces +Z, Roblox -Z: the importer turns it back (same as the map kits)
                v = (-p[0], p[1], -p[2], -n[0], n[1], -n[2], c)
                if v not in key: key[v] = len(V); V.append(v)
                idx.append(key[v])
        assert len(V) < 65536 and len(idx) / 3 < 20000, name
        lo = [min(v[a] for v in V) for a in range(3)]; hi = [max(v[a] for v in V) for a in range(3)]
        A = dict(
            POSITION=add(b''.join(struct.pack('<3f', *v[:3]) for v in V), 34962, componentType=5126, count=len(V), type='VEC3', min=lo, max=hi),
            NORMAL=add(b''.join(struct.pack('<3f', *v[3:6]) for v in V), 34962, componentType=5126, count=len(V), type='VEC3'),
            COLOR_0=add(b''.join(struct.pack('<4B', v[6], v[6], v[6], 255) for v in V), 34962, componentType=5121, normalized=True, count=len(V), type='VEC4'))
        ix = add(struct.pack('<%dH' % len(idx), *idx), 34963, componentType=5123, count=len(idx), type='SCALAR')
        meshes.append(dict(name=name, primitives=[dict(attributes=A, indices=ix)]))
        nodes.append(dict(name=name, mesh=i, translation=[(i % 24) * 5, 0, (i // 24) * 5])); nv += len(V); nt += len(idx) // 3
    while len(b) % 4: b.append(0)
    j = json.dumps(dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(b))]), separators=(',', ':')).encode()
    j += b' ' * (-len(j) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<3I', 0x46546C67, 2, 28 + len(j) + len(b)) + struct.pack('<2I', len(j), 0x4E4F534A) + j + struct.pack('<2I', len(b), 0x004E4942) + b)
    print(len(nodes), 'meshes', nv, 'verts', nt, 'tris', round((28 + len(j) + len(b)) / 1e6, 1), 'MB')
def num(x): return ('%.4f' % x).rstrip('0').rstrip('.').replace('-0', '-0') if abs(x) > 5e-5 else '0'
def kit():
    k = json.load(open(D + 'kit.json')); L = []
    for name in k:
        m = k[name]; L.append('\t\t%s = {' % name); L.append('\t\t\tarmIn = %s,' % num(m['armIn'])); m.get('neck') and L.append('\t\t\tneck = { %s },' % ', '.join(num(v) for v in m['neck'])); L.append('\t\t\tmeshes = {')
        for e in m['meshes']:
            L.append('\t\t\t\t{ "%s", "%s", %s, { %s }, { %s }, "%s", "%s", %s },' % (e['limb'], e['name'], ids[key(geo[e['id']])], ', '.join(map(num, e['size'])), ', '.join(map(num, e['at'])), e['color'].lower(), e['mat'], num(e['fill'])))
        L.append('\t\t\t},'); L.append('\t\t\tkeeps = {')
        for e in m['keeps']:
            L.append('\t\t\t\t{ "%s", "%s", %d, { %s }, { %s }, "%s" },' % (e['limb'], e['name'], e['n'], ', '.join(map(num, e['size'])), ', '.join(map(num, e['cf'])), e['color'].lower()))
        L.append('\t\t\t},'); L.append('\t\t},')
    body = '\n'.join(L); ver = hashlib.md5(body.encode()).hexdigest()[:8]
    open('src/server/Build/%sKit.luau' % SET, 'w', encoding='utf8', newline='\n').write(
        '-- GENERATED (tools/design/%s + zombie_glb.py): %s.\n' % (('boss_meshes.py', 'the bosses (user 2026-12-16)') if SET == 'BossMesh' else ('zombie_meshes.luau', 'the upgraded regular zombies (user 2026-12-15)')) +
        '-- meshes: body part, name, mesh id, size, centre in the body part, colour, material, fill (share of its box it takes)\n'
        '-- keeps: kit parts that stay as they are: body part, name, nth of that name, size, CFrame in the body part, colour\n'
        '-- armIn: studs the arms (hit boxes and shoulder joints too) sit closer to the body; neck: how far the head moves. Applied by Build/ZombieMesh.\n'
        'return {\n\tVersion = "%s%s",\n\tModels = {\n%s\n\t},\n}\n' % ('b' if SET == 'BossMesh' else 'z', ver, body))
    print('kit', ver, len(L), 'lines')
def learn(path):  # 'name number' lines from Studio (AssetService:LoadAssetAsync on the upload, MeshId per MeshPart)
    for l in open(path):
        if len(l.split()) >= 2 and l.split()[0] in geo: ids[key(geo[l.split()[0]])] = int(l.split()[1])
    json.dump(ids, open(IDS, 'w', newline='\n'), indent=0, sort_keys=True); print(len(ids), 'known shapes')
{'glb': glb, 'learn': learn, 'kit': kit}[sys.argv[1]](*sys.argv[2:3])
