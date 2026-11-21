Outbreak (Roblox co-op zombie survival, dark moody gas-station night map). Build a 3D primitive kit of 4 NEW zombie models in EXACTLY the same code format as our existing kit (pasted below). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through the palette slots via the B/C/S helpers (M(slot)); per-model colour overrides go through tools(THREE, {Slot: 0xhex}) like Walker2 does. Add new slots to PAL only if really needed (e.g. 'Bile' glowing green, 'Kevlar', 'Plastic visor'), give glowing slots an emissive like Eye.
- 1 unit = 1 stud, Y up, forward = -Z. Every model uses rig(T, name, D): 15 R15 body-part groups; each part's contents are LOCAL to its group, centred on the group origin, and should fill roughly the D box of that part (the bounds of each group become that R15 part's size in Roblox, so a group's contents ARE its hitbox: keep long loose bits short).
- Copy PAL, tools(), rig() and eyes() verbatim and keep `export const KIT = {...}` with the 4 functions: Feral, Armoured, Bloater, Boss.
- Match the existing style exactly: chunky readable blocks, worn clothes, wounds as thin Flesh/Blood/Bone plates sitting proud of the surface, glowing eyes. NOT "simple shapes": each model ~70-140 parts with layered detail (tears, straps, stitches, exposed bone, drips, gear). Show all 4 side by side with a human Walker for scale and a turntable.

Round escalation: the further the round, the nastier the zombie. They must read apart instantly at 30 studs in the dark (silhouette + one strong colour accent each).

1. Feral (round 6+): fast predator. Thinner than our Runner, deep hunch, lanky arms, long bone claws (3 per hand, Bone slot), ragged shirt remains, bare ribs on the back, spine ridge of bone nubs, torn lips with big teeth, RED glowing eyes (override Eye colour to a deep red). D ~ Runner's but leaner.
2. Armoured (round 8+): undead riot cop. Riot helmet (shell + cracked visor + neck guard) that reads as a separate removable layer on the Head group, kevlar vest with front/back plates, POLICE-free blank patches (no text), shoulder pads, elbow+knee pads, shin guards, heavy boots, a cuff dangling from one wrist. Dark navy/black kit, rotten skin visible at neck/hands. D a bit wider than Walker.
3. Bloater (round 11+): swollen giant belly (UpperTorso + LowerTorso very wide/deep), stretched skin with glowing sickly green pustules/boils (emissive 'Bile' slot) and split seams leaking bile, tiny head sunk into shoulders, thin arms, torn tank top that doesn't cover the belly, stubby legs. Must scream "don't shoot me up close". D: ut ~[3.2,2.0,2.6], lt ~[3.0,0.9,2.4].
4. Boss "BEHEMOTH": a towering mutant ~11 studs tall (Walker is 5.2). Use its own D with these proportions (tune within ±15%):
   head [2.3,2.2,2.3], neck -0.35, headZ -0.7 (head thrust forward), ut [5.2,3.2,3.0] (huge chunky chest+shoulders), lt [3.0,0.9,2.0], ua [1.7,2.8,1.7], la [1.5,2.9,1.5] (long arms: hands almost reach the floor), hand [1.9,1.2,1.7] (huge clawed hands), ul [1.15,2.3,1.15], ll [0.95,2.4,0.95] (THIN legs vs the upper body), foot [1.4,0.5,1.9], legX 1.0, armA 0.12.
   Must have: a RIBCAGE OPENED WIDE: the chest is split down the middle and the ribs (Bone, 5-6 per side, thick) flare OUTWARD past the chest silhouette like open jaws, with dark Flesh/Blood cavity and a pulsing glowing core inside (emissive, warm orange-red). BIG head: heavy brow, small deep glowing eyes, huge lower jaw with tusk teeth, and an exposed glowing tumour/brain growth on top/back of the skull named 'WeakSpot' (the weak point the players aim for; make it obvious, emissive). Bone spikes along the spine and shoulders, torn remains of a giant work coat on the shoulders, chains/shackle on one wrist, scars, stitched flesh, swollen veins (thin dark plates). Knuckles dragging, thin knobbly legs with exposed knee bone, wrapped feet.
   Everything still inside the 15 R15 groups (no extra top-level groups).

