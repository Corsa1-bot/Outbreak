# Map 3 THE LAB: whole-map review, pass 1 of 2 (2026-12-19)

Build: local Lab.rbxl (Studio cff48a56). Read-only: no map or script edits, no save. Captures are in
C:/Users/yaq/RobloxProjects/Outbreak-lab/screens/map3-pass1/ (names are given as `img:`).
Paths are under `Workspace.Map.Level1.Structure.` unless they are given in full.

Existing gates (Edit): LAB_SIGNS 0, LAB_DOORLEAF 0 (10 openings), LAB_PROPS 0 (246 props), LAB_SKY clean (3883 pts).
lab_drops: 1 hit, the known pit-niche artifact (±10..12,-67,280). sweep: 35 hits, all known false positives
(27 room-join clips, 7 Map-1 wallbuys, Buy_Door_Decon route). The gates pass, but most of the findings below are
classes those gates cannot see.

## 1. Z-fight (coplanar faces)

Dump zfight (lead run 02:19, current build): **1181 pairs** in total.
- Kit L/M module internals: 977, counted here and not listed. The top modules are WallLoA 155, Rack 106,
  CeilBay/Pilaster 68, WallHi 66, CeilBay/WallHi 64 and WallHiPlain 59.
- Kit H internals: 56.
- Kit vs own parts: 69.
- Own vs own: 79.

