// Offline pre-gate check for gun kits: sight line + markers, no Studio needed.
// Run: node sight_check.mjs <kit.js> [eyeDist]
// Sight line = the same picks as Rig.luau (RearSightLeft/Right | DrumTop/Optic/Notch | RearSight/Drum,
// FrontSightPost/Blade/Bead/Dot/FrontSight; tops along gun Y). Reports every part (Glass excluded, it is see-through)
// crossing the segment rear -> front tip (= blocks the front sight in ADS), parts between the eye and the rear
// sight (the eye sits eyeDist behind the rear sight; stock parts there are hidden in ADS, the rest is not),
// the aim height error vs the picked tips, and the markers each mechanism needs.
import path from 'path';
import { pathToFileURL } from 'url';
import * as THREE from 'three';

const { KIT } = await import(pathToFileURL(path.resolve(process.argv[2])));
const EYE = Number(process.argv[3] || 0.5);
const REAR = [['RearSightLeft', 'RearSightRight'], ['RearSightDrumTop', 'RearSightOptic', 'RearSightNotch'], ['RearSight', 'RearSightDrum']];
const FRONT = [['FrontSightPost', 'FrontSightBlade', 'FrontSightBead', 'FrontSightDot', 'FrontSight']];

function obb(mesh) {
  const g = mesh.geometry, p = g.parameters || {};
  const pos = new THREE.Vector3(), q = new THREE.Quaternion(), s = new THREE.Vector3();
  mesh.matrixWorld.decompose(pos, q, s);
  let h;
  if (g.type === 'BoxGeometry') h = [p.width * s.x / 2, p.height * s.y / 2, p.depth * s.z / 2];
  else if (g.type === 'CylinderGeometry') { const r = (p.radiusTop + p.radiusBottom) / 2; h = [r * s.x * 0.85, p.height * s.y / 2, r * s.z * 0.85]; }
  else if (g.type === 'SphereGeometry') { const r = p.radius * 0.8; h = [r * s.x, r * s.y, r * s.z]; }
  else return null;
  const m = new THREE.Matrix4().makeRotationFromQuaternion(q);
  const ax = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  m.extractBasis(ax[0], ax[1], ax[2]);
  // world-space top (max y) of the true shape, for sight picks
  const top = pos.y + Math.abs(ax[0].y) * h[0] / (g.type === 'CylinderGeometry' ? 0.85 : 1) + Math.abs(ax[1].y) * h[1]
    + Math.abs(ax[2].y) * h[2] / (g.type === 'CylinderGeometry' ? 0.85 : 1);
  return { c: pos, ax, h, top: g.type === 'SphereGeometry' ? pos.y + p.radius * s.y : top };
}

// segment a->b vs OBB (slab test), ignoring the last `skip` share near b
function hits(o, a, b, from = 0, to = 1) {
  const d = b.clone().sub(a), rel = a.clone().sub(o.c);
  let t0 = from, t1 = to;
  for (let i = 0; i < 3; i++) {
    const e = rel.dot(o.ax[i]), f = d.dot(o.ax[i]);
    if (Math.abs(f) < 1e-9) { if (Math.abs(e) > o.h[i]) return false; continue; }
    let u = (-o.h[i] - e) / f, w = (o.h[i] - e) / f;
    if (u > w) [u, w] = [w, u];
    t0 = Math.max(t0, u); t1 = Math.min(t1, w);
    if (t0 > t1) return false;
  }
  return true;
}

for (const [asset, build] of Object.entries(KIT)) {
  if (asset === 'MysteryBox') continue;
  const root = build(THREE);
  root.updateMatrixWorld(true);
  const parts = [], markers = new Set(), groups = root.children.map((c) => c.name);
  root.traverse((o) => {
    if (o.isMesh) {
      const b = obb(o);
      const mat = Array.isArray(o.material) ? o.material[0] : o.material;
      if (b) parts.push({ name: o.name, slot: mat.name, ...b });
    } else if (o !== root && o.children.length === 0) markers.add(o.name);
  });
  const pick = (sets) => {
    for (const set of sets) {
      const ps = parts.filter((p) => set.includes(p.name));
      if (ps.length) {
        const v = new THREE.Vector3();
        ps.forEach((p) => v.add(new THREE.Vector3(p.c.x, p.top, p.c.z)));
        return { at: v.divideScalar(ps.length), used: ps };
      }
    }
    return null;
  };
  const rear = pick(REAR), front = pick(FRONT);
  const out = [`${asset}: groups [${groups.join(',')}]`];
  const need = ['Grip', 'Muzzle'];
  if (groups.includes('Barrels')) need.push('Hinge');
  if (groups.includes('Cylinder')) need.push('Crane');
  const missing = need.filter((m) => !markers.has(m));
  out.push(`  markers: ${[...markers].join(',')}${missing.length ? '  MISSING ' + missing.join(',') : ''}`);
  if (!rear || !front) {
    out.push(`  SIGHTS: rear ${rear ? 'ok' : 'NONE'} front ${front ? 'ok' : 'NONE'}`);
  } else {
    const r = rear.at, f = front.at;
    out.push(`  line: rear (${r.x.toFixed(3)},${r.y.toFixed(3)},${r.z.toFixed(3)}) via ${rear.used.map((p) => p.name).join('+')}; front (${f.x.toFixed(3)},${f.y.toFixed(3)},${f.z.toFixed(3)}) via ${front.used.map((p) => p.name).join('+')}; drop ${(r.y - f.y).toFixed(3)}`);
    // a hair under the line: things that poke up into it block; parts that merely touch the tops don't
    const lo = 0.004, a = r.clone().setY(r.y - lo), b = f.clone().setY(f.y - lo);
    const used = new Set([...rear.used, ...front.used]);
    const block = parts.filter((p) => !used.has(p) && p.slot !== 'Glass' && hits(p, a, b, 0.03, 0.97)).map((p) => p.name);
    out.push(`  rear->front blockers: ${block.length ? block.join(', ') : 'none'}`);
    const back = r.clone().sub(f).normalize().multiplyScalar(EYE).add(r);
    const near = parts.filter((p) => !used.has(p) && p.slot !== 'Glass' && hits(p, back.clone().setY(back.y - lo), a, 0, 0.97)).map((p) => p.name);
    out.push(`  eye->rear (eye ${EYE} back): ${near.length ? near.join(', ') : 'none'}`);
  }
  console.log(out.join('\n'));
}
