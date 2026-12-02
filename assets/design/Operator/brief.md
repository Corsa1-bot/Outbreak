Build ONE character as a primitive kit file named operator-kit.js: the PLAYER model for DAWN (Roblox co-op first-person zombie survival, night, gritty). Our converter turns every Box/Cylinder/Sphere into a Roblox Part and builds the 15 R15 groups into an R15 rig (same pipeline as our zombies), so follow the format exactly.

LOOK: a Mortuus-style survivor soldier. Grounded, gritty modern military kit, worn and lived-in, chunky readable low-poly blocks (our zombies' style), NOT cartoony and NOT sci-fi. Muted greens (Ranger / RangerDark), Coyote tan gear, dark Webbing straps, Polymer hardware, ONE small warm Accent (an orange IR/ID patch on the shoulder or a cord), no text, no logos.

THE OPERATOR (about 5.2 studs tall, the same proportions as WALKER_D below):
- Head: a high-cut ballistic helmet as its own sub-group named "Helmet" inside the Head group (shell + cloth cover with seam plates, side rails, a rear counterweight pouch, an NVG shroud mount on the front, a strap under the chin); ballistic goggles pushed up onto the helmet front (Lens slot, strap round the shell); a balaclava/shemagh face covering up to the nose (Ranger/Coyote cloth with fold plates), visible tired eyes (Skin around them, small dark eyes, NO glow).
- UpperTorso: combat shirt (Ranger) with a raised mock collar and zipper strip; a PLATE CARRIER (Coyote) with front plate bag, cummerbund sides, shoulder straps with pads, three rifle mag pouches with bungee tops on the front (mags poking out), an admin pouch, a radio on the left shoulder strap with a short antenna, a tourniquet pouch; on the back a small assault pack/hydration carrier with molle rows.
- Arms: combat shirt sleeves with elbow pads and a shoulder pocket (the Accent patch here), rolled cuff at the wrist; HANDS in tactical gloves: olive fabric back with a padded back panel, a hard dark knuckle guard, darker leather fingertips and palm, a wrist strap (keep each Hand group inside its D box).
- LowerTorso: a battle belt (Webbing) with a buckle, a dump pouch, a holster stub on the right hip.
- Legs: cargo trousers (RangerDark) with thigh cargo pockets, knee pads (Polymer caps on Webbing straps), a drop-leg pouch on the right thigh; boots (Leather/coyote) with laces as thin plates, a thick sole and a toe cap.
- Worn but loved: a few lighter edge-wear plates, mud on the boots and knees (thin darker plates), creases as thin fold plates. ~140-220 parts.

FORMAT (strict, same as our zombie kits):
- Geometry ONLY with B / C / S from tools() (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling.
- Materials ONLY by PAL slot name. Copy the HELPERS below verbatim (PAL already has the operator slots).
- 1 unit = 1 stud, Y up, forward = -Z. The model uses rig(T, 'Operator', D) with D = WALKER_D (tune within +-10% if needed): 15 R15 part groups; every mesh's position is LOCAL to its group and centred on the group origin; each group's contents should fill roughly its D box (the bounds become the R15 part sizes), loose gear stays tight to the body.
- One function Operator(THREE) returning the rig root; end with: export const KIT = { Operator };
- Viewer: dark background, slow turntable, the Operator next to a plain grey 5.2-stud block for scale, plus a close-up of the head and of the chest rig. Show the part count.

Build it now in this order: copy the helpers, the Operator function, then the scene. Don't stop after copying the helpers.

HELPERS (copy verbatim):
```js
const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
  // new slots (kit 2)
  Bile: [0x9be03c, 0.45, 0], Core: [0xff5a1e, 0.4, 0], Tumor: [0xffb04a, 0.45, 0],
  Kevlar: [0x1c2433, 0.95, 0], Armor: [0x131924, 0.5, 0.1], Visor: [0x7fa3b8, 0.05, 0.2], Vein: [0x2b2232, 0.6, 0],
  // new slots (bosses kit)
  Stone: [0x5f6876, 0.95, 0], StoneDark: [0x363d48, 0.95, 0], StoneLight: [0x8892a2, 0.9, 0], Ember: [0xff7a2a, 0.5, 0],
  Void: [0xa77bff, 0.4, 0],
  // operator slots (player kit)
  Ranger: [0x3f4632, 0.95, 0], RangerDark: [0x2c3124, 0.95, 0], Coyote: [0x8a7652, 0.9, 0], Webbing: [0x4b4a3b, 0.9, 0],
  Lens: [0x2a3a2e, 0.1, 0.4], Accent: [0xc8641c, 0.6, 0],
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
// D: [w,h,d] per part. Builds 15 empty part groups in A-pose; contents are local, centred on group origin.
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

```
