// Outbreak Models — Patriot wall-buy (3-round-burst service rifle). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (patriot-kit.js)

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

/* ---------------- PATRIOT ----------------
   3-round-burst service rifle. Origin = pistol-grip centre (raked).
   Bore y=0.17. Upper z -0.52..-0.02, barrel to -1.44, birdcage to -1.55, butt plate to +0.755.
   Sight line y=0.33 (top of rear peep ring = top of front post). */
function Patriot(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x8f7a55, Steel: 0x5d6064, SteelDark: 0x2e3134 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.17, SL = 0.33;
  const root = G(null, 'Patriot');
  const h = G(root, 'Handle');

  // ---- Barrel, birdcage, front sight tower
  C(h, 'Barrel', 'SteelDark', 0.025, 0.92, 0, BY, -0.98, AX);
  C(h, 'BarrelNut', 'SteelDark', 0.04, 0.04, 0, BY, -0.54, AX);
  C(h, 'GasTube', 'SteelDark', 0.008, 0.6, 0, 0.212, -0.82, AX);
  C(h, 'Birdcage', 'Steel', 0.03, 0.11, 0, BY, -1.495, AX);
  C(h, 'BirdcageRing', 'SteelDark', 0.032, 0.012, 0, BY, -1.545, AX);
  C(h, 'BirdcageBore', 'Polymer', 0.018, 0.004, 0, BY, -1.5515, AX);
  for (let i = 0; i < 5; i++) {
    const a = i * 2 * PI / 5;
    B(h, 'BirdcageSlot' + (i + 1), 'Polymer', 0.01, 0.006, 0.07, Math.sin(a) * 0.029, BY + Math.cos(a) * 0.029, -1.49, 0, 0, -a);
  }
  B(h, 'FrontSightBase', 'Steel', 0.06, 0.07, 0.06, 0, BY, -1.145);
  B(h, 'TowerLegFront', 'Steel', 0.04, 0.125, 0.025, 0, 0.255, -1.162, -0.3);
  B(h, 'TowerLegRear', 'Steel', 0.04, 0.125, 0.025, 0, 0.255, -1.128, 0.3);
  B(h, 'TowerTop', 'Steel', 0.044, 0.02, 0.035, 0, 0.3, -1.145);
  B(h, 'FrontSightEarL', 'Steel', 0.008, 0.05, 0.03, -0.022, 0.32, -1.145);
  B(h, 'FrontSightEarR', 'Steel', 0.008, 0.05, 0.03, 0.022, 0.32, -1.145);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.035, 0.012, 0, SL - 0.0175, -1.145);
  C(h, 'FrontSightDetent', 'Steel', 0.004, 0.006, 0.0, 0.308, -1.16, AX);
  C(h, 'TowerPinTop', 'SteelDark', 0.006, 0.066, 0, 0.2, -1.145, 0, 0, AX);
  C(h, 'TowerPinBottom', 'SteelDark', 0.006, 0.066, 0, 0.145, -1.145, 0, 0, AX);
  B(h, 'BayonetLug', 'Steel', 0.02, 0.04, 0.04, 0, 0.12, -1.18);

  // ---- Round ribbed two-piece handguard + slip ring + delta ring
  C(h, 'DeltaRing', 'SteelDark', 0.062, 0.025, 0, BY, -0.545, AX);
  C(h, 'SlipRing', 'Steel', 0.057, 0.02, 0, BY, -0.567, AX);
  C(h, 'Handguard', 'Furniture', 0.05, 0.48, 0, BY, -0.81, AX);
  B(h, 'HandguardSeamL', 'Wood', 0.006, 0.008, 0.46, -0.05, BY, -0.81);
  B(h, 'HandguardSeamR', 'Wood', 0.006, 0.008, 0.46, 0.05, BY, -0.81);
  for (let i = 0; i < 6; i++) {
    const a = (i + 0.5) * PI / 3;
    B(h, 'HandguardRib' + (i + 1), 'Furniture', 0.014, 0.01, 0.42, Math.sin(a) * 0.052, BY + Math.cos(a) * 0.052, -0.81, 0, 0, -a);
  }
  C(h, 'HandguardCap', 'SteelDark', 0.052, 0.02, 0, BY, -1.06, AX);
  B(h, 'HandguardWear', 'Wood', 0.03, 0.004, 0.12, 0, BY - 0.0515, -0.74);

  // ---- Upper receiver
  B(h, 'Upper', 'Steel', 0.1, 0.09, 0.5, 0, BY, -0.27);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'UpperBevel' + n, 'SteelDark', 0.008, 0.008, 0.48, s * 0.048, 0.212, -0.27);
    B(h, 'ReceiverSeam' + n, 'SteelDark', 0.006, 0.006, 0.44, s * 0.05, 0.125, -0.22);
  }
  B(h, 'HandleRail', 'SteelDark', 0.03, 0.012, 0.42, 0, 0.221, -0.27);
  // Carry handle with rear peep + windage drum
  B(h, 'HandleFrontLeg', 'Steel', 0.04, 0.065, 0.05, 0, 0.245, -0.42);
  B(h, 'HandleTop', 'Steel', 0.038, 0.026, 0.36, 0, 0.29, -0.25);
  B(h, 'HandleTopBevel', 'SteelDark', 0.02, 0.004, 0.32, 0, 0.304, -0.25);
  B(h, 'HandleRearHousing', 'Steel', 0.05, 0.07, 0.06, 0, 0.25, -0.07);
  C(h, 'HandleThumbScrew', 'SteelDark', 0.012, 0.012, -0.026, 0.245, -0.42, 0, 0, AX);
  B(h, 'RearSightWingL', 'Steel', 0.008, 0.05, 0.04, -0.03, 0.305, -0.07);
  B(h, 'RearSightWingR', 'Steel', 0.008, 0.05, 0.04, 0.03, 0.305, -0.07);
  B(h, 'RearSightDrumTop', 'SteelDark', 0.04, 0.008, 0.016, 0, SL - 0.004, -0.07);
  B(h, 'RearSightDrumBottom', 'SteelDark', 0.04, 0.008, 0.016, 0, SL - 0.036, -0.07);
  B(h, 'RearSightDrumLeft', 'SteelDark', 0.008, 0.04, 0.016, -0.016, SL - 0.02, -0.07);
  B(h, 'RearSightDrumRight', 'SteelDark', 0.008, 0.04, 0.016, 0.016, SL - 0.02, -0.07);
  B(h, 'RearSightAperture', 'Polymer', 0.024, 0.024, 0.004, 0, SL - 0.02, -0.07);
  C(h, 'WindageDrum', 'SteelDark', 0.022, 0.016, 0.034, 0.255, -0.07, 0, 0, AX);
  C(h, 'WindageRidge1', 'Steel', 0.0235, 0.003, 0.03, 0.255, -0.07, 0, 0, AX);
  C(h, 'WindageRidge2', 'Steel', 0.0235, 0.003, 0.038, 0.255, -0.07, 0, 0, AX);
  B(h, 'WindageMark', 'Bone', 0.003, 0.012, 0.003, 0.0425, 0.27, -0.07);
  // Right side: ejection port + open spring cover, deflector, forward assist
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.04, 0.12, 0.051, 0.172, -0.25);
  B(h, 'BoltCarrier', 'Steel', 0.004, 0.028, 0.1, 0.0525, 0.172, -0.25);
  C(h, 'PortCoverHinge', 'SteelDark', 0.004, 0.13, 0.054, 0.147, -0.25, AX);
  B(h, 'PortCover', 'SteelDark', 0.004, 0.04, 0.13, 0.064, 0.13, -0.25, 0, 0, -0.5);
  B(h, 'BrassDeflector', 'Steel', 0.02, 0.04, 0.04, 0.058, 0.19, -0.165);
  C(h, 'ForwardAssistHousing', 'Steel', 0.018, 0.06, 0.058, 0.18, -0.095, AX, -0.15);
  C(h, 'ForwardAssistButton', 'SteelDark', 0.015, 0.016, 0.062, 0.18, -0.062, AX, -0.15);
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
  // Selector (left) at SAFE + marks
  C(h, 'SelectorPivot', 'Steel', 0.014, 0.008, -0.049, 0.09, -0.1, 0, 0, AX);
  B(h, 'SelectorLever', 'Steel', 0.006, 0.012, 0.045, -0.054, 0.09, -0.12);
  B(h, 'SelectorMarkSafe', 'Bone', 0.003, 0.006, 0.014, -0.0465, 0.09, -0.148);
  B(h, 'SelectorMarkSemi', 'Bone', 0.003, 0.014, 0.006, -0.0465, 0.122, -0.1);
  B(h, 'SelectorMarkBurst', 'Accent', 0.003, 0.006, 0.02, -0.0465, 0.09, -0.06);
  // Trigger group
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.014, 0.17, 0, -0.03, -0.165);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.075, 0.016, 0, 0.005, -0.25);
  C(h, 'GuardPin', 'Steel', 0.005, 0.026, 0, 0.03, -0.25, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.014, 0.035, 0, -0.035, -0.07, -0.3);
  B(h, 'Trigger', 'Accent', 0.012, 0.05, 0.014, 0, 0.02, -0.16, 0.25);
  S(h, 'TriggerTip', 'Accent', 0.008, 0, -0.005, -0.166);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.094, 0, 0.07, -0.155, 0, 0, AX);
  // Pistol grip with finger groove
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.085, 0.26, 0.11);
  B(gg, 'FingerSwell', 'Furniture', 0.08, 0.03, 0.022, 0, -0.04, -0.062);
  B(gg, 'FingerGroove', 'Wood', 0.07, 0.008, 0.01, 0, -0.06, -0.067);
  B(gg, 'GripTextureL', 'Wood', 0.006, 0.14, 0.07, -0.044, -0.01, 0.008);
  B(gg, 'GripTextureR', 'Wood', 0.006, 0.14, 0.07, 0.044, -0.01, 0.008);
  B(gg, 'GripBase', 'Furniture', 0.088, 0.02, 0.116, 0, -0.135, 0);
  C(gg, 'GripScrew', 'SteelDark', 0.007, 0.004, 0, -0.146, 0.01);

  // ---- Fixed full stock
  B(h, 'StockCollar', 'SteelDark', 0.075, 0.075, 0.03, 0, 0.165, 0.0);
  B(h, 'StockTop', 'Furniture', 0.085, 0.08, 0.5, 0, 0.165, 0.26);
  B(h, 'StockBelly', 'Furniture', 0.08, 0.06, 0.4, 0, 0.06, 0.32, 0.4);
  B(h, 'StockButt', 'Furniture', 0.085, 0.2, 0.32, 0, 0.08, 0.57);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'StockSeam' + n, 'Wood', 0.004, 0.006, 0.7, s * 0.043, 0.13, 0.38);
    B(h, 'StockScrew' + n, 'Wood', 0.004, 0.02, 0.02, s * 0.043, 0.165, 0.06);
  }
  C(h, 'StockRivet', 'Accent', 0.011, 0.004, 0.044, 0.165, 0.35, 0, 0, AX);
  B(h, 'StockWearA', 'Wood', 0.03, 0.004, 0.1, 0.02, 0.2055, 0.3);
  B(h, 'StockWearB', 'Wood', 0.004, 0.05, 0.06, 0.0435, 0.02, 0.62);
  B(h, 'ButtPlate', 'SteelDark', 0.09, 0.21, 0.025, 0, 0.08, 0.742);
  B(h, 'TrapDoor', 'Steel', 0.05, 0.07, 0.006, 0, 0.12, 0.757);
  C(h, 'TrapHinge', 'SteelDark', 0.004, 0.04, 0, 0.157, 0.759, 0, 0, AX);
  B(h, 'TrapLatch', 'SteelDark', 0.014, 0.008, 0.006, 0, 0.083, 0.759);
  C(h, 'ButtScrewTop', 'Steel', 0.006, 0.004, 0, 0.17, 0.756, AX);
  C(h, 'ButtScrewBottom', 'Steel', 0.006, 0.004, 0, 0.0, 0.756, AX);

  // ---- Sling swivels
  const swivel = (n, x, y, z) => {
    C(h, n + 'Stud', 'SteelDark', 0.008, 0.02, x, y, z);
    const g = G(h, n + 'Loop', x, y - 0.03, z);
    B(g, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
    B(g, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
    B(g, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
  };
  swivel('FrontSwivel', 0, 0.125, -1.12);
  swivel('RearSwivel', 0, -0.03, 0.66);

  // ---- Bolt: T charging handle under the carry handle
  const bo = G(root, 'Bolt');
  B(bo, 'ChargingShaft', 'SteelDark', 0.02, 0.012, 0.14, 0, 0.222, -0.08);
  B(bo, 'ChargingT', 'SteelDark', 0.09, 0.016, 0.025, 0, 0.222, -0.008);
  B(bo, 'ChargingLatch', 'Steel', 0.02, 0.012, 0.03, -0.052, 0.222, -0.012);
  B(bo, 'LatchRidge', 'SteelDark', 0.022, 0.003, 0.004, -0.052, 0.2295, -0.012);

  // ---- Mag: curved 30-rounder from angled blocks
  const m = G(root, 'Mag', 0, 0, -0.34);
  B(m, 'Follower', 'Polymer', 0.05, 0.012, 0.11, 0, 0.087, 0);
  B(m, 'FeedLipL', 'Steel', 0.006, 0.012, 0.09, -0.03, 0.09, 0.005);
  B(m, 'FeedLipR', 'Steel', 0.006, 0.012, 0.09, 0.03, 0.09, 0.005);
  let y = 0.085, z = 0;
  const angs = [0.05, 0.16, 0.27, 0.38], segL = 0.105;
  angs.forEach((a, i) => {
    const dy = -Math.cos(a), dz = -Math.sin(a);
    const cy = y + dy * segL / 2, cz = z + dz * segL / 2;
    const sg = G(m, 'MagSeg' + (i + 1), 0, cy, cz, a);
    B(sg, 'Body', 'SteelDark', 0.065, segL + 0.004, 0.12);
    if (i > 0) for (const [n, s] of [['L', -1], ['R', 1]]) B(sg, 'Rib' + n, 'Steel', 0.004, segL - 0.02, 0.07, s * 0.034, 0, 0.005);
    if (i === angs.length - 1) {
      B(sg, 'BasePlate', 'Steel', 0.08, 0.018, 0.135, 0, -segL / 2 - 0.009, 0);
      B(sg, 'BaseLip', 'SteelDark', 0.07, 0.008, 0.016, 0, -segL / 2 - 0.006, -0.07);
      C(sg, 'BaseDetent', 'SteelDark', 0.008, 0.004, 0, -segL / 2 - 0.019, 0.02);
    }
    y += dy * segL; z += dz * segL;
  });

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.552);
  X(root, 'LeftGrip', 0, 0.09, -0.62);
  X(root, 'EjectionPort', 0.06, 0.172, -0.25);
  return root;
}

export const KIT = { Patriot };
