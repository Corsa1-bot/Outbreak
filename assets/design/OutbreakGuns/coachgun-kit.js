// Outbreak — COACHGUN final kit (from concept A "Stagecoach heirloom").
// Same format as Pistol: origin = pistol-grip centre, Y up, barrels -Z, 1 unit = 1 stud.
// Top-level groups: Handle (fixed), Barrels (origin = hinge axis, swings on rotation.x), Shells (Shell1 right / Shell2 left).
// Markers on root: Grip, Hinge, Muzzle, MuzzleR, MuzzleL, LeftGrip, EjectionPort.
const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0], Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
  WalnutDark: [0x4a2f1c, 0.7, 0], WalnutGrain: [0x6b4526, 0.72, 0], WalnutWorn: [0x9a7248, 0.8, 0],
  OilStain: [0x2e1c12, 0.5, 0], SteelWorn: [0xa9acae, 0.35, 0.35],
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
const RAKE = -0.26;
const SIDES = [[1, 'Right'], [-1, 'Left']];
const UP = 0.07; // everything except the grip sits 0.07 higher than the concept layout
const HINGE0 = [0, 0.0675, -0.36]; // concept-space knuckle centre
const HINGE = [0, 0.0675 + UP, -0.36]; // knuckle centre = Barrels group origin

// Diamond checkering on a YZ face: thin border frame + two crossed strip sets clipped to the frame.
function checker(B, p, name, x, s, cy, cz, H, L, n, a) {
  const fw = 0.008, fx = s * (x + 0.0025), sx = s * (x + 0.002);
  B(p, name + 'FrameTop', 'WalnutWorn', 0.005, fw, L, fx, cy + H / 2 - fw / 2, cz);
  B(p, name + 'FrameBottom', 'WalnutWorn', 0.005, fw, L, fx, cy - H / 2 + fw / 2, cz);
  B(p, name + 'FrameFront', 'WalnutWorn', 0.005, H - 2 * fw, fw, fx, cy, cz - L / 2 + fw / 2);
  B(p, name + 'FrameBack', 'WalnutWorn', 0.005, H - 2 * fw, fw, fx, cy, cz + L / 2 - fw / 2);
  const h2 = H / 2 - fw, l2 = L / 2 - fw;
  [a, -a].forEach((ang, k) => {
    const sa = Math.sin(ang), ca = Math.cos(ang), cmax = l2 * Math.abs(sa) + h2 * ca;
    for (let i = 0; i < n; i++) {
      const c = cmax * (2 * (i + 1) / (n + 1) - 1);
      let t0 = (-l2 + c * sa) / ca, t1 = (l2 + c * sa) / ca;
      const ya = (-h2 - c * ca) / sa, yb = (h2 - c * ca) / sa;
      t0 = Math.max(t0, Math.min(ya, yb)); t1 = Math.min(t1, Math.max(ya, yb));
      if (t1 - t0 < 0.012) continue;
      const tm = (t0 + t1) / 2;
      B(p, `${name}Cut${k ? 'B' : 'A'}${i + 1}`, 'WalnutGrain', 0.004, 0.005, t1 - t0,
        sx, cy + c * ca + tm * sa, cz - c * sa + tm * ca, -ang);
    }
  });
}

// Lengthwise grain strips, 0.004 proud, each skewed a few degrees off the next. [y, z, len, rx, h]
function grain(B, p, name, x, s, list) {
  list.forEach(([y, z, len, rx, h], i) => B(p, name + (i + 1), 'WalnutGrain', 0.004, h, len, s * (x + 0.002), y, z, rx));
}

