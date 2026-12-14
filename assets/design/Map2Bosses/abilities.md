# Map 2 (Blackwell Asylum) bosses: abilities, timelines, layers, numbers

Blackwell's bosses are picked when Level1 has the attr `Map == "Blackwell"`. Its lineup is R5 Orderly, R10 Head Doctor,
R15 Patient and R20 Warden (`Config/BossBlackwell`, `Boss.MapOrder`). Last Stop keeps its own bosses.

Code layout:
- Server: `src/server/Zombie/Bosses/<Name>.luau`, plugged into the generic `Zombie/Boss` run loop. The hooks are `new(ctx)` → `tick / target / pick / speed / died`.
- Client: `src/client/Boss/<Name>.luau`. It gets the `"<Name>.<Event>"` events, plus `track / untrack / impact / dead / start`.
- Shared client helpers:
  - `Boss/Kit` handles flash, rings, sparks, chunks, FOV, grade and edges.
  - `Boss/Room` grabs the room lights, drives them and restores them.

## Research (inspired by, never copied)

| Source | What it does well | What we took (the idea only) |
|---|---|---|
| DbD Hillbilly | ~2.5 s chainsaw rev, then a committed sprint that crashes into walls | A readable wind-up, a committed straight run, and a crash that stuns him. Our version is a gurney ram down a corridor whose lane lights up. |
| DbD Huntress | Hatchets thrown on an arc; the lullaby (45 m) is heard before she is seen | Lobbed projectiles that lead the target, and a sound signature that gives her away |
| DbD Doctor | Static Blast (2 s charge) and Madness tiers that distort what you see | Stacking doses that change the screen (green edges, a slow heartbeat). The tiers are doses, not illusions. |
| DbD Nurse | 2 s blink charge, 2-3 s fatigue after | A punish window after every big move (the Orderly's daze, the Patient's landing) |
| DbD Pyramid Head | Torment trails on the floor, cages | Gates and the map trapping you. The Warden's gates are cell bars dropping from the ceiling. |
| Outlast | Darkness, noise icons, night vision | The Patient's blackout. Noise is drawn as rings and makes the hunter come to you. |
| Alien: Isolation | Making noise draws the Alien to you | Shots, reloads and sprinting build up noise, and the Patient hunts whoever is loudest |
| RE2 Mr X | You hear his heavy footsteps before you see him | Each boss has its own footstep layer (boots, keys, bone clicks) |

Everything below is our own: numbers, shapes, counters, look.

## The method, per ability

Every ability has the same five stages:
- **anticipation**: the warning;
- **build**;
- **climax**: the hit;
- **release**;
- **linger**.

The layers are:
- core;
- body;
- glow;
- secondary (sparks, chunks);
- atmosphere (dust, mist, grit);
- room light (`Room`);
- sound;
- camera (kick, FOV, grade).

Light caps are peak 3.2 and range 18, with no more than 3 dynamic lights per effect.

---

## R5: THE ORDERLY (gurney ram)

He is a hulking attendant pushing a steel gurney. Stand-in model: BossBoulder ×1.1. ModelKey: OrderlyBoss.

Base numbers: HealthMult 1.3, speed 8 walking / 13 running, Slam every 10 s (7 s enraged), Smash 75.

**RAM**: every 7 s (4.5 s enraged). First ram at 3 s. Target range 14-75 studs.

| stage | time | what you see / hear |
|---|---|---|
| anticipation | 0 - 1.35 s | He grinds the wheels and stamps. The lane (a dark strip with red chevrons) lights up away from him, following his aim. It locks hard at 55% of the wind-up. The corridor lamps stutter in a wave running down the lane. Grit sifts off the ceiling, a squeal rises (pitch ×1.35), there is a breath, and the camera trembles within 18 studs. |
| climax | up to 2.4 s | He runs at 40 studs/s and can steer 20°/s. You hear the gurney roll-by. Sparks trail off the wheels and a dust wake follows him. Lamps he passes flare. If he passes close: a whoosh, a camera kick and FOV +4. |
| release: crash | wall | A white flash, a plaster plume blown out of the wall, 16 chunks, sparks along the wall, cracks, a floor dust skirt with a ring, and grit pouring off the ceiling. Lamps stutter within 36 studs. Sounds: metal crash, body slam, debris. Camera kick and grade by distance. |
| release: miss | | A skid: sparks, dust and a steel skid sound |
| linger | stun 2.6 s | He is dazed. Breath steams off him and he groans. |

Being hit by the ram does 55 damage and throws you clear (the push is applied on your client). You are staggered for 2.4 s: 0.3× speed and you take 1.4× damage.

