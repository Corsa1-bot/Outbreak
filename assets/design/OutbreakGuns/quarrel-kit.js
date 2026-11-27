// Outbreak Armoury II base: palette + tools shared by every kit in this project. 1 unit = 1 stud, Y up, forward = -Z.
const PAL = {
  Skin: [0x6c7862, 0.9, 0], Cloth: [0x69665a, 1, 0], ClothDark: [0x393a33, 1, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], SteelWorn: [0x9a9c9e, 0.35, 0.55],
  Polymer: [0x2a2b29, 0.75, 0], GripPolymer: [0x3e4042, 0.8, 0], Furniture: [0x4a5236, 0.75, 0], Accent: [0xb88e40, 0.45, 0.5],
  Wood: [0x6e5038, 0.8, 0], WoodLight: [0x8a6a46, 0.75, 0], WoodDark: [0x4a3424, 0.85, 0],
  Glass: [0x1b2632, 0.08, 0.3], MagPolymer: [0x5a4a32, 0.35, 0], Brass: [0xb88e40, 0.35, 0.6], Glow: [0xffd27a, 0.5, 0],
  Rubber: [0x1b1b1c, 0.95, 0], Paracord: [0x4d5a3a, 1, 0], Tape: [0x1f1f1f, 0.9, 0], Hazard: [0xd9b21b, 0.6, 0],
  RedPaint: [0x9a1e18, 0.5, 0.1], Orange: [0xd8661c, 0.55, 0], Blood: [0x3a1110, 0.55, 0],
  BladeSteel: [0xaeb4ba, 0.22, 0.9], BladeEdge: [0xe4e8ec, 0.12, 0.95], Hamon: [0xd2d6d8, 0.4, 0.7],
  Ito: [0x1d2230, 0.9, 0], Same: [0xe3dcc6, 0.7, 0], Lacquer: [0x1c1312, 0.25, 0.1], Gold: [0xc49a3a, 0.3, 0.8],
  Silver: [0xc8ccd0, 0.25, 0.85],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass' || n === 'MagPolymer') { o.transparent = true; o.opacity = n === 'Glass' ? 0.45 : 0.6; }
      if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 0.8; }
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
const RAKE = -0.26; // pistol-grip rake about X, same as our Pistol

