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

const PI = Math.PI; const RAKE = -0.26; // pistol-grip rake about X, same as our Pistol

// ---------------------------------------------------------------------------
// KARAMBIT (replaces the Knuckler, user 2026-11-30): a claw. Short full-tang handle with black scales and brass pins,
// a finger ring at the pommel (the index finger goes through it), a hooked blade curving down out of the front with the
// edge on the inside of the curve. Knife slot.
// Origin = centre of the right hand's grip. Handle along Z, blade out of the front (-Z) curving down (-Y), ring at +Z.
// ---------------------------------------------------------------------------
function Karambit(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'Karambit');
  const H = G(root, 'Handle');
  const BL = G(root, 'Blade');

  // Box spanning two (y,z) points in the YZ plane, long axis = local Z (t = its size across the segment, in plane)
  const bar = (p, name, m, w, t, y1, z1, y2, z2, x = 0, ext = 0.004) => {
    if (z2 < z1) { [y1, y2] = [y2, y1]; [z1, z2] = [z2, z1]; }
    const dy = y2 - y1, dz = z2 - z1;
    return B(p, name, m, w, t, Math.hypot(dy, dz) + ext, x, (y1 + y2) / 2, (z1 + z2) / 2, Math.atan2(-dy, dz), 0, 0);
  };
  const LR = (s) => (s > 0 ? 'R' : 'L');

  // --- Handle: steel full tang between two black scales, three raised grip ribs a side, two brass pins
  B(H, 'Tang', 'SteelDark', 0.012, 0.066, 0.24, 0, 0, 0);
  [-1, 1].forEach((s) => {
    B(H, 'Scale' + LR(s), 'Polymer', 0.017, 0.07, 0.19, s * 0.0145, 0, -0.005);
    [-0.06, -0.01, 0.04].forEach((z, i) => B(H, 'Rib' + LR(s) + (i + 1), 'GripPolymer', 0.004, 0.058, 0.014, s * 0.0245, 0, z));
  });
  [-0.035, 0.065].forEach((z, i) => C(H, 'Pin' + (i + 1), 'Brass', 0.008, 0.052, 0, 0.014, z, 0, 0, PI / 2));
  B(H, 'Bolster', 'Steel', 0.05, 0.078, 0.022, 0, 0, -0.105);
  B(H, 'BolsterWear', 'SteelWorn', 0.051, 0.008, 0.022, 0, 0.035, -0.105);

  // --- Finger ring at the pommel: a steel loop (axis X) on the tang's end, a brass liner inside it
  const ring = G(H, 'Ring');
  const rc = 0.15, N = 14;
  for (let i = 0; i < N; i++) {
    const a1 = (i / N) * 2 * PI, a2 = ((i + 1) / N) * 2 * PI;
    bar(ring, 'Ring' + (i + 1), 'SteelDark', 0.04, 0.024, 0.048 * Math.sin(a1), rc + 0.048 * Math.cos(a1), 0.048 * Math.sin(a2), rc + 0.048 * Math.cos(a2), 0, 0.008);
    bar(ring, 'Liner' + (i + 1), 'Brass', 0.03, 0.004, 0.0375 * Math.sin(a1), rc + 0.0375 * Math.cos(a1), 0.0375 * Math.sin(a2), rc + 0.0375 * Math.cos(a2), 0, 0.006);
  }
  B(ring, 'RingWear', 'SteelWorn', 0.041, 0.006, 0.03, 0, 0, rc + 0.056);

  // --- Blade: a claw. The spine runs on a circle (radius RS, centre below the bolster) from the bolster's top edge,
  // round and down for ~100 deg; the blade tapers to the point; the edge is the inside of the curve.
  const RS = 0.2, y0 = 0.03, z0 = -0.116, cy = y0 - RS, A = 1.75, SEG = 12;
  const at = (r, a) => [cy + r * Math.cos(a), z0 - r * Math.sin(a)];
  const h = (a) => 0.006 + 0.062 * (1 - Math.pow(a / A, 1.5));
  for (let i = 0; i < SEG; i++) {
    const a1 = (i / SEG) * A, a2 = ((i + 1) / SEG) * A, hm = (h(a1) + h(a2)) / 2;
    const p1 = at(RS - hm / 2, a1), p2 = at(RS - hm / 2, a2);
    bar(BL, 'Blade' + (i + 1), 'BladeSteel', 0.018, hm, p1[0], p1[1], p2[0], p2[1], 0, 0.006);
  }
  // the edge bevel: a bright strip just inside the cutting edge, both faces
  const EDGE = 10;
  for (let i = 0; i < EDGE; i++) {
    const a1 = 0.05 + (i / EDGE) * (A - 0.12), a2 = 0.05 + ((i + 1) / EDGE) * (A - 0.12);
    const r1 = RS - h(a1) + 0.005, r2 = RS - h(a2) + 0.005;
    const p1 = at(r1, a1), p2 = at(r2, a2);
    bar(BL, 'Edge' + (i + 1), 'BladeEdge', 0.022, 0.009, p1[0], p1[1], p2[0], p2[1], 0, 0.004);
  }
  // a dark fuller down the middle of the curve, a worn spine with jimping notches by the thumb
  for (let i = 0; i < 5; i++) {
    const a1 = 0.12 + (i / 5) * 0.85, a2 = 0.12 + ((i + 1) / 5) * 0.85;
    const p1 = at(RS - h(a1) * 0.48, a1), p2 = at(RS - h(a2) * 0.48, a2);
    bar(BL, 'Fuller' + (i + 1), 'SteelDark', 0.0186, 0.008, p1[0], p1[1], p2[0], p2[1], 0, 0.004);
  }
  for (let i = 0; i < 4; i++) {
    const a1 = (i / 4) * 1.1, a2 = ((i + 1) / 4) * 1.1;
    const p1 = at(RS - 0.003, a1), p2 = at(RS - 0.003, a2);
    bar(BL, 'Spine' + (i + 1), 'SteelWorn', 0.019, 0.006, p1[0], p1[1], p2[0], p2[1], 0, 0.004);
  }
  for (let i = 0; i < 5; i++) {
    const a = 0.04 + i * 0.045, [y, z] = at(RS + 0.001, a);
    B(BL, 'Jimp' + (i + 1), 'SteelDark', 0.02, 0.005, 0.005, 0, y, z, -a, 0, 0);
  }
  const [by, bz] = at(RS - 0.03, 0.55);
  B(BL, 'BloodSpatter', 'Blood', 0.001, 0.012, 0.02, 0.0095, by, bz, -0.55, 0, 0);

  const tip = at(RS - h(A) / 2, A);
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Tip', 0, tip[0], tip[1]);
  X(root, 'Ring', 0, 0, rc);
  return root;
}

