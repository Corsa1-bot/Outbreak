# Last Stop: play-test review (review 10, FINAL full-method walk, map = main after PR #222, place v228)

MAP: Last Stop  VERDICT: **FAIL**  (zones walked: 7/7, six-view stops: 30, images: 189)

The failing class is new and narrow: **window approaches blocked by a prop**. Two parked cars stand 2.2-3.4 studs in front of barricade slots, and a diner booth sits under a window. In all three cases the zombie landing point (`Window_*.Inside`) is inside the prop. Every other check is clean. That covers looks, power-on, the wedge attempts at stairs A/B, the car-wash walk-through, and all sweeps (float, clip, off-wall, wall-buys, rails, sockets, escape flood fill).

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | PASS (one minor class instance: Window_1_4 cooler, see C1) |
| Z2 Diner + storeroom / power room | **FAIL**: Booth_s1 sits under Window_4_1 (C1) |
| Z3 Car wash | PASS (walked through spray, both brushes and mitter to the dryer arch) |
| Z4 Laundry / Lane | PASS (minor class instances: Window_6_1 / 6_2 washer and dryer at one edge) |
| Z5 Motel + pool | PASS (no wedge at stairs A or B) |
| Z6 Drive-in | PASS (screen lit after power) |
| Z7 Back lot / Street / outskirts | **FAIL**: red sedan in front of Window_5_2; same class with the cream wagon in front of Window_3_2 (C1) |
| E1 wall-buys | PASS (SMG, Shotgun, MG each 0.015 off the wall, clear of frames and props) |

## How this run was done
- Studio was in Edit and TestLock was nil. I set it to "A" and kept it for the whole run.
- Started Play, then from the Client: `Remotes.Party:FireServer("Solo","LastStop")`. GameState went to Playing.
- Server loop (0.3 s): `DevGod`, MaxHealth/Health 1e6, `workspace.Zombies` cleared, FireRateMult 0.001, Reserve/Mag 0, Points 1e6.
- Set `Open` on all 7 Zone models. Sank 130 `Door_*`/`Debris_*`/`Shutter_*`/`Buy_*` parts by 60 studs, with CanCollide and CanQuery off. PowerSwitch, MysteryBox and Perk were left in place.
- Client: ScreenGuis off. A RenderStep hid the rig and the camera viewmodel and guis. InputBegan was logged: only my own two `E` presses arrived. The character never moved on its own.
- Walking used `Humanoid:MoveTo` with a 6 s timeout per waypoint. Each stop position was read back from the root.
- Captures used screen_capture at eye height (root + 1.6). Six views per stop: S (-Z), W (-X), N (+Z), E (+X), D (35 deg down), U (30 deg up).
- Pulled the PowerLever myself: walked to it, pinned the camera on the prompt, pressed `E`. `workspace.Power` went to true.
- Teardown: server loop off, binds removed, stopped my own Play. In Edit: TestLock nil, camera Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## FAIL findings (fix as one class)

### C1 [B3 / D3] Window approach or zombie landing blocked by a prop
**Rule to add to the gate:**
- No collidable prop may overlap a window's `Repair` box. That is 7 x 6 x 6, centred 2.5-3 studs inside the barricade.
- No collidable prop may contain the `Inside` landing point.
- A player needs **>= 7 studs clear depth** in front of the barricade across the full window width.

Sweep this run: rays from each `Block` along the inward normal at lateral offsets -3..3, plus a probe at `Inside`.

| Window | Zone | Blocker | Clear depth in front of barricade (offsets -3..+3) | `Inside` inside prop | Verdict |
|---|---|---|---|---|---|
| **Window_5_2** (29, 70) | Z7 back lot | `BackLot/Car_sedan_red_16_w2_lod` (30, 2.1, 63.2), rotY 80 | 3.3, 3.1, 3.0, 2.8, 2.6, 2.4, 2.2 | yes (0.1 inside the car) | **FAIL** |
| **Window_3_2** (78.8, -56.6) | Z7 street | `Street/Car_wagon_cream_12_w1_lod` (67.8, 2.3, -56.9), rotY -100 | 3.3, 3.2, 3.0, 2.8, 2.6, 2.5, 2.3 | yes (0.16 inside the car) | **FAIL** |
| **Window_4_1** (52, -39) | Z2 diner | `Diner/Booth_s1` (53, -35): booth back against the wall under the window | 0.4 x5, 8, 8 | yes | **FAIL** |
| Window_1_4 (-23.8, 42) | Z1 shop | `Shop/CoolerBank4_s3`, 0.9 from `Inside` | 8 x4, 2.3 x3 | no | minor |
| Window_2_2 (-60.8, 20) | Z1 garage | `Garage/Drum_red_2`, one edge | 8 x6, 1.4 | no | minor |
| Window_6_1 (90, -39) | Z4 laundry | `Laundry/Washer_s0`, one edge, in the Repair box | 7.7 x5, 8, 0.5 | no | minor |
| Window_6_2 (100, -39) | Z4 laundry | `Laundry/DryerStack_s1`, one edge | 2.1, 8 x4, 7.7 x2 | no | minor |
| All others (12) | - | - | >= 6.2 | no | ok |

