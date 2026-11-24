// Outbreak Models — ArcCoil (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (arccoil-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
  Glow: [0x3c6e8c, 0.4, 0],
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

/* ---------------- ARC COIL ----------------
   Hand-built tesla rifle. Origin = pistol-grip centre (raked).
   Bore y=0.17. Receiver z +0.03..-0.47, handguard to -0.95, coil drum -0.95..-1.07, prong to -1.25, butt pad to +0.775.
   Sight line y=0.31 (top of rear notch posts = top of front post). Rings (coil drum) spin about local Z. */
function ArcCoil(THREE) {
  const T = tools(THREE, { Accent: 0xa8682e });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.17, SL = 0.31;
  const root = G(null, 'ArcCoil');
  const h = G(root, 'Handle');

  // ---- Receiver
  B(h, 'Receiver', 'Steel', 0.13, 0.14, 0.5, 0, 0.16, -0.22);
  B(h, 'RearCap', 'SteelDark', 0.12, 0.12, 0.02, 0, 0.16, 0.04);
  B(h, 'FrontCollar', 'SteelDark', 0.136, 0.146, 0.02, 0, 0.16, -0.465);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'SteelDark', 0.008, 0.008, 0.48, s * 0.063, 0.228, -0.22);
    B(h, 'BottomSeam' + n, 'SteelDark', 0.006, 0.006, 0.48, s * 0.066, 0.098, -0.22);
    B(h, 'SidePanel' + n, 'SteelDark', 0.006, 0.09, 0.36, s * 0.067, 0.16, -0.2);
    [[0.198, -0.37], [0.198, -0.2], [0.198, -0.03], [0.122, -0.37], [0.122, -0.2], [0.122, -0.03]].forEach(([y, z], i) =>
      C(h, 'PanelRivet' + n + (i + 1), 'Steel', 0.006, 0.006, s * 0.071, y, z, 0, 0, AX));
    C(h, 'ReceiverScrewF' + n, 'Steel', 0.01, 0.006, s * 0.067, 0.215, -0.44, 0, 0, AX);
    C(h, 'ReceiverScrewR' + n, 'Steel', 0.01, 0.006, s * 0.067, 0.215, 0.01, 0, 0, AX);
  }
  [-0.26, -0.3, -0.34, -0.38].forEach((z, i) => B(h, 'VentL' + (i + 1), 'Polymer', 0.004, 0.05, 0.014, -0.0705, 0.16, z));
  [-0.1, -0.14, -0.18, -0.22].forEach((z, i) => B(h, 'VentR' + (i + 1), 'Polymer', 0.004, 0.05, 0.014, 0.0705, 0.16, z));
  B(h, 'ToggleLeadA', 'Polymer', 0.008, 0.008, 0.12, 0, 0.245, -0.355, 0.1);
  B(h, 'ToggleLeadB', 'Polymer', 0.008, 0.03, 0.008, 0, 0.255, -0.42);
  // Pressure dial (left, rear)
  C(h, 'DialBezel', 'Steel', 0.032, 0.012, -0.072, 0.16, -0.09, 0, 0, AX);
  C(h, 'DialFace', 'Bone', 0.026, 0.004, -0.0795, 0.16, -0.09, 0, 0, AX);
  [-0.9, 0, 0.9].forEach((a, i) => B(h, 'DialTick' + (i + 1), 'Polymer', 0.002, 0.007, 0.003, -0.0818, 0.16 + Math.cos(a) * 0.02, -0.09 - Math.sin(a) * 0.02, -a));
  B(h, 'DialNeedle', 'ShellRed', 0.002, 0.02, 0.003, -0.0822, 0.168, -0.095, 0.6);
  C(h, 'DialHub', 'SteelDark', 0.004, 0.004, -0.083, 0.16, -0.09, 0, 0, AX);
  C(h, 'DialGlass', 'Glass', 0.026, 0.002, -0.0845, 0.16, -0.09, 0, 0, AX);
  // Big toggle switch on top
  B(h, 'TogglePlate', 'Steel', 0.07, 0.008, 0.08, 0, 0.234, -0.27);
  // toggle off the centre line (offline sight check: on it the lever + knob crossed the notch -> post line)
  B(h, 'ToggleHousing', 'SteelDark', 0.04, 0.03, 0.045, 0.045, 0.253, -0.27);
  C(h, 'ToggleLever', 'Steel', 0.008, 0.07, 0.045, 0.29, -0.255, 0.35);
  S(h, 'ToggleKnob', 'ShellRed', 0.014, 0.045, 0.322, -0.243);
  C(h, 'ToggleScrewF', 'SteelDark', 0.006, 0.004, 0, 0.24, -0.302);
  C(h, 'ToggleScrewR', 'SteelDark', 0.006, 0.004, 0, 0.24, -0.238);
  // Spark gap (two brass balls on posts)
  for (const [n, x] of [['L', -0.03], ['R', 0.03]]) {
    C(h, 'SparkPost' + n, 'SteelDark', 0.005, 0.03, x, 0.245, -0.17);
    S(h, 'SparkBall' + n, 'Brass', 0.01, x * 0.6, 0.262, -0.17);
  }
  // Rear sight
  B(h, 'RearSightBase', 'SteelDark', 0.05, 0.05, 0.03, 0, 0.255, 0.0);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.03, 0.02, -0.014, SL - 0.015, 0.0);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.03, 0.02, 0.014, SL - 0.015, 0.0);
  // EjectionPort: steam vent (right)
  B(h, 'SteamVent', 'Polymer', 0.004, 0.045, 0.08, 0.0665, 0.19, -0.35);
  [0.178, 0.19, 0.202].forEach((y, i) => B(h, 'SteamLouver' + (i + 1), 'Steel', 0.01, 0.004, 0.082, 0.0695, y, -0.35, 0, 0, 0.5));
  // Cable from cell well to receiver (right)
  B(h, 'CableA', 'Polymer', 0.012, 0.06, 0.012, 0.058, 0.06, -0.39, 0.3);
  B(h, 'CableB', 'Polymer', 0.012, 0.012, 0.07, 0.07, 0.09, -0.43, 0.2);
  B(h, 'CablePlug', 'Steel', 0.016, 0.022, 0.022, 0.072, 0.11, -0.46);

  // ---- Lower + trigger group + cell well
  B(h, 'LowerHousing', 'SteelDark', 0.1, 0.05, 0.3, 0, 0.065, -0.15);
  B(h, 'CellWell', 'SteelDark', 0.1, 0.02, 0.1, 0, 0.08, -0.33);
  B(h, 'GuardBottom', 'Steel', 0.026, 0.016, 0.14, 0, -0.02, -0.12);
  B(h, 'GuardFront', 'Steel', 0.026, 0.07, 0.016, 0, 0.01, -0.19);
  C(h, 'GuardCorner', 'Steel', 0.014, 0.026, 0, -0.014, -0.183, 0, 0, AX);
  B(h, 'GuardUndercut', 'Steel', 0.026, 0.016, 0.04, 0, -0.022, -0.05, -0.25);
  B(h, 'Trigger', 'Steel', 0.014, 0.05, 0.016, 0, 0.015, -0.1, 0.2);
  S(h, 'TriggerTip', 'Steel', 0.009, 0, -0.009, -0.105);
  C(h, 'TriggerPin', 'SteelDark', 0.005, 0.104, 0, 0.06, -0.1, 0, 0, AX);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripCore', 'SteelDark', 0.088, 0.28, 0.118);
  [0.1, 0.06, 0.02, -0.02, -0.06, -0.1].forEach((y, i) => B(gg, 'Tape' + (i + 1), 'GripPolymer', 0.095, 0.036, 0.125, 0, y, 0, 0, 0, (i % 2 ? 1 : -1) * 0.035));
  B(gg, 'TapeFlap', 'GripPolymer', 0.004, 0.03, 0.03, 0.05, -0.115, 0.045, 0.4);
  B(gg, 'BasePlate', 'Steel', 0.1, 0.02, 0.13, 0, -0.148, 0);
  C(gg, 'BaseScrew', 'SteelDark', 0.007, 0.004, 0, -0.159, 0.01);
  B(gg, 'Beavertail', 'SteelDark', 0.09, 0.025, 0.07, 0, 0.145, 0.07, 0.15);

  // ---- Skeleton stock + rubber butt pad
  B(h, 'StockTopBar', 'SteelDark', 0.03, 0.03, 0.7, 0, 0.2, 0.39);
  const bot = [[0, 0.04, 0.07], [0, -0.07, 0.72]];
  { const [a, b] = bot, dy = b[1] - a[1], dz = b[2] - a[2], len = Math.hypot(dy, dz);
    B(h, 'StockBottomBar', 'SteelDark', 0.03, 0.03, len, 0, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, Math.atan2(-dy / len, dz / len)); }
  B(h, 'StockStrut', 'SteelDark', 0.026, 0.2, 0.026, 0, 0.1, 0.38);
  B(h, 'StockBrace', 'SteelDark', 0.022, 0.022, 0.32, 0, 0.11, 0.56, -0.62);
  B(h, 'ButtFrame', 'Steel', 0.08, 0.32, 0.03, 0, 0.07, 0.725);
  B(h, 'CheekWrap', 'GripPolymer', 0.05, 0.045, 0.2, 0, 0.205, 0.5);
  B(h, 'TapeWrapA', 'GripPolymer', 0.036, 0.036, 0.025, 0, 0.2, 0.12);
  B(h, 'TapeWrapB', 'GripPolymer', 0.036, 0.036, 0.025, 0, 0.2, 0.16);
  B(h, 'ButtPad', 'Polymer', 0.09, 0.34, 0.04, 0, 0.07, 0.755);
  [0.0, 0.07, 0.14].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.092, 0.01, 0.042, 0, y, 0.756));
  C(h, 'PadScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.2, 0.776, AX);
  C(h, 'PadScrewBottom', 'SteelDark', 0.007, 0.004, 0, -0.06, 0.776, AX);
  [[0.2, 0.06], [0.04, 0.07], [0.2, 0.38], [0.0, 0.38]].forEach(([y, z], i) => C(h, 'StockBolt' + (i + 1), 'Steel', 0.008, 0.036, 0, y, z, 0, 0, AX));
  [[0.19, 0.71], [-0.05, 0.71]].forEach(([y, z], i) => { C(h, 'ButtRivetL' + (i + 1), 'SteelDark', 0.006, 0.084, 0, y, z, 0, 0, AX); });

  // ---- Handguard: slotted cage over dark inner tube, copper bus bars
  C(h, 'InnerTube', 'Polymer', 0.04, 0.48, 0, BY, -0.71, AX);
  for (let i = 0; i < 8; i++) C(h, 'CageRing' + (i + 1), 'Steel', 0.056, 0.016, 0, BY, -0.49 - i * 0.062, AX);
  for (let i = 0; i < 4; i++) {
    const a = PI / 4 + i * PI / 2;
    B(h, 'CageBar' + (i + 1), 'SteelDark', 0.012, 0.012, 0.46, Math.sin(a) * 0.054, BY + Math.cos(a) * 0.054, -0.71, 0, 0, -a);
  }
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'BusBar' + n, 'Accent', 0.006, 0.014, 0.44, s * 0.066, BY, -0.71);
    C(h, 'BusStandoffF' + n, 'Steel', 0.006, 0.012, s * 0.06, BY, -0.53, 0, 0, AX);
    C(h, 'BusStandoffR' + n, 'Steel', 0.006, 0.012, s * 0.06, BY, -0.89, 0, 0, AX);
  }
  B(h, 'GripRail', 'SteelDark', 0.03, 0.012, 0.3, 0, 0.108, -0.66);
  [-0.58, -0.66, -0.74].forEach((z, i) => B(h, 'GripRailPad' + (i + 1), 'GripPolymer', 0.034, 0.01, 0.05, 0, 0.098, z));
  B(h, 'DrumFeedL', 'Accent', 0.006, 0.006, 0.07, -0.066, BY, -0.95);
  B(h, 'DrumFeedR', 'Accent', 0.006, 0.006, 0.07, 0.066, BY, -0.95);
  B(h, 'RearTubeMount', 'SteelDark', 0.21, 0.13, 0.02, 0, 0.215, -0.48);
  B(h, 'FrontTubeMount', 'SteelDark', 0.21, 0.14, 0.02, 0, 0.215, -0.935);
  for (const z of [-0.49, -0.945]) for (const x of [-0.09, 0.09])
    C(h, 'MountBolt' + (z > -0.6 ? 'R' : 'F') + (x < 0 ? 'L' : 'R'), 'Steel', 0.007, 0.03, x, 0.15, z, AX);

  // ---- Three capacitor tubes (glass shells, glow cores, caps, leads)
  const tubes = [['Top', 0, 0.255], ['Left', -0.088, 0.21], ['Right', 0.088, 0.21]];
  for (const [n, x, y] of tubes) {
    const t = 'Cap' + n;
    C(h, t + 'Glass', 'Glass', 0.024, 0.38, x, y, -0.71, AX);
    C(h, t + 'Core', 'Glow', 0.011, 0.37, x, y, -0.71, AX);
    for (const [e, z, d] of [['Rear', -0.51, 1], ['Front', -0.91, -1]]) {
      C(h, t + 'EndCap' + e, 'Steel', 0.028, 0.03, x, y, z, AX);
      C(h, t + 'Band' + e, 'SteelDark', 0.029, 0.006, x, y, z - d * 0.017, AX);
      C(h, t + 'Terminal' + e, 'Brass', 0.007, 0.014, x, y + 0.03, z + d * 0.005);
      B(h, t + 'Lead' + e, 'Polymer', 0.008, 0.008, 0.04, x, y + 0.036, z + d * 0.025, d * 0.4);
    }
    B(h, t + 'Clip', 'SteelDark', 0.056, 0.01, 0.02, x, y - 0.03, -0.71);
  }

  // ---- Prong housing, front sight, forked tines, electrode
  B(h, 'ProngHousing', 'SteelDark', 0.09, 0.1, 0.08, 0, BY, -1.11);
  B(h, 'HousingBevelL', 'Steel', 0.006, 0.006, 0.08, -0.045, 0.22, -1.11);
  B(h, 'HousingBevelR', 'Steel', 0.006, 0.006, 0.08, 0.045, 0.22, -1.11);
  C(h, 'HousingScrewL', 'Steel', 0.008, 0.006, -0.046, 0.15, -1.11, 0, 0, AX);
  C(h, 'HousingScrewR', 'Steel', 0.008, 0.006, 0.046, 0.15, -1.11, 0, 0, AX);
  B(h, 'HazardStripeL', 'ShellRed', 0.004, 0.02, 0.06, -0.0465, 0.18, -1.11);
  B(h, 'HazardStripeR', 'ShellRed', 0.004, 0.02, 0.06, 0.0465, 0.18, -1.11);
  B(h, 'FrontSightTower', 'SteelDark', 0.03, 0.07, 0.03, 0, 0.255, -1.11);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.03, 0.012, 0, SL - 0.015, -1.11);
  B(h, 'FrontSightEarL', 'Steel', 0.006, 0.03, 0.02, -0.018, 0.29, -1.11);
  B(h, 'FrontSightEarR', 'Steel', 0.006, 0.03, 0.02, 0.018, 0.29, -1.11);
  C(h, 'Insulator', 'Bone', 0.02, 0.03, 0, BY, -1.165, AX);
  C(h, 'InsulatorRing', 'SteelDark', 0.021, 0.006, 0, BY, -1.155, AX);
  C(h, 'Electrode', 'Glow', 0.008, 0.08, 0, BY, -1.2, AX);
  S(h, 'ElectrodeTip', 'Glow', 0.012, 0, BY, -1.238);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TineRoot' + n, 'SteelDark', 0.024, 0.04, 0.03, s * 0.032, BY, -1.163);
    B(h, 'Tine' + n, 'Steel', 0.016, 0.02, 0.1, s * 0.022, BY, -1.21, 0, -s * 0.3);
    S(h, 'TineTip' + n, 'Steel', 0.011, s * 0.008, BY, -1.255);
  }

  // ---- Rings: spinning coil drum
  const rg = G(root, 'Rings', 0, BY, -1.01);
  C(rg, 'Axle', 'SteelDark', 0.02, 0.16, 0, 0, 0, AX);
  C(rg, 'DrumGlow', 'Glow', 0.068, 0.096, 0, 0, 0, AX);
  for (const [n, z] of [['Rear', 0.055], ['Front', -0.055]]) {
    C(rg, 'EndPlate' + n, 'Steel', 0.086, 0.012, 0, 0, z, AX);
    C(rg, 'HubNut' + n, 'SteelDark', 0.028, 0.012, 0, 0, z * 1.2, AX);
    for (let i = 0; i < 8; i++) {
      const a = i * PI / 4;
      C(rg, 'Bolt' + n + (i + 1), 'SteelDark', 0.007, 0.008, Math.sin(a) * 0.07, Math.cos(a) * 0.07, z - Math.sign(z) * -0.008, AX);
    }
  }
  const Wd = 0.017, Gp = (0.098 - 4 * Wd) / 3;
  for (let b = 0; b < 4; b++) {
    const zc = 0.049 - Wd / 2 - b * (Wd + Gp);
    C(rg, 'Winding' + (b * 2 + 1), 'Accent', 0.076, Wd / 2, 0, 0, zc + Wd / 4, AX);
    C(rg, 'Winding' + (b * 2 + 2), 'Accent', 0.074, Wd / 2, 0, 0, zc - Wd / 4, AX);
  }

  // ---- Mag: power cell in slotted sleeve, slides out downward
  const m = G(root, 'Mag', 0, 0, -0.33);
  C(m, 'Cell', 'Glow', 0.033, 0.15, 0, 0.0, 0);
  C(m, 'SleeveTop', 'SteelDark', 0.04, 0.05, 0, 0.045, 0);
  C(m, 'SleeveMid', 'SteelDark', 0.04, 0.03, 0, -0.005, 0);
  C(m, 'SleeveBottom', 'SteelDark', 0.04, 0.03, 0, -0.055, 0);
  B(m, 'SpineL', 'Steel', 0.008, 0.13, 0.016, -0.04, -0.01, 0);
  B(m, 'SpineR', 'Steel', 0.008, 0.13, 0.016, 0.04, -0.01, 0);
  C(m, 'BaseCap', 'Steel', 0.045, 0.02, 0, -0.08, 0);
  B(m, 'PullTab', 'SteelDark', 0.04, 0.012, 0.016, 0, -0.095, 0);
  C(m, 'CapScrewF', 'SteelDark', 0.006, 0.004, 0, -0.091, -0.03);
  C(m, 'CapScrewR', 'SteelDark', 0.006, 0.004, 0, -0.091, 0.03);
  C(m, 'Contact', 'Brass', 0.012, 0.01, 0, 0.075, 0);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.25);
  X(root, 'LeftGrip', 0, 0.08, -0.56);
  X(root, 'EjectionPort', 0.072, 0.19, -0.35);
  return root;
}

export const KIT = { ArcCoil };
