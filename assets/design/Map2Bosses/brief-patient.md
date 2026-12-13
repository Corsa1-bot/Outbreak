Boss 3: THE PATIENT (round 15). Same rules, base and viewer as before (asylum-base.js, asylum.html, the ref kits as the quality bar). Write `asylum-patient-kit.js` with `function PatientBoss(THREE)` and `export const KIT = { PatientBoss };`. Build it now.

Story: an escaped experiment. It cuts the lights and hunts players by SOUND in the dark. It grew too big for its straitjacket: its arms tore out through the shoulder seams and grew far too long. Glow colour: Toxin (experiment green). No eyes at all.

Read-at-a-glance shapes: (1) a fully bandaged BLIND head with two brass EAR TRUMPETS (hearing horns) grafted on its sides, (2) the straitjacket still buckled round the torso with its empty sleeves crossed in front, (3) over-long grey arms bursting out of the torn shoulder seams, fingers reaching near the floor, (4) a crouched spine bent forward with vertebrae pushing through the canvas, (5) digitigrade-looking legs with broken iron ankle cuffs. Silhouette: a crouched shape with arms as long as its legs and two horns on its head. Unnatural: head thrust far forward and low, cocked to one side listening.

D (≈12 studs as built, crouched; long limbs):
head [1.6,1.7,1.8], ut [4.2,3.2,3.0], lt [2.6,1.0,2.0], ua [1.0,3.6,1.0], la [0.9,3.8,0.9], hand [1.1,1.8,0.7], ul [1.1,2.8,1.1], ll [0.95,3.2,0.95], foot [1.0,0.6,2.2], legX 0.85, armA 0.22, neck -0.6, headZ -1.6
(Tilt the head contents ~15 degrees about Z inside the Head group for the listening cock; keep everything inside its group.)

Markers: `EarL`, `EarR` (the trumpet mouths, for sound-pulse FX), `Mouth`.

Look, part by part:
- Head: wrapped completely in layered Bandage strips (many overlapping boxes at slight angles, some ends hanging short, a few grimy CanvasDirty strips), NO eyes. A steel surgical head CAGE/halo over the wrap (a ring + 4 vertical bars + screws into the skull) with 3-4 small Toxin-green glowing ports where tubes enter the skull. The two EAR TRUMPETS: brass (Brass) hearing horns grafted where the ears were, each built from 4-5 stacked cylinders widening to a bell ~0.9 dia, about 1.3 long, angled out, back and slightly up (they make horns in the silhouette); stitched skin (Stitch, Scar) where they join. A lipless mouth slit in the bandages with long thin teeth showing (Teeth), a vertical stitched seam from the mouth down the chin.
- UpperTorso: the STRAITJACKET (Canvas off-white, CanvasDirty grime): thick canvas body, the long closed EMPTY sleeves crossed over the chest and buckled at the back (sleeve tubes as boxes, wrapping round), 3-4 leather straps with Brass buckles across the back, the shoulder seams BURST open with ragged canvas flaps where the real arms came out, a rip down the spine showing knobbly grey vertebrae (a row of Bone/Skin boxes) pushing through. The weak spot `Core` (one sphere, Toxin glow, radius ~0.5) = a pulsing implant in the sternum showing through a torn hole in the canvas, set in a steel collar ring with 3 thin tubes running from it over the shoulder; a dark `CoreSac` behind it. Grey sickly skin (override Skin ~0x7f8580, SkinDark ~0x545a57) wherever it shows.
- LowerTorso: the jacket's crotch strap and its dangling buckle, torn hospital-gown remnants (Gown) hanging below the jacket like a ragged skirt.
- Arms: long, thin and sinewy, grey skin, knobbly elbows (Bone), the torn canvas cuff ring round each upper arm where it broke out, a broken leather restraint strap still around one forearm, IV cannula ports taped to the inner arm, huge hands with very long thin fingers (separate 3-segment finger boxes, slightly curled) and dark long nails.
- Legs: very long, digitigrade look (a backward-bent lower leg shape: tilt the lower-leg contents), hospital gown rags, bare grey feet with long toes, iron ankle CUFFS with 2-3 broken chain links hanging (Rust / SteelDark).

Glow only: Core, the head-cage ports, 1-2 thin tube highlights. No eyes, no red, no gore. ~220-300 meshes.

Then check in asylum.html (PatientBoss): Lineup, Front, Three-quarter, Side, 40 studs. It must read as nothing else in the game: crouched, long-armed, horned by the trumpets, faceless. Fix what the renders show, then stop and tell me the part count and height. Keep planning short and write the file now.
