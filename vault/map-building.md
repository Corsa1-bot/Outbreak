# Map building (Blender skill `roblox-map-builder`)

All map / environment work for Outbreak goes through the **roblox-map-builder** skill (scripted headless Blender → Roblox export). Weapons, arms and zombies stay on the Claude Design pipeline (models-vfx.md).

## Where it is (never in this repo)
- Installed per machine (never in Git): PC `C:\Users\yaq\.claude\skills\roblox-map-builder`, Mac `~/.claude/skills/roblox-map-builder` (invoke the skill `roblox-map-builder`; read its `SKILL.md` + the reference it points to for the step you are on).
- Proprietary licence: use + modify locally only. **Never copy, commit, push or paste the skill's files (scripts, references, examples) into this repo or anywhere else.** Our own map scripts import its machinery by path (`sys.path.insert(0, <skill>/scripts)` / examples modules), they do not copy it.
- Security-reviewed 2026-11-22: no network, process spawning, encoded payloads, deletion or Roblox backdoor patterns; Setup modules only destroy their own tagged root.
- Blender: `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe` (set `BLENDER` to it). Build HEADLESS (`-b --factory-startup`). The Blender MCP is for looking only; never open another .blend in the user's interactive Blender.

## Our files
- `maps/<MapName>/`: `BRIEF.md`, `<map>_palette.py`, `<map>_props.py`, `<map>_map.py`, `collision_rules.json`, `anchors.json`, `hooks_lua.py`, `SETUP.md` (ours, committed).
- Generated, NOT committed (gitignored): `*.blend`, `previews/`, `roblox/kit`, `roblox/static`, `studio/` renders. Commit `roblox/*Setup.lua`, `*Hooks.lua`, `report.md`, `manifest.json`.

## Steps (follow SKILL.md; this is the Outbreak order)
1. Brief: archetype + difference table vs our earlier maps (5 of 7 axes differ), spawn view → ONE hero, 3-5 zones, palette, look, "not this".
2. Palette sheet FIRST (value ramps, one glow family + one accent; red = buyables per game.md).
3. Prop kit: every prop judged in `prop_studio.py` close-ups (front + back) before it enters the map. Reject bare boxes / one colour / no bevels / floating parts.
4. Layout script: one `H(x,z)`, paths/zones, hero by hand, reserve spawn→hero sightline, then scatter; `place()` on lowest footprint point.
5. Renders + review loop against `quality_checklist.md` + `bug_gallery.md`; iterate until it passes. Show the user the renders before export.
6. Export with `roblox_export.py`; read `report.md`; fix every warning that isn't a note. Never raise a budget or skip clip checks.
6b. Pre-ship gate (`vault/preship.md`): offline checks clean BEFORE any upload; after the rebuild, the Studio sweep is clean BEFORE the Play reviewer. Fix every finding by class, map-wide.
7. Import (Lane A): mesh route = Studio Import 3D or the Blender "Upload to Roblox" add-on (roblox_pipeline.md §12, needs the user logged in once). If Import 3D is blocked again, use the skill's **stud/Parts mode** (`blocks.py` → `.rbxmx`, Insert from File) or ask the user to do the import click. AxisProbe yaw check, KitPrep, `Build()`.
7b. Look pass (dawn-build look.md): map the new surfaces onto the shared LookLibrary sets (new set only if none fits, added to the library), budget + measure texture memory, apply() only.
8. Hooks: anchors.json → `<Name>Hooks.lua` → our gameplay contract (below). Play-test zombies pathing in every zone.

## Outbreak-specific rules
- Budgets tighter than the skill's: whole map ≤ 230k tris (user raised it from 200k on 2026-11-25 for the remodels) (zombies + gore + viewmodel share the phone budget), props ≤ 6k, hero ≤ 20k.
- Zombie maps are small and tight: doorways ≥ 6 wide (chokepoints), one kitable loop per map, zombie spawn edges out of player sightlines, nothing may block NavMesh paths (check collision table: dressing that zombies walk past = `none` or `box`).
- Interiors: roofs/ceilings separate no-collision props if the camera clips; first person means interiors are seen up close: spend triangles at eye height.
- Lighting: the export's `ApplyLook()` values become Lane B's Look config (Lane B owns Lighting); dark night, never pure black; glow from props (Neon) + few PointLights.
- No text/letters/digits in geometry: signs are blank faces + SurfaceGui anchors.

