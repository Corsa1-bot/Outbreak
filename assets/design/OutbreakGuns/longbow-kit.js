// Outbreak Models — Longbow (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (longbow-kit.js)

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

/* ---------------- LONGBOW ----------------
   Heavy bolt-action sniper. Origin = pistol-grip centre (raked).
   Bore y=0.17. Receiver z +0.02..-0.48, barrel to -1.82, brake to -2.0, butt pad to +0.9.
   Scope axis y=0.33, x=0: tops of RearSightOptic and FrontSightDot sit exactly on it. */
function Longbow(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x4f5a34 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.17, SY = 0.33;
  const root = G(null, 'Longbow');
  const h = G(root, 'Handle');

  // ---- Chassis receiver + rail
  C(h, 'ReceiverTube', 'SteelDark', 0.045, 0.5, 0, BY, -0.23, AX);
  B(h, 'Chassis', 'Polymer', 0.11, 0.07, 0.56, 0, 0.115, -0.24);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'ChassisBevel' + n, 'SteelDark', 0.008, 0.008, 0.54, s * 0.053, 0.148, -0.24);
    B(h, 'ChassisSeam' + n, 'SteelDark', 0.006, 0.006, 0.5, s * 0.056, 0.095, -0.24);
    [-0.45, -0.3, -0.05].forEach((z, i) => C(h, 'ChassisScrew' + n + (i + 1), i === 1 ? 'Accent' : 'Steel', 0.007, 0.006, s * 0.057, 0.12, z, 0, 0, AX));
  }
  B(h, 'ChassisChipA', 'Steel', 0.004, 0.012, 0.05, 0.0555, 0.148, -0.42);
  B(h, 'ChassisChipB', 'Steel', 0.004, 0.012, 0.03, -0.0555, 0.085, -0.12);
  C(h, 'RecoilLug', 'Steel', 0.05, 0.02, 0, BY, -0.47, AX);
  B(h, 'RailBase', 'SteelDark', 0.05, 0.015, 0.5, 0, 0.222, -0.24);
  for (let i = 0; i < 14; i++) B(h, 'RailRib' + (i + 1), 'Polymer', 0.056, 0.01, 0.014, 0, 0.234, -0.02 - i * 0.034);
  [-0.06, -0.24, -0.42].forEach((z, i) => C(h, 'RailScrew' + (i + 1), 'Accent', 0.006, 0.004, 0, 0.231, z + 0.017));
  B(h, 'BoltRaceway', 'Polymer', 0.004, 0.025, 0.16, 0.046, BY + 0.01, -0.1);
  B(h, 'EjectionPortRecess', 'Polymer', 0.004, 0.035, 0.11, 0.046, BY + 0.012, -0.3);
  C(h, 'BoltBody', 'Steel', 0.028, 0.11, 0.0, BY + 0.012, -0.3, AX);
  B(h, 'BoltShroud', 'SteelDark', 0.05, 0.05, 0.05, 0, BY, 0.045);
  C(h, 'CockingIndicator', 'ShellRed', 0.008, 0.012, 0, BY, 0.076, AX);
  B(h, 'BoltRelease', 'Steel', 0.006, 0.02, 0.03, -0.048, BY, -0.02);
  B(h, 'Safety', 'Steel', 0.012, 0.012, 0.03, 0.03, 0.21, 0.02);

  // ---- Barrel (fluted) + camo tape + brake
  C(h, 'BarrelShank', 'SteelDark', 0.036, 0.1, 0, BY, -0.53, AX);
  C(h, 'Barrel', 'SteelDark', 0.03, 1.24, 0, BY, -1.2, AX);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3;
    B(h, 'Flute' + (i + 1), 'Steel', 0.01, 0.004, 0.62, Math.sin(a) * 0.029, BY + Math.cos(a) * 0.029, -1.02, 0, 0, -a); }
  [['Cloth', -1.42], ['ClothDark', -1.45], ['Cloth', -1.48], ['ClothDark', -1.51]].forEach(([m, z], i) =>
    C(h, 'CamoWrap' + (i + 1), m, 0.033, 0.032, 0, BY, z, AX, 0, (i % 2 ? 0.04 : -0.04)));
  B(h, 'CamoTail', 'ClothDark', 0.006, 0.03, 0.02, 0.03, BY - 0.035, -1.53, 0.3);
  C(h, 'BrakeCollar', 'SteelDark', 0.036, 0.03, 0, BY, -1.835, AX);
  B(h, 'Brake', 'Steel', 0.08, 0.075, 0.18, 0, BY, -1.94);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    [-1.885, -1.93, -1.975].forEach((z, i) => B(h, 'BrakePort' + n + (i + 1), 'Polymer', 0.004, 0.055, 0.028, s * 0.0405, BY, z));
    B(h, 'BrakeBevel' + n, 'SteelDark', 0.006, 0.006, 0.18, s * 0.04, BY + 0.0375, -1.94);
  }
  B(h, 'BrakeTopSlot', 'Polymer', 0.04, 0.004, 0.02, 0, BY + 0.0385, -1.9);
  C(h, 'BrakeBore', 'Polymer', 0.018, 0.004, 0, BY, -2.0305, AX);
  C(h, 'BrakeLockScrew', 'Accent', 0.006, 0.006, 0, BY - 0.038, -1.87);
  B(h, 'BrakeChip', 'SteelDark', 0.02, 0.004, 0.03, 0.02, BY - 0.0375, -1.99);

  // ---- Fore-end (stock) + bipod + swivels
  B(h, 'ForeEnd', 'Furniture', 0.1, 0.08, 0.6, 0, 0.1, -0.78);
  B(h, 'ForeEndBevelL', 'GripPolymer', 0.006, 0.012, 0.58, -0.051, 0.13, -0.78);
  B(h, 'ForeEndBevelR', 'GripPolymer', 0.006, 0.012, 0.58, 0.051, 0.13, -0.78);
  for (const [n, s] of [['L', -1], ['R', 1]]) for (let i = 0; i < 4; i++) B(h, 'ForeEndVent' + n + (i + 1), 'Polymer', 0.004, 0.025, 0.06, s * 0.051, 0.1, -0.62 - i * 0.1);
  B(h, 'ForeEndRail', 'SteelDark', 0.04, 0.012, 0.25, 0, 0.054, -0.95);
  B(h, 'ForeEndChip', 'Steel', 0.004, 0.02, 0.04, 0.051, 0.07, -1.05);
  B(h, 'BipodClamp', 'SteelDark', 0.07, 0.035, 0.06, 0, 0.032, -1.0);
  C(h, 'BipodHinge', 'Steel', 0.007, 0.08, 0, 0.022, -1.0, 0, 0, AX);
  C(h, 'BipodTension', 'Accent', 0.01, 0.012, 0.041, 0.03, -1.0, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'BipodLeg' + n, 'Steel', 0.016, 0.016, 0.3, s * 0.025, 0.012, -0.84);
    B(h, 'BipodInner' + n, 'SteelDark', 0.012, 0.012, 0.12, s * 0.025, 0.012, -0.73);
    B(h, 'BipodCollar' + n, 'SteelDark', 0.02, 0.02, 0.02, s * 0.025, 0.012, -0.8);
    B(h, 'BipodFoot' + n, 'Polymer', 0.024, 0.024, 0.03, s * 0.025, 0.012, -0.665);
  }
  const swivel = (n, y, z) => {
    C(h, n + 'Stud', 'SteelDark', 0.008, 0.02, 0, y, z);
    const g = G(h, n + 'Loop', 0, y - 0.03, z);
    B(g, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
    B(g, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
    B(g, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
  };
  swivel('FrontSwivel', 0.05, -0.62);
  swivel('RearSwivel', -0.115, 0.6);
  B(h, 'SlingStub', 'ClothDark', 0.006, 0.08, 0.035, -0.012, -0.2, 0.62, 0.25);

  // ---- Trigger group + thumbhole grip
  B(h, 'GuardBottom', 'SteelDark', 0.024, 0.016, 0.15, 0, -0.025, -0.12);
  B(h, 'GuardFront', 'SteelDark', 0.024, 0.09, 0.016, 0, 0.025, -0.195);
  C(h, 'GuardCorner', 'SteelDark', 0.012, 0.024, 0, -0.02, -0.19, 0, 0, AX);
  B(h, 'Trigger', 'Accent', 0.012, 0.05, 0.014, 0, 0.025, -0.11, 0.25);
  S(h, 'TriggerTip', 'Accent', 0.008, 0, 0.0, -0.116);
  C(h, 'TriggerAdjust', 'Accent', 0.004, 0.006, 0, 0.06, -0.09, AX);
  B(h, 'MagWell', 'SteelDark', 0.08, 0.02, 0.14, 0, 0.075, -0.33);
  B(h, 'MagRelease', 'Steel', 0.03, 0.012, 0.015, 0, 0.062, -0.25);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'GripPolymer', 0.088, 0.28, 0.115);
  [0.04, -0.02, -0.08].forEach((y, i) => B(gg, 'FingerGroove' + (i + 1), 'Polymer', 0.08, 0.01, 0.008, 0, y, -0.059));
  B(gg, 'PalmSwellL', 'GripPolymer', 0.008, 0.12, 0.07, -0.047, -0.01, 0.01);
  B(gg, 'PalmSwellR', 'GripPolymer', 0.008, 0.12, 0.07, 0.047, -0.01, 0.01);
  B(gg, 'GripCap', 'Furniture', 0.092, 0.02, 0.12, 0, -0.15, 0);
  // Thumbhole: rear grip spine linking the grip base to the butt
  B(h, 'ThumbholeSpine', 'Furniture', 0.08, 0.05, 0.24, 0, -0.1, 0.18, -0.25);
  B(h, 'Wrist', 'Furniture', 0.08, 0.07, 0.2, 0, 0.13, 0.15);

  // ---- Butt with adjustable cheek riser, pad, monopod
  B(h, 'Butt', 'Furniture', 0.09, 0.26, 0.36, 0, 0.04, 0.64);
  B(h, 'ButtLowerLine', 'GripPolymer', 0.092, 0.006, 0.34, 0, -0.07, 0.64);
  B(h, 'ButtChipA', 'Steel', 0.004, 0.03, 0.04, 0.0455, 0.15, 0.78);
  B(h, 'ButtChipB', 'GripPolymer', 0.03, 0.004, 0.03, 0.02, -0.0905, 0.5);
  B(h, 'CheekRiser', 'Furniture', 0.07, 0.04, 0.24, 0, 0.21, 0.62);
  B(h, 'CheekPad', 'GripPolymer', 0.066, 0.008, 0.22, 0, 0.234, 0.62);
  for (const z of [0.54, 0.7]) {
    C(h, 'RiserPost' + (z < 0.6 ? 'F' : 'R'), 'Steel', 0.008, 0.03, 0, 0.18, z);
    C(h, 'RiserKnob' + (z < 0.6 ? 'F' : 'R'), 'Accent', 0.012, 0.012, 0.05, 0.18, z, 0, 0, AX);
  }
  B(h, 'PadAdjustPlate', 'SteelDark', 0.08, 0.2, 0.02, 0, 0.04, 0.83);
  C(h, 'PadAdjustScrew', 'Accent', 0.008, 0.01, 0, 0.04, 0.845, AX);
  B(h, 'ButtPad', 'Polymer', 0.09, 0.28, 0.05, 0, 0.04, 0.865);
  [-0.04, 0.04, 0.12].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.092, 0.01, 0.052, 0, y, 0.866));
  B(h, 'MonopodHousing', 'SteelDark', 0.04, 0.04, 0.06, 0, -0.1, 0.76);
  C(h, 'MonopodSpike', 'Steel', 0.012, 0.08, 0, -0.16, 0.76);
  C(h, 'MonopodWheel', 'Accent', 0.018, 0.012, 0, -0.13, 0.76);
  C(h, 'MonopodFoot', 'Polymer', 0.02, 0.012, 0, -0.205, 0.76);

  // ---- Scope: rings, tube, objective bell, turrets, eyepiece
  for (const [n, z] of [['Front', -0.37], ['Rear', -0.1]]) {
    B(h, 'RingBase' + n, 'SteelDark', 0.06, 0.03, 0.04, 0, 0.255, z);
    C(h, 'Ring' + n, 'SteelDark', 0.032, 0.035, 0, SY, z, AX);
    B(h, 'RingCap' + n, 'Steel', 0.05, 0.008, 0.035, 0, SY + 0.032, z);
    C(h, 'RingScrewL' + n, 'Accent', 0.005, 0.006, -0.026, SY + 0.03, z, 0, 0, AX);
    C(h, 'RingScrewR' + n, 'Accent', 0.005, 0.006, 0.026, SY + 0.03, z, 0, 0, AX);
    C(h, 'RingClampNut' + n, 'Steel', 0.009, 0.012, 0.034, 0.255, z, 0, 0, AX);
  }
  C(h, 'ScopeTube', 'Polymer', 0.026, 0.5, 0, SY, -0.24, AX);
  C(h, 'TurretSaddle', 'Polymer', 0.034, 0.08, 0, SY, -0.24, AX);
  C(h, 'ElevationBase', 'SteelDark', 0.022, 0.012, 0, SY + 0.04, -0.24);
  C(h, 'ElevationTurret', 'Polymer', 0.02, 0.025, 0, SY + 0.058, -0.24);
  C(h, 'ElevationCap', 'SteelDark', 0.021, 0.006, 0, SY + 0.073, -0.24);
  B(h, 'ElevationMark', 'Bone', 0.003, 0.012, 0.003, 0, SY + 0.058, -0.2195);
  C(h, 'WindageTurret', 'Polymer', 0.018, 0.03, 0.045, SY, -0.24, 0, 0, AX);
  C(h, 'WindageCap', 'SteelDark', 0.019, 0.006, 0.062, SY, -0.24, 0, 0, AX);
  C(h, 'ParallaxTurret', 'Polymer', 0.02, 0.03, -0.045, SY, -0.24, 0, 0, AX);
  C(h, 'ParallaxRing', 'SteelDark', 0.021, 0.006, -0.055, SY, -0.24, 0, 0, AX);
  C(h, 'ObjectiveTaper', 'Polymer', 0.034, 0.04, 0, SY, -0.51, AX);
  C(h, 'ObjectiveBell', 'Polymer', 0.044, 0.1, 0, SY, -0.58, AX);
  C(h, 'ObjectiveRing', 'SteelDark', 0.046, 0.012, 0, SY, -0.63, AX);
  C(h, 'Sunshade', 'Polymer', 0.045, 0.04, 0, SY, -0.655, AX);
  C(h, 'ObjectiveLens', 'Glass', 0.04, 0.004, 0, SY, -0.672, AX);
  S(h, 'FrontSightDot', 'Glow', 0.006, 0, SY - 0.006, -0.668);
  B(h, 'ScopeChip', 'Steel', 0.02, 0.004, 0.03, 0.02, SY + 0.044, -0.6);
  C(h, 'EyepieceTaper', 'Polymer', 0.03, 0.04, 0, SY, 0.03, AX);
  C(h, 'MagnificationRing', 'SteelDark', 0.034, 0.04, 0, SY, 0.07, AX);
  B(h, 'MagThrowLever', 'SteelDark', 0.01, 0.012, 0.02, 0.035, SY + 0.008, 0.07);
  C(h, 'Eyepiece', 'Polymer', 0.036, 0.06, 0, SY, 0.12, AX);
  C(h, 'EyeCup', 'GripPolymer', 0.038, 0.035, 0, SY, 0.167, AX);
  C(h, 'EyepieceLens', 'Glass', 0.03, 0.004, 0, SY, 0.15, AX);
  B(h, 'RearSightOptic', 'Glass', 0.01, 0.01, 0.004, 0, SY - 0.005, 0.147);

  // ---- Bolt: handle + knob (right)
  const bo = G(root, 'Bolt');
  C(bo, 'BoltRoot', 'Steel', 0.024, 0.03, 0.03, BY + 0.012, -0.02, 0, 0, AX);
  B(bo, 'HandleArm', 'Steel', 0.08, 0.016, 0.016, 0.075, BY - 0.005, -0.015, 0, 0.15, -0.4);
  S(bo, 'Knob', 'SteelDark', 0.025, 0.115, BY - 0.025, -0.008);
  C(bo, 'KnobRingA', 'Polymer', 0.0255, 0.004, 0.115, BY - 0.025, -0.008, 0, 0, AX);
  C(bo, 'KnobRingB', 'Polymer', 0.0255, 0.004, 0.105, BY - 0.025, -0.008, 0, 0, AX);

  // ---- Mag: 5-round box
  const m = G(root, 'Mag', 0, 0.01, -0.33);
  B(m, 'MagBody', 'SteelDark', 0.07, 0.11, 0.13);
  B(m, 'RibL', 'Steel', 0.004, 0.08, 0.012, -0.036, -0.005, 0.02);
  B(m, 'RibR', 'Steel', 0.004, 0.08, 0.012, 0.036, -0.005, 0.02);
  B(m, 'FeedLipL', 'Steel', 0.006, 0.012, 0.1, -0.032, 0.058, 0.005);
  B(m, 'FeedLipR', 'Steel', 0.006, 0.012, 0.1, 0.032, 0.058, 0.005);
  C(m, 'TopRoundCase', 'Brass', 0.012, 0.09, 0, 0.065, 0.01, AX);
  C(m, 'TopRoundTip', 'Accent', 0.009, 0.035, 0, 0.065, -0.05, AX);
  B(m, 'BasePlate', 'Polymer', 0.08, 0.02, 0.14, 0, -0.065, 0);
  B(m, 'BaseLip', 'GripPolymer', 0.07, 0.008, 0.016, 0, -0.06, -0.072);
  B(m, 'BaseChip', 'Steel', 0.03, 0.004, 0.02, 0.01, -0.0755, 0.04);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -2.031);
  X(root, 'LeftGrip', 0, 0.05, -0.62);
  X(root, 'EjectionPort', 0.05, BY + 0.012, -0.3);
  return root;
}

export const KIT = { Longbow };
