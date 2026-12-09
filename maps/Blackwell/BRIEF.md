# Map 2 "Blackwell Asylum" (design brief, for the user's OK before any Blender work)

**Source:** the user's design PDF "DAWN MAP 2" (2026-12-09): abandoned psychiatric hospital at night, power out, tight
indoor corridors, flickering lights, a sealed vault under the morgue that leads to Map 3. Rounds 1-20, a boss every 5,
exit = the Warden's Key (4 parts). Research + sources: `REFERENCES.md`.
**Pipeline (same as Last Stop):** `roblox-map-builder` (headless Blender) → prop studio close-ups → layout script →
pre-ship gate (`vault/preship.md`) → upload → Studio build → hooks → playtest-reviewer PASS per zone.

## Archetype + how it differs from Map 1 (7 of 7 axes)
| Axis | Last Stop (Map 1) | Blackwell (Map 2) |
|---|---|---|
| Setting | open roadside lot, outdoors | a 3-storey Kirkbride-plan asylum (central block + wings) with a walled airing-court garden |
| Space | wide lots, long sightlines | a corridor network (front, rear, cross corridors on two floors) with side rooms; one small hedged garden as the only open air |
| Levels | flat + one bunker room | ground + first floor playable, second floor seen but cut off (stair collapsed), morgue basement, Sub-Level B |
| Light | sodium canopy + teal night | moonlight shafts through barred windows, then sick green-white tubes after power |
| Loops | pump islands in the open | a two-floor ring (grand stair up, east service stair down) + a loop round a centre object in every big room |
| Zombie entry | plank windows + ground | windows, garden wall climbs, cell doors bursting, body drawers, vents, drops through holes from the second floor |
| Hero | canopy / bunker | the crashed elevator in the moonlit stair hall (seen from spawn) |

## Building (1 stud ≈ 1 ft, avatar 5.5; north = +z)
- About 25% bigger than the first draft: ground footprint ~ x -124..150, z -50..140 with the garden (~274 x 190).
- Three storeys: ground y 0, first floor y 16, second floor y 32 (14 clear + 2 slab), slate roof above ~y 48.
  Only ground + first are playable. The grand stair's flight to the second floor has collapsed: a broken flight
  hangs from the landing, rubble on the first-floor landing, a gap players can't cross (player-only cap over it).
  The second floor is seen from below through the open stair well, the elevator shaft and holes in the first-floor
  ceilings (moonlight down through them); zombies drop through those holes (spawn kind `ceilingdrop`).
- **Elevator (hero):** a cage elevator shaft running all three floors in the middle of the stair hall. The car fell from
  the top and crashed at the bottom: roof caved, frame bent, one corner punched into the pit, the shaft's iron lattice
  torn and bowed out at ground level, the landing gates on floors 1 and 2 hanging open above, slack cables coiled on
  the wreck, the counterweight down beside it, plaster and glass around. Seen from spawn, lit by the moon through the
  tall arched window behind it; after power its broken call lamp sparks. The wreck is the hall's loop pillar.

## Layout
Kirkbride plan, the real asylum layout: admin block in the middle, wings out to each side, the operating theatre in a
rear pavilion, services and the morgue underneath. The most violent patients sat in the outermost wing, so the
Isolation Wing goes there. Real asylums also had walled "airing courts" where patients walked: that is the garden.

### Corridors (the backbone: most play happens in hallways, rooms hang off them)
All corridors 12 wide, 14 tall, tile wainscot, a ceiling lamp every ~16 studs (some dead, some flickering).
- **Front corridor** (ground, z 24..36): runs the length of both wings through the hall's E and W doors, ~250 long in
  total but never one sightline: it jogs 12 north at each wing joint (Kirkbride stagger) and the hall breaks it.
- **Rear service corridor** (ground, z 66..78): behind the hall from the hydrotherapy room to the chapel. Kitchen,
  laundry (chute hatch), linen store, staff toilets, the boiler-room door. The theatre opens off its middle.
- **Cross corridors** (ground, 12 wide): west at x -70 (through the cell block, past the observation corridor) and
  east at x 90 (at the wing jog, beside the Day Room), each joining front to rear. With the front and rear corridors
  they make a big rectangle on each side of the hall: the ground floor's two kiting rings.
- **Upstairs:** Ward A's corridor over the east front corridor, the east cross corridor repeated upstairs (to the
  service stair) and a rear first-floor corridor to the theatre gallery: a ring on the first floor too.
