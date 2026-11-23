# Last Stop: play-test review (seventeenth map review, full method, after PR #217)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 49 six-view stops, images: 300)

| Zone | Verdict |
|---|---|
| Z1 Shop (store + garage) | PASS (minor only). **PR #217 fix verified:** the convex mirror is mounted on the corner plates and reads as a silver dome. |
| Z2 Diner + storeroom (power) | PASS (minor only). I pulled the lever myself; fuse box, pendants and owl neon all light. |
| Z3 Car wash | PASS (minor only). I walked the whole tunnel through the brushes. |
| Z4 Laundry / Lane | PASS. The PR #216 sill fix still holds. |
| Z5 Motel + pool | PASS (minor only). **PR #217 drums verified.** Stairs A and B still have no wedge. |
| Z6 Drive-in | PASS (minor only). The PR #216 fence slots are still closed. |
| Z7 Back lot / Street / outskirts | **FAIL** (A1: the two back-lot window barricades at z 70.3 hover 0.5 above the grass on their outer half) |
| E1 wall-buys | PASS (all 3 boards sit 0.015 off the wall, with no overlaps) |

## How this run was done
- **Setup:**
  - Studio was in Edit with TestLock "A". I kept it at "A" during the run.
  - Play, then Client `Remotes.Party:FireServer("Solo","LastStop")`.
  - Server loop every 0.3 s: `DevGod`, MaxHealth/Health 1e6, `workspace.Zombies` cleared, FireRateMult 0.001, Reserve/Mag 0, Points 1e6.
  - `Open` on every Zone model.
  - Sank 130 `Door_*`/`Debris_*`/`Shutter_*`/`Buy_*` parts by 60 studs, with CanCollide/CanQuery off.
  - Client: ScreenGuis off. A RenderStep hid the rig and the camera viewmodel/guis.
- **Walking:** `Humanoid:MoveTo` with a 6 s timeout per waypoint.
- **Captures:** screen_capture with camera_position/look_at at eye height (root + 1.6, so y 4.6-4.7, 14.6 on galleries, 5.0 in the raised car-wash tunnel).
  - Six views per stop: S (-Z), W (-X), N (+Z), E (+X), D (35° down), U (30° up).
- **Input watch** (InputBegan logged to a player attribute):
  - Foreign input arrived once, at the shop stop Z1_W: MouseButton1/2, W, S and LeftAlt.
  - The character did not move. I waited 55 s of quiet before capturing.
  - LeftAlt/Focus arrived again at the east gallery, with zero movement. I waited 52 s before capturing.
  - The only other inputs were MouseMovement and my own E press (lever).
- **Teardown:** server loop off and binds removed, then I stopped my own Play. In Edit, TestLock is nil and the camera is Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## PR #217 fix verification
1. **`Shop/ConvexMirror`: FIXED.**
   - The plates C1/C5 and the arm C3/C4 overlap `Wall018` (x -24.47) and `Wall000` (z 8.5) by 0.03-0.44. They are seated in the walls, with no gap: the off-wall sweep measures 0.028.
   - Model y 8.85-10.95. The ceiling grid underside is at 10.94, so the dome top touches it (0.01) without cutting through.
   - Seen from below, it reads as a silver dome tucked into the corner under the tile grid. It is not a black disc.
   - Minor: C0 (the dome rim/back disc) is still Rubber 0.11 grey and gives a thin black ring. No part has Reflectance > 0, so the dome is "light grey metal" rather than true chrome. This is acceptable; optionally set Reflectance 0.3 on C2/C4.
   - img: Z1_MIR_below_recheck `1795475525131-2zmdom`, Z1_MIR_side `1795469566410-tfmoaw`, Z1_MIR_side2 `1795469567931-nopnn7`, Z1_MIR_U `1795469531412-2u2qun`
