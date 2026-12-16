# Exports the remodel pieces (ls_props7 + the cracks of ls_props6) as one GLB + src/server/Build/RemodelKit.luau (material +
# colour per part): blender -b --factory-startup --python remodel_export.py  -> out/remodel/LastStopRemodel.glb
# One upload; Build/Remodel groups the parts back into models by name (<Model>_C<n> / <Model>_Glow_<key>).
# KIT=pumpsdress / dinerdress: the forecourt and the diner -> LastStop<Pumps|Diner>Dress.glb + <Pumps|Diner>DressKit.luau.
# KIT=garagedress: the garage's fit-out (ls_garage_dress.JOBS) -> LastStopGarageDress.glb + GarageDressKit.luau.
# KIT=bunkerdress: the bunker room's dressing (ls_bunker_dress.JOBS) -> LastStopBunkerDress.glb + BunkerDressKit.luau.
# KIT=bunker: only the bunker (ls_bunker.JOBS) -> LastStopBunker.glb + src/server/Build/BunkerKit.luau.
# KIT=tower: only the radio tower (assets/design/RadioTower) -> LastStopTower.glb + src/server/Build/RadioTowerKit.luau (+ M.Markers).
# OUT_DIR: where the GLB goes (the upload-approved folder is C:/Users/yaq/RobloxProjects/Outbreak-solo/maps/LastStop/out/remodel).
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); os.chdir(HERE)
import bpy, bmesh, math
import ls_props12 as L
from ls_kit import G
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
MAP = json.load(open('material_map.json'))
KIT = os.environ.get('KIT', 'remodel')
OUT = os.environ.get('OUT_DIR', 'out/remodel'); os.makedirs(OUT, exist_ok=True)

FENCE = {}                                  # name: (post distance, left post, right post, arms)
for n, w in dict(Chainlink10=9.5, Chainlink13=12.7, Chainlink11=11.0, Chainlink7=6.5, Chainlink5=4.5, Chainlink1=1.1).items(): FENCE[n] = (w, True, True, True)
for n, w in dict(Chainlink10_nl=9.5, Chainlink6_nl=6.0, Chainlink7_nl=6.5, Chainlink4_nl=3.5, Chainlink3_nl=3.1, Chainlink16_nl=15.9).items(): FENCE[n] = (w, False, True, True)
for n, w in dict(Chainlink10_nr=9.5, Chainlink6_nr=5.7, Chainlink4_nr=4.1, Chainlink3_nr=2.8).items(): FENCE[n] = (w, True, False, True)
for n, w in dict(Chainlink6_np=6.08, Chainlink12_np=11.48, Chainlink4_np=3.48).items(): FENCE[n] = (w, False, False, False)

jobs = [(L.mystery_box_body, (), 9), (L.mystery_box_lid, (), 7), (L.buy_door, (1,), 7), (L.buy_door, (-1,), 7), (L.backbar2, (), 10)]
jobs += [(L.barricade, (k,), 10) for k in (1, 2, 3)]
jobs += [(L.letters, a, 2) for a in (
    ('Letters_aisle0', 'SNACKS  DRINKS', 2.7, .65, .09, 'cream', .85, None, 1, 0), ('Letters_aisle1', 'CANDY  CHIPS', 2.7, .65, .09, 'cream', .85, None, 1, 0),
    ('Letters_hut', 'SNACK BAR', 6.5, 1.3, .28, 'yellow', .8, None, 1), ('Letters_lightbox', 'HOT FOOD  COLD DRINKS', 4.8, .6, .12, 'red', .5, None, 1, 0),
    ('Letters_gas', 'GAS', 6.4, 3.4, .6, 'red', .55, None, 1, 0))]
