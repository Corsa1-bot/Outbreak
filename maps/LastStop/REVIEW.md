# Last Stop: play-test review (fifteenth map review, full method)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 54 six-view stops, images: 327)

| Zone | Verdict |
|---|---|
| Z1 Shop (store + garage) | PASS (minor only). Flyers_s4 / Flyers_s2 are flush. |
| Z2 Diner + storeroom (power) | PASS (minor only). The way into the power room is 7.33 wide; Flyers_s3 is flush; the lever works. |
| Z3 Car wash | PASS (minor only). I walked the whole tunnel through the brushes. |
| Z4 Laundry / Lane | **FAIL** (B2: bare asphalt strip in the diner-to-laundry doorway). Flyers_s5 is flush. |
| Z5 Motel + pool | **FAIL** (B3/A2: the player gets wedged under stair A; stair B has the same geometry). The lounger fix is verified (9.0 walkway). |
| Z6 Drive-in | **FAIL** (B1: three see-through fence slots of 0.6 to 0.95). The NW corner and Window_7_1 fixes are verified. |
| Z7 Back lot / Street / outskirts | PASS (minor only). The east road end is closed. |
| E1 wall-buys | PASS (all 3 boards sit 0.015 off the wall, with no overlaps) |

## How this run was done
- **Setup:**
  - Studio was in Edit, with TestLock "A" held by the lead. I kept it at "A" during the run.
  - Started Play and fired Client `Remotes.Party:FireServer("Solo","LastStop")`.
  - On the server, a 0.3 s loop:
    - player `DevGod`
    - MaxHealth/Health 1e6
    - `workspace.Zombies` cleared
    - FireRateMult 0.001, Reserve/Mag 0
  - Set Points 1e6 and `Open` on the 7 Zone models.
  - Sank 121 parts (`Door_*`, `Debris_*`, `Shutter_*`, `Buy_*`) by 60, with CanCollide and CanQuery off.
  - Client: ScreenGuis off. RenderSteps hid the rig, the `Arms` viewmodel, the `WatchFace` SurfaceGui and the `BossTag` billboard.
- **Walking:**
  - `Humanoid:MoveTo` with a 6 s timeout per waypoint.
  - One exception: after the stair A trap (see Z5), I moved my own character out of the wedge once, to (96, 3.2, 6). MoveTo and Jump could not free it.
- **Captures:**
  - screen_capture with camera_position/look_at at eye height (root + 1.6, so 4.6, or 14.6 on the galleries).
  - Six views at every stop: S (-Z), W (-X), N (+Z), E (+X), D 35° down, U 30° up.
- **Power:**
  - Power was **off** at the start.
  - I pulled the PowerLever myself: walked to (75.4, -13.1), aimed the camera at the lever and pressed E.
  - Result: `Power` = true, `PowerLeverAt` set.
- **Input watch:**
  - I logged InputBegan to a player attribute.
  - One foreign key (LeftAlt) arrived late in the run, about 100 s before the last road stop. No movement followed and there was no input after it.
- **Teardown:**
  - Stopped my server loop, then stopped my own Play.
  - In Edit: TestLock = nil, camera reset to Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## PR #214 fix verification
1. **Diner counter / power-room aisle: FIXED.**
   - `DinerCounter_s3` now ends at x 60.17. Rays at y 1.5/3.5 for z -17..-13 give 60.17 to `Wall062` (x 67.5), so the aisle is **7.33 wide**.
   - Walked (63.8,-20) → (63.8,-15) → (73,-12.5) in 0.3 / 0.3 / 0.5 s with no stall.
   - img: Z2D_B_E `1795463171432-eo8j12`, Z2D_ST_W `1795463254613-uz3qom`
2. **Flyers: FIXED.** The model-level gap to the wall collider is **-0.003** for all four (flush, seated 0.003 into the wall):
   - `Shop/Flyers_s4` (24.35, 4.47, 12.24) on Wall024
   - `Garage/Flyers_s2` (-25.65, 5.06, 2.96) on Wall041
   - `Diner/Flyers_s3` (77.36, 5.15, -6.65) on Wall061 (img Z2D_ST_N `1795463256429-fan9ph`)
   - `Laundry/Flyers_s5` (84.66, 4.79, -35.90) on Wall074
