# Last Stop: play-test review (round 5 / third map review, place v161)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 27, images: 50)

## How this run was done
- **Setup:** started Play, sent Party "Solo" "LastStop" and Admin "god", and waited for GameState Playing.
- **Zones:** on the server, set every Zone Open. Sank every Door_/Debris_/Shutter_ blocker and Buy_* part (CanCollide/CanQuery off, Transparency 1, moved down 60).
- **Clean captures:** zombies were destroyed every Heartbeat. FireRateMult was 0.001 and Reserve 0. GUIs, arms and the watch face were hidden.
- **Walking:** Humanoid:MoveTo between waypoints, 6-8 s per waypoint, with no teleports. The camera was pinned at eye height (root + 1.6) with a BindToRenderStep. Edit-mode captures were not used.
- **Power:** set on the server with `workspace:SetAttribute("Power", true)` in the diner storeroom.
- **Cleanup:** TestLock was nil at the start. I set it to "R" and cleared it back to nil after stopping my own Play.

**Scripted sweeps (server, read-only):**
- float/sink raycasts under every loose prop and every spill/shard/bag part
- wall gap along the thin axis of posters, flyers, clipboards, graffiti and wall-buys
- decal vs frames/windows/lights overlap
- decal vs wall colliders (wrapping a corner)
- GetPartsInPart prop-vs-prop and prop-vs-wall/roof
- chain-link post pairs closer than 1.5
- window plank extents vs WinFrame
- billboard print orientation

