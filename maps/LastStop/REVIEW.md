# Last Stop: play-test review (eighth map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 16, images: 21)

## How this run was done
- **Setup:**
  - TestLock went from nil to "R".
  - Started Play. The first Client `Party:FireServer("Solo","LastStop")` timed out with the session still in Lobby. The second call reached `GameState` Playing.
  - Server: DevGod on, FireRateMult 0.001, Reserve 0, `Open` set on every Zone model.
  - Every part under `Door_*` / `Debris_*` / `Shutter_*`, plus each `Buy_*` part, was sunk 60 with CanCollide and CanQuery off (154 parts).
  - Zombies were cleared every 0.2 s and health was refilled to 1e6.
- **Client:**
  - Every ScreenGui was off and the arms were hidden.
  - A BindToRenderStep pinned the camera at root + 1.6. Yaw 0 = S (-Z), 90 = W, 180 = N, 270 = E.
  - A wall-clock icon shows at the bottom centre of every image. It stays fixed on screen at every yaw, so it is a client HUD/camera artefact, not map geometry. Ignore it.
- **Walking:** `Humanoid:MoveTo` only, with a 7 s timeout per waypoint. No teleports and no Edit-mode captures.
- **Sweeps (server, read-only):**
  - float/sunk sweep on 172 small leaf models (5 rays each);
  - wall-gap rays on posters, flyers, clipboards and the PowerLever;
  - ground-layer stack rays on `Static_Ground_0` along the south verge;
  - GetPartsInPart on `MotelUnit_0_open_s1`;
  - part dump of `VendPair`;
  - collider probe at the stair-A landing.
- **Diagnostic:** in my own Play session only, I set client-local LocalTransparencyModifier on the ground layers C7 and C6 in turn, to find which layer renders the verge. Both were restored, and nothing persists.
- **Cleanup:** I unbound the camera, stopped the server loop, stopped my own Play and set TestLock back to nil.
- **Deviations:**
  - The Z5 wash interior stop (39,43) was not reached, because the back lot leads to the wash end wall. The Z5 stop is the back lot.
  - E2/E3 were not tested (Lane B).

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_S | shop (1.4,26.6) S, front door + windows | 1795422833482-01xiqa |
| Z1_S1_N | shop N, Hornet + coolers + spill | 1795422837650-wdfttf |
| Z2_S1_W | garage (-39.3,12.2) W, Breacher + planks | 1795422852730-fhyhec |
| Z2_stuck_S | (-40.9,7.4) wedged against Lift_car (waypoint error) | 1795422916693-j91hck |
| Z3_S1_S | forecourt (-32,-24) S, barricade + pines | 1795422938061-w8ays0 |
| D_south_treeline | road (9.8,-57.3) S, shoulder + verge + tree line | 1795422948742-gy7phx |
| D_south_verge_down | same, 35 deg down | 1795422953612-c5fkre |
| Z3_S3_shoulderE | shoulder (10,-65.2) E, 10 deg down | 1795422976642-kgobgw |
| D_south_verge_SW | road (19.5,-57.5) SSW | 1795423408558-z2fise |
| D_diag_C7_hidden | same, C7 hidden locally: the verge turns to terrain grass | 1795423413442-5bt2pw |
| D_diag_C6_hidden | same, C6 hidden locally: no change, still maroon | 1795423419341-82oh6d |
| Z4_S1_N | diner (53.3,-24) N, counter | 1795423033640-y79hfj |
| Z6_G1_S_landing | stair-A landing (88.3,13,-13.1) S, 25 deg down | 1795423058439-vmy1yp |
| Z6_G1_S_drop | landing (88.2,13,-12) S, 40 deg down | 1795423133387-qlr8gr |
| Z6_G2_W | gallery (122.1,13,-12.7) W | 1795423144768-xsozk0 |
| Z6_C7_opendoor | courtyard (121,3.1,-8.5) S, open unit | 1795423181484-7mgnwu |
| Z6_C7_opendoor_close | (125.6,3.1,-10.8) S-SW, 20 deg down | 1795423199767-1bwgeq |
| Z6_C6_S_vend | (133.1,3.1,-7.4) S, VendPair | 1795423208100-z00ptb |
| Z6_C6_vend_down | same, 30 deg down | 1795423233665-m9sd1d |
| Z7_S1_NW | drive-in (106.8,73.7) NW | 1795423249198-2qu1ny |
| Z5_B2_W | back lot (40.7,59.8) W, burnt sedan + shop back door | 1795423301730-i1lcl1 |

