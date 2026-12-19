// Outbreak — Map 3 (The Lab) boss 4: THE DIRECTOR (round 20, the last boss before Subject Zero; drops the Keycard).
// ~13.6 studs, the CABLE CROWN to ~15.2. The man who ran the lab and wired himself into it: tall and thin in a long pale
// LAB COAT (open, stained, the tails split and torn) over a dark suit and tie; thin glasses, a headset; his shirt torn
// open on a REACTOR IMPLANT bolted into his sternum (cold cyan, Subject Zero's colour) and a SPINE HARNESS whose thick
// cables rise behind his head in a fan (the crown: his silhouette). In his right fist, a reactor CABLE he ripped out of
// the wall: armoured, ribbed, a heavy coupling head with live contacts (his club). On his left hip a coiled cable with a
// grab clamp (his hook). Under it all a corpse: grey skin, sunken face, a torn cheek, cable burns.
// Weak spot: the implant (ONE glowing `Core`, Reactor glow); echoes = the eyes, the one live coupling contact, 1 crown socket.
// Proportions = the Warden's (he runs the Warden brain + clips: Quake two-handed club, Hook whirl, gates).
// Box/Cylinder/Sphere only; 15 R15 groups (local) + root-space `KeyClub` (RightHand motor) and `KeyRing` (LowerTorso
// motor) groups, named as the Warden's so the brain, client and BossPose find them. Brief: brief-director.md.
import { labTools, rig, N, bakeFn, rodFn, hoseFn } from './lab-base.js';