## Hook kinds → our contract (vault/contract.md)
| Anchor kind | Outbreak object |
|---|---|
| spawn | player SpawnLocation (inside start zone) |
| zone | Zone model bounds (attr `Zone`, `Open`) |
| door / debris | buyable (`Kind`, `Cost`, `Label`, Custom prompt) |
| window | plank window socket (6 planks, `Barricade` tag, repair prompt) |
| zspawn | zombie ground spawn (attr `Zone`) |
| power / box / perk | power switch, mystery box spot, perk machine spot |
| light | curated PointLights (Lane B tunes) |
Tag every hook `Outbreak_<kind>`.

## Map log
<!-- date — map — archetype — status -->
- 2026-11-20 — Map 1 "Last Stop" (gas station / diner) — hand-authored Parts kit before this skill; candidate for a skill rebuild.
- 2026-11-22 — Last Stop v2 import lessons: (1) the place is owned by the GROUP "Modal Studios": upload with the add-on's creator set to the group, user-owned assets fail `LoadAsset` ("not authorized"). (2) Upload one COLLECTION per GLB = one Model asset per prop (151 uploads, ~6 min) instead of one per MeshPart (1092, ~45 min); `LoadAsset(id)` -> Model named after the file, parts keep their offsets. (3) KitPrep's CreateMeshPartAsync re-mesh takes minutes for ~1k parts: run it in a `task.spawn` (an MCP call over ~90 s drops the connection). (4) Exporter placement checks: wall/ceiling fixtures need `--float-ok`, a drained pool must not match `--water`, merge parts that sit on each other into one prop (pump island + dispensers), inset fence posts so panels never share a post.
- 2026-11-23 — Last Stop polish lessons: (1) Blender upload add-on: its OAuth refresh RACES when uploads overlap ("authorization is being modified" -> token revoked, user must re-login): upload strictly one at a time. (2) Printed textures: one atlas PNG uploaded via Studio upload_image, label/print/crack pieces as glow keys with real UVs (exporter keeps glow UVs), BuildLevel2 sets TextureID + SmoothPlastic; compute atlas UVs in the item's LOCAL space before moving it (else they clamp to one colour); Roblox flips v itself, upload the atlas as authored. (3) The walls MeshPart's mesh collision (Default/hull) fills window + door openings: make it visual only and let exact box colliders from the layout be the walls; same for door frames (collision none). Setting CollisionFidelity on loaded MeshParts can silently not apply: force CreateMeshPartAsync for precise props. (4) The exporter treats any name containing "Leaf" as foliage (DoorLeaf -> DoorPanel). (5) Never cull back faces of props that stand free in openings (doors, roller doors, frames).
- 2026-11-23 — Material note: the client Look turns every map Metal part into SmoothPlastic, because Metal renders near black at night. Do not pick Metal in `material_map`/overrides for the looks; use the palette colour instead.
- 2026-11-23 — Audit-fix lessons: (1) a cut in a static ground mesh (pool, pit) only works when the chunk has Precise collision. The kit load leaves Default (hull) collision, which fills the hole, so force CreateMeshPartAsync on Static_Ground too. (2) The place has baked Terrain under the map (grass at about y -2): carve anything sunk below y 0 (pool, pits) out of it with FillBlock Air, with a ~4-stud margin, because voxel smoothing pokes through walls. Last Stop pool: FillBlock(CFrame(110,-9,14), (40,16,36)). (3) Fence tops (box collision) are walkable: stop climbs over zone fences with player-only Border anchors (tall, zombies pass), not by moving every crate.
- 2026-11-23 — Zombie-routing lessons (round 2):
  1. The navmesh ignores chain-link wire meshes. Every fence panel gets a 1-thick invisible body collider in the BulletPass group, which blocks bodies and lets shots through.
  2. 0.12-thick plywood needs solid colliders beside and under a plank socket, plus a cap from y 10 to 24, otherwise players climb the braces and get over. Braces are a separate prop with collision none.
  3. Test routes with the real agent (Brain: radius 1.8, AgentCanJump false), not with jump on. With jump on, Pathfinding treats walls up to ~7 tall as jumpable.
  4. A zone's ground spawns must sit inside its zombie walls.
  5. Studio MCP: `require()` from the plugin/server context gives fresh module copies, so services there were never started. Drive the real game through its remotes from the Client DM instead: Party "Solo" + "LastStop", Admin "god" and "spawn".
  6. Terrain WriteVoxels: the surface lands about 2 studs above the requested occupancy top, so ask for top = target - 2.
  7. SurfaceGui text: TextSize caps at 100 px, so a smaller CanvasSize gives bigger letters. Under coloured emergency light, use LightInfluence ~0.35.
