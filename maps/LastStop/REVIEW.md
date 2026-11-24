# Last Stop: play-test review (nineteenth map review, full method, after PR #219)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 37 six-view stops, images: 235)

| Zone | Verdict |
|---|---|
| Z1 Shop (store + garage) | **FAIL** (A2: the shop front fascia / front ceiling slab still pokes into the garage as a beige stub; the PR #219 trim to x -25.9 was not far enough) |
| Z2 Diner + storeroom (power) | PASS (minor only). I pulled the lever myself; fuse box, pendants and owl neon all light. |
| Z3 Car wash | PASS (minor only). I walked the whole tunnel through the brushes, both ways. |
| Z4 Laundry / Lane | PASS. The doorway sill still holds. |
| Z5 Motel + pool | PASS (minor only). Drums and the no-wedge blockers at stairs A/B still hold. |
| Z6 Drive-in | PASS (minor only). Fence slots still closed, screen lit after power. |
| Z7 Back lot / Street / outskirts | PASS (minor only). Barricade aprons still hold. |
| E1 wall-buys | PASS (SMG, Shotgun, MG each 0.015 off the wall, no overlaps) |

## How this run was done
- Studio was in Edit with TestLock "A"; kept "A" during the run.
- Play, then Client `Remotes.Party:FireServer("Solo","LastStop")`.
- Server loop every 0.3 s: `DevGod`, MaxHealth/Health 1e6, `workspace.Zombies` cleared, FireRateMult 0.001, Reserve/Mag 0, Points 1e6. `Open` on every Zone model. Sank 130 `Door_*`/`Debris_*`/`Shutter_*`/`Buy_*` parts by 60 studs, CanCollide/CanQuery off.
- Client: ScreenGuis off, RenderStep hid the rig and camera viewmodel/guis. InputBegan logged to a player attribute.
- Walking: `Humanoid:MoveTo`, 6 s timeout per waypoint. Every stop position was read back from the root.
- Captures: screen_capture with camera_position/look_at at eye height (root + 1.6; 14.6 on galleries; 4.9-5.0 in the raised car-wash tunnel). Six views per stop: S (-Z), W (-X), N (+Z), E (+X), D (35 deg down), U (30 deg up).
- Foreign input: MouseButton1/LeftAlt/Focus/W/D/S arrived several times (user in the same client). I waited for quiet (no movement, no input for 8-20 s) before the affected stops; all cameras were pinned by explicit position, so no capture was affected. My own E press at the lever is the only E that triggered anything.
- Teardown: server loop off, binds removed, stopped my own Play. In Edit: TestLock nil, camera Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## PR #219 fix verification
1. **Shop posters `Shop/Poster_s1..s5`: FIXED.**
   - Sheet `Poster_sN_C0` (0.01 thick) now at s1/s2 z 8.52, s3 x -24.48, s4 x 24.48, s5 z 47.48. Back face to wall face = **0.015** on all five (same as the wall-buys). Corner rays to `Structure.Colliders` agree.
   - The hidden backing `Poster_sN_C1` sits 0.045 inside the wall (invisible, fine).
   - Edge-on views show them flush: Z1_POSTER_s1_side `1795479482622-pii8m4`, Z1_POSTER_s3_side `1795479484323-7hlxph`.
2. **Shop roof slab + front fascia vs garage: NOT FIXED.**
   - `Static_Roofs_0_C7` (fascia, Plaster, y 12.5..15.1, z 6.5..7.1) and `Static_Roofs_0_C5` (ceiling slab, y 12.2..12.5, ends z 7.1) now start at x **-25.90** (was -26.20).
   - The garage east wall there is `Wall041` x **-25.5..-24.5** (z -12..7.5): its garage-side face is at x -25.5, not -26.0. So both parts still stick **0.40** into the garage.
   - In Play from inside the garage the beige block is plainly visible high on the dark east wall at the front corner, under the garage ceiling (C4 underside y 14.6): Z1G_stub_check_close `1795479442543-6pt5er`, Z1G_stub_check_far `1795479444041-ffyxs5`, Z1G_B_U `1795478285189-sxw9pd`, Z1G_stub_close `1795478306402-cheqmx`.
   - From outside the fascia still meets the shop's west corner with no gap (it butts against the garage's exterior wall): Z1_FASCIA_out_corner `1795479431439-7j6b8r`, Z1_FASCIA_out_wide `1795479433122-q5p1aq`. Trimming to x -24.5 keeps that join.
