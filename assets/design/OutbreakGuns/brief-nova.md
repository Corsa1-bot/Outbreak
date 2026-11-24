Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new WONDER weapon (rare box gun, hero prop) as a 3D primitive kit in a NEW file `nova-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x2e8c3c, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }` (our converter turns emissive parts into Neon; keep every Glow colour channel <= 0x8c so it doesn't blow out). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (frame, grip, barrel shroud, coils, sights, vents).
  - Mag: the ENERGY CELL that pops out of the grip base / rear on reload (a glowing capsule in a steel cage).
  - Rings: the EMITTER RINGS around the muzzle (3 rings of different sizes), as one group so we can spin it about the barrel axis.
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (centre of the emitter, on the bore line); EjectionPort (a vent on the right where heat puffs out). NO LeftGrip (it is a one-handed pistol).
- Sights: a front post named FrontSight* (~0.016 wide) and a rear notch: two posts named RearSightLeft / RearSightRight either side of x=0. Tops of the rear posts and of the front post = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

NOVA (~200-260 parts, hero prop): a retro-future PLASMA PISTOL, chunky, hand-built-from-salvage look but clean and readable, our own design (no real brand). Overall ~0.85 long (about 1.5x our Pistol), same grip size and rake as the Pistol.
- Frame: a thick boxy slide/body (Steel + SteelDark panels) with a ribbed top rail, side vent slots, rivets and screw heads, a dial gauge on the left side (small cylinder face + needle).
- Barrel: a short shrouded barrel ending in an EMITTER: a glowing core (Glow sphere/cylinder) inside the 3 Rings (Rings group: thin flat cylinders, each with 3-4 small fins, slightly different sizes, the middle one tilted a few degrees).
- Two COILS wrapped around the barrel shroud (stacked thin copper-coloured cylinders, Accent slot, override Accent = 0xa8682e copper) with Glow gaps between them.
- Energy cell (Mag group): a glowing capsule (Glow) in a steel cage of 4 bars + end caps, sitting in a window at the back/bottom of the grip, so the glow shows from the side.
- Grip: wrapped in dark grip tape (GripPolymer) with a steel base plate; trigger guard + trigger (Steel).
- Glow is green (0x2e8c3c) on the core, the coil gaps and the cell; everything else stays dark metal so the glow reads as the only light.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the emitter rings and one of the energy cell.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Nova, then the scenes. End the file with `export const KIT = { Nova };`. Don't stop after copying the starter.
