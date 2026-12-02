Build ONE 3D asset as a primitive kit file named glove-kit.js. It is converted by our tool into Roblox Parts (one Part per mesh), so follow the format exactly.

GAME: DAWN, a Roblox co-op first-person zombie survival game. Look: Mortuus-style gritty military survival at night, chunky readable shapes, worn but loved.

THE ASSET: the player's gloved hand as an R6-STYLE CLOSED FIST, for the first-person view. In several first-person moments the hand is NOT a posed hand with fingers but one simple R6 block at the end of a straight block arm: the knife held in the right fist, the left fist pushing shells in during a reload, the right fist cycling a rifle bolt. Right now that block is plain and nobody can tell it's a glove. Make that block a glove.

THE GLOVE (match our approved "Standard" glove design exactly, just closed into an R6 fist):
- Main glove body in olive fabric (slot Cloth: we recolour this slot to whatever glove the player wears, so EVERYTHING that is "the glove colour" must use Cloth, and a darker tone of it must use ClothDark).
- The back of the hand: a padded panel split 2 x 2 into four raised square pads (ClothDark), with thin light stitch lines (Same) running round and between them.
- A hard knuckle guard: a row of four dark plates (Polymer) across the knuckles, proud of the pads.
- The fingers curled over: four finger blocks folded down over the front of the fist, each with a brown leather tip (Leather), small dark plates (Polymer) on the first knuckles.
- The thumb: one block wrapped across the front/side of the fist with a leather tip.
- The palm side: leather (Leather).
- The wrist: a wide strap band (ClothDark) round the wrist with a velcro pull tab (Rubber, with 3-4 thin ridges) on the back of the wrist.

SIZE AND ORIENTATION (strict, this is a RIGHT hand):
- 1 unit = 1 stud, Y up. The fist fills an envelope of 1.0 x 1.0 x 1.0 centred on the origin: x -0.5..0.5, y -0.5..0.5, z -0.5..0.5 (details may stand up to 0.06 proud of it). We scale it to each block in the game (from 0.17 to 0.28 studs wide), so it must read at TINY size: few big readable shapes, strong value contrast, no hair-thin pieces (nothing thinner than 0.03).
- The knuckles / fingertips face -Z (forward, away from the wrist). The wrist is at +Z (the strap sits at z 0.3..0.5). The BACK of the hand faces +Y (up). The palm faces -Y. The thumb is on the -X side.
- The camera mostly sees this fist FROM BEHIND AND ABOVE, looking down the arm towards the knuckles (camera roughly at +Z, a little above, looking at -Z), and from the -Y/-X side when the arm is raised. So the strap, the back pads, the knuckle guard and the thumb must read from there.

FILE FORMAT (strict):
- glove-kit.js starts with the BASE below copied verbatim, then ONE function GloveFist(THREE) that returns the root Group named "GloveFist", then a viewer scene, and ends with: export const KIT = { GloveFist };
- Geometry ONLY with the B / C / S helpers from tools() (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling: sizes go in the geometry. Prefer boxes (it's an R6 block look).
- Materials ONLY by PAL slot name. Under ~70 meshes.

ART BAR: three depths (glove body, pads/plates proud, trim/stitches proud of those), two tones + the leather + the dark plates, readable silhouette when filled black, worn but loved.

VIEWER SCENE: dark background. Show the fist three ways side by side: (1) on the end of a straight block sleeve (a 0.95 x 0.95 x 4 box of slot Furniture running back from the wrist along +Z) seen from the first-person camera (behind and above the sleeve, looking down it at the fist), (2) the same with the Cloth slot recoloured pink (0xff9ec8) to prove the glove colour swaps, (3) a slow turntable of the bare fist. Show the part count.

Build in this order: copy the base, then the GloveFist function, then the scene. Don't stop after copying the base.

BASE (copy verbatim at the top of glove-kit.js):
```js
// Outbreak Armoury II base: palette + tools shared by every kit in this project. 1 unit = 1 stud, Y up, forward = -Z.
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