**Deviations:**
- Not every stop got all 6 directions. The shop centre got all 6; the other stops got 1-4 targeted views.
- E2/E3 (viewmodel, sounds) were not tested.
- Power was set by attribute, not with the real prompt, so the lever animation is not verified (see Z4).
- I did not re-run the rail-gap sweep. The galleries were walked and looked at instead.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. File names are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_N | shop centre (-0.2,26.8) N | 1795411335893-uq736p |
| Z1_S1_E | shop centre E | 1795411360406-tuonyu |
| Z1_S1_S | shop centre S (front wall, windows) | 1795411368856-5ujzoy |
| Z1_S1_W | shop centre W (ceiling hole, mirror) | 1795411375207-crjq1m |
| Z1_S1_D | shop centre down 35 (blood pool, spill) | 1795411383407-0tvk39 |
| Z1_S1_U | shop centre up 30 | 1795411391890-rkg792 |
| Z1_S2_N | (8.1,42.9) Hornet board | 1795411403822-r40tku |
| Z1_S2_Wgond | (8.1,42.9) fallen gondola vs cooler door | 1795411408906-k1l96a |
| Z1_S4_E_gond | (-9.2,40) fallen gondola from the west | 1795411434423-7qm5ou |
| Z1_S5_frontHelp | (-18.3,-2.2) shop SW front, HELP + Window_1_1 | 1795412272969-9ro4ir |
| Z2_S1_N | garage (-43.8,3.7) N | 1795411597297-lmmgeg |
| Z2_S1_W | garage W (Breacher, NO FUEL NO HELP, stain) | 1795411607129-otqzak |
| Z2_S2_N_chests | (-47,19.8) tool chests, down 20 | 1795411618129-dkzssy |
| Z3_S1_S | forecourt (0,-11.4) S pumps | 1795411513234-jxjarq |
| Z3_islandErr | (14.8,-13.5) waypoint into pump island (not a finding) | 1795411528716-mujuxk |
| Z3_S2_carteal | (21,-42.6) teal car / shop side | 1795411543766-37bwq4 |
| D_south_treeline | (10.4,-59.3) road, S tree line | 1795411553264-1co7k9 |
| Z3_S3_roadW | (10.4,-59.3) road W | 1795411573530-fopn5a |
| Z3_S3_roadE | (10.4,-59.3) road E | 1795411579680-fyufst |
| Z3_S4_roadE | (73.3,-49.9) E barrier close | 1795412101694-p6o5fj |
| Z3_S5_carPole | (42.7,-49.9) teal car vs street light | 1795412201373-0ma120 |
| Z4_S1_W | diner (62.1,-25) W | 1795411991298-b607bt |
| Z4_S1_E | diner E, Grinder, storeroom | 1795411997829-337z00 |
| Z4_S3_powerOff | storeroom (72.8,-11.5) fuse box, power off | 1795412008564-mnlayx |
| Z4_S3_powerOn | same, Power=true | 1795412017748-i16iyf |
| Z4_S2_S_lit | diner (56.3,-18.5) S, lit | 1795412028630-phv24t |
| Z5_B1_N | back lot (17,56.6) N | 1795411448519-o709kr |
| Z5_B1_E | back lot E (burnt sedan, wash opening) | 1795411456719-kgyjdg |
| Z5_B1_W | back lot W (dumpsters, HELP US) | 1795411464118-h61g03 |
| Z5_wallErr | (39.6,51.5) wash back wall (waypoint error) | 1795411484850-kd0hq5 |
| Z5_S1_N | car wash (40,12.3) N, brushes | 1795411639929-x3fckm |
| Z5_S2_mitterN | (40,24.3) camera inside the mitter strips | 1795411648459-zaytd1 |
| Z5_S3_brushN | (40,27.9) N, dryer arch | 1795411656828-q7ryqm |
| Z5_S4_S_back | (40,42.3) S, lane back to entry | 1795411665378-dfbf8z |
| Z5_S5_E_exit | (45.5,41.5) wash E wall (waypoint error) | 1795411685357-4nbe20 |
| Z6_C1_S | courtyard (109,42.9) S | 1795411775690-mlluut |
| Z6_C3_blood | (107.9,0,4.1) INSIDE the empty pool, Blood_deckDrag | 1795411789290-vyqknm |
| Z6_G1_E | (95.2,6.8) pool edge E | 1795411851070-qbz2po |
| Z6_C2_stairTop | stair A (88.6,10.9,-6.3) N | 1795411876652-wetget |
| Z6_G2_E | N gallery (114.3,13,-12.5) E | 1795411903818-qunpye |
| Z6_G3_S | E deck (137.2,13,27.6) S, screen (power off) | 1795411915901-l0roq2 |
| Z6_C4_stairB | stair B foot (119.9,41) E | 1795411935867-ekpwjk |
| Z6_C4_stairB_footW | stair B foot W | 1795411943683-az9a4d |
| Z6_L1_E | laundromat (95,-24.9) E wall | 1795411964714-xeo914 |
| Z6_L1_SW | laundromat SW, diner door, tally | 1795411974481-4l0gpi |
| Z6_L1_D | laundromat down (pool, spill) | 1795411980631-w5rp05 |
| Z7_S1_N | gate (63.4,64.9) N, hut | 1795411723094-1cdabk |
| Z7_S2_E_lane | (107.5,77.9) E along the lane | 1795411738974-71kir7 |
| Z7_S3_SW | (120,107.8) SW, speaker post, yellow pickup | 1795411755541-jt6qlq |
| Z7_S4_screen_powerOn | (100.2,77.7) screen after Power=true | 1795412051911-1afr2j |

## Re-checked from round 4: fixed
- **Car wash:** the brush arch no longer soft-locks. The lane walks clean at x 40 through z 12, 18, 25, 31.5, 37.5 and 43, with root y 3.5 throughout (Z5_S3_brushN, Z5_S4_S_back).
- **Drive-in cars:**
  - The cars are in two rows (z 60 and 95) with a wide lane.
  - These routes all walk clean: (84,64) -> (94,76) -> (108,78) -> (120,78) -> (120,108) -> (138,108) -> (140,78) -> (108,74) -> (108,62) -> (109,47).
  - The wheel stops no longer sit under car bodies.
- **Drive-in gate:** the gate at (57,65) -> (64,65) walks clean, and the trash can is off the hut. SNACK BAR is self-lit (Z7_S1_N).
- **Blood colour:** blood is red, not black, everywhere: shop, diner, back lot, laundromat, courtyard and road.
- **Oil stains:** these are soft brown decals now (Z2_S1_W).
- **Shop:**
  - Poster_s3 (sun) and Poster_s4 (mountain) have art and sit 0.03 off the wall.
  - The front windows' planks are lighter and read as wood (Z1_S1_S, Z1_S1_E).
  - The Hornet board has a clear approach from the centre (Z1_S2_N).
