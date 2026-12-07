// Outbreak Models — Vault Cell dressing ANATOMY. Pure data, no imports.
// Describes each GUN (not any element): the spots an element dressing grows from, in that gun's kit space
// (1 unit = 1 stud, Y up, barrel -Z, origin = Grip marker). Every element style file (ice, fire, electric,
// metal) builds its dressing from these spots.
//
// frames   name -> { p:[x,y,z], r:[rx,ry,rz], parent? }  sub-spaces (grip rake, mag, mag segments...).
//          'mag' is the magazine's own space; frames with parent:'mag' ride the magazine.
// Every spot: { id, tier (1|2|3 = tier it starts at), frame? (default gun space), mag? (true = on the magazine,
//          lives in MagT<n>, frame defaults to 'mag') }
// muzzle   { c (ring centre on the bore axis), r (clear inner radius: outside barrel/crown), bore (bore radius) }
// edges    { a (start, muzzle/thick end), b (end), out (outward normal, 0 along the edge), side, segs (natural sections) }
// faces    free flat face next to an edge: { n (face normal), p (point on the edge line), along (edge axis),
//          span (width along the edge), reach (signed room into the face, along the other in-plane axis) }
// corners  { p, out } small exposed corners/ridges
// undersides { p (hang point on an underside), size 'S'|'M' (room to hang: S ~0.035, M ~0.05) }
// buildups { p (corner/edge point), out (outward signs; 0 = runs along that axis), size 'M'|'L', len (run length when
//          an axis is 0), room (free flat surface per axis around it, inward) }
// clusters { p, dir (outward), size 'S'|'M'|'L' }
// magBase  { frame, p (bottom centre), w, d }
// keepouts { id, frame?, box:[[min],[max]] } | { id, cyl:{ c:[x,y], r, z:[z0,z1] } }  nothing may enter these
// markers  name -> { tier, p, frame? } | { tier, at: clusterId } (snap to that cluster's tip)

const RAKE = -0.26;

