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

export const KIT = { OpticHolo };
