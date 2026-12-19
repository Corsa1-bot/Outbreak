# Map 3 THE LAB: whole-map review, pass 2 (after fix pass 1, commit 7983ab22) — 2026-12-19

Build: local Lab.rbxl (Studio cff48a56), rebuilt with LabFit. Read-only: no edits, no save. TestLock was cleared and
Play stopped at the end. Captures are in C:/Users/yaq/RobloxProjects/Outbreak-r2/screens/map3-pass2/ (`img:`).
Paths are under `Workspace.Map.Level1.Structure.`. Status: FIXED / PARTLY / NOT. **NEW** = caused or first found this pass.

## Gates

| gate | result |
|---|---|
| LAB_SIGNS | CLEAN 0 (way signs: Z2 1, Z3 1) |
| LAB_DOORLEAF | CLEAN 0 (10 openings) |
| LAB_PROPS | CLEAN 0 (246) |
| LAB_SKY | CLEAN (3974 pts) |
| LAB_DROPS | 3 cells, the known pit-niche artifact (±10..12,-67,280) |
| LAB_ROUTES | CLEAN, 66 legs ok. But see **N1**: wingW -> cafeStair is 888 studs (233 waypoints) for a 50-stud stair |
| devices / repeats (rep scan) | 52 devices. At most 1 hose cabinet per room (6 map-wide). No overlaps. 6 identical neighbouring bays of 652 |
| wall depth (wall scan) | 0 EMBED. 7 FLOAT (see 5) |
| lights (light scan) | 363 fixtures. All 12 CLIP hits are invisible 0.4 light holders (Transparency 1), not visible lamps |
| bare walls (bare scan) | 128 non-core faces, ~11.6k sq (pass 1 was ~25k+). 140 core faces are bare by design |
| face z-fight (own scan) | 768 visible non-mesh-box pairs, mostly at floor level and hidden. Kit mesh-box pairs (20258) are bbox artefacts, not counted |
| colliders vs openings | 745 invisible colliders. **0** inside any doorway or stair. Collider-vs-collider overlaps: only chairs tucked under tables (16, fine) |

## 1. Z-fight

The fixer's own dump count is 1337, with 970 LabDress kit-vs-kit fragments. I judged the leftovers at play distance
(4-6 studs). The worst 3 candidates, the pilaster-vs-WallLo joint, the DeconArch foot stripes and the decon stair
tread-vs-stringer, show no visible flicker in still captures (img: p2_zf_pilaster_wallLo.jpg, p2_zf_archfoot_stripes.jpg,
p2_deconstair.jpg). Several leftovers sit under floor level (y -46.5 / -66.5 / -0.48) and are hidden.

| # | pass-1 finding | status | measured now | fix |
|---|---|---|---|---|
| Z1 | HallA_Roof vs Quarters_Roof, 72 sq | **FIXED** | not in the scan | - |
| Z2-Z4 | Kit H spawn internals / Obs vs DeconC1_Roof / Ante leaf | FIXED (re-export) | mesh-bbox pairs only | - |
| Z5 | Floor stripes vs DeconArch feet | PARTLY | 8 left (fixer count). Not visible in close capture | Stop the stripes 0.1 short of each arch foot |
| Z6 | DeconStair_WELo/WWLo vs Wing_WS jambs, 16 sq x2 | PARTLY | 1 pair left: DeconStair_WWLo_0 vs Wing_WS_ 14 sq @(-34,-57,201.6) | Pull back 0.1 |
| Z7 | Stair flight panel infill/stile | FIXED | not in the scan | - |
| Z8 | ObsTower_NHi vs Server_WN_0 | FIXED | - | - |
| Z9 | YOU ARE HERE Case/PlanBoard | FIXED | - | - |
| Z11 | DoorFrame jambs / Checkpoint | PARTLY | Checkpoint HeaderBand/Jamb 1.6 sq @(-66,-33,186.2). HeaderBand vs WallHi 1.3. DoorFrame_Door_Wing Jamb vs WallHiPlain 1.3. DoorFrame_ObsStair Header vs WallHiPlain 4.7 sq (7 pairs) @(-50,-36,466.3) | 0.02 step rule |
| Z12 | Lift GateFrame Header/HeaderLip | NOT | 2.0 sq + Header/HeaderLip vs WallHiPlain 2.7 each @(0,10.1,432) | Same |
| Z13 | VaultLiftCar Kick/KickBand | NOT | 2.6 sq @(-109.7,-44.7,435) | Band 0.03 proud |
| Z14 | Window hatch on the shower wall | NOT | Hatch Jamb/Plate/Kick/PlateSill/TopRail vs Quarters_ShowerS_0, ~19 sq total @(-180,-41,363) | Hatch 0.05 off the wall face |
| Z18 | FloodHead vs Lens | PARTLY | 9 pairs, 4.3 sq, gap exactly 0.03 @(64.1,-1.0,328.1) | 0.05, not 0.03 |
| Z19 | KitchenWalls PassJamb/Wainscot | NOT | 1.4 sq @(144,-42,359.9) | 0.02 step |
| NZ1 **NEW** | New LabFit Clad rails coplanar with window hatches | NEW | Clad.RailTop vs Hatch.PlateSill 3.5 sq @(-99.7,-63.2,250). Clad.RailFoot vs Hatch.Plate 1.6 @(-122.2,-40.7,165.3). Clad.Stile vs WallLoA 1.4 @(-103.8,-43.6,153.1) | LabFit: cut cladding 0.1 around window hatches |
| NZ2 **NEW** | Decon stair tread ends vs the new stair Stringer | NEW (numeric) | 74 pairs, 81.6 sq @(-34,-46.5,163.5)… | Stringer 0.03 proud of the tread ends. Not visible in the still |
| NZ3 | Obs_NSill vs Obs_WN 49.8 sq, ObsTower_Floor vs Server_Floor 42.3, Wing_SVPortSill vs Wing_WN 24.3 | below floor level | y -0.48 / -46.5 / -66.5 | Hidden. No action |

