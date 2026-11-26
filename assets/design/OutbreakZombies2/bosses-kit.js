// Outbreak — bosses kit (r10 "THE BOULDER", r15 "THE SWELL", r20 "THE HOLLOW").
// Same format as zombies2-kit.js: Box/Cylinder/Sphere only; every mesh lives inside one of the 15 R15
// part groups from rig(). PAL / tools / rig / eyes / lit / boil / seam copied verbatim from kit 2;
// new slots appended to PAL, glow for them passed through lit(T, {...}).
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

// ---- kit-2 helpers --------------------------------------------------------
const N = (s) => (s < 0 ? 'Left' : 'Right');
// Glow for emissive slots (converter: emissive slot -> Neon). Visor is see-through.
const GLOW = { Bile: [0x62b81e, 1.15], Core: [0xff3a0a, 2.2], Tumor: [0xff9a28, 2.0], Visor: [0x0e2a3c, 0.55] };
function lit(T, glow = {}) {
  const all = { ...GLOW, ...glow };
  for (const n in all) { const m = T.M(n); m.emissive.setHex(all[n][0]); m.emissiveIntensity = all[n][1]; }
  const v = T.M('Visor'); v.transparent = true; v.opacity = 0.42;
  return T;
}
// Boil: inflamed Flesh rim + glowing Bile dome, on a surface point (x,y,z) with outward normal (nx,0,nz).
const boil = (T, g, n, x, y, z, r, nx, nz) => {
  T.S(g, n + 'Rim', 'Flesh', r * 1.3, x - nx * r * 0.65, y, z - nz * r * 0.65);
  T.S(g, n, 'Bile', r, x + nx * r * 0.1, y, z + nz * r * 0.1);
};
// Split seam: Flesh lips, glowing Bile ooze proud of them, drips running down.
const seam = (T, g, n, x, y, z, h, nx, nz, drips = [0.22]) => {
  const ry = nx ? Math.PI / 2 : 0;
  T.B(g, n, 'Flesh', 0.16, h, 0.03, x, y, z, 0, ry, 0);
  T.B(g, n + 'Ooze', 'Bile', 0.06, h * 0.85, 0.03, x + nx * 0.02, y, z + nz * 0.02, 0, ry, 0);
  drips.forEach((len, i) => {
    const off = (i - (drips.length - 1) / 2) * 0.07;
    T.B(g, n + 'Drip' + i, 'Bile', 0.04, len, 0.025, x + nx * 0.025 + (nx ? 0 : off), y - h / 2 - len / 2 + 0.06, z + nz * 0.025 + (nx ? off : 0), 0, ry, 0);
  });
};

