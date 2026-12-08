// Outbreak Models — Vault Cell ICE element dressing. 1 unit = 1 stud, Y up, forward = -Z.
// Gun space: origin = the gun's Grip marker (same as the gun kits). Weld every group straight onto the gun.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Groups: T1/T2/T3 = pieces each tier ADDS (gun space); <Mover>T1-3 = pieces riding a part that moves on its own
// (MagT1-3 on the magazine, CylinderT1-3 on a revolver cylinder), placed at that part's frame.
// Every gun is built from its spots in vault-dress-anatomy.js with the ice grammar below.
import { ANATOMY } from './vault-dress-anatomy.js';

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  // Ice element slots
  Frost: [0xe6f6ff, 0.55, 0], Ice: [0xa8dcff, 0.12, 0.05], IceDeep: [0x4fb0f0, 0.2, 0.05], Glint: [0xf4fbff, 0.1, 0],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }
      if (n === 'Frost') { o.transparent = true; o.opacity = 0.88; }
      if (n === 'Ice') { o.transparent = true; o.opacity = 0.65; }
      if (n === 'IceDeep') { o.transparent = true; o.opacity = 0.8; }
      if (n === 'Glint') { o.emissive = 0xf4fbff; o.emissiveIntensity = 0.6; }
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

/* ---------------- frost builders (all Box) ---------------- */
function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const hash = (s) => [...s].reduce((h, c) => Math.imul(h ^ c.charCodeAt(0), 16777619), 2166136261);

