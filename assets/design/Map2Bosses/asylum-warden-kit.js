// Outbreak — Map 2 (Blackwell Asylum) boss 4: THE WARDEN (round 20, final boss). ~13.6 studs with the cap.
// The man who ran Blackwell: floor-length greatcoat (removable layer: every coat mesh is named Coat*), peaked cap,
// iron key ring at the left hip, giant iron skeleton key club in the right hand, chains across the chest.
// Under the coat: scarred grey-blue body, spinal brace, iron neck collar, ribcage opened round the gold KEY CORE.
// Box/Cylinder/Sphere only; 15 R15 groups (local) + root-space `KeyRing` and `KeyClub` groups (held by joints in game).
import { tools, rig, lit, N } from './asylum-base.js';

function WardenBoss(THREE) {
  const T = lit(tools(THREE, { Skin: 0x7a7f86, SkinDark: 0x4f535a, Scar: 0x8e8a8c, Eye: 0xffe2a0 }), { KeyCore: [0xffae2a, 2.8] }),
    { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0xffb028); T.M('Eye').emissiveIntensity = 2.2;
  const UP = new THREE.Vector3(0, 1, 0), PI2 = Math.PI / 2;
  const rod = (g, n, m, r, a, b) => {
    const d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    const o = C(g, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
  // flat strap / chain in the X-Y plane at depth z
  const flat = (g, n, m, w, t, a, b, z) => {
    const dx = b[0] - a[0], dy = b[1] - a[1];
    return B(g, n, m, w, Math.hypot(dx, dy) + 0.06, t, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z, 0, 0, Math.atan2(-dx, dy));
  };
  const chain = (g, n, m, a, b, z, k) => {
    const dx = (b[0] - a[0]) / k, dy = (b[1] - a[1]) / k, L = Math.hypot(dx, dy) + 0.08, rz = Math.atan2(-dx, dy);
    for (let i = 0; i < k; i++)
      B(g, n + i, m, i % 2 ? 0.07 : 0.2, L, i % 2 ? 0.2 : 0.07, a[0] + dx * (i + 0.5), a[1] + dy * (i + 0.5), z, 0, 0, rz);
  };
  const D = {
    head: [1.8, 1.9, 1.9], ut: [5.4, 3.9, 3.0], lt: [3.4, 1.2, 2.4], ua: [1.6, 3.1, 1.6], la: [1.5, 3.2, 1.5],
    hand: [1.6, 1.4, 1.2], ul: [1.5, 2.7, 1.5], ll: [1.3, 2.9, 1.3], foot: [1.4, 0.7, 2.2], legX: 1.0, armA: 0.1, neck: -0.3, headZ: -0.4,
  };
  const { root, P } = rig(T, 'WardenBoss', D);
  // build in a temp frame (child of `frame`), then re-parent the meshes flat into `dest` keeping world transforms
  const bake = (frame, dest, pos, rot, build) => {
    const t = T.G(frame, '_tmp', ...pos, ...rot); build(t);
    root.updateMatrixWorld(true);
    for (const c of [...t.children]) dest.attach(c);
    frame.remove(t);
  };

  // Head — peaked cap shadowing the face, gold eyes, square jaw, stitched mouth, old scars
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.45, 1.4, 1.55, 0, -0.05, 0.05);
  B(h, 'Jaw', 'Skin', 1.55, 0.55, 1.3, 0, -0.62, -0.15);
  B(h, 'Chin', 'SkinDark', 0.9, 0.3, 0.25, 0, -0.78, -0.78);
  B(h, 'Brow', 'SkinDark', 1.4, 0.22, 0.3, 0, 0.25, -0.7);
  B(h, 'Nose', 'Skin', 0.24, 0.42, 0.26, 0, -0.1, -0.84);
  B(h, 'MouthSlit', 'Stitch', 0.62, 0.07, 0.06, 0, -0.5, -0.81);
  [-0.22, -0.07, 0.08, 0.23].forEach((x, i) => B(h, 'MouthStitch' + i, 'Stitch', 0.06, 0.22, 0.06, x, -0.5, -0.83));
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'EyeSocket', 'Stitch', 0.34, 0.2, 0.06, s * 0.33, 0.07, -0.79);
    S(h, n + 'Eye', 'Eye', 0.085, s * 0.33, 0.07, -0.8);
    B(h, n + 'CheekHollow', 'SkinDark', 0.1, 0.42, 0.65, s * 0.74, -0.25, -0.3);
    B(h, n + 'Ear', 'Skin', 0.12, 0.36, 0.26, s * 0.77, -0.05, 0.1);
    B(h, n + 'ChinStrap', 'Polymer', 0.08, 1.15, 0.1, s * 0.77, 0.05, -0.38, 0.22, 0, 0);
    C(h, n + 'StrapButton', 'Brass', 0.07, 0.06, s * 0.82, 0.6, -0.55, 0, 0, PI2);
  }
  B(h, 'ScarEye', 'Scar', 0.09, 0.75, 0.06, -0.42, 0.05, -0.83, 0, 0, 0.35);
  B(h, 'ScarJaw', 'Scar', 0.45, 0.09, 0.06, 0.45, -0.45, -0.81, 0, 0, -0.3);
  B(h, 'ChinStrapUnder', 'Polymer', 1.5, 0.1, 0.12, 0, -0.93, -0.55);
  // peaked cap
  B(h, 'CapBand', 'Coat', 1.62, 0.36, 1.72, 0, 0.68, 0.05);
  B(h, 'CapPiping', 'Brass', 1.66, 0.07, 1.76, 0, 0.55, 0.05);
  B(h, 'CapCrown', 'Coat', 2.0, 0.32, 2.1, 0, 1.02, 0.0, -0.06, 0, 0);
  B(h, 'CapFront', 'Coat', 1.75, 0.45, 0.25, 0, 1.25, -0.82, -0.25, 0, 0);
  B(h, 'CapPeak', 'Polymer', 1.6, 0.1, 0.8, 0, 0.52, -1.12, 0.28, 0, 0);
  C(h, 'CapBadgePlate', 'Brass', 0.2, 0.06, 0, 0.98, -1.0, PI2 - 0.25, 0, 0);
  B(h, 'CapBadgeKey', 'Brass', 0.08, 0.36, 0.06, 0, 0.8, -1.0, -0.25, 0, 0);
  B(h, 'CapBadgeBit', 'Brass', 0.14, 0.08, 0.06, 0.06, 0.66, -0.96, -0.25, 0, 0);
  S(h, 'CapBadgeGlint', 'KeyCore', 0.06, 0, 0.98, -1.04);

  // UpperTorso — BODY: corded scarred chest, opened ribcage round the lock-housing Core, iron collar, spinal brace
  const u = P.UpperTorso;
  B(u, 'Chest', 'Skin', 4.2, 2.4, 2.4, 0, 0.4, 0);
  B(u, 'Abdomen', 'Skin', 3.4, 1.55, 2.1, 0, -1.15, 0);
  B(u, 'Neck', 'Skin', 1.0, 0.9, 1.0, 0, 1.95, -0.3);
  B(u, 'IronCollar', 'SteelDark', 1.3, 0.36, 1.3, 0, 1.85, -0.3);
  B(u, 'CollarLock', 'Steel', 0.32, 0.32, 0.1, 0, 1.85, -1.0);
  B(u, 'CollarChain0', 'Rust', 0.07, 0.3, 0.18, 0, 1.56, -1.0);
  B(u, 'CollarChain1', 'Rust', 0.18, 0.28, 0.07, 0.05, 1.32, -1.02, 0, 0, 0.35);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Shoulder', 'Skin', 1.2, 1.0, 2.2, s * 2.0, 1.35, 0, 0, 0, -s * 0.15);
    B(u, n + 'Pec', 'SkinDark', 1.4, 0.9, 0.18, s * 1.3, 1.05, -1.2);
    B(u, n + 'Oblique', 'SkinDark', 0.14, 1.2, 1.6, s * 1.72, -1.1, -0.1);
    [[0.78, 0.22], [0.32, 0.32], [-0.14, 0.42]].forEach(([y, rz], i) =>
      B(u, n + 'Rib' + i, 'Bone', 0.8, 0.14, 0.16, s * 1.3, y, -1.25, 0, 0, s * rz));
  }
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'AbRidge', 'SkinDark', 0.6, 0.12, 0.08, s * 0.5, -0.75, -1.07);
    B(u, n + 'NeckTendon', 'SkinDark', 0.16, 0.8, 0.12, s * 0.32, 1.9, -0.82, 0.15, 0, -s * 0.2);
    B(u, n + 'ShoulderSpur', 'Bone', 0.3, 0.5, 0.3, s * 2.35, 1.95, 0.3, 0, 0, -s * 0.5);
    B(u, n + 'ChestCord', 'SkinDark', 0.1, 1.1, 0.08, s * 0.85, 1.15, -1.22, 0, 0, s * 0.5);
  }
  // lock-housing Core
  const cy = 0.2;
  C(u, 'CoreRim', 'SteelDark', 0.95, 0.12, 0, cy, -1.26, PI2, 0, 0);
  C(u, 'CorePlate', 'Brass', 0.8, 0.1, 0, cy, -1.35, PI2, 0, 0);
  S(u, 'CoreSac', 'Polymer', 0.62, 0, cy, -1.3);
  S(u, 'Core', 'KeyCore', 0.55, 0, cy, -1.62);
  for (const [x, y] of [[-1, 1], [1, 1], [-1, -1], [1, -1]]) B(u, 'CoreClaw' + (x < 0 ? 'L' : 'R') + (y > 0 ? 'Top' : 'Low'), 'SteelDark', 0.2, 0.2, 0.14, x * 0.45, cy + y * 0.45, -1.52, 0, 0, 0.785);
  for (const s of [-1, 1]) B(u, N(s) + 'KeyholeBar', 'Brass', 0.1, 0.5, 0.1, s * 0.19, -0.55, -1.45, 0, 0, -s * 0.2);
  B(u, 'KeyholeGlint', 'KeyCore', 0.16, 0.36, 0.06, 0, -0.55, -1.42);
  // scars, staples, grafts
  B(u, 'ChestScar', 'Scar', 0.14, 1.6, 0.06, -1.4, 0.35, -1.23, 0, 0, 0.6);
  [-0.45, 0, 0.45].forEach((t, i) => B(u, 'ChestStitch' + i, 'Stitch', 0.34, 0.07, 0.07, -1.4 - 0.565 * t, 0.35 + 0.825 * t, -1.27, 0, 0, 0.6));
  B(u, 'BellyScar', 'Scar', 1.7, 0.12, 0.06, 0.3, -1.2, -1.07);
  [-0.5, -0.15, 0.2, 0.55, 0.9].forEach((x, i) => B(u, 'BellyStaple' + i, 'Chrome', 0.06, 0.24, 0.06, x, -1.2, -1.11));
  B(u, 'GraftFront', 'Scar', 0.8, 0.7, 0.06, 1.15, -1.0, -1.06);
  B(u, 'GraftBack', 'Scar', 0.9, 0.8, 0.06, -1.25, -0.9, 1.06);
  B(u, 'BackScar', 'Scar', 0.14, 1.9, 0.06, 1.15, 0.2, 1.23, 0, 0, -0.5);
  [-0.55, 0, 0.55].forEach((t, i) => B(u, 'BackStitch' + i, 'Stitch', 0.34, 0.07, 0.07, 1.15 - 0.479 * t * 1.9 / 2, 0.2 + 0.878 * t * 1.9 / 2, 1.27, 0, 0, -0.5));
  // spinal brace
  [1.05, 0.0, -1.05].forEach((y, i) => {
    B(u, 'BracePlate' + i, 'SteelDark', 0.55, 0.7, 0.18, 0, y, 1.32);
    S(u, 'BraceBolt' + i, 'Chrome', 0.08, 0, y, 1.4);
  });
  [1.6, 0.52, -0.52, -1.6].forEach((y, i) => B(u, 'SpineKnob' + i, 'Bone', 0.32, 0.24, 0.26, 0, y, 1.27));
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'BraceRail', 'SteelDark', 0.08, 3.5, 0.08, s * 0.24, -0.1, 1.38);
    rod(u, n + 'BraceArm', 'SteelDark', 0.07, [s * 0.2, 1.25, 1.35], [s * 1.9, 1.45, 0.9]);
    S(u, n + 'BraceShoulderBolt', 'Chrome', 0.11, s * 1.9, 1.45, 0.9);
  }

  // UpperTorso — COAT: open deep V front, high collar, lapels, epaulettes, two rows of brass buttons, chains, watch
  B(u, 'CoatBack', 'Coat', 4.78, 3.9, 0.14, 0, 0, 1.55);
  B(u, 'CoatFrontLow', 'Coat', 4.6, 1.0, 0.14, 0, -1.45, -1.4);
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    B(u, 'CoatSide' + n, 'Coat', 0.14, 3.0, 2.9, s * 2.32, -0.45, 0.08);
    B(u, 'CoatShoulder' + n, 'Coat', 1.5, 1.25, 2.7, s * 2.05, 1.35, 0.08, 0, 0, -s * 0.15);
    B(u, 'CoatYoke' + n, 'Coat', 0.9, 0.2, 2.7, s * 1.1, 1.72, 0.08);
    B(u, 'CoatFront' + n, 'Coat', 1.3, 2.95, 0.14, s * 1.7, 0.48, -1.4);
    B(u, 'CoatLapel' + n, 'Coat', 0.7, 2.8, 0.1, s * 1.15, 0.45, -1.49, 0, 0, -s * 0.3);
    B(u, 'CoatLining' + n, 'CoatLining', 0.08, 2.6, 0.3, s * 1.02, 0.55, -1.25);
    B(u, 'CoatCollar' + n, 'Coat', 0.2, 1.0, 1.25, s * 1.15, 2.25, 0.15, 0, -s * 0.15, 0);
    B(u, 'CoatEpaulette' + n, 'Coat', 1.1, 0.16, 1.0, s * 2.3, 2.05, 0, 0, 0, -s * 0.15);
    B(u, 'CoatEpauletteEdge' + n, 'Brass', 0.14, 0.14, 1.0, s * 2.85, 1.97, 0, 0, 0, -s * 0.15);
    C(u, 'CoatEpauletteButton' + n, 'Brass', 0.09, 0.06, s * 1.85, 2.15, 0);
    [0.6, -0.1, -1.2, -1.7].forEach((y, i) => C(u, 'CoatButton' + n + i, 'Brass', 0.11, 0.08, s * 1.95, y, -1.49, PI2, 0, 0));
    C(u, 'CoatBackButton' + n, 'Brass', 0.1, 0.06, s * 0.8, -1.5, 1.7, PI2, 0, 0);
  }
  B(u, 'CoatCollarBack', 'Coat', 2.3, 1.05, 0.2, 0, 2.3, 0.78, 0.12, 0, 0);
  B(u, 'CoatCollarLining', 'CoatLining', 2.0, 0.9, 0.08, 0, 2.28, 0.65, 0.12, 0, 0);
  B(u, 'CoatPocket', 'Coat', 0.65, 0.5, 0.06, -1.95, 1.2, -1.49);
  C(u, 'CoatWatch', 'Brass', 0.2, 0.1, -1.95, 1.48, -1.5, PI2, 0, 0);
  C(u, 'CoatWatchFace', 'Bone', 0.15, 0.06, -1.95, 1.48, -1.57, PI2, 0, 0);
  B(u, 'CoatBackTab', 'Coat', 2.0, 0.3, 0.08, 0, -1.5, 1.64);
  flat(u, 'CoatStrapFront', 'Leather', 0.32, 0.08, [1.75, 1.95], [1.15, -1.95], -1.53);
  flat(u, 'CoatStrapBack', 'Leather', 0.32, 0.08, [1.75, 1.95], [-1.75, -1.95], 1.65);
  chain(u, 'CoatChainA', 'SteelDark', [2.15, 1.5], [-1.0, -1.95], -1.56, 7);
  chain(u, 'CoatChainB', 'Steel', [-1.95, 1.3], [1.0, -1.95], -1.6, 7);
  // worn wool: lighter rubbed edges + patches so the coat reads in the dark (lead 2026-12-13)
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, 'CoatLapelWear' + n, 'CoatWear', 0.08, 2.8, 0.12, s * 1.465, 0.35, -1.5, 0, 0, -s * 0.3);
    B(u, 'CoatShoulderWear' + n, 'CoatWear', 1.2, 0.06, 2.5, s * 2.146, 1.983, 0.08, 0, 0, -s * 0.15);
    B(u, 'CoatFrontWear' + n, 'CoatWear', 0.5, 0.7, 0.06, s * 1.85, -0.5, -1.49);
  }
  B(u, 'CoatBackWear', 'CoatWear', 1.6, 1.2, 0.06, 0.6, 0.5, 1.64);
  B(u, 'CoatCollarEdge', 'CoatWear', 2.34, 0.1, 0.24, 0, 2.796, 0.84, 0.12, 0, 0);

  // LowerTorso — body: trouser hips + waistband. Coat: waist shell, Sam Browne belt with brass buckle
  const l = P.LowerTorso;
  B(l, 'Hips', 'ClothDark', 3.2, 1.2, 2.2);
  B(l, 'Waistband', 'Leather', 3.3, 0.25, 2.3, 0, 0.42, 0);
  B(l, 'WaistbandBuckle', 'Steel', 0.3, 0.28, 0.08, 0, 0.42, -1.18);
  B(l, 'TrouserTear', 'SkinDark', 0.6, 0.4, 0.06, 0.8, -0.3, -1.11);
  B(l, 'CoatWaistFront', 'Coat', 3.8, 1.2, 0.14, 0, 0, -1.3);
  B(l, 'CoatWaistBack', 'Coat', 3.8, 1.2, 0.14, 0, 0, 1.3);
  for (const s of [-1, 1]) B(l, 'CoatWaist' + (s < 0 ? 'L' : 'R'), 'Coat', 0.14, 1.2, 2.6, s * 1.85, 0, 0);
  B(l, 'CoatBelt', 'Leather', 4.0, 0.42, 2.95, 0, 0.25, 0);
  B(l, 'CoatBeltBuckle', 'Brass', 0.62, 0.52, 0.1, 0, 0.25, -1.52);
  B(l, 'CoatBeltTongue', 'Leather', 0.3, 0.2, 0.06, 0, 0.25, -1.58);
  for (const s of [-1, 1]) B(l, 'CoatBeltRing' + (s < 0 ? 'L' : 'R'), 'Brass', 0.22, 0.22, 0.08, s * 1.0, 0.5, -1.52, 0, 0, 0.785);

  // Arms — body: corded scarred arms, bony elbow growths, big hands with thick dark nails. Coat: sleeves + buttoned cuffs
  for (const s of [-1, 1]) {
    const n = N(s), cn = s < 0 ? 'L' : 'R', ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'];
    B(ua, 'Arm', 'Skin', 1.35, 3.0, 1.35);
    B(ua, 'Deltoid', 'SkinDark', 1.5, 1.0, 1.48, 0, 1.0, 0);
    B(ua, 'Cord', 'SkinDark', 0.12, 1.8, 0.08, s * 0.69, -0.3, -0.2);
    B(ua, 'ArmScar', 'Scar', 0.12, 1.5, 0.06, 0.1, -0.3, -0.69, 0, 0, 0.15);
    [-0.6, 0.0].forEach((y, i) => B(ua, 'ArmStaple' + i, 'Chrome', 0.3, 0.06, 0.06, 0.1 - y * 0.15, y, -0.72, 0, 0, 0.15));
    B(ua, 'CoatSleeve' + cn, 'Coat', 1.6, 3.1, 1.6);
    B(la, 'Forearm', 'Skin', 1.3, 3.1, 1.3, 0, 0, 0);
    B(la, 'ForearmMass', 'SkinDark', 1.42, 1.3, 1.42, 0, 0.75, 0);
    B(la, 'ElbowGrowth', 'Bone', 0.5, 0.55, 0.3, 0, 1.3, 0.62, -0.3, 0, 0);
    B(la, 'ElbowSpike', 'Bone', 0.25, 0.45, 0.25, 0, 1.5, 0.95, -0.75, 0, 0);
    B(la, 'Wrist', 'Skin', 1.15, 0.4, 1.15, 0, -1.4, 0);
    B(la, 'ForearmScar', 'Scar', 0.12, 1.2, 0.06, -s * 0.2, -0.5, -0.66, 0, 0, -0.2);
    [-0.75, -0.25].forEach((y, i) => B(la, 'ForearmStitch' + i, 'Stitch', 0.3, 0.06, 0.06, -s * 0.2 + (y + 0.5) * 0.2, y, -0.69, 0, 0, -0.2));
    B(la, 'CoatSleeve' + cn, 'Coat', 1.55, 2.5, 1.55, 0, 0.3, 0);
    B(la, 'CoatCuff' + cn, 'Coat', 1.72, 0.6, 1.72, 0, -1.15, 0);
    B(la, 'CoatCuffWear' + cn, 'CoatWear', 1.76, 0.1, 1.76, 0, -0.86, 0);
    B(la, 'CoatElbowWear' + cn, 'CoatWear', 0.7, 0.6, 0.06, 0, 1.1, 0.8);
    for (const y of [-1.02, -1.28]) C(la, 'CoatCuffButton' + cn + (y > -1.1 ? 'A' : 'B'), 'Brass', 0.08, 0.06, s * 0.87, y, -0.35, 0, 0, PI2);
  }
  { // left hand: big open claw
    const hd = P.LeftHand, s = -1;
    B(hd, 'Palm', 'Skin', 1.35, 0.8, 1.0, 0, 0.3, 0);
    B(hd, 'Knuckles', 'SkinDark', 1.38, 0.22, 1.04, 0, -0.05, 0);
    [-0.48, -0.16, 0.16, 0.48].forEach((x, i) => {
      B(hd, 'Finger' + i, 'Skin', 0.3, 0.75, 0.36, x, -0.48, -0.08, 0.28, 0, 0);
      B(hd, 'Nail' + i, 'Polymer', 0.24, 0.26, 0.12, x, -0.8, -0.28, 0.5, 0, 0);
    });
    B(hd, 'Thumb', 'Skin', 0.34, 0.7, 0.38, -s * 0.7, 0.05, -0.32, 0, 0, -s * 0.35);
    B(hd, 'ThumbNail', 'Polymer', 0.24, 0.22, 0.12, -s * 0.83, -0.28, -0.5, 0.3, 0, -s * 0.35);
  }

  // KEY CLUB — root space, gripped in the right fist, bow behind the hand, bit + teeth at the far end
  const kc = T.G(root, 'KeyClub'), rh = P.RightHand, grip = [0, -0.2, -0.25], kr0 = [0.35, 0, -0.6];
  B(rh, 'Palm', 'Skin', 1.2, 0.6, 0.95, 0, 0.45, 0.05);
  bake(rh, rh, grip, kr0, (k) => { // fist wrapped round the shaft (frame: shaft along -Y)
    B(k, 'Fist', 'Skin', 1.0, 1.05, 1.0, 0, 0, 0);
    [-0.36, -0.12, 0.12, 0.36].forEach((t, i) => {
      B(k, 'Finger' + i, 'SkinDark', 0.9, 0.22, 0.2, 0.05, t, -0.55);
      B(k, 'Nail' + i, 'Polymer', 0.2, 0.2, 0.16, 0.55, t, -0.4);
    });
    B(k, 'Thumb', 'Skin', 0.32, 0.75, 0.34, -0.6, 0.1, -0.2);
    B(k, 'ThumbNail', 'Polymer', 0.24, 0.2, 0.14, -0.6, -0.3, -0.38);
  });
  bake(rh, kc, grip, kr0, (k) => {
    const by = 2.0;
    for (let i = 0; i < 10; i++) {
      const f = i * Math.PI / 5;
      B(k, 'KeyBowRing' + i, i % 2 ? 'Steel' : 'SteelDark', 0.18, 0.18, 0.34, 0, by + 0.45 * Math.cos(f), 0.45 * Math.sin(f), f, 0, 0);
    }
    for (let i = 0; i < 4; i++) {
      const f = Math.PI / 4 + i * PI2;
      S(k, 'KeyBowLobe' + i, 'Brass', 0.11, 0, by + 0.53 * Math.cos(f), 0.53 * Math.sin(f));
    }
    B(k, 'KeyBowCrossV', 'SteelDark', 0.12, 0.82, 0.12, 0, by, 0);
    B(k, 'KeyBowCrossH', 'SteelDark', 0.12, 0.12, 0.82, 0, by, 0);
    S(k, 'KeyBowBoss', 'Brass', 0.14, 0, by, 0);
    C(k, 'KeyNeckCollar', 'Brass', 0.26, 0.22, 0, 1.45, 0);
    C(k, 'KeyShaft', 'Steel', 0.2, 4.1, 0, -0.5, 0);
        X(k, 'KeyGrip', 0, 0, 0);
    C(k, 'KeyBand0', 'SteelDark', 0.26, 0.14, 0, -0.85, 0);
    C(k, 'KeyBand1', 'SteelDark', 0.26, 0.14, 0, -1.45, 0);
    C(k, 'KeyBitCollar', 'Brass', 0.3, 0.2, 0, -1.85, 0);
    B(k, 'KeyRust0', 'Rust', 0.42, 0.45, 0.42, 0.02, -1.15, 0);
    B(k, 'KeyRust1', 'Rust', 0.42, 0.3, 0.42, 0, -2.45, 0, 0, 0.4, 0);
    B(k, 'KeyBit', 'SteelDark', 0.24, 0.6, 0.7, 0, -2.2, -0.5);
    B(k, 'KeyBitNotch', 'Stitch', 0.26, 0.14, 0.26, 0, -2.2, -0.72);
    B(k, 'KeyTooth0', 'Steel', 0.24, 0.18, 0.34, 0, -2.0, -0.98);
    B(k, 'KeyTooth1', 'Rust', 0.24, 0.18, 0.26, 0, -2.4, -0.94);
    S(k, 'KeyTipKnob', 'SteelDark', 0.24, 0, -2.55, 0);
    X(k, 'KeyTip', 0, -2.8, 0);
  });

  // Legs — body: ragged uniform trousers into tall black riding boots with spurs. Coat: skirt panels per leg, flaring
  for (const s of [-1, 1]) {
    const n = N(s), cn = s < 0 ? 'L' : 'R', ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'ClothDark', 1.4, 2.7, 1.4);
    B(ul, 'ThighTear', 'SkinDark', 0.5, 0.45, 0.06, s * 0.2, -0.4, -0.71);
    B(ul, 'TearFlap', 'ClothDark', 0.5, 0.2, 0.07, s * 0.25, -0.68, -0.73, 0, 0, s * 0.3);
    B(ll, 'Knee', 'ClothDark', 1.2, 0.75, 1.2, 0, 1.08, 0);
    B(ll, 'BootShaft', 'Polymer', 1.32, 2.2, 1.32, 0, -0.35, 0);
    B(ll, 'BootTop', 'Polymer', 1.42, 0.22, 1.42, 0, 0.72, 0);
    B(ll, 'BootStrap', 'Leather', 1.36, 0.12, 1.36, 0, -1.0, 0);
    B(ll, 'BootBuckle', 'Brass', 0.2, 0.2, 0.08, s * 0.35, -1.0, -0.7);
    B(f, 'Boot', 'Polymer', 1.3, 0.55, 2.1, 0, 0.02, 0);
    B(f, 'Toe', 'Polymer', 1.2, 0.45, 0.35, 0, -0.02, -1.1);
    B(f, 'Sole', 'Rubber', 1.36, 0.15, 2.2, 0, -0.27, 0);
    B(f, 'Spur', 'Steel', 0.08, 0.08, 0.45, 0, 0.0, 1.25);
    C(f, 'SpurRowel', 'Chrome', 0.12, 0.06, 0, 0.0, 1.5, 0, 0, PI2);
    B(ul, 'CoatSkirtFront' + cn, 'Coat', 1.9, 2.7, 0.12, s * 0.05, 0, -1.2);
    B(ul, 'CoatSkirtBack' + cn, 'Coat', 1.95, 2.7, 0.12, -s * 0.025, 0, 1.2);
    B(ul, 'CoatSkirtSide' + cn, 'Coat', 0.12, 2.7, 2.4, s * 0.95, 0, 0);
    B(ul, 'CoatSkirtLining' + cn, 'CoatLining', 0.22, 2.7, 0.08, -s * 0.78, 0, -1.13);
    B(ll, 'CoatTailFront' + cn, 'Coat', 1.95, 2.8, 0.12, s * 0.05, 0.05, -1.2, 0.12, 0, 0);
    B(ll, 'CoatTailBack' + cn, 'Coat', 2.0, 2.8, 0.12, -s * 0.025, 0.05, 1.2, -0.12, 0, 0);
    B(ll, 'CoatTailSide' + cn, 'Coat', 0.12, 2.8, 2.4, s * 1.0, 0.05, 0, 0, 0, s * 0.1);
    B(ll, 'CoatTailLining' + cn, 'CoatLining', 0.22, 2.7, 0.08, -s * 0.78, 0.05, -1.12, 0.12, 0, 0);
    B(ll, 'CoatHemLining' + cn, 'CoatLining', 1.85, 0.14, 0.1, s * 0.05, -1.28, -1.25);
    B(ll, 'CoatHemWear' + cn, 'CoatWear', 1.95, 0.18, 0.14, s * 0.05, -1.25, -1.37, 0.12, 0, 0);
    B(ul, 'CoatSkirtWear' + cn, 'CoatWear', 0.6, 0.9, 0.06, s * 0.3, -0.6, -1.28);
    B(ll, 'CoatHemFrayFront' + cn, 'Coat', 0.45, 0.22, 0.1, s * 0.5, -1.42, -1.38, 0.12, 0, 0.15);
    B(ll, 'CoatHemFrayBack' + cn, 'Coat', 0.5, 0.22, 0.1, -s * 0.3, -1.42, 1.38, -0.12, 0, -0.2);
  }

  // KEY RING — root space at the left hip, hung forward and out on a short chain from the belt.
  // Brass ring ~1.9 dia, turned to face front-left (readable from the front and the side); 11 keys fanned below it.
  const kr = T.G(root, 'KeyRing'), c = [-2.75, 5.1, -1.35], r = 0.95, ry = 0.45;
  B(kr, 'RingClip', 'Brass', 0.36, 0.32, 0.12, -1.9, 7.15, -1.55);
  chain(kr, 'RingChain', 'SteelDark', [-1.95, 7.0], [-2.6, 6.05], -1.45, 3);
  X(kr, 'KeyRing', ...c);
  bake(kr, kr, c, [0, ry, 0], (k) => {
    const seg = 2 * Math.PI * r / 14 + 0.06;
    for (let i = 0; i < 14; i++) {
      const f = i * Math.PI / 7;
      B(k, 'RingSeg' + i, i % 4 === 3 ? 'Rust' : 'Brass', seg, 0.16, 0.18, r * Math.sin(f), r * Math.cos(f), 0, 0, 0, -f);
    }
    const MATS = ['Brass', 'SteelDark', 'Rust', 'SteelDark', 'Brass', 'Rust'];
    [-88, -70, -52, -36, -20, -4, 12, 28, 44, 62, 80].forEach((deg, i) => {
      const th = deg * Math.PI / 180, p = [r * Math.sin(th), -r * Math.cos(th), 0];
      const L = 0.42 + ((i * 7) % 5) * 0.08, m = MATS[i % 6], bow = i % 2 === 0 ? 'Brass' : m, n = 'Key' + i;
      bake(k, k, p, [(i % 3 - 1) * 0.35, 0, th * 0.5], (q) => {
        C(q, n + 'Bow', bow, 0.17, 0.08, 0, -0.17, 0, PI2, 0, 0);
        C(q, n + 'BowHole', 'Stitch', 0.07, 0.1, 0, -0.17, 0, PI2, 0, 0);
        B(q, n + 'Shaft', m, 0.08, L, 0.08, 0, -0.34 - L / 2, 0);
        B(q, n + 'Bit', m, 0.2, 0.18, 0.08, 0.13, -0.34 - L + 0.11, 0);
        if (i % 3 === 0) B(q, n + 'Tooth', m, 0.08, 0.1, 0.08, 0.2, -0.34 - L + 0.26, 0);
      });
    });
  });
  return root;
}

export const KIT = { WardenBoss };
