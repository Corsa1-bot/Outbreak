// Outbreak Models — Vault Cell FIRE element dressing. 1 unit = 1 stud, Y up, forward = -Z.
// Gun space: origin = the gun's Grip marker (same as the gun kits). Weld every group straight onto the gun.
// Geometry: Box / Cylinder (equal radii) / Sphere only (no scaling). Materials named by palette slot.
// Groups: T1/T2/T3 = pieces each tier ADDS (gun space); <Mover>T1-3 = pieces riding a part that moves on its own
// (MagT1-3, CylinderT1-3, PumpT1-3, BarrelsT1-3, RingsT1-3 ...), placed at that part's frame.
// Heat starts at the muzzle (tempered Gold -> Temper bands) and spreads back as flaking Char crust with thin
// molten Ember seams, Heat cores at the hottest junctions, blisters at the front, vents where flames lick out.
// Every gun is built from its spots in vault-dress-anatomy.js (the same spots the ice uses).
import { ANATOMY } from './vault-dress-anatomy.js';

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  // Fire element slots
  Char: [0x241c18, 0.95, 0], Ember: [0xff6a1a, 0.4, 0], Heat: [0xffc25a, 0.3, 0], Temper: [0x3b4a8a, 0.35, 0.6], Gold: [0xc8a24a, 0.35, 0.6],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
      if (n === 'Ember') { o.emissive = 0xff5a10; o.emissiveIntensity = 1.2; }
      if (n === 'Heat') { o.emissive = 0xffb040; o.emissiveIntensity = 1.5; }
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

/* ---------------- fire builders (Box / Sphere) ---------------- */
function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const hash = (s) => [...s].reduce((h, c) => Math.imul(h ^ c.charCodeAt(0), 16777619), 2166136261);


