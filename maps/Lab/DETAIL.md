# Lab detail review (Haiku agent 3, 2026-12-18, Lab.rbxl Edit, read-only) - FAIL

## Coincident copies
- `Structure.LiftCallTop` x6 at (-112.2,-41.6,442.2) and `LiftCallBottom` x6 at (-101,-61.6,427.6): LabRework vaultLift appends
  them every run (not under the LabRework model, so the rebuild doesn't clear them). Keep one, make it idempotent.
- Pit rail `Post` pairs at (-100,-44.25,400) and (-134,-44.25,400); `Spoke` pairs at (-108.2,-30.5,176.5), (-108.2,-30.5,204.5),
  (-17.2,-55.4,268.25), (17.6,-48.4,268.25), (139.6,-31.5,363.75).

## Bare walls
- Seen: Observatory stair tower `ObsTower_WS_*` (-40..-56, 468..490); cafe east end x~150 z 276..296.
- Scan, strong: `Server_WN_0` 128x44 at (2,-25,497); `VaultLift_WN_0` 60x49 at (-112,-42,461); the pit flight side walls.
- Scan only: `Wing_WS_5` (58,-44,202), `Quarters_WN_0` (-152,-34,393), `Ante_Vault` (0,-32,120), `Cafe_WN_3` (145,-35,391),
  `Lift_WN_0` (0,30,461).

## Z-fight (not seen by eye)
- ~1230 non-kit coplanar pairs, mostly roof-on-wall tops (ServerHall_Roof vs Server_WS_*, Wing_Roof vs Wing_WS_*), Jamb vs
  Header (Z2 (-25,-34,187), Z3 (-40,-54,201), Z7 (-54,-36,465)), Window_Quarters_2 V* parts (-74,-46..-34,307),
  `DeconStair_WELo_0` (-47,-57,192) vs ~11 Jambs.

## Float (LabZ1)
- BwDressLabDebris_C9 (-3.2,-45.4,156.7) .49; BwDressLabBay_C13 (-18.5,-42.3,128.7) .45; BwDressLabBay_C12 (-14,-44.1,147.9) .46;
  BwDressLabBore_C6 (3.9,-44,124.2) pipe 1.94.

## Open drop (lead's own check)
- Core ring 0: between the inner core wall (r 70) and the outer wall (r 76) is an open annulus down to the pit (-70). At the
  two openings in the inner wall (40..50 deg = the Rod Bay passage, 175..185 deg) the walkway's sides are open to it: the
  playtest agent fell at (40,-46,415). Close the sides of both passages (wall or rail + lip, r 70..76).

## Not checked
- Holes in render-only kit walls, poke-through, captures from 40 studs. Lavender columns in the Server hall / Power room
  (paint or light?).
