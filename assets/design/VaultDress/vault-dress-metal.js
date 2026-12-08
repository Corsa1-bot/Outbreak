// Outbreak Models — Vault Cell METAL element dressing (lead-written on the Claude Design fire/ice framework; Claude Design quota ran out). 1 unit = 1 stud, Y up, forward = -Z.
// Gun space: origin = the gun's Grip marker (same as the gun kits). Weld every group straight onto the gun.
// Geometry: Box / Cylinder (equal radii) / Sphere only (no scaling). Materials named by palette slot.
// Groups: T1/T2/T3 = pieces each tier ADDS (gun space); <Mover>T1-3 = pieces riding a part that moves on its own
// (MagT1-3, CylinderT1-3, PumpT1-3, BarrelsT1-3, RingsT1-3 ...), placed at that part's frame.
// Armour grows from the muzzle back: a reinforced collar, bolted Plate strips over edges with a Chrome bevel and Rivet
// heads, recessed panels (Plate frame round a dark Mag inset) over faces, polished Edge bevels on corners, armour
// blocks on build-up spots, tight fans of magnetised Mag filaments standing off edges at T2+, skid plates underneath.
// Every gun is built from its spots in vault-dress-anatomy.js (the same spots the ice uses).
import { ANATOMY } from './vault-dress-anatomy.js';

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  // Metal element slots
  Chrome: [0xd8dde4, 0.12, 0.95], Plate: [0x5d636c, 0.35, 0.85], Rivet: [0x9aa1ab, 0.3, 0.9], Mag: [0x2d3138, 0.5, 0.7], Edge: [0xf4f7fa, 0.05, 1],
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

const PI = Math.PI;
const RAKE = -0.26; // grip rake of the gun kits

function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const hash = (s) => [...s].reduce((h, c) => Math.imul(h ^ c.charCodeAt(0), 16777619), 2166136261);


