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
   Then `tools/review/lab_drops.luau` (flood from the spawns: every step off an edge >6 down = a hit; LAB_DROPS CLEAN or the
   3-cell pit niche under the Wing viewport glass, a known artifact). Edge rails come from LabRework.edgeGuards (PassThrough
   for the navmesh, so lab_routes can't see them): after a guard change diff the flood's reach with GuardCols off vs on
   (`_G.LAB_DROP_SEEN`); every lost cell must be an edge cell.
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
   from their MeshIds with `AssetService:CreateMeshPartAsync` (dumped as JSON from a place that has them). Publish: bring that
   Studio window to the front (taskbar thumbnail), click the viewport, Alt+P or File > Publish (2026-12-19: File has Publish again; a RE-publish shows NO dialog, so no confirmation; save_place only
   saves a version); the "Manage audience" dialog after it = published, close it with Done. A RE-transfer only swaps
   workspace.Map (Models, meshes, Lighting, kits stay): ~1.1 MB rbxm, 2 chunks, LoadAsset into nil, old Map destroyed per child; register collision group NavRamp (collides with nothing) in the cloud place too. New boss/zombie kits: re-bake there from a CLONE of Build (`require(clone.BuildModels).bake()`): the original module stays cached in Edit after Rojo syncs, so it bakes the OLD kit (same Kit hash, new bosses missing).
11. Offline flicker gate on an interior Studio-built map (map3-leftovers): `python maps/Lab/lab_dump_recv.py` (port 34993,
   background), then in Edit `loadstring(HttpGet tools/review/lab_dump.luau)()` (every visible Level1 part + each mesh's
   triangles via EditableMesh; use `localhost`, Studio refuses 127.0.0.1) -> `blender -b --factory-startup --python
   maps/Lab/lab_scene.py` -> `blender -b maps/Lab/out/lab.blend --python maps/_gate/preship.py -- --config
   maps/Lab/preship.json` (only zfight; zfight_zones = the play volume from anchors.json, generated by lab_layout.py).
   Fix by class in the code that makes the parts; kit-mesh internals need a re-export + upload (a cloud-place Studio).
12. New set pieces while no cloud-place Studio is free (no mesh uploads): build them from Parts in `Build/LabRework`
   (render-only unless solid()), reuse an already uploaded model by InsertService:LoadAsset in Edit into
   ServerStorage.LabExtra (Map 1's hazmat suits). Generated Luau tables stay < 200k chars (a Studio Source cap): compact lua().
13. Scans after every Lab rebuild (map3 round 3; Edit, each `loadstring(HttpGet tools/review/<x>.luau)()`, run in a task.spawn
   + poll a _G string): lab_sky (rays to sky/void, kit seams filtered), lab_props (prop OBB overlaps/floating), lab_signs
   (signs per zone), lab_doorleaf (no closed leaf in a bought opening), lab_drops, lab_routes, sweep, and the fit gates (map3
   fix 3; some `return` their report, so print the chunk's return too): lab_pilasters, lab_windows, lab_ceiling, lab_lights,
   lab_stairtop, lab_core (the core's member connections, Build/LabCoreDress) - each ends LAB_<X> CLEAN. Then the dump zfight
   (step 11) and `python maps/Lab/lab_z1_colliders.py` (kit H furniture -> Build/LabZ1Colliders, rerun after a kit H change).
   lab_layout prints "coplanar shell faces stepped back N": the pass that keeps shell faces off each other's planes.
   Play walk test for colliders: hum:MoveTo into a desk/crate/chair and log where the root stops.
14. Map-wide fixes (map3 pass 1): a review finding is fixed as a RULE in Build/LabFit (runs last in BuildLab.dress: devices
   behind furniture/stairs go, furniture fit to walls, one collider per furniture model, lamps .3 off walls, bare shell faces
   clad, coplanar own faces .05 proud/behind) or in the generator (lab_layout trims/shifts, lab_dress variants), never a
   spot patch. Its one-line report is the before/after number. The dump gate counts same-colour pairs
   (preship.json `zfight_same_colour`); classify the hits shell / own / kit (`Module__Module_Cn` = LabDress kit) before
   fixing. Kit exports run zfight.nudge per job before split (bw_dress_export.py, KIT=H|L|M|N), re-upload, new ids.
15. Pass 2 additions: new dressing that is not kit placement goes in Build/LabFinish (runs before LabFit, so fit / colliders /
   clad / snap cover it; add its name to LabFit furniture() + MapCull's Lab list). LabFit snap (last) slides wall-backed
   furniture off pilasters onto the BUILT kit face (cuts a pilaster to a stub if no spot is clear). Every flight gets a
   hidden `_Ramp` through its noses in CollisionGroup NavRamp (navmesh only); lab_routes STAIR lines must all be ok.
