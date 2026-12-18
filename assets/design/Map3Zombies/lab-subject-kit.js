// Outbreak — Map 3 (The Lab) zombies: SubjectZombie, the hazmat crawler (first seen dropping from the vent in the
// Blackwell vault ending). Brief: brief-subject.md. Normal-zombie scale (~6 studs, like the Map 1 Feral).
// Box/Cylinder/Sphere only; 15 R15 groups from rig(), no extra groups, no Core. Glow: Toxin only (eyes + status lamp).
import { tools, rig, lit, N } from '../Map2Bosses/asylum-base.js';

// suit yellow + grime ride on the Canvas slots; Coat = the darker yellow panels / folds; CoatWear = dirt
const SUIT = {
  Skin: 0x6f7764, SkinDark: 0x474d40, Canvas: 0xbc9622, CanvasDirty: 0x7d6420, Coat: 0x9a7a1a, CoatWear: 0x5a4a22,
  Visor: 0x1f2b29, Polymer: 0x2a2b29, Rubber: 0x24211f,
};

function SubjectZombie(THREE) {
  const T = lit(tools(THREE, SUIT), {}), { B, C, S } = T;
  // the visor is dark smoked glass, not a glow
  T.M('Visor').emissive.setHex(0x000000); T.M('Visor').emissiveIntensity = 0; T.M('Visor').opacity = 0.55;
  const D = {
    head: [1.15, 1.2, 1.15], ut: [2.0, 1.7, 1.15], lt: [1.85, 0.5, 1.05], ua: [0.8, 1.2, 0.8], la: [0.75, 1.25, 0.75],
    hand: [0.7, 0.45, 0.55], ul: [0.9, 1.2, 0.9], ll: [0.8, 1.3, 0.8], foot: [0.8, 0.4, 1.2], legX: 0.48, armA: 0.18, neck: -0.15, headZ: -0.3,
  };
  const { root, P } = rig(T, 'SubjectZombie', D);
  const UP = new THREE.Vector3(0, 1, 0);
  // corrugated hose: alternating fat / thin rings along a quadratic curve a -> b -> c (part-local)
  const hose = (g, n, a, b, c, count, rFat = 0.12, rThin = 0.095) => {
    const at = (t) => [0, 1, 2].map((k) => (1 - t) * (1 - t) * a[k] + 2 * (1 - t) * t * b[k] + t * t * c[k]);
    let len = 0, prev = at(0);
    for (let i = 1; i <= 24; i++) { const p = at(i / 24); len += Math.hypot(p[0] - prev[0], p[1] - prev[1], p[2] - prev[2]); prev = p; }
    const L = (len / count) * 1.02;
    for (let i = 0; i < count; i++) {
      const t = (i + 0.5) / count, p = at(t), q = at(Math.min(1, t + 0.01)), r = at(Math.max(0, t - 0.01));
      const d = new THREE.Vector3(q[0] - r[0], q[1] - r[1], q[2] - r[2]).normalize();
      const o = C(g, n + i, i % 2 ? 'Polymer' : 'Rubber', i % 2 ? rThin : rFat, L, ...p);
      o.quaternion.setFromUnitVectors(UP, d);
    }
    return at(1);
  };
  const PI2 = Math.PI / 2;

  // ---- Head: boxy hood, big cracked visor (a corner gone), the face dim behind it, two green eyes, respirator + filter
  {
    const h = P.Head;
    B(h, 'Hood', 'Canvas', 1.4, 1.35, 1.4, 0, 0.05, 0.05);
    B(h, 'HoodTopSeam', 'Coat', 1.43, 0.08, 1.1, 0, 0.73, 0.1);
    B(h, 'HoodBackGrime', 'CanvasDirty', 1.1, 0.7, 0.05, 0, -0.05, 0.77);
    B(h, 'HoodChin', 'Canvas', 1.36, 0.32, 1.3, 0, -0.62, 0.08);
    B(h, 'NeckTape', 'Rubber', 1.44, 0.13, 1.44, 0, -0.66, 0.08);
    for (const s of [-1, 1]) {
      B(h, N(s) + 'HoodSideSeam', 'Coat', 0.05, 1.2, 0.08, s * 0.71, 0.0, 0.1);
      B(h, N(s) + 'HoodVent', 'SteelDark', 0.06, 0.18, 0.18, s * 0.72, 0.35, 0.3);
      B(h, N(s) + 'HoodGrime', 'CanvasDirty', 0.05, 0.4, 0.7, s * 0.71, -0.35, 0.15);
    }
    // the face, recessed behind the glass
    B(h, 'Face', 'SkinDark', 0.94, 0.62, 0.04, 0, 0.12, -0.67);
    B(h, 'Brow', 'Skin', 0.8, 0.1, 0.05, 0, 0.32, -0.69);
    B(h, 'Nose', 'Skin', 0.12, 0.16, 0.06, 0, 0.1, -0.7);
    B(h, 'Jaw', 'Skin', 0.46, 0.14, 0.05, 0, -0.1, -0.695);
    B(h, 'Mouth', 'Stitch', 0.3, 0.09, 0.04, 0, -0.02, -0.705);
    for (const s of [-1, 1]) {
      B(h, N(s) + 'EyeSocket', 'Stitch', 0.2, 0.14, 0.03, s * 0.2, 0.2, -0.695);
      S(h, N(s) + 'Eye', 'Toxin', 0.06, s * 0.2, 0.2, -0.71);
      B(h, N(s) + 'Cheek', 'Skin', 0.14, 0.18, 0.04, s * 0.32, 0.02, -0.695);
    }
    // visor frame (rubber ring) + smoked glass with the top corner (viewer's top-left) broken out
    B(h, 'VisorTop', 'Rubber', 1.16, 0.1, 0.16, 0, 0.48, -0.74);
    B(h, 'VisorBottom', 'Rubber', 1.16, 0.12, 0.16, 0, -0.24, -0.74);
    for (const s of [-1, 1]) B(h, N(s) + 'VisorSide', 'Rubber', 0.11, 0.72, 0.16, s * 0.525, 0.12, -0.74);
    B(h, 'VisorGlass', 'Visor', 0.94, 0.45, 0.03, 0, 0.025, -0.77);
    B(h, 'VisorGlassTop', 'Visor', 0.66, 0.19, 0.03, -0.14, 0.345, -0.77);
    B(h, 'VisorShard', 'Visor', 0.12, 0.1, 0.03, 0.25, 0.3, -0.77, 0, 0, 0.5);
    B(h, 'VisorShard2', 'Visor', 0.08, 0.12, 0.03, 0.4, 0.27, -0.77, 0, 0, -0.4);
    // cracks fanning from one impact point near the hole
    const hit = [0.12, 0.27];
    B(h, 'CrackHit', 'Chrome', 0.07, 0.07, 0.02, hit[0], hit[1], -0.79, 0, 0, 0.6);
    [[0.34, -2.5], [0.42, -1.9], [0.3, -0.9], [0.24, 2.6], [0.36, -3.0]].forEach(([len, ang], i) => {
      const x = hit[0] + Math.cos(ang) * len / 2, y = hit[1] + Math.sin(ang) * len / 2;
      B(h, 'Crack' + i, 'Chrome', len, 0.03, 0.015, x, y, -0.79, 0, 0, ang);
    });
    B(h, 'CrackBranch', 'Chrome', 0.18, 0.025, 0.015, -0.12, -0.02, -0.79, 0, 0, -0.5);
    // respirator, grill, filter can on the left, hose stub on the right
    B(h, 'Respirator', 'Polymer', 0.62, 0.36, 0.3, 0, -0.44, -0.8);
    B(h, 'RespPlate', 'Steel', 0.38, 0.22, 0.05, 0, -0.44, -0.97);
    for (let i = 0; i < 3; i++) B(h, 'RespSlat' + i, 'SteelDark', 0.3, 0.03, 0.03, 0, -0.37 - i * 0.07, -1.0);
    C(h, 'FilterRim', 'Rubber', 0.2, 0.08, -0.4, -0.5, -0.86, PI2, 0, 0);
    C(h, 'Filter', 'Steel', 0.17, 0.24, -0.4, -0.5, -0.98, PI2, 0, 0);
    C(h, 'FilterFace', 'SteelDark', 0.12, 0.03, -0.4, -0.5, -1.11, PI2, 0, 0);
    B(h, 'FilterBand', 'Coat', 0.36, 0.05, 0.05, -0.4, -0.5, -1.05);
    C(h, 'HoseCollar', 'Steel', 0.13, 0.12, 0.34, -0.5, -0.82, 0, 0, PI2);
    // front run of the hose: off the respirator, down to the right collarbone (continues in UpperTorso)
    hose(h, 'HoseFront', [0.42, -0.52, -0.82], [0.62, -0.66, -0.8], [0.55, -0.85, -0.6], 3);
  }

  // ---- UpperTorso: baggy suit, zip, hazard diamond, status lamp, badge, straps, the air tank + the hose to it
  {
    const u = P.UpperTorso;
    B(u, 'Suit', 'Canvas', 2.1, 1.75, 1.25, 0, 0, 0);
    B(u, 'Yoke', 'Coat', 1.9, 0.5, 0.06, 0, 0.5, -0.63);
    B(u, 'BellyGrime', 'CanvasDirty', 1.2, 0.45, 0.05, 0.1, -0.6, -0.635);
    B(u, 'BackGrime', 'CanvasDirty', 1.6, 0.5, 0.05, 0, -0.55, 0.635);
    B(u, 'Zip', 'SteelDark', 0.08, 1.6, 0.05, 0.12, -0.05, -0.65);
    B(u, 'ZipPull', 'Steel', 0.1, 0.18, 0.05, 0.12, 0.45, -0.68);
    B(u, 'Collar', 'Coat', 1.4, 0.2, 1.1, 0, 0.88, 0);
    for (const s of [-1, 1]) {
      B(u, N(s) + 'ShoulderPad', 'Canvas', 0.55, 0.32, 1.28, s * 0.85, 0.74, 0);
      B(u, N(s) + 'ShoulderDust', 'CanvasDirty', 0.5, 0.04, 1.0, s * 0.85, 0.915, 0);
      B(u, N(s) + 'SideSeam', 'Coat', 0.05, 1.6, 0.08, s * 1.05, -0.05, 0);
      B(u, N(s) + 'WaistFold', 'Coat', 0.9, 0.07, 0.06, s * 0.5, -0.78, -0.635);
      // harness straps: over the shoulder, down the front to a buckle, down the back to the tank
      B(u, N(s) + 'Strap', 'SteelDark', 0.16, 0.07, 1.36, s * 0.62, 0.9, 0);
      B(u, N(s) + 'StrapFront', 'SteelDark', 0.16, 1.0, 0.05, s * 0.62, 0.4, -0.655);
      B(u, N(s) + 'Buckle', 'Brass', 0.22, 0.14, 0.05, s * 0.62, 0.0, -0.68);
      B(u, N(s) + 'BuckleTongue', 'SteelDark', 0.14, 0.2, 0.04, s * 0.62, -0.16, -0.67);
      B(u, N(s) + 'StrapBack', 'SteelDark', 0.16, 1.1, 0.05, s * 0.55, 0.35, 0.655);
    }
    // hazard diamond + status lamp + badge
    B(u, 'Hazard', 'Coat', 0.36, 0.36, 0.04, -0.28, 0.25, -0.655, 0, 0, Math.PI / 4);
    B(u, 'HazardInner', 'Rubber', 0.18, 0.18, 0.04, -0.28, 0.25, -0.67, 0, 0, Math.PI / 4);
    B(u, 'LampHousing', 'Polymer', 0.22, 0.16, 0.08, 0.36, 0.3, -0.66);
    B(u, 'StatusLamp', 'Toxin', 0.13, 0.08, 0.05, 0.36, 0.3, -0.7);
    B(u, 'BadgeClip', 'SteelDark', 0.08, 0.1, 0.05, -0.3, -0.12, -0.67);
    B(u, 'Badge', 'Bandage', 0.28, 0.38, 0.03, -0.3, -0.33, -0.66);
    B(u, 'BadgePhoto', 'CoatWear', 0.12, 0.14, 0.02, -0.35, -0.27, -0.675);
    B(u, 'BadgeStripe', 'Coat', 0.28, 0.05, 0.02, -0.3, -0.46, -0.675);
    // tears: left ribs (skin through), right shoulder (flap lifted)
    B(u, 'LeftRibTear', 'CanvasDirty', 0.05, 0.52, 0.5, -1.06, -0.25, -0.1);
    B(u, 'LeftRibSkin', 'Skin', 0.05, 0.36, 0.32, -1.075, -0.25, -0.1);
    B(u, 'LeftRibBone', 'SkinDark', 0.04, 0.05, 0.3, -1.09, -0.2, -0.1);
    B(u, 'LeftRibFlap', 'Canvas', 0.05, 0.28, 0.24, -1.1, -0.05, -0.34, 0, 0.4, 0.3);
    B(u, 'RightShoulderTear', 'CanvasDirty', 0.4, 0.05, 0.4, 0.88, 0.92, -0.25);
    B(u, 'RightShoulderSkin', 'Skin', 0.26, 0.05, 0.26, 0.88, 0.935, -0.25);
    B(u, 'RightShoulderFlap', 'Canvas', 0.3, 0.05, 0.22, 0.9, 1.0, -0.5, -0.7, 0, 0);
    // air tank on the back
    C(u, 'Tank', 'Steel', 0.32, 1.3, 0, 0.02, 0.96);
    C(u, 'TankBase', 'SteelDark', 0.34, 0.1, 0, -0.66, 0.96);
    C(u, 'TankCap', 'SteelDark', 0.22, 0.14, 0, 0.73, 0.96);
    C(u, 'Valve', 'Brass', 0.06, 0.24, 0, 0.9, 0.96);
    C(u, 'ValveWheel', 'Brass', 0.14, 0.04, 0, 1.0, 0.96);
    for (const y of [0.42, -0.36]) C(u, 'TankBand' + (y > 0 ? 'Top' : 'Low'), 'Rubber', 0.335, 0.08, 0, y, 0.96);
    C(u, 'Gauge', 'SteelDark', 0.12, 0.06, 0.24, 0.55, 1.2, PI2, 0, 0);
    C(u, 'GaugeFace', 'Bandage', 0.09, 0.02, 0.24, 0.55, 1.235, PI2, 0, 0);
    B(u, 'GaugeNeedle', 'Rubber', 0.02, 0.07, 0.01, 0.25, 0.57, 1.25, 0, 0, -0.6);
    B(u, 'TankLabel', 'Coat', 0.3, 0.2, 0.02, 0, 0.1, 1.285);
    C(u, 'TankOutlet', 'Steel', 0.08, 0.14, 0.3, 0.72, 0.96, 0, 0, PI2);
    C(u, 'TankOutletLow', 'Steel', 0.08, 0.14, -0.3, -0.5, 0.96, 0, 0, PI2);
    // the breathing hose: from the collarbone over the right shoulder, down the back into the tank's outlet
    hose(u, 'Hose', [0.55, 0.55, -0.85], [1.0, 1.3, -0.1], [0.38, 0.72, 0.96], 11);
  }

  // ---- LowerTorso: hips, belt, pouch, the torn second hose dragging past the left hip
  {
    const l = P.LowerTorso;
    B(l, 'Hips', 'Canvas', 2.0, 0.62, 1.2, 0, -0.02, 0);
    B(l, 'Belt', 'Rubber', 2.04, 0.15, 1.24, 0, 0.12, 0);
    B(l, 'BeltBuckle', 'Brass', 0.24, 0.16, 0.05, 0, 0.12, -0.645);
    B(l, 'Pouch', 'Polymer', 0.38, 0.32, 0.2, 0.68, -0.05, -0.68);
    B(l, 'PouchFlap', 'Rubber', 0.4, 0.1, 0.22, 0.68, 0.1, -0.69);
    B(l, 'CrotchFold', 'Coat', 0.6, 0.07, 0.05, 0, -0.2, -0.605);
    B(l, 'HipGrime', 'CanvasDirty', 0.8, 0.3, 0.05, -0.45, -0.12, -0.605);
    const end = hose(l, 'TornHose', [-0.3, 0.48, 0.96], [-1.25, 0.35, 0.95], [-1.12, -0.75, 0.15], 7);
    C(l, 'TornCoupling', 'Steel', 0.13, 0.16, end[0], end[1] - 0.06, end[2]);
    B(l, 'TornCouplingLip', 'SteelDark', 0.2, 0.05, 0.12, end[0] + 0.03, end[1] - 0.16, end[2], 0, 0, 0.5);
  }

  // ---- Arms: baggy sleeves with elbow folds, taped cuffs, chunky rubber gloves (3 fingers + thumb)
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Sleeve', 'Canvas', 0.96, 1.25, 0.96, 0, 0, 0);
    B(ua, 'SleeveSeam', 'Coat', 0.06, 1.2, 0.98, s * 0.47, 0, 0);
    B(ua, 'ElbowFold', 'Coat', 0.99, 0.09, 0.99, 0, -0.5, 0);
    B(la, 'Sleeve', 'Canvas', 0.9, 1.25, 0.9, 0, 0.02, 0);
    B(la, 'ElbowFold', 'Coat', 0.93, 0.08, 0.93, 0, 0.42, 0);
    B(la, 'CuffTape', 'Rubber', 0.97, 0.22, 0.97, 0, -0.5, 0);
    B(la, 'CuffTapeWrap', 'Rubber', 0.95, 0.07, 0.95, 0, -0.3, 0, 0, 0, s * 0.1);
    B(la, 'CuffGrime', 'CanvasDirty', 0.92, 0.12, 0.92, 0, -0.2, 0);
    B(hd, 'Glove', 'Rubber', 0.82, 0.5, 0.72, 0, 0.04, 0);
    B(hd, 'GloveCuff', 'Rubber', 0.92, 0.2, 0.82, 0, 0.28, 0);
    B(hd, 'GloveWear', 'CoatWear', 0.84, 0.08, 0.74, 0, 0.12, 0);
    [-0.22, 0, 0.22].forEach((z, i) => B(hd, 'Finger' + i, 'Rubber', 0.28, 0.42, 0.2, 0, -0.38 - Math.abs(z) * 0.2, z - 0.02));
    B(hd, 'Thumb', 'Rubber', 0.2, 0.3, 0.2, -s * 0.3, -0.12, -0.3, 0, 0, -s * 0.4);
  }
  // left forearm tear (skin + a lifted flap)
  {
    const la = P.LeftLowerArm;
    B(la, 'Tear', 'CanvasDirty', 0.5, 0.5, 0.05, 0, 0.0, -0.46);
    B(la, 'TearSkin', 'Skin', 0.34, 0.36, 0.04, 0, 0.0, -0.475);
    B(la, 'TearVein', 'SkinDark', 0.05, 0.3, 0.03, 0.06, 0.0, -0.49);
    B(la, 'TearFlap', 'Canvas', 0.32, 0.22, 0.05, 0.05, 0.26, -0.5, -0.5, 0, 0);
  }

  // ---- Legs: baggy trousers, knee folds + grime, taped ankles, thick rubber boots
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], ft = P[n + 'Foot'];
    B(ul, 'Leg', 'Canvas', 1.0, 1.22, 1.0, 0, 0, 0);
    B(ul, 'OuterSeam', 'Coat', 0.05, 1.2, 0.08, s * 0.5, 0, 0);
    B(ul, 'KneeFold', 'Coat', 1.02, 0.09, 1.02, 0, -0.5, 0);
    B(ll, 'Leg', 'Canvas', 0.95, 1.3, 0.95, 0, 0, 0);
    B(ll, 'KneeFold', 'Coat', 0.97, 0.08, 0.97, 0, 0.48, 0);
    B(ll, 'KneeGrime', 'CanvasDirty', 0.8, 0.4, 0.05, 0, 0.3, -0.48);
    B(ll, 'AnkleTape', 'Rubber', 1.0, 0.22, 1.0, 0, -0.42, 0);
    B(ll, 'AnkleTapeWrap', 'Rubber', 0.98, 0.07, 0.98, 0, -0.24, 0, s * 0.08, 0, 0);
    B(ft, 'BootShaft', 'Rubber', 0.98, 0.34, 0.98, 0, 0.3, 0.2);
    B(ft, 'Boot', 'Rubber', 0.92, 0.36, 1.3, 0, 0.0, 0);
    B(ft, 'BootToe', 'Polymer', 0.88, 0.16, 0.28, 0, -0.02, -0.56);
    B(ft, 'Sole', 'Polymer', 0.96, 0.12, 1.36, 0, -0.17, 0);
    B(ft, 'SoleGrime', 'CoatWear', 0.98, 0.04, 1.38, 0, -0.1, 0);
  }
  // right thigh tear (a flap hanging down) + a loose strip of suit off the right calf
  {
    const ul = P.RightUpperLeg, ll = P.RightLowerLeg;
    B(ul, 'Tear', 'CanvasDirty', 0.5, 0.45, 0.05, 0.05, 0.12, -0.51);
    B(ul, 'TearSkin', 'Skin', 0.34, 0.3, 0.04, 0.05, 0.12, -0.525);
    B(ul, 'TearFlap', 'Canvas', 0.36, 0.3, 0.05, 0.05, -0.18, -0.56, 0.3, 0, 0);
    B(ll, 'LooseStrip', 'Canvas', 0.2, 0.72, 0.05, 0.28, -0.18, 0.52, 0.15, 0, 0.05);
    B(ll, 'LooseStripEnd', 'CanvasDirty', 0.18, 0.22, 0.05, 0.3, -0.6, 0.58, 0.2, 0, 0.1);
  }
  return root;
}

export const KIT = { SubjectZombie };