- **Side rooms** off every corridor, in pairs with a door between them or a second door onto the next corridor, so a
  side room is a dodge, never a trap: offices, records room (filing stacks), pharmacy (wire cage + hatch), nurses'
  station, staff room, linen and laundry, bathrooms (stall rows), treatment rooms. Some locked/boarded as dressing.

| Zone | Floor + footprint (approx.) | Entry | Exits | Loop / centre object |
|---|---|---|---|---|
| Z1 Reception + stair hall (spawn) | G, x -34..34, z 0..60; open to the roof over the stair well | spawn | E + W front-corridor doors, N link → rear corridor, grand stair → first floor | round the crashed elevator + the twin stairs |
| Z2 East wing | G: front corridor x 34..140 with the sun porch, pharmacy and records room on the garden side, the Day Room north of it; chapel 24 tall at the east end; east cross corridor | door 750 | sun porch doors → Garden, cross corridor → rear corridor, service stair → first floor | east corridor ring; Day Room tables; pew block; Mystery Box home on the altar |
| Z3 Garden (airing court) | outside, x 34..164, z -50..0, 12-ft brick wall, boarded iron gate | debris 1000 (sun porch) / side door from Z1 | both | round a dry fountain in a cross of box hedges (4 tall, 3 thick); zombies climb in over the wall |
| Z4 Ward A | first floor east: corridor + patient rooms both sides (in pairs), nurses' station, east cross corridor + rear corridor to the gallery | stair gate 1000 (grand stair) | service stair down to the chapel, rear corridor → theatre gallery | first-floor ring; rooms let players dodge the Orderly |
| Z5 Isolation Wing | G west: front corridor = the cell corridor (padded cells both sides), observation corridor behind the north cells, west cross corridor, hydrotherapy at the W end | door 1000 | cross corridor → rear corridor, steam tunnel → Morgue | west corridor ring; rubble from the collapsed floor above |
| Z6 Theatre + rear corridor | rear corridor x -104..140, z 66..78; theatre pavilion x -30..42, z 84..140 (pit on G, gallery ring at first-floor level) | debris 1250 from the hall's N link (the cross-corridor doors open with the zone) | gallery → Ward A, chute → Morgue | round the table pit; gallery for ranged players; skylight above |
| Z7 Basement Morgue + generator | y -18, under the theatre | body chute 1250 / steam tunnel 1500 | both | double-sided body-drawer island + autopsy tables; generator room E |
| Z8 Sub-Level B (sealed until round 15) | y -42, under the morgue, ~80 x 74, 26 tall | stairs from the morgue, opened by the round 15 boss | none (final arena) | round a central cell block; gates the Warden slams; vault door on the N wall |
| Warden's office | first floor over the front entrance, off the stair landing | needs power | secret room behind it (tape-recorder egg) | its door faces the stair: seen from spawn |
| First floor west | over Isolation | no access | - | collapsed: the hole drops rubble into the cell corridor |

**Rings:** east ground (hall → east corridor → cross → rear corridor → N link → hall), west ground (same through
isolation), two-floor (grand stair → Ward A → service stair → chapel → east corridor → hall), theatre (Ward A → gallery →
pit → rear corridor). **Big loop:** Theatre → chute → Morgue → steam tunnel → Isolation. **Tension lane:** the body
chute: 8 wide, sloped concrete, one blind turn (Waverly Hills had a ~500 ft body tunnel). **Calm beat:** the garden.
**Costs rise outward:** 750 → 1000 → 1250 → 1500. Generator by round 3-4 for 2500 (Theatre + chute).

## Round flow on the map (from the brief)
- R1-4 lights out: moonlight + a few amber battery lamps; 3 fuses spawn at random spots in Z1-Z5 (3-4 candidates per
  zone); fuse box on the generator (Z6). Power on → tubes flicker on wing by wing, Warden's office door, perks,
  Vault Cell, Gunsmith and the key bench work.
- Bosses: R5 Orderly (Ward A straights: 60-long corridor sections with side rooms to dodge into), R10 Head Doctor
  (Theatre), R15 Patient (lights cut map-wide), R20 Warden (Sub-Level B).
- R11-14 key assembly: key bench in the maintenance workshop beside the generator; the team defends the morgue
  (2 entrances, drawers spawning) for ~45 s.
- New zombie spawns the map must offer: Sleeper beds (Ward A rooms), cell doors that burst (Z5), body drawers (Z7),
  ceiling vents (Ward A, Isolation, Morgue), drops from the second floor (Ward A, stair hall), garden wall climbs (Z3).