My primitive + mesh-bbox face scan, after removing buried faces: **507 visible pairs in 64 classes**. The table
lists the visible ones a player meets. Each pair's area is in square studs.

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| Z1 | Roof underside coplanar, 72 sq, same material (LK_Concrete). Big flicker band over the hall junction | HallA / Quarters | (-117,-22,300) | LabShell.HallA_Roof vs LabShell.Quarters_Roof | Where two roofs overlap, drop one by 0.05 or trim it to stop at the other's edge |
| Z2 | Spawn kit H mesh internals, 4 pairs of 8-12 sq | Antechamber / DeconC1 | (-22.5,-27.9,180.6), (9.7,-46.2,154.2), (-20.8,-41.8,132.0), (-23.9,-24.0,127.8) | LabZ1 BwDressLabObs C0/C1, Airlock C2/C7, Bay C4/C5, Bay C0/C2 | Kit H Blender: offset coplanar shells 0.02 (kit-wide). There are 56 pairs in total |
| Z3 | Kit H mesh on the decon roof, 16 sq | DeconC1 | (-24,-25.05,184.5) | LabZ1 BwDressLabObs_C11 vs LabShell.DeconC1_Roof | Lift the kit cap 0.05 off any shell face it lies on |
| Z4 | Antechamber door leaf face on the wall, 4.4 sq | Antechamber | (6.24,-46,152.7) | Ante_LeafA vs LabZ1 WallA C0 | Same as Z3 |
| Z5 | Floor hazard stripes coplanar with kit bases, 8 x 1.37 sq + 4.0 | DeconC1 / Z2 | under each DeconArch, (-22.4,-45.97,192.3) | Z2 Stripe vs LabDress DeconArch C1, Obs C1, DebrisA | Cut the stripes around arch feet, or put them 0.03 above every kit base. Map-wide floor-decal rule |
| Z6 | Decon stair opening jambs coplanar with the Wing wall, 16 sq each, colours differ | Wing / DeconStair | (-46,-57,201.6), (-34,-57,201.6) | LabShell.DeconStair_WELo_0, DeconStair_WWLo_0 vs Wing_WS_0, Wing_WS_3 | Stair side walls stop 0.1 short of the room wall they meet (applies to every stair, see Z7) |
| Z7 | Stair flight wall panels: Infill/Stile/DadoCap coplanar | CafeStair, DeconStair | along both flights | LabPolish CafeStair*/DeconStair* flight wall Panel parts | Inset the infill 0.03 behind the stile frame (one fix in the panel builder) |
| Z8 | Obs tower high wall on the server wall, 19.2 sq | Server / ObsTower | (-52,-3.5,496) | LabShell.ObsTower_NHi vs Server_WN_0 | Pull the tower wall 0.1 off any room wall |
| Z9 | YOU ARE HERE plan boards: Case/PlanBoard face pairs (8) | DeconHub, Cafe | (-125,-33.4,184.5), (162.9,-32.6,325.7) | LabExtras.Z2.PlanDeconHub, Z4.PlanCafe Case vs PlanBoard | Board face 0.03 proud of the case. These are the boards players read most |
| Z10 | MenuBoard Frame/Menu, ServingLine GuardPost/Rail | Cafe | ~(149,-40,353) | LabExtras MenuBoard, ServingLine | Same 0.03 proud rule for any face set on a frame |
| Z11 | Door frame headers/jambs coplanar with each other and with kit walls, 0.87 sq and up; Door_Server jamb vs WallLoA (14 pairs) | Rod Bay, Server, Cafe | DoorFrame_RodBayDoor, DoorFrame_Door_Server, DoorFrame_Door_Cafe (jamb vs CafeStair_WN_0), Checkpoint HeaderBand vs Jamb/Pilaster | LabRework DoorFrame_* | Frame parts get a 0.02 step at every joint. Jambs sit 0.05 off the wall face |
| Z12 | Lift gate frame Header/HeaderLip/Bumper/ChevronBand; HeaderLip vs Pilaster | Vault lift / Story_LiftDoor | (0,5,433) | Story_LiftDoor.GateFrame | Same as Z11 |
| Z13 | VaultLiftCar Kick/KickBand tops, Channel/MeshH, CagePost/KickBand; LiftCage vs Lift walls | VaultLift | (-109.7,-44.7,435) | VaultLiftCar, LabDress LiftCage | Bands 0.03 proud. Cage 0.05 off the shaft walls |
| Z14 | Shower partitions run into the Window_Quarters_1 hatch (jamb, kick, sill) | Quarters showers | (-180,-39,370..382) | LabRework Showers.Partition x3 vs Window_Quarters_1 Hatch | Stop the partitions 0.3 short of any window. The window frame wins |
| Z15 | Bunk posts/mattress pressed into wall devices and kit walls | Quarters dorms | x -179.4, several | LabRework Bunks Post/Mattress vs WallDevice Housing/Screen and the WallLo kit | Bunks keep 0.3 off walls, and devices skip bays that have bunks (see 8) |
| Z16 | Wall devices coplanar with the stair nosing / riser (devices placed inside stairs) | Server cat stair, ObsTower F0 | Server_CatStairA nosing; ObsTower_F0 Riser | LabPolish WallDevice Housing | No device on a bay that a stair flight crosses |
| Z17 | WallDevice GrilleBox vs Plate, devices overlapping | Quarters / VaultLift | (-130.7,-39.6,304.2), (-128,-39.5,303.6), (-60,-39.6,439.2) | LabPolish WallDevice | Device placer: reject a spot within 1.8 of another device on the same wall |
| Z18 | Flood head on a lens glow, 9 pairs, 0.03 gap | Core / Obs | (63.6,-1.0,380.3) | FloodHead vs LabLens_Glow_Lens | Glow lens sits 0.05 proud |
| Z19 | TowerDress Lid/Stripe (7), ObsTower_F0 BaseAngle/Stiffener, HoistBrake1 Housing/Band, VaultShaft Brake/MotorBed, CallPost/LiftCall, Svc_HubW Spoke/Hub, Hinge/Panel, KitchenWalls PassJamb/Wainscot, KickStrip vs Shelving, PitVent vs WallLoC, Core_FlightPitE_L0 vs EdgeGuards Post, Wing_SVPortSide vs Wing_WN, Window_DeconC2_1 Plank vs Hatch Sill (1.8 sq) | many | see the dump list (maps/Lab/preship/preship.json, own-own section) | as named | One rule for every builder: a child detail part is 0.02-0.05 proud of the face it sits on, never flush |

Class count: about 125 own or kit-vs-own visible pairs (79 own-own + 69 kit-vs-own, with overlap, plus the 12 my scan
added: Z1, Z6, Z8, Z14 and others). 56 kit H internals. 977 kit L/M internals (counted, not listed).

