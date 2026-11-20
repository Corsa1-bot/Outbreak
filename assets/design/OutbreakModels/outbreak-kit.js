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

/* ---------------- 1. PISTOL ---------------- */
// Compact polymer striker pistol. Origin = centre of grip body (palm closes here). Bore y=0.12.
const RAKE = -0.26; // ~15deg grip rake (bottom back)
function Pistol(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'Pistol');
  const h = G(root, 'Handle');
  B(h, 'GripBody', 'Polymer', 0.09, 0.28, 0.12, 0, 0, 0, RAKE);
  const tx = G(h, 'GripTexture', 0, 0, 0, RAKE);
  B(tx, 'StippleLeft', 'SteelDark', 0.006, 0.15, 0.08, -0.047, -0.02, 0.005);
  B(tx, 'StippleRight', 'SteelDark', 0.006, 0.15, 0.08, 0.047, -0.02, 0.005);
  B(tx, 'StippleFront', 'SteelDark', 0.06, 0.15, 0.006, 0, -0.02, -0.062);
  B(h, 'Frame', 'Polymer', 0.092, 0.05, 0.44, 0, 0.06, -0.18);
  B(h, 'GuardBottom', 'Polymer', 0.03, 0.018, 0.13, 0, -0.02, -0.128);
  B(h, 'GuardFront', 'Polymer', 0.03, 0.055, 0.018, 0, 0.0075, -0.2);
  C(h, 'GuardCorner', 'Polymer', 0.017, 0.03, 0, -0.013, -0.192, 0, 0, PI / 2);
  B(h, 'GuardUndercut', 'Polymer', 0.075, 0.016, 0.03, 0, -0.016, -0.058, RAKE);
  B(h, 'Trigger', 'SteelDark', 0.02, 0.055, 0.018, 0, 0.015, -0.1, 0.2);
  B(h, 'TriggerSafety', 'Steel', 0.007, 0.035, 0.008, 0, 0.012, -0.112, 0.2);
  B(h, 'Beavertail', 'Polymer', 0.09, 0.025, 0.07, 0, 0.085, 0.07, 0.15);
  B(h, 'SlideStop', 'SteelDark', 0.008, 0.016, 0.07, -0.05, 0.075, -0.12);
  B(h, 'TakedownLever', 'SteelDark', 0.1, 0.012, 0.025, 0, 0.068, -0.215);
  const s = G(root, 'Slide', 0, 0.135, -0.165);
  B(s, 'SlideBody', 'Steel', 0.1, 0.1, 0.53);
  [0.195, 0.212, 0.229, 0.246].forEach((z, i) => B(s, 'RearSerration' + (i + 1), 'SteelDark', 0.106, 0.07, 0.008, 0, -0.005, z));
  [-0.17, -0.188].forEach((z, i) => B(s, 'FrontSerration' + (i + 1), 'SteelDark', 0.106, 0.07, 0.008, 0, -0.005, z));
  B(s, 'EjectionPort', 'Polymer', 0.062, 0.006, 0.12, 0.012, 0.048, -0.02);
  B(s, 'BarrelHood', 'Steel', 0.046, 0.008, 0.1, 0.008, 0.049, -0.018);
  B(s, 'FrontSight', 'SteelDark', 0.016, 0.024, 0.02, 0, 0.062, -0.245);
  B(s, 'RearSightLeft', 'SteelDark', 0.03, 0.026, 0.03, -0.026, 0.063, 0.24);
  B(s, 'RearSightRight', 'SteelDark', 0.03, 0.026, 0.03, 0.026, 0.063, 0.24);
  B(s, 'Extractor', 'SteelDark', 0.006, 0.014, 0.045, 0.052, 0.028, -0.02);
  B(s, 'StrikerBlock', 'SteelDark', 0.05, 0.05, 0.01, 0, 0.0, 0.27);
  C(s, 'Barrel', 'SteelDark', 0.022, 0.02, 0, -0.015, -0.27, PI / 2);
  const m = G(root, 'Mag', 0, 0, 0, RAKE);
  B(m, 'MagBody', 'SteelDark', 0.07, 0.26, 0.1);
  B(m, 'MagBase', 'Polymer', 0.098, 0.03, 0.13, 0, -0.155, 0.005);
  B(m, 'MagBaseLip', 'Polymer', 0.104, 0.012, 0.15, 0, -0.176, -0.002);
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, 0.12, -0.44);
  return root;
}

