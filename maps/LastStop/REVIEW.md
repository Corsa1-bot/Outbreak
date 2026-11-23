# Last Stop: play-test review (sixteenth map review, full method, after PR #216)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 54 six-view stops, images: 333)

| Zone | Verdict |
|---|---|
| Z1 Shop (store + garage) | **FAIL** (A3: the convex mirror floats 0.53-0.56 off both corner walls; this is the measured version of the old carried-over minor) |
| Z2 Diner + storeroom (power) | PASS (minor only). I pulled the lever myself; fuse box, pendants and owl neon all light. |
| Z3 Car wash | PASS (minor only). I walked the whole tunnel through the brushes, both ways. |
| Z4 Laundry / Lane | PASS. **PR #216 fix verified:** the doorway sill is concrete, with no asphalt. |
| Z5 Motel + pool | PASS (minor only). **PR #216 fix verified:** no wedge at stair A or B. Up and down both stairs and both galleries work. Minor: stair B south face is climbable; the blocked strips use invisible colliders. |
| Z6 Drive-in | PASS (minor only). **PR #216 fix verified:** all three fence slots are closed. |
| Z7 Back lot / Street / outskirts | PASS (minor only) |
| E1 wall-buys | PASS (all 3 boards sit 0.015 off the wall, with no overlaps) |

## How this run was done
- **Setup:**
  - Studio was in Edit with TestLock "A". I kept it at "A" during the run.
  - Play, then Client `Remotes.Party:FireServer("Solo","LastStop")`.
  - Server loop every 0.3 s: `DevGod`, MaxHealth/Health 1e6, `workspace.Zombies` cleared, FireRateMult 0.001, Reserve/Mag 0.
  - Points 1e6, `Open` on all Zone models.
  - Sank 130 parts (`Door_*`, `Debris_*`, `Shutter_*`, `Buy_*`) by 60 studs, with CanCollide/CanQuery off.
  - Client: ScreenGuis off. A RenderStep hid the rig, the camera viewmodel, the WatchFace and the BossTag.
- **Walking:** `Humanoid:MoveTo` with a 6 s timeout per waypoint.
- **Captures:** screen_capture with camera_position/look_at at eye height (root + 1.6, so y 4.6-4.7, or 14.6 on the galleries; 5.1 in the raised car-wash tunnel).
  - Six views per stop: S (-Z), W (-X), N (+Z), E (+X), D (35° down), U (30° up).
- **Interruption:** the first Play session went back to Edit about 20 minutes in. I did not stop it, and nothing in Edit had changed.
  - I restarted Play, set everything up again, walked back from the shop to the motel, and continued from stop Z5_G1.
  - Power was off again in the new session, so I pulled the lever again with E and Power was true again.
- **Input watch** (InputBegan was logged to a player attribute):
  - Foreign input came in during the run: LeftAlt, Focus, MouseButton1/2, and W twice.
  - One W moved my character 5.1 studs, at the forecourt. I waited 95 s of quiet before capturing.
  - A second W hit during the car-wash leg and stalled one MoveTo at z 9.7. I re-walked the whole tunnel cleanly (see Z3).
- **Teardown:** server loop off, then I stopped my own Play. In Edit, TestLock is nil and the camera is Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## PR #216 fix verification
1. **Stair A** (`Motel/Stair10`, foot (88.5, 4.5), runs north to z -9.75): **FIXED.**
   - The underside is closed by the skirt mesh. The strip x 84.2-86.1, z -9.9..4.7 is blocked by `Colliders.Wall118` (x 84.2-86.1, z -9.9..4.7, h 7).
   - Wedge attempts from the stair foot at (87.7, 7.4):
     - MoveTo (85.2, 2), (85.2, -5) and (85.4, -9) never went below x 86.1. The character stepped onto the treads instead and ended at y 4.5-12.
     - MoveTo (88.5, 2) and (88.5, -3) under the stair: same, it went onto the treads.
     - Jumping west off the stair at y 6.5 is stopped by the west rail.
   - From the north end at ground level, the back panel stops the character at (89.4, 3.3, -10.4), and it walks straight back out east.
   - East side x 91: solid, no climb.
   - Walked up A to the north gallery (88.5, 13, -11.4), east to x 131, and back down A to (88.5, 3.1, 6.4).
   - img: Z5_SA_S `1795467572328-7cr3a9`, Z5_SA_W `1795467573974-s2mmih`, Z5_SA_D `1795467579839-e63fww`, Z5_SA_strip `1795468674215-wlo3rx`, Z5_SA_side_E `1795468675779-2idljx`