## 2. Gaps / bare slabs / bare walls

LAB_SKY reports no sky or void holes. Glass-to-frame: no gap found numerically. Spawn windows were not captured
(see NOT CHECKED). The bare-wall scan casts a ray from 2.5 studs out back to the wall and counts the face as bare
when the first hit is a LabShell face: **311 bare faces, about 89k sq**. 141 of those are core concrete walls,
which are bare by design. Real findings:

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| G1 | Bare slab above a door header / opening (A13 class) | Wing (decon stair opening) | (-40,-39.6,201.2), 328 sq | LabShell.Wing_WS_2 | Every opening with a wall above it gets the WallHi kit or a header bulkhead panel. Instances: G1-G12 |
| G2 | Same, above the cafe stair opening | Wing | (76,-37,272), 312 sq | Wing_WN_5 | Same |
| G3 | Same, Door_VaultLink | Server / VaultLift | (-80/-62,-27,453), 140 sq | VaultLift_WW_2, Server_WE_2 | Same |
| G4 | Same | Quarters | (-116,-28,394), 136 sq | Quarters_WN_2 | Same |
| G5 | Same, Door_Power | DeconHub | (-126/-128,-29.5,197.5), 72 sq | DeconHub_WE_2 | Same |
| G6 | Same, Door_Staff | DeconHub | (-117,-30.5,219), 68 sq | DeconHub_WN_2 | Same |
| G7 | Same, Door_Cafe | Cafe | (84,-28.5,304) | Cafe_WE_2 | Same |
| G8 | Same, Door_Server | Server | (118,-33,434/436) | Server_WS_8 | Same |
| G9 | Same | Cafe | (118,-24..-33,390) | Cafe_WN_2 | Same |
| G10 | Same, Door_PowerHall | HallA | (-124/-126,-28,266) | HallA_WE_2 | Same |
| G11 | Bare band above the cafe core viewport | Cafe | (84,-25.5,354) | Cafe_WE_5 | Same as G1 (viewport heads count as openings) |
| G12 | Bare band above the hall core viewport | Quarters hall | (-82,-27,354) | Quarters_WW_5 | Same |
| G13 | Obs tower outer walls facing the server room, completely bare: 928 + 488 + 256 + 252 + 252 + 232 sq. The biggest bare surface a player sees | Server room | (-42,-17.5,485) and around | ObsTower_WW_2, ObsTower_EHi, ObsTower_WS_2, WS_3, WW_0, NHi | Any shell wall seen from a room is dressed (WallLo + WallHi, or a cladding panel set). img: p1_server_obstower_up.jpg |
| G14 | Spawn vault end wall, 1332 sq | Antechamber | (0,-32,121) | LabShell.Ante_Vault | Same as G13 (verify in Play; partly hidden by the kit H bore) |
| G15 | Rod Bay walls 960 / 672 / 192 sq | Rod Bay | around (80,-30,445) | LabShell.RodBay_* | Same as G13 |
| G16 | Quarters north wall facing the VaultLift room, 672 + 432 sq | VaultLift room | z 394 | Quarters_WN_3, Quarters_WN_0 | Same as G13 |
| G17 | Decon hub line wall, 620 sq | DeconHub | (-104,-36,169) | Decon_HubLine_0 | Same as G13 |
| G18 | Lift shaft walls, 280-508 sq each, y 0..57 | Vault lift shaft | Lift_WN, Lift_WE, Lift_WW | LabShell.Lift_* | Shaft: rails + bands every 8 studs (a shaft is seen while riding) |
| G19 | Cafe stair walls: lower 436, WWlo 336, WN_0 264, WW_0 96 | CafeStair | x 70..82, z 272..306 | CafeStair_WE_0, _WWlo, _WN_0, _WW_0 | Stairs match the rooms they join (A15). Same panel set as the decon stair |
| G20 | Decon stair upper walls WWHi_0 392, WEHi_1 200, WS_0 200; DeconC1_WS_0 / WN_0 at the stair end 240 each; flight T0 front face 240 | DeconStair | (-40,-56.8,163) and the stair head | DeconStair_WWHi_0, _WEHi_1, _WS_0, DeconC1_WS_0, DeconC1_WN_0, DeconStair_Flight_T0 | Same as G19. Give the T0 riser front a kick plate |
| G21 | Shower and dorm partitions bare: ShowerS_0 524 + 432, ShowerW_3 284, ShowerW_0 192, DormE_3 upper 224 x 2, DormN_0 96 | Quarters | x -180..-150, z 300..390 | LabShell Quarters_Shower*, Quarters_Dorm* | Tile the shower walls (wainscot + tile band). Dorm partitions get a WallLoC run |
| G22 | Cafe east wall 404 sq; kitchen partitions KitE_0 360 / 312, KitS 116-140 | Cafe / kitchen | (84,-35,378.6) | Cafe_WE_6, Cafe_KitE_0, Cafe_KitS_* | Same as G13 |
| G23 | Obs room walls Obs_WE_0 / WW_0 280, Obs_WN_6 252 | Observatory | y 2..12 band | LabShell.Obs_* | Same as G13 |
| G24 | Kit stops under the ceiling and leaves a bare band where the ceiling meets the wall (B4 class) | Server (top band at y -4), Cafe (y -24.1) | whole perimeter | WallHi top vs room roof | Run WallHi up to the roof, or add a cornice strip. Check every room with a ceiling over 20 |
| G25 | Window_Quarters_2 VBack / VSide faces bare | Quarters | (-83.25,-41,306.6) | Window_Quarters_2 | Window reveal faces take the frame colour |

