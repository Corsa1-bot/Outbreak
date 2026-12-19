// Outbreak — Map 3 (The Lab) boss 2: THE CONTAINMENT CHIEF (round 10, comes out of the Rod Bay, drops the Reactor Rod).
// v2 (user 2026-12-19: v1 "so bad ... goes against every boss we've made": a clean toy-yellow balloon suit with a TV
// face). Now the Map 2 build: an INFECTED containment commander, top-heavy and hunched like the Orderly / Warden (huge
// chest + shoulders, long heavy arms, big fists, legs thinner, small hooded head low and forward). His hazmat suit is
// muted dirty amber gone olive with grime, rust and old stains, TORN open over the left ribs (grey-green body, ribs,
// growth pushing out) and on the right forearm; ragged flaps and tape patches everywhere. The hood's visor is SMASHED:
// the left half gone, his rotted face out through the hole (sunken, lipless, teeth, amber pin eyes, no nose).
// Back: the air pack (two tanks, frame), the amber CONTAINMENT BEACON on a cage (his siren), a snapped radio whip; the
// air hoses RUPTURED (one still to the hood's filter, the other torn off at the chest, frayed). The cattle PROD in his
// right fist (same names, grip and length as v1: Prod / ProdHead / ProdGrip / ProdTip). Weak spot: the command canister
// fused into his chest, flesh grown round it (ONE glowing `Core`, amber Hazard); echoes = beacon + eyes.
// Box/Cylinder/Sphere only; 15 R15 groups (local) + root-space `Prod` (game: a Motor6D on the RightHand).
import { labTools, rig, N, bakeFn, rodFn, hoseFn, beamFn } from './lab-base.js';