- 2026-11-23 — Round-3 lessons:
  1. Loose items: settle every item on its own lowest vertex (Item.emit settle) and close the bottoms of anything that can lie tipped. A rotated prop must rotate its glow/label meshes too; the fallen gondola's labels floated upright.
  2. Fridge glass: the doors had frames and a glare streak but no pane, so make sure a glass part exists. Crack overlays need atlas UVs baked BEFORE the transform.
  3. Window-frame props have their origin at the opening bottom: place them at the sill (y 3), not the floor.
  4. Wall-buy/wall-item clearance: a probe in front of the wall misses door openings, because the seal/leaf can sit flush or be open. Check against the door hook list, and remember that shared walls (shop west = garage east) carry the other room's door.
  5. Outskirts on a 200k budget:
     - Terrain is free. Use one height grid (Python) that drives both Blender placement and a generated Luau terrain module. Flat under slabs, then ditch, berm, hills; carve the pool.
     - Deep forest: single-card pine impostors (~30 tris) turned to face the map, spacing 14, depth 40, with fog doing the rest.
     - Props sitting only on Roblox terrain (rocks) fail the exporter float check: keep dressing on slabs or skip it.
  6. Re-export changes GLB bytes for props that share code (products), so hash-diffing GLBs is unreliable. Re-upload by source knowledge, or all; 127 uploads one at a time took ~40 min.
  7. Studio MCP: a call over ~60 s (bulk re-mesh, screen capture during heavy work) drops the connection. Run heavy work in task.spawn, poll with short calls, and wait between polls with a background sleep.
- 2026-11-23 — Playtest-review lessons (map round 3, 11 reviewer passes to PASS):
  1. Night look: palette ramps read darker in game than in Blender.
     - 'teal' needles and 'dirt' or low 'concrete' ground read black or maroon at night. Use mid ramps, or recolour foliage hue in BuildLevel2 (the palette has no true green).
     - A MeshPart TextureID only alpha-blends if Transparency > 0. Set 0.02 on decal-like atlas parts (cracks), or they render as black squares.
     - Decal art needs saturated red. At 150 grey or with dark centres it reads as tar.
  2. A glass pane inside a mixed prop can export fused into an opaque colour part. Give every see-through window its own prop, and never build a solid box where the front should be hollow.
  3. Settle and snap at build time:
     - Props on Roblox terrain (bushes) get their centre raycast-snapped and tilted to the slope in BuildLevel2. Precomputed heights miss by up to ~1.8.
     - Placement checks: wall-face yaw (posters faced into the wall at yaw+180), window frames at the sill, rails meeting stairs/landings, fence posts not doubled, and gaps under props.
  4. Wall-buys and dressing must be checked against the door list, including the neighbouring room's door on a shared wall.
  5. Workflow:
     - Hash-diffing GLBs is unreliable; re-upload by what changed.
     - Run long Studio work in task.spawn and poll with short calls.
     - The reviewer can trigger ProximityPrompts with user_keyboard_input "E".
