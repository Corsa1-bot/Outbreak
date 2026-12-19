// Dump every mesh of a kit asset in world space as JSON (for Blender previews): node kit_dump.mjs <kit.js> <Asset>
import path from 'path';
import { pathToFileURL } from 'url';
import * as THREE from 'three';
const { KIT } = await import(pathToFileURL(path.resolve(process.argv[2])));
const root = KIT[process.argv[3]](THREE);
root.updateMatrixWorld(true);
const out = [];
root.traverse((o) => {
  if (!o.isMesh) return;
  const g = o.geometry, p = g.parameters || {};
  const pos = new THREE.Vector3(), q = new THREE.Quaternion(), s = new THREE.Vector3();
  o.matrixWorld.decompose(pos, q, s);
  let shape = 'box', size;
  if (g.type === 'BoxGeometry') size = [p.width * s.x, p.height * s.y, p.depth * s.z];
  else if (g.type === 'CylinderGeometry') { shape = 'cyl'; size = [p.radiusTop * 2 * s.x, p.height * s.y, p.radiusTop * 2 * s.z]; }
  else if (g.type === 'SphereGeometry') { shape = 'ball'; size = [p.radius * 2 * s.x, p.radius * 2 * s.y, p.radius * 2 * s.z]; }
  else return;
  const m = Array.isArray(o.material) ? o.material[0] : o.material;
  out.push({ shape, size, pos: pos.toArray(), quat: [q.w, q.x, q.y, q.z], color: m.color.toArray(), emissive: !!(m.emissive && m.emissive.getHex() && m.emissiveIntensity > 0), opacity: m.transparent ? m.opacity : 1, name: o.name });
});
console.log(JSON.stringify(out));