## 2. Gaps / bare surfaces

| # | pass-1 | status | now | fix |
|---|---|---|---|---|
| G1 | Wing_WS_2 above the decon stair opening | **NOT** | 304 sq (was 328) @(-40,-39.6,201.2), facing into the stair (seen walking down) | Header panel set on the stair side too |
| G2 | Wing_WN_5 above the cafe stair opening | PARTLY | 88 sq (was 312) | finish the top band |
| G3 | Door_VaultLink headers | PARTLY | VaultLift_WW_2 64, Server_WE_2 64 (was 140) | finish |
| G4 | Quarters_WN_2 | PARTLY | 56 (was 136) | finish |
| G5-G10 | Other door headers | FIXED / under 50 sq | - | - |
| G11/G12 | Above the cafe / hall viewports | PARTLY | Cafe_WE_5 60. Quarters_WW_5 52 | finish |
| G13 | Obs tower walls facing the server room (2400 sq) | PARTLY | ObsTower_WW_2 132, EHi 140, WS_3 92 | OK at play distance |
| G14 | Ante_Vault 1332 sq | PARTLY | 416 sq @(0,-31,121) | One more panel bay each side |
| G15 | **RodBay walls 960 / 672 / 192** | **NOT** | RodBay_Wall1 960 @(74.5,-34,411.5) (in the Rod Bay), RodBay_Wall-1 672 (core side), 2 x 192 | Dress the Rod Bay inner walls. Largest bare wall left |
| G16 | Quarters_WN_3 / WN_0 | FIXED-ish | 92 / 116 | - |
| G17 | Decon_HubLine_0 620 | PARTLY | 140 | - |
| G18 | Lift shaft | PARTLY | Lift_WN_0 324, Lift_WE_0 120 | Rails/bands up the shaft |
| G19 | Cafe stair walls | PARTLY | CafeStair_WWlo_0 288 (y -66..-48, under the flight, x 82). CafeStair_WE_0 1512 faces the core and is inside the core wall thickness (likely hidden, verify). CafeStair_WN_0 72 | Clad the low west wall |
| G20 | Decon stair | PARTLY | DeconStair_Flight_T0 front 240 @(-40,-56.5,163). DeconC1_WN_0 240 @(-40,-36.5,199) (the end wall over the stair foot). DeconStair_WWHi_0 116 | Clad both end walls |
| G21 | Shower/dorm partitions | PARTLY | ShowerS_0 192+144, ShowerW_3 72. The tile band is in. The upper 12 studs of shower walls are plain dark (img: p2_showers.jpg) | Acceptable. Add one pipe run |
| G22 | Cafe/kitchen | PARTLY | Cafe_KitE_0 184+120, KitS_2/3 56-60 | Clad the kitchen partitions |
| G24 | Kit stops under the ceiling (top band) | PARTLY | Cafe walls y -24.1 bands 88-96 each (Cafe_WS_0, WW_0, WW_3). Server walls y -4/-5 (WS_0/2/3 92-108) | Cornice strip |
| G25 | Window_Quarters_2 VBack faces | **NOT** | 168 + 120 sq @(-66/-68,-40.5,306.6), faces into the core | Frame colour on the reveals |
| NG1 **NEW** | DeconHub_PowerGlass bare both faces 96+96 @(-127,-37.8,197.5) | NEW / check | if it is glass, fine | verify the material |

