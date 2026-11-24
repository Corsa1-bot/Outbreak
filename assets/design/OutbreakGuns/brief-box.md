Outbreak (Roblox co-op zombie wave survival, dark night gas-station map, first-person). Build ONE hero prop, the MYSTERY BOX, as a 3D primitive kit in a NEW file `box-kit.js`, in EXACTLY the format of outbreak-kit.js in this project (same PAL + tools(), same chunky detailed style). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() from outbreak-kit.js verbatim and ADD these PAL slots: Accent [0xd9a21b, 0.6, 0], Furniture [0x2b2b2b, 0.75, 0], Brass [0xb88e40, 0.35, 0.6], Rope [0x8a7550, 0.95, 0], Glow [0xfff0c8, 0.4, 0]. In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }` (our converter turns emissive parts into Neon). Add `const PI = Math.PI;`.
- 1 unit = 1 stud, Y up. Origin = the centre of the pallet's BOTTOM at floor level (y = 0). The crate's FRONT faces -Z, its long axis is X.
- Top-level groups (the converter keys on these names; contents in prop space):
  - Crate: the fixed crate body + its open interior (dark inner walls and floor, so the inside reads when the lid is up) + all hardware on the body.
  - Lid: the lid ONLY (planks, banding, its hardware, the lid "?" panel). It opens by rotating about its back top edge.
  - Pallet: the low pallet under the crate.
  - Markers (empty Object3D via X): LidHinge (centre of the lid's back top edge, the hinge axis runs along X), GunRise (centre of the crate's open top, at the rim height), LightAt (inside the crate, centre, a little below the rim).
- "?" marks: three thin flat plates named QPanelFront (on the crate front), QPanelBack (on the crate back), QPanelLid (on the lid top, inside the Lid group). Each is a plain flat plate (slot Glow, ~0.9 x 0.9, 0.02 thick) sitting just proud of its face: we put a "?" SurfaceGui on each, so do NOT model the "?" itself. Surround each plate with a thin dark frame.

MYSTERY BOX (~150-220 parts, hero-prop detail): a long weathered military weapons crate, relatively large and long, ~7.0 long x 2.6 deep x 2.6 tall INCLUDING a low pallet (~0.35 tall), our own design (no real markings or brands).
- Body: dark olive wood planks (Furniture overridden to 0x4f5a34, lighter so it never reads as a black blob) running along X, each plank a separate box with a thin darker gap strip between planks and a few grain strips (Wood slot) on some planks; slightly uneven plank edges (offset a few by 0.01-0.02).
- Steel edge banding (SteelDark) along all 12 edges, corner brackets (Steel) at all 8 corners with 2-3 rivets each (tiny cylinders), two vertical straps around the body with rivets.
- Rope handles on both ends (Rope slot: a hanging loop made of 3-4 short angled rope segments through two steel eyelets).
- Front: a steel HASP + an OPEN PADLOCK hanging from it (padlock body Brass, shackle open, Steel), 2 stencil-panel blanks (lighter rectangular plates, Cloth slot, no text).
- Lid: same plank style + banding + a brass corner plate, two steel hinges on the back edge (their knuckles on the LidHinge axis), the QPanelLid on top.
- Interior: dark wood walls + floor (Hair or SkinDark slot), a few loose packing straw strands (thin Rope boxes) on the floor.
- Pallet: 3 runner blocks + top slats (Wood), worn.
- Furniture = 0x4f5a34 olive, Accent = 0xb88e40 brass.

After building, show it on a dark background with a turntable, plus a view with the Lid group rotated 100 degrees open about LidHinge (back edge stays, front edge swings up and back) so I can check the hinge, and a close-up of the hasp + padlock.

Go ahead and build it now, in this order: copy PAL/tools + new slots + PI, MysteryBox, then the scenes. End the file with `export const KIT = { MysteryBox };`. Don't stop after copying the starter.