jobs += [(L.chainlink2, (n,) + v, 2) for n, v in FENCE.items()]
jobs += [(L.car2, a, 9) for a in (('sedan', 0), ('sedan', 1), ('sedan', 2), ('wagon', 1), ('wagon', 2), ('pickup', 1), ('pickup', 2))]
jobs += [(L.cruiser2, (), 9), (L.lift2, (), 11), (L.booth2, (), 7), (L.counter2, (), 9), (L.jukebox2, (), 8), (L.pendant2, (), 4), (L.box_empty2, (), 9), (L.trash_can2, (), 9), (L.condiments2, (), 10)]
jobs += [(L.gondola_a, (), 13), (L.gondola_b, (), 13), (L.gondola_w, (), 12), (L.gondola_w, ('LootGondola_g', True), 10), (L.cooler4, (), 17), (L.cooler2, (), 13), (L.spill_loot, (), 12), (L.patio_light, (), 9), (L.pump_one, (), 9)]
jobs += [(f, (), n) for f, n in L.TERRACE + L.FLOORS + L.PARTS12]
import ls_bosses                                                              # bosses 2-4: one prop per body part, root space
for _kit in ls_bosses.KITS:
    for _P in _kit().props(): jobs.append(((lambda P=_P: P), (), 6))
MAP['overrides']['BossBoulder'] = {'concrete': 'Slate', 'red': 'SmoothPlastic', 'cream': 'SmoothPlastic'}
MAP['overrides']['BossBloat'] = {'dirt': 'SmoothPlastic', 'red': 'SmoothPlastic', 'cream': 'SmoothPlastic'}
MAP['overrides']['BossAbom'] = {'red': 'SmoothPlastic', 'laminate': 'SmoothPlastic', 'cream': 'SmoothPlastic'}
MAP['overrides']['LootGondola'] = MAP['overrides']['LootSpill'] = {'steel': 'SmoothPlastic', 'laminate': 'Cardboard'}
MAP['overrides']['BackGround'] = {'teal': 'Grass', 'concrete': 'Concrete'}
MAP['overrides']['GrimeShop'] = MAP['overrides']['GrimeDiner'] = {'tile': 'SmoothPlastic', 'concrete': 'Concrete'}
MAP['overrides']['TerraceDeck'] = MAP['overrides']['StringLights'] = {'wood': 'Wood'}
MAP['overrides']['TerraceFloor'] = {'concrete': 'Concrete', 'red': 'Brick', 'blue': 'CeramicTiles', 'cream': 'CeramicTiles', 'dirt': 'Ground'}
MAP['overrides']['TerracePlanters'] = {'red': 'Brick', 'teal': 'SmoothPlastic', 'dirt': 'Ground', 'wood': 'Wood'}
MAP['overrides']['TerraceWall'] = {'tile': 'CeramicTiles', 'dirt': 'Concrete', 'laminate': 'Plaster', 'wood': 'Plaster', 'teal': 'Plaster', 'yellow': 'Plaster', 'red': 'Plaster', 'blue': 'Plaster'}
MAP['overrides']['SunBeds'] = {'red': 'Fabric', 'teal': 'Fabric'}
MAP['overrides']['TrashCan_b'] = {'wood': 'CorrodedMetal'}
MAP['overrides']['BunkerMound'] = {'teal': 'Grass', 'dirt': 'Ground'}
MAP['overrides']['BunkerRocks'] = {'concrete': 'Slate'}
MAP['overrides']['CarB_'] = MAP['overrides']['LiftB'] = {'teal': 'CarPaint', 'steel': 'SmoothPlastic'}     # paint = one part, coloured per car in Build/Remodel
if KIT == 'bunker':
    import ls_bunker
    jobs = list(ls_bunker.JOBS)
if KIT == 'bunkerdress':                                                    # the bunker room's dressing (ls_bunker_dress)
    import ls_bunker_dress
    _paint = {'teal': 'Metal', 'red': 'Metal', 'yellow': 'Metal', 'blue': 'Metal', 'steel': 'Metal', 'cream': 'SmoothPlastic', 'wood': 'WoodPlanks', 'laminate': 'Wood', 'rubber': 'SmoothPlastic', 'dirt': 'Metal'}
    MAP['overrides']['BunkerDressShelter'] = dict(_paint, cream='Fabric', laminate='Cardboard')
    MAP['overrides']['BunkerDressPortal'] = dict(_paint, yellow='SmoothPlastic')
    MAP['overrides']['BunkerDressStores'] = MAP['overrides']['BunkerDressClutter'] = dict(_paint, laminate='Cardboard', dirt='Metal')
    MAP['overrides']['BunkerDressComms'] = dict(_paint, dirt='Metal')
    MAP['overrides']['BunkerDressSuits'] = dict(_paint, yellow='Fabric', dirt='SmoothPlastic')
    MAP['overrides']['BunkerDress'] = _paint
    jobs = list(ls_bunker_dress.JOBS)
