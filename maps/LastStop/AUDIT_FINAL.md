# Last Stop v2 - final flaw audit (2026-11-23)

Method. This is an exact offline pass on `ls_map.blend`, rebuilt from the current `ls_map.py`. Blender (x,y,z) maps to Roblox (-x, z, y). Collision kinds come from `collision_rules.json`, which reproduces `LastStopSetup.lua` M.Collision exactly (180/180 rows). `Static_Walls` is visual only, so the 106 `Colliders` anchors act as the walls.

The pass covered:
- BVH triangle overlap for every prop pair and for each prop against every Static mesh.
- Vertex depth inside each collider box.
- Downward rays from each prop's lowest vertices, and per-wheel rays for the cars.
- A 1-stud floor-ray grid over 15 walkable areas, plus both gallery decks at 0.5-stud spacing.
- Back-face ray tests from both sides of every door leaf, door frame, roller door, barrier, window frame and pane. Normals were recomputed after the world transform. A first run with stale normals gave false positives and was discarded.
- 0.02-stud ray scans through every barrier-window opening.
- A 2.5D 0.25-stud walkability map built from collision footprints and column tops. Doors, debris and window Blocks are closed in it, and borders are 24 tall. It was flooded three ways: walking at player radius 0.9, walking at radius 0.6 (first-person strafe squeeze), and with jumps (`JumpHeight = 4`, from `Config/Survival`).
- Doorway clear widths from an occupancy slice at y 0.3..6, with leaves, debris and frames removed.
- A yellow-face connected-component search on the palette for stray yellow posts.

Studio was not used. It was in Edit mode, but workspace `TestLock = "B"`, so the place was not touched and the terrain checks (V1) are still open.

Coordinates are Roblox studs (x east, y up, z south). Severity: **H** = breaks progression, lets players leave the map, or is seen by everyone. **M** = noticeable. **L** = cosmetic or an edge case.

## Counts
- Previous audit: 42 items. 34 FIXED, 2 were already ok (W4, W5), 6 STILL (I7, I15, F2, F3, G2, G3).
- New: 26 items (4 H, 9 M, 13 L).
- Checklist: barrier windows (8) PASS. One-sided surfaces (4) PASS. Doorway widths (5) PASS. Floor holes (3) PASS, except the pool lid (N11). User items (7) PASS, except the two deck ends without rails (N3, N4) and the SE fence slot (G2). Escape gaps (6) FAIL.

## A. Re-check of the previous audit