function ContainmentChiefBoss(THREE) {
  const T = labTools(THREE, { Skin: 0x6f7863, SkinDark: 0x4a5343, Glove: 0x3c4236, Rubber: 0x3b3c37, Visor: 0x22302c,
    HazYellow: 0x83733c, HazDark: 0x545033, Tape: 0x2e2d29, Chrome: 0x7a7f80, SteelDark: 0x3d4043, Growth: 0x66713f,
    WetSkinDark: 0x4d5946, Bone: 0xaea68a, Rust: 0x5f4630, Polymer: 0x34352f, HazHood: 0x77746a }),
    { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0xff9410); T.M('Eye').emissiveIntensity = 1.4; T.M('Eye').color.setHex(0xffd38a);
  const v = T.M('Visor'); v.emissive.setHex(0x000000); v.emissiveIntensity = 0; v.opacity = 0.45;
  const PI2 = Math.PI / 2;
  const E = (g, n, m, sx, sy, sz, x, y, z, rx = 0, ry = 0, rz = 0) => { const o = S(g, n, m, 1, x, y, z); o.rotation.set(rx, ry, rz); o.scale.set(sx, sy, sz); return o; };
  const D = {
    head: [2.1, 2.2, 2.1], ut: [5.6, 4.0, 3.4], lt: [3.5, 1.2, 2.7], ua: [1.8, 3.1, 1.8], la: [1.75, 3.2, 1.75],
    hand: [1.8, 1.5, 1.4], ul: [1.65, 2.5, 1.65], ll: [1.45, 2.7, 1.45], foot: [1.7, 0.75, 2.5], legX: 1.1, armA: 0.14, neck: -0.65, headZ: -1.0,
  };
  const { root, P } = rig(T, 'ContainmentChiefBoss', D);
  const bake = bakeFn(T, root), rod = rodFn(T), hose = hoseFn(T), beam = beamFn(T);

  // ---------------------------------------------------------------- Head: slumped hood, the visor smashed, his face out
  const h = P.Head;
  // the hood: a sagging sack (core box + bevel boxes on its top edges), the brow sagging down over the visor
  B(h, 'HoodShell', 'HazYellow', 1.95, 1.7, 1.9, 0, -0.05, 0.15);
  B(h, 'HoodTop', 'HazYellow', 1.45, 0.4, 1.55, 0.04, 0.88, 0.2, 0.05, 0, 0.06);
  for (const s of [-1, 1]) B(h, N(s) + 'HoodBevel', 'HazYellow', 0.5, 0.5, 1.6, s * 0.78, 0.68, 0.2, 0, 0, s * 0.78);
  B(h, 'HoodBevelBack', 'HazYellow', 1.6, 0.5, 0.5, 0.02, 0.68, 0.95, 0.78, 0, 0);
  B(h, 'HoodBrow', 'HazYellow', 1.75, 0.38, 0.55, 0, 0.72, -0.72, 0.45, 0, 0.05);
  B(h, 'HoodBrowFold', 'HazDark', 1.6, 0.1, 0.1, 0, 0.58, -0.98, 0.45, 0, 0.05);
  B(h, 'HoodBack', 'HazDark', 1.7, 1.2, 0.12, 0, -0.05, 1.11, 0.06, 0, 0);
  B(h, 'HoodStripe', 'Tape', 0.32, 0.1, 1.6, 0, 1.09, 0.2, 0.05, 0, 0.06);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'HoodFold', 'HazDark', 0.1, 1.2, 1.2, s * 0.99, -0.2, 0.3, 0.2, 0, s * 0.06);
    B(h, n + 'HoodChevron', 'Tape', 0.14, 0.62, 0.08, s * 0.32, 0.86, -0.55, -0.6, 0, s * 0.55);
  }
  // the hood torn down its right side: the skull under it, a flap of suit hanging off
  B(h, 'HoodTearSkull', 'SkinDark', 0.12, 0.75, 0.7, 0.99, 0.25, -0.15);
  B(h, 'HoodTearBone', 'Bone', 0.1, 0.22, 0.4, 1.02, 0.38, -0.2, 0.3, 0, 0);
  B(h, 'HoodFlap', 'HazYellow', 0.08, 0.6, 0.55, 1.08, -0.3, -0.3, 0.25, 0, 0.15);
  // the visor: a pale rubber frame (an eight-sided ring, the head's light contrast), only a shard + the right pane left
  const ring = 8, rx = 0.82, ry = 0.72, fy = -0.08, fz = -0.98;
  for (let i = 0; i < ring; i++) {
    const a0 = (i / ring) * Math.PI * 2 + Math.PI / ring, a1 = ((i + 1) / ring) * Math.PI * 2 + Math.PI / ring;
    const p0 = [Math.cos(a0) * rx, fy + Math.sin(a0) * ry], p1 = [Math.cos(a1) * rx, fy + Math.sin(a1) * ry];
    beam(h, 'VisorRing' + i, 'HazHood', 0.2, 0.26, [p0[0], p0[1], fz], [p1[0], p1[1], fz]);
    // grime + rust worked into the frame (a dull, used ring: the eyes + core stay the only bright spots)
    if (i % 3 !== 1) beam(h, 'VisorRingGrime' + i, i % 3 === 0 ? 'Rust' : 'HazDark', 0.08, 0.27, [p0[0] * 0.98, p0[1] - 0.04, fz - 0.005], [(p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2 - 0.04, fz - 0.005]);
  }
  B(h, 'FacePlateR', 'Visor', 0.5, 1.05, 0.05, 0.42, -0.1, -0.99, 0, -0.1, 0);
  B(h, 'FacePlateShard', 'Visor', 0.38, 0.3, 0.05, -0.42, 0.38, -0.99, 0, 0.1, 0.5);
  B(h, 'FacePlateShardLow', 'Visor', 0.3, 0.2, 0.05, -0.5, -0.58, -0.99, 0, 0.1, -0.6);
  B(h, 'FaceCrackA', 'Chrome', 0.45, 0.05, 0.05, 0.4, 0.15, -1.03, 0, -0.1, 0.7);
  B(h, 'FaceCrackB', 'Chrome', 0.38, 0.05, 0.05, 0.48, -0.38, -1.03, 0, -0.1, -0.5);
  // the face pushed out through the hole: grey-green, sunken, the jaw hanging past the frame, lipless teeth (no nose)
  B(h, 'Face', 'SkinDark', 1.3, 1.25, 0.45, 0, -0.1, -0.8);
  B(h, 'Brow', 'Skin', 1.15, 0.26, 0.3, 0, 0.28, -1.0, 0.15, 0, 0.04);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'EyeSocket', 'Stitch', 0.32, 0.24, 0.06, s * 0.29, 0.08, -1.04);
    S(h, n + 'Eye', 'Eye', 0.07, s * 0.29, 0.08, -1.07);
    B(h, n + 'Cheekbone', 'Skin', 0.26, 0.16, 0.2, s * 0.45, -0.12, -1.0);
    B(h, n + 'CheekHollow', 'WetSkinDark', 0.2, 0.36, 0.1, s * 0.47, -0.36, -0.98);
  }
  B(h, 'Jaw', 'Skin', 0.9, 0.42, 0.55, 0, -0.72, -0.86, 0.32, 0, 0.06);
  B(h, 'MouthGap', 'Stitch', 0.62, 0.24, 0.06, 0, -0.45, -1.07);
  B(h, 'TeethUpper', 'Teeth', 0.52, 0.09, 0.07, 0, -0.36, -1.09);
  B(h, 'TeethLower', 'Teeth', 0.42, 0.08, 0.07, 0.03, -0.6, -1.06, 0.3, 0, 0.06);
  B(h, 'CheekBurst', 'Growth', 0.34, 0.32, 0.12, -0.46, -0.38, -1.04, 0, 0, 0.3);
  S(h, 'CheekLump', 'Growth', 0.13, -0.56, -0.24, -1.08);
  B(h, 'ForeheadVein', 'Vein', 0.06, 0.32, 0.06, 0.2, 0.34, -1.16, 0, 0, 0.4);
  // respirator: the left filter still on, the right one torn off (a stub + a ragged hose end)
  C(h, 'LeftValve', 'Chrome', 0.26, 0.34, -1.1, -0.4, -0.3, 0, 0, PI2);
  C(h, 'LeftValveCap', 'SteelDark', 0.2, 0.12, -1.31, -0.4, -0.3, 0, 0, PI2);
  B(h, 'LeftValveBand', 'HazYellow', 0.08, 0.36, 0.36, -1.2, -0.4, -0.3);
  C(h, 'RightValve', 'SteelDark', 0.18, 0.2, 1.05, -0.45, -0.35, 0, 0, PI2);
  B(h, 'RightValveFray', 'Rubber', 0.12, 0.28, 0.12, 1.16, -0.62, -0.35, 0, 0, 0.4);
  // hood bib spilling onto the shoulders in folds, the hem ragged; growth bursting through at the right neck
  B(h, 'HoodBib', 'HazYellow', 2.3, 0.45, 2.2, 0, -0.98, 0.2);
  B(h, 'HoodBibFront', 'HazYellow', 1.9, 0.4, 0.4, 0, -1.02, -0.85, -0.35, 0, 0);
  B(h, 'HoodBibFold', 'HazDark', 2.34, 0.1, 2.24, 0, -0.82, 0.2, 0, 0, 0.04);
  [[-0.75, 0.12, 0.2], [0.3, -0.1, -0.15], [0.85, 0.08, 0.1]].forEach(([x, rz, rx2], i) =>
    B(h, 'HoodRag' + i, 'HazDark', 0.4, 0.3, 0.08, x, -1.28, -1.02, rx2, 0, rz));
  E(h, 'NeckGrowth', 'Growth', 0.34, 0.3, 0.32, 0.95, -0.95, -0.35, 0, 0, 0.5);
  S(h, 'NeckGrowthB', 'Growth', 0.16, 1.1, -0.72, -0.6);

  // ---------------------------------------------------------------- UpperTorso: the suit over a big chest, torn left side
  const u = P.UpperTorso;
  B(u, 'SuitChest', 'HazYellow', 5.0, 2.6, 3.2, 0, 0.55, 0.0, -0.05, 0, 0);
  B(u, 'SuitBelly', 'HazYellow', 4.3, 1.55, 2.95, 0, -1.2, -0.08);
  B(u, 'SuitTraps', 'HazYellow', 3.2, 0.95, 2.7, 0, 1.75, 0.3);
  for (const s of [-1, 1]) B(u, N(s) + 'TrapRise', 'HazYellow', 1.0, 0.8, 2.2, s * 1.35, 2.0, 0.2, 0, 0, -s * 0.35);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'SuitShoulder', 'HazYellow', 1.55, 1.3, 3.0, s * 2.25, 1.3, 0.1, 0, 0, -s * 0.18);
    B(u, n + 'ShoulderSeam', 'HazDark', 0.1, 0.1, 3.05, s * 2.9, 1.0, 0.1, 0, 0, -s * 0.18);
    B(u, n + 'ArmpitFold', 'HazDark', 0.22, 1.4, 2.2, s * 2.5, -0.3, 0.05);
    B(u, n + 'FlankFold', 'HazDark', 0.12, 1.6, 0.12, s * 2.1, -0.9, -1.55, 0, 0, s * 0.15);
    // pack harness straps over the shoulders and down the front
    B(u, n + 'Strap', 'Tape', 0.34, 3.4, 0.1, s * 1.35, 0.1, -1.68, 0.04, 0, s * 0.05);
    B(u, n + 'StrapTop', 'Tape', 0.34, 0.1, 3.0, s * 1.4, 1.98, 0.1);
    B(u, n + 'StrapBuckle', 'Chrome', 0.42, 0.22, 0.12, s * 1.33, -0.55, -1.74);
    B(u, n + 'BellyFold', 'HazDark', 1.3, 0.12, 0.12, s * 1.2, -1.5, -1.58, 0, 0, s * 0.12);
  }
  B(u, 'ChestBand', 'Tape', 3.0, 0.3, 0.1, 0, 0.75, -1.7);
  // the tear: suit ripped open over the left ribs; the body, ribs and growth pushing out, ragged flaps
  B(u, 'TearSkin', 'SkinDark', 1.55, 1.9, 0.14, -1.45, -0.35, -1.6, 0, 0.12, 0);
  [0, 1, 2, 3].forEach((i) => B(u, 'Rib' + i, 'Bone', 0.95 - i * 0.07, 0.12, 0.14, -1.42, 0.25 - i * 0.36, -1.69, 0, 0.12, 0.12 + i * 0.05));
  E(u, 'TearGrowth', 'Growth', 0.42, 0.36, 0.2, -1.85, -0.95, -1.72, 0, 0, 0.4);
  S(u, 'TearGrowthB', 'Growth', 0.18, -1.0, -1.05, -1.72);
  rod(u, 'TearVein', 'Vein', 0.06, [-0.85, 0.45, -1.7], [-1.95, -0.6, -1.7]);
  B(u, 'TearEdgeTop', 'HazDark', 1.6, 0.14, 0.12, -1.45, 0.62, -1.66, 0, 0.12, -0.1);
  B(u, 'TearEdgeIn', 'HazDark', 0.14, 1.9, 0.12, -0.68, -0.35, -1.68, 0, 0.12, 0.05);
  B(u, 'RipFlapA', 'HazYellow', 0.55, 0.8, 0.08, -0.95, -1.4, -1.72, 0.12, 0.1, 0.32);
  B(u, 'RipFlapB', 'HazDark', 0.4, 0.62, 0.08, -2.15, -1.32, -1.55, 0.1, 0.3, -0.38);
  B(u, 'RipFlapC', 'HazYellow', 0.35, 0.5, 0.08, -2.3, 0.45, -1.48, 0, 0.35, -0.5);
  // the command canister fused into the chest = the Core; flesh grown over its edges, bolts torn
  const cx = 0.6, cy = 0.05, cz = -1.75;
  C(u, 'CommandRing', 'SteelDark', 0.7, 0.3, cx, cy, cz, PI2, 0, 0);
  C(u, 'CommandRim', 'Chrome', 0.58, 0.32, cx, cy, cz - 0.02, PI2, 0, 0);
  S(u, 'CoreSac', 'Polymer', 0.5, cx, cy, cz + 0.12);
  S(u, 'Core', 'Hazard', 0.44, cx, cy, cz - 0.22);
  [[-0.62, 0.35, 0.5, 0.28], [0.65, -0.4, 0.42, 0.22], [-0.35, -0.62, 0.36, 0.2]].forEach(([dx, dy, sx, sy], i) =>
    E(u, 'CoreFlesh' + i, 'WetSkinDark', sx, sy, 0.2, cx + dx, cy + dy, cz - 0.05, 0, 0, dx * 0.6));
  for (let i = 0; i < 4; i++) {
    const a = i * PI2 + 0.5;
    B(u, 'CommandBolt' + i, 'Chrome', 0.12, 0.12, 0.1, cx + Math.cos(a) * 0.62, cy + Math.sin(a) * 0.62, cz - 0.17);
  }
  rod(u, 'CoreVeinA', 'Vein', 0.06, [cx + 0.4, cy + 0.45, cz - 0.08], [cx + 1.25, cy + 1.0, cz + 0.05]);
  rod(u, 'CoreVeinB', 'Vein', 0.06, [cx - 0.3, cy - 0.5, cz - 0.08], [cx - 0.55, cy - 1.3, cz + 0.12]);
  // command chevrons + the rank plate on the right chest, half scraped off
  B(u, 'Chevron', 'Tape', 0.28, 1.1, 0.08, 1.75, 1.15, -1.68, -0.06, 0, 0.6);
  B(u, 'ChevronLow', 'Tape', 0.28, 0.8, 0.08, 1.8, 0.62, -1.7, -0.04, 0, 0.6);
  B(u, 'RankPlate', 'Chrome', 0.85, 0.28, 0.07, -0.35, 1.25, -1.72, 0, 0, 0.06);
  B(u, 'RankPlateText', 'Tape', 0.6, 0.1, 0.07, -0.35, 1.25, -1.75, 0, 0, 0.06);
  // grime, rust and old stains; tape patches over smaller rips
  B(u, 'GrimeBelly', 'HazDark', 2.6, 0.55, 0.06, 0.4, -1.75, -1.56);
  B(u, 'StainChest', 'Rust', 0.8, 1.1, 0.06, 1.55, -0.65, -1.64, 0, 0, 0.2);
  B(u, 'StainShoulder', 'HazDark', 1.0, 0.7, 0.06, 2.0, 1.6, -1.45, 0, 0, -0.18);
  B(u, 'PatchA', 'Tape', 0.7, 0.22, 0.07, 0.95, -1.05, -1.64, 0, 0, 0.6);
  B(u, 'PatchB', 'Tape', 0.7, 0.22, 0.07, 0.95, -1.05, -1.65, 0, 0, -0.6);
  // the air pack: frame, two tanks (rust-stained), labels; the beacon on the frame top (his siren)
  B(u, 'PackPlate', 'SteelDark', 3.0, 3.4, 0.25, 0, 0.1, 1.75);
  B(u, 'PackFrameTop', 'SteelDark', 3.1, 0.24, 1.2, 0, 1.75, 2.2);
  B(u, 'PackFrameLow', 'SteelDark', 3.1, 0.22, 1.0, 0, -1.6, 2.2);
  for (const s of [-1, 1]) {
    const n = N(s);
    C(u, n + 'Tank', 'Chrome', 0.5, 2.9, s * 0.68, 0.05, 2.45);
    C(u, n + 'TankBandA', 'SteelDark', 0.53, 0.16, s * 0.68, 0.95, 2.45);
    C(u, n + 'TankBandB', 'SteelDark', 0.53, 0.16, s * 0.68, -0.85, 2.45);
    S(u, n + 'TankDome', 'Chrome', 0.5, s * 0.68, 1.5, 2.45);
    C(u, n + 'TankValve', 'SteelDark', 0.17, 0.36, s * 0.68, -1.55, 2.45);
    B(u, n + 'TankLabel', 'HazYellow', 0.08, 0.75, 0.55, s * 1.2, 0.1, 2.45);
    B(u, n + 'TankRust', 'Rust', 0.08, 0.5, 0.45, s * 1.2, -0.55, 2.42);
    B(u, n + 'TankGrime', 'HazDark', 0.9, 0.6, 0.3, s * 0.68, -1.0, 2.78);
    B(u, n + 'TankStreak', 'Rust', 0.12, 1.4, 0.2, s * 0.5, 0.4, 2.92);
    B(u, n + 'PackRail', 'SteelDark', 0.16, 3.5, 0.16, s * 1.42, 0.05, 2.05);
  }
  // the beacon is BOLTED to the pack: a mount plate on the frame top, two gussets down the pack plate, a clamp
  // collar round a thick post, its power cable run down into the frame (v2 read as a lamp sitting loose on him)
  B(u, 'BeaconMount', 'SteelDark', 1.0, 0.22, 1.05, 0.55, 1.92, 2.15);
  for (const s of [-1, 1]) {
    B(u, N(s) + 'BeaconGusset', 'SteelDark', 0.1, 0.75, 0.7, 0.55 + s * 0.42, 1.55, 2.0, -0.5, 0, 0);
    S(u, N(s) + 'BeaconBolt', 'Chrome', 0.07, 0.55 + s * 0.36, 2.04, 1.75);
  }
  C(u, 'BeaconPost', 'SteelDark', 0.24, 0.45, 0.55, 2.2, 2.2);
  C(u, 'BeaconClamp', 'Chrome', 0.32, 0.14, 0.55, 2.12, 2.2);
  C(u, 'BeaconBase', 'SteelDark', 0.58, 0.3, 0.55, 2.47, 2.2);
  C(u, 'BeaconCollar', 'HazDark', 0.52, 0.12, 0.55, 2.65, 2.2);
  S(u, 'BeaconDome', 'Hazard', 0.42, 0.55, 2.92, 2.2);
  for (let i = 0; i < 4; i++) {
    const a = i * PI2 + Math.PI / 4;
    B(u, 'BeaconCage' + i, 'SteelDark', 0.08, 0.72, 0.08, 0.55 + Math.cos(a) * 0.5, 2.97, 2.2 + Math.sin(a) * 0.5, 0, 0, i === 2 ? 0.35 : 0);
  }
  hose(u, 'BeaconCable', 'Rubber', 0.07, [[0.95, 2.45, 2.2], [1.25, 2.2, 2.3], [1.3, 1.95, 2.25]], 'SteelDark', 0.5);
  S(u, 'BeaconCap', 'SteelDark', 0.22, 0.55, 3.37, 2.2);
  C(u, 'WhipBase', 'Polymer', 0.14, 0.4, -0.65, 2.05, 2.2);
  rod(u, 'Whip', 'Polymer', 0.035, [-0.65, 2.25, 2.2], [-0.8, 3.5, 2.45]);
  rod(u, 'WhipSnap', 'Polymer', 0.035, [-0.8, 3.5, 2.45], [-1.35, 3.3, 2.75]);
  // air hoses: the left one intact to the hood filter, the right one RUPTURED at the chest (frayed, taped)
  hose(u, 'AirHoseL', 'HazDark', 0.17, [[-0.9, 1.5, 1.95], [-1.7, 2.1, 1.0], [-1.6, 2.2, -0.2], [-1.25, 2.1, -0.75]], 'Rubber', 0.4);
  hose(u, 'AirHoseR', 'HazDark', 0.17, [[0.9, 1.5, 1.95], [1.75, 2.05, 0.9], [1.95, 1.55, -0.6], [1.85, 0.9, -1.45]], 'Rubber', 0.4);
  C(u, 'AirHoseRTorn', 'Rubber', 0.2, 0.2, 1.85, 0.75, -1.5);
  [[0.1, 0.05], [-0.08, 0.1], [0.04, -0.1]].forEach(([x, z], i) => B(u, 'HoseFray' + i, 'Tape', 0.06, 0.3, 0.06, 1.85 + x, 0.5, -1.5 + z, 0, 0, x * 3));
  B(u, 'HoseTape', 'Tape', 0.42, 0.18, 0.42, 1.88, 1.45, -1.0, 0.4, 0, 0);

  // ---------------------------------------------------------------- LowerTorso: suit hips, belt, pouches, rags
  const l = P.LowerTorso;
  B(l, 'SuitHips', 'HazYellow', 3.35, 1.2, 2.6);
  B(l, 'Belt', 'Tape', 3.6, 0.42, 2.8, 0, 0.3, 0);
  B(l, 'BeltBuckle', 'Chrome', 0.5, 0.34, 0.1, 0, 0.3, -1.45);
  B(l, 'SamplePouch', 'Polymer', 0.65, 0.6, 0.45, -0.95, 0.0, -1.5);
  B(l, 'SampleVialA', 'Glass', 0.14, 0.4, 0.14, -0.8, 0.38, -1.5);
  B(l, 'SampleVialB', 'Glass', 0.14, 0.35, 0.14, -1.05, 0.35, -1.5);
  B(l, 'ProdHolster', 'Tape', 0.5, 0.75, 0.45, 1.72, 0.0, -0.35);
  B(l, 'DosimeterClip', 'HazDark', 0.4, 0.5, 0.12, 0.85, 0.12, -1.46);
  S(l, 'DosimeterWindow', 'Polymer', 0.12, 0.85, 0.18, -1.53);
  B(l, 'CrotchFold', 'HazDark', 1.0, 0.4, 0.5, 0, -0.45, -1.1);
  B(l, 'GrimeHips', 'HazDark', 2.6, 0.45, 0.06, 0, -0.38, -1.31);
  B(l, 'SuitRag0', 'HazDark', 0.5, 0.55, 0.08, 1.1, -0.62, -1.3, 0.1, 0, 0.2);
  B(l, 'SuitRag1', 'HazYellow', 0.4, 0.45, 0.08, -1.3, -0.6, -1.25, 0.1, 0, -0.25);
  B(l, 'PackRagBack', 'HazDark', 0.9, 0.5, 0.08, 0.3, -0.5, 1.33, -0.1, 0, 0.1);

  // ---------------------------------------------------------------- Arms: heavy suit sleeves, folds that twist, taped gloves
  for (const s of [-1, 1]) {
    const n = N(s);
    const ua = P[n + 'UpperArm'];
    B(ua, 'Sleeve', 'HazYellow', 1.7, 3.0, 1.7);
    B(ua, 'Deltoid', 'HazYellow', 1.85, 1.1, 1.85, s * 0.05, 1.0, 0.02, 0, 0, s * 0.1);
    B(ua, 'Bicep', 'HazYellow', 0.4, 1.4, 1.3, -s * 0.82, -0.1, -0.05);
    B(ua, 'SleeveFoldA', 'HazDark', 1.76, 0.12, 1.76, 0, -0.35, 0, 0.12, 0, s * 0.22);
    B(ua, 'SleeveFoldB', 'HazDark', 1.78, 0.1, 1.78, 0, -0.85, 0, -0.1, 0, -s * 0.18);
    B(ua, 'ElbowBunch', 'HazYellow', 1.82, 0.5, 1.82, 0, -1.32, 0.03, 0.08, 0, s * 0.06);
    B(ua, 'ArmBand', 'Tape', 1.88, 0.26, 1.88, 0, 0.72, 0, 0, 0, s * 0.1);
    B(ua, 'ArmBandTag', 'Hivis', 0.08, 0.45, 0.55, s * 0.95, 0.72, 0);
    B(ua, 'SleeveGrime', 'HazDark', 0.06, 1.1, 1.1, s * 0.87, -0.4, 0.1);
    const la = P[n + 'LowerArm'];
    B(la, 'Sleeve', 'HazYellow', 1.6, 2.3, 1.6, 0, 0.4, 0);
    B(la, 'ForearmSwell', 'HazYellow', 1.72, 0.9, 1.72, 0, -0.3, 0);
    B(la, 'SleeveFold', 'HazDark', 1.66, 0.1, 1.66, 0, 0.85, 0, 0.1, 0, s * 0.2);
    B(la, 'SleeveFoldB', 'HazDark', 1.76, 0.1, 1.76, 0, 0.05, 0, -0.12, 0, -s * 0.15);
    B(la, 'Cuff', 'Tape', 1.78, 0.4, 1.78, 0, -0.85, 0);
    B(la, 'Gauntlet', 'Glove', 1.55, 0.75, 1.55, 0, -1.25, 0);
    B(la, 'GauntletStrap', 'Tape', 1.6, 0.14, 1.6, 0, -1.22, 0, 0, 0, s * 0.1);
    if (s > 0) { // right forearm: suit torn open, the swollen arm under it
      B(la, 'ForearmTear', 'SkinDark', 0.85, 1.1, 0.1, 0.1, 0.25, -0.82, 0, 0, 0.1);
      rod(la, 'ForearmVein', 'Vein', 0.06, [0.25, 0.75, -0.88], [-0.05, -0.25, -0.88]);
      E(la, 'ForearmLump', 'Growth', 0.25, 0.22, 0.12, -0.15, 0.5, -0.88);
      B(la, 'ForearmFlap', 'HazYellow', 0.45, 0.55, 0.08, 0.45, -0.4, -0.88, 0.15, 0, 0.4);
    } else {
      B(la, 'SleevePatch', 'Tape', 0.6, 0.6, 0.07, -0.2, 0.35, -0.83, 0, 0, 0.3);
    }
  }
  // left fist: big taped glove, the glove split over the knuckles (grey fingers through it)
  bake(P.LeftHand, [0, -0.05, -0.05], [0.15, 0, 0], (k) => {
    B(k, 'Fist', 'Glove', 1.55, 1.1, 1.3, 0, 0.05, 0.05);
    B(k, 'Knuckles', 'Glove', 1.6, 0.42, 0.5, 0, -0.35, -0.5);
    [-0.54, -0.18, 0.18, 0.54].forEach((x, i) => B(k, 'Finger' + i, i === 1 ? 'SkinDark' : 'Glove', 0.33, 0.55, 0.42, x, -0.55, -0.45, 0.2, 0, 0));
    B(k, 'Thumb', 'Glove', 0.42, 0.75, 0.45, 0.8, -0.1, -0.35, 0, 0, -0.3);
    B(k, 'GloveSplit', 'SkinDark', 0.42, 0.26, 0.08, -0.18, -0.32, -0.77);
    B(k, 'KnuckleTape', 'Tape', 1.6, 0.2, 1.36, 0, 0.35, 0.05);
  });
  // right fist round the prod's handle (grip + angle as v1: the BossPose holds and prop_bench are tuned to it)
  const rh = P.RightHand, grip = [0, -0.2, -0.05], prodRot = [1.05, 0, -0.1];
  bake(rh, grip, prodRot, (k) => {
    B(k, 'Fist', 'Glove', 1.3, 0.85, 1.2, 0, 0, 0);
    [-0.33, -0.11, 0.11, 0.33].forEach((y, i) => B(k, 'Finger' + i, 'Glove', 1.1, 0.21, 0.27, 0.05, y, -0.62));
    B(k, 'Thumb', 'Glove', 0.38, 0.75, 0.4, -0.66, 0.05, -0.2);
    B(k, 'KnuckleTape', 'Tape', 1.32, 0.88, 0.2, 0, 0, -0.52);
  });
  const pr = T.G(root, 'Prod');
  bake(rh, grip, prodRot, (k) => {
    C(k, 'ProdHandle', 'HazYellow', 0.26, 1.3, 0, 0.05, 0);
    C(k, 'ProdButt', 'Polymer', 0.32, 0.4, 0, 0.85, 0);
    B(k, 'ProdTrigger', 'Polymer', 0.14, 0.35, 0.22, 0, -0.1, -0.33);
    C(k, 'ProdCollar', 'Chrome', 0.3, 0.16, 0, -0.68, 0);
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

  // ---------------------------------------------------------------- Legs: suit trousers bagging over heavy taped boots
  for (const s of [-1, 1]) {
    const n = N(s);
    const ul = P[n + 'UpperLeg'];
    B(ul, 'Trouser', 'HazYellow', 1.6, 2.45, 1.6);
    B(ul, 'Hip', 'HazYellow', 1.72, 0.8, 1.72, s * 0.04, 0.85, 0);
    B(ul, 'TrouserFold', 'HazDark', 1.66, 0.1, 1.66, 0, -0.35, 0, 0.1, 0, s * 0.2);
    B(ul, 'TrouserFoldB', 'HazDark', 1.66, 0.1, 1.66, 0, 0.25, 0, -0.08, 0, -s * 0.15);
    B(ul, 'ThighPocket', 'HazDark', 0.14, 0.85, 0.85, s * 0.84, -0.15, 0);
    B(ul, 'ThighGrime', 'HazDark', 1.0, 0.7, 0.06, -s * 0.1, -0.9, -0.82);
    const ll = P[n + 'LowerLeg'];
    B(ll, 'Trouser', 'HazYellow', 1.45, 1.2, 1.45, 0, 0.72, 0);
    B(ll, 'KneeBunch', 'HazYellow', 1.55, 0.42, 1.55, 0, 1.18, -0.02, 0.06, 0, s * 0.05);
    B(ll, 'KneePad', 'Rubber', 1.0, 0.8, 0.22, 0, 0.98, -0.8);
    B(ll, 'TrouserBag', 'HazYellow', 1.62, 0.4, 1.62, 0, 0.12, 0, 0, 0, -s * 0.06);
    B(ll, 'TrouserBagFold', 'HazDark', 1.64, 0.08, 1.64, 0, 0.3, 0, 0.1, 0, s * 0.15);
    B(ll, 'BootShaft', 'Rubber', 1.42, 1.35, 1.42, 0, -0.67, 0);
    B(ll, 'BootTape', 'Tape', 1.46, 0.26, 1.46, 0, -0.3, 0);
    B(ll, 'BootTapeEnd', 'Tape', 0.3, 0.42, 0.08, s * 0.35, -0.5, -0.74, 0, 0, 0.3);
    B(ll, 'BootGrime', 'HazDark', 1.44, 0.4, 1.44, 0, -1.1, 0);
    B(ll, 'ShinGrime', 'HazDark', 1.48, 0.7, 1.48, 0, 0.55, 0.02);
    if (s < 0) { // left shin ripped: grey skin and a bone ridge under the trouser
      B(ll, 'ShinTear', 'SkinDark', 0.62, 0.5, 0.08, -0.1, 0.7, -0.75);
      B(ll, 'ShinBone', 'Bone', 0.14, 0.45, 0.08, -0.05, 0.7, -0.8);
      B(ll, 'ShinFlap', 'HazYellow', 0.4, 0.4, 0.08, 0.25, 0.38, -0.77, 0.1, 0, 0.35);
    }
    const f = P[n + 'Foot'];
    B(f, 'Boot', 'Rubber', 1.6, 0.6, 2.35, 0, 0.05, 0);
    B(f, 'Sole', 'Polymer', 1.7, 0.18, 2.5, 0, -0.29, 0);
    B(f, 'ToeCap', 'Rubber', 1.5, 0.45, 0.6, 0, 0.0, -0.95);
    B(f, 'BootStrap', 'Tape', 1.64, 0.14, 0.5, 0, 0.3, -0.3);
    B(f, 'BootMud', 'HazDark', 1.64, 0.18, 2.4, 0, -0.14, 0.02);
  }
  return root;
}

export const KIT = { ContainmentChiefBoss };
