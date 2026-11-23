# Last Stop: play-test review (fourteenth map review, full method)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 51 six-view stops, images: 308)

| Zone | Verdict |
|---|---|
| Z1 Shop (store + garage) | **FAIL** (A3: two flyers 0.07 off the wall). The roll-up seam fix is verified. |
| Z2 Diner + storeroom (power) | **FAIL** (B3: 2.35-wide pinch on the only route to the power room; A3: one flyer off-wall) |
| Z3 Car wash | PASS (minor only). Walked the full tunnel. |
| Z4 Laundry / Lane | **FAIL** (A3: one flyer 0.07 off-wall) |
| Z5 Motel + pool | **FAIL** (B3: west-deck lounger leaves 6.6 clear) |
| Z6 Drive-in | **FAIL** (B1: see-through slot at the NW corner, 0.83 wide) |
| Z7 Back lot / Street / outskirts | **FAIL** (D3/B1: the east road end has a visible opening that only an invisible wall blocks) |
| E1 wall-buys | PASS (sweep: all 3 boards sit 0.015 off the wall and overlap nothing) |

## How this run was done
- **Setup:**
  - Studio was in Edit with TestLock "A", held by the lead. I left it at "A" during the run.
  - Started Play and fired Client `Remotes.Party:FireServer("Solo","LastStop")`.
    - The first match ended in GameOver: `DevGod` must be set as a player attribute, not a workspace attribute.
    - Second Solo start, then on the server: player `DevGod`, MaxHealth/Health 1e6 every 0.3 s, `workspace.Zombies` cleared, FireRateMult 0.001, Reserve/Mag 0, Points 1e6, `Open` on the 7 Zone models.
    - Sunk 121 parts (`Door_*`, `Debris_*`, `Shutter_*`, `Buy_*`) by 60 with CanCollide and CanQuery off.
  - Client: ScreenGuis off. A RenderStep hid the character and the `Arms` viewmodel.
- **Walking:** `Humanoid:MoveTo` only, with a 6 s timeout per waypoint. No teleports, no Edit captures.
- **Captures:** screen_capture with camera_position/look_at at eye height (root + 1.6, so about 4.6, or 14.6 on the galleries). Six views at every stop: S (-Z), W (-X), N (+Z), E (+X), D 35° down, U 30° up.
- **Interruption:**
  - Mid-run, real keyboard input (W/A/S/D/Shift/Space/LeftAlt) reached the Play client. Someone was using the Studio window.
  - The character was moved around the drive-in and back lot, and the power lever was pulled in that window: `Power` = true, `PowerLeverAt` set, round 13.
  - I logged input to a player attribute and took captures only after more than 60 s with no input.
  - The power-on checks below are therefore after power, but the lever was not pulled by my E press.
- **Teardown:** I stopped my own Play, set TestLock to nil in Edit and reset the Edit camera to Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## PR #210 fix verification
1. **Garage roll-up seams: FIXED.**
   - A 0.25 x 0.05 ray grid over x -57.5..-46.5, y 0.3..12.8 (11 250 rays per side) found 0 holes from inside or outside.
   - img: Z2_C_S `1795459729418-dq5rop` (inside), Z3_RU_N `1795459785599-7qvrc8` (outside)
2. **Car-park west edge, x -62: FIXED.**
   - Visible chain-link (`Street/Chainlink10` z -45.1..-35.3, `Chainlink10_nr` -34.8..-15.3, `Chainlink3_nr` -15..-12) runs from `Barrier_s10` at z -45.8 to the garage at z -11.5.
   - img: Z3_WEDGE_W `1795459813697-ejmld2`, Z3_WEDGE_S `1795459811898-lorq02`
3. **Back-lot red sedan: FIXED.**
   - South lane clear width is now 9.8 to 11.9 for x 22..38 (Wall017/Wall069 to the car).
   - img: Z5_B1_W `1795461345353-xv58kq`, Z5_B2_E `1795461657575-fpbnfv`
4. **Pool loungers: 2 of 3 FIXED.**
   - `Lounger_s2` (127.2, 14) sits against the pool edge, leaving 10.1 clear on the unit side.
   - `Lounger_s1` (102, -6) leaves 12.9 / 14.9 clear.
   - **`Lounger_s1` (87.6, 12) is still in the west deck walkway** (finding below).

