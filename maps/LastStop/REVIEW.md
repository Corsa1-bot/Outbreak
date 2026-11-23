# Last Stop: play-test review (round 4, place v158)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 30, images: 55)

Method: I started Play, sent Party "Solo" "LastStop", and Admin god. I set every Zone to Open and sank every Door_/Debris_/Shutter_ blocker (CanCollide/CanQuery off, Transparency 1, moved down 60). Zombies were destroyed server-side every Heartbeat to keep the captures clean. FireRateMult was 0.001 and Reserve 0, and the GUIs, arms and wristwatch were hidden. The character walked with Humanoid:MoveTo between waypoints (6 s per waypoint) and was teleported once, to get it off the car-wash brush arch where it was soft-locked. All captures came from a pinned BindToRenderStep camera at eye height (root + 1.6). Three shots were taken from raised cameras outside the playable area (marked "elev"). Power was switched on in Play with the real PowerSwitch prompt (key E), which set Power=true.

Scripted sweeps (server, read-only): float/sink raycasts under loose props; wall gap along the thin axis of every decal, flyer and poster; prop-vs-Colliders overlap; prop-vs-prop AABB overlap in each folder; rail run gaps; chain-link shared endpoints; car body colours.

Deviations: not every stop got all 6 directions. The shop centre got all 6; every other stop got 1 to 4 targeted views, aimed at the previous findings and the walk route. E2/E3 (viewmodel, sounds) were not tested. The dryer arch (z 37.5) was not reached because the brush arch at z 31 soft-locked the walker first. The drive-in screen was only seen before power-on. TestLock was nil at the start. I set it to "R" and cleared it back to nil afterwards.

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. File names are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_N | shop centre (-0.2,27.4) N | 1795408168019-xpog88 |
| Z1_S1_E | shop centre E | 1795408176967-e5e32w |
| Z1_S1_S | shop centre S (front wall) | 1795408195867-mbs4av |
| Z1_S1_W | shop centre W | 1795408203783-gaxdyy |
| Z1_S1_D | shop centre down 35 | 1795408212966-2rabyq |
| Z1_S1_U | shop centre up 30 | 1795408223748-cmo7kr |
| Z1_S2_D | (11,41) on the fallen gondola, looking S/down | 1795408234531-ktlptp |
| Z1_S2_N | Hornet board / back door | 1795408247481-1y5uaj |
| Z1_S3_frontWin | (-14,14) SW front window, Poster_s3 | 1795409217209-bvf7a1 |
| Z2_S1_W_up | garage (-41.5,4.3) W wall + ceiling | 1795408926452-oxirzs |
| Z2_lift | (-40.6,4.5) walker against the lift | 1795408948135-w6qj9y |
| Z2_S2_N_chests | (-45,20) chests, drums | 1795408969185-6m13x2 |
| Z2_S3_D_stain | (-47,10) Stain_s1 + blood splat | 1795408978251-dsaowp |
| Z3_S1_carD | (33.7,-26.7) headlight car | 1795408752844-0f7ky6 |
| Z3_S2_carPump | (24,-21) car vs pump island | 1795408770347-q9t7uf |
| Z3_pocket | walker wedged at (22.3,-27) | 1795408815458-73rwv8 |
| Z3_S3_roadW | (-53,-54) W barrier | 1795408834158-5zbod7 |
| Z3_S3_Wover_elev | elev (-62,12,-48) semi | 1795408840673-upgqy6 |
| Z3_sawhorse | (-44.9,-51) sawhorse row | 1795408893386-hseufc |
| Z3_S4_roadE | (75,-48) E barrier, close | 1795409159012-ayq4o6 |
| D_roadE_elev | elev (84,9,-50) E highway | 1795409164394-apvb34 |
| D_cruiser_E | elev (150,6,-50) cruiser, sign tower, billboard | 1795409174327-fs1mfi |
| D_south_treeline | (13.5,-61.8) at the tree line | 1795409193607-vbzg8o |
| D_south_treeline2 | (13.9,-51) road, S tree line + pickup | 1795409202193-fd8cjv |
| Z4_S1_W | diner (62.6,-25.2) W | 1795408664763-8brpz4 |
| Z4_S1_E | diner E, Grinder, storeroom door | 1795408672497-50m979 |
| Z4_miss | (72,-19.6) wall (waypoint error) | 1795408687695-imoslz |
| Z4_S3_powerOff | storeroom (71.3,-11.2) fuse box, power off | 1795408696914-kwhg2i |
| Z4_S3_powerOn | (74.2,-11.8) after the prompt, Power=true | 1795408717345-gmpro7 |
| Z4_S3_storeN | storeroom N pane, DAYS, flyer spot | 1795408723578-rneym3 |
| Z4_S2_S_lit | diner (55.6,-20.9) lit, booths/jukebox | 1795408737095-7afgwu |
| Z5_B1_N | back lot (17,51.8) N | 1795408274313-z8tbqp |
| Z5_B1_W | back lot W | 1795408289111-jfqd4t |
| Z5_B2_W | (35,57.9) standing on the black car, W | 1795408299228-ajsihn |
| Z5_B3_N_car | (38.7,51.6) N, black sedan | 1795408330543-31gwyn |
| Z5_inBrush | (40,23.2) camera inside the south brush | 1795409000998-zdx47e |
| Z5_S1_N | car wash (37.4,14.6) N | 1795409008217-un4u15 |
| Z5_S2_stuck | lifted onto the brush arch (43.6,11.1,30.1) | 1795409045030-np2gb7 |
| Z5_S3_stuckOnBrush | soft-locked at (36.1,11.1,32.8) | 1795409112862-ueo311 |
| Z6_C1_S | courtyard (109,42.3) S | 1795408527419-o83sdl |
| Z6_G1_S | east deck (137.3,13,28.8) S | 1795408554602-nfzpnl |
| Z6_G2_corner | NE corner (130,13,-13) | 1795408565352-fibw0k |
| Z6_G3_E | north gallery (89.4,13,-12.2) E | 1795408577101-8cf1an |
| Z6_C2_stairTop | stair A top, courtyard below | 1795408598984-465196 |
| Z6_C3_blood | (105.6,-3.6) Blood_deckDrag | 1795408620166-kukkpf |
| Z6_L1_E | laundromat (95,-26.8) E | 1795408633148-lcep8u |
| Z6_L1_SW | laundromat SW, diner door | 1795408638447-8orywr |
| Z7_S1_N | gate (63.5,67.9) N | 1795408357743-7m3ck0 |
| Z7_S2_N_hut | (72.2,63.1) hut N | 1795408382858-2ewar4 |
| Z7_S2_E | (72,63) E lot | 1795408389559-m0x31k |
| Z7_S2_S | (72,63) S fence (doubled post) | 1795408398142-r92kpo |
| Z7_S3_N | (105.2,70.4) N screen | 1795408430606-0v8gz6 |
| Z7_S3_E | (105,70) E | 1795408438040-dt2s1v |
| Z7_S4_W_stops | (122.5,69.6) blocked, WSW | 1795408464090-0sybz5 |
| Z7_S5_S | (140,107.8) S | 1795408502003-brkoxp |

