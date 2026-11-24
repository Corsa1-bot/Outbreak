// Outbreak Models — Mauler (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (mauler-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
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

/* ---------------- MAULER ----------------
   Drum-fed full-auto combat shotgun. Origin = pistol-grip centre (raked).
   Bore y=0.17. Receiver z +0.03..-0.5, heat shield -0.52..-1.12, barrel to -1.2, breacher to -1.34, recoil pad to +0.79.
   Sight line y=0.33 (top of rear notch posts = top of front post). */
function Mauler(THREE) {
  const T = tools(THREE, { Accent: 0x8e2a22, Furniture: 0x3c463c });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.17, SL = 0.33;
  const root = G(null, 'Mauler');
  const h = G(root, 'Handle');

  // ---- Bulky ribbed receiver
  B(h, 'Receiver', 'SteelDark', 0.13, 0.16, 0.53, 0, 0.17, -0.235);
  B(h, 'RearCap', 'Steel', 0.12, 0.14, 0.02, 0, 0.17, 0.04);
  B(h, 'FrontCollar', 'Steel', 0.136, 0.15, 0.02, 0, 0.17, -0.505);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'Polymer', 0.008, 0.008, 0.51, s * 0.063, 0.248, -0.235);
    B(h, 'BottomBevel' + n, 'Polymer', 0.008, 0.008, 0.51, s * 0.063, 0.092, -0.235);
    for (let i = 0; i < 5; i++) B(h, 'Rib' + n + (i + 1), 'Steel', 0.008, 0.12, 0.016, s * 0.068, 0.17, -0.06 - i * 0.04);
    [-0.47, -0.3, 0.0].forEach((z, i) => {
      C(h, 'RivetTop' + n + (i + 1), 'Steel', 0.007, 0.006, s * 0.067, 0.228, z, 0, 0, AX);
      C(h, 'RivetBot' + n + (i + 1), 'Steel', 0.007, 0.006, s * 0.067, 0.112, z, 0, 0, AX);
    });
    B(h, 'WornEdge' + n, 'Steel', 0.004, 0.006, 0.08, s * 0.066, 0.25, -0.44);
  }
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.05, 0.12, 0.0665, 0.2, -0.4);
  B(h, 'BoltFace', 'Steel', 0.004, 0.035, 0.05, 0.067, 0.2, -0.38);
  B(h, 'CaseDeflector', 'Steel', 0.02, 0.05, 0.03, 0.075, 0.2, -0.325);
  B(h, 'ChargingSlot', 'Polymer', 0.004, 0.016, 0.2, -0.0665, 0.21, -0.28);
  // Carry rail + flip-up rear
  B(h, 'RailBase', 'Polymer', 0.05, 0.014, 0.5, 0, 0.257, -0.235);
  for (let i = 0; i < 14; i++) B(h, 'RailRib' + (i + 1), 'SteelDark', 0.056, 0.01, 0.014, 0, 0.269, -0.01 - i * 0.034);
  B(h, 'RearSightBase', 'SteelDark', 0.05, 0.02, 0.04, 0, 0.284, -0.02);
  C(h, 'RearSightHinge', 'Steel', 0.006, 0.054, 0, 0.29, -0.03, 0, 0, AX);
  B(h, 'RearSightLeaf', 'SteelDark', 0.05, 0.03, 0.008, 0, 0.305, -0.02);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.012, 0.008, -0.014, SL - 0.006, -0.02);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.012, 0.008, 0.014, SL - 0.006, -0.02);
  C(h, 'RearSightWindage', 'Steel', 0.006, 0.008, 0.028, 0.295, -0.02, 0, 0, AX);

  // ---- Barrel, heat shield with hole rows, breaching muzzle
  C(h, 'Barrel', 'SteelDark', 0.034, 0.72, 0, BY, -0.85, AX);
  B(h, 'HeatShield', 'Steel', 0.1, 0.06, 0.6, 0, 0.205, -0.82);
  B(h, 'ShieldSideL', 'Steel', 0.008, 0.06, 0.6, -0.048, 0.17, -0.82);
  B(h, 'ShieldSideR', 'Steel', 0.008, 0.06, 0.6, 0.048, 0.17, -0.82);
  for (let i = 0; i < 7; i++) for (const [n, x] of [['L', -0.025], ['R', 0.025]])
    C(h, 'ShieldHole' + n + (i + 1), 'Polymer', 0.012, 0.004, x, 0.2355, -0.56 - i * 0.08);
  for (let i = 0; i < 5; i++) for (const [n, s] of [['L', -1], ['R', 1]])
    C(h, 'SideHole' + n + (i + 1), 'Polymer', 0.01, 0.004, s * 0.0525, 0.18, -0.6 - i * 0.1, 0, 0, AX);
  [-0.54, -1.1].forEach((z, i) => B(h, 'ShieldClamp' + (i + 1), 'SteelDark', 0.106, 0.07, 0.02, 0, 0.2, z));
  B(h, 'FrontRail', 'Polymer', 0.04, 0.012, 0.12, 0, 0.242, -1.04);
  B(h, 'FrontSightBase', 'SteelDark', 0.04, 0.03, 0.03, 0, 0.263, -1.06);
  B(h, 'FrontSightEarL', 'Steel', 0.006, 0.05, 0.02, -0.02, 0.298, -1.06);
  B(h, 'FrontSightEarR', 'Steel', 0.006, 0.05, 0.02, 0.02, 0.298, -1.06);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.052, 0.012, 0, SL - 0.026, -1.06);
  B(h, 'FrontSightTip', 'Bone', 0.016, 0.006, 0.013, 0, SL - 0.003, -1.06);
  C(h, 'BreacherBody', 'Steel', 0.05, 0.1, 0, BY, -1.26, AX);
  C(h, 'BreacherCollar', 'SteelDark', 0.052, 0.02, 0, BY, -1.21, AX);
  C(h, 'BreacherBore', 'Polymer', 0.03, 0.004, 0, BY, -1.3105, AX);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3;
    B(h, 'BreacherTooth' + (i + 1), 'SteelDark', 0.022, 0.016, 0.03, Math.sin(a) * 0.04, BY + Math.cos(a) * 0.04, -1.325, 0, 0, -a);
    B(h, 'BreacherPort' + (i + 1), 'Polymer', 0.012, 0.004, 0.04, Math.sin(a + PI / 6) * 0.0505, BY + Math.cos(a + PI / 6) * 0.0505, -1.26, 0, 0, -(a + PI / 6)); }
  C(h, 'BreacherScrew', 'Steel', 0.006, 0.006, 0.0, BY - 0.052, -1.23);

  // ---- Handguard (under the barrel)
  B(h, 'Handguard', 'Furniture', 0.11, 0.08, 0.46, 0, 0.11, -0.75);
  B(h, 'HGInsertL', 'GripPolymer', 0.006, 0.05, 0.36, -0.056, 0.105, -0.75);
  B(h, 'HGInsertR', 'GripPolymer', 0.006, 0.05, 0.36, 0.056, 0.105, -0.75);
  for (let i = 0; i < 5; i++) B(h, 'HGGrip' + (i + 1), 'GripPolymer', 0.09, 0.008, 0.03, 0, 0.066, -0.6 - i * 0.065);
  B(h, 'HGNose', 'Furniture', 0.1, 0.07, 0.03, 0, 0.115, -0.995);
  B(h, 'HGLip', 'Furniture', 0.1, 0.02, 0.03, 0, 0.065, -0.54);
  B(h, 'HGWear', 'Steel', 0.004, 0.012, 0.06, 0.0555, 0.14, -0.95);
  [-0.6, -0.9].forEach((z, i) => C(h, 'HGPin' + (i + 1), 'Steel', 0.006, 0.116, 0, 0.13, z, 0, 0, AX));
  B(h, 'FrontSwivelStud', 'SteelDark', 0.016, 0.02, 0.02, 0, 0.06, -0.97);
  const fsw = G(h, 'FrontSwivel', 0, 0.035, -0.97);
  B(fsw, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
  B(fsw, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
  B(fsw, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);

  // ---- Lower: mag well, trigger group, safety + warning stripe
  B(h, 'Lower', 'Furniture', 0.11, 0.05, 0.36, 0, 0.065, -0.16);
  B(h, 'MagWell', 'SteelDark', 0.1, 0.03, 0.14, 0, 0.03, -0.33);
  B(h, 'MagWellLip', 'Steel', 0.104, 0.008, 0.144, 0, 0.012, -0.33);
  B(h, 'GuardBottom', 'Furniture', 0.026, 0.018, 0.14, 0, -0.02, -0.12);
  B(h, 'GuardFront', 'Furniture', 0.026, 0.07, 0.018, 0, 0.015, -0.19);
  C(h, 'GuardCorner', 'Furniture', 0.013, 0.026, 0, -0.012, -0.184, 0, 0, AX);
  B(h, 'GuardTail', 'Furniture', 0.026, 0.018, 0.04, 0, -0.025, -0.05, -0.3);
  B(h, 'Trigger', 'Steel', 0.014, 0.055, 0.016, 0, 0.02, -0.1, 0.2);
  S(h, 'TriggerTip', 'Steel', 0.009, 0, -0.007, -0.106);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.114, 0, 0.065, -0.1, 0, 0, AX);
  C(h, 'SafetyPivot', 'Steel', 0.012, 0.008, -0.058, 0.075, -0.06, 0, 0, AX);
  B(h, 'SafetyLever', 'Steel', 0.006, 0.012, 0.04, -0.062, 0.075, -0.08);
  B(h, 'WarningStripe', 'Accent', 0.004, 0.012, 0.05, -0.0565, 0.06, -0.12);
  B(h, 'WarningStripeB', 'Accent', 0.004, 0.012, 0.05, 0.0565, 0.06, -0.12);
  B(h, 'MagRelease', 'Steel', 0.03, 0.016, 0.016, 0, 0.012, -0.245);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.09, 0.28, 0.12);
  B(gg, 'InsertL', 'GripPolymer', 0.006, 0.17, 0.085, -0.047, -0.01, 0.005);
  B(gg, 'InsertR', 'GripPolymer', 0.006, 0.17, 0.085, 0.047, -0.01, 0.005);
  [0.035, -0.03, -0.09].forEach((y, i) => B(gg, 'FingerGroove' + (i + 1), 'GripPolymer', 0.08, 0.012, 0.008, 0, y, -0.061));
  B(gg, 'GripCap', 'SteelDark', 0.094, 0.018, 0.124, 0, -0.149, 0);
  C(gg, 'GripScrew', 'Steel', 0.006, 0.004, 0, -0.159, 0.01);
  B(gg, 'Beavertail', 'Furniture', 0.09, 0.025, 0.07, 0, 0.145, 0.07, 0.15);

  // ---- Fixed stock + thick recoil pad
  B(h, 'StockNeck', 'Furniture', 0.1, 0.12, 0.3, 0, 0.17, 0.2);
  B(h, 'StockBody', 'Furniture', 0.1, 0.24, 0.3, 0, 0.11, 0.5);
  B(h, 'StockCheek', 'GripPolymer', 0.08, 0.02, 0.3, 0, 0.24, 0.42);
  B(h, 'StockInsertL', 'GripPolymer', 0.006, 0.1, 0.22, -0.051, 0.1, 0.5);
  B(h, 'StockInsertR', 'GripPolymer', 0.006, 0.1, 0.22, 0.051, 0.1, 0.5);
  B(h, 'StockToe', 'Furniture', 0.09, 0.05, 0.14, 0, -0.03, 0.44, 0.45);
  B(h, 'StockSeamL', 'Polymer', 0.004, 0.006, 0.58, -0.051, 0.23, 0.35);
  B(h, 'StockSeamR', 'Polymer', 0.004, 0.006, 0.58, 0.051, 0.23, 0.35);
  B(h, 'StockWearA', 'Steel', 0.004, 0.03, 0.05, 0.051, 0.0, 0.6);
  B(h, 'StockWearB', 'GripPolymer', 0.03, 0.004, 0.04, 0.02, 0.2305, 0.62);
  B(h, 'PadSpacer', 'SteelDark', 0.1, 0.24, 0.01, 0, 0.11, 0.655);
  B(h, 'RecoilPad', 'Polymer', 0.105, 0.25, 0.07, 0, 0.11, 0.695);
  [0.02, 0.08, 0.14, 0.2].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.107, 0.01, 0.072, 0, y, 0.696));
  C(h, 'PadScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.2, 0.731, AX);
  C(h, 'PadScrewBottom', 'SteelDark', 0.007, 0.004, 0, 0.02, 0.731, AX);
  C(h, 'RearSwivelStud', 'SteelDark', 0.008, 0.02, -0.055, 0.1, 0.5, 0, 0, AX);
  B(h, 'SlingStub', 'ClothDark', 0.006, 0.08, 0.035, -0.06, 0.05, 0.51, 0.25);

  // ---- Bolt: charging handle (left)
  const bo = G(root, 'Bolt');
  B(bo, 'HandleStem', 'Steel', 0.03, 0.016, 0.025, -0.08, 0.21, -0.36);
  B(bo, 'HandlePaddle', 'SteelDark', 0.016, 0.045, 0.045, -0.1, 0.21, -0.36);
  B(bo, 'PaddleRidgeA', 'Steel', 0.018, 0.004, 0.047, -0.1, 0.225, -0.36);
  B(bo, 'PaddleRidgeB', 'Steel', 0.018, 0.004, 0.047, -0.1, 0.195, -0.36);

  // ---- Mag: 10-round drum (axis along X), shell window on the right face
  const DY = -0.11, R = 0.13, DW = 0.13;
  const m = G(root, 'Mag', 0, 0, -0.33);
  B(m, 'FeedTower', 'SteelDark', 0.09, 0.1, 0.12, 0, -0.03, 0);
  B(m, 'TowerLips', 'Steel', 0.08, 0.012, 0.11, 0, 0.012, 0);
  C(m, 'TopShell', 'Accent', 0.024, 0.07, 0, 0.0, 0.0, AX);
  C(m, 'TopShellBase', 'Brass', 0.025, 0.02, 0, 0.0, 0.045, AX);
  C(m, 'Drum', 'Furniture', R, DW, 0, DY, 0, 0, 0, AX);
  C(m, 'DrumRimBand', 'SteelDark', R + 0.003, 0.03, 0, DY, 0, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    C(m, 'DrumFace' + n, 'GripPolymer', R - 0.015, 0.004, s * (DW / 2 + 0.002), DY, 0, 0, 0, AX);
    C(m, 'DrumHub' + n, 'SteelDark', 0.03, 0.012, s * (DW / 2 + 0.006), DY, 0, 0, 0, AX);
    C(m, 'HubScrew' + n, 'Steel', 0.008, 0.004, s * (DW / 2 + 0.013), DY, 0, 0, 0, AX);
    for (let i = 0; i < 6; i++) { const a = i * PI / 3 + PI / 6;
      B(m, 'FaceRib' + n + (i + 1), 'Furniture', 0.006, 0.07, 0.014, s * (DW / 2 + 0.004), DY + Math.cos(a) * 0.075, Math.sin(a) * 0.075, -a); }
  }
  // window strip: radial slot from hub down-back, with shells (bodies along Z) visible
  const wa = 2.4, wx = DW / 2 + 0.006;
  const wcz = Math.sin(wa) * 0.08, wcy = DY + Math.cos(wa) * 0.08;
  B(m, 'WindowFrame', 'SteelDark', 0.006, 0.11, 0.05, wx, wcy, wcz, -wa + PI);
  B(m, 'WindowSlot', 'Polymer', 0.004, 0.09, 0.034, wx + 0.0015, wcy, wcz, -wa + PI);
  [0.045, 0.072, 0.099].forEach((d, i) => {
    const z = Math.sin(wa) * d, y = DY + Math.cos(wa) * d;
    C(m, 'WindowShell' + (i + 1), 'Accent', 0.012, 0.03, wx + 0.004, y, z, AX);
    C(m, 'WindowShellBase' + (i + 1), 'Brass', 0.013, 0.008, wx + 0.004, y, z + 0.018, AX);
  });
  B(m, 'DrumLatch', 'Steel', 0.05, 0.02, 0.03, 0, 0.0, 0.07);
  B(m, 'LatchTab', 'SteelDark', 0.03, 0.01, 0.02, 0, -0.012, 0.09);
  B(m, 'DrumWear', 'Steel', 0.02, 0.004, 0.03, 0.04, DY - R - 0.002, 0.0);
  C(m, 'DrumFootA', 'Polymer', 0.012, 0.01, -0.04, DY - R - 0.004, 0.03);
  C(m, 'DrumFootB', 'Polymer', 0.012, 0.01, 0.04, DY - R - 0.004, 0.03);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.34);
  X(root, 'LeftGrip', 0, 0.07, -0.62);
  X(root, 'EjectionPort', 0.07, 0.2, -0.4);
  return root;
}

export const KIT = { Mauler };
