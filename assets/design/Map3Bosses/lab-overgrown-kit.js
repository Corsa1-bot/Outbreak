// Outbreak — Map 3 (The Lab) boss 3: THE OVERGROWN (round 15, bursts from the biggest specimen tank, opens the
// Observatory stair). ~12.9 studs to the growth on its shoulder. A specimen grown too big for its tank: a hulking,
// hunched body of WET grey-green skin stretched so thin in places that it is SEE-THROUGH (Membrane blisters over the
// chest - the ribs and the glowing spore heart inside -, the back of the skull, the left forearm), a small eyeless
// head in a pale FEEDING MASK, the snapped FEEDING TUBES still plugged into its spine and right arm, and a LEFT ARM
// overgrown into a club of fungal plates and spore sacs (its sweeping arm). The gas it vents comes out of the sacs and
// the torn tube ends (markers GasVent* / GasTube* / Drip*: client Boss FX).
// Weak spot: the spore heart seen through the chest (ONE glowing `Core`, Spore glow); echoes = the eye slits + 2 sacs.
// v2 (lead, first render "a pile of balloons"): box masses like the Map 2 set, translucent only where the skin is thin.
// Box/Cylinder/Sphere only (ellipsoids = scaled spheres); 15 R15 groups (local), no extra groups. Brief: brief-overgrown.md.
import { labTools, rig, N, rodFn, hoseFn } from './lab-base.js';

