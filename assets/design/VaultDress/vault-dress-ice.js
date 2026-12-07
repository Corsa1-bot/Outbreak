// Outbreak Models — Vault Cell ICE element dressing. 1 unit = 1 stud, Y up, forward = -Z.
// Gun space: origin = the gun's Grip marker (same as the gun kits). Weld every group straight onto the gun.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Groups: T1/T2/T3 = pieces each tier ADDS (frame), MagT1-3 = pieces riding the magazine (mag space).
import { KIT as GUNS } from '../OutbreakModels/outbreak-kit.js';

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
  const ring = (p, name, mat, cx, cy, cz, rIn, n, depth, th) => {
    const r = rng(hash(name)), out = [];
    for (let k = 0; k < n; k++) {
      const ang = k / n * 2 * PI + (r() - 0.5) * 0.3, t = th * (0.75 + 0.5 * r());
      const rad = rIn + t / 2, L = 2 * PI * rad / n * (1.05 + 0.3 * r());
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

const tierMark = (X, p, name, tier, v) => { const o = X(p, name, v.x, v.y, v.z); o.userData.tier = tier; return o; };

/* ---------------- 1. PISTOL ---------------- */
// Pistol: slide x±0.05 y0.085..0.185 z-0.43..0.10 · bore y0.12 · frame x±0.046 y0.035..0.085 z-0.40..0.04.
// Keep clear: |x|<0.03 on the slide top + rear sights (x±0.011..0.041, z0.06..0.09), port x-0.019..0.043
// z-0.245..-0.125, guard inside, grip right side + back strap centre, mag seam (grip/mag y-0.14).
// Player sees top + LEFT side + rear: that is where the build-ups and big clusters go.
function IceDress_Pistol(THREE) {
  const T = tools(THREE), { G, X, B } = T, D = frost(T);
  const V = (x, y, z) => new THREE.Vector3(x, y, z), AX = V(1, 0, 0);
  const root = G(null, 'IceDress_Pistol');
  const t1 = G(root, 'T1'), t2 = G(root, 'T2'), t3 = G(root, 'T3');
  const m1 = G(root, 'MagT1', 0, 0, 0, RAKE), m2 = G(root, 'MagT2', 0, 0, 0, RAKE), m3 = G(root, 'MagT3', 0, 0, 0, RAKE);

  // T1 (20) — front fifth: muzzle ring, front top edges, one left tongue, two small clusters, one icicle
  D.ring(t1, 'MuzzleRime', 'Frost', 0, 0.12, -0.437, 0.029, 6, 0.016, 0.016);
  D.edge(t1, 'FrontTopRimeL', 'Frost', 'z', -0.053, 0.185, -1, 1, -0.432, -0.35, 1, 0.012, 0.012);
  D.edge(t1, 'FrontTopRimeR', 'Frost', 'z', 0.053, 0.185, 1, 1, -0.432, -0.37, 1, 0.012, 0.012);
  D.tongue(t1, 'FrontTongueL', 'Frost', 'x', -1, -0.05, -0.39, 0.185, 0.05, -0.035, 3, 0.014);
  const cA = D.cluster(t1, 'FrontCrystalA', [-0.05, 0.185, -0.428], [-0.7, 0.45, -0.55], [
    [0.036, 0.012, 0.1, 0.25, 0, 0], [0.026, 0.011, -0.4, 0.1, 0.004, -0.002], [0.018, 0.01, 0.25, -0.45, -0.004, 0.002, 'Glint']]);
  D.cluster(t1, 'FrontCrystalB', [0.05, 0.085, -0.426], [0.6, -0.4, -0.5], [
    [0.03, 0.012, 0, 0.3, 0, 0], [0.022, 0.011, 0.45, -0.1, 0.004, 0.002, 'Frost'], [0.016, 0.01, -0.35, -0.2, -0.004, 0]]);
  D.icicle(t1, 'BarrelIcicle', [0.012, 0.085, -0.418], [[0.016, 0.016], [0.012, 0.014], [0.009, 0.012]], [0.001, -0.0015], ['Frost', 'Ice', 'Ice']);

  // T2 (+41) — front 60%: top edges, left/right tongues, 2 build-ups, 2 medium clusters, 2 icicles
  D.edge(t2, 'TopRimeL2', 'Frost', 'z', -0.053, 0.185, -1, 1, -0.35, -0.12, 3, 0.012, 0.01);
  D.edge(t2, 'TopRimeR2', 'Frost', 'z', 0.053, 0.185, 1, 1, -0.37, -0.26, 2, 0.012, 0.01);
  D.tongue(t2, 'SideTongueL1', 'Frost', 'x', -1, -0.05, -0.30, 0.185, 0.06, -0.048, 4, 0.014);
  D.tongue(t2, 'SideTongueL2', 'Frost', 'x', -1, -0.05, -0.19, 0.185, 0.045, -0.036, 3, 0.014);
  D.tongue(t2, 'SideTongueR1', 'Frost', 'x', 1, 0.05, -0.37, 0.085, 0.055, 0.04, 3, 0.014);
  D.buildup(t2, 'SlideFrontBuildL', [-0.05, 0.185, -0.43], [-1, 1, -1], [0.02, 0.02, 0.026], [0.018, 0.045, 0.06]);
  D.buildup(t2, 'FrameFrontBuildL', [-0.046, 0.035, -0.40], [-1, -1, -1], [0.022, 0.024, 0.026], [0.03, 0.03, 0.05]);
  const cC = D.cluster(t2, 'TopCrystalC', [0.05, 0.185, -0.395], [0.75, 0.55, -0.2], [
    [0.05, 0.012, 0, 0.15, 0, 0], [0.04, 0.011, -0.35, -0.25, 0.005, -0.002], [0.032, 0.011, 0.3, 0.3, -0.005, 0.002, 'Frost'],
    [0.024, 0.01, -0.1, 0.45, 0.007, 0.002], [0.018, 0.009, 0.45, -0.1, -0.007, -0.002, 'Glint']]);
  D.cluster(t2, 'FrameCrystalR', [0.046, 0.035, -0.40], [0.6, -0.6, -0.5], [
    [0.046, 0.012, 0, 0.1, 0, 0], [0.036, 0.011, 0.4, -0.2, 0.005, 0.002], [0.028, 0.011, -0.35, 0.25, -0.005, -0.002, 'Frost'], [0.02, 0.01, 0.1, -0.45, 0.002, 0.003]]);
  D.icicle(t2, 'DustCoverIcicle', [-0.015, 0.035, -0.36], [[0.017, 0.016], [0.013, 0.016], [0.01, 0.015], [0.006, 0.012]], [-0.001, 0.0015], ['Frost', 'Ice', 'Ice', 'Ice']);
  D.icicle(t2, 'GuardIcicle', [0.007, -0.028, -0.203], [[0.014, 0.013], [0.011, 0.013], [0.007, 0.011]], [0.0015, -0.001], ['Frost', 'Ice', 'Ice']);
  // MagT2 (6) — rime on the base plate lip, well below the seam
  D.edge(m2, 'MagBaseRimeL', 'Frost', 'z', -0.054, -0.182, -1, -1, -0.077, 0.06, 2, 0.012, 0.01);
  D.edge(m2, 'MagBaseRimeR', 'Frost', 'z', 0.054, -0.182, 1, -1, -0.077, 0.02, 1, 0.011, 0.011);
  D.tongue(m2, 'MagBaseFront', 'Frost', 'z', -1, -0.077, 0, -0.182, 0.08, 0.012, 3, 0.014);

  // T3 (+77) — whole gun: rear edges, more tongues, grip left side + back strap edge, 3 build-ups,
  // 2 big clusters (rear left corner, frame front left corner), 4 icicles
  D.edge(t3, 'TopRimeL3', 'Frost', 'z', -0.053, 0.185, -1, 1, -0.12, 0.05, 3, 0.012, 0.011);
  D.edge(t3, 'TopRimeR3', 'Frost', 'z', 0.053, 0.185, 1, 1, -0.115, 0.05, 2, 0.012, 0.011);
  D.edge(t3, 'RearCornerRimeR', 'Frost', 'y', 0.053, 0.10, 1, 1, 0.172, 0.115, 2, 0.012, 0.01);
  D.edge(t3, 'SlideBottomRimeL', 'Frost', 'z', -0.053, 0.085, -1, -1, -0.40, -0.24, 3, 0.012, 0.01);
  D.edge(t3, 'FrameBottomRimeL', 'Frost', 'z', -0.049, 0.035, -1, -1, -0.37, -0.22, 2, 0.012, 0.01);
  const bt = G(t3, 'BeaverTailRime', 0, 0.085, 0.07, 0.15);
  D.edge(bt, 'BeaverTailRime', 'Frost', 'x', 0.036, 0.0125, 1, 1, -0.046, 0.0, 2, 0.012, 0.01);
  D.tongue(t3, 'SideTongueL3', 'Frost', 'x', -1, -0.05, -0.075, 0.185, 0.06, -0.05, 4, 0.014);
  D.tongue(t3, 'SideTongueL4', 'Frost', 'x', -1, -0.05, 0.02, 0.185, 0.045, -0.04, 3, 0.014);
  D.tongue(t3, 'SideTongueR2', 'Frost', 'x', 1, 0.05, -0.06, 0.185, 0.05, -0.04, 3, 0.014);
  B(t3, 'SerrationRime1', 'Frost', 0.014, 0.016, 0.014, -0.053, 0.163, 0.064);
  B(t3, 'SerrationRime2', 'Frost', 0.014, 0.022, 0.013, -0.053, 0.158, 0.081, 0, 0, 0.1);
  D.tongue(t3, 'GuardFrontFrost', 'Frost', 'z', -1, -0.209, 0, 0.035, 0.03, -0.03, 2, 0.014);
  const gL = G(t3, 'GripSideL', 0, 0, 0, RAKE); // left (finger) side + back strap LEFT edge; palm side stays bare
  const gT = D.tongue(gL, 'GripTongueL1', 'Frost', 'x', -1, -0.05, -0.06, -0.07, 0.045, 0.05, 3, 0.014, 'v');
  D.tongue(gL, 'GripTongueL2', 'Frost', 'x', -1, -0.05, -0.06, 0.0, 0.035, 0.04, 3, 0.014, 'v');
  D.edge(gL, 'BackStrapRimeL', 'Frost', 'y', -0.049, 0.06, -1, 1, -0.11, 0.03, 2, 0.012, 0.01);
  D.buildup(t3, 'SlideRearBuildL', [-0.05, 0.13, 0.10], [-1, 0, 1], [0.02, 0.034, 0.022], [0.03, 0, 0.035]);
  D.buildup(t3, 'SlideFrontBuildLow', [-0.05, 0.085, -0.43], [-1, -1, -1], [0.02, 0.022, 0.024], [0.02, 0.03, 0.04]);
  D.buildup(t3, 'DustCoverBuild', [0, 0.035, -0.40], [0, -1, -1], [0.03, 0.026, 0.02], [0, 0.03, 0.045]);
  const cR = D.cluster(t3, 'RearCrystal', [-0.068, 0.14, 0.116], [-0.7, 0.15, 0.7], [
    [0.085, 0.013, 0, 0.1, 0, 0], [0.066, 0.012, -0.35, 0.3, 0.004, 0.006], [0.052, 0.012, 0.35, -0.2, -0.004, -0.006, 'Frost'],
    [0.04, 0.011, -0.15, -0.45, 0.002, -0.01], [0.03, 0.01, 0.5, 0.35, -0.006, 0.008], [0.022, 0.009, 0.15, 0.55, 0.003, 0.004, 'Glint']]);
  const cF = D.cluster(t3, 'FrameCrystalL', [-0.062, 0.018, -0.418], [-0.6, -0.5, -0.6], [
    [0.08, 0.013, 0, 0.1, 0, 0], [0.062, 0.012, -0.35, -0.25, 0.005, -0.004], [0.05, 0.012, 0.35, 0.2, -0.005, 0.004, 'Frost'],
    [0.038, 0.011, -0.1, 0.5, 0.004, 0.006], [0.03, 0.01, 0.5, -0.3, -0.006, -0.004], [0.02, 0.009, 0.15, -0.55, 0.002, 0.004, 'Glint']]);
  D.icicle(t3, 'DustIcicleR', [0.016, 0.035, -0.31], [[0.017, 0.017], [0.013, 0.018], [0.01, 0.016], [0.006, 0.013]], [0.0012, 0.001], ['Frost', 'Ice', 'Ice', 'Ice']);
  D.icicle(t3, 'DustIcicleL', [-0.02, 0.035, -0.27], [[0.015, 0.015], [0.011, 0.015], [0.007, 0.012]], [-0.001, -0.001], ['Frost', 'Ice', 'Ice']);
  D.icicle(t3, 'FrameIcicleL', [-0.03, 0.035, -0.228], [[0.014, 0.013], [0.01, 0.014], [0.006, 0.011]], [-0.0012, 0.0008], ['Frost', 'Ice', 'Ice']);
  D.icicle(t3, 'GuardIcicle2', [-0.008, -0.029, -0.2], [[0.014, 0.018], [0.011, 0.02], [0.008, 0.018], [0.005, 0.014]], [-0.0015, -0.0012], ['Frost', 'Ice', 'Ice', 'Ice']);
  // MagT3 (16) — big cluster on the base front corner, two icicles, frost tongue up the left side
  const cM = D.cluster(m3, 'MagCrystal', [-0.03, -0.182, -0.077], [-0.3, -0.55, -0.75], [
    [0.075, 0.013, 0, 0, 0, 0], [0.06, 0.012, 0.35, 0.2, 0.012, 0], [0.045, 0.012, -0.3, 0.25, -0.012, 0.002, 'Frost'],
    [0.035, 0.011, 0.15, -0.4, 0.006, -0.002], [0.026, 0.01, -0.45, -0.2, -0.008, 0.002], [0.018, 0.009, 0.3, 0.45, 0.004, 0.002, 'Glint']]);
  D.icicle(m3, 'MagIcicle1', [0.022, -0.182, -0.02], [[0.014, 0.015], [0.01, 0.014], [0.006, 0.012]], [0.001, -0.0015], ['Frost', 'Ice', 'Ice']);
  D.icicle(m3, 'MagIcicle2', [-0.02, -0.182, 0.035], [[0.013, 0.013], [0.009, 0.013], [0.006, 0.011]], [-0.001, 0.001], ['Frost', 'Ice', 'Ice']);
  D.tongue(m3, 'MagSideTongueL', 'Frost', 'x', -1, -0.049, 0.0, -0.172, 0.09, 0.017, 4, 0.014);
  void m1; // MagT1: the mag stays bare at tier 1

  const fromMag = (v) => v.clone().applyAxisAngle(AX, RAKE);
  tierMark(X, root, 'Vapour1', 1, V(0, 0.07, -0.415));
  tierMark(X, root, 'Vapour2', 1, V(0, 0.12, -0.455));
  tierMark(X, root, 'Vapour3', 2, fromMag(V(0, -0.2, 0)));
  tierMark(X, root, 'Vapour4', 2, V(-0.015, -0.02, -0.36));
  tierMark(X, root, 'Vapour5', 3, V(0, 0.12, 0.115));
  tierMark(X, root, 'Glint1', 1, D.tipOf(cA[2]));
  tierMark(X, root, 'Glint2', 2, D.tipOf(cC[4]));
  tierMark(X, root, 'Glint3', 3, D.tipOf(cF[5]));
  tierMark(X, root, 'Glint4', 3, D.tipOf(cR[5]));
  tierMark(X, root, 'Glint5', 3, fromMag(gT[1].position.clone().add(V(-0.008, 0, 0))));
  tierMark(X, root, 'Glint6', 3, fromMag(D.tipOf(cM[5])));
  return root;
}

export const KIT = { IceDress_Pistol };
export { GUNS };
