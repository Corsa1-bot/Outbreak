// Outbreak — Map 2 (Blackwell Asylum) boss 3: THE PATIENT (round 15). ~12 studs crouched.
// Escaped experiment that hunts by sound: blind bandaged head in a surgical halo cage, brass ear trumpets grafted on,
// straitjacket still buckled with empty sleeves crossed, over-long arms burst through the shoulder seams,
// spine pushing through the canvas, digitigrade legs with broken iron ankle cuffs. Toxin-green Core in the sternum.
// Box/Cylinder/Sphere only; every mesh lives inside one of the 15 R15 part groups.
import { tools, rig, lit, N, bar } from './asylum-base.js';

function PatientBoss(THREE) {
  const T = lit(tools(THREE, { Skin: 0x7f8580, SkinDark: 0x545a57, Teeth: 0xb8ae8e }), { Toxin: [0x7cff1e, 2.4] }),
    { B, C, S, X } = T;
  const UP = new THREE.Vector3(0, 1, 0), PI2 = Math.PI / 2;
  const rod = (g, n, m, r, a, b) => {
    const d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    const o = C(g, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
  const D = {
    head: [1.6, 1.7, 1.8], ut: [4.2, 3.2, 3.0], lt: [2.6, 1.0, 2.0], ua: [1.0, 3.6, 1.0], la: [0.9, 3.8, 0.9],
    hand: [1.1, 1.8, 0.7], ul: [1.1, 2.8, 1.1], ll: [0.95, 3.2, 0.95], foot: [1.0, 0.6, 2.2], legX: 0.85, armA: 0.22, neck: 0.05, headZ: -1.75,
  };
  const { root, P } = rig(T, 'PatientBoss', D);
  const bake = (part, pos, rot, build) => {
    const t = T.G(part, '_tmp', ...pos, ...rot); build(t);
    root.updateMatrixWorld(true);
    for (const c of [...t.children]) part.attach(c);
    part.remove(t);
  };

  // Head — blind, wrapped in bandage, halo cage with toxin ports, brass ear trumpets; cocked ~15° listening
  bake(P.Head, [0, -0.15, -0.15], [0.12, 0, 0.26], (h) => {
    B(h, 'Skull', 'Bandage', 1.3, 1.4, 1.5, 0, 0.1, 0);
    [[-0.5, 0.05, 0.04, 'Bandage'], [-0.28, -0.06, -0.05, 'CanvasDirty'], [-0.06, 0.07, 0.03, 'Bandage'], [0.16, -0.04, -0.06, 'Bandage'],
      [0.4, 0.06, 0.04, 'CanvasDirty'], [0.62, -0.05, 0.02, 'Bandage']].forEach(([y, rz, rx, m], i) =>
      B(h, 'Wrap' + i, m, 1.38, 0.2, 1.58, 0, y, 0, rx, 0, rz));
    B(h, 'BlindStrip', 'CanvasDirty', 1.4, 0.26, 0.1, 0, 0.22, -0.78, 0, 0, 0.08);
    B(h, 'CrownWrap', 'Bandage', 0.36, 0.12, 1.6, 0.18, 0.84, 0, 0, 0, 0.1);
    B(h, 'CrownWrapX', 'CanvasDirty', 1.2, 0.1, 0.32, 0, 0.82, 0.25, 0, 0.3, 0);
    B(h, 'WrapEndBack', 'Bandage', 0.22, 0.5, 0.07, 0.3, -0.45, 0.83, 0.1, 0, 0.15);
    B(h, 'WrapEndSide', 'CanvasDirty', 0.07, 0.42, 0.2, -0.71, -0.5, 0.45, 0, 0, -0.12);
    B(h, 'WrapEndChin', 'Bandage', 0.2, 0.38, 0.07, -0.35, -0.78, -0.7, 0, 0, 0.2);
    // lipless mouth slit with long thin teeth, stitched seam down the chin
    B(h, 'Muzzle', 'Bandage', 1.0, 0.55, 0.4, 0, -0.42, -0.72);
    B(h, 'MouthSlit', 'Stitch', 0.8, 0.16, 0.08, 0, -0.4, -0.93);
    [[-0.27, 0.1], [-0.09, -0.1], [0.09, 0.1], [0.27, -0.1]].forEach(([x, dy], i) =>
      B(h, 'Tooth' + i, 'Teeth', 0.07, 0.3, 0.07, x, -0.4 + dy, -0.96));
    X(h, 'Mouth', 0, -0.4, -1.0);
    B(h, 'ChinSeam', 'Scar', 0.1, 0.36, 0.06, 0, -0.66, -0.95);
    for (const y of [-0.58, -0.72]) B(h, 'ChinStitch' + (y > -0.65 ? 'A' : 'B'), 'Stitch', 0.26, 0.06, 0.06, 0, y, -0.98);
    // halo cage: ring + 4 bars up to a crown plate + screws into the skull
    const ring = [0, 60, 120, 180, 240, 300].map((a) => [0.95 * Math.sin(a * Math.PI / 180), 1.02 * Math.cos(a * Math.PI / 180)]);
    ring.forEach((p, i) => { const q = ring[(i + 1) % 6]; bar(T, h, 'HaloRing' + i, 'Steel', 0.09, 0.12, p[0], p[1], q[0], q[1], 0.45); });
    [45, 135, 225, 315].forEach((a, i) => {
      const sx = Math.sin(a * Math.PI / 180), cz = Math.cos(a * Math.PI / 180);
      rod(h, 'HaloBar' + i, 'Steel', 0.05, [0.82 * sx, 0.45, 0.88 * cz], [0.28 * sx, 1.18, 0.28 * cz]);
    });
    [30, 150, 210, 330].forEach((a, i) => {
      const sx = Math.sin(a * Math.PI / 180), cz = Math.cos(a * Math.PI / 180);
      rod(h, 'HaloScrew' + i, 'Chrome', 0.06, [0.97 * sx, 0.45, 1.04 * cz], [0.6 * sx, 0.45, 0.7 * cz]);
    });
    B(h, 'HaloCrown', 'SteelDark', 0.55, 0.1, 0.55, 0, 1.2, 0);
    // toxin ports where tubes enter the skull
    [[0.3, -0.25], [-0.32, 0.1], [0.12, 0.5]].forEach(([x, z], i) => {
      C(h, 'PortCollar' + i, 'Polymer', 0.12, 0.14, x, 0.9, z);
      S(h, 'Port' + i, 'Toxin', 0.08, x, 0.98, z);
      rod(h, 'PortTube' + i, 'Rubber', 0.05, [x, 0.98, z + 0.05], [x * 0.5, 0.25, 0.86]);
      if (i === 2) rod(h, 'PortTubeGlow', 'Toxin', 0.035, [x + 0.06, 0.95, z + 0.1], [x * 0.5 + 0.06, 0.3, 0.9]);
    });
    // brass ear trumpets grafted where the ears were
    for (const s of [-1, 1]) {
      const n = N(s), b = [s * 0.66, 0.05, 0.1], d = new THREE.Vector3(s * 0.72, 0.62, 0.38).normalize();
      const at = (t) => [b[0] + d.x * t, b[1] + d.y * t, b[2] + d.z * t];
      let t = 0;
      [[0.14, 0.34], [0.19, 0.3], [0.26, 0.28], [0.36, 0.22], [0.48, 0.14]].forEach(([r, L], i) => {
        rod(h, n + 'Trumpet' + i, 'Brass', r, at(t), at(t + L)); t += L;
      });
      rod(h, n + 'TrumpetThroat', 'Stitch', 0.36, at(t - 0.08), at(t - 0.02));
      X(h, 'Ear' + (s < 0 ? 'L' : 'R'), ...at(t + 0.02));
      B(h, n + 'GraftScar', 'Scar', 0.1, 0.55, 0.6, s * 0.7, 0.05, 0.1);
      for (const y of [0.22, -0.12]) B(h, n + 'GraftStitch' + (y > 0 ? 'A' : 'B'), 'Stitch', 0.14, 0.06, 0.3, s * 0.76, y, 0.1);
    }
  });

  // UpperTorso — hunched straitjacket, spine through the canvas, burst shoulder seams, crossed empty sleeves, Core in the sternum
  const u = P.UpperTorso;
  B(u, 'Jacket', 'Canvas', 3.4, 2.6, 2.3, 0, -0.45, -0.1, -0.25, 0, 0);
  const R = 2.5, sc = [-0.25, -0.75]; // spine arc (y,z) centre; angle from +Z (back) toward +Y (up)
  const arcP = (a, r) => [sc[0] + r * Math.sin(a), sc[1] + r * Math.cos(a)];
  [10, 35, 60, 85].forEach((deg, i) => {
    const a = deg * Math.PI / 180, [y, z] = arcP(a, R - 0.5);
    B(u, 'BackSlab' + i, i === 1 ? 'CanvasDirty' : 'Canvas', 3.3 - i * 0.2, 1.35, 1.1, 0, y, z, -a, 0, 0);
  });
  [8, 30, 52, 74].forEach((deg, i) => {
    const a = deg * Math.PI / 180, [y, z] = arcP(a, R + 0.01);
    B(u, 'SpineRip' + i, 'SkinDark', 0.65, 0.95, 0.06, 0, y, z, -a, 0, 0);
  });
  [0, 14, 28, 42, 56, 70, 84].forEach((deg, i) => {
    const a = deg * Math.PI / 180, [y, z] = arcP(a, R + 0.16);
    B(u, 'Vertebra' + i, i % 2 ? 'SkinDark' : 'Bone', 0.5 - (i % 2) * 0.1, 0.32, 0.46, 0, y, z, -a, 0, 0);
  });
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Shoulder', 'Canvas', 0.95, 1.0, 2.0, s * 1.72, 0.95, 0.2, 0, 0, -s * 0.2);
    B(u, n + 'BurstFlapFront', 'CanvasDirty', 0.5, 0.45, 0.08, s * 2.1, 1.05, -0.82, 0, 0, s * 0.5);
    B(u, n + 'BurstFlapTop', 'Canvas', 0.55, 0.08, 0.5, s * 2.2, 1.52, 0.3, 0.3, 0, -s * 0.35);
    B(u, n + 'BurstFlapBack', 'CanvasDirty', 0.45, 0.5, 0.08, s * 2.15, 0.85, 1.2, 0, 0, -s * 0.4);
    B(u, n + 'SeamThread', 'Stitch', 0.06, 0.35, 0.06, s * 2.22, 0.7, -0.6, 0, 0, s * 0.3);
    // empty sleeve: crosses the chest, wraps the far side, buckles at the back
    const x0 = s * 1.65, y0 = 0.45, x1 = -s * 1.6, y1 = -1.55, dx = x1 - x0, dy = y1 - y0;
    B(u, n + 'EmptySleeve', 'Canvas', 0.62, Math.hypot(dx, dy) + 0.3, 0.55, (x0 + x1) / 2, (y0 + y1) / 2, s < 0 ? -1.5 : -1.42, 0, 0, Math.atan2(-dx, dy));
    B(u, n + 'SleeveWrap', 'Canvas', 0.5, 0.55, 2.7, -s * 1.85, -1.55, 0.05);
    B(u, n + 'SleeveBack', 'Canvas', 1.4, 0.5, 0.5, -s * 1.05, -1.55, 1.4);
    B(u, n + 'SleeveStrap', 'Leather', 0.45, 0.12, 0.1, -s * 0.38, -1.55, 1.68);
  }
  B(u, 'SleeveBuckle', 'Brass', 0.36, 0.42, 0.12, 0, -1.55, 1.7);
  // back straps with brass buckles
  [12, 36, 58].forEach((deg, i) => {
    const a = deg * Math.PI / 180, [y, z] = arcP(a, R + 0.03), [by, bz] = arcP(a, R + 0.09);
    for (const s of [-1, 1]) B(u, 'BackStrap' + i + N(s), 'Leather', 1.15 - i * 0.12, 0.3, 0.1, s * (1.0 - i * 0.06), y, z, -a, 0, 0);
    B(u, 'BackBuckle' + i, 'Brass', 0.3, 0.38, 0.1, 0.95 - i * 0.06, by, bz, -a, 0, 0);
  });
  B(u, 'Collar', 'Canvas', 1.5, 0.4, 1.3, 0, 1.4, -0.75, -0.3, 0, 0);
  B(u, 'Neck', 'Skin', 0.85, 1.2, 0.85, 0, 1.55, -1.15, -0.75, 0, 0);
  B(u, 'NeckSinew', 'SkinDark', 0.14, 0.9, 0.1, 0.25, 1.55, -1.55, -0.75, 0, 0);
  B(u, 'GrimeFront', 'CanvasDirty', 0.9, 0.7, 0.06, 1.0, -0.5, -1.32);
  B(u, 'GrimeSide', 'CanvasDirty', 0.06, 0.9, 1.0, -1.72, -0.6, 0.2);
  // sternum Core
  const cy = 0.75, cz = -1.6;
  B(u, 'CoreHole', 'Skin', 1.3, 1.2, 0.08, 0, cy, -1.38);
  S(u, 'CoreSac', 'Polymer', 0.55, 0, cy, -1.38);
  C(u, 'CoreCollar', 'Steel', 0.64, 0.16, 0, cy, -1.5, PI2, 0, 0);
  S(u, 'Core', 'Toxin', 0.5, 0, cy, cz);
  B(u, 'HoleFlapL', 'CanvasDirty', 0.5, 0.3, 0.08, -0.78, cy + 0.55, -1.43, 0, 0, 0.5);
  B(u, 'HoleFlapR', 'Canvas', 0.45, 0.35, 0.08, 0.8, cy - 0.45, -1.43, 0, 0, -0.4);
  [-0.18, 0, 0.18].forEach((dx, i) => {
    const a = [0.35 + dx, cy + 0.5, -1.55], b = [0.95 + dx, 1.62, -0.6];
    rod(u, 'CoreTube' + i, 'Rubber', 0.05, a, b);
    rod(u, 'CoreTubeBack' + i, 'Rubber', 0.05, b, [1.0 + dx, 1.35, 0.7]);
  });
  rod(u, 'CoreTubeGlow', 'Toxin', 0.035, [0.37, cy + 0.56, -1.61], [0.97, 1.68, -0.66]);

  // LowerTorso — jacket hem, dangling crotch strap + buckle, torn gown skirt
  const l = P.LowerTorso;
  B(l, 'Hips', 'SkinDark', 2.2, 0.9, 1.7);
  B(l, 'JacketHem', 'Canvas', 2.7, 0.45, 2.1, 0, 0.3, 0);
  B(l, 'CrotchStrap', 'Leather', 0.35, 0.9, 0.1, 0.15, -0.35, -1.1, 0, 0, 0.12);
  B(l, 'CrotchBuckle', 'Brass', 0.32, 0.36, 0.1, 0.22, -0.88, -1.12, 0, 0, 0.12);
  B(l, 'CrotchStrapBack', 'Leather', 0.35, 0.7, 0.1, 0, -0.2, 1.1);
  [[-0.85, -0.96, 0.9, 0.08, 'Gown'], [0.75, -0.98, 0.75, -0.1, 'GownDark'], [-0.35, 1.0, 0.8, 0.12, 'GownDark'], [0.55, 1.0, 1.0, -0.05, 'Gown']].forEach(([x, z, hh, rz, m], i) =>
    B(l, 'GownRag' + i, m, 0.75, hh, 0.08, x, -0.15 - hh / 2 + 0.3, z, 0, 0, rz));
  for (const s of [-1, 1]) B(l, N(s) + 'GownRagSide', s < 0 ? 'Gown' : 'GownDark', 0.08, 0.85, 1.1, s * 1.15, -0.4, 0.1, 0, 0, s * 0.08);

  // Arms — long, thin, sinewy; torn canvas cuff where they burst out; huge hands, very long curled fingers
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    S(ua, 'ShoulderKnob', 'SkinDark', 0.55, 0, 1.45, 0);
    B(ua, 'Arm', 'Skin', 0.78, 3.4, 0.78);
    B(ua, 'Bicep', 'SkinDark', 0.55, 1.1, 0.45, 0, 0.25, -0.25);
    B(ua, 'TornCuff', 'Canvas', 1.05, 0.32, 1.05, 0, 1.05, 0, 0, 0, s * 0.1);
    B(ua, 'CuffRagA', 'CanvasDirty', 0.35, 0.45, 0.07, -0.15, 0.72, -0.54, 0, 0, 0.25);
    B(ua, 'CuffRagB', 'Canvas', 0.07, 0.4, 0.35, s * 0.54, 0.75, 0.15, 0, 0, s * 0.2);
    B(ua, 'Sinew', 'Vein', 0.08, 1.4, 0.06, s * 0.15, -0.5, -0.41, 0, 0, 0.1);
    B(la, 'Forearm', 'Skin', 0.7, 3.6, 0.66);
    B(la, 'ForearmMuscle', 'SkinDark', 0.78, 1.3, 0.72, 0, 1.0, 0);
    B(la, 'Elbow', 'Bone', 0.5, 0.45, 0.45, 0, 1.7, 0.3);
    B(la, 'WristBone', 'SkinDark', 0.68, 0.3, 0.6, 0, -1.72, 0);
    B(la, 'Sinew', 'Vein', 0.06, 1.6, 0.08, -s * 0.36, -0.2, -0.1);
    B(la, 'CannulaTape', 'Bandage', 0.08, 0.36, 0.42, -s * 0.38, -0.85, 0);
    C(la, 'Cannula', 'Chrome', 0.06, 0.3, -s * 0.45, -0.85, -0.05, 0, 0, PI2);
    B(la, 'CannulaCap', 'Polymer', 0.14, 0.14, 0.14, -s * 0.6, -0.85, -0.05);
    B(hd, 'Palm', 'Skin', 0.95, 0.9, 0.42, 0, 0.4, 0);
    B(hd, 'Knuckles', 'SkinDark', 1.0, 0.2, 0.48, 0, -0.05, 0);
    const finger = (n2, x, y0, segs) => {
      let y = y0, z = 0;
      segs.forEach(([L, a, w], i) => {
        const dy = -Math.cos(a), dz = -Math.sin(a);
        B(hd, n2 + i, i ? 'Skin' : 'SkinDark', w, L + 0.04, w, x, y + dy * L / 2, z + dz * L / 2, a, 0, 0);
        y += dy * L; z += dz * L;
      });
      const a = segs[segs.length - 1][1];
      B(hd, n2 + 'Nail', 'Polymer', 0.1, 0.3, 0.07, x, y - Math.cos(a) * 0.12, z - Math.sin(a) * 0.12, a, 0, 0);
    };
    [[-0.36, 0.55], [-0.12, 0.62], [0.12, 0.6], [0.36, 0.5]].forEach(([x, L], i) =>
      finger('Finger' + i, x, -0.1, [[L, 0.12, 0.16], [L * 0.8, 0.4, 0.15], [L * 0.62, 0.75, 0.14]]));
    finger('Thumb', -s * 0.55, 0.3, [[0.5, 0.45, 0.18], [0.4, 0.8, 0.16]]);
  }
  { // broken restraint strap still round the left forearm
    const la = P.LeftLowerArm;
    B(la, 'RestraintStrap', 'Leather', 0.8, 0.32, 0.76, 0, 0.1, 0, 0, 0, -0.08);
    B(la, 'RestraintBuckle', 'Brass', 0.1, 0.36, 0.32, -0.42, 0.12, -0.12);
    B(la, 'RestraintEnd', 'Leather', 0.08, 0.5, 0.26, -0.44, -0.3, 0.05, 0, 0, -0.18);
  }

  // Legs — long, digitigrade: thigh forward, shin back to a raised hock, metatarsal forward to long-toed bare feet; iron cuffs
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Skin', 1.0, 2.9, 1.0, 0, 0, -0.05, 0.45, 0, 0);
    B(ul, 'GownWrap', 'Gown', 1.12, 0.9, 1.12, 0, 0.9, 0.38, 0.45, 0, 0);
    B(ul, 'GownTail', 'GownDark', 0.45, 0.6, 0.07, s * 0.3, 0.2, 0.7, 0.45, 0, s * 0.1);
    B(ul, 'Sinew', 'Vein', 0.07, 1.3, 0.06, s * 0.3, -0.3, -0.7, 0.45, 0, 0);
    B(ll, 'KneeCap', 'Bone', 0.5, 0.45, 0.3, 0, 1.5, -1.05, 0.3, 0, 0);
    B(ll, 'Shin', 'Skin', 0.8, 2.35, 0.8, 0, 0.62, 0.0, -0.55, 0, 0);
    S(ll, 'Hock', 'SkinDark', 0.42, 0, -0.35, 0.6);
    B(ll, 'Metatarsal', 'Skin', 0.65, 1.5, 0.6, 0, -0.95, 0.22, 0.6, 0, 0);
    B(ll, 'ShinRag', 'GownDark', 0.5, 0.7, 0.07, s * 0.15, 1.0, -0.6, -0.55, 0, s * 0.1);
    B(ll, 'AnkleCuff', 'SteelDark', 0.88, 0.34, 0.82, 0, -1.1, 0.1, 0.6, 0, 0);
    B(ll, 'CuffRust', 'Rust', 0.5, 0.36, 0.06, s * 0.1, -1.05, -0.3, 0.6, 0, 0);
    const links = s < 0 ? 3 : 2;
    for (let i = 0; i < links; i++) B(ll, 'ChainLink' + i, i % 2 ? 'SteelDark' : 'Rust', i % 2 ? 0.2 : 0.08, 0.28, i % 2 ? 0.08 : 0.2, s * 0.22, -1.35 - i * 0.22, 0.5, 0, 0, i === links - 1 ? 0.5 : 0);
    B(f, 'Ball', 'Skin', 0.8, 0.45, 0.8, 0, -0.05, 0.35);
    [-0.27, -0.09, 0.09, 0.27].forEach((x, i) => {
      const ry = x * 0.35, L = i === 1 || i === 2 ? 0.95 : 0.8;
      B(f, 'Toe' + i, 'Skin', 0.18, 0.2, L, x, -0.18, 0.05 - L / 2, 0, ry, 0);
      B(f, 'ToeNail' + i, 'Polymer', 0.13, 0.1, 0.14, x - Math.sin(ry) * L, -0.14, -L + 0.02, 0, ry, 0);
    });
  }
  return root;
}

export const KIT = { PatientBoss };
