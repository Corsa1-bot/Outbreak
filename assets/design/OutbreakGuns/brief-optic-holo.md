# Optic: Holo (OpticHolo) — research notes + Claude Design brief

Status 2026-12-05: brief READY, NOT SENT. The Browser pane has no claude.ai session (login page), so Claude Design could not be reached from this run. Nothing was built; `optics-kit.js` does not exist yet.

## Research: the CoD holo (EOTech EXPS3 family)
Sources: Call of Duty wiki "Holographic Sight" (a.k.a. EOTech Sight; MW2019 "Corp Combat Holo Sight"), XDefiant wiki trivia (based on the EOTech HWS EXPS3), EOTech / retailer EXPS3 specs (protective aluminium hood, transverse CR123 battery, side buttons, 7 mm raised QD base with a locking lever, 68 MOA ring + 1 MOA dot). The fandom page itself would not load (HTTP 402), so the exterior list below is the EXPS3 as CoD models it, from the specs + what I know of the model; not checked against a fresh CoD screenshot.

Features to copy:
1. Square box hood with an open rectangular window, wider than tall, hood roof thicker than the side walls.
2. The hood is a separate roll-bar shroud over an inner window housing: a visible seam/gap between the two, held by a screw each side.
3. Hood "ears": the top corners chamfered at 45 deg, the roof stepping down to the side walls.
4. Hood lips proud of the housing front and rear; both lens plates sit INSIDE (recessed), the front one deeper.
5. Low electronics body under the window, longer than the hood (a step in front and behind).
6. Transverse battery tube across the FRONT of the low body, knurled cap on the right side with a coin slot.
7. Two rubber buttons (up / down) side by side on the LEFT side of the low body, plus a small third (NV) dot.
8. Integral rail base: fixed jaw on the left, moving clamp bar on the right, a cross-bolt through both.
9. QD throw lever on the right side lying along the base, with a round pivot boss + a brass adjustment nut (our accent).
10. Windage/elevation adjuster screws (slotted) on the right side of the housing, behind the hood.
Our twist (not 1:1): brass accent on the nut + coin slot, a tan witness stripe on the hood roof, chunkier walls, no branding.

Reticle (drawn by us on LensFront, not modelled): 65 MOA ring + 1 MOA dot, red.

## Sizes (studs; origin = centre of the rail's top surface at the REAR end of the base; -Z forward)
| Piece | W (x) | H (y) | L (z) | Where |
|---|---|---|---|---|
| Base plate | 0.076 | 0.016 | 0.21 | y 0..0.016, z 0..-0.21 |
| Jaws (L fixed, R clamp bar) | 0.012 | 0.046 | 0.21 / 0.15 | inner faces at x = -/+0.030, y -0.03..0.016 |
| Low body | 0.125 | 0.036 | 0.19 | y 0.016..0.052, z -0.01..-0.20 |
| Inner window housing | 0.110 | 0.096 | 0.11 | y 0.052..0.148, z -0.055..-0.165, walls 0.010 |
| Hood shroud | 0.125 | 0.103 | 0.12 | y 0.052..0.155, z -0.05..-0.17, plates 0.0075 |
| Window opening | 0.090 | 0.070 | - | centre y 0.090 (y 0.055..0.125) |
| LensRear / LensFront | 0.094 | 0.074 | 0.004 | z -0.064 / z -0.156 |
| Battery tube | r 0.017 | - | 0.135 along X | y 0.034, z -0.185 |
Overall ~0.21 L x 0.15 W (incl. lever + cap) x 0.155 H above the rail; sight axis y 0.090.