/* ---------------- metal builders (Box / Cylinder / Sphere) ---------------- */
function armour(T) {
  const { THREE, B, C, S } = T;
  const V = (x, y, z) => new THREE.Vector3(x, y, z), UP = V(0, 1, 0);
  const basis = (n) => { const t1 = UP.clone().cross(n); if (t1.lengthSq() < 1e-4) t1.set(1, 0, 0); t1.normalize(); return [t1, n.clone().cross(t1)]; };
  // rivet head: a short Rivet cylinder standing on the surface along n (diameter 0.012)
  const rivet = (p, name, at, n, opt = 0) => {
    const nn = V(...n).normalize(), m = C(p, name, 'Rivet', 0.0062, 0.006, 0, 0, 0);
    m.quaternion.setFromUnitVectors(UP, nn); m.position.copy(V(...at)).addScaledVector(nn, 0.003); m.userData.opt = opt; return m;
  };
  // bolted strip along a straight edge: Plate band riding the corner, Chrome bevel on its outer lip, rivets spaced along
  const strip = (p, name, axis, a, b, sa, sb, s0, s1, th, bevel, rivets) => {
    const L = Math.abs(s1 - s0), sc = (s0 + s1) / 2, out = [];
    const wa = th * 1.6, wb = th * 1.6;
    const ca = a + sa * th * 0.25, cb = b + sb * th * 0.25;
    const dims = (w1, w2, len) => axis === 'z' ? [w1, w2, len] : axis === 'y' ? [w1, len, w2] : [len, w2, w1];
    const posn = (x1, x2, s) => axis === 'z' ? [x1, x2, s] : axis === 'y' ? [x1, s, x2] : [s, x2, x1];
    out.push(B(p, name + 'Plate', 'Plate', ...dims(wa, wb, L), ...posn(ca, cb, sc)));
    if (bevel) { const m = B(p, name + 'Bevel', 'Chrome', ...dims(th * 0.7, th * 0.7, L * 0.96), ...posn(a + sa * th * 0.85, b + sb * th * 0.85, sc)); m.userData.opt = 1; out.push(m); }
    if (rivets) {
      const k = Math.max(1, Math.min(4, Math.floor(L / 0.045)));
      const n = axis === 'z' ? [sa, sb, 0] : axis === 'y' ? [sa, 0, sb] : [0, sb, sa];
      for (let i = 0; i < k; i++) {
        const s = s0 + (s1 - s0) * (i + 0.5) / k;
        out.push(rivet(p, name + 'Rivet' + (i + 1), posn(a + sa * th * 1.05, b + sb * th * 1.05, s), n, i ? 2 : 1));
      }
    }
    return out;
  };
  // polished bevel only (tier I edges): one clean Edge strip, the gun still reads as itself
  const bevel = (p, name, axis, a, b, sa, sb, s0, s1, th) => {
    const L = Math.abs(s1 - s0), sc = (s0 + s1) / 2;
    const d = axis === 'z' ? [th, th, L] : axis === 'y' ? [th, L, th] : [L, th, th];
    const q = axis === 'z' ? [a + sa * th * 0.2, b + sb * th * 0.2, sc] : axis === 'y' ? [a + sa * th * 0.2, sc, b + sb * th * 0.2] : [sc, b + sb * th * 0.2, a + sa * th * 0.2];
    return [B(p, name, 'Edge', ...d, ...q)];
  };
  // recessed panel over a face: four Plate frame bars round a darker Mag inset sitting lower (a real recess), rivets
  const panel = (p, name, nAxis, sign, plane, u0, v0, su, sv, along, th) => {
    const out = [], W = Math.max(0.03, Math.abs(along === 'u' ? su : sv)), R = Math.max(0.03, Math.abs(along === 'u' ? sv : su));
    const rs = Math.sign(along === 'u' ? sv : su) || 1;
    const cu = along === 'u' ? u0 : u0 + rs * R / 2, cv = along === 'u' ? v0 + rs * R / 2 : v0;
    const wu = along === 'u' ? W : R, wv = along === 'u' ? R : W, bar = 0.012;
    const put = (nm, mat, du, dv, t, ou, ov, lift, opt) => {
      const cn = plane + sign * (lift + t / 2);
      let args;
      if (nAxis === 'x') args = [t, dv, du, cn, cv + ov, cu + ou];
      else if (nAxis === 'y') args = [du, t, dv, cu + ou, cn, cv + ov];
      else args = [du, dv, t, cu + ou, cv + ov, cn];
      const m = B(p, name + nm, mat, ...args); m.userData.opt = opt; out.push(m); return m;
    };
    put('Inset', 'Mag', wu - bar, wv - bar, th * 0.6, 0, 0, -0.002, 0);
    put('FrameA', 'Plate', wu, bar, th, 0, (wv - bar) / 2, -0.002, 0);
    put('FrameB', 'Plate', wu, bar, th, 0, -(wv - bar) / 2, -0.002, 0);
    put('FrameC', 'Plate', bar, wv - 2 * bar, th, (wu - bar) / 2, 0, -0.002, 1);
    put('FrameD', 'Plate', bar, wv - 2 * bar, th, -(wu - bar) / 2, 0, -0.002, 1);
    put('Trim', 'Chrome', wu * 0.9, 0.006, th * 0.5, 0, (wv - bar) / 2, th - 0.002, 2);
    const n = nAxis === 'x' ? [sign, 0, 0] : nAxis === 'y' ? [0, sign, 0] : [0, 0, sign];
    const at = (ou, ov) => { const cn = plane + sign * (th - 0.002); return nAxis === 'x' ? [cn, cv + ov, cu + ou] : nAxis === 'y' ? [cu + ou, cn, cv + ov] : [cu + ou, cv + ov, cn]; };
    for (const [i, [su2, sv2]] of [[1, 1], [-1, -1], [1, -1], [-1, 1]].entries())
      out.push(rivet(p, name + 'Rivet' + (i + 1), at(su2 * (wu - bar) / 2, sv2 * (wv - bar) / 2), n, i > 1 ? 2 : 1));
    return out;
  };
  // reinforced collar round a bore: Plate segments, a Chrome lip ring in front
  const ring = (p, name, mat, cx, cy, cz, rIn, n, depth, th, arc = [0, 2 * PI]) => {
    const out = [], span = arc[1] - arc[0], full = span >= 2 * PI - 1e-6;
    for (let k = 0; k < n; k++) {
      const ang = full ? arc[0] + k / n * span : arc[0] + (k + 0.5) / n * span;
      const rad = rIn + th / 2, L = span * rad / n * 1.12;
      out.push(B(p, name + (k + 1), mat, L, th, depth, cx + Math.cos(ang) * rad, cy + Math.sin(ang) * rad, cz, 0, 0, ang - PI / 2));
    }
    return out;
  };
  // magnetised filaments: a tight fan of thin dark spikes standing off a point, like iron filings on a magnet
  const filings = (p, name, base, normal, count, len) => {
    const n = V(...normal).normalize(), [t1, t2] = basis(n), out = [], r = rng(hash(name));
    for (let i = 0; i < count; i++) {
      const a = (i / count) * 2 * PI + r() * 0.5, spread = 0.28 + 0.2 * r(), L = len * (0.6 + 0.5 * r());
      const d = n.clone().addScaledVector(t1, Math.cos(a) * spread).addScaledVector(t2, Math.sin(a) * spread).normalize();
      const m = B(p, name + (i + 1), 'Mag', 0.006, L, 0.006, 0, 0, 0);
      m.quaternion.setFromUnitVectors(UP, d);
      m.position.copy(V(...base)).addScaledVector(t1, Math.cos(a) * 0.006).addScaledVector(t2, Math.sin(a) * 0.006).addScaledVector(d, L / 2 - 0.002);
      m.userData.opt = i > 2 ? 1 : 0; out.push(m);
    }
    return out;
  };
  const tipOf = (m) => m.geometry.type === 'SphereGeometry' ? m.position.clone()
    : V(0, (m.geometry.parameters.height ?? 0) / 2, 0).applyQuaternion(m.quaternion).add(m.position);
  // rivet cluster (S/M clusters): Chrome domes sunk into a Plate pad
  const studs = (p, name, base, normal, count, rad) => {
    const n = V(...normal).normalize(), [t1, t2] = basis(n), out = [];
    const pad = B(p, name + 'Pad', 'Plate', rad * 5, 0.012, rad * 5, 0, 0, 0);
    pad.quaternion.setFromUnitVectors(UP, n); pad.position.copy(V(...base)).addScaledVector(n, 0.004); out.push(pad);
    for (let i = 0; i < count; i++) {
      const a = i / count * 2 * PI + 0.4, c = V(...base).addScaledVector(t1, Math.cos(a) * rad * 1.4).addScaledVector(t2, Math.sin(a) * rad * 1.4).addScaledVector(n, 0.01);
      const m = S(p, name + 'Dome' + (i + 1), 'Chrome', rad, c.x, c.y, c.z); m.userData.opt = i > 1 ? 1 : 0; out.push(m);
    }
    return out;
  };
  // skid plate under an underside: Plate shoe + two rivets
  const skid = (p, name, top, size) => {
    const [x, y, z] = top, L = size === 'M' ? 0.05 : 0.036, out = [];
    out.push(B(p, name + 'Shoe', 'Plate', 0.03, 0.013, L, x, y - 0.006, z));
    for (const s of [-1, 1]) out.push(rivet(p, name + 'Rivet' + (s < 0 ? 'A' : 'B'), [x, y - 0.012, z + s * L * 0.3], [0, -1, 0], 2));
    return out;
  };
  // armour block on a build-up spot: Plate shell, Chrome cap plate, Mag core showing at the seam, Edge bevel skirt
  const block = (p, name, c, s, P, sk) => {
    const out = [], zi = s.indexOf(0), al = zi >= 0 ? zi : 2;
    const box = (nm, mat, f, bias, lenF, skirt, opt) => {
      const size = [0, 0, 0], pos = [0, 0, 0];
      for (let i = 0; i < 3; i++) {
        if (s[i] === 0) { size[i] = 2 * P[i] * lenF; pos[i] = c[i]; }
        else if (skirt) { const hs = ((skirt[i] || P[i]) + 0.012) / 2; size[i] = 2 * hs * (i === al ? lenF : 1); pos[i] = c[i] + s[i] * (0.012 - hs); }
        else { size[i] = 2 * P[i] * f * (i === al ? lenF : 1); pos[i] = c[i] + s[i] * bias * P[i]; }
      }
      const m = B(p, name + nm, mat, ...size, ...pos); m.userData.opt = opt; out.push(m); return m;
    };
    box('Shell', 'Plate', 1, 0.15, 1, null, 0);
    box('Cap', 'Chrome', 0.7, 0.75, 0.85, null, 0);
    box('Seam', 'Mag', 1.08, 0.05, 0.4, null, 1);
    box('Skirt', 'Edge', 1, 0, 1.1, sk, 2);
    return out;
  };
  return { rivet, strip, bevel, panel, ring, filings, tipOf, studs, skid, block };
}