// Preview scene (not converted): the karambit side-on, edge down, over a dark floor.
export function mountScene(THREE, canvas) {
  const R = new THREE.WebGLRenderer({ canvas, antialias: true });
  const s = new THREE.Scene(); s.background = new THREE.Color(0x0c0e11);
  s.add(new THREE.HemisphereLight(0x8a96aa, 0x1c1712, 0.8));
  const k = new THREE.DirectionalLight(0xffdcae, 2.2); k.position.set(-1.5, 2, 1); s.add(k);
  const hero = Karambit(THREE); s.add(hero);
  const c = new THREE.PerspectiveCamera(30, 1, 0.01, 20); c.position.set(-1.6, 0.1, -0.05); c.lookAt(0, -0.06, -0.05);
  let parts = 0; hero.traverse((m) => { if (m.isMesh) parts++; });
  let raf = 0;
  const frame = () => { raf = requestAnimationFrame(frame); hero.rotation.y += 0.004; R.setSize(canvas.clientWidth, canvas.clientHeight, false); c.aspect = canvas.clientWidth / Math.max(1, canvas.clientHeight); c.updateProjectionMatrix(); R.render(s, c); };
  raf = requestAnimationFrame(frame);
  return { parts, dispose() { cancelAnimationFrame(raf); R.dispose(); } };
}

export const KIT = { Karambit };
