# The user's rules (always apply)

## Working style
- Lean replies: only what matters. No dumps.
- One step at a time; feedback comes as numbered lists → do ONE item, report, wait for the go-ahead (unless the user grants autonomy for that session).
- Re-read the user's original wording before each item; follow their stated pipeline literally.
- Offer A/B options for looks; build the one picked.
- The user does publishing, uploads to the store, creating products/passes. Ask before anything irreversible.
- Quality bar: "low effort" or "looks AI" = rejected. Fix exactly the named problem.

## Code
- Short, simple, readable, written like a human dev. No over-engineering, no frameworks, no useless comments (a comment only when the why isn't obvious).
- One job per script. Separate scripts, separate folders.
- Match the surrounding style. Extend existing scripts instead of adding parallel systems.
- Server authority for everything that matters (see systems.md).
- Low lag: nothing unnecessary per frame; cull/throttle effects.

## Build
- UI = frames + our kit art (ui.md). All UI ideas/refs get logged in ui.md "Outbreak UI ideas log".
- Map + props: Blender skill `roblox-map-builder` (map-building.md) + style rules in building.md; no Claude Design for maps. Characters/weapons: models-vfx.md. One consistent style.
- VFX layered, realistic, continuous (models-vfx.md).
- Everything cleanly named and foldered, in Studio and on disk.
- Scripts live in `src/` (Rojo). Map/models/UI instances live in the Team Create place.

## Folders
- `src/server/Services/<Name>.luau` (one per system) + `Main.server.luau` boots them.
- `src/client/<Area>/` (UI, Combat, Camera, FX...) + `Main.client.luau`.
- `src/shared/Config/<Name>.luau` (tables only), `src/shared/Modules/` (shared logic).
- Studio: Workspace.Map/<Zone>, ServerStorage.Imports/<Pack>, ServerStorage._<Name>Build, ReplicatedStorage.FXAssets, StarterGui.HUD / StarterGui.Menus.
- Disk: `assets/ui`, `assets/icons`, `assets/design/<Pack>`, `assets/refs`, `tools/`.
