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

// KESTREL: bullpup box assault rifle. Origin = pistol-grip centre. Muzzle -Z at z -1.15, butt +Z at z +0.80.
function Kestrel(THREE) {
  const { B, C, S, G, X } = tools(THREE, { Furniture: 0x4e5638, Accent: 0xb88e40 });
  const root = G(null, 'Kestrel');
  const H = G(root, 'Handle');
  const BY = 0.15, OY = 0.37, HW = 0.055;
  const AX = [0, 0, PI / 2]; // cylinder axis along X
  const AZ = [PI / 2, 0, 0]; // cylinder axis along Z
  const SIDES = [[1, 'R'], [-1, 'L']];
  // recessed screw on a side face at x = f (s = +1 right, -1 left)
  const screw = (p, n, f, y, z, s, r = 0.011) => {
    C(p, n + 'Hole', 'Rubber', r, 0.004, f, y, z, ...AX);
    C(p, n, 'Steel', r * 0.6, 0.004, f + s * 0.0015, y, z, ...AX);
  };
  const screwZ = (p, n, x, y, f, r = 0.011) => {
    C(p, n + 'Hole', 'Rubber', r, 0.004, x, y, f, ...AZ);
    C(p, n, 'Steel', r * 0.6, 0.004, x, y, f + 0.0015, ...AZ);
  };
  const sling = (n, f, y, z, s) => {
    B(H, n + 'PostF', 'Steel', 0.022, 0.01, 0.01, f + s * 0.011, y, z - 0.025);
    B(H, n + 'PostR', 'Steel', 0.022, 0.01, 0.01, f + s * 0.011, y, z + 0.025);
    B(H, n + 'Bar', 'SteelWorn', 0.01, 0.01, 0.06, f + s * 0.024, y, z);
  };

  // ── Shell: one olive body, butt to the front of the grip (z -0.30..+0.76, pad to +0.80)
  B(H, 'Shell', 'Furniture', 0.11, 0.22, 1.06, 0, 0.16, 0.23);
  B(H, 'ShellToe', 'Furniture', 0.106, 0.07, 0.36, 0, 0.035, 0.58, 0.2);
  B(H, 'ShellNoseCap', 'Polymer', 0.114, 0.224, 0.02, 0, 0.16, -0.29);
  B(H, 'ShellSeam', 'Rubber', 0.112, 0.2, 0.003, 0, 0.16, -0.13);
  for (const [s, k] of SIDES) {
    B(H, 'ShellBevelTop' + k, 'Furniture', 0.014, 0.014, 1.04, s * HW, 0.27, 0.23, 0, 0, PI / 4);
    B(H, 'ShellBevelLow' + k, 'Furniture', 0.014, 0.014, 0.44, s * HW, 0.05, -0.07, 0, 0, PI / 4);
    // raised near-black side plate over the rear half, sawtooth front edge, tan trim rails, one bold chevron
    B(H, 'SidePlate' + k, 'Polymer', 0.015, 0.15, 0.5, s * 0.0625, 0.165, 0.49);
    [0.115, 0.165, 0.215].forEach((y, i) => B(H, 'PlateTooth' + k + i, 'Polymer', 0.015, 0.03, 0.03, s * 0.0625, y, 0.24, PI / 4));
    B(H, 'PlateTrimTop' + k, 'Accent', 0.008, 0.012, 0.46, s * 0.074, 0.234, 0.5);
    B(H, 'PlateTrimLow' + k, 'Accent', 0.008, 0.012, 0.46, s * 0.074, 0.096, 0.5);
    B(H, 'ChevronUp' + k, 'Accent', 0.004, 0.026, 0.11, s * 0.072, 0.19, 0.5, -0.5);
    B(H, 'ChevronLow' + k, 'Accent', 0.004, 0.026, 0.11, s * 0.072, 0.14, 0.5, 0.5);
    B(H, 'ChevronTip' + k, 'Accent', 0.004, 0.026, 0.026, s * 0.072, 0.165, 0.452, PI / 4);
    screw(H, 'PlateScrewF' + k, s * 0.07, 0.165, 0.3, s);
    screw(H, 'PlateScrewR' + k, s * 0.07, 0.165, 0.7, s);
  }
  // ejection port (right) + case deflector; blanked port (left)
  B(H, 'EjectionPortRecess', 'Rubber', 0.006, 0.07, 0.12, 0.054, 0.17, 0.12);
  B(H, 'BoltFace', 'Steel', 0.004, 0.036, 0.08, 0.0555, 0.17, 0.125);
  B(H, 'PortLipTop', 'Polymer', 0.01, 0.012, 0.14, 0.058, 0.211, 0.12);
  B(H, 'PortLipLow', 'Polymer', 0.01, 0.012, 0.14, 0.058, 0.129, 0.12);
  B(H, 'CaseDeflector', 'Polymer', 0.02, 0.09, 0.03, 0.062, 0.17, 0.205);
  B(H, 'PortCoverL', 'Polymer', 0.008, 0.07, 0.12, -0.058, 0.17, 0.12);
  // magazine well collar + release
  B(H, 'MagWellFront', 'Polymer', 0.1, 0.03, 0.025, 0, 0.04, 0.17);
  B(H, 'MagWellRear', 'Polymer', 0.1, 0.03, 0.025, 0, 0.04, 0.41);
  for (const [s, k] of SIDES) B(H, 'MagWell' + k, 'Polymer', 0.015, 0.03, 0.265, s * 0.045, 0.04, 0.29);
  B(H, 'MagReleaseGuard', 'Polymer', 0.07, 0.022, 0.05, 0, 0.022, 0.445);
  B(H, 'MagRelease', 'Accent', 0.04, 0.012, 0.03, 0, 0.008, 0.447);
  // cheek rest ridge
  B(H, 'CheekRest', 'Furniture', 0.076, 0.028, 0.5, 0, 0.284, 0.45);
  B(H, 'CheekTrim', 'Accent', 0.026, 0.006, 0.42, 0, 0.301, 0.45);
  for (const [s, k] of SIDES) B(H, 'CheekBevel' + k, 'Furniture', 0.012, 0.012, 0.5, s * 0.038, 0.298, 0.45, 0, 0, PI / 4);
  // butt: tan spacer, rubber pad, two screws
  B(H, 'ButtSpacer', 'Accent', 0.112, 0.3, 0.008, 0, 0.115, 0.762);
  B(H, 'ButtPad', 'Rubber', 0.116, 0.31, 0.034, 0, 0.115, 0.783);
  screwZ(H, 'ButtScrewTop', 0, 0.21, 0.8);
  screwZ(H, 'ButtScrewLow', 0, 0.02, 0.8);
  sling('SlingFront', -HW, 0.22, -0.22, -1);
  sling('SlingRear', -0.07, 0.165, 0.63, -1);

  // ── Handguard, barrel, gas block, flash hider
  B(H, 'Handguard', 'Furniture', 0.1, 0.13, 0.28, 0, 0.14, -0.44);
  B(H, 'HandguardCap', 'Polymer', 0.106, 0.136, 0.02, 0, 0.14, -0.58);
  for (const [s, k] of SIDES) {
    B(H, 'HandguardBevel' + k, 'Furniture', 0.012, 0.012, 0.27, s * 0.05, 0.205, -0.44, 0, 0, PI / 4);
    B(H, 'HandguardPlate' + k, 'Polymer', 0.008, 0.07, 0.2, s * 0.053, 0.145, -0.44);
    B(H, 'VentSlot' + k, 'Rubber', 0.004, 0.018, 0.12, s * 0.0575, 0.145, -0.44);
    C(H, 'VentSlotEndF' + k, 'Rubber', 0.009, 0.004, s * 0.0575, 0.145, -0.5, ...AX);
    C(H, 'VentSlotEndR' + k, 'Rubber', 0.009, 0.004, s * 0.0575, 0.145, -0.38, ...AX);
  }
  C(H, 'Barrel', 'SteelDark', 0.026, 0.72, 0, BY, -0.66, ...AZ);
  C(H, 'BarrelNut', 'Steel', 0.034, 0.03, 0, BY, -0.605, ...AZ);
  C(H, 'GasTube', 'Steel', 0.011, 0.17, 0, 0.198, -0.67, ...AZ);
  B(H, 'GasBlock', 'SteelDark', 0.07, 0.1, 0.06, 0, 0.165, -0.76);
  B(H, 'GasBlockCap', 'Steel', 0.056, 0.01, 0.048, 0, 0.219, -0.76);
  B(H, 'GasBlockWear', 'SteelWorn', 0.072, 0.008, 0.008, 0, 0.212, -0.788, PI / 4);
  screw(H, 'GasScrew', 0.035, 0.15, -0.76, 1, 0.009);
  C(H, 'FlashHiderBase', 'SteelDark', 0.035, 0.04, 0, BY, -1.04, ...AZ);
  C(H, 'FlashHiderFlat', 'Steel', 0.037, 0.008, 0, BY, -1.026, ...AZ);
  C(H, 'FlashHiderBore', 'Rubber', 0.013, 0.09, 0, BY, -1.105, ...AZ);
  for (let i = 0; i < 3; i++) {
    const a = PI / 2 + i * 2 * PI / 3, x = 0.024 * Math.cos(a), y = BY + 0.024 * Math.sin(a);
    B(H, 'Prong' + i, 'SteelDark', 0.022, 0.022, 0.09, x, y, -1.105, 0, 0, a);
    B(H, 'ProngTip' + i, 'SteelWorn', 0.023, 0.023, 0.006, x, y, -1.148, 0, 0, a);
  }

  // ── Built-in carry-handle optic (z -0.55..+0.05)
  // Outbreak: the optic is hollow along the aim line (walls + stave tubes); solid, it filled the ADS view
  const tube = (n, m, r, len, z, k = 10, t = 0.006) => {
    for (let i = 0; i < k; i++) {
      const a = i * 2 * PI / k;
      B(H, n + i, m, 2 * r * Math.sin(PI / k) + 0.002, t, len, Math.sin(a) * (r - t / 2), OY + Math.cos(a) * (r - t / 2), z, 0, 0, -a);
    }
  };
  // housing walls pushed out to the tube (Play 2026-11-27: at +-0.026 / +-0.03 they left a 0.034 x 0.06 window, a tunnel
  // in the aimed view)
  B(H, 'OpticBodyTop', 'Polymer', 0.1, 0.016, 0.6, 0, OY + 0.052, -0.25);
  B(H, 'OpticBodyBottom', 'Polymer', 0.1, 0.016, 0.6, 0, OY - 0.052, -0.25);
  for (const [s, k] of SIDES) B(H, 'OpticBodySide' + k, 'Polymer', 0.012, 0.09, 0.6, s * 0.048, OY, -0.25);
  tube('ScopeTube', 'SteelDark', 0.045, 0.56, -0.25);
  tube('ObjectiveBell', 'Polymer', 0.052, 0.04, -0.53);
  C(H, 'ObjectiveLens', 'Glass', 0.041, 0.004, 0, OY, -0.551, ...AZ);
  tube('OcularRing', 'Polymer', 0.049, 0.03, 0.045);
  C(H, 'OcularLens', 'Glass', 0.04, 0.004, 0, OY, 0.061, ...AZ);
  for (let i = 0; i < 6; i++) {
    const a = i * PI / 3;
    B(H, 'Eyecup' + i, 'Rubber', 0.05, 0.014, 0.05, 0.044 * Math.cos(a), OY + 0.044 * Math.sin(a), 0.085, 0, 0, a + PI / 2);
  }
  // aim line: tops of both at OY + 0.005
  B(H, 'RearSightOptic', 'Glass', 0.01, 0.01, 0.004, 0, OY, 0.058);
  S(H, 'FrontSightDot', 'Glow', 0.006, 0, OY - 0.001, -0.547);
  B(H, 'OpticTopPlate', 'Furniture', 0.05, 0.01, 0.48, 0, 0.435, -0.25);
  B(H, 'OpticTopRail', 'Polymer', 0.022, 0.008, 0.42, 0, 0.444, -0.25);
  B(H, 'NotchBase', 'Polymer', 0.05, 0.03, 0.02, 0, 0.445, 0.02);
  B(H, 'NotchPostL', 'Polymer', 0.016, 0.014, 0.02, -0.017, 0.467, 0.02);
  B(H, 'NotchPostR', 'Polymer', 0.016, 0.014, 0.02, 0.017, 0.467, 0.02);
  B(H, 'FrontBlade', 'Polymer', 0.01, 0.016, 0.014, 0, 0.448, -0.47);
  B(H, 'FrontBladeTip', 'Accent', 0.011, 0.006, 0.015, 0, 0.459, -0.47);
  B(H, 'OpticEdgeWear', 'SteelWorn', 0.006, 0.006, 0.16, 0.035, 0.43, -0.25, 0, 0, PI / 4);
  for (const [s, k] of SIDES) B(H, 'OpticBevel' + k, 'Polymer', 0.012, 0.012, 0.56, s * 0.035, 0.31, -0.25, 0, 0, PI / 4);
  B(H, 'OpticFrontPost', 'Polymer', 0.07, 0.12, 0.08, 0, 0.26, -0.5);
  B(H, 'OpticRearPost', 'Polymer', 0.07, 0.05, 0.1, 0, 0.29, 0);
  for (const [s, k] of SIDES) {
    B(H, 'FrontPostPlate' + k, 'Furniture', 0.006, 0.08, 0.06, s * 0.038, 0.255, -0.5);
    screw(H, 'FrontPostScrew' + k, s * 0.041, 0.255, -0.5, s, 0.01);
  }
  screw(H, 'RearPostScrew', 0.035, 0.29, 0, 1, 0.01);
  B(H, 'ChargingRail', 'Polymer', 0.016, 0.036, 0.3, -0.043, 0.33, -0.3);
  B(H, 'ChargingSlot', 'Rubber', 0.004, 0.012, 0.26, -0.0515, 0.33, -0.3);

  // ── Pistol grip (same hand as the Pistol): 0.09 x 0.28 x 0.12, raked
  const GP = G(H, 'PistolGrip', 0, 0, 0, RAKE);
  B(GP, 'GripCore', 'GripPolymer', 0.09, 0.28, 0.12);
  for (const [s, k] of SIDES) {
    B(GP, 'GripPanel' + k, 'Polymer', 0.008, 0.19, 0.09, s * 0.049, -0.025, 0.008);
    B(GP, 'GripRibA' + k, 'GripPolymer', 0.004, 0.012, 0.07, s * 0.055, -0.07, 0.008);
    screw(GP, 'GripScrew' + k, s * 0.053, 0.05, 0.008, s, 0.009);
  }
  [-0.09, -0.035, 0.02].forEach((y, i) => C(GP, 'FingerBump' + i, 'GripPolymer', 0.017, 0.086, 0, y, -0.062, ...AX));
  B(GP, 'Backstrap', 'Furniture', 0.07, 0.22, 0.012, 0, -0.02, 0.064);
  B(GP, 'GripCap', 'Polymer', 0.098, 0.02, 0.13, 0, -0.145, 0.002);
  C(GP, 'LanyardPin', 'Steel', 0.006, 0.1, 0, -0.145, 0.045, ...AX);

  // ── Full-hand trigger guard (one moulded loop), trigger, ambi selector
  B(H, 'GuardFront', 'Furniture', 0.05, 0.2, 0.035, 0, -0.05, -0.255);
  B(H, 'GuardBottom', 'Furniture', 0.05, 0.03, 0.33, 0, -0.165, -0.1);
  B(H, 'GuardCorner', 'Furniture', 0.05, 0.034, 0.034, 0, -0.157, -0.247, PI / 4);
  for (const [s, k] of SIDES) B(H, 'GuardTrim' + k, 'Polymer', 0.006, 0.15, 0.016, s * 0.028, -0.04, -0.255);
  B(H, 'GuardWear', 'SteelWorn', 0.04, 0.05, 0.004, 0, -0.09, -0.2735);
  B(H, 'Trigger', 'Accent', 0.022, 0.075, 0.02, 0, 0.015, -0.12, 0.12);
  B(H, 'TriggerShoe', 'Accent', 0.024, 0.035, 0.022, 0, -0.03, -0.112, -0.25);
  B(H, 'TriggerSlot', 'Rubber', 0.032, 0.004, 0.06, 0, 0.0485, -0.12);
  C(H, 'TriggerPinRing', 'Rubber', 0.013, 0.112, 0, 0.08, -0.12, ...AX);
  C(H, 'TriggerPin', 'Steel', 0.007, 0.116, 0, 0.08, -0.12, ...AX);
  C(H, 'SelectorRod', 'SteelDark', 0.012, 0.124, 0, 0.1, 0.02, ...AX);
  for (const [s, k] of SIDES) C(H, 'Selector' + k, 'Accent', 0.017, 0.008, s * 0.06, 0.1, 0.02, ...AX);

  // ── Folding vertical foregrip (deployed down), hinge at z -0.42
  B(H, 'ForegripHinge', 'Polymer', 0.07, 0.022, 0.07, 0, 0.064, -0.42);
  C(H, 'ForegripKnuckle', 'Polymer', 0.015, 0.05, 0, 0.052, -0.44, ...AX);
  C(H, 'ForegripPin', 'Steel', 0.008, 0.076, 0, 0.052, -0.44, ...AX);
  C(H, 'ForegripLock', 'Accent', 0.01, 0.006, 0.036, 0.064, -0.4, ...AX);
  B(H, 'ForegripBody', 'GripPolymer', 0.06, 0.18, 0.07, 0, -0.045, -0.42);
  [-0.1, -0.055, -0.01].forEach((y, i) => C(H, 'ForegripGroove' + i, 'GripPolymer', 0.014, 0.058, 0, y, -0.455, ...AX));
  B(H, 'ForegripCap', 'Rubber', 0.066, 0.02, 0.076, 0, -0.14, -0.42);
  B(H, 'ForegripWear', 'SteelWorn', 0.05, 0.005, 0.005, 0, -0.13, -0.458, PI / 4);

  // ── Mag: curved smoky 30-rounder behind the grip, three segments curving forward
  const MG = G(root, 'Mag');
  const segs = [[0.12, 0, 0.07, 0.29, 2], [0.105, 0.12, -0.0396, 0.284, 3], [0.105, 0.26, -0.1376, 0.2652, 2]];
  segs.forEach(([h, rx, y, z, pairs], i) => {
    const g = G(MG, 'MagSeg' + i, 0, y, z, rx);
    B(g, 'MagBody' + i, 'MagPolymer', 0.07, h, 0.19);
    if (i > 0) { // seg 0 sits inside the well
      B(g, 'MagSpineF' + i, 'MagPolymer', 0.074, h, 0.012, 0, 0, -0.09);
      B(g, 'MagSpineB' + i, 'MagPolymer', 0.074, h, 0.012, 0, 0, 0.09);
    }
    for (let p = 0; p < pairs; p++) { // two staggered rows of brass
      C(g, `Round${i}_${p}L`, 'Brass', 0.0115, 0.13, -0.0125, h / 2 - 0.014 - p * 0.024, -0.015, ...AZ);
      C(g, `Round${i}_${p}R`, 'Brass', 0.0115, 0.13, 0.0125, h / 2 - 0.026 - p * 0.024, -0.015, ...AZ);
    }
    if (i === 0) for (const [s, k] of SIDES) B(g, 'MagFeedLip' + k, 'Steel', 0.01, 0.01, 0.14, s * 0.025, h / 2 + 0.004, -0.01);
    if (i === 2) {
      B(g, 'MagSpringA', 'Steel', 0.05, 0.004, 0.13, 0, -h / 2 + 0.012, 0, 0.08);
      B(g, 'MagSpringB', 'Steel', 0.05, 0.004, 0.13, 0, -h / 2 + 0.024, 0, -0.08);
      B(g, 'MagBasePlate', 'Polymer', 0.08, 0.018, 0.205, 0, -h / 2 - 0.008, -0.004);
      B(g, 'MagBaseToe', 'Polymer', 0.08, 0.012, 0.02, 0, -h / 2 - 0.006, -0.11);
      C(g, 'MagBaseButton', 'Steel', 0.01, 0.006, 0, -h / 2 - 0.019, 0.04);
      B(g, 'MagBaseWear', 'SteelWorn', 0.08, 0.004, 0.004, 0, -h / 2 - 0.017, 0.1, PI / 4);
    }
  });

  // ── Bolt: charging lever in the slot on the LEFT of the optic body
  const BO = G(root, 'Bolt');
  B(BO, 'ChargingStem', 'SteelDark', 0.03, 0.01, 0.018, -0.066, 0.33, -0.35);
  C(BO, 'ChargingKnob', 'Polymer', 0.016, 0.034, -0.096, 0.33, -0.35, ...AX);
  C(BO, 'ChargingKnobBand', 'Accent', 0.0168, 0.008, -0.09, 0.33, -0.35, ...AX);
  C(BO, 'ChargingKnobWear', 'SteelWorn', 0.011, 0.004, -0.1135, 0.33, -0.35, ...AX);

  // ── Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.15);
  X(root, 'LeftGrip', 0, -0.045, -0.42);
  X(root, 'EjectionPort', 0.06, 0.17, 0.12);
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
  const FLOOR = -0.26;
  const grid = new THREE.GridHelper(6, 6, 0x4b5057, 0x2b2f34); grid.position.y = FLOOR; main.add(grid);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.5 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR - 0.001; floor.receiveShadow = true; main.add(floor);
  const spin = new THREE.Group(); main.add(spin);
  const gun = Kestrel(THREE); gun.position.z = 0.175; spin.add(gun); // pivot on the gun's length centre
  const parts = prep(gun);
  // grey grip reference block: same size/height/rake as the grip origin, set 0.3 to the left so it never z-fights
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8e8e8e, roughness: 0.9 }));
  ref.name = 'RefBlock'; ref.position.set(-0.3, 0, 0.175); ref.rotation.x = RAKE; ref.castShadow = true; spin.add(ref);
  const camMain = new THREE.PerspectiveCamera(28, 1, 0.05, 50);
  camMain.position.set(3.7, 0.6, 0); camMain.lookAt(0, 0.08, 0);

  // close-ups (static second instance)
  const close = stage(0x0f1114);
  const gun2 = Kestrel(THREE); prep(gun2); close.add(gun2);
  const camOptic = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const camMag = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const back = new THREE.PointLight(0xffc27a, 1.2, 1.2, 1.5); back.position.set(-0.25, -0.05, 0.32); close.add(back);

  // labels
  const lab = (txt) => {
    const d = document.createElement('div'); d.textContent = txt;
    Object.assign(d.style, { position: 'absolute', font: '11px/1.4 ui-monospace, Menlo, Consolas, monospace', letterSpacing: '0.12em', textTransform: 'uppercase', color: '#a3a9b0', pointerEvents: 'none', whiteSpace: 'pre' });
    host.appendChild(d); return d;
  };
  const lMain = lab(`Kestrel · box assault rifle · bullpup\n${parts} parts · 1-stud grid · grey = grip ref`);
  const lA = lab('Built-in optic'), lB = lab('See-through magazine');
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
    camOptic.position.set(0.34 + sw, 0.56, 0.5 - sw); camOptic.lookAt(0, 0.37, -0.16);
    camMag.position.set(0.72 - sw, -0.05, 0.72 + sw); camMag.lookAt(0, -0.05, 0.28);
    { // fit the full 1.95-stud length + ref block in any aspect
      const [, , w, h] = L.main, tv = Math.tan(14 * PI / 180);
      const d = Math.max(0.75 / tv, 1.3 / (tv * (w / h)));
      camMain.position.set(d, 0.6 * d / 3.7, 0); camMain.lookAt(0, 0.08, 0);
    }
    draw(main, camMain, L.main); draw(close, camOptic, L.a); draw(close, camMag, L.b);
    raf = requestAnimationFrame(tick);
  };
  tick();
  return () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); host.innerHTML = ''; };
}

export const KIT = { Kestrel };