3. **Pool lounger: FIXED.**
   - `Pool/Lounger_s1` now stands at x 85.3. Its frame ends at x 86.37 and the deck is clear to `Fence029` (x 95.40), so the walkway is **9.03 wide**.
   - Walked (91, 0) → (91, 22) in 0.7 s per leg.
   - img: Z5_DECK_S `1795463419624-d99d0t`, Z5_DECK_D `1795463427008-u2mns1`
4. **Drive-in NW corner: FIXED.**
   - 0 misses for angled rays at y 1/2.5/4 from (62.5, 118.5) over 0-90°: 0 of 93.
   - Straight +Z rays over x 61.1..63 found one 0.1 sliver at x 61.15-61.2, which is under the rule.
   - img: Z6_NW_corner `1795464228606-rbekc7`, Z6_NW_N `1795464224958-axgg7d`
5. **East road end (x 80.3): FIXED.**
   - `Street/Chainlink5` spans z -44.9..-40.0 at x 80.3. Its north end meets the diner east wall (collider Wall052 starts at z -40.0), with no slot.
   - The closed alley behind it (x 80.5-83.5, z -40..-36) is outside the play area.
   - img: Z7_REND_E `1795463114738-5u2v11`, Z7_REND_D `1795463116686-tuwzk6`, Z7_REND_U `1795463118066-kuu3or`
6. **Window_7_1 panel (x 69-74, z 120): no new slot.** 0 misses for straight rays (x 69..74, step 0.05, 4 heights) and 0 for the angled fan from (71.5, 117).

## Power-on checks (after my lever pull)
- **Fuse box (`FuseGlow`):**
  - Before power: indicator row dark, lever handle up (Z2D_PW_E `1795463213566-0gzmd8`).
  - After power: 6 indicators lit (amber/red), caged lamp lit, lever handle down, red arrow and "POWER" readable (Z2D_PW_E_after `1795463239817-81liag`, Z2D_PW_U_after `1795463241531-zaz041`).
- **Diner pendants:** dark before power and lit amber after (Z2D_ST_W `1795463254613-uz3qom`, Z2D_MG_W `1795463276212-piyoe4`).
- **Drive-in screen:** lit, a pale grey-blue projection with a black mountain silhouette. It is not glare-white and reads from the courtyard and the lot (Z6_A_N `1795463954950-509wzs`, Z6_B_N `1795463975800-sx65sv`).
- **Owl neon:** lit red with amber eyes and perch, readable from the road and not glare-white (Z7_R3b_E_owl `1795465085940-j35k8l`, Z7_R3b_U `1795465089355-awsxvx`).
  - Before power it was an unlit dark board (Z7_R3_U `1795463097118-ay2wff`).

## Findings (A-E)

### Z1 Shop: PASS (minor only)
- Minor (A3, at the tolerance edge): `Shop/Poster_s1..s5` sit **0.051** off their walls (rule: >0.05).
  - Positions: (-21.47,6,8.70), (21.83,6,8.71), (-24.29,6.02,14.47), (24.29,5.98,27.53), (22.98,7.58,47.30).
  - Not visible in the captures. Fix: nudge each about 0.01 toward the wall.
- Minor (carried over): the `Shop/ConvexMirror` (-23.2, 10.1, 9.8) bracket. This run did not re-measure it.

### Z2 Diner + storeroom: PASS (minor only)
- Minor (carried over): the menu board is a black panel with blank stripes (Z2D_B_N `1795463169615-vbjtea`).

### Z3 Car wash: PASS (minor only)
- **Walked the whole tunnel**, every leg in 0.3-0.6 s with no stall:
  - back lot → (29,45) → north bay (39.8,45) → dryer arch z 38.2 → brush z 31.5 → mitter z 26.5 → brush z 18.5 → spray z 11.5 → z 6 → lane z 1.4
  - and back the same way.
  - The brushes and the mitter are non-colliding as designed.
- Minor (carried over): the conveyor rubber pads and floor drains are pure-black rectangles that read as holes. Lift them to about 55,55,60.
  - img: Z3_DRY_D `1795464415833-61pxs3`, Z3_BR18_D `1795464455382-bo3733`

