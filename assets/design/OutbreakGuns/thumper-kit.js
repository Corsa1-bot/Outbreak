// Outbreak Models — Thumper (armoury). 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (thumper-kit.js)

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

/* ---------------- THUMPER ----------------
   Single-shot break-action 40mm launcher. Origin = pistol-grip centre (raked).
   Bore y=0.2, barrel r 0.08 from breech face z=-0.3 to muzzle z=-0.95. Stock pad to +0.55.
   Barrels pivot at Hinge (0, 0.1, -0.33): rotation.x < 0 breaks it open (muzzle drops).
   Sight line y=0.38 (tops of RearSightLeft/Right on the raised ladder = top of FrontSightBlade). */
function Thumper(THREE) {
  const T = tools(THREE, { Accent: 0xd9a21b, Furniture: 0x7a5636, Sleeve: 0x4a5236 });
  const { B, C, S, G, X } = T;
  const AX = PI / 2, BY = 0.2, BR = 0.08, SL = 0.38, HY = 0.1, HZ = -0.33;
  const root = G(null, 'Thumper');
  const h = G(root, 'Handle');

  // ---- Steel frame
  B(h, 'Frame', 'Steel', 0.13, 0.22, 0.3, 0, 0.18, -0.15);
  B(h, 'FrameBar', 'Steel', 0.11, 0.06, 0.08, 0, 0.1, -0.33);
  C(h, 'HingeKnuckle', 'Steel', 0.035, 0.1, 0, HY, HZ, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    C(h, 'HingePinHead' + n, 'SteelDark', 0.014, 0.006, s * 0.053, HY, HZ, 0, 0, AX);
    B(h, 'FrameTopBevel' + n, 'SteelDark', 0.008, 0.008, 0.3, s * 0.063, 0.288, -0.15);
    B(h, 'FrameSeam' + n, 'SteelDark', 0.004, 0.006, 0.3, s * 0.066, 0.12, -0.15);
    B(h, 'StampPlate' + n, 'SteelDark', 0.004, 0.06, 0.12, s * 0.067, 0.2, -0.13);
    [[0.255, -0.27], [0.255, -0.03], [0.1, -0.03]].forEach(([y, z], i) => C(h, 'FrameScrew' + n + (i + 1), 'SteelDark', 0.008, 0.006, s * 0.066, y, z, 0, 0, AX));
    B(h, 'FrameWorn' + n, 'SteelDark', 0.004, 0.03, 0.04, s * 0.066, 0.27, -0.29);
  }
  for (const [n, sx] of [['L', -1], ['R', 1]]) {
    B(h, 'SidePlate' + n, 'Steel', 0.006, 0.12, 0.18, sx * 0.068, 0.18, -0.12);
    B(h, 'SidePlateSeamF' + n, 'SteelDark', 0.008, 0.12, 0.006, sx * 0.069, 0.18, -0.21);
    B(h, 'SidePlateSeamB' + n, 'SteelDark', 0.008, 0.006, 0.18, sx * 0.069, 0.12, -0.12);
    C(h, 'SidePlateRivetA' + n, 'Brass', 0.006, 0.006, sx * 0.072, 0.22, -0.18, 0, 0, AX);
    C(h, 'SidePlateRivetB' + n, 'Brass', 0.006, 0.006, sx * 0.072, 0.14, -0.06, 0, 0, AX);
    B(h, 'FrameBarBevel' + n, 'SteelDark', 0.006, 0.006, 0.08, sx * 0.056, 0.13, -0.33);
  }
  B(h, 'BreechFace', 'SteelDark', 0.12, 0.2, 0.006, 0, 0.19, -0.3);
  C(h, 'FiringPin', 'Steel', 0.008, 0.004, 0, BY, -0.304, AX);
  C(h, 'ExtractorCut', 'Polymer', 0.012, 0.004, 0, BY + 0.06, -0.304, AX);
  // Top lever latch (low, behind the ladder, clear of the sight line)
  C(h, 'TopLeverPivot', 'SteelDark', 0.018, 0.012, 0, 0.296, -0.03);
  const tl = G(h, 'TopLever', 0, 0.302, -0.03, 0, 0.3);
  B(tl, 'Arm', 'Steel', 0.024, 0.012, 0.1, 0, 0, 0.04);
  B(tl, 'Thumbpiece', 'Steel', 0.045, 0.02, 0.03, 0.008, 0.002, 0.09);
  B(tl, 'Ridge1', 'SteelDark', 0.047, 0.004, 0.005, 0.008, 0.013, 0.083);
  B(tl, 'Ridge2', 'SteelDark', 0.047, 0.004, 0.005, 0.008, 0.013, 0.097);
  B(h, 'TopLeverSpring', 'SteelDark', 0.03, 0.006, 0.04, 0, 0.294, -0.07);
  B(h, 'TopStrap', 'SteelDark', 0.05, 0.008, 0.12, 0, 0.294, 0.05);
  B(h, 'SafetySlide', 'SteelDark', 0.02, 0.01, 0.03, 0, 0.294, 0.04);
  B(h, 'SafetyRidge', 'Steel', 0.022, 0.003, 0.004, 0, 0.3, 0.04);
  // Folding ladder sight (raised)
  B(h, 'LadderBase', 'SteelDark', 0.09, 0.016, 0.08, 0, 0.298, -0.17);
  C(h, 'LadderHinge', 'Steel', 0.007, 0.094, 0, 0.306, -0.2, 0, 0, AX);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'LadderRail' + n, 'Steel', 0.008, 0.075, 0.012, s * 0.035, 0.343, -0.2);
    [0.32, 0.34, 0.36].forEach((y, i) => B(h, 'LadderTick' + n + (i + 1), 'Bone', 0.002, 0.003, 0.008, s * 0.0395, y, -0.2));
    C(h, 'LadderSpring' + n, 'SteelDark', 0.006, 0.03, s * 0.035, 0.31, -0.185, AX);
  }
  B(h, 'LadderSlider', 'SteelDark', 0.08, 0.01, 0.016, 0, 0.35, -0.2);
  B(h, 'LadderTopBar', 'SteelDark', 0.078, 0.01, 0.014, 0, SL - 0.015, -0.2);
  B(h, 'RearSightLeft', 'SteelDark', 0.016, 0.01, 0.012, -0.014, SL - 0.005, -0.2);
  B(h, 'RearSightRight', 'SteelDark', 0.016, 0.01, 0.012, 0.014, SL - 0.005, -0.2);
  C(h, 'LadderLockScrew', 'Brass', 0.005, 0.006, 0.043, 0.35, -0.2, 0, 0, AX);

  // ---- Trigger group
  B(h, 'TriggerPlate', 'SteelDark', 0.06, 0.012, 0.2, 0, 0.065, -0.12);
  B(h, 'GuardBottom', 'SteelDark', 0.024, 0.016, 0.15, 0, -0.02, -0.12);
  B(h, 'GuardFront', 'SteelDark', 0.024, 0.08, 0.016, 0, 0.025, -0.195);
  C(h, 'GuardCorner', 'SteelDark', 0.012, 0.024, 0, -0.016, -0.19, 0, 0, AX);
  B(h, 'GuardTail', 'SteelDark', 0.024, 0.016, 0.04, 0, -0.025, -0.04, -0.3);
  C(h, 'GuardScrew', 'Steel', 0.005, 0.004, 0, -0.029, -0.12);
  B(h, 'Trigger', 'Steel', 0.014, 0.06, 0.016, 0, 0.03, -0.11, 0.25);
  S(h, 'TriggerTip', 'Steel', 0.009, 0, 0.002, -0.117);
  C(h, 'TriggerPin', 'SteelDark', 0.005, 0.134, 0, 0.09, -0.11, 0, 0, AX);

  // ---- Wood pistol grip + short stock + thick pad
  const gg = G(h, 'PistolGrip', 0, 0, 0, RAKE);
  B(gg, 'GripBody', 'Furniture', 0.09, 0.28, 0.12);
  B(gg, 'CheckerL', 'Wood', 0.006, 0.15, 0.08, -0.047, -0.01, 0.005);
  B(gg, 'CheckerR', 'Wood', 0.006, 0.15, 0.08, 0.047, -0.01, 0.005);
  B(gg, 'FrontWear', 'Wood', 0.05, 0.1, 0.006, 0, -0.02, -0.061);
  B(gg, 'GripCap', 'SteelDark', 0.094, 0.018, 0.124, 0, -0.148, 0);
  C(gg, 'GripCapScrew', 'Steel', 0.007, 0.004, 0, -0.158, 0);
  B(h, 'Wrist', 'Furniture', 0.1, 0.12, 0.2, 0, 0.17, 0.1);
  B(h, 'StockBody', 'Furniture', 0.11, 0.24, 0.26, 0, 0.12, 0.36);
  B(h, 'StockToe', 'Furniture', 0.1, 0.07, 0.2, 0, -0.01, 0.38, 0.35);
  B(h, 'CombBevel', 'Wood', 0.06, 0.006, 0.4, 0, 0.243, 0.28);
  B(h, 'ToeBevel', 'Wood', 0.05, 0.006, 0.14, 0, -0.0, 0.45);
  for (const [n, s] of [['L', -1], ['R', 1]]) {
    B(h, 'StockLine' + n, 'Wood', 0.004, 0.006, 0.3, s * 0.056, 0.12, 0.34);
    B(h, 'StockChip' + n, 'Wood', 0.006, 0.03, 0.05, s * 0.055, 0.21, 0.46);
  }
  B(h, 'StockStampPlate', 'Steel', 0.004, 0.05, 0.08, 0.0565, 0.15, 0.36);
  C(h, 'StockPlateScrewA', 'SteelDark', 0.004, 0.004, 0.059, 0.17, 0.33, 0, 0, AX);
  C(h, 'StockPlateScrewB', 'SteelDark', 0.004, 0.004, 0.059, 0.13, 0.39, 0, 0, AX);
  B(h, 'WristWear', 'Wood', 0.05, 0.006, 0.08, 0, 0.231, 0.08);
  C(h, 'StockBolt', 'Steel', 0.008, 0.114, 0, 0.18, 0.06, 0, 0, AX);
  B(h, 'PadSpacer', 'SteelDark', 0.11, 0.24, 0.01, 0, 0.12, 0.495);
  B(h, 'ButtPad', 'Polymer', 0.115, 0.25, 0.06, 0, 0.12, 0.53);
  [0.04, 0.1, 0.16, 0.22].forEach((y, i) => B(h, 'PadRidge' + (i + 1), 'GripPolymer', 0.117, 0.01, 0.062, 0, y, 0.531));
  C(h, 'PadScrewTop', 'SteelDark', 0.007, 0.004, 0, 0.21, 0.561, AX);
  C(h, 'PadScrewBottom', 'SteelDark', 0.007, 0.004, 0, 0.03, 0.561, AX);
  // Rear sling swivel
  C(h, 'RearSwivelStud', 'SteelDark', 0.008, 0.02, 0, -0.03, 0.4);
  const rs = G(h, 'RearSwivel', 0, -0.06, 0.4);
  B(rs, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
  B(rs, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
  B(rs, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);
  B(h, 'SlingStub', 'ClothDark', 0.006, 0.08, 0.035, -0.012, -0.12, 0.42, 0.25);

  // ---- Barrels (pivot = hinge pin)
  const bg = G(root, 'Barrels', 0, HY, HZ);
  const r = (x, y, z) => [x, y - HY, z - HZ];
  const BL = 0.65, BZ = -0.3 - BL / 2;
  C(bg, 'Barrel', 'SteelDark', BR, BL, ...r(0, BY, BZ), AX);
  C(bg, 'BreechRing', 'Steel', BR + 0.004, 0.03, ...r(0, BY, -0.317), AX);
  C(bg, 'MuzzleRing', 'Steel', BR + 0.004, 0.03, ...r(0, BY, -0.935), AX);
  C(bg, 'MidBand', 'Steel', BR + 0.003, 0.02, ...r(0, BY, -0.75), AX);
  C(bg, 'MuzzleFace', 'SteelDark', BR, 0.004, ...r(0, BY, -0.951), AX);
  C(bg, 'Bore', 'Polymer', 0.068, 0.006, ...r(0, BY, -0.952), AX);
  C(bg, 'BoreDeep', 'Hair', 0.05, 0.004, ...r(0, BY, -0.94), AX);
  for (let i = 0; i < 6; i++) { const a = i * PI / 3;
    B(bg, 'Rifling' + (i + 1), 'Steel', 0.012, 0.006, 0.03, ...r(Math.sin(a) * 0.066, BY + Math.cos(a) * 0.066, -0.94), 0, 0, -a); }
  [-0.45, -0.55, -0.65, -0.85].forEach((z, i) => C(bg, 'CoolingGroove' + (i + 1), 'Polymer', BR + 0.001, 0.008, ...r(0, BY, z), AX));
  B(bg, 'TopFlat', 'Steel', 0.03, 0.004, 0.36, ...r(0, BY + BR + 0.0005, -0.5));
  B(bg, 'BarrelWornA', 'Steel', 0.03, 0.004, 0.04, ...r(0.02, BY + BR - 0.001, -0.93), 0, 0, -0.2);
  B(bg, 'BarrelWornB', 'Steel', 0.004, 0.03, 0.04, ...r(-BR + 0.001, BY - 0.02, -0.93));
  B(bg, 'StampPlate', 'Steel', 0.004, 0.04, 0.12, ...r(BR + 0.001, BY, -0.45));
  // Front sight: base + blade (top = sight line)
  B(bg, 'FrontSightBase', 'Steel', 0.03, 0.06, 0.04, ...r(0, BY + BR + 0.025, -0.9));
  B(bg, 'FrontSightEarL', 'Steel', 0.006, 0.05, 0.03, ...r(-0.02, BY + BR + 0.075, -0.9));
  B(bg, 'FrontSightEarR', 'Steel', 0.006, 0.05, 0.03, ...r(0.02, BY + BR + 0.075, -0.9));
  B(bg, 'FrontSightBlade', 'SteelDark', 0.016, SL - (BY + BR + 0.055), 0.012, ...r(0, (SL + BY + BR + 0.055) / 2, -0.9));
  C(bg, 'FrontSightPin', 'Brass', 0.004, 0.044, ...r(0, BY + BR + 0.03, -0.9), 0, 0, AX);
  // Lump / hook to the hinge, extractor
  B(bg, 'Lump', 'SteelDark', 0.07, 0.05, 0.1, ...r(0, 0.125, -0.38));
  C(bg, 'HingeHook', 'SteelDark', 0.028, 0.07, 0, 0, 0, 0, 0, AX);
  B(bg, 'Extractor', 'Steel', 0.03, 0.016, 0.012, ...r(0, BY + 0.06, -0.307));
  // Fore-end (wood) + iron + front swivel
  B(bg, 'ForeEnd', 'Furniture', 0.12, 0.07, 0.32, ...r(0, 0.1, -0.56));
  C(bg, 'ForeEndBelly', 'Furniture', 0.05, 0.3, ...r(0, 0.08, -0.56), AX);
  B(bg, 'ForeEndBevelL', 'Wood', 0.006, 0.012, 0.3, ...r(-0.061, 0.115, -0.56));
  B(bg, 'ForeEndBevelR', 'Wood', 0.006, 0.012, 0.3, ...r(0.061, 0.115, -0.56));
  [-0.48, -0.56, -0.64].forEach((z, i) => B(bg, 'ForeEndGroove' + (i + 1), 'Wood', 0.08, 0.006, 0.012, ...r(0, 0.03, z)));
  B(bg, 'CheckerL', 'Wood', 0.004, 0.035, 0.16, ...r(-0.061, 0.085, -0.56));
  B(bg, 'CheckerR', 'Wood', 0.004, 0.035, 0.16, ...r(0.061, 0.085, -0.56));
  B(bg, 'ForeEndWear', 'Wood', 0.006, 0.03, 0.06, ...r(0.061, 0.08, -0.7));
  B(bg, 'ForeEndIron', 'Steel', 0.1, 0.05, 0.03, ...r(0, 0.1, -0.39));
  C(bg, 'ForeEndScrewA', 'SteelDark', 0.007, 0.004, ...r(0, 0.028, -0.45));
  C(bg, 'ForeEndScrewB', 'SteelDark', 0.007, 0.004, ...r(0, 0.028, -0.67));
  B(bg, 'ForeEndCap', 'SteelDark', 0.11, 0.05, 0.012, ...r(0, 0.1, -0.726));
  C(bg, 'FrontSwivelStud', 'SteelDark', 0.008, 0.02, ...r(0, 0.03, -0.71));
  const fs = G(bg, 'FrontSwivel', ...r(0, 0.0, -0.71));
  B(fs, 'Front', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, -0.016);
  B(fs, 'Back', 'SteelDark', 0.006, 0.035, 0.006, 0, 0, 0.016);
  B(fs, 'Bottom', 'SteelDark', 0.006, 0.006, 0.038, 0, -0.016, 0);

  // ---- Shells: 40mm grenade in the chamber (base flush with the breech face)
  const sh = G(root, 'Shells');
  const g1 = G(sh, 'Shell1', 0, BY, 0);
  C(g1, 'Rim', 'Brass', 0.074, 0.008, 0, 0, -0.304, AX);
  C(g1, 'Brass', 'Brass', 0.068, 0.08, 0, 0, -0.348, AX);
  C(g1, 'Primer', 'Steel', 0.01, 0.002, 0, 0, -0.2995, AX);
  C(g1, 'CrimpRing', 'SteelDark', 0.069, 0.006, 0, 0, -0.388, AX);
  C(g1, 'Body', 'Sleeve', 0.066, 0.09, 0, 0, -0.436, AX);
  C(g1, 'Band', 'Accent', 0.067, 0.014, 0, 0, -0.41, AX);
  S(g1, 'Nose', 'Sleeve', 0.066, 0, 0, -0.481);
  C(g1, 'Fuze', 'SteelDark', 0.02, 0.02, 0, 0, -0.55, AX);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Hinge', 0, HY, HZ);
  X(root, 'Muzzle', 0, BY, -0.952);
  X(root, 'LeftGrip', 0, 0.05, -0.56);
  X(root, 'EjectionPort', 0, BY + BR + 0.01, -0.31);
  return root;
}

export const KIT = { Thumper };