2. **Stair B** (`Motel/Stair10_v001`, foot (120.5, 41), runs east to x 134.75): **FIXED** (wedge).
   - The strip z 43.5-45.5, x 120.4-134.8 is blocked by `Colliders.Wall120`.
   - MoveTo (126, 44.6) and (132, 44.6) from (118.8, 42.8) stopped at the strip mouth (119.35, 44.12). The character then walked away freely.
   - Pushing north into the south face at x 127 stops at z 38.0 on the ground, with no wedge.
   - Walked up B to (135.2, 13, 41.2), down to (119.7, 3.1, 41.2), and along the east gallery x 137, z -9..40.
   - Minor: the south face climbs at x 121-125. See Z5.
   - img: Z5_SB_E `1795468445890-b45ln9`, Z5_SB_D_strip `1795468447855-238usl`, Z5_SB_side_N `1795467380199-yphrmd`, Z5_SB_side_NE `1795467382081-ja7h93`
3. **Laundry annex doorway sill: FIXED.**
   - Down-rays at z -33.5 / -30 / -26.5 hit `Static_Floors_0_C6` (Concrete, top y 0.06) for x 83.5-84.5.
   - The annex floor is at x ≤ 83.25 and the laundry floor at x ≥ 84.75. No `Static_Ground` asphalt shows.
   - img: Z4_L1_D `1795466806170-aq5ol1` (pale concrete sill under the door), Z4_L1_W `1795466801024-d066kl`
4. **Drive-in fence slots: FIXED.** 0 misses for rays at 5 heights both ways, and the visible top rail is continuous (0 misses with colliders excluded):
   - South fence x 149-151.5 at z 46: `Chainlink10_nl` ends at x 149.95 and `Chainlink16_nl` starts at x 149.93.
   - SE corner x 166, z 48.5-51.5: `Chainlink4_nr` (z 46.5-50.55) meets `Chainlink10_nr` (z 50.5-59.9).
   - Gate-pocket corner x 59.5-62 at z 50: `BackLot/Chainlink13` ends at x 60.9 and `DriveIn/Chainlink10_nl` starts at x 61.0, leaving a 0.1 sliver (under the rule).
   - img: Z6_SE_S `1795467694555-30iri5`, Z6_SE_D `1795467701969-0q7aa9`, Z6_G_D `1795467870283-megibo`, Z6_A_S `1795467626122-ow83r1`
5. **Shop posters: FIXED.** `Shop/Poster_s1..s5` now sit 0.030 off their walls, under the 0.05 rule. Last run measured 0.051.

## Power-on checks (after my lever pull)
- **Fuse box:**
  - Before power: indicator row dark and the lever handle up (Z2D_PW_E `1795466707276-xzapq5`).
  - After power: 6 amber/red indicators lit, the caged lamp lit, the lever handle down, the room warmed up, and "POWER" plus the arrow readable (Z2D_PW_E_after `1795466743926-54imum`, Z2D_PW_U_after `1795466745490-1gqsoe`, Z2D_ST_E `1795466760339-i8o49g`).
- **Diner pendants:** dark before power and lit amber after (Z2D_ST_W `1795466757140-k7fgip`, Z2D_MG_W `1795466777355-bxjszi`).
- **Drive-in screen:** pale grey-blue with a black mountain silhouette, readable from the courtyard, the gallery and the lot. Not glare-white (Z6_A_N `1795467629653-hb6c9s`, Z6_B_N `1795467655737-e7ljle`, Z5_G1_N `1795467206738-r30gx6`).
- **Owl neon:** lit red with amber eyes and perch, readable from the road (Z7_R3b_E `1795468149318-jn5zy8`, Z7_R3b_U `1795468152784-v12mq4`). Before power it was an unlit board (Z7_R3_U `1795466597430-s9q17f`).

## Findings (A-E)