Counter-play:
- Step out of the lit lane before it locks (it locks at 55% of the wind-up).
- Bait him into a wall: the crash stuns him for 2.6 s, and that is your damage window.
- Wide rooms favour him; side rooms and corners favour you.

## R10: THE HEAD DOCTOR (syringes + nurses)

A tall doctor in a stained coat with a hand bell. Stand-in model: BossBloat. ModelKey: HeadDoctorBoss.

Base numbers: HealthMult 1.35. He circles you at 16-32 studs.

**VOLLEY**: every 4.2 s (3 s enraged). Range 8-70 studs.
- Size: 3 syringes, or 5 when enraged, in a 10° fan.
- Flight: 48 studs/s on a lob. 45% of the syringes lead the target, and each misses by up to 2.5 studs.

| stage | time | what you see / hear |
|---|---|---|
| anticipation | 0.5 s | Syringes fan out between his fingers, each with a glint, and his muttering rises |
| flight | ~0.3-1.5 s | Each syringe is a modelled glass barrel with a green dose, a needle and a plunger. It flies needle first and leaves a mint trail with glints. You hear a whip on release. |
| release | land | Glass shards, a sedative splash, a green flash, a shatter and a hiss. The cloud blooms: flat floor mist, slow billows, motes, a breathing green light and a splat decal. |
| linger | 4.5 s | The cloud (radius 4.2) breathes and thins. The splash dries off. |

Each hit does 14 splash damage and adds a **dose**:
- First dose: sedated for 3.4 s at 0.62× speed.
- Each further dose: another -0.1× speed, up to 3 doses.
- Screen: green edges creep in with each dose, a slowed heartbeat plays, and the view sways on each beat.
- Standing in a cloud tops the dose up.

**NURSES**: every 22 s (15 s enraged). First call at 8 s.
- He calls 2 nurses, or 3 when enraged. At most 4 can be alive at once.
- Anticipation (1.1 s): the bell rings, the lamps round him sicken (dim and green), and green glows well up where the nurses will rise, with whispers.
- Release: mist bursts and they claw up.
- Healing:
  - A nurse within 18 studs heals him for 0.5% of his max health per second. You see a pulsing green tether from the nurse to his chest, with motes.
  - Fallback nurses (normal zombies, used until the Nurse type exists) instead carry an aura that heals other zombies within 12 studs for 6% per second. They show a green ring at their feet.

Counter-play:
- Strafe across the throws: the lead share is only 45%.
- Never stand in a cloud.
- Kill nurses first. A tether shows which nurse is healing him.

## R15: THE PATIENT (blackout + hunting by sound)

A starved, strapped-up thing that went through shock therapy. Stand-in model: BossAbom. ModelKey: PatientBoss.

Base numbers: HealthMult 1.15. Speed is 7 when idle and 15 when it hunts.

**LIGHTS OUT**: first at 4 s, then every 32 s (24 s enraged). The dark lasts 16 s (20 s enraged).

| stage | time | what you see / hear |
|---|---|---|
| anticipation | 1.3 s (+0.55 s lead) | It arches back with shock-therapy arcs crawling over it. The lamps near it buzz and stutter harder and harder (cold tint). The camera trembles. |
| climax | blast | The shriek: a low screech over an animal and gate-creak bed. Every lamp in the map surges with a white pop, then dies in a wave running out from it. Neon goes dead. The screen drops to a cold, drained, dark grade. You hear the power-down burst and breaker clunks. Anyone within 18 studs gets a soft stun. |
| linger | 16-20 s | Its cold eyes glow. Stray arcs flicker over it every 0.9-2.2 s, which is how you glimpse it. Your eyes adjust: a weak warm light appears round you after 1.5 s. Its throat clicks. |
| release | | The lamps stutter back on with failed strikes, and neon buzzes back. If it died, there is a surge first. |

**HEARING** (only in the dark):
- Noise builds per player:
  - shot: +2.2;
  - reload: +4;
  - sprinting: +1.6/s;
  - noise decays 55%/s.
- It hunts the loudest player once their noise is above 1.2. It only switches target if someone is 1.5× louder, and it hears up to 140 studs away.
- When hunting it moves at 11 walking / 21 running. When stalking it moves at 0.55×.
- Every noise draws a ring. A shot also draws a standing ring. Rings are red when they belong to the hunted player.
- The hunted player gets a heartbeat, pulsing red edges, and the click when it locks on.

**POUNCE**: every 3.4 s, at 7-24 studs. 0.5 s crouch, 0.62 s in the air, radius 7.5, 42 damage.
- Warning: a cold shrinking ring and its click.
- Landing: a cold flash, cracks, chunks and arcs.

