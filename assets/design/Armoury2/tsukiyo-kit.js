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

// ─────────────────────────────────────────────────────────────────────────────
// TSUKIYO 月夜 — "moonlit night". Main-slot two-handed katana.
// Origin = right-hand grip centre. Handle along +Z, blade toward -Z, edge -Y, spine +Y.
// ─────────────────────────────────────────────────────────────────────────────
function Tsukiyo(THREE) {
  const { B, C, S, G, X } = tools(THREE);
  const root = G(null, 'Tsukiyo');
  const handle = G(root, 'Handle');
  const blade = G(root, 'Blade');

  // Box along a line in the YZ plane (at fixed x). off = shift along the line's +normal (spine-ward).
  const seg = (p, name, m, t, h, y1, z1, y2, z2, off = 0, ext = 0, x = 0) => {
    const dy = y2 - y1, dz = z2 - z1, len = Math.hypot(dy, dz), a = Math.atan2(dy, -dz);
    return B(p, name, m, t, h, len + ext, x, (y1 + y2) / 2 + Math.cos(a) * off, (z1 + z2) / 2 + Math.sin(a) * off, a, 0, 0);
  };
  // Ring/arc of boxes in the XY plane (normal Z). rf/wf give centre radius and radial width per angle.
  const arcZ = (p, name, m, cx, cy, z, d, a0, a1, n, rf, wf) => {
    for (let i = 0; i < n; i++) {
      const th = a0 + (a1 - a0) * (i + 0.5) / n, r = rf(th), w = wf(th);
      const len = 2 * r * Math.sin(Math.abs(a1 - a0) / n / 2) * 1.12 + 0.002;
      B(p, name + (i + 1), typeof m === 'function' ? m(i) : m, len, w, d, cx + r * Math.cos(th), cy + r * Math.sin(th), z, 0, 0, th + PI / 2);
    }
  };
  // Rounded rectangle prism along Z (6 parts).
  const rrect = (p, name, m, w, h, d, r, x, y, z) => {
    const g = G(p, name, x, y, z);
    B(g, name + '_Wide', m, w, h - 2 * r, d); B(g, name + '_Tall', m, w - 2 * r, h, d);
    for (const sx of [-1, 1]) for (const sy of [-1, 1])
      C(g, name + '_Corner' + (sx > 0 ? 'R' : 'L') + (sy > 0 ? 'T' : 'B'), m, r, d, sx * (w / 2 - r), sy * (h / 2 - r), 0, PI / 2, 0, 0);
    return g;
  };
  // Stadium prism along local Z (3 parts): w wide, h tall (h > w).
  const stad = (p, name, m, w, h, d, x, y, z, rx = 0) => {
    const g = G(p, name, x, y, z, rx);
    B(g, name + '_Core', m, w, h - w, d);
    C(g, name + '_Top', m, w / 2, d, 0, (h - w) / 2, 0, PI / 2);
    C(g, name + '_Bot', m, w / 2, d, 0, -(h - w) / 2, 0, PI / 2);
    return g;
  };
  const wMoon = (th) => 0.003 + 0.017 * Math.pow((1 - Math.cos(th)) / 2, 1.4); // crescent width, fat at θ=π

  // ── BLADE: 14 sori segments + kissaki ──────────────────────────────────────
  const N = 14, K = 0.0068, LK = 0.2, TIPY = -0.014, Z0 = -0.18, Y0 = 0.055;
  const ang = (i) => K * (i + 0.5), aK = K * (N + 0.5);
  let sc = 0; for (let i = 0; i < N; i++) sc += Math.cos(ang(i));
  const L = (2.55 + Z0 - (0.014 * Math.sin(aK) + LK * Math.cos(aK))) / sc; // lands the tip at z = -2.55
  const P = [{ y: Y0, z: Z0 }]; // spine line
  for (let i = 0; i < N; i++) P.push({ y: P[i].y + L * Math.sin(ang(i)), z: P[i].z - L * Math.cos(ang(i)) });
  const hAt = (i) => 0.11 - 0.03 * (i + 0.5) / N;
  const segs = [], SE = N * L - 0.35; // bo-hi stops 0.35 before the yokote
  for (let i = 0; i < N; i++) {
    const h = hAt(i), Ls = L * 1.04, sh = 0.36 * h, eh = 0.16 * h, n = 'Blade' + (i + 1), s0 = i * L, s1 = s0 + L;
    const s = G(blade, 'Seg' + (i + 1), 0, (P[i].y + P[i + 1].y) / 2, (P[i].z + P[i + 1].z) / 2, ang(i)); segs.push(s);
    const lz = (v) => (i + 0.5) * L - v; // arc length -> local z
    const gT = -(sh - 0.016), gB = -(sh - 0.004), gc = (gT + gB) / 2; // 0.012 groove band just spine-side of the shinogi
    B(s, n + '_Mune', 'BladeSteel', 0.019, 0.009, Ls, 0, -0.0045, 0);
    B(s, n + '_Ji', 'BladeSteel', 0.024, -0.009 - gT, L, 0, (-0.009 + gT) / 2, 0);
    B(s, n + '_JiLip', 'BladeSteel', 0.024, 0.004, L, 0, -sh + 0.002, 0);
    if (SE > s0) {
      const g1 = Math.min(s1, SE), ga = s0 - (i > 0 ? 0.05 * L : 0), gb = g1 + (g1 === s1 ? 0.05 * L : 0);
      B(s, n + '_BoHi', 'SteelDark', 0.017, 0.012, gb - ga, 0, gc, lz((ga + gb) / 2)).receiveShadow = false;
    }
    if (SE < s1) { const f0 = Math.max(s0, SE); B(s, n + '_JiFill', 'BladeSteel', 0.024, 0.0125, s1 - f0, 0, gc, lz((f0 + s1) / 2)); }
    B(s, n + '_Shinogi', 'Steel', 0.027, 0.004, Ls, 0, -sh, 0);
    B(s, n + '_Hira', 'BladeSteel', 0.0195, 0.84 * h - sh, Ls, 0, -(sh + 0.84 * h) / 2, 0);
    B(s, n + '_Edge', 'BladeEdge', 0.011, eh, Ls, 0, -h + eh / 2, 0);
    B(s, n + '_Hamon', 'Hamon', 0.021, 0.018, L * 1.06, 0, -0.84 * h + 0.008, 0); // continuous frosty base strip
  }
  // notare: rounded bumps on the hamon strip, alternating 0.016 / 0.008 every 0.05
  for (let q = 0, sb = 0.125; sb < N * L - 0.02; q++, sb += 0.05) {
    const i = Math.min(N - 1, Math.floor(sb / L));
    C(segs[i], 'Hamon_Notare' + (q + 1), 'Hamon', q % 2 ? 0.008 : 0.016, 0.021, 0, -0.84 * hAt(i) + 0.016, (i + 0.5) * L - sb, 0, 0, PI / 2);
  }
  // one small dried spatter, +X face mid-blade
  { const s = segs[5], h = hAt(5);
    B(s, 'Blood_Streak', 'Blood', 0.0012, 0.006, 0.022, 0.0111, -0.55 * h, 0.01, 0.5, 0, 0);
    B(s, 'Blood_Drop1', 'Blood', 0.0012, 0.005, 0.005, 0.0111, -0.47 * h, -0.012);
    B(s, 'Blood_Drop2', 'Blood', 0.0012, 0.003, 0.004, 0.0111, -0.63 * h, 0.03); }
  X(segs[7], 'EdgeMid', 0, -hAt(7), 0);

  // Kissaki (local frame: spine at y=0, tip toward -z). Body rays converge on the tip; fukura edge follows a smooth curve.
  const E = P[N], k = G(blade, 'Kissaki', 0, E.y, E.z, aK);
  const hk = hAt(N - 1), ys = -0.36 * hk, TZ = -LK;
  const yE = (z) => { const u = Math.min(1, -z / LK); return TIPY + (-hk - TIPY) * Math.sqrt(Math.max(0, 1 - Math.pow(u, 2.2))); };
  const NF = 9, F = [];
  for (let j = 0; j <= NF; j++) { const u = 1 - Math.pow(1 - j / NF, 1.6), z = -LK * u; F.push(j === 0 ? [-hk, 0.004] : j === NF ? [TIPY, TZ] : [yE(z), z]); }
  [[-0.005, 0.010, 0.019, 'Mune'], [-0.015, 0.012, 0.024, 'Ji1'], [ys + 0.006, 0.012, 0.024, 'Ji2'],
   [ys - 0.006, 0.012, 0.0195, 'Hira1'], [-0.0445, 0.012, 0.0195, 'Hira2'], [-0.054, 0.012, 0.0195, 'Hira3'], [-hk + 0.019, 0.012, 0.0195, 'Hira4']]
    .forEach(([y, h, t, nm]) => seg(k, 'Kissaki_' + nm, 'BladeSteel', t, h, y, 0.004, TIPY, TZ, 0, -0.008));
  const lnD = (y, z) => { const ay = -hk + 0.013, dy = TIPY - ay, dz = TZ; return Math.abs((y - ay) * dz - z * dy) / Math.hypot(dy, dz); };
  for (let c = 0; c < NF; c++) {
    const [y1, z1] = F[c], [y2, z2] = F[c + 1], u = -((z1 + z2) / 2) / LK;
    seg(k, 'Fukura_Edge' + (c + 1), 'BladeEdge', 0.011, 0.013, y1, z1, y2, z2, 0.0065);
    const hf = Math.max(lnD(y1, z1), lnD(y2, z2)) - 0.011 + 0.006;
    if (hf > 0.003 && c < NF - 1) seg(k, 'Fukura_Fill' + (c + 1), 'BladeSteel', 0.0195, hf, y1, z1, y2, z2, 0.011 + hf / 2, 0.002);
    if (u < 0.72) seg(k, 'Boshi' + (c + 1), 'Hamon', 0.021, 0.017, y1, z1, y2, z2, 0.011 + 0.0085, 0.003);
  }
  seg(k, 'Kissaki_KoShinogi', 'Steel', 0.026, 0.004, ys, 0.004, TIPY, TZ, 0, -0.03);
  B(k, 'Yokote', 'Steel', 0.026, hk - 0.013 + ys, 0.004, 0, (ys - hk + 0.013) / 2, 0);
  X(k, 'Tip', 0, TIPY, TZ);

  // ── HANDLE: habaki, tsuba, seppa, fuchi, tsuka, kashira ────────────────────
  const hb = G(handle, 'Habaki');
  B(hb, 'Habaki_Body', 'Gold', 0.040, 0.124, 0.07, 0, 0, -0.2025);
  B(hb, 'Habaki_Nose', 'Gold', 0.033, 0.118, 0.022, 0, 0, -0.2485);
  for (const sx of [1, -1]) for (let j = 0; j < 6; j++) {
    const z0 = -0.176 - j * 0.0075;
    seg(hb, 'Habaki_File' + (sx > 0 ? 'R' : 'L') + (j + 1), 'Brass', 0.0016, 0.0024, 0.05, z0, -0.05, z0 - 0.022, 0, 0, sx * 0.0204);
  }

  const ts = G(handle, 'Tsuba', 0, 0, -0.15);
  C(ts, 'Tsuba_Plate', 'SteelDark', 0.17, 0.025, 0, 0, 0, PI / 2);
  arcZ(ts, 'Tsuba_Rim', (i) => (i === 5 || i === 6 ? 'SteelWorn' : 'SteelDark'), 0, 0, 0, 0.036, 0, 2 * PI, 24, () => 0.159, () => 0.022);
  const MX = -0.074, MY = 0.068, MR = 0.046, wM = (t) => 0.004 + 0.022 * Math.pow((1 - Math.cos(t)) / 2, 1.3);
  C(ts, 'Moon_Shadow', 'Rubber', MR, 0.027, MX, MY, 0, PI / 2);
  arcZ(ts, 'Moon', 'Silver', MX, MY, 0, 0.032, 0.9, 2 * PI - 0.9, 14, (t) => MR - wM(t) / 2, wM);
  // hitsu-ana: kozuka slot (left) + kogai slot with pinched waist (right)
  B(ts, 'Kozuka_Hitsu', 'Rubber', 0.012, 0.022, 0.0262, -0.042, 0, 0);
  C(ts, 'Kozuka_Hitsu_Top', 'Rubber', 0.006, 0.0262, -0.042, 0.011, 0, PI / 2);
  C(ts, 'Kozuka_Hitsu_Bot', 'Rubber', 0.006, 0.0262, -0.042, -0.011, 0, PI / 2);
  B(ts, 'Kogai_Hitsu', 'Rubber', 0.008, 0.02, 0.0262, 0.042, 0, 0);
  C(ts, 'Kogai_Hitsu_Top', 'Rubber', 0.0075, 0.0262, 0.042, 0.010, 0, PI / 2);
  C(ts, 'Kogai_Hitsu_Bot', 'Rubber', 0.0075, 0.0262, 0.042, -0.010, 0, PI / 2);
  const cloud = (name, cx, cy, s) => {
    B(ts, name + '_Base', 'Rubber', 0.05 * s, 0.014 * s, 0.027, cx, cy - 0.008 * s, 0);
    [[-0.019, 0, 0.015, PI / 2 - 0.1, PI - 0.15], [0, 0.008, 0.019, 0.3, PI - 0.3], [0.02, -0.001, 0.014, 0.15, PI / 2 + 0.1]]
      .forEach(([dx, dy, r, a0, a1], j) => {
        C(ts, name + '_Puff' + (j + 1), 'Rubber', r * s, 0.027, cx + dx * s, cy + dy * s, 0, PI / 2);
        arcZ(ts, name + '_Rim' + (j + 1) + '_', 'Silver', cx + dx * s, cy + dy * s, 0, 0.0285, a0, a1, 3, () => r * s + 0.001, () => 0.004);
      });
    B(ts, name + '_Line', 'Silver', 0.054 * s, 0.003, 0.0285, cx + 0.004 * s, cy - 0.016 * s, 0);
  };
  cloud('CloudA', 0.07, -0.075, 1.05);
  cloud('CloudB', 0.068, 0.07, 0.9);
  stad(handle, 'Seppa_Blade', 'Gold', 0.052, 0.13, 0.005, 0, 0, -0.165);
  stad(handle, 'Seppa_Grip', 'Gold', 0.052, 0.13, 0.005, 0, 0, -0.135);
  rrect(handle, 'Fuchi', 'Gold', 0.080, 0.096, 0.0325, 0.016, 0, 0, -0.11625);

  rrect(handle, 'Tsuka_Same', 'Same', 0.070, 0.086, 0.755, 0.014, 0, 0, 0.2775);
  const tk = G(handle, 'Tsukamaki'), NP = 10, pitch = 0.755 / NP, zS = -0.1, Hy = 0.044;
  for (let i = 0; i < NP; i++) {
    const zc = zS + (i + 0.5) * pitch;
    for (const sx of [1, -1]) {
      const sd = sx > 0 ? 'R' : 'L';
      seg(tk, 'Ito_' + sd + (i + 1) + 'A', 'Ito', 0.008, 0.021, Hy, zc - pitch / 2, -Hy, zc + pitch / 2, 0, 0.004, sx * 0.039);
      seg(tk, 'Ito_' + sd + (i + 1) + 'B', 'Ito', 0.008, 0.021, -Hy, zc - pitch / 2, Hy, zc + pitch / 2, 0, 0.004, sx * 0.0405);
    }
  }
  for (let i = 0; i <= NP; i++) {
    const z = zS + i * pitch;
    B(tk, 'Ito_Spine' + (i + 1), 'Ito', 0.088, 0.008, 0.026, 0, 0.047, z);
    B(tk, 'Ito_Edge' + (i + 1), 'Ito', 0.088, 0.008, 0.026, 0, -0.047, z);
  }
  const menuki = (name, sx, z) => {
    const g = G(handle, name, sx * 0.0375, 0, z);
    B(g, name + '_Base', 'Gold', 0.006, 0.026, 0.05);
    [-0.016, 0, 0.016].forEach((dz, j) => S(g, name + '_Boss' + (j + 1), 'Gold', j === 1 ? 0.010 : 0.008, sx * 0.003, j === 1 ? 0.003 : -0.002, dz));
  };
  menuki('Menuki_Omote', 1, zS + 4 * pitch);
  menuki('Menuki_Ura', -1, zS + 5 * pitch);
  C(handle, 'Mekugi', 'WoodLight', 0.0065, 0.092, 0, 0, zS + pitch, 0, 0, PI / 2);

  rrect(handle, 'Kashira', 'SteelDark', 0.082, 0.098, 0.045, 0.018, 0, 0, 0.6775);
  C(handle, 'Kashira_MoonShadow', 'Rubber', 0.024, 0.002, 0, 0, 0.7005, PI / 2);
  arcZ(handle, 'Kashira_Moon', 'Silver', 0, 0, 0.7012, 0.003, 0.95, 2 * PI - 0.95, 9, (t) => 0.024 - 0.35 * wMoon(t), (t) => 0.7 * wMoon(t));
  C(handle, 'Shitodome', 'Gold', 0.0075, 0.088, 0, 0, 0.672, 0, 0, PI / 2);
  B(handle, 'Kashira_Wear', 'SteelWorn', 0.04, 0.003, 0.03, 0, 0.0495, 0.68);

  // ── SAYA (modelled sheathed; displaced below the sword for display — zero its position to sheath) ──
  const saya = G(root, 'Saya');
  const spineAt = (z) => {
    for (let i = 0; i < N; i++) if (z <= P[i].z && z >= P[i + 1].z) return P[i].y + (P[i + 1].y - P[i].y) * (P[i].z - z) / (P[i].z - P[i + 1].z);
    return z > P[0].z ? P[0].y : P[N].y;
  };
  const sy = (z) => spineAt(z) - 0.05;
  for (let j = 0; j < 7; j++) {
    const A = P[2 * j], Q = P[2 * j + 2], a = Math.atan2(Q.y - A.y, -(Q.z - A.z));
    const g = G(saya, 'Saya_Seg' + (j + 1), 0, (A.y + Q.y) / 2, (A.z + Q.z) / 2, a);
    stad(g, 'Saya_Body' + (j + 1), 'Lacquer', 0.054, hAt(2 * j + 0.5) + 0.04, Math.hypot(Q.y - A.y, Q.z - A.z) * 1.03, 0, -0.05, 0);
  }
  const dY = Math.sin(aK), dZ = -Math.cos(aK);
  stad(saya, 'Saya_Tip', 'Lacquer', 0.054, 0.12, 0.25, 0, E.y + dY * 0.125, E.z + dZ * 0.125, aK).children.forEach((c) => (c.position.y -= 0.05));
  const kj = G(saya, 'Kojiri', 0, E.y + dY * 0.245, E.z + dZ * 0.245, aK);
  stad(kj, 'Kojiri_Cap', 'Gold', 0.06, 0.126, 0.05, 0, -0.05, 0);
  stad(kj, 'Kojiri_End', 'Gold', 0.05, 0.114, 0.012, 0, -0.05, -0.031);
  stad(saya, 'Koiguchi', 'Gold', 0.06, 0.152, 0.035, 0, Y0 - 0.05, -0.185);
  B(saya, 'Koiguchi_Mouth', 'Rubber', 0.026, 0.114, 0.002, 0, Y0 - 0.05, -0.1665);
  const angAt = (z) => { for (let i = 0; i < N; i++) if (z >= P[i + 1].z) return ang(i); return aK; };
  // camera-facing side is -X: kurikata, sageo and moon inlay live there
  const kz = -0.40, ky = sy(kz) - 0.012;
  B(saya, 'Kurikata', 'Lacquer', 0.016, 0.026, 0.05, -0.035, ky, kz);
  C(saya, 'Kurikata_Shitodome', 'Gold', 0.006, 0.018, -0.035, ky, kz, 0, 0, PI / 2);
  // sageo: flat braided band, two turns round the knob, then a short hanging loop
  [[-0.031, 0.14], [-0.0375, -0.12]].forEach(([x, r], j) => {
    const g = G(saya, 'Sageo_Wrap' + (j + 1), x, ky, kz, r), n = 'Sageo_Wrap' + (j + 1);
    B(g, n + '_Top', 'Ito', 0.005, 0.004, 0.058, 0, 0.015, 0);
    B(g, n + '_Bot', 'Ito', 0.005, 0.004, 0.058, 0, -0.015, 0);
    B(g, n + '_Fwd', 'Ito', 0.005, 0.034, 0.004, 0, 0, -0.027);
    B(g, n + '_Aft', 'Ito', 0.005, 0.034, 0.004, 0, 0, 0.027);
  });
  const lx = -0.034, lTop = ky - 0.014, lBot = ky - 0.09, lr = 0.016, sw = 0.008;
  [[-1, 'Fwd'], [1, 'Aft']].forEach(([d, nm]) => {
    const z1 = kz + d * lr, z2 = kz + sw + d * lr;
    seg(saya, 'Sageo_Strap' + nm, 'Ito', 0.004, 0.014, lTop, z1, lBot, z2, 0, 0.004, lx);
    for (let r = 0; r < 6; r++) {
      const t = (r + 0.5) / 6;
      B(saya, 'Sageo_Braid' + nm + (r + 1), 'Ito', 0.0015, 0.0025, 0.014, lx - 0.0025, lTop + (lBot - lTop) * t, z1 + (z2 - z1) * t, r % 2 ? 0.6 : -0.6, 0, 0);
    }
  });
  for (let c = 0; c < 4; c++) {
    const t0 = (c / 4) * PI, t1 = ((c + 1) / 4) * PI;
    seg(saya, 'Sageo_Loop' + (c + 1), 'Ito', 0.004, 0.014, lBot - lr * Math.sin(t0), kz + sw - lr * Math.cos(t0), lBot - lr * Math.sin(t1), kz + sw - lr * Math.cos(t1), 0, 0.004, lx);
  }
  // three faint lacquer seams
  [-0.78, -1.62, -2.12].forEach((z, j) => {
    const i = Math.max(0, Math.min(N - 1, Math.floor((Z0 - z) / L)));
    stad(saya, 'Saya_Seam' + (j + 1), 'Polymer', 0.0565, hAt(i) + 0.0425, 0.004, 0, sy(z), z, angAt(z));
  });
  { const cz = -1.25, cy = sy(cz), R = 0.04, n = 10, a0 = 0.95, a1 = 2 * PI - 0.95, wS = (t) => 0.004 + 0.02 * Math.pow((1 - Math.cos(t)) / 2, 1.3);
    const pt = (t) => { const r = R - wS(t) / 2; return [cy + r * Math.sin(t), cz - r * Math.cos(t)]; };
    for (let i = 0; i < n; i++) {
      const t0 = a0 + (a1 - a0) * i / n, t1 = a0 + (a1 - a0) * (i + 1) / n, [y1, z1] = pt(t0), [y2, z2] = pt(t1);
      seg(saya, 'Saya_Moon' + (i + 1), 'Silver', 0.002, wS((t0 + t1) / 2), y1, z1, y2, z2, 0, 0.003, -0.0275);
    } }
  saya.position.set(0, -0.40, 0);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'LeftGrip', 0, 0, 0.55);
  return root;
}

