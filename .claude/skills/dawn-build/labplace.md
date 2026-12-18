# Recipe: a map in its own LOCAL place, built from one layout file (Map 3 The Lab, 2026-12-18)

1. ONE layout script (`maps/Lab/lab_layout.py`) = rooms (walls outside the rect, holes in absolute u), stairs, hooks,
   spawns, zones, doors -> `Build/LabLayout.luau` + the hooks doc (`assets/design/Map3/HOOKS.md`, generated: never hand-edit).
2. Place file: `rojo build -o <place>.rbxl` from the worktree, open it in a NEW Studio process; never touch other Studio windows.
3. Code into that Studio without Rojo: `python -m http.server 34990 --bind 127.0.0.1` in the worktree, then
   `HttpService:GetAsync("http://localhost:34990/<repo path>")` (127.0.0.1 is blocked, localhost is not) and set Source
   (tools/studio/localsync.luau). A Source over 200k chars is refused: emit compact rows (lab_dress Dress tuples).
4. `require(Build.X:Clone())` for every module you just changed (a required module caches its old table); a module that
   requires its siblings via script.Parent (Remodel, LabZ1, GrimePass) is cloned, RENAMED and parented beside the original,
   then required (in place it may be the cached old copy).
5. Kits: modules authored AT THE ORIGIN (wall face z 0, room side -Z, floor y 0) -> `bw_dress_export.py` KIT=<letter> ->
   upload; `Remodel.assemble` gives one Model per module with pivot at the origin -> clone + PivotTo many times (instancing).
   Stretch a bay to fit with per-part Size/position scaling in model space (0.8-1.2 only).
6. Open Cloud upload from a LOCAL-file Studio fails (no asset scope): call open_cloud_invoke through a cloud-place Studio
   id (read-only use of that window; it edits nothing there).
7. Gates: `tools/review/lab_routes.luau` (real agent, every leg) after the shell AND after the dressing (colliders + rails
   change it; it also fails any wall module with no shell wall behind it, WALL_LOOSE); sweep.luau's room-join clips, Map 1 wall-buys and y-0 routes are false positives on this map.
8. Look: LookLibrary.apply(level, "Lab") + GrimePass (Lab entry; walls = Structure.LabShell, areas = LabDressLayout.GrimeAreas).
   Judge BOTH power states (Main off = Backup only) and take each Edit capture twice after a big camera move.
9. Polish (map3-polish): the kit export groups colours by rounding to an 18-grid (close shades merge, cool steel turns
   lavender): check the PART lines the export prints, then remap per module in BuildLab finish() (RACK roles, GLOW, kit N
   desaturate). A kit at ~100 parts -> a new letter (KIT=N: JOBS_NEW in lab_props.py, 'N' in bw_dress_export, KIT_IDS.N).
   Parts-built polish (stairs over the hidden shell boxes, the lift gate in Story_LiftDoor.Leaf as a Roll model, glass
   cracks, services runs, light fixtures from DressLayout.Lights `fix`) lives in Build/LabPolish, called at dress()'s end.
10. Local file -> the real cloud place (2026-12-18, Lab.rbxl -> place 70810823156477). A DAWN place has no HTTP allowlist, so:
   in the LOCAL file (HTTP works) `SerializationService:SerializeInstancesAsync({workspace.Map})` (+ ServerStorage kits,
   MaterialService) -> `EncodingService:Base64Encode` -> POST in <= 800 KB chunks to a local relay
   (scratch `xfer.py`, GET+POST) -> join + base64-decode to `<approved folder>/X.rbxm` -> open_cloud POST
   /assets/v1/assets (Model, group, contentType model/x-rbxm) -> in the cloud place `InsertService:LoadAsset(id)` and
   parent in chunks (detach big children first, re-add one per task.wait()). Then: Lighting props copied by hand,
   DevMockSave removed, `workspace.StreamingEnabled = false` (a new place streams; the Lab was built and culled unstreamed),
   `BuildModels.bake()` (require the ORIGINAL module: a clone can't reach its siblings), and the box/crow meshes rebuilt
   from their MeshIds with `AssetService:CreateMeshPartAsync` (dumped as JSON from a place that has them). Publish is
   File > Publish to Roblox in that Studio (save_place only saves a version).
