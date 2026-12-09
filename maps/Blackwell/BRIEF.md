# Map 2 "Blackwell Asylum" (design brief, for the user's OK before any Blender work)

**Source:** the user's design PDF "DAWN MAP 2" (2026-12-09): abandoned psychiatric hospital at night, power out, tight
indoor corridors, flickering lights, a sealed vault under the morgue that leads to Map 3. Rounds 1-20, a boss every 5,
exit = the Warden's Key (4 parts). Research + sources: `REFERENCES.md`.
**Pipeline (same as Last Stop):** `roblox-map-builder` (headless Blender) → prop studio close-ups → layout script →
pre-ship gate (`vault/preship.md`) → upload → Studio build → hooks → playtest-reviewer PASS per zone.
**Floors are counted the user's way:** Floor 1 = ground, Floor 2 = the upper playable floor, Floor 3 = closed off.

## Archetype + how it differs from Map 1 (7 of 7 axes)
| Axis | Last Stop (Map 1) | Blackwell (Map 2) |
|---|---|---|
| Setting | open roadside lot, outdoors | a 3-storey Kirkbride-plan asylum (central block + wings) with a walled airing-court garden |
| Space | wide lots, long sightlines | a corridor network on two floors (front, rear, cross corridors) with side rooms; the garden is the only open air |
| Levels | flat + one bunker room | Floors 1 + 2 playable, Floor 3 seen but cut off (stair collapsed), morgue basement, Sub-Level B |
| Light | sodium canopy + teal night | moonlight shafts through barred windows, then sick green-white tubes after power |
| Loops | pump islands in the open | corridor rings on both floors + three stairs tying them together + a loop round a centre object in every big room |
| Zombie entry | plank windows + ground | windows, garden wall climbs, cell doors bursting, body drawers, vents, drops through holes from Floor 3 |
| Hero | canopy / bunker | the crashed elevator in the moonlit stair hall (seen from spawn) |

## Building (1 stud ≈ 1 ft, avatar 5.5; north = +z)
- Footprint ~ x -124..164, z -50..140 with the garden (~288 x 190).
- Three storeys: Floor 1 y 0, Floor 2 y 16, Floor 3 y 32 (14 clear + 2 slab), slate roof above ~y 48. Floor 3 is closed:
  the grand stair's flight to it has collapsed (a broken flight hangs from the landing, rubble on the Floor 2 landing,
  a gap players can't cross, player-only cap over it). Floor 3 is seen from below through the open stair well, the
  elevator shaft and holes in Floor 2's ceilings (moonlight down through them); zombies drop through those holes
  (spawn kind `ceilingdrop`). Floor 3 is a shell + what shows through the holes, no full rooms (budget).
- **Elevator (hero):** a cage elevator shaft running all three floors in the middle of the stair hall. The car fell from
  the top and crashed at the bottom: roof caved, frame bent, one corner punched into the pit, the shaft's iron lattice
  torn and bowed out on Floor 1, the landing gates on Floors 2 and 3 hanging open above, slack cables coiled on the
  wreck, the counterweight down beside it, plaster and glass around. Seen from spawn, lit by the moon through the tall
  arched window behind it; after power its broken call lamp sparks. The wreck is the hall's loop pillar.
- **Stairs:** grand stair (hall, Floor 1 → 2), east stair (chapel end), west stair (hydrotherapy end). Three ways up
  means no floor is a dead end and both floors loop through each other.

## Layout
Kirkbride plan, the real asylum layout: admin block in the middle, wings out to each side, the operating theatre in a
rear pavilion, services and the morgue underneath. The most violent patients sat in the outermost wing, so the
Isolation Wing goes there. Real asylums also had walled "airing courts" where patients walked: that is the garden.

### Corridors (the backbone: most play happens in hallways, rooms hang off them)
All corridors 12 wide, 14 tall, tile wainscot, a ceiling lamp every ~16 studs (some dead, some flickering). Both
floors share one plan, so every corridor on Floor 1 has a twin above it on Floor 2.
- **Front corridor** (z 24..36): the length of both wings through the stair hall, ~250 long in total but never one
  sightline: it jogs 12 north at each wing joint (Kirkbride stagger) and the hall breaks it.
