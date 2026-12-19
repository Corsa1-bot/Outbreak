// Outbreak — Map 3 (The Lab) bosses: shared base on top of asylum-base.js (same PAL / tools / rig / lit, + Lab slots,
// Lab glows and a few build helpers). Every lab-*-kit.js imports from here.
// Repo copy imports '../Map2Bosses/asylum-base.js'; the canvas copy (project/lab-base.js) imports './asylum-base.js'.
import { PAL, tools, rig, eyes, lit, N, xf, bar, arc, seam, BEHEMOTH_D } from '../Map2Bosses/asylum-base.js';

// Lab slots. Glows (one family per boss, never red): Code (ice blue, the Night Guard's access-code reader),
// Hazard (amber, the Containment Chief's suit + beacon), Spore (sick yellow-green, the Overgrown), Reactor (cold cyan,
// the Director's implant, Subject Zero's colour). Membrane = the Overgrown's wet see-through skin (game: SmoothPlastic,
// Transparency + Reflectance, BuildModels finish()); WetSkin = glossy (Reflectance). (Navy/Vest lifted 2026-12-19:
// the first set read as a black blob at 40 studs in a dim room, the Warden-coat lesson)
Object.assign(PAL, {
  Navy: [0x3a4558, 0.9, 0], NavyDark: [0x283040, 0.95, 0], Vest: [0x3a414b, 0.8, 0], VestEdge: [0x525a64, 0.85, 0],
  Hivis: [0xd6dcd4, 0.6, 0.1], Torch: [0x3b3e42, 0.4, 0.5],
  HazYellow: [0xd6a417, 0.85, 0], HazDark: [0x86671c, 0.95, 0], HazHood: [0xd9d7cb, 0.7, 0], Tape: [0x2a2a28, 0.9, 0],
  Membrane: [0x8fb09c, 0.15, 0.05], Inner: [0x34402f, 0.6, 0], WetSkin: [0x7d8c78, 0.25, 0.05], WetSkinDark: [0x515e4d, 0.35, 0.05], Tube: [0xa9b6b2, 0.35, 0], Growth: [0x5d6b3e, 0.9, 0],
  LabCoat: [0xc4c9cb, 0.9, 0], LabCoatDirty: [0x8b918d, 1, 0], Suit: [0x2c2f36, 0.85, 0], Cable: [0x1f2124, 0.7, 0],
  Code: [0x9fd8ff, 0.3, 0], Hazard: [0xffbe3a, 0.3, 0], Spore: [0xd0ff4a, 0.35, 0], Reactor: [0x8ff0ff, 0.3, 0],
});
const LAB_GLOW = { Code: [0x3aa6ff, 2.6], Hazard: [0xff9410, 2.6], Spore: [0x9cff1a, 2.4], Reactor: [0x22dcff, 2.8], Lamp: [0xffe6a0, 2.0] };
// tools + the Lab glows in one call; Membrane is see-through in the viewer too
function labTools(THREE, over = {}, glow = {}) {
  const T = lit(tools(THREE, over), { ...LAB_GLOW, ...glow });
  const m = T.M('Membrane'); m.transparent = true; m.opacity = 0.5;
  return T;
}
// a cylinder from point a to point b (local to g)
function rodFn(T) {
  const UP = new T.THREE.Vector3(0, 1, 0);
  return (g, n, m, r, a, b) => {
    const d = new T.THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length();
    const o = T.C(g, n, m, r, L, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(UP, d.normalize()); return o;
  };
}
// a box from point a to point b (local to g), w x d cross-section, its local X kept level where it can be
function beamFn(T) {
  const { THREE } = T;
  return (g, n, m, w, d, a, b) => {
    const dir = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = dir.length();
    const o = T.B(g, n, m, w, L, d, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
    o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.normalize()); return o;
  };
}
// build pieces in a rotated temp frame, then bake them flat into the part group (no nested groups in the game kit)
function bakeFn(T, root) {
  return (part, pos, rot, build) => {
    const t = T.G(part, '_tmp', ...pos, ...rot); build(t);
    root.updateMatrixWorld(true);
    for (const c of [...t.children]) part.attach(c);
    part.remove(t);
  };
}
// a ribbed hose along a chain of points: segments + rings every `ring` studs (feeding tubes, air hoses, cables)
function hoseFn(T) {
  const rod = rodFn(T);
  return (g, n, m, r, pts, ringM, ring = 0.45) => {
    for (let i = 0; i < pts.length - 1; i++) {
      const a = pts[i], b = pts[i + 1];
      rod(g, n + i, m, r, a, b);
      if (!ringM) continue;
      const L = Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]), k = Math.max(1, Math.floor(L / ring));
      for (let j = 1; j < k; j++) {
        const f = j / k, p = [a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f];
        const u = [(b[0] - a[0]) / L * 0.04, (b[1] - a[1]) / L * 0.04, (b[2] - a[2]) / L * 0.04];
        rod(g, n + i + 'Rib' + j, ringM, r * 1.3, [p[0] - u[0], p[1] - u[1], p[2] - u[2]], [p[0] + u[0], p[1] + u[1], p[2] + u[2]]);
      }
    }
  };
}
export { PAL, tools, rig, eyes, lit, N, xf, bar, arc, seam, BEHEMOTH_D, labTools, rodFn, beamFn, bakeFn, hoseFn };