// ─── QUARREL: compound hunting crossbow, exploding bolts. Origin = pistol-grip centre. Bolt axis y=0.172, scope axis y=0.305.
function Quarrel(THREE) {
  const { B, C, S, G, X } = tools(THREE, { Furniture: 0x3f4632, Accent: 0xc8862a, Glow: 0xff5a2a });
  const root = G(null, 'Quarrel');
  const H = G(root, 'Handle'), STR = G(root, 'String'), AR = G(root, 'Arrow'), QV = G(root, 'Quiver');
  const AY = 0.172, SY = 0.305, AZ = PI / 2, SIDES = [[-1, 'Left'], [1, 'Right']];
  const UP = new THREE.Vector3(0, 1, 0);
  // cylinder from point a to point b
  const seg = (p, n, m, r, a, b) => {
    const d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]);
    const o = C(p, n, m, r, d.length(), (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
  // recessed screw on an X-facing surface whose outer face is at |x| = fx
  const screw = (p, n, s, fx, y, z, tw = 0.5) => {
    C(p, n + 'Hole', 'Polymer', 0.011, 0.004, s * (fx + 0.001), y, z, 0, 0, AZ);
    C(p, n, 'SteelWorn', 0.0072, 0.006, s * (fx + 0.002), y, z, 0, 0, AZ);
    B(p, n + 'Slot', 'Polymer', 0.002, 0.0024, 0.011, s * (fx + 0.005), y, z, tw, 0, 0);
  };

  // Pistol grip (raked), olive with near-black panels
  const GA = G(H, 'GripAssembly', 0, 0, 0, RAKE);
  B(GA, 'GripCore', 'Furniture', 0.09, 0.28, 0.12);
  for (const [s, L] of SIDES) {
    B(GA, 'GripPanel' + L, 'Polymer', 0.01, 0.17, 0.09, s * 0.048, -0.045, 0.004);
    screw(GA, 'GripScrew' + L, s, 0.053, -0.035, 0.004, 0.8);
  }
  B(GA, 'Backstrap', 'SteelDark', 0.07, 0.25, 0.012, 0, -0.005, 0.062);
  B(GA, 'BackstrapWear', 'SteelWorn', 0.05, 0.07, 0.004, 0, 0.07, 0.069);
  B(GA, 'FrontStrap', 'Polymer', 0.07, 0.2, 0.01, 0, -0.03, -0.062);
  for (let i = 0; i < 2; i++) C(GA, 'GripFingerRidge' + i, 'Polymer', 0.008, 0.074, 0, -0.005 - i * 0.065, -0.067, 0, 0, AZ);
  B(GA, 'GripCap', 'SteelDark', 0.096, 0.022, 0.128, 0, -0.147, 0);
  B(GA, 'GripCapBevel', 'SteelWorn', 0.097, 0.008, 0.008, 0, -0.158, 0.064, PI / 4);

  // Trigger box, guard, trigger
  B(H, 'TriggerBox', 'SteelDark', 0.09, 0.10, 0.30, 0, 0.11, -0.09);
  for (const [s, L] of SIDES) {
    B(H, 'TriggerBoxPlate' + L, 'Furniture', 0.008, 0.066, 0.24, s * 0.049, 0.108, -0.095);
    B(H, 'TriggerBoxBevel' + L, 'SteelWorn', 0.01, 0.01, 0.3, s * 0.0435, 0.158, -0.09, 0, 0, PI / 4);
    screw(H, 'TriggerBoxScrew' + L, s, 0.053, 0.108, 0.0, 0.5);
  }
  C(H, 'TriggerPin', 'Steel', 0.0065, 0.108, 0, 0.085, -0.135, 0, 0, AZ);
  C(H, 'SearPin', 'Steel', 0.0065, 0.108, 0, 0.085, -0.06, 0, 0, AZ);
  B(H, 'GuardFront', 'SteelDark', 0.03, 0.116, 0.022, 0, 0.002, -0.192);
  B(H, 'GuardBottom', 'SteelDark', 0.03, 0.022, 0.16, 0, -0.045, -0.123);
  B(H, 'GuardBevel', 'SteelWorn', 0.031, 0.009, 0.009, 0, -0.056, -0.203, PI / 4);
  B(H, 'Trigger', 'Steel', 0.018, 0.055, 0.016, 0, 0.03, -0.118, 0.25);
  B(H, 'TriggerShoe', 'SteelWorn', 0.02, 0.012, 0.02, 0, 0.004, -0.126, 0.35);

  // String latch + safety slider on top of the box
  B(H, 'LatchHousing', 'Steel', 0.07, 0.03, 0.06, 0, 0.175, -0.085);
  for (const [s, L] of SIDES) B(H, 'LatchClaw' + L, 'SteelWorn', 0.012, 0.022, 0.016, s * 0.014, AY + 0.003, -0.122);
  B(H, 'BoltRetainer', 'Steel', 0.012, 0.004, 0.05, 0, 0.188, -0.135, -0.08);
  B(H, 'SafetySlot', 'Polymer', 0.018, 0.004, 0.05, 0, 0.161, 0.03);
  B(H, 'Safety', 'Accent', 0.024, 0.014, 0.018, 0, 0.167, 0.04);

  // Scope mount + scope
  for (const [s, L] of SIDES) B(H, 'ScopeTower' + L, 'SteelDark', 0.02, 0.075, 0.06, s * 0.035, 0.1975, 0.03);
  B(H, 'ScopeBridge', 'SteelDark', 0.09, 0.012, 0.06, 0, 0.229, 0.03);
  B(H, 'ScopeRail', 'SteelDark', 0.03, 0.012, 0.24, 0, 0.241, -0.03);
  for (const z of [-0.10, 0.04]) {
    const n = z < 0 ? 'Front' : 'Rear';
    B(H, 'RingBase' + n, 'SteelDark', 0.034, 0.014, 0.026, 0, 0.254, z);
    C(H, 'ScopeRing' + n, 'SteelDark', 0.046, 0.022, 0, SY, z, AZ);
  }
  C(H, 'ScopeTube', 'Polymer', 0.04, 0.31, 0, SY, -0.065, AZ);
  C(H, 'ScopeObjective', 'SteelDark', 0.052, 0.09, 0, SY, -0.265, AZ);
  C(H, 'ScopeObjectiveNeck', 'Polymer', 0.046, 0.02, 0, SY, -0.212, AZ);
  C(H, 'ScopeObjectiveBevel', 'SteelWorn', 0.053, 0.006, 0, SY, -0.305, AZ);
  C(H, 'ScopeAccentRing', 'Accent', 0.0525, 0.01, 0, SY, -0.25, AZ);
  C(H, 'ScopeFrontLens', 'Glass', 0.044, 0.004, 0, SY, -0.3115, AZ);
  C(H, 'ScopeOcular', 'SteelDark', 0.046, 0.06, 0, SY, 0.12, AZ);
  C(H, 'ScopeFocusRing', 'Polymer', 0.048, 0.012, 0, SY, 0.105, AZ);
  C(H, 'ScopeEyecup', 'Rubber', 0.05, 0.05, 0, SY, 0.175, AZ);
  C(H, 'ScopeRearLens', 'Glass', 0.036, 0.004, 0, SY, 0.2015, AZ);
  B(H, 'TurretHousing', 'SteelDark', 0.066, 0.066, 0.05, 0, SY, -0.03);
  C(H, 'TurretElevation', 'SteelDark', 0.018, 0.035, 0, SY + 0.05, -0.03);
  C(H, 'TurretElevationCap', 'SteelWorn', 0.016, 0.008, 0, SY + 0.071, -0.03);
  C(H, 'TurretWindage', 'SteelDark', 0.018, 0.035, 0.05, SY, -0.03, 0, 0, AZ);
  C(H, 'TurretWindageCap', 'SteelWorn', 0.016, 0.008, 0.071, SY, -0.03, 0, 0, AZ);
  B(H, 'RearSightOptic', 'Glass', 0.01, 0.01, 0.004, 0, SY, 0.2025);
  S(H, 'FrontSightDot', 'Glow', 0.006, 0, SY, -0.3115);

  // Skeleton rifle stock
  B(H, 'Comb', 'Furniture', 0.08, 0.09, 0.66, 0, 0.115, 0.39);
  B(H, 'Butt', 'Furniture', 0.10, 0.26, 0.26, 0, 0.03, 0.59);
  B(H, 'ToeStrut', 'Furniture', 0.07, 0.05, 0.40, 0, -0.0975, 0.28, -0.118);
  B(H, 'ButtSpacer', 'SteelDark', 0.102, 0.262, 0.006, 0, 0.03, 0.72);
  B(H, 'ButtPad', 'Rubber', 0.104, 0.264, 0.022, 0, 0.03, 0.734);
  for (let i = 0; i < 3; i++) B(H, 'ButtPadRib' + i, 'Rubber', 0.106, 0.018, 0.005, 0, -0.04 + i * 0.07, 0.7475);
  for (const [s, L] of SIDES) {
    B(H, 'ButtPlate' + L, 'Polymer', 0.008, 0.18, 0.2, s * 0.054, 0.03, 0.59);
    B(H, 'ButtChevronUp' + L, 'Accent', 0.004, 0.02, 0.09, s * 0.06, 0.0654, 0.5571, -0.6);
    B(H, 'ButtChevronLow' + L, 'Accent', 0.004, 0.02, 0.09, s * 0.06, 0.0146, 0.5571, 0.6);
    screw(H, 'ButtScrew' + L, s, 0.058, -0.035, 0.66, 0.3);
    B(H, 'CombPlate' + L, 'Polymer', 0.006, 0.05, 0.3, s * 0.043, 0.115, 0.27);
  }
  C(H, 'CrankSocketBezel', 'SteelDark', 0.024, 0.008, 0.062, 0.08, 0.65, 0, 0, AZ);
  C(H, 'CrankKnob', 'Steel', 0.017, 0.02, 0.074, 0.08, 0.65, 0, 0, AZ);
  C(H, 'CrankKnurl', 'SteelWorn', 0.018, 0.004, 0.078, 0.08, 0.65, 0, 0, AZ);
  B(H, 'CrankDrive', 'Polymer', 0.004, 0.012, 0.012, 0.0845, 0.08, 0.65, PI / 4);
  B(H, 'CheekRiser', 'Polymer', 0.06, 0.04, 0.24, 0, 0.18, 0.32);
  B(H, 'CheekPad', 'Rubber', 0.064, 0.012, 0.22, 0, 0.206, 0.32);
  C(H, 'CheekAdjustBezel', 'SteelDark', 0.013, 0.01, -0.035, 0.18, 0.40, 0, 0, AZ);
  C(H, 'CheekAdjust', 'SteelWorn', 0.009, 0.01, -0.042, 0.18, 0.40, 0, 0, AZ);

  // Fore-end grip under the rail
  B(H, 'ForeEnd', 'Furniture', 0.075, 0.06, 0.32, 0, 0.07, -0.56);
  for (let i = 0; i < 3; i++) {
    const z = -0.50 - i * 0.06;
    B(H, 'ForeGrooveLow' + i, 'Polymer', 0.066, 0.004, 0.024, 0, 0.0395, z);
    for (const [s, L] of SIDES) B(H, 'ForeGroove' + L + i, 'Polymer', 0.004, 0.04, 0.024, s * 0.0385, 0.066, z);
  }
  B(H, 'ForeEndCapRear', 'SteelDark', 0.079, 0.064, 0.016, 0, 0.07, -0.40);
  B(H, 'ForeEndCapFront', 'SteelDark', 0.079, 0.064, 0.016, 0, 0.07, -0.72);
  B(H, 'ForeEndWear', 'SteelWorn', 0.08, 0.008, 0.008, 0, 0.038, -0.728, PI / 4);

  // Flight rail with centre groove
  B(H, 'Rail', 'Polymer', 0.07, 0.06, 1.15, 0, 0.13, -0.625);
  B(H, 'RailGroove', 'Rubber', 0.024, 0.003, 1.07, 0, 0.1615, -0.665);
  for (const [s, L] of SIDES) {
    B(H, 'RailLip' + L, 'SteelDark', 0.02, 0.012, 1.07, s * 0.022, 0.166, -0.665);
    B(H, 'RailPlateRear' + L, 'Furniture', 0.008, 0.04, 0.14, s * 0.039, 0.13, -0.32);
    B(H, 'RailPlateFront' + L, 'Furniture', 0.008, 0.04, 0.27, s * 0.039, 0.13, -0.865);
  }
  B(H, 'RailNose', 'SteelDark', 0.074, 0.06, 0.02, 0, 0.13, -1.19);
  B(H, 'RailNoseBevel', 'SteelWorn', 0.075, 0.008, 0.008, 0, 0.1, -1.2, PI / 4);

  // Riser + limb posts
  B(H, 'Riser', 'SteelDark', 0.38, 0.10, 0.08, 0, 0.11, -1.05);
  B(H, 'RiserFrontPlate', 'Furniture', 0.30, 0.07, 0.008, 0, 0.11, -1.093);
  for (const [s, L] of SIDES) {
    B(H, 'RiserSlot' + L, 'Polymer', 0.06, 0.02, 0.004, s * 0.09, 0.11, -1.0985);
    C(H, 'RiserSlotInner' + L, 'Polymer', 0.01, 0.004, s * 0.06, 0.11, -1.0985, AZ);
    C(H, 'RiserSlotOuter' + L, 'Polymer', 0.01, 0.004, s * 0.12, 0.11, -1.0985, AZ);
    B(H, 'LimbPost' + L, 'SteelDark', 0.05, 0.10, 0.06, s * 0.15, 0.205, -1.05);
  }
  B(H, 'RiserBevelFront', 'SteelWorn', 0.38, 0.008, 0.008, 0, 0.06, -1.09, PI / 4);
  B(H, 'RiserBevelBack', 'SteelWorn', 0.38, 0.008, 0.008, 0, 0.06, -1.01, PI / 4);

  // Split limbs: upper + lower bar each side, swept back/out to the cams
  for (const [s, L] of SIDES) for (const [y, U] of [[AY + 0.05, 'Upper'], [AY - 0.08, 'Lower']]) {
    const g = G(H, 'Limb' + U + L, s * 0.27, y, -0.94, 0, s * 0.82, 0);
    B(g, 'LimbBar' + U + L, 'Polymer', 0.03, 0.05, 0.42);
    B(g, 'LimbPocket' + U + L, 'SteelDark', 0.046, 0.066, 0.1, 0, 0, -0.17);
    C(g, 'LimbBolt' + U + L, 'Steel', 0.009, 0.072, 0, 0, -0.15);
    B(g, 'LimbLaminate' + U + L, 'Furniture', 0.004, 0.03, 0.22, s * 0.017, 0, 0.03);
    B(g, 'LimbTip' + U + L, 'Accent', 0.036, 0.056, 0.06, 0, 0, 0.195);
  }

  // Cams: string wheel + cable wheel, flat in XZ, on a vertical axle
  for (const [s, L] of SIDES) {
    const cx = s * 0.42, cz = -0.80;
    for (const [y, n] of [[AY, 'String'], [AY - 0.032, 'Cable']]) {
      C(H, 'Cam' + n + L, 'SteelDark', 0.07, 0.025, cx, y, cz);
      C(H, 'Cam' + n + 'Track' + L, 'Polymer', 0.0715, 0.006, cx, y, cz);
      C(H, 'Cam' + n + 'Idler' + L, 'Polymer', 0.014, 0.027, cx + s * 0.032, y, cz - 0.022);
    }
    C(H, 'CamAxle' + L, 'Steel', 0.01, 0.19, cx, 0.157, cz);
    C(H, 'CamAxleCapTop' + L, 'SteelWorn', 0.016, 0.008, cx, 0.251, cz);
    C(H, 'CamAxleCapLow' + L, 'SteelWorn', 0.016, 0.008, cx, 0.063, cz);
  }
  B(H, 'CableSlide', 'SteelDark', 0.05, 0.034, 0.04, 0, 0.083, -0.80);

  // Foot stirrup: chain of steel tubes in front of the riser
  const P = [[-0.10, 0.07, -1.10], [-0.115, 0.02, -1.18], [-0.08, -0.02, -1.27], [0.08, -0.02, -1.27], [0.115, 0.02, -1.18], [0.10, 0.07, -1.10]];
  for (let i = 0; i < P.length - 1; i++) seg(H, 'StirrupTube' + i, 'Steel', 0.01, P[i], P[i + 1]);
  for (let i = 1; i < P.length - 1; i++) S(H, 'StirrupJoint' + i, 'Steel', 0.01, ...P[i]);
  for (const [s, L] of SIDES) B(H, 'StirrupMount' + L, 'SteelDark', 0.04, 0.03, 0.03, s * 0.10, 0.075, -1.095);
  C(H, 'StirrupPad', 'Rubber', 0.016, 0.12, 0, -0.02, -1.27, 0, 0, AZ);

  // String group: drawn string to the latch + crossing cables through the slide
  for (const [s, L] of SIDES) {
    const T = [s * 0.48, AY, -0.764];
    seg(STR, 'String' + L, 'Rubber', 0.006, T, [s * 0.016, AY, -0.12]);
    S(STR, 'StringLoop' + L, 'Rubber', 0.008, ...T);
  }
  seg(STR, 'StringServing', 'Polymer', 0.008, [-0.018, AY, -0.12], [0.018, AY, -0.12]);
  const CY = AY - 0.032;
  seg(STR, 'CableA1', 'Rubber', 0.005, [-0.42, CY, -0.87], [0, 0.088, -0.80]);
  seg(STR, 'CableA2', 'Rubber', 0.005, [0, 0.088, -0.80], [0.42, CY, -0.73]);
  seg(STR, 'CableB1', 'Rubber', 0.005, [0.42, CY, -0.87], [0, 0.076, -0.80]);
  seg(STR, 'CableB2', 'Rubber', 0.005, [0, 0.076, -0.80], [-0.42, CY, -0.73]);

  // Arrow group: loaded bolt in the groove
  C(AR, 'BoltShaft', 'Polymer', 0.012, 1.13, 0, AY, -0.685, AZ);
  C(AR, 'BoltNock', 'SteelDark', 0.0125, 0.016, 0, AY, -0.128, AZ);
  for (const [k, a] of [[0, PI], [1, PI / 3], [2, -PI / 3]]) {
    const g = G(AR, 'VaneMount' + k, 0, AY, -0.195, 0, 0, a);
    B(g, 'Vane' + k, 'Accent', 0.003, 0.022, 0.11, 0, 0.023, 0);
  }
  C(AR, 'ChargeRingRear', 'SteelDark', 0.0142, 0.004, 0, AY, -1.224, AZ);
  C(AR, 'Charge', 'Glow', 0.0135, 0.018, 0, AY, -1.235, AZ);
  C(AR, 'ChargeRingFront', 'SteelDark', 0.0142, 0.004, 0, AY, -1.246, AZ);
  C(AR, 'Ferrule', 'Steel', 0.012, 0.05, 0, AY, -1.275, AZ);
  C(AR, 'FerruleNose', 'Steel', 0.009, 0.03, 0, AY, -1.315, AZ);
  S(AR, 'BroadheadTip', 'BladeSteel', 0.008, 0, AY, -1.335);
  for (let k = 0; k < 3; k++) {
    const g = G(AR, 'BroadheadBlade' + k, 0, AY, -1.295, 0, 0, (k * 2 * PI) / 3);
    const t = G(g, 'BladeSweep' + k, 0, 0, 0, -0.25);
    B(t, 'Blade' + k, 'BladeSteel', 0.003, 0.036, 0.06, 0, 0.024, 0);
    B(t, 'BladeEdge' + k, 'BladeEdge', 0.0035, 0.004, 0.062, 0, 0.042, 0);
  }

  // Quiver group: 4 spare bolts under the front-right of the rail
  const QX = 0.10, QY = 0.0;
  B(QV, 'QuiverHood', 'Polymer', 0.075, 0.075, 0.15, QX, QY, -0.935);
  B(QV, 'QuiverHoodPlate', 'Furniture', 0.006, 0.055, 0.12, QX + 0.0405, QY, -0.935);
  B(QV, 'QuiverHoodCap', 'SteelDark', 0.079, 0.079, 0.012, QX, QY, -0.866);
  B(QV, 'QuiverBracket', 'SteelDark', 0.05, 0.07, 0.04, 0.06, 0.07, -0.93);
  B(QV, 'QuiverClipFront', 'Polymer', 0.06, 0.06, 0.025, QX, QY, -0.53);
  B(QV, 'QuiverClipArmFront', 'SteelDark', 0.04, 0.02, 0.02, 0.055, 0.04, -0.53);
  B(QV, 'QuiverClipRear', 'Polymer', 0.06, 0.06, 0.025, QX, QY, -0.22);
  B(QV, 'QuiverClipArmRear', 'SteelDark', 0.04, 0.03, 0.02, 0.06, 0.045, -0.22);
  let k = 0;
  for (const dx of [-0.017, 0.017]) for (const dy of [-0.017, 0.017]) {
    const x = QX + dx, y = QY + dy, out = Math.atan2(-dx, dy);
    C(QV, 'SpareShaft' + k, 'Polymer', 0.012, 1.13, x, y, -0.425, AZ);
    for (const [j, a] of [[0, out + 0.5], [1, out - 0.5]]) {
      const g = G(QV, 'SpareVaneMount' + k + j, x, y, 0.08, 0, 0, a);
      B(g, 'SpareVane' + k + j, 'Accent', 0.003, 0.02, 0.1, 0, 0.022, 0);
    }
    k++;
  }

  // Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, AY, -1.343);
  X(root, 'LeftGrip', 0, 0.035, -0.55);
  X(root, 'EjectionPort', 0, 0.19, -0.085);
  return root;
}

// ─── Scene: turntable + cams/limbs, broadhead, grip close-ups + silhouette. scene(THREE, hostElement) → dispose()
export function scene(THREE, host) {
  const CZ = -0.30;
  const r = new THREE.WebGLRenderer({ antialias: true });
  r.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.shadowMap.autoUpdate = false;
  r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.15;
  r.setScissorTest(true);
  Object.assign(r.domElement.style, { position: 'absolute', inset: '0', width: '100%', height: '100%', display: 'block', cursor: 'grab' });
  host.appendChild(r.domElement);

  const sc = new THREE.Scene();
  const BG = new THREE.Color(0x0b0d10), BG2 = new THREE.Color(0x121519), PAPER = new THREE.Color(0xe9e7e2);
  sc.add(new THREE.HemisphereLight(0x8fa3bd, 0x1c140e, 0.7));
  const key = new THREE.DirectionalLight(0xfff0da, 2.4);
  key.position.set(2.2, 3.2, 1.4 + CZ); key.target.position.set(0, 0, CZ);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048);
  Object.assign(key.shadow.camera, { left: -1.7, right: 1.7, top: 1.7, bottom: -1.7, near: 0.5, far: 10 });
  key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
  sc.add(key, key.target);
  const rim = new THREE.DirectionalLight(0xff9a3c, 1.6); rim.position.set(-2.4, 1.4, -2.8); sc.add(rim);
  const fill = new THREE.DirectionalLight(0x8aa6cc, 0.6); fill.position.set(2, 0.3, -2.5); sc.add(fill);

  const FLOOR = -0.32;
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.MeshStandardMaterial({ color: 0x14161a, roughness: 1 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR; floor.receiveShadow = true;
  const grid = new THREE.GridHelper(14, 14, 0x4a525c, 0x2a3038); grid.position.y = FLOOR + 0.001;
  sc.add(floor, grid);

  const pivot = new THREE.Group(); pivot.position.z = CZ; sc.add(pivot);
  const inner = new THREE.Group(); inner.position.z = -CZ; pivot.add(inner);
  const gun = Quarrel(THREE); inner.add(gun);
  let parts = 0; gun.traverse((o) => { if (o.isMesh) parts++; });
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8d9094, roughness: 0.9 }));
  ref.position.set(-0.22, 0, 0); ref.castShadow = ref.receiveShadow = true; inner.add(ref);

  const mk = (fov, p, t) => { const c = new THREE.PerspectiveCamera(fov, 1, 0.01, 20); c.position.set(...p); inner.add(c); c.lookAt(...t); return c; };
  const main = new THREE.PerspectiveCamera(30, 1, 0.02, 60);
  const camCams = mk(34, [0.8, 0.62, -0.42], [0.32, 0.14, -0.86]);
  const camHead = mk(30, [0.2, 0.25, -1.12], [0, 0.172, -1.29]);
  const camGrip = mk(36, [0.8, 0.1, 0.12], [0, 0.03, -0.25]);
  const sil = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 12);
  sil.position.set(5, 0.1, CZ); inner.add(sil); sil.lookAt(0, 0.1, CZ);
  const black = new THREE.MeshBasicMaterial({ color: 0x000000 });

  const ui = document.createElement('div');
  Object.assign(ui.style, { position: 'absolute', inset: '0', pointerEvents: 'none', font: '500 11px/1.35 ui-monospace, Menlo, Consolas, monospace', color: '#c9c4b8', letterSpacing: '0.06em', textTransform: 'uppercase' });
  host.appendChild(ui);
  const views = [
    { cam: main, bg: BG, label: 'Quarrel crossbow · ' + parts + ' parts · grid 1 stud · grey block = pistol grip 0.09×0.28×0.12 · drag to spin' },
    { cam: camCams, bg: BG2, label: 'Cams + split limbs' },
    { cam: camHead, bg: BG2, label: 'Broadhead + charge' },
    { cam: camGrip, bg: BG2, label: 'Grip + fore-end' },
    { cam: sil, bg: PAPER, label: 'Silhouette', sil: true },
  ];
  for (const v of views) {
    v.el = document.createElement('div');
    Object.assign(v.el.style, { position: 'absolute', boxSizing: 'border-box', border: '1px solid ' + (v.sil ? '#c9c6bf' : '#262b31') });
    const l = document.createElement('div'); l.textContent = v.label;
    Object.assign(l.style, { position: 'absolute', left: '10px', top: '8px', right: '10px', color: v.sil ? '#1b1c1e' : '#c9c4b8' });
    v.el.appendChild(l); ui.appendChild(v.el);
  }

  let W = 1, Hh = 1;
  const layout = () => {
    W = Math.max(1, host.clientWidth); Hh = Math.max(1, host.clientHeight); r.setSize(W, Hh, false);
    const g = 10; let ox, oy, aw, ah;
    if (W >= Hh * 1.15) {
      const mw = Math.round(W * 0.58);
      views[0].rect = [g, g, mw, Hh - 2 * g];
      ox = mw + 2 * g; oy = g; aw = W - mw - 3 * g; ah = Hh - 2 * g;
    } else {
      const mh = Math.round(Hh * 0.55);
      views[0].rect = [g, g, W - 2 * g, mh];
      ox = g; oy = mh + 2 * g; aw = W - 2 * g; ah = Hh - mh - 3 * g;
    }
    const cw = (aw - g) / 2, ch = (ah - g) / 2;
    for (let i = 1; i < 5; i++) { const c = (i - 1) % 2, rr = Math.floor((i - 1) / 2); views[i].rect = [ox + c * (cw + g), oy + rr * (ch + g), cw, ch]; }
    for (const v of views) {
      const [x, y, w, h] = v.rect, a = w / h;
      Object.assign(v.el.style, { left: x + 'px', top: y + 'px', width: w + 'px', height: h + 'px' });
      if (v.sil) { const hh = Math.max(0.34, 1.15 / a); Object.assign(sil, { top: hh, bottom: -hh, left: -hh * a, right: hh * a }); }
      v.cam.aspect = a; v.cam.updateProjectionMatrix();
    }
    const vf = (main.fov * PI) / 360, hf = Math.atan(Math.tan(vf) * main.aspect);
    const d = Math.max(1.15 / Math.tan(hf), 0.5 / Math.tan(vf)) + 0.6;
    main.position.set(d * 0.975, 0.12 + d * 0.22, CZ); main.lookAt(0, 0.08, CZ);
  };
  layout();
  const ro = new ResizeObserver(layout); ro.observe(host);

  let drag = null, idle = 0;
  const down = (e) => { drag = e.clientX; r.domElement.setPointerCapture(e.pointerId); r.domElement.style.cursor = 'grabbing'; };
  const move = (e) => { if (drag === null) return; pivot.rotation.y += (e.clientX - drag) * 0.01; drag = e.clientX; idle = 1.5; };
  const up = () => { drag = null; r.domElement.style.cursor = 'grab'; };
  r.domElement.addEventListener('pointerdown', down); r.domElement.addEventListener('pointermove', move);
  r.domElement.addEventListener('pointerup', up); r.domElement.addEventListener('pointercancel', up);

  let last = performance.now(), raf = 0;
  const tick = (now) => {
    const dt = Math.min(0.05, (now - last) / 1000); last = now;
    if (drag === null) { if (idle > 0) idle -= dt; else pivot.rotation.y += dt * 0.25; }
    r.shadowMap.needsUpdate = true;
    for (const v of views) {
      const [x, y, w, h] = v.rect, by = Hh - y - h;
      r.setViewport(x, by, w, h); r.setScissor(x, by, w, h);
      sc.background = v.bg;
      if (v.sil) { sc.overrideMaterial = black; floor.visible = grid.visible = ref.visible = false; }
      r.render(sc, v.cam);
      if (v.sil) { sc.overrideMaterial = null; floor.visible = grid.visible = ref.visible = true; }
    }
    raf = requestAnimationFrame(tick);
  };
  raf = requestAnimationFrame(tick);

  return () => { cancelAnimationFrame(raf); ro.disconnect(); r.dispose(); r.domElement.remove(); ui.remove(); };
}

export const KIT = { Quarrel };
