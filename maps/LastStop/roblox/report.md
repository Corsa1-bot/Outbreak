# LastStop - Roblox export report

| Check | Value | Limit / target |
|---|---|---|
| Kit props | 173 | reuse: fewer unique meshes = less memory |
| Placed props | 432 (530 MeshParts) | under ~5k parts per area for phones |
| Static chunks | 8 | each <= 20000 tris, <= 2048 studs |
| Oversize faces -> Parts | 0 | sea / skirt planes |
| Total placed tris | 198,485 | hard budget 200,000 (--budget) |
| Largest prop | Gondola2D_s2 (4883 tris) | <= 20000 per MeshPart |
| Footprint | x -92..173, z -95..120 | keep under 2,048 from origin for float precision comfort |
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
| BarrierBrace | none | 54 |
| Barrier_s10 | precise | 742 |
| Barrier_s10_v001 | precise | 718 |
| Barrier_s10_v002 | precise | 718 |
| BoardedGlass_s1 | box | 358 |
| BoardedGlass_s2 | box | 358 |
| Booth_s1 | box | 632 |
| Canopy | precise | 1668 |
| Car_pickup_cream_1_w2_lod | box | 1486 |
| Car_pickup_red_12_w1_lod | box | 1480 |
| Car_pickup_red_13_w2_lod | box | 1486 |
| Car_pickup_yellow_4_w1_lod | box | 1480 |
| Car_pickup_yellow_9_w2_lod | box | 1486 |
| Car_sedan_blue_0_w1_lod | box | 1370 |
| Car_sedan_blue_11_w1_lod | box | 1370 |
| Car_sedan_cream_16_w1_lod | box | 1370 |
| Car_sedan_red_16_w2_lod | box | 1376 |
| Car_sedan_teal_14_w1 | box | 2737 |
| Car_sedan_teal_3_w2_lod | box | 1376 |
| Car_sedan_yellow_19_w2_lod | box | 1376 |
| Car_wagon_blue_10_w1_lod | box | 1370 |
| Car_wagon_blue_15_w2_lod | box | 1376 |
| Car_wagon_cream_12_w1_lod | box | 1370 |
| Car_wagon_red_7_w2_lod | box | 1376 |
| Car_wagon_teal_18_w1_lod | box | 1370 |
| CeilGrid | none | 112 |
| CeilGrid_v001 | none | 130 |
| CeilGrid_v002 | none | 122 |
| Chainlink10 | box | 228 |
| Chainlink12 | box | 244 |
| Chainlink3 | box | 164 |
| Chainlink4 | box | 164 |
| Chainlink6 | box | 196 |
| Chainlink6_v001 | box | 196 |
| Chainlink7 | box | 196 |
| ChangeMachine | box | 144 |
| Checkout_s5 | box | 2608 |
| CigWall_s6 | box | 2854 |
| Clipboard_s1 | none | 148 |
| Clipboard_s2 | none | 148 |
| Coffee_s7 | box | 1288 |
| Compressor | precise | 2708 |
| Concession_s1 | precise | 2548 |
| Condiments | box | 428 |
| Cone_s1 | hull | 132 |
| ConvexMirror | none | 116 |
| Conveyor40 | box | 364 |
| CoolerBank4_s3 | box | 4297 |
| CoolerBank4_s4 | box | 5355 |
| Debris_s1 | box | 834 |
| Debris_s2 | box | 834 |
| Debris_s3 | box | 834 |
| DinerCounter_s3 | box | 1778 |
| DivingBoard | box | 130 |
| DoorFrame8 | none | 210 |
| DoorPanel_metal_L | box | 482 |
| DoorPanel_metal_R | box | 482 |
| Drum_blue_1 | hull | 210 |
| Drum_red_2 | hull | 210 |
| Drum_teal_3 | hull | 210 |
| DryerStack_s1 | box | 374 |
| Dumpster_blue | box | 1016 |
| Dumpster_teal | box | 1016 |
| FallenGondola_s11 | precise | 2187 |
| Flyers_s2 | none | 176 |
| Flyers_s3 | none | 132 |
| Flyers_s4 | none | 220 |
| Flyers_s5 | none | 176 |
| FoldTable8 | box | 316 |
| Gondola2D_s1 | box | 5298 |
| Gondola2D_s2 | box | 5539 |
| Gondola2W_s5 | box | 2716 |
| Gondola2W_s6 | box | 2348 |
| Gondola2W_s9 | box | 1830 |
| IceChest | box | 280 |
| Jersey6 | box | 30 |
| Jukebox | box | 186 |
| LaundryCart | box | 248 |
| Lift_car | precise | 2112 |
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
| Pane40_40_s4 | box | 14 |
| Pane46_55_s3 | box | 14 |
| ParkLine16 | none | 2 |
| PayKiosk | box | 154 |
| Pendant | none | 110 |
| Picnic_s1 | hull | 532 |
| Pine_s0 | hull | 231 |
| Pine_s1 | hull | 231 |
| Pine_s2 | hull | 231 |
| Pine_s3 | hull | 231 |
| PoolLadder | none | 296 |
| Poster_s1 | none | 80 |
| Poster_s2 | none | 80 |
| Poster_s3 | none | 78 |
| Poster_s4 | none | 80 |
| Poster_s5 | none | 80 |
| PowerBox | precise | 2118 |
| PowerPole_s1 | hull | 260 |
| PricePylon | hull | 260 |
| PumpStation_s1 | box | 3224 |
| Rail11 | box | 452 |
| Rail2 | box | 180 |
| Rail5 | box | 252 |
| Rollup12_0 | box | 834 |
| Sawhorse_s1 | box | 536 |
| Sawhorse_s2 | box | 536 |
| ScreenGlow | none | 90 |
| ScreenTower | precise | 1822 |
| SemiWreck_s2 | box | 1016 |
| Shards_s2 | none | 100 |
| Shelving_s3 | precise | 1354 |
| Shipper_s1 | hull | 2532 |
| Shipper_s2 | hull | 584 |
| ShopLight_amber | none | 108 |
| ShopLight_tube | none | 108 |
| Slush | box | 574 |
| SpeakerPost | hull | 186 |
| Spill_s1 | none | 747 |
| Spill_s2 | none | 594 |
| Spill_s3 | none | 489 |
| Spool_s1 | hull | 606 |
| Spool_s2 | hull | 606 |
| Stain_s1 | none | 34 |
| Stain_s2 | none | 34 |
| Stair10 | precise | 1048 |
| Stair10_v001 | precise | 1048 |
| StreetLight | hull | 130 |
| Tape16 | none | 40 |
| Tires3_s5 | hull | 1036 |
| Tires4_s3 | hull | 1388 |
| ToolChest_s1 | box | 352 |
| ToolChest_s2 | box | 352 |
| TrashCan_s1 | hull | 888 |
| Troffer | none | 92 |
| Troffer_dead | none | 82 |
| Troffer_hang | none | 116 |
| VacancySign | hull | 180 |
| VendPair | box | 402 |
| WashArch_brush | precise | 2140 |
| WashArch_dryer | precise | 520 |
| WashArch_mitter | none | 660 |
| WashArch_spray | precise | 424 |
| Washer_s0 | box | 246 |
| Washer_s1 | box | 246 |
| WheelStop5 | box | 14 |
| WheelieBin_blue_1 | hull | 612 |
| WheelieBin_red_3 | hull | 612 |
| WheelieBin_teal_0 | hull | 612 |
| WheelieBin_teal_2 | hull | 612 |
| WinFrame_diner | none | 194 |
| WinFrame_garage | none | 194 |
| WinFrame_motel | none | 194 |
| WinFrame_shop | none | 194 |
| Workbench_s2 | box | 612 |