**Measured check requested: room in front of Window_5_2.** The ray scan used collision group Players, from the barricade collider (z 69.5) to the sedan's north face.

| x | Clear depth |
|---|---|
| 21 | 4.64 |
| 24 (window left edge) | 3.76 |
| 26 | 3.41 |
| **29 (window centre)** | **2.88** |
| 32 | 2.35 |
| 34 (window right edge) | 1.99 |
| 37 | 1.46 |
| 39 | opens up |

- **The clear width in front of Window_5_2 is 2.9 studs at the centre, narrowing to 2.0 at the right edge.** A player (bbox 4.2 x 1.5, HRP 2 wide) fits only from x ~25 to 31.
- The spot is reachable only from the west, round the car's west end via (19,57) and (18,66). MoveTo stalls on the way in. From the east the player stops at (38.4, 68.5).
- It is a dead-end pocket: zombies vault in straight onto the car (`Inside` (29,3,66.5) is inside it) and the player has no exit except west.
- Images:
  - pocket looking N: `1795481962007-6c59vm`
  - pocket looking S over the car: `1795481963839-eesbar`
  - wide, car nosed into the slot: `1795481965772-0cqz9n`
  - also `1795481750515-54e387` (Z7_BE_W)
- Window_3_2 is the same pocket: 2.9 at the centre, 2.5 at the south edge. Images: wide `1795482177014-ic7rcj`, inside `1795482178864-153ft3`.

**Suggested source fixes (layout):**
1. **Red sedan.** Keep the north face >= 7 studs off the fence line (z <= 62.5) for x 24-34.
   - For example, set rotY to 90 (parallel to the fence) and put the centre at about (30, 58.5). The north face lands near z 62.1 and the south face near 55.0, which leaves about 7 to the shop and car-wash back walls at z 48.
   - Or move the car fully out of the x 24-34 approach. Do not put it east of x 39, because that closes the route to the DriveInGate at (58, 65).
2. **Cream wagon.** Keep the east face <= x 72.5 (7 off the slot wall at 79.5) across z -60..-53. Shifting the centre about 4.5 west, to around (63.3, -56.9), is enough.
3. **Booth_s1 at (53, -35).** Remove it or move it off the window spans x 48.5-55.5 and 64.5-71.5. The free wall spans on the south wall are x 40.5-48.5 and 55.5-64.5; the 46 and 60 booths already sit there.
4. **Minors in the same class.** Nudge each prop so it is >= 3.5 off the 7-wide approach, then re-run the sweep:
   - CoolerBank4_s3: move it about 1.5 toward +X or +Z so the Window_1_4 landing point clears it by >= 1.8 (agent radius).
   - Drum_red_2
   - Washer_s0 next to Window_6_1
   - DryerStack_s1 next to Window_6_2
5. **Gate.** Add the window-approach check to `maps/_gate/preship.py` and to the Studio sweep: `Inside` not in any collidable prop, `Repair` box free of collidable props, >= 7 clear depth. The existing prop-vs-collider clip sweep cannot see this class: the cars touch no collider, and the `Repair` boxes are CanQuery off.

## Zone notes (A-E checked, all PASS except C1 above)

### Z1 Shop + garage: PASS
- Walked: shop SMG wall, counter aisle, front door, west side, Door_Garage, the lift bay, the shotgun wall, the roll-up, then out to the forecourt. Nothing blocked.
- The Review 9 fixes held:
  - no stub inside the garage
  - Poster_s3 flush
  - fridge glass tinted, with cracks and smashed panes
