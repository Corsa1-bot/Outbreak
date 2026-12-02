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

// ---------------------------------------------------------------------------
// GloveFist: R6-style closed RIGHT fist in the "Standard" glove. Envelope 1x1x1 on the origin.
// Knuckles -Z, wrist +Z, back of hand +Y, palm -Y, thumb -X.
// Depths: glove body (Cloth) -> pads/knuckle base (ClothDark) -> stitches + plates proud of those.
function GloveFist(THREE) {
  const { B, G } = tools(THREE);
  const root = G(null, 'GloveFist');
  const FX = [-0.295, -0.085, 0.125, 0.335]; // index -> little finger lanes (thumb side is -X)
  const FN = ['Index', 'Middle', 'Ring', 'Little'];

  // Core
  B(root, 'Hand', 'Cloth', 0.88, 0.70, 0.56, 0.02, -0.01, 0.02);
  B(root, 'Palm', 'Leather', 0.88, 0.10, 0.50, 0.02, -0.41, 0.05);

  // Back of hand: 2x2 raised pads, light stitches standing just proud of them
  const back = G(root, 'BackPanel');
  const padX = [-0.18, 0.22], padZ = [-0.01, 0.18];
  padZ.forEach((z, r) => padX.forEach((x, c) => {
    B(back, `Pad_${r ? 'Rear' : 'Front'}${c ? 'Outer' : 'Inner'}`, 'ClothDark', 0.36, 0.06, 0.16, x, 0.37, z, 0, (r + c) % 2 ? 0.025 : -0.02, 0);
  }));
  B(back, 'Stitch_Front', 'Same', 0.84, 0.07, 0.03, 0.02, 0.375, -0.12);
  B(back, 'Stitch_Mid', 'Same', 0.84, 0.07, 0.03, 0.02, 0.375, 0.085);
  B(back, 'Stitch_Rear', 'Same', 0.84, 0.07, 0.03, 0.02, 0.375, 0.285);
  B(back, 'Stitch_ThumbSide', 'Same', 0.03, 0.07, 0.435, -0.385, 0.375, 0.0825);
  B(back, 'Stitch_Centre', 'Same', 0.03, 0.07, 0.435, 0.02, 0.375, 0.0825);
  B(back, 'Stitch_LittleSide', 'Same', 0.03, 0.07, 0.435, 0.425, 0.375, 0.0825);

  // Hard knuckle guard: padded base wrapping the top-front edge, four plates on top + lips down the front
  const kn = G(root, 'KnuckleGuard');
  B(kn, 'KnuckleBase', 'ClothDark', 0.88, 0.08, 0.32, 0.02, 0.36, -0.30);
  FX.forEach((x, i) => {
    const wear = [0.03, -0.02, 0.015, -0.035][i];
    B(kn, `KnucklePlate_${FN[i]}`, 'Polymer', 0.19, 0.06, 0.26, x, 0.43, -0.31, 0, wear, 0);
    B(kn, `KnuckleLip_${FN[i]}`, 'Polymer', 0.19, 0.22, 0.04, x, 0.35, -0.48, 0, 0, wear * 0.5);
  });

  // Fingers folded down over the front, leather tips tucking back under to the palm
  const fg = G(root, 'Fingers');
  FX.forEach((x, i) => {
    B(fg, `Finger_${FN[i]}`, 'Cloth', 0.18, 0.58, 0.20, x, 0.03, -0.36);
    B(fg, `FingerTip_${FN[i]}`, 'Leather', 0.18, 0.20, 0.26, x, -0.36, -0.31);
    B(fg, `FingerPlate_${FN[i]}`, 'Polymer', 0.12, 0.09, 0.04, x, 0.13, -0.48, 0, 0, [-0.04, 0.03, -0.02, 0.04][i]);
  });

  // Thumb: base block on the -X side, wrapping across the front of index/middle, leather tip
  const th = G(root, 'Thumb');
  B(th, 'ThumbBase', 'Cloth', 0.10, 0.36, 0.58, -0.47, -0.12, -0.17);
  B(th, 'ThumbWrap', 'Cloth', 0.50, 0.20, 0.08, -0.29, -0.16, -0.50);
  B(th, 'ThumbTip', 'Leather', 0.12, 0.21, 0.09, 0.02, -0.16, -0.50);

  // Wrist strap with stitched edges all the way round and a ridged velcro pull tab on the back
  const wr = G(root, 'WristStrap');
  B(wr, 'Strap', 'ClothDark', 0.96, 0.90, 0.20, 0, -0.01, 0.40);
  [0.315, 0.485].forEach((z, i) => {
    const e = i ? 'Rear' : 'Front';
    B(wr, `StrapStitch_${e}_Back`, 'Same', 0.92, 0.03, 0.03, 0, 0.455, z);
    B(wr, `StrapStitch_${e}_Palm`, 'Same', 0.92, 0.03, 0.03, 0, -0.475, z);
    B(wr, `StrapStitch_${e}_Thumb`, 'Same', 0.03, 0.86, 0.03, -0.495, -0.01, z);
    B(wr, `StrapStitch_${e}_Little`, 'Same', 0.03, 0.86, 0.03, 0.495, -0.01, z);
  });
  B(wr, 'VelcroTab', 'Rubber', 0.36, 0.05, 0.12, 0.06, 0.465, 0.40, 0, 0.03, 0);
  [-0.075, 0.015, 0.105, 0.195].forEach((x, i) => B(wr, `VelcroRidge_${i + 1}`, 'Rubber', 0.03, 0.03, 0.10, x, 0.505, 0.40, 0, 0.03, 0));

  return root;
}

