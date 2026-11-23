// Outbreak — wall-buy gun kit. Same format as Pistol: origin = pistol-grip centre, Y up, barrel -Z, 1 unit = 1 stud.
// Reviewer fixes applied by hand after export (SMG stock/colour, Breacher receiver, Grinder cover/bipod).
// Source: Claude Design project https://claude.ai/design/p/586cfd5b-432d-47ed-8572-ebea7865af6b (guns-kit.js)
const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0], GripPolymer: [0x3e4042, 0.8, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0], Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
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
const RAKE = -0.26; // same grip rake as Pistol

/* ---------------- SMG "HORNET" ---------------- */
// Compact 9mm SMG. Bore y=0.14, sight line y=0.27. Muzzle z=-0.85, butt z=+0.664 (~1.51 long, stock out).
function SMG(THREE) {
  const { B, C, G, X } = tools(THREE, { Accent: 0xd9a21b, Furniture: 0x4a4c4f });
  const root = G(null, 'SMG');
  const h = G(root, 'Handle');

  // pistol grip (same hand as Pistol)
  B(h, 'GripBody', 'Furniture', 0.09, 0.28, 0.12, 0, 0, 0, RAKE);
  const tx = G(h, 'GripTexture', 0, 0, 0, RAKE);
  B(tx, 'StippleLeft', 'SteelDark', 0.006, 0.15, 0.08, -0.047, -0.02, 0.005);
  B(tx, 'StippleRight', 'SteelDark', 0.006, 0.15, 0.08, 0.047, -0.02, 0.005);
  B(tx, 'GripInsert', 'Accent', 0.05, 0.16, 0.006, 0, -0.015, 0.062);
  [-0.07, -0.02, 0.03].forEach((y, i) => B(tx, 'FingerRidge' + (i + 1), 'Furniture', 0.07, 0.014, 0.012, 0, y, -0.064));
  B(tx, 'GripCap', 'Furniture', 0.096, 0.022, 0.13, 0, -0.145, 0.004);
  C(tx, 'GripScrew', 'Steel', 0.006, 0.098, 0, -0.105, 0.02, 0, 0, PI / 2);

  // trigger housing + guard
  B(h, 'TriggerHousing', 'Furniture', 0.084, 0.07, 0.3, 0, 0.075, -0.07);
  B(h, 'GuardBottom', 'Furniture', 0.03, 0.018, 0.13, 0, -0.02, -0.128);
  B(h, 'GuardFront', 'Furniture', 0.03, 0.065, 0.018, 0, 0.0125, -0.2);
  C(h, 'GuardCorner', 'Furniture', 0.017, 0.03, 0, -0.013, -0.192, 0, 0, PI / 2);
  B(h, 'GuardUndercut', 'Furniture', 0.075, 0.016, 0.03, 0, -0.016, -0.058, RAKE);
  B(h, 'Trigger', 'SteelDark', 0.02, 0.055, 0.018, 0, 0.015, -0.1, 0.2);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.088, 0, 0.055, -0.1, 0, 0, PI / 2);
  C(h, 'PushPinFront', 'Steel', 0.008, 0.09, 0, 0.088, -0.19, 0, 0, PI / 2);
  C(h, 'PushPinRear', 'Steel', 0.008, 0.09, 0, 0.088, 0.055, 0, 0, PI / 2);
  C(h, 'SelectorHub', 'SteelDark', 0.016, 0.01, -0.046, 0.088, -0.01, 0, 0, PI / 2);
  B(h, 'SelectorLever', 'SteelDark', 0.008, 0.012, 0.05, -0.051, 0.096, -0.03, -0.5);
  C(h, 'SelectorHubRight', 'SteelDark', 0.012, 0.008, 0.045, 0.088, -0.01, 0, 0, PI / 2);

  // receiver
  B(h, 'Receiver', 'Polymer', 0.078, 0.12, 0.54, 0, 0.165, -0.15);
  B(h, 'TopRib', 'Polymer', 0.046, 0.012, 0.5, 0, 0.231, -0.16);
  B(h, 'TopRibWear', 'Steel', 0.03, 0.003, 0.1, 0, 0.2385, -0.34);
  B(h, 'SideRibLeft', 'SteelDark', 0.004, 0.014, 0.48, -0.04, 0.2, -0.15);
  B(h, 'SideRibRight', 'SteelDark', 0.004, 0.014, 0.12, 0.04, 0.2, 0.04);
  B(h, 'LowerRibLeft', 'SteelDark', 0.004, 0.012, 0.48, -0.04, 0.125, -0.15);
  B(h, 'LowerRibRight', 'SteelDark', 0.004, 0.012, 0.48, 0.04, 0.125, -0.15);
  B(h, 'EndCap', 'SteelDark', 0.084, 0.13, 0.02, 0, 0.165, 0.125);
  C(h, 'EndCapPin', 'Steel', 0.006, 0.09, 0, 0.21, 0.125, 0, 0, PI / 2);
  B(h, 'StockBlock', 'Polymer', 0.09, 0.08, 0.05, 0, 0.15, 0.16);
  C(h, 'RailGuideLeft', 'SteelDark', 0.014, 0.03, -0.034, 0.16, 0.195, PI / 2);
  C(h, 'RailGuideRight', 'SteelDark', 0.014, 0.03, 0.034, 0.16, 0.195, PI / 2);
  B(h, 'ClawMountFront', 'SteelDark', 0.04, 0.012, 0.03, 0, 0.243, -0.3);
  B(h, 'ClawMountRear', 'SteelDark', 0.04, 0.012, 0.03, 0, 0.243, -0.08);
  B(h, 'EjectionPortFrame', 'SteelDark', 0.006, 0.05, 0.12, 0.039, 0.18, -0.16);
  B(h, 'EjectionPortHole', 'Hair', 0.006, 0.034, 0.096, 0.041, 0.18, -0.16);
  B(h, 'BoltFace', 'Steel', 0.004, 0.018, 0.03, 0.043, 0.18, -0.135);
  B(h, 'SeamWeld', 'SteelDark', 0.08, 0.004, 0.006, 0, 0.165, -0.41);

  // mag well
  B(h, 'MagWell', 'Polymer', 0.07, 0.07, 0.115, 0, 0.075, -0.3);
  B(h, 'MagWellLip', 'SteelDark', 0.074, 0.01, 0.12, 0, 0.043, -0.3);
  B(h, 'MagRelease', 'SteelDark', 0.05, 0.012, 0.03, 0, 0.034, -0.225);

  // cocking tube (above barrel) + slot
  C(h, 'CockingTube', 'Polymer', 0.028, 0.34, 0, 0.198, -0.585, PI / 2);
  B(h, 'CockingSlot', 'Hair', 0.004, 0.012, 0.24, -0.027, 0.198, -0.59);
  C(h, 'TubeWear', 'Steel', 0.0285, 0.008, 0, 0.198, -0.742, PI / 2);
  C(h, 'TubeCap', 'SteelDark', 0.025, 0.02, 0, 0.198, -0.764, PI / 2);
  B(h, 'TubeWeb', 'Polymer', 0.03, 0.04, 0.3, 0, 0.17, -0.58);

  // hooded front sight (ring of 8 blocks around the post)
  B(h, 'HoodBase', 'Polymer', 0.05, 0.02, 0.045, 0, 0.232, -0.72);
  for (let i = 0; i < 8; i++) {
    const a = i * PI / 4;
    B(h, 'HoodRing' + (i + 1), 'Polymer', 0.026, 0.008, 0.035, Math.cos(a) * 0.03, 0.27 + Math.sin(a) * 0.03, -0.72, 0, 0, a + PI / 2);
  }
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.03, 0.01, 0, 0.255, -0.72);

  // drum rear sight
  B(h, 'RearDrumBase', 'Polymer', 0.056, 0.02, 0.05, 0, 0.245, 0.05);
  C(h, 'RearSightDrum', 'SteelDark', 0.024, 0.044, 0, 0.246, 0.05, 0, 0, PI / 2);
  B(h, 'RearDrumAperture', 'Hair', 0.01, 0.01, 0.004, 0, 0.25, 0.074);
  B(h, 'RearEarLeft', 'Polymer', 0.008, 0.04, 0.05, -0.03, 0.252, 0.05);
  B(h, 'RearEarRight', 'Polymer', 0.008, 0.04, 0.05, 0.03, 0.252, 0.05);

  // handguard
  B(h, 'Handguard', 'Furniture', 0.086, 0.09, 0.25, 0, 0.13, -0.56);
  B(h, 'HandguardLipRear', 'Furniture', 0.092, 0.098, 0.018, 0, 0.13, -0.44);
  B(h, 'HandguardLipFront', 'Furniture', 0.092, 0.098, 0.018, 0, 0.13, -0.68);
  for (let i = 0; i < 5; i++) {
    const z = -0.48 - i * 0.04;
    B(h, 'HandguardSlotL' + (i + 1), 'SteelDark', 0.004, 0.044, 0.022, -0.043, 0.135, z);
    B(h, 'HandguardSlotR' + (i + 1), 'SteelDark', 0.004, 0.044, 0.022, 0.043, 0.135, z);
  }
  C(h, 'HandguardPin', 'Steel', 0.006, 0.096, 0, 0.16, -0.455, 0, 0, PI / 2);

  // slim vertical foregrip
  B(h, 'ForegripClamp', 'SteelDark', 0.06, 0.02, 0.07, 0, 0.078, -0.57);
  C(h, 'ForegripClampScrew', 'Steel', 0.007, 0.066, 0, 0.078, -0.57, 0, 0, PI / 2);
  B(h, 'Foregrip', 'Furniture', 0.046, 0.15, 0.052, 0, -0.005, -0.57);
  [-0.05, -0.01, 0.03].forEach((y, i) => B(h, 'ForegripRidge' + (i + 1), 'SteelDark', 0.048, 0.01, 0.054, 0, y, -0.57));
  B(h, 'ForegripCap', 'Furniture', 0.054, 0.016, 0.06, 0, -0.085, -0.57);

  // barrel + 3-lug muzzle
  C(h, 'Barrel', 'SteelDark', 0.017, 0.24, 0, 0.14, -0.72, PI / 2);
  C(h, 'MuzzleCollar', 'SteelDark', 0.021, 0.03, 0, 0.14, -0.8, PI / 2);
  [PI / 2, PI / 2 + 2 * PI / 3, PI / 2 + 4 * PI / 3].forEach((a, i) =>
    B(h, 'MuzzleLug' + (i + 1), 'SteelDark', 0.012, 0.01, 0.026, Math.cos(a) * 0.022, 0.14 + Math.sin(a) * 0.022, -0.8, 0, 0, a - PI / 2));
  C(h, 'MuzzleCrown', 'Steel', 0.0145, 0.01, 0, 0.14, -0.845, PI / 2);

  // collapsible wire stock (extended)
  C(h, 'StockRailLeft', 'Steel', 0.015, 0.44, -0.034, 0.16, 0.4, PI / 2);
  C(h, 'StockRailRight', 'Steel', 0.015, 0.44, 0.034, 0.16, 0.4, PI / 2);
  B(h, 'StockBrace', 'SteelDark', 0.08, 0.02, 0.36, 0, 0.142, 0.42);
  B(h, 'StockCollar', 'SteelDark', 0.096, 0.05, 0.04, 0, 0.16, 0.24);
  C(h, 'RailTape', 'Cloth', 0.018, 0.06, -0.034, 0.16, 0.48, PI / 2);
  B(h, 'RailYoke', 'SteelDark', 0.09, 0.03, 0.03, 0, 0.16, 0.605);
  B(h, 'ButtPad', 'Furniture', 0.1, 0.22, 0.035, 0, 0.13, 0.637);
  B(h, 'ButtPadRubber', 'Polymer', 0.104, 0.21, 0.012, 0, 0.13, 0.658);
  B(h, 'ButtStripe', 'Accent', 0.104, 0.022, 0.038, 0, 0.2, 0.638);
  B(h, 'ButtHeel', 'Furniture', 0.09, 0.02, 0.05, 0, 0.246, 0.64);
  B(h, 'ButtToe', 'Furniture', 0.09, 0.02, 0.05, 0, 0.014, 0.64);

  // Bolt = cocking handle, left-front of the tube (folds left-forward)
  const bo = G(root, 'Bolt', -0.03, 0.198, -0.66);
  B(bo, 'HandleBase', 'SteelDark', 0.012, 0.02, 0.03, 0, 0, 0);
  C(bo, 'HandleStem', 'SteelDark', 0.006, 0.045, -0.027, 0, -0.009, 0, -0.4, PI / 2);
  C(bo, 'HandleTip', 'Accent', 0.011, 0.022, -0.057, 0, -0.022, 0, -0.4, PI / 2);

  // Mag = slightly curved 30-rd stick, 4 angled blocks (bottom sweeps forward)
  const m = G(root, 'Mag');
  let py = 0.11, pz = -0.3, a = 0;
  [0, 0.12, 0.24, 0.36].forEach((ang, i) => {
    a = ang; const L = 0.1;
    const cy = py - Math.cos(a) * L / 2, cz = pz - Math.sin(a) * L / 2;
    B(m, 'MagBody' + (i + 1), 'SteelDark', 0.05, 0.108, 0.085, 0, cy, cz, a);
    if (i) {
      B(m, 'MagRibL' + i, 'Polymer', 0.004, 0.08, 0.03, -0.027, cy, cz, a);
      B(m, 'MagRibR' + i, 'Polymer', 0.004, 0.08, 0.03, 0.027, cy, cz, a);
    }
    py -= Math.cos(a) * L; pz -= Math.sin(a) * L;
  });
  B(m, 'MagBase', 'Accent', 0.064, 0.024, 0.1, 0, py - Math.cos(a) * 0.012, pz - Math.sin(a) * 0.012, a);
  B(m, 'MagBaseLip', 'Polymer', 0.068, 0.01, 0.106, 0, py - Math.cos(a) * 0.028, pz - Math.sin(a) * 0.028, a);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, 0.14, -0.85);
  X(root, 'LeftGrip', 0, -0.005, -0.57);
  X(root, 'EjectionPort', 0.045, 0.18, -0.16);
  return root;
}

