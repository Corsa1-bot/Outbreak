Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new WONDER weapon (rare box gun, hero prop) as a 3D primitive kit in a NEW file `gale-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x7a8c8c, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }` (our converter turns emissive parts into Neon; keep every Glow colour channel <= 0x8c so it doesn't blow out). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (body, tank, bell muzzle, stock, grips, gauge, pipes, sights).
  - Mag: the swappable COMPRESSED-AIR CANISTER (a steel cylinder with a valve head) that twists out of the underside on reload.
  - Rings: the INTAKE FAN at the back of the body (a round guard grille + 5-6 fan blades on a hub, the axis along the bore) as one group, so we can spin it.
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (centre of the bell mouth, on the bore line); LeftGrip (centre of the LEFT palm on the front grip under the body, about 0.5 ahead of the grip); EjectionPort (a pressure-release valve on the right that hisses).
- Sights: a front post named FrontSight* (~0.016 wide) on top of the bell and a rear notch on the body: two posts named RearSightLeft / RearSightRight either side of x=0. Tops of the rear posts and of the front post = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

GALE (~200-260 parts, hero prop): a shoulder-fired AIR CANNON built from a leaf blower, a scuba tank and plumbing, chunky and readable, our own design (no real brand). Overall ~1.9 long, wide and heavy.
- Body: a fat cylindrical steel barrel-body (Steel, ~0.22 diameter) with welded seams, clamps and bolts, ending in a wide flared BELL MUZZLE (stack of 3-4 widening cylinders, dark inside, Muzzle marker at its mouth centre).
- A big round PRESSURE TANK strapped along the left side with 2 steel straps, a hose (short angled Rubber/Polymer segments) running from its valve into the body, a large PRESSURE GAUGE on top of the body (cylinder face Bone + needle + glass), red valve wheel (ShellRed) on the tank.
- INTAKE FAN (Rings group) at the rear of the body inside a round grille cage; a skeleton steel shoulder stock below/behind it with a rubber pad.
- Pistol grip (GripPolymer tape) + trigger guard + trigger; a vertical FRONT GRIP under the body (LeftGrip marker on it).
- Copper pipe accents (Accent, override 0xa8682e) and a few warning-stripe plates (Accent yellow is fine on 2 small plates, rest copper).
- Glow: a pale cold-grey glow (0x7a8c8c) only on the gauge backlight and a thin ring inside the bell mouth; everything else dark metal.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the intake fan + gauge and one of the bell muzzle.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Gale, then the scenes. End the file with `export const KIT = { Gale };`. Don't stop after copying the starter.
