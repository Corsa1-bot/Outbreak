# Map 3 bosses: their OWN abilities (r10 Chief, r15 Overgrown, r20 Director)

User 2026-12-19: "the ability for the boss1 is good but the others have such low quality copied abilities, change it up
for the other 3 bosses". The Night Guard keeps the Orderly brain. The other three get their own brains:
server `Zombie/Bosses/<Chief|Overgrown|Director>`, client `Boss/<same>`, numbers in `Config/BossLab`,
clips + STYLEs in `Modules/BossPose`. Each one is tied to who the boss is and to the Lab's story.

## What the other bosses already do (we must not repeat any of it)

| Boss | Its mechanics |
|---|---|
| Behemoth | leap slam (radius plus concussion), smash, enrage roar |
| Boulder | lane charge (stagger, dazed on a wall), leap slam |
| Swell | lobbed acid (melt DoT), acid puddle, toxic death cloud, acid rain |
| Hollow | summons skeletons, roar stun with hold pulses, lunge reap |
| Orderly / Night Guard | thrown prop down a locked lane, then a leap lunge onto a landing ring |
| Head Doctor | syringe fans, sedative slow clouds, Nurse summons that heal him |
| Patient | map blackout, hunts by noise, pounce |
| Warden | iron gates split the team, chain hook pull (shoot the chain), shockwave cracks you jump |
| Subject Zero | column slam ring, reach swipe, bridge smash, shootable chain anchors, eye-beam sweep that marks you, the climb |
| All | the shared arm sweep (melee) |

## Rules every ability follows

- A telegraph of at least 0.6 s, readable in the dark: a floor graphic, a light beat and a rising sound. The glow is amber, green or cyan, never red.
- The hit is server-authoritative and judged on feet and line of sight.
- Damage is in the old round's band, multiplied by tier (`ctx.hit`).
- Works solo and in a 4-squad.
- Works in narrow halls, on the core rings and on stairs. Every placement is a ray onto the real floor, walls clip it, and other floor levels are skipped.
- FX are anchored to named attachments with fallbacks (see the end of this doc).

## THE CONTAINMENT CHIEF (r10)

He is the keeper of the Rod Bay, in an inflated hazmat suit with a prod and an air pack. **He controls space: he contains you.**

| Ability | Tell | Hit | Counterplay |
|---|---|---|---|
| CONTAINMENT CELL | Left hand flings 3 pylons round you (lands 1.35 s). The field charges for 1.4 s: arcs, an amber floor triangle and a whine. | It seals: player walls (bullets pass). Inside you take 5 every 1.5 s, then a PURGE of 28 at 6 s. | Step out before the seal (6.5 studs). Or shoot ONE pylon (4 hits): the cell drops. A teammate can shoot it from outside. |
| DECON FOAM | He braces and levels the prod (0.7 s). An amber lane follows his aim, then locks. | The stream lays a foam strip (34 x 5). It is wet for 1.1 s, then SETS: anyone in it is encased (16 damage, legs stuck 1.6 s). The set foam stays as a 2.6-high ridge for 7 s (players only). | Step off the strip before it sets. Jump the ridges. |
| DECOMPRESSION | Pack valves shriek, vapour is sucked in, he hunches (1.0 s). Only when someone hugs him. | A radial air blast: 16 damage (24 within 8 studs) and a strong shove away from him, within 18 studs and line of sight. | Don't hug him, or be out of 18 when the valves scream. |
| **P2 RUPTURE (50%)** | The left tank bursts: a shell flies off and a jet vents for good. He staggers 2.4 s. | Cell seals faster (1.0 s), foam sprays a V of two lanes, decompression comes sooner. | The stagger is your opening. |

## THE OVERGROWN (r15)

The spore specimen burst out of TankBig, with feeding tubes and a fungal club arm. **It grows: it is under the floor, in the pods, in the web.**

| Ability | Tell | Hit | Counterplay |
|---|---|---|---|
| BURROW | Club into the grates, it sinks (0.9 s). A cracking mound with spores runs under the floor after you (17/s, tracks 2.4 s). The ring LOCKS: green ring and tendril tips (0.85 s). | It erupts: tendrils in a 7-stud ring, 38 damage and you are thrown up. It surfaces there. | Keep moving while it tracks, then leave the ring after the lock. It can't be shot under the floor. |
| SPORE PODS | It rears and the back vents swell (0.8 s). Pods are lobbed near each player (2 + 1 per extra player, max 5). | Each pod ripens for 7 s (swelling, a faster pulse). If ripe, it bursts into a thick spore cloud: radius 8, 6 s, 6/s. | Shoot the pods (3 hits): they pop harmlessly. Stay out of the clouds. |
| ROOT FEED | It drives the club into the floor (0.9 s) and roots bulge out. | A CHANNEL of 4.5 s: a web spreads from it (6/s, up to 22). On the web you lose 3/s and walk at 0.6; it heals 0.25%/s, plus 0.5%/s for each player on the web. | INTERRUPT it: deal 3.5% of its max health during the channel. It is torn out and dazed 2.2 s, taking x1.25 damage. Or stay off the web. |
| **P2 BLOOM (50%)** | It splits open: a green flash, spores, the room lights turn sick green. | 3 pods sprout round the arena at once. From then on the burrow is faster (21/s) and leaves a tendril trail behind the mound (hits 1 s later), and pods ripen in 5.5 s. | |