Go ahead and build it now, in this order: copy helpers, Feral, Armoured, Bloater, Boss, then the side-by-side scene. Don't stop after copying the starter.

=== EXISTING KIT (style + format reference; helpers to copy verbatim) ===
// Outbreak Models — 3D asset kit. 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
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
  // Simple closed fist around a knife handle centred on origin along Z.
  const f = G(root, 'RightFist');
  B(f, 'FistBlock', 'Glove', 0.15, 0.16, 0.15, 0.01, -0.01, 0);
  B(f, 'Knuckles', 'Leather', 0.03, 0.07, 0.155, 0.085, -0.05, 0);
  B(f, 'WristCuff', 'Glove', 0.12, 0.12, 0.08, 0.07, -0.07, 0.1);
  X(root, 'RightGrip', 0, 0, 0);
  X(root, 'LeftGrip', -0.11, -0.14, -0.02);
  return root;
}

/* ---------------- ZOMBIE RIG ---------------- */
// D: [w,h,d] per part. Builds 15 empty part groups in A-pose; contents are local, centred on group origin.
function rig(T, name, D) {
  const { G } = T;
  const root = G(null, name);
  const y0 = D.foot[1], y1 = y0 + D.ll[1], y2 = y1 + D.ul[1], y3 = y2 + D.lt[1], y4 = y3 + D.ut[1];
  const P = {};
  P.Head = G(root, 'Head', 0, y4 + D.head[1] / 2 + (D.neck || 0), D.headZ || 0);
  P.UpperTorso = G(root, 'UpperTorso', 0, y3 + D.ut[1] / 2, 0);
  P.LowerTorso = G(root, 'LowerTorso', 0, y2 + D.lt[1] / 2, 0);
  for (const [S, side] of [['Left', -1], ['Right', 1]]) {
    const a = D.armA, dx = side * Math.sin(a), dy = -Math.cos(a);
    const jx = side * (D.ut[0] / 2 + D.ua[0] / 2), jy = y4 - 0.05;
    const at = (t) => [jx + dx * t, jy + dy * t, 0, 0, 0, side * a];
    P[S + 'UpperArm'] = G(root, S + 'UpperArm', ...at(D.ua[1] / 2));
    P[S + 'LowerArm'] = G(root, S + 'LowerArm', ...at(D.ua[1] + D.la[1] / 2));
    P[S + 'Hand'] = G(root, S + 'Hand', ...at(D.ua[1] + D.la[1] + D.hand[1] / 2));
  }
  for (const [S, side] of [['Left', -1], ['Right', 1]]) {
    const x = side * D.legX;
    P[S + 'UpperLeg'] = G(root, S + 'UpperLeg', x, y1 + D.ul[1] / 2, 0);
    P[S + 'LowerLeg'] = G(root, S + 'LowerLeg', x, y0 + D.ll[1] / 2, 0);
    P[S + 'Foot'] = G(root, S + 'Foot', x, y0 / 2, -(D.foot[2] - D.ll[2]) / 2);
  }
  return { root, P };
}

const eyes = (T, g, x, y, z, sw, sh, r) => {
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'Left' : 'Right';
    T.B(g, n + 'EyeSocket', 'Blood', sw, sh, 0.04, s * x, y, z);
    T.S(g, n + 'Eye', 'Eye', r, s * x, y, z - 0.01);
  }
};

