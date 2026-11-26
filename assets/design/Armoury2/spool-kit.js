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

// ─── SPOOL: compact PDW, 100-rd helical top magazine. Origin = pistol-grip centre. Bore y=0.12, mag axis y=0.30.
function Spool(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'Spool');
  const H = G(root, 'Handle'), MAG = G(root, 'Mag'), BOLT = G(root, 'Bolt');
  const BY = 0.12, MY = 0.30, AZ = PI / 2, SIDES = [[-1, 'Left'], [1, 'Right']];
  // recessed screw on an X-facing surface whose outer face is at |x| = fx
  const screw = (p, n, s, fx, y, z, tw = 0.5) => {
    C(p, n + 'Hole', 'Polymer', 0.011, 0.004, s * (fx + 0.001), y, z, 0, 0, AZ);
    C(p, n, 'SteelWorn', 0.0072, 0.006, s * (fx + 0.002), y, z, 0, 0, AZ);
    B(p, n + 'Slot', 'Polymer', 0.002, 0.0024, 0.011, s * (fx + 0.005), y, z, tw, 0, 0);
  };

  // Receiver: Steel shell, SteelDark side plates, Steel trim rails
  B(H, 'Receiver', 'Steel', 0.085, 0.15, 0.67, 0, 0.135, -0.215);
  B(H, 'ReceiverNose', 'SteelDark', 0.089, 0.154, 0.014, 0, 0.135, -0.545);
  B(H, 'ReceiverEndCap', 'SteelDark', 0.089, 0.154, 0.012, 0, 0.135, 0.116);
  for (const [s, L] of SIDES) {
    B(H, 'ReceiverBevelTop' + L, 'SteelWorn', 0.012, 0.012, 0.64, s * 0.0405, 0.208, -0.215, 0, 0, PI / 4);
    B(H, 'ReceiverBevelLow' + L, 'Steel', 0.012, 0.012, 0.64, s * 0.0405, 0.062, -0.215, 0, 0, PI / 4);
    B(H, 'SidePlateRear' + L, 'SteelDark', 0.012, 0.11, 0.26, s * 0.0485, 0.135, -0.07);
    B(H, 'PlateSeam' + L, 'Polymer', 0.008, 0.11, 0.006, s * 0.0465, 0.135, -0.203);
    B(H, 'SidePlateFront' + L, 'SteelDark', 0.012, 0.11, 0.314, s * 0.0485, 0.135, -0.363);
    B(H, 'TrimRailTop' + L, 'Steel', 0.008, 0.012, 0.58, s * 0.0585, 0.184, -0.23);
    B(H, 'TrimRailLow' + L, 'Steel', 0.008, 0.012, 0.58, s * 0.0585, 0.086, -0.23);
    // bold sawtooth marking
    B(H, 'SawtoothBand' + L, 'Accent', 0.004, 0.018, 0.12, s * 0.0565, 0.112, -0.37);
    for (let i = 0; i < 4; i++) B(H, 'SawTooth' + L + i, 'Accent', 0.004, 0.02, 0.02, s * 0.0565, 0.121, -0.412 + i * 0.028, PI / 4);
    screw(H, 'PlateScrewRear' + L, s, 0.0545, 0.105, 0.035, 0.4);
    screw(H, 'PlateScrewFront' + L, s, 0.0545, 0.105, -0.49, -0.3);
  }
  B(H, 'RailWearLeft', 'SteelWorn', 0.0086, 0.004, 0.09, -0.0585, 0.1885, -0.01);

  // Cocking slot (left) + selector
  B(H, 'CockingSlot', 'Polymer', 0.004, 0.022, 0.10, -0.0555, 0.15, -0.03);
  C(H, 'CockingSlotFront', 'Polymer', 0.011, 0.004, -0.0555, 0.15, -0.08, 0, 0, AZ);
  C(H, 'CockingSlotRear', 'Polymer', 0.011, 0.004, -0.0555, 0.15, 0.02, 0, 0, AZ);
  B(H, 'CockingWear', 'SteelWorn', 0.003, 0.005, 0.11, -0.0555, 0.1345, -0.03);
  C(H, 'Selector', 'Steel', 0.015, 0.006, -0.0565, 0.105, -0.04, 0, 0, AZ);
  B(H, 'SelectorLever', 'SteelWorn', 0.004, 0.01, 0.036, -0.0605, 0.1, -0.055, 0.3);

  // Bolt: cocking knob riding in the left slot
  B(BOLT, 'BoltSlide', 'Steel', 0.004, 0.014, 0.03, -0.0585, 0.15, 0.012);
  C(BOLT, 'KnobStem', 'Steel', 0.008, 0.04, -0.078, 0.15, 0.012, 0, 0, AZ);
  C(BOLT, 'Knob', 'SteelDark', 0.02, 0.028, -0.11, 0.15, 0.012, 0, 0, AZ);
  C(BOLT, 'KnobGrip', 'Steel', 0.0215, 0.006, -0.104, 0.15, 0.012, 0, 0, AZ);
  C(BOLT, 'KnobCap', 'SteelWorn', 0.014, 0.004, -0.125, 0.15, 0.012, 0, 0, AZ);

  // Trigger group housing, guard, trigger
  B(H, 'TriggerHousing', 'GripPolymer', 0.092, 0.035, 0.27, 0, 0.0475, -0.065);
  B(H, 'HousingBevel', 'Polymer', 0.093, 0.008, 0.008, 0, 0.03, -0.2, PI / 4);
  C(H, 'TriggerPin', 'Steel', 0.0065, 0.098, 0, 0.046, -0.135, 0, 0, AZ);
  C(H, 'HammerPin', 'Steel', 0.0065, 0.098, 0, 0.046, 0.04, 0, 0, AZ);
  B(H, 'GuardFront', 'SteelDark', 0.03, 0.085, 0.022, 0, -0.0075, -0.192);
  B(H, 'GuardBottom', 'SteelDark', 0.03, 0.022, 0.16, 0, -0.045, -0.123);
  B(H, 'GuardBevel', 'SteelWorn', 0.031, 0.009, 0.009, 0, -0.056, -0.203, PI / 4);
  B(H, 'Trigger', 'Steel', 0.018, 0.045, 0.016, 0, 0.01, -0.118, 0.25);
  B(H, 'TriggerShoe', 'SteelWorn', 0.02, 0.012, 0.02, 0, -0.012, -0.122, 0.35);

  // Pistol grip (raked) — 0.09 x 0.28 x 0.12, same hand as our Pistol
  const GA = G(H, 'GripAssembly', 0, 0, 0, RAKE);
  B(GA, 'GripCore', 'Polymer', 0.09, 0.28, 0.12);
  for (const [s, L] of SIDES) {
    B(GA, 'GripPanel' + L, 'GripPolymer', 0.01, 0.17, 0.09, s * 0.048, -0.045, 0.004);
    screw(GA, 'GripScrew' + L, s, 0.053, -0.035, 0.004, 0.8);
  }
  B(GA, 'Backstrap', 'SteelDark', 0.07, 0.25, 0.012, 0, -0.005, 0.062);
  B(GA, 'BackstrapWear', 'SteelWorn', 0.05, 0.07, 0.004, 0, 0.07, 0.069);
  B(GA, 'FrontStrap', 'GripPolymer', 0.07, 0.2, 0.01, 0, -0.03, -0.062);
  for (let i = 0; i < 2; i++) C(GA, 'GripFingerRidge' + i, 'GripPolymer', 0.008, 0.074, 0, -0.005 - i * 0.065, -0.067, 0, 0, AZ);
  B(GA, 'GripCap', 'SteelDark', 0.096, 0.022, 0.128, 0, -0.147, 0);
  B(GA, 'GripCapBevel', 'SteelWorn', 0.097, 0.008, 0.008, 0, -0.158, 0.064, PI / 4);

  // Integrated vertical foregrip, three finger grooves on the front face
  const FG = G(H, 'Foregrip', 0, -0.04, -0.36);
  B(FG, 'ForegripCore', 'GripPolymer', 0.065, 0.2, 0.075);
  B(FG, 'ForegripMount', 'SteelDark', 0.077, 0.03, 0.09, 0, 0.1, 0);
  for (let i = 0; i < 4; i++) C(FG, 'ForegripRidge' + i, 'GripPolymer', 0.01, 0.067, 0, 0.066 - i * 0.052, -0.0375, 0, 0, AZ);
  for (let i = 0; i < 3; i++) B(FG, 'FingerGroove' + i, 'Polymer', 0.06, 0.03, 0.006, 0, 0.04 - i * 0.052, -0.039);
  B(FG, 'ForegripCap', 'SteelDark', 0.073, 0.02, 0.083, 0, -0.105, 0);
  B(FG, 'ForegripWear', 'SteelWorn', 0.074, 0.008, 0.008, 0, -0.115, -0.0415, PI / 4);

  // Ejection port, underside right
  B(H, 'PortRecess', 'Polymer', 0.044, 0.004, 0.08, 0.016, 0.0585, -0.258);
  B(H, 'PortBoltFace', 'SteelWorn', 0.028, 0.003, 0.03, 0.016, 0.0565, -0.245);
  for (const [s, L] of SIDES) B(H, 'PortFrame' + L, 'SteelDark', 0.008, 0.009, 0.096, 0.016 + s * 0.026, 0.0555, -0.258);

  // Barrel shroud with cooling holes
  B(H, 'ShroudCollar', 'Steel', 0.074, 0.074, 0.018, 0, BY, -0.56);
  B(H, 'Shroud', 'SteelDark', 0.06, 0.06, 0.3, 0, BY, -0.70);
  B(H, 'ShroudBand', 'Steel', 0.068, 0.068, 0.022, 0, BY, -0.838);
  for (const [s, L] of SIDES) {
    for (let i = 0; i < 3; i++) C(H, 'CoolingHole' + L + i, 'Polymer', 0.0105, 0.004, s * 0.0305, BY, -0.63 - i * 0.065, 0, 0, AZ);
    B(H, 'ShroudBevel' + L, 'Steel', 0.008, 0.008, 0.25, s * 0.03, BY + 0.03, -0.70, 0, 0, PI / 4);
  }
  for (let i = 0; i < 2; i++) C(H, 'CoolingHoleTop' + i, 'Polymer', 0.0105, 0.004, 0, BY + 0.0305, -0.66 - i * 0.065);

  // Ported compensator
  C(H, 'CompRing', 'SteelDark', 0.034, 0.012, 0, BY, -0.856, AZ);
  C(H, 'Compensator', 'Steel', 0.03, 0.094, 0, BY, -0.903, AZ);
  for (let i = 0; i < 3; i++) B(H, 'CompPortTop' + i, 'Polymer', 0.02, 0.006, 0.01, 0, BY + 0.0285, -0.876 - i * 0.024);
  for (const [s, L] of SIDES) B(H, 'CompPort' + L, 'Polymer', 0.006, 0.02, 0.034, s * 0.0285, BY, -0.9);
  C(H, 'MuzzleCrown', 'SteelWorn', 0.031, 0.006, 0, BY, -0.947, AZ);
  C(H, 'Bore', 'Polymer', 0.012, 0.004, 0, BY, -0.9495, AZ);

  // Collapsing stock: twin rods, release, padded butt
  B(H, 'StockBlock', 'SteelDark', 0.085, 0.08, 0.04, 0, 0.15, 0.142);
  for (const [s, L] of SIDES) {
    C(H, 'StockRodCollar' + L, 'Polymer', 0.017, 0.006, s * 0.03, 0.14, 0.164, AZ);
    C(H, 'StockRod' + L, 'Steel', 0.012, 0.31, s * 0.03, 0.14, 0.3, AZ);
    C(H, 'StockRodSocket' + L, 'Steel', 0.017, 0.02, s * 0.03, 0.14, 0.435, AZ);
  }
  C(H, 'StockReleaseBezel', 'SteelDark', 0.014, 0.006, 0.044, 0.155, 0.142, 0, 0, AZ);
  C(H, 'StockRelease', 'SteelWorn', 0.0095, 0.008, 0.048, 0.155, 0.142, 0, 0, AZ);
  B(H, 'StockCrossbar', 'SteelDark', 0.075, 0.016, 0.016, 0, 0.14, 0.41);
  B(H, 'ButtFrame', 'SteelDark', 0.09, 0.17, 0.03, 0, 0.11, 0.46);
  B(H, 'ButtPad', 'Rubber', 0.094, 0.18, 0.022, 0, 0.11, 0.486);
  for (const [t, N] of [[1, 'Top'], [-1, 'Low']]) {
    C(H, 'ButtFrame' + N, 'SteelDark', 0.015, 0.09, 0, 0.11 + t * 0.085, 0.46, 0, 0, AZ);
    C(H, 'ButtPad' + N, 'Rubber', 0.011, 0.094, 0, 0.11 + t * 0.09, 0.486, 0, 0, AZ);
  }
  for (let i = 0; i < 3; i++) B(H, 'ButtPadRib' + i, 'Rubber', 0.096, 0.014, 0.006, 0, 0.06 + i * 0.05, 0.497);

  // ── HELICAL MAGAZINE (sights ride on it)
  C(MAG, 'MagBody', 'Polymer', 0.085, 0.64, 0, MY, -0.30, AZ);
  for (let i = 0; i < 8; i++) C(MAG, 'HelixRib' + i, 'Accent', 0.092, 0.012, 0, MY, -0.565 + i * 0.0757, AZ + 0.12);
  B(MAG, 'MagSaddleFront', 'SteelDark', 0.07, 0.03, 0.05, 0, 0.222, -0.5);
  B(MAG, 'MagSaddleRear', 'SteelDark', 0.07, 0.03, 0.05, 0, 0.222, -0.07);
  // window strip (right) with staggered rounds
  B(MAG, 'WindowBack', 'Rubber', 0.022, 0.08, 0.48, 0.083, MY, -0.31);
  for (let i = 0; i < 5; i++) C(MAG, 'RoundA' + i, 'Brass', 0.0065, 0.045, 0.097, MY + 0.013, -0.49 + i * 0.09, AZ);
  for (let i = 0; i < 4; i++) C(MAG, 'RoundB' + i, 'Brass', 0.0065, 0.045, 0.097, MY - 0.013, -0.445 + i * 0.09, AZ);
  B(MAG, 'Window', 'Glass', 0.004, 0.054, 0.46, 0.108, MY, -0.31);
  for (const t of [-1, 1]) B(MAG, 'WindowRail' + (t < 0 ? 'Low' : 'Top'), 'SteelDark', 0.016, 0.01, 0.48, 0.104, MY + t * 0.032, -0.31);
  B(MAG, 'WindowEndFront', 'SteelDark', 0.016, 0.074, 0.01, 0.104, MY, -0.545);
  B(MAG, 'WindowEndRear', 'SteelDark', 0.016, 0.074, 0.01, 0.104, MY, -0.075);
  // front cap + latch
  C(MAG, 'FrontCap', 'Steel', 0.09, 0.03, 0, MY, -0.625, AZ);
  C(MAG, 'FrontCapBevel', 'SteelWorn', 0.082, 0.008, 0, MY, -0.644, AZ);
  C(MAG, 'FrontHub', 'SteelDark', 0.034, 0.01, 0, MY, -0.652, AZ);
  C(MAG, 'FrontHubHole', 'Polymer', 0.012, 0.004, 0, MY, -0.658, AZ);
  C(MAG, 'FrontHubScrew', 'SteelWorn', 0.0075, 0.004, 0, MY, -0.66, AZ);
  B(MAG, 'MagLatch', 'SteelDark', 0.05, 0.03, 0.014, 0, MY - 0.062, -0.652);
  C(MAG, 'MagLatchPin', 'Steel', 0.006, 0.058, 0, MY - 0.048, -0.66, 0, 0, AZ);
  B(MAG, 'MagLatchTab', 'SteelWorn', 0.032, 0.012, 0.014, 0, MY - 0.078, -0.662);
  // front sight (top = sight line 0.445)
  B(MAG, 'FrontSightBase', 'SteelDark', 0.05, 0.016, 0.03, 0, 0.393, -0.625);
  B(MAG, 'FrontSight', 'Steel', 0.012, 0.044, 0.012, 0, 0.423, -0.625);
  for (const [s, L] of SIDES) B(MAG, 'FrontGuard' + L, 'SteelDark', 0.008, 0.034, 0.026, s * 0.022, 0.418, -0.625);
  // rear cap, winding key, round-count dial
  C(MAG, 'RearCap', 'Steel', 0.09, 0.03, 0, MY, 0.025, AZ);
  C(MAG, 'RearCapBevel', 'SteelWorn', 0.082, 0.008, 0, MY, 0.044, AZ);
  C(MAG, 'KeyCollar', 'Steel', 0.034, 0.008, 0, MY, 0.052, AZ);
  C(MAG, 'KeyHub', 'SteelDark', 0.028, 0.03, 0, MY, 0.07, AZ);
  B(MAG, 'KeyStem', 'Steel', 0.022, 0.022, 0.03, 0, MY, 0.098);
  B(MAG, 'WindingKey', 'Accent', 0.13, 0.034, 0.018, 0, MY, 0.12);
  for (const [s, L] of SIDES) C(MAG, 'WindingKeyEnd' + L, 'Accent', 0.017, 0.018, s * 0.065, MY, 0.12, AZ);
  C(MAG, 'WindingKeyBoss', 'SteelWorn', 0.012, 0.006, 0, MY, 0.131, AZ);
  B(MAG, 'WindingKeyWear', 'SteelWorn', 0.09, 0.004, 0.019, 0, MY + 0.0165, 0.12);
  C(MAG, 'DialBezel', 'SteelDark', 0.022, 0.006, 0.038, MY - 0.045, 0.051, AZ);
  C(MAG, 'RoundDial', 'Accent', 0.017, 0.004, 0.038, MY - 0.045, 0.055, AZ);
  B(MAG, 'DialNeedle', 'Polymer', 0.003, 0.015, 0.002, 0.0422, MY - 0.04, 0.058, 0, 0, -0.7);
  // rear notch (tops = sight line 0.445)
  B(MAG, 'RearSightBase', 'SteelDark', 0.066, 0.016, 0.03, 0, 0.393, 0.025);
  for (const [s, L] of SIDES) B(MAG, 'RearSight' + L, 'Steel', 0.018, 0.044, 0.02, s * 0.017, 0.423, 0.025);

  // Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -0.95);
  X(root, 'LeftGrip', 0, -0.03, -0.36);
  X(root, 'EjectionPort', 0.016, 0.054, -0.258);
  return root;
}

