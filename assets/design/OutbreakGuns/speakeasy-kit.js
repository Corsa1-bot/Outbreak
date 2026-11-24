// Outbreak Models — Speakeasy wall-buy (1920s drum SMG). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (speakeasy-kit.js)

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

/* ---------------- SPEAKEASY ----------------
   1920s drum-fed SMG. Origin = pistol-grip centre (raked).
   Bore y=0.16. Receiver z -0.50..0.0 (+ round nose to -0.57), fins/barrel to -1.08, compensator to -1.25, butt plate to +0.69.
   Sight line y=0.255 (top of rear notch posts = top of front blade). */
function Speakeasy(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x8a5a36 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.16, SL = 0.255;
  const root = G(null, 'Speakeasy');
  const h = G(root, 'Handle');

  // ---- Receiver (Steel, lighter than the barrel)
  B(h, 'Receiver', 'Steel', 0.11, 0.12, 0.5, 0, BY, -0.25);
  C(h, 'ReceiverNose', 'Steel', 0.055, 0.08, 0, BY, -0.53, AX);
  C(h, 'NoseRing', 'SteelDark', 0.057, 0.012, 0, BY, -0.5, AX);
  B(h, 'TriggerFrame', 'SteelDark', 0.1, 0.06, 0.32, 0, 0.07, -0.16);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'SteelDark', 0.008, 0.008, 0.48, s * 0.053, 0.218, -0.25);
    B(h, 'FrameSeam' + n, 'SteelDark', 0.006, 0.006, 0.34, s * 0.056, 0.1, -0.16);
  }
  B(h, 'BoltSlot', 'Polymer', 0.016, 0.004, 0.22, 0, 0.2215, -0.24);
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.045, 0.1, 0.0555, 0.178, -0.28);
  B(h, 'BoltFace', 'Steel', 0.004, 0.03, 0.04, 0.056, 0.178, -0.25);
  B(h, 'PortEdgeTop', 'SteelDark', 0.006, 0.006, 0.11, 0.057, 0.203, -0.28);
  // Left side plate with screws, selector + safety
  B(h, 'SidePlate', 'Steel', 0.006, 0.08, 0.22, -0.058, 0.165, -0.2);
  B(h, 'SidePlateSeamFront', 'SteelDark', 0.008, 0.08, 0.006, -0.059, 0.165, -0.31);
  B(h, 'SidePlateSeamRear', 'SteelDark', 0.008, 0.08, 0.006, -0.059, 0.165, -0.09);
  [-0.28, -0.2, -0.12].forEach((z, i) => C(h, 'PlateScrew' + (i + 1), 'SteelDark', 0.008, 0.006, -0.062, 0.19, z, 0, 0, AX));
  C(h, 'SelectorPivot', 'Steel', 0.013, 0.008, -0.054, 0.075, -0.15, 0, 0, AX);
  B(h, 'SelectorLever', 'Steel', 0.006, 0.014, 0.05, -0.059, 0.082, -0.172, 0.3);
  B(h, 'SelectorMarkFull', 'Bone', 0.003, 0.006, 0.014, -0.0515, 0.1, -0.2);
  B(h, 'SelectorMarkSingle', 'Bone', 0.003, 0.006, 0.014, -0.0515, 0.052, -0.2);
  C(h, 'SafetyPivot', 'Steel', 0.013, 0.008, -0.054, 0.075, -0.04, 0, 0, AX);
  B(h, 'SafetyLever', 'Steel', 0.006, 0.014, 0.05, -0.059, 0.082, -0.018, -0.3);
  // Takedown latch at the back
  B(h, 'TakedownLatch', 'Steel', 0.05, 0.03, 0.02, 0, 0.075, 0.008);
  C(h, 'TakedownButton', 'SteelDark', 0.012, 0.012, 0, 0.075, 0.022, AX);
  // Ladder rear sight
  B(h, 'RearSightBase', 'Steel', 0.05, 0.012, 0.07, 0, 0.226, -0.06);
  C(h, 'RearSightHinge', 'SteelDark', 0.006, 0.056, 0, 0.234, -0.09, 0, 0, AX);
  B(h, 'RearSightLadderL', 'Steel', 0.006, 0.01, 0.07, -0.022, 0.236, -0.06, -0.12);
  B(h, 'RearSightLadderR', 'Steel', 0.006, 0.01, 0.07, 0.022, 0.236, -0.06, -0.12);
  B(h, 'RearSightSlider', 'SteelDark', 0.05, 0.008, 0.012, 0, 0.237, -0.06);
  C(h, 'RearSightWindageScrew', 'SteelDark', 0.005, 0.01, 0.03, 0.24, -0.03, 0, 0, AX);
  B(h, 'RearSightBar', 'SteelDark', 0.05, 0.01, 0.012, 0, 0.24, -0.03);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.014, 0.012, -0.012, SL - 0.007, -0.03);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.014, 0.012, 0.012, SL - 0.007, -0.03);

  // ---- Finned barrel + boxy compensator
  C(h, 'Barrel', 'SteelDark', 0.024, 0.51, 0, BY, -0.825, AX);
  for (let i = 0; i < 9; i++) C(h, 'Fin' + (i + 1), 'SteelDark', 0.046, 0.012, 0, BY, -0.62 - i * 0.045, AX);
  C(h, 'FinCollar', 'Steel', 0.036, 0.02, 0, BY, -0.59, AX);
  C(h, 'CompCollar', 'Steel', 0.036, 0.02, 0, BY, -1.075, AX);
  B(h, 'Compensator', 'Steel', 0.065, 0.07, 0.17, 0, BY, -1.165);
  B(h, 'CompBevelL', 'SteelDark', 0.006, 0.006, 0.17, -0.033, 0.193, -1.165);
  B(h, 'CompBevelR', 'SteelDark', 0.006, 0.006, 0.17, 0.033, 0.193, -1.165);
  [-1.1, -1.125, -1.15, -1.175].forEach((z, i) => B(h, 'CompSlot' + (i + 1), 'Polymer', 0.044, 0.004, 0.01, 0, 0.1955, z));
  B(h, 'CompSideVentL', 'Polymer', 0.004, 0.03, 0.08, -0.033, BY, -1.15);
  B(h, 'CompSideVentR', 'Polymer', 0.004, 0.03, 0.08, 0.033, BY, -1.15);
  C(h, 'CompBore', 'Polymer', 0.016, 0.004, 0, BY, -1.2505, AX);
  C(h, 'CompPin', 'SteelDark', 0.005, 0.07, 0, 0.135, -1.09, 0, 0, AX);
  B(h, 'FrontSightBase', 'Steel', 0.03, 0.02, 0.035, 0, 0.205, -1.215);
  B(h, 'FrontSightBlade', 'SteelDark', 0.016, 0.04, 0.025, 0, SL - 0.02, -1.215);

  // ---- Vertical walnut foregrip (4 finger grooves)
  B(h, 'ForegripMount', 'SteelDark', 0.06, 0.03, 0.1, 0, 0.095, -0.55);
  C(h, 'ForegripMountScrew', 'Steel', 0.006, 0.066, 0, 0.095, -0.55, 0, 0, AX);
  const fg = G(h, 'Foregrip', 0, -0.045, -0.55);
  B(fg, 'ForegripBody', 'Furniture', 0.075, 0.25, 0.085);
  B(fg, 'ForegripCap', 'SteelDark', 0.07, 0.015, 0.08, 0, 0.12, 0);
  [0.075, 0.02, -0.035, -0.09].forEach((y, i) => B(fg, 'FingerGroove' + (i + 1), 'Wood', 0.068, 0.012, 0.008, 0, y, -0.044));
  [0.0475, -0.0075, -0.0625].forEach((y, i) => B(fg, 'FingerRidge' + (i + 1), 'Furniture', 0.072, 0.022, 0.012, 0, y, -0.046));
  C(fg, 'ForegripKnob', 'Furniture', 0.046, 0.035, 0, -0.135, 0.004);
  C(fg, 'ForegripNut', 'SteelDark', 0.012, 0.006, 0, -0.155, 0.004);
  B(fg, 'ForegripWear', 'Wood', 0.004, 0.08, 0.04, 0.038, -0.02, 0.01);

  // ---- Trigger group + pistol grip (finger grooves)
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.014, 0.11, 0, -0.035, -0.1);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.075, 0.016, 0, 0.0, -0.152);
  C(h, 'GuardCorner', 'SteelDark', 0.011, 0.022, 0, -0.032, -0.148, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.014, 0.03, 0, -0.04, -0.05, -0.3);
  B(h, 'Trigger', 'Accent', 0.012, 0.05, 0.014, 0, 0.015, -0.105, 0.25);
  S(h, 'TriggerTip', 'Accent', 0.008, 0, -0.009, -0.111);
  C(h, 'TriggerPin', 'Steel', 0.005, 0.104, 0, 0.07, -0.1, 0, 0, AX);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.09, 0.28, 0.12);
  [0.04, -0.025, -0.09].forEach((y, i) => B(gg, 'GripGroove' + (i + 1), 'Wood', 0.08, 0.01, 0.008, 0, y, -0.061));
  [0.0075, -0.0575].forEach((y, i) => B(gg, 'GripRidge' + (i + 1), 'Furniture', 0.085, 0.022, 0.012, 0, y, -0.063));
  B(gg, 'CheckerL', 'Wood', 0.006, 0.14, 0.08, -0.047, -0.01, 0.008);
  B(gg, 'CheckerR', 'Wood', 0.006, 0.14, 0.08, 0.047, -0.01, 0.008);
  C(gg, 'GripScrew', 'Steel', 0.008, 0.1, 0, 0.02, 0.01, 0, 0, AX);
  B(gg, 'GripCap', 'SteelDark', 0.094, 0.016, 0.124, 0, -0.148, 0);

  // ---- Detachable walnut butt stock
  B(h, 'StockMount', 'SteelDark', 0.07, 0.07, 0.04, 0, 0.15, 0.02);
  B(h, 'StockMountLatch', 'Steel', 0.02, 0.02, 0.025, 0, 0.115, 0.03);
  B(h, 'StockWrist', 'Furniture', 0.08, 0.085, 0.27, 0, 0.14, 0.17, 0.12);
  B(h, 'StockBelly', 'Furniture', 0.072, 0.06, 0.32, 0, 0.04, 0.3, 0.5);
  B(h, 'StockButt', 'Furniture', 0.085, 0.22, 0.3, 0, 0.06, 0.52);
  B(h, 'CombBevel', 'Wood', 0.04, 0.006, 0.28, 0, 0.172, 0.52);
  B(h, 'ToeBevel', 'Wood', 0.04, 0.006, 0.24, 0, -0.052, 0.55);
  C(h, 'Escutcheon', 'Accent', 0.016, 0.004, 0.0435, 0.08, 0.48, 0, 0, AX);
  B(h, 'WornChipA', 'Wood', 0.004, 0.04, 0.07, 0.0435, 0.12, 0.6);
  B(h, 'WornChipB', 'Wood', 0.025, 0.02, 0.025, -0.035, 0.165, 0.64, 0, 0, 0.3);
  B(h, 'ButtPlate', 'Steel', 0.09, 0.23, 0.02, 0, 0.06, 0.68);
  C(h, 'ButtScrewTop', 'SteelDark', 0.006, 0.004, 0, 0.14, 0.692, AX);
  C(h, 'ButtScrewBottom', 'SteelDark', 0.006, 0.004, 0, -0.02, 0.692, AX);

  // ---- Sling swivels
  const swivel = (n, x, y, z) => {
    C(h, n + 'Stud', 'SteelDark', 0.008, 0.02, x, y, z);
    const g = G(h, n + 'Loop', x, y - 0.03, z);
    B(g, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
    B(g, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
    B(g, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
  };
  swivel('FrontSwivel', 0, 0.125, -1.02);
  swivel('RearSwivel', 0, -0.06, 0.55);

  // ---- Bolt: round cocking knob in the top slot, on the receiver's right edge (review E2: on the centre line
  // it sat on the sight line between the notch and the blade and hid the blade in ADS)
  const bo = G(root, 'Bolt');
  C(bo, 'KnobStem', 'SteelDark', 0.008, 0.02, 0.045, 0.228, -0.33);
  S(bo, 'Knob', 'Steel', 0.018, 0.045, 0.242, -0.33);
  C(bo, 'KnobRing', 'SteelDark', 0.0185, 0.006, 0.045, 0.242, -0.33);
  C(bo, 'KnobCap', 'SteelDark', 0.008, 0.004, 0.045, 0.2595, -0.33);

  // ---- Mag: 50-round drum (axis along X)
  const DZ = -0.29, DY = -0.15, R = 0.155;
  const m = G(root, 'Mag', 0, DY, DZ);
  C(m, 'DrumBody', 'SteelDark', R, 0.1, 0, 0, 0, 0, 0, AX);
  C(m, 'DrumRimBand', 'Steel', R + 0.003, 0.03, 0, 0, 0, 0, 0, AX);
  C(m, 'DrumFaceR', 'Steel', R - 0.012, 0.004, 0.051, 0, 0, 0, 0, AX);
  C(m, 'DrumFaceL', 'Steel', R - 0.012, 0.004, -0.051, 0, 0, 0, 0, AX);
  C(m, 'DrumHubL', 'SteelDark', 0.03, 0.01, -0.056, 0, 0, 0, 0, AX);
  C(m, 'WindingKeyBase', 'Accent', 0.032, 0.02, 0.063, 0, 0, 0, 0, AX);
  B(m, 'WindingKeyWings', 'Accent', 0.014, 0.018, 0.075, 0.08, 0, 0);
  const arm = G(m, 'WindingArm', 0.056, 0, 0, -0.7);
  B(arm, 'Arm', 'SteelDark', 0.006, 0.012, 0.1, 0, 0, -0.07);
  C(arm, 'ArmTip', 'Steel', 0.009, 0.01, 0.003, 0, -0.12, 0, 0, AX);
  for (let i = 0; i < 8; i++) {
    const a = i * PI / 4 + PI / 8;
    C(m, 'Rivet' + (i + 1), 'SteelDark', 0.007, 0.008, 0.054, Math.cos(a) * (R - 0.025), Math.sin(a) * (R - 0.025), 0, 0, AX);
  }
  B(m, 'FeedTower', 'SteelDark', 0.06, 0.12, 0.08, 0, 0.19, 0);
  B(m, 'TowerRibL', 'Steel', 0.004, 0.08, 0.05, -0.032, 0.17, 0);
  B(m, 'TowerRibR', 'Steel', 0.004, 0.08, 0.05, 0.032, 0.17, 0);
  B(m, 'FeedLips', 'Steel', 0.05, 0.01, 0.07, 0, 0.252, 0);
  B(m, 'Follower', 'Polymer', 0.04, 0.006, 0.06, 0, 0.258, 0);
  B(m, 'DrumLatch', 'Steel', 0.064, 0.016, 0.02, 0, 0.14, 0.05);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.251);
  X(root, 'LeftGrip', 0, -0.05, -0.55);
  X(root, 'EjectionPort', 0.062, 0.178, -0.28);
  return root;
}

export const KIT = { Speakeasy };