- Route note: MoveTo straight from (19,20) to (8,14) stalls behind the checkout counter (this is the counter layout). The way round is the 3-stud staff gap at x 21-23.
- Minors:
  - mirror Reflectance 0 (carried)
  - garage tyre stacks Tires3_s5/Tires4_s3 read as solid black blobs with no tread or rim detail (D2): `1795481094088-zq7cf9`, `1795481097473-kiezld`
  - Garage ShopLight_tube (-36, 6) hangs 0.22 above the lift crossbar (reads fine)

### Z2 Diner + storeroom / power room: FAIL (C1: Booth_s1 under Window_4_1)
- The storeroom doorway is the west wall at x 67.5, z -15.5..-8.5 (7 wide), and it is clear. My stall at (68.2,-14.9) was a straight-line MoveTo into Wall065, not a prop.
- **Power on** (lever pulled by me):
  - lever flips down
  - the 6 fuse lamps light amber and red
  - the pendants light warm
  - images: fuse `1795481306950-3en0qh`, counter `1795481308799-yxd9bj`, dining room `1795481310349-h7zlty`
  - before power: `1795481267233-pduvot`, `1795481213151-laocd5`
- **Owl neon** after power: red outline with yellow eyes and perch, readable, not glare-white: `1795482135717-pxbxz8`, `1795482141132-49u6ce`.
- Minors:
  - menu board is a black panel with blank stripes (carried)
  - **new:** the black checker tiles (`Static_Floors_0_C1`, Rubber 28,28,28) stop at x ~65. The east third of the dining room (x 65-79.5, jukebox and Grinder side) is plain green `Static_Floors_0_C7`, and it reads as an unfinished floor: `1795481231734-zroat9`, `1795481237318-0nyg3d`. Extend the tile pattern to the east wall.
  - **new (D2):** the 28,28,28 tiles render pure black in the captures. Raise them to about 45: `1795481216454-vr7t71`.

### Z3 Car wash: PASS
- Walked from (40,7) along the conveyor to (40,36.8): spray, brush 18, mitter 25, brush 31.5, dryer 37.5. Every arch was passable (y 3.4 on the conveyor).
- The north-west side opening to the back lot reads as intended ("DON'T GO IN").
- Minor (carried): floor drains, pads and nozzle holes are pure black (`1795482086068-duz155`, `1795482080918-edocgq`). Use about 55,55,60.

### Z4 Laundry / Lane: PASS
- The laundry exit to the courtyard is 9 wide (x 90.5-99.5 at z -16.5). The cart sits 4.5 inside, so there is >= 12.5 clear beside it.
- The lane in front of the car-wash door is clear, with readable graffiti ("NO WAY OUT").
- Minor: C1 class instances Window_6_1 / 6_2 (table above).

### Z5 Motel + pool: PASS
- Walked stair A up, the south gallery, the east gallery, stair B down, the pool north side and the vending corner.
- Wedge attempts:
  - Stair A, from the east at z -8/-4/-9: stopped at x 91.4.
  - Stair A, from the south: stopped at z -10.2.
  - Stair A, with a jump: no entry.
  - Stair B, from the south at x 124/127/130/133.5: stopped at z 37.6.
  - Stair B, from the east: stopped at x 135.2.
  - **No wedge space.**
- Gallery rails are continuous. The joints sit on posts.
- Minors:
  - VendGlass has no crack; unit windows are flat panels (carried)
  - stair side stringers are flat featureless navy slabs (`1795481407125-p6g6x7`)
  - `MotelUnit_0_open_s1` (124,-15) door is ajar into the 2-stud facade but reads as nearly closed (`1795481637135-9iuqlr`), so it is not a B2 finding

### Z6 Drive-in: PASS
- The screen after power shows a lit sky/mountain image (`1795481655967-6kmxsj`, `1795481660801-wso991`).
- The concession reads at a glance (`1795481726150-3r2h35`). Cars are grounded and the red pickup has its door open.
- Minors (carried):
  - SpeakerPost sunk 0.30
  - plain condiment table

### Z7 Back lot / Street / outskirts: FAIL (C1: Window_5_2 sedan, Window_3_2 wagon)
- Outskirts from the road (S views) show layered pines with undergrowth, power poles, a burning wreck with a smoke column, and cones and barriers. Nothing reads as flat empty land (`1795482108719-aomlvl`, `1795482132030-knr14u`, `1795482205212-2tp66l`).
- Minors (carried):
  - `Barrier_s10_v001` (84,34) bottom -0.16
  - the 4 floating PineCards from review 9 were not re-measured this run (the float sweep below covers the Trees folder, not Forest)