## Re-checked from review 7
- **Stair-A landing collider: FIXED.**
  - `Structure.Colliders.Wall118` is 7.2 x 10 x 0.8 at (87.5,15,-16.6), CanCollide on.
  - MoveTo south to (88.2,13,-19.6), (86.7,3,-23.8), (85,13,-18) and (90.5,13,-18) all stop at z -15.7.
  - West to (82,13,-19) stops at x 85.3. East to (93,13,-19) stops at x 92.7.
  - A jump toward z -22 lands back at (88.2,13,-15.6).
  - The landing reads as a dead end against the wall with the AC unit (Z6_G1_S_drop). The gallery still walks clean to (122.1,13,-12.7).
- **Open motel door: FIXED.**
  - The leaf is about 15 deg ajar over a black gap. There is no fake room and no beige patch, and the leaf sits on the threshold step (Z6_C7_opendoor, Z6_C7_opendoor_close).
  - Minor: the leaf still swings OUT toward the walkway.
- **Gravel shoulder: FIXED.**
  - The z -64..-68 strip is `Static_Ground_0_C4`, Concrete (0.44,0.44,0.44), and reads as a clear grey band at eye level (Z3_S3_shoulderE, D_south_verge_SW).
- **Tree-line verge: NOT fixed** (see Z3).
- **Snack machine: NOT fixed** (see Z6).

## Findings

### Z1 Shop: PASS (minor only)
- I saw nothing new. The review-6/7 minors are unchanged (Z1_S1_S, Z1_S1_N).

### Z2 Garage: PASS (minor only)
- The Breacher board, planks and graffiti are fine (Z2_S1_W). The dark tyre stacks and near-black roof are unchanged (minor).
- Waypoint error, not a finding: `Lift_car` blocks x -42..-30, z -2..14. Walk around it via x -47.

### Z3 Forecourt + road: FAIL
- [D2/D1] (x -100..175, z -68..-76, y 0) **The tree-line verge renders dark maroon-black, not grey gravel.**
  - Between the new grey shoulder and the pines, the ground reads as a near-black purple-maroon band at eye level (D_south_treeline, D_south_verge_SW, Z3_S3_shoulderE).
  - The rendered surface there is `Static_Ground_0_C7`: Concrete, Color (0.44,0.33,0.33), a red-brown that the blue night light turns maroon.
  - Diagnostic:
    - hiding C7 locally exposes Terrain grass under it (D_diag_C7_hidden);
    - hiding C6, the intended grey (0.33,0.33,0.33), changes nothing (D_diag_C6_hidden).
    - So the verge faces were not moved to a grey layer in the re-upload.
  - Collision rays find coplanar C6 and C7 hulls at y 0.000 across the whole verge. Convex hulls are not proof of render overlap, but if both meshes really carry those faces, it is a latent z-fight (B4).
  - Fix:
    - re-assign the verge faces (z -68 to the tree line) to the grey gravel layer, or recolour C7 to about (0.42,0.40,0.36) Ground/Pebble if C7 only covers verge and outskirts;
    - remove the duplicate C6/C7 faces so only one layer exists at y 0.
  - img D_south_treeline, D_south_verge_SW, D_diag_C7_hidden, D_diag_C6_hidden
