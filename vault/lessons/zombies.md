# Lessons: zombies, bosses, ragdolls, rounds, spawns

## Movement + ownership
- Zombies near a player went CLIENT-owned (ownership resets to auto when an assembly changes): Mover re-claims every 0.5 s (SetNetworkOwner(nil) when auto).
- Never write a server-owned, unanchored root's CFrame on the client every frame (the boss crawled/froze then jumped; walking zombies froze on screen). Visual-only changes go on joints (Root Motor6D Transform); only ANCHORED roots (leaps) may be drawn from a shared curve. World/ZombieSmooth draws boss leaps only.
- A/B smoothness: count frames each on-screen walking root moves, probed at RenderPriority.Last, player teleported away (/open first) so the horde keeps walking.
- The boss's one colliding box is ~3x2x2 at HipHeight ~4: it meets things 3-6 studs up and steps onto anything lower; never too wide for doors.
- Pits are data (Zombie/Pits: footprint, deck height, steps exit, rim spots): Mover.clear refuses lines over a pit edge, a PathfindingModifier (ZombiePit cost 12) routes round the rim, a trapped zombie is walked straight (Mover.walk) to the steps (the navmesh has no path up 0.75-stud steps). A new sunken floor = a new Pits entry. Test on zombies already in Chase.
- Humanoid:ChangeState(FallingDown) works even with FallingDown disabled; getting up needs GettingUp enabled. Zombie states: Shared/Modules/Zombies.UNUSED_STATES.
- Animator.EvaluationThrottled stayed false at 100-130 studs: don't count on engine animation LOD.
- Knockback: setting a walking zombie's root velocity moves it ~0.4 studs (Humanoid ground control eats it; a LinearVelocity 1e6 got 1.6 of 5). Use Elements.shove (eased root slide, wall-checked, no bosses). Bench / admin Frozen anchors every zombie: unfreeze to test pushes (spawns resume).
- Stairs (Mover, 2026-12-11 motel): a path that "succeeds" can still cut onto a flight from the side (the navmesh counts the low stringer as floor): alignFlights re-enters each flight along its axis with a run-up; the 1.8 agent finds no path up a narrow stair, so a 1.2 agent is tried for the flight part only (whole narrow paths threaded gaps through mesh buildings). A goal 3+ above with no path yet = wait, never walk under it; claw (melee up) only <= 6.5 up and only when no path leads there.
- A start mid-flight snaps to the floor UNDER the stair: way[1] is below the feet and never "reached"; join the path where it passes at the zombie's level (motel: stood 25 s until the watchdog).
- step() is one loop over all movers: `continue`, never `return`, inside it (a return steered only the first zombie).
- Turning: blending the move vector passes through zero on a turn-round and flips the facing in a frame (boss root up to 1440 deg/s). The boss steers heading + pace apart (turn 5.5, cap 300 deg/s, pace 25% in a hard turn): yaw > 400 deg/s 77 -> 0 per 40 s chase. Walkers keep the blend: heading steering halved their stair speed.
- Test zombies on reachable ground (raycast the spawn spots): pool copings / sawhorse tops read as AI bugs. Debug: workspace DevAI = true -> zombie attrs AI (mover state) + AIReloc (why relocated).

## Bodies + kills
- NEVER hide some of a character's parts for perf (LocalTransparencyModifier): merged drawing breaks (60 -> 4 fps, draw calls up). Bodies stay whole at every distance; a zombie is ~77 parts, placing and shadowing it is the cost.
- Kills read at once: no stagger; the shooter's client runs the server's kill maths (Shared/Modules/Kill) and swaps in a local ragdoll the same frame (World/Ragdolls); the server ragdolls and gives the corpse to the killer (RagdollOwner). Ragdoll calls pause after 2 undos in 10 s or ping > 300 ms (a laggy link made an invisible horde pop up).
- Posture variety = C0 offsets per zombie on the shared clip (+ random phase and pace).
- BallSocketConstraint twist sign = +X rotation of Attachment1 vs Attachment0; R15 attachments have identity rotation (knee bend negative, elbow / hip flex positive); UpperAngle never limits bends about X.
- Corpse piles: lifetime shrinks with bodies within 14 studs (Config.Zombies.CorpsePile), 24-body map cap.

