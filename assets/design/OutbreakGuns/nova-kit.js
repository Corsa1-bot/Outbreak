// Outbreak Models — Nova wonder weapon (plasma pistol). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (nova-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
  Glow: [0x2e8c3c, 0.4, 0],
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

/* ---------------- NOVA ----------------
   Retro-future plasma pistol. Origin = pistol-grip centre (raked, same grip as the Pistol).
   Bore y=0.14. Body z +0.08..-0.34, shroud + coils to -0.56, emitter core z=-0.68, front ring to ~-0.73.
   Sight line y=0.25 (top of rear notch posts = top of front post). Rings spin about local Z. */
function Nova(THREE) {
  const T = tools(THREE, { Accent: 0xa8682e });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.14, SL = 0.25;
  const root = G(null, 'Nova');
  const h = G(root, 'Handle');

  // ---- Body / slide
  B(h, 'Body', 'Steel', 0.12, 0.12, 0.42, 0, BY, -0.13);
  B(h, 'RearCap', 'SteelDark', 0.11, 0.1, 0.02, 0, 0.145, 0.088);
  B(h, 'BackBlock', 'Steel', 0.06, 0.03, 0.04, 0, 0.19, 0.095);
  B(h, 'FrontMount', 'SteelDark', 0.11, 0.11, 0.02, 0, BY, -0.345);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'TopBevel' + n, 'SteelDark', 0.008, 0.008, 0.4, s * 0.058, 0.198, -0.13);
    B(h, 'SidePanel' + n, 'SteelDark', 0.006, 0.07, 0.28, s * 0.062, 0.14, -0.12);
    [-0.04, -0.09, -0.14, -0.19].forEach((z, i) => B(h, 'Vent' + n + (i + 1), 'Polymer', 0.004, 0.045, 0.014, s * 0.0655, 0.14, z));
    [[0.17, 0.01], [0.17, -0.25], [0.11, 0.01], [0.11, -0.25]].forEach(([y, z], i) => C(h, 'PanelRivet' + n + (i + 1), 'Steel', 0.006, 0.006, s * 0.066, y, z, 0, 0, AX));
    C(h, 'BodyScrewFront' + n, 'Steel', 0.01, 0.006, s * 0.062, 0.185, -0.31, 0, 0, AX);
    C(h, 'BodyScrewRear' + n, 'Steel', 0.01, 0.006, s * 0.062, 0.185, 0.06, 0, 0, AX);
    C(h, 'TopRivetFront' + n, 'SteelDark', 0.006, 0.006, s * 0.062, 0.093, -0.32, 0, 0, AX);
    C(h, 'TopRivetRear' + n, 'SteelDark', 0.006, 0.006, s * 0.062, 0.093, 0.06, 0, 0, AX);
    B(h, 'FrameSeam' + n, 'SteelDark', 0.006, 0.006, 0.34, s * 0.052, 0.08, -0.14);
    C(h, 'FrameScrew' + n, 'Steel', 0.007, 0.006, s * 0.052, 0.055, -0.27, 0, 0, AX);
  }
  B(h, 'RailBase', 'SteelDark', 0.05, 0.012, 0.36, 0, 0.206, -0.15);
  for (let i = 0; i < 9; i++) B(h, 'RailRib' + (i + 1), 'Steel', 0.056, 0.01, 0.014, 0, 0.217, 0.0 - i * 0.037);
  B(h, 'RailCapFront', 'Steel', 0.056, 0.016, 0.012, 0, 0.214, -0.33);
  B(h, 'RailCapRear', 'Steel', 0.056, 0.016, 0.012, 0, 0.214, 0.03);
  B(h, 'RearSightBase', 'SteelDark', 0.06, 0.03, 0.03, 0, 0.215, 0.065);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.02, 0.02, -0.014, SL - 0.01, 0.065);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.02, 0.02, 0.014, SL - 0.01, 0.065);
  // Capacitor (top rear, right of the rail)
  C(h, 'Capacitor', 'SteelDark', 0.018, 0.12, 0.048, 0.215, -0.06, AX);
  C(h, 'CapacitorCapF', 'Steel', 0.02, 0.012, 0.048, 0.215, -0.122, AX);
  C(h, 'CapacitorCapR', 'Steel', 0.02, 0.012, 0.048, 0.215, 0.002, AX);
  // Dial gauge (left, rear)
  C(h, 'GaugeBezel', 'Steel', 0.028, 0.012, -0.066, 0.15, 0.05, 0, 0, AX);
  C(h, 'GaugeFace', 'Bone', 0.022, 0.004, -0.0735, 0.15, 0.05, 0, 0, AX);
  [-0.8, 0, 0.8].forEach((a, i) => B(h, 'GaugeTick' + (i + 1), 'Polymer', 0.002, 0.006, 0.003, -0.0758, 0.15 + Math.cos(a) * 0.017, 0.05 - Math.sin(a) * 0.017, -a));
  B(h, 'GaugeNeedle', 'ShellRed', 0.002, 0.016, 0.003, -0.0762, 0.157, 0.046, 0.5);
  C(h, 'GaugeHub', 'SteelDark', 0.004, 0.004, -0.077, 0.15, 0.05, 0, 0, AX);
  C(h, 'GaugeGlass', 'Glass', 0.022, 0.002, -0.0785, 0.15, 0.05, 0, 0, AX);
  // Power selector dial (left, front)
  C(h, 'SelectorDial', 'SteelDark', 0.018, 0.012, -0.066, 0.1, -0.3, 0, 0, AX);
  [0, PI / 3, 2 * PI / 3].forEach((a, i) => B(h, 'SelectorRidge' + (i + 1), 'Steel', 0.004, 0.034, 0.004, -0.073, 0.1, -0.3, a));
  // Copper bus bars + salvage cable to the coils (right)
  B(h, 'BusBarTop', 'Accent', 0.004, 0.01, 0.24, 0.0665, 0.178, -0.13);
  B(h, 'BusBarBottom', 'Accent', 0.004, 0.01, 0.24, 0.0665, 0.102, -0.13);
  B(h, 'CableJack', 'Steel', 0.016, 0.022, 0.022, 0.068, 0.105, -0.26);
  B(h, 'CableA', 'Polymer', 0.012, 0.012, 0.07, 0.072, 0.098, -0.3, 0.3);
  B(h, 'CableB', 'Polymer', 0.012, 0.012, 0.07, 0.062, 0.093, -0.37, -0.2, -0.25);
  B(h, 'CableC', 'Polymer', 0.012, 0.012, 0.05, 0.05, 0.1, -0.425, -0.5, -0.5);
  B(h, 'CablePlug', 'Steel', 0.014, 0.018, 0.018, 0.045, 0.108, -0.448);
  // EjectionPort: louvered heat vent (right, front-top)
  B(h, 'HeatVent', 'Polymer', 0.004, 0.035, 0.07, 0.0625, 0.182, -0.29);
  [0.172, 0.182, 0.192].forEach((y, i) => B(h, 'HeatLouver' + (i + 1), 'Steel', 0.01, 0.004, 0.072, 0.065, y, -0.29, 0, 0, 0.5));

  // ---- Lower frame + trigger group (Steel)
  B(h, 'LowerFrame', 'SteelDark', 0.1, 0.05, 0.34, 0, 0.055, -0.14);
  B(h, 'GuardBottom', 'Steel', 0.026, 0.016, 0.14, 0, -0.02, -0.12);
  B(h, 'GuardFront', 'Steel', 0.026, 0.06, 0.016, 0, 0.005, -0.19);
  C(h, 'GuardCorner', 'Steel', 0.014, 0.026, 0, -0.014, -0.183, 0, 0, AX);
  B(h, 'GuardUndercut', 'Steel', 0.026, 0.016, 0.04, 0, -0.022, -0.05, -0.25);
  B(h, 'Trigger', 'Steel', 0.014, 0.05, 0.016, 0, 0.01, -0.1, 0.2);
  S(h, 'TriggerTip', 'Steel', 0.009, 0, -0.014, -0.105);
  C(h, 'TriggerPin', 'SteelDark', 0.005, 0.104, 0, 0.05, -0.1, 0, 0, AX);

  // ---- Grip: taped upper, open cell window lower
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripCore', 'SteelDark', 0.088, 0.195, 0.118, 0, 0.0425, 0);
  [0.115, 0.08, 0.045, 0.01, -0.025, -0.045].forEach((y, i) => B(gg, 'Tape' + (i + 1), 'GripPolymer', 0.095, i === 5 ? 0.014 : 0.033, 0.125, 0, y, 0, 0, 0, (i % 2 ? 1 : -1) * 0.035));
  B(gg, 'TapeFlap', 'GripPolymer', 0.004, 0.03, 0.03, 0.05, -0.04, 0.045, 0.4);
  B(gg, 'Beavertail', 'SteelDark', 0.09, 0.025, 0.07, 0, 0.145, 0.07, 0.15);
  B(gg, 'FrontStrap', 'SteelDark', 0.09, 0.095, 0.04, 0, -0.1, -0.04);
  B(gg, 'BackStrap', 'SteelDark', 0.09, 0.095, 0.01, 0, -0.1, 0.055);
  B(gg, 'BasePlate', 'Steel', 0.1, 0.02, 0.065, 0, -0.15, -0.035);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(gg, 'WindowFront' + n, 'Steel', 0.004, 0.09, 0.008, s * 0.046, -0.1, -0.018);
    B(gg, 'WindowRear' + n, 'Steel', 0.004, 0.09, 0.008, s * 0.046, -0.1, 0.052);
    C(gg, 'StrapScrew' + n, 'Steel', 0.007, 0.006, s * 0.046, -0.1, -0.045, 0, 0, AX);
  }

  // ---- Shroud, coils, front sight, emitter mount
  C(h, 'Shroud', 'Steel', 0.05, 0.22, 0, BY, -0.45, AX);
  B(h, 'ShroudRail', 'SteelDark', 0.03, 0.02, 0.2, 0, 0.082, -0.45);
  [-0.38, -0.45, -0.52].forEach((z, i) => B(h, 'HeatFin' + (i + 1), 'Steel', 0.05, 0.03, 0.006, 0, 0.068, z));
  for (const [n, z0] of [['A', -0.37], ['B', -0.47]]) {
    C(h, 'Coil' + n + 'Glow', 'Glow', 0.054, 0.06, 0, BY, z0 - 0.03, AX);
    for (let i = 0; i < 5; i++) C(h, 'Coil' + n + 'Wind' + (i + 1), 'Accent', 0.06, 0.008, 0, BY, z0 - 0.004 - i * 0.013, AX);
    C(h, 'Coil' + n + 'CollarF', 'SteelDark', 0.062, 0.008, 0, BY, z0 - 0.064, AX);
    C(h, 'Coil' + n + 'CollarR', 'SteelDark', 0.062, 0.008, 0, BY, z0 + 0.004, AX);
    C(h, 'Coil' + n + 'ClampL', 'Steel', 0.006, 0.006, -0.064, BY, z0 + 0.004, 0, 0, AX);
    C(h, 'Coil' + n + 'ClampR', 'Steel', 0.006, 0.006, 0.064, BY, z0 + 0.004, 0, 0, AX);
  }
  B(h, 'FrontSightBase', 'SteelDark', 0.03, 0.03, 0.022, 0, 0.2, -0.548);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.035, 0.012, 0, SL - 0.0175, -0.548);
  B(h, 'FrontSightEarL', 'Steel', 0.006, 0.03, 0.02, -0.018, 0.225, -0.548);
  B(h, 'FrontSightEarR', 'Steel', 0.006, 0.03, 0.02, 0.018, 0.225, -0.548);
  C(h, 'InnerBarrel', 'SteelDark', 0.026, 0.06, 0, BY, -0.59, AX);
  C(h, 'EmitterPlate', 'SteelDark', 0.04, 0.015, 0, BY, -0.62, AX);
  for (let i = 0; i < 3; i++) {
    const a = i * 2 * PI / 3;
    B(h, 'EmitterProng' + (i + 1), 'Steel', 0.008, 0.008, 0.07, Math.sin(a) * 0.033, BY + Math.cos(a) * 0.033, -0.655, 0, 0, -a);
  }
  C(h, 'CoreRod', 'Glow', 0.016, 0.06, 0, BY, -0.65, AX);
  S(h, 'CoreSphere', 'Glow', 0.03, 0, BY, -0.68);

  // ---- Rings (spin about the bore axis)
  const rg = G(root, 'Rings', 0, BY, -0.68);
  const ring = (n, r, z, tilt, fins) => {
    const g = G(rg, n, 0, 0, z, tilt);
    const N = 10, seg = 2 * r * Math.tan(PI / N) + 0.004;
    for (let i = 0; i < N; i++) {
      const a = i * 2 * PI / N;
      B(g, 'Seg' + (i + 1), 'SteelDark', seg, 0.012, 0.012, Math.sin(a) * r, Math.cos(a) * r, 0, 0, 0, -a);
    }
    for (let i = 0; i < fins; i++) {
      const a = PI / N + i * 2 * PI / fins;
      B(g, 'Fin' + (i + 1), 'Steel', 0.008, 0.026, 0.02, Math.sin(a) * (r + 0.018), Math.cos(a) * (r + 0.018), 0, 0, 0, -a);
    }
    return g;
  };
  ring('RingRear', 0.085, 0.04, 0, 4);
  ring('RingMid', 0.07, 0, 0.09, 3);
  const r3 = ring('RingFront', 0.056, -0.045, 0, 3);
  C(r3, 'Hub', 'SteelDark', 0.022, 0.012, 0, 0, 0, AX);
  for (let i = 0; i < 3; i++) {
    const a = PI / 3 + i * 2 * PI / 3;
    B(r3, 'Spoke' + (i + 1), 'SteelDark', 0.006, 0.036, 0.006, Math.sin(a) * 0.039, Math.cos(a) * 0.039, 0, 0, 0, -a);
  }

  // ---- Mag: energy cell in a steel cage (raked with the grip, drops out the base)
  const m = G(root, 'Mag', 0, 0, 0, RAKE);
  const cz = 0.017, cy = -0.1;
  C(m, 'CellBody', 'Glow', 0.022, 0.045, 0, cy, cz);
  S(m, 'CellTop', 'Glow', 0.022, 0, cy + 0.0225, cz);
  S(m, 'CellBottom', 'Glow', 0.022, 0, cy - 0.0225, cz);
  C(m, 'CellBandA', 'SteelDark', 0.0235, 0.005, 0, cy + 0.012, cz);
  C(m, 'CellBandB', 'SteelDark', 0.0235, 0.005, 0, cy - 0.012, cz);
  for (const [n, x, z] of [['FL', -0.028, -0.011], ['FR', 0.028, -0.011], ['BL', -0.028, 0.045], ['BR', 0.028, 0.045]])
    B(m, 'CageBar' + n, 'SteelDark', 0.006, 0.1, 0.006, x, cy, z);
  C(m, 'CageTop', 'Steel', 0.034, 0.01, 0, -0.051, cz);
  B(m, 'CageBottom', 'Steel', 0.1, 0.022, 0.075, 0, -0.151, 0.02);
  B(m, 'PullTab', 'SteelDark', 0.03, 0.01, 0.02, 0, -0.165, 0.05);
  C(m, 'ContactA', 'Brass', 0.006, 0.006, -0.012, -0.044, cz);
  C(m, 'ContactB', 'Brass', 0.006, 0.006, 0.012, -0.044, cz);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -0.68);
  X(root, 'EjectionPort', 0.068, 0.182, -0.29);
  return root;
}

export const KIT = { Nova };
