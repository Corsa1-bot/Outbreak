# Recipe: the depth pass (a finished room gets wall detail, furniture and wear)

User 2026-12-15/16: Map 1 room by room, "full but spacious"; then the same for the inside of Map 2. Approved samples:
Last Stop's spawn shop and garage. Asset ids: assets/ids.md. Per-room notes and numbers: vault/map-building.md "Remodel kit".

| | Last Stop | Blackwell |
|---|---|---|
| Model (Blender, WORLD coordinates) | `maps/LastStop/ls_<room>_dress.py` | `maps/Blackwell/bw_dress.py`, `bw_dress2.py`, `bw_dress3.py`, `bw_dress4.py` (Sub-Level B), `bw_facade.py` (pieces: `bw_dress_kit.py`) |
| Preview | `<spawn / garage / forecourt / carwash / yard>_preview.py -- <shots>` | `bw_dress_preview.py -- <shots>` |
| Export | `remodel_export.py`, `KIT=<room>dress` | `bw_dress_export.py`, `KIT=A..F` |
| Place (Edit) | `Build/<Room>Dress` = a Spec for `Build/RoomDress` | `Build/BlackwellDress`; Sub-Level B: `Build/BlackwellSubB` |
| Then, always | `Ruin.apply`, `GrimePass.apply`, then `MapShadows.apply` | `GrimePass.apply`, then `BlackwellShadows.apply` |

## Steps
1. **List what is there first**, in Edit AND in Play: wall weapons, perks, fuses, sprays and the box only exist at runtime.
   Note doors, window landings, wall writing, lamps. These stay clear (a wall weapon: 4 studs of free wall and floor).
2. **Design in layers**: skirting, boards or tiles, rail, piers, cornice; one duct run; ONE theme wall per room; furniture
   against the walls (<= ~2 deep); the middle open. Few signs, no hanging canopy, no loose wires, at most 2 wall holes.
3. **Every end is held**: ducts and pipes end in a wall, box or machine with a collar. New pillars copy the ones above them.
   Round parts on hero props, never six-sided. Cloth in one tone.
4. **Model only what can be seen**: no backs against walls, no tops above eye level, no undersides.
5. **Preview renders, then the user's OK on one room** before the next rooms.
6. **Before upload**: pieces that cross differ in depth by .03+ (else they flicker). Blackwell has checks for this:
   `bw_dress_clash.py` (against a box dump from Studio) and `bw_dress_zfight.py`. Last Stop has none: check by eye.
7. **Place**: `Remodel.assemble(imported, require(Build.<Kit>), "<Kit>")`, then `<Room>Dress.apply(workspace.Map.Level1)`.
   A package can come in turned: set `WorldPivot` to a MeshPart's CFrame and pivot to identity first. apply() replaces only
   its own Model, so hand edits stay. Then the last table row, in that order: the placers put clean, casting parts back.
8. **Colliders**: anything under ~1.2 high is stepped over, so its box is the real height with no cap. Never read CanCollide
   off the prop you replace (a second run reads your own looks-only mesh).
9. **One Play check**: zombies reach every free spot beside the new furniture (path radius 1.8), bought doors, window entry.

## Grime that reads (Sub-Level B, user 2026-12-17: "remember the GRIME ... darker colours and textures baked"; then "great, implement it across the whole map ... dont do too much")
- The stain images are soft: ONE layer vanishes on a dark wall. Lay the same card twice (second at .25), wide floor dirt three
  times, tint near black. On dark concrete every other damp run is pale lime instead.
- Floor = joints (poured bays), a few bays in another tone, then wide soft dirt (11-17 studs) under small scuffs and oil.
- `Build/GrimePass` = the restrained version for every indoor room of both maps, no props, no lights: dirt swept to each wall foot,
  a knee-high band climbing the wall, a few trodden patches, a faint second layer on the stains already there.
  Tune it live in Play (change the decals on the client), then write the numbers back. On pale tile floor dirt is mid brown at .5, not black.
- Dirt is never a flat shape baked into a mesh: hard edges read as a sheet of paper. `bw_floor_strip.py` took 160 out of the shells
  (edit the old upload pack, refuse a mesh whose size or triangle count differs, swap with `BlackwellFloors`). A scrap nobody can explain: hide the room-wide meshes one by one in Play until it goes.
- The Blackwell place streams: client code that lists map parts once at the start finds almost none. Follow `ChildAdded` (`World/MapCull.followCards`).
- A card must stand in front of the wall's panelling and boards (.19 on both maps) and over the floor's overlays (.08); pickups go on top of it.
- Too faint or buried? Paint the cards pink, opacity 0, capture, put them back: missing = buried. Keep-clear needs run-time pieces
  too (wall-buy boards come from Config/WallBuys*, not the place). Where furniture covers the walls (Last Stop), the floor carries it.
  `GrimePass.remove` takes it out; areas = a pilot room.
- Floor dirt = `LookStains.FLOORS` (ragged islands). The round mould / soot images read as "circle stains" on a plain floor.
- Find floors by height, not by normal: rays meet the bevels of tiled floors at any angle.
- Cards on a sloped or stepped face are buried if placed by its formula: `seat()` in `bw_dress_export.py` casts five rays at the
  real mesh. Check by tinting every card pink in Play once: what does not show is buried.
- A 4-stud painted-metal tile repeats as a grid on one big disc (the vault door): LK_Steel there.
- A lamp must reach its floor: range > hang height, else add a SpotLight pointing down (`SubbPool`, no shadow, Look.LIGHTS entry).
- Judge brightness in Play only (Edit has no grade), with Power on for 8 s before anything that saves lamp levels.
- Frame times: 66.7 ms flat = Studio throttled because its window is not in front. Measure an empty sky first; if that is 66 too, the number is void.

Look: Last Stop is ruined (`Build/Ruin`: darker paint, grime, dried blood, rubble; `Ruin.restore` undoes the paint).
Blackwell is only gently aged. The clean colour sits in attribute `Clean` on both.