/* ---------------- 4. WALKER ---------------- */
const WALKER_D = {
  head: [1.2, 1.2, 1.2], ut: [2, 1.6, 1], lt: [2, 0.4, 1], ua: [1, 1.2, 1], la: [1, 1.2, 1],
  hand: [1, 0.35, 1], ul: [1, 1.2, 1], ll: [1, 1.2, 1], foot: [1, 0.35, 1.2], legX: 0.52, armA: 0.28,
};
function Walker(THREE) {
  const T = tools(THREE), { B, C } = T;
  const { root, P } = rig(T, 'Walker', WALKER_D);
  // Head
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.15, 1.0, 1.15, 0, 0.05, 0.02);
  B(h, 'Jaw', 'SkinDark', 0.9, 0.3, 0.9, 0, -0.45, -0.1);
  B(h, 'Mouth', 'Blood', 0.7, 0.22, 0.04, 0, -0.36, -0.565);
  B(h, 'TeethUpper', 'Teeth', 0.56, 0.08, 0.04, 0, -0.29, -0.58);
  B(h, 'TeethLower', 'Teeth', 0.5, 0.07, 0.04, 0.03, -0.44, -0.575, 0, 0, 0.08);
  B(h, 'Brow', 'SkinDark', 0.95, 0.1, 0.1, 0, 0.26, -0.57);
  eyes(T, h, 0.25, 0.12, -0.565, 0.3, 0.2, 0.06);
  B(h, 'HairPatchA', 'Hair', 0.65, 0.1, 0.75, -0.2, 0.58, 0.1);
  B(h, 'HairPatchB', 'Hair', 0.3, 0.08, 0.35, 0.33, 0.57, 0.3);
  B(h, 'ScalpWound', 'Flesh', 0.04, 0.3, 0.4, 0.585, 0.2, 0.05);
  // Upper torso — torn shirt
  const u = P.UpperTorso;
  B(u, 'Shirt', 'Cloth', 2, 1.6, 1);
  B(u, 'Neck', 'Skin', 0.8, 0.04, 0.5, 0, 0.81, -0.05);
  B(u, 'TornSkin', 'Skin', 0.7, 0.55, 0.03, -0.45, 0.25, -0.505);
  B(u, 'ChestWound', 'Flesh', 0.55, 0.5, 0.03, 0.42, -0.05, -0.51);
  B(u, 'Rib1', 'Bone', 0.45, 0.05, 0.03, 0.42, 0.08, -0.53);
  B(u, 'Rib2', 'Bone', 0.45, 0.05, 0.03, 0.42, -0.06, -0.53);
  B(u, 'BackStain', 'Blood', 0.9, 0.7, 0.03, 0.25, 0.1, 0.51);
  B(u, 'ShirtFlap', 'Cloth', 0.45, 0.45, 0.05, -0.55, -0.6, -0.5, 0.15, 0, 0.2);
  // Lower torso
  const l = P.LowerTorso;
  B(l, 'Trousers', 'Denim', 2, 0.4, 1);
  B(l, 'Belt', 'Leather', 2.02, 0.12, 1.02, 0, 0.12, 0);
  B(l, 'Buckle', 'Steel', 0.2, 0.12, 0.03, 0, 0.12, -0.52);
  // Arms
  for (const [S, s] of [['Left', -1], ['Right', 1]]) {
    const ua = P[S + 'UpperArm'];
    B(ua, 'Sleeve', 'Cloth', 1, 0.6, 1, 0, 0.3, 0);
    B(ua, 'Arm', 'Skin', 0.9, 0.62, 0.9, 0, -0.29, 0);
    const la = P[S + 'LowerArm'];
    B(la, 'Forearm', 'Skin', 0.95, 1.2, 0.95);
    const hd = P[S + 'Hand'];
    B(hd, 'Palm', 'Skin', 0.95, 0.35, 0.85, 0, 0, 0.075);
    B(hd, 'Fingers', 'SkinDark', 0.95, 0.28, 0.3, 0, -0.035, -0.35);
  }
  B(P.LeftUpperArm, 'BiteWound', 'Flesh', 0.03, 0.3, 0.35, -0.465, -0.25, -0.1);
  B(P.RightUpperArm, 'SleeveFlap', 'Cloth', 0.4, 0.35, 0.04, 0.1, -0.1, -0.5, 0, 0, 0.3);
  B(P.LeftLowerArm, 'BloodDrip', 'Blood', 0.03, 0.6, 0.3, -0.485, -0.2, 0);
  B(P.RightLowerArm, 'Gash', 'Flesh', 0.04, 0.75, 0.5, 0.48, 0, 0);
  C(P.RightLowerArm, 'ExposedBone', 'Bone', 0.11, 0.9, 0.5, 0, 0);
  // Legs
  B(P.LeftUpperLeg, 'Trousers', 'Denim', 1, 1.2, 1);
  B(P.LeftUpperLeg, 'KneeRip', 'Flesh', 0.5, 0.3, 0.03, 0, -0.35, -0.51);
  B(P.RightUpperLeg, 'Trousers', 'Denim', 1, 1.2, 1);
  B(P.LeftLowerLeg, 'Trousers', 'Denim', 0.95, 1.2, 0.95);
  B(P.RightLowerLeg, 'Trousers', 'Denim', 0.95, 0.7, 0.95, 0, 0.25, 0);
  B(P.RightLowerLeg, 'Shin', 'Skin', 0.8, 0.52, 0.8, 0, -0.34, 0);
  B(P.RightLowerLeg, 'ShinBlood', 'Blood', 0.3, 0.3, 0.03, 0.1, -0.3, -0.41);
  for (const S of ['Left', 'Right']) {
    B(P[S + 'Foot'], 'Shoe', 'Leather', 0.95, 0.28, 1.15, 0, 0.035, 0);
    B(P[S + 'Foot'], 'Sole', 'Polymer', 1, 0.08, 1.2, 0, -0.135, 0);
  }
  return root;
}

