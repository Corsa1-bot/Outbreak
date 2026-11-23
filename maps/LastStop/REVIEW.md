# Last Stop: play-test review (tenth map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 12, images: 27)

## How this run was done
- **Setup:**
  - TestLock went from nil to "R".
  - Started Play. The Client `Party:FireServer("Solo","LastStop")` call reached `GameState` Playing.
  - Server: DevGod on, FireRateMult 0.001, Reserve 0, `Open` set on all 26 Zone models.
  - Every part under `Door_*` / `Debris_*` / `Shutter_*` / `Buy_*` was sunk 60 with CanCollide and CanQuery off (130 parts).
  - A health loop kept health at 1e6. Six zombies reached the player at the VendPair. After that, a server loop destroyed every non-player Humanoid model so they would not block the captures.
- **Client:**
  - Every ScreenGui was off and the character and viewmodel were hidden.
  - A BindToRenderStep pinned the camera at root + 1.6. Yaw 0 = S (-Z), 90 = W, 180 = N, 270 = E.
  - The wall-clock icon at the bottom centre of every image is an on-screen artefact. Ignore it.
- **Walking:** `Humanoid:MoveTo` only, with a 6 s timeout per waypoint. No teleports and no Edit-mode captures.
  - Route: shop -> forecourt -> road -> diner -> Door_Motel (80,-30) -> laundry -> motel south walkway -> VendPair -> laundry centre -> courtyard / pool deck -> stair A -> south gallery -> east gallery -> stair B -> drive-in -> gate -> back lot -> shop back door -> shop -> Door_Garage -> garage -> shop -> forecourt -> road -> diner -> back lot.
- **Sweeps (server, read-only):**
  - float/sunk check on 137 small leaf models (Spill/Bush/Can/Bin/Chair/Cone/Tire/Barrel/Box/Bottle/Debris/Trash/Shard/Flyer/Paper);
  - a wall-gap check on the Flyers;
  - a bush-vs-ground check on 93 bushes: 5 rays per bush from 30 studs up, filtered to Terrain + Static_Ground/Pool/Floors only, so the pine canopy does not count as ground;
  - stair landing ray grids at stair A (x 86.5-90.5, z -8.5..-12.5) and stair B (z 39-43, x 118-139), with and without `Colliders`;
  - a VendPair + VendGlass part dump;
  - plank counts on Window_2_1 and Window_2_2.
- **Cleanup:** I unbound the camera, stopped both server loops, stopped my own Play and set TestLock back to nil.
- **Not tested:** E2/E3 (Lane B).

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z6_vend_front | (135.2,-7.9) S, VendPair, 8 deg down | 1795424848551-fou9k7 |
| Z6_vend_diag | cam (131.5,4.6,-8.5) SE, VendPair | 1795424858334-k8d20y |
| Z6_vend_W (zombies) | same stop W, zombies in frame (discard) | 1795424863134-a6d4dg |
| Z6_vend_W | same stop W, walkway + pool + gallery | 1795424870367-dy3ult |
| Z6_vend_N | same stop N, east units + pool | 1795424875999-zafgzt |
| Z6_vend_down | same stop S, 35 deg down | 1795424881750-q499ny |
| Z6_vend_up | same stop NW, 30 deg up, gallery + rails | 1795424885683-qqey4t |
| Z6_laundry_E | laundry (94.1,-28.3) E, graffiti + cracked window | 1795424919731-7utib7 |
| Z6_laundry_S | same stop S, Window_6_1/6_2 planks | 1795424923865-qe5z8m |
| Z6_laundry_W | same stop W, doorway to diner | 1795424928364-preqds |
| Z6_laundry_N | same stop N, courtyard door + cart | 1795424933397-xrwfdb |
| Z6_laundry_down | same stop N, 40 deg down, spill | 1795424940131-uru0cy |
| Z6_court_N | pool deck (104.4,3.7) N, pool + drive-in | 1795424965797-xbqx08 |
| Z6_court_W | same stop W, 10 deg down, pool steps + stair A | 1795424975462-jb2i7l |
| Z6_landingA_S | stair-A landing (88.5,-12.6) S (wall, no content) | 1795425019311-yw903z |
| Z6_landingA_E | same stop E, south gallery | 1795425024111-6trgmi |
| Z6_landingA_Ndown | same stop N, 30 deg down, stair A from the top | 1795425029527-6f5xvg |
| Z6_landingA_seam | cam (88.5,14.6,-12.8) N, 65 deg down, gap between the tread and the gallery | 1795425055293-agm6vt |
| Z6_galleryE_N | east gallery (137.3,-1) N | 1795425090408-j69evv |
| Z6_stairB_top_W | east gallery (137,39.6) W, 25 deg down, stair B | 1795425101742-475xhc |
| Z7_S1_NW | drive-in (106.9,72.3) NW, screen + hut | 1795425114573-0l9kjv |
| Z7_gate_SW / SW2 | drive-in fence pocket (62,71.5) | 1795425203321-b6evxf, 1795425209938-uwww3d |
| Z5_B2_W | back lot (41.6,59.8) W, sedan + shop back door | 1795425223970-zrkqir |
| Z5_B2_N | same stop N, fence + plank wall | 1795425229737-a5d8ye |
| Z5_backlot_N_bushes | back lot (13.8,64.2) N past the fence | 1795425443511-r4drgx |
| Z1_S1_N | shop (2.6,27.6) N, Hornet + coolers | 1795425243453-msc4u5 |
| Z2_S1_W | garage (-36.8,16.9) W, Breacher | 1795425253834-pircmy |
| Z3_road_S | road (9.7,-55.8) S, verge + bushes + pines | 1795425296382-qw3n22 |
| Z4_S1_N | diner (51.6,-24) N, counter | 1795425312650-w8yao3 |

