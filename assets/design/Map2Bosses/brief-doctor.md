Boss 2: THE HEAD DOCTOR (round 10). Same rules, base and viewer as the Orderly (asylum-base.js, asylum.html, the ref kits as the quality bar). Write `asylum-doctor-kit.js` with `function HeadDoctorBoss(THREE)` and `export const KIT = { HeadDoctorBoss };`. Build it now.

Story: the asylum's head surgeon. He throws sedative syringes that slow players and calls Nurse zombies to heal the horde, conducting them with his IV drip stand. Glow colour: Serum (violet sedative). He fights in the operating theatre under surgical lamps.

Read-at-a-glance shapes: (1) tall and thin, a long white surgical coat to the shins, (2) a round head mirror over the brow (a bright disc on the head), (3) an IV drip stand carried as a staff, its glowing violet serum bag above his head, (4) a syringe bandolier across the chest, (5) the throwing hand: three long glass syringes fanned between his knuckles like claws. Silhouette: a narrow looming column with a disc on the head and a tall pole beside it. Must read apart from the Orderly (wide, low) at 40 studs.

D (≈12.6 studs to the top of the head mirror, the staff to ~14; thin, long-limbed, head pushed forward):
head [1.5,1.8,1.6], ut [3.6,3.4,2.2], lt [2.4,1.0,1.8], ua [1.0,3.0,1.0], la [0.95,3.0,0.95], hand [1.0,1.4,0.6], ul [1.1,2.7,1.1], ll [0.95,2.8,0.95], foot [1.0,0.6,1.8], legX 0.75, armA 0.12, neck -0.2, headZ -0.6

Extra groups and markers:
- ONE extra top-level group `IVStand` (ROOT space, like the Orderly's Gurney) = the drip stand held in his LEFT hand: in game it hangs off the LeftHand joint, so put the stand's grip exactly in the A-pose left hand (find the hand's position from rig()) and the pole running from ~0.5 above the floor to ~14 studs: chrome pole, a 4-leg castor base just off the floor, a crossbar hook at the top with the glowing serum bag (Serum glow, ~0.9 x 1.3) and a second smaller empty bag, a drip chamber and a thin tube coiling down. Markers: `IVBag` (bag centre), `IVGrip` (the hand grip).
- RightHand: the throwing hand, long thin fingers (separate finger boxes), three glass syringes between the knuckles pointing forward-down, each ~1.3 long: Glass barrel with a violet Serum fill, Chrome finger-ring flange + plunger with a ring, a long steel needle (>= 0.06 thick). Names `HandSyringe1-3`. Marker `SyringeThrow` at the needle tips.
- UpperTorso bandolier: a leather strap from the right shoulder to the left hip (+ a second short strap), 8 glass syringes in loops along it, names `Syringe1`..`Syringe8` (same build as the hand ones, smaller ~0.9), only their serum fill glows (thin).
- The weak spot: `Core` in UpperTorso = a big glowing glass AMPOULE (a vertical cylinder ~0.6 dia x 1.0, Serum glow) in his chest where the coat and shirt are cut open: rib-spreader clamps (Chrome) hold the opening, a dark `CoreSac` behind it, two thin tubes from the ampoule into the body. Must be the brightest, most obvious thing from the front.

Look, part by part:
- Head: gaunt grey skin (override Skin ~0x8a8478), a white surgical cap, a surgical mask (Scrubs, with tie strings) over the nose and mouth with a dark stain at the mouth (brown, not red), small round wire spectacles with violet-glowing eyes behind them (Eye glow violet-white), the HEAD MIRROR: a round Chrome disc ~0.9 dia on a headband, angled up over the right brow (this is his silhouette, make it read), sunken temples, a long neck tilted forward.
- UpperTorso: narrow bony shoulders that rise high, a long white surgical coat (Scrubs, with grime CanvasDirty patches, lapels, a breast pocket with pens and a small reflex hammer), under it a dark Rubber surgical apron from the chest to the knees (its upper bib here), a stethoscope round the neck (Rubber tube + Chrome chest piece), the bandolier, the opened chest with the Core.
- LowerTorso: the coat skirt starts here (front panels open over the apron), the apron, a belt with a leather instrument roll (scalpels and clamps poking out).
- Arms: long coat sleeves with turned-back cuffs, Rubber surgical gloves (dark), bony wrists. Left hand closed round the IV stand grip.
- Legs: the coat skirt panels hang down to mid-shin IN the leg groups (split front/back panels per leg so they swing with the leg; short splits, no bridging between groups), thin legs in dark trousers, Rubber operating-theatre overshoes.

Detail and wear: frayed coat hem (small offset plates), buttons, stitched seams, grime, a name badge "HEAD SURGEON" plate (just a pale plate, no text), tools in the pockets. ~220-300 meshes. Glow only: Core, IV bag, the eyes, the syringe fills. No red, no gore.

Then check in asylum.html (HeadDoctorBoss): Lineup, Front, Three-quarter, 40 studs. Fix what the renders show, then stop and tell me the part count and height. Keep planning short and write the file now.