function DirectorBoss(THREE) {
  const T = labTools(THREE, { Skin: 0x7c8287, SkinDark: 0x50565c, Hair: 0x2a2c2f, Glass: 0x9fb4bd, LabCoat: 0xa9b0b2, LabCoatDirty: 0x737a77 }), { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0x22dcff); T.M('Eye').emissiveIntensity = 2.2; T.M('Eye').color.setHex(0xc8f8ff);
  const PI2 = Math.PI / 2;
  const D = {
    head: [2.0, 2.1, 2.0], ut: [5.4, 3.9, 3.0], lt: [3.4, 1.2, 2.4], ua: [1.6, 3.1, 1.6], la: [1.5, 3.2, 1.5],
    hand: [1.6, 1.4, 1.2], ul: [1.5, 2.7, 1.5], ll: [1.3, 2.9, 1.3], foot: [1.4, 0.7, 2.2], legX: 1.0, armA: 0.1, neck: 0.1, headZ: -0.45,
  };
  const { root, P } = rig(T, 'DirectorBoss', D);
  const bake = bakeFn(T, root), rod = rodFn(T), hose = hoseFn(T);

  // ---------------------------------------------------------------- Head: gaunt, slicked back, glasses, headset
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.55, 1.7, 1.65, 0, 0.05, 0);
  B(h, 'Hair', 'Hair', 1.62, 0.45, 1.6, 0, 0.82, 0.1);
  B(h, 'HairBack', 'Hair', 1.62, 1.0, 0.3, 0, 0.35, 0.78);
  B(h, 'HairSideL', 'Hair', 0.12, 0.5, 1.2, -0.8, 0.5, 0.25);
  B(h, 'HairSideR', 'Hair', 0.12, 0.5, 1.2, 0.8, 0.5, 0.25);
  B(h, 'Temples', 'SkinDark', 1.6, 0.5, 0.2, 0, 0.42, -0.74);
  B(h, 'Brow', 'SkinDark', 1.3, 0.16, 0.2, 0, 0.2, -0.85);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'Socket', 'Stitch', 0.42, 0.3, 0.06, s * 0.36, 0.0, -0.84);
    S(h, n + 'Eye', 'Eye', 0.085, s * 0.36, 0.0, -0.86);
    // round-ish glasses: lens + rim + arm to the ear
    B(h, n + 'Lens', 'Glass', 0.46, 0.34, 0.06, s * 0.36, 0.0, -0.95);
    B(h, n + 'RimTop', 'Chrome', 0.5, 0.06, 0.07, s * 0.36, 0.19, -0.95);
    B(h, n + 'RimLow', 'Chrome', 0.5, 0.06, 0.07, s * 0.36, -0.19, -0.95);
    B(h, n + 'RimOut', 'Chrome', 0.06, 0.38, 0.07, s * 0.6, 0.0, -0.95);
    B(h, n + 'GlassArm', 'Chrome', 0.06, 0.06, 0.95, s * 0.8, 0.12, -0.5);
    B(h, n + 'Cheekbone', 'Skin', 0.35, 0.2, 0.25, s * 0.52, -0.3, -0.78);
    B(h, n + 'CheekHollow', 'SkinDark', 0.3, 0.4, 0.12, s * 0.5, -0.55, -0.78);
  }
  B(h, 'Bridge', 'Chrome', 0.26, 0.06, 0.07, 0, 0.08, -0.95);
  B(h, 'LensCrack', 'Stitch', 0.3, 0.06, 0.06, 0.38, 0.05, -0.99, 0, 0, 0.7);
  // a thin face: drawn mouth, a torn left cheek showing the teeth, sunken jaw (no nose)
  B(h, 'Jaw', 'Skin', 1.1, 0.45, 1.1, 0, -0.78, -0.2);
  B(h, 'Mouth', 'Stitch', 0.6, 0.1, 0.06, 0.05, -0.55, -0.84);
  B(h, 'CheekTear', 'SkinDark', 0.4, 0.35, 0.06, -0.42, -0.58, -0.82);
  B(h, 'CheekTeeth', 'Teeth', 0.3, 0.1, 0.06, -0.38, -0.55, -0.85);
  B(h, 'ChinTear', 'SkinDark', 0.3, 0.18, 0.06, 0.25, -0.88, -0.76);
  // headset: band over the hair, a cup on the right ear, a mic boom
  B(h, 'HeadsetBand', 'Polymer', 1.72, 0.12, 0.2, 0, 1.0, 0.15);
  B(h, 'HeadsetCup', 'Polymer', 0.2, 0.55, 0.55, 0.86, 0.15, 0.15);
  B(h, 'HeadsetBoom', 'Polymer', 0.06, 0.06, 0.8, 0.82, -0.28, -0.42, 0.45, 0.2, 0);
  B(h, 'HeadsetMic', 'Polymer', 0.14, 0.14, 0.16, 0.66, -0.47, -0.8);
  // burn scars from the crown cables on the back of the neck
  B(h, 'NapeBurn', 'Scar', 0.8, 0.4, 0.06, 0, -0.55, 0.82);

  // ---------------------------------------------------------------- UpperTorso: suit + open coat, the implant, the harness
  const u = P.UpperTorso;
  B(u, 'Shirt', 'Bandage', 2.2, 3.6, 2.7, 0, -0.05, -0.05);
  B(u, 'Jacket', 'Suit', 4.4, 3.7, 2.8, 0, 0, 0.05);
  for (const s of [-1, 1]) B(u, N(s) + 'JacketFront', 'Suit', 0.75, 3.6, 0.1, s * 1.05, -0.1, -1.42);
  // the coat: shoulders, back, the two front panels (open, the jacket and shirt between them), lapels, collar
  B(u, 'CoatShoulders', 'LabCoat', 5.25, 0.55, 3.05, 0, 1.72, 0.0);
  B(u, 'CoatBack', 'LabCoat', 5.1, 3.8, 0.18, 0, -0.05, 1.5);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'CoatSide', 'LabCoat', 0.18, 3.8, 3.0, s * 2.55, -0.05, 0);
    B(u, n + 'CoatFront', 'LabCoat', 1.2, 3.8, 0.18, s * 2.0, -0.05, -1.5);
    B(u, n + 'Lapel', 'LabCoat', 0.6, 1.9, 0.16, s * 1.3, 0.9, -1.6, 0, 0, s * 0.3);
    B(u, n + 'CoatEdgeDirt', 'LabCoatDirty', 0.14, 2.2, 0.19, s * 1.42, -0.85, -1.5);
    B(u, n + 'LapelShade', 'LabCoatDirty', 0.12, 1.8, 0.17, s * 1.05, 0.9, -1.61, 0, 0, s * 0.3);
    B(u, n + 'Collar', 'LabCoat', 1.1, 0.6, 0.2, s * 0.7, 2.05, -0.6, -0.35, s * 0.55, 0);
    B(u, n + 'JacketLapel', 'Suit', 0.4, 1.4, 0.12, s * 0.6, 0.9, -1.45, 0, 0, s * 0.3);
    B(u, n + 'CoatSeam', 'LabCoatDirty', 0.08, 3.7, 0.08, s * 2.62, -0.05, -0.9);
    B(u, n + 'Pocket', 'LabCoatDirty', 0.75, 0.6, 0.08, s * 2.0, -1.1, -1.62);
  }
  B(u, 'PenPocketPens', 'Chrome', 0.06, 0.35, 0.06, -2.15, 0.6, -1.66);
  B(u, 'PenPocketPensB', 'Polymer', 0.06, 0.3, 0.06, -2.0, 0.58, -1.66);
  B(u, 'Stain', 'LabCoatDirty', 0.9, 0.9, 0.06, 2.05, -1.45, -1.62);
  B(u, 'CoatBackVentTop', 'LabCoatDirty', 0.1, 1.4, 0.2, 0, -1.2, 1.55);
  B(u, 'CoatBackBelt', 'LabCoat', 2.4, 0.3, 0.12, 0, -1.6, 1.62);
  C(u, 'CoatBackButtonL', 'Chrome', 0.08, 0.06, -1.0, -1.6, 1.7, PI2, 0, 0);
  C(u, 'CoatBackButtonR', 'Chrome', 0.08, 0.06, 1.0, -1.6, 1.7, PI2, 0, 0);
  B(u, 'StainBack', 'LabCoatDirty', 1.6, 1.2, 0.06, -0.7, -1.2, 1.62);
  // tie (pulled loose), the shirt torn open round the implant
  B(u, 'TieKnot', 'Steel', 0.3, 0.25, 0.12, 0.05, 1.45, -1.42);
  B(u, 'Tie', 'Steel', 0.32, 1.3, 0.08, 0.15, 0.65, -1.42, 0, 0, -0.12);
  B(u, 'ShirtTearL', 'Bandage', 0.4, 0.9, 0.08, -0.55, -0.35, -1.42, 0, 0, 0.3);
  B(u, 'ShirtTearR', 'Bandage', 0.35, 0.7, 0.08, 0.6, -0.45, -1.42, 0, 0, -0.35);
  B(u, 'ChestSkin', 'SkinDark', 1.2, 1.4, 0.1, 0, -0.55, -1.38);
  // the reactor implant: a steel ring bolted to the ribs, a cyan cell in it (the Core), feed cables down to the belt
  C(u, 'ImplantRing', 'SteelDark', 0.62, 0.22, 0, -0.5, -1.45, PI2, 0, 0);
  C(u, 'ImplantRim', 'Chrome', 0.5, 0.24, 0, -0.5, -1.47, PI2, 0, 0);
  S(u, 'CoreSac', 'Polymer', 0.42, 0, -0.5, -1.32);
  S(u, 'Core', 'Reactor', 0.38, 0, -0.5, -1.55);
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3;
    S(u, 'ImplantBolt' + i, 'Chrome', 0.07, Math.cos(a) * 0.6, -0.5 + Math.sin(a) * 0.6, -1.6);
  }
  rod(u, 'ImplantFeedL', 'Cable', 0.09, [-0.4, -0.9, -1.5], [-0.75, -1.85, -1.42]);
  rod(u, 'ImplantFeedR', 'Cable', 0.09, [0.4, -0.9, -1.5], [0.7, -1.85, -1.42]);
  // ID badge on a lanyard
  B(u, 'Lanyard', 'Polymer', 0.08, 1.3, 0.06, 1.2, 0.5, -1.45, 0, 0, -0.15);
  B(u, 'Badge', 'Hivis', 0.45, 0.6, 0.06, 1.0, -0.25, -1.45);
  B(u, 'BadgePhoto', 'SkinDark', 0.2, 0.22, 0.06, 0.92, -0.15, -1.49);
  B(u, 'BadgeStripe', 'Steel', 0.4, 0.08, 0.06, 1.0, -0.45, -1.49);
  // the SPINE HARNESS + CABLE CROWN: a steel spine plate through the coat, sockets, five cables arcing up in a fan
  B(u, 'SpinePlate', 'SteelDark', 0.9, 3.2, 0.3, 0, 0.1, 1.68);
  for (let i = 0; i < 4; i++) B(u, 'SpineRib' + i, 'Chrome', 1.3, 0.16, 0.34, 0, 1.2 - i * 0.75, 1.72);
  const crown = [
    // socket on the plate, two control points, the end (cables rise behind the head, fanning out)
    [-0.3, 1.6, 1.85, -1.1, 3.0, 2.2, -1.9, 3.9, 1.8, -2.15, 4.25, 1.2],
    [0.3, 1.6, 1.85, 1.1, 3.0, 2.2, 1.9, 3.9, 1.8, 2.15, 4.25, 1.2],
    [-0.2, 0.9, 1.88, -0.7, 2.9, 2.55, -1.0, 4.4, 2.2, -1.05, 4.9, 1.6],
    [0.2, 0.9, 1.88, 0.7, 2.9, 2.55, 1.0, 4.4, 2.2, 1.05, 4.9, 1.6],
    [0, 0.2, 1.9, 0, 2.7, 2.75, 0, 4.6, 2.35, 0, 5.25, 1.75],
  ];
  crown.forEach((c, i) => {
    C(u, 'CrownSocket' + i, 'Chrome', 0.24, 0.3, c[0], c[1], c[2], PI2, 0, 0);
    hose(u, 'Crown' + i, 'Cable', 0.17, [[c[0], c[1], c[2] + 0.1], [c[3], c[4], c[5]], [c[6], c[7], c[8]], [c[9], c[10], c[11]]], 'SteelDark', 0.5);
    C(u, 'CrownPlug' + i, 'Chrome', 0.22, 0.32, c[9], c[10], c[11]);
    if (i === 4) S(u, 'CrownLight', 'Reactor', 0.14, c[9], c[10] + 0.2, c[11]); // the echo: one live plug on top
    else B(u, 'CrownPin' + i, 'Brass', 0.08, 0.22, 0.08, c[9], c[10] + 0.25, c[11]);
  });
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
  B(l, 'TabletHolster', 'Polymer', 0.2, 1.0, 0.8, 1.75, -0.1, 0.2);
  B(l, 'Tablet', 'SteelDark', 0.12, 0.95, 0.7, 1.9, 0.05, 0.2);
  B(l, 'TabletScreen', 'Glass', 0.06, 0.75, 0.55, 1.97, 0.05, 0.2);

  // ---------------------------------------------------------------- Arms: coat sleeves, cuffs, grey hands
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Sleeve', 'LabCoat', 1.6, 3.1, 1.6);
    B(ua, 'SleeveFold', 'LabCoatDirty', 1.64, 0.14, 1.64, 0, -0.6, 0);
    B(ua, 'ShoulderSeam', 'LabCoatDirty', 1.64, 0.1, 1.64, 0, 1.35, 0);
    B(la, 'Sleeve', 'LabCoat', 1.5, 2.6, 1.5, 0, 0.3, 0);
    B(la, 'Cuff', 'LabCoatDirty', 1.58, 0.35, 1.58, 0, -0.95, 0);
    B(la, 'ShirtCuff', 'Bandage', 1.2, 0.25, 1.2, 0, -1.2, 0);
    B(la, 'Wrist', 'Skin', 1.0, 0.5, 1.0, 0, -1.45, 0);
    if (s < 0) { // left sleeve torn back: cable burns up the forearm, a wristwatch
      B(la, 'SleeveTear', 'SkinDark', 0.6, 0.8, 0.06, -0.25, -0.2, -0.76);
      B(la, 'Burn', 'Scar', 0.4, 0.5, 0.06, -0.25, -0.15, -0.79);
      B(la, 'Watch', 'Chrome', 1.05, 0.22, 1.05, 0, -1.4, 0);
    }
  }
  // left hand open (it takes the cable's tail in the two-handed swing)
  {
    const hd = P.LeftHand;
    B(hd, 'Palm', 'Skin', 1.15, 0.75, 0.9, 0, 0.3, 0);
    B(hd, 'Knuckles', 'SkinDark', 1.2, 0.2, 0.95, 0, -0.05, 0);
    [-0.42, -0.14, 0.14, 0.42].forEach((x, i) => B(hd, 'Finger' + i, 'Skin', 0.26, 0.75, 0.3, x, -0.45, -0.1, 0.3, 0, 0));
    B(hd, 'Thumb', 'Skin', 0.3, 0.6, 0.32, 0.62, 0.05, -0.3, 0, 0, 0.35);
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

  // ---------------------------------------------------------------- Legs: suit trousers, the long coat tails, shoes
  for (const s of [-1, 1]) {
    const n = N(s), cn = s < 0 ? 'L' : 'R', ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Suit', 1.4, 2.7, 1.4);
    B(ul, 'Crease', 'Hair', 0.07, 2.5, 0.06, 0, 0, -0.71);
    B(ll, 'Shin', 'Suit', 1.2, 2.9, 1.2);
    B(ll, 'Crease', 'Hair', 0.07, 2.6, 0.06, 0, 0, -0.61);
    B(ll, 'TrouserHem', 'Hair', 1.24, 0.2, 1.24, 0, -1.35, 0);
    if (s > 0) {
      B(ll, 'TrouserTear', 'SkinDark', 0.5, 0.6, 0.06, 0.2, 0.3, -0.61);
      B(ll, 'TearFlap', 'Suit', 0.45, 0.25, 0.07, 0.25, -0.05, -0.63, 0, 0, 0.3);
    }
    B(f, 'Shoe', 'Polymer', 1.25, 0.5, 2.05, 0, 0.0, -0.05);
    B(f, 'Toe', 'Polymer', 1.1, 0.4, 0.4, 0, -0.04, -1.15);
    B(f, 'Sole', 'Rubber', 1.3, 0.14, 2.2, 0, -0.27, -0.05);
    // coat skirt per leg (split at the back, open at the front, longer at the back)
    B(ul, 'CoatSkirtBack' + cn, 'LabCoat', 1.95, 2.7, 0.14, -s * 0.03, 0, 1.2);
    B(ul, 'CoatSkirtSide' + cn, 'LabCoat', 0.14, 2.7, 2.4, s * 0.98, 0, 0);
    B(ul, 'CoatSkirtFront' + cn, 'LabCoat', 0.9, 2.7, 0.14, s * 0.55, 0, -1.2);
    B(ll, 'CoatTailBack' + cn, 'LabCoat', 2.0, 1.9, 0.14, -s * 0.03, 0.55, 1.25, -0.1, 0, 0);
    B(ll, 'CoatTailSide' + cn, 'LabCoat', 0.14, 1.8, 2.3, s * 1.02, 0.6, 0.05, 0, 0, s * 0.08);
    B(ll, 'CoatTailFront' + cn, 'LabCoat', 0.85, 1.6, 0.14, s * 0.6, 0.7, -1.2, 0.08, 0, 0);
    B(ll, 'CoatHemDirt' + cn, 'LabCoatDirty', 2.02, 0.35, 0.16, -s * 0.03, -0.25, 1.33, -0.1, 0, 0);
    B(ll, 'CoatHemDirtSide' + cn, 'LabCoatDirty', 0.16, 0.3, 2.3, s * 1.06, -0.2, 0.05, 0, 0, s * 0.08);
    B(ll, 'CoatFray' + cn, 'LabCoat', 0.5, 0.35, 0.12, s * 0.45, -0.5, 1.35, -0.1, 0, s * 0.3);
    B(ul, 'CoatVent' + cn, 'LabCoatDirty', 0.1, 2.7, 0.16, -s * 0.98, 0, 1.22);
    B(ll, 'CoatHemDirtFront' + cn, 'LabCoatDirty', 0.88, 0.3, 0.16, s * 0.6, 0.0, -1.24, 0.08, 0, 0);
    B(ul, 'CoatSkirtStain' + cn, 'LabCoatDirty', 0.7, 0.8, 0.16, s * 0.4, -0.7, 1.22);
  }

  // ---------------------------------------------------------------- KEY RING (the hook): a coiled cable + grab clamp at the left hip
  // (behind the left hip, clear of the arm swing: in front of it the coil went 0.67 into the sleeve on the Quake and the
  // clip into the jacket on the sweep, review 2026-12-19)
  const kr = T.G(root, 'KeyRing'), c = [-2.62, 5.2, 1.12], r = 0.8; // (0.17 out + back: the coil grazed the thigh 0.21 in the hook stances)
  B(kr, 'RingClip', 'SteelDark', 0.4, 0.34, 0.14, -1.75, 7.15, 1.2);
  rod(kr, 'RingStrap', 'Cable', 0.08, [-1.8, 7.0, 1.15], [-2.45, 5.95, 1.17]);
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
