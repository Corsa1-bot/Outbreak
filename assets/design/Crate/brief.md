Build ONE 3D asset as a primitive kit file named crate-kit.js. It is converted by our tool into Roblox Parts (one Part per mesh), so follow the format exactly.

GAME: DAWN, a Roblox co-op first-person zombie survival game. Look: Mortuus-style gritty military survival at night, chunky readable shapes, worn but loved.

THE ASSET: a military supply crate players open in the shop (like a CS:GO case, but a physical crate). It sits on a concrete floor and is seen from a LOW angle, front-on. It must feel heavy and valuable.

FILE FORMAT (strict):
- crate-kit.js starts with the BASE below copied verbatim, then ONE function Crate(THREE) that returns the root Group named "Crate", then a viewer scene, and ends with: export const KIT = { Crate };
- Geometry ONLY with the B / C / S helpers from tools() (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling: sizes go in the geometry. Curves = chains of short rotated segments that overlap (no black gaps).
- Materials ONLY by PAL slot name (recolour with tools(THREE, { Slot: 0x... }) if needed).
- 1 unit = 1 stud, Y up, the crate's FRONT faces -Z. Origin = centre of the crate's bottom face (it stands on y = 0).
- Size: about 4.6 wide (X) x 2.4 tall body (Y) x 2.8 deep (Z), lid on top about 0.5 thick. Under ~220 meshes.
- Top-level groups under "Crate" (the converter keys on these names): "Body" (fixed), "Lid" (swings open: put the Lid group's ORIGIN exactly on the back hinge line, at the back top edge, so rotating the group about X opens it), "Padlock" (drops off when opened: its own group, origin at its body centre), and "Glow" (one flat plate inside, just under the lid, PAL slot Glow, that we light up in the rarity colour when it opens).
- Markers (empty Object3D via X()): "LockPoint" where the padlock shackle passes through the hasp, "Hinge" on the hinge line centre, "Inside" at the centre of the open box.

ART BAR:
- Three depths everywhere: body shell, raised plates 0.03-0.06 proud, trim/straps proud of those. Never one flat face.
- Body: Furniture (olive) planks/panels with visible plank seams (thin dark gaps), SteelDark corner caps and edge rails, riveted steel straps wrapping the crate, two side carry handles (steel loops), a front hasp plate + staple for the padlock.
- Two tones + ONE warm accent (Hazard yellow) on about a fifth of the surface: e.g. one bold chevron/stripe block marking on the front, painted as boxes (shapes only, NO text, NO numbers, NO noise).
- Padlock: chunky Brass body with a SteelDark keyhole recess and a thick Steel shackle (curve from overlapping segments) through the staple. Readable from 10 studs away.
- Lid: same planks + rails, a slight overhang, two big steel hinge knuckles at the back, latch tab at the front that meets the hasp.
- Worn but loved: a few SteelWorn edge-wear strips on corners and the hasp. Feet/skids underneath so it doesn't sit flat.
- A readable silhouette when filled black.

VIEWER SCENE: dark background, the crate seen from a low front-three-quarter angle with slow turntable, a 1-stud grid floor, a toggle (or two copies side by side) showing the lid OPEN (rotated about the hinge) with the padlock removed, and show the part count.

Build in this order: copy the base, then the Crate function, then the scene. Don't stop after copying the base.

BASE (copy verbatim at the top of crate-kit.js):
```js
// DAWN kit base: palette + tools shared by every kit in this project. 1 unit = 1 stud, Y up, forward = -Z.
const PAL = {
  Skin: [0x6c7862, 0.9, 0], Cloth: [0x69665a, 1, 0], ClothDark: [0x393a33, 1, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], SteelWorn: [0x9a9c9e, 0.35, 0.55],
  Polymer: [0x2a2b29, 0.75, 0], GripPolymer: [0x3e4042, 0.8, 0], Furniture: [0x4a5236, 0.75, 0], Accent: [0xb88e40, 0.45, 0.5],
  Wood: [0x6e5038, 0.8, 0], WoodLight: [0x8a6a46, 0.75, 0], WoodDark: [0x4a3424, 0.85, 0],
  Glass: [0x1b2632, 0.08, 0.3], MagPolymer: [0x5a4a32, 0.35, 0], Brass: [0xb88e40, 0.35, 0.6], Glow: [0xffd27a, 0.5, 0],
  Rubber: [0x1b1b1c, 0.95, 0], Paracord: [0x4d5a3a, 1, 0], Tape: [0x1f1f1f, 0.9, 0], Hazard: [0xd9b21b, 0.6, 0],
  RedPaint: [0x9a1e18, 0.5, 0.1], Orange: [0xd8661c, 0.55, 0], Blood: [0x3a1110, 0.55, 0],
  BladeSteel: [0xaeb4ba, 0.22, 0.9], BladeEdge: [0xe4e8ec, 0.12, 0.95], Hamon: [0xd2d6d8, 0.4, 0.7],
  Ito: [0x1d2230, 0.9, 0], Same: [0xe3dcc6, 0.7, 0], Lacquer: [0x1c1312, 0.25, 0.1], Gold: [0xc49a3a, 0.3, 0.8],
  Silver: [0xc8ccd0, 0.25, 0.85],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass' || n === 'MagPolymer') { o.transparent = true; o.opacity = n === 'Glass' ? 0.45 : 0.6; }
      if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 0.8; }
      mats[n] = new THREE.MeshStandardMaterial(o);
    }
    return mats[n];
  };
  const place = (o, p, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => {
    o.position.set(x, y, z); o.rotation.set(rx, ry, rz); if (p) p.add(o); return o;
  };
  const mesh = (geo, name, m) => {
    const o = new THREE.Mesh(geo, M(m)); o.name = name; o.castShadow = o.receiveShadow = true; return o;
  };
  const B = (p, name, m, w, h, d, ...t) => place(mesh(new THREE.BoxGeometry(w, h, d), name, m), p, ...t);
  const C = (p, name, m, r, h, ...t) => place(mesh(new THREE.CylinderGeometry(r, r, h, 20), name, m), p, ...t);
  const S = (p, name, m, r, ...t) => place(mesh(new THREE.SphereGeometry(r, 16, 12), name, m), p, ...t);
  const G = (p, name, ...t) => { const g = new THREE.Group(); g.name = name; return place(g, p, ...t); };
  const X = (p, name, x, y, z) => { const o = new THREE.Object3D(); o.name = name; return place(o, p, x, y, z); };
  return { THREE, M, B, C, S, G, X };
}

const PI = Math.PI;
const RAKE = -0.26; // pistol-grip rake about X, same as our Pistol
```
