// DAWN kit base: palette + tools shared by every kit in this project. 1 unit = 1 stud, Y up, forward = -Z.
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

// ---------------------------------------------------------------------------
// CRATE: 4.6 W x 2.4 H body x 2.8 D, 0.5 lid. Origin = bottom-face centre, front = -Z.
// Hinge line at back top edge (y 2.4, z 1.5). Lid opens with +rotation.x.
function Crate(THREE) {
  const { B, C, S, G, X } = tools(THREE);
  const UP = new THREE.Vector3(0, 1, 0);
  // chain of overlapping cylinder segments through pts [[x,y,z],...]
  const rod = (p, name, m, r, pts) => pts.slice(1).forEach((b, i) => {
    const a = pts[i], d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    C(p, name + (i + 1), m, r, L + r * 1.2, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
      .quaternion.setFromUnitVectors(UP, d.normalize());
  });
  const HY = 2.4, HZ = 1.5;
  const FB = (s) => (s < 0 ? 'Front' : 'Back'), LR = (s) => (s < 0 ? 'L' : 'R');
  const root = G(null, 'Crate');

  // ===== BODY =====
  const body = G(root, 'Body');
  // skids + rubber feet (it never sits flat)
  for (const s of [-1, 1]) {
    B(body, `Skid${FB(s)}`, 'SteelDark', 4.2, 0.14, 0.34, 0, 0.11, s * 0.95);
    for (const x of [-1, 1]) B(body, `Foot${FB(s)}${LR(x)}`, 'Rubber', 0.5, 0.04, 0.42, x * 1.75, 0.02, s * 0.95);
  }
  // dark shell: floor + wall liners (shows through the plank seams, lines the open box)
  B(body, 'Floor', 'Polymer', 4.5, 0.1, 2.7, 0, 0.23, 0);
  for (const s of [-1, 1]) {
    B(body, `Liner${FB(s)}`, 'Polymer', 4.44, 2.12, 0.08, 0, 1.34, s * 1.28);
    B(body, `Liner${LR(s)}`, 'Polymer', 0.08, 2.12, 2.48, s * 2.18, 1.34, 0);
  }
  // olive planks, 4 per face, 0.04 dark seams
  const plankY = [0.565, 1.055, 1.545, 2.035];
  plankY.forEach((y, i) => {
    for (const s of [-1, 1]) {
      B(body, `Plank${FB(s)}${i + 1}`, 'Furniture', 4.26, 0.45, 0.06, 0, y, s * 1.35);
      B(body, `Plank${LR(s)}${i + 1}`, 'Furniture', 0.06, 0.45, 2.46, s * 2.25, y, 0);
    }
  });
  // edge rails (top + bottom, all four faces)
  for (const [tag, y] of [['Bottom', 0.26], ['Top', 2.33]]) {
    for (const s of [-1, 1]) {
      B(body, `Rail${tag}${FB(s)}`, 'SteelDark', 4.26, 0.14, 0.09, 0, y, s * 1.365);
      B(body, `Rail${tag}${LR(s)}`, 'SteelDark', 0.09, 0.14, 2.46, s * 2.265, y, 0);
    }
  }
  // corner posts + corner caps
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    const k = `${FB(sz)}${LR(sx)}`;
    B(body, `Post${k}`, 'SteelDark', 0.2, 2.22, 0.2, sx * 2.23, 1.29, sz * 1.33);
    B(body, `CapLow${k}`, 'SteelDark', 0.28, 0.32, 0.28, sx * 2.23, 0.34, sz * 1.33);
    B(body, `CapHigh${k}`, 'SteelDark', 0.28, 0.32, 0.28, sx * 2.23, 2.24, sz * 1.33);
    if (sz < 0) for (const y of [0.34, 2.24]) S(body, `CapRivet${k}${y < 1 ? 'Low' : 'High'}`, 'Steel', 0.045, sx * 2.23, y, -1.47);
  }
  // riveted steel straps wrapping front + back (continue over the lid)
  for (const sz of [-1, 1]) for (const sx of [-1, 1]) {
    const k = `${FB(sz)}${LR(sx)}`;
    B(body, `Strap${k}`, 'Steel', 0.26, 2.22, 0.07, sx * 1.25, 1.29, sz * 1.415);
    [0.62, 1.3, 1.98].forEach((y, i) => S(body, `StrapRivet${k}${i + 1}`, 'SteelDark', 0.05, sx * 1.25, y, sz * 1.45));
  }
  // hazard marking: frame plate > yellow plate > black up-chevrons
  B(body, 'MarkFrame', 'SteelDark', 2.1, 0.9, 0.04, 0, 0.85, -1.40);
  B(body, 'MarkPlate', 'Hazard', 1.9, 0.76, 0.03, 0, 0.85, -1.435);
  [0.97, 0.72].forEach((yc, i) => {
    for (const s of [-1, 1]) B(body, `Chevron${i + 1}${LR(s)}`, 'Polymer', 0.8, 0.15, 0.02, s * 0.36, yc, -1.455, 0, 0, -s * 0.45);
  });
  // hasp plate + staple (padlock shackle passes through the staple)
  B(body, 'HaspPlate', 'SteelDark', 0.7, 0.52, 0.04, 0, 2.1, -1.43);
  for (const sx of [-1, 1]) for (const y of [1.92, 2.28]) S(body, `HaspRivet${LR(sx)}${y < 2 ? 'Low' : 'High'}`, 'Steel', 0.035, sx * 0.28, y, -1.455);
  for (const y of [1.96, 2.2]) C(body, `StapleLeg${y < 2 ? 'Low' : 'High'}`, 'Steel', 0.04, 0.22, 0, y, -1.555, PI / 2);
  C(body, 'StapleBar', 'Steel', 0.04, 0.28, 0, 2.08, -1.64);
  // hinge: body knuckles either side of each lid knuckle, leaves, worn pins
  for (const sx of [-1, 1]) {
    B(body, `HingeLeaf${LR(sx)}`, 'SteelDark', 1.0, 0.36, 0.04, sx * 1.65, 2.2, 1.43);
    for (const o of [-1, 1]) C(body, `HingeKnuckle${LR(sx)}${o < 0 ? 'In' : 'Out'}`, 'Steel', 0.12, 0.32, sx * 1.65 + o * 0.34 * sx, HY, HZ, 0, 0, PI / 2);
    C(body, `HingePin${LR(sx)}`, 'SteelWorn', 0.07, 0.06, sx * 2.18, HY, HZ, 0, 0, PI / 2);
  }
  // side carry handles: mount plate, brackets, steel loop
  for (const sx of [-1, 1]) {
    B(body, `HandlePlate${LR(sx)}`, 'SteelDark', 0.04, 0.5, 1.0, sx * 2.30, 1.7, 0);
    for (const z of [-0.34, 0.34]) B(body, `HandleBracket${LR(sx)}${z < 0 ? 'F' : 'B'}`, 'Steel', 0.1, 0.2, 0.14, sx * 2.36, 1.64, z);
    const loop = [[0, -0.34], [0.16, -0.34], [0.23, -0.3], [0.27, -0.21], [0.27, 0.21], [0.23, 0.3], [0.16, 0.34], [0, 0.34]];
    rod(body, `Handle${LR(sx)}`, 'Steel', 0.045, loop.map(([dx, dz]) => [sx * (2.34 + dx), 1.64, dz]));
  }
  // edge wear
  B(body, 'WearPostL', 'SteelWorn', 0.04, 0.6, 0.04, -2.335, 1.4, -1.435);
  B(body, 'WearPostR', 'SteelWorn', 0.04, 0.45, 0.04, 2.335, 0.95, -1.435);
  B(body, 'WearPostR2', 'SteelWorn', 0.04, 0.3, 0.04, 2.335, 1.85, -1.435);
  B(body, 'WearCapL', 'SteelWorn', 0.28, 0.03, 0.03, -2.23, 0.495, -1.465);
  B(body, 'WearRail', 'SteelWorn', 1.0, 0.03, 0.03, 0.7, 0.195, -1.415);
  B(body, 'WearHasp', 'SteelWorn', 0.7, 0.03, 0.03, 0, 1.845, -1.455);

  // ===== LID (group origin ON the hinge line) =====
  const lid = G(root, 'Lid', 0, HY, HZ);
  const lz = (z) => z - HZ; // world z -> lid-local z
  B(lid, 'LidCore', 'Polymer', 4.56, 0.38, 2.76, 0, 0.19, lz(0));
  for (const s of [-1, 1]) {
    B(lid, `LidRail${FB(s)}`, 'SteelDark', 4.76, 0.48, 0.1, 0, 0.24, lz(s * 1.43));
    B(lid, `LidRail${LR(s)}`, 'SteelDark', 0.1, 0.48, 2.76, s * 2.33, 0.24, lz(0));
  }
  for (let i = 0; i < 5; i++) B(lid, `LidPlank${i + 1}`, 'Furniture', 4.56, 0.05, 0.52, 0, 0.405, lz(-1.12 + i * 0.56));
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) B(lid, `LidCap${FB(sz)}${LR(sx)}`, 'SteelDark', 0.3, 0.52, 0.3, sx * 2.28, 0.25, lz(sz * 1.38));
  for (const sx of [-1, 1]) {
    B(lid, `LidStrap${LR(sx)}`, 'Steel', 0.26, 0.06, 2.76, sx * 1.25, 0.46, lz(0));
    for (const sz of [-1, 1]) B(lid, `LidStrap${FB(sz)}${LR(sx)}`, 'Steel', 0.26, 0.46, 0.03, sx * 1.25, 0.24, lz(sz * 1.495));
    [-0.9, 0, 0.9].forEach((z, i) => S(lid, `LidRivet${LR(sx)}${i + 1}`, 'SteelDark', 0.05, sx * 1.25, 0.49, lz(z)));
    C(lid, `LidKnuckle${LR(sx)}`, 'Steel', 0.12, 0.34, sx * 1.65, 0, 0, 0, 0, PI / 2);
    B(lid, `LidLeaf${LR(sx)}`, 'SteelDark', 0.5, 0.34, 0.04, sx * 1.65, 0.24, 0);
    B(lid, `LidStripe${LR(sx)}`, 'Hazard', 0.7, 0.14, 0.02, sx * 0.7, 0.24, lz(-1.49));
  }
  // latch tab drops over the staple
  C(lid, 'LatchPivot', 'SteelDark', 0.06, 0.48, 0, 0.3, lz(-1.515), 0, 0, PI / 2);
  B(lid, 'LatchTab', 'Steel', 0.4, 0.8, 0.04, 0, 2.32 - HY, lz(-1.50));
  B(lid, 'LatchSlot', 'SteelDark', 0.14, 0.3, 0.012, 0, 2.08 - HY, lz(-1.525));
  B(lid, 'WearLatch', 'SteelWorn', 0.4, 0.03, 0.03, 0, 1.935 - HY, lz(-1.525));
  B(lid, 'WearLidRail', 'SteelWorn', 0.8, 0.03, 0.03, -1.7, 0.475, lz(-1.475));

  // ===== PADLOCK (origin at body centre) =====
  const lock = G(root, 'Padlock', 0, 1.55, -1.57);
  B(lock, 'LockBody', 'Brass', 0.56, 0.5, 0.22);
  B(lock, 'LockFace', 'Brass', 0.42, 0.32, 0.03, 0, -0.02, -0.12);
  B(lock, 'LockCapTop', 'Steel', 0.6, 0.07, 0.25, 0, 0.26, 0);
  B(lock, 'LockCapBottom', 'Steel', 0.6, 0.07, 0.25, 0, -0.26, 0);
  C(lock, 'KeyHole', 'SteelDark', 0.055, 0.03, 0, 0.0, -0.13, PI / 2);
  B(lock, 'KeySlot', 'SteelDark', 0.07, 0.15, 0.03, 0, -0.09, -0.13);
  const sh = [[0.16, 0.2, 0]];
  for (let k = 0; k <= 6; k++) { const a = (k * PI) / 6; sh.push([0.16 * Math.cos(a), 0.37 + 0.16 * Math.sin(a), 0]); }
  sh.push([-0.16, 0.2, 0]);
  rod(lock, 'Shackle', 'Steel', 0.06, sh);

  // ===== GLOW (rarity light plate, just under the lid) =====
  const glow = G(root, 'Glow', 0, 2.28, 0);
  B(glow, 'GlowPlate', 'Glow', 4.2, 0.02, 2.4);

  // ===== MARKERS =====
  X(root, 'LockPoint', 0, 2.08, -1.57);
  X(root, 'Hinge', 0, HY, HZ);
  X(root, 'Inside', 0, 1.34, 0);
  return root;
}

