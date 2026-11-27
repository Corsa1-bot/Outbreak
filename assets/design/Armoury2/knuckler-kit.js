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
// KNUCKLER: Mark I-style trench knife. One cast bronze grip + knuckle bow, flat diamond-section dagger. Knife slot.
// Origin = centre of right-hand grip. Handle along Z, point -Z (z=-0.66), edge -Y, spine +Y, pommel cap z=+0.241.
// ---------------------------------------------------------------------------
function Knuckler(THREE) {
  const { B, C, G, X } = tools(THREE, { Brass: 0x8a6634 }); // aged bronze
  const root = G(null, 'Knuckler');
  const H = G(root, 'Handle');
  const BL = G(root, 'Blade');

  // Box spanning two (y,z) points in the YZ plane, long axis = local Z; rz rolls it about that axis first.
  const bar = (p, name, m, w, t, y1, z1, y2, z2, x = 0, rz = 0, ext = 0.004) => {
    if (z2 < z1) { [y1, y2] = [y2, y1]; [z1, z2] = [z2, z1]; }
    const dy = y2 - y1, dz = z2 - z1;
    return B(p, name, m, w, t, Math.hypot(dy, dz) + ext, x, (y1 + y2) / 2, (z1 + z2) / 2, Math.atan2(-dy, dz), 0, rz);
  };
  const LR = (s) => (s > 0 ? 'R' : 'L');

  // --- Grip: bronze bands over a dark recessed core = 4 flush finger grooves all round
  C(H, 'GripCore', 'SteelDark', 0.039, 0.24, 0, 0, 0, PI / 2);
  [[-0.12, -0.086], [-0.064, -0.036], [-0.014, 0.014], [0.036, 0.064], [0.086, 0.12]]
    .forEach(([z1, z2], i) => C(H, 'GripBand' + (i + 1), 'Brass', 0.045, z2 - z1, 0, 0, (z1 + z2) / 2, PI / 2));
  C(H, 'Collar', 'Brass', 0.041, 0.04, 0, 0, 0.14, PI / 2);

  // --- Guard: cast into the bow; raised cheeks + steel tang rivets; red leather washer = the one accent
  B(H, 'GuardPlate', 'Brass', 0.055, 0.1725, 0.03, 0, -0.02625, -0.135);
  C(H, 'Quillon', 'Brass', 0.017, 0.055, 0, 0.06, -0.135, 0, 0, PI / 2);
  [-1, 1].forEach((s) => {
    B(H, 'GuardCheek' + LR(s), 'Brass', 0.004, 0.12, 0.022, s * 0.0295, 0, -0.135);
    C(H, 'GuardRivet' + LR(s), 'SteelWorn', 0.007, 0.006, s * 0.0325, 0.035, -0.135, 0, 0, PI / 2);
  });
  B(H, 'Washer', 'RedPaint', 0.032, 0.122, 0.005, 0, 0, -0.1525);

  // --- Knuckle bow: straight run at y=-0.10 from the guard, rounded up into the collar
  const bow = G(H, 'KnuckleBow');
  const pts = [[-0.10, -0.135], [-0.10, 0.085]];
  for (let i = 1; i <= 3; i++) { const a = (i / 3) * PI / 2; pts.push([-0.045 - 0.055 * Math.cos(a), 0.085 + 0.055 * Math.sin(a)]); }
  for (let i = 0; i < pts.length - 1; i++) bar(bow, 'Bow' + (i + 1), 'Brass', 0.05, 0.025, ...pts[i], ...pts[i + 1], 0, 0, 0.014);
  [-1, 1].forEach((s) => {
    B(bow, 'BowTrim' + LR(s), 'Brass', 0.004, 0.014, 0.17, s * 0.0265, -0.10, -0.005);
    C(bow, 'BowRivet' + LR(s), 'SteelWorn', 0.006, 0.006, s * 0.0265, -0.10, -0.115, 0, 0, PI / 2);
  });
  // 4 big stepped pyramid studs pointing -Y, worn steel tips
  const studs = G(bow, 'Studs'), yb = -0.1115;
  [-0.09, -0.035, 0.02, 0.075].forEach((z, i) => {
    const n = 'Stud' + (i + 1);
    B(studs, n + 'Base', 'Brass', 0.04, 0.012, 0.04, 0, yb - 0.006, z);
    B(studs, n + 'Mid', 'Brass', 0.029, 0.011, 0.029, 0, yb - 0.0175, z);
    B(studs, n + 'Top', 'Brass', 0.018, 0.009, 0.018, 0, yb - 0.0275, z);
    B(studs, n + 'Tip', 'SteelWorn', 0.009, 0.007, 0.009, 0, yb - 0.0345, z);
  });

  // --- Skull-crusher pommel: round nut with 4 raised flats, blunt stepped pyramid cap (0.16 -> 0.241)
  const pom = G(H, 'Pommel');
  C(pom, 'PommelWasher', 'SteelWorn', 0.044, 0.004, 0, 0, 0.162, PI / 2);
  C(pom, 'PommelNut', 'SteelDark', 0.042, 0.045, 0, 0, 0.1825, PI / 2);
  [[0, 1], [0, -1], [1, 0], [-1, 0]].forEach(([sx, sy], i) =>
    B(pom, 'PommelFlat' + (i + 1), 'Steel', sx ? 0.006 : 0.04, sy ? 0.006 : 0.04, 0.041, sx * 0.042, sy * 0.042, 0.1825));
  B(pom, 'PommelCap1', 'SteelDark', 0.05, 0.05, 0.014, 0, 0, 0.212, 0, 0, PI / 4);
  B(pom, 'PommelCap2', 'SteelDark', 0.034, 0.034, 0.012, 0, 0, 0.225, 0, 0, PI / 4);
  B(pom, 'PommelCap3', 'SteelWorn', 0.018, 0.018, 0.01, 0, 0, 0.236, 0, 0, PI / 4);

  // --- Blade: plain steel ricasso, then flat leaf dagger 0.42 long, 0.11 tall, 0.024 at the ridge
  B(BL, 'Ricasso', 'Steel', 0.022, 0.11, 0.087, 0, 0, -0.1985);
  B(BL, 'MakerStamp', 'SteelDark', 0.0015, 0.014, 0.03, 0.0112, 0.018, -0.2);
  [-1, 1].forEach((s) => B(BL, 'RicassoChamfer' + (s > 0 ? 'U' : 'D'), 'SteelWorn', 0.008, 0.008, 0.087, 0, s * 0.055, -0.1985, 0, 0, PI / 4));
  const st = [[-0.24, 0.055], [-0.295, 0.0558], [-0.35, 0.0552], [-0.40, 0.0525], [-0.45, 0.0485], [-0.495, 0.0435], [-0.535, 0.037], [-0.575, 0.028]];
  const rs = [0.017, 0.017, 0.017, 0.016, 0.015, 0.014, 0.013];
  for (let i = 0; i < st.length - 1; i++) {
    const [za, ha] = st[i], [zb, hb] = st[i + 1], L = za - zb, zm = (za + zb) / 2, k = i + 1;
    B(BL, 'Plate' + k, 'BladeSteel', 0.012, 2 * Math.min(ha, hb), L + 0.002, 0, 0, zm);
    B(BL, 'Ridge' + k, 'BladeSteel', rs[i], rs[i], L + 0.002, 0, 0, zm, 0, 0, PI / 4);
    for (const sy of [1, -1]) for (const sx of [1, -1])
      bar(BL, 'Bevel' + k + (sy > 0 ? 'U' : 'D') + LR(sx), 'BladeEdge', 0.003, 0.02,
        sy * (ha - 0.0095), za, sy * (hb - 0.0095), zb, sx * 0.0042, sx * sy * 0.33, 0.002);
  }
  // spear point: stepped fill hidden behind two tilted edge boxes meeting at the tip
  const zP = -0.575, h0 = 0.028, zT = -0.66, hz = (z) => (h0 * (z - zT)) / (zP - zT);
  const fz = [-0.575, -0.596, -0.615, -0.632, -0.646, -0.656], fx = [0.012, 0.01, 0.008, 0.006, 0.005];
  for (let i = 0; i < 5; i++) B(BL, 'PointFill' + (i + 1), 'BladeSteel', fx[i], 2 * hz(fz[i + 1]), fz[i] - fz[i + 1], 0, 0, (fz[i] + fz[i + 1]) / 2);
  B(BL, 'PointRidge', 'BladeSteel', 0.012, 0.012, 0.045, 0, 0, -0.5975, 0, 0, PI / 4);
  const tP = 0.007, Lp = Math.hypot(h0, zP - zT), ny = ((zT - zP) / Lp) * tP / 2, nz = (h0 / Lp) * tP / 2;
  for (const sy of [1, -1])
    bar(BL, 'PointEdge' + (sy > 0 ? 'U' : 'D'), 'BladeEdge', 0.008, tP, sy * (h0 + ny), zP + nz, sy * ny, zT + nz, 0, 0, 0);
  B(BL, 'BloodSpatter', 'Blood', 0.001, 0.008, 0.022, 0.0065, -0.019, -0.45);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Tip', 0, 0, zT);
  X(root, 'Knuckles', 0, yb - 0.038, -0.0075);
  return root;
}

