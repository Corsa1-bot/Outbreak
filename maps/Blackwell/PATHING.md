# Blackwell zombie pathing + ways in

User ask (2026-12-12): "create pathing for zombies on map2 with the most optimised points of entry across map".
Code: `src/server/Build/BlackwellPathing.luau` (Edit-time, idempotent, called last by BuildBlackwell),
`src/server/Zombie/Entry.luau` (the story ways in), `src/server/Zombie/Travel.luau` (walked-distance spawn weights),
`src/server/Services/Zombies.luau` (small, commented hooks). Tools: `tools/review/entry_map.luau|.py`, `entry_bench.luau`
(flow in dawn-studio-test, "Zombie ways in").

## Rules the layout follows
- 2-4 ways in per open zone, on different sides of it, so nobody camps one corner; Floor 1 only (no playable Floor 2).
- Every way in is part of the story: boarded windows, padded-cell doors, morgue body drawers, the dead lift, the
  steam-tunnel hatches of the old Kirkbride heating tunnels (the "vents").
- None within 8 studs of a station, wall buy, buyable, pickup spot or the player spawn (the module prints `near:`).
- None in a dead end where a body coming in pins a player: they open onto rooms or corridor mid-lengths.
- The pool grows with the zones: a way in is used only while its zone is open (Sub-Level B: also its Via zone 8).
- The spawn picker weighs by how far zombies really WALK to the nearest player (Travel), not the straight line.

## Ways in (after)
| Zone | Ways in |
|---|---|
| 1 Stair hall + workshop | ZWindow9 (workshop, north), Lift_Hall (dead lift: over the crumpled car front), Hatch_HallSE |
| 2 Loggia + airing court | 2 garden-wall ground spawns (south) |
| 3 Rec hall + chapel | ZWindow10 (north), ZWindow11 (chapel east), Hatch_RecW, Hatch_Chapel (crypt end of the nave) |
| 4 Seclusion ward | ZWindow12, ZWindow13 (west), Cell_22/23/24 (padded cells; all three burst out at round start) |
| 5 Rear corridor, theatre, laundry, suite | ZWindow14 (laundry), Hatch_RearW, Hatch_RearE, Hatch_Suite (none in the boss pit) |
| 6 Warden gallery | none (a half level: reached from the theatre) |
| 8 Morgue + generator hall | Drawer_1-4 (body drawers, 2 per bank, outer columns), Hatch_Gen |
| 9 Sub-Level B | 2 ground spawns (Via 8) |

Removed: CellSpawn_22-24 (became the cell entries), Ground_Z8_-28 / Ground_Z8_28 (appeared out of thin air in plain
sight in the morgue).

## How each way in plays (Zombie/Entry)
- cell: starts at the back of its padded cell, sprints straight out through the 4-wide door (too tight for the path
  agent) to its Exit, then hunts. Round start: one per open cell at once.
- drawer: lies on the slab inside the bank; the drawer (front, handle, label, slab) rolls out 5 studs with it, it sits
  up and rolls off the side onto its feet; the drawer slides home 2.5 s later. One body per drawer at a time.
- lift: crouched in the wrecked car, hauls itself up over the crumpled front and drops into the hall.
- hatch: the iron lid bangs open on its hinge, it climbs up out of the tunnel, the lid drops shut.
All are anchored in group Climbing until they stand at attr Exit; relocations and the boss use Exit directly.

## Collision fixes (found by the entry map)
HallColumns, TheatreColumns and ChapelColumns are each one merged mesh on Box fidelity (collision_rules.json had no row
for them), so each was a solid invisible block: 24 x 18 round the lift 2 studs from the player spawn, the whole theatre
pit up to y 13.4 (the boss arena), a 17-wide wall across the chapel nave. The drawer banks' two open drawers stretched
their box 6 studs past the drawer faces. Fix: those meshes stop colliding; each column gets a 1.8 post, each bank a body
box + one box per open drawer (Structure.PathingColliders). collision_rules.json now sends them to "precise" for the
next kit prep, and `tools/review/sweep.luau` check `boxfill` flags any colliding Box mesh whose box is mostly empty.

## Map
Top-down: `maps/Blackwell/pathing_entries.png` (entry_map: grey = walkable, dark = blocked, orange windows, magenta
cells, cyan drawers, yellow hatches/ground, green lift, blue buyables, rings = 8 studs round stations).
Placed 2026-12-13 (apply in Edit): 15 ways in, every Exit on clear floor, none within 8 studs of a station, wall buy,
buyable or the player spawn (Hatch_HallSE moved to (31, 23): at (30, 29) it was 6.4 from Buy_Debris6_Z5).

## Numbers
Before = main (2026-12-13), solo, all zones open but 9, 2 Walker : 1 Runner, 75 s per run, player held at the spot.
| Zone (spot) | N | arrive | mean / median s | stuck/min | ms/plan | notes |
|---|---|---|---|---|---|---|
| Z1 hall | 24 | 24/24 | 26.9 / 21.1 | 9.8 | 83.5 | 9 leash relocations |
| Z2 loggia | 24 | 24/24 | 21.4 / 19.9 | 9.8 | 77.5 | stall (164, 3, -11) |
| Z3 rec | 24 | 24/24 | 24.8 / 22.9 | 9.4 | 118.1 | chapel window 53-63 s; pew aisle stalls |
| Z4 ward | 24 | 24/24 | 11.7 / 11.7 | 18.8 | 82.4 | 8 leash relocations |
| Z5 theatre | 24 | 23/24 | 22.6 / 24.8 | 4.0 | 74.6 | stall in the chute (6, -7, 126) |
| Z8 morgue | 24 | 24/24 | 24.6 / 16.2 | 6.7 | 98.9 | |
Steering 0.11-0.17 ms/frame. Before N=48 not run (Studio lock hand-off). After: AFTER_TABLE
