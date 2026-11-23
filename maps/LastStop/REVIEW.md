# Last Stop: play-test review (sixth map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 25, images: 57)

## How this run was done
- **Setup:** TestLock nil -> "R". Play, then server `DevGod` on the player. Client `Remotes.Party:FireServer("Solo","LastStop")` -> GameState Playing after 1 s.
  - Every Zone model got `Open`. Every part under a `Door_*` / `Debris_*` / `Shutter_*` / `Buy_*` ancestor was sunk 60 (130 parts; CanCollide/CanQuery off).
  - Zombies were cleared every 0.2 s and health refilled to 1e6. FireRateMult 0.001, Reserve 0.
  - Every ScreenGui was off. The viewmodel was hidden, including the `Arms.LeftArm.WatchFace` SurfaceGui: it showed as a clock stuck to the bottom of the first two shots.
- **Walking:** `Humanoid:MoveTo` between waypoints, 5-7 s timeout each, with root Y logged. The camera was pinned at root + 1.6 by a BindToRenderStep. No teleports and no Edit-mode captures.
- **Power:** walked to (75.4,3,-12) facing the fuse box, held E (`user_keyboard_input`). Power false -> true and the lever swung down. PASS. img Z4_S2_E_powerOff / Z4_S2_E_powerOn
- **Cleanup:** I stopped my own Play and set TestLock back to nil.
- **Sweeps (server, read-only):**
  - float/sink: 5 rays under 233 prop models;
  - GetPartsInPart prop-vs-prop/wall across every non-static folder (2180 parts, AABB depth > 0.25);
  - wall-item gap along the thin axis (111 items);
  - pool props: feet rays and overlaps;
  - stair stringers;
  - diving-board deck clearance;
  - pine/bush/verge colours;
  - WallPack3 light on the client.
- **Deviations:**
  - The shop, garage, diner and laundromat stops have 4-6 views each. The outdoor and pool stops have 1-3 targeted views.
  - E2/E3 were not tested (Lane B).
  - The bb1/bb2 billboards were not checked.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_a | shop centre (0,27) SW, front door | 1795418845325-61u7w0 |
