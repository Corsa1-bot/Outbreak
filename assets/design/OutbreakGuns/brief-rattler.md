Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns) as a 3D primitive kit in a NEW file `rattler-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same style as its Pistol). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: GripPolymer [0x3e4042, 0.8, 0], Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0], Glow [0x8c1e1e, 0.4, 0] (Accent/Furniture overridden per gun via tools(THREE, {Accent, Furniture})). In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }`. Add `const PI = Math.PI; const RAKE = -0.26;`.
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol in outbreak-kit.js.
- Origin = centre of the PISTOL GRIP, raked with RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12 (the same right hand closes around it). Trigger guard just ahead of it.
- Top-level groups (the converter keys on these names; contents in gun space):
  - Handle: everything fixed (receiver, barrel, shroud, stock, grips, rail, optic).
  - Mag: the straight 40-round magazine (drops out on reload), just ahead of the trigger guard.
  - Bolt: the charging handle (pulls back on an empty reload).
  - Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip (centre of the LEFT palm on the short angled foregrip / handstop under the front); EjectionPort (right side of the receiver where casings fly out).
- Sights: an OPTIC. Inside it put two tiny marker parts on its centre line: RearSightOptic (a 0.01 x 0.01 x 0.004 plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens centre). Our aim-down-sights line runs through the TOPS of these, so keep them exactly on the optic axis, x = 0. Give the optic real lens tint (Glass) front and rear, a hood and mount screws.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Worn but loved.

RATTLER (~150-200 parts, box gun): a compact very-high-rate submachine gun, light and fast, our own design (no real brand). Overall ~1.4 long with the stock extended.
- Compact boxy receiver with seams and pins, a short barrel inside a slotted shroud, a compensator, a short top rail with a mini red-dot OPTIC (open reflex).
- A folding wire stock (extended), a pistol grip, an angled foregrip / handstop under the front (LeftGrip on it), a sling loop.
- 40-round straight mag (Mag).
- Two-tone: Furniture = olive drab 0x4f5a34 on grip + foregrip + mag base, receiver SteelDark, hazard-yellow details (Accent 0xd9a21b) on the charging handle tip + selector.
- Wear on the edges. Glow (red 0x8c1e1e) ONLY on the optic dot.

After building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background with a turntable, plus 2 close-ups of its most detailed parts.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, Rattler, then the scenes. End the file with `export const KIT = { Rattler };`. Don't stop after copying the starter.