### Z4 Laundry / Lane: FAIL
- **[B2] (83.5-84.4, 0.0, z -34..-26): bare asphalt strip in the diner-annex → laundry doorway.**
  - Down-rays at z -30 hit `Static_Floors_0_C0` up to x 83.5, then `Static_Ground_0_C0` (Asphalt, y 0.00) for x 83.75-84.25, then laundry floor from x 84.5.
  - The doorway was cut through the laundry west wall (Wall074/Wall076 thickness) with no floor or threshold under it, so a 0.9-wide strip of road asphalt shows between the grey annex floor and the checker floor.
  - Fix: add a threshold plate like the other door frames' `_C6` sill (x 83.45-84.55, z -34..-26, top y 0.06), or extend the laundry floor west to x 83.5.
  - img: Z4_L1_D `1795463332077-fs6wt9` (dark gritty band left of the checker floor), Z4_L1_S `1795463325028-c7oeos`
- The lane strip east of the car wash ends at the `Lane/Chainlink11` fence (x 47.1, z -5..6). That is a closed dead end and the motel is reached through the laundry door. This is noted for the route map, not a defect (Z4_LANE_E `1795464483613-9pg5tv`).

### Z5 Motel + pool: FAIL
- **[B3/A2] (84.5-86.3, 0-3, z -2..+4): stair A traps the player.**
  - The strip between the west pool fence (`Fence037/038`, x 84.5) and the side of `Motel/Stair10` (x 86.1) is 1.6 wide and open to the sky.
  - Under the stair, the underside slopes from 9.4 (z -10) down to 0.3 (z +4).
  - A MoveTo that slid along the fence carried my character into the wedge at **(85.88, 3.05, 3.05)**. After that:
    - every MoveTo (N, S, E) stalled for 6 s
    - three Jump attempts did not move it
  - Probe rays at the trap: fence 1.4 to the west, stair mesh 0.0-0.7 to the east and above.
  - Zombies pathing along the fence will wedge there too.
  - Fix: close the space under and beside stair A with solid, visible stair skirt or side panels from the ground to the stringer (x 84.5-91, z -10..+5), or a filler block, so nothing can walk in where clearance is under 5.5.
  - img: Z5_C1_W `1795463389680-nq0k5z` (the open underside and the strip by the fence)
- **[B3/A2] (z 43.6-45.5, x 121-134): stair B has the same geometry** (measured, not walked).
  - `Stair10_v001` side at z 43.6 and the north fence (`Fence034/035`, z 45.5) leave a 1.9-wide open strip.
  - The underside is open from the south and slopes from 9.4 (x 135) to 0.3 (x 121).
  - Fix: same skirt/filler for x 120-135, z 37.5-45.5.
  - img: Z5_SB_E `1795463591450-1df5rw`
- Minor (carried over):
  - VendGlass has no crack and the unit windows are flat panels.
  - The stair B top `Rail2` gap was not re-measured this run. Its end sits at (135.48, 11.85, 43.9).
- **Walked:**
  - courtyard loop and the west deck
  - stair A up to the north gallery (z -13.2), then east to x 131
  - east gallery z -9 → 41
  - stair B down to (119, 3.2, 41) in 0.2-0.4 s per leg, with no stall this time
  - the pool deck east and south
- Note: the drained pool is walkable: I walked in at (98,10) → y -5 and out over the shallow steps at (98,4) → (98,-1). This is intended (shallow-end steps), noted only.

### Z6 Drive-in: FAIL
- **[B1] (149.9-150.7, 0-7, z 46): see-through slot in the drive-in south fence, about 0.8 wide.**
  - The slot is between the `DriveIn/Chainlink10_nl` end post (C1 at x 149.75) and the start of `DriveIn/Chainlink15_nl` (x 150.73, which has no post at that end).
  - Rays at 5 heights through x 149.975-150.70 pass in both directions. A fan from (150.3, 47.5) leaks at 261-282°.
  - It is not walkable (no escape in the flood fill), but it reads as a hole.
  - Fix: extend `Chainlink15_nl` 0.8 west to x 149.9, or add a post at (150.3, 46).
- **[B1] (166, 0-7, z 49.5-50.5): SE corner slot, about 0.95 wide (regressed: last run measured 0.2).**
  - The slot is between the `DriveIn/Chainlink3_nr_v001` end post (C1 at z 49.35) and the start of `DriveIn/Chainlink10_nr` (z 50.48).
  - Rays at 5 heights through z 49.59-50.47 pass from both sides.
  - Fix: extend `Chainlink10_nr` (or `Chainlink3_nr_v001`) to close z 49.5-50.5, or add a post at (166, 50).
  - img: Z6_SE_D `1795464021015-fnf7co` (two posts with a clear gap between the panels), Z6_SE_S `1795464014293-inl88r`