## Brief (one message, paste as is)
Outbreak (Roblox co-op zombie wave survival, first-person). Build ONE weapon optic, a holographic sight, as a 3D primitive kit in a NEW file `optics-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (copy its PAL + tools() verbatim; same style as its Pistol and MG: chunky readable blocks, detail from real sub-parts, never noisy). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No CSG, no textures, no other geometry.
- Materials ONLY through palette slots via the B/C/S helpers. Slots to use: Polymer (near-black body), SteelDark (dark grey: base, hood shroud), Rubber (recesses, seams, buttons), Steel (screw heads, worn edges, sparingly), Brass (the ONE accent: QD nut, battery-cap coin slot, about 5 small parts), Glass (the two lenses). For the rear lens's lighter tint add ONE new PAL slot `GlassRear: [0x2c3c4c, 0.08, 0.3]` (transparent, opacity 0.3, same handling as Glass in M) and use it for LensRear only.
- 1 unit = 1 stud, Y up, -Z forward (toward the muzzle).
- ORIGIN = the centre of the TOP surface of the gun's rail, at the REAR end of the optic's base. The rail is 0.056 wide, its top at y = 0. Everything sits at y >= 0 EXCEPT the two clamp jaws, which reach down beside the rail to y = -0.03 and must stay at |x| >= 0.030 (never inside the rail).
- One function `OpticHolo(THREE)` returning a root group 'OpticHolo' with ONE top-level group `Body` holding every part. End the file with `export const KIT = { OpticHolo };` (more optics get added to this file later).
- Markers (empty Object3D via the X helper, inside Body, on the sight axis x = 0, y = 0.090): `EyeRear` at the rear lens centre (0, 0.090, -0.064), `EyeFront` at the front lens centre (0, 0.090, -0.156), `Reticle` at the same point as EyeFront.
- Do NOT model a reticle, dot or emitter: we draw it on LensFront ourselves. NOTHING may cross the window volume between the two lenses or behind/in front of them on the sight axis: the box x -0.045..0.045, y 0.055..0.125 must be empty for the whole length of the optic except the two lens plates.

THE SIGHT: modelled on the classic military holographic sight (square hooded window on a low body with a quick-detach rail base). Low and close to the rail, no riser. Overall about 0.21 long x 0.15 wide (with lever and battery cap) x 0.155 tall. Build these, with these exact sizes (W x H x L = x, y, z):

1. BASE (SteelDark). `BasePlate` 0.076 x 0.016 x 0.21, y 0..0.016, z 0..-0.21. `BaseJawL` (fixed jaw, left) 0.012 x 0.046 x 0.21 with its inner face at x = -0.030, y -0.03..0.016. `BaseJawR` (moving clamp bar, right) 0.012 x 0.046 x 0.15, inner face at x = +0.030, centred at z -0.105, with a thin Rubber seam plate between it and the base plate so it reads as a separate bar. A bevel strip (45 deg box) along the lower outer edge of each jaw. The cross-bolt shows as stub heads only (a full bolt would pass through the rail): `CrossBoltHeadL` (Steel cylinder along X, r 0.011, 0.006 long, slotted with a tiny Rubber box) on the left jaw's outer face at y -0.004, z -0.06, and the lever pivot opposite it on the right.
2. QD LEVER (right side). `QDPivot` Steel cylinder along X, r 0.014, 0.012 long, on the right jaw's outer face at z -0.06, y -0.004. `QDLever` SteelDark 0.010 x 0.022 x 0.085 lying along the jaw pointing forward from the pivot, standing 0.006 off the jaw, its free end a touch wider (`QDLeverPad` 0.012 x 0.026 x 0.02, with two Rubber grip grooves). `QDNut` Brass cylinder r 0.008 on the pivot's face, with a Rubber slot. `QDLock` a small Steel button box on the lever near the pivot.
3. LOW BODY (Polymer) under the window, longer than the hood so it steps out front and rear. `BodyLow` 0.125 x 0.036 x 0.19, y 0.016..0.052, z -0.01..-0.20. Bevel strips along its top side edges and its rear top edge. A raised `BodyPlateL` / `BodyPlateR` (SteelDark, 0.006 proud, 0.022 tall, 0.09 long) on each side with a stepped notch at the front, and a thin Rubber seam line where the low body meets the base plate (three depths: body, plate, trim).
4. BUTTONS (left side of the low body, rear half). A recessed Rubber pad `ButtonPad` 0.003 deep, 0.024 tall x 0.06 long; on it `ButtonUp` and `ButtonDown` (GripPolymer boxes 0.004 proud, 0.016 x 0.018, each with a tiny raised Steel arrow bar) and a small round `ButtonNV` (Rubber cylinder r 0.005).
5. BATTERY (transverse, across the FRONT of the low body). `BatteryTube` Polymer cylinder along X, r 0.017, 0.125 long, at y 0.034, z -0.185, half sunk into the low body's front face. `BatteryCap` SteelDark cylinder r 0.019, 0.016 long, on the RIGHT end (so it reaches x +0.0785), with 3 thin Rubber knurl rings and a Brass coin slot bar on its face. `BatteryEndL` a flat Steel cap r 0.015, 0.004 long, on the left end. A small `BatteryTether` post is optional.
6. INNER WINDOW HOUSING (Polymer), walls 0.010 thick, outer 0.110 wide, z -0.055..-0.165 (0.11 long), y 0.052..0.148. Build it from separate boxes so it is really hollow: the low body's top is the floor, with a `HousingSill` Rubber strip 0.090 x 0.003 x 0.11 on it (y 0.052..0.055); `HousingWallL`, `HousingWallR` (0.010 x 0.096 x 0.11, inner faces at x = -/+0.045), `HousingRoof` (0.110 x 0.023 x 0.11, underside at y 0.125). The opening is exactly 0.090 wide x 0.070 tall, centred at y 0.090.
7. LENSES, set INTO the housing, never flush. `LensRear` (GlassRear) 0.094 x 0.074 x 0.004 at (0, 0.090, -0.064): 0.009 inside the housing's rear face. `LensFront` (Glass) 0.094 x 0.074 x 0.004 at (0, 0.090, -0.156): 0.009 inside the front face. Each lens gets a thin Rubber gasket frame of four strips (0.004 wide, 0.006 deep) on the housing's inner walls just outside the 0.090 x 0.070 opening edge, i.e. the strips sit IN the wall thickness / against the wall, not in the opening.
8. HOOD SHROUD (SteelDark), a separate roll-bar guard over the housing, standing 0.0075 off it with a visible dark gap. z -0.05..-0.17 (0.12 long, so its lips are 0.005 proud of the housing front and rear). `HoodTop` 0.095 x 0.0075 x 0.12 with its top at y 0.155; `HoodSideL` / `HoodSideR` 0.0075 x 0.075 x 0.12 at |x| 0.0588, y 0.052..0.127; `HoodEarL` / `HoodEarR`: 45 deg plates (0.0075 x 0.034 x 0.12, rotated about Z) joining the sides to the top, so the hood's top corners are chamfered. Between shroud and housing put 2 Rubber spacer blocks per side so the gap reads. On each hood side: one `HoodScrewL/R` (recessed: Rubber hole cylinder r 0.009 + Steel head r 0.0055 with a slot) low and central, and a long rounded slot cut-out shown as a Rubber inset plate 0.002 deep, 0.012 tall x 0.06 long, above it. `HoodLipFront` / `HoodLipRear`: thin Steel worn-edge strips (0.003) along the top front and top rear edges only. `HoodStripe`: one tan/Brass witness stripe 0.012 wide across the roof near the rear, 0.001 proud. Bevel strips on the hood top's long edges.
9. ADJUSTERS (right side of the low body, behind the battery cap, above the lever). `AdjustWindage` and `AdjustElevation`: Rubber recess r 0.010 + Steel slotted screw r 0.007, 0.03 apart, with a tiny raised arrow tick box beside each.
10. Small things: 4 `BaseScrew` heads (recessed, Steel) on the low body's top deck, two behind the hood, two in front; a `RearBlock` Polymer step 0.07 x 0.014 x 0.03 on the deck behind the hood with a bevel (it must stay BELOW y 0.055 so it does not enter the window view); a `FrontLip` step in front likewise.

Aim for 85-115 parts. Every exposed long edge gets a bevel strip big enough to catch a highlight. Seams are thin dark Rubber gaps, not lines on top. No part may be a duplicate coplanar face on another (offset proud by 0.001+).

Scenes after building (dark background, soft key light from the upper left, the optic sitting on a short dummy rail block 0.056 wide x 0.02 tall x 0.34 long, top at y 0, drawn in a separate preview-only group that is NOT in KIT):
1. Side view: right side to the camera, -Z (front) to the LEFT.
2. 3/4 front view from the upper right.
3. Rear view looking straight down the sight axis through both lenses (camera at (0, 0.09, +0.35)), so the window must show clear through.

Go ahead and build it now, in this order: copy PAL/tools + the GlassRear slot, base + jaws, QD lever, low body + plates, buttons, battery, housing walls, lenses, hood shroud + ears, adjusters + screws, markers, then the three scenes. End the file with `export const KIT = { OpticHolo };`. Don't stop after copying the starter.

## Checks once the kit is pulled
- `node tools/design/kit_to_parts.mjs assets/design/OutbreakGuns/optics-kit.js` parses; group Body; markers EyeRear / EyeFront / Reticle at y 0.090, x 0.
- No part box intersects x +/-0.045, y 0.055..0.125 other than LensRear / LensFront.
- No part inside |x| < 0.030 below y 0.
- Bounds: length <= 0.22, top <= 0.16, housing 0.12-0.13 wide.
- Side + rear render against refs/bunker-bench/scopes-2026-12-05/05_ak_holo_color.png (low on its base, low body longer than the hood, battery lump at the front).