- **Garage:** the west windows show planks, and ToolChest2_s2 no longer clips the wall (sweep).
- **Burnt cars:** these read as charred brown/rust (Z5_B1_E, Z7_S2_E_lane, Z3_S3_roadW).
- **Barriers:** no barrier foot floats or sinks (sweep).
- **Chain-link:** no doubled chain-link posts, across 190 posts (sweep).
- **Forecourt pocket:** the pump-island/teal-car pocket is gone. (24,-11) -> (23,-30) -> (21,-44) walks clean.
- **Shop graffiti:** Graffiti_noway is on the shop front.
- **Diner storeroom:**
  - Flyers_s3 has a gap of 0.07 and is visible.
  - Graffiti_days is clear of the side wall (collider sweep: 0 points inside).
  - The PowerBox AABB no longer overlaps the shelving or the spools.
- **Motel:** WheelieBin_teal_2 is off stair B, and the courtyard chain-link has no doubled post.
- **Bags:** Bags_s2/Bags_s3 are no longer sunk (sweep).

## Findings

### Z1 Shop: FAIL
- [A2] (-3.2,1.0,38.4): `FallenGondola_s11` still clips other props at both ends.
  - North end: it runs into `CoolerBank4_s4` at (-6.2,3.8,44.1), against the open cooler door.
  - South end: it runs into the end of `Gondola2D_s2` at (-3.3,1.0,38.6) (GetPartsInPart).
  - Fix: rotate it about 10 degrees and shift it 1.5 south-east so it lies between the two units without touching either. img Z1_S2_Wgond, Z1_S4_E_gond
- [B3/A2] Same gondola: its collision hulls are low enough that the walker stepped up onto it. Walking from (-3,41) to (4,41), root y rose to 4.1. Fix: one box collider at the real lying height, or CanCollide off on the shelf lips so you walk around it, not over it. (walk log)
- [C1] `Blood_shopPool` (5,0.07,35.5) and every other `*Pool` decal (`Blood_forePool`, `Blood_dinPool`, `Blood_lauPool`, `Blood_drivePool`) is a flat, hard-edged red polygon with a darker **rectangle** in the middle. It reads as red plastic sheet, not a pool. Fix: a soft-alpha pool texture with an irregular dark centre and spatter at the edge. img Z1_S1_D, Z3_S1_S, Z4_S2_S_lit, Z6_L1_D
- [D2] (about -5,9.5,33): a missing ceiling tile next to the hanging troffer shows a **pure black void**. Fix: put a dim plenum (pipes or ductwork, dark grey) above the hole. img Z1_S1_W, Z1_S1_U
- [A5] `Window_1_1` (-16,9) and `Window_1_2` (16,9): the 6.8-long planks stick out 0.13-0.26 past the 6.6 frame. The top plank pokes above the frame on the right. Fix: planks at 6.4, or clamp the tilt so the corners stay inside the frame. img Z1_S5_frontHelp (sweep)
- [D2] minor: the three counter-front recesses of `Checkout_s5` are flat black panels. img Z1_S1_E

### Z2 Garage: FAIL
- [D2] (-47.5,3.3,27.4): the raised lid of `ToolChest2_s2` is still a **flat pure-black slab**. This is unchanged from round 4. Fix: a dark blue-grey lid interior, plus a tray or a couple of tools. img Z2_S2_N_chests, Z2_S1_N
- [A3] (-61.5,9.5,22): `Graffiti_garTally` ("NO FUEL NO HELP", 7x3) overlaps the frame of `Window_2_2` (-62,6,20). "HELP" runs onto the top-left of the frame. Fix: move it to z about 26.5, or raise it to y 11. img Z2_S1_W, Z2_S1_N (sweep)
- [A5] `Window_2_2` planks stick out 0.33 past the frame, and `Window_2_1` 0.26. Fix: as in Z1. (sweep)

