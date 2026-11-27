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

// SOVEREIGN: .50 box hand cannon. Origin = pistol-grip centre. Barrel face -Z at z -0.672 (bore disc -0.6765), hammer spur +Z at ~+0.25.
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

  // ── Fixed barrel (Silver, z -0.10..-0.672). Cross-section: 0.07 crown, 45° chamfers out to 0.09 upper flanks (flutes, mark),
  //    SteelWorn 45° bevel strips stepping in to a 0.06 lower half. Reads as a flat-topped triangle with a light line each side.
  const FZ = -0.672, BL = 0.572, BZ = -0.386;
  B(H, 'BarrelTop', 'Silver', 0.09, 0.04, BL, 0, 0.145, BZ);
  B(H, 'BarrelCrown', 'Silver', 0.07, 0.012, BL, 0, 0.169, BZ);
  B(H, 'BarrelLow', 'Silver', 0.06, 0.05, BL, 0, 0.103, BZ);
  for (const [s, k] of SIDES) {
    B(H, 'BarrelBevel' + k, 'SteelWorn', 0.012, 0.021, BL, s * 0.0333, 0.1217, BZ, 0, 0, -s * PI / 4);
    B(H, 'BarrelChamfer' + k, 'Silver', 0.01, 0.014, BL, s * 0.0365, 0.1665, BZ, 0, 0, s * PI / 4);
    [0.133, 0.145, 0.157].forEach((y, i) => B(H, 'Flute' + k + i, 'Rubber', 0.004, 0.006, 0.4, s * 0.0445, y, -0.43));
    B(H, 'BarrelMark' + k, 'Gold', 0.004, 0.026, 0.09, s * 0.0455, 0.141, -0.165);
    [-0.03, -0.01, 0.01, 0.03].forEach((dz, i) => B(H, 'BarrelMarkTooth' + k + i, 'Gold', 0.004, 0.012, 0.012, s * 0.0455, 0.154, -0.165 + dz, PI / 4));
  }
  B(H, 'Rail', 'SteelDark', 0.04, 0.015, 0.55, 0, 0.1825, -0.385);
  for (let i = 0; i < 8; i++) B(H, 'RailSlot' + i, 'Rubber', 0.042, 0.006, 0.012, 0, 0.188, -0.14 - i * 0.065);
  B(H, 'FrontSightBase', 'SteelDark', 0.03, 0.006, 0.03, 0, 0.193, -0.635);
  B(H, 'FrontSightBlade', 'Silver', 0.012, 0.019, 0.022, 0, SLN - 0.0095, -0.635);
  // squared muzzle face: SteelWorn chamfer ring catching the light around the black bore disc
  C(H, 'MuzzleChamfer', 'SteelWorn', 0.034, 0.004, 0, BY, FZ - 0.001, ...AZ);
  C(H, 'MuzzleBore', 'Rubber', 0.03, 0.004, 0, BY, FZ - 0.0025, ...AZ);
  B(H, 'MuzzleWear', 'SteelWorn', 0.07, 0.005, 0.005, 0, 0.175, FZ, PI / 4);
  B(H, 'BarrelSeam', 'Rubber', 0.094, 0.1, 0.004, 0, 0.128, -0.1);

  // ── Frame (SteelDark): rear block under the slide, gas housing forward to z -0.665, gas piston strip under the barrel
  B(H, 'FrameRear', 'SteelDark', 0.104, 0.05, 0.31, 0, 0.055, 0.015);
  B(H, 'SlideSeam', 'Rubber', 0.106, 0.003, 0.31, 0, 0.0805, 0.015);
  B(H, 'GasHousing', 'SteelDark', 0.056, 0.035, 0.515, 0, 0.0525, -0.3975);
  C(H, 'GasPiston', 'Steel', 0.012, 0.5, 0, 0.075, -0.4, ...AZ);
  B(H, 'GasHousingSeam', 'Rubber', 0.06, 0.033, 0.003, 0, 0.0525, -0.2);
  B(H, 'GasHousingCap', 'SteelDark', 0.06, 0.039, 0.01, 0, 0.0525, -0.66);
  C(H, 'GasPlug', 'Steel', 0.01, 0.006, 0, 0.0525, -0.667, ...AZ);
  for (const [s, k] of SIDES) {
    B(H, 'GasHousingPlate' + k, 'SteelDark', 0.006, 0.022, 0.4, s * 0.03, 0.0525, -0.42);
    screw(H, 'GasScrewF' + k, s * 0.033, 0.0525, -0.6, s);
    screw(H, 'GasScrewR' + k, s * 0.033, 0.0525, -0.24, s);
    B(H, 'FrameBevel' + k, 'SteelDark', 0.01, 0.01, 0.31, s * 0.052, 0.03, 0.015, 0, 0, PI / 4);
    B(H, 'FramePlate' + k, 'SteelDark', 0.004, 0.026, 0.12, s * 0.053, 0.055, 0.1);
    B(H, 'HammerEar' + k, 'SteelDark', 0.012, 0.04, 0.045, s * 0.025, 0.095, 0.19);
  }
  // left-side controls: slide stop, takedown, mag release (small raised plates)
  B(H, 'SlideStop', 'SteelDark', 0.005, 0.012, 0.07, -0.0545, 0.07, -0.03);
  B(H, 'SlideStopTab', 'SteelWorn', 0.007, 0.016, 0.014, -0.056, 0.07, 0.0);
  B(H, 'Takedown', 'SteelDark', 0.005, 0.018, 0.02, -0.0545, 0.06, -0.128);
  C(H, 'MagReleaseRing', 'Rubber', 0.015, 0.004, -0.053, 0.046, -0.075, ...AX);
  C(H, 'MagRelease', 'SteelDark', 0.011, 0.008, -0.055, 0.046, -0.075, ...AX);
  C(H, 'TriggerPin', 'Steel', 0.005, 0.108, 0, 0.045, -0.108, ...AX);

  // ── Short beavertail: frame tang under the hammer, then two segments curving down over the web of the hand (~0.05 behind)
  B(H, 'FrameTang', 'SteelDark', 0.08, 0.04, 0.05, 0, 0.06, 0.19);
  B(H, 'Beavertail', 'SteelDark', 0.08, 0.02, 0.03, 0, 0.065, 0.215, 0.4);
  B(H, 'BeavertailTip', 'SteelDark', 0.08, 0.016, 0.018, 0, 0.054, 0.229, 1.1);
  B(H, 'BeavertailWear', 'SteelWorn', 0.05, 0.003, 0.022, 0, 0.0747, 0.219, 0.4);
  // one clean cocked hammer: gold body + flat spur with a dark hole through it, cocked back 30°
  C(H, 'HammerPin', 'Steel', 0.006, 0.064, 0, 0.088, 0.185, ...AX);
  const HP = G(H, 'HammerPivot', 0, 0.088, 0.185, PI / 6);
  B(HP, 'Hammer', 'Gold', 0.03, 0.06, 0.022, 0, 0.026, 0);
  B(HP, 'HammerSpur', 'Gold', 0.03, 0.028, 0.044, 0, 0.066, 0.008);
  C(HP, 'HammerSpurHole', 'Rubber', 0.008, 0.032, 0, 0.066, 0.012, ...AX);
  [-0.004, 0.008, 0.02].forEach((z, i) => B(HP, 'HammerSpurGroove' + i, 'Rubber', 0.031, 0.003, 0.004, 0, 0.0795, z));

  // ── Closed squared trigger guard: flat front, flat bottom, joined to the frame in front and the grip behind; hook at the lower front
  B(H, 'GuardFront', 'SteelDark', 0.05, 0.125, 0.02, 0, -0.0225, -0.225);
  B(H, 'GuardBottom', 'SteelDark', 0.05, 0.02, 0.21, 0, -0.075, -0.13);
  B(H, 'GuardRearWeb', 'SteelDark', 0.05, 0.03, 0.03, 0, -0.07, -0.05, RAKE);
  B(H, 'GuardFillet', 'SteelDark', 0.05, 0.014, 0.014, 0, -0.065, -0.215, PI / 4);
  B(H, 'GuardHook', 'SteelDark', 0.05, 0.024, 0.03, 0, -0.08, -0.248);
  B(H, 'GuardHookTip', 'SteelDark', 0.05, 0.022, 0.012, 0, -0.058, -0.257);
  B(H, 'GuardHookNotch', 'Rubber', 0.046, 0.016, 0.016, 0, -0.06, -0.243);
  for (const [s, k] of SIDES) B(H, 'GuardPlate' + k, 'SteelDark', 0.004, 0.008, 0.17, s * 0.026, -0.075, -0.135);
  B(H, 'GuardWear', 'SteelWorn', 0.036, 0.04, 0.004, 0, -0.025, -0.2355);
  B(H, 'Trigger', 'Gold', 0.02, 0.065, 0.018, 0, -0.005, -0.12, 0.15);
  B(H, 'TriggerShoe', 'Gold', 0.022, 0.025, 0.02, 0, -0.035, -0.113, -0.2);
  B(H, 'TriggerSlot', 'Rubber', 0.03, 0.004, 0.05, 0, 0.029, -0.12);

  // ── Grip: 0.10 x 0.30 x 0.135 wrap-around rubber (raked). Full width from y -0.215 to 0.05; the top 0.035 narrows to 0.086
  //    and tucks up inside the frame. Stippled side panels, 3 finger grooves, backstrap + seam.
  const GP = G(H, 'PistolGrip', 0, 0, 0, RAKE);
  B(GP, 'GripRubber', 'Rubber', 0.1, 0.265, 0.135, 0, -0.0825, 0);
  B(GP, 'GripRubberTop', 'Rubber', 0.086, 0.035, 0.13, 0, 0.0675, 0);
  for (const [s, k] of SIDES) {
    B(GP, 'GripPanel' + k, 'Rubber', 0.008, 0.19, 0.095, s * 0.052, -0.1, 0.01);
    for (let r = 0; r < 7; r++) for (let c = 0; c < 4; c++)
      B(GP, 'Stipple' + k + r + c, 'Rubber', 0.004, 0.012, 0.012, s * 0.0575, -0.1 + (r - 3) * 0.023, 0.01 + (c - 1.5) * 0.02);
  }
  [-0.08, -0.122, -0.164, -0.206].forEach((y, i) => C(GP, 'FrontStrapRidge' + i, 'Rubber', 0.01, 0.096, 0, y, -0.0675, ...AX));
  B(GP, 'Backstrap', 'Rubber', 0.07, 0.2, 0.008, 0, -0.105, 0.07);
  B(GP, 'BackstrapSeam', 'SteelDark', 0.072, 0.003, 0.01, 0, 0.0, 0.07);

  // ── Slide (moves): Silver body z -0.10..0.17, SteelDark top strip + Silver rib, angled rear serrations, port, notch sight, ambi safety
  const SL = G(root, 'Slide');
  B(SL, 'SlideBody', 'Silver', 0.09, 0.1, 0.27, 0, 0.13, 0.035);
  B(SL, 'SlideTopStrip', 'SteelDark', 0.06, 0.01, 0.25, 0, 0.185, 0.035);
  B(SL, 'SlideTopRib', 'Silver', 0.02, 0.004, 0.19, 0, 0.192, 0.015);
  for (const [s, k] of SIDES) {
    B(SL, 'SlideBevel' + k, 'Silver', 0.012, 0.012, 0.27, s * 0.045, 0.18, 0.035, 0, 0, PI / 4);
    B(SL, 'SlideWear' + k, 'SteelWorn', 0.013, 0.013, 0.08, s * 0.0455, 0.18, 0.12, 0, 0, PI / 4);
    for (let i = 0; i < 7; i++) B(SL, 'Serration' + k + i, 'Rubber', 0.006, 0.06, 0.008, s * 0.045, 0.115, 0.04 + i * 0.015, 0.3);
    C(SL, 'SafetyHub' + k, 'Gold', 0.013, 0.006, s * 0.048, 0.16, 0.15, ...AX);
    B(SL, 'SafetyPaddle' + k, 'Gold', 0.006, 0.016, 0.04, s * 0.051, 0.152, 0.165, 0.5);
  }
  C(SL, 'SafetyPin', 'Steel', 0.007, 0.112, 0, 0.16, 0.15, ...AX);
  B(SL, 'RearSightLeft', 'SteelDark', 0.018, 0.025, 0.02, -0.016, SLN - 0.0125, 0.15);
  B(SL, 'RearSightRight', 'SteelDark', 0.018, 0.025, 0.02, 0.016, SLN - 0.0125, 0.15);
  B(SL, 'EjectionPortRecess', 'Rubber', 0.006, 0.05, 0.1, 0.0445, 0.14, -0.035);
  B(SL, 'PortCase', 'Brass', 0.004, 0.022, 0.05, 0.046, 0.135, -0.045);
  B(SL, 'Extractor', 'SteelWorn', 0.004, 0.008, 0.04, 0.0465, 0.155, 0.03);

  // ── Mag: 7-round .50, full grip length (raked), base pad 0.012 proud, left witness slot with one brass round
  const MG = G(root, 'Mag');
  const MR = G(MG, 'MagRake', 0, 0, 0, RAKE);
  B(MR, 'MagBody', 'SteelDark', 0.06, 0.29, 0.1, 0, -0.07, 0);
  B(MR, 'MagBasePad', 'Rubber', 0.102, 0.0125, 0.137, 0, -0.2208, 0);
  B(MR, 'MagFloorPlate', 'SteelDark', 0.104, 0.003, 0.139, 0, -0.2155, 0);
  B(MR, 'WitnessSlot', 'SteelDark', 0.003, 0.07, 0.016, -0.0515, -0.14, -0.053);
  C(MR, 'WitnessSlotTop', 'SteelDark', 0.008, 0.003, -0.0515, -0.105, -0.053, ...AX);
  C(MR, 'WitnessSlotLow', 'SteelDark', 0.008, 0.003, -0.0515, -0.175, -0.053, ...AX);
  B(MR, 'WitnessRound', 'Brass', 0.002, 0.014, 0.012, -0.0525, -0.155, -0.053);

  // ── Markers
  X(root, 'Grip', 0, 0, 0);
  X(root, 'Muzzle', 0, BY, FZ - 0.0045);
  X(root, 'LeftGrip', -0.075, -0.14, 0.035);
  X(root, 'EjectionPort', 0.05, 0.14, -0.035);
  return root;
}