function burn(T) {
  const { THREE, B, S } = T;
  const V = (x, y, z) => new THREE.Vector3(x, y, z), UP = V(0, 1, 0);
  // Crust bead hugging a straight edge (same convention as the ice rime): thick at s0, thinner at s1.
  const edge = (p, name, mat, axis, a, b, sa, sb, s0, s1, n, th0, th1, opt = 0) => {
    const r = rng(hash(name)), span = s1 - s0, out = [];
    for (let i = 0; i < n; i++) {
      const t = n === 1 ? 0 : i / (n - 1);
      const th = (th0 + (th1 - th0) * t) * (0.85 + 0.3 * r());
      const lo = Math.min(s0, s1), hi = Math.max(s0, s1);
      const L = Math.min(hi - lo, Math.abs(span) / n * (1.35 + 0.4 * r()));
      let sc = s0 + span * (i + 0.5) / n + span / n * (r() - 0.5) * 0.4;
      sc = Math.min(hi - L / 2, Math.max(lo + L / 2, sc));
      const wa = th * (1.5 + 0.9 * r()), wb = th * (1.5 + 0.9 * r());
      const ca = a + sa * th * (r() - 0.4) * 0.5, cb = b + sb * th * (r() - 0.4) * 0.5;
      const tw = (r() - 0.5) * 0.2;
      const [w, h, d] = axis === 'z' ? [wa, wb, L] : axis === 'y' ? [wa, L, wb] : [L, wb, wa];
      const [x, y, z] = axis === 'z' ? [ca, cb, sc] : axis === 'y' ? [ca, sc, cb] : [sc, cb, ca];
      const rot = axis === 'z' ? [0, 0, tw] : axis === 'y' ? [0, tw, 0] : [tw, 0, 0];
      const m = B(p, name + (n > 1 ? i + 1 : ''), mat, w, h, d, x, y, z, ...rot); m.userData.opt = i ? opt : 0; out.push(m);
    }
    return out;
  };
  // Flaking crust tongue off an edge over a face: 2-4 overlapping offset boxes of different reach (ragged outline).
  const TONG = [[1, 0.45, -0.22, 1], [0.55, 0.7, 0.12, 1.2], [0.8, 0.35, 0.32, 0.95], [0.4, 0.55, -0.05, 1.35]];
  const tongue = (p, name, mat, nAxis, sign, plane, u0, v0, su, sv, n, th, along = 'u') => {
    const r = rng(hash(name)), out = [], W = along === 'u' ? su : sv, R = along === 'u' ? sv : su;
    for (let k = 0; k < n; k++) {
      const [fr, fw, fs, ft] = TONG[k % 4];
      const reach = R * fr * (0.85 + 0.3 * r()), width = Math.max(0.012, W * fw * (0.85 + 0.3 * r()));
      const slide = W * fs + (r() - 0.5) * W * 0.15, t = Math.max(0.013, th * ft * (0.9 + 0.2 * r()));
      const L = Math.abs(reach) + 0.004, mid = reach / 2 - Math.sign(reach) * 0.002;
      let wu, wv, cu, cv;
      if (along === 'u') { wu = width; wv = L; cu = u0 + slide; cv = v0 + mid; } else { wv = width; wu = L; cv = v0 + slide; cu = u0 + mid; }
      const cn = plane + sign * (t / 2 - 0.002), tw = (r() - 0.5) * 0.25;
      let args;
      if (nAxis === 'x') args = [t, wv, wu, cn, cv, cu, tw, 0, 0];
      else if (nAxis === 'y') args = [wu, t, wv, cu, cn, cv, 0, tw, 0];
      else args = [wu, wv, t, cu, cv, cn, 0, 0, tw];
      const m = B(p, name + (k + 1), mat, ...args); m.userData.opt = k > 1 ? 1 : 0; out.push(m);
    }
    return out;
  };
  // Molten seam: zig-zag chain of tiny Ember boxes from a to b, riding 'lift' above the surface along 'out'.
  const seam = (p, name, a, b, out, n, lift, opt = 2, w = 0.008, mat = 'Ember') => {
    const r = rng(hash(name)), A = V(...a), Bv = V(...b), o = V(...out).normalize();
    const dir = Bv.clone().sub(A), len = dir.length(); dir.normalize();
    const lat = dir.clone().cross(o).normalize(), pts = [];
    for (let i = 0; i <= n; i++) pts.push(A.clone().addScaledVector(dir, len * i / n).addScaledVector(lat, (i % 2 ? 1 : -1) * w * (0.6 + 0.8 * r())).addScaledVector(o, lift));
    const ms = [];
    for (let i = 0; i < n; i++) {
      const X = pts[i + 1].clone().sub(pts[i]), L = X.length() + w; X.normalize();
      const Z = X.clone().cross(o).normalize(), Y = Z.clone().cross(X);
      const m = B(p, name + (i + 1), mat, L, 0.012, w, 0, 0, 0);
      m.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(X, Y, Z));
      m.position.copy(pts[i]).add(pts[i + 1]).multiplyScalar(0.5);
      m.userData.opt = i ? opt : Math.max(0, opt - 1); ms.push(m);
    }
    return { ms, pts };
  };
  // Blisters: domes of steel bubbled by the heat (spheres sunk ~60%), an Ember one glowing between them.
  const blisters = (p, name, base, normal, count, rMax) => {
    const r = rng(hash(name)), n = V(...normal).normalize(), t1 = UP.clone().cross(n);
    if (t1.lengthSq() < 1e-4) t1.set(1, 0, 0); t1.normalize();
    const t2 = n.clone().cross(t1), out = [];
    for (let i = 0; i < count; i++) {
      const last = i === count - 1, rad = last ? Math.max(0.0065, rMax * 0.45) : rMax * (0.55 + 0.45 * r());
      const ang = i / count * 2 * PI + r(), off = last ? 0 : rMax * (0.8 + 0.5 * r());
      const c = V(...base).addScaledVector(t1, Math.cos(ang) * off).addScaledVector(t2, Math.sin(ang) * off).addScaledVector(n, last ? rad * 0.6 : rad * 0.35);
      const m = S(p, name + (i + 1), last ? 'Ember' : 'Char', rad, c.x, c.y, c.z); m.userData.opt = i > 1 && !last ? 1 : 0; out.push(m);
    }
    return out;
  };
  // Flakes: short char shards lifting off a corner, one Ember sliver (cluster grammar of the ice, scorched).
  const shard = (p, name, mat, w, len, base, dir, spin) => {
    const d = V(...dir).normalize(), m = B(p, name, mat, w, len, w * 0.7);
    m.quaternion.setFromUnitVectors(UP, d); m.rotateY(spin);
    m.position.set(...base).addScaledVector(d, len / 2 - w * 0.9);
    return m;
  };
  const tipOf = (m) => m.geometry.type === 'SphereGeometry' ? m.position.clone()
    : V(0, m.geometry.parameters.height / 2, 0).applyQuaternion(m.quaternion).add(m.position);
  const flakes = (p, name, base, normal, specs) => {
    const n = V(...normal).normalize(), t1 = UP.clone().cross(n);
    if (t1.lengthSq() < 1e-4) t1.set(1, 0, 0); t1.normalize();
    const t2 = n.clone().cross(t1);
    return specs.map(([len, w, ta, tb, oa, ob, mat], i) => {
      const d = n.clone().addScaledVector(t1, ta).addScaledVector(t2, tb), b = V(...base).addScaledVector(t1, oa).addScaledVector(t2, ob);
      const m = shard(p, name + (i + 1), mat, w, len, b.toArray(), d.toArray(), 0.4 + i * 0.6); m.userData.opt = i > 2 && mat !== 'Ember' ? 1 : 0; return m;
    });
  };
  // Heat-tempered band ring around a bore (Gold inside, Temper stepping out behind it).
  const ring = (p, name, mat, cx, cy, cz, rIn, n, depth, th, arc = [0, 2 * PI]) => {
    const r = rng(hash(name)), out = [];
    for (let k = 0; k < n; k++) {
      const full = arc[1] - arc[0] >= 2 * PI - 1e-6, span = arc[1] - arc[0];
      const ang = (full ? arc[0] + k / n * span : arc[0] + (k + 0.5) / n * span) + (r() - 0.5) * 0.3, t = th * (0.75 + 0.5 * r());
      const rad = rIn + t / 2, L = span * rad / n * (1.05 + 0.3 * r());
      out.push(B(p, name + (k + 1), mat, L, t, depth * (0.8 + 0.4 * r()), cx + Math.cos(ang) * rad, cy + Math.sin(ang) * rad, cz, 0, 0, ang - PI / 2));
    }
    return out;
  };
  // Heat vent: char plate under a hot underside, two tempered fins, a glowing slot between them.
  const vent = (p, name, top) => {
    const [x, y, z] = top, out = [];
    out.push(B(p, name + 'Plate', 'Char', 0.046, 0.014, 0.05, x, y - 0.005, z));
    for (const s of [-1, 1]) out.push(B(p, name + 'Fin' + (s < 0 ? 'L' : 'R'), 'Temper', 0.012, 0.018, 0.042, x + s * 0.014, y - 0.02, z));
    out.push(B(p, name + 'Slot', 'Ember', 0.008, 0.012, 0.036, x, y - 0.016, z));
    return out;
  };
  // Slag drip: char drop with a molten tip.
  const drip = (p, name, top, size) => {
    const r = rng(hash(name)), [x, y, z] = top, h = size === 'M' ? 0.02 : 0.014;
    const a = B(p, name + '1', 'Char', 0.016, h, 0.015, x, y - h / 2 + 0.003, z, 0, 0.5, (r() - 0.5) * 0.2);
    const b = B(p, name + '2', 'Ember', 0.009, 0.012, 0.009, x + (r() - 0.5) * 0.004, y - h + 0.001, z, 0, 0.8, 0); b.userData.opt = 1;
    return [a, b];
  };
  // Scorched build-up on a corner/edge: char shell + offset flake shell, a molten core breaking through at the
  // corner, tempered (Temper / Gold) skirts where the heat meets clean steel.
  const buildup = (p, name, c, s, P, sk) => {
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
    box('Shell', 'Char', 1, 0.15, 0, 1, 0, null);
    box('Core', 'Ember', 0.35, 1.0, 0, 0.6, 0, null);
    box('Shell2', 'Char', 0.78, 0.3, 0.55 * P[al], 0.7, 0.12, null).userData.opt = 1;
    box('Skirt', 'Temper', 1, 0, 0, 1.15, 0, sk);
    box('Skirt2', 'Gold', 1, 0, -0.45 * P[al], 0.6, -0.08, sk.map(v => v * 0.6)).userData.opt = 2;
    return out;
  };
  return { edge, tongue, seam, blisters, flakes, tipOf, ring, vent, drip, buildup };
}

