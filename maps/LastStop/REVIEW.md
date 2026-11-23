# Last Stop: play-test review (eighteenth map review, full method, after PR #218)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 48 six-view stops, images: 298)

| Zone | Verdict |
|---|---|
| Z1 Shop (store + garage) | **FAIL** (A3: shop posters ×5 sit 0.115 off the wall; A2: the shop front fascia end pokes 0.2 into the garage) |
| Z2 Diner + storeroom (power) | PASS (minor only). I pulled the lever myself; fuse box, pendants and owl neon all light. |
| Z3 Car wash | PASS (minor only). I walked the whole tunnel through the brushes. |
| Z4 Laundry / Lane | PASS. The doorway sill still holds. |
| Z5 Motel + pool | PASS (minor only). The drums and the no-wedge fix at stairs A/B still hold. |
| Z6 Drive-in | PASS (minor only). The fence slots are still closed. |
| Z7 Back lot / Street / outskirts | PASS (minor only). **PR #218 apron fix verified:** no barricade foot or brace floats. |
| E1 wall-buys | PASS (SMG, Shotgun and MG are each 0.015 off the wall, with no overlaps) |

## How this run was done
- **Setup:**
  - Studio was in Edit with TestLock "A". I kept it at "A" during the run.
  - Play, then Client `Remotes.Party:FireServer("Solo","LastStop")`.
  - Server loop every 0.3 s: `DevGod`, MaxHealth/Health 1e6, `workspace.Zombies` cleared, FireRateMult 0.001, Reserve/Mag 0, Points 1e6.
  - `Open` on every Zone model.
  - Sank 130 `Door_*`/`Debris_*`/`Shutter_*`/`Buy_*` parts by 60 studs, with CanCollide/CanQuery off.
  - Client: ScreenGuis off. A RenderStep hid the rig and the camera viewmodel/guis.
- **Walking:** `Humanoid:MoveTo` with a 6 s timeout per waypoint.
- **Captures:** screen_capture with camera_position/look_at at eye height (root + 1.6, so y 4.6-4.7, 14.6 on galleries, 4.9-5.0 in the raised car-wash tunnel).
  - Six views per stop: S (-Z), W (-X), N (+Z), E (+X), D (35° down), U (30° up).
- **Input watch** (InputBegan logged to a player attribute):
  - Apart from my two E presses at the lever, foreign input arrived twice: MouseButton1/LeftAlt/Focus around the Z4/Z5 stops, and a short D/R/E/S/A burst late in the run.
  - Every stop position was read back from the root after its walk, and the cameras were pinned by explicit position, so no capture was affected.
  - Power was already on by then, so the stray E triggered nothing.
- **Teardown:** server loop off and binds removed, then I stopped my own Play. In Edit, TestLock is nil and the camera is Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## PR #218 fix verification (back-lot barricades at Window_5_1 / Window_5_2)
1. **Geometry (Edit + Play raycasts): FIXED.**
   - `Static_Ground_0_C1` now covers x -6.6..4.6 and x 23.4..34.6, z 70.0..71.8, with top y 0.00 and bottom y -0.60.
   - Rays at z 70.3-71.8 under both barricades hit `Static_Ground_0_C1` at y 0.00 (terrain at x ±7 off the apron is at -0.49..-0.61).
   - The outer feet/braces `Barrier_s10_v001_C3`/`C5` (y 0.00..0.55, z 70.25..71.15) now stand on the apron top. **Gap 0.00.** The inner feet stand on `Static_Ground_0_C0` (y 0.00).
   - Under the apron: terrain at its north edge (z 71.8) is at -0.61 against the apron bottom of -0.60, a 0.01 seam. At the x ends the apron is buried 0.0-0.1. **The slab does not float anywhere.**
