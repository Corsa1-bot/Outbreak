# Recipe: a station shared by every map (gunsmith bench, power box, ...)

Rule R4.5: a station that exists on more than one map is ONE kit, built at server start at each map's hook.
Worked examples: #577 gunsmith bench (tools/map/gunsmith_dump.luau, gunsmith_diff.luau, Build/GunsmithKit.luau,
Build/GunsmithBench.luau: Parts); the power box (tools/map/power_dump.luau, power_diff.luau, Build/PowerKit.luau,
Build/PowerBox.luau: MeshParts + a moving lever + a gated prompt).

## Steps
1. Source of truth = the best existing model, in ONE place (the gunsmith: Last Stop's bench). Edit it there only.
2. Dump: an Edit-mode tool (`tools/map/<station>_dump.luau`) walks the model and prints a Luau table of every part
   (class, size, offset from the model's anchor, colour, material, transparency, mesh ids, tags, attrs) -> commit it
   as `src/server/Build/<Station>Kit.luau`. Store turns as quaternion rotation vectors (euler loses 0.03 deg at a 90 yaw,
   CFrame:ToAxisAngle flips at 180).
3. Place: `src/server/Build/<Station>.luau` builds the kit at server start at each map's hook: anchor = back-centre on
   the floor (or the wall point for wall stations), LookVector = the front, into the room players arrive from.
   Replace the map's old placeholder (a ghost prompt part, a Blender stand-in) instead of stacking on it.
4. Mount: back flush on the VISIBLE wall face (ray it, not the collider; R2.3), floor contact by down-ray; cut the
   dado + skirting behind it (bw_plan.FIXTURE_CUTS on Blackwell).
5. Gameplay: keep the same prompt, attrs and client effects as the source map, so the station behaves identically.
   Map-specific gates (fuses before power) are a lock state on the same prompt ("NEEDS POWER" text), not a new model.
6. Prove identity: the diff tool (`tools/map/<station>_diff.luau`) compares the built station on each map with the
   kit: max offset 0.0006, same instance count. Record the count in review/map.md F12.
7. Play both maps: same look (captures from the room entrance + close), same interaction, same sounds/effects.

## What the power box added
- MeshPart kits: store the mesh id + fidelities; the placer re-makes every mesh with AssetService:CreateMeshPartAsync
  (all at once, ~1 s for 16), builds unparented, and swaps the old models out only when every mesh came back (a failed
  fetch keeps the place's copy). Call it from the service's start() in a task.spawn + pcall: never block boot.
- Rebuild the SOURCE map from the kit too (refresh finds the station by name, keeps each model's parent, finds a moving
  part by its pivot, e.g. the lever by its hinge). Behaviour code must find parts by name (PowerLever, PowerSwitch),
  never by a path or a cached instance from before the swap.
- Moving parts: dump the model pivot (the hinge) as its own row; the server swings round it, client FX fire at it.
- Wall-mounted station: the frame = the source model's pivot if it already sits on the wall face at floor height.
  On the target wall, read the visible face with tools/map/wall_face.luau (EditableMesh triangles; Raycast misses the
  CanQuery-off shells) and put the hook there (Blackwell: bw_zones SPOTS `onw(room, wall, along, 0, <paint d>)` ->
  anchors.json -> `python maps/Blackwell/hooks_lua.py`). Before cutting trim, test the kit's own triangles/vertices in the
  skirting + rail band (y, depth from the wall): the power box's legs stand 1 stud off the wall, so no FIXTURE_CUT.
- Signs pointing at the station move with it, to the source map's relative spot (the POWER graffiti: kit x .3, y 9.1).
- Lock state on the same prompt: the Label says what is missing ("NEEDS FUSES 1/3"), ObjectText the reason
  ("GENERATOR OFF", ActionPrompt's info line). Set ObjectText before the Label (the Label change redraws). The refusal
  itself stays in Unlocks.gate; when unlocked, restore the source map's exact Label and an empty ObjectText.
- Prompt part: dump it too (Buyables.<name> CFrame + size + MaxActivationDistance) and build it from PowerBox.spot().