/* ---------------- 2. KNIFE ---------------- */
// Clip-point combat knife. Handle centred on origin (z +0.18..-0.17), blade to tip z=-0.675, edge down.
// Coated blade (SteelDark) with a bright honed edge bevel (Steel), darker spine/fuller (Polymer).
function Knife(THREE) {
  const { B, C, S, G, X } = tools(THREE);
  const root = G(null, 'Knife');
  const h = G(root, 'Handle');
  C(h, 'HandleCore', 'Polymer', 0.038, 0.27, 0, 0, 0, PI / 2);
  [-0.105, -0.05, 0.005, 0.06].forEach((z, i) => C(h, 'GripRidge' + (i + 1), 'Polymer', 0.045, 0.03, 0, 0, z, PI / 2));
  C(h, 'Wrap', 'Leather', 0.046, 0.045, 0, 0, 0.108, PI / 2);
  C(h, 'Bolster', 'SteelDark', 0.043, 0.02, 0, 0, -0.14, PI / 2);
  B(h, 'CrossGuard', 'Steel', 0.045, 0.19, 0.022, 0, -0.01, -0.158);
  S(h, 'GuardTipTop', 'Steel', 0.02, 0, 0.085, -0.158);
  S(h, 'GuardTipBottom', 'Steel', 0.02, 0, -0.105, -0.158);
  C(h, 'Pommel', 'Steel', 0.044, 0.03, 0, 0, 0.145, PI / 2);
  B(h, 'PommelCap', 'SteelDark', 0.04, 0.06, 0.03, 0, 0, 0.168);
  B(h, 'LanyardHole', 'Polymer', 0.044, 0.018, 0.014, 0, 0, 0.17);
  const bl = G(root, 'Blade');
  B(bl, 'Ricasso', 'SteelDark', 0.022, 0.095, 0.04, 0, -0.002, -0.19);
  B(bl, 'BladeMain', 'SteelDark', 0.02, 0.09, 0.34, 0, 0, -0.34);
  B(bl, 'BladeFill', 'SteelDark', 0.02, 0.044, 0.08, 0, 0, -0.55);
  B(bl, 'BladeClip', 'SteelDark', 0.02, 0.018, 0.181, 0, 0.0133, -0.5853, -0.252);
  B(bl, 'BladeBelly', 'SteelDark', 0.02, 0.018, 0.161, 0, -0.0138, -0.595, 0.283);
  B(bl, 'EdgeBevel', 'Steel', 0.024, 0.016, 0.29, 0, -0.037, -0.375);
  B(bl, 'BellyBevel', 'Steel', 0.024, 0.012, 0.15, 0, -0.0167, -0.5958, 0.283);
  B(bl, 'Spine', 'Polymer', 0.024, 0.012, 0.3, 0, 0.041, -0.36);
  [-0.22, -0.245, -0.27, -0.295].forEach((z, i) => B(bl, 'SawTooth' + (i + 1), 'SteelDark', 0.024, 0.017, 0.017, 0, 0.047, z, PI / 4));
  B(bl, 'Fuller', 'Polymer', 0.022, 0.014, 0.22, 0, 0.012, -0.34);
  B(bl, 'BloodSmear', 'Blood', 0.0215, 0.03, 0.1, 0, -0.02, -0.47);
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Tip', 0, 0, -0.675);
  return root;
}