## 3. Core viewports

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| V1 | **Dark rectangle on the centre column** in the cafe viewport. It is the east restraint clamp arm seen end-on: a 52-stud black arm pointing straight down the viewport axis (yaw -90, z 354), so its end fills the column centre | Cafe | arm x 16..68, y -39.5, z 354 | LabDress.Z6.Clamp (the one at (41.3,-39.5,354)): BwDressLabKitClamp_C1 black + C0 | No clamp on a viewport axis: rotate the two axial clamps (yaw ±90) 15-20 deg, or swap the clamp set to yaw ±60 / ±120 so all 6 sit between the viewports. img: p1_vp_cafe_play_clamp_endon.jpg |
| V2 | The same black rectangle in the Quarters-hall viewport (mirror) | Quarters hall | arm x -68..-16, z 354 | LabDress.Z6.Clamp at (-41.3,-39.5,354) | Same as V1. img: p1_vp_hall_clamp_endon.jpg |
| V3 | **Lumpy dark shape at the top of the cafe viewport**: the Core_Flight36W stair flight underside (rows 1-4 of the ray map), plus RingBrace C0..C2 and the ColBand/Collar silhouettes over the column top | Cafe | x 47..62, y -28..-10, z 319..352 | LabShell.Core.Core_Flight36W_L0 (+ treads), LabDress RingBrace, ColBand, Core_Collar | Keep core flights out of the viewport sightline cones (move Flight36W/E 90 deg round the ring), or light their underside |
| V4 | Wing viewport: a wide dark band across the middle of the window. It is the -46 ring walkway deck seen from below | Specimen Wing | deck y -46.8, z 287..296 | LabShell.Core.Core_Ring0_24 (and its ring) | The tall Wing glass (y -66..-26) spans the -46 deck: split the window with a mullion/transom at the deck line, or light the deck underside so it reads as a walkway. img: p1_vp_wing_ringdeck_band.jpg |
| V5 | Server viewport: the upper third is a dark band (ring deck / Ring18 underside) above the console screens | Server | z 430, y about -30..-26 | LabShell.Core.Core_Ring18 / Core_Ring0 near z 380..400 | Same as V4. img: p1_vp_server_ringdeck_band.jpg |
| V6 | Viewport flicker: the liners, sill and side faces are coplanar with the room walls (Wing_SVPortSide vs Wing_WN in the dump), and Cafe_VPortSill fills the bottom rows | Wing, Cafe | Wing (z 277.7), Cafe (x 76.3) | LabPolish VPortLiners, Wing_SVPortSide, Cafe_VPortSill | Liners 0.05 proud of the wall, cut back 0.1 from the glass |

