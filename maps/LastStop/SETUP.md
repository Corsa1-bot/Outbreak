# Last Stop v2: rebuild + import (Lane A)

1. Build (headless): `blender -b --factory-startup --python ls_map.py -- norender` (previews: drop `norender`; `power` = power-on look).
2. Export: `blender -b ls_map.blend --python <skill>/scripts/roblox_export.py -- --name LastStop --materials --budget 200000
   --prop-budget 6000 --hero-budget 20000 --hero "ScreenTower|Canopy" --water "(?i)water|lake|river|stream|pond|falls|moat"
   --float-ok "(?i)hang|Poster|CeilGrid|Troffer|Pendant|AisleSign|ConvexMirror|ShopLight|PowerBox|NeonOwl|glow|MotelUnit|Rail|Stair|WinFrame|BoardedGlass|lamp-rope|rope"`
   (`pool` is not water here; wall/ceiling fixtures hang on purpose). Must end `EXPORT_OK`.
3. Copy `roblox/LastStopSetup.lua` -> `src/server/Build/LastStopSetup.luau`; `python hooks_lua.py` -> `src/server/Build/LastStopHooks.luau`.
4. Upload (interactive Blender, add-on logged in, creator = the GROUP "Modal Studios" that owns the place: user-owned
   assets fail `LoadAsset` with "not authorized"): one collection per GLB (`kit/` + `static/`, manifest names only), each
   uploaded as ONE Model asset (151 uploads, ~6 min at 25/min) instead of one per part (1092). Ids -> `roblox/asset_ids.json`.
5. Studio (Edit): load each id with `InsertService:LoadAsset`, take its Model (named after the file), `WorldPivot = CFrame.new()`,
   parent into `ServerStorage.LastStopKit`; run `roblox/LastStopKitPrep.lua`; then
   `require(game.ServerScriptService.Server.Build.BuildLevel2).build()` (old Level1 is kept in ServerStorage.Level1_v1).
6. Lighting stays Lane B's (`World/Look.luau`): do not run `ApplyLook()`.