## Bosses
- Splash is measured from a boss's surface (Blast reach()), the struck zombie takes the full centre share.
- Boss core damage takes only a share of headshot upgrades and caps (Config/Boss HeadAddShare / WeakCap): check every new head upgrade against bosses.
- Anything that sweeps workspace.Zombies checks the Boss attr (the nuke killed bosses).
- Dead bosses stay anchored, every part CanCollide/CanTouch/CanQuery off, settled on the floor (a mid-leap death dropped into physics).
- Boss busy actions (slam, smash, spit) must reset the stall clock and the path (move.reset() after a leap): else the unwedge/watchdog fire mid-fight and he walks back to a waypoint behind him. Watchdog: a boss within 28 of its target is not stuck.
- Boss prowl orbit: glide the orbit/ring values (no per-tick flips) or he sidesteps at random.
- Map 2 rigs (Build/AsylumKit, 2026-12-13): keys <Kind>Boss / <Kind>Zombie. Extra kit groups (Gurney, IVStand, KeyRing, KeyClub) are looks-only boxes on a Motor6D named after the group (drive its Transform); the Warden's coat = parts with attr Layer "Coat" over a finished body. Boss.spawn looks up "Boss"..kind: boss-fx sets ModelKey (lead wires it). Designed eyes carry attr KeepColor (Rig.make skips them). Boss heads must read above the shoulders from the front (raise + a pale contrast part: cap, bandage); a dark coat needs a lifted base (5c5349; 34302c still read black even in daylight under ColorCorrection) + lighter wear/edge strips (8a7c6a).

## Rounds + spawns
- Objectives zombies attack = Brain.setLure({ part, pull, hit }) (Map 2 key jig): nearest() scores the lure at distance x pull, returns it with player nil, swing() calls hit (no Survivors.hurt); leapers skip it. Clear it (nil) when the objective ends.
- Boss kills -> map events: ServerStorage.Signals.BossDefeated(variantName, deathCFrame, round), made FindFirstChild-or-create by both sides; consumers dedupe (a part drops once) because Zombies.onBossDown also fires (~3.2 s later).
- Co-op spawns a group of one per player at different spawns (Rounds.groupSize / groupDelay).
- Round 1: zombies start ~10 s after the intro (Rounds.FirstSpawnGap), ~19 s after joining.
- Players spawn one Launch.play at a time: Launch.playAll -> Match.expect(#squad) sizes the formation first; slots = join order, kept for respawns.
- Bleed-out pauses while a teammate revives you (DownedUntil pushed like Freeze).
- Watchdog "fell out of the map" = min(spawn - 40, lowest zone box - 20): Map 2's Sub-Level B floor (y -46) sat under the old spawn - 40 line.
- Gate hooks (Services/Progress): Zombies.onBossDown(fn(tier, last, pos)) fires ~3.2 s after the kill (Pose.Length.Death); a locked zone (Unlocks.lockZone) never spawns or opens.
- 2026-12-11 (Blackwell R7): on a 180-degree stair the two flights sit side by side, so any flat "already past this waypoint" test (path join AND waypoint advance in Zombie/Mover) must also need a clear straight walk to the point it skips to; otherwise zombies aim through the balustrade and jam on the landing.
- Spawn points stand on their own floor (down-ray, ZombieSight), never world y 0: Blackwell's morgue / Sub-Level B ground spawns put zombies on the theatre floor overhead, in a shut zone, and the watchdog kept sending them back there (2026-12-12). A spawn whose way out crosses another zone carries `Via` = that zone and waits for it (Sub-Level B: Via 8, the seal opens on a boss kill even with the morgue shut).
- The navmesh runs through thin-walled hollow props (Last Stop Concession stand: paths in at one wall, out the other; the crowd jammed at the wall, 10 watchdog relocations a wave). Find them with a path scan (waypoints probed with GetPartsInPart against CanCollide parts) and give each a NavBody box (BuildLevel2 NAV_BODIES); fill a slot narrower than a body between a prop and a fence too.
- New types (dawn-zombie-type): Config/Zombies entry (Map / Grow / Placed / Model+Base+Dress), behaviour in Zombie/Kinds (place / prepare / tick), never inline in Brain. A placed (anchored) start must skip SetNetworkOwner (it errors on anchored parts). Anything parked "just over a ceiling" can stand in the room above (Blackwell morgue ceiling = theatre floor): park out of the map, appear at the hole.
- Stand-in dress (Zombie/Rig DRESS) on a baked body: recolour its cloth children, never a thin plate on the hit box (hides inside); a type must read from its silhouette at 20 studs (2026-12-13: the Nurse read as a plain walker, the Straitjacket's bound arms pointed up).
- 2026-12-13 (bw-pathing): on a multi-floor map weigh spawns by WALKED distance (Zombie/Travel, Spawns attr Walk; cached per spawn x 16-stud cell, measured in the background, cleared each round), never the straight line: a morgue spawn under the stair hall "looked" near and leash relocations were the top stall. Story ways in (Zombie/Entry cell/drawer/lift/hatch) stay anchored in group Climbing until they stand at attr Exit; Exit is what relocations and Travel use. Before/after numbers: dawn-studio-test "Zombie ways in".
- 2026-12-13 (bw-pathing): a scripted way in (drawer, hatch) must QUEUE (book a turn, wait hidden), never just read "busy": with few ways in per zone a wave overflowed to far spawns and leashed back (morgue 43/48 leashes -> 20; at a real 0.5 s gap 10/24 -> 19/24 came in on the right floor). Bench spawn rates: entry_bench GAP 0.15 = stress, 0.5 = solo late round, 0.25 = quad.
