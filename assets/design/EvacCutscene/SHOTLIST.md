# Last Stop evac: v2 (2026-12-15, user rework of #666)

**A. ARRIVAL (World/EvacArrival, every player at once, server Services/EvacHeli run())**: the heli's arrival IS the
cinematic; there is no free-roam fly-in anymore. Radio LsHeli1-3 play over it (Config RadioAt). Players are frozen +
invulnerable (Services/Freeze until ArrivalTime 14.6). The ladder drop + its VFX are unchanged. Shots: FLYBY 0-5.1
(FOV 34->66, closest pass ~23 studs, whoosh + shake) | SHOULDER 5.1-9.2 | LADDER 9.2-12.9 (look up at the unroll,
eye ray-checked) | HORDE 12.9-14.6 (the boarding horde, Zombies.extra(6 + 4/player), spawned at HordeAt 12.9 and
shown running in) -> SealThud, the camera cuts back to each player's own view (controls restored).

**B-D. CLIMB (World/EvacCutscene, local, from the ladder prompt; CutTime 12.6 incl. a 0.4x slow-mo 3.6-4.15)**:
- 0-3.4 first-person climb, R6-style block arms (one sleeve + one glove block per arm, the player's sleeve + glove
  colours; user: "use our arm hand models r6 not r15") reaching up alternately to the rung over the eye; LowBreath ->
  ClimbBreath, ClimbGrunt + LadderCreak per pull, rope + wind; vignette rings, blur/grade pulse, roll + bob.
- 3.2 LEAP: a Blender clip (EvacZombieLeap) on Walker1 from the heap onto the right end of the rung at our boots (slow-mo); the look
  eases over the right shoulder + down (24-42 / 45-57 deg) with the eye still at the ladder, and back from 7.75.
- 4.0 GRAB: EvacZombieHang, one arm on the rung, legs kicking; the ladder springs (3 modes) kick left/right on the
  catch and every 0.5 s while it hangs; heart + breath. Dark outline (Highlight) keeps it off the heap.
- 5.45 DRAW: the viewmodel right arm + pistol up from low right; 6.35 ONE HEAD SHOT (PistolFire, flash, tracer,
  casing, the stock Blood.hit, no gore).
- 6.4 FALL: EvacZombieFall, ballistic, lands back-first (thud). 7.95 lift-off, 9.95 black, 10.35 ESCAPED card.

---

(v1 #666 shot list below, kept for history)

# Last Stop end cutscene: shot list (client World/EvacCutscene, server Services/EvacHeli)

Trigger: the player uses the ladder prompt (CLIMB TO ESCAPE). Local to that player, letterboxed, HUD + viewmodel off
(CamOverride), input locked, SPACE skips once seen (saved flag SeenEvacCut). The real heli's client drawing
(World/EvacHeli) is steered by the cutscene through `EvacHeli.cine` (pose, ladder drop, wind feel), so every existing
layer (rotor blur, downwash dust/rings/chips, searchlight, exhaust, nav/strobe, rotor + wash sounds) stays locked to it.
Server: the player is safe from the press (ForceField, Aboard: zombies skip them); counts as boarded at the end
(Config.CutTime or a skip). Times in seconds from the press.

| # | t | Shot | Camera | Heli | Layers + sound |
|---|---|---|---|---|---|
| 1 | 0.0-3.0 | FLYBY | low (1.6 over the lot), 70 studs out in front of the hover, still; whip-pans after the heli with lag, dutch 6 deg; FOV 74 | a pass from 260 out, 26 high, banked 25 deg, crosses over the camera at ~14 studs at t 2.1 | rotor + wash loud, a pass whoosh (CamWhoosh deep) on the closest point, shake 0.3 s, dust in frame |
| 2 | 3.0-7.6 | SHOULDER FOLLOW | on a spring off the right flank (behind the door, over the skid), looking forward-down over the nose; FOV 66 | banks round over the lot (roll 22 -> 0), flares nose-up into the hover spot | searchlight sweeping the lot + tower, rotor slap close, wind |
| 3 | 7.6-10.4 | PUSH-IN | from in front of the player (stand-in clone at the ladder foot looking up), 7 studs out -> into the head; FOV 66 -> 72 | holds the hover; the LADDER DROPS (re-unrolled from 7.9) and lands in front of the face at ~10 | ladder flaps + rope creak, groans start (the horde arriving) |
| 4 | 10.4-14.4 | CLIMB | first person on the ladder, eye 1.35 off the rungs, rising one rung (2.24) per 1.05 s hand-over-hand, roll toward the pulling hand 3 deg | hover, the ladder swaying (pendulum + wash flutter) | rope creak per grab, wind roar, groans swelling, zombies running in below (seen at the edges) |
| 5 | 14.4-16.0 | GRAB | the ladder JOLTS (kick 4 deg), camera looks down (0.7 s ease, overshoot) | - | zombie scream, rope snap/creak, body thump; the heap claws up below, one zombie hanging 2 rungs down |
| 6 | 16.0-18.6 | PISTOL | right hand lets go, the pistol comes up from low right (0.45 s), aims at its head, BANG at 17.0 | - | muzzle flash (Muzzle style kit), smoke, the real PistolFire + GunTailOut, existing Blood.hit mist (no gore), zombie lets go and falls into the heap (BodyThud) |
| 7 | 18.6-22.0 | LIFT-OFF | look back up at the heli, pistol away, climb a rung | lifts (+14 studs over 2.5 s), the heap falls away below | rotor swell, wind, white flash -> black card ESCAPED / NEXT: BLACKWELL ASYLUM at 21.2 |
| - | 22.0+ | OUTRO | door cam (DoorR, riding the real heli) looking down at the lot; WAITING FOR n SURVIVORS while others climb | the real heli (hover, then the climb-out) | until the results screen |