## Power-on checks (after power)
- **Drive-in screen:** lit, a pale grey-blue projection with a mountain silhouette and no glare-white. img: Z7_A_N `1795460612033-cev30z`, Z7_B_N `1795460475321-alvyfi`
- **Owl neon:** lit pink plus amber, readable from the road and not glare-white. img: Z3_R3_E `1795461603493-tlk24u`, Z3_R2_E `1795461628625-urfxf7`
- **Fuse box (`FuseGlow`):** indicator row lit (amber/red), caged lamp lit, lever handle down, wall arrow + "POWER" readable. img: Z4_PW_E `1795461103980-i68mjq`, Z4_PW_U `1795461107664-x5dbbg`

## Findings (A-E)

### Z1 Shop: FAIL
- **[A3] (24.39, 4.7, 12.35) `Shop/Flyers_s4` sits 0.07 off `Wall024` (wall face x 24.5).**
  - Fix: move the flyer +0.067 in x so its back face sits on the wall (x 24.433 to 24.5).
- **[A3] (-25.7, 5.1, 3.0) `Garage/Flyers_s2` sits 0.07 off `Wall041`.**
  - Fix: same, flush it onto the wall.
- Minor: `Shop/ConvexMirror` (-23.2, 10.1, 9.8) is a corner mirror mounted at -135°. The sweep found 0.98 to `Wall000` along its normal. Check that the bracket (`ConvexMirror_C1`) touches the corner.

### Z2 Diner + storeroom: FAIL
- **[B3] (65.15-67.5, y 3, z -18..-15): the only route from the diner floor to the storeroom / power lever is a 2.35-wide slot.**
  - The slot runs between the east end of `Diner/DinerCounter_s3` (x 65.15) and `Wall062` (x 67.5).
  - A straight MoveTo from (74.5, -17) stalled (Wall065). The route only worked through that slot: (66.8,-21), (66.5,-16.5), (68.7,-13.8).
  - Fix: shorten `DinerCounter_s3` at its east end by about 5 (end at about x 60) so the aisle into the storeroom door is 7 or more wide. The alternative is to move the storeroom doorway so it opens onto the diner floor and not the service aisle.
  - img: Z4_PW_W `1795461100213-a7bks7`, Z4_B_N `1795461144644-2ss6hx`
- **[A3] (77.4, 5.1, -6.7) `Diner/Flyers_s3` (storeroom wall) sits 0.07 off `Wall061`.** Fix: flush it.
- Minor (carried over): the menu board is a black panel with blank stripes (Z4_B_N `1795461144644-2ss6hx`).

### Z3 Car wash: PASS (minor only)
- **Walked the full tunnel** at 0.1-0.4 s per leg with no stall:
  - back lot → north bay (29, 44) → dryer arch z 37.5 → brush z 31.5 → mitter z 25 → brush z 18 → spray z 11 → Door_CarWash z 6 → lane z 1
  - The brushes are non-colliding as designed.
- Minor (carried over): the conveyor rubber pads and floor drains are pure-black rectangles that read as holes (Z5_DRY_D `1795461381239-5vdeva`, Z5_SPR_D `1795461443166-50zw7j`). Fix: lift the colour to about 55,55,60.
- Accepted: the mitter curtain hangs at eye height (Z5_MIT_S `1795461401033-r0ioeo`).

### Z4 Laundry / Lane: FAIL
- **[A3] (84.7, 4.8, -35.9) `Laundry/Flyers_s5` sits 0.07 off `Wall074`.** Fix: flush it.
- The lane (x 40-80, z -3) and the Door_Motel link are clean (Z5_LANE_E `1795461460215-3kpgoj`).

### Z5 Motel + pool: FAIL
- **[B3] (86.5-88.7, 1.6, 9.2-15.1) `Pool/Lounger_s1` stands 2.5 off the west pool fence (x 84, `Courtyard/Chainlink10_nr`).**
  - The deck walkway east of it is 6.6 wide (88.7 to 95.3), under the 7 minimum.
  - Fix: move it to x about 85.3 (against the fence, parallel to it) so the walkway is 8.4 or more.
  - img: Z6_C1_N `1795460841890-schzj1`