Counter-play:
- In the dark, stop shooting and stop sprinting. Walk.
- Let a teammate be the loud one, and kite it round pillars.
- Reload before the shriek.
- The lights return after the timer, or at once if it dies.

## R20: THE WARDEN (lockdown, chain hook, shockwave)

The keeper of the asylum: a long coat (his look: it stays on all fight, user 2026-12-13) and a heavy keyring.
ModelKey: WardenBoss (KeyRing group on his left hip, KeyClub in his right hand).
Redesigned 2026-12-13 (user: "lets change wardens ability i dont like it and it doesnt work well"): the Alarm waves and
the Unchained speed-up / light flicker / coat tear-off are gone.

Base numbers: HealthMult 1.45, the hardest boss. The bar has marks at 50% and 20%. Phases 1 -> CHAIN HOOK -> SHOCKWAVE,
each change a roar (dust ring, grit off the ceiling). No speed buff in any phase. Numbers + dodge maths: Config/BossBlackwell.

**LOCKDOWN** (gates):
- Every 17 s in phase 1, every 26 s in phase 2, off in phase 3. First at 5 s.
- Wind-up 1.4 s, hold 9 s, drop 0.22 s.
- A gate does 30 damage plus a push if you are under it.

| stage | time | what you see / hear |
|---|---|---|
| anticipation | 1.4 s | He raises the keys (jangle and glints). Along each gate line: amber hazard dashes pulsing faster, a dark strip, and the ceiling track screeching and spitting sparks. Grit pours down the line and a ghost of the gate creeps down out of the dark. The lamps on the line dip amber. |
| climax | 0.22 s | The gate drops: a double metal slam with a long echo. Dust blows out both sides along its foot, with sparks at the spikes and chunks. The lamps within 40 studs stutter. Camera kick by distance. |
| linger | 9 s | Iron bars (corroded, with spikes, crossbars and a brass lock). Bullets stop on the bars. |
| release | 0.65 s | The gate grinds back up into the dark, with a jail-door rattle and grit |

Gate placement:
- One gate splits his prey from the nearest teammate. A second line is placed between the others.
- Solo: a gate 7 studs behind you.
- Gate width is clipped to the walls.

**CHAIN HOOK** (phase 2 every 9 s, phase 3 every 14 s; 10-46 studs, same floor):

| stage | time | what you see / hear |
|---|---|---|
| grab | 0-0.8 s | He reaches to his hip and pulls the key ring free (keys jangle). |
| whirl | 0.8-2.6 s | Ring overhead on its chain, sunk in his hips, body swaying each turn. Rattle loop rising + one deep whum per turn, a ribbon off the ring, dust stirred under him, lamps dip amber. The LINE on the floor (dark strip, rust links lighting outward, a hook ring at the end) follows his aim... |
| lock | 1.8 s | ...then locks 0.8 s before the throw: hot red flash + a chain jolt. Under a low ceiling the whirl is at head height out front. |
| throw | 2.6 s | Whips it down the line at 58 studs/s, 3.2 over the floor, up to 46 studs (walls and gates stop it). |
| hooked | +0.3 / 0.55 s | Clang + thump + sparks; 12 damage; the chain snaps taut (winch), you are reeled to 5.5 studs in front of him over the floor (dust wake), land dazed (1.2 s slow), and the club falls 1.35 s after the hook: 55 to everyone in front within 9. |
| miss | 0.7 s | It clatters down at the end of the line; he drags it back (scrape + sparks). |
| snap | | The chain is shootable while out: 3 hits of anything snap it (sparks per hit). Spark burst, links fly, the ring drops; whoever it held is freed; he staggers 1.8 s and takes x1.35 damage for 3 s (red pulse on him). |

Counter: sidestep the line after it locks (1.15 s to clear 3.5 studs at 20 studs out), or shoot the chain. One hooked at a time.

**SHOCKWAVE** (phase 3 every 8 s):

