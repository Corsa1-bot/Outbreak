// Outbreak — Map 3 (The Lab) zombies: SubjectZombie, the hazmat crawler (first seen dropping from the vent in the
// Blackwell vault ending). Brief: brief-subject.md. Normal-zombie scale (~6 studs, like the Map 1 Feral).
// Box/Cylinder/Sphere only; 15 R15 groups from rig(), no extra groups, no Core. Glow: Toxin only (eyes + status lamp).
// v2 (user 2026-12-18 "more of a zombie vibe ... some broken clothing"): visor smashed half open on a rotted face, head
// hung + tilted, right glove gone (bare rotted hand, no claws), rips with ribs / bone, a snapped strap, rags.
// Names follow tools/design/zombie_upgrade.luau (the new zombies' worked look): suit pieces are cloth (Overall*, Sleeve:
// folds + ragged free ends), skin plates named *Tear get torn suit edges round them, thin Overall* pieces hang as rags.
import { tools, rig, lit, N } from '../Map2Bosses/asylum-base.js';

// three hazmat types (user 2026-12-18 "3 of these hazmat types, same style just different things"): one builder, V picks
// the suit colour, the head (smashed visor / twin-filter gas mask / hood torn off), the back (air tank / sprayer drum /
// none), which hand lost its glove, which trouser leg is ripped. Canvas = suit, CanvasDirty = grime, Coat = panels,
// Bandage = reflective tape (Containment), CoatWear = filth.
const BASE = { Skin: 0x6f7764, SkinDark: 0x474d40, CoatWear: 0x4a3f22, Visor: 0x1f2b29, Polymer: 0x2a2b29, Rubber: 0x24211f, Teeth: 0x9c9272 };
const VARIANTS = {
  SubjectZombie: { pal: { Canvas: 0xbc9622, CanvasDirty: 0x7d6420, Coat: 0x9a7a1a }, head: 'visor', back: 'tank', bare: 1, ragLeg: -1, snapStrap: -1 },
  DeconZombie: { pal: { Canvas: 0xa3a79a, CanvasDirty: 0x666a5e, Coat: 0x83877b }, head: 'mask', back: 'sprayer', bare: 0, ragLeg: 1, snapStrap: 0 },
  ContainmentZombie: { pal: { Canvas: 0xb0561d, CanvasDirty: 0x6a381b, Coat: 0x8a4418, Bandage: 0x9a9e9b }, head: 'bare', back: 'none', bare: -1, ragLeg: 1, snapStrap: 0 },
};

