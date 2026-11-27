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
// HAWK — tactical tomahawk. Knife-slot melee, one-handed: chop and hook.
// Origin = right-hand grip centre. Handle along Z (knob +Z at 0.18), head at z≈-0.80, edge -Y, spike +Y.
// ─────────────────────────────────────────────────────────────────────────────
function Hawk(THREE) {
  const { B, C, S, G, X } = tools(THREE, { Accent: 0xd9a21b });
  const root = G(null, 'Hawk');
  const handle = G(root, 'Handle');
  const head = G(root, 'Head');

  // Box along a line in the YZ plane (at fixed x). off = shift along the line's +normal.
  const seg = (p, name, m, t, h, y1, z1, y2, z2, off = 0, ext = 0, x = 0) => {
    const dy = y2 - y1, dz = z2 - z1, len = Math.hypot(dy, dz), a = Math.atan2(dy, -dz);
    return B(p, name, m, t, h, len + ext, x, (y1 + y2) / 2 + Math.cos(a) * off, (z1 + z2) / 2 + Math.sin(a) * off, a, 0, 0);
  };
  // Rounded rectangle prism along Z (6 parts).
  const rrect = (p, name, m, w, h, d, r, x, y, z) => {
    const g = G(p, name, x, y, z);
    B(g, name + '_Wide', m, w, h - 2 * r, d); B(g, name + '_Tall', m, w - 2 * r, h, d);
    for (const sx of [-1, 1]) for (const sy of [-1, 1])
      C(g, name + '_Corner' + (sx > 0 ? 'R' : 'L') + (sy > 0 ? 'T' : 'B'), m, r, d, sx * (w / 2 - r), sy * (h / 2 - r), 0, PI / 2, 0, 0);
    return g;
  };

  // ── HANDLE: oval polymer shaft, tang reveal, scale rivets ──────────────────
  rrect(handle, 'Shaft', 'Polymer', 0.06, 0.08, 1.01, 0.02, 0, 0, -0.355); // z -0.86..+0.15
  B(handle, 'Tang_Spine', 'SteelDark', 0.018, 0.008, 0.52, 0, 0.041, -0.46);
  B(handle, 'Tang_Belly', 'SteelDark', 0.018, 0.008, 0.52, 0, -0.041, -0.46);
  [-0.30, -0.62].forEach((z, i) => C(handle, 'Scale_Rivet' + (i + 1), 'Steel', 0.009, 0.064, 0, 0, z, 0, 0, PI / 2));

  // paracord: tilted turns over the grip half, bound at both ends, tucked tail
  const wrap = G(handle, 'Wrap');
  C(wrap, 'Paracord_Bind1', 'Paracord', 0.044, 0.012, 0, 0, -0.205, PI / 2);
  C(wrap, 'Paracord_Bind2', 'Paracord', 0.044, 0.012, 0, 0, 0.142, PI / 2);
  for (let i = 0; i < 15; i++) C(wrap, 'Paracord_Turn' + (i + 1), 'Paracord', 0.042, 0.017, 0, 0, -0.188 + i * 0.32 / 14, PI / 2 + 0.2);
  B(wrap, 'Paracord_Tail', 'Paracord', 0.012, 0.01, 0.034, 0, -0.05, -0.224, -0.35, 0, 0);
  B(wrap, 'Paracord_TailKnot', 'Paracord', 0.015, 0.013, 0.012, 0, -0.058, -0.243);

  // flared knob with grommeted lanyard hole
  rrect(handle, 'Knob', 'SteelDark', 0.088, 0.13, 0.028, 0.024, 0, -0.015, 0.162);
  B(handle, 'Knob_EndPlate', 'Steel', 0.064, 0.104, 0.004, 0, -0.015, 0.178);
  C(handle, 'Lanyard_Grommet', 'Steel', 0.011, 0.092, 0, -0.05, 0.162, 0, 0, PI / 2);
  C(handle, 'Lanyard_Hole', 'Rubber', 0.0065, 0.094, 0, -0.05, 0.162, 0, 0, PI / 2);
  B(handle, 'Knob_Wear', 'SteelWorn', 0.034, 0.004, 0.02, 0, -0.0795, 0.163);

  // ── HEAD: eye socket, bearded blade, back spike ────────────────────────────
  rrect(head, 'Eye', 'SteelDark', 0.074, 0.10, 0.16, 0.018, 0, 0, -0.80); // z -0.88..-0.72
  B(head, 'Eye_StrikeFace', 'SteelWorn', 0.05, 0.07, 0.004, 0, 0, -0.881);
  B(head, 'Eye_Cheek', 'Steel', 0.080, 0.058, 0.13, 0, 0, -0.80);
  [-0.755, -0.80, -0.845].forEach((z, i) => {
    C(head, 'Bolt' + (i + 1), 'SteelWorn', 0.0115, 0.088, 0, 0, z, 0, 0, PI / 2);
    B(head, 'Bolt' + (i + 1) + '_Socket', 'Rubber', 0.0895, 0.0075, 0.0075, 0, 0, z, PI / 4, 0, 0);
  });

  B(head, 'Blade_Neck', 'SteelDark', 0.046, 0.035, 0.11, 0, -0.06, -0.815);
  // stepped body: each band reaches further back toward the hand -> beard + hook throat
  [[-0.045, -0.10, -0.865, -0.765], [-0.10, -0.15, -0.875, -0.755], [-0.15, -0.195, -0.885, -0.735], [-0.195, -0.235, -0.895, -0.695]]
    .forEach(([y0, y1, z0, z1], i) => B(head, 'Blade_Step' + (i + 1), 'SteelDark', 0.026, y0 - y1, z1 - z0, 0, (y0 + y1) / 2, (z0 + z1) / 2));
  // edge polyline, beard tip -> toe; BladeEdge bevel strip below, body fill up to the steps
  const E = [[-0.645, -0.272], [-0.69, -0.301], [-0.755, -0.314], [-0.815, -0.313], [-0.86, -0.300], [-0.90, -0.278]];
  const eh = 0.032;
  for (let i = 0; i < E.length - 1; i++) {
    const [z1, y1] = E[i], [z2, y2] = E[i + 1], a = Math.atan2(y2 - y1, -(z2 - z1));
    seg(head, 'Edge' + (i + 1), 'BladeEdge', 0.014, eh, y1, z1, y2, z2, eh / 2, 0.006);
    const hf = (-0.228 - (y1 + y2) / 2) / Math.cos(a) - eh;
    seg(head, 'Blade_Fill' + (i + 1), 'SteelDark', 0.025, hf, y1, z1, y2, z2, eh + hf / 2 - 0.001, 0.002);
  }
  B(head, 'Blade_Toe', 'SteelDark', 0.025, 0.024, 0.036, 0, -0.245, -0.884);
  // raised cheek plate (both faces) + lightening holes + sawtooth marking (-X face)
  B(head, 'Cheek_Upper', 'Steel', 0.032, 0.07, 0.10, 0, -0.115, -0.812);
  B(head, 'Cheek_Lower', 'Steel', 0.032, 0.07, 0.134, 0, -0.185, -0.809);
  [-0.835, -0.79].forEach((z, i) => {
    C(head, 'Hole' + (i + 1) + '_Chamfer', 'SteelWorn', 0.0195, 0.0335, 0, -0.115, z, 0, 0, PI / 2);
    C(head, 'Hole' + (i + 1), 'Rubber', 0.016, 0.035, 0, -0.115, z, 0, 0, PI / 2);
  });
  for (let i = 0; i < 5; i++) {
    const z1 = -0.866 + i * 0.0228, z2 = z1 + 0.0228, y1 = i % 2 ? -0.198 : -0.172, y2 = i % 2 ? -0.172 : -0.198;
    seg(head, 'Sawtooth' + (i + 1), 'Accent', 0.002, 0.012, y1, z1, y2, z2, 0, 0.008, -0.017);
  }
  // back spike: 3 tapering steps raked toward the hand, light-catching edge strips front/back
  const sp = G(head, 'SpikeArm', 0, 0.045, -0.80, 0.2);
  B(sp, 'Spike_Base', 'SteelDark', 0.05, 0.045, 0.10, 0, 0.0025, 0);
  [[0.032, 0.066, 0.02, 0.095], [0.026, 0.046, 0.095, 0.16], [0.020, 0.028, 0.16, 0.225]].forEach(([w, d, y0, y1], i) => {
    const h = y1 - y0, yc = (y0 + y1) / 2, n = 'Spike' + (i + 1);
    B(sp, n, 'SteelDark', w, h, d, 0, yc, 0);
    B(sp, n + '_EdgeF', 'BladeEdge', w * 0.5, h, 0.008, 0, yc, -d / 2);
    B(sp, n + '_EdgeB', 'BladeEdge', w * 0.5, h, 0.008, 0, yc, d / 2);
  });
  B(sp, 'Spike_Tip', 'SteelWorn', 0.016, 0.016, 0.016, 0, 0.226, 0, PI / 4, 0, 0);
  X(sp, 'Spike', 0, 0.237, 0);

  // one small dried spatter, -X face near the beard
  B(head, 'Blood_Spatter', 'Blood', 0.0012, 0.012, 0.018, -0.0136, -0.25, -0.735, 0.4, 0, 0);
  B(head, 'Blood_Drop1', 'Blood', 0.0012, 0.006, 0.006, -0.0136, -0.234, -0.752);
  B(head, 'Blood_Drop2', 'Blood', 0.0012, 0.004, 0.004, -0.0136, -0.264, -0.714);

  X(head, 'Tip', 0, -0.3135, -0.785);
  X(root, 'Grip', 0, 0, 0);
  return root;
}

