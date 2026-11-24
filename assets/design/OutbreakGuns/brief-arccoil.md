Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new WONDER weapon (rare box gun, hero prop) as a 3D primitive kit in a NEW file `arccoil-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x3c6e8c, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }` (our converter turns emissive parts into Neon; keep every Glow colour channel <= 0x8c so it doesn't blow out). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, stock, grip, handguard, capacitor tubes, sights).
  - Mag: the swappable POWER CELL (a glowing cylinder in a steel sleeve) that slides out of the underside on reload.
  - Rings: the COIL DRUM at the front (a short drum of copper windings + 3 glowing gaps on an axle along the bore) as one group, so we can spin it about the barrel axis.
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (the tip of the discharge prong, on the bore line); LeftGrip (centre of the LEFT palm under the handguard, under the bore, about 0.5 ahead of the grip); EjectionPort (a vent on the right where it steams).
- Sights: a front post named FrontSight* (~0.016 wide) on the prong housing and a rear notch on the receiver: two posts named RearSightLeft / RearSightRight either side of x=0. Tops of the rear posts and of the front post = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

ARC COIL (~220-280 parts, hero prop): a hand-built TESLA RIFLE, mad-scientist-meets-army-surplus, readable and chunky, our own design (no real brand). Overall ~2.0 long.
- Receiver: a boxy steel receiver (Steel + SteelDark panels, rivets, a pressure dial on the left, a big toggle switch on top), a skeleton steel stock with a rubber butt pad (Polymer), a pistol grip wrapped in grip tape (GripPolymer), trigger guard + trigger.
- THREE CAPACITOR TUBES along the top/sides of the handguard (glass-look tubes: Glass slot shells with Glow cores inside, steel end caps and wire leads), running from the receiver to the coil drum.
- Handguard: a slotted steel cage over a dark inner tube (LeftGrip marker under it), copper bus bars (Accent, override Accent = 0xa8682e copper) along the sides.
- COIL DRUM (Rings group) near the front: stacked copper windings (thin Accent cylinders) with 3 Glow gaps, steel end plates with bolts.
- Discharge prong: a forked tip (two short angled steel tines + a centre Glow electrode) past the drum; Muzzle marker at the electrode tip.
- Power cell (Mag group) under the receiver, its glow visible through 2 slots in its sleeve.
- Glow is cold electric blue (0x3c6e8c) on the tube cores, drum gaps, electrode and cell only; the rest stays dark metal + copper.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the coil drum + prong and one of the capacitor tubes.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, ArcCoil, then the scenes. End the file with `export const KIT = { ArcCoil };`. Don't stop after copying the starter.
