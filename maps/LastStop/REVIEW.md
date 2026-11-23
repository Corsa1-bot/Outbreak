# Last Stop: play-test review (eleventh map review)

MAP: Last Stop  VERDICT: PASS  (zones walked: 7/7, stops: 9, images: 11)

## How this run was done
- **Setup:**
  - TestLock went from nil to "R".
  - Started Play. The Client `Party:FireServer("Solo","LastStop")` call reached `GameState` Playing.
  - Server: DevGod on, FireRateMult 0.001, Reserve 0, `Open` set on all 26 Zone models.
  - Every part under `Door_*` / `Debris_*` / `Shutter_*` / `Buy_*` was sunk 60 with CanCollide and CanQuery off (121 parts).
  - A server loop kept health at 1e6 and removed every non-player Humanoid model.
- **Client:**
  - Every ScreenGui was off and the character and viewmodel were hidden.
  - A BindToRenderStep pinned the camera at root + 1.6. Yaw 0 = S (-Z), 90 = W, 180 = N, 270 = E.
- **Walking:** `Humanoid:MoveTo` only, with a 6 s timeout per waypoint. No teleports and no Edit-mode captures.
  - Route: shop -> Door_Garage -> garage -> shop -> forecourt -> road -> Door_Diner -> diner -> Door_Motel -> laundry -> courtyard -> stair A (up, landing, down) -> under the south gallery -> stair A -> south gallery -> east gallery -> stair B -> drive-in opening -> drive-in -> gate pocket -> back lot.
