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
// FIREBREAK — the station's emergency fire axe, ripped out of the cabinet. Main-slot two-hander.
// Origin = right-hand grip centre. Handle along Z, head toward -Z (eye at z = -2.35), edge -Y, pick +Y.
// ─────────────────────────────────────────────────────────────────────────────
function Firebreak(THREE) {
  const { B, C, S, G, X } = tools(THREE, { WoodLight: 0x9a7a52 });
  const root = G(null, 'Firebreak');
  const handle = G(root, 'Handle');
  const head = G(root, 'Head', 0, 0, -2.35);
  const UP = new THREE.Vector3(0, 1, 0);

  // Box of section w (X) x d (Z) whose long axis runs a -> b; ext = extra overlap length.
  const bar = (p, name, m, w, d, a, b, ext = 0) => {
    const A = new THREE.Vector3(...a), E = new THREE.Vector3(...b), dir = E.clone().sub(A), len = dir.length();
    const o = B(p, name, m, w, len + ext, d, (A.x + E.x) / 2, (A.y + E.y) / 2, (A.z + E.z) / 2);
    o.quaternion.setFromUnitVectors(UP, dir.normalize()); return o;
  };
  // Stadium prism along Z (3 parts): w wide (X), h tall (Y), d long.
  const stad = (p, name, m, w, h, d, z, rx = 0) => {
    const g = G(p, name, 0, 0, z, rx);
    B(g, name + '_Core', m, w, h - w, d);
    C(g, name + '_Top', m, w / 2, d, 0, (h - w) / 2, 0, PI / 2);
    C(g, name + '_Bot', m, w / 2, d, 0, -(h - w) / 2, 0, PI / 2);
    return g;
  };

  // ── HANDLE: ash shaft, knob, grip tape, property tag, red sleeve, hazard band ──
  stad(handle, 'Shaft', 'WoodLight', 0.075, 0.10, 2.64, -1.125); // z +0.195 .. -2.445
  stad(handle, 'Knob_Flare', 'WoodLight', 0.084, 0.11, 0.07, 0.215);
  stad(handle, 'Knob', 'WoodLight', 0.098, 0.128, 0.07, 0.28);
  stad(handle, 'Knob_End', 'WoodLight', 0.088, 0.116, 0.022, 0.32);
  C(handle, 'Lanyard_Grommet', 'SteelDark', 0.017, 0.1, 0, 0, 0.28, 0, 0, PI / 2);
  C(handle, 'Lanyard_Hole', 'Rubber', 0.011, 0.102, 0, 0, 0.28, 0, 0, PI / 2);
  for (const sx of [-1, 1]) bar(handle, 'Knob_Grain' + (sx < 0 ? 'L' : 'R'), 'WoodDark', 0.002, 0.006, [sx * 0.0494, 0.006, 0.25], [sx * 0.0494, -0.003, 0.31]);
  // ash grain: 6 long wavy bands per side (3 rotated segments each), laid radially on the stadium surface
  const surf = (sx, a, z) => {
    const fl = Math.abs(a) <= 0.3, th = fl ? 0 : Math.sign(a) * (Math.abs(a) - 0.3), r = 0.0387;
    return { p: [sx * r * Math.cos(th), fl ? a / 0.3 * 0.0125 : Math.sign(a) * 0.0125 + r * Math.sin(th), z], n: sx > 0 ? th : PI - th };
  };
  const GR = [[[-1.05, -1.12, -0.98, -1.06], [-1.50, -1.12, -0.74, -0.34]], [[-0.62, -0.55, -0.68, -0.60], [-1.44, -1.05, -0.70, -0.28]],
    [[-0.20, -0.12, -0.24, -0.15], [-1.52, -1.18, -0.82, -0.46]], [[0.18, 0.26, 0.14, 0.22], [-1.30, -0.95, -0.62, -0.27]],
    [[0.60, 0.54, 0.66, 0.58], [-1.52, -1.10, -0.76, -0.40]], [[1.02, 1.09, 0.96, 1.04], [-1.40, -1.02, -0.66, -0.30]]];
  for (const sx of [-1, 1]) GR.forEach(([as, zs], b) => {
    for (let i = 0; i < 3; i++) {
      const sh = sx < 0 ? (b % 2 ? 0.06 : -0.03) : 0, a0 = sx < 0 ? 0.05 - as[i] : as[i], a1 = sx < 0 ? 0.05 - as[i + 1] : as[i + 1];
      const z0 = Math.max(-1.52, Math.min(-0.27, zs[i] + sh)), z1 = Math.max(-1.52, Math.min(-0.27, zs[i + 1] + sh));
      const A = surf(sx, a0, z0), E = surf(sx, a1, z1);
      bar(handle, 'Grain' + (sx < 0 ? 'L' : 'R') + (b + 1) + '_' + (i + 1), 'WoodDark', 0.003, 0.007, A.p, E.p, 0.012)
        .quaternion.multiply(new THREE.Quaternion().setFromAxisAngle(UP, (A.n + E.n) / 2));
    }
  });
  stad(handle, 'Hand_Wear', 'Wood', 0.0765, 0.1015, 0.16, -0.65); // darker worn patch under the left hand
  bar(handle, 'Grain_Top', 'WoodDark', 0.008, 0.002, [0.002, 0.0503, -1.50], [-0.003, 0.0503, -0.30]);
  bar(handle, 'Grain_Bot', 'WoodDark', 0.008, 0.002, [-0.002, -0.0503, -1.42], [0.003, -0.0503, -0.40]);

  // grip tape: base wrap + tilted overlap ridges
  stad(handle, 'Tape_Wrap', 'Tape', 0.081, 0.106, 0.45, -0.025);
  for (let i = 0; i < 9; i++) stad(handle, 'Tape_Ring' + (i + 1), 'Tape', 0.086, 0.111, 0.012, -0.228 + i * 0.05, 0.16);

  // property tag (the label): riveted steel plate, one raised chevron, on the camera side
  const tg = G(handle, 'Tag', -0.0375, 0, -0.37);
  B(tg, 'Tag_Plate', 'Steel', 0.004, 0.034, 0.11, -0.002, 0, 0);
  for (const j of [-1, 1]) C(tg, 'Tag_Rivet' + (j < 0 ? 'A' : 'B'), 'SteelWorn', 0.0055, 0.004, -0.0045, 0, j * 0.043, 0, 0, PI / 2);
  for (const j of [-1, 1]) bar(tg, 'Tag_Chevron' + (j < 0 ? 'A' : 'B'), 'SteelDark', 0.002, 0.007, [-0.0045, j * 0.011, 0.016], [-0.0045, 0, -0.01], 0.006);

  // cracked red sleeve, upper third, chips showing ash
  stad(handle, 'Paint_Sleeve', 'RedPaint', 0.082, 0.107, 0.545, -1.8025);
  [[-1, 0.003, -1.62, 0.016, 0.04], [-1, -0.004, -1.93, 0.012, 0.026], [-1, -0.006, -1.545, 0.014, 0.03], [1, 0.002, -1.70, 0.014, 0.03]]
    .forEach(([sx, y, z, h, l], i) => B(handle, 'Paint_Chip' + (i + 1), 'WoodLight', 0.001, h, l, sx * 0.0414, y, z));
  B(handle, 'Paint_ChipTop', 'WoodLight', 0.01, 0.001, 0.05, 0, 0.0539, -1.58);
  bar(handle, 'Paint_Crack1', 'WoodDark', 0.0012, 0.0018, [-0.0415, 0.009, -1.66], [-0.0415, -0.006, -1.75]);
  bar(handle, 'Paint_Crack2', 'WoodDark', 0.0012, 0.0018, [-0.0415, -0.004, -1.943], [-0.0415, 0.009, -2.0]);
  bar(handle, 'Paint_Crack3', 'WoodDark', 0.0012, 0.0018, [0.0415, 0.002, -1.715], [0.0415, -0.008, -1.80]);

  // hazard band under the head: yellow base, three black blocks (7 alternating)
  stad(handle, 'Hazard_Band', 'Hazard', 0.084, 0.109, 0.18, -2.165);
  for (let k = 0; k < 3; k++) stad(handle, 'Hazard_Block' + (k + 1), 'Tape', 0.087, 0.112, 0.0257, -2.075 - 0.0257 * (1.5 + 2 * k));

  // ── HEAD (local: eye centred on the handle axis) ───────────────────────────
  B(head, 'Eye_Body', 'RedPaint', 0.118, 0.15, 0.17);
  B(head, 'Eye_Collar_Grip', 'Steel', 0.124, 0.156, 0.02, 0, 0, 0.079);
  B(head, 'Eye_Collar_Top', 'Steel', 0.124, 0.156, 0.02, 0, 0, -0.079);
  B(head, 'Eye_Collar_Wear', 'SteelWorn', 0.004, 0.03, 0.016, -0.0625, 0.04, 0.079);
  B(head, 'Wedge', 'Steel', 0.012, 0.086, 0.008, 0, 0, -0.097);
  C(head, 'Wedge_Ring', 'SteelWorn', 0.008, 0.008, 0.02, 0.026, -0.097, PI / 2);
  B(head, 'Pick_Neck', 'RedPaint', 0.096, 0.05, 0.12, 0, 0.09, 0.005);
  for (const sx of [-1, 1]) bar(head, 'Shoulder' + (sx < 0 ? 'L' : 'R'), 'RedPaint', 0.026, 0.156, [sx * 0.044, -0.07, 0], [sx * 0.012, -0.16, 0]);

  // blade: straight-sided fan, 0.17 at the eye -> 0.50 at the edge (y = -0.50, 0.45 below the handle)
  const zP = (y) => 0.085 + 0.388 * (-0.075 - y);
  [-0.075, -0.151, -0.227, -0.303, -0.379].forEach((y, i) => B(head, 'Blade_Body' + (i + 1), 'RedPaint', 0.05, 0.076, 2 * zP(y), 0, y - 0.038, 0));
  // slanted end pieces: outer face on the straight toe (-Z) / heel (+Z) line, inset from it by 'inset'
  const slant = (name, m, w, d, y1, y2, inset) => {
    const z1 = zP(y1) - inset, z2 = zP(y2) - inset, l = Math.hypot(y2 - y1, z2 - z1), ny = -(z2 - z1) / l, nz = (y2 - y1) / l;
    for (const sz of [-1, 1]) bar(head, name + (sz < 0 ? 'Toe' : 'Heel'), m, w, d,
      [0, y1 + ny * d / 2, sz * (z1 + nz * d / 2)], [0, y2 + ny * d / 2, sz * (z2 + nz * d / 2)]);
  };
  slant('Blade_End', 'RedPaint', 0.05, 0.045, -0.05, -0.455, 0);
  // raised steel cheek plate (both faces, 0.012 proud), red rim left round it
  [-0.21, -0.289, -0.368].forEach((y, i) => B(head, 'Cheek' + (i + 1), 'Steel', 0.074, 0.0793, 2 * (zP(y) - 0.02), 0, y - 0.03965, 0));
  slant('Cheek_End', 'Steel', 0.074, 0.04, -0.21, -0.448, 0.02);
  // polished bevel: one strip per side along the whole edge, polished toe/heel corners
  const bx = 0.037, bh = 0.05, tb = 0.008, lb = Math.hypot(bx, bh), ra = Math.atan2(bx, bh);
  for (const sx of [-1, 1]) B(head, 'Edge_Bevel' + (sx < 0 ? 'L' : 'R'), 'BladeEdge', tb, lb, 0.46,
    sx * bx / 2 - sx * (bh / lb) * tb / 2, -0.5 + bh / 2 + (bx / lb) * tb / 2, 0, 0, 0, -sx * ra);
  slant('Edge_Corner', 'BladeEdge', 0.04, 0.026, -0.43, -0.5, 0);
  // marking: one raised red sawtooth plate per cheek (3 big teeth), rivets, wear
  for (const sx of [-1, 1]) {
    const s = sx < 0 ? 'L' : 'R', x = sx * 0.0405;
    B(head, 'Mark_Band' + s, 'RedPaint', 0.008, 0.06, 0.28, x, -0.385, 0);
    for (let t = 0; t < 3; t++) B(head, 'Mark_Tooth' + s + (t + 1), 'RedPaint', 0.008, 0.075, 0.075, x, -0.355, (t - 1) * 0.087, PI / 4);
    for (const rz of [-0.07, 0.07]) C(head, 'Rivet' + s + (rz < 0 ? 'A' : 'B'), 'SteelWorn', 0.009, 0.008, sx * 0.039, -0.245, rz, 0, 0, PI / 2);
    B(head, 'Cheek_Wear' + s, 'SteelWorn', 0.004, 0.004, 0.07, sx * 0.0355, -0.2115, sx < 0 ? 0.02 : -0.03);
  }
  // paint chips on the red head showing steel (0.005 proud)
  [[-0.061, 0.035, -0.035, 0.022, 0.03], [-0.061, -0.03, 0.045, 0.016, 0.02], [0.061, 0.01, 0, 0.02, 0.025],
   [-0.027, -0.19, -0.05, 0.016, 0.03], [-0.027, -0.33, 0.176, 0.02, 0.012]]
    .forEach(([x, y, z, h, l], i) => B(head, 'Paint_Chip' + (i + 1), 'Steel', 0.006, h, l, x, y, z));
  B(head, 'Blood_Spatter', 'Blood', 0.0012, 0.012, 0.03, -0.0376, -0.432, 0.10, 0.4);
  B(head, 'Blood_Drop', 'Blood', 0.0012, 0.006, 0.007, -0.0376, -0.425, 0.132);

  // pick: square section to a point; face plates + corner bars, ground steel point
  const y0 = 0.115, TP = [0, 0.39, 0.02], ax = 0.038, az = 0.046, pt = 0.014;
  const yAt = (s) => y0 + (TP[1] - y0) * s, zc = (s) => TP[2] * s;
  for (const sz of [-1, 1]) bar(head, 'Pick_Face' + (sz < 0 ? 'Toe' : 'Heel'), 'RedPaint', 0.036, pt, [0, yAt(0), sz * (az - pt / 2)], [0, yAt(0.5), zc(0.5) + sz * (az * 0.5 - pt / 2)]);
  for (const sx of [-1, 1]) bar(head, 'Pick_Side' + (sx < 0 ? 'L' : 'R'), 'RedPaint', pt, 0.046, [sx * (ax - pt / 2), yAt(0), 0], [sx * (ax * 0.5 - pt / 2), yAt(0.5), zc(0.5)]);
  const cb = (sx, sz, s, b) => [sx * Math.max(0, ax * (1 - s) - b / 2), yAt(s), zc(s) + sz * Math.max(0, az * (1 - s) - b / 2)];
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    const n = (sx < 0 ? 'L' : 'R') + (sz < 0 ? 'Toe' : 'Heel');
    bar(head, 'Pick_Corner' + n, 'RedPaint', 0.022, 0.022, cb(sx, sz, 0, 0.022), cb(sx, sz, 0.58, 0.022));
    bar(head, 'Pick_Point' + n, 'Steel', 0.013, 0.013, cb(sx, sz, 0.5, 0.013), cb(sx, sz, 0.97, 0.013));
  }
  S(head, 'Pick_Tip', 'Steel', 0.0075, 0, 0.385, 0.0194);
  const pc = (sz, t) => [-ax * (1 - t), yAt(t), zc(t) + sz * az * (1 - t)];
  for (const sz of [-1, 1]) bar(head, 'Pick_Wear' + (sz < 0 ? 'Toe' : 'Heel'), 'SteelWorn', 0.007, 0.007, pc(sz, 0.22), pc(sz, 0.57));

  X(head, 'Tip', 0, -0.5, 0);
  X(head, 'Pick', ...TP);
  X(root, 'Grip', 0, 0, 0);
  X(root, 'LeftGrip', 0, 0, -0.65);
  return root;
}

