Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `longbow-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x8c1e1e, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }`. Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, brake, stock, bipod, scope).
  - Mag: the 5-round detachable box (drops out on reload).
  - Bolt: the BOLT HANDLE + knob (bolt-action: it rotates up and pulls back after each shot).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip (centre of the LEFT palm under the fore-end, about 0.55 ahead of the grip); EjectionPort (right side of the receiver where casings fly out).
- Sights: a long SNIPER SCOPE. Inside it put two tiny marker parts on its centre line: RearSightOptic (a 0.01 x 0.01 x 0.004 plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens centre). Our aim line runs through the TOPS of these, keep them exactly on the scope axis, x = 0. The scope: big objective bell, turrets (elevation on top, windage on the right, parallax on the left), eyepiece with a rubber cup, 2 rings on a rail, lens tint (Glass) front and rear.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

LONGBOW (~180-240 parts, SHOWPIECE): a heavy bolt-action sniper rifle, our own design (no real brand). Overall ~2.9 long.
- Long fluted heavy barrel (SteelDark with lighter flute strips) ending in a big muzzle brake with side ports; a chassis-style receiver with a rail; the bolt-action (Bolt group: handle + knob on the right).
- Precision stock: Furniture = olive drab 0x4f5a34, adjustable cheek riser + butt pad (Polymer), a thumbhole-style pistol grip (GripPolymer).
- A FOLDED bipod under the fore-end, a monopod spike under the butt, sling swivels.
- 5-round box (Mag) under the receiver.
- Wear: chipped edges, a strip of camo tape on the barrel (Cloth/ClothDark wraps).
- Accent = 0xb88e40 brass (screws, trigger), Glow ONLY on the tiny scope dot (0x8c1e1e).

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Longbow, then the scenes. End the file with `export const KIT = { Longbow };`. Don't stop after copying the starter.
