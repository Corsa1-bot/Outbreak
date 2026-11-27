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

// ─────────────────────────────────────────────────────────────────────────────
// RIPSAW — petrol chainsaw. Main-slot two-handed melee: hold to grind.
// Origin = right-hand grip centre on the rear handle (along Z). Bar toward -Z (nose at z -1.75), chain edge -Y.
// Engine z +0.10..-0.52 (fuel tank under the rear grip, main block z -0.12..-0.52), centre y 0.05.
// ─────────────────────────────────────────────────────────────────────────────
function Ripsaw(THREE) {
  const { B, C, S, G, X } = tools(THREE);
  const root = G(null, 'Ripsaw');
  const H = G(root, 'Handle');
  const AX = [0, 0, PI / 2], AZ = [PI / 2, 0, 0];
  const SIDES = [[1, 'R'], [-1, 'L']];

  // Box along a line in the YZ plane (at fixed x). off = shift along the line's +normal (up for -Z travel).
  const seg = (p, name, m, t, h, y1, z1, y2, z2, off = 0, ext = 0, x = 0) => {
    const dy = y2 - y1, dz = z2 - z1, len = Math.hypot(dy, dz), a = Math.atan2(dy, -dz);
    return B(p, name, m, t, h, len + ext, x, (y1 + y2) / 2 + Math.cos(a) * off, (z1 + z2) / 2 + Math.sin(a) * off, a, 0, 0);
  };
  // Rounded rectangle prism along Z (6 parts).
  const rrect = (p, name, m, w, h, d, r, x, y, z) => {
    const g = G(p, name, x, y, z);
    B(g, name + '_Wide', m, w, h - 2 * r, d); B(g, name + '_Tall', m, w - 2 * r, h, d);
    for (const sx of [-1, 1]) for (const sy of [-1, 1])
      C(g, name + '_Corner' + (sx > 0 ? 'R' : 'L') + (sy > 0 ? 'T' : 'B'), m, r, d, sx * (w / 2 - r), sy * (h / 2 - r), 0, PI / 2, 0, 0);
    return g;
  };
  // Tube through points: cylinders between points + a sphere on every inner joint (no gaps at bends).
  // plane 'xy' (pts [x,y] at fixed z) or 'zy' (pts [z,y] at fixed x).
  const tube = (p, name, m, r, pts, plane, k) => {
    for (let i = 0; i < pts.length - 1; i++) {
      const [a1, y1] = pts[i], [a2, y2] = pts[i + 1], da = a2 - a1, dy = y2 - y1, len = Math.hypot(da, dy);
      if (plane === 'xy') C(p, name + (i + 1), m, r, len, (a1 + a2) / 2, (y1 + y2) / 2, k, 0, 0, Math.atan2(-da, dy));
      else C(p, name + (i + 1), m, r, len, k, (y1 + y2) / 2, (a1 + a2) / 2, Math.atan2(da, dy));
      if (i > 0) plane === 'xy' ? S(p, name + 'Joint' + i, m, r, a1, y1, k) : S(p, name + 'Joint' + i, m, r, k, y1, a1);
    }
  };

  // ── ENGINE: Polymer base, Orange shell with chamfered shoulders, top cover, vent plate, air-filter cover + twist knob
  B(H, 'EngineBase', 'Polymer', 0.30, 0.12, 0.40, 0, -0.07, -0.32);
  B(H, 'Shell', 'Orange', 0.34, 0.19, 0.40, 0, 0.075, -0.32);
  B(H, 'ShellSeam', 'Rubber', 0.344, 0.004, 0.404, 0, -0.022, -0.32);
  for (const [s, k] of SIDES) B(H, 'ShellShoulder' + k, 'Orange', 0.016, 0.028, 0.40, s * 0.1543, 0.1743, -0.32, 0, 0, s * PI / 4);
  B(H, 'TopCover', 'Orange', 0.30, 0.04, 0.38, 0, 0.19, -0.32);
  B(H, 'VentPlate', 'Orange', 0.22, 0.012, 0.12, 0, 0.216, -0.44);
  [-0.06, -0.02, 0.02, 0.06].forEach((x, i) => {
    B(H, 'Vent' + i, 'Rubber', 0.012, 0.004, 0.07, x, 0.2215, -0.44);
    C(H, 'VentEndF' + i, 'Rubber', 0.006, 0.004, x, 0.2215, -0.475);
    C(H, 'VentEndR' + i, 'Rubber', 0.006, 0.004, x, 0.2215, -0.405);
  });
  B(H, 'FilterCover', 'Polymer', 0.20, 0.025, 0.14, 0, 0.2225, -0.215);
  C(H, 'FilterKnob', 'Polymer', 0.03, 0.02, 0, 0.245, -0.215);
  B(H, 'FilterKnobBar', 'Orange', 0.05, 0.014, 0.012, 0, 0.259, -0.215);
  // bold sawtooth marking (Polymer) on each shell side, front upper
  for (const [s, k] of SIDES) {
    B(H, 'Mark' + k, 'Polymer', 0.004, 0.026, 0.13, s * 0.171, 0.125, -0.44);
    [-0.045, -0.015, 0.015, 0.045].forEach((dz, i) => B(H, 'MarkTooth' + k + i, 'Polymer', 0.004, 0.016, 0.016, s * 0.171, 0.138, -0.44 + dz, PI / 4));
  }
  // fuel cap (knurled ring) + oil cap on the left shell side
  C(H, 'FuelCap', 'Polymer', 0.034, 0.016, -0.178, 0.03, -0.2, ...AX);
  C(H, 'FuelCapTop', 'Polymer', 0.025, 0.008, -0.19, 0.03, -0.2, ...AX);
  B(H, 'FuelCapBar', 'Polymer', 0.008, 0.012, 0.042, -0.196, 0.03, -0.2);
  for (let i = 0; i < 10; i++) { const f = i * PI / 5; B(H, 'FuelKnurl' + i, 'Polymer', 0.016, 0.007, 0.007, -0.178, 0.03 + 0.034 * Math.cos(f), -0.2 + 0.034 * Math.sin(f), f); }
  C(H, 'OilCap', 'Polymer', 0.024, 0.014, -0.177, 0.02, -0.455, ...AX);
  C(H, 'OilCapTop', 'Polymer', 0.017, 0.008, -0.187, 0.02, -0.455, ...AX);
  B(H, 'OilCapBar', 'Polymer', 0.006, 0.03, 0.008, -0.192, 0.02, -0.455);
  // bar mount face + felling dogs (one triangular tooth pair each side of the bar)
  B(H, 'BarMount', 'SteelDark', 0.06, 0.2, 0.016, 0, -0.02, -0.528);
  for (const [s, k] of SIDES) {
    B(H, 'DogPlate' + k, 'SteelDark', 0.008, 0.13, 0.016, s * 0.04, -0.04, -0.528);
    [-0.005, -0.075].forEach((y, i) => B(H, 'DogTooth' + k + i, 'SteelWorn', 0.008, 0.03, 0.03, s * 0.04, y, -0.536, PI / 4));
  }

  // ── REAR HANDLE: fuel tank under the grip, rounded grip along Z, closed loop (rear post + bottom bar into the tank)
  B(H, 'FuelTank', 'Polymer', 0.24, 0.075, 0.22, 0, -0.1325, -0.01);
  B(H, 'FuelTankSeam', 'Rubber', 0.244, 0.003, 0.224, 0, -0.13, -0.01);
  rrect(H, 'RearGrip', 'Polymer', 0.064, 0.085, 0.28, 0.022, 0, 0, 0);
  for (const [s, k] of SIDES) B(H, 'GripPanel' + k, 'Rubber', 0.005, 0.05, 0.2, s * 0.033, 0, 0.005);
  tube(H, 'RearLoop', 'Polymer', 0.028, [[0.12, 0], [0.17, -0.01], [0.195, -0.035], [0.205, -0.07], [0.195, -0.11], [0.165, -0.135], [0.09, -0.14]], 'zy', 0);
  [0.02, 0.055, 0.09].forEach((z, i) => C(H, 'FingerRidge' + i, 'Polymer', 0.008, 0.06, 0, -0.042, z, ...AX));
  B(H, 'Trigger', 'Orange', 0.02, 0.05, 0.03, 0, -0.058, -0.065, 0.25);
  B(H, 'TriggerSlot', 'Rubber', 0.026, 0.004, 0.044, 0, -0.0425, -0.065);
  C(H, 'TriggerPin', 'Steel', 0.004, 0.074, 0, -0.03, -0.08, ...AX);
  B(H, 'Lockout', 'Orange', 0.026, 0.014, 0.07, 0, 0.047, -0.02, -0.12);
  B(H, 'LockoutSlot', 'Rubber', 0.03, 0.004, 0.076, 0, 0.0425, -0.02);

  // ── FRONT HANDLE: SteelDark tube r 0.022 at z -0.30, right foot -> over the top -> down the left -> under the base
  const FZ = -0.30;
  const A = [[0.175, 0.12], [0.205, 0.21], [0.175, 0.28], [0.10, 0.315], [0, 0.325], [-0.10, 0.315], [-0.175, 0.28], [-0.21, 0.205],
    [-0.22, 0.10], [-0.22, -0.02], [-0.205, -0.12], [-0.16, -0.168], [-0.07, -0.158]];
  tube(H, 'FrontHandle', 'SteelDark', 0.022, A, 'xy', FZ);
  [[3, 4], [4, 5]].forEach(([i, j], n) => {
    const [x1, y1] = A[i], [x2, y2] = A[j], dx = x2 - x1, dy = y2 - y1;
    C(H, 'FrontSleeve' + n, 'Rubber', 0.026, Math.hypot(dx, dy) - 0.008, (x1 + x2) / 2, (y1 + y2) / 2, FZ, 0, 0, Math.atan2(-dx, dy));
  });
  C(H, 'FrontMountR', 'Rubber', 0.03, 0.016, 0.178, 0.12, FZ, ...AX);
  C(H, 'FrontMountRBolt', 'Steel', 0.009, 0.02, 0.18, 0.12, FZ, ...AX);
  C(H, 'FrontMountB', 'Rubber', 0.03, 0.016, -0.07, -0.14, FZ);
  C(H, 'FrontMountBBolt', 'Steel', 0.009, 0.02, -0.07, -0.142, FZ);

  // ── PULL START (right side): recoil housing, raised ring plate with vent slots, hub bolt, grommet, short cord, T-handle
  const PZ = -0.19, PY = 0.065;
  C(H, 'Recoil', 'Polymer', 0.085, 0.03, 0.185, PY, PZ, ...AX);
  C(H, 'RecoilPlate', 'Polymer', 0.065, 0.008, 0.204, PY, PZ, ...AX);
  for (let i = 0; i < 4; i++) { const f = PI / 4 + i * PI / 2; B(H, 'RecoilVent' + i, 'Rubber', 0.004, 0.008, 0.03, 0.2085, PY + 0.042 * Math.cos(f), PZ + 0.042 * Math.sin(f), f - PI / 2); }
  C(H, 'RecoilHub', 'SteelDark', 0.02, 0.012, 0.21, PY, PZ, ...AX);
  C(H, 'RecoilBolt', 'Steel', 0.008, 0.006, 0.217, PY, PZ, ...AX);
  C(H, 'CordGrommet', 'SteelWorn', 0.009, 0.012, 0.185, 0.152, PZ);
  C(H, 'StartCord', 'Rubber', 0.004, 0.03, 0.185, 0.17, PZ);
  C(H, 'StartHandle', 'Rubber', 0.014, 0.085, 0.185, 0.19, PZ, ...AZ);
  [-0.03, 0.03].forEach((dz, i) => C(H, 'StartHandleRing' + i, 'Rubber', 0.0165, 0.008, 0.185, 0.19, PZ + dz, ...AZ));

  // ── MUFFLER (front right): SteelDark can, perforated Steel heat shield, forward outlet with spark-arrestor screen
  B(H, 'Muffler', 'SteelDark', 0.045, 0.11, 0.14, 0.1925, 0.035, -0.44);
  B(H, 'HeatShield', 'Steel', 0.006, 0.095, 0.12, 0.218, 0.035, -0.44);
  [0.005, 0.035, 0.065].forEach((y, r) => [-0.40, -0.42, -0.44, -0.46, -0.48].forEach((z, c) =>
    C(H, 'ShieldHole' + r + c, 'Rubber', 0.0055, 0.003, 0.2215, y, z, ...AX)));
  B(H, 'MufflerOutlet', 'Rubber', 0.03, 0.05, 0.004, 0.1925, 0.035, -0.5115);
  [0.02, 0.035, 0.05].forEach((y, i) => B(H, 'ArrestorBarH' + i, 'SteelWorn', 0.032, 0.003, 0.003, 0.1925, y, -0.5135));
  [0.1825, 0.2025].forEach((x, i) => B(H, 'ArrestorBarV' + i, 'SteelWorn', 0.003, 0.052, 0.003, x, 0.035, -0.5135));

  // ── BAR (Steel 0.022 x 0.15), z -0.52..-1.75: raised centre plate, SteelWorn wear strips inside the chain, studs, nose sprocket, rivets
  const BY = -0.02, HB = 0.075, NZ = -1.675, RZ = -0.535;
  B(H, 'Bar', 'Steel', 0.022, 0.15, 1.175, 0, BY, -1.0875);
  C(H, 'BarNose', 'Steel', HB, 0.022, 0, BY, NZ, ...AX);
  B(H, 'BarPlate', 'Steel', 0.0255, 0.06, 0.85, 0, BY, -1.05);
  for (const [s, k] of [[1, 'Top'], [-1, 'Bottom']]) B(H, 'BarWear' + k, 'SteelWorn', 0.0235, 0.012, 1.13, 0, BY + s * 0.063, -1.105);
  [-0.565, -0.615].forEach((z, i) => C(H, 'BarStud' + i, 'Steel', 0.012, 0.03, 0, BY, z, ...AX));
  C(H, 'NoseSprocket', 'SteelDark', 0.045, 0.026, 0, BY, NZ, ...AX);
  for (let i = 0; i < 8; i++) { const f = i * PI / 4; B(H, 'SprocketTooth' + i, 'SteelDark', 0.026, 0.014, 0.012, 0, BY + 0.05 * Math.cos(f), NZ + 0.05 * Math.sin(f), f); }
  C(H, 'SprocketHub', 'Steel', 0.012, 0.03, 0, BY, NZ, ...AX);
  [0.035, -0.035].forEach((dy, i) => {
    C(H, 'NoseRivet' + i + '_Hole', 'Rubber', 0.01, 0.026, 0, BY + dy, -1.585, ...AX);
    C(H, 'NoseRivet' + i, 'Steel', 0.007, 0.028, 0, BY + dy, -1.585, ...AX);
  });

  // ── CHAIN (moves): continuous SteelDark drive band on the bar edge, links every ~0.05: L-shaped SteelWorn cutters
  //    (upright + top plate, alternating sides) and Steel tie straps between them, around the nose too. A few bloody cutters.
  const CH = G(root, 'Chain');
  const L1 = RZ - NZ, LN = PI * HB, LT = 2 * L1 + LN;
  const at = (s) => { // point on the bar edge + rx that turns local +Y to the outward normal
    if (s < L1) return [BY + HB, RZ - s, 0];
    if (s < L1 + LN) { const th = (s - L1) / HB; return [BY + HB * Math.cos(th), NZ - HB * Math.sin(th), -th]; }
    return [BY - HB, NZ + (s - L1 - LN), -PI];
  };
  B(CH, 'BandTop', 'SteelDark', 0.026, 0.012, L1 + 0.01, 0, BY + HB, (RZ + NZ) / 2);
  B(CH, 'BandBottom', 'SteelDark', 0.026, 0.012, L1 + 0.01, 0, BY - HB, (RZ + NZ) / 2);
  for (let i = 0; i < 6; i++) {
    const th = (i + 0.5) * PI / 6, r = HB * Math.cos(PI / 12);
    B(CH, 'BandNose' + i, 'SteelDark', 0.026, 0.012, 2 * HB * Math.sin(PI / 12) + 0.01, 0, BY + r * Math.cos(th), NZ - r * Math.sin(th), -th);
  }
  const N = 50, BLOOD = new Set([3, 8, 14]);
  for (let i = 0; i < N; i++) {
    const [y, z, rx] = at((i + 0.5) * LT / N), g = G(CH, 'Link' + i, 0, y, z, rx);
    if (i % 2) { B(g, 'Tie' + i, 'Steel', 0.028, 0.012, 0.034, 0, 0.002, 0); continue; }
    const c = i / 2, sd = c % 2 ? 1 : -1;
    B(g, 'Cutter' + c, 'SteelWorn', 0.007, 0.026, 0.032, sd * 0.0115, 0.006, 0);
    B(g, 'CutterTop' + c, BLOOD.has(c) ? 'Blood' : 'SteelWorn', 0.02, 0.007, 0.026, sd * 0.005, 0.0225, -0.002);
  }

  // ── BRAKE: chain-brake hand guard standing in front of the front handle, pivoting on the shell sides
  const BR = G(root, 'Brake');
  const BP = G(BR, 'BrakeTilt', 0, 0.29, -0.355, -0.12);
  B(BP, 'BrakePlate', 'Polymer', 0.26, 0.12, 0.012, 0, 0, 0);
  B(BP, 'BrakePanel', 'Polymer', 0.18, 0.07, 0.006, 0, -0.005, -0.008);
  B(BP, 'BrakeLip', 'Polymer', 0.27, 0.016, 0.022, 0, 0.06, 0);
  for (const [s, k] of SIDES) {
    const x1 = s * 0.125, y1 = 0.24, x2 = s * 0.176, y2 = 0.16, dx = x2 - x1, dy = y2 - y1;
    B(BR, 'BrakeArm' + k, 'Polymer', 0.016, Math.hypot(dx, dy) + 0.01, 0.014, (x1 + x2) / 2, (y1 + y2) / 2, -0.355, 0, 0, Math.atan2(-dx, dy));
    C(BR, 'BrakePivot' + k, 'SteelDark', 0.016, 0.012, s * 0.176, 0.16, -0.357, ...AX);
    C(BR, 'BrakePivotBolt' + k, 'Steel', 0.007, 0.006, s * 0.184, 0.16, -0.357, ...AX);
  }

  // ── Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'LeftGrip', 0, 0.325, FZ);
  X(root, 'Tip', 0, BY, NZ - HB);
  X(root, 'Exhaust', 0.1925, 0.035, -0.515);
  return root;
}

