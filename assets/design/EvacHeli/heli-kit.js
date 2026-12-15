// Pulled from the Claude Design canvas (artifact 4e1916ee, project/heli-kit.js, version 1797298053-fc8e, 2026-12-15). Only change: the base import points at the repo copy.
// DAWN (Outbreak) — Map 1 "Last Stop": EVAC HELICOPTER (original military utility / medevac type; reads like a
// Black Hawk / Huey without copying either). Flies in when the car-park radio tower is repaired, hovers ~35 studs
// over the drive-in with its searchlight on, and drops a rope ladder from the winch above the right cabin door.
// 1 unit = 1 stud, Y up, NOSE TOWARD -Z (right side = +X). Origin = main rotor mast axis at the belly (y = 0).
// Box / Cylinder (equal radii) / Sphere only. Groups the game animates: Body (fixed), MainRotor (spin about Y),
// TailRotor (spin about X), Ladder (RopeL / RopeR full 30-stud sides + Rung1..Rung14 top-down; the game unrolls it rung by rung).
// Glow (lit): Lamp = searchlight, Toxin = right nav (green), KeyCore = left nav (amber), ECT = white tail strobe,
// Bile = dim cockpit instruments. No red anywhere, no text or insignia.
import { PAL, tools, lit } from '../Map2Bosses/asylum-base.js';