### Z1 Shop: FAIL
- **[A3] (-23.3, 10.1, 9.7) `Shop/ConvexMirror` floats in the NE-inside corner of the shop front, with no part touching either wall.**
  - Part extents: x -23.94..-22.13, z 9.06..10.87.
  - The wall faces are x -24.47 (`Wall018`) and z 8.5 (`Wall000`), so the gaps are **0.53 (west)** and **0.56 (front)**.
  - The bracket pieces C6/C7 (x -23.84..-23.19, z 9.16..9.81) also stop about 0.65 short of both walls.
  - In Play it reads as a flat black disc hanging off the ceiling grid in the corner, with no bracket to a wall. So it is also a weak C1 real-object read.
  - Fix:
    - Extend the bracket so it ends on a corner plate flush with both walls (x -24.47, z 8.5).
    - Or translate the model by (-0.53, 0, -0.56) and keep the arm.
    - Give the dome a light metal/glass look (Reflectance about 0.3, lighter colour) so it reads as a mirror.
  - img: Z1_MIRROR `1795468598418-k1vn24`, Z1_MIRROR_side `1795468600148-sodnio`
- Walked: store loop, garage, the shotgun wall-buy, and Shutter/roll-up. No blocks.

### Z2 Diner + storeroom: PASS (minor only)
- Minor (carried over): the menu board is still a black panel with blank stripes (Z2D_B_N `1795466681509-muiwc9`, Z2D_PW_W `1795466703575-xewp0k`).
- Walked: Door_Diner, counter end, the aisle to the power room (63.8, -20 → -15, 0.3 s each), the storeroom, the MG wall-buy, and the annex.

### Z3 Car wash: PASS (minor only)
- **Walked the whole tunnel through the brushes**, every leg in 0.2-0.5 s with no stall:
  - back lot → (29, 45) → north bay (39.8, 45) → dryer arch z 38 → brush 31.5 → mitter 26.5 → brush 18.5 → spray 11.5 → z 6 → lane z 2.4.
  - Then lane → z 38.2 → z 6 → z 2.4 again, and z 2.4 → z 44.1 on the way out.
- Minor (carried over): the conveyor pads and floor drains are pure black rectangles that read as holes. Lift them to about 55,55,60.
  - img: Z3_DRY_D `1795467912477-b288cs`, Z3_BR18_D `1795467947943-7xqqo5`