Class count: 6 (2 clamp end-on, 1 flight silhouette, 2 deck bands, 1 liner flicker).

## 4. Props with no player collision (Play walk test, pushing into each prop)

The ray test found 253 candidates. In the Play walk test, **these props stop the player**: Tank, TankBroken,
LabBench, Gurney, Crates, Lockers, Barricade, CafeTable(+Tipped), Chair, Counter, Vending, KitchenRange, Shelving,
PrepTable, Rack, RackOpen, Console.

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| C1 | Serving line: walked straight through (11 studs into a 3.4-deep box). It has 0 colliding parts | Cafe | (149,-46,353) | LabExtras.Z4.ServingLine | Every bumpable prop gets one invisible box Collider (PropColliders recipe) |
| C2 | Trolleys: walked 1.9 studs into the box (through the shelves) | Kitchen / Cafe | (135,-46,351), (134,-46,357), (94,-46,373) | LabExtras TrolleyGroup x3 | Same as C1 |
| C3 | Hazmat suit racks: walked through (2.6 into a 1.5-deep box) | Wing, Quarters, VaultLift | (-81,-66,205), (-160,-46,302), (-116,-46,458) | LabRework HazmatSuits x3 | Same as C1 |
| C4 | Shower partitions: CanCollide false, walked through | Quarters showers | (-177,-46,370/376/382) | LabRework Showers.Partition x3 | Partitions collide (they are walls) |
| C5 | Turbine cones: CanCollide false, 3x8x8 at body height | Power Station | (-142,-39,224), (-142,-39,278) | LabRework Turbine.Cone | Same as C1 (the walk test had no free side to approach from; numbers say CanCollide false) |
| C6 | Bunks: only the Frame slabs collide; the posts and ladders let you walk through the bunk ends | Quarters dorms | (-176,-45,318), (-152,-45,318) and every bunk | LabRework Bunks Post/Ladder | One collider box per bunk |
| C7 | ChairTipped: 1.0 into its box (the collider is smaller than the tipped mesh) | Cafe | (115,-46,303) | LabDress ChairTipped | Collider = the mesh bbox, minus 0.1 |

Class count: 7 types, 16 instances.

## 5. Props stuck in walls / floating / off the wall

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| P1 | Riser cabinets buried about 0.4 into the wall (of 0.83-0.94 depth) | DeconHub, DeconStair, VaultLift pit | (-106.4,-40.5,172.1), (-45.6,-36,175.8), (-106.8,-60.5,439.6) | LabPolish WallDevice Riser | Wall devices: back face flush to the kit face (the kit WallLo face, not the shell face). One offset fix in the placer |
| P2 | HoseCab buried 0.4 | DeconStair | (-34.5,-36,171) | WallDevice HoseCab | Same as P1 |
| P3 | Grille / Cabinet buried 0.4 | Quarters, VaultLift, Obs | (-72.8,-39.6,446.4), (-130.4,-39.6,354.9), (-127.6,-39.6,330.8), (-127.2,-59.6,400.4), (29.6,6.4,404.8), Cabinet (-29.6,6.4,408.2) | WallDevice Grille, Cabinet | Same as P1 |
| P4 | T3 console 1.07 into the wall | Server room | (0,-43.4,436.9) | LabDress Console vs WallHiPlain | Free-standing furniture keeps 0.2 off walls |
| P5 | Kitchen counter floats 0.95 off the wainscot (a visible gap behind it) | Kitchen | (131.4,-43,375.9) | LabDress Counter | Wall-backed furniture touches the wall (0.05) |
| P6 | Hazmat suit racks hang 0.41-0.62 off the wall | Wing, Quarters, VaultLift | as C3 | LabRework HazmatSuits | Same as P5 |
| P7 | Wall devices inside stair bays and behind bunks (see Z15, Z16) | Server, ObsTower F0, Quarters dorms | as Z15/Z16 | WallDevice | Placer skips bays behind stairs, bunks and lockers |

