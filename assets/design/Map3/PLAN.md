# MAP 3 "THE LAB": master build plan (lead, 2026-12-18 overnight)

Sources: the user's "DAWN MAP 3.pdf" (summary: maps/Lab/DESIGN.md) + the user's overnight brief + research in
`assets/design/Map3/research/` (00 infra, 01 layout + rounds, 02 Roblox build techniques, 03 props / VFX / core).
Reference images (not committed): `C:\Users\yaq\RobloxProjects\Outbreak-subbend\screens\map3research\{layout,roblox,props}\`.

## The user's brief (2026-12-18, verbatim where quoted)
- "make the whole of map 3 including the puzzles etc ... our spawn room and the airlock is already done" (LabZ1).
- "the main theme of this map will be the main boss zombie in the core that will break out of it at round 25, this is a
  round 25 map."
- "the middle part is accessed through the other side so you need to go around an outer ring"
- "make this quite a large place, high roofs aswell in most of it, a lab feel, tight in some places open in others."
- "Remember our building techniques, depth and whatnot ... bake in textures after"; "for vfx on parts of map to add
  some character and our texture bakes".
- Our own designs only: research is inspiration, never a copy of another game's layout, names or art.

## Lead decisions (the user is asleep and gave full control; flag these in the morning report)
1. Round 25 map. Bosses R5 Night Guard (Access Code), R10 Containment Chief (Reactor Rod), R15 the tank-born boss
   (RENAMED from "Specimen 13": too close to another game's "Patient 13"; working name **"The Overgrown"**), R20 The
   Director (his P3 rips the reactor cables = WHY the giant gets out; drops the Keycard), **R25 THE CORE GIANT breaks
   out** (working name **"Subject Zero"**). The lift needs the Keycard AND the giant dead. Failing r25 restarts r25.
2. Each map is its own PLACE (Config/Play). Map 3 is assembled in a NEW LOCAL place file, never published by us:
   `rojo build default.project.json -o C:\Users\yaq\RobloxProjects\Outbreak-lab\Lab.rbxl` (from the main checkout or a
   worktree on origin/main), open it in Studio, build the map there, save the FILE. The user publishes it as the Map 3
   place in the morning; Config/Play gets `{ Id = "Lab", ..., MapPlaceId = nil --TODO user publishes }` behind Locked.
3. Same world frame as LabZ1 so the antechamber + airlock kit drops in unchanged: floor F = -46 (LabZ1.apply anchor
   0,-46,121; +X = left walking in; the spine = x 0 running +Z north). Everything new is placed relative to it.
4. Taste rules: dark but readable; one glow family cold cyan-white -> sick green, hazard amber accent, UV violet only in
   decon gates, red only for emergency lights + buyables; no blood/red streaks on the map. Specimen tanks + observatory
   panes: tinted transparent SmoothPlastic, NOT Glass material (Glass hides particles/beams behind it: 02 research #6).

## Layout (adopted from research 01 section 2, roofs raised per the user: "high roofs in most of it")
```
                                N (far side)
                     [ FREIGHT LIFT shaft 26x26 ] (behind the Observatory, on the spine)
   +--------------------------------------------------------------------------------+
   |  SERVER ROOM (z5) ~150 x 60, roof 40: rack maze (racks 14, lanes 8-10 TIGHT),    |
   |  cold-aisle catwalk +16; T1 maze heart, T2 catwalk, T3 at the N viewport          |
   |       [ROD BAY spoke 16w x 30 = the ONLY door into the core]  [stair up to Obs.] |
   +-----+----------------------------------+------------------------------+-----+
   |CAFE |        REACTOR CORE (z6)          | OBSERVATORY (z7) 60x30 @+44  |EAST |
   |(z4) |  dia 140, pit -24, roof +90,       | glass front over the core    |LONG |
   |80x  |  catwalk rings 0/+18/+36, 4 bridges|                              |HALL |
   |100  |  8w to the 32-wide CONTAINMENT     |                              |(z8) |
   |roof |  COLUMN (the giant, ~45-55 tall)   |                              |14w  |
   |30   |  W/E/S/N viewports into the core   |                              |x150 |
   |     |                                    |                              |roof |
   +--+--+-------------| coolant rig (S viewport) |---------------------------+ 24   |
      |  SPECIMEN WING (z3) ~170 x 74, floor -8, ROOF 44: 3 rows of tanks, biggest     |BLAST|
      |  tank (20 across, 34 tall) on the spine; south gallery +12                    |DOOR |
      +-------------------------------+-------------------------------------+--------+-----+
                                      ^ the LabZ1 window (spine sightline)   | DECON HALLS (z2)
                  +-------------------+-----------------+   decon door ->   | 3 corridors 10-12w,
                  | VAULT ANTECHAMBER (z1, BUILT: LabZ1)|------------------>| roof 20, UV gates
                  +-------------------+-----------------+                   +------
                                 vault door (spawn, S)
