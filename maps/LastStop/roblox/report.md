# LastStop - Roblox export report

| Check | Value | Limit / target |
|---|---|---|
| Kit props | 203 | reuse: fewer unique meshes = less memory |
| Placed props | 838 (956 MeshParts) | under ~5k parts per area for phones |
| Static chunks | 8 | each <= 20000 tris, <= 2048 studs |
| Oversize faces -> Parts | 0 | sea / skirt planes |
| Total placed tris | 195,261 | hard budget 200,000 (--budget) |
| Largest prop | CoolerBank4_s4 (4578 tris) | <= 20000 per MeshPart |
| Footprint | x -280..370, z -130..168 | keep under 2,048 from origin for float precision comfort |
| Palette | LastStop_Palette.png | <= 1024 px |
| Placement checks | clip 0, float 0, water 0, falls 0, collision 0, buffer 0 | all 0 (clip, float, water, falls, collision, buffer) |

## Collision per prop

| Prop | Collision | Tris |
|---|---|---|
| AisleSign | none | 72 |
| Backbar_s4 | box | 1032 |
| Bags_s1 | hull | 307 |
| Bags_s2 | hull | 398 |
| Bags_s3 | hull | 232 |
| BarrierBrace | none | 54 |
| Barrier_s10 | precise | 734 |
| Barrier_s10_v001 | precise | 714 |
| Barrier_s10_v002 | precise | 714 |
| Billboard_s1 | box | 216 |
| Billboard_s2 | box | 218 |
| Billboard_s3 | box | 216 |
| BoardedGlass_s1 | box | 366 |
| BoardedGlass_s2 | box | 366 |
| Booth_s1 | box | 632 |
| Bush_s0 | none | 36 |
| Bush_s1 | none | 36 |
| Bush_s2 | none | 36 |
| Bush_s3 | none | 36 |
| Canopy | precise | 1668 |
| Car_pickup_cream_1_w1_lod2 | box | 1136 |
| Car_pickup_red_12_w1_lod2 | box | 1182 |
| Car_pickup_red_13_w2_lod | box | 1486 |
| Car_pickup_yellow_9_w1_lod2 | box | 1136 |
| Car_sedan_blue_11_w1_lod | box | 1370 |
| Car_sedan_blue_60_w2_lod2 | box | 1032 |
| Car_sedan_red_16_w2_lod | box | 1376 |
| Car_sedan_teal_14_w1 | box | 2783 |
| Car_sedan_teal_3_w1_lod2 | box | 1026 |
| Car_wagon_blue_10_w2_lod2 | box | 1032 |
| Car_wagon_cream_12_w1_lod | box | 1416 |
| Car_wagon_cream_62_w2_lod2 | box | 1032 |
| Car_wagon_red_61_w2_lod2 | box | 1032 |
| CeilGrid | none | 112 |
| CeilGrid_v001 | none | 130 |
| CeilGrid_v002 | none | 122 |
| Chainlink1 | box | 140 |
| Chainlink10 | box | 204 |
| Chainlink10_nl | box | 164 |
| Chainlink10_nr | box | 164 |
| Chainlink11 | box | 212 |
| Chainlink12_np | box | 132 |
| Chainlink13 | box | 220 |
| Chainlink16_nl | box | 212 |
| Chainlink3_nl | box | 116 |
| Chainlink3_nr | box | 116 |
| Chainlink4_nl | box | 116 |
| Chainlink4_np | box | 76 |
| Chainlink4_nr | box | 116 |
| Chainlink5 | box | 164 |
| Chainlink6_nl | box | 132 |
| Chainlink6_np | box | 92 |
| Chainlink6_nr | box | 132 |
| Chainlink7 | box | 172 |
| Chainlink7_nl | box | 132 |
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
| ConvexMirror | none | 204 |
| Conveyor40 | box | 364 |
| CoolerBank3_s3 | box | 3504 |
| CoolerBank4_s4 | box | 5054 |
| Cruiser_s1 | box | 1688 |
| DeadTree_s0 | box | 76 |
| DeadTree_s1 | box | 76 |
| DeadTree_s2 | box | 76 |
| DeadTree_s3 | box | 76 |
| Debris_s1 | box | 834 |
| Debris_s2 | box | 834 |
| Debris_s3 | box | 834 |
| DinerCounter_s3 | box | 1302 |
| DivingBoard | box | 130 |
| DoorFrame8 | none | 210 |
| DoorPanel_metal_L | box | 482 |
| DoorPanel_metal_R | box | 482 |
| Drum_blue_1 | hull | 210 |
| Drum_blue_1_v001 | hull | 210 |
| Drum_blue_1_v002 | hull | 210 |
| Drum_red_2 | hull | 210 |
| Drum_red_2_v001 | hull | 210 |
| Drum_teal_3 | hull | 210 |
| Drum_teal_3_v001 | hull | 210 |
| DryerStack_s1 | box | 374 |
| Dumpster_blue | box | 1016 |
| Dumpster_teal | box | 1016 |
| Flare_s1 | box | 40 |
| Flyers_s2 | none | 176 |
| Flyers_s3 | none | 132 |
| Flyers_s4 | none | 220 |
| Flyers_s5 | none | 176 |
| FuseGlow | box | 192 |
| Gondola2D_s1 | box | 4979 |
| Gondola2D_s2 | box | 4438 |
| Gondola2W_s5 | box | 2121 |
| Gondola2W_s6 | box | 2081 |
| Gondola2W_s9 | box | 1734 |
| IceChest | box | 280 |
| Jersey6 | box | 30 |
| Jukebox | box | 186 |
| LaundryCart | box | 248 |
| Lift_car | precise | 2112 |
| Lounger_s1 | box | 564 |
| Lounger_s2 | box | 564 |
| Luggage_s1 | box | 346 |
| MopBucket | box | 276 |
| MotelUnit_0_open_s1 | box | 458 |
| MotelUnit_0_s0 | box | 460 |
| MotelUnit_0_s5 | box | 460 |
| MotelUnit_0_s6 | box | 460 |
| MotelUnit_1_s3 | box | 418 |
| MotelUnit_1_s4 | box | 418 |
| MotelUnit_1_s6 | box | 418 |
| MotelUnit_1_s7 | box | 418 |
| MotelUnit_1_s9 | box | 418 |
| NeonOwl | none | 720 |
| NewsRack | box | 424 |
| Pane39_39_s4 | box | 14 |
| Pane46_55_s3 | box | 14 |
| ParkLine16 | none | 2 |
| Pendant | none | 110 |
| Picnic_s1 | hull | 532 |
| PineCard_s0 | none | 30 |
| PineCard_s1 | none | 30 |
| PineCard_s2 | none | 30 |
| PineCard_s3 | none | 30 |
| PineCard_s4 | none | 30 |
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
| PowerBox | precise | 2074 |
| PowerLever | none | 114 |
| PowerPole_s1 | hull | 260 |
| PricePylon | hull | 260 |
| PumpStation_s1 | box | 3224 |
| Rail0 | box | 144 |
| Rail11 | box | 356 |
| Rail2 | box | 156 |
| Rail7 | box | 296 |
| Rollup12_0 | box | 844 |
| Sawhorse_s1 | box | 440 |
| Sawhorse_s2 | box | 440 |
| ScreenGlow | none | 90 |
| ScreenTower | precise | 1822 |
| SemiWreck_s2 | box | 1016 |
| Shards_s2 | none | 70 |
| Shards_s4 | none | 140 |
| Shelving_s3 | precise | 1354 |
| Shipper_s1 | hull | 2532 |
| ShopLight_amber | none | 108 |
| ShopLight_tube | none | 108 |
| SignTower_s1 | box | 198 |
| Slush | box | 574 |
| SpeakerPost | hull | 186 |
| Spill_s1 | none | 727 |
| Spill_s3 | none | 555 |
| Spool_s1 | hull | 606 |
| Stair10 | precise | 1116 |
| Stair10_v001 | precise | 1116 |
| StreetLight | hull | 130 |
| Tape14 | none | 40 |
| Tape16 | none | 40 |
| Tires3_s5 | hull | 584 |
| Tires4_s3 | hull | 784 |
| ToolChest2_s1 | box | 802 |
| ToolChest2_s2 | box | 1050 |
| TrashCan_s1 | hull | 224 |
| Troffer | none | 92 |
| Troffer_dead | none | 82 |
| Troffer_hang | none | 116 |
| VacancySign | hull | 180 |
| VendGlass | box | 12 |
| VendPair | box | 1544 |
| WallPackLamp | box | 68 |
| WashArch_brush | none | 2292 |
| WashArch_dryer | precise | 520 |
| WashArch_mitter | none | 660 |
| WashArch_spray | precise | 424 |
| Washer_s0 | box | 246 |
| Washer_s1 | box | 246 |
| WheelStop5 | box | 14 |
| WheelieBin_blue_1 | hull | 548 |
| WheelieBin_red_3 | hull | 548 |
| WheelieBin_teal_0 | hull | 548 |
| WheelieBin_teal_2 | hull | 548 |
| WinFrame_diner | none | 194 |
| WinFrame_garage | none | 194 |
| WinFrame_motel | none | 194 |
| WinFrame_shop | none | 194 |
| Workbench_s2 | box | 612 |

