# Map 1 "Last Stop" — full rework (2026-11-21)

User feedback on #80: "didn't really change everything". This pass reworks the whole map: world, building shells, interiors and story. Every gameplay piece stays where it was: windows + planks, spawns, the player spawn, doors/debris, box, perk, power, wall buy, zone attrs and tags. Place saved at v74. Shipped in 3 squash PRs: #82 (world), #84 (shells), and slice 3 (interiors + story).

## Aerial
| Before | After |
|---|---|
| ![](aerial-before.jpg) | ![](aerial-after.jpg) |

- The map no longer floats in a void. Terrain ground and hills run to the horizon.
- The highway runs off into the fog both ways, with guardrail, poles and sagging wires, and lamps (some dead).
- About 940 low-poly pines replace 13 black boxes.
- Skyline: water tower, a farmhouse with one lit window, a radio mast beacon, and a diner billboard.

## Forecourt / street
| Before | After |
|---|---|
| ![](forecourt-before.jpg) | ![](forecourt-after.jpg) |
| ![](street-before.jpg) | ![](street-after.jpg) |

- The forecourt is a concrete slab with joints, cracks and oil stains. Terrain had been poking through the floor parts; that is fixed.
- Shop front: brick plinth, a steel awning and a "LAST STOP MARKET" sign. Real storefront windows show the lit aisles from outside.
- Garage: "AUTO REPAIR" box sign with gooseneck lamps, shutter rails and hazard posts.
- Diner: steel skirt, enamel seams, booth windows and a striped door awning.
- Story: a propane cage, "NO WAY OUT" sprayed on the shutter, and abandoned cars past the truck wrecks, including a police cruiser with flares and tape. ROAD CLOSED / DETOUR barricades.

![](shopfront-after.jpg) ![](highway-west-after.jpg)

## Back lot
| Before | After |
|---|---|
| ![](backlot-before.jpg) | ![](backlot-after.jpg) |

- Parapets, coping, cornice, a reveal line and downpipes.
- Wall-pack lights over every window spawn, so zombies coming in are lit.
- "HELP US" on the wall. The fences are real chain-link instead of translucent slabs.

![](fence-after.jpg)

## Shop
| Before | After |
|---|---|
| ![](shop-before.jpg) | ![](shop-after.jpg) |

- The fridge is see-through, with stocked bottles and cans and a COLD DRINKS header.
- Coffee station, and a lottery case with scratch cards grabbed off the counter.
- Fallen stock and a dropped basket in the aisles.
- A missing ceiling tile with a duct visible above, and a water stain.
- Evacuation and missing-person flyers on the glass, and an entry mat.

## Garage
| Before | After |
|---|---|
| ![](garage-before.jpg) | ![](garage-after.jpg) |

- Tire rack, air compressor with a coiled hose, and an engine on a stand.
- Creeper and a drop light with its cord, oil stains, and a service calendar.

## Diner + storeroom
| Before | After |
|---|---|
| ![](diner-before.jpg) | ![](diner-after.jpg) |

- Back bar with coffee machines, a pie case, a mixer, plate stacks and an order rail.
- Meals left half-eaten on the booth tables, a knocked-over mug and a spill.
- A tipped stool and a dropped tray of broken plates.
- Ceiling fan, framed photos, and a "PIE OF THE DAY" chalkboard.
- Storeroom: shelving with boxes, breaker panels, a HIGH VOLTAGE sign by the power lever, and a bare bulb.

## Checks
- **build-reviewer:**
  - World, Shells and Garage passed.
  - Shop and Diner failed on a blown-out ceiling, a black ceiling hole and a broken shopping cart. All three are fixed, along with the minor items (crack z-fight, ticket offset, creeper read, barricade variety).
- **Tags unchanged:** PowerLight 14, PowerNeon 33, Hum 5, FogPatch 4, Flicker 2, EmergencyLight 2. There are no scripts in new content, and every new prop, shell and world part is non-collidable.
- **Pathing** (zombie agent radius 1.8, doors open):
  - All 22 spawns reach their window or the road.
  - Inside landings reach all 7 zone points.
  - The only failures are the same as before this rework: `Window_1_1` and `Window_1_3` fail at radius 1.8 and pass at 1.2.
- **Live solo round 1**, all zones open: a zombie reached within 3.5 studs in the shop, garage, forecourt and diner, each within 12 s.
- **Perf:** render CPU 3.7-4.9 ms and GPU about 1 ms in every zone and on the road. Studio throttled the fps counter to 15 while the window was in the background; the first in-focus sample was 60.

## Still open
- `GroundSpawn_1` and `GroundSpawn_2` sit inside the truck wrecks, so they have no path.
- `Window_1_1` is crowded by the shop counter at radius 1.8.
- Optional from the reviewer: about 170 sliver coplanar faces where adjacent building shells meet. None were visible in the shots.