- **Rear corridor** (z 66..78): behind the hall from the west stair to the east stair. The theatre opens off its
  middle (Floor 1 = the pit, Floor 2 = the gallery).
- **Cross corridors** at x -70 (west) and x 90 (east) join front to rear: with them each side of the hall is a big
  corridor rectangle, so each floor has two kiting rings.
- **Side rooms** off every corridor, in pairs with a door between them or a second door onto the next corridor, so a
  side room is a dodge, never a trap. Some locked/boarded as dressing.
  - Floor 1: offices, records room (filing stacks), pharmacy (wire cage + hatch), staff room, kitchen, laundry (chute
    hatch), linen store, bathrooms (stall rows), boiler-room door, the maintenance workshop.
  - Floor 2: patient rooms (Ward A east, Ward B west), nurses' stations, doctors' offices, the doctors' observation room over the Vault Cell, the Head Doctor's office
    (lore), staff quarters, the old library, treatment rooms, the Warden's office over the entrance.
- **Floor 2 west hole:** in the middle of Ward B's front corridor the floor has fallen into the isolation corridor
  below (a ragged 12 x 14 hole, joists sticking out). The corridor detours round it through a pair of patient rooms;
  from below you look up at Ward B, from above down at the cells.

| Zone | Where (approx.) | Entry | Exits | Loop / centre object |
|---|---|---|---|---|
| Z1 Reception + stair hall (spawn) | F1, x -34..34, z 0..60; open to the roof over the stair well | spawn | E + W front-corridor doors, N link → rear corridor, grand stair → F2 | round the crashed elevator + the twin stairs |
| Z2 East wing | F1 east: front corridor with the sun porch, pharmacy, records on the garden side, the Day Room north of it; chapel 24 tall at the east end; east cross corridor | door 750 | sun porch → Garden, cross corridor → rear corridor, east stair → F2 | east ring; Day Room tables; pew block; Mystery Box home on the altar |
| Z3 Garden (airing court) | outside, x 34..164, z -50..0, 12-ft brick wall, boarded iron gate | debris 1000 (sun porch) / side door from Z1 | both | round a dry fountain in a cross of box hedges (4 tall, 3 thick); zombies climb in over the wall; iron gazebo in the far corner |
| Z4 Ward A | F2 east: front corridor + patient rooms both sides (in pairs), nurses' station, east cross corridor | stair gate 1000 (grand stair) | east stair → chapel, cross corridor → F2 rear corridor | F2 east ring; rooms let players dodge the Orderly |
| Z5 Isolation Wing | F1 west: the front corridor = the cell corridor (padded cells both sides), observation corridor behind the north cells, west cross corridor, hydrotherapy at the W end | door 1000 | cross corridor → rear corridor, west stair → F2, steam tunnel → Morgue | west ring; rubble under the hole |
| Z6 Theatre + rear corridors | rear corridor on F1 + F2 (x -104..140, z 66..78); theatre pavilion x -30..42, z 84..140; the maintenance workshop off the F1 rear corridor | debris 1250 from the hall's N link (the cross-corridor doors open with the zone) | gallery ↔ both F2 wings, chute → Morgue | round the table pit; gallery for ranged players; skylight above |
| Z7 Ward B | F2 west: front corridor + patient rooms, the floor hole, west cross corridor, doctors' offices | door 1250 (F2 rear corridor) / west stair | both | F2 west ring round the hole |
| Z8 Basement Morgue + generator | y -18, under the theatre | body chute 1250 / steam tunnel 1500 | both | double-sided body-drawer island + autopsy tables; generator room E |
| Z9 Sub-Level B (sealed until round 15) | y -42, under the morgue, ~80 x 74, 26 tall | stairs from the morgue, opened by the round 15 boss | none (final arena) | round a central cell block; gates the Warden slams; vault door on the N wall |
| Warden's office | F2 over the front entrance, off the stair landing | needs power | secret room behind it (tape-recorder egg) | its door faces the stair: seen from spawn |

