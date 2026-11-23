# Last Stop v2 - flaw audit (2026-11-23)

Method. Studio (place v118) stayed in Play for most of the audit (a play test was running), and the brief allows Edit only. So the numbers below come from an exact offline pass on `ls_map.blend`, the file the Studio map is exported from (`Version=2`). The pass covered:
- mesh-vs-collider vertex depth against the 96 `Colliders` boxes from `anchors.json`,
- BVH triangle overlap for every prop pair and for each prop against each Static mesh,
- downward raycasts on a 2-stud floor grid in every zone, plus the gallery decks,
- downward raycasts from each prop's lowest vertices,
- a 0.25-stud walkability flood fill (colliders + prop collision boxes + `PlayerWalls`, door/debris blockers closed),
- doorway width slices at y 1..6.

In a short Edit window, Studio confirmed that `Map.Level1` / `PlayerWalls` (9 `Edge_*` parts) / `Colliders` (96) match `anchors.json`, and that Terrain exists (2.58M cells). Terrain was not raycast (see V1).

The screenshots are Blender EEVEE renders at eye height 5.5 with **backface culling on**, which mimics Roblox's single-sided MeshParts. They are in `C:\Users\yaq\AppData\Local\Temp\claude\9cbb07b155b343e1\e94afac8-1914-4a3b-b615-582fc604d938\scratchpad\shots\` (written `shots\<name>.png` below).

Coordinates are Roblox studs (x east, y up, z south).

Severity: **H** = visible to every player or breaks progression, **M** = noticeable, **L** = cosmetic or edge case.

## 1. Interpenetration

