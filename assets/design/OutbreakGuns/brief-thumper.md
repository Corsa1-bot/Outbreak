Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `thumper-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (frame, stock, grips, ladder sight, top lever).
  - Barrels: the single fat 40mm BARREL (+ its fore-end) that swings down when the launcher breaks open; its pivot is the hinge pin.
  - Shells: one sub-group named Shell1 = the 40mm GRENADE sitting in the chamber (Body olive 0x4a5236 via Sleeve slot, Brass case base, a yellow Accent band).
  - Markers (empty Object3D via X): Grip (0,0,0); Hinge (on the hinge-pin axis, x = 0, front-bottom of the frame where the barrel pivots); Muzzle (barrel mouth centre); LeftGrip (centre of the LEFT palm on the fore-end under the barrel); EjectionPort (just behind the breech face, top centre).
- Sights: a flip-up LADDER sight on top: its notched top bar named RearSight* (two posts either side of x=0) and a front blade named FrontSight* near the muzzle. Tops of these = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

THUMPER (~150-200 parts, box gun): a single-shot BREAK-ACTION 40mm GRENADE LAUNCHER, stubby classic launcher feel, our own design (no real brand). Overall ~1.5 long.
- A fat short barrel (SteelDark, ~0.16 diameter, rifling rings at the mouth) on a steel frame, a top-lever latch, a big folding ladder sight, trigger guard + trigger.
- WOOD furniture (Furniture = walnut 0x7a5636): a short stock with a thick rubber butt pad (Polymer) and a fore-end under the barrel (LeftGrip on it).
- Sling swivels, blank stamped plates (no text), wear on the edges. Accent = 0xd9a21b yellow (the grenade band only), brass elsewhere via Brass. No Glow.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Thumper, then the scenes. End the file with `export const KIT = { Thumper };`. Don't stop after copying the starter.
