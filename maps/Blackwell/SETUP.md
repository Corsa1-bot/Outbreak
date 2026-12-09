# Blackwell Asylum (Map 2): rebuild + import

1. Build + export (headless, from this folder): `sh export.sh`. It runs `bw_build.py` (-> `bw_map.blend`, `anchors.json`,
   `material_map.json`, `previews/map_stats.json`) and the skill exporter (budget 230k, props 6k, hero 20k). Must end `EXPORT_OK`.
   Collision kinds per prop: `collision_rules.json`.
2. Gates: `blender -b --factory-startup --python bw_check.py -- bw_map` (walk routes, clips, floats, inside-out parts:
   `studio/MAP_check.txt` must be all `0 issues`) and
   `blender -b bw_map.blend --python ../_gate/preship.py -- --config preship.json --only contact,wall_flush,joins,glass,panels`
   -> `PRESHIP_OK` (the grid checks assume one ground plane; Blackwell is 4 levels, so traversal = bw_check WALKS + Studio sweep).
3. Renders: `BW_ROOF=0 blender -b --factory-startup --python bw_preview.py -- bw_map <shots>` (shot names in `bw_map.SHOTS`).
4. Copy `roblox/BlackwellSetup.lua` -> `src/server/Build/BlackwellSetup.luau`; `python hooks_lua.py` -> `src/server/Build/BlackwellHooks.luau`.
5. Upload exactly like Last Stop (`maps/LastStop/SETUP.md` step 4): interactive Blender, add-on logged in, creator = the
   group that owns the place, one Model asset per GLB in `roblox/kit` + `roblox/static`. Ids -> `roblox/asset_ids.json`.
6. Studio (the Map 2 place, Edit): `InsertService:LoadAsset` each id into `ServerStorage.BlackwellKit` (WorldPivot = origin),
   run `roblox/BlackwellKitPrep.lua`, then `require(BlackwellSetup).Build(kit, workspace)`. Lighting stays `World/Look.luau`.
7. Studio sweep (`tools/review/sweep.luau`) -> `SWEEP CLEAN`, then the playtest-reviewer per zone.