function frost(T) {
  const { THREE, B } = T;
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const UP = V(0, 1, 0);
  // Rime bead hugging a straight edge. axis = edge direction; (a,b) = edge position in the cross-section
  // (axis z: a=x b=y · axis y: a=x b=z · axis x: a=z b=y); (sa,sb) = outward signs. Grows thick at s0, thin at s1.
  const edge = (p, name, mat, axis, a, b, sa, sb, s0, s1, n, th0, th1) => {
    const r = rng(hash(name)), span = s1 - s0, out = [];
    for (let i = 0; i < n; i++) {
      const t = n === 1 ? 0 : i / (n - 1);
      const th = (th0 + (th1 - th0) * t) * (0.85 + 0.3 * r());
      const lo = Math.min(s0, s1), hi = Math.max(s0, s1);
      const L = Math.min(hi - lo, Math.abs(span) / n * (1.35 + 0.4 * r()));
      let sc = s0 + span * (i + 0.5) / n + span / n * (r() - 0.5) * 0.4;
      sc = Math.min(hi - L / 2, Math.max(lo + L / 2, sc)); // never overhang the edge's ends
      const wa = th * (1.5 + 0.9 * r()), wb = th * (1.5 + 0.9 * r());
      const ca = a + sa * th * (r() - 0.4) * 0.5, cb = b + sb * th * (r() - 0.4) * 0.5;
      const tw = (r() - 0.5) * 0.16;
      const [w, h, d] = axis === 'z' ? [wa, wb, L] : axis === 'y' ? [wa, L, wb] : [L, wb, wa];
      const [x, y, z] = axis === 'z' ? [ca, cb, sc] : axis === 'y' ? [ca, sc, cb] : [sc, cb, ca];
      const rot = axis === 'z' ? [0, 0, tw] : axis === 'y' ? [0, tw, 0] : [tw, 0, 0];
      out.push(B(p, name + (n > 1 ? i + 1 : ''), mat, w, h, d, x, y, z, ...rot));
    }
    return out;
  };
  // Frost creeping in from an edge over a flat face: tongues anchored on the edge line; the first is
  // broad, thin and reaches furthest, later ones are narrower, shorter and thicker (depth steps).
  // nAxis = face normal axis, sign = outward, plane = face coord; (u,v) in-plane (x:z,y · y:x,z · z:x,y).
  // along 'u': the edge runs along u at v=v0, reach = signed sv into the face; along 'v': swapped.
  const patch = (p, name, mat, nAxis, sign, plane, u0, v0, su, sv, n, th, along = 'u') => {
    const r = rng(hash(name)), out = [];
    for (let k = 0; k < n; k++) {
      const f = n === 1 ? 0 : k / (n - 1);
      const width = (along === 'u' ? su : sv) * (0.75 - 0.35 * f) * (0.8 + 0.4 * r());
      const reach = (along === 'u' ? sv : su) * (1 - 0.45 * f) * (0.75 + 0.35 * r());
      const slide = (r() - 0.5) * (along === 'u' ? su : sv) * 0.7;
      const t = th * (0.6 + 0.9 * f) * (0.9 + 0.2 * r());
      let wu, wv, cu, cv;
      if (along === 'u') { wu = width; wv = Math.abs(reach) + 0.004; cu = u0 + slide; cv = v0 + reach / 2 - Math.sign(reach) * 0.002; }
      else { wv = width; wu = Math.abs(reach) + 0.004; cv = v0 + slide; cu = u0 + reach / 2 - Math.sign(reach) * 0.002; }
      const cn = plane + sign * (t / 2 - 0.002);
      const tw = (r() - 0.5) * 0.22;
      let args;
      if (nAxis === 'x') args = [t, wv, wu, cn, cv, cu, tw, 0, 0];
      else if (nAxis === 'y') args = [wu, t, wv, cu, cn, cv, 0, tw, 0];
      else args = [wu, wv, t, cu, cv, cn, 0, 0, tw];
      out.push(B(p, name + (n > 1 ? k + 1 : ''), mat, ...args));
    }
    return out;
  };
  // One crystal: long thin box from base along dir, base sunk into the surface.
  const shard = (p, name, mat, w, len, base, dir, spin) => {
    const d = V(...dir).normalize(), m = B(p, name, mat, w, len, w * 0.8);
    m.quaternion.setFromUnitVectors(UP, d); m.rotateY(spin);
    m.position.set(...base).addScaledVector(d, len / 2 - w * 0.9);
    return m;
  };
  const tipOf = (m) => V(0, m.geometry.parameters.height / 2, 0).applyQuaternion(m.quaternion).add(m.position);
  // Cluster: specs [len, w, tiltA, tiltB, offA, offB, mat] fanned around the surface normal.
  const cluster = (p, name, base, normal, specs) => {
    const n = V(...normal).normalize(), t1 = UP.clone().cross(n);
    if (t1.lengthSq() < 1e-4) t1.set(1, 0, 0); t1.normalize();
    const t2 = n.clone().cross(t1);
    return specs.map(([len, w, ta, tb, oa, ob, mat = 'Ice'], i) => {
      const d = n.clone().addScaledVector(t1, ta).addScaledVector(t2, tb);
      const b = V(...base).addScaledVector(t1, oa).addScaledVector(t2, ob);
      return shard(p, name + (i + 1), mat, w, len, b.toArray(), d.toArray(), 0.785 + i * 0.37);
    });
  };
  // Icicle: shrinking boxes hanging from an underside, drifting by bend per segment.
  const icicle = (p, name, top, segs, bend, mats) => {
    let [x, y, z] = top; y += 0.003;
    return segs.map(([w, h], i) => {
      const m = B(p, name + (i + 1), mats[i] ?? 'Ice', w, h, w * 0.9, x, y - h / 2, z, bend[1] * 25 * i, 0.785 * (i % 2), -bend[0] * 25 * i);
      y -= h * 0.8; x += bend[0]; z += bend[1]; return m;
    });
  };
  // Rime ring on a face around a bore (axis Z), inner radius rIn stays clear of the barrel.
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
  // Ragged frost tongue: 3-4 overlapping boxes of different reach/width hanging off an edge line.
  // Same face convention as patch(); every box >= 0.012 across and ~0.012 proud.
  const TONG = [[1, 0.45, -0.22, 1], [0.55, 0.7, 0.12, 1.2], [0.8, 0.35, 0.32, 0.95], [0.4, 0.55, -0.05, 1.35]];
  const tongue = (p, name, mat, nAxis, sign, plane, u0, v0, su, sv, n, th, along = 'u') => {
    const r = rng(hash(name)), out = [], W = along === 'u' ? su : sv, R = along === 'u' ? sv : su;
    for (let k = 0; k < n; k++) {
      const [fr, fw, fs, ft] = TONG[k % 4];
      const reach = R * fr * (0.85 + 0.3 * r()), width = Math.max(0.012, W * fw * (0.85 + 0.3 * r()));
      const slide = W * fs + (r() - 0.5) * W * 0.15, t = Math.max(0.014, th * ft * (0.9 + 0.2 * r()));
      const L = Math.abs(reach) + 0.004, mid = reach / 2 - Math.sign(reach) * 0.002;
      let wu, wv, cu, cv;
      if (along === 'u') { wu = width; wv = L; cu = u0 + slide; cv = v0 + mid; } else { wv = width; wu = L; cv = v0 + slide; cu = u0 + mid; }
      const cn = plane + sign * (t / 2 - 0.002), tw = (r() - 0.5) * 0.25;
      let args;
      if (nAxis === 'x') args = [t, wv, wu, cn, cv, cu, tw, 0, 0];
      else if (nAxis === 'y') args = [wu, t, wv, cu, cn, cv, 0, tw, 0];
      else args = [wu, wv, t, cu, cv, cn, 0, 0, tw];
      out.push(B(p, name + (k + 1), mat, ...args));
    }
    return out;
  };
  // Chunky ice build-up on a corner/edge: IceDeep core in an Ice shell, a second offset shell creeping
  // along the edge, and a ragged Frost skirt (1-2 boxes ~0.012 proud) where it meets the steel.
  // c = corner point, s = outward sign per axis (0 = the edge runs along that axis), P = proud amount per
  // axis (half-length on the edge axis), sk = skirt reach inward per axis (keeps it off the sight band).
  const buildup = (p, name, c, s, P, sk, n = 5) => {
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
      out.push(B(p, name + nm, mat, ...size, ...pos, ...rot));
    };
    box('Core', 'IceDeep', 0.55, 0, 0, 0.7, 0, null);
    box('Shell', 'Ice', 1, 0.15, 0, 1, 0, null);
    box('Shell2', 'Ice', 0.78, 0.3, 0.55 * P[al], 0.7, 0.12, null);
    box('Skirt', 'Frost', 1, 0, 0, 1.15, 0, sk);
    if (n > 4) box('Skirt2', 'Frost', 1, 0, -0.45 * P[al], 0.6, -0.08, sk.map(v => v * 0.6));
    return out;
  };
  return { edge, patch, tongue, buildup, shard, tipOf, cluster, icicle, ring };
}