## Re-checked from round 3 (fixed)
- Cooler crack overlays and the shop's boarded-pane cracks are see-through (Z1_S1_N, Z1_S1_S). So are the laundromat crack (Z6_L1_E) and the storeroom crack (Z4_S3_storeN).
- The ATM is gone. Poster_s5 now sits above the gondola (bottom 5.75). Flyers_s4 is clear of CigWall. Bags_s1 is no longer sunk.
- The aisle signs read SNACKS DRINKS and CANDY CHIPS (Z1_S1_W, Z1_S1_U).
- The garage has a ceiling with joists, plus "NO FUEL NO HELP" graffiti and a red blood splat. The two tool chests now differ, one blue and open, one red and closed (Z2_S1_W_up, Z2_S2_N_chests).
- The diner has a ceiling (Z4_S2_S_lit). Its floor debris is down to a box at the counter foot.
- The road barrier slit is closed (Z3_S3_roadW). The semi rests on the ground (bbox min y 0.00). The headlight car has an open door and no glass (Z3_S1_carD).
- Power-on works: the lever goes down, six indicator lamps light, and the caged lamp lights (Z4_S3_powerOn).
- The NE gallery corner joins: the Rail7/Rail0 gap is 0.07 (Z6_G2_corner). The ice vend is off the wall. The loungers are at or under 0.05 gap. The street lights at x 110/150 arm over the road (D_roadE_elev).
- Drive-in: the x 90 column is gone. The routes entrance (109,49) -> (107.5,62) -> (107.5,85) and gate -> (84,64) -> (94,72) -> (106,70) both walk clean. SNACK BAR is on the hut.
- The GAS panels are on the sign tower (D_cruiser_E).
- Wall-buys Hornet, Breacher and Grinder are flush, clear of frames and props, and readable (Z1_S2_N, Z2_S1_W_up, Z4_S1_E).

