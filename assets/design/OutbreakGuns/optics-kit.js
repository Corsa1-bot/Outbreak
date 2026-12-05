// Outbreak Models — gunsmith optics. 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// ORIGIN of every optic = centre of the TOP of the gun's rail at the REAR end of the optic's base. Rail 0.056 wide, top y 0.
// Nothing reaches lower than y -0.008 (jaw lips only) and side knobs sit on the base: our guns' tops are wider than a rail.
// Each optic: root group <Name> with ONE group `Body`; markers EyeRear / EyeFront / Reticle on the sight axis (x 0).
// The reticle is NOT modelled: the game draws it on LensFront's rear (+Z) face.
// Briefs + CoD research: brief-optic-*.md and vault/armoury.md "Gunsmith optics".

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
  Rubber: [0x161616, 0.95, 0], GlassRear: [0x2c3c4c, 0.08, 0.3],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass' || n === 'GlassRear') { o.transparent = true; o.opacity = n === 'Glass' ? 0.45 : 0.3; }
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
const AX = PI / 2; // cylinder along Z (rx) or X (rz)

/* ---------------- HOLO (Claude Design, 2026-12-05 v2: CoD Corp Combat Holo / EXPS3) ----------------
   Low compact holographic sight: thin roll-bar hood around a big clear window, roof sloping down to the front.
   Window |x| < 0.050, 0.044 < y < 0.108 (sight axis y 0.076), clear along the whole length. Brief: brief-optic-holo-v2.md. */
