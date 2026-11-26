Outbreak (Roblox co-op first-person zombie wave game, dark night gas station, late 80s / early 90s feel). Build ONE new MELEE weapon as a 3D primitive kit in a NEW file `knuckler-kit.js`. Format: copy the whole of `armoury2-base.js` (PAL, tools(), PI, RAKE) verbatim at the top, then one function `Knuckler(THREE)` that returns the root Group named 'Knuckler', then a scene. Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: ONLY the B / C / S helpers (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling. Curves are built from short rotated segments. Materials ONLY by PAL slot name.
- 1 unit = 1 stud, Y up. Origin = centre of the RIGHT hand's grip on the handle; the handle runs along Z and the business end points -Z; the cutting edge faces -Y (down) and the spine/back +Y. Our current knife for scale: handle 0.27 long, radius 0.038-0.046, blade 0.09 tall x 0.02 thick, tip at z = -0.675.
- Art rules (the user's bar): chunky and readable in first person, never skinny. Three depths (body, raised plate, trim). Two tones + ONE accent. Detail from real sub-parts (rivets, pins, wraps, bevels, an edge bevel strip in a lighter slot so the edge catches light), never noise. Worn but loved: a little edge wear, one or two small Blood spatters at most.
- Slot: KNIFE-SLOT replacement (one-handed, quick).

KNUCKLER (~70-100 parts): a TRENCH KNIFE with a knuckle-duster guard, our own design: stab AND punch. Overall ~0.95 long, tip at z = -0.66, pommel at z = +0.24.
- Handle (WoodDark with raised grip rings in WoodLight) 0.24 long, ~0.045 radius feel (build from boxes/cylinders), 3 finger grooves on the -Y side.
- Knuckle guard (Accent brass 0xb88e40): a D-shaped bow on the -Y side from the crossguard to the pommel (a chain of short boxes ~0.03 thick following a rounded D at y = -0.10), with 4 pyramid studs on its outer face (small boxes rotated 45 deg), bevel strips on its edges.
- Crossguard (brass) short and thick; a skull-crusher pommel nut (SteelDark) with a spike.
- Blade (BladeSteel, blackened ricasso in SteelDark) 0.42 long, double-edged dagger with a DIAMOND cross-section: build it from a central spine ridge plus two bevelled flats each side (boxes rotated about Z), tapering to a sharp point; an edge bevel strip (BladeEdge) along both edges; a fuller near the ricasso.
- Groups: Handle (handle, guard, pommel) and Blade. Markers: Grip (0,0,0), Tip (the point), Knuckles (front face of the stud row: punch hit point).

After building, add a scene: dark background, slow turntable, the weapon side-on (edge down, tip left), a 1-stud grid floor and our knife's size as a grey reference bar (0.85 long) beside it; plus two close-ups of the knuckle guard with its studs and the diamond-section blade.

Go ahead and build it now, in this order: copy the base, Knuckler(), then the scene. End the file with `export const KIT = { Knuckler };`. Don't stop after copying the base.