Panel-set look: where captured (decon, cafe stair, power, showers), the new panels read as framed panel bays (stiles
and rails), not plain slabs. The LabFit Clad on the cafe stair low walls (x 70.1 / 81.9, y -65.5..-51.5) is a run of
0.9-tall stepped strips with 0.4 stiles. It sits mostly behind the stair wainscot, so it is not visible in
p2_cafestair_up.jpg. No panel-vs-kit flicker was seen.

## 3. Core viewports

| # | pass-1 | status | now | fix |
|---|---|---|---|---|
| V1 | Cafe: clamp end-on black rectangle | **FIXED** | clamps at 45/105/165/… yaw; no clamp on the x axis (img: p2_vp_cafe.jpg) | - |
| V2 | Hall: mirror clamp | **FIXED** | same | - |
| V3 | Lumpy dark shape at the column top (cafe) | PARTLY | Flight36 moved out. The dark shapes left in the column are the **Giant** (client `LabCoreFX.Giant`) and the far core wall seen through the 0.7-transparent ColPanes: rays at the shape pass the panes and hit Core_Wall_53/54/55 at x -70, and one goes out through the hall viewport to Quarters_DormE_6 | Design call: rim-light the Giant, or give the column an inner glow volume so the far wall does not read through |
| V4 | Wing: ring deck band | **NOT** | Transom added at -46.4 (Wing_SVPortTransom46, 1.6 tall), but the band is still ~100 px high: Core_Ring0_23/24 underside (y -46.8, z 283-296), seen from below (img: p2_vp_wing_deckband.jpg) | Light the deck underside (strip lights / emissive edge), or lower the Wing glass head to -48 so the deck is above it |
| V5 | Server: Ring18 band | PARTLY | Server_VPortTransom28 added. Not re-captured (server room too dark) | as V4 |
| V6 | Viewport liners / sill | FIXED except Wing_SVPortSill vs Wing_WN 24 sq | at y -66.5, under the floor | - |

## 4. Collision (Play walk tests)

| # | pass-1 | status | measured |
|---|---|---|---|
| C1 | Serving line | **FIXED** | stops at z 351.0 / 355.2 (box 351.3-354.7) |
| C2 | Trolleys | **FIXED** | collider rays hit at z 371.6-372.7. The player slides round the yawed collider |
| C3 | Hazmat racks | **FIXED** | stops 0.3 from the face |
| C4 | Shower partitions | **FIXED** | stops at 369.4 (partition at 370) |
| C5 | Turbine cones | **FIXED** | stops at x -139.6 |
| C6 | Bunks | not re-tested (aisle test only) | - |
| C7 | ChairTipped | not re-tested | - |
| spawn (LabZ1, first time) | kit H meshes have no own collision (cc0). 20 Z1Colliders | **PASS** | Airlock walls stop at ±10.5 (walls ±11). Bay walls ±23.5 (±24). Obs W -24. WallB stops at 180.5 (wall 179). Bench at z 146 stops. Obs glass/console row at x 11-14 z 187 (ObsC8 knee-height ray hits): walked to 13.2, so check the console end there |

## 5. Props in walls / floating

| # | pass-1 | status | now |
|---|---|---|---|
| P1-P3 | Risers / HoseCab / Grille / Cabinet embedded 0.4 | **FIXED** | 0 EMBED |
| P4 | T3 console 1.07 into the wall | **FIXED** | - |
| P5 | Kitchen counter 0.95 off | **FIXED** | - |
| P6 | Hazmat 0.4-0.6 off | **FIXED** | - |
| NP1 **NEW** | Lockers 0.51 off the wall x3 (gap visible from the side) | NEW | (-124.2,-42.4,174) WallLoE; (-150,-42.4,301.8) and (-142,-42.4,301.8) WallLoC. (-134,-42.4,458.5) 0.20 |
| NP2 **NEW** | Vending 0.99 off (min 0.05, max 1.26: skewed to the wall) | NEW | (95,-42,387.1) vs Z4 WallLoD |
| NP3 **NEW** | Catwalk console 0.58 off | NEW | (20.2,-27.4,493.2) vs Z5 WallHiPlain |
| NP4 | Shelving 0.22 off; PowerBox 0.20 (min -0.42) | minor | (-160,-42.5,192.1); (-178.1,-39.8,251.3) |

Likely cause of NP1-NP3: the kit L/M re-export nudged the WallLo/WallHi faces about 0.5 inward, and furniture placed
against the old face now floats. Fix by class: snap wall-backed furniture to the kit face after LabFit.

## 6. Repeats

| # | pass-1 | status | now |
|---|---|---|---|
| R1 | 19 hose cabinets | **FIXED** | 6, 1 per room (Wing, ServerHall, ObsTower, Power, VaultLink, Cafe) |
| R2 | 430 devices | **FIXED** | 52. Wing has 8 kinds, 1 each; Power 6; Server 6 |
| R3 | Same 3 spots every bay | FIXED (by count) | - |
| R4 | 392 identical neighbours | **FIXED** | 6 (WallHiPlain pairs: Wing (-26,-46,203), Quarters (-82,-36,374)/(-82,-26,385), DeconU1 (-98,-36,153), DeconC1 (-85,-36,197), ObsTower (-44,-6,478)) |