3. **Earlier fixes still hold:**
   - Back-lot barricade aprons: rays at x -5..33, z 70.3-71.6 all hit `Static_Ground_0_C1/C0` at y 0.00; both `Barrier_s10_v001` at z 70.35 have bottom y -0.06 (seated). Low outside views show a dark plinth, no daylight: Z7_BAR1_outlow `1795479193521-n72t4j`, Z7_BAR2_outlow `1795479195239-1639pu`, Z7_BAR1_in `1795479191520-ybffca`.
   - Convex mirror: in the shop corner, plates seated in `Wall018`/`Wall000` (0.42/0.44 overlap, plates only), reads as a dome (Z1_POSTER_s3_side `1795479484323-7hlxph`). Reflectance still 0 on all 8 parts (minor, carried).
   - Strip drums: `Drum_red_2_v001` (85.2,-8.6), `Drum_blue_1_v001` (85.2,3.6), `Drum_teal_3_v001` (121.5,44.5), `Drum_blue_1_v002` (133.8,44.5) in their blockers (Z5_SA_W `1795478639846-qxvj0n`, Z5_SA_D `1795478645590-d8t9lk`).
   - No wedge at stairs A/B: MoveTo (89.7,7.4) from the stair A side stops at the strip blocker (89.3,5.9). (85.2,-5) and (126/132,44.6) send the humanoid UP the treads (86.7,9.5,-4.8), (125.7,6.7,42.3), (131.4,10.6,42.3), never under.
   - Laundry doorway sill: metal plate across DoorFrame8 (80,-30), no asphalt showing (Z4_L1_D_sill `1795478599422-18s1km`).
   - Drive-in fence slots closed: the fence sweep finds no unbacked gap (see sweeps).

## Power-on checks (my own lever pull)
- `Power` false before. First E press with the camera not on the prompt did nothing; with the camera pinned on `Buyables.PowerSwitch` (78.8,4.4,-12) from 5.0 studs, E turned `Power` true.
- Fuse box after: indicator lamps lit amber/red, breakers visible, "POWER" arrow above (Z2D_ST_U_after `1795478545994-89w420`, Z2D_ST_E_after `1795478537062-5qa8z5`).
- Diner pendants lit red/amber (Z2D_MG_W `1795478574559-3vtxiu`, Z4_LANE_S `1795479128204-1ifisj`).
- Drive-in screen: pale grey-blue with black mountain silhouette, not glare-white (Z6_A_N `1795478873428-1jwoyx`, Z5_G1_N `1795478680102-selv2g`).
- Owl neon lit red with amber eyes/perch (Z7_R3b_E_owl `1795479283565-820v3z`, Z7_R3b_U_owl `1795479286896-ew9bqd`).

## Findings (A-E)

