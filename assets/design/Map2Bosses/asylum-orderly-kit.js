// Outbreak — Map 2 (Blackwell Asylum) boss 1: THE ORDERLY (round 5). ~12 studs with the hump.
// Hunched attendant kept docile by an ECT rig; pushes a steel gurney as a battering ram.
// Box/Cylinder/Sphere only; 15 R15 groups (local) + one root-space `Gurney` group welded to the root.
import { tools, rig, lit, N, xf } from './asylum-base.js';

function OrderlyBoss(THREE) {
  const T = lit(tools(THREE, { Skin: 0x8d8378, SkinDark: 0x5e5550, Eye: 0xdff6f4, Scrubs: 0xc4c2b2 }), { ECT: [0x2fd8ff, 2.8] }),
    { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0x7fd6e0); T.M('Eye').emissiveIntensity = 0.6;
  const UP = new THREE.Vector3(0, 1, 0), PI2 = Math.PI / 2;
  // cylinder from point a to point b
  const rod = (g, n, m, r, a, b) => {
    const d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    const o = C(g, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
  // flat strap (w across X, t thick) from a to b in the Y-Z plane
  const strap = (g, n, m, w, t, a, b) => {
    const dy = b[1] - a[1], dz = b[2] - a[2];
    return B(g, n, m, w, Math.hypot(dy, dz) + 0.06, t, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, Math.atan2(dz, dy), 0, 0);
  };
  const D = {
    head: [1.9, 1.9, 2.0], ut: [6.4, 3.8, 4.0], lt: [3.4, 1.1, 2.6], ua: [2.2, 3.0, 2.2], la: [2.4, 3.2, 2.4],
    hand: [2.4, 1.6, 2.2], ul: [1.6, 2.2, 1.6], ll: [1.5, 2.4, 1.5], foot: [1.9, 0.7, 2.6], legX: 1.3, armA: 0.14, neck: -0.1, headZ: -1.4,
  };
  const { root, P } = rig(T, 'OrderlyBoss', D);

  // Head — small, bald, heavy brow over deep-set eyes, leather muzzle, ECT headband with temple electrodes
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.5, 1.25, 1.6, 0, 0.2, 0.1);
  B(h, 'Crown', 'Skin', 1.2, 0.3, 1.3, 0, 0.9, 0.15);
  B(h, 'Brow', 'SkinDark', 1.6, 0.34, 0.42, 0, 0.32, -0.66);
  for (const s of [-1, 1]) {
    B(h, N(s) + 'EyeSocket', 'Stitch', 0.32, 0.16, 0.08, s * 0.33, 0.1, -0.68);
    S(h, N(s) + 'Eye', 'Eye', 0.07, s * 0.33, 0.1, -0.71);
    B(h, N(s) + 'Cheek', 'Skin', 0.4, 0.3, 0.4, s * 0.55, -0.08, -0.6);
  }
  B(h, 'Nose', 'SkinDark', 0.24, 0.32, 0.24, 0, -0.02, -0.8);
  B(h, 'Jaw', 'SkinDark', 1.4, 0.6, 1.3, 0, -0.5, -0.2);
  B(h, 'MuzzleFront', 'Leather', 1.2, 0.7, 0.14, 0, -0.5, -0.93);
  B(h, 'MuzzleChin', 'Leather', 1.0, 0.2, 0.75, 0, -0.88, -0.55);
  B(h, 'MuzzleSlot0', 'Stitch', 0.55, 0.07, 0.06, 0, -0.4, -1.02);
  B(h, 'MuzzleSlot1', 'Stitch', 0.55, 0.07, 0.06, 0, -0.58, -1.02);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'MuzzleSide', 'Leather', 0.14, 0.62, 0.85, s * 0.72, -0.48, -0.5);
    B(h, n + 'MuzzleRivet', 'Brass', 0.1, 0.1, 0.06, s * 0.48, -0.25, -1.02);
    B(h, n + 'MuzzleStrap', 'Leather', 0.1, 0.18, 1.3, s * 0.78, -0.32, 0.25);
    B(h, n + 'MuzzleBuckle', 'Brass', 0.08, 0.26, 0.26, s * 0.84, -0.32, -0.05);
    B(h, n + 'Headband', 'Rubber', 0.1, 0.22, 1.7, s * 0.79, 0.62, 0.1);
    C(h, n + 'ElectrodePad', 'SteelDark', 0.28, 0.12, s * 0.86, 0.5, -0.3, 0, 0, PI2);
    C(h, n + 'ElectrodeRim', 'Chrome', 0.2, 0.08, s * 0.94, 0.5, -0.3, 0, 0, PI2);
    C(h, n + 'ElectrodeGlow', 'ECT', 0.11, 0.07, s * 0.99, 0.5, -0.3, 0, 0, PI2);
    rod(h, n + 'CableJack', 'Rubber', 0.11, [s * 0.92, 0.3, -0.22], [s * 0.95, -0.85, -0.25]);
    X(h, 'Electrode' + (s < 0 ? 'L' : 'R'), s * 1.04, 0.5, -0.3);
  }
  B(h, 'MuzzleStrapBack', 'Leather', 1.62, 0.18, 0.1, 0, -0.32, 0.92);
  B(h, 'HeadbandFront', 'Rubber', 1.6, 0.22, 0.1, 0, 0.62, -0.75);
  B(h, 'HeadbandBack', 'Rubber', 1.6, 0.22, 0.1, 0, 0.62, 0.93);
  // pale orderly's cap over the crown (lead 2026-12-13: the head must read above the shoulders) + stitched cheek scar
  B(h, 'CapBand', 'Canvas', 1.64, 0.2, 1.7, 0, 0.78, 0.1);
  B(h, 'Cap', 'Canvas', 1.58, 0.4, 1.62, 0, 1.0, 0.14, 0.1, 0, 0);
  B(h, 'CapFold', 'CanvasDirty', 1.6, 0.08, 0.3, 0, 0.92, -0.62, -0.2, 0, 0);
  B(h, 'Scar', 'Scar', 0.09, 0.5, 0.06, -0.52, -0.08, -0.82, 0, 0, 0.3);
  [-0.15, 0.08].forEach((y, i) => B(h, 'ScarStitch' + i, 'Stitch', 0.26, 0.06, 0.06, -0.52 - 0.3 * y, y - 0.08, -0.84, 0, 0, 0.3));
  // cauliflower ear right, plain ear left
  S(h, 'RightEar', 'Skin', 0.22, 0.8, 0.12, 0.2);
  S(h, 'RightEarLump', 'SkinDark', 0.14, 0.9, 0.22, 0.12);
  B(h, 'LeftEar', 'Skin', 0.14, 0.38, 0.28, -0.8, 0.1, 0.2);
  B(h, 'NeckFold', 'SkinDark', 1.3, 0.28, 0.35, 0, -0.72, 0.75);

  // UpperTorso — mountain hump in a strained, stained attendant's tunic; ECT battery box on the chest
  const u = P.UpperTorso;
  B(u, 'Chest', 'Scrubs', 5.0, 3.0, 3.2, 0, -0.2, -0.1);
  B(u, 'Belly', 'Scrubs', 4.4, 1.0, 3.0, 0, -1.5, -0.2);
  B(u, 'Neck', 'Skin', 1.5, 1.0, 1.4, 0, 1.6, -1.1);
  B(u, 'Collar', 'Scrubs', 2.0, 0.5, 1.8, 0, 1.3, -0.95);
  C(u, 'CollarButton', 'Polymer', 0.09, 0.08, 0.6, 1.3, -1.89, PI2, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Shoulder', 'Scrubs', 1.9, 1.6, 3.2, s * 2.3, 0.9, 0.15, 0, 0, -s * 0.25);
    B(u, n + 'ShoulderSplit', 'Skin', 1.1, 0.1, 0.45, s * 2.5, 1.68, -0.2, 0, 0, -s * 0.25);
    B(u, n + 'Trap', 'Scrubs', 1.8, 1.3, 2.6, s * 1.35, 1.85, 0.45, 0, 0, -s * 0.3);
  }
  const hc = [0, 1.6, 1.1], hr = -0.35;
  B(u, 'Hump', 'Scrubs', 4.2, 2.6, 2.4, ...hc, hr, 0, 0);
  B(u, 'HumpPeak', 'Scrubs', 3.0, 1.4, 1.8, 0, 2.9, 1.0, -0.3, 0, 0);
  B(u, 'HumpCrest', 'Scrubs', 2.0, 0.8, 1.3, 0.2, 3.65, 1.2, -0.25, 0, 0.08);
  B(u, 'BackRip', 'Skin', 2.4, 0.55, 0.06, ...xf(hc, hr, 0, [0, 0.2, 1.22]), hr, 0, 0);
  B(u, 'RipFlapTop', 'CanvasDirty', 0.9, 0.25, 0.07, ...xf(hc, hr, 0, [-0.5, 0.55, 1.24]), hr, 0, 0.25);
  B(u, 'RipFlapLow', 'CanvasDirty', 0.8, 0.22, 0.07, ...xf(hc, hr, 0, [0.6, -0.17, 1.24]), hr, 0, -0.2);
  B(u, 'BackGrime', 'CanvasDirty', 1.5, 1.0, 0.06, -1.0, -0.7, 1.53);
  B(u, 'Placket', 'CanvasDirty', 0.32, 2.4, 0.08, 1.85, -0.15, -1.73);
  [0.75, 0.05, -1.25].forEach((y, i) => C(u, 'Button' + i, 'Polymer', 0.1, 0.08, 1.85, y, -1.79, PI2, 0, 0));
  B(u, 'Pocket', 'CanvasDirty', 0.75, 0.7, 0.07, -1.95, 0.3, -1.73);
  B(u, 'PocketTorn', 'CanvasDirty', 0.55, 0.35, 0.06, -1.8, -0.18, -1.75, 0, 0, 0.45);
  B(u, 'BellyGrime', 'CanvasDirty', 1.3, 0.7, 0.06, 1.0, -1.5, -1.73);
  B(u, 'BellyStain', 'Rust', 0.45, 0.55, 0.06, -0.9, -1.55, -1.73);
  // ECT battery box + Core porthole
  B(u, 'BatteryBox', 'SteelDark', 2.8, 1.8, 0.6, 0, -0.3, -2.0);
  B(u, 'BoxLipTop', 'Steel', 2.9, 0.14, 0.68, 0, 0.6, -2.0);
  B(u, 'BoxLipLow', 'Steel', 2.9, 0.14, 0.68, 0, -1.2, -2.0);
  C(u, 'Porthole', 'Chrome', 0.72, 0.14, 0, -0.3, -2.35, PI2, 0, 0);
  S(u, 'CoreSac', 'Rubber', 0.6, 0, -0.3, -2.3);
  S(u, 'Core', 'ECT', 0.5, 0, -0.3, -2.62);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'CageBar', 'Chrome', 0.08, 1.1, 0.08, s * 0.32, -0.3, -3.04);
    C(u, n + 'Dial', 'Polymer', 0.22, 0.1, s * 1.08, 0.15, -2.35, PI2, 0, 0);
    C(u, n + 'DialFace', 'Bone', 0.15, 0.06, s * 1.08, 0.15, -2.42, PI2, 0, 0);
    B(u, n + 'TubeMount', 'Polymer', 0.62, 0.14, 0.18, s * 1.07, -0.98, -2.36);
    C(u, n + 'TubeIn', 'ECT', 0.07, 0.34, s * 0.92, -0.74, -2.36);
    C(u, n + 'TubeOut', 'ECT', 0.07, 0.34, s * 1.22, -0.74, -2.36);
    C(u, n + 'Terminal', 'Brass', 0.12, 0.3, s * 0.8, 0.75, -2.0);
    C(u, n + 'TerminalCap', 'Brass', 0.17, 0.1, s * 0.8, 0.92, -2.0);
    // harness: shoulder strap (front, up over the trap), side strap round to the back
    const x = s * 0.95;
    strap(u, n + 'HarnessFront', 'Leather', 0.42, 0.12, [x, 0.55, -1.8], [x, 1.75, -1.75]);
    strap(u, n + 'HarnessRise', 'Leather', 0.42, 0.12, [x, 1.75, -1.75], [x, 2.68, -0.95]);
    strap(u, n + 'HarnessTop', 'Leather', 0.42, 0.14, [x, 2.68, -0.95], [x, 2.75, 0.6]);
    B(u, n + 'HarnessBuckle', 'Brass', 0.5, 0.32, 0.12, x, 1.15, -1.86);
    B(u, n + 'BeltFront', 'Leather', 1.2, 0.38, 0.12, s * 1.98, -0.6, -1.76);
    B(u, n + 'BeltSide', 'Leather', 0.12, 0.38, 3.3, s * 2.56, -0.6, -0.1);
    B(u, n + 'BeltBuckle', 'Brass', 0.32, 0.46, 0.12, s * 1.75, -0.6, -1.84);
    // rubber cables from the terminals up to the head jacks
    const p0 = [s * 0.8, 0.98, -2.0], p1 = [s * 1.02, 1.55, -2.08], p2 = [s * 0.95, 1.5, -1.45];
    rod(u, n + 'CableLow', 'Rubber', 0.11, p0, p1);
    S(u, n + 'CableBend', 'Rubber', 0.11, ...p1);
    rod(u, n + 'CableHigh', 'Rubber', 0.11, p1, p2);
    rod(u, n + 'CableGlow', 'ECT', 0.05, [p0[0], p0[1] + 0.05, p0[2] - 0.1], [p1[0], p1[1] - 0.05, p1[2] - 0.1]);
  }
  B(u, 'BeltBack', 'Leather', 5.2, 0.38, 0.12, 0, -0.6, 1.56);

  // LowerTorso — wide work belt, coil of restraint strap, brass whistle on a chain, dark trousers
  const l = P.LowerTorso;
  B(l, 'Hips', 'ClothDark', 3.3, 1.1, 2.5);
  B(l, 'Belt', 'Leather', 3.5, 0.42, 2.62, 0, 0.28, 0);
  B(l, 'BeltBuckle', 'Brass', 0.55, 0.46, 0.1, 0, 0.28, -1.35);
  B(l, 'BeltTongue', 'Leather', 0.25, 0.22, 0.06, 0, 0.28, -1.41);
  B(l, 'CoilHook', 'Brass', 0.14, 0.32, 0.14, -1.85, 0.1, 0.25);
  C(l, 'StrapCoil', 'Leather', 0.42, 0.28, -1.92, -0.2, 0.25, 0, 0, PI2);
  C(l, 'StrapCoilHole', 'Stitch', 0.2, 0.3, -1.92, -0.2, 0.25, 0, 0, PI2);
  B(l, 'StrapCoilTail', 'Leather', 0.1, 0.5, 0.28, -1.92, -0.6, 0.55, 0.1, 0, 0);
  B(l, 'ChainLink0', 'Chrome', 0.06, 0.22, 0.16, 1.72, -0.02, -0.4);
  B(l, 'ChainLink1', 'Chrome', 0.16, 0.22, 0.06, 1.72, -0.2, -0.4);
  C(l, 'Whistle', 'Brass', 0.11, 0.38, 1.76, -0.42, -0.45, PI2, 0, 0);
  B(l, 'WhistleMouth', 'Brass', 0.14, 0.12, 0.18, 1.76, -0.42, -0.72);
  B(l, 'TrouserGrime', 'Rust', 0.6, 0.4, 0.06, 0.7, -0.25, -1.27);

  // Arms — tunic sleeves torn at the elbow, forearms thick as legs bound in restraint straps, taped fists
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Sleeve', 'Scrubs', 2.1, 2.5, 2.1, 0, 0.2, 0);
    B(ua, 'Deltoid', 'Scrubs', 2.3, 1.1, 2.25, 0, 0.95, 0);
    B(ua, 'SeamSplit', 'Skin', 0.08, 0.9, 0.6, s * 1.16, 0.85, 0);
    B(ua, 'SleeveGrime', 'CanvasDirty', 0.8, 0.9, 0.06, s * 0.2, 0.2, -1.07);
    B(ua, 'Elbow', 'Skin', 1.95, 0.6, 1.95, 0, -1.2, 0);
    B(ua, 'RagFrontA', 'CanvasDirty', 0.7, 0.4, 0.08, -0.4, -1.15, -1.07, 0, 0, 0.2);
    B(ua, 'RagSide', 'CanvasDirty', 0.08, 0.45, 0.7, s * 1.07, -1.15, 0.3, 0, 0, s * 0.1);
    B(la, 'ForearmUpper', 'Skin', 2.35, 1.8, 2.3, 0, 0.65, 0);
    B(la, 'ForearmLower', 'Skin', 2.05, 1.5, 2.0, 0, -0.85, 0);
    B(la, 'ElbowPoint', 'SkinDark', 1.0, 0.6, 0.6, 0, 1.25, 0.95, 0.2, 0, 0);
    [[1.0, 2.45, 2.4, 0.38, 0.07], [0.1, 2.45, 2.4, 0.34, -0.09], [-0.85, 2.15, 2.1, 0.36, 0.06], [-1.4, 2.15, 2.1, 0.26, -0.04]].forEach(([y, w, d, t, tilt], i) => {
      B(la, 'Strap' + i, 'Leather', w, t, d, 0, y, 0, tilt, 0, s * tilt * 0.7);
      if (i < 3) B(la, 'StrapBuckle' + i, 'Brass', 0.1, 0.36, 0.34, s * (w / 2 + 0.03), y, -0.55);
      if (i === 0 || i === 2) B(la, 'StrapEnd' + i, 'Leather', 0.08, 0.4, 0.3, s * (w / 2 + 0.04), y - 0.36, -0.15, 0, 0, s * 0.15);
    });
    B(la, 'VeinFront', 'Vein', 0.08, 0.5, 0.06, s * 0.3, 0.65, -1.17, 0, 0, 0.4);
    B(la, 'VeinInner', 'Vein', 0.06, 1.0, 0.08, -s * 1.19, 0.65, 0.3, 0, 0, 0.1);
    B(hd, 'Palm', 'Skin', 2.1, 1.0, 1.9, 0, 0.25, 0);
    for (let i = 0; i < 4; i++) B(hd, 'Finger' + i, 'Skin', 0.46, 0.85, 0.6, -0.75 + i * 0.5, -0.6, -0.3, 0.12, 0, 0);
    B(hd, 'Thumb', 'Skin', 0.55, 0.85, 0.6, -s * 1.1, -0.15, -0.55, 0, 0, s * 0.25);
    B(hd, 'KnuckleTape', 'Bandage', 2.12, 0.28, 0.66, 0, -0.28, -0.3);
    B(hd, 'WristTape', 'Bandage', 2.15, 0.25, 1.95, 0, 0.5, 0);
  }

  // Legs — dark trousers with a patched knee, heavy steel-toe work boots (left laces undone)
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'ClothDark', 1.6, 2.2, 1.6);
    B(ll, 'Shin', 'ClothDark', 1.45, 1.6, 1.45, 0, 0.4, 0);
    B(ll, 'KneePatch', 'Cloth', 1.05, 0.85, 0.08, 0, 0.7, -0.75);
    B(ll, 'BootShaft', 'Leather', 1.62, 1.0, 1.62, 0, -0.7, 0);
    B(ll, 'BootCuff', 'Rubber', 1.68, 0.16, 1.68, 0, -0.22, 0);
    B(f, 'Boot', 'Leather', 1.85, 0.55, 2.45, 0, 0.05, 0.05);
    B(f, 'Sole', 'Rubber', 1.95, 0.2, 2.6, 0, -0.25, 0);
    B(f, 'ToeCap', 'Steel', 1.8, 0.5, 0.55, 0, 0.06, -1.05);
    B(f, 'Tongue', 'Leather', 0.7, 0.25, 0.9, 0, 0.4, -0.35);
    if (s > 0) {
      [-0.45, -0.7, -0.95].forEach((y, i) => B(ll, 'Lace' + i, 'Cloth', 0.55, 0.07, 0.07, 0, y, -0.84));
      B(f, 'LaceFoot', 'Cloth', 0.6, 0.07, 0.07, 0, 0.55, -0.3);
    } else {
      B(ll, 'BootFlap', 'Leather', 0.5, 0.6, 0.08, 0, -0.6, -0.88, -0.25, 0, 0);
      for (const t of [-1, 1]) B(ll, 'LooseLace' + (t < 0 ? 'A' : 'B'), 'Cloth', 0.07, 0.6, 0.07, t * 0.22, -0.95, -0.86, 0, 0, t * 0.25);
      B(f, 'LaceTrail', 'Cloth', 0.08, 0.07, 0.8, 0.35, -0.31, -1.6, 0, 0.5, 0);
    }
  }

  // GURNEY — root space, welded to his root. Steel tube trolley, stained mattress, straps, bolted ram
  const g = T.G(root, 'Gurney');
  for (const x of [-1.45, 1.45]) for (const z of [-3.4, -9.0]) {
    const k = (x < 0 ? 'L' : 'R') + (z > -5 ? 'Back' : 'Front');
    C(g, 'Tyre' + k, 'Rubber', 0.45, 0.26, x, 0.45, z, 0, 0, PI2);
    C(g, 'Hub' + k, 'Chrome', 0.2, 0.3, x, 0.45, z, 0, 0, PI2);
    B(g, 'Fork' + k, 'Chrome', 0.42, 0.12, 0.38, x, 1.0, z);
    C(g, 'Stem' + k, 'Chrome', 0.08, 0.45, x, 1.25, z);
    C(g, 'Leg' + k, 'Chrome', 0.09, 1.95, x, 2.35, z);
  }
  for (const x of [-1.45, 1.45]) C(g, 'ShelfRail' + (x < 0 ? 'L' : 'R'), 'Chrome', 0.08, 5.8, x, 1.5, -6.2, PI2, 0, 0);
  for (const z of [-3.4, -9.0]) C(g, 'ShelfCross' + (z > -5 ? 'Back' : 'Front'), 'Chrome', 0.08, 2.9, 0, 1.5, z, 0, 0, PI2);
  B(g, 'Shelf', 'SteelDark', 2.7, 0.08, 5.6, 0, 1.57, -6.2);
  for (const x of [-1.55, 1.55]) C(g, 'TopRail' + (x < 0 ? 'L' : 'R'), 'Chrome', 0.1, 7.0, x, 3.25, -6.25, PI2, 0, 0);
  for (const z of [-2.8, -9.7]) C(g, 'TopCross' + (z > -5 ? 'Back' : 'Front'), 'Chrome', 0.1, 3.1, 0, 3.25, z, 0, 0, PI2);
  B(g, 'RailRust', 'Rust', 0.26, 0.26, 0.7, 1.55, 3.25, -7.6);
  B(g, 'Mattress', 'CanvasDirty', 3.0, 0.3, 6.7, 0, 3.45, -6.25);
  B(g, 'MattressStain', 'Rust', 1.1, 0.06, 0.8, 0.5, 3.61, -5.2, 0, 0.3, 0);
  B(g, 'SheetTop', 'Canvas', 1.5, 0.1, 2.8, -0.8, 3.64, -6.5, 0, 0.06, 0);
  B(g, 'SheetFold', 'Canvas', 0.3, 0.16, 2.2, -0.5, 3.72, -6.7, 0, 0.1, 0);
  B(g, 'SheetHang', 'Canvas', 0.1, 1.3, 2.5, -1.6, 3.0, -6.5, 0, 0, -0.08);
  [[-4.3, 3.63], [-6.4, 3.72], [-8.4, 3.63]].forEach(([z, y], i) => B(g, 'BedStrap' + i, 'Leather', 3.2, 0.08, 0.36, 0, y, z));
  B(g, 'BedStrapBuckle0', 'Brass', 0.38, 0.1, 0.46, 1.0, 3.67, -4.3);
  for (const [x, z, i] of [[1.56, -6.4, 1], [-1.56, -8.4, 2]]) {
    B(g, 'BedStrapTail' + i, 'Leather', 0.08, 1.0, 0.36, x, 3.15, z);
    B(g, 'BedStrapBuckle' + i, 'Brass', 0.1, 0.28, 0.42, x + Math.sign(x) * 0.02, 2.6, z);
  }
  // push bar (his end) + clipboard
  for (const s of [-1, 1]) rod(g, 'PushUpright' + (s < 0 ? 'L' : 'R'), 'Chrome', 0.1, [s * 1.55, 3.25, -2.8], [s * 1.3, 4.4, -2.6]);
  C(g, 'PushBar', 'Chrome', 0.12, 4.2, 0, 4.4, -2.6, 0, 0, PI2);
  for (const s of [-1, 1]) {
    C(g, 'PushGrip' + (s < 0 ? 'L' : 'R'), 'Rubber', 0.17, 0.75, s * 1.75, 4.4, -2.6, 0, 0, PI2);
    X(g, 'GurneyHandle' + (s < 0 ? 'L' : 'R'), s * 1.75, 4.4, -2.6);
  }
  B(g, 'ClipboardClip', 'Chrome', 0.45, 0.16, 0.14, 0.35, 4.28, -2.52);
  B(g, 'Clipboard', 'Wood', 0.85, 1.15, 0.07, 0.35, 3.7, -2.47);
  B(g, 'ClipboardPaper', 'Canvas', 0.7, 0.85, 0.06, 0.35, 3.62, -2.405);
  // bent side rail (right)
  rod(g, 'SideRailPostA', 'Chrome', 0.07, [1.55, 3.3, -4.8], [1.6, 4.05, -4.8]);
  rod(g, 'SideRail', 'Chrome', 0.07, [1.6, 4.05, -4.8], [1.6, 4.05, -6.6]);
  rod(g, 'SideRailBent', 'Chrome', 0.07, [1.6, 4.05, -6.6], [1.95, 3.7, -8.6]);
  rod(g, 'SideRailPostB', 'Chrome', 0.07, [1.55, 3.3, -8.6], [1.95, 3.7, -8.6]);
  // bolted steel ram
  B(g, 'RamPlate', 'SteelDark', 3.9, 1.5, 0.35, 0, 2.6, -10.1);
  B(g, 'RamLipTop', 'Steel', 3.95, 0.2, 0.55, 0, 3.4, -10.05);
  B(g, 'RamLipLow', 'Steel', 3.95, 0.2, 0.55, 0, 1.8, -10.05);
  B(g, 'RamDent', 'Steel', 1.0, 0.6, 0.1, -0.9, 2.7, -10.3, 0.12, 0.25, 0);
  B(g, 'RamRust', 'Rust', 0.7, 0.5, 0.07, 0.6, 2.3, -10.29);
  for (const x of [-1.6, 1.6]) for (const y of [3.05, 2.15]) S(g, 'RamRivet' + (x < 0 ? 'L' : 'R') + (y > 2.6 ? 'Top' : 'Low'), 'Steel', 0.09, x, y, -10.29);
  for (const s of [-1, 1]) {
    rod(g, 'RamBrace' + (s < 0 ? 'L' : 'R'), 'SteelDark', 0.12, [s * 1.3, 3.0, -9.95], [s * 1.45, 1.55, -8.6]);
    B(g, 'RamMount' + (s < 0 ? 'L' : 'R'), 'SteelDark', 0.35, 0.35, 0.5, s * 1.55, 3.25, -9.85);
  }
  X(g, 'GurneyRam', 0, 2.6, -10.3);
  return root;
}

export const KIT = { OrderlyBoss };
