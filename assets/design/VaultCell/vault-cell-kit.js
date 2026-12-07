// DAWN kit base: palette + tools shared by every kit in this project. 1 unit = 1 stud, Y up, forward = -Z.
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

// ---------------------------------------------------------------------------
// VAULT CELL: weapon upgrade machine. Front = -Z, front face z = -1.9, bore centre (0, 3.3, -1.9).
function VaultCell(THREE) {
  const T = tools(THREE);
  const TA = tools(THREE, { Glow: 0xffa030 }); // amber lamp / indicator
  const TC = tools(THREE, { Glow: 0x8fe3ff }); // icy coolant
  const { B, C, S, G, X } = T;
  const H2 = PI / 2;
  const BY = 3.3, HX = 1.75, HZ = -2.1; // bore centre height, hinge axis
  const cos = Math.cos, sin = Math.sin;

  // ring of overlapping boxes in an XY plane (faces -Z). mat may be fn(i).
  const ring = (p, name, mat, cx, cy, z, r0, r1, d, n, ph = 0) => {
    const L = 2 * r1 * Math.tan(PI / n) * 1.04, rm = (r0 + r1) / 2;
    for (let i = 0; i < n; i++) {
      const a = ph + i * 2 * PI / n, m = typeof mat === 'function' ? mat(i) : mat;
      B(p, name + i, m, L, r1 - r0, d, cx + rm * cos(a), cy + rm * sin(a), z, 0, 0, a - H2);
    }
  };

  const root = G(null, 'VaultCell');
  const body = G(root, 'Body');

  // ---- plinth / skid with chevron hazard front
  B(body, 'Plinth', 'SteelDark', 5.6, 0.35, 4.0, 0, 0.175, 0);
  B(body, 'PlinthHazard', 'Hazard', 5.5, 0.35, 0.04, 0, 0.175, -2.02);
  for (let i = 0; i < 8; i++) {
    const x = -2.1 + i * 0.6;
    B(body, 'PlinthChevron' + i, 'Polymer', 0.16, 0.36, 0.02, x, 0.175, -2.045, 0, 0, x < 0 ? -PI / 4 : PI / 4);
  }
  B(body, 'PlinthTrimTop', 'SteelDark', 5.64, 0.08, 0.1, 0, 0.31, -2.02);
  B(body, 'PlinthTrimBot', 'SteelDark', 5.64, 0.08, 0.1, 0, 0.04, -2.02);
  B(body, 'PlinthHazardL', 'Hazard', 0.04, 0.2, 3.6, -2.82, 0.175, 0);
  B(body, 'PlinthHazardR', 'Hazard', 0.04, 0.2, 3.6, 2.82, 0.175, 0);

  // ---- shell (built around the bore hole, notches in the front corners for the tubes)
  B(body, 'ShellRear', 'SteelDark', 4.0, 5.75, 0.8, 0, 3.225, 1.5);
  B(body, 'ShellTop', 'SteelDark', 2.6, 1.5, 3.0, 0, 5.35, -0.4);
  B(body, 'ShellBottom', 'SteelDark', 2.6, 1.65, 3.0, 0, 1.175, -0.4);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(body, 'ShellCol' + n, 'SteelDark', 0.7, 5.75, 3.8, s * 1.65, 3.225, 0);
    B(body, 'ShellSide' + n, 'SteelDark', 0.7, 5.75, 2.9, s * 2.35, 3.225, 0.45);
    B(body, 'NotchFloor' + n, 'SteelDark', 0.7, 0.55, 0.9, s * 2.35, 0.625, -1.45);
    B(body, 'NotchCeil' + n, 'SteelDark', 0.7, 0.8, 0.9, s * 2.35, 5.7, -1.45);
    B(body, 'NotchHazardLow' + n, 'Hazard', 0.66, 0.5, 0.04, s * 2.35, 0.625, -1.92);
    B(body, 'NotchHazardTop' + n, 'Hazard', 0.66, 0.74, 0.04, s * 2.35, 5.7, -1.92);
  }
  B(body, 'RoofCap', 'SteelDark', 5.5, 0.1, 3.9, 0, 6.15, 0);
  B(body, 'RoofPanel', 'Steel', 4.6, 0.06, 3.0, 0, 6.23, 0);

  // ---- chamber bore (staves), seat fillers, slide rails
  ring(body, 'BoreStave', 'SteelDark', 0, BY, -0.4, 1.15, 1.4, 3.0, 16, PI / 16);
  C(body, 'BoreBack', 'Polymer', 1.3, 0.06, 0, BY, 1.07, H2);
  for (let k = 0; k < 4; k++) {
    const a = PI / 4 + k * PI / 2;
    B(body, 'BoreSeat' + k, 'SteelDark', 1.3, 0.6, 0.06, 1.55 * cos(a), BY + 1.55 * sin(a), -1.89, 0, 0, a - H2);
  }
  B(body, 'BoreRailL', 'Steel', 0.14, 0.5, 3.0, -0.5, 2.52, -0.4);
  B(body, 'BoreRailR', 'Steel', 0.14, 0.5, 3.0, 0.5, 2.52, -0.4);

  // ---- bore collar: two steps, hazard band on the outer step, 8 bolt sockets
  ring(body, 'CollarInner', 'SteelDark', 0, BY, -2.015, 1.56, 1.76, 0.23, 20, PI / 20);
  ring(body, 'CollarOuter', (i) => (i % 2 ? 'SteelDark' : 'Hazard'), 0, BY, -1.98, 1.74, 1.98, 0.16, 20, PI / 20);
  for (let k = 0; k < 8; k++) {
    const a = PI / 8 + k * PI / 4;
    B(body, 'BoltSocket' + k, 'Steel', 0.3, 0.2, 0.2, 1.86 * cos(a), BY + 1.86 * sin(a), -2.02, 0, 0, a - H2);
  }

  // ---- raised front panels (0.1 proud), rivets
  B(body, 'FrontLowL', 'Steel', 1.94, 1.17, 0.1, -0.99, 1.035, -1.95);
  B(body, 'FrontLowR', 'Steel', 1.94, 1.17, 0.1, 0.99, 1.035, -1.95);
  B(body, 'FrontColL', 'Steel', 0.38, 3.28, 0.1, -1.77, BY, -1.95);
  B(body, 'HingePlate', 'Steel', 0.38, 2.2, 0.1, 1.77, BY, -1.95);
  B(body, 'FrontFlankL', 'Steel', 0.8, 1.07, 0.1, -1.56, 5.515, -1.95);
  B(body, 'FrontFlankR', 'Steel', 0.8, 1.07, 0.1, 1.56, 5.515, -1.95);
  [-1.6, -0.9, -0.3, 0.3, 0.9, 1.6].forEach((x, i) => C(body, 'Rivet' + i, 'SteelWorn', 0.045, 0.05, x, 0.62, -2.02, H2));

  // ---- hinge on the body (+X side): two knuckles + mounts + pins
  for (const [n, y] of [['Top', 5.08], ['Bot', 1.52]]) {
    C(body, 'HingeKnuckle' + n, 'SteelDark', 0.21, 0.32, HX, y, HZ);
    B(body, 'HingeMount' + n, 'SteelDark', 0.4, 0.32, 0.2, 1.8, y, -1.98);
  }
  C(body, 'HingePinTop', 'SteelWorn', 0.07, 0.6, HX, 5.0, HZ);
  C(body, 'HingePinBot', 'SteelWorn', 0.07, 0.6, HX, 1.6, HZ);

  // ---- timer screen: dark recess, bezel, glass face, two indicators
  B(body, 'ScreenRecess', 'Polymer', 2.24, 0.84, 0.02, 0, 5.65, -1.91);
  B(body, 'ScreenFace', 'Glass', 1.6, 0.7, 0.03, 0, 5.65, -1.935);
  B(body, 'ScreenBezelTop', 'Steel', 1.84, 0.07, 0.07, 0, 6.035, -1.945);
  B(body, 'ScreenBezelBot', 'Steel', 1.84, 0.07, 0.07, 0, 5.265, -1.945);
  B(body, 'ScreenBezelL', 'Steel', 0.12, 0.84, 0.07, -0.86, 5.65, -1.945);
  B(body, 'ScreenBezelR', 'Steel', 0.12, 0.84, 0.07, 0.86, 5.65, -1.945);
  C(body, 'IndicatorRimL', 'SteelDark', 0.1, 0.06, -1.45, 5.65, -2.03, H2);
  C(body, 'IndicatorRimR', 'SteelDark', 0.1, 0.06, 1.45, 5.65, -2.03, H2);
  TA.C(body, 'IndicatorL', 'Glow', 0.065, 0.04, -1.45, 5.65, -2.07, H2);
  TC.C(body, 'IndicatorR', 'Glow', 0.065, 0.04, 1.45, 5.65, -2.07, H2);

  // ---- sides: lower panel, louvred vent, top panel; back panel; edge wear
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(body, 'SideLowF' + n, 'Steel', 0.1, 2.8, 1.34, s * 2.75, 1.85, -0.25);
    B(body, 'SideLowB' + n, 'Steel', 0.1, 2.8, 1.36, s * 2.75, 1.85, 1.14);
    B(body, 'SideVentFloor' + n, 'Polymer', 0.02, 1.8, 2.32, s * 2.71, 4.25, 0.46);
    B(body, 'SideVentFrameF' + n, 'Steel', 0.1, 1.9, 0.2, s * 2.75, 4.25, -0.82);
    B(body, 'SideVentFrameB' + n, 'Steel', 0.1, 1.9, 0.18, s * 2.75, 4.25, 1.73);
    B(body, 'SideTop' + n, 'Steel', 0.1, 0.73, 3.67, s * 2.75, 5.685, -0.015);
    for (let i = 0; i < 5; i++) B(body, 'SideSlat' + n + i, 'SteelDark', 0.05, 0.3, 2.3, s * 2.77, 3.55 + i * 0.35, 0.46, 0, 0, s * 0.6);
    B(body, 'WearBack' + n, 'SteelWorn', 0.07, 5.6, 0.07, s * 2.7, 3.3, 1.9);
    B(body, 'WearNotch' + n, 'SteelWorn', 0.07, 4.4, 0.07, s * 2.7, 3.1, -1.0);
  }
  B(body, 'BackPanel', 'Steel', 5.1, 5.4, 0.08, 0, 3.25, 1.94);
  B(body, 'WearRoofFront', 'SteelWorn', 5.5, 0.05, 0.05, 0, 6.2, -1.95);

  // ---- coolant tubes (glass, caps, 3 clamp bands, back strut, L-pipes into the body side)
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R', x = s * 2.4, z = -1.45;
    C(body, 'Tube' + n, 'Glass', 0.32, 3.6, x, 2.95, z);
    C(body, 'TubeCapBotBase' + n, 'SteelDark', 0.38, 0.2, x, 1.0, z);
    C(body, 'TubeCapBot' + n, 'Steel', 0.35, 0.18, x, 1.17, z);
    C(body, 'TubeCapTop' + n, 'Steel', 0.35, 0.18, x, 4.73, z);
    C(body, 'TubeCapTopBase' + n, 'SteelDark', 0.38, 0.2, x, 4.9, z);
    C(body, 'TubeNeck' + n, 'SteelDark', 0.22, 0.3, x, 5.15, z);
    [1.95, 2.95, 3.95].forEach((y, i) => C(body, 'TubeBand' + n + i, 'SteelDark', 0.35, 0.07, x, y, z));
    B(body, 'TubeStrut' + n, 'Steel', 0.14, 4.4, 0.1, x, 3.1, -1.05);
    for (const [pn, y] of [['Bot', 1.0], ['Top', 4.9]]) {
      C(body, 'Pipe' + pn + 'Out' + n, 'Steel', 0.07, 0.3, s * 2.72, y, z, 0, 0, H2);
      C(body, 'Pipe' + pn + 'Run' + n, 'Steel', 0.07, 0.66, s * 2.8, y, -1.15, H2);
    }
  }

  // ---- coolant fills (progress bars), origin at bottom of column
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    const f = G(root, 'Fill' + n, s * 2.4, 1.15, -1.45);
    TC.C(f, 'FillColumn' + n, 'Glow', 0.29, 3.6, 0, 1.8, 0);
  }

  // ---- DOOR (origin on hinge axis). zl: world z -> door-local z
  const door = G(root, 'Door', HX, BY, HZ);
  const dx = -HX, zl = (zw) => zw - HZ;
  C(door, 'DoorBase', 'SteelDark', 1.5, 0.32, dx, 0, zl(-2.08), H2);
  C(door, 'DoorPlug', 'Steel', 1.08, 0.1, dx, 0, zl(-1.87), H2);
  C(door, 'DoorPlugBoss', 'Polymer', 0.42, 0.06, dx, 0, zl(-1.8), H2);
  C(door, 'DoorRecess', 'Polymer', 1.3, 0.06, dx, 0, zl(-2.27), H2);
  ring(door, 'DoorRim', 'SteelDark', dx, 0, zl(-2.33), 1.28, 1.5, 0.18, 20, PI / 20);
  C(door, 'DoorInner', 'Steel', 1.1, 0.16, dx, 0, zl(-2.32), H2);
  C(door, 'DoorStep2', 'SteelDark', 0.78, 0.07, dx, 0, zl(-2.435), H2);
  for (let k = 0; k < 8; k++) {
    const a = PI / 8 + k * PI / 4;
    C(door, 'Bolt' + k, 'Steel', 0.11, 0.44, dx + 1.52 * cos(a), 1.52 * sin(a), zl(-2.25), 0, 0, a - H2);
  }
  C(door, 'WheelHub', 'SteelDark', 0.26, 0.33, dx, 0, zl(-2.635), H2);
  C(door, 'PortholeRing', 'Brass', 0.2, 0.06, dx, 0, zl(-2.83), H2);
  C(door, 'Porthole', 'Glass', 0.14, 0.03, dx, 0, zl(-2.87), H2);
  ring(door, 'WheelRim', 'Steel', dx, 0, zl(-2.7), 0.89, 1.01, 0.12, 16, 0);
  for (let k = 0; k < 4; k++) {
    const a = PI / 4 + k * PI / 2, x = dx + 0.95 * cos(a), y = 0.95 * sin(a);
    B(door, 'Spoke' + k, 'Steel', 0.12, 0.76, 0.1, dx + 0.58 * cos(a), 0.58 * sin(a), zl(-2.69), 0, 0, a - H2);
    C(door, 'Knob' + k, 'Rubber', 0.075, 0.2, x, y, zl(-2.86), H2);
    S(door, 'KnobCap' + k, 'SteelWorn', 0.085, x, y, zl(-2.96));
  }
  for (const [n, y] of [['Top', 1.42], ['Bot', -1.42]]) {
    B(door, 'HingeArm' + n, 'SteelDark', 1.45, 0.3, 0.33, -0.725, y, zl(-2.415));
    B(door, 'HingeArmPlate' + n, 'Steel', 1.1, 0.2, 0.04, -0.75, y, zl(-2.6));
    C(door, 'DoorKnuckle' + n, 'SteelDark', 0.19, 0.36, 0, y, 0);
  }

  // ---- TRAY (OUT position; origin at tray top centre)
  const tray = G(root, 'Tray', 0, BY - 0.45, -1.4);
  B(tray, 'TrayPlate', 'Steel', 1.4, 0.08, 2.8, 0, -0.04, 0);
  B(tray, 'TrayRailL', 'SteelDark', 0.08, 0.14, 2.8, -0.66, 0.07, 0);
  B(tray, 'TrayRailR', 'SteelDark', 0.08, 0.14, 2.8, 0.66, 0.07, 0);
  B(tray, 'TrayLip', 'Steel', 1.4, 0.2, 0.08, 0, 0.06, -1.44);
  B(tray, 'TrayLipWear', 'SteelWorn', 1.42, 0.04, 0.1, 0, 0.17, -1.44);
  [-0.75, 0.75].forEach((z, i) => {
    B(tray, 'RestBase' + i, 'SteelDark', 1.0, 0.1, 0.24, 0, 0.05, z);
    B(tray, 'RestPadL' + i, 'Rubber', 0.44, 0.09, 0.22, -0.2, 0.17, z, 0, 0, -0.45);
    B(tray, 'RestPadR' + i, 'Rubber', 0.44, 0.09, 0.22, 0.2, 0.17, z, 0, 0, 0.45);
  });

  // ---- LAMP (origin at base centre, on the roof panel)
  const lamp = G(root, 'Lamp', 0, 6.26, -1.3);
  C(lamp, 'LampBase', 'SteelDark', 0.32, 0.12, 0, 0.06, 0);
  C(lamp, 'LampCollar', 'Steel', 0.26, 0.08, 0, 0.16, 0);
  TA.C(lamp, 'LampDome', 'Glow', 0.2, 0.3, 0, 0.35, 0);
  TA.S(lamp, 'LampDomeCap', 'Glow', 0.2, 0, 0.5, 0);
  for (let k = 0; k < 4; k++) {
    const a = PI / 4 + k * PI / 2;
    B(lamp, 'LampBar' + k, 'SteelDark', 0.04, 0.54, 0.04, 0.26 * cos(a), 0.46, 0.26 * sin(a));
  }
  C(lamp, 'LampTopCap', 'SteelDark', 0.27, 0.05, 0, 0.74, 0);

  // ---- markers
  X(root, 'Bore', 0, BY, -1.9);
  X(root, 'SealRing', 0, BY, -1.9).userData.radius = 1.53;
  X(root, 'GunRest', 0, BY - 0.45 + 0.22, -1.4);
  X(root, 'GunIn', 0, BY - 0.45 + 0.22, -0.4);
  X(root, 'Hinge', HX, BY, HZ);
  X(root, 'Screen', 0, 5.65, -1.95);
  X(root, 'LampTop', 0, 6.26 + 0.765, -1.3);
  X(root, 'Prompt', 0, BY - 0.45, -2.8 - 0.5);
  return root;
}