// ── Scene: turntable + barrel and slide-rear close-ups. mountScene(THREE, hostElement, { RoomEnvironment }?)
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
  const FLOOR = -0.26;
  const grid = new THREE.GridHelper(6, 6, 0x4b5057, 0x2b2f34); grid.position.y = FLOOR; main.add(grid);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), new THREE.ShadowMaterial({ opacity: 0.5 }));
  floor.rotation.x = -PI / 2; floor.position.y = FLOOR - 0.001; floor.receiveShadow = true; main.add(floor);
  const spin = new THREE.Group(); main.add(spin);
  const gun = Sovereign(THREE); gun.position.z = 0.213; spin.add(gun); // pivot on the gun's length centre
  const parts = prep(gun);
  // grey grip reference block beside the grip (0.3 to the left), same height/rake
  const ref = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.28, 0.12), new THREE.MeshStandardMaterial({ color: 0x8e8e8e, roughness: 0.9 }));
  ref.name = 'RefBlock'; ref.position.set(-0.3, 0, 0.213); ref.rotation.x = RAKE; ref.castShadow = true; spin.add(ref);
  const camMain = new THREE.PerspectiveCamera(28, 1, 0.05, 50);
  camMain.position.set(3.7, 0.6, 0); camMain.lookAt(0, 0.08, 0);

  // close-ups (static second instance)
  const close = stage(0x0f1114);
  const gun2 = Sovereign(THREE); prep(gun2); close.add(gun2);
  const camBarrel = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const camRear = new THREE.PerspectiveCamera(34, 1, 0.02, 20);
  const back = new THREE.PointLight(0xffd6a0, 0.8, 1.5, 1.5); back.position.set(-0.45, 0.35, -0.1); close.add(back);

  // labels
  const lab = (txt) => {
    const d = document.createElement('div'); d.textContent = txt;
    Object.assign(d.style, { position: 'absolute', font: '11px/1.4 ui-monospace, Menlo, Consolas, monospace', letterSpacing: '0.12em', textTransform: 'uppercase', color: '#a3a9b0', pointerEvents: 'none', whiteSpace: 'pre' });
    host.appendChild(d); return d;
  };
  const lMain = lab(`Sovereign · box hand cannon · .50\n${parts} parts · 1-stud grid · grey = grip ref`);
  const lA = lab('Barrel · profile · flutes · rail · muzzle'), lB = lab('Slide rear · serrations · safety · hammer');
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
      fit(camBarrel, L.a, [0, 0.12, -0.5], [0.65 + sw, 0.3, -0.75], 0.26, 0.12);
      fit(camRear, L.b, [0, 0.12, 0.17], [0.6 + sw, 0.35, 0.7], 0.14, 0.1);
    }
    { // fit the ~0.93-stud gun + ref block in any aspect
      const [, , w, h] = L.main, tv = Math.tan(14 * PI / 180);
      const d = Math.max(0.34 / tv, 0.62 / (tv * (w / h)));
      camMain.position.set(d, 0.6 * d / 3.7 - 0.01, 0); camMain.lookAt(0, -0.01, 0);
    }
    draw(main, camMain, L.main); draw(close, camBarrel, L.a); draw(close, camRear, L.b);
    raf = requestAnimationFrame(tick);
  };
  tick();
  return () => { cancelAnimationFrame(raf); ro.disconnect(); renderer.dispose(); host.innerHTML = ''; };
}

export const KIT = { Sovereign };
