// Outbreak Models — Gale (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (gale-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
  Glow: [0x7a8c8c, 0.4, 0],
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

/* ---------------- GALE ----------------
   Shoulder-fired air cannon (leaf blower + scuba tank + plumbing). Origin = pistol-grip centre (raked).
   Bore y=0.22. Body z +0.05..-0.95 (r 0.11), bell to mouth z=-1.17, fan z~0.1, stock pad to +0.705.
   Sight line y=0.415 (top of rear notch posts = top of front post). Rings (fan + grille) spin about local Z. */
function Gale(THREE) {
  const T = tools(THREE, { Accent: 0xa8682e });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.22, SL = 0.415, R = 0.11;
  const root = G(null, 'Gale');
  const h = G(root, 'Handle');
  const ringAt = (p, n, m, r, cnt, thick, depth, x0, y0, z0, startA = 0) => {
    const seg = 2 * r * Math.tan(PI / cnt) + 0.004;
    for (let i = 0; i < cnt; i++) { const a = startA + i * 2 * PI / cnt;
      B(p, n + (i + 1), m, seg, thick, depth, x0 + Math.sin(a) * r, y0 + Math.cos(a) * r, z0, 0, 0, -a); }
  };

  // ---- Barrel-body with welds, clamps, bolts
  C(h, 'Body', 'Steel', R, 1.0, 0, BY, -0.45, AX);
  B(h, 'BottomWeld', 'SteelDark', 0.012, 0.008, 0.96, 0, BY - R - 0.002, -0.45);
  [-0.2, -0.55, -0.85].forEach((z, i) => {
    C(h, 'WeldSeam' + (i + 1), 'SteelDark', R + 0.003, 0.012, 0, BY, z, AX);
    [PI / 4, 3 * PI / 4, 5 * PI / 4, 7 * PI / 4].forEach((a, j) => C(h, 'WeldRivet' + (i + 1) + (j + 1), 'Steel', 0.006, 0.006, Math.sin(a) * (R + 0.005), BY + Math.cos(a) * (R + 0.005), z + 0.02, 0, 0, -a));
  });
  for (const [n, z] of [['A', -0.35], ['B', -0.7]]) {
    C(h, 'Clamp' + n, 'Steel', R + 0.008, 0.03, 0, BY, z, AX);
    B(h, 'Clamp' + n + 'Lug', 'SteelDark', 0.03, 0.04, 0.034, R + 0.02, BY + 0.03, z);
    C(h, 'Clamp' + n + 'BoltTop', 'Steel', 0.007, 0.05, R + 0.02, BY + 0.06, z);
    C(h, 'Clamp' + n + 'BoltNut', 'SteelDark', 0.01, 0.008, R + 0.02, BY + 0.003, z);
  }
  C(h, 'RearFlange', 'SteelDark', 0.125, 0.02, 0, BY, 0.06, AX);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3 + PI / 6;
    C(h, 'FlangeBolt' + (i + 1), 'Steel', 0.007, 0.008, Math.sin(a) * 0.115, BY + Math.cos(a) * 0.115, 0.073, AX); }

  // ---- Bell muzzle
  [[0.12, 0.04, -0.97], [0.14, 0.06, -1.02], [0.165, 0.06, -1.08], [0.19, 0.06, -1.14]].forEach(([r, l, z], i) => {
    C(h, 'Bell' + (i + 1), 'Steel', r, l, 0, BY, z, AX);
    if (i) C(h, 'BellSeam' + i, 'SteelDark', r - 0.015 + 0.004, 0.008, 0, BY, z + l / 2 + 0.002, AX);
  });
  C(h, 'BellLip', 'SteelDark', 0.196, 0.014, 0, BY, -1.15, AX);
  C(h, 'BellGlowRing', 'Glow', 0.182, 0.004, 0, BY, -1.1715, AX);
  C(h, 'BellMouthDark', 'Polymer', 0.165, 0.004, 0, BY, -1.173, AX);
  C(h, 'BellThroat', 'Hair', 0.09, 0.006, 0, BY, -1.176, AX);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3;
    C(h, 'BellBolt' + (i + 1), 'SteelDark', 0.008, 0.008, Math.sin(a) * 0.15, BY + Math.cos(a) * 0.15, -1.112, AX); }

  // ---- Sights
  B(h, 'RearSightTower', 'SteelDark', 0.04, 0.06, 0.03, 0, 0.355, 0.0);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.03, 0.02, -0.014, SL - 0.015, 0.0);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.03, 0.02, 0.014, SL - 0.015, 0.0);
  B(h, 'FrontSightBase', 'SteelDark', 0.03, 0.02, 0.03, 0, 0.392, -1.08);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.025, 0.012, 0, SL - 0.0125, -1.08);
  B(h, 'FrontSightEarL', 'Steel', 0.006, 0.025, 0.02, -0.018, 0.405, -1.08);
  B(h, 'FrontSightEarR', 'Steel', 0.006, 0.025, 0.02, 0.018, 0.405, -1.08);

  // ---- Pressure gauge (top right, tilted to the shooter), backlit
  C(h, 'GaugeStem', 'Steel', 0.012, 0.05, 0.075, 0.345, -0.25);
  const gz = G(h, 'Gauge', 0.075, 0.395, -0.25, -0.6);
  C(gz, 'Case', 'SteelDark', 0.06, 0.03, 0, 0, 0, AX);
  C(gz, 'Bezel', 'Steel', 0.062, 0.008, 0, 0, 0.016, AX);
  C(gz, 'Backlight', 'Glow', 0.055, 0.004, 0, 0, 0.0165, AX);
  C(gz, 'Face', 'Bone', 0.05, 0.004, 0, 0, 0.018, AX);
  [-0.9, 0, 0.9].forEach((a, i) => B(gz, 'Tick' + (i + 1), 'Polymer', 0.003, 0.01, 0.002, Math.sin(a) * 0.04, Math.cos(a) * 0.04, 0.0205, 0, 0, -a));
  B(gz, 'Needle', 'ShellRed', 0.003, 0.04, 0.002, 0.01, 0.016, 0.021, 0, 0, -0.55);
  C(gz, 'Hub', 'SteelDark', 0.006, 0.004, 0, 0, 0.022, AX);
  C(gz, 'Glass', 'Glass', 0.05, 0.002, 0, 0, 0.0245, AX);

  // ---- Pressure tank (left) with straps, valve wheel, hose
  const TX = -0.19, TY = 0.2;
  C(h, 'Tank', 'Denim', 0.075, 0.5, TX, TY, -0.5, AX);
  S(h, 'TankDomeRear', 'Denim', 0.075, TX, TY, -0.25);
  S(h, 'TankDomeFront', 'Denim', 0.075, TX, TY, -0.75);
  B(h, 'TankLabel', 'Cloth', 0.004, 0.06, 0.16, TX - 0.075, TY, -0.5);
  C(h, 'TankLabelRivetA', 'SteelDark', 0.005, 0.004, TX - 0.078, TY + 0.02, -0.43, 0, 0, AX);
  C(h, 'TankLabelRivetB', 'SteelDark', 0.005, 0.004, TX - 0.078, TY + 0.02, -0.57, 0, 0, AX);
  for (const [n, z] of [['A', -0.38], ['B', -0.62]]) {
    C(h, 'Strap' + n, 'Steel', 0.079, 0.025, TX, TY, z, AX);
    B(h, 'StrapBridge' + n, 'Steel', 0.07, 0.02, 0.025, -0.135, TY + 0.01, z);
    B(h, 'StrapBuckle' + n, 'SteelDark', 0.02, 0.03, 0.03, TX - 0.078, TY, z);
    C(h, 'StrapBolt' + n, 'SteelDark', 0.006, 0.03, TX - 0.078, TY, z, 0, 0, AX);
  }
  C(h, 'TankValve', 'Brass', 0.024, 0.04, TX, TY, -0.165, AX);
  C(h, 'ValveStem', 'Steel', 0.006, 0.05, TX - 0.03, TY, -0.165, 0, 0, AX);
  C(h, 'ValveWheel', 'ShellRed', 0.032, 0.01, TX - 0.055, TY, -0.165, 0, 0, AX);
  C(h, 'ValveWheelHub', 'SteelDark', 0.01, 0.014, TX - 0.055, TY, -0.165, 0, 0, AX);
  [0, PI / 3, 2 * PI / 3].forEach((a, i) => B(h, 'ValveSpoke' + (i + 1), 'ShellRed', 0.012, 0.06, 0.008, TX - 0.059, TY, -0.165, a));
  const hp = [[TX, TY + 0.03, -0.16], [TX + 0.01, 0.29, -0.13], [-0.13, 0.33, -0.1], [-0.08, 0.34, -0.1], [-0.05, 0.325, -0.12]];
  for (let i = 0; i < 4; i++) {
    const a = hp[i], b = hp[i + 1], d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], len = Math.hypot(...d) + 0.02;
    const seg = B(h, 'Hose' + (i + 1), 'Polymer', 0.026, 0.026, len, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    seg.lookAt(new THREE.Vector3(...b));
  }
  C(h, 'HoseFittingTank', 'Brass', 0.018, 0.03, TX, TY + 0.03, -0.165);
  C(h, 'HoseFittingBody', 'Brass', 0.018, 0.03, -0.05, 0.32, -0.12, 0, 0, 0.5);

  // ---- Copper pipe run (right) + pressure-release valve (EjectionPort)
  B(h, 'PipeA', 'Accent', 0.018, 0.018, 0.5, 0.125, 0.17, -0.5);
  B(h, 'PipeB', 'Accent', 0.018, 0.06, 0.018, 0.125, 0.2, -0.75);
  S(h, 'PipeElbowA', 'Accent', 0.014, 0.125, 0.17, -0.75);
  S(h, 'PipeElbowB', 'Accent', 0.014, 0.125, 0.17, -0.25);
  B(h, 'PipeC', 'Accent', 0.018, 0.018, 0.12, 0.125, 0.17, -0.19);
  B(h, 'PipeBracketA', 'SteelDark', 0.02, 0.03, 0.02, 0.115, 0.17, -0.4);
  B(h, 'PipeBracketB', 'SteelDark', 0.02, 0.03, 0.02, 0.115, 0.17, -0.6);
  C(h, 'ReleaseValve', 'Brass', 0.022, 0.04, 0.125, 0.24, -0.12, 0, 0, AX);
  C(h, 'ReleaseCap', 'Steel', 0.026, 0.012, 0.15, 0.24, -0.12, 0, 0, AX);
  C(h, 'ReleaseHole', 'Polymer', 0.008, 0.004, 0.157, 0.24, -0.12, 0, 0, AX);
  B(h, 'ReleaseLever', 'Steel', 0.008, 0.05, 0.012, 0.15, 0.275, -0.12, 0, 0, -0.4);
  for (const [n, x, z] of [['A', 0.0, -0.62], ['B', 0.0, -0.08]]) {
    B(h, 'Warning' + n, 'Brass', 0.07, 0.005, 0.05, x, BY + R + 0.002, z);
    B(h, 'Warning' + n + 'Stripe1', 'SteelDark', 0.012, 0.006, 0.05, x - 0.02, BY + R + 0.003, z, 0, 0.6);
    B(h, 'Warning' + n + 'Stripe2', 'SteelDark', 0.012, 0.006, 0.05, x + 0.015, BY + R + 0.003, z, 0, 0.6);
  }

  // ---- Lower frame, trigger group, grip
  B(h, 'LowerFrame', 'SteelDark', 0.09, 0.05, 0.3, 0, 0.11, -0.12);
  B(h, 'GuardBottom', 'Steel', 0.026, 0.016, 0.14, 0, -0.02, -0.12);
  B(h, 'GuardFront', 'Steel', 0.026, 0.1, 0.016, 0, 0.03, -0.19);
  C(h, 'GuardCorner', 'Steel', 0.014, 0.026, 0, -0.014, -0.183, 0, 0, AX);
  B(h, 'GuardUndercut', 'Steel', 0.026, 0.016, 0.04, 0, -0.022, -0.05, -0.25);
  B(h, 'Trigger', 'Steel', 0.014, 0.06, 0.016, 0, 0.03, -0.1, 0.2);
  S(h, 'TriggerTip', 'Steel', 0.009, 0, 0.0, -0.106);
  C(h, 'TriggerPin', 'SteelDark', 0.005, 0.094, 0, 0.1, -0.1, 0, 0, AX);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripCore', 'SteelDark', 0.088, 0.28, 0.118);
  [0.1, 0.06, 0.02, -0.02, -0.06, -0.1].forEach((y, i) => B(gg, 'Tape' + (i + 1), 'GripPolymer', 0.095, 0.036, 0.125, 0, y, 0, 0, 0, (i % 2 ? 1 : -1) * 0.035));
  B(gg, 'TapeFlap', 'GripPolymer', 0.004, 0.03, 0.03, 0.05, -0.115, 0.045, 0.4);
  B(gg, 'BasePlate', 'Steel', 0.1, 0.02, 0.13, 0, -0.148, 0);
  C(gg, 'BaseScrew', 'SteelDark', 0.007, 0.004, 0, -0.159, 0.01);
  B(gg, 'Beavertail', 'SteelDark', 0.09, 0.025, 0.07, 0, 0.145, 0.07, 0.15);

  // ---- Vertical front grip
  B(h, 'FrontGripMount', 'SteelDark', 0.06, 0.03, 0.1, 0, 0.1, -0.5);
  C(h, 'FrontGripMountBolt', 'Steel', 0.006, 0.066, 0, 0.1, -0.5, 0, 0, AX);
  const fg = G(h, 'FrontGrip', 0, -0.02, -0.5);
  B(fg, 'Body', 'GripPolymer', 0.075, 0.22, 0.085);
  [0.05, -0.005, -0.06].forEach((y, i) => B(fg, 'Ridge' + (i + 1), 'GripPolymer', 0.072, 0.02, 0.012, 0, y, -0.046));
  [0.0225, -0.0325, -0.0875].forEach((y, i) => B(fg, 'Groove' + (i + 1), 'Polymer', 0.066, 0.01, 0.006, 0, y, -0.043));
  C(fg, 'Cap', 'Steel', 0.045, 0.02, 0, -0.118, 0);
  C(fg, 'CapNut', 'SteelDark', 0.012, 0.006, 0, -0.131, 0);

  // ---- Skeleton shoulder stock + rubber pad
  const bar = (n, a, b, t = 0.028) => { const dy = b[0] - a[0], dz = b[1] - a[1], len = Math.hypot(dy, dz);
    B(h, n, 'SteelDark', t, t, len, 0, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, Math.atan2(-dy / len, dz / len)); };
  bar('StockTopBar', [0.09, 0.02], [0.17, 0.66]);
  bar('StockBottomBar', [0.03, 0.07], [-0.1, 0.66]);
  bar('StockStrut', [0.12, 0.36], [-0.03, 0.38], 0.024);
  bar('StockBrace', [0.13, 0.4], [-0.06, 0.6], 0.02);
  B(h, 'ButtFrame', 'Steel', 0.08, 0.32, 0.03, 0, 0.04, 0.665);
  B(h, 'CheekWrap', 'GripPolymer', 0.05, 0.045, 0.2, 0, 0.145, 0.45, -0.12);
  B(h, 'ButtPad', 'Polymer', 0.09, 0.34, 0.04, 0, 0.04, 0.685);
  [-0.06, 0.04, 0.14].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.092, 0.01, 0.042, 0, y, 0.686));
  C(h, 'PadScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.17, 0.706, AX);
  C(h, 'PadScrewBottom', 'SteelDark', 0.007, 0.004, 0, -0.09, 0.706, AX);
  [[0.09, 0.03], [0.03, 0.08], [0.12, 0.37], [0.165, 0.65]].forEach(([y, z], i) => C(h, 'StockBolt' + (i + 1), 'Steel', 0.008, 0.034, 0, y, z, 0, 0, AX));

  // ---- Canister socket
  C(h, 'CanisterSocket', 'SteelDark', 0.05, 0.03, 0, 0.1, -0.28);

  // ---- Rings: intake fan + guard grille
  const rg = G(root, 'Rings', 0, BY, 0.1);
  C(rg, 'Hub', 'SteelDark', 0.03, 0.04, 0, 0, 0, AX);
  S(rg, 'Spinner', 'Steel', 0.024, 0, 0, 0.022);
  for (let i = 0; i < 6; i++) {
    const bg = G(rg, 'Blade' + (i + 1), 0, 0, 0, 0, 0, -i * PI / 3);
    B(bg, 'Blade', 'Steel', 0.035, 0.075, 0.006, 0, 0.068, 0, 0, 0.45);
  }
  ringAt(rg, 'GrilleOuter', 'SteelDark', 0.118, 12, 0.008, 0.008, 0, 0, 0.04);
  ringAt(rg, 'GrilleInner', 'SteelDark', 0.06, 8, 0.008, 0.008, 0, 0, 0.04);
  B(rg, 'GrilleCrossH', 'SteelDark', 0.236, 0.008, 0.008, 0, 0, 0.04);
  B(rg, 'GrilleCrossV', 'SteelDark', 0.008, 0.236, 0.008, 0, 0, 0.04);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3 + PI / 6;
    B(rg, 'CageBar' + (i + 1), 'SteelDark', 0.008, 0.008, 0.06, Math.sin(a) * 0.118, Math.cos(a) * 0.118, 0.01); }

  // ---- Mag: compressed-air canister (twists out downward)
  const m = G(root, 'Mag', 0, 0, -0.28);
  C(m, 'Canister', 'Steel', 0.04, 0.17, 0, -0.02, 0);
  S(m, 'CanisterDome', 'Steel', 0.04, 0, -0.105, 0);
  C(m, 'CanisterBand', 'ClothDark', 0.041, 0.05, 0, -0.03, 0);
  C(m, 'ThreadCollar', 'SteelDark', 0.043, 0.014, 0, 0.068, 0);
  C(m, 'ValveHead', 'Brass', 0.025, 0.03, 0, 0.088, 0);
  C(m, 'ValveKnurlA', 'SteelDark', 0.026, 0.004, 0, 0.08, 0);
  C(m, 'ValveKnurlB', 'SteelDark', 0.026, 0.004, 0, 0.096, 0);
  B(m, 'TwistGrip', 'SteelDark', 0.012, 0.03, 0.084, 0, -0.1, 0);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -1.17);
  X(root, 'LeftGrip', 0, -0.02, -0.5);
  X(root, 'EjectionPort', 0.157, 0.24, -0.12);
  return root;
}

export const KIT = { Gale };