2. **Strip drums: PASS.**
   - **Grounding:**
     - `Drum_blue_1_v001` (85.15, 3.6), `Drum_red_2_v001` (85.15, -8.6), `Drum_teal_3_v001` (121.5, 44.5) and `Drum_blue_1_v002` (133.8, 44.5) all have their lowest point at y 0.00.
     - They stand on the deck slab (top 0.10), so they are sunk 0.10, under the 0.15 rule.
   - **Skirts:** the nearest stair-skirt surface is 0.95-1.05 from each drum axis (radius 1.0), so they are flush with no clip.
   - **Fence:** the red drum touches the Chainlink10 panel by 0.03, which is negligible. The colliders they overlap are the invisible strip blockers `Wall118`/`Wall120`, as intended.
   - **Routes:**
     - Walked up stair A to the north gallery and along to x 137.
     - Walked the east gallery z -10..41, down stair B, and around stair B's south and east sides.
     - The drums block neither the stairs nor the galleries.
   - **Wedge attempts:**
     - MoveTo (85.2, -5) from the stair A foot goes onto the treads.
     - (126, 44.6) and (132, 44.6) from the stair B foot go onto the treads, ending at z 42.2.
     - No wedge.
   - img: Z5_SA_S `1795470324084-haebkn`, Z5_SA_D `1795470326251-d1fyjn`, Z5_SA_drum_close `1795470384784-2z24hy`, Z5_SAN_N `1795470280558-boc2oc`, Z5_SAN_D `1795470282552-c8zl9y`, Z5_SB_E `1795470556860-sy07l7`, Z5_SB_D `1795470558992-svu7w5`, Z5_SBE_W `1795470585522-ywa2ox`, Z5_SBE_D `1795470587505-v1hygs`
3. **Earlier PASS items still hold:**
   - Laundry doorway sill: concrete, no asphalt (Z4_L1_D `1795470210806-068xhv`).
   - Drive-in fence slots closed: the fence sweep finds only the 0.53 post seams, each backed by fence colliders.
   - Escape flood fill: 0 cells outside.

## Power-on checks (after my lever pull)
- **Power:** before the pull, `Power` was false. I pressed E on `Buyables.PowerSwitch`, and `Power` was true.
- **Fuse box:**
  - Before: indicators dark and the lever up (Z2D_PW_E `1795470110876-2smz0i`, Z2D_PW_U `1795470114465-ckwd2b`).
  - After: 6 amber/red indicators lit, the caged lamp lit, the lever handle down, the room warm and "POWER" plus the arrow readable (Z2D_ST_E_after `1795470143392-2eursj`, Z2D_ST_U_after `1795470145228-l192br`).
- **Diner pendants:** dark before (Z2D_A_E `1795470069858-pp075k`), lit amber after (Z2D_ST_W_after `1795470148673-13sjt0`, Z2D_MG_W `1795470186488-nw02lq`).
- **Drive-in screen:** pale grey-blue with a black mountain silhouette, not glare-white (Z6_A_N `1795470727284-ibab6a`, Z5_G1_N `1795470426529-jiv64i`, Z6_H_N `1795470867369-fznebf`).
- **Owl neon:** lit red with amber eyes and perch, readable from the road (Z7_R3b_E `1795471090972-3yed8c`, Z7_R3b_U `1795471094237-v3l8b4`). Before power it was an unlit board (Z7_R3_U `1795469981146-y57gxo`).

## Findings (A-E)

### Z7 Back lot / Street / outskirts: FAIL
- **[A1] `Barriers/Barrier_s10_v001` ×2 at (-1.0, 5, 70.35) and (29.0, 5, 70.35): the outer half floats over the grass.**
  - These are the back-lot north window barricades, outside the z 70 fence.
  - The inner feet (z 69.55) stand on the asphalt `Static_Ground_0_C0` (y 0.00). The outer feet and braces C3/C5 (z 70.25-71.15) sit at y 0.00, but the `Terrain` under them is at y -0.48 to -0.56, a **0.48-0.56 gap**.
  - They are visible through the chain-link from the back lot.
  - Fix, either of:
    - Move both models 1.0 south (z 69.35) so the whole footprint is on the asphalt slab.
    - Or raise the terrain strip z 70-72, x -8..36 to y 0 (FillBlock grass, top flush with the slab).
  - img: Z7_B2_N `1795471116371-93pytd`, Z7_B1_N `1795470985375-rfe70h`, Z7_B4_N `1795471136819-z5f0h3`