| Z1_S1_S | shop centre S, front windows | 1795418864924-mrfkpw |
| Z1_S1_W | shop centre W, gondola B | 1795418873625-pmak6l |
| Z1_S1_N | shop centre N, Hornet + coolers | 1795418881907-etrra5 |
| Z1_S1_E | shop centre E, checkout | 1795418886123-r7fnjp |
| Z1_S1_D | shop centre down S | 1795418889738-wqe6m8 |
| Z1_S1_DW | shop centre down W, gondola end + spill | 1795418896789-sfeahd |
| Z1_S1_UW | shop centre up W, ceiling | 1795418902106-4txj68 |
| Z1_S2_N | NW aisle (-17.4,38) N, cooler glass | 1795418912788-akw257 |
| Z1_S2_S | NW aisle S, end-cap header | 1795418917605-tg3zek |
| Z1_S2_W | NW aisle W, Window_1_4 | 1795418927255-cmmned |
| Z1_S2_E | NW aisle E, gondola end + burger header | 1795418933356-6gkrc2 |
| Z1_S2_D | NW aisle down S, stocked end-cap | 1795418938421-i39btc |
| Z1_S3_N | (13,42) N, back door + Hornet | 1795418948604-ii3q8f |
| Z1_S3_E | (13,42) E, corner shelf + window | 1795418954320-4b89cv |
| Z1_S4_N | (-24,19) N at the garage door, car-picture end-cap | 1795418978452-wp7p6x |
| Z2_S1_N | garage (-43,8.6) N, tyres + chests | 1795419003417-hpm7r7 |
| Z2_S1_W | garage W, Breacher + planks | 1795419007516-m9jns0 |
| Z2_S1_S | garage S, roll-up + lift | 1795419011633-mkdtfy |
| Z3_S1_S | (-30,-26) S, road barricade + pines | 1795419063832-kz4j7f |
| Z3_S1_W | (-30,-26) W, west lot + semi back | 1795419068948-1w0fc0 |
| Z3_S2_S | forecourt (-1,-4.5) S, pumps | 1795419079031-83uqb9 |
| Z3_S2_N | forecourt N, shop front | 1795419083048-t7bhid |
| Z3_S2_E | forecourt E, lane to diner | 1795419089880-9gp7zb |
| D_south_treeline | road (10,-58) S | 1795419103213-ebjbef |
| D_south_verge_down | road (10,-58) down 30 S | 1795419120081-g6ekxy |
| Z3_S3_roadE | road (10,-58) E | 1795419125012-nvx60t |
| Z3_S4_S | road (26,-43) S tree line | 1795419162444-c7o8jk |
| Z4_S1_S | diner (55,-24) S, booths | 1795419177310-r1xog9 |
| Z4_S1_W | diner W, door + blood splat | 1795419182111-5yzgpl |
| Z4_S1_N | diner N, counter + menu board | 1795419187094-ucqbls |
| Z4_S1_E | diner E, DINNER IS SERVED + Grinder | 1795419192426-0lsu7b |
| Z4_S4_E | (66,-26) E, sign close | 1795419203309-bfst1e |
| Z4_S2_E_powerOff | storeroom fuse box before E | 1795419219827-cpd1ic |
| Z4_S2_E_powerOn | same after E | 1795419229725-pqlqtk |
| Z4_S2_W | storeroom W, lit diner | 1795419234809-lhll90 |
| Z4_S2_E2 | storeroom E (78,-16) | 1795419267458-w296ix |
| Z6_L1_E | laundromat (91,-27) E | 1795419329638-yw7ivq |
| Z6_L1_W | laundromat W, tally + door | 1795419334621-d8w0mk |
| Z6_C3_N | west deck (88.5,8) N, lounger + sawhorse | 1795419349838-vxr15y |
| Z6_C4_S | (91.7,33.4) S, west deck + pool | 1795419362503-cxt7dv |
| Z6_C5_S | (123.8,27) S, east deck, Lounger_s2 | 1795419401502-bfd24q |
| Z6_C6_S_vend | (128,-4.4) S, VendPair + open unit | 1795419417784-5u9jpx |
| Z6_G0_E | (88.5,-12) ground E | 1795419456849-x606m9 |
| Z6_G1_E | stair A top (89,13,-12.6) E | 1795419482516-90egir |
| Z6_G2_E | gallery end (124,13,-12.6) E | 1795419529346-yp6vxd |
| Z6_G2_N | gallery end N, courtyard overview | 1795419535213-ff3rqs |
| Z7_S1_N | drive-in (108,75) N, screen | 1795419552361-oheg4n |
| Z7_S1_W | drive-in W, hut + condiments | 1795419557711-gqegsh |
| Z5_B2_S_wallpack | back lot (40,60) S, WallPackLamp | 1795419569946-y1yotl |
| Z5_B2_W | back lot W, burnt sedan + shop back door | 1795419583695-y9kk6r |
| Z5_S3_N | wash (40,10.7) N, brushes + drains | 1795419607793-zsi5vh |
| Z5_S1_N | wash (39,44) N end wall | 1795419616525-uixg91 |
| Z5_S1_NE | wash NE corner, DON'T GO IN | 1795419624275-0woe7l |
| Z5_S1_NW | wash NW, side opening to back lot | 1795419634342-qdl1pd |

## Re-checked from review 5: fixed
- **Shop:**
  - The orange box hanging off the `Gondola2D_s2` end is gone. The stock stops short of every gondola end I looked at, and the end shelf holds a seated bottle (Z1_S1_W, Z1_S1_DW, Z1_S2_E).
  - The NW-aisle end-cap is no longer blank. It has a printed header and three stocked shelves (Z1_S2_S, Z1_S2_D).
- **Back lot:** `WallPackLamp` is a real fixture with an amber lens on the car-wash back wall. On the client, WallPack3 is a PointLight at 0.55 / range 22 (Z5_B2_S_wallpack).
- **Pool:**
  - `Lounger_s1` lies flat against the west fence (87.6,12). The west deck walks clean: (91.5,8) -> (91.5,33.4) with root y 3.1 the whole way (Z6_C3_N, Z6_C4_S).
  - No pool prop overlaps another: Sawhorse_s2 is clear of `PoolLadder`, and Lounger_s2 is clear of Sawhorse_s1.
- **Diner:**
  - The blood splat on the west wall reads well (Z4_S1_W).
  - 'DINNER IS SERVED' above the motel door is readable from the room (Z4_S1_E, Z4_S4_E).
- **Colour:** the road asphalt is visibly lighter, with grain showing (D_south_verge_down). The pine tiers now include (0.33,0.55,0.55) and (0.22,0.55,0.44), and the bushes are two-tone (0.11,0.33,0.33) / (0.22,0.44,0.44). This is only partly fixed: see Z3.
- **Power:** works via the real prompt (see Setup).

## Findings

### Z1 Shop: PASS (minor only)
- [C1] minor: the gondola end-cap headers reuse the poster art. The mountain, burger and car-silhouette pictures read as wall art, not store signage, so it is still a bit "AI-looking".
  - Fix: brand logo + price strip art (e.g. "2 FOR $3" chips/soda).
  - img Z1_S2_S, Z1_S2_E, Z1_S4_N
