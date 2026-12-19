// Outbreak — Map 3 (The Lab) boss 2: THE CONTAINMENT CHIEF (round 10, comes out of the Rod Bay, drops the Reactor Rod).
// ~12.4 studs to the hood, the beacon whip to ~14.6. The head of containment in his sealed COMMAND SUIT: a round,
// inflated hazard-yellow body (barrel chest, puffed limbs), a big domed hood with a wide cracked faceplate, the air-pack
// hump on his back carrying the amber CONTAINMENT BEACON + a radio whip (his call = the siren), black command chevrons,
// a long CATTLE PROD in his right fist (his weapon: arcs leap off its prongs) and a radio handset on a coiled cord in the
// left. Under the suit he is a corpse: a torn side with ribs, the rotted face through the faceplate.
// Weak spot: the suit's command unit on the chest (ONE glowing `Core`, amber Hazard glow; echoes = beacon + eyes).
// Box/Cylinder/Sphere only (ellipsoids = scaled spheres); 15 R15 groups (local) + one root-space `Prod` group
// (game: a Motor6D on the RightHand). Brief: brief-chief.md.
import { labTools, rig, N, bakeFn, rodFn, hoseFn } from './lab-base.js';

function ContainmentChiefBoss(THREE) {
  const T = labTools(THREE, { Skin: 0x6b7262, SkinDark: 0x434a3d, Glove: 0x2e3a2c, Rubber: 0x262826, Visor: 0x22302c,
    HazYellow: 0xd9a619, HazDark: 0x8d6d1e, Tape: 0x1f1f1e, Chrome: 0x9da2a4 }),
    { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0xff9410); T.M('Eye').emissiveIntensity = 1.2; T.M('Eye').color.setHex(0xffd38a);
  const v = T.M('Visor'); v.emissive.setHex(0x000000); v.emissiveIntensity = 0; v.opacity = 0.45;
  const PI2 = Math.PI / 2;
  // an ellipsoid (scaled sphere) and an elliptic cylinder
  const E = (g, n, m, sx, sy, sz, x, y, z, rx = 0, ry = 0, rz = 0) => { const o = S(g, n, m, 1, x, y, z); o.rotation.set(rx, ry, rz); o.scale.set(sx, sy, sz); return o; };
  const EC = (g, n, m, sx, h, sz, x, y, z, rx = 0, ry = 0, rz = 0) => { const o = C(g, n, m, 1, h, x, y, z, rx, ry, rz); o.scale.set(sx, 1, sz); return o; };
  const D = {
    head: [2.6, 2.6, 2.6], ut: [5.4, 3.8, 3.6], lt: [3.6, 1.2, 3.0], ua: [1.9, 2.8, 1.9], la: [1.8, 2.9, 1.8],
    hand: [1.6, 1.4, 1.3], ul: [1.9, 2.4, 1.9], ll: [1.7, 2.5, 1.7], foot: [1.7, 0.8, 2.5], legX: 1.15, armA: 0.24, neck: -0.05, headZ: -0.45,
  };
  const { root, P } = rig(T, 'ContainmentChiefBoss', D);
  const bake = bakeFn(T, root), rod = rodFn(T), hose = hoseFn(T);

  // ---------------------------------------------------------------- Head: domed hood, wide faceplate (cracked open)
  const h = P.Head;
  E(h, 'HoodDome', 'HazYellow', 1.18, 1.22, 1.16, 0, 0.12, 0.08);
  E(h, 'HoodCrown', 'HazYellow', 0.95, 0.35, 0.95, 0, 1.18, 0.08);
  B(h, 'HoodChevronL', 'Tape', 0.16, 0.9, 0.08, -0.32, 0.78, -0.74, -0.55, 0, 0.55);
  B(h, 'HoodChevronR', 'Tape', 0.16, 0.9, 0.08, 0.32, 0.78, -0.74, -0.55, 0, -0.55);
  B(h, 'HoodStripe', 'Tape', 0.3, 0.08, 2.1, 0, 1.28, 0.1);
  // faceplate: three panes in a curve, a frame round it; the left pane is smashed through
  B(h, 'FaceFrameTop', 'Rubber', 1.9, 0.14, 0.22, 0, 0.62, -1.05, -0.12, 0, 0);
  B(h, 'FaceFrameLow', 'Rubber', 1.8, 0.16, 0.22, 0, -0.68, -1.0, 0.1, 0, 0);
  B(h, 'FacePlate', 'Visor', 1.0, 1.25, 0.07, 0.05, -0.02, -1.12);
  B(h, 'FacePlateR', 'Visor', 0.55, 1.2, 0.07, 0.75, -0.02, -0.96, 0, -0.55, 0);
  B(h, 'FacePlateShard', 'Visor', 0.32, 0.5, 0.07, -0.68, 0.3, -0.98, 0, 0.55, 0.3);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'FaceFrameSide', 'Rubber', 0.16, 1.35, 0.2, s * 1.0, -0.02, -0.82, 0, s * 0.6, 0);
    C(h, n + 'Valve', 'Chrome', 0.24, 0.3, s * 1.12, -0.25, 0.15, 0, 0, PI2);
    C(h, n + 'ValveCap', 'SteelDark', 0.16, 0.12, s * 1.3, -0.25, 0.15, 0, 0, PI2);
  }
  B(h, 'FaceCrackA', 'Chrome', 0.5, 0.06, 0.06, -0.2, 0.25, -1.17, 0, 0, 0.6);
  B(h, 'FaceCrackB', 'Chrome', 0.4, 0.06, 0.06, 0.35, -0.35, -1.17, 0, 0, -0.4);
  // the face behind it: grey-green, sunken, jaw dropped, teeth (no nose); fogged breath stain on the glass
  B(h, 'Face', 'SkinDark', 1.35, 1.2, 0.3, 0, -0.05, -0.8);
  B(h, 'Brow', 'Skin', 1.1, 0.2, 0.16, 0, 0.32, -0.95);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'EyeSocket', 'Stitch', 0.32, 0.22, 0.06, s * 0.3, 0.16, -0.96);
    S(h, n + 'Eye', 'Eye', 0.075, s * 0.3, 0.16, -0.99);
  }
  B(h, 'Jaw', 'Skin', 0.95, 0.4, 0.6, 0, -0.5, -0.72, 0.2, 0, 0);
  B(h, 'Mouth', 'Stitch', 0.6, 0.18, 0.06, 0, -0.32, -0.98);
  B(h, 'Teeth', 'Teeth', 0.52, 0.09, 0.07, 0, -0.25, -1.0);
  B(h, 'RotCheek', 'Growth', 0.3, 0.3, 0.06, -0.48, -0.25, -0.97);
  B(h, 'BreathFog', 'Chrome', 0.6, 0.25, 0.06, 0.1, -0.5, -1.15);
  // hood neck seal ring + headset bump (the hood fills the shoulders' gap: no neck shows)
  EC(h, 'NeckSeal', 'Rubber', 1.1, 0.4, 1.05, 0, -1.05, 0.05);
  E(h, 'HoodSkirt', 'HazYellow', 1.35, 0.45, 1.3, 0, -0.9, 0.15);
  B(h, 'HeadsetBox', 'Polymer', 0.3, 0.5, 0.5, 1.1, 0.35, 0.45);

  // the whole hood x1.18 (designed at 2.2, the D box is 2.6: a big dome over the shoulders)
  for (const c of h.children) { c.position.multiplyScalar(1.18); c.scale.multiplyScalar(1.18); }

  // ---------------------------------------------------------------- UpperTorso: inflated barrel, air-pack hump, beacon
  const u = P.UpperTorso;
  EC(u, 'SuitBarrel', 'HazYellow', 2.55, 3.2, 1.72, 0, -0.15, 0);
  E(u, 'SuitShoulders', 'HazYellow', 2.75, 1.05, 1.75, 0, 1.4, 0);
  E(u, 'SuitBelly', 'HazYellow', 2.45, 0.9, 1.68, 0, -1.6, -0.02);
  E(u, 'PackHump', 'HazYellow', 1.8, 1.5, 0.75, 0, 0.35, 1.45);
  E(u, 'PackHumpGrime', 'HazDark', 1.5, 0.8, 0.6, 0.2, -0.75, 1.9);
  // the pack frame proud of the hump: two tank ends + straps (the tanks are inside the suit)
  for (const s of [-1, 1]) {
    const n = N(s);
    // two air tanks on an outside frame (Level B pack): the back silhouette's second block
    C(u, n + 'Tank', 'Chrome', 0.48, 2.9, s * 0.6, 0.05, 2.45);
    C(u, n + 'TankBandA', 'SteelDark', 0.5, 0.14, s * 0.6, 0.9, 2.45);
    C(u, n + 'TankBandB', 'SteelDark', 0.5, 0.14, s * 0.6, -0.8, 2.45);
    S(u, n + 'TankDome', 'Chrome', 0.48, s * 0.6, 1.5, 2.45);
    C(u, n + 'TankValve', 'SteelDark', 0.16, 0.35, s * 0.6, -1.55, 2.45);
    B(u, n + 'TankLabel', 'HazYellow', 0.06, 0.8, 0.5, s * 1.08, 0.1, 2.45);
    B(u, n + 'PackRail', 'SteelDark', 0.14, 3.4, 0.14, s * 1.05, 0.05, 2.0);
    B(u, n + 'PackStrap', 'Tape', 0.32, 3.2, 0.1, s * 1.25, 0.15, 2.36, 0.12, 0, 0);
    // command chevrons on the chest
    B(u, n + 'Chevron', 'Tape', 0.3, 1.5, 0.08, s * 0.85, 0.75, -1.76, -0.08, 0, s * 0.62);
    B(u, n + 'ChevronLow', 'Tape', 0.3, 1.5, 0.08, s * 0.85, 0.2, -1.78, -0.04, 0, s * 0.62);
    // shoulder seams + armpit folds
    B(u, n + 'ShoulderSeam', 'HazDark', 0.08, 0.08, 3.2, s * 2.35, 1.3, 0);
    E(u, n + 'ArmpitFold', 'HazDark', 0.2, 0.7, 1.0, s * 2.3, -0.2, 0);
  }
  B(u, 'PackFrameTop', 'SteelDark', 2.3, 0.22, 0.9, 0, 1.75, 2.2);
  B(u, 'PackFrameLow', 'SteelDark', 2.3, 0.2, 0.7, 0, -1.6, 2.2);
  // the amber CONTAINMENT BEACON on the pack top (an echo of the core), a cage, and the radio whip
  C(u, 'BeaconPost', 'SteelDark', 0.16, 0.5, 0.55, 2.05, 2.2);
  C(u, 'BeaconBase', 'SteelDark', 0.55, 0.3, 0.55, 2.35, 2.2);
  C(u, 'BeaconCollar', 'Chrome', 0.5, 0.12, 0.55, 2.55, 2.2);
  S(u, 'BeaconDome', 'Hazard', 0.46, 0.55, 2.85, 2.2);
  for (let i = 0; i < 4; i++) {
    const a = i * PI2 + Math.PI / 4;
    B(u, 'BeaconCage' + i, 'SteelDark', 0.08, 0.75, 0.08, 0.55 + Math.cos(a) * 0.52, 2.9, 2.2 + Math.sin(a) * 0.52);
  }
  S(u, 'BeaconCap', 'SteelDark', 0.22, 0.55, 3.3, 2.2);
  C(u, 'WhipBase', 'Polymer', 0.14, 0.4, -0.6, 2.05, 2.2);
  rod(u, 'Whip', 'Polymer', 0.035, [-0.6, 2.25, 2.2], [-0.85, 4.8, 2.55]);
  S(u, 'WhipTip', 'Polymer', 0.08, -0.85, 4.82, 2.55);
  // air hose: pack -> over the right shoulder -> the hood's valve (ribbed)
  hose(u, 'AirHose', 'HazDark', 0.16, [[1.0, 1.3, 1.95], [1.65, 2.0, 1.0], [1.55, 2.15, -0.1], [1.15, 2.05, -0.65]], 'Rubber', 0.4);
  // the command unit = the Core: amber lens in a steel housing with dials, under a cracked cover
  const cx = -0.15, cy = 0.55;
  B(u, 'CommandUnit', 'SteelDark', 1.35, 1.15, 0.4, cx, cy - 0.85, -1.78);
  B(u, 'CommandUnitRim', 'Chrome', 1.4, 0.1, 0.42, cx, cy - 0.28, -1.78);
  S(u, 'CoreSac', 'Polymer', 0.48, cx, cy - 0.75, -1.72);
  C(u, 'CoreBezel', 'Chrome', 0.5, 0.12, cx, cy - 0.75, -2.0, PI2, 0, 0);
  S(u, 'Core', 'Hazard', 0.42, cx, cy - 0.75, -2.04);
  C(u, 'DialA', 'Polymer', 0.14, 0.1, cx - 0.48, cy - 1.22, -2.0, PI2, 0, 0);
  C(u, 'DialB', 'Polymer', 0.14, 0.1, cx + 0.48, cy - 1.22, -2.0, PI2, 0, 0);
  B(u, 'DialNeedle', 'Chrome', 0.06, 0.14, 0.06, cx + 0.5, cy - 1.18, -2.06, 0, 0, 0.5);
  B(u, 'RankPlate', 'Chrome', 1.1, 0.3, 0.07, 0.15, cy + 0.95, -1.74);
  B(u, 'RankPlateText', 'Tape', 0.85, 0.12, 0.07, 0.15, cy + 0.95, -1.77);
  // the torn side: the suit ripped open over the left ribs, flaps hanging, duct-tape patches elsewhere
  B(u, 'RipSkinTear', 'SkinDark', 1.0, 1.4, 0.1, -1.9, -0.75, -1.05, 0, 0.55, 0);
  [0, 1, 2].forEach((i) => B(u, 'Rib' + i, 'Bone', 0.85, 0.1, 0.1, -1.92, -0.35 - i * 0.32, -1.12, 0, 0.55, -0.1));
  B(u, 'RipFlapA', 'HazYellow', 0.5, 0.75, 0.08, -1.45, -1.55, -1.42, 0.1, 0.55, 0.35);
  B(u, 'RipFlapB', 'HazDark', 0.35, 0.5, 0.08, -2.25, -0.05, -0.62, 0, 0.55, -0.4);
  B(u, 'PatchA', 'Chrome', 0.75, 0.24, 0.07, 1.55, -1.15, -1.48, 0, -0.55, 0.6);
  B(u, 'PatchB', 'Chrome', 0.75, 0.24, 0.07, 1.55, -1.15, -1.49, 0, -0.55, -0.6);
  // the suit's zip flap down the front (taped over) + its teeth
  B(u, 'ZipFlap', 'HazDark', 0.42, 2.0, 0.08, 1.05, -0.6, -1.68, 0, -0.3, 0);
  B(u, 'ZipTeeth', 'Chrome', 0.08, 1.9, 0.06, 0.88, -0.6, -1.74, 0, -0.3, 0);
  [0, 1, 2].forEach((i) => B(u, 'ZipTape' + i, 'Tape', 0.6, 0.18, 0.07, 1.05, -0.05 - i * 0.55, -1.72, 0, -0.3, 0.15));
  B(u, 'GrimeFront', 'HazDark', 1.6, 0.5, 0.06, 0.6, -1.7, -1.7);
  // coiled radio cord from the chest down to the left hand's handset (only the torso part here)
  [0, 1, 2, 3].forEach((i) => C(u, 'CordCoil' + i, 'Tape', 0.12, 0.08, -1.55 - i * 0.12, 0.3 - i * 0.28, -1.6, 0, 0, PI2));

  // ---------------------------------------------------------------- LowerTorso: inflated hips, utility belt
  const l = P.LowerTorso;
  E(l, 'SuitHips', 'HazYellow', 1.95, 0.75, 1.55);
  B(l, 'Belt', 'Tape', 3.8, 0.38, 3.15, 0, 0.3, 0);
  B(l, 'BeltBuckle', 'Chrome', 0.5, 0.34, 0.1, 0, 0.3, -1.62);
  B(l, 'SamplePouch', 'Polymer', 0.6, 0.55, 0.45, -0.9, 0.0, -1.55);
  B(l, 'SampleVialA', 'Glass', 0.14, 0.4, 0.14, -0.75, 0.35, -1.55);
  B(l, 'SampleVialB', 'Glass', 0.14, 0.35, 0.14, -1.0, 0.32, -1.55);
  B(l, 'ProdHolster', 'Tape', 0.5, 0.7, 0.4, 1.7, 0.0, -0.4);
  B(l, 'DosimeterClip', 'HazDark', 0.4, 0.5, 0.12, 0.95, 0.15, -1.62);
  S(l, 'DosimeterWindow', 'Polymer', 0.12, 0.95, 0.2, -1.69);
  E(l, 'CrotchFold', 'HazDark', 0.6, 0.35, 0.4, 0, -0.55, -1.2);

  // ---------------------------------------------------------------- Arms: puffed sleeves, taped wrists, rubber gloves
  for (const s of [-1, 1]) {
    const n = N(s);
    const ua = P[n + 'UpperArm'];
    E(ua, 'SleevePuff', 'HazYellow', 0.95, 1.45, 0.95, 0, 0, 0);
    B(ua, 'ArmBandA', 'Tape', 1.88, 0.22, 1.88, 0, 0.3, 0);
    B(ua, 'ArmBandB', 'Tape', 1.88, 0.22, 1.88, 0, -0.1, 0);
    E(ua, 'ElbowFold', 'HazDark', 0.8, 0.3, 0.8, 0, -1.2, 0.1);
    E(ua, 'SleeveFoldA', 'HazDark', 0.93, 0.1, 0.93, 0, -0.65, 0);
    if (s < 0) B(ua, 'SleevePatch', 'Chrome', 0.6, 0.6, 0.07, -0.45, -0.5, -0.82, 0, -0.4, 0.4);
    const la = P[n + 'LowerArm'];
    E(la, 'ForearmPuff', 'HazYellow', 0.88, 1.45, 0.88, 0, 0.05, 0);
    E(la, 'ForearmCrease', 'HazDark', 0.86, 0.12, 0.86, 0, 0.55, 0);
    E(la, 'ForearmCreaseB', 'HazDark', 0.86, 0.1, 0.86, 0, -0.2, 0);
    B(la, 'GauntletStrap', 'Tape', 1.7, 0.16, 1.7, 0, -1.45, 0);
    EC(la, 'WristTape', 'Tape', 0.82, 0.55, 0.82, 0, -1.15, 0);
    EC(la, 'GloveGauntlet', 'Glove', 0.78, 0.6, 0.78, 0, -1.25, 0);
    if (s > 0) { // right forearm torn: rot under the yellow
      B(la, 'ForearmTear', 'SkinDark', 0.55, 0.8, 0.07, 0.2, -0.15, -0.85, 0, -0.3, 0);
      B(la, 'ForearmFlap', 'HazYellow', 0.35, 0.45, 0.07, 0.4, -0.7, -0.82, 0.2, -0.3, 0.4);
    }
    const hd = P[n + 'Hand'];
    B(hd, 'Palm', 'Glove', 1.25, 0.7, 1.05, 0, 0.3, 0.05);
  }
  // left fist: a radio handset on its coiled cord
  bake(P.LeftHand, [0, -0.2, -0.05], [0.2, 0, 0], (k) => {
    B(k, 'Fist', 'Glove', 1.1, 0.75, 1.05, 0, 0, 0);
    [-0.3, -0.1, 0.1, 0.3].forEach((y, i) => B(k, 'Finger' + i, 'Glove', 0.95, 0.2, 0.24, 0.05, y, -0.55));
    B(k, 'Thumb', 'Glove', 0.32, 0.65, 0.34, 0.58, 0.05, -0.2);
    B(k, 'Handset', 'Polymer', 0.55, 1.1, 0.4, 0.0, -0.4, -0.65);
    B(k, 'HandsetGrille', 'Tape', 0.45, 0.4, 0.06, 0.0, -0.65, -0.86);
    B(k, 'HandsetKey', 'HazYellow', 0.14, 0.3, 0.1, -0.3, -0.25, -0.65);
    [0, 1, 2].forEach((i) => C(k, 'HandsetCoil' + i, 'Tape', 0.11, 0.08, 0.0, 0.25 + i * 0.13, -0.6, 0, 0, 0));
  });
  // right fist round the prod's handle; the PROD itself is its own group (game: on a Motor6D off the RightHand)
  const rh = P.RightHand, grip = [0, -0.2, -0.05], prodRot = [1.05, 0, -0.1];
  bake(rh, grip, prodRot, (k) => {
    B(k, 'Fist', 'Glove', 1.15, 0.8, 1.1, 0, 0, 0);
    [-0.3, -0.1, 0.1, 0.3].forEach((y, i) => B(k, 'Finger' + i, 'Glove', 1.0, 0.2, 0.25, 0.05, y, -0.58));
    B(k, 'Thumb', 'Glove', 0.34, 0.7, 0.36, -0.6, 0.05, -0.2);
  });
  const pr = T.G(root, 'Prod');
  bake(rh, grip, prodRot, (k) => {
    // handle: a yellow battery grip with a trigger + a fat butt cap behind the fist
    C(k, 'ProdHandle', 'HazYellow', 0.26, 1.3, 0, 0.05, 0);
    C(k, 'ProdButt', 'Polymer', 0.32, 0.4, 0, 0.85, 0);
    B(k, 'ProdTrigger', 'Polymer', 0.14, 0.35, 0.22, 0, -0.1, -0.33);
    C(k, 'ProdCollar', 'Chrome', 0.3, 0.16, 0, -0.68, 0);
    // fibreglass shaft with wraps, then the electrode head
    C(k, 'ProdShaft', 'Cable', 0.18, 3.4, 0, -2.45, 0);
    [-1.3, -2.1, -2.9, -3.6].forEach((y, i) => C(k, 'ProdWrap' + i, i % 2 ? 'HazYellow' : 'Tape', 0.215, 0.14, 0, y, 0));
    C(k, 'ProdHeadCollar', 'SteelDark', 0.24, 0.3, 0, -4.25, 0);
    C(k, 'ProdHead', 'Polymer', 0.2, 0.35, 0, -4.55, 0);
    for (const s of [-1, 1]) {
      B(k, N(s) + 'ProdProng', 'Chrome', 0.08, 0.6, 0.08, s * 0.14, -4.95, 0, 0, 0, -s * 0.12);
      S(k, N(s) + 'ProdProngTip', 'Chrome', 0.07, s * 0.18, -5.25, 0);
    }
    B(k, 'ProdSpring', 'Chrome', 0.06, 0.4, 0.06, 0, -4.9, 0.0);
    B(k, 'ProdScorch', 'Tape', 0.06, 0.4, 0.2, 0.15, -4.55, 0);
    X(k, 'ProdGrip', 0, 0, 0);
    X(k, 'ProdTip', 0, -5.3, 0);
  });
  root.updateMatrixWorld(true);
  for (const c of [...rh.children]) if (/^Prod/.test(c.name)) pr.attach(c);

  // ---------------------------------------------------------------- Legs: puffed trousers into taped black boots
  for (const s of [-1, 1]) {
    const n = N(s);
    const ul = P[n + 'UpperLeg'];
    E(ul, 'ThighPuff', 'HazYellow', 0.98, 1.3, 0.98, 0, 0.05, 0);
    E(ul, 'ThighFold', 'HazDark', 0.96, 0.12, 0.96, 0, -0.55, 0);
    E(ul, 'ThighFoldB', 'HazDark', 0.97, 0.1, 0.97, 0, 0.45, 0);
    B(ul, 'ThighPocket', 'HazDark', 0.12, 0.8, 0.8, s * 0.95, -0.1, 0);
    const ll = P[n + 'LowerLeg'];
    E(ll, 'ShinPuff', 'HazYellow', 0.88, 1.1, 0.88, 0, 0.35, 0);
    E(ll, 'KneeFold', 'HazDark', 0.85, 0.35, 0.6, 0, 1.0, -0.4);
    EC(ll, 'BootShaft', 'Rubber', 0.82, 1.2, 0.82, 0, -0.65, 0);
    EC(ll, 'BootTape', 'Tape', 0.85, 0.3, 0.85, 0, 0.0, 0);
    B(ll, 'BootTapeEnd', 'Tape', 0.3, 0.45, 0.08, s * 0.3, -0.2, -0.84, 0, 0, 0.3);
    if (s < 0) { // left shin ripped: the leg under it
      B(ll, 'ShinTear', 'SkinDark', 0.6, 0.6, 0.07, -0.1, 0.65, -0.86);
      B(ll, 'ShinBone', 'Bone', 0.14, 0.55, 0.08, -0.05, 0.65, -0.9);
    }
    const f = P[n + 'Foot'];
    B(f, 'Boot', 'Rubber', 1.6, 0.65, 2.4, 0, 0.05, 0);
    B(f, 'Sole', 'Polymer', 1.7, 0.18, 2.55, 0, -0.32, 0);
    E(f, 'ToeCap', 'Rubber', 0.8, 0.38, 0.55, 0, 0.0, -1.05);
    B(f, 'Tread', 'Tape', 1.5, 0.08, 0.4, 0, -0.4, -0.7);
  }
  return root;
}

export const KIT = { ContainmentChiefBoss };