// ---------------------------------------------------------------------------
// VIEWER (browser only; needs an element #crate-viewer and the three import map)
async function viewer(host) {
  const THREE = await import('three');
  const { OrbitControls } = await import('three/addons/controls/OrbitControls.js');

  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
  host.appendChild(renderer.domElement);

  const BG = 0x0b0d0e;
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(BG); scene.fog = new THREE.Fog(BG, 16, 38);

  // soft night environment for the metals
  const pm = new THREE.PMREMGenerator(renderer), env = new THREE.Scene();
  env.add(new THREE.Mesh(new THREE.BoxGeometry(30, 30, 30), new THREE.MeshBasicMaterial({ color: 0x121518, side: THREE.BackSide })));
  const panel = (c, k, x, y, z, w, h) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide }));
    m.position.set(x, y, z); m.lookAt(0, 0, 0); env.add(m);
  };
  panel(0xffd9a8, 3, -6, 8, -8, 6, 3); panel(0x7fa0c8, 2, 7, 4, 8, 8, 3); panel(0x9aa4ae, 0.6, 0, -6, 0, 20, 20);
  scene.environment = pm.fromScene(env, 0.04).texture; scene.environmentIntensity = 0.5;

  scene.add(new THREE.HemisphereLight(0x8a9bb0, 0x1a1714, 0.35));
  const key = new THREE.DirectionalLight(0xffd6a0, 2.6); key.position.set(-6, 9, -8); key.castShadow = true;
  Object.assign(key.shadow.camera, { left: -10, right: 10, top: 10, bottom: -10, near: 1, far: 40 });
  key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -0.0004; key.shadow.normalBias = 0.02;
  scene.add(key);
  const rim = new THREE.DirectionalLight(0x7fa0c8, 1.8); rim.position.set(5, 5, 10); scene.add(rim);
  const fill = new THREE.DirectionalLight(0x9aaab8, 0.35); fill.position.set(9, 1.5, -4); scene.add(fill);

  const floor = new THREE.Mesh(new THREE.PlaneGeometry(80, 80), new THREE.MeshStandardMaterial({ color: 0x262725, roughness: 0.95 }));
  floor.rotation.x = -PI / 2; floor.receiveShadow = true; scene.add(floor);
  const grid = new THREE.GridHelper(40, 40, 0x3d4245, 0x202427); grid.position.y = 0.003; scene.add(grid);

  // two copies: closed (left) and open (right)
  const mk = (x) => { const pivot = new THREE.Group(); pivot.position.x = x; const c = Crate(THREE); pivot.add(c); scene.add(pivot); return { pivot, c }; };
  const closed = mk(-3.4), open = mk(3.4);
  const lidO = open.c.getObjectByName('Lid'), lockO = open.c.getObjectByName('Padlock'), glowMat = open.c.getObjectByName('GlowPlate').material;
  const inner = new THREE.PointLight(0xffd27a, 0, 7, 2); inner.position.set(0, 2.7, 0); open.c.add(inner);
  const lockHome = lockO.position.clone();

  const ease = (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
  const clamp = (v) => Math.min(1, Math.max(0, v));
  let openT = 1, playing = false, spin = true, silhouette = false;
  const setOpen = (t) => {
    const drop = clamp(t / 0.3), lt = ease(clamp((t - 0.25) / 0.75));
    lockO.position.set(lockHome.x, lockHome.y - (lockHome.y - 0.33) * drop * drop, lockHome.z);
    lockO.rotation.z = drop * 0.35; lockO.visible = t < 0.42;
    lidO.rotation.x = lt * 1.95;
    glowMat.emissiveIntensity = 0.2 + lt * 1.6; inner.intensity = lt * 14;
  };
  setOpen(1);

  // part counts
  const count = (o) => { let n = 0; o.traverse((m) => { if (m.isMesh) n++; }); return n; };
  const groups = ['Body', 'Lid', 'Padlock', 'Glow'].map((g) => `${g} ${count(closed.c.getObjectByName(g))}`).join(' · ');

  // HUD
  const mono = 'ui-monospace, "SFMono-Regular", Menlo, Consolas, monospace';
  const hud = document.createElement('div');
  hud.style.cssText = `position:absolute;left:20px;top:18px;font:12px/1.6 ${mono};color:#c8c5b6;letter-spacing:.04em;pointer-events:none`;
  hud.innerHTML = `<div style="color:#d9b21b;font-weight:700;letter-spacing:.2em">DAWN // SUPPLY CRATE</div>
    <div style="font-size:22px;color:#ece8da;margin:4px 0 2px">${count(closed.c)} parts</div>
    <div style="color:#8d8b80">${groups}</div><div style="color:#8d8b80">1 stud grid · front = −Z</div>`;
  host.appendChild(hud);
  const tags = document.createElement('div');
  tags.style.cssText = `position:absolute;right:20px;top:18px;font:11px/1.6 ${mono};color:#8d8b80;letter-spacing:.12em;text-align:right;pointer-events:none`;
  tags.innerHTML = 'LEFT · CLOSED + LOCKED<br>RIGHT · OPEN, PADLOCK OFF';
  host.appendChild(tags);

  const bar = document.createElement('div');
  bar.style.cssText = 'position:absolute;left:20px;bottom:18px;display:flex;gap:8px;flex-wrap:wrap;align-items:center';
  host.appendChild(bar);
  const btn = (label, fn) => {
    const b = document.createElement('button'); b.textContent = label;
    b.style.cssText = `font:600 11px ${mono};letter-spacing:.12em;color:#e6e2d4;background:#1a1d1f;border:1px solid #3a3f42;padding:9px 12px;cursor:pointer;text-transform:uppercase`;
    b.onmouseenter = () => (b.style.borderColor = '#d9b21b'); b.onmouseleave = () => (b.style.borderColor = '#3a3f42');
    b.onclick = () => fn(b); bar.appendChild(b); return b;
  };
  btn('▶ Open crate', () => { openT = 0; playing = true; setOpen(0); });
  btn('Close', () => { playing = false; openT = 0; setOpen(0); lockO.visible = true; });
  btn('Turntable: on', (b) => { spin = !spin; b.textContent = `Turntable: ${spin ? 'on' : 'off'}`; });
  const black = new THREE.MeshBasicMaterial({ color: 0x000000 });
  btn('Silhouette', () => {
    silhouette = !silhouette; scene.overrideMaterial = silhouette ? black : null;
    scene.background.set(silhouette ? 0xb9b7ae : BG); scene.fog.color.set(silhouette ? 0xb9b7ae : BG);
    grid.visible = floor.visible = !silhouette;
  });
  const sw = document.createElement('div'); sw.style.cssText = 'display:flex;gap:6px;margin-left:8px;align-items:center';
  bar.appendChild(sw);
  [['Common', 0xb8c2cc], ['Rare', 0x4a8cff], ['Epic', 0xa45cff], ['Legendary', 0xffb02e]].forEach(([n, c], i) => {
    const d = document.createElement('button'); d.title = n;
    const hex = '#' + c.toString(16).padStart(6, '0');
    d.style.cssText = `width:22px;height:22px;border:2px solid ${i === 3 ? '#e6e2d4' : '#1a1d1f'};background:${hex};cursor:pointer;padding:0`;
    d.onclick = () => {
      glowMat.color.set(c); glowMat.emissive.set(c); inner.color.set(c);
      [...sw.children].forEach((e) => (e.style.borderColor = '#1a1d1f')); d.style.borderColor = '#e6e2d4';
    };
    sw.appendChild(d); if (i === 3) d.onclick();
  });

  // camera: low front three-quarter
  const camera = new THREE.PerspectiveCamera(32, 1, 0.1, 200);
  const controls = new OrbitControls(camera, renderer.domElement);
  controls.target.set(0, 1.5, 0); controls.enableDamping = true; controls.maxPolarAngle = PI / 2 - 0.03;
  const dir = new THREE.Vector3(4.4, -0.3, -13).normalize();
  const resize = () => {
    const w = host.clientWidth, h = host.clientHeight;
    renderer.setSize(w, h); camera.aspect = w / h; camera.updateProjectionMatrix();
    const hHalf = Math.atan(Math.tan((camera.fov * PI) / 360) * camera.aspect);
    const d = Math.max(13.5, 7 / Math.tan(hHalf));
    camera.position.copy(controls.target).addScaledVector(dir, d); controls.update();
  };
  addEventListener('resize', resize); resize();

  const clock = new THREE.Clock();
  renderer.setAnimationLoop(() => {
    const dt = Math.min(clock.getDelta(), 0.05);
    if (spin) { closed.pivot.rotation.y += dt * 0.22; open.pivot.rotation.y += dt * 0.22; }
    if (playing) { openT = Math.min(1, openT + dt / 2.2); setOpen(openT); if (openT >= 1) playing = false; }
    controls.update(); renderer.render(scene, camera);
  });
}

if (typeof document !== 'undefined') {
  const host = document.getElementById('crate-viewer');
  if (host) viewer(host);
}

export const KIT = { Crate };
