# Blackwell - Roblox export report

| Check | Value | Limit / target |
|---|---|---|
| Kit props | 219 | reuse: fewer unique meshes = less memory |
| Placed props | 402 (526 MeshParts) | under ~5k parts per area for phones |
| Static chunks | 272 | each <= 20000 tris, <= 2048 studs |
| Oversize faces -> Parts | 0 | sea / skirt planes |
| Total placed tris | 203,058 | hard budget 230,000 (--budget) |
| Largest prop | PipeRun172_s3 (2056 tris) | <= 20000 per MeshPart |
| Footprint | x -110..160, z -150..132 | keep under 2,048 from origin for float precision comfort |
| Palette | Blackwell_Palette.png | <= 1024 px |
| Placement checks | clip 0, float 0, water 0, falls 0, collision 0, buffer 0 | all 0 (clip, float, water, falls, collision, buffer) |

## Collision per prop

| Prop | Collision | Tris |
|---|---|---|
| Altar | box | 266 |
| Armchair_s10 | hull | 372 |
| Armchair_s3 | hull | 372 |
| Armchair_s7 | hull | 372 |
| Armchair_s8 | hull | 372 |
| AutopsyTable | box | 148 |
| BareBulb_s10 | none | 84 |
| BareBulb_s11 | none | 84 |
| BareBulb_s12 | none | 84 |
| BareBulb_s13 | none | 84 |
| BareBulb_s14 | none | 84 |
| BareBulb_s15 | none | 84 |
| BareBulb_s2 | none | 84 |
| BareBulb_s3 | none | 84 |
| BareBulb_s5 | none | 84 |
| BareBulb_s6 | none | 84 |
| BareBulb_s7 | none | 84 |
| BareBulb_s8 | none | 84 |
| BareBulb_s9 | none | 84 |
| BatteryLamp | box | 158 |
| Bench3_s0 | box | 472 |
| Bench3_s10 | box | 472 |
| Bench3_s27 | box | 472 |
| Bench3_s5 | box | 472 |
| BentChair_s21 | hull | 220 |
| BentChair_s31 | hull | 220 |
| BentChair_s41 | hull | 220 |
| BentChair_s7 | hull | 220 |
| Bookcase_s3 | box | 550 |
| Bookcase_s4 | box | 538 |
| Bookcase_s80 | box | 610 |
| Bookcase_s81 | box | 546 |
| Bookcase_s82 | box | 526 |
| Bookcase_s90 | box | 626 |
| Bookcase_s91 | box | 542 |
| Bookcase_s92 | box | 558 |
| Bookcase_s93 | box | 570 |
| Bookcase_s95 | box | 650 |
| Bucket_s20 | hull | 56 |
| Bulkhead | none | 84 |
| Bulkhead_v2 | none | 82 |
| Bulkhead_v3 | none | 84 |
| CageBay_s0 | precise | 624 |
| CageBay_s2 | precise | 624 |
| CardCatalogue | box | 588 |
| CardTable_s0 | hull | 186 |
| CardTable_s1 | hull | 138 |
| CardTable_s2 | hull | 114 |
| CardTable_s4 | hull | 150 |
| CellDoor_s0 | box | 388 |
| CellGate10_s0 | precise | 262 |
| CellGate10_s1 | precise | 262 |
| CellGate10_s2 | precise | 262 |
| CellGate10_s6 | precise | 262 |
| CellGate10_s7 | precise | 262 |
| CellMattress_s0 | box | 284 |
| Colonnade30 | precise | 418 |
| CurtainScreen_s31 | box | 130 |
| DayTank | box | 109 |
| DeadTree_s10 | hull | 700 |
| DeadTree_s11 | hull | 588 |
| DeadTree_s12 | hull | 700 |
| DeadTree_s20 | hull | 476 |
| DeadTree_s21 | hull | 700 |
| DeadTree_s22 | hull | 476 |
| DeadTree_s3 | hull | 588 |
| DeadTree_s5 | hull | 700 |
| DeskScreen | none | 452 |
| Desk_s21 | box | 330 |
| Desk_s31 | box | 318 |
| Desk_s41 | box | 354 |
| Desk_s7 | box | 342 |
| Desk_s9 | box | 354 |
| DoorBarricade7 | none | 1016 |
| DoorBarricade8 | none | 1016 |
| DoorBoards_s0 | box | 444 |
| DrawerBank4x3 | box | 682 |
| DrivePillar | box | 178 |
| ECTCart | box | 896 |
| FilingCab4_s33 | box | 186 |
| FilingCab4_s4 | box | 186 |
| FilingCab4_s60 | box | 186 |
| FilingCab4_s64 | box | 278 |
| FilingCab4_s65 | box | 186 |
| FilingCab4_s70 | box | 186 |
| FilingCab4_s71 | box | 186 |
| FilingCab4_s75 | box | 186 |
| FilingCab4_s76 | box | 278 |
| FilingCab4_s9 | box | 186 |
| Fireplace | box | 366 |
| Fountain | precise | 380 |
| FountainTop | none | 276 |
| FrontDesk | box | 214 |
| GasLamp | none | 120 |
| Gazebo | precise | 992 |
| Generator | box | 954 |
| GrandArch_c13 | none | 1206 |
| GrandArch_c14 | none | 1206 |
| GrandGate_L | box | 652 |
| GrandGate_R | box | 652 |
| Gravel52x6_s2 | none | 22 |
| Gravel89x6_s1 | none | 22 |
| Gurney_s12 | hull | 220 |
| Gurney_s9 | hull | 220 |
| Hedge10_s11 | hull | 148 |
| Hedge24_s10 | hull | 232 |
| Hedge24_s11 | hull | 264 |
| Hedge24_s31 | hull | 232 |
| Hedge24_s9 | hull | 232 |
| Hedge7_s13 | hull | 92 |
| Hedge7_s33 | hull | 92 |
| InstrTrolley_s0 | box | 242 |
| InstrTrolley_s1 | box | 242 |
| InstrTrolley_s8 | box | 242 |
| IronBed_s70 | hull | 370 |
| IronBed_s71 | hull | 382 |
| IronBed_s72 | hull | 370 |
| IronBed_s80 | hull | 370 |
| IronBed_s81 | hull | 370 |
| IronBench_s0 | box | 196 |
| IronBench_s1 | box | 196 |
| IronBench_s2 | box | 196 |
| IronBench_s3 | box | 196 |
| IronFence20_s0 | box | 304 |
| IronGate | precise | 512 |
| LaundryCart_s10 | hull | 236 |
| LaundryCart_s9 | hull | 236 |
| Leaves_S_0 | none | 96 |
| Lockers4_s2 | box | 292 |
| Lockers4_s2c | box | 388 |
| Lockers4_s9 | box | 340 |
| Mangle | box | 240 |
| MorgueScale | none | 88 |
| NoticeBoard_s1 | box | 150 |
| NoticeBoard_s2 | box | 150 |
| NoticeBoard_s4 | box | 150 |
| OldTV | box | 158 |
| OperatingTable | box | 164 |
| Organ | precise | 1424 |
| Papers_s0 | box | 92 |
| Papers_s1 | box | 100 |
| Papers_s10 | box | 100 |
| Papers_s11 | box | 100 |
| Papers_s12 | box | 96 |
| Papers_s17 | box | 104 |
| Papers_s19 | box | 102 |
| Papers_s2 | box | 104 |
| Papers_s3 | box | 98 |
| Papers_s31 | box | 96 |
| Papers_s33 | box | 98 |
| Papers_s41 | box | 102 |
| Papers_s7 | box | 100 |
| Papers_s9 | box | 102 |
| PartsShelf_s0 | box | 400 |
| PartsShelf_s1 | box | 440 |
| PartsShelf_s5 | box | 380 |
| PendantGlobe | none | 126 |
| PendantGlobe_v2 | none | 126 |
| PendantGlobe_v3 | none | 126 |
| PendantGlobe_v4 | none | 126 |
| PendantGlobe_v5 | none | 126 |
| Pew7_s0 | box | 90 |
| Pew7_s20 | box | 96 |
| Pigeonholes | box | 484 |
| PipeRun172_s3 | none | 2056 |
| PipeRun20_s6 | none | 304 |
| PipeRun30_s4 | none | 416 |
| PipeRun30_s7 | none | 496 |
| PipeRun40_s33 | none | 504 |
| PipeRun60_s20 | none | 784 |
| PipeRun60_s21 | none | 784 |
| PorchColumn14 | box | 96 |
| Portrait_s41 | none | 66 |
| Portrait_s43 | none | 66 |
| Portrait_s44 | none | 66 |
| Portrait_s46 | none | 66 |
| Radiator10 | box | 468 |
| Radiator10_v2 | box | 464 |
| Rubble_s30 | hull | 534 |
| Rubble_s31 | hull | 520 |
| Rubble_s32 | hull | 524 |
| Sconce | none | 68 |
| ScrubSink3 | box | 234 |
| SealHousing | box | 1038 |
| SealedDoor_s0 | none | 284 |
| SealedDoor_s1 | none | 284 |
| SealedDoor_s2 | none | 284 |
| SealedDoor_s3 | none | 284 |
| SubBWheel | box | 262 |
| SurgicalLamp | none | 362 |
| Switchboard | box | 1210 |
| TapeRecorder | box | 190 |
| TransformerCage | box | 898 |
| TreatCouch | box | 928 |
| TubeBatten_d0 | none | 84 |
| TubeBatten_d1 | none | 84 |
| UprightPiano | box | 980 |
| VaultDoor | precise | 1574 |
| VaultPlinth10 | box | 134 |
| WallClock | box | 446 |
| WallClock_v2 | box | 440 |
| Washer | box | 502 |
| Wheelchair_s1 | hull | 756 |
| Wheelchair_s11 | hull | 756 |
| Wheelchair_s31 | hull | 756 |
| Wheelchair_s8 | hull | 756 |
| WingPortal_14 | none | 132 |
| WingPortal_99 | none | 132 |
| WoodChair_s0 | hull | 300 |
| WoodChair_s1 | hull | 300 |
| WoodChair_s14 | hull | 300 |
| WoodChair_s2 | hull | 300 |
| WoodChair_s3 | hull | 300 |
| WoodChair_s33 | hull | 300 |
| WoodChair_s5 | hull | 300 |
| WoodChair_s5_v2 | hull | 298 |
| WoodChair_s6 | hull | 298 |
| WoodChair_s7 | hull | 298 |
| WorkLight | none | 222 |