/* ---------------- Pump shotgun "BREACHER" ---------------- */
// 12ga pump. Bore y=0.205, sight line y=0.27. Muzzle z=-1.62, recoil pad z=+0.996 (~2.62 long).
function Shotgun(THREE) {
  const { B, C, S, G, X } = tools(THREE, { Accent: 0x8e2a22, Furniture: 0x6b4a2e });
  const root = G(null, 'Shotgun');
  const h = G(root, 'Handle');

  // wood pistol-grip wrist (same hand as Pistol)
  B(h, 'GripBody', 'Furniture', 0.09, 0.28, 0.12, 0, 0, 0, RAKE);
  const tx = G(h, 'GripTexture', 0, 0, 0, RAKE);
  B(tx, 'CheckerLeft', 'Leather', 0.006, 0.14, 0.085, -0.046, -0.01, 0);
  B(tx, 'CheckerRight', 'Leather', 0.006, 0.14, 0.085, 0.046, -0.01, 0);
  B(tx, 'GripCapSpacer', 'Bone', 0.094, 0.006, 0.124, 0, -0.137, 0.002);
  B(tx, 'GripCap', 'Polymer', 0.094, 0.02, 0.124, 0, -0.15, 0.002);

  // wood stock: slim wrist (~0.08 tall) flaring to the butt.
  // comb line (0.26,0.235)->(0.94,0.205); toe line (0.30,0.12)->(0.93,-0.155); ~0.084 thick
  B(h, 'StockGripNeck', 'Furniture', 0.08, 0.08, 0.1, 0, 0.14, 0.02, RAKE);
  B(h, 'StockWrist', 'Furniture', 0.08, 0.085, 0.3, 0, 0.19, 0.14, 0.03);
  B(h, 'StockComb', 'Furniture', 0.084, 0.1, 0.7, 0, 0.17, 0.59, 0.044);
  B(h, 'StockToe', 'Furniture', 0.084, 0.1, 0.7, 0, 0.028, 0.635, 0.41);
  B(h, 'StockBody', 'Furniture', 0.088, 0.15, 0.42, 0, 0.075, 0.74, 0.235);
  B(h, 'StockHeel', 'Furniture', 0.09, 0.37, 0.06, 0, 0.025, 0.91);
  B(h, 'StockGrainLeft', 'Wood', 0.003, 0.012, 0.4, -0.043, 0.16, 0.6, 0.044);
  B(h, 'StockGrainRight', 'Wood', 0.003, 0.012, 0.4, 0.043, 0.16, 0.6, 0.044);
  B(h, 'PadSpacer', 'Bone', 0.094, 0.37, 0.006, 0, 0.028, 0.943);
  B(h, 'RecoilPad', 'Polymer', 0.096, 0.38, 0.05, 0, 0.028, 0.971);
  [-0.06, 0.1].forEach((y, i) => {
    B(h, 'PadVentL' + (i + 1), 'Hair', 0.004, 0.07, 0.026, -0.049, y, 0.972);
    B(h, 'PadVentR' + (i + 1), 'Hair', 0.004, 0.07, 0.026, 0.049, y, 0.972);
  });
  const sw = G(h, 'RearSwivel', 0, -0.07, 0.72, 0.41);
  C(sw, 'RearSwivelStud', 'Steel', 0.008, 0.02, 0, 0, 0);
  B(sw, 'RearSwivelFront', 'Steel', 0.006, 0.03, 0.006, 0, -0.02, -0.022);
  B(sw, 'RearSwivelBack', 'Steel', 0.006, 0.03, 0.006, 0, -0.02, 0.022);
  B(sw, 'RearSwivelBar', 'Steel', 0.006, 0.006, 0.05, 0, -0.035, 0);

  // steel receiver
  B(h, 'Receiver', 'Steel', 0.1, 0.19, 0.62, 0, 0.155, -0.29);
  B(h, 'BevelTopLeft', 'Steel', 0.01, 0.01, 0.62, -0.05, 0.25, -0.29, 0, 0, PI / 4);
  B(h, 'BevelTopRight', 'Steel', 0.01, 0.01, 0.62, 0.05, 0.25, -0.29, 0, 0, PI / 4);
  B(h, 'RearTang', 'SteelDark', 0.05, 0.014, 0.1, 0, 0.236, 0.06);
  C(h, 'TangScrew', 'Steel', 0.007, 0.006, 0, 0.245, 0.08);
  [-0.12, -0.27, -0.42].forEach((z, i) => B(h, 'TopSerration' + (i + 1), 'Polymer', 0.05, 0.003, 0.008, 0, 0.2515, z));
  B(h, 'EjectionPortHole', 'Hair', 0.006, 0.075, 0.17, 0.049, 0.19, -0.25);
  B(h, 'BoltFace', 'Steel', 0.006, 0.032, 0.07, 0.05, 0.19, -0.2);
  B(h, 'PortEdgeTop', 'Steel', 0.004, 0.005, 0.17, 0.051, 0.23, -0.25);
  B(h, 'PortEdgeBottom', 'Steel', 0.004, 0.005, 0.17, 0.051, 0.15, -0.25);
  B(h, 'LoadingPort', 'Hair', 0.07, 0.006, 0.22, 0, 0.059, -0.41);
  B(h, 'ShellLifter', 'Steel', 0.05, 0.006, 0.16, 0, 0.057, -0.4);
  B(h, 'ReceiverSeam', 'Polymer', 0.104, 0.004, 0.006, 0, 0.155, -0.59);

  // trigger plate + guard
  B(h, 'TriggerPlate', 'SteelDark', 0.086, 0.028, 0.28, 0, 0.048, -0.12);
  B(h, 'GuardBottom', 'SteelDark', 0.03, 0.018, 0.13, 0, -0.02, -0.128);
  B(h, 'GuardFront', 'SteelDark', 0.03, 0.055, 0.018, 0, 0.0075, -0.2);
  C(h, 'GuardCorner', 'SteelDark', 0.017, 0.03, 0, -0.013, -0.192, 0, 0, PI / 2);
  B(h, 'GuardUndercut', 'SteelDark', 0.03, 0.016, 0.03, 0, -0.016, -0.058, RAKE);
  B(h, 'Trigger', 'Steel', 0.02, 0.055, 0.018, 0, 0.015, -0.1, 0.2);
  C(h, 'SafetyButton', 'Steel', 0.008, 0.1, 0, 0.048, -0.045, 0, 0, PI / 2);
  C(h, 'SafetyRedBand', 'Accent', 0.0085, 0.008, 0.044, 0.048, -0.045, 0, 0, PI / 2);
  B(h, 'ActionRelease', 'Steel', 0.006, 0.012, 0.04, -0.046, 0.046, -0.22);
  C(h, 'TriggerPinFront', 'Steel', 0.008, 0.104, 0, 0.08, -0.22, 0, 0, PI / 2);
  C(h, 'TriggerPinRear', 'Steel', 0.008, 0.104, 0, 0.08, -0.01, 0, 0, PI / 2);

  // barrel + mag tube
  C(h, 'BarrelCollar', 'SteelDark', 0.038, 0.05, 0, 0.205, -0.625, PI / 2);
  C(h, 'Barrel', 'SteelDark', 0.03, 0.97, 0, 0.205, -1.135, PI / 2);
  C(h, 'BarrelWear', 'Steel', 0.0305, 0.03, 0, 0.205, -1.56, PI / 2);
  C(h, 'MuzzleCrown', 'Steel', 0.031, 0.012, 0, 0.205, -1.614, PI / 2);
  C(h, 'MagTube', 'SteelDark', 0.035, 0.82, 0, 0.14, -1.01, PI / 2);
  C(h, 'MagCap', 'Steel', 0.038, 0.06, 0, 0.14, -1.45, PI / 2);
  [-1.435, -1.465].forEach((z, i) => C(h, 'CapKnurl' + (i + 1), 'SteelDark', 0.0395, 0.008, 0, 0.14, z, PI / 2));
  C(h, 'CapNose', 'Steel', 0.026, 0.02, 0, 0.14, -1.49, PI / 2);
  B(h, 'BarrelLug', 'SteelDark', 0.03, 0.04, 0.07, 0, 0.175, -1.385);
  B(h, 'FrontSwivelStud', 'Steel', 0.012, 0.016, 0.012, 0, 0.096, -1.45);
  B(h, 'FrontSwivelFront', 'Steel', 0.006, 0.03, 0.006, 0, 0.075, -1.472);
  B(h, 'FrontSwivelBack', 'Steel', 0.006, 0.03, 0.006, 0, 0.075, -1.428);
  B(h, 'FrontSwivelBar', 'Steel', 0.006, 0.006, 0.05, 0, 0.058, -1.45);

  // sights: brass bead + notch
  B(h, 'FrontBeadRamp', 'SteelDark', 0.016, 0.028, 0.03, 0, 0.24, -1.58);
  S(h, 'FrontSightBead', 'Brass', 0.008, 0, 0.262, -1.58);
  B(h, 'RearSightLeft', 'SteelDark', 0.026, 0.02, 0.03, -0.02, 0.26, -0.01);
  B(h, 'RearSightRight', 'SteelDark', 0.026, 0.02, 0.03, 0.02, 0.26, -0.01);

  // side saddle (left) with 5 shells, brass down
  B(h, 'SaddlePlate', 'Polymer', 0.012, 0.17, 0.38, -0.056, 0.16, -0.3);
  B(h, 'SaddleLedge', 'Polymer', 0.062, 0.01, 0.38, -0.09, 0.059, -0.3);
  [-0.125, -0.475].forEach((z, i) => {
    C(h, 'SaddleScrew' + (i + 1), 'Steel', 0.008, 0.008, -0.064, 0.225, z, 0, 0, PI / 2);
    C(h, 'SaddleBoltRight' + (i + 1), 'Steel', 0.008, 0.006, 0.052, 0.225, z, 0, 0, PI / 2);
  });
  for (let i = 0; i < 6; i++) B(h, 'SaddleClip' + (i + 1), 'Polymer', 0.026, 0.05, 0.006, -0.075, 0.19, -0.3 + (i - 2.5) * 0.064);
  for (let i = 0; i < 5; i++) {
    const z = -0.3 + (i - 2) * 0.064;
    C(h, 'ShellBody' + (i + 1), 'ShellRed', 0.028, 0.15, -0.092, 0.19, z);
    C(h, 'ShellBrass' + (i + 1), 'Brass', 0.0285, 0.045, -0.092, 0.0925, z);
    C(h, 'ShellRim' + (i + 1), 'Brass', 0.031, 0.007, -0.092, 0.0665, z);
    C(h, 'ShellCrimp' + (i + 1), 'Blood', 0.02, 0.003, -0.092, 0.2665, z);
  }

  // Pump = ribbed wood fore-end + action bars (slides +Z on rack)
  const p = G(root, 'Pump', 0, 0.14, -0.9);
  B(p, 'PumpBody', 'Furniture', 0.096, 0.084, 0.3, 0, -0.002, 0);
  B(p, 'PumpFlareRear', 'Furniture', 0.104, 0.094, 0.03, 0, -0.004, 0.155);
  B(p, 'PumpFlareFront', 'Furniture', 0.102, 0.09, 0.026, 0, -0.004, -0.153);
  for (let i = 0; i < 7; i++) B(p, 'PumpRib' + (i + 1), 'Leather', 0.1, 0.088, 0.01, 0, -0.002, -0.11 + i * 0.0367);
  C(p, 'PumpSleeve', 'SteelDark', 0.037, 0.04, 0, 0, 0.19, PI / 2);
  C(p, 'PumpNut', 'SteelDark', 0.036, 0.012, 0, 0, -0.172, PI / 2);
  B(p, 'ActionBarLeft', 'Steel', 0.006, 0.012, 0.25, -0.036, 0, 0.29);
  B(p, 'ActionBarRight', 'Steel', 0.006, 0.012, 0.25, 0.036, 0, 0.29);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, 0.205, -1.62);
  X(root, 'LeftGrip', 0, 0.14, -0.9);
  X(root, 'EjectionPort', 0.055, 0.19, -0.25);
  return root;
}

