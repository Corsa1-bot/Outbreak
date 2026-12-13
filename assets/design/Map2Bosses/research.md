# Blackwell Asylum (Map 2) bosses + zombies: research

Models are Claude Design primitive kits (boxes, cylinders, spheres), so what we take from the references is silhouette,
3-5 big shapes, one glowing focal point and posture. The designs below are ORIGINAL. They borrow principles from the
references, never a character.

## Sources
- DBD wiki, The Doctor: https://deadbydaylight.wiki.gg/wiki/The_Doctor (headgear, the Stick, the electric Spark cone)
- DBD wiki, The Nurse: https://deadbydaylight.wiki.gg/wiki/The_Nurse (covered head, the uniform as a silhouette, blink audio cues)
- Pyramid Head: https://en.wikipedia.org/wiki/Pyramid_Head (an oversized hidden head; Ito replaced a masked face with pure shape)
- Mr. X: https://en.wikipedia.org/wiki/Mr._X_(Resident_Evil) (a long coat on a giant; footsteps as the tell; coat-off rage form)
- Straitjacket: https://en.wikipedia.org/wiki/Straitjacket, https://www.historyhit.com/straitjackets-history/ (canvas, closed sleeves crossed and tied behind, back buckles)
- Asylum attendants: https://lib.uwo.ca/archives/virtualexhibits/londonasylum/attendants2.html (attendant hierarchy and uniforms),
  https://rememberingdcmh.exeter.ac.uk/exhibits/show/nursing-in-exminster/nurses--uniforms (male attendants in white coats with coloured epaulettes, nurses' caps, aprons, cuffs)
- Outlast's Chris Walker (gamesradar, sourcegaming coverage): a 6'7" ex-soldier patient who follows you through the asylum; his size and his heavy walk are the whole threat
- DBD design talk (shacknews / mein-mmo interviews): visual design and audio design are the two pillars of every killer; Hillbilly = a Leatherface-like heavy weapon carried low; Trapper = a mask plus a prop (traps) on the belt that reads at range

## What makes a horror boss read (the rules we build to)
1. Silhouette first: one shape no other enemy has (the Pyramid Head helmet, the Doctor's headgear, the Nurse's hooded head). Check it as a black shape at 40 studs.
2. Hide the face. A mask, wrap, cap or shadow lets the outline do the work and is scarier than a face.
3. The prop is part of the body: the Stick, the Great Knife, the chainsaw. A boss's prop is as big as a limb and carried where the eye goes (in front of him or above his head).
4. ONE strong glow per boss (plus small echoes of the same colour). In a dark corridor the glow is what you see first, so it sits on the weak spot. Never a red glow: it reads as blood (moderation rule), so the cores use cyan, violet, toxic green and gold.
5. Posture tells the story: a brute leans INTO the gurney, the doctor looms tall and thin, the patient crouches with its head cocked to listen, the warden stands straight like a guard.
6. Sound and motion props: dangling straps, keys, IV bags and tubes swing and chime. They are hooks for the FX agent.
7. A reveal moment works when there is something under the cover (Mr. X loses the coat; DBD skins hide bodies). The Warden's coat is built as its own removable layer over a fully modelled body.
8. Period truth sells it: 1930s-50s white attendant coats, canvas straitjackets with leather straps and buckles, glass-and-steel syringes with finger rings, ECT electrode headbands, iron key rings.