| stage | time | what you see / hear |
|---|---|---|
| raise | 0-1.2 s (2026-12-14: was 2.4) | Crouch (0.16), heave (0.5), overshoot past vertical (0.78), peak with the bit over his head (0.98), fast drive into the floor (1.2). The bit's head is a volume (white core < hot inner glow < big halo < slow-turning flare star < heat haze); arcs crawl up the haft and leap to the floor / his belt keys / hanging pebbles; 3 hot streaks spiral into the bit; embers spiral up round him; dust + grit drawn in off a 24-stud ring; pebbles rise. The charge BEATS 7 times, faster to the peak: every lamp in 56 studs drops on each gulp while the club flares, a heat ring under him pulses + throws a floor ring. Growl, grind, a reverse wind-suck swelling into the hit (QuakeDraw). |
| lines | 0-1.2 s | Three crack lines fan out 20 deg apart toward you, following his aim, locked 0.6 s before the slam (flash + clink), glowing hotter to the slam. |
| slam | 1.2 s | 7.2 studs ahead (kept as the user liked it): white-hot flash, shock ring + air ring, chunks, cracks, deep boom + clunk, camera kick; added: the hit-frame flash card, a white-hot inner ring, a wide dust ring, dust wall, slabs, embers, the pebbles flung, a glowing crater rim cooling over 2.6 s, decaying shake by distance, lamps surge 1.7x then buzz back. 40 within 4.5. |
| cracks | +~1.9 s | A fissure tears out along each line at 30 studs/s (up to 56; walls stop it, drapes down stairs): white-hot zig-zag + forks over a glowing bed, slabs heaved up then settling, embers + heat haze rising, chunks / puffs / sparks / brass keys at the front, a light riding the front; cools white -> orange -> red over 1.8 s. Caught: 40 + thrown up. |

Dodge maths (Config/BossBlackwell): a crack d studs out lands 1.2 + d/30 s after the lines show (0.6 + d/30 after the
lock); sidestep 0.16 s + ~0.3 s reaction < 0.6. Counter: jump it as it reaches you (judged when the front reaches you, with 0.3 s + ping grace for the server seeing you
late), or stand between the lines (past ~16 studs from the impact; closer in they overlap: jump).

## The Contract (for the warden-key agent)

- Every boss death fires `ServerStorage.Signals.BossDefeated:Fire(variantName, deathCFrame, round)`. The event is created idempotently in `Boss.defeated()`.
- While a boss is alive, Level1 has the attr `BossAlive = variantName`. It is cleared on death.
- This code does not unlock Sub-Level B.

## Sound (Config/Sounds; PSE via tools/fx/sfx.py, beds from APM / DistroKid)

| boss | footsteps | vocal | abilities | music |
|---|---|---|---|---|
| Orderly | OrderlyStep | OrderlyBreath | GurneyRoll (walk loop), GurneySqueal, GurneyRush, GurneyBump, OrderlyCrash, OrderlyWallHit, OrderlySkid | BossMusicOrderly (corroded industrial drone) |
| Head Doctor | DoctorStep | DoctorMutter (whispers) | SyringeThrow, SyringeShatter, SyringeHiss, DoctorBell, NurseRise, SedatePulse | BossMusicDoctor (APM Hell's Gate) |
| Patient | PatientStep | PatientBreath (vocal cords ticking) | PatientShriek + PatientShriekBody, PowerDown, PowerBreaker, PatientLock, PatientPounce, HuntedPulse | BossMusicPatient (APM Music Box Of Death) |
| Warden | WardenStep + WardenKeys | WardenRoar | WardenKeysRaise, GateTrack, GateSlam + GateEcho, GateLift; hook: ChainRattle, ChainWhum, ChainThrow, ChainClink, HookHit, HookThud, HookLand, ChainWinch, ChainDrag, ChainSnap; shockwave: QuakeStrain, QuakeRumble, ClubSlam, ClubClank, GroundCrack | BossMusicWarden (APM Skin Crawler) |
| Hollow (Map 1 R20) | | HollowScream + HollowShriek | HollowInhale, HollowBlast, CeilingGrit | (existing) |

Envelope check: run the dawn-sound-pick loudness envelope on each id. Any id that is silent or starts late gets a `StartAt`.

## Map 1 R20 Hollow scream v2

The user said the scream needs work, and it must never be a human yell. The new scream is in `Boss/Necro` and plays only for the boss. The players' Scream ability keeps the light version.

- **Anticipation** (0.75 s + Lead 0.9 s): a backwards wind-suck.
  - Air streaks and mist are pulled into her mouth from 14 studs, and floor dust is dragged inward in three tightening rings.
  - The lamps within 55 studs sag and turn violet.
  - FOV draws in by up to -5, and the floor trembles more and more.
- **Climax**:
  - A violet-white flare core at her mouth, and the lamps surge to 1.9×.
  - Rings and shells: two floor shock rings, an air ring, two ForceField shells, and a Glass shell (the air bends).
  - Ground: a dust ring at 2 and 7 studs, cracks and chunks under her, and grit pouring off the ceiling for the whole scream.
  - Sound: a low roar (animals and gate creaks, pitch 0.66), a high screech (pitch 0.52) and a tonal boom.
  - Camera: a kick, FOV +9, and a grade hit (contrast, cold tint, blur 10).
- **Hold** (5 s): the lamps stutter violet and dip on each pulse. A small floor ring plays each pulse, and the scream keeps sounding.
- **Release**: the lamps settle back over 1.2 s, the dust hangs, and grit trickles.