## Scripted sweeps (Server, read-only, all zones)
1. **Float / sink** (446 prop models; lowest corners vs rays down):
   - FLOAT hits are the intended set only: window frames (bottom 2.64-2.68 = sill), ceiling grid and aisle signs, BoardedGlass, VendGlass, PowerLever, tape between cones, pool ladder, Poster_s5 (wall).
   - At the limit (+0.05): `TrashCan_s1` x2, `Chainlink12_np`, `Chainlink4_np`.
   - **No floating spill, bin, barricade or floor item.**
   - SINK hits are the same structural embeds as review 9:
     - chain-link -0.5/-0.6, barrier braces -0.43/-0.81
     - wash arches -0.53, canopy -0.88, pumps -0.38
     - poles and streetlights, bushes -0.31, pines, stairs -0.34
     - motel units -0.17/-0.18, SpeakerPost -0.30, Barrier_s10_v001 -0.16
2. **Clip** (2597 visible prop parts vs `Structure.Colliders`, AABB depth > 0.3): **160 pairs, identical to review 9**. They are all intended classes: chain-link in fence colliders, barricades in slot blockers, frames in sockets, the roll-up, drums in strip blockers, Stair10 in the landing, diving board and ladder at the pool fence, mirror plates, BoardedGlass, road-edge greenery, and the StreetLight/blue-sedan false positives.
3. **Cars vs anything** (new; `GetPartsInPart` per car part vs all non-ground parts): all clear except `Car_sedan_blue_11` x `Fence002` (verge, carried). The two C1 cars touch nothing, which is why only the window-approach sweep catches them.
4. **Off-wall**:

   | Item | Gap |
   |---|---|
   | Poster_s1..s5 | 0.015 |
   | Flyers_s2..s5 | 0.010-0.011 |
   | Clipboard_s1/s2 | 0.035 |

5. **Wall-buys**: all clear of door and window frames.

   | Wall-buy | Position | Gap to wall |
   |---|---|---|
   | SMG | (8.5, 47.5) | 0.015 |
   | Shotgun | (-61.5, 10) | 0.015 |
   | MG | (79.5, -21) | 0.015 |

6. **Rails / fences**: gallery rail runs meet on posts. Fence-line gaps are only the two buyable passages (sunk for the run): `Debris_DriveInGate` x61 z60..70 and `Debris_DriveIn` z46 x104..114. The boundary is confirmed by the flood fill.
7. **Window sockets**: all 11 frames have their bottom at the 2.70 sill. The planks sit inside the slot frames.
8. **Window approach / landing** (new): see C1. 3 FAIL, 4 minor, 12 ok.
9. **Escape flood fill** (collision group Players, 2-stud grid, 0.9 spherecast at y 2.6, ground check, from (3,-12), bounds x -90..190 / z -90..140): **4961 cells, reach x -60..164 / z -66..118, 0 outside**. This is the same extent as review 9; the cell count is lower because of the added ground check.