function OpticHolo(THREE) {
  const { B, C, G, X } = tools(THREE);
  const AX = PI / 2;
  const root = G(null, 'OpticHolo');
  root.userData.window = { x: 0.050, y0: 0.044, y1: 0.108 };
  const b = G(root, 'Body');

  // ---- Base (rail clamp)
  B(b, 'BasePlate', 'SteelDark', 0.074, 0.012, 0.20, 0, 0.006, -0.10);
  B(b, 'BaseJawL', 'SteelDark', 0.010, 0.011, 0.18, -0.033, -0.003, -0.10);
  B(b, 'BaseJawR', 'SteelDark', 0.010, 0.011, 0.14, 0.033, -0.003, -0.10);
  B(b, 'ClampSeam', 'Rubber', 0.0015, 0.010, 0.14, 0.03775, 0.007, -0.10);
  B(b, 'ClampBar', 'SteelDark', 0.010, 0.010, 0.14, 0.0435, 0.007, -0.10);
  C(b, 'ClampScrewRear', 'Steel', 0.003, 0.002, 0.0495, 0.007, -0.045, 0, 0, AX);
  C(b, 'ClampScrewFront', 'Steel', 0.003, 0.002, 0.0495, 0.007, -0.155, 0, 0, AX);
  // QD lever (right), lying forward along the base
  B(b, 'QDBracket', 'SteelDark', 0.008, 0.010, 0.016, 0.0525, 0.007, -0.05);
  C(b, 'QDBoss', 'Steel', 0.007, 0.008, 0.060, 0.009, -0.05, 0, 0, AX);
  B(b, 'QDLever', 'SteelDark', 0.008, 0.014, 0.08, 0.061, 0.009, -0.088);
  B(b, 'QDLeverPad', 'Polymer', 0.010, 0.014, 0.016, 0.0615, 0.009, -0.122);
  B(b, 'QDPadRidge1', 'Rubber', 0.0108, 0.0145, 0.002, 0.0615, 0.009, -0.118);
  B(b, 'QDPadRidge2', 'Rubber', 0.0108, 0.0145, 0.002, 0.0615, 0.009, -0.126);
  C(b, 'QDNut', 'Brass', 0.004, 0.003, 0.0655, 0.009, -0.05, 0, 0, AX);
  // Cross-bolt head (left)
  C(b, 'CrossBoltHead', 'SteelDark', 0.005, 0.005, -0.0395, 0.007, -0.10, 0, 0, AX);
  B(b, 'CrossBoltSlot', 'Polymer', 0.0006, 0.007, 0.0015, -0.0422, 0.007, -0.10);

  // ---- Low body (y 0.012..0.042)
  B(b, 'LowBody', 'Polymer', 0.112, 0.030, 0.19, 0, 0.027, -0.10);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(b, 'BodyBevelRear' + n, 'SteelDark', 0.006, 0.006, 0.04, s * 0.0545, 0.0405, -0.025, 0, 0, PI / 4);
    B(b, 'BodyBevelFront' + n, 'SteelDark', 0.006, 0.006, 0.035, s * 0.0545, 0.0405, -0.1775, 0, 0, PI / 4);
    B(b, 'BodySeam' + n, 'SteelDark', 0.0008, 0.002, 0.17, s * 0.0564, 0.022, -0.10);
  }
  B(b, 'BodyBevelBack', 'SteelDark', 0.10, 0.004, 0.004, 0, 0.0405, -0.0055, PI / 4);
  B(b, 'RearPad', 'Rubber', 0.08, 0.016, 0.0016, 0, 0.026, -0.0045);
  // Transverse battery tube across the front
  C(b, 'BatteryTube', 'Polymer', 0.015, 0.12, 0, 0.028, -0.18, 0, 0, AX);
  C(b, 'BatteryCap', 'SteelDark', 0.016, 0.010, 0.065, 0.028, -0.18, 0, 0, AX);
  [0.0615, 0.065, 0.0685].forEach((x, i) => C(b, 'CapKnurl' + (i + 1), 'Steel', 0.0168, 0.0012, x, 0.028, -0.18, 0, 0, AX));
  B(b, 'CoinSlot', 'Brass', 0.0008, 0.020, 0.004, 0.0704, 0.028, -0.18);
  C(b, 'BatteryEndL', 'Polymer', 0.0155, 0.004, -0.061, 0.028, -0.18, 0, 0, AX);
  C(b, 'BatteryBandL', 'SteelDark', 0.0153, 0.002, -0.0575, 0.028, -0.18, 0, 0, AX);
  // Up/down buttons (left rear)
  B(b, 'ButtonBezel', 'SteelDark', 0.0015, 0.016, 0.034, -0.05675, 0.027, -0.024);
  B(b, 'ButtonUp', 'Rubber', 0.003, 0.010, 0.012, -0.058, 0.027, -0.015);
  B(b, 'ButtonDown', 'Rubber', 0.003, 0.010, 0.012, -0.058, 0.027, -0.033);
  // Adjusters (right) + deck screws, all below y 0.044
  C(b, 'WindageAdjuster', 'Steel', 0.005, 0.003, 0.0575, 0.027, -0.025, 0, 0, AX);
  B(b, 'WindageSlot', 'Polymer', 0.0008, 0.0016, 0.008, 0.0592, 0.027, -0.025);
  C(b, 'ElevationAdjuster', 'Steel', 0.005, 0.0016, 0.036, 0.0428, -0.028);
  B(b, 'ElevationSlot', 'Polymer', 0.008, 0.0004, 0.0016, 0.036, 0.0437, -0.028);
  C(b, 'DeckScrewA', 'Steel', 0.003, 0.0012, -0.036, 0.0426, -0.020);
  C(b, 'DeckScrewB', 'Steel', 0.003, 0.0012, 0.008, 0.0426, -0.014);

  // ---- Roll-bar hood (z -0.045..-0.160), roof slopes 0.120 (rear) -> 0.112 (front)
  const Z0 = -0.045, Z1 = -0.16, zc = (Z0 + Z1) / 2, len = Z0 - Z1;
  const th = Math.atan2(0.008, len), L = Math.hypot(len, 0.008), cs = Math.cos(th);
  const yTop = (z) => 0.112 + (z - Z1) * (0.008 / len);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(b, 'HoodSide' + n, 'SteelDark', 0.005, 0.063, len, s * 0.0535, 0.0755, zc);
    B(b, 'HoodSideCap' + n, 'SteelDark', 0.0054, 0.010, L, s * 0.0535, yTop(zc) - 0.004 / cs - 0.005 / cs, zc, -th);
    C(b, 'HoodCorner' + n, 'SteelDark', 0.003, L, s * 0.053, yTop(zc) - 0.003, zc, AX - th);
    B(b, 'HoodSeam' + n, 'Rubber', 0.0052, 0.002, len, s * 0.0535, 0.043, zc);
    B(b, 'HoodFootRear' + n, 'SteelDark', 0.006, 0.008, 0.012, s * 0.0565, 0.048, Z0 - 0.006);
    B(b, 'HoodFootFront' + n, 'SteelDark', 0.006, 0.008, 0.012, s * 0.0565, 0.048, Z1 + 0.006);
    C(b, 'HoodScrewRecess' + n, 'Polymer', 0.0045, 0.0008, s * 0.0564, 0.054, zc, 0, 0, AX);
    C(b, 'HoodScrew' + n, 'Steel', 0.0028, 0.0006, s * 0.0563, 0.054, zc, 0, 0, AX);
  }
  B(b, 'HoodRoof', 'SteelDark', 0.106, 0.004, L, 0, yTop(zc) - 0.002 / cs + 0.0001, zc, -th);
  B(b, 'WitnessStripe', 'Brass', 0.096, 0.0008, 0.010, 0, yTop(-0.058) + 0.0004, -0.058, -th);
  B(b, 'SerialPlate', 'Steel', 0.0006, 0.016, 0.04, -0.0563, 0.08, -0.10);
  // Gaskets: hood inner faces + above/below the opening only
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(b, 'GasketRear' + n, 'Rubber', 0.0008, 0.064, 0.008, s * 0.0506, 0.076, -0.052);
    B(b, 'GasketFront' + n, 'Rubber', 0.0008, 0.064, 0.008, s * 0.0506, 0.076, -0.152);
  }
  B(b, 'GasketRoofRear', 'Rubber', 0.100, 0.0072, 0.008, 0, 0.1118, -0.052);
  B(b, 'GasketSillRear', 'Rubber', 0.100, 0.002, 0.008, 0, 0.043, -0.052);
  B(b, 'GasketSillFront', 'Rubber', 0.100, 0.002, 0.008, 0, 0.043, -0.152);

  // ---- Lenses (fill the opening)
  B(b, 'LensRear', 'GlassRear', 0.100, 0.064, 0.003, 0, 0.076, -0.052);
  B(b, 'LensFront', 'Glass', 0.100, 0.064, 0.003, 0, 0.076, -0.152);

  // ---- Markers
  X(b, 'EyeRear', 0, 0.076, -0.052);
  X(b, 'EyeFront', 0, 0.076, -0.152);
  X(b, 'Reticle', 0, 0.076, -0.152);
  return root;
}


