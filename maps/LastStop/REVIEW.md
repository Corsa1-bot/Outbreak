# Last Stop: play-test review (twelfth map review, full method)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 54, images: 335)

| Zone | Verdict |
|---|---|
| Z1 Shop | PASS |
| Z2 Garage | PASS |
| Z3 Forecourt + road | PASS (minor only) |
| Z4 Diner + storeroom (power) | PASS (minor only) |
| Z5 Car wash + back lot + lane | **FAIL** (B1 fence gap at the back-lot NW corner) |
| Z6 Motel (laundry, courtyard, galleries, stairs) | PASS (minor only) |
| Z7 Drive-in | **FAIL** (B1 fence gap in the north line by Window_7_2) |
| World / outskirts | PASS (notes only) |
| E1 wall-buys | PASS |

## How this run was done
- **Setup:**
  - Studio was in Edit and TestLock was nil, so I set it to "R".
  - Started Play. The Client `Remotes.Party:FireServer("Solo","LastStop")` call reached `GameState` Playing.
  - Server: DevGod, FireRateMult 0.001, Reserve 0, Mag 0, `Open` set on all 7 Zone models.
  - Every part under `Door_*` / `Debris_*` / `Shutter_*` and every `Buy_*` buyable was sunk 60 with CanCollide and CanQuery off (130 parts).
  - A server loop kept health at 1e6 and cleared `workspace.Zombies`.
- **Client:**
  - All ScreenGuis and the `BossTag` billboard were off.
  - A RenderStep hid the character, the viewmodel `Arms` and the watch SurfaceGui (LocalTransparencyModifier = 1).
- **Walking:** `Humanoid:MoveTo` only, with a 6 s timeout per waypoint. No teleports and no Edit captures.
- **Captures:** at every stop, eye = root + 1.6 (the HRP sits about 3 above the floor, so eye height is about 4.6).
  - Six views: yaw 0 (S, -Z), 90 (W), 180 (N), 270 (E), 35 deg down and 30 deg up.
  - I used `screen_capture` with camera_position/look_at, which works in Play with the hidden rig, and called `RequestStreamAroundAsync` before each leg.
- **Power:**
  - I walked to (75.9,-12.1), 3.2 studs from the PowerSwitch, with the camera pinned on it (yaw 270), and pressed E with `user_keyboard_input`.
  - Result: `Power` = true and `PowerLeverAt` was set. The `PowerLever` pivot rotated to Z -110 deg and the handle parts dropped from y 5.3 to y 3.0-3.9 (pulled down).
- **Car wash:**
  - I walked the full tunnel through every arch: dryer z 37.5, brush 31.5, mitter 25, brush 18, spray 11, door z 6, out to the lane z 1.
  - Then I walked back north through all of them to the dryer (stopped at z 36.7, 0.4 s per leg, no stall). The brush arches no longer collide.
- **Not tested:** E2/E3 (viewmodel, sounds), which Lane B owns. B5 (buyables block until bought) was not tested because all blockers were sunk for the walk.
- **Game state:** the round counter reached 32 during the walk, so zombies tore some planks: Window_2_1 and Window_4_3 have 0 planks, Window_4_1 is half planked. That is gameplay state, not a build defect.
- **Cleanup:** I unbound the camera and the hide steps, stopped my own Play and set TestLock back to nil.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## Findings (A-E)

### Z5 Car wash + back lot: FAIL
- **[B1] (-26, 0-7, 67.9-69.8): open gap in the back-lot fence at the NW corner.**
  - The west run `BackLot/Chainlink10_nr` (x -26) stops at z 67.9 and the north run `BackLot/Chainlink10` (z 70) starts at x -26, z 69.8. That leaves two separate posts with about 1.9 studs of open ground between them, and a dirt path in the woods runs straight through the slot.
  - Collision is also open: `Colliders.Fence020` ends at z 68.0 and `Fence006` starts at z 69.5. Players are still stopped by `PlayerWalls.Edge_BackS`/`Edge_BackW`, and the slot is narrower than the zombie agent (radius 1.8). It reads as a hole in the fence and an exit.
  - Fix: extend `Chainlink10_nr` (or add a 2-stud chain-link panel and corner post) so the west run meets the north run at (-26,70), and extend `Fence020` to z 69.5.
  - img: Z5_B4_NWgap `1795431476245-8vegzw`, Z5_B4_W `1795431479729-8ved19`, Z5_B3_W `1795430935210-yqbbnw`
