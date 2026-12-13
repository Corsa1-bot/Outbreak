// Pulled from the Claude Design canvas (artifact b826507b, project/fuse-kit.js, version 1797195764-9992, 2026-12-13).
// Only change: the base import points at the repo copy (the canvas has asylum-base.js beside the kit).
// Outbreak — Map 2 (Blackwell Asylum) pickup: knife-blade cartridge fuse (1930s-40s, 200-400 A switchboard type).
// Players carry 3 of these to restart the basement generator. Lies on its side along X, origin = footprint centre on
// the floor (cap lip rings touch y = 0). 1 unit = 1 stud, Y up. Box / Cylinder (equal radii) / Sphere only.
// Body (group) > Body (the ceramic tube mesh: the game hangs the prompt and light on it). Lamp = the only glow.
import { PAL, tools, lit } from '../Map2Bosses/asylum-base.js';

function Fuse(THREE) {
  const T = lit(tools(THREE, {
    Canvas: 0xe6dfcc,    // glazed ceramic
    CanvasDirty: 0x8a8068, // glaze chip (bare biscuit)
    Coat: 0x2f4f7a,      // rating band + label bars (deep blue, never red)
    Chrome: 0xb3b0a2,    // dull tin label plate
    Rust: 0x4a3a1c,      // brass tarnish
    Lamp: 0xffd08a,      // blown-indicator window
  }), { Lamp: [0xffb347, 1.8] });
  const { B, C, S, G, X } = T;
  const PI = Math.PI, RZ = PI / 2;             // RZ: lay a cylinder along X
  const AY = 0.36;                             // tube axis height = lip-ring radius
  const root = G(null, 'Fuse');
  const g = G(root, 'Body');

  // ---- ceramic tube (ends hidden inside the ferrules)
  C(g, 'Body', 'Canvas', 0.28, 1.15, 0, AY, 0, 0, 0, RZ);
  // rating band near the -X end, 0.015 proud
  C(g, 'RatingBand', 'Coat', 0.295, 0.09, -0.31, AY, 0, 0, 0, RZ);
  // glaze chip on the front face
  const ca = -1.35;                            // angle from +Y toward +Z (negative = toward -Z, the front)
  B(g, 'GlazeChip', 'CanvasDirty', 0.075, 0.012, 0.06, 0.13, AY + 0.281 * Math.cos(ca), 0.281 * Math.sin(ca), ca, 0.45, 0);

  // ---- brass ferrules + knife blades, one each end
  for (const s of [-1, 1]) {
    const n = s < 0 ? 'L' : 'R';
    C(g, 'Cap' + n, 'Brass', 0.34, 0.3, s * 0.56, AY, 0, 0, 0, RZ);           // x 0.41..0.71
    C(g, 'Lip' + n, 'Brass', 0.36, 0.06, s * 0.425, AY, 0, 0, 0, RZ);         // rolled lip, inner edge
    C(g, 'Tarnish' + n, 'Rust', 0.345, 0.05, s * 0.668, AY, 0, 0, 0, RZ);      // dark ring at the outer edge
    C(g, 'EndPlate' + n, 'Brass', 0.27, 0.04, s * 0.71, AY, 0, 0, 0, RZ);     // crimped end disc
    C(g, 'EndTarnish' + n, 'Rust', 0.2, 0.02, s * 0.735, AY, 0, 0, 0, RZ);    // darker centre of the end disc
    B(g, 'BladeRoot' + n, 'Brass', 0.08, 0.4, 0.14, s * 0.745, AY, 0);        // slotted boss the blade sits in
    B(g, 'Blade' + n, 'Brass', 0.4, 0.3, 0.06, s * 0.85, AY, 0);              // 0.06 into the cap, 0.34 out
    C(g, 'BladeHole' + n, 'SteelDark', 0.07, 0.07, s * 0.93, AY, 0, PI / 2, 0, 0);
    B(g, 'BladeTip' + n, 'Rust', 0.03, 0.22, 0.064, s * 1.04, AY, 0);         // worn tip edge
    // rivet heads round the ferrule, half sunk
    [0.25, 0.75, 1.25, 1.75].forEach((k, i) => {
      const a = k * PI;
      S(g, 'CapRivet' + n + i, 'Brass', 0.032, s * 0.57, AY + 0.34 * Math.cos(a), 0.34 * Math.sin(a));
    });
  }

  // ---- label plate: curved tin, three boxes stepped round the top of the tube (0.01 proud)
  const R = 0.305;                             // plate mid-radius (inner face 0.29, top 0.32)
  const on = (r, a) => [AY + r * Math.cos(a), r * Math.sin(a)];
  const plate = [['PlateTop', 0, 0.48, 0.04], ['PlateFront', -0.47, 0.44, 0.04], ['PlateBack', 0.47, 0.44, 0.04]];
  for (const [n, a, len, x] of plate) { const [y, z] = on(R, a); B(g, n, 'Chrome', len, 0.03, 0.15, x, y, z, a, 0, 0); }
  // painted shapes: dark stripe block on top, a short blue bar on each side panel
  { const [y, z] = on(0.325, 0); B(g, 'PlateStripe', 'SteelDark', 0.3, 0.012, 0.075, -0.02, y, z); }
  for (const a of [-0.47, 0.47]) {
    const [y, z] = on(0.325, a);
    B(g, 'PlateBar' + (a < 0 ? 'F' : 'B'), 'Coat', 0.16, 0.012, 0.05, -0.01, y, z, a, 0, 0);
  }
  // plate rivets at the corners of the side panels
  for (const a of [-0.47, 0.47]) for (const x of [-0.15, 0.23]) {
    const [y, z] = on(0.32, a);
    S(g, 'PlateRivet' + (a < 0 ? 'F' : 'B') + (x < 0 ? 'L' : 'R'), 'Brass', 0.028, x, y, z);
  }
  // blown-indicator window on the +X (cap) end of the plate: brass bezel + glowing lamp disc
  C(g, 'IndicatorBezel', 'Brass', 0.062, 0.02, 0.2, AY + 0.325, 0);
  C(g, 'Indicator', 'Lamp', 0.042, 0.02, 0.2, AY + 0.332, 0);

  X(root, 'Prompt', 0, 0.75, 0);
  return root;
}

export const KIT = { Fuse };
