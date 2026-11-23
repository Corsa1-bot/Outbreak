# Last Stop: play-test review (seventh map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 24, images: 38)

## How this run was done
- **Setup:** TestLock nil -> "R".
  - Started Play. Client `Remotes.Party:FireServer("Solo","LastStop")` -> GameState Playing. (The first call timed out with the session still in Lobby; the second call worked.)
  - Server: `DevGod` and FireRateMult 0.001 on the player; Reserve 0.
  - Every Zone model got `Open`. Every part under a `Door_*` / `Debris_*` / `Shutter_*` model, plus each `Buy_*` part, was sunk 60 with CanCollide and CanQuery off (130 parts).
  - Zombies were cleared every 0.2 s and health refilled to 1e6.
- **Client:** every ScreenGui was off and the viewmodel was hidden. A BindToRenderStep pinned the camera at root + 1.6, with yaw/pitch driven by player attrs (yaw 0 = S, 90 = W, 180 = N, 270 = E).
- **Walking:** `Humanoid:MoveTo` only, with a 5-7 s timeout per waypoint and root Y logged. No teleports and no Edit-mode captures.
- **Sweeps (server, read-only):**
  - feet rays on every changed model (BarrierBrace x16, Chainlink4_np, Stair10 / Stair10_v001, all Sawhorses, VendPair, MotelUnit_0_open_s1);
  - stair underside profile;
  - GetPartsInPart on the changed models;
  - Lane fence vs `Window_4_3`;
  - ground under the south verge (z -60..-76);
  - loose-prop float sweep (186 props, 5 rays each);
  - east-deck clearance around the pool props;
  - gallery-landing drop probe.
- **Cleanup:** I stopped my own Play and set TestLock back to nil.
- **Deviations:**
  - I did not repeat the power test; it passed in review 6 and nothing in the power system changed.
  - E2/E3 were not tested (Lane B).
  - Outdoor and pool stops have 1-3 targeted views; the shop stop has 4.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_S | shop centre (2,27) S, front door + windows | 1795421299294-97fj4c |
