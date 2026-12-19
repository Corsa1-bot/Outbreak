// Outbreak — Map 3 (The Lab) boss 3: THE OVERGROWN (round 15, bursts from the biggest specimen tank, opens the
// Observatory stair). v5 (user 2026-12-19: the v4 blob-monster "genuinely just not the type of vibe we are going for";
// every boss the user likes is an infected PERSON with a job/uniform). Now a TEST SUBJECT: a big man in a torn, dirty
// containment smock with his subject number on it, a leather restraint harness with snapped straps, steel cuffs on both
// wrists with broken chain, and an IV / feeding rig strapped to his back (a steel frame, two drip bags, a pump; the tubes
// curve down and plug into his neck + chest, one hangs torn). The experiment took: the growth bursts out of his LEFT arm
// and shoulder (fungal masses splitting the skin and the gown, bracket fungus, the arm swollen into a club), a few small
// growths on his neck + back, a see-through blister on his sternum over the spore heart. Map 2 family: heavy top,
// small shaved head low and forward (staples, a tattooed number), big blunt fists, thinner legs, grey-green skin.
// No claws, no nose, no red. Gas / drips come out of the rig + growth (markers GasVent* / GasTube* / Drip* / GasLeg).
// Weak spot: the spore heart under the chest blister (ONE glowing `Core`, Spore); echoes = the eyes + 2 small spore pods.
// Same rig box (D) as v2-v4 (BossPose STYLE + sweep heights are tuned to it). Box/Cylinder/Sphere only; 15 R15 groups.
import { labTools, rig, N, rodFn, beamFn } from './lab-base.js';