```
Route first time round: Antechamber -> decon door (east) -> Decon Halls (tight) -> down into the Specimen Wing (open,
TALL) -> west -> Cafeteria (open, WIDE, Mystery Box) -> Server Room (tight maze) -> Rod Bay (choke) -> Core (open +
vertical) -> Observatory -> lift. East Long Hall (Decon north half <-> Server Room) opens after the 3rd terminal: the
ring closes into one ~700-stud loop. One spine sightline: vault door, antechamber window, biggest tank, the giant, the
Observatory, the lift, so players SEE the goal through the monster from round 1 and must walk all the way round.
Sizes ~340 x 425 studs overall; avatar 5.5; doorways >= 8; NavMesh paths never blocked; zombie spawn edges out of
sight lines (tank bases, vents, floor grates, the Rod Bay).
The existing LabZ1 "wing" behind the window (floor F-20, z 203..250, x +-28, tank rows) is the SOUTH END of the
Specimen Wing: extend it, keep its kit; the build session reconciles floors (research said -8; the built wing is -20).

## Objective chain (research 01 sections 2d + 3; rounds 1-25)
r1-4 coolant cells x3 (random from 4 spots: antechamber, decon U-turn, cafeteria kitchen, specimen gallery) -> the
coolant rig at the core's S viewport -> BACKUP POWER (ring lights, UV gates live, server door buyable). R5 Night Guard
-> Access Code. r6-9 hack T1/T2/T3 (defend each upload; the giant's eye sweep through the N viewport during uploads);
3rd upload opens the East Long Hall blast door. R10 Containment Chief (comes OUT of the Rod Bay) -> Reactor Rod ->
Rod Bay door opens (first time inside the core). r11-14 lower the rod (crane on the +36 ring) + defend ~45 s -> FULL
POWER (white-blue field, Vault Cell wakes in the Rod Bay; a calm beat: containment % goes UP). R15 The Overgrown bursts
from the biggest tank -> the Observatory stair unseals. r16-19 all types, breaches; clamp 1 snaps r19. R20 The Director
(P1 behind glass opening tanks, P2 Patient Zero on the catwalks, P3 rips the reactor cables: lights out, clamp 2) ->
Keycard. r21-24 failing containment (clamps 3-5, a chunk out of the S viewport, its hand reaches through r22, the
heartbeat STOPS at the end of r24: 5 s silence). R25 BREAKOUT (research 01 "The breakout at r25"): P1 chained (shoot
the chain anchors on the +18 ring), P2 free (smashes bridges/catwalks, the arena shrinks), P3 climbs toward the
lift/Observatory, players drop the reactor rod on it (lever at the +36 ring) -> dies -> lift power -> Keycard at the
lift -> the lift rises past the dead giant -> doors open on sunrise -> "You survived until DAWN".
Foreshadow tools every round: heartbeat (bpm by round), CONTAINMENT % boards in every zone + a PA voice, the
viewports (the giant = the vault tube's black cut-out at core scale, eyes = the library slit beams), 6 clamps, cracks.
Shared items (cells, rod, keycard) drop glowing where the holder died; progress server-side (late joiners).

## Hooks contract (the map build places these; the systems read only these)
All under `workspace.Map.Level1` (attr `Map = "Lab"`), Blackwell conventions (research 00 #2): zone Structure models
carry attrs `Zone` (number) + `Open`; buy doors/debris = anchors with `Cost` + `Opens`; `Level1.Spawns` parts with
attrs `Zone`, `Window`, `Burst`; per-zone `Bounds` ghost boxes. Zones: 1 Antechamber, 2 Decon, 3 Specimen, 4 Cafeteria,
5 Server, 6 Rod Bay + Core, 7 Observatory, 8 East Long Hall, 9 Lift.
`Level1.LabHooks` (Folder of invisible anchored CanCollide=false CanQuery=false parts, each with attr `Kind`):
- `CoolantSpot` x4 (attr `Spot` A-D), `CoolantRig` (3 sockets as child Attachments `Socket1..3`)
- `Terminal` x3 (attr `Id` T1/T2/T3; a ProximityPrompt is added by the system)
- `BlastDoorEast` (the East Long Hall door; attr `Opens` 8), `RodBayDoor` (Opens 6), `ObsStair` (Opens 7)
- `RodCrane` (the +36 ring crane head), `RodSlot` (where the rod drops), `RodLever` (the r25 drop lever)
- `Viewport` x4 (attr `Dir` N/E/S/W): centre of each core window, facing out
- `CoreCentre` (column centre on the pit floor; attrs `Radius` 16, `PitY`), `Clamp` x6 (attr `Id` 1-6, on the column)
- `ChainAnchor` x2 (+18 ring), `Bridge` x4 (attr `Id`; the part covering each bridge deck: the r25 smash removes it)
- `Board` xN (containment % SurfaceGui faces; attr `Zone`), `PA` x1 per zone (speaker point)
- `BoxSpot` x3+, `VaultCellSpot` (Rod Bay), `PerkSpot` x4, `PowerSwitch` (backup power at the rig),
- `LiftPlatform`, `LiftDoor`, `LiftTop` (where the ending camera rises to)
- `TankBig` (the biggest specimen tank, the R15 boss), `Tank` xN (breakable specimen tanks, attr `Row`)

## Sessions (parallel, own worktrees; each follows vault/lessons.md routing, its skill, its review list)
- **S1 Map build** (maps/Lab/*, src/server/Build/Lab*, src/client/World/LabFX*, Look/LookPilot entries for Lab zones):
  dawn-build + roblox-map-builder (Blender), the shared lab kit + trim atlas, every zone to full depth (bays, 3-band
  walls, 3-layer ceilings, light pools), texture bakes (LookLibrary LK_), ambient VFX with character (research 03 B),
  per-zone lighting groups (Backup/Main/Accent for the power states), the hooks above, preship gate + sweep + ONE
  playtest-reviewer pass. Assembles into Lab.rbxl (decision 2).
- **S2 Objective systems** (src/server/Services/Lab*, src/shared/Config/Lab*, client UI for boards/PA/prompts, Config/Play
  + Boss.MapOrder + Match round-25 rules): everything in "Objective chain" except the giant itself, reading ONLY the hooks
  contract; Dev hooks for every step (DevLab = "cells" | "power" | "code" | "hack:T1" | "rod" | "fullpower" | "r:<n>"...).
  Bosses R5/R10/R15/R20: stand-ins reusing existing boss rigs/abilities with new names + drops until their own looks are
  made (a later task); the R25 call goes to S3's API.
- **S3 The core giant** (src/server/Services/LabCore*, src/client/World/LabCore*, Config/LabCore): the giant (black
  cut-out look + eye VFX from World/VaultTube, at core scale ~50 studs), its per-round states r1-24 (table in research
  01 section 3: poses, eye slits, sweeps, clamps, cracks, hand through glass, heartbeat, containment %), and the r25
  breakout boss fight (P1 chained/anchors, P2 bridge smashes, P3 climb + the rod drop), exposing
  `LabCore.setRound(n)`, `LabCore.breakout()`, `LabCore.onDeath`.
Studio: one Studio place each at a time with TestLock (workspace attr) = the session name; Blackwell's place is NOT used
for Map 3 work (only its ending already shipped). Open PRs, the lead reviews + merges.