| Z1_S1_W | shop centre W, gondola + spill | 1795421305061-1xkwsg |
| Z1_S1_N | shop centre N, Hornet + coolers | 1795421309043-azevp5 |
| Z1_S1_E | shop centre E, checkout | 1795421313361-5yh20j |
| Z2_S1_N | garage under lift (-39.7,6.4) N | 1795421339591-v5307a |
| Z2_S1_W | garage (-46,16) W, Breacher + planks | 1795421347590-udlmsu |
| Z3_S1_S | (-30,-26) S, barricade + green pines | 1795421357323-5wqjd0 |
| D_south_treeline | road (10,-58) S, tree line + shoulder | 1795421368805-9u4pft |
| D_south_verge_down | road (10,-58) S, 30 deg down | 1795421373474-dzm8rd |
| Z3_S3_roadE | road (10,-58) E | 1795421440004-u4m746 |
| Z3_S2_N | forecourt (0,-5) N, shop front | 1795421939983-7a24i1 |
| Z4_S1_N | diner (54,-24) N, counter | 1795421491418-oddwxn |
| Z4_S3_N_win43 | diner (46.7,-18.5) N, Window_4_3 frame | 1795421509284-dpuigd |
| Z4_S1_SW | diner (59.4,-25.7) SW, booths + door | 1795421519568-u0fn6t |
| Z6_L1_N | laundromat door (91.5,-22.7) N | 1795421543149-qdixqx |
| Z6_G0_stairA_foot | (91.4,-13) NW, fence by the laundromat wall | 1795421562733-4a6v7p |
| Z6_G0_stairA_side | (92.6,-7.1) | 1795421573149-ye06qf |
| Z6_G0_stairA_side2 | (95.6,-2.7) NW, stair A foot on the deck | 1795421579616-hfncn4 |
| Z6_C3_N | west deck (91.8,7.2) N, Sawhorse_s2 on deck | 1795421592013-hkt2qv |
| Z6_C4_SE | (91.6,32.6) S, pool + sawhorses | 1795421602331-1xssz5 |
| Z6_C5_S | (123.3,27.8) S, east deck | 1795421625880-nplshm |
| Z6_C6_S_courtyard | (127,14) S, courtyard | 1795421647346-28nijy |
| Z6_C6_S_vend | (131.2,-3.3) S, VendPair + open door | 1795421677228-80gzlo |
| Z6_C7_opendoor | (121.7,-8.6) S, open motel unit | 1795421690995-jqwm4b |
| Z6_C7_opendoor_close | (126.3,-11.1) S, open doorway close | 1795421715642-vlch4k |
| Z6_C8_stairB | (128,32) N, stair B | 1795421759558-ruh0ob |
| Z6_C8_stairB_foot | (122.8,33.7) NE, stair B + bin | 1795421775890-zfnnh9 |
| Z6_G1_N_stairdown | stair A top (88.5,12.6,-9.5) N | 1795421838254-2mnz67 |
| Z6_G1_NW_roof | stair A top NW, storeroom roof end | 1795421855237-yedsy3 |
| Z6_G2_W | gallery (122.9,13,-12.7) W | 1795421864586-1p2wd0 |
| Z6_G1_S_landing | stair A top S, 25 deg down | 1795422036280-fgpz73 |
| Z6_G1_S_drop | landing (88.4,13,-14.1) S, 40 deg down: the wall you walk through | 1795422139826-nuq02s |
| Z6_G1_inwall_N | landing (88.3,13,-16.1) N, standing past the wall line | 1795422150341-bvpk6i |
| Z6_L2_UN_hole | laundromat (86.1,3,-27.3) N, 30 deg up, where you land | 1795422076411-rv0rcy |
| Z7_S2_chainlink4np | (88,50.8) at the Chainlink4_np corner, 30 deg down | 1795421794176-79lutc |
| Z7_S1_NW | drive-in (106.7,74.4) NW | 1795421820888-1hcc5m |
| Z5_S1_S | wash (39,43) S, brushes | 1795421951451-cdvhej |
| Z5_B2_W | back lot (40,59.6) W, burnt sedan + shop back door | 1795421959434-yr6n2g |

## Re-checked from review 6: fixed
- **Pines:**
  - The south pines are true green, with G > B. Every tier reads as green at eye level (Z3_S1_S, D_south_treeline, Z3_S3_roadE).
  - The bushes are green, but they still read as faceted low-poly rocks (minor).
- **BarrierBrace (-60.6/78.6, -45.6):** gap 0.00 on `Static_Ground_0_C5`. All 16 braces are within -0.13..0.00. PASS.
- **Lane fence vs Window_4_3:**
  - `Chainlink11` (x 47.6, z -5.45..5.95) no longer touches `WinFrame_diner`. Its only overlap is the T-joint with `Chainlink10`.
  - The frame is clean from inside the diner (Z4_S3_N_win43). PASS.
- **Chainlink4_np (84,48):**
  - Rails sit 0.05 / 0.10 / 0.05 above `Static_Ground_0_C2`, which is within 0.10.
  - At eye level and looking 30 deg down, the bottom rail reads as on the ground (Z7_S2_chainlink4np).
  - PASS, borderline: one rail is 0.05 over the 0.05 threshold. Sink it 0.1 if you touch it again.
- **Pool sawhorses:** all 5 have every leg on `Static_Pool_0_C0` (sunk 0.09-0.12, under the 0.15 limit). None touches the coping (Z6_C3_N, Z6_C4_SE, Z6_C5_S). PASS.
- **Stair A/B:**
  - The Stair10 underside profile reaches 0.43 at the last 1-stud station before the foot. `Stair10_C4` bottom = deck (0.10).
  - The foot visibly meets the deck (Z6_G0_stairA_side2).
  - Walked up stair A to the gallery: root y 3.2 -> 6.8 -> 12.6 -> 13.0, no hitch at the top.
  - PASS.