## Re-checked from review 9
- **Z6 snack machine: FIXED.**
  - `VendGlass_C0` (SmoothPlastic, T 0.5, Reflectance 0.2, tint (0.50,0.70,0.66)) sits at z -12.52 in front of the right-hand cabinet.
  - At eye height, all of this shows through the glass: the stock on 5 shelves (labelled boxes, cans, bags), the light lips on the shelves and the white light strip at the top. It reads from straight on, at 35 deg down and at a SE angle (Z6_vend_front, Z6_vend_down, Z6_vend_diag).
  - Both machines stand on the floor.
- **Bushes: NOT fixed, and now worse** (see World).

## Findings

### Z1 Shop: PASS
- Unchanged and fine (Z1_S1_N). The Hornet board is flush.

### Z2 Garage: PASS (minor only)
- The Breacher board, graffiti and tool chests are fine (Z2_S1_W).
- The left window, Window_2_2, has no planks. This is gameplay, not the build: its attrs read `Planks=0` because zombies tore them off before the zombie sweep.

### Z3 Forecourt + road: PASS (minor only)
- From the road at eye height the verge is grey and continuous, and the near-verge bushes sit on the ground (Z3_road_S).
- [C1] minor: the bushes are still faceted, rock-like shapes.
- Note: the only way between the pump islands is the 4-stud gap at x 3. The forecourt is open round both ends, so this is not a blocked route.

### Z4 Diner: PASS (minor only)
- Unchanged (Z4_S1_N). The black menu board with blank stripes is minor.

### Z5 Car wash + back lot: PASS
- Unchanged (Z5_B2_W, Z5_B2_N). The fence rails are on the ground.

### Z6 Motel: FAIL
- [B2/A2] (88.5, 9.6..10, -9.75..-11.0) **Stair A top: an open gap of about 1.2 studs runs the full stair width between the top tread and the gallery floor edge.**
  - The ground, 10 studs below, shows through the gap as a dark band right where the player steps off the stair (Z6_landingA_seam, Z6_landingA_Ndown).
  - Rays at z -9.9/-10.2/-10.5/-10.8 that ignore `Colliders` hit `Static_Pool_0_C0` at y 0.1. Only the invisible `Colliders.Wall117` (4.6 x 0.5 x 2.2 at (88.5,9.75,-10.5), T 1) bridges it, so it is walkable but looks like a hole.
  - Stair B was checked the same way and has no gap: the tread at x 134.5, y 9.6 meets the floor at x 135.
  - Fix: extend `Stair10` top tread/platform (C1/C6) north to z -11.0, or add a visible plate (Metal/DiamondPlate, about 4.6 x 0.4 x 1.4) at (88.5, 9.8, -10.4) flush with the gallery top (y 10). Keep Wall117 or remove it.
  - img Z6_landingA_seam, Z6_landingA_Ndown
