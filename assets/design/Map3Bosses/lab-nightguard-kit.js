// Outbreak — Map 3 (The Lab) boss 1: THE NIGHT GUARD (round 5, drops the Access Code). ~12.2 studs to the helmet top.
// The facility's night-shift guard, turned: a square armoured block (riot helmet with a smashed visor, a stacked riot
// vest with big layered pauldrons and a raised back collar), a long tactical TORCH in his left fist (its beam is his
// tell: client Boss FX) and a stun BATON in his right (his thrown weapon). Weak spot: the ACCESS CODE reader clipped
// in the vest (ONE glowing `Core`, ice-blue Code glow; echoes = the eyes behind the visor + the radio LED).
// Box/Cylinder/Sphere only; 15 R15 groups (local) + one root-space `Baton` group (game: a Motor6D on the RightHand).
// Brief: brief-nightguard.md. Repo copy imports ../Map2Bosses via lab-base.js.
import { labTools, rig, N, bakeFn, rodFn, beamFn } from './lab-base.js';

function NightGuardBoss(THREE) {
  // lifted darks (a black vest at night is a hole: Map 2 lesson), a pale blue-grey duty shirt under it for contrast
  const T = labTools(THREE, { Skin: 0x6e7766, SkinDark: 0x464d40, Glove: 0x2a2b2e, Leather: 0x3a3029, Visor: 0x1c2630,
    Vest: 0x34383e, VestEdge: 0x5a6068, Navy: 0x384459, NavyDark: 0x283141, Cloth: 0x7e8ea3, Hivis: 0xc9cdc2 }),
    { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0x3aa6ff); T.M('Eye').emissiveIntensity = 1.6; T.M('Eye').color.setHex(0xbfe4ff);
  const v = T.M('Visor'); v.emissive.setHex(0x000000); v.emissiveIntensity = 0; v.opacity = 0.5;
  const PI2 = Math.PI / 2;
  const D = {
    head: [1.7, 1.8, 1.8], ut: [5.0, 3.6, 3.0], lt: [3.2, 1.1, 2.2], ua: [1.7, 2.9, 1.7], la: [1.6, 3.0, 1.6],
    hand: [1.5, 1.3, 1.2], ul: [1.6, 2.5, 1.6], ll: [1.4, 2.6, 1.4], foot: [1.5, 0.7, 2.3], legX: 1.05, armA: 0.16, neck: -0.25, headZ: -0.3,
  };
  const { root, P } = rig(T, 'NightGuardBoss', D);
  const bake = bakeFn(T, root), rod = rodFn(T), beam = beamFn(T);

  // ---------------------------------------------------------------- Head: riot helmet, visor smashed on the lower left
  const h = P.Head;
  B(h, 'HelmetShell', 'Vest', 1.95, 1.15, 2.0, 0, 0.38, 0.05);
  B(h, 'HelmetCrown', 'Vest', 1.6, 0.3, 1.7, 0, 1.05, 0.05);
  B(h, 'HelmetCrownRidge', 'VestEdge', 0.3, 0.14, 1.75, 0, 1.24, 0.05);
  B(h, 'HelmetBrow', 'VestEdge', 2.0, 0.2, 0.22, 0, 0.62, -0.98);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'HelmetCheek', 'Vest', 0.18, 1.0, 1.6, s * 1.0, -0.15, 0.1);
    C(h, n + 'VisorHinge', 'Steel', 0.17, 0.12, s * 1.06, 0.42, -0.62, 0, 0, PI2);
    C(h, n + 'VisorHingeBolt', 'SteelDark', 0.08, 0.16, s * 1.1, 0.42, -0.62, 0, 0, PI2);
    B(h, n + 'HelmetBand', 'Hivis', 0.06, 0.16, 1.7, s * 0.99, 0.75, 0.1);
    B(h, n + 'HelmetVent', 'Polymer', 0.06, 0.1, 0.5, s * 0.99, 0.48, 0.45);
  }
  B(h, 'HelmetBandBack', 'Hivis', 1.9, 0.16, 0.06, 0, 0.75, 1.06);
  B(h, 'HelmetID', 'Hivis', 0.55, 0.22, 0.06, 0, 0.35, 1.07);
  B(h, 'HelmetIDNum', 'Tape', 0.35, 0.08, 0.06, 0, 0.35, 1.09);
  B(h, 'HelmetScuffA', 'VestEdge', 0.5, 0.08, 0.06, -0.45, 1.0, -0.86, 0, 0, 0.3);
  B(h, 'HelmetScuffB', 'VestEdge', 0.06, 0.4, 0.3, 0.99, 0.2, 0.6, 0.3, 0, 0);
  B(h, 'HelmetGouge', 'Tape', 0.45, 0.07, 0.06, 0.55, 0.95, -0.86, 0, 0, -0.5);
  // neck guard: a flap of armoured fabric hanging from the back rim
  B(h, 'NeckGuard', 'Vest', 1.75, 0.65, 0.18, 0, -0.45, 1.0, 0.25, 0, 0);
  B(h, 'NeckGuardEdge', 'VestEdge', 1.75, 0.08, 0.2, 0, -0.78, 1.09, 0.25, 0, 0);
  // the face under the visor: rotted, sunken, a slack jaw with teeth (no nose)
  B(h, 'Face', 'SkinDark', 1.45, 1.2, 0.3, 0, -0.2, -0.75);
  B(h, 'Cheekbones', 'Skin', 1.3, 0.22, 0.16, 0, -0.08, -0.92);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'EyeSocket', 'Stitch', 0.34, 0.22, 0.06, s * 0.32, 0.14, -0.92);
    S(h, n + 'Eye', 'Eye', 0.085, s * 0.32, 0.14, -0.95);
  }
  B(h, 'Jaw', 'Skin', 1.05, 0.42, 0.75, -0.05, -0.68, -0.52, 0.15, 0, 0.06);
  B(h, 'MouthGap', 'Stitch', 0.7, 0.16, 0.08, -0.05, -0.5, -0.92);
  B(h, 'TeethTop', 'Teeth', 0.62, 0.1, 0.07, -0.05, -0.43, -0.94);
  B(h, 'TeethLow', 'Teeth', 0.5, 0.09, 0.07, -0.08, -0.58, -0.92, 0, 0, 0.1);
  B(h, 'RotPatchA', 'Growth', 0.35, 0.28, 0.06, -0.42, -0.32, -0.93);
  B(h, 'RotPatchB', 'SkinDark', 0.3, 0.2, 0.06, 0.4, -0.55, -0.88);
  // visor: whole across the top and the right, smashed out on the lower left (the jaw hangs through the hole)
  B(h, 'Visor', 'Visor', 1.85, 0.72, 0.07, 0, 0.18, -1.08);
  B(h, 'VisorRight', 'Visor', 0.85, 0.62, 0.07, 0.5, -0.48, -1.06, 0, 0, 0.04);
  B(h, 'VisorShard', 'Visor', 0.38, 0.3, 0.07, -0.25, -0.32, -1.07, 0, 0, 0.7);
  B(h, 'VisorRim', 'Polymer', 1.9, 0.1, 0.1, 0, 0.56, -1.08);
  B(h, 'VisorRimSide', 'Polymer', 0.1, 1.3, 0.1, 0.94, -0.12, -1.06);
  B(h, 'VisorCrackA', 'VestEdge', 0.5, 0.06, 0.06, -0.6, 0.42, -1.12, 0, 0, -0.25);
  B(h, 'VisorCrackB', 'VestEdge', 0.4, 0.06, 0.06, 0.55, -0.3, -1.1, 0, 0, 0.6);
    B(h, 'VisorBrokenEdge', 'Hivis', 0.7, 0.06, 0.06, -0.42, -0.18, -1.11, 0, 0, -0.12);
  // snapped chin strap hanging off the left cheek plate
  B(h, 'ChinStrapL', 'Leather', 0.1, 0.7, 0.08, -0.95, -0.85, -0.4, 0.15, 0, 0.1);
  B(h, 'ChinBuckle', 'Steel', 0.18, 0.14, 0.08, -0.94, -1.18, -0.45);
  B(h, 'ChinStrapR', 'Leather', 0.1, 0.5, 0.08, 0.95, -0.7, -0.4);

  // ---------------------------------------------------------------- UpperTorso: stacked riot vest, raised collar, the Core
  const u = P.UpperTorso;
  B(u, 'Shirt', 'Cloth', 4.3, 3.4, 2.6, 0, -0.05, 0);
  B(u, 'Neck', 'SkinDark', 0.9, 0.7, 0.9, 0, 1.85, -0.25);
  B(u, 'VestFront', 'Vest', 4.4, 2.9, 0.35, 0, -0.15, -1.35);
  B(u, 'VestBack', 'Vest', 4.5, 3.1, 0.35, 0, -0.05, 1.35);
  B(u, 'VestBackPlate', 'VestEdge', 3.2, 2.0, 0.14, 0, 0.1, 1.58);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'VestSide', 'Vest', 0.3, 2.6, 2.5, s * 2.22, -0.25, 0);
    B(u, n + 'VestStrap', 'Tape', 0.08, 0.3, 2.3, s * 2.39, -0.9, 0);
    B(u, n + 'VestBuckle', 'Steel', 0.1, 0.36, 0.36, s * 2.42, -0.9, -0.6);
    B(u, n + 'ShoulderStrap', 'Vest', 1.0, 0.3, 2.9, s * 1.2, 1.55, 0);
    // stacked pauldrons: three layered plates per shoulder, the top one widest (the square T silhouette)
    B(u, n + 'PauldronTop', 'Vest', 2.1, 0.55, 2.6, s * 2.3, 1.78, 0.02, 0, 0, -s * 0.16);
    B(u, n + 'PauldronTopEdge', 'VestEdge', 2.1, 0.12, 0.12, s * 2.3, 1.8, -1.33, 0, 0, -s * 0.16);
    B(u, n + 'PauldronMid', 'Vest', 1.7, 0.5, 2.45, s * 2.85, 1.28, 0.02, 0, 0, -s * 0.42);
    B(u, n + 'PauldronMidEdge', 'VestEdge', 1.7, 0.12, 0.1, s * 2.85, 1.3, -1.25, 0, 0, -s * 0.42);
    B(u, n + 'PauldronLow', 'Vest', 1.3, 0.45, 2.3, s * 3.2, 0.75, 0.02, 0, 0, -s * 0.58);
    B(u, n + 'PauldronLowEdge', 'Hivis', 1.3, 0.1, 0.08, s * 3.2, 0.77, -1.17, 0, 0, -s * 0.58);
    B(u, n + 'PauldronRivetF', 'Steel', 0.14, 0.14, 0.1, s * 2.0, 1.83, -1.28);
    B(u, n + 'PauldronRivetB', 'Steel', 0.14, 0.14, 0.1, s * 2.0, 1.83, 1.3);
    B(u, n + 'PauldronStrap', 'Tape', 0.3, 0.12, 2.55, s * 2.6, 1.55, 0.02, 0, 0, -s * 0.3);
    // raised collar plates (the guard's chin is buried in them)
    B(u, n + 'Collar', 'Vest', 1.25, 0.75, 0.3, s * 0.95, 1.9, -0.95, -0.2, s * 0.35, 0);
    B(u, n + 'CollarEdge', 'VestEdge', 1.25, 0.08, 0.32, s * 0.95, 2.27, -0.98, -0.2, s * 0.35, 0);
    // side reflective tape + seams
    B(u, n + 'SideTape', 'Hivis', 0.06, 0.25, 2.2, s * 2.39, 0.3, 0);
    B(u, n + 'FrontSeam', 'Tape', 0.06, 2.6, 0.06, s * 1.75, -0.2, -1.54);
  }
  B(u, 'CollarBack', 'Vest', 3.2, 1.0, 0.4, 0, 1.95, 1.05, 0.2, 0, 0);
  B(u, 'CollarBackEdge', 'VestEdge', 3.2, 0.1, 0.42, 0, 2.45, 1.13, 0.2, 0, 0);
  // SECURITY bands: across the back, across the chest + belly
  B(u, 'BackBand', 'Hivis', 3.8, 0.5, 0.06, 0, 0.75, 1.67);
  B(u, 'BackBandText', 'Tape', 3.0, 0.22, 0.06, 0, 0.75, 1.7);
  B(u, 'BackBandLow', 'Hivis', 4.0, 0.22, 0.06, 0, -1.15, 1.55);
  B(u, 'ChestBand', 'Hivis', 4.3, 0.26, 0.06, 0, -1.05, -1.55);
  B(u, 'ChestBandWorn', 'VestEdge', 0.7, 0.27, 0.07, -1.2, -1.05, -1.56);
  // radio on the left chest (antenna up past the collar), coiled cord to the shoulder
  B(u, 'Radio', 'Polymer', 0.65, 0.95, 0.38, -1.35, 0.75, -1.72);
  B(u, 'RadioGrille', 'Tape', 0.5, 0.4, 0.06, -1.35, 0.6, -1.92);
  B(u, 'RadioAntenna', 'Polymer', 0.1, 0.9, 0.1, -1.55, 1.65, -1.72);
  S(u, 'RadioAntennaTip', 'Polymer', 0.09, -1.55, 2.1, -1.72);
  C(u, 'RadioKnob', 'SteelDark', 0.1, 0.14, -1.2, 1.29, -1.72);
  S(u, 'RadioLED', 'Code', 0.07, -1.05, 1.1, -1.92);
  B(u, 'RadioClip', 'Steel', 0.3, 0.2, 0.1, -1.35, 1.28, -1.6);
  [0, 1, 2, 3].forEach((i) => B(u, 'RadioCord' + i, 'Tape', 0.08, 0.08, 0.12, -1.7 - i * 0.12, 1.0 + i * 0.18, -1.68));
  // badge + ID card on the right chest
  B(u, 'Badge', 'Brass', 0.42, 0.5, 0.07, 1.45, 0.95, -1.56);
  B(u, 'BadgeCentre', 'Steel', 0.18, 0.18, 0.07, 1.45, 0.98, -1.6);
  B(u, 'IDCard', 'Hivis', 0.42, 0.58, 0.06, 1.0, 0.35, -1.57, 0, 0, 0.12);
  B(u, 'IDPhoto', 'Navy', 0.18, 0.22, 0.06, 0.94, 0.45, -1.6, 0, 0, 0.12);
  B(u, 'IDClip', 'Steel', 0.14, 0.18, 0.08, 1.03, 0.68, -1.6);
  // the ACCESS CODE reader clipped into the vest = the weak spot (round lens over a keypad, the case cracked)
  const cx = -0.05, cy = -0.15;
  B(u, 'CoreCase', 'SteelDark', 1.25, 1.35, 0.32, cx, cy, -1.62);
  B(u, 'CoreCaseEdge', 'Steel', 1.3, 0.12, 0.34, cx, cy + 0.68, -1.62);
  S(u, 'CoreSac', 'Polymer', 0.5, cx, cy + 0.2, -1.52);
  C(u, 'CoreBezel', 'Steel', 0.52, 0.12, cx, cy + 0.2, -1.8, PI2, 0, 0);
  S(u, 'Core', 'Code', 0.42, cx, cy + 0.2, -1.84);
  for (let r = 0; r < 2; r++) for (let c = 0; c < 3; c++) B(u, `CoreKey${r}${c}`, 'Polymer', 0.2, 0.12, 0.08, cx - 0.3 + c * 0.3, cy - 0.38 - r * 0.18, -1.8);
  B(u, 'CoreCrack', 'Hivis', 0.06, 0.5, 0.06, cx + 0.5, cy + 0.35, -1.8, 0, 0, 0.4);
  B(u, 'CoreLanyard', 'Tape', 0.08, 0.6, 0.06, cx + 0.45, cy + 0.95, -1.62, 0, 0, -0.3);
  // the rip: the vest + shirt torn open over the right ribs (rotted skin, bone)
  B(u, 'RipSkinTear', 'SkinDark', 1.0, 1.1, 0.08, 1.62, -0.75, -1.5);
  [0, 1, 2].forEach((i) => B(u, 'Rib' + i, 'Bone', 0.75, 0.1, 0.1, 1.62, -0.45 - i * 0.28, -1.56, 0, 0, -0.15));
  B(u, 'RipFlapTop', 'Vest', 0.8, 0.3, 0.1, 1.7, -0.12, -1.58, 0, 0, 0.35);
  B(u, 'RipFlapHang', 'Vest', 0.4, 0.55, 0.1, 1.25, -1.15, -1.6, 0, 0, -0.4);
  // back: a utility pouch and a torn strap
  B(u, 'BackPouch', 'Vest', 1.3, 0.8, 0.45, -0.9, -0.85, 1.72);
  B(u, 'BackPouchFlap', 'VestEdge', 1.32, 0.25, 0.47, -0.9, -0.5, 1.72);
  B(u, 'BackTear', 'SkinDark', 0.7, 0.5, 0.06, 1.1, -0.55, 1.58);

  // ---------------------------------------------------------------- LowerTorso: duty belt, holstered spare baton
  const l = P.LowerTorso;
  B(l, 'Hips', 'Navy', 3.0, 1.05, 2.05);
  B(l, 'DutyBelt', 'Leather', 3.3, 0.42, 2.3, 0, 0.25, 0);
  B(l, 'BeltBuckle', 'Steel', 0.5, 0.36, 0.1, 0, 0.25, -1.18);
  B(l, 'BeltKeeperL', 'Steel', 0.12, 0.44, 2.32, -0.85, 0.25, 0);
  B(l, 'BeltKeeperR', 'Steel', 0.12, 0.44, 2.32, 0.85, 0.25, 0);
  B(l, 'MagPouchA', 'Leather', 0.4, 0.6, 0.35, -0.55, 0.05, -1.3);
  B(l, 'MagPouchB', 'Leather', 0.4, 0.6, 0.35, -0.98, 0.05, -1.28);
  B(l, 'CuffCase', 'Leather', 0.55, 0.45, 0.4, 0.75, 0.1, -1.3);
  B(l, 'CuffSnap', 'Steel', 0.2, 0.1, 0.08, 0.75, 0.3, -1.5);
  B(l, 'PepperCan', 'Polymer', 0.3, 0.55, 0.3, 1.25, 0.0, -1.1);
  B(l, 'RadioPouch', 'Leather', 0.5, 0.6, 0.4, 1.55, 0.05, 0.4);
  // spare baton hanging through a ring on the left hip
  C(l, 'HolsterRing', 'Steel', 0.22, 0.1, -1.72, 0.2, -0.2);
  C(l, 'HolsterBaton', 'SteelDark', 0.13, 1.8, -1.75, -0.4, -0.2);
  C(l, 'HolsterBatonGrip', 'Rubber', 0.17, 0.6, -1.75, 0.55, -0.2);
  B(l, 'CrotchPlate', 'Vest', 0.9, 0.7, 0.25, 0, -0.45, -1.12, 0.1, 0, 0);
  B(l, 'SeatTear', 'SkinDark', 0.6, 0.35, 0.06, 0.5, -0.25, 1.04);

  // ---------------------------------------------------------------- Arms: armoured sleeves, gloves, torch + baton fists
  for (const s of [-1, 1]) {
    const n = N(s);
    const ua = P[n + 'UpperArm'];
    B(ua, 'Sleeve', 'Cloth', 1.5, 2.85, 1.5);
    B(ua, 'BicepGuard', 'Vest', 0.4, 1.7, 1.55, s * 0.7, 0.2, 0);
    B(ua, 'BicepGuardEdge', 'VestEdge', 0.42, 0.1, 1.57, s * 0.7, 1.05, 0);
    B(ua, 'BicepStrapTop', 'Tape', 1.56, 0.16, 1.56, 0, 0.6, 0);
    B(ua, 'BicepStrapLow', 'Tape', 1.56, 0.16, 1.56, 0, -0.4, 0);
    B(ua, 'ArmBand', 'Hivis', 1.54, 0.28, 1.54, 0, -1.0, 0);
    B(ua, 'ShoulderPatch', 'Hivis', 0.06, 0.5, 0.5, s * 0.92, 0.35, -0.3);
    if (s > 0) { // right sleeve ripped: rotted arm through it
      B(ua, 'SleeveTear', 'SkinDark', 0.6, 0.9, 0.06, 0.1, -0.55, -0.77);
      B(ua, 'SleeveRag', 'Cloth', 0.35, 0.5, 0.08, -0.2, -1.2, -0.78, 0, 0, 0.3);
    }
    const la = P[n + 'LowerArm'];
    B(la, 'Forearm', 'Cloth', 1.4, 2.95, 1.4);
    B(la, 'Vambrace', 'Vest', 1.58, 1.9, 1.52, 0, -0.3, -0.02);
    B(la, 'VambraceRidge', 'VestEdge', 0.3, 1.9, 0.14, 0, -0.3, -0.8);
    B(la, 'VambraceStrapA', 'Tape', 1.62, 0.16, 1.56, 0, 0.35, 0);
    B(la, 'VambraceStrapB', 'Tape', 1.62, 0.16, 1.56, 0, -0.95, 0);
    B(la, 'ElbowCap', 'VestEdge', 1.3, 0.75, 0.5, 0, 1.15, 0.6);
    B(la, 'ElbowCapRivet', 'Steel', 0.16, 0.16, 0.08, 0, 1.15, 0.87);
    B(la, 'GloveCuff', 'Glove', 1.52, 0.45, 1.52, 0, -1.33, 0);
    B(la, 'GloveCuffStrap', 'Tape', 1.56, 0.12, 1.56, 0, -1.2, 0);
    const hd = P[n + 'Hand'];
    B(hd, 'Palm', 'Glove', 1.25, 0.7, 1.05, 0, 0.3, 0.05);
    B(hd, 'KnuckleGuard', 'VestEdge', 0.3, 0.75, 1.0, s * 0.68, 0.0, -0.05);
  }
  // left fist: the TORCH held overhand, shaft through the fist, lens forward (the beam sweeps with his arm)
  const lh = P.LeftHand;
  bake(lh, [0, -0.25, -0.1], [0, 0, 0], (k) => {
    B(k, 'Fist', 'Glove', 1.1, 0.7, 1.0, 0, 0.05, 0.1);
    [-0.3, -0.1, 0.1, 0.3].forEach((z, i) => B(k, 'Finger' + i, 'Glove', 0.95, 0.24, 0.2, 0.05, -0.15, z + 0.1));
    B(k, 'Thumb', 'Glove', 0.34, 0.3, 0.6, 0.55, -0.18, -0.25);
    C(k, 'TorchBody', 'Torch', 0.22, 2.3, 0, -0.25, -0.35, PI2, 0, 0);
    [0.25, 0.05, -0.15].forEach((z, i) => C(k, 'TorchKnurl' + i, 'SteelDark', 0.24, 0.08, 0, -0.25, z, PI2, 0, 0));
    C(k, 'TorchTail', 'SteelDark', 0.25, 0.22, 0, -0.25, 0.85, PI2, 0, 0);
    // (no lanyard: it hung 0.7-1.1 studs through the floor in the throw follow-through and the lunge landing)
    C(k, 'TorchNeck', 'Torch', 0.28, 0.3, 0, -0.25, -1.55, PI2, 0, 0);
    C(k, 'TorchHead', 'Torch', 0.36, 0.55, 0, -0.25, -1.9, PI2, 0, 0);
    C(k, 'TorchBezel', 'Steel', 0.4, 0.12, 0, -0.25, -2.2, PI2, 0, 0);
    C(k, 'TorchLens', 'Lamp', 0.31, 0.07, 0, -0.25, -2.25, PI2, 0, 0);
    B(k, 'TorchSwitch', 'Rubber', 0.16, 0.12, 0.3, 0, -0.02, -0.75);
    B(k, 'TorchScratch', 'Steel', 0.06, 0.06, 0.5, 0.2, -0.17, -1.15);
    X(k, 'TorchBeam', 0, -0.25, -2.32); // (game: a SpotLight shining from TorchBack through TorchBeam, BuildModels)
    X(k, 'TorchBack', 0, -0.25, -1.0);
  });
  // right fist round the baton's grip; the BATON itself is its own group (thrown: the game copies it off his hand)
  const rh = P.RightHand, grip = [0, -0.25, -0.1], batonRot = [0.95, 0, -0.12];
  bake(rh, grip, batonRot, (k) => {
    B(k, 'Fist', 'Glove', 1.1, 0.75, 1.05, 0, 0, 0);
    [-0.3, -0.1, 0.1, 0.3].forEach((y, i) => B(k, 'Finger' + i, 'Glove', 0.95, 0.2, 0.24, 0.05, y, -0.55));
    B(k, 'Thumb', 'Glove', 0.32, 0.7, 0.34, -0.58, 0.05, -0.2);
  });
  const bt = T.G(root, 'Baton');
  bake(rh, grip, batonRot, (k) => {
    C(k, 'BatonPommel', 'SteelDark', 0.22, 0.2, 0, 0.62, 0);
    C(k, 'BatonHandle', 'Rubber', 0.23, 1.1, 0, 0.0, 0);
    [0.3, 0.0, -0.3].forEach((y, i) => C(k, 'BatonGripRing' + i, 'Tape', 0.215, 0.07, 0, y, 0));
    C(k, 'BatonCollar0', 'Steel', 0.23, 0.14, 0, -0.62, 0);
    C(k, 'BatonShaft0', 'SteelDark', 0.19, 1.2, 0, -1.25, 0);
    C(k, 'BatonCollar1', 'Steel', 0.2, 0.12, 0, -1.88, 0);
    C(k, 'BatonShaft1', 'SteelDark', 0.16, 1.1, 0, -2.45, 0);
    C(k, 'BatonCollar2', 'Steel', 0.17, 0.12, 0, -3.02, 0);
    C(k, 'BatonShaft2', 'Steel', 0.13, 0.55, 0, -3.3, 0);
    S(k, 'BatonTipBall', 'Steel', 0.2, 0, -3.62, 0);
    for (const s of [-1, 1]) B(k, N(s) + 'BatonProng', 'Steel', 0.06, 0.32, 0.06, s * 0.12, -3.82, 0);
    B(k, 'BatonScuff', 'Hivis', 0.06, 0.5, 0.06, 0.13, -1.3, 0);
    X(k, 'BatonGrip', 0, 0, 0);
    X(k, 'BatonTip', 0, -3.95, 0);
  });
  // (bake put them in the hand group: move the baton's own pieces into the root-space Baton group)
  root.updateMatrixWorld(true);
  for (const c of [...rh.children]) if (/^Baton/.test(c.name)) bt.attach(c);

  // ---------------------------------------------------------------- Legs: cargo trousers, thigh + shin guards, boots
  for (const s of [-1, 1]) {
    const n = N(s);
    const ul = P[n + 'UpperLeg'];
    B(ul, 'Trouser', 'Navy', 1.5, 2.5, 1.5);
    B(ul, 'ThighGuard', 'Vest', 1.45, 1.55, 0.3, 0, 0.35, -0.85, -0.06, 0, 0);
    B(ul, 'ThighGuardEdge', 'VestEdge', 1.47, 0.1, 0.32, 0, 1.1, -0.9, -0.06, 0, 0);
    B(ul, 'ThighStrap', 'Tape', 1.56, 0.14, 1.56, 0, -0.3, 0);
    B(ul, 'CargoPocket', 'NavyDark', 0.12, 0.85, 0.9, s * 0.8, -0.2, 0.05);
    B(ul, 'CargoFlap', 'Navy', 0.14, 0.2, 0.92, s * 0.81, 0.27, 0.05);
    B(ul, 'TrouserSeam', 'NavyDark', 0.06, 2.3, 0.06, s * 0.76, 0, 0.5);
    const ll = P[n + 'LowerLeg'];
    B(ll, 'Shin', 'Navy', 1.3, 2.6, 1.3);
    B(ll, 'KneePad', 'VestEdge', 1.25, 0.75, 0.45, 0, 1.05, -0.72);
    B(ll, 'KneePadStrap', 'Tape', 1.36, 0.14, 1.36, 0, 1.0, 0);
    B(ll, 'ShinGuard', 'Vest', 1.25, 1.55, 0.3, 0, 0.0, -0.75);
    B(ll, 'ShinGuardRidge', 'VestEdge', 0.25, 1.55, 0.1, 0, 0.0, -0.93);
    B(ll, 'BootTop', 'Rubber', 1.42, 0.75, 1.42, 0, -0.95, 0);
    B(ll, 'BootLaceA', 'Tape', 0.6, 0.08, 0.08, 0, -0.75, -0.73);
    B(ll, 'BootLaceB', 'Tape', 0.6, 0.08, 0.08, 0, -1.0, -0.73);
    if (s > 0) { // right trouser leg ripped at the back: the rotted calf
      B(ll, 'CalfTear', 'SkinDark', 0.9, 0.9, 0.06, 0.05, 0.25, 0.68);
      B(ll, 'CalfRag', 'Navy', 0.5, 0.45, 0.08, -0.25, -0.35, 0.7, 0, 0, 0.25);
    }
    const f = P[n + 'Foot'];
    B(f, 'Boot', 'Rubber', 1.4, 0.55, 2.2, 0, 0.05, 0);
    B(f, 'Sole', 'Polymer', 1.5, 0.16, 2.35, 0, -0.27, 0);
    B(f, 'ToeCap', 'Leather', 1.38, 0.42, 0.55, 0, 0.0, -0.9);
    B(f, 'HeelTab', 'Leather', 0.8, 0.35, 0.12, 0, 0.12, 1.12);
    B(f, 'Laces', 'Tape', 0.7, 0.08, 0.7, 0, 0.34, -0.35);
  }
  return root;
}

export const KIT = { NightGuardBoss };