- **[B1] (60.2-60.8, 0-7, z 50): corner slot, about 0.6-0.7 wide.**
  - The slot is between the end of `BackLot/Chainlink12` (x 60.2) and the start of `DriveIn/Chainlink10_nl` (x 60.98), at the gate-pocket corner.
  - It looks into the enclosed yard behind the car wash.
  - Fix: extend `Chainlink12` to x 61.0, or add a corner post at (60.6, 50).
- Minor (carried over):
  - `DriveIn/SpeakerPost` (114, 105.4) base is still sunk **0.30** (A1 limit 0.15).
  - The plain condiment table and shuttered snack hut (Z6_H_W `1795464201308-lge8nt`).
- Route note: the yellow pickup (`Car_pickup_yellow_9_w1_lod2`, x about 117, z 88-104) plus the SpeakerPost make a dead-end pocket at (115.6, 105.4). Walking around the pickup's south end works. This is not a blocked route, since the aisle is 9+ wide elsewhere.

### Z7 Back lot / Street / outskirts: PASS (minor only)
- East road end closed (see fix 5). The x -62 car-park edge is still continuous (Z7_WEDGE_W `1795462922309-zwfv9q`).
- The back-lot north fence (z 70) and the NW corner (-26, 58-70) are closed (Z7_B4_N `1795464557912-fskr8t`, Z7_B4_D `1795464561161-5kv092`).
- Outskirts: layered tree line with undergrowth, poles, wrecks, the smoking burnt-out car and the moon. No flat empty land in any capture (Z7_R2_S `1795463065103-r4il69`, Z7_D_S `1795462993089-6ssr7z`).
  - Minor (carried over): the verge bushes are faceted, rock-like shapes.

## Scripted sweeps (Server, read-only)
1. **Float / sink:**
   - 62 small prop models were checked by raycasting down from their lowest visible point. The only hits were wall-mounted or hanging items (flyers, posters, clipboards, pendants, the lever), which are intended.
   - `DriveIn/TrashCan_s1` x2 sit at 0.05, on the limit.
   - 84 larger grounded props (cars, barriers, loungers, bins, booths, washers) were checked by best contact. One hit: `SpeakerPost` sunk 0.30 (minor).
2. **Off-wall:**
   - The 4 PR flyers are flush at -0.003.
   - 75 thin vertical parts within 1.2 of a wall were checked. Shop posters are at 0.051 (minor) and clipboards at 0.035 (OK).
   - The rest are not wall items (motel AC units 0.25, gondola sides, washers, the lever).
3. **Clip (`GetPartsInPart` vs Colliders, 1622 prop parts):** every overlap above 0.3 is intended seating:
   - BoardedGlass in the window sockets (1.0)
   - the roll-up in the wall ends (0.65-0.77)
   - DivingBoard/PoolLadder at the pool-edge collider (0.6)
   - the Stair10 top into its landing collider (0.46)
   - chain-link panels in their own fence colliders (0.35)
4. **Wall-buys:** SMG (8.5,5.2,47.46), Shotgun (-61.46,5.4,10), MG (79.46,5.4,-21). Each is 0.015 off the wall with no overlap with frames or props inside a 0.3 margin.
5. **Rails / fences:**
   - Endpoint and joint sweep of 82 runs, with visible fences plus the wall colliders as a building proxy, because `Static_Walls_0` has CanQuery off.
   - Real slots: x 149.9-150.7 at z 46 (0.8), the SE corner at 166, z 49.5-50.5 (0.95), and 60.2-60.8 at z 50 (0.65).
   - All other large values are corners, or the bought-open gates (`Debris_DriveIn` x 104-114 at z 46, `Debris_DriveInGate` x 61 at z 60-70).
   - The (84.45, z 46-50) corner has only 0.3 slivers.