// ---------------------------------------------------------------------------
// VIEWER SCENE (only runs in a browser page that has #vault-cell-viewer)
const VC_OPEN_DEG = 105, VC_TRAY_TRAVEL = 1.0;

function vcSweepCheck(THREE, root) {
  const door = root.getObjectByName('Door'), body = root.getObjectByName('Body');
  const keep = door.rotation.y;
  root.updateMatrixWorld(true);
  const solids = [];
  body.traverse((o) => {
    if (!o.isMesh || o.name.startsWith('HingePin')) return; // pin is the rotation axis
    o.geometry.computeBoundingBox();
    solids.push({ o, inv: o.matrixWorld.clone().invert(), box: o.geometry.boundingBox.clone().applyMatrix4(o.matrixWorld) });
  });
  const e = 0.012, v = new THREE.Vector3(), l = new THREE.Vector3(), hits = new Map();
  const inside = (s, p) => {
    l.copy(p).applyMatrix4(s.inv); const g = s.o.geometry, q = g.parameters;
    if (g.type === 'BoxGeometry') return Math.abs(l.x) < q.width / 2 - e && Math.abs(l.y) < q.height / 2 - e && Math.abs(l.z) < q.depth / 2 - e;
    if (g.type === 'CylinderGeometry') return Math.abs(l.y) < q.height / 2 - e && l.x * l.x + l.z * l.z < (q.radiusTop - e) ** 2;
    return l.length() < q.radius - e;
  };
  for (let deg = 0; deg <= VC_OPEN_DEG; deg += 3) {
    door.rotation.y = -deg * PI / 180; door.updateMatrixWorld(true);
    door.traverse((m) => {
      if (!m.isMesh) return;
      const pos = m.geometry.attributes.position;
      for (let i = 0; i < pos.count; i++) {
        v.fromBufferAttribute(pos, i).applyMatrix4(m.matrixWorld);
        for (const s of solids) {
          if (!s.box.containsPoint(v) || !inside(s, v)) continue;
          const k = m.name + ' × ' + s.o.name;
          if (!hits.has(k)) hits.set(k, deg);
        }
      }
    });
  }
  door.rotation.y = keep; root.updateMatrixWorld(true);
  return [...hits].map(([k, d]) => `${k} @${d}°`);
}

