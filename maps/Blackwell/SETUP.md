# Blackwell Asylum (Map 2): rebuild + import

1. Build + export (headless, from this folder): `sh export.sh`. It runs `bw_build.py` (-> `bw_map.blend`, `anchors.json`,
   `material_map.json`, `previews/map_stats.json`) and the skill exporter (budget 230k, props 6k, hero 20k). Must end `EXPORT_OK`.
   Collision kinds per prop: `collision_rules.json`.
2. Gates (`sh export.sh` runs build, exporter, colliders, colours, routes: EXPORT_OK, COLLIDER_GAPS 0, ROUTES_NARROW 0): `blender -b --factory-startup --python bw_check.py -- bw_map` (walk routes, clips, floats, inside-out parts:
   `studio/MAP_check.txt` must be all `0 issues`) and
   `blender -b bw_map.blend --python ../_gate/preship.py -- --config preship.json --only contact,wall_flush,joins,glass,panels`
   -> `PRESHIP_OK` (the grid checks assume one ground plane; Blackwell is 4 levels, so traversal = bw_check WALKS + Studio sweep).
3. Renders: `BW_ROOF=0 blender -b --factory-startup --python bw_preview.py -- bw_map <shots>` (shot names in `bw_map.SHOTS`).
4. Copy `roblox/BlackwellSetup.lua` -> `src/server/Build/BlackwellSetup.luau`; `python hooks_lua.py` -> `src/server/Build/BlackwellHooks.luau`.
5. Upload: `blender -b --factory-startup --python pack_upload.py` -> `out/upload/BlackwellPack0/1.glb` (+ pack.json), then Open Cloud
   POST /assets/v1/assets (Model, group creator) for each pack; `out/upload` is the approved upload folder. Ids -> `roblox/asset_ids.json`.
6. Studio (Map 2 place 101407940904614 in the DAWN universe, Edit): run `studio_assemble.luau` (-> `ServerStorage.BlackwellKit`), then re-mesh every hull/precise
   kit part with `AssetService:CreateMeshPartAsync` + `ApplyMesh` (setting CollisionFidelity on an existing part does NOT change its
   physics, and clones lose it; shells + ground are render only, so only props need it), then
   `require(Build.BlackwellSetup:Clone()).Build(kit, workspace)`, then `require(Build.BlackwellPolish:Clone()).apply(workspace.Blackwell)`
   (box colliders from bw_colliders.py, shells CanCollide off / CanQuery on, true colours from bw_colours.py); raycast floors (F1 0, F2 16).
   Rows-only changes (moved props): re-export, merge the Setup module, rebuild; no re-upload unless a mesh changed.
7. Studio sweep (`tools/review/sweep.luau`) -> `SWEEP CLEAN`, then the playtest-reviewer per zone.
8. Game hookup (place 101407940904614): copy the Last Stop door/debris kit (ServerStorage.RemodelKit DoorPanelB_L/R,
   Debris_b1..3) and ReplicatedStorage MysteryBoxMesh/BoxEmptyMesh/CrowMesh(/BossMeshes) from the DAWN place with
   `tools/studio/mesh_copy.luau` (serialise there, rebuild here), then
   `require(Build.BuildBlackwell:Clone()).build()` -> workspace.Map.Level1 (attr Map = "Blackwell") + Map.BoxSpots, save.
   Play: Party Solo joins a round on whatever Level1 the place holds. Wall buys: Config/WallBuysBlackwell.