/* ---------------- 4b. WALKER2 — office worker ---------------- */
function Runner(THREE) {
  const T = tools(THREE), { B, C } = T;
  const D = {
    head: [1.05, 1.15, 1.05], ut: [1.7, 1.6, 0.85], lt: [1.6, 0.4, 0.85], ua: [0.75, 1.25, 0.75],
    la: [0.72, 1.25, 0.72], hand: [0.8, 0.35, 0.85], ul: [0.82, 1.25, 0.82], ll: [0.75, 1.25, 0.75],
    foot: [0.8, 0.3, 1.1], legX: 0.42, armA: 0.3,
  };
  const { root, P } = rig(T, 'Runner', D);
  // Head — gaunt, gaping jaw
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.0, 1.0, 1.0, 0, 0.07, 0.02);
  for (const s of [-1, 1]) B(h, (s < 0 ? 'Left' : 'Right') + 'Cheek', 'SkinDark', 0.03, 0.3, 0.4, s * 0.505, -0.15, -0.15);
  B(h, 'Jaw', 'SkinDark', 0.72, 0.2, 0.75, 0, -0.48, -0.08, -0.3);
  B(h, 'Mouth', 'Blood', 0.62, 0.3, 0.04, 0, -0.33, -0.495);
  B(h, 'TeethUpper', 'Teeth', 0.5, 0.08, 0.04, 0, -0.22, -0.51);
  B(h, 'TeethLower', 'Teeth', 0.46, 0.07, 0.04, 0, -0.47, -0.47, -0.3);
  eyes(T, h, 0.22, 0.15, -0.49, 0.3, 0.24, 0.06);
  B(h, 'HairStrands', 'Hair', 0.5, 0.08, 0.55, 0.15, 0.6, 0.2);
  // Upper torso — tattered tank top
  const u = P.UpperTorso;
  B(u, 'Chest', 'Skin', 1.7, 1.6, 0.85);
  B(u, 'TankTop', 'Cloth', 1.72, 1.05, 0.87, 0, -0.275, 0);
  for (const s of [-1, 1]) B(u, (s < 0 ? 'Left' : 'Right') + 'Strap', 'Cloth', 0.28, 0.56, 0.87, s * 0.42, 0.53, 0);
  B(u, 'TankHole', 'Blood', 0.5, 0.45, 0.02, -0.3, -0.15, -0.44);
  B(u, 'Rib1', 'Bone', 0.42, 0.05, 0.02, -0.3, -0.06, -0.452);
  B(u, 'Rib2', 'Bone', 0.42, 0.05, 0.02, -0.3, -0.2, -0.452);
  B(u, 'TankFlapA', 'Cloth', 0.35, 0.35, 0.04, 0.45, -0.75, -0.42, 0.1, 0, 0.25);
  B(u, 'TankFlapB', 'Cloth', 0.25, 0.3, 0.04, -0.5, -0.72, 0.42, -0.1, 0, -0.2);
  // Lower torso
  B(P.LowerTorso, 'Trousers', 'ClothDark', 1.6, 0.4, 0.85);
  B(P.LowerTorso, 'TankHem', 'Cloth', 1.62, 0.1, 0.87, 0, 0.15, 0);
  // Arms — bare, wiry
  for (const S of ['Left', 'Right']) {
    B(P[S + 'UpperArm'], 'Arm', 'Skin', 0.75, 1.25, 0.75);
    B(P[S + 'LowerArm'], 'Forearm', 'Skin', 0.72, 1.25, 0.72);
    const hd = P[S + 'Hand'];
    B(hd, 'Palm', 'Skin', 0.78, 0.35, 0.6, 0, 0, 0.12);
    B(hd, 'Fingers', 'SkinDark', 0.78, 0.25, 0.25, 0, -0.05, -0.29);
    B(hd, 'Claws', 'Bone', 0.7, 0.1, 0.06, 0, -0.1, -0.43);
  }
  B(P.RightUpperArm, 'Gash', 'Flesh', 0.03, 0.4, 0.35, 0.39, 0.1, 0);
  B(P.LeftLowerArm, 'Wound', 'Flesh', 0.03, 0.8, 0.4, -0.37, 0, 0);
  C(P.LeftLowerArm, 'ExposedBone', 'Bone', 0.1, 0.95, -0.38, 0, 0);
  B(P.RightLowerArm, 'BloodSmear', 'Blood', 0.3, 0.5, 0.03, 0, -0.2, -0.37);
  // Legs
  B(P.LeftUpperLeg, 'Trousers', 'ClothDark', 0.82, 1.25, 0.82);
  B(P.RightUpperLeg, 'Trousers', 'ClothDark', 0.82, 1.25, 0.82);
  B(P.RightUpperLeg, 'KneeScrape', 'Flesh', 0.4, 0.3, 0.03, 0, -0.45, -0.42);
  B(P.LeftLowerLeg, 'TornCuff', 'ClothDark', 0.75, 0.55, 0.75, 0, 0.35, 0);
  B(P.LeftLowerLeg, 'Shin', 'Skin', 0.62, 0.72, 0.62, 0, -0.265, 0);
  B(P.RightLowerLeg, 'Trousers', 'ClothDark', 0.75, 1.25, 0.75);
  B(P.LeftFoot, 'BareFoot', 'Skin', 0.65, 0.3, 1.0, 0, 0, 0.05);
  B(P.LeftFoot, 'Toes', 'SkinDark', 0.7, 0.2, 0.2, 0, -0.05, -0.45);
  B(P.RightFoot, 'Sneaker', 'Cloth', 0.78, 0.24, 1.08, 0, 0.03, 0);
  B(P.RightFoot, 'Sole', 'Polymer', 0.8, 0.07, 1.1, 0, -0.115, 0);
  return root;
}

