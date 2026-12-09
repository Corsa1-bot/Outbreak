# Blackwell - Roblox export report

| Check | Value | Limit / target |
|---|---|---|
| Kit props | 298 | reuse: fewer unique meshes = less memory |
| Placed props | 497 (646 MeshParts) | under ~5k parts per area for phones |
| Static chunks | 447 | each <= 20000 tris, <= 2048 studs |
| Oversize faces -> Parts | 0 | sea / skirt planes |
| Total placed tris | 229,587 | hard budget 230,000 (--budget) |
| Largest prop | VaultDoor (1574 tris) | <= 20000 per MeshPart |
| Footprint | x -127..162, z -150..131 | keep under 2,048 from origin for float precision comfort |
| Palette | Blackwell_Palette.png | <= 1024 px |
| Placement checks | clip 0, float 0, water 0, falls 0, collision 0, buffer 0 | all 0 (clip, float, water, falls, collision, buffer) |

## Collision per prop

| Prop | Collision | Tris |
|---|---|---|
| Altar | box | 266 |
| Armchair_s0 | hull | 132 |
| Armchair_s8 | hull | 140 |
| AutopsyTable | box | 226 |
| AutopsyTable_v2 | box | 226 |
| AutopsyTable_v3 | box | 226 |
| AutopsyTable_v4 | box | 226 |
| BareBulb_s10 | none | 84 |
| BareBulb_s10_v2 | none | 84 |
| BareBulb_s11 | none | 84 |
| BareBulb_s12 | none | 84 |
| BareBulb_s13 | none | 84 |
| BareBulb_s14 | none | 84 |
| BareBulb_s15 | none | 84 |
| BareBulb_s16 | none | 84 |
| BareBulb_s17 | none | 84 |
| BareBulb_s18 | none | 84 |
| BareBulb_s2 | none | 84 |
| BareBulb_s3 | none | 84 |
| BareBulb_s5 | none | 84 |
| BareBulb_s6 | none | 84 |
| BareBulb_s7 | none | 84 |
| BareBulb_s8 | none | 84 |
| BareBulb_s8_v2 | none | 84 |
| BareBulb_s9 | none | 84 |
| BareBulb_s9_v2 | none | 84 |
| Barricade_s1 | box | 204 |
| BatteryLamp | box | 158 |
| BatteryLamp_v2 | box | 158 |
| BatteryLamp_v3 | box | 158 |
| BatteryLamp_v4 | box | 158 |
| BedsideCab_s1 | box | 160 |
| BedsideCab_s2 | box | 160 |
| BedsideCab_s2_v2 | box | 160 |
| Bench3_s0 | box | 472 |
| Bench3_s10 | box | 472 |
| Bench3_s5 | box | 472 |
| BentChair_s1 | hull | 220 |
| BentChair_s4 | hull | 220 |
| BentChair_s4_v2 | hull | 220 |
| BentChair_s6 | hull | 220 |
| BentChair_s7 | hull | 220 |
| BookSpill_s1 | box | 202 |
| Bookcase_s3 | box | 550 |
| Bookcase_s30 | box | 526 |
| Bookcase_s31 | box | 630 |
| Bookcase_s40 | box | 582 |
| Bookcase_s41 | box | 626 |
| Bookcase_s50 | box | 598 |
| Bookcase_s64 | box | 504 |
| Bookcase_s64_v2 | box | 502 |
| Bookcase_s67 | box | 544 |
| Bookcase_s67_v2 | box | 542 |
| Bucket_s1 | hull | 56 |
| Bucket_s1_v2 | hull | 56 |
| Bulkhead | none | 84 |
| Bulkhead_v2 | none | 84 |
| Bulkhead_v3 | none | 84 |
| CardCatalogue | box | 588 |
| CardCatalogue_v2 | box | 588 |
| CardTable_s0 | hull | 186 |
| CardTable_s1 | hull | 138 |
| CardTable_s4 | hull | 150 |
| CardTable_s6 | hull | 126 |
| CellDoor_s0 | box | 168 |
| CellDoor_s10 | box | 168 |
| CellDoor_s11 | box | 168 |
| CellGate10_s0 | precise | 262 |
| CellGate10_s1 | precise | 262 |
| CellGate10_s2 | precise | 262 |
| CellGate10_s6 | precise | 262 |
| CellGate10_s7 | precise | 262 |
| CellMattress_s0 | box | 46 |
| CellMattress_s1 | box | 46 |
| CellMattress_s2 | box | 46 |
| Colonnade30 | precise | 418 |
| CurtainScreen_s2 | box | 130 |
| DayTank | box | 109 |
| DeadTree_s10 | hull | 700 |
| DeadTree_s11 | hull | 588 |
| DeadTree_s12 | hull | 700 |
| DeadTree_s20 | hull | 476 |
| DeadTree_s21 | hull | 700 |
| DeadTree_s22 | hull | 476 |
| DeadTree_s3 | hull | 588 |
| DeadTree_s5 | hull | 700 |
| Desk_s1 | box | 330 |
| Desk_s4 | box | 330 |
| Desk_s5 | box | 342 |
| Desk_s7 | box | 342 |
| Desk_s9 | box | 354 |
| DispensaryCounter | box | 468 |
| DoorBoards_s0 | box | 444 |
| DrawerBank4x3 | box | 682 |
| DrivePillar | box | 178 |
| ECTCart | box | 264 |
| FilingCab4_s0 | box | 186 |
| FilingCab4_s0_v2 | box | 186 |
| FilingCab4_s4 | box | 186 |
| FilingCab4_s4_v2 | box | 186 |
| FilingCab4_s4_v3 | box | 186 |
| FilingCab4_s5 | box | 278 |
| FilingCab4_s7 | box | 186 |
| FilingCab4_s9 | box | 186 |
| Fireplace | box | 366 |
| Fireplace_v2 | box | 366 |
| Fountain | precise | 656 |
| FrontDesk | box | 618 |
| GasLamp | none | 120 |
| GasLamp_v2 | none | 120 |
| Gazebo | precise | 992 |
| Generator | box | 954 |
| Gravel52x6_s2 | none | 22 |
| Gravel99x6_s1 | none | 22 |
| Gurney_s9 | hull | 220 |
| Hedge26_s10 | hull | 244 |
| Hedge26_s11 | hull | 276 |
| Hedge26_s12 | hull | 276 |
| Hedge26_s31 | hull | 244 |
| Hedge26_s32 | hull | 244 |
| Hedge26_s9 | hull | 244 |
| Hedge9_s11 | hull | 136 |
| Hedge9_s13 | hull | 104 |
| Hedge9_s33 | hull | 104 |
| HydroPanel | box | 354 |
| HydroPanel_v2 | box | 354 |
| HydroTub_s1 | box | 86 |
| HydroTub_s3 | box | 336 |
| IVStand_s1 | hull | 144 |
| InstrTrolley_s0 | box | 242 |
| InstrTrolley_s1 | box | 242 |
| InstrTrolley_s8 | box | 242 |
| IronBed_s103 | hull | 382 |
| IronBed_s11 | hull | 370 |
| IronBed_s122 | hull | 382 |
| IronBed_s26 | hull | 382 |
| IronBed_s29 | hull | 382 |
| IronBed_s30 | hull | 382 |
| IronBed_s32 | hull | 382 |
| IronBed_s37 | hull | 382 |
| IronBed_s38 | hull | 370 |
| IronBed_s4 | hull | 370 |
| IronBed_s44 | hull | 370 |
| IronBed_s45 | hull | 382 |
| IronBed_s64 | hull | 382 |
| IronBed_s65 | hull | 370 |
| IronBed_s66 | hull | 370 |
| IronBed_s67 | hull | 370 |
| IronBed_s71 | hull | 370 |
| IronBed_s72 | hull | 382 |
| IronBed_s_42 | hull | 382 |
| IronBed_s_49 | hull | 382 |
| IronBed_s_61 | hull | 370 |
| IronBench_s0 | box | 196 |
| IronBench_s1 | box | 196 |
| IronBench_s2 | box | 196 |
| IronFence20_s0 | box | 304 |
| IronGate | precise | 512 |
| LaundryCart_s10 | hull | 236 |
| LaundryCart_s30 | hull | 236 |
| LaundryCart_s9 | hull | 236 |
| Leaves_E_3 | box | 96 |
| Leaves_N_5 | box | 96 |
| Leaves_S_0 | box | 96 |
| Leaves_S_11 | box | 96 |
| Leaves_S_4 | box | 96 |
| Leaves_W_1 | box | 96 |
| Leaves_W_2 | box | 96 |
| Lockers4_s2 | box | 292 |
| Lockers4_s2c | box | 388 |
| Lockers4_s9 | box | 340 |
| Lockers4_s9c | box | 388 |
| Lockers5_s110 | box | 424 |
| Lockers5_s118 | box | 376 |
| Mangle | box | 240 |
| MedCart_s2 | hull | 374 |
| NoticeBoard_s1 | box | 150 |
| NoticeBoard_s1_v2 | box | 150 |
| NursesStation | precise | 1256 |
| OldTV | box | 158 |
| OldTV_v2 | box | 158 |
| OperatingTable | box | 164 |
| Organ | precise | 1424 |
| Papers_s0 | box | 92 |
| Papers_s1 | box | 100 |
| Papers_s10 | box | 100 |
| Papers_s11 | box | 100 |
| Papers_s12 | box | 96 |
| Papers_s2 | box | 104 |
| Papers_s3 | box | 98 |
| Papers_s7 | box | 100 |
| Papers_s8 | box | 100 |
| Papers_s9 | box | 102 |
| PartsShelf_s0 | box | 400 |
| PartsShelf_s1 | box | 440 |
| PartsShelf_s30 | box | 428 |
| PartsShelf_s31 | box | 480 |
| PartsShelf_s4 | box | 388 |
| PartsShelf_s5 | box | 380 |
| Pegboard_s0 | none | 300 |
| PendantGlobe | none | 126 |
| PendantGlobe_v2 | none | 126 |
| PendantGlobe_v3 | none | 126 |
| PendantGlobe_v4 | none | 126 |
| PendantGlobe_v5 | none | 126 |
| PendantGlobe_v6 | none | 126 |
| Pew8_s0 | box | 90 |
| Pew8_s20 | box | 96 |
| PharmShelf_s_20 | box | 1413 |
| PharmShelf_s_30 | box | 1474 |
| Pigeonholes | box | 484 |
| PillSpill_s1 | none | 320 |
| PipeRun12_s0 | none | 256 |
| PipeRun12_s2 | none | 256 |
| PipeRun12_s4 | none | 256 |
| PipeRun12_s5 | none | 256 |
| PipeRun12_s6 | none | 256 |
| PipeRun12_s7 | none | 256 |
| PipeRun20_s6 | none | 304 |
| PipeRun22_s1 | none | 388 |
| PipeRun28_s25 | none | 392 |
| PipeRun32_s4 | none | 416 |
| PipeRun44_s5 | none | 528 |
| PipeRun60_s20 | none | 784 |
| PipeRun60_s21 | none | 784 |
| PipeRun60_s24 | none | 664 |
| Planks_s1 | none | 60 |
| PorchColumn14 | box | 96 |
| Portrait_s0 | none | 66 |
| Portrait_s11 | none | 66 |
| Portrait_s12 | none | 66 |
| Portrait_s13 | none | 66 |
| Portrait_s13_v2 | none | 66 |
| Portrait_s14 | none | 66 |
| Portrait_s15 | none | 66 |
| Portrait_s16 | none | 66 |
| Portrait_s2 | none | 66 |
| Portrait_s4 | none | 66 |
| Portrait_s5 | none | 66 |
| Portrait_s6 | none | 66 |
| Portrait_s7 | none | 66 |
| PrepTable_s1 | box | 112 |
| PrepTable_s2 | box | 112 |
| Radiator10 | box | 468 |
| Radiator10_v2 | box | 468 |
| Radiator10_v3 | box | 464 |
| Radiator10_v4 | box | 464 |
| RangeIsland | precise | 832 |
| Rubble_s11 | hull | 294 |
| Rubble_s14 | hull | 292 |
| Rubble_s30 | hull | 292 |
| Rubble_s31 | hull | 290 |
| Rubble_s32 | hull | 292 |
| Rubble_s4 | hull | 294 |
| Rubble_s7 | hull | 292 |
| Rubble_s9 | hull | 292 |
| Sconce | none | 68 |
| Sconce_v2 | none | 68 |
| Sconce_v3 | none | 68 |
| Sconce_v4 | none | 68 |
| ScrubSink2 | box | 196 |
| ScrubSink3 | box | 234 |
| ScrubSink3_v2 | box | 234 |
| SecurityGate10 | precise | 480 |
| SurgicalLamp | none | 362 |
| Switchboard | box | 1210 |
| TransformerCage | box | 898 |
| TreatCouch | box | 248 |
| TubeBatten_d0 | none | 84 |
| TubeBatten_d0_v10 | none | 84 |
| TubeBatten_d0_v2 | none | 84 |
| TubeBatten_d0_v3 | none | 84 |
| TubeBatten_d0_v4 | none | 84 |
| TubeBatten_d0_v5 | none | 84 |
| TubeBatten_d0_v6 | none | 84 |
| TubeBatten_d0_v7 | none | 84 |
| TubeBatten_d0_v8 | none | 84 |
| TubeBatten_d0_v9 | none | 84 |
| TubeBatten_d1 | none | 84 |
| TubeBatten_d1_v2 | none | 84 |
| TubeBatten_d1_v3 | none | 84 |
| TubeBatten_d1_v4 | none | 84 |
| TubeBatten_d1_v5 | none | 84 |
| TubeBatten_d1_v6 | none | 84 |
| TubeBatten_d1_v7 | none | 84 |
| Typewriter | hull | 422 |
| UprightPiano | box | 834 |
| VaultDoor | precise | 1574 |
| VaultPlinth | box | 136 |
| WallClock | box | 446 |
| Washer | box | 502 |
| Wheelchair_s1 | hull | 756 |
| Wheelchair_s3 | hull | 756 |
| Wheelchair_s5 | hull | 756 |
| WoodChair_s3 | hull | 100 |
| WoodChair_s5 | hull | 108 |
| WorkLight | none | 222 |
| Workbench | box | 354 |

