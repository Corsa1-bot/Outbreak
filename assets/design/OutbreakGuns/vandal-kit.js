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

// VANDAL: full-auto wall-buy machine pistol. Origin = pistol-grip centre. Muzzle -Z at z -0.66, stock pad +Z at z +0.58.
function Vandal(THREE) {
  const { B, C, S, G, X } = tools(THREE, { Accent: 0xd9a21b });
  const root = G(null, 'Vandal');
  const H = G(root, 'Handle');
  const BY = 0.11, SLN = 0.212; // bore y, sight-line y (tops of rear posts + front post)
  const AX = [0, 0, PI / 2], AZ = [PI / 2, 0, 0];
  const SIDES = [[1, 'R'], [-1, 'L']];
  // straight wire rod between two (z, y) points at x
  const rod = (p, n, x, [z0, y0], [z1, y1], r = 0.009, m = 'Steel') =>
    C(p, n, m, r, Math.hypot(z1 - z0, y1 - y0), x, (y0 + y1) / 2, (z0 + z1) / 2, Math.atan2(z1 - z0, y1 - y0));

  // ── Frame (GripPolymer, 0.08 wide under the whole slide): trigger housing, rear fill, full-length dust cover + 3-slot rail
  B(H, 'Frame', 'GripPolymer', 0.08, 0.06, 0.23, 0, 0.045, -0.135);
  B(H, 'FrameRearFill', 'GripPolymer', 0.08, 0.06, 0.08, 0, 0.045, 0.02);
  B(H, 'FrameTangRoot', 'GripPolymer', 0.08, 0.02, 0.06, 0, 0.065, 0.09);
  B(H, 'Beavertail', 'GripPolymer', 0.04, 0.016, 0.07, 0, 0.064, 0.15, -0.15);
  B(H, 'DustCover', 'GripPolymer', 0.08, 0.05, 0.32, 0, 0.05, -0.36);
  B(H, 'AccessoryRail', 'Polymer', 0.06, 0.016, 0.3, 0, 0.017, -0.36);
  [-0.23, -0.4, -0.47].forEach((z, i) => B(H, 'RailSlot' + i, 'Rubber', 0.062, 0.008, 0.014, 0, 0.013, z));
  B(H, 'SlideSeam', 'Rubber', 0.082, 0.003, 0.64, 0, 0.0705, -0.2);
  for (const [s, k] of SIDES) {
    B(H, 'FrameBevel' + k, 'GripPolymer', 0.01, 0.01, 0.64, s * 0.04, 0.025, -0.2, 0, 0, PI / 4);
    B(H, 'DustCoverPlate' + k, 'Polymer', 0.004, 0.026, 0.28, s * 0.041, 0.052, -0.36);
    B(H, 'Takedown' + k, 'Steel', 0.004, 0.012, 0.03, s * 0.0405, 0.06, -0.205);
  }
  C(H, 'TriggerPin', 'Steel', 0.005, 0.084, 0, 0.028, -0.075, ...AX);
  // 3-position fire selector on the LEFT frame face, just above the grip, lever forward over the trigger
  const SX = -0.04, HY = 0.055, HZ = -0.04;
  C(H, 'SelectorHub', 'Accent', 0.013, 0.008, SX - 0.004, HY, HZ, ...AX);
  C(H, 'SelectorHubScrew', 'SteelWorn', 0.005, 0.004, SX - 0.0095, HY, HZ, ...AX);
  B(H, 'SelectorLever', 'Accent', 0.006, 0.012, 0.06, SX - 0.009, HY, HZ - 0.03);
  B(H, 'SelectorTab', 'Accent', 0.01, 0.018, 0.012, SX - 0.01, HY, HZ - 0.056);
  [0.035, 0.05, 0.065].forEach((y, i) => S(H, 'SelectorDetent' + i, 'Accent', 0.005, SX - 0.001, y, -0.115));
  B(H, 'FrameMark', 'Accent', 0.004, 0.03, 0.07, SX - 0.001, 0.035, -0.155);
  [-0.0233, 0, 0.0233].forEach((dz, i) => B(H, 'FrameMarkTooth' + i, 'Accent', 0.004, 0.014, 0.014, SX - 0.001, 0.05, -0.155 + dz, PI / 4));

  // ── Big squared trigger guard + trigger
  B(H, 'GuardFront', 'GripPolymer', 0.04, 0.1, 0.02, 0, -0.035, -0.2);
  B(H, 'GuardBottom', 'GripPolymer', 0.04, 0.02, 0.165, 0, -0.076, -0.1175);
  B(H, 'GuardHook', 'GripPolymer', 0.04, 0.022, 0.026, 0, -0.064, -0.223);
  B(H, 'GuardHookNotch', 'Polymer', 0.042, 0.006, 0.012, 0, -0.05, -0.229);
  for (const [s, k] of SIDES) B(H, 'GuardPlate' + k, 'Polymer', 0.004, 0.01, 0.12, s * 0.022, -0.076, -0.125);
  B(H, 'Trigger', 'Polymer', 0.018, 0.055, 0.016, 0, -0.005, -0.1, 0.15);
  B(H, 'TriggerBlade', 'SteelWorn', 0.006, 0.03, 0.006, 0, -0.01, -0.109, 0.15);
  B(H, 'TriggerSlot', 'Rubber', 0.026, 0.004, 0.05, 0, 0.0135, -0.1);

  // ── Pistol grip (same hand as the Pistol): stippling panels + backstrap insert
  const GP = G(H, 'PistolGrip', 0, 0, 0, RAKE);
  // full 0.09 width only below the frame; the top (inside the frame/slide band) narrows to 0.072 so nothing pokes out
  B(GP, 'GripCore', 'GripPolymer', 0.09, 0.19, 0.12, 0, -0.045, 0);
  B(GP, 'GripTop', 'GripPolymer', 0.072, 0.09, 0.12, 0, 0.095, 0);
  for (const [s, k] of SIDES) { // stippling: 3 x 8 raised squares on a dark bed inside a thin border
    const x = s * 0.045, Y0 = -0.04, Z0 = 0.005;
    B(GP, 'StippleBed' + k, 'Polymer', 0.002, 0.145, 0.06, x + s * 0.001, Y0, Z0);
    B(GP, 'StippleBorderTop' + k, 'GripPolymer', 0.004, 0.005, 0.066, x + s * 0.002, Y0 + 0.075, Z0);
    B(GP, 'StippleBorderLow' + k, 'GripPolymer', 0.004, 0.005, 0.066, x + s * 0.002, Y0 - 0.075, Z0);
    B(GP, 'StippleBorderF' + k, 'GripPolymer', 0.004, 0.155, 0.005, x + s * 0.002, Y0, Z0 - 0.0325);
    B(GP, 'StippleBorderR' + k, 'GripPolymer', 0.004, 0.155, 0.005, x + s * 0.002, Y0, Z0 + 0.0325);
    for (let r = 0; r < 8; r++) for (let c = 0; c < 3; c++)
      B(GP, 'Stipple' + k + r + c, 'GripPolymer', 0.004, 0.012, 0.012, x + s * 0.002, Y0 + (r - 3.5) * 0.017, Z0 + (c - 1) * 0.017);
  }
  [0, -0.045, -0.09, -0.135].forEach((y, i) => C(GP, 'FrontStrapRidge' + i, 'GripPolymer', 0.012, 0.086, 0, y, -0.06, ...AX));
  [-0.0225, -0.0675, -0.1125].forEach((y, i) => B(GP, 'FingerGroove' + i, 'Polymer', 0.084, 0.026, 0.004, 0, y, -0.061));
  B(GP, 'GripInsert', 'Polymer', 0.07, 0.2, 0.012, 0, -0.03, 0.064);
  C(GP, 'GripInsertPin', 'Steel', 0.005, 0.092, 0, -0.12, 0.05, ...AX);
  B(GP, 'MagWellFlare', 'Polymer', 0.1, 0.02, 0.13, 0, -0.145, 0);

  // ── Folding front grip (unfolded, pointing down), hinged under the rail at z -0.30
  B(H, 'FrontGripMount', 'SteelDark', 0.054, 0.016, 0.05, 0, 0.003, -0.3);
  C(H, 'FrontGripKnuckle', 'SteelDark', 0.011, 0.05, 0, -0.012, -0.3, ...AX);
  C(H, 'FrontGripPin', 'Steel', 0.005, 0.06, 0, -0.012, -0.3, ...AX);
  C(H, 'FrontGripLock', 'Steel', 0.006, 0.006, 0.03, 0.003, -0.285, ...AX);
  B(H, 'FrontGrip', 'SteelDark', 0.05, 0.15, 0.05, 0, -0.095, -0.3);
  for (const [s, k] of SIDES) B(H, 'FrontGripPanel' + k, 'GripPolymer', 0.005, 0.11, 0.04, s * 0.0275, -0.095, -0.3);
  [-0.06, -0.095, -0.13].forEach((y, i) => C(H, 'FrontGripRidge' + i, 'SteelDark', 0.009, 0.046, 0, y, -0.325, ...AX));
  B(H, 'FrontGripCap', 'Rubber', 0.054, 0.012, 0.054, 0, -0.176, -0.3);
  B(H, 'FrontGripWear', 'SteelWorn', 0.046, 0.004, 0.004, 0, -0.17, -0.325, PI / 4);

  // ── Barrel stub + compensator (three top ports)
  C(H, 'Barrel', 'Steel', 0.022, 0.03, 0, BY, -0.53, ...AZ);
  B(H, 'Compensator', 'SteelDark', 0.08, 0.08, 0.12, 0, BY, -0.6);
  for (const [s, k] of SIDES) {
    B(H, 'CompPlate' + k, 'Steel', 0.004, 0.05, 0.09, s * 0.042, BY, -0.6);
    B(H, 'CompBevel' + k, 'SteelDark', 0.012, 0.012, 0.12, s * 0.04, 0.15, -0.6, 0, 0, PI / 4);
  }
  [-0.565, -0.6, -0.635].forEach((z, i) => {
    B(H, 'CompPort' + i, 'Rubber', 0.036, 0.004, 0.016, 0, 0.15, z);
    C(H, 'CompPortEndL' + i, 'Rubber', 0.008, 0.004, -0.018, 0.15, z);
    C(H, 'CompPortEndR' + i, 'Rubber', 0.008, 0.004, 0.018, 0.15, z);
  });
  C(H, 'CompBore', 'Rubber', 0.016, 0.004, 0, BY, -0.6605, ...AZ);
  C(H, 'CompScrewHole', 'Rubber', 0.008, 0.004, 0.044, BY, -0.565, ...AX);
  C(H, 'CompScrew', 'Steel', 0.005, 0.004, 0.0455, BY, -0.565, ...AX);
  B(H, 'CompWear', 'SteelWorn', 0.08, 0.004, 0.004, 0, 0.15, -0.66, PI / 4);

  // ── Stock hinge lug on the back of the grip (fixed half)
  B(H, 'StockLug', 'SteelDark', 0.05, 0.04, 0.03, 0, 0.044, 0.065);
  C(H, 'StockHingePin', 'Steel', 0.007, 0.084, 0, 0.044, 0.075, ...AX);

  // ── Slide (moves): SteelDark body, raised Steel top plate + rib, serrations, port, sights, selector
  const SL = G(root, 'Slide');
  B(SL, 'SlideBody', 'SteelDark', 0.075, 0.1, 0.64, 0, 0.12, -0.2);
  B(SL, 'SlideTopPlate', 'Steel', 0.055, 0.012, 0.58, 0, 0.176, -0.21);
  B(SL, 'SlideRib', 'SteelDark', 0.016, 0.006, 0.44, 0, 0.185, -0.22);
  B(SL, 'SlideNoseBevel', 'SteelDark', 0.075, 0.02, 0.02, 0, 0.17, -0.52, PI / 4);
  for (const [s, k] of SIDES) {
    B(SL, 'SlideBevel' + k, 'SteelDark', 0.012, 0.012, 0.64, s * 0.0375, 0.17, -0.2, 0, 0, PI / 4);
    [0.065, 0.08, 0.095, 0.11].forEach((z, i) => B(SL, 'RearSerration' + k + i, 'Rubber', 0.004, 0.075, 0.008, s * 0.0375, 0.12, z, 0.12));
    [-0.4, -0.415, -0.43, -0.445].forEach((z, i) => B(SL, 'FrontSerration' + k + i, 'Rubber', 0.004, 0.075, 0.008, s * 0.0375, 0.12, z, 0.12));
  }
  // right-side bold block marking (sawtooth top), behind the port; the left one sits on the frame by the selector
  B(SL, 'SlideMarkR', 'Accent', 0.004, 0.03, 0.07, 0.0395, 0.105, -0.2);
  [-0.0233, 0, 0.0233].forEach((dz, i) => B(SL, 'SlideMarkToothR' + i, 'Accent', 0.004, 0.014, 0.014, 0.0395, 0.12, -0.2 + dz, PI / 4));
  B(SL, 'RearSightBase', 'SteelDark', 0.05, 0.012, 0.024, 0, 0.176, 0.09);
  B(SL, 'RearSightLeft', 'Steel', 0.016, 0.04, 0.02, -0.014, SLN - 0.02, 0.09);
  B(SL, 'RearSightRight', 'Steel', 0.016, 0.04, 0.02, 0.014, SLN - 0.02, 0.09);
  B(SL, 'FrontSightBase', 'Steel', 0.026, 0.008, 0.022, 0, 0.186, -0.47);
  B(SL, 'FrontSightPost', 'Steel', 0.012, 0.022, 0.012, 0, SLN - 0.011, -0.47);
  B(SL, 'EjectionPortRecess', 'Rubber', 0.006, 0.045, 0.11, 0.036, 0.14, -0.04);
  B(SL, 'ChamberHood', 'Steel', 0.004, 0.034, 0.05, 0.0375, 0.14, -0.065);
  B(SL, 'Extractor', 'SteelWorn', 0.004, 0.008, 0.045, 0.0395, 0.155, 0.04);

  // ── Mag: 33-round stick through the grip (raked with it), ~0.30 out under the grip
  const MG = G(root, 'Mag');
  const MR = G(MG, 'MagRake', 0, 0, 0, RAKE);
  B(MR, 'MagBody', 'SteelDark', 0.055, 0.54, 0.085, 0, -0.17, 0);
  for (const [s, k] of SIDES) {
    B(MR, 'MagPanel' + k, 'Steel', 0.003, 0.26, 0.05, s * 0.029, -0.3, -0.005);
    B(MR, 'MagCrease' + k, 'SteelDark', 0.003, 0.22, 0.008, s * 0.0315, -0.3, -0.005);
    B(MR, 'MagWear' + k, 'SteelWorn', 0.004, 0.12, 0.004, s * 0.0275, -0.36, -0.0425, 0, PI / 4);
  }
  [-0.17, -0.22, -0.27, -0.32, -0.37, -0.42].forEach((y, i) => {
    C(MR, 'WitnessHole' + i, 'Rubber', 0.0065, 0.004, 0, y, 0.0425, ...AZ);
    if (i < 3) C(MR, 'WitnessRound' + i, 'Brass', 0.004, 0.004, 0, y, 0.043, ...AZ);
  });
  B(MR, 'MagBasePad', 'Polymer', 0.065, 0.025, 0.1, 0, -0.452, 0.002);

  // ── Stock (folding wire stock, unfolded): two bent struts from the grip-back hinge to the pad
  const ST = G(root, 'Stock');
  const P = [[0.075, 0.044], [0.34, 0.07], [0.5, 0.035], [0.543, 0.02]];
  for (const [s, k] of SIDES) {
    const x = s * 0.031;
    C(ST, 'StockKnuckle' + k, 'SteelDark', 0.013, 0.012, x, 0.044, 0.075, ...AX);
    for (let i = 0; i < 3; i++) rod(ST, 'Strut' + k + i, x, P[i], P[i + 1]);
    S(ST, 'StrutBendA' + k, 'Steel', 0.0105, x, P[1][1], P[1][0]);
    S(ST, 'StrutBendB' + k, 'Steel', 0.0105, x, P[2][1], P[2][0]);
  }
  C(ST, 'StrutCrossbar', 'SteelWorn', 0.007, 0.07, 0, P[1][1], P[1][0], ...AX);
  B(ST, 'ButtBacking', 'SteelDark', 0.07, 0.14, 0.012, 0, 0.02, 0.549);
  C(ST, 'ButtBackingScrewTop', 'Steel', 0.006, 0.004, 0, 0.07, 0.5415, ...AZ);
  C(ST, 'ButtBackingScrewLow', 'Steel', 0.006, 0.004, 0, -0.03, 0.5415, ...AZ);
  B(ST, 'ButtPad', 'Rubber', 0.04, 0.16, 0.05, 0, 0.02, 0.58);
  B(ST, 'ButtPadRibTop', 'Rubber', 0.042, 0.01, 0.006, 0, 0.06, 0.606);
  B(ST, 'ButtPadRibLow', 'Rubber', 0.042, 0.01, 0.006, 0, -0.02, 0.606);

  // ── Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -0.66);
  X(root, 'LeftGrip', 0, -0.095, -0.3);
  X(root, 'EjectionPort', 0.04, 0.14, -0.04);
  return root;
}