Clean (numbers): Can, Isolator, Plate, PullBox, Screen, Lockers, Vending, Shelving, all boards and plans. Free-standing
RackOpen x10, Consoles and Counter (-88.4,-43,386) are fine.

## 6. Repeats per room / identical neighbouring stretches

| # | Finding | Zone | Count | Instances | Fix rule |
|---|---|---|---|---|---|
| R1 | Red hose cabinets (read as extinguisher boxes) far over the 1-per-room rule: Power 4, Wing 4, Server 3, Quarters 3 | Power (-180,-41,212), (-180,-41,293), (-128,-41,210), (-126,-41,251); Wing (-57,-61,204), (-21,-61,270), (63,-61,270), (90,-61,235); Server (-11,-41,496), (-40,-41,436), (39,-41,436); Quarters (-131,-41,392), (-160,-41,300), (-104,-41,300) | 19 map-wide | LabPolish WallDevice HoseCab | At most 1 per room, max 6 map-wide |
| R2 | Device kinds map-wide: Can 66, Isolator 66, PullBox 64, Screen 54, Cabinet 44, Grille 41, Plate 38, Riser 38 (A16 says about 5 bays per kind) | all | 430 devices | LabPolish wallDevices | Cut the device count: 1 device in about 4 bays. Rotate through 9 kinds with no kind twice per room |
| R3 | Every WallLo bay uses the same 3 spot positions and heights: a uniform rhythm along each hall | all halls | 751 bays | LabPolish SPOTS | Randomise the spot per bay (2-4 options per bay type, some bays empty) |
| R4 | Identical neighbouring bays (same module + same device set): 392 pairs of 751 | Wing 107, Server 71, Quarters 54, Power 54, VaultLift 22, HallA 18, Cafe 15, ObsTower 11, DeconC1 9 | 392 | LabDress WallHi/WallHiPlain + WallLo runs | Never two identical neighbours: alternate WallHi/WallHiPlain variants and break runs every 2-3 bays with a pilaster, door, board or pipe drop |

## 7. Lights

HallTroffers: all centred, pass. 359 ceiling fixtures scanned.

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| L1 | Lamps clipping walls (lamp box crosses a wall face) | Antechamber | (9.5,-33,181.2), (10.4,-28.9,154.9), (-10.4,-28.9,177.1) | LabRed, LabRedLow | Lamp box stays 0.3 inside the room box |
| L2 | Same | Kitchen | (139,-38.5,359), (138.5,-39.1,377) | Z4 LabBackup | Same |
| L3 | Same; one straddles a partition | Quarters | (-112,-23.5,346), (-117,-57,401) (pit) | Z8 LabBackup | Same |
| L4 | Same | Power | (-178.6,-32,204), (-153,-8,232) | Z10 LabBackup, LabMain | Same |
| L5 | Same | Core / Obs / VaultLift | (2.6,-6.2,414.5), (-28,-6.2,407.8), (63.8,-1,327.6), (-63.8,-1,380.4), (11,8,458) | Z6, Z9 lamps | Same |
| L6 | Hall lights off the centre line (A rule: within 0.5) | Decon hub hall | (-98,-29.6,163.4) off 5.7; (-116,-29.6,174.2) off 0.9; (-116,-29.6,200.2) off 0.65 | Z2 LabMain | Snap hall lamps to the hall centre line |
| L7 | Same | HallA | (-117,-23.5,240) off 1.6; (-117,-23.5,280) off 2.1 | Z8 LabMain | Same |
| L8 | Same | Quarters | (-117,-20,420) off 3.8; (-94,-23.5,320/372) off 2.5 | Z8 LabMain | Same |
| L9 | Decon stair flight has no light along it; the whole flight ceiling is a flat dark slab | DeconStair | (-40,-50,180) | - | Each stair flight gets 2 lamps on its ceiling slope. img: p1_deconstair_up.jpg |

Class count: 14 clipping, 9 off-centre (hall-relevant ones only; the scan for non-hall rooms is noisy).

