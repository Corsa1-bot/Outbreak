// Outbreak Models — Rattler (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (rattler-kit.js)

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

/* ---------------- RATTLER ----------------
   Compact very-high-rate SMG. Origin = pistol-grip centre (raked).
   Bore y=0.16. Receiver z +0.05..-0.38, shroud -0.38..-0.64, comp to -0.76, wire stock (extended) to +0.64.
   Optic axis y=0.3, x=0: tops of RearSightOptic and FrontSightDot sit on it; lenses sit just outside that segment,
   side posts at x=+-0.032, hood above y=0.33, charging handle on the LEFT side, so nothing crosses the line. */
function Rattler(THREE) {
  const T = tools(THREE, { Accent: 0xd9a21b, Furniture: 0x4f5a34 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.16, OY = 0.3, OZ = -0.17;
  const root = G(null, 'Rattler');
  const h = G(root, 'Handle');

  // ---- Receiver
  B(h, 'Upper', 'SteelDark', 0.1, 0.09, 0.43, 0, 0.185, -0.165);
  B(h, 'Lower', 'SteelDark', 0.09, 0.07, 0.36, 0, 0.105, -0.15);
  B(h, 'RearPlate', 'Polymer', 0.094, 0.15, 0.02, 0, 0.15, 0.055);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'Polymer', 0.008, 0.008, 0.42, s * 0.048, 0.227, -0.165);
    B(h, 'ReceiverSeam' + n, 'Polymer', 0.006, 0.006, 0.4, s * 0.05, 0.14, -0.16);
    B(h, 'WornEdge' + n, 'Steel', 0.004, 0.006, 0.07, s * 0.051, 0.229, -0.32 + s * 0.2);
    [-0.32, -0.02].forEach((z, i) => {
      C(h, 'Pin' + n + (i + 1), 'Steel', 0.008, 0.006, s * 0.05, 0.11, z, 0, 0, AX);
      C(h, 'UpperScrew' + n + (i + 1), 'Steel', 0.006, 0.006, s * 0.05, 0.205, z + 0.04, 0, 0, AX);
    });
  }
  B(h, 'LowerWorn', 'Steel', 0.004, 0.006, 0.06, 0.0455, 0.072, -0.08);
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.04, 0.09, 0.0505, 0.18, -0.22);
  B(h, 'BoltFace', 'Steel', 0.004, 0.025, 0.04, 0.051, 0.18, -0.2);
  B(h, 'CaseDeflector', 'SteelDark', 0.016, 0.035, 0.025, 0.055, 0.19, -0.16);
  B(h, 'ChargingSlot', 'Polymer', 0.004, 0.014, 0.17, -0.0505, 0.19, -0.22);
  B(h, 'BoltCatch', 'Steel', 0.006, 0.02, 0.025, -0.048, 0.115, -0.255);
  // Selector (left) with hazard detail
  C(h, 'SelectorPivot', 'Steel', 0.013, 0.008, -0.047, 0.11, -0.06, 0, 0, AX);
  B(h, 'SelectorLever', 'Accent', 0.006, 0.012, 0.04, -0.052, 0.11, -0.078);
  B(h, 'SelectorMarkSafe', 'Bone', 0.003, 0.006, 0.012, -0.0465, 0.11, -0.1);
  B(h, 'SelectorMarkAuto', 'ShellRed', 0.003, 0.012, 0.006, -0.0465, 0.138, -0.06);
  // Top rail
  B(h, 'RailBase', 'Polymer', 0.046, 0.012, 0.36, 0, 0.236, -0.16);
  for (let i = 0; i < 10; i++) B(h, 'RailRib' + (i + 1), 'SteelDark', 0.052, 0.008, 0.014, 0, 0.246, 0.0 - i * 0.035);

  B(h, 'RailCapFront', 'SteelDark', 0.052, 0.014, 0.01, 0, 0.244, -0.345);
  B(h, 'RailCapRear', 'SteelDark', 0.052, 0.014, 0.01, 0, 0.244, 0.025);
  C(h, 'RailScrewFront', 'Steel', 0.005, 0.004, 0, 0.244, -0.33);
  C(h, 'RailScrewRear', 'Steel', 0.005, 0.004, 0, 0.244, 0.01);
  // ---- Mini red-dot (open reflex)
  B(h, 'OpticBase', 'Polymer', 0.06, 0.02, 0.09, 0, 0.26, OZ);
  C(h, 'OpticScrewA', 'Steel', 0.006, 0.064, 0, 0.258, OZ - 0.03, 0, 0, AX);
  C(h, 'OpticScrewB', 'Steel', 0.006, 0.064, 0, 0.258, OZ + 0.03, 0, 0, AX);
  B(h, 'OpticClamp', 'SteelDark', 0.01, 0.03, 0.05, 0.034, 0.25, OZ);
  B(h, 'EmitterHousing', 'Polymer', 0.03, 0.016, 0.02, 0, 0.278, OZ + 0.04);
  B(h, 'OpticPostL', 'Polymer', 0.01, 0.07, 0.07, -0.032, 0.3, OZ);
  B(h, 'OpticPostR', 'Polymer', 0.01, 0.07, 0.07, 0.032, 0.3, OZ);
  B(h, 'OpticHood', 'Polymer', 0.074, 0.01, 0.075, 0, 0.337, OZ);
  B(h, 'HoodBevel', 'SteelDark', 0.05, 0.003, 0.06, 0, 0.3435, OZ);
  B(h, 'HoodWorn', 'Steel', 0.004, 0.01, 0.03, 0.037, 0.337, OZ - 0.02);
  B(h, 'OpticLensFront', 'Glass', 0.054, 0.06, 0.003, 0, 0.302, OZ - 0.036);
  B(h, 'OpticLensRear', 'Glass', 0.054, 0.06, 0.003, 0, 0.302, OZ + 0.036);
  B(h, 'RearSightOptic', 'Glass', 0.01, 0.01, 0.004, 0, OY - 0.005, OZ + 0.03);
  S(h, 'FrontSightDot', 'Glow', 0.006, 0, OY - 0.006, OZ - 0.03);
  C(h, 'OpticBrightness', 'SteelDark', 0.01, 0.01, 0.042, 0.3, OZ + 0.01, 0, 0, AX);
  C(h, 'OpticBattery', 'SteelDark', 0.01, 0.01, -0.042, 0.3, OZ + 0.01, 0, 0, AX);

  // ---- Barrel, slotted shroud, compensator
  C(h, 'Barrel', 'SteelDark', 0.02, 0.38, 0, BY, -0.57, AX);
  B(h, 'Shroud', 'SteelDark', 0.08, 0.08, 0.26, 0, BY, -0.51);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    for (let i = 0; i < 4; i++) B(h, 'ShroudSlot' + n + (i + 1), 'Polymer', 0.004, 0.028, 0.04, s * 0.0405, BY + 0.005, -0.42 - i * 0.055);
    B(h, 'ShroudBevel' + n, 'Polymer', 0.006, 0.006, 0.26, s * 0.04, BY + 0.04, -0.51);
  }
  for (let i = 0; i < 4; i++) B(h, 'ShroudTopSlot' + (i + 1), 'Polymer', 0.03, 0.004, 0.03, 0, BY + 0.0405, -0.42 - i * 0.055);
  B(h, 'ShroudEndCap', 'Polymer', 0.084, 0.084, 0.012, 0, BY, -0.646);
  B(h, 'ShroudWorn', 'Steel', 0.004, 0.006, 0.05, 0.041, BY - 0.038, -0.6);
  [-0.41, -0.62].forEach((z, i) => C(h, 'ShroudPin' + (i + 1), 'Steel', 0.006, 0.086, 0, BY - 0.025, z, 0, 0, AX));
  B(h, 'ShroudSeamTop', 'Polymer', 0.084, 0.004, 0.006, 0, BY + 0.041, -0.5);
  C(h, 'CompCollar', 'Steel', 0.024, 0.015, 0, BY, -0.66, AX);
  B(h, 'Compensator', 'Steel', 0.05, 0.05, 0.09, 0, BY, -0.71);
  [-0.685, -0.71, -0.735].forEach((z, i) => B(h, 'CompTopPort' + (i + 1), 'Polymer', 0.03, 0.004, 0.012, 0, BY + 0.0255, z));
  for (const [n, s] of [['L', -1], ['R', 1]]) B(h, 'CompSidePort' + n, 'Polymer', 0.004, 0.02, 0.05, s * 0.0255, BY, -0.71);
  C(h, 'CompBore', 'Polymer', 0.012, 0.004, 0, BY, -0.7555, AX);
  B(h, 'CompBevel', 'SteelDark', 0.05, 0.004, 0.09, 0, BY - 0.0255, -0.71);

  // ---- Angled foregrip / handstop
  B(h, 'ForegripRail', 'Polymer', 0.04, 0.012, 0.14, 0, BY - 0.046, -0.55);
  const fg = G(h, 'Foregrip', 0, 0.06, -0.56, 0.5);
  B(fg, 'Body', 'Furniture', 0.05, 0.11, 0.06);
  B(fg, 'Lip', 'Furniture', 0.054, 0.02, 0.07, 0, -0.06, -0.008);
  B(fg, 'GripInsertL', 'GripPolymer', 0.004, 0.07, 0.04, -0.026, 0, 0);
  B(fg, 'GripInsertR', 'GripPolymer', 0.004, 0.07, 0.04, 0.026, 0, 0);
  B(fg, 'Ridge', 'GripPolymer', 0.046, 0.008, 0.008, 0, 0.02, 0.031);
  C(fg, 'MountScrew', 'Steel', 0.005, 0.058, 0, 0.045, 0, 0, 0, AX);

  // ---- Trigger group + grip
  B(h, 'MagWell', 'SteelDark', 0.075, 0.03, 0.08, 0, 0.055, -0.2);
  B(h, 'MagWellLip', 'Steel', 0.079, 0.006, 0.084, 0, 0.04, -0.2);
  B(h, 'MagRelease', 'Steel', 0.012, 0.016, 0.012, 0.042, 0.08, -0.145);
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.014, 0.09, 0, -0.02, -0.095);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.07, 0.014, 0, 0.012, -0.142);
  C(h, 'GuardCorner', 'SteelDark', 0.01, 0.022, 0, -0.018, -0.138, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.014, 0.03, 0, -0.025, -0.04, -0.3);
  B(h, 'Trigger', 'Steel', 0.012, 0.048, 0.014, 0, 0.022, -0.085, 0.25);
  S(h, 'TriggerTip', 'Steel', 0.008, 0, -0.002, -0.091);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.094, 0, 0.08, -0.08, 0, 0, AX);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.088, 0.27, 0.115);
  B(gg, 'InsertL', 'GripPolymer', 0.006, 0.16, 0.075, -0.046, -0.01, 0.008);
  B(gg, 'InsertR', 'GripPolymer', 0.006, 0.16, 0.075, 0.046, -0.01, 0.008);
  [0.03, -0.035].forEach((y, i) => B(gg, 'FingerGroove' + (i + 1), 'GripPolymer', 0.078, 0.01, 0.008, 0, y, -0.059));
  B(gg, 'GripCap', 'SteelDark', 0.092, 0.016, 0.12, 0, -0.143, 0);
  C(gg, 'GripScrew', 'Steel', 0.006, 0.004, 0, -0.152, 0.01);
  B(gg, 'Beavertail', 'Furniture', 0.088, 0.022, 0.05, 0, 0.14, 0.07, 0.25);
  B(gg, 'GripWorn', 'Steel', 0.004, 0.03, 0.02, 0.045, -0.12, 0.05);

  // ---- Folding wire stock (extended)
  B(h, 'StockHinge', 'SteelDark', 0.08, 0.05, 0.03, 0, 0.17, 0.08);
  C(h, 'StockHingePin', 'Steel', 0.008, 0.086, 0, 0.17, 0.08, 0, 0, AX);
  B(h, 'StockLatch', 'Steel', 0.02, 0.02, 0.02, 0, 0.2, 0.09);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    C(h, 'WireTop' + n, 'Steel', 0.009, 0.52, s * 0.032, 0.18, 0.35, AX);
    const a = [0.15, 0.09], b = [0.04, 0.61], dy = b[0] - a[0], dz = b[1] - a[1], len = Math.hypot(dy, dz);
    C(h, 'WireBottom' + n, 'Steel', 0.009, len, s * 0.032, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, AX + Math.atan2(-dy, dz));
    B(h, 'WireCheekPad' + n, 'GripPolymer', 0.012, 0.022, 0.1, s * 0.032, 0.18, 0.4);
  }
  C(h, 'WireCross', 'Steel', 0.008, 0.07, 0, 0.12, 0.38, 0, 0, AX);
  B(h, 'ButtPlate', 'SteelDark', 0.08, 0.18, 0.02, 0, 0.11, 0.62);
  B(h, 'ButtPad', 'Polymer', 0.084, 0.19, 0.03, 0, 0.11, 0.645);
  [0.05, 0.11, 0.17].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.086, 0.008, 0.032, 0, y, 0.646));
  C(h, 'PadScrewTop', 'Steel', 0.006, 0.004, 0, 0.18, 0.661, AX);
  C(h, 'PadScrewBottom', 'Steel', 0.006, 0.004, 0, 0.04, 0.661, AX);
  // Sling loop (rear left) + stub
  C(h, 'SlingLoopStud', 'SteelDark', 0.008, 0.016, -0.054, 0.15, 0.04, 0, 0, AX);
  const sl = G(h, 'SlingLoop', -0.066, 0.15, 0.04);
  B(sl, 'Top', 'Steel', 0.005, 0.005, 0.03, 0, 0.014, 0);
  B(sl, 'Bottom', 'Steel', 0.005, 0.005, 0.03, 0, -0.014, 0);
  B(sl, 'Back', 'Steel', 0.005, 0.03, 0.005, 0, 0, 0.014);
  B(h, 'SlingStub', 'ClothDark', 0.006, 0.07, 0.025, -0.07, 0.1, 0.06, 0.3);

  // ---- Bolt: side charging handle (left, hazard tip)
  const bo = G(root, 'Bolt');
  B(bo, 'HandleStem', 'Steel', 0.03, 0.012, 0.018, -0.063, 0.19, -0.27);
  B(bo, 'HandleTip', 'Accent', 0.018, 0.03, 0.03, -0.085, 0.19, -0.27);
  B(bo, 'TipRidge', 'SteelDark', 0.02, 0.004, 0.032, -0.085, 0.2, -0.27);

  // ---- Mag: straight 40-rounder
  const m = G(root, 'Mag', 0, 0, -0.2);
  B(m, 'MagBody', 'SteelDark', 0.055, 0.4, 0.075, 0, -0.14, 0);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(m, 'Rib' + n, 'Steel', 0.004, 0.32, 0.012, s * 0.029, -0.15, 0.015);
    B(m, 'WitnessHoles' + n, 'Polymer', 0.004, 0.2, 0.008, s * 0.029, -0.14, -0.022);
  }
  [-0.02, -0.12, -0.22].forEach((y, i) => B(m, 'Band' + (i + 1), 'Polymer', 0.057, 0.008, 0.077, 0, y, 0));
  B(m, 'FeedLipL', 'Steel', 0.005, 0.01, 0.06, -0.022, 0.065, 0.005);
  B(m, 'FeedLipR', 'Steel', 0.005, 0.01, 0.06, 0.022, 0.065, 0.005);
  C(m, 'TopRound', 'Brass', 0.008, 0.045, 0, 0.068, 0.005, AX);
  B(m, 'BasePlate', 'Furniture', 0.068, 0.025, 0.09, 0, -0.35, 0);
  B(m, 'BaseLip', 'GripPolymer', 0.06, 0.01, 0.014, 0, -0.343, -0.046);
  B(m, 'BaseWorn', 'Steel', 0.03, 0.004, 0.02, 0.01, -0.3635, 0.02);
  C(m, 'BaseScrew', 'SteelDark', 0.006, 0.004, 0, -0.364, -0.01);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -0.756);
  X(root, 'LeftGrip', 0, 0.06, -0.56);
  X(root, 'EjectionPort', 0.055, 0.18, -0.22);
  return root;
}

export const KIT = { Rattler };