**Rings:** F1 east + west (hall → front corridor → cross → rear corridor → N link → hall), F2 east + west (the same
upstairs, through the gallery), across floors (grand stair → Ward A → east stair → chapel → hall; west stair the same).
**Big loop:** Theatre → chute → Morgue → steam tunnel → Isolation. **Tension lane:** the body chute: 8 wide, sloped
concrete, one blind turn (Waverly Hills had a ~500 ft body tunnel). **Calm beat:** the garden.
**Costs rise outward:** 750 → 1000 → 1250 → 1500. Generator by round 3-4 for 2500 (Theatre + chute).

## Workbench: the maintenance workshop
- F1, north-east, off the east end of the rear corridor (x 96..140, z 84..112), beside the boiler room (the asylum's
  machine shop, where the staff fixed beds, pipes and locks). Opens with Z6; the benches need power.
- The **Gunsmith bench** and the **key-assembly jig** live here: one long steel-topped bench with a vise, a pegboard
  tool wall, a lathe and drill press, parts shelves, a caged work light (the hero light of the room), pipes from the
  boiler room through the wall.
- R11-14 key assembly: the team defends the workshop for ~45 s. Three ways in: two doors from the rear corridor and a
  loading door to the small service yard behind (2 zombie windows there), so the defence has to cover three sides.
- Landmarks + wayfinding by the Map 1 rules: the work light seen down the rear corridor, a few graffiti arrows.

## Vault Cell: the electrotherapy suite (Map 2's "bunker", indoors)
- The asylum's old shock-treatment room, F1 north-west, behind the west end of the rear corridor (x -104..-60,
  z 84..112), the mirror of the workshop on the east side. Two storeys tall (~28), vaulted plaster ceiling, white tile
  to the ceiling with the green band, a raised tiled floor in the middle where the Vault Cell stands.
- Dressing = real 1940s electrical apparatus, dead and dusty: a marble switchboard wall with knife switches and round
  dial gauges, cloth-wrapped cables in cleats running to the machine, ceramic insulators, a transformer cage, a
  treatment couch with leather straps (empty), a wheeled ECT cart. Only the Vault Cell glows.
- Floor 2 looks down into it: the doctors' observation room (behind the F2 rear corridor) has a long wired-glass
  window over the suite, so players upstairs see the machine's glow before they find the way in.
- Locked until power: chained double doors from the rear corridor + a side door from the west stair hall. When the
  generator comes on, the switchboard gauges flick, the knife switches spark once and the Vault Cell wakes (its idle
  colour cycle lights the white tile). Loop round the raised floor. Same machine and effects as Map 1.
- Alternative (underground): the elevator pit, a forgotten machine room under the crashed car, reached from the morgue.

## Round flow on the map (from the brief)
- R1-4 lights out: moonlight + a few amber battery lamps; 3 fuses spawn at random spots in Z1-Z7 (3-4 candidates per
  zone); fuse box on the generator (Z8). Power on → tubes flicker on wing by wing; Warden's office door, perks,
  the electrotherapy suite (Vault Cell) and the workshop benches work.
- Bosses: R5 Orderly (front-corridor straights with side rooms to dodge into), R10 Head Doctor (Theatre), R15 Patient
  (lights cut map-wide), R20 Warden (Sub-Level B).
- R11-14 key assembly: defend the maintenance workshop (~45 s).
- New zombie spawns the map must offer: Sleeper beds (Ward A + B rooms), cell doors that burst (Z5), body drawers (Z8),
  ceiling vents (wards, Isolation, Morgue), drops from Floor 3 (Floor 2 corridors, stair hall), garden wall climbs (Z3).

## Stations
- Mystery Box: home on the chapel altar; other spots: reception porter's lodge, garden gazebo, Ward B library, morgue.
- Perks (4): reception (by the front desk), Ward A nurses' station, garden colonnade, theatre scrub room.
- Vault Cell: the electrotherapy suite. Gunsmith + key jig: the maintenance workshop.
- Wall-buys: reception, east front corridor, isolation corridor, theatre gallery, Ward B, morgue.
- Zombie windows: reception front 4, Day Room 2, Ward A 4 + Ward B 3 (outer patient rooms), hydrotherapy 2, workshop
  yard 2; garden wall 3 climb spots.

## Look
- Kirkbride build: glazed tile wainscot to 4 ft (pale institutional green) + bone-cream plaster above, peeling to grey;
  terrazzo floors with brass strips in the hall and theatre, sheet linoleum in the wards, plaster cornices, tall
  arched barred windows. Real hardware, no glowing shapes.