// ---------------------------------------------------------------------------
// Viewer scene (browser only; skipped when three.js isn't resolvable, e.g. in the converter).
function runViewer(THREE) {
  const host = document.getElementById('glove-viewer') || document.body;
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.setScissorTest(true);
  renderer.domElement.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;display:block';
  host.appendChild(renderer.domElement);

  const BG = 0x0b0d0f;
  const makeScene = () => {
    const s = new THREE.Scene(); s.background = new THREE.Color(BG);
    s.add(new THREE.HemisphereLight(0x7d8ca3, 0x16120d, 0.9));
    const moon = new THREE.DirectionalLight(0xc6d4ff, 2.2); moon.position.set(2.5, 5, 4);
    moon.castShadow = true; moon.shadow.mapSize.set(1024, 1024); moon.shadow.bias = -0.0005;
    Object.assign(moon.shadow.camera, { left: -3, right: 3, top: 3, bottom: -3, near: 0.5, far: 20 });
    s.add(moon);
    const fire = new THREE.DirectionalLight(0xff9a50, 0.9); fire.position.set(-3, -1, -2); s.add(fire);
    return s;
  };
  const sleeveMat = tools(THREE).M('Furniture');
  const addSleeve = (s) => {
    const m = new THREE.Mesh(new THREE.BoxGeometry(0.95, 0.95, 4), sleeveMat);
    m.position.set(0, 0, 2.5); m.castShadow = m.receiveShadow = true; s.add(m);
  };

  const fistA = GloveFist(THREE);
  const fistB = GloveFist(THREE);
  const pink = new THREE.MeshStandardMaterial({ name: 'Cloth', color: 0xff9ec8, roughness: PAL.Cloth[1], metalness: PAL.Cloth[2] });
  fistB.traverse((o) => { if (o.isMesh && o.material.name === 'Cloth') o.material = pink; });
  const fistC = GloveFist(THREE);
  let parts = 0; fistA.traverse((o) => { if (o.isMesh) parts++; });

  const sA = makeScene(); sA.add(fistA); addSleeve(sA);
  const sB = makeScene(); sB.add(fistB); addSleeve(sB);
  const sC = makeScene(); sC.add(fistC);
  const floor = new THREE.Mesh(new THREE.BoxGeometry(3, 0.02, 3), new THREE.MeshStandardMaterial({ color: 0x15181b, roughness: 1 }));
  floor.position.y = -0.53; floor.receiveShadow = true; sC.add(floor);

  const POVS = {
    down: { pos: [0.32, 1.0, 3.4], at: [0, -0.02, -0.2], label: 'down the arm' },
    raised: { pos: [-1.7, -1.5, 2.6], at: [0, 0, -0.1], label: 'arm raised (-Y / -X)' },
    front: { pos: [0.9, 0.5, -2.6], at: [0, 0, 0], label: 'from the front' },
  };
  let pov = 'down';
  const camA = new THREE.PerspectiveCamera(42, 1, 0.05, 50);
  const camB = new THREE.PerspectiveCamera(42, 1, 0.05, 50);
  const camC = new THREE.PerspectiveCamera(38, 1, 0.05, 50);
  camC.position.set(1.9, 1.15, 1.9); camC.lookAt(0, -0.05, 0);
  const applyPov = () => {
    const p = POVS[pov];
    [camA, camB].forEach((c) => { c.position.set(...p.pos); c.lookAt(...p.at); });
    povBtn.textContent = `View: ${p.label}`;
  };

  // UI
  const css = 'position:absolute;font:500 12px/1.3 ui-monospace,Menlo,Consolas,monospace;letter-spacing:.04em;color:#c9c4b4;pointer-events:none;text-transform:uppercase';
  const labels = ['01 · First-person', '02 · Cloth → 0xff9ec8', '03 · Turntable'].map((t, i) => {
    const d = document.createElement('div'); d.textContent = t;
    d.style.cssText = `${css};top:16px;left:calc(${(i * 100) / 3}% + 18px)`; host.appendChild(d); return d;
  });
  const bar = document.createElement('div');
  bar.style.cssText = 'position:absolute;left:18px;right:18px;bottom:16px;display:flex;gap:10px;align-items:center;font:500 12px/1 ui-monospace,Menlo,Consolas,monospace;letter-spacing:.04em;color:#c9c4b4;text-transform:uppercase';
  bar.innerHTML = `<span>GloveFist · <b style="color:#e3dcc6">${parts}</b> parts</span><span style="flex:1"></span>`;
  const mkBtn = (t) => {
    const b = document.createElement('button'); b.textContent = t;
    b.style.cssText = 'font:inherit;letter-spacing:inherit;text-transform:inherit;color:#e3dcc6;background:#1a1d20;border:1px solid #33383c;border-radius:3px;padding:8px 12px;cursor:pointer';
    bar.appendChild(b); return b;
  };
  const povBtn = mkBtn('');
  const silBtn = mkBtn('Silhouette: off');
  host.appendChild(bar);
  povBtn.onclick = () => { const k = Object.keys(POVS); pov = k[(k.indexOf(pov) + 1) % k.length]; applyPov(); };
  const black = new THREE.MeshBasicMaterial({ color: 0x000000 });
  let sil = false;
  silBtn.onclick = () => {
    sil = !sil; silBtn.textContent = `Silhouette: ${sil ? 'on' : 'off'}`;
    [sA, sB, sC].forEach((s) => { s.overrideMaterial = sil ? black : null; s.background.set(sil ? 0x8a8f94 : BG); });
    labels.forEach((l) => { l.style.color = sil ? '#111' : '#c9c4b4'; });
  };
  applyPov();

  const views = [[sA, camA], [sB, camB], [sC, camC]];
  const clock = new THREE.Clock();
  const frame = () => {
    const w = host.clientWidth, h = host.clientHeight;
    renderer.setSize(w, h, false);
    fistC.rotation.y = clock.getElapsedTime() * 0.45;
    const vw = Math.floor(w / 3);
    views.forEach(([s, c], i) => {
      const x = i * vw, cw = i === 2 ? w - x : vw;
      c.aspect = cw / h; c.updateProjectionMatrix();
      renderer.setViewport(x, 0, cw, h); renderer.setScissor(x, 0, cw - (i < 2 ? 1 : 0), h);
      renderer.render(s, c);
    });
    requestAnimationFrame(frame);
  };
  frame();
}

if (typeof window !== 'undefined' && typeof document !== 'undefined' && !window.GLOVE_NO_VIEWER) {
  import('three').then((T) => runViewer(T)).catch(() => {});
}

export const KIT = { GloveFist };
