// Outbreak Models — Coachgun wall-buy. 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (coachgun-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  GripPolymer: [0x3e4042, 0.8, 0], Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0],
  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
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
const RAKE = -0.26;

/* ---------------- COACHGUN ----------------
   Sawn-off side-by-side coach gun. Origin = pistol-grip centre (raked).
   Bore y=0.16, barrels x=±0.043, breech face z=-0.38, muzzles ~z=-1.40, stock stub to z=+0.34.
   Barrels group pivots at the hinge pin: rotation.x < 0 breaks it open. */
function Coachgun(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x7a5636 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2;                   // cylinder along Z: rx = AX; along X: rz = AX
  const root = G(null, 'Coachgun');
  const h = G(root, 'Handle');

  // Receiver / action body (Steel, lighter than barrels)
  B(h, 'ReceiverBody', 'Steel', 0.15, 0.12, 0.28, 0, 0.14, -0.24);
  C(h, 'ReceiverBelly', 'Steel', 0.075, 0.24, 0, 0.085, -0.25, AX);
  B(h, 'ActionBar', 'Steel', 0.13, 0.07, 0.14, 0, 0.075, -0.45);
  C(h, 'Knuckle', 'Steel', 0.042, 0.13, 0, 0.075, -0.52, 0, 0, AX);
  for (const s of [-1, 1]) C(h, 'HingePin' + (s < 0 ? 'L' : 'R'), 'SteelDark', 0.014, 0.006, s * 0.067, 0.09, -0.505, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    C(h, 'Fence' + n, 'Steel', 0.02, 0.02, s * 0.043, 0.14, -0.37, AX); // review: 0.096 then 0.06 domes read as eyepieces in ADS; a thin lip
    C(h, 'FiringPin' + n, 'SteelDark', 0.007, 0.004, s * 0.043, 0.16, -0.379, AX);
    B(h, 'BarSeam' + n, 'SteelDark', 0.004, 0.008, 0.14, s * 0.066, 0.108, -0.45);
    B(h, 'TopBevel' + n, 'SteelDark', 0.008, 0.008, 0.26, s * 0.073, 0.198, -0.235);
    B(h, 'SidePlate' + n, 'Steel', 0.006, 0.1, 0.2, s * 0.078, 0.13, -0.22);
    B(h, 'PlateSeamFront' + n, 'SteelDark', 0.008, 0.1, 0.006, s * 0.079, 0.13, -0.32);
    B(h, 'PlateSeamBottom' + n, 'SteelDark', 0.008, 0.006, 0.2, s * 0.079, 0.08, -0.22);
    C(h, 'PlateScrewA' + n, 'SteelDark', 0.008, 0.006, s * 0.082, 0.155, -0.29, 0, 0, AX);
    C(h, 'PlateScrewB' + n, 'SteelDark', 0.008, 0.006, s * 0.082, 0.1, -0.14, 0, 0, AX);
    C(h, 'HammerScrew' + n, 'Accent', 0.01, 0.006, s * 0.082, 0.17, -0.2, 0, 0, AX);
    // Exposed hammer: tilted back, chunky spur with checkering ridges
    const hm = G(h, 'Hammer' + n, s * 0.052, 0.17, -0.2, 0.35);
    B(hm, 'Body', 'SteelDark', 0.022, 0.085, 0.034, 0, 0.042, 0);
    B(hm, 'Nose', 'SteelDark', 0.018, 0.02, 0.03, 0, 0.068, -0.026);
    B(hm, 'Spur', 'SteelDark', 0.024, 0.02, 0.06, 0, 0.09, 0.022);
    [0, 0.018, 0.036].forEach((z, i) => B(hm, 'Ridge' + (i + 1), 'Steel', 0.026, 0.005, 0.006, 0, 0.101, z));
  }
  B(h, 'BreechFace', 'SteelDark', 0.13, 0.05, 0.006, 0, 0.105, -0.38);
  // standing breech: hides the barrels' rear ends from the eye (review: two grey discs filled the ADS view)
  B(h, 'StandingBreech', 'Steel', 0.17, 0.08, 0.02, 0, 0.155, -0.37); // top under the barrels' top line: rib + barrels show in ADS
  B(h, 'RibEnd', 'Steel', 0.05, 0.03, 0.05, 0, 0.18, -0.355);
  B(h, 'RearSightLeft', 'SteelDark', 0.014, 0.0315, 0.02, -0.011, 0.21075, -0.36); // taller down to the lowered rib end, same top
  B(h, 'RearSightRight', 'SteelDark', 0.014, 0.0315, 0.02, 0.011, 0.21075, -0.36);
  // Tang, top lever (angled right), safety slide
  B(h, 'Tang', 'Steel', 0.06, 0.012, 0.27, 0, 0.206, -0.195);
  C(h, 'TangScrew', 'SteelDark', 0.007, 0.004, 0, 0.213, -0.075);
  C(h, 'TopLeverPivot', 'SteelDark', 0.02, 0.016, 0, 0.214, -0.3);
  const tl = G(h, 'TopLever', 0, 0.216, -0.3, 0, 0.35);
  B(tl, 'Arm', 'Steel', 0.03, 0.014, 0.12, 0, 0, 0.06);
  B(tl, 'Thumbpiece', 'Steel', 0.05, 0.022, 0.03, 0.006, 0.003, 0.125);
  B(tl, 'ThumbRidge1', 'SteelDark', 0.052, 0.004, 0.005, 0.006, 0.015, 0.118);
  B(tl, 'ThumbRidge2', 'SteelDark', 0.052, 0.004, 0.005, 0.006, 0.015, 0.132);
  B(h, 'SafetySlide', 'SteelDark', 0.022, 0.012, 0.035, 0, 0.216, -0.15);
  B(h, 'SafetyRidge1', 'Steel', 0.024, 0.004, 0.004, 0, 0.223, -0.158);
  B(h, 'SafetyRidge2', 'Steel', 0.024, 0.004, 0.004, 0, 0.223, -0.142);
  // Trigger plate, long guard, two triggers
  B(h, 'TriggerPlate', 'SteelDark', 0.07, 0.012, 0.24, 0, 0.012, -0.22);
  C(h, 'PlateScrewFront', 'Steel', 0.007, 0.004, 0, 0.005, -0.32);
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.016, 0.24, 0, -0.055, -0.21);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.07, 0.016, 0, -0.02, -0.33);
  C(h, 'GuardCorner', 'SteelDark', 0.012, 0.022, 0, -0.052, -0.326, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.016, 0.06, 0, -0.06, -0.07, -0.2);
  C(h, 'GuardScrew', 'Steel', 0.006, 0.004, 0, -0.064, -0.2);
  for (const [n, z] of [['Front', -0.23], ['Rear', -0.15]]) {
    B(h, 'Trigger' + n, 'Accent', 0.012, 0.05, 0.014, 0, -0.013, z, 0.25);
    S(h, 'Trigger' + n + 'Tip', 'Accent', 0.008, 0, -0.037, z - 0.006);
  }
  // Wrist with cloth tape, pistol grip, sawn stock stub
  B(h, 'Wrist', 'Furniture', 0.1, 0.1, 0.2, 0, 0.145, 0);
  [-0.06, -0.03, 0.0].forEach((z, i) => B(h, 'TapeWrap' + (i + 1), 'ClothDark', 0.108, 0.108, 0.026, 0, 0.145, z, 0, 0, (i - 1) * 0.06));
  B(h, 'TapeEnd', 'ClothDark', 0.006, 0.05, 0.022, 0.055, 0.1, 0.012, 0.3);
  B(h, 'TapeFray', 'ClothDark', 0.004, 0.025, 0.008, 0.056, 0.068, 0.02, 0.6);
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.095, 0.28, 0.12);
  B(gg, 'CheckerL', 'Wood', 0.006, 0.15, 0.08, -0.049, -0.01, 0.005);
  B(gg, 'CheckerR', 'Wood', 0.006, 0.15, 0.08, 0.049, -0.01, 0.005);
  B(gg, 'FrontWear', 'Wood', 0.05, 0.12, 0.006, 0, -0.02, -0.061);
  B(gg, 'GripCap', 'SteelDark', 0.1, 0.02, 0.125, 0, -0.148, 0);
  C(gg, 'GripCapScrew', 'Steel', 0.008, 0.004, 0, -0.159, 0);
  B(h, 'StockStub', 'Furniture', 0.1, 0.12, 0.24, 0, 0.135, 0.21, 0.06);
  B(h, 'CombBevel', 'Wood', 0.06, 0.008, 0.2, 0, 0.197, 0.21, 0.06);
  B(h, 'ButtCap', 'Steel', 0.104, 0.124, 0.014, 0, 0.128, 0.333, 0.06);
  C(h, 'ButtScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.165, 0.338, AX + 0.06);
  C(h, 'ButtScrewBottom', 'SteelDark', 0.007, 0.004, 0, 0.09, 0.343, AX + 0.06);
  B(h, 'WornChipA', 'Wood', 0.03, 0.02, 0.04, 0.04, 0.19, 0.31, 0.06, 0, 0.3);
  B(h, 'WornChipB', 'Wood', 0.025, 0.025, 0.03, -0.042, 0.08, 0.3, 0.06);
  B(h, 'WornChipC', 'Wood', 0.006, 0.03, 0.06, 0.051, 0.13, 0.16, 0.06);
  // Sling ring (left) with frayed cord stub
  C(h, 'SlingStud', 'SteelDark', 0.01, 0.016, -0.083, 0.06, -0.18, 0, 0, AX);
  const sr = G(h, 'SlingRing', -0.09, 0.03, -0.18, PI / 4);
  B(sr, 'RingTop', 'SteelDark', 0.006, 0.006, 0.046, 0, 0.02, 0);
  B(sr, 'RingBottom', 'SteelDark', 0.006, 0.006, 0.046, 0, -0.02, 0);
  B(sr, 'RingFront', 'SteelDark', 0.006, 0.046, 0.006, 0, 0, -0.02);
  B(sr, 'RingBack', 'SteelDark', 0.006, 0.046, 0.006, 0, 0, 0.02);
  B(h, 'CordStub', 'ClothDark', 0.014, 0.08, 0.014, -0.09, -0.025, -0.165, 0.35);
  B(h, 'CordFrayA', 'ClothDark', 0.005, 0.03, 0.005, -0.087, -0.075, -0.145, 0.7);
  B(h, 'CordFrayB', 'ClothDark', 0.005, 0.025, 0.005, -0.094, -0.073, -0.155, 0.1, 0, 0.3);

  // Barrels (pivot = hinge pin)
  const HY = 0.09, HZ = -0.505;
  const bg = G(root, 'Barrels', 0, HY, HZ);
  const r = (x, y, z) => [x, y - HY, z - HZ];
  for (const [n, s, end] of [['R', 1, -1.4], ['L', -1, -1.392]]) {
    const len = -0.38 - end, mz = (-0.38 + end) / 2;
    C(bg, 'Barrel' + n, 'SteelDark', 0.042, len, ...r(s * 0.043, 0.16, mz), AX);
    C(bg, 'BreechRing' + n, 'Steel', 0.0435, 0.03, ...r(s * 0.043, 0.16, -0.396), AX);
    C(bg, 'MuzzleLip' + n, 'Steel', 0.045, 0.014, ...r(s * 0.043, 0.16, end + 0.006), AX + s * 0.03, 0, s * 0.02);
    C(bg, 'Bore' + n, 'Polymer', 0.031, 0.004, ...r(s * 0.043, 0.16, end - 0.0005), AX);
    B(bg, 'SawNick' + n, 'Steel', 0.02, 0.008, 0.01, ...r(s * 0.06, 0.196, end + 0.004), 0, 0, s * 0.4);
  }
  B(bg, 'TopRib', 'SteelDark', 0.03, 0.012, 1.01, ...r(0, 0.202, -0.89));
  B(bg, 'TopRibBevel', 'Steel', 0.012, 0.003, 1.0, ...r(0, 0.2095, -0.89));
  B(bg, 'BottomRib', 'SteelDark', 0.02, 0.01, 0.6, ...r(0, 0.118, -1.09));
  C(bg, 'FrontSightBase', 'Steel', 0.008, 0.008, ...r(0, 0.2105, -1.37));
  S(bg, 'FrontSightBead', 'Accent', 0.0125, ...r(0, 0.214, -1.37));
  B(bg, 'Lump', 'SteelDark', 0.06, 0.06, 0.12, ...r(0, 0.1, -0.44));
  C(bg, 'HingeHook', 'SteelDark', 0.022, 0.06, ...r(0, HY, HZ), 0, 0, AX);
  B(bg, 'Ejector', 'Steel', 0.03, 0.026, 0.012, ...r(0, 0.135, -0.387));
  B(bg, 'EjectorStem', 'SteelDark', 0.012, 0.012, 0.06, ...r(0, 0.128, -0.42));
  // Splinter fore-end + iron + latch
  B(bg, 'ForeEnd', 'Furniture', 0.12, 0.05, 0.26, ...r(0, 0.095, -0.67));
  C(bg, 'ForeEndBelly', 'Furniture', 0.05, 0.25, ...r(0, 0.09, -0.675), AX);
  B(bg, 'ForeEndBevelL', 'Wood', 0.006, 0.012, 0.24, ...r(-0.061, 0.1, -0.67));
  B(bg, 'ForeEndBevelR', 'Wood', 0.006, 0.012, 0.24, ...r(0.061, 0.1, -0.67));
  B(bg, 'ForeEndWear', 'Wood', 0.05, 0.006, 0.12, ...r(0, 0.04, -0.66));
  B(bg, 'ForeEndIron', 'Steel', 0.11, 0.06, 0.03, ...r(0, 0.09, -0.54));
  C(bg, 'ForeEndScrewA', 'SteelDark', 0.007, 0.004, ...r(0, 0.039, -0.6));
  C(bg, 'ForeEndScrewB', 'SteelDark', 0.007, 0.004, ...r(0, 0.039, -0.75));
  B(bg, 'ForeEndCap', 'SteelDark', 0.1, 0.04, 0.012, ...r(0, 0.085, -0.806));
  C(bg, 'LatchTip', 'Steel', 0.014, 0.024, ...r(0, 0.075, -0.82), AX);
  B(bg, 'LatchLever', 'Steel', 0.02, 0.008, 0.03, ...r(0, 0.061, -0.82));

  // Shells in chambers (rims flush with breech face)
  const sh = G(root, 'Shells');
  for (const [n, s] of [['Shell1', 1], ['Shell2', -1]]) {
    const g = G(sh, n, s * 0.043, 0.16, 0);
    C(g, 'Body', 'ShellRed', 0.033, 0.2, 0, 0, -0.531, AX);
    C(g, 'Brass', 'Brass', 0.035, 0.045, 0, 0, -0.4085, AX);
    C(g, 'Rim', 'Brass', 0.04, 0.006, 0, 0, -0.3825, AX);
  }

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Hinge', 0, HY, HZ);
  X(root, 'Muzzle', 0, 0.16, -1.4);
  X(root, 'MuzzleR', 0.043, 0.16, -1.4);
  X(root, 'MuzzleL', -0.043, 0.16, -1.392);
  X(root, 'LeftGrip', 0, 0.06, -0.66);
  X(root, 'EjectionPort', 0, 0.215, -0.365);
  return root;
}

export const KIT = { Coachgun };
