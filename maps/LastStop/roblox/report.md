# LastStop - Roblox export report

| Check | Value | Limit / target |
|---|---|---|
| Kit props | 138 | reuse: fewer unique meshes = less memory |
| Placed props | 333 (398 MeshParts) | under ~5k parts per area for phones |
| Static chunks | 9 | each <= 20000 tris, <= 2048 studs |
| Oversize faces -> Parts | 0 | sea / skirt planes |
| Total placed tris | 179,445 | hard budget 200,000 (--budget) |
| Largest prop | CoolerBank4_s3 (4681 tris) | <= 20000 per MeshPart |
| Footprint | x -79..172, z -95..120 | keep under 2,048 from origin for float precision comfort |
| Palette | LastStop_Palette.png | <= 1024 px |
| Placement checks | clip 0, float 0, water 0, falls 0, collision 0, buffer 0 | all 0 (clip, float, water, falls, collision, buffer) |

## Collision per prop

| Prop | Collision | Tris |
|---|---|---|
| ATM | box | 192 |
| AisleSign | none | 72 |
| Backbar_s4 | box | 1032 |
| Bags_s1 | hull | 307 |
| Bags_s2 | hull | 398 |
| Bags_s3 | hull | 232 |
| BoardedGlass_s1 | box | 358 |
| BoardedGlass_s2 | box | 358 |
| Bollard | hull | 68 |
| Booth_s1 | box | 632 |
| Canopy | precise | 1668 |
| Car_pickup_cream_1_w2_lod | box | 1610 |
| Car_pickup_red_12_w1_lod | box | 1604 |
| Car_pickup_red_13_w2 | box | 2218 |
| Car_pickup_yellow_4_w1_lod | box | 1604 |
| Car_pickup_yellow_9_w2_lod | box | 1610 |
| Car_sedan_blue_0_w1_lod | box | 1494 |
| Car_sedan_blue_11_w1 | box | 2090 |
| Car_sedan_cream_6_w1_lod | box | 1494 |
| Car_sedan_red_16_w2 | box | 2108 |
| Car_sedan_teal_14_w1 | box | 2094 |
| Car_sedan_teal_3_w2_lod | box | 1500 |
| Car_sedan_yellow_19_w2_lod | box | 1500 |
| Car_wagon_blue_10_w1_lod | box | 1494 |
| Car_wagon_blue_15_w2_lod | box | 1500 |
| Car_wagon_cream_12_w1 | box | 2086 |
| Car_wagon_red_7_w2_lod | box | 1500 |
| Car_wagon_teal_13_w2_lod | box | 1500 |
| Car_wagon_teal_18_w1_lod | box | 1494 |
| CaseStack_s1 | box | 816 |
| CaseStack_s2 | box | 816 |
| CeilGrid | none | 112 |
| CeilGrid_v001 | none | 130 |
| CeilGrid_v002 | none | 122 |
| Chainlink10 | box | 268 |
| Chainlink10_v001 | box | 268 |
| Chainlink14 | box | 316 |
| Chainlink6 | box | 220 |
| ChangeMachine | box | 144 |
| Checkout_s5 | box | 2608 |
| CigWall_s6 | box | 2854 |
| Coffee_s7 | box | 1288 |
| Compressor | box | 476 |
| Concession_s1 | box | 350 |
| ConvexMirror | none | 116 |
| Conveyor40 | box | 364 |
| CoolerBank4_s3 | box | 4729 |
| CoolerBank4_s4 | box | 4590 |
| Debris_s1 | box | 834 |
| Debris_s2 | box | 834 |
| Debris_s3 | box | 834 |
| DinerCounter_s3 | box | 1778 |
| DivingBoard | box | 130 |
| DoorSlab_metal | box | 178 |
| Drum_blue_1 | hull | 210 |
| Drum_red_2 | hull | 210 |
| Drum_teal_3 | hull | 210 |
| DryerStack_s1 | box | 374 |
| Dumpster_blue | box | 296 |
| Dumpster_teal | box | 296 |
| FallenGondola_s11 | precise | 1420 |
| FoldTable6 | box | 316 |
| FoldTable8 | box | 316 |
| Gondola2D_s1 | box | 3881 |
| Gondola2D_s2 | box | 3763 |
| Gondola2W_s5 | box | 1345 |
| Gondola2W_s6 | box | 1513 |
| Gondola2W_s9 | box | 921 |
| IceChest | box | 280 |
| Jersey10 | box | 30 |
| Jersey6 | box | 30 |
| Jukebox | box | 186 |
| LaundryCart | box | 248 |
| Lift_car | precise | 2844 |
| Lounger_s1 | box | 564 |
| Lounger_s2 | box | 564 |
| MopBucket | box | 276 |
| MotelUnit_0_open_s1 | box | 314 |
| MotelUnit_0_s0 | box | 378 |
| MotelUnit_0_s5 | box | 378 |
| MotelUnit_0_s6 | box | 378 |
| MotelUnit_1_s3 | box | 336 |
| MotelUnit_1_s4 | box | 336 |
| MotelUnit_1_s6 | box | 336 |
| MotelUnit_1_s7 | box | 336 |
| MotelUnit_1_s9 | box | 336 |
| NeonOwl | none | 720 |
| NewsRack | box | 424 |
| PayKiosk | box | 154 |
| Pendant | none | 110 |
| Pine_s0 | hull | 351 |
| Pine_s1 | hull | 351 |
| Pine_s2 | hull | 351 |
| Pine_s3 | hull | 351 |
| PoolLadder | none | 296 |
| Poster_s1 | none | 30 |
| Poster_s2 | none | 30 |
| Poster_s3 | none | 30 |
| Poster_s4 | none | 30 |
| Poster_s5 | none | 30 |
| PowerBox | box | 294 |
| PowerPole_s1 | hull | 260 |
| PricePylon | hull | 260 |
| PumpStation_s1 | box | 3512 |
| Rail11 | box | 452 |
| Rollup12_0 | box | 388 |
| ScreenGlow | none | 90 |
| ScreenTower | precise | 1822 |
| SemiWreck_s2 | box | 1016 |
| ShopLight_amber | none | 108 |
| ShopLight_tube | none | 108 |
| Slush | box | 574 |
| SpeakerPost | hull | 236 |
| Stain_s1 | none | 34 |
| Stain_s2 | none | 34 |
| Stair10 | precise | 1048 |
| Stair10_v001 | precise | 1048 |
| StreetLight | hull | 130 |
| Tires3_s5 | hull | 1036 |
| Tires4_s3 | hull | 1388 |
| ToolChest_s1 | box | 352 |
| ToolChest_s2 | box | 352 |
| Troffer | none | 92 |
| Troffer_dead | none | 82 |
| Troffer_hang | none | 116 |
| VacancySign | hull | 180 |
| VendPair | box | 402 |
| WashArch_brush | precise | 3220 |
| WashArch_dryer | precise | 520 |
| WashArch_mitter | precise | 912 |
| WashArch_spray | precise | 424 |
| Washer_s0 | box | 246 |
| Washer_s1 | box | 246 |
| WinFrame_diner | none | 183 |
| WinFrame_garage | none | 183 |
| WinFrame_motel | none | 183 |
| WinFrame_shop | none | 183 |
| Workbench_s2 | box | 612 |