/* ---------------- 3. ARMS ---------------- */
function Arms(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'Arms');
  B(root, 'Root', 'Glove', 0.2, 0.2, 0.2);
  // Arm group sits at the elbow, local +Z toward hand, +Y = top of forearm.
  const limb = (name, elbow, hand, left) => {
    const side = left ? -1 : 1;
    const g = G(root, name, ...elbow);
    g.lookAt(new THREE.Vector3(...hand));
    const L = new THREE.Vector3(...elbow).distanceTo(new THREE.Vector3(...hand));
    const sl = L * 0.5 + 0.1;
    // Sleeve: body, two fold bands, outer seam, rolled cuff (two rings)
    B(g, 'Sleeve', 'Sleeve', 0.32, 0.32, sl, 0, 0, sl / 2 - 0.1);
    B(g, 'FoldBand1', 'Sleeve', 0.335, 0.335, 0.035, 0, 0, L * 0.12, 0, 0, 0.08);
    B(g, 'FoldBand2', 'Sleeve', 0.335, 0.335, 0.035, 0, 0, L * 0.3, 0, 0, -0.06);
    B(g, 'SleeveSeam', 'ClothDark', 0.012, 0.016, sl, side * 0.161, -0.04, sl / 2 - 0.1);
    B(g, 'SleeveRoll', 'Sleeve', 0.37, 0.37, 0.11, 0, 0, L * 0.5);
    B(g, 'SleeveRollLip', 'ClothDark', 0.38, 0.38, 0.025, 0, 0, L * 0.5 + 0.055);
    // Glove gauntlet
    B(g, 'GloveCuff', 'Glove', 0.25, 0.25, L * 0.36, 0, 0, L * 0.74);
    B(g, 'CuffTrim', 'Leather', 0.27, 0.27, 0.03, 0, 0, L * 0.575);
    const hg = G(g, 'Hand', 0, 0, L);
    hg.quaternion.copy(g.quaternion).invert();   // hand pieces in Arms space
    const w = (x, y, z) => [x - hand[0], y - hand[1], z - hand[2]];
    const gh = G(hg, 'GripHand', ...w(0, 0, 0), RAKE); // aligned with pistol grip (x ±0.045, y ±0.14, z ±0.06)
    if (!left) {
      B(g, 'TacStrap', 'ClothDark', 0.275, 0.275, 0.05, 0, 0, L * 0.68);
      B(g, 'TacBuckle', 'SteelDark', 0.07, 0.02, 0.045, 0, 0.143, L * 0.68);
      B(gh, 'Palm', 'Glove', 0.04, 0.2, 0.13, 0.065, -0.02, 0.005);
      B(gh, 'BackOfHand', 'Glove', 0.03, 0.17, 0.11, 0.095, -0.015, 0.01);
      B(gh, 'BackSeam', 'Leather', 0.006, 0.15, 0.01, 0.112, -0.015, 0.01);
      B(gh, 'KnucklePad', 'Leather', 0.035, 0.15, 0.04, 0.09, -0.08, -0.055);
      B(gh, 'Heel', 'Glove', 0.11, 0.12, 0.04, 0.02, -0.04, 0.078);
      B(gh, 'Web', 'Glove', 0.09, 0.04, 0.05, 0.02, 0.1, 0.075);
      [['Middle', -0.055, 0.04], ['Ring', -0.098, 0.04], ['Pinky', -0.137, 0.034]].forEach(([n, y, t]) => {
        B(gh, n + 'Finger', 'Glove', 0.15, t, 0.045, 0.01, y, -0.08);
        B(gh, n + 'Tip', 'Glove', 0.03, t, 0.075, -0.06, y, -0.035);
      });
      B(hg, 'IndexBase', 'Glove', 0.04, 0.04, 0.05, ...w(0.075, 0.03, -0.035));
      B(hg, 'IndexFinger', 'Glove', 0.024, 0.026, 0.15, ...w(0.058, 0.055, -0.115));
      B(hg, 'ThumbBase', 'Glove', 0.04, 0.04, 0.07, ...w(-0.06, 0.06, 0.04));
      B(hg, 'Thumb', 'Glove', 0.032, 0.035, 0.11, ...w(-0.062, 0.07, -0.05));
    } else {
      B(gh, 'Palm', 'Glove', 0.05, 0.17, 0.17, -0.1, -0.06, -0.02);
      B(gh, 'BackOfHand', 'Glove', 0.025, 0.14, 0.14, -0.135, -0.06, -0.02);
      B(gh, 'BackSeam', 'Leather', 0.006, 0.12, 0.01, -0.15, -0.06, -0.02);
      B(gh, 'KnucklePad', 'Leather', 0.035, 0.13, 0.04, -0.11, -0.09, -0.12);
      [['Index', -0.05], ['Middle', -0.092], ['Ring', -0.134]].forEach(([n, y]) =>
        B(gh, n + 'Finger', 'Glove', 0.17, 0.038, 0.04, 0, y, -0.125));
      B(hg, 'ThumbBase', 'Glove', 0.04, 0.045, 0.07, ...w(-0.09, 0, -0.05));
      B(hg, 'Thumb', 'Glove', 0.032, 0.035, 0.13, ...w(-0.065, 0.035, -0.12));
      // Square watch. Strap wraps the 0.25 cuff; "Watch" group's +Y points out of the wrist.
      const wz = L * 0.8, r = 0.1325;
      const st = G(g, 'WatchStrap', 0, 0, wz);
      B(st, 'StrapTop', 'Leather', 0.28, 0.015, 0.05, 0, r, 0);
      B(st, 'StrapBottom', 'Leather', 0.28, 0.015, 0.05, 0, -r, 0);
      B(st, 'StrapLeft', 'Leather', 0.015, 0.25, 0.05, -r, 0, 0);
      B(st, 'StrapRight', 'Leather', 0.015, 0.25, 0.05, r, 0, 0);
      [-0.07, -0.045, -0.02].forEach((x, i) => B(st, 'StrapHole' + (i + 1), 'Glove', 0.012, 0.004, 0.012, x, -r - 0.008, 0));
      B(st, 'Buckle', 'Steel', 0.03, 0.008, 0.056, 0.055, -r - 0.009, 0);
      B(st, 'BuckleTongue', 'SteelDark', 0.034, 0.005, 0.007, 0.045, -r - 0.014, 0);
      const wt = G(g, 'Watch', 0, r + 0.0075, wz);
      for (const sz of [-1, 1]) for (const sx of [-1, 1])
        B(wt, 'Lug' + (sz < 0 ? 'Back' : 'Front') + (sx < 0 ? 'L' : 'R'), 'Steel', 0.02, 0.012, 0.03, sx * 0.04, 0.006, sz * 0.075);
      B(wt, 'CaseX', 'Steel', 0.13, 0.02, 0.11, 0, 0.01, 0);
      B(wt, 'CaseZ', 'Steel', 0.11, 0.02, 0.13, 0, 0.01, 0);
      for (const sz of [-1, 1]) for (const sx of [-1, 1])
        C(wt, 'CaseCorner' + (sz < 0 ? 'B' : 'F') + (sx < 0 ? 'L' : 'R'), 'Steel', 0.01, 0.02, sx * 0.055, 0.01, sz * 0.055);
      B(wt, 'Bezel', 'SteelDark', 0.122, 0.006, 0.122, 0, 0.023, 0);
      B(wt, 'WatchFace', 'Polymer', 0.1, 0.005, 0.1, 0, 0.0285, 0);
      B(wt, 'WatchGlass', 'Glass', 0.104, 0.002, 0.104, 0, 0.032, 0);
      C(wt, 'Crown', 'Steel', 0.009, 0.016, 0.072, 0.012, 0, 0, 0, PI / 2);
    }
    return g;
  };
  limb('RightArm', [0.2, -0.5, 0.9], [0.03, -0.06, 0.03], false);
  limb('LeftArm', [-0.55, -0.55, 0.75], [-0.11, -0.14, -0.02], true);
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
function Walker2(THREE) {
  const T = tools(THREE, { Skin: 0x6b737c, SkinDark: 0x474e57, Cloth: 0x8d8c84, ClothDark: 0x2e3035, Denim: 0x3a3f52 });
  const { B } = T;
  const { root, P } = rig(T, 'Walker2', WALKER_D);
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.15, 1.0, 1.15, 0, 0.05, 0.02);
  B(h, 'Jaw', 'SkinDark', 0.85, 0.3, 0.85, 0.05, -0.45, -0.1, 0, 0, -0.12);
  B(h, 'Mouth', 'Blood', 0.6, 0.26, 0.04, 0, -0.35, -0.565);
  B(h, 'TeethUpper', 'Teeth', 0.5, 0.08, 0.04, 0, -0.26, -0.58);
  B(h, 'TeethLower', 'Teeth', 0.42, 0.07, 0.04, 0.05, -0.46, -0.535, 0, 0, -0.12);
  eyes(T, h, 0.25, 0.13, -0.565, 0.28, 0.18, 0.055);
  B(h, 'CheekHole', 'Flesh', 0.04, 0.42, 0.55, 0.585, -0.2, -0.2);
  B(h, 'CheekTeeth', 'Teeth', 0.05, 0.1, 0.42, 0.6, -0.27, -0.22);
  B(h, 'JawBone', 'Bone', 0.05, 0.1, 0.5, 0.6, -0.4, -0.15);
  B(h, 'Combover', 'Hair', 0.9, 0.08, 0.9, -0.05, 0.58, 0.05);
  B(h, 'HairSide', 'Hair', 0.06, 0.35, 0.6, -0.6, 0.25, 0.2);
  B(h, 'ChinBlood', 'Blood', 0.4, 0.2, 0.03, 0, -0.5, -0.54);
  const u = P.UpperTorso;
  B(u, 'Shirt', 'Cloth', 2, 1.6, 1);
  B(u, 'Collar', 'Cloth', 0.95, 0.14, 0.65, 0, 0.82, -0.05);
  B(u, 'Neck', 'Skin', 0.3, 0.25, 0.03, 0, 0.65, -0.505);
  B(u, 'BloodFront', 'Blood', 0.7, 1.1, 0.02, 0, 0.15, -0.505);
  B(u, 'TieKnot', 'Denim', 0.16, 0.12, 0.06, 0.05, 0.5, -0.53);
  B(u, 'Tie', 'Denim', 0.2, 0.75, 0.035, 0.12, 0.08, -0.525, 0, 0, 0.12);
  B(u, 'ShoulderBite', 'Flesh', 0.4, 0.04, 0.5, -0.7, 0.8, -0.1);
  B(u, 'BackTear', 'Flesh', 0.5, 0.4, 0.03, -0.3, -0.2, 0.51);
  const l = P.LowerTorso;
  B(l, 'Slacks', 'ClothDark', 2, 0.4, 1);
  B(l, 'Belt', 'Leather', 2.02, 0.1, 1.02, 0, 0.13, 0);
  B(l, 'ShirtTail', 'Cloth', 0.5, 0.35, 0.04, 0.5, -0.05, -0.53, 0, 0, 0.1);
  for (const S of ['Left', 'Right']) {
    B(P[S + 'UpperArm'], 'Sleeve', 'Cloth', 1, 1.2, 1);
    B(P[S + 'LowerArm'], 'Sleeve', 'Cloth', 1, 0.85, 1, 0, 0.175, 0);
    B(P[S + 'LowerArm'], 'Wrist', 'Skin', 0.9, 0.36, 0.9, 0, -0.42, 0);
    B(P[S + 'Hand'], 'Palm', 'Skin', 0.95, 0.35, 0.85, 0, 0, 0.075);
    B(P[S + 'Hand'], 'Fingers', 'SkinDark', 0.95, 0.28, 0.3, 0, -0.035, -0.35);
  }
  B(P.RightLowerArm, 'SleeveRip', 'Flesh', 0.03, 0.4, 0.4, 0.505, 0.1, 0);
  B(P.LeftHand, 'HandBlood', 'Blood', 0.6, 0.03, 0.5, 0, 0.18, 0);
  for (const S of ['Left', 'Right']) {
    B(P[S + 'UpperLeg'], 'Slacks', 'ClothDark', 1, 1.2, 1);
    B(P[S + 'LowerLeg'], 'Slacks', 'ClothDark', 0.95, 1.2, 0.95);
    B(P[S + 'Foot'], 'Shoe', 'Leather', 0.95, 0.28, 1.15, 0, 0.035, 0);
    B(P[S + 'Foot'], 'Sole', 'Polymer', 1, 0.08, 1.2, 0, -0.135, 0);
  }
  B(P.LeftUpperLeg, 'KneeTear', 'Flesh', 0.5, 0.3, 0.03, 0.1, -0.4, -0.51);
  return root;
}