function OvergrownBoss(THREE) {
  const T = labTools(THREE, { Skin: 0x6f7b69, SkinDark: 0x4d5747, Bandage: 0xb8b3a0, Scrubs: 0x8f8b79, Gown: 0x707c77,
    GownDark: 0x56605b, Growth: 0x6b7440, Scar: 0x9e9b84, Vein: 0x4b3f52, Inner: 0x3e4535, Membrane: 0xa3a890,
    Tube: 0xa9aea2, Leather: 0x463729, Bone: 0xb4ad96, Teeth: 0xaaa384, Rust: 0x66493a }), { B, C, S, X } = T;
  T.M('Eye').emissive.setHex(0x9cff1a); T.M('Eye').emissiveIntensity = 1.6; T.M('Eye').color.setHex(0xe4ffb0);
  T.M('Membrane').opacity = 0.45;
  const E = (g, n, m, sx, sy, sz, x, y, z, rx = 0, ry = 0, rz = 0) => { const o = S(g, n, m, 1, x, y, z); o.rotation.set(rx, ry, rz); o.scale.set(sx, sy, sz); return o; };
  const D = {
    head: [1.5, 1.5, 1.7], ut: [6.0, 4.2, 4.0], lt: [3.6, 1.4, 2.8], ua: [2.0, 3.1, 2.0], la: [2.0, 3.4, 2.0],
    hand: [1.8, 1.5, 1.6], ul: [1.9, 2.4, 1.9], ll: [1.6, 2.6, 1.6], foot: [1.8, 0.7, 2.6], legX: 1.25, armA: 0.22, neck: -0.45, headZ: -1.5,
  };
  const { root, P } = rig(T, 'OvergrownBoss', D);
  const rod = rodFn(T), beam = beamFn(T);
  const drip = (g, n, x, y, z, len = 0.5) => E(g, n + 'Bead', 'Membrane', 0.08, len / 2, 0.08, x, y - len / 2, z);

  // ---- helpers -------------------------------------------------------------
  // a growth BURSTING OUT of him: a split mound of swollen skin (mostly buried), lumps of falling size breaking out of it
  // along the outward normal nv (pale fungal flesh + olive growth alternating)
  const V = (a) => { const l = Math.hypot(...a); return a.map((c) => c / l); };
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
  const OFF = [[0, 0], [0.85, 0.3], [-0.7, 0.45], [0.3, -0.75], [-0.45, -0.6], [0.95, -0.35]];
  const growth = (g, n, p, nv, r, k) => {
    nv = V(nv);
    const t1 = V(cross(nv, Math.abs(nv[1]) > 0.8 ? [1, 0, 0] : [0, 1, 0])), t2 = cross(nv, t1);
    const at = (a, b, c) => [0, 1, 2].map((i) => p[i] + t1[i] * a + t2[i] * b + nv[i] * c);
    E(g, n + 'Mound', 'SkinDark', r * 1.4, r * 1.4, r * 1.4, ...at(0, 0, -r * 0.95));
    for (let i = 0; i < k; i++) {
      const o = OFF[i], rr = r * (1 - i * 0.13);
      E(g, n + i, i % 2 ? 'Growth' : 'Scar', rr, rr * 0.92, rr * 0.85, ...at(o[0] * r, o[1] * r, rr * 0.25 - i * 0.04));
    }
  };
  // a bracket-fungus cap rooted in the growth: a flat rounded cap + its darker gill + a root lump
  const cap = (g, n, w, d, x, y, z, rx, rz) => {
    E(g, n + 'Root', 'Growth', w * 0.3, 0.28, d * 0.3, x + (x < 0 ? 1 : -1) * w * 0.15, y - 0.05, z);
    E(g, n, 'Growth', w / 2, 0.12, d / 2, x, y, z, rx, 0, rz);
    E(g, n + 'Gill', 'SkinDark', w * 0.42, 0.07, d * 0.42, x, y - 0.09, z, rx, 0, rz);
  };
  // a soft tube along a smooth curve (catmull-rom) through pts: rods with a ball at every bend (hangs, never pokes)
  const vine = (g, n, m, r, pts, seg = 2) => {
    const Q = [pts[0], ...pts, pts[pts.length - 1]];
    let prev = null, k = 0;
    for (let i = 1; i < Q.length - 2; i++) {
      for (let j = i === 1 ? 0 : 1; j <= seg; j++) {
        const t = j / seg, p = [0, 1, 2].map((c) => 0.5 * (2 * Q[i][c] + (-Q[i - 1][c] + Q[i + 1][c]) * t
          + (2 * Q[i - 1][c] - 5 * Q[i][c] + 4 * Q[i + 1][c] - Q[i + 2][c]) * t * t
          + (-Q[i - 1][c] + 3 * Q[i][c] - 3 * Q[i + 1][c] + Q[i + 2][c]) * t * t * t));
        if (prev) { rod(g, n + k, m, r, prev, p); if (j < seg || i < Q.length - 3) S(g, n + 'Bend' + k, m, r, ...p); k++; }
        prev = p;
      }
    }
    return prev;
  };
  // a chain hanging from p: alternating links, the last one broken open
  const chain = (g, n, p, k, tilt = 0) => {
    for (let i = 0; i < k; i++) {
      const y = p[1] - 0.12 - i * 0.2, last = i === k - 1;
      B(g, n + i, i % 2 ? 'SteelDark' : 'Rust', i % 2 ? 0.2 : 0.07, 0.26, i % 2 ? 0.07 : 0.2, p[0] + i * tilt, y, p[2], 0, 0, last ? 0.6 : 0);
    }
  };
  // a plug port: a steel collar sunk into a swollen ring of skin, a little crust (the tube goes INTO him)
  const port = (g, n, p, ax) => {
    E(g, n + 'Swell', 'SkinDark', 0.3, 0.3, 0.3, ...p);
    C(g, n, 'Chrome', 0.14, 0.18, ...p, ...ax);
    E(g, n + 'Crust', 'Scar', 0.2, 0.06, 0.2, p[0], p[1] - 0.18, p[2]);
  };

  // ---------------------------------------------------------------- Head: small, shaved, low + forward; staples, a number
  const h = P.Head;
  B(h, 'Skull', 'Skin', 1.3, 1.3, 1.45, 0, 0.05, 0.02);
  B(h, 'Cranium', 'Skin', 1.12, 0.35, 1.3, 0, 0.78, 0.06);
  for (const s of [-1, 1]) B(h, N(s) + 'CraniumBevel', 'Skin', 0.32, 0.32, 1.28, s * 0.52, 0.66, 0.06, 0, 0, s * 0.78);
  B(h, 'BackSkull', 'Skin', 1.2, 0.9, 0.3, 0, 0.25, 0.78);
  B(h, 'Brow', 'SkinDark', 1.32, 0.22, 0.3, 0, 0.3, -0.66);
  [-0.4, -0.2, 0, 0.2, 0.4].forEach((x, i) => B(h, 'Staple' + i, 'Chrome', 0.06, 0.06, 0.22, x, 0.96, -0.15 + i * 0.12, 0, 0.3, 0));
  B(h, 'StapleScar', 'Scar', 0.95, 0.06, 0.08, 0, 0.955, 0.05, 0, 0.3, 0);
  for (const s of [-1, 1]) {
    const n = N(s);
    B(h, n + 'EyeSocket', 'Stitch', 0.36, 0.26, 0.06, s * 0.3, 0.06, -0.73);
    S(h, n + 'Eye', 'Eye', 0.07, s * 0.3, 0.06, -0.75);
    B(h, n + 'CheekHollow', 'SkinDark', 0.26, 0.42, 0.12, s * 0.46, -0.3, -0.64);
    B(h, n + 'Cheekbone', 'Skin', 0.3, 0.16, 0.2, s * 0.44, -0.08, -0.68);
    B(h, n + 'Ear', 'SkinDark', 0.12, 0.34, 0.26, s * 0.68, 0.0, 0.05);
    // an electrode pad on each temple, its lead run back under the skin to the nape
    C(h, n + 'Electrode', 'Polymer', 0.13, 0.08, s * 0.67, 0.42, -0.25, 0, 0, Math.PI / 2);
    B(h, n + 'ElectrodeLead', 'Cable', 0.06, 0.06, 0.85, s * 0.66, 0.38, 0.2, 0.15, 0, 0);
  }
  // the subject number, tattooed on the right side of the shaved scalp
  [0, 1, 2, 3].forEach((i) => B(h, 'ScalpNumber' + i, 'Stitch', 0.06, i === 2 ? 0.14 : 0.22, 0.06, 0.661, 0.15, 0.05 + i * 0.11));
  // the jaw: long and heavy, lipless, long teeth; drool + spore slime runs off it
  B(h, 'Jaw', 'Skin', 1.0, 0.48, 1.0, 0, -0.62, -0.15, 0.08, 0, 0);
  B(h, 'Chin', 'SkinDark', 0.5, 0.26, 0.22, 0, -0.8, -0.62);
  B(h, 'Mouth', 'Stitch', 0.64, 0.22, 0.06, 0, -0.44, -0.74);
  B(h, 'TeethUpper', 'Teeth', 0.58, 0.1, 0.07, 0, -0.37, -0.77);
  B(h, 'TeethLower', 'Teeth', 0.5, 0.09, 0.07, 0, -0.52, -0.76);
  B(h, 'LipScar', 'Scar', 0.3, 0.06, 0.06, -0.2, -0.3, -0.75, 0, 0, 0.2);
  growth(h, 'JawGrowth', [-0.5, -0.55, -0.25], [-1, -0.2, -0.3], 0.16, 3);
  drip(h, 'DripMask', 0.12, -0.62, -0.74, 0.42);
  X(h, 'DripMask', 0.12, -1.0, -0.74);

  // ---------------------------------------------------------------- UpperTorso: a heavy hunched body in a torn smock
  const u = P.UpperTorso;
  // the body: a broad chest, heavy traps rising into a short thick neck (the head hangs low + forward)
  B(u, 'Torso', 'Skin', 4.7, 3.5, 2.9, 0, -0.15, 0.15, -0.12, 0, 0);
  B(u, 'Belly', 'Skin', 3.9, 1.2, 2.7, 0, -1.6, 0.0);
  B(u, 'Traps', 'Skin', 3.4, 1.0, 2.4, 0, 1.55, 0.35, -0.25, 0, 0);
  B(u, 'Nape', 'Skin', 1.9, 0.9, 1.5, 0, 1.95, -0.45, -0.5, 0, 0);
  B(u, 'Neck', 'Skin', 1.05, 1.1, 1.0, 0, 1.95, -1.1, -0.7, 0, 0);
  for (const s of [-1, 1]) B(u, N(s) + 'NeckCord', 'SkinDark', 0.16, 1.0, 0.14, s * 0.32, 1.9, -1.55, -0.7, 0, -s * 0.15);
  // deltoids: the right a heavy shoulder under the smock's short sleeve; the left burst open by the growth
  B(u, 'RightDelt', 'Skin', 1.9, 1.45, 2.35, 2.8, 1.1, 0.15, 0, 0, -0.22);
  B(u, 'LeftDelt', 'Skin', 2.1, 1.65, 2.5, -2.9, 1.2, 0.1, 0, 0, 0.3);
  B(u, 'LeftDeltSplit', 'SkinDark', 1.3, 0.12, 1.9, -2.85, 2.06, 0.1, 0, 0, 0.22);
  // the containment smock: the body panel, the right yoke + sleeve cap; the left shoulder torn away round the growth
  B(u, 'GownBody', 'Bandage', 5.0, 3.0, 3.2, 0, -0.5, 0.15, -0.12, 0, 0);
  B(u, 'GownYokeR', 'Bandage', 2.4, 0.75, 3.15, 1.35, 1.2, 0.2, 0, 0, -0.15);
  B(u, 'GownYokeBack', 'Bandage', 1.6, 0.7, 0.18, -0.3, 1.05, 1.72, 0.12, 0, 0.08);
  B(u, 'GownShoulderSeamR', 'Scrubs', 2.42, 0.08, 0.1, 1.35, 1.56, -0.5, 0, 0, -0.15);
  // torn edge on the left: flaps of smock hanging + curling off the burst shoulder
  [[-1.25, 1.05, -1.4, 0.55, 0.3], [-2.0, 0.95, -1.15, 0.7, -0.35], [-2.45, 0.7, 0.2, 0.6, 0.5], [-1.9, 0.95, 1.5, 0.65, -0.25]]
    .forEach(([x, y, z, len, rz], i) => B(u, 'GownTornL' + i, i % 2 ? 'Scrubs' : 'Bandage', 0.5, len, 0.08, x, y - len / 2 + 0.1, z, z < 0 ? -0.25 : 0.25, Math.abs(z) < 1 ? Math.PI / 2 : 0, rz));
  // the V neckline and the tear down his sternum (skin + the blister over the spore heart)
  for (const s of [-1, 1]) beam(u, N(s) + 'Neckline', 'Scrubs', 0.18, 0.1, [s * 0.95, 1.05, -1.5], [s * 0.15, 0.15, -1.62]);
  B(u, 'ChestTear', 'Skin', 1.55, 1.9, 0.1, 0, 0.05, -1.56);
  B(u, 'ChestTearEdge', 'SkinDark', 1.65, 0.12, 0.11, 0, -0.9, -1.57, 0, 0, 0.1);
  [[-0.85, 0.4, 0.25], [0.88, -0.25, -0.3], [-0.75, -0.65, -0.35]].forEach(([x, y, rz], i) => B(u, 'TearFlap' + i, 'Bandage', 0.42, 0.5, 0.07, x, y, -1.63, 0, 0, rz));
  for (const s of [-1, 1]) [0.62, 0.22, -0.18].forEach((y, i) => B(u, N(s) + 'Rib' + i, 'Bone', 0.5, 0.1, 0.08, s * 0.5, y, -1.63, 0, 0, s * (0.28 + i * 0.08)));
  E(u, 'Cavity', 'Inner', 0.62, 0.62, 0.18, 0, 0.1, -1.6);
  S(u, 'CoreSac', 'Vein', 0.36, 0, 0.1, -1.6);
  S(u, 'Core', 'Spore', 0.32, 0, 0.1, -1.76);
  E(u, 'ChestBlister', 'Membrane', 0.72, 0.68, 0.36, 0, 0.1, -1.66);
  [[0.75, 0.6], [-0.7, -0.5], [0.65, -0.6], [-0.7, 0.55]].forEach(([x, y], i) =>
    rod(u, 'HeartVein' + i, 'Vein', 0.05, [x * 0.55, 0.1 + y * 0.55, -1.63], [x, 0.1 + y, -1.62]));
  // his subject number, on a patch sewn to the smock (front right + back)
  B(u, 'SubjectPatch', 'Hivis', 0.95, 0.62, 0.06, 1.5, 0.35, -1.55);
  [0, 1, 2, 3].forEach((i) => B(u, 'PatchNumber' + i, 'Stitch', 0.08, i === 1 ? 0.18 : 0.32, 0.06, 1.2 + i * 0.2, 0.33, -1.59));
  B(u, 'PatchStripe', 'HazDark', 0.95, 0.1, 0.07, 1.5, 0.6, -1.57);
  B(u, 'SubjectPatchBack', 'Hivis', 1.2, 0.75, 0.06, -1.25, -0.6, 1.83);
  [0, 1, 2, 3].forEach((i) => B(u, 'PatchNumberBack' + i, 'Stitch', 0.09, i === 1 ? 0.22 : 0.4, 0.06, -1.62 + i * 0.25, -0.62, 1.87));
  // grime + stains worked into the smock (no blood: spore slime, rust, sweat)
  B(u, 'GownGrime', 'Scrubs', 1.1, 0.7, 0.07, 1.55, -1.15, -1.6, 0, 0, 0.25);
  B(u, 'GownGrimeB', 'Scrubs', 0.8, 0.55, 0.07, 1.1, -1.25, -1.605, 0, 0, -0.35);
  B(u, 'GownSlime', 'Growth', 0.5, 1.0, 0.07, -0.5, -1.1, -1.61, 0, 0, 0.1);
  B(u, 'GownRust', 'Rust', 0.45, 0.7, 0.07, 0.7, -0.6, -1.6);
  B(u, 'GownGrimeBack', 'Scrubs', 2.2, 1.0, 0.07, 0.6, -1.4, 1.84);
  for (const s of [-1, 1]) B(u, N(s) + 'GownGrimeSide', 'Scrubs', 0.07, 1.2, 1.8, s * 2.52, -1.2, 0.2);
  // the restraint harness: a chest strap (right shoulder -> left hip), the left one SNAPPED and hanging, a waist strap
  beam(u, 'HarnessStrapR', 'Leather', 0.34, 0.1, [1.6, 1.4, -1.35], [-1.7, -1.5, -1.63]);
  B(u, 'HarnessRing', 'Chrome', 0.34, 0.34, 0.1, -0.05, -0.05, -1.7, 0, 0, 0.78);
  beam(u, 'HarnessStrapL', 'Leather', 0.34, 0.1, [-1.5, 1.05, -1.62], [-0.85, 0.35, -1.68]);
  B(u, 'HarnessSnapL', 'Leather', 0.32, 0.75, 0.1, -0.75, -0.05, -1.72, 0.15, 0, -0.25);
  B(u, 'HarnessSnapFray', 'Scar', 0.3, 0.12, 0.11, -0.66, -0.42, -1.73, 0.15, 0, -0.25);
  B(u, 'WaistStrap', 'Leather', 5.12, 0.38, 3.34, 0, -1.5, 0.15, -0.05, 0, 0);
  B(u, 'WaistBuckle', 'Brass', 0.42, 0.46, 0.1, 0.55, -1.5, -1.6);
  B(u, 'WaistStrapEnd', 'Leather', 0.3, 0.8, 0.1, 2.62, -1.95, -0.6, 0, 0.4, 0.25);
  B(u, 'WaistStrapBuckleEnd', 'Brass', 0.3, 0.3, 0.1, 2.68, -2.3, -0.62, 0, 0.4, 0.25);
  for (const s of [-1, 1]) beam(u, N(s) + 'RigStrap', 'Leather', 0.32, 0.1, [s * 0.75, 1.95, 1.5], [s * 1.3, 1.75, -1.2]);

  // the IV / FEEDING RIG strapped to his back: a plate, two posts + a crossbar up behind his head, two drip bags, a pump
  B(u, 'RigPlate', 'SteelDark', 2.1, 2.3, 0.2, 0.1, 0.25, 1.82, 0.1, 0, 0);
  for (const s of [-1, 1]) {
    const n = N(s), x = 0.1 + s * 0.85;
    C(u, n + 'RigPost', 'Steel', 0.08, 4.0, x, 1.35, 2.02);
    C(u, n + 'RigPostFoot', 'SteelDark', 0.13, 0.25, x, -0.7, 2.02);
    rod(u, n + 'RigBrace', 'SteelDark', 0.05, [x, -0.4, 1.95], [0.1 - s * 0.6, 1.2, 1.95]);
    S(u, n + 'RigBolt', 'Chrome', 0.07, 0.1 + s * 0.85, 1.3, 1.95);
  }
  B(u, 'RigBar', 'Steel', 2.0, 0.13, 0.13, 0.1, 3.3, 2.02);
  B(u, 'RigPump', 'SteelDark', 0.75, 0.62, 0.45, 0.15, 0.15, 2.15);
  C(u, 'RigPumpDial', 'Chrome', 0.15, 0.06, 0.32, 0.25, 2.4, Math.PI / 2, 0, 0);
  C(u, 'RigPumpVent', 'Chrome', 0.1, 0.18, 0.4, 0.5, 2.3);
  // the drip bags: hooked on the bar, cloudy olive fluid, a drip chamber under each
  for (const [k, x] of [['A', -0.4], ['B', 0.6]]) {
    B(u, 'IVHook' + k, 'Chrome', 0.06, 0.22, 0.06, x, 3.15, 2.02);
    B(u, 'IVBag' + k, 'Tube', 0.55, 0.78, 0.16, x, 2.68, 2.02);
    B(u, 'IVFluid' + k, 'Growth', 0.47, k === 'A' ? 0.38 : 0.5, 0.17, x, k === 'A' ? 2.5 : 2.56, 2.02);
    B(u, 'IVLabel' + k, 'Hivis', 0.3, 0.2, 0.17, x + 0.06, 2.82, 2.03);
    C(u, 'IVChamber' + k, 'Tube', 0.07, 0.24, x, 2.16, 2.02);
  }
  // tube 0: bag A -> loops down -> plugged into the back of his neck
  vine(u, 'FeedTube0', 'Tube', 0.07, [[-0.4, 2.04, 2.02], [-0.6, 1.9, 2.3], [-0.65, 1.75, 1.95], [-0.45, 1.85, 1.5]]);
  port(u, 'NeckPort', [-0.45, 1.85, 1.45], [Math.PI / 2, 0, 0]);
  drip(u, 'DripTube0', -0.45, 1.67, 1.5, 0.4);
  X(u, 'DripTube0', -0.45, 1.6, 1.55);
  X(u, 'GasTube0', -0.45, 1.85, 1.6);
  // tube 1: bag B -> over his right shoulder -> down into the port in his upper chest
  vine(u, 'FeedTube1', 'Tube', 0.07, [[0.6, 2.04, 2.02], [1.0, 2.15, 1.4], [1.35, 2.05, 0.3], [1.3, 1.6, -1.2], [0.95, 1.05, -1.62]]);
  port(u, 'ChestPort', [0.92, 0.98, -1.6], [Math.PI / 2, 0, 0]);
  drip(u, 'DripTube1', 0.92, 0.8, -1.66, 0.45);
  X(u, 'DripTube1', 0.92, 0.75, -1.7);
  X(u, 'GasTube1', 0.92, 0.98, -1.75);
  // tube 2: off the pump, torn, hanging down his back
  const te = vine(u, 'FeedTube2', 'Tube', 0.08, [[0.35, -0.12, 2.38], [0.6, -0.55, 2.55], [0.7, -1.25, 2.45], [0.6, -1.9, 2.3]]);
  E(u, 'FeedTube2Tear', 'Rubber', 0.11, 0.07, 0.11, te[0], te[1], te[2]);
  drip(u, 'DripTube2', te[0], te[1] - 0.05, te[2], 0.5);
  X(u, 'DripTube2', te[0], te[1] - 0.25, te[2]);
  X(u, 'GasTube2', te[0], te[1], te[2]);

  // the growth bursting out of his LEFT shoulder + side (fungal masses splitting skin and smock), small ones on neck + back
  growth(u, 'ShoulderGrowth', [-3.0, 2.1, 0.15], [-0.3, 1, 0], 0.75, 6);
  growth(u, 'ChestGrowth', [-2.25, 1.2, -1.45], [-0.3, 0.3, -1], 0.48, 5);
  growth(u, 'ShoulderGrowthB', [-3.45, 1.1, -0.45], [-1, 0.2, -0.4], 0.5, 5);
  growth(u, 'BackGrowth', [-2.1, 1.45, 1.45], [-0.3, 0.3, 1], 0.5, 5);
  growth(u, 'SideGrowth', [-2.55, -0.35, -0.75], [-1, 0, -0.4], 0.38, 4);
  growth(u, 'NeckGrowth', [-0.75, 2.15, -0.75], [-0.4, 1, -0.3], 0.22, 3);
  growth(u, 'BackGrowthSmall', [1.65, 0.75, 1.75], [0.3, 0, 1], 0.24, 3);
  cap(u, 'CapA', 1.3, 0.95, -3.45, 1.85, -0.35, 0.2, 0.4);
  cap(u, 'CapB', 1.0, 0.8, -2.6, 1.95, 1.3, -0.25, 0.3);
  cap(u, 'CapC', 0.8, 0.65, -3.6, 0.5, 0.35, 0.1, 0.85);
  S(u, 'SporePodA', 'Spore', 0.13, -2.75, 2.45, -0.3);
  S(u, 'SporePodB', 'Spore', 0.12, -2.2, 1.65, 1.95);
  X(u, 'GasVentA', -2.2, 1.95, 2.05);
  X(u, 'GasVentB', 0.4, 0.62, 2.38);
  [[-2.2, 1.95, -1.05], [-2.6, 1.6, 1.25], [-2.3, 0.3, -1.25]].forEach(([x, y, z], i) =>
    B(u, 'SkinSplit' + i, 'Scar', 0.55, 0.1, 0.1, x, y, z, 0, 0, 0.5 + i * 0.3));
  drip(u, 'DripGrowth', -2.4, -0.7, -1.05, 0.4);

  // ---------------------------------------------------------------- LowerTorso: the smock over his hips, scrub trousers
  const l = P.LowerTorso;
  B(l, 'Hips', 'Skin', 3.0, 1.2, 2.3);
  B(l, 'Trousers', 'Gown', 3.2, 0.75, 2.45, 0, -0.35, 0);
  B(l, 'GownHips', 'Bandage', 3.5, 1.0, 2.8, 0, 0.2, 0.05);
  B(l, 'GownHipGrime', 'Scrubs', 3.52, 0.35, 2.82, 0, -0.15, 0.05);
  B(l, 'Drawstring', 'Scrubs', 0.12, 0.45, 0.06, 0.3, -0.5, -1.25, 0, 0, 0.1);

  // ---------------------------------------------------------------- Arms: RIGHT a heavy man's arm, LEFT the growth's club
  {
    const ua = P.RightUpperArm, la = P.RightLowerArm, hd = P.RightHand;
    B(ua, 'Arm', 'Skin', 1.5, 3.2, 1.5);
    B(ua, 'Deltoid', 'Skin', 1.75, 1.35, 1.8, -0.25, 1.0, 0);
    B(ua, 'Bicep', 'Skin', 1.15, 1.35, 0.45, 0, -0.2, -0.72);
    B(ua, 'Tricep', 'SkinDark', 1.1, 1.4, 0.4, 0, 0.0, 0.7);
    B(ua, 'Sleeve', 'Bandage', 1.85, 1.0, 1.88, -0.2, 0.95, 0, 0, 0, 0.1);
    B(ua, 'SleeveHem', 'Scrubs', 1.88, 0.14, 1.9, -0.17, 0.47, 0, 0, 0, 0.1);
    B(ua, 'SleeveRag', 'Bandage', 0.4, 0.5, 0.07, 0.4, 0.3, -0.92, 0, 0, -0.2);
    B(ua, 'Elbow', 'SkinDark', 1.38, 0.45, 1.38, 0, -1.5, 0.05);
    B(ua, 'Bruise', 'Vein', 0.06, 0.7, 0.55, 0.76, -0.6, 0.1);
    B(la, 'Forearm', 'Skin', 1.45, 3.4, 1.4);
    B(la, 'ForearmMass', 'Skin', 1.62, 1.5, 1.55, 0, 0.75, 0);
    B(la, 'ForearmTendon', 'SkinDark', 0.14, 1.9, 0.1, -0.35, -0.2, -0.71);
    // the IV cannula in the inside of his forearm, its line torn off and hanging
    B(la, 'CannulaTape', 'Bandage', 0.5, 0.36, 0.08, -0.25, 0.45, -0.75);
    C(la, 'Cannula', 'Chrome', 0.07, 0.2, -0.25, 0.45, -0.86, Math.PI / 2, 0, 0);
    const ie = vine(la, 'IVLine', 'Tube', 0.06, [[-0.25, 0.45, -0.94], [-0.1, 0.25, -1.05], [0.0, -0.2, -0.98], [0.05, -0.65, -0.86]]);
    drip(la, 'DripIV', ie[0], ie[1], ie[2], 0.35);
    X(la, 'DripIV', ie[0], ie[1] - 0.35, ie[2]);
    B(la, 'IDBand', 'Hivis', 1.5, 0.18, 1.45, 0, -0.95, 0);
    B(la, 'WristCuff', 'SteelDark', 1.62, 0.45, 1.58, 0, -1.42, 0);
    B(la, 'CuffRust', 'Rust', 0.5, 0.46, 0.06, 0.2, -1.42, -0.8);
    C(la, 'CuffLoop', 'Chrome', 0.1, 0.1, 0.84, -1.42, 0, 0, 0, Math.PI / 2);
    chain(la, 'ChainR', [0.9, -1.45, 0], 3, 0.03);
    // a big blunt fist
    B(hd, 'Fist', 'Skin', 1.65, 1.25, 1.45, 0, 0.0, 0);
    B(hd, 'Knuckles', 'SkinDark', 1.7, 0.36, 0.5, 0, -0.45, -0.52);
    [-0.6, -0.2, 0.2, 0.6].forEach((x, i) => B(hd, 'Finger' + i, 'Skin', 0.38, 0.5, 0.55, x, -0.52, -0.35));
    B(hd, 'Thumb', 'Skin', 0.45, 0.8, 0.5, -0.85, -0.05, -0.38, 0, 0, 0.15);
    B(hd, 'HandVein', 'Vein', 0.08, 0.06, 0.9, 0.3, 0.64, 0.1);
  }
  {
    const ua = P.LeftUpperArm, la = P.LeftLowerArm, hd = P.LeftHand;
    B(ua, 'Arm', 'Skin', 1.85, 3.2, 1.85);
    B(ua, 'Deltoid', 'Skin', 2.1, 1.5, 2.1, 0.3, 1.0, 0);
    B(ua, 'Bicep', 'Skin', 1.4, 1.4, 0.5, 0, -0.2, -0.95);
    B(ua, 'Elbow', 'SkinDark', 1.75, 0.45, 1.75, 0, -1.5, 0.05);
    // the smock sleeve burst off this arm: rags still caught round the shoulder
    [[0.5, 1.05, -1.0, 0.6, -0.2], [0.85, 0.95, 0.4, 0.55, 0.3], [0.2, 1.0, 1.0, 0.5, 0.15]].forEach(([x, y, z, len, rz], i) =>
      B(ua, 'SleeveRag' + i, i === 1 ? 'Scrubs' : 'Bandage', 0.48, len, 0.07, x, y - len / 2 + 0.25, z, 0, Math.abs(z) < 0.6 ? Math.PI / 2 : 0, rz));
    growth(ua, 'ArmGrowth', [-1.0, 0.45, -0.1], [-1, 0.2, -0.2], 0.74, 6);
    growth(ua, 'ArmGrowthB', [0.0, 0.15, -1.0], [-0.2, 0, -1], 0.55, 5);
    growth(ua, 'ArmGrowthC', [-0.6, -0.8, 0.85], [-0.4, 0, 1], 0.36, 3);
    cap(ua, 'ArmCap', 1.1, 0.95, -1.35, 1.05, 0.2, 0, 0.5);
    [[-0.85, -0.35, -0.85], [0.6, 0.6, -0.95]].forEach(([x, y, z], i) => B(ua, 'SkinSplit' + i, 'Scar', 0.08, 0.7, 0.1, x, y, z, 0, 0, 0.3 - i * 0.6));
    // the forearm: swollen into the club, split by growth, a see-through blister on it
    B(la, 'Forearm', 'Skin', 2.0, 3.4, 1.95);
    B(la, 'ForearmSwell', 'SkinDark', 2.25, 1.6, 2.2, 0, -0.6, 0.02);
    growth(la, 'ForearmGrowth', [-1.15, -0.35, 0.2], [-1, 0, 0.3], 0.74, 6);
    growth(la, 'ForearmGrowthB', [-0.3, 0.75, 1.05], [-0.3, 0.2, 1], 0.5, 5);
    growth(la, 'ForearmGrowthFront', [-0.45, -0.55, -1.05], [-0.3, 0, -1], 0.52, 5);
    cap(la, 'ForearmCapA', 1.4, 1.25, -1.5, 0.8, -0.2, 0.3, 0.55);
    cap(la, 'ForearmCapB', 0.9, 0.95, -1.5, -0.5, -0.5, 0.2, 0.75);
    B(la, 'Inner', 'Inner', 0.85, 1.0, 0.12, 0.25, 0.25, -1.0);
    S(la, 'ArmSac', 'Growth', 0.22, 0.25, 0.2, -1.02);
    E(la, 'ArmBlister', 'Membrane', 0.5, 0.58, 0.22, 0.25, 0.25, -1.03);
    // the wrist cuff, tilted where the swelling burst it, a growth over its edge, broken chain off the inside
    B(la, 'WristCuff', 'SteelDark', 2.18, 0.42, 2.12, 0, -1.45, 0, 0, 0, 0.1);
    B(la, 'CuffRust', 'Rust', 0.6, 0.43, 0.06, 0.25, -1.43, -1.07, 0, 0, 0.1);
    growth(la, 'CuffGrowth', [-1.0, -1.35, -0.6], [-1, 0, -0.6], 0.32, 3);
    chain(la, 'ChainL', [1.1, -1.5, 0.1], 2, -0.02);
    // the club of a hand: a huge fist half-swallowed by growth, knuckles still a man's
    B(hd, 'Fist', 'Skin', 1.95, 1.45, 1.7, 0, 0.05, 0);
    B(hd, 'Knuckles', 'SkinDark', 2.0, 0.4, 0.55, 0, -0.5, -0.6);
    [-0.7, -0.24, 0.24, 0.7].forEach((x, i) => B(hd, 'Finger' + i, i < 2 ? 'SkinDark' : 'Skin', 0.44, 0.55, 0.62, x, -0.58, -0.4));
    B(hd, 'Thumb', 'Skin', 0.5, 0.85, 0.55, 1.0, -0.05, -0.42, 0, 0, -0.15);
    growth(hd, 'ClubGrowth', [-0.85, 0.1, 0.25], [-1, 0, 0.35], 0.66, 6);
    growth(hd, 'KnuckleGrowth', [-0.55, -0.6, -0.75], [-0.5, -0.3, -1], 0.3, 3);
    drip(hd, 'DripHandSlime', -0.35, -0.75, -0.3, 0.5);
    X(hd, 'DripHand', -0.35, -1.3, -0.3);
  }

  // ---------------------------------------------------------------- Legs: scrub trousers torn at the shin, bare heavy feet
  for (const s of [-1, 1]) {
    const n = N(s), cn = s < 0 ? 'L' : 'R';
    const ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
    B(ul, 'Thigh', 'Gown', 1.6, 2.5, 1.6);
    B(ul, 'ThighFold', 'GownDark', 1.62, 0.1, 1.62, 0, -0.4, 0, 0.1, 0, s * 0.12);
    B(ul, 'KneeBag', 'Gown', 1.66, 0.5, 1.66, 0, -1.05, -0.04, 0.08, 0, 0);
    // the smock's skirt over the thigh: front/back/side panels, a torn uneven hem
    B(ul, 'GownSkirtFront' + cn, 'Bandage', 1.75, 1.25, 0.12, 0, 0.6, -0.86);
    B(ul, 'GownSkirtBack' + cn, 'Bandage', 1.75, 1.35, 0.12, 0, 0.55, 0.86);
    B(ul, 'GownSkirtSide' + cn, 'Bandage', 0.12, 1.25, 1.75, s * 0.86, 0.6, 0);
    B(ul, 'GownSkirtGrime' + cn, 'Scrubs', 1.77, 0.4, 1.77, 0, 0.12, 0);
    [[-0.5, 0.4, 0.1], [0.15, 0.6, -0.1], [0.55, 0.3, 0.15]].forEach(([x, len, rz], i) =>
      B(ul, 'GownTatter' + cn + i, i === 1 ? 'Scrubs' : 'Bandage', 0.45, len, 0.08, x, -0.05 - len / 2, s < 0 ? 0.88 : -0.88, 0, 0, rz));
    B(ll, 'ShinTrouser', 'Gown', 1.42, 1.15, 1.42, 0, 0.72, 0);
    [[-0.5, 0.35], [0.0, 0.5], [0.5, 0.3]].forEach(([x, len], i) =>
      B(ll, 'TrouserRag' + i, 'GownDark', 0.42, len, 0.07, x, 0.15 - len / 2, -0.72, -0.05, 0, (i - 1) * 0.15));
    B(ll, 'TrouserRagBack', 'GownDark', 0.9, 0.35, 0.07, 0, 0.02, 0.72);
    B(ll, 'Calf', 'Skin', 1.3, 1.75, 1.3, 0, -0.45, 0);
    B(ll, 'CalfMuscle', 'Skin', 0.95, 0.95, 0.35, 0, -0.1, 0.65);
    B(ll, 'Ankle', 'SkinDark', 1.2, 0.4, 1.2, 0, -1.2, 0);
    B(ll, 'ShinBruise', 'Vein', 0.5, 0.6, 0.06, s * 0.15, -0.55, -0.66);
    if (s < 0) { // a cannula port in the back of the left calf, its tube torn short (gas leaks from it)
      port(ll, 'CalfPort', [0.35, -0.35, 0.68], [Math.PI / 2, 0, 0]);
      const le = vine(ll, 'LegTube', 'Tube', 0.06, [[0.35, -0.35, 0.82], [0.45, -0.55, 0.95], [0.5, -0.85, 0.9]]);
      X(ll, 'GasLeg', le[0], le[1], le[2]);
    }
    // bare, heavy feet: a broad pad, blunt toes (no nails), a heel
    B(f, 'Foot', 'Skin', 1.45, 0.5, 2.1, 0, -0.1, 0.0, 0, s * 0.06, 0);
    B(f, 'Instep', 'Skin', 1.25, 0.32, 1.2, 0, 0.3, 0.35);
    B(f, 'Heel', 'SkinDark', 1.2, 0.45, 0.5, 0, -0.12, 1.05);
    [-0.5, -0.17, 0.17, 0.5].forEach((x, i) => B(f, 'Toe' + i, 'Skin', 0.32, 0.36, 0.42, x + s * 0.06, -0.165, -1.2, 0, s * 0.06, 0));
    B(f, 'ToeKnuckles', 'SkinDark', 1.35, 0.12, 0.3, s * 0.06, 0.0, -1.02);
  }
  return root;
}

export const KIT = { OvergrownBoss };
