// Outbreak — Map 3 (The Lab) boss 4: THE DIRECTOR (round 20, the last boss before Subject Zero; drops the Keycard).
// v2 (user 2026-12-19: "do some work on round 20 boss aswell looks wise": v1 read flat and plain). Same idea, real depth.
// v3 (same day, second round: the coat read far too clean + bright next to the Warden, the sleeves blocky): the coat is
// stained grey-beige going to grime, scorched + torn at every hem, layered (coat > rubber apron > waistcoat > shirt),
// its corners bevelled, the sleeves octagonal + tapering into torn, scorched cuffs.
// the man who ran the lab and wired himself into it, now a GAUNT infected corpse: a skull face (sunken, cheeks torn to
// the teeth, cracked glasses, forehead staples), a thin corded neck with cables sunk into it, ribs standing out round the
// REACTOR IMPLANT bolted into his sternum (cold cyan, Subject Zero's colour). The long lab coat hangs off sharp shoulder
// bones with a high popped collar, torn and stained (rust-brown, grime, chemical burns; no blood), ragged sleeves and
// split ragged tails; a leather spine harness strapped over it; layers: coat > waistcoat > torn shirt > skin > ribs.
// The CABLE CROWN is bigger (seven thick cables fanning up from the spine plate, two more plugged into his skull).
// Props unchanged (names, grip, length): the reactor CABLE club (KeyClub, KeyGrip / KeyTip / KeyBit) in his right fist,
// the coiled cable + grab clamp (KeyRing) at his left hip. Weak spot: the implant (ONE glowing `Core`, Reactor);
// echoes = the eyes, one live coupling contact, one crown plug. Rig box (D) as v1 (the Warden's clips are tuned to it).
// Box/Cylinder/Sphere only; 15 R15 groups (local) + root-space `KeyClub` (RightHand motor) and `KeyRing` (LowerTorso motor).
import { labTools, rig, N, bakeFn, rodFn, hoseFn, beamFn } from './lab-base.js';

