# Last Stop bunker handoff (from session "bunker-581ef9", 2026-12-11)

## Built (PR #527; later changes: #532 klaxon + re-read radio, #534/#535 Vault Cell replaced the PaP placeholder)
- src/shared/Config/Bunker.luau: DoorHealth 5600/player, MaxHitShare .08, SplashEdge .4, NearRadius 35, SirenGap {16,24}, BarRange 80.
- src/server/Services/Shootables.luau: generic shootable Model (tag "Shootable", attrs Health/MaxHealth/Armed/MaxHit); of/damage/splash/onBroken.
- src/server/Services/Bunker.luau: arms the door with Power, radio Power/Near via remote "Bunker", breach -> BunkerBreachAt, Unlocks.openZone(8), Zombies.rush.
- Combat (shootableHit, levelUp), Blast (splash), Zombies.rush + Rounds.Rush, Unlocks.openZone, Match reset, client Melee shootable hits.
- src/client/World/Bunker.luau: beacon rotors, siren cycle (quiet after the breach), door health bar, hit sparks, breach VFX + leaves, late-join pose.
- src/client/UI/RoundIntro.luau: generic radio box, RoundIntro.radio(line). Look TINT/EXPOSURE[8].
- src/server/Build/BunkerBuild.luau (+ BunkerKit.luau, generated): door, colliders, SoffitStep, lamps, sign SurfaceGui, fence notch + tips, feet terrain, carve, zone 8, pap() spot marker (Vault Cell builds there). Runs at the end of Remodel.apply.
- maps/LastStop/ls_bunker.py (kit), bunker_preview.py (Blender renders), REVIEW.md (last playtest-reviewer PASS).

## User decisions + taste
- "needs to stick out", "create good depth"; fence notched round it; doors ~8x8 rusty sage green (lead review).
- Siren "in a cycle but not annoying/constant"; 12-06: slow moan too "mellow", wanted "more hazardous" -> klaxon.
- Radio calls first cut sounded "wayyy too AI" -> re-read (#532).
- No blood-red streaks or patches (moderation history): rust is dull olive-brown, never Wood material (grain reads as stakes).
- Paint peels at edges + base, never random spots; keep vertical rust streaks from the pipe brackets + hinges only.
- "dont create the pack a punch actual model yet" -> placeholder; now the Vault Cell (separate sessions/skills).
- Room interior: user to send a reference. 2 zombie windows + dressing still not built.

## How to work on it
- Skills: dawn-build feature.md (whole flow), dawn-studio-test, dawn-vaultcell-test, dawn-voice-lines, dawn-sound-pick.
- Kit: from maps/LastStop: KIT=bunker OUT_DIR=<approved upload dir> blender -b --factory-startup --python remodel_export.py -> GLB + Build/BunkerKit.luau.
- Upload: open_cloud POST /assets/v1/assets Model, group 64639297; current kit asset 74349530048533 (v6), ids in assets/ids.md.
- Edit apply: clone Build folder into ServerStorage, LoadAsset(id), Remodel.assemble(imported, require(Build.BunkerKit), "BunkerKit"), set BunkerKit.BunkerRocks CollisionFidelity=PreciseConvexDecomposition from the command bar, BunkerBuild.apply(workspace.Map.Level1), save.
- Dev: workspace DevBunker = power | near | damage:N | breach | reset; player DevGod; DevShot must start at the head.
- Previews: blender -b --factory-startup --python bunker_preview.py -- front|front3q|open|shaft|room|up|roomback (PV=nomound).
- Frame: HEAD = CFrame(181,0,78)*Angles(0,pi/2,0); prop +Z -> world +X (shaft east), prop +X -> world -Z; room centre ~(227.3,-16,78).

## Open follow-ups / known issues
- Room: 2 zombie windows (mesh needs openings + BuildLevel2.window contract) + bunker interior dressing, waiting on the user's reference.
- South wing foot dips -0.41 by the apron edge (178.1,89.3); reviewer left it, doesn't read as a hole.
- Not checked: 2+ players, phone, sounds by ear after #532.

## Gotchas
- BuildLevel2.build() rebuilds Level1 and deletes hand-placed items: additions only via Remodel.apply / hooks.
- Requiring a cloned module with Parent nil fails: clone the whole Build folder into ServerStorage.
- Modules can't set CollisionFidelity (the write silently doesn't stick); set it on the template, clones keep it.
- Terrain: the mesher lags FillBlock (task.wait ~3 before raycasts). A full -4..0 cell bulges ~1 above y 0; fill -4..-1.5 for flush.
- Underground room: carve air to y 0, or smoothing pulls terrain into the ceiling. Heightfield mound faces must not cross the doorway.
- A square-cut slope collider leaves a wedge open at the top of the stairs: step boxes under the soffit.
- Python on Windows writes CRLF: open(..., newline='\n') when editing repo files.
