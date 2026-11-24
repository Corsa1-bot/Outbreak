Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new wall-buy gun as a 3D primitive kit in a NEW file `coachgun-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver/action body, stock, grip, triggers, hammers, top lever).
  - Barrels: everything that swings down when the gun breaks open: both barrels, the rib between them, the fore-end (wood under the barrels), the bead, the ejector. Its pivot is the hinge pin.
  - Shells: two shotgun shells sitting in the chambers (ShellRed body + Brass base, rims flush with the breech face), named Shell1 (right barrel) and Shell2 (left barrel), each shell its own sub-group with Body/Brass/Rim parts.
  - Markers (empty Object3D via X): Grip (0,0,0); Hinge (on the hinge-pin axis, centred x=0, at the front-bottom of the action where the barrels pivot); Muzzle (centre between the two muzzles on the bore line); MuzzleR / MuzzleL (each barrel's muzzle); LeftGrip (centre of the LEFT palm on the fore-end, under the barrels); EjectionPort (just behind the breech face, top centre, where the shells come out).
- Sights: name the rear notch on the top lever / rib end RearSight* and the brass bead FrontSight* (top of these = sight line, both centred on x=0). Bead ~0.025.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

COACHGUN (~110-150 parts): a SAWN-OFF side-by-side double-barrel coach gun, old and hard-used, our own design (no real brand). Overall ~1.75 long.
- Barrels: two side-by-side tubes (SteelDark), ~1.0 long, a flat rib between them on top with the brass bead at the front, a thin underside rib. The muzzles are hacksawed off: slightly uneven ends, a filed lip ring on each, no choke.
- Action: a boxy steel receiver (Steel, lighter than the barrels) with a rounded bottom (fence + standing breech), side plates with 2-3 screws each, a TOP LEVER on the tang (break-open lever, angled to the right), a safety slide behind it, and TWO EXPOSED HAMMERS (period style, chunky spurs with checkering ridges) either side.
- Triggers: two triggers one behind the other inside a long trigger guard.
- Fore-end: short splinter fore-end in Furniture wood under the barrels, held by a steel latch tip, LeftGrip marker on it.
- Stock: cut down to a PISTOL-GRIP stub (sawn-off), wood with a worn butt end, a few wraps of dark cloth tape around the wrist (Leather or ClothDark), a steel butt cap. No full shoulder stock.
- Furniture = warm worn wood 0x7a5636 (lighter so it never reads as a black blob), Accent = 0xb88e40 brass (bead, hammer screws, trigger, shell bases).
- A sling ring on the left of the receiver with a short frayed cord stub.

After building, show it next to the Pistol (barrels pointing left, right side facing camera) on a dark background with a turntable, plus a close-up of the action, and a second view with the Barrels group rotated 35 degrees open about the Hinge marker so I can check the break.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Coachgun, then the scenes. End the file with `export const KIT = { Coachgun };`. Don't stop after copying the starter.