- [B1] minor, (61-64, 70): fence stub.
  - The back-lot north fence `BackLot/Chainlink10_nl` (x 54.5-64) runs 3 studs past the drive-in west fence (x 61) and ends loose inside the drive-in lot.
  - Fix: trim it to end at x 61 (or swap in a 6.5-stud `Chainlink7` panel).
  - img: Z7_G_W `1795430868813-yea7xl`
- [C] minor: the conveyor's rubber pads (`CarWash/Conveyor40_C4`, Rubber, colour 28,28,28) render as pure-black rectangles on the tunnel floor and read as holes.
  - Fix: lift the colour to about 55,55,60 or use DiamondPlate.
  - img: Z5_SPR_D `1795431020890-4z7xcm`, Z5_DRY_D `1795430972693-x8simg`
- The dryer arch (z 37.5) was reached from both directions. The brush and mitter arches don't block (0.3-0.5 s per leg).
- Accepted limitation: the mitter curtains hang to eye height (Z5_MIT_S `1795430998022-cvh13r`, Z5_MIT_N `1795431001071-8du90q`).

### Z7 Drive-in: FAIL
- **[B1] (160.1-162.4, 0-7, 120): open gap in the north fence.**
  - The `Barriers/Barrier_s10_v002` wall around Window_7_2 ends at x 160.1, and the next run, `DriveIn/Chainlink3_nr`, starts at x 162.4. That leaves 2.3 studs of open slot where grass and trees show through.
  - Collision is open there too: `Colliders.Wall125` ends at x 159.9 and `Fence066` starts at x 162.4. Players are stopped by `PlayerWalls.Edge_DriveS`, and the slot is narrower than the zombie agent. Visually it is a gap in the perimeter.
  - Fix: replace `Chainlink3_nr` with a run that starts at x 160.1 (a 5.5-stud panel), or add a 2.3-stud panel and post, and extend `Fence066` to x 160.
  - img: Z7_E_NEgap `1795431429382-ojbk15`, Z7_E_N `1795431430982-jiseyh`
- [B1] minor, (61.0-61.9, 120): a 0.7-stud slot at the NW corner between the `Chainlink10_nr` end post (x 61, z 119.9) and the Window_7_1 barricade (x 61.9).
  - Fix: nudge the barricade or the fence so they touch.
- The drive-in screen is lit after power: a pale projection with a mountain silhouette, no glare-white (Z7_A_N `1795430719368-luz9sm`, Z7_B_N `1795430760185-8ess8e`, Z7_D_U `1795430833795-lrxrgg`).
- Carried-over minors: the plain condiment table and the shuttered snack hut (Z7_H_W `1795430848313-x39cmk`).

### Z1 Shop: PASS
- The SMG board is flush, 0.02 from `Colliders.Wall015`, with a 5.14 centre height, 2.2 studs clear of DoorFrame8 and no overlaps (Z1_SMG_N `1795429591780-8glyei`).
- The coolers have glass and cracks, the floor spill rests on the floor, and the posters sit 0.03 off the wall.
- The ConvexMirror (-23.3,10.1,9.7) stands 0.56 off both walls, but its top meets the CeilGrid at y 11.0, so it is ceiling-hung. OK.

### Z2 Garage: PASS
- The Shotgun board is flush (0.02 from Wall037), 4.4 studs from the window frame, at a 5.38 centre height (Z2_SG_W `1795429751706-nrvhda`).
- Rollup, lift car, tool chests and tyres are fine. Window_2_1 lost its planks to rounds (gameplay).

### Z3 Forecourt + road: PASS (minor only)
- [C1] minor: the verge bushes are still faceted, rock-like shapes (carried over, Z3_R2_S `1795430072876-0w6laq`).
- The neon owl sign is lit red/amber after power, not glare-white (Z3_R4_U_owl `1795431117069-n3scmr`).
- The east road ends at the Window_3_2 barricade wall; the west end has the semi and the Window_3_1 barricade (D3 OK).