// ─────────────────────────────────────────────────────────────────────────────
// Scene: turntable (side-on, edge down, tip left) + two close-ups. scene(THREE, hostEl, opts)
// ─────────────────────────────────────────────────────────────────────────────
export function scene(THREE, host, opts = {}) {
  const o = { spin: 0.22, knife: true, closeups: true, ...opts };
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

  const CZ = -1.11; // turntable centre along the axe
  const stage = (shadow) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(0x07090c); sc.environment = env;
    sc.add(new THREE.HemisphereLight(0x8090b0, 0x0a0806, 0.35));
    const moon = new THREE.DirectionalLight(0xc6d4ff, 2.2); moon.position.set(-2.5, 4, 0.6 + CZ); sc.add(moon, moon.target); moon.target.position.set(0, 0, CZ);
    const sodium = new THREE.DirectionalLight(0xffa850, 1.4); sodium.position.set(2.5, 1.2, -4); sc.add(sodium);
    const pivot = new THREE.Group(); pivot.position.set(0, 0, CZ); sc.add(pivot);
    const hold = new THREE.Group(); hold.position.set(0, 0, -CZ); pivot.add(hold);
    const kit = Firebreak(THREE); hold.add(kit);
    if (shadow) {
      moon.castShadow = true; moon.shadow.mapSize.set(2048, 2048);
      Object.assign(moon.shadow.camera, { left: -2.2, right: 2.2, top: 2.2, bottom: -2.2, near: 0.5, far: 12 }); moon.shadow.bias = -0.0004;
    }
    return { sc, pivot, hold, kit };
  };
  const main = stage(true), c1 = stage(false), c2 = stage(false);
  const floorY = -0.6;
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.ShadowMaterial({ opacity: 0.5 }));
  ground.rotation.x = -PI / 2; ground.position.set(0, floorY, CZ); ground.receiveShadow = true; main.sc.add(ground);
  const grid = new THREE.GridHelper(8, 8, 0x3a4352, 0x1d232c); grid.position.set(0, floorY + 0.001, CZ); main.sc.add(grid);
  const knife = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.04, 0.85), new THREE.MeshStandardMaterial({ color: 0x6a6d72, roughness: 0.7 }));
  knife.name = 'KnifeRef'; knife.position.set(0, floorY + 0.021, -0.25); knife.castShadow = true; main.hold.add(knife);

  const camM = new THREE.PerspectiveCamera(30, 1, 0.05, 50), cam1 = new THREE.PerspectiveCamera(32, 1, 0.01, 20), cam2 = new THREE.PerspectiveCamera(30, 1, 0.01, 20);
  const t1 = new THREE.Vector3(0, -0.06, -2.3), t2 = new THREE.Vector3(0, 0.005, -0.05);
  const fit = (cam, hx, hy, a) => { const th = Math.tan((cam.fov * PI / 180) / 2); return Math.max(hy / th, hx / (th * a)); };

  let W = 1, H = 1;
  const resize = () => { W = Math.max(1, host.clientWidth); H = Math.max(1, host.clientHeight); renderer.setSize(W, H, false); };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();
  const view = (sc, cam, x, y, w, h) => { cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.setViewport(x, y, w, h); renderer.setScissor(x, y, w, h); renderer.render(sc, cam); };
  const clock = new THREE.Clock(); let raf = 0, spinT = 0, last = 0;
  const loop = () => {
    raf = requestAnimationFrame(loop);
    if (host.clientWidth !== W || host.clientHeight !== H || W <= 1) resize();
    const t = clock.getElapsedTime(), dt = t - last; last = t; spinT += dt * o.spin;
    main.pivot.rotation.y = spinT; knife.visible = o.knife;
    const split = o.closeups ? Math.round(H * 0.46) : 0, mh = H - split, hw = Math.floor(W / 2);
    const dist = fit(camM, 1.6, 0.64, W / mh);
    camM.position.set(-dist, -0.03 + dist * 0.1, CZ); camM.lookAt(0, -0.03, CZ);
    const ph = 0.45 * Math.sin(t * 0.3) - 0.15, d1 = fit(cam1, 0.36, 0.47, (hw - 1) / Math.max(1, split));
    cam1.position.copy(t1).add(new THREE.Vector3(-Math.cos(ph), 0.2, Math.sin(ph)).multiplyScalar(d1)); cam1.lookAt(t1);
    const ph2 = 0.3 * Math.sin(t * 0.27) + 0.1, d2 = fit(cam2, 0.43, 0.15, (W - hw - 1) / Math.max(1, split));
    cam2.position.copy(t2).add(new THREE.Vector3(-Math.cos(ph2), 0.28, Math.sin(ph2)).multiplyScalar(d2)); cam2.lookAt(t2);
    renderer.setViewport(0, 0, W, H); renderer.setScissor(0, 0, W, H); renderer.clear();
    view(main.sc, camM, 0, split + (split ? 1 : 0), W, mh - (split ? 1 : 0));
    if (split) {
      view(c1.sc, cam1, 0, 0, hw - 1, split);
      view(c2.sc, cam2, hw + 1, 0, W - hw - 1, split);
    }
  };
  loop();
  const count = (obj) => { let n = 0; obj.traverse((c) => c.isMesh && n++); return n; };
  return {
    parts: count(main.kit),
    headParts: count(main.kit.getObjectByName('Head')), handleParts: count(main.kit.getObjectByName('Handle')),
    set: (p) => Object.assign(o, p),
    dispose: () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); env.dispose(); pmrem.dispose(); renderer.domElement.remove(); },
  };
}

export const KIT = { Firebreak };