if KIT == 'shopsidesdress':                                                 # the shop's alley, back and west walls (ls_shopsides_dress)
    import ls_shopsides_dress
    MAP['overrides']['ShopSidesDress'] = {'teal': 'Metal', 'red': 'Concrete', 'yellow': 'Metal', 'blue': 'Metal', 'steel': 'Metal', 'cream': 'SmoothPlastic', 'wood': 'WoodPlanks', 'laminate': 'Cardboard', 'rubber': 'SmoothPlastic', 'dirt': 'Metal', 'concrete': 'Concrete', 'tile': 'Plaster'}
    jobs = list(ls_shopsides_dress.JOBS)
if KIT == 'spawndress':                                                     # the spawn shop's fit-out (ls_spawn_dress)
    import ls_spawn_dress
    _p = {'teal': 'Metal', 'red': 'Metal', 'yellow': 'Metal', 'blue': 'Metal', 'steel': 'Metal', 'cream': 'SmoothPlastic', 'wood': 'WoodPlanks', 'laminate': 'Cardboard', 'rubber': 'SmoothPlastic', 'dirt': 'Metal', 'concrete': 'Concrete', 'tile': 'Plaster'}
    MAP['overrides']['SpawnDressWalls'] = dict(_p, red='Concrete')
    MAP['overrides']['SpawnDressOutside'] = dict(_p, red='Concrete')
    MAP['overrides']['SpawnDress'] = _p
    jobs = list(ls_spawn_dress.JOBS)
if KIT == 'garagedress':                                                    # the garage's fit-out, inside and out (ls_garage_dress)
    import ls_garage_dress
    _p = {'teal': 'SmoothPlastic', 'red': 'SmoothPlastic', 'yellow': 'SmoothPlastic', 'blue': 'SmoothPlastic', 'steel': 'SmoothPlastic', 'cream': 'SmoothPlastic', 'wood': 'WoodPlanks', 'laminate': 'Cardboard', 'rubber': 'SmoothPlastic', 'dirt': 'Metal', 'concrete': 'Concrete', 'tile': 'Plaster'}
    MAP['overrides']['GarageDress'] = _p
    jobs = list(ls_garage_dress.JOBS)
if KIT in ('pumpsdress', 'dinerdress', 'carwashdress'):                                     # the forecourt (ls_pumps_dress) and the diner (ls_diner_dress)
    import importlib
    _p = {'teal': 'SmoothPlastic', 'red': 'SmoothPlastic', 'yellow': 'SmoothPlastic', 'blue': 'SmoothPlastic', 'steel': 'SmoothPlastic', 'cream': 'SmoothPlastic', 'wood': 'WoodPlanks', 'laminate': 'Fabric', 'rubber': 'SmoothPlastic', 'dirt': 'Ground', 'concrete': 'Concrete', 'tile': 'Plaster'}
    MAP['overrides']['PumpsDressBeds'] = dict(_p, red='Concrete')
    MAP['overrides']['PumpsDressPlants'] = dict(_p, teal='Grass')
    MAP['overrides']['PumpsDress'] = MAP['overrides']['DinerDress'] = MAP['overrides']['CarwashDress'] = _p
    jobs = list(importlib.import_module('ls_%s_dress' % KIT[:-5]).JOBS)
if KIT in ('laundrydress', 'moteldress', 'ruindress'):                      # laundromat, motel fronts, wreckage (ls_laundry/motel/ruin_dress)
    import importlib
    _p = {'teal': 'SmoothPlastic', 'red': 'SmoothPlastic', 'yellow': 'SmoothPlastic', 'blue': 'SmoothPlastic', 'steel': 'Metal', 'cream': 'SmoothPlastic', 'wood': 'WoodPlanks', 'laminate': 'Fabric', 'rubber': 'SmoothPlastic', 'dirt': 'Ground', 'concrete': 'Concrete', 'tile': 'Plaster', 'green': 'SmoothPlastic'}
    MAP['overrides']['LaundryDress'] = _p
    MAP['overrides']['MotelDress'] = dict(_p, cream='Plaster', red='Concrete')
    MAP['overrides']['RuinDress'] = dict(_p, red='Concrete', cream='Plaster')
    jobs = list(importlib.import_module('ls_%s_dress' % KIT[:-5]).JOBS)
