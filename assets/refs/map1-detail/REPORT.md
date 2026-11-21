# Map 1 "Last Stop" — detail pass (2026-11-21)

Same layout, nothing gameplay moved. Builders: `tools/map/{forecourt,shop,diner,garage,trims}.luau`. Style rules + checklist: `vault/building.md`. Old props/structure backed up in `ServerStorage._MapBackup_20261121`. Place saved (v60).

## Forecourt
| Before | After |
|---|---|
| ![](forecourt-before.jpg) | ![](forecourt-after.jpg) |

- Paired red block pumps → one dispenser per island: plinth, kick plate, cabinet with door + vent, display bezel with screen text, grade buttons + keypad, chamfered red header with "LAST STOP", nozzle holsters with hanging U-loop hoses. Pill-shaped islands, yellow bollards.
- Canopy pillars clad (collar, red band), fascia top/bottom trims, soffit panel lines.
- Station sign: block letters → readable "LAST STOP GAS" + lit price board.

![](pump-after.jpg) ![](sign-after.jpg)

## Shop
| Before | After |
|---|---|
| ![](shop-before.jpg) | ![](shop-after.jpg) |

- Rainbow cubes → gondolas (kick plate, pegboard spine, uprights, shelf lips, end caps with aisle signs) stocked with themed rows: bags, cans, boxes, bottles, 2-4 identical facings each.
- Wall units with header signs. Drop ceiling with T-bar grid, tiled wainscot + rail + skirting.

![](shop-aisle-after.jpg)

## Diner
| Before | After |
|---|---|
| ![](diner-before.jpg) | ![](diner-after.jpg) |

- Booths: tufted channel backs, seat + back rolls, chrome trim, pedestal tables. Counter: ribbed front with chrome strips. Menu: real text. Blank white floor slab → black/cream checker. Maroon wainscot + chrome rail.

![](diner-counter-after.jpg)

## Garage
| Before (car/lift/shelf) | After |
|---|---|
| ![](garage-before.jpg) | ![](garage-after.jpg) |

- Boxy car → sedan with sloped windshield/rear glass, wheel arches, tyres + rims, light clusters, primer-grey hood (mid-repair). Lift: arm pads, post caps, power unit. Shelf: oil bottles, paint cans, parts boxes. Dark wainscot + yellow safety line.

## Checks
- build-reviewer: all 4 areas PASS (optional fixes applied: pies lowered, lift posts seated, two dispensers yawed 3-4°).
- Tags/attrs unchanged: PowerLight 14, PowerNeon 33, Hum 5, FogPatch 4, Flicker 2, EmergencyLight 2; structure attrs 14; no scripts; all anchored. Props 989 → 1812 parts.
- Pathing (zombie agent params, every window + ground spawn → 8 points in all zones, doors open): new props block 0 paths the old ones allowed, and free 9 into the garage bay the old car blocked.
- Live solo round, all zones open: a zombie reached the player in shop, shop aisle, garage, garage bay, forecourt, pumps, diner, diner booths.
- FPS: 60 locked in all four zones (p95 17.5 ms, worst 18.4 ms).

## Pre-existing (not caused by this pass)
- `GroundSpawn_1` / `GroundSpawn_2` sit inside the truck wrecks (CabWest/CabEast): no path from them anywhere.
- `Window_1_1` (behind the shop counter) and `Window_1_3` have no path at the zombie's 1.8 radius (fine at 1.2); same with the old props. The brain falls back to walking straight.