2. **Visual:**
   - From the back lot (Z7_BAR1_in `1795477298648-b57u10`, Z7_BAR2_in `1795477208316-7akgdf`), both barricades stand on asphalt right up to the fence line, with glass shards at the foot.
   - From outside, low and high (Z7_BAR1_out `1795477300383-hoepux`, Z7_BAR1_outlow `1795477301995-egsjpl`, Z7_BAR2_out `1795477210341-bcglw1`, Z7_BAR2_outlow `1795477211864-vkw0u0`), the apron reads as a dark asphalt plinth under the barricade.
     - It sits on the grass, with no daylight under it.
     - It lines up with the existing dark strip under the chain-link runs on both sides.
     - Not a floating slab.
   - Minor, optional: the apron's outer face shows 0.5-0.6 of vertical side above the grass. It looks like a curb. Sloping the terrain up to y -0.1 along z 71.8-73 would soften it.
3. **Earlier fixes still hold:**
   - **Convex mirror:** in the shop corner, plates C1/C3/C4/C5 seated in `Wall018`/`Wall000`, and it reads as a dome (Z1_MIR_U `1795476146606-vpop71`).
     - Minor (carried over): Reflectance is still 0 on all parts.
   - **Strip drums** at both stairs (Z5_SA_W `1795476765221-2gict1`, Z5_SA_D `1795476770746-kswxir`, Z5_DECK_S `1795476940040-nkvojg`).
   - **No wedge at stair A/B:**
     - Stair A: MoveTo (85.2, -5) from the strip mouth stopped at the blocker (86.6, -10.8).
     - Stair B: (126, 44.6) and (132, 44.6) from the foot went up onto the treads (125.4, 6.6, 42.3) and (130.7, 10.0, 42.2).
   - **Laundry doorway sill:** the DoorFrame8 (80, -30) metal threshold plates C3-C6 (y 0.01-0.06) cover the doorway. No asphalt shows.
   - **Drive-in fence slots closed:** the fence sweep below finds only 0.53 post seams.

## Power-on checks (after my lever pull)
- **Power:** before the pull, `Power` was false. I pressed E on `Buyables.PowerSwitch` (78.8, 4.4, -12) from 5.3 studs, and `Power` was true.
  - The first press, from 8.5 studs, was out of prompt range (MaxActivationDistance 7).
- **Fuse box:**
  - Before: dark (Z2D_PW_E `1795476547522-43df4e`, Z2D_PW_U `1795476551110-64evf5`).
  - After: indicators and lamp lit (Z2D_ST_E_after `1795476591924-1bri25`, Z2D_ST_U_after `1795476593824-tu3he4`).
- **Diner pendants:** lit red/amber after, seen through the diner window from the lane (Z4_LANE_S `1795477369973-03qmxn`, Z3_BR18_S `1795477353856-sxhq5k`).
- **Drive-in screen:** pale grey-blue with a black mountain silhouette, not glare-white (Z6_A_N `1795476974855-gdn1bs`, Z5_G1_N `1795476800961-yfnjwh`, Z6_A_U `1795476979436-cm4t23`).
- **Owl neon:** lit red with amber eyes and perch, readable from the road (Z7_R3b_E `1795477395306-py808p`, Z7_R3b_U `1795477398321-ggmtcl`).

## Findings (A-E)

### Z1 Shop + garage: FAIL
- **[A3] Shop posters `Shop/Poster_s1..s5` are 0.115 off their walls.**
  - The poster sheet `Poster_sN_C0` (0.01 thick) sits at:

    | Poster | Sheet position | Wall face | Gap |
    |---|---|---|---|
    | s1 | z 8.62 | 8.50 | 0.115 |
    | s2 | z 8.62 | 8.50 | 0.115 |
    | s3 | x -24.38 | -24.50 | 0.115 |
    | s4 | x 24.38 | 24.50 | 0.115 |
    | s5 | z 47.38 | 47.50 | 0.115 |

  - All four corner rays give the same 0.115 to `Structure.Colliders`. That proxy is exact here: `WallBuy_SMG` on the same wall at z 47.5 measures 0.015.
  - This is over the 0.05 rule. Last run measured 0.051 and logged it as minor. The rebuilt Level1 has the sheets a further 0.06 out.
  - Fix in the map source: move each poster 0.10 toward its wall (s1/s2 z → 8.52, s3 x → -24.48, s4 x → 24.48, s5 z → 47.48), or set the poster wall offset to 0.005.
  - img: Z1_MIR_W `1795476139272-lnxfg2`, Z1_F_W `1795476120540-89pw6f`, Z1_POSTER_side `1795477513850-rau6cf`
