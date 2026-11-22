# Last Stop v2 (brief): Map 1 rebuild with `roblox-map-builder`

**Game:** Outbreak, first-person co-op zombie wave survival (1-4 players). Map 1 = the "1 star" starter map.
**Goal:** rebuild Last Stop with the Blender skill: same night roadside identity and same spawn, 2x the play area,
3 new areas, real-object detail (no primitive-box props), dimmer and moodier light. The old Level1 is replaced in place.

## Keep from v1
- Theme: lonely night highway stop. Shop = start room, same spawn spot and facing. Garage, pump forecourt under the
  canopy (the kiting loop), Nite Owl diner with the power switch in its storeroom.
- Gameplay systems already built (windows + planks, buyable doors/debris, zones, power, zombie spawns) keep working:
  new map exports hooks per `vault/map-building.md` + `vault/contract.md`.

## Change
- Area ~2x (v1 ~130 x 100 studs → ~190 x 145). Spawn room (shop) more open: fewer/shorter shelf runs in the middle,
  a clear 8-12 ft entry zone, aisles ≥ 4 ft (≈ 4 studs is too tight: use ≥ 6 studs walkable), counter by the door.
- Too bright: fewer, smaller, dimmer lights; pools of light with real darkness between them (never pure black).
- Detail: every prop built from its real parts at real scale (below), judged in prop_studio close-ups.

## Zones (order + costs; every zone ≥ 2 exits, no dead ends)
| Zone | Entry | Character | Landmark / light |
|---|---|---|---|
| Z1 Shop (start) | spawn | open convenience store, 4 plank windows | cooler wall glow, cold white-green, 1 flickering tube |
| Z2 Garage | door 750 | car on lift, pits, tool walls, 2 windows | yellow work lamp, red tool chests |
| Z3 Forecourt | debris 1000 | canopy + 4 pump islands = main loop; road-end ground spawns | sodium-orange canopy pool, mystery box spot |
| Z4 Diner | door 1250 | booths, counter, jukebox; storeroom = POWER | warm amber inside, neon owl outside (lit after power) |
| Z5 Car Wash | door 1250 (from forecourt) | ~40-stud tunnel: tension lane (narrow, blind exit), loop-through back to shop side | blue-white strip lights, hanging brush curtains |
| Z6 Motel + Laundromat | door 1500 (from diner) | L-shaped 2-storey motel round a drained pool (loop round the pool, upstairs gallery vantage); laundromat as the ground-floor end room (washer rows) | flickering VACANCY-shape neon (no text), pool lamp; perk machine spot |
| Z7 Drive-in | debris 2000 (from motel) | screen tower + 2 rows of dead cars (maze) + concession hut; joy set piece: after power the screen lights up | big pale screen glow, projector beam |

Map sketch (north up, road runs east-west along the south):
```
        [ Z7 DRIVE-IN screen + car rows ]
                 |  service lane
 [ Z6 MOTEL L + pool / laundromat ]--[ Z4 DINER ]--[ Z2 GARAGE ]
                                   |            |
                      [ Z3 FORECOURT canopy loop ]
                                   |
 [ Z5 CAR WASH tunnel ]---------[ Z1 SHOP start ]
 ===================== highway (wrecks close both ends) =====================
```

## Design rules (research 2026-11-22)
1. ≥ 2 exits per zone. 2. One kitable loop per big zone (forecourt pumps, motel pool, drive-in car rows), central obstacle.
3. Block long sightlines (buildings, fog, doorways): only one zone's spawns visible at a time.
4. Spawn windows on the side the player moves toward. 5. Tension lane (car wash) 6-8 studs wide with a blind turn,
right after a calm room. 6. A safe beat (perk/box) one short route after each tension lane.
7. Power switch = a reveal with a view (diner storeroom window → the drive-in screen lights up).
8. One named landmark + one light colour per zone. 9. Costs rise outward: 750 → 1000 → 1250 → 1500 → 2000.

## Convenience store interior (scale: 1 stud ≈ 1 ft, avatar 5.5 studs)
- Footprint ~ 50 x 40 studs. Entry zone 10 clear. Counter beside the door facing it: lottery display, cigarette
  wall behind (overhead rack), impulse racks ≤ 1 ft tall on the counter, register + card reader, hot roller grill, coffee station.
- 3 gondola runs perpendicular to the cooler wall: 4-ft sections, 4.5-6 ft tall, base deck + kick plate, pegboard/slatwall
  back, shelves with lips + price channel, end caps 3 ft. Mixed product faces (box/bottle/bag shapes, 2-4 facings).
- Back wall: 8 reach-in cooler doors (frame, glass, vertical handle, inner LED strip), clip strips; restroom + back room door beside.
- Drop ceiling 2x4 grid + troffer lights (some dead / hanging), VCT floor with a dark border, convex corner mirror, ATM,
  ice chest outside, newspaper rack, door bell, stickered door.
- Abandoned: knocked shelf, spilled product, ceiling tiles down + hanging wires, smashed case glass, boarded windows,
  overflow boxes, mop bucket + wet-floor sign shape (no text).

## Look
Night, dark teal-grey fog (Atmosphere ≤ 0.35), moon key dim; light comes from props. Neon only on small sources.
PointLights ≤ ~30 for the whole map, Range 8-16, Brightness ≤ 1, Shadows only on 3-4 hero lights.

## Not this
Primitive cylinders/boxes as details, one-colour props, text in geometry, wide-open sightlines, dead ends, bright flat lighting,
copying v1's hand kit or any other game's map.

## Built layout (v2 pass 1, 2026-11-22) — `ls_map.py`
Road along the NORTH (as v1), spawn (0,0,26) facing north. Bounds ~ x -70..166, z -70..122.
| Zone | Footprint | Entry | Exits |
|---|---|---|---|
| Z1 Shop | x -25..25, z 8..48 | spawn | debris N (Z3), door W (Z2), back door S (Z5) |
| Z2 Garage | x -62..-25, z -12..30 | door 750 (shop W) | shutter 1000 to forecourt (opens Z3) |
| Z3 Forecourt | x -28..36 + road x -66..82 | debris 1000 (shop N) | garage shutter, diner door, car wash door |
| Z4 Diner | x 40..80, z -40..-6 (storeroom x 68..80, z -18..-6 = POWER, window faces the drive-in) | door 1250 (forecourt) | door 1500 to laundromat |
| Z5 Car Wash + alley + back lot | tunnel x 31..45, z 6..50 (blind exit W at z 45 into the 6-wide alley) | door 1250 (forecourt) / door 1250 (shop back) | drive-in gate debris 2000 |
| Z6 Motel + Laundromat | laundromat x 84..106; L wings x 106..164; courtyard + drained pool x 96..124, z 2..26; 2 stairs to the gallery | door 1500 (diner) | debris 2000 south fence |
| Z7 Drive-in | x 60..164, z 50..118, screen at z 114, 3 humped car rows | debris 2000 (motel) / debris 2000 (back lot gate) | both |
Palette: `ls_palette.py` + `previews/palette.png` (cold fluorescent family + one warm sodium/amber accent; zone accents).
Hooks: `anchors.json` (spawn, zone, window x11, door x6, debris x3, zspawn x13, power, box, perk, wallbuy x3, light x23, border x9).
