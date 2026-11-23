# Last Stop: play-test review (ninth map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 9, images: 14)

## How this run was done
- **Setup:**
  - TestLock went from nil to "R".
  - Started Play. The first Client `Party:FireServer("Solo","LastStop")` call timed out the MCP link while the session stayed in Lobby. A second call reached `GameState` Playing within 1 s.
  - Server: DevGod on, FireRateMult 0.001, Reserve 0, `Open` set on all 26 Zone models.
  - Every part under `Door_*` / `Debris_*` / `Shutter_*` / `Buy_*` was sunk 60 with CanCollide and CanQuery off (130 parts).
  - A loop refilled health to 1e6. No zombies spawned during the run.
- **Client:**
  - Every ScreenGui was off and the viewmodel was hidden.
  - A BindToRenderStep pinned the camera at root + 1.6. Yaw 0 = S (-Z), 90 = W, 180 = N, 270 = E.
  - The wall-clock icon at the bottom centre of every image is a fixed-on-screen artefact. Ignore it.
- **Walking:** `Humanoid:MoveTo` only, with a 7 s timeout per waypoint. No teleports and no Edit-mode captures.
  - Route: shop -> forecourt -> road -> diner (west door) -> Door_Motel (80,-30) -> motel south walkway -> VendPair -> east deck -> drive-in -> gate -> back lot -> shop back door -> shop -> Door_Garage -> garage.
- **Sweeps (server, read-only):**
  - a ground-layer stack ray grid on the south verge (x -100..175 step 25, z -66/-70/-74/-80/-88, 60 points);
  - a VendPair part dump;
  - a float/sunk sweep on 111 small leaf models (Spill/Bush/Can/Bin/Chair/Cone/Tire/Barrel/Box/Bottle/Debris/Trash).
- **Diagnostic:** in my own Play session only, I set client-local LocalTransparencyModifier on `VendPair_C7`, then on `VendPair_C5`, to find which layer is the red front. Both were restored.
- **Cleanup:** I unbound the camera, stopped the server loop, stopped my own Play and set TestLock back to nil.
- **Not tested:** E2/E3 (Lane B).

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_S | shop (2.1,27) S, front door + windows | 1795424010635-fftxea |
| Z1_S1_N | shop N, Hornet + coolers + spill | 1795424014086-ng872b |
| Z3_road_S | road (9.8,-56.2) S, eye level, verge + tree line | 1795424036133-hjnf8a |
| Z3_road_S_down | same, 35 deg down | 1795424039450-p0zt69 |
| Z3_verge_SSE | road (18.8,-57.4) SSE, 10 deg down | 1795424045616-dpq46t |
| Z4_S1_N | diner (52.4,-24) N, counter | 1795424156329-ilxp1q |
| Z6_vend_front | (133.7,3.1,-7.5) S, VendPair, 10 deg down | 1795424210377-r1ola3 |
| Z6_vend_diag_C7hidden | same, C7 hidden locally: the LEFT machine body disappears | 1795424225577-m9zej7 |
| Z6_vend_diag_C5hidden | same, C5 hidden locally: stock, shelves and light lips appear | 1795424229976-n9kuii |
| Z6_vend_down | same, 35 deg down | 1795424237575-mdpd7q |
| Z6_vend_N | same, N, walkway + pool + barricades | 1795424243041-2m3ne6 |
| Z7_S1_NW | drive-in (106.9,72.8) NW, screen + hut | 1795424256492-6e0kf5 |
| Z5_B2_W | back lot (41.2,59.8) W, burnt sedan + shop back door | 1795424270341-5cci8t |
| Z2_S1_W | garage (-38.1,16.4) W, Breacher + planks | 1795424294089-p5q06u |

## Re-checked from review 8
- **Z3 tree-line verge: FIXED.**
  - From eye height on the road facing S, the strip between the shoulder and the pines is one continuous dark grey, the same as the shoulder. There is no maroon band (Z3_road_S, Z3_road_S_down, Z3_verge_SSE).
  - Ray grid: `Static_Ground_0_C7` no longer appears anywhere in the verge. The top hit is `Static_Ground_0_C4` (Concrete 0.44 grey) at 27/60 points, and C4 or C2 at the rest.
  - (note) The collision hulls of C2 (Concrete (0.44,0.44,0.33)) and C4 are coplanar at y 0 on about 30 of the 60 points. The images show no z-fight or colour flicker, and convex hulls are not proof of render overlap, so this is a note, not a finding.
- **Z6 snack machine: NOT fixed** (see Z6). The hollow cabinet and the stock now exist, but the front pane renders opaque.

