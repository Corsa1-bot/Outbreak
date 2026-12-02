// DAWN — player model: "Operator" (primitive kit). B/C/S only, PAL slots only, R15 rig via rig().
const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  // new slots (kit 2)
  Bile: [0x9be03c, 0.45, 0], Core: [0xff5a1e, 0.4, 0], Tumor: [0xffb04a, 0.45, 0],
  Kevlar: [0x1c2433, 0.95, 0], Armor: [0x131924, 0.5, 0.1], Visor: [0x7fa3b8, 0.05, 0.2], Vein: [0x2b2232, 0.6, 0],
  // new slots (bosses kit)
  Stone: [0x5f6876, 0.95, 0], StoneDark: [0x363d48, 0.95, 0], StoneLight: [0x8892a2, 0.9, 0], Ember: [0xff7a2a, 0.5, 0],
  Void: [0xa77bff, 0.4, 0],
  // operator slots (player kit)
  Ranger: [0x3f4632, 0.95, 0], RangerDark: [0x2c3124, 0.95, 0], Coyote: [0x8a7652, 0.9, 0], Webbing: [0x4b4a3b, 0.9, 0],
  Lens: [0x2a3a2e, 0.1, 0.4], Accent: [0xc8641c, 0.6, 0],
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
// D: [w,h,d] per part. Builds 15 empty part groups in A-pose; contents are local, centred on group origin.
function rig(T, name, D) {
  const { G } = T;
  const root = G(null, name);
  const y0 = D.foot[1], y1 = y0 + D.ll[1], y2 = y1 + D.ul[1], y3 = y2 + D.lt[1], y4 = y3 + D.ut[1];
  const P = {};
  P.Head = G(root, 'Head', 0, y4 + D.head[1] / 2 + (D.neck || 0), D.headZ || 0);
  P.UpperTorso = G(root, 'UpperTorso', 0, y3 + D.ut[1] / 2, 0);
  P.LowerTorso = G(root, 'LowerTorso', 0, y2 + D.lt[1] / 2, 0);
  for (const [S, side] of [['Left', -1], ['Right', 1]]) {
    const a = D.armA, dx = side * Math.sin(a), dy = -Math.cos(a);
    const jx = side * (D.ut[0] / 2 + D.ua[0] / 2), jy = y4 - 0.05;
    const at = (t) => [jx + dx * t, jy + dy * t, 0, 0, 0, side * a];
    P[S + 'UpperArm'] = G(root, S + 'UpperArm', ...at(D.ua[1] / 2));
    P[S + 'LowerArm'] = G(root, S + 'LowerArm', ...at(D.ua[1] + D.la[1] / 2));
    P[S + 'Hand'] = G(root, S + 'Hand', ...at(D.ua[1] + D.la[1] + D.hand[1] / 2));
  }
  for (const [S, side] of [['Left', -1], ['Right', 1]]) {
    const x = side * D.legX;
    P[S + 'UpperLeg'] = G(root, S + 'UpperLeg', x, y1 + D.ul[1] / 2, 0);
    P[S + 'LowerLeg'] = G(root, S + 'LowerLeg', x, y0 + D.ll[1] / 2, 0);
    P[S + 'Foot'] = G(root, S + 'Foot', x, y0 / 2, -(D.foot[2] - D.ll[2]) / 2);
  }
  return { root, P };
}
const eyes = (T, g, x, y, z, sw, sh, r) => {
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'Left' : 'Right';
    T.B(g, n + 'EyeSocket', 'Blood', sw, sh, 0.04, s * x, y, z);
    T.S(g, n + 'Eye', 'Eye', r, s * x, y, z - 0.01);
  }
};
const WALKER_D = {
  head: [1.2, 1.2, 1.2], ut: [2, 1.6, 1], lt: [2, 0.4, 1], ua: [1, 1.2, 1], la: [1, 1.2, 1],
  hand: [1, 0.35, 1], ul: [1, 1.2, 1], ll: [1, 1.2, 1], foot: [1, 0.35, 1.2], legX: 0.52, armA: 0.28,
};

