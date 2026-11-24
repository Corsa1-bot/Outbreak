Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new wall-buy gun as a 3D primitive kit in a NEW file `ranger-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, stock, grip, handguard, sights, sling swivels).
  - Mag: the detachable box magazine (drops out on reload), seated in the mag well ahead of the trigger guard.
  - Bolt: the charging handle on the RIGHT side of the receiver (snaps back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the flash hider, on the bore line); LeftGrip (centre of the LEFT palm under the handguard, under the bore, about 0.55 ahead of the grip); EjectionPort (right side of the receiver where casings fly out).
- Sights: a hooded front post named FrontSight* (~0.016 wide) and a rear PEEP sight: the ring parts named RearSightDrum* around an empty hole, plus one small dark plate named RearSightAperture* sitting in the hole (we hide it). Top of the rear ring and of the front post = the sight line, both on x=0.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

RANGER (~110-150 parts): a semi-automatic marksman rifle, a classic battle-rifle-era hunting/service feel but our own design (no real brand). Overall ~2.45 long.
- Long medium-heavy barrel (SteelDark) with a slotted flash hider (Muzzle marker at its end), a gas cylinder under the front half with a gas block + front sight base + hooded front post on top.
- Steel receiver (Steel, lighter than the barrel) with an operating rod + its handle on the right (Bolt group = that charging handle), ejection port on the right, a stripper-clip guide on top, the rear peep sight with windage/elevation knobs.
- One-piece walnut stock (Furniture) from the butt to a long handguard over the gas cylinder: pistol-grip wrist with checkering panels, cheek-rest swell, a rubber butt pad (Polymer) with 2 screws, a steel butt plate trap door, upper handguard ventilated (a row of small dark slots).
- 10-round box magazine (Mag group): steel body with ribs, a follower peeking at the top, a slightly wider base plate.
- Trigger guard + trigger (Accent), safety lever in the front of the guard.
- Sling swivels under the stock and the front band, and a short olive canvas sling (Cloth slot) hanging slack between them along the left side.
- Furniture = warm walnut 0x8a6a46 (lighter so it never reads as a black blob), Accent = 0xb88e40 brass (trigger, a brass stock disc), sling Cloth.

After building, show it next to the Pistol (barrels pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the receiver/peep sight and one of the magazine.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Ranger, then the scenes. End the file with `export const KIT = { Ranger };`. Don't stop after copying the starter.
