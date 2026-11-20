// Turns a Claude Design scenery kit (an ES module exporting `KIT = { AssetName: (THREE) => THREE.Group }`) into one GLB + a Luau data module.
// Run: node export_kit.mjs <folder> [file.js] [OutName]
//   backdrop: node export_kit.mjs ..\Backdrop\src backdrop-kit.js BackdropKit -> KitExport\BackdropKit.glb, BackdropKitData.lua
// Each asset's meshes merge by material NAME (the palette slot: Pine, Snow, Wood, Rock, Ice...), one GLB node "<Asset>__<Slot>" each,
// centred on its own bounds; Studio paints the slot with a real Roblox material + colour (like the Blender map kit), so these match
// the pines and rocks already in the map. Assets stand on y = 0 at their own origin.
import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
import * as THREE from 'three';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const DESIGN = process.argv[2];
const FILE = process.argv[3] || 'backdrop-kit.js', NAME = process.argv[4] || 'BackdropKit';
const OUT = path.join(HERE, '..', 'KitExport');
fs.mkdirSync(OUT, { recursive: true });
fs.copyFileSync(path.join(DESIGN, FILE), path.join(HERE, '_kit.mjs'));
const { KIT } = await import(pathToFileURL(path.join(HERE, '_kit.mjs')));

const r4 = (x) => Math.round(x * 10000) / 10000 || 0;
const meshes = [], assets = {};
for (const [asset, build] of Object.entries(KIT)) {
  const group = build(THREE);
  group.updateMatrixWorld(true);
  const slots = new Map();
  group.traverse((o) => {
    if (!o.isMesh) return;
    const m = Array.isArray(o.material) ? o.material[0] : o.material;
    const slot = (m.name || 'Snow').replace(/[^A-Za-z0-9]/g, '');
    if (!slots.has(slot)) slots.set(slot, []);
    const g = o.geometry.index ? o.geometry.toNonIndexed() : o.geometry;
    const p = g.attributes.position, flip = o.matrixWorld.determinant() < 0;
    const A = new THREE.Vector3(), B = new THREE.Vector3(), C = new THREE.Vector3();
    for (let i = 0; i < p.count; i += 3) {
      A.fromBufferAttribute(p, i).applyMatrix4(o.matrixWorld); B.fromBufferAttribute(p, i + 1).applyMatrix4(o.matrixWorld); C.fromBufferAttribute(p, i + 2).applyMatrix4(o.matrixWorld);
      for (const v of flip ? [A, C, B] : [A, B, C]) slots.get(slot).push(v.x, v.y, v.z);
    }
  });
  const parts = [], all = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  for (const [slot, pos] of slots) {
    const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
    for (let i = 0; i < pos.length; i += 3) for (let k = 0; k < 3; k++) { lo[k] = Math.min(lo[k], pos[i + k]); hi[k] = Math.max(hi[k], pos[i + k]); }
    const c = lo.map((l, k) => (l + hi[k]) / 2);
    for (let i = 0; i < pos.length; i += 3) for (let k = 0; k < 3; k++) pos[i + k] -= c[k];
    for (let k = 0; k < 3; k++) { all[k] = Math.min(all[k], lo[k]); all[k + 3] = Math.max(all[k + 3], hi[k]); }
    const name = asset + '__' + slot;
    meshes.push({ name, pos });
    parts.push({ Mesh: name, Slot: slot, C: c.map(r4), S: lo.map((l, k) => r4(hi[k] - l)), Tris: pos.length / 9 });
  }
  assets[asset] = { Size: [0, 1, 2].map((k) => r4(all[k + 3] - all[k])), Min: all.slice(0, 3).map(r4), Parts: parts, Tris: parts.reduce((s, p) => s + p.Tris, 0) };
}