| id | status | zone | where | evidence | suggested source fix |
|---|---|---|---|---|---|
| I1 | FIXED | Forecourt | trash bags at (-21.5, 4) | no collider or wall penetration | - |
| I2 | FIXED | Garage | workbench vs W wall | bbox x -61.4 (wall face -61.5). See N14 for the new N-wall clip | - |
| I3 | FIXED | Garage | tire stacks | no tri overlap | - |
| I4 | FIXED | Car wash | wash arches 12.0 wide | x 33.8..46.2 inside walls 33.5/46.5 | - |
| I5 | FIXED | Shop | poster k=1 vs boards | no overlap | - |
| I6 | FIXED | Shop | coolers A/B | touch at x -11.5, 0 overlap | - |
| I7 | **STILL** | Shop | poster k=4 (1.8, 4.2, 47.45) | now behind the coffee station (x 1.4..3.2), 10 tri pairs | poster k=4 `(1.8, z1-.55)` -> `(23.0, z1-.55)` (wall x 21..24.5 is free) |
| I8 | FIXED | Shop | gondW1 vs E window frame | no overlap | - |
| I9-I11 | FIXED | Laundry/Diner | dryers, change machine, booths | no wall penetration | - |
| I12 | FIXED | Lane | lane fence T | cl6.5 ends x 83.9 on the W fence line 83.8..84.2 | - |
| I13 | FIXED | Alley | cl7 / jersey | x 25.55..32.45 / 26..32, clear of both walls | - |
| I14 | FIXED | Street | street light vs neon owl | no overlap | - |
| I15 | STILL (L) | Trees | pines | 4 pine-pine pairs left (was 30); none hit a pole | reroll with >= 6-stud spacing |
| I16 | FIXED | Buyables | forecourt debris vs jambs | no penetration | - |
| F1 | FIXED | Drive-in | 12 cars | all 48 wheel contacts read gap 0.00 to the asphalt | - |
| F2 | **STILL (reversed)** | Street/BackLot | wrecks carC (-12,-60), carF (30,60) | the v3 car rests on y 0 and both are still placed at y .3, so all 4 wheels float 0.30 | `place('car("pickup","red",13,2,1)', -12, -60, 98, .3` -> `0`; same for carF `.3` -> `0` |
| F3 | **STILL** | Street | semi wreck (-92,-57) | bbox x -124.4..-71.9. Three of four corner rays find no slab west of x -100 (ROAD starts -100) | ROAD / verge x0 `-100` -> `-128`, or move the semi to (-80,-58) with yaw 90 |
| F4 | FIXED | Street | sawhorses/cones | sawhorse lowest -0.02, cones 0.0, gap <= 0.12 | - |
| G1 | FIXED | Lane/Drive-in | drive-in N fence | cl10 x2 + cl4 x2 close z 50 | - |
| G2 | **STILL** (H) | Courtyard SE | strip x 140..164, z 44..46 (wing S face vs fence z 46) | cl66 ends at (140.1, 46), but the wing corner is (140, 44): 2-stud mouth. Walk flood courtyard -> (140.75, 44.75) -> (164.75, 44.75) -> east side | `place('chainlink(2, 7)', 140, 45, 90, ...)` |
| G3 | **STILL** (H) | East of motel | x 164..166, z 44..45.9 | cl46 at (166, 48.2) starts z 45.9; the strip above is open | `chainlink(2.6, 7)` at (165, 45) yaw 0, or start cl46 at z 44 (`chainlink(6.5,7)` at (166, 47.2)) |
| G4 | FIXED | West lot | Edge_WestLot x -71, z -42..70 | no west leak | - |
| G5 | FIXED | Courtyard NW | cl46 at (84, -13.6) | closed. See N4: the same pocket can now be reached from the deck | - |
| G6 | FIXED | Drive-in W gate | gate z 60..70, debris z 60..70 | no hole | - |
| G7 | FIXED | Back lot | Edge_BackSW | closed. See N8 for the x 59..61 corner | - |
| Z1 | FIXED | doors | leaves, frames, roller, barriers, WinFrames, panes | 0 back-face first hits above y 0.2 from either side (only culled bottom faces at floor level) | - |
| Z2 | FIXED | ground | lines y .03 | - | - |
| Z3 | FIXED | interiors | tiles y .05 over floors .02 | - | - |
| W1 | FIXED | Drive-in gate | clear 9.75 | hut moved to (72,82), clear of the gate | - |
| W2 | FIXED | Wash W exit | clear 8.0 | - | - |
| W3 | FIXED | all `DOOR()` doorways | clear 8.0 each (Garage, Diner, CarWash, ShopBack, Motel, Laund W/S, Storeroom, Forecourt debris) | - | - |
| W4/W5 | ok | Shutter 12.4 / Debris_DriveIn 10.0 | - | - | - |
| W6 | FIXED | Stair A foot | 10.75 | loungers moved | - |
| W7 | FIXED | NE ground walkway | vend x 126.6..133.4, corner x 133.4..140 open | - | - |
| M1 | FIXED | Gallery NE | rail5 ends 134.6, E rail starts z -9.9 | corner slot 0.3 x 1.2 is too small to fall through | - |
| M2 | FIXED | Drive-in | no car x hut overlap | - | - |
| M3 | FIXED | Drive-in | rows 61/80/99: no car x car overlap | see N16 | - |
| M4 | FIXED | all | no stray yellow post | yellow-face search finds only the 8 pump-island bollards (by design), mop buckets, compressor parts and motel curtains | - |
| M5 | FIXED | Gallery N | rail2 at 84.0..86.1 | see N4 for the deck's west END | - |

