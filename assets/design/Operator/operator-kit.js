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

// WALKER_D tuned within ±10%: slightly shorter segments, less A-pose (upright soldier, not a shambler).
const OPERATOR_D = {
  ...WALKER_D,
  head: [1.15, 1.08, 1.15], ut: [2, 1.45, 1], ua: [1, 1.08, 1], la: [1, 1.08, 1], hand: [0.95, 0.35, 1],
  ul: [1, 1.08, 1], ll: [1, 1.08, 1], foot: [1, 0.32, 1.15], armA: 0.26,
};

function Operator(THREE) {
  const T = tools(THREE);
  const { B, C, G } = T;
  const { root, P } = rig(T, 'Operator', OPERATOR_D);
  const SIDES = [['Left', -1], ['Right', 1]];
  const HP = Math.PI / 2;

  // ── HEAD ── balaclava hood, shemagh to the nose, tired eyes
  const h = P.Head;
  B(h, 'Hood', 'RangerDark', 0.84, 0.78, 0.84, 0, -0.05, 0.03);
  B(h, 'Face', 'Skin', 0.62, 0.3, 0.08, 0, 0.04, -0.4);
  B(h, 'NoseBridge', 'Skin', 0.08, 0.07, 0.04, 0, -0.04, -0.455);
  for (const [n, s] of SIDES) {
    B(h, n + 'EyeWhite', 'Bone', 0.13, 0.055, 0.012, s * 0.16, 0.04, -0.445);
    B(h, n + 'Pupil', 'Hair', 0.055, 0.05, 0.012, s * 0.15, 0.035, -0.452);
    B(h, n + 'Lid', 'SkinDark', 0.15, 0.03, 0.02, s * 0.16, 0.07, -0.45);
    B(h, n + 'EyeBag', 'SkinDark', 0.13, 0.022, 0.012, s * 0.16, 0, -0.447);
    B(h, n + 'Brow', 'Hair', 0.16, 0.03, 0.02, s * 0.16, 0.11, -0.452, 0, 0, -s * 0.12);
  }
  B(h, 'Shemagh', 'Ranger', 0.9, 0.4, 0.92, 0, -0.27, 0);
  B(h, 'ShemaghNose', 'Ranger', 0.36, 0.12, 0.06, 0, -0.12, -0.48);
  B(h, 'ShemaghFoldUpper', 'Coyote', 0.92, 0.05, 0.94, 0, -0.17, 0, 0, 0, 0.04);
  B(h, 'ShemaghFoldLower', 'Coyote', 0.92, 0.045, 0.94, 0, -0.34, 0, 0, 0, -0.05);
  B(h, 'ShemaghTail', 'Coyote', 0.26, 0.2, 0.05, 0.14, -0.5, -0.42, 0.25, 0, 0.1);
  B(h, 'NeckWrap', 'Ranger', 0.72, 0.16, 0.72, 0, -0.49, 0.02);

  // Helmet sub-group (high-cut, cloth cover)
  const hm = G(h, 'Helmet', 0, 0.33, 0);
  B(hm, 'Shell', 'Ranger', 1.0, 0.34, 1.02, 0, 0, 0.02);
  B(hm, 'Crown', 'Ranger', 0.78, 0.1, 0.82, 0, 0.2, 0.03);
  B(hm, 'Brim', 'Ranger', 0.8, 0.05, 0.05, 0, -0.15, -0.5);
  B(hm, 'Nape', 'Ranger', 0.82, 0.16, 0.08, 0, -0.2, 0.52);
  B(hm, 'SeamTop', 'Webbing', 0.035, 0.02, 0.84, 0, 0.255, 0.03);
  B(hm, 'BrimWear', 'Cloth', 0.32, 0.02, 0.055, 0.12, -0.125, -0.5);
  for (const [n, s] of SIDES) {
    B(hm, n + 'Seam', 'Webbing', 0.02, 0.3, 0.035, s * 0.505, 0, -0.15);
    B(hm, n + 'Rail', 'Polymer', 0.05, 0.08, 0.66, s * 0.525, -0.06, 0.04);
    C(hm, n + 'RailBolt', 'SteelDark', 0.025, 0.03, s * 0.555, -0.06, -0.2, 0, 0, HP);
    B(hm, n + 'Bungee', 'Polymer', 0.025, 0.025, 0.62, s * 0.44, 0.18, 0.05);
    B(hm, n + 'GoggleStrap', 'Webbing', 0.03, 0.06, 0.94, s * 0.51, 0.12, 0.02);
    B(hm, n + 'Lens', 'Lens', 0.29, 0.1, 0.03, s * 0.18, 0.09, -0.575);
    B(hm, n + 'ChinStrap', 'Webbing', 0.03, 0.58, 0.06, s * 0.46, -0.44, -0.1);
    B(hm, n + 'StrapBuckle', 'Polymer', 0.05, 0.08, 0.08, s * 0.47, -0.4, -0.1);
  }
  B(hm, 'CounterweightPouch', 'Coyote', 0.42, 0.22, 0.12, 0, -0.05, 0.59);
  B(hm, 'CounterweightLid', 'Webbing', 0.44, 0.05, 0.13, 0, 0.06, 0.59);
  B(hm, 'ShroudMount', 'Polymer', 0.22, 0.13, 0.06, 0, -0.08, -0.53);
  B(hm, 'ShroudSocket', 'SteelDark', 0.12, 0.07, 0.04, 0, -0.09, -0.575);
  B(hm, 'GoggleFrame', 'Polymer', 0.74, 0.15, 0.08, 0, 0.09, -0.53);
  B(hm, 'GoggleBridge', 'Polymer', 0.08, 0.07, 0.03, 0, 0.075, -0.575);
  B(hm, 'GoggleStrapBack', 'Webbing', 1.04, 0.06, 0.03, 0, 0.12, 0.535);
  B(hm, 'ChinCup', 'Webbing', 0.34, 0.08, 0.06, 0, -0.76, -0.49);
  B(hm, 'ChinStrapUnder', 'Webbing', 0.93, 0.035, 0.42, 0, -0.8, -0.27);

  // ── UPPER TORSO ── combat shirt + plate carrier + assault pack
  const u = P.UpperTorso;
  B(u, 'Chest', 'Ranger', 1.84, 1.45, 0.7, 0, 0, 0);
  B(u, 'Yoke', 'Ranger', 1.98, 0.34, 0.72, 0, 0.555, 0);
  B(u, 'MockCollar', 'Ranger', 0.84, 0.14, 0.74, 0, 0.79, 0.02);
  B(u, 'ZipperChest', 'Polymer', 0.045, 0.23, 0.02, 0, 0.615, -0.36);
  B(u, 'ZipperCollar', 'Polymer', 0.045, 0.14, 0.02, 0, 0.79, -0.36);
  B(u, 'ZipPull', 'Steel', 0.035, 0.06, 0.02, 0.025, 0.83, -0.375);
  for (const [n, s] of SIDES) B(u, n + 'ChestFold', 'RangerDark', 0.2, 0.02, 0.015, s * 0.17, 0.62, -0.35, 0, 0, s * 0.2);
  B(u, 'FrontPlateBag', 'Coyote', 1.36, 1.05, 0.12, 0, -0.02, -0.41);
  B(u, 'BackPlateBag', 'Coyote', 1.36, 1.1, 0.12, 0, 0, 0.41);
  B(u, 'PlateBagWearTop', 'Bone', 0.5, 0.02, 0.125, 0.25, 0.5, -0.41);
  B(u, 'PlateBagWearSide', 'Bone', 0.02, 0.3, 0.125, -0.68, -0.3, -0.41);
  for (const [n, s] of SIDES) {
    B(u, n + 'Cummerbund', 'Coyote', 0.12, 0.62, 0.9, s * 0.95, -0.33, 0);
    B(u, n + 'CummerbundWebHi', 'Webbing', 0.02, 0.04, 0.8, s * 1.015, -0.2, 0);
    B(u, n + 'CummerbundWebLo', 'Webbing', 0.02, 0.04, 0.8, s * 1.015, -0.42, 0);
    B(u, n + 'ShoulderStrap', 'Coyote', 0.32, 0.08, 0.84, s * 0.5, 0.765, 0);
    B(u, n + 'ShoulderPad', 'Webbing', 0.3, 0.06, 0.46, s * 0.5, 0.83, 0);
    B(u, n + 'StrapFront', 'Coyote', 0.3, 0.3, 0.07, s * 0.5, 0.65, -0.39);
    B(u, n + 'StrapBack', 'Coyote', 0.3, 0.3, 0.07, s * 0.5, 0.65, 0.39);
  }
  [-0.4, 0, 0.4].forEach((x, i) => {
    B(u, 'MagPouch' + (i + 1), 'Coyote', 0.34, 0.38, 0.16, x, -0.33, -0.55);
    B(u, 'Mag' + (i + 1), 'Polymer', 0.24, 0.2, 0.1, x, -0.06, -0.55);
    B(u, 'MagBungee' + (i + 1), 'Polymer', 0.03, 0.03, 0.14, x, 0.05, -0.55);
  });
  B(u, 'AdminPouch', 'Coyote', 0.56, 0.26, 0.07, 0, 0.25, -0.505);
  B(u, 'AdminFlap', 'Webbing', 0.58, 0.08, 0.08, 0, 0.35, -0.51);
  B(u, 'AdminPatch', 'RangerDark', 0.26, 0.11, 0.01, 0, 0.22, -0.545);
  B(u, 'TQPouch', 'Coyote', 0.18, 0.3, 0.12, 0.52, 0.24, -0.53);
  B(u, 'Tourniquet', 'Polymer', 0.13, 0.09, 0.09, 0.52, 0.43, -0.53);
  C(u, 'TQWindlass', 'Polymer', 0.025, 0.18, 0.52, 0.48, -0.53, 0, 0, HP);
  B(u, 'Radio', 'Polymer', 0.2, 0.32, 0.11, -0.5, 0.62, -0.48);
  B(u, 'RadioPouch', 'Coyote', 0.22, 0.14, 0.12, -0.5, 0.52, -0.48);
  C(u, 'RadioKnob', 'SteelDark', 0.03, 0.05, -0.56, 0.805, -0.48);
  C(u, 'RadioAntennaBase', 'Polymer', 0.03, 0.04, -0.44, 0.8, -0.48);
  C(u, 'RadioAntenna', 'Polymer', 0.016, 0.22, -0.45, 0.92, -0.48, 0, 0, 0.1);
  C(u, 'HydroTubeTop', 'Polymer', 0.025, 0.84, 0.32, 0.83, 0, HP, 0, 0);
  C(u, 'HydroTubeFront', 'Polymer', 0.025, 0.3, 0.32, 0.66, -0.4);
  B(u, 'AssaultPack', 'Coyote', 1.06, 0.96, 0.16, 0, -0.02, 0.55);
  B(u, 'PackTop', 'Coyote', 0.98, 0.1, 0.14, 0, 0.5, 0.54);
  B(u, 'PackHandle', 'Webbing', 0.26, 0.05, 0.05, 0, 0.58, 0.5);
  [0.22, 0.02, -0.18].forEach((y, i) => B(u, 'PackMolle' + (i + 1), 'Webbing', 0.98, 0.035, 0.02, 0, y, 0.635));
  B(u, 'PackWear', 'Bone', 0.02, 0.4, 0.165, 0.53, -0.1, 0.55);

  // ── LOWER TORSO ── battle belt
  const l = P.LowerTorso;
  B(l, 'Hips', 'RangerDark', 1.8, 0.4, 0.82, 0, 0, 0);
  B(l, 'BattleBelt', 'Webbing', 1.92, 0.18, 0.9, 0, 0.06, 0);
  B(l, 'Buckle', 'Polymer', 0.24, 0.13, 0.05, 0, 0.06, -0.47);
  B(l, 'BuckleBar', 'SteelDark', 0.14, 0.025, 0.02, 0, 0.06, -0.5);
  B(l, 'PistolMagPouch', 'Coyote', 0.14, 0.22, 0.12, 0.5, 0, -0.51);
  B(l, 'UtilityPouch', 'Coyote', 0.22, 0.2, 0.12, -0.5, 0, -0.51);
  B(l, 'DumpPouch', 'RangerDark', 0.36, 0.28, 0.15, -0.6, -0.06, 0.53);
  C(l, 'DumpPouchRoll', 'Ranger', 0.075, 0.38, -0.6, 0.11, 0.53, 0, 0, HP);
  B(l, 'Holster', 'Polymer', 0.13, 0.42, 0.3, 1.02, -0.16, 0.02);
  B(l, 'HolsterHood', 'Polymer', 0.15, 0.07, 0.32, 1.02, 0.09, 0.02);
  B(l, 'PistolGrip', 'SteelDark', 0.1, 0.18, 0.11, 1.02, 0.2, 0.14, -0.25, 0, 0);

  // ── ARMS ── (local +y toward shoulder, outward = s·x)
  for (const [n, s] of SIDES) {
    const ua = P[n + 'UpperArm'];
    B(ua, n + 'UpperSleeve', 'Ranger', 0.88, 1.08, 0.84, 0, 0, 0);
    B(ua, n + 'ShoulderPocket', 'Ranger', 0.05, 0.4, 0.44, s * 0.46, 0.12, 0);
    B(ua, n + 'PocketFlap', 'RangerDark', 0.07, 0.1, 0.46, s * 0.47, 0.34, 0);
    if (s < 0) B(ua, n + 'IRPatch', 'Accent', 0.02, 0.13, 0.22, s * 0.495, 0.14, 0);
    else B(ua, n + 'VelcroPatch', 'RangerDark', 0.02, 0.14, 0.26, s * 0.495, 0.14, 0);
    B(ua, n + 'SleeveCrease', 'RangerDark', 0.4, 0.03, 0.012, 0, -0.38, -0.425, 0, 0, s * 0.15);

    const la = P[n + 'LowerArm'];
    B(la, n + 'Forearm', 'Ranger', 0.78, 1.08, 0.78, 0, 0, 0);
    B(la, n + 'ElbowStrap', 'Webbing', 0.82, 0.06, 0.82, 0, 0.33, 0);
    B(la, n + 'ElbowPad', 'Polymer', 0.48, 0.34, 0.1, 0, 0.33, 0.435);
    B(la, n + 'ElbowPadWear', 'Cloth', 0.34, 0.014, 0.104, 0, 0.5, 0.435);
    B(la, n + 'ForearmCrease', 'RangerDark', 0.012, 0.03, 0.4, s * 0.39, -0.1, 0, 0.2, 0, 0);
    B(la, n + 'RolledCuff', 'Ranger', 0.86, 0.16, 0.86, 0, -0.45, 0);
    B(la, n + 'CuffFold', 'RangerDark', 0.88, 0.025, 0.88, 0, -0.43, 0);

    const hd = P[n + 'Hand'];
    B(hd, n + 'GlovePalm', 'Glove', 0.6, 0.32, 0.82, -s * 0.04, 0, 0);
    B(hd, n + 'GloveBack', 'Ranger', 0.1, 0.3, 0.76, s * 0.31, 0.01, 0);
    B(hd, n + 'GloveBackPanel', 'RangerDark', 0.05, 0.18, 0.46, s * 0.385, 0.05, 0.06);
    B(hd, n + 'KnuckleGuard', 'Polymer', 0.08, 0.1, 0.62, s * 0.37, -0.1, -0.01);
    B(hd, n + 'Fingertips', 'Leather', 0.62, 0.05, 0.8, 0, -0.155, 0);
    B(hd, n + 'Thumb', 'Glove', 0.16, 0.2, 0.16, -s * 0.16, 0, -0.42);
    B(hd, n + 'WristStrap', 'Webbing', 0.68, 0.07, 0.86, 0, 0.135, 0);
    B(hd, n + 'WristTab', 'Polymer', 0.05, 0.09, 0.2, s * 0.36, 0.135, 0.12);
  }

  // ── LEGS ── cargo trousers, knee pads, boots
  for (const [n, s] of SIDES) {
    const ul = P[n + 'UpperLeg'];
    const zc = s > 0 ? 0.2 : 0.02;
    B(ul, n + 'Thigh', 'RangerDark', 0.9, 1.08, 0.9, 0, 0, 0);
    B(ul, n + 'CargoPocket', 'RangerDark', 0.06, 0.42, 0.42, s * 0.47, -0.04, zc);
    B(ul, n + 'CargoFlap', 'RangerDark', 0.08, 0.1, 0.46, s * 0.48, 0.19, zc);
    B(ul, n + 'CargoPleat', 'Webbing', 0.065, 0.36, 0.02, s * 0.475, -0.07, zc);
    B(ul, n + 'HipCrease', 'RangerDark', 0.36, 0.025, 0.015, s * 0.05, 0.32, -0.455, 0, 0, s * 0.25);
    if (s > 0) {
      B(ul, 'DropLegHanger', 'Webbing', 0.04, 0.5, 0.08, 0.5, 0.24, -0.14);
      B(ul, 'DropLegStrapHi', 'Webbing', 0.94, 0.06, 0.94, 0, -0.12, 0);
      B(ul, 'DropLegStrapLo', 'Webbing', 0.94, 0.06, 0.94, 0, -0.36, 0);
      B(ul, 'DropLegPouch', 'Coyote', 0.16, 0.36, 0.32, 0.55, -0.22, -0.14);
      B(ul, 'DropLegFlap', 'Webbing', 0.17, 0.08, 0.33, 0.555, -0.06, -0.14);
    }

    const ll = P[n + 'LowerLeg'];
    B(ll, n + 'Shin', 'RangerDark', 0.86, 1.08, 0.86, 0, 0, 0);
    B(ll, n + 'KneeStrapHi', 'Webbing', 0.9, 0.06, 0.9, 0, 0.42, 0);
    B(ll, n + 'KneeStrapLo', 'Webbing', 0.9, 0.06, 0.9, 0, 0.2, 0);
    B(ll, n + 'KneePad', 'Polymer', 0.5, 0.4, 0.11, 0, 0.3, -0.48);
    B(ll, n + 'KneeCap', 'Polymer', 0.34, 0.24, 0.05, 0, 0.33, -0.55);
    B(ll, n + 'KneeWear', 'Cloth', 0.3, 0.012, 0.06, 0, 0.45, -0.55);
    B(ll, n + 'KneeMud', 'Leather', 0.36, 0.1, 0.01, -s * 0.04, 0.16, -0.535);
    B(ll, n + 'Blousing', 'RangerDark', 0.92, 0.08, 0.92, 0, -0.14, 0);
    B(ll, n + 'BootUpper', 'Coyote', 0.84, 0.4, 0.86, 0, -0.34, 0);
    B(ll, n + 'BootTongue', 'Leather', 0.22, 0.32, 0.02, 0, -0.36, -0.435);
    B(ll, n + 'BootLaceHi', 'Polymer', 0.3, 0.02, 0.02, 0, -0.27, -0.44);
    B(ll, n + 'BootLaceLo', 'Polymer', 0.3, 0.02, 0.02, 0, -0.4, -0.44);
    B(ll, n + 'BootMud', 'Leather', 0.86, 0.06, 0.88, 0, -0.5, 0);

    const ft = P[n + 'Foot'];
    B(ft, n + 'Sole', 'Polymer', 0.92, 0.12, 1.15, 0, -0.1, 0);
    B(ft, n + 'SoleMud', 'Leather', 0.94, 0.03, 1.17, 0, -0.045, 0);
    B(ft, n + 'BootFoot', 'Coyote', 0.84, 0.2, 1.04, 0, 0.06, 0.01);
    B(ft, n + 'ToeCap', 'Leather', 0.86, 0.16, 0.2, 0, 0.04, -0.45);
    B(ft, n + 'HeelCounter', 'Leather', 0.86, 0.18, 0.16, 0, 0.05, 0.46);
    B(ft, n + 'InstepTongue', 'Leather', 0.26, 0.02, 0.18, 0, 0.165, -0.43);
    B(ft, n + 'InstepLaceA', 'Polymer', 0.3, 0.02, 0.03, 0, 0.175, -0.39);
    B(ft, n + 'InstepLaceB', 'Polymer', 0.3, 0.02, 0.03, 0, 0.175, -0.47);
    B(ft, n + 'SideMud', 'Leather', 0.012, 0.07, 0.44, s * 0.425, 0, 0.15);
  }

  return root;
}

export const KIT = { Operator };