MARKS = {}
if KIT == 'tower':                                                          # Last Stop radio tower (assets/design/RadioTower)
    sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..', '..', 'assets', 'design', 'RadioTower')))
    import tower_props
    MAP['overrides']['RadioTower'] = {'laminate': 'SmoothPlastic', 'dirt': 'Fabric', 'cream': 'SmoothPlastic', 'wall': 'SmoothPlastic', 'red': 'SmoothPlastic', 'teal': 'SmoothPlastic', 'blue': 'SmoothPlastic'}
    def _tower():
        P = tower_props.radio_tower(); MARKS.update(P.marks); return P
    jobs = [(_tower, (), 24)]
PARTS, CENTRE, TRIS, TIPS, done = {}, {}, {}, {}, []


def split(ob, limit):
    me = ob.data; img = me.materials[0].node_tree.nodes['Image Texture'].image
    w, h = img.size; px = list(img.pixels); uvl = me.uv_layers.active.data
    over = next((m for k, m in MAP['overrides'].items() if ob.name.startswith(k)), None)
    groups = {}
    for p in me.polygons:
        uv = uvl[p.loop_indices[0]].uv; ci = min(15, int(uv.x * 16))
        mat = MAP['columns'].get(str(ci), 'SmoothPlastic')
        if isinstance(over, dict): mat = over.get(MAP['names'][ci], mat)
        i = (int(min(.999, max(0, uv.y)) * (h - 1)) * w + int(min(.999, max(0, uv.x)) * (w - 1))) * 4
        groups.setdefault((mat, tuple(min(255, round(px[i + k] * 255 / 22) * 22) for k in range(3))), []).append(p.index)
    keys = sorted(groups, key=lambda k: -len(groups[k]))
    while len(keys) > limit:                                               # merge the two closest groups, same material first, small ones first
        pair = min(((a, b) for i, a in enumerate(keys) for b in keys[:i]),
                   key=lambda ab: (0 if ab[0][0] == ab[1][0] else 4000 if 'CarPaint' in (ab[0][0], ab[1][0]) or 'Glass' in (ab[0][0], ab[1][0]) else 160) + sum(abs(x - y) for x, y in zip(ab[0][1], ab[1][1])) + min(len(groups[ab[0]]), len(groups[ab[1]])) * .05)
        a, b = sorted(pair, key=lambda k: -len(groups[k]))
        groups[a] += groups.pop(b); keys.remove(b)
    out = []
    for ci, key in enumerate(keys):
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); keep = set(groups[key])
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context='FACES')
        uv = bm.loops.layers.uv.active
        for f in bm.faces:
            ax = max(range(3), key=lambda a: abs(f.normal[a])); a2, b2 = [i for i in range(3) if i != ax]
            for l in f.loops: l[uv].uv = (l.vert.co[a2] / (3.2 if key[0] == 'Brick' else 8), l.vert.co[b2] / (3.2 if key[0] == 'Brick' else 8))
        nm = '%s_C%d' % (ob.name, ci); nme = bpy.data.meshes.new(nm); bm.to_mesh(nme); bm.free()
        m = bpy.data.materials.new(nm); m.diffuse_color = (*[x / 255 for x in key[1]], 1); nme.materials.append(m)
        no = bpy.data.objects.new(nm, nme); sc.collection.objects.link(no); out.append(no)
        PARTS[nm] = (key[0], key[1])
    bpy.data.objects.remove(ob)
    return out