// =========================================================================
// BOSS r10 "THE BOULDER" — ~10.6 studs. Stone-crusted brute, boulder hump, ember cracks, chest-crack Core.
// =========================================================================
const EMBER = { Ember: [0xff4c0c, 2.3] };
// point on a face of a box at c rotated rx (local p), so detail plates can sit on tilted slabs
const R = (c, rx, p) => [c[0] + p[0], c[1] + p[1] * Math.cos(rx) - p[2] * Math.sin(rx), c[2] + p[1] * Math.sin(rx) + p[2] * Math.cos(rx)];
function BossBoulder(THREE) {
  const T = lit(tools(THREE, { Skin: 0x6d6255, SkinDark: 0x463c34, Flesh: 0x5c2721, Cloth: 0x7b6e58, ClothDark: 0x4d4539, Eye: 0xffc070, Core: 0xffb050 }),
    { ...EMBER, Core: [0xff6a10, 3.0] }), { B, C, S } = T;
  T.M('Eye').emissive.setHex(0xff5a0a); T.M('Eye').emissiveIntensity = 1.9;
  const D = {
    head: [2.0, 1.8, 2.1], ut: [5.8, 3.4, 3.6], lt: [3.2, 1.0, 2.4], ua: [2.0, 2.7, 2.0], la: [2.2, 2.8, 2.2],
    hand: [2.6, 1.8, 2.4], ul: [1.4, 2.0, 1.4], ll: [1.3, 2.1, 1.3], foot: [1.8, 0.6, 2.4], legX: 1.2, armA: 0.15, neck: -0.6, headZ: -0.9,
  };
  const { root, P } = rig(T, 'BossBoulder', D);
  // Head — buried between shoulder rocks; stone brow, ember eyes, broken-tooth underbite
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.7, 1.15, 1.7, 0, 0.2, 0.15);
  B(h, 'Muzzle', 'Skin', 1.5, 0.5, 1.3, 0, -0.3, -0.2);
  B(h, 'EyeBand', 'SkinDark', 1.5, 0.26, 0.2, 0, 0, -0.76);
  B(h, 'Brow', 'StoneDark', 2.0, 0.45, 0.75, 0, 0.36, -0.68);
  B(h, 'BrowSlab', 'StoneLight', 0.8, 0.22, 0.6, -0.5, 0.66, -0.6, 0.15, 0, 0.18);
  B(h, 'BrowChip', 'StoneLight', 0.3, 0.2, 0.2, 0.85, 0.2, -0.98, 0, 0, 0.5);
  B(h, 'BrowSeam', 'Flesh', 1.8, 0.06, 0.06, 0, 0.14, -1.0);
  B(h, 'BrowCrack', 'Ember', 0.05, 0.34, 0.03, -0.18, 0.38, -1.07, 0, 0, 0.35);
  eyes(T, h, 0.4, 0, -0.87, 0.3, 0.17, 0.075);
  B(h, 'Nose', 'Blood', 0.24, 0.14, 0.03, 0, -0.18, -0.86);
  B(h, 'Jaw', 'SkinDark', 1.85, 0.42, 1.65, 0, -0.7, -0.32);
  B(h, 'MouthGap', 'Blood', 1.4, 0.05, 0.3, 0, -0.47, -0.99);
  [[-0.58, 0.3, 0.1], [-0.3, 0.18, -0.05], [0, 0.34, 0.06], [0.28, 0.12, 0], [0.55, 0.26, -0.12]].forEach(([x, hh, rz], i) =>
    B(h, 'Tooth' + i, 'Teeth', 0.17, hh, 0.12, x, -0.49 + hh / 2, -1.06, 0, 0, rz));
  B(h, 'Chin', 'Stone', 1.3, 0.26, 0.32, 0, -0.84, -1.05, -0.1, 0, 0);
  for (const s of [-1, 1]) {
    B(h, N(s) + 'CheekRock', 'StoneLight', 0.32, 0.55, 0.9, s * 0.86, -0.25, -0.3, 0, 0, s * 0.12);
    B(h, N(s) + 'TempleSlab', 'Stone', 0.25, 0.6, 1.1, s * 0.88, 0.35, 0.1, 0, 0, -s * 0.1);
  }
  B(h, 'CheekCrack', 'Ember', 0.04, 0.4, 0.03, 0.88, -0.25, -0.765, 0, 0, 0.2);
  B(h, 'CrownPlate', 'Stone', 1.4, 0.24, 1.3, 0.05, 0.85, 0.25, 0.08, 0, 0.05);
  B(h, 'CrownSlab', 'StoneDark', 0.9, 0.2, 0.8, -0.3, 0.98, 0.45, 0.15, 0, -0.1);

  // UpperTorso — split stone chest around the Core, shoulder rocks, boulder hump
  const u = P.UpperTorso;
  B(u, 'Chest', 'Skin', 4.4, 3.0, 2.8, 0, -0.1, 0.1);
  B(u, 'Belly', 'Skin', 3.6, 1.1, 2.6, 0, -1.15, -0.15);
  B(u, 'Neck', 'Skin', 1.7, 0.8, 1.5, 0, 1.4, -0.45);
  for (const s of [-1, 1]) B(u, N(s) + 'NeckVein', 'Vein', 0.07, 0.6, 0.03, s * 0.45, 1.35, -1.215, 0, 0, s * 0.15);
  B(u, 'CrackCavity', 'Flesh', 0.7, 2.2, 0.2, 0, 0.15, -1.38);
  B(u, 'BellyFlesh', 'Flesh', 0.6, 0.7, 0.04, 0, -0.95, -1.47);
  S(u, 'CoreSac', 'Flesh', 0.56, 0, 0.3, -1.35);
  S(u, 'Core', 'Core', 0.48, 0, 0.3, -1.62);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Pec', 'Stone', 1.9, 1.7, 0.36, s * 1.3, 0.35, -1.5, 0, 0, s * 0.06);
    B(u, n + 'CrackLip', 'Ember', 0.06, 1.9, 0.06, s * 0.36, 0.2, -1.66, 0, 0, s * 0.04);
    B(u, n + 'PecCrack', 'Ember', 0.05, 0.75, 0.03, s * 1.6, 0.5, -1.69, 0, 0, s * 0.55);
    B(u, n + 'LowerSlab', 'StoneDark', 1.6, 0.95, 0.32, s * 1.2, -0.78, -1.48, 0, 0, -s * 0.1);
    B(u, n + 'ArmpitFlesh', 'Flesh', 0.5, 1.6, 1.4, s * 2.3, 0, -0.55);
    B(u, n + 'ShoulderRock', 'Stone', 2.0, 1.3, 2.7, s * 2.0, 1.25, 0.15, 0, 0, -s * 0.25);
    B(u, n + 'ShoulderSlab', 'StoneDark', 1.5, 0.45, 2.3, s * 2.4, 1.8, 0.25, 0, 0, -s * 0.5);
    B(u, n + 'ShoulderChunk', 'StoneLight', 0.9, 0.85, 0.95, s * 1.35, 1.85, -0.55, 0.2, 0, -s * 0.12);
    B(u, n + 'ShoulderCrack', 'Ember', 0.05, 0.9, 0.03, s * 2.15, 1.2, -1.215, 0, 0, -s * 0.25 + 0.35);
    B(u, n + 'HumpFlank', 'StoneDark', 1.3, 1.9, 1.7, s * 1.75, 0.55, 1.15, 0, s * 0.15, -s * 0.3);
  }
  const hc = [0, 0.95, 0.85], hr = -0.25;
  B(u, 'Hump', 'Stone', 3.4, 2.4, 1.6, ...hc, hr, 0, 0);
  B(u, 'HumpCap', 'StoneDark', 2.5, 0.9, 1.4, 0, 2.25, 0.6, -0.35, 0, 0.05);
  B(u, 'HumpPeak', 'StoneLight', 1.4, 0.75, 1.0, 0.35, 2.75, 0.45, -0.2, 0, 0.18);
  B(u, 'HumpShard', 'Stone', 0.7, 0.9, 0.6, -0.75, 2.55, 0.8, -0.3, 0, -0.35);
  [[0.4, 0.3, 0.4, 1.3], [-0.6, -0.2, -0.5, 0.9], [0.05, -0.75, 1.3, 0.7]].forEach(([x, y, rz, len], i) =>
    B(u, 'HumpCrack' + i, 'Ember', 0.06, len, 0.04, ...R(hc, hr, [x, y, 0.81]), hr, 0, rz));
  B(u, 'BackSeam', 'Flesh', 2.8, 0.22, 0.2, 0, -0.22, 1.7);
  B(u, 'BackSeamGlow', 'Ember', 2.0, 0.05, 0.04, 0, -0.22, 1.81);
  B(u, 'BackSlab', 'Stone', 3.0, 1.1, 0.4, 0, -0.85, 1.65, 0.12, 0, 0);
  B(u, 'RagBack', 'Cloth', 1.3, 1.3, 0.06, -1.5, -0.85, 1.75, 0, 0, 0.08);
  B(u, 'RagSash', 'Cloth', 3.7, 0.35, 2.7, 0, -1.45, -0.15, 0, 0, 0.06);
  [[0.95, 0.55], [1.35, 0.4]].forEach(([x, hh], i) => B(u, 'SashTail' + i, 'Cloth', 0.3, hh, 0.05, x, -1.5 - hh / 2, -1.52, 0, 0, 0.1));

  // LowerTorso — rope belt, dusty rag kilt, hip stones
  const l = P.LowerTorso;
  B(l, 'Hips', 'SkinDark', 3.0, 1.0, 2.2);
  B(l, 'Trousers', 'ClothDark', 3.1, 0.55, 2.3, 0, -0.2, 0);
  B(l, 'RopeBelt', 'Leather', 3.2, 0.16, 2.4, 0, 0.2, 0);
  B(l, 'BeltKnot', 'Leather', 0.3, 0.3, 0.15, 0.6, 0.15, -1.25);
  B(l, 'RagFront', 'Cloth', 1.3, 0.7, 0.06, 0, -0.45, -1.2);
  [[-0.4, 0.3], [0.3, 0.22]].forEach(([x, hh], i) => B(l, 'RagTail' + i, 'Cloth', 0.3, hh, 0.05, x, -0.8 - hh / 2 + 0.02, -1.2));
  B(l, 'RagBack', 'Cloth', 1.8, 0.75, 0.06, 0, -0.45, 1.2);
  B(l, 'TailStone', 'StoneDark', 1.3, 0.6, 0.45, 0, 0.15, 1.25, 0.15, 0, 0);
  for (const s of [-1, 1]) {
    B(l, N(s) + 'HipPlate', 'Stone', 0.4, 0.85, 1.5, s * 1.6, -0.05, 0.1, 0, 0, s * 0.1);
    B(l, N(s) + 'HipCrack', 'Ember', 0.03, 0.6, 0.05, s * 1.81, -0.05, 0.2, 0.5, 0, s * 0.1);
  }

  // Arms — rock shoulders, forearms swelling into stone gauntlets, boulder fists
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Arm', 'Skin', 1.6, 2.7, 1.6);
    B(ua, 'Deltoid', 'SkinDark', 1.9, 1.0, 1.9, 0, 0.85, 0);
    B(ua, 'ShoulderPlate', 'Stone', 2.1, 0.55, 2.05, s * 0.1, 1.3, 0, 0, 0, -s * 0.3);
    B(ua, 'OuterSlab', 'StoneDark', 0.35, 1.5, 1.5, s * 0.95, 0.3, 0.05, 0, 0, s * 0.04);
    B(ua, 'SlabCrack', 'Ember', 0.03, 1.1, 0.05, s * 1.13, 0.3, 0.1, 0.45, 0, s * 0.04);
    B(ua, 'Vein', 'Vein', 0.07, 1.2, 0.03, s * 0.15, -0.45, -0.815, 0, 0, 0.15);
    B(la, 'Forearm', 'Skin', 1.5, 1.2, 1.5, 0, 0.8, 0);
    B(la, 'ElbowRock', 'StoneDark', 1.0, 0.8, 0.7, 0, 1.1, 0.85, -0.3, 0, 0);
    B(la, 'Gauntlet', 'Stone', 2.1, 1.9, 2.1, 0, -0.45, 0);
    B(la, 'GauntletLip', 'StoneDark', 2.2, 0.3, 2.2, 0, 0.5, 0, 0, 0, s * 0.06);
    B(la, 'FrontPlate', 'StoneDark', 1.7, 1.4, 0.25, 0, -0.4, -1.12, 0.06, 0, 0);
    B(la, 'OuterPlate', 'StoneLight', 0.25, 1.5, 1.7, s * 1.12, -0.5, 0.05, 0, 0, s * 0.05);
    B(la, 'LipChip', 'StoneLight', 0.6, 0.45, 0.6, s * 0.8, 0.62, -0.8, 0, 0, 0.35);
    B(la, 'FrontCrack', 'Ember', 0.05, 1.0, 0.03, s * 0.25, -0.35, -1.26, 0, 0, 0.35);
    B(la, 'OuterCrack', 'Ember', 0.03, 0.9, 0.05, s * 1.255, -0.45, 0.1, 0.4, 0, s * 0.05);
    B(hd, 'Fist', 'Stone', 2.2, 1.4, 2.0, 0, 0.05, 0.1);
    B(hd, 'WristFlesh', 'Flesh', 1.9, 0.22, 1.8, 0, 0.78, 0.1);
    B(hd, 'FistBase', 'StoneLight', 1.8, 0.45, 1.6, s * 0.1, -0.72, 0.1, 0, 0, s * 0.08);
    for (let i = 0; i < 4; i++) B(hd, 'Knuckle' + i, i % 2 ? 'StoneLight' : 'Stone', 0.52, 0.6, 0.5, -0.78 + i * 0.52, -0.15 + (i % 2) * 0.05, -1.05, 0, 0, (i - 1.5) * 0.08);
    B(hd, 'FingerSeam', 'Flesh', 2.0, 0.08, 0.06, 0, 0.22, -0.93);
    B(hd, 'Thumb', 'Stone', 0.6, 0.8, 0.75, -s * 1.15, 0.1, -0.55);
    B(hd, 'FistCrack', 'Ember', 0.05, 0.05, 1.4, s * 0.35, 0.76, 0.05, 0, 0.35, 0);
  }
  { // broken chain shackle on the left wrist
    const la = P.LeftLowerArm, hd = P.LeftHand, s = -1;
    B(la, 'Shackle', 'SteelDark', 2.3, 0.36, 2.3, 0, -0.95, 0);
    B(la, 'ShackleRivet', 'Steel', 0.14, 0.14, 0.04, 0.5, -0.95, -1.17);
    B(la, 'ShackleLug', 'SteelDark', 0.16, 0.34, 0.34, s * 1.23, -1.0, 0);
    for (let i = 0; i < 3; i++) B(hd, 'ChainLink' + i, 'Steel', i % 2 ? 0.07 : 0.28, 0.38, i % 2 ? 0.28 : 0.07, s * 1.32, 0.6 - i * 0.3, 0);
    B(hd, 'ChainBroken', 'Steel', 0.24, 0.22, 0.07, s * 1.34, -0.3, 0, 0, 0, 0.7);
  }
  // Legs — thick, rag-wrapped thighs, rock knees and shin plates, crusted feet
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Skin', 1.3, 2.0, 1.3);
    B(ul, 'RagWrap', 'Cloth', 1.42, 0.75, 1.42, 0, 0.6, 0);
    B(ul, 'ThighPlate', 'Stone', 0.3, 1.1, 1.0, s * 0.72, -0.35, 0, 0, 0, s * 0.06);
    B(ul, 'PlateCrack', 'Ember', 0.03, 0.7, 0.05, s * 0.875, -0.35, 0.1, 0.4, 0, s * 0.06);
    B(ul, 'Vein', 'Vein', 0.07, 0.8, 0.03, -s * 0.2, -0.4, -0.665, 0, 0, 0.2);
    B(ll, 'Shin', 'Skin', 1.1, 2.1, 1.1);
    B(ll, 'KneeRock', 'StoneDark', 1.2, 0.7, 0.5, 0, 0.75, -0.6, 0.15, 0, 0);
    B(ll, 'ShinPlate', 'Stone', 1.05, 1.3, 0.3, 0, -0.15, -0.66);
    B(ll, 'ShinChip', 'StoneLight', 0.5, 0.5, 0.32, s * 0.32, -0.62, -0.7, 0, 0, 0.3);
    B(ll, 'ShinCrack', 'Ember', 0.04, 0.8, 0.03, -s * 0.1, -0.05, -0.825, 0, 0, s * 0.3);
    B(ll, 'CalfSlab', 'StoneDark', 1.0, 1.2, 0.3, 0, 0.15, 0.62, -0.06, 0, 0);
    B(ll, 'AnkleRag', 'ClothDark', 1.24, 0.3, 1.24, 0, -0.85, 0);
    B(f, 'Foot', 'Skin', 1.6, 0.5, 2.0, 0, 0, 0.1);
    B(f, 'FootCrust', 'StoneDark', 1.5, 0.3, 1.4, 0, 0.28, -0.15, 0.06, 0, 0);
    for (let i = 0; i < 3; i++) B(f, 'Toe' + i, 'Stone', 0.48, 0.42, 0.45, -0.52 + i * 0.52, -0.08, -1.02);
    B(f, 'Heel', 'SkinDark', 1.2, 0.4, 0.4, 0, -0.05, 1.0);
    B(f, 'FootCrack', 'Ember', 0.05, 0.03, 0.9, s * 0.3, 0.44, -0.15, 0.06, 0, 0);
  }
  return root;
}