## Findings

### Z1 Shop: FAIL
- [C5/C1] (5,0.07,35.5): `Blood_shopPool` (texture 83404164961095) reads as a **black hole with a red rim**. The pool centre is near-black. Fix: re-export the pool texture with a mid/dark-red centre, not black. Color3 can't brighten it. img Z1_S1_N, Z1_S1_D, Z1_S2_D
- [C1/A3] (-24.6,6,14.5) and (24.6,6,27.5): `Poster_s3` and `Poster_s4` are **blank beige sheets**, and they're sunk 0.25 into the wall (only 0.05 proud). Fix: give them art, and pull them out so the back sits 0.02 off the wall. img Z1_S1_E, Z1_S1_W, Z1_S3_frontWin
- [B3] (3.3..13.3, 33.9..43.9): `FallenGondola_s11` lies across the direct line from the shop centre to the Hornet. The walker climbed onto it (root y 3.7 at (12,42)). The Hornet can only be reached cleanly from the east (x 15). Fix: rotate or shift it so there's a 7-wide approach to the Hornet board. img Z1_S2_D
- [D2] Front zombie windows `Window_1_1` (-16,9) and `Window_1_2` (16,9): the inner plank faces render near-black and read as black zigzags from the room. Fix: lighter wood colour, or light the inner face. img Z1_S1_S, Z1_S3_frontWin

### Z2 Garage: FAIL
- [C1] (-52,0,4): `Stain_s1` is still a hard-edged, faceted **near-black/dark-green polygon** that reads as a hole, not a brown oil stain. Fix: use a decal with soft alpha edges in dark brown. Check `Stain_s2` (-35.7,1.9) the same way. img Z2_S3_D_stain
- [A2] (-47.5,0,28.6): the lid of `ToolChest2_s2` goes 0.21 into the back wall (Wall033), and the lid underside is a flat black slab. Fix: move the chest 0.3 forward (-Z) and tint the lid inside. img Z2_S2_N_chests
- [D2] The west-wall window south of the Breacher is a flat black void. No planks or frame depth read from inside. Fix: same as the Z1 plank colour fix. img Z2_S1_W_up

### Z3 Forecourt + road: FAIL
- [D1/D2] South tree line (x -20..60, z -62..-80): the pines are still flat black cards. A lit flat grass band shows between the trunks, the verge strip is black, and there's no undergrowth, fern row or fog layer at eye height. Fix: add a bush/fern/dead-trunk row in front of the first pines, a dim fog layer, and break up the lit grass band. img D_south_treeline, D_south_treeline2
- [D2/C1] (-12,-60): `Car_pickup_red_13_w2_lod` is still a **black slab with white trim**. Every `*_w2` car (7 of 16) has no body colour (all parts 0.11-0.66 grey Rubber/Metal), so none reads as a burnt wreck. Fix: give the burnt variants char/rust texture or colour, and give the rest their named colour. img D_south_treeline2
- [A4] All eight `Barrier_s10*` feet are sunk 0.30 into the ground: road (-62.3,-56.6) and (80.3,-56.6), back lot (-1,70.3) and (29,70.3), plus (83.7,34), (60.7,95), (66.6,120.3) and (155.4,120.3). The back-lot pair also still float 0.24 at one corner. Fix: raise them 0.2 and level them to the terrain. (sweep)
- [A3] (-53,8,-12.6): `Graffiti_noway` stands 0.13-0.17 off the garage roller door. Fix: move it 0.12 toward the door. (sweep)
- [B3] (22.3,-27): the pump-island east end and `Car_sedan_teal_14_w1` (x 19.8..34.3, z -45..-26) make a pocket. The walker heading SW toward the road wedged there. Minor, because you can go round. Fix: shift the car 2 studs south-east. img Z3_pocket
- [C1] The roadside billboard east of the barrier (left of the cruiser) has a blank grey face. Fix: add billboard art. img D_cruiser_E

