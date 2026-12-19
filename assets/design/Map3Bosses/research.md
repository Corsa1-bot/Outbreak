# The Lab (Map 3) bosses: research

Same method as Map2Bosses/research.md. The models are Claude Design primitive kits, so a reference gives us a silhouette,
3-5 big shapes, one glowing focal point and a posture, never a character. Every design below is ORIGINAL and distinct
from the Map 1 (Behemoth, Boulder, Swell, Hollow) and Map 2 (Orderly, Head Doctor, Patient, Warden) bosses.

## Sources
- Riot helmet + NIJ riot helmet standard: https://en.wikipedia.org/wiki/Riot_helmet,
  https://nij.ojp.gov/library/publications/riot-helmets-and-face-shields-nij-standard-010402 (hard shell, flat visor, neck guard)
- Police riot gear: https://www.police1.com//police-products/tactical/riot-gear/
- FNAF premise: https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/FiveNightsAtFreddys1 (the night shift, patrol and watch)
- Alien: Isolation Working Joe: https://avpcentral.com/working-joe (a blank face reads as more threatening than a face)
- HEV suit / Black Mesa security: https://www.combineoverwiki.net/wiki/HEV_Suit
- Positive-pressure (BSL-4) suits: https://en.wikipedia.org/wiki/Positive_pressure_personnel_suit (inflated "Michelin" profile, hoses, eyeshield)
- Level A PPE: https://scienceinsights.org/what-is-level-a-ppe-and-when-is-it-required/ (fully encapsulating, expanded back for the air pack)
- Cattle prod: https://en.wikipedia.org/wiki/Cattle_prod, https://miller-mfg.com/new-hot-shot-prods (two electrodes, battery handle, a long shaft)
- Glass frog: https://en.wikipedia.org/wiki/Glass_frog (organs visible through transparent skin)
- Dead Space Necromorphs: https://en.wikipedia.org/wiki/Necromorphs,
  https://www.gamerevolution.com/originals/443251-dead-space-creative-director-necromorph-design (keep "a glimmer of the human", fungus)
- The Last of Us Bloater: https://ca.news.yahoo.com/the-last-of-us-see-exclusive-images-of-how-hit-shows-monsters-zombies-bloater-came-to-life-vfx-134103291.html (pendulous fungal masses)
- Resident Evil G forms: https://giantbomb.com/wiki/Concepts/G (a human outline lost by stages); Wesker: https://en.wikipedia.org/wiki/Albert_Wesker (one accessory as the read)
- Lady Dimitrescu: https://www.gamespot.com/articles/capcom-explains-more-of-lady-dimitrescus-design-from-resident-evil-village/1100-6490351/ (height + one shape)
- Cave Johnson: https://theportalwiki.com/wiki/Cave; SOMA: https://en.wikipedia.org/wiki/Soma_(video_game); Big Daddy: https://en.wikipedia.org/wiki/Big_Daddy_(BioShock)
- BioShock 2 Big Sister: https://gameinformer.com/b/features/archive/2010/02/01/bioshock-2-anatomy-of-a-big-sister.aspx (one glow as the focal point in the dark)
- Silhouette guide: https://unity.com/blog/design-recognizable-video-game-characters (solid-black + grayscale tests, one dominant shape, push 1-2 features)
- Not found (a later pass if needed): Breen, Control costumes, tactical-torch silhouettes, tank feeding-tube references.

## How a lab boss reads in the dark at 40 studs (the rules we built to)
1. Silhouette as a black shape first, then grayscale: value contrast, not colour, carries it. Navy and black families
   read as a black blob in a dim room (Night Guard first pass, the Warden coat lesson), so the darkest big mass stays >= ~0x3a.
2. One dominant shape + one pushed feature per boss (below). Small detail is for close range only.
3. ONE Core glow on the weak spot + 2-4 echoes of the same family, never red: cyan (guard, director), hazard amber
   (chief), spore green (overgrown). Light FX follow the same family (no salmon sparks on an ice-blue boss).
4. The prop is held in a fist and read as part of the body (baton, prod, ripped cable), sized like a limb.
5. Sealed-lab truth sells it: riot vest + radio + torch, Level A suit + SCBA + beacon, feeding tubes + tank collar,
   a lab coat over a suit with an ID badge and a tablet.

## What we built (and where it moved from the first draft)
- R5 THE NIGHT GUARD: a broad riot-vested guard with a visored helmet, the TORCH in his left hand (a real SpotLight) and
  a stun baton in the right. Dropped the draft's shield (a slab hid the core and the throw). Twist: the torch is how you
  read him in the dark, and before the throw it sweeps the lane and locks on you.
- R10 THE CONTAINMENT CHIEF: an inflated hazmat-yellow Level A suit with an outside air pack (two tanks), an amber
  beacon on a post, a hose to the hood and a long cattle prod. Twist: the beacon is his siren call (the summon cue).
- R15 THE OVERGROWN: a blocky wet mass (not balloons: v1 read as a pile of balloons) with see-through membrane windows
  over the ribs and the spore Core, three back feeding tubes, a broken tank collar and fungal growth on a club arm.
  Core is spore green, not the draft's cyan (cyan belongs to the guard and the Director).
- R20 THE DIRECTOR: a tall gaunt man in an open lab coat over a dark suit, glasses, a reactor implant Core and a crown
  of five reactor cables up his spine; his weapon is a ripped reactor cable. Twist: P3 rips the reactor cables (the
  map's power beat) and the crown becomes his silhouette.
