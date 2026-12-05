# Optics 2-5 (Claude Design briefs, 2026-12-05, one message each after the holo v2)
Same rules as brief-optic-holo-v2.md (format, origin, jaw lips, markers, LensFront/LensRear, userData.window). Each one adds its function to optics-kit.js, extends `KIT`, and adds a row of the same three views (side / 3/4 / eye view on its sight axis) to optics.html.

## 2. OpticMini
Add `OpticMini` to optics-kit.js (keep OpticHolo; KIT = { OpticHolo, OpticMini }), same rules as before. The CoD "Operator Reflex Sight" / DeltaPoint-type mini reflex, made of TWO parts as Phantom Forces seats small sights, so it reads balanced on a rifle: (1) a rail MOUNT block and (2) the small SIGHT body on top of it.
1. Mount (SteelDark): `MountBase` 0.064 x 0.030 x 0.11 (y 0..0.030, z 0..-0.11), jaw lips `MountJawL`/`MountJawR` (0.010 x 0.011, y -0.0085..0.0025, x -/+0.033), 45 deg bevel strips on its top side edges and front edge, a Rubber seam on top. A big clamp knob on the RIGHT: SteelDark cylinder along X r 0.014, 0.014 long, centred (0.039, 0.015, -0.06), 2 Rubber knurl rings, Steel face, tiny Brass centre nut (the accent). A slotted Steel bolt head on the left side.
2. Sight body (Polymer) on the mount: `SightBase` 0.054 x 0.015 x 0.088 (y 0.032..0.047, z -0.012..-0.10), bevelled. Emitter block at the rear of the base (small, below y 0.054). An OPEN hood at the FRONT only: thin walls (0.004), outer 0.050 wide, from y 0.047 up to 0.088, 0.016 long (z -0.082..-0.098), top corners chamfered 45 deg. `LensFront` (Glass) 0.044 x 0.034 x 0.003 at (0, 0.066, -0.090) filling the hood. No rear lens. Two tiny rear posts beside the emitter, a windage screw on the right of the base.
3. Window { x: 0.018, y0: 0.054, y1: 0.080 }, sight axis y 0.066. Markers: EyeRear (0, 0.066, -0.012), EyeFront + Reticle (0, 0.066, -0.090).
40-55 parts.

## 3. OpticTube
Add `OpticTube` (KIT gets OpticTube). The CoD "Aim-Op Reflex" / Aimpoint CompM4-type tube red dot on a RISER, TWO parts:
1. Riser (SteelDark): block 0.050 wide x 0.064 tall (y 0..0.064), 0.10 long (z -0.01..-0.11), jaw lips at x -/+0.033, a clamp knob on the right (like the mini's: r 0.013 cylinder along X at y 0.014, Brass centre nut), lightening cut-outs on the sides (Rubber insets), two ring caps (thin rings of 12 box staves, r = tube R + 0.006) round the tube at z -0.03 and -0.09, a screw on each cap top.
2. Tube (Polymer), HOLLOW: axis y 0.101, outer radius R 0.033, z 0..-0.13, built from 16 box staves 0.004 thick so the inside is open (clear bore of radius R - 0.004). A slightly bigger front hood ring (r R + 0.004, 0.02 long), a rear eye ring. Elevation turret on top and windage turret on the right (cylinders r 0.011, 0.016 tall, Steel caps with a slot), a brightness dial on the left with a grip ring.
3. Lenses: `LensRear` (GlassRear) and `LensFront` (Glass) as cylinders along Z, r R - 0.004, 0.003 thick, at z -0.004 and z -0.122.
4. Window { x: 0.018, y0: 0.083, y1: 0.119 }. Markers: EyeRear (0, 0.101, -0.004), EyeFront + Reticle (0, 0.101, -0.122).
80-110 parts. In the eye view the tube's walls must read as a thin ring round a big clear circle.

## 4. OpticPrism
Add `OpticPrism` (KIT gets OpticPrism). The CoD "Scout Combat Optic" / ACOG TA31-type 4x prism scope, low on a flat-top base:
1. Base: SteelDark plate 0.060 x 0.012 x 0.13 (y 0..0.012, z -0.005..-0.135), jaw lips at x -/+0.033, two thumb-nut cylinders on the LEFT side lying along X at y 0.010 (r 0.010, knurl rings, Steel face).
2. Housing (Polymer): forged box 0.050 wide, from y 0.012 to y 0.060, z -0.03..-0.12, with 45 deg chamfered shoulders on the top edges; an amber fiber-optic channel on top (Accent slot strip 0.012 x 0.005 x 0.06 under a thin Polymer cover with two gaps), elevation cap on top and windage cap on the right (Polymer cylinders r 0.012 with Rubber knurl rings).
3. Objective bell at the front: Polymer cylinder along Z r 0.038 (rings of staves are fine), axis y 0.072, z -0.12..-0.165, a Rubber rim ring; `LensFront` (Glass) cylinder r 0.034 at z -0.1625.
4. Ocular at the rear: cylinder r 0.026, z -0.03..+0.005, Rubber eye ring r 0.029 0.012 long at the back; `LensRear` (GlassRear) r 0.022 at z 0.0215.
5. Window { x: 0.010, y0: 0.062, y1: 0.082 }. Markers: EyeRear (0, 0.072, 0.0215), EyeFront + Reticle (0, 0.072, -0.1625). The game shows a lens view in ADS, so the eye view only needs to look right from outside.
40-60 parts.

## 5. OpticScope
Add `OpticScope` (KIT gets OpticScope). The CoD 6x marksman variable scope on a low one-piece mount:
1. Mount (SteelDark): base 0.050 x 0.012 x 0.17 (y 0..0.012, z -0.005..-0.175), jaw lips at x -/+0.033, two rings (r = R + 0.005, 12 staves, 0.014 long) at z -0.03 and -0.14 on short posts, ring screws on top, clamp knobs on the RIGHT lying along X at y 0.010 (r 0.008).
2. Tube (Polymer): axis y 0.078, main tube R 0.019 from z +0.02 to -0.22; a stepped objective bell (r 0.026 then 0.031) from z -0.22 to -0.32 with a Rubber front rim; a stepped ocular (r 0.024) from z +0.02 to +0.145 with a power ring (Rubber knurl rings) and a Brass zero ring (accent) on the elevation turret.
3. Turrets on the saddle at z -0.085: elevation on top, windage on the right (Steel caps r 0.010, 0.014 tall, a slot), a parallax knob on the left.
4. `LensFront` (Glass) r 0.028 at z -0.3185, `LensRear` (GlassRear) r 0.021 at z 0.1415, both cylinders along Z.
5. Window { x: 0.008, y0: 0.07, y1: 0.086 }. Markers: EyeRear (0, 0.078, 0.1415), EyeFront + Reticle (0, 0.078, -0.3185). Lens view in ADS.
45-60 parts.