### Z3 Forecourt + road: FAIL
- [D1/D2] South tree line (x -20..60, z -62..-80): this is unchanged at eye level, and it is not purely fog.
  - The front 3D pines (`Trees/Pine_s3` at about (10,-71)) render **pure black**.
  - The verge (`Static_Ground_0_C1`, grey 0.22) is a black band across the lower third of the view.
  - A flat lit green grass band shows between the trunks.
  - I can't see the undergrowth.
  - Fix: lighter or tinted pine material, a lighter verge colour, and bushes in front of the first trunk row. The remaining depth-fog part is fog pending (Lane B). img D_south_treeline, Z3_S3_roadW
- [A2] (34,-44.5): `Car_sedan_teal_14_w1` (moved east) now **clips the StreetLight pole base** at x 34. Its front bumper sits on and through the pole foot, and the bumper is undamaged. Fix: move it 2 studs back (north-west). Alternatively, sell it as a crash: crumpled bumper and a tilted pole. img Z3_S5_carPole (GetPartsInPart)
- [C1/C5] (22,0,-55): `Blood_roadDrag` reads as a red **fork or spoon**: a smooth oval with 4 thin straight tines. `Blood_deckDrag` (112,-2) has the same texture. Fix: an irregular smeared drag texture, wider and broken, not parallel lines. img Z3_S3_roadE, Z6_C3_blood, Z6_G1_E
- [C1] All three billboards use the same print texture (114267176498698). Fix: give each billboard its own art. (sweep)
- [A2] (150,11.7,-50.3): the StreetLight at x 150 goes **through the VacancySign** (150.7,13,-50.1). Fix: move the street light to x 140 or the sign 4 east. (sweep, outside the playable area but visible from the road)
- [D2] minor: the teal and yellow car windows are opaque black voids (no glass, black interior). img Z3_S2_carteal, Z7_S3_SW

### Z4 Diner: FAIL
- [A2] (71.4,1.1,-8.5): `Spool_s2` (moved off the power box) now **clips into `MopBucket`** (GetPartsInPart). Fix: move Spool_s2 1.5 east (it has 0.5 to Spool_s1, so shift both) or the mop bucket 1.5 south. img Z4_S3_powerOff (bottom right)
- [D2] (78.8,4.4,-12): the lower window of the fuse box is still a **flat black rectangle** after power-on. The top lamps and the white lamp light up. Fix: a dim back-plate colour, or a glowing meter in that window. img Z4_S3_powerOff, Z4_S3_powerOn
- [Verify] Setting `Power` by attribute lit the lamps but the red lever stayed UP. If the lever animation only runs from the prompt, that's fine. If it should follow the Power attribute, the lever is wrong. Re-check with the real prompt. img Z4_S3_powerOn
- [C5] minor: the dining room is pristine. All booths stand, no glass is on the tables, nothing is knocked over, and the blood decals are the only damage. Fix: one overturned stool or chair, broken plates by the counter, a cracked pendant. img Z4_S2_S_lit, Z4_S1_W

### Z5 Car wash + back lot: FAIL
- [C1] The `WashArch_brush` rolls are still **stacks of faceted octagonal discs** in blue/white bands. They read as stacked primitive rings, not bristle rolls. The `WashArch_mitter` is still thick flat slab strips, and the camera ends up inside them when walking (non-colliding solid slabs). Fix: one cylinder per roll with a bristle/strip texture and alpha, and thin cloth-strip mitter planes. img Z5_S1_N, Z5_S2_mitterN, Z5_S4_S_back
- [D2] Back lot: still dark, with no lamp over the dumpsters.
  - The `Dumpster_blue` lid stands up as a **pure black slab**.
  - The trash bags (`Bags_s2`) read as black lumps.
  - Fix: a dim caged lamp on the shop back wall, a grey-blue lid underside, and lighter bag material. img Z5_B1_N, Z5_B1_W
