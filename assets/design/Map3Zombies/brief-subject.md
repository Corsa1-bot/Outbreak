# SubjectZombie (Map 3 "The Lab": the hazmat crawler; first seen dropping from the vent in the Blackwell vault ending)

Write ONE new file `project/lab-subject-kit.js` (`export const KIT = { SubjectZombie }`) that imports `./asylum-base.js`
(same PAL, tools, rig, lit, N as `asylum-zombies-kit.js`; read that file and `ref-zombies2-kit.js` first: they are the
quality bar). Also write a viewer `project/lab.html`: a copy of `asylum.html` that loads this kit (Lineup beside the
VentCrawler + NurseZombie, Front, Three-quarter, Back, 40 studs dark). Do not change any other file.

Rules: normal-zombie scale (~6 studs like the Map 1 Feral), Box / Cylinder (equal radii) / Sphere only, colours only
through PAL slots (override colours with `tools(THREE, {...})` as the VentCrawler does), `rig(T, 'SubjectZombie', D)`:
the 15 body groups only, no extra groups, no Core. Details >= 0.06. ~120-160 meshes. Blocky, chunky shapes like the
Map 1 zombies (read-at-a-glance), not thin or fiddly. No red, no blood, no gore.

D: head [1.15,1.2,1.15], ut [2.0,1.7,1.15], lt [1.85,0.5,1.05], ua [0.8,1.2,0.8], la [0.75,1.25,0.75],
hand [0.7,0.45,0.55], ul [0.9,1.2,0.9], ll [0.8,1.3,0.8], foot [0.8,0.4,1.2], legX 0.48, armA 0.18, neck -0.15, headZ -0.3
(slightly hunched, head pushed forward: it crawls walls and ceilings and drops on players).

Look: a lab worker who turned inside a sealed HAZMAT SUIT.
- Suit: baggy, boxy yellow hazmat (override `Canvas` -> 0xbc9622, `CanvasDirty` -> 0x7d6420 for grime / wear patches).
  Layered panels, a front zip line (SteelDark) with a pull tab, wrinkle bands at the elbows + knees, black rubber
  TAPE wrapped at wrists and ankles (Rubber), big rubber GLOVES (Rubber, chunky fingers as 3 boxes + a thumb) and
  boots (Rubber, thick soles). SHREDDED: 3-5 torn holes / flaps (a darker `CanvasDirty` patch with a raised torn flap
  box) showing the grey-green skin (Skin / SkinDark) underneath: one on the left forearm, one on the right thigh, one
  at the left ribs, one on the right shoulder; a strip of suit hanging loose from the right calf.
- Head: an enclosed hood (no skin visible except through the visor): a boxy yellow hood shell, slightly bigger than the
  head, a big rectangular VISOR on the front in a black rubber frame (Rubber), the visor itself dark `Glass`,
  CRACKED: 4-6 thin bright crack lines (Chrome, 0.04 thin) branching from one impact point top-left + one missing
  corner chunk. Behind the glass: the face, dim, two glowing eyes (Toxin green, small, the ONLY eye glow) and a slack
  jaw. Below the visor a gas-mask RESPIRATOR block (Polymer) with one round FILTER can on the left (Steel, rubber rim)
  and the HOSE leaving it.
- Hose (signature): a corrugated breathing hose from the respirator down over the right shoulder to an air TANK on
  the back: alternate fat + thin Polymer cylinder rings along a smooth curve (~10-14 rings). The front piece in the Head
  group, the shoulder + back run in UpperTorso. A second hose end hangs TORN + dragging from the tank's other side
  down past the left hip (in LowerTorso: 4-6 rings ending in a broken metal coupling).
- Back: steel air TANK (Steel cylinder, a valve + gauge on top, SteelDark straps over both shoulders with Brass
  buckles), a hazard diamond decal plate on the chest (a small rotated square in a darker yellow with a black inner
  square), a chest STATUS LAMP (small box, Toxin glow, dim) by the zip, an ID badge clipped on the left chest
  (Bandage card on a SteelDark clip, no text).
- Wear: grime gradients (`CanvasDirty` patches at knees, belly, gloves), scuffs, a darker band where the tape meets the
  suit; dust on the shoulders. Not messy: big readable shapes first.

Glow: Toxin only: the 2 eyes + the status lamp (+ optionally the gauge face, dim). Nothing else glows.
Silhouette test (40 studs, dark): a yellow block with a dark visor rectangle, two green dots and a hose loop to the back.

Build it now in this order: suit body + limbs, hood + visor + cracks, respirator + filter, tank + straps, hoses, tears,
wear. Check Lineup + Front + Three-quarter + Back in lab.html, fix what reads badly, then write the file and give me the
part count.
