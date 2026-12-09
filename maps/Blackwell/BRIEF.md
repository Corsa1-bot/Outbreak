# Map 2 "Blackwell Asylum" (design brief, for the user's OK before any Blender work)

**Source:** the user's design PDF "DAWN MAP 2" (2026-12-09): abandoned psychiatric hospital at night, power out, tight
indoor corridors, flickering lights, a sealed vault under the morgue that leads to Map 3. Rounds 1-20, a boss every 5,
exit = the Warden's Key (4 parts). Research + sources: `REFERENCES.md`.
**Pipeline (same as Last Stop):** `roblox-map-builder` (headless Blender) → prop studio close-ups → layout script →
pre-ship gate (`vault/preship.md`) → upload → Studio build → hooks → playtest-reviewer PASS per zone.
**Floors are counted the user's way:** Floor 1 = ground, Floor 2 = the upper playable floor, Floor 3 = closed off.

## User decisions (2026-12-09)
1. Big on purpose (the point of Map 2), trimmed where it helps. 2. Zombies spawn on Floor 1 only, and far more of them
than Map 1. 3. Every corridor has its own identity. 4. Corridors are meant to trap you (that is the thrill), plus
quick loops to escape into. 5. Lots of doors is fine. 6. Flickering lights everywhere; a flashlight attachment for
every gun, bought at a workbench right by spawn. 7. ~40 rooms, not 70. 8. New spawn behaviours (vents, drops, wall
climbs) wait until the map works: raised as ideas afterwards. 9. Bed-width double doors. 10. Fuses only in cheap
zones, generator for ≤ 2000. 11. No safe perches. 12. Map 2 is its own place in the same experience.

