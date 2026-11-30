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
// Karambit: modern tactical karambit, knife-slot melee, reverse grip (index finger through the ring).
// Origin = right-hand grip centre (the finger grooves). Handle along Z, blade hooks out of -Z and down;
// edge -Y (inside of the hook), spine +Y. Blade + ring in a purple / magenta / violet anodised fade.
// ─────────────────────────────────────────────────────────────────────────────
function Karambit(THREE) {
  const { B, C, G, X } = tools(THREE, {
    BladeSteel: 0x4a2296, Gold: 0x6a2196, Silver: 0x9a2398, Hamon: 0xc8207a, Accent: 0x6a2aae, Brass: 0x4838a8, BladeEdge: 0xffffff,
  });
  const root = G(null, 'Karambit');
  const OZ = 0.025; // shifts the build so the grooves' centre sits on the origin
  const H = G(root, 'Handle', 0, 0, OZ), BL = G(root, 'Blade', 0, 0, OZ);
  const seg = (p, n, m, w, h, z0, y0, z1, y1, e = 0.003, x = 0) => {
    const dz = z1 - z0, dy = y1 - y0;
    return B(p, n, m, w, h, Math.hypot(dz, dy) + 2 * e, x, (y0 + y1) / 2, (z0 + z1) / 2, Math.atan2(-dy, dz), 0, 0);
  };
  const side = (p, n, m, w, h, P, Q, Gc, e) => { // box whose outer face runs P->Q, body toward Gc
    const dz = Q[0] - P[0], dy = Q[1] - P[1], L = Math.hypot(dz, dy); let nz = -dy / L, ny = dz / L;
    if ((Gc[0] - P[0]) * nz + (Gc[1] - P[1]) * ny < 0) { nz = -nz; ny = -ny; }
    const o = h / 2; return seg(p, n, m, w, h, P[0] + nz * o, P[1] + ny * o, Q[0] + nz * o, Q[1] + ny * o, e);
  };

  // ── Blade: spine is one circular arc (radius Rs about C), edge = spine minus a tapering height
  const FADE = ['BladeSteel', 'BladeSteel', 'Gold', 'Gold', 'Silver', 'Silver', 'Hamon', 'Hamon', 'Hamon', 'Silver', 'Silver', 'Accent', 'Accent', 'Brass'];
  const Rs = 0.30, zc = -0.13, yc = -0.25, F0 = -0.08, FB = 1.50, FT = 1.64, N = FADE.length, df = (FB - F0) / N;
  const hgt = (f) => Math.max(0.008, 0.11 * (1 - Math.pow(Math.max(f, 0) / FT, 1.5)));
  const at = (f, d) => [zc - (Rs - d) * Math.sin(f), yc + (Rs - d) * Math.cos(f)]; // point at depth d below the spine
  for (let i = 0; i < N; i++) {
    const f0 = F0 + i * df, f1 = f0 + df, hm = hgt((f0 + f1) / 2);
    seg(BL, 'Blade' + i, FADE[i], i % 2 ? 0.0162 : 0.016, hm, ...at(f0, hm / 2), ...at(f1, hm / 2), 0.003);
    seg(BL, 'Edge' + i, 'BladeEdge', 0.0172, 0.019, ...at(f0, hgt(f0) - 0.0035), ...at(f1, hgt(f1) - 0.0035), 0.002);
    if (i < 10) for (const s of [-1, 1]) seg(BL, 'Flat' + i + (s < 0 ? 'L' : 'R'), FADE[i], 0.003, 0.028, ...at(f0, 0.02), ...at(f1, 0.02), 0.002, s * (0.0095 + (i % 2) * 0.0002));
  }
  const T = at(FT, 0), Gt = at(FB, 0.01);
  side(BL, 'PointSpine', 'BladeEdge', 0.013, 0.008, at(FB - 0.02, 0), T, Gt, 0.001);
  side(BL, 'PointEdge', 'BladeEdge', 0.013, 0.008, at(FB - 0.02, hgt(FB) + 0.0055), T, Gt, 0.001);
  seg(BL, 'PointCore', 'BladeEdge', 0.014, 0.01, ...at(FB - 0.02, 0.01), ...at(FT - 0.05, 0.006), 0.002);
  seg(BL, 'SpineWear', 'SteelWorn', 0.011, 0.003, ...at(0.12, 0.0005), ...at(0.30, 0.0005), 0);
  // thumb tab with jimping + red dot
  const tz = -0.142, ty = 0.056;
  C(BL, 'ThumbTab', 'BladeSteel', 0.016, 0.022, 0, ty, tz, 0, 0, PI / 2);
  B(BL, 'TabWeb', 'BladeSteel', 0.02, 0.016, 0.05, 0, 0.046, tz);
  [75, 100, 125].forEach((a, k) => { const r = a * PI / 180; B(BL, 'Jimp' + k, 'Polymer', 0.023, 0.005, 0.003, 0, ty + 0.016 * Math.sin(r), tz + 0.016 * Math.cos(r), PI / 2 - r, 0, 0); });
  C(BL, 'RedDot', 'RedPaint', 0.0055, 0.0242, 0, ty, tz, 0, 0, PI / 2);

  // ── Handle: banana-curved polymer core, finger grooves below, panels + screws on the sides, ribs on top
  const hc = (z) => 0.004 - 0.8 * (z + 0.02) * (z + 0.02), slope = (z) => -1.6 * (z + 0.02);
  const cz = [-0.148, -0.085, -0.025, 0.035, 0.118];
  for (let i = 0; i < 4; i++) seg(H, 'Core' + i, 'Polymer', 0.04, 0.075, cz[i], hc(cz[i]) + 0.005, cz[i + 1], hc(cz[i + 1]) + 0.005, 0.004);
  C(H, 'GuardLip', 'Polymer', 0.016, 0.046, 0, -0.052, -0.128, 0, 0, PI / 2);
  B(H, 'GuardWeb', 'Polymer', 0.046, 0.03, 0.03, 0, -0.04, -0.13);
  [-0.068, -0.010, 0.048].forEach((z, k) => C(H, 'Lobe' + k, 'Polymer', 0.015, 0.044, 0, hc(z) - 0.0345, z, 0, 0, PI / 2));
  const pz = [-0.112, -0.045, 0.022, 0.092];
  for (const s of [-1, 1]) {
    const sd = s < 0 ? 'L' : 'R';
    for (let i = 0; i < 3; i++) seg(H, 'Panel' + i + sd, 'GripPolymer', 0.006, 0.05, pz[i], hc(pz[i]) + 0.006, pz[i + 1], hc(pz[i + 1]) + 0.006, 0.003, s * 0.023);
    [-1, 0, 1].forEach((k) => seg(H, 'Knurl' + (k + 1) + sd, 'Polymer', 0.003, 0.005, -0.045, hc(-0.045) + 0.006 + k * 0.014, 0.025, hc(0.025) + 0.006 + k * 0.014, 0, s * 0.0275));
    [-0.08, 0.062].forEach((z, k) => {
      const y = hc(z) + 0.006;
      C(H, 'ScrewSocket' + k + sd, 'Rubber', 0.0085, 0.003, s * 0.0262, y, z, 0, 0, PI / 2);
      C(H, 'Screw' + k + sd, 'SteelWorn', 0.006, 0.004, s * 0.0275, y, z, 0, 0, PI / 2);
      B(H, 'ScrewSlot' + k + sd, 'Polymer', 0.0012, 0.0016, 0.01, s * 0.0296, y, z, 0.6 + k * 0.9, 0, 0);
    });
  }
  for (let k = 0; k < 6; k++) { const z = 0.048 + k * 0.012; B(H, 'Rib' + k, 'GripPolymer', 0.044, 0.007, 0.006, 0, hc(z) + 0.0445, z, -Math.atan(slope(z)), 0, 0); }
  B(H, 'Neck', 'Polymer', 0.036, 0.05, 0.034, 0, -0.02, 0.117);
  // finger ring (fade), toe, thumb wear
  const RZ = 0.178, RY = -0.032, RN = 16, rm = 0.0525;
  const RF = ['Silver', 'Gold', 'Gold', 'BladeSteel', 'BladeSteel', 'BladeSteel', 'BladeSteel', 'Gold', 'Gold', 'Silver', 'Hamon', 'Hamon', 'Hamon', 'Silver', 'Silver', 'Silver'];
  for (let k = 0; k < RN; k++) {
    const a = k * 2 * PI / RN, mz = RZ + rm * Math.cos(a), my = RY + rm * Math.sin(a), dz = -Math.sin(a) * 0.0135, dy = Math.cos(a) * 0.0135;
    seg(H, 'Ring' + k, RF[k], k % 2 ? 0.0402 : 0.04, 0.025, mz - dz, my - dy, mz + dz, my + dy, 0);
  }
  const TA = [0.186, -0.125], TG = [0.182, -0.1];
  side(H, 'ToeFront', 'Accent', 0.034, 0.011, [0.163, -0.09], TA, TG, 0.001);
  side(H, 'ToeRear', 'Accent', 0.034, 0.011, [0.196, -0.09], TA, TG, 0.001);
  const rw = (a) => [RZ + 0.0648 * Math.cos(a), RY + 0.0648 * Math.sin(a)];
  seg(H, 'RingWear', 'SteelWorn', 0.03, 0.003, ...rw(0.7), ...rw(1.4), 0);

  X(root, 'Grip', 0, 0, 0);
  X(root, 'Tip', 0, T[1], T[0] + OZ);
  X(root, 'Ring', 0, RY, RZ + OZ);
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
  panel(new THREE.Color(2.4, 2.3, 2.6), 3.5, 1.2, -4, -0.9, 0.4); // softbox behind the side-on camera, low: lights the faces + edge
  const env = pmrem.fromScene(es, 0.035).texture;

  const CZ = -0.2; // turntable centre (karambit + knife bar)
  const stage = (shadow) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(0x07090c); sc.environment = env;
    sc.add(new THREE.HemisphereLight(0x8090b0, 0x0a0806, 0.35));
    const moon = new THREE.DirectionalLight(0xc6d4ff, 2.2); moon.position.set(-2.5, 4, 0.6 + CZ); sc.add(moon, moon.target); moon.target.position.set(0, 0, CZ);
    const sodium = new THREE.DirectionalLight(0xffa850, 1.4); sodium.position.set(2.5, 1.2, -4); sc.add(sodium);
    const pivot = new THREE.Group(); pivot.position.set(0, 0, CZ); sc.add(pivot);
    const hold = new THREE.Group(); hold.position.set(0, 0, -CZ); pivot.add(hold);
    const kit = Karambit(THREE); hold.add(kit);
    if (shadow) {
      moon.castShadow = true; moon.shadow.mapSize.set(2048, 2048);
      Object.assign(moon.shadow.camera, { left: -2.2, right: 2.2, top: 2.2, bottom: -2.2, near: 0.5, far: 12 }); moon.shadow.bias = -0.0004;
    }
    return { sc, pivot, hold, kit };
  };
  const main = stage(true), c1 = stage(false), c2 = stage(false);
  const floorY = -0.31;
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.ShadowMaterial({ opacity: 0.5 }));
  ground.rotation.x = -PI / 2; ground.position.set(0, floorY, CZ); ground.receiveShadow = true; main.sc.add(ground);
  const grid = new THREE.GridHelper(8, 8, 0x3a4352, 0x1d232c); grid.position.set(0, floorY + 0.001, CZ); main.sc.add(grid);
  const knife = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.04, 0.85), new THREE.MeshStandardMaterial({ color: 0x6a6d72, roughness: 0.7 }));
  knife.name = 'KnifeRef'; knife.position.set(0.14, floorY + 0.021, -0.25); knife.castShadow = true; main.hold.add(knife);

  const camM = new THREE.PerspectiveCamera(30, 1, 0.05, 50), cam1 = new THREE.PerspectiveCamera(32, 1, 0.01, 20), cam2 = new THREE.PerspectiveCamera(30, 1, 0.01, 20);
  const t1 = new THREE.Vector3(0, -0.11, -0.25), t2 = new THREE.Vector3(0, -0.025, 0.07);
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
    const dist = fit(camM, 0.62, 0.36, W / mh);
    camM.position.set(-dist, -0.06 + dist * 0.04, CZ); camM.lookAt(0, -0.06, CZ);
    const ph = 0.45 * Math.sin(t * 0.3) - 0.15, d1 = fit(cam1, 0.25, 0.27, (hw - 1) / Math.max(1, split));
    cam1.position.copy(t1).add(new THREE.Vector3(-Math.cos(ph), 0.08, Math.sin(ph)).multiplyScalar(d1)); cam1.lookAt(t1);
    const ph2 = 0.3 * Math.sin(t * 0.27) + 0.1, d2 = fit(cam2, 0.3, 0.17, (W - hw - 1) / Math.max(1, split));
    cam2.position.copy(t2).add(new THREE.Vector3(-Math.cos(ph2), 0.2, Math.sin(ph2)).multiplyScalar(d2)); cam2.lookAt(t2);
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
    bladeParts: count(main.kit.getObjectByName('Blade')), handleParts: count(main.kit.getObjectByName('Handle')),
    set: (p) => Object.assign(o, p),
    dispose: () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); env.dispose(); pmrem.dispose(); renderer.domElement.remove(); },
  };
}

export const KIT = { Karambit };