// =========================================================================
// BOSS r15 "THE SWELL" — ~9.3 studs, very wide. Gut hangs to the knees, glowing throat sac, split-navel Core.
// =========================================================================
function BossBloat(THREE) {
  const T = lit(tools(THREE, { Skin: 0x8f8a68, SkinDark: 0x625d45, Cloth: 0x5f6470, ClothDark: 0x3a3832, Eye: 0xd8e27a, Core: 0xe6ff6a }),
    { Bile: [0x74d41e, 1.4], Core: [0xb0ff30, 3.2] }), { B, C, S } = T;
  const D = {
    head: [1.6, 1.5, 1.6], ut: [6.0, 3.6, 5.0], lt: [4.0, 1.2, 3.4], ua: [1.3, 2.7, 1.3], la: [1.2, 2.8, 1.2],
    hand: [1.3, 1.0, 1.2], ul: [1.6, 1.6, 1.6], ll: [1.4, 1.6, 1.4], foot: [1.9, 0.5, 2.4], legX: 1.4, armA: 0.35, neck: -0.5, headZ: -1.0,
  };
  const { root, P } = rig(T, 'BossBloat', D);
  // Head — tiny, sunk forward on the neck roll; jaw hangs open over the sac, drooling bile
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.2, 1.0, 1.2, 0, 0.2, 0.05);
  B(h, 'Jowls', 'SkinDark', 1.4, 0.4, 1.0, 0, -0.25, -0.05);
  B(h, 'Brow', 'SkinDark', 1.2, 0.18, 0.22, 0, 0.42, -0.58);
  eyes(T, h, 0.24, 0.26, -0.6, 0.2, 0.1, 0.04);
  B(h, 'Nose', 'Blood', 0.12, 0.1, 0.03, 0, 0.1, -0.6);
  B(h, 'Maw', 'Blood', 0.9, 0.35, 0.04, 0, -0.35, -0.56);
  B(h, 'MawGlow', 'Bile', 0.5, 0.12, 0.03, 0, -0.42, -0.585);
  for (let i = 0; i < 3; i++) B(h, 'Tooth' + i, 'Teeth', 0.08, i === 1 ? 0.07 : 0.11, 0.03, -0.24 + i * 0.24, -0.22, -0.59);
  B(h, 'Jaw', 'SkinDark', 1.1, 0.25, 0.9, 0, -0.62, -0.35, -0.35, 0, 0);
  [[0.18, 0.3], [-0.22, 0.2], [0.0, 0.34]].forEach(([x, len], i) => B(h, 'BileDrool' + i, 'Bile', 0.06, len, 0.03, x, -0.87 - len / 2, -0.78 + i * 0.02));
  boil(T, h, 'HeadBoil', 0.6, 0.3, 0.05, 0.12, 1, 0);

  // UpperTorso — hunched back, stretched shirt, throat sac, the gut
  const u = P.UpperTorso;
  B(u, 'Back', 'Skin', 4.6, 2.4, 3.0, 0, 0.5, 0.8);
  B(u, 'Lumbar', 'Skin', 4.0, 1.2, 2.4, 0, -1.3, 0.9);
  B(u, 'Hunch', 'Skin', 3.6, 1.0, 2.4, 0, 1.65, 0.55, -0.3, 0, 0);
  S(u, 'HunchBoilRim', 'Flesh', 0.45, 0.5, 2.1, 0.9);
  S(u, 'HunchBoil', 'Bile', 0.35, 0.5, 2.28, 0.95);
  B(u, 'Shoulders', 'Skin', 5.4, 0.9, 2.2, 0, 1.2, -0.1);
  for (const s of [-1, 1]) B(u, N(s) + 'ShoulderCap', 'Skin', 1.0, 0.8, 1.6, s * 3.0, 1.2, -0.1);
  B(u, 'NeckRoll', 'Skin', 2.2, 0.6, 1.6, 0, 1.65, -0.9);
  B(u, 'NeckFold', 'SkinDark', 2.24, 0.05, 1.64, 0, 1.4, -0.9);
  B(u, 'Throat', 'Skin', 1.0, 0.7, 0.9, 0, 1.25, -1.5);
  // throat sac — the spit organ
  S(u, 'SacSkin', 'Skin', 0.72, 0, 0.75, -1.8);
  S(u, 'ThroatSac', 'Bile', 0.7, 0, 0.5, -2.05);
  for (const s of [-1, 1]) S(u, N(s) + 'SacLobe', 'Bile', 0.36, s * 0.55, 0.3, -2.2);
  B(u, 'SacVein0', 'Vein', 0.04, 0.5, 0.03, 0.22, 0.55, -2.74, 0, 0, -0.3);
  B(u, 'SacVein1', 'Vein', 0.04, 0.4, 0.03, -0.25, 0.35, -2.72, 0, 0, 0.5);
  // gut
  B(u, 'GutUpper', 'Skin', 5.2, 2.2, 3.2, 0, -0.3, -0.9);
  B(u, 'GutLow', 'Skin', 4.6, 1.8, 3.0, 0, -1.9, -1.3);
  B(u, 'GutFront', 'Skin', 4.2, 2.8, 0.4, 0, -1.1, -2.45);
  B(u, 'GutDome', 'Skin', 3.2, 2.0, 0.24, 0, -1.3, -2.74);
  for (const s of [-1, 1]) B(u, N(s) + 'GutSide', 'Skin', 0.35, 2.8, 2.6, s * 2.65, -1.2, -1.0);
  B(u, 'UnderFold', 'SkinDark', 4.0, 0.08, 2.6, 0, -2.82, -1.2);
  // split navel — the Core
  S(u, 'NavelRim', 'Flesh', 0.52, 0, -1.4, -2.62);
  S(u, 'Core', 'Core', 0.42, 0, -1.4, -2.86);
  for (const s of [-1, 1]) B(u, N(s) + 'NavelLip', 'Flesh', 0.16, 0.95, 0.14, s * 0.36, -1.4, -3.0, 0, 0, s * 0.12);
  seam(T, u, 'NavelSplit', 0, -2.02, -2.875, 0.45, 0, -1, [0.12]);
  // boils — dome, gut front, sides, back
  [[-0.9, -0.7, 0.26], [0.95, -0.45, 0.2], [-1.05, -1.95, 0.18], [0.85, -2.0, 0.3]].forEach(([x, y, r], i) => boil(T, u, 'BoilDome' + i, x, y, -2.86, r, 0, -1));
  [[-1.85, -0.2, 0.22], [1.9, -1.4, 0.17]].forEach(([x, y, r], i) => boil(T, u, 'BoilGut' + i, x, y, -2.65, r, 0, -1));
  for (const [x, y, z, r] of [[-2.83, -0.6, -1.4, 0.28], [-2.83, -1.9, -0.4, 0.16], [2.83, -1.0, -1.6, 0.22], [2.83, 0.2, -0.3, 0.14]]) boil(T, u, 'BoilSide' + N(x) + (r > 0.2 ? 0 : 1), x, y, z, r, Math.sign(x), 0);
  [[-1.2, 0.6, 0.34], [0.9, 1.0, 0.22], [1.6, -0.1, 0.15]].forEach(([x, y, r], i) => boil(T, u, 'BoilBack' + i, x, y, 2.3, r, 0, 1));
  seam(T, u, 'SplitSeamGut', 1.05, -0.95, -2.865, 0.8, 0, -1, [0.25, 0.15]);
  seam(T, u, 'SplitSeamSide', -2.83, -1.1, -0.9, 1.0, -1, 0, [0.25]);
  seam(T, u, 'SplitSeamBack', -0.4, -0.2, 2.305, 0.7, 0, 1, [0.2]);
  [[-0.55, -2.1, 0.5], [0.3, -0.25, -0.4], [-1.5, -1.2, 0.9]].forEach(([x, y, rz], i) => B(u, 'StretchMark' + i, 'SkinDark', 0.55, 0.035, 0.02, x, y, x > -1.4 && x < 1.4 ? -2.865 : -2.66, 0, 0, rz));
  B(u, 'StretchMarkSide', 'SkinDark', 0.02, 0.035, 0.7, 2.83, -2.1, -1.2, 0.3, 0, 0);
  B(u, 'GutVein0', 'Vein', 0.04, 0.7, 0.02, -0.25, -0.85, -2.865, 0, 0, 0.4);
  B(u, 'GutVein1', 'Vein', 0.04, 0.6, 0.02, 1.6, -0.6, -2.66, 0, 0, -0.5);
  B(u, 'BackVein', 'Vein', 0.04, 0.8, 0.02, 0.3, 0.2, 2.31, 0, 0, 0.6);
  // shirt remains, stretched over the shoulders
  B(u, 'ShirtYoke', 'Cloth', 5.5, 0.1, 2.3, 0, 1.7, -0.1);
  B(u, 'ShirtBack', 'Cloth', 4.0, 1.2, 0.05, 0, 1.0, 2.33);
  for (const s of [-1, 1]) {
    B(u, N(s) + 'ShirtFront', 'Cloth', 1.3, 0.55, 0.05, s * 1.9, 1.38, -1.23);
    B(u, N(s) + 'ShirtShred', 'Cloth', 0.25, s < 0 ? 0.3 : 0.2, 0.04, s * 1.55, s < 0 ? 0.95 : 1.0, -1.24);
  }

  // LowerTorso — the gut's last sag, down to the knees; pants underneath
  const l = P.LowerTorso;
  B(l, 'Hips', 'SkinDark', 3.8, 1.2, 3.0, 0, 0, 0.2);
  B(l, 'Sweatpants', 'ClothDark', 3.9, 0.6, 3.1, 0, -0.3, 0.25);
  B(l, 'Waistband', 'Polymer', 3.94, 0.12, 3.14, 0, 0.0, 0.25);
  B(l, 'GutSag', 'Skin', 3.6, 1.3, 1.6, 0, -1.05, -1.55);
  B(l, 'SagFront', 'Skin', 3.0, 1.0, 0.25, 0, -1.05, -2.45);
  B(l, 'SagTip', 'Skin', 2.6, 0.35, 1.3, 0, -1.8, -1.6);
  B(l, 'SagFold', 'SkinDark', 3.4, 0.06, 0.3, 0, -0.42, -2.5);
  boil(T, l, 'BoilSag0', -0.9, -1.0, -2.575, 0.2, 0, -1);
  boil(T, l, 'BoilSag1', 1.05, -1.3, -2.575, 0.15, 0, -1);
  seam(T, l, 'SplitSeamSag', 0.3, -1.1, -2.58, 0.45, 0, -1, [0.2]);
  B(l, 'SagStretch', 'SkinDark', 0.5, 0.035, 0.02, -0.2, -1.4, -2.585, 0, 0, -0.35);

  // Arms — thin for the bulk, hooked fingers
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Arm', 'Skin', 0.85, 2.7, 0.85);
    B(ua, 'ShoulderFat', 'Skin', 1.25, 0.9, 1.25, 0, 0.9, 0);
    B(ua, 'SleeveStub', 'Cloth', 1.3, 0.45, 1.3, 0, 1.05, 0);
    B(ua, 'SleeveTatter', 'Cloth', 0.3, 0.35, 0.05, s * 0.2, 0.68, -0.66);
    boil(T, ua, 'ArmBoil', s * 0.43, -0.3, 0, 0.12, s, 0);
    B(ua, 'Vein', 'Vein', 0.04, 0.9, 0.03, 0, -0.4, -0.44, 0, 0, 0.15);
    B(la, 'Forearm', 'Skin', 0.75, 2.8, 0.75);
    B(la, 'Wound', 'Flesh', 0.03, 0.6, 0.35, s * 0.39, -0.3, 0);
    B(la, 'WoundOoze', 'Bile', 0.03, 0.45, 0.1, s * 0.405, -0.3, 0);
    B(la, 'Vein', 'Vein', 0.04, 1.0, 0.03, s * 0.12, 0.2, -0.39, 0, 0, 0.2);
    B(hd, 'Palm', 'Skin', 0.8, 0.4, 0.7, 0, 0.25, 0);
    B(hd, 'Knuckles', 'SkinDark', 0.85, 0.18, 0.3, 0, 0.05, -0.25);
    for (let i = 0; i < 3; i++) {
      const x = -0.26 + i * 0.26;
      B(hd, 'Finger' + i, 'SkinDark', 0.13, 0.4, 0.13, x, -0.1, -0.32);
      B(hd, 'Hook' + i, 'Bone', 0.09, 0.28, 0.09, x, -0.4, -0.22, -0.6, 0, 0);
    }
    B(hd, 'Thumb', 'SkinDark', 0.13, 0.35, 0.13, -s * 0.42, 0, -0.15, 0, 0, -s * 0.4);
    B(hd, 'ThumbHook', 'Bone', 0.08, 0.22, 0.08, -s * 0.5, -0.24, -0.1, -0.6, 0, 0);
  }
  // Legs — short, fat, splayed; burst shoes
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Sweatpants', 'ClothDark', 1.6, 1.6, 1.6);
    B(ul, 'PantsRip', 'Skin', 0.5, 0.5, 0.03, s * 0.2, -0.2, -0.815);
    B(ul, 'PantsSeam', 'Polymer', 0.04, 1.5, 0.05, s * 0.81, 0, 0);
    B(ll, 'Calf', 'Skin', 1.3, 1.6, 1.3);
    B(ll, 'PantsCuff', 'ClothDark', 1.45, 0.5, 1.45, 0, 0.55, 0);
    boil(T, ll, 'ShinBoil', s * 0.2, -0.25, -0.65, 0.13, 0, -1);
    B(ll, 'Vein', 'Vein', 0.04, 0.6, 0.02, -s * 0.25, -0.3, -0.66, 0, 0, 0.3);
    B(ll, 'AnkleFold', 'SkinDark', 1.34, 0.06, 1.34, 0, -0.62, 0);
    const a = -s * 0.3, fr = (x, z) => [x * Math.cos(a) + z * Math.sin(a), -x * Math.sin(a) + z * Math.cos(a)];
    const F = (nm, m, w, hh, d, x, y, z) => { const [px, pz] = fr(x, z); B(f, nm, m, w, hh, d, px, y, pz, 0, a, 0); };
    F('Shoe', 'Cloth', 1.6, 0.32, 1.9, 0, 0.02, 0.05);
    F('Sole', 'Polymer', 1.7, 0.12, 2.0, 0, -0.19, 0.05);
    F('BurstToes', 'Skin', 1.0, 0.26, 0.3, 0, -0.04, -1.0);
    for (let i = 0; i < 3; i++) F('Toe' + i, 'SkinDark', 0.26, 0.2, 0.2, -0.3 + i * 0.3, -0.07, -1.2);
  }
  return root;
}