### Z4 Diner + storeroom: PASS (minor only)
- Power after pressing E:
  - Fuse box: the indicator row is lit amber/red, the caged lamp is lit white and the lever is down (PWR_fuse_E `1795430317852-mdc42m`; before, Z4_PW_E `1795430255037-do2tlr`).
  - Storeroom: lit warm (PWR_store_S `1795430321636-mmx811`).
  - Diner pendants: lit (PWR_diner_W `1795430345951-97psmd`).
- The MG board is flush (0.02 from Wall054), 2.7 studs from Door_Motel's frame, at a 5.38 centre height (Z4_MG_E `1795430188008-ztswnh`).
- [B3] minor: inside the storeroom, the aisle to the switch narrows to about 6 studs between `Shelving_s3` (z -15.4) and `MopBucket` (z -9.6).
  - The doorway itself is 8 clear, and I walked in at 0.3 s per leg.
  - Optional fix: push MopBucket 1.5 studs north against the wall.
- [C] minor: the menu board is black with blank stripes (carried over).

### Z6 Motel: PASS (minor only)
- I walked the laundry, courtyard, Perk, stair A (up), the south gallery, east gallery and stair B (down) without a stall (0.2-1.0 s per leg). Stair A's top plate is a solid step-off (Z6_SA_U `1795430591641-shutum`).
- Carried-over minors: VendGlass has no crack; the ajar unit door swings outward; the unit windows are flat panels; the stair-A plate is lighter grey.

### World / outskirts: PASS (notes)
- Note (A1, not visible): `Roadside/Tape14` (186,2,-54) is police tape at y 2 with no posts. The nearest anchors are flares on the ground 4.7 and 8.3 studs away. The ray from the south gallery is clear, but the camera there looks into the motel wall (CHK_tape14_from_gallery `1795431200498-tvp99c`), so I couldn't see it from any stop. Fix: add two cones or sawhorses at its ends, or delete it.
- Note: the back-lot barricade walls (Window_5_1/5_2, `Barrier_s10_v001` at z 70) sit 0.43 above the terrain on their outer face. From inside they sit on the asphalt. Not visible in play.
- The tree line has depth, and there are wrecks, a burning semi, flares, a cruiser and billboards (Z3_R3_S `1795430096125-cysr4w`, Z7_C_E `1795430782282-x64fbj`).

## Scripted sweeps (server, read-only)
1. **Loose items:** 97 leaf models (Spill/Can/Bin/Chair/Cone/Tire/Barrel/Box/Bottle/Trash/Shard/Bag/Cart/Drum/Bucket/Spool/Lounger/Picnic/Condiment/Washer/Dryer/Dumpster/etc.).
   - Method: 5 rays from each world-AABB bottom; FLOAT if the smallest gap > 0.05, SUNK if the centre is below -0.15.
   - FLOAT: Tape14 (note above). Tape16 x2 are strung between cones at 0.5-0.9 (OK).
   - TrashCan_s1 (63.2,74.2) and (85,75) are at the 0.05 limit (OK). SUNK: none.
2. **Wall items:** the Static_Walls mesh has CanQuery off, so `Colliders` was the wall proxy. 36 items: flyers, posters, clipboards, PowerBox, WallPackLamp, Decals and the 3 WallBuys.
   - Every gap is -0.02..0.07, under the 0.15 limit.
   - BoardedGlass and roadside signs have no wall behind them (window inserts and free-standing signs).
   - ConvexMirror is ceiling-hung (OK).
3. **Prop clip vs Colliders walls:** 1884 parts checked.
   - THROUGH: BoardedGlass x2 (window inserts, OK) and StreetLight (44,-41), which is an AABB artifact: the pole is outside at z -44.5 and the arm is at y 22 above the roof.
   - DEEP: Barrier_s10 x8 (they are the wall), Rollup12 (in its opening) and Stair10 vs Wall117 by 0.46 (against the wall, fine in Z6_SA_S).
   - No prop clips through.
