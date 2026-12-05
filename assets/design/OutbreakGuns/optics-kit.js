// Outbreak Models — gunsmith optics. 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// ORIGIN of every optic = centre of the TOP of the gun's rail at the REAR end of the optic's base. Rail 0.056 wide, top y 0.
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

/* ---------------- HOLO (EXPS3-type holographic sight) ----------------
   Square hooded window on a low electronics body, transverse battery at the front, QD rail base with a lever.
   Sight axis y 0.090. Window x -0.050..0.050, y 0.053..0.128 is empty except the two lenses (thin walls: the window is
   most of the hood's face, as on the real sight, so it reads big in ADS). */
function OpticHolo(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'OpticHolo');
  root.userData.window = { x: 0.050, y0: 0.053, y1: 0.128 };
  const b = G(root, 'Body');
  const Y = 0.090;

  // 1. base: plate + fixed jaw (left) + clamp bar (right), jaws beside the rail only
  B(b, 'BasePlate', 'SteelDark', 0.076, 0.016, 0.21, 0, 0.008, -0.105);
  B(b, 'BaseJawL', 'SteelDark', 0.012, 0.046, 0.21, -0.036, -0.007, -0.105);
  B(b, 'BaseJawR', 'SteelDark', 0.012, 0.046, 0.15, 0.036, -0.007, -0.105);
  B(b, 'BaseJawSeamR', 'Rubber', 0.013, 0.002, 0.152, 0.036, 0.0165, -0.105);
  B(b, 'BaseBevelL', 'SteelDark', 0.007, 0.007, 0.21, -0.042, -0.03, -0.105, 0, 0, PI / 4);
  B(b, 'BaseBevelR', 'SteelDark', 0.007, 0.007, 0.15, 0.042, -0.03, -0.105, 0, 0, PI / 4);
  C(b, 'CrossBoltHeadL', 'Steel', 0.011, 0.006, -0.045, -0.004, -0.06, 0, 0, AX);
  B(b, 'CrossBoltSlotL', 'Rubber', 0.002, 0.016, 0.003, -0.0481, -0.004, -0.06);

  // 2. QD lever (right): pivot boss + brass nut, lever lying forward along the clamp bar
  C(b, 'QDPivot', 'Steel', 0.014, 0.012, 0.048, -0.004, -0.06, 0, 0, AX);
  C(b, 'QDNut', 'Brass', 0.008, 0.004, 0.056, -0.004, -0.06, 0, 0, AX);
  B(b, 'QDNutSlot', 'Rubber', 0.0012, 0.012, 0.0025, 0.0581, -0.004, -0.06);
  B(b, 'QDLever', 'SteelDark', 0.010, 0.022, 0.085, 0.053, -0.004, -0.1075);
  B(b, 'QDLeverPad', 'SteelDark', 0.012, 0.026, 0.02, 0.053, -0.004, -0.145);
  B(b, 'QDLeverGroove1', 'Rubber', 0.002, 0.022, 0.002, 0.0592, -0.004, -0.140);
  B(b, 'QDLeverGroove2', 'Rubber', 0.002, 0.022, 0.002, 0.0592, -0.004, -0.150);
  B(b, 'QDLock', 'Steel', 0.004, 0.01, 0.012, 0.0595, -0.004, -0.082);

  // 3. low body, longer than the hood (steps out front and rear), raised side plates, seam to the base
  B(b, 'BodyLow', 'Polymer', 0.125, 0.036, 0.19, 0, 0.034, -0.105);
  B(b, 'BodyBevelL', 'Polymer', 0.007, 0.007, 0.19, -0.0625, 0.052, -0.105, 0, 0, PI / 4);
  B(b, 'BodyBevelR', 'Polymer', 0.007, 0.007, 0.19, 0.0625, 0.052, -0.105, 0, 0, PI / 4);
  B(b, 'BodySeam', 'Rubber', 0.127, 0.002, 0.192, 0, 0.017, -0.105);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(b, 'BodyPlate' + n, 'SteelDark', 0.006, 0.022, 0.09, s * 0.0655, 0.032, -0.12);
    B(b, 'BodyPlateNotch' + n, 'Rubber', 0.0062, 0.008, 0.012, s * 0.0656, 0.039, -0.159);
    B(b, 'BodyPlateTrim' + n, 'Steel', 0.0064, 0.002, 0.07, s * 0.0657, 0.0215, -0.115);
  }

  // 4. buttons (left side, rear half)
  B(b, 'ButtonPad', 'Rubber', 0.002, 0.024, 0.06, -0.0632, 0.034, -0.042);
  B(b, 'ButtonUp', 'GripPolymer', 0.004, 0.016, 0.018, -0.0645, 0.034, -0.026);
  B(b, 'ButtonDown', 'GripPolymer', 0.004, 0.016, 0.018, -0.0645, 0.034, -0.048);
  B(b, 'ButtonUpArrow', 'Steel', 0.001, 0.003, 0.008, -0.067, 0.034, -0.026, PI / 2);
  B(b, 'ButtonDownArrow', 'Steel', 0.001, 0.008, 0.003, -0.067, 0.034, -0.048);
  C(b, 'ButtonNV', 'Rubber', 0.005, 0.003, -0.0645, 0.034, -0.065, 0, 0, AX);

  // 5. transverse battery across the front, cap on the right
  C(b, 'BatteryTube', 'Polymer', 0.017, 0.125, 0, 0.034, -0.198, 0, 0, AX);
  C(b, 'BatteryCap', 'SteelDark', 0.019, 0.016, 0.0705, 0.034, -0.198, 0, 0, AX);
  for (let i = 0; i < 3; i++) C(b, 'BatteryKnurl' + (i + 1), 'Rubber', 0.0195, 0.0015, 0.066 + i * 0.004, 0.034, -0.198, 0, 0, AX);
  B(b, 'BatteryCoinSlot', 'Brass', 0.0015, 0.026, 0.004, 0.0788, 0.034, -0.198);
  C(b, 'BatteryEndL', 'Steel', 0.015, 0.004, -0.0645, 0.034, -0.198, 0, 0, AX);

  // 6. inner window housing: really hollow (floor = body deck + sill, two walls, roof)
  B(b, 'HousingFloor', 'Rubber', 0.100, 0.001, 0.11, 0, 0.0525, -0.11);
  B(b, 'HousingWallL', 'Polymer', 0.006, 0.092, 0.11, -0.053, 0.098, -0.11);
  B(b, 'HousingWallR', 'Polymer', 0.006, 0.092, 0.11, 0.053, 0.098, -0.11);
  B(b, 'HousingRoof', 'Polymer', 0.112, 0.016, 0.11, 0, 0.136, -0.11);

  // 7. lenses set into the housing + gasket frames in the wall thickness
  B(b, 'LensRear', 'GlassRear', 0.102, 0.077, 0.004, 0, Y, -0.064);
  B(b, 'LensFront', 'Glass', 0.102, 0.077, 0.004, 0, Y, -0.156);
  for (const [n, z] of [['Rear', -0.064], ['Front', -0.156]]) {
    B(b, 'Gasket' + n + 'L', 'Rubber', 0.004, 0.08, 0.006, -0.052, Y, z);
    B(b, 'Gasket' + n + 'R', 'Rubber', 0.004, 0.08, 0.006, 0.052, Y, z);
    B(b, 'Gasket' + n + 'T', 'Rubber', 0.104, 0.004, 0.006, 0, 0.130, z);
    B(b, 'Gasket' + n + 'B', 'Rubber', 0.104, 0.002, 0.006, 0, 0.051, z);
  }

  // 8. hood shroud: a separate roll bar over the housing with a dark gap, chamfered top corners ("ears")
  const T = 0.0075, OUT = 0.066, TOP = 0.158, CH = 0.012;
  B(b, 'HoodTop', 'SteelDark', 2 * (OUT - CH), T, 0.12, 0, TOP - T / 2, -0.11);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(b, 'HoodSide' + n, 'SteelDark', T, TOP - CH - 0.052, 0.12, s * (OUT - T / 2), (0.052 + TOP - CH) / 2, -0.11);
    const mx = OUT - CH / 2, my = TOP - CH / 2, k = Math.SQRT1_2 * T / 2;
    B(b, 'HoodEar' + n, 'SteelDark', T, CH * Math.SQRT2 + 0.004, 0.12, s * (mx - k), my - k, -0.11, 0, 0, s * PI / 4);
    for (const z of [-0.075, -0.145]) B(b, 'HoodSpacer' + n, 'Rubber', 0.0027, 0.014, 0.012, s * 0.05735, 0.075, z);
    C(b, 'HoodScrewHole' + n, 'Rubber', 0.009, 0.002, s * 0.0665, 0.075, -0.11, 0, 0, AX);
    C(b, 'HoodScrew' + n, 'Steel', 0.0055, 0.002, s * 0.0672, 0.075, -0.11, 0, 0, AX);
    B(b, 'HoodScrewSlot' + n, 'Rubber', 0.001, 0.009, 0.0015, s * 0.0683, 0.075, -0.11);
    B(b, 'HoodSlot' + n, 'Rubber', 0.002, 0.012, 0.06, s * 0.0665, 0.113, -0.11);
  }
  for (const z of [-0.075, -0.145]) B(b, 'HoodSpacerTop', 'Rubber', 0.02, 0.0065, 0.012, 0, 0.14725, z);
  B(b, 'HoodLipRear', 'Steel', 2 * (OUT - CH), 0.003, 0.003, 0, TOP - 0.0013, -0.0505);
  B(b, 'HoodLipFront', 'Steel', 2 * (OUT - CH), 0.003, 0.003, 0, TOP - 0.0013, -0.1695);
  B(b, 'HoodStripe', 'Brass', 2 * (OUT - CH) - 0.004, 0.001, 0.012, 0, TOP + 0.0005, -0.066);

  // 9. windage / elevation adjusters (right side, behind the battery cap, above the lever)
  for (const [n, z] of [['Windage', -0.025], ['Elevation', -0.052]]) {
    C(b, 'Adjust' + n + 'Well', 'Rubber', 0.010, 0.002, 0.0633, 0.034, z, 0, 0, AX);
    C(b, 'Adjust' + n, 'Steel', 0.007, 0.003, 0.064, 0.034, z, 0, 0, AX);
    B(b, 'Adjust' + n + 'Slot', 'Rubber', 0.001, 0.011, 0.0015, 0.0656, 0.034, z);
    B(b, 'Adjust' + n + 'Tick', 'Steel', 0.002, 0.003, 0.006, 0.0636, 0.0475, z);
  }

  // 10. deck screws (below the window floor)
  for (const [x, z] of [[-0.035, -0.028], [0.035, -0.028], [-0.035, -0.182], [0.035, -0.182]]) {
    C(b, 'BaseScrewWell', 'Rubber', 0.007, 0.001, x, 0.0525, z);
    C(b, 'BaseScrew', 'Steel', 0.0045, 0.001, x, 0.0525, z);
  }

  X(b, 'EyeRear', 0, Y, -0.064);
  X(b, 'EyeFront', 0, Y, -0.156);
  X(b, 'Reticle', 0, Y, -0.156);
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