// ─────────────────────────────────────────────────────────────────────────────
// Scene: turntable (side-on, edge down, nose left) + bar-nose and engine-side close-ups. mountScene(THREE, host, { RoomEnvironment }?)
// ─────────────────────────────────────────────────────────────────────────────
export function mountScene(THREE, host, { RoomEnvironment } = {}) {
  if (getComputedStyle(host).position === 'static') host.style.position = 'relative';
  Object.assign(host.style, { overflow: 'hidden', background: '#111317' });
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.1;
  renderer.setScissorTest(true);
  Object.assign(renderer.domElement.style, { position: 'absolute', inset: '0', width: '100%', height: '100%', display: 'block' });
  host.appendChild(renderer.domElement);
  const env = RoomEnvironment ? new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture : null;

  const count = (o) => { let n = 0; o.traverse((c) => { if (c.isMesh) n++; }); return n; };
  const stage = (bg) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(bg);
    if (env) { sc.environment = env; sc.environmentIntensity = 0.3; }
    sc.add(new THREE.HemisphereLight(0x8a96a8, 0x1a1712, 0.7));
    const key = new THREE.DirectionalLight(0xffdca8, 2.5); key.position.set(-2.5, 3.5, 1.0); key.castShadow = true;
    key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -1.8, right: 1.8, top: 1.8, bottom: -1.8, near: 0.5, far: 10 });
    key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
    const fill = new THREE.DirectionalLight(0xffe2c0, 1.2); fill.position.set(2.5, 2.5, 0.5);
    const rim = new THREE.DirectionalLight(0x86aee0, 1.5); rim.position.set(0.5, 1.6, -3);
    sc.add(key, fill, rim); return sc;
  };

  const main = stage(0x111317);
  const FLOOR = -0.22, CZ = 0.76; // CZ = pivot on the saw's length centre
  const grid = new THREE.GridHelper(6, 6, 0x4b5057, 0x2b2f34); grid.position.y = FLOOR; main.add(grid);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.5 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR - 0.001; floor.receiveShadow = true; main.add(floor);
  const spin = new THREE.Group(); main.add(spin);
  const saw = Ripsaw(THREE); saw.position.z = CZ; spin.add(saw);
  const parts = count(saw);
  // grey knife reference bar (0.85 long) on the floor beside the saw, its handle end level with the rear grip
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.04, 0.85), new THREE.MeshStandardMaterial({ color: 0x8e8e8e, roughness: 0.9 }));
  ref.name = 'KnifeRef'; ref.position.set(-0.34, FLOOR + 0.02, CZ + 0.14 - 0.425); ref.castShadow = true; spin.add(ref);
  const camMain = new THREE.PerspectiveCamera(28, 1, 0.05, 50);

  const close = stage(0x0e1013);
  const saw2 = Ripsaw(THREE); close.add(saw2);
  const camNose = new THREE.PerspectiveCamera(34, 1, 0.02, 20), camSide = new THREE.PerspectiveCamera(34, 1, 0.02, 20);

  const lab = (txt) => {
    const d = document.createElement('div'); d.textContent = txt;
    Object.assign(d.style, { position: 'absolute', font: '11px/1.4 ui-monospace, Menlo, Consolas, monospace', letterSpacing: '0.12em', textTransform: 'uppercase', color: '#a3a9b0', pointerEvents: 'none', whiteSpace: 'pre' });
    host.appendChild(d); return d;
  };
  const lMain = lab('Ripsaw · petrol chainsaw · main melee\n' + parts + ' parts · 1-stud grid · grey = knife (0.85)');
  const lA = lab('Bar nose · cutters · sprocket'), lB = lab('Engine right · pull start · muffler');
  const lines = [0, 1].map(() => { const d = document.createElement('div'); Object.assign(d.style, { position: 'absolute', background: '#2a2e33', pointerEvents: 'none' }); host.appendChild(d); return d; });

  let W = 1, Hh = 1, L;
  const layout = (w, h) => w >= h * 1.1
    ? { main: [0, 0, w * 0.64, h], a: [w * 0.64, 0, w * 0.36, h / 2], b: [w * 0.64, h / 2, w * 0.36, h / 2], v: true }
    : { main: [0, 0, w, h * 0.58], a: [0, h * 0.58, w / 2, h * 0.42], b: [w / 2, h * 0.58, w / 2, h * 0.42], v: false };
  const resize = () => {
    W = host.clientWidth || 1; Hh = host.clientHeight || 1; renderer.setSize(W, Hh, false); L = layout(W, Hh);
    const pos = (el, r) => Object.assign(el.style, { left: r[0] + 16 + 'px', top: r[1] + 14 + 'px' });
    pos(lMain, L.main); pos(lA, L.a); pos(lB, L.b);
    if (L.v) { Object.assign(lines[0].style, { left: L.a[0] + 'px', top: '0', width: '1px', height: Hh + 'px' }); Object.assign(lines[1].style, { left: L.a[0] + 'px', top: L.b[1] + 'px', width: L.a[2] + 'px', height: '1px' }); }
    else { Object.assign(lines[0].style, { left: '0', top: L.a[1] + 'px', width: W + 'px', height: '1px' }); Object.assign(lines[1].style, { left: L.b[0] + 'px', top: L.b[1] + 'px', width: '1px', height: L.b[3] + 'px' }); }
  };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();

  const draw = (sc, cam, [x, y, w, h]) => {
    const gy = Hh - y - h; renderer.setViewport(x, gy, w, h); renderer.setScissor(x, gy, w, h);
    cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.render(sc, cam);
  };
  const fit = (cam, [, , w, h], t, dir, hw, hh) => {
    const tv = Math.tan(17 * PI / 180), d = 1.15 * Math.max(hh / tv, hw / (tv * (w / h)));
    const n = Math.hypot(...dir); cam.position.set(t[0] + dir[0] / n * d, t[1] + dir[1] / n * d, t[2] + dir[2] / n * d); cam.lookAt(...t);
  };
  let raf; const t0 = performance.now();
  const tick = () => {
    const t = (performance.now() - t0) / 1000;
    spin.rotation.y = t * 0.22;
    const sw = Math.sin(t * 0.4) * 0.08;
    fit(camNose, L.a, [0, -0.02, -1.63], [-0.7 - sw, 0.3, -0.5 + sw], 0.17, 0.12);
    fit(camSide, L.b, [0.17, 0.06, -0.31], [0.95, 0.35, -0.2 + sw], 0.22, 0.17);
    { const [, , w, h] = L.main, tv = Math.tan(14 * PI / 180), d = Math.max(0.36 / tv, 1.1 / (tv * (w / h)));
      camMain.position.set(-d, 0.05 + d * 0.16, 0); camMain.lookAt(0, 0.03, 0); }
    draw(main, camMain, L.main); draw(close, camNose, L.a); draw(close, camSide, L.b);
    raf = requestAnimationFrame(tick);
  };
  tick();
  return () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); host.innerHTML = ''; };
}

export const KIT = { Ripsaw };