- [D2] minor: the three counter recesses on `Checkout_s5` (15.6,2.5,19.5) are still flat black. img Z1_S1_E
- [D2/C1] minor: `ConvexMirror` (-23,9,10) is still a black blob. img Z1_S1_W, Z1_S1_UW
- [B4] minor:
  - The inside baseboard still breaks under every window.
  - There is still a dark band above Window_1_4.
  - img Z1_S1_S, Z1_S2_W, Z1_S3_E
- (note) The spill still overlaps the gondola hull by about 0.28. It reads as items under the shelf; no fix needed.

### Z2 Garage: PASS (minor only)
- [D2] minor: the tyre stacks (-55..-50, z 25) are still pure black blobs, and the roof between the beams is near-black. img Z2_S1_N, Z2_S1_S
- Planks, the Breacher board and NO FUEL NO HELP are all fine. img Z2_S1_W

### Z3 Forecourt + road: FAIL
- [D2/D1] (x -60..80, z -64..-66) **The black verge band is unchanged.** Between the road and the bushes there is still a near-black strip at eye level.
  - It is `Static_Ground_0_C2`, Asphalt (0.11,0.11,0.22), so the "road lighter" change did not reach the shoulder.
  - Fix: make C2 Ground/Grass at grey 0.3+ (or a gravel shoulder).
  - img D_south_treeline, D_south_verge_down, Z3_S4_S
- [D2/D1] South tree line (`Trees/Pine_s0..s3`, `Bush_s0..s3`): the colours are lighter, but at eye level it still reads almost the same as review 5.
  - The tier undersides and the upper tiers still render near-black.
  - Two pine tiers are still (0.11,0.33,0.33) and (0.11,0.44,0.33).
  - The colours are still blue-teal (G = B), not pine green.
  - The bushes still read as pale faceted teal rocks.
  - The values still snap to 0.11 steps, so the palette may be quantising them.
  - Fix: needles with G > B, e.g. (0.20,0.36,0.24) / (0.26,0.44,0.28); bushes (0.24,0.40,0.22); raise the darkest tier.
  - img D_south_treeline, Z3_S4_S, Z3_S1_S
- [A4] (-60.6,0,-45.6) and (78.6,0,-45.6): `Barriers/BarrierBrace` is now **sunk 0.38** into `Static_Ground_0_C4` (top y 0.38). It used to float 0.26, so the change overcorrected. Fix: raise both 0.38 (bottom at 0.38).
- [C1] minor: the outside base trim is still disconnected maroon patches along the shop front. img Z3_S2_N
- [D2] minor: the exterior plank boards on the shop front windows render pure black. img Z3_S2_N, Z3_S2_E
- [C1] minor: the back of `SemiWreck_s2` (-72,4,-44) is still a plain grey box with a teal rectangle. img Z3_S1_W
- [D2] minor: the car windows are opaque black. img Z3_S3_roadE, Z7_S1_W
- [D2] minor: the diner roof sign seen from the road is a black silhouette. img Z3_S3_roadE

### Z4 Diner: FAIL
- [A2] (47.6,0..6,-6.2) `Lane/Chainlink12`'s south end still sits 0.35 deep in the east jamb of `WinFrame_diner` / Window_4_3 (44.5,6,-6) (sweep). This is unchanged since review 5.
  - Fix: end the fence 0.5 short of the jamb (z -5.7), or stop it at the diner wall.
  - img Z4_S1_N (Window_4_3, right of the counter)
- [C5] minor: the dining room is still pristine: upright stools, clean booths, no debris. img Z4_S1_S, Z4_S2_W
- [C1] minor: the menu board behind the counter (~46,6,-6) is still a black panel with blank stripes. img Z4_S1_N, Z4_S2_W
- [A2] minor: the fuse-box wire run passes under the lever head in the up position. img Z4_S2_E_powerOff
- PASS: power, blood splat, sign, Grinder board.