function Heli(THREE) {
  const T = lit(tools(THREE, {
    Cloth: 0x3e4532,      // olive drab body paint
    Sleeve: 0x4c5440,     // lighter panel tone / interior paint
    ClothDark: 0x272b1f,  // grime, soot, scuffs
    Hair: 0x0f100e,       // matte black anti-glare panel
    Ember: 0xe8b923,      // hazard yellow (blade tips, winch stripes) — not a glow slot
    Canvas: 0x8a8466,     // seat / litter fabric
    Bandage: 0xd8d5c6,    // pale markings: boom band, door chevrons
    Lamp: 0xfff2d8,       // searchlight lens
    Toxin: 0x8dffbe,      // right nav light (green-ish)
    KeyCore: 0xffc25a,    // left nav light (amber)
    ECT: 0xf4f8ff,        // tail strobe (white)
    Bile: 0x9fe8cf,       // instrument glow (dim)
  }), {
    Lamp: [0xfff0c8, 2.6], Toxin: [0x2dff8a, 2.2], KeyCore: [0xffa21f, 2.3], ECT: [0xffffff, 3.0], Bile: [0x3fae8a, 0.8],
  });
  const { B, C, S, G, X } = T;
  const PI = Math.PI, RX = PI / 2, RZ = PI / 2;           // RX: cylinder along Z; RZ: cylinder along X
  const SIDES = [[1, 'R'], [-1, 'L']];

  // cylinder between two points (rotation only, geometry untouched)
  const up = new THREE.Vector3(0, 1, 0), q = new THREE.Quaternion(), e = new THREE.Euler();
  const rod = (p, n, m, r, a, b) => {
    const d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]); const L = d.length();
    q.setFromUnitVectors(up, d.normalize()); e.setFromQuaternion(q, 'XYZ');
    return C(p, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, e.x, e.y, e.z);
  };
  // box whose TOP face lies on the line (ya,za)->(yb,zb) (a sloped skin panel), thickness t going inward/down
  const slope = (p, n, m, w, t, a, b, x = 0) => {
    const dy = b[0] - a[0], dz = b[1] - a[1], L = Math.hypot(dy, dz), rx = Math.atan2(-dy, dz);
    let ny = Math.cos(rx), nz = Math.sin(rx); if (ny < 0) { ny = -ny; nz = -nz; }
    return B(p, n, m, w, t, L, x, (a[0] + b[0]) / 2 - ny * t / 2, (a[1] + b[1]) / 2 - nz * t / 2, rx, 0, 0);
  };

  const root = G(null, 'Heli');
  const g = G(root, 'Body');

  // =====================================================================================  CABIN (z -5.9 .. 8)
  // outer 8.1 wide, inner 7.5 x 6.5 (floor top 0.6, ceiling 7.1). Both doors open: z -4.6 .. 1.4, y 0.6 .. 6.6
  B(g, 'CabinFloor', 'Cloth', 8.1, 0.6, 13.9, 0, 0.3, 1.05);
  B(g, 'CabinRoof', 'Cloth', 8.1, 0.4, 13.9, 0, 7.3, 1.05);
  B(g, 'FloorDeck', 'Polymer', 7.5, 0.03, 10.85, 0, 0.615, -0.2);
  for (const [s, n] of SIDES) {
    B(g, 'FrontPost' + n, 'Cloth', 0.3, 6.5, 1.3, s * 3.9, 3.85, -5.25);
    B(g, 'AftWall' + n, 'Cloth', 0.3, 6.5, 6.6, s * 3.9, 3.85, 4.7);
    B(g, 'DoorHeader' + n, 'Cloth', 0.3, 0.5, 6.0, s * 3.9, 6.85, -1.6);
    B(g, 'WallLiner' + n, 'Sleeve', 0.04, 5.9, 3.8, s * 3.73, 3.85, 3.3);          // inner face, visible through the door
    B(g, 'Sill' + n, 'SteelDark', 0.5, 0.04, 6.0, s * 3.85, 0.63, -1.6);           // kick plate on the floor edge
    B(g, 'SillScuff' + n, 'Steel', 0.3, 0.02, 1.0, s * 3.9, 0.655, -2.4);
    B(g, 'Step' + n, 'SteelDark', 0.6, 0.08, 2.4, s * 4.3, 0.42, -1.6);            // step plate under the sill
    B(g, 'StepScuff' + n, 'Steel', 0.35, 0.02, 1.1, s * 4.35, 0.47, -1.9);
    // exterior skin panels: front post, the strip of aft wall behind the parked door, roof edge
    B(g, 'PostPanel' + n, 'Sleeve', 0.04, 4.6, 0.8, s * 4.06, 3.4, -5.25);
    B(g, 'RoofEdge' + n, 'Sleeve', 0.06, 0.18, 13.9, s * 4.07, 7.35, 1.05);
    B(g, 'RoofRivets' + n, 'SteelDark', 0.03, 0.12, 13.0, s * 4.105, 7.35, 1.05);
    // door rails (top and bottom) running back past the parked door
    B(g, 'DoorRailTop' + n, 'SteelDark', 0.3, 0.25, 12.8, s * 4.18, 6.92, 1.6);
    B(g, 'DoorRailLow' + n, 'SteelDark', 0.3, 0.2, 12.8, s * 4.18, 0.75, 1.6);
  }
  // cabin bulkheads (interior paint): aft one behind the troop bench, forward one with a passage to the cockpit
  B(g, 'AftBulkhead', 'Sleeve', 7.52, 6.5, 0.3, 0, 3.85, 5.35);
  for (const [s, n] of SIDES) B(g, 'FwdBulkhead' + n, 'Sleeve', 2.96, 6.5, 0.4, s * 2.28, 3.85, -5.7);
  B(g, 'FwdBulkheadHeader', 'Sleeve', 1.62, 1.5, 0.4, 0, 6.35, -5.7);
  // floor tie-down rings

  // ---- troop bench across the aft bulkhead (faces forward)
  B(g, 'BenchSeat', 'Canvas', 6.4, 0.15, 1.2, 0, 2.1, 4.55);
  B(g, 'BenchBack', 'Canvas', 6.4, 2.2, 0.12, 0, 3.4, 5.13);
  rod(g, 'BenchTube', 'Steel', 0.08, [-3.3, 2.0, 3.95], [3.3, 2.0, 3.95]);
  [-3.0, -1.0, 1.0, 3.0].forEach((x, i) => {
    rod(g, 'BenchLeg' + i, 'Steel', 0.07, [x, 0.62, 4.5], [x, 2.0, 3.95]);
  });
  // ---- crew seats on the forward bulkhead (face aft)
  for (const [s, n] of SIDES) {
    B(g, 'CrewSeat' + n, 'Canvas', 1.4, 0.15, 1.2, s * 2.7, 2.2, -4.85);
    B(g, 'CrewBack' + n, 'Canvas', 1.4, 2.0, 0.12, s * 2.7, 3.45, -5.44);
    rod(g, 'CrewLegA' + n, 'Steel', 0.07, [s * 2.1, 0.62, -4.6], [s * 2.1, 2.15, -4.4]);
    rod(g, 'CrewLegB' + n, 'Steel', 0.07, [s * 3.3, 0.62, -4.6], [s * 3.3, 2.15, -4.4]);
  }
  // ---- rescue litter on stanchions, left side
  for (const z of [-4.75, 2.65]) {
    C(g, 'LitterPost' + (z < 0 ? 'F' : 'A'), 'Steel', 0.1, 6.5, -2.85, 3.85, z);
    B(g, 'LitterBracket' + (z < 0 ? 'F' : 'A'), 'SteelDark', 1.4, 0.2, 0.25, -2.85, 1.6, z);
  }
  for (const x of [-2.3, -3.4]) C(g, 'LitterPole' + (x > -3 ? 'In' : 'Out'), 'Steel', 0.08, 7.6, x, 1.62, -1.05, RX, 0, 0);
  B(g, 'LitterBed', 'Canvas', 1.06, 0.08, 6.4, -2.85, 1.6, -1.05);
  // ---- ceiling grab rails
  for (const x of [-1.4, 1.4]) {
    const n = x < 0 ? 'L' : 'R';
    C(g, 'GrabRail' + n, 'Steel', 0.08, 8.2, x, 6.6, -0.6, RX, 0, 0);
    [-3.4, 2.2].forEach((z, i) => B(g, 'GrabHanger' + n + i, 'SteelDark', 0.14, 0.5, 0.14, x, 6.85, z));
  }

  // ---- sliding doors, parked aft over the rear fuselage on their rails
  for (const [s, n] of SIDES) {
    const x = s * 4.27;
    B(g, 'SlideDoor' + n, 'Cloth', 0.22, 6.0, 6.2, x, 3.8, 4.4);
    B(g, 'DoorPanel' + n, 'Sleeve', 0.04, 2.2, 5.4, s * 4.39, 2.2, 4.4);
    B(g, 'DoorWinFrame' + n, 'Polymer', 0.04, 2.1, 2.7, s * 4.39, 4.9, 5.6);
    B(g, 'DoorWin' + n, 'Glass', 0.06, 1.8, 2.4, s * 4.4, 4.9, 5.6);
    B(g, 'DoorHandle' + n, 'Steel', 0.12, 0.6, 0.15, s * 4.44, 3.6, 1.6);
    // white chevron "<" on the lower panel, pointing forward
    B(g, 'ChevronUp' + n, 'Bandage', 0.03, 0.35, 2.0, s * 4.41, 2.59, 4.12, -0.4, 0, 0);
    B(g, 'ChevronDn' + n, 'Bandage', 0.03, 0.35, 2.0, s * 4.43, 1.81, 4.12, 0.4, 0, 0);
    B(g, 'DoorGrime' + n, 'ClothDark', 0.03, 1.0, 1.3, s * 4.42, 1.6, 6.4);
  }

  // =====================================================================================  COCKPIT (z -5.9 .. -12.8)
  B(g, 'CockpitLower', 'Cloth', 7.76, 3.4, 5.0, 0, 1.7, -8.4);
  C(g, 'Nose', 'Cloth', 1.9, 7.6, 0, 1.9, -10.9, 0, 0, RZ);
  B(g, 'CockpitRoof', 'Cloth', 7.8, 0.55, 2.8, 0, 7.425, -7.0);
  // windscreen plane: top (y 7.2, z -8.3) -> bottom (y 3.8, z -11.0); s along it, n outward
  const P0 = [7.2, -8.3], SD = [-0.7831, -0.6219], ND = [0.6219, -0.7831], WRX = Math.atan2(ND[1], ND[0]);
  const ws = (sv, nv) => [P0[0] + sv * SD[0] + nv * ND[0], P0[1] + sv * SD[1] + nv * ND[1]];
  const onWS = (p, n, m, w, h, d, x, sv, nv) => { const [y, z] = ws(sv, nv); return B(p, n, m, w, h, d, x, y, z, WRX, 0, 0); };
  for (const [s, n] of SIDES) onWS(g, 'Windscreen' + n, 'Glass', 3.62, 0.08, 4.3, s * 1.86, 2.17, -0.04);
  onWS(g, 'WsPostC', 'Polymer', 0.26, 0.16, 4.45, 0, 2.17, 0.02);
  for (const [s, n] of SIDES) onWS(g, 'WsPost' + n, 'Polymer', 0.36, 0.18, 4.45, s * 3.74, 2.17, 0.03);
  onWS(g, 'WsTop', 'Polymer', 7.6, 0.18, 0.3, 0, 0.12, 0.03);
  onWS(g, 'WsCoaming', 'Polymer', 7.6, 0.2, 0.35, 0, 4.2, 0.04);
  // cockpit side doors: a slab in the windscreen's slope, built round a window opening
  // slab s -0.6..4.34, n -3.0..0 ; window s 0.4..3.0, n -1.6..-0.3
  for (const [s, n] of SIDES) {
    const x = s * 3.8;
    onWS(g, 'CkDoorTop' + n, 'Cloth', 0.2, 0.3, 4.94, x, 1.87, -0.15);
    onWS(g, 'CkDoorLow' + n, 'Cloth', 0.2, 1.4, 4.94, x, 1.87, -2.3);
    onWS(g, 'CkDoorBack' + n, 'Cloth', 0.2, 1.3, 1.0, x, -0.1, -0.95);
    onWS(g, 'CkDoorFront' + n, 'Cloth', 0.2, 1.3, 1.34, x, 3.67, -0.95);
    onWS(g, 'CkWin' + n, 'Glass', 0.06, 1.3, 2.6, x, 1.7, -0.95);
    onWS(g, 'CkWinFrameT' + n, 'Polymer', 0.05, 0.16, 2.9, s * 3.915, 1.7, -0.27);
    onWS(g, 'CkWinFrameB' + n, 'Polymer', 0.05, 0.16, 2.9, s * 3.915, 1.7, -1.63);
    onWS(g, 'CkWinFrameF' + n, 'Polymer', 0.05, 1.6, 0.16, s * 3.915, 3.0, -0.95);
    onWS(g, 'CkWinFrameA' + n, 'Polymer', 0.05, 1.6, 0.16, s * 3.915, 0.4, -0.95);
    B(g, 'CockpitPost' + n, 'Cloth', 0.16, 4.4, 1.5, x, 5.2, -6.65);
    // lower cockpit skin panel + rivet line, step plate under the cockpit door
    B(g, 'CkPanel' + n, 'Sleeve', 0.04, 1.4, 2.4, s * 3.9, 1.0, -9.4);
    B(g, 'CkPanelRivets' + n, 'SteelDark', 0.03, 0.12, 2.2, s * 3.935, 1.6, -9.4);
    B(g, 'CkStep' + n, 'SteelDark', 0.5, 0.08, 1.0, s * 4.1, 0.35, -9.6);
  }
  // nose: matte anti-glare panel ahead of the windscreen, chin windows, pitot tubes
  const onNose = (n, m, w, t, chord, x, a, r) => B(g, n, m, w, t, chord, x, 1.9 + r * Math.cos(a), -10.9 - r * Math.sin(a), -a, 0, 0);
  [0.2, 0.55, 0.9].forEach((a, i) => onNose('AntiGlare' + i, 'Hair', 6.8, 0.06, 0.72, 0, a, 1.92));
  for (const [s, n] of SIDES) {
    onNose('ChinFrame' + n, 'Polymer', 2.6, 0.14, 1.05, s * 1.65, 2.15, 1.92);
    onNose('ChinWin' + n, 'Glass', 2.3, 0.06, 0.8, s * 1.65, 2.15, 1.98);
    C(g, 'Pitot' + n, 'Steel', 0.07, 1.2, s * 2.9, 2.2, -13.1, RX, 0, 0);
  }
  onNose('NoseCap', 'Sleeve', 3.0, 0.06, 0.9, 0, 1.45, 1.92);
  B(g, 'NoseSeam', 'SteelDark', 7.64, 0.12, 0.12, 0, 0.3, -10.9);
  // wire cutters (roof + chin)
  B(g, 'WireCutterTop', 'SteelDark', 0.18, 1.3, 0.3, 0, 8.25, -8.1, -0.35, 0, 0);
  B(g, 'WireCutterLow', 'SteelDark', 0.18, 1.1, 0.3, 0, -0.35, -11.6, 0.4, 0, 0);
  // interior: floor at y 3.4, pilot seats, panel with two dim instrument glows
  B(g, 'InstPanel', 'Polymer', 6.6, 0.9, 0.4, 0, 3.85, -10.25);
  B(g, 'GlareShield', 'Hair', 6.6, 0.12, 0.7, 0, 4.36, -10.1);
  for (const [s, n] of SIDES) B(g, 'Instrument' + n, 'Bile', 1.4, 0.5, 0.04, s * 1.6, 3.9, -10.02);
  B(g, 'Console', 'Polymer', 1.0, 0.8, 2.6, 0, 3.8, -8.9);
  for (const [s, n] of SIDES) {
    B(g, 'PilotSeat' + n, 'Polymer', 1.6, 0.3, 1.5, s * 1.7, 3.75, -7.6);
    B(g, 'PilotBack' + n, 'Polymer', 1.6, 2.2, 0.3, s * 1.7, 4.95, -6.75);
    B(g, 'PilotCushion' + n, 'Canvas', 1.4, 0.12, 1.3, s * 1.7, 3.96, -7.65);
    B(g, 'PilotBackPad' + n, 'Canvas', 1.4, 1.9, 0.12, s * 1.7, 5.0, -6.96);
  }

  // =====================================================================================  ROOF: ENGINES, MAST
  B(g, 'Hump', 'Cloth', 5.2, 1.4, 9.6, 0, 8.2, 1.0);
  slope(g, 'HumpNose', 'Cloth', 5.2, 1.0, [8.9, -3.8], [7.5, -5.6]);
  slope(g, 'AftDeck', 'Cloth', 2.6, 1.0, [8.9, 5.8], [5.8, 15.0]);                // fairing down onto the boom
  B(g, 'HumpGrille', 'Polymer', 2.4, 0.06, 2.0, 0, 8.92, 3.4);
  [2.9, 3.4, 3.9].forEach((z, i) => B(g, 'HumpGrilleBar' + i, 'SteelDark', 2.2, 0.05, 0.12, 0, 8.965, z));
  for (const [s, n] of SIDES) {
    const ex = s * 2.0, ey = 8.75;
    C(g, 'Engine' + n, 'Cloth', 1.05, 7.4, ex, ey, 0.9, RX, 0, 0);
    C(g, 'IntakeLip' + n, 'Steel', 0.98, 0.2, ex, ey, -2.88, RX, 0, 0);
    C(g, 'Intake' + n, 'SteelDark', 0.8, 0.26, ex, ey, -2.88, RX, 0, 0);
    [-0.3, 0.3].forEach((dy, i) => B(g, 'IntakeBar' + n + i, 'Polymer', 1.4, 0.12, 0.06, ex, ey + dy, -3.04));
    B(g, 'Cowl' + n, 'Sleeve', 0.06, 1.0, 3.4, s * 3.07, ey, -0.2);
    // exhaust stack, angled back and out; soot on the hump side behind it
    const a = [s * 2.4, ey, 4.2], d = [s * 0.756, 0.252, 0.605], L = 2.2;
    const m = [a[0] + d[0] * L, a[1] + d[1] * L, a[2] + d[2] * L];
    rod(g, 'Exhaust' + n, 'SteelDark', 0.5, a, m);
    rod(g, 'ExhaustRim' + n, 'Steel', 0.55, [m[0] - d[0] * 0.25, m[1] - d[1] * 0.25, m[2] - d[2] * 0.25], [m[0] - d[0] * 0.05, m[1] - d[1] * 0.05, m[2] - d[2] * 0.05]);
    rod(g, 'ExhaustSoot' + n, 'Hair', 0.38, [m[0] - d[0] * 0.3, m[1] - d[1] * 0.3, m[2] - d[2] * 0.3], [m[0] + d[0] * 0.03, m[1] + d[1] * 0.03, m[2] + d[2] * 0.03]);
    X(root, s > 0 ? 'Exhaust1' : 'Exhaust2', m[0] + d[0] * 0.03, m[1] + d[1] * 0.03, m[2] + d[2] * 0.03);
    B(g, 'HumpSoot' + n, 'ClothDark', 0.04, 0.9, 2.0, s * 2.62, 8.25, 4.7);
  }
  C(g, 'MastBase', 'Cloth', 1.1, 0.4, 0, 9.0, 0);
  C(g, 'Mast', 'Steel', 0.45, 2.0, 0, 9.5, 0);
  C(g, 'Swashplate', 'SteelDark', 0.85, 0.22, 0, 9.55, 0);

  // =====================================================================================  REAR FUSELAGE + BOOM
  // tail cone z 8 -> 15 (8.1 x 7.5 down to the boom's 2.9 x 2.8): a shell. Thin caps tilted to the top and belly
  // slopes (widths stepping inside the side skins), and per side three skins (upper / band / lower) set on the
  // tapering side line, each a box turned yaw-then-pitch (stored back as an ordinary XYZ rotation). The band sits 0.02 outside the others.
  const TN = 8, TL = 7.0 / TN, TOP = (z) => 7.5 - 0.2714 * (z - 8), BEL = (z) => -0.2 + 0.4114 * (z - 8);
  const SX = (z) => 4.05 - 2.6 * (z - 8) / 7, TRX = Math.atan(0.2714), BRX = -Math.atan(0.4114), CT = 0.5;
  for (let i = 0; i < TN; i++) {
    const zc = 8 + TL * (i + 0.5), w = 2 * SX(zc + TL / 2);
    B(g, 'TailConeTop' + i, 'Cloth', w, CT, TL + 0.06, 0, TOP(zc) - (CT / 2) * Math.cos(TRX), zc - (CT / 2) * Math.sin(TRX), TRX, 0, 0);
    B(g, 'TailConeBot' + i, 'Cloth', w, CT, TL + 0.06, 0, BEL(zc) + (CT / 2) * Math.cos(BRX), zc + (CT / 2) * Math.sin(BRX), BRX, 0, 0);
  }
  for (const [s, n] of SIDES) {
    const x0 = s * SX(8), x1 = s * SX(15), Lh = Math.hypot(x1 - x0, 7), ry = Math.atan2(x1 - x0, 7);
    const ox = s * Math.cos(ry), oz = -s * Math.sin(ry), t = 0.36;
    // [name, top edge y at z 8, at z 15, height, outward offset of the outer face]
    for (const [nm, ya, yb, h, off] of [['Upper', TOP(8) - 0.03, TOP(15) - 0.03, 2.0, 0.0], ['Side', 5.5, 5.59, 2.9, 0.02], ['Lower', BEL(8) + 2.83, BEL(15) + 2.83, 2.8, -0.01]]) {
      const rx = -Math.atan2(yb - ya, Lh), Ls = Math.hypot(Lh, yb - ya);
      const ly = [Math.sin(rx) * Math.sin(ry), Math.cos(rx), Math.sin(rx) * Math.cos(ry)], u = -h / 2, o = off - t / 2;
      const m = B(g, 'TailCone' + nm + n, 'Cloth', t, h, Ls, (x0 + x1) / 2 + ox * o + ly[0] * u, (ya + yb) / 2 + ly[1] * u, 11.5 + oz * o + ly[2] * u);
      m.rotation.order = 'YXZ'; m.rotation.set(rx, ry, 0);            // yaw then pitch ...
      e.setFromQuaternion(m.quaternion, 'XYZ'); m.rotation.order = 'XYZ'; m.rotation.set(e.x, e.y, e.z);   // ... stored as plain XYZ
    }
    B(g, 'TailConePanel' + n, 'Sleeve', 0.04, 1.4, 1.8, s * (SX(10.5) + 0.04), 4.1, 10.5, 0, ry, 0);
  }
  const BN = 8, BL = 15.6 / BN, boom = [];
  for (let i = 0; i < BN; i++) {
    const t = (i + 0.5) / BN, w = 3.0 - 1.5 * t, yb = 2.8 + 1.6 * t, yt = 5.6 + 0.25 * t, z = 15 + BL * (i + 0.5);
    boom.push({ w, yb, yt, z });
    B(g, 'Boom' + i, 'Cloth', w, yt - yb, BL + 0.1, 0, (yb + yt) / 2, z);
  }
  { const k = boom[3]; B(g, 'BoomBand', 'Bandage', k.w + 0.08, k.yt - k.yb + 0.08, 1.0, 0, (k.yb + k.yt) / 2, k.z); }
  { const k = boom[1]; for (const [s, n] of SIDES) B(g, 'BoomPanel' + n, 'Sleeve', 0.04, 1.2, 1.4, s * (k.w / 2 + 0.02), (k.yb + k.yt) / 2 - 0.2, k.z); }
  // fin (swept aft), tail gearbox, stabiliser, strobe
  const FB = [5.3, 28.5], FR = 0.5, fin = (h) => [FB[0] + h * Math.cos(FR), FB[1] + h * Math.sin(FR)];
  const along = (h, dz) => [fin(h)[0] - dz * Math.sin(FR), fin(h)[1] + dz * Math.cos(FR)];
  { const [y, z] = fin(3.75); B(g, 'Fin', 'Cloth', 0.5, 7.5, 2.8, 0, y, z, FR, 0, 0); }
  { const [y, z] = along(3.7, -1.3); B(g, 'FinLeadEdge', 'Sleeve', 0.54, 7.3, 0.3, 0, y, z, FR, 0, 0); }
  { const [y, z] = along(4.2, 0.85); B(g, 'FinRudderLine', 'SteelDark', 0.53, 6.0, 0.12, 0, y, z, FR, 0, 0); }
  { const [y, z] = fin(7.45); B(g, 'FinCap', 'Sleeve', 0.6, 0.25, 2.9, 0, y, z, FR, 0, 0); }
  B(g, 'FinRoot', 'Cloth', 0.9, 0.8, 3.2, 0, 5.8, 29.1);
  const TH = [-0.95, 9.6, 28.5 + (9.6 - 5.3) * Math.tan(FR)];
  { const [y, z] = [TH[1], TH[2]]; B(g, 'TailGearbox', 'Cloth', 0.9, 1.4, 1.6, 0, y, z, FR, 0, 0); }
  C(g, 'TailShaft', 'SteelDark', 0.22, 0.55, -0.62, TH[1], TH[2], 0, 0, RZ);
  B(g, 'Stab', 'Cloth', 7.0, 0.25, 1.8, 0, 4.8, 29.6);
  for (const [s, n] of SIDES) B(g, 'StabTip' + n, 'Sleeve', 0.15, 0.6, 1.6, s * 3.55, 4.8, 29.6);
  { const [y, z] = fin(7.6); C(g, 'StrobeBase', 'SteelDark', 0.18, 0.3, 0, y + 0.08, z); S(g, 'StrobeLight', 'ECT', 0.2, 0, y + 0.33, z); X(root, 'Strobe', 0, y + 0.33, z); }

  // =====================================================================================  BELLY, GEAR, SEARCHLIGHT
  [[-8.4, 4.4], [-2.6, 3.6], [3.6, 4.2]].forEach(([z, l], i) => B(g, 'BellyPanel' + i, 'Sleeve', 7.2, 0.05, l, 0, -0.015, z));
  B(g, 'AntennaBlade2', 'SteelDark', 0.14, 0.7, 1.0, 0, -0.38, 6.0);
  B(g, 'HookMount', 'SteelDark', 1.4, 0.3, 1.4, 0, -0.18, 0);
  B(g, 'HookBody', 'Steel', 0.3, 0.7, 0.5, 0, -0.65, 0);
  B(g, 'HookTip', 'Steel', 0.24, 0.22, 0.6, 0, -1.05, 0.15);
  B(g, 'HookLatch', 'Ember', 0.32, 0.16, 0.14, 0, -0.9, -0.24);
  for (const [s, n] of SIDES) {
    // stub sponson, main gear (oleo strut + drag brace), nav light on the sponson tip
    B(g, 'Sponson' + n, 'Cloth', 1.4, 0.9, 1.8, s * 4.5, 0.75, -7.5);
    B(g, 'SponsonCap' + n, 'Sleeve', 0.04, 0.7, 1.6, s * 5.22, 0.75, -7.5);
    B(g, 'GearWell' + n, 'SteelDark', 1.0, 0.05, 1.6, s * 4.5, 0.29, -7.5);
    C(g, 'Oleo' + n, 'SteelDark', 0.24, 1.0, s * 4.4, 0.0, -7.5);
    C(g, 'OleoSlide' + n, 'Steel', 0.16, 0.7, s * 4.4, -0.4, -7.5);
    C(g, 'Axle' + n, 'Steel', 0.18, 1.2, s * 4.85, -0.5, -7.5, 0, 0, RZ);
    rod(g, 'DragBrace' + n, 'Steel', 0.12, [s * 3.6, 0.05, -9.2], [s * 4.4, -0.3, -7.5]);
    C(g, 'Wheel' + n, 'Rubber', 0.85, 0.6, s * 5.0, -0.5, -7.5, 0, 0, RZ);
    C(g, 'WheelHub' + n, 'Steel', 0.45, 0.66, s * 5.0, -0.5, -7.5, 0, 0, RZ);
    B(g, 'NavHousing' + n, 'SteelDark', 0.2, 0.5, 0.5, s * 5.25, 0.85, -7.5);
    S(g, 'NavLight' + n, s > 0 ? 'Toxin' : 'KeyCore', 0.2, s * 5.36, 0.85, -7.5);
    X(root, s > 0 ? 'NavR' : 'NavL', s * 5.36, 0.85, -7.5);
  }
  // tail wheel
  rod(g, 'TailStrut', 'SteelDark', 0.2, [0, 4.3, 27.6], [0, 0.0, 28.6]);
  rod(g, 'TailBrace', 'Steel', 0.13, [0, 3.9, 26.0], [0, 1.2, 28.32]);
  B(g, 'TailFork', 'SteelDark', 0.7, 0.15, 0.35, 0, -0.05, 28.6);
  for (const s of [-1, 1]) B(g, 'TailForkArm' + (s > 0 ? 'R' : 'L'), 'SteelDark', 0.12, 0.9, 0.3, s * 0.29, -0.55, 28.6);
  C(g, 'TailWheel', 'Rubber', 0.55, 0.4, 0, -0.8, 28.6, 0, 0, RZ);
  C(g, 'TailWheelHub', 'Steel', 0.25, 0.44, 0, -0.8, 28.6, 0, 0, RZ);
  // searchlight under the nose: bracket, yoke, can light aimed down-forward (45 deg)
  B(g, 'LightBracket', 'SteelDark', 0.3, 0.6, 0.3, 0, -0.25, -10.0);
  B(g, 'LightYoke', 'SteelDark', 1.35, 0.15, 0.3, 0, -0.6, -10.0);
  for (const s of [-1, 1]) B(g, 'LightYokeArm' + (s > 0 ? 'R' : 'L'), 'SteelDark', 0.15, 0.8, 0.3, s * 0.6, -0.95, -10.0);
  {
    const c = [-1.15, -10.0], d = [-0.7071, -0.7071], at = (k) => [c[0] + d[0] * k, c[1] + d[1] * k], LRX = PI / 4;
    C(g, 'LightCan', 'SteelDark', 0.5, 1.1, 0, c[0], c[1], LRX, 0, 0);
        { const [y, z] = at(0.52); C(g, 'LightBezel', 'Steel', 0.54, 0.1, 0, y, z, LRX, 0, 0); }
    { const [y, z] = at(0.58); C(g, 'SearchlightLens', 'Lamp', 0.42, 0.08, 0, y, z, LRX, 0, 0); }
    const [ly, lz] = at(0.62); X(root, 'Searchlight', 0, ly, lz).rotation.x = -PI / 4;   // marker -Z = beam (down-forward)
  }

  // =====================================================================================  WINCH (above right door)
  B(g, 'WinchBase', 'SteelDark', 0.9, 0.6, 1.0, 3.7, 7.75, -1.6);
  B(g, 'WinchArm', 'SteelDark', 2.6, 0.45, 0.5, 5.0, 7.85, -1.6);
  for (const x of [4.6, 5.5]) B(g, 'WinchStripe' + (x < 5 ? 'A' : 'B'), 'Ember', 0.4, 0.49, 0.54, x, 7.85, -1.6);
  rod(g, 'WinchBrace', 'Steel', 0.12, [4.0, 6.8, -1.6], [5.3, 7.65, -1.6]);
  C(g, 'WinchDrum', 'Steel', 0.45, 0.6, 6.0, 7.85, -1.6, RX, 0, 0);
  C(g, 'WinchDrumCap', 'Ember', 0.3, 0.64, 6.0, 7.85, -1.6, RX, 0, 0);
  B(g, 'WinchHook', 'Steel', 0.3, 0.55, 0.3, 6.0, 7.15, -1.6);
  X(root, 'LadderTop', 6.0, 6.9, -1.6);

  // =====================================================================================  MAIN ROTOR (spins about Y)
  const mr = G(root, 'MainRotor', 0, 10.5, 0);
  C(mr, 'Hub', 'Steel', 1.0, 0.5, 0, 0, 0);
  S(mr, 'HubCap', 'SteelDark', 0.5, 0, 0.3, 0);
  for (let k = 0; k < 4; k++) {
    const th = k * PI / 2 + PI / 4, c = Math.cos(th), sn = Math.sin(th);
    const at = (r, dz = 0) => [r * c + dz * sn, -r * sn + dz * c];
    const put = (n, m, len, h, d, r, dz = 0, y = 0) => { const [x, z] = at(r, dz); return B(mr, n + (k + 1), m, len, h, d, x, y, z, 0, th, 0); };
    put('Grip', 'SteelDark', 1.6, 0.5, 0.75, 1.5);
    put('Cuff', 'SteelDark', 0.6, 0.45, 1.7, 2.1);
    put('Blade', 'Polymer', 18.2, 0.35, 1.6, 10.9);
    put('BladeEdge', 'SteelDark', 16.2, 0.37, 0.2, 10.6, -0.72);
    put('BladeTip', 'Ember', 1.22, 0.39, 1.64, 19.41);
    const [px, pz] = at(0.65, 0.35); C(mr, 'PitchLink' + (k + 1), 'Steel', 0.07, 0.6, px, -0.55, pz);
  }

  // =====================================================================================  TAIL ROTOR (spins about X)
  const tr = G(root, 'TailRotor', ...TH);
  C(tr, 'TailRotorHub', 'Steel', 0.45, 0.5, 0, 0, 0, 0, 0, RZ);
  for (let k = 0; k < 4; k++) {
    const ph = k * PI / 2 + PI / 4, cy = Math.cos(ph), cz = Math.sin(ph);
    B(tr, 'TailBlade' + (k + 1), 'Polymer', 0.15, 3.2, 0.6, 0, cy * 1.9, cz * 1.9, ph, 0, 0);
    B(tr, 'TailTip' + (k + 1), 'Ember', 0.19, 0.6, 0.64, 0, cy * 3.22, cz * 3.22, ph, 0, 0);
  }

  // =====================================================================================  ROPE LADDER (30 studs)
  const ld = G(root, 'Ladder', 6.0, 6.9, -1.6);
  B(ld, 'Spreader', 'Steel', 0.22, 0.22, 1.9, 0, -0.1, 0);
  const RUNGS = 14, top = -0.6, bot = -29.7, step = (bot - top) / (RUNGS - 1);
  for (let k = 1; k <= RUNGS; k++) {
    const y = top + (k - 1) * step;
    C(ld, 'Rung' + k, 'Steel', 0.12, 1.75, 0, y, 0, RX, 0, 0);
  }
  for (const [s, n] of [[-1, 'L'], [1, 'R']]) C(ld, 'Rope' + n, 'Polymer', 0.08, 29.9, 0, -15.05, s * 0.8);
  X(root, 'LadderBottom', 6.0, 6.9 + bot, -1.6);

  // =====================================================================================  MARKERS
  X(root, 'RotorHub', 0, 10.5, 0);
  X(root, 'TailHub', ...TH);
  X(root, 'DoorR', 4.05, 0.6, -1.6);
  X(root, 'DoorL', -4.05, 0.6, -1.6);
  X(root, 'Downwash', 0, -35, 0);
  return root;
}

export const KIT = { Heli };
