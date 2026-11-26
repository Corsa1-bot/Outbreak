// Outbreak - skeletons kit (risen Skeleton, raised by THE HOLLOW round 20+). Pulled from Claude Design project
// "Outbreak Zombie Kit" (6ae2805e) via GetFile; PAL / tools / rig / lit are zombies2-kit.js verbatim + a 'Soul' slot.
const PAL = {
Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
Bile: [0x9be03c, 0.45, 0], Core: [0xff5a1e, 0.4, 0], Tumor: [0xffb04a, 0.45, 0],
Kevlar: [0x1c2433, 0.95, 0], Armor: [0x131924, 0.5, 0.1], Visor: [0x7fa3b8, 0.05, 0.2], Vein: [0x2b2232, 0.6, 0],
// new slot (skeletons kit)
Soul: [0xdcecff, 0.3, 0],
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
const N = (s) => (s < 0 ? 'Left' : 'Right');
const GLOW = { Bile: [0x62b81e, 1.15], Core: [0xff3a0a, 2.2], Tumor: [0xff9a28, 2.0], Visor: [0x0e2a3c, 0.55] };
function lit(T, glow = {}) {
const all = { ...GLOW, ...glow };
for (const n in all) { const m = T.M(n); m.emissive.setHex(all[n][0]); m.emissiveIntensity = all[n][1]; }
const v = T.M('Visor'); v.transparent = true; v.opacity = 0.42;
return T;
}

// ---- skeleton helper ------------------------------------------------------
// Flat bone segment in the XZ plane from (ax,az) to (bx,bz) at height y; w = width, h = height.
const seg = (T, g, name, m, ax, az, bx, bz, y, w, h) => {
  const dx = bx - ax, dz = bz - az;
  return T.B(g, name, m, w, h, Math.hypot(dx, dz) + w * 0.6, (ax + bx) / 2, y, (az + bz) / 2, 0, Math.atan2(dx, dz), 0);
};

// =========================================================================
// SKELETON — raised by THE HOLLOW. Walker proportions, years in the ground.
// Bone = aged ivory, Teeth = darker joint/recess bone, Skin = dirt-brown stain,
// SkinDark = grave earth, Flesh = dried sinew, Blood = dark voids. Only 'Soul' glows.
// =========================================================================
function Skeleton(THREE) {
  const T = lit(tools(THREE, {
    Bone: 0xb3a785, Teeth: 0x847958, Skin: 0x77674a, SkinDark: 0x2a2219, Flesh: 0x3e2a22, Blood: 0x0b0a09,
    Cloth: 0x37352d, ClothDark: 0x23221d, Leather: 0x2b2119, Steel: 0x70462a, SteelDark: 0x3f2b1d,
  }), { Soul: [0xa9d6ff, 2.8] }), { B, S } = T;
  const D = {
    head: [1.2, 1.2, 1.2], ut: [1.9, 1.6, 1.0], lt: [1.7, 0.4, 0.9], ua: [0.9, 1.2, 0.9],
    la: [0.85, 1.2, 0.85], hand: [0.9, 0.35, 0.9], ul: [0.9, 1.2, 0.9], ll: [0.85, 1.2, 0.85],
    foot: [0.9, 0.35, 1.2], legX: 0.5, armA: 0.28, neck: -0.1, headZ: -0.25,
  };
  const { root, P } = rig(T, 'Skeleton', D);

  // Head — heavy brow, deep sockets with a cold soul-light far back, slack jaw, cracked cranium
  const h = P.Head;
  B(h, 'Cranium', 'Bone', 1.0, 0.5, 1.0, 0, 0.33, 0.1);
  B(h, 'CraniumCap', 'Bone', 0.84, 0.1, 0.86, 0, 0.6, 0.12);
  B(h, 'SkullBase', 'Teeth', 0.88, 0.36, 0.74, 0, -0.1, 0.22);
  B(h, 'Brow', 'Bone', 1.06, 0.16, 0.3, 0, 0.1, -0.41);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'SocketBack', 'Blood', 0.3, 0.22, 0.04, s * 0.22, -0.08, -0.19);
    S(h, n + 'SoulLight', 'Soul', 0.06, s * 0.22, -0.09, -0.24);
    B(h, n + 'SocketWall', 'Teeth', 0.1, 0.24, 0.36, s * 0.42, -0.08, -0.36);
    B(h, n + 'Cheekbone', 'Bone', 0.34, 0.12, 0.38, s * 0.27, -0.24, -0.35);
    B(h, n + 'JawSide', 'Bone', 0.09, 0.13, 0.42, s * 0.3, -0.71, -0.18, -0.46, 0, 0);
    B(h, n + 'JawHinge', 'Bone', 0.09, 0.38, 0.14, s * 0.33, -0.48, 0.02);
  }
  B(h, 'NasalBridge', 'Teeth', 0.12, 0.22, 0.34, 0, -0.08, -0.38);
  B(h, 'NoseHole', 'Blood', 0.16, 0.14, 0.06, 0, -0.25, -0.5);
  B(h, 'Maxilla', 'Bone', 0.62, 0.18, 0.48, 0, -0.38, -0.3);
  B(h, 'MouthDark', 'Blood', 0.46, 0.22, 0.32, 0, -0.6, -0.28);
  // uneven upper teeth, two missing (x -0.04, 0.26)
  [[-0.24, 0.12, 'Bone'], [-0.13, 0.09, 'Teeth'], [0.06, 0.14, 'Bone'], [0.16, 0.08, 'Teeth']].forEach(([x, th, m], i) =>
    B(h, 'UpperTooth' + i, m, 0.09, th, 0.08, x, -0.46 - th / 2, -0.5));
  // slack lower jaw hanging open
  B(h, 'Chin', 'Bone', 0.52, 0.14, 0.16, 0, -0.82, -0.4);
  [[-0.2, 0.08, 'Teeth'], [0.0, 0.1, 'Bone'], [0.1, 0.07, 'Bone'], [0.2, 0.09, 'Teeth']].forEach(([x, th, m], i) =>
    B(h, 'LowerTooth' + i, m, 0.09, th, 0.07, x, -0.76 + th / 2, -0.43));
  [[-0.22, -0.3], [-0.02, -0.06], [0.16, 0.12], [0.36, 0.34]].reduce((a, b, i) =>
    (seg(T, h, 'CraniumCrack' + i, 'Blood', a[0], a[1], b[0], b[1], 0.656, 0.04, 0.02), b));
  B(h, 'CraniumStain', 'Skin', 0.02, 0.3, 0.46, -0.505, 0.3, 0.18);
  B(h, 'NeckBone', 'Teeth', 0.22, 0.32, 0.22, 0, -0.44, 0.32);

  // UpperTorso — curved ribs round a sternum, dark cavity, spine, collarbones, shoulder blades
  const u = P.UpperTorso;
  for (let i = 0; i < 5; i++) B(u, 'Vertebra' + i, i % 2 ? 'Teeth' : 'Bone', 0.24, 0.17, 0.3, 0, 0.62 - i * 0.33, 0.36);
  B(u, 'NeckBone', 'Bone', 0.2, 0.34, 0.2, 0, 0.7, 0.22, -1.1, 0, 0);
  B(u, 'ChestCavity', 'Blood', 1.0, 0.94, 0.44, 0, 0.05, -0.02);
  B(u, 'Manubrium', 'Bone', 0.32, 0.2, 0.1, 0, 0.56, -0.42);
  B(u, 'Sternum', 'Bone', 0.2, 0.78, 0.09, 0, 0.08, -0.44);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Collarbone', 'Bone', 0.98, 0.12, 0.14, s * 0.52, 0.68, -0.22, 0, -s * 0.4, s * 0.1);
    B(u, n + 'ShoulderBlade', 'Bone', 0.5, 0.62, 0.08, s * 0.5, 0.3, 0.44, 0, s * 0.3, 0);
    // 4 ribs per side: back curve → flank → front to sternum; bottom rib floats, one left rib snapped
    [[0.44, 0.62], [0.18, 0.78], [-0.08, 0.82], [-0.32, 0.74]].forEach(([y, w], i) => {
      const end = i === 3 ? [0.44, -0.34] : (s < 0 && i === 1) ? [0.42, -0.36] : [0.11, -0.42];
      const mB = s > 0 && i === 1 ? 'Skin' : 'Bone', mF = s < 0 && i === 2 ? 'Teeth' : 'Bone';
      seg(T, u, n + 'Rib' + i + 'Back', mB, s * 0.13, 0.36, s * (w - 0.08), 0.26, y, 0.1, 0.11);
      seg(T, u, n + 'Rib' + i + 'Side', 'Bone', s * (w - 0.08), 0.26, s * w, -0.16, y - 0.03, 0.1, 0.11);
      seg(T, u, n + 'Rib' + i + 'Front', mF, s * w, -0.16, s * end[0], end[1], y - 0.07, 0.1, 0.11);
    });
    B(u, n + 'ShirtShoulder', 'ClothDark', 0.46, 0.06, 0.86, s * 0.76, 0.8, 0.04, 0, 0, -s * 0.12);
  }
  B(u, 'RibDirt0', 'SkinDark', 0.56, 0.16, 0.3, 0.15, -0.31, -0.14);
  S(u, 'RibDirt1', 'SkinDark', 0.13, -0.66, 0.06, -0.1);
  B(u, 'ShirtBackRag', 'Cloth', 0.5, 1.0, 0.04, -0.66, 0.24, 0.56, 0, 0, 0.08);
  B(u, 'ShirtFrontRag', 'Cloth', 0.18, 0.9, 0.04, 0.86, 0.3, -0.3, 0, 0, 0.06);

  // LowerTorso — real pelvis: ilium wings, sacrum, hip sockets, pubic arch; rusted belt buckle
  const l = P.LowerTorso;
  B(l, 'Lumbar', 'Bone', 0.24, 0.16, 0.3, 0, 0.14, 0.36);
  B(l, 'Sacrum', 'Teeth', 0.4, 0.36, 0.16, 0, -0.06, 0.34, 0.35, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(l, n + 'Ilium', 'Bone', 0.56, 0.42, 0.1, s * 0.48, 0.04, 0.12, 0, s * 0.6, s * 0.12);
    B(l, n + 'IliacCrest', 'Teeth', 0.58, 0.08, 0.16, s * 0.5, 0.26, 0.11, 0, s * 0.6, s * 0.12);
    B(l, n + 'HipSocket', 'Teeth', 0.24, 0.24, 0.26, s * 0.6, -0.16, -0.02);
    B(l, n + 'PubicBone', 'Bone', 0.5, 0.12, 0.12, s * 0.32, -0.2, -0.22, 0, -s * 0.5, 0);
  }
  seg(T, l, 'BeltStrap', 'Leather', 0.2, -0.42, 0.74, -0.04, 0.0, 0.05, 0.1);
  B(l, 'BeltEnd', 'Leather', 0.08, 0.36, 0.04, -0.12, -0.2, -0.45, 0, 0, 0.25);
  B(l, 'BeltBuckle', 'Steel', 0.24, 0.2, 0.05, 0.06, -0.02, -0.45, 0, 0, 0.1);
  B(l, 'BuckleHole', 'Blood', 0.13, 0.09, 0.02, 0.06, -0.02, -0.475, 0, 0, 0.1);
  B(l, 'BucklePin', 'SteelDark', 0.03, 0.15, 0.03, 0.07, -0.02, -0.49, 0, 0, 0.6);

  // Arms — knobbed shoulder/elbow/wrist, twin forearm bones, long splayed claw fingers
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    S(ua, 'HumerusHead', 'Bone', 0.26, -s * 0.12, 0.4, 0);
    B(ua, 'Humerus', 'Bone', 0.24, 0.95, 0.24, -s * 0.04, -0.02, 0);
    S(ua, 'OuterCondyle', 'Bone', 0.14, s * 0.17, -0.5, 0.02);
    S(ua, 'InnerCondyle', 'Teeth', 0.14, -s * 0.17, -0.5, 0.02);
    B(ua, 'SleeveRag', 'ClothDark', 0.06, 0.66, 0.54, s * 0.36, 0.18, 0.04, 0, 0, -s * 0.08);
    S(la, 'ElbowKnob', 'Teeth', 0.16, 0, 0.5, 0.14);
    B(la, 'Radius', 'Bone', 0.15, 1.0, 0.15, -s * 0.15, -0.02, -0.04);
    B(la, 'Ulna', 'Bone', 0.15, 1.02, 0.15, s * 0.15, 0, 0.06);
    B(la, 'WristKnob', 'Teeth', 0.5, 0.14, 0.3, 0, -0.54, 0);
    B(hd, 'Carpals', 'Teeth', 0.42, 0.18, 0.3, 0, 0.06, 0.16);
    B(hd, 'Palm', 'Bone', 0.48, 0.1, 0.32, 0, 0, -0.08);
    for (let i = 0; i < 4; i++) {
      const f = (i - 1.5) * 0.22, x0 = (i - 1.5) * 0.12, z0 = -0.2, L1 = 0.3, L2 = 0.28, c = 0.7;
      const px = x0 + Math.sin(f) * L1, pz = z0 - Math.cos(f) * L1;
      B(hd, 'Finger' + i, 'Bone', 0.09, 0.09, L1 + 0.04, (x0 + px) / 2, -0.01, (z0 + pz) / 2, 0, -f, 0);
      if ((s < 0 && i === 0) || (s > 0 && i === 2)) continue; // missing finger bones
      const ex = Math.sin(f), ey = -Math.cos(f) * Math.sin(c), ez = -Math.cos(f) * Math.cos(c);
      B(hd, 'Claw' + i, i % 2 ? 'Teeth' : 'Bone', 0.08, 0.08, L2, px + ex * L2 / 2, -0.01 + ey * L2 / 2, pz + ez * L2 / 2, -c, -f, 0);
    }
    B(hd, 'Thumb', 'Bone', 0.09, 0.09, 0.28, -s * 0.26, -0.04, -0.14, -0.3, s * 0.6, 0);
  }
  B(P.LeftUpperArm, 'Sinew', 'Flesh', 0.08, 0.42, 0.05, 0.02, 0.16, -0.15, 0, 0, 0.2);
  B(P.LeftLowerArm, 'Sinew', 'Flesh', 0.07, 0.38, 0.05, 0.02, 0.32, -0.13, 0, 0, -0.25);
  B(P.RightUpperArm, 'Stain', 'Skin', 0.26, 0.32, 0.26, -0.04, -0.12, 0);

  // Legs — femur ball into the hip, knobbed knees, tibia + fibula, grave earth caked on shins and feet
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    S(ul, 'FemurHead', 'Teeth', 0.17, s * 0.06, 0.52, 0);
    B(ul, 'Femur', 'Bone', 0.25, 1.0, 0.25, s * 0.08, -0.02, 0);
    S(ul, 'OuterKnob', 'Bone', 0.15, s * 0.17, -0.5, 0.02);
    S(ul, 'InnerKnob', 'Teeth', 0.15, -s * 0.17, -0.5, 0.02);
    B(ll, 'Kneecap', 'Bone', 0.28, 0.26, 0.12, 0, 0.5, -0.26);
    B(ll, 'TibiaHead', 'Bone', 0.52, 0.16, 0.38, 0, 0.48, 0);
    B(ll, 'Tibia', 'Bone', 0.2, 1.0, 0.2, -s * 0.07, -0.04, -0.04);
    B(ll, 'Fibula', 'Teeth', 0.11, 0.96, 0.11, s * 0.2, -0.02, 0.07);
    B(ll, 'Ankle', 'Teeth', 0.46, 0.14, 0.32, 0, -0.54, 0);
    B(ll, 'ShinDirt', 'SkinDark', 0.42, s < 0 ? 0.36 : 0.24, 0.34, s * 0.02, s < 0 ? -0.32 : -0.38, -0.02, 0, s * 0.2, 0);
    B(f, 'Heel', 'Bone', 0.3, 0.26, 0.34, 0, 0, 0.36);
    B(f, 'Tarsals', 'Teeth', 0.46, 0.18, 0.4, 0, 0.02, 0.02);
    for (let i = 0; i < 3; i++) {
      const a = (i - 1) * 0.16, x0 = (i - 1) * 0.15;
      B(f, 'Toe' + i, 'Bone', 0.1, 0.09, 0.5, x0 + Math.sin(a) * 0.25, -0.08, -0.4, 0, -a, 0);
    }
    B(f, 'FootDirt', 'SkinDark', 0.54, 0.16, 0.44, s * 0.03, 0.1, -0.06, 0, 0.15, 0);
    B(f, 'SoleDirt', 'SkinDark', 0.62, 0.1, 0.76, 0, -0.13, -0.1);
  }
  B(P.RightLowerLeg, 'Sinew', 'Flesh', 0.07, 0.4, 0.05, 0.24, 0.3, -0.16, 0, 0, 0.15);
  B(P.LeftUpperLeg, 'Stain', 'Skin', 0.27, 0.34, 0.27, -0.08, 0.1, 0);
  return root;
}

export { PAL, tools, rig, lit };
export const KIT = { Skeleton };