function DirectorBoss(THREE) {
  const T = labTools(THREE, { Skin: 0x7d8580, SkinDark: 0x4e5551, Hair: 0x2c2d2c, Glass: 0x9fb4bd, LabCoat: 0x8b8574, LabCoatDirty: 0x5d594b,
    Tape: 0x3d3833,
    Suit: 0x3a3d44, Bone: 0xb4ad96, Rust: 0x6a4a35, Growth: 0x6f7740, Leather: 0x3f3229 }), { B, C, S, X } = T;
  const E = (g, n, m, sx, sy, sz, x, y, z, rx = 0, ry = 0, rz = 0) => { const o = S(g, n, m, 1, x, y, z); o.rotation.set(rx, ry, rz); o.scale.set(sx, sy, sz); return o; };
  T.M('Eye').emissive.setHex(0x22dcff); T.M('Eye').emissiveIntensity = 2.2; T.M('Eye').color.setHex(0xc8f8ff);
  const PI2 = Math.PI / 2;
  const D = {
    head: [2.0, 2.1, 2.0], ut: [5.4, 3.9, 3.0], lt: [3.4, 1.2, 2.4], ua: [1.6, 3.1, 1.6], la: [1.5, 3.2, 1.5],
    hand: [1.6, 1.4, 1.2], ul: [1.5, 2.7, 1.5], ll: [1.3, 2.9, 1.3], foot: [1.4, 0.7, 2.2], legX: 1.0, armA: 0.1, neck: 0.1, headZ: -0.45,
  };
  const { root, P } = rig(T, 'DirectorBoss', D);
  const bake = bakeFn(T, root), rod = rodFn(T), hose = hoseFn(T), beam = beamFn(T);

  // ---------------------------------------------------------------- Head: a gaunt skull face, cracked glasses, cables in the skull
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.5, 1.6, 1.6, 0, 0.1, 0.05);
  B(h, 'Cranium', 'Skin', 1.35, 0.45, 1.45, 0, 0.95, 0.12, 0.05, 0, 0);
  for (const s of [-1, 1]) B(h, N(s) + 'CraniumBevel', 'Skin', 0.4, 0.4, 1.4, s * 0.62, 0.8, 0.12, 0, 0, s * 0.78);
  // thin slicked hair, patchy (scalp through it)
  B(h, 'Hair', 'Hair', 1.42, 0.22, 1.3, 0, 1.15, 0.25, 0.08, 0, 0);
  B(h, 'HairBack', 'Hair', 1.5, 0.9, 0.22, 0, 0.55, 0.86, 0.12, 0, 0);
  B(h, 'ScalpPatch', 'SkinDark', 0.5, 0.06, 0.45, 0.35, 1.27, 0.15, 0.08, 0, 0.1);
  for (const s of [-1, 1]) B(h, N(s) + 'HairSide', 'Hair', 0.1, 0.45, 1.0, s * 0.76, 0.6, 0.3);
  // the face: hard brow, deep sockets, cheekbones over hollows, the jaw long and thin; no nose
  B(h, 'Brow', 'SkinDark', 1.36, 0.2, 0.26, 0, 0.32, -0.8);
  B(h, 'Temples', 'SkinDark', 1.55, 0.4, 0.16, 0, 0.62, -0.74);
  [-0.25, 0, 0.25].forEach((x, i) => B(h, 'Staple' + i, 'Chrome', 0.05, 0.2, 0.05, x - 0.2, 0.7, -0.83, 0, 0, 1.4));
  B(h, 'StapleScar', 'Scar', 0.7, 0.07, 0.05, -0.2, 0.7, -0.81);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'Socket', 'Stitch', 0.42, 0.32, 0.06, s * 0.35, 0.07, -0.81);
    S(h, n + 'Eye', 'Eye', 0.08, s * 0.35, 0.07, -0.84);
    // glasses: lens + rim + an arm to the ear (the left lens cracked)
    B(h, n + 'Lens', 'Glass', 0.46, 0.34, 0.05, s * 0.35, 0.07, -0.93);
    B(h, n + 'RimTop', 'Chrome', 0.5, 0.06, 0.07, s * 0.35, 0.26, -0.93);
    B(h, n + 'RimLow', 'Chrome', 0.5, 0.06, 0.07, s * 0.35, -0.12, -0.93);
    B(h, n + 'RimOut', 'Chrome', 0.06, 0.38, 0.07, s * 0.59, 0.07, -0.93);
    B(h, n + 'GlassArm', 'Chrome', 0.06, 0.06, 0.95, s * 0.78, 0.18, -0.48);
    B(h, n + 'Cheekbone', 'Skin', 0.34, 0.2, 0.28, s * 0.52, -0.25, -0.72);
    B(h, n + 'CheekHollow', 'SkinDark', 0.26, 0.45, 0.12, s * 0.48, -0.55, -0.72);
    B(h, n + 'Ear', 'SkinDark', 0.12, 0.38, 0.28, s * 0.78, 0.0, 0.05);
    B(h, n + 'JawCord', 'SkinDark', 0.14, 0.7, 0.14, s * 0.42, -0.85, -0.45, 0.3, 0, s * 0.1);
  }
  B(h, 'Bridge', 'Chrome', 0.24, 0.06, 0.07, 0, 0.14, -0.93);
  B(h, 'LensCrack', 'Stitch', 0.32, 0.05, 0.05, -0.36, 0.1, -0.97, 0, 0, 0.7);
  B(h, 'LensCrackB', 'Stitch', 0.2, 0.05, 0.05, -0.28, -0.02, -0.97, 0, 0, -0.5);
  // the mouth: lips gone at the left, the cheek torn back to the molars, teeth long in shrunk gums
  B(h, 'Jaw', 'Skin', 1.0, 0.5, 1.05, 0, -0.85, -0.2, 0.12, 0, 0);
  B(h, 'Chin', 'SkinDark', 0.55, 0.3, 0.2, 0, -1.0, -0.7);
  B(h, 'Mouth', 'Stitch', 0.66, 0.22, 0.06, 0.03, -0.58, -0.82);
  B(h, 'TeethUpper', 'Teeth', 0.6, 0.1, 0.07, 0.03, -0.5, -0.85);
  B(h, 'TeethLower', 'Teeth', 0.5, 0.09, 0.07, 0.03, -0.67, -0.84);
  B(h, 'CheekTear', 'Stitch', 0.4, 0.34, 0.06, -0.45, -0.55, -0.79);
  B(h, 'CheekTeeth', 'Teeth', 0.34, 0.1, 0.07, -0.43, -0.53, -0.82);
  B(h, 'CheekTearEdge', 'Scar', 0.44, 0.06, 0.06, -0.45, -0.37, -0.81, 0, 0, -0.15);
  // headset: band over the hair, a cup on the right ear, a mic boom
  B(h, 'HeadsetBand', 'Polymer', 1.6, 0.12, 0.2, 0, 1.25, 0.1);
  B(h, 'HeadsetCup', 'Polymer', 0.2, 0.55, 0.55, 0.84, 0.15, 0.1);
  B(h, 'HeadsetBoom', 'Polymer', 0.06, 0.06, 0.8, 0.8, -0.28, -0.45, 0.45, 0.2, 0);
  B(h, 'HeadsetMic', 'Polymer', 0.14, 0.14, 0.16, 0.64, -0.47, -0.82);
  // the two crown cables plugged into the back of his skull (sockets, burns)
  for (const s of [-1, 1]) {
    C(h, N(s) + 'SkullSocket', 'Chrome', 0.18, 0.24, s * 0.35, 0.35, 0.85, Math.PI / 2, 0, 0);
    B(h, N(s) + 'SocketBurn', 'Scar', 0.42, 0.42, 0.05, s * 0.35, 0.35, 0.83);
  }
  B(h, 'NapeBurn', 'Scar', 0.8, 0.4, 0.06, 0, -0.55, 0.82);

  // ---------------------------------------------------------------- UpperTorso: gaunt body, layered clothes, the implant, the harness
  const u = P.UpperTorso;
  // the body under it all: a narrow ribcage, corded neck (cables sunk into it), collar bones
  B(u, 'Ribcage', 'SkinDark', 2.3, 3.2, 2.2, 0, 0.0, -0.05);
  B(u, 'Neck', 'Skin', 0.85, 0.9, 0.85, 0, 1.95, -0.6, -0.15, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'NeckCord', 'SkinDark', 0.16, 0.95, 0.14, s * 0.3, 1.9, -1.0, -0.15, 0, -s * 0.2);
    rod(u, n + 'NeckCable', 'Cable', 0.07, [s * 0.38, 2.15, -0.35], [s * 0.6, 1.75, 0.6]);
    B(u, n + 'Collarbone', 'Bone', 1.2, 0.14, 0.16, s * 0.75, 1.55, -1.15, 0, 0, -s * 0.12);
  }
  // the waistcoat + torn shirt between the coat fronts, the ribs and the implant through the tear
  B(u, 'Waistcoat', 'Suit', 3.9, 3.6, 2.7, 0, -0.1, 0.05);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'WaistcoatFront', 'Suit', 0.7, 3.2, 0.1, s * 1.05, -0.3, -1.38, 0, 0, -s * 0.04);
    B(u, n + 'ShirtTear', 'Bandage', 0.35, 2.2, 0.08, s * 0.65, -0.2, -1.4, 0, 0, s * 0.18);
    B(u, n + 'ShirtFlap', 'Bandage', 0.3, 0.6, 0.06, s * 0.6, -1.5, -1.42, 0.1, 0, -s * 0.35);
    [0.55, 0.15, -0.25].forEach((y, i) => B(u, n + 'Rib' + i, 'Bone', 0.55, 0.11, 0.12, s * 0.35, y, -1.4, 0, 0, s * (0.25 + i * 0.08)));
  }
  B(u, 'ChestSkin', 'SkinDark', 0.95, 2.3, 0.1, 0, -0.15, -1.36);
  B(u, 'Sternum', 'Bone', 0.16, 1.0, 0.1, 0, 0.6, -1.42);
  // the reactor implant: a steel ring bolted into the sternum, the cyan cell (the Core), feed cables under the skin
  C(u, 'ImplantRing', 'SteelDark', 0.62, 0.22, 0, -0.5, -1.45, Math.PI / 2, 0, 0);
  C(u, 'ImplantRim', 'Chrome', 0.5, 0.24, 0, -0.5, -1.47, Math.PI / 2, 0, 0);
  S(u, 'CoreSac', 'Polymer', 0.42, 0, -0.5, -1.32);
  S(u, 'Core', 'Reactor', 0.38, 0, -0.5, -1.55);
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3;
    S(u, 'ImplantBolt' + i, 'Chrome', 0.07, Math.cos(a) * 0.6, -0.5 + Math.sin(a) * 0.6, -1.6);
  }
  rod(u, 'ImplantFeedL', 'Cable', 0.09, [-0.4, -0.9, -1.5], [-0.75, -1.85, -1.42]);
  rod(u, 'ImplantFeedR', 'Cable', 0.09, [0.4, -0.9, -1.5], [0.7, -1.85, -1.42]);
  [[0.55, 0.3], [-0.6, 0.15], [0.35, -1.3], [-0.4, -1.25]].forEach(([x, y], i) => rod(u, 'ImplantVein' + i, 'Vein', 0.05, [x * 0.55, -0.5 + (y + 0.5) * 0.4, -1.44], [x, y, -1.42]));
  // the COAT: sharp shoulders (the bones under it), a high popped collar, open torn fronts, stains, ragged holes
  B(u, 'CoatBack', 'LabCoat', 5.0, 3.8, 0.18, 0, -0.05, 1.45);
  B(u, 'CoatYoke', 'LabCoat', 4.2, 0.5, 2.9, 0, 1.72, 0.05);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, 'Coat' + n + 'Shoulder', 'LabCoat', 1.6, 0.7, 3.0, s * 2.05, 1.55, 0.05, 0, 0, -s * 0.28);
    B(u, 'Coat' + n + 'ShoulderBone', 'LabCoat', 0.5, 0.45, 2.4, s * 2.55, 1.6, 0.05, 0, 0, s * 0.6);
    B(u, 'Coat' + n + 'Side', 'LabCoat', 0.18, 3.6, 2.9, s * 2.5, -0.15, 0);
    B(u, 'Coat' + n + 'Front', 'LabCoat', 1.15, 3.7, 0.18, s * 1.95, -0.1, -1.45);
    B(u, 'Coat' + n + 'Lapel', 'LabCoat', 0.6, 1.9, 0.16, s * 1.3, 0.85, -1.55, 0, 0, s * 0.3);
    B(u, 'Coat' + n + 'LapelShade', 'LabCoatDirty', 0.12, 1.8, 0.17, s * 1.05, 0.85, -1.57, 0, 0, s * 0.3);
    B(u, 'Coat' + n + 'Collar', 'LabCoat', 0.22, 1.7, 1.6, s * 1.05, 2.45, -0.1, -0.15, s * 0.45, s * 0.22);
    B(u, 'Coat' + n + 'CollarBack', 'LabCoat', 1.05, 1.65, 0.22, s * 0.55, 2.45, 0.72, 0.2, 0, s * 0.18);
    B(u, 'Coat' + n + 'CollarFold', 'LabCoatDirty', 0.24, 0.12, 1.6, s * 1.12, 1.75, -0.1, -0.15, s * 0.45, s * 0.22);
    B(u, 'Coat' + n + 'Seam', 'LabCoatDirty', 0.08, 3.6, 0.08, s * 2.57, -0.15, -0.9);
    B(u, 'Coat' + n + 'Pocket', 'LabCoatDirty', 0.75, 0.6, 0.08, s * 1.95, -1.1, -1.56);
    B(u, 'Coat' + n + 'EdgeDirt', 'LabCoatDirty', 0.14, 2.6, 0.19, s * 1.4, -0.75, -1.46);
  }
  // stains (old rust-brown, grime, a chemical burn eaten through), holes torn in the coat with the waistcoat behind
  B(u, 'CoatStainA', 'Rust', 0.9, 1.2, 0.06, 2.0, -1.1, -1.56, 0, 0, 0.15);
  B(u, 'CoatStainB', 'LabCoatDirty', 1.1, 0.8, 0.06, -1.95, 0.3, -1.56);
  B(u, 'CoatBurn', 'Growth', 0.55, 0.45, 0.06, -2.05, -1.35, -1.57, 0, 0, 0.4);
  B(u, 'CoatHoleFront', 'Suit', 0.45, 0.6, 0.06, 2.15, 0.45, -1.56, 0, 0, 0.3);
  B(u, 'CoatStainBack', 'Rust', 1.6, 1.3, 0.06, -0.7, -1.1, 1.56);
  B(u, 'CoatHoleBack', 'Suit', 0.6, 0.8, 0.06, 1.4, 0.4, 1.56, 0, 0, -0.3);
  B(u, 'CoatBackBelt', 'LabCoat', 2.4, 0.3, 0.12, 0, -1.6, 1.58);
  B(u, 'CoatBackVent', 'LabCoatDirty', 0.1, 1.4, 0.2, 0, -1.2, 1.5);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) B(u, 'CoatCorner' + (sx < 0 ? 'L' : 'R') + (sz < 0 ? 'F' : 'B'), 'LabCoat', 0.42, 3.6, 0.42, sx * 2.42, -0.15, sz * 1.38, 0, Math.PI / 4, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, 'Coat' + n + 'GrimeFront', 'LabCoatDirty', 1.17, 1.3, 0.19, s * 1.95, -1.35, -1.46);
    B(u, 'Coat' + n + 'GrimeSide', 'LabCoatDirty', 0.19, 1.2, 2.92, s * 2.51, -1.4, 0);
    B(u, 'Coat' + n + 'Streak', 'Rust', 0.12, 1.5, 0.06, s * 1.6, -0.6, -1.56, 0, 0, s * 0.04);
  }
  B(u, 'CoatGrimeBack', 'LabCoatDirty', 5.02, 1.4, 0.19, 0, -1.3, 1.46);
  B(u, 'CoatSootBack', 'Tape', 1.2, 0.5, 0.2, 1.3, -1.75, 1.47, 0, 0, 0.1);
  B(u, 'CoatPatch', 'LabCoatDirty', 0.6, 0.55, 0.07, -2.05, -0.55, -1.57, 0, 0, -0.1);
  [0, 1, 2].forEach((i) => B(u, 'CoatPatchStitch' + i, 'Stitch', 0.05, 0.62, 0.05, -2.3 + i * 0.25, -0.55, -1.61, 0, 0, -0.1));
  B(u, 'CoatHoleFrontSoot', 'Tape', 0.6, 0.75, 0.05, 2.15, 0.45, -1.55, 0, 0, 0.3);
  B(u, 'CoatHoleBackSoot', 'Tape', 0.78, 0.98, 0.05, 1.4, 0.4, 1.55, 0, 0, -0.3);
  B(u, 'PenPocketPens', 'Chrome', 0.06, 0.35, 0.06, -2.1, 0.55, -1.6);
  B(u, 'PenPocketPensB', 'Polymer', 0.06, 0.3, 0.06, -1.95, 0.53, -1.6);
  // ID badge on a lanyard
  B(u, 'Lanyard', 'Polymer', 0.08, 1.3, 0.06, 1.2, 0.5, -1.47, 0, 0, -0.15);
  B(u, 'Badge', 'Hivis', 0.45, 0.6, 0.06, 1.0, -0.25, -1.47);
  B(u, 'BadgePhoto', 'SkinDark', 0.2, 0.22, 0.06, 0.92, -0.15, -1.51);
  B(u, 'BadgeStripe', 'Steel', 0.4, 0.08, 0.06, 1.0, -0.45, -1.51);
  // the leather SPINE HARNESS strapped over the coat: shoulder straps, a chest strap, the steel spine plate
  for (const s of [-1, 1]) {
    const n = N(s);
    beam(u, n + 'HarnessStrap', 'Leather', 0.3, 0.1, [s * 0.5, 1.95, 1.55], [s * 1.55, 1.95, -1.3]);
    beam(u, n + 'HarnessDown', 'Leather', 0.3, 0.1, [s * 1.6, 1.95, -1.6], [s * 1.75, -0.7, -1.62]);
    B(u, n + 'HarnessBuckle', 'Chrome', 0.36, 0.26, 0.1, s * 1.72, 0.35, -1.68);
    beam(u, n + 'HarnessBack', 'Leather', 0.3, 0.1, [s * 0.5, 1.9, 1.62], [s * 2.2, -1.2, 1.6]);
  }
  B(u, 'HarnessChest', 'Leather', 3.6, 0.28, 0.1, 0, -0.95, -1.62);
  B(u, 'SpinePlate', 'SteelDark', 0.95, 3.3, 0.32, 0, 0.1, 1.68);
  for (let i = 0; i < 4; i++) {
    B(u, 'SpineRib' + i, 'Chrome', 1.35, 0.16, 0.36, 0, 1.2 - i * 0.75, 1.72);
    S(u, 'SpineBolt' + i, 'Chrome', 0.08, 0.55, 1.2 - i * 0.75, 1.92);
  }
  // the CABLE CROWN: seven thick ribbed cables fanning up from the plate; two run into his skull
  const crown = [
    [-0.32, 1.6, 1.85, -1.2, 3.0, 2.2, -2.1, 3.9, 1.8, -2.45, 4.3, 1.1],
    [0.32, 1.6, 1.85, 1.2, 3.0, 2.2, 2.1, 3.9, 1.8, 2.45, 4.3, 1.1],
    [-0.22, 0.9, 1.88, -0.8, 2.9, 2.6, -1.3, 4.5, 2.3, -1.4, 5.1, 1.65],
    [0.22, 0.9, 1.88, 0.8, 2.9, 2.6, 1.3, 4.5, 2.3, 1.4, 5.1, 1.65],
    [0, 0.2, 1.9, 0, 2.7, 2.8, 0, 4.7, 2.45, 0, 5.45, 1.8],
    [-0.3, -0.5, 1.9, -1.4, 1.6, 2.6, -2.5, 3.0, 2.3, -3.0, 3.3, 1.5],
    [0.3, -0.5, 1.9, 1.4, 1.6, 2.6, 2.5, 3.0, 2.3, 3.0, 3.3, 1.5],
  ];
  crown.forEach((c, i) => {
    C(u, 'CrownSocket' + i, 'Chrome', 0.26, 0.3, c[0], c[1], c[2], Math.PI / 2, 0, 0);
    hose(u, 'Crown' + i, 'Cable', 0.2, [[c[0], c[1], c[2] + 0.1], [c[3], c[4], c[5]], [c[6], c[7], c[8]], [c[9], c[10], c[11]]], 'SteelDark', 0.8);
    C(u, 'CrownPlug' + i, 'Chrome', 0.25, 0.36, c[9], c[10], c[11]);
    if (i === 4) S(u, 'CrownLight', 'Reactor', 0.14, c[9], c[10] + 0.22, c[11]); // the echo: one live plug on top
    else B(u, 'CrownPin' + i, 'Brass', 0.08, 0.24, 0.08, c[9], c[10] + 0.26, c[11]);
  });
  // the two skull cables: from the plate's top up into the sockets in the back of his head
  for (const s of [-1, 1]) hose(u, N(s) + 'SkullCable', 'Cable', 0.12, [[s * 0.2, 1.7, 1.85], [s * 0.3, 2.55, 1.35], [s * 0.35, 2.95, 0.75]], 'SteelDark', 0.7);
  X(u, 'CrownTop', 0, 5.4, 1.75);

  // ---------------------------------------------------------------- LowerTorso: belt, coat hips, a tablet on the belt
  const l = P.LowerTorso;
  B(l, 'Trousers', 'Suit', 3.2, 1.2, 2.3);
  B(l, 'Belt', 'Leather', 3.3, 0.28, 2.4, 0, 0.35, 0);
  B(l, 'Buckle', 'Chrome', 0.35, 0.22, 0.08, 0, 0.35, -1.22);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(l, n + 'CoatHip', 'LabCoat', 0.18, 1.2, 3.0, s * 1.75, 0, 0);
    B(l, n + 'CoatHipFront', 'LabCoat', 1.2, 1.2, 0.18, s * 1.25, 0, -1.5);
  }
  B(l, 'CoatHipBack', 'LabCoat', 3.6, 1.2, 0.18, 0, 0, 1.5);
  B(l, 'ApronTop', 'Leather', 2.1, 1.1, 0.1, 0, -0.05, -1.25);
  B(l, 'CoatHipGrime', 'LabCoatDirty', 3.62, 0.4, 0.19, 0, -0.4, 1.51);
  B(l, 'TabletHolster', 'Polymer', 0.2, 1.0, 0.8, 1.75, -0.1, 0.2);
  B(l, 'Tablet', 'SteelDark', 0.12, 0.95, 0.7, 1.9, 0.05, 0.2);
  B(l, 'TabletScreen', 'Glass', 0.06, 0.75, 0.55, 1.97, 0.05, 0.2);

  // ---------------------------------------------------------------- Arms: loose coat sleeves torn at the cuff, thin grey forearms
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'];
    // an octagonal sleeve (box + the same box turned 45 deg) tapering from the shoulder to a torn cuff
    const oct = (g, nm, m, w, hh, y, k = 0.8) => { B(g, nm, m, w, hh, w, 0, y, 0); B(g, nm + 'Bevel', m, w * k, hh, w * k, 0, y, 0, 0, Math.PI / 4, 0); };
    oct(ua, 'Sleeve', 'LabCoat', 1.6, 1.65, 0.72);
    oct(ua, 'SleeveLow', 'LabCoat', 1.45, 1.6, -0.75);
    B(ua, 'SleeveFold', 'LabCoatDirty', 1.5, 0.12, 1.5, 0, -0.35, 0, 0.12, 0, s * 0.22);
    B(ua, 'SleeveFoldB', 'LabCoatDirty', 1.42, 0.1, 1.42, 0, -1.0, 0, -0.1, 0, -s * 0.18);
    B(ua, 'ShoulderSeam', 'LabCoatDirty', 1.62, 0.1, 1.62, 0, 1.4, 0);
    B(ua, 'SleeveGrime', 'LabCoatDirty', 1.47, 0.5, 1.47, 0, -1.25, 0);
    oct(la, 'Sleeve', 'LabCoat', 1.38, 1.4, 0.85);
    oct(la, 'SleeveMid', 'LabCoatDirty', 1.22, 0.75, -0.2);
    B(la, 'SleeveFold', 'LabCoatDirty', 1.3, 0.1, 1.3, 0, 0.4, 0, -0.1, 0, s * 0.2);
    // the torn cuff: strips of different lengths hanging round the hem, their ends scorched
    [[0, -1, 0.55, 0.05], [0.7, -0.7, 0.35, -0.2], [1, 0, 0.6, 0.15], [0.7, 0.7, 0.3, 0.1], [0, 1, 0.5, -0.1], [-0.7, 0.7, 0.4, 0.2], [-1, 0, 0.62, -0.12], [-0.7, -0.7, 0.32, 0.1]]
      .forEach(([cx, cz, len, tilt], i) => {
        const x = cx * 0.56, z = cz * 0.56, ry = Math.atan2(cx, cz);
        B(la, 'CuffRag' + i, i % 3 === 1 ? 'LabCoatDirty' : 'LabCoat', 0.42, len, 0.07, x, -0.58 - len / 2, z, tilt * Math.abs(cz), ry, tilt * Math.abs(cx));
        B(la, 'CuffRagSoot' + i, 'Tape', 0.43, 0.12, 0.08, x, -0.58 - len + 0.06, z, tilt * Math.abs(cz), ry, tilt * Math.abs(cx));
      });
    B(la, 'ShirtCuff', 'Bandage', 1.05, 0.25, 1.05, 0, -0.55, 0);
    B(la, 'Forearm', 'Skin', 0.8, 0.9, 0.8, 0, -1.05, 0);
    B(la, 'ForearmTendon', 'SkinDark', 0.12, 0.85, 0.1, 0.2, -1.05, -0.42);
    B(la, 'Wrist', 'SkinDark', 0.9, 0.25, 0.9, 0, -1.48, 0);
    if (s < 0) { // left: cable burns up the forearm, a wristwatch
      B(la, 'Burn', 'Scar', 0.5, 0.5, 0.06, -0.1, -1.0, -0.42);
      B(la, 'Watch', 'Chrome', 0.95, 0.2, 0.95, 0, -1.35, 0);
    } else {
      B(la, 'SleeveHole', 'Suit', 0.5, 0.45, 0.06, 0.25, 0.85, -0.7, 0, 0, 0.3);
      B(la, 'SleeveHoleSoot', 'Tape', 0.64, 0.58, 0.05, 0.25, 0.85, -0.695, 0, 0, 0.3);
    }
  }
  // left hand open, long and thin (it takes the cable's tail in the two-handed swing); knuckles big, no claws
  {
    const hd = P.LeftHand;
    B(hd, 'Palm', 'Skin', 1.05, 0.75, 0.75, 0, 0.3, 0);
    B(hd, 'Knuckles', 'SkinDark', 1.12, 0.2, 0.82, 0, -0.05, 0);
    [-0.39, -0.13, 0.13, 0.39].forEach((x, i) => {
      B(hd, 'Finger' + i, 'Skin', 0.2, 0.9, 0.22, x, -0.55, -0.1, 0.3, 0, 0);
      B(hd, 'FingerJoint' + i, 'SkinDark', 0.23, 0.12, 0.25, x, -0.5, -0.13, 0.3, 0, 0);
    });
    B(hd, 'Thumb', 'Skin', 0.24, 0.65, 0.26, 0.58, 0.05, -0.3, 0, 0, 0.35);
    B(hd, 'HandTendons', 'SkinDark', 0.7, 0.06, 0.5, 0, 0.3, -0.38, 0, 0, 0);
  }
  // right fist round the cable; the CABLE is its own group (game: KeyClub on a Motor6D off the RightHand)
  const rh = P.RightHand, grip = [0, -0.2, -0.25], rot = [0.35, 0, -0.6];
  B(rh, 'Palm', 'Skin', 1.15, 0.6, 0.9, 0, 0.45, 0.05);
  bake(rh, grip, rot, (k) => {
    B(k, 'Fist', 'Skin', 0.95, 1.0, 0.95, 0, 0, 0);
    [-0.34, -0.11, 0.11, 0.34].forEach((t, i) => B(k, 'Finger' + i, 'SkinDark', 0.85, 0.21, 0.2, 0.05, t, -0.53));
    B(k, 'Thumb', 'Skin', 0.3, 0.72, 0.32, -0.58, 0.1, -0.2);
  });
  const kc = T.G(root, 'KeyClub');
  bake(rh, grip, rot, (k) => {
    // the tail behind the fist: a frayed end, copper strands splayed (it was ripped out of a wall socket)
    // (short: a 1.6 tail went 0.77 into his skull on the overhead Quake raise, longer splayed strands 1.2 into his jacket
    // when the Quake snaps the club across him, review 2026-12-19: tail + strands end 1.1 behind the grip)
    C(k, 'KeyCableTail', 'Cable', 0.24, 0.6, 0, 0.55, 0);
    [[0.12, 0.1], [-0.12, 0.05], [0.04, -0.14], [-0.06, 0.15]].forEach(([x, z], i) =>
      rod(k, 'KeyStrand' + i, 'Brass', 0.045, [x * 0.4, 0.93, z * 0.4], [x * 1.3, 1.07 + (i % 2) * 0.04, z * 1.3]));
    C(k, 'KeyCableFerrule', 'SteelDark', 0.28, 0.16, 0, 0.88, 0);
    // the armoured length in the fist and out to the head (ribbed: the armour rings)
    C(k, 'KeyCable', 'Cable', 0.24, 2.1, 0, -0.75, 0);
    for (let i = 0; i < 4; i++) C(k, 'KeyArmour' + i, 'SteelDark', 0.29, 0.12, 0, -0.5 - i * 0.36, 0);
    // (grip to tip 2.95 ~ the Warden key's 2.8: the Quake keys put the tip at the floor) the coupling: a heavy steel head, a clamp collar, a hazard band, the live contacts (the swing end)
    C(k, 'KeyCollar', 'Chrome', 0.34, 0.3, 0, -1.85, 0);
    C(k, 'KeyHead', 'SteelDark', 0.48, 0.75, 0, -2.3, 0);
    C(k, 'KeyHeadBand', 'HazYellow', 0.5, 0.14, 0, -2.2, 0);
    C(k, 'KeyHeadFace', 'Chrome', 0.42, 0.12, 0, -2.7, 0);
    // one live contact glows (glow budget: core + crown + this + eyes); the two prongs beside it are bare steel
    B(k, 'KeyContact', 'Reactor', 0.14, 0.32, 0.14, 0, -2.86, 0);
    for (let i = 0; i < 2; i++) B(k, 'KeyProng' + i, 'Chrome', 0.08, 0.28, 0.08, (i * 2 - 1) * 0.2, -2.84, 0);
    B(k, 'KeyBitLug', 'SteelDark', 0.3, 0.55, 0.4, 0, -2.3, -0.55); // a side lug: the club's "bit" side
    B(k, 'KeyLugBolt', 'Chrome', 0.32, 0.14, 0.14, 0, -2.2, -0.7);
    X(k, 'KeyGrip', 0, 0, 0);
    X(k, 'KeyTip', 0, -2.95, 0);
    X(k, 'KeyBit', 0, -2.3, -0.7);
  });
  root.updateMatrixWorld(true);
  for (const c of [...rh.children]) if (/^Key/.test(c.name)) kc.attach(c);

  // ---------------------------------------------------------------- Legs: thin suit trousers, the long coat tails split + ragged, shoes
  for (const s of [-1, 1]) {
    const n = N(s), cn = s < 0 ? 'L' : 'R', ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Suit', 1.3, 2.7, 1.3);
    B(ul, 'Crease', 'Hair', 0.07, 2.5, 0.06, 0, 0, -0.66);
    B(ll, 'Shin', 'Suit', 1.15, 2.9, 1.15);
    B(ll, 'Crease', 'Hair', 0.07, 2.6, 0.06, 0, 0, -0.59);
    B(ll, 'TrouserHem', 'Hair', 1.2, 0.2, 1.2, 0, -1.35, 0);
    if (s > 0) {
      B(ll, 'TrouserTear', 'SkinDark', 0.5, 0.6, 0.06, 0.2, 0.3, -0.59);
      B(ll, 'ShinBone', 'Bone', 0.12, 0.45, 0.06, 0.2, 0.3, -0.62);
      B(ll, 'TearFlap', 'Suit', 0.45, 0.25, 0.07, 0.25, -0.05, -0.61, 0, 0, 0.3);
    }
    B(f, 'Shoe', 'Polymer', 1.2, 0.5, 2.0, 0, 0.0, -0.05);
    B(f, 'Toe', 'Polymer', 1.05, 0.4, 0.4, 0, -0.04, -1.12);
    B(f, 'Sole', 'Rubber', 1.25, 0.14, 2.15, 0, -0.27, -0.05);
    B(f, 'ShoeScuff', 'Hair', 1.0, 0.08, 0.3, 0, 0.12, -1.15);
    // coat skirt per leg (split at the back, open at the front), the tails long, ragged and stained
    B(ul, 'CoatSkirtBack' + cn, 'LabCoat', 1.95, 2.7, 0.14, -s * 0.03, 0, 1.2);
    B(ul, 'CoatSkirtSide' + cn, 'LabCoat', 0.14, 2.7, 2.4, s * 0.98, 0, 0);
    B(ul, 'CoatSkirtFront' + cn, 'LabCoat', 0.9, 2.7, 0.14, s * 0.55, 0, -1.2);
    B(ul, 'CoatVent' + cn, 'LabCoatDirty', 0.1, 2.7, 0.16, -s * 0.98, 0, 1.22);
    B(ul, 'CoatSkirtStain' + cn, s < 0 ? 'Rust' : 'LabCoatDirty', 0.7, 0.8, 0.16, s * 0.4, -0.7, 1.22);
    B(ul, 'CoatSkirtHole' + cn, 'Suit', 0.35, 0.45, 0.16, s * 0.99, 0.3, -0.3, 0, 0, 0.3);
    B(ll, 'CoatTailBack' + cn, 'LabCoat', 2.0, 1.9, 0.14, -s * 0.03, 0.55, 1.25, -0.1, 0, 0);
    B(ll, 'CoatTailSide' + cn, 'LabCoat', 0.14, 1.8, 2.3, s * 1.02, 0.6, 0.05, 0, 0, s * 0.08);
    B(ll, 'CoatTailFront' + cn, 'LabCoat', 0.85, 1.6, 0.14, s * 0.6, 0.7, -1.2, 0.08, 0, 0);
    B(ll, 'CoatHemGrime' + cn, 'LabCoatDirty', 2.02, 0.75, 0.16, -s * 0.03, 0.0, 1.3, -0.1, 0, 0);
    B(ll, 'CoatHemDirt' + cn, 'Tape', 2.03, 0.22, 0.17, -s * 0.03, -0.3, 1.34, -0.1, 0, 0);
    B(ll, 'CoatHemDirtSide' + cn, 'Tape', 0.17, 0.22, 2.32, s * 1.06, -0.25, 0.05, 0, 0, s * 0.08);
    B(ll, 'CoatHemGrimeSide' + cn, 'LabCoatDirty', 0.16, 0.65, 2.31, s * 1.05, 0.15, 0.05, 0, 0, s * 0.08);
    B(ll, 'CoatHemDirtFront' + cn, 'Tape', 0.89, 0.22, 0.17, s * 0.6, -0.05, -1.25, 0.08, 0, 0);
    B(ul, 'CoatSkirtGrimeFront' + cn, 'LabCoatDirty', 0.92, 1.1, 0.15, s * 0.55, -0.8, -1.21);
    B(ul, 'CoatSkirtGrimeSide' + cn, 'LabCoatDirty', 0.15, 0.9, 2.42, s * 0.99, -0.9, 0);
    B(ul, 'CoatSkirtStreak' + cn, 'Rust', 0.1, 1.3, 0.16, s * 0.75, 0.2, -1.22);
    B(ul, 'Apron' + cn, 'Leather', 0.75, 2.4, 0.1, -s * 0.05, 0.1, -0.78);
    B(ul, 'ApronStain' + cn, 'LabCoatDirty', 0.5, 0.6, 0.11, -s * 0.1, -0.6, -0.79);
    B(ll, 'ApronHem' + cn, 'Leather', 0.7, 0.55, 0.1, -s * 0.05, 1.1, -0.72, 0.05, 0, 0);
    // ragged tail ends: strips of different lengths off the back + side hems (short: they never reach the floor)
    [[-0.7, 0.45, 0.12], [-0.15, 0.6, -0.1], [0.45, 0.35, 0.18]].forEach(([x, len, rz], i) =>
      [B(ll, 'CoatTatter' + cn + i, i === 1 ? 'LabCoatDirty' : 'LabCoat', 0.42, len, 0.1, x - s * 0.03, -0.4 - len / 2, 1.36, -0.1, 0, rz),
        B(ll, 'CoatTatterSoot' + cn + i, 'Tape', 0.43, 0.14, 0.11, x - s * 0.03 - Math.sin(rz) * len * 0.45, -0.4 - len + 0.07, 1.36 + len * 0.1, -0.1, 0, rz)]);
    B(ll, 'CoatTatterSide' + cn, 'LabCoat', 0.1, 0.4, 0.6, s * 1.08, -0.5, 0.5, 0, 0, s * 0.1);
    B(ll, 'CoatTailRip' + cn, 'Suit', 0.14, 0.6, 0.06, s * 0.2, 0.7, 1.33, 0, 0, s * 0.3);
  }

  // ---------------------------------------------------------------- KEY RING (the hook): a coiled cable + grab clamp at the left hip
  // (behind the left hip, clear of the arm swing: in front of it the coil went 0.67 into the sleeve on the Quake and the
  // clip into the jacket on the sweep, review 2026-12-19)
  const kr = T.G(root, 'KeyRing'), c = [-2.62, 5.2, 1.12], r = 0.8; // (0.17 out + back: the coil grazed the thigh 0.21 in the hook stances)
  B(kr, 'RingClip', 'SteelDark', 0.4, 0.34, 0.14, -1.86, 7.0, 1.2); // (0.11 out + 0.15 down: 0.10 into the waistcoat on the Roar lean, bench 2026-12-19)
  rod(kr, 'RingStrap', 'Cable', 0.08, [-1.9, 6.86, 1.15], [-2.45, 5.95, 1.17]);
  X(kr, 'KeyRing', ...c);
  bake(kr, c, [0, 0.45, 0], (k) => {
    for (let j = 0; j < 3; j++) { // three loops of cable, a little apart
      const seg = 2 * Math.PI * r / 12 + 0.05, z = (j - 1) * 0.18;
      for (let i = 0; i < 12; i++) {
        const f = i * Math.PI / 6;
        B(k, 'RingCoil' + j + '_' + i, j === 1 && i % 3 === 0 ? 'SteelDark' : 'Cable', seg, 0.17, 0.17, (r - j * 0.04) * Math.sin(f), (r - j * 0.04) * Math.cos(f), z, 0, 0, -f);
      }
    }
    // the grab clamp hanging from the coil: two jaws + a hinge (the thing that hooks you)
    C(k, 'RingClampHinge', 'Chrome', 0.18, 0.4, 0, -1.1, 0, PI2, 0, 0);
    B(k, 'RingClampBody', 'SteelDark', 0.45, 0.5, 0.35, 0, -1.4, 0);
    B(k, 'RingClampJawL', 'Steel', 0.14, 0.6, 0.3, -0.2, -1.85, 0, 0, 0, -0.3);
    B(k, 'RingClampJawR', 'Steel', 0.14, 0.6, 0.3, 0.2, -1.85, 0, 0, 0, 0.3);
    B(k, 'RingClampBand', 'HazYellow', 0.48, 0.12, 0.37, 0, -1.25, 0);
  });
  return root;
}

export const KIT = { DirectorBoss };