- One light colour per zone: hall = cold moonlight through the arched window behind the elevator; wards = green-white
  tubes (some flicker, some dead); Theatre = the big multi-head surgical lamp (hero, power) under a skylight dome;
  Isolation = caged yellow bulkheads; Day Room = moonlit stained glass (blue + amber panes) + altar candles; workshop =
  one caged work light; electrotherapy suite = dark white tile lit only by the Vault Cell; Morgue = cold blue-white tubes over steel,
  amber work lamp at the generator; Sub-Level B = bare cage lamps, red alarm beacons only in the Warden's phase 2.
- Glow family: cold fluorescent white-green. Accent: amber (lamps, candles). Red stays for buyables (game.md).
- Grime = brown water stains, soot, mould, fallen plaster, paper drifts. No blood, no red streaks (moderation).
- Wayfinding: stencilled wing names over each door (SurfaceGui, our font) + a few survivor graffiti arrows
  (Shared.Modules.Graffiti), placed by the map lessons' wayfinding rules.

## Key props (real parts at real scale; judged in prop studio front + back)
- Hall: crashed cage elevator (3-floor lattice shaft, wrecked car, slack cables, counterweight, hanging gates), twin
  stair + balustrade, front desk with a glass hatch, wooden waiting benches, wheelchair, wall clock, notice board,
  boarded double doors.
- Wards: iron bed frames + thin mattresses, bedside cabinets, curtain rails, med cart, linen cart, IV stands, nurses'
  station counter with a pigeon-hole wall, laundry chute hatch.
- Offices + library: desks, filing cabinets, bookcases, typewriters, card catalogue, paper drifts.
- Theatre: operating table, multi-head surgical lamp, gallery rails + benches, instrument trolleys, anaesthesia cart,
  scrub sinks, glass-front cabinets.
- Isolation: padded cells (quilted canvas walls, heavy door with a T observation window + bolts), observation corridor
  windows, hydrotherapy tubs with wall-mounted controls, shower stalls.
- Workshop: steel bench + vise, pegboard tools, lathe, drill press, parts shelves, caged work light, boiler pipes.
- Garden: box hedges with clipped tops, gravel paths with brick edging, dry stone fountain, iron benches,
  gas lamp posts, a dead tree, iron gazebo, ivy on the brick wall, boarded iron gate, colonnade.
- Electrotherapy suite: marble switchboard with knife switches + dial gauges, cloth cables in cleats, insulators,
  transformer cage, strapped treatment couch, ECT cart, wired-glass observation window above.
- Upper floors: collapsed stair flight + rubble, the Ward B floor hole with broken joists, ceiling holes, open gates.
- Day Room + chapel: pews, altar, piano, card tables + chairs, old TV on a stand, bookcase, fireplace.
- Morgue: 3-tier body-drawer walls (door ~2.5 x 2.5, tray 7 long), autopsy tables with drain lips, hanging scale,
  diesel generator + day tank + fuse box (3 slots), pipe runs.
- Sub-Level B: raw concrete, iron cell gates, pipe galleries, a round vault door (~20 across) with wheel + bolts.

## Budgets
Whole map ≤ 230k tris, props ≤ 6k, hero ≤ 20k. Risk: two full floors of corridors. Answer: one modular kit per
repeating piece (corridor bay, patient room, cell, drawer bank), Floor 3 as a shell.
PointLights ≤ ~40, shadows only on the hero lights (surgical lamp, hall moonlight, workshop light, generator lamp, Vault Cell).

## Not this
- Not any existing asylum zombie map: one spawn (not two halves split by a door), Kirkbride wings, a basement descent.
- No neon/glowing shapes, no grey box rooms, no text in geometry, no gore, no dead ends (only Sub-Level B, the finale).

## Open (after the user's OK on this layout)
- Map 2 as `Level2` in the same place or its own place (affects the match loader + teleport to Map 3).
- New gameplay hooks for the contract (Lane A): cellburst, drawer, vent, ceilingdrop, sleeper bed, fuse spots, fuse
  box, key jig, sealed stair, slam gates, vault door, tape recorders, file / defib / syringe spots.
