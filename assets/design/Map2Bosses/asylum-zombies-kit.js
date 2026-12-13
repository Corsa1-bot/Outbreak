// Outbreak — Map 2 (Blackwell Asylum) zombies: NurseZombie, StraitjacketZombie, VentCrawlerZombie, SleeperZombie.
// Normal-zombie scale (~6 studs, like the Map 1 Feral). Box/Cylinder/Sphere only; 15 R15 groups from rig(), no extra groups, no Core.
import { tools, rig, lit, N } from './asylum-base.js';

const ZSKIN = { Skin: 0x6f7764, SkinDark: 0x474d40 };
// shared helpers bound to a tool set
const helpers = (T, root) => {
  const UP = new T.THREE.Vector3(0, 1, 0);
  const rod = (g, n, m, r, a, b) => {
    const d = new T.THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    const o = T.C(g, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
  // build in a rotated temp frame, then bake the meshes flat into the part group
  const bake = (part, pos, rot, build) => {
    const t = T.G(part, '_tmp', ...pos, ...rot); build(t);
    root.updateMatrixWorld(true);
    for (const c of [...t.children]) part.attach(c);
    part.remove(t);
  };
  return { rod, bake };
};

// =========================================================================
// NurseZombie — 1940s asylum nurse, gauze-wrapped face, starched cap, navy cape, glowing serum bottle held like a lantern.
// Weak, heals nearby zombies. Glow: the Serum in the bottle (+ a dim milky eye).
// =========================================================================
function NurseZombie(THREE) {
  const T = lit(tools(THREE, { ...ZSKIN, Eye: 0xd3d8cc, Scrubs: 0x9eabb2, ClothDark: 0x25293a, Hair: 0x2a2520, Canvas: 0xe0dccd, Serum: 0xa88cff }), { Serum: [0x6a32ff, 2.8] }),
    { B, C, S } = T;
  T.M('Eye').emissive.setHex(0x5c6660); T.M('Eye').emissiveIntensity = 0.5;
  const PI2 = Math.PI / 2;
  const D = {
    head: [1.1, 1.2, 1.1], ut: [1.8, 1.6, 1.0], lt: [1.8, 0.5, 1.0], ua: [0.75, 1.2, 0.75], la: [0.7, 1.25, 0.7],
    hand: [0.7, 0.45, 0.5], ul: [0.8, 1.2, 0.8], ll: [0.7, 1.3, 0.7], foot: [0.7, 0.35, 1.1], legX: 0.45, armA: 0.22, neck: -0.1, headZ: -0.15,
  };
  const { root, P } = rig(T, 'NurseZombie', D);
  const { rod, bake } = helpers(T, root);

  // Head — gauze over the face, one milky eye, hair bun, tall starched folded cap; tilted
  bake(P.Head, [0, -0.05, -0.05], [0.1, 0, 0.2], (h) => {
    B(h, 'Skull', 'Skin', 0.88, 0.92, 0.9, 0, 0.04, 0.04);
    B(h, 'Brow', 'SkinDark', 0.88, 0.1, 0.14, 0, 0.27, -0.42);
    B(h, 'EyeSocket', 'SkinDark', 0.22, 0.14, 0.05, 0.2, 0.13, -0.45);
    S(h, 'Eye', 'Eye', 0.06, 0.2, 0.13, -0.47);
    B(h, 'Nose', 'SkinDark', 0.14, 0.18, 0.1, 0.02, -0.02, -0.5);
    B(h, 'GauzeJaw', 'Bandage', 0.94, 0.36, 0.96, 0, -0.3, 0.02);
    B(h, 'GauzeMouth', 'Bandage', 0.98, 0.16, 0.98, 0, -0.08, 0.02, 0.04, 0, -0.06);
    B(h, 'GauzeEye', 'Bandage', 0.56, 0.2, 0.08, -0.18, 0.13, -0.47, 0, 0, 0.18);
    B(h, 'GauzeCross', 'CanvasDirty', 0.96, 0.12, 0.96, 0, 0.2, 0.02, 0.1, 0, 0.12);
    B(h, 'GauzeChin', 'CanvasDirty', 0.5, 0.14, 0.08, 0.1, -0.4, -0.5, 0, 0, -0.1);
    B(h, 'GauzeEnd', 'Bandage', 0.12, 0.3, 0.06, 0.36, -0.6, -0.28, 0, 0, 0.15);
    B(h, 'GauzeStain', 'CanvasDirty', 0.2, 0.1, 0.06, -0.05, -0.12, -0.5);
    for (const s of [-1, 1]) {
      B(h, N(s) + 'Hair', 'Hair', 0.08, 0.5, 0.7, s * 0.46, 0.15, 0.12);
      B(h, N(s) + 'Ear', 'SkinDark', 0.08, 0.2, 0.14, s * 0.48, 0.0, 0.05);
      B(h, N(s) + 'CapWing', 'Canvas', 0.1, 0.48, 0.5, s * 0.44, 0.78, 0.05, 0, 0, -s * 0.28);
    }
    B(h, 'HairBack', 'Hair', 0.84, 0.6, 0.1, 0, 0.2, 0.5);
    B(h, 'HairBun', 'Hair', 0.46, 0.36, 0.26, 0, 0.12, 0.62);
    B(h, 'CapBand', 'Canvas', 0.96, 0.2, 0.88, 0, 0.54, 0.05);
    B(h, 'CapStripe', 'ClothDark', 0.98, 0.07, 0.07, 0, 0.6, -0.41);
    B(h, 'CapFront', 'Canvas', 0.82, 0.58, 0.12, 0, 0.88, -0.14, -0.18, 0, 0);
    B(h, 'CapBack', 'Canvas', 0.72, 0.48, 0.1, 0, 0.82, 0.26, 0.22, 0, 0);
    B(h, 'CapCrease', 'Canvas', 0.76, 0.08, 0.36, 0, 1.13, 0.06);
    B(h, 'CapFold', 'CanvasDirty', 0.06, 0.5, 0.06, 0, 0.88, -0.22, -0.18, 0, 0);
    B(h, 'CapPin', 'Steel', 0.2, 0.06, 0.06, 0.25, 0.66, -0.44);
  });

  // UpperTorso — pale dress, white bib apron, short navy cape, fob watch; slight hunch
  const u = P.UpperTorso;
  B(u, 'Dress', 'Scrubs', 1.5, 1.55, 0.84, 0, -0.02, 0.02);
  B(u, 'Hunch', 'Scrubs', 1.3, 0.6, 0.3, 0, 0.42, 0.32);
  B(u, 'Neck', 'Skin', 0.38, 0.36, 0.38, 0, 0.78, -0.12);
  B(u, 'NeckRot', 'SkinDark', 0.2, 0.2, 0.06, 0.08, 0.8, -0.32);
  B(u, 'Collar', 'Canvas', 0.62, 0.12, 0.52, 0, 0.66, -0.1);
  B(u, 'CapeYoke', 'ClothDark', 1.86, 0.2, 1.06, 0, 0.72, 0);
  B(u, 'CapeBack', 'ClothDark', 1.78, 0.8, 0.07, 0, 0.32, 0.54);
  B(u, 'CapeHemFray', 'ClothDark', 0.34, 0.16, 0.07, -0.45, -0.14, 0.55, 0, 0, 0.2);
  B(u, 'CapeHemFrayB', 'ClothDark', 0.26, 0.14, 0.07, 0.5, -0.12, 0.55, 0, 0, -0.15);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'CapeFront', 'ClothDark', 0.5, 0.58, 0.07, s * 0.62, 0.38, -0.5, 0, 0, -s * 0.1);
    B(u, n + 'CapeSide', 'ClothDark', 0.07, 0.62, 1.04, s * 0.93, 0.38, 0);
    B(u, n + 'CapeClasp', 'Brass', 0.12, 0.1, 0.06, s * 0.16, 0.58, -0.55);
    B(u, n + 'BibStrap', 'Canvas', 0.14, 0.3, 0.06, s * 0.3, 0.52, -0.47);
    B(u, n + 'SideSeam', 'Stitch', 0.06, 1.1, 0.06, s * 0.76, -0.25, 0.05);
  }
  B(u, 'CapeChain', 'Brass', 0.22, 0.06, 0.06, 0, 0.58, -0.56);
  B(u, 'Bib', 'Canvas', 0.78, 0.86, 0.06, 0, -0.08, -0.45);
  B(u, 'BibGrime', 'CanvasDirty', 0.32, 0.28, 0.06, -0.18, -0.35, -0.47);
  B(u, 'BibStain', 'CanvasDirty', 0.16, 0.2, 0.06, 0.2, 0.1, -0.47);
  C(u, 'FobWatch', 'Chrome', 0.11, 0.06, 0.55, 0.0, -0.46, PI2, 0, 0);
  C(u, 'FobFace', 'Bone', 0.08, 0.06, 0.55, 0.0, -0.49, PI2, 0, 0);
  B(u, 'FobPin', 'Brass', 0.14, 0.08, 0.06, 0.55, 0.22, -0.46);
  B(u, 'FobChain', 'Steel', 0.06, 0.12, 0.06, 0.55, 0.13, -0.47);
  B(u, 'ApronBow', 'Canvas', 0.32, 0.14, 0.08, 0, -0.68, 0.48);
  B(u, 'ApronTailA', 'Canvas', 0.1, 0.32, 0.06, -0.08, -0.85, 0.5, 0, 0, 0.2);
  B(u, 'ApronTailB', 'Canvas', 0.1, 0.28, 0.06, 0.1, -0.84, 0.5, 0, 0, -0.25);
  B(u, 'BackGrime', 'CanvasDirty', 0.46, 0.36, 0.06, 0.32, -0.45, 0.46);

  // LowerTorso — dress waist, apron waistband + top of the apron skirt, leather satchel on the left hip
  const l = P.LowerTorso;
  B(l, 'Waist', 'Scrubs', 1.55, 0.5, 0.9);
  B(l, 'ApronBand', 'Canvas', 1.6, 0.12, 0.94, 0, 0.18, 0);
  B(l, 'ApronTop', 'Canvas', 1.0, 0.36, 0.06, 0, -0.06, -0.48);
  B(l, 'SatchelLoop', 'Leather', 0.1, 0.3, 0.1, -0.82, 0.1, 0.05);
  B(l, 'Satchel', 'Leather', 0.18, 0.4, 0.52, -0.9, -0.2, 0.05);
  B(l, 'SatchelFlap', 'Leather', 0.2, 0.18, 0.54, -0.91, -0.04, 0.05);
  B(l, 'SatchelCrossV', 'Canvas', 0.06, 0.22, 0.07, -1.01, -0.22, 0.05);
  B(l, 'SatchelCrossH', 'Canvas', 0.06, 0.07, 0.22, -1.01, -0.22, 0.05);
  B(l, 'SatchelBuckle', 'Brass', 0.06, 0.08, 0.08, -1.01, -0.05, 0.05);

  // Arms — dress sleeves under the cape, rolled up with white cuffs, thin rotted forearms
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'];
    B(ua, 'Sleeve', 'Scrubs', 0.6, 1.2, 0.6);
    B(ua, 'CapeDrape', 'ClothDark', 0.74, 0.42, 0.74, 0, 0.4, 0);
    B(ua, 'SleeveRoll', 'Scrubs', 0.68, 0.18, 0.68, 0, -0.5, 0);
    B(la, 'Forearm', 'Skin', 0.44, 1.25, 0.44);
    B(la, 'Cuff', 'Canvas', 0.54, 0.2, 0.54, 0, 0.45, 0);
    B(la, 'Sinew', 'SkinDark', 0.06, 0.7, 0.06, s * 0.1, -0.15, -0.24);
    S(la, 'Elbow', 'Bone', 0.1, 0, 0.6, 0.18);
    B(la, 'RotPatch', 'SkinDark', 0.06, 0.3, 0.2, s * 0.23, -0.25, 0.05);
  }
  { // left hand — limp, long fingers
    const hd = P.LeftHand;
    B(hd, 'Palm', 'Skin', 0.4, 0.3, 0.4, 0, 0.05, 0);
    for (let i = 0; i < 4; i++) B(hd, 'Finger' + i, 'SkinDark', 0.09, 0.28, 0.1, -0.13 + i * 0.09, -0.22, -0.1, 0.25, 0, 0);
    B(hd, 'Thumb', 'SkinDark', 0.1, 0.22, 0.1, 0.22, -0.05, -0.15, 0, 0, -0.4);
  }
  { // right hand — fist round the neck of the glowing serum bottle, held like a lantern
    const hd = P.RightHand;
    B(hd, 'Fist', 'Skin', 0.42, 0.32, 0.4, 0, 0.06, 0);
    B(hd, 'Fingers', 'SkinDark', 0.4, 0.13, 0.14, 0, -0.06, -0.18);
    B(hd, 'Thumb', 'SkinDark', 0.12, 0.2, 0.12, -0.22, 0.02, -0.14, 0, 0, 0.3);
    C(hd, 'BottleNeck', 'Glass', 0.08, 0.3, 0, -0.08, -0.05);
    C(hd, 'BottleStopper', 'Rubber', 0.1, 0.12, 0, 0.12, -0.05);
    C(hd, 'BottleCollar', 'Chrome', 0.15, 0.07, 0, -0.24, -0.05);
    C(hd, 'Bottle', 'Glass', 0.23, 0.5, 0, -0.52, -0.05);
    C(hd, 'BottleSerum', 'Serum', 0.19, 0.42, 0, -0.55, -0.05);
    C(hd, 'BottleBase', 'Chrome', 0.24, 0.06, 0, -0.78, -0.05);
    B(hd, 'BottleLabel', 'Canvas', 0.22, 0.12, 0.06, 0.08, -0.42, -0.27, 0, -0.3, 0);
    rod(hd, 'BottleTubeA', 'Rubber', 0.04, [0, 0.18, -0.05], [0.14, 0.26, -0.18]);
    rod(hd, 'BottleTubeB', 'Rubber', 0.04, [0.14, 0.26, -0.18], [0.24, 0.0, -0.22]);
  }

  // Legs — skirt below the knee split per leg, apron to the knee, dark stockings, black strap shoes
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Stocking', 'ClothDark', 0.55, 1.2, 0.55);
    B(ul, 'SkirtFront', 'Scrubs', 0.9, 1.2, 0.06, s * 0.05, 0, -0.45);
    B(ul, 'SkirtBack', 'Scrubs', 0.9, 1.2, 0.06, s * 0.05, 0, 0.45);
    B(ul, 'SkirtSide', 'Scrubs', 0.06, 1.2, 0.9, s * 0.47, 0, 0);
    B(ul, 'Apron', 'Canvas', 0.5, 1.12, 0.06, -s * 0.2, 0.02, -0.5);
    B(ul, 'ApronHem', 'CanvasDirty', 0.5, 0.1, 0.07, -s * 0.2, -0.52, -0.51);
    B(ll, 'Stocking', 'ClothDark', 0.48, 1.3, 0.48);
    B(ll, 'SkirtFront', 'Scrubs', 0.9, 0.52, 0.06, s * 0.05, 0.39, -0.46, 0.05, 0, 0);
    B(ll, 'SkirtBack', 'Scrubs', 0.9, 0.52, 0.06, s * 0.05, 0.39, 0.46, -0.05, 0, 0);
    B(ll, 'SkirtSide', 'Scrubs', 0.06, 0.52, 0.92, s * 0.48, 0.39, 0, 0, 0, s * 0.05);
    B(ll, 'HemFray', 'Scrubs', 0.24, 0.12, 0.06, s * 0.25, 0.08, -0.48, 0.05, 0, s * 0.25);
    B(ll, 'HemGrime', 'CanvasDirty', 0.3, 0.12, 0.06, -s * 0.15, 0.2, 0.49);
    B(f, 'Shoe', 'Polymer', 0.56, 0.28, 0.98, 0, -0.02, -0.05);
    B(f, 'Sole', 'Rubber', 0.6, 0.08, 1.02, 0, -0.14, -0.05);
    B(f, 'Heel', 'Polymer', 0.36, 0.12, 0.22, 0, -0.12, 0.33);
    B(f, 'Strap', 'Leather', 0.58, 0.06, 0.12, 0, 0.13, -0.18);
    B(f, 'StrapButton', 'Chrome', 0.06, 0.08, 0.08, s * 0.3, 0.13, -0.18);
  }
  B(P.RightLowerLeg, 'StockingLadder', 'SkinDark', 0.08, 0.45, 0.06, 0.08, -0.1, -0.25);
  return root;
}