### Z1 Shop + garage: FAIL
- **[A2] (-25.7, 12.2-15.1, 6.5-7.1) Shop front fascia `Static_Roofs_0_C7` and front ceiling slab `Static_Roofs_0_C5` still poke 0.40 into the garage.**
  - Their west end is x -25.90; the garage-side face of the shared wall (`Wall041`, x -25.5..-24.5) is x -25.5.
  - Shows as a beige block high on the dark garage east wall at the front corner.
  - Fix in the map source: trim the west end of C7 and C5 to **x -24.5** (the garage wall's exterior face; -24.55 for a hair of overlap). Do not use -25.9/-26.0; the wall face is -25.5.
  - img: `1795479442543-6pt5er`, `1795479444041-ffyxs5`, `1795478285189-sxw9pd`
- Minor (new): `Poster_s3` (z 13.06..15.88 on the west wall) ends 0.12 from `DoorFrame8` casing (z 16.0, sticks out 0.25). It reads as jammed against the garage door jamb (`1795479484323-7hlxph`). Optional: move it to z ~13.8.
- Minor (carried): mirror Reflectance 0.
- Walked: store loop, SMG wall-buy, front door, mirror corner, Door_Garage, garage, shotgun wall-buy, Rollup and Shutter. No blocks.

### Z2 Diner + storeroom: PASS (minor only)
- Lever, fuse box, pendants verified. Clipboards 0.035 off the wall (flush).
- Minor (carried): menu board is a black panel with blank stripes (Z2D_MG_W `1795478574559-3vtxiu`).
- Route note: (71.1,-22.3) from (68.1,-15) stalls on the storeroom wall; via (64,-22.5) works.

### Z3 Car wash: PASS (minor only)
- **Walked the whole tunnel through the brushes**, no stall: back lot (29,45) -> (38.1,45) -> dryer arch (39.5,40.6) -> z 37.5 / 34.5 / 31.5 / mitter 28.6 / 26.5 / 24 / 22 / south brush 20 / 17 / 15 / spray 11.5 / 8 / 6 -> lane z 4.0, then back north the same way to z 45.
- Minor (carried): conveyor pads and floor drains are pure black rectangles that read as holes (Z3_DRY_D `1795479067606-87ctka`, Z3_BR_D `1795479102405-87u9ik`). Lift to ~55,55,60.
- Minor (new): the spray-arch nozzles are pure-black capsules on the tan posts; at eye level they read as holes too (Z3_DRY_W `1795479061955-yp2r7c`, Z3_DRY_E `1795479065521-wg34dy`). Same fix: dark grey, not 0,0,0.

### Z4 Laundry / Lane: PASS
- Sill holds; cracked glass, blood, spilled bottles, cart, locker unit, clear floor (Z4_L1_E `1795478597559-a01k0w`, Z5_C1_S `1795478615190-sqd0iw`).

### Z5 Motel + pool: PASS (minor only)
- Walked: stair A up, north gallery to x 136, east gallery z -12..39, down stair B, courtyard, perk/vending. Rails continuous, stairs clear.
- Minor (carried): VendGlass has no crack; unit windows are flat panels (Z5_PK_S `1795478833548-mni6oj`).
- Route notes: (125,15) from (122.8,30.9) stalls on the pool's north fence collider `Fence028` (z 26..26.6), by design; round via (130,24) -> (130,10) works.

### Z6 Drive-in: PASS (minor only)
- Screen lit, fences continuous, gate pocket OK.
- Minor (carried): `DriveIn/SpeakerPost` (114,105.4) base sunk 0.30; plain condiment table (Z6_H_S `1795478959759-u4g0pg`).
- Route notes: (155,105) from (143.5,91.8) stalls at (143.8,103.8) (parked car), reached via (155,105) direct from (150.7,105.3).

### Z7 Back lot / Street / outskirts: PASS (minor only)
- Outskirts: layered pine line, undergrowth, power poles, street lights, road barricade with cones, wrecks, moon, "MOTEL SAFE?" and "HELP US" graffiti (Z7_R3b_W `1795479279715-re42du`, Z7_R3b_N `1795479281697-7khev8`, Z7_B4_S `1795479171502-1d38ze`).
- Minor (carried, numbers updated): 30 of 303 `Forest/PineCard_*` have their lowest corner above the terrain under it (min gap 0.08-1.49). The two inside 20 studs of the play area: (31.6,84.5) 0.26-1.70 and (-25.7,84.3) 0.83-2.17. From the back lot at night the bases sit in the undergrowth strip and do not read as floating (Z7_PINE_check_w `1795479390562-bj4kxs`). Optional: drop each card by its min gap + 0.1.
- Route notes (none trap the player): pump island / canopy row at z -13..-18 (MoveTo south from the forecourt stalls at z -13; go round at x 26); teal sedan at (23.4,-29.7).

## Scripted sweeps (Server, read-only)
1. **Float / sink** (826 prop models, lowest visible corner vs rays to ground, colliders excluded):
   - Intended hits only: ceiling grid/troffers, pendants, wall flyers/posters/clipboards, lever, aisle signs, window frames (bottom 2.70), BoardedGlass, glass panes, tape strung between cones, pool ladder (drained pool).
   - Real props: `TrashCan_s1` x2 at +0.05 (limit), `Billboard_s1` +0.07 (outside), motel units -0.17/-0.18 (into pool deck), stairs -0.24, SpeakerPost -0.24 (minor). **No floating spill, barricade or floor item.**
   - PineCards: see Z7, minor.
2. **Off-wall** (sheet back face to `Structure.Colliders`):

   | Item | Gap |
   |---|---|
   | Poster_s1..s5 | 0.015 (fixed) |
   | Flyers_s2..s5 | flush (model -0.003) |
   | Clipboard_s1/s2 | 0.035 |
   | WallBuy_SMG / Shotgun / MG | 0.015 |

3. **Clip** (`GetPartsInPart`, 3083 visible prop parts vs Colliders, AABB depth > 0.3): identical set to last run, all intended (chain-link in fence colliders 0.35, barricades in window blockers 0.75, window frames in sockets 0.30, Rollup in wall ends, drums in strip blockers, Stair10 in landing collider, diving board/ladder at the pool fence, mirror plates, outer road-fence trees/bushes/pole outside the play area). The fascia stub is not in this list because the garage wall's visual mesh has no collider at that height; it is caught by the Play view above.
4. **Wall-buys:** SMG (8.5,5.2,47.46), Shotgun (-61.46,5.4,10), MG (79.46,5.4,-21): 0.015 off the wall, outlines clear of frames/props (Z2D_MG_E `1795478578095-qkezd4`).
5. **Rails / fences** (13 chain-link lines): all gaps > 0.6 are backed: x84 0.93/0.96 seams (Fence050/032/041/046), barricade slots 10.1 at x61 z90-100, x84 z29-39, z70 x-6..4 and x24..34, z120 x150.7..160 (Wall111-132). z46 x104..114 is the drive-in gate (`Debris_DriveIn` buyable). x61 z60..70 is the `Debris_DriveInGate` buyable passage.
6. **Window sockets:** all 11 frames bottom 2.70, centred on their `Window_*` sockets (dxz 0.13-1.00 = socket depth). The 8 outdoor sockets are barricade slots with no frame, by design.
7. **Escape flood fill** (collision group "Players", from (3,-12), 2-stud grid, 0.9 spherecast at y 2.6, bounds x -90..190 / z -90..140): **5063 cells, reach x -59..163 / z -66..118, 0 outside.**

## BLOCKED routes
- **None that trap the player.** Stalls, all resolved by walking round: storeroom wall (68.3,-15), pump island/canopy row (z -13), teal sedan (23.4,-29.7), pool north fence (123.5,27.6), drive-in car (143.8,103.8), stair B foot (122.4,41.5, humanoid on lower treads).

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35 deg down/30 deg up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | -0.3,32.2 | 1795478153545-d0cthv | 1795478154695-rztaot | 1795478156234-z0ud89 | 1795478157715-23ykcd | 1795478158961-jfzphy | 1795478160746-a3nq9a |
| Z1_SMG | 6,39.5 | 1795478173263-vqfqwn | 1795478174911-6zfdk6 | 1795478176694-hukeqk | 1795478178109-ond8sc | 1795478179675-pspuar | 1795478181509-0szcsw |
| Z1_E | 19.6,18.6 | 1795478192923-c9nchn | 1795478194710-uag64b | 1795478196194-7mta6s | 1795478197640-6lgsyf | 1795478199456-c13qv8 | 1795478201242-y56yqo |
| Z1_F (front door) | 0.7,12.1 | 1795478212423-s72ovv | 1795478214191-c3m8we | 1795478215694-6e8l0t | 1795478217176-scqfb5 | 1795478218988-bmynr2 | 1795478220590-oqylbs |
| Z1_MIR (mirror corner) | -17.7,13 | 1795478232390-78sk2i | 1795478233855-ffeylv | 1795478235557-4mttl1 | 1795478237357-y58wo9 | 1795478238970-mg0msg | 1795478240922-4t1mwg |
| Z1_W | -13.9,31.3 | 1795478254490-d2eyml | 1795478256070-rnj5pv | 1795478257906-ir7ys2 | 1795478259563-0k64h6 | 1795478261106-83hlgl | 1795478263137-a0ixue |
| Z1G_B | -37.8,19.5 | 1795478276027-ucj1v5 | 1795478277536-wimx8t | 1795478279202-5n9y9e | 1795478281403-d1wzdn | 1795478283539-w85nmv | 1795478285189-sxw9pd |
| Z1G_SG (wall-buy) | -50.6,13.5 | 1795478322074-3ll9mn | 1795478323900-kcm77t | 1795478325650-b0wk39 | 1795478327802-pon0ou | 1795478329818-51k2v8 | 1795478331350-bpt28g |
| Z1G_C (roll-up) | -46.4,-1.3 | 1795478341383-est7ec | 1795478343132-bvzd28 | 1795478345089-qfa059 | 1795478346917-utdnzq | 1795478348815-rtlddg | 1795478350416-boy81u |
| Z7_SF (outside shop/garage) | -18.8,-10.4 | 1795478365200-eg6gsq | 1795478366898-jwbk9g | 1795478368882-903zsy | 1795478371033-bprn6a | 1795478372921-nr6vn1 | 1795478374449-kjxptc |
| Z7_C | -30,-39 | 1795478418198-d2xwac | 1795478419999-ql9vxg | 1795478421714-bdhkae | 1795478423607-6yhrju | 1795478426016-bvig6o | 1795478426847-jmkdft |
| Z7_R2 (road) | 8.3,-53.3 | 1795478441080-75l3qs | 1795478442998-qzw1qc | 1795478444897-0kqjs7 | 1795478446698-uqoc2h | 1795478448882-7al67p | 1795478449961-bp19z1 |
| Z2D_A (diner) | 48.9,-24.5 | 1795478466363-gmu3f3 | 1795478468346-qe2zio | 1795478469863-sc9umy | 1795478471580-ld2yc8 | 1795478473211-uuls2y | 1795478475250-wp8dss |
| Z2D_PW (power, before) | 69.6,-13.8 | 1795478488030-qngxgs | 1795478489681-3lx5fh | 1795478491546-uh2vg0 | 1795478493398-9u8x9r | 1795478495162-opuphk | 1795478497178-cv2kha |
| Z2D_ST (storeroom, after) | 74,-12.2 | 1795478540728-6hzfnu | 1795478538944-l6xkki | 1795478542576-uy1v8w | 1795478537062-5qa8z5 | 1795478544276-2chvu8 | 1795478545994-89w420 |
| Z2D_MG (wall-buy) | 70.9,-22.3 | 1795478572543-nqa3n5 | 1795478574559-3vtxiu | 1795478576208-grk6u0 | 1795478578095-qkezd4 | 1795478579574-eq0ts4 | 1795478581630-gzejcm |
| Z4_L1 (laundry door, sill) | 83.5,-29.6 | 1795478592074-iqnla7 | 1795478593690-pl7gef | 1795478595641-1koh94 | 1795478597559-a01k0w | 1795478599422-18s1km | 1795478601524-3jwu4z |
| Z5_C1 | 96.4,-15.7 | 1795478615190-sqd0iw | 1795478617006-yy4jmt | 1795478618804-fc750z | 1795478620773-rr2z6f | 1795478623026-7z05q1 | 1795478624507-7a6mf8 |
| Z5_SA (stair A foot) | 91.8,3.8 | 1795478637905-xrgsci | 1795478639846-qxvj0n | 1795478641672-yvyaxg | 1795478643571-tt3goy | 1795478645590-d8t9lk | 1795478647221-kbrzf5 |
| Z5_G1 (north gallery) | 98.8,-12.8 (y14.6) | 1795478676671-tqsth5 | 1795478678386-cfb76g | 1795478680102-selv2g | 1795478682137-m994x3 | 1795478684023-yhd1fy | 1795478685569-vn4tvq |
| Z5_G3 (east gallery) | 136.8,-3.9 (y14.6) | 1795478698287-r940am | 1795478699619-77l7e7 | 1795478701768-gi74wu | 1795478703754-oc29op | 1795478705454-f4reod | 1795478707019-qfrfx8 |
| Z5_SB (stair B foot) | 120.6,41.3 | 1795478721985-drnm5d | 1795478723884-r5cood | 1795478725670-wg00ol | 1795478727386-v96c50 | 1795478729356-nofq95 | 1795478730785-0nu997 |
| Z5_C4 (pool north) | 123.5,27.6 | 1795478798016-xpui05 | 1795478799749-na02av | 1795478801530-deawso | 1795478803649-4rnius | 1795478805548-gtpopk | 1795478807065-d7hyzq |
| Z5_PK (perk / vending) | 127.2,-2.7 | 1795478833548-mni6oj | 1795478835215-2p8uuk | 1795478837097-0p10ah | 1795478839164-dbx8jj | 1795478841114-t35vvn | 1795478842632-55brz7 |
| Z6_A (screen lit) | 108.6,51.2 | 1795478869962-1s5kjs | 1795478871711-y0x5fq | 1795478873428-1jwoyx | 1795478875281-2u6nvq | 1795478877433-ct5vvn | 1795478878679-so11xf |
| Z6_E (NE) | 155.1,105 | 1795478935327-7sbgw8 | 1795478937059-f4kblv | 1795478938979-jav1o9 | 1795478940778-co33bx | 1795478943046-qhz1fk | 1795478944158-5y69mi |
| Z6_H (hut) | 92.4,93.9 | 1795478959759-u4g0pg | 1795478961477-ytghrx | 1795478963310-wgjnz3 | 1795478965025-tjpmev | 1795478967244-kzlngv | 1795478968341-zez4b3 |
| Z6_NW (corner) | 68.9,111.2 | 1795478980507-110pfs | 1795478982210-3q59iw | 1795478984025-w27prd | 1795478985875-t4ezvj | 1795478988145-jm5d7f | 1795478989356-8frp17 |
| Z6_G (gate pocket) | 70.7,64.1 | 1795479016909-g8ms2j | 1795479018641-erqavr | 1795479020590-zev4k3 | 1795479022290-w4l9t0 | 1795479024511-9vaa0b | 1795479025456-buel58 |
| Z7_B1 (back lot) | 45.7,59.6 | 1795479038341-dkjclj | 1795479040107-9nim26 | 1795479041642-duzecb | 1795479043379-t5cs7e | 1795479045896-dq1v5o | 1795479046756-lw3vqa |
| Z3_DRY (dryer arch) | 39.5,40.6 | 1795479060040-mjzlyo | 1795479061955-yp2r7c | 1795479063572-n866k2 | 1795479065521-wg34dy | 1795479067606-87ctka | 1795479069021-b57e1y |
| Z3_MIT (mitter) | 40,29.4 | 1795479078223-spt448 | 1795479080172-y5se29 | 1795479082256-ahhmlf | 1795479083803-spd9uh | 1795479085905-pjg6uq | 1795479087338-p9i76s |
| Z3_BR (south brush) | 40,21.1 | 1795479095770-qpp1st | 1795479097503-pb4w1i | 1795479099070-w14uko | 1795479100652-xf5bbw | 1795479102405-87u9ik | 1795479103919-e0n97f |
| Z4_LANE (past Door_CarWash) | 40,4.7 | 1795479128204-1ifisj | 1795479129935-4s8jus | 1795479131786-zqwwaz | 1795479133686-30dmhr | 1795479135470-wnc955 | 1795479140352-0lhjxn |
| Z7_B2 (Door_ShopBack) | 18.6,57.4 | 1795479151487-24twth | 1795479152869-sen4k6 | 1795479154688-q4ijlb | 1795479156536-648orm | 1795479158321-vnqv8u | 1795479159918-9khd3a |
| Z7_B4 (NW corner) | -16.4,59.8 | 1795479171502-1d38ze | 1795479172821-562h98 | 1795479174601-nop03u | 1795479176484-rcb9i3 | 1795479178255-a30yz8 | 1795479179736-nzi0bh |
| Z7_R3b (road, owl lit) | 27.2,-50.4 | 1795479277633-ore0vo | 1795479279715-re42du | 1795479281697-7khev8 | 1795479283565-820v3z | 1795479285602-r2rtx8 | 1795479286896-ew9bqd |

Z1G_* rows are the garage (zone Z1). Z7_B2_N looks at barricade 2, Z7_B4_E at barricade 1.

**Extra captures:**
- Fascia stub in the garage: Z1G_stub_close `1795478306402-cheqmx`, Z1G_stub_check_close `1795479442543-6pt5er`, Z1G_stub_check_far `1795479444041-ffyxs5`.
- Fascia from outside: Z1_FASCIA_out_corner `1795479431439-7j6b8r`, Z1_FASCIA_out_wide `1795479433122-q5p1aq`.
- Posters edge-on: `1795479482622-pii8m4`, `1795479484323-7hlxph`.
- Barricades: Z7_BAR1_in `1795479191520-ybffca`, Z7_BAR1_outlow `1795479193521-n72t4j`, Z7_BAR2_outlow `1795479195239-1639pu`.
- Pine-card bases: `1795479390562-bj4kxs`, `1795479392328-f0baf3`.
- Car wash looking back north from the spray arch: `1795479126319-yj5ifb`.

Walked through without a six-view stop this run (looked at in passing): forecourt (7.3,-5), diner counter end (58,-24.5), laundry centre (94,-25), pool deck west (91.8,3.8 covered by Z5_SA), drive-in SE corner (145,92), east road end.

## To fix (builder)
1. **[A2] `Static_Roofs_0_C7` (shop front fascia) and `Static_Roofs_0_C5` (front ceiling slab):** trim the west end from x -25.90 to **x -24.5** (garage wall `Wall041` spans x -25.5..-24.5; its garage-side face is -25.5, so -25.9 still shows 0.4 of beige stub inside the garage at (-25.7, 12.2-15.1, 6.5-7.1)). The outside join with the garage wall stays closed.
2. **Minor:**
   - Car-wash pads, drains and spray nozzles: pure black reads as holes; use ~55,55,60.
   - Poster_s3: move ~0.7 away from the garage door casing (z centre 14.47 -> ~13.8).
   - Mirror C2/C4: Reflectance ~0.3.
   - Raise `SpeakerPost` 0.3.
   - Fill in the diner menu board; VendGlass crack.
   - Lower the 30 floating `Forest/PineCard_*` (min gaps 0.08-1.49), first (31.6,84.5) and (-25.7,84.3).