- **Diner storeroom pane:** not separately inspected; nothing visible was wrong.
- **VendPair:** rebuilt. The left machine has a burger picture panel, a button column, a coin slot and a logo band. Partly fixed: see Z6.
- **Open motel door:** it now has a frame, a leaf and a dark room. Partly fixed: see Z6.

## Findings

### Z1 Shop: PASS (minor only)
- Unchanged minors from review 6:
  - poster-art end-cap headers;
  - black counter recesses on `Checkout_s5` (Z1_S1_E);
  - `ConvexMirror` black blob (Z1_S1_W);
  - baseboard breaks under the windows (Z1_S1_S).
- I saw nothing new.

### Z2 Garage: PASS (minor only)
- [D2] minor: the tyre stacks are still black blobs and the roof is near-black (Z2_S1_N).
- The Breacher board, planks and graffiti are fine (Z2_S1_W).

### Z3 Forecourt + road: FAIL
- [D2/D1] (x -60..80, z -64..-76) **The south shoulder still reads near-black.**
  - The asphalt now ends at z -64 and the lane line sits at -62.5. That part is fine.
  - The new "gravel shoulder" is `Static_Ground_0_C1`: Material Ground, Color (0.33,0.33,0.22). It is the same part and colour as the forest floor behind it.
  - At eye level, everything from the road edge to the tree line renders as a near-black band. The faint grain is only visible looking down (D_south_verge_down).
  - From the road looking east (Z3_S3_roadE), a thin grey edge shows, then black.
  - Fix:
    - make the shoulder its own strip, z -64..-68, in Pebble/Slate or Ground at about (0.50,0.47,0.40);
    - lift C1 (the forest floor) to about (0.40,0.38,0.30), or give it a Grass/LeafyGrass tint;
    - or add a low-range lamp pool on the verge.
  - img D_south_treeline, D_south_verge_down, Z3_S3_roadE
- [C1] minor: the bushes are now green but still faceted rock shapes (D_south_treeline).
- [D2] minor: the exterior plank boards on the shop front are pure black (Z3_S2_N).
- (unverified) the blue car on the road south of (-30,-26) shows a white hexagon on its side (Z3_S1_S). It is probably a hubcap; check that the wheel isn't missing.

### Z4 Diner: PASS (minor only)
- The Window_4_3 fence clip is fixed (see above).
- [C5] minor: the dining room is still pristine (Z4_S1_SW).
- [C1] minor: the menu board is still a black panel with blank stripes (Z4_S1_N).

### Z5 Car wash + back lot: PASS (minor only)
- Unchanged minors from review 6: the brush-ring banding, the black nozzles and drains, the flat north end wall, and the burnt sedan's trim (Z5_S1_S, Z5_B2_W).

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [B1/B3/D3] (84..91, 13, -14..-17) **You can walk off the stair-A landing and fall into the laundromat.**
  - From the top of stair A (88.5,13,-10), walking south: (88.2,13,-15.6) -> (87.5,10.2,-19.6) -> (86.7,2.9,-23.8). The player falls 10 studs and lands inside the laundromat at (86.1,3,-27.3). I reproduced it twice.
  - The upper floor slab ends at z about -17. From there, rays fall to the laundromat floor (y 0).
  - A beige wall renders south of the landing (Z6_G1_S_drop), but it has no collision or ray hit. I found no small part there. It must be part of a big Static mesh whose convex decomposition dropped the wall.
  - Laundromat collider `Wall076` stops at y 10.
  - It lets players drop off the route, and zombies may path the same way.
  - This was not seen in review 6, which only looked east from this landing.
  - Fix: add an invisible collider in `Structure.Colliders`: a Part 7 x 10 x 1 at (87.5,15,-16.5), from x 84 to 91, y 10 to 20. Or close the wall with a real Part.
  - img Z6_G1_S_landing, Z6_G1_S_drop, Z6_G1_inwall_N, Z6_L2_UN_hole
