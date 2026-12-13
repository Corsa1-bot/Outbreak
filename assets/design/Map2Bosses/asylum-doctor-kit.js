// Outbreak — Map 2 (Blackwell Asylum) boss 2: THE HEAD DOCTOR (round 10). ~12.6 studs to the head mirror, IV staff to 14.
// Tall, thin head surgeon: long white coat, head mirror, IV drip stand staff with a violet serum bag, syringe bandolier,
// three syringes fanned between the knuckles of the throwing hand, a glowing glass ampoule Core in a rib-spread chest.
// Box/Cylinder/Sphere only; 15 R15 groups (local) + one root-space `IVStand` group (hangs off the LeftHand joint in game).
import { tools, rig, lit, N } from './asylum-base.js';

function HeadDoctorBoss(THREE) {
  const T = lit(tools(THREE, { Skin: 0x8a8478, SkinDark: 0x5f5a52, Eye: 0xf0e0ff, Scrubs: 0xd3d3c9, Chrome: 0xc9cdd1, Serum: 0xa88cff }), { Serum: [0x6a32ff, 2.6] }),
    { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0xb070ff); T.M('Eye').emissiveIntensity = 1.4;
  const UP = new THREE.Vector3(0, 1, 0), PI2 = Math.PI / 2;
  const rod = (g, n, m, r, a, b) => {
    const d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    const o = C(g, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
  const D = {
    head: [1.5, 1.8, 1.6], ut: [3.6, 3.4, 2.2], lt: [2.4, 1.0, 1.8], ua: [1.0, 3.0, 1.0], la: [0.95, 3.0, 0.95],
    hand: [1.0, 1.4, 0.6], ul: [1.1, 2.7, 1.1], ll: [0.95, 2.8, 0.95], foot: [1.0, 0.6, 1.8], legX: 0.75, armA: 0.12, neck: -0.2, headZ: -0.6,
  };
  const { root, P } = rig(T, 'HeadDoctorBoss', D);
  // build pieces in a rotated temp frame, then bake them flat into the part group (no nested groups)
  const bake = (part, pos, rot, build) => {
    const t = T.G(part, '_tmp', ...pos, ...rot); build(t);
    root.updateMatrixWorld(true);
    for (const c of [...t.children]) part.attach(c);
    part.remove(t);
  };
  // syringe along local +Y (plunger end up, needle down), barrel centred on the origin. k = scale.
  const syringe = (t, n, k, full) => {
    C(t, n, 'Glass', 0.1 * k, 0.6 * k, 0, 0, 0);
    C(t, n + 'Fill', 'Serum', 0.065 * k, 0.42 * k, 0, -0.06 * k, 0);
    B(t, n + 'Plunger', 'Chrome', Math.max(0.06, 0.07 * k), 0.3 * k, Math.max(0.06, 0.07 * k), 0, 0.45 * k, 0);
    B(t, n + 'Needle', 'Steel', 0.06, 0.42 * k, 0.06, 0, -0.51 * k, 0);
    if (full) {
      B(t, n + 'Flange', 'Chrome', 0.38 * k, 0.06, 0.14 * k, 0, 0.32 * k, 0);
      C(t, n + 'Ring', 'Chrome', 0.11 * k, 0.06, 0, 0.66 * k, 0, PI2, 0, 0);
    }
  };

  // Head — gaunt, surgical cap, mask with a brown stain, round spectacles, violet eyes, HEAD MIRROR over the right brow
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.2, 1.3, 1.35, 0, 0.15, 0.05);
  B(h, 'Cap', 'Canvas', 1.3, 0.35, 1.42, 0, 0.88, 0.05);
  B(h, 'Jaw', 'Skin', 1.0, 0.6, 1.1, 0, -0.55, -0.1);
  B(h, 'Brow', 'SkinDark', 1.15, 0.16, 0.18, 0, 0.42, -0.64);
  B(h, 'MaskFront', 'Scrubs', 1.05, 0.75, 0.1, 0, -0.35, -0.72);
  B(h, 'MaskPleatA', 'Gown', 1.0, 0.06, 0.06, 0, -0.22, -0.78);
  B(h, 'MaskPleatB', 'Gown', 1.0, 0.06, 0.06, 0, -0.48, -0.78);
  B(h, 'MaskStain', 'Rust', 0.35, 0.22, 0.06, 0.08, -0.62, -0.78);
  B(h, 'MaskKnot', 'Canvas', 0.22, 0.15, 0.08, 0, -0.15, 0.74);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'CapTie', 'Canvas', 0.1, 0.3, 0.06, s * 0.15, 0.6, 0.76);
    B(h, n + 'Temple', 'SkinDark', 0.08, 0.35, 0.4, s * 0.61, 0.25, -0.25);
    B(h, n + 'EyeSocket', 'SkinDark', 0.28, 0.18, 0.06, s * 0.26, 0.22, -0.66);
    S(h, n + 'Eye', 'Eye', 0.07, s * 0.26, 0.22, -0.68);
    C(h, n + 'Lens', 'Glass', 0.16, 0.06, s * 0.26, 0.22, -0.75, PI2, 0, 0);
    B(h, n + 'SpecArm', 'Chrome', 0.06, 0.06, 0.75, s * 0.61, 0.24, -0.38);
    B(h, n + 'MaskSide', 'Scrubs', 0.08, 0.6, 0.5, s * 0.54, -0.35, -0.47);
    B(h, n + 'MaskString', 'Canvas', 0.06, 0.06, 1.0, s * 0.62, -0.15, 0.2);
    B(h, n + 'Ear', 'Skin', 0.1, 0.3, 0.22, s * 0.64, 0.1, 0.1);
    B(h, n + 'MirrorBand', 'Polymer', 0.08, 0.14, 1.4, s * 0.64, 0.62, 0.05);
  }
  B(h, 'SpecBridge', 'Chrome', 0.2, 0.06, 0.06, 0, 0.24, -0.76);
  B(h, 'MirrorBandFront', 'Polymer', 1.3, 0.14, 0.08, 0, 0.62, -0.69);
  B(h, 'MirrorBandBack', 'Polymer', 1.3, 0.14, 0.08, 0, 0.62, 0.77);
  B(h, 'MirrorArm', 'Chrome', 0.09, 0.32, 0.09, 0.38, 0.76, -0.78, -0.4, 0, 0);
  S(h, 'MirrorSwivel', 'Chrome', 0.09, 0.38, 0.92, -0.84);
  {
    const e = new THREE.Euler(-0.93, 0, -0.25), nrm = new THREE.Vector3(0, 1, 0).applyEuler(e), c = [0.4, 1.05, -0.9];
    const at = (o) => [c[0] + nrm.x * o, c[1] + nrm.y * o, c[2] + nrm.z * o];
    C(h, 'HeadMirror', 'Bandage', 0.42, 0.08, ...c, -0.93, 0, -0.25);
    C(h, 'MirrorRim', 'Chrome', 0.48, 0.06, ...at(-0.05), -0.93, 0, -0.25);
    C(h, 'MirrorHole', 'Stitch', 0.08, 0.1, ...at(0.01), -0.93, 0, -0.25);
  }

  // UpperTorso — narrow risen shoulders, open white coat over shirt + rubber apron bib, rib-spread chest with the ampoule Core
  const u = P.UpperTorso;
  B(u, 'Shirt', 'Gown', 3.0, 3.2, 1.9, 0, -0.1, 0);
  B(u, 'CoatBack', 'Scrubs', 3.4, 3.3, 0.15, 0, -0.1, 0.95);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'CoatSide', 'Scrubs', 0.15, 3.3, 2.05, s * 1.58, -0.1, 0);
    B(u, n + 'Shoulder', 'Scrubs', 1.15, 0.5, 1.75, s * 1.3, 1.55, 0.02, 0, 0, s * 0.22);
    B(u, n + 'SideSeam', 'Stitch', 0.06, 2.8, 0.06, s * 1.66, -0.2, 0.3);
  }
  B(u, 'RightCoatFront', 'Scrubs', 0.9, 3.3, 0.12, 1.15, -0.1, -1.0);
  B(u, 'LeftCoatFront', 'Scrubs', 0.9, 1.75, 0.12, -1.15, -0.93, -1.0);
  B(u, 'LeftCoatStrip', 'Scrubs', 0.26, 1.6, 0.12, -1.47, 0.75, -1.0);
  B(u, 'RightLapel', 'Scrubs', 0.4, 1.2, 0.08, 0.85, 1.05, -1.09, 0, 0, -0.3);
  B(u, 'CutFlapTop', 'CanvasDirty', 0.4, 0.18, 0.08, -1.3, 1.45, -1.08, 0, 0, 0.4);
  B(u, 'CutFlapLow', 'CanvasDirty', 0.35, 0.18, 0.08, -0.95, -0.1, -1.08, 0, 0, -0.3);
  B(u, 'Hunch', 'Scrubs', 2.4, 1.3, 0.5, 0, 0.95, 1.05, -0.35, 0, 0);
  B(u, 'Collar', 'Scrubs', 1.6, 0.45, 0.25, 0, 1.85, 0.55, 0.3, 0, 0);
  B(u, 'Neck', 'Skin', 0.5, 1.0, 0.5, 0, 1.75, -0.35, -0.45, 0, 0);
  B(u, 'AdamsApple', 'SkinDark', 0.18, 0.2, 0.12, 0, 1.75, -0.62);
  B(u, 'ApronBib', 'Rubber', 1.2, 1.7, 0.08, 0.1, -0.75, -1.0);
  B(u, 'ApronStrap', 'Rubber', 0.1, 1.1, 0.07, 0.45, 0.62, -1.0, 0, 0, 0.2);
  [0.5, -0.3, -1.1].forEach((y, i) => C(u, 'CoatButton' + i, 'Bandage', 0.07, 0.06, 0.8, y, -1.08, PI2, 0, 0));
  B(u, 'Pocket', 'Scrubs', 0.75, 0.7, 0.08, 1.1, -0.55, -1.08);
  B(u, 'PenA', 'Polymer', 0.08, 0.4, 0.08, 0.92, -0.05, -1.1);
  B(u, 'PenB', 'Chrome', 0.07, 0.38, 0.07, 1.05, -0.06, -1.1);
  B(u, 'ReflexHammer', 'Chrome', 0.07, 0.5, 0.07, 1.28, -0.1, -1.1);
  B(u, 'ReflexHammerHead', 'Rubber', 0.3, 0.12, 0.12, 1.28, 0.2, -1.1);
  B(u, 'NameBadge', 'Bone', 0.5, 0.18, 0.06, 1.1, 0.4, -1.08);
  B(u, 'GrimeBack', 'CanvasDirty', 1.2, 0.9, 0.06, 0.6, -1.1, 1.04);
  B(u, 'GrimeSide', 'CanvasDirty', 0.06, 0.8, 0.9, -1.66, -1.0, -0.3);
  // opened chest + Core ampoule
  const cx = -0.75, cy = 0.75;
  B(u, 'ChestCavity', 'Stitch', 0.95, 1.45, 0.06, cx, cy, -0.98);
  S(u, 'CoreSac', 'Polymer', 0.42, cx, cy, -0.82);
  C(u, 'Core', 'Serum', 0.32, 1.0, cx, cy, -1.25);
  C(u, 'AmpouleTip', 'Glass', 0.12, 0.28, cx, cy + 0.64, -1.25);
  C(u, 'AmpouleCap', 'Chrome', 0.34, 0.08, cx, cy - 0.51, -1.25);
  for (const s of [-1, 1]) {
    const n = N(s), ex = cx + s * 0.52;
    B(u, n + 'CutLip', 'Skin', 0.14, 1.45, 0.14, ex, cy, -1.02);
    B(u, n + 'SpreaderBlade', 'Chrome', 0.1, 1.15, 0.3, cx + s * 0.58, cy, -1.15);
    B(u, n + 'SpreaderArm', 'Chrome', 0.08, 0.35, 0.08, cx + s * 0.58, 1.42, -1.3);
    rod(u, n + 'CoreTube', 'Rubber', 0.05, [cx + s * 0.13, cy - 0.53, -1.2], [cx + s * 0.3, cy - 0.8, -0.95]);
  }
  B(u, 'SpreaderRack', 'Chrome', 1.3, 0.1, 0.12, cx, 1.62, -1.3);
  C(u, 'SpreaderCrank', 'Chrome', 0.1, 0.18, cx - 0.73, 1.62, -1.3, 0, 0, PI2);
  // stethoscope round the neck
  B(u, 'StethBack', 'Rubber', 1.0, 0.12, 0.12, 0, 1.75, 0.05);
  for (const s of [-1, 1]) B(u, N(s) + 'StethSide', 'Rubber', 0.12, 0.12, 1.15, s * 0.42, 1.75, -0.52);
  B(u, 'StethDropR', 'Rubber', 0.12, 0.5, 0.12, 0.3, 1.5, -1.12);
  B(u, 'StethDropL', 'Rubber', 0.12, 0.4, 0.12, -0.05, 1.55, -1.12);
  C(u, 'StethChestPiece', 'Chrome', 0.14, 0.08, 0.3, 1.22, -1.17, PI2, 0, 0);
  B(u, 'StethEarTips', 'Chrome', 0.1, 0.12, 0.1, -0.05, 1.3, -1.13);
  // syringe bandolier: right shoulder -> left hip, 8 syringes in loops (gap under the Core)
  const s0 = [1.35, 1.7], s1 = [-1.75, -1.75], sd = [s1[0] - s0[0], s1[1] - s0[1]], sL = Math.hypot(...sd);
  B(u, 'Bandolier', 'Leather', 0.36, sL + 0.1, 0.1, (s0[0] + s1[0]) / 2, (s0[1] + s1[1]) / 2, -1.13, 0, 0, Math.atan2(sd[0], -sd[1]) - Math.PI);
  B(u, 'BandolierShoulder', 'Leather', 0.4, 0.1, 1.8, 1.25, 1.84, 0.02, 0, 0, 0.22);
  B(u, 'BandolierHipStrap', 'Leather', 0.1, 0.36, 1.1, -1.68, -1.5, -0.5);
  B(u, 'BandolierBuckle', 'Brass', 0.32, 0.42, 0.08, -1.55, -1.55, -1.2, 0, 0, 0.73);
  const ux = -sd[1] / sL * -1, uy = sd[0] / sL * -1; // up-left unit, perpendicular to the strap
  [0.16, 0.25, 0.34, 0.6, 0.68, 0.76, 0.84, 0.92].forEach((t, i) => {
    const px = s0[0] + sd[0] * t - 0.18 * ux, py = s0[1] + sd[1] * t - 0.18 * uy, n = 'Syringe' + (i + 1);
    bake(u, [px, py, -1.25], [0, 0, Math.atan2(-ux, uy)], (g) => {
      syringe(g, n, 0.65, false);
      B(g, n + 'Loop', 'Leather', 0.28, 0.16, 0.2, 0, 0.18, 0.06);
    });
  });

  // LowerTorso — coat skirt opens over the rubber apron, apron belt, leather instrument roll on the right hip
  const l = P.LowerTorso;
  B(l, 'Hips', 'ClothDark', 2.2, 1.0, 1.6);
  for (const s of [-1, 1]) {
    B(l, N(s) + 'CoatSkirtFront', 'Scrubs', 0.85, 1.0, 0.1, s * 0.82, 0, -0.92);
    B(l, N(s) + 'CoatSkirtSide', 'Scrubs', 0.1, 1.0, 1.9, s * 1.25, 0, 0);
  }
  B(l, 'CoatSkirtBack', 'Scrubs', 2.6, 1.0, 0.1, 0, 0, 0.92);
  B(l, 'Apron', 'Rubber', 1.0, 1.0, 0.08, 0, 0, -0.9);
  B(l, 'ApronBelt', 'Leather', 0.9, 0.2, 0.1, 0, 0.38, -0.96);
  B(l, 'ApronBuckle', 'Chrome', 0.22, 0.22, 0.06, 0, 0.38, -1.03);
  B(l, 'InstrumentRoll', 'Leather', 0.25, 0.6, 0.85, 1.42, -0.05, -0.25);
  B(l, 'RollFlap', 'Leather', 0.08, 0.25, 0.85, 1.57, 0.18, -0.25, 0, 0, 0.3);
  B(l, 'RollStrap', 'Leather', 0.27, 0.12, 0.3, 1.42, 0.3, -0.25);
  [[-0.55, 0.4], [-0.42, 0.34]].forEach(([z, hh], i) => {
    B(l, 'Scalpel' + i, 'Chrome', 0.07, hh, 0.07, 1.42, 0.25 + hh / 2, z);
    B(l, 'ScalpelBlade' + i, 'Steel', 0.06, 0.14, 0.1, 1.42, 0.32 + hh, z - 0.02);
  });
  B(l, 'ClampA', 'Chrome', 0.07, 0.38, 0.07, 1.42, 0.42, -0.12, 0.12, 0, 0);
  B(l, 'ClampB', 'Chrome', 0.07, 0.38, 0.07, 1.42, 0.42, -0.02, -0.12, 0, 0);
  C(l, 'ClampRing', 'Chrome', 0.09, 0.06, 1.42, 0.66, -0.07, 0, 0, PI2);

  // Arms — long coat sleeves, turned-back cuffs, bony wrists, dark rubber gloves
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'];
    B(ua, 'Sleeve', 'Scrubs', 1.0, 3.0, 1.0);
    B(ua, 'SleeveSeam', 'Stitch', 0.06, 2.6, 0.06, s * 0.51, 0, 0.2);
    B(ua, 'ElbowGrime', 'CanvasDirty', 0.6, 0.5, 0.06, 0, -1.1, 0.51);
    B(la, 'Sleeve', 'Scrubs', 0.95, 2.4, 0.95, 0, 0.3, 0);
    B(la, 'SleeveGrime', 'CanvasDirty', 0.5, 0.7, 0.06, s * 0.1, 0.3, -0.49);
    B(la, 'Cuff', 'Scrubs', 1.1, 0.45, 1.1, 0, -1.0, 0);
    B(la, 'CuffButton', 'Bandage', 0.1, 0.1, 0.06, s * 0.3, -1.0, -0.57);
    B(la, 'Wrist', 'Skin', 0.55, 0.32, 0.55, 0, -1.36, 0);
  }
  { // right: throwing hand, long thin fingers, three syringes fanned between the knuckles
    const hd = P.RightHand, s = 1;
    B(hd, 'GloveCuff', 'Rubber', 0.85, 0.2, 0.6, 0, 0.62, 0);
    B(hd, 'Palm', 'Rubber', 0.8, 0.6, 0.5, 0, 0.25, 0);
    [-0.3, -0.1, 0.1, 0.3].forEach((x, i) => B(hd, 'Finger' + i, 'Rubber', 0.16, 0.75, 0.17, x, -0.38, -0.08, 0.3, 0, 0));
    B(hd, 'Thumb', 'Rubber', 0.17, 0.5, 0.18, -s * 0.45, 0.1, -0.15, 0, 0, -s * 0.35);
    [[-0.2, -0.22], [0, 0], [0.2, 0.22]].forEach(([x, rz], i) => {
      const rx = 0.95, d = new THREE.Vector3(0, -1, 0).applyEuler(new THREE.Euler(rx, 0, rz)), k = [x, -0.02, -0.2];
      bake(hd, [k[0] + d.x * 0.25, k[1] + d.y * 0.25, k[2] + d.z * 0.25], [rx, 0, rz], (g) => syringe(g, 'HandSyringe' + (i + 1), 1, true));
      if (i === 1) X(hd, 'SyringeThrow', k[0] + d.x * 1.0, k[1] + d.y * 1.0, k[2] + d.z * 1.0);
    });
  }
  { // left: fist closed round the IV stand grip (pole runs through the fist, in front of the wrist)
    const hd = P.LeftHand;
    B(hd, 'GloveCuff', 'Rubber', 0.85, 0.2, 0.6, 0, 0.62, 0);
    B(hd, 'Palm', 'Rubber', 0.75, 0.75, 0.45, 0, 0.15, -0.15);
    [0.27, 0.1, -0.07, -0.24].forEach((y, i) => B(hd, 'Finger' + i, 'Rubber', 0.5, 0.15, 0.55, (i % 2) * 0.03, y, -0.62 - (i % 2) * 0.03));
    B(hd, 'Thumb', 'Rubber', 0.16, 0.16, 0.5, 0.12, 0.42, -0.58, 0, 0.3, 0);
  }

  // Legs — coat skirt panels to mid-shin (split per leg), rubber apron to the knee, thin dark trousers, rubber overshoes
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Trousers', 'ClothDark', 1.0, 2.7, 1.0);
    B(ul, 'CoatFront', 'Scrubs', 0.9, 2.7, 0.08, s * 0.1, 0, -0.62);
    B(ul, 'CoatBack', 'Scrubs', 1.3, 2.7, 0.08, -s * 0.1, 0, 0.62);
    B(ul, 'CoatOuter', 'Scrubs', 0.08, 2.7, 1.24, s * 0.62, 0, 0);
    B(ul, 'Apron', 'Rubber', 0.45, 2.6, 0.08, -s * 0.52, 0.05, -0.57);
    C(ul, 'CoatButton', 'Bandage', 0.07, 0.06, -s * 0.3, 0.8, -0.67, PI2, 0, 0);
    B(ll, 'Trousers', 'ClothDark', 0.9, 2.8, 0.9);
    B(ll, 'CoatFront', 'Scrubs', 0.9, 1.65, 0.08, s * 0.1, 0.575, -0.6);
    B(ll, 'CoatBack', 'Scrubs', 1.3, 1.65, 0.08, -s * 0.1, 0.575, 0.6);
    B(ll, 'CoatOuter', 'Scrubs', 0.08, 1.65, 1.22, s * 0.62, 0.575, 0);
    B(ll, 'HemFrayFront', 'Scrubs', 0.3, 0.18, 0.08, s * 0.35, -0.3, -0.61, 0, 0, 0.2);
    B(ll, 'HemFrayBack', 'CanvasDirty', 0.35, 0.2, 0.08, -s * 0.3, -0.32, 0.61, 0, 0, -0.15);
    B(ll, 'HemFrayOuter', 'CanvasDirty', 0.08, 0.2, 0.35, s * 0.63, -0.33, 0.2);
    B(f, 'Overshoe', 'Rubber', 1.0, 0.55, 1.8, 0, -0.02, 0);
    B(f, 'OvershoeCuff', 'Rubber', 1.0, 0.2, 0.95, 0, 0.32, 0.42);
    B(f, 'Sole', 'Polymer', 1.06, 0.12, 1.86, 0, -0.24, 0);
  }
  B(P.LeftUpperLeg, 'CoatGrime', 'CanvasDirty', 0.6, 0.8, 0.06, 0, -0.6, 0.67);

  // IV STAND — root space. Grip in the A-pose left hand (pole in front of the wrist), pole 0.5 -> 14
  const iv = T.G(root, 'IVStand');
  const hx = -(D.ut[0] / 2 + D.ua[0] / 2) - Math.sin(D.armA) * (D.ua[1] + D.la[1] + D.hand[1] / 2);
  const hy = (D.foot[1] + D.ll[1] + D.ul[1] + D.lt[1] + D.ut[1] - 0.05) - Math.cos(D.armA) * (D.ua[1] + D.la[1] + D.hand[1] / 2);
  const px = hx + Math.sin(D.armA) * 0 , pz = -0.62; // hand-local (0,0,-0.62)
  C(iv, 'Pole', 'Chrome', 0.07, 13.5, px, 7.25, pz);
  C(iv, 'Grip', 'Rubber', 0.11, 0.9, px, hy, pz);
  X(iv, 'IVGrip', px, hy, pz);
  C(iv, 'HeightCollar', 'Chrome', 0.12, 0.16, px, 7.6, pz);
  B(iv, 'HeightKnob', 'Polymer', 0.3, 0.1, 0.1, px - 0.2, 7.6, pz);
  C(iv, 'BaseHub', 'Chrome', 0.15, 0.3, px, 0.5, pz);
  for (let i = 0; i < 4; i++) {
    const a = Math.PI / 4 + i * PI2, cx = Math.sin(a), cz = Math.cos(a);
    B(iv, 'BaseLeg' + i, 'Chrome', 0.1, 0.08, 0.85, px + cx * 0.45, 0.4, pz + cz * 0.45, 0, a, 0);
    S(iv, 'Castor' + i, 'Rubber', 0.15, px + cx * 0.88, 0.15, pz + cz * 0.88);
  }
  S(iv, 'Finial', 'Chrome', 0.1, px, 14.0, pz);
  const bx = -1.9;
  C(iv, 'Crossbar', 'Chrome', 0.06, 1.95, (px - 0.5 + bx) / 2, 13.75, pz, 0, 0, PI2);
  B(iv, 'HookBag', 'Chrome', 0.06, 0.22, 0.06, bx, 13.62, pz);
  B(iv, 'HookSpare', 'Chrome', 0.06, 0.22, 0.06, px - 0.42, 13.62, pz);
  B(iv, 'SerumBag', 'Serum', 0.9, 1.3, 0.3, bx, 12.85, pz);
  X(iv, 'IVBag', bx, 12.85, pz);
  B(iv, 'BagTab', 'Canvas', 0.3, 0.14, 0.34, bx, 13.5, pz);
  C(iv, 'BagPort', 'Chrome', 0.06, 0.22, bx, 12.1, pz);
  C(iv, 'DripChamber', 'Glass', 0.1, 0.36, bx, 11.82, pz);
  B(iv, 'TubeClamp', 'Polymer', 0.14, 0.18, 0.14, bx - 0.2, 11.38, pz - 0.1);
  B(iv, 'SpareBag', 'Glass', 0.6, 0.8, 0.18, px - 0.42, 13.1, pz);
  const tube = [[bx, 11.62, pz], [-2.6, 11.1, -0.9], [-3.3, 10.6, -0.85], [-3.35, 10.0, -0.45], [-3.0, 9.4, -0.95], [-3.4, 8.8, -0.55], [-3.35, 8.3, -0.85]];
  for (let i = 0; i < tube.length - 1; i++) rod(iv, 'IVTube' + i, 'Bandage', 0.04, tube[i], tube[i + 1]);
  return root;
}

export const KIT = { HeadDoctorBoss };