### Z4 Laundry / Lane: PASS
- The sill fix is verified (see PR #216 item 3).
- The laundry interior has cracked glass, blood, spills and a cart, with a clear floor path.
- The lane east of the car wash ends at the `Lane/Chainlink11` fence. It is a closed dead end by layout (Z4_LANE_E `1795468039906-szwun6`).

### Z5 Motel + pool: PASS (minor only)
- Minor (feel): **stair B's south face is climbable.**
  - Walking north into it from the courtyard at x 121-125 puts the Humanoid into the Climbing state at z 37.5-37.9, from y 3.1 up to 8-10, and lands it on the treads.
  - At x 126-127 it does not climb, and stair A's east face never climbs.
  - It is not a trap, but it is a shortcut onto the flight that zombies cannot follow.
  - Fix: make the stair B south skirt a flat, smooth face from the ground to the stringer, with nothing ladder-like (check the lowest baluster/stringer pieces at x 121-125). Or add a thin invisible wedge collider on the south face, x 120.5-126, z 38.5.
  - Measured with a scripted MoveTo plus state log, not visible in stills.
- Minor (feel): **the blocked strips are open-looking floor behind invisible walls.**
  - The x 84.2-86.1 strip beside stair A and the z 43.5-45.5 strip behind stair B are stopped by invisible `Wall118`/`Wall120`, but they still look like walkable alleys.
  - Fix: put something visible at each strip mouth, such as an end post with a chain-link panel, a pallet stack or crates.
  - img: Z5_SA_strip `1795468674215-wlo3rx`, Z5_SB_D_strip `1795468447855-238usl`
- Minor (A1, at the limit): the `Barriers/Barrier_s10_v001` window barricade (83.7, 5, 34) at Window_6_3 reads 0.16 sunk against the pool-deck slab top (y 0.10).
  - Against the ground (y 0) it is only 0.06, because it straddles the slab edge. No visible defect.
- Minor (carried over): VendGlass has no crack, and the unit windows are flat panels.
- Route notes, not blocks:
  - `Pool/Sawhorse_s2` (93.1, 18; x 91.75-94.45, z 15.2-20.8) plus the invisible pool-edge collider `Fence029` (x 95.4-96.0) leave a 0.95 dead-end pocket at (94.4, 14.5). Straight MoveTo lines stalled there, but backing out west worked. The deck walkway at x 86.4-91.75 is 5.3 wide.
  - A pool-edge barricade at about (105.8, 27.2) stalls straight MoveTo lines toward the SW.
  - Stair MoveTo with a ground-level target stops about 1.5 short mid-flight (3D arrival tolerance), and continues normally.

### Z6 Drive-in: PASS (minor only)
- All three fence slots are closed (see PR #216 item 4).
- Minor (carried over): the `DriveIn/SpeakerPost` (114, 105.4) base is sunk 0.30. Treated as a post foundation, like the fence posts (-0.5) and street lights (-0.2), but the base puck should still sit on the asphalt. Raise it 0.3.
- Minor (carried over): the plain condiment table and the shuttered snack hut (Z6_H_W `1795467765082-8dt73y`).
- Route note: the concession hut (72, 82.9, 21 × 17) and a car at about (104, 62) stall straight MoveTo lines. Walking around them works, and the aisles are 9+ wide.

### Z7 Back lot / Street / outskirts: PASS (minor only)
- East road end, x -62 car-park edge, back-lot north fence and NW corner are all closed (Z7_REND_E `1795466614861-lhihuq`, Z7_WEDGE_W `1795466265675-o3h6d0`, Z7_B4_N `1795468105968-62mj6b`, Z7_B4_W `1795468104320-zfpzm9`).
- Outskirts: layered tree line with undergrowth, power poles, wrecks, a road barricade with cones, and the moon. No flat empty land (Z7_R2_S `1795466568579-0i2y3l`, Z7_R2_W `1795466570213-5pdqn2`, Z7_R3_W `1795466590532-rwj90k`).
  - Minor (carried over): the verge bushes are faceted, rock-like shapes.
- Route note: `BackLot/Dumpster_teal` (-10.3, 64; x -14.6..-6, z 60.8-67.2) stalls a straight MoveTo along z 62. The z 57.5 lane beside it is clear.

## Scripted sweeps (Server, read-only)
1. **Float / sink (248 prop models, rays down from the lowest visible point):**
   - Hits are all intended:
     - wall- or ceiling-mounted items: flyers, posters, clipboards, pendants, the lever, shop lights, the wall-pack lamp
     - embedded post feet: chain-link posts at -0.5, street lights at -0.2, power poles
     - the drained-pool ladder
   - At the limit: `DriveIn/TrashCan_s1` ×2 at 0.05, `Barrier_s10_v001` (83.7, 34) at -0.16 on the deck slab edge, `SpeakerPost` at -0.30 (minor).
   - Car check: every `Car_*` model's lowest point is at y ≥ -0.2.
2. **Off-wall** (wall items, ray along the thin axis to `Structure.Colliders`):

   | Item | Gap |
   |---|---|
   | flyers ×4 | -0.003 |
   | clipboards ×2 | 0.035 |
   | shop posters ×5 | 0.030 |
   | **ConvexMirror** | **0.53 / 0.56 (A3)** |

3. **Clip** (`GetPartsInPart` of 2147 visible prop parts against Colliders): every overlap above 0.3 is intended seating:
   - chain-link panels in their own fence colliders (0.35)
   - window frames and boarded glass in their wall sockets (1.0)
   - window barricades in their window colliders (0.75)
   - roll-up in the wall ends (0.65-0.75)
   - DivingBoard/PoolLadder at the pool-edge collider (0.6)
   - `Stair10` top in its landing collider (0.39)
   - the x 44 street light's bounding box against `Wall045`: the arm is above the diner roof and the pole is outside the wall, so there is no visual clip
4. **Wall-buys:** SMG (8.5, 5.2, 47.46), Shotgun (-61.46, 5.4, 10), MG (79.46, 5.4, -21). Each is 0.015 off the wall, with no visible overlap inside a 0.3 margin.
5. **Rails / fences:**
   - The three PR slots are closed (see above).
   - Courtyard, lane, street, back-lot and drive-in runs show no new gaps above 0.5.
   - The stair A top `Rail2` meets the north-gallery rail at x 84.0-86.1, z -11.1/-12.6.
6. **Window sockets:**
   - All 12 framed windows have the frame centred along the wall, a 6.6 frame around the opening, and the frame bottom at 2.70.
   - The fence/barricade windows (3_1, 3_2, 5_1, 5_2, 6_3, 7_1, 7_2, 7_3) have no frame by design.
7. **Escape flood fill** (collision group "Players", from (3, -12), 2-stud grid, 0.9 spherecast at 2.6, bounds x -90..190 / z -90..140): **4934 cells, 0 outside** x -72..169 / z -71..121. There is no walkable escape.

## BLOCKED routes
- **None that trap the player.**
- Wedge attempts at both stairs failed, as intended.
- Straight-line MoveTo stalls, none of them traps:
  - (20.6, -23) at the canopy pump islands, heading from (23.4, -18.4) to (18, -40). This overlapped foreign input; the forecourt was clear on the next walk.
  - the diner south wall: my waypoint (44, -34) was inside the diner. A waypoint error, rerouted via x 37 to Door_Diner.
  - the concession hut
  - the drive-in car at about (104, 62)
  - `Dumpster_teal`
  - `Pool/Sawhorse_s2` + `Fence029`
  - the pool-edge barricade at (105.8, 27.2)

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35° down/30° up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | 0,33.8 | 1795466035054-hz77go | 1795466038585-r7wle6 | 1795466040153-4ollo1 | 1795466041801-uqso7n | 1795466043468-foatzh | 1795466045035-gmtc9m |
| Z1_SMG | 7.4,40.8 | 1795466056669-uzqcvb | 1795466058336-bsgwvv | 1795466059919-9hs00b | 1795466061451-nhrzzq | 1795466063202-8muosg | 1795466064784-swk606 |
| Z1_E | 19.7,16.6 | 1795466077684-3oqa2p | 1795466079267-053jr6 | 1795466080867-v0md99 | 1795466082499-d4d0rs | 1795466084166-of4lj1 | 1795466085767-fmcexv |
| Z1_F | -0.6,11.9 | 1795466097965-b2squc | 1795466099766-ix7jaf | 1795466101468-zly3cy | 1795466103150-kxrzbs | 1795466104849-owbgpc | 1795466106600-8trvaf |
| Z1_W | -13.7,33.7 | 1795466119665-k9uaro | 1795466121364-9a5pk2 | 1795466123099-vfg18z | 1795466124684-8j1p3b | 1795466126447-nclyh0 | 1795466128131-b964pw |
| Z1G_A (Door_Garage) | -28.5,20.2 | 1795466148115-ptotub | 1795466149782-hgpra0 | 1795466151312-agc4mc | 1795466153180-yt3rh1 | 1795466155046-w25vz9 | 1795466156579-y8xyp4 |
| Z1G_B | -40.3,19.4 | 1795466167563-wcn4hf | 1795466169078-ii9k9x | 1795466170845-48zemp | 1795466172629-vgnvwo | 1795466174663-n5kn0i | 1795466176130-kadm87 |
| Z1G_SG (wall-buy) | -52.9,12.5 | 1795466186979-lhezpi | 1795466188678-nzj03i | 1795466190461-kt4m5c | 1795466192346-k8wvap | 1795466194212-yapmcq | 1795466195695-sr28fn |
| Z1G_C (roll-up) | -50.5,-2 | 1795466206128-unjqxc | 1795466207694-e5aqwi | 1795466209178-eidres | 1795466210928-q9hyon | 1795466212727-68azh1 | 1795466214259-cwo7v5 |
| Z1G_D (Shutter) | -40.1,-6.6 | 1795466224110-ngedv9 | 1795466225710-4okpe7 | 1795466227544-3wfnsk | 1795466229260-m13o11 | 1795466231176-v9o59x | 1795466232643-f0858l |
| Z7_RU | -49.7,-18.4 | 1795466245460-vwarqh | 1795466247309-eta59v | 1795466249193-4zce3w | 1795466250759-6f3ip1 | 1795466252826-so1huw | 1795466254325-3i5or0 |
| Z7_WEDGE | -57.5,-26.1 | 1795466264092-rt0df7 | 1795466265675-o3h6d0 | 1795466267376-8vh4nt | 1795466269141-hdupbx | 1795466271127-ky33u8 | 1795466272641-dekyqy |
| Z7_B | -49,-36.3 | 1795466282993-t0kf2k | 1795466284710-iu3bqc | 1795466286341-m2gp0y | 1795466288091-bao8vs | 1795466290144-b3monx | 1795466291323-72gin7 |
| Z7_C | -28,-39.8 | 1795466300857-3y6emz | 1795466302425-2xaj5q | 1795466303991-kk1b6t | 1795466305657-u5b1iw | 1795466307424-g3i0xj | 1795466308755-dvfp75 |
| Z7_D | -0.7,-35.6 | 1795466319823-ys0yp7 | 1795466321424-ypl3ns | 1795466323141-6h87l9 | 1795466324773-lr4r83 | 1795466326556-45utwo | 1795466327989-sg2bbi |
| Z7_F (forecourt) | 8.2,-3 | 1795466403437-jnclle | 1795466405025-cv3no9 | 1795466406620-gd9rat | 1795466408220-8teybr | 1795466410205-6cn7sw | 1795466411620-upi9xu |
| Z7_E | 23.4,-18.4 | 1795466424537-06bqx7 | 1795466426171-5s46sv | 1795466427838-n66ubd | 1795466429475-77e8hd | 1795466431235-itwjrg | 1795466432717-z5ra1u |
| Z7_R2 (road) | 7.7,-54.9 | 1795466568579-0i2y3l | 1795466570213-5pdqn2 | 1795466571914-9gq68m | 1795466573530-4v439n | 1795466575515-b6o26q | 1795466576895-phrs9h |
| Z7_R3 (road, pre-power) | 58.4,-48.2 | 1795466588545-90xhtd | 1795466590532-rwj90k | 1795466592513-skvlwj | 1795466593895-yueuva | 1795466595813-2lzq63 | 1795466597430-s9q17f |
| Z7_REND (east road end) | 74.2,-43.5 | 1795466609378-ehg675 | 1795466611247-o9c73e | 1795466613230-759joc | 1795466614861-lhihuq | 1795466616645-73bjl3 | 1795466618228-8oilim |
| Z2D_A (Door_Diner) | 42.7,-23.9 | 1795466658078-wywol1 | 1795466659763-bin2bx | 1795466661492-5nftov | 1795466663176-1ekjll | 1795466664911-f7hpyv | 1795466666610-w9bv6v |
| Z2D_B (counter end) | 59,-24.5 | 1795466677926-1hvhnv | 1795466679745-ulbaxn | 1795466681509-muiwc9 | 1795466683209-wlqia6 | 1795466684891-mg2qrk | 1795466686709-h11buq |
| Z2D_PW (power, before) | 71.5,-13 | 1795466701775-0e7p5y | 1795466703575-xewp0k | 1795466705509-e5cvw8 | 1795466707276-xzapq5 | 1795466708957-2fw8y7 | 1795466710676-3hi941 |
| Z2D_ST (storeroom, after) | 74.2,-10.5 | 1795466755394-un5e3a | 1795466757140-k7fgip | 1795466758806-x4ovvj | 1795466760339-i8o49g | 1795466762073-iu8m9e | 1795466763539-xna61l |
| Z2D_MG (wall-buy) | 73.2,-22.7 | 1795466775589-kywah2 | 1795466777355-bxjszi | 1795466779022-u2bphh | 1795466780622-m9pbpj | 1795466782438-r6jklv | 1795466784043-9dimbe |
| Z4_L1 (laundry door, sill) | 86.2,-30 | 1795466799087-tmg06s | 1795466801024-d066kl | 1795466802653-beugol | 1795466804438-hvsl53 | 1795466806170-aq5ol1 | 1795466807936-9xc9oz |
| Z4_L2 (laundry) | 95.3,-24.9 | 1795466826620-e3zk9g | 1795466828253-vzlxyl | 1795466829937-gzve2y | 1795466831503-3vn8sw | 1795466833303-y11r53 | 1795466834970-6olpdw |
| Z5_C1 | 97.2,-12 | 1795466848037-vwjiib | 1795466849684-cb1cpu | 1795466851401-uxv0gi | 1795466853270-ge8t9m | 1795466854969-fbvzg5 | 1795466856684-9fjmyr |
| Z5_G1 (north gallery) | 94.3,-12.8 (y14.6) | 1795467203590-yvhkkw | 1795467205037-z803ko | 1795467206738-r30gx6 | 1795467208488-gt1s71 | 1795467210305-ac0y04 | 1795467211703-yt0yvu |
| Z5_G3 (east gallery) | 137,-2 (y14.6) | 1795467226870-t3k021 | 1795467228438-nemtpm | 1795467230103-3xr13w | 1795467231820-qq88mf | 1795467233539-oxyqop | 1795467235002-bm8t3r |
| Z5_C4 | 121.2,30.2 | 1795467444112-ybz4iu | 1795467446045-g3yhih | 1795467447646-fl31rh | 1795467449662-uoie4z | 1795467451528-s49ggg | 1795467453045-u6td61 |
| Z5_C3 (lounger s2) | 131.5,12.7 | 1795467469645-0l6uo4 | 1795467471311-q003np | 1795467473111-cvn8ik | 1795467475151-fzodz6 | 1795467477010-f8e5ae | 1795467478545-mwktj0 |
| Z5_PK (perk / vending) | 126.3,-5.6 | 1795467499160-mx1wit | 1795467500911-ko1vmb | 1795467502609-zzvw83 | 1795467504359-j3i1y9 | 1795467506259-45rl2j | 1795467507692-5e2ui0 |
| Z5_C2 | 112.7,-7.2 | 1795467551276-ct8iq5 | 1795467553024-0yw8xf | 1795467554892-hpnmhz | 1795467556640-637mpx | 1795467558641-m4yvdk | 1795467560192-i4lzs5 |
| Z5_SA (stair A foot) | 93.6,6.6 | 1795467572328-7cr3a9 | 1795467573974-s2mmih | 1795467575907-o1g6s7 | 1795467577940-23rt3t | 1795467579839-e63fww | 1795467581506-zaekga |
| Z5_DECK (lounger s1) | 90.7,20.9 | 1795467602039-b5xop8 | 1795467603807-n0vbvt | 1795467605439-yukzjs | 1795467607356-5xh93b | 1795467609389-14qhpf | 1795467610805-73o49d |
| Z5_SB (stair B foot) | 117.8,41.1 | 1795468440824-yxe9lz | 1795468442422-9lysra | 1795468444073-o6hye0 | 1795468445890-b45ln9 | 1795468447855-238usl | 1795468449388-ikx4xb |
| Z6_A (screen lit) | 108.9,53.8 | 1795467626122-ow83r1 | 1795467627820-xvqzo7 | 1795467629653-hb6c9s | 1795467631371-b37aa6 | 1795467633404-mwmq5r | 1795467634853-x47olf |
| Z6_B | 112.4,75.1 | 1795467652370-crhctl | 1795467654021-ijsuag | 1795467655737-e7ljle | 1795467657437-ndny8o | 1795467659371-wb6hdm | 1795467660602-1vzh3p |
| Z6_C | 136.4,78.5 | 1795467672436-q9r2d5 | 1795467674219-kyuzid | 1795467676003-yb6bzm | 1795467677752-ua797k | 1795467679719-0wyjmo | 1795467681068-11gv7k |
| Z6_SE (corner) | 160.1,55.2 | 1795467694555-30iri5 | 1795467696135-9ydic2 | 1795467698020-64oeju | 1795467699701-z9a9wj | 1795467701969-0q7aa9 | 1795467703667-5u3lyc |
| Z6_E (NE) | 154.3,107.1 | 1795467719600-ydqxkw | 1795467721268-7rjy0b | 1795467723001-a0myw8 | 1795467724717-en5uaj | 1795467726568-byu4jr | 1795467727968-6lhgc1 |
| Z6_D | 124.6,107.6 | 1795467740716-66xchy | 1795467742416-m23lvf | 1795467744367-nl0zcs | 1795467746167-doxz55 | 1795467748150-1fafvn | 1795467749616-bnfnrh |
| Z6_H (hut) | 90.1,88.1 | 1795467763399-dq1woz | 1795467765082-8dt73y | 1795467766782-gw8sbq | 1795467768498-615tqe | 1795467770401-5yo51i | 1795467771932-1ggtz2 |
| Z6_NW (corner) | 66.9,112.2 | 1795467794318-25r0ii | 1795467796115-1g8x2t | 1795467797914-0dhf2a | 1795467799712-o3lvfu | 1795467801532-2xped5 | 1795467802980-gq589a |
| Z6_G (gate pocket) | 69.3,63.6 | 1795467863196-ref6m6 | 1795467864962-z9vp0f | 1795467866529-s8rh8q | 1795467868311-isfp60 | 1795467870283-megibo | 1795467871746-j6j30b |
| Z7_B1 (back lot) | 44,58.8 | 1795467883762-ppkcfu | 1795467885262-be7fhw | 1795467886762-x8l0ew | 1795467888394-fdaam0 | 1795467890547-j4er9d | 1795467891827-3qaw0m |
| Z3_DRY (dryer arch) | 39.7,39.9 | 1795467905377-cqj5ri | 1795467907144-goo6wq | 1795467908843-zpsy7q | 1795467910643-47ik3q | 1795467912477-b288cs | 1795467914010-0yfol9 |
| Z3_MIT (mitter) | 40,27.7 | 1795467923361-v8q8i8 | 1795467925258-2sprza | 1795467927009-94gq7b | 1795467928626-1wci8t | 1795467930426-gqjyzh | 1795467931908-tgukdj |
| Z3_BR18 (south brush) | 40,19.4 | 1795467941174-x2acez | 1795467942907-j63nx1 | 1795467944458-co38a3 | 1795467946191-qdtgt1 | 1795467947943-7xqqo5 | 1795467949341-g7lzjw |
| Z4_LANE (past Door_CarWash) | 40,2.4 | 1795468034823-xym2s2 | 1795468036438-he4ku8 | 1795468038156-o73nom | 1795468039906-szwun6 | 1795468041889-b6ztlm | 1795468043288-si565l |
| Z7_B2 (Door_ShopBack) | 18.4,56.3 | 1795468059407-w7hb7p | 1795468061036-aca6pz | 1795468062605-qi8sz2 | 1795468064454-5xer2f | 1795468066222-fw9u5o | 1795468067753-ytixhp |
| Z7_B4 (NW corner) | -18.9,62.1 | 1795468102703-amcvks | 1795468104320-zfpzm9 | 1795468105968-62mj6b | 1795468107750-3lwled | 1795468109635-hhsw37 | 1795468111134-68qybp |
| Z7_R3b (road, owl lit) | 28.4,-51.5 | 1795468143852-ewvq3e | 1795468145601-qhnqcd | 1795468147586-lach1v | 1795468149318-jn5zy8 | 1795468151185-23pp6k | 1795468152784-v12mq4 |

**Extra captures:**
- Z2D_PW_E_after `1795466743926-54imum` and Z2D_PW_U_after `1795466745490-1gqsoe`: the fuse box after power.
- Z5_SB_side_N `1795467380199-yphrmd` and Z5_SB_side_NE `1795467382081-ja7h93`: the stair B south face.
- Z5_PK_door `1795467532576-gevm3w`: the open motel unit door, which leads into a dark interior (`MotelUnit_0_open_s1`, closed at z -14.4).
- Z1_MIRROR `1795468598418-k1vn24` and Z1_MIRROR_side `1795468600148-sodnio`.
- Z5_SA_strip `1795468674215-wlo3rx` and Z5_SA_side_E `1795468675779-2idljx`.

Z1G_* rows are the garage, part of zone Z1. A zombie appears in Z7_R3b_E between server clears; this is not a map item.

## To fix (builder)
1. **[A3] `Shop/ConvexMirror` (-23.3, 10.1, 9.7):**
   - Mount it on a corner bracket flush with `Wall018` (x -24.47) and `Wall000` (z 8.5). Or move the model (-0.53, 0, -0.56).
   - Give the dome a lighter, reflective material.
2. **Minor:**
   - Stair B south face: no climbing at x 121-125 (smooth skirt, or a thin invisible wedge collider).
   - Visible end caps (post + panel or crates) at the invisible-collider strips beside stair A (x 84.2-86.1, z 4.7) and behind stair B (x 120.4, z 43.5-45.5).
   - Raise `SpeakerPost` by 0.3.
   - Lift the black car-wash pads and drains to about 55,55,60.
   - Fill in the menu board.
   - Optional: shift the Window_6_3 barricade (83.7, 34) up 0.06 so it clears the deck slab edge.