export const ANATOMY = {
  /* ---------------- PISTOL ----------------
     slide x±0.05 y0.085..0.185 z-0.43..0.10 · bore y0.12 · frame x±0.046 y0.035..0.085 z-0.40..0.04
     grip + mag raked RAKE about X, mag seam at grip y-0.14 */
  Pistol: {
    length: [-0.445, 0.10],
    frames: {
      grip: { r: [RAKE, 0, 0] },
      mag: { r: [RAKE, 0, 0] },
      beavertail: { p: [0, 0.085, 0.07], r: [0.15, 0, 0] },
    },
    muzzle: { tier: 1, c: [0, 0.12, -0.437], r: 0.029, bore: 0.022 },
    edges: [
      { id: 'SlideTopL_Front', tier: 1, a: [-0.053, 0.185, -0.432], b: [-0.053, 0.185, -0.37], out: [-1, 1, 0], side: 'L', segs: 1 },
      { id: 'SlideTopR_Front', tier: 1, a: [0.053, 0.185, -0.432], b: [0.053, 0.185, -0.37], out: [1, 1, 0], side: 'R', segs: 1 },
      { id: 'SlideTopL_Mid', tier: 2, a: [-0.053, 0.185, -0.35], b: [-0.053, 0.185, -0.12], out: [-1, 1, 0], side: 'L', segs: 3 },
      { id: 'SlideTopR_Mid', tier: 2, a: [0.053, 0.185, -0.37], b: [0.053, 0.185, -0.26], out: [1, 1, 0], side: 'R', segs: 2 },
      { id: 'SlideTopL_Rear', tier: 3, a: [-0.053, 0.185, -0.12], b: [-0.053, 0.185, 0.05], out: [-1, 1, 0], side: 'L', segs: 3 },
      { id: 'SlideTopR_Rear', tier: 3, a: [0.053, 0.185, -0.115], b: [0.053, 0.185, 0.05], out: [1, 1, 0], side: 'R', segs: 2 },
      { id: 'SlideRearR', tier: 3, a: [0.053, 0.172, 0.10], b: [0.053, 0.115, 0.10], out: [1, 0, 1], side: 'R', segs: 2 },
      { id: 'SlideBottomL', tier: 3, a: [-0.053, 0.085, -0.40], b: [-0.053, 0.085, -0.24], out: [-1, -1, 0], side: 'L', segs: 3 },
      { id: 'FrameBottomL', tier: 3, a: [-0.049, 0.035, -0.37], b: [-0.049, 0.035, -0.22], out: [-1, -1, 0], side: 'L', segs: 2 },
      { id: 'BeaverTail', tier: 3, frame: 'beavertail', a: [-0.046, 0.0125, 0.036], b: [0, 0.0125, 0.036], out: [0, 1, 1], side: 'T', segs: 2 },
      { id: 'BackStrapL', tier: 3, frame: 'grip', a: [-0.049, -0.11, 0.06], b: [-0.049, 0.03, 0.06], out: [-1, 0, 1], side: 'L', segs: 2 },
      { id: 'MagBaseL', tier: 2, mag: true, a: [-0.054, -0.182, -0.077], b: [-0.054, -0.182, 0.06], out: [-1, -1, 0], side: 'L', segs: 2 },
      { id: 'MagBaseR', tier: 2, mag: true, a: [0.054, -0.182, -0.077], b: [0.054, -0.182, 0.02], out: [1, -1, 0], side: 'R', segs: 1 },
    ],
    faces: [
      { id: 'SlideSideL_Front', tier: 1, n: [-1, 0, 0], p: [-0.05, 0.185, -0.39], along: 'z', span: 0.05, reach: -0.035 },
      { id: 'SlideSideL_A', tier: 2, n: [-1, 0, 0], p: [-0.05, 0.185, -0.30], along: 'z', span: 0.06, reach: -0.048 },
      { id: 'SlideSideL_B', tier: 2, n: [-1, 0, 0], p: [-0.05, 0.185, -0.19], along: 'z', span: 0.045, reach: -0.036 },
      { id: 'SlideSideR_Low', tier: 2, n: [1, 0, 0], p: [0.05, 0.085, -0.37], along: 'z', span: 0.055, reach: 0.04 },
      { id: 'SlideSideL_C', tier: 3, n: [-1, 0, 0], p: [-0.05, 0.185, -0.075], along: 'z', span: 0.06, reach: -0.05 },
      { id: 'SlideSideL_D', tier: 3, n: [-1, 0, 0], p: [-0.05, 0.185, 0.02], along: 'z', span: 0.045, reach: -0.04 },
      { id: 'SlideSideR_C', tier: 3, n: [1, 0, 0], p: [0.05, 0.185, -0.06], along: 'z', span: 0.05, reach: -0.04 },
      { id: 'GuardFront', tier: 3, n: [0, 0, -1], p: [0, 0.035, -0.209], along: 'x', span: 0.03, reach: -0.03 },
      { id: 'GripSideL_Low', tier: 3, frame: 'grip', n: [-1, 0, 0], p: [-0.05, -0.07, -0.06], along: 'y', span: 0.05, reach: 0.045 },
      { id: 'GripSideL_High', tier: 3, frame: 'grip', n: [-1, 0, 0], p: [-0.05, 0.0, -0.06], along: 'y', span: 0.04, reach: 0.035 },
      { id: 'MagBaseFront', tier: 2, mag: true, n: [0, 0, -1], p: [0, -0.182, -0.077], along: 'x', span: 0.08, reach: 0.012 },
      { id: 'MagSideL', tier: 3, mag: true, n: [-1, 0, 0], p: [-0.049, -0.172, 0], along: 'z', span: 0.09, reach: 0.017 },
    ],
    corners: [
      { id: 'RearSerrationsL', tier: 3, p: [-0.048, 0.16, 0.072], out: [-1, 0, 0] },
    ],
    undersides: [
      { id: 'SlideNose', tier: 1, p: [0.012, 0.085, -0.418], size: 'S' },
      { id: 'DustCoverFront', tier: 2, p: [-0.015, 0.035, -0.36], size: 'M' },
      { id: 'GuardFrontLow', tier: 2, p: [0.007, -0.028, -0.203], size: 'S' },
      { id: 'DustCoverR', tier: 3, p: [0.016, 0.035, -0.31], size: 'M' },
      { id: 'DustCoverL', tier: 3, p: [-0.02, 0.035, -0.27], size: 'S' },
      { id: 'FrameL', tier: 3, p: [-0.03, 0.035, -0.228], size: 'S' },
      { id: 'GuardFrontLow2', tier: 3, p: [-0.008, -0.029, -0.2], size: 'M' },
      { id: 'MagBase1', tier: 3, mag: true, p: [0.022, -0.182, -0.02], size: 'S' },
      { id: 'MagBase2', tier: 3, mag: true, p: [-0.02, -0.182, 0.035], size: 'S' },
    ],
    buildups: [
      { id: 'SlideFrontTopL', tier: 2, p: [-0.05, 0.185, -0.43], out: [-1, 1, -1], size: 'M', room: [0.018, 0.045, 0.06] },
      { id: 'FrameFrontBottomL', tier: 2, p: [-0.046, 0.035, -0.40], out: [-1, -1, -1], size: 'M', room: [0.03, 0.03, 0.05] },
      { id: 'SlideRearL', tier: 3, p: [-0.05, 0.13, 0.10], out: [-1, 0, 1], size: 'M', len: 0.068, room: [0.03, 0, 0.035] },
      { id: 'SlideFrontBottomL', tier: 3, p: [-0.05, 0.085, -0.43], out: [-1, -1, -1], size: 'M', room: [0.02, 0.03, 0.04] },
      { id: 'DustCoverFront', tier: 3, p: [0, 0.035, -0.40], out: [0, -1, -1], size: 'M', len: 0.06, room: [0, 0.03, 0.045] },
    ],
    clusters: [
      { id: 'SlideFrontTopL', tier: 1, p: [-0.05, 0.185, -0.428], dir: [-0.7, 0.45, -0.55], size: 'S' },
      { id: 'SlideFrontBottomR', tier: 1, p: [0.05, 0.085, -0.426], dir: [0.6, -0.4, -0.5], size: 'S' },
      { id: 'SlideTopR', tier: 2, p: [0.05, 0.185, -0.395], dir: [0.75, 0.55, -0.2], size: 'M' },
      { id: 'FrameFrontR', tier: 2, p: [0.046, 0.035, -0.40], dir: [0.6, -0.6, -0.5], size: 'M' },
      { id: 'SlideRearL', tier: 3, p: [-0.05, 0.14, 0.10], dir: [-0.7, 0.15, 0.7], size: 'L' },
      { id: 'FrameFrontL', tier: 3, p: [-0.046, 0.035, -0.40], dir: [-0.6, -0.5, -0.6], size: 'L' },
      { id: 'MagBaseFront', tier: 3, mag: true, p: [-0.03, -0.182, -0.077], dir: [-0.3, -0.55, -0.75], size: 'L' },
    ],
    magBase: { frame: 'mag', p: [0, -0.182, 0], w: 0.104, d: 0.15 },
    keepouts: [
      { id: 'sight band', box: [[-0.03, 0.186, -0.44], [0.03, 0.3, 0.11]] },
      { id: 'bore', cyl: { c: [0, 0.12], r: 0.022, z: [-0.6, -0.42] } },
      { id: 'ejection port', box: [[-0.022, 0.186, -0.25], [0.046, 0.3, -0.12]] },
      { id: 'trigger / guard inside', box: [[-0.03, -0.011, -0.191], [0.03, 0.035, -0.063]] },
      { id: 'grip palm side', frame: 'grip', box: [[0.035, -0.14, -0.075], [0.07, 0.12, 0.075]] },
      { id: 'back strap', frame: 'grip', box: [[-0.03, -0.14, 0.055], [0.07, 0.12, 0.075]] },
      { id: 'mag seam', frame: 'grip', box: [[-0.06, -0.145, -0.08], [0.06, -0.135, 0.08]] },
    ],
    markers: {
      Vapour1: { tier: 1, p: [0, 0.07, -0.415] },
      Vapour2: { tier: 1, p: [0, 0.12, -0.455] },
      Vapour3: { tier: 2, frame: 'mag', p: [0, -0.2, 0] },
      Vapour4: { tier: 2, p: [-0.015, -0.02, -0.36] },
      Vapour5: { tier: 3, p: [0, 0.12, 0.115] },
      Glint1: { tier: 1, at: 'SlideFrontTopL' },
      Glint2: { tier: 2, at: 'SlideTopR' },
      Glint3: { tier: 3, at: 'FrameFrontL' },
      Glint4: { tier: 3, at: 'SlideRearL' },
      Glint5: { tier: 3, frame: 'grip', p: [-0.065, -0.064, -0.05] },
      Glint6: { tier: 3, at: 'MagBaseFront' },
    },
  },

  /* ---------------- PATRIOT ----------------
     bore y0.17 · birdcage r0.03 z-1.55..-1.44 · front sight base x±0.03 y0.135..0.205 z-1.175..-1.115
     handguard r0.05 z-1.05..-0.57, ribs r0.052 at 30°+60°k · delta ring r0.062 z-0.545
     upper x±0.05 y0.125..0.215 z-0.52..-0.02 · carry handle / sight line y0.33 · lower x±0.045 y0.045..0.125
     magwell x±0.0425 y-0.03..0.07 z-0.41..-0.27 (seam y≈-0.03) · stock top x±0.0425 y0.125..0.205 z0.01..0.51
     butt y-0.02..0.18 z0.41..0.73, plate to 0.755 · grip raked · mag = 4 angled segments, base on seg 4 */
  Patriot: {
    length: [-1.552, 0.755],
    frames: {
      grip: { r: [RAKE, 0, 0] },
      mag: { p: [0, 0, -0.34] },
      magSeg3: { parent: 'mag', p: [0, -0.17413, -0.03598], r: [0.27, 0, 0] },
      magSeg4: { parent: 'mag', p: [0, -0.27348, -0.06945], r: [0.38, 0, 0] },
    },
    muzzle: { tier: 1, c: [0, 0.17, -1.545], r: 0.031, bore: 0.018 },
    edges: [
      { id: 'SightBaseBottomL', tier: 1, a: [-0.033, 0.135, -1.175], b: [-0.033, 0.135, -1.115], out: [-1, -1, 0], side: 'L', segs: 1 },
      { id: 'SightBaseBottomR', tier: 1, a: [0.033, 0.135, -1.175], b: [0.033, 0.135, -1.115], out: [1, -1, 0], side: 'R', segs: 1 },
      { id: 'SightBaseFrontL', tier: 1, a: [-0.033, 0.2, -1.178], b: [-0.033, 0.14, -1.178], out: [-1, 0, -1], side: 'L', segs: 1 },
      { id: 'SightBaseFrontR', tier: 1, a: [0.033, 0.2, -1.178], b: [0.033, 0.14, -1.178], out: [1, 0, -1], side: 'R', segs: 1 },
      { id: 'HandguardRibL', tier: 2, a: [-0.057, 0.17, -1.02], b: [-0.057, 0.17, -0.62], out: [-1, 0, 0], side: 'L', segs: 3 },
      { id: 'HandguardRibR', tier: 2, a: [0.057, 0.17, -1.02], b: [0.057, 0.17, -0.8], out: [1, 0, 0], side: 'R', segs: 2 },
      { id: 'HandguardRibLowL', tier: 2, a: [-0.0285, 0.1206, -1.0], b: [-0.0285, 0.1206, -0.7], out: [-0.5, -0.866, 0], side: 'L', segs: 2 },
      { id: 'UpperTopL_Front', tier: 2, a: [-0.052, 0.216, -0.52], b: [-0.052, 0.216, -0.2], out: [-1, 1, 0], side: 'L', segs: 3 },
      { id: 'UpperTopR_Front', tier: 2, a: [0.052, 0.216, -0.52], b: [0.052, 0.216, -0.34], out: [1, 1, 0], side: 'R', segs: 2 },
      { id: 'UpperFrontL', tier: 2, a: [-0.053, 0.212, -0.523], b: [-0.053, 0.13, -0.523], out: [-1, 0, -1], side: 'L', segs: 2 },
      { id: 'LowerFrontL', tier: 2, a: [-0.048, 0.125, -0.433], b: [-0.048, 0.075, -0.433], out: [-1, 0, -1], side: 'L', segs: 1 },
      { id: 'UpperTopL_Rear', tier: 3, a: [-0.052, 0.216, -0.2], b: [-0.052, 0.216, -0.05], out: [-1, 1, 0], side: 'L', segs: 2 },
      { id: 'UpperTopR_Rear', tier: 3, a: [0.052, 0.216, -0.13], b: [0.052, 0.216, -0.05], out: [1, 1, 0], side: 'R', segs: 1 },
      { id: 'HandguardRibR_Rear', tier: 3, a: [0.057, 0.17, -0.8], b: [0.057, 0.17, -0.62], out: [1, 0, 0], side: 'R', segs: 2 },
      { id: 'HandguardRibLowR', tier: 3, a: [0.0285, 0.1206, -1.0], b: [0.0285, 0.1206, -0.7], out: [0.5, -0.866, 0], side: 'R', segs: 2 },
      { id: 'StockTopL', tier: 3, a: [-0.0455, 0.205, 0.02], b: [-0.0455, 0.205, 0.5], out: [-1, 1, 0], side: 'L', segs: 3 },
      { id: 'StockTopR', tier: 3, a: [0.0455, 0.205, 0.02], b: [0.0455, 0.205, 0.4], out: [1, 1, 0], side: 'R', segs: 2 },
      { id: 'ButtRearL', tier: 3, a: [-0.0455, 0.175, 0.73], b: [-0.0455, 0.0, 0.73], out: [-1, 0, 1], side: 'L', segs: 2 },
      { id: 'MagwellFrontL', tier: 3, a: [-0.0455, 0.065, -0.413], b: [-0.0455, -0.012, -0.413], out: [-1, 0, -1], side: 'L', segs: 2 },
      { id: 'BackStrapL', tier: 3, frame: 'grip', a: [-0.0455, -0.1, 0.055], b: [-0.0455, 0.08, 0.055], out: [-1, 0, 1], side: 'L', segs: 2 },
      { id: 'MagBaseL', tier: 2, mag: true, frame: 'magSeg4', a: [-0.042, -0.0705, -0.0675], b: [-0.042, -0.0705, 0.06], out: [-1, -1, 0], side: 'L', segs: 2 },
      { id: 'MagBaseR', tier: 2, mag: true, frame: 'magSeg4', a: [0.042, -0.0705, -0.0675], b: [0.042, -0.0705, 0.02], out: [1, -1, 0], side: 'R', segs: 1 },
    ],
    faces: [
      { id: 'SightBaseSideL', tier: 1, n: [-1, 0, 0], p: [-0.03, 0.205, -1.145], along: 'z', span: 0.055, reach: -0.045 },
      { id: 'SightBaseSideR', tier: 1, n: [1, 0, 0], p: [0.03, 0.205, -1.145], along: 'z', span: 0.05, reach: -0.045 },
      { id: 'UpperSideL_A', tier: 2, n: [-1, 0, 0], p: [-0.05, 0.212, -0.47], along: 'z', span: 0.06, reach: -0.05 },
      { id: 'UpperSideL_B', tier: 2, n: [-1, 0, 0], p: [-0.05, 0.212, -0.36], along: 'z', span: 0.045, reach: -0.04 },
      { id: 'UpperSideL_C', tier: 2, n: [-1, 0, 0], p: [-0.05, 0.212, -0.26], along: 'z', span: 0.05, reach: -0.045 },
      { id: 'UpperSideR_A', tier: 2, n: [1, 0, 0], p: [0.05, 0.212, -0.47], along: 'z', span: 0.05, reach: -0.045 },
      { id: 'UpperSideL_D', tier: 3, n: [-1, 0, 0], p: [-0.05, 0.212, -0.13], along: 'z', span: 0.05, reach: -0.045 },
      { id: 'LowerSideL', tier: 3, n: [-1, 0, 0], p: [-0.045, 0.125, -0.21], along: 'z', span: 0.04, reach: -0.035 },
      { id: 'StockSideL_A', tier: 3, n: [-1, 0, 0], p: [-0.0425, 0.205, 0.12], along: 'z', span: 0.06, reach: -0.05 },
      { id: 'StockSideL_B', tier: 3, n: [-1, 0, 0], p: [-0.0425, 0.205, 0.3], along: 'z', span: 0.05, reach: -0.045 },
      { id: 'ButtSideL', tier: 3, n: [-1, 0, 0], p: [-0.0425, 0.18, 0.6], along: 'z', span: 0.06, reach: -0.06 },
      { id: 'StockSideR', tier: 3, n: [1, 0, 0], p: [0.0425, 0.205, 0.25], along: 'z', span: 0.05, reach: -0.045 },
      { id: 'GripSideL', tier: 3, frame: 'grip', n: [-1, 0, 0], p: [-0.047, -0.03, -0.055], along: 'y', span: 0.05, reach: 0.04 },
      { id: 'GuardFront', tier: 3, n: [0, 0, -1], p: [0, 0.0425, -0.258], along: 'x', span: 0.022, reach: -0.03 },
      { id: 'MagSideL_Low', tier: 2, mag: true, frame: 'magSeg4', n: [-1, 0, 0], p: [-0.036, -0.0525, 0.005], along: 'z', span: 0.06, reach: 0.045 },
      { id: 'MagBaseFront', tier: 2, mag: true, frame: 'magSeg4', n: [0, 0, -1], p: [0, -0.0705, -0.0675], along: 'x', span: 0.06, reach: 0.014 },
      { id: 'MagSideL_Mid', tier: 3, mag: true, frame: 'magSeg3', n: [-1, 0, 0], p: [-0.036, -0.04, 0.005], along: 'z', span: 0.05, reach: 0.05 },
    ],
    corners: [
      { id: 'ButtPlateTopL', tier: 3, p: [-0.045, 0.185, 0.755], out: [-1, 1, 1] },
    ],
    undersides: [
      { id: 'BarrelFront', tier: 1, p: [0.004, 0.145, -1.36], size: 'S' },
      { id: 'BarrelMid', tier: 1, p: [-0.004, 0.145, -1.25], size: 'S' },
      { id: 'HandguardFront', tier: 2, p: [0.004, 0.12, -0.93], size: 'M' },
      { id: 'HandguardRear', tier: 2, p: [-0.006, 0.12, -0.72], size: 'S' },
      { id: 'DeltaRing', tier: 2, p: [0.008, 0.108, -0.545], size: 'S' },
      { id: 'GuardFrontLow', tier: 3, p: [0.006, -0.0325, -0.251], size: 'S' },
      { id: 'GuardBottom', tier: 3, p: [-0.005, -0.037, -0.17], size: 'M' },
      { id: 'HandguardMid', tier: 3, p: [-0.003, 0.12, -0.82], size: 'S' },
      { id: 'ButtA', tier: 3, p: [-0.01, -0.02, 0.56], size: 'S' },
      { id: 'ButtB', tier: 3, p: [0.012, -0.02, 0.62], size: 'S' },
      { id: 'MagBaseA', tier: 3, mag: true, frame: 'magSeg4', p: [0.015, -0.0705, 0.0], size: 'S' },
      { id: 'MagBaseB', tier: 3, mag: true, frame: 'magSeg4', p: [-0.018, -0.0705, 0.04], size: 'S' },
    ],
    buildups: [
      { id: 'SightBaseFrontBottomL', tier: 2, p: [-0.03, 0.135, -1.175], out: [-1, -1, -1], size: 'M', room: [0.02, 0.02, 0.03] },
      { id: 'UpperFrontTopL', tier: 2, p: [-0.05, 0.215, -0.52], out: [-1, 1, -1], size: 'M', room: [0.015, 0.04, 0.05] },
      { id: 'UpperBottomL', tier: 3, p: [-0.05, 0.125, -0.2], out: [-1, -1, 0], size: 'M', len: 0.08, room: [0.02, 0.025, 0] },
      { id: 'StockTopL', tier: 3, p: [-0.0425, 0.205, 0.2], out: [-1, 1, 0], size: 'M', len: 0.1, room: [0.02, 0.04, 0] },
      { id: 'ButtToeL', tier: 3, p: [-0.0425, -0.02, 0.73], out: [-1, -1, 1], size: 'M', room: [0.02, 0.04, 0.05] },
    ],
    clusters: [
      { id: 'BirdcageUnder', tier: 1, p: [0, 0.14, -1.49], dir: [0.25, -1, -0.35], size: 'S' },
      { id: 'SightBaseFrontBottomR', tier: 1, p: [0.03, 0.135, -1.175], dir: [0.6, -0.4, -0.6], size: 'S' },
      { id: 'DeltaRingBottomL', tier: 2, p: [-0.047, 0.123, -0.545], dir: [-0.6, -0.6, -0.25], size: 'M' },
      { id: 'UpperFrontTopR', tier: 2, p: [0.05, 0.215, -0.52], dir: [0.7, 0.5, -0.5], size: 'M' },
      { id: 'UpperRearL', tier: 3, p: [-0.05, 0.125, -0.03], dir: [-0.7, -0.2, 0.6], size: 'L' },
      { id: 'HandguardRibL', tier: 3, p: [-0.057, 0.17, -0.88], dir: [-1, 0.25, -0.3], size: 'M' },
      { id: 'LowerFrontL', tier: 3, p: [-0.045, 0.1, -0.43], dir: [-0.6, -0.2, -0.75], size: 'L' },
      { id: 'MagBaseFront', tier: 3, mag: true, frame: 'magSeg4', p: [0, -0.0705, -0.0675], dir: [-0.4, -0.6, -0.7], size: 'L' },
    ],
    magBase: { frame: 'magSeg4', p: [0, -0.0705, 0], w: 0.08, d: 0.135 },
    keepouts: [
      { id: 'sight band', box: [[-0.03, 0.212, -1.2], [0.03, 0.36, 0.0]] },
      { id: 'bore', cyl: { c: [0, 0.17], r: 0.018, z: [-1.7, -1.54] } },
      { id: 'ejection port', box: [[0.045, 0.1, -0.33], [0.09, 0.215, -0.14]] },
      { id: 'charging handle', box: [[-0.07, 0.205, -0.04], [0.055, 0.245, 0.012]] },
      { id: 'trigger / guard inside', box: [[-0.03, -0.023, -0.242], [0.03, 0.045, -0.07]] },
      { id: 'grip palm side', frame: 'grip', box: [[0.03, -0.13, -0.07], [0.07, 0.12, 0.07]] },
      { id: 'back strap', frame: 'grip', box: [[-0.025, -0.13, 0.045], [0.07, 0.12, 0.07]] },
      { id: 'mag seam', box: [[-0.06, -0.045, -0.42], [0.06, -0.015, -0.265]] },
    ],
    markers: {
      Vapour1: { tier: 1, p: [0, 0.14, -1.3] },
      Vapour2: { tier: 1, p: [0, 0.17, -1.57] },
      Vapour3: { tier: 2, frame: 'magSeg4', p: [0, -0.08, 0] },
      Vapour4: { tier: 2, p: [0, 0.11, -0.85] },
      Vapour5: { tier: 3, p: [0, -0.03, 0.6] },
      Glint1: { tier: 1, at: 'BirdcageUnder' },
      Glint2: { tier: 2, at: 'UpperFrontTopR' },
      Glint3: { tier: 3, at: 'LowerFrontL' },
      Glint4: { tier: 3, at: 'UpperRearL' },
      Glint5: { tier: 3, frame: 'grip', p: [-0.062, -0.03, -0.04] },
      Glint6: { tier: 3, at: 'MagBaseFront' },
    },
  },
};
