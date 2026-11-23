# Last Stop: play-test review (round 3, place v152)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 30, images: 55)

Method: Play, Party "Solo" "LastStop", Admin god, every Zone Open, buyable targets sunk (CanCollide/CanQuery off, Transparency 1), zombies removed each Heartbeat (they swarmed the camera), FireRateMult 0.001 + Reserve 0. The character walked with Humanoid:MoveTo between waypoints (6 s budget per waypoint). Captures came from a pinned BindToRenderStep camera at eye height (root + 1.6), with GUIs and arms hidden. Outskirts were also shot from 3 elevated cameras (marked "elev").
Deviations: not every stop got all 6 directions (shop centre did; the other stops got 1-4 targeted views). E2/E3 (viewmodel, sounds) were not tested because the gun did not fire. TestLock was already "A" when the session started (Studio idle in Edit). I set "R" for the run and put "A" back afterwards.

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. The file names below are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_N | shop centre (-2,4.6,27) N | 1795404539046-8hpmsb |
| Z1_S1_E | shop centre E | 1795404560663-1x3n5o |
| Z1_S1_S | shop centre S | 1795404568212-4onol8 |
| Z1_S1_W2 | shop centre W | 1795404574811-uvt51i |
| Z1_S1_D | shop centre down 35 | 1795404580277-eku446 |
| Z1_S1_U | shop centre up 30 | 1795404584679-pbg02x |
| Z1_S2_S | Hornet wall (13.7,40) S | 1795404596360-84zpu9 |
| Z1_S2_SE | (13.7,40) SE back door | 1795404602094-sm134v |
| Z1_S3_S | coolers (-9.3,39) S | 1795404616911-cobf4f |
| Z1_S3_D | coolers down (shards) | 1795404622560-6l8vgp |
| Z1_S4_NE | (-17.6,17) NE front windows | 1795404659426-utg2h9 |
| Z1_S4_SW | (-17.6,17) SW garage door + ATM | 1795404664724-pclgpp |
| Z2_S1_W | garage (-41,12) W | 1795404690022-wvout2 |
| Z2_S2_Wwin | garage (-53,17) W window + Breacher | 1795404707671-0d719u |
| Z2_S2_NE | garage NE lift/ceiling | 1795404713389-sv8xa8 |
| Z2_S2_SE | garage SE | 1795404726987-ir68ht |
| Z3_S1_E | forecourt (-30,-28) E | 1795404754154-dshnik |
| Z3_S1_NW | forecourt NW road west | 1795404759269-3eqgab |
| Z3_S2_W | road west barrier (-55,-50) W | 1795404770836-baq2hm |
| Z3_S2_Wover | elev (-59,13,-50) beyond west end | 1795404778052-ht9qll |
| Z3_S3_E | road east barrier (72,-50) E | 1795404844649-e5yh4z |
| Z3_S3_Eover | elev (79,13,-56) beyond east end | 1795404869565-mtk9qe |
| Z3_S4_carD3 | car (26,-36) from pumps | 1795405439792-0o2qdr |
| D_roadE_eye | (76,4.6,-46) E barrier slit | 1795405397462-x2tjrw |
| D_cruiser_E | (160,5,-52) E cruiser + sign tower | 1795405412110-f87ur5 |
| D_north_eye | (10,4.6,-46) N tree line | 1795405585570-2fqofp |
| Z4_S1_E | diner door (44,-24) E | 1795404886197-npawcf |
| Z4_S2_SW | diner (57,-26) SW counter | 1795404898732-ho4u5u |
| Z4_S2_N | diner booths N | 1795404904381-ks5ku0 |
| Z4_S2_NE | diner NE jukebox/Grinder/floor items | 1795404911081-0mz0wi |
| Z4_S3_storeE | storeroom (71.8,-11) power box, lever up | 1795404940247-h2g7cd |
| Z4_S3_powerOn | lever down after prompt (Power=true) | 1795404956982-fq0wob |
| Z4_S3_storeS | storeroom crack pane | 1795404963264-3oa8xe |
| Z6_L1_E | laundromat (95,-27) E | 1795404978481-bmpfxr |
| Z6_L1_SW | laundromat SW | 1795404983962-wzbgmd |
| Z6_C1_SE | courtyard (99.5,-4.7) SE pool | 1795405003976-edbvwp |
| Z6_G1_E | north gallery (99,13,-13.4) E | 1795405034326-pgi1ye |
| Z6_G2_corner | gallery corner (127,13,-13) | 1795405045509-tynfx0 |
| Z6_G3_S | east deck (137,13,30) S | 1795405067192-onjlbt |
| Z6_G4_stairB | stair B top (137,13,40) | 1795405078825-hef8yd |
| Z6_C2_ENE | courtyard from stair B foot | 1795405093756-n3dawx |
| Z7_S1_S | drive-in (100,87) S screen | 1795405149887-1rqege |
| Z7_S1_E | drive-in E | 1795405155803-j7w4tg |
| Z7_S2_W | drive-in (93,83) W hut / black car | 1795405178470-hhr3o9 |
| Z7_overview_elev | elev (115,40,72) | 1795405216452-6imey5 |
| Z7_S3_hut | at hut wall | 1795405296265-bgpcbo |
| Z7_S4_hutS | (74,66) hut front | 1795405304617-ua7i80 |
| D_driveinE_eye | (160,4.6,90) E fence/outskirts | 1795405594354-8vipjr |
| Z5_S1_N | car wash south wall from back lot | 1795405324162-lck8ci |
| Z5_S2_W | back lot (40,58) W | 1795405333046-624cip |
| Z5_S3_S | car wash (40,25) S | 1795405381177-6qrxm9 |
| Z5_S4_N | car wash (40,35) N | 1795405388429-wuwrlh |
| (extra) | shop E dup / forecourt mis-aim | 1795404544679-tyu22w, 1795405426593-1za5ua, 1795405434310-0y6ext |