## 8. Wall-dressing parity

| # | Finding | Zone | Instances | Fix rule |
|---|---|---|---|---|
| W1 | Both stairs are bare shells (G19, G20) while their rooms are fully kitted | CafeStair, DeconStair | see G19/G20 | Stairs match the rooms they join |
| W2 | Shower/dorm partitions and the obs tower exterior are bare next to kitted walls | Quarters, Server | G13, G21 | Same as G13 |
| W3 | Devices on stair-side bays (stair-side boxes) | Server cat stairs, ObsTower F0 | Z16 | Placer skips bays a flight crosses |

## 9. Signs

| # | Finding | Zone | Status |
|---|---|---|---|
| S1 | "RESTRAINTS" / CONTAINMENT debug board text | map-wide | **Clean**: no TextLabel with RESTRAIN on the server or client at round 1, and the boards were removed in src/client/World/Lab.luau:103. Only the toast "RESTRAINT FAILURE" remains (it is HUD, fine) |
| S2 | Way-blade count | Decon / Wing | LAB_SIGNS 0. Way signs: Z2 1, Z3 1. Clean |
| S3 | YOU ARE HERE boards | DeconHub, Cafe | 2 boards, both readable (img: p1_plan_deconhub.jpg). Their Case/PlanBoard faces z-fight (Z9) |

## 10. Doors (Play: walk-through before buying, then buy all 7 and capture each doorway)

- **Before buying: 0 walk-throughs.** 9 doors x 6 approaches (both sides, 3 lateral offsets): none passed.
- **After buying** Decon, Wing, Cafe, Staff, PowerHall and VaultLink: seals CanCollide false, shutters retracted to
  0.24 above the header bottom (y -33.8 vs header -34.04). Nothing is left in those doorways. img: p1_door_*_open.jpg.

| # | Finding | Zone | Position | Instances | Fix rule |
|---|---|---|---|---|---|
| D1 | **Door_Server did not open when bought**: Seal still CanCollide true, shutter still down (y -46..-34) after DevPrompt ran Buy_Door_Server. The other 6 doors opened in the same run (100k points, 10M money, so not cost). It was fired 1.5 s after Door_Cafe (zone 4), so check for a sequence / cooldown / zone gate in the door buy for opens=5. Unconfirmed: re-test alone | Cafe -> Server | (118,-40,391) | Structure.Door_Server, Buyables.Buy_Door_Server (LabLayout.luau:1254) | Every door opens on its own buy. If a gate exists, the prompt must say why |
| D2 | Door_Staff uses LeafL/LeafR and stays as a side frame after the buy (fine visually, img: p1_door_staff_open.jpg) | DeconHub | (-117,-41,218) | Door_Staff | none |

## 11. Stairs (Play walk)

Decon stair up and down: reached. Cafe stair: down reached; up stalls 2.5 short of the goal at the top landing
(z 309.5, a wall or edge right at the head), but the player is on the upper floor. Server cat stairs A and B: reached.
Flights end at the floor heights (-66 to -46.5, -46 to -28, -28 to -10, -45.5 to -30).

| # | Finding | Position | Fix rule |
|---|---|---|---|
| T1 | Cafe stair head: the walk stops at z 309.5 instead of reaching 312 (the landing is short, or something blocks just past the top step) | (76,-43.3,309.5) | Landing at least 4 deep past the top tread, clear of the Door_Cafe frame |
| T2 | DeconStair_Flight top tread -46.54 vs floor -46 (0.54 step at the head) | (-40,-46.5,164) | Top tread flush with the floor |
| T3 | Stair walls are bare and do not match their rooms | G19, G20 | see W1 |

## 12. Anything else

- E1 Power Station (-142,-39,224/278): the turbine cones have no collision (C5), and their walls are partly bare (L4 lamps clip).
- E2 Bunks in front of wall devices (Z15): a device screen shows through the bunk posts.
- E3 The Edit-mode zfight gate counts only pairs whose colours differ. Z1 (same colour, same material, 72 sq) still
  flickers in-game because of different UV/material tiling, so the gate misses it.
