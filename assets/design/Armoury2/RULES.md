# Outbreak Armoury II: rules for Claude Design (read this first)

Outbreak is a Roblox co-op first-person zombie wave game on a dark night gas-station map (rural America, late 80s / early 90s feel). This project builds weapons as **primitive kits**: plain three.js files that our converter (`kit_to_parts.mjs`) turns into Roblox Parts, one Part per mesh.

## File format (every kit)
- A NEW file `<name>-kit.js` per weapon. It starts with the whole of `armoury2-base.js` copied verbatim (PAL, tools(), PI, RAKE), then ONE function `<Name>(THREE)` that returns the root Group named `<Name>`, then a viewer scene, and ends with `export const KIT = { <Name> };`.
- Geometry: ONLY the B / C / S helpers from tools() (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling: sizes go in the geometry. Curves are chains of short rotated segments.
- Materials ONLY by PAL slot name; recolour with `tools(THREE, { Slot: 0x... })`.
- 1 unit = 1 stud, Y up, forward (muzzle / blade tip) = -Z.
- Guns: origin = centre of the pistol grip, raked with RAKE about X (our Pistol grip is 0.09 x 0.28 x 0.12). Top-level groups the converter keys on: Handle (fixed), Slide / Bolt (moves on each shot), Mag, optional Stock. Markers are empty Object3D via X(): Grip, Muzzle, LeftGrip, EjectionPort, sight posts (RearSightLeft/Right, FrontSight*) whose tops make the sight line.
- Melee: origin = centre of the RIGHT hand's grip; handle along Z, business end toward -Z, cutting edge faces -Y, spine +Y. Our knife for scale: handle 0.27 long, radius 0.038-0.046, blade 0.09 tall x 0.02 thick, tip at z = -0.675. Groups e.g. Handle + Head / Blade; markers Grip, LeftGrip (two-handers), Tip.
- ONE weapon per message. Build in the order given: copy the base, the weapon function, then the scene. Don't stop after copying the base.

## Art bar (the user's)
- Chunky and readable in first person, never skinny. Our approved bar: the Pistol (grip 0.09 x 0.28 x 0.12) and the belt MG (receiver 0.15 x 0.2, barrel radius 0.03).
- Three depths everywhere: a body shell, a raised plate ~0.01-0.02 proud, a trim rail proud of the plate. Never one flat face.
- Two tones + ONE warm accent on about a fifth of the surface. No third colour.
- Markings are shapes (one bold block marking per side: sawtooth or chevron), never text or noise.
- Cut-outs sell depth: rounded slots, recessed holes with a screw inside, stepped notches (recesses darker, 0.005+ deep). Bevel strips on edges catch a highlight line (blades: a BladeEdge bevel strip along the whole edge). Panel seams are thin dark gaps.
- Detail from real sub-parts (screws, pins, springs, rivets, wraps), never fussy noise. Worn but loved: a few lighter SteelWorn edge-wear strips where hands rub; at most one or two small Blood spatters on melee.
- A readable silhouette when filled black.
- Wood is modelled (grain bands in WoodDark/WoodLight, two-tone panels, worn edges), never one flat tan block.
- Avoid: stepped "pyramid stack" points (taper with tilted boxes instead), small black triangle gaps where rotated segments meet (overlap them), grips/handles shorter than asked, open L-shaped trigger guards.

## Viewer scene
Dark background, slow turntable, the weapon side-on (guns: right side to camera, muzzle left; melee: edge down, tip left), a 1-stud grid floor, a grey scale reference (guns: a 0.09 x 0.28 x 0.12 block at the grip origin; melee: a 0.85-long bar = our knife), plus two close-ups named in the brief. Show the part count.

## The set (Armoury II)
| # | Name | What | Slot | State |
|---|------|------|------|-------|
| 1 | Kestrel | bullpup AR, olive shell, carry-handle optic | box | done (199 parts) |
| 2 | Bulwark | 7.62 battle rifle, modelled walnut, bipod | wall ~2000 | done (329) |
| 3 | Spool | helical-mag PDW | - | DROPPED (the user hated it) |
| 4 | Vandal | full-auto machine pistol, wire stock, gold selector | wall ~750 | done (210) |
| 5 | Quarrel | compound hunting crossbow, glowing charge bolt | box special | done (227) |
| 6 | Knuckler | WWI-style trench knife, bronze knuckle guard | knife slot | done after 1 fix (102) |
| 7 | Hawk | tactical tomahawk | knife slot | first pass, needs polish (95) |
| 8 | Tsukiyo | long katana, moon motif, saya | main melee | done (465), the hero piece |
| 9 | Firebreak | the station's red fire axe | main melee | TO BUILD (brief-09) |
| 10 | Ripsaw | petrol chainsaw | main melee | TO BUILD (brief-10) |
| 11 | Sovereign | .50 hand cannon (90s Israeli .50 shape), replaces Spool | box | first pass, needs fix (187) |

Reference kits in this project show the bar: `tsukiyo-kit.js` (melee), `vandal-kit.js` (pistol-scale gun).