- **[A2] The shop front fascia `Static_Roofs_0_C7` (Burlap, x -26.20..26.20, y 12.5..15.1, z 6.5..7.1) runs 0.2 past the shared shop/garage wall into the garage.**
  - The ceiling slab `Static_Roofs_0_C5` (x -26.20..79.5, y 12.2..12.5, ends z 7.1) does the same.
  - From inside the garage, a ray from (-34, 6, 18) hits the fascia end face at (-26.19, 13.35, 7.10). It shows as a beige stub high on the dark garage east wall, near the front corner.
  - Fix in the map source: trim the west end of the shop front fascia and the front ceiling slab to x -25.9 (inside the wall). Or extend the garage east wall cap over them.
  - img: Z1G_SG_U `1795476218237-ddgxyy`, Z1G_stick_check `1795476242670-l1qrh7`
- Minor (carried over): the mirror has no reflectance (optional Reflectance 0.3 on C2/C4).
- Walked: store loop, the SMG wall-buy, the front door, the mirror corner, Door_Garage, the garage, the shotgun wall-buy, Rollup and Shutter. No blocks.
- Route note: (8, 22) from (19.6, 17.9) stalls on a gondola end at (18.1, 21.2). The aisle via (12, 30) works.

### Z2 Diner + storeroom: PASS (minor only)
- Lever, fuse box and pendants are verified (see above).
- Clipboard and flyers are flush (0.010-0.035).
- `Diner/PowerBox` touches `Wall054` by 0.02 only, which is flush.
- Minor (carried over): the menu board is still a black panel with blank stripes (Z2D_B_N `1795476527039-55t8ng`).
- Route note: (42, -34) from the road stalls at the diner's south wall line (40.3, -41.3). The door at (42.6, -23.9) is reached via the forecourt.

### Z3 Car wash: PASS (minor only)
- **Walked the whole tunnel through the brushes** with no stall:
  - back lot → (29, 45) → north bay (38.1, 45) → dryer arch (39.8, 40.0)
  - → 37.5 → brush 31.5 → mitter 28.6 → 26.5 → 22 → south brush 20.0 → 15 → spray 11.5 → z 6 → lane z 4.0.
- Minor (carried over): the conveyor pads and floor drains are pure black rectangles that read as holes. Lift them to about 55,55,60 (Z3_DRY_D `1795477328410-0kj3v7`, Z3_MIT_D `1795477344774-otcnr7`, Z3_BR18_D `1795477360590-8xgnpd`).

### Z4 Laundry / Lane: PASS
- The sill holds.
- Laundry: cracked glass, blood, spilled bottles, a cart, the locker unit and a clear floor (Z4_L2_D `1795476672035-f05p7h`, Z5_C1_S `1795476685401-hdcevy`).
- The lane ends at the chain-link (Z4_LANE_E `1795477375156-bu8ldc`).

### Z5 Motel + pool: PASS (minor only)
- I walked:
  - stair A up to the north gallery
  - the north gallery to x 136
  - the east gallery z -12..39
  - down stair B
  - around stair B's south side to (136.2, 40.4)
  - the courtyard, perk/vending and the pool deck
- Rails continuous, stairs clear.
- Minor (carried over): VendGlass has no crack, and the unit windows are flat panels.
- Route notes:
  - (92, 7.5) from (96.9, 2.3) runs into the drained pool steps (y 1.4). This is by design.
  - (92, 0) and (89.7, 7.4) from the stair A strip mouth are blocked by the strip blockers, as intended.
  - Going round via (97, -2) → (91, -1) → (91.8, 5) works.

