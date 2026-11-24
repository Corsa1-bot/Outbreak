Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `brigand-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x8c1e1e, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }`. Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, handguard, stock, grips, rails, optic).
  - Mag: the curved 30-round magazine (drops out on reload).
  - Bolt: the charging handle (pulls back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip (centre of the LEFT palm under the handguard, under the bore, about 0.5 ahead of the grip); EjectionPort (right side of the receiver where casings fly out).
- Sights: an OPTIC. Inside it put two tiny marker parts on its centre line: RearSightOptic (a 0.01 x 0.01 x 0.004 plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens centre). Our aim-down-sights line runs through the TOPS of these, so keep them exactly on the optic axis, x = 0. Give the optic real lens tint (Glass) front and rear, a hood and mount screws.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

BRIGAND (~180-230 parts, SHOWPIECE): a modern full-auto assault rifle, the best all-rounder, our own design (no real brand). Overall ~2.3 long.
- Upper + lower receiver with seams, takedown pins, a forward assist bump, ejection port with cover; a long free-float slotted handguard (rail sections, a handstop under it near the LeftGrip), a 3-prong flash hider.
- A HOLOGRAPHIC sight OPTIC (boxy window housing, hood, two lens plates, battery cap) on the top rail + a folded-down back-up iron sight behind it.
- Adjustable stock with a cheek riser; two-tone: Furniture = coyote tan 0x8f7a55 on stock/grip/handstop, receiver + handguard dark (SteelDark / Polymer).
- Curved 30-round magazine (Mag, polymer with ribs + a brass round at the top).
- Wear: worn edges (lighter Steel strips), sling swivel + sling stub, a strip of tape on the stock.
- Accent = 0xb88e40 brass, Glow (red 0x8c1e1e) ONLY on the optic dot.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Brigand, then the scenes. End the file with `export const KIT = { Brigand };`. Don't stop after copying the starter.