## R5 THE ORDERLY (OrderlyBoss)
- Shapes: (1) a heavy steel hospital gurney pushed in front, (2) a hunched mountain of shoulders behind it with a small head, (3) forearms as thick as legs wrapped in restraint straps, (4) a strapped-on ECT battery box on the chest (the core).
- Silhouette: a low wide rectangle (the gurney) leading a hunched giant who stands twice its height.
- Signature: the gurney has become a battering ram, with bent rails, a steel bumper bolted on the front, a stained sheet and leather restraint straps hanging off it.
- At 40 studs: the gurney's sheet is pale against the dark floor, and the cyan ECT core and the two cyan temple electrodes float above it like a vehicle's lights.
- Inspired by: the asylum brute (Chris Walker's size) and the Hillbilly's charge. Original twist: an attendant, not a patient, kept docile by an ECT rig wired to his head; the shocks drive his charges.

## R10 THE HEAD DOCTOR (HeadDoctorBoss)
- Shapes: (1) a tall thin figure in a long surgical coat to the shins, (2) a round head mirror over the brow, (3) an IV drip stand carried as a staff, its glowing serum bag above his head, (4) a syringe bandolier across the chest, (5) a throwing hand with three syringes fanned between the knuckles.
- Silhouette: a narrow column with a disc on the head and a tall pole with a lantern-like bag beside it.
- Signature: the syringe hand (three long glass syringes between long fingers, like claws).
- At 40 studs: the violet serum bag on the pole, the violet core (a big ampoule in an opened chest) and the syringe glints line up vertically. The white coat catches any light.
- Inspired by: DBD's Doctor (headgear, the shock tool) and Silent Hill's medical horror. Original twist: he commands nurses with the IV staff like a conductor; his weapon is the sedative, not electricity.

## R15 THE PATIENT (PatientBoss)
- Shapes: (1) a fully bandaged blind head with two brass ear trumpets grafted on (it hunts by sound), (2) the straitjacket still buckled round the torso, its empty sleeves crossed in front, (3) over-long grey arms that tore out through the jacket's shoulders, fingers near the floor, (4) a crouched spine bent forward with vertebrae through the canvas, (5) digitigrade legs with broken ankle cuffs.
- Silhouette: a crouched shape with arms as long as its legs and two horns on its head (the ear trumpets).
- Signature: the ear trumpets on the blind head.
- At 40 studs: the pale canvas and bandages are the brightest shapes in the dark; the toxic-green implant in the chest and the green glowing ports in the head cage are the only light.
- Inspired by: blind sound-hunters (clickers, A Quiet Place) and Pyramid Head's hidden face. Original twist: it grew out of its straitjacket instead of escaping it, and the hospital gave it the ear trumpets.

## R20 THE WARDEN (WardenBoss, final)
- Shapes: (1) a floor-length dark greatcoat with a high collar and brass buttons, (2) a peaked warden's cap with a shadowed face and gold eyes, (3) a huge iron key ring at the hip, (4) a giant iron skeleton key used as a club, (5) chains crossing the chest.
- Silhouette: a tall straight dark column that flares at the hem, a flat cap on top, a ring at the hip.
- Signature: the key ring (and the key club). The keys chime, which is the audio tell.
- At 40 studs: the gold glow (the Key Core in his chest, through the open coat), gold eyes under the cap, brass buttons and keys catching light.
- Phase 3 reveal: every `Coat*` part is removable. Under it is a fully built scarred body: grey flesh, stitched surgical scars, staples, an iron brace up the spine, the gold Key Core exposed in an opened ribcage.
- Inspired by: Mr. X's coat and his coat-off rage form. Original twist: the core IS the exit key's last piece; you take it out of his chest.

## Zombies
- Nurse (NurseZombie): a 1940s nurse dress, apron, cap and short cape; head wrapped in gauze; carries a glowing violet IV bag (the Doctor's serum: she heals the horde). Reads as a white cap and a glowing bag.
- Straitjacket (StraitjacketZombie): a canvas body block with crossed arms inside, straps and buckles, head down like a ram. No free arms. Reads as a pale block that charges.
- Vent Crawler (VentCrawlerZombie): thin, long-limbed, grey, gown rags, long fingers, a dust-grey crawler built to unfold out of a vent. Reads as a spider of limbs.
- Sleeper (SleeperZombie): a pale blue-green hospital gown tied at the back, a wrist ID band, an IV cannula taped on the arm, bandaged head, bare feet. Reads as a pale gown on a dark bed until it sits up.