## BLOCKED routes
- **Window_5_2 pocket**: from the east it stops at (38.4, 68.5); from the west it is reachable only round the car (C1).
- Stalls cleared by walking round:
  - checkout counter (18, 16.5): use the staff gap at x 21-23
  - teal sedan (23.1, -28.9), carried
  - storeroom to diner straight line into Wall065: use the doorway at z -15..-9
  - laundry exit at x 90: the doorway is x 91-99.5

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35 deg down/30 deg up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_SMG | 4.6,38.3 | 1795480976463-v59krl | 1795480978113-5oymad | 1795480979746-6w8oyd | 1795480981371-8duyx3 | 1795480983094-qemks3 | 1795480984779-b0calb |
| Z1_E (counter aisle) | 19.6,14.4 | 1795481050275-ymck6k | 1795481052042-w3gqqm | 1795481053627-kylya2 | 1795481055323-cyqasl | 1795481057009-3ivmuu | 1795481058644-xrt1rw |
| Z1_F (front door) | 2.8,11.9 | 1795481071258-j0du1b | 1795481072958-x5fho9 | 1795481074688-4cpcwm | 1795481076374-dwr25m | 1795481077990-ys39jy | 1795481079525-q701nj |
| Z1G_B (lift bay) | -36.1,19.5 | 1795481090641-uwjorj | 1795481092376-prc61b | 1795481094088-zq7cf9 | 1795481095740-6lo4e9 | 1795481097473-kiezld | 1795481099040-g8vvps |
| Z1G_SG (wall-buy) | -51.5,12.7 | 1795481109406-lhz2ev | 1795481111172-rrghtk | 1795481113005-qs6864 | 1795481114756-60fkat | 1795481116706-9alf0k | 1795481118239-3uvmqu |
| Z1G_C (roll-up) | -47.3,0.8 | 1795481129270-zwvp9d | 1795481130954-99o3ji | 1795481132689-2zf5q9 | 1795481134355-j8mpyd | 1795481136205-ao3ps0 | 1795481137788-10n2ea |
| Z7_FW (forecourt W) | -22.8,-23.5 | 1795481150854-pj5irj | 1795481152570-ync75c | 1795481154306-mnpbcc | 1795481156038-9rsyri | 1795481157937-2tnmy1 | 1795481159471-gxfnok |
| Z7_FC (pumps) | 3.8,-26.1 | 1795481183118-gh9f6f | 1795481184971-k09rb0 | 1795481186688-u5e2o7 | 1795481188304-9soiez | 1795481190270-xooaka | 1795481191637-6dagp7 |
| Z2_C (diner) | 51.3,-24 | 1795481209768-5pt92w | 1795481211486-etso6k | 1795481213151-laocd5 | 1795481214869-xrwbwt | 1795481216454-vr7t71 | 1795481218459-fkozv1 |
| Z2_E (Grinder) | 69.2,-25.9 | 1795481231734-zroat9 | 1795481233518-4zp296 | 1795481235385-1c45x0 | 1795481237318-0nyg3d | 1795481239201-aiyxi5 | 1795481241067-inwf8y |
| Z2_P (power room) | 73.9,-12 | 1795481261917-af1fb4 | 1795481263718-kfwmmx | 1795481265550-kpfhe1 | 1795481267233-pduvot | 1795481269084-dam9id | 1795481270801-yf555m |
| Z4_L (laundry) | 91.6,-25.2 | 1795481357297-1ir9ru | 1795481358896-vb801p | 1795481360646-hir4j0 | 1795481362397-uf66jl | 1795481364179-13do4a | 1795481365797-6jyl4u |
| Z5_A (stair A foot) | 92.4,-6.7 | 1795481405661-xd5e1k | 1795481407125-p6g6x7 | 1795481408994-7xuhcy | 1795481410810-3aqvlr | 1795481412276-3cl5th | 1795481413743-p09or2 |
| Z5_G (S gallery, y13) | 103.4,-13 | 1795481471017-255825 | 1795481472626-d8jc8r | 1795481474290-zrexau | 1795481476225-b68ghn | 1795481477975-4lau37 | 1795481479524-4aou7k |
| Z5_GE (E gallery, y13) | 137,13.1 | 1795481498957-uau5ts | 1795481500540-g29zmg | 1795481502406-hyeacb | 1795481504325-pnuso9 | 1795481506058-o5a7fd | 1795481507422-nhlz0l |
| Z5_PN (pool N / stair B) | 120.3,35.1 | 1795481575073-x4ltll | 1795481576704-vtqzsb | 1795481578354-1qoj5z | 1795481580204-hsl870 | 1795481582020-oknz3c | 1795481583621-n0lgsu |
| Z5_V (vending) | 128.2,-6.2 | 1795481618286-qfcbzp | 1795481620003-9gagam | 1795481621741-i5vf0g | 1795481623519-9dtuid | 1795481625304-wdqsb2 | 1795481626868-y04a9g |
| Z6_A (gate) | 112,62 | 1795481652504-boz64m | 1795481654217-87c93j | 1795481655967-6kmxsj | 1795481657534-nigu2s | 1795481659485-xeykzt | 1795481660801-wso991 |
| Z6_E (east rows) | 150.5,107.6 | 1795481678216-0edwvy | 1795481679934-k43g84 | 1795481681636-7gkvy0 | 1795481683249-zw3afa | 1795481685203-wnksk1 | 1795481686666-ne7c5b |
| Z6_C (concession side) | 88,90.1 | 1795481701283-hxm2gs | 1795481703015-ejo6f9 | 1795481704615-sfw9r6 | 1795481706465-ylfzm0 | 1795481708500-p7zve8 | 1795481709864-ax2p7i |
| Z6_W (snack bar front) | 70.9,63.4 | 1795481722465-vbf5j3 | 1795481724299-4074e2 | 1795481726150-3r2h35 | 1795481727949-dl9kow | 1795481730066-17owx1 | 1795481731547-x56xfc |
| Z7_BE (back lot E) | 42.8,60.3 | 1795481748698-nb84jf | 1795481750515-54e387 | 1795481752215-jifigd | 1795481753881-bsk3g1 | 1795481755916-4uuiey | 1795481757364-cy58dn |
| Z7_BC (back lot centre) | 3,57.9 | 1795481978306-40nrea | 1795481979938-0a1hik | 1795481981658-jkn4n8 | 1795481983504-v5al8h | 1795481985372-mj6kl2 | 1795481986970-9gpdyb |
| Z7_BW (back lot W) | -15,57 | 1795482004088-b9omcl | 1795482005620-1900xi | 1795482007304-m7by5l | 1795482009220-qtn2xz | 1795482011022-h601ox | 1795482012518-eki34p |
| Z4_LN (lane / car-wash door) | 38.9,1.7 | 1795482032871-9d76ri | 1795482034719-j2udgq | 1795482036436-wzx39n | 1795482038169-kogj06 | 1795482040071-qb197l | 1795482041641-g46uy9 |
| Z3_A (spray/brush) | 40,13.2 | 1795482060300-3s5npo | 1795482062117-4zuab0 | 1795482063736-e0i6d7 | 1795482065383-xu935y | 1795482067351-n89kmp | 1795482068850-7fkw65 |
| Z3_DRY (dryer arch) | 40,36.8 | 1795482079018-x441hi | 1795482080918-edocgq | 1795482082617-buuwlb | 1795482084300-kp25jr | 1795482086068-duz155 | 1795482087600-0w2w1a |
| Z7_SC (street centre) | 5.7,-49.6 | 1795482108719-aomlvl | 1795482110418-0rj8m3 | 1795482112315-mo1tu2 | 1795482113932-20vean | 1795482115933-9xm97c | 1795482117297-ssfwwn |
| Z7_SE (street E / owl) | 57,-52 | 1795482132030-knr14u | 1795482133900-4u630u | 1795482135717-pxbxz8 (owl) | 1795482137514-9aynt9 | 1795482139416-ypy6nl | 1795482141132-49u6ce |
| Z7_SW (street W slot) | -51.2,-58 | 1795482205212-2tp66l | 1795482207012-cnkhd0 | 1795482208829-3j8y5k | 1795482210612-51g14g | 1795482212680-fs2j1a | 1795482214145-q84tud |