## Verified OK this round
- Wall-buys: SMG/Hornet (8.5,5.2,47.46), Shotgun/Breacher (-61.46,5.4,10), MG/Grinder (79.46,5.4,-21) are each 0.02 off their wall, with no prop or frame overlap. Clear gap to the nearest door: Hornet 2.2, Grinder 2.7. Breacher sits between the two garage windows.
- Window frames: all 11 WinFrame_* are centred on their Block (offset 0,0,0), with the sill at y 2.70. The intact plank sets sit inside their frames.
- Power: PowerSwitch prompt sets Power=true, the lever swings down, and the storeroom lights come on (Z4_S3_storeE vs Z4_S3_powerOn).
- Diner booths and jukebox are clear of the walls. The laundromat table, car-picture shipper and pay kiosk shipper are gone.
- The north gallery rail is now continuous from x 90.97 to 134.80 (largest gap 0.17).
- The fallen gondola and its items lie on the floor, and shards sit in front of the coolers (Z1_S1_D, Z1_S3_D).
- No terrain shows first through any floor (grid ray test in all 9 areas: 0 hits). Edge walls hold: walking out to the south and east of the drive-in is blocked.
- Highway continues past both road ends (semi and wreck to the west, cruiser scene with flares and siren bar to the east). The headlight SpotLights exist on carD and the cruiser.

## Findings

