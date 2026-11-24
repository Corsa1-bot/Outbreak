Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `hammer-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x8c1e1e, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }`. Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, shroud, stock, grips, bipod, rail, optic).
  - Mag: the 100-round box (drops out on reload) under the receiver with a short visible belt of 5-6 brass rounds going up into the feed tray.
  - Bolt: the side charging handle (snaps back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip (centre of the LEFT palm on a vertical foregrip under the handguard front); EjectionPort (right side of the receiver where casings fly out).
- Sights: an OPTIC. Inside it put two tiny marker parts on its centre line: RearSightOptic (a 0.01 x 0.01 x 0.004 plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens centre). Our aim-down-sights line runs through the TOPS of these, so keep them exactly on the optic axis, x = 0. Give the optic real lens tint (Glass) front and rear, a hood and mount screws.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

HAMMER (~200-260 parts, SHOWPIECE): a heavy general-purpose machine gun, the top conventional gun in the game, our own design (no real brand). Overall ~2.8 long, massive.
- Big squared receiver with a hinged feed cover (latch, rivets, seams), a long finned heavy barrel inside a ventilated shroud, a big slotted muzzle brake, a carry handle over the barrel, FOLDED bipod legs along the shroud, a picatinny rail on top with a compact red-dot OPTIC (see sights).
- Two-tone furniture: stock + grips Furniture = dark grey 0x3d4045, inserts and a cheek pad GripPolymer; a vertical foregrip under the handguard front (LeftGrip on it).
- 100-round box (Mag): olive steel (Sleeve slot), ribbed, latch, carry strap stub, brass belt rounds (Brass) + steel links.
- Wear: chipped paint plates on the edges (lighter Steel), sling swivels + a stub of sling.
- Accent = 0xb88e40 brass (trigger, a few rivets), Glow (red 0x8c1e1e) ONLY on the optic dot.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Hammer, then the scenes. End the file with `export const KIT = { Hammer };`. Don't stop after copying the starter.