## THE DIRECTOR (r20)

He is wired into the facility and runs the building. Phase 3 is his reactor-cable rip: the model attr `Phase = 3` makes Services/Lab cut the power and snap clamp 2, unchanged. **The building is his weapon.**

| Ability | Tell | Hit | Counterplay |
|---|---|---|---|
| SENTRY LAMPS | His left hand goes up and the crown flashes (1.2 s). Lamps unfold from the ceiling near you (2, 3 in P2; 18 studs up at most). | Each cold-cyan spot (radius 3.2) slides after its player at 8.5/s (you walk 16). A lock meter fills in 1.0 s while it is on you, then a 3-round burst of 7 each. Lamps last 9 s. | Keep moving, put something between you and the lamp, or shoot a lamp (3 hits). |
| GRID OVERLOAD | He drives the cable into the floor (0.8 s). | The floor within 30 studs becomes 7-stud cells. Beats light in PATTERNS (checkerboard, then the inverse; P2+ rings and a cross): 0.9 s glow, then 24 damage on every lit cell. 3 beats (4 in P3). | Read the pattern and stand on dark cells. Jumping does not save you. Cells on other floor levels stay dark. |
| SECURITY PLAYBACK | A cyan camera scan sweeps over everyone (0.9 s, the REC tone). | A hologram of each player replays their own path 2.4 s behind them for 4.5 s, freezing the floor where it walks: 8 damage each touch (radius 3.2, every 0.9 s at most: at most 5 hits on someone who stands in it). | Keep moving and don't double back over your trail. |
| **P2 OVERRIDE (50%)** | A PA klaxon, the room lamps flip to his cold cyan. | 3 lamps, ring and cross patterns. | |
| **P3 MELTDOWN (20%)** | He tears the reactor cables from his crown (`Phase = 3`: Lab power cut, clamp 2). | The sentries are dead with the power gone. Grid every 7 s with 4 beats, playback faster. | |

## Attachments the code looks for (the look agent keeps them; every one has a fallback)

- **Chief:**
  - Prod group with `ProdTip` (falls back to the RightHand).
  - `LeftHand` (pylon throw).
  - Tank parts named `LeftTank*` / `RightTank*`; the vent prefers `*TankValve`, then `*TankDome` (falls back to the UpperTorso back).
- **Overgrown:**
  - `GasVentA` / `GasVentB` (pods; fall back to the UpperTorso back).
  - `DripHand` on the LeftHand (club tip; falls back to the LeftHand).
  - `GasTube0..2` (feed tendrils; fall back to the UpperTorso).
- **Director:**
  - `CrownTop` on the UpperTorso (falls back to the Head).
  - KeyClub with `KeyTip` (falls back to the RightHand).
  - `LeftHand`.

## Dev hooks (Studio)

- `workspace:SetAttribute("DevBossAbility", "<Kind>:<Ability>")` fires an ability on the live boss now. The abilities are:
  - `Chief:Cell | Foam | Vent | Rupture`
  - `Overgrown:Burrow | Pods | Feed | Bloom`
  - `Director:Sentry | Grid | Playback | P2 | P3`
- `workspace:SetAttribute("DevBossQuiet", true)` stops his own casts and his chase (only the dev hook fires): for clean captures.
- Every hit logs `[Chief] ...` / `[Overgrown] ...` / `[Director] ...` (HIT / DODGED lines) in Studio.

## Studio numbers (own place, stub hall / stair / ring, 2026-12-19)

- Chief: pylons land ~1.08 s after the cast; 3 hits leave a pylon armed, the 4th breaks it and the walls drop; cells seal with the player inside (purge hit); foam encases (legs 1.6 s); vent hits at 4.7-9.2 studs. In the 8-wide hall the pylons clip to the walls (walls 7.1 / 10.2 / 9.0), 16 foam ridges.
- Overgrown: sink ~1.2 s, the mound tracks at ~17 studs/s, lock 0.85 s, erupt hit; on the ring it follows the deck (y 10) and stops at the edge; Feed broken by 4 % max HP (361) -> Brittle 1.25 + stun; 2 pods per fling.
- Director: lamps lock in ~0.6 s on a still player and lose a circling one (lock falls back to 0); Grid hits on lit beats, safe on dark ones (3 beats, 4 in P3); Playback ghost hits on doubling back; phase 2 at 50 %, phase 3 at 20 % -> lamps off, clamp 2 snaps, `[Lab] the reactor cables are cut: the Director's phase 3`.
