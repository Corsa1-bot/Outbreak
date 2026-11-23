# Last Stop: play-test review (fifth map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 36, images: 82)

## How this run was done
- **Setup:** Play, Client `Remotes.Party:FireServer("Solo","LastStop")` -> GameState Playing. The first run went to GameOver (Downed) even after `Admin "god"`, so I set `DevGod` on the server and restarted with a fresh Solo. Then MaxHealth 1e6 + Health refill, zombies destroyed every 0.2 s, FireRateMult 0.001, Reserve 0, every ScreenGui off, viewmodel hidden (LocalTransparencyModifier) so the whole frame shows the map.
- **Zones:** server set every Zone `Open`. Every Door_/Debris_/Shutter_ part and Buy_* part was sunk 60 (CanCollide/CanQuery off, Transparency 1).
- **Walking:** `Humanoid:MoveTo` between waypoints (6-7 s timeout each, root Y min/max logged). Camera pinned at root + 1.6 by a BindToRenderStep. No teleports, no Edit-mode captures.
- **Power:** walked to (75.4,3,-12), 3.4 studs from PowerSwitch, facing +X, then `user_keyboard_input` keyPress E. **The real prompt worked:** Power false -> true. The PowerLever bbox centre went from y 5.28 to 3.70, below its pivot at 4.50, so it rotates down. The LEDs and diner pendants lit. PASS.
- **Cleanup:** TestLock nil -> "R" -> nil. I stopped my own Play.
- **Sweeps (server, read-only):**
  - float/sink raycasts under 302 props (5 rays each);
  - GetPartsInPart prop-vs-prop across every non-static folder (2137 parts);
  - wall-item gap along the thin axis (53 items: decals, posters, flyers, clipboards, signs, wall-buys);
  - plank corners vs WinFrame for 19 windows;
  - tape end anchors;
  - gallery rail continuity at stair B;
  - pine/bush/verge colours;
  - WallPack3 light.