/* ---------------- metal grammar per spot type ---------------- */
const PROUD = { M: 0.019, L: 0.024 };
const TH = { strip: 0.012, panel: 0.013 };
const AXI = { x: 0, y: 1, z: 2 };

function metalDress(THREE, gun) {
  const A = ANATOMY[gun], T = tools(THREE), { G, X } = T, D = armour(T);
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const root = G(null, 'MetalDress_' + gun);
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

  // muzzle(s): reinforced Plate collar + a Chrome lip ring at the crown
  [].concat(A.muzzle).forEach((m, i, all) => {
    const k = all.length > 1 ? 'ABCD'[i] : '', n = Math.max(4, (m.segs ?? Math.min(8, Math.max(6, Math.round(2 * PI * m.r / 0.03)))) - 2);
    const arc = m.arc ? m.arc.map(a => a * PI / 180) : undefined, p = parentOf(m);
    D.ring(p, 'Collar' + k, 'Plate', m.c[0], m.c[1], m.c[2] + 0.012, m.r + 0.002, n, 0.03, 0.014, arc);
    D.ring(p, 'CollarLip' + k, 'Chrome', ...m.c, m.r, n, 0.008, 0.012, arc).forEach((x, j) => { if (j % 2) x.userData.opt = 2; });
  });
  // edges: T1 = polished Edge bevel; T2/T3 = bolted Plate strip with a Chrome bevel and rivets
  const edgeStarts = [];
  for (const e of A.edges) {
    const d = [0, 1, 2].find(i => Math.abs(e.b[i] - e.a[i]) > 1e-9), ax = 'xyz'[d];
    const [ia, ib] = ax === 'z' ? [0, 1] : ax === 'y' ? [0, 2] : [2, 1], p = parentOf(e);
    const args = [ax, e.a[ia], e.a[ib], e.out[ia], e.out[ib], e.a[d], e.b[d]];
    if (e.tier === 1 && !moverOf(e)) { D.bevel(p, 'Bevel' + e.id, ...args, 0.012); continue; }
    D.strip(p, 'Strip' + e.id, ...args, TH.strip, true, (e.segs ?? 1) >= 2);
    edgeStarts.push([p, V(...e.a), e.tier, e.out]);
  }
  // faces: T1 = a thin Edge trim creeping in; T2/T3 = recessed armour panels
  for (const f of A.faces) {
    const ni = f.n.findIndex(v => v !== 0), [ui, vi] = ni === 0 ? [2, 1] : ni === 1 ? [0, 2] : [0, 1];
    const along = AXI[f.along] === ui ? 'u' : 'v', [su, sv] = along === 'u' ? [f.span, f.reach] : [f.reach, f.span];
    const p = parentOf(f);
    if (f.tier === 1 && !moverOf(f)) {
      const cn = f.p[ni] + f.n[ni] * 0.005, L = f.span, arr = [0, 0, 0], pos = [...f.p];
      arr[ni] = 0.012; arr[AXI[f.along]] = L; arr[3 - ni - AXI[f.along]] = 0.012; pos[ni] = cn;
      T.B(p, 'Trim' + f.id, 'Edge', ...arr, ...pos);
      continue;
    }
    if (Math.abs(f.reach) < 0.024 || f.span < 0.03) continue;
    D.panel(p, 'Panel' + f.id, 'xyz'[ni], f.n[ni], f.p[ni], f.p[ui], f.p[vi], su, sv, along, TH.panel);
  }
  // corners: polished Edge knuckle + a rivet
  for (const c of A.corners ?? []) {
    const p = parentOf(c), size = [0, 1, 2].map(i => c.out[i] ? 0.013 : 0.02);
    T.B(p, 'Knuckle' + c.id, 'Edge', ...size, ...c.p.map((v, i) => v + c.out[i] * 0.004));
    D.rivet(p, 'KnuckleRivet' + c.id, c.p.map((v, i) => v + c.out[i] * 0.01), c.out, 2);
  }
  // build-ups: armour blocks
  for (const b of A.buildups) {
    const pr = PROUD[b.size] ?? PROUD.M, P = b.out.map(s => s === 0 ? b.len / 2 : pr);
    if (!b.out.includes(0)) P[2] *= 1.2;
    D.block(parentOf(b), 'Block' + b.id, b.p, b.out, P, b.room);
  }
  // clusters: rivet studs (S/M) or magnetised filament fans (L, and every T2+ cluster gets a small fan too)
  const tips = {};
  for (const c of A.clusters) {
    const p = parentOf(c), dir = V(...c.dir).normalize();
    const near = A.buildups.find(b => b.tier <= c.tier && moverOf(b) === moverOf(c) && (b.frame ?? '') === (c.frame ?? '') &&
      V(...b.p).distanceTo(V(...c.p)) < 0.03 + (b.len ?? 0) / 2);
    const base = V(...c.p).addScaledVector(dir, near ? (PROUD[near.size] ?? PROUD.M) * 0.8 : 0).toArray();
    const ms = c.size === 'L' || c.tier >= 2 ? D.filings(p, 'Filings' + c.id, base, c.dir, c.size === 'L' ? 7 : 5, c.size === 'L' ? 0.06 : 0.04)
      : D.studs(p, 'Studs' + c.id, base, c.dir, c.size === 'M' ? 4 : 3, 0.007);
    tips[c.id] = ms[ms.length - 1];
  }
  // undersides: skid plates
  for (const u of A.undersides) D.skid(parentOf(u), 'Skid' + u.id, u.p, u.size);
  // budget: trim optional pieces (highest opt first, last made first) so each tier stays within the ice budgets
  const small = A.length[1] - A.length[0] < 1.0, bud = small ? [20, 45, 80] : [30, 60, 100];
  [1, 2, 3].forEach(i => {
    const ms = []; tiers[i].traverse(o => { if (o.isMesh) ms.push(o); });
    const cand = ms.filter(m => m.userData.opt).sort((a, b) => b.userData.opt - a.userData.opt || ms.indexOf(b) - ms.indexOf(a));
    for (let k = ms.length - bud[i - 1], j = 0; k > 0 && j < cand.length; k--, j++) cand[j].removeFromParent();
  });
  root.traverse(o => { if (o.isMesh) delete o.userData.opt; });

  // markers (gun space, at the root): Filings1-3 (where loose filings drift and cling), Shine1-3 (polished glints)
  root.updateMatrixWorld(true);
  const mk = (name, tier, v) => { if (!v) return; const o = X(root, name, v.x, v.y, v.z); o.userData.tier = tier; };
  const spot = (id) => { const c = A.clusters.find(x => x.id === id); return c ? V(...c.p).applyMatrix4(parentOf(c).matrixWorld) : null; };
  const mpt = (m) => !m ? null : m.at ? (tips[m.at] && tips[m.at].parent ? D.tipOf(tips[m.at]).applyMatrix4(tips[m.at].parent.matrixWorld) : spot(m.at)) : V(...m.p).applyMatrix4(frameMat(m.frame));
  const M = A.markers;
  mk('Filings1', 1, mpt(M.Vapour2)); mk('Filings2', 2, mpt(M.Vapour4)); mk('Filings3', 3, mpt(M.Vapour5));
  mk('Shine1', 1, mpt(M.Glint1)); mk('Shine2', 2, mpt(M.Glint2)); mk('Shine3', 3, mpt(M.Glint3));
  return root;
}

// One MetalDress_<Gun> per ANATOMY entry: a gun added to the anatomy is dressed automatically.
export const KIT = Object.fromEntries(Object.keys(ANATOMY).map(g => ['MetalDress_' + g, (THREE) => metalDress(THREE, g)]));