### Z4 Diner: FAIL
- [C5] (47,-21): `Blood_dinDrag` reads as a black claw shape on the checker floor. Fix: same as the Z1 texture fix (red, not black). img Z4_S1_W
- [A2/A3] (69.6,6.5,-6.6): `Graffiti_days` runs 0.7 into the side wall (Wall064), so the "S" is hidden and it reads "DAY". Fix: shift it 0.8 away from the corner or shrink it. img Z4_S1_E, Z4_S3_storeN
- [A3] (77.8,5.1,-6.4): `Flyers_s3` is **buried 0.28 in Wall061** (z -6.53..-6.22, wall face at -6.5) and can't be seen. Fix: move the centre to z about -6.68. img Z4_S3_storeN
- [A2] (77.9,-12.3): the `PowerBox` AABB overlaps `Shelving_s3` (1.1 x 2.1) and `Spool_s1` (2.4 x 3.0). The open door swings onto the spool. Fix: move the spool 1.5 east and the shelving 1 west. img Z4_S3_powerOn, Z4_S3_storeN
- [D2] (78.8,4.4,-12): the lower half of the fuse box interior is still flat black after power-on. Fix: dim back-plate colour or an inner glow. img Z4_S3_powerOn

### Z5 Car wash + back lot: FAIL
- [B3] **BLOCKED / soft-lock** at (40,5.9,31.4): `WashArch_brush` (C0-C7) is CanCollide with PreciseConvexDecomposition and spans the whole 12.8-wide lane. Walking north at x 43.6 lifted the player to y 11.1, onto the arch top under the roof. They were stuck at (36.1,11.1,32.8) with no way down, and I had to teleport them. Fix: set CanCollide=false on all brush parts, or keep only thin box-fidelity side posts collidable. Re-test the dryer arch at z 37.5 afterwards; it wasn't reached this run. img Z5_S2_stuck, Z5_S3_stuckOnBrush
- [B3/A2] (~40,23): the south brush doesn't collide and fills the lane, so the walker walked straight through it and the camera ended up inside it. Fix: put the brushes at the lane sides (x about 34/46) with a clear 7-wide centre. img Z5_inBrush
- [C1] The brushes are stacks of faceted box discs and the mitter is flat strips. They still read as primitive stacks, not foam or cloth rolls. Fix: cylindrical rolls with a strip or tuft texture. img Z5_S1_N
- [D2/C1/B3] (30,60): `Car_sedan_red_16_w2_lod` is still a black slab, and its C0 hull (top y 2.57) can be climbed. The walker stood on it at y 5.8 when walking along z 58. Fix: body colour, and box collision at the real body height. img Z5_B1_N, Z5_B3_N_car, Z5_B2_W
- [A1] `Bags_s2` (15.4,-0.16,62.7) is still sunk 0.16, and `Bags_s3` (-18.2,54.4) is sunk 0.15. Fix: raise both 0.12. (sweep)
- [D2] The back lot is still near-black apart from the shop door spill. Fix: a dim lamp over the dumpsters. img Z5_B1_N, Z5_B1_W
- [C1/B1] (60.2,50.0): **doubled chain-link posts** where `BackLot/Chainlink12` meets `DriveIn/Chainlink10` (0.8 apart), and the panels are still a sparse X lattice. Fix: use `_nl`/`_nr` on one panel, and a chain-link mesh texture. img Z7_S2_S, Z5_B1_N

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [C5] (112,0.16,-2): `Blood_deckDrag` (texture 104265954472801) reads as a **black blob with black claw streaks** in the dim courtyard. Fix: red texture, not black (same fix as Z1). img Z6_C2_stairTop, Z6_C3_blood
- [C5] The laundromat east wall (x 106) is still a large bare teal wall. Fix: notice board, hand-prints or a tag. img Z6_L1_E
- [B3] (112,1.8,36.1): `WheelieBin_teal_2` hasn't moved and still sits in the walk line off the stair B foot. Fix: move it 3 studs toward the wall. img Z6_C1_S
- [A3] (120,6.5,-15.4): `Graffiti_hear` stands 0.15-0.61 off the MotelUnit wall, and a wall lamp hides the "E" (it reads "TH Y HEAR YOU"). Fix: flush it to the wall and move it clear of the lamp. img Z6_C1_S
- [C1/B1] (84.0,-10.9): doubled chain-link posts where Courtyard `Chainlink10` meets `Chainlink3` (0.5 apart). (sweep)
- [A5] The laundromat south windows (exterior, road side): the planks overhang the frame on both sides. Fix: trim the planks to the frame. img D_roadE_elev