- **Deviations:** not every stop has all 6 directions. Shop centre, shop NW aisle, garage, diner, storeroom, laundromat and back lot have 4-6; the rest have 1-3 targeted views. E2/E3 not tested (Lane B passed them). bb1/bb2 billboards are past the fog and were not seen.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_N | shop centre (0,27) N | 1795416488853-f5v23y |
| Z1_S1_E | shop centre E, checkout | 1795416493919-rfm8n6 |
| Z1_S1_S | shop centre S, front windows | 1795416496068-jsiaw3 |
| Z1_S1_W | shop centre W, gondola end + orange box | 1795416498035-fjnpfx |
| Z1_S1_D | shop centre down N, spill at gondola B | 1795416505453-2uqikz |
| Z1_S1_UW | shop centre up W, ceiling | 1795416507485-soeh6m |
| Z1_S2_E_aisle | (-17.4,38) E, open NW aisle | 1795416515253-4a9u3d |
| Z1_S2_W | (-17.4,38) W, Window_1_4 planks | 1795416521217-p4tsfi |
| Z1_S2_S | (-17.4,38) S, blank red endcap | 1795416523318-hjr2iy |
| Z1_S2_DN | (-17.4,38) down N, cooler glass + shards | 1795416525533-onkvkc |
| Z1_S3_W_back | (13,42) W, back wall | 1795416536300-dfnueb |
| Z1_S3_N_backdoor | (13,42) N, Hornet + back door | 1795416537518-r1fd08 |
| Z1_S4_W_garagedoor | (-19,22) W, garage door | 1795416548099-825cx1 |
| Z1_S5_DN_spill | (-3.3,25) down 55 N, spill + orange box | 1795417462396-kixq2q |
| Z2_S1_N | garage (-43,8.6) N, tyres + chests | 1795416555648-bjlv3j |
| Z2_S1_W | garage W, Breacher + planks | 1795416556765-n9ale4 |
| Z2_S1_S | garage S, shutter opening | 1795416558997-y05e5t |
| Z3_S1_S | (-30,-26) S, road barricade | 1795416574864-pv5vck |
| Z3_S1_W | (-30,-26) W, semi wreck back | 1795416575631-zrjxyc |
| Z3_S1_N | (-30,-26) N, garage + shop | 1795416576397-rf8ueo |
| Z3_S2_S | (-1,-4.5) S, pumps | 1795416587081-3hyg1x |
| Z3_S2_N_shopfront | (-1,-4.5) N down 20, base trim | 1795416588131-ld80qp |
| Z3_S2_E | (-1,-4.5) E, lane to diner | 1795416590831-3syvqe |
| Z3_pump_1/2/3 | (7.6,-23) stuck at a pump island (waypoint error) | 1795416612061-88wd1q / 1795416612863-xutwt8 / 1795416613647-k5xjyz |
| D_south_treeline | (10,-58) S tree line | 1795416622094-thgmow |
| Z3_S3_roadW | (10,-58) road W | 1795416630280-dtpzkn |
| Z3_S3_roadE | (10,-58) road E | 1795416633111-k8ce0t |
| D_south_verge_down | (10,-58) down 30 S, verge + bushes | 1795416635962-1yqx5u |
| Z3_S4_roadE | (58,-54) E, road end | 1795417230905-lwo5ro |
| Z3_S4_S | (58,-54) S tree line | 1795417231554-dw0pfe |
| Z3_S4_N | (58,-54) N, diner south windows + base trim | 1795417232438-sfp8f4 |
| Z3_S5_W_barricade | (-48.6,-51) W, road-west barricade | 1795417252888-qg4lc8 |
| Z3_S5_NW_westlot | (-48.6,-51) NW, west lot | 1795417253704-gr31bp |
| Z4_S0_probe | (40,-24) diner doorway N | 1795416717442-z8nh66 |
| Z4_S1_S | diner (55,-24) S, booths | 1795416728109-tl6r5r |
| Z4_S1_E | diner E, Grinder + jukebox | 1795416730024-amvk4j |
| Z4_S1_W | diner W, door | 1795416732392-9a9vvm |
| Z4_S2_E_powerOff | storeroom (75.4,-12) fuse box, before E | 1795416758008-zyy4n1 |
| Z4_S2_E_powerOn | same after E: lever down, LEDs | 1795416772424-bza0qc |
| Z4_S2_N | storeroom N, DAY 9 | 1795416774973-6ucqd1 |
| Z4_S2_W | storeroom W, lit diner counter | 1795416777325-6e3nuj |
| Z4_S3_N_win43 | (45,-12) N, Window_4_3 + chain-link behind | 1795417418182-l33vm3 |
| Z6_L1_E | laundromat (91,-27) E | 1795416788289-l2jjf4 |
| Z6_L1_W | laundromat W, tally above ChangeMachine | 1795416789105-if6zq5 |
| Z6_L1_S | laundromat S, Window_6_1/6_2 + washers | 1795416790206-y5ro9m |
| Z6_C1_N_pool | (100,-4) N, pool + sawhorses | 1795416807556-p4wzqc |
| Z6_C2_E_pool | (93,13) E, pool | 1795416820973-6i0rvo |
| Z6_C2_N | (93,13) N, Window_6_3 fence frame | 1795416822889-9xjymu |
| Z6_C2_W | (93,13) W, chain-link (accepted lattice) | 1795416825205-610p53 |
| Z6_C3_E_sawhorses | (88.5,10) E, pool steps + sawhorses + Lounger_s1 | 1795416888920-rlvlep |
| Z6_C3_W_win63 | (88.5,10) W, fence | 1795416889719-drxnuh |
| Z6_C4_S_westdeck | (91.7,33.4) S, west deck | 1795416913302-b11a76 |
| Z6_C4_S | (98,35.4) S down 15, sawhorse + diving board | 1795416937118-gxj4ch |
| Z6_C4_N | (98,35.4) N, drive-in through fence | 1795416937833-628sy0 |
| Z6_C5_S_pool | (111,39) S, north rim sawhorses | 1795416952151-6qzkaz |
| Z6_G3_S | (136,27) S, east walkway | 1795416960416-q7vr21 |
| Z6_G3_E | (136,27) E, unit window close | 1795416961232-uzw6h4 |
| Z6_C6_S_vend | (128,-4.4) S, VendPair + open unit | 1795416970231-dmsh3w |
| Z6_C6_S_openUnit | (125,-8.5) S, open unit door | 1795416978149-zy1m3f |
| Z6_G0_E | (88.5,-11.8) E, under the gallery | 1795417050378-ruorwz |
| Z6_G1_E | stair A top (88.5,-12, y13) E gallery | 1795417068362-lgwua6 |
| Z6_G4_S_eastGallery | (137.5,40, y13) S east gallery | 1795417085044-mlkwcc |
| Z6_G5_UE_stairB | (119,42) up E, stair B | 1795417101010-4136qi |
| Z7_S1_N | lot (108,75) N, screen | 1795417111659-wueec7 |
| Z7_S1_E | lot E | 1795417112394-i8f5mq |
| Z7_S1_W | lot W, hut + condiment table | 1795417114660-4orekr |
| Z7_S2_N_hut | (74.7,66) N, SNACK BAR menu | 1795417124727-o3iopk |
| Z5_B1_N | back lot (14.7,55.8) N | 1795417140691-xiodmd |
| Z5_B1_E | back lot E, burnt sedan + car wash | 1795417143175-7f2xvt |
| Z5_B1_W | back lot W, HELP US | 1795417145491-wh89a6 |
| Z5_B2_S_wallpack | (40,57.9) S, car-wash back wall (WallPack3) | 1795417164707-jfn9xt |
| Z5_S1_S | wash (39,44) S, dryer + brushes | 1795417185125-bkq17q |
| Z5_S1_E_graffiti | wash E, DON'T GO IN | 1795417191323-5z0i56 |
| Z5_S1_N | wash N end wall | 1795417193972-pn7y1m |
| Z5_S3_N | wash (40,10.7) N, brushes | 1795417204906-30twnd |
| Z5_S3_DN | same, down: drains | 1795417205791-72jo4w |
| Z5_S3_UN | same, up: ceiling + mitter | 1795417207906-9zj2sj |

