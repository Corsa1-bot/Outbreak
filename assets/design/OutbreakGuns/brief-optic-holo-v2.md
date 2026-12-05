# Optic: Holo v2 (Claude Design brief, 2026-12-05)

Lead review of the hand-built v1: ADS too heavy (housing filled a third of the screen, window a small hole), side profile a tall cube.
The real EXPS3 hood is low, slopes down to the front and has rounded top corners, and its glass is almost the whole front face.

## Brief (sent as is)
Outbreak (Roblox first-person zombie shooter). New file `optics-kit.js`: weapon optics as 3D primitive kits in EXACTLY the format of outbreak-kit.js (copy its PAL + tools() verbatim, add PAL slot `GlassRear: [0x2c3c4c, 0.08, 0.3]` handled like Glass in M with opacity 0.3, Glass opacity 0.45). Box / Cylinder (equal radii) / Sphere only, materials only via palette slots. 1 unit = 1 stud, Y up, -Z forward.
ORIGIN = centre of the top of the gun's rail (0.056 wide, top at y 0) at the REAR end of the optic's base. Nothing below y = -0.0085: the only parts below y 0 are two rail-clamp jaw lips `BaseJawL`/`BaseJawR`, 0.010 wide x 0.011 tall (y -0.0085..0.0025), centred at x = -/+0.033. Side knobs/levers sit up on the base (y >= 0.002), never hang below it.
Each optic = function `OpticX(THREE)` returning root group named OpticX with ONE child group `Body` holding every part, plus markers (X helper, inside Body, x = 0 on the sight axis): `EyeRear` at the rear lens centre, `EyeFront` + `Reticle` at the front lens centre. Do NOT model any reticle/dot: the game draws it on the part named `LensFront`. `LensRear` uses GlassRear, `LensFront` uses Glass. Set `root.userData.window = { x, y0, y1 }` = the clear window box (|x| < x, y0 < y < y1) that no part except the lenses may enter, along the whole optic length. End with `export const KIT = { OpticHolo };` (4 more optics come later in separate messages).

OPTIC 1: `OpticHolo`, the CoD "Corp Combat Holo" / EOTech EXPS3. It must read as a BIG CLEAR WINDOW in a THIN frame (in first person the frame is only a thin border around the glass), and sit LOW and compact on the rail. Sizes (W x H x L):
1. Base: `BasePlate` SteelDark 0.074 x 0.012 x 0.20 (y 0..0.012, z 0..-0.20) + the two jaw lips above, the right one a separate clamp bar with a thin Rubber seam. QD lever on the right lying forward along the base at y ~0.008 (SteelDark lever 0.008 x 0.014 x 0.08, Steel pivot boss, one Brass nut = the accent), a small cross-bolt head on the left.
2. Low body: Polymer 0.112 x 0.030 x 0.19 (y 0.012..0.042, z -0.005..-0.195), bevelled top edges, longer than the hood so it steps out front and rear. Transverse battery tube across the FRONT (Polymer cylinder along X, r 0.015, y 0.028, z -0.18) with a SteelDark knurled cap on the right end (Brass coin slot) and 2-3 Rubber up/down buttons on the left rear side.
3. Window: opening 0.100 wide x 0.064 tall, from y 0.044 to y 0.108 (sight axis y 0.076). userData.window = { x: 0.050, y0: 0.044, y1: 0.108 }.
4. Hood: a ROLL-BAR hood of THIN plates (0.005), outer width 0.112, length 0.115 (z -0.045..-0.16). Side plates rise to the roof; the roof SLOPES DOWN toward the front: top at y 0.120 at the rear edge, y 0.112 at the front edge (one roof plate rotated about X). The two TOP CORNERS are ROUNDED: a cylinder along the hood's length (r 0.008, rotated to follow the roof slope) at each top corner joining side and roof. A thin dark seam (Rubber, 0.002) where the hood meets the low body, one small recessed screw on each hood side low down, a tan/Brass witness stripe 0.010 wide across the roof near the rear.
5. Lenses fill the opening: `LensRear` 0.100 x 0.064 x 0.003 at (0, 0.076, -0.052), `LensFront` same at (0, 0.076, -0.152), each set 0.006 inside the hood edges. Gasket strips only on the hood's inner faces, outside the opening.
6. Small detail behind/in front of the hood on the body deck (adjuster screws on the right, 2 screw heads on the deck) must stay below y 0.044.
Aim for 60-90 parts; chunky readable blocks, detail from real sub-parts, bevel strips on long exposed edges, nothing coplanar.

Preview page `optics.html` (dark background, soft key light upper left, optic on a dummy rail block 0.056 x 0.02 x 0.34 with top at y 0, preview-only, not in KIT), three views side by side:
A. side view, right side to camera, front to the LEFT;
B. 3/4 front from upper right;
C. eye view: camera on the sight axis at (0, 0.076, +0.30) looking forward, FOV 70: the window should fill most of the hood's face and the frame read thin.
Build it now in this order: PAL/tools, base, body + battery, hood, lenses, markers, KIT export, preview page. Don't stop after copying the starter.

## Checks once pulled
- `KIT_PREC=4 node tools/design/kit_to_parts.mjs` parses; check.mjs: no WINDOW / RAIL violations; bounds top <= 0.125, bottom >= -0.0085.
- ADS in Play: frame thin, ring centred; tune Attachments Holo `Eye`.