// =========================================================================
// BOSS r20 "THE HOLLOW" — ~11 studs. What crawls out of the Behemoth: raw meat, bone, a vertical rib-jaw
// around a VIOLET Core, long eyeless skull with split hanging jaw, bone scythes on both forearms.
// =========================================================================
// Rx·Ry·p + c (three.js 'XYZ' Euler) — local point on a box rotated (rx, ry, 0)
const xf = (c, rx, ry, p) => {
  const x1 = p[0] * Math.cos(ry) + p[2] * Math.sin(ry), z1 = -p[0] * Math.sin(ry) + p[2] * Math.cos(ry), y1 = p[1];
  return [c[0] + x1, c[1] + y1 * Math.cos(rx) - z1 * Math.sin(rx), c[2] + y1 * Math.sin(rx) + z1 * Math.cos(rx)];
};
// horizontal bar from (x1,z1) to (x2,z2) at height y
const bar = (T, g, n, m, w, h, x1, z1, x2, z2, y) => {
  const dx = x2 - x1, dz = z2 - z1;
  return T.B(g, n, m, w, h, Math.hypot(dx, dz) + 0.1, (x1 + x2) / 2, y, (z1 + z2) / 2, 0, Math.atan2(dx, dz), 0);
};
// curved blade in the Y-Z plane: chain of segments [len, angleFromDown, thick, width], bending toward -Z.
// edge: slot for a sharpened strip on the concave (front) side of segments listed in edgeIdx.
const arc = (T, g, n, x, y, z, segs, edge, edgeIdx = []) => {
  let cy = y, cz = z;
  segs.forEach(([L, a, w, d], i) => {
    const dy = -Math.cos(a), dz = -Math.sin(a), my = cy + dy * L / 2, mz = cz + dz * L / 2;
    T.B(g, n + i, 'Bone', w, L + 0.06, d, x, my, mz, a, 0, 0);
    if (edge && edgeIdx.includes(i)) T.B(g, n + 'Edge' + i, edge, w * 0.6, L * 0.9, 0.06, x, my + Math.sin(a) * (d / 2 + 0.02), mz - Math.cos(a) * (d / 2 + 0.02), a, 0, 0);
    cy += dy * L; cz += dz * L;
  });
};
function BossAbom(THREE) {
  const T = lit(tools(THREE, { Flesh: 0x4a2420, SkinDark: 0x2e1716, Skin: 0x77705f, Blood: 0x1a080b, Bone: 0xc4b99c, Teeth: 0xb3a684, Core: 0xd2a8ff }),
    { Void: [0x8a3cff, 2.4], Core: [0xa050ff, 3.4] }), { B, C, S } = T;
  const D = {
    head: [1.8, 1.6, 2.8], ut: [4.6, 3.4, 3.2], lt: [2.6, 1.0, 2.0], ua: [1.6, 3.0, 1.6], la: [1.9, 3.2, 1.9],
    hand: [1.5, 1.1, 1.4], ul: [1.2, 2.4, 1.2], ll: [1.0, 2.6, 1.0], foot: [1.2, 0.5, 2.2], legX: 1.0, armA: 0.18, neck: -0.3, headZ: -1.2,
  };
  const { root, P } = rig(T, 'BossAbom', D);
  // Head — long eyeless bone skull, crest, lower jaw split in two hanging halves
  const h = P.Head;
  B(h, 'Cranium', 'Bone', 1.3, 0.9, 1.6, 0, 0.25, 0.5);
  B(h, 'CraniumMeat', 'Flesh', 1.4, 0.5, 0.9, 0, -0.05, 0.95);
  B(h, 'Snout', 'Bone', 1.0, 0.6, 1.3, 0, 0.12, -0.65);
  B(h, 'SnoutTip', 'Bone', 0.75, 0.45, 0.2, 0, 0.06, -1.35);
  B(h, 'BrowRidge', 'Bone', 1.4, 0.2, 0.3, 0, 0.5, -0.3);
  B(h, 'Crest', 'Bone', 0.2, 0.5, 2.0, 0, 0.8, 0.2, -0.1, 0, 0);
  B(h, 'CrestBack', 'Bone', 0.18, 0.45, 0.7, 0, 0.85, 1.2, 0.6, 0, 0);
  B(h, 'Maxilla', 'Bone', 0.9, 0.15, 1.2, 0, -0.25, -0.7);
  B(h, 'Tongue', 'Flesh', 0.3, 0.12, 1.0, 0, -0.7, -0.5, -0.6, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'SkullVein', 'Void', 0.03, 0.06, 1.1, s * 0.655, 0.3, 0.45, 0.2, 0, 0);
    B(h, n + 'Masseter', 'SkinDark', 0.3, 0.5, 0.6, s * 0.55, -0.25, 0.3);
    for (let i = 0; i < 3; i++) B(h, n + 'UpperTooth' + i, 'Teeth', 0.1, 0.22, 0.1, s * 0.38, -0.42, -1.15 + i * 0.32);
    const hinge = [s * 0.45, -0.35, 0.2], rx = -0.5, ry = -s * 0.25;
    B(h, n + 'JawHalf', 'Bone', 0.22, 0.26, 1.4, ...xf(hinge, rx, ry, [0, 0, -0.7]), rx, ry, 0);
    B(h, n + 'JawGum', 'Flesh', 0.16, 0.05, 1.2, ...xf(hinge, rx, ry, [0, 0.15, -0.75]), rx, ry, 0);
    [-1.25, -0.85, -0.45].forEach((z, i) => B(h, n + 'JawTooth' + i, 'Teeth', 0.1, 0.22, 0.1, ...xf(hinge, rx, ry, [0, 0.27, z]), rx, ry, 0));
  }

  // UpperTorso — hunched meat, vertical rib-jaw around the Core, spine + shoulder spikes
  const u = P.UpperTorso;
  B(u, 'Back', 'Flesh', 4.0, 2.8, 1.6, 0, 0.2, 0.75);
  B(u, 'Waist', 'Flesh', 2.8, 0.9, 1.8, 0, -1.25, 0.2);
  B(u, 'Hump', 'SkinDark', 3.2, 1.0, 1.6, 0, 1.55, 0.6, -0.3, 0, 0);
  B(u, 'Neck', 'Flesh', 1.2, 0.9, 1.6, 0, 1.7, -0.55, 0.35, 0, 0);
  B(u, 'SpineRidge', 'SkinDark', 0.5, 3.0, 0.25, 0, 0.1, 1.6);
  B(u, 'CavityBack', 'Blood', 1.7, 2.6, 0.1, 0, 0.05, -0.1);
  B(u, 'CavityFloor', 'SkinDark', 1.7, 0.12, 1.0, 0, -1.2, -0.55);
  B(u, 'CavityRoof', 'SkinDark', 1.7, 0.14, 1.0, 0, 1.25, -0.55);
  S(u, 'CoreSac', 'Flesh', 0.52, 0, 0.1, -0.4);
  S(u, 'Core', 'Core', 0.46, 0, 0.1, -0.72);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Trap', 'SkinDark', 1.5, 0.8, 1.8, s * 1.45, 1.3, 0.2);
    B(u, n + 'Pec', 'Flesh', 1.3, 2.4, 1.0, s * 1.45, 0.1, -0.45);
    B(u, n + 'Scapula', 'Bone', 1.0, 1.2, 0.12, s * 1.2, 0.7, 1.58, 0, 0, s * 0.15);
    // rib-jaw: thick ribs run to the split, then curl outward; teeth on the inner edge
    [[0.95, 1.0], [0.35, 1.05], [-0.25, 1.0], [-0.85, 0.85]].forEach(([y, k], i) => {
      bar(T, u, n + 'Rib' + i, 'Bone', 0.28, 0.26, s * 1.85, -0.55, s * 0.95, -1.25, y);
      bar(T, u, n + 'RibCurl' + i, 'Bone', 0.22, 0.22, s * 0.95, -1.25, s * (0.95 + 0.38 * k), -1.25 - 0.5 * k, y);
      if (i < 3) B(u, n + 'RibTooth' + i, 'Teeth', 0.26, 0.1, 0.12, s * 0.78, y, -1.28);
    });
    B(u, n + 'JawGum', 'Flesh', 0.14, 2.2, 0.16, s * 0.9, 0.05, -1.22);
    B(u, n + 'PecVein', 'Void', 0.05, 1.3, 0.03, s * 1.6, -0.1, -0.965, 0, 0, s * 0.3);
    B(u, n + 'CavityVein', 'Void', 0.05, 1.0, 0.03, s * 0.5, 0.65, -0.165, 0, 0, s * 0.6);
    B(u, n + 'BackVein', 'Void', 0.05, 1.4, 0.03, s * 1.0, 0, 1.565, 0, 0, s * 0.3);
    for (const [bx, by, bz, L, b] of [[1.3, 1.65, 0.6, 1.5, 0.35], [2.0, 1.55, 0.3, 1.1, 0.85]]) {
      const th = 0.3, d = [s * Math.sin(b), Math.cos(b) * Math.cos(th), Math.cos(b) * Math.sin(th)];
      B(u, n + 'ShoulderSpike' + (b < 0.5 ? 0 : 1), 'Bone', 0.28, L, 0.28, s * bx + d[0] * L / 2, by + d[1] * L / 2, bz + d[2] * L / 2, th, 0, -s * b);
    }
  }
  [[1.4, 1.5, 0.45], [0.75, 1.3, 0.65], [0.1, 1.1, 0.85], [-0.55, 0.8, 1.0], [-1.15, 0.6, 1.1]].forEach(([y, L, a], i) => {
    const dy = Math.cos(a), dz = Math.sin(a), Lb = L * 0.65;
    B(u, 'SpineSpike' + i, 'Bone', 0.32, Lb, 0.32, 0, y + dy * Lb / 2, 1.7 + dz * Lb / 2, a, 0, 0);
    const Lt = L * 0.45, o = Lb + Lt / 2 - 0.05;
    if (i < 2) B(u, 'SpineSpikeTip' + i, 'Bone', 0.16, Lt, 0.16, 0, y + dy * o, 1.7 + dz * o, a, 0, 0);
  });
  B(u, 'HideShred', 'Skin', 0.8, 0.9, 0.05, -1.65, -0.65, -0.985, 0, 0, 0.12);

  // LowerTorso — pelvis with hip bones breaking through, scraps of the Behemoth's hide
  const l = P.LowerTorso;
  B(l, 'Pelvis', 'Flesh', 2.4, 1.0, 1.8);
  for (const s of [-1, 1]) B(l, N(s) + 'HipBone', 'Bone', 0.3, 0.55, 1.1, s * 1.2, 0.2, 0.05, 0, 0, s * 0.25);
  B(l, 'Sacrum', 'Bone', 0.7, 0.5, 0.25, 0, 0.1, 0.95);
  B(l, 'TailSpike', 'Bone', 0.22, 0.8, 0.22, 0, -0.15, 1.25, 1.0, 0, 0);
  B(l, 'HideShred', 'Skin', 0.7, 0.7, 0.05, 0.6, -0.55, -0.93, 0, 0, -0.1);
  B(l, 'Vein', 'Void', 0.05, 0.7, 0.03, -0.5, 0, -0.915, 0, 0, 0.4);

  // Arms — long; heavy forearms with a bone scythe breaking out past the hand
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Arm', 'Flesh', 1.2, 3.0, 1.2);
    B(ua, 'Deltoid', 'SkinDark', 1.55, 1.1, 1.55, 0, 0.95, 0);
    B(ua, 'Humerus', 'Bone', 0.22, 1.4, 0.22, s * 0.6, -0.4, 0.35);
    B(ua, 'Vein', 'Void', 0.05, 1.4, 0.03, s * 0.1, -0.3, -0.615, 0, 0, 0.15);
    B(la, 'ForearmUpper', 'Flesh', 1.3, 1.4, 1.3, 0, 0.9, 0);
    B(la, 'ForearmMass', 'Flesh', 1.75, 2.0, 1.75, 0, -0.55, 0);
    S(la, 'ElbowBone', 'Bone', 0.26, 0, 1.25, 0.6);
    B(la, 'Vein', 'Void', 0.05, 1.3, 0.03, s * 0.45, -0.45, -0.89, 0, 0, s * 0.35);
    B(la, 'ScytheRoot', 'SkinDark', 0.8, 1.2, 1.1, s * 0.8, -1.0, 0.15);
    B(la, 'ScytheCollar', 'Bone', 0.5, 0.35, 0.75, s * 0.98, -1.45, 0.12);
    B(la, 'ScytheSpur', 'Bone', 0.2, 0.7, 0.24, s * 0.98, -0.98, 0.72, 0.7, 0, 0);
    arc(T, la, 'Scythe', s * 0.98, -1.5, 0.12,
      [[0.9, 0.05, 0.22, 0.55], [0.9, 0.3, 0.2, 0.5], [0.8, 0.7, 0.18, 0.42], [0.7, 1.1, 0.15, 0.32], [0.55, 1.5, 0.12, 0.2]], 'Teeth', [1, 2]);
    B(hd, 'Palm', 'Flesh', 1.1, 0.6, 1.0, 0, 0.2, 0);
    B(hd, 'Knuckles', 'SkinDark', 1.2, 0.3, 0.4, 0, -0.05, -0.35);
    for (let i = 0; i < 3; i++) {
      const x = -0.35 + i * 0.35;
      B(hd, 'Finger' + i, 'SkinDark', 0.2, 0.5, 0.2, x, -0.3, -0.45);
      B(hd, 'Claw' + i, 'Bone', 0.13, 0.35, 0.13, x, -0.62, -0.38, -0.5, 0, 0);
    }
  }
  // Legs — digitigrade: thigh forward, shin back to a high hock, long metatarsal, clawed feet
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Flesh', 1.1, 2.4, 1.1, 0, 0, 0.05, 0.25, 0, 0);
    B(ul, 'Hamstring', 'SkinDark', 0.9, 1.6, 0.3, 0, 0.1, 0.55, 0.25, 0, 0);
    B(ul, 'Femur', 'Bone', 0.18, 1.0, 0.14, s * 0.56, -0.2, -0.1, 0.25, 0, 0);
    B(ul, 'Vein', 'Void', 0.05, 1.1, 0.03, -s * 0.15, 0.1, -0.53, 0.25, 0, s * 0.2);
    B(ll, 'Shin', 'Flesh', 0.85, 1.6, 0.85, 0, 0.45, 0.15, -0.45, 0, 0);
    B(ll, 'Kneecap', 'Bone', 0.45, 0.4, 0.25, 0, 1.05, -0.5);
    B(ll, 'Metatarsal', 'Flesh', 0.6, 1.2, 0.6, 0, -0.79, 0.2, 0.45, 0, 0);
    S(ll, 'Hock', 'Bone', 0.28, 0, -0.27, 0.55);
    B(ll, 'HockSpur', 'Bone', 0.15, 0.5, 0.15, 0, -0.15, 0.85, 1.2, 0, 0);
    B(f, 'Foot', 'Flesh', 0.9, 0.4, 1.3, 0, 0.05, 0.1);
    for (let i = 0; i < 3; i++) {
      const x = (i - 1) * 0.32, ry = -(i - 1) * 0.25;
      B(f, 'Toe' + i, 'SkinDark', 0.25, 0.3, 0.6, x, -0.05, -0.75, 0, ry, 0);
      B(f, 'ToeClaw' + i, 'Bone', 0.14, 0.18, 0.4, x * 1.3, -0.12, -1.2, -0.35, ry, 0);
    }
  }
  return root;
}

export { PAL, tools, rig, eyes, lit, boil, seam, WALKER_D };
export const KIT = { BossBoulder, BossBloat, BossAbom };