// ─────────────────────────────────────────────────────────────────────────────
// Scene: turntable (side-on, edge down, head left) + head and wrap close-ups. scene(THREE, hostEl, opts)
// ─────────────────────────────────────────────────────────────────────────────
export function scene(THREE, host, opts = {}) {
  const o = { spin: 0.22, ref: true, ...opts };
  const PY = -0.04, PZ = -0.365, floorY = -0.42;
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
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
  panel(new THREE.Color(1.5, 1.6, 1.8), 4, 0.35, -4.5, -0.7, -0.5);
  const env = pmrem.fromScene(es, 0.035).texture;

  const stage = (shadow) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(0x07090c); sc.environment = env;
    sc.add(new THREE.HemisphereLight(0x8090b0, 0x0a0806, 0.35));
    const moon = new THREE.DirectionalLight(0xc6d4ff, 2.2); moon.position.set(-2.5, 4, 0.6); sc.add(moon, moon.target); moon.target.position.set(0, PY, PZ);
    const sodium = new THREE.DirectionalLight(0xffa850, 1.4); sodium.position.set(2.5, 1.2, -4); sc.add(sodium);
    const pivot = new THREE.Group(); pivot.position.set(0, PY, PZ); sc.add(pivot);
    const hold = new THREE.Group(); hold.position.set(0, -PY, -PZ); pivot.add(hold);
    const kit = Hawk(THREE); hold.add(kit);
    if (shadow) {
      moon.castShadow = true; moon.shadow.mapSize.set(2048, 2048);
      Object.assign(moon.shadow.camera, { left: -1.6, right: 1.6, top: 1.6, bottom: -1.6, near: 0.5, far: 12 }); moon.shadow.bias = -0.0004;
    }
    return { sc, pivot, hold, kit };
  };
  const main = stage(true), c1 = stage(false), c2 = stage(false);
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.ShadowMaterial({ opacity: 0.5 }));
  ground.rotation.x = -PI / 2; ground.position.set(0, floorY, PZ); ground.receiveShadow = true; main.sc.add(ground);
  const grid = new THREE.GridHelper(8, 8, 0x3a4352, 0x1d232c); grid.position.set(0, floorY + 0.001, PZ); main.sc.add(grid);
  const knife = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.04, 0.85), new THREE.MeshStandardMaterial({ color: 0x6a6d72, roughness: 0.7 }));
  knife.name = 'KnifeRef'; knife.position.set(0.12, floorY + 0.022, -0.25); knife.castShadow = true; main.hold.add(knife);

  const camM = new THREE.PerspectiveCamera(30, 1, 0.05, 50), cam1 = new THREE.PerspectiveCamera(30, 1, 0.01, 20), cam2 = new THREE.PerspectiveCamera(30, 1, 0.01, 20);
  const t1 = new THREE.Vector3(0, -0.035, -0.80), t2 = new THREE.Vector3(0, -0.015, 0.0), th = Math.tan((30 * PI / 180) / 2);

  let W = 1, H = 1;
  const resize = () => { W = Math.max(1, host.clientWidth); H = Math.max(1, host.clientHeight); renderer.setSize(W, H, false); };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();
  const view = (sc, cam, x, y, w, h) => { cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.setViewport(x, y, w, h); renderer.setScissor(x, y, w, h); renderer.render(sc, cam); };
  const clock = new THREE.Clock(); let raf = 0, spinT = 0, last = 0;
  const loop = () => { raf = requestAnimationFrame(loop); frame(); };
  const frame = () => {
    if (host.clientWidth !== W || host.clientHeight !== H || W <= 1) resize();
    const t = clock.getElapsedTime(), dt = t - last; last = t; spinT += dt * o.spin;
    main.pivot.rotation.y = spinT; knife.visible = o.ref;
    const split = Math.round(H * 0.38), mh = H - split, hw = Math.floor(W / 2), a1 = hw / split;
    const dist = Math.max(0.44 / th, 0.78 / (th * (W / mh)));
    camM.position.set(-dist, PY + dist * 0.1, PZ); camM.lookAt(0, PY - 0.03, PZ);
    const d1 = Math.max(0.33 / th, 0.3 / (th * a1)), ph = 0.45 * Math.sin(t * 0.3) - 0.2;
    cam1.position.copy(t1).add(new THREE.Vector3(-Math.cos(ph), 0.22, Math.sin(ph)).normalize().multiplyScalar(d1)); cam1.lookAt(t1);
    const d2 = Math.max(0.14 / th, 0.27 / (th * a1)), ph2 = 0.25 * Math.sin(t * 0.27) + 0.2;
    cam2.position.copy(t2).add(new THREE.Vector3(-Math.cos(ph2), 0.25, Math.sin(ph2)).normalize().multiplyScalar(d2)); cam2.lookAt(t2);
    renderer.setViewport(0, 0, W, H); renderer.setScissor(0, 0, W, H); renderer.clear();
    view(main.sc, camM, 0, split + 1, W, mh - 1);
    view(c1.sc, cam1, 0, 0, hw - 1, split);
    view(c2.sc, cam2, hw + 1, 0, W - hw - 1, split);
  };
  loop();
  let parts = 0; main.kit.traverse((c) => c.isMesh && parts++);
  host.__hawkSpin = (v) => { o.spin = v; spinT = 0; }; host.__frame = frame;
  return {
    parts,
    set: (p) => Object.assign(o, p),
    dispose: () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); env.dispose(); pmrem.dispose(); renderer.domElement.remove(); },
  };
}

export const KIT = { Hawk };
