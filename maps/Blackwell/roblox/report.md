# Blackwell - Roblox export report

| Check | Value | Limit / target |
|---|---|---|
| Kit props | 288 | reuse: fewer unique meshes = less memory |
| Placed props | 476 (624 MeshParts) | under ~5k parts per area for phones |
| Static chunks | 255 | each <= 20000 tris, <= 2048 studs |
| Oversize faces -> Parts | 0 | sea / skirt planes |
| Total placed tris | 210,534 | hard budget 230,000 (--budget) |
| Largest prop | VaultDoor (1574 tris) | <= 20000 per MeshPart |
| Footprint | x -110..162, z -150..131 | keep under 2,048 from origin for float precision comfort |
| Palette | Blackwell_Palette.png | <= 1024 px |
| Placement checks | clip 0, float 0, water 0, falls 0, collision 0, buffer 0 | all 0 (clip, float, water, falls, collision, buffer) |

## Collision per prop

| Prop | Collision | Tris |
|---|---|---|
| Altar | box | 266 |
| Armchair_s3 | hull | 140 |
| Armchair_s7 | hull | 132 |
| AutopsyTable | box | 226 |
| AutopsyTable_v2 | box | 226 |
| AutopsyTable_v3 | box | 226 |
| AutopsyTable_v4 | box | 226 |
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
| BatteryLamp_v2 | box | 158 |
| BatteryLamp_v3 | box | 158 |
| BatteryLamp_v4 | box | 158 |
| BedsideCab_s0 | box | 160 |
| BedsideCab_s8 | box | 160 |
| Bench3_s0 | box | 472 |
| Bench3_s10 | box | 472 |
| Bench3_s27 | box | 472 |
| Bench3_s5 | box | 472 |
| BentChair_s4 | hull | 220 |
| BentChair_s6 | hull | 220 |
| BentChair_s7 | hull | 220 |
| BentChair_s7_v2 | hull | 220 |
| BookSpill_s1 | box | 202 |
| Bookcase_s3 | box | 550 |
| Bookcase_s30 | box | 526 |
| Bookcase_s31 | box | 630 |
| Bookcase_s32 | box | 566 |
| Bookcase_s33 | box | 514 |
| Bookcase_s4 | box | 538 |
| Bookcase_s40 | box | 582 |
| Bookcase_s41 | box | 626 |
| Bookcase_s42 | box | 530 |
| Bookcase_s43 | box | 538 |
| Bookcase_s44 | box | 538 |
| Bookcase_s45 | box | 606 |
| Bookcase_s50 | box | 598 |
| Bookcase_s64 | box | 504 |
| Bookcase_s67 | box | 544 |
| Bucket_s20 | hull | 56 |
| Bulkhead | none | 84 |
| Bulkhead_v10 | none | 80 |
| Bulkhead_v2 | none | 84 |
| Bulkhead_v3 | none | 80 |
| Bulkhead_v4 | none | 80 |
| Bulkhead_v5 | none | 80 |
| Bulkhead_v6 | none | 84 |
| Bulkhead_v7 | none | 82 |
| Bulkhead_v8 | none | 82 |
| Bulkhead_v9 | none | 82 |
| CageBay_s0 | box | 624 |
| CageBay_s2 | box | 624 |
| CardCatalogue | box | 588 |
| CardTable_s0 | hull | 186 |
| CardTable_s1 | hull | 138 |
| CardTable_s2 | hull | 114 |
| CardTable_s4 | hull | 150 |
| CellDoor_s0 | box | 168 |
| CellGate10_s0 | precise | 262 |
| CellGate10_s1 | precise | 262 |
| CellGate10_s2 | precise | 262 |
| CellGate10_s6 | precise | 262 |
| CellGate10_s7 | precise | 262 |
| CellMattress_s0 | box | 46 |
| CellMattress_s1 | box | 46 |
| CellMattress_s2 | box | 46 |
| Colonnade30 | precise | 418 |
| CurtainScreen_s0 | box | 130 |
| CurtainScreen_s11 | box | 130 |
| CurtainScreen_s2 | box | 130 |
| CurtainScreen_s3 | box | 130 |
| CurtainScreen_s5 | box | 130 |
| CurtainScreen_s6 | box | 130 |
| CurtainScreen_s8 | box | 130 |
| CurtainScreen_s9 | box | 130 |
| DayTank | box | 109 |
| DayTank_v2 | box | 109 |
| DeadTree_s10 | hull | 700 |
| DeadTree_s11 | hull | 588 |
| DeadTree_s12 | hull | 700 |
| DeadTree_s20 | hull | 476 |
| DeadTree_s21 | hull | 700 |
| DeadTree_s22 | hull | 476 |
| DeadTree_s3 | hull | 588 |
| DeadTree_s5 | hull | 700 |
| Desk_s5 | box | 342 |
| Desk_s6 | box | 318 |
| Desk_s7 | box | 342 |
| Desk_s9 | box | 354 |
| DoorBoards_s0 | box | 444 |
| DrawerBank4x3 | box | 682 |
| DrivePillar | box | 178 |
| ECTCart | box | 264 |
| FilingCab4_s4 | box | 186 |
| FilingCab4_s4_v2 | box | 186 |
| FilingCab4_s9 | box | 186 |
| Fireplace | box | 366 |
| Fireplace_v2 | box | 366 |
| Fountain | precise | 656 |
| FrontDesk | box | 618 |
| GasLamp | none | 120 |
| GasLamp_v2 | none | 120 |
| Gazebo | precise | 992 |
| Generator | box | 954 |
| GrandArch_c13 | box | 1206 |
| GrandArch_c14 | box | 1206 |
| GrandGate_L | box | 652 |
| GrandGate_R | box | 652 |
| Gravel52x6_s2 | none | 22 |
| Gravel89x6_s1 | none | 22 |
| Gurney_s12 | hull | 220 |
| Gurney_s6 | hull | 220 |
| Gurney_s9 | hull | 220 |
| Hedge24_s10 | hull | 232 |
| Hedge24_s11 | hull | 264 |
| Hedge24_s12 | hull | 264 |
| Hedge24_s31 | hull | 232 |
| Hedge24_s32 | hull | 232 |
| Hedge24_s9 | hull | 232 |
| Hedge9_s11 | hull | 136 |
| Hedge9_s13 | hull | 104 |
| Hedge9_s33 | hull | 104 |
| IVStand_s1 | hull | 144 |
| InstrTrolley_s0 | box | 242 |
| InstrTrolley_s1 | box | 242 |
| InstrTrolley_s8 | box | 242 |
| IronBed_s39 | hull | 382 |
| IronBed_s41 | hull | 382 |
| IronBed_s42 | hull | 370 |
| IronBed_s44 | hull | 382 |
| IronBed_s45 | hull | 382 |
| IronBed_s47 | hull | 370 |
| IronBed_s48 | hull | 382 |
| IronBed_s50 | hull | 382 |
| IronBed_s51 | hull | 370 |
| IronBed_s53 | hull | 382 |
| IronBed_s54 | hull | 382 |
| IronBed_s56 | hull | 370 |
| IronBed_s59 | hull | 382 |
| IronBed_s60 | hull | 370 |
| IronBed_s62 | hull | 382 |
| IronBed_s63 | hull | 382 |
| IronBed_s65 | hull | 370 |
| IronBed_s66 | hull | 382 |
| IronBed_s68 | hull | 382 |
| IronBed_s69 | hull | 370 |
| IronBed_s70 | hull | 370 |
| IronBed_s71 | hull | 382 |
| IronBed_s72 | hull | 382 |
| IronBed_s72_v2 | hull | 370 |
| IronBed_s74 | hull | 370 |
| IronBed_s80 | hull | 370 |
| IronBed_s81 | hull | 370 |
| IronBed_s82 | hull | 370 |
| IronBench_s0 | box | 196 |
| IronBench_s1 | box | 196 |
| IronBench_s2 | box | 196 |
| IronBench_s3 | box | 196 |
| IronFence20_s0 | box | 304 |
| IronGate | precise | 512 |
| LaundryCart_s10 | hull | 236 |
| LaundryCart_s9 | hull | 236 |
| Leaves_E_4 | box | 96 |
| Leaves_E_9 | box | 96 |
| Leaves_N_5 | box | 96 |
| Leaves_N_7 | box | 96 |
| Leaves_S_0 | box | 96 |
| Leaves_S_10 | box | 96 |
| Leaves_W_1 | box | 96 |
| Leaves_W_2 | box | 96 |
| Lockers4_s2 | box | 292 |
| Lockers4_s2c | box | 388 |
| Lockers4_s9 | box | 340 |
| Mangle | box | 240 |
| MedCart_s3 | hull | 394 |
| NoticeBoard_s1 | box | 150 |
| NoticeBoard_s2 | box | 150 |
| NoticeBoard_s4 | box | 150 |
| NursesStation | precise | 1256 |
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
| Papers_s21 | box | 96 |
| Papers_s3 | box | 98 |
| Papers_s7 | box | 100 |
| Papers_s9 | box | 102 |
| PartsShelf_s0 | box | 400 |
| PartsShelf_s1 | box | 440 |
| PartsShelf_s5 | box | 380 |
| Pegboard_s0 | none | 300 |
| PendantGlobe | none | 126 |
| PendantGlobe_v2 | none | 126 |
| PendantGlobe_v3 | none | 126 |
| PendantGlobe_v4 | none | 126 |
| PendantGlobe_v5 | none | 126 |
| PendantGlobe_v6 | none | 126 |
| PendantGlobe_v7 | none | 126 |
| Pew8_s0 | box | 90 |
| Pew8_s20 | box | 96 |
| Pigeonholes | box | 484 |
| PipeRun12_s0 | none | 256 |
| PipeRun12_s2 | none | 256 |
| PipeRun12_s4 | none | 256 |
| PipeRun12_s5 | none | 256 |
| PipeRun20_s6 | none | 304 |
| PipeRun30_s4 | none | 416 |
| PipeRun30_s7 | none | 496 |
| PipeRun40_s33 | none | 504 |
| PipeRun60_s20 | none | 784 |
| PipeRun60_s21 | none | 784 |
| Planks_s1 | none | 60 |
| PorchColumn14 | box | 96 |
| Portrait_s0 | none | 66 |
| Portrait_s1 | none | 66 |
| Portrait_s11 | none | 66 |
| Portrait_s12 | none | 66 |
| Portrait_s2 | none | 66 |
| Portrait_s4 | none | 66 |
| Portrait_s5 | none | 66 |
| Portrait_s6 | none | 66 |
| Portrait_s7 | none | 66 |
| Portrait_s8 | none | 66 |
| Portrait_s9 | none | 66 |
| Radiator10 | box | 468 |
| Radiator10_v2 | box | 468 |
| Radiator10_v3 | box | 464 |
| Radiator10_v4 | box | 464 |
| Rubble_s14 | hull | 292 |
| Rubble_s30 | hull | 292 |
| Rubble_s31 | hull | 290 |
| Rubble_s32 | hull | 292 |
| Sconce | none | 68 |
| Sconce_v2 | none | 68 |
| Sconce_v3 | none | 68 |
| Sconce_v4 | none | 68 |
| ScrubSink3 | box | 234 |
| SurgicalLamp | none | 362 |
| Switchboard | box | 1210 |
| TransformerCage | box | 898 |
| TreatCouch | box | 248 |
| TubeBatten_d0 | none | 84 |
| TubeBatten_d0_v2 | none | 84 |
| TubeBatten_d0_v3 | none | 84 |
| TubeBatten_d0_v4 | none | 84 |
| TubeBatten_d0_v5 | none | 84 |
| TubeBatten_d1 | none | 84 |
| TubeBatten_d1_v2 | none | 84 |
| TubeBatten_d1_v3 | none | 84 |
| Typewriter | hull | 422 |
| UprightPiano | box | 832 |
| VaultDoor | precise | 1574 |
| VaultPlinth | box | 136 |
| WallClock | box | 446 |
| WallClock_v2 | box | 440 |
| Washer | box | 502 |
| Wheelchair_s1 | hull | 756 |
| Wheelchair_s11 | hull | 756 |
| Wheelchair_s5 | hull | 756 |
| Wheelchair_s8 | hull | 756 |
| Wheelchair_s9 | hull | 756 |
| WingPortal_14 | box | 132 |
| WingPortal_14_v2 | box | 132 |
| WingPortal_14_v3 | box | 132 |
| WingPortal_14_v4 | box | 132 |
| WingPortal_99 | box | 132 |
| WoodChair_s3 | hull | 100 |
| WoodChair_s5 | hull | 108 |
| WorkLight | none | 222 |
| Workbench | box | 354 |

