// Outbreak Models — Warden (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (warden-kit.js)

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

/* ---------------- WARDEN ----------------
   Heavy .357 double-action revolver, 6-shot. Origin = pistol-grip centre (raked, same grip as the Pistol).
   Bore y=0.15. Cylinder z -0.07..-0.23 (r 0.06), barrel to -0.65, hammer spur to ~+0.08.
   Sight line y=0.255 (top of rear notch posts = top of front post).
   Cylinder group pivots on the crane axis (along Z): rotation.z > 0 swings it out to the LEFT.
   Loader sits behind the cylinder's swung-out (90deg) position. */
function Warden(THREE) {
  const T = tools(THREE, { Accent: 0xb88e40, Furniture: 0x7a5636 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.15, SL = 0.255, CR = 0.06, CH = 0.036;
  const CPX = -0.02, CPY = 0.085, CPZ = -0.15; // crane pivot
  const root = G(null, 'Warden');
  const h = G(root, 'Handle');

  // ---- Frame
  B(h, 'TopStrap', 'Steel', 0.07, 0.025, 0.2, 0, 0.222, -0.15);
  B(h, 'TopStrapBevelL', 'SteelDark', 0.006, 0.006, 0.2, -0.035, 0.232, -0.15);
  B(h, 'TopStrapBevelR', 'SteelDark', 0.006, 0.006, 0.2, 0.035, 0.232, -0.15);
  B(h, 'FrameBottom', 'Steel', 0.075, 0.045, 0.24, 0, 0.065, -0.14);
  B(h, 'RecoilShield', 'Steel', 0.1, 0.17, 0.03, 0, 0.15, -0.055);
  B(h, 'FrameFront', 'Steel', 0.08, 0.17, 0.03, 0, 0.15, -0.245);
  B(h, 'FrameRear', 'Steel', 0.075, 0.13, 0.08, 0, 0.15, -0.005);
  B(h, 'HammerSlot', 'Polymer', 0.03, 0.06, 0.07, 0, 0.19, 0.0);
  B(h, 'FiringPinBushing', 'SteelDark', 0.02, 0.02, 0.004, 0, BY, -0.0715);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'FrameSeam' + n, 'SteelDark', 0.004, 0.006, 0.24, s * 0.038, 0.088, -0.14);
    B(h, 'ShieldEdge' + n, 'SteelDark', 0.006, 0.17, 0.006, s * 0.05, 0.15, -0.04);
  }
  // Right side plate + screws
  B(h, 'SidePlate', 'Steel', 0.004, 0.1, 0.1, 0.039, 0.12, 0.0);
  B(h, 'SidePlateSeamTop', 'SteelDark', 0.006, 0.004, 0.1, 0.04, 0.17, 0.0);
  B(h, 'SidePlateSeamFront', 'SteelDark', 0.006, 0.1, 0.004, 0.04, 0.12, -0.05);
  [[0.15, -0.02], [0.09, 0.03], [0.09, -0.03]].forEach(([y, z], i) => C(h, 'SidePlateScrew' + (i + 1), 'SteelDark', 0.008, 0.006, 0.042, y, z, 0, 0, AX));
  C(h, 'HammerPinR', 'SteelDark', 0.007, 0.006, 0.04, 0.16, 0.02, 0, 0, AX);
  C(h, 'TriggerPinL', 'SteelDark', 0.006, 0.006, -0.04, 0.075, -0.09, 0, 0, AX);
  C(h, 'TriggerPinR', 'SteelDark', 0.006, 0.006, 0.04, 0.075, -0.09, 0, 0, AX);
  // Cylinder release latch (left)
  B(h, 'ReleaseLatch', 'Steel', 0.01, 0.025, 0.04, -0.043, 0.13, -0.01);
  [-0.02, -0.01, 0.0].forEach((z, i) => B(h, 'LatchRidge' + (i + 1), 'SteelDark', 0.012, 0.027, 0.003, -0.044, 0.13, z));
  C(h, 'LatchScrew', 'SteelDark', 0.006, 0.006, -0.04, 0.165, -0.01, 0, 0, AX);
  // Rear adjustable sight on the top strap
  B(h, 'RearSightBase', 'SteelDark', 0.04, 0.012, 0.05, 0, 0.24, -0.065);
  B(h, 'RearSightLeaf', 'SteelDark', 0.05, 0.01, 0.02, 0, 0.243, -0.06);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.012, 0.018, -0.014, SL - 0.006, -0.06);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.012, 0.018, 0.014, SL - 0.006, -0.06);
  C(h, 'WindageScrew', 'Steel', 0.004, 0.006, 0.027, 0.246, -0.06, 0, 0, AX);
  C(h, 'ElevationScrew', 'Steel', 0.004, 0.004, 0, 0.249, -0.08);

  // ---- Barrel, vent rib, full under-lug
  C(h, 'BarrelShank', 'Steel', 0.036, 0.03, 0, BY, -0.275, AX);
  C(h, 'Barrel', 'Steel', 0.032, 0.36, 0, BY, -0.47, AX);
  C(h, 'Crown', 'SteelDark', 0.033, 0.008, 0, BY, -0.646, AX);
  C(h, 'Bore', 'Polymer', 0.012, 0.004, 0, BY, -0.6505, AX);
  B(h, 'RibBase', 'Steel', 0.03, 0.012, 0.38, 0, 0.186, -0.455);
  B(h, 'RibTop', 'Steel', 0.034, 0.01, 0.38, 0, 0.205, -0.455);
  for (let i = 0; i < 6; i++) B(h, 'RibVent' + (i + 1), 'Polymer', 0.026, 0.009, 0.03, 0, 0.1955, -0.3 - i * 0.06);
  B(h, 'RibBevelL', 'SteelDark', 0.004, 0.004, 0.38, -0.017, 0.21, -0.455);
  B(h, 'RibBevelR', 'SteelDark', 0.004, 0.004, 0.38, 0.017, 0.21, -0.455);
  B(h, 'FrontSightRamp', 'Steel', 0.016, 0.03, 0.04, 0, 0.222, -0.615, -0.4);
  B(h, 'FrontSightPost', 'SteelDark', 0.016, 0.045, 0.014, 0, SL - 0.0225, -0.632);
  B(h, 'FrontSightInsert', 'ShellRed', 0.017, 0.012, 0.004, 0, 0.24, -0.624);
  C(h, 'FrontSightPin', 'Steel', 0.004, 0.02, 0, 0.215, -0.625, 0, 0, AX);
  B(h, 'UnderLug', 'Steel', 0.06, 0.07, 0.37, 0, 0.1, -0.455);
  B(h, 'UnderLugBevelL', 'SteelDark', 0.004, 0.006, 0.36, -0.03, 0.068, -0.455);
  B(h, 'UnderLugBevelR', 'SteelDark', 0.004, 0.006, 0.36, 0.03, 0.068, -0.455);
  B(h, 'EjectorRecess', 'Polymer', 0.026, 0.026, 0.004, 0, 0.115, -0.2715);
  B(h, 'LugFlat', 'SteelDark', 0.004, 0.04, 0.2, 0.031, 0.1, -0.45);
  B(h, 'MuzzleWearTop', 'SteelDark', 0.02, 0.004, 0.03, 0, 0.212, -0.635);
  B(h, 'MuzzleWearL', 'SteelDark', 0.004, 0.03, 0.03, -0.031, 0.08, -0.625);
  B(h, 'MuzzleWearR', 'SteelDark', 0.004, 0.03, 0.03, 0.031, 0.08, -0.625);
  B(h, 'RollMarkPlate', 'SteelDark', 0.004, 0.012, 0.12, -0.031, BY, -0.45);

  // ---- Hammer (exposed, checkered spur)
  const hm = G(h, 'Hammer', 0, 0.16, 0.02, 0.25);
  B(hm, 'Body', 'SteelDark', 0.024, 0.08, 0.04, 0, 0.03, 0);
  B(hm, 'Nose', 'SteelDark', 0.012, 0.02, 0.02, 0, 0.04, -0.028);
  B(hm, 'Spur', 'SteelDark', 0.03, 0.022, 0.07, 0, 0.07, 0.035);
  [0.012, 0.027, 0.042, 0.057].forEach((z, i) => B(hm, 'SpurRidge' + (i + 1), 'Steel', 0.032, 0.004, 0.006, 0, 0.083, z));

  // ---- Trigger group
  B(h, 'GuardBottom', 'SteelDark', 0.022, 0.014, 0.13, 0, -0.025, -0.1);
  B(h, 'GuardFront', 'SteelDark', 0.022, 0.08, 0.014, 0, 0.012, -0.165);
  C(h, 'GuardCorner', 'SteelDark', 0.011, 0.022, 0, -0.022, -0.16, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.022, 0.014, 0.035, 0, -0.03, -0.03, -0.35);
  B(h, 'Trigger', 'Accent', 0.014, 0.065, 0.016, 0, 0.012, -0.095, 0.2);
  S(h, 'TriggerTip', 'Accent', 0.009, 0, -0.018, -0.102);

  // ---- Grip: steel frame, walnut panels, checkering, medallions
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripFrame', 'Steel', 0.05, 0.26, 0.1, 0, 0.01, 0);
  B(gg, 'BackStrap', 'Steel', 0.04, 0.27, 0.012, 0, 0.005, 0.056);
  B(gg, 'FrontStrap', 'Steel', 0.036, 0.22, 0.01, 0, 0.0, -0.055);
  B(gg, 'ButtPlate', 'Steel', 0.08, 0.014, 0.12, 0, -0.135, 0);
  C(gg, 'LanyardPin', 'SteelDark', 0.006, 0.084, 0, -0.128, 0.04, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(gg, 'Panel' + n, 'Furniture', 0.018, 0.25, 0.115, s * 0.033, -0.005, 0);
    B(gg, 'PanelTop' + n, 'Furniture', 0.016, 0.03, 0.09, s * 0.032, 0.125, -0.01, -0.3);
    B(gg, 'Checker' + n, 'Wood', 0.004, 0.13, 0.075, s * 0.043, -0.03, 0.005);
    B(gg, 'CheckerBorder' + n, 'Furniture', 0.003, 0.004, 0.08, s * 0.0445, 0.037, 0.005);
    C(gg, 'Medallion' + n, 'Accent', 0.012, 0.004, s * 0.043, 0.06, 0.0, 0, 0, AX);
    C(gg, 'GripScrew' + n, 'SteelDark', 0.006, 0.004, s * 0.043, -0.09, 0.0, 0, 0, AX);
    B(gg, 'PanelWear' + n, 'Wood', 0.004, 0.04, 0.02, s * 0.043, -0.11, 0.045);
  }

  // ---- Cylinder group (origin = crane pivot)
  const cy = G(root, 'Cylinder', CPX, CPY, CPZ);
  const r = (x, y, z) => [x - CPX, y - CPY, z - CPZ];
  const CZ = -0.15, CL = 0.16;
  C(cy, 'CylinderBody', 'Steel', CR, CL, ...r(0, BY, CZ), AX);
  C(cy, 'RearBevel', 'SteelDark', CR - 0.004, 0.006, ...r(0, BY, CZ + CL / 2 + 0.001), AX);
  C(cy, 'FrontBevel', 'SteelDark', CR - 0.004, 0.006, ...r(0, BY, CZ - CL / 2 - 0.001), AX);
  for (let i = 0; i < 6; i++) {
    const a = i * PI / 3, ca = a + PI / 6;
    const cx = Math.sin(a) * CH, cyy = BY + Math.cos(a) * CH;
    C(cy, 'ChamberMouth' + (i + 1), 'Polymer', 0.014, 0.004, ...r(cx, cyy, CZ - CL / 2 - 0.004), AX);
    C(cy, 'CaseHead' + (i + 1), 'Brass', 0.017, 0.006, ...r(cx, cyy, CZ + CL / 2 + 0.002), AX);
    C(cy, 'Primer' + (i + 1), 'Steel', 0.006, 0.002, ...r(cx, cyy, CZ + CL / 2 + 0.0055), AX);
    B(cy, 'Flute' + (i + 1), 'SteelDark', 0.018, 0.008, 0.09, ...r(Math.sin(ca) * (CR - 0.002), BY + Math.cos(ca) * (CR - 0.002), CZ - 0.01), 0, 0, -ca);
    B(cy, 'StopNotch' + (i + 1), 'Polymer', 0.008, 0.004, 0.01, ...r(Math.sin(a) * CR, BY + Math.cos(a) * CR, CZ + 0.05), 0, 0, -a);
  }
  B(cy, 'HolsterWearA', 'SteelDark', 0.02, 0.004, 0.012, ...r(0.03, BY + 0.052, CZ - 0.075), 0, 0, -0.5);
  B(cy, 'HolsterWearB', 'SteelDark', 0.004, 0.02, 0.012, ...r(0.059, BY, CZ - 0.075));
  // Ejector star + ratchet at the rear, rod + head forward into the lug
  C(cy, 'EjectorStar', 'SteelDark', 0.022, 0.006, ...r(0, BY, CZ + CL / 2 + 0.003), AX);
  C(cy, 'Ratchet', 'Steel', 0.01, 0.006, ...r(0, BY, CZ + CL / 2 + 0.006), AX);
  C(cy, 'CylinderAxle', 'SteelDark', 0.012, 0.02, ...r(0, BY, CZ - CL / 2 - 0.01), AX);
  C(cy, 'EjectorRod', 'Steel', 0.007, 0.11, ...r(0, 0.115, -0.285), AX);
  C(cy, 'EjectorRodHead', 'Steel', 0.012, 0.02, ...r(0, 0.115, -0.34), AX);
  C(cy, 'EjectorRodKnurl', 'SteelDark', 0.0125, 0.004, ...r(0, 0.115, -0.34), AX);
  // Crane: arm in front of the cylinder down to the pivot tube
  B(cy, 'CraneArm', 'Steel', 0.022, 0.07, 0.016, ...r(-0.01, 0.115, -0.236), 0, 0, 0.3);
  C(cy, 'CraneHub', 'Steel', 0.02, 0.016, ...r(0, 0.115, -0.236), AX);
  C(cy, 'CraneTube', 'SteelDark', 0.01, 0.16, 0, 0, 0, AX);
  C(cy, 'CraneScrew', 'SteelDark', 0.005, 0.004, ...r(-0.02, 0.09, -0.08), 0, 0, AX);

  // ---- Loader: speed loader behind the swung-out cylinder (rotation.z = +90deg)
  const ox = CPX - (BY - CPY), oy = CPY + (0 - CPX); // cylinder centre after +90deg about crane
  const ld = G(root, 'Loader', ox, oy, -0.02);
  C(ld, 'LoaderBody', 'Polymer', 0.055, 0.035, 0, 0, 0, AX);
  for (let i = 0; i < 12; i++) { const a = i * PI / 6;
    B(ld, 'Knurl' + (i + 1), 'GripPolymer', 0.01, 0.004, 0.035, Math.sin(a) * 0.055, Math.cos(a) * 0.055, 0, 0, 0, -a); }
  C(ld, 'KnobStem', 'SteelDark', 0.012, 0.02, 0, 0, 0.027, AX);
  C(ld, 'Knob', 'Polymer', 0.022, 0.02, 0, 0, 0.045, AX);
  C(ld, 'KnobRidge', 'GripPolymer', 0.023, 0.004, 0, 0, 0.045, AX);
  C(ld, 'FacePlate', 'SteelDark', 0.05, 0.004, 0, 0, -0.0195, AX);
  for (let i = 0; i < 6; i++) {
    const a = i * PI / 3, x = Math.sin(a) * CH, y = Math.cos(a) * CH;
    C(ld, 'RoundCase' + (i + 1), 'Brass', 0.015, 0.03, x, y, -0.035, AX);
    S(ld, 'RoundTip' + (i + 1), 'SteelDark', 0.0135, x, y, -0.051);
  }

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -0.651);
  X(root, 'Crane', CPX, CPY, CPZ);
  return root;
}

export const KIT = { Warden };