// a hollow tube around the sight axis (y = A), built from n staves, so the 1x tube sight can be looked through
function ring(T, p, name, m, A, r, t, len, z, n = 12) {
  const w = 2 * r * Math.tan(PI / n) * 1.04;
  for (let i = 0; i < n; i++) {
    const a = (i + 0.5) * 2 * PI / n;
    T.B(p, name + (i + 1), m, w, t, len, Math.sin(a) * (r - t / 2), A + Math.cos(a) * (r - t / 2), z, 0, 0, -a);
  }
}

/* ---------------- MINI REFLEX (Claude Design, 2026-12-05 v2: CoD Operator Reflex / DeltaPoint) ----------------
   TWO parts, as Phantom Forces seats small sights: rail MOUNT block + small SIGHT body on top, open hood at the front.
   Window |x| < 0.018, 0.054 < y < 0.080 (sight axis y 0.066), clear along the whole length. Brief: brief-optics-v2.md. */
function OpticMini(THREE) {
  const { B, C, G, X } = tools(THREE);
  const AX = PI / 2;
  const root = G(null, 'OpticMini');
  root.userData.window = { x: 0.018, y0: 0.054, y1: 0.080 };
  const b = G(root, 'Body');

  // ---- 1. Mount (y 0..0.030, z 0..-0.11)
  B(b, 'MountBase', 'SteelDark', 0.064, 0.030, 0.11, 0, 0.015, -0.055);
  B(b, 'MountJawL', 'SteelDark', 0.010, 0.011, 0.10, -0.033, -0.003, -0.055);
  B(b, 'MountJawR', 'SteelDark', 0.010, 0.011, 0.10, 0.033, -0.003, -0.055);
  for (const [n, sx] of [['L', -1], ['R', 1]]) {
    B(b, 'MountBevel' + n, 'Steel', 0.005, 0.005, 0.106, sx * 0.032, 0.030, -0.055, 0, 0, PI / 4);
    B(b, 'MountSideSeam' + n, 'Polymer', 0.0008, 0.002, 0.09, sx * 0.0324, 0.008, -0.055);
  }
  B(b, 'MountBevelFront', 'Steel', 0.058, 0.005, 0.005, 0, 0.030, -0.110, PI / 4);
  B(b, 'MountBevelRear', 'Steel', 0.058, 0.004, 0.004, 0, 0.030, 0.0, PI / 4);
  B(b, 'MountSeam', 'Rubber', 0.050, 0.002, 0.084, 0, 0.031, -0.056);
  C(b, 'MountScrewL', 'Steel', 0.0035, 0.0012, -0.018, 0.0306, -0.006);
  C(b, 'MountScrewR', 'Steel', 0.0035, 0.0012, 0.018, 0.0306, -0.006);
  C(b, 'MountScrewFront', 'Steel', 0.0035, 0.0012, 0, 0.0306, -0.105);
  // Big clamp knob (right)
  C(b, 'ClampKnob', 'SteelDark', 0.014, 0.014, 0.039, 0.015, -0.06, 0, 0, AX);
  C(b, 'KnobKnurlA', 'Rubber', 0.0145, 0.002, 0.035, 0.015, -0.06, 0, 0, AX);
  C(b, 'KnobKnurlB', 'Rubber', 0.0145, 0.002, 0.042, 0.015, -0.06, 0, 0, AX);
  C(b, 'KnobFace', 'Steel', 0.011, 0.002, 0.0465, 0.015, -0.06, 0, 0, AX);
  C(b, 'KnobNut', 'Brass', 0.0035, 0.002, 0.0485, 0.015, -0.06, 0, 0, AX);
  // Slotted bolt head (left)
  C(b, 'BoltHead', 'Steel', 0.006, 0.004, -0.034, 0.015, -0.06, 0, 0, AX);
  B(b, 'BoltSlot', 'Polymer', 0.0008, 0.0085, 0.0016, -0.0362, 0.015, -0.06);

  // ---- 2. Sight body (y 0.032..0.047, z -0.012..-0.10)
  B(b, 'SightBase', 'Polymer', 0.054, 0.015, 0.088, 0, 0.0395, -0.056);
  for (const [n, sx] of [['L', -1], ['R', 1]]) {
    B(b, 'SightBevel' + n, 'SteelDark', 0.004, 0.004, 0.084, sx * 0.027, 0.047, -0.056, 0, 0, PI / 4);
    B(b, 'SightSeam' + n, 'SteelDark', 0.0008, 0.0016, 0.07, sx * 0.0274, 0.036, -0.056);
  }
  B(b, 'SightBevelRear', 'SteelDark', 0.048, 0.004, 0.004, 0, 0.047, -0.012, PI / 4);
  B(b, 'SightBevelFront', 'SteelDark', 0.048, 0.004, 0.004, 0, 0.047, -0.100, PI / 4);
  // Emitter (rear, below y 0.054) + rear posts
  B(b, 'EmitterBlock', 'SteelDark', 0.018, 0.006, 0.014, 0, 0.050, -0.022);
  B(b, 'EmitterFace', 'Rubber', 0.008, 0.0035, 0.0008, 0, 0.050, -0.0294);
  for (const [n, sx] of [['L', -1], ['R', 1]]) B(b, 'RearPost' + n, 'Polymer', 0.004, 0.012, 0.008, sx * 0.022, 0.053, -0.020);
  // Windage (right), elevation (top), battery cap (left)
  C(b, 'WindageScrew', 'Steel', 0.003, 0.0015, 0.0275, 0.0395, -0.040, 0, 0, AX);
  B(b, 'WindageSlot', 'Polymer', 0.0006, 0.0045, 0.001, 0.02835, 0.0395, -0.040);
  C(b, 'ElevationScrew', 'Steel', 0.003, 0.0012, 0.012, 0.0476, -0.062);
  B(b, 'ElevationSlot', 'Polymer', 0.0045, 0.0005, 0.001, 0.012, 0.0482, -0.062);
  C(b, 'BatteryCap', 'SteelDark', 0.006, 0.002, -0.028, 0.0395, -0.050, 0, 0, AX);
  B(b, 'BatterySlot', 'Brass', 0.0006, 0.008, 0.0012, -0.0292, 0.0395, -0.050);
  // Open hood at the front (z -0.082..-0.098)
  const HZ = -0.090, HL = 0.016;
  for (const [n, sx] of [['L', -1], ['R', 1]]) {
    B(b, 'HoodWall' + n, 'Polymer', 0.004, 0.0375, HL, sx * 0.023, 0.06575, HZ);
    C(b, 'HoodCorner' + n, 'Polymer', 0.004, HL, sx * 0.021, 0.0845, HZ, AX);
    B(b, 'HoodFoot' + n, 'SteelDark', 0.006, 0.004, HL + 0.002, sx * 0.024, 0.049, HZ);
  }
  B(b, 'HoodRoof', 'Polymer', 0.042, 0.004, HL, 0, 0.0865, HZ);
  B(b, 'HoodRoofBevel', 'SteelDark', 0.034, 0.0008, 0.004, 0, 0.0889, HZ - 0.005);
  C(b, 'LightSensor', 'Rubber', 0.0035, 0.0012, 0, 0.0890, HZ + 0.003);
  B(b, 'LensFront', 'Glass', 0.044, 0.034, 0.003, 0, 0.066, HZ);

  // ---- Markers
  X(b, 'EyeRear', 0, 0.066, -0.012);
  X(b, 'EyeFront', 0, 0.066, -0.090);
  X(b, 'Reticle', 0, 0.066, -0.090);
  return root;
}