## Where the triangles go (cut here first)

| Prop | Copies | Tris each | Placed tris | Share |
|---|---|---|---|---|
| PumpStation_s1 | 4 | 3224 | 12,896 | 6% |
| Chainlink10 | 44 | 228 | 10,032 | 5% |
| Gondola2D_s2 | 1 | 5539 | 5,539 | 3% |
| CoolerBank4_s4 | 1 | 5355 | 5,355 | 3% |
| Gondola2D_s1 | 1 | 5298 | 5,298 | 3% |
| CoolerBank4_s3 | 1 | 4297 | 4,297 | 2% |
| WashArch_brush | 2 | 2140 | 4,280 | 2% |
| Rail11 | 7 | 452 | 3,164 | 2% |
| CeilGrid | 27 | 112 | 3,024 | 2% |
| Barrier_s10_v001 | 4 | 718 | 2,872 | 1% |
| CigWall_s6 | 1 | 2854 | 2,854 | 1% |
| Car_sedan_teal_14_w1 | 1 | 2737 | 2,737 | 1% |

## Over-detailed for their size (> 600 tris per stud; players do not see that detail)

- Shipper_s1: 2532 tris for 3.8 studs

## Budget (ok)

- within budget: total <= 200000, prop <= 6000 (hero <= 20000), static <= 150000

## Warnings (5)

- Flyers_s3: lowest point y=0.73 above its origin (floats when placed)
- note Stair10: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note Stair10_v001: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note StreetLight: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- Tape16: lowest point y=1.58 above its origin (floats when placed)

## Next steps

1. Studio: File > Import 3D > select every file in kit/ and static/ plus AxisProbe (Scale unit: studs; set pivot to scene origin; anchored; insert into ServerStorage, folder `LastStopKit`).
2. Insert `LastStopSetup.lua` as ModuleScript ServerStorage.LastStopSetup, run `LastStopKitPrep.lua` once in the command bar.
3. Orientation check with AxisProbe (references/roblox_pipeline.md); set `M.YAW_FIX`.
4. Command bar: `require(game.ServerStorage.LastStopSetup).Build(game.ServerStorage.LastStopKit, workspace)`, then `.ApplyLook()`.