### Z6 Drive-in: PASS (minor only)
- Screen lit, fences continuous, gate pocket OK.
- Minor (carried over):
  - `DriveIn/SpeakerPost` (114, 105.4) base is still sunk 0.30. Raise it 0.3.
  - Plain condiment table and the shuttered snack hut (Z6_H_W `1795477046719-v4b16a`).
- Route notes:
  - (130, 62) from (114.5, 59.4) stalls at the car around (122, 68).
  - (110, 100) from (125.9, 108) stalls at the wagon (117.8, 92.9).
  - (68, 78) and (82, 78) from the north stall on `Concession_s1` (z 89).
  - Going round via (88, 92) → (88, 76) → (76, 68) works.

### Z7 Back lot / Street / outskirts: PASS (minor only)
- The barricade fix is verified (see above).
- Outskirts:
  - layered pine line, undergrowth, power poles and a street light
  - the road barricade with cones, wrecks, and the moon
  - "MOTEL SAFE?" and "HELP US" graffiti
  - (Z7_R3b_W `1795477391623-72z5uw`, Z7_R3b_S `1795477389888-d163pv`, Z7_B2_W `1795477228978-i9oryc`)
- Minor (new): 17 `Forest/PineCard_*` background cards have their bottom edge 0.06-0.42 over the terrain under the whole card base. Those inside 20 studs of the play area are:
  - (31.6, 84.5), 0.13
  - (-25.7, 84.3), 0.33

  From the back lot the base is hidden in the undergrowth at night (Z7_PINE_check `1795477473355-jccly0`). Optional: drop each card by its gap + 0.1.
- Minor (carried over): the verge bushes are faceted, rock-like shapes.
- Route notes (none trap the player):
  - pump island at (5.6, -29)
  - the red sedan wreck in the back lot at (38.9, 65.3), which the Humanoid steps onto at y 3.4
  - teal dumpster at (-5.5, 61.4)

## Scripted sweeps (Server, read-only)
1. **Float / sink** (826 prop models, lowest visible part vs rays to ground):
   - Intended hits:
     - wall/ceiling items: flyers, posters, clipboards, pendants, lever, the shop light, ceiling grid, troffer, aisle signs, window frames (bottom 2.70), BoardedGlass, glass panes, tape
     - embedded chain-link -0.20..-0.50, pump islands -0.30, the drained-pool ladder
     - bushes in terrain at -0.16..-0.33
   - At the limit: `TrashCan_s1` ×2 at 0.05, `Chainlink4_np`/`Chainlink12_np` at 0.05, `DeadTree_s2` (32.4, -114.2) at 0.16, which is outside the play area.
   - PineCards: see Z7, minor.
   - `SpeakerPost` at -0.30: minor.
   - **No floating barricade.**
2. **Off-wall** (corner rays along the thin axis to `Structure.Colliders`):

   | Item | Gap |
   |---|---|
   | flyers ×4 | 0.010 |
   | clipboards ×2 | 0.035 |
   | wall-buys ×3 | 0.015 |
   | **Shop posters ×5** | **0.115 (FAIL A3)** |

3. **Clip** (`GetPartsInPart`, 2545 visible prop parts vs Colliders, AABB depth > 0.3), all intended except the fascia above:
   - chain-link in their fence colliders (0.35)
   - barricades in their window blockers (0.75)
   - window frames in their sockets (0.30)
   - Rollup in the wall ends (0.65-0.77)
   - drums in the strip blockers
   - Stair10 in its landing collider
   - DivingBoard/PoolLadder at the pool edge (0.53/0.60)
   - mirror plates (0.38)
   - PowerBox, CigWall and Gondola backs: the true rotated overlap is 0.01-0.11, so flush
   - power pole, sedan, pines and bushes in the outer road fence `Fence002` (outside the play area)
   - street light vs `Wall045` (bounding box only)