## Re-checked from round 6 (fourth review): fixed
- **Shop:**
  - The fallen gondola is gone and the NW aisle walks clean: (2,35) -> (-6,37) -> (-18,38) stayed at root y 3.0 the whole way (Z1_S2_E_aisle).
  - The spill now lies on the floor in front of gondola B (Z1_S1_D).
- **Planks:**
  - Every WinFrame window sweeps at 0.00 past the frame: Window_1_x, 2_1, 2_2, 4_1..4_3, 6_1, 6_2.
  - Visually inside too (Z1_S2_W, Z2_S1_W, Z6_L1_S, Z4_S3_N_win43).
- **Diner:** no Booth vs WinFrame_diner hit in GetPartsInPart (Z4_S1_S).
- **Power lever:** the real E prompt works and the lever rotates down (see Setup).
- **Car wash:** "DON'T GO IN" is fully readable on the east wall (Z5_S1_E_graffiti).
- **Laundromat:**
  - The tally is on solid wall above the ChangeMachine; the wall sweep found no gap (Z6_L1_W).
  - The washers no longer touch the frames.
- **Motel:** the VendPair (133.7,-13.9) no longer overlaps the open unit's door (Z6_C6_S_vend).
- **Pool:** sawhorses replace the floating tape, and every sawhorse foot is on the deck (-0.12 sink) (Z6_C1_N_pool, Z6_C5_S_pool).
- **Drive-in:** the hut menu has real line breaks (Z7_S2_N_hut).
- **Wall items:** all 53 are flush. Only the hanging aisle signs and the tower signs have no wall, which is correct.

## Findings

### Z1 Shop: FAIL
- [A1] (about -2.5,3,30.7) There is a large orange/yellow box at the east end of `Gondola2D_s2` (the r4 "verify" item, now confirmed).
  - It is tilted on its corner and hangs half past the shelf end, unsupported. It looks baked into the gondola mesh, because no separate part sits at that spot.
  - Fix: seat it fully on the shelf, or drop it to the floor with the spill.
  - img Z1_S1_W, Z1_S5_DN_spill
- [C1] (about -18,1.5,33) The end-cap facing the NW aisle is a blank white panel with one flat red rectangle and a row of boxes on its base. It reads as a primitive "AI" display.
  - Fix: a real end-cap header (brand/price graphic), or products on the end shelves.
  - img Z1_S2_S
- [D2] minor: the three counter recesses on `Checkout_s5` (15.6,2.5,19.5) are still flat black. img Z1_S1_E
- [D2/C1] minor: `ConvexMirror` (-23,9,10) is still a black blob. img Z1_S1_W, Z1_S1_S
- [B4] minor:
  - The inside baseboard still breaks under every front window.
  - There is a dark band above Window_1_4.
  - img Z1_S1_S, Z1_S2_W
- (note) `Spill_s1` overlaps the `Gondola2D_s2` collision box by about 2 studs (sweep), but it reads fine visually: the items look rolled under the bottom shelf. No fix needed unless you change the hull.

### Z2 Garage: FAIL (minor only)
- [D2] minor: the tyre stacks by the north wall (-55..-50, z 25) are still pure black blobs. img Z2_S1_N
- [D2] minor: the roof between the beams is near-black. img Z2_S1_N, Z2_S1_S
- Planks fixed; the Breacher board is flush; NO FUEL NO HELP is clear of the frames. PASS on those.