function OvergrownBoss(THREE) {
  const T = labTools(THREE, { Bone: 0xb9b49a, Vein: 0x3b3346, Chrome: 0x9aa3a6 }), { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0x9cff1a); T.M('Eye').emissiveIntensity = 1.8; T.M('Eye').color.setHex(0xe4ffb0);
  T.M('Membrane').opacity = 0.42;
  const E = (g, n, m, sx, sy, sz, x, y, z, rx = 0, ry = 0, rz = 0) => { const o = S(g, n, m, 1, x, y, z); o.rotation.set(rx, ry, rz); o.scale.set(sx, sy, sz); return o; };
  const D = {
    head: [1.5, 1.5, 1.7], ut: [6.0, 4.2, 4.0], lt: [3.6, 1.4, 2.8], ua: [2.0, 3.1, 2.0], la: [2.0, 3.4, 2.0],
    hand: [1.8, 1.5, 1.6], ul: [1.9, 2.4, 1.9], ll: [1.6, 2.6, 1.6], foot: [1.8, 0.7, 2.6], legX: 1.25, armA: 0.22, neck: -0.45, headZ: -1.5,
  };
  const { root, P } = rig(T, 'OvergrownBoss', D);
  const rod = rodFn(T), hose = hoseFn(T);
  const drip = (g, n, x, y, z, len = 0.5) => E(g, n + 'Bead', 'Membrane', 0.1, len / 2, 0.1, x, y - len / 2, z);

  // ---------------------------------------------------------------- Head: small, eyeless, a see-through skull back, the mask
  const h = P.Head;
  B(h, 'Skull', 'WetSkin', 1.3, 1.25, 1.35, 0, 0.12, -0.05);
  B(h, 'Crown', 'WetSkin', 1.1, 0.35, 1.1, 0, 0.85, 0.1);
  B(h, 'BrainInner', 'Inner', 0.95, 0.8, 0.7, 0, 0.45, 0.55);
  E(h, 'SkullBlister', 'Membrane', 0.62, 0.58, 0.5, 0, 0.5, 0.62);
  B(h, 'Brow', 'WetSkinDark', 1.32, 0.22, 0.3, 0, 0.35, -0.68);
  E(h, 'SkullGrowth', 'Growth', 0.4, 0.36, 0.42, -0.55, 0.75, 0.15, 0, 0, 0.4);
  E(h, 'SkullGrowthB', 'Growth', 0.24, 0.22, 0.24, -0.25, 1.05, 0.35);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'EyeSocket', 'Stitch', 0.36, 0.13, 0.06, s * 0.28, 0.16, -0.73, 0, 0, s * 0.18);
    B(h, n + 'Eye', 'Eye', 0.28, 0.07, 0.06, s * 0.28, 0.16, -0.75, 0, 0, s * 0.18); // eye SLITS, not orbs
    B(h, n + 'MaskStrap', 'Rubber', 0.08, 0.16, 1.4, s * 0.68, -0.1, 0.0);
    B(h, n + 'Cheek', 'WetSkinDark', 0.18, 0.5, 0.6, s * 0.66, -0.2, -0.35);
  }
  B(h, 'MaskStrapBack', 'Rubber', 1.4, 0.16, 0.08, 0, -0.1, 0.7);
  B(h, 'MaskStrapTop', 'Rubber', 0.16, 0.08, 1.35, 0, 1.03, 0.05);
  // the feeding mask: a pale cup over the mouth + jaw, a valve, a tube down to the chest
  B(h, 'Mask', 'Tube', 0.95, 0.65, 0.45, 0, -0.32, -0.65);
  B(h, 'MaskFront', 'Tube', 0.7, 0.45, 0.2, 0, -0.35, -0.92);
  B(h, 'MaskRim', 'Rubber', 1.0, 0.12, 0.5, 0, 0.0, -0.66);
  C(h, 'MaskValve', 'Chrome', 0.18, 0.25, 0, -0.38, -1.1, Math.PI / 2, 0, 0);
  C(h, 'MaskValveCap', 'SteelDark', 0.12, 0.1, 0, -0.38, -1.25, Math.PI / 2, 0, 0);
  hose(h, 'MaskTube', 'Tube', 0.13, [[0, -0.55, -0.95], [0.05, -0.9, -0.8], [0.1, -1.15, -0.5]], 'Rubber', 0.3);
  drip(h, 'DripMask', 0.15, -0.65, -1.0, 0.45);
  X(h, 'DripMask', 0.15, -1.0, -1.0);

  // ---------------------------------------------------------------- UpperTorso: the hunched mass, the chest window, the heart
  const u = P.UpperTorso;
  B(u, 'Chest', 'WetSkin', 5.0, 3.3, 3.1, 0, -0.2, 0.1, -0.1, 0, 0);
  B(u, 'Traps', 'WetSkin', 3.4, 1.4, 2.6, 0, 1.55, 0.35, -0.25, 0, 0);
  B(u, 'Hump', 'WetSkin', 4.2, 2.2, 1.8, 0, 1.15, 1.15, -0.45, 0, 0);
  // swollen lumps break the box: the back and the shoulders bulge (the tank was too small)
  E(u, 'LumpBack', 'WetSkin', 1.5, 1.25, 0.9, 0.35, 1.65, 1.5, -0.4, 0, 0);
  E(u, 'LumpBackB', 'WetSkinDark', 1.1, 0.95, 0.75, 1.3, 0.45, 1.75, -0.2, 0, 0.3);
  E(u, 'LumpBackC', 'WetSkin', 0.9, 0.8, 0.6, -0.9, 0.15, 1.85);
  E(u, 'LumpNape', 'WetSkin', 1.3, 0.75, 1.0, 0.2, 2.35, 0.55, -0.3, 0, 0);
  E(u, 'LumpRDelt', 'WetSkin', 0.95, 0.85, 1.05, 2.5, 1.95, 0.2);
  E(u, 'LumpBelly', 'WetSkinDark', 1.5, 0.8, 0.5, 0.1, -1.75, -1.35);
  B(u, 'HumpCrease', 'WetSkinDark', 3.6, 0.14, 0.2, 0, 0.35, 2.02, -0.45, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'Pec', 'WetSkin', 1.9, 1.3, 0.5, s * 1.25, 0.65, -1.45, 0.1, -s * 0.15, s * 0.1);
    B(u, n + 'Lat', 'WetSkinDark', 0.5, 2.6, 2.4, s * 2.45, -0.3, 0.2, 0, 0, -s * 0.12);
    B(u, n + 'Delt', 'WetSkin', 1.5, 1.3, 2.4, s * 2.55, 1.3, 0.1, 0, 0, -s * 0.35);
    B(u, n + 'FlankFold', 'WetSkinDark', 0.14, 2.2, 0.14, s * 1.8, -0.9, -1.52);
  }
  // the chest window: skin stretched see-through over the ribs + the spore heart
  B(u, 'Cavity', 'Inner', 2.6, 2.3, 0.4, 0, -0.55, -1.38);
  for (let i = 0; i < 4; i++) {
    const y = 0.15 - i * 0.48;
    for (const s of [-1, 1]) B(u, N(s) + 'Rib' + i, 'Bone', 1.05 - i * 0.06, 0.14, 0.16, s * 0.68, y, -1.6, 0, 0, -s * (0.22 + i * 0.06));
  }
  B(u, 'Sternum', 'Bone', 0.2, 1.7, 0.16, 0, -0.45, -1.62);
  S(u, 'CoreSac', 'Vein', 0.45, 0.0, -0.7, -1.45);
  S(u, 'Core', 'Spore', 0.48, 0.0, -0.7, -1.62);
  [[0.9, 0.5], [-0.9, -0.6], [0.8, -0.8], [-0.9, 0.5]].forEach(([x, y], i) => rod(u, 'HeartVein' + i, 'Vein', 0.07, [x * 0.3, -0.7 + y * 0.3, -1.6], [x * 1.1, -0.7 + y * 1.1, -1.66]));
  E(u, 'ChestBlister', 'Membrane', 1.45, 1.35, 0.42, 0, -0.55, -1.7);
  B(u, 'BlisterRimTop', 'WetSkinDark', 2.6, 0.16, 0.2, 0, 0.75, -1.62);
  B(u, 'BlisterRimLow', 'WetSkinDark', 2.4, 0.16, 0.2, 0, -1.85, -1.62);
  // veins over the skin
  [[-2.0, 1.0, -1.25, -1.3, -0.2, -1.62], [1.9, 1.3, -1.1, 2.15, -0.9, -1.3], [-2.4, -0.6, -0.8, -1.6, -1.7, -1.4], [0.8, 1.9, 1.1, 1.9, 0.7, 1.95]].forEach((v, i) =>
    rod(u, 'Vein' + i, 'Vein', 0.08, [v[0], v[1], v[2]], [v[3], v[4], v[5]]));
  // spine: vertebrae through the hump
  for (let i = 0; i < 5; i++) B(u, 'Vertebra' + i, 'Bone', 0.45, 0.3, 0.4, 0, 2.05 - i * 0.6, 1.0 + i * 0.32, -0.45, 0, 0);
  // the snapped feeding tubes still plugged into the back: steel ports, ribbed tubes, torn ends (short: the hit box)
  const ports = [[-0.75, 1.55, 1.55, -1.5, 2.3, 2.2, -2.05, 1.4, 2.75], [0.75, 0.95, 1.95, 1.6, 1.55, 2.7, 2.15, 0.45, 2.95], [-0.35, -0.05, 2.2, -0.9, -0.8, 3.0, -1.1, -1.65, 2.75]];
  ports.forEach((p, i) => {
    C(u, 'Port' + i, 'Chrome', 0.32, 0.4, p[0], p[1], p[2], Math.PI / 2 - 0.45, 0, 0);
    C(u, 'PortCollar' + i, 'SteelDark', 0.4, 0.12, p[0], p[1], p[2] - 0.12, Math.PI / 2 - 0.45, 0, 0);
    hose(u, 'FeedTube' + i, 'Tube', 0.21, [[p[0], p[1] + 0.1, p[2] + 0.18], [p[3], p[4], p[5]], [p[6], p[7], p[8]]], 'Rubber', 0.4);
    C(u, 'TubeEnd' + i, 'SteelDark', 0.28, 0.24, p[6], p[7] - 0.05, p[8]);
    drip(u, 'DripTube' + i, p[6], p[7] - 0.2, p[8], 0.55);
    X(u, 'DripTube' + i, p[6], p[7] - 0.3, p[8]);
    X(u, 'GasTube' + i, p[6], p[7], p[8]);
  });
  // the broken tank collar round the neck, snapped restraint cables
  for (let i = 0; i < 8; i++) {
    if (i === 5) continue; // (the break)
    const a = (i / 8) * Math.PI * 2;
    B(u, 'Collar' + i, 'Chrome', 0.5, 0.34, 0.22, Math.sin(a) * 1.0, 2.25, -0.55 + Math.cos(a) * 0.9, 0, a, 0);
  }
  rod(u, 'CollarCableL', 'Cable', 0.08, [-1.0, 2.2, -0.6], [-1.6, 1.4, -1.45]);
  rod(u, 'CollarCableR', 'Cable', 0.08, [0.95, 2.2, -0.45], [1.4, 1.25, -1.55]);
  // the overgrowth on the LEFT shoulder: fungal masses, shelf plates, two spore sacs (gas vents)
  E(u, 'GrowthMass', 'Growth', 1.3, 1.1, 1.25, -2.3, 1.95, 0.15, 0.2, 0, 0.3);
  E(u, 'GrowthMassB', 'Growth', 0.85, 0.75, 0.9, -1.35, 2.45, 0.55);
  B(u, 'GrowthShelfA', 'WetSkinDark', 1.6, 0.2, 1.1, -2.7, 2.75, 0.05, 0.25, 0, 0.5);
  B(u, 'GrowthShelfB', 'WetSkinDark', 1.2, 0.18, 0.9, -1.9, 3.0, 0.7, -0.2, 0, 0.3);
  B(u, 'GrowthShelfC', 'WetSkinDark', 1.1, 0.18, 0.85, -3.1, 2.05, -0.55, 0.4, 0, 0.9);
  S(u, 'SporeSacA', 'Spore', 0.38, -2.4, 2.4, -0.75);
  E(u, 'SporeSacARim', 'Growth', 0.46, 0.3, 0.46, -2.4, 2.22, -0.7);
  S(u, 'SporeSacB', 'Spore', 0.3, -1.25, 2.9, 1.0);
  E(u, 'SporeSacBRim', 'Growth', 0.36, 0.24, 0.36, -1.25, 2.75, 1.0);
  E(u, 'Pod0', 'Growth', 0.3, 0.3, 0.3, -3.0, 1.25, 0.75);
  E(u, 'GrowthSpreadA', 'Growth', 0.7, 0.55, 0.22, -1.85, 0.95, -1.6, 0, 0, 0.4);
  E(u, 'GrowthSpreadB', 'Growth', 0.45, 0.4, 0.2, -1.55, 0.25, -1.62);
  E(u, 'GrowthSpreadC', 'Growth', 0.3, 0.28, 0.18, -2.05, -0.3, -1.5);
  E(u, 'GrowthSpreadBack', 'Growth', 0.9, 0.7, 0.3, -1.9, 1.3, 1.65, -0.3, 0, 0.3);
  E(u, 'Pod1', 'Growth', 0.22, 0.22, 0.22, -1.85, 3.1, -0.1);
  X(u, 'GasVentA', -2.4, 2.65, -0.85);
  X(u, 'GasVentB', -1.25, 3.15, 1.0);
  // specimen tag on a strap across the chest
  B(u, 'TagStrap', 'Rubber', 0.18, 3.9, 0.1, 1.25, 0.15, -1.75, 0, 0, -0.5);
  B(u, 'SpecimenTag', 'Hivis', 0.65, 0.45, 0.08, 1.85, -0.75, -1.78, 0, 0, -0.5);
  [0, 1, 2, 3].forEach((i) => B(u, 'TagBar' + i, 'Tape', 0.06, 0.3, 0.08, 1.67 + i * 0.1, -0.66 - i * 0.05, -1.83, 0, 0, -0.5));
  drip(u, 'DripChest', 0.55, -1.95, -1.72, 0.5);
  drip(u, 'DripChestB', -0.8, -1.95, -1.68, 0.35);

  // ---------------------------------------------------------------- LowerTorso: hips, a torn harness belt
  const l = P.LowerTorso;
  B(l, 'Hips', 'WetSkin', 3.3, 1.3, 2.5);
  B(l, 'Gut', 'WetSkinDark', 2.4, 0.8, 0.4, 0, 0.15, -1.35);
  B(l, 'HarnessBelt', 'Rubber', 3.6, 0.32, 2.75, 0, 0.35, 0, 0, 0, 0.06);
  B(l, 'HarnessClamp', 'Chrome', 0.55, 0.45, 0.2, -0.9, 0.32, -1.45);
  B(l, 'HarnessTornEnd', 'Rubber', 0.32, 0.75, 0.1, 1.55, -0.25, -1.3, 0, 0, 0.3);
  rod(l, 'HipVein', 'Vein', 0.07, [-1.2, 0.1, -1.28], [-0.3, -0.5, -1.3]);

  // ---------------------------------------------------------------- Arms: the LEFT overgrown into a club, the RIGHT thin + tubed
  {
    const ua = P.LeftUpperArm, la = P.LeftLowerArm, hd = P.LeftHand;
    B(ua, 'Arm', 'WetSkin', 1.9, 3.0, 1.9);
    B(ua, 'Bicep', 'WetSkin', 0.6, 1.8, 1.6, 0.85, -0.1, -0.1);
    B(ua, 'GrowthPlateA', 'Growth', 0.55, 2.2, 1.7, -0.95, 0.1, 0, 0, 0, 0.08);
    B(ua, 'GrowthShelf', 'WetSkinDark', 1.0, 0.18, 1.2, -1.15, 0.85, -0.1, 0, 0, 0.5);
    E(ua, 'GrowthKnob', 'Growth', 0.38, 0.38, 0.38, -0.85, -1.0, -0.55);
    B(la, 'Arm', 'WetSkin', 2.15, 3.2, 2.15);
    B(la, 'Inner', 'Inner', 1.3, 1.5, 0.3, 0.1, 0.1, -1.05);
    E(la, 'ArmBlister', 'Membrane', 0.75, 0.85, 0.28, 0.1, 0.1, -1.1);
    S(la, 'ArmSac', 'Growth', 0.28, 0.1, 0.1, -1.05);
    B(la, 'GrowthPlateA', 'Growth', 0.6, 2.6, 2.0, -1.05, -0.1, 0.05, 0, 0, 0.06);
    E(la, 'GrowthMass', 'Growth', 0.75, 1.1, 0.9, -1.25, -0.6, 0.35);
    E(la, 'GrowthMassB', 'Growth', 0.55, 0.6, 0.6, -0.6, -1.45, 0.85);
    E(la, 'LumpElbow', 'WetSkin', 0.9, 0.8, 0.9, 0.2, 1.45, 0.55);
    B(la, 'GrowthShelfA', 'WetSkinDark', 1.1, 0.2, 1.3, -1.3, 0.75, -0.2, 0.3, 0, 0.55);
    B(la, 'GrowthShelfB', 'WetSkinDark', 1.0, 0.18, 1.2, -1.35, -0.45, -0.35, 0.2, 0, 0.75);
    rod(la, 'ArmVein', 'Vein', 0.08, [0.75, 1.3, -1.1], [0.85, -1.2, -1.1]);
    // a fused club of a hand: knuckle knots, stub fingers grown together (no claws)
    B(hd, 'Club', 'WetSkin', 1.9, 1.5, 1.8, 0, 0.0, 0);
    E(hd, 'ClubLump', 'WetSkin', 1.15, 0.9, 1.1, 0.1, -0.2, 0.1);
    E(hd, 'ClubGrowth', 'Growth', 0.7, 0.8, 0.85, -0.85, 0.1, 0.25);
    B(hd, 'ClubShelf', 'WetSkinDark', 1.0, 0.18, 1.0, -1.15, 0.45, -0.1, 0.2, 0, 0.6);
    B(hd, 'ClubCap', 'WetSkinDark', 1.7, 0.4, 1.6, 0, -0.85, -0.05);
    [-0.6, -0.2, 0.2, 0.6].forEach((x, i) => B(hd, 'Knot' + i, 'Growth', 0.42, 0.45, 0.5, x, -0.75, -0.75));
    B(hd, 'Thumb', 'WetSkin', 0.45, 0.8, 0.5, 0.95, -0.3, -0.45, 0, 0, -0.3);
    drip(hd, 'DripHand', -0.35, -1.05, -0.3, 0.55);
    X(hd, 'DripHand', -0.35, -1.4, -0.3);
  }
  {
    const ua = P.RightUpperArm, la = P.RightLowerArm, hd = P.RightHand;
    B(ua, 'Arm', 'WetSkin', 1.25, 3.0, 1.25);
    E(ua, 'ArmLump', 'WetSkin', 0.75, 0.9, 0.7, 0.1, 0.9, 0.1);
    B(ua, 'Tendon', 'WetSkinDark', 0.18, 2.4, 0.18, 0.45, -0.1, -0.62);
    rod(ua, 'ArmVein', 'Vein', 0.07, [0.6, 1.0, -0.4], [0.5, -1.2, -0.63]);
    B(la, 'Arm', 'WetSkin', 1.05, 3.2, 1.05);
    B(la, 'Bone', 'Bone', 0.16, 2.3, 0.16, -0.5, 0, -0.45);
    // an IV cannula taped in the forearm, its tube torn off short
    B(la, 'CannulaTape', 'Hivis', 0.8, 0.45, 0.08, 0, 0.3, -0.55);
    C(la, 'Cannula', 'Chrome', 0.13, 0.32, 0, 0.3, -0.7, Math.PI / 2, 0, 0);
    hose(la, 'IVTube', 'Tube', 0.11, [[0, 0.3, -0.82], [0.25, 0.9, -1.05], [0.55, 1.15, -0.85]], null);
    drip(la, 'DripIV', 0.55, 1.0, -0.85, 0.4);
    X(la, 'DripIV', 0.55, 0.65, -0.85);
    // a long thin hand, blunt fingers (no claws)
    B(hd, 'Palm', 'WetSkin', 1.0, 0.8, 0.75, 0, 0.25, 0);
    [-0.33, -0.11, 0.11, 0.33].forEach((x, i) => B(hd, 'Finger' + i, 'WetSkin', 0.18, 0.95, 0.22, x, -0.55, -0.05 + Math.abs(x) * 0.25, 0.15, 0, 0));
    [-0.33, -0.11, 0.11, 0.33].forEach((x, i) => B(hd, 'Knuckle' + i, 'WetSkinDark', 0.22, 0.12, 0.26, x, -0.1, -0.05 + Math.abs(x) * 0.25));
    B(hd, 'Thumb', 'WetSkin', 0.2, 0.6, 0.24, -0.6, -0.05, -0.25, 0, 0, 0.4);
  }

  // ---------------------------------------------------------------- Legs: thick, wet, a tube trailing off the left calf
  for (const s of [-1, 1]) {
    const n = N(s);
    const ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'WetSkin', 1.85, 2.4, 1.85);
    E(ul, 'ThighLump', 'WetSkin', 0.85, 1.0, 0.75, -s * 0.35, 0.25, -0.5);
    
    B(ul, 'ThighFold', 'WetSkinDark', 1.9, 0.14, 1.9, 0, -0.85, 0);
    rod(ul, 'LegVein', 'Vein', 0.07, [s * 0.55, 0.9, -0.95], [s * 0.25, -0.9, -0.95]);
    B(ll, 'Shin', 'WetSkinDark', 1.4, 2.6, 1.4);
    B(ll, 'Ankle', 'WetSkinDark', 1.25, 0.5, 1.25, 0, -1.2, 0);
    B(ll, 'ShinBone', 'Bone', 0.24, 1.9, 0.14, 0, 0.1, -0.76);
    E(ll, 'Calf', 'WetSkinDark', 0.68, 0.85, 0.42, 0, 0.45, 0.62);
    E(ll, 'Knee', 'WetSkin', 0.75, 0.55, 0.6, 0, 1.15, -0.35);
    if (s < 0) {
      B(ll, 'TubeClamp', 'Chrome', 1.55, 0.28, 1.55, 0, 0.6, 0);
      hose(ll, 'LegTube', 'Tube', 0.15, [[0.45, 0.6, 0.75], [0.7, 0.0, 1.0], [0.6, -0.7, 1.15]], 'Rubber', 0.4);
      X(ll, 'GasLeg', 0.6, -0.7, 1.15);
    } else {
      E(ll, 'LegGrowth', 'Growth', 0.42, 0.55, 0.42, 0.7, 0.4, 0.2);
      B(ll, 'LegInner', 'Inner', 0.6, 0.9, 0.3, 0.2, -0.2, -0.72);
      E(ll, 'LegBlister', 'Membrane', 0.38, 0.5, 0.18, 0.2, -0.2, -0.76);
    }
    B(f, 'Foot', 'WetSkinDark', 1.6, 0.62, 2.4, 0, 0.0, -0.05);
    B(f, 'Heel', 'WetSkinDark', 1.2, 0.5, 0.4, 0, 0.0, 1.1);
    [-0.5, 0, 0.5].forEach((x, i) => B(f, 'Toe' + i, 'WetSkin', 0.42, 0.42, 0.5, x, -0.1, -1.4));
  }
  return root;
}

export const KIT = { OvergrownBoss };