- [B2/B4/D2] (124..128, 3.5, -15.2) **The open door on `MotelUnit_0_open_s1` leads to a flat black wall, not a room.**
  - The "room" is `_C2`: Rubber (0.11,0.11,0.11), 1.6 deep, placed right behind the frame. Up close it is a pure-black slab.
  - A beige rectangle pokes through it at head height. It is the C6/C1 plaster at the same depth, which shows as z-fighting or poke-through.
  - The doorway is not walkable: MoveTo stops at (126.8,-11.9).
  - The leaf swings outward onto the walkway; motel doors swing in.
  - Fix:
    - give it a real 6-8 deep dark room: floor, unlit back wall at (0.15,0.14,0.13), a bed or chair silhouette, and the leaf swung in about 70 degrees;
    - or close the door and only crack it 15 degrees;
    - either way, remove the beige patch.
  - img Z6_C7_opendoor, Z6_C7_opendoor_close, Z6_C6_S_vend
- [C1/C2] (135.5,3.2,-14) `VendPair`, right-hand machine: the glass front reads as an empty dark-red panel with 5 shelf lines. No products are visible from 6 studs.
  - The left machine is good.
  - The products may be hidden behind Glass material, which renders opaque at test quality (studio-mcp.md).
  - Fix: use SmoothPlastic at 0.6 transparency instead of Glass, or put the products in front of the pane, and give them colour.
  - img Z6_C6_S_vend
- [C1] minor: the storeroom roof fascia end shows a pale light-blue end cap from the stair-A top (Z6_G1_NW_roof).
- [C2] minor: the motel unit windows are still flat opaque panels (Z6_C7_opendoor, Z6_G2_W).
- [C1] minor: `Window_6_3` is still a tall black frame in the west fence (Z6_C3_N).
- PASS:
  - The sawhorses are on the deck.
  - Stairs A and B meet the deck.
  - The gallery walks from (88.8,13,-11.3) to (122.9,13,-12.7) clean.
  - The east deck walks via x 134; `Sawhorse_s1` (126.9,7) and `Lounger_s2` leave about 5.6-10 clear.
  - The west deck walks clean.

### Z7 Drive-in: PASS (minor only)
- `Chainlink4_np` is fixed (see above).
- [A1] minor: `TrashCan_s1` at (63.2,74.2) and (85,75) still float 0.05 (borderline).
- [C3/C1] minor: the hut is still a closed shutter, and the condiment table is a plain box (Z7_S1_NW).
- (note) Two loose wheel stops lie near the blood pool by the picnic table. That reads as intentional.

### World
- [A1] minor, outskirts only: the bushes on Terrain float 0.3-0.45 at:
  - (-27.6,83.3), (-36.2,84.5), (-84.1,-1.4), (-28.2,-110.8), (356.6,-50.1), (99.4,141.6);
  - and sink up to 0.59 elsewhere.
  - None of them is in a walk lane. The closest are behind the back-lot fence (z 83).
  - Fix: raycast-snap the bush pivots to the terrain.
- [D1] minor: the west lot is unchanged (not re-shot).

### E Weapons + feel
- E1: the Hornet and Breacher boards are flush and readable (Z1_S1_N, Z2_S1_W). PASS.
- E2/E3: not tested.

## BLOCKED routes
- **Hard blocks:** none.
- **Off-route drop (a finding, see Z6):** the stair-A landing south edge drops into the laundromat.
- **Waypoint errors, not findings:**
  - the shop centre to (-17.4,38) line crosses a gondola;
  - the lift post (-40,7);
  - the roadside car at (25,-41);
  - the laundromat door jamb at (93,-20);
  - `Sawhorse_s1` at (126.9,7) on a straight east-deck line (walked around at x 134);
  - `VendPair` at (128.3,-12.2);
  - the wheelie bin at (128,34);
  - the drive-in/pool fence at z 48 (the opening is at x 109);
  - the diner counter at (45.7,-17.9).