### Z1 Shop: FAIL
- [C2] (-19.4,3.4,44.3) and (-7.4,4.2,44.3): the cooler crack overlays `CoolerBank4_s3/_s4_Glow_crack` render as **opaque black squares** with white cracks (texture rbxassetid://114267176498698, the crack region has no alpha). Fix: re-export the crack art with a transparent background, or give the crack meshes their own alpha texture. Then check the same atlas everywhere `_Glow_crack` is used. img Z1_S3_S, Z1_S1_S, Z1_S1_U
- [C2] (-8.2,5.5,8.1) and (7.0,5.7,8.1): `BoardedGlass_s1/_s2_Glow_crack` have the same black-square cracks on the boarded front panes. Fix: same as above. img Z1_S1_N, Z1_S4_NE
- [C1] (10.0,0.18,31.8): `Spill_s1` reads as a flat **pure-black jagged hole** in the floor, not a liquid. Fix: dark brown/red colour with some reflectance or a liquid texture, and keep it thin (bbox Y 0.39 is thick). img Z1_S1_S, Z1_S1_D
- [C4] (-23.5,2.5,27.5): a blue `ATM` kiosk (red top, green screen) still stands beside the garage door. It reads as the "blue kiosk" the user asked to remove. Fix: remove it, or swap it for a non-kiosk prop. img Z1_S4_SW
- [C1] (-17,9.5,31) and (-7,9.5,31): the hanging `AisleSign` faces are blank, and so is the red end-cap header on `Gondola2D_s1`. Fix: add aisle text or icons. img Z1_S1_U, Z1_S1_W2, Z1_S4_SW
- [A2] (23.0,6.0,47.3): the bottom of `Poster_s5` (y 4.15) is behind `Gondola2W_s5` (top y 5.3). Fix: raise the poster bottom to at least 5.6, or slide it off the gondola. (sweep)
- [A2] (24.3,4.5,13.8): `Flyers_s4` (z 12.2..15.5) intersects `CigWall_s6`. Fix: move it to z 13 or less. (sweep)

### Z2 Garage: FAIL
- [B4/D2] Ceiling at (-45,16,10): there is no ceiling. The roof underside `Static_Roofs_0_C5` (Metal 0.33,0.33,0.44) reads as **flat navy night sky** from inside. Fix: add a ceiling (panels, joists, purlins) or use a lighter textured underside. img Z2_S1_W, Z2_S2_NE, Z2_S2_SE
- [C1] (~-46,0,8): the oil stain is a pure-black jagged shape that reads as a hole. Fix: give it the same liquid treatment as Spill_s1. img Z2_S1_W, Z2_S2_NE
- [C5] There's no blood or graffiti in the garage, and the two red tool chests are identical clones side by side. Fix: add one blood smear and a graffiti tag, and vary or remove one chest. img Z2_S2_SE

### Z3 Forecourt + road: FAIL
- [B4] (-62,4,-57) and (80,4,-57): each road barrier panel `Barrier_s10` has a **see-through horizontal slit** at mid-height between the upper and lower plank sheets. Fix: close the gap or overlap the sheets. img Z3_S2_W, Z3_S3_E, D_roadE_eye
- [A4] (-98,0,-54): `SemiWreck_s2` floats 0.3 to 1.0 studs at its east end (terrain slope) and clips `PowerPole_s1` (-92,-57). Fix: pitch it or drop it onto the terrain, and move the pole. img Z3_S2_Wover (sweep)
- [A1] (-21.7,-0.18,3.6): `Bags_s1` is sunk 0.18. Fix: raise it 0.15.
- [B4] (~165,0,-52): the highway extension has a hard seam (shade change, curb ends) where it meets the play road. Fix: blend or continue the curb. img D_cruiser_E
- [C1] (215,20.7,-36): the `SignTower_s1` face is a blank, unlit brown panel. Fix: logo and price panel, lit or flickering. img D_cruiser_E
- [D1] North of the road (x -20..60, z -75): gaps between the front-row pines show a flat lit grass band, with no undergrowth at eye height. Fix: add a bush/fern row and dead trunks between the front pines. img D_north_eye
- [C5] (26,0,-36): seen from the pumps, the headlight car `Car_sedan_teal_14_w1` looks intact (doors shut, glass whole). Fix: open a door or smash a window. img Z3_S4_carD3

### Z4 Diner: FAIL
- [B4/D2] Diner ceiling (y 13): flat navy roof underside, same issue as the garage. Fix: add a ceiling. img Z4_S1_E, Z4_S2_SW, Z4_S2_NE
- [A1] (~63,0,-24): shop boxes and cans are scattered mid-floor, far from any shelf or counter, and they're shop goods in a diner. Fix: move them to the counter foot (x 50-70, z -16) as diner debris (cups, plates, napkins). img Z4_S2_NE, Z4_S1_E
- [C2] (73.5,5.9,-6.0): the `Pane40_40_s4_Glow_crack` crack is a black square. Fix: alpha crack texture (as in Z1). img Z4_S3_storeS
- [A3] (74.7,5.1,-6.4): `Flyers_s3` stands 0.20 off the pane. Fix: move it 0.2 toward the glass. (sweep)
- [C3] (78.8,4.4,-12): after the lever goes down, the fuse box interior stays black with no indicator lamps. Power-on is still a weak moment. Fix: add lamps or a glow inside the box that light with Power. img Z4_S3_powerOn

### Z5 Car wash + back lot: FAIL
- [B3] (40,5.8,37.5): the `WashArch_dryer` collision hull fills the lane. Walking south, the player was lifted onto it and **stuck at (43.2,7.9,37.8)**. Fix: set the strip and top parts to CanCollide=false and keep only the side posts collidable (box fidelity). (walk log)
- [C1] (40,0,18..28): `WashArch_brush` brushes are flat plank spokes and read as primitive boxes. Fix: cylindrical brush mesh or tufts. img Z5_S4_N, Z5_S3_S
- [D2/C1] (30,0,60): `Car_sedan_red_16_w2_lod` renders as a pure-black slab. Its body parts are Rubber 0.11 grey and there is no red anywhere. Fix: colour the body parts (see Z7). img Z5_S2_W
- [A4] (-1,0,70) and (29,0,70): the outer side of the back-lot barrier windows `Barrier_s10_v001` floats 0.44 above the ground. Fix: lower it or extend the legs to the terrain. (sweep)
- [A1] (15.4,-0.16,62.7): `Bags_s2` is sunk 0.16. Fix: raise it 0.15.
- [D2] The back lot is near-black apart from the lit shop door (only 2 lights between z 48 and 72). Fix: add a dim lamp over the dumpsters. img Z5_S2_W

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [B1] (134.9,11.9,-10.4): **gallery corner gap of 1.02**. `Rail7` ends at z -10.92 and the first east `Rail11` starts at z -9.90. Fix: extend the east rail to z -11.1 or add a corner post. img Z6_G2_corner (sweep)
- [C2] (102.5,5.5,-16.0): the `Pane46_55_s3_Glow_crack` crack is a black square. Fix: alpha crack texture. img Z6_L1_E
- [C5] (~95,0,-2): the courtyard blood drag (`Blood_*` decals) reads as **black tar**, not blood. Fix: set the decal Color3 to dark red, check the texture alpha. img Z6_C1_SE
- [A2] (131,0,-14): `VendPair` intersects the `MotelUnit_0_open_s1` wall. Fix: pull it out at least 0.5. (sweep)
- [A2] (110,0,-44): the `StreetLight` pole clips the laundromat roof edge (`Static_Roofs_0`). Fix: move it 2 studs south. (sweep)
- [A1] `Lounger_s1` at (91.1,0.18,12.0) and (102.0,0.18,-5.9), and `Lounger_s2` at (128.9,0.18,14.0), float 0.08. Fix: lower them 0.08.
- [B3] (112,1.8,36.1): `WheelieBin_teal_2` sits in the walk line off the stair B foot; the walker climbed onto it. Fix: move it 3 studs toward the wall.
- [C5] The laundromat east wall (x 106) is a large bare teal wall. Fix: add a notice board, blood hand-prints or a tag. img Z6_L1_E

### Z7 Drive-in: FAIL
- [D2/C1] Several LOD cars render as **black slabs** because the body colour is missing: `Car_wagon_red_7_w2_lod2` (90,79), `Car_pickup_cream_1_w2_lod2` (102,60), the back-lot red sedan, and the road pickup `Car_pickup_red_13_w2_lod` (-12,-60). Fix: set the body MeshPart Color to the named colour (red, cream and so on) on every `*_lod`/`*_lod2` car. img Z7_overview_elev, Z7_S1_E, Z7_S2_W, D_north_eye
- [B3] Row x 84..96: `Car_sedan_blue_0` (z 51.4..68.6) and `Car_wagon_red_7` (z 70.3..87.7) are nose to tail with a 1.7 gap plus a wheel stop, and the sedan is only 1.4 from the z-50 fence. The direct route from the drive-in entrance (109,47) west to the concession hut is blocked, and the walker got stuck at (93.2,69.4) and (86,73.8). Fix: leave a 7-wide aisle at z ~70 (shift the wagon to z 82 or remove it).
- [A2] Cars sit through their wheel stops: (90,70.6), (114,70.6), (126,70.6), (150,70.6), (114,89.6), (138,89.6), (150,89.6). `Car_wagon_blue_10` (126,79) also intersects `SpeakerPost` (120,75.5). Fix: back the cars off so the tyres touch the stop, and move the post. (sweep)
- [C3] (72,7.7,82.9): the concession hut's north face is a blank closed shutter with no sign, menu or light. It doesn't read as a concession stand. Fix: lit SNACKS sign and menu board, with the hatch half open. img Z7_S4_hutS, Z7_S3_hut
- [C1] The drive-in chain-link (`Chainlink*`) is a sparse X lattice with **doubled posts** at every panel joint. Fix: chain-link mesh texture on the panel, one shared post per joint. img D_driveinE_eye

### E Weapons + feel
- E1: all 3 boards are flush (0.02) and clear of frames and props. PASS.
- E2/E3: not tested this run because the gun was held without firing.

## BLOCKED routes
- Drive-in entrance (109,47) to the concession hut, through the x 84..96 car row (z 51..88): only passable by squeezing between cars or going round the south. See Z7 B3.
- Car wash lane at z 37.5: the dryer arch hull lifts and traps the player at (43.2,7.9,37.8).
- Motel stair B foot: a wheelie bin at (112,36) gets climbed (minor).
- Not findings (waypoint error): (-18,32) is the Gondola2D_s1 shelf; (-44,-16) and (90,-8) are behind walls; (-52,-49) is the barricade corner.