- Minor (carried over): the verge bushes are faceted rock-like shapes. Outskirts depth is otherwise good: layered tree line, power poles, wrecks, road barricade with cones and the moon (Z7_R2_S `1795469926813-2brtd7`, Z7_C_S `1795469786304-dicz9n`).
- Route notes, not blocks:
  - The straight line (-4, -22) from the forecourt edge runs into `PumpStation_s1` (x -15..1, z -28..-24). Going around via z -30.5 works.
  - The straight line (35, -24) from (36, -44) is cut by `Car_sedan_teal_14_w1` (x 24.9-34.2, z -45..-28) and `Wall042`. Going around via x 22 works.
  - Back lot to the drive-in gate pocket: (55, 57.5) from (64, 58) stalls at the BackLot/DriveIn fence corner. The z 64.7 line through the open gate works.

### Z1 Shop: PASS (minor only)
- The mirror is fixed (see above).
- Minor (at the limit): `Shop/Poster_s1..s5` measure 0.051 off their walls with this run's corner-ray method (0.030 last run with the centre ray). They are visually flush in Z1_F_W / Z1_W_U. Optional: move each 0.01 toward the wall.
- Walked: store loop, the SMG wall-buy, the front door, the mirror corner, Door_Garage, the garage, the shotgun wall-buy, Rollup and Shutter. No blocks.

### Z2 Diner + storeroom: PASS (minor only)
- Minor (carried over): the menu board is still a black panel with blank stripes (Z2D_B_N `1795470086541-musw13`, Z2D_PW_W `1795470107224-hyq2id`).
- Route note: (70, -20) from the storeroom at (70.8, -14.4) is a wall line. The aisle at x 63.8 works.

### Z3 Car wash: PASS (minor only)
- **Walked the whole tunnel through the brushes** with no stall:
  - back lot → (29, 45) → north bay (39.8, 45) → dryer arch (39.8, 39.9)
  - → 37.5 → brush 31.5 → mitter 27.7 → 26.5 → 22 → brush 19.4 → 15 → spray 11.5 → z 6 → lane z 3.2.
- Minor (carried over): the conveyor pads and floor drains are pure black rectangles that read as holes. Lift them to about 55,55,60 (Z3_DRY_D `1795471011941-8dbpvn`, Z3_MIT_D `1795471031626-o7c8to`).

### Z4 Laundry / Lane: PASS
- The sill holds.
- Laundry: cracked glass, blood, spilled bottles, a cart and a clear floor.
- The lane ends at the `Lane/Chainlink11` fence (Z4_LANE_E `1795471066840-0upn90`).

### Z5 Motel + pool: PASS (minor only)
- Drums and stairs verified (see above).
- Minor (feel): **a wheelie bin is climbable.** Walking (121.2, 35) → (130, 35), the Humanoid stepped up onto `Bins/WheelieBin_red_3` (top y 3.71) at (128.9, 35.1) and ended at root y 6.7. It is not a trap, but it is a perch. Optional fix: a thin CanCollide-off lid, or an invisible wedge so it can't be stepped on.
- Minor (carried over): VendGlass has no crack, and the unit windows are flat panels.
- Route note: walking from (100, 0) straight to (92, 8) runs down into the drained pool (y -4.2). The way out is the pool steps at (98, 1). This is by design (the pool is open and walkable).

### Z6 Drive-in: PASS (minor only)
- Minor (carried over):
  - `DriveIn/SpeakerPost` (114, 105.4) base is sunk 0.30. Raise it 0.3.
  - Plain condiment table and the shuttered snack hut (Z6_H_W `1795470865548-e7zvhm`).
- Route notes:
  - (140, 52) from (108.5, 53) stalls at the car around (122, 56).
  - (124.6, 103) from (140.4, 100.5) stalls at `Car_wagon_blue_10_w2_lod2` (x 129.3).
  - Walking around both works. The aisles are 9+ wide.

## Scripted sweeps (Server, read-only)
1. **Float / sink (461 prop models, lowest visible corner vs ray to ground):**
   - Intended hits:
     - wall/ceiling items: flyers, posters, clipboards, pendants, lever, shop lights, the wall-pack lamp, ceiling grid, troffers, aisle signs
     - embedded posts: chain-link -0.50, pump islands -0.30, stairs -0.34
     - the drained-pool ladder
     - bushes in terrain at -0.2 to -0.6
   - **Real float:** `Barrier_s10_v001` ×2 at z 70.35, 0.48-0.56 over terrain (A1 above).
   - At the limit: `TrashCan_s1` ×2 at 0.05, Chainlink4_np/12_np at 0.05, `SpeakerPost` at -0.30 (minor).
