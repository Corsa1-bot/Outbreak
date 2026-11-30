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
// KARAMBIT v2 (user 2026-11-30, reference: a CS-style karambit). A deep hooked crescent blade (edge on the inside of
// the curve, a silver edge line), a black curved handle with three finger grooves on the edge side, a ridged back by the
// ring, a raised side panel with two screws, a thumb tab with a red dot at the blade's root, and a finger ring at the
// pommel hanging toward the edge side. The fade (purple -> magenta -> violet, smoky) is put on the blade + ring at build
// (Build/WeaponTidy FIX.Karambit): here they are BladeSteel / Steel so the shape reads on its own.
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

  // --- Handle: a gentle banana curve (the blade's curve carried back), black textured polymer
  // centre line from the ring end (z=+0.13) to the blade root (z=-0.11); it bows up a little in the middle
  const hc = (z) => 0.012 * (1 - Math.pow(z / 0.12, 2));
  const HN = 6, hz = [0.13, 0.09, 0.05, 0.01, -0.03, -0.07, -0.11];
  for (let i = 0; i < HN; i++) {
    bar(H, 'Body' + (i + 1), 'Polymer', 0.05, 0.078, hc(hz[i]), hz[i], hc(hz[i + 1]), hz[i + 1], 0, 0.012);
  }
  // the edge side: three finger lobes between grooves (rounded, axis X), and a front lip by the blade
  [0.07, 0.0, -0.065].forEach((z, i) => C(H, 'Lobe' + (i + 1), 'Polymer', 0.02, 0.05, 0, hc(z) - 0.039, z, 0, 0, PI / 2));
  bar(H, 'FrontLip', 'Polymer', 0.05, 0.024, hc(-0.1) - 0.04, -0.104, hc(-0.1) - 0.062, -0.118, 0, 0.004);
  // raised side panels (smooth, a shade lighter) with two screws each side
  [-1, 1].forEach((s) => {
    bar(H, 'Panel' + LR(s), 'GripPolymer', 0.006, 0.03, hc(0.08) + 0.006, 0.08, hc(-0.05) + 0.006, -0.05, s * 0.026, 0.004);
    [0.06, -0.03].forEach((z, i) => C(H, 'Screw' + LR(s) + (i + 1), 'SteelWorn', 0.0065, 0.004, s * 0.0298, hc(z) + 0.006, z, 0, 0, PI / 2));
  });
  // ridged back: five ribs across the spine side by the ring
  for (let i = 0; i < 5; i++) {
    const z = 0.125 - i * 0.017;
    B(H, 'BackRib' + (i + 1), 'Polymer', 0.046, 0.012, 0.008, 0, hc(z) + 0.043, z);
  }
  // thumb tab over the blade root, with the red dot
  bar(H, 'ThumbTab', 'Polymer', 0.03, 0.03, 0.045, -0.095, 0.062, -0.116, 0, 0.006);
  C(H, 'RedDot', 'RedPaint', 0.0055, 0.032, 0, 0.058, -0.108, 0, 0, PI / 2);

  // --- Finger ring at the pommel, hanging toward the edge side; the fade goes on it at build
  const ring = G(H, 'Ring');
  const rcy = -0.035, rcz = 0.19, N = 16, RO = 0.064, RI = 0.04, RM = (RO + RI) / 2;
  for (let i = 0; i < N; i++) {
    const a1 = (i / N) * 2 * PI, a2 = ((i + 1) / N) * 2 * PI;
    bar(ring, 'Ring' + (i + 1), 'Steel', 0.038, RO - RI, rcy + RM * Math.sin(a1), rcz + RM * Math.cos(a1),
      rcy + RM * Math.sin(a2), rcz + RM * Math.cos(a2), 0, 0.009);
  }
  // the neck joining the ring to the handle end
  bar(ring, 'RingNeck', 'Steel', 0.036, 0.05, 0.0, 0.12, rcy + 0.02, rcz - RM, 0, 0.01);

  // --- Blade: a deep crescent. The spine runs on a circle (radius RS) from the handle's top front, curving down for
  // ~80 deg; the blade is widest near its root and tapers to a fine point; the edge is the inside of the curve.
  const RS = 0.3, y0 = 0.04, z0 = -0.11, cy = y0 - RS, A = 1.42, SEG = 28;
  const at = (r, a) => [cy + r * Math.cos(a), z0 - r * Math.sin(a)];
  const h = (a) => 0.004 + 0.112 * (1 - Math.pow(a / A, 2.2)) * (1 + 0.12 * Math.sin((PI * a) / A));
  for (let i = 0; i < SEG; i++) {
    const a1 = (i / SEG) * A, a2 = ((i + 1) / SEG) * A, hm = (h(a1) + h(a2)) / 2;
    const p1 = at(RS - hm / 2, a1), p2 = at(RS - hm / 2, a2);
    bar(BL, 'Blade' + (i + 1), 'BladeSteel', 0.016, hm, p1[0], p1[1], p2[0], p2[1], 0, 0.003);
  }
  // the root: blade steel down into the handle's front so nothing gaps at the joint
  B(BL, 'Root', 'BladeSteel', 0.016, 0.1, 0.03, 0, y0 - 0.05, -0.1);
  // the silver edge line along the inside of the curve, both faces
  const EDGE = 26;
  for (let i = 0; i < EDGE; i++) {
    const a1 = 0.02 + (i / EDGE) * (A - 0.05), a2 = 0.02 + ((i + 1) / EDGE) * (A - 0.05);
    const p1 = at(RS - h(a1) + 0.0015, a1), p2 = at(RS - h(a2) + 0.0015, a2);
    bar(BL, 'Edge' + (i + 1), 'BladeEdge', 0.0185, 0.011, p1[0], p1[1], p2[0], p2[1], 0, 0.004);
  }
  // a fine silver tip, like the reference's bare point
  const t1 = at(RS - h(A - 0.12) / 2, A - 0.12), t2 = at(RS - h(A) / 2, A);
  bar(BL, 'TipSilver', 'BladeEdge', 0.017, 0.012, t1[0], t1[1], t2[0], t2[1], 0, 0.004);

  const tip = at(RS - h(A) / 2, A);
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Tip', 0, tip[0], tip[1]);
  X(root, 'Ring', 0, rcy, rcz);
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