// ---------------------------------------------------------------------------
// Preview scene (not converted). One renderer, three scissored views:
// views = { main, studs, section } DOM elements; canvas overlays them.
// ---------------------------------------------------------------------------
export function mountScene(THREE, canvas, views, opts = {}) {
  const R = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true });
  R.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  R.setClearColor(0x000000, 0);
  R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap;
  R.toneMapping = THREE.ACESFilmicToneMapping; R.toneMappingExposure = 1.05;
  R.outputColorSpace = THREE.SRGBColorSpace;

  // small studio env for metal: warm canopy strip overhead, cool side card, dim floor bounce
  const envScene = new THREE.Scene(); envScene.background = new THREE.Color(0x050607);
  const card = (w, h, hex, k, x, y, z, rx, ry) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(hex).multiplyScalar(k), side: THREE.DoubleSide }));
    m.position.set(x, y, z); m.rotation.set(rx, ry, 0); envScene.add(m);
  };
  card(6, 1.2, 0xffd9a0, 2.2, 0, 3, 0, PI / 2, 0);
  card(2.5, 3, 0x9fb6d8, 1.0, -4, 0.5, 1, 0, PI / 2);
  card(2, 2, 0xffffff, 0.5, 3, 1, -3, 0, -PI / 4);
  card(8, 8, 0x2a2622, 0.6, 0, -2, 0, PI / 2, 0);
  const pm = new THREE.PMREMGenerator(R); const env = pm.fromScene(envScene, 0.04).texture; pm.dispose();

  const mk = (key, rim) => {
    const s = new THREE.Scene(); s.background = new THREE.Color(0x0c0e11); s.environment = env;
    s.add(new THREE.HemisphereLight(0x8a96aa, 0x1c1712, 0.6));
    const k = new THREE.DirectionalLight(0xffdcae, 2.4); k.position.set(...key); s.add(k, k.target);
    const r = new THREE.DirectionalLight(0x9cb8ff, 1.4); r.position.set(...rim); s.add(r);
    return { s, k };
  };
  const cam = (fov, pos, at) => { const c = new THREE.PerspectiveCamera(fov, 1, 0.01, 50); c.position.set(...pos); c.lookAt(...at); return c; };

  // main: turntable over a 1-stud grid, grey 0.85 reference bar (current knife) below
  const main = mk([-1.6, 3.2, 1.2], [1.8, 1.4, -2.2]);
  main.k.target.position.set(0, 0.4, 0);
  main.k.castShadow = true; main.k.shadow.mapSize.set(2048, 2048); main.k.shadow.bias = -0.0004; main.k.shadow.normalBias = 0.01;
  Object.assign(main.k.shadow.camera, { left: -1.2, right: 1.2, top: 1.2, bottom: -1.2, near: 0.1, far: 8 });
  main.k.shadow.camera.updateProjectionMatrix();
  main.s.fog = new THREE.Fog(0x0c0e11, 3, 7);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(8, 8), new THREE.MeshStandardMaterial({ color: 0x15171a, roughness: 1 }));
  floor.rotation.x = -PI / 2; floor.receiveShadow = true; main.s.add(floor);
  const grid = new THREE.GridHelper(8, 8, 0x4a515a, 0x2a2f35); grid.position.y = 0.001; main.s.add(grid);
  const table = new THREE.Group(); main.s.add(table);
  const hero = Knuckler(THREE); hero.position.set(0, 0.55, 0.185); table.add(hero);
  const refBar = new THREE.Group(); table.add(refBar);
  const rb = new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.04, 0.85), new THREE.MeshStandardMaterial({ color: 0x7d8084, roughness: 0.7 }));
  rb.position.set(0, 0.22, (0.175 - 0.675) / 2 + 0.185); rb.castShadow = true;
  const tick = new THREE.Mesh(new THREE.BoxGeometry(0.046, 0.06, 0.01), new THREE.MeshStandardMaterial({ color: 0x4a4d51, roughness: 0.8 }));
  tick.position.set(0, 0.22, 0.185);
  refBar.add(rb, tick);
  const mainAt = new THREE.Vector3(0, 0.4, 0), mainDir = new THREE.Vector3(-2.1, 0.45, 0).normalize();
  const mainCam = cam(30, [-2.1, 0.85, 0], [0, 0.4, 0]);
  const fitMain = (c) => {
    const d = Math.max(2.15, 0.7 / (Math.tan((c.fov * PI) / 360) * c.aspect));
    c.position.copy(mainAt).addScaledVector(mainDir, d); c.lookAt(mainAt);
  };

  // close-up: knuckle studs from below, red dot = Knuckles marker
  const studs = mk([-1, -1.6, -0.6], [1.2, -0.4, 1.2]);
  const sw = Knuckler(THREE); studs.s.add(sw);
  const dot = new THREE.Mesh(new THREE.SphereGeometry(0.005, 12, 8), new THREE.MeshBasicMaterial({ color: 0xff4a32 }));
  sw.getObjectByName('Knuckles').add(dot);
  // close-up: diamond-section blade, looking back from the point
  const sec = mk([-1.2, 1.2, -1.6], [1.2, -0.8, -0.6]);
  const bw = Knuckler(THREE); sec.s.add(bw);

  const V = [
    { el: views.main, s: main.s, c: mainCam, fit: fitMain },
    { el: views.studs, s: studs.s, c: cam(30, [-0.42, -0.36, -0.22], [0, -0.125, 0]) },
    { el: views.section, s: sec.s, c: cam(30, [-0.2, 0.09, -0.88], [0, 0, -0.48]) },
  ];

  let o = { spin: 0.3, grid: true, ref: true, ...opts }, raf = 0, last = performance.now(), ang = 0, t = 0;
  const apply = () => { grid.visible = o.grid; refBar.visible = o.ref; };
  apply();
  const frame = (now) => {
    raf = requestAnimationFrame(frame);
    const dt = Math.min((now - last) / 1000, 0.1); last = now; t += dt; ang += dt * o.spin;
    table.rotation.y = ang;
    sw.rotation.y = Math.sin(t * 0.6) * 0.28;
    bw.rotation.z = Math.sin(t * 0.5) * 0.4;
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!w || !h) return;
    const pr = R.getPixelRatio();
    if (canvas.width !== Math.floor(w * pr) || canvas.height !== Math.floor(h * pr)) R.setSize(w, h, false);
    const cr = canvas.getBoundingClientRect();
    R.setScissorTest(false); R.clear(); R.setScissorTest(true);
    for (const v of V) {
      if (!v.el) continue;
      const r = v.el.getBoundingClientRect();
      if (r.width < 2 || r.height < 2) continue;
      const x = r.left - cr.left, y = cr.bottom - r.bottom;
      R.setViewport(x, y, r.width, r.height); R.setScissor(x, y, r.width, r.height);
      v.c.aspect = r.width / r.height; if (v.fit) v.fit(v.c); v.c.updateProjectionMatrix();
      R.render(v.s, v.c);
    }
  };
  raf = requestAnimationFrame(frame);

  let parts = 0; hero.traverse((m) => { if (m.isMesh) parts++; });
  return {
    parts,
    setOptions(n) { o = { ...o, ...n }; apply(); },
    dispose() { cancelAnimationFrame(raf); env.dispose(); R.dispose(); },
  };
}

export const KIT = { Knuckler };