2. **Off-wall** (corner rays along the thin axis to `Structure.Colliders`):

   | Item | Gap |
   |---|---|
   | flyers ×4 | -0.003 |
   | clipboards ×2 | 0.035 |
   | ConvexMirror | 0.028 |
   | Shop posters ×5 | 0.051 (limit, minor) |

3. **Clip** (`GetPartsInPart`, 1476 visible prop parts vs Colliders, depth > 0.3), all intended:
   - drums ×4 in the strip blockers `Wall118`/`Wall120`
   - Rollup in the wall ends (0.77)
   - DivingBoard/PoolLadder at the pool edge (0.53/0.60)
   - BoardedGlass in its socket (0.30)
   - mirror plates in the corner walls (0.44)
   - power poles and a sedan wreck in the outer road fence `Fence002` (outside the play area)
   - street light at x 44 vs `Wall045` (bounding box only)
4. **Wall-buys:** SMG (8.5, 5.2, 47.46), Shotgun (-61.46, 5.4, 10), MG (79.46, 5.4, -21). Each is 0.015 off the wall, with no visible prop inside a 0.3 margin.
5. **Rails / fences:**
   - Every chain-link run seam is 0.53, post-backed and collider-backed.
   - The 10.1 gaps at the back-lot z 70 line (x -1, 29) are the barricaded window slots, backed by `Wall113`/`Wall116`.
   - The z 46 x 109 gap is the drive-in gate (`Debris_DriveIn`, a buyable).
   - Gallery rail `Rail11` stops MoveTo at x 90.97 on the north gallery, as intended. Walking along z -12.8 is clear.
6. **Window sockets:** all 11 window frames are 6.6 frames with the bottom at 2.70, centred on their wall openings. The 6 door frames have their bottom at -0.02.
7. **Escape flood fill** (collision group "Players", from (3, -12), 2-stud grid, 0.9 spherecast at 2.6, bounds x -90..190 / z -90..140): **5063 cells, 0 outside** x -72..169 / z -71..121.