- [C1] minor: the bushes are green but still faceted rock shapes (D_south_treeline).
- (note) The `Fence002` collider (144 x 24 x 2 at z -69.3, invisible) keeps players off the verge, so this is only a visual issue.

### Z4 Diner: PASS (minor only)
- The minors are unchanged: the menu board is a black panel with blank stripes, and the dining room is still pristine (Z4_S1_N).

### Z5 Car wash + back lot: PASS (minor only)
- The back lot is unchanged and fine (Z5_B2_W).

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [C1/C2] (135.5,3.2,-12.6) `VendPair`, right-hand snack machine: **the interior light and products are still invisible.**
  - At 5 studs, the front reads exactly as in review 7: five flat dark-red panels separated by light shelf lips. No light strip, no glow and no products (Z6_C6_S_vend, Z6_C6_vend_down).
  - Cause, from the part dump:
    - `VendPair_Glow_cooler` (Neon, (0.89,0.96,1.00), 2.2 x 3.73 x 0.04) sits at z -12.62, with its front at about -12.60;
    - `VendPair_Glow_tube` sits at z -12.75;
    - the red front `VendPair_C7` (Plastic (0.55,0.11,0.11), 2.80 deep, centred at z -14.00) has its front face at about -12.60. That is the same plane as or in front of the glow, so the glow is buried or z-fighting behind the red panel.
    - There are no product parts in the right machine.
  - Fix:
    - cut the C7 front into a frame (an open window over x 134.7..137) or move the glow 0.05 in front of C7;
    - put 4-5 rows of coloured snack packs behind a SmoothPlastic 0.6-transparency pane (not Glass).
  - img Z6_C6_S_vend, Z6_C6_vend_down
- [B2] minor: the ajar motel door leaf swings outward onto the walkway (real motel doors swing in) (Z6_C7_opendoor).
- [C2] minor: the motel unit windows are still flat opaque teal panels (Z6_C7_opendoor_close, Z6_G2_W).
- PASS:
  - the stair-A landing is sealed;
  - the gallery walk;
  - stair A up and down;
  - the south walkway (93,-4) -> (121,-8.5);
  - the east deck via x 134 -> (134,30) -> (118,40) -> the drive-in opening (109,45..52).

### Z7 Drive-in: PASS (minor only)
- The minors are unchanged: the hut is a closed shutter and the condiment table is a plain box (Z7_S1_NW).

### World
- [A1] minor, outskirts only: bushes on Terrain still float 0.08-0.50 or sink 0.19-0.29.
  - Worst: (-27.6,83.3) 0.50, (-84.1,-1.4) 0.39, (356.6,-50.1) 0.41, (-36.2,84.5) 0.34.
  - None of them is in a walk lane. Fix: raycast-snap the bush pivots.
- [A3] minor/borderline: `Flyers_s3` at (77.4,5.1,-6.7) is 0.07 off its wall (limit 0.05).
- Wall items: Poster_s1/s2/s5 are at a 0.03 gap. Clipboards and the other flyers report negative gaps (rays start inside their wall). I saw nothing off-wall in the images.

### E Weapons + feel
- E1: the Hornet and Breacher boards are flush and readable (Z1_S1_N, Z2_S1_W). PASS.
- E2/E3: not tested.

### Accepted limitations (note only)
- Chain-link X lattice; mitter curtain height.

## BLOCKED routes
- **Hard blocks:** none.
- **The stair-A landing drop is closed.**
- **Waypoint errors, not findings:**
  - `Lift_car` in the garage (-40,7);
  - the garage south wall at (-45,-11); exit via the shutter at x -36;
  - the diner south wall at z -39 (the door is on the west wall, (40,-24));
  - the drive-in interior near (76.5,69.5) on a straight line to the gate (walk via (63,66) -> (58.8,64.7));
  - the wash end wall at (39.6,51);
  - (30,58) in the back lot.