- Roof slabs/fascias on a shared wall end INSIDE the wall (past its centre, short of the neighbour's inner face, e.g. -25.45 for a wall at -25.5..-24.5); check every roof element against each neighbour volume, not only the cited one (Last Stop shop->garage stub, 2 rounds).
- Zombie windows need their inside clear: no prop within ~4 studs inside a window span (landing point + repair stance). Cars, booths, washers and workbenches drifted into 7 window boxes on Last Stop; the gate's 'windows' check catches it.
- Box-collision props block with their whole bounding box: check window landing clearance (1.8 disc) against the collision shape, not the visual mesh (CoolerBank passed the mesh check, failed in Play).
- Wall-buy boards: check the whole reading volume (6 studs out) against props' collision shapes, plus graffiti/decals on the same wall. A hollow cooler and a graffiti hid two boards past the flush check.
- Placeholder-looking prints (generic image icon, unrelated car picture) read as unfinished: every atlas cell must be an in-world ad/label. Appliances face the room (gate 'facing'). Tiled floors clip edge cells instead of dropping them (plain strips along walls).
- 2026-11-25 — `BuildLevel2.polish(level)`: fixes over the uploaded kit (coplanar washer rings, car wash slots, loose window glass, garage corner pilaster); clone the Build folder before requiring it in Edit (module cache). Studio minimised = screen_capture blank and no rendering: restore it with ShowWindowAsync(h, 4).

## Remodel kit (2026-11-25)
- Upload without Blender login: `open_cloud_invoke` POST `/assets/v1/assets` (scopes asset:read/write, creator groupId, file in an approved upload folder: `Outbreak-solo/maps/LastStop/out/remodel`). New version of the same asset: PATCH `/assets/v1/assets/<id>`. Never copy a file into another folder to get past the folder check.
- One GLB for everything: part names `<Model>_C<n>`, centres in `RemodelKit`; `Remodel.assemble` groups them and checks they line up.
- Blender shows inside-out faces, Roblox culls them: `ls_props7._outward` flips closed pieces with negative volume.
- What reads in a render goes black on this map: lift dark metal / rubber in `Remodel.tint`; letters need contrast with their board.
- ProximityPrompt tests: the prompt must be on screen (pin the camera at it) or InputHoldBegin does nothing.

- After a new upload: `Remodel.assemble`, then `Remodel.refresh(level)` (new meshes into placed models), then `apply`.
- One paint part per car (`CarPaint`): colours and wrecks are set in Studio, so one mesh serves every car of a kind.
- Kit `lathe` guesses wrong on open profiles (hubs, stool feet inside out): `ls_props8.lathe` fixes the side by profile direction.
- Bunker kit (2026-12-04): `KIT=bunker OUT_DIR=<approved upload folder> blender -b --factory-startup --python maps/LastStop/remodel_export.py` -> LastStopBunker.glb + `Build/BunkerKit.luau`; asset 74349530048533 (v6: review fixes; v5 74254566581214; v4 98558911657993; v3 94708079794973; v2 101863602688334, v1 119976933148989). In Studio: `Remodel.assemble(imported, require(Build.BunkerKit), "BunkerKit")`, then set `ServerStorage.BunkerKit.BunkerRocks` MeshParts `CollisionFidelity = PreciseConvexDecomposition` from the command bar (a module's write doesn't stick), then `BunkerBuild.apply(level)` (door, colliders, lamps, sign SurfaceGui, fence notch, zone 8, terrain carve, PaP placeholder).
- Bunker room dressing (2026-12-15): same export with `KIT=bunkerdress` (maps/LastStop/ls_bunker_dress.py, preview bunker_preview.py) -> asset 112388764811131; then Remodel.assemble + `Build/BunkerDress.apply(Level1)`. It only replaces its own BunkerDress model.
- Terrain flush with a y 0 part floor (2026-12-04): a full -4..0 voxel cell meshes ~1 stud ABOVE 0 next to low-occupancy cells; fill -4..-1.5 instead (measured -0.2..+0.2). Raycast terrain only after task.wait(~3): the mesher lags FillBlock, so instant reads are stale.
- 2026-12-09 — Map 2 "Blackwell Asylum" (Kirkbride-plan asylum, 3 storeys with 2 playable + garden, morgue, Sub-Level B) — design brief maps/Blackwell/BRIEF.md + REFERENCES.md, waiting for the user's OK on the layout before any Blender work.
- 2026-12-09 — Map 2 import route: `maps/Blackwell/pack_upload.py` packs every kit/static GLB into 2 files (objects `<File>__<Part>`), Open Cloud uploads them from the approved `maps/Blackwell/out/upload` (Model assets 132917708332185, 71315680702117); the importer wraps each object in a Model `<File>__<Part>` holding MeshPart `<Part>` at its exact file position; `studio_assemble.luau` rebuilds `ServerStorage.BlackwellKit`. Map2 place 95036964998852.
- Small props (user 2026-12-15 "too clean, boxes not enough detail"): maps/LastStop/ls_bunker_detail.py holds the detailed versions (crate, carton, ammo, jerry, tin, barrel, medkit, toolbox, lantern, cloth loft, hazmat); stains = `STAINS` in Build/BunkerDress. Painted steel = SmoothPlastic + LK paint (Metal goes black under Realistic); only bright bolts / handles stay Metal. Cloth in ONE tone: per-face shades split a suit into camouflage.
- Spawn shop fit-out (2026-12-15, sample for the rest of Map 1): same export with `KIT=spawndress` (maps/LastStop/ls_spawn_dress.py, preview spawn_preview.py) -> ids in assets/ids.md; Remodel.assemble + `Build/SpawnDress.apply(Level1)` (own model only). Recipe: wall in layers (skirting, boards, rail, piers, cornice), one duct run, ONE theme wall per room, furniture against walls (<= ~2 deep), middle and window landings open (path test radius 1.8). User: first pass was "too much": few signs, no hanging canopy, no loose wires / fuse box, at most 2 wall holes (layered: paint rim, plaster edge, scratch coat, clipped bricks).
- Garage fit-out (2026-12-15): `KIT=garagedress` (ls_garage_dress.py, preview garage_preview.py) + `Build/GarageDress`; both rooms are a Spec for `Build/RoomDress` (boxes, lamps, text, stains, tone): next room = a new ls_<room>_dress.py + a new Spec. Lessons: ducts and pipes must end in a wall, box or machine (collar at every joint); no column (0.6 deep) beside sprayed writing or chalk, it hides letters from the side; keep wall-buy chalk on its dark wall inside a frame; drop whole ribs round decals, never cut them short.
- Pumps + diner fit-out (2026-12-16): `KIT=pumpsdress` / `dinerdress` (ls_pumps_dress.py, ls_diner_dress.py, preview forecourt_preview.py -- <pumps|diner> <shots>). Before designing a room list the RUNTIME things in Play too (wall weapons, perks, fuses, sprays): they are not in the Edit map. A wall weapon gets `chalkboard()` (dark board <= .04 thick behind its card) and 4 studs of free wall and floor. One paint over many panels = the `tile` ramp (Plaster, repainted in Tone); a cream ramp gets split into patches by the export. Flat wall/ceiling/ground kit parts cast no shadow (draw calls). 15 FPS in an unfocused Studio is its own cap: compare with the kits hidden.
- Car wash fit-out (2026-12-16): `KIT=carwashdress` (ls_carwash_dress.py, preview carwash_preview.py -- <shots>) + `Build/CarwashDress`. A room with cold strip lights needs wall paint at about half the wanted brightness (v .45), else it looks like daylight through windows.
- Shop outside walls E/back/W (2026-12-16): `KIT=shopsidesdress` (ls_shopsides_dress.py, carwash_preview.py -- shopsides <shots>) + `Build/ShopSidesDress`; the mystery box spot stands against the back wall (x -10.5..-3.5). User 2026-12-16: car wash has no water tank and no sign.
- Laundromat + motel fronts (2026-12-16): `KIT=laundrydress` / `moteldress` (preview yard_preview.py -- <shots>) + `Build/LaundryDress`, `Build/MotelDress`. Big open places (pool, lots) get faces only: no backs, no tops.
- Ruined look (2026-12-16): `KIT=ruindress` rubble + `Build/Ruin.apply(Level1)` = darker paint on every part (clean colour kept in attribute `Clean`; `Ruin.restore` undoes the paint), wall grime and dried blood from the images we already have. ORDER after re-running any *Dress placer: `Ruin.apply`, then `MapShadows.apply` (the placers put clean, casting parts back).
- FPS (2026-12-16, ten spots, Stats counters): shadow draw calls 46,200 -> 14,400, shadow triangles 17.7M -> 5.8M, picture draw calls 9,900 -> 9,400 with two more rooms dressed. What cost most: shadows of things no eye can see cast (under a roof, flat on a wall, past the edge) -> `Build/MapShadows`; the menu campfire scene (3,600 parts) left in workspace during matches -> MenuScene unparents it (both maps gain); rooms drawn from across the map -> Client `World/MapCull` + `Config/LastStopRooms` (See = how far a room's inside stays drawn; raise it if an open door shows an empty room). Compare with workspace attribute `DevNoCull`. Walls are one-sided to rays from inside: include Structure.Colliders.
- Shadows follow the lights, both maps (2026-12-16): at ClockTime 5 the moon's light comes from below the horizon, so moon shadows show nothing but cost a full redraw each. Client `World/Shadows`: walls and roofs always cast (they keep the sky's light out of rooms); props, horde and players cast only while a lit light with Shadows reaches them (flashlight, a few lamps, boss and cutscene lights). Map 2 shadow draws 1,600-2,000 -> 450-725, 20 zombies 1,259 -> 358. Compare with `DevAllShadows`. Tried and dropped: one hidden mesh per room instead of the walls (simple or the same geometry merged): rooms got 6-16% darker or hazier.
- Picture draws, both maps (2026-12-16): the chalk gun boards (World/WallBuys) were up to 40-65% of a view, drawn through walls too: a UIStroke never batches. Plain frames do: 4 bars per outline, 175 draws a board -> ~6, same look. Never put many UIStrokes in a world SurfaceGui. Measured and NOT worth it: hiding Blackwell's unseen rooms (0-7%, the engine already skips them; doors have glass slits) and unparenting the closed menu (no frame time or memory back, 75-130 ms hitch).
- Comparing light before/after: freeze the lamps (Flicker), stop emitters, wait 8 s, then shoot A, B, A again: drifting mist alone moves the picture 5%.
- Culling distances (user 2026-12-16 "you deload it distance is too small"): a room's inside shows from 120 studs, also from inside other rooms; landmarks (the bunker's outside) are never culled, only what is wholly underground. Trim pieces that cross must differ in depth by .03+ (beam level with the piers flickered). Spray text has a fixed pixel size: resize its part AND SurfaceGui.PixelsPerStud together.
- Map 2 depth pass (2026-12-16): `maps/Blackwell/bw_dress.py` (rooms) + `bw_facade.py` (garden side), preview `bw_dress_preview.py`, export `bw_dress_export.py` KIT=A|B|C -> `Build/BlackwellDress.apply(Level1)` then `BlackwellShadows.apply(Level1)` (shadow draws about -70%). One Model `Structure.BlackwellDress` + colours (attribute `Clean`, `restore` undoes); underground and the Warden's floor untouched. A package import comes in turned: set `WorldPivot` to a MeshPart's CFrame and pivot to identity before `Remodel.assemble`. After adding furniture, test every free 2-stud spot near it for a path: a bed beside a desk had closed a corner off.
- **New props against the old map** (Map 2 round 2: a lamp stuck in a panel, cabinets in beds, pillars over wall writing): dump every prop, lamp and wall writing box from Studio and run `maps/Blackwell/bw_dress_clash.py` before upload. New pillars copy the ones above them exactly. Hero props get round parts (`bw_kit.ROUND = 2`), never six-sided; cloth goes back to one hue after the export's colour rounding. Then `bw_dress_zfight.py`: faces sharing one plane flicker (the bench board sat on the dado); fix those before upload too.