/* ---------------- MINI REFLEX (Operator Reflex Sight / DeltaPoint-type) ----------------
   TWO parts, as Phantom Forces seats small sights: a rail MOUNT block with a big clamp knob on the right, and the SIGHT
   body on top (low base, chamfered open hood at the front, emitter at the rear). Window centre y 0.066. */
function OpticMini(THREE) {
  const T = tools(THREE);
  const { B, C, G, X } = T;
  const root = G(null, 'OpticMini');
  root.userData.window = { x: 0.018, y0: 0.054, y1: 0.080 };
  const b = G(root, 'Body');
  const Y = 0.066;

  // part 1: the mount
  B(b, 'MountBase', 'SteelDark', 0.064, 0.03, 0.11, 0, 0.015, -0.055);
  B(b, 'MountJawL', 'SteelDark', 0.010, 0.03, 0.11, -0.033, -0.012, -0.055);
  B(b, 'MountJawR', 'SteelDark', 0.010, 0.03, 0.08, 0.033, -0.012, -0.06);
  B(b, 'MountBevelL', 'SteelDark', 0.006, 0.006, 0.11, -0.032, 0.03, -0.055, 0, 0, PI / 4);
  B(b, 'MountBevelR', 'SteelDark', 0.006, 0.006, 0.11, 0.032, 0.03, -0.055, 0, 0, PI / 4);
  B(b, 'MountBevelFront', 'SteelDark', 0.064, 0.006, 0.006, 0, 0.03, -0.11, PI / 4);
  B(b, 'MountCutL', 'Rubber', 0.001, 0.010, 0.07, -0.0325, 0.016, -0.055);
  C(b, 'MountBoltL', 'Steel', 0.008, 0.004, -0.040, -0.004, -0.06, 0, 0, AX);
  B(b, 'MountBoltSlotL', 'Rubber', 0.001, 0.011, 0.0018, -0.0425, -0.004, -0.06);
  C(b, 'MountKnob', 'SteelDark', 0.024, 0.014, 0.045, 0.0, -0.06, 0, 0, AX);
  C(b, 'MountKnobKnurl1', 'Rubber', 0.0245, 0.0015, 0.0405, 0.0, -0.06, 0, 0, AX);
  C(b, 'MountKnobKnurl2', 'Rubber', 0.0245, 0.0015, 0.0495, 0.0, -0.06, 0, 0, AX);
  C(b, 'MountKnobFace', 'Steel', 0.015, 0.002, 0.0525, 0.0, -0.06, 0, 0, AX);
  C(b, 'MountKnobNut', 'Brass', 0.005, 0.002, 0.0545, 0.0, -0.06, 0, 0, AX);
  B(b, 'MountSeam', 'Rubber', 0.060, 0.002, 0.092, 0, 0.031, -0.056);

  // part 2: the sight body on the mount
  B(b, 'SightBase', 'Polymer', 0.054, 0.015, 0.088, 0, 0.0395, -0.056);
  B(b, 'SightBevelL', 'Polymer', 0.005, 0.005, 0.088, -0.027, 0.047, -0.056, 0, 0, PI / 4);
  B(b, 'SightBevelR', 'Polymer', 0.005, 0.005, 0.088, 0.027, 0.047, -0.056, 0, 0, PI / 4);
  B(b, 'SightBevelRear', 'Polymer', 0.054, 0.005, 0.005, 0, 0.047, -0.012, PI / 4);
  const t = 0.007, OUT = 0.029, TOP = 0.090, CH = 0.009, HZ = -0.086, HL = 0.028;
  B(b, 'HoodTop', 'Polymer', 2 * (OUT - CH), t, HL, 0, TOP - t / 2, HZ);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(b, 'HoodSide' + n, 'Polymer', t, TOP - CH - 0.047, HL, s * (OUT - t / 2), (0.047 + TOP - CH) / 2, HZ);
    const mx = OUT - CH / 2, my = TOP - CH / 2, k = Math.SQRT1_2 * t / 2;
    B(b, 'HoodEar' + n, 'Polymer', t, CH * Math.SQRT2 + 0.003, HL, s * (mx - k), my - k, HZ, 0, 0, s * PI / 4);
    B(b, 'HoodSideInset' + n, 'Rubber', 0.001, 0.016, 0.016, s * (OUT + 0.0005), 0.062, HZ);
    B(b, 'RearPost' + n, 'Polymer', 0.008, 0.007, 0.008, s * 0.019, 0.0505, -0.017);
  }
  B(b, 'HoodLipFront', 'Steel', 2 * (OUT - CH), 0.0025, 0.0025, 0, TOP - 0.001, HZ - HL / 2 + 0.001);
  B(b, 'LensFront', 'Glass', 0.044, 0.034, 0.003, 0, Y, -0.090);
  B(b, 'LensGasketB', 'Rubber', 0.044, 0.002, 0.004, 0, 0.048, -0.090);
  B(b, 'Emitter', 'Polymer', 0.026, 0.005, 0.016, 0, 0.0495, -0.03);
  B(b, 'EmitterWindow', 'Rubber', 0.012, 0.004, 0.001, 0, 0.0495, -0.0385);
  B(b, 'ButtonL', 'GripPolymer', 0.003, 0.009, 0.016, -0.0285, 0.0395, -0.045);
  C(b, 'WindageScrew', 'Steel', 0.004, 0.002, 0.0275, 0.0395, -0.032, 0, 0, AX);
  C(b, 'ElevationScrew', 'Steel', 0.004, 0.002, 0.012, 0.0475, -0.026);
  C(b, 'SightScrewL', 'Steel', 0.003, 0.002, -0.0275, 0.0395, -0.075, 0, 0, AX);
  C(b, 'SightScrewR', 'Steel', 0.003, 0.002, 0.0275, 0.0395, -0.075, 0, 0, AX);

  X(b, 'EyeRear', 0, Y, -0.012);
  X(b, 'EyeFront', 0, Y, -0.090);
  X(b, 'Reticle', 0, Y, -0.090);
  return root;
}