4. **Wall-buys:** SMG (8.5, 5.2, 47.46), Shotgun (-61.46, 5.4, 10), MG (79.46, 5.4, -21). Each is 0.015 off the wall, with no visible overlap.
5. **Rails / fences:**
   - Every chain-link run seam is 0.53, and each is backed by a Fence collider.
   - The 10.1 gaps at the back-lot z 70 line (x -1, 29) and the 9.35 gap at the drive-in z 120 line (x 155) are barricaded window slots, backed by Wall111-116 and Wall127-129.
   - The z 46 x 109 gap is the drive-in gate (`Debris_DriveIn`, a buyable).
6. **Window sockets:** all 11 window frames are 6.6 frames with the bottom at 2.70, centred on their Window_* sockets. The 6 door frames have their bottom at -0.02.
7. **Escape flood fill** (collision group "Players", from (3, -12), 2-stud grid, 0.9 spherecast at 2.6, bounds x -90..190 / z -90..140): **5076 cells, reach x -60..164 / z -66..118, 0 outside.**

## BLOCKED routes
- **None that trap the player.**
- The wedge attempts at stairs A and B failed, as intended.
- Straight-line MoveTo stalls, none of them traps, all resolved by walking around:
  - shop gondola at (18.1, 21.2)
  - pump island at (5.6, -29)
  - diner south wall at (40.3, -41.3)
  - stair A strip blockers at (89.4, -10.7)
  - drained pool steps at (96.5, 6.1)
  - drive-in car at (122.1, 68.4)
  - drive-in wagon at (117.8, 92.9)
  - concession hut at (70/80, 89)
  - back-lot sedan wreck at (38.9, 65.3)
  - back-lot teal dumpster at (-5.5, 61.4)

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35° down/30° up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | 0.2,33.2 | 1795476049128-mowuph | 1795476053721-3x7hv7 | 1795476055283-37bo9u | 1795476056794-yte6fe | 1795476058260-hjx28e | 1795476059896-0c9uq2 |
| Z1_SMG | 6.5,39.8 | 1795476068045-b3wtof | 1795476069744-68rgef | 1795476071627-iowqz8 | 1795476073143-foihna | 1795476074809-1wierf | 1795476076759-sq4yws |
| Z1_E | 19.6,17.9 | 1795476086974-drgahl | 1795476088843-wkw7dy | 1795476090395-esqtlz | 1795476091790-6068os | 1795476093640-5yfjma | 1795476095492-zhoo2y |
| Z1_F (front door) | 0.1,12.0 | 1795476118824-llhaqr | 1795476120540-89pw6f | 1795476122327-5833rf | 1795476123807-gdielk | 1795476125455-88n998 | 1795476127174-7v6gmm |
| Z1_MIR (mirror corner) | -18.5,13 | 1795476137605-vrf6a9 | 1795476139272-lnxfg2 | 1795476140941-bsdbnb | 1795476142891-g0sfaq | 1795476144605-sexoul | 1795476146606-vpop71 |
| Z1_W | -13.9,32 | 1795476160155-tyrscr | 1795476161722-9m6u23 | 1795476163723-tb3f4t | 1795476165289-9ptqvd | 1795476166839-71gyrc | 1795476168655-ngjsu4 |
| Z1G_B | -38.5,19.5 | 1795476182671-7n03da | 1795476184170-arurks | 1795476185719-em3s37 | 1795476187720-ao50qm | 1795476189652-vqk72p | 1795476191087-eu1t7p |
| Z1G_SG (wall-buy) | -51.3,13.2 | 1795476209186-fbklok | 1795476210770-a0vrk6 | 1795476212686-2a1t0o | 1795476214687-2t9vog | 1795476216603-df1geu | 1795476218237-ddgxyy |
| Z1G_C (roll-up) | -50.5,-0.4 | 1795476269133-evgm6o | 1795476270850-slzwrd | 1795476272618-5lds8q | 1795476274467-1r3kyw | 1795476276616-bwp0mb | 1795476277982-exr5jb |
| Z1G_D (Shutter) | -40.8,-4.2 | 1795476286266-pcyk2y | 1795476288049-ezuldg | 1795476289701-v3xpyh | 1795476291416-1vg2t3 | 1795476293448-k74iw1 | 1795476294898-4cw4cz |
| Z7_WEDGE | -56,-24.8 | 1795476307332-90lmpp | 1795476308982-2bpl8g | 1795476310933-ict0up | 1795476312598-f5grfm | 1795476314851-em149z | 1795476315979-kzdhy6 |
| Z7_C | -29.9,-39.2 | 1795476326863-0xrqq0 | 1795476328766-xol007 | 1795476330215-n9ywb0 | 1795476331764-w514fi | 1795476333849-7d3ebs | 1795476334835-92b149 |
| Z7_D | -2.2,-35.7 | 1795476344796-xpxj7s | 1795476346565-wnrq2g | 1795476348281-adgm90 | 1795476349998-up6l4n | 1795476352081-eai8rz | 1795476353548-yy4we5 |
| Z7_F (forecourt) | 7.3,-4.8 | 1795476390196-t4xltv | 1795476391962-tw6l48 | 1795476393946-sllgvf | 1795476395362-xcv5c4 | 1795476397461-7u7dd0 | 1795476398910-b5kgsg |
| Z7_E | 23.1,-17.1 | 1795476412061-1we9y6 | 1795476413629-rzg0xn | 1795476415277-8t6si8 | 1795476417027-gcdfu0 | 1795476418928-bbvuac | 1795476420376-gsu281 |
| Z7_R2 (road) | 9,-53.6 | 1795476430211-rczmov | 1795476431994-391cgp | 1795476433881-18exxw | 1795476435510-yhv05u | 1795476438173-i36hm3 | 1795476438847-av57xs |
| Z7_R3 (road, pre-power) | 57.3,-48.4 | 1795476450060-aaa89g | 1795476452127-2uubax | 1795476454126-mk0dy8 | 1795476455626-o6p4r5 | 1795476457779-jpx766 | 1795476459227-o9rshe |
| Z7_REND (east road end) | 72.1,-44 | 1795476470325-iyg43w | 1795476472293-4upm02 | 1795476474258-zek28o | 1795476475857-1ohlug | 1795476478079-xztzby | 1795476479257-0n11ie |
| Z2D_A (Door_Diner) | 41.6,-24.8 | 1795476504524-uv17b3 | 1795476506256-clyrjb | 1795476508122-y8dfiz | 1795476510023-xuhpb8 | 1795476511789-vctsgg | 1795476513691-jfnifg |
| Z2D_B (counter end) | 58,-24.5 | 1795476523506-aundms | 1795476525273-ufogr0 | 1795476527039-55t8ng | 1795476528606-r2na33 | 1795476530187-wxqwwx | 1795476532307-byyu0r |
| Z2D_PW (power, before) | 70.2,-13.5 | 1795476541755-l6w9pn | 1795476543572-a71glu | 1795476545756-fgk40y | 1795476547522-43df4e | 1795476549172-5c6wi7 | 1795476551110-64evf5 |
| Z2D_ST (storeroom, after) | 73.7,-12.7 | 1795476597322-p6825g | 1795476595555-hzvdfk | 1795476599222-3vrbiv | 1795476591924-1bri25 | 1795476600570-bfd25f | 1795476593824-tu3he4 |
| Z2D_MG (wall-buy) | 71.1,-22.3 | 1795476610969-tn61lo | 1795476612988-wb4hqg | 1795476614752-p7vobz | 1795476616420-y4613h | 1795476617986-zmhlh9 | 1795476619938-s015nf |
| Z4_L1 (laundry door, sill) | 84.1,-29.7 | 1795476645618-zwy7t1 | 1795476647418-x37gj7 | 1795476649350-w5o8pv | 1795476651052-w6qnrj | 1795476652886-wucxqd | 1795476654802-9xf375 |
| Z4_L2 (laundry) | 94.2,-25.4 | 1795476664902-l80c4b | 1795476666368-07v66p | 1795476668099-tp6kjm | 1795476669985-be773s | 1795476672035-f05p7h | 1795476674120-mpckxf |
| Z5_C1 | 96.5,-14.7 | 1795476685401-hdcevy | 1795476686917-ubxs5k | 1795476688681-3kldbq | 1795476690633-1m4f8s | 1795476692622-88p6to | 1795476693999-lpxyqt |
| Z5_SA (stair A foot) | 91,6.1 | 1795476763430-kpcgxh | 1795476765221-2gict1 | 1795476766914-ncg1gc | 1795476768764-9rns1q | 1795476770746-kswxir | 1795476772046-z45p30 |
| Z5_G1 (north gallery) | 99.1,-12.8 (y14.6) | 1795476797828-wv47hn | 1795476799362-cyg3st | 1795476800961-yfnjwh | 1795476803450-2yr6mo | 1795476805030-x7coqw | 1795476806378-f7n1yf |
| Z5_G3 (east gallery) | 136.8,-3.8 (y14.6) | 1795476829795-203r32 | 1795476831327-vimr7f | 1795476833061-51lqzu | 1795476835128-cpd43y | 1795476836695-10yvxm | 1795476838166-07v6za |
| Z5_SB (stair B foot) | 119.7,41.2 | 1795476848526-teenmg | 1795476850411-aywhwx | 1795476852296-eby6bm | 1795476853987-fr019e | 1795476855966-zf3jzo | 1795476857492-5ea4ua |
| Z5_SBE (behind stair B) | 136.2,40.4 | 1795476880458-wv9hmt | 1795476881957-pyf1j8 | 1795476883974-tdpa98 | 1795476886110-ea7894 | 1795476887423-g9pclg | 1795476888955-5qzuzb |
| Z5_C4 | 123.8,30.7 | 1795476898358-zu49za | 1795476900042-5uk4is | 1795476901874-1g7xvg | 1795476903857-8zo533 | 1795476905791-antn4r | 1795476907408-q29l0a |
| Z5_PK (perk / vending) | 127,-3.3 | 1795476917240-simlof | 1795476918823-kzat7l | 1795476920574-jvp33t | 1795476922626-k7rf98 | 1795476924424-tpm7a6 | 1795476925878-hswgfx |
| Z5_DECK (pool deck) | 90.6,18.6 | 1795476940040-nkvojg | 1795476941791-4syf9q | 1795476943523-kl0qv5 | 1795476945340-qy5xnh | 1795476947491-ijhggp | 1795476948555-gm48ei |
| Z6_A (screen lit) | 108.5,52.1 | 1795476971739-mt3k53 | 1795476973222-cr7lvy | 1795476974855-gdn1bs | 1795476976455-zz7piy | 1795476978393-e4fga0 | 1795476979436-cm4t23 |
| Z6_SE (corner) | 159.1,55.5 | 1795476997072-mqivct | 1795476998422-kei1zm | 1795476999854-cm2a6u | 1795477001441-yvpo3w | 1795477003557-w5dghg | 1795477004652-ahkgfy |
| Z6_E (NE) | 154.9,105 | 1795477015252-5nv5ee | 1795477016770-jop8wf | 1795477018507-nq0azu | 1795477020005-eganml | 1795477022119-swmc9i | 1795477023003-cecdy9 |
| Z6_H (hut) | 92.4,88.5 | 1795477044985-t217kf | 1795477046719-v4b16a | 1795477048235-ks9v4k | 1795477049918-1okcud | 1795477052109-xlmxls | 1795477053185-7d0fk6 |
| Z6_NW (corner) | 67.8,111.4 | 1795477061770-tu2w8r | 1795477063337-i0qdz4 | 1795477064919-bk70yo | 1795477066553-8bre5x | 1795477068555-du6uzk | 1795477069569-aevomw |
| Z6_G (gate pocket) | 70.7,64.1 | 1795477135816-7xhjmz | 1795477137516-uitazc | 1795477139268-xwggfb | 1795477140815-61up7v | 1795477142966-a51vik | 1795477144047-jehs32 |
| Z7_B1 (back lot) | 45.5,59.6 | 1795477152900-uw9jj0 | 1795477154449-ng5jf3 | 1795477156151-niqd67 | 1795477157767-kwmdyr | 1795477159984-5340r4 | 1795477160997-h1hwuu |
| Z7_B2 (Door_ShopBack) | 18.6,57.4 | 1795477227433-btgboo | 1795477228978-i9oryc | 1795477230678-lpvhsz | 1795477232830-g97rfh | 1795477234698-oo8r24 | 1795477235993-gu6ptv |
| Z7_B4 (NW corner) | -17,60.2 | 1795477253294-yv8uw7 | 1795477254677-eznkkl | 1795477256343-7p9ptj | 1795477258161-b3qj28 | 1795477260164-z433ut | 1795477261442-3nkwal |
| Z3_DRY (dryer arch) | 39.8,40 | 1795477321476-2lc6jr | 1795477323024-cy9zxx | 1795477324657-xkl5ai | 1795477326457-ap3xgd | 1795477328410-0kj3v7 | 1795477329941-gmmvsx |
| Z3_MIT (mitter) | 40,28.6 | 1795477337841-7zirnj | 1795477339690-yng9gx | 1795477341557-e1dgku | 1795477343123-7vuph4 | 1795477344774-otcnr7 | 1795477346157-lwr5bd |
| Z3_BR18 (south brush) | 40,20 | 1795477353856-sxhq5k | 1795477355556-xgcnyi | 1795477357123-scijop | 1795477358806-l7m97e | 1795477360590-8xgnpd | 1795477362024-b2xkhc |
| Z4_LANE (past Door_CarWash) | 40,4 | 1795477369973-03qmxn | 1795477371648-q2uuiv | 1795477373489-32e5qk | 1795477375156-bu8ldc | 1795477377008-q876l3 | 1795477378289-rwals1 |
| Z7_R3b (road, owl lit) | 27.2,-50.5 | 1795477389888-d163pv | 1795477391623-72z5uw | 1795477393540-r0pvs8 | 1795477395306-py808p | 1795477397175-ar0caa | 1795477398321-ggmtcl |