function hazmat(THREE, name) {
  const V = VARIANTS[name];
  const T = lit(tools(THREE, { ...BASE, ...V.pal }), {}), { B, C, S, G } = T;
  // the visor is dark smoked glass, not a glow
  T.M('Visor').emissive.setHex(0x000000); T.M('Visor').emissiveIntensity = 0; T.M('Visor').opacity = 0.55;
  const D = {
    head: [1.15, 1.2, 1.15], ut: [2.0, 1.7, 1.15], lt: [1.85, 0.5, 1.05], ua: [0.8, 1.2, 0.8], la: [0.75, 1.25, 0.75],
    hand: [0.7, 0.45, 0.55], ul: [0.9, 1.2, 0.9], ll: [0.8, 1.3, 0.8], foot: [0.8, 0.4, 1.2], legX: 0.48, armA: 0.18, neck: -0.2, headZ: -0.4,
  };
  const { root, P } = rig(T, name, D);
  const UP = new THREE.Vector3(0, 1, 0);
  const PI2 = Math.PI / 2;
  // corrugated hose: alternating fat / thin rings along a quadratic curve a -> b -> c (part-local)
  const hose = (g, n, a, b, c, count, rFat = 0.12, rThin = 0.095) => {
    const at = (t) => [0, 1, 2].map((k) => (1 - t) * (1 - t) * a[k] + 2 * (1 - t) * t * b[k] + t * t * c[k]);
    let len = 0, prev = at(0);
    for (let i = 1; i <= 24; i++) { const p = at(i / 24); len += Math.hypot(p[0] - prev[0], p[1] - prev[1], p[2] - prev[2]); prev = p; }
    const L = (len / count) * 1.02;
    for (let i = 0; i < count; i++) {
      const t = (i + 0.5) / count, p = at(t), q = at(Math.min(1, t + 0.01)), r = at(Math.max(0, t - 0.01));
      const d = new THREE.Vector3(q[0] - r[0], q[1] - r[1], q[2] - r[2]).normalize();
      const o = C(g, n + i, i % 2 ? 'Polymer' : 'Rubber', i % 2 ? rThin : rFat, L, ...p);
      o.quaternion.setFromUnitVectors(UP, d);
    }
    return at(1);
  };
  // build in a rotated temp frame, then bake the meshes flat into the part group
  const bake = (part, pos, rot, build) => {
    const t = G(part, '_tmp', ...pos, ...rot); build(t);
    root.updateMatrixWorld(true);
    for (const c of [...t.children]) part.attach(c);
    part.remove(t);
  };

  // ---- Head: hung forward + tilted; boxy hood (ripped on the right), the visor smashed half open on a rotted face
  bake(P.Head, [0, -0.04, -0.06], [0.16, 0.06, -0.17], (h) => {
   if (V.head !== 'bare') {
    B(h, 'Hood', 'Canvas', 1.4, 1.35, 1.4, 0, 0.05, 0.05);
    B(h, 'HoodTopSeam', 'Coat', 1.43, 0.08, 1.1, 0, 0.73, 0.1);
    B(h, 'HoodBackGrime', 'CanvasDirty', 1.1, 0.7, 0.05, 0, -0.05, 0.77);
    B(h, 'HoodChin', 'Canvas', 1.36, 0.32, 1.3, 0, -0.62, 0.08);
    B(h, 'NeckTape', 'Rubber', 1.44, 0.13, 1.44, 0, -0.66, 0.08);
    for (const s of [-1, 1]) {
      B(h, N(s) + 'HoodSideSeam', 'Coat', 0.05, 1.2, 0.08, s * 0.71, 0.0, 0.1);
      B(h, N(s) + 'HoodVent', 'SteelDark', 0.06, 0.18, 0.18, s * 0.72, 0.35, 0.3);
    }
    B(h, 'LeftHoodGrime', 'CanvasDirty', 0.05, 0.4, 0.7, -0.71, -0.35, 0.15);
   }
   if (V.head === 'visor') {
    // the hood ripped open on the right: scalp + a torn flap folding down
    B(h, 'HoodRipEdge', 'CanvasDirty', 0.05, 0.5, 0.52, 0.715, 0.22, 0.12);
    B(h, 'HoodRipScalp', 'SkinDark', 0.05, 0.38, 0.4, 0.725, 0.24, 0.12);
    B(h, 'HoodRipSkin', 'Skin', 0.04, 0.16, 0.18, 0.74, 0.3, 0.2);
    B(h, 'HoodRipFlap', 'Canvas', 0.05, 0.32, 0.34, 0.76, -0.06, -0.1, 0.25, 0.2, -0.3);
    // rotted face (no nose: the zombie rule), sunken sockets, cheekbones through, the jaw hanging open on bad teeth
    B(h, 'Face', 'SkinDark', 0.94, 0.62, 0.04, 0, 0.12, -0.67);
    B(h, 'Brow', 'Skin', 0.84, 0.1, 0.06, 0, 0.34, -0.69, 0, 0, 0.05);
    B(h, 'Forehead', 'Skin', 0.5, 0.08, 0.04, 0.12, 0.42, -0.685);
    for (const s of [-1, 1]) {
      B(h, N(s) + 'EyeSocket', 'Stitch', 0.22, 0.17, 0.03, s * 0.2, 0.21, -0.695);
      S(h, N(s) + 'Eye', 'Toxin', 0.062, s * 0.2, 0.21, -0.705);
      B(h, N(s) + 'Cheekbone', 'Bone', 0.16, 0.06, 0.04, s * 0.3, 0.08, -0.7, 0, 0, s * 0.2);
      B(h, N(s) + 'CheekRot', 'Skin', 0.12, 0.12, 0.04, s * 0.34, -0.02, -0.695);
    }
    B(h, 'NoseHole', 'Stitch', 0.1, 0.08, 0.03, 0, 0.08, -0.7);
    B(h, 'Mouth', 'Stitch', 0.42, 0.16, 0.03, 0, -0.08, -0.7);
    for (let i = 0; i < 5; i++) B(h, 'UpperTooth' + i, 'Teeth', 0.06, 0.08 - (i % 2) * 0.02, 0.03, -0.16 + i * 0.08, -0.03, -0.71);
    B(h, 'Jaw', 'Skin', 0.46, 0.12, 0.06, 0.02, -0.22, -0.7, 0, 0, -0.06);
    for (let i = 0; i < 4; i++) B(h, 'LowerTooth' + i, 'Teeth', 0.06, 0.07, 0.03, -0.11 + i * 0.08, -0.15, -0.715);
    // visor: rubber ring, glass left only on the right half + a low strip, jagged shards round the hole, cracks
    B(h, 'VisorTop', 'Rubber', 1.16, 0.1, 0.16, 0, 0.48, -0.74);
    B(h, 'VisorBottom', 'Rubber', 1.16, 0.12, 0.16, 0, -0.26, -0.74);
    for (const s of [-1, 1]) B(h, N(s) + 'VisorSide', 'Rubber', 0.11, 0.74, 0.16, s * 0.525, 0.11, -0.74);
    B(h, 'VisorGlass', 'Visor', 0.46, 0.62, 0.03, -0.24, 0.12, -0.77);
    B(h, 'VisorGlassLow', 'Visor', 0.3, 0.1, 0.03, 0.31, -0.14, -0.77);
    [[0.0, 0.38, 0.13, 0.12, 0.5], [0.02, 0.18, 0.1, 0.16, -0.3], [0.01, -0.02, 0.12, 0.1, 0.8],
      [0.2, -0.07, 0.14, 0.08, 0.3], [0.42, -0.06, 0.1, 0.1, -0.6], [0.44, 0.42, 0.1, 0.08, 0.4]].forEach(([x, y, w, ht, r], i) =>
      B(h, 'VisorShard' + i, 'Visor', w, ht, 0.03, x, y, -0.77, 0, 0, r));
    const hit = [-0.04, 0.22];
    B(h, 'CrackHit', 'Chrome', 0.07, 0.07, 0.02, hit[0], hit[1], -0.79, 0, 0, 0.6);
    [[0.34, 2.84], [0.4, 3.64], [0.36, -2.2], [0.3, 2.3], [0.34, -1.75]].forEach(([len, ang], i) => {
      const x = hit[0] + Math.cos(ang) * len / 2, y = hit[1] + Math.sin(ang) * len / 2;
      B(h, 'Crack' + i, 'Chrome', len, 0.03, 0.015, x, y, -0.79, 0, 0, ang);
    });
    B(h, 'CrackBranch', 'Chrome', 0.16, 0.025, 0.015, -0.32, 0.0, -0.79, 0, 0, 0.7);
    // respirator, grill, filter can on the left, hose collar on the right
    B(h, 'Respirator', 'Polymer', 0.62, 0.34, 0.3, 0, -0.47, -0.8);
    B(h, 'RespPlate', 'Steel', 0.38, 0.2, 0.05, 0, -0.47, -0.97);
    for (let i = 0; i < 3; i++) B(h, 'RespSlat' + i, 'SteelDark', 0.3, 0.03, 0.03, 0, -0.41 - i * 0.065, -1.0);
    C(h, 'FilterRim', 'Rubber', 0.2, 0.08, -0.4, -0.52, -0.86, PI2, 0, 0);
    C(h, 'Filter', 'Steel', 0.17, 0.24, -0.4, -0.52, -0.98, PI2, 0, 0);
    C(h, 'FilterFace', 'SteelDark', 0.12, 0.03, -0.4, -0.52, -1.11, PI2, 0, 0);
    B(h, 'FilterBand', 'Coat', 0.36, 0.05, 0.05, -0.4, -0.52, -1.05);
    C(h, 'HoseCollar', 'Steel', 0.13, 0.12, 0.34, -0.52, -0.82, 0, 0, PI2);
   } else if (V.head === 'mask') {
    // Decon: a full-face rubber gas mask over the hood: two round lenses (the right one punched out, the eye glowing in
    // the hole; the left cracked, the eye behind it), a snout with twin filter cans, head straps
    B(h, 'MaskFace', 'Rubber', 1.02, 0.86, 0.12, 0, 0.02, -0.72);
    B(h, 'MaskBrow', 'Rubber', 0.9, 0.1, 0.14, 0, 0.4, -0.74);
    B(h, 'MaskStrap', 'Rubber', 1.43, 0.09, 1.0, 0, 0.18, 0.12);
    B(h, 'MaskStrapTop', 'Rubber', 0.09, 0.09, 1.3, 0, 0.73, 0.05);
    B(h, 'MaskGrime', 'CoatWear', 0.6, 0.12, 0.03, 0.1, -0.15, -0.785);
    for (const s of [-1, 1]) {
      C(h, N(s) + 'LensRing', 'Steel', 0.2, 0.07, s * 0.24, 0.16, -0.8, PI2, 0, 0);
      B(h, N(s) + 'LensSocket', 'Stitch', 0.26, 0.2, 0.03, s * 0.24, 0.16, -0.785);
      S(h, N(s) + 'Eye', 'Toxin', 0.06, s * 0.24, 0.16, -0.8);
    }
    C(h, 'LeftLens', 'Visor', 0.15, 0.03, -0.24, 0.16, -0.84, PI2, 0, 0);
    B(h, 'LensCrack0', 'Chrome', 0.24, 0.025, 0.015, -0.24, 0.17, -0.86, 0, 0, 0.6);
    B(h, 'LensCrack1', 'Chrome', 0.16, 0.025, 0.015, -0.2, 0.12, -0.86, 0, 0, -0.9);
    [[0.15, 0.27, 0.6], [0.36, 0.22, -0.4], [0.32, 0.06, 1.1]].forEach(([x, y, r], i) =>
      B(h, 'LensShard' + i, 'Visor', 0.08, 0.06, 0.03, x, y, -0.84, 0, 0, r));
    B(h, 'Snout', 'Polymer', 0.36, 0.34, 0.3, 0, -0.26, -0.86);
    B(h, 'SnoutValve', 'Steel', 0.22, 0.14, 0.06, 0, -0.3, -1.03);
    for (let i = 0; i < 3; i++) B(h, 'SnoutSlat' + i, 'SteelDark', 0.16, 0.025, 0.03, 0, -0.26 - i * 0.04, -1.07);
    for (const s of [-1, 1]) {
      C(h, N(s) + 'FilterRim', 'Rubber', 0.17, 0.07, s * 0.33, -0.3, -0.86, PI2, s * 0.55, 0);
      C(h, N(s) + 'Filter', 'Steel', 0.15, 0.24, s * 0.4, -0.31, -0.96, PI2, s * 0.55, 0);
      C(h, N(s) + 'FilterFace', 'SteelDark', 0.1, 0.03, s * 0.47, -0.32, -1.06, PI2, s * 0.55, 0);
    }
   } else {
    // Containment: the hood torn off and hanging down the back; a bare rotted head, the half-mask dangling at the throat
    B(h, 'Skull', 'Skin', 1.05, 1.08, 1.05, 0, -0.02, 0.02);
    B(h, 'ScalpRot', 'SkinDark', 0.6, 0.06, 0.55, 0.15, 0.53, 0.05);
    B(h, 'ScalpPatch', 'SkinDark', 0.05, 0.4, 0.4, 0.53, 0.1, 0.15);
    for (const [x, z, r] of [[-0.3, 0.1, 0.2], [-0.1, 0.32, -0.3], [-0.38, 0.38, 0.5]]) B(h, 'HairTuft', 'Hair', 0.1, 0.08, 0.24, x, 0.54, z, 0, r, 0);
    B(h, 'Brow', 'SkinDark', 0.94, 0.13, 0.08, 0, 0.18, -0.52);
    for (const s of [-1, 1]) {
      B(h, N(s) + 'EyeSocket', 'Stitch', 0.24, 0.18, 0.04, s * 0.22, 0.05, -0.52);
      S(h, N(s) + 'Eye', 'Toxin', 0.062, s * 0.22, 0.05, -0.535);
      B(h, N(s) + 'Cheekbone', 'Bone', 0.18, 0.06, 0.05, s * 0.3, -0.1, -0.53, 0, 0, s * 0.2);
      B(h, N(s) + 'Ear', 'SkinDark', 0.07, 0.24, 0.16, s * 0.55, 0.0, 0.08);
    }
    B(h, 'NoseHole', 'Stitch', 0.1, 0.1, 0.04, 0, -0.1, -0.53);
    B(h, 'Mouth', 'Stitch', 0.5, 0.16, 0.04, 0, -0.3, -0.525);
    for (let i = 0; i < 6; i++) B(h, 'UpperTooth' + i, 'Teeth', 0.06, 0.08 - (i % 2) * 0.02, 0.04, -0.2 + i * 0.08, -0.25, -0.54);
    B(h, 'Jaw', 'Skin', 0.82, 0.2, 0.86, 0.02, -0.58, -0.04, 0.12, 0, -0.05);
    for (let i = 0; i < 4; i++) B(h, 'LowerTooth' + i, 'Teeth', 0.06, 0.07, 0.04, -0.12 + i * 0.08, -0.45, -0.5);
    B(h, 'NeckRot', 'SkinDark', 0.7, 0.3, 0.7, 0, -0.62, 0.1);
    B(h, 'HoodDown', 'Canvas', 1.36, 0.62, 0.6, 0, -0.32, 0.78);
    B(h, 'HoodDownLip', 'Coat', 1.38, 0.1, 0.62, 0, -0.02, 0.78);
    B(h, 'HoodDownSide', 'Canvas', 0.14, 0.5, 0.5, -0.62, -0.38, 0.55, 0, 0, 0.1);
    B(h, 'HoodDownGrime', 'CanvasDirty', 1.0, 0.3, 0.05, 0, -0.4, 1.085);
    B(h, 'HoodDownFlap', 'Canvas', 0.5, 0.4, 0.05, 0.38, -0.62, 1.09, -0.15, 0, 0.18);
    B(h, 'HoodDownVisorFrame', 'Rubber', 0.9, 0.08, 0.1, 0, -0.08, 1.06, -0.5, 0, 0);
    B(h, 'DanglingMask', 'Polymer', 0.42, 0.3, 0.2, 0.18, -0.86, -0.46, 0.7, 0, 0.3);
    C(h, 'DanglingFilter', 'Steel', 0.12, 0.16, 0.34, -0.96, -0.56, 0.7 + PI2, 0, 0.3);
    B(h, 'MaskStrap', 'Rubber', 0.06, 0.06, 0.6, -0.3, -0.72, -0.2, 0.3, 0.3, 0);
   }
  });
  // front run of the hose (outside the tilt, so it meets the torso run)
  if (V.head === 'visor' && V.back === 'tank') hose(P.Head, 'HoseFront', [0.4, -0.62, -0.92], [0.62, -0.72, -0.85], [0.55, -0.85, -0.5], 3);

  // ---- UpperTorso: baggy suit, a rip across the ribs, a snapped strap, hanging badge, the tank + the breathing hose
  {
    const u = P.UpperTorso;
    B(u, 'OverallTop', 'Canvas', 2.1, 1.75, 1.25, 0, 0, 0);
    B(u, 'YokePatch', 'Coat', 1.9, 0.46, 0.05, 0, 0.52, -0.63);
    B(u, 'BellyGrime', 'CanvasDirty', 0.7, 0.4, 0.05, 0.55, -0.62, -0.635);
    B(u, 'BackGrime', 'CanvasDirty', 1.6, 0.5, 0.05, 0, -0.55, 0.635);
    B(u, 'Zip', 'SteelDark', 0.08, 1.6, 0.05, 0.12, -0.05, -0.65);
    B(u, 'ZipPull', 'Steel', 0.1, 0.18, 0.05, 0.12, 0.45, -0.68);
    B(u, 'Collar', 'Coat', 1.4, 0.2, 1.1, 0, 0.88, 0);
    for (const s of [-1, 1]) {
      B(u, N(s) + 'ShoulderPad', 'Canvas', 0.55, 0.32, 1.28, s * 0.85, 0.74, 0);
      B(u, N(s) + 'ShoulderGrime', 'CanvasDirty', 0.5, 0.04, 1.0, s * 0.85, 0.915, 0);
      B(u, N(s) + 'SideSeam', 'Coat', 0.05, 1.6, 0.08, s * 1.05, -0.05, 0);
    }
    const harness = V.back !== 'none';
    if (harness) for (const s of [-1, 1]) {
      B(u, N(s) + 'Strap', 'SteelDark', 0.16, 0.07, 1.36, s * 0.62, 0.9, 0);
      B(u, N(s) + 'StrapBack', 'SteelDark', 0.16, 1.1, 0.05, s * 0.55, 0.35, 0.655);
      if (s === V.snapStrap) {
        // snapped above the buckle: the frayed end, the rest + its buckle hanging off it
        B(u, N(s) + 'StrapFront', 'SteelDark', 0.16, 0.5, 0.05, s * 0.62, 0.65, -0.655);
        B(u, N(s) + 'StrapFrayed', 'SteelDark', 0.12, 0.08, 0.05, s * 0.6, 0.38, -0.66, 0, 0, s * 0.3);
        B(u, N(s) + 'StrapDangle', 'SteelDark', 0.16, 0.7, 0.05, s * 0.78, -0.05, -0.66, 0, 0, -s * 0.35);
        B(u, N(s) + 'Buckle', 'Brass', 0.22, 0.14, 0.05, s * 0.9, -0.36, -0.68, 0, 0, -s * 0.35);
      } else {
        B(u, N(s) + 'StrapFront', 'SteelDark', 0.16, 1.0, 0.05, s * 0.62, 0.4, -0.655);
        B(u, N(s) + 'Buckle', 'Brass', 0.22, 0.14, 0.05, s * 0.62, 0.0, -0.68);
        B(u, N(s) + 'BuckleTongue', 'SteelDark', 0.14, 0.2, 0.04, s * 0.62, -0.16, -0.67);
      }
    }
    if (V.back !== 'none') {
      // hazard diamond + status lamp + the ID badge hanging by one corner
      const bx = V.back === 'tank' ? 0.4 : -0.42;
      B(u, 'Hazard', 'Coat', 0.36, 0.36, 0.04, -0.28, 0.3, -0.655, 0, 0, Math.PI / 4);
      B(u, 'HazardInner', 'Rubber', 0.18, 0.18, 0.04, -0.28, 0.3, -0.67, 0, 0, Math.PI / 4);
      B(u, 'LampHousing', 'Polymer', 0.22, 0.16, 0.08, 0.36, 0.3, -0.66);
      B(u, 'StatusLamp', 'Toxin', 0.13, 0.08, 0.05, 0.36, 0.3, -0.7);
      B(u, 'BadgeClip', 'SteelDark', 0.08, 0.1, 0.05, bx - 0.06, -0.12, -0.67);
      B(u, 'Badge', 'Bandage', 0.28, 0.38, 0.03, bx, -0.3, -0.665, 0, 0, Math.sign(bx) * 0.45);
      B(u, 'BadgePhoto', 'CoatWear', 0.12, 0.14, 0.02, bx - 0.01, -0.22, -0.68, 0, 0, Math.sign(bx) * 0.45);
    } else {
      // Containment: reflective band round the chest, a radio clipped on the left chest (its lamp = the one glow)
      B(u, 'ReflectBand', 'Bandage', 2.14, 0.14, 1.29, 0, 0.05, 0);
      B(u, 'Radio', 'Polymer', 0.26, 0.4, 0.14, -0.5, 0.36, -0.7);
      B(u, 'RadioGrill', 'SteelDark', 0.18, 0.16, 0.03, -0.5, 0.3, -0.78);
      B(u, 'RadioAntenna', 'Rubber', 0.045, 0.36, 0.045, -0.42, 0.72, -0.7);
      B(u, 'RadioLamp', 'Toxin', 0.06, 0.05, 0.04, -0.57, 0.5, -0.78);
      B(u, 'RadioClip', 'SteelDark', 0.1, 0.12, 0.04, -0.5, 0.6, -0.64);
      B(u, 'BackPanel', 'Coat', 1.2, 0.46, 0.03, 0, 0.45, 0.64);
      B(u, 'BackPanelGrime', 'CoatWear', 0.5, 0.2, 0.02, 0.25, 0.35, 0.655);
      B(u, 'BackTear', 'Skin', 0.7, 0.5, 0.04, 0.15, -0.38, 0.635, 0, 0, -0.15);
      B(u, 'BackTearDeep', 'SkinDark', 0.5, 0.34, 0.04, 0.15, -0.38, 0.645, 0, 0, -0.05);
      B(u, 'Spine', 'Bone', 0.09, 0.46, 0.05, 0.12, -0.38, 0.665);
      for (let i = 0; i < 2; i++) B(u, 'BackRib' + i, 'Bone', 0.44, 0.05, 0.05, 0.14, -0.3 - i * 0.14, 0.665, 0, 0, -0.1);
    }
    // the chest rip: skin, ribs through it, filth running down from it (place + slant per variant)
    const cx = { tank: -0.3, sprayer: 0.42, none: -0.15 }[V.back], cr = { tank: 0.18, sprayer: -0.22, none: 0.3 }[V.back];
    const big = V.back === 'none' ? 1.25 : 1;
    B(u, 'ChestTear', 'Skin', 0.72 * big, 0.44 * big, 0.04, cx, -0.45, -0.635, 0, 0, cr);
    B(u, 'ChestTearDeep', 'SkinDark', 0.5 * big, 0.3 * big, 0.04, cx + 0.04, -0.47, -0.645, 0, 0, cr + 0.15);
    for (let i = 0; i < 3; i++) B(u, 'Rib' + i, 'Bone', (0.46 - i * 0.07) * big, 0.06, 0.05, cx - 0.02 * i, -0.37 - i * 0.09 * big, -0.66, 0, 0, cr - 0.1 + i * 0.12);
    // jagged suit teeth round the rip (the game's torn-edge pass adds more)
    [[-0.3, 0.2, 0.5], [-0.05, 0.22, -0.3], [0.22, 0.19, 0.7], [-0.32, -0.21, -0.6], [0.05, -0.22, 0.4], [0.3, -0.18, -0.2]].forEach(([dx, dy, r], i) =>
      B(u, 'ChestTatter' + i, 'Canvas', 0.14, 0.09, 0.04, cx + dx * big, -0.45 + dy * big, -0.66, 0, 0, cr + r));
    B(u, 'GrimeStreak0', 'CoatWear', 0.07, 0.24, 0.03, cx - 0.2, -0.76, -0.64);
    B(u, 'GrimeStreak1', 'CoatWear', 0.05, 0.16, 0.03, cx + 0.1, -0.78, -0.64);
    // a side rip (skin through) with a flap lifting off it; one shoulder worn through
    const ss = V.back === 'sprayer' ? 1 : -1;
    B(u, N(ss) + 'SideTear', 'Skin', 0.04, 0.36, 0.34, ss * 1.07, -0.25, -0.1);
    B(u, N(ss) + 'SideRib', 'Bone', 0.04, 0.05, 0.28, ss * 1.09, -0.2, -0.1);
    B(u, 'OverallFlapSide', 'Canvas', 0.04, 0.28, 0.28, ss * 1.1, -0.02, -0.34, 0, -ss * 0.4, -ss * 0.3);
    B(u, N(-ss) + 'ShoulderBare', 'Skin', 0.3, 0.05, 0.3, -ss * 0.88, 0.93, -0.25);
    B(u, N(-ss) + 'ShoulderFlap', 'Canvas', 0.3, 0.05, 0.22, -ss * 0.9, 1.0, -0.5, -0.7, 0, 0);
    if (V.back === 'tank') {
      B(u, 'BackTear', 'SkinDark', 0.46, 0.4, 0.04, -0.68, -0.3, 0.635);
      for (let i = 0; i < 2; i++) B(u, 'BackRib' + i, 'Bone', 0.36, 0.05, 0.04, -0.68, -0.24 - i * 0.12, 0.655);
      // air tank on the back
      C(u, 'Tank', 'Steel', 0.32, 1.3, 0, 0.02, 0.96);
      C(u, 'TankBase', 'SteelDark', 0.34, 0.1, 0, -0.66, 0.96);
      C(u, 'TankCap', 'SteelDark', 0.22, 0.14, 0, 0.73, 0.96);
      C(u, 'Valve', 'Brass', 0.06, 0.24, 0, 0.9, 0.96);
      C(u, 'ValveWheel', 'Brass', 0.14, 0.04, 0, 1.0, 0.96);
      for (const y of [0.42, -0.36]) C(u, 'TankBand' + (y > 0 ? 'Top' : 'Low'), 'Rubber', 0.335, 0.08, 0, y, 0.96);
      C(u, 'Gauge', 'SteelDark', 0.12, 0.06, 0.24, 0.55, 1.2, PI2, 0, 0);
      C(u, 'GaugeFace', 'Bandage', 0.09, 0.02, 0.24, 0.55, 1.235, PI2, 0, 0);
      B(u, 'GaugeNeedle', 'Rubber', 0.02, 0.07, 0.01, 0.25, 0.57, 1.25, 0, 0, -0.6);
      B(u, 'TankLabel', 'Coat', 0.3, 0.2, 0.02, 0, 0.1, 1.285);
      B(u, 'TankGrime', 'CoatWear', 0.5, 0.3, 0.02, 0.05, -0.45, 1.27);
      C(u, 'TankOutlet', 'Steel', 0.08, 0.14, 0.3, 0.72, 0.96, 0, 0, PI2);
      C(u, 'TankOutletLow', 'Steel', 0.08, 0.14, -0.3, -0.5, 0.96, 0, 0, PI2);
      hose(u, 'Hose', [0.55, 0.45, -0.95], [1.0, 1.3, -0.1], [0.38, 0.72, 0.96], 11);
    } else if (V.back === 'sprayer') {
      // Decon: a squat decontamination drum with a pump handle; its hose runs down to the wand on the right hip
      C(u, 'Drum', 'Steel', 0.42, 0.95, 0, 0.0, 1.07);
      for (const y of [0.3, -0.3]) C(u, 'DrumBand' + (y > 0 ? 'Top' : 'Low'), 'Rubber', 0.425, 0.07, 0, y, 1.07);
      C(u, 'DrumCap', 'SteelDark', 0.16, 0.1, -0.12, 0.52, 1.07);
      C(u, 'PumpRod', 'Steel', 0.03, 0.5, 0.22, 0.7, 1.07);
      B(u, 'PumpHandle', 'SteelDark', 0.42, 0.06, 0.08, 0.22, 0.95, 1.07);
      B(u, 'DrumLabel', 'Coat', 0.4, 0.32, 0.02, 0, 0.02, 1.495);
      B(u, 'DrumHazard', 'Rubber', 0.16, 0.16, 0.02, 0, 0.02, 1.51, 0, 0, Math.PI / 4);
      B(u, 'DrumGrime', 'CoatWear', 0.55, 0.2, 0.02, 0.05, -0.36, 1.49);
      C(u, 'DrumOutlet', 'Steel', 0.07, 0.12, 0.3, -0.42, 1.2, 0, 0, PI2);
      B(u, 'ChestGrime', 'CanvasDirty', 0.6, 0.5, 0.05, -0.5, -0.1, -0.64);
      B(u, 'SpillGrime', 'CoatWear', 0.3, 0.7, 0.04, 0.75, -0.3, -0.645);
    }
  }

  // ---- LowerTorso: hips, belt, pouch, rags hanging off the suit; the torn hose (Subject) or the sprayer wand (Decon)
  {
    const l = P.LowerTorso;
    B(l, 'OverallHips', 'Canvas', 2.0, 0.62, 1.2, 0, -0.02, 0);
    B(l, 'Belt', 'Rubber', 2.04, 0.15, 1.24, 0, 0.12, 0);
    B(l, 'BeltBuckle', 'Brass', 0.24, 0.16, 0.05, 0, 0.12, -0.645);
    const px = V.back === 'sprayer' ? -0.68 : 0.68;
    B(l, 'Pouch', 'Polymer', 0.38, 0.32, 0.2, px, -0.05, -0.68);
    B(l, 'PouchFlap', 'Rubber', 0.4, 0.1, 0.22, px, 0.1, -0.69, 0.3, 0, 0);
    B(l, 'CrotchFold', 'Coat', 0.6, 0.07, 0.05, 0, -0.2, -0.605);
    B(l, 'HipGrime', 'CanvasDirty', 0.8, 0.3, 0.05, -px * 0.66, -0.12, -0.605);
    B(l, 'OverallRagFront', 'Canvas', 0.42, 0.55, 0.04, -px * 0.44, -0.5, -0.63, 0.12, 0, 0.06);
    if (V.back === 'tank') {
      B(l, 'OverallRagSide', 'Canvas', 0.04, 0.48, 0.36, -1.03, -0.45, -0.12, 0, 0, -0.08);
      const end = hose(l, 'TornHose', [-0.3, 0.48, 0.96], [-1.25, 0.35, 0.95], [-1.12, -0.75, 0.15], 7);
      C(l, 'TornCoupling', 'Steel', 0.13, 0.16, end[0], end[1] - 0.06, end[2]);
      B(l, 'TornCouplingLip', 'SteelDark', 0.2, 0.05, 0.12, end[0] + 0.03, end[1] - 0.16, end[2], 0, 0, 0.5);
    } else if (V.back === 'sprayer') {
      B(l, 'OverallRagBack', 'Canvas', 0.4, 0.5, 0.04, -0.45, -0.45, 0.63, -0.1, 0, -0.08);
      hose(l, 'SprayHose', [0.3, 0.58, 1.2], [1.25, 0.5, 0.9], [1.13, 0.06, -0.05], 8, 0.08, 0.065);
      B(l, 'WandClip', 'SteelDark', 0.1, 0.12, 0.24, 1.05, 0.1, -0.05);
      B(l, 'WandGrip', 'Rubber', 0.13, 0.26, 0.13, 1.13, -0.08, -0.05);
      C(l, 'Wand', 'Steel', 0.045, 0.95, 1.13, -0.68, -0.05);
      C(l, 'WandNozzle', 'SteelDark', 0.07, 0.12, 1.13, -1.18, -0.05);
    } else {
      B(l, 'OverallRagSide', 'Canvas', 0.04, 0.5, 0.36, 1.03, -0.45, 0.1, 0, 0, 0.08);
      B(l, 'ReflectBandHips', 'Bandage', 2.03, 0.1, 1.23, 0, -0.2, 0);
    }
  }

  // ---- Arms: one glove gone on Subject (right) + Containment (left): torn sleeve, rotted forearm, bare hand (no claws)
  for (const s of [-1, 1]) {
    const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
    B(ua, 'Sleeve', 'Canvas', 0.96, 1.25, 0.96, 0, 0, 0);
    B(ua, 'SleeveSeam', 'Coat', 0.06, 1.2, 0.98, s * 0.47, 0, 0);
    B(ua, 'ElbowFold', 'Coat', 0.99, 0.09, 0.99, 0, -0.5, 0);
    if (V.back === 'none') B(ua, 'ReflectBand', 'Bandage', 1.0, 0.12, 1.0, 0, 0.15, 0);
    if (s === V.bare) {
      B(la, 'Sleeve', 'Canvas', 0.9, 0.58, 0.9, 0, 0.35, 0);
      B(la, 'ElbowFold', 'Coat', 0.93, 0.08, 0.93, 0, 0.42, 0);
      B(la, 'Forearm', 'Skin', 0.6, 0.78, 0.6, 0, -0.24, 0);
      B(la, 'ForearmRot', 'SkinDark', 0.04, 0.34, 0.3, s * 0.31, -0.28, -0.04);
      B(la, 'ForearmVein', 'SkinDark', 0.05, 0.4, 0.04, -s * 0.08, -0.2, -0.31);
      B(la, 'WristBone', 'Bone', 0.2, 0.06, 0.04, s * 0.12, -0.5, -0.31);
      B(hd, 'Palm', 'Skin', 0.6, 0.42, 0.58, 0, 0.06, 0);
      B(hd, 'Knuckles', 'SkinDark', 0.62, 0.1, 0.6, 0, -0.12, 0);
      [-0.21, -0.07, 0.07, 0.21].forEach((z, i) => {
        B(hd, 'Finger' + i, 'Skin', 0.15, 0.44 - Math.abs(z) * 0.3, 0.13, 0, -0.36 + Math.abs(z) * 0.15, z);
        B(hd, 'FingerTip' + i, 'SkinDark', 0.16, 0.08, 0.14, 0, -0.58 + Math.abs(z) * 0.3, z);
      });
      B(hd, 'Thumb', 'Skin', 0.15, 0.3, 0.15, -s * 0.28, -0.08, -0.28, 0, 0, -s * 0.4);
      B(hd, 'GloveScrap', 'Rubber', 0.7, 0.12, 0.66, 0, 0.22, 0);
      B(hd, 'GloveScrapFlap', 'Rubber', 0.05, 0.34, 0.3, s * 0.34, -0.02, 0.06, 0, 0, s * 0.12);
    } else {
      B(la, 'Sleeve', 'Canvas', 0.9, 1.25, 0.9, 0, 0.02, 0);
      B(la, 'ElbowFold', 'Coat', 0.93, 0.08, 0.93, 0, 0.42, 0);
      B(la, 'CuffTape', 'Rubber', 0.97, 0.22, 0.97, 0, -0.5, 0);
      B(la, 'CuffTapeWrap', 'Rubber', 0.95, 0.07, 0.95, 0, -0.3, 0, 0, 0, s * 0.1);
      B(la, 'CuffGrime', 'CanvasDirty', 0.92, 0.12, 0.92, 0, -0.2, 0);
      if (V.bare !== 0) {
        // the gloved arm of a one-glove zombie: an elbow rip with a bone spur through it
        B(la, 'ForearmTear', 'SkinDark', 0.36, 0.42, 0.04, 0, 0.12, -0.465);
        B(la, 'BoneSpur', 'Bone', 0.08, 0.3, 0.08, 0.02, 0.2, -0.5, -0.7, 0, 0.1);
        B(la, 'OverallFlapArm', 'Canvas', 0.32, 0.24, 0.04, 0.05, 0.4, -0.5, -0.5, 0, 0);
      } else if (s < 0) {
        // Decon: the left sleeve split down the forearm
        B(la, 'ForearmTear', 'SkinDark', 0.04, 0.6, 0.3, -0.455, -0.05, 0.0);
        B(la, 'OverallFlapArm', 'Canvas', 0.04, 0.34, 0.26, -0.5, -0.2, -0.22, 0, 0.5, 0.2);
      }
      B(hd, 'Glove', 'Rubber', 0.82, 0.5, 0.72, 0, 0.04, 0);
      B(hd, 'GloveCuff', 'Rubber', 0.92, 0.2, 0.82, 0, 0.28, 0);
      B(hd, 'GloveWear', 'CoatWear', 0.84, 0.08, 0.74, 0, 0.12, 0);
      [-0.22, 0, 0.22].forEach((z, i) => B(hd, 'Finger' + i, 'Rubber', 0.28, 0.42, 0.2, 0, -0.38 - Math.abs(z) * 0.2, z - 0.02));
      B(hd, 'GloveSplit', 'SkinDark', 0.12, 0.1, 0.16, 0, -0.6, -0.24);
      B(hd, 'Thumb', 'Rubber', 0.2, 0.3, 0.2, -s * 0.3, -0.12, -0.3, 0, 0, -s * 0.4);
    }
  }

  // ---- Legs: baggy trousers; one leg ripped ragged over the boot with the shin through it, the other taped at the ankle
  for (const s of [-1, 1]) {
    const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], ft = P[n + 'Foot'], rag = s === V.ragLeg;
    B(ul, 'OverallLeg', 'Canvas', 1.0, 1.22, 1.0, 0, 0, 0);
    B(ul, 'OuterSeam', 'Coat', 0.05, 1.2, 0.08, s * 0.5, 0, 0);
    B(ul, 'KneeFold', 'Coat', 1.02, 0.09, 1.02, 0, -0.5, 0);
    B(ll, 'OverallLeg', 'Canvas', 0.95, rag ? 1.1 : 1.3, 0.95, 0, rag ? 0.1 : 0, 0);
    B(ll, 'KneeFold', 'Coat', 0.97, 0.08, 0.97, 0, 0.48, 0);
    B(ll, 'KneeGrime', 'CanvasDirty', 0.8, 0.4, 0.05, 0, 0.3, -0.48);
    if (V.back === 'none') B(ll, 'ReflectBand', 'Bandage', 0.99, 0.12, 0.99, 0, -0.05, 0);
    if (rag) {
      B(ll, 'Shin', 'SkinDark', 0.62, 0.3, 0.62, 0, -0.5, 0);
      B(ll, 'ShinTear', 'SkinDark', 0.32, 0.4, 0.04, 0.02, 0.2, -0.48);
      B(ll, 'ShinBone', 'Bone', 0.1, 0.34, 0.05, 0.04, 0.2, -0.505);
      B(ul, 'ThighGrime', 'CanvasDirty', 0.6, 0.3, 0.05, -0.1, 0.25, -0.51);
    } else {
      B(ll, 'AnkleTape', 'Rubber', 1.0, 0.22, 1.0, 0, -0.42, 0);
      B(ll, 'AnkleTapeWrap', 'Rubber', 0.98, 0.07, 0.98, 0, -0.24, 0, s * 0.08, 0, 0);
      B(ll, 'OverallRagCalf', 'Canvas', 0.26, 0.72, 0.04, s * 0.28, -0.18, 0.52, 0.15, 0, s * 0.05);
      B(ul, 'ThighTear', 'SkinDark', 0.36, 0.32, 0.04, s * 0.05, 0.12, -0.515);
      B(ul, 'ThighFlesh', 'Skin', 0.2, 0.16, 0.03, s * 0.08, 0.14, -0.535);
      B(ul, 'OverallFlapThigh', 'Canvas', 0.36, 0.3, 0.04, s * 0.05, -0.16, -0.56, 0.3, 0, 0);
    }
    B(ft, 'BootShaft', 'Rubber', 0.98, 0.34, 0.98, 0, 0.3, 0.2);
    B(ft, 'Boot', 'Rubber', 0.92, 0.36, 1.3, 0, 0.0, 0);
    B(ft, 'BootToe', 'Polymer', 0.88, 0.16, 0.28, 0, -0.02, -0.56);
    B(ft, 'Sole', 'Polymer', 0.96, 0.12, 1.36, 0, -0.17, 0);
    B(ft, 'SoleGrime', 'CoatWear', 0.98, 0.04, 1.38, 0, -0.1, 0);
  }
  return root;
}

const SubjectZombie = (THREE) => hazmat(THREE, 'SubjectZombie');
const DeconZombie = (THREE) => hazmat(THREE, 'DeconZombie');
const ContainmentZombie = (THREE) => hazmat(THREE, 'ContainmentZombie');
export const KIT = { SubjectZombie, DeconZombie, ContainmentZombie };
