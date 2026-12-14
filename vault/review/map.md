# Review checklist: map + world (A-D, F9). Sweeps: tools/review/sweep.luau, preship.md

A. Placement
- A1 Nothing floats, nothing sunk: floor items rest ON the floor, lying on a side at believable angles, near where they fell (a shelf, a counter), not scattered randomly. Map 2 pickups (A11): tools/review/item_overlap.luau over 6 DevItem "spawn" layouts + 20 "lootat" drops by furniture reads overlapping 0, float 0; tops <= 4.3 over their floor, none on a bed or in a shut zone.
- A2 Nothing clips through walls/floors/ceilings; no part of one prop through another (car in a building, plank through a wall, hood through a booth).
- A3 Wall items flush on the wall (posters, wall-buys, signs, panels), never in a doorway or over a frame. Wall trim (dado rail, skirting) is cut behind wall-hugging props; measure against the visible wall mesh, not the collider (Blackwell rail ran 0.21 through the gunsmith pegboard while the collider read flush).
- A4 Cars, wrecks, barriers grounded: wheels on the ground, no sinking.
- A5 Window frames fitted: centred on the opening, sill level, planks inside.
- A6 Assembly (user 2026-12-12): every sub-piece touches what holds it, gap <= 0.05: bench/chair arms reach the back post, book tops sit on the books, balls on their bowl, lamp heads on arms; back panels straight (dawn-build R2.1-2.2). Gate: preship 'assembly' (floating groups per prop).
- A7 Wall/ceiling fixtures (bulkheads, boxes, signs): back flush on the VISIBLE wall face, facing out along the wall normal; ceiling fixtures reach the ceiling (R2.3).
- A8 Structure lines up: every pillar/post centred under the beam or gallery edge it carries (within 0.1), foot on the floor, nothing poking past (TheatreGallery_iron, all iron pillars; R2.4). Gate: bw_check COLUMN.
B. Structure
- B1 Rails/fences continuous: no gaps, posts on the floor/stairs, never cutting off a walkway or landing.
- B1b Stairs connect: walk every flight foot -> landing -> top; nothing across an entry/exit, no step > 1.4, no wedge gap under a flight.
- B1c Crowd turns: at every 180-degree stair turn run 8+ chasing zombies through it; none stands still 4 s+ on the landing (2026-12-11 Blackwell jam).
- B1d Stair chase: player on every upper floor/walkway, 10 chasers from reachable ground: all up, none under it, none still 4 s+; also 2 started mid-flight (they snap to the floor below).
- B1e Perches + boss width: invisible collider tops and blocked perches sit 10+ above the highest nearby standable surface, rail and balustrade tops included (a wall-side jump is ~6.2, plus 1.8 for an edge catch), or meet the slab above, and never rise through a floor or stand as a step beside one (feet test on every cap top), verified with tools/review/perch_jump.luau (real Space jumps), never ChangeState or a flood fill; colliders follow the drawn wall's shape (octagon, not cylinder). Tall thin prop parts over a counter/table go collision none; if a collision-none split overhangs walkable floor, block the space under it with a player-only collider up past the part's top; player-only colliders don't stop limbs: check every body part's corners against the render shape while walking and jumping (walk swing reaches ~2.2 from the root), standing alone isn't proof; every raised walkway leaves 4.6 clear for the boss (size from ServerStorage.ZombieRigs.Boss, rays in BossRoot) beside benches/props.
- B1g No phantom collision: no prop MeshPart under 0.01 thick with Hull/Precise collision left colliding or queryable (sweep 'thin' = 0); probe invisible ledges with real jumps.
- B1f Wall-backed kit fixtures (gunsmith bench): dado rail + skirting cut behind them (bw_plan.FIXTURE_CUTS), back flush on the VISIBLE wall face (ray it), not the collider.
- B2 Every opened door leads into a walkable room; floor under every door; no grass/terrain showing through floors.
- B3 No doorway or route blocked by a seat, table, prop or collider (7+ wide clear).
- B4 No single-sided / see-through meshes (roller doors, roofs), no z-fighting: z-fight gate (preship) = 0, plus close (4-6 studs) and far (40 studs) captures of seats, glass and roofs. Map parts inside a runtime station kit's footprint stay 0.03+ off its faces, checked against the BUILT kit (2026-12-13: Vault Cell plate vs plinth grate).
- B4b No inside-out parts (preview with backface culling on); no lobed dark wall stains (read as bats); no wall/pier of a neighbour inside a window opening, no notch where bands meet at an outer corner, no wall end poking into a room (cast the capture's pixel ray in Blender to name the mesh).
- B5 Buyables fully block until bought (no walking through, no jumping over); visible door that opens.
- B6 Climb-over: from every standable top near a zone/map edge (fences 7, skirt walls, dryers, jersey barriers, drums) a jump (JumpHeight 4, Ground Slam ~6) can't clear the next barrier: invisible cover to y 24 over seals and fence ends, no gap >= 1 stud. Run the climb scan, teleport-test the worst spots in Play.
- B7 Undersides closed (user 2026-12-12, Colonnade30 + Gazebo): from under every roof, colonnade, gazebo, gallery and stair, capture UP 30-60 deg: no gaps, no sky or light through, beam ends and soffits filled (R3.1). Gate: preship 'undersides' (CFG.shelters).
- B8 Doors fill their frames: leaf gap <= 0.1 at sides and top, closed AND open (R3.3).
C. Detail
- C1 Real-object meshes for small things (products, spills, posters, flyers): no bare boxes/cylinders, no stacked primitive "AI" displays.
- C2 Glass is visible: tint + reflection, cracks on many panes, some smashed with jagged edges, shards on the floor below. Fridges included.
- C3 Hero props read at a glance (compressor, fuse box, concession hut); the fuel pumps are the bar. Pickups and props beside key stations too, at 3-6 studs in the dark: a Claude Design kit or layered Parts, never a stand-in (2026-12-13: Blackwell fuse, day tank).
- C6 Machines: what sits behind see-through parts shows (coolant, particles; no Glass material over them); steel reads as steel, not cream, under the room lights.
- C7 Landmark dressing is believable hardware: no Neon shapes beyond a bulb / beacon / lit sign tube, no glowing floor decals, asymmetry somewhere, and the sign reads uncut from the room entrance.
- C8 Wayfinding graffiti: few marks, each where the eye already goes (eye height by the door, over the station, floor arrows); none squeezed under a ceiling or on a wall-buy outline; in the map graffiti font.
- C9 Repeated props at hero quality (lamp posts, benches, sink taps, shelves, bulkheads): close-up passes rules R1.3-1.4 (layered silhouette, joints, 3+ materials, real tap/spout shapes).
- C10 Alive + believable: features that run in life run in game (fountain water VFX + loop SFX); a closed way is visibly closed (wrecked stair, chained hatch, lift cage), a locked way reads as its object at 15 studs, no blank panel > ~10 studs (R4.1-4.3). A rubble heap is a slope/fan from where it fell, no lump stack taller than its footprint, timbers lie on it (not stakes).
- C4 Rooms not overcrowded: one story per corner, clear floor round the player path; no filler that doesn't belong (random kiosks, extra displays, stray tables).
- C5 Apocalypse feel everywhere: smears, graffiti, damaged cars (doors open, smashed glass, smoke/fire on some, a few headlights on), flickering lights even after power, debris, police tape. (No red streaks that read as blood.)
D. World
- D1 Outside the playable area is never flat empty land: tree line with depth (layers, undergrowth, fog), roadside dressing, wrecks, fences, terrain shape, distant lights.
- D2 Lighting: dark mood but readable, never pure black areas; no glare-white neon.
- D3 Zombie origins make sense: plank windows / forest edge / fences, never an open gap a player can walk out of.
- F9 Invisible colliders: list every CanCollide part with Transparency >= 0.9 in the walked zone (Structure.Colliders, PlayerWalls) and match each to a visible wall/fence; one with nothing visible behind it is a bug. F10 Collider ends: every collider's world AABB stays inside the space it bounds (no shaft wall / ceiling poking into the next room); walk the foot and head of every stair and doorway.
- F11 Interactive props face the way players arrive (front, screen, prompt toward the entrance).
- F13 A new station or objective prop reads as its own thing, never a second bench / table beside an existing station (2026-12-13: the Key Jig bench read as a 2nd gunsmith); an objective that is only collecting gets no station (HUD checklist), and a removed station leaves no bare marks, floating fixtures or empty wall where it stood.
- F12 Shared stations (gunsmith bench, box, Vault Cell) are the SAME model on every map: Play both maps, compare (gunsmith: Model "Gunsmith" has attr KitRebuilt, 657 instances + its prompt), back on the wall, front into the room. Power box: Models "PowerBox" (8 MeshParts, attr KitRebuilt) + "PowerLever" (8), tools/map/power_diff.luau 0 diffs, maxCorner <= 0.0006, Buyables.PowerSwitch at PowerBox.spot (reach 7); tools/map/wall_face.luau offset 0.000 behind it above the skirting band (Last Stop reads 0.08 at y 0.3: its skirting, the legs stand clear).
- E1 Wall-buy outlines don't clip into walls, frames or props; readable from the zone entry; eye height.

## Scripted sweeps (Server, read-only) - run BEFORE any walk
- loose items (Spill*, Prop parts < 3 studs, posters, flyers, bins, chairs): raycast down from the bottom face; gap > 0.05 = FLOAT, sunk > 0.15 = SUNK. Wall items: gap to wall > 0.05 = OFF-WALL.
- GetPartsInPart of every prop against wall/floor/ceiling parts = CLIP.
- wall-buy boards: distance + overlap vs wall, door frames, other props (board or outline in a doorway = FAIL).
- rails/fences: gaps > 0.5 between runs, posts not touching the floor/stair, rails cutting a walkway.
- window sockets: frame centred on the opening, bottom on the sill, planks inside the frame.
- invisible colliders (F9), climb scan (B6).
- spawns: Level1.PlayerSpawn faces INTO the play space (first-Play camera looks at the hall, not a wall or the way out; 2026-12-14); every point in Level1.Spawns has its floor 3 under it (down-ray) in its own zone, and a way out to the zone's doors (`Via` when that crosses another zone); a crowd_test `own = true` wave gives 0 watchdog relocations; a path scan (window insides + grid pairs, waypoints probed with GetPartsInPart) finds no waypoint inside a prop body.
- Map 2 numbers: export EXPORT_OK + COLLIDER_GAPS 0 + ROUTES_NARROW 0 (maps/Blackwell/export.sh) before any capture; part colours match the palette (no pink/lavender plaster).

## Walk (for what scripts can't judge)
Walk with Humanoid:MoveTo between waypoints (every doorway, stair, aisle, alley; not reached in 6 s = BLOCKED). At each stop (~12 studs, room centres, buyables, power): eye height, 4 yaws + down 35 + up 30; camera pinned with BindToRenderStep, RequestStreamAroundAsync first.
- Thresholds: no kerb or lip over 0.3 across any doorway, inside or out (walk the threshold line, measure the step).
- Boundary walls: every wall end meets a facade or another wall (sweep a 1.5-wide box along the joint); a fix that moves a wall end re-sweeps it.
- Layout read (user 2026-12-10): no two adjacent rooms of the same size + dressing; the garden / basement entrances are visible from the spawn hall or its corridor; every buyable opening holds the door/debris kit (no free-floating rubble), framed so it reads as a door from 20 studs.
- Rest + duplicates (user 2026-12-11): no prop balanced on an edge/corner (support polygon round its centre); no two coincident copies of a mesh or doubled hook dressing (planks over BuildBlackwell planks, overlapping hedge runs); repeated room furniture sits by one rule; no lamp/post in front of a seat; no bare slot under windows; no stub pipes; doors >= 6x8.5, routes >= 7x9; the key machine has a readable path from spawn.
- Read at play distance (review r2): doors hinge on the jamb edge; barricades read as their object from 12-15 studs (contrast, silhouette); heaps have no flat plane at eye height; lamp-to-bench OBB gap >= .5; no furniture box in a radiator.
- Roofs from the air (user 2026-12-11): 4 aerial corner shots + a close-up of every roof join: no two slopes crossing, no V trough between hip ends, no ridge poking through another roof, no eave lying on another roof.
- A9 Hand edits kept: no full build ran without first diffing the newest place version for the user's edits (tools/map/user_edits_diff.py -> BlackwellUserEdits).
- D1 Look pass (look.md): only LookLibrary variants; no duplicate image assets; texture memory measured and <= 20 MB/place (quality 1 too); no big surface gone black at night (metalness); no wallpaper on ceilings; textures tile without visible seams/stretch at eye height; no recognisable mark repeating across a wall (big surfaces = calm set); modelled depth still reads (frame vs inset, trim vs wall); stains varied in type/size/tint, placed where they form, no same stain twice within ~12 studs, never baked in a tiled map; stations untouched.
- Reach: every door, station and secret is reachable: clear walking width >= 2.5 between collider faces along the route (measured by raycasts, not eyeballed); desks/props must not seal off a room's end. A11: no rail/fence/low wall rings a station; walk-in from 10 studs on every open side without jumping (step <= 1 stud); its front faces the open side, not a wall.
- A10 Collision + ways in (2026-12-13): sweep `boxfill` clean (no colliding Box-fidelity mesh whose box is mostly empty: merged columns, arches, drawer banks); entry_map shows no '#' block in an open room; 2-4 zombie ways in per open zone, spread, none within 8 of a station / wall buy / buyable / the player spawn (BlackwellPathing prints `near: -`). Every gated zone has a path from its Via zone once open (PathfindingService r1.8 h7, e.g. morgue -> Sub-Level B) and NoPath while shut.
