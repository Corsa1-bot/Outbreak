Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `warden-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (frame, barrel + under-lug, grip, hammer, sights).
  - Cylinder: the CYLINDER + crane + ejector rod as one group (it swings out to the LEFT on reload about the crane pivot).
  - Loader: a SPEED LOADER holding 6 rounds (brass bodies + lead tips), placed just behind where the swung-out cylinder sits; we keep it hidden until the reload.
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the barrel on the bore line); Crane (on the crane pivot axis at the front-bottom of the cylinder window, the axis runs along Z). NO LeftGrip (one-handed).
- Sights: a front post named FrontSight* (~0.016 wide) and a rear notch: two posts named RearSightLeft / RearSightRight either side of x=0. Tops of the rear posts and of the front post = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

WARDEN (~150-200 parts, box gun): a heavy .357 double-action REVOLVER, 6-shot, our own design (no real brand). Overall ~0.75 long (bigger than our Pistol), same grip size and rake.
- Frame (Steel), a 4-5 inch barrel with a full under-lug and a ventilated top rib (front ramp post FrontSight*, rear adjustable notch RearSightLeft/Right on the top strap).
- Fluted 6-shot cylinder (Cylinder group: body, 6 flutes, 6 chamber mouths + 6 brass case heads at the back, the crane arm, the ejector rod + star).
- Exposed HAMMER with a checkered spur, a cylinder release latch on the left, trigger guard + trigger (Accent).
- Grip: wooden panels (Furniture = walnut 0x7a5636) with checkering + a brass medallion (Accent).
- Speed loader (Loader group): black knurled body (Polymer) with 6 rounds.
- Wear: holster wear on the muzzle and cylinder edges (lighter Steel strips). Accent = 0xb88e40 brass. No Glow.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Warden, then the scenes. End the file with `export const KIT = { Warden };`. Don't stop after copying the starter.
