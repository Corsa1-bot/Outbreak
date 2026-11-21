// Outbreak — zombie kit 2 (Feral r6+, Armoured r8+, Bloater r11+, Boss "BEHEMOTH"). Indentation/comments stripped on export.
// Source: Claude Design project https://claude.ai/design/p/6ae2805e-143c-4d2c-8a6c-c32358e7ad47 (zombies2-kit.js)
const PAL = {
Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
Bile: [0x9be03c, 0.45, 0], Core: [0xff5a1e, 0.4, 0], Tumor: [0xffb04a, 0.45, 0],
Kevlar: [0x1c2433, 0.95, 0], Armor: [0x131924, 0.5, 0.1], Visor: [0x7fa3b8, 0.05, 0.2], Vein: [0x2b2232, 0.6, 0],
};
function tools(THREE, over = {}) {
const mats = {};
const M = (n) => {
if (!mats[n]) {
const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
const o = { name: n, color, roughness, metalness };
if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
mats[n] = new THREE.MeshStandardMaterial(o);
}
return mats[n];
};
const place = (o, p, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => {
o.position.set(x, y, z); o.rotation.set(rx, ry, rz); if (p) p.add(o); return o;
};
const mesh = (geo, name, m) => {
const o = new THREE.Mesh(geo, M(m)); o.name = name; o.castShadow = o.receiveShadow = true; return o;
};
const B = (p, name, m, w, h, d, ...t) => place(mesh(new THREE.BoxGeometry(w, h, d), name, m), p, ...t);
const C = (p, name, m, r, h, ...t) => place(mesh(new THREE.CylinderGeometry(r, r, h, 20), name, m), p, ...t);
const S = (p, name, m, r, ...t) => place(mesh(new THREE.SphereGeometry(r, 16, 12), name, m), p, ...t);
const G = (p, name, ...t) => { const g = new THREE.Group(); g.name = name; return place(g, p, ...t); };
const X = (p, name, x, y, z) => { const o = new THREE.Object3D(); o.name = name; return place(o, p, x, y, z); };
return { THREE, M, B, C, S, G, X };
}
function rig(T, name, D) {
const { G } = T;
const root = G(null, name);
const y0 = D.foot[1], y1 = y0 + D.ll[1], y2 = y1 + D.ul[1], y3 = y2 + D.lt[1], y4 = y3 + D.ut[1];
const P = {};
P.Head = G(root, 'Head', 0, y4 + D.head[1] / 2 + (D.neck || 0), D.headZ || 0);
P.UpperTorso = G(root, 'UpperTorso', 0, y3 + D.ut[1] / 2, 0);
P.LowerTorso = G(root, 'LowerTorso', 0, y2 + D.lt[1] / 2, 0);
for (const [S, side] of [['Left', -1], ['Right', 1]]) {
const a = D.armA, dx = side * Math.sin(a), dy = -Math.cos(a);
const jx = side * (D.ut[0] / 2 + D.ua[0] / 2), jy = y4 - 0.05;
const at = (t) => [jx + dx * t, jy + dy * t, 0, 0, 0, side * a];
P[S + 'UpperArm'] = G(root, S + 'UpperArm', ...at(D.ua[1] / 2));
P[S + 'LowerArm'] = G(root, S + 'LowerArm', ...at(D.ua[1] + D.la[1] / 2));
P[S + 'Hand'] = G(root, S + 'Hand', ...at(D.ua[1] + D.la[1] + D.hand[1] / 2));
}
for (const [S, side] of [['Left', -1], ['Right', 1]]) {
const x = side * D.legX;
P[S + 'UpperLeg'] = G(root, S + 'UpperLeg', x, y1 + D.ul[1] / 2, 0);
P[S + 'LowerLeg'] = G(root, S + 'LowerLeg', x, y0 + D.ll[1] / 2, 0);
P[S + 'Foot'] = G(root, S + 'Foot', x, y0 / 2, -(D.foot[2] - D.ll[2]) / 2);
}
return { root, P };
}
const eyes = (T, g, x, y, z, sw, sh, r) => {
for (const s of [-1, 1]) {
const n = s < 0 ? 'Left' : 'Right';
T.B(g, n + 'EyeSocket', 'Blood', sw, sh, 0.04, s * x, y, z);
T.S(g, n + 'Eye', 'Eye', r, s * x, y, z - 0.01);
}
};
const WALKER_D = {
head: [1.2, 1.2, 1.2], ut: [2, 1.6, 1], lt: [2, 0.4, 1], ua: [1, 1.2, 1], la: [1, 1.2, 1],
hand: [1, 0.35, 1], ul: [1, 1.2, 1], ll: [1, 1.2, 1], foot: [1, 0.35, 1.2], legX: 0.52, armA: 0.28,
};
const N = (s) => (s < 0 ? 'Left' : 'Right');
const GLOW = { Bile: [0x62b81e, 1.15], Core: [0xff3a0a, 2.2], Tumor: [0xff9a28, 2.0], Visor: [0x0e2a3c, 0.55] };
function lit(T, glow = {}) {
const all = { ...GLOW, ...glow };
for (const n in all) { const m = T.M(n); m.emissive.setHex(all[n][0]); m.emissiveIntensity = all[n][1]; }
const v = T.M('Visor'); v.transparent = true; v.opacity = 0.42;
return T;
}
const boil = (T, g, n, x, y, z, r, nx, nz) => {
T.S(g, n + 'Rim', 'Flesh', r * 1.3, x - nx * r * 0.65, y, z - nz * r * 0.65);
T.S(g, n, 'Bile', r, x + nx * r * 0.1, y, z + nz * r * 0.1);
};
const seam = (T, g, n, x, y, z, h, nx, nz, drips = [0.22]) => {
const ry = nx ? Math.PI / 2 : 0;
T.B(g, n, 'Flesh', 0.16, h, 0.03, x, y, z, 0, ry, 0);
T.B(g, n + 'Ooze', 'Bile', 0.06, h * 0.85, 0.03, x + nx * 0.02, y, z + nz * 0.02, 0, ry, 0);
drips.forEach((len, i) => {
const off = (i - (drips.length - 1) / 2) * 0.07;
T.B(g, n + 'Drip' + i, 'Bile', 0.04, len, 0.025, x + nx * 0.025 + (nx ? 0 : off), y - h / 2 - len / 2 + 0.06, z + nz * 0.025 + (nx ? off : 0), 0, ry, 0);
});
};
function Feral(THREE) {
const T = lit(tools(THREE, { Eye: 0xc0140a, Skin: 0x65705c, SkinDark: 0x40473a, Cloth: 0x5c584b }), {}), { B, C, S } = T;
T.M('Eye').emissive.setHex(0x9a0c06); T.M('Eye').emissiveIntensity = 1.4;
const D = {
head: [1.05, 1.15, 1.05], ut: [1.6, 1.6, 0.8], lt: [1.5, 0.4, 0.8], ua: [0.7, 1.35, 0.7],
la: [0.65, 1.35, 0.65], hand: [0.8, 0.45, 0.9], ul: [0.78, 1.25, 0.78], ll: [0.7, 1.25, 0.7],
foot: [0.8, 0.3, 1.1], legX: 0.4, armA: 0.3, headZ: -0.5, neck: -0.32,
};
const { root, P } = rig(T, 'Feral', D);
const h = P.Head;
B(h, 'Skull', 'Skin', 0.92, 0.78, 0.92, 0, 0.14, 0.04);
B(h, 'Crown', 'SkinDark', 0.78, 0.06, 0.8, 0, 0.56, 0.08);
B(h, 'Brow', 'SkinDark', 0.98, 0.15, 0.24, 0, 0.3, -0.38);
eyes(T, h, 0.21, 0.14, -0.44, 0.24, 0.15, 0.065);
B(h, 'Muzzle', 'Skin', 0.78, 0.3, 0.86, 0, -0.16, -0.08);
B(h, 'Jaw', 'SkinDark', 0.72, 0.24, 0.8, 0, -0.46, -0.06);
B(h, 'Mouth', 'Blood', 0.62, 0.24, 0.03, 0, -0.35, -0.525);
B(h, 'UpperGum', 'Flesh', 0.64, 0.06, 0.04, 0, -0.23, -0.535);
B(h, 'LowerGum', 'Flesh', 0.56, 0.05, 0.04, 0, -0.47, -0.535);
for (let i = 0; i < 5; i++) B(h, 'Fang' + i, 'Teeth', 0.075, i % 2 ? 0.12 : 0.16, 0.04, -0.22 + i * 0.11, i % 2 ? -0.29 : -0.31, -0.555);
for (let i = 0; i < 4; i++) B(h, 'LowerTooth' + i, 'Teeth', 0.07, 0.12, 0.04, -0.165 + i * 0.11, -0.41, -0.555);
B(h, 'TornLip', 'Flesh', 0.2, 0.05, 0.04, 0.24, -0.205, -0.545, 0, 0, 0.35);
B(h, 'LipFlap', 'SkinDark', 0.14, 0.12, 0.03, -0.26, -0.52, -0.48, 0, 0, -0.4);
B(h, 'CheekTear', 'Flesh', 0.03, 0.22, 0.42, 0.395, -0.3, -0.18);
B(h, 'Molar0', 'Teeth', 0.03, 0.08, 0.09, 0.41, -0.3, -0.3);
B(h, 'Molar1', 'Teeth', 0.03, 0.08, 0.09, 0.41, -0.3, -0.14);
B(h, 'NoseHole', 'Blood', 0.16, 0.08, 0.03, 0, -0.06, -0.52);
for (const s of [-1, 1]) B(h, N(s) + 'Ear', 'SkinDark', 0.08, 0.24, 0.16, s * 0.49, 0.12, 0.06, 0, 0, -s * 0.25);
B(h, 'BloodDrool', 'Blood', 0.05, 0.2, 0.03, 0.12, -0.6, -0.47);
const u = P.UpperTorso;
B(u, 'Torso', 'Skin', 1.34, 1.5, 0.66, 0, -0.02, 0.02);
B(u, 'Hump', 'SkinDark', 1.2, 0.62, 0.26, 0, 0.44, 0.26);
B(u, 'Shoulders', 'Skin', 1.56, 0.34, 0.6, 0, 0.58, -0.06);
B(u, 'Neck', 'Skin', 0.42, 0.36, 0.42, 0, 0.62, -0.3);
for (const s of [-1, 1]) {
B(u, N(s) + 'NeckCord', 'SkinDark', 0.06, 0.34, 0.05, s * 0.13, 0.62, -0.53);
}
B(u, 'SunkenChest', 'SkinDark', 0.58, 0.4, 0.03, 0.22, 0.14, -0.32);
B(u, 'ChestTear', 'Flesh', 0.36, 0.44, 0.03, -0.38, 0.12, -0.33);
for (let i = 0; i < 3; i++) B(u, 'ChestRib' + i, 'Bone', 0.34, 0.05, 0.03, -0.38, 0.26 - i * 0.13, -0.355);
B(u, 'BackWound', 'Blood', 0.96, 0.9, 0.03, 0, -0.12, 0.36);
for (const s of [-1, 1]) {
B(u, N(s) + 'WoundEdge', 'Flesh', 0.07, 0.9, 0.03, s * 0.5, -0.12, 0.37);
for (let i = 0; i < 4; i++) B(u, N(s) + 'BackRib' + i, 'Bone', 0.36, 0.06, 0.05, s * 0.26, 0.04 - i * 0.16, 0.39, 0, 0, -s * 0.18);
}
for (let i = 0; i < 7; i++) {
const y = 0.66 - i * 0.2, sz = i % 2 ? 0.11 : 0.14;
B(u, 'SpineNub' + i, 'Bone', sz, 0.12, 0.1, 0, y, y > 0.15 ? 0.42 : 0.4);
}
[[-0.46, 0.55], [0, 0.42], [0.46, 0.6]].forEach(([x, hh], i) => B(u, 'ShirtPanel' + i, 'Cloth', 0.46, hh, 0.04, x, -0.17 - hh / 2, -0.33));
for (const s of [-1, 1]) B(u, N(s) + 'ShirtSide', 'Cloth', 0.04, 0.78, 0.6, s * 0.69, -0.36, 0);
B(u, 'ShirtBack', 'Cloth', 1.3, 0.2, 0.04, 0, -0.68, 0.37);
B(u, 'ShirtStrap', 'Cloth', 0.26, 0.05, 0.64, 0.5, 0.77, -0.06);
B(u, 'ShirtBlood', 'Blood', 0.3, 0.22, 0.02, 0.42, -0.4, -0.355);
const l = P.LowerTorso;
B(l, 'Jeans', 'Denim', 1.42, 0.4, 0.76);
B(l, 'Belt', 'Leather', 1.46, 0.1, 0.8, 0, 0.12, 0);
B(l, 'Buckle', 'Steel', 0.18, 0.12, 0.03, 0, 0.12, -0.41);
B(l, 'HipTear', 'Flesh', 0.03, 0.2, 0.3, 0.72, -0.05, 0);
for (const s of [-1, 1]) {
const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
B(ua, 'Arm', 'Skin', 0.5, 1.35, 0.5);
B(ua, 'SleeveStub', 'Cloth', 0.6, 0.34, 0.6, 0, 0.5, 0);
B(ua, 'Sinew', 'SkinDark', 0.07, 0.85, 0.03, 0, -0.18, -0.265);
S(ua, 'Elbow', 'Bone', 0.11, 0, -0.6, 0.22);
B(la, 'Forearm', 'Skin', 0.42, 1.35, 0.42);
B(la, 'Tendon', 'SkinDark', 0.06, 1.1, 0.03, s * 0.08, 0, -0.225);
if (s < 0) {
B(ua, 'Gash', 'Flesh', 0.03, 0.4, 0.28, s * 0.265, -0.15, 0);
B(la, 'WristRag', 'Cloth', 0.48, 0.14, 0.48, 0, -0.55, 0);
B(la, 'RagTail', 'Cloth', 0.1, 0.2, 0.03, s * 0.12, -0.62, -0.25);
} else {
B(la, 'Rip', 'Flesh', 0.03, 0.95, 0.22, s * 0.215, -0.05, 0);
C(la, 'Ulna', 'Bone', 0.05, 0.85, s * 0.235, -0.05, 0);
}
B(hd, 'Palm', 'Skin', 0.46, 0.3, 0.46, 0, 0.06, 0.18);
B(hd, 'Knuckles', 'SkinDark', 0.5, 0.2, 0.18, 0, -0.02, -0.1);
for (let i = -1; i <= 1; i++) {
B(hd, 'Finger' + (i + 1), 'SkinDark', 0.12, 0.12, 0.16, i * 0.16, -0.06, -0.25);
B(hd, 'Claw' + (i + 1), 'Bone', 0.09, 0.09, 0.22, i * 0.16, -0.09, -0.42, -0.25);
B(hd, 'ClawTip' + (i + 1), 'Bone', 0.06, 0.06, 0.15, i * 0.16, -0.16, -0.56, -0.6);
}
}
for (const s of [-1, 1]) {
const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
B(ul, 'Jeans', 'Denim', 0.72, 1.25, 0.72);
if (s < 0) {
B(ul, 'ThighRip', 'Flesh', 0.3, 0.28, 0.03, 0.05, -0.2, -0.37);
B(ul, 'RipFlap', 'Denim', 0.3, 0.16, 0.03, 0.05, -0.42, -0.385, 0.35);
} else B(ul, 'BloodStain', 'Blood', 0.02, 0.42, 0.32, s * 0.365, 0.1, 0);
B(ll, 'JeansTorn', 'Denim', 0.66, 0.55, 0.66, 0, 0.35, 0);
B(ll, 'Shin', 'Skin', 0.44, 0.72, 0.44, 0, -0.27, 0);
B(ll, 'ShinBone', 'Bone', 0.08, 0.5, 0.04, 0, -0.25, -0.24);
[0.22, 0.14, 0.26].forEach((hh, i) => B(ll, 'Shred' + i, 'Denim', 0.14, hh, 0.03, -0.18 + i * 0.2, 0.095 - hh / 2, -0.345));
B(f, 'Foot', 'Skin', 0.56, 0.3, 0.82, 0, 0, 0.08);
B(f, 'Heel', 'SkinDark', 0.44, 0.22, 0.18, 0, -0.04, 0.44);
for (let i = 0; i < 3; i++) {
B(f, 'Toe' + i, 'SkinDark', 0.13, 0.12, 0.22, -0.17 + i * 0.17, -0.09, -0.4);
}
}
return root;
}
function Armoured(THREE) {
const T = lit(tools(THREE, { Eye: 0xa8dcff, Skin: 0x5d6552, SkinDark: 0x3f4537 }), {}), { B, C, S } = T;
T.M('Eye').emissive.setHex(0x4aa8ff); T.M('Eye').emissiveIntensity = 1.3;
const D = {
head: [1.3, 1.3, 1.3], ut: [2.3, 1.65, 1.2], lt: [2.1, 0.45, 1.1], ua: [1.05, 1.25, 1.05],
la: [0.98, 1.25, 0.98], hand: [1.05, 0.4, 1.0], ul: [1.1, 1.15, 1.1], ll: [1.05, 1.2, 1.05],
foot: [1.1, 0.45, 1.4], legX: 0.58, armA: 0.3, neck: -0.08, headZ: -0.06,
};
const { root, P } = rig(T, 'Armoured', D);
const h = P.Head;
B(h, 'Face', 'Skin', 0.92, 0.92, 0.92, 0, -0.1, 0);
B(h, 'FaceRot', 'SkinDark', 0.3, 0.3, 0.03, 0.22, -0.3, -0.47);
B(h, 'CheekWound', 'Flesh', 0.16, 0.16, 0.03, 0.24, -0.3, -0.49);
eyes(T, h, 0.2, -0.05, -0.48, 0.24, 0.14, 0.065);
B(h, 'Nose', 'Blood', 0.1, 0.12, 0.03, 0, -0.17, -0.475);
B(h, 'Mouth', 'Blood', 0.44, 0.14, 0.03, 0, -0.36, -0.475);
B(h, 'TeethRow', 'Teeth', 0.36, 0.06, 0.03, 0, -0.33, -0.49);
B(h, 'SlackJaw', 'SkinDark', 0.8, 0.14, 0.8, 0, -0.5, -0.02);
B(h, 'HelmetShell', 'Armor', 1.22, 0.5, 1.24, 0, 0.36, 0.02);
B(h, 'HelmetDome', 'Armor', 1.02, 0.12, 1.04, 0, 0.66, 0.04);
for (const s of [-1, 1]) {
B(h, 'Helmet' + N(s) + 'EarGuard', 'Armor', 0.1, 0.5, 1.1, s * 0.61, -0.08, 0.06);
B(h, 'Helmet' + N(s) + 'ChinStrap', 'Polymer', 0.05, 0.4, 0.06, s * 0.47, -0.4, -0.1);
}
B(h, 'HelmetBrowBand', 'Armor', 1.24, 0.1, 0.14, 0, 0.12, -0.6);
B(h, 'HelmetVisor', 'Visor', 1.14, 0.66, 0.04, 0, -0.2, -0.64);
B(h, 'HelmetVisorRim', 'Armor', 1.18, 0.05, 0.06, 0, -0.55, -0.64);
B(h, 'HelmetVisorImpact', 'SteelDark', 0.07, 0.07, 0.015, 0.22, -0.05, -0.667);
[[0.3, 0.3], [1.2, 0.16], [2.6, 0.32], [3.4, 0.38], [4.6, 0.3]].forEach(([a, len], i) =>
B(h, 'HelmetVisorCrack' + i, 'Steel', 0.018, len, 0.01, 0.22 + Math.cos(a) * len / 2, -0.05 + Math.sin(a) * len / 2, -0.668, 0, 0, a - Math.PI / 2));
B(h, 'HelmetNeckGuard', 'Kevlar', 1.12, 0.42, 0.08, 0, -0.36, 0.66, -0.2);
B(h, 'HelmetPatch', 'Cloth', 0.4, 0.2, 0.02, 0, 0.36, 0.645);
B(h, 'HelmetGouge', 'SteelDark', 0.02, 0.06, 0.4, 0.615, 0.4, -0.1, 0.3);
const u = P.UpperTorso;
B(u, 'Shirt', 'Kevlar', 2.0, 1.6, 1.0);
B(u, 'Neck', 'Skin', 0.56, 0.3, 0.56, 0, 0.77, -0.06);
B(u, 'NeckRot', 'SkinDark', 0.3, 0.2, 0.03, -0.12, 0.77, -0.35);
B(u, 'NeckBite', 'Flesh', 0.03, 0.2, 0.3, 0.29, 0.77, -0.06);
B(u, 'Collar', 'Kevlar', 0.8, 0.12, 0.72, 0, 0.66, -0.04);
B(u, 'VestBody', 'Polymer', 2.08, 1.2, 1.1, 0, -0.08, 0);
B(u, 'VestFrontPlate', 'Armor', 1.3, 0.95, 0.08, 0, 0.02, -0.59);
B(u, 'VestBackPlate', 'Armor', 1.4, 1.0, 0.08, 0, 0.02, 0.59);
for (const s of [-1, 1]) {
B(u, N(s) + 'VestShoulderStrap', 'Polymer', 0.42, 0.14, 1.12, s * 0.55, 0.56, 0);
B(u, N(s) + 'VestSideStrap', 'Polymer', 0.06, 0.5, 0.9, s * 1.06, -0.15, 0);
B(u, N(s) + 'VestBuckle', 'Steel', 0.03, 0.12, 0.16, s * 1.095, -0.15, -0.22);
}
B(u, 'VestPatchFront', 'Cloth', 0.56, 0.18, 0.02, 0, 0.34, -0.64);
B(u, 'VestPatchBack', 'Cloth', 1.0, 0.28, 0.02, 0, 0.3, 0.64);
for (let i = 0; i < 3; i++) {
B(u, 'Pouch' + i, 'Polymer', 0.3, 0.32, 0.14, -0.42 + i * 0.42, -0.45, -0.66);
}
B(u, 'Radio', 'Polymer', 0.18, 0.3, 0.12, 0.6, 0.12, -0.67);
C(u, 'RadioAntenna', 'SteelDark', 0.025, 0.3, 0.66, 0.42, -0.67);
B(u, 'PlateImpact0', 'SteelDark', 0.08, 0.08, 0.02, -0.42, 0.1, -0.64);
B(u, 'PlateBlood', 'Blood', 0.4, 0.25, 0.015, -0.2, -0.16, -0.637);
B(u, 'NeckBloodDrip', 'Blood', 0.08, 0.45, 0.015, -0.42, 0.33, -0.638);
const l = P.LowerTorso;
B(l, 'Pants', 'Kevlar', 1.96, 0.45, 1.0);
B(l, 'DutyBelt', 'Polymer', 2.08, 0.2, 1.08, 0, 0.08, 0);
B(l, 'BeltBuckle', 'Steel', 0.2, 0.14, 0.03, 0, 0.08, -0.555);
B(l, 'Holster', 'Polymer', 0.14, 0.4, 0.3, 1.1, -0.04, 0.05);
B(l, 'CuffCase', 'Polymer', 0.2, 0.16, 0.12, -0.6, 0.06, -0.58);
C(l, 'Baton', 'Polymer', 0.06, 0.36, -1.08, -0.04, 0.2);
B(l, 'BackPouch', 'Polymer', 0.4, 0.16, 0.1, 0, 0.06, 0.58);
for (const s of [-1, 1]) {
const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
B(ua, 'Sleeve', 'Kevlar', 0.84, 1.25, 0.84);
B(ua, 'ShoulderPad', 'Armor', 1.02, 0.42, 1.02, 0, 0.4, 0);
B(ua, 'ShoulderPadTier', 'Armor', 0.94, 0.22, 0.96, 0, 0.12, 0);
B(ua, 'PadRidge', 'SteelDark', 0.12, 0.06, 0.9, 0, 0.64, 0);
B(ua, 'PadStrap', 'Polymer', 0.88, 0.07, 0.88, 0, -0.08, 0);
B(ua, 'SleevePatch', 'Cloth', 0.02, 0.22, 0.3, s * 0.43, -0.3, 0);
B(la, 'Sleeve', 'Kevlar', 0.8, 1.0, 0.8, 0, 0.125, 0);
B(la, 'RotWrist', 'Skin', 0.7, 0.14, 0.7, 0, -0.44, 0);
B(la, 'WristWound', 'Flesh', 0.22, 0.08, 0.02, 0, -0.44, -0.355);
B(la, 'GloveCuff', 'Glove', 0.86, 0.22, 0.86, 0, -0.55, 0);
B(la, 'ElbowPad', 'Armor', 0.72, 0.42, 0.24, 0, 0.42, 0.42);
B(la, 'ElbowStrap', 'Polymer', 0.84, 0.06, 0.84, 0, 0.3, 0);
B(la, 'ForearmGuard', 'Armor', 0.12, 0.6, 0.5, s * 0.45, -0.05, 0);
B(hd, 'Glove', 'Glove', 0.82, 0.32, 0.8, 0, 0.04, 0.05);
B(hd, 'KnuckleGuard', 'Armor', 0.86, 0.14, 0.24, 0, -0.04, -0.34);
for (let i = 0; i < 4; i++) B(hd, 'Finger' + i, 'Glove', 0.17, 0.18, 0.2, -0.27 + i * 0.18, -0.07, -0.42);
B(hd, 'TornFingertip0', 'Skin', 0.13, 0.1, 0.08, -0.09, -0.08, -0.55);
B(hd, 'TornFingertip1', 'Skin', 0.13, 0.1, 0.08, 0.27, -0.08, -0.55);
B(hd, 'GloveTear', 'Skin', 0.02, 0.18, 0.3, s * 0.415, 0.04, 0.12);
}
{ // handcuff dangling from left wrist
const hd = P.LeftHand, s = -1;
B(hd, 'CuffFront', 'Steel', 0.92, 0.06, 0.05, 0, 0.17, -0.46);
B(hd, 'CuffBack', 'Steel', 0.92, 0.06, 0.05, 0, 0.17, 0.46);
B(hd, 'CuffInner', 'Steel', 0.05, 0.06, 0.92, 0.46, 0.17, 0);
B(hd, 'CuffOuter', 'Steel', 0.05, 0.06, 0.92, -0.46, 0.17, 0);
B(hd, 'CuffLink0', 'Steel', 0.05, 0.13, 0.03, s * 0.5, 0.07, 0);
B(hd, 'CuffLink1', 'Steel', 0.03, 0.13, 0.05, s * 0.5, -0.04, 0);
B(hd, 'LooseCuffTop', 'Steel', 0.05, 0.05, 0.3, s * 0.53, -0.1, 0);
B(hd, 'LooseCuffBottom', 'Steel', 0.05, 0.05, 0.3, s * 0.53, -0.38, 0);
B(hd, 'LooseCuffFront', 'Steel', 0.05, 0.3, 0.05, s * 0.53, -0.24, -0.15);
B(hd, 'LooseCuffBack', 'Steel', 0.05, 0.3, 0.05, s * 0.53, -0.24, 0.15);
}
for (const s of [-1, 1]) {
const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
B(ul, 'Pants', 'Kevlar', 1.02, 1.15, 1.02);
B(ul, 'CargoPocket', 'Polymer', 0.03, 0.38, 0.4, s * 0.52, -0.1, 0);
B(ll, 'Pants', 'Kevlar', 0.94, 1.2, 0.94);
B(ll, 'KneePad', 'Armor', 0.8, 0.42, 0.2, 0, 0.4, -0.54);
B(ll, 'KneeStrap', 'Polymer', 0.98, 0.07, 0.98, 0, 0.4, 0);
B(ll, 'ShinGuard', 'Armor', 0.74, 0.62, 0.14, 0, -0.1, -0.52);
B(ll, 'BootShaft', 'Leather', 1.0, 0.34, 1.0, 0, -0.43, 0);
B(f, 'Boot', 'Leather', 1.04, 0.36, 1.3, 0, 0.045, 0);
B(f, 'ToeCap', 'Polymer', 0.98, 0.22, 0.3, 0, -0.01, -0.53);
B(f, 'Sole', 'Polymer', 1.1, 0.1, 1.38, 0, -0.175, 0);
}
B(P.RightUpperLeg, 'ThighHolster', 'Polymer', 0.14, 0.5, 0.36, 0.58, 0.05, 0);
B(P.RightUpperLeg, 'HolsterStrap', 'Polymer', 1.04, 0.06, 1.04, 0, -0.18, 0);
B(P.LeftUpperLeg, 'PantsRip', 'Flesh', 0.3, 0.25, 0.03, -0.05, -0.25, -0.52);
B(P.LeftFoot, 'BootBlood', 'Blood', 0.3, 0.02, 0.2, 0.15, 0.235, 0.25);
return root;
}
function Bloater(THREE) {
const T = lit(tools(THREE, { Skin: 0x7c8366, SkinDark: 0x585e47, Cloth: 0x857f66, Eye: 0xd8e27a }), {}), { B, C, S } = T;
const D = {
head: [0.85, 0.8, 0.85], ut: [3.2, 2.0, 2.6], lt: [3.0, 0.9, 2.4], ua: [0.62, 1.15, 0.62],
la: [0.58, 1.1, 0.58], hand: [0.68, 0.38, 0.68], ul: [1.15, 0.85, 1.15], ll: [1.0, 0.75, 1.0],
foot: [1.15, 0.35, 1.35], legX: 0.78, armA: 0.5, neck: -0.32, headZ: -0.25,
};
const { root, P } = rig(T, 'Bloater', D);
const h = P.Head;
B(h, 'Skull', 'Skin', 0.74, 0.64, 0.74, 0, 0.06, 0);
B(h, 'Jowls', 'SkinDark', 0.82, 0.26, 0.6, 0, -0.16, -0.08);
B(h, 'Brow', 'SkinDark', 0.7, 0.1, 0.14, 0, 0.2, -0.36);
eyes(T, h, 0.16, 0.1, -0.385, 0.18, 0.1, 0.045);
B(h, 'Nose', 'Blood', 0.08, 0.08, 0.03, 0, -0.02, -0.385);
B(h, 'Mouth', 'Blood', 0.32, 0.12, 0.03, 0, -0.16, -0.395);
for (let i = 0; i < 3; i++) B(h, 'Tooth' + i, 'Teeth', 0.06, 0.06, 0.03, -0.1 + i * 0.11, -0.12, -0.41);
B(h, 'BileDrool0', 'Bile', 0.06, 0.2, 0.03, 0.06, -0.3, -0.4);
B(h, 'BileDrool1', 'Bile', 0.05, 0.12, 0.03, -0.08, -0.27, -0.4);
for (const s of [-1, 1]) B(h, N(s) + 'Ear', 'SkinDark', 0.06, 0.14, 0.1, s * 0.4, 0.05, 0.05);
boil(T, h, 'HeadBoil', 0.37, 0.18, 0.12, 0.1, 1, 0);
const u = P.UpperTorso;
B(u, 'Body', 'Skin', 2.9, 1.9, 2.2, 0, 0, 0.05);
B(u, 'BellyFront', 'Skin', 2.6, 1.45, 0.22, 0, -0.25, -1.15);
B(u, 'BellyDome', 'Skin', 2.0, 1.05, 0.12, 0, -0.3, -1.3);
for (const s of [-1, 1]) {
B(u, N(s) + 'BellySide', 'Skin', 0.14, 1.5, 1.8, s * 1.5, -0.2, -0.05);
B(u, N(s) + 'Shoulder', 'Skin', 0.9, 0.34, 1.5, s * 1.0, 0.92, 0.05);
B(u, N(s) + 'TankSide', 'Cloth', 0.05, 0.5, 2.0, s * 1.475, 0.66, 0.05);
B(u, N(s) + 'TankStrap', 'Cloth', 0.3, 0.05, 1.0, s * 0.7, 1.1, 0.05);
}
B(u, 'BackHump', 'SkinDark', 2.4, 1.2, 0.16, 0, 0.25, 1.22);
B(u, 'NeckRoll', 'Skin', 1.3, 0.32, 1.2, 0, 0.92, -0.15);
B(u, 'NeckFold', 'SkinDark', 1.34, 0.04, 1.24, 0, 0.765, -0.15);
B(u, 'TankFront', 'Cloth', 2.3, 0.42, 0.05, 0, 0.68, -1.06);
B(u, 'TankHemRolled', 'Cloth', 2.3, 0.1, 0.25, 0, 0.52, -1.16);
B(u, 'TankBack', 'Cloth', 2.5, 1.3, 0.05, 0, 0.2, 1.325);
[[-0.7, 0.22], [0.15, 0.14], [0.8, 0.26]].forEach(([x, hh], i) => B(u, 'TankShred' + i, 'Cloth', 0.2, hh, 0.03, x, 0.47 - hh / 2, -1.285));
B(u, 'TankStain', 'Blood', 0.4, 0.2, 0.01, -0.5, 0.72, -1.09);
[[-0.5, -0.12, 0.22], [0.32, -0.62, 0.17], [-0.2, -0.66, 0.13]].forEach(([x, y, r], i) => boil(T, u, 'BoilDome' + i, x, y, -1.36, r, 0, -1));
[[-1.12, -0.3, 0.16], [1.12, 0.05, 0.2], [0.98, -0.72, 0.12]].forEach(([x, y, r], i) => boil(T, u, 'BoilBelly' + i, x, y, -1.26, r, 0, -1));
boil(T, u, 'BoilSideL', -1.57, -0.2, -0.5, 0.18, -1, 0);
boil(T, u, 'BoilSideR', 1.57, 0.12, 0.35, 0.15, 1, 0);
boil(T, u, 'BoilBack', 0.5, -0.7, 1.15, 0.16, 0, 1);
seam(T, u, 'SplitSeamFront', 0.72, -0.22, -1.375, 0.72, 0, -1, [0.26, 0.15]);
seam(T, u, 'SplitSeamSide', 1.585, -0.38, -0.3, 0.6, 1, 0, [0.2]);
B(u, 'Navel', 'Blood', 0.12, 0.1, 0.03, 0.02, -0.3, -1.37);
B(u, 'NavelOoze', 'Bile', 0.04, 0.2, 0.02, 0.02, -0.42, -1.375);
B(u, 'StretchMark1', 'SkinDark', 0.5, 0.035, 0.02, -0.72, -0.74, -1.27, 0, 0, -0.45);
B(u, 'Vein1', 'Vein', 0.03, 0.36, 0.02, -0.3, 0.2, -1.37, 0, 0, -0.7);
const l = P.LowerTorso;
B(l, 'BellyHang', 'Skin', 2.7, 0.8, 2.1, 0, 0.05, 0);
B(l, 'SagFront', 'Skin', 2.4, 0.55, 0.2, 0, 0.12, -1.13);
B(l, 'SagTip', 'Skin', 1.8, 0.35, 0.1, 0, 0.15, -1.28);
B(l, 'UnderFold', 'SkinDark', 2.3, 0.06, 0.24, 0, -0.16, -1.1);
B(l, 'Sweatpants', 'ClothDark', 2.6, 0.42, 1.9, 0, -0.24, 0.05);
B(l, 'Waistband', 'Cloth', 2.64, 0.1, 1.94, 0, -0.06, 0.05);
boil(T, l, 'BoilSag0', -0.6, 0.15, -1.33, 0.15, 0, -1);
boil(T, l, 'BoilSag1', 1.08, 0.2, -1.23, 0.12, 0, -1);
boil(T, l, 'BoilHip', -1.35, 0.1, -0.3, 0.14, -1, 0);
seam(T, l, 'SplitSeamLow', 0.15, 0.14, -1.345, 0.3, 0, -1, [0.2]);
seam(T, l, 'SplitSeamHip', -1.365, 0.08, 0.35, 0.4, -1, 0, [0.18]);
for (const s of [-1, 1]) {
const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
B(ua, 'Arm', 'Skin', 0.44, 1.15, 0.44);
B(ua, 'FatSag', 'Skin', 0.56, 0.42, 0.56, 0, 0.33, 0);
boil(T, ua, 'ArmBoil', s * 0.22, -0.2, 0, 0.09, s, 0);
B(ua, 'Vein', 'Vein', 0.03, 0.6, 0.02, 0, -0.15, -0.225);
B(la, 'Forearm', 'Skin', 0.4, 1.1, 0.4);
B(la, 'Wound', 'Flesh', 0.03, 0.35, 0.22, s * 0.205, -0.1, 0);
B(la, 'WoundOoze', 'Bile', 0.03, 0.26, 0.07, s * 0.22, -0.1, 0);
B(la, 'Vein', 'Vein', 0.03, 0.5, 0.02, 0.05, 0.15, -0.205, 0, 0, 0.2);
B(hd, 'Palm', 'Skin', 0.46, 0.24, 0.46, 0, 0.05, 0.05);
for (let i = 0; i < 4; i++) B(hd, 'Finger' + i, 'SkinDark', 0.09, 0.24, 0.1, -0.15 + i * 0.1, -0.12, -0.15);
B(hd, 'Thumb', 'SkinDark', 0.1, 0.18, 0.1, -s * 0.24, -0.06, -0.05);
}
for (const s of [-1, 1]) {
const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
B(ul, 'Sweatpants', 'ClothDark', 1.1, 0.85, 1.1);
B(ll, 'PantsCuff', 'ClothDark', 0.98, 0.4, 0.98, 0, 0.175, 0);
B(ll, 'Shin', 'Skin', 0.86, 0.38, 0.86, 0, -0.18, 0);
boil(T, ll, 'ShinBoil', s * 0.12, -0.18, -0.43, 0.1, 0, -1);
B(f, 'Shoe', 'Cloth', 1.05, 0.26, 1.25, 0, 0.04, 0);
B(f, 'Sole', 'Polymer', 1.1, 0.09, 1.3, 0, -0.13, 0);
B(f, 'BurstToes', 'Skin', 0.5, 0.14, 0.08, s * 0.15, 0, -0.65);
}
B(P.LeftUpperLeg, 'PantsRip', 'Skin', 0.32, 0.3, 0.03, 0, -0.1, -0.56);
B(P.RightUpperLeg, 'BileStain', 'Bile', 0.25, 0.3, 0.02, 0.15, 0.15, -0.56);
return root;
}
function Boss(THREE) {
const T = lit(tools(THREE, { Skin: 0x77705f, SkinDark: 0x4e463d, Cloth: 0x5b4a33, Eye: 0xffd26a }), {}), { B, C, S } = T;
T.M('Eye').emissive.setHex(0xff8a1a); T.M('Eye').emissiveIntensity = 1.6;
const D = {
head: [2.3, 2.2, 2.3], ut: [5.2, 3.2, 3.4], lt: [3.0, 0.9, 2.0], ua: [1.7, 3.2, 1.7],
la: [1.5, 3.3, 1.5], hand: [1.9, 1.35, 1.7], ul: [1.15, 2.1, 1.15], ll: [0.95, 2.2, 0.95],
foot: [1.4, 0.5, 1.9], legX: 1.0, armA: 0.12, neck: -0.35, headZ: -0.8,
};
const { root, P } = rig(T, 'Boss', D);
const h = P.Head;
B(h, 'Cranium', 'Skin', 1.9, 1.05, 1.8, 0, 0.3, 0.15);
B(h, 'Face', 'Skin', 1.7, 0.65, 1.6, 0, -0.25, -0.1);
B(h, 'Brow', 'SkinDark', 2.1, 0.42, 0.55, 0, 0.25, -0.82);
eyes(T, h, 0.42, -0.06, -0.92, 0.34, 0.2, 0.07);
B(h, 'NoseSlit', 'Blood', 0.2, 0.18, 0.03, 0, -0.3, -0.915);
B(h, 'Jaw', 'SkinDark', 2.2, 0.62, 1.9, 0, -0.79, -0.25);
B(h, 'Chin', 'SkinDark', 1.5, 0.3, 0.18, 0, -0.92, -1.27);
B(h, 'Mouth', 'Blood', 1.7, 0.22, 0.04, 0, -0.56, -1.22);
for (let i = 0; i < 5; i++) B(h, 'LowerTooth' + i, 'Teeth', 0.13, i % 2 ? 0.14 : 0.18, 0.09, -0.5 + i * 0.25, -0.42, -1.16);
for (const s of [-1, 1]) {
B(h, N(s) + 'Tusk', 'Teeth', 0.2, 0.62, 0.2, s * 0.82, -0.2, -1.12, 0, 0, -s * 0.15);
B(h, N(s) + 'UpperFang', 'Teeth', 0.1, 0.22, 0.08, s * 0.32, -0.6, -0.95);
}
B(h, 'TumorBed', 'Flesh', 1.2, 0.08, 1.1, 0, 0.83, 0.5);
S(h, 'WeakSpotGrowth', 'Tumor', 0.5, 0.1, 0.92, 0.45);
S(h, 'WeakSpotLobeA', 'Tumor', 0.34, -0.4, 0.86, 0.72);
S(h, 'WeakSpotLobeB', 'Tumor', 0.3, 0.5, 0.8, 0.85);
S(h, 'WeakSpotLobeC', 'Tumor', 0.24, -0.15, 0.96, 0.05);
B(h, 'SkullShardL', 'Bone', 0.6, 0.1, 0.5, -0.78, 0.88, 0.4, 0, 0, 0.6);
B(h, 'SkullShardR', 'Bone', 0.6, 0.1, 0.5, 0.82, 0.86, 0.55, 0, 0, -0.6);
B(h, 'SkullShardBack', 'Bone', 0.7, 0.1, 0.4, 0.05, 0.8, 1.08, 0.7, 0, 0);
for (const s of [-1, 1]) B(h, N(s) + 'TumorVein', 'Vein', 0.03, 0.5, 0.07, s * 0.955, 0.45, 0.45, 0.5, 0, 0);
B(h, 'HeadScar', 'Flesh', 0.03, 0.08, 0.9, -0.955, 0.3, -0.05);
for (let i = 0; i < 3; i++) B(h, 'HeadStitch' + i, 'Hair', 0.035, 0.22, 0.04, -0.965, 0.3, -0.35 + i * 0.3);
const u = P.UpperTorso;
B(u, 'Back', 'Skin', 4.6, 2.7, 1.7, 0, 0.15, 0.75);
B(u, 'Waist', 'Skin', 3.4, 0.75, 2.1, 0, -1.22, 0.25);
B(u, 'Neck', 'Skin', 1.6, 0.7, 1.5, 0, 1.4, -0.4);
for (const s of [-1, 1]) B(u, N(s) + 'NeckVein', 'Vein', 0.06, 0.55, 0.04, s * 0.5, 1.35, -1.17);
B(u, 'CavityBack', 'Blood', 1.9, 2.1, 0.1, 0, 0.05, -0.15);
B(u, 'CavityFloor', 'Flesh', 1.9, 0.12, 0.85, 0, -1.0, -0.6);
B(u, 'CavityRoof', 'Flesh', 1.9, 0.14, 0.85, 0, 1.1, -0.6);
S(u, 'CoreSac', 'Flesh', 0.55, 0, 0.05, -0.3);
S(u, 'Core', 'Core', 0.48, 0, 0.05, -0.56);
C(u, 'CoreArtery', 'Flesh', 0.13, 0.7, 0, 0.78, -0.5);
for (const s of [-1, 1]) {
const n = N(s);
B(u, n + 'Trap', 'Skin', 1.7, 0.8, 2.0, s * 1.75, 1.15, 0.35);
B(u, n + 'Pec', 'Skin', 1.1, 2.2, 0.9, s * 1.55, 0.05, -0.4);
B(u, n + 'CavityWall', 'Flesh', 0.1, 2.1, 0.85, s * 0.95, 0.05, -0.6);
B(u, n + 'CoreVessel', 'Flesh', 0.5, 0.14, 0.14, s * 0.66, 0.4, -0.55, 0, 0, -s * 0.5);
B(u, n + 'Sternum', 'Bone', 0.22, 2.0, 0.24, s * 1.0, 0.05, -0.95);
B(u, n + 'SkinFlap', 'SkinDark', 0.4, 1.9, 0.06, s * 1.28, 0, -0.88, 0, s * 0.2, 0);
[[0.85, 1.0], [0.43, 1.08], [0.02, 1.05], [-0.4, 0.95], [-0.8, 0.82]].forEach(([y, k], i) => {
const L1 = 1.15 * k, a1 = 1.25, L2 = 0.45 * k, a2 = 0.5;
const ex = s * 1.0 + s * Math.sin(a1) * L1, ez = -0.95 - Math.cos(a1) * L1;
B(u, n + 'Rib' + i, 'Bone', 0.24, 0.24, L1, s * 1.0 + s * Math.sin(a1) * L1 / 2, y, -0.95 - Math.cos(a1) * L1 / 2, 0, -s * a1, 0);
B(u, n + 'RibHook' + i, 'Bone', 0.18, 0.2, L2, ex + s * Math.sin(a2) * L2 / 2, y, ez - Math.cos(a2) * L2 / 2, 0, -s * a2, 0);
});
B(u, n + 'ShoulderSpike0', 'Bone', 0.26, 0.6, 0.26, s * 1.35, 1.85, 0.7, 0.25, 0, -s * 0.3);
B(u, n + 'ShoulderSpike1', 'Bone', 0.22, 0.5, 0.22, s * 2.05, 1.8, 0.2, 0, 0, -s * 0.65);
B(u, n + 'CoatShoulder', 'Cloth', 1.8, 0.2, 2.1, s * 1.75, 1.62, 0.35);
B(u, n + 'CoatLapel', 'Cloth', 0.4, 1.6, 0.06, s * 2.12, 0.3, -0.88);
}
for (let i = 0; i < 3; i++) B(u, 'SpineSpike' + i, 'Bone', 0.28, 0.28, 0.5, 0, 1.1 - i * 0.85, 1.72, -0.6, 0, 0);
B(u, 'CoatBack', 'Cloth', 4.2, 2.2, 0.08, 0, 0.45, 1.64);
[[-1.4, 0.5], [-0.1, 0.75], [1.3, 0.4]].forEach(([x, hh], i) => B(u, 'CoatTail' + i, 'Cloth', 0.7, hh, 0.06, x, -0.65 - hh / 2, 1.64));
B(u, 'CoatCollar', 'Leather', 2.8, 0.45, 0.4, 0, 1.6, 1.25);
B(u, 'PecScar', 'Flesh', 0.07, 1.2, 0.03, 1.8, 0.1, -0.865);
for (let i = 0; i < 3; i++) B(u, 'PecStitch' + i, 'Hair', 0.26, 0.045, 0.02, 1.8, -0.35 + i * 0.45, -0.885);
B(u, 'PecVein0', 'Vein', 0.05, 0.9, 0.03, -1.8, -0.3, -0.865, 0, 0, 0.3);
const l = P.LowerTorso;
B(l, 'Hips', 'Skin', 2.7, 0.9, 1.8);
B(l, 'Trousers', 'Denim', 2.9, 0.55, 1.9, 0, -0.17, 0);
B(l, 'Belt', 'Leather', 2.95, 0.14, 1.95, 0, 0.12, 0);
B(l, 'Buckle', 'Steel', 0.3, 0.2, 0.04, 0, 0.12, -0.99);
B(l, 'LowerSpineSpike', 'Bone', 0.22, 0.22, 0.4, 0, 0.1, 1.05, -0.6, 0, 0);
B(l, 'BellyScar', 'Flesh', 0.8, 0.05, 0.03, 0.3, 0.33, -0.915);
for (const s of [-1, 1]) {
const n = N(s), ua = P[n + 'UpperArm'], la = P[n + 'LowerArm'], hd = P[n + 'Hand'];
B(ua, 'Bicep', 'Skin', 1.5, 3.2, 1.5);
B(ua, 'Deltoid', 'SkinDark', 1.7, 0.9, 1.7, 0, 1.15, 0);
B(ua, 'CoatSleeve', 'Cloth', 1.74, 0.7, 1.74, 0, 0.95, 0);
B(ua, 'ArmSpike', 'Bone', 0.24, 0.55, 0.24, s * 0.82, 1.3, 0, 0, 0, -s * 0.9);
B(ua, 'Vein', 'Vein', 0.06, 1.3, 0.04, s * 0.2, -0.3, -0.77, 0, 0, 0.15);
S(ua, 'ElbowBone', 'Bone', 0.22, 0, -1.45, 0.72);
B(la, 'ForearmUpper', 'Skin', 1.25, 1.7, 1.25, 0, 0.8, 0);
B(la, 'ForearmLower', 'Skin', 1.45, 1.6, 1.45, 0, -0.85, 0);
B(la, 'UlnaSpike', 'Bone', 0.2, 0.2, 0.4, 0, -0.2, 0.82, -0.6, 0, 0);
B(la, 'Vein', 'Vein', 0.07, 1.3, 0.04, s * 0.25, -0.7, -0.745, 0, 0, 0.2);
B(hd, 'Palm', 'Skin', 1.55, 0.85, 1.3, 0, 0.2, 0.1);
B(hd, 'Knuckles', 'SkinDark', 1.75, 0.5, 0.6, 0, -0.3, -0.45);
B(hd, 'KnuckleCallus', 'Flesh', 1.5, 0.05, 0.45, 0, -0.575, -0.45);
for (let i = 0; i < 4; i++) B(hd, 'Claw' + i, 'Bone', 0.16, 0.45, 0.16, -0.63 + i * 0.42, -0.55, -0.8, 0.6);
B(hd, 'Thumb', 'Skin', 0.4, 0.6, 0.45, -s * 0.85, 0, -0.3);
B(hd, 'ThumbClaw', 'Bone', 0.14, 0.35, 0.14, -s * 0.88, -0.4, -0.5, 0.5);
}
{ // left arm scars
const ua = P.LeftUpperArm, la = P.LeftLowerArm;
B(ua, 'ScarSeam', 'Flesh', 0.03, 1.1, 0.12, -0.765, -0.3, 0);
for (let i = 0; i < 3; i++) B(ua, 'ScarStitch' + i, 'Hair', 0.03, 0.06, 0.3, -0.78, -0.7 + i * 0.4, 0);
B(la, 'StitchedFlesh', 'Flesh', 0.07, 1.1, 0.03, 0, -0.6, -0.74);
for (let i = 0; i < 3; i++) B(la, 'FleshStitch' + i, 'Hair', 0.3, 0.045, 0.02, 0, -1.0 + i * 0.4, -0.76);
}
{ // right wrist shackle + chain
const la = P.RightLowerArm, hd = P.RightHand, s = 1;
B(la, 'Shackle', 'SteelDark', 1.58, 0.32, 1.58, 0, -1.35, 0);
B(la, 'ShackleRivet', 'Steel', 0.12, 0.12, 0.04, 0, -1.35, -0.8);
B(la, 'ShackleLug', 'SteelDark', 0.14, 0.3, 0.3, s * 0.86, -1.45, 0);
for (let i = 0; i < 4; i++) B(hd, 'ChainLink' + i, 'Steel', i % 2 ? 0.06 : 0.24, 0.36, i % 2 ? 0.24 : 0.06, s * 1.0, 0.5 - i * 0.28, 0);
B(hd, 'ChainBroken', 'Steel', 0.2, 0.2, 0.06, s * 1.02, -0.62, 0, 0, 0, 0.7);
}
for (const s of [-1, 1]) {
const n = N(s), ul = P[n + 'UpperLeg'], ll = P[n + 'LowerLeg'], f = P[n + 'Foot'];
B(ul, 'Thigh', 'Skin', 0.85, 2.1, 0.85);
B(ul, 'TrouserRag', 'Denim', 1.12, 0.6, 1.12, 0, 0.75, 0);
B(ul, 'Sinew', 'SkinDark', 0.12, 1.2, 0.04, 0, -0.35, -0.44);
S(ul, 'KneeKnob', 'Bone', 0.16, s * 0.42, -0.9, 0);
B(ll, 'Shin', 'Skin', 0.65, 2.2, 0.65);
B(ll, 'KneeMass', 'SkinDark', 0.9, 0.55, 0.9, 0, 0.8, 0);
B(ll, 'KneeFlesh', 'Flesh', 0.55, 0.5, 0.05, 0, 0.82, -0.47);
B(ll, 'Kneecap', 'Bone', 0.4, 0.38, 0.2, 0, 0.84, -0.53);
B(ll, 'Tibia', 'Bone', 0.14, 1.2, 0.06, 0, -0.15, -0.35);
B(ll, 'Wrap0', 'ClothDark', 0.8, 0.18, 0.8, 0, -0.85, 0, 0, 0, 0.1);
B(ll, 'Wrap1', 'ClothDark', 0.78, 0.16, 0.78, 0, -1.02, 0, 0, 0, -0.08);
B(f, 'Foot', 'Skin', 1.15, 0.4, 1.6, 0, -0.05, 0.1);
for (let i = 0; i < 3; i++) B(f, 'FootWrap' + i, 'ClothDark', 1.22, 0.44, 0.24, 0, -0.03, 0.55 - i * 0.45, 0, (i - 1) * 0.1, 0);
for (let i = 0; i < 3; i++) {
B(f, 'Toe' + i, 'SkinDark', 0.32, 0.3, 0.3, -0.4 + i * 0.4, -0.1, -0.78);
B(f, 'ToeClaw' + i, 'Bone', 0.14, 0.12, 0.16, -0.4 + i * 0.4, -0.19, -0.99);
}
}
return root;
}
export { PAL, tools, rig, eyes, WALKER_D };
export const KIT = { Feral, Armoured, Bloater, Boss };