## Findings

### Z1 Shop: PASS (minor only)
- Unchanged from review 8 (Z1_S1_S, Z1_S1_N).

### Z2 Garage: PASS (minor only)
- The Breacher board, planks and graffiti are fine (Z2_S1_W). The dark tyre stacks and near-black roof are unchanged (minor).

### Z3 Forecourt + road: PASS (minor only)
- The verge is fixed (see above).
- [C1] minor: the bushes along the verge are still faceted rock-like shapes (Z3_road_S).

### Z4 Diner: PASS (minor only)
- Unchanged: the menu board is a black panel with blank stripes, and the dining room is pristine (Z4_S1_N).

### Z5 Car wash + back lot: PASS (minor only)
- Unchanged and fine (Z5_B2_W).

### Z6 Motel: FAIL
- [C1/C2] (135.5,3.2,-12.6) `VendPair`, right-hand snack machine: **the window still reads as five flat opaque dark-red panels.** No products and no light are visible at 5 studs (Z6_vend_front, Z6_vend_down).
  - Cause: the window pane is `VendPair_C5`. It is a MeshPart, Plastic, Color (0.44,0.11,0.11), **Transparency 0**, and its bbox (6.73 x 6.03 x 2.84) covers both machines.
  - Hiding C5 locally shows that everything behind it is already built: a black hollow interior, 5 shelves with lit lips, a white light strip at the top, and colourful snack boxes, bags and cans on every shelf (Z6_vend_diag_C5hidden). The products are good, so the only thing left is to make the pane see-through.
  - `VendPair_C7` (Plastic (0.55,0.11,0.11)) is the left machine's red body, not the pane (Z6_vend_diag_C7hidden).
  - There is no separate Glass/pane part in the model: the 12 parts are C0-C7, Glow_cooler, Glow_label, Glow_print and Glow_tube.
  - Fix:
    - split the pane faces out of C5 into their own part, `VendPair_Pane`, with SmoothPlastic or Glass, a light tint (about (0.75,0.85,0.9)) and Transparency 0.6-0.7. Leave C5 for any other dark-red faces.
    - Or, if C5 only holds the pane faces, set C5 Transparency 0.65, recolour it to a light glass tint and add Reflectance 0.1.
    - Optional C2: one crack decal on the pane.
  - img Z6_vend_front, Z6_vend_down, Z6_vend_diag_C5hidden
- [B2] minor: the ajar motel door leaf swings outward (carried over).
- [C2] minor: the motel unit windows are flat teal panels (carried over).
- PASS:
  - Door_Motel (80,-30) -> walkway (93,-4) -> (121,-8.5) -> VendPair;
  - the east deck (134,10) -> (134,30) -> (118,40) -> the drive-in opening (109,48..56). All were reached in 1.7 s or less.

### Z7 Drive-in: PASS (minor only)
- Unchanged: the hut is a closed shutter and the condiment table is a plain box (Z7_S1_NW).

### World
- [A1] minor, outskirts only: bushes on Terrain float 0.17-0.88 or sink 0.23-0.29.
  - Worst: (-27.6,83.3) 0.88, (-84.1,-1.4) 0.79, (-36.2,84.5) 0.71, (18.0,83.1) 0.52, (-263.8,-28.3) 0.50, (356.6,-50.1) 0.45. This is slightly worse than review 8 (max 0.50), probably because of the ground re-upload.
  - None of them is in a walk lane, but (-27.6,83.3), (-36.2,84.5) and (18,83.1) sit just past the back-lot fence and can be seen from Z5.
  - Fix: raycast-snap the bush pivots to the Terrain, sinking them 0.1.
- The TrashCans at (63.2,74.2) and (85,75) are at a 0.05 gap, which is on the limit. OK.

### E Weapons + feel
- E1: the Hornet and Breacher boards are flush and readable (Z1_S1_N, Z2_S1_W). PASS.
- E2/E3: not tested.

### Accepted limitations (note only)
- Chain-link X lattice; mitter curtain height.

## BLOCKED routes
- **Hard blocks:** none.
- **Waypoint errors, not findings:**
  - the forecourt (1.4,-13.6) on a straight line from the shop door to (0,-18): it went round within 7 s and the next waypoint was reached;
  - the road east end at (78,-41): the `Fence004` / `Wall051` boundary. The motel is entered through Door_Motel (80,-30) from the diner;
  - the diner north wall at (46,-1.7) and the east wall at (78.5,-19);
  - the shop back door threshold (21.7,49.5): it stopped 1.6 short, and the next waypoint was reached.
