# Recipe: FPS on the maps (saving frames must not cost looks: user 2026-12-16)

Numbers, and what was measured: vault/map-building.md ("FPS", "Shadows follow the lights", "Picture draws").

## What is in place (keep it working when you add things)
| Cost | Fix | When you add a prop |
|---|---|---|
| Shadows nobody sees (were ~80% of Last Stop's draws) | `Build/MapShadows`, `Build/BlackwellShadows`: which parts MAY cast | run that map's `apply(workspace.Map.Level1)` in Edit, last |
| Shadows with no light on them, both maps | client `World/Shadows`: props, horde and players cast only while a lit shadow lamp reaches them; walls and roofs always | nothing |
| Rooms drawn from across the map (Last Stop) | client `World/MapCull` + `Config/LastStopRooms` (See = 120 studs, also room to room) | a new room needs a row (Box, See, Dress) |
| Chalk gun boards (175 draws each, now ~6) | plain Frames in `World/WallBuys` | no UIStrokes in a world SurfaceGui: they never batch |
| The menu's campfire scene in matches | MenuScene takes it out of workspace | nothing |

## Rules
- Landmarks are never culled, and nothing may pop in view (user: "you deload it distance is too small").
- Small flat trim never casts. Backs and tops nobody sees are not modelled.
- Never swap the walls for one hidden shadow mesh: rooms came out 6-16% darker.
- Measured, not worth it: hiding Blackwell's unseen rooms (0-7%), unparenting the closed menu (75-130 ms hitch).
- Map 3 (2026-12-18): the engine already drops rooms behind walls; a view's cost is what it SEES (racks through the core's
  glass: 107k). Cut a repeated prop's triangles in the MODEL (Rack 2524 -> 568): RenderFidelity Performance made the
  racks cost MORE (166k -> 209k in view). Lab cull = MapCull's distance rule + Config/LabRooms (zone Sees + See).

## Measure
- Same camera spots before and after, Stats draw calls and triangles, shadow and picture apart. An unfocused Studio caps
  itself at 15 FPS, so its frame rate proves nothing.
- Compare looks with workspace attributes `DevNoCull` (Last Stop, Lab) and `DevAllShadows` (both maps).
- Map 3: `tools/review/lab_tris.luau` (Client, Play, joined) prints tris/draws at the 7 main spots; per-module cost =
  EditableMesh face count x placements (Edit); hide one group (LocalTransparencyModifier) and re-read to find a view's cost.
- Before/after light: freeze the lamps, stop emitters, wait 8 s, shoot A, B, A. Drifting mist alone moves a picture 5%.