/* ---------------- TUBE RED DOT (Claude Design, 2026-12-05 v2: CoD Aim-Op Reflex / CompM4) ----------------
   Tube red dot on a riser, TWO parts. Hollow tube of staves (axis y 0.101, outer R 0.033, clear bore R-0.004).
   Window |x| < 0.018, 0.083 < y < 0.119 (box corners at r 0.0255, inside the 0.029 bore). Brief: brief-optics-v2.md. */
function OpticTube(THREE) {
  const { B, C, G, X } = tools(THREE);
  const AX = PI / 2, AY = 0.101, R = 0.033;
  const root = G(null, 'OpticTube');
  root.userData.window = { x: 0.018, y0: 0.083, y1: 0.119 };
  const b = G(root, 'Body');
  const ring = (name, mat, rc, thick, len, z, n, a0 = 0) => {
    const w = 2 * (rc + thick / 2) * Math.tan(PI / n) + 0.0006;
    for (let i = 0; i < n; i++) {
      const a = a0 + i * 2 * PI / n;
      B(b, name + (i + 1), mat, w, thick, len, Math.sin(a) * rc, AY + Math.cos(a) * rc, z, 0, 0, -a);
    }
  };

  // ---- 1. Riser (y 0..0.064, z -0.01..-0.11)
  B(b, 'RiserBlock', 'SteelDark', 0.050, 0.064, 0.10, 0, 0.032, -0.06);
  B(b, 'RiserJawL', 'SteelDark', 0.010, 0.011, 0.09, -0.033, -0.003, -0.06);
  B(b, 'RiserJawR', 'SteelDark', 0.010, 0.011, 0.09, 0.033, -0.003, -0.06);
  for (const [n, sx] of [['L', -1], ['R', 1]]) {
    B(b, 'RiserBevel' + n, 'Steel', 0.004, 0.004, 0.096, sx * 0.025, 0.064, -0.06, 0, 0, PI / 4);
    B(b, 'RiserBevelFront' + n, 'Steel', 0.004, 0.06, 0.004, sx * 0.025, 0.032, -0.11, 0, PI / 4);
    B(b, 'CutoutA' + n, 'Rubber', 0.0012, 0.018, 0.026, sx * 0.0252, 0.040, -0.034);
    B(b, 'CutoutB' + n, 'Rubber', 0.0012, 0.018, 0.026, sx * 0.0252, 0.040, -0.086);
    B(b, 'CutoutWeb' + n, 'Steel', 0.0006, 0.022, 0.004, sx * 0.0256, 0.040, -0.06);
    B(b, 'RiserSeam' + n, 'Polymer', 0.0008, 0.002, 0.09, sx * 0.0254, 0.022, -0.06);
  }
  B(b, 'RiserTopBevelFront', 'Steel', 0.046, 0.004, 0.004, 0, 0.064, -0.11, PI / 4);
  // Clamp knob (right) + bolt head (left), y 0.014
  C(b, 'ClampKnob', 'SteelDark', 0.013, 0.014, 0.032, 0.014, -0.06, 0, 0, AX);
  C(b, 'KnobKnurlA', 'Rubber', 0.0135, 0.002, 0.028, 0.014, -0.06, 0, 0, AX);
  C(b, 'KnobKnurlB', 'Rubber', 0.0135, 0.002, 0.035, 0.014, -0.06, 0, 0, AX);
  C(b, 'KnobFace', 'Steel', 0.010, 0.002, 0.0395, 0.014, -0.06, 0, 0, AX);
  C(b, 'KnobNut', 'Brass', 0.0035, 0.002, 0.0415, 0.014, -0.06, 0, 0, AX);
  C(b, 'BoltHead', 'Steel', 0.006, 0.004, -0.027, 0.014, -0.06, 0, 0, AX);
  B(b, 'BoltSlot', 'Polymer', 0.0008, 0.0085, 0.0016, -0.0292, 0.014, -0.06);
  // Ring caps round the tube (staves hug the tube outer surface)
  for (const [n, z] of [['Rear', -0.03], ['Front', -0.09]]) {
    ring('Cap' + n + 'Stave', 'SteelDark', R + 0.003, 0.006, 0.014, z, 12, PI / 12);
    B(b, 'Cap' + n + 'Saddle', 'SteelDark', 0.036, 0.006, 0.014, 0, 0.066, z);
    C(b, 'Cap' + n + 'Screw', 'Steel', 0.003, 0.0012, 0, AY + R + 0.006 + 0.0004, z);
  }

  // ---- 2. Hollow tube (z 0..-0.13), front hood ring, rear eye ring
  ring('TubeStave', 'Polymer', R - 0.002, 0.004, 0.13, -0.065, 16);
  ring('HoodStave', 'Polymer', R + 0.002, 0.004, 0.02, -0.12, 16, PI / 16);
  ring('EyeRingStave', 'SteelDark', R + 0.0015, 0.003, 0.010, -0.007, 16, PI / 16);
  // Elevation turret (top)
  B(b, 'ElevationSaddle', 'Polymer', 0.026, 0.006, 0.026, 0, AY + R + 0.002, -0.06);
  C(b, 'ElevationTurret', 'Polymer', 0.011, 0.016, 0, AY + R + 0.013, -0.06);
  C(b, 'ElevationCap', 'Steel', 0.0105, 0.003, 0, AY + R + 0.0225, -0.06);
  B(b, 'ElevationSlot', 'Polymer', 0.012, 0.0008, 0.0018, 0, AY + R + 0.0241, -0.06);
  // Windage turret (right)
  B(b, 'WindageSaddle', 'Polymer', 0.006, 0.026, 0.026, R + 0.002, AY, -0.06);
  C(b, 'WindageTurret', 'Polymer', 0.011, 0.016, R + 0.013, AY, -0.06, 0, 0, AX);
  C(b, 'WindageCap', 'Steel', 0.0105, 0.003, R + 0.0225, AY, -0.06, 0, 0, AX);
  B(b, 'WindageSlot', 'Polymer', 0.0008, 0.012, 0.0018, R + 0.0241, AY, -0.06);
  // Brightness dial (left)
  B(b, 'DialSaddle', 'Polymer', 0.006, 0.026, 0.026, -R - 0.002, AY, -0.06);
  C(b, 'DialBody', 'Polymer', 0.011, 0.014, -R - 0.012, AY, -0.06, 0, 0, AX);
  C(b, 'DialGrip', 'Rubber', 0.0118, 0.007, -R - 0.013, AY, -0.06, 0, 0, AX);
  C(b, 'DialCap', 'SteelDark', 0.008, 0.002, -R - 0.020, AY, -0.06, 0, 0, AX);
  B(b, 'DialIndex', 'Brass', 0.0008, 0.004, 0.0015, -R - 0.0212, AY + 0.005, -0.06);

  // ---- 3. Lenses
  C(b, 'LensRear', 'GlassRear', R - 0.004, 0.003, 0, AY, -0.004, AX);
  C(b, 'LensFront', 'Glass', R - 0.004, 0.003, 0, AY, -0.122, AX);

  // ---- Markers
  X(b, 'EyeRear', 0, AY, -0.004);
  X(b, 'EyeFront', 0, AY, -0.122);
  X(b, 'Reticle', 0, AY, -0.122);
  return root;
}

