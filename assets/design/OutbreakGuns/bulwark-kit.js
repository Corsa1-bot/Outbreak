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

// BULWARK: heavy 7.62 wall-buy battle rifle. Origin = pistol-grip centre. Muzzle -Z at z -1.75, butt +Z at z +0.90.
function Bulwark(THREE) {
  const { B, C, S, G, X } = tools(THREE);
  const root = G(null, 'Bulwark');
  const H = G(root, 'Handle');
  const BY = 0.17, HW = 0.0575, SL = 0.371; // bore y, receiver half-width, sight-line y
  const AX = [0, 0, PI / 2]; // cylinder axis along X
  const AZ = [PI / 2, 0, 0]; // cylinder axis along Z
  const SIDES = [[1, 'R'], [-1, 'L']];
  const screw = (p, n, f, y, z, s, r = 0.011) => {
    C(p, n + 'Hole', 'Rubber', r, 0.004, f, y, z, ...AX);
    C(p, n, 'Steel', r * 0.6, 0.004, f + s * 0.0015, y, z, ...AX);
  };
  const screwZ = (p, n, x, y, f, r = 0.011) => {
    C(p, n + 'Hole', 'Rubber', r, 0.004, x, y, f, ...AZ);
    C(p, n, 'Steel', r * 0.6, 0.004, x, y, f + 0.0015, ...AZ);
  };
  const swivel = (n, y, z) => { // hangs down from y
    B(H, n + 'PostF', 'Steel', 0.01, 0.02, 0.01, 0, y - 0.01, z - 0.02);
    B(H, n + 'PostR', 'Steel', 0.01, 0.02, 0.01, 0, y - 0.01, z + 0.02);
    B(H, n + 'Bar', 'SteelWorn', 0.01, 0.01, 0.05, 0, y - 0.022, z);
  };

  let seed = 11; const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647 - 0.5); // deterministic ±0.5
  // one wandering WoodDark grain band (0.004 proud): pieces [x, y0, y1, z0, z1], each slightly tilted
  const band = (n, pieces, h) => pieces.forEach(([x, y0, y1, z0, z1], i) => {
    const L = z1 - z0;
    B(H, n + '_' + i, 'WoodDark', 0.004, h, L, x, (y0 + y1) / 2 + rnd() * 0.004, (z0 + z1) / 2, -Math.atan((y1 - y0) / L) + rnd() * 0.03);
  });
  const split = (z0, z1, n) => { const g = 0.012, L = (z1 - z0 - (n - 1) * g) / n; return Array.from({ length: n }, (_, i) => [z0 + i * (L + g), z0 + i * (L + g) + L]); };

  // ── Receiver (z -0.32..+0.18, y 0.07..0.27)
  B(H, 'Receiver', 'SteelDark', 0.115, 0.2, 0.5, 0, BY, -0.07);
  B(H, 'TopCover', 'Steel', 0.105, 0.02, 0.44, 0, 0.28, -0.08);
  B(H, 'TopCoverRail', 'SteelDark', 0.03, 0.008, 0.3, 0, 0.294, -0.12);
  C(H, 'TopCoverHinge', 'Steel', 0.008, 0.112, 0, 0.28, -0.3, ...AX);
  B(H, 'TopCoverWear', 'SteelWorn', 0.006, 0.006, 0.12, -0.0525, 0.29, -0.22, 0, 0, PI / 4);
  B(H, 'ReceiverSeam', 'Rubber', 0.117, 0.16, 0.003, 0, BY, 0.13);
  C(H, 'Trunnion', 'SteelDark', 0.042, 0.08, 0, BY, -0.36, ...AZ);
  B(H, 'StockTang', 'SteelDark', 0.1, 0.15, 0.015, 0, 0.19, 0.185);
  for (const [s, k] of SIDES) {
    B(H, 'ReceiverBevelTop' + k, 'SteelDark', 0.014, 0.014, 0.5, s * HW, 0.27, -0.07, 0, 0, PI / 4);
    B(H, 'ReceiverBevelLow' + k, 'SteelDark', 0.014, 0.014, 0.5, s * HW, 0.07, -0.07, 0, 0, PI / 4);
    B(H, 'SidePlate' + k, 'Steel', 0.008, 0.06, 0.4, s * 0.0615, 0.12, -0.1);
    B(H, 'SidePlateTrim' + k, 'SteelDark', 0.006, 0.008, 0.4, s * 0.067, 0.146, -0.1);
    screw(H, 'SidePlateScrew' + k, s * 0.0655, 0.115, -0.27, s);
    [-0.14, -0.22].forEach((z, i) => { // rounded slots
      B(H, 'PlateSlot' + k + i, 'Rubber', 0.004, 0.014, 0.05, s * 0.0655, 0.12, z);
      C(H, 'PlateSlotEndF' + k + i, 'Rubber', 0.007, 0.004, s * 0.0655, 0.12, z - 0.025, ...AX);
      C(H, 'PlateSlotEndR' + k + i, 'Rubber', 0.007, 0.004, s * 0.0655, 0.12, z + 0.025, ...AX);
    });
  }
  C(H, 'TriggerPinF', 'Steel', 0.007, 0.141, 0, 0.105, -0.06, ...AX);
  C(H, 'TriggerPinR', 'Steel', 0.007, 0.141, 0, 0.105, 0.06, ...AX);
  // ejection port (right) with open spring dust cover
  B(H, 'EjectionPortRecess', 'Rubber', 0.006, 0.06, 0.16, 0.0565, 0.19, -0.1);
  B(H, 'BoltFace', 'Steel', 0.004, 0.036, 0.1, 0.058, 0.19, -0.1);
  C(H, 'DustCoverHinge', 'Steel', 0.006, 0.17, 0.0605, 0.157, -0.1, ...AZ);
  [-0.045, -0.035, -0.025].forEach((z, i) => C(H, 'DustCoverSpring' + i, 'SteelWorn', 0.0085, 0.004, 0.0605, 0.157, z, ...AZ));
  B(H, 'DustCoverSpringTail', 'SteelWorn', 0.003, 0.02, 0.003, 0.066, 0.165, -0.035, 0, 0, -1);
  B(H, 'PortSeamTop', 'Rubber', 0.003, 0.003, 0.17, 0.0585, 0.2225, -0.1);
  B(H, 'PortSeamF', 'Rubber', 0.003, 0.066, 0.003, 0.0585, 0.19, -0.1835);
  B(H, 'PortSeamR', 'Rubber', 0.003, 0.066, 0.003, 0.0585, 0.19, -0.0165);
  B(H, 'DustCover', 'Steel', 0.005, 0.06, 0.16, 0.0857, 0.1732, -0.1, 0, 0, -1);
  B(H, 'CaseDeflector', 'SteelDark', 0.016, 0.07, 0.03, 0.064, 0.19, 0);
  // rear aperture sight: ring top = SL
  const RY = SL - 0.025, RZ = 0.12;
  B(H, 'RearSightBase', 'SteelDark', 0.07, 0.02, 0.05, 0, 0.3, RZ);
  B(H, 'RearSightStem', 'SteelDark', 0.016, 0.014, 0.012, 0, 0.316, RZ);
  // a round ring, not six blocks with gaps (user 2026-11-27): 20 segments, each a touch longer than its chord so they
  // overlap; a thin inner ring makes the round aperture you look through
  const ring = (name, m, r, t, d, n) => {
    for (let i = 0; i < n; i++) {
      const a = PI / 2 + i * 2 * PI / n;
      B(H, name + i, m, 2 * r * Math.sin(PI / n) * 1.18, t, d, r * Math.cos(a), RY + r * Math.sin(a), RZ, 0, 0, a + PI / 2);
    }
  };
  ring('RearSightDrum', 'Steel', 0.019, 0.01, 0.012, 20);
  ring('RearSightAperture', 'Rubber', 0.0125, 0.004, 0.004, 16);
  // Outbreak: the aim line runs through the aperture centre (Rig picks RearSightNotch; top = RY)
  B(H, 'RearSightNotch', 'Glass', 0.004, 0.004, 0.002, 0, RY - 0.002, RZ);
  for (const [s, k] of SIDES) B(H, 'RearSightEar' + k, 'Steel', 0.01, 0.055, 0.045, s * 0.034, 0.3375, RZ);
  C(H, 'ElevationKnob', 'Steel', 0.015, 0.018, 0.048, 0.33, RZ, ...AX);
  C(H, 'ElevationKnobCap', 'SteelWorn', 0.011, 0.004, 0.058, 0.33, RZ, ...AX);
  // magazine well + brass block marking each flank (V-notch cut), mag release
  B(H, 'MagWellFront', 'SteelDark', 0.105, 0.08, 0.015, 0, 0.035, -0.2725);
  B(H, 'MagWellRear', 'SteelDark', 0.105, 0.08, 0.015, 0, 0.035, -0.1275);
  for (const [s, k] of SIDES) {
    B(H, 'MagWell' + k, 'SteelDark', 0.015, 0.08, 0.16, s * 0.045, 0.035, -0.2);
    B(H, 'MagWellMark' + k, 'Accent', 0.005, 0.06, 0.1, s * 0.055, 0.035, -0.19);
    B(H, 'MagWellMarkCut' + k, 'Rubber', 0.006, 0.03, 0.03, s * 0.055, 0.035, -0.14, PI / 4);
  }
  C(H, 'MagReleaseHole', 'Rubber', 0.011, 0.004, 0.0535, 0.035, -0.262, ...AX);
  C(H, 'MagRelease', 'SteelWorn', 0.007, 0.006, 0.0555, 0.035, -0.262, ...AX);
  // selector (left) + three detent dots
  C(H, 'SelectorPivot', 'SteelDark', 0.016, 0.008, -0.068, 0.12, 0, ...AX);
  B(H, 'SelectorLever', 'Steel', 0.006, 0.012, 0.05, -0.074, 0.12, -0.02);
  [[0.143, -0.023], [0.12, -0.032], [0.097, -0.023]].forEach(([y, z], i) => S(H, 'SelectorDot' + i, 'Accent', 0.0045, -0.0655, y, z));
  B(H, 'ChargingSlot', 'Rubber', 0.004, 0.016, 0.2, -0.0585, 0.225, -0.19);

  // ── Barrel, gas block, front sight, slotted flash hider
  C(H, 'Barrel', 'SteelDark', 0.03, 1.23, 0, BY, -0.935, ...AZ);
  C(H, 'GasTube', 'Steel', 0.009, 0.35, 0, 0.205, -1.11, ...AZ);
  B(H, 'GasBlock', 'SteelDark', 0.08, 0.085, 0.08, 0, 0.1725, -1.3);
  C(H, 'GasRegulator', 'Steel', 0.016, 0.02, 0.05, 0.17, -1.3, ...AX);
  C(H, 'GasRegulatorCap', 'SteelWorn', 0.012, 0.004, 0.061, 0.17, -1.3, ...AX);
  // front sight: post top 0.07 above the bore, two protective ears
  B(H, 'FrontSightBase', 'Steel', 0.056, 0.006, 0.05, 0, 0.218, -1.3);
  // Outbreak: a front sight tower whose post top meets the aperture line (RY); at BY + 0.07 it sat 0.1 low and
  // tipped the gun ~4 deg in ADS
  const FH = RY - 0.221;
  B(H, 'FrontSightPost', 'Steel', 0.016, FH, 0.012, 0, 0.221 + FH / 2, -1.3);
  for (const [s, k] of SIDES) B(H, 'FrontSightEar' + k, 'Steel', 0.008, FH * 0.92, 0.045, s * 0.024, 0.221 + FH * 0.46, -1.3);
  C(H, 'FlashHiderBase', 'SteelDark', 0.042, 0.05, 0, BY, -1.575, ...AZ);
  C(H, 'FlashHiderCore', 'Rubber', 0.024, 0.13, 0, BY, -1.665, ...AZ);
  for (let i = 0; i < 6; i++) {
    const a = PI / 6 + i * PI / 3;
    B(H, 'FlashHiderBar' + i, 'SteelDark', 0.022, 0.016, 0.13, 0.033 * Math.cos(a), BY + 0.033 * Math.sin(a), -1.665, 0, 0, a + PI / 2);
  }
  C(H, 'FlashHiderRing', 'SteelDark', 0.042, 0.02, 0, BY, -1.74, ...AZ);
  C(H, 'FlashHiderWear', 'SteelWorn', 0.0425, 0.004, 0, BY, -1.748, ...AZ);

  // ── Wood handguard (z -0.40..-0.95): WoodLight body, Wood belly + palm swell, wandering grain, vent slots
  B(H, 'Handguard', 'WoodLight', 0.12, 0.11, 0.55, 0, 0.18, -0.675);
  B(H, 'HandguardBelly', 'Wood', 0.1, 0.02, 0.45, 0, 0.118, -0.66);
  for (const [s, k] of SIDES) {
    B(H, 'HandguardBevelTop' + k, 'WoodLight', 0.014, 0.014, 0.53, s * 0.06, 0.235, -0.675, 0, 0, PI / 4);
    B(H, 'HandguardBevelLow' + k, 'Wood', 0.014, 0.014, 0.53, s * 0.06, 0.125, -0.675, 0, 0, PI / 4);
    B(H, 'HandguardSwell' + k, 'Wood', 0.008, 0.03, 0.4, s * 0.064, 0.145, -0.67);
    [-0.52, -0.675, -0.83].forEach((z, i) => {
      B(H, 'VentSlot' + k + i, 'Rubber', 0.004, 0.018, 0.07, s * 0.0605, 0.205, z);
      C(H, 'VentSlotEndF' + k + i, 'Rubber', 0.009, 0.004, s * 0.0605, 0.205, z - 0.035, ...AX);
      C(H, 'VentSlotEndR' + k + i, 'Rubber', 0.009, 0.004, s * 0.0605, 0.205, z + 0.035, ...AX);
    });
    [[0.228, 0.006, 3], [0.188, 0.01, 2], [0.176, 0.008, 4], [0.165, 0.006, 3]].forEach(([y, h, n], bi) =>
      band('HandguardGrain' + k + bi, split(-0.93, -0.425, n).map(([a, b]) => [s * 0.062, y + rnd() * 0.004, y + rnd() * 0.004, a, b]), h));
    band('SwellGrain' + k, split(-0.86, -0.48, 2).map(([a, b]) => [s * 0.07, 0.145 + rnd() * 0.004, 0.145 + rnd() * 0.004, a, b]), 0.006);
  }
  B(H, 'HandguardBandRear', 'Steel', 0.13, 0.125, 0.03, 0, 0.18, -0.405);
  B(H, 'HandguardBandFront', 'Steel', 0.13, 0.125, 0.035, 0, 0.18, -0.95);
  C(H, 'BandPinRear', 'SteelWorn', 0.007, 0.134, 0, 0.18, -0.405, ...AX);
  C(H, 'BandPinFront', 'SteelWorn', 0.007, 0.134, 0, 0.18, -0.95, ...AX);
  swivel('SwivelFront', 0.1175, -0.95);

  // ── Folding bipod: clamp ahead of the front band, legs folded forward under the barrel
  B(H, 'BipodClamp', 'SteelDark', 0.08, 0.06, 0.05, 0, 0.15, -1.03);
  B(H, 'BipodStrap', 'Steel', 0.066, 0.012, 0.04, 0, 0.205, -1.03);
  C(H, 'BipodClampScrew', 'Steel', 0.01, 0.1, 0, 0.16, -1.03, ...AX);
  B(H, 'BipodYoke', 'SteelDark', 0.09, 0.025, 0.04, 0, 0.11, -1.03);
  C(H, 'BipodPivot', 'Steel', 0.007, 0.104, 0, 0.105, -1.03, ...AX);
  C(H, 'BipodSpring', 'Steel', 0.006, 0.04, 0, 0.095, -1.065, ...AX);
  C(H, 'BipodSpringCoilL', 'Steel', 0.009, 0.004, -0.01, 0.095, -1.065, ...AX);
  C(H, 'BipodSpringCoilR', 'Steel', 0.009, 0.004, 0.01, 0.095, -1.065, ...AX);
  for (const [s, k] of SIDES) {
    B(H, 'BipodLeg' + k, 'SteelDark', 0.024, 0.024, 0.3, s * 0.032, 0.095, -1.19);
    B(H, 'BipodLegExt' + k, 'Steel', 0.017, 0.017, 0.1, s * 0.032, 0.095, -1.39);
    S(H, 'BipodFoot' + k, 'Rubber', 0.02, s * 0.032, 0.095, -1.44);
  }

  // ── Wood stock: 4 stepped segments (0.10 → 0.17 tall, comb at y 0.26), pistol-grip wrist, sloped Wood underline
  const SEG = [[0.085, 0.1, 0.26, 0.16], [0.095, 0.125, 0.43, 0.18], [0.1, 0.15, 0.61, 0.18], [0.1, 0.17, 0.79, 0.18]]; // w, h, zc, len
  SEG.forEach(([w, h, z, l], i) => {
    B(H, 'StockSeg' + i, 'WoodLight', w, h, l, 0, 0.26 - h / 2, z);
    for (const [s, k] of SIDES) B(H, 'StockBevel' + k + i, 'WoodLight', 0.012, 0.012, l, s * w / 2, 0.26, z, 0, 0, PI / 4);
  });
  B(H, 'StockUnderline', 'Wood', 0.104, 0.035, 0.55, 0, 0.1325, 0.61, 0.083);
  B(H, 'WristSwell', 'Wood', 0.08, 0.05, 0.14, 0, 0.155, 0.25, -0.45);
  B(H, 'CheekSwell', 'Wood', 0.012, 0.06, 0.28, -0.056, 0.215, 0.66);
  B(H, 'CheekSwellCrown', 'WoodLight', 0.006, 0.04, 0.2, -0.065, 0.215, 0.66);
  B(H, 'WristWearTop', 'WoodDark', 0.06, 0.004, 0.07, 0, 0.262, 0.23);
  const LO = [0.17, 0.155, 0.14], FACE = [0.0475, 0.05, 0.05], ZC = [0.43, 0.61, 0.79];
  for (const [s, k] of SIDES) {
    B(H, 'WristWear' + k, 'WoodDark', 0.004, 0.018, 0.05, s * 0.0445, 0.25, 0.21);
    // checkering: 4 x 7 raised diamonds on a dark bed inside a thin border
    const cx = s * 0.0425, CY = 0.205, CZ = 0.265;
    B(H, 'CheckerBed' + k, 'WoodDark', 0.002, 0.056, 0.095, cx + s * 0.001, CY, CZ);
    B(H, 'CheckerBorderTop' + k, 'Wood', 0.004, 0.004, 0.103, cx + s * 0.002, CY + 0.03, CZ);
    B(H, 'CheckerBorderLow' + k, 'Wood', 0.004, 0.004, 0.103, cx + s * 0.002, CY - 0.03, CZ);
    B(H, 'CheckerBorderF' + k, 'Wood', 0.004, 0.064, 0.004, cx + s * 0.002, CY, CZ - 0.0495);
    B(H, 'CheckerBorderR' + k, 'Wood', 0.004, 0.064, 0.004, cx + s * 0.002, CY, CZ + 0.0495);
    for (let r = 0; r < 4; r++) for (let c = 0; c < 7; c++)
      B(H, `Checker${k}${r}${c}`, 'WoodLight', 0.004, 0.0085, 0.0085, cx + s * 0.002, CY + (r - 1.5) * 0.013, CZ + (c - 3) * 0.013, PI / 4);
    // grain: 6 bands following the taper, broken at the segment steps
    [[0.16, 0.006, 0, 2], [0.3, 0.01, 1, 2], [0.44, 0.008, 0, 1], [0.58, 0.012, 0, 2], [0.72, 0.006, 1, 2], [0.86, 0.008, 0, 2]].forEach(([fr, h, a, b], bi) => {
      const ys = LO.map((lo) => 0.26 - fr * (0.26 - lo)), pieces = [];
      for (let j = a; j <= b; j++) {
        if (s < 0 && j >= 1 && ys[j] > 0.18 && ys[j] < 0.25) continue; // under the cheek swell
        const jn = Math.min(j + 1, 2), jp = Math.max(j - 1, 0), slope = (ys[jn] - ys[jp]) / ((jn - jp) * 0.18);
        pieces.push([s * (FACE[j] + 0.002), ys[j] - slope * 0.085, ys[j] + slope * 0.085, ZC[j] - 0.085, ZC[j] + 0.085]);
      }
      band('StockGrain' + k + bi, pieces, h);
    });
  }
  B(H, 'ButtPlate', 'Steel', 0.104, 0.18, 0.02, 0, 0.175, 0.89);
  B(H, 'ButtPlateHeelWear', 'SteelWorn', 0.104, 0.004, 0.02, 0, 0.264, 0.89);
  B(H, 'TrapDoorSeam', 'Rubber', 0.056, 0.076, 0.004, 0, 0.185, 0.901);
  B(H, 'TrapDoor', 'Steel', 0.05, 0.07, 0.006, 0, 0.185, 0.902);
  C(H, 'TrapDoorHinge', 'Steel', 0.005, 0.05, 0, 0.222, 0.904, ...AX);
  B(H, 'TrapDoorLatch', 'SteelWorn', 0.02, 0.008, 0.004, 0, 0.153, 0.906);
  screwZ(H, 'ButtScrewTop', 0, 0.245, 0.9);
  screwZ(H, 'ButtScrewLow', 0, 0.115, 0.9);
  swivel('SwivelRear', 0.098, 0.8);

  // ── Pistol grip (same hand as the Pistol), steel cap
  const GP = G(H, 'PistolGrip', 0, 0, 0, RAKE);
  B(GP, 'GripCore', 'GripPolymer', 0.09, 0.28, 0.12);
  for (const [s, k] of SIDES) {
    B(GP, 'GripPanel' + k, 'Polymer', 0.008, 0.19, 0.09, s * 0.049, -0.025, 0.008);
    screw(GP, 'GripScrew' + k, s * 0.053, 0.03, 0.008, s, 0.009);
  }
  C(GP, 'FingerBumpA', 'GripPolymer', 0.017, 0.086, 0, -0.07, -0.062, ...AX);
  C(GP, 'FingerBumpB', 'GripPolymer', 0.017, 0.086, 0, -0.01, -0.062, ...AX);
  B(GP, 'GripCap', 'Steel', 0.098, 0.022, 0.13, 0, -0.15, 0.002);
  C(GP, 'GripCapScrew', 'SteelWorn', 0.008, 0.004, 0, -0.162, 0.002);

  // ── Trigger guard + trigger (brass)
  B(H, 'GuardFront', 'Accent', 0.04, 0.11, 0.018, 0, 0.015, -0.122);
  B(H, 'GuardBottom', 'Accent', 0.04, 0.016, 0.1, 0, -0.038, -0.08);
  B(H, 'GuardCorner', 'Accent', 0.04, 0.02, 0.02, 0, -0.033, -0.117, PI / 4);
  B(H, 'Trigger', 'Accent', 0.02, 0.06, 0.018, 0, 0.04, -0.085, 0.15);
  B(H, 'TriggerShoe', 'Accent', 0.022, 0.03, 0.02, 0, 0.0, -0.08, -0.2);
  B(H, 'TriggerSlot', 'Rubber', 0.03, 0.004, 0.05, 0, 0.0685, -0.085);

  // ── Mag: 20-round straight steel box 0.075 x 0.32 x 0.13, canted 0.08 rad forward about the well
  const MG = G(root, 'Mag');
  const MC = G(MG, 'MagCant', 0, 0.06, -0.2, 0.08);
  B(MC, 'MagBody', 'Steel', 0.075, 0.32, 0.13, 0, -0.16, 0);
  for (const [s, k] of SIDES) {
    B(MC, 'MagPanel' + k, 'SteelDark', 0.003, 0.25, 0.1, s * 0.039, -0.175, 0);
    [-0.03, 0, 0.03].forEach((z, i) => B(MC, 'MagRib' + k + i, 'Steel', 0.004, 0.23, 0.01, s * 0.0425, -0.175, z));
    B(MC, 'MagFeedLip' + k, 'Steel', 0.012, 0.01, 0.1, s * 0.025, 0.004, 0);
    C(MC, 'MagBaseDimple' + k, 'Rubber', 0.007, 0.004, s * 0.045, -0.331, 0.02, ...AX);
  }
  C(MC, 'MagTopRound', 'Brass', 0.014, 0.11, -0.01, -0.006, -0.005, ...AZ);
  B(MC, 'MagBasePlate', 'SteelDark', 0.09, 0.022, 0.15, 0, -0.331, 0);
  B(MC, 'MagBaseToe', 'SteelDark', 0.09, 0.014, 0.012, 0, -0.326, -0.081);
  B(MC, 'MagBaseWear', 'SteelWorn', 0.09, 0.004, 0.004, 0, -0.342, 0.075, PI / 4);

  // ── Bolt: charging handle on the LEFT receiver front, folded flat
  const BO = G(root, 'Bolt');
  B(BO, 'ChargingBase', 'SteelDark', 0.012, 0.026, 0.03, -0.064, 0.225, -0.27);
  C(BO, 'ChargingHinge', 'Steel', 0.004, 0.03, -0.069, 0.225, -0.282);
  B(BO, 'ChargingLever', 'Steel', 0.008, 0.02, 0.075, -0.072, 0.225, -0.23);
  C(BO, 'ChargingKnob', 'SteelDark', 0.013, 0.016, -0.078, 0.225, -0.2, ...AX);
  C(BO, 'ChargingKnobWear', 'SteelWorn', 0.009, 0.004, -0.0875, 0.225, -0.2, ...AX);

  // ── Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.75);
  X(root, 'LeftGrip', 0, 0.1, -0.62);
  X(root, 'EjectionPort', 0.06, 0.19, -0.1);
  return root;
}

