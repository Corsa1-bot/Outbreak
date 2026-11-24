// Outbreak Models — Hammer (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (hammer-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
  Glow: [0x8c1e1e, 0.4, 0],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
      if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }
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

/* ---------------- HAMMER ----------------
   Heavy general-purpose machine gun. Origin = pistol-grip centre (raked).
   Bore y=0.2. Receiver z +0.05..-0.55, shroud -0.57..-1.37, barrel to -1.75, brake to -1.95, butt pad to +0.87.
   Optic axis y=0.39, x=0: tops of RearSightOptic and FrontSightDot sit exactly on it. */
function Hammer(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x3d4045 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.2, OY = 0.39, OZ = -0.33;
  const root = G(null, 'Hammer');
  const h = G(root, 'Handle');

  // ---- Receiver (painted SteelDark, lighter Steel chips)
  B(h, 'Receiver', 'SteelDark', 0.14, 0.16, 0.6, 0, 0.19, -0.25);
  B(h, 'RearTrunnion', 'Steel', 0.13, 0.14, 0.02, 0, 0.19, 0.055);
  B(h, 'FrontTrunnion', 'Steel', 0.146, 0.15, 0.03, 0, 0.19, -0.555);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'Polymer', 0.008, 0.008, 0.58, s * 0.068, 0.268, -0.25);
    B(h, 'BottomBevel' + n, 'Polymer', 0.008, 0.008, 0.58, s * 0.068, 0.112, -0.25);
    B(h, 'SideSeam' + n, 'Polymer', 0.006, 0.006, 0.56, s * 0.071, 0.2, -0.25);
    [-0.52, -0.4, -0.28, -0.16, -0.04, 0.02].forEach((z, i) => C(h, 'Rivet' + n + (i + 1), i === 2 ? 'Accent' : 'Steel', 0.007, 0.006, s * 0.072, 0.235, z, 0, 0, AX));
    [-0.48, -0.08].forEach((z, i) => C(h, 'LowRivet' + n + (i + 1), 'Steel', 0.007, 0.006, s * 0.072, 0.135, z, 0, 0, AX));
  }
  B(h, 'ChipA', 'Steel', 0.004, 0.02, 0.05, 0.0705, 0.26, -0.5);
  B(h, 'ChipB', 'Steel', 0.004, 0.015, 0.035, -0.0705, 0.12, -0.1);
  B(h, 'ChipC', 'Steel', 0.03, 0.004, 0.02, 0.05, 0.27, 0.03);
  B(h, 'ChipD', 'Steel', 0.004, 0.025, 0.03, 0.0705, 0.12, -0.32);
  // Feed cover (hinged at the front) + latch + feed tray (left)
  B(h, 'FeedCover', 'SteelDark', 0.13, 0.04, 0.3, 0, 0.29, -0.35);
  B(h, 'FeedCoverSeam', 'Polymer', 0.134, 0.006, 0.304, 0, 0.272, -0.35);
  C(h, 'CoverHinge', 'Steel', 0.016, 0.14, 0, 0.29, -0.505, 0, 0, AX);
  B(h, 'CoverRibL', 'Steel', 0.01, 0.01, 0.26, -0.05, 0.312, -0.35);
  B(h, 'CoverRibR', 'Steel', 0.01, 0.01, 0.26, 0.05, 0.312, -0.35);
  [[-0.05, -0.22], [0.05, -0.22], [-0.05, -0.48], [0.05, -0.48]].forEach(([x, z], i) => C(h, 'CoverRivet' + (i + 1), i < 2 ? 'Accent' : 'Steel', 0.007, 0.006, x, 0.311, z));
  B(h, 'CoverLatch', 'Steel', 0.06, 0.03, 0.03, 0, 0.29, -0.19);
  B(h, 'CoverLatchTab', 'SteelDark', 0.04, 0.012, 0.02, 0, 0.3, -0.172);
  B(h, 'FeedTray', 'SteelDark', 0.03, 0.04, 0.12, -0.085, 0.15, -0.38);
  B(h, 'FeedTrayLip', 'Steel', 0.034, 0.006, 0.124, -0.085, 0.172, -0.38);
  // Picatinny rail on the cover
  B(h, 'RailBase', 'SteelDark', 0.05, 0.012, 0.28, 0, 0.316, -0.35);
  for (let i = 0; i < 9; i++) B(h, 'RailRib' + (i + 1), 'Steel', 0.056, 0.01, 0.014, 0, 0.327, -0.23 - i * 0.03);
  // Compact red-dot optic
  B(h, 'OpticMount', 'SteelDark', 0.05, 0.02, 0.09, 0, 0.342, OZ);
  B(h, 'OpticClampR', 'Steel', 0.012, 0.03, 0.06, 0.031, 0.335, OZ);
  C(h, 'OpticMountScrewA', 'Steel', 0.006, 0.07, 0, 0.338, OZ - 0.025, 0, 0, AX);
  C(h, 'OpticMountScrewB', 'Steel', 0.006, 0.07, 0, 0.338, OZ + 0.025, 0, 0, AX);
  B(h, 'OpticRiser', 'SteelDark', 0.04, 0.02, 0.07, 0, 0.36, OZ);
  // the red-dot body, rear ring and hood are hollow tubes of staves (a solid cylinder on the sight axis filled the
  // ADS view; offline sight check)
  const tube = (n, slot, r, len, z, k = 10, t = 0.006) => {
    for (let i = 0; i < k; i++) {
      const a = i * 2 * PI / k;
      B(h, n + (i + 1), slot, 2 * r * Math.sin(PI / k) + 0.002, t, len, Math.sin(a) * (r - t / 2), OY + Math.cos(a) * (r - t / 2), z, 0, 0, -a);
    }
  };
  tube('OpticBody', 'Polymer', 0.035, 0.11, OZ);
  tube('OpticRearRing', 'SteelDark', 0.037, 0.012, OZ + 0.058);
  tube('OpticHood', 'SteelDark', 0.039, 0.03, OZ - 0.068);
  C(h, 'OpticLensFront', 'Glass', 0.03, 0.004, 0, OY, OZ - 0.081, AX);
  C(h, 'OpticLensRear', 'Glass', 0.03, 0.004, 0, OY, OZ + 0.064, AX);
  B(h, 'RearSightOptic', 'Glass', 0.01, 0.01, 0.004, 0, OY - 0.005, OZ + 0.062);
  S(h, 'FrontSightDot', 'Glow', 0.006, 0, OY - 0.006, OZ - 0.078);
  C(h, 'OpticKnob', 'SteelDark', 0.012, 0.014, 0.04, OY, OZ, 0, 0, AX);
  C(h, 'OpticKnobRidge', 'Steel', 0.0125, 0.003, 0.043, OY, OZ, 0, 0, AX);
  C(h, 'OpticBatteryCap', 'SteelDark', 0.012, 0.01, 0, OY + 0.037, OZ + 0.01);
  // Right side: charging slot + ejection port + deflector
  B(h, 'ChargingSlot', 'Polymer', 0.004, 0.014, 0.22, 0.0705, 0.235, -0.26);
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.05, 0.1, 0.0705, 0.165, -0.45);
  B(h, 'PortCover', 'Steel', 0.004, 0.012, 0.1, 0.075, 0.135, -0.45, 0, 0, -0.6);
  B(h, 'CaseDeflector', 'Steel', 0.02, 0.05, 0.03, 0.08, 0.17, -0.385);

  // ---- Barrel, fins, ventilated shroud, gas block, brake
  C(h, 'Barrel', 'SteelDark', 0.03, 1.2, 0, BY, -1.15, AX);
  for (let i = 0; i < 10; i++) C(h, 'BarrelFin' + (i + 1), 'SteelDark', 0.043, 0.01, 0, BY, -0.62 - i * 0.075, AX);
  for (let i = 0; i < 5; i++) C(h, 'ShroudRing' + (i + 1), 'Steel', 0.062, 0.03, 0, BY, -0.585 - i * 0.19, AX);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3 + PI / 6;
    B(h, 'ShroudBar' + (i + 1), 'SteelDark', 0.016, 0.01, 0.78, Math.sin(a) * 0.06, BY + Math.cos(a) * 0.06, -0.97, 0, 0, -a); }
  B(h, 'GasBlock', 'SteelDark', 0.07, 0.09, 0.06, 0, 0.19, -1.42);
  C(h, 'GasBlockPinA', 'Steel', 0.006, 0.074, 0, 0.215, -1.42, 0, 0, AX);
  C(h, 'GasBlockPinB', 'Steel', 0.006, 0.074, 0, 0.165, -1.42, 0, 0, AX);
  B(h, 'Brake', 'Steel', 0.09, 0.08, 0.2, 0, BY, -1.85);
  B(h, 'BrakeCollar', 'SteelDark', 0.07, 0.07, 0.02, 0, BY, -1.745);
  for (const [n, s] of [['L', -1], ['R', 1]]) [-1.79, -1.84, -1.89].forEach((z, i) => B(h, 'BrakePort' + n + (i + 1), 'Polymer', 0.004, 0.055, 0.03, s * 0.0455, BY, z));
  B(h, 'BrakeTopSlotA', 'Polymer', 0.05, 0.004, 0.02, 0, BY + 0.0405, -1.8);
  B(h, 'BrakeTopSlotB', 'Polymer', 0.05, 0.004, 0.02, 0, BY + 0.0405, -1.86);
  C(h, 'BrakeBore', 'Polymer', 0.02, 0.004, 0, BY, -1.9505, AX);
  B(h, 'BrakeBevelL', 'SteelDark', 0.006, 0.006, 0.2, -0.045, BY + 0.04, -1.85);
  B(h, 'BrakeBevelR', 'SteelDark', 0.006, 0.006, 0.2, 0.045, BY + 0.04, -1.85);

  // ---- Carry handle (folded to the left, clear of the sight line)
  C(h, 'CarryClamp', 'Steel', 0.068, 0.04, 0, BY, -0.66, AX);
  C(h, 'CarryClampBolt', 'SteelDark', 0.008, 0.03, 0.0, BY + 0.068, -0.66);
  B(h, 'CarryArmF', 'SteelDark', 0.06, 0.02, 0.02, -0.095, 0.22, -0.6);
  B(h, 'CarryArmR', 'SteelDark', 0.06, 0.02, 0.02, -0.095, 0.22, -0.72);
  B(h, 'CarryBar', 'GripPolymer', 0.03, 0.035, 0.2, -0.128, 0.22, -0.66);
  C(h, 'CarryPivot', 'Steel', 0.008, 0.16, -0.07, 0.22, -0.66, AX);

  // ---- Folded bipod along the shroud underside
  B(h, 'BipodClamp', 'SteelDark', 0.08, 0.04, 0.05, 0, 0.145, -1.42);
  C(h, 'BipodHingePin', 'Steel', 0.006, 0.09, 0, 0.13, -1.42, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'BipodLeg' + n, 'Steel', 0.018, 0.018, 0.45, s * 0.03, 0.118, -1.19);
    B(h, 'BipodCollar' + n, 'SteelDark', 0.024, 0.024, 0.03, s * 0.03, 0.118, -1.25);
    B(h, 'BipodFoot' + n, 'Polymer', 0.026, 0.026, 0.035, s * 0.03, 0.118, -0.95);
  }
  B(h, 'BipodLatch', 'Steel', 0.08, 0.008, 0.02, 0, 0.11, -1.0);

  // ---- Handguard + vertical foregrip
  B(h, 'Handguard', 'Furniture', 0.1, 0.05, 0.4, 0, 0.12, -0.77);
  B(h, 'HandguardBevelL', 'GripPolymer', 0.006, 0.01, 0.38, -0.051, 0.14, -0.77);
  B(h, 'HandguardBevelR', 'GripPolymer', 0.006, 0.01, 0.38, 0.051, 0.14, -0.77);
  for (const [n, s] of [['L', -1], ['R', 1]]) for (let i = 0; i < 4; i++) B(h, 'HGVent' + n + (i + 1), 'Polymer', 0.004, 0.02, 0.05, s * 0.051, 0.115, -0.63 - i * 0.08);
  B(h, 'ForegripMount', 'SteelDark', 0.05, 0.02, 0.08, 0, 0.087, -0.9);
  C(h, 'ForegripScrew', 'Steel', 0.006, 0.056, 0, 0.087, -0.9, 0, 0, AX);
  const fg = G(h, 'Foregrip', 0, -0.01, -0.9);
  B(fg, 'Body', 'Furniture', 0.07, 0.18, 0.08);
  B(fg, 'InsertL', 'GripPolymer', 0.006, 0.12, 0.05, -0.036, -0.01, 0);
  B(fg, 'InsertR', 'GripPolymer', 0.006, 0.12, 0.05, 0.036, -0.01, 0);
  [0.03, -0.03].forEach((y, i) => B(fg, 'Groove' + (i + 1), 'Polymer', 0.06, 0.01, 0.006, 0, y, -0.041));
  C(fg, 'Cap', 'SteelDark', 0.04, 0.02, 0, -0.098, 0);

  // ---- Lower, trigger group, grip
  B(h, 'LowerHousing', 'SteelDark', 0.11, 0.05, 0.32, 0, 0.085, -0.15);
  B(h, 'GuardBottom', 'Steel', 0.026, 0.016, 0.14, 0, -0.02, -0.12);
  B(h, 'GuardFront', 'Steel', 0.026, 0.08, 0.016, 0, 0.02, -0.19);
  C(h, 'GuardCorner', 'Steel', 0.014, 0.026, 0, -0.014, -0.183, 0, 0, AX);
  B(h, 'GuardUndercut', 'Steel', 0.026, 0.016, 0.04, 0, -0.022, -0.05, -0.25);
  B(h, 'Trigger', 'Accent', 0.014, 0.055, 0.016, 0, 0.025, -0.1, 0.2);
  S(h, 'TriggerTip', 'Accent', 0.009, 0, -0.002, -0.106);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.114, 0, 0.08, -0.1, 0, 0, AX);
  B(h, 'SafetyLever', 'Steel', 0.006, 0.012, 0.04, -0.058, 0.085, -0.04, 0.3);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.09, 0.28, 0.12);
  B(gg, 'InsertL', 'GripPolymer', 0.006, 0.16, 0.08, -0.047, -0.01, 0.008);
  B(gg, 'InsertR', 'GripPolymer', 0.006, 0.16, 0.08, 0.047, -0.01, 0.008);
  [0.03, -0.04].forEach((y, i) => B(gg, 'FingerGroove' + (i + 1), 'Polymer', 0.08, 0.01, 0.008, 0, y, -0.061));
  B(gg, 'GripCap', 'SteelDark', 0.094, 0.016, 0.124, 0, -0.148, 0);
  C(gg, 'GripScrew', 'Steel', 0.007, 0.1, 0, 0.02, 0.01, 0, 0, AX);
  B(gg, 'Beavertail', 'SteelDark', 0.09, 0.025, 0.07, 0, 0.145, 0.07, 0.15);

  // ---- Stock
  B(h, 'StockAdapter', 'SteelDark', 0.11, 0.12, 0.03, 0, 0.19, 0.075);
  B(h, 'StockBody', 'Furniture', 0.1, 0.15, 0.6, 0, 0.19, 0.39);
  B(h, 'StockBelly', 'Furniture', 0.08, 0.06, 0.32, 0, 0.08, 0.5, 0.35);
  B(h, 'StockButt', 'Furniture', 0.105, 0.28, 0.16, 0, 0.12, 0.76);
  B(h, 'CheekPad', 'GripPolymer', 0.07, 0.02, 0.22, 0, 0.275, 0.42);
  B(h, 'StockInsertL', 'GripPolymer', 0.006, 0.08, 0.3, -0.051, 0.18, 0.4);
  B(h, 'StockInsertR', 'GripPolymer', 0.006, 0.08, 0.3, 0.051, 0.18, 0.4);
  B(h, 'ShoulderRest', 'Steel', 0.09, 0.02, 0.04, 0, 0.27, 0.83);
  C(h, 'ShoulderRestHinge', 'SteelDark', 0.008, 0.094, 0, 0.26, 0.81, 0, 0, AX);
  [[0.22, 0.14], [0.22, 0.62], [0.05, 0.72], [0.2, 0.74]].forEach(([y, z], i) => C(h, 'StockScrew' + (i + 1), 'Steel', 0.007, 0.11, 0, y, z, 0, 0, AX));
  B(h, 'StockChipA', 'Steel', 0.004, 0.02, 0.04, 0.0525, 0.0, 0.8);
  B(h, 'StockChipB', 'GripPolymer', 0.03, 0.004, 0.03, -0.03, 0.2655, 0.25);
  B(h, 'ButtPad', 'Polymer', 0.11, 0.29, 0.03, 0, 0.12, 0.855);
  [0.04, 0.12, 0.2].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.112, 0.01, 0.032, 0, y, 0.856));
  C(h, 'PadScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.24, 0.871, AX);
  C(h, 'PadScrewBottom', 'SteelDark', 0.007, 0.004, 0, 0.0, 0.871, AX);

  // ---- Sling swivels + sling stubs
  const swivel = (n, y, z) => {
    C(h, n + 'Stud', 'SteelDark', 0.008, 0.02, 0, y, z);
    const g = G(h, n + 'Loop', 0, y - 0.03, z);
    B(g, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
    B(g, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
    B(g, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
    B(h, n + 'SlingStub', 'ClothDark', 0.006, 0.09, 0.035, -0.012, y - 0.09, z + 0.02, 0.25);
    B(h, n + 'SlingFray', 'ClothDark', 0.004, 0.03, 0.01, -0.012, y - 0.145, z + 0.04, 0.6);
  };
  swivel('FrontSwivel', 0.094, -0.6);
  swivel('RearSwivel', -0.025, 0.76);

  // ---- Bolt: side charging handle (right)
  const bo = G(root, 'Bolt');
  B(bo, 'HandleStem', 'Steel', 0.03, 0.014, 0.025, 0.083, 0.235, -0.36);
  B(bo, 'HandlePaddle', 'SteelDark', 0.015, 0.045, 0.04, 0.1, 0.235, -0.36);
  B(bo, 'PaddleRidgeA', 'Steel', 0.017, 0.004, 0.042, 0.1, 0.25, -0.36);
  B(bo, 'PaddleRidgeB', 'Steel', 0.017, 0.004, 0.042, 0.1, 0.22, -0.36);

  // ---- Mag: 100-round box + short brass belt into the feed tray (left)
  const m = G(root, 'Mag', 0, 0, -0.38);
  B(m, 'AmmoBox', 'Sleeve', 0.13, 0.2, 0.22, -0.02, -0.07, 0);
  for (const [n, s] of [['L', -1], ['R', 1]]) [-0.06, 0, 0.06].forEach((z, i) => B(m, 'Rib' + n + (i + 1), 'Sleeve', 0.006, 0.16, 0.014, -0.02 + s * 0.067, -0.08, z));
  B(m, 'LidEdge', 'SteelDark', 0.134, 0.012, 0.224, -0.02, 0.03, 0);
  B(m, 'Latch', 'Steel', 0.03, 0.04, 0.012, -0.02, 0.0, -0.115);
  C(m, 'LatchPin', 'SteelDark', 0.004, 0.036, -0.02, 0.018, -0.12, 0, 0, AX);
  B(m, 'BoxChip', 'Steel', 0.006, 0.02, 0.03, 0.048, -0.15, 0.09);
  B(m, 'StrapLoopF', 'Steel', 0.02, 0.012, 0.02, 0.048, 0.02, -0.07);
  B(m, 'StrapLoopR', 'Steel', 0.02, 0.012, 0.02, 0.048, 0.02, 0.07);
  B(m, 'CarryStrap', 'ClothDark', 0.008, 0.03, 0.16, 0.055, 0.04, 0);
  B(m, 'StrapStubEnd', 'ClothDark', 0.008, 0.04, 0.03, 0.058, 0.0, 0.085, 0.4);
  for (let i = 0; i < 6; i++) {
    const x = -0.06 - 0.006 * i, y = 0.04 + 0.022 * i;
    C(m, 'RoundCase' + (i + 1), 'Brass', 0.011, 0.06, x, y, 0.01, AX);
    C(m, 'RoundTip' + (i + 1), 'Accent', 0.008, 0.025, x, y, -0.032, AX);
    if (i < 5) B(m, 'Link' + (i + 1), 'Steel', 0.01, 0.006, 0.07, x - 0.003, y + 0.011, 0.01, 0, 0, 0.25);
  }

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.951);
  X(root, 'LeftGrip', 0, -0.01, -0.9);
  X(root, 'EjectionPort', 0.08, 0.165, -0.45);
  return root;
}

export const KIT = { Hammer };