### Z3 Forecourt + road: FAIL
- [D1/D2] South tree line (eye level from (10,-58) and (58,-54)): nearly the same as round 6.
  - **Pine colours are unchanged.** The front pines' (`Trees/Pine_s0..s3`) tiers are still (0.11,0.22,0.22), (0.11,0.33,0.33), (0.11,0.44,0.33), (0.11,0.44,0.44) and (0.22,0.44,0.44). The undersides and upper tiers render black.
  - **Bushes are unchanged.** All of `Bush_s0..s3` are still (0.11,0.33,0.33). They read as pale grey-blue faceted rocks, not bushes.
  - **The black verge is asphalt.** The band between road and trees is `Static_Ground_0_C2`, Asphalt (0.11,0.11,0.11), at z -64..-66.
  - A flat lit green band still shows between the trunks.
  - The "lighter" change is not in the place. The colours look quantised in 0.11 steps, so the palette may be snapping.
  - Fix: needles (0.20,0.36,0.28) / (0.15,0.28,0.22) for the dark tiers; bushes about 30% lighter and greener; the shoulder strip as Ground/Grass at grey 0.3+.
  - img D_south_treeline, D_south_verge_down, Z3_S4_S
- [C1] minor: the outside base trim is still disconnected maroon patches, on the shop front (12,0.5,8) and the diner south wall (52..68,0.5,-40). img Z3_S2_N_shopfront, Z3_S4_N
- [C1] minor: the back of `SemiWreck_s2` (-72,4,-44) is still a plain grey box with a teal rectangle. img Z3_S1_W
- [D2] minor: the car windows are opaque black (white sedan at the road end, teal/yellow cars). img Z3_S4_roadE, Z3_S3_roadE
- [A4] minor (sweep): `BarrierBrace` at (-60.6,-45.6) and (78.6,-45.6) still floats 0.26 (unchanged).
- [A1] minor (sweep): end 2 of `Roadside/Tape14` at (184.2,2.0,-47.2) touches nothing (end 1 is tied to `Cruiser_s1`). It is far east and probably fogged.

### Z4 Diner: FAIL
- [C5] The dining room is still pristine: all stools upright, no broken plates or debris, booths spotless. img Z4_S1_S, Z4_S1_W, Z4_S2_W
- [C1] minor: the menu board behind the counter (about 46,6,-6) is a black panel with blank stripes and no text. img Z4_S0_probe, Z4_S2_W
- [A2] minor (sweep): `Lane/Chainlink12` runs along x 47.6, z -6.2..6.2. Its south end sits in the east jamb of `WinFrame_diner` / Window_4_3 (44.5,6,-6), so you see the chain-link right behind the planks. The zombie path from Outside (44.5,3,-2.5) is not blocked.
  - Fix: end the fence 0.5 short of the jamb, or turn it into the diner wall east of the frame.
  - img Z4_S3_N_win43
- Power: PASS (real prompt, lever down, lamps on). img Z4_S2_E_powerOff, Z4_S2_E_powerOn

### Z5 Car wash + back lot: FAIL
- [D2/C5] (40,9,51.6) WallPack3 on the car-wash back wall:
  - It has no fixture: the light sits in an invisible 0.4 part, so the glow has no lamp.
  - On the client its range is 16, not the 22 set on the server. The Lane B "exact-name grade" (0.55, 16) overrides it.
  - From the back lot the wall reads as a flat, evenly dim red slab.
  - Fix: add a wall-pack lamp mesh, and set the client grade to 22, or drop the server value.
  - img Z5_B2_S_wallpack
- [C1] minor: the brush rolls still read as stacked jagged rings in hard blue/white bands. img Z5_S1_S, Z5_S3_N
- [D2] minor:
  - The dryer-arch nozzles are pure black cones.
  - The floor drains are pure black rectangles.
  - img Z5_S1_S, Z5_S3_DN
- [B4] minor: the north end wall of the wash bay (about 40,5,51) is a flat teal plane. The grey wainscot and rail stop at both side walls and don't run across it. img Z5_S1_N
- [C5] minor: the burnt sedan (about 30,60) still has a white bumper and lavender grille/trim. img Z5_B1_E, Z1_S3_N_backdoor
- (Accepted, not failed: the chain-link X lattice, Z6_C2_W / Z5_B1_N; the mitter curtain height, Z5_S3_UN.)

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [B3] (91.1,1.6,12.0) `Pool/Lounger_s1` lies across the west deck (yaw 90; world x 88.2-94.1, z 11-13).
  - The deck there runs from the fence at x 84.5 to the pool edge wall at x 95.4, so the lounger leaves 3.6 on the west side and 1.3 on the pool side.
  - Walking (93,6) -> (93,14) climbed onto it (root y 4.2). (88,8) -> (88,24) stalled at (88.5,9.9).
  - Fix: turn it parallel to the deck (yaw 0) against the fence, or move it to the open SW corner.
  - img Z6_C3_E_sawhorses, Z6_C4_S_westdeck