**Extra captures:**
- Z1G_stick_check `1795476242670-l1qrh7`: the fascia stub in the garage.
- Barricade views:
  - Z7_BAR1_in `1795477298648-b57u10`, Z7_BAR1_out `1795477300383-hoepux`, Z7_BAR1_outlow `1795477301995-egsjpl`
  - Z7_BAR2_in `1795477208316-7akgdf`, Z7_BAR2_out `1795477210341-bcglw1`, Z7_BAR2_outlow `1795477211864-vkw0u0`
- Z7_PINE_check `1795477473355-jccly0` and Z7_PINE_check2 `1795477475022-7j74qa`: the pine-card bases from the back lot.
- Z1_POSTER_side `1795477513850-rau6cf`: a poster edge-on.

Z1G_* rows are the garage, part of zone Z1.

## To fix (builder)
1. **[A3] Shop posters `Shop/Poster_s1..s5`:** move each 0.10 toward its wall.
   - s1/s2: z 8.62 → 8.52
   - s3: x -24.38 → -24.48
   - s4: x 24.38 → 24.48
   - s5: z 47.38 → 47.48
   - Or use a 0.005 wall offset in the poster placement.
2. **[A2] Shop front fascia `Static_Roofs_0_C7` and front ceiling slab `Static_Roofs_0_C5`:** trim the west end from x -26.20 to -25.9 so it stops inside the shop/garage wall. Today it shows as a beige stub in the garage at (-26.1, 12.2-15.1, 6.5-7.1).
3. **Minor:**
   - Mirror C2/C4: Reflectance about 0.3.
   - `Bins/WheelieBin_red_3` (128, 35) is climbable (not re-tested this run).
   - Raise `SpeakerPost` 0.3.
   - Car-wash pads and drains: lift to about 55,55,60.
   - Fill in the menu board.
   - VendGlass crack.
   - Lower the 17 floating `Forest/PineCard_*` bases (0.06-0.42).
   - Optional: slope the terrain to the barricade aprons' outer face.
