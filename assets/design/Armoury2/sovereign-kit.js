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

// SOVEREIGN: .50 box hand cannon. Origin = pistol-grip centre. Muzzle face -Z at z -0.622, beavertail tip +Z at ~+0.29.
function Sovereign(THREE) {
  const { B, C, S, G, X } = tools(THREE, { Silver: 0xb9bdc0 });
  const root = G(null, 'Sovereign');
  const H = G(root, 'Handle');
  const BY = 0.125, SLN = 0.215; // bore y, sight line (rear posts + front blade tops)
  const AX = [0, 0, PI / 2], AZ = [PI / 2, 0, 0];
  const SIDES = [[1, 'R'], [-1, 'L']];
  const screw = (p, n, f, y, z, s, r = 0.009) => {
    C(p, n + 'Hole', 'Rubber', r, 0.004, f, y, z, ...AX);
    C(p, n, 'Steel', r * 0.6, 0.004, f + s * 0.0015, y, z, ...AX);
  };

  // ── Fixed barrel (Silver, z -0.10..-0.62): wide top + narrow lower box + tilted slope strips = flat-topped triangle
  B(H, 'BarrelTop', 'Silver', 0.085, 0.05, 0.51, 0, 0.15, -0.355);
  B(H, 'BarrelLow', 'Silver', 0.06, 0.045, 0.51, 0, 0.1025, -0.355);
  for (const [s, k] of SIDES) {
    B(H, 'BarrelSlope' + k, 'Silver', 0.008, 0.047, 0.51, s * 0.0325, 0.1025, -0.355, 0, 0, -s * 0.27);
    B(H, 'BarrelBevel' + k, 'Silver', 0.012, 0.012, 0.51, s * 0.0425, 0.175, -0.355, 0, 0, PI / 4);
    [0.132, 0.145, 0.158].forEach((y, i) => B(H, 'Flute' + k + i, 'Rubber', 0.004, 0.009, 0.3, s * 0.0425, y, -0.39));
    B(H, 'BarrelMark' + k, 'Gold', 0.004, 0.03, 0.08, s * 0.0445, 0.145, -0.17);
    [-0.0267, 0, 0.0267].forEach((dz, i) => B(H, 'BarrelMarkTooth' + k + i, 'Gold', 0.004, 0.014, 0.014, s * 0.0445, 0.16, -0.17 + dz, PI / 4));
  }
  B(H, 'Rail', 'SteelDark', 0.04, 0.015, 0.5, 0, 0.1825, -0.355);
  for (let i = 0; i < 8; i++) B(H, 'RailSlot' + i, 'Rubber', 0.042, 0.006, 0.012, 0, 0.188, -0.14 - i * 0.055);
  B(H, 'FrontSightBase', 'SteelDark', 0.03, 0.006, 0.03, 0, 0.193, -0.59);
  B(H, 'FrontSightBlade', 'Silver', 0.012, 0.019, 0.022, 0, SLN - 0.0095, -0.59);
  // squared muzzle face: frame around a dark square recess, chamfered lip, black bore disc 0.004 deep
  const MZ = -0.616;
  B(H, 'MuzzleFaceTop', 'Silver', 0.087, 0.022, 0.012, 0, 0.166, MZ);
  B(H, 'MuzzleFaceLow', 'Silver', 0.062, 0.017, 0.012, 0, 0.0865, MZ);
  for (const [s, k] of SIDES) {
    B(H, 'MuzzleFace' + k, 'Silver', 0.0115, 0.06, 0.012, s * 0.036, BY, MZ, 0, 0, -s * 0.27);
    B(H, 'MuzzleChamfer' + k, 'Silver', 0.008, 0.06, 0.008, s * 0.03, BY, -0.622, 0, PI / 4);
  }
  B(H, 'MuzzleChamferTop', 'Silver', 0.06, 0.008, 0.008, 0, 0.155, -0.622, PI / 4);
  B(H, 'MuzzleChamferLow', 'Silver', 0.06, 0.008, 0.008, 0, 0.095, -0.622, PI / 4);
  B(H, 'MuzzleRecess', 'SteelDark', 0.062, 0.062, 0.004, 0, BY, -0.612);
  C(H, 'MuzzleBore', 'Rubber', 0.03, 0.004, 0, BY, -0.616, ...AZ);
  B(H, 'MuzzleWear', 'SteelWorn', 0.087, 0.005, 0.005, 0, 0.177, -0.622, PI / 4);
  B(H, 'BarrelSeam', 'Rubber', 0.092, 0.102, 0.004, 0, 0.13, -0.1);

  // ── Frame (SteelDark): rear block under the slide, gas housing forward to z -0.60, gas piston strip
  B(H, 'FrameRear', 'SteelDark', 0.09, 0.05, 0.33, 0, 0.055, 0.025);
  B(H, 'GasHousing', 'SteelDark', 0.07, 0.035, 0.46, 0, 0.0525, -0.37);
  C(H, 'GasPiston', 'Steel', 0.012, 0.44, 0, 0.075, -0.37, ...AZ);
  B(H, 'GasHousingSeam', 'Rubber', 0.074, 0.033, 0.003, 0, 0.0525, -0.16);
  B(H, 'GasHousingCap', 'SteelDark', 0.074, 0.039, 0.01, 0, 0.0525, -0.605);
  C(H, 'GasPlug', 'Steel', 0.01, 0.006, 0, 0.0525, -0.612, ...AZ);
  for (const [s, k] of SIDES) {
    B(H, 'GasHousingPlate' + k, 'SteelDark', 0.006, 0.022, 0.38, s * 0.038, 0.0525, -0.38);
    screw(H, 'GasScrewF' + k, s * 0.041, 0.0525, -0.52, s);
    screw(H, 'GasScrewR' + k, s * 0.041, 0.0525, -0.24, s);
    B(H, 'FrameBevel' + k, 'SteelDark', 0.01, 0.01, 0.33, s * 0.045, 0.03, 0.025, 0, 0, PI / 4);
    B(H, 'HammerEar' + k, 'SteelDark', 0.012, 0.04, 0.04, s * 0.025, 0.095, 0.175);
  }
  // left-side controls: slide stop, takedown, mag release (small raised plates)
  B(H, 'SlideStop', 'SteelDark', 0.005, 0.012, 0.07, -0.0475, 0.07, -0.03);
  B(H, 'SlideStopTab', 'SteelWorn', 0.007, 0.016, 0.014, -0.049, 0.07, 0.0);
  B(H, 'Takedown', 'SteelDark', 0.005, 0.016, 0.025, -0.0475, 0.05, -0.12);
  C(H, 'MagReleaseRing', 'Rubber', 0.015, 0.004, -0.045, 0.045, -0.08, ...AX);
  C(H, 'MagRelease', 'SteelDark', 0.011, 0.008, -0.048, 0.045, -0.08, ...AX);
  C(H, 'TriggerPin', 'Steel', 0.005, 0.094, 0, 0.045, -0.045, ...AX);
  // tall beavertail + cocked gold hammer with a ringed spur
  B(H, 'Beavertail', 'SteelDark', 0.075, 0.028, 0.11, 0, 0.05, 0.235, -0.2);
  B(H, 'BeavertailTip', 'SteelDark', 0.075, 0.012, 0.012, 0, 0.06, 0.29, PI / 4);
  B(H, 'BeavertailWear', 'SteelWorn', 0.05, 0.003, 0.05, 0, 0.066, 0.25, -0.2);
  C(H, 'HammerPin', 'Steel', 0.006, 0.062, 0, 0.088, 0.17, ...AX);
  B(H, 'Hammer', 'Gold', 0.03, 0.06, 0.02, 0, 0.111, 0.189, 0.7);
  C(H, 'HammerSpur', 'Gold', 0.016, 0.024, 0, 0.135, 0.21, ...AX);
  C(H, 'HammerSpurHole', 'Rubber', 0.007, 0.026, 0, 0.135, 0.21, ...AX);

  // ── Squared trigger guard (flat front, finger hook) + gold trigger
  B(H, 'GuardFront', 'SteelDark', 0.045, 0.11, 0.02, 0, -0.02, -0.23);
  B(H, 'GuardBottom', 'SteelDark', 0.045, 0.02, 0.19, 0, -0.075, -0.135);
  B(H, 'GuardHook', 'SteelDark', 0.045, 0.018, 0.022, 0, -0.085, -0.249);
  for (const [s, k] of SIDES) B(H, 'GuardPlate' + k, 'SteelDark', 0.004, 0.008, 0.16, s * 0.0245, -0.075, -0.13);
  B(H, 'GuardWear', 'SteelWorn', 0.035, 0.04, 0.004, 0, -0.03, -0.2405);
  B(H, 'Trigger', 'Gold', 0.02, 0.065, 0.018, 0, 0, -0.11, 0.15);
  B(H, 'TriggerShoe', 'Gold', 0.022, 0.025, 0.02, 0, -0.033, -0.105, -0.2);
  B(H, 'TriggerSlot', 'Rubber', 0.03, 0.004, 0.05, 0, 0.029, -0.11);

  // ── Grip: wrap-around rubber on a SteelDark grip frame (top narrows to 0.08 inside the frame/slide band)
  const GP = G(H, 'PistolGrip', 0, 0, 0, RAKE);
  B(GP, 'GripRubber', 'Rubber', 0.1, 0.19, 0.135, 0, -0.055, 0);
  B(GP, 'GripFrame', 'SteelDark', 0.08, 0.11, 0.12, 0, 0.095, 0);
  for (const [s, k] of SIDES) {
    B(GP, 'GripPanel' + k, 'Rubber', 0.008, 0.15, 0.1, s * 0.054, -0.06, 0.005);
    for (let r = 0; r < 7; r++) for (let c = 0; c < 4; c++)
      B(GP, 'Stipple' + k + r + c, 'Rubber', 0.004, 0.012, 0.012, s * 0.06, -0.06 + (r - 3) * 0.018, 0.005 + (c - 1.5) * 0.02);
  }
  [0, -0.045, -0.09, -0.135].forEach((y, i) => C(GP, 'FrontStrapRidge' + i, 'Rubber', 0.011, 0.096, 0, y, -0.0675, ...AX));
  B(GP, 'Backstrap', 'Rubber', 0.07, 0.17, 0.008, 0, -0.06, 0.07);
  B(GP, 'BackstrapSeam', 'SteelDark', 0.072, 0.003, 0.01, 0, 0.026, 0.07);

  // ── Slide (moves): Silver body, SteelDark top strip + Silver rib, angled rear serrations, port, notch sight, ambi safety
  const SL = G(root, 'Slide');
  B(SL, 'SlideBody', 'Silver', 0.09, 0.1, 0.26, 0, 0.13, 0.03);
  B(SL, 'SlideTopStrip', 'SteelDark', 0.06, 0.01, 0.24, 0, 0.185, 0.03);
  B(SL, 'SlideTopRib', 'Silver', 0.02, 0.004, 0.2, 0, 0.192, 0.02);
  for (const [s, k] of SIDES) {
    B(SL, 'SlideBevel' + k, 'Silver', 0.012, 0.012, 0.26, s * 0.045, 0.18, 0.03, 0, 0, PI / 4);
    B(SL, 'SlideWear' + k, 'SteelWorn', 0.013, 0.013, 0.08, s * 0.0455, 0.18, 0.11, 0, 0, PI / 4);
    [0.045, 0.06, 0.075, 0.09, 0.105, 0.12].forEach((z, i) => B(SL, 'Serration' + k + i, 'Rubber', 0.006, 0.085, 0.008, s * 0.045, 0.13, z, 0.3));
    C(SL, 'SafetyHub' + k, 'Gold', 0.013, 0.006, s * 0.048, 0.155, 0.145, ...AX);
    B(SL, 'SafetyPaddle' + k, 'Gold', 0.006, 0.016, 0.04, s * 0.05, 0.145, 0.16, 0.5);
  }
  C(SL, 'SafetyPin', 'Steel', 0.008, 0.11, 0, 0.155, 0.145, ...AX);
  B(SL, 'RearSightLeft', 'SteelDark', 0.018, 0.025, 0.02, -0.016, SLN - 0.0125, 0.14);
  B(SL, 'RearSightRight', 'SteelDark', 0.018, 0.025, 0.02, 0.016, SLN - 0.0125, 0.14);
  B(SL, 'EjectionPortRecess', 'Rubber', 0.006, 0.05, 0.1, 0.0445, 0.14, -0.03);
  B(SL, 'PortCase', 'Brass', 0.004, 0.022, 0.05, 0.046, 0.135, -0.04);
  B(SL, 'Extractor', 'SteelWorn', 0.004, 0.008, 0.04, 0.0465, 0.155, 0.035);

  // ── Mag: 7-round .50, flush in the grip (raked), base pad 0.01 proud, left witness slot with one brass round
  const MG = G(root, 'Mag');
  const MR = G(MG, 'MagRake', 0, 0, 0, RAKE);
  B(MR, 'MagBody', 'SteelDark', 0.06, 0.26, 0.1, 0, -0.02, 0);
  B(MR, 'MagBasePad', 'Rubber', 0.095, 0.014, 0.125, 0, -0.153, 0);
  B(MR, 'MagBaseSeam', 'SteelDark', 0.097, 0.003, 0.127, 0, -0.1455, 0);
  B(MR, 'WitnessSlot', 'SteelDark', 0.003, 0.07, 0.016, -0.0515, -0.09, -0.052);
  C(MR, 'WitnessSlotTop', 'SteelDark', 0.008, 0.003, -0.0515, -0.055, -0.052, ...AX);
  C(MR, 'WitnessSlotLow', 'SteelDark', 0.008, 0.003, -0.0515, -0.125, -0.052, ...AX);
  B(MR, 'WitnessRound', 'Brass', 0.002, 0.012, 0.012, -0.0525, -0.11, -0.052);

  // ── Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, -0.622);
  X(root, 'LeftGrip', -0.07, -0.095, 0.02);
  X(root, 'EjectionPort', 0.05, 0.14, -0.03);
  return root;
}