// =========================================================================
// StraitjacketZombie — arms buckled inside the jacket, head lowered like a ram, leather bite-guard. Charges.
// Arm groups hold only shoulder-seam pieces (nothing reads as an arm when the game swings them). Glow: dim eyes.
// =========================================================================
function StraitjacketZombie(THREE) {
  const T = lit(tools(THREE, { ...ZSKIN, Eye: 0xd8d6a8, Canvas: 0xcfc9b4 }), {}), { B, C, S } = T;
  T.M('Eye').emissive.setHex(0x8c8a52); T.M('Eye').emissiveIntensity = 0.7;
  const PI2 = Math.PI / 2;
  const D = {
    head: [1.15, 1.2, 1.15], ut: [2.3, 1.7, 1.4], lt: [2.0, 0.5, 1.2], ua: [0.8, 1.2, 0.8], la: [0.75, 1.2, 0.75],
    hand: [0.7, 0.4, 0.55], ul: [0.9, 1.2, 0.9], ll: [0.8, 1.3, 0.8], foot: [0.8, 0.35, 1.2], legX: 0.5, armA: 0.05, neck: -0.25, headZ: -0.45,
  };
  const { root, P } = rig(T, 'StraitjacketZombie', D);
  const { rod, bake } = helpers(T, root);

  // Head — bald, stitched scalp scars, lowered like a ram, leather bite-guard strapped over the mouth, wild eyes
  bake(P.Head, [0, -0.05, -0.05], [0.32, 0, 0.06], (h) => {
    B(h, 'Skull', 'Skin', 0.98, 0.98, 1.02, 0, 0.08, 0.02);
    B(h, 'Crown', 'SkinDark', 0.84, 0.08, 0.86, 0, 0.6, 0.04);
    B(h, 'Brow', 'SkinDark', 1.04, 0.18, 0.24, 0, 0.27, -0.44);
    for (const s of [-1, 1]) {
      const n = N(s);
      B(h, n + 'EyeSocket', 'SkinDark', 0.26, 0.17, 0.06, s * 0.22, 0.12, -0.5);
      S(h, n + 'Eye', 'Eye', 0.075, s * 0.22, 0.12, -0.52);
      B(h, n + 'Ear', 'SkinDark', 0.09, 0.24, 0.16, s * 0.52, 0.06, 0.04, 0, 0, -s * 0.2);
      B(h, n + 'GuardStrap', 'Leather', 0.07, 0.13, 0.98, s * 0.52, -0.24, 0.03);
      B(h, n + 'Cheekbone', 'SkinDark', 0.14, 0.16, 0.3, s * 0.42, -0.02, -0.38);
    }
    B(h, 'Nose', 'SkinDark', 0.16, 0.2, 0.12, 0, -0.04, -0.54);
    B(h, 'Jaw', 'SkinDark', 0.84, 0.3, 0.86, 0, -0.38, -0.04);
    B(h, 'BiteGuard', 'Leather', 0.62, 0.32, 0.12, 0, -0.24, -0.53);
    B(h, 'GuardRimTop', 'Polymer', 0.64, 0.06, 0.13, 0, -0.07, -0.54);
    C(h, 'BiteBar', 'Rubber', 0.07, 0.9, 0, -0.24, -0.42, 0, 0, PI2);
    B(h, 'GuardRivetL', 'Brass', 0.07, 0.07, 0.06, -0.22, -0.24, -0.6);
    B(h, 'GuardRivetR', 'Brass', 0.07, 0.07, 0.06, 0.22, -0.24, -0.6);
    B(h, 'GuardStrapBack', 'Leather', 1.06, 0.13, 0.07, 0, -0.24, 0.53);
    B(h, 'GuardBuckle', 'Brass', 0.08, 0.18, 0.16, 0.54, -0.24, -0.18);
    B(h, 'Drool', 'Bandage', 0.06, 0.2, 0.06, -0.12, -0.48, -0.56);
    B(h, 'ScarScalp', 'Scar', 0.12, 0.07, 0.95, -0.15, 0.6, 0.02, 0, 0.25, 0);
    [-0.3, 0, 0.3].forEach((t, i) => B(h, 'ScarStitch' + i, 'Stitch', 0.26, 0.07, 0.07, -0.15 + 0.247 * t, 0.62, 0.02 + 0.969 * t, 0, 0.25, 0));
    B(h, 'ScarTemple', 'Scar', 0.07, 0.4, 0.1, 0.5, 0.3, -0.2, 0, 0, 0.3);
    B(h, 'ScarTempleStitch', 'Stitch', 0.08, 0.07, 0.22, 0.52, 0.3, -0.2);
    B(h, 'RotPatch', 'SkinDark', 0.3, 0.26, 0.06, -0.24, 0.35, 0.52);
  });

  // UpperTorso — the whole straitjacket: arms crossed inside closed sleeves, buckled at the back, high collar; leaning forward
  bake(P.UpperTorso, [0, 0, 0], [-0.18, 0, 0], (u) => {
    B(u, 'Jacket', 'Canvas', 2.2, 1.7, 1.32);
    B(u, 'Shoulders', 'Canvas', 2.3, 0.45, 1.2, 0, 0.66, 0.06);
    B(u, 'Hunch', 'Canvas', 1.6, 0.5, 0.4, 0, 0.55, 0.62, -0.3, 0, 0);
    B(u, 'Neck', 'Skin', 0.5, 0.5, 0.5, 0, 0.92, -0.42, -0.35, 0, 0);
    B(u, 'NeckCord', 'SkinDark', 0.07, 0.4, 0.06, 0.14, 0.92, -0.68, -0.35, 0, 0);
    B(u, 'CollarFront', 'Canvas', 1.0, 0.36, 0.12, 0, 0.92, -0.62);
    B(u, 'CollarBack', 'Canvas', 1.2, 0.42, 0.12, 0, 0.98, 0.2, 0.2, 0, 0);
    for (const s of [-1, 1]) B(u, N(s) + 'CollarSide', 'Canvas', 0.12, 0.38, 0.8, s * 0.56, 0.94, -0.22);
    B(u, 'CollarStrap', 'Leather', 1.04, 0.09, 0.14, 0, 0.9, -0.66);
    B(u, 'CollarBuckle', 'Brass', 0.14, 0.16, 0.06, 0.28, 0.9, -0.74);
    for (const s of [-1, 1]) {
      const n = N(s), x0 = s * 0.95, y0 = 0.42, x1 = -s * 0.95, y1 = -0.4, dx = x1 - x0, dy = y1 - y0, z = s < 0 ? -0.9 : -0.8;
      B(u, n + 'Sleeve', 'Canvas', 0.46, Math.hypot(dx, dy) + 0.3, 0.42, (x0 + x1) / 2, (y0 + y1) / 2, z, 0, 0, Math.atan2(-dx, dy));
      B(u, n + 'SleeveSeam', 'Stitch', 0.06, Math.hypot(dx, dy) + 0.1, 0.06, (x0 + x1) / 2, (y0 + y1) / 2 + 0.2, z - 0.22, 0, 0, Math.atan2(-dx, dy));
      B(u, n + 'Elbow', 'CanvasDirty', 0.5, 0.48, 0.5, s * 1.0, 0.4, -0.62);
      B(u, n + 'SleeveWrap', 'Canvas', 0.42, 0.42, 1.38, -s * 1.2, -0.4, 0.02);
      B(u, n + 'SleeveEnd', 'CanvasDirty', 0.8, 0.4, 0.42, -s * 0.72, -0.4, 0.78);
      B(u, n + 'SleeveTie', 'Leather', 0.4, 0.12, 0.08, -s * 0.3, -0.4, 1.0);
      B(u, n + 'SideSeam', 'Stitch', 0.06, 1.3, 0.06, s * 1.11, 0.1, 0.3);
      B(u, n + 'ShoulderSeam', 'Stitch', 0.06, 0.06, 1.1, s * 1.0, 0.89, 0.06);
    }
    B(u, 'SleeveBuckle', 'Brass', 0.22, 0.26, 0.08, 0, -0.4, 1.03);
    [0.55, 0.12].forEach((y, i) => {
      B(u, 'BackStrap' + i, 'Leather', 2.24, 0.17, 0.07, 0, y, 0.69);
      B(u, 'BackBuckle' + i, 'Brass', 0.22, 0.24, 0.07, i ? -0.3 : 0.28, y, 0.73);
      B(u, 'BackStrapEnd' + i, 'Leather', 0.16, 0.24, 0.06, i ? -0.45 : 0.43, y - 0.16, 0.74, 0, 0, i ? 0.2 : -0.2);
    });
    B(u, 'BackSeam', 'Stitch', 0.06, 1.5, 0.06, 0, 0, 0.67);
    B(u, 'GrimeChest', 'CanvasDirty', 0.5, 0.36, 0.06, 0.55, 0.05, -0.68);
    B(u, 'GrimeBelly', 'CanvasDirty', 0.7, 0.3, 0.06, -0.3, -0.7, -0.67);
    B(u, 'GrimeBack', 'CanvasDirty', 0.6, 0.45, 0.06, 0.55, -0.45, 0.67);
    B(u, 'Patch', 'Canvas', 0.36, 0.3, 0.07, -0.6, 0.2, 0.69);
    B(u, 'PatchStitch', 'Stitch', 0.4, 0.06, 0.06, -0.6, 0.36, 0.72);
    B(u, 'StencilPlate', 'Bandage', 0.36, 0.16, 0.06, -0.55, 0.52, -0.68);
  });

  // LowerTorso — jacket hem, hanging crotch strap + buckle, grey hospital trousers
  const l = P.LowerTorso;
  B(l, 'Waist', 'GownDark', 1.9, 0.5, 1.12);
  B(l, 'JacketHem', 'Canvas', 2.1, 0.24, 1.24, 0, 0.18, -0.08);
  B(l, 'HemGrime', 'CanvasDirty', 0.6, 0.12, 0.06, 0.5, 0.12, -0.73);
  B(l, 'CrotchStrap', 'Leather', 0.2, 0.62, 0.07, 0.06, -0.3, -0.62, 0.1, 0, 0.1);
  B(l, 'CrotchBuckle', 'Brass', 0.2, 0.22, 0.07, 0.1, -0.62, -0.66, 0.1, 0, 0.1);
  B(l, 'CrotchStrapBack', 'Leather', 0.2, 0.5, 0.07, 0, -0.2, 0.6);
  B(l, 'Drawstring', 'Bandage', 0.07, 0.22, 0.06, -0.3, -0.12, -0.6, 0, 0, 0.2);

  // Arm groups — only shoulder-seam pieces near the joint (pad + strap/buckle); no arm anywhere
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'ShoulderPad', 'Canvas', 0.72, 0.62, 1.12, -s * 0.12, 0.28, 0);
    B(ua, 'PadSeam', 'Stitch', 0.06, 0.06, 1.1, -s * 0.12, 0.6, 0);
    B(ua, 'PadGrime', 'CanvasDirty', 0.06, 0.3, 0.5, s * 0.25, 0.2, 0.15);
    B(la, 'ShoulderStrap', 'Leather', 0.07, 0.16, 1.14, s * 0.27, 1.5, 0);
    B(hd, 'ShoulderBuckle', 'Brass', 0.2, 0.2, 0.08, -s * 0.12, 2.3, -0.59);
  }

  // Legs — grey hospital trousers torn at the shin, bare rotted feet
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Trousers', 'GownDark', 0.86, 1.2, 0.86);
    B(ul, 'Seam', 'Stitch', 0.06, 1.1, 0.06, s * 0.44, 0, 0);
    B(ul, 'KneeGrime', 'CanvasDirty', 0.4, 0.3, 0.06, 0, -0.45, -0.44);
    B(ll, 'TrouserLeg', 'GownDark', 0.78, 0.78, 0.78, 0, 0.26, 0);
    B(ll, 'TornHemA', 'GownDark', 0.3, 0.2, 0.06, s * 0.2, -0.22, -0.4, 0, 0, 0.3);
    B(ll, 'TornHemB', 'GownDark', 0.06, 0.22, 0.3, s * 0.4, -0.22, 0.1, 0, 0, -s * 0.2);
    B(ll, 'Shin', 'Skin', 0.56, 0.6, 0.56, 0, -0.35, 0);
    B(ll, 'ShinRot', 'SkinDark', 0.3, 0.3, 0.06, -s * 0.08, -0.3, -0.29);
    B(ll, 'Ankle', 'SkinDark', 0.6, 0.12, 0.6, 0, -0.6, 0);
    B(f, 'Foot', 'Skin', 0.66, 0.3, 0.98, 0, 0, 0.05);
    B(f, 'Heel', 'SkinDark', 0.5, 0.26, 0.26, 0, -0.02, 0.5);
    [-0.21, -0.07, 0.07, 0.2].forEach((x, i) => {
      B(f, 'Toe' + i, i % 2 ? 'Skin' : 'SkinDark', 0.13, 0.16, 0.26, x, -0.06, -0.52);
      B(f, 'Nail' + i, 'Bone', 0.09, 0.06, 0.08, x, 0.03, -0.6);
    });
  }
  return root;
}