/* ---------------- 4c. WALKER3 — hoodie + cargos ---------------- */
function Walker3(THREE) {
  const T = tools(THREE, { Skin: 0x56644f, SkinDark: 0x3b4637, Cloth: 0x4a4e4b, ClothDark: 0x55513f });
  const { B, C } = T;
  const { root, P } = rig(T, 'Walker3', WALKER_D);
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.15, 1.0, 1.15, 0, 0.05, 0.02);
  B(h, 'Brow', 'SkinDark', 0.95, 0.12, 0.1, 0, 0.27, -0.57);
  B(h, 'Jaw', 'SkinDark', 0.9, 0.3, 0.9, 0, -0.45, -0.1);
  B(h, 'Mouth', 'Blood', 0.55, 0.18, 0.04, -0.08, -0.36, -0.565);
  B(h, 'TeethRow', 'Teeth', 0.45, 0.07, 0.04, -0.08, -0.33, -0.58);
  eyes(T, h, 0.24, 0.1, -0.565, 0.32, 0.22, 0.06);
  B(h, 'ScalpWound', 'Flesh', 0.5, 0.06, 0.5, 0.15, 0.56, 0.05);
  B(h, 'SkullPatch', 'Bone', 0.34, 0.07, 0.34, 0.15, 0.57, 0.05);
  B(h, 'HairPatchA', 'Hair', 0.4, 0.1, 0.7, -0.33, 0.57, 0.1);
  B(h, 'HairPatchB', 'Hair', 0.3, 0.08, 0.3, 0.25, 0.56, 0.42);
  const u = P.UpperTorso;
  B(u, 'Hoodie', 'Cloth', 2, 1.6, 1);
  B(u, 'HoodDown', 'Cloth', 1.3, 0.45, 0.4, 0, 0.58, 0.35);
  B(u, 'Neck', 'Skin', 0.7, 0.04, 0.45, 0, 0.81, -0.1);
  B(u, 'Zipper', 'SteelDark', 0.05, 1.2, 0.03, 0, 0.1, -0.51);
  B(u, 'TornHole', 'Flesh', 0.45, 0.4, 0.03, 0.5, -0.1, -0.51);
  B(u, 'BackBlood', 'Blood', 1.3, 1.0, 0.03, 0.1, 0.05, 0.51);
  B(u, 'BackDrip', 'Blood', 0.25, 0.5, 0.03, -0.4, -0.55, 0.51);
  B(u, 'HemFlap', 'Cloth', 0.4, 0.4, 0.05, -0.6, -0.7, -0.5, 0.1, 0, -0.25);
  B(P.LowerTorso, 'Cargo', 'ClothDark', 2, 0.4, 1);
  B(P.LowerTorso, 'Webbing', 'Leather', 2.02, 0.1, 1.02, 0, 0.13, 0);
  B(P.LeftUpperArm, 'Sleeve', 'Cloth', 1, 1.2, 1);
  B(P.RightUpperArm, 'Sleeve', 'Cloth', 1, 1.2, 1);
  B(P.LeftLowerArm, 'Sleeve', 'Cloth', 0.95, 1.2, 0.95);
  B(P.RightLowerArm, 'PushedSleeve', 'Cloth', 1, 0.5, 1, 0, 0.35, 0);
  B(P.RightLowerArm, 'Forearm', 'Skin', 0.9, 0.7, 0.9, 0, -0.25, 0);
  B(P.RightLowerArm, 'Wound', 'Flesh', 0.03, 0.4, 0.4, 0.455, -0.25, 0);
  for (const S of ['Left', 'Right']) {
    const hd = P[S + 'Hand'];
    B(hd, 'Palm', 'Skin', 0.95, 0.35, 0.85, 0, 0, 0.075);
    B(hd, 'Fingers', 'Blood', 0.95, 0.28, 0.3, 0, -0.035, -0.35);
    B(hd, 'HandBlood', 'Blood', 0.6, 0.03, 0.55, 0, 0.18, -0.05);
  }
  for (const [S, s] of [['Left', -1], ['Right', 1]]) {
    B(P[S + 'UpperLeg'], 'Cargo', 'ClothDark', 1, 1.2, 1);
    B(P[S + 'UpperLeg'], 'SidePocket', 'ClothDark', 0.08, 0.4, 0.5, s * 0.52, -0.1, 0);
    B(P[S + 'Foot'], 'Boot', 'Leather', 0.95, 0.28, 1.15, 0, 0.035, 0);
    B(P[S + 'Foot'], 'Sole', 'Polymer', 1, 0.08, 1.2, 0, -0.135, 0);
  }
  B(P.LeftLowerLeg, 'Cargo', 'ClothDark', 0.95, 1.2, 0.95);
  const rl = P.RightLowerLeg;
  B(rl, 'TornCargo', 'ClothDark', 1, 0.55, 1, 0, 0.325, 0);
  B(rl, 'Shin', 'Skin', 0.82, 0.66, 0.82, 0, -0.27, 0);
  B(rl, 'ShinWound', 'Flesh', 0.4, 0.6, 0.03, 0, -0.25, -0.42);
  C(rl, 'ShinBone', 'Bone', 0.07, 0.7, 0, -0.22, -0.44);
  return root;
}

/* ---------------- 5. RUNNER ---------------- */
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

export const KIT = { Pistol, Knife, Arms, Walker, Walker2, Walker3, Runner, Brute };
export const PALETTE = Object.fromEntries(Object.entries(PAL).map(([k, v]) => [k, v[0]]));
