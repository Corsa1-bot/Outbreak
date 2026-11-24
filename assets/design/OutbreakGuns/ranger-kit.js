// Outbreak Models — Ranger wall-buy (semi-auto marksman rifle). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (ranger-kit.js)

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

/* ---------------- RANGER ----------------
   Semi-auto marksman rifle. Origin = pistol-grip centre (raked).
   Bore y=0.18. Receiver z -0.52..-0.04, barrel to -1.68, flash hider to -1.78, butt pad to +0.69.
   Sight line y=0.285 (top of rear peep ring = top of front post). */
function Ranger(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x8a6a46 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.18;
  const root = G(null, 'Ranger');
  const h = G(root, 'Handle');

  // ---- Barrel, gas system, flash hider, front sight
  C(h, 'Barrel', 'SteelDark', 0.028, 1.16, 0, BY, -1.1, AX);
  C(h, 'ChamberShoulder', 'SteelDark', 0.038, 0.08, 0, BY, -0.56, AX);
  C(h, 'GasCylinder', 'SteelDark', 0.02, 0.4, 0, 0.125, -1.32, AX);
  C(h, 'GasLockNut', 'Steel', 0.024, 0.03, 0, 0.125, -1.135, AX);
  B(h, 'GasBlock', 'Steel', 0.075, 0.11, 0.06, 0, 0.16, -1.52);
  B(h, 'GasBlockSeam', 'SteelDark', 0.079, 0.006, 0.062, 0, 0.145, -1.52);
  C(h, 'GasPlug', 'SteelDark', 0.017, 0.02, 0, 0.125, -1.558, AX);
  C(h, 'GasBlockPin', 'SteelDark', 0.006, 0.08, 0, 0.19, -1.52, 0, 0, AX);
  B(h, 'FrontSightBase', 'Steel', 0.05, 0.03, 0.05, 0, 0.23, -1.52);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.04, 0.012, 0, 0.265, -1.52);
  B(h, 'FrontSightHoodL', 'Steel', 0.008, 0.055, 0.04, -0.022, 0.2675, -1.52);
  B(h, 'FrontSightHoodR', 'Steel', 0.008, 0.055, 0.04, 0.022, 0.2675, -1.52);
  B(h, 'FrontSightHoodTop', 'Steel', 0.052, 0.008, 0.04, 0, 0.297, -1.52);
  C(h, 'FlashHider', 'Steel', 0.034, 0.1, 0, BY, -1.73, AX);
  C(h, 'FlashHiderCollar', 'SteelDark', 0.036, 0.015, 0, BY, -1.69, AX);
  C(h, 'FlashHiderBore', 'Polymer', 0.02, 0.004, 0, BY, -1.7805, AX);
  for (let i = 0; i < 4; i++) {
    const a = PI / 4 + i * PI / 2;
    B(h, 'FlashSlot' + (i + 1), 'Polymer', 0.01, 0.006, 0.065, Math.sin(a) * 0.033, BY + Math.cos(a) * 0.033, -1.742, 0, 0, -a);
  }

  // ---- Receiver (Steel, lighter than barrel)
  B(h, 'Receiver', 'Steel', 0.1, 0.1, 0.48, 0, BY, -0.28);
  B(h, 'ReceiverHeel', 'Steel', 0.08, 0.05, 0.12, 0, 0.19, 0.0);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'SteelDark', 0.008, 0.008, 0.46, s * 0.048, 0.228, -0.28);
    B(h, 'StockSeam' + n, 'SteelDark', 0.006, 0.006, 0.5, s * 0.061, 0.152, -0.28);
    C(h, 'ReceiverScrewA' + n, 'SteelDark', 0.007, 0.006, s * 0.052, 0.2, -0.47, 0, 0, AX);
    C(h, 'ReceiverScrewB' + n, 'SteelDark', 0.007, 0.006, s * 0.052, 0.2, -0.12, 0, 0, AX);
    B(h, 'ClipGuide' + n, 'Steel', 0.012, 0.025, 0.04, s * 0.03, 0.242, -0.44);
  }
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.05, 0.13, 0.051, 0.195, -0.3);
  B(h, 'BoltFace', 'Steel', 0.005, 0.03, 0.04, 0.052, 0.195, -0.25);
  B(h, 'OpRod', 'SteelDark', 0.014, 0.02, 0.5, 0.058, 0.152, -0.56);
  B(h, 'OpRodGuide', 'Steel', 0.018, 0.028, 0.03, 0.058, 0.152, -0.8);
  // Rear peep sight on the receiver bridge
  B(h, 'RearSightBase', 'Steel', 0.06, 0.03, 0.06, 0, 0.245, -0.1);
  B(h, 'RearSightWingL', 'Steel', 0.008, 0.05, 0.05, -0.034, 0.262, -0.1);
  B(h, 'RearSightWingR', 'Steel', 0.008, 0.05, 0.05, 0.034, 0.262, -0.1);
  B(h, 'RearSightDrumTop', 'SteelDark', 0.04, 0.008, 0.02, 0, 0.281, -0.1);
  B(h, 'RearSightDrumBottom', 'SteelDark', 0.04, 0.008, 0.02, 0, 0.249, -0.1);
  B(h, 'RearSightDrumLeft', 'SteelDark', 0.008, 0.04, 0.02, -0.016, 0.265, -0.1);
  B(h, 'RearSightDrumRight', 'SteelDark', 0.008, 0.04, 0.02, 0.016, 0.265, -0.1);
  B(h, 'RearSightAperture', 'Polymer', 0.024, 0.024, 0.004, 0, 0.265, -0.1);
  C(h, 'WindageKnob', 'SteelDark', 0.018, 0.014, 0.047, 0.245, -0.1, 0, 0, AX);
  B(h, 'WindageMark', 'Steel', 0.004, 0.012, 0.004, 0.055, 0.258, -0.1);
  C(h, 'ElevationKnob', 'SteelDark', 0.02, 0.014, -0.047, 0.245, -0.1, 0, 0, AX);
  B(h, 'ElevationMark', 'Steel', 0.004, 0.012, 0.004, -0.055, 0.26, -0.1);

  // ---- One-piece walnut stock
  B(h, 'ForeStock', 'Furniture', 0.12, 0.12, 0.5, 0, 0.09, -0.28);
  B(h, 'ForeStockBevelL', 'Wood', 0.006, 0.012, 0.48, -0.061, 0.04, -0.28);
  B(h, 'ForeStockBevelR', 'Wood', 0.006, 0.012, 0.48, 0.061, 0.04, -0.28);
  B(h, 'Forend', 'Furniture', 0.1, 0.08, 0.6, 0, 0.12, -0.82);
  B(h, 'ForendBottomBevel', 'Wood', 0.06, 0.006, 0.56, 0, 0.078, -0.82);
  B(h, 'UpperHandguard', 'Furniture', 0.085, 0.045, 0.5, 0, 0.215, -0.84);
  B(h, 'HandguardFerrule', 'Steel', 0.09, 0.055, 0.02, 0, 0.212, -0.585);
  for (const [n, s] of [['L', -1], ['R', 1]])
    for (let i = 0; i < 5; i++) B(h, 'VentSlot' + n + (i + 1), 'Polymer', 0.004, 0.014, 0.045, s * 0.043, 0.217, -0.66 - i * 0.09);
  B(h, 'FrontBand', 'Steel', 0.11, 0.165, 0.03, 0, 0.155, -1.125);
  C(h, 'FrontBandScrew', 'SteelDark', 0.007, 0.006, 0.056, 0.12, -1.125, 0, 0, AX);
  B(h, 'Wrist', 'Furniture', 0.09, 0.11, 0.26, 0, 0.12, 0.09);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.09, 0.28, 0.12);
  B(gg, 'CheckerL', 'Wood', 0.006, 0.15, 0.08, -0.047, -0.01, 0.005);
  B(gg, 'CheckerR', 'Wood', 0.006, 0.15, 0.08, 0.047, -0.01, 0.005);
  B(gg, 'CheckerFront', 'Wood', 0.05, 0.12, 0.006, 0, -0.02, -0.061);
  B(gg, 'GripCap', 'SteelDark', 0.094, 0.018, 0.124, 0, -0.149, 0);
  const bt = G(h, 'Buttstock', 0, 0.03, 0.43, -0.06);
  B(bt, 'Butt', 'Furniture', 0.12, 0.26, 0.46);
  B(bt, 'Comb', 'Furniture', 0.1, 0.03, 0.4, 0, 0.14, 0.01);
  B(bt, 'CombBevel', 'Wood', 0.05, 0.006, 0.38, 0, 0.157, 0.01);
  B(bt, 'CheekSwell', 'Furniture', 0.02, 0.09, 0.22, -0.067, 0.07, -0.02);
  B(bt, 'ToeBevel', 'Wood', 0.06, 0.006, 0.42, 0, -0.131, 0.01);
  C(bt, 'StockDisc', 'Accent', 0.022, 0.004, 0.062, 0, -0.02, 0, 0, AX);
  B(bt, 'WornChipA', 'Wood', 0.006, 0.04, 0.07, 0.061, -0.08, 0.1);
  B(bt, 'WornChipB', 'Wood', 0.03, 0.02, 0.03, -0.045, 0.125, 0.2, 0, 0, 0.3);
  B(bt, 'ButtPad', 'Polymer', 0.125, 0.27, 0.03, 0, 0, 0.245);
  B(bt, 'ButtPadSpacer', 'SteelDark', 0.122, 0.264, 0.006, 0, 0, 0.228);
  B(bt, 'ButtPlate', 'Steel', 0.09, 0.2, 0.006, 0, 0, 0.262);
  B(bt, 'TrapDoor', 'SteelDark', 0.06, 0.08, 0.006, 0, -0.02, 0.266);
  C(bt, 'TrapHinge', 'Steel', 0.005, 0.05, 0, 0.022, 0.268, 0, 0, AX);
  B(bt, 'TrapLatch', 'Steel', 0.016, 0.008, 0.006, 0, -0.064, 0.268);
  C(bt, 'PadScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.075, 0.266, AX);
  C(bt, 'PadScrewBottom', 'SteelDark', 0.007, 0.004, 0, -0.085, 0.266, AX);

  // ---- Trigger group
  B(h, 'TriggerHousing', 'SteelDark', 0.05, 0.01, 0.2, 0, 0.026, -0.12);
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.014, 0.15, 0, -0.045, -0.12);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.075, 0.016, 0, -0.01, -0.195);
  C(h, 'GuardCorner', 'SteelDark', 0.011, 0.022, 0, -0.042, -0.19, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.014, 0.04, 0, -0.05, -0.04, -0.3);
  C(h, 'GuardPin', 'Steel', 0.005, 0.028, 0, 0.0, -0.19, 0, 0, AX);
  B(h, 'Trigger', 'Accent', 0.012, 0.05, 0.014, 0, -0.0, -0.115, 0.25);
  S(h, 'TriggerTip', 'Accent', 0.008, 0, -0.024, -0.121);
  B(h, 'SafetyLever', 'SteelDark', 0.012, 0.035, 0.012, 0, 0.0, -0.178);
  B(h, 'SafetyPad', 'Steel', 0.02, 0.012, 0.016, 0, -0.018, -0.172);
  B(h, 'MagWell', 'SteelDark', 0.09, 0.012, 0.155, 0, 0.026, -0.27);
  B(h, 'MagCatch', 'Steel', 0.03, 0.02, 0.012, 0, 0.018, -0.2);

  // ---- Sling swivels + slack canvas sling (left side)
  const swivel = (n, x, y, z) => {
    C(h, n + 'Stud', 'SteelDark', 0.008, 0.02, x, y, z);
    const g = G(h, n + 'Loop', x, y - 0.03, z);
    B(g, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
    B(g, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
    B(g, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
  };
  swivel('FrontSwivel', 0, 0.067, -1.125);
  swivel('RearSwivel', 0, -0.125, 0.47);
  const P0 = [0.035, -1.125], P1 = [-0.16, 0.47], sag = 0.2, N = 6, sx = -0.03;
  const pt = (t) => [P0[0] + (P1[0] - P0[0]) * t - sag * 4 * t * (1 - t), P0[1] + (P1[1] - P0[1]) * t];
  for (let i = 0; i < N; i++) {
    const [y0, z0] = pt(i / N), [y1, z1] = pt((i + 1) / N);
    const dy = y1 - y0, dz = z1 - z0, len = Math.hypot(dy, dz) + 0.01;
    B(h, 'Sling' + (i + 1), 'Cloth', 0.006, 0.04, len, sx, (y0 + y1) / 2, (z0 + z1) / 2, Math.atan2(-dy / len, dz / len));
  }
  const [by, bz] = pt(0.2), [ky, kz] = pt(0.75);
  B(h, 'SlingBuckle', 'Steel', 0.01, 0.048, 0.02, sx, by, bz);
  B(h, 'SlingKeeper', 'ClothDark', 0.01, 0.048, 0.025, sx, ky, kz);
  B(h, 'SlingLoopFront', 'Cloth', 0.006, 0.04, 0.03, -0.015, 0.035, -1.125, 0, 0, 0.6);
  B(h, 'SlingLoopRear', 'Cloth', 0.006, 0.04, 0.03, -0.015, -0.158, 0.47, 0, 0, -0.6);

  // ---- Bolt (op-rod charging handle, right side)
  const bo = G(root, 'Bolt');
  B(bo, 'OpRodTail', 'SteelDark', 0.016, 0.022, 0.08, 0.06, 0.16, -0.29);
  B(bo, 'HandleStem', 'Steel', 0.03, 0.026, 0.035, 0.078, 0.162, -0.3);
  C(bo, 'HandleKnob', 'Steel', 0.016, 0.03, 0.1, 0.164, -0.3, 0, 0, AX);
  C(bo, 'KnobRidge1', 'SteelDark', 0.0175, 0.004, 0.094, 0.164, -0.3, 0, 0, AX);
  C(bo, 'KnobRidge2', 'SteelDark', 0.0175, 0.004, 0.106, 0.164, -0.3, 0, 0, AX);

  // ---- Mag (10-round box)
  const m = G(root, 'Mag', 0, 0.01, -0.27);
  B(m, 'MagBody', 'SteelDark', 0.07, 0.22, 0.13);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(m, 'RibFront' + n, 'Steel', 0.004, 0.15, 0.012, s * 0.036, -0.02, -0.03);
    B(m, 'RibRear' + n, 'Steel', 0.004, 0.15, 0.012, s * 0.036, -0.02, 0.03);
  }
  B(m, 'Follower', 'Polymer', 0.05, 0.012, 0.11, 0, 0.112, 0);
  B(m, 'FeedLipL', 'Steel', 0.006, 0.012, 0.09, -0.032, 0.115, 0.005);
  B(m, 'FeedLipR', 'Steel', 0.006, 0.012, 0.09, 0.032, 0.115, 0.005);
  B(m, 'BasePlate', 'Steel', 0.085, 0.02, 0.15, 0, -0.12, 0);
  B(m, 'BaseLip', 'SteelDark', 0.075, 0.008, 0.02, 0, -0.112, -0.072);
  C(m, 'BaseDetent', 'SteelDark', 0.008, 0.004, 0, -0.131, 0.02);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.78);
  X(root, 'LeftGrip', 0, 0.06, -0.55);
  X(root, 'EjectionPort', 0.06, 0.195, -0.3);
  return root;
}

export const KIT = { Ranger };
