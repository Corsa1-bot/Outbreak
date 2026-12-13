// Claude Design primitive kit -> Luau data for Roblox Parts (no mesh import needed).
// Run: node kit_to_parts.mjs <kit.js> [more kits...] > out.luau
// Every Box/Cylinder/Sphere mesh becomes one part entry; empty Object3Ds become markers.
// Per asset, entries are grouped by the asset's top-level child name (Handle, Slide, Head, LeftHand...),
// in that group's frame: weapons/arms keep asset space, zombie body parts are centred on their own bounds.
import path from 'path';
import { pathToFileURL } from 'url';
import * as THREE from 'three';

// several kit files merge into one table (Config/DressKit = vault-dress-ice/fire/electric/metal.js)
const KIT = {};
for (const file of process.argv.slice(2)) Object.assign(KIT, (await import(pathToFileURL(path.resolve(file)))).KIT);
// Map 2 rigs are named <Kind>Boss / <Kind>Zombie (OrderlyBoss, NurseZombie)
const ZOMBIE = /^(Walker|Runner|Brute|Feral|Armoured|Bloater|Boss|Skeleton|Operator)|(Boss|Zombie)$/;
// KIT_PREC=4 for small kits (optics: 1 mm details would snap onto each other at 3 places)
const PREC = 10 ** Number(process.env.KIT_PREC || 3);
const n = (x) => (Math.round(x * PREC) / PREC || 0).toString();
const v = (a) => `{${a.map(n).join(',')}}`;

function convert(mesh, rel) {
  const g = mesh.geometry, p = g.parameters || {};
  const m = new THREE.Matrix4().multiplyMatrices(rel, mesh.matrixWorld);
  const pos = new THREE.Vector3(), q = new THREE.Quaternion(), s = new THREE.Vector3();
  m.decompose(pos, q, s);
  let shape, size;
  if (g.type === 'BoxGeometry') {
    shape = 'Block'; size = [p.width * s.x, p.height * s.y, p.depth * s.z];
  } else if (g.type === 'CylinderGeometry') {
    const r = (p.radiusTop + p.radiusBottom) / 2;
    shape = 'Cylinder'; size = [p.height * s.y, 2 * r * s.x, 2 * r * s.z];
    q.multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), Math.PI / 2));
  } else if (g.type === 'SphereGeometry') {
    shape = 'Ball'; size = [2 * p.radius * s.x, 2 * p.radius * s.y, 2 * p.radius * s.z];
  } else {
    g.computeBoundingBox();
    const b = g.boundingBox;
    shape = 'Block'; size = [(b.max.x - b.min.x) * s.x, (b.max.y - b.min.y) * s.y, (b.max.z - b.min.z) * s.z];
  }
  const mat = Array.isArray(mesh.material) ? mesh.material[0] : mesh.material;
  const glow = mat.emissive && mat.emissive.getHex() !== 0 && (mat.emissiveIntensity ?? 1) > 0;
  return `{name="${mesh.name || mat.name}",shape="${shape}",slot="${(mat.name || 'Cloth').replace(/\W/g, '')}",color="${mat.color.getHexString()}",glow=${glow},size=${v(size)},cf=${v([pos.x, pos.y, pos.z, q.x, q.y, q.z, q.w])}}`;
}

const out = [];
for (const [asset, build] of Object.entries(KIT)) {
  const root = build(THREE);
  root.position.set(0, 0, 0); root.rotation.set(0, 0, 0); root.scale.set(1, 1, 1);
  root.updateMatrixWorld(true);
  out.push(`\t${asset} = {`);
  for (const child of root.children) {
    const meshes = [], markers = [];
    child.traverse((o) => {
      if (o.isMesh) meshes.push(o);
      else if (o !== child && o.children.length === 0) markers.push(o);
    });
    if (!child.isMesh && meshes.length === 0) {
      const q = child.getWorldQuaternion(new THREE.Quaternion());
      // userData.tier rides along (Vault Cell dress markers: the tier a living effect starts at)
      const tier = Number.isFinite(child.userData?.tier) ? `,tier=${child.userData.tier}` : '';
      out.push(`\t\t{group="${child.name}",marker=${v(child.getWorldPosition(new THREE.Vector3()).toArray())},rot=${v([q.x, q.y, q.z, q.w])}${tier}},`);
      continue;
    }
    let rel = new THREE.Matrix4(), size = null;
    if (ZOMBIE.test(asset)) {
      // measure in the body part's own frame (arms are tilted in the A-pose)
      const local = child.matrixWorld.clone().invert(), box = new THREE.Box3();
      for (const m of meshes) {
        m.geometry.computeBoundingBox();
        box.union(m.geometry.boundingBox.clone().applyMatrix4(new THREE.Matrix4().multiplyMatrices(local, m.matrixWorld)));
      }
      const c = box.getCenter(new THREE.Vector3());
      rel = new THREE.Matrix4().makeTranslation(-c.x, -c.y, -c.z).multiply(local);
      size = box.getSize(new THREE.Vector3()).toArray();
      // where the part sits in the A-pose (custom-proportion rigs are built from this)
      const ap = new THREE.Vector3(), aq = new THREE.Quaternion();
      child.matrixWorld.clone().multiply(new THREE.Matrix4().makeTranslation(c.x, c.y, c.z)).decompose(ap, aq, new THREE.Vector3());
      size = `bounds=${v(size)},at=${v([ap.x, ap.y, ap.z, aq.x, aq.y, aq.z, aq.w])},`;
    }
    const parts = meshes.map((m) => convert(m, rel));
    const marks = markers.map((o) => `{name="${o.name}",pos=${v(o.getWorldPosition(new THREE.Vector3()).applyMatrix4(rel).toArray())}}`);
    out.push(`\t\t{group="${child.name}",${size || ''}parts={\n\t\t\t${parts.join(',\n\t\t\t')}\n\t\t},markers={${marks.join(',')}}},`);
  }
  out.push('\t},');
}
// Version = hash of the converted data, so the server can tell when Studio's Models are stale.
let h = 0;
for (const c of out.join('\n')) h = (h * 31 + c.codePointAt(0)) >>> 0;
console.log(`return {\n\tVersion = "${h.toString(16)}",\n\tAssets = {\n${out.join('\n')}\n\t},\n}`);
