// Outbreak Models — Vault Cell ELECTRIC element dressing. 1 unit = 1 stud, Y up, forward = -Z.
// Gun space: origin = the gun's Grip marker (same as the gun kits). Weld every group straight onto the gun.
// Geometry: Box / Cylinder (equal radii) / Sphere only (no scaling). Materials named by palette slot.
// Groups: T1/T2/T3 = pieces each tier ADDS (gun space); <Mover>T1-3 = pieces riding a part that moves on its own
// (MagT1-3, CylinderT1-3, PumpT1-3, BarrelsT1-3, RingsT1-3 ...), placed at that part's frame.
// Charge grows from the muzzle back: a stacked Coil/Insul choke, copper winding packs, Volt conduits routed along
// the edges and down the faces, Insul clamps and capacitor nodes with VoltHot caps, arc-contact stud pairs.
// Every gun is built from its spots in vault-dress-anatomy.js (the same spots the ice uses).
import { ANATOMY } from './vault-dress-anatomy.js';

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  // Electric element slots
  Coil: [0xb87333, 0.35, 0.7], Insul: [0x1e1b2e, 0.8, 0], Volt: [0x9a6bff, 0.3, 0], VoltHot: [0xe9dfff, 0.2, 0],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
      if (n === 'Volt') { o.emissive = 0x8a5cff; o.emissiveIntensity = 1.2; }
      if (n === 'VoltHot') { o.emissive = 0xd8c8ff; o.emissiveIntensity = 1.6; }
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

const PI = Math.PI;
const RAKE = -0.26; // grip rake of the gun kits

/* ---------------- charge builders (Box / Cylinder / Sphere) ---------------- */
function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const hash = (s) => [...s].reduce((h, c) => Math.imul(h ^ c.charCodeAt(0), 16777619), 2166136261);