## Where the triangles go (cut here first)

| Prop | Copies | Tris each | Placed tris | Share |
|---|---|---|---|---|
| Bench3_s0 | 11 | 472 | 5,192 | 2% |
| IronFence20_s0 | 8 | 304 | 2,432 | 1% |
| Switchboard | 2 | 1210 | 2,420 | 1% |
| PendantGlobe | 19 | 126 | 2,394 | 1% |
| Radiator10_v3 | 4 | 464 | 1,856 | 1% |
| TransformerCage | 2 | 898 | 1,796 | 1% |
| VaultDoor | 1 | 1574 | 1,574 | 1% |
| Bulkhead | 18 | 84 | 1,512 | 1% |
| Washer | 3 | 502 | 1,506 | 1% |
| WingPortal_14 | 11 | 132 | 1,452 | 1% |
| Organ | 1 | 1424 | 1,424 | 1% |
| Bench3_s10 | 3 | 472 | 1,416 | 1% |

## Budget (ok)

- within budget: total <= 230000, prop <= 6000 (hero <= 20000), static <= 150000

## Warnings (4)

- note CageBay_s0: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note CageBay_s2: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note Colonnade30: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note DrawerBank4x3: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)

## Next steps

1. Studio: File > Import 3D > select every file in kit/ and static/ plus AxisProbe (Scale unit: studs; set pivot to scene origin; anchored; insert into ServerStorage, folder `BlackwellKit`).
2. Insert `BlackwellSetup.lua` as ModuleScript ServerStorage.BlackwellSetup, run `BlackwellKitPrep.lua` once in the command bar.
3. Orientation check with AxisProbe (references/roblox_pipeline.md); set `M.YAW_FIX`.
4. Command bar: `require(game.ServerStorage.BlackwellSetup).Build(game.ServerStorage.BlackwellKit, workspace)`, then `.ApplyLook()`.