// ── Scene: turntable + optic and magazine close-ups. mountScene(THREE, hostElement, { RoomEnvironment }?)
export function mountScene(THREE, host, { RoomEnvironment } = {}) {
  if (getComputedStyle(host).position === 'static') host.style.position = 'relative';
  Object.assign(host.style, { overflow: 'hidden', background: '#131518' });
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
  renderer.setScissorTest(true);
  Object.assign(renderer.domElement.style, { position: 'absolute', inset: '0', width: '100%', height: '100%', display: 'block' });
  host.appendChild(renderer.domElement);
  const env = RoomEnvironment ? new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture : null;

  const prep = (gun) => { let n = 0; gun.traverse((o) => { if (o.isMesh) { n++; if (o.material.transparent) o.castShadow = false; } }); return n; };
  const stage = (bg) => {
    const sc = new THREE.Scene(); sc.background = new THREE.Color(bg);
    if (env) { sc.environment = env; sc.environmentIntensity = 0.3; }
    sc.add(new THREE.HemisphereLight(0x8a96a8, 0x1a1712, 0.7));
    const key = new THREE.DirectionalLight(0xffdca8, 2.6); key.position.set(2.5, 3.5, 1.2); key.castShadow = true;
    key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -1.6, right: 1.6, top: 1.6, bottom: -1.6, near: 0.5, far: 10 });
    key.shadow.bias = -0.0004; key.shadow.normalBias = 0.01;
    const rim = new THREE.DirectionalLight(0x86aee0, 1.6); rim.position.set(-2.5, 1.6, -2.5);
    sc.add(key, rim); return sc;
  };

  // main turntable
  const main = stage(0x131518);
  const FLOOR = -0.22;
  const grid = new THREE.GridHelper(6, 6, 0x4b5057, 0x2b2f34); grid.position.y = FLOOR; main.add(grid);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.5 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR - 0.001; floor.receiveShadow = true; main.add(floor);
  const spin = new THREE.Group(); main.add(spin);
  const gun = Sovereign(THREE); gun.position.z = 0.17; spin.add(gun); // pivot on the gun's length centre
  const parts = prep(gun);
  // grey grip reference block beside the grip (0.3 to the left), same height/rake
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8e8e8e, roughness: 0.9 }));
  ref.name = 'RefBlock'; ref.position.set(-0.3, 0, 0.17); ref.rotation.x = RAKE; ref.castShadow = true; spin.add(ref);
  const camMain = new THREE.PerspectiveCamera(28, 1, 0.05, 50);
  camMain.position.set(3.7, 0.6, 0); camMain.lookAt(0, 0.08, 0);

  // close-ups (static second instance)
  const close = stage(0x0f1114);
  const gun2 = Sovereign(THREE); prep(gun2); close.add(gun2);
  const camRecv = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const camBipod = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const back = new THREE.PointLight(0xffd6a0, 0.8, 1.5, 1.5); back.position.set(-0.45, 0.35, -0.1); close.add(back);

  // labels
  const lab = (txt) => {
    const d = document.createElement('div'); d.textContent = txt;
    Object.assign(d.style, { position: 'absolute', font: '11px/1.4 ui-monospace, Menlo, Consolas, monospace', letterSpacing: '0.12em', textTransform: 'uppercase', color: '#a3a9b0', pointerEvents: 'none', whiteSpace: 'pre' });
    host.appendChild(d); return d;
  };
  const lMain = lab(`Sovereign · box hand cannon · .50\n${parts} parts · 1-stud grid · grey = grip ref`);
  const lA = lab('Barrel · profile · flutes · muzzle'), lB = lab('Slide rear · safety · hammer');
  const lines = [0, 1].map(() => { const d = document.createElement('div'); Object.assign(d.style, { position: 'absolute', background: '#2a2e33', pointerEvents: 'none' }); host.appendChild(d); return d; });

  let W = 1, Hh = 1, L;
  const layout = (w, h) => w >= h * 1.1
    ? { main: [0, 0, w * 0.64, h], a: [w * 0.64, 0, w * 0.36, h / 2], b: [w * 0.64, h / 2, w * 0.36, h / 2], v: true }
    : { main: [0, 0, w, h * 0.58], a: [0, h * 0.58, w / 2, h * 0.42], b: [w / 2, h * 0.58, w / 2, h * 0.42], v: false };
  const resize = () => {
    W = host.clientWidth || 1; Hh = host.clientHeight || 1; renderer.setSize(W, Hh, false); L = layout(W, Hh);
    const at = (el, r) => Object.assign(el.style, { left: r[0] + 16 + 'px', top: r[1] + 14 + 'px' });
    at(lMain, L.main); at(lA, L.a); at(lB, L.b);
    if (L.v) { Object.assign(lines[0].style, { left: L.a[0] + 'px', top: '0', width: '1px', height: Hh + 'px' }); Object.assign(lines[1].style, { left: L.a[0] + 'px', top: L.b[1] + 'px', width: L.a[2] + 'px', height: '1px' }); }
    else { Object.assign(lines[0].style, { left: '0', top: L.a[1] + 'px', width: W + 'px', height: '1px' }); Object.assign(lines[1].style, { left: L.b[0] + 'px', top: L.b[1] + 'px', width: '1px', height: L.b[3] + 'px' }); }
  };
  const ro = new ResizeObserver(resize); ro.observe(host); resize();

  const draw = (sc, cam, [x, y, w, h]) => {
    const gy = Hh - y - h; renderer.setViewport(x, gy, w, h); renderer.setScissor(x, gy, w, h);
    cam.aspect = w / h; cam.updateProjectionMatrix(); renderer.render(sc, cam);
  };
  let raf;
  const t0 = performance.now();
  const tick = () => {
    const t = (performance.now() - t0) / 1000;
    spin.rotation.y = t * 0.25;
    const sw = Math.sin(t * 0.4) * 0.06;
    { // fit each close-up to its panel aspect: dir = view direction from target, hw/hh = half-extents to keep in frame
      const fit = (cam, [, , w, h], t, dir, hw, hh) => {
        const tv = Math.tan(17 * PI / 180), d = 1.15 * Math.max(hh / tv, hw / (tv * (w / h)));
        const n = Math.hypot(...dir); cam.position.set(t[0] + dir[0] / n * d, t[1] + dir[1] / n * d, t[2] + dir[2] / n * d); cam.lookAt(...t);
      };
      fit(camRecv, L.a, [0, 0.12, -0.4], [0.6 + sw, 0.35, -0.7], 0.32, 0.13);
      fit(camBipod, L.b, [0, 0.11, 0.14], [0.55 + sw, 0.4, 0.7], 0.17, 0.12);
    }
    { // fit the full 1.95-stud length + ref block in any aspect
      const [, , w, h] = L.main, tv = Math.tan(14 * PI / 180);
      const d = Math.max(0.36 / tv, 0.62 / (tv * (w / h)));
      camMain.position.set(d, 0.6 * d / 3.7 + 0.02, 0); camMain.lookAt(0, 0.02, 0);
    }
    draw(main, camMain, L.main); draw(close, camRecv, L.a); draw(close, camBipod, L.b);
    raf = requestAnimationFrame(tick);
  };
  tick();
  return () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); host.innerHTML = ''; };
}

export const KIT = { Sovereign };
