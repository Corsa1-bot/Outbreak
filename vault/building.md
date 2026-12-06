# Building (map + props)

Agents: `roblox-builder` builds, `build-reviewer` passes/fails each area. Claude Design is NOT used for map detail (too much usage, weak detail).

## Style: simplistic, hand-made
- Simple ≠ blocky. A prop reads from its 3-5 defining real-world shapes (pump: plinth, body with chamfered top, display window, nozzle holster + hose, price panel). Get those right, skip the rest.
- Every box gets an edge story: trim/cap strip, chamfer (wedge), inset panel, kick plate or plinth. 0.2-0.4 stud trims, not 1-stud slabs.
- Real proportions vs a 5-stud player: door 7-8 tall, counter 3.5, shelf 6, pump 6-7, booth back 4.5, ceiling 12-14.
- Flat colours, SmoothPlastic/Plastic; Metal/Concrete/Wood only where real. Desaturated base, red accent = buyables/branding only.
- Source order (2026-11-22): new maps + environment props are built with the Blender skill `roblox-map-builder` (map-building.md). Small fixes to existing maps: hand parts; Creator Store models only cleaned + scanned.

## "Looks AI" tells (avoid)
- Stacked cubes of one size; everything axis-aligned with no bevels; perfect symmetry everywhere.
- Random noise clutter, the same prop copy-pasted in rows at identical rotation.
- Saturated rainbow colours, glowing Neon everywhere, text that's gibberish.
- Floating props, props clipping into walls, z-fighting stripes.
- Scale drift (a giant can next to a tiny shelf).

## Checklist (build-reviewer)
1. Scale vs player (5 studs) matches real proportions.
2. Silhouette reads at 40 studs and from eye height.
3. Matches its reference's defining shapes.
4. Nothing floating (>0.05) or z-fighting; nothing clipping walls.
5. Palette/material consistent with the zone.
6. Budget: ≤40 parts or ≤3k tris per prop, small bits CastShadow off, all Anchored, decor CanCollide off unless walked into.
7. No scripts/sounds inside imported props.
8. Gameplay intact: tags (`Barricade`, `PowerLight`, `EmergencyLight`, `PowerNeon`, `Flicker`, `Hum`, `FogPatch`), prompts, attrs (`Zone`, `Open`, `Kind`, `Cost`, `Label`), windows/doors/spawns unmoved, zombie paths clear.
9. No "looks AI" tells.

## Log
- 2026-11-21 — Map 1 detail pass via edit-time builders `tools/map/{forecourt,shop,diner,garage,trims}.luau` (pasted into execute_luau; backup of the old Props/Structure in `ServerStorage._MapBackup_20261121`). Re-running `Build/PlaceProps` would wipe them: don't on Level1.
- Creator Store: gas-station packs are textured single-mesh props (recolouring flattens their detail) and cars are drivable rigs full of scripts + real brands → hand parts won for pumps and the car. Keep searching the store for small clutter only.
- Tricks that read as "hand-made": SurfaceGui text (LightInfluence 0) instead of block letters; one story detail per landmark (primer-grey hood); themed product rows (bags/cans/boxes/bottles, 2-4 identical facings) instead of random cubes; wainscot + rail + skirting on every interior wall; chamfered tops via WedgeParts.
- Glass material renders pale cream at test quality → dark SmoothPlastic + Reflectance 0.12 for windows. Light colours (cream, white ceilings) blow out under the tubes/sodium: keep big surfaces ≤ ~170 value.
- Budget: simple props ≤40 parts; stocked shelves up to ~180. Level1 props 989 → 1812 parts.
- 2026-11-21 — Rework slice 1 (world): `tools/map/world.luau` → `Structure.World` (Highway/Guardrail/Poles/Forest/Skyline/Wrecks/RoadLamps) + Terrain ground/hills (top y -0.4, under the map's own ground parts). Trees = Creator Store "Low-Poly Pine Trees" (Cliosow, id 8559395722) cleaned into `ServerStorage._TreeKit` (texture stripped, flat green, Performance fidelity, no collide/query); ~940 trees. Duplicate pack 121575291347417 had injected scripts (DialogSound/ScreenBuilder) → never use it.
- execute_luau can't fetch local files (HTTP allowlist blocks 127.0.0.1) → builders must be pasted; keep each call < ~25 KB and split stages.
- 2026-11-21 — Rework slice 2 (shells): `tools/map/shells.luau` → `Structure.Shells.{Shop,Garage,Diner}` (all no-collide/no-query). Facade bands are laid by raycasting the zone's own `Wall*` parts from outside, so openings are skipped for free. Biggest single win: cutting REAL storefront windows (split wall + collidable translucent `WindowGlass`) so the lit interior shows from the forecourt; dark overlay "glass" on a solid wall reads dead.
- Shared helper modules work: store a builder's helpers as a ModuleScript in ServerStorage once, then `require(module:Clone())` per call (Clone so require isn't cached).
- 2026-11-21 — Rework slice 3 (story): `tools/map/story.luau` → `Props.Dressing.Rework.{Shop,Garage,Diner,Storeroom,Exterior}` + fridge contents, chain-link fences (Outskirts `Fence*` = Transparency 1 + Texture, top rail/bottom wire in `Shells.Fences`). Story beats: evac/missing flyers, scratch cards grabbed off the counter, fallen stock, missing ceiling tile, "HELP US"/"NO WAY OUT"/"EVAC →" spray (Font PermanentMarker), tipped stool + dropped tray, police tape + flares by the cruiser.
- Terrain bleeds UP to the next 4-stud grid line: a FillBlock with top y -0.4 rendered at y 0.016, through every floor part (shop floor showed grass, forecourt looked like dirt). Fix: WriteVoxels Air for y -4..4 under the map + highway; keep terrain ≥ 4 studs below any floor part.
- Decal asset id ≠ image id: `InsertService:LoadAsset(decalId)` → Decal.Texture gives the real image id (chain link 168093288 → 168093286). Guessing id-1 loaded someone's face.
- 2026-11-23 — Store shelves read real when every product is its real shape (bottle shoulder/neck/cap, can rim + tab, pillowed bag with crimps, box with a printed face, jug with handle, wrapped bar, lidded cup) with a printed label from one shared atlas, 2-4 facings per group with a small random offset/turn; glass = tinted SmoothPlastic (transparency ~0.6, reflectance ~0.2) + crack overlays + shards on the floor below, never the Glass material (renders cream).
- 2026-12-04 gunsmith bench (`tools/map/gunsmith_bench.luau`): Model Gunsmith in LastStop.Garage on the west wall, x -61.48..-58.8, z -10..-4.4, worktop y 3.5, red Fabric mat x -61.05..-58.95 z -9.3..-5.1 (MatCenter / PromptSpot invisible markers). Workbench_s2 parked in ServerStorage.PreRemodel; Window_2_1 landing kept clear. Place saved v803.
