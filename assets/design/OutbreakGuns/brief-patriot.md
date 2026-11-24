Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new wall-buy gun as a 3D primitive kit in a NEW file `patriot-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, stock, grip, handguard, sights, sling swivels).
  - Mag: the detachable box magazine (drops out on reload), seated in the mag well ahead of the trigger guard.
  - Bolt: the T-shaped charging handle at the TOP REAR of the upper receiver, under the carry handle (pulls straight back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the birdcage flash hider, on the bore line); LeftGrip (centre of the LEFT palm under the handguard, under the bore, about 0.5 ahead of the grip); EjectionPort (right side of the receiver where casings fly out).
- Sights: a triangular front sight tower with a post named FrontSight* (~0.016 wide) and the rear PEEP sight inside the carry handle: ring parts named RearSightDrum* around an empty hole plus one small dark plate named RearSightAperture* in the hole (we hide it). Top of the rear ring and of the front post = the sight line, both on x=0.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

PATRIOT (~120-150 parts): a 3-round-burst service rifle, classic late-cold-war infantry rifle feel but our own design (no real brand, no logos). Overall ~2.3 long.
- Upper + lower receiver (Steel/SteelDark, two visible halves with a seam and 2 takedown pins), a fixed CARRY HANDLE on top with the rear peep sight at its back end and a windage drum, the T charging handle under it (Bolt group), a forward assist plunger on the right, an ejection port with a spring cover on the right, brass deflector bump.
- Barrel (SteelDark) with a birdcage flash hider (slots), a triangular front sight tower with bayonet lug, a round two-piece ribbed handguard (Furniture) with a slip ring + delta ring at its rear.
- Fixed full stock (Furniture) with a butt plate + trap door, a pistol grip (Furniture, finger groove), trigger guard + trigger (Accent), a SELECTOR lever on the left showing SAFE / SEMI / BURST marks (tiny plates).
- Curved 30-round magazine (Mag group): made of 3-4 angled blocks to fake the curve, ribbed sides, a follower at the top, a base plate.
- Sling swivels at the front sight tower and the butt.
- Furniture = sand / flat dark earth polymer 0x8f7a55 (lighter so it never reads as a black blob), Accent = 0xb88e40 brass (trigger, a brass rivet on the stock), steel parts gunmetal.

After building, show it next to the Pistol (barrels pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the carry handle / peep sight and one of the magazine.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Patriot, then the scenes. End the file with `export const KIT = { Patriot };`. Don't stop after copying the starter.