- [C1] The chain-link is still a sparse diagonal **X lattice** (about 1.5-stud diamonds of thick bars), not wire mesh. Fix: a fine chain-link texture with alpha on one plane per panel. img Z5_B1_N, Z7_S1_N, Z6_C4_stairB
- [C5] minor: the burnt `Car_sedan_red_16_w2_lod` (30,60) has a pristine white bumper and white trims on a charred body. Fix: soot-grey trims. img Z5_B1_E
- [D2] minor: the car wash floor drains are pure black rectangles. img Z5_S1_N, Z5_S3_brushN

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [A3/A2] (105.4,6,-28): `Graffiti_hear` (moved to the laundromat east wall) sits **behind `DryerStack_s1`**. The dryer hides "THEY", so it reads "HEAR YOU". Fix: move it to z about -22 (the clear wall between the dryers and the window), at about y 6.5. img Z6_L1_E (sweep: overlaps DryerStack_s1_C5/C6)
- [A3] (84.6,6,-22): `Graffiti_tally` runs **behind `ChangeMachine`**, and the first marks are hidden. Fix: shift it 2.5 toward the door (+z) or shorten it. img Z6_L1_SW (sweep)
- [B3] The empty pool (x 96-124, z 4-22, floor -3 to -8) has no rail or lip on the courtyard side. Walking (97,30) -> (97,8) dropped the walker into the shallow end at y -1. It could only get out by the steps at (97-101, z 3-6). Walking (101,6) -> (101,0) is blocked by the 3-stud wall. Fix: a low pool fence or rope line with gaps at the steps, or more step-outs. A player walking backwards while shooting falls in. img Z6_C3_blood, Z6_G1_E
- [C5] see Z3: `Blood_deckDrag` reads as a red fork. img Z6_C3_blood, Z6_G1_E
- [A5] `Window_6_1` (90,-39) planks stick out 0.31 past the frame. (sweep)
- [C5] minor: the galleries and courtyard have no damage: no blood on the upper deck, every door is closed, and there's no debris. img Z6_G2_E, Z6_G3_S, Z6_C1_S
- [B3] minor: the AC units on the upper gallery narrow the walkway to about 3.5. img Z6_G2_E

### Z7 Drive-in: FAIL
- [C3] (72,8.4,76): the hut still has a **fully closed shutter and no menu board**. Only the lit SNACK BAR text was added. Fix: half-open hatch, menu board, a flicker. img Z7_S1_N
- [D2] (114,19.5,116): after Power=true the screen is only a dim grey-blue panel with a black hill silhouette, and the top band stays black. This is a weak power-on moment. Fix: brighter emissive projection (film frame or static), with a light beam from the hut. img Z7_S4_screen_powerOn, Z6_G3_S (power off)
- [D1] (110,14.4,149.5): `Billboard_s3` faces the lot but stands **behind the screen tower** (screen x 81-147, y 0-39; billboard y about 1-28). You can't see it from anywhere in the lot. Fix: move it to x about 160 / z 125 (east of the screen), or raise it above y 40. (sweep + Z7_S4_screen_powerOn)
- [C4] (63-74, 68-75): the gate mouth is cluttered: `Picnic_s1` (70,71.5) touches the hut wall (z 74.35), `TrashCan_s1` (63.4,72.5) is jammed between the table and the fence post, and `Blood_drivePool` sits under the bench. Fix: move the picnic table 2 studs south, away from the hut, and the trash can to the hut's west corner. img Z7_S1_N
- [C5] minor: the intact cars (yellow pickup, teal sedan, cream pickup) are pristine: no open doors, no smashed glass, no headlight. Fix: an open door and a broken windshield on one or two. img Z7_S3_SW, Z7_S2_E_lane
- [C4] minor: `SpeakerPost` (114,105.4) is 0.5 off the yellow pickup's nose, not beside a driver's window. It's also sunk 0.3 (fine for a post). img Z7_S3_SW

### E Weapons + feel
- E1: Hornet, Breacher and Grinder are flush (gap 0.02), with no overlap with frames, windows, lights or props, and readable from the zone entry. PASS.
- E2/E3: not tested this run.

## BLOCKED routes
- No hard blocks or soft-locks on the main routes.
- Pool: falling into the empty pool from the north/west deck strands you until you find the SW steps at (97-101, z 3-6).
- Climbable: the fallen gondola in the shop (root y 4.1).
- Not findings (waypoint errors):
  - (14,-14) -> (20,-24), into the pump island and canopy column
  - (40,50), the car wash back wall
  - (50,42), the car wash east wall (the exit is the west opening at z 42-48)
  - (100,78) -> (108,62), the cream pickup's nose
- Slow but OK: stair A (88.5, z 5 to -9) and stair B (x 135 to 120) take more than 7 s per waypoint, but they are not blocked.