### Z7 Drive-in: FAIL
- [B3] **Car walls**: each column is still nose to tail. At x 110-117 the yellow pickup (z 69.6-88.4) meets the cream sedan (89.4-106.6). At x 122-130 the teal sedan (51.4-68.6) meets the blue wagon (70.2-87.8) with a 1.6 gap. At x 143-154 the red pickup meets the yellow sedan. The lanes between columns are 5.1 wide (x 117.4-122.5, with `SpeakerPost` at (120,94.5) in it), 2.6 (129.5-132.1) and 2.5 (141.4-143.9). The walker got stuck at (122.5,69.6) going east and at (119,93.3) going north. The only east-west crossing is the north aisle (z 107-113). Fix: take the middle-row car out of the x 122-130 column, move the speaker post out of the lane, and keep every lane 7 wide. img Z7_S4_W_stops, Z7_S5_S
- [B3] (64.5..71.5, 66.1..71.9): `Picnic_s1` narrows the back-lot gate (x 61, z 60-70) to about 6 studs. The walker was blocked at (63.5,67.9). Fix: move the table 4 studs east. img Z7_S1_N
- [A2] (64.5,74): `TrashCan_s1` goes 0.67 into the `Concession_s1` wall. Fix: move it 0.8 south. img Z7_S1_N, Z7_S2_N_hut
- [C3] (72,8.4,76): the hut now reads SNACK BAR, but the shutter is fully closed, the text is unlit, and there's no menu board. Fix: half-open hatch, a lit or flickering sign, and a menu board. img Z7_S2_N_hut
- [D2/C1] `Car_sedan_cream_16_w2_lod2` (114,98) and `Car_wagon_blue_10_w2_lod2` (126,79) are black slabs with no char or rust, so they don't read as burnt wrecks. Fix: as in Z3. img Z7_S2_E, Z7_S3_N
- [D2] The screen (114,19.5,116) is one huge flat black rectangle. It was only seen before power-on; check the ScreenGlow after power. img Z7_S3_N, Z6_C2_stairTop
- [A2] (sweep only) Each remaining wheel stop sits 0.8 under a car body (overhang 1.8 past the stop). Tyre contact wasn't confirmed by eye. Check the stops at (114,71.4), (126,71.4), (150,71.4), (114,90.4), (138,90.4) and (150,90.4).

### E Weapons + feel
- E1: Hornet, Breacher and Grinder are flush and clear of frames and props. PASS.
- E2/E3: not tested this run.

## BLOCKED routes
- Car wash lane, x 36-44 at z 31: the brush arch lifts the player onto its top and soft-locks them under the roof at (36.1,11.1,32.8).
- Drive-in east-west at z about 70, across the x 122-130 column (1.6 gap). Lane x 120 north at z 94.5 (speaker post).
- Drive-in back-lot gate (61, z 60-70): narrowed to about 6 by Picnic_s1.
- Minor: the pump-island/teal-car pocket at (22.3,-27); the back-lot car hull can be climbed; the fallen gondola gets climbed on the Hornet approach.
- Not findings (waypoint errors): (72,-12) from the south (the storeroom is entered from x 66); (-44,-40) (sawhorse row on the road); (40,-6) (diner wall); (39,51.6) to (40,46) (car wash back wall); (-36,10) (lift); (136,80) (inside the wagon column).
