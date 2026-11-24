Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new wall-buy gun as a 3D primitive kit in a NEW file `speakeasy-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, stock, grip, handguard, sights, sling swivels).
  - Mag: the detachable 50-round DRUM magazine (slides out sideways / drops on reload), seated under the receiver ahead of the trigger guard.
  - Bolt: the round cocking knob riding in a slot on TOP of the receiver (snaps back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the finned compensator, on the bore line); LeftGrip (centre of the LEFT palm on the VERTICAL wooden foregrip, about 0.45 ahead of the grip); EjectionPort (right side of the receiver where casings fly out).
- Sights: a blade front sight on the compensator named FrontSight* (~0.016 wide) and an adjustable ladder rear sight on the receiver: its notched top bar named RearSight* (two posts left/right of a notch, centred on x=0). Top of the rear notch posts and of the front blade = the sight line.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

SPEAKEASY (~120-150 parts): a 1920s-era drum-fed submachine gun, gangster / prohibition feel but our own design (no real brand). Overall ~1.95 long, heavy and chunky.
- Squared steel receiver (Steel, lighter than the barrel) with rounded front, the top cocking-knob slot (Bolt group = the knob), an ejection port on the right, a selector + safety lever on the left side plate with 2-3 screws, a takedown latch at the back.
- Finned barrel: a short barrel (SteelDark) wrapped by a row of 8-10 thin cooling fins (flat cylinders), ending in a boxy slotted compensator with the front blade on top (Muzzle marker at its end).
- WALNUT furniture (Furniture): a detachable butt stock with a steel butt plate, a pistol grip with finger grooves, and a VERTICAL FOREGRIP under the front of the receiver with 4 finger grooves (LeftGrip marker on it).
- 50-round DRUM magazine (Mag group): a big flat disc (a short wide cylinder) with a raised centre winding key + a spring winding arm, rim rivets around the edge, and a feed tower on top going into the receiver.
- Trigger guard + trigger (Accent), sling swivels (butt + front), the ladder rear sight with an aperture-free notch.
- Furniture = warm walnut 0x8a5a36 (lighter so it never reads as a black blob), Accent = 0xb88e40 brass (trigger, drum key, a brass escutcheon on the stock).

After building, show it next to the Pistol (barrels pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the receiver / rear sight and one of the drum.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Speakeasy, then the scenes. End the file with `export const KIT = { Speakeasy };`. Don't stop after copying the starter.
