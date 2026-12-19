// Part count, glowing parts, size, extra groups + markers of a kit asset: node tools/design/kit_stats.mjs <kit.js> <Asset>
import path from 'path';
import { pathToFileURL } from 'url';
import * as THREE from 'three';
const { KIT } = await import(pathToFileURL(path.resolve(process.argv[2])));
const root = KIT[process.argv[3]](THREE);
root.updateMatrixWorld(true);
let n = 0; const glow = [], thin = [], marks = [];
root.traverse((o) => {
  if (o.isMesh) {
    n++;
    if (o.material.emissive && o.material.emissive.getHex() && o.material.emissiveIntensity > 0) glow.push(o.name);
    const p = o.geometry.parameters, s = o.getWorldScale(new THREE.Vector3());
    const dims = p.width !== undefined ? [p.width * s.x, p.height * s.y, p.depth * s.z] : p.radius !== undefined ? [p.radius * 2] : [p.radiusTop * 2, p.height * s.y];
    if (Math.min(...dims) < 0.059) thin.push(o.name);
  } else if (!o.children.length && o !== root) marks.push(o.name);
});
const b = new THREE.Box3().setFromObject(root), sz = b.getSize(new THREE.Vector3());
const groups = root.children.map((c) => c.name).filter((g) => !/^(Head|UpperTorso|LowerTorso|(Left|Right)(UpperArm|LowerArm|Hand|UpperLeg|LowerLeg|Foot))$/.test(g));
console.log(JSON.stringify({ parts: n, glow, size: sz.toArray().map((x) => +x.toFixed(2)), top: +b.max.y.toFixed(2), extras: groups, markers: marks, thin }));