6. **Window sockets:**
   - All 12 framed windows have the frame centred (lateral and vertical offset 0.00), a 6.6 frame around the 6.0 opening, frame bottom at 2.7 and opening sill at 3.0.
   - The 7 fence/barricade windows (3_1, 3_2, 5_1, 5_2, 6_3, 7_1, 7_2, 7_3) have no frame by design.
   - Planks pushed sideways out of the opening (overhang 0.5-1.5 on 1_2, 1_4, 2_1, 2_2, 4_3) are torn planks from gameplay (`Planks` attr 0-4 at round 40), not layout.
7. **Escape flood fill:** player collision group "Players", from (3,-12).
   - 2-stud grid with a 0.9 spherecast: 5117 cells, **0 outside** x -72..169 / z -71..121.
   - 1-stud grid with a 0.4 spherecast: 22493 cells, **0 outside**.
   - No walkable escape; the fence slots above are visual only.

## BLOCKED routes
- **Hard trap (finding):** stair A wedge at (85.88, 3.05, 3.05). The character could not move or jump out.
- **Waypoint errors (into props or walls, rerouted, not blocks):**
  - the shop gondola (10,19)
  - the shop counter (-8,28)
  - the pump islands (0,-27) and (17,-13)
  - the shop front wall west of the door (8,4)
  - the laundry door corner (86.7,-25.6)
  - the laundry washer row (92,-31)
  - the courtyard x 84.5 fence when heading to the lane
  - the car wash west wall (34,48)
  - the yellow pickup (118,95)
  - the concession hut (68,78)
  - the north-gallery rail at the top of stair A (96,-12.7)

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35° down/30° up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | 0.3,34.6 | 1795462651371-d8i8su | 1795462652572-qki9fy | 1795462653836-ucizqf | 1795462655035-w8gvxi | 1795462656443-i1qbjy | 1795462657637-0q9b6x |
| Z1_SMG | 8,41.3 | 1795462676621-vu35ca | 1795462678453-tjv6zt | 1795462680102-chq1v8 | 1795462681718-x84rr6 | 1795462683234-25cshm | 1795462684952-zcl7ep |
| Z1_E (Flyers_s4) | 19.9,15.6 | 1795462705218-czggxa | 1795462706935-i9m0f2 | 1795462708718-qv0azo | 1795462710367-r0le1y | 1795462712217-mr7wug | 1795462713852-lqyezz |
| Z1_F | -1.3,18.1 | 1795462749983-hzcj92 | 1795462751749-u0mkl5 | 1795462753334-4sfhmr | 1795462755050-xdqyv7 | 1795462756648-xu7t7x | 1795462758317-cvp9vo |
| Z1_W | -13.7,34.5 | 1795462776083-dvfp75 | 1795462777699-89j0e3 | 1795462779198-jri25n | 1795462780866-mxq7cy | 1795462782564-8fgc3z | 1795462784115-txakb0 |
| Z1G_A (Door_Garage) | -29.4,20 | 1795462796713-lxoi0i | 1795462798380-52n0em | 1795462799929-974vpy | 1795462801697-lca6r5 | 1795462803379-u1mt36 | 1795462804829-4kyfcn |
| Z1G_B | -41,19.4 | 1795462816312-xum6dl | 1795462817945-jk44xg | 1795462819482-dhu10f | 1795462821145-sbvyly | 1795462822946-0pkeml | 1795462824428-fqbsmw |
| Z1G_SG (wall-buy) | -53.5,12.1 | 1795462834762-37w1jl | 1795462836427-48ect9 | 1795462838061-2rnh8t | 1795462839778-jc6d31 | 1795462841646-ofyeow | 1795462843128-2hb2g3 |
| Z1G_C (roll-up) | -50.4,-2.8 | 1795462856178-qpmh3z | 1795462857943-xsx5u3 | 1795462859845-tg9hq1 | 1795462861510-a6xh1o | 1795462863309-85dmlq | 1795462865154-rh4zhv |
| Z1G_D (Shutter) | -39.4,-6.9 | 1795462876898-d0eokx | 1795462878577-n9xwvg | 1795462880244-8towbb | 1795462881844-kve94w | 1795462883727-fkgvom | 1795462885478-jtt8ua |
| Z7_RU (roll-up outside) | -50.4,-18.7 | 1795462899892-mmekiz | 1795462901957-g1hxsn | 1795462903743-lovx0l | 1795462905275-cjxrsm | 1795462907296-zk5o7i | 1795462908659-9qlk6v |
| Z7_WEDGE (x -62 edge) | -58,-26.6 | 1795462920592-a0e888 | 1795462922309-zwfv9q | 1795462924192-7doizp | 1795462925774-6zccwf | 1795462927595-aygre9 | 1795462928825-kebo31 |
| Z7_B | -48.3,-37.2 | 1795462941493-ymnzv5 | 1795462943225-yl57i5 | 1795462944892-6e0lqz | 1795462946525-wngh1a | 1795462948564-bdg4bs | 1795462949539-wvvyit |
| Z7_C | -27.2,-39.9 | 1795462971706-iwypxu | 1795462973357-0wsjkk | 1795462974958-b4ub2d | 1795462976607-0np858 | 1795462978278-9oysp3 | 1795462979623-fc3vln |
| Z7_D | 0,-35.5 | 1795462993089-6ssr7z | 1795462994774-4o3oip | 1795462996574-3j5qh2 | 1795462998005-wofebc | 1795462999624-eid0fn | 1795463001024-72gmy4 |
| Z7_F (forecourt) | 8.3,-2.7 | 1795463023055-l2iobu | 1795463024690-95q4nk | 1795463026475-bbate5 | 1795463027920-1s0gq3 | 1795463029721-22ku2j | 1795463031138-yvxnvh |
| Z7_E | 23.6,-19.1 | 1795463044593-2s9537 | 1795463046323-2vgzio | 1795463047805-qrhoih | 1795463049603-srpsvw | 1795463051520-h2cyor | 1795463052888-l4m8mh |
| Z7_R2 (road) | 7.9,-55.5 | 1795463065103-r4il69 | 1795463066836-wxaofs | 1795463068670-l8cjg0 | 1795463070203-o2kswp | 1795463072103-3sqaed | 1795463073502-jm967m |
| Z7_R3 (road, pre-power) | 59.4,-48.1 | 1795463088086-up1qaq | 1795463090038-4temi8 | 1795463091986-sshw90 | 1795463093601-kukcra | 1795463095538-f2cv4p | 1795463097118-ay2wff |
| Z7_REND (east road end) | 75.3,-43.2 | 1795463109086-u92t0v | 1795463110919-06kxzt | 1795463113035-fz8cqp | 1795463114738-5u2v11 | 1795463116686-tuwzk6 | 1795463118066-kuu3or |
| Z2D_A (Door_Diner) | 43.7,-23.8 | 1795463144783-ftja58 | 1795463146484-pgcuog | 1795463148383-u9t8gm | 1795463150183-mt3hj0 | 1795463151900-250puf | 1795463153633-1njw39 |
| Z2D_B (counter end) | 59.9,-24.4 | 1795463165916-ny1amd | 1795463167798-g3jfr2 | 1795463169615-vbjtea | 1795463171432-eo8j12 | 1795463173148-m1od31 | 1795463174917-tyscf4 |
| Z2D_PW (power, before) | 72.1,-12.8 | 1795463207950-c452cv | 1795463209865-lzp4d7 | 1795463211814-4ynq75 | 1795463213566-0gzmd8 | 1795463215464-iisbg8 | 1795463217049-widoea |
| Z2D_ST (storeroom, after) | 74,-9.7 | 1795463252783-sal211 | 1795463254613-uz3qom | 1795463256429-fan9ph | 1795463258314-z891za | 1795463260113-dlkn5b | 1795463261800-obkhzp |
| Z2D_MG (wall-buy) | 74.1,-22.9 | 1795463274278-2kcu2m | 1795463276212-piyoe4 | 1795463278229-dhf0mx | 1795463279909-v6oh3y | 1795463281781-xn3a0n | 1795463283378-x5gcxs |
| Z4_L1 (laundry door) | 86.9,-26.3 | 1795463325028-c7oeos | 1795463326641-nkkw1a | 1795463328329-9rqfwq | 1795463330193-fecjz3 | 1795463332077-fs6wt9 | 1795463333659-cz2r1n |
| Z4_L2 (laundry) | 96,-24.5 | 1795463366909-tfvojf | 1795463368391-uhf8s5 | 1795463370074-jzqj7c | 1795463371739-t5f7jl | 1795463373725-89sd71 | 1795463375206-348rb1 |
| Z5_C1 | 97.5,-10.9 | 1795463387757-yx6lfl | 1795463389680-nq0k5z | 1795463391239-8k0sim | 1795463393007-vjidth | 1795463395040-2q2ylf | 1795463396372-jobiz3 |
| Z5_DECK (lounger) | 90.8,21.2 | 1795463419624-d99d0t | 1795463421458-s6ask8 | 1795463423239-bwthau | 1795463425255-lf0why | 1795463427008-u2mns1 | 1795463428456-1htlg3 |
| Z5_G1 (north gallery) | 93.2,-13.1 (y14.6) | 1795463522602-nmp6ux | 1795463524233-d7z7hy | 1795463525952-l1dyc0 | 1795463527834-gvadep | 1795463529701-5ul6o0 | 1795463531133-k9hepg |
| Z5_G3 (east gallery) | 137,-1.5 (y14.6) | 1795463546399-antp7d | 1795463548216-e4pxeu | 1795463550066-qo4isc | 1795463552051-2p4yrx | 1795463553851-la7mcq | 1795463555366-4wnygq |
| Z5_SB (stair B foot) | 120,41 | 1795463585798-t78kjq | 1795463587665-b0h5yj | 1795463589465-iycvf5 | 1795463591450-1df5rw | 1795463593248-g4j522 | 1795463594697-sw3pux |
| Z5_C5 (Debris_DriveIn) | 106.9,39.2 | 1795463609214-x2rmhu | 1795463610932-nbr7j3 | 1795463612731-tb41gc | 1795463614549-oyg3o2 | 1795463616480-0yif61 | 1795463617997-pg3ef0 |
| Z5_C4 | 122,30.4 | 1795463631431-gynydk | 1795463632931-uuxl0r | 1795463634714-tlcpet | 1795463636397-rixuuk | 1795463638164-yccv3x | 1795463639613-fm2k6m |
| Z5_C3 (lounger s2) | 131.8,11.9 | 1795463653533-pzqiwo | 1795463655262-reiyic | 1795463657112-se88d2 | 1795463659183-2wjelv | 1795463660895-b7wkim | 1795463662545-f6vs4r |
| Z5_PK (perk / vending) | 125.9,-6.3 | 1795463675078-ylcri4 | 1795463676827-8iqkty | 1795463678579-2n1rsl | 1795463680277-dc97zv | 1795463682177-n6afkv | 1795463683645-8e4iwy |
| Z5_C2 | 111.8,-7 | 1795463694927-i5s5sh | 1795463696627-zdg275 | 1795463698444-lnw0wx | 1795463700262-0gws3a | 1795463702178-cv9gdc | 1795463703594-cakvf2 |
| Z6_A (screen lit) | 109,54.5 | 1795463951286-x4b8y0 | 1795463953084-oqqksy | 1795463954950-509wzs | 1795463956801-kbag71 | 1795463958668-75ohp4 | 1795463960032-0f3k40 |
| Z6_B | 113,75.6 | 1795463972417-c525sk | 1795463974066-havagz | 1795463975800-sx65sv | 1795463977559-ltvb65 | 1795463980095-80mhj6 | 1795463981168-bczjdn |
| Z6_C | 136.9,78.7 | 1795463993316-lztvv0 | 1795463994700-yecut0 | 1795463996366-7onjun | 1795463998066-pozr1x | 1795464000084-rjpn87 | 1795464001465-011hzg |
| Z6_SE (corner slot) | 160.8,54.5 | 1795464014293-inl88r | 1795464015779-0wjjt4 | 1795464017282-wijqzw | 1795464018865-tmogel | 1795464021015-fnf7co | 1795464022314-pv3mm9 |
| Z6_E (NE) | 154.2,108 | 1795464046798-m5aa1b | 1795464048373-6zudtj | 1795464050015-8onroi | 1795464051715-wr42h3 | 1795464053532-p2typv | 1795464054797-9907nn |
| Z6_D | 123.6,107.6 | 1795464065012-qpmf33 | 1795464066647-s48qzm | 1795464068297-p9uucq | 1795464069896-obc5a9 | 1795464071764-8l1mci | 1795464073028-43rgdv |
| Z6_H (hut) | 89.7,87.3 | 1795464199693-odljsh | 1795464201308-lge8nt | 1795464202908-s9ot80 | 1795464204708-nspddh | 1795464206692-pe909j | 1795464208091-wosjsz |
| Z6_NW (corner) | 67,112.2 | 1795464221141-lyxvj9 | 1795464223074-jo5p42 | 1795464224958-axgg7d | 1795464226691-f2njuh | 1795464230541-ai5oy8 | 1795464231806-1bzgew |
| Z6_G (gate pocket) | 69,63.5 | 1795464321504-nwguhb | 1795464323255-cvayfh | 1795464325087-jzs4d4 | 1795464326820-z83ul9 | 1795464329004-e0javn | 1795464330335-35kbvu |
| Z7_B1 (back lot) | 43.2,58.5 | 1795464342068-voiu3w | 1795464343768-wu2n1b | 1795464345453-zv2841 | 1795464347171-wjt4eg | 1795464349170-7pmci0 | 1795464350402-gi5qlx |
| Z3_DRY (dryer arch) | 39.7,39 | 1795464408501-rf5m65 | 1795464410316-gtcbcg | 1795464412032-qrzif9 | 1795464413865-10m7i6 | 1795464415833-61pxs3 | 1795464417530-q11rfz |
| Z3_MIT (mitter) | 40,27.2 | 1795464430641-cuvrdt | 1795464432497-67yu7v | 1795464434483-5abyzs | 1795464436014-flu0k6 | 1795464437999-h6c5wt | 1795464439569-dgsfbw |
| Z3_BR18 (south brush) | 40,19.4 | 1795464448714-hv091f | 1795464450331-t60fcc | 1795464451980-4nyioo | 1795464453531-upmzew | 1795464455382-bo3733 | 1795464456830-56e91u |
| Z4_LANE (past Door_CarWash) | 40,2.2 | 1795464478949-lq8eb7 | 1795464480498-6zojf8 | 1795464481964-o0cpd1 | 1795464483613-9pg5tv | 1795464485366-tetd4j | 1795464486582-0dft06 |
| Z7_B2 (Door_ShopBack) | 17.8,56.4 | 1795464535096-k12trw | 1795464536630-k02iy6 | 1795464538244-jz9xqi | 1795464540045-pqr0co | 1795464541862-lr75ry | 1795464543411-ufdp15 |
| Z7_B4 (NW corner) | -19.4,62.7 | 1795464554628-isb66s | 1795464556144-3cea8q | 1795464557912-fskr8t | 1795464559460-om11he | 1795464561161-5kv092 | 1795464562593-jflh6f |
| Z7_R3b (road, owl lit) | 29.1,-51.9 | 1795465080374-fw4ndm | 1795465082272-cc3wdl | 1795465084122-yzhu17 | 1795465085940-j35k8l | 1795465087872-t2cd2c | 1795465089355-awsxvx |