| id | zone | sev | what | where (x,y,z) | evidence | suggested source fix |
|---|---|---|---|---|---|---|
| I1 | Forecourt/Garage | H | trash bags straddle the garage E wall (x -25) and show inside the garage and outside | (-26, 0..2.2, 4) | bbox x -28.5..-23.9; 47 verts up to 0.5 deep in Wall041 | `place('trash_bags(1, 4)', -26, 4, ...)` -> `(-22.5, 4)` |
| I2 | Garage | M | workbench back/pegboard buried 0.9 in the W wall (likely the user's "plank/shelf through the back-room wall") | (-61.5, 0..7.3, 6..14) | bbox x -62.4 (wall -62.5..-61.5); 156 verts in Wall037; `shots\z2_garage_workbench.png` shows no pegboard | `place('workbench(8, 2)', gx0 + .5, ...)` -> `gx0 + 1.4` (x -60.6) |
| I3 | Garage | M | the two tire stacks interpenetrate by 0.5 | (-30.4, 0..3, 27) | Tires4 x -30.6..-27.6 vs Tires3 x -33.2..-30.1; 176 tri pairs | `tire_stack(3, 5)` x -31.6 -> -32.3 |
| I4 | Car wash | M | wash arches are as wide as the tunnel (13.0) and poke into both walls; the mitter arch is 14.7 wide and reaches 0.1 from the outer face | mitter z 26..30; spray/brush/dryer z 11..44 | mitter bbox x 30.6..45.3 (0.36 into Wall070/073); others 0.2 in | `wash_arch("%s", 13.0, 12.4)` -> `12.4` wide; mitter: clamp its flaps to `W/2 - .3` in ls_props |
| I5 | Shop | M | front-window boards cover/pierce poster k=1 | (10.6, 4.2..7.8, 8.55) | BoardedGlass_s2 x Poster_s2: 35 tri pairs; `shots\z1_front_inside_boards.png` | poster k=1 `(10.6, z0+.55)` -> `(22.0, z0+.55)` |
| I6 | Shop | L | cooler banks A and B overlap 0.2 | (-11.6, 0..8.9, 45) | A x -22.1..-11.5, B x -11.7..-1.1 | coolerB x -6.4 -> -6.2 |
| I7 | Shop | L | poster k=4 sits behind cooler B's end | (-1, 4.2, 47.45) | Poster_s5 x -2.3..0.3 vs cooler -1.1; 27 tri pairs | poster k=4 x -1 -> 1.5 |
| I8 | Shop | L | gondW1 end runs into the E window frame | (24.4, 0..5.3, 39) | Gondola2W_s5 z 38.9..47.1 vs WinFrame (x1,36) to z 39.3; 60 tri pairs; `shots\z1_shop_east_gondola_window.png` | gondW1 z 43 -> 43.4 |
| I9 | Laundry | L | dryer stacks 0.3 into the E wall | (105.8, 0..7.2, -37..-29) | 6 verts each in Wall090 | `dryer_stack` x 104.5 -> 104.2 |
| I10 | Laundry | L | change machine 0.3 into the W wall | (84.2, 0..6, -20) | Wall076 | `lx0 + 1` -> `lx0 + 1.3` |
| I11 | Diner | L | booth backs 0.17 into the N wall | (46/60/75, 0..4.5, -39.7) | Wall045/048/051 | booth z -35.5 -> -35.3 |
| I12 | Lane/Courtyard | M | lane fence panel k=3 crosses the courtyard W fence and sticks 0.75 into the courtyard (T-junction mess) | (84, 0..7, -3) | Chainlink10.011 x .020: 68 tri pairs; `shots\z5_lane_fence_T.png` | lane run: `range(3)` panels at 50/60/70 + `chainlink(9, 7)` at x 79.5 (ends x 84) |
| I13 | Alley | L | `chainlink(6,7)` + `jersey_barrier(6)` at x 28 span exactly wall centre to wall centre (x 25..31): ends 0.5 inside both walls | (25/31, 0..7, 6.2..7.5) | Wall014/066/070 | use L 5 for both |
| I14 | Street | L | street light #3 arm hits the neon owl sign | (60, ~14..22, -41) | NeonOwl x StreetLight.003: 24 tri pairs | `street_light` x list: 60 -> 34 |
| I15 | Trees | L | 30 pine pairs intersect; one pine hits power pole 4 | tree line z -70..-101 | Pine_* overlaps; Pine_s2.011 x PowerPole_s1.004 (156,-70) | reroll pines with >= 5 studs spacing; skip pines within 4 of `power_pole` x |
| I16 | Buyables | L | `debris_pile(1, 7)` planks 0.36 into the shop front-door jambs | (+-3.5, 0.4, 7.9) | Wall006/008 | z0-1.6 -> z0-2.0 |
| - | - | ok | not issues: ceiling grid edges inside the shop walls (hidden), canopy legs through pump islands (by design), roll-up housings on the wall face (0.4), convex mirror on the ceiling, conveyor under the brush arches | | | |

## 2. Floating or sunk

| id | zone | sev | what | where | evidence | fix |
|---|---|---|---|---|---|---|
| F1 | Drive-in | **H** | all 16 cars float: wheels hang 0.4-1.5 above the dirt. The car rests its belly on the ramp hump (10 long, zc-6..zc+4), but the wheels sit at zc-5.7 / zc+4, where the ramp is already back at about 0 | rows zc 62/80/98, x 78..150, y 1.2 | wheel gaps: pickups 0.7-1.49, sedans 1.13-1.34, wagons 0.54-1.49 (ray from lowest verts); `shots\z7_drivein_cars.png` | either (a) car `y=1.2` -> `0`, with the ramp profile changed to a low hump *behind* the cars (`prof=[(zc+5,-.2),(zc+7,.8),(zc+9,-.2)]`); or (b) keep y 1.2 with a flat-top ramp under both axles, `prof=[(zc-9,-.2),(zc-7,1.2),(zc+5,1.2),(zc+7,-.2)]`, and raise `speaker_post` y to 1.2 |
| F2 | Street/BackLot | L | burnt wrecks (w2) dip 0.66 below the ground at one corner | pickup (-12,-60) lowest (-17.5,-0.66,-56.6); sedan (30,60) lowest (24.4,-0.66,61.7) | vertex below y 0 | raise the w2 placements y +0.3, or clamp the wreck debris pieces to y>=0 in `car()` |
| F3 | Street | M | semi wreck overhangs the west road end by 18 studs (road slab ends x -80) | x -98.4..-80, z -67.6..-44.8 | bbox; no slab under it (terrain unknown, see V1) | `ROAD = (-80,...)` -> `(-100, ...)` and the verge slab likewise, or move the semi to (-56,-58) |
| F4 | Street | **not reproduced** | "jersey barriers / sawhorse floating": both barriers bottom at y 0.0 on the road/curb; no sawhorse prop exists | (82,-50), (82,-61) | bbox y 0..2.7 | check the Studio terrain/road there (V1) |
| - | all | ok | posts sunk by design (-0.3..-1.0: chainlink, pines, poles, speaker posts, pumps, bollard), pool ladder hangs from the coping (2.1 above the pool floor) | | | |

## 3. Holes, gaps and play-area leaks

| id | zone | sev | what | where | evidence | fix |
|---|---|---|---|---|---|---|
| G1 | Lane -> Drive-in | **H** | the drive-in has no north fence. The service lane (x 45..84, z -3..50) is open to the free forecourt at x 36..45, z -6..6 and runs straight into the drive-in field at z 50 (x 60..84), so Debris_DriveIn and Debris_DriveInGate (2000 each) can be skipped | (60..84, 0, 50) | flood from (-10,-40) reaches (90,75): path (38,-5.5) -> (67,-1.5) -> (82,33) -> (84,47.5) -> (98.5,49.5) -> (90,75) | fence z 50 from x 60.2 to 84: `chainlink(10,7)` at 65.2, 75.2 and `chainlink(4,7)` at 82.2 (yaw 0); plus `chainlink(4,6)` at (84, 48) yaw 90 to close the courtyard-fence corner |
| G2 | Courtyard SE | **H** | courtyard S fence last panel (k=5 at x 139, spans 134.25..143.75) overshoots the motel E-wing corner (140,44) and leaves a 2-stud dark slot between the wing's south face (z 44) and the fence (z 46). It leads east of the motel (x 164..175 -> road) and into the drive-in. This is the user's "dark gap between fence runs by a corner" | (140..143.75, 0, 44..46) | thin-radius flood: court -> (140.75,44.75) -> (164.5,44.75) -> off-map; `shots\z6_court_SE_slot.png`, `shots\z6_motel_SE_outside.png` | k=5 -> `chainlink(6, 6)` at x 137 (ends 140) + `chainlink(2.5, 6)` at (139.8, 45) yaw 90 |
| G3 | East of motel | H | strip x 164..166, z 44..50 between the motel E-wing SE corner and the drive-in E fence (starts z 50) is open, so the drive-in connects to the road beyond Edge_RoadE | (165, 0, 47) | x=165 open z -45..48.5 | `chainlink(7, 7)` at (166, 46.5) yaw 90 + `chainlink(2.5, 7)` at (165, 43.5) |
| G4 | West lot | H | no border on x -70 from z -42 (end of Edge_RoadW) to z 70. Edge_GarageW only covers x -70..-62, so players walk around it west of x -70 into the back-west lot and past z 70 (Edge_BackS starts at x -31) | (-70.5, 0, -42..-12) | flood path (-71.5,-17.5) -> (-64,23) -> (-32.5,57.5) -> (0,135) | add border `Edge_WestLot` at (-70.5, 12, -27) size (1,24,30) [x -70 already has the slab edge]; widen Edge_GarageW to x -80..-62 if terrain is walkable beyond the slab |
| G5 | Courtyard NW | M | 3.85-stud gap at x 84, z -15.5..-11.65 between the laundromat SW corner and the gallery post / courtyard fence end. It opens into the strip x 80..84 behind the diner, and a 2.4-wide corridor (diner S wall z -5.5 vs lane fence z -3.1, x 45..84) leads on to the forecourt. That bypasses Door_Motel (R15 squeeze) | (84, 0, -13.5) | x=83 open z -14.5..-12.5; thin flood court -> (84.75,-7.5) -> (75.75,-4.75) -> forecourt; `shots\z6_court_W_fence.png` | `place('chainlink(5, 6)', 84, -13.5, 90, 0, 'Courtyard', 'cl5')` |
| G6 | Drive-in W gate | M | fence gap at x 61 is z 50..60 (panel z 55 skipped), but the debris covers z 54..62, leaving a 4-stud hole at z 50..54 | (61, 0, 52) | x=61 open 51.5..52.5 after player-radius dilation | `chainlink(4, 7)` at (61, 52) yaw 90 (or see W1: move the gate) |
| G7 | Back lot | L | back fence zombie gaps are covered by Edge_BackS (x -31..59), but nothing closes x -70..-31 at z 70 (part of G4) | (-50, 0, 70) | z=71 open x -80..-32.5 | solved by G4, or extend Edge_BackS to x -70 |
| - | floors | ok | 2-stud grid over every walkable zone: no holes and no floor off y 0 by more than 0.3 (except pool coping 0.4 and the road curb 0.35); both gallery decks read y 10.0 everywhere | | `ray.txt` | |

## 4. Single-sided and z-fighting

| id | zone | sev | what | where | evidence | fix |
|---|---|---|---|---|---|---|
| Z1 | all doors | **H** | `cull()` deletes back faces of `WALL_PROPS`, which include `DoorSlab`, `Rollup` and `WinFrame`. Those props stand free in openings, so every buyable door is invisible from one side: Door_Garage from the shop (the side players buy it from), Door_ShopBack from the back lot, Shutter_Garage from inside the garage, Door_Motel from the diner, Door_CarWash from inside the tunnel | all Door_* / Shutter | `shots\doors_grid.png` (left/right = both sides of each door) | in ls_map.py remove `'DoorSlab', 'Rollup', 'WinFrame'` from `WALL_PROPS` (keep CoolerBank/CigWall/Backbar/MotelUnit/PowerBox/Workbench/Coffee) |
| Z2 | Forecourt/Garage | M | ground joint/parking lines at y .01 above the slab tops (y 0): 0.01 separation flickers at range | forecourt joints, garage-apron/west-lot bay lines | `qd(lines, ..., 'y', .01, ...)` | raise to .03 |
| Z3 | Shop/Diner/Laundry | L | checker tiles at y .03 over `floor_rect` at .02 (0.01 apart) | interiors | `tiles(... y=.03)` vs `floor_rect(... .02)` | tiles y .05 |
| Z4 | Motel | ok | unit facades sit on solid blocks (back culling is correct there); no see-through found | | `shots\z6_courtyard_a.png` | |

## 5. Walkability (clear width at y 1..6, blockers ignored)

| id | doorway | width | blocked by | fix |
|---|---|---|---|---|
| W1 | Debris_DriveInGate (60,_,58) | **0**: opens into the concession hut wall 1.8 studs behind it (hut x 62.8..83.2, z 48.9..65.2) | Concession_s1 | move the gate: debris + anchor z 58 -> 75, west fence `if z not in (75, 95)` (re-adds z 55); hut `(73,58)` -> `(73,60)` |
| W2 | Car wash W exit (31,_,45) | 5.8 | WashArch_dryer (z 42.3..43.7) at depth +1 | dryer arch z 43 -> 41.5, or exit `DOOR(45)` -> `DOOR(46.5)` |
| W3 | Door_Garage, Debris_Forecourt, Door_Diner, Door_CarWash, Door_ShopBack, Door_Motel, Laund W (84,-30), Laund S (95,-16), Storeroom (68,-12) | 6.0 each (the `DOOR()` contract is 6) | jambs only | under the 7 target: widen `DOOR` to 7 if the zombie/player flow needs it (anchors size 6 -> 7, `door_slab(7, 9)`) |
| W4 | Shutter_Garage | 12.6 | ok | - |
| W5 | Debris_DriveIn (109,46) | 10.2 between fence posts | ok | - |
| W6 | Stair A foot (88.5, 4.5) | 2.0 between foot (z 4.9) and lounger k=0 (z 6.9..9.1, x 87.2..93.1) | Lounger_s1 | loungers k=0/1 `(90,8)`/`(90,16)` -> `(91,11)`/`(91,19)` |
| W7 | ground walkway NE corner under the decks | 2.0 (z -13..-11) past the vend pair | VendPair x 131.1..137.9, z -15.9..-13 | `ice_vend_alcove` x 134.5 -> 130 (clear of the x 135..140 walkway) |

## 6. Misc (user-flagged)

| id | sev | what | where | evidence | fix |
|---|---|---|---|---|---|
| M1 | **H** | north gallery rail k=3 (x 127.1..138.9, z -11.1) runs across the corner where the east deck (x 135..140) starts. The north and east decks are cut apart, leaving a 1.1-stud slot at x 138.9..140 | (135..138.9, 10, -11.1) | Rail11.004 bbox; `shots\z6_rail_corner.png` | rails `range(97, 130, 12)` + `place('gallery_rail(8)', 131, -11.1, 0, MO_L, 'Motel', 'rail8')` (ends x 135) |
| M2 | M | drive-in car slot i=0 j=0 (78, ~61) sits inside the concession hut: "car clipping into a building" | (73.8..82.2, 1.2, 52.4..69.8) | 59 tri pairs; `shots\z7_concession_car.png` | skip that slot (speaker post only) or apply the W1 hut move + skip |
| M3 | L | drive-in front/back rows overlap where an 18.7-long pickup sits in the 18-pitch rows | (102, 1.2, 88.6) pickup yellow_9 x sedan cream_6 | 22 tri pairs | rows `(62, 80, 98)` -> `(61, 80, 99)` (or drop the +-0.5 z jitter) |
| M4 | M | courtyard fences: the lane-fence T (I12), SE overshoot (G2) and NW gap (G5) are the broken runs. The "random yellow post" was not found in the courtyard. The only yellow there is the stair-tread nosing; the yellow/black post near the car wash entrance is `bollard(3.5)` at (41.5, 2) (`shots\door_carwash_in.png`) | | | if it is the bollard: remove, or set its colour to steel |
| M5 | L | north deck west end x 84..86.2 has no rail (10-stud drop beside stair A) | (85, 10, -11) | rails start x 91.1, stair is x 86.25..90.75 | `place('gallery_rail(2)', 85.1, -11.1, 0, MO_L, ...)` |

## Verify in Studio when it is in Edit (not done: place in Play)
- V1: Terrain. Raycast terrain at x -75 / z -25..30, at x -90 under the semi, around (82,-50) under the jersey barriers, and inside the play areas (terrain at or above floor height). Terrain decides G4, F3 and F4.
- V2: Door_* models have 2 children each. Check whether Z1's invisible side is masked by an extra blocker part. It is still a mesh bug.

## Screenshots (eye height 5.5, culling on), `shots\`
z1_shop_a, z1_shop_b, z1_shop_backwall, z1_shop_east_gondola_window, z1_front_inside_boards | z2_garage_a, z2_garage_workbench, z2_garage_tires | z3_forecourt_a, z3_forecourt_b, z3_road_barriers, z3_street_wreck, z3_semi | z4_diner_a, z4_diner_b, z4_storeroom | z5_carwash_a, z5_carwash_exit, z5_alley, z5_backlot, z5_lane_fence_T | z6_laundry_a, z6_breezeway, z6_courtyard_a, z6_courtyard_b, z6_court_SE_slot, z6_court_W_fence, z6_rail_corner, z6_deckE, z6_stairA, z6_stairB, z6_motel_east_outside, z6_motel_SE_outside | z7_drivein_a, z7_drivein_cars, z7_concession_car, z7_gate, z7_north_open, z7_row_overlap | doors_grid (+ door_*/shutter_*/win_shop_* singles)