// =========================================================================
// VentCrawlerZombie — emaciated, spidery, everything long and thin; big pale eyes, wide jaw of needle teeth,
// gown rags off one shoulder, dusty duct tape / insulation stuck to the back. Glow: dim pale eyes.
// =========================================================================
function VentCrawlerZombie(THREE) {
  const T = lit(tools(THREE, { Skin: 0x7a7e78, SkinDark: 0x50544f, Eye: 0xe6eee8, Hair: 0x23221e, Teeth: 0xbfb79a }), {}), { B, C, S } = T;
  T.M('Eye').emissive.setHex(0x8a9690); T.M('Eye').emissiveIntensity = 0.8;
  const D = {
    head: [1.0, 1.05, 1.2], ut: [1.6, 1.6, 0.9], lt: [1.4, 0.45, 0.85], ua: [0.55, 1.6, 0.55], la: [0.5, 1.7, 0.5],
    hand: [0.7, 0.7, 0.45], ul: [0.6, 1.5, 0.6], ll: [0.55, 1.6, 0.55], foot: [0.6, 0.3, 1.2], legX: 0.4, armA: 0.3, neck: -0.2, headZ: -0.5,
  };
  const { root, P } = rig(T, 'VentCrawlerZombie', D);
  const { bake } = helpers(T, root);

  // Head — sunken face, huge pale eyes, wide jaw split in a grin of needle teeth, stringy hair
  bake(P.Head, [0, 0, 0], [0.15, 0, -0.08], (h) => {
    B(h, 'Skull', 'Skin', 0.8, 0.72, 0.96, 0, 0.2, 0.06);
    B(h, 'Brow', 'SkinDark', 0.82, 0.12, 0.2, 0, 0.38, -0.44);
    for (const s of [-1, 1]) {
      const n = N(s);
      B(h, n + 'EyeSocket', 'Stitch', 0.3, 0.24, 0.06, s * 0.2, 0.2, -0.43);
      S(h, n + 'Eye', 'Eye', 0.1, s * 0.2, 0.2, -0.45);
      B(h, n + 'Cheek', 'SkinDark', 0.12, 0.26, 0.5, s * 0.4, -0.08, -0.2);
      B(h, n + 'Ear', 'SkinDark', 0.07, 0.24, 0.14, s * 0.43, 0.12, 0.1, 0, 0, -s * 0.3);
    }
    B(h, 'NoseHole', 'Stitch', 0.12, 0.1, 0.06, 0, 0.04, -0.47);
    B(h, 'UpperJaw', 'Skin', 0.88, 0.14, 0.86, 0, -0.06, -0.06);
    B(h, 'Mouth', 'Stitch', 0.8, 0.26, 0.06, 0, -0.24, -0.48);
    B(h, 'Jaw', 'SkinDark', 0.86, 0.14, 0.92, 0, -0.42, -0.08, 0.1, 0, 0);
    for (let i = 0; i < 5; i++) B(h, 'Tooth' + i, 'Teeth', 0.06, i % 2 ? 0.14 : 0.2, 0.06, -0.3 + i * 0.15, -0.18, -0.5);
    for (let i = 0; i < 4; i++) B(h, 'LowerTooth' + i, 'Teeth', 0.06, i % 2 ? 0.12 : 0.17, 0.06, -0.23 + i * 0.15, -0.32, -0.5);
    [[-0.3, 0.55, 0.1], [-0.05, 0.45, -0.08], [0.22, 0.6, 0.12], [0.36, 0.38, -0.1]].forEach(([x, len, rz], i) =>
      B(h, 'HairStrand' + i, 'Hair', 0.08, len, 0.07, x, 0.62 - len / 2 + 0.02, 0.48, 0.15, 0, rz));
    B(h, 'HairCap', 'Hair', 0.6, 0.07, 0.5, 0.05, 0.63, 0.22);
  });

  // UpperTorso — hollow chest, visible ribs, jutting spine, gown rag off one shoulder, duct tape + insulation on the back
  const u = P.UpperTorso;
  B(u, 'Chest', 'Skin', 1.2, 0.85, 0.62, 0, 0.32, 0.04);
  B(u, 'Belly', 'SkinDark', 0.86, 0.75, 0.46, 0, -0.45, 0.06);
  B(u, 'Shoulders', 'Skin', 1.5, 0.22, 0.5, 0, 0.66, 0.02);
  B(u, 'Hunch', 'SkinDark', 1.0, 0.4, 0.24, 0, 0.5, 0.38, -0.3, 0, 0);
  B(u, 'Neck', 'Skin', 0.3, 0.5, 0.3, 0, 0.82, -0.24, -0.6, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'NeckCord', 'SkinDark', 0.06, 0.42, 0.06, s * 0.1, 0.84, -0.42, -0.6, 0, 0);
    B(u, n + 'Collarbone', 'Bone', 0.5, 0.07, 0.08, s * 0.32, 0.58, -0.3, 0, 0, s * 0.12);
    for (let i = 0; i < 3; i++) B(u, n + 'Rib' + i, 'Bone', 0.44 - i * 0.04, 0.07, 0.06, s * 0.3, 0.36 - i * 0.2, -0.3, 0, 0, s * (0.28 + i * 0.05));
  }
  B(u, 'Sternum', 'Bone', 0.08, 0.6, 0.06, 0, 0.2, -0.3);
  B(u, 'Navel', 'Stitch', 0.1, 0.1, 0.06, 0, -0.55, -0.18);
  for (let i = 0; i < 4; i++) B(u, 'Spine' + i, 'Bone', 0.12, 0.12, 0.1, 0, 0.6 - i * 0.36, i < 1 ? 0.48 : 0.35);
  // gown rag hanging off the left shoulder
  B(u, 'GownStrap', 'GownDark', 0.3, 0.07, 0.62, -0.55, 0.79, 0.02, 0, 0, 0.12);
  B(u, 'GownFront', 'GownDark', 0.5, 1.05, 0.06, -0.42, 0.1, -0.33, 0, 0, -0.12);
  B(u, 'GownBack', 'GownDark', 0.62, 1.2, 0.06, -0.38, 0.02, 0.4, 0, 0, -0.1);
  B(u, 'GownSide', 'Gown', 0.06, 0.95, 0.6, -0.64, 0.05, 0.04);
  B(u, 'GownTatterA', 'GownDark', 0.18, 0.28, 0.06, -0.28, -0.58, -0.33, 0, 0, 0.3);
  // duct tape + insulation stuck to the back
  B(u, 'DuctTapeA', 'Steel', 0.95, 0.16, 0.06, 0.15, 0.3, 0.4, 0, 0, -0.35);
  B(u, 'DuctTapeB', 'Steel', 0.7, 0.14, 0.06, 0.25, -0.2, 0.36, 0, 0, 0.25);
  B(u, 'Insulation', 'CanvasDirty', 0.5, 0.55, 0.08, 0.35, 0.08, 0.38, 0, 0, 0.1);
  B(u, 'InsulationTuft', 'Canvas', 0.22, 0.2, 0.08, 0.55, -0.15, 0.4, 0, 0, 0.4);
  B(u, 'InsulationHang', 'CanvasDirty', 0.16, 0.42, 0.06, 0.48, -0.45, 0.38, 0, 0, -0.15);

  // LowerTorso — jutting hip bones, gown rags tied at the waist
  const l = P.LowerTorso;
  B(l, 'Pelvis', 'SkinDark', 1.1, 0.45, 0.66);
  B(l, 'Waistband', 'GownDark', 1.18, 0.14, 0.72, 0, 0.14, 0);
  B(l, 'RagFront', 'GownDark', 0.6, 0.5, 0.06, 0.1, -0.2, -0.38, 0, 0, 0.06);
  B(l, 'RagBack', 'Gown', 0.8, 0.55, 0.06, 0, -0.22, 0.38);
  B(l, 'RagTail', 'GownDark', 0.16, 0.36, 0.06, -0.3, -0.5, -0.38, 0, 0, -0.2);
  B(l, 'Knot', 'GownDark', 0.16, 0.14, 0.1, 0.5, 0.14, -0.3);

  // Arms — long and thin, knobbly elbows, long hands with long fingers and dark nails
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    S(ua, 'ShoulderKnob', 'SkinDark', 0.24, 0, 0.7, 0);
    B(ua, 'Arm', 'Skin', 0.34, 1.6, 0.34);
    B(ua, 'Sinew', 'SkinDark', 0.06, 1.0, 0.06, s * 0.06, -0.1, -0.19);
    S(la, 'Elbow', 'Bone', 0.17, 0, 0.82, 0.08);
    B(la, 'Forearm', 'Skin', 0.3, 1.7, 0.3);
    B(la, 'Tendon', 'SkinDark', 0.06, 1.2, 0.06, -s * 0.06, -0.1, -0.17);
    B(la, 'WristKnob', 'Bone', 0.32, 0.12, 0.32, 0, -0.78, 0);
    B(hd, 'Palm', 'Skin', 0.42, 0.34, 0.22, 0, 0.17, 0);
    [-0.13, 0, 0.13].forEach((x, i) => {
      const L = i === 1 ? 0.42 : 0.36;
      B(hd, 'Finger' + i, 'Skin', 0.07, L, 0.08, x * 1.1, -0.17, -0.02, 0.15, 0, x * 0.6);
      B(hd, 'FingerTip' + i, 'SkinDark', 0.07, L * 0.7, 0.08, x * 1.3, -0.17 - L * 0.78, -0.12, 0.5, 0, x * 0.6);
      B(hd, 'Nail' + i, 'Polymer', 0.07, 0.12, 0.06, x * 1.35, -0.17 - L * 1.12, -0.25, 0.7, 0, 0);
    });
    B(hd, 'Thumb', 'Skin', 0.08, 0.3, 0.09, -s * 0.24, 0.02, -0.08, 0, 0, -s * 0.4);
  }

  // Legs — long and thin, knobbly knees, long toes
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Skin', 0.4, 1.5, 0.4);
    if (s < 0) B(ul, 'GownWrap', 'GownDark', 0.46, 0.3, 0.46, 0, 0.45, 0);
    S(ll, 'Knee', 'Bone', 0.18, 0, 0.72, -0.12);
    B(ll, 'Shin', 'Skin', 0.34, 1.6, 0.34);
    B(ll, 'Ankle', 'Bone', 0.36, 0.12, 0.36, 0, -0.72, 0);
    B(f, 'Foot', 'Skin', 0.4, 0.2, 0.7, 0, 0.0, 0.18);
    B(f, 'Heel', 'SkinDark', 0.32, 0.2, 0.2, 0, -0.02, 0.5);
    [-0.12, 0, 0.12].forEach((x, i) => {
      const L = i === 1 ? 0.5 : 0.42;
      B(f, 'Toe' + i, 'Skin', 0.08, 0.1, L, x * 1.2, -0.06, -0.17 - L / 2, 0, x * 0.5, 0);
      B(f, 'ToeNail' + i, 'Polymer', 0.07, 0.06, 0.08, x * 1.2 - Math.sin(x * 0.5) * L, -0.07, -0.17 - L - 0.03, 0, x * 0.5, 0);
    });
  }
  return root;
}