/* ---------------- TUBE RED DOT (Aim-Op Reflex / CompM4-type) on a riser ----------------
   TWO parts: a tall rail RISER with a clamp knob and ring caps, and the hollow TUBE (turrets top + right, brightness dial
   left, front hood, rear ring). Axis y 0.101. */
function OpticTube(THREE) {
  const T = tools(THREE);
  const { B, C, G, X } = T;
  const root = G(null, 'OpticTube');
  root.userData.window = { x: 0.018, y0: 0.083, y1: 0.119 };
  const b = G(root, 'Body');
  const A = 0.101, R = 0.033;

  // part 1: riser
  B(b, 'RiserBase', 'SteelDark', 0.064, 0.018, 0.10, 0, 0.009, -0.06);
  B(b, 'RiserJawL', 'SteelDark', 0.010, 0.03, 0.10, -0.033, -0.012, -0.06);
  B(b, 'RiserJawR', 'SteelDark', 0.010, 0.03, 0.07, 0.033, -0.012, -0.06);
  B(b, 'RiserBody', 'SteelDark', 0.048, 0.044, 0.07, 0, 0.040, -0.06);
  B(b, 'RiserCutL', 'Rubber', 0.001, 0.022, 0.044, -0.0245, 0.041, -0.06);
  B(b, 'RiserCutR', 'Rubber', 0.001, 0.022, 0.044, 0.0245, 0.041, -0.06);
  B(b, 'RiserBevelL', 'SteelDark', 0.006, 0.006, 0.10, -0.032, 0.018, -0.06, 0, 0, PI / 4);
  B(b, 'RiserBevelR', 'SteelDark', 0.006, 0.006, 0.10, 0.032, 0.018, -0.06, 0, 0, PI / 4);
  C(b, 'RiserKnob', 'SteelDark', 0.020, 0.016, 0.046, 0.002, -0.06, 0, 0, AX);
  C(b, 'RiserKnobKnurl', 'Rubber', 0.0205, 0.0015, 0.043, 0.002, -0.06, 0, 0, AX);
  C(b, 'RiserKnobFace', 'Steel', 0.012, 0.002, 0.055, 0.002, -0.06, 0, 0, AX);
  C(b, 'RiserKnobNut', 'Brass', 0.004, 0.002, 0.057, 0.002, -0.06, 0, 0, AX);
  B(b, 'Cradle', 'SteelDark', 0.050, 0.010, 0.07, 0, 0.065, -0.06);
  for (const [n, z] of [['Rear', -0.035], ['Front', -0.085]]) {
    ring(T, b, 'RingCap' + n, 'SteelDark', A, R + 0.006, 0.006, 0.014, z, 12);
    B(b, 'RingScrewL' + n, 'Steel', 0.005, 0.004, 0.008, -0.013, A + R + 0.006, z);
    B(b, 'RingScrewR' + n, 'Steel', 0.005, 0.004, 0.008, 0.013, A + R + 0.006, z);
  }

  // part 2: the tube (hollow) + turrets
  ring(T, b, 'Tube', 'Polymer', A, R, 0.004, 0.13, -0.067, 12);
  ring(T, b, 'FrontHood', 'SteelDark', A, R + 0.004, 0.006, 0.026, -0.135, 12);
  ring(T, b, 'FrontLip', 'Rubber', A, R - 0.002, 0.003, 0.004, -0.146, 12);
  ring(T, b, 'RearRing', 'SteelDark', A, R + 0.003, 0.006, 0.012, 0.004, 12);
  B(b, 'TurretSaddle', 'Polymer', 0.032, 0.010, 0.042, 0, A + R + 0.001, -0.062);
  C(b, 'TurretTop', 'SteelDark', 0.012, 0.014, 0, A + R + 0.013, -0.062);
  C(b, 'TurretTopKnurl', 'Rubber', 0.0123, 0.0015, 0, A + R + 0.010, -0.062);
  C(b, 'TurretTopCap', 'Steel', 0.009, 0.002, 0, A + R + 0.0205, -0.062);
  B(b, 'TurretTopSlot', 'Brass', 0.012, 0.0008, 0.0016, 0, A + R + 0.0217, -0.062);
  B(b, 'TurretSideSaddle', 'Polymer', 0.010, 0.032, 0.042, R + 0.001, A, -0.062);
  C(b, 'TurretRight', 'SteelDark', 0.012, 0.014, R + 0.013, A, -0.062, 0, 0, AX);
  C(b, 'TurretRightKnurl', 'Rubber', 0.0123, 0.0015, R + 0.010, A, -0.062, 0, 0, AX);
  C(b, 'TurretRightCap', 'Steel', 0.009, 0.002, R + 0.0205, A, -0.062, 0, 0, AX);
  B(b, 'DialSaddle', 'Polymer', 0.010, 0.030, 0.036, -(R + 0.001), A, -0.03);
  C(b, 'BrightnessDial', 'SteelDark', 0.014, 0.016, -(R + 0.014), A, -0.03, 0, 0, AX);
  C(b, 'BrightnessKnurl', 'Rubber', 0.0143, 0.0015, -(R + 0.011), A, -0.03, 0, 0, AX);
  B(b, 'BrightnessIndex', 'Brass', 0.0015, 0.008, 0.002, -(R + 0.0225), A + 0.006, -0.03);
  C(b, 'LensRear', 'GlassRear', R - 0.004, 0.003, 0, A, -0.004, AX);
  C(b, 'LensFront', 'Glass', R - 0.004, 0.003, 0, A, -0.122, AX);

  X(b, 'EyeRear', 0, A, -0.004);
  X(b, 'EyeFront', 0, A, -0.122);
  X(b, 'Reticle', 0, A, -0.122);
  return root;
}