/* ---------------- fire grammar per spot type ---------------- */
const FLAKE = [[0.045, 0.014, 0, 0.1, 0, 0, 'Char'], [0.036, 0.013, -0.35, 0.3, 0.004, 0.006, 'Char'], [0.03, 0.013, 0.35, -0.2, -0.004, -0.006, 'Temper'],
  [0.024, 0.012, -0.15, -0.45, 0.002, -0.01, 'Char'], [0.02, 0.008, 0.15, 0.55, 0.003, 0.004, 'Ember']];
const PROUD = { M: 0.019, L: 0.024 };
const TH = { edge: [0.012, 0.01], tongue: 0.013 };
const tongueCount = (span) => span < 0.035 ? 2 : span < 0.058 ? 3 : 4;
const AXI = { x: 0, y: 1, z: 2 };

function fireDress(THREE, gun) {
  const A = ANATOMY[gun], T = tools(THREE), { G, X, B, S } = T, D = burn(T);
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const root = G(null, 'FireDress_' + gun);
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
  const hot = []; // [parent, local point] where Flame markers may go

  // muzzle(s): Gold band at the crown, Temper stepping out behind, blisters on the hot face
  [].concat(A.muzzle).forEach((m, i, all) => {
    const k = all.length > 1 ? 'ABCD'[i] : '', n = Math.max(4, (m.segs ?? Math.min(8, Math.max(6, Math.round(2 * PI * m.r / 0.03)))) - 2);
    const arc = m.arc ? m.arc.map(a => a * PI / 180) : undefined, p = parentOf(m);
    D.ring(p, 'TemperBand' + k, 'Gold', ...m.c, m.r, n, 0.016, 0.014, arc);
    D.ring(p, 'TemperBandOut' + k, 'Temper', m.c[0], m.c[1], m.c[2] + 0.004, m.r + 0.011, n, 0.012, 0.013, arc).forEach((x, j) => { if (j % 2) x.userData.opt = 2; });
    hot.push([p, V(m.c[0], m.c[1] + m.r + 0.02, m.c[2])]);
  });
  // edges: T1 = heat-tempered beads (Temper + Gold step); T2/T3 = char crust with a molten seam through it
  const seamStarts = [];
  for (const e of A.edges) {
    const d = [0, 1, 2].find(i => Math.abs(e.b[i] - e.a[i]) > 1e-9), ax = 'xyz'[d];
    const [ia, ib] = ax === 'z' ? [0, 1] : ax === 'y' ? [0, 2] : [2, 1], p = parentOf(e), segs = e.segs ?? 1;
    const args = [ax, e.a[ia], e.a[ib], e.out[ia], e.out[ib], e.a[d], e.b[d]];
    if (e.tier === 1 && !moverOf(e)) {
      D.edge(p, 'Tempered' + e.id, 'Temper', ...args, segs, ...TH.edge);
      const sh = [...args]; sh[6] = e.a[d] + (e.b[d] - e.a[d]) * 0.45;
      D.edge(p, 'Straw' + e.id, 'Gold', ...sh, 1, 0.0135, 0.0135).forEach(m => m.userData.opt = 2);
      hot.push([p, V(...e.a)]);
      continue;
    }
    D.edge(p, 'Char' + e.id, 'Char', ...args, segs, ...TH.edge, 1);
    if (segs >= 2) {
      const o = V(...e.out).normalize(), mx = Math.max(...e.out.map(Math.abs)) || 1, lift = TH.edge[0] * 1.05 / mx;
      const end = V(...e.a).lerp(V(...e.b), segs >= 3 ? 0.7 : 0.5);
      const { pts } = D.seam(p, 'Seam' + e.id, e.a, end.toArray(), e.out, segs >= 3 ? 3 : 2, lift - 0.002);
      seamStarts.push([p, pts[0], e.tier]);
      if (segs >= 3) {
        const hc = S(p, 'HeatCore' + e.id, 'Heat', 0.0065, ...pts[0].toArray()); hc.userData.opt = 2;
        if (e.tier === 3) { const mid = pts[2], br = mid.clone().addScaledVector(o.clone().cross(V(...e.b).sub(V(...e.a)).normalize()), 0.02);
          D.seam(p, 'Branch' + e.id, mid.toArray(), br.toArray(), e.out, 1, 0, 3); }
      }
    }
  }
  // faces: T1 = tempered tint creeping in; T2/T3 = flaking char with a crack running down it
  for (const f of A.faces) {
    const ni = f.n.findIndex(v => v !== 0), [ui, vi] = ni === 0 ? [2, 1] : ni === 1 ? [0, 2] : [0, 1];
    const along = AXI[f.along] === ui ? 'u' : 'v', [su, sv] = along === 'u' ? [f.span, f.reach] : [f.reach, f.span];
    const p = parentOf(f), n = Math.max(2, tongueCount(f.span) - 1), t1 = f.tier === 1 && !moverOf(f);
    D.tongue(p, (t1 ? 'Tint' : 'Scorch') + f.id, t1 ? 'Temper' : 'Char', 'xyz'[ni], f.n[ni], f.p[ni], f.p[ui], f.p[vi], su, sv, n, TH.tongue, along);
    if (!t1 && f.span >= 0.045 && Math.abs(f.reach) >= 0.03) {
      const a = [...f.p], b = [...f.p], ri = along === 'u' ? vi : ui;
      b[ri] += f.reach * 0.75; a[ni] = b[ni] = f.p[ni];
      D.seam(p, 'Crack' + f.id, a, b, f.n, 2, 0.017, 2);
    }
  }
  // corners: char knot + molten sliver
  for (const c of A.corners ?? []) {
    const r = rng(hash('Knot' + c.id)), p = parentOf(c);
    const size = [0, 1, 2].map(i => c.out[i] ? 0.015 : 0.016 + 0.008 * r());
    B(p, 'Knot' + c.id, 'Char', ...size, ...c.p.map((v, i) => v + c.out[i] * 0.005), (r() - 0.5) * 0.2, 0, (r() - 0.5) * 0.2);
    const sl = B(p, 'KnotEmber' + c.id, 'Ember', ...size.map(v => v * 0.45), ...c.p.map((v, i) => v + c.out[i] * 0.012), 0, 0.6, 0); sl.userData.opt = 2;
  }
  // build-ups: scorched slabs with a molten core breaking out
  for (const b of A.buildups) {
    const pr = PROUD[b.size] ?? PROUD.M, P = b.out.map(s => s === 0 ? b.len / 2 : pr);
    if (!b.out.includes(0)) P[2] *= 1.2;
    D.buildup(parentOf(b), 'Scorch' + b.id, b.p, b.out, P, b.room);
  }
  // clusters: blisters (S/M, the hot front) or lifting char flakes (L)
  const tips = {};
  for (const c of A.clusters) {
    const p = parentOf(c), dir = V(...c.dir).normalize();
    const near = A.buildups.find(b => b.tier <= c.tier && moverOf(b) === moverOf(c) && (b.frame ?? '') === (c.frame ?? '') &&
      V(...b.p).distanceTo(V(...c.p)) < 0.03 + (b.len ?? 0) / 2);
    const base = V(...c.p).addScaledVector(dir, near ? (PROUD[near.size] ?? PROUD.M) * 0.8 : 0).toArray();
    const ms = c.size === 'L' ? D.flakes(p, 'Flake' + c.id, base, c.dir, FLAKE)
      : D.blisters(p, 'Blister' + c.id, base, c.dir, c.size === 'M' ? 4 : 3, c.size === 'M' ? 0.014 : 0.011);
    tips[c.id] = ms[ms.length - 1];
  }
  // undersides: the first hot ones (T2+, front first) become heat vents, the rest slag drips
  const vents = A.undersides.filter(u => u.tier >= 2 && !moverOf(u)).sort((a, b) => a.p[2] - b.p[2]).slice(0, 3).map(u => u.id);
  const ventPts = [];
  for (const u of A.undersides) {
    const p = parentOf(u);
    if (vents.includes(u.id)) { D.vent(p, 'Vent' + u.id, u.p); ventPts.push([p, V(u.p[0], u.p[1] - 0.03, u.p[2]), u.tier]); }
    else D.drip(p, 'Slag' + u.id, u.p, u.size);
  }
  // budget: trim optional pieces (highest opt first, last made first) so each tier stays within the ice budgets
  const small = A.length[1] - A.length[0] < 1.0, bud = small ? [20, 45, 80] : [30, 60, 100];
  [1, 2, 3].forEach(i => {
    const ms = []; tiers[i].traverse(o => { if (o.isMesh) ms.push(o); });
    const cand = ms.filter(m => m.userData.opt).sort((a, b) => b.userData.opt - a.userData.opt || ms.indexOf(b) - ms.indexOf(a));
    for (let k = ms.length - bud[i - 1], j = 0; k > 0 && j < cand.length; k--, j++) cand[j].removeFromParent();
  });
  root.traverse(o => { if (o.isMesh) delete o.userData.opt; });

  // markers (gun space, at the root): Flame1-4, Ember1-3, Smoke1-2
  root.updateMatrixWorld(true);
  const W = ([p, v]) => p.localToWorld(v.clone());
  const mk = (name, tier, v) => { if (!v) return; const o = X(root, name, v.x, v.y, v.z); o.userData.tier = tier; };
  const mpt = (m) => !m ? null : m.at ? (tips[m.at] && tips[m.at].parent ? D.tipOf(tips[m.at]).applyMatrix4(tips[m.at].parent.matrixWorld) : null) : V(...m.p).applyMatrix4(frameMat(m.frame));
  const M = A.markers, seamT3 = seamStarts.find(s => s[2] === 3);
  mk('Flame1', 1, hot[0] ? W(hot[0]) : mpt(M.Vapour2));
  mk('Flame2', 1, hot[1] ? W(hot[1]) : mpt(M.Vapour1));
  mk('Flame3', 2, ventPts[0] ? W(ventPts[0]) : mpt(M.Vapour4));
  mk('Flame4', 3, ventPts[1] ? W(ventPts[1]) : seamT3 ? W(seamT3) : mpt(M.Vapour5));
  mk('Ember1', 1, mpt(M.Glint1)); mk('Ember2', 2, mpt(M.Glint2)); mk('Ember3', 3, mpt(M.Glint3));
  mk('Smoke1', 2, mpt(M.Vapour4)); mk('Smoke2', 3, mpt(M.Vapour5));
  return root;
}

// One FireDress_<Gun> per ANATOMY entry: a gun added to the anatomy is dressed automatically.
export const KIT = Object.fromEntries(Object.keys(ANATOMY).map(g => ['FireDress_' + g, (THREE) => fireDress(THREE, g)]));