function charge(T) {
  const { THREE, B, C, S } = T;
  const V = (x, y, z) => new THREE.Vector3(x, y, z), UP = V(0, 1, 0);
  const orient = (m, d) => { m.quaternion.setFromUnitVectors(UP, d.clone().normalize()); return m; };
  // Conduit: a cable of tiny Volt boxes from a to b, gently wobbling, resting 'lift' off the surface along 'out'.
  const conduit = (p, name, a, b, out, n, lift, opt = 1, w = 0.009, mat = 'Volt') => {
    const r = rng(hash(name)), A = V(...a), Bv = V(...b), o = V(...out).normalize();
    const dir0 = Bv.clone().sub(A), L0 = dir0.length(), dir = dir0.clone().normalize();
    A.addScaledVector(dir, w / 2); const len = Math.max(0.004, L0 - w);
    const lat = dir.clone().cross(o).normalize(), pts = [];
    for (let i = 0; i <= n; i++) pts.push(A.clone().addScaledVector(dir, len * i / n).addScaledVector(lat, i && i < n ? (r() - 0.5) * w * 0.9 : 0).addScaledVector(o, lift));
    const ms = [];
    for (let i = 0; i < n; i++) {
      const X = pts[i + 1].clone().sub(pts[i]), L = X.length() + w; X.normalize();
      const Z = X.clone().cross(o).normalize(), Y = Z.clone().cross(X);
      const m = B(p, name + (i + 1), mat, L, 0.012, w, 0, 0, 0);
      m.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(X, Y, Z));
      m.position.copy(pts[i]).add(pts[i + 1]).multiplyScalar(0.5);
      m.userData.opt = i ? opt : 0; ms.push(m);
    }
    return { ms, pts };
  };
  // Box on an axis-aligned edge line (cross size wa x wb, length L along the edge).
  const onEdge = (p, name, mat, axis, ca, cb, s, wa, wb, L, tw = 0) => {
    const [w, h, d] = axis === 'z' ? [wa, wb, L] : axis === 'y' ? [wa, L, wb] : [L, wb, wa];
    const [x, y, z] = axis === 'z' ? [ca, cb, s] : axis === 'y' ? [ca, s, cb] : [s, cb, ca];
    const rot = axis === 'z' ? [0, 0, tw] : axis === 'y' ? [0, tw, 0] : [tw, 0, 0];
    return B(p, name, mat, w, h, d, x, y, z, ...rot);
  };
  // Copper winding pack over an edge: 'turns' thin Coil bands crossing the corner, Insul clamps at both ends.
  const winding = (p, name, axis, ca, cb, s0, s1, turns) => {
    const out = [], pitch = (s1 - s0) / (turns + 1);
    out.push(onEdge(p, name + 'ClampA', 'Insul', axis, ca, cb, s0, 0.03, 0.03, 0.012));
    for (let i = 1; i <= turns; i++) { const m = onEdge(p, name + 'Turn' + i, 'Coil', axis, ca, cb, s0 + pitch * i, 0.026, 0.026, 0.008, (i % 2 ? 1 : -1) * 0.12); m.userData.opt = i > 3 ? 1 : 0; out.push(m); }
    const cl = onEdge(p, name + 'ClampB', 'Insul', axis, ca, cb, s1, 0.03, 0.03, 0.012); cl.userData.opt = 1; out.push(cl);
    return out;
  };
  // Ring of short rotated boxes around a bore axis (Z), inner radius rIn stays clear of the bore.
  const ring = (p, name, mat, cx, cy, cz, rIn, n, depth, th, arc = [0, 2 * PI]) => {
    const r = rng(hash(name)), out = [];
    for (let k = 0; k < n; k++) {
      const full = arc[1] - arc[0] >= 2 * PI - 1e-6, span = arc[1] - arc[0];
      const ang = (full ? arc[0] + k / n * span : arc[0] + (k + 0.5) / n * span) + (r() - 0.5) * 0.15, t = th * (0.9 + 0.2 * r());
      const rad = rIn + t / 2, L = span * rad / n * 1.12;
      out.push(B(p, name + (k + 1), mat, L, t, depth, cx + Math.cos(ang) * rad, cy + Math.sin(ang) * rad, cz, 0, 0, ang - PI / 2));
    }
    return out;
  };
  // Capacitor node: Insul can standing on the surface along dir, a VoltHot cap on top.
  const node = (p, name, base, dir, len = 0.024, rad = 0.009) => {
    const d = V(...dir).normalize(), b = V(...base);
    const can = orient(C(p, name + 'Can', 'Insul', rad, len, 0, 0, 0), d); can.position.copy(b).addScaledVector(d, len / 2 - 0.004);
    const cap = orient(C(p, name + 'Cap', 'VoltHot', rad * 0.7, 0.006, 0, 0, 0), d); cap.position.copy(b).addScaledVector(d, len - 0.003);
    return [can, cap];
  };
  // Tesla prongs: an Insul collar, three fanned copper rods, a VoltHot node on the longest tip.
  const prongs = (p, name, base, normal, spec) => {
    const n = V(...normal).normalize(), t1 = UP.clone().cross(n);
    if (t1.lengthSq() < 1e-4) t1.set(1, 0, 0); t1.normalize();
    const t2 = n.clone().cross(t1), b = V(...base), out = [];
    const col = orient(B(p, name + 'Collar', 'Insul', 0.026, 0.014, 0.026, 0, 0, 0), n); col.position.copy(b).addScaledVector(n, 0.007); out.push(col);
    let tip = null;
    spec.forEach(([len, ta, tb, oa, ob], i) => {
      const d = n.clone().addScaledVector(t1, ta).addScaledVector(t2, tb).normalize();
      const s0 = b.clone().addScaledVector(t1, oa).addScaledVector(t2, ob);
      const m = orient(B(p, name + 'Rod' + (i + 1), 'Coil', 0.012, len, 0.012, 0, 0, 0), d); m.rotateY(0.785);
      m.position.copy(s0).addScaledVector(d, len / 2); m.userData.opt = i > 1 ? 1 : 0; out.push(m);
      if (!i) tip = s0.clone().addScaledVector(d, len);
    });
    out.push(S(p, name + 'Node', 'VoltHot', 0.0075, ...tip.toArray()));
    return out;
  };
  // Capacitor bank on a corner/edge: Insul housing, an offset copper band, the Volt core showing at the corner,
  // Insul + copper skirts where it meets the steel.
  const bank = (p, name, c, s, P, sk) => {
    const r = rng(hash(name)), out = [], zi = s.indexOf(0), al = zi >= 0 ? zi : 2;
    const box = (nm, mat, f, bias, shift, lenF, twist, skirt) => {
      const size = [0, 0, 0], pos = [0, 0, 0], j = 0.92 + 0.16 * r();
      for (let i = 0; i < 3; i++) {
        if (s[i] === 0) { size[i] = 2 * P[i] * lenF; pos[i] = c[i]; }
        else if (skirt) { const hs = ((skirt[i] || P[i]) + 0.012) / 2; size[i] = 2 * hs * (i === al ? lenF : 1); pos[i] = c[i] + s[i] * (0.012 - hs); }
        else { size[i] = 2 * P[i] * f * j * (i === al ? lenF : 1); pos[i] = c[i] + s[i] * bias * P[i]; }
        if (i === al) pos[i] += s[i] === 0 ? shift : -s[i] * Math.abs(shift);
      }
      const rot = [0, 0, 0]; rot[al] = twist;
      const m = B(p, name + nm, mat, ...size, ...pos, ...rot); out.push(m); return m;
    };
    box('Housing', 'Insul', 1, 0.15, 0, 1, 0, null);
    box('Core', 'Volt', 0.35, 1.0, 0, 0.6, 0, null);
    box('Band', 'Coil', 0.78, 0.3, 0.55 * P[al], 0.35, 0, null).userData.opt = 1;
    box('Skirt', 'Insul', 1, 0, 0, 1.15, 0, sk);
    box('Skirt2', 'Coil', 1, 0, -0.45 * P[al], 0.5, 0, sk.map(v => v * 0.6)).userData.opt = 2;
    return out;
  };
  // Dangling lead under an underside: Insul plug, Volt lead, Insul end, a hot tip.
  const lead = (p, name, top, size) => {
    const [x, y, z] = top, h = size === 'M' ? 0.03 : 0.022, out = [];
    out.push(B(p, name + 'Plug', 'Insul', 0.018, 0.014, 0.018, x, y - 0.004, z));
    out.push(B(p, name + 'Wire', 'Volt', 0.009, h, 0.009, x, y - 0.01 - h / 2, z));
    const e = B(p, name + 'End', 'Insul', 0.013, 0.012, 0.013, x, y - 0.011 - h, z); e.userData.opt = 1; out.push(e);
    const t = B(p, name + 'Tip', 'VoltHot', 0.006, 0.006, 0.006, x, y - 0.019 - h, z); t.userData.opt = 2; out.push(t);
    return out;
  };
  return { conduit, onEdge, winding, ring, node, prongs, bank, lead };
}