- [A2] (118,1.9,27.4) `Pool/Sawhorse_s2` on the north rim passes through the `PoolLadder` handrails (120,-1.6,26.7) (sweep hit). Fix: move it 3 west (x 115) or 1 north. img Z6_C1_N_pool, Z6_C2_E_pool
- [A2] (128.9,1.6,14.0) `Pool/Lounger_s2` (yaw -100) runs about 0.8 into `Pool/Sawhorse_s1` (125.4,1.9,13.9) (sweep hit). Fix: move the lounger 1.5 east, or straighten it. img Z6_G3_S
- [C1] `VendPair` (133.7,3.2,-13.9) still reads as primitive boxes: a blank white glowing panel, and a navy face with scattered red/white squares. Fix: product rows behind glass, a logo header, a coin slot. img Z6_C6_S_vend
- [C1] (124.2,3.5,-15.2) The "open" unit door on `MotelUnit_0_open_s1` is a frameless pale-beige slab with a number plate. It reads as a closed panel or fridge, not an open door, and no room shows behind it.
  - Fix: a door swung in about 70 degrees with a dark interior, or a frame and handle.
  - img Z6_C6_S_openUnit
- [C2] minor: the motel unit windows are still flat opaque panels: no glass tint, reflection or cracks. img Z6_G3_E, Z6_G1_E
- [C5] minor: the galleries are still undamaged and every door is closed. img Z6_G1_E, Z6_G4_S_eastGallery
- [B3] minor: the AC units narrow the upper gallery to about 3.5. img Z6_G1_E
- [B1] minor (sweep): the `Stair10` and `Stair10_v001` stringers stop 0.24 above the deck (bottom y 0.34 over the ground at 0.1). Fix: drop the stairs 0.24.
- [C1] minor: `Window_6_3` (84,6,34) on the west fence is a tall black wooden frame standing in the chain-link. From the courtyard it reads as a black door frame. img Z6_C2_N
- Gallery rails are continuous at stair A and stair B (rays at 0.5 steps, z 36-44). PASS. img Z6_G5_UE_stairB

### Z7 Drive-in: FAIL
- [A1] minor (sweep): `Chainlink4_np` (84,0.25,48) still floats 0.25 (unchanged).
- [C3] minor: the hut is still a fully closed shutter with the menu painted on it. img Z7_S2_N_hut
- [C5] minor: the intact cars (yellow pickup, teal wagon, red pickup) are still pristine. img Z7_S1_N, Z7_S1_E
- [C1] minor: the condiment table beside the hut is a plain white box with 4 bottles on top. img Z7_S1_W
- Screen and menu: PASS. img Z7_S1_N, Z7_S2_N_hut

### World
- [C1] unverified: all three billboards still share the texture id `114267176498698`. The two yellow/red panels seen from the lot are the same design side by side (Z7_S1_N). bb1/bb2 were not seen.
- [D1] minor: the west lot past the garage is a flat lit grass strip with dark hedge rows before the fogged trees. img Z3_S5_NW_westlot

### E Weapons + feel
- E1: the Hornet, Breacher and Grinder boards are flush (sweep) and readable from the zone entry (Z1_S3_N_backdoor, Z2_S1_W, Z4_S1_E). PASS.
- E2/E3: not tested this round (Lane B passed them; MG grip fix #188).

## BLOCKED routes
- **No hard blocks.** Every zone was reached on foot.
- **Soft block:** the west pool deck at z 11-13. `Lounger_s1` leaves a 3.6 lane (Z6).
- **Not findings (waypoint errors):**
  - (-40,2): garage lift post.
  - (8,-40): pump island.
  - (36,-30) / (14,-20): pumps/canopy from the road.
  - Diner door at (40,-24): its plane runs along z, so you enter heading +X.
  - (60,-14) / (66,-12): storeroom wall; the entry is at x 68.
  - (100,-12): laundromat wall.
  - (95,22): Sawhorse_s2.
  - (100,36): WheelieBin_teal_2.
  - Under stair A from the south.
  - (89,3): the pool SW sawhorse.
  - (28,57): dumpster.
  - (62,-56): car at the road end.
  - (-52,-48): road-west barricade.