/* ---------------- ice grammar per spot type ---------------- */
// Cluster templates [len, w, tiltA, tiltB, offA, offB, mat]; smallest shard = Glint sliver.
const CL = {
  S: [[0.036, 0.012, 0.1, 0.25, 0, 0, 'Ice'], [0.026, 0.011, -0.4, 0.1, 0.004, -0.002, 'Frost'], [0.018, 0.01, 0.25, -0.45, -0.004, 0.002, 'Glint']],
  M: [[0.05, 0.012, 0, 0.15, 0, 0, 'Ice'], [0.04, 0.011, -0.35, -0.25, 0.005, -0.002, 'Ice'], [0.032, 0.011, 0.3, 0.3, -0.005, 0.002, 'Frost'],
    [0.024, 0.01, -0.1, 0.45, 0.007, 0.002, 'Ice'], [0.018, 0.009, 0.45, -0.1, -0.007, -0.002, 'Glint']],
  L: [[0.085, 0.013, 0, 0.1, 0, 0, 'Ice'], [0.066, 0.012, -0.35, 0.3, 0.004, 0.006, 'Ice'], [0.052, 0.012, 0.35, -0.2, -0.004, -0.006, 'Frost'],
    [0.04, 0.011, -0.15, -0.45, 0.002, -0.01, 'Ice'], [0.03, 0.01, 0.5, 0.35, -0.006, 0.008, 'Ice'], [0.022, 0.009, 0.15, 0.55, 0.003, 0.004, 'Glint']],
};
const ICI = { S: [[0.014, 0.013], [0.011, 0.013], [0.007, 0.011]], M: [[0.017, 0.016], [0.013, 0.016], [0.01, 0.015], [0.006, 0.012]] };
const PROUD = { M: 0.021, L: 0.026 }; // build-up shell, proud of the surface
const TH = { edge: [0.012, 0.01], tongue: 0.014 }; // >= 0.012: thinner disappears in first person
const tongueCount = (span) => span < 0.035 ? 2 : span < 0.058 ? 3 : 4;
const AXI = { x: 0, y: 1, z: 2 };