// ── Scene: turntable + optic and magazine close-ups. mountScene(THREE, hostElement, { RoomEnvironment }?)
export function mountScene(THREE, host, { RoomEnvironment } = {}) {
  if (getComputedStyle(host).position === 'static') host.style.position = 'relative';
  Object.assign(host.style, { overflow: 'hidden', background: '#131518' });
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
  renderer.setScissorTest(true);
  Object.assign(renderer.domElement.style, { position: 'absolute', inset: '0', width: '100%', height: '100%', display: 'block' });
  host.appendChild(renderer.domElement);
  const env = RoomEnvironment ? new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture : null;

  const prep = (gun) => { let n = 0; gun.traverse((o) => { if (o.isMesh) { n++; if (o.material.transparent) o.castShadow = false; } }); return n; };
  const stage = (bg) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(bg);
    if (env) { sc.environment = env; sc.environmentIntensity = 0.3; }
    sc.add(new THREE.HemisphereLight(0x8a96a8, 0x1a1712, 0.7));
    const key = new THREE.DirectionalLight(0xffdca8, 2.6); key.position.set(2.5, 3.5, 1.2); key.castShadow = true;
    key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -1.6, right: 1.6, top: 1.6, bottom: -1.6, near: 0.5, far: 10 });
    key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
    const rim = new THREE.DirectionalLight(0x86aee0, 1.6); rim.position.set(-2.5, 1.6, -2.5);
    sc.add(key, rim); return sc;
  };

  // main turntable
  const main = stage(0x131518);
  const FLOOR = -0.34;
  const grid = new THREE.GridHelper(6, 6, 0x4b5057, 0x2b2f34); grid.position.y = FLOOR; main.add(grid);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.5 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR - 0.001; floor.receiveShadow = true; main.add(floor);
  const spin = new THREE.Group(); main.add(spin);
  const gun = Bulwark(THREE); gun.position.z = 0.425; spin.add(gun); // pivot on the gun's length centre
  const parts = prep(gun);
  // grey grip reference block beside the grip (0.3 to the left), same height/rake
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8e8e8e, roughness: 0.9 }));
  ref.name = 'RefBlock'; ref.position.set(-0.3, 0, 0.425); ref.rotation.x = RAKE; ref.castShadow = true; spin.add(ref);
  const camMain = new THREE.PerspectiveCamera(28, 1, 0.05, 50);
  camMain.position.set(3.7, 0.6, 0); camMain.lookAt(0, 0.08, 0);

  // close-ups (static second instance)
  const close = stage(0x0f1114);
  const gun2 = Bulwark(THREE); prep(gun2); close.add(gun2);
  const camRecv = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const camBipod = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const back = new THREE.PointLight(0xffd6a0, 0.8, 1.5, 1.5); back.position.set(-0.45, 0.35, -0.1); close.add(back);

  // labels
  const lab = (txt) => {
    const d = document.createElement('div'); d.textContent = txt;
    Object.assign(d.style, { position: 'absolute', font: '11px/1.4 ui-monospace, Menlo, Consolas, monospace', letterSpacing: '0.12em', textTransform: 'uppercase', color: '#a3a9b0', pointerEvents: 'none', whiteSpace: 'pre' });
    host.appendChild(d); return d;
  };
  const lMain = lab(`Bulwark · wall-buy battle rifle · 7.62\n${parts} parts · 1-stud grid · grey = grip ref`);
  const lA = lab('Receiver · charging handle (left)'), lB = lab('Folded bipod');
  const lines = [0, 1].map(() => { const d = document.createElement('div'); Object.assign(d.style, { position: 'absolute', background: '#2a2e33', pointerEvents: 'none' }); host.appendChild(d); return d; });

  let W = 1, Hh = 1, L;
  const layout = (w, h) => w >= h * 1.1
    ? { main: [0, 0, w * 0.64, h], a: [w * 0.64, 0, w * 0.36, h / 2], b: [w * 0.64, h / 2, w * 0.36, h / 2], v: true }
    : { main: [0, 0, w, h * 0.58], a: [0, h * 0.58, w / 2, h * 0.42], b: [w / 2, h * 0.58, w / 2, h * 0.42], v: false };
  const resize = () => {
    W = host.clientWidth || 1; Hh = host.clientHeight || 1; renderer.setSize(W, Hh, false); L = layout(W, Hh);
    const at = (el, r) => Object.assign(el.style, { left: r[0] + 16 + 'px', top: r[1] + 14 + 'px' });
    at(lMain, L.main); at(lA, L.a); at(lB, L.b);
    if (L.v) { Object.assign(lines[0].style, { left: L.a[0] + 'px', top: '0', width: '1px', height: Hh + 'px' }); Object.assign(lines[1].style, { left: L.a[0] + 'px', top: L.b[1] + 'px', width: L.a[2] + 'px', height: '1px' }); }
    else { Object.assign(lines[0].style, { left: '0', top: L.a[1] + 'px', width: W + 'px', height: '1px' }); Object.assign(lines[1].style, { left: L.b[0] + 'px', top: L.b[1] + 'px', width: '1px', height: L.b[3] + 'px' }); }
  };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();

  const draw = (sc, cam, [x, y, w, h]) => {
    const gy = Hh - y - h; renderer.setViewport(x, gy, w, h); renderer.setScissor(x, gy, w, h);
    cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.render(sc, cam);
  };
  let raf;
  const t0 = performance.now();
  const tick = () => {
    const t = (performance.now() - t0) / 1000;
    spin.rotation.y = t * 0.25;
    const sw = Math.sin(t * 0.4) * 0.06;
    { // fit each close-up to its panel aspect: dir = view direction from target, hw/hh = half-extents to keep in frame
      const fit = (cam, [, , w, h], t, dir, hw, hh) => {
        const tv = Math.tan(17 * PI / 180), d = 1.15 * Math.max(hh / tv, hw / (tv * (w / h)));
        const n = Math.hypot(...dir); cam.position.set(t[0] + dir[0] / n * d, t[1] + dir[1] / n * d, t[2] + dir[2] / n * d); cam.lookAt(...t);
      };
      fit(camRecv, L.a, [0, 0.05, -0.12], [-0.85 - sw, 0.3, -0.5 + sw], 0.4, 0.4);
      fit(camBipod, L.b, [0, 0.1, -1.23], [0.75 + sw, -0.18, 0.28], 0.32, 0.2);
    }
    { // fit the full 1.95-stud length + ref block in any aspect
      const [, , w, h] = L.main, tv = Math.tan(14 * PI / 180);
      const d = Math.max(0.8 / tv, 1.6 / (tv * (w / h)));
      camMain.position.set(d, 0.6 * d / 3.7, 0); camMain.lookAt(0, 0.08, 0);
    }
    draw(main, camMain, L.main); draw(close, camRecv, L.a); draw(close, camBipod, L.b);
    raf = requestAnimationFrame(tick);
  };
  tick();
  return () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); host.innerHTML = ''; };
}

export const KIT = { Bulwark };