/* ---------------- electric grammar per spot type ---------------- */
const PRONG = { L: [[0.06, 0, 0.1, 0, 0], [0.045, -0.35, 0.3, 0.006, 0.005], [0.036, 0.35, -0.25, -0.006, -0.005]] };
const PROUD = { M: 0.019, L: 0.024 };
const AXI = { x: 0, y: 1, z: 2 };

function electricDress(THREE, gun) {
  const A = ANATOMY[gun], T = tools(THREE), { G, X, B } = T, D = charge(T);
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const root = G(null, 'ElectricDress_' + gun);
  const tiers = [null, G(root, 'T1'), G(root, 'T2'), G(root, 'T3')];
  const movers = A.movers ?? (A.frames.mag ? { Mag: 'mag' } : {}), mg = {};
  for (const [name, fr] of Object.entries(movers)) {
    const d = A.frames[fr];
    mg[name] = [null, ...[1, 2, 3].map(i => G(root, name + 'T' + i, ...(d.p ?? [0, 0, 0]), ...(d.r ?? [0, 0, 0])))];
  }
  const moverOf = (s) => s.on ?? (s.mag ? 'Mag' : null);
  const subs = {};
  const parentOf = (s) => {
    const mv = moverOf(s), base = mv ? mg[mv][s.tier] : tiers[s.tier];
    const f = s.frame && s.frame !== (mv && movers[mv]) ? s.frame : null;
    if (!f) return base;
    const key = (mv ?? '') + s.tier + f;
    if (!subs[key]) { const d = A.frames[f]; subs[key] = G(base, 'On' + f[0].toUpperCase() + f.slice(1), ...(d.p ?? [0, 0, 0]), ...(d.r ?? [0, 0, 0])); }
    return subs[key];
  };
  const frameMat = (name) => {
    const f = name && A.frames[name]; if (!f) return new THREE.Matrix4();
    const m = new THREE.Matrix4().compose(V(...(f.p ?? [0, 0, 0])), new THREE.Quaternion().setFromEuler(new THREE.Euler(...(f.r ?? [0, 0, 0]))), V(1, 1, 1));
    return f.parent ? frameMat(f.parent).multiply(m) : m;
  };
  const edgeInfo = (e) => {
    const d = [0, 1, 2].find(i => Math.abs(e.b[i] - e.a[i]) > 1e-9), ax = 'xyz'[d];
    const [ia, ib] = ax === 'z' ? [0, 1] : ax === 'y' ? [0, 2] : [2, 1];
    return { d, ax, ca: e.a[ia], cb: e.a[ib] };
  };

  // muzzle(s): choke of stacked rings: copper inner, insulator outer, copper lip in front (bore stays clear)
  [].concat(A.muzzle).forEach((m, i, all) => {
    const k = all.length > 1 ? 'ABCD'[i] : '', n = Math.max(4, (m.segs ?? Math.min(8, Math.max(6, Math.round(2 * PI * m.r / 0.03)))) - 2);
    const arc = m.arc ? m.arc.map(a => a * PI / 180) : undefined, p = parentOf(m);
    D.ring(p, 'ChokeCoil' + k, 'Coil', ...m.c, m.r, n, 0.014, 0.013, arc);
    D.ring(p, 'ChokeInsul' + k, 'Insul', m.c[0], m.c[1], m.c[2] + 0.003, m.r + 0.012, n, 0.016, 0.013, arc).forEach((x, j) => { if (j % 2) x.userData.opt = 1; });
    D.ring(p, 'ChokeLip' + k, 'Coil', m.c[0], m.c[1], m.c[2] - 0.009, m.r, n, 0.008, 0.012, arc).forEach(x => x.userData.opt = 2);
  });
  // edges: conduits riding the edge (all tiers), copper winding packs on the long T2/T3 edges, Insul clamps
  for (const e of A.edges) {
    const { d, ax, ca, cb } = edgeInfo(e), p = parentOf(e), segs = e.segs ?? 1, len = Math.abs(e.b[d] - e.a[d]);
    if (segs >= 3 && len >= 0.12) {
      const w0 = e.a[d] + (e.b[d] - e.a[d]) * 0.08, w1 = e.a[d] + (e.b[d] - e.a[d]) * 0.38;
      D.winding(p, 'Winding' + e.id, ax, ca, cb, w0, w1, e.tier === 1 ? 3 : 5);
      const a = [...e.a]; a[d] = w1; D.conduit(p, 'Conduit' + e.id, a, e.b, e.out, 3, 0, 1);
    } else {
      D.conduit(p, 'Conduit' + e.id, e.a, e.b, e.out, Math.max(2, segs), 0, e.tier === 1 ? 2 : 1);
      if (len >= 0.03) {
        const mid = e.a[d] + (e.b[d] - e.a[d]) * 0.5, cl = D.onEdge(p, 'Clamp' + e.id, 'Insul', ax, ca, cb, mid, 0.026, 0.026, 0.012);
        cl.userData.opt = e.tier === 1 ? 1 : 0;
      }
    }
  }
  // faces: an Insul bracket on the edge line with a conduit dropping down the face (routed like a cable)
  for (const f of A.faces) {
    const ni = f.n.findIndex(v => v !== 0), [ui, vi] = ni === 0 ? [2, 1] : ni === 1 ? [0, 2] : [0, 1];
    const p = parentOf(f), ri = AXI[f.along] === ui ? vi : ui, ai = AXI[f.along];
    const a = [...f.p], b = [...f.p]; b[ri] += f.reach * 0.8;
    const lift = 0.004;
    const br = [...f.p]; br[ni] += f.n[ni] * 0.004; br[ri] += Math.sign(f.reach || 1) * Math.min(0.009, Math.max(0, Math.abs(f.reach) / 2 - 0.008));
    const sz = [0, 0, 0]; sz[ni] = 0.016; sz[ai] = 0.024; sz[ri] = 0.016;
    const bk = B(p, 'Bracket' + f.id, 'Insul', ...sz, ...br); bk.userData.opt = f.tier === 1 ? 1 : 0;
    if (Math.abs(f.reach) >= 0.02) {
      const { pts } = D.conduit(p, 'Drop' + f.id, a, b, f.n, 2, lift, 1);
      if (f.span >= 0.045 && Math.abs(f.reach) >= 0.035) {
        const c = [...b]; c[ai] += (f.span * 0.45) * (f.p[ai] >= 0 ? 1 : -1) * (f.n[ni] < 0 ? 1 : -1);
        D.conduit(p, 'Run' + f.id, pts[2].clone().addScaledVector(V(...f.n), -lift).toArray(), c, f.n, 2, lift, 2);
      }
    }
  }
  // corners: capacitor nodes
  for (const c of A.corners ?? []) D.node(parentOf(c), 'Node' + c.id, c.p, c.out);
  // build-ups: capacitor banks with a glowing core
  for (const b of A.buildups) {
    const pr = PROUD[b.size] ?? PROUD.M, P = b.out.map(s => s === 0 ? b.len / 2 : pr);
    if (!b.out.includes(0)) P[2] *= 1.2;
    D.bank(parentOf(b), 'Bank' + b.id, b.p, b.out, P, b.room);
  }
  // clusters: node groups (S/M) or Tesla prongs (L)
  const tips = {};
  for (const c of A.clusters) {
    const p = parentOf(c), dir = V(...c.dir).normalize();
    const near = A.buildups.find(b => b.tier <= c.tier && moverOf(b) === moverOf(c) && (b.frame ?? '') === (c.frame ?? '') &&
      V(...b.p).distanceTo(V(...c.p)) < 0.03 + (b.len ?? 0) / 2);
    const base = V(...c.p).addScaledVector(dir, near ? (PROUD[near.size] ?? PROUD.M) * 0.8 : 0);
    let ms;
    if (c.size === 'L') ms = D.prongs(p, 'Prongs' + c.id, base.toArray(), c.dir, PRONG.L);
    else {
      const n = dir, t1 = new THREE.Vector3(0, 1, 0).cross(n); if (t1.lengthSq() < 1e-4) t1.set(1, 0, 0); t1.normalize();
      const cnt = c.size === 'M' ? 3 : 2; ms = [];
      for (let i = 0; i < cnt; i++) {
        const off = (i - (cnt - 1) / 2) * 0.02, d2 = n.clone().addScaledVector(t1, off * 6);
        const nd = D.node(p, 'Nodes' + c.id + (i + 1), base.clone().addScaledVector(t1, off).toArray(), d2.toArray(), 0.026 - i * 0.004, 0.0095);
        if (i) nd.forEach(x => x.userData.opt = 1);
        ms.push(...nd);
      }
      ms.push(ms[1]);
    }
    tips[c.id] = ms[ms.length - 1];
  }
  // undersides: dangling leads
  for (const u of A.undersides) D.lead(parentOf(u), 'Lead' + u.id, u.p, u.size);

  // arc pairs: two VoltHot contact studs on ONE part, 0.03-0.08 apart; pair k starts at tier k.
  // Preference: a tier-k edge long enough for the gap (len >= gap + 0.02, gap = clamp(0.3 len, 0.03, 0.08)), else an
  // earlier-tier edge, else (tier 1) two studs on the muzzle choke arc, else a tier-k face edge line.
  const arcs = [], used = new Set();
  const gapFor = (len) => Math.min(0.08, Math.max(0.03, 0.3 * len));
  const studPair = (k, p, q0, q1, out, axis, cross) => {
    const o = V(...out).normalize(), pts = [];
    [q0, q1].forEach((q, j) => {
      if (axis) D.onEdge(p, 'Stud' + k + 'ABC'[j], 'VoltHot', axis, cross[0], cross[1], q[AXI[axis]], 0.014, 0.014, 0.012);
      else B(p, 'Stud' + k + 'ABC'[j], 'VoltHot', 0.012, 0.012, 0.012, ...V(...q).addScaledVector(o, 0.004).toArray());
      pts.push([p, V(...q).addScaledVector(o, 0.009)]);
    });
    arcs.push({ k, pts });
  };
  for (const k of [1, 2, 3]) {
    const fits = (e) => { const { d } = edgeInfo(e), len = Math.abs(e.b[d] - e.a[d]); return len >= gapFor(len) + 0.02 && !used.has(e); };
    const cands = A.edges.filter(e => e.tier === k && fits(e)).concat(A.edges.filter(e => e.tier < k && fits(e)));
    const e = cands.find(x => x.side === 'L') ?? cands[0];
    if (e) {
      used.add(e);
      const { d, ax, ca, cb } = edgeInfo(e), p = parentOf({ ...e, tier: k }), span = e.b[d] - e.a[d], len = Math.abs(span);
      const gap = Math.sign(span) * gapFor(len), s0 = e.a[d] + span / 2 - gap / 2;
      const q0 = [...e.a], q1 = [...e.a]; q0[d] = s0; q1[d] = s0 + gap;
      studPair(k, p, q0, q1, e.out, ax, [ca, cb]);
      continue;
    }
    const mz = k === 1 ? [].concat(A.muzzle)[0] : null;
    if (mz) {
      const p = parentOf(mz), r0 = mz.r + 0.026, gap = 0.04, dA = gap / r0;
      const base = mz.arc ? ((mz.arc[0] + mz.arc[1]) / 2) * PI / 180 : PI / 2;
      const q = (t) => [mz.c[0] + Math.cos(t) * r0, mz.c[1] + Math.sin(t) * r0, mz.c[2] + 0.003];
      studPair(k, p, q(base - dA / 2), q(base + dA / 2), [0, 0, -1]);
      continue;
    }
    // two corners on the same part, 0.03-0.08 apart (e.g. the Nova's rings)
    const cs = (A.corners ?? []).filter(c => c.tier <= k);
    let pair = null;
    for (let i = 0; i < cs.length && !pair; i++) for (let j = i + 1; j < cs.length && !pair; j++) {
      const c0 = cs[i], c1 = cs[j];
      if (moverOf(c0) !== moverOf(c1) || (c0.frame ?? '') !== (c1.frame ?? '')) continue;
      const dd = V(...c0.p).distanceTo(V(...c1.p)); if (dd >= 0.03 && dd <= 0.08) pair = [c0, c1];
    }
    if (pair) {
      const p = parentOf({ ...pair[0], tier: k }), [q0, q1] = pair.map(c => V(...c.p).addScaledVector(V(...c.out).normalize(), 0.012).toArray());
      studPair(k, p, q0, q1, pair[0].out);
      continue;
    }
    const f = A.faces.find(x => x.tier === k && x.span >= 0.05) ?? A.faces.find(x => x.tier <= k && x.span >= 0.05);
    if (f) {
      const ai = AXI[f.along], ni = f.n.findIndex(v => v !== 0), p = parentOf({ ...f, tier: k }), gap = gapFor(f.span);
      const q0 = [...f.p], q1 = [...f.p]; q0[ai] -= gap / 2; q1[ai] += gap / 2;
      const ri = [0, 1, 2].find(i => i !== ai && i !== ni); q0[ri] += Math.sign(f.reach || 1) * 0.01; q1[ri] = q0[ri];
      studPair(k, p, q0, q1, f.n);
    }
  }

  // budget: trim optional pieces (highest opt first, last made first) so each tier stays within the ice budgets
  const small = A.length[1] - A.length[0] < 1.0, bud = small ? [20, 45, 80] : [30, 60, 100];
  [1, 2, 3].forEach(i => {
    const ms = []; tiers[i].traverse(o => { if (o.isMesh) ms.push(o); });
    const cand = ms.filter(m => m.userData.opt).sort((a, b) => b.userData.opt - a.userData.opt || ms.indexOf(b) - ms.indexOf(a));
    for (let k = ms.length - bud[i - 1], j = 0; k > 0 && j < cand.length; k--, j++) cand[j].removeFromParent();
  });
  root.traverse(o => { if (o.isMesh) delete o.userData.opt; });

  // markers (gun space, at the root): ArcA1/ArcB1 .. ArcA3/ArcB3, Spark1-3
  root.updateMatrixWorld(true);
  const mk = (name, tier, v) => { if (!v) return; const o = X(root, name, v.x, v.y, v.z); o.userData.tier = tier; };
  const mpt = (m) => !m ? null : m.at ? (tips[m.at] && tips[m.at].parent ? tips[m.at].getWorldPosition(V()) : null) : V(...m.p).applyMatrix4(frameMat(m.frame));
  for (const a of arcs) { mk('ArcA' + a.k, a.k, a.pts[0][0].localToWorld(a.pts[0][1].clone())); mk('ArcB' + a.k, a.k, a.pts[1][0].localToWorld(a.pts[1][1].clone())); }
  root.userData.arcParts = Object.fromEntries(arcs.map(a => ['Arc' + a.k, a.pts[0][0] === a.pts[1][0]]));
  mk('Spark1', 1, mpt(A.markers.Glint1)); mk('Spark2', 2, mpt(A.markers.Glint2)); mk('Spark3', 3, mpt(A.markers.Glint3));
  return root;
}

// One ElectricDress_<Gun> per ANATOMY entry: a gun added to the anatomy is dressed automatically.
export const KIT = Object.fromEntries(Object.keys(ANATOMY).map(g => ['ElectricDress_' + g, (THREE) => electricDress(THREE, g)]));