- [C2] minor: VendGlass has no crack (optional crack decal).
- [B2] minor: the ajar motel door leaf swings outward (carried over).
- [C2] minor: the motel unit windows are flat teal/yellow panels (carried over).
- PASS:
  - VendPair (above);
  - laundry: planked Window_6_1/6_2 with frames centred, cracked glass, spill, cart, doorway to the diner (Z6_laundry_*);
  - pool deck and steps (Z6_court_*);
  - the south and east galleries, with continuous rails;
  - stair B;
  - the drive-in opening (109,48..56).
  - Every gallery and stair waypoint was reached in 1 s or less.

### Z7 Drive-in: PASS (minor only)
- Unchanged (Z7_S1_NW). The hut shutter and the plain condiment table are minor.

### World (outskirts): FAIL
- [A1] **Bushes: 25 of 93 are buried and another 7 are mostly buried.** Each bush is 1.6 tall.
  - 25 bushes sit 1.4-1.85 below the ground on average, so they are effectively invisible. Another 7 are 1.0-1.4 under and 14 are 0.5-1.0 under. Only 44 are within 0-0.5.
  - The "sunk ~0.6 deeper" pass overshot.
  - Buried (x,z): (-280,-70) (-79,-16) (-63,-103) (54,136) (76,-115) (201,-103) (-135,-104) (-65,77) (142,137) (299,-117) (-263,-116) (-234,-103) (-79,70) (-48,76) (-7,-104) (153,136) (-259,-104) (-134,-2) (-122,-16) (-78,28) (32,-103) (43,153) (171,-104) (183,66) (184,122).
  - Several are on terrain at y about -0.5..-0.9 with the bush bottom at -2.5. Examples: (54.1,136.3) bottom -2.58 vs terrain -0.85..-0.47; (-48,76.1) bottom -2.58 vs -0.88..-0.55.
  - Fix: snap each bush to the mean of 5 Terrain-only raycasts (centre + 4 at 35% extent), then sink it 0.1-0.2. Use Include = Terrain + Static_Ground only, or the pine canopy and buried hits skew the result.
- [A1] **Bushes on slopes still float on the downhill edge.** These are the same four as review 9; they were not moved:
  - (-27.6,83.3): bottom 0.73 above the lowest ground sample;
  - (-84.1,-1.4): 0.65;
  - (-36.2,84.5): 0.49;
  - (18.0,83.1): 0.34.
  - (-27.6,83.3), (-36.2,84.5) and (18,83.1) sit just past the back-lot fence.
  - Fix: same snap. On slopes, use the lowest sample minus 0.1, or tilt the bush to the slope.
- The verge bushes along z -71 sit at the right depth (0.11 below flat ground) and look right from the road (Z3_road_S).
- Flyers_s2/s4/s5 are embedded 1.4-1.7 into their walls on a centre ray, but none show as off-wall in any image. The (77.4,-6.7) set is at a 0.07 gap, which is on the limit. OK.
- TrashCans at (63.2,74.2) and (85,75): 0.05 gap, on the limit. OK.

### E Weapons + feel
- E1: the Hornet and Breacher boards are flush and readable (Z1_S1_N, Z2_S1_W). PASS.
- E2/E3: not tested.

### Accepted limitations (note only)
- Chain-link X lattice; mitter curtain height.

## BLOCKED routes
- **Hard blocks:** none.
- **Waypoint errors, not findings:**
  - forecourt (10,-16) / (-4,-30): the PumpStation islands at z -16 (x -15..1 and 5..21). It passes through the x 3 gap.
  - laundry (94,-30): inside a washer.
  - (93,-4): it walked round the walkway columns and the next waypoint was reached.
  - drive-in (72,68): inside `Picnic_s1`.
  - (59,69): between `Chainlink10_nl` (z 70) and `Chainlink10` (z 75). The gate is reached via (66.5,67) -> (59,67) -> (58.8,61).
  - pool deck (96,8): this point is inside the dry pool. It walked out by the steps.
