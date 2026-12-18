# Map 3 THE LAB: layout grammar + the sealed core boss (research, 2026-12-18)

Topic: how famous round-based and horror LAB maps build a ring around a sealed core, and how they stage a sealed boss
over many rounds. Inspiration only. We borrow patterns, never another map's layout, names or art.
Screens: `screens/map3research/layout/` (list in section 4). Source of truth for the zones and objectives is
`maps/Lab/DESIGN.md` (the user's PDF summary). This file adds the user's new direction: **round 25, a giant held in the
central CORE that breaks out at r25, core reached only from the far side, so you go round an outer ring.**

Scale used below: player 5.5 tall, corridor 10-14 wide, big halls 60-120, high roofs 30-60. Datum 0 = the ring floor =
the Vault Antechamber floor (built: `F = -46` in `maps/Lab/lab_z1.py`). Plan frame: **north up = walking in from the vault
(+Z in the build), east = right = -X in the build.** Core centre = plan origin (0,0) ~ build (0, F, 360).

---

## 0. What the references actually do (plan shapes, condensed)

Small sketches, from overhead maps and walkthroughs. `#` = solid / sealed, `o` = the hero object.

**Der Riese (WaW), screen 01.** Hub + edges. Spawn and the Mainframe sit in the middle. The map splits into a left and a
right branch that meet again at the power room on the far side. Three teleporter rooms on the edges each get "linked" to
the Mainframe, and only then does the centre's upgrade machine work. Grammar: **the middle is useless until you have
walked to every edge and back.** Mostly one-storey factory rooms with tight doors, plus one open yard.
```
   [TP-B]
     |
 [TP-C]--(MAINFRAME o)--+
     \       |          |
      left   spawn    right
        \____ power ___/
              [TP-A]
```

**Die Maschine (Cold War), screens 03, 03b, 03c, 04.** A small ruin on top, a lab bunker underneath. The bunker's heart is
a ROUND accelerator hall: an outer ring corridor, then an inner ring, then the core, and every ring has a **gap on one
side only**, so you walk most of the way round before you get in. Main Power is a separate room down a spoke, and the
upgrade machine comes back to the core after power. Purple fog, glowing ring, an open floor with pillars.
```
      .--------.
    .'  .----.  '.      outer ring, open gap at the SE spoke
   |  .' .--. '.  |     inner ring, open gap at the N
   | |  | o  |  | |
   |  '. '--' .'  |
    '.  '--- -'  .'
      '-------  -'---- spoke to Main Power / spawn
```

**Terminus underground (BO6), screen 12.** An octagonal ring corridor with three straight spokes into a round centre. The
north side carries a long approach (a gate / bridge). Under it, two irregular caves form open fighting pockets. A boss
lives in the sea all round the map and is glimpsed long before the fight. A mini-boss is "in containment" in the lab and
gets freed by the quest.
```
        ||
     .--==--.
    / \  |  / \       ring (octagon) + 3 spokes -> round hub o
   |   \ o /   |
    \ __|__ __/
     caves  caves
```

**Kino der Toten (BO1), screen 06.** A clean LOOP round a central auditorium. Lobby (spawn) leads to two sides (foyer and
dressing rooms / alley and back rooms) that meet at the stage, the hero room, at the far end. The stage holds the
teleporter to the upgrade machine. You see the auditorium early, but you reach the stage from the far side.

**Origins (BO2), screens 07, 18.** Six generators spread round a central dig site. Each generator must be powered and
then kept: zombies come to "take back" a generator, so there is a defend-and-recapture event. All six powered raises
the upgrade machine out of the central dig. Three giant robots walk across the whole map on a cycle. You see them from
almost everywhere, they stomp, and their path is a hazard. **A giant that is always on the skyline is the best
foreshadow there is.**

**Moon / Griffin Station (BO1), screen 02.** Lab wings on a chain: receiving, then tunnels, then an open biodome, then
the labs. Excavators drill into a zone on a timer: an alarm, a breach, the air goes, and the space changes mid-round
(a breach event). Tight tunnels open into one big glass dome. That is the choke-then-open rhythm.

**Ascension (BO1).** A launch pad with a huge rocket at the centre that you can see from every zone. Landers link the
edge pads. The rocket is the hero landmark and is used in the ending.

**Shadows of Evil / Revelations / Gorod Krovi (BO3).** A city hub with districts round it. Rituals in three districts
unlock the centre's rift. A huge creature crosses the sky and a dragon circles and perches on landmarks. The final boss
arena is a separate room reached only after the quest. Lesson: **the sealed thing is moved around between rounds, so
players keep re-noticing it.**

**Five (BO1).** Tight corridors and offices, elevators between floors, and a lab at the bottom with teleporters. It
shows how a corridor-only map feels: hard, chokey, lots of trap lanes. Use it in small doses.

**Black Mesa / Half-Life, Anomalous Materials + Lambda Core, screens 13, 14, 15, 21.** The test chamber is a tall
cylinder. A catwalk rings the upper wall, the control room above looks down through glass, and the experiment sits
dead centre. Lambda Core: you first restore coolant (pump and flood rooms round the base), then climb the reactor
chamber on platforms and catwalks spiralling round a central column, with the teleporter at the top. **Power-restore
steps happen round the outside, then the climb happens round the core itself.**

**Prey (2017), Talos I, screen 08.** The Lobby is a tall atrium hub: every wing has two or three ways in, with glass
overlooks. Typhon coral spreads and glows more as the story goes on, a diegetic countdown. Late in the game the
station is visibly gripped from outside, seen through the windows.

**Control, the Oldest House, screens 09, 10, 11.** A containment shaft (the Panopticon) many storeys tall, with ring
catwalks on every level and a control tower. Tall atria with stacked ring balconies. In the executive sector the
sunken centre is seen from a balcony ring. **Seeing the core from a ring above it, before you can get down to it.**

**RE2 NEST (Umbrella lab), screen 19.** A central main shaft (an atrium with a lift) with an east wing and a west wing
off it, gated by wristband levels. Clean white lab with orange floor lines. A mutating boss stalks the hub between your
trips into the wings. The way out is a final lift and train. Grammar: **one hub, wings gated by clearance level, the
escape lift as the last door.**

**Dead Space (Ishimura).** Decks on a tram ring. Each chapter restores one system (power, gravity, comms) and the ship
gets worse as you go. The Hive Mind is sealed at the end of the line.

**Lethal Company, screen 20.** Pulling the facility's power core (the Apparatus) kills every light and stirs the
facility. Taking the objective makes the place worse, right away.

**Pressure (Roblox, Hadal Blacksite), screens 16, 17.** Numbered rooms. Server rooms are rack mazes with glowing floor
panels. In the Searchlights "grand encounter" you repair 5 generators (8+ in multiplayer) in a big room while a giant
circles overhead and scans the floor with eye beams. It gets faster with every generator. Caught in a beam = harpooned.
Lockers and crates are the cover. **This is the best pattern for our defend-the-terminal steps.**

---

## 1. The 10 best transferable ideas

| # | Idea | Source | Why it works | On our map |
|---|---|---|---|---|
| 1 | **One spine sightline: spawn, then glass, then the giant, then the exit, all on one axis** | Ascension's rocket, Origins' giants on the skyline, Control's sunken centre seen from a balcony, Half-Life's control-room window | From second 1 the player knows what the map is about and where it ends. Every later glimpse adds to it. | Vault door, antechamber, the antechamber window, the Specimen Wing's biggest tank, the core's south viewport, the giant, the Observatory lights, the freight lift: all on x = 0. At round 1 you see the goal straight across the monster and have to walk all the way round. |
| 2 | **A ring with one gap: the core is sealed all round except the far side** | Die Maschine's concentric rings with a C-gap, Terminus' octagon ring + spokes, Kino's stage at the far end of the loop | Forces the full tour. The inner ring wall becomes a gallery of viewports, so the core is always beside you. | The core wall carries viewports into the Specimen Wing (S), Cafeteria (W), Server Room (N) and East Long Hall (E). The only door is the Rod Bay spoke on the north side. |
| 3 | **The edges "link" to the centre: progress is drawn on the floor toward the core** | Der Riese's teleporter links, Origins' 6 generators round the dig, Die Maschine's power spoke | Players see each step change the core. That is the most readable progress there is. | Each coolant cell (r1-4) and each hacked terminal (r6-9) lights a conduit run in the ring floor and ceiling that ends at the core wall. 3 + 3 lit lines meeting at the core = the "ready" state. |
| 4 | **The ring closes late, as a shortcut** | Kino's loop, Prey's two or three ways into every room, Dark-Souls-style one-way shortcuts | The early game is linear and readable. The late game gets the big training loop it needs. | The East Long Hall's blast door (half of the Decon Halls) opens from the server side when the 3rd upload finishes. Spawn to spawn becomes one ring, about 700 studs round at radius ~115. |
| 5 | **A diegetic countdown everywhere** | Prey's growing coral, Moon's excavator alarms, Origins' robot cycle | The breakout at r25 feels earned, not random. Players can read how close it is. | CONTAINMENT % boards in every zone (100 at r1, 0 at r25), the heartbeat BPM rising, 6 restraint clamps on the column (one snaps each round r19-24), cracks on the viewports at fixed rounds (section 3). |
| 6 | **Defend under a circling giant: faster each step** | Pressure's Searchlights grand encounter | Turns "stand at a terminal" into movement and cover. The giant is present before its fight. | During each upload (r6-9) the giant's eye beams sweep through the server room's core-side windows. The sweep gets faster with each upload done. Standing in a beam "marks" you (zombies faster at you for 5 s, no instant kill). Racks are the cover. |
| 7 | **The core interior is a vertical shaft with stacked catwalk rings** | Control's Panopticon, Half-Life's test chamber and Lambda reactor | The giant's scale reads best looking up. Catwalk tiers give the r25 arena levels, choke bridges and drops. | Core: 140 across, pit floor -24, catwalk rings at 0 / +18 / +36, 4 bridges (8 wide) to a 32-wide containment column, roof +90. |
| 8 | **A control room over the experiment, the exit behind it** | Half-Life's test-chamber control room, Prey's lobby overlooks, RE2 NEST's escape lift | The Director "watched it all", so the R20 fight behind glass makes sense, and the escape is the last door, past the boss. | Director's Observatory: glass room at +44 on the core's north wall, freight lift shaft directly behind it on the spine. |
| 9 | **Clearance gating: code, then rod, then keycard** | RE2 NEST's wristband levels, Der Riese's power before links | Each boss drop opens the next ring segment or the next core step. Players always know which door is next. | R5 Access Code opens the Server Room's terminals. The R10 Reactor Rod opens the Rod Bay into the core. R15 opens the Observatory. The R20 Keycard plus the giant's death powers the lift. |
| 10 | **Breach events that change the space mid-round, always telegraphed** | Moon's excavator breaches, Lethal Company's power pull, Pressure's lights | Rounds 16-24 need variety, not just more HP. A breach makes players re-route on a loop they know. | Tank breaches in the Specimen Wing (alarm + amber beacon 8-10 s first), coolant gas in the Decon Halls (vent or move), lights-out at R20 P3, viewport cracks that later become a reach hazard. |

Extra small ones worth keeping:
- **Choke, then open, then choke** (Moon's tunnels into the dome, Der Riese's corridors into the yard). Never two choke
  zones or two open halls back to back.
- **Move the giant between rounds** (Gorod's perching dragon). Each round it faces a different viewport. Players
  notice "it's looking at me now".
- **Continuity with Map 2:** the vault ending's tube shot already shows a waking giant silhouette (`d199c6e4`, "Vault
  tube v3"). Use the same black cut-out on a glow plate at core scale. That shot was the first foreshadow.
- **Naming caution:** `DESIGN.md`'s R15 "Specimen 13" sits very close to BO6's "Patient 13". Suggest a different
  number or name (our own twist rule).

---

## 2. Proposed plan for Map 3

### 2a. Plan (north up; not to scale, the numbers are studs)

```
                                N  (the FAR side)
                       +---------------------------+
                       | FREIGHT LIFT shaft 26x26  |  -> surface (sunrise). Powered only after r25.
                       +-------------+-------------+
     +--------------------------------|---------------------------------------------+
     |  SERVER ROOM (zone 5)  ~150 x 60, roof 32                                     |
     |  rack maze (racks 14 tall, lanes 8-10 = TIGHT)    cold-aisle catwalk +16      |
     |  T1 maze heart         T2 on the +16 catwalk      T3 at the north viewport    |
     |     [ROD BAY spoke 16w x 30, NW, 40deg off the spine]   [stair up to the Obs.] |
     +-----+----------\\----------------------+-------------------------------+-----+
     |CAFE |           \\    .----------.    | OBSERVATORY over the core     |EAST |
     |TERIA|        .---\\---'  +44 glass '---.  (zone 7) 60x30 @ +44        |LONG |
     |(z4) |      .'     ROD BAY door          '.                          |HALL |
     |80x  |     /    catwalk rings 0/+18/+36    \                         |(z2b)|
     |100  |    |   .------- bridges 8w ------.   |  <- E viewport          |12w  |
     |roof | W  |   |    CONTAINMENT COLUMN    |   |                         |x150 |
     |22   |vp->|   |    32 across   (GIANT o) |   |                         |roof |
     |box  |    |   '----------- --------------'  |                         |16   |
     |table|     \     pit floor -24, dia 140    /                          |BLAST|
     |loop |      '.        roof +90           .'                           |DOOR |
     |     |        '------.   S vp   .--------'                            |(opens
     +--+--+---------------|  coolant  |-------------------------------------+ after
        |   SPECIMEN WING (zone 3)  ~170 x 74, floor -8, ROOF 40                | hack)
        |   3 rows of tanks (8-10 across, 18 tall), lanes 12 wide              |  |
        |   BIGGEST TANK (20 across, 34 tall) on the spine   south gallery +12  |  |
        +-----------------------------+----------------------------------+----+  |
                                      ^ window = the spine sightline     |DECON |
                                      |                                  |HALLS |
                     +----------------+----------------+   decon door ->| (z2a)|
                     | VAULT ANTECHAMBER (zone 1, BUILT)|---------------->| 3 parallel
                     | 48 x 80, roof 28; airlock 22x18  |                | corridors
                     +----------------+----------------+                | 10-12 w,
                                      |                                 | roof 14,
                               vault door (Map 2)                       | UV gates
                                      S  (spawn)                        +------+
```

Route (the first time round, clockwise as seen from above):
**Antechamber, then the decon door (east), then the Decon Halls (south-east block, three narrow corridors joined by
U-turns), then down 8 into the Specimen Wing's east end, then west along the Specimen Wing, then the Cafeteria (west),
then the Server Room (north), then the Rod Bay into the Core (from the north = the far side), then the Observatory, then
the lift.** The East Long Hall (the Decon Halls' north half) joins the Server Room back to the Decon block once the
terminals are hacked. Then the whole ring is one loop.

### 2b. Zones, sizes, roofs, role

| Zone | Footprint (studs) | Floor / roof | Feel | Fight type | Objective in it |
|---|---|---|---|---|---|
| 1 Vault Antechamber (built) | 48 x 80 + 22 x 26 airlock | 0 / 28 (airlock 18) | heavy, red emergency | choke (the airlock) | spawn. The window = first sight of the core. Coolant cell spot A. |
| 2a Decon Halls | block ~100 x 110: 3 corridors 10-12 wide x ~100 long, U-turns 16 wide | 0 / 14 | white tile, UV gates every ~30 | **TIGHT**: trap lanes, one UV gate trap | Coolant cell spot B. Gas vent breach. |
| 3 Specimen Wing | ~170 x 74 | **-8 / 40** (high roof) | rows of glass tanks, cold light | **OPEN** lanes round tank blocks (mini loops) | coolant RIG at the core's south viewport (3 cells go in here), then backup power. R15 boss bursts from the biggest tank. |
| 4 Cafeteria / Break Room | ~80 x 100 + kitchen 30 x 30 | 0 / 22 (dropped ceiling broken open to 34 in the middle) | warm, wrecked, human | **OPEN** training circle round a table island. The kitchen is a choke. | Mystery Box. Coolant cell spot C. The W viewport. |
| 5 Server Room | ~150 x 60 | 0 / 32. Racks 14. Catwalk +16 | dark, glowing floor panels, cold fans | **TIGHT maze** + a mezzanine | 3 terminals (T1 maze heart, T2 catwalk, T3 at the N viewport). Defend the uploads under the eye sweep. |
| 2b East Long Hall | 12-14 wide x ~150, side pump rooms | 0 / 16 | long straight, pipes, frost | lane (long sightline) | sealed till the 3rd upload. Then it is the loop's back straight. |
| Rod Bay (spoke) | 16 x 30 | 0 / 24 | pressure door, crane rail | **CHOKE**: the only way into the core | needs the R10 Reactor Rod. The Vault Cell machine sits here after full power. |
| 6 Reactor Core | dia 140 (r 70, wall 6) | **pit -24 / roof +90**. Rings at 0 / +18 / +36 | the hero room | **OPEN + vertical**: bridges 8 wide (chokes), stairs between rings | lower the rod (crane on the +36 ring) and defend 45 s. Full power. The r25 arena. |
| 7 Director's Observatory | 60 x 30 | **+44** / 14 | glass front over the core | small, glass | R20 Director (P1 behind glass). The keycard. The lift door behind it. |
| Freight Lift | 26 x 26 shaft | 0 to the surface | | | the final ride at sunrise. |

Overall about 340 (E-W) x 425 (N-S) studs including the antechamber, with the ring's mid radius about 115 from the core
centre. The core's south face is at build z ~284, the Specimen Wing at z 210-284, and the server room at z ~446-506.

Rules from `vault/map-building.md` still apply: doorways >= 6 wide (ours 8-14), one main kitable loop (the closed ring)
plus small local loops, zombie spawn edges out of sight lines (tanks, vents, floor grates, the Decon gas vents), and
nothing blocking NavMesh paths. A room's inside shows from 120 studs, so the core viewports must stay drawn from the
whole ring.

### 2c. Choke / open rhythm round the ring
`Antechamber (choke: airlock) -> Decon (tight) -> Specimen (OPEN, high roof) -> Cafeteria (OPEN, low roof) -> Server
(tight maze) -> Rod Bay (choke) -> Core (open + vertical) -> Observatory (small glass)`. Back straight: East Long Hall
(lane). The two open halls sit next to each other on purpose: the Specimen Wing feels open because it is TALL, the
Cafeteria because it is WIDE and low. That contrast stops them reading as one space.

### 2d. Where the objective steps sit in space
- **Coolant cells x3 (r1-4):** random from 4 spots: antechamber, Decon U-turn, Cafeteria kitchen, Specimen gallery. All
  go into ONE coolant rig built into the core's south viewport in the Specimen Wing. Frost spreads across the glass
  per cell, the giant's glow turns from red to blue, and a floor conduit lights from the rig. Then **backup power**:
  ring lights on, the Decon UV gates live, the Server Room door can be bought.
- **R5 boss: Access Code**, then the terminals.
- **Hack 3 terminals (r6-9):** T1 deep in the rack maze (tight defence), T2 on the +16 catwalk (high ground, but two
  ladders to hold), T3 against the core's north viewport (open to the eye sweep: the scariest, so last). Each upload
  lights a conduit to the core wall. The 3rd opens the East Long Hall blast door, and the ring closes.
- **R10 boss: Reactor Rod**, then the Rod Bay door opens. **First time inside the core** (the scale reveal).
- **Lower the rod + defend ~45 s (r11-14):** the crane on the +36 ring lowers the rod into a slot beside the column.
  The defence holds the +36 ring and the bridges. Then **full power**: the field goes white-blue, the giant goes still
  (a false calm), and the Vault Cell wakes in the Rod Bay.
- **R15 boss** bursts from the biggest tank in the Specimen Wing (on the spine). Its death unseals the Observatory
  stair (Server Room NE corner, up to +44).
- **R20 the Director** in the Observatory: P1 behind glass, P2 leaps down onto the catwalk rings, P3 rips the reactor
  cables (lights out). That is the cause of the breakout countdown. Drops the **Keycard**.
- **R25 the core giant** (section 3). When it dies, the lift has power. Keycard at the lift, the lift rises, sunrise.

---

## 3. Round-by-round foreshadowing, r1 to r25

Tools used throughout: **(H)** heartbeat, a sub-bass thump at round start, heard map-wide, BPM rising. **(C)**
CONTAINMENT % on boards in every zone + the PA voice. **(V)** the viewports, with the giant behind murky glass (the vault
tube's black cut-out on a glow plate, at core scale). **(K)** 6 restraint clamps on the column. **(X)** cracks on fixed
viewports. Each step is small. The point is that something is new every round.

| Round | Core state | What players see / hear | Gameplay link |
|---|---|---|---|
| 1 | dormant, red glow | From spawn, through the window: the far glow and a vast still silhouette. (H) 30 bpm. (C) 100%. PA: "containment nominal". | coolant cell 1 |
| 2 | dormant | Frost breath leaks from the core's south vents into the Specimen Wing. A faint growl under the music at round end. | cell 2 |
| 3 | stirs | The first player to stand alone at any viewport: the eyes open as slits for 2 s (reuse the vault tube eye VFX), then close. Dust sifts. | cell 3 |
| 4 | sedated, blue | Cells in: frost spreads on the south glass, the glow turns blue. Backup power: lights die for 2 s at the switchover and (H) spikes once. (C) 96%. | backup power |
| 5 | blue | Boss round: the core strobes red at the boss's spawn. After the kill (H) settles. (C) 92%. | R5 Access Code |
| 6 | watching | It has turned to face the Server Room. Players notice the new pose. Eye sweep, slow, during upload 1. | T1 |
| 7 | watching | Eye sweep faster. (H) 40 bpm. A fist bump on the column glass, felt as a light camera shake. | T2 |
| 8 | testing | **(X) first hairline crack on the N viewport during the T3 upload.** Sweep fastest. Ring closes (East Long Hall). (C) 88%. | T3, the ring loop opens |
| 9 | testing | Spare round: the giant shifts to face the Cafeteria. Ring alarm test chirp. | |
| 10 | agitated | The Containment Chief arrives FROM the Rod Bay (its keeper). After its death a clamp alarm sounds for 3 s but nothing snaps (a false alarm). (C) 85%. | R10 Rod |
| 11 | close up | **First time inside the core:** the full scale (the giant ~45-55 tall, 6 clamps, chains). It tracks players on the bridges with its head. | rod placed |
| 12 | thrashing | During the 45 s defence it slams the column: a telegraphed ring shockwave (staggers players on bridges, 1.5 s warning glow). (X) second crack, S viewport. | defend |
| 13 | thrashing | A hand presses flat on the inside of the column glass, seen from the +36 ring. | |
| 14 | still, white | Full power: white-blue field, the giant hangs limp. Lights warm up, the Vault Cell wakes. (H) drops to 25 bpm: a **calm beat** after 13 rounds of build-up. (C) 90% (it went UP: players feel they won). | full power, Vault Cell |
| 15 | the answer | R15 boss bursts from the biggest tank, on the spine line. The core answers with one red pulse that runs round the ring's floor conduits. (C) 75%. The Observatory unseals. | R15 boss |
| 16 | awake | The eyes stay open as slits. A slow searchlight sweep through all 4 viewports every round (the "mark" rule). (H) 50 bpm. | more breaches |
| 17 | pushing | A tremor at every round end (dust, lamps swing). One core catwalk section sags (the arena changes before the fight). | |
| 18 | pushing | (X) spiderweb cracks on the S viewport, visible from spawn through the window. (C) 60%. Tank breaches more often. | |
| 19 | breaking | **(K) clamp 1 of 6 snaps**: a bang heard map-wide, plus a sparking stump. The boards add "RESTRAINTS 5/6". | |
| 20 | breaking | R20 the Director. P3 rips the reactor cables: lights out, the field drops to backup, the giant's eyes go wide. **Clamp 2 snaps.** (C) 45%. | Keycard |
| 21 | failing | The field flickers in sync with (H) 70 bpm. Containment Brutes start coming out of the Rod Bay. PA: "lift power rerouting... containment priority overridden". | |
| 22 | failing | **(X) a chunk falls out of the S viewport. Its hand reaches through** (a slow sweep hazard near that glass, with a clear warning). Clamp 3. | |
| 23 | critical | Core lights stay red. The ring alarm loops between rounds. PA: "evacuate". Clamp 4. (C) 15%. | |
| 24 | critical | Clamp 5. At round end the **heartbeat STOPS**: 5 s of dead silence (no music, no ambience), then round 25 starts. | |
| 25 | **BREAKOUT** | see below | the final fight |

### The breakout at r25 (how it plays)
1. **Round start:** all lights die. The silence breaks with one heartbeat at full volume. Clamp 6 snaps, and the column
   glass blows outward (slow motion 0.5 s for everyone, glass and fog into the core). Every viewport in the ring flashes
   white once. Players anywhere on the ring know it is out.
2. **Arena = the core**, which players already know from r11-14: pit floor, three catwalk rings, four bridges. The
   giant stands in the pit. Its head is level with the +36 ring.
3. **P1 (100-66%), still chained:** 2 chains still hold it to the column, so its reach is a known radius. Players shoot
   the chain anchors on the +18 ring (they have seen those anchors since r11). Zombies keep coming from the Rod Bay.
4. **P2 (66-33%), free:** it walks the pit and **smashes bridges and catwalk sections**, so the arena shrinks. Ground
   slams are telegraphed by a glow under its fists. The core floor ring round the broken column (circumference ~300 =
   ~20 s a lap) becomes the training loop.
5. **P3 (<33%), the climb:** it climbs the north wall toward the freight lift shaft / the Observatory (the escape).
   Players hold the +36 ring and the Observatory glass and drop the reactor rod back on it (a lever where they lowered
   it at r11), the final hit. It falls into the pit. Lift power comes back.
6. **Escape:** Keycard at the lift (Observatory, on the spine). Everyone on the platform, a short hold, the lift rises
   past the Observatory glass and the dead giant below, and the doors open on sunrise.

Failure: dying on r25 restarts r25 (as Map 2 does on r20). Hardcore = game over.

Reconciling with `DESIGN.md`: it says rounds 1-20 with the Director as the last boss. The user's new direction adds
r21-25 and the core giant. The Director stays at R20. His P3 is now **why** the giant gets out, and the Keycard alone no
longer opens the lift. That needs the lead's or the user's OK.

---

## 4. Screenshot list (`screens/map3research/layout/`)

| File | What it shows |
|---|---|
| 01_derriese_hub_three_teleporters_plan.jpg | Der Riese's loading-screen plan: the central Mainframe with arrows from three edge teleporters (link the edges to power the centre). |
| 02_moon_griffin_station_lab_wings_plan.jpg | A fan plan of Griffin Station: lab rooms chained by tunnels with door costs. Tight then open rhythm. |
| 03_diemaschine_bunker_ring_round_accelerator_minimap.jpg | Die Maschine's bunker minimap: spokes and rooms round a big round accelerator hall. |
| 03b_diemaschine_ring_zoom.png | The same, cropped to the plan. |
| 03c_diemaschine_concentric_rings_c_gap_core_fullres.jpg | Full-res: concentric rings round the core, each with a gap on one side (the "go round to get in" pattern). |
| 04_diemaschine_particle_accelerator_ring_concept.jpg | Concept art of the accelerator ring: a glowing curved containment wall, open floor, pillars, fog. |
| 05_diemaschine_lab_corridor_lockers_concept.jpg | A narrow lab corridor with numbered lockers, cracked floor and yellow lines (Decon Halls mood + width). |
| 06_kino_loop_round_central_stage_plan.jpg | Kino's guide plan: a loop of rooms round the central auditorium, the stage (teleporter) at the far end. |
| 07_origins_six_generators_round_central_dig.jpg | Origins: six generators round the central dig, with lines drawn from each to the centre (edges feed the core). |
| 08_prey_lobby_atrium_glass_overlook_concept.jpg | Prey's lobby concept: a tall atrium hub with glass overlooks (the Observatory feel). |
| 09_control_panopticon_containment_shaft_ring_catwalks.jpg | Control's Panopticon: a tall containment shaft with catwalks on many levels and a central tower (the core interior). |
| 10_control_research_hub_tall_atrium_ring_balconies.jpg | Control's research hub: stacked balcony rings round a tall void, light from above. |
| 11_control_sunken_center_seen_from_ring_balcony.jpg | Control's executive hub: a sunken centre seen from a ring balcony (see the core before you can reach it). |
| 12_terminus_underground_octagon_ring_three_spokes_core.jpg | Terminus' underground minimap: an octagonal ring with three spokes into a round hub, caves below. |
| 13_halflife_lambda_reactor_core_column_platform_ring_concept.jpg | Half-Life's Lambda reactor sketch: a central column with platform rings round it, people for scale. |
| 14_halflife_test_chamber_cylinder_catwalk_ring.jpg | Half-Life's test chamber: a tall cylinder, a catwalk round the upper wall, the experiment at the centre. |
| 15_halflife_test_chamber_control_room_window.jpg | The control room beside the test chamber (consoles + the window: the Observatory idea). |
| 16_pressure_server_room_rack_maze_lit_floor.jpg | Pressure's server room: a rack maze with glowing floor panels, a dark ceiling (Server Room look on Roblox). |
| 17_pressure_searchlights_giant_circling_overhead_art.jpg | Pressure's Searchlights art: a giant with eye beams that circles over the generator room (the defend-under-sweep idea). |
| 18_origins_giant_always_visible_on_skyline.jpg | Origins: a giant robot looming over the map from far away (an always-visible giant). |
| 19_re2_nest_clean_white_lab_reception.jpg | The RE2 NEST reception: a clean white lab, an orange floor line, recessed lights (clean-lab palette before the ruin). |
| 20_lethalcompany_apparatus_room_power_pull.jpg | Lethal Company: the room with the facility's power core (pulling it = lights out). |
| 21_blackmesa_lambda_reactor_climb_core_glimpse_video_frame.png | A frame from a Black Mesa Lambda Core walkthrough: climbing catwalks with the reactor ring glowing above (low-res video frame). |

Note: the wiki images were viewed in the built-in browser and saved from its screenshots (the image CDN blocks
scripted downloads), so each file is an 800x600 browser capture, not the original file.