/* ---------------- 4x PRISM (Claude Design, 2026-12-05 v2: CoD Scout Combat Optic / ACOG TA31) ----------------
   4x prism scope low on a flat-top base. Optical axis y 0.072. Lens view in ADS.
   Window |x| < 0.010, 0.062 < y < 0.082, required clear only along the ocular and the bell
   (userData.windowSpans); the solid prism housing between them is intentional. Brief: brief-optics-v2.md. */
function OpticPrism(THREE) {
  const { B, C, G, X } = tools(THREE);
  const AX = PI / 2, AY = 0.072;
  const root = G(null, 'OpticPrism');
  root.userData.window = { x: 0.010, y0: 0.062, y1: 0.082 };
  root.userData.windowSpans = [[-0.030, 0.023], [-0.171, -0.120]];
  const b = G(root, 'Body');
  const ring = (name, mat, rOut, thick, len, z, n) => {
    const rc = rOut - thick / 2, w = 2 * rOut * Math.tan(PI / n) + 0.0006;
    for (let i = 0; i < n; i++) {
      const a = PI / n + i * 2 * PI / n;
      B(b, name + (i + 1), mat, w, thick, len, Math.sin(a) * rc, AY + Math.cos(a) * rc, z, 0, 0, -a);
    }
  };

  // ---- 1. Base (y 0..0.012, z -0.005..-0.135)
  B(b, 'BasePlate', 'SteelDark', 0.060, 0.012, 0.13, 0, 0.006, -0.07);
  B(b, 'BaseJawL', 'SteelDark', 0.010, 0.011, 0.12, -0.033, -0.003, -0.07);
  B(b, 'BaseJawR', 'SteelDark', 0.010, 0.011, 0.12, 0.033, -0.003, -0.07);
  for (const [n, z] of [['Rear', -0.035], ['Front', -0.105]]) {
    C(b, 'ThumbNut' + n, 'SteelDark', 0.010, 0.014, -0.037, 0.010, z, 0, 0, AX);
    C(b, 'ThumbNutKnurl' + n, 'Rubber', 0.0105, 0.004, -0.037, 0.010, z, 0, 0, AX);
    C(b, 'ThumbNutFace' + n, 'Steel', 0.007, 0.002, -0.045, 0.010, z, 0, 0, AX);
  }

  // ---- 2. Housing (y 0.012..0.060, z -0.03..-0.12) with 45deg shoulders
  B(b, 'HousingLower', 'Polymer', 0.050, 0.040, 0.09, 0, 0.032, -0.075);
  B(b, 'HousingUpper', 'Polymer', 0.034, 0.008, 0.09, 0, 0.056, -0.075);
  B(b, 'ShoulderL', 'Polymer', 0.0113, 0.0113, 0.09, -0.017, 0.052, -0.075, 0, 0, PI / 4);
  B(b, 'ShoulderR', 'Polymer', 0.0113, 0.0113, 0.09, 0.017, 0.052, -0.075, 0, 0, PI / 4);
  B(b, 'HousingSeam', 'SteelDark', 0.0506, 0.002, 0.086, 0, 0.020, -0.075);
  // Amber fiber channel under a cover with two gaps
  B(b, 'FiberStrip', 'Accent', 0.012, 0.005, 0.06, 0, 0.0625, -0.09);
  [-0.068, -0.090, -0.112].forEach((z, i) => B(b, 'FiberCover' + (i + 1), 'Polymer', 0.016, 0.002, 0.016, 0, 0.066, z));
  // Elevation cap (top) + windage cap (right)
  C(b, 'ElevationCap', 'Polymer', 0.012, 0.012, 0, 0.066, -0.045);
  C(b, 'ElevationKnurl', 'Rubber', 0.0125, 0.004, 0, 0.064, -0.045);
  B(b, 'ElevationSlot', 'SteelDark', 0.014, 0.0008, 0.002, 0, 0.0724, -0.045);
  C(b, 'WindageCap', 'Polymer', 0.012, 0.012, 0.031, 0.036, -0.045, 0, 0, AX);
  C(b, 'WindageKnurl', 'Rubber', 0.0125, 0.004, 0.029, 0.036, -0.045, 0, 0, AX);
  B(b, 'WindageSlot', 'SteelDark', 0.0008, 0.014, 0.002, 0.0374, 0.036, -0.045);

  // ---- 3. Objective bell (z -0.12..-0.165) + rubber rim, front lens
  ring('BellStave', 'Polymer', 0.038, 0.004, 0.045, -0.1425, 10);
  ring('BellRim', 'Rubber', 0.040, 0.006, 0.006, -0.168, 8);
  C(b, 'LensFront', 'Glass', 0.034, 0.003, 0, AY, -0.1625, AX);

  // ---- 4. Ocular (z -0.03..0.011) + rubber eye ring, rear lens
  ring('OcularStave', 'Polymer', 0.026, 0.008, 0.041, -0.0095, 8);
  ring('EyeRing', 'Rubber', 0.029, 0.006, 0.012, 0.017, 8);
  C(b, 'LensRear', 'GlassRear', 0.022, 0.003, 0, AY, 0.0215, AX);

  // ---- Markers
  X(b, 'EyeRear', 0, AY, 0.0215);
  X(b, 'EyeFront', 0, AY, -0.1625);
  X(b, 'Reticle', 0, AY, -0.1625);
  return root;
}