4. **Wall-buy clearance:** none of the three boards overlaps anything within a 0.5 margin and 0.6 depth. Their edges are 2.2 / 4.4 / 2.7 studs from the nearest frame, centre heights 5.1-5.4, and each sits 0.02 off its wall.
5. **Rails/fences:** 78 runs.
   - The 0.5 end-gaps between `_nl`/`_nr` panels are the shared-post layout (continuous in images).
   - Real gaps: back-lot NW 1.9 (FAIL), drive-in N by Window_7_2 2.3 (FAIL), drive-in NW 0.7 (minor), the (61-64,70) stub (minor).
   - The Rail2 openings are the stair mouths. The courtyard chain-link at x 84 is buried 0.6 in the pool deck, against 0.5 elsewhere (OK).
   - Rail11 at x 134.9 had no floor hit under the end probe; it sits on the slab fascia (G4_D shows the posts on the edge, OK).
6. **Window sockets:** 19 windows.
   - Wall frames are centred (lateral 0.00, vertical 0.00, depth 0.00) and the frame bottom is 0.30 under the opening (sill).
   - The barricade windows sit in their Barrier walls. No plank sticks outside its opening.
7. **Doorway clearance** (extra): with sample lines 1.5 and 3 studs each side of every door, the clear width is at least 9.75. The storeroom interior aisle is about 6 (minor above).

## BLOCKED routes
- **Hard blocks:** none. Every doorway, stair and gallery leg was reached in 0.1-1.8 s.
- **Waypoint errors (into props, not blocks):**
  - (23,-22) into pump island 2: I went round by x 24.5.
  - (68,-18) through the diner/storeroom partition `Wall065`: I went round by (66.4,-14).
  - (132,24) into the fenced pool (`Fence025`, fenced on purpose).
  - (50,1) into the lane fence (`Chainlink11` x 47.6, fenced on purpose).
  - (60,-54) and (120,103) into parked/wrecked cars; (150,100) into the red pickup.
  - (24,-34) stalled 6 s on the pump-island kerb, then reached the next waypoint (one-off, like review 11).