## Where the triangles go (cut here first)

| Prop | Copies | Tris each | Placed tris | Share |
|---|---|---|---|---|
| Bench3_s0 | 6 | 472 | 2,832 | 1% |
| IronFence20_s0 | 8 | 304 | 2,432 | 1% |
| PendantGlobe | 15 | 126 | 1,890 | 1% |
| Bulkhead | 22 | 84 | 1,848 | 1% |
| VaultDoor | 1 | 1574 | 1,574 | 1% |
| Washer | 3 | 502 | 1,506 | 1% |
| FilingCab4_s9 | 8 | 186 | 1,488 | 1% |
| PharmShelf_s_30 | 1 | 1474 | 1,474 | 1% |
| Organ | 1 | 1424 | 1,424 | 1% |
| PharmShelf_s_20 | 1 | 1413 | 1,413 | 1% |
| WoodChair_s3 | 14 | 100 | 1,400 | 1% |
| DrawerBank4x3 | 2 | 682 | 1,364 | 1% |

## Budget (ok)

- within budget: total <= 230000, prop <= 6000 (hero <= 20000), static <= 150000

## Warnings (3)

- note Colonnade30: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note DrawerBank4x3: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note SecurityGate10: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)

## Next steps

1. Studio: File > Import 3D > select every file in kit/ and static/ plus AxisProbe (Scale unit: studs; set pivot to scene origin; anchored; insert into ServerStorage, folder `BlackwellKit`).
2. Insert `BlackwellSetup.lua` as ModuleScript ServerStorage.BlackwellSetup, run `BlackwellKitPrep.lua` once in the command bar.
3. Orientation check with AxisProbe (references/roblox_pipeline.md); set `M.YAW_FIX`.
4. Command bar: `require(game.ServerStorage.BlackwellSetup).Build(game.ServerStorage.BlackwellKit, workspace)`, then `.ApplyLook()`.