// ── Scene: turntable + optic and magazine close-ups. mountScene(THREE, hostElement, { RoomEnvironment }?)
export function mountScene(THREE, host, { RoomEnvironment } = {}) {
  if (getComputedStyle(host).position === 'static') host.style.position = 'relative';
  Object.assign(host.style, { overflow: 'hidden', background: '#131518' });
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
  renderer.setScissorTest(true);
  Object.assign(renderer.domElement.style, { position: 'absolute', inset: '0', width: '100%', height: '100%', display: 'block' });
  host.appendChild(renderer.domElement);
  const env = RoomEnvironment ? new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture : null;

  const prep = (gun) => { let n = 0; gun.traverse((o) => { if (o.isMesh) { n++; if (o.material.transparent) o.castShadow = false; } }); return n; };
  const stage = (bg) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(bg);
    if (env) { sc.environment = env; sc.environmentIntensity = 0.3; }
    sc.add(new THREE.HemisphereLight(0x8a96a8, 0x1a1712, 0.7));
    const key = new THREE.DirectionalLight(0xffdca8, 2.6); key.position.set(2.5, 3.5, 1.2); key.castShadow = true;
    key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -1.6, right: 1.6, top: 1.6, bottom: -1.6, near: 0.5, far: 10 });
    key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
    const rim = new THREE.DirectionalLight(0x86aee0, 1.6); rim.position.set(-2.5, 1.6, -2.5);
    sc.add(key, rim); return sc;
  };

  // main turntable
  const main = stage(0x131518);
  const FLOOR = -0.5;
  const grid = new THREE.GridHelper(6, 6, 0x4b5057, 0x2b2f34); grid.position.y = FLOOR; main.add(grid);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.5 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR - 0.001; floor.receiveShadow = true; main.add(floor);
  const spin = new THREE.Group(); main.add(spin);
  const gun = Vandal(THREE); gun.position.z = 0.03; spin.add(gun); // pivot on the gun's length centre
  const parts = prep(gun);
  // grey grip reference block beside the grip (0.3 to the left), same height/rake
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8e8e8e, roughness: 0.9 }));
  ref.name = 'RefBlock'; ref.position.set(-0.3, 0, 0.03); ref.rotation.x = RAKE; ref.castShadow = true; spin.add(ref);
  const camMain = new THREE.PerspectiveCamera(28, 1, 0.05, 50);
  camMain.position.set(3.7, 0.6, 0); camMain.lookAt(0, 0.08, 0);

  // close-ups (static second instance)
  const close = stage(0x0f1114);
  const gun2 = Vandal(THREE); prep(gun2); close.add(gun2);
  const camRecv = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const camBipod = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const back = new THREE.PointLight(0xffd6a0, 0.8, 1.5, 1.5); back.position.set(-0.45, 0.35, -0.1); close.add(back);

  // labels
  const lab = (txt) => {
    const d = document.createElement('div'); d.textContent = txt;
    Object.assign(d.style, { position: 'absolute', font: '11px/1.4 ui-monospace, Menlo, Consolas, monospace', letterSpacing: '0.12em', textTransform: 'uppercase', color: '#a3a9b0', pointerEvents: 'none', whiteSpace: 'pre' });
    host.appendChild(d); return d;
  };
  const lMain = lab(`Vandal · wall-buy machine pistol · full auto\n${parts} parts · 1-stud grid · grey = grip ref`);
  const lA = lab('Fire selector · slide · compensator'), lB = lab('Stock hinge');
  const lines = [0, 1].map(() => { const d = document.createElement('div'); Object.assign(d.style, { position: 'absolute', background: '#2a2e33', pointerEvents: 'none' }); host.appendChild(d); return d; });

  let W = 1, Hh = 1, L;
  const layout = (w, h) => w >= h * 1.1
    ? { main: [0, 0, w * 0.64, h], a: [w * 0.64, 0, w * 0.36, h / 2], b: [w * 0.64, h / 2, w * 0.36, h / 2], v: true }
    : { main: [0, 0, w, h * 0.58], a: [0, h * 0.58, w / 2, h * 0.42], b: [w / 2, h * 0.58, w / 2, h * 0.42], v: false };
  const resize = () => {
    W = host.clientWidth || 1; Hh = host.clientHeight || 1; renderer.setSize(W, Hh, false); L = layout(W, Hh);
    const at = (el, r) => Object.assign(el.style, { left: r[0] + 16 + 'px', top: r[1] + 14 + 'px' });
    at(lMain, L.main); at(lA, L.a); at(lB, L.b);
    if (L.v) { Object.assign(lines[0].style, { left: L.a[0] + 'px', top: '0', width: '1px', height: Hh + 'px' }); Object.assign(lines[1].style, { left: L.a[0] + 'px', top: L.b[1] + 'px', width: L.a[2] + 'px', height: '1px' }); }
    else { Object.assign(lines[0].style, { left: '0', top: L.a[1] + 'px', width: W + 'px', height: '1px' }); Object.assign(lines[1].style, { left: L.b[0] + 'px', top: L.b[1] + 'px', width: '1px', height: L.b[3] + 'px' }); }
  };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();

  const draw = (sc, cam, [x, y, w, h]) => {
    const gy = Hh - y - h; renderer.setViewport(x, gy, w, h); renderer.setScissor(x, gy, w, h);
    cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.render(sc, cam);
  };
  let raf;
  const t0 = performance.now();
  const tick = () => {
    const t = (performance.now() - t0) / 1000;
    spin.rotation.y = t * 0.25;
    const sw = Math.sin(t * 0.4) * 0.06;
    { // fit each close-up to its panel aspect: dir = view direction from target, hw/hh = half-extents to keep in frame
      const fit = (cam, [, , w, h], t, dir, hw, hh) => {
        const tv = Math.tan(17 * PI / 180), d = 1.15 * Math.max(hh / tv, hw / (tv * (w / h)));
        const n = Math.hypot(...dir); cam.position.set(t[0] + dir[0] / n * d, t[1] + dir[1] / n * d, t[2] + dir[2] / n * d); cam.lookAt(...t);
      };
      fit(camRecv, L.a, [0, 0.09, -0.27], [-0.8 - sw, 0.25, -0.3 + sw], 0.45, 0.17);
      fit(camBipod, L.b, [0, 0.05, 0.16], [0.45 + sw, 0.45, 0.85], 0.2, 0.17);
    }
    { // fit the full 1.95-stud length + ref block in any aspect
      const [, , w, h] = L.main, tv = Math.tan(14 * PI / 180);
      const d = Math.max(0.5 / tv, 0.85 / (tv * (w / h)));
      camMain.position.set(d, 0.6 * d / 3.7 - 0.12, 0); camMain.lookAt(0, -0.12, 0);
    }
    draw(main, camMain, L.main); draw(close, camRecv, L.a); draw(close, camBipod, L.b);
    raf = requestAnimationFrame(tick);
  };
  tick();
  return () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); host.innerHTML = ''; };
}

export const KIT = { Vandal };