## Where the triangles go (cut here first)

| Prop | Copies | Tris each | Placed tris | Share |
|---|---|---|---|---|
| Bench3_s0 | 7 | 472 | 3,304 | 2% |
| IronFence20_s0 | 8 | 304 | 2,432 | 1% |
| Switchboard | 2 | 1210 | 2,420 | 1% |
| PendantGlobe | 19 | 126 | 2,394 | 1% |
| Radiator10_v2 | 5 | 464 | 2,320 | 1% |
| Bulkhead | 26 | 84 | 2,184 | 1% |
| Bulkhead_v2 | 26 | 82 | 2,132 | 1% |
| PipeRun172_s3 | 1 | 2056 | 2,056 | 1% |
| DoorBarricade8 | 2 | 1016 | 2,032 | 1% |
| Radiator10 | 4 | 468 | 1,872 | 1% |
| TreatCouch | 2 | 928 | 1,856 | 1% |
| WingPortal_14 | 14 | 132 | 1,848 | 1% |

## Budget (ok)

- within budget: total <= 230000, prop <= 6000 (hero <= 20000), static <= 150000

## Warnings (6)

- note CageBay_s0: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note CageBay_s2: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note Colonnade30: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- DeskScreen: lowest point y=3.57 above its origin (floats when placed)
- note DrawerBank4x3: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- FountainTop: lowest point y=0.60 above its origin (floats when placed)

## Next steps

1. Studio: File > Import 3D > select every file in kit/ and static/ plus AxisProbe (Scale unit: studs; set pivot to scene origin; anchored; insert into ServerStorage, folder `BlackwellKit`).
2. Insert `BlackwellSetup.lua` as ModuleScript ServerStorage.BlackwellSetup, run `BlackwellKitPrep.lua` once in the command bar.
3. Orientation check with AxisProbe (references/roblox_pipeline.md); set `M.YAW_FIX`.
4. Command bar: `require(game.ServerStorage.BlackwellSetup).Build(game.ServerStorage.BlackwellKit, workspace)`, then `.ApplyLook()`.