## Where the triangles go (cut here first)

| Prop | Copies | Tris each | Placed tris | Share |
|---|---|---|---|---|
| PumpStation_s1 | 4 | 3224 | 12,896 | 7% |
| CoolerBank4_s4 | 1 | 5054 | 5,054 | 3% |
| Gondola2D_s1 | 1 | 4979 | 4,979 | 3% |
| WashArch_brush | 2 | 2292 | 4,584 | 2% |
| Gondola2D_s2 | 1 | 4438 | 4,438 | 2% |
| Barrier_s10_v001 | 5 | 714 | 3,570 | 2% |
| CoolerBank3_s3 | 1 | 3504 | 3,504 | 2% |
| CeilGrid | 27 | 112 | 3,024 | 2% |
| Chainlink10_nl | 18 | 164 | 2,952 | 2% |
| CigWall_s6 | 1 | 2854 | 2,854 | 1% |
| Car_sedan_teal_14_w1 | 1 | 2783 | 2,783 | 1% |
| Compressor | 1 | 2708 | 2,708 | 1% |

## Over-detailed for their size (> 600 tris per stud; players do not see that detail)

- Shipper_s1: 2532 tris for 3.8 studs

## Budget (ok)

- within budget: total <= 200000, prop <= 6000 (hero <= 20000), static <= 150000

## Warnings (8)

- Flyers_s3: lowest point y=0.73 above its origin (floats when placed)
- FuseGlow: lowest point y=5.23 above its origin (floats when placed)
- note Stair10: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note Stair10_v001: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- note StreetLight: pivot is off the footprint centre (fine if intended, e.g. a gate pivot on its wall line)
- Tape14: lowest point y=1.68 above its origin (floats when placed)
- Tape16: lowest point y=1.58 above its origin (floats when placed)
- VendGlass: lowest point y=1.35 above its origin (floats when placed)

## Next steps

1. Studio: File > Import 3D > select every file in kit/ and static/ plus AxisProbe (Scale unit: studs; set pivot to scene origin; anchored; insert into ServerStorage, folder `LastStopKit`).
2. Insert `LastStopSetup.lua` as ModuleScript ServerStorage.LastStopSetup, run `LastStopKitPrep.lua` once in the command bar.
3. Orientation check with AxisProbe (references/roblox_pipeline.md); set `M.YAW_FIX`.
4. Command bar: `require(game.ServerStorage.LastStopSetup).Build(game.ServerStorage.LastStopKit, workspace)`, then `.ApplyLook()`.