// ─── Scene: turntable main view + mag / grip close-ups + silhouette check. scene(THREE, hostElement) → dispose()
export function scene(THREE, host) {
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
  key.position.set(2.2, 3.2, 1.4); key.target.position.set(0, 0, -0.22);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048);
  Object.assign(key.shadow.camera, { left: -1.3, right: 1.3, top: 1.3, bottom: -1.3, near: 0.5, far: 9 });
  key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
  sc.add(key, key.target);
  const rim = new THREE.DirectionalLight(0xff9a3c, 1.6); rim.position.set(-2.4, 1.4, -2.8); sc.add(rim);
  const fill = new THREE.DirectionalLight(0x8aa6cc, 0.6); fill.position.set(2, 0.3, -2.5); sc.add(fill);

  const FLOOR = -0.3;
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(12, 12), new THREE.MeshStandardMaterial({ color: 0x14161a, roughness: 1 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR; floor.receiveShadow = true;
  const grid = new THREE.GridHelper(12, 12, 0x4a525c, 0x2a3038); grid.position.y = FLOOR + 0.001;
  sc.add(floor, grid);

  const pivot = new THREE.Group(); pivot.position.z = -0.22; sc.add(pivot);
  const inner = new THREE.Group(); inner.position.z = 0.22; pivot.add(inner);
  const gun = Spool(THREE); inner.add(gun);
  let parts = 0; gun.traverse((o) => { if (o.isMesh) parts++; });
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8d9094, roughness: 0.9 }));
  ref.position.set(0, -0.01, 0.27); ref.castShadow = ref.receiveShadow = true; inner.add(ref);

  // close-up cameras ride the turntable so they stay locked on their part
  const mk = (fov, p, t) => { const c = new THREE.PerspectiveCamera(fov, 1, 0.01, 20); c.position.set(...p); inner.add(c); c.lookAt(...t); return c; };
  const main = new THREE.PerspectiveCamera(30, 1, 0.02, 60);
  const camMag = mk(30, [0.62, 0.52, 0.34], [0.05, 0.3, -0.17]);
  const camGrip = mk(34, [0.62, 0.06, 0.16], [0, -0.02, -0.17]);
  const sil = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 10);
  sil.position.set(4, 0.14, -0.22); inner.add(sil); sil.lookAt(0, 0.14, -0.22);
  const black = new THREE.MeshBasicMaterial({ color: 0x000000 });

  const ui = document.createElement('div');
  Object.assign(ui.style, { position: 'absolute', inset: '0', pointerEvents: 'none', font: '500 11px/1.35 ui-monospace, Menlo, Consolas, monospace', color: '#c9c4b8', letterSpacing: '0.06em', textTransform: 'uppercase' });
  host.appendChild(ui);
  const views = [
    { cam: main, bg: BG, label: 'Spool PDW · ' + parts + ' parts · grid 1 stud · grey block = pistol grip 0.09×0.28×0.12 · drag to spin' },
    { cam: camMag, bg: BG2, label: 'Helical mag · window + winding key' },
    { cam: camGrip, bg: BG2, label: 'Grip + foregrip' },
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
    const g = 10;
    if (W >= Hh * 1.15) {
      const mw = Math.round(W * 0.64), cw = W - mw - g * 3, ch = (Hh - g * 4) / 3;
      views[0].rect = [g, g, mw, Hh - 2 * g];
      for (let i = 1; i < 4; i++) views[i].rect = [mw + 2 * g, g + (i - 1) * (ch + g), cw, ch];
    } else {
      const mh = Math.round(Hh * 0.58), cw = (W - g * 4) / 3, ch = Hh - mh - g * 3;
      views[0].rect = [g, g, W - 2 * g, mh];
      for (let i = 1; i < 4; i++) views[i].rect = [g + (i - 1) * (cw + g), mh + 2 * g, cw, ch];
    }
    for (const v of views) {
      const [x, y, w, h] = v.rect, a = w / h;
      Object.assign(v.el.style, { left: x + 'px', top: y + 'px', width: w + 'px', height: h + 'px' });
      if (v.sil) { const hh = Math.max(0.36, 0.82 / a); Object.assign(sil, { top: hh, bottom: -hh, left: -hh * a, right: hh * a }); }
      v.cam.aspect = a; v.cam.updateProjectionMatrix();
    }
    const vf = (main.fov * PI) / 360, hf = Math.atan(Math.tan(vf) * main.aspect);
    const d = Math.max(0.85 / Math.tan(hf), 0.45 / Math.tan(vf)) + 0.6;
    main.position.set(d * 0.975, 0.12 + d * 0.2, -0.22); main.lookAt(0, 0.1, -0.22);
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
    if (drag === null) { if (idle > 0) idle -= dt; else pivot.rotation.y += dt * 0.28; }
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

export const KIT = { Spool };