// =========================================================================
// SleeperZombie — patient in a pale hospital gown tied at the back (open back: skin + spine), head bandage over matted hair,
// closed sunken eyes (very dim slits), slack jaw, ID wristband, IV cannula with a torn tube, toe tag. Glow: eye slits, very dim.
// =========================================================================
function SleeperZombie(THREE) {
  const T = lit(tools(THREE, { ...ZSKIN, Eye: 0xc9cfc4, Hair: 0x2b261f, Gown: 0x9cb3ad, GownDark: 0x6a7f7a }), {}), { B, C, S } = T;
  T.M('Eye').emissive.setHex(0x4a5650); T.M('Eye').emissiveIntensity = 0.35;
  const PI2 = Math.PI / 2;
  const D = {
    head: [1.15, 1.2, 1.15], ut: [1.9, 1.6, 1.0], lt: [1.8, 0.45, 1.0], ua: [0.75, 1.2, 0.75], la: [0.7, 1.25, 0.7],
    hand: [0.7, 0.4, 0.5], ul: [0.85, 1.2, 0.85], ll: [0.75, 1.3, 0.75], foot: [0.75, 0.35, 1.15], legX: 0.47, armA: 0.25, neck: 0, headZ: -0.1,
  };
  const { root, P } = rig(T, 'SleeperZombie', D);
  const { rod, bake } = helpers(T, root);

  // Head — sunken closed eyes, slack open jaw, bandage round the forehead, matted hair
  bake(P.Head, [0, 0, 0], [0.05, 0, 0.1], (h) => {
    B(h, 'Skull', 'Skin', 0.96, 0.86, 0.98, 0, 0.12, 0.04);
    B(h, 'Brow', 'SkinDark', 0.94, 0.12, 0.18, 0, 0.24, -0.44);
    for (const s of [-1, 1]) {
      const n = N(s);
      B(h, n + 'EyeSocket', 'SkinDark', 0.28, 0.18, 0.06, s * 0.22, 0.08, -0.47);
      B(h, n + 'EyeSlit', 'Eye', 0.2, 0.06, 0.06, s * 0.22, 0.06, -0.5);
      B(h, n + 'Lid', 'Skin', 0.24, 0.07, 0.06, s * 0.22, 0.12, -0.51);
      B(h, n + 'Cheek', 'SkinDark', 0.12, 0.28, 0.46, s * 0.44, -0.12, -0.2);
      B(h, n + 'Ear', 'SkinDark', 0.08, 0.24, 0.16, s * 0.5, 0.06, 0.04, 0, 0, -s * 0.2);
      B(h, n + 'HairClump', 'Hair', 0.1, 0.42, 0.5, s * 0.5, 0.26, 0.16, 0, 0, s * 0.08);
    }
    B(h, 'Nose', 'SkinDark', 0.14, 0.2, 0.12, 0, -0.04, -0.52);
    B(h, 'UpperLip', 'SkinDark', 0.46, 0.08, 0.08, 0, -0.2, -0.47);
    B(h, 'Mouth', 'Stitch', 0.38, 0.2, 0.06, 0, -0.34, -0.45);
    [-0.12, 0.02, 0.13].forEach((x, i) => B(h, 'Tooth' + i, 'Teeth', 0.07, 0.09, 0.06, x, -0.27, -0.46));
    B(h, 'Jaw', 'SkinDark', 0.78, 0.18, 0.82, 0, -0.5, -0.04, 0.14, 0, 0);
    B(h, 'Chin', 'Skin', 0.4, 0.14, 0.14, 0, -0.56, -0.42, 0.14, 0, 0);
    B(h, 'HeadBandage', 'Bandage', 1.04, 0.24, 1.06, 0, 0.36, 0.04, 0.06, 0, -0.04);
    B(h, 'BandageLayer', 'Bandage', 1.02, 0.14, 1.04, 0, 0.47, 0.06, -0.05, 0, 0.06);
    B(h, 'BandageGrime', 'CanvasDirty', 0.32, 0.18, 0.06, -0.22, 0.38, -0.5);
    B(h, 'HairTop', 'Hair', 0.86, 0.12, 0.84, 0, 0.6, 0.08);
    B(h, 'HairBack', 'Hair', 0.9, 0.56, 0.1, 0, 0.24, 0.55);
    [[-0.25, 0.3, 0.1], [0.05, 0.4, -0.08], [0.3, 0.26, 0.12]].forEach(([x, len, rz], i) =>
      B(h, 'HairMat' + i, 'Hair', 0.12, len, 0.08, x, 0.0 - len / 2 + 0.06, 0.58, 0.1, 0, rz));
  });

  // UpperTorso — gown front + shoulders, open back showing skin and spine, ties at the back
  const u = P.UpperTorso;
  B(u, 'Body', 'Skin', 1.5, 1.55, 0.8, 0, 0, 0);
  B(u, 'Neck', 'Skin', 0.42, 0.34, 0.42, 0, 0.8, -0.06);
  B(u, 'GownFront', 'Gown', 1.62, 1.6, 0.08, 0, 0, -0.44);
  B(u, 'GownNeckline', 'GownDark', 0.6, 0.08, 0.06, 0, 0.72, -0.49);
  B(u, 'GownGrime', 'CanvasDirty', 0.42, 0.36, 0.06, 0.4, -0.45, -0.49);
  B(u, 'GownStain', 'CanvasDirty', 0.28, 0.22, 0.06, -0.35, 0.1, -0.49);
  B(u, 'GownPocket', 'GownDark', 0.36, 0.32, 0.06, -0.45, -0.35, -0.49);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(u, n + 'GownShoulder', 'Gown', 0.62, 0.12, 0.96, s * 0.5, 0.79, 0);
    B(u, n + 'GownSide', 'Gown', 0.08, 1.6, 0.92, s * 0.8, 0, 0);
    B(u, n + 'GownBackPanel', 'Gown', 0.42, 1.6, 0.08, s * 0.62, 0, 0.44);
    B(u, n + 'BackEdge', 'GownDark', 0.07, 1.5, 0.08, s * 0.4, 0, 0.47, 0, 0, s * 0.04);
    B(u, n + 'Shoulderblade', 'SkinDark', 0.32, 0.4, 0.06, s * 0.2, 0.36, 0.42);
  }
  for (let i = 0; i < 5; i++) B(u, 'Spine' + i, 'Bone', 0.1, 0.12, 0.08, 0, 0.62 - i * 0.3, 0.42);
  [0.55, -0.05].forEach((y, i) => {
    B(u, 'Tie' + i, 'GownDark', 0.88, 0.07, 0.07, 0, y, 0.5);
    B(u, 'TieKnot' + i, 'GownDark', 0.14, 0.12, 0.1, i ? -0.06 : 0.05, y, 0.52);
    B(u, 'TieEnd' + i, 'GownDark', 0.07, 0.28, 0.06, i ? -0.1 : 0.1, y - 0.18, 0.53, 0, 0, i ? 0.25 : -0.25);
  });

  // LowerTorso — gown over the hips, open back, the last tie
  const l = P.LowerTorso;
  B(l, 'Hips', 'Skin', 1.4, 0.45, 0.8);
  B(l, 'GownFront', 'Gown', 1.7, 0.45, 0.08, 0, 0, -0.45);
  for (const s of [-1, 1]) {
    B(l, N(s) + 'GownSide', 'Gown', 0.08, 0.45, 0.94, s * 0.84, 0, 0);
    B(l, N(s) + 'GownBack', 'Gown', 0.48, 0.45, 0.08, s * 0.6, 0, 0.45);
  }
  B(l, 'Underwear', 'Canvas', 0.82, 0.3, 0.08, 0, -0.05, 0.42);
  B(l, 'Tie', 'GownDark', 0.86, 0.07, 0.07, 0, 0.1, 0.5);

  // Arms — short gown sleeves, pale thin arms, ID band on the left wrist, cannula + torn tube on the back of the right hand
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Arm', 'Skin', 0.48, 1.2, 0.48);
    B(ua, 'Sleeve', 'Gown', 0.66, 0.55, 0.66, 0, 0.32, 0);
    B(ua, 'SleeveHem', 'GownDark', 0.68, 0.08, 0.68, 0, 0.06, 0);
    S(la, 'Elbow', 'Bone', 0.1, 0, 0.58, 0.18);
    B(la, 'Forearm', 'Skin', 0.42, 1.25, 0.42);
    B(la, 'Tendon', 'SkinDark', 0.06, 0.8, 0.06, s * 0.08, -0.1, -0.22);
    B(hd, 'Palm', 'Skin', 0.42, 0.3, 0.36, 0, 0.04, 0);
    for (let i = 0; i < 4; i++) B(hd, 'Finger' + i, 'SkinDark', 0.09, 0.26, 0.1, -0.135 + i * 0.09, -0.22, -0.06, 0.2, 0, 0);
    B(hd, 'Thumb', 'SkinDark', 0.1, 0.22, 0.1, -s * 0.24, -0.04, -0.12, 0, 0, -s * 0.4);
  }
  B(P.LeftLowerArm, 'IDBand', 'Bandage', 0.48, 0.14, 0.48, 0, -0.48, 0);
  B(P.LeftLowerArm, 'IDCard', 'Canvas', 0.22, 0.16, 0.06, 0, -0.48, -0.26);
  B(P.LeftLowerArm, 'IDClasp', 'Polymer', 0.07, 0.1, 0.08, -0.24, -0.48, 0.05);
  B(P.RightHand, 'CannulaTape', 'Bandage', 0.3, 0.06, 0.26, 0, 0.21, 0.02);
  C(P.RightHand, 'Cannula', 'Chrome', 0.05, 0.22, 0.0, 0.26, 0.02, PI2, 0, 0);
  B(P.RightHand, 'CannulaHub', 'Polymer', 0.12, 0.12, 0.12, 0.0, 0.26, 0.18);
  rod(P.RightHand, 'TornTube', 'Bandage', 0.04, [0.0, 0.28, 0.24], [0.12, 0.08, 0.36]);

  // Legs — gown to the knees split per leg, bare rotted shins, bare feet, toe tag on the right big toe
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Skin', 0.66, 1.2, 0.66);
    B(ul, 'GownFront', 'Gown', 0.92, 1.1, 0.08, s * 0.04, 0.05, -0.45);
    B(ul, 'GownBack', 'Gown', 0.5, 1.1, 0.08, s * 0.2, 0.05, 0.45);
    B(ul, 'GownSide', 'Gown', 0.08, 1.1, 0.92, s * 0.46, 0.05, 0);
    B(ul, 'HemFray', 'GownDark', 0.26, 0.14, 0.08, s * 0.2, -0.53, -0.46, 0, 0, s * 0.25);
    B(ll, 'Knee', 'SkinDark', 0.56, 0.3, 0.56, 0, 0.5, 0);
    B(ll, 'Shin', 'Skin', 0.5, 1.2, 0.5, 0, -0.05, 0);
    B(ll, 'ShinRot', 'SkinDark', 0.22, 0.34, 0.06, s * 0.06, -0.2, -0.27);
    B(ll, 'Ankle', 'SkinDark', 0.52, 0.12, 0.52, 0, -0.6, 0);
    B(f, 'Foot', 'Skin', 0.6, 0.28, 0.9, 0, 0.0, 0.08);
    B(f, 'Heel', 'SkinDark', 0.48, 0.26, 0.24, 0, -0.02, 0.48);
    [-0.19, -0.06, 0.06, 0.18].forEach((x, i) => {
      B(f, 'Toe' + i, i % 2 ? 'SkinDark' : 'Skin', 0.12, 0.16, 0.24, x, -0.06, -0.47);
    });
  }
  { // toe tag on the right big toe (inner toe)
    const f = P.RightFoot;
    B(f, 'TagString', 'Bandage', 0.06, 0.06, 0.24, -0.2, 0.0, -0.66);
    B(f, 'ToeTag', 'Canvas', 0.06, 0.26, 0.4, -0.26, -0.02, -0.88, 0, 0, 0.15);
    B(f, 'TagHole', 'Brass', 0.07, 0.07, 0.07, -0.26, 0.06, -0.73);
  }
  return root;
}

export const KIT = { NurseZombie, StraitjacketZombie, VentCrawlerZombie, SleeperZombie };