- Minor: `Rail2` at the top of stair B (136.5, 11.9, 43.9) ends 0.62 short of the `Stair10_v001` handrail. Close it to under 0.5.
- Minor (carried over): VendGlass has no crack, and the unit windows are flat panels.
- **Walked:**
  - courtyard loop, stair A up (0.5-0.8 s per leg)
  - north gallery x 94 → 131 and east gallery z -9 → 40 (0.2-0.9 s per leg)
  - stair B down: one 6 s stall at the mid-landing waypoint (129.6, 9.3, 40.3); the next leg reached the foot in 0.6 s

### Z6 Drive-in: FAIL
- **[B1] (61.0-61.9, 1-5, 119.95-120.3) NW corner: a see-through slot about 0.83 wide.**
  - The slot is between the west end of `Barriers/Barrier_s10_v002` (x 61.9, z 120.3) and the north end of `DriveIn/Chainlink10_nr` (x 61, ends z 119.95).
  - Rays at y 1/2.5/4 from (62.5, 118.5) pass straight out at 57-60°.
  - It is not walkable (a 0.15-radius flood fill found no exit), but it reads as a hole in the fence.
  - This is the slot carried over from review 12.
  - Fix: extend `Chainlink10_nr` 0.5 north to z 120.5, or add a corner post at (61.2, 120.2).
  - img: Z7_NWcorner_slot `1795460369560-xi038w`, Z7_NW_D `1795460337279-c0sjrm`
- Minor: SE corner (166, 49.7-49.9) has a 0.2 slot between `Chainlink3_nr_v001` and `Chainlink10_nr`. That is under the 0.5 rule; img Z7_SE_E `1795460514620-gg7bts`.
- Minor: `DriveIn/SpeakerPost` (114, 105.4) base is sunk 0.30 into the ground (A1 limit 0.15). Raise it by 0.3, or accept it as planted.
- Minor (carried over): the plain condiment table and shuttered snack hut (Z7_H_W `1795460450073-dswnjp`).

### Z7 Back lot / Street / outskirts: FAIL
- **[D3/B1] (80-82, y 0-8, z -44.9..-38.5) east road end: the road barricade stops short of the diner/laundry corner.**
  - `Barriers/Barrier_s10` runs from z -68.3 to -44.9 at x 80.3.
  - North of it, rays at y 3 from x 74 to x 86 hit nothing visible for z -44..-39. The only blocker is the invisible `PlayerWalls/Edge_RoadE` (x 82).
  - This is the same defect class as last run's x -62 edge.
  - Fix: add a chain-link panel with posts (or extend the barricade) along x 80.3 from z -44.9 to the building corner at about z -38.
  - img: Z3_R3_E `1795461603493-tlk24u` shows the barricade end beside the diner.
- Back-lot NW corner (-26, 70): closed, one corner post (Z5_B4_D `1795461688077-5etf4y`).
- Outskirts: the tree line has layers and undergrowth, with poles, wrecks and the semi. No flat empty land in any capture.
  - Minor (carried over): the verge bushes are faceted, rock-like shapes (Z3_R2_S `1795461623408-jhks52`).
- Note: the MysteryBox (3, 1.5, -21) part is invisible and its prompt is disabled (the feature is not live). Not a map defect.

## Scripted sweeps (Server/Client, read-only)
1. **Float / sink:** 123 small prop models were checked by raycasting down from their lowest visible point.
   - Real hits: `SpeakerPost` sunk 0.30 (minor above).
   - Hanging lamps, wall-mounted items, police tape and the lever were filtered as intended placements.
   - `Garage/ShopLight_tube` (-52, 13, 8) sits 0.73 into `Static_Roofs_0_C2`. It is ceiling-hung; worth a look.