/* ---------------- 6. BRUTE ---------------- */
function Brute(THREE) {
  const T = tools(THREE), { B, C } = T;
  const D = {
    head: [1.25, 1.2, 1.25], ut: [2.8, 2.0, 1.5], lt: [2.4, 0.5, 1.3], ua: [1.35, 1.4, 1.35],
    la: [1.3, 1.4, 1.3], hand: [1.5, 0.55, 1.4], ul: [1.25, 1.3, 1.25], ll: [1.2, 1.3, 1.2],
    foot: [1.3, 0.45, 1.5], legX: 0.62, armA: 0.32, headZ: -0.25, neck: -0.12,
  };
  const { root, P } = rig(T, 'Brute', D);
  // Head — heavy brow, underbite, tusks
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.15, 0.95, 1.15, 0, 0.1, 0.05);
  B(h, 'Brow', 'SkinDark', 1.2, 0.2, 0.3, 0, 0.24, -0.45);
  eyes(T, h, 0.27, 0.07, -0.54, 0.3, 0.18, 0.065);
  B(h, 'Jaw', 'SkinDark', 1.2, 0.4, 1.05, 0, -0.4, -0.05);
  B(h, 'Mouth', 'Blood', 0.85, 0.14, 0.03, 0, -0.33, -0.585);
  B(h, 'TeethRow', 'Teeth', 0.75, 0.08, 0.03, 0, -0.37, -0.595);
  for (const s of [-1, 1]) B(h, (s < 0 ? 'Left' : 'Right') + 'Tusk', 'Teeth', 0.1, 0.2, 0.1, s * 0.32, -0.27, -0.56);
  B(h, 'BuzzCut', 'Hair', 0.8, 0.06, 0.9, 0, 0.6, 0.1);
  // Upper torso — bare chest, overall bib + straps
  const u = P.UpperTorso;
  B(u, 'Chest', 'Skin', 2.8, 1.3, 1.5, 0, 0.35, 0);
  B(u, 'OverallWaist', 'ClothDark', 2.5, 0.72, 1.45, 0, -0.64, 0);
  B(u, 'Bib', 'ClothDark', 1.5, 0.9, 0.04, 0, 0.1, -0.76);
  B(u, 'BibBack', 'ClothDark', 1.3, 0.7, 0.04, 0, 0, 0.76);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'Left' : 'Right';
    B(u, n + 'Strap', 'ClothDark', 0.28, 0.47, 1.54, s * 0.6, 0.78, 0);
    B(u, n + 'Buckle', 'Steel', 0.22, 0.16, 0.03, s * 0.6, 0.6, -0.785);
  }
  B(u, 'SideGash', 'Flesh', 0.04, 0.7, 0.8, 1.41, 0.4, 0);
  B(u, 'BloodRun', 'Blood', 0.03, 0.5, 0.4, 1.26, -0.5, 0.1);
  // Lower torso
  B(P.LowerTorso, 'Overalls', 'ClothDark', 2.4, 0.5, 1.3);
  B(P.LowerTorso, 'ToolBelt', 'Leather', 2.44, 0.16, 1.34, 0, 0.1, 0);
  // Arms — massive
  for (const S of ['Left', 'Right']) {
    B(P[S + 'UpperArm'], 'Arm', 'Skin', 1.35, 1.4, 1.35);
    B(P[S + 'LowerArm'], 'Forearm', 'Skin', 1.3, 1.4, 1.3);
    const hd = P[S + 'Hand'];
    B(hd, 'Palm', 'Skin', 1.4, 0.55, 1.0, 0, 0, 0.2);
    B(hd, 'Knuckles', 'SkinDark', 1.5, 0.42, 0.42, 0, -0.065, -0.49);
  }
  B(P.LeftUpperArm, 'Bandage', 'Cloth', 1.38, 0.3, 1.38, 0, -0.2, 0);
  B(P.LeftLowerArm, 'Wound', 'Flesh', 0.04, 0.9, 0.7, -0.66, 0, 0);
  C(P.LeftLowerArm, 'ExposedBone', 'Bone', 0.14, 1.05, -0.68, 0, 0);
  B(P.RightLowerArm, 'BloodSmear', 'Blood', 0.6, 0.5, 0.03, 0, 0.2, -0.665);
  // Legs — overalls, work boots
  B(P.LeftUpperLeg, 'Overalls', 'ClothDark', 1.25, 1.3, 1.25);
  B(P.RightUpperLeg, 'Overalls', 'ClothDark', 1.25, 1.3, 1.25);
  B(P.RightUpperLeg, 'KneePad', 'Leather', 0.8, 0.4, 0.05, 0, -0.4, -0.65);
  B(P.LeftLowerLeg, 'Overalls', 'ClothDark', 1.2, 1.3, 1.2);
  B(P.RightLowerLeg, 'Overalls', 'ClothDark', 1.2, 1.3, 1.2);
  for (const S of ['Left', 'Right']) {
    const f = P[S + 'Foot'];
    B(f, 'Boot', 'Leather', 1.25, 0.37, 1.45, 0, 0.04, 0);
    B(f, 'Sole', 'Polymer', 1.3, 0.08, 1.5, 0, -0.185, 0);
    B(f, 'SteelToe', 'SteelDark', 1.27, 0.3, 0.3, 0, 0.03, -0.6);
  }
  return root;
}

