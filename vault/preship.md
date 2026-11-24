# Pre-ship gate (catch it before Studio)

Why: Last Stop needed ~19 Play-review rounds (11 in map round 3, then full reviews 1-8). Almost every failure was a type a script could have found offline. Each round cost an upload, a rebuild and a long first-person walk.
Rule: a map build is uploaded only after this gate is clean. The Play reviewer then judges what scripts can't: looks, mood, feel, readability.

## 1. Offline gate (Python, on the layout + exported meshes, before upload)
Run on every prop/collider from the layout data (`place()` records + export manifest). Fail = fix all hits, re-run.
| Check | Rule | Last Stop rounds it would have saved |
|---|---|---|
| Contact | bottom of every floor item / foot / post / brace / wheel within 0.05 of the surface under it (slab, deck, stair, terrain grid H(x,z)); sample EVERY foot corner, not the centre | barricade feet over falling terrain, bushes, fence rails, braces on curb, barrier posts, spills |
| Wall flush | wall items (posters, flyers, signs, boards, mirrors) back face within 0.05 of the wall plane, facing out (normal · room centre > 0) | posters off-wall x3 rounds, flyers, posters facing the wall |
| Overlap | AABB/mesh overlap between props, and between a building's parts and a NEIGHBOUR building's volume (roof slab, fascia, eaves) | roof stub inside the garage, stock through shelf ends, car in a building |
| Boundary closure | rasterise every player-blocking edge (fence colliders, walls, borders) to a 0.5 grid; flood-fill from each zone's inside with a 2.2-wide agent; any reach to outside or to a locked zone = LEAK with its cell | fence slots/corners in 5 separate rounds, paid-door bypasses |
| Walkway | same grid, agent radius 1.8 (Brain): every doorway, stair, waypoint and buyable reachable from spawn; any corridor < 6 wide flagged with its position | sedan/lounger/counter/gondola/seat in walkways |
| Wedge spaces | grid cells reachable but < 2.5 tall headroom (under stairs, tables, props) = flag | wedging under stairs A/B |
| Stair/rail joins | stair top within 0.1 of its landing; rail ends within 0.3 of a post/wall; no landing gap | stair-A landing gap x3, rail gaps |
| Glass/hollow | every see-through name (Glass/Pane/Window) is its own prop with its own material; "hollow front" props have no solid face where glass should be | fridge glass, snack machine fused window x3 |
| Free-standing faces | doors, roll-ups, frames, roofs seen from both sides: double-sided or backed; slat strips overlap | roll-up seams, see-through roller doors |
| Night colour | palette check under the game Look: foliage hue green (not teal), ground/verge/road value ≥ the mid ramp, blood saturated red; render ONE night preview per zone with the Look exposure before export | foliage/verge/road/shoulder colour in 5 rounds |

## 2. Studio sweep (one script, Edit mode, seconds)
After the rebuild and BEFORE the walking review, run the committed sweep (`tools/review/sweep.luau`, Server context, read-only): float/sink raycasts, GetPartsInPart clips, wall-buy/door overlaps, rail gaps, window sockets, terrain poking through floors, PathfindingService routes spawn → every door/waypoint with the real agent. It prints every hit with name + position. Zero hits, then call the reviewer.

## 3. Fix by class, not by instance
When the reviewer (or the user) finds one case, fix the CLASS everywhere: re-run the matching gate check map-wide and fix every hit in the same pass. One poster off a wall means checking all wall items. Last Stop lost rounds re-finding the same class (fence slots 5x, posters 3x, stair gap 3x).

## 4. Rounds
- One fix batch per round: collect ALL findings, fix them all, run the gate, upload once (serially), rebuild once.
- Re-review only what changed: walk the zones a fix touched + every failed zone, with the sweep covering all zones. The full 7-zone walk runs only for the final PASS.
- Changes that can't affect geometry (colour, light, decals) can be checked with targeted captures, not a full walk.

## 5. How to run (tools on main)
- Offline gate, after the headless build and BEFORE export/upload:
  `blender -b maps/<Map>/<map>.blend --python maps/_gate/preship.py -- --config maps/<Map>/preship.json`
  ~6 s. It writes `maps/<Map>/preship/preship.md` and prints `PRESHIP_OK` / `PRESHIP_FAILED hits=N`.
  Each map's `preship.json` holds its regexes, buildings, bounds and allow-lists. Every allow entry carries a reason in `_notes`. Never widen a tolerance to get a pass.
  Add `--only contact,wall_flush` to run single checks.
  Debug env vars: `PRESHIP_DEBUG_COVER=<collider names>`, `PRESHIP_DEBUG_ROUTE=<anchor name>`, `PRESHIP_DEBUG=1` (prints the leak path).
- Studio sweep, after the Studio rebuild and BEFORE the walking review: paste `tools/review/sweep.luau` into one execute_luau call (Edit datamodel). It prints `HIT <check> <name> @ (x, y, z)` lines and a `SWEEP CLEAN|HITS` summary.
- Proof (2026-11-24): on the commit before #207 the gate flagged every class the reviewer later found one round at a time: barricade feet, off-wall posters/flyers/mirror, the roof stub, fence slots and invisible walls, wedges under both stairs, roll-up seams and the diner counter pinch. On main it is clean.