## BLOCKED routes
- **None that trap the player.**
- Wedge attempts at both stairs failed, as intended.
- Straight-line MoveTo stalls, none of them traps, all resolved by walking around:
  - pump island at (-4, -22)
  - teal sedan with `Wall042` at (35, -24)
  - storeroom wall at (70, -20)
  - drained pool at (92, 8)
  - drive-in cars at (122, 56) and (129.3, 90-100)
  - BackLot/DriveIn fence corner at (62, 56.7)

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35° down/30° up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | 0.2,33.2 | 1795469433901-10foxo | 1795469435053-2yolhc | 1795469436369-obc5sk | 1795469437468-a1ff1m | 1795469439184-753tk5 | 1795469440735-0de4z2 |
| Z1_SMG | 6.8,40.1 | 1795469452651-0pqgs5 | 1795469454318-yyl6q9 | 1795469455952-34s8n3 | 1795469457636-8nczjo | 1795469459267-ygf62r | 1795469461017-k7lf3j |
| Z1_E | 19.7,17.3 | 1795469471066-7farjk | 1795469472750-n0uxil | 1795469474384-l9o2f8 | 1795469475949-bb4iko | 1795469477631-3qj3yr | 1795469479349-cultdy |
| Z1_F (front door) | -0.5,11.9 | 1795469499267-jr54ew | 1795469500914-dmrtm4 | 1795469502465-ja5es9 | 1795469504181-jaukkh | 1795469505847-604mxs | 1795469507414-nddwtm |
| Z1_MIR (mirror corner) | -19.4,13 | 1795469522697-1ii8nl | 1795469524532-4fb3d4 | 1795469526098-v8bue5 | 1795469527998-fwhq3t | 1795469529896-8weplo | 1795469531412-2u2qun |
| Z1_W | -13.8,32.9 | 1795469639979-5fvbnz | 1795469641576-pzhks4 | 1795469643329-z7k8pl | 1795469645178-345xxq | 1795469646876-2hegfn | 1795469648726-0pt30m |
| Z1G_B | -39.4,19.5 | 1795469661591-r2voi3 | 1795469663324-zyp56a | 1795469664839-tosgvo | 1795469666757-ff6bg6 | 1795469668573-g8nfjs | 1795469670223-3qyxh9 |
| Z1G_SG (wall-buy) | -52.1,12.8 | 1795469680156-khq7l6 | 1795469681960-psez85 | 1795469683823-mniwp0 | 1795469685556-qgjbxi | 1795469687354-jrcahk | 1795469688972-o67ytx |
| Z1G_C (roll-up) | -50.5,-1.2 | 1795469701657-l3daut | 1795469703555-x0yihg | 1795469705172-vj00hq | 1795469706871-mkiv76 | 1795469708771-tekvwy | 1795469710387-6mjmhg |
| Z1G_D (Shutter) | -40.4,-5.8 | 1795469722871-ecyu30 | 1795469724604-wdhvzn | 1795469726389-q5pnjf | 1795469728054-mq1c3r | 1795469729837-g8afpt | 1795469731505-fzjnzj |
| Z7_WEDGE | -56.9,-25.5 | 1795469742388-cbkn1i | 1795469744038-dryio4 | 1795469745869-7yjzi0 | 1795469747637-5qifoz | 1795469749706-3uil73 | 1795469751069-lp1y12 |
| Z7_C | -28.9,-39.7 | 1795469786304-dicz9n | 1795469788052-gc2tlv | 1795469789751-5qeby1 | 1795469791351-viei52 | 1795469793236-fvqvdy | 1795469794684-gay95u |
| Z7_D | -1.3,-35.7 | 1795469807500-vwkofr | 1795469809351-t2c7my | 1795469811118-nnyf4j | 1795469812835-hw0v0h | 1795469814751-glgfq3 | 1795469816301-nh7xej |
| Z7_F (forecourt) | 7.6,-3.9 | 1795469869433-bbsscl | 1795469870911-o5ovj5 | 1795469872199-0flvfp | 1795469873849-6rpugb | 1795469875715-kb7kn7 | 1795469877316-8k8g4j |
| Z7_E | 23.3,-17.9 | 1795469889666-h2483f | 1795469891550-9rguwk | 1795469893300-0g60bi | 1795469895132-lsxtbo | 1795469896815-l2ja1j | 1795469898415-7fsrv8 |
| Z7_R2 (road) | 7.9,-54.5 | 1795469926813-2brtd7 | 1795469928664-nfhmqe | 1795469930499-ko30he | 1795469932376-k8i93t | 1795469934264-g7p6ug | 1795469935746-22a9vz |
| Z7_R3 (road, pre-power) | 57.6,-48.4 | 1795469972034-h0sjv2 | 1795469973930-tw6mjr | 1795469975912-vncskm | 1795469977564-a9uxxi | 1795469979563-mhj0qr | 1795469981146-y57gxo |
| Z7_REND (east road end) | 73.4,-43.7 | 1795469992265-io9ngg | 1795469994012-bu2f8h | 1795469995992-zodv66 | 1795469997644-239crt | 1795469999513-l1bt4r | 1795470001177-krfwts |
| Z2D_A (Door_Diner) | 42.6,-23.9 | 1795470064560-watoza | 1795470066275-qg9hir | 1795470068076-m8u9ow | 1795470069858-pp075k | 1795470071591-8exjqh | 1795470073359-04c4kg |
| Z2D_B (counter end) | 58.8,-24.5 | 1795470082931-2tb38a | 1795470084742-0p0osw | 1795470086541-musw13 | 1795470088340-sdcqom | 1795470090174-3ifti8 | 1795470091824-fowi27 |
| Z2D_PW (power, before) | 70.5,-13.4 | 1795470105476-ot4iwv | 1795470107224-hyq2id | 1795470109090-7132st | 1795470110876-2smz0i | 1795470112658-adqs7r | 1795470114465-ckwd2b |
| Z2D_ST (storeroom, after) | 73.7,-12.5 | 1795470152075-3wng8e | 1795470148673-13sjt0 | 1795470150522-420j3v | 1795470143392-2eursj | 1795470146907-wan3yk | 1795470145228-l192br |
| Z2D_MG (wall-buy) | 73,-22.7 | 1795470184573-o6g1yw | 1795470186488-nw02lq | 1795470188321-aw3pld | 1795470189655-n9uft3 | 1795470191723-ibf8nm | 1795470193053-waai6y |
| Z4_L1 (laundry door, sill) | 85.5,-30 | 1795470203887-o4mrh3 | 1795470205654-dmufai | 1795470207305-d08y4e | 1795470208990-6tg9jk | 1795470210806-068xhv | 1795470212438-1f3n7w |
| Z4_L2 (laundry) | 94.8,-25.1 | 1795470223971-pzjhs5 | 1795470225637-mc08v3 | 1795470227319-5qu192 | 1795470229021-jysfcc | 1795470230836-3xouu4 | 1795470232603-4sutyx |
| Z5_C1 | 97.1,-12.8 | 1795470243537-qwqobo | 1795470245303-e5ovg4 | 1795470247118-mhnq4s | 1795470249003-grphz2 | 1795470250870-9pd08p | 1795470252602-nx38pb |
| Z5_SAN (stair A, north strip mouth) | 87.2,-12.6 | 1795470286569-1z71mm | 1795470284518-8n73xz | 1795470280558-boc2oc | 1795470288249-yjpdud | 1795470282552-c8zl9y | 1795470290034-1ic33m |
| Z5_SA (stair A foot) | 89.7,7.4 | 1795470324084-haebkn | 1795470328133-nxdovh | 1795470330000-m0xus1 | 1795470331918-q2l30l | 1795470326251-d1fyjn | 1795470333705-6pwpau |
| Z5_G1 (north gallery) | 99.7,-12.8 (y14.6) | 1795470423147-tqh1cm | 1795470424796-ah5g31 | 1795470426529-jiv64i | 1795470428530-omkm0m | 1795470430496-4cwjfz | 1795470432215-7vz0q7 |
| Z5_G3 (east gallery) | 137,-2 (y14.6) | 1795470508743-ei9wi2 | 1795470510410-e0plvf | 1795470512243-0gmt17 | 1795470514209-0x5msm | 1795470516027-k4qvzc | 1795470517508-7lsej1 |
| Z5_SB (stair B foot) | 118.6,41.2 | 1795470551475-va6syl | 1795470553341-io7k9r | 1795470555177-gpj7jt | 1795470556860-sy07l7 | 1795470558992-svu7w5 | 1795470560640-a15lc3 |
| Z5_SBE (behind stair B, east) | 136.5,41.4 | 1795470593374-w1tds0 | 1795470585522-ywa2ox | 1795470589384-9894jj | 1795470591540-30w7qa | 1795470587505-v1hygs | 1795470594792-es3lq2 |
| Z5_C4 | 122,30.3 | 1795470606758-dzezv9 | 1795470608540-c6hm3u | 1795470610306-fr2yoj | 1795470612238-z8jnmf | 1795470614122-bw2hkp | 1795470615656-u08ib4 |
| Z5_PK (perk / vending) | 126.5,-4.9 | 1795470630255-4knpaj | 1795470632156-cshm79 | 1795470634039-xwirt3 | 1795470635755-us9otv | 1795470637738-qlwjjd | 1795470639380-ctmmoy |
| Z5_DECK (lounger) | 90.6,20.2 | 1795470693787-izqjyw | 1795470695753-vt4ks9 | 1795470697552-21chje | 1795470699536-2yjqlr | 1795470701904-kmdc3d | 1795470703201-5tyo92 |
| Z6_A (screen lit) | 108.5,52.9 | 1795470723635-tfq6lg | 1795470725452-f5zxwp | 1795470727284-ibab6a | 1795470729170-lo5z6j | 1795470731334-vrzjd3 | 1795470732900-n28djw |
| Z6_SE (corner) | 160,55.3 | 1795470771734-abfkjj | 1795470773482-3ktyyz | 1795470775249-duxter | 1795470777084-rliii2 | 1795470779133-tc2p1a | 1795470780616-3xub5h |
| Z6_E (NE) | 154.4,106.3 | 1795470799698-g56o3c | 1795470801565-ln69yv | 1795470803567-hbvxt1 | 1795470805266-e1x1i0 | 1795470807450-0r86s3 | 1795470808966-ahoo8i |
| Z6_H (hut) | 90.6,87.8 | 1795470863829-r32kyj | 1795470865548-e7zvhm | 1795470867369-fznebf | 1795470869130-ccnsn2 | 1795470871112-eql0tw | 1795470872713-3rdf3c |
| Z6_NW (corner) | 66.9,112.2 | 1795470911056-ehirv0 | 1795470912595-mlqkwx | 1795470914479-nl1q25 | 1795470915944-gi0ms9 | 1795470917895-iqzyd9 | 1795470919378-cq4o3r |
| Z6_G (gate pocket) | 70,63.9 | 1795470935243-z6pfnl | 1795470937110-bn0x1c | 1795470938877-2rq1h0 | 1795470940712-xnm289 | 1795470942929-34snav | 1795470944276-cxyeve |
| Z7_B1 (back lot) | 44,58.8 | 1795470981958-gg5c0x | 1795470983710-183mjl | 1795470985375-rfe70h | 1795470986993-ecglk6 | 1795470988944-z9j9b0 | 1795470990391-68lrgu |
| Z3_DRY (dryer arch) | 39.8,39.9 | 1795471004592-ung8hk | 1795471006407-hc6k3x | 1795471008156-g1ao3f | 1795471009990-07pgcu | 1795471011941-8dbpvn | 1795471013557-7k5pv5 |
| Z3_MIT (mitter) | 40,28.5 | 1795471024661-ykf0mb | 1795471026440-j36fzo | 1795471028156-r4q41l | 1795471029822-c2jzrj | 1795471031626-o7c8to | 1795471033039-8hw5w8 |
| Z3_BR18 (south brush) | 40,19.1 | 1795471043489-az8ixs | 1795471045289-ym6syv | 1795471047041-zo76iu | 1795471048605-euhjkp | 1795471050619-5rp4du | 1795471051943-pd1931 |
| Z4_LANE (past Door_CarWash) | 40,3.2 | 1795471061690-8nhmqd | 1795471063405-l1bsem | 1795471065106-lg5i1l | 1795471066840-0upn90 | 1795471068656-4je6rg | 1795471070056-hc9kay |
| Z7_R3b (road, owl lit) | 27.7,-50.9 | 1795471085638-1h4efx | 1795471087321-v4edwo | 1795471089173-qk49jz | 1795471090972-3yed8c | 1795471092857-s083ok | 1795471094237-v3l8b4 |
| Z7_B2 (Door_ShopBack) | 18.3,55.6 | 1795471113039-9m0kkv | 1795471114670-ajd08c | 1795471116371-93pytd | 1795471118271-pyhjze | 1795471120104-2464em | 1795471121704-0s0u0q |
| Z7_B4 (NW corner) | -18.8,60.5 | 1795471133453-huplka | 1795471135127-dngmqs | 1795471136819-z5f0h3 | 1795471138552-mq3grn | 1795471140505-ikm1a7 | 1795471142053-iyjk67 |

**Extra captures:**
- Z1_MIR_side `1795469566410-tfmoaw`, Z1_MIR_side2 `1795469567931-nopnn7` and Z1_MIR_below_recheck `1795475525131-2zmdom`: the mirror.
- Z5_SA_drum_close `1795470384784-2z24hy`: the drum at the stair A mouth.
- Z6_H_redcheck `1795470894913-0ilsag`: the condiments.
- Z1_ceil_slot `1795471263217-9k2b98`: the ceiling grid meets the east wall.

Z1G_* rows are the garage, part of zone Z1.

## To fix (builder)
1. **[A1] Back-lot barricades `Barriers/Barrier_s10_v001` at (-1.0, 70.35) and (29.0, 70.35):**
   - Move both 1.0 toward -Z so the full footprint sits on the asphalt slab.
   - Or fill the terrain at z 70-72, x -8..36 up to y 0.
2. **Minor:**
   - Shop posters: 0.01 closer to the wall.
   - Mirror C2/C4: Reflectance about 0.3 (optional).
   - `Bins/WheelieBin_red_3` (128, 35) is climbable.
   - Raise `SpeakerPost` 0.3.
   - Car-wash pads and drains: lift to about 55,55,60.
   - Fill in the menu board.
   - VendGlass crack.