function iceDress(THREE, gun) {
  const A = ANATOMY[gun], T = tools(THREE), { G, X, B } = T, D = frost(T);
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const root = G(null, 'IceDress_' + gun);
  const tiers = [null, G(root, 'T1'), G(root, 'T2'), G(root, 'T3')];
  // movers: parts that move on their own get their own tier groups (MagT1..3, CylinderT1..3) placed at their frame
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

  // muzzle(s): rime ring clear of each bore
  [].concat(A.muzzle).forEach((m, i, all) => D.ring(parentOf(m), 'MuzzleRime' + (all.length > 1 ? 'ABCD'[i] : ''), 'Frost', ...m.c, m.r,
    m.segs ?? Math.min(8, Math.max(6, Math.round(2 * PI * m.r / 0.03))), 0.016, 0.016, m.arc ? m.arc.map(a => a * PI / 180) : undefined));
  // edges: rime beads, thick at the muzzle end
  for (const e of A.edges) {
    const d = [0, 1, 2].find(i => Math.abs(e.b[i] - e.a[i]) > 1e-9), ax = 'xyz'[d];
    const [ia, ib] = ax === 'z' ? [0, 1] : ax === 'y' ? [0, 2] : [2, 1];
    D.edge(parentOf(e), 'Rime' + e.id, 'Frost', ax, e.a[ia], e.a[ib], e.out[ia], e.out[ib], e.a[d], e.b[d], e.segs ?? 1, ...TH.edge);
  }
  // faces: ragged frost tongues creeping off the edge
  for (const f of A.faces) {
    const ni = f.n.findIndex(v => v !== 0), [ui, vi] = ni === 0 ? [2, 1] : ni === 1 ? [0, 2] : [0, 1];
    const along = AXI[f.along] === ui ? 'u' : 'v', [su, sv] = along === 'u' ? [f.span, f.reach] : [f.reach, f.span];
    D.tongue(parentOf(f), 'Tongue' + f.id, 'Frost', 'xyz'[ni], f.n[ni], f.p[ni], f.p[ui], f.p[vi], su, sv, tongueCount(f.span), TH.tongue, along);
  }
  // corners: two-box frost knots
  for (const c of A.corners ?? []) {
    const r = rng(hash('Knot' + c.id)), p = parentOf(c);
    for (let k = 0; k < 2; k++) {
      const size = [0, 1, 2].map(i => c.out[i] ? 0.014 : 0.014 + 0.008 * r());
      const pos = c.p.map((v, i) => v + c.out[i] * 0.005 + (c.out[i] ? 0 : (r() - 0.5) * 0.016));
      B(p, 'Knot' + c.id + (k + 1), 'Frost', ...size, ...pos, (r() - 0.5) * 0.2, 0, (r() - 0.5) * 0.2);
    }
  }
  // build-ups: IceDeep core, Ice shells, Frost skirt
  for (const b of A.buildups) {
    const pr = PROUD[b.size] ?? PROUD.M, P = b.out.map(s => s === 0 ? b.len / 2 : pr);
    if (!b.out.includes(0)) P[2] *= 1.2;
    D.buildup(parentOf(b), 'Build' + b.id, b.p, b.out, P, b.room);
  }
  // clusters: lifted onto a build-up of the same or earlier tier when one sits there
  const tips = {};
  for (const c of A.clusters) {
    const r = rng(hash('Crystal' + c.id)), dir = V(...c.dir).normalize();
    const near = A.buildups.find(b => b.tier <= c.tier && moverOf(b) === moverOf(c) && (b.frame ?? '') === (c.frame ?? '') &&
      V(...b.p).distanceTo(V(...c.p)) < 0.03 + (b.len ?? 0) / 2);
    const base = V(...c.p).addScaledVector(dir, near ? (PROUD[near.size] ?? PROUD.M) * 0.8 : 0).toArray();
    const specs = CL[c.size].map(([l, w, ta, tb, oa, ob, m]) => [l * (0.9 + 0.2 * r()), w, ta + (r() - 0.5) * 0.15, tb + (r() - 0.5) * 0.15, oa, ob, m]);
    const ms = D.cluster(parentOf(c), 'Crystal' + c.id, base, c.dir, specs);
    tips[c.id] = ms[ms.length - 1];
  }
  // undersides: icicles
  for (const u of A.undersides) {
    const r = rng(hash('Icicle' + u.id));
    D.icicle(parentOf(u), 'Icicle' + u.id, u.p, ICI[u.size], [(r() - 0.5) * 0.003, (r() - 0.5) * 0.003], ['Frost', 'Ice', 'Ice', 'Ice']);
  }
  // markers (gun space, at the root)
  root.updateMatrixWorld(true);
  for (const [name, m] of Object.entries(A.markers)) {
    const v = m.at ? D.tipOf(tips[m.at]).applyMatrix4(tips[m.at].parent.matrixWorld) : V(...m.p).applyMatrix4(frameMat(m.frame));
    const o = X(root, name, v.x, v.y, v.z); o.userData.tier = m.tier;
  }
  return root;
}

// One IceDress_<Gun> per ANATOMY entry: a gun added to the anatomy is dressed automatically.
export const KIT = Object.fromEntries(Object.keys(ANATOMY).map(g => {
  const f = { ['IceDress_' + g]: (THREE) => iceDress(THREE, g) };
  return ['IceDress_' + g, f['IceDress_' + g]];
}));