**Extra captures:**
- Z2D_PW_E_after `1795463239817-81liag` and Z2D_PW_U_after `1795463241531-zaz041`: the fuse box after power.
- Z6_NW_corner `1795464228606-rbekc7`.

Z1G_* rows are the garage, part of zone Z1. The Z1_C and Z1_SMG views were taken before the WatchFace was hidden; the watch shows at the bottom edge, and the map views are still valid.

## To fix (builder)
1. **Stair A:**
   - Close the strip and underside between the x 84.5 pool fence and `Motel/Stair10` (x 84.5-91, z -10..+5).
   - Use a visible skirt, side panels or a filler, so no walkable space has clearance under 5.5. It currently traps the player at (85.9, 3, 3).
2. **Stair B:** the same treatment for `Stair10_v001` (x 120-135, z 37.5-45.5).
3. **Laundry doorway threshold:** add a floor/sill plate at x 83.45-84.55, z -34..-26 (top y 0.06) over the bare asphalt strip.
4. **Drive-in south fence:** close x 149.9-150.7 at z 46. Extend `DriveIn/Chainlink15_nl` 0.8 west, or add a post.
5. **SE corner:** close z 49.5-50.5 at x 166, between `Chainlink3_nr_v001` and `Chainlink10_nr`. This slot regressed from 0.2 to 0.95.
6. **Gate-pocket corner:** close x 60.2-60.98 at z 50, between `BackLot/Chainlink12` and `DriveIn/Chainlink10_nl`.
7. **Minor:**
   - Raise `SpeakerPost` by 0.3.
   - Nudge `Shop/Poster_s1..s5` 0.01 toward the wall.
   - Lift the black car-wash pads and drains to about 55,55,60.
   - Fill in the menu board.