## B. New findings

| id | status | sev | zone | where (x,y,z) | evidence | suggested source fix |
|---|---|---|---|---|---|---|
| N1 | NEW | **H** | Car wash | Door_CarWash: door anchor, frame and leaves at x 40 (36..44); wall opening `DOOR(38)` at 34..42 | 2-stud open slot at x 34..36 beside the closed door. The walk flood goes forecourt -> (35,6) -> (37,7.3) -> tunnel, so the 1250 door is skipped. The right leaf sits 0.5 deep in Wall068 (136 verts). This regressed when WASH moved east 2 | car wash N wall: `[DOOR(38)]` -> `[DOOR(40)]` |
| N2 | NEW | **H** | Road -> east side | Edge_RoadE ends at z -42; the diner/laundromat slot x 80.5..83.5 stays open to the breezeway wall at z -35.5 | Walk flood (r .9): road -> (82.5,-41.3) -> north side of the motel -> x 164.75 -> SE strip (G2) -> courtyard (Door_Motel 1500 skipped). It also reaches the drive-in surroundings and off-map (x 195, z 140, x -105) | Edge_RoadE `(82, -57, 1, 30)` -> `(82, -53.75, 1, 36.5)` (to z -35.5). Also add `Edge_East` (168, 12, 38) size (1,24,166), since nothing borders x 166..175 |
| N3 | NEW | **H** | Motel gallery | east deck S end (135..140, 10, 44) | no rail or collider in x 135.3..139.8, y 10..13, z 43.6..44.4. The courtyard S fence (top 7.2) is 2 studs south, so running off the deck clears it into the drive-in (Debris_DriveIn 2000 skipped) | `place('gallery_rail(5)', 137.5, 43.9, 0, MO_L, 'Motel', 'rail5e')` |
| N4 | NEW | M | Motel gallery | north deck W end (84, 10, -16..-11.3) | No rail. A drop lands in the pocket x 80.5..84, z -16..-3 plus the corridor to cl125. That pocket is enclosed by 7.2 fences and walls: soft-lock (flood: Pocket unreachable on foot) | `place('gallery_rail(4.6)', 84.1, -13.6, 90, MO_L, 'Motel', 'railw')` |
| N5 | NEW | **H** | Courtyard -> Drive-in | stair B (120..134.9, 0.3..13.7, 38.4..43.6); wheelie bins teal_2 (112,44) top 3.5 and red_3 (128,44) top 3.7 | Jump flood: bin red_3 (126.25, 44.5, h 3.7) -> fence top 7.2 -> drive-in. Stair B treads at h >= 3.2 are 2.4 studs from the same fence. Chainlink is box collision, so its 0.4-wide top is standable | bins `(112,44)/(128,44)` -> `(112,36)/(128,36)`; stair B `(120.5, 41.0)` -> `(120.5, 36.0)` (re-cut the rail gap to z 33..39); best: player-only borders along the z 46 fence (x 84..105 and 113..166) |
| N6 | NEW | M | Courtyard -> Lane | stair A W stringer x 85.9, 1.9 from the courtyard W fence (x 84) | jump flood: stair tread -> over the 7.2 fence into the service lane (zombie-only area, dead end) | stair A `(88.5, 4.5)` -> `(90.5, 4.5)` and move rail2 / rail gap; or a player border on x 84, z -11..29 |
| N7 | NEW | M (verify) | Drive-in -> off-map | concession hut (72,82): counter top 3.3 at z 88.7, propped shutter 7.2..9.4, roof 10.5; W overhang 0.3..0.5 from the W fence (x 61) | jump flood: (69.75,89.75,3.3) -> (69.5,89,7.2) -> roof 10 -> drop at x 59 outside the play area | hut `(72, 82)` -> `(77, 82)`, or player border along x 61, z 50..120 |
| N8 | NEW | M | all fences | every chainlink (box collision, top 7.2, 0.4 wide) | Fence tops form a walkable network once a player is up. Debris boxes (Debris_s2 top 7.9, Debris_s3 8.5, blockers 9) are steps onto it. Edge_BackS ends at x 59, so x 59..61 at z 70 has no player border (path: gate debris top 9 -> (59.5, 71) -> off-map) | Edge_BackS `(14, 70, 90)` -> `(15, 70, 92)`; give zone-separating and perimeter fences an invisible player-only cap (border part 12+ tall) |
| N9 | NEW | M | Road | barrier windows 3_1 (-62,-57) and 3_2 (80,-57) | each spans only z -63.2..-50.8 of road z -68..-45.2, so zombies walk around and players reach both sides | `barrier_window(..., 12)` -> W 23 centred z -56.6, or jersey/chainlink from the barrier ends to z -68 / -45.2 |
| N10 | NEW | M | Drive-in S | z 120 from x 160.1 (barrier 7_2 end) to the E fence 166 | 5.9-stud gap (fence loop stops at x 161). Zombies bypass Window_7_2's planks; players are stopped by Edge_DriveS | `place('chainlink(5, 7)', 163.5, DRIVE[3] + 2, 0, 0, 'DriveIn', 'cl5')` |
| N11 | NEW | M | Pool | (96..124, 0, 2..26) | the east-lot asphalt slab (top y 0) lies over the drained pool. Rays hit Static_Ground 0.0 before the pool floor (-2.6/-5.5/-7.8). It reads as a flat lid in `previews/map_motel.png`, and players walk over the pool | split `slab(g, 36, 175, -45.2, 50, ...)` into 4 slabs around `POOL` (leave x 96..124, z 2..26 open) |
| N12 | NEW | M | Back lot | Window_5_1 inside (-1, 70) | dumpster_blue x -0.94..8.15, z 61..68 and wheelie bin teal_0 x -5.1..-2.9 leave a 2-stud slot behind the planks; the Inside point (-1, 66.5) touches the dumpster | dumpster `(4, 64.5)` -> `(8, 64.5)`; bin `(-4, 66)` -> `(-19, 66)` |
| N13 | NEW | L | Back lot spawns | Window_5_1/5_2 zombie spawns at z 79 (9 out) | back-lot slab ends z 70; terrain unverified (TestLock) | extend `slab(g, -28, 60, 48, 70 ...)` to z 82, or `SPAWN_OUT` 5 for these windows |
| N14 | NEW | L | Garage | workbench N end (-60, 0..7.3, -11.8) | 0.3 into Wall028 (N wall) | `place('workbench(8, 2)', gx0 + 1.5, -7.8` -> `-7.4` |
| N15 | NEW | L | Shop | poster k=4 / coffee | same as I7 | see I7 |
| N16 | NEW | L | Drive-in | pickups cream_1 (102,60) and yellow_9 (114,79) | front wheels on the wheel stops (35/31 tri pairs, y 0..0.4) | wheel stops `zc + 8.2` -> `zc + 9.6`, or skip the stop behind pickups |
| N17 | NEW | L | Diner S | cl125 (47.6, 0) end post through the Window_4_3 frame (47.4..47.8, -6.2..-5.1) | 137 tri pairs | cl125 x 47.6 -> 48.1 and shift the lane fence panels +0.5 |
| N18 | NEW | L | Courtyard/Drive-in | double fence posts: cl10@129 x cl66@136.8 (0.3), cl10@155 x cl66@162.7 (0.5), E fence z55 x cl46@166 (0.5) | 200+ tri pairs each | cl66 -> `chainlink(6.1,7)` at 137.05; drive-in cl66 -> `chainlink(6,7)` at 163; cl46 -> `chainlink(4,7)` at (166, 47.9) |
| N19 | NEW | L | Drive-in | Debris_s3 0.2 into the back fence (z 70); bin teal_2 inside the Debris_DriveIn pile (x 110.9..113.1) | tri overlaps | debris C `(59, 65)` -> `(59, 64.7)`; bin move per N5 |
| N20 | NEW | L | Motel | stairs A/B lowest vertex y 0.34 (0.24 above the deck) | foot rays | `stair()`: start the stringers at y 0 |
| N21 | NEW | L | Diner storeroom | spool s2 (70.2, -12.5) | 1.5 inside the storeroom door, blocks the door's centre line | `cable_spool(2)` -> (78, -15) |
| N22 | NEW | L | windows | Window_6_1: washer row (top 4.3) right under the inside of the window; Window_1_4: cooler A 0.95 from the Inside point | ray scans | washers `lz0 + 2` row: skip k=1/2 under x 90, or move Window_6_1 |
| N23 | NEW | L | Forecourt | car D (26,-36) two wheels at y -0.16 | wheel rays | `car("sedan","teal",14,1)` y 0 -> .16 |
| N24 | NEW | L | Motel | VendPair vs motel unit k=1 facade (126.6..129.5, 0..6.4, -15.9..-14.4) | 41 tri pairs | `ice_vend_alcove()` x 130 -> 131.2 |
| N25 | NEW | L | Diner | jukebox 0.4 into the E wall; power box 0.3 into the storeroom N wall | collider depth | jukebox `dx1 - 1.0` -> `dx1 - 1.4`; power box z -12 -> -11.7 |
| N26 | NEW | M (verify) | barrier windows | inside braces: 0.14-radius rods at 76 deg from the ground (2.2 in) to y 7.5 | the jump flood climbs them to the barrier top (10) and over. Real Roblox behaviour on a thin precise rod is uncertain | lift the brace foot to y 1.5 and pull it in to z 1.2, or make the braces their own collision-none piece |

