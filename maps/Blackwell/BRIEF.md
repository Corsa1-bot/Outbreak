# Map 2 "Blackwell Asylum" (design brief, for the user's OK before any Blender work)

**Source:** the user's design PDF "DAWN MAP 2" (2026-12-09): abandoned psychiatric hospital at night, power out, tight
indoor corridors, flickering lights, a sealed vault under the morgue that leads to Map 3. Rounds 1-20, a boss every 5,
exit = the Warden's Key (4 parts). Research + sources: `REFERENCES.md`.
**Pipeline (same as Last Stop):** `roblox-map-builder` (headless Blender) → prop studio close-ups → layout script →
pre-ship gate (`vault/preship.md`) → upload → Studio build → hooks → playtest-reviewer PASS per zone.

## Archetype + how it differs from Map 1 (7 of 7 axes)
| Axis | Last Stop (Map 1) | Blackwell (Map 2) |
|---|---|---|
| Setting | open roadside lot, outdoors | inside one big Kirkbride-plan asylum (central block + staggered wings) |
| Space | wide lots, long sightlines | 12-stud corridors, rooms 10-14 deep, sightlines cut by wing jogs |
| Levels | flat + one bunker room | ground floor, admin mezzanine, basement (morgue), Sub-Level B |
| Light | sodium canopy + teal night | moonlight shafts through barred windows, then sick green-white tubes after power |
| Loops | pump islands in the open | corridor ring through the wings + a loop round a centre object in every big room |
| Zombie entry | plank windows + ground | windows + cell doors bursting + body drawers + ceiling vents + the theatre skylight |
| Hero | canopy / bunker | the dead cage elevator in the moonlit stair hall (seen from spawn) |