- **Sweeps (server, read-only):**
  - stair A ray grid (x 85.9-91.1, z -8.5..-12.5) without `Colliders`, plus upward rays from the ground at z -9.8/-10.4/-11;
  - bush check on all 93 Bush models: oriented bottom plane of the bush (C0+C1 in the bush's own tilted frame), 5 samples (centre + 4 at 35% extent), rays filtered to Terrain + Static_Ground/Pool/Floors only;
  - float/sunk check on 82 small leaf models (Spill/Can/Bin/Chair/Cone/Tire/Barrel/Box/Bottle/Trash/Shard/Flyer/Paper/Sawhorse/Barrier/Bag/Cart);
  - a wall-gap check on the Flyers.
- **Cleanup:** I unbound the camera, stopped the server loop, stopped my own Play and set TestLock back to nil.
- **Not tested:** E2/E3 (Lane B).

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_N | shop (2.9,26.3) N, Hornet + coolers | 1795426007206-sco0qp |
| Z2_S1_W | garage (-35.2,17.3) W, Breacher + both windows | 1795426022870-cwgyzk |
| Z3_stuck_S | forecourt (5.1,-23.1) S, road + burning wreck | 1795426050235-b1h5bv |
| Z3_road_S | road (9.5,-53.9) S, verge + bushes + pines | 1795426063385-00whlt |
| Z4_S1_N | diner (50,-24) N, counter | 1795426078052-9vo2s8 |
| Z6_stairA_bottom_S_up | stair A foot (89,7.6) S, 15 deg up | 1795426112419-4u654n |
| Z6_landingA_Ndown | stair-A landing (88.5,13,-11.6) N, 40 deg down | 1795426125067-0k9ug5 |
| Z6_landingA_seam | cam (88.5,14.6,-12.8) N, 65 deg down, plate between tread and gallery | 1795426130366-iwg67u |
| Z6_stairA_below | ground (92.5,3.1,-6.7) looking up at (88.5,9.6,-10.4) | 1795426160865-kmrwpf |
| Z7_S1_NW | drive-in (107.1,70.8) NW, screen + hut | 1795426238529-ic2mya |
| Z5_backlot_N_bushes | back lot (15.2,64.4) N past the fence | 1795426266662-k2gb6f |

## Re-checked from review 10
- **Z6 stair A top gap: FIXED.**
  - `Static_Floors_0_C4` (Metal, 4.7 x 0.4 x 1.5, at (88.5,9.8,-10.4), top y 10) fills z -11.15..-9.65 over x 86.15..90.85.
  - Without `Colliders`, every ray from z -9.75 to -11.0 across the stair width hits the plate at y 10.00. Upward rays from the ground hit its underside at 9.6. The ground does not show through anywhere across the stair width. Outside x 86.15/90.85 is the open air past the stair handrails, as at stair B.
  - The step is tread 9.6 -> plate 10.0 (0.4, a normal step), and the climb took 0.3-0.7 s per leg.
  - Seen from the landing (Z6_landingA_Ndown, Z6_landingA_seam), the plate reads as a solid grey step-off with no dark band. Seen from below (Z6_stairA_below), the plate's underside closes the space between the top tread and the gallery slab. The only sky that shows is between the open-riser treads, which is normal.
- **Bushes: FIXED.** All 93 bushes were checked; none float and none are buried.
  - Float: 0. The largest positive sample on any bush is below 0 (every bush is seated).
  - Centre offset: worst |0.37| (all slightly sunk, -0.27..-0.37), under the 0.5 threshold. Tilt is 3.5-19 deg, matched to the slope.
  - The deepest single edge sample is -0.59 at (54.1,136.3) and -0.53 at (153.1,135.9), out of a bush height of 1.63. These are corner samples on uneven terrain; the centre is only -0.36/-0.27, so more than 1 stud of bush is still visible. Note only.
  - The four slope floaters from review 9/10 ((-27.6,83.3), (-84.1,-1.4), (-36.2,84.5), (18,83.1)) no longer appear in the worst-15 list. The (18,83) bush past the back-lot fence sits on the ground in Z5_backlot_N_bushes. The verge bushes along the road sit on the ground in Z3_road_S.

## Findings

### Z1 Shop: PASS
- Unchanged (Z1_S1_N). The Hornet board is flush, the coolers have cracked glass and the spill is on the floor.

### Z2 Garage: PASS
- Breacher board, graffiti and tool chests are fine. Both windows are planked now (Z2_S1_W).

### Z3 Forecourt + road: PASS (minor only)
- From the road the verge is continuous and the bushes sit on it (Z3_road_S).
- [C1] minor: the bushes are still faceted, rock-like shapes (carried over).
- One MoveTo from (3,-16) toward (9.7,-40) stalled for 6 s at (5.1,-23.1). There was nothing in front (Z3_stuck_S), a ray check found no collider, and the same leg then took 0.8 s when retried. This was a one-off stall, not a block.

### Z4 Diner: PASS (minor only)
- Unchanged (Z4_S1_N). The black menu board with blank stripes is minor.

### Z5 Car wash + back lot: PASS
- Back lot and fence are unchanged; the bush beyond the fence is grounded (Z5_backlot_N_bushes).

### Z6 Motel: PASS (minor only)
- Stair A is fixed (above). The south gallery, east gallery and stair B were walked without a stall (0.3-1.6 s per leg).
- [C3] minor: the new plate is Metal and a lighter grey than the concrete gallery slab, so it reads as a separate strip, mainly from below (Z6_stairA_below). Optional: DiamondPlate or match the gallery colour.
- Carried-over minors: VendGlass has no crack; the ajar motel door leaf swings outward; the motel unit windows are flat panels.

### Z7 Drive-in: PASS (minor only)
- Unchanged (Z7_S1_NW). The hut shutter and the plain condiment table are minor.

### World (outskirts): PASS
- Bushes fixed (above).
- The Flyers' Glow_print sits 0.08 off the `Colliders` walls (Wall024/041/061/074), and the flyer bodies are embedded in the visual walls. As in review 10, none of them show as off-wall in any image. OK.
- TrashCans at (63.2,74.2) and (85,75) have a 0.05 gap, which is on the limit. OK.
- No small item floats or is sunk (82 checked).

### E Weapons + feel
- E1: the Hornet and Breacher boards are flush and readable. PASS.
- E2/E3: not tested.

### Accepted limitations (note only)
- Chain-link X lattice; mitter curtain height.

## BLOCKED routes
- **Hard blocks:** none.
- **Waypoint errors, not findings:**
  - courtyard (92.5,5) -> (104.4,3.7): stopped at x 94.3 by the pool fence (`Colliders.Fence024`, x 95.4) and `Sawhorse_s2`. The pool is fenced off on purpose, so I went via stair A and the galleries.
  - drive-in (80,67) -> (66.5,67): a 6 s stall at (76.5,69.8) on `Picnic_s1`; the next waypoint was reached.
  - stair A foot (88.5,6): it stopped 1.8 studs short; the next waypoint was reached.