def glow_rgb(key):
    c = G.GLOW[key]
    if isinstance(c, str): return tuple(int(c.lstrip('#')[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(round(x * 255)) for x in c) if max(c) <= 1 else tuple(int(x) for x in c)


def take(P, lim):
    before = set(bpy.data.objects)
    G.to_kit(P, sc.collection)
    for ob in [o for o in bpy.data.objects if o not in before]:
        if '_Glow_' in ob.name:
            PARTS[ob.name] = ('Neon', glow_rgb(ob.name.split('_Glow_')[1]))
            ob.data.materials.clear(); ob.data.materials.append(bpy.data.materials.new(ob.name)); done.append(ob)
        else: done.extend(split(ob, lim))


for fn, a, lim in jobs:
    P = fn(*a)
    TRIS[P.name] = P.tris
    if getattr(P, 'tips', None): TIPS[P.name] = P.tips
    take(P, lim)
P = L.Prop('AxisProbe')                                                     # thin rods out to +X and to -Z (Roblox space), 60 up
for size, loc in (((4, .2, .2), (2, 60, 0)), ((.2, .2, 2), (0, 60, -1))): P.add(L.at(L.box(size, 0), loc), L.S('red', base=.5))
take(P, 1)
for o in done:                                                              # bounding box centres, Roblox space
    cs = [v.co for v in o.data.vertices]
    c = [(min(v[k] for v in cs) + max(v[k] for v in cs)) / 2 for k in range(3)]
    CENTRE[o.name] = (-c[0], c[2], c[1])
for o in sc.objects: o.select_set(o in done)
bpy.context.view_layer.objects.active = done[0]
bpy.ops.export_scene.gltf(filepath=OUT + {'bunker': '/LastStopBunker.glb', 'bunkerdress': '/LastStopBunkerDress.glb', 'spawndress': '/LastStopSpawnDress.glb', 'garagedress': '/LastStopGarageDress.glb', 'pumpsdress': '/LastStopPumpsDress.glb', 'dinerdress': '/LastStopDinerDress.glb', 'carwashdress': '/LastStopCarwashDress.glb', 'shopsidesdress': '/LastStopShopSidesDress.glb', 'laundrydress': '/LastStopLaundryDress.glb', 'moteldress': '/LastStopMotelDress.glb', 'ruindress': '/LastStopRuinDress.glb', 'tower': '/LastStopTower.glb'}.get(KIT, '/LastStopRemodel.glb'), export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=True, export_normals=True, export_materials='EXPORT')
for n, t in TRIS.items(): print('TRI', n, t)
print('PARTS', len(PARTS), 'UNIQUE', sum(TRIS.values()))
lua = ['-- generated by maps/LastStop/remodel_export.py' + (' (KIT=%s)' % KIT if KIT != 'remodel' else '') + ': material, colour, centre of every remodel part; spark points of the cracks', 'local M = {}', 'M.Parts = {']
for n, (m, c) in sorted(PARTS.items()): lua.append('\t["%s"] = { "%s", %d, %d, %d, %.4f, %.4f, %.4f },' % ((n, m) + tuple(c) + CENTRE[n]))
lua += ['}', 'M.Tips = {']
for n, t in TIPS.items(): lua.append('\t["%s"] = { %s },' % (n, ', '.join('Vector3.new(%g, %g, %g)' % tuple(p) for p in t)))
lua += ['}', 'M.Markers = {'] + ['\t%s = Vector3.new(%g, %g, %g),' % ((k,) + tuple(v)) for k, v in sorted(MARKS.items())]
lua += ['}', 'M.Tris = { %s }' % ', '.join('["%s"] = %d' % kv for kv in TRIS.items()), 'return M', '']
open('../../src/server/Build/' + {'bunker': 'BunkerKit.luau', 'bunkerdress': 'BunkerDressKit.luau', 'spawndress': 'SpawnDressKit.luau', 'garagedress': 'GarageDressKit.luau', 'pumpsdress': 'PumpsDressKit.luau', 'dinerdress': 'DinerDressKit.luau', 'carwashdress': 'CarwashDressKit.luau', 'shopsidesdress': 'ShopSidesDressKit.luau', 'laundrydress': 'LaundryDressKit.luau', 'moteldress': 'MotelDressKit.luau', 'ruindress': 'RuinDressKit.luau', 'tower': 'RadioTowerKit.luau'}.get(KIT, 'RemodelKit.luau'), 'w', encoding='utf-8', newline='\n').write('\n'.join(lua))