## Captures (blob ids; S/W/N/E/D/U = yaw 0/90/180/270, 35 deg down, 30 deg up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_SMG (wall-buy) | 10.5,43.1 | 1795429588615-a37r7i | 1795429590265-ydw70u | 1795429591780-8glyei | 1795429593348-fjveyp | 1795429594930-pdahs0 | 1795429596497-futgs4 |
| Z1_C | -0.3,37.4 | 1795429625065-gah1gi | 1795429626680-9gujhl | 1795429628247-ak3rvt | 1795429629796-oiqij3 | 1795429631463-j2kvlv | 1795429633047-cb71iv |
| Z1_E | 15.4,26.4 | 1795429652112-axe49e | 1795429653845-in2uks | 1795429655511-ts78q7 | 1795429657177-nbkrxb | 1795429658810-ui1oft | 1795429660379-76s5hh |
| Z1_F | -3.4,16.2 | 1795429678294-qdmow7 | 1795429679827-lmye6a | 1795429681412-v84jxc | 1795429683044-4yo7wm | 1795429684643-s3eash | 1795429686260-mlxfxk |
| Z2_A (Door_Garage) | -31.3,20 | 1795429699510-52hiwa | 1795429701076-wygwrp | 1795429702591-wpl62h | 1795429704160-bgbrfb | 1795429705825-50m5xq | 1795429707225-p3xhkf |
| Z2_B | -43.2,19.1 | 1795429726875-9sprwv | 1795429728540-znlsm8 | 1795429730123-r6skrx | 1795429731874-lh0y7x | 1795429733591-0vpbzc | 1795429735158-kn889j |
| Z2_SG (wall-buy) | -57,10.4 | 1795429750274-w2h13j | 1795429751706-nrvhda | 1795429753356-8msjo8 | 1795429755090-gmzdgu | 1795429756756-hwjbg5 | 1795429758239-6dnpam |
| Z2_C | -48.4,-5.3 | 1795429794123-4o11q2 | 1795429795873-ousd0p | 1795429797573-us7r3u | 1795429799255-psoskk | 1795429801088-5peqhx | 1795429802621-wla4g2 |
| Z2_D (Shutter) | -36.6,-7.9 | 1795429817488-lm45x3 | 1795429819222-o3tz7g | 1795429820888-rjb1bo | 1795429822587-1ps9t4 | 1795429824322-zd4ws2 | 1795429825837-15seyg |
| Z3_A | -36,-20.1 | 1795429842820-nb2nbm | 1795429844454-ts8595 | 1795429846137-mus7en | 1795429847770-599zwf | 1795429849521-4z3tyt | 1795429850785-fg684c |
| Z3_B | -47.5,-37.4 | 1795429868803-eiiodr | 1795429870486-orbl6q | 1795429872119-x069tg | 1795429873753-djms5y | 1795429875570-7r7pym | 1795429876851-mp4z1h |
| Z3_C | -24.8,-39.6 | 1795429908651-y56c08 | 1795429910268-qahqyz | 1795429911934-dqxten | 1795429913551-wcv4p0 | 1795429915250-rbbg3d | 1795429916684-xnsno1 |
| Z3_D | 2.4,-34.1 | 1795429929422-6i8ns2 | 1795429931133-ctgnmn | 1795429932817-kh5eww | 1795429934383-va8t2w | 1795429936401-jvfv4b | 1795429937867-9gcfip |
| Z3_MB (mystery box) | 3,-16.8 | 1795429973649-bvi35o | 1795429975348-buy2qx | 1795429976831-yxfeaz | 1795429978481-xzsgz5 | 1795429980265-yeca42 | 1795429981614-rz665f |
| Z3_E | 24,-21.3 | 1795430015329-hbsf7h | 1795430016980-hkk8zw | 1795430018612-w4ngtx | 1795430020213-rgx2lr | 1795430021981-kaxivz | 1795430023412-uks61f |
| Z3_F (Debris_Forecourt) | 6.5,-1.2 | 1795430043030-852uhl | 1795430044762-39efgo | 1795430041313-erbz3n | 1795430046412-lfuz8k | 1795430048212-pys8qe | 1795430049579-xksrsk |
| Z3_R2 (road) | 6.5,-54.4 | 1795430072876-0w6laq | 1795430074710-d4kezi | 1795430076478-kx6tlx | 1795430077961-mndwk0 | 1795430079811-lyhnqf | 1795430081159-dvn8g0 |
| Z3_R3 (road) | 31.3,-54.1 | 1795430096125-cysr4w | 1795430097777-ajlxas | 1795430099426-uvvjtp | 1795430101126-7kqbph | 1795430103177-ljr6i9 | 1795430104576-antsga |
| Z3_R4 (owl sign, power on) | 58.5,-53.5 | 1795431118834-2as06d | 1795431120619-hxzbvo | 1795431115436-1426uw | 1795431122202-pujom4 | 1795431123953-62f7hg | 1795431117069-n3scmr |
| Z4_A (Door_Diner) | 44.4,-24 | 1795430117958-vow7qd | 1795430119626-2gqjdb | 1795430121141-ftc410 | 1795430122742-8muljs | 1795430124292-1g89hi | 1795430125909-uprdz0 |
| Z4_B | 55.3,-24.9 | 1795430140128-fuhy9w | 1795430141774-dfo0eg | 1795430143407-d77ocp | 1795430145127-nyuuen | 1795430146757-edrxqr | 1795430148274-iipdge |
| Z4_C | 66.3,-25 | 1795430160042-ggqjcu | 1795430161690-25qycp | 1795430163489-naqsc1 | 1795430165207-egmym9 | 1795430166873-yrrpp6 | 1795430168558-wv5w07 |
| Z4_MG (wall-buy) | 74.8,-21.3 | 1795430182857-pgoxpw | 1795430184490-8dlxpy | 1795430186223-48myww | 1795430188008-ztswnh | 1795430189639-ifsdlw | 1795430191172-ti40ey |
| Z4_PW (power switch, before) | 74.6,-12.1 | 1795430249872-dve8ba | 1795430251587-asivxb | 1795430253253-vkhs84 | 1795430255037-do2tlr | 1795430256837-imkejb | 1795430258470-krw56i |
| Z6_L1 (laundry) | 86.4,-27.2 | 1795430358617-b2catw | 1795430360316-y7nidm | 1795430361983-kgpz5w | 1795430363582-pzjss5 | 1795430365232-y45ecy | 1795430366749-swnrii |
| Z6_L2 (laundry) | 97.4,-25.1 | 1795430377716-x3nlei | 1795430379165-hhjaje | 1795430380782-b6wjpn | 1795430382397-jz4s15 | 1795430384165-3po7lz | 1795430385715-qci99r |
| Z6_C1 | 96.9,-8.9 | 1795430398282-3r1nwf | 1795430399914-5p2ovs | 1795430401514-kgqzc7 | 1795430403348-l0soac | 1795430405065-72geq6 | 1795430406780-9tih8p |
| Z6_C2 | 109.1,-9.1 | 1795430422313-okoue0 | 1795430423947-kxixpp | 1795430425481-pxuad9 | 1795430427163-gqmnsx | 1795430429031-ceb7fa | 1795430430681-0a62tf |
| Z6_PK (perk) | 126.4,-7.2 | 1795430442096-fuphkp | 1795430443763-71m03s | 1795430445447-zkfj1g | 1795430447146-mwa1ah | 1795430449012-2rf3hm | 1795430450512-a1e7ua |
| Z6_C3 | 132,11.1 | 1795430462779-5g9u2l | 1795430464462-tcbqyf | 1795430466095-3hl5td | 1795430467862-zwhiso | 1795430469495-rwk6iq | 1795430471061-d74l49 |
| Z6_C4 | 122.3,29.7 | 1795430507328-32opfe | 1795430508927-25yi40 | 1795430510593-tgl1b3 | 1795430512477-u5j10j | 1795430514293-sltwmu | 1795430515743-iyikmk |
| Z6_C5 (Debris_DriveIn) | 104.8,38.7 | 1795430536709-83l7zt | 1795430538325-vizaq4 | 1795430540059-02yjvj | 1795430541791-axoz82 | 1795430543475-98ni22 | 1795430544924-kxc6mf |
| Z6_C6 | 91.2,24.8 | 1795430560924-10odtw | 1795430562591-ovbpt8 | 1795430564241-us3ajc | 1795430565991-6e89yc | 1795430567891-7k1r1x | 1795430569374-91n47o |
| Z6_SA (stair A foot) | 88.8,7.6 | 1795430583108-0djczq | 1795430584824-sqjwps | 1795430586540-36m3ym | 1795430588324-dbr0rc | 1795430590224-8r70g7 | 1795430591641-shutum |
| Z6_G1 (gallery y13) | 96.2,-12.9 | 1795430603856-s54ws6 | 1795430605523-jbfpts | 1795430607205-vui8db | 1795430608957-k0t56c | 1795430610790-lj9ltx | 1795430612272-p0qdcy |
| Z6_G2 | 120.1,-13 | 1795430623772-lsuqok | 1795430625172-5tl9qz | 1795430626904-m36dpj | 1795430628838-kcajch | 1795430630672-s0z6la | 1795430631937-ayf3vu |
| Z6_G3 (east gallery) | 137,1.1 | 1795430647038-ml32m4 | 1795430648605-soypou | 1795430650258-xwsri0 | 1795430651938-ysoazp | 1795430653604-rhw5u7 | 1795430655004-x00pf7 |
| Z6_G4 | 137,25.1 | 1795430667153-re4id4 | 1795430668753-w9z472 | 1795430670420-10wn22 | 1795430672137-tc2it1 | 1795430673721-p3o8w7 | 1795430675102-ab8nok |
| Z6_SB (stair B top) | 134.4,40.8 | 1795430694037-7yvigu | 1795430695718-hex6ya | 1795430697351-k7x1mx | 1795430699236-hyaucj | 1795430701019-i1qzxh | 1795430702384-jphc78 |
| Z7_A (screen lit) | 109,55.1 | 1795430716202-53oryy | 1795430717701-uiikhb | 1795430719368-luz9sm | 1795430721035-fu6cz6 | 1795430722869-8du2gk | 1795430724366-aayqfh |
| Z7_B | 113.9,76.2 | 1795430756916-argw1h | 1795430758667-bhbtel | 1795430760185-8ess8e | 1795430761715-lt5wrb | 1795430763635-ohzbpp | 1795430764915-565ir2 |
| Z7_C | 139.3,78.9 | 1795430777466-dd1bau | 1795430779050-oe95e0 | 1795430780715-qa9ld9 | 1795430782282-x64fbj | 1795430784083-uw6uvh | 1795430785265-l4z5zq |
| Z7_D | 120.8,107.9 | 1795430826097-ivs9cv | 1795430827730-jupugv | 1795430829297-w83l4k | 1795430830863-0iq0pr | 1795430832598-t303kl | 1795430833795-lrxrgg |
| Z7_H (hut) | 89.5,87.8 | 1795430846585-hbl2e7 | 1795430848313-x39cmk | 1795430849846-o6xqld | 1795430851313-wc8gb3 | 1795430853114-hmhxt3 | 1795430854462-hmiypr |
| Z7_G (gate pocket) | 65.9,64.8 | 1795430867213-mybent | 1795430868813-yea7xl | 1795430870399-2f3qkl | 1795430871930-a7i8d7 | 1795430873714-t5sqvb | 1795430874744-egnjx9 |
| Z7_E (NE corner; U slot = gap view) | 154.8,109.9 | 1795431434380-njwylt | 1795431436214-lq01ez | 1795431430982-jiseyh | 1795431432731-nslgq6 | 1795431437799-2o2pps | gap: 1795431429382-ojbk15 |
| Z5_B1 (back lot) | 42.8,58.2 | 1795430894279-wjwueq | 1795430895711-xgvc9l | 1795430897161-6h3ynk | 1795430898762-3ta0e0 | 1795430900597-4cf3eg | 1795430901861-dnwqmp |
| Z5_B2 (Door_ShopBack) | 15.8,57.6 | 1795430914344-gdlj72 | 1795430915793-f24fwr | 1795430917276-2d7pb7 | 1795430918928-wey3c2 | 1795430920577-pxtkmc | 1795430922027-zmkmf1 |
| Z5_B3 | -17.1,59.7 | 1795430933743-23q923 | 1795430935210-yqbbnw | 1795430936793-qmiy02 | 1795430938359-dgqyzy | 1795430940177-e0je2k | 1795430941492-9g4v5v |
| Z5_B4 (NW corner; U slot = gap view) | -18.3,62.5 | 1795431481495-hrfb4f | 1795431479729-8ved19 | 1795431478012-ym7rya | 1795431483163-rqhv43 | 1795431484697-q24axf | gap: 1795431476245-8vegzw |
| Z5_DRY (dryer arch z 37.5) | 40,38.4 | 1795430966210-o5j25c | 1795430967825-33nlic | 1795430969341-63omj6 | 1795430970890-vbnapr | 1795430972693-x8simg | 1795430974241-37sihw |
| Z5_MIT (mitter arch) | 40,25.7 | 1795430998022-cvh13r | 1795430999672-l3hncl | 1795431001071-8du90q | 1795431002656-x8fs7j | 1795431004106-af24hc | 1795431005322-fo8mc3 |
| Z5_SPR (spray arch) | 40,14.4 | 1795431014839-107bfd | 1795431016406-g2er43 | 1795431017924-awct08 | 1795431019425-wluevj | 1795431020890-4z7xcm | 1795431022122-4vn1r9 |
| Z5_LANE (Door_CarWash) | 46.5,1.1 | 1795431067155-dc2all | 1795431068654-l5ovyq | 1795431070222-qlv2hs | 1795431071771-zti1zv | 1795431073621-an7hhl | 1795431074921-ams73d |

Extra captures:
- Power, after pressing E:
  - PWR_fuse_E `1795430317852-mdc42m`
  - PWR_fuse_U `1795430319786-ec2rbs`
  - PWR_store_S `1795430321636-mmx811`
  - PWR_store_W `1795430323468-sauvrr`
  - PWR_store_N `1795430325218-1snb0h`
  - PWR_store_D `1795430326886-cbvv00`
  - PWR_diner_W `1795430345951-97psmd`
- Storeroom aisle: Z4_squeeze_N `1795430344251-p191l4`
- Tape14 check: CHK_tape14_from_gallery `1795431200498-tvp99c`
- Spawn tests: T0 `1795429515600-9s0d9k`, T1 `1795429528053-t6w5uj`

## Accepted limitations (note only)
- Chain-link X lattice; mitter curtain height.