## Layout (1 stud ≈ 1 ft, avatar 5.5; north = +z; ground floor y 0, ceilings 14)
Kirkbride plan, the real asylum layout: an admin block in the middle, wards stepping out to each side ("bat wing"),
the operating theatre behind, services and the morgue underneath. The most violent patients sat in the outermost wing,
so the Isolation Wing goes there.
| Zone | Footprint (approx.) | Entry | Exits | Loop / centre object |
|---|---|---|---|---|
| Z1 Reception + stair hall (spawn) | x -30..30, z 0..54; mezzanine y 14 | spawn | E door → Ward A, W door → Isolation, N corridor → Theatre | round the cage elevator shaft (10x10) and the twin stairs that wrap it |
| Z2 Ward A | corridor x 30..90 z 18..30, jogs north, x 90..140 z 30..42; rooms both sides | door 750 | E door → Day Room | patient rooms in pairs with a door between them (every room has 2 exits: dodge the Orderly's charge) |
| Z3 Operating Theatre | x -24..40, z 78..130 (link corridor z 54..78 under the Warden's office) | debris 1000 | back service corridor E → Day Room, chute N → Morgue | round the table pit; 2-tier viewing gallery ring (2 stairs) for ranged players |
| Z4 Isolation Wing | cell corridor x -100..-30 z 18..30; observation corridor behind the north cells; hydrotherapy room at the W end | door 1000 | observation corridor back to Z1, steam tunnel stairs → Morgue | cell corridor + observation corridor make a ring |
| Z5 Chapel / Day Room | x 140..180, z 6..66, 24 tall | door 1250 (Ward A end) | NW door → service corridor (Theatre) | round the pew block; Mystery Box home on the old altar |
| Z6 Basement Morgue + generator | y -18, under the theatre | body chute 1250 (from Theatre) / steam tunnel 1500 (from Isolation) | both | round a double-sided body-drawer island + autopsy tables; generator room E |
| Z7 Sub-Level B (sealed until round 15) | y -42, under the morgue, ~76 x 70, 26 tall | stairs from the morgue, opened by the round 15 boss | none (final arena) | round a central cell block; cell gates the Warden slams shut; vault door on the N wall |
| Warden's office | mezzanine y 14, above the theatre link | needs power | secret room behind it (tape-recorder egg) | small room, seen from spawn |

**Main loop:** Reception → Ward A → Day Room → service corridor → Theatre → Reception. **Big loop:** Theatre → chute →
Morgue → steam tunnel → Isolation → Reception. **Tension lane:** the body chute: 8 wide, sloped concrete, one blind turn,
right after the bright theatre (real asylums had one: a ~500 ft body tunnel at Waverly Hills).
**Costs rise outward:** 750 → 1000 → 1250 → 1500. A team reaches the generator by round 3-4 for 2250 (Theatre + chute).

## Round flow on the map (from the brief)
- R1-4 lights out: moonlight + a few amber battery lamps; 3 fuses spawn at random spots in Z1-Z5 (3-4 candidates per
  zone); fuse box on the generator (Z6). Power on → tubes flicker on wing by wing, Warden's office door, perks,
  Vault Cell, Gunsmith and the key bench work.
- Bosses: R5 Orderly (Ward A straights: 60-long corridor sections with side rooms to dodge into), R10 Head Doctor
  (Theatre), R15 Patient (lights cut map-wide), R20 Warden (Sub-Level B).
- R11-14 key assembly: key bench in the maintenance workshop beside the generator; the team defends the morgue
  (2 entrances, drawers spawning) for ~45 s.
- New zombie spawns the map must offer: Sleeper beds (Ward A rooms), cell doors that burst (Z4), body drawers (Z6),
  ceiling vents (Z2, Z4, Z6 corridors), skylight drop (Z3).

## Stations
- Mystery Box: home on the chapel altar; other spots: reception porter's lodge, hydrotherapy room, morgue.
- Perks (4): reception (by the front desk), Ward A nurses' station, Day Room, theatre scrub room.
- Vault Cell: the hydrotherapy room (old treatment machines, power needed). Gunsmith: reception porter's lodge.
- Wall-buys: reception, Ward A corridor, isolation corridor, theatre gallery, morgue.
- Zombie windows: reception front 4, Ward A 4 (through the outer patient rooms), Day Room 2, hydrotherapy 2.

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
- Hall: cage elevator (shaft cage, stuck car, cables, gate), twin stair + balustrade, front desk with a glass hatch,
  wooden waiting benches, wheelchair, wall clock, notice board, boarded double doors.
- Ward A: iron bed frames + thin mattresses, bedside cabinets, curtain rails, med cart, linen cart, IV stands, nurses'
  station counter with a pigeon-hole wall, laundry chute hatch.
- Theatre: operating table, multi-head surgical lamp, gallery rails + benches, instrument trolleys, anaesthesia cart,
  scrub sinks, glass-front cabinets.
- Isolation: padded cells (quilted canvas walls, heavy door with a T observation window + bolts), observation corridor
  windows, hydrotherapy tubs with wall-mounted controls, shower stalls.
- Day Room: pews, altar, piano, card tables + chairs, old TV on a stand, bookcase, fireplace.
- Morgue: 3-tier body-drawer walls (door ~2.5 x 2.5, tray 7 long), autopsy tables with drain lips, hanging scale,
  diesel generator + day tank + fuse box (3 slots), pipe runs, workshop bench.
- Sub-Level B: raw concrete, iron cell gates, pipe galleries, a round vault door (~20 across) with wheel + bolts.

## Budgets
Whole map ≤ 230k tris, props ≤ 6k, hero ≤ 20k. Repeating rooms (patient rooms, cells, drawers) come from one modular
kit each. PointLights ≤ ~35, shadows only on the hero lights (surgical lamp, hall moonlight, generator lamp).

## Not this
- Not any existing asylum zombie map: one spawn (not two halves split by a door), Kirkbride wings, a basement descent.
- No neon/glowing shapes, no grey box rooms, no text in geometry, no gore, no dead ends (only Sub-Level B, the finale).

## Open (after the user's OK on this layout)
- Map 2 as `Level2` in the same place or its own place (affects the match loader + teleport to Map 3).
- New gameplay hooks for the contract (Lane A): cellburst, drawer, vent, skylight, sleeper bed, fuse spots, fuse box,
  key bench, sealed stair, slam gates, vault door, tape recorders, file / defib / syringe spots.