**Extra captures:**
- After power: fuse `1795481306950-3en0qh`, diner counter `1795481308799-yxd9bj`, dining room `1795481310349-h7zlty`.
- Motel open door close-up: `1795481637135-9iuqlr`.
- Window_5_2 pocket: N `1795481962007-6c59vm`, S `1795481963839-eesbar`, wide `1795481965772-0cqz9n`.
- Window_3_2 pocket: wide `1795482177014-ic7rcj`, inside `1795482178864-153ft3`.

## To fix (builder)
1. **FAIL, C1 class:**
   - Red sedan off Window_5_2: north face z <= 62.5 across x 24-34, e.g. rotY 90 at (30, 58.5).
   - Cream wagon off Window_3_2: east face x <= 72.5, e.g. centre about (63.3, -56.9).
   - Remove or move `Booth_s1` (53,-35) off Window_4_1.
   - Then nudge the four minor class instances: CoolerBank4_s3, Drum_red_2, Washer_s0 at Window_6_1, DryerStack_s1 at Window_6_2.
   - Add the window-approach check (`Inside` free, `Repair` box free, >= 7 clear depth) to `preship.py` and the Studio sweep, and re-run it map-wide.
2. **Minors (new):**
   - extend the diner black checker to x 79.5
   - raise the diner black tile colour to about 45
   - give the garage tyres tread and rim detail or a lighter colour
3. **Minors (carried):**
   - car-wash pads, drains and nozzles not pure black
   - mirror Reflectance about 0.3
   - SpeakerPost +0.3
   - diner menu board
   - VendGlass crack
   - Barrier_s10_v001 +0.1
   - the 4 floating PineCards from review 9

Re-review scope after the fix: Z2 diner (booth), Z7 back lot and street (both pockets) as targeted walks, plus the window-approach sweep on all 19 windows.