/* ---------------- Belt-fed LMG "GRINDER" ---------------- */
// Squad MG. Bore y=0.2, sight line y=0.37. Muzzle z=-1.6, butt pad z=+1.0 (~2.6 long).
function MG(THREE) {
  const { B, C, G, X } = tools(THREE, { Accent: 0xa08a5a, Furniture: 0x4a5236 });
  const root = G(null, 'MG');
  const h = G(root, 'Handle');

  // pistol grip (same hand as Pistol)
  B(h, 'GripBody', 'Furniture', 0.09, 0.28, 0.12, 0, 0, 0, RAKE);
  const tx = G(h, 'GripTexture', 0, 0, 0, RAKE);
  B(tx, 'StippleLeft', 'SteelDark', 0.006, 0.15, 0.08, -0.047, -0.02, 0.005);
  B(tx, 'StippleRight', 'SteelDark', 0.006, 0.15, 0.08, 0.047, -0.02, 0.005);
  B(tx, 'StippleFront', 'SteelDark', 0.06, 0.15, 0.006, 0, -0.02, -0.062);
  B(tx, 'GripCap', 'Furniture', 0.096, 0.022, 0.13, 0, -0.145, 0.004);

  // trigger housing + oversized (gloved) guard
  B(h, 'TriggerHousing', 'Furniture', 0.1, 0.045, 0.34, 0, 0.05, -0.08);
  B(h, 'GuardBottom', 'Furniture', 0.034, 0.018, 0.15, 0, -0.025, -0.13);
  B(h, 'GuardFront', 'Furniture', 0.034, 0.07, 0.02, 0, 0.002, -0.212);
  C(h, 'GuardCorner', 'Furniture', 0.018, 0.034, 0, -0.018, -0.202, 0, 0, PI / 2);
  B(h, 'GuardUndercut', 'Furniture', 0.034, 0.016, 0.03, 0, -0.02, -0.06, RAKE);
  B(h, 'Trigger', 'SteelDark', 0.022, 0.06, 0.02, 0, 0.012, -0.105, 0.2);
  C(h, 'SafetyButton', 'Steel', 0.009, 0.112, 0, 0.05, -0.03, 0, 0, PI / 2);
  C(h, 'HousingPin', 'Steel', 0.008, 0.106, 0, 0.05, 0.06, 0, 0, PI / 2);

  // big square receiver
  B(h, 'Receiver', 'SteelDark', 0.15, 0.2, 0.74, 0, 0.17, -0.25);
  B(h, 'BevelTopLeft', 'Steel', 0.012, 0.012, 0.74, -0.075, 0.27, -0.25, 0, 0, PI / 4);
  B(h, 'BevelTopRight', 'Steel', 0.012, 0.012, 0.74, 0.075, 0.27, -0.25, 0, 0, PI / 4);
  B(h, 'SidePlateLeft', 'Polymer', 0.004, 0.14, 0.2, -0.077, 0.16, -0.5);
  B(h, 'SidePlateRight', 'Polymer', 0.004, 0.14, 0.2, 0.077, 0.16, -0.5);
  B(h, 'SeamLeft', 'Polymer', 0.004, 0.008, 0.72, -0.077, 0.1, -0.25);
  B(h, 'SeamRight', 'Polymer', 0.004, 0.008, 0.72, 0.077, 0.1, -0.25);
  [[-0.02, 0.085], [-0.02, 0.25], [-0.6, 0.085]].forEach(([z, y], i) => {
    C(h, 'RivetL' + (i + 1), 'Steel', 0.007, 0.006, -0.077, y, z, 0, 0, PI / 2);
    C(h, 'RivetR' + (i + 1), 'Steel', 0.007, 0.006, 0.077, y, z, 0, 0, PI / 2);
  });
  B(h, 'ChargingSlot', 'Hair', 0.004, 0.014, 0.3, 0.077, 0.14, -0.42);
  B(h, 'EjectionPortHole', 'Hair', 0.004, 0.06, 0.14, 0.077, 0.215, -0.28);
  B(h, 'EjectionPortEdge', 'Steel', 0.004, 0.005, 0.14, 0.079, 0.247, -0.28);
  B(h, 'BoxMount', 'SteelDark', 0.12, 0.02, 0.2, 0, 0.062, -0.4);

  // feed cover + front hinge + rear latches
  B(h, 'FeedCover', 'Furniture', 0.156, 0.05, 0.44, 0, 0.295, -0.3);
  [-0.045, 0, 0.045].forEach((x, i) => B(h, 'CoverRib' + (i + 1), 'Furniture', 0.008, 0.012, 0.4, x, 0.326, -0.3));
  C(h, 'CoverHinge', 'Steel', 0.016, 0.17, 0, 0.283, -0.53, 0, 0, PI / 2);
  B(h, 'HingeKnuckleLeft', 'SteelDark', 0.03, 0.034, 0.034, -0.062, 0.283, -0.535);
  B(h, 'HingeKnuckleRight', 'SteelDark', 0.03, 0.034, 0.034, 0.062, 0.283, -0.535);
  B(h, 'CoverLatchLeft', 'Steel', 0.012, 0.025, 0.03, -0.084, 0.29, -0.09);
  B(h, 'CoverLatchRight', 'Steel', 0.012, 0.025, 0.03, 0.084, 0.29, -0.09);
  B(h, 'FeedTray', 'SteelDark', 0.03, 0.05, 0.16, -0.088, 0.235, -0.34);
  B(h, 'FeedTrayLip', 'Steel', 0.03, 0.006, 0.16, -0.088, 0.212, -0.34);

  // rear sight leaf
  B(h, 'RearLeafBase', 'SteelDark', 0.07, 0.03, 0.08, 0, 0.285, 0.01);
  C(h, 'RearWindageKnob', 'SteelDark', 0.012, 0.1, 0, 0.285, 0.03, 0, 0, PI / 2);
  B(h, 'RearLeafBridge', 'SteelDark', 0.042, 0.012, 0.012, 0, 0.306, 0.0);
  B(h, 'RearSightLeft', 'SteelDark', 0.014, 0.07, 0.012, -0.014, 0.335, 0.0);
  B(h, 'RearSightRight', 'SteelDark', 0.014, 0.07, 0.012, 0.014, 0.335, 0.0);

  // barrel, slotted flash hider
  C(h, 'BarrelTrunnion', 'SteelDark', 0.05, 0.06, 0, 0.2, -0.65, PI / 2);
  C(h, 'Barrel', 'SteelDark', 0.03, 0.78, 0, 0.2, -1.07, PI / 2);
  C(h, 'FlashHider', 'Steel', 0.034, 0.14, 0, 0.2, -1.53, PI / 2);
  [0, PI / 3, 2 * PI / 3, PI].forEach((a, i) =>
    B(h, 'HiderSlot' + (i + 1), 'Polymer', 0.009, 0.004, 0.09, Math.cos(a) * 0.034, 0.2 + Math.sin(a) * 0.034, -1.545, 0, 0, a - PI / 2));
  C(h, 'HiderCrown', 'SteelDark', 0.0345, 0.01, 0, 0.2, -1.595, PI / 2);

  // carry handle on the barrel
  B(h, 'CarryMount', 'SteelDark', 0.07, 0.05, 0.07, 0, 0.235, -0.72);
  B(h, 'CarryPostRear', 'Furniture', 0.03, 0.07, 0.03, 0, 0.28, -0.7);
  B(h, 'CarryPostFront', 'Furniture', 0.03, 0.06, 0.03, 0, 0.285, -0.88);
  B(h, 'CarryBar', 'Furniture', 0.034, 0.03, 0.24, 0, 0.325, -0.79);
  B(h, 'CarryTape', 'Cloth', 0.038, 0.034, 0.06, 0, 0.325, -0.77);
  [-0.71, -0.85].forEach((z, i) => B(h, 'CarryRidge' + (i + 1), 'Polymer', 0.036, 0.004, 0.012, 0, 0.341, z));

  // perforated heat shield: rails + posts with gaps
  const hsZ = (i) => -0.795 + i * 0.062;
  [-1, 1].forEach((s) => {
    const n = s < 0 ? 'L' : 'R', x = 0.042 * s;
    B(h, 'HeatShieldRailTop' + n, 'SteelDark', 0.006, 0.012, 0.44, x, 0.248, -0.98);
    B(h, 'HeatShieldRailBot' + n, 'SteelDark', 0.006, 0.012, 0.44, x, 0.19, -0.98);
    for (let i = 0; i < 6; i++) B(h, 'HeatShieldPost' + n + (i + 1), 'SteelDark', 0.006, 0.046, 0.026, x, 0.219, hsZ(i) - 0.01);
  });
  B(h, 'HeatShieldTopL', 'SteelDark', 0.018, 0.006, 0.44, -0.036, 0.257, -0.98);
  B(h, 'HeatShieldTopR', 'SteelDark', 0.018, 0.006, 0.44, 0.036, 0.257, -0.98);
  for (let i = 0; i < 6; i++) B(h, 'HeatShieldBar' + (i + 1), 'SteelDark', 0.056, 0.006, 0.026, 0, 0.257, hsZ(i) - 0.04);

  // handguard (left hand) behind the bipod
  B(h, 'Handguard', 'Furniture', 0.12, 0.1, 0.32, 0, 0.13, -0.83);
  for (let i = 0; i < 3; i++) {
    const z = -0.74 - i * 0.08;
    B(h, 'HandguardSlotL' + (i + 1), 'Polymer', 0.004, 0.05, 0.04, -0.061, 0.125, z);
    B(h, 'HandguardSlotR' + (i + 1), 'Polymer', 0.004, 0.05, 0.04, 0.061, 0.125, z);
  }
  B(h, 'HandguardCapFront', 'SteelDark', 0.124, 0.104, 0.015, 0, 0.13, -0.99);
  B(h, 'PaintChip', 'Polymer', 0.002, 0.018, 0.03, 0.0605, 0.165, -0.67);

  // vertical foregrip (left hand, the SMG's hold), clamped under the handguard front ahead of the belt and
  // below the heat-shield cage: chamfered rail clamp, tapered slightly oval body, finger ridges, end cap
  B(h, 'ForegripClamp', 'SteelDark', 0.07, 0.022, 0.075, 0, 0.069, -0.9);
  [-1, 1].forEach((s) => B(h, 'ForegripClampChamfer' + (s < 0 ? 'L' : 'R'), 'SteelDark', 0.016, 0.016, 0.075, 0.033 * s, 0.059, -0.9, 0, 0, PI / 4));
  C(h, 'ForegripClampScrew', 'Steel', 0.007, 0.08, 0, 0.069, -0.88, 0, 0, PI / 2);
  C(h, 'ForegripBodyUpper', 'GripPolymer', 0.026, 0.08, 0, 0.018, -0.9).scale.set(1, 1, 1.1);
  C(h, 'ForegripBodyLower', 'GripPolymer', 0.0235, 0.08, 0, -0.055, -0.9).scale.set(1, 1, 1.1);
  [0.028, -0.008, -0.043, -0.075].forEach((y, i) => B(h, 'ForegripRidge' + (i + 1), 'GripPolymer', 0.034, 0.009, 0.008, 0, y, y > -0.015 ? -0.928 : -0.925));
  C(h, 'ForegripCap', 'Polymer', 0.027, 0.016, 0, -0.101, -0.9).scale.set(1, 1, 1.1);

  // gas system + front sight
  C(h, 'GasTube', 'SteelDark', 0.02, 0.3, 0, 0.13, -1.13, PI / 2);
  B(h, 'GasBlock', 'SteelDark', 0.06, 0.11, 0.07, 0, 0.165, -1.3);
  C(h, 'GasRegulator', 'Steel', 0.024, 0.03, 0, 0.13, -1.345, PI / 2);
  B(h, 'RegulatorLever', 'SteelDark', 0.008, 0.05, 0.012, 0.024, 0.11, -1.35, 0, 0, 0.4);
  B(h, 'FrontBase', 'SteelDark', 0.04, 0.04, 0.05, 0, 0.245, -1.36);
  B(h, 'FrontEarLeft', 'SteelDark', 0.008, 0.1, 0.03, -0.022, 0.31, -1.36);
  B(h, 'FrontEarRight', 'SteelDark', 0.008, 0.1, 0.03, 0.022, 0.31, -1.36);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.105, 0.012, 0, 0.3175, -1.36);

  // folded bipod (legs forward along the barrel)
  B(h, 'BipodYoke', 'SteelDark', 0.07, 0.06, 0.05, 0, 0.12, -1.01);
  C(h, 'BipodHinge', 'Steel', 0.008, 0.106, 0, 0.105, -1.02, 0, 0, PI / 2);
  [-1, 1].forEach((s) => {
    const n = s < 0 ? 'Left' : 'Right', x = 0.042 * s;
    B(h, 'BipodLeg' + n, 'Furniture', 0.018, 0.022, 0.26, x, 0.105, -1.15);
    C(h, 'BipodTube' + n, 'Steel', 0.008, 0.14, x, 0.105, -1.33, PI / 2);
    B(h, 'BipodFoot' + n, 'Polymer', 0.03, 0.03, 0.035, x, 0.1, -1.41);
    C(h, 'BipodLatch' + n, 'Steel', 0.006, 0.01, x + 0.011 * s, 0.105, -1.2, 0, 0, PI / 2);
  });
  B(h, 'BipodClip', 'SteelDark', 0.1, 0.012, 0.02, 0, 0.09, -1.38);

  // shaped polymer skeleton stock: neck, comb bar + cheek riser, angled toe bar,
  // diagonal strut (two triangular openings), slanted rear post, tan pad
  B(h, 'StockMount', 'SteelDark', 0.13, 0.18, 0.08, 0, 0.17, 0.16);
  B(h, 'StockNeck', 'Furniture', 0.1, 0.16, 0.12, 0, 0.17, 0.25);
  B(h, 'StockTopBar', 'Furniture', 0.09, 0.055, 0.6, 0, 0.225, 0.6, 0.02);
  B(h, 'CheekRiser', 'Furniture', 0.084, 0.03, 0.3, 0, 0.266, 0.66);
  B(h, 'CheekRiserRamp', 'Furniture', 0.084, 0.03, 0.09, 0, 0.256, 0.48, -0.35);
  B(h, 'StockToeBar', 'Furniture', 0.09, 0.05, 0.64, 0, -0.005, 0.6, 0.307);
  B(h, 'StockStrut', 'Furniture', 0.07, 0.035, 0.4, 0, 0.125, 0.6, -0.395);
  B(h, 'StockRearPost', 'Furniture', 0.1, 0.36, 0.08, 0, 0.07, 0.91, 0.08);
  B(h, 'ToeChamfer', 'Furniture', 0.1, 0.04, 0.06, 0, -0.105, 0.945, PI / 4);
  B(h, 'ButtPad', 'Accent', 0.112, 0.38, 0.045, 0, 0.07, 0.975);
  [0.0, 0.14].forEach((y, i) => B(h, 'PadGroove' + (i + 1), 'Leather', 0.114, 0.008, 0.04, 0, y, 0.975));
  C(h, 'SlingSwivel', 'Steel', 0.012, 0.012, 0.055, 0.0, 0.91, 0, 0, PI / 2);

  // Bolt = side charging handle (right), forward position
  const bo = G(root, 'Bolt', 0.079, 0.14, -0.54);
  B(bo, 'ChargeBase', 'SteelDark', 0.008, 0.02, 0.04, 0, 0, 0);
  C(bo, 'ChargeStem', 'SteelDark', 0.007, 0.04, 0.02, 0, 0, 0, 0, PI / 2);
  B(bo, 'ChargeKnob', 'Steel', 0.02, 0.03, 0.04, 0.045, 0, 0);

  // Mag = tan ammo box + short linked belt rising into the left feed tray
  const m = G(root, 'Mag');
  B(m, 'AmmoBox', 'Accent', 0.17, 0.29, 0.32, -0.02, -0.095, -0.4);
  B(m, 'AmmoLid', 'Furniture', 0.176, 0.02, 0.326, -0.02, 0.04, -0.4);
  [-0.3, -0.5].forEach((z, i) => {
    B(m, 'BoxRibR' + (i + 1), 'Leather', 0.004, 0.24, 0.012, 0.067, -0.11, z);
    B(m, 'BoxRibL' + (i + 1), 'Leather', 0.004, 0.24, 0.012, -0.107, -0.11, z);
  });
  B(m, 'BoxLatch', 'Steel', 0.006, 0.04, 0.03, 0.068, 0.0, -0.4);
  B(m, 'BoxStencil', 'Bone', 0.003, 0.05, 0.1, 0.067, -0.15, -0.4);
  B(m, 'BoxSkid', 'Furniture', 0.15, 0.012, 0.28, -0.02, -0.243, -0.4);
  B(m, 'BoxFeedMouth', 'SteelDark', 0.04, 0.03, 0.12, -0.09, 0.055, -0.33);
  const N = 7;
  for (let i = 0; i < N; i++) {
    const t = i / (N - 1), x = -0.095 - 0.055 * Math.sin(PI * t), y = 0.04 + 0.19 * t;
    const ang = Math.atan2(0.19, -0.055 * PI * Math.cos(PI * t)) - PI / 2;
    C(m, 'Round' + (i + 1) + 'Case', 'Brass', 0.0135, 0.1, x, y, -0.32, PI / 2);
    C(m, 'Round' + (i + 1) + 'Bullet', 'SteelDark', 0.009, 0.04, x, y, -0.39, PI / 2);
    B(m, 'Link' + (i + 1), 'Steel', 0.034, 0.034, 0.03, x, y, i % 2 ? -0.35 : -0.29, 0, 0, ang);
  }

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, 0.2, -1.6);
  X(root, 'LeftGrip', 0, -0.01, -0.9);
  X(root, 'EjectionPort', 0.08, 0.215, -0.28);
  return root;
}

export const KIT = { SMG, Shotgun, MG };