// Lean operator proportions (replaces WALKER_D for the player).
const OPERATOR_D = {
  head: [1.05, 1.15, 1.1], ut: [1.75, 1.6, 0.95], lt: [1.55, 0.45, 0.85], ua: [0.62, 1.25, 0.66], la: [0.56, 1.2, 0.6],
  hand: [0.5, 0.42, 0.42], ul: [0.74, 1.3, 0.78], ll: [0.64, 1.3, 0.7], foot: [0.68, 0.32, 1.0], legX: 0.42, armA: 0.14,
};

function Operator(THREE) {
  const T = tools(THREE);
  const { B, C, G } = T;
  const { root, P } = rig(T, 'Operator', OPERATOR_D);
  const SIDES = [['Left', -1], ['Right', 1]];
  const HP = Math.PI / 2;

  // ── HEAD ── balaclava, shemagh with eye slit, comtac cups
  const h = P.Head;
  B(h, 'Neck', 'RangerDark', 0.42, 0.2, 0.44, 0, -0.48, 0.04);
  B(h, 'Hood', 'RangerDark', 0.7, 0.62, 0.8, 0, -0.06, 0.04);
  B(h, 'EyeBand', 'Skin', 0.58, 0.15, 0.04, 0, 0.01, -0.365);
  for (const [n, s] of SIDES) {
    B(h, n + 'EyeWhite', 'Bone', 0.11, 0.045, 0.01, s * 0.14, 0, -0.388);
    B(h, n + 'Pupil', 'Hair', 0.045, 0.042, 0.01, s * 0.13, -0.003, -0.394);
    B(h, n + 'Lid', 'SkinDark', 0.13, 0.025, 0.016, s * 0.14, 0.025, -0.39);
    B(h, n + 'Brow', 'Hair', 0.14, 0.025, 0.016, s * 0.14, 0.065, -0.392, 0, 0, -s * 0.12);
  }
  B(h, 'ShemaghUpper', 'Ranger', 0.74, 0.08, 0.84, 0, -0.1, 0.02);
  B(h, 'ShemaghLower', 'Ranger', 0.76, 0.3, 0.84, 0, -0.27, 0.02);
  B(h, 'ShemaghNose', 'Ranger', 0.18, 0.1, 0.06, 0, -0.12, -0.41);
  B(h, 'ShemaghFoldA', 'Coyote', 0.78, 0.035, 0.86, 0, -0.2, 0.02, 0, 0, 0.04);
  B(h, 'ShemaghFoldB', 'Coyote', 0.78, 0.035, 0.86, 0, -0.34, 0.02, 0, 0, -0.05);
  B(h, 'ShemaghTail', 'Coyote', 0.22, 0.18, 0.04, 0.12, -0.48, -0.33, 0.25, 0, 0.1);
  B(h, 'NeckWrap', 'Ranger', 0.56, 0.14, 0.6, 0, -0.48, 0.03);
  for (const [n, s] of SIDES) {
    B(h, n + 'EarCushion', 'Webbing', 0.05, 0.28, 0.32, s * 0.375, -0.02, 0.06);
    B(h, n + 'EarCup', 'Polymer', 0.1, 0.26, 0.3, s * 0.44, -0.02, 0.06);
    B(h, n + 'EarCupCap', 'Polymer', 0.03, 0.18, 0.22, s * 0.505, -0.02, 0.06);
    B(h, n + 'EarCupArm', 'Polymer', 0.04, 0.16, 0.06, s * 0.47, 0.18, 0.06);
  }
  C(h, 'MicBoom', 'Polymer', 0.016, 0.32, -0.42, -0.17, -0.2, HP, 0, 0);

  // Helmet sub-group: high-cut, rounded crown from tapering stacks
  const hm = G(h, 'Helmet', 0, 0.3, 0);
  B(hm, 'ShellBrim', 'Ranger', 0.9, 0.14, 0.98, 0, -0.12, 0.03);
  B(hm, 'ShellMid', 'Ranger', 0.92, 0.14, 1.0, 0, 0.02, 0.03);
  B(hm, 'ShellUpper', 'Ranger', 0.84, 0.1, 0.92, 0, 0.14, 0.03);
  B(hm, 'ShellCrown', 'Ranger', 0.66, 0.07, 0.74, 0, 0.225, 0.03);
  B(hm, 'ShellTop', 'Ranger', 0.42, 0.03, 0.5, 0, 0.27, 0.03);
  B(hm, 'Nape', 'Ranger', 0.7, 0.12, 0.08, 0, -0.2, 0.5);
  B(hm, 'Brim', 'Ranger', 0.72, 0.04, 0.04, 0, -0.17, -0.47);
  B(hm, 'SeamCrown', 'Webbing', 0.03, 0.016, 0.72, 0, 0.262, 0.03);
  B(hm, 'BrimWear', 'Cloth', 0.28, 0.015, 0.045, 0.12, -0.15, -0.47);
  for (const [n, s] of SIDES) {
    B(hm, n + 'Rail', 'Polymer', 0.05, 0.08, 0.6, s * 0.475, 0, 0.05);
    C(hm, n + 'RailBolt', 'SteelDark', 0.022, 0.03, s * 0.505, 0, -0.18, 0, 0, HP);
    B(hm, n + 'Bungee', 'Polymer', 0.02, 0.02, 0.55, s * 0.4, 0.2, 0.05);
    B(hm, n + 'GoggleStrap', 'Webbing', 0.025, 0.05, 0.86, s * 0.43, 0.12, 0.03);
    B(hm, n + 'Lens', 'Lens', 0.26, 0.085, 0.03, s * 0.16, 0.11, -0.505);
    B(hm, n + 'ChinStrap', 'Webbing', 0.025, 0.46, 0.05, s * 0.395, -0.42, -0.18);
    B(hm, n + 'StrapBuckle', 'Polymer', 0.04, 0.07, 0.07, s * 0.4, -0.5, -0.18);
  }
  B(hm, 'CounterweightPouch', 'Coyote', 0.36, 0.18, 0.08, 0, -0.02, 0.57);
  B(hm, 'CounterweightLid', 'Webbing', 0.38, 0.04, 0.09, 0, 0.085, 0.57);
  B(hm, 'NVGMount', 'Polymer', 0.2, 0.12, 0.06, 0, -0.07, -0.5);
  B(hm, 'NVGSocket', 'SteelDark', 0.1, 0.06, 0.04, 0, -0.09, -0.545);
  B(hm, 'GoggleFrame', 'Polymer', 0.66, 0.13, 0.07, 0, 0.11, -0.465);
  B(hm, 'GoggleBridge', 'Polymer', 0.07, 0.06, 0.03, 0, 0.095, -0.505);
  B(hm, 'GoggleStrapBack', 'Webbing', 0.86, 0.05, 0.025, 0, 0.12, 0.5);
  B(hm, 'ChinCup', 'Webbing', 0.3, 0.07, 0.05, 0, -0.66, -0.42);
  B(hm, 'ChinStrapUnder', 'Webbing', 0.8, 0.03, 0.26, 0, -0.735, -0.29);

  // ── UPPER TORSO ── combat shirt, plate carrier proud ~0.08, assault pack
  const u = P.UpperTorso;
  B(u, 'ChestUpper', 'Ranger', 1.5, 0.7, 0.66, 0, 0.35, 0);
  B(u, 'Yoke', 'Ranger', 1.72, 0.3, 0.62, 0, 0.6, 0);
  B(u, 'Waist', 'Ranger', 1.3, 0.85, 0.6, 0, -0.37, 0);
  B(u, 'MockCollar', 'Ranger', 0.62, 0.14, 0.64, 0, 0.8, 0.03);
  B(u, 'ZipperCollar', 'Polymer', 0.04, 0.14, 0.02, 0, 0.8, -0.3);
  B(u, 'ZipPull', 'Steel', 0.03, 0.05, 0.015, 0.02, 0.77, -0.312);
  B(u, 'ZipperChest', 'Polymer', 0.04, 0.13, 0.015, 0, 0.635, -0.337);
  for (const [n, s] of SIDES) B(u, n + 'ChestFold', 'RangerDark', 0.16, 0.018, 0.012, s * 0.13, 0.64, -0.336, 0, 0, s * 0.2);
  B(u, 'FrontPlateBag', 'Coyote', 1.1, 0.95, 0.1, 0, 0.02, -0.38);
  B(u, 'FrontPlateTop', 'Coyote', 0.9, 0.08, 0.09, 0, 0.53, -0.375);
  B(u, 'BackPlateBag', 'Coyote', 1.1, 1.0, 0.1, 0, 0.02, 0.38);
  B(u, 'BackPlateTop', 'Coyote', 0.9, 0.08, 0.09, 0, 0.56, 0.375);
  B(u, 'PlateWearTop', 'Bone', 0.36, 0.015, 0.095, 0.15, 0.57, -0.375);
  B(u, 'PlateWearSide', 'Bone', 0.015, 0.3, 0.105, -0.55, -0.25, -0.38);
  for (const [n, s] of SIDES) {
    B(u, n + 'Cummerbund', 'Coyote', 0.08, 0.44, 0.86, s * 0.69, -0.25, 0);
    B(u, n + 'CummerbundWebHi', 'Webbing', 0.015, 0.035, 0.76, s * 0.735, -0.14, 0);
    B(u, n + 'CummerbundWebLo', 'Webbing', 0.015, 0.035, 0.76, s * 0.735, -0.33, 0);
    B(u, n + 'ShoulderStrap', 'Coyote', 0.26, 0.06, 0.66, s * 0.45, 0.78, 0);
    B(u, n + 'ShoulderPad', 'Webbing', 0.24, 0.05, 0.4, s * 0.45, 0.83, 0);
    B(u, n + 'StrapFront', 'Coyote', 0.24, 0.26, 0.07, s * 0.45, 0.64, -0.365);
    B(u, n + 'StrapBack', 'Coyote', 0.24, 0.26, 0.07, s * 0.45, 0.64, 0.365);
  }
  [-0.34, 0, 0.34].forEach((x, i) => {
    B(u, 'MagPouch' + (i + 1), 'Coyote', 0.3, 0.36, 0.15, x, -0.24, -0.505);
    B(u, 'Mag' + (i + 1), 'Polymer', 0.2, 0.18, 0.09, x, 0, -0.505);
    B(u, 'MagBungee' + (i + 1), 'Polymer', 0.025, 0.025, 0.13, x, 0.1, -0.505);
  });
  B(u, 'AdminPouch', 'Coyote', 0.5, 0.24, 0.07, 0, 0.25, -0.465);
  B(u, 'AdminFlap', 'Webbing', 0.52, 0.08, 0.08, 0, 0.34, -0.47);
  B(u, 'AdminPatch', 'RangerDark', 0.22, 0.1, 0.01, 0, 0.22, -0.505);
  B(u, 'Radio', 'Polymer', 0.16, 0.28, 0.1, -0.45, 0.62, -0.45);
  B(u, 'RadioPouch', 'Coyote', 0.18, 0.12, 0.11, -0.45, 0.53, -0.45);
  C(u, 'RadioKnob', 'SteelDark', 0.025, 0.05, -0.5, 0.785, -0.45);
  C(u, 'RadioAntennaBase', 'Polymer', 0.025, 0.04, -0.4, 0.78, -0.45);
  C(u, 'RadioAntenna', 'Polymer', 0.014, 0.2, -0.41, 0.9, -0.45, 0, 0, 0.08);
  B(u, 'TQPouch', 'Coyote', 0.16, 0.26, 0.11, 0.42, 0.24, -0.485);
  B(u, 'Tourniquet', 'Polymer', 0.12, 0.08, 0.08, 0.42, 0.41, -0.485);
  C(u, 'TQWindlass', 'Polymer', 0.022, 0.16, 0.42, 0.455, -0.485, 0, 0, HP);
  B(u, 'AssaultPack', 'Coyote', 0.92, 0.9, 0.16, 0, 0, 0.51);
  B(u, 'PackTop', 'Coyote', 0.86, 0.09, 0.14, 0, 0.49, 0.5);
  B(u, 'PackHandle', 'Webbing', 0.24, 0.05, 0.05, 0, 0.56, 0.48);
  [0.2, 0.02, -0.16].forEach((y, i) => B(u, 'PackMolle' + (i + 1), 'Webbing', 0.86, 0.03, 0.02, 0, y, 0.595));
  B(u, 'PackWear', 'Bone', 0.015, 0.36, 0.165, 0.46, -0.1, 0.51);

  // ── LOWER TORSO ── battle belt
  const l = P.LowerTorso;
  B(l, 'Hips', 'RangerDark', 1.44, 0.45, 0.68, 0, 0, 0);
  B(l, 'BattleBelt', 'Webbing', 1.5, 0.16, 0.78, 0, 0.08, 0);
  B(l, 'Buckle', 'Polymer', 0.2, 0.12, 0.04, 0, 0.08, -0.41);
  B(l, 'BuckleBar', 'SteelDark', 0.12, 0.022, 0.02, 0, 0.08, -0.435);
  B(l, 'PistolMagPouch', 'Coyote', 0.12, 0.2, 0.1, 0.42, 0.02, -0.44);
  B(l, 'UtilityPouch', 'Coyote', 0.2, 0.18, 0.1, -0.42, 0.03, -0.44);
  B(l, 'DumpPouch', 'RangerDark', 0.3, 0.24, 0.12, -0.45, -0.02, 0.45);
  C(l, 'DumpPouchRoll', 'Ranger', 0.06, 0.32, -0.45, 0.13, 0.45, 0, 0, HP);
  B(l, 'Holster', 'Polymer', 0.1, 0.36, 0.26, 0.8, -0.12, 0.04);
  B(l, 'HolsterHood', 'Polymer', 0.12, 0.06, 0.28, 0.8, 0.09, 0.04);
  B(l, 'PistolGrip', 'SteelDark', 0.08, 0.16, 0.09, 0.8, 0.18, 0.14, -0.25, 0, 0);

  // ── ARMS ── local +y toward shoulder, outward = s·x, forward = -z
  for (const [n, s] of SIDES) {
    const ua = P[n + 'UpperArm'];
    B(ua, n + 'Deltoid', 'Ranger', 0.62, 0.36, 0.66, 0, 0.44, 0);
    B(ua, n + 'Bicep', 'Ranger', 0.58, 0.5, 0.62, 0, 0.02, 0);
    B(ua, n + 'UpperArmLow', 'Ranger', 0.52, 0.4, 0.56, 0, -0.42, 0);
    B(ua, n + 'SleeveFold', 'RangerDark', 0.6, 0.025, 0.64, 0, -0.22, 0);
    B(ua, n + 'ShoulderPocket', 'Ranger', 0.03, 0.36, 0.36, s * 0.305, 0.06, 0);
    B(ua, n + 'PocketFlap', 'RangerDark', 0.05, 0.08, 0.38, s * 0.31, 0.25, 0);
    if (s < 0) B(ua, n + 'IRPatch', 'Accent', 0.015, 0.12, 0.2, s * 0.33, 0.07, 0);
    else B(ua, n + 'VelcroPatch', 'RangerDark', 0.015, 0.12, 0.2, s * 0.33, 0.07, 0);
    B(ua, n + 'ElbowCrease', 'RangerDark', 0.3, 0.022, 0.012, 0, -0.5, -0.285, 0, 0, s * 0.15);

    const la = P[n + 'LowerArm'];
    B(la, n + 'Elbow', 'Ranger', 0.5, 0.26, 0.54, 0, 0.47, 0);
    B(la, n + 'ElbowStrap', 'Webbing', 0.54, 0.05, 0.58, 0, 0.45, 0);
    B(la, n + 'ElbowPad', 'Polymer', 0.36, 0.26, 0.08, 0, 0.45, 0.29);
    B(la, n + 'ElbowPadCap', 'Polymer', 0.24, 0.16, 0.04, 0, 0.46, 0.345);
    B(la, n + 'ElbowPadWear', 'Cloth', 0.24, 0.012, 0.085, 0, 0.58, 0.29);
    B(la, n + 'ForearmUpper', 'Ranger', 0.52, 0.42, 0.56, 0, 0.13, 0);
    B(la, n + 'ForearmLower', 'Ranger', 0.46, 0.36, 0.5, 0, -0.26, 0);
    B(la, n + 'ForearmCrease', 'RangerDark', 0.012, 0.025, 0.32, s * 0.262, 0.05, 0, 0.2, 0, 0);
    B(la, n + 'RolledCuff', 'Ranger', 0.5, 0.14, 0.54, 0, -0.5, 0);
    B(la, n + 'CuffFold', 'RangerDark', 0.52, 0.02, 0.56, 0, -0.47, 0);

    const hd = P[n + 'Hand'];
    B(hd, n + 'WristStrap', 'Webbing', 0.34, 0.08, 0.36, 0, 0.15, 0);
    B(hd, n + 'WristTab', 'Polymer', 0.04, 0.07, 0.12, s * 0.18, 0.15, 0.08);
    B(hd, n + 'GlovePalm', 'Glove', 0.26, 0.2, 0.36, -s * 0.02, 0, 0);
    B(hd, n + 'GloveBack', 'Ranger', 0.06, 0.2, 0.34, s * 0.14, 0, 0);
    B(hd, n + 'GloveBackPad', 'RangerDark', 0.04, 0.12, 0.22, s * 0.19, 0.03, 0.02);
    B(hd, n + 'FingersFront', 'Ranger', 0.24, 0.12, 0.17, 0, -0.15, -0.09);
    B(hd, n + 'FingersBack', 'Ranger', 0.24, 0.12, 0.16, 0, -0.14, 0.09);
    B(hd, n + 'KnuckleGuard', 'Polymer', 0.06, 0.06, 0.3, s * 0.15, -0.08, 0);
    B(hd, n + 'TipsFront', 'Leather', 0.25, 0.04, 0.175, 0, -0.195, -0.09);
    B(hd, n + 'TipsBack', 'Leather', 0.25, 0.04, 0.165, 0, -0.185, 0.09);
    B(hd, n + 'Thumb', 'Glove', 0.1, 0.16, 0.09, -s * 0.06, -0.04, -0.19);
  }

  // ── LEGS ── tapered cargo trousers, knee pads, chunky boots
  for (const [n, s] of SIDES) {
    const ul = P[n + 'UpperLeg'];
    const zc = s > 0 ? 0.14 : 0;
    B(ul, n + 'HipBlock', 'RangerDark', 0.74, 0.42, 0.76, 0, 0.44, 0);
    B(ul, n + 'Thigh', 'RangerDark', 0.68, 0.5, 0.7, 0, 0, 0);
    B(ul, n + 'ThighLow', 'RangerDark', 0.6, 0.42, 0.62, 0, -0.44, 0);
    B(ul, n + 'ThighFold', 'RangerDark', 0.64, 0.02, 0.66, 0, -0.24, 0);
    B(ul, n + 'HipCrease', 'RangerDark', 0.3, 0.02, 0.012, s * 0.05, 0.3, -0.386, 0, 0, s * 0.25);
    B(ul, n + 'CargoPocket', 'RangerDark', 0.05, 0.4, 0.38, s * 0.355, 0, zc);
    B(ul, n + 'CargoFlap', 'RangerDark', 0.065, 0.09, 0.42, s * 0.36, 0.22, zc);
    B(ul, n + 'CargoPleat', 'Webbing', 0.055, 0.34, 0.02, s * 0.36, -0.02, zc);
    if (s > 0) {
      B(ul, 'DropLegHanger', 'Webbing', 0.03, 0.36, 0.06, 0.385, 0.25, -0.14);
      B(ul, 'DropLegStrapHi', 'Webbing', 0.7, 0.05, 0.72, 0, -0.08, 0);
      B(ul, 'DropLegStrapLo', 'Webbing', 0.62, 0.05, 0.64, 0, -0.32, 0);
      B(ul, 'DropLegPouch', 'Coyote', 0.12, 0.32, 0.26, 0.41, -0.2, -0.14);
      B(ul, 'DropLegFlap', 'Webbing', 0.13, 0.07, 0.27, 0.415, -0.05, -0.14);
    }

    const ll = P[n + 'LowerLeg'];
    B(ll, n + 'Knee', 'RangerDark', 0.62, 0.3, 0.68, 0, 0.5, 0);
    B(ll, n + 'KneeStrapHi', 'Webbing', 0.66, 0.045, 0.7, 0, 0.56, 0);
    B(ll, n + 'KneeStrapLo', 'Webbing', 0.66, 0.045, 0.7, 0, 0.4, 0);
    B(ll, n + 'KneePad', 'Polymer', 0.38, 0.32, 0.08, 0, 0.48, -0.37);
    B(ll, n + 'KneeCap', 'Polymer', 0.26, 0.2, 0.04, 0, 0.5, -0.43);
    B(ll, n + 'KneeWear', 'Cloth', 0.22, 0.012, 0.045, 0, 0.6, -0.43);
    B(ll, n + 'KneeMud', 'Leather', 0.28, 0.08, 0.01, -s * 0.03, 0.37, -0.415);
    B(ll, n + 'Shin', 'RangerDark', 0.56, 0.42, 0.6, 0, 0.14, 0);
    B(ll, n + 'Blousing', 'RangerDark', 0.6, 0.08, 0.64, 0, -0.1, 0);
    B(ll, n + 'BootCollar', 'Leather', 0.6, 0.05, 0.64, 0, -0.16, 0);
    B(ll, n + 'BootUpper', 'Coyote', 0.58, 0.5, 0.62, 0, -0.4, 0);
    B(ll, n + 'BootTongue', 'Leather', 0.18, 0.36, 0.02, 0, -0.4, -0.315);
    B(ll, n + 'BootLaceHi', 'Polymer', 0.24, 0.018, 0.02, 0, -0.3, -0.322);
    B(ll, n + 'BootLaceLo', 'Polymer', 0.24, 0.018, 0.02, 0, -0.44, -0.322);
    B(ll, n + 'BootMud', 'Leather', 0.6, 0.05, 0.64, 0, -0.6, 0);

    const ft = P[n + 'Foot'];
    B(ft, n + 'Sole', 'Polymer', 0.68, 0.12, 1.0, 0, -0.1, 0);
    B(ft, n + 'SoleMud', 'Leather', 0.69, 0.03, 1.01, 0, -0.05, 0);
    B(ft, n + 'BootFoot', 'Coyote', 0.6, 0.2, 0.9, 0, 0.06, 0.02);
    B(ft, n + 'ToeCap', 'Leather', 0.62, 0.15, 0.18, 0, 0.035, -0.4);
    B(ft, n + 'ToeTip', 'Leather', 0.5, 0.1, 0.04, 0, 0.02, -0.5);
    B(ft, n + 'HeelCounter', 'Leather', 0.62, 0.18, 0.14, 0, 0.05, 0.42);
    B(ft, n + 'InstepTongue', 'Leather', 0.2, 0.02, 0.16, 0, 0.165, -0.24);
    B(ft, n + 'InstepLaceA', 'Polymer', 0.24, 0.018, 0.025, 0, 0.175, -0.2);
    B(ft, n + 'InstepLaceB', 'Polymer', 0.24, 0.018, 0.025, 0, 0.175, -0.28);
    B(ft, n + 'SideMud', 'Leather', 0.01, 0.06, 0.36, s * 0.302, 0, 0.12);
  }

  return root;
}

export const KIT = { Operator };