/* ---------------- 4x PRISM (Scout Combat Optic / ACOG TA31-type) ----------------
   Forged housing with chamfered shoulders, objective bell, short ocular with a rubber eye ring, amber fiber channel on
   top, elevation + windage caps, flat-top base with two thumb nuts on the left. Axis y 0.072. Lens view in ADS. */
function OpticPrism(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'OpticPrism');
  const b = G(root, 'Body');
  const A = 0.072;

  // base
  B(b, 'BasePlate', 'SteelDark', 0.060, 0.016, 0.13, 0, 0.008, -0.07);
  B(b, 'BaseJawL', 'SteelDark', 0.010, 0.03, 0.13, -0.033, -0.012, -0.07);
  B(b, 'BaseJawR', 'SteelDark', 0.010, 0.03, 0.13, 0.033, -0.012, -0.07);
  B(b, 'BaseBevelL', 'SteelDark', 0.006, 0.006, 0.13, -0.030, 0.016, -0.07, 0, 0, PI / 4);
  B(b, 'BaseBevelR', 'SteelDark', 0.006, 0.006, 0.13, 0.030, 0.016, -0.07, 0, 0, PI / 4);
  for (const [n, z] of [['Rear', -0.035], ['Front', -0.105]]) {
    C(b, 'ThumbNut' + n, 'SteelDark', 0.013, 0.012, -0.044, -0.004, z, 0, 0, AX);
    C(b, 'ThumbNutKnurl' + n, 'Rubber', 0.0133, 0.0015, -0.046, -0.004, z, 0, 0, AX);
    C(b, 'ThumbNutCap' + n, 'Brass', 0.005, 0.002, -0.051, -0.004, z, 0, 0, AX);
    C(b, 'CrossBolt' + n, 'Steel', 0.007, 0.004, 0.040, -0.004, z, 0, 0, AX);
  }

  // housing
  B(b, 'Neck', 'SteelDark', 0.046, 0.030, 0.10, 0, 0.031, -0.07);
  B(b, 'HousingLow', 'SteelDark', 0.058, 0.040, 0.08, 0, 0.064, -0.07);
  B(b, 'HousingTop', 'SteelDark', 0.036, 0.016, 0.08, 0, 0.092, -0.07);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(b, 'Shoulder' + n, 'SteelDark', 0.008, 0.020, 0.08, s * 0.0228, 0.0866, -0.07, 0, 0, s * PI / 4);
    B(b, 'HousingSeam' + n, 'Rubber', 0.001, 0.003, 0.08, s * 0.0295, 0.050, -0.07);
  }
  C(b, 'BellNeck', 'SteelDark', 0.031, 0.012, 0, A, -0.114, AX);
  C(b, 'Bell', 'SteelDark', 0.038, 0.044, 0, A, -0.140, AX);
  C(b, 'BellLip', 'Steel', 0.0385, 0.003, 0, A, -0.1605, AX);
  C(b, 'BellBezel', 'Rubber', 0.033, 0.002, 0, A, -0.1615, AX);
  C(b, 'LensFront', 'Glass', 0.031, 0.002, 0, A, -0.1625, AX);
  C(b, 'Ocular', 'SteelDark', 0.024, 0.036, 0, A, -0.012, AX);
  C(b, 'OcularStep', 'SteelDark', 0.027, 0.006, 0, A, -0.028, AX);
  C(b, 'EyeRing', 'Rubber', 0.026, 0.014, 0, A, 0.013, AX);
  C(b, 'EyeRingLip', 'Polymer', 0.0265, 0.003, 0, A, 0.0195, AX);
  C(b, 'LensRear', 'GlassRear', 0.019, 0.002, 0, A, 0.0215, AX);
  // fiber channel + caps
  B(b, 'FiberGuardL', 'SteelDark', 0.004, 0.006, 0.05, -0.008, 0.103, -0.088);
  B(b, 'FiberGuardR', 'SteelDark', 0.004, 0.006, 0.05, 0.008, 0.103, -0.088);
  B(b, 'Fiber', 'Accent', 0.010, 0.003, 0.048, 0, 0.1015, -0.088);
  C(b, 'CapTop', 'SteelDark', 0.011, 0.012, 0, 0.106, -0.045);
  C(b, 'CapTopKnurl', 'Rubber', 0.0113, 0.0015, 0, 0.104, -0.045);
  C(b, 'CapTopFace', 'Steel', 0.008, 0.002, 0, 0.1125, -0.045);
  C(b, 'CapRight', 'SteelDark', 0.011, 0.012, 0.035, A, -0.06, 0, 0, AX);
  C(b, 'CapRightKnurl', 'Rubber', 0.0113, 0.0015, 0.033, A, -0.06, 0, 0, AX);
  C(b, 'CapRightFace', 'Steel', 0.008, 0.002, 0.0415, A, -0.06, 0, 0, AX);
  B(b, 'SideScrewL1', 'Steel', 0.002, 0.006, 0.006, -0.0295, 0.072, -0.045);
  B(b, 'SideScrewL2', 'Steel', 0.002, 0.006, 0.006, -0.0295, 0.072, -0.095);

  X(b, 'EyeRear', 0, A, 0.0215);
  X(b, 'EyeFront', 0, A, -0.1625);
  X(b, 'Reticle', 0, A, -0.1625);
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
  B(b, 'MountJawL', 'SteelDark', 0.010, 0.03, 0.17, -0.033, -0.012, -0.085);
  B(b, 'MountJawR', 'SteelDark', 0.010, 0.03, 0.17, 0.033, -0.012, -0.085);
  B(b, 'MountBevelL', 'SteelDark', 0.006, 0.006, 0.17, -0.030, 0.016, -0.085, 0, 0, PI / 4);
  B(b, 'MountBevelR', 'SteelDark', 0.006, 0.006, 0.17, 0.030, 0.016, -0.085, 0, 0, PI / 4);
  for (const [n, z] of [['Rear', -0.03], ['Front', -0.14]]) {
    B(b, 'RingStand' + n, 'SteelDark', 0.034, A - R - 0.016 + 0.004, 0.022, 0, (0.016 + A - R + 0.004) / 2, z);
    C(b, 'Ring' + n, 'SteelDark', R + 0.006, 0.022, 0, A, z, AX);
    B(b, 'RingCapSeam' + n, 'Rubber', 0.052, 0.002, 0.0225, 0, A, z);
    C(b, 'RingScrewL' + n, 'Steel', 0.0035, 0.004, -(R + 0.007), A + 0.004, z, 0, 0, AX);
    C(b, 'RingScrewR' + n, 'Steel', 0.0035, 0.004, R + 0.007, A + 0.004, z, 0, 0, AX);
    C(b, 'ClampKnob' + n, 'SteelDark', 0.013, 0.012, 0.044, -0.004, z, 0, 0, AX);
    C(b, 'ClampKnobFace' + n, 'Steel', 0.008, 0.002, 0.051, -0.004, z, 0, 0, AX);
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