// GLB: positions + flat normals
function writeGLB(file, list) {
  const bins = [], views = [], accessors = [], gMeshes = [], nodes = [];
  let off = 0;
  const push = (arr, minmax) => {
    const buf = Buffer.from(new Float32Array(arr).buffer);
    views.push({ buffer: 0, byteOffset: off, byteLength: buf.length, target: 34962 });
    accessors.push({ bufferView: views.length - 1, componentType: 5126, count: arr.length / 3, type: 'VEC3', ...minmax });
    bins.push(buf); off += buf.length;
    return accessors.length - 1;
  };
  for (const m of list) {
    const n = [];
    for (let i = 0; i < m.pos.length; i += 9) {
      const ux = m.pos[i + 3] - m.pos[i], uy = m.pos[i + 4] - m.pos[i + 1], uz = m.pos[i + 5] - m.pos[i + 2];
      const vx = m.pos[i + 6] - m.pos[i], vy = m.pos[i + 7] - m.pos[i + 1], vz = m.pos[i + 8] - m.pos[i + 2];
      let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
      n.push(nx, ny, nz, nx, ny, nz, nx, ny, nz);
    }
    const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
    for (let i = 0; i < m.pos.length; i += 3) for (let k = 0; k < 3; k++) { lo[k] = Math.min(lo[k], m.pos[i + k]); hi[k] = Math.max(hi[k], m.pos[i + k]); }
    gMeshes.push({ name: m.name, primitives: [{ attributes: { POSITION: push(m.pos, { min: lo, max: hi }), NORMAL: push(n) }, material: 0 }] });
    nodes.push({ name: m.name, mesh: gMeshes.length - 1 });
  }
  const gltf = { asset: { version: '2.0', generator: 'BergBreakers export_kit' }, scene: 0, scenes: [{ nodes: nodes.map((_, i) => i) }], nodes, meshes: gMeshes,
    materials: [{ name: 'kit', pbrMetallicRoughness: { baseColorFactor: [1, 1, 1, 1], metallicFactor: 0, roughnessFactor: 0.9 } }],
    accessors, bufferViews: views, buffers: [{ byteLength: off }] };
  const json = Buffer.from(JSON.stringify(gltf)); const jp = Buffer.alloc((4 - (json.length % 4)) % 4, 0x20);
  const bin = Buffer.concat(bins); const bp = Buffer.alloc((4 - (bin.length % 4)) % 4, 0);
  const total = 12 + 8 + json.length + jp.length + 8 + bin.length + bp.length;
  const h = Buffer.alloc(12); h.writeUInt32LE(0x46546C67, 0); h.writeUInt32LE(2, 4); h.writeUInt32LE(total, 8);
  const j = Buffer.alloc(8); j.writeUInt32LE(json.length + jp.length, 0); j.writeUInt32LE(0x4E4F534A, 4);
  const b = Buffer.alloc(8); b.writeUInt32LE(bin.length + bp.length, 0); b.writeUInt32LE(0x004E4942, 4);
  fs.writeFileSync(file, Buffer.concat([h, j, json, jp, b, bin, bp]));
}
writeGLB(path.join(OUT, NAME + '.glb'), meshes);

const lua = (v, ind = '') => {
  if (v === null || v === undefined) return 'nil';
  if (typeof v === 'number') return String(r4(v));
  if (typeof v === 'string') return JSON.stringify(v);
  if (Array.isArray(v)) {
    if (v.every((x) => typeof x === 'number')) return '{' + v.map((x) => String(r4(x))).join(',') + '}';
    return '{\n' + v.map((x) => ind + '\t' + lua(x, ind + '\t')).join(',\n') + '\n' + ind + '}';
  }
  const ents = Object.entries(v).filter(([, x]) => x !== undefined);
  return '{\n' + ents.map(([k, x]) => ind + '\t' + (/^[A-Za-z_]\w*$/.test(k) ? k : '[' + JSON.stringify(k) + ']') + ' = ' + lua(x, ind + '\t')).join(',\n') + '\n' + ind + '}';
};
fs.writeFileSync(path.join(OUT, NAME + 'Data.lua'), '-- generated by ClaudeDesignBuilds\\tools\\export_kit.mjs: do not hand-edit\nreturn ' + lua(assets) + '\n');
fs.rmSync(path.join(HERE, '_kit.mjs'));
for (const [a, d] of Object.entries(assets)) console.log(a.padEnd(16), String(d.Tris).padStart(5), 'tris', d.Size.join(' x '), d.Parts.map((p) => p.Slot).join(','));
console.log('meshes', meshes.length);