## Archetype + how it differs from Map 1 (7 of 7 axes)
| Axis | Last Stop (Map 1) | Blackwell (Map 2) |
|---|---|---|
| Setting | open roadside lot, outdoors | a 3-storey Kirkbride-plan asylum (central block + wings) with a walled airing-court garden |
| Space | wide lots, long sightlines | corridors on two floors that trap you, each with its own look; quick loops off them; one small garden |
| Levels | flat + one bunker room | Floors 1 + 2 playable, Floor 3 seen but cut off (stair collapsed), morgue basement, Sub-Level B |
| Light | sodium canopy + teal night | flickering everywhere: amber battery lamps + moonlight before power, failing tubes after; flashlights |
| Loops | pump islands in the open | short loops round islands (elevator wreck, nurses' station, kitchen range, fountain...) between trap corridors |
| Zombie entry | plank windows + ground | Floor 1 windows, cell doors bursting, body drawers; far more zombies per round |
| Hero | canopy / bunker | the crashed elevator in the moonlit stair hall (seen from spawn) |

## Building (1 stud ≈ 1 ft, avatar 5.5; north = +z)
- Footprint ~ x -110..150, z -44..130 with the garden (~260 x 174): the wings are ~15% shorter than the last draft and
  Ward B is half a wing. Still the biggest map in the game: two floors + basement + Sub-Level B.
- Three storeys: Floor 1 y 0, Floor 2 y 16, Floor 3 y 32 (14 clear + 2 slab), slate roof above ~y 48. Floor 3 is closed:
  the grand stair's flight to it has collapsed (a broken flight hangs from the landing, rubble on the Floor 2 landing,
  a gap players can't cross, player-only cap over it). Floor 3 is a shell seen from below through the stair well, the
  elevator shaft and holes in Floor 2's ceilings (moonlight down through them).
- **Elevator (hero):** a cage elevator shaft running all three floors in the middle of the stair hall. The car fell from
  the top and crashed at the bottom: roof caved, frame bent, one corner punched into the pit, the shaft's iron lattice
  torn and bowed out on Floor 1, the landing gates on Floors 2 and 3 hanging open above, slack cables coiled on the
  wreck, the counterweight down beside it, plaster and glass around. Seen from spawn, lit by the moon through the tall
  arched window behind it; after power its broken call lamp sparks. The wreck is the hall's loop.
- **Stairs (3):** grand stair (hall, 14 wide), east stair (chapel end, up into the organ loft), west stair (at the rear end of
  the west cross corridor, beside the Vault Cell suite and Ward B's far end), all 12+ wide so bosses fit.
- **Doors:** bed-width double hospital doors, 6 wide, on every room and corridor joint (real hospitals use them for
  beds; it also keeps our ≥ 6 doorway rule). Plenty of buyable doors: every zone joint is a door.
- **Rooms: ~40** (+ the cell and drawer kits). F1 ~16: hall, workshop, day room, sun porch, pharmacy, records, staff
  room, chapel, kitchen, laundry, theatre, scrub room, hydrotherapy, electrotherapy suite, bathrooms, front office.
  F2 ~19: Ward A 8 patient rooms (4 pairs), nurses' station, Ward B 4 patient rooms, observation room, 2 doctors'
  offices, Head Doctor's office, library, Warden's office, organ loft, linen/sluice. Basement: morgue, generator room.
  Many other corridor doors are boarded or locked facades with no room behind (dressing, not rooms).

## Corridors: each has its own identity (material, light, signature)
All 12 wide, 14 tall. One light type each, and every light type flickers its own way.
| Corridor | Floor | Walls + floor | Light | Signature |
|---|---|---|---|---|
| Stair hall | F1 | terrazzo, oak panelling, plaster cornice | moonlight through the arched window | the crashed elevator |
| East front: "Admissions" | F1 | cream plaster over green tile, linoleum | brass pendant globes, slow pulse flicker | waiting benches + a toppled line of wheelchairs and a gurney barricade halfway (a survivors' last stand) |
| West front: "Isolation" | F1 | white glazed brick to the ceiling, floor gutter | caged yellow bulkheads, buzz-flicker | padded cell doors with hatches both sides, a steel security gate halfway, the rubble mound under the Ward B hole |
| Rear service | F1 | bare brick + concrete, wet floor | bare bulbs on cords, swinging | pipes + ducts overhead leaking steam, laundry carts, kitchen hatches |
| East cross: "Pharmacy" | F1 | white tile, lino | fluorescent tubes, hard strobe flicker | the caged pharmacy window, spilled pill bottles, med carts |
| West cross: "Observation" | F1 | dark green paint | no lamps: only the cells' light through the glass | a wall of wired-glass windows into the cells |
| Ward A | F2 | pale green walls, lino | tubes, half dead | the 70-long straight (the Orderly's charge), beds dragged into the corridor, the round nurses' station |
| Ward B | F2 | peeling floral wallpaper, warm and stained | one working ceiling globe | roof leak: drips, puddles, buckets, stained ceiling; the floor hole into the cells |
| Doctors' corridor (rear) | F2 | dark wood panelling, carpet runner | brass wall sconces, dim pulse | portraits with the faces painted out; the observation window over the Vault Cell |
| East cross: "Sluice" | F2 | white tile, drain | one tube, stuttering | linen chutes, sluice sinks |

## Trap corridors + quick loops
- **Traps (on purpose):** the Isolation cell corridor (cells burst at round start, the gate halfway funnels them), the
  laundry passage (an 8-wide service cut from the rear corridor past the laundry to the kitchen, low pipes), the body
  chute (sloped, one blind turn), Ward A's long straight (the Orderly).
- **Quick loops** (short circuits round an island, each a door or two from a trap): the elevator wreck (hall), the
  round nurses' station (Ward A), the kitchen range island (NE), the day room's fireplace block, the pharmacy/records
  pair (two doors each side), the theatre pit, the garden fountain, the Vault Cell's raised floor.
- **Big rings:** F1 east + west (hall → front corridor → cross → rear corridor → hall), F2 the same through the gallery,
  across floors via the three stairs.

## Zones
| Zone | Where | Entry | Notes |
|---|---|---|---|
| Z1 Reception + stair hall (spawn) | F1 centre | spawn | the workshop opens off the hall; elevator loop |
| Z2 East wing | F1: Admissions corridor, day room, sun porch, pharmacy + records, pharmacy cross corridor, chapel | door 750 | Mystery Box home on the chapel altar |
| Z3 Garden (airing court) | outside, south of the east wing, 12-ft brick wall | debris 1000 (sun porch) / side door from Z1 | fountain loop in a cross of box hedges, gazebo |
| Z4 Ward A | F2 east + the sluice cross corridor | stair gate 1000 (grand stair), door at the east stair | long straight + nurses' station loop |
| Z5 Isolation | F1 west: cell corridor, observation corridor, hydrotherapy | door 1000 | trap corridor; west stair off its cross corridor |
| Z6 Theatre + rear corridors | rear corridors F1 + F2, theatre pit + gallery, kitchen, laundry | debris 1000 (hall's N link) | gallery joins both F2 wings |
| Z7 Ward B | F2 west, half wing (x -70..-34) + the F2 west cross corridor; the F2 floor over the outer half of Isolation is closed (collapsed roof) | door 1250 (F2 rear corridor) / door at the west stair | floor hole detour |
| Z8 Basement Morgue + generator | under the theatre | body chute 1000 / steam tunnel 1250 (from hydrotherapy) | power; drawers |
| Z9 Sub-Level B | under the morgue, ~80 x 74, 26 tall | opened by the round 15 boss | final arena, vault door to Map 3 |
| Warden's office | F2 over the front doors | needs power | secret room (tape-recorder egg) |
| Electrotherapy suite (Vault Cell) | F1 north-west, 2 storeys | opens with Z6, needs power | see below |
Costs rise outward 750 → 1000 → 1250. **Generator for 2000** (Theatre 1000 + chute 1000). **Fuses** only spawn in Z1,
Z2, Z3, Z5, Z6 (3-4 candidate spots each), never behind a 1250 door.

## Workbench: the porter's workshop (by spawn)
- Off the stair hall's south-west corner, beside the boarded front doors, open from round 1 (zone 1). The porter's
  maintenance room: steel-topped bench + vise, pegboard tools, parts shelves, a caged work light seen from spawn.
- **Gunsmith** bench here from round 1 (attachments incl. the **flashlight**); the **key-assembly jig** on the same bench
  needs power. R11-14: the team defends the workshop (~45 s) from the hall door, the Admissions corridor door and a
  boarded window onto the front drive (a zombie window).

## Vault Cell: the electrotherapy suite (Map 2's "bunker", indoors)
- The asylum's old shock-treatment room, F1 north-west behind the west end of the rear corridor. Two storeys tall
  (~28), vaulted plaster ceiling, white tile to the ceiling with the green band, a raised tiled floor in the middle where
  the Vault Cell stands (loop round it).
- Dressing = dead 1940s electrical gear: a marble switchboard with knife switches + round dial gauges, cloth cables in
  cleats running to the machine, ceramic insulators, a transformer cage, a strapped treatment couch (empty), a wheeled
  ECT cart. Only the Vault Cell glows.
- Floor 2's observation room has a long wired-glass window down into it: players upstairs see the glow first.
- Locked until power: chained double doors from the rear corridor + a side door from the west stair. When the generator
  comes on, the gauges flick, the knife switches spark once and the Vault Cell wakes. Same machine + effects as Map 1.

## Lights: flicker + flashlight
- Before power (R1-4): moonlight through barred windows + amber battery emergency lamps that flicker and die out;
  corridors between them are dark (never pure black). After power: the lights in the corridor table come on wing by
  wing, a share of every type flickering, some dead. The Patient (R15) cuts them all.
- **Flashlight attachment** (new, every gun): a rail light bought at the Gunsmith bench, toggled with a key, a narrow
  cool beam with short range. It is the answer to the dark rounds, so it is cheap and available from round 1.

## Zombies + bosses on this map
- **Spawns on Floor 1 only** (windows, cell doors, ground spawns) + the morgue's body drawers (its own level). Floor 2
  fills from the three stairs, so upstairs is calmer until the horde climbs. Many more zombies per round than Map 1:
  the round sizes and caps get their own Map 2 table.
- Zombie windows: reception front 4, workshop 1, day room 2, sun porch 1, isolation 2, hydrotherapy 2, kitchen 1;
  garden wall: ground spawns behind the wall at the boarded gate.
- **No safe perches:** the theatre gallery has 2 stairs from the pit + both F2 wings; the organ loft has the east stair +
  the F2 corridor; the Warden's office has 2 doors. Bosses fit every stair (12+ wide) and use a leap onto galleries and
  landings (like Map 1's boss fence leap), so nobody can camp out of reach.
- Bosses: R5 Orderly (Ward A straight + Admissions corridor), R10 Head Doctor (theatre), R15 Patient (lights out
  map-wide), R20 Warden (Sub-Level B).

## Stations
- Mystery Box: home on the chapel altar; other spots: workshop, garden gazebo, Ward B, morgue.
- Perks (4): hall (by the front desk), Ward A nurses' station, garden colonnade, theatre scrub room.
- Wall-buys: hall, Admissions corridor, isolation corridor, theatre gallery, Ward B, morgue.

## Look
- Kirkbride build: plaster cornices, tall arched barred windows, terrazzo in the hall and theatre; each corridor's own
  materials per the table. Real hardware, no glowing shapes.
- Glow family: cold fluorescent white-green; accent: amber (battery lamps, pendants, candles). Red stays for buyables.
- Grime = brown water stains, soot, mould, fallen plaster, paper drifts. No blood, no red streaks (moderation).
- Wayfinding: stencilled ward names over each door (SurfaceGui, our font) + a few survivor graffiti arrows.

## Key props (real parts at real scale; judged in prop studio front + back)
- Hall: crashed cage elevator (3-floor lattice shaft, wrecked car, slack cables, counterweight, hanging gates), twin
  stair + balustrade, front desk with a glass hatch, waiting benches, wall clock, notice board, boarded double doors.
- Workshop: steel bench + vise, pegboard tools, parts shelves, caged work light, the key jig.
- Wards: iron beds + thin mattresses, bedside cabinets, curtain rails, med + linen carts, IV stands, round nurses'
  station, laundry chute hatches, buckets under the Ward B leaks.
- Offices + library: desks, filing cabinets, bookcases, typewriters, card catalogue, painted-out portraits, sconces.
- Theatre: operating table, multi-head surgical lamp, gallery rails + benches, instrument trolleys, scrub sinks.
- Isolation: padded cells (quilted canvas walls, heavy door with a T observation window + bolts), security gate,
  observation windows, hydrotherapy tubs with wall-mounted controls.
- Kitchen + laundry: range island with hoods, steel prep tables, big pots; washers, mangle, laundry carts, pipes.
- Electrotherapy suite: marble switchboard, knife switches, dial gauges, cloth cables, insulators, transformer cage,
  treatment couch, ECT cart, the observation window above.
- Garden: box hedges, gravel paths with brick edging, dry fountain, iron benches, gas lamp posts, dead tree, iron
  gazebo, ivy on the brick wall, boarded iron gate, colonnade.
- Day room + chapel: fireplace block, card tables, old TV, piano, bookcase; pews, altar, organ in the loft.
- Morgue: 3-tier body-drawer walls, autopsy tables with drain lips, hanging scale, diesel generator + day tank + fuse
  box (3 slots), pipe runs. Sub-Level B: raw concrete, iron cell gates, pipe galleries, a round vault door (~20 across).

## Budgets
Whole map ≤ 230k tris, props ≤ 6k, hero ≤ 20k. One modular kit per repeating piece (corridor bay per corridor style,
patient room, cell, drawer bank, double door), Floor 3 as a shell, facade doors instead of rooms. PointLights ≤ ~45,
shadows only on the hero lights (surgical lamp, hall moonlight, workshop light, generator lamp, Vault Cell). Map 2 is
its own place, so this budget is Map 2's alone.

## Map 2 = its own place (decision 12)
- A second place in the same experience (Creator Hub → the experience → Places → add). The lobby already sends each
  party to a private reserved server (`Services/Launch`); Map 2's card gets `MapPlaceId` = the new place
  (`Config/Play`), so PLAY teleports the party there and game over brings them back to the lobby. The key → Map 3
  teleport uses the same route later.
- Same experience = the same player data (DataStores are per experience), the same Robux products, and the player
  count on the game page includes everyone in every place of the experience.
- Work it adds: the new place needs our scripts too (a Rojo project + Studio session for it, published with the main
  place on every release), its own Team Create map, and a quick test that a party arrives together.

## Not this
- Not any existing asylum zombie map: one spawn (not two halves split by a door), Kirkbride wings, a basement descent.
- No neon/glowing shapes, no grey box rooms, no copy-paste corridors, no text in geometry, no gore.

## Ideas for after the map works (decision 8)
- Spawn behaviours: ceiling vent crawlers, drops through the Floor 3 holes, zombies climbing the garden wall, Sleepers
  on the ward beds. New contract hooks for each (Lane A).