/* ---------------- 6x MARKSMAN SCOPE (Sniper Scope / Leupold Mark 4-type) ----------------
   Long 30 mm-class tube on a one-piece cantilever mount (two rings, clamp knobs right), turret saddle with elevation (top,
   brass zero ring), windage (right) and parallax (left), stepped objective bell, power ring + eyepiece behind the mount.
   Axis y 0.078. Lens view in ADS. */
function OpticScope(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'OpticScope');
  const b = G(root, 'Body');
  const A = 0.078, R = 0.019;

  // mount
  B(b, 'MountBase', 'SteelDark', 0.060, 0.016, 0.17, 0, 0.008, -0.085);
  B(b, 'MountJawL', 'SteelDark', 0.010, 0.011, 0.17, -0.033, -0.0025, -0.085);
  B(b, 'MountJawR', 'SteelDark', 0.010, 0.011, 0.17, 0.033, -0.0025, -0.085);
  B(b, 'MountBevelL', 'SteelDark', 0.006, 0.006, 0.17, -0.030, 0.016, -0.085, 0, 0, PI / 4);
  B(b, 'MountBevelR', 'SteelDark', 0.006, 0.006, 0.17, 0.030, 0.016, -0.085, 0, 0, PI / 4);
  for (const [n, z] of [['Rear', -0.03], ['Front', -0.14]]) {
    B(b, 'RingStand' + n, 'SteelDark', 0.034, A - R - 0.016 + 0.004, 0.022, 0, (0.016 + A - R + 0.004) / 2, z);
    C(b, 'Ring' + n, 'SteelDark', R + 0.006, 0.022, 0, A, z, AX);
    B(b, 'RingCapSeam' + n, 'Rubber', 0.052, 0.002, 0.0225, 0, A, z);
    C(b, 'RingScrewL' + n, 'Steel', 0.0035, 0.004, -(R + 0.007), A + 0.004, z, 0, 0, AX);
    C(b, 'RingScrewR' + n, 'Steel', 0.0035, 0.004, R + 0.007, A + 0.004, z, 0, 0, AX);
    C(b, 'ClampKnob' + n, 'SteelDark', 0.010, 0.012, 0.036, 0.010, z, 0, 0, AX);
    C(b, 'ClampKnobFace' + n, 'Steel', 0.006, 0.002, 0.0425, 0.010, z, 0, 0, AX);
  }

  // tube + saddle + turrets
  C(b, 'Tube', 'Polymer', R, 0.27, 0, A, -0.085, AX);
  B(b, 'Saddle', 'Polymer', 0.044, 0.040, 0.06, 0, A, -0.085);
  C(b, 'SaddleRound', 'Polymer', 0.024, 0.06, 0, A, -0.085, AX);
  C(b, 'TurretElev', 'SteelDark', 0.016, 0.026, 0, A + 0.020 + 0.013, -0.085);
  C(b, 'TurretElevZero', 'Brass', 0.0165, 0.003, 0, A + 0.0215, -0.085);
  for (let i = 0; i < 3; i++) C(b, 'TurretElevKnurl' + (i + 1), 'Rubber', 0.0163, 0.0015, 0, A + 0.028 + i * 0.005, -0.085);
  C(b, 'TurretElevCap', 'Steel', 0.013, 0.002, 0, A + 0.0465, -0.085);
  C(b, 'TurretWind', 'SteelDark', 0.014, 0.022, 0.033, A, -0.085, 0, 0, AX);
  C(b, 'TurretWindKnurl', 'Rubber', 0.0143, 0.0015, 0.036, A, -0.085, 0, 0, AX);
  C(b, 'TurretWindCap', 'Steel', 0.011, 0.002, 0.0445, A, -0.085, 0, 0, AX);
  C(b, 'Parallax', 'SteelDark', 0.016, 0.016, -0.030, A, -0.085, 0, 0, AX);
  C(b, 'ParallaxRing', 'Brass', 0.0163, 0.002, -0.034, A, -0.085, 0, 0, AX);
  C(b, 'ParallaxCap', 'Steel', 0.012, 0.002, -0.039, A, -0.085, 0, 0, AX);
  // objective (stepped bell)
  C(b, 'BellNeck', 'Polymer', 0.024, 0.03, 0, A, -0.228, AX);
  C(b, 'BellMid', 'Polymer', 0.030, 0.03, 0, A, -0.253, AX);
  C(b, 'Bell', 'Polymer', 0.034, 0.055, 0, A, -0.2905, AX);
  C(b, 'BellLip', 'Steel', 0.0345, 0.003, 0, A, -0.3165, AX);
  C(b, 'BellBezel', 'Rubber', 0.030, 0.002, 0, A, -0.3175, AX);
  C(b, 'LensFront', 'Glass', 0.028, 0.002, 0, A, -0.3185, AX);
  // eyepiece
  C(b, 'OcularNeck', 'Polymer', 0.022, 0.03, 0, A, 0.06, AX);
  C(b, 'PowerRing', 'Polymer', 0.027, 0.03, 0, A, 0.086, AX);
  C(b, 'PowerKnurl1', 'Rubber', 0.0273, 0.002, 0, A, 0.080, AX);
  C(b, 'PowerKnurl2', 'Rubber', 0.0273, 0.002, 0, A, 0.088, AX);
  B(b, 'PowerIndex', 'Brass', 0.003, 0.002, 0.008, 0, A + 0.0275, 0.084);
  C(b, 'Eyepiece', 'Polymer', 0.028, 0.03, 0, A, 0.116, AX);
  C(b, 'EyeRing', 'Rubber', 0.0285, 0.01, 0, A, 0.136, AX);
  C(b, 'LensRear', 'GlassRear', 0.021, 0.002, 0, A, 0.1415, AX);

  X(b, 'EyeRear', 0, A, 0.1415);
  X(b, 'EyeFront', 0, A, -0.3185);
  X(b, 'Reticle', 0, A, -0.3185);
  return root;
}

export const KIT = { OpticMini, OpticTube, OpticHolo, OpticPrism, OpticScope };
