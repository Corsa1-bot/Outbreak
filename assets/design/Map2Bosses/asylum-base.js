// Outbreak — Map 2 (Blackwell Asylum) bosses + zombies: shared base. PAL / tools / rig / eyes / lit / boil / seam
// copied from the Map 1 bosses kit (ref-bosses-kit.js), plus xf / bar / arc and the new asylum slots.
// Every asylum kit file imports from here:  import { PAL, tools, rig, eyes, lit, N, xf, bar, arc, seam } from './asylum-base.js';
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
  // new slots (Map 2, Blackwell Asylum bosses + zombies). Glows: ECT (cyan arc), Serum (sedative violet),
  // Toxin (experiment green), KeyCore (gold), Lamp (warm bulb white). Never a red glow (moderation: reads as blood).
  Canvas: [0xcfc8b2, 0.95, 0], CanvasDirty: [0x9c947c, 1, 0], Gown: [0x8fa3a0, 0.95, 0], GownDark: [0x5e6e6c, 1, 0],
  Scrubs: [0xb9c2bd, 0.95, 0], Bandage: [0xd8d2c0, 1, 0], Rubber: [0x2b2522, 0.55, 0], Coat: [0x5c5349, 0.95, 0], CoatWear: [0x8a7c6a, 1, 0],
  CoatLining: [0x4a2c2a, 0.85, 0], Brass: [0xb08d48, 0.35, 0.8], Chrome: [0xa9adb0, 0.3, 0.75], Rust: [0x6b4530, 0.9, 0.2],
  Scar: [0x9a7f76, 0.75, 0], Stitch: [0x1e1a17, 0.9, 0],
  ECT: [0x7ff3ff, 0.3, 0], Serum: [0xd99bff, 0.3, 0], Toxin: [0xb4ff5a, 0.35, 0], KeyCore: [0xffd27a, 0.3, 0.3], Lamp: [0xfff1c8, 0.3, 0],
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
const GLOW = { Bile: [0x62b81e, 1.15], Core: [0xff3a0a, 2.2], Tumor: [0xff9a28, 2.0], Visor: [0x0e2a3c, 0.55],
  ECT: [0x2fd8ff, 2.6], Serum: [0xb04dff, 2.4], Toxin: [0x7cff1e, 2.2], KeyCore: [0xffae2a, 2.6], Lamp: [0xffe6a0, 1.6] };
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
// Behemoth-sized reference (Map 1 r5 boss) for scale in previews: ~10.5 studs
const BEHEMOTH_D = {
  head: [2.3, 2.2, 2.3], ut: [5.2, 3.2, 3.4], lt: [3.0, 0.9, 2.0], ua: [1.7, 3.2, 1.7], la: [1.5, 3.3, 1.5], hand: [1.9, 1.35, 1.7],
  ul: [1.15, 2.1, 1.15], ll: [0.95, 2.2, 0.95], foot: [1.4, 0.5, 1.9], legX: 1.0, armA: 0.12, neck: -0.35, headZ: -0.8,
};
export { PAL, tools, rig, eyes, lit, boil, seam, N, xf, bar, arc, WALKER_D, BEHEMOTH_D };
