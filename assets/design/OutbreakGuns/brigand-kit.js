// Outbreak Models — Brigand (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (brigand-kit.js)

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

/* ---------------- BRIGAND ----------------
   Modern full-auto assault rifle. Origin = pistol-grip centre (raked).
   Bore y=0.17. Upper z +0.0..-0.5, handguard -0.5..-1.18, barrel to -1.3, flash hider to -1.42, stock pad to +0.79.
   Optic axis y=0.33, x=0: tops of RearSightOptic and FrontSightDot sit exactly on it. */
function Brigand(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x8f7a55 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.17, OY = 0.33, OZ = -0.3;
  const root = G(null, 'Brigand');
  const h = G(root, 'Handle');

  // ---- Upper receiver
  B(h, 'Upper', 'SteelDark', 0.1, 0.09, 0.5, 0, BY, -0.25);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'UpperBevel' + n, 'Polymer', 0.008, 0.008, 0.48, s * 0.048, 0.212, -0.25);
    B(h, 'ReceiverSeam' + n, 'Polymer', 0.006, 0.006, 0.44, s * 0.05, 0.125, -0.22);
    B(h, 'WornEdge' + n, 'Steel', 0.004, 0.006, 0.12, s * 0.051, 0.214, -0.08 + s * 0.1);
  }
  B(h, 'TopRailBase', 'Polymer', 0.05, 0.012, 0.5, 0, 0.221, -0.25);
  for (let i = 0; i < 14; i++) B(h, 'TopRailRib' + (i + 1), 'SteelDark', 0.056, 0.01, 0.014, 0, 0.232, -0.02 - i * 0.034);
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.04, 0.12, 0.051, 0.172, -0.25);
  B(h, 'BoltCarrier', 'Steel', 0.004, 0.028, 0.1, 0.0525, 0.172, -0.25);
  C(h, 'PortCoverHinge', 'Polymer', 0.004, 0.13, 0.054, 0.147, -0.25, AX);
  B(h, 'PortCover', 'SteelDark', 0.004, 0.04, 0.13, 0.064, 0.13, -0.25, 0, 0, -0.5);
  B(h, 'BrassDeflector', 'SteelDark', 0.02, 0.04, 0.04, 0.058, 0.19, -0.165);
  C(h, 'ForwardAssistHousing', 'SteelDark', 0.018, 0.06, 0.058, 0.18, -0.095, AX, -0.15);
  C(h, 'ForwardAssistButton', 'Polymer', 0.015, 0.016, 0.062, 0.18, -0.062, AX, -0.15);
  C(h, 'ForwardAssistRidge', 'Steel', 0.016, 0.003, 0.063, 0.18, -0.056, AX, -0.15);

  // ---- Lower receiver + mag well + controls
  B(h, 'Lower', 'SteelDark', 0.09, 0.08, 0.42, 0, 0.085, -0.22);
  B(h, 'MagWell', 'SteelDark', 0.085, 0.1, 0.14, 0, 0.02, -0.34);
  B(h, 'MagWellFlare', 'Steel', 0.089, 0.012, 0.144, 0, -0.026, -0.34);
  for (const [n, z] of [['Front', -0.42], ['Rear', -0.04]]) {
    C(h, 'TakedownPin' + n, 'Steel', 0.008, 0.1, 0, 0.11, z, 0, 0, AX);
    C(h, 'TakedownHead' + n, 'Steel', 0.011, 0.006, 0.052, 0.11, z, 0, 0, AX);
  }
  C(h, 'MagRelease', 'Steel', 0.01, 0.008, 0.047, 0.06, -0.255, 0, 0, AX);
  B(h, 'BoltCatch', 'Steel', 0.006, 0.03, 0.02, -0.048, 0.1, -0.29);
  C(h, 'SelectorPivot', 'Steel', 0.014, 0.008, -0.049, 0.09, -0.1, 0, 0, AX);
  B(h, 'SelectorLever', 'Steel', 0.006, 0.012, 0.045, -0.054, 0.09, -0.12);
  B(h, 'SelectorMarkSafe', 'Bone', 0.003, 0.006, 0.014, -0.0465, 0.09, -0.148);
  B(h, 'SelectorMarkSemi', 'Bone', 0.003, 0.014, 0.006, -0.0465, 0.122, -0.1);
  B(h, 'SelectorMarkAuto', 'ShellRed', 0.003, 0.006, 0.02, -0.0465, 0.09, -0.06);
  B(h, 'LowerWornEdge', 'Steel', 0.004, 0.006, 0.08, 0.0455, 0.046, -0.36);
  // Trigger group
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.014, 0.17, 0, -0.03, -0.165);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.075, 0.016, 0, 0.005, -0.25);
  C(h, 'GuardPin', 'Steel', 0.005, 0.026, 0, 0.03, -0.25, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.014, 0.035, 0, -0.035, -0.07, -0.3);
  B(h, 'Trigger', 'Accent', 0.012, 0.05, 0.014, 0, 0.02, -0.16, 0.25);
  S(h, 'TriggerTip', 'Accent', 0.008, 0, -0.005, -0.166);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.094, 0, 0.07, -0.155, 0, 0, AX);
  // Pistol grip
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.088, 0.27, 0.115);
  B(gg, 'FingerSwell', 'Furniture', 0.08, 0.03, 0.022, 0, -0.04, -0.064);
  B(gg, 'FingerGroove', 'GripPolymer', 0.07, 0.008, 0.01, 0, -0.06, -0.069);
  B(gg, 'TextureL', 'GripPolymer', 0.006, 0.15, 0.07, -0.046, -0.01, 0.008);
  B(gg, 'TextureR', 'GripPolymer', 0.006, 0.15, 0.07, 0.046, -0.01, 0.008);
  B(gg, 'BackStrap', 'GripPolymer', 0.06, 0.15, 0.006, 0, -0.01, 0.059);
  B(gg, 'GripCap', 'Furniture', 0.092, 0.02, 0.12, 0, -0.14, 0);
  C(gg, 'GripScrew', 'SteelDark', 0.007, 0.004, 0, -0.151, 0.01);
  B(gg, 'Beavertail', 'Furniture', 0.088, 0.02, 0.05, 0, 0.14, 0.07, 0.25);

  // ---- Free-float slotted handguard
  B(h, 'BarrelNut', 'SteelDark', 0.08, 0.08, 0.03, 0, BY, -0.515);
  B(h, 'Handguard', 'Polymer', 0.1, 0.1, 0.66, 0, BY, -0.86);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'HGBevelTop' + n, 'SteelDark', 0.008, 0.008, 0.64, s * 0.048, BY + 0.048, -0.86);
    B(h, 'HGBevelBot' + n, 'SteelDark', 0.008, 0.008, 0.64, s * 0.048, BY - 0.048, -0.86);
    for (let i = 0; i < 5; i++) B(h, 'HGSlot' + n + (i + 1), 'Hair', 0.004, 0.03, 0.06, s * 0.051, BY, -0.6 - i * 0.12);
    const rs = G(h, 'SideRail' + n, s * 0.054, BY, -1.06);
    B(rs, 'Base', 'SteelDark', 0.008, 0.03, 0.16);
    for (let i = 0; i < 5; i++) B(rs, 'Rib' + (i + 1), 'Polymer', 0.008, 0.036, 0.012, s * 0.004, 0, -0.064 + i * 0.032);
  }
  B(h, 'HGTopRailBase', 'SteelDark', 0.05, 0.012, 0.6, 0, 0.226, -0.86);
  for (let i = 0; i < 6; i++) B(h, 'HGTopRib' + (i + 1), 'Polymer', 0.056, 0.008, 0.014, 0, 0.235, -0.62 - i * 0.1);
  B(h, 'HGBottomRail', 'SteelDark', 0.04, 0.012, 0.3, 0, BY - 0.056, -0.68);
  [-0.6, -0.7, -0.8].forEach((z, i) => C(h, 'HGScrew' + (i + 1), 'Steel', 0.007, 0.104, 0, BY + 0.025, z, 0, 0, AX));
  B(h, 'HGWornEdge', 'Steel', 0.03, 0.004, 0.08, 0.03, BY - 0.0505, -0.75);
  B(h, 'HGEndCap', 'SteelDark', 0.104, 0.104, 0.012, 0, BY, -1.196);
  // Handstop
  B(h, 'HandstopMount', 'SteelDark', 0.04, 0.012, 0.05, 0, BY - 0.068, -0.64);
  B(h, 'Handstop', 'Furniture', 0.036, 0.05, 0.04, 0, BY - 0.095, -0.64, -0.3);
  B(h, 'HandstopRidge', 'GripPolymer', 0.038, 0.006, 0.03, 0, BY - 0.07, -0.66);

  // ---- Barrel + gas block + 3-prong flash hider
  C(h, 'Barrel', 'SteelDark', 0.022, 0.14, 0, BY, -1.26, AX);
  C(h, 'GasBlock', 'Polymer', 0.03, 0.03, 0, BY, -1.215, AX);
  C(h, 'FlashHiderBase', 'SteelDark', 0.026, 0.04, 0, BY, -1.34, AX);
  C(h, 'FlashHiderCrush', 'Steel', 0.027, 0.006, 0, BY, -1.32, AX);
  for (let i = 0; i < 3; i++) {
    const a = i * 2 * PI / 3;
    B(h, 'Prong' + (i + 1), 'SteelDark', 0.016, 0.012, 0.08, Math.sin(a) * 0.019, BY + Math.cos(a) * 0.019, -1.4, 0, 0, -a);
  }
  C(h, 'FlashHiderBore', 'Polymer', 0.012, 0.004, 0, BY, -1.36, AX);

  // ---- Holographic optic
  B(h, 'OpticBase', 'Polymer', 0.07, 0.025, 0.14, 0, 0.25, OZ);
  B(h, 'OpticClamp', 'SteelDark', 0.012, 0.035, 0.06, 0.04, 0.24, OZ + 0.02);
  C(h, 'OpticClampKnob', 'Steel', 0.012, 0.012, 0.051, 0.24, OZ + 0.02, 0, 0, AX);
  C(h, 'OpticMountScrewA', 'Steel', 0.006, 0.074, 0, 0.245, OZ - 0.045, 0, 0, AX);
  C(h, 'OpticMountScrewB', 'Steel', 0.006, 0.074, 0, 0.245, OZ + 0.045, 0, 0, AX);
  B(h, 'OpticPostL', 'Polymer', 0.012, 0.085, 0.11, -0.034, 0.305, OZ - 0.01);
  B(h, 'OpticPostR', 'Polymer', 0.012, 0.085, 0.11, 0.034, 0.305, OZ - 0.01);
  B(h, 'OpticHood', 'Polymer', 0.08, 0.012, 0.12, 0, 0.353, OZ - 0.01);
  B(h, 'HoodBevel', 'SteelDark', 0.06, 0.004, 0.1, 0, 0.36, OZ - 0.01);
  B(h, 'HoodWornEdge', 'Steel', 0.004, 0.012, 0.05, 0.04, 0.353, OZ - 0.04);
  B(h, 'OpticLensFront', 'Glass', 0.056, 0.07, 0.004, 0, 0.31, OZ - 0.064);
  B(h, 'OpticLensRear', 'Glass', 0.056, 0.07, 0.004, 0, 0.31, OZ + 0.044);
  B(h, 'RearSightOptic', 'Glass', 0.01, 0.01, 0.004, 0, OY - 0.005, OZ + 0.0415);
  S(h, 'FrontSightDot', 'Glow', 0.006, 0, OY - 0.006, OZ - 0.061);
  B(h, 'OpticControlBox', 'Polymer', 0.07, 0.025, 0.04, 0, 0.275, OZ + 0.08);
  [-0.018, 0.0, 0.018].forEach((x, i) => B(h, 'OpticButton' + (i + 1), 'SteelDark', 0.012, 0.006, 0.012, x, 0.29, OZ + 0.085));
  C(h, 'BatteryCap', 'SteelDark', 0.014, 0.014, 0.044, 0.272, OZ + 0.06, 0, 0, AX);
  C(h, 'BatteryCapRidge', 'Steel', 0.015, 0.003, 0.048, 0.272, OZ + 0.06, 0, 0, AX);
  // Folded back-up iron sight behind it
  B(h, 'BUISBase', 'SteelDark', 0.05, 0.02, 0.05, 0, 0.247, -0.08);
  C(h, 'BUISHinge', 'Steel', 0.006, 0.054, 0, 0.255, -0.1, 0, 0, AX);
  B(h, 'BUISLeaf', 'Polymer', 0.04, 0.008, 0.055, 0, 0.261, -0.072);
  B(h, 'BUISApertureRing', 'SteelDark', 0.02, 0.006, 0.02, 0, 0.267, -0.06);
  C(h, 'BUISDetent', 'Steel', 0.004, 0.01, 0.026, 0.25, -0.06, 0, 0, AX);

  // ---- Adjustable stock with cheek riser
  C(h, 'BufferTube', 'SteelDark', 0.03, 0.32, 0, 0.16, 0.16, AX);
  C(h, 'CastleNut', 'Steel', 0.034, 0.02, 0, 0.16, 0.01, AX);
  B(h, 'EndPlate', 'SteelDark', 0.06, 0.07, 0.008, 0, 0.14, -0.002);
  B(h, 'StockBody', 'Furniture', 0.075, 0.08, 0.3, 0, 0.16, 0.5);
  B(h, 'StockToe', 'Furniture', 0.07, 0.13, 0.12, 0, 0.06, 0.6, 0.15);
  B(h, 'StockLeverHousing', 'Furniture', 0.03, 0.03, 0.12, 0, 0.11, 0.42);
  B(h, 'AdjustLever', 'Polymer', 0.02, 0.012, 0.06, 0, 0.09, 0.42);
  B(h, 'CheekRiser', 'Furniture', 0.06, 0.035, 0.2, 0, 0.217, 0.52);
  B(h, 'CheekPad', 'GripPolymer', 0.056, 0.008, 0.18, 0, 0.238, 0.52);
  C(h, 'RiserScrewA', 'SteelDark', 0.006, 0.064, 0, 0.215, 0.46, 0, 0, AX);
  C(h, 'RiserScrewB', 'SteelDark', 0.006, 0.064, 0, 0.215, 0.58, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'StockSeam' + n, 'GripPolymer', 0.004, 0.006, 0.3, s * 0.038, 0.16, 0.5);
    B(h, 'StockWorn' + n, 'Steel', 0.004, 0.006, 0.06, s * 0.038, 0.198, 0.6);
  }
  B(h, 'Tape', 'ClothDark', 0.078, 0.083, 0.03, 0, 0.16, 0.43);
  B(h, 'TapeEnd', 'ClothDark', 0.004, 0.03, 0.02, 0.04, 0.13, 0.445, 0.3);
  B(h, 'ButtPad', 'Polymer', 0.08, 0.2, 0.04, 0, 0.1, 0.67);
  [0.05, 0.1, 0.15].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.082, 0.008, 0.042, 0, y, 0.671));
  C(h, 'PadScrewTop', 'SteelDark', 0.006, 0.004, 0, 0.17, 0.691, AX);
  C(h, 'PadScrewBottom', 'SteelDark', 0.006, 0.004, 0, 0.03, 0.691, AX);
  // Sling swivel + stub
  C(h, 'SlingSwivelStud', 'SteelDark', 0.008, 0.02, -0.042, 0.06, 0.6, 0, 0, AX);
  const sw = G(h, 'SlingSwivel', -0.055, 0.06, 0.6);
  B(sw, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
  B(sw, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
  B(sw, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
  B(h, 'SlingStub', 'ClothDark', 0.006, 0.09, 0.035, -0.058, 0.0, 0.615, 0.25);
  B(h, 'SlingFray', 'ClothDark', 0.004, 0.03, 0.01, -0.058, -0.055, 0.635, 0.6);
  B(h, 'QDSocket', 'SteelDark', 0.012, 0.024, 0.024, -0.056, BY, -0.55);

  // ---- Bolt: T charging handle (top rear)
  const bo = G(root, 'Bolt');
  B(bo, 'ChargingShaft', 'SteelDark', 0.02, 0.012, 0.08, 0, 0.206, -0.04);
  B(bo, 'ChargingT', 'Polymer', 0.09, 0.016, 0.025, 0, 0.206, 0.012);
  B(bo, 'ChargingLatch', 'Steel', 0.02, 0.012, 0.03, -0.052, 0.206, 0.008);
  B(bo, 'LatchRidge', 'SteelDark', 0.022, 0.003, 0.004, -0.052, 0.2135, 0.008);

  // ---- Mag: curved polymer 30-rounder
  const m = G(root, 'Mag', 0, 0, -0.34);
  B(m, 'FeedLipL', 'Polymer', 0.006, 0.012, 0.09, -0.03, 0.09, 0.005);
  B(m, 'FeedLipR', 'Polymer', 0.006, 0.012, 0.09, 0.03, 0.09, 0.005);
  C(m, 'TopRoundCase', 'Brass', 0.01, 0.07, 0, 0.098, 0.015, AX);
  C(m, 'TopRoundTip', 'Accent', 0.007, 0.03, 0, 0.098, -0.035, AX);
  let y = 0.085, z = 0;
  const angs = [0.05, 0.16, 0.27, 0.38], segL = 0.105;
  angs.forEach((a, i) => {
    const dy = -Math.cos(a), dz = -Math.sin(a);
    const sg = G(m, 'MagSeg' + (i + 1), 0, y + dy * segL / 2, z + dz * segL / 2, a);
    B(sg, 'Body', 'Polymer', 0.065, segL + 0.004, 0.12);
    for (const [n, s] of [['L', -1], ['R', 1]]) {
      B(sg, 'RibA' + n, 'GripPolymer', 0.004, segL - 0.02, 0.012, s * 0.034, 0, -0.025);
      B(sg, 'RibB' + n, 'GripPolymer', 0.004, segL - 0.02, 0.012, s * 0.034, 0, 0.025);
    }
    if (i === 1) B(sg, 'WitnessWindow', 'Hair', 0.004, 0.06, 0.012, 0.034, 0, 0.045);
    if (i === angs.length - 1) {
      B(sg, 'BasePlate', 'Polymer', 0.08, 0.02, 0.135, 0, -segL / 2 - 0.01, 0);
      B(sg, 'BaseLip', 'GripPolymer', 0.07, 0.01, 0.016, 0, -segL / 2 - 0.006, -0.07);
      B(sg, 'BaseWorn', 'Steel', 0.05, 0.004, 0.02, 0, -segL / 2 - 0.021, 0.04);
    }
    y += dy * segL; z += dz * segL;
  });

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.44);
  X(root, 'LeftGrip', 0, 0.09, -0.56);
  X(root, 'EjectionPort', 0.06, 0.172, -0.25);
  return root;
}

export const KIT = { Brigand };