// Bore y=0.24 (x=±0.057), rib top y=0.30, breech face z=-0.20, muzzles z=-1.30, sight line y=0.316.
// Steel/stock/barrels are authored in concept space (bore 0.17) and lifted by UP; the grip group is not lifted.
function Coachgun(THREE) {
  const { B, C, S, G, X } = tools(THREE);
  const root = G(null, 'Coachgun');

  /* ---------- Handle ---------- */
  const h = G(root, 'Handle');
  // action: bar + knuckle, box core with cylinder shoulders, ball fences, side plates
  B(h, 'ActionBar', 'Steel', 0.22, 0.095, 0.19, 0, 0.0675, -0.265);
  C(h, 'Knuckle', 'Steel', 0.0475, 0.22, ...HINGE0, 0, 0, PI / 2);
  C(h, 'HingePin', 'SteelDark', 0.016, 0.226, ...HINGE0, 0, 0, PI / 2);
  B(h, 'ActionCore', 'Steel', 0.22, 0.16, 0.14, 0, 0.10, -0.10);
  B(h, 'ActionTop', 'Steel', 0.15, 0.05, 0.14, 0, 0.195, -0.10);
  for (const [s, n] of SIDES) {
    C(h, 'Shoulder' + n, 'Steel', 0.035, 0.14, s * 0.075, 0.18, -0.10, PI / 2);
    S(h, 'Fence' + n, 'Steel', 0.056, s * 0.057, 0.17, -0.144);
    B(h, 'SidePlate' + n, 'Steel', 0.006, 0.105, 0.13, s * 0.113, 0.10, -0.10);
    [[0.07, -0.15], [0.07, -0.05], [0.125, -0.15]].forEach(([y, z], i) =>
      C(h, `PlateScrew${n}${i + 1}`, 'SteelDark', 0.012, 0.006, s * 0.117, y, z, 0, 0, PI / 2));
    B(h, 'ShoulderWear' + n, 'SteelWorn', 0.016, 0.003, 0.14, s * 0.1008, 0.2058, -0.10, 0, 0, -s * PI / 4);
  }
  // top lever angled right
  C(h, 'LeverPivot', 'Steel', 0.026, 0.012, 0, 0.226, -0.125);
  B(h, 'LeverArm', 'Steel', 0.032, 0.018, 0.11, 0.02, 0.229, -0.07, 0, 0.35);
  B(h, 'LeverThumb', 'SteelDark', 0.046, 0.026, 0.032, 0.042, 0.232, -0.018, 0, 0.35);
  B(h, 'TopTang', 'Steel', 0.05, 0.012, 0.085, 0, 0.216, 0);
  // short chunky hammers low beside the lever: hub + screw, body leaning to the fence, thick spur back with ridges
  for (const [s, n] of SIDES) {
    const hm = G(h, 'Hammer' + n, s * 0.112, 0.14, -0.06, 0, 0, -s * 0.06);
    C(hm, 'HammerHub' + n, 'Steel', 0.03, 0.022, s * 0.013, 0, 0, 0, 0, PI / 2);
    C(hm, 'HammerScrew' + n, 'SteelDark', 0.012, 0.026, s * 0.013, 0, 0, 0, 0, PI / 2);
    B(hm, 'HammerBody' + n, 'Steel', 0.04, 0.10, 0.055, s * 0.013, 0.045, -0.025, -0.45);
    const sp = G(hm, 'HammerSpur' + n, s * 0.013, 0.105, 0.002, -0.35);
    B(sp, 'HammerSpurBlock' + n, 'Steel', 0.04, 0.035, 0.06, 0, 0, 0);
    [-0.018, 0, 0.018].forEach((z, i) => B(sp, `HammerRidge${n}${i + 1}`, 'SteelWorn', 0.044, 0.006, 0.006, 0, 0.0205, z));
  }
  // two triggers
  B(h, 'TriggerFront', 'SteelDark', 0.022, 0.06, 0.02, 0, -0.008, -0.165, 0.2);
  B(h, 'TriggerRear', 'SteelDark', 0.022, 0.055, 0.02, 0, -0.006, -0.108, 0.2);
  // stock head + wrist, oil stain behind the action, comb wear on the wrist
  B(h, 'StockHead', 'WalnutDark', 0.20, 0.17, 0.075, 0, 0.125, 0.005);
  B(h, 'StockTaper', 'WalnutDark', 0.155, 0.16, 0.05, 0, 0.123, 0.055);
  B(h, 'Wrist', 'WalnutDark', 0.11, 0.15, 0.08, 0, 0.12, 0.10);
  for (const [s, n] of SIDES) B(h, 'OilStain' + n, 'OilStain', 0.004, 0.13, 0.055, s * 0.102, 0.125, 0.005);
  B(h, 'WristTopWear', 'WalnutWorn', 0.045, 0.005, 0.07, 0, 0.1975, 0.10);
  for (const ch of h.children) ch.position.y += UP;

  // (final coordinates from here) short guard: bottom at y 0.00, rear tang high on the grip front
  B(h, 'GuardPost', 'Steel', 0.026, 0.09, 0.022, 0, 0.045, -0.228);
  B(h, 'GuardBottom', 'Steel', 0.026, 0.022, 0.167, 0, 0.011, -0.1515);
  // rounded hump where the grip back flows into the wrist (lowest point y 0.07)
  C(h, 'GripHump', 'WalnutDark', 0.05, 0.10, 0, 0.12, 0.065, 0, 0, PI / 2);
  // sawn-off butt: 8° drop, softened end block, thin brass band
  const st = G(h, 'StubDrop', 0, 0.178, 0.105, 0.14);
  // 0.10 nub behind the wrist, top below the wrist top, clear of the first-person camera
  B(st, 'Stub', 'WalnutDark', 0.13, 0.17, 0.10, 0, 0, 0.05);
  B(st, 'ButtEndBlock', 'WalnutDark', 0.115, 0.15, 0.016, 0, 0, 0.108);
  B(st, 'ButtEdgeTop', 'WalnutWorn', 0.117, 0.006, 0.018, 0, 0.075, 0.108);
  B(st, 'ButtEdgeBottom', 'WalnutWorn', 0.117, 0.006, 0.018, 0, -0.075, 0.108);
  B(st, 'ButtBand', 'Brass', 0.136, 0.176, 0.012, 0, 0, 0.08);
  B(st, 'StubTopWear', 'WalnutWorn', 0.05, 0.005, 0.07, 0, 0.0875, 0.04);
  for (const [s, n] of SIDES) {
    B(st, 'StubEdgeWear' + n, 'WalnutWorn', 0.006, 0.008, 0.07, s * 0.0645, 0.081, 0.04);
    grain(B, st, 'StubGrain' + n, 0.065, s, s > 0
      ? [[-0.045, 0.04, 0.06, 0.04, 0.014], [0.035, 0.035, 0.055, -0.05, 0.016]]
      : [[-0.04, 0.035, 0.055, -0.04, 0.015], [0.03, 0.04, 0.06, 0.05, 0.013]]);
  }
  // pistol grip (not lifted): full block raked like the Pistol, neck into the wrist, steel cap, guard tang
  const gr = G(h, 'GripRake', 0, 0, 0, RAKE);
  B(gr, 'GripBlock', 'WalnutDark', 0.10, 0.30, 0.13, 0, -0.01, 0);
  B(gr, 'GripNeck', 'WalnutDark', 0.10, 0.10, 0.05, 0, 0.11, 0.075);
  B(gr, 'GripCap', 'Steel', 0.104, 0.016, 0.134, 0, -0.168, 0);
  B(gr, 'GuardTang', 'Steel', 0.026, 0.09, 0.012, 0, 0.065, -0.071);
  B(gr, 'GripFrontGrain1', 'WalnutGrain', 0.012, 0.09, 0.004, 0.02, -0.06, -0.067, 0, 0, 0.04);
  B(gr, 'GripFrontGrain2', 'WalnutGrain', 0.01, 0.07, 0.004, -0.022, -0.09, -0.067, 0, 0, -0.05);
  checker(B, gr, 'GripCheckRight', 0.05, 1, -0.085, 0, 0.10, 0.09, 2, 0.75);
  checker(B, gr, 'GripCheckLeft', 0.05, -1, -0.055, 0, 0.17, 0.09, 2, 1.0);
  // signature brass: capsule inlay on the upper right grip panel, 4 upright tallies + 1 diagonal
  C(gr, 'InlayDiscFront', 'Brass', 0.022, 0.006, 0.053, 0, -0.022, 0, 0, PI / 2);
  C(gr, 'InlayDiscRear', 'Brass', 0.022, 0.006, 0.053, 0, 0.022, 0, 0, PI / 2);
  B(gr, 'InlayBridge', 'Brass', 0.006, 0.044, 0.044, 0.053, 0, 0);
  [-0.024, -0.008, 0.008, 0.024].forEach((z, i) => B(gr, 'TallyNotch' + (i + 1), 'Hair', 0.003, 0.03, 0.004, 0.0565, 0, z));
  B(gr, 'TallyNotch5', 'Hair', 0.003, 0.005, 0.062, 0.057, 0, 0, 0.55);

  /* ---------- Barrels (authored in concept space, re-based on the hinge) ---------- */
  const b = G(root, 'Barrels');
  for (const [s, n] of SIDES) {
    C(b, 'Barrel' + n, 'SteelDark', 0.055, 1.10, s * 0.057, 0.17, -0.75, PI / 2);
    C(b, 'MuzzleWear' + n, 'SteelWorn', 0.0556, 0.03, s * 0.057, 0.17, -1.285, PI / 2);
    C(b, 'Bore' + n, 'Hair', 0.036, 0.004, s * 0.057, 0.17, -1.3015, PI / 2);
    // breech end: a polished counterbore ring (the shell rim seats in it) round a dark chamber mouth, so the open
    // action shows two holes instead of solid barrel faces
    C(b, 'ChamberLip' + n, 'SteelWorn', 0.043, 0.004, s * 0.057, 0.17, -0.201, PI / 2);
    C(b, 'Chamber' + n, 'Hair', 0.035, 0.004, s * 0.057, 0.17, -0.2, PI / 2);
    B(b, 'BarrelWear' + n, 'SteelWorn', 0.014, 0.003, 0.30, s * 0.0966, 0.2096, -1.15, 0, 0, -s * PI / 4);
  }
  B(b, 'TopRib', 'SteelDark', 0.04, 0.05, 1.10, 0, 0.205, -0.75);
  B(b, 'BottomRib', 'SteelDark', 0.04, 0.05, 1.10, 0, 0.14, -0.75);
  B(b, 'RearSightLeft', 'Steel', 0.014, 0.016, 0.02, -0.013, 0.238, -0.215);
  B(b, 'RearSightRight', 'Steel', 0.014, 0.016, 0.02, 0.013, 0.238, -0.215);
  B(b, 'FrontSightBase', 'Steel', 0.016, 0.008, 0.022, 0, 0.234, -1.28);
  S(b, 'FrontSightBead', 'Brass', 0.012, 0, 0.234, -1.28);
  // beavertail fore-end, 0.60 total from just ahead of the knuckle: plank + cheeks + noses, belly under the rear, latch tip
  B(b, 'ForeEndPlank', 'WalnutDark', 0.21, 0.11, 0.525, 0, 0.07, -0.6745);
  C(b, 'ForeEndNose', 'WalnutDark', 0.055, 0.21, 0, 0.07, -0.937, 0, 0, PI / 2);
  for (const [s, n] of SIDES) {
    B(b, 'ForeEndCheek' + n, 'WalnutDark', 0.025, 0.15, 0.525, s * 0.1175, 0.10, -0.6745);
    C(b, 'CheekNose' + n, 'WalnutDark', 0.075, 0.025, s * 0.1175, 0.10, -0.937, 0, 0, PI / 2);
  }
  B(b, 'ForeEndBelly', 'WalnutDark', 0.25, 0.04, 0.24, 0, 0.005, -0.532);
  B(b, 'LatchTip', 'Steel', 0.07, 0.045, 0.03, 0, 0.055, -0.982);
  C(b, 'LatchButton', 'SteelDark', 0.013, 0.02, 0, 0.058, -0.999, PI / 2);
  for (const [s, n] of SIDES) {
    B(b, 'ForeEndLipWear' + n, 'WalnutWorn', 0.026, 0.006, 0.49, s * 0.1175, 0.176, -0.6745);
    grain(B, b, 'CheekGrain' + n, 0.13, s, s > 0
      ? [[0.042, -0.675, 0.44, 0.02, 0.014], [0.155, -0.705, 0.38, -0.03, 0.012], [0.095, -0.47, 0.06, 0.12, 0.014], [0.105, -0.88, 0.07, -0.1, 0.013]]
      : [[0.043, -0.695, 0.41, -0.025, 0.013], [0.156, -0.665, 0.44, 0.02, 0.014], [0.11, -0.465, 0.065, -0.09, 0.016], [0.09, -0.875, 0.06, 0.11, 0.012]]);
    checker(B, b, 'ForeEndCheck' + n, 0.13, s, 0.10, -0.6745, 0.08, 0.32, 2, 0.42);
  }
  for (const ch of b.children) { ch.position.x -= HINGE0[0]; ch.position.y -= HINGE0[1]; ch.position.z -= HINGE0[2]; }
  b.position.set(...HINGE);

  /* ---------- Shells (rims flush with the breech face) ---------- */
  const sh = G(root, 'Shells');
  [[0.057, 'Shell1'], [-0.057, 'Shell2']].forEach(([x, nm]) => {
    const s1 = G(sh, nm, x, 0.17 + UP, -0.197); // rim face just proud of the chamber mouth
    C(s1, 'Rim', 'Brass', 0.040, 0.006, 0, 0, -0.003, PI / 2);
    C(s1, 'Brass', 'Brass', 0.034, 0.03, 0, 0, -0.021, PI / 2);
    C(s1, 'Body', 'ShellRed', 0.033, 0.10, 0, 0, -0.086, PI / 2);
  });

  /* ---------- Markers ---------- */
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Hinge', ...HINGE);
  X(root, 'Muzzle', 0, 0.24, -1.30);
  X(root, 'MuzzleR', 0.057, 0.24, -1.30);
  X(root, 'MuzzleL', -0.057, 0.24, -1.30);
  X(root, 'LeftGrip', 0, 0.085, -0.70);
  X(root, 'EjectionPort', 0, 0.30, -0.19);

  return root;
}

export const KIT = { Coachgun };