## Where the triangles go (cut here first)

| Prop | Copies | Tris each | Placed tris | Share |
|---|---|---|---|---|
| PumpStation_s1 | 4 | 3512 | 14,048 | 8% |
| Chainlink10 | 34 | 268 | 9,112 | 5% |
| WashArch_brush | 2 | 3220 | 6,440 | 4% |
| SpeakerPost | 21 | 236 | 4,956 | 3% |
| Pine_s3 | 14 | 351 | 4,914 | 3% |
| CoolerBank4_s3 | 1 | 4729 | 4,729 | 3% |
| CoolerBank4_s4 | 1 | 4590 | 4,590 | 3% |
| Rail11 | 10 | 452 | 4,520 | 3% |
| Pine_s0 | 12 | 351 | 4,212 | 2% |
| Gondola2D_s1 | 1 | 3881 | 3,881 | 2% |
| Pine_s2 | 11 | 351 | 3,861 | 2% |
| Gondola2D_s2 | 1 | 3763 | 3,763 | 2% |

## Budget (ok)

- within budget: total <= 200000, prop <= 6000 (hero <= 20000), static <= 150000

## Warnings (3)

- note Stair10: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note Stair10_v001: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note StreetLight: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)

## Next steps

1. Studio: File > Import 3D > select every file in kit/ and static/ plus AxisProbe (Scale unit: studs; set pivot to scene origin; anchored; insert into ServerStorage, folder `LastStopKit`).
2. Insert `LastStopSetup.lua` as ModuleScript ServerStorage.LastStopSetup, run `LastStopKitPrep.lua` once in the command bar.
3. Orientation check with AxisProbe (references/roblox_pipeline.md); set `M.YAW_FIX`.
4. Command bar: `require(game.ServerStorage.LastStopSetup).Build(game.ServerStorage.LastStopKit, workspace)`, then `.ApplyLook()`.