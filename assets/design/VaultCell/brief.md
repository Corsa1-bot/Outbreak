Build ONE 3D asset as a primitive kit file named vault-cell-kit.js. It is converted by our tool into Roblox Parts (one Part per mesh), so follow the format exactly.

GAME: DAWN, a Roblox co-op first-person zombie survival game. Look: gritty military survival at night, chunky readable shapes, worn but loved. This machine is the hero prop of an underground concrete bunker room: players walk up to it and put their gun inside to upgrade it.

THE ASSET: "Vault Cell", a weapon upgrade machine shaped like a squat steel BANK-VAULT CELL. Seen front-on from a standing first-person eye (about 4.5 studs up, 6 studs away). Read-at-a-glance shapes, in order:
1. A huge ROUND VAULT DOOR on the front (radius 1.5, 0.5 thick), hinged on one side, with stepped rings on its face, chunky locking bolts around its rim and a big spoked HAND WHEEL in its centre with a small round PORTHOLE (glass) in the wheel hub.
2. Behind the door, a deep round CHAMBER BORE in the body (inner radius 1.15, 3.0 deep, dark inside) with a sliding TRAY / cradle the gun lies on.
3. Two tall GLASS COOLANT TUBES standing in notches cut into the body's front corners (tube centres x = +-2.4, z = -1.45, so the open door clears them), with a coloured fill column inside each (this fill is our progress bar).
4. A recessed TIMER SCREEN panel above the door.
5. An amber rotating WARNING LAMP on the roof.

FILE FORMAT (strict):
- vault-cell-kit.js starts with the BASE below copied verbatim, then ONE function VaultCell(THREE) that returns the root Group named "VaultCell", then a viewer scene, and ends with: export const KIT = { VaultCell };
- Geometry ONLY with the B / C / S helpers from tools() (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling: sizes go in the geometry. Rings and curves = chains of short rotated boxes that OVERLAP (no black gaps); a round face = a Cylinder rotated PI/2 about X so it faces -Z.
- Materials ONLY by PAL slot name (recolour with tools(THREE, { Slot: 0x... }) if needed).
- 1 unit = 1 stud, Y up, the machine's FRONT faces -Z. Origin = centre of its bottom face (it stands on y = 0). The FRONT FACE of the body is the plane z = -1.9 (body depth about 3.8, so the back face is z = +1.9).
- Size: about 5.4 wide (X) x 6.0 tall (Y, roof lamp on top of that) x 3.8 deep (Z), on a 0.35-tall plinth/skid base. Bore centre at (0, 3.3, -1.9). Under ~280 meshes.
- Top-level groups under "VaultCell" (the converter keys on these names, nothing else at top level except markers):
  - "Body" (fixed): plinth, shell, the bore collar + bore tube, hinge knuckles on the body, tube frames, screen panel frame, pipes, vents, markings.
  - "Door": the round door, wheel, porthole, bolts, its hinge arm. Its group ORIGIN sits exactly on the vertical HINGE AXIS (at the body's +X side of the bore, about x = +1.75, y = 3.3, z = -2.1) so rotating the Door group about Y swings it. Model it CLOSED (covering the bore, door face just proud of the front).
  - "Tray": the gun cradle (a flat steel tray 1.4 wide x 2.8 long, low side rails, two padded V-rests), modelled in its OUT position: its front end sticks 0.9 out of the bore at bore centre height minus 0.45. Its group origin at the tray's top centre. We slide it +Z into the bore in game.
  - "Lamp": the roof warning lamp (SteelDark base + cage of thin bars + an Orange-ish dome using PAL slot Glow recoloured amber 0xffa030), origin at the lamp base centre.
  - "FillL" and "FillR": ONE Cylinder each, PAL slot Glow recoloured icy cyan 0x8fe3ff, the coolant column inside each tube, radius just under the glass, full height of the tube. Group origin at the BOTTOM of the column (we scale it up from the bottom as progress).
- Markers (empty Object3D via X(), direct children of the root): "Bore" (bore centre on the front face), "SealRing" (same centre; put userData.radius = the door seam radius), "GunRest" (where the gun's centre lies on the tray when out), "GunIn" (same but slid fully in), "Hinge" (on the hinge axis at bore height), "Screen" (centre of the screen face), "LampTop", "Prompt" (0.5 in front of the tray end).

ART BAR (our user is strict on this: USE DEPTH):
- Three depths everywhere: body shell, raised plates 0.06-0.1 proud, trim / rivet strips proud of those. Never one flat face. Recessed panels go IN 0.08+ with darker floors.
- The door is the hero: outer rim ring (SteelDark), a recessed step ring, a raised inner disc (Steel), a second step, then the wheel. 8 chunky round locking bolts around the rim that look like they slide into the collar. The wheel: hub + 4 spokes + rim built from overlapping segments, standing 0.25 proud of the door face, with 4 knob grips on the rim. The porthole in the hub: a Glass disc in a Brass ring.
- The bore collar on the body: a thick raised ring (SteelDark) around the opening, stepped twice, with 8 bolt sockets matching the door's bolts, and a thin seam gap between collar and door (the cold dust puffs out of this seam in game).
- Coolant tubes: Glass cylinders (radius 0.32, about 3.6 tall) held in Steel end caps with 3 clamp bands each, a pipe from each cap running into the body side. The fill column inside each is FillL / FillR above.
- Timer screen: a recessed panel with a dark Glass face 1.6 x 0.7 (part named "ScreenFace"), a steel bezel, two small indicator lights beside it.
- Body: SteelDark shell with Steel raised panels, panel seams (thin dark gaps), vent slats on the sides, rivet rows, a big hinge (two thick knuckle cylinders + a pin) on the +X side of the bore.
- Two tones (SteelDark + Steel) + ONE warm accent: Hazard yellow on about a fifth of the surface, as bold chevron blocks on the plinth front and a hazard band around the bore collar's outer step, painted as boxes (shapes only, NO text, NO numbers, NO noise).
- Worn but loved: a few SteelWorn edge-wear strips on corners, the wheel knobs and the tray front lip. No rust, no red.
- A readable silhouette when filled black. Do NOT make it look like any existing game's machine: it is a bank vault crossed with a lab cryo cell.

VIEWER SCENE: dark background, the machine seen from a standing front-three-quarter angle at eye height 4.5 with slow turntable, a 1-stud grid floor, a grey 2 x 5 x 1 block standing beside it for player scale, and a toggle (or two copies side by side) showing the Door OPEN (rotated 105 degrees about its hinge, swinging toward the hinge side) with the Tray out, and the Door CLOSED with the Tray in and the fills at half height. Show the part count.

Build in this order: copy the base, then the VaultCell function, then the scene. Don't stop after copying the base. Then check your own renders (front, 3/4, side) for gaps, flat faces and the door swinging cleanly without passing through the tubes, and fix what you find.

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