async function startVaultViewer(el) {
  const THREE = await import('three');
  const { OrbitControls } = await import('three/addons/controls/OrbitControls.js');
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(Math.min(2, window.devicePixelRatio));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  if (getComputedStyle(el).position === 'static') el.style.position = 'relative';
  if (!el.clientHeight) el.style.height = '100vh';
  el.appendChild(renderer.domElement);
  renderer.domElement.style.display = 'block';

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x0b0d10); scene.fog = new THREE.Fog(0x0b0d10, 22, 48);
  const cam = new THREE.PerspectiveCamera(48, 1, 0.1, 200);
  const controls = new OrbitControls(cam, renderer.domElement);
  controls.enableDamping = true; controls.autoRotateSpeed = 0.7;

  scene.add(new THREE.HemisphereLight(0x8a9ab0, 0x141414, 0.55));
  const key = new THREE.DirectionalLight(0xe4e9ff, 2.4); key.position.set(-6, 11, -9); key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -9, right: 9, top: 11, bottom: -3, near: 1, far: 40 });
  key.shadow.bias = -0.0004; scene.add(key);
  const rim = new THREE.DirectionalLight(0x9fb4ff, 1.3); rim.position.set(7, 6, 9); scene.add(rim);
  const fillFront = new THREE.DirectionalLight(0xffffff, 0.5); fillFront.position.set(3, 4.5, -10); scene.add(fillFront);
  const lampLight = new THREE.PointLight(0xffa030, 6, 9, 1.6); scene.add(lampLight);
  const coldL = new THREE.PointLight(0x8fe3ff, 2.5, 4, 2); coldL.position.set(-2.4, 3, -2.2); scene.add(coldL);
  const coldR = coldL.clone(); coldR.position.x = 2.4; scene.add(coldR);

  const ground = new THREE.Mesh(new THREE.PlaneGeometry(80, 80), new THREE.MeshStandardMaterial({ color: 0x16181b, roughness: 1 }));
  ground.rotation.x = -PI / 2; ground.receiveShadow = true; scene.add(ground);
  const grid = new THREE.GridHelper(40, 40, 0x3b4047, 0x262a2f); grid.position.y = 0.003; scene.add(grid);

  const vc = VaultCell(THREE); scene.add(vc);
  const block = new THREE.Mesh(new THREE.BoxGeometry(2, 5, 1), new THREE.MeshStandardMaterial({ color: 0x8b8e91, roughness: 0.85 }));
  block.name = 'PlayerScale'; block.position.set(-4.6, 2.5, -2.6); block.castShadow = block.receiveShadow = true; scene.add(block);

  const door = vc.getObjectByName('Door'), tray = vc.getObjectByName('Tray'), lamp = vc.getObjectByName('Lamp');
  const fills = ['FillL', 'FillR'].map((n) => vc.getObjectByName(n));
  const tray0 = tray.position.z;
  lampLight.position.set(0, 6.8, -1.3);
  let meshCount = 0; const groupCounts = {};
  vc.children.forEach((g) => { let n = 0; g.traverse((o) => o.isMesh && n++); if (n) groupCounts[g.name] = n; meshCount += n; });

  // state: t = 1 open (door 105°, tray out), t = 0 closed (tray in, fills half)
  let t = 1, target = 1, spin = true;
  const ss = (x) => { x = Math.min(1, Math.max(0, x)); return x * x * (3 - 2 * x); };
  const apply = () => {
    door.rotation.y = -VC_OPEN_DEG * PI / 180 * ss(t / 0.6);
    tray.position.z = tray0 + VC_TRAY_TRAVEL * (1 - ss((t - 0.6) / 0.4));
    fills.forEach((f) => (f.scale.y = 0.5 - 0.42 * t));
  };

  const views = {
    turntable: [[6.2, 4.5, -7.6], [0, 3.1, -1.6], true],
    threequarter: [[6.2, 4.5, -7.6], [0, 3.1, -1.6], false],
    front: [[0, 4.5, -10.2], [0, 3.5, -1.9], false],
    side: [[11, 4.5, -2.2], [0, 3.3, -1.4], false],
    eye: [[0, 4.5, -7.9], [0, 3.6, -1.9], false],
  };
  const setView = (k) => {
    const [p, tg, rot] = views[k]; cam.position.set(...p); controls.target.set(...tg);
    spin = rot; controls.autoRotate = rot; controls.update(); syncUI();
  };

  // UI
  const ui = document.createElement('div');
  ui.style.cssText = 'position:absolute;left:16px;top:16px;display:flex;flex-direction:column;gap:10px;font:12px/1.35 ui-monospace,Menlo,monospace;color:#c9ced4;pointer-events:none;max-width:min(420px,calc(100% - 32px))';
  el.appendChild(ui);
  const title = document.createElement('div');
  title.innerHTML = '<div style="font:600 15px/1.2 ui-monospace,Menlo,monospace;color:#f0e3b8;letter-spacing:.08em">DAWN · VAULT CELL</div>';
  const stats = document.createElement('div'); stats.style.color = '#8f969e';
  const row = () => { const r = document.createElement('div'); r.style.cssText = 'display:flex;flex-wrap:wrap;gap:6px;pointer-events:auto'; return r; };
  const btn = (label, fn) => {
    const b = document.createElement('button'); b.textContent = label; b.onclick = fn;
    b.style.cssText = 'font:inherit;padding:6px 10px;border-radius:3px;border:1px solid #3a4047;background:#16191d;color:#c9ced4;cursor:pointer';
    return b;
  };
  const r1 = row(), r2 = row();
  const bOpen = btn('Door OPEN · tray out', () => { target = 1; syncUI(); });
  const bClosed = btn('Door CLOSED · tray in', () => { target = 0; syncUI(); });
  r1.append(bOpen, bClosed);
  const vb = {};
  for (const [k, l] of [['turntable', 'Turntable'], ['threequarter', '3/4'], ['front', 'Front'], ['side', 'Side'], ['eye', 'Player eye']]) { vb[k] = btn(l, () => setView(k)); r2.append(vb[k]); }
  const sweep = document.createElement('div');
  ui.append(title, stats, r1, r2, sweep);
  let curView = 'turntable';
  function syncUI() {
    const on = (b, v) => { b.style.background = v ? '#d9b21b' : '#16191d'; b.style.color = v ? '#111' : '#c9ced4'; b.style.borderColor = v ? '#d9b21b' : '#3a4047'; };
    on(bOpen, target === 1); on(bClosed, target === 0);
    for (const k in vb) on(vb[k], views[k][0][0] === cam.position.x && views[k][0][2] === cam.position.z && views[k][2] === spin && (curView = k));
  }
  stats.innerHTML = `Parts: <b style="color:#f0e3b8">${meshCount}</b> &nbsp; ` + Object.entries(groupCounts).map(([k, n]) => `${k} ${n}`).join(' · ');
  const hits = vcSweepCheck(THREE, vc);
  sweep.innerHTML = hits.length
    ? `<span style="color:#ff9a6a">Door sweep 0–${VC_OPEN_DEG}°: ${hits.length} contacts</span><br>` + hits.slice(0, 8).join('<br>')
    : `<span style="color:#8fe3ff">Door sweep 0–${VC_OPEN_DEG}°: clear of body &amp; tubes</span>`;

  const resize = () => {
    const w = el.clientWidth || window.innerWidth, h = el.clientHeight || window.innerHeight;
    renderer.setSize(w, h); cam.aspect = w / h; cam.updateProjectionMatrix();
  };
  new ResizeObserver(resize).observe(el); resize();
  setView('turntable'); apply();

  const renderNow = () => { controls.update(); renderer.render(scene, cam); return renderer.domElement.toDataURL('image/jpeg', 0.9); };
  const clock = new THREE.Clock();
  let frames = 0, lastErr = null;
  renderer.setAnimationLoop(() => { try {
    frames++;
    const dt = Math.min(0.05, clock.getDelta());
    if (t !== target) { t += Math.sign(target - t) * dt / 1.8; if (Math.abs(target - t) < 0.01) t = target; apply(); }
    lamp.rotation.y += dt * 2.2;
    lampLight.intensity = 5 + 2 * Math.sin(lamp.rotation.y * 2);
    controls.update(); renderer.render(scene, cam);
  } catch (err) { lastErr = String(err && err.stack || err); } });

  window.__vault = {
    setOpen: (o, instant) => { target = o ? 1 : 0; if (instant) { t = target; apply(); } syncUI(); renderNow(); },
    setView: (k) => { setView(k); renderNow(); }, renderNow, hits, meshCount, groupCounts, root: vc, renderer, scene, cam,
    get frames() { return frames; }, get err() { return lastErr; },
  };
}

if (typeof document !== 'undefined') {
  const el = document.getElementById('vault-cell-viewer');
  if (el) startVaultViewer(el);
}

export const KIT = { VaultCell };