## Stations
- Mystery Box: home on the chapel altar; other spots: reception porter's lodge, garden gazebo, hydrotherapy room, morgue.
- Perks (4): reception (by the front desk), Ward A nurses' station, garden (under the colonnade), theatre scrub room.
- Vault Cell: the hydrotherapy room (old treatment machines, power needed). Gunsmith: reception porter's lodge.
- Wall-buys: reception, Ward A corridor, isolation corridor, theatre gallery, morgue.
- Zombie windows: reception front 4, Day Room 2, Ward A 4 (outer patient rooms), hydrotherapy 2; garden wall 3 climb spots.

## Look
- Kirkbride build: glazed tile wainscot to 4 ft (pale institutional green) + bone-cream plaster above, peeling to grey;
  terrazzo floors with brass strips in the hall and theatre, sheet linoleum in the wards, plaster cornices, tall
  arched barred windows. Real hardware, no glowing shapes.
- One light colour per zone: hall = cold moonlight through the arched window behind the elevator; Ward A = green-white
  tubes (some flicker, some dead); Theatre = the big multi-head surgical lamp (hero, power) under a skylight dome;
  Isolation = caged yellow bulkheads; Day Room = moonlit stained glass (blue + amber panes) + altar candles; Morgue =
  cold blue-white tubes over steel, amber work lamp at the generator; Sub-Level B = bare cage lamps, red alarm
  beacons only in the Warden's phase 2 (light, never paint).
- Glow family: cold fluorescent white-green. Accent: amber (lamps, candles). Red stays for buyables (game.md).
- Grime = brown water stains, soot, mould, fallen plaster, paper drifts. No blood, no red streaks (moderation).
- Wayfinding: stencilled wing names over each door (SurfaceGui, our font) + a few survivor graffiti arrows
  (Shared.Modules.Graffiti), placed by the map lessons' wayfinding rules.

## Key props (real parts at real scale; judged in prop studio front + back)
- Hall: crashed cage elevator (3-floor lattice shaft, wrecked car, slack cables, counterweight, hanging gates), twin stair + balustrade, front desk with a glass hatch,
  wooden waiting benches, wheelchair, wall clock, notice board, boarded double doors.
- Ward A: iron bed frames + thin mattresses, bedside cabinets, curtain rails, med cart, linen cart, IV stands, nurses'
  station counter with a pigeon-hole wall, laundry chute hatch.
- Theatre: operating table, multi-head surgical lamp, gallery rails + benches, instrument trolleys, anaesthesia cart,
  scrub sinks, glass-front cabinets.
- Isolation: padded cells (quilted canvas walls, heavy door with a T observation window + bolts), observation corridor
  windows, hydrotherapy tubs with wall-mounted controls, shower stalls.
- Garden: box hedges with clipped tops, gravel paths with brick edging, dry stone fountain, iron benches, gas lamp
  posts, a dead tree, a small iron gazebo, ivy on the brick wall, boarded iron gate, colonnade along the wing.
- Upper floors: collapsed stair flight + rubble, broken ceiling holes, open landing gates.
- Day Room: pews, altar, piano, card tables + chairs, old TV on a stand, bookcase, fireplace.
- Morgue: 3-tier body-drawer walls (door ~2.5 x 2.5, tray 7 long), autopsy tables with drain lips, hanging scale,
  diesel generator + day tank + fuse box (3 slots), pipe runs, workshop bench.
- Sub-Level B: raw concrete, iron cell gates, pipe galleries, a round vault door (~20 across) with wheel + bolts.

## Budgets
Whole map ≤ 230k tris (the larger 3-storey shell is the risk: the second floor is a shell + what shows through the holes, no full rooms), props ≤ 6k, hero ≤ 20k. Repeating rooms (patient rooms, cells, drawers) come from one modular
kit each. PointLights ≤ ~35, shadows only on the hero lights (surgical lamp, hall moonlight, generator lamp).

## Not this
- Not any existing asylum zombie map: one spawn (not two halves split by a door), Kirkbride wings, a basement descent.
- No neon/glowing shapes, no grey box rooms, no text in geometry, no gore, no dead ends (only Sub-Level B, the finale).

## Open (after the user's OK on this layout)
- Map 2 as `Level2` in the same place or its own place (affects the match loader + teleport to Map 3).
- New gameplay hooks for the contract (Lane A): cellburst, drawer, vent, skylight, sleeper bed, fuse spots, fuse box,
  key bench, sealed stair, slam gates, vault door, tape recorders, file / defib / syringe spots.