2. **Off-wall:** 45 wall items were checked. Four flyers are 0.07 off (findings) and `Sign_menu` is 0.06 off the concession hut (minor).
3. **Clip (`GetPartsInPart` vs Colliders):**
   - No prop goes more than 0.8 into a wall.
   - The 0.45-0.77 overlaps are barriers, chain-link and the roll-up seated into wall ends, which is intended.
   - Prop-vs-prop: only the canopy pillars standing on the pump islands, which is intended.
4. **Wall-buys:** SMG (8.5, 5.2, 47.46), Shotgun (-61.46, 5.4, 10), MG (79.46, 5.4, -21). All sit 0.015 from the wall with no overlap with frames or props.
5. **Rails / fences:**
   - Endpoint sweep of 77 fence runs found:
     - the NW drive-in slot (0.83, finding)
     - the SE slot (0.2)
     - the east road end (finding)
   - Motel rails: stair A and B rail ends sit 1.06-1.41 from the stair stringers at the stair entries (accepted openings). The stair B top rail is 0.62 short (minor).
6. **Window sockets:** all 12 framed windows have frame ±3.3 around the opening ±3.0, bottom at sill y 2.7, and planks inside x ±3.02.
   - The 7 fence/barricade windows have no frame by design.
   - The missing-plank counts (Window_1_2/1_4/2_1/2_2/4_3) are gameplay damage from round 13-34, not layout.
7. **Escape flood fill:** player collision group, 2-stud grid, 0.15-0.6 radius spherecasts from (3, -12).
   - 5308-5780 cells reached, 0 cells outside x -72..169 / z -71..121, so no walkable escape gap.
   - The earlier PathfindingService "exits" were false positives: PlayerWalls only collide with the Players group.

