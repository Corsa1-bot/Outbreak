// Outbreak Models — Mystery Box prop. 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7 (box-kit.js)

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  Accent: [0xd9a21b, 0.6, 0], Furniture: [0x2b2b2b, 0.75, 0], Brass: [0xb88e40, 0.35, 0.6],
  Rope: [0x8a7550, 0.95, 0], Glow: [0xfff0c8, 0.4, 0],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
      if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }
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

/* ---------------- MYSTERY BOX ----------------
   Long weathered weapons crate on a pallet. Origin = pallet bottom centre (floor).
   Pallet y 0..0.35. Body x ±3.4, z ±1.2, y 0.35..2.35 (walls 0.1). Lid y 2.36..2.56 (+banding to 2.61).
   Front = -Z. Lid hinges on its back top edge (y 2.56, z 1.2); rotation.x > 0 opens it. */
function MysteryBox(THREE) {
  const T = tools(THREE, { Furniture: 0x4f5a34, Accent: 0xb88e40 });
  let { B, C, S, G, X } = T;
  const AX = PI / 2;
  const W = 6.8, D = 2.4, Y0 = 0.35, Y1 = 2.35, HX = W / 2, HZ = D / 2, PH = 0.5;
  const root = G(null, 'MysteryBox');
  const cr = G(root, 'Crate');

  // ---- Plank walls (front/back run along X, ends along Z) + dark gap strips
  const jit = [0, 0.012, -0.01, 0.018];
  for (const [n, s] of [['Front', -1], ['Back', 1]]) {
    for (let i = 0; i < 4; i++) {
      B(cr, n + 'Plank' + (i + 1), 'Furniture', W - (i % 2) * 0.02, PH - 0.02, 0.1, (i % 2) * 0.01, Y0 + PH / 2 + i * PH, s * (HZ - 0.05 + jit[i]));
      if (i) B(cr, n + 'Gap' + i, 'Polymer', W - 0.04, 0.024, 0.08, 0, Y0 + i * PH, s * (HZ - 0.06));
    }
    B(cr, n + 'GrainA', 'Wood', 2.2, 0.012, 0.006, s * -1.0, Y0 + 0.62, s * (HZ + 0.003));
    B(cr, n + 'GrainB', 'Wood', 1.6, 0.012, 0.006, s * 0.6, Y0 + 1.33, s * (HZ + 0.006));
    B(cr, n + 'GrainC', 'Wood', 1.2, 0.012, 0.006, s * 2.2, Y0 + 1.84, s * (HZ + 0.003));
    B(cr, n + 'Inner', 'Hair', W - 0.2, Y1 - Y0 - 0.1, 0.01, 0, (Y0 + Y1) / 2 + 0.05, s * (HZ - 0.105));
  }
  for (const [n, s] of [['Left', -1], ['Right', 1]]) {
    for (let i = 0; i < 4; i++) {
      B(cr, n + 'EndPlank' + (i + 1), 'Furniture', 0.1, PH - 0.02, D - 0.2, s * (HX - 0.05 + jit[3 - i]), Y0 + PH / 2 + i * PH, 0);
      if (i) B(cr, n + 'EndGap' + i, 'Polymer', 0.08, 0.024, D - 0.22, s * (HX - 0.06), Y0 + i * PH, 0);
    }
    B(cr, n + 'Inner', 'Hair', 0.01, Y1 - Y0 - 0.1, D - 0.2, s * (HX - 0.105), (Y0 + Y1) / 2 + 0.05, 0);
  }
  B(cr, 'Floor', 'Hair', W - 0.2, 0.1, D - 0.2, 0, Y0 + 0.05, 0);
  [[-1.8, 0.3, 0.5], [-0.9, -0.4, -0.3], [0.2, 0.2, 1.2], [1.1, -0.5, 2.0], [2.2, 0.35, -0.9], [-2.6, -0.1, 2.6]].forEach(([x, z, ry], i) =>
    B(cr, 'Straw' + (i + 1), 'Rope', 0.5, 0.012, 0.02, x, Y0 + 0.106, z, 0, ry));

  // ---- Steel edge banding (12 edges) + corner brackets with rivets
  const bt = 0.07, o = 0.015;
  for (const y of [Y0, Y1]) for (const z of [-HZ, HZ]) B(cr, 'BandX' + (y === Y0 ? 'Bot' : 'Top') + (z < 0 ? 'Front' : 'Back'), 'SteelDark', W, bt, bt, 0, y + (y === Y0 ? -o : -bt / 2 + 0.02), z + Math.sign(z) * o);
  for (const y of [Y0, Y1]) for (const x of [-HX, HX]) B(cr, 'BandZ' + (y === Y0 ? 'Bot' : 'Top') + (x < 0 ? 'Left' : 'Right'), 'SteelDark', bt, bt, D, x + Math.sign(x) * o, y + (y === Y0 ? -o : -bt / 2 + 0.02), 0);
  for (const x of [-HX, HX]) for (const z of [-HZ, HZ]) B(cr, 'BandY' + (x < 0 ? 'L' : 'R') + (z < 0 ? 'Front' : 'Back'), 'SteelDark', bt, Y1 - Y0, bt, x + Math.sign(x) * o, (Y0 + Y1) / 2, z + Math.sign(z) * o);
  for (const y of [Y0, Y1]) for (const x of [-HX, HX]) for (const z of [-HZ, HZ]) {
    const sx = Math.sign(x), sz = Math.sign(z), sy = y === Y0 ? -1 : 1;
    const n = 'Corner' + (sx < 0 ? 'L' : 'R') + (sz < 0 ? 'F' : 'B') + (sy < 0 ? 'Bot' : 'Top');
    B(cr, n, 'Steel', 0.26, 0.26, 0.26, x - sx * 0.1, y - sy * 0.1 + (sy > 0 ? -0.02 : 0), z - sz * 0.1);
    C(cr, n + 'RivetA', 'SteelDark', 0.022, 0.02, x - sx * 0.12, y - sy * 0.13, z + sz * 0.035, AX);
    C(cr, n + 'RivetB', 'SteelDark', 0.022, 0.02, x + sx * 0.035, y - sy * 0.13, z - sz * 0.12, 0, 0, AX);
  }
  // ---- Two vertical straps (front + back) with rivets
  for (const sx of [-1.7, 1.7]) for (const sz of [-1, 1]) {
    const n = 'Strap' + (sx < 0 ? 'L' : 'R') + (sz < 0 ? 'Front' : 'Back');
    B(cr, n, 'SteelDark', 0.14, Y1 - Y0, 0.03, sx, (Y0 + Y1) / 2, sz * (HZ + 0.015));
    [0.6, 1.35, 2.1].forEach((y, i) => C(cr, n + 'Rivet' + (i + 1), 'Steel', 0.02, 0.016, sx, y, sz * (HZ + 0.035), AX));
  }

  // ---- Rope handles on both ends
  for (const [n, s] of [['Left', -1], ['Right', 1]]) {
    const ex = s * (HX + 0.03);
    for (const [en, ez] of [['A', -0.35], ['B', 0.35]]) {
      C(cr, n + 'Eyelet' + en, 'Steel', 0.055, 0.05, ex, 1.75, ez, 0, 0, AX);
      C(cr, n + 'EyeletHole' + en, 'Polymer', 0.025, 0.054, ex, 1.75, ez, 0, 0, AX);
    }
    const pts = [[1.74, -0.35], [1.47, -0.24], [1.43, 0.0], [1.47, 0.24], [1.74, 0.35]];
    const rx = ex + s * 0.03;
    for (let i = 0; i < 4; i++) {
      const [y0, z0] = pts[i], [y1, z1] = pts[i + 1], dy = y1 - y0, dz = z1 - z0, len = Math.hypot(dy, dz) + 0.04;
      B(cr, n + 'Rope' + (i + 1), 'Rope', 0.05, 0.05, len, rx, (y0 + y1) / 2, (z0 + z1) / 2, Math.atan2(-dy / len, dz / len));
    }
    S(cr, n + 'KnotA', 'Rope', 0.04, ex + s * 0.045, 1.75, -0.35);
    S(cr, n + 'KnotB', 'Rope', 0.04, ex + s * 0.045, 1.75, 0.35);
  }

  // ---- Front: QPanel, stencil blanks, hasp + open padlock
  const qframe = (p, n, cx, cy, cz, axis) => {
    const f = 0.04, q = 0.9;
    if (axis === 'z') {
      B(p, n, 'Glow', q, q, 0.02, cx, cy, cz);
      B(p, n + 'FrameTop', 'Polymer', q + 2 * f, f, 0.03, cx, cy + q / 2 + f / 2, cz);
      B(p, n + 'FrameBottom', 'Polymer', q + 2 * f, f, 0.03, cx, cy - q / 2 - f / 2, cz);
      B(p, n + 'FrameLeft', 'Polymer', f, q, 0.03, cx - q / 2 - f / 2, cy, cz);
      B(p, n + 'FrameRight', 'Polymer', f, q, 0.03, cx + q / 2 + f / 2, cy, cz);
    } else {
      B(p, n, 'Glow', q, 0.02, q, cx, cy, cz);
      B(p, n + 'FrameFront', 'Polymer', q + 2 * f, 0.03, f, cx, cy, cz - q / 2 - f / 2);
      B(p, n + 'FrameBack', 'Polymer', q + 2 * f, 0.03, f, cx, cy, cz + q / 2 + f / 2);
      B(p, n + 'FrameLeft', 'Polymer', f, 0.03, q, cx - q / 2 - f / 2, cy, cz);
      B(p, n + 'FrameRight', 'Polymer', f, 0.03, q, cx + q / 2 + f / 2, cy, cz);
    }
  };
  qframe(cr, 'QPanelFront', 0, 1.3, -(HZ + 0.012), 'z');
  qframe(cr, 'QPanelBack', 0, 1.3, HZ + 0.012, 'z');
  B(cr, 'StencilBlankA', 'Cloth', 1.0, 0.42, 0.01, -2.6, 1.85, -(HZ + 0.006));
  B(cr, 'StencilBlankB', 'Cloth', 0.8, 0.3, 0.01, 2.55, 0.9, -(HZ + 0.006));
  B(cr, 'HaspPlate', 'Steel', 0.18, 0.32, 0.025, 0, 2.17, -(HZ + 0.0125));
  C(cr, 'HaspKnuckle', 'SteelDark', 0.025, 0.2, 0, 2.33, -(HZ + 0.02), 0, 0, AX);
  B(cr, 'HaspSlot', 'Polymer', 0.12, 0.05, 0.004, 0, 2.12, -(HZ + 0.027));
  C(cr, 'HaspRivetA', 'SteelDark', 0.015, 0.012, -0.055, 2.27, -(HZ + 0.028), AX);
  C(cr, 'HaspRivetB', 'SteelDark', 0.015, 0.012, 0.055, 2.27, -(HZ + 0.028), AX);
  B(cr, 'StaplePostL', 'SteelDark', 0.025, 0.025, 0.07, -0.04, 2.12, -(HZ + 0.06));
  B(cr, 'StaplePostR', 'SteelDark', 0.025, 0.025, 0.07, 0.04, 2.12, -(HZ + 0.06));
  B(cr, 'StapleBar', 'SteelDark', 0.105, 0.025, 0.025, 0, 2.12, -(HZ + 0.095));
  const pl = G(cr, 'Padlock', -0.045, 2.0, -(HZ + 0.095), 0, 0.15);
  C(pl, 'ShackleLongLeg', 'Steel', 0.012, 0.15, 0, 0.065, 0);
  const sk = G(pl, 'ShackleTop', 0, 0.145, 0, 0, 0.9);
  B(sk, 'ShackleBar', 'Steel', 0.1, 0.024, 0.024, 0.05, 0, 0);
  C(sk, 'ShackleShortLeg', 'Steel', 0.012, 0.06, 0.1, -0.03, 0);
  B(pl, 'PadlockBody', 'Brass', 0.17, 0.14, 0.065, 0.05, -0.07, 0);
  B(pl, 'PadlockBand', 'SteelDark', 0.174, 0.016, 0.069, 0.05, -0.02, 0);
  C(pl, 'Keyhole', 'Polymer', 0.012, 0.004, 0.05, -0.09, -0.034, AX);
  B(pl, 'KeySlot', 'Polymer', 0.006, 0.025, 0.004, 0.05, -0.108, -0.034);
  C(pl, 'ShackleHole', 'Polymer', 0.014, 0.004, 0.1, 0.0005, 0);
  // Body-side hinge leaves (back)
  for (const hx of [-2.3, 2.3]) {
    const n = 'HingeLeafBody' + (hx < 0 ? 'L' : 'R');
    B(cr, n, 'Steel', 0.32, 0.26, 0.02, hx, 2.2, HZ + 0.02);
    C(cr, n + 'ScrewA', 'SteelDark', 0.016, 0.012, hx - 0.1, 2.15, HZ + 0.034, AX);
    C(cr, n + 'ScrewB', 'SteelDark', 0.016, 0.012, hx + 0.1, 2.15, HZ + 0.034, AX);
  }

  // ---- Lid (pivot = back top edge)
  const LY = 2.56, LZ = HZ;
  const ld = G(root, 'Lid', 0, LY, LZ);
  const r = (x, y, z) => [x, y - LY, z - LZ];
  const lj = [0, 0.01, -0.012, 0.008];
  for (let i = 0; i < 4; i++) {
    const zc = -HZ + 0.3 + i * 0.6;
    B(ld, 'LidPlank' + (i + 1), 'Furniture', W - (i % 2) * 0.02, 0.2 + lj[i], 0.58, ...r((i % 2) * 0.01, 2.46 + lj[i] / 2, zc));
    if (i) B(ld, 'LidGap' + i, 'Polymer', W - 0.04, 0.18, 0.024, ...r(0, 2.46, -HZ + i * 0.6));
  }
  B(ld, 'LidGrainA', 'Wood', 1.8, 0.006, 0.012, ...r(-2.0, 2.563, -0.95));
  B(ld, 'LidGrainB', 'Wood', 1.4, 0.006, 0.012, ...r(1.9, 2.563, 0.35));
  B(ld, 'LidBandFront', 'SteelDark', W + 0.03, 0.06, bt, ...r(0, 2.565, -HZ - o));
  B(ld, 'LidBandBack', 'SteelDark', W + 0.03, 0.06, bt, ...r(0, 2.565, HZ + o));
  B(ld, 'LidBandLeft', 'SteelDark', bt, 0.06, D, ...r(-HX - o, 2.565, 0));
  B(ld, 'LidBandRight', 'SteelDark', bt, 0.06, D, ...r(HX + o, 2.565, 0));
  B(ld, 'LidCornerPlate', 'Accent', 0.34, 0.012, 0.34, ...r(HX - 0.16, 2.6, -HZ + 0.16));
  C(ld, 'LidCornerRivetA', 'SteelDark', 0.018, 0.012, ...r(HX - 0.08, 2.61, -HZ + 0.25));
  C(ld, 'LidCornerRivetB', 'SteelDark', 0.018, 0.012, ...r(HX - 0.25, 2.61, -HZ + 0.08));
  for (const hx of [-2.3, 2.3]) {
    const n = 'Hinge' + (hx < 0 ? 'L' : 'R');
    B(ld, n + 'Leaf', 'Steel', 0.32, 0.02, 0.26, ...r(hx, 2.575, HZ - 0.15));
    C(ld, n + 'Knuckle', 'SteelDark', 0.045, 0.34, ...r(hx, LY, LZ), 0, 0, AX);
    C(ld, n + 'ScrewA', 'SteelDark', 0.016, 0.012, ...r(hx - 0.1, 2.588, HZ - 0.2));
    C(ld, n + 'ScrewB', 'SteelDark', 0.016, 0.012, ...r(hx + 0.1, 2.588, HZ - 0.2));
  }
  qframe(ld, 'QPanelLid', ...r(0, 2.571, 0), 'y');

  // ---- Pallet: pale weathered pine (its own tools so only the pallet is lighter); the crate's dark Wood read as a
  // near-black blob on the bare pallet before power (Last Stop review: Diner + PoolDeck spots)
  const PT = tools(THREE, { Wood: 0xa88a62 });
  const pa = G(root, 'Pallet');
  const B0 = B;
  B = (g, n, slot, ...a) => (slot === 'Wood' ? PT.B : B0)(g, n, slot, ...a);
  [-1.05, 0, 1.05].forEach((z, i) => {
    B(pa, 'Runner' + (i + 1), 'Wood', 7.0, 0.22, 0.3, 0, 0.11, z);
    if (i !== 1) for (const nx of [-1.8, 1.8]) B(pa, 'RunnerNotch' + (i + 1) + (nx < 0 ? 'L' : 'R'), 'Hair', 1.0, 0.1, 0.004, nx, 0.05, z + Math.sign(z) * 0.151);
  });
  for (let i = 0; i < 7; i++) {
    const x = -3.25 + i * (6.5 / 6);
    B(pa, 'Slat' + (i + 1), 'Wood', 0.5, 0.13, 2.6 + (i % 3 === 1 ? -0.02 : 0), x, 0.285 + (i % 2 ? -0.005 : 0), i === 4 ? 0.015 : 0);
    for (const z of [-1.05, 1.05]) C(pa, 'Nail' + (i + 1) + (z < 0 ? 'F' : 'B'), 'SteelDark', 0.018, 0.006, x, 0.351, z);
  }
  B(pa, 'WornChipA', 'SkinDark', 0.18, 0.04, 0.12, -3.3, 0.33, -1.25);
  B(pa, 'WornChipB', 'SkinDark', 0.14, 0.06, 0.04, 1.2, 0.18, -1.2);
  B(pa, 'WornChipC', 'SkinDark', 0.04, 0.08, 0.2, 3.49, 0.12, 0.6);
  B = B0;

  X(root, 'LidHinge', 0, LY, LZ);
  X(root, 'GunRise', 0, Y1, 0);
  X(root, 'LightAt', 0, Y1 - 0.4, 0);
  return root;
}

export const KIT = { MysteryBox };