### Z5 Car wash + back lot: PASS (minor only)
- [D2] minor: the WallPack3 pool of light is faint, and the car-wash back wall still reads as an evenly dim red slab. The fixture itself is fine. img Z5_B2_S_wallpack
- [C1] minor: the brush rolls still read as stacked jagged rings in hard blue/white bands. img Z5_S3_N
- [D2] minor: the floor drains and dryer nozzles are pure black. img Z5_S3_N
- [B4] minor: the north end wall of the wash bay is a flat teal plane, and the wainscot/rail stop at the corners. img Z5_S1_N, Z5_S1_NE
- [C5] minor: the burnt sedan (~30,60) still has a white bumper and lavender trim. img Z5_B2_W
- (note) The wash bay's west wall is open at z 42..48 into the shop/wash alley to the back lot (Z5_S1_NW). It reads as a side exit. Confirm it is intended, since it lets players reach the back lot from inside the wash.
- (Accepted, not failed: the chain-link X lattice and the mitter curtain height.)

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [A1/A2] **Every pool sawhorse straddles the coping.**
  - Feet rays: two feet sit at the deck (sunk 0.12) and the two pool-side feet are 0.42 inside `Static_Pool_0_C1` (coping top y 0.40).
  - Affected:
    - Sawhorse_s1 at (102,27.4), (125.4,6.9) and (115,0.6);
    - Sawhorse_s2 at (115,27.4) and (94.6,17.9).
  - From the deck the pool-side legs vanish into the rim.
  - Fix: move each sawhorse fully onto the deck, about 1.5 off the coping (or onto the coping, at y +0.40).
  - img Z6_C3_N, Z6_C4_S, Z6_C5_S, Z6_G2_N
- [C1] (133.7,3.2,-13.9) `VendPair` is unchanged: a blank white glowing panel, and a navy face with scattered red/white squares.
  - Fix: product rows behind glass, a logo header, a coin slot.
  - img Z6_C6_S_vend
- [C1] (124.2,3.5,-15.2) The `MotelUnit_0_open_s1` "open" door is unchanged: a frameless pale-beige slab with no room behind it.
  - Fix: a door swung in about 70 degrees with a dark interior, or a frame and handle.
  - img Z6_C6_S_vend
- [A1/B1] `Stair10` / `Stair10_v001` stringers still stop 0.24 above the deck (bottom 0.34 over ground 0.10). Fix: drop both 0.24.
- [C2] minor: the motel unit windows are still flat opaque panels. img Z6_G1_E, Z6_C6_S_vend
- [C5] minor: the galleries are still undamaged and every door is closed. img Z6_G1_E, Z6_G2_E
- [B3] minor:
  - The upper south gallery is only about 3.2 wide (rail z -11.1 to unit face z -14.4).
  - Stepping off stair A at (88.5,-10) you have to sidestep to z -12.6 before heading east.
  - img Z6_G1_E
- [C1] minor: `Window_6_3` (84,6,34) still stands in the west fence as a tall black frame. img Z6_C3_N
- [A1] minor: the `PoolLadder` bottom floats 2.1 above the pool floor. It is underwater and hardly visible.
- PASS:
  - The lounger is off the west lane, and the lane walks clean.
  - No pool prop overlaps another.
  - Laundromat dressing and tally are fine.
  - Gallery rails are continuous at the SE corner (Z6_G2_E).

### Z7 Drive-in: FAIL
- [A1] (84,0.25,48) `Chainlink4_np` still floats 0.25 (sweep, unchanged). Fix: drop it 0.25 (or sink 0.3 like the other fence runs).
- [C3] minor: the hut is still a closed shutter with the menu painted on it. img Z7_S1_W
- [C1] minor: the condiment table is a plain white box with 4 bottles. img Z7_S1_W
- [C5] minor: the intact cars are pristine. img Z7_S1_N
- [A1] minor: `TrashCan_s1` at (63.2,74.2) and (85,75) float 0.05 (borderline).
- PASS: screen and wheel stops.

### World
- [D1] minor: the west lot past the garage is still a flat strip with dark hedges before the fogged trees. img Z3_S1_W
- [C1] unverified: all three billboards share texture `114267176498698` (Z6_C3_N shows the two yellow/red panels side by side).

### E Weapons + feel
- E1: the Hornet, Breacher and Grinder boards are flush and readable from the zone entry (Z1_S3_N, Z2_S1_W, Z4_S4_E). PASS.
- E2/E3: not tested.

## BLOCKED routes
- **No hard blocks.** Every zone was reached on foot.
- **Not findings:**
  - **Garage door:** my first sink script missed `Door_Garage`, because the panel parts sit under nested models. It walked clean once that was fixed.
  - **Waypoint errors:**
    - the lift post (-40,7);
    - the roadside car (26,-43);
    - the storeroom: the entry is at (66,-13), and (68,-15) is `Wall062` + `Drum_teal_3`;
    - the pool rim (120,1);
    - the south gallery at z -9.5, which is outside the rail;
    - the drive-in gate (66,68), where the root climbed to y 4.9 over the gate base or wheel stop;
    - the diving board at (110,31), which the root stepped over (y 5.1). The north deck behind it, z 34-46, is clear.