## BLOCKED routes
- **Hard blocks:** none.
- **Stalls that are findings:** the storeroom pinch (B3, 2.35 wide). An approach to the power room from the diner floor east of the counter end stalls against `Wall065`.
- **Waypoint errors (into props, not blocks):**
  - `Checkout_s5` (5, 22)
  - `Debris_Forecourt` seal (-1.2, 8.5), before it was re-sunk
  - pump islands (5.5, -27)
  - the concession hut (68, 75-88)
  - `Car_wagon_blue` (126, 95)
  - the pool / diving board (97-105, 4-27)
  - the stair B mid-landing

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35° down/30° up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | 0.4,35.4 | 1795459494896-lfybys | 1795459499612-mi3fap | 1795459501178-3xldvp | 1795459502695-mvewfq | 1795459504161-snx3xu | 1795459505794-x0jwe8 |
| Z1_SMG | 8.5,41.7 | 1795459518695-b8piu8 | 1795459520327-9frw5i | 1795459522110-10j6jq | 1795459523726-nerz7i | 1795459525309-ufc9tt | 1795459526943-jl2s8f |
| Z1_E | 14.8,27.9 | 1795459538862-ramhx3 | 1795459540544-o6qyqe | 1795459542243-ce0lfg | 1795459543909-ff93bm | 1795459545376-n5dxkx | 1795459547127-cwu1x1 |
| Z1_F | -1.9,18.6 | 1795459596241-a2ejjt | 1795459597790-h3n2pn | 1795459599540-hhvxjw | 1795459601342-t3xt9h | 1795459603073-f908rl | 1795459604795-j6k7rw |
| Z1_W | -13.6,34.4 | 1795459640540-iam8e4 | 1795459642238-mcu3ln | 1795459644240-q1e776 | 1795459646055-g0a7lk | 1795459647738-vgkupx | 1795459649422-vb91kb |
| Z2_A (Door_Garage) | -30.1,20 | 1795459664488-59wssy | 1795459666187-as0xs6 | 1795459667903-tlvump | 1795459669753-opluyl | 1795459671620-zqflba | 1795459673153-dx9v0h |
| Z2_B | -41.9,19.3 | 1795459684325-7zgzcj | 1795459686020-ngsiik | 1795459687686-0l2so7 | 1795459689536-4yc0zm | 1795459691452-c86uya | 1795459692970-npdoxd |
| Z2_SG (wall-buy) | -54.2,11.7 | 1795459706001-rellla | 1795459707784-o82scw | 1795459709454-hutwup | 1795459711302-w98c8w | 1795459713185-5lnio8 | 1795459714785-qtggus |
| Z2_C (roll-up inside) | -50.3,-3.4 | 1795459729418-dq5rop | 1795459731234-xlfj8l | 1795459732969-7io6ag | 1795459734917-k3fvgg | 1795459736867-qtvpag | 1795459738400-3qm2a5 |
| Z2_D (Shutter) | -38.6,-7.2 | 1795459763566-8malm7 | 1795459765466-si261l | 1795459767334-4t4reh | 1795459768966-psu531 | 1795459771015-ciem1v | 1795459772533-uh5sfe |
| Z3_RU (roll-up outside) | -51.1,-18.9 | 1795459787449-xdhug6 | 1795459789349-28uqou | 1795459785599-7qvrc8 | 1795459791249-gz04az | 1795459793249-o2lqel | 1795459794697-beakv3 |
| Z3_WEDGE (x -62 edge) | -58.6,-27.2 | 1795459811898-lorq02 | 1795459813697-ejmld2 | 1795459815497-0pjunz | 1795459817347-4effg3 | 1795459819499-yavvqz | 1795459820864-9ffli6 |
| Z3_B | -47.8,-37.8 | 1795459850097-irs5nq | 1795459851813-yyh6es | 1795459853529-s51mxp | 1795459855263-b01fnq | 1795459857249-8l8757 | 1795459858528-82w23r |
| Z3_C | -26.5,-40 | 1795459869935-d4wd6r | 1795459871730-lrbkaq | 1795459873528-js3248 | 1795459875295-i6d007 | 1795459877363-barjeb | 1795459878693-qls8ll |
| Z3_D | 0.7,-35.4 | 1795459924210-625m91 | 1795459926065-sbazb7 | 1795459927845-4oavsq | 1795459929528-wt0pts | 1795459931427-qggbwk | 1795459933028-talwzb |
| Z3_MB | 3,-19.1 | 1795459982108-8f3llf | 1795459983892-dar7x6 | 1795459985726-u6hd9c | 1795459987459-bjv9z7 | 1795459989374-u2ayi4 | 1795459990757-6vnwzw |
| Z3_F (Debris_Forecourt) | 8.6,-1.9 | 1795461493882-xblmb4 | 1795461495547-tzazmb | 1795461497398-z52vsv | 1795461499113-g98sw7 | 1795461500913-xy7te0 | 1795461502413-upr2c3 |
| Z3_E | 23.8,-19.8 | 1795461572626-2aisvi | 1795461574545-blbedk | 1795461576294-2p5o28 | 1795461578010-aybp4s | 1795461579877-ccg69h | 1795461581410-fyhh5z |
| Z3_R3 (road, owl) | 29.5,-52.7 | 1795461597692-z1ljg6 | 1795461599593-e0slmi | 1795461601494-t75lzr | 1795461603493-tlk24u | 1795461605562-9g73i4 | 1795461606874-xouohd |
| Z3_R2 (road) | 7.5,-56 | 1795461623408-jhks52 | 1795461625109-1hd1w8 | 1795461626809-wzofeg | 1795461628625-urfxf7 | 1795461630527-15ir4k | 1795461631823-rq1j1e |
| Z4_A (Door_Diner) | 44.5,-24 | 1795461160944-h7ecbe | 1795461162712-0n3ss0 | 1795461164443-0ldh9f | 1795461166345-y2p3i9 | 1795461168160-12e1xw | 1795461170010-4fadji |
| Z4_B | 60.9,-24.4 | 1795461141479-hmjwna | 1795461142911-qfhgf8 | 1795461144644-2ss6hx | 1795461146578-hdrmie | 1795461148345-5riotk | 1795461149894-mez7mt |
| Z4_MG (wall-buy) | 74.9,-23.2 | 1795461020983-ogmhzv | 1795461022867-6lp3ba | 1795461024683-51itbz | 1795461026416-wk4na1 | 1795461028218-8v6tgi | 1795461029899-im0nk9 |
| Z4_PW (power, after) | 73,-12.5 | 1795461098314-ekqgmb | 1795461100213-a7bks7 | 1795461102163-2mueba | 1795461103980-i68mjq | 1795461105931-wyutsg | 1795461107664-x5dbbg |
| Z6_L1 (laundry) | 86.7,-25.6 | 1795460996667-ii66ws | 1795460998332-udkvfu | 1795461000116-nfhlx1 | 1795461002050-e86sax | 1795461004018-9k52u7 | 1795461005732-nyu5bq |
| Z6_L2 (laundry) | 96.6,-24.3 | 1795460975769-kashem | 1795460977468-a9tiem | 1795460979150-j0ixpl | 1795460980918-9p36rm | 1795460982901-ewggaj | 1795460984634-lx5heo |
| Z6_C1 | 97.7,-10.1 | 1795460838241-313pvp | 1795460840057-g1hnak | 1795460841890-schzj1 | 1795460843790-84jzgy | 1795460845724-c7b65h | 1795460847323-ra0t7i |
| Z6_C2 | 109.2,-9.1 | 1795460815275-bkk8r2 | 1795460816924-rmxevo | 1795460818758-xv5c3e | 1795460820691-19fycr | 1795460822591-6wikxd | 1795460824191-tnf3dx |
| Z6_PK (perk) | 125.4,-7 | 1795460779776-amu576 | 1795460781593-okeajq | 1795460783460-52rr8j | 1795460785358-mafl1c | 1795460787275-6yclfj | 1795460788875-in6o8x |
| Z6_C3 (lounger s2) | 131.8,11.1 | 1795460738145-oc7sgm | 1795460740061-g46np8 | 1795460741894-5ka04y | 1795460743795-2c9zpp | 1795460745627-hihz5r | 1795460747293-7ntf9l |
| Z6_C4 | 122.5,29.9 | 1795460664348-zg8xhd | 1795460666097-jk6gu1 | 1795460667796-il6vko | 1795460669797-cen0cw | 1795460671681-bik4jf | 1795460673163-gev0d5 |
| Z6_C5 (Debris_DriveIn) | 106,39.1 | 1795460633599-ghawbt | 1795460635183-u860l6 | 1795460636915-tmxd7v | 1795460638681-tci1qd | 1795460640515-qkqokc | 1795460641965-nap9uq |
| Z6_G1 (gallery) | 93.7,-12.7 (y14.6) | 1795460873839-rx0o4g | 1795460875655-ljp4ww | 1795460877422-3pyoam | 1795460879189-5dnc3u | 1795460881055-w7d7jl | 1795460882805-cy6o48 |
| Z6_G3 (east gallery) | 137,-0.6 (y14.6) | 1795460897671-admsvu | 1795460899471-1fuzdm | 1795460901271-gb4gkb | 1795460903238-46l8n9 | 1795460904955-c2pwvv | 1795460906453-5t21nu |
| Z7_A (screen lit) | 109.2,55.3 | 1795460615783-f4iyql | 1795460613899-te4d96 | 1795460612033-cev30z | 1795460617716-cco3lt | 1795460619535-0dxfpe | 1795460620965-1lfl44 |
| Z7_B | 113.2,76.4 | 1795460471689-uzt878 | 1795460473537-mo3dwe | 1795460475321-alvyfi | 1795460477155-m1fggz | 1795460479239-45xcwf | 1795460480569-o7z61j |
| Z7_C | 137.6,78.7 | 1795460492153-yvanut | 1795460493936-41np7n | 1795460495704-4t150h | 1795460497504-5kci8v | 1795460499488-8grlcj | 1795460500853-v3l06i |
| Z7_SE (corner) | 161.3,53.9 | 1795460516586-jnhhqd | 1795460518435-3vek8n | 1795460520286-dz1snm | 1795460514620-gg7bts | 1795460522287-ocm5hs | 1795460523735-mbj80q |
| Z7_E (NE) | 154.1,108.9 | 1795460541901-wucqp1 | 1795460543769-wjjvai | 1795460545569-6i5p8y | 1795460547418-cpi6st | 1795460549587-aqmge0 | 1795460551035-djbf3o |
| Z7_D | 122.7,107.7 | 1795460580985-sws1ln | 1795460582868-oeuos3 | 1795460584750-lz7rvx | 1795460586668-vacvwy | 1795460588452-c6stab | 1795460589849-xpsw3f |
| Z7_NW (corner) | 66.4,111 | 1795460333378-xvq2rd | 1795460331792-rc0bj9 | 1795460329961-qveh21 | 1795460335209-qkewpi | 1795460337279-c0sjrm | 1795460338526-2h2qw9 |
| Z7_H (hut) | 88.9,87.2 | 1795460448172-6d5ca0 | 1795460450073-dswnjp | 1795460451856-xkj9fb | 1795460453738-i7k9p1 | 1795460455706-xqmcqj | 1795460457139-8f6gqv |
| Z7_G (gate pocket) | 68,65.1 | 1795460418574-j6wdyw | 1795460420324-2jh5j3 | 1795460422091-vaidgn | 1795460423772-9vd434 | 1795460425810-1pkwi4 | 1795460427222-ad4aqn |
| Z5_B1 (back lot) | 42.5,58.3 | 1795461343738-47ntar | 1795461345353-xv58kq | 1795461347087-e8jfjy | 1795461349037-s4irye | 1795461350955-47flsn | 1795461352404-chybcq |
| Z5_DRY (dryer arch) | 39.8,38.2 | 1795461373735-pglcjj | 1795461375735-xaqelw | 1795461377567-co47sh | 1795461379334-pkob2a | 1795461381239-5vdeva | 1795461382685-2piyf3 |
| Z5_MIT (mitter) | 40,26.5 | 1795461401033-r0ioeo | 1795461402783-96eey2 | 1795461404418-ugt3ob | 1795461406000-4ye919 | 1795461407816-g2sco4 | 1795461409182-3r3wih |
| Z5_BR18 (south brush) | 40,18.5 | 1795461418699-z8sr68 | 1795461420416-073e7w | 1795461422100-wl8qpg | 1795461423699-5to1j2 | 1795461425417-is1y1t | 1795461426900-8yy4g0 |
| Z5_SPR (spray arch) | 40,11.5 | 1795461436265-rvtp7o | 1795461438065-54g05s | 1795461439884-xbxomk | 1795461441466-l79gi1 | 1795461443166-50zw7j | 1795461444616-75ftno |
| Z5_LANE (past Door_CarWash) | 40,1.4 | 1795461455116-d2z6y7 | 1795461456800-pygiiq | 1795461458565-igxibp | 1795461460215-3kpgoj | 1795461462118-emgir6 | 1795461463447-63k4gn |
| Z5_B2 (Door_ShopBack) | 17,56.6 | 1795461652441-xyc5zf | 1795461653941-y38n5r | 1795461655674-gflnix | 1795461657575-fpbnfv | 1795461659459-stx0kh | 1795461661107-0b9guu |
| Z5_B4 (NW corner) | -20.2,63.2 | 1795461680806-iotb0m | 1795461682557-456wnk | 1795461684539-hx2qaa | 1795461686274-96obmh | 1795461688077-5etf4y | 1795461689555-xem224 |

**Extra captures:**
- Z7_NWcorner_slot `1795460369560-xi038w`
- CHK_redbin_close `1795460692046-7q8y4v`: the red wheelie bin at (128, 34) is grounded, not floating.

**Discarded:** six captures from the first (GameOver) match, `1795459438962..1795459446478`.

## To fix (builder)
1. Shorten `DinerCounter_s3` at its east end, or re-place the storeroom doorway, so the storeroom aisle is 7 or more wide (z -18..-15, x 60-67.5).
2. Close the east road end: add a fence or barricade along x 80.3 from z -44.9 to about -38.
3. Close the drive-in NW corner slot (61-61.9, 120).
4. Move `Pool/Lounger_s1` from (87.6, 12) to x about 85.3.
5. Flush four flyers (+0.067 toward the wall): `Shop/Flyers_s4`, `Garage/Flyers_s2`, `Diner/Flyers_s3`, `Laundry/Flyers_s5`.
6. Minor:
   - Close the stair B top rail gap (0.62).
   - Raise `SpeakerPost` by 0.3.
   - Lift the black conveyor pads and drains to about 55,55,60.
