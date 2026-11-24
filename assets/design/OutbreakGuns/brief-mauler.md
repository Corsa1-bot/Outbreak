Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `mauler-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, handguard, stock, grips, rail, sights).
  - Mag: the 10-round DRUM magazine (drops out on reload) under the receiver.
  - Bolt: the charging handle on the left (snaps back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip (centre of the LEFT palm on the handguard under the barrel, about 0.45 ahead of the grip); EjectionPort (right side of the receiver where casings fly out).
- Sights: a front post named FrontSight* (~0.016 wide) and a rear notch: two posts named RearSightLeft / RearSightRight either side of x=0. Tops of the rear posts and of the front post = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

MAULER (~170-220 parts, box gun): a drum-fed fully automatic COMBAT SHOTGUN, brutal and chunky, our own design (no real brand). Overall ~2.2 long.
- Bulky ribbed receiver with rivets, a thick barrel under a heat shield (rows of holes), a toothed breaching muzzle, a top carry rail with flip-up irons.
- 10-round DRUM (Mag): a fat round drum with a window strip showing red shells (ShellRed + Brass bases), ribs, a latch.
- Two-tone polymer: Furniture = dark green-grey 0x3c463c, GripPolymer inserts; a fixed stock with a thick recoil pad.
- Wear + a red warning stripe plate near the safety. Accent = 0x8e2a22 shell red. No Glow.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Mauler, then the scenes. End the file with `export const KIT = { Mauler };`. Don't stop after copying the starter.