// ─────────────────────────────────────────────────────────────────────────────
// Scene: turntable (side-on, edge down, tip left) + two close-ups. scene(THREE, hostEl, opts)
// ─────────────────────────────────────────────────────────────────────────────
export function scene(THREE, host, opts = {}) {
  const o = { spin: 0.22, saya: true, ...opts };
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.setScissorTest(true); renderer.setClearColor(0x1a1f27);
  Object.assign(renderer.domElement.style, { display: 'block', width: '100%', height: '100%' });
  host.appendChild(renderer.domElement);

  const pmrem = new THREE.PMREMGenerator(renderer), es = new THREE.Scene();
  es.add(new THREE.Mesh(new THREE.BoxGeometry(10, 10, 10), new THREE.MeshBasicMaterial({ color: 0x0c0f14, side: THREE.BackSide })));
  const panel = (c, w, h, x, y, z) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: c, side: THREE.DoubleSide })); m.position.set(x, y, z); m.lookAt(0, 0, 0); es.add(m); };
  panel(new THREE.Color(2.2, 2.4, 3.0), 3, 1.4, -2.5, 3.5, 1);
  panel(new THREE.Color(3.0, 1.5, 0.5), 4, 0.6, 3, 0.6, -3);
  panel(new THREE.Color(0.9, 0.95, 1.1), 6, 0.4, -1, -1.2, 4.5);
  const env = pmrem.fromScene(es, 0.035).texture;

  const stage = (shadow) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(0x07090c); sc.environment = env;
    sc.add(new THREE.HemisphereLight(0x8090b0, 0x0a0806, 0.35));
    const moon = new THREE.DirectionalLight(0xc6d4ff, 2.2); moon.position.set(-2.5, 4, 0.6); sc.add(moon, moon.target); moon.target.position.set(0, 0, -0.92);
    const sodium = new THREE.DirectionalLight(0xffa850, 1.4); sodium.position.set(2.5, 1.2, -4); sc.add(sodium);
    const pivot = new THREE.Group(); pivot.position.set(0, 0, -0.92); sc.add(pivot);
    const hold = new THREE.Group(); hold.position.set(0, 0, 0.92); pivot.add(hold);
    const kit = Tsukiyo(THREE); hold.add(kit);
    if (shadow) {
      moon.castShadow = true; moon.shadow.mapSize.set(2048, 2048);
      Object.assign(moon.shadow.camera, { left: -2.4, right: 2.4, top: 2.4, bottom: -2.4, near: 0.5, far: 12 }); moon.shadow.bias = -0.0004;
    }
    return { sc, pivot, hold, kit };
  };
  const main = stage(true), c1 = stage(false), c2 = stage(false);
  [c1, c2].forEach((s) => (s.kit.getObjectByName('Saya').visible = false));
  const floorY = -0.62;
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.ShadowMaterial({ opacity: 0.5 }));
  ground.rotation.x = -PI / 2; ground.position.set(0, floorY, -0.92); ground.receiveShadow = true; main.sc.add(ground);
  const grid = new THREE.GridHelper(8, 8, 0x3a4352, 0x1d232c); grid.position.set(0, floorY + 0.001, -0.92); main.sc.add(grid);
  const knife = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.04, 0.85), new THREE.MeshStandardMaterial({ color: 0x6a6d72, roughness: 0.7 }));
  knife.name = 'KnifeRef'; knife.position.set(0, floorY + 0.022, -0.25); knife.castShadow = true; main.hold.add(knife);

  const camM = new THREE.PerspectiveCamera(30, 1, 0.05, 50), cam1 = new THREE.PerspectiveCamera(34, 1, 0.01, 20), cam2 = new THREE.PerspectiveCamera(30, 1, 0.01, 20);
  c2.kit.updateMatrixWorld(true);
  const tip = c2.kit.getObjectByName('Tip').getWorldPosition(new THREE.Vector3());
  const t2 = tip.clone().add(new THREE.Vector3(0, -0.035, 0.11)), t1 = new THREE.Vector3(0, 0, -0.1);

  let W = 1, H = 1;
  const resize = () => { W = Math.max(1, host.clientWidth); H = Math.max(1, host.clientHeight); renderer.setSize(W, H, false); };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();
  const view = (sc, cam, x, y, w, h) => { cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.setViewport(x, y, w, h); renderer.setScissor(x, y, w, h); renderer.render(sc, cam); };
  const clock = new THREE.Clock(); let raf = 0, spinT = 0, last = 0;
  const loop = () => {
    raf = requestAnimationFrame(loop);
    if (host.clientWidth !== W || host.clientHeight !== H || W <= 1) resize();
    const t = clock.getElapsedTime(), dt = t - last; last = t; spinT += dt * o.spin;
    main.pivot.rotation.y = spinT;
    main.kit.getObjectByName('Saya').visible = o.saya;
    const split = Math.round(H * 0.38), mh = H - split, aspect = W / mh, th = Math.tan((30 * PI / 180) / 2);
    const dist = Math.max(0.6 / th, 1.95 / (th * aspect));
    camM.position.set(-dist, -0.2 + dist * 0.12, -0.92); camM.lookAt(0, -0.2, -0.92);
    const ph = 0.55 * Math.sin(t * 0.32) - 0.25;
    cam1.position.copy(t1).add(new THREE.Vector3(-Math.cos(ph), 0.3, Math.sin(ph)).multiplyScalar(0.74)); cam1.lookAt(t1);
    const ph2 = 0.18 * Math.sin(t * 0.27);
    cam2.position.copy(t2).add(new THREE.Vector3(-Math.cos(ph2) * 0.5, 0.1, Math.sin(ph2) * 0.5)); cam2.lookAt(t2);
    renderer.setViewport(0, 0, W, H); renderer.setScissor(0, 0, W, H); renderer.clear();
    const hw = Math.floor(W / 2);
    view(main.sc, camM, 0, split + 1, W, mh - 1);
    view(c1.sc, cam1, 0, 0, hw - 1, split);
    view(c2.sc, cam2, hw + 1, 0, W - hw - 1, split);
  };
  loop();
  const count = (obj) => { let n = 0; obj.traverse((c) => c.isMesh && n++); return n; };
  const sayaParts = count(main.kit.getObjectByName('Saya'));
  return {
    parts: count(main.kit) - sayaParts, sayaParts,
    set: (p) => Object.assign(o, p),
    dispose: () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); env.dispose(); pmrem.dispose(); renderer.domElement.remove(); },
  };
}

export const KIT = { Tsukiyo };