## C. Checklist summary
1. Interpenetration: remaining clips are L (N14-N19, N24, N25, I7, I15). Contacts by design: canopy legs through islands, conveyor under arches, roll-up housings, ceiling grid ends, frames around leaves.
2. Floating/sunk: drive-in cars all sit on y 0. Wrecks float 0.3 (F2). The semi hangs over no slab (F3). Car D sinks 0.16.
3. Floor holes: none in the 15 areas or the decks. The pool is covered by a lid (N11).
4. One-sided: pass on every door, frame, roller, barrier, window frame and pane.
5. Doorways (leaves/debris ignored): all >= 7. Doors 8.0, Debris_DriveIn 10.0, gate 9.75, alley 7.0, breezeway 10, shutter 12.4.
6. Escapes: walk leaks N1, N2, G2/G3; climb or drop leaks N3, N5, N6, N7, N8; zombie bypasses N9, N10. With N1, N2 and G2/G3 sealed, the walk flood (both radii) keeps every zone separate; the jump flood still leaks via N3/N5-N8.
7. User items: courtyard fences aligned (I12/G5 fixed, G2 slot still open). No stray yellow post. No car clips a building. Sawhorse/cone sets grounded. Gallery rails leave the walkway and both stair landings open (stair A gap 86.1..91.0, stair B landing z 38.0..44). Both deck ends lack rails (N3, N4).
8. Barrier windows: all 8 openings measure x -3.0..3.0, sill 3.0, head 9.0 (0.02 scans), centred on the anchor; they match BuildLevel2's Block. Pass.

## Open (Studio, TestLock was B)
V1: Terrain raycasts were not done: west of x -100 under the semi, z 70..82 behind the back fence, and x 166..200 east of the drive-in.
