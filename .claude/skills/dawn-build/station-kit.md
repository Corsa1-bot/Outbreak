# Recipe: a station shared by every map (gunsmith bench, power box, ...)

Rule R4.5: a station that exists on more than one map is ONE kit, built at server start at each map's hook.
Worked example: #577 gunsmith bench (tools/map/gunsmith_dump.luau, gunsmith_diff.luau, Build/GunsmithKit.luau,
Build/GunsmithBench.luau).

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