## 7. Lights

| # | pass-1 | status | now |
|---|---|---|---|
| L1-L5 | Lamps clipping walls | **FIXED for visible lamps** | The 12 remaining CLIP hits are all invisible 0.4 light holders (Transparency 1) 0.07-0.2 into a wall. Not visible, but a light inside a wall can light the next room: (10.4,-28.9,154.9), (-10.4,-28.9,177.1), (139,-38.5,359), (138.3,-39.1,377), (-112,-23.5,346), (-117,-57,400.9), (-153,-8,232), (2.6,-6.2,414.5), (-28,-6.2,407.8), (64.3,-1,328), (-64.3,-1,380), (12,-27,147) NEW |
| L6-L8 | Hall lights off centre | **FIXED** | troffers at x -98 / -116 / -117 = zone centres. My pass-1 "off" values were the scan's span noise |
| L9 | Unlit stairs | **FIXED** | cafe stair: fixture (76,-25.4,294.7) + troffer (76,-27.3,299.4); decon likewise |

## 8. Wall parity

The stairs now have the X-braced panel walls, diamond-plate wainscot and handrail (img: p2_cafestair_up.jpg,
p2_deconstair.jpg): FIXED. Devices are no longer in stair bays: FIXED.

## 9. Signs

Clean (LAB_SIGNS 0; no RESTRAINTS text).

## 10. Doors

With backup power (DevLab=power) all 7 bought doors open: seals off, shutters at -33.8. D1 confirmed not a bug.
Walking through all 7 opened doorways both ways at 3 lateral offsets: all passable. **NEW note:** Door_Cafe is now at
z 313, not 304 (moved with the 14-deep landing); the Buy prompt moved with it, (80.5,-41.5,313).

## 11. Stairs and routes

| # | finding | status |
|---|---|---|
| T1 | Cafe stair landing | FIXED: CafeStair_Top 14 deep (z 306-320) |
| T2 | Decon top tread 0.54 step | NOT (T0 top -46.54) |
| **N1 NEW / HIGH** | **Cafe stair has no navmesh across z 293-296**: PathfindingService NoPath from (76,-66,268) to (76,-46,312) in Play (Server), and in Edit the route goes 886 studs round the whole map. Any agent size (r 0.5-1.8, h 2-5) fails between z 293.5 and z 296.4; each half paths fine. No collider, roof or modifier is in the band. The visible treads are LabPolish (CanCollide false) and the collision treads LabShell CafeStair_Flight_T* are invisible, regular 0.54 x 0.92. Zombies from the Wing cannot climb the cafe stair. LAB_ROUTES still says ok because it only checks success | Open Studio's navmesh view on the stair. Check for a navmesh tile seam / steep-slope cut at T24-T26, for example by replacing the 37 stepped blocks with one wedge ramp collider (invisible) under the visible treads. Make lab_routes fail a leg longer than 3x its straight distance |
| core flights moved | ring0 -> ring18 -> ring36 -> lever18 all route ok. foot18 -> ring18 58 | OK |

## 12. Capture tour (one shot per zone, judged as a player)

| zone | img | verdict |
|---|---|---|
| Antechamber / spawn | p2_spawn.jpg, p2_spawn_obsglass_joints.jpg | Good. Glass joints are framed by mullions, no gaps. Heavy fog |
| Decon | p2_decon_c1.jpg | Good |
| Specimen Wing | p2_vp_wing_deckband.jpg | The viewport is still cut by the dark deck band (V4) |
| Cafeteria + cafe stair | p2_cafe.jpg, p2_cafestair_up.jpg, p2_vp_cafe.jpg | Very dark at round 1; YOU ARE HERE readable. Stair walls good |
| Server room | p2_server_tower.jpg | Too dark to judge on the backup-power state (NOT CHECKED visually) |
| Core ring / Rod Bay | p2_core_ring0.jpg | Strong. The Rod Bay inner walls are still bare (G15, numeric) |
| Observatory | p2_obs.jpg | Large empty floor: 3 consoles along the glass and nothing else in a 60x34 room. **NEW (look): plain/empty**. Add 2-3 props (desk cluster, cabinets, a map table) |
| Quarters + showers + lockers | p2_showers.jpg, p2_lockers.jpg | Showers much better. Lockers float (NP1) |
| Power Station | p2_power.jpg | Good. A teal translucent sheet near the ceiling (upper left), not ray-hittable (CanQuery off). Probably the turbine stack / FX. Verify it is intended |
| Vault lift + pit | p2_vaultlift.jpg | Good |
