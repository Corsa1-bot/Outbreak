Outbreak (Roblox co-op zombie wave survival, dark moody gas-station night map, first-person). Build a 3D primitive kit of 3 NEW wall-buy guns in EXACTLY the same code format as our existing Pistol (pasted below). Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: BoxGeometry, CylinderGeometry (equal radii) and SphereGeometry ONLY. No other geometry, no CSG, no textures.
- Materials ONLY through palette slots via the B/C/S helpers. Copy PAL + tools() verbatim and ADD these slots to PAL: Accent (per-gun colour accent, override per gun via tools(THREE, {Accent: 0xhex})), Furniture (stock/grip/handguard body colour, override per gun), Brass [0xb88e40, 0.35, 0.6], ShellRed [0x8e2a22, 0.6, 0].
- 1 unit = 1 stud, Y up, barrel points -Z. Same scale as the Pistol (its slide is 0.53 long). Real-ish proportions.
- Origin = centre of the PISTOL GRIP, exactly like the Pistol: grip body raked with the same RAKE (-0.26 about X), roughly 0.09 x 0.28 x 0.12, because the same right hand closes around it. Trigger + guard just ahead of it like the Pistol.
- Top-level groups (the converter keys on these names; contents in gun space like the Pistol):
  - Handle: everything fixed (receiver, barrel, stock, grip, rails, sights...).
  - Mag: the detachable magazine / box (drops out on reload). Not for the shotgun.
  - Pump (shotgun only): the fore-end that slides back+forward.
  - Bolt (SMG + MG): the charging handle that snaps back on a reload/each shot.
  - Markers (empty Object3D via X): Grip (0,0,0), Muzzle (end of the barrel, on the bore line), LeftGrip (where the centre of the LEFT palm wraps the handguard/pump, under the bore), EjectionPort (right side of the receiver where casings fly out).
- Iron sights: name the rear sight parts RearSight* and the front post FrontSight* (top of these = sight line, both centred on x=0, rear higher-or-equal than the bore). Front post ~0.016 wide.
- Style: match the Pistol exactly: chunky readable blocks, bevel strips, serrations, screws/pins as tiny cylinders, seams as thin darker plates sitting proud. NOT "simple shapes". Each gun must read apart instantly at a glance (silhouette + one colour accent), and look worn but loved.

1. SMG "HORNET" (~90-110 parts): compact 9mm SMG, MP5-family feel but our own design. Overall ~1.5 long with stock extended. Slim receiver with the classic cocking tube up front, hooded front sight ring, drum-style rear sight, slightly CURVED 30-round mag (Mag group, made of 3-4 angled blocks to fake the curve) ahead of the trigger, short barrel with a 3-lug muzzle, slim vertical foregrip under the handguard (LeftGrip marker on it), collapsible wire stock (two thin rails + butt pad). Polymer black body, Furniture = 0x2b2b2b, Accent = hazard yellow 0xd9a21b on the mag baseplate, grip insert, cocking handle tip, a stripe on the stock pad. Bolt group = the cocking handle on the left-front of the tube.
2. Pump shotgun "BREACHER" (~90-110 parts): 12-gauge pump, classic hunting/police pump feel. Overall ~2.6 long. Long barrel on top of a full-length magazine tube with an end cap, ribbed WOOD pump (Pump group; LeftGrip marker centred on it), WOOD stock with a black recoil pad and a pistol-grip wrist, steel receiver with a loading port underneath and ejection port on the right, bead front sight + a simple notch rear sight (RearSight*/FrontSight*), a SIDE SADDLE on the left of the receiver holding 4-6 RED shells with brass bases (ShellRed + Brass), sling swivels. Furniture = Wood 0x6b4a2e warm, Accent = 0x8e2a22 shells. No Mag group.
3. Machine gun "GRINDER" (~130-160 parts): belt-fed squad machine gun / LMG. Overall ~2.6 long, bulky. Big square receiver with a feed cover + hinge, carry handle on top of the barrel, perforated heat-shield over the barrel (rows of small blocks with gaps), flash hider with slots, FOLDED bipod under the front (two legs along the barrel), boxy ammo box under the receiver (Mag group) with a short visible BRASS belt of 6-8 rounds (Brass cylinders + steel links) going into the feed tray, skeleton or solid stock with a top rest, rear sight leaf + tall front post (RearSight*/FrontSight*), Bolt group = side charging handle. LeftGrip marker on the handguard just behind the bipod. Furniture = olive drab 0x4a5236, Accent = tan 0xa08a5a on the ammo box + stock pad.

After building, show all three plus our Pistol side by side (barrels pointing left, right side facing camera) on a dark background with a turntable, and a close-up of each.

Go ahead and build it now, in this order: copy PAL/tools + add slots, SMG, Shotgun, MG, then the side-by-side scene. Keep `export const KIT = { SMG, Shotgun, MG };` with those exact function names. Don't stop after copying the starter.

=== EXISTING KIT (style + format reference; copy PAL/tools verbatim) ===
// Outbreak Models — 3D asset kit. 1 unit = 1 stud, Y up, forward = -Z.
// Geometry: Box / Cylinder (equal radii) / Sphere only. Materials named by palette slot.
// Source: Claude Design project https://claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7

const PAL = {
  Skin: [0x6c7862, 0.9, 0], SkinDark: [0x485241, 0.95, 0], Flesh: [0x7a3934, 0.7, 0],
  Blood: [0x3a1110, 0.55, 0], Bone: [0xb0a68c, 0.8, 0], Teeth: [0xa29977, 0.6, 0],
  Eye: [0xd6cd78, 0.4, 0], Hair: [0x1c1a16, 1, 0], Cloth: [0x69665a, 1, 0],
  ClothDark: [0x393a33, 1, 0], Denim: [0x39424e, 0.95, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], Polymer: [0x2a2b29, 0.75, 0],
  Wood: [0x5a4532, 0.85, 0], Glass: [0x1b2632, 0.08, 0.3], Sleeve: [0x4b503e, 0.95, 0], Glove: [0x2b2926, 0.85, 0],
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

/* ---------------- 1. PISTOL ---------------- */
// Compact polymer striker pistol. Origin = centre of grip body (palm closes here). Bore y=0.12.
const RAKE = -0.26; // ~15deg grip rake (bottom back)
function Pistol(THREE) {
  const { B, C, G, X } = tools(THREE);
  const root = G(null, 'Pistol');
  const h = G(root, 'Handle');
  B(h, 'GripBody', 'Polymer', 0.09, 0.28, 0.12, 0, 0, 0, RAKE);
  const tx = G(h, 'GripTexture', 0, 0, 0, RAKE);
  B(tx, 'StippleLeft', 'SteelDark', 0.006, 0.15, 0.08, -0.047, -0.02, 0.005);
  B(tx, 'StippleRight', 'SteelDark', 0.006, 0.15, 0.08, 0.047, -0.02, 0.005);
  B(tx, 'StippleFront', 'SteelDark', 0.06, 0.15, 0.006, 0, -0.02, -0.062);
  B(h, 'Frame', 'Polymer', 0.092, 0.05, 0.44, 0, 0.06, -0.18);
  B(h, 'GuardBottom', 'Polymer', 0.03, 0.018, 0.13, 0, -0.02, -0.128);
  B(h, 'GuardFront', 'Polymer', 0.03, 0.055, 0.018, 0, 0.0075, -0.2);
  C(h, 'GuardCorner', 'Polymer', 0.017, 0.03, 0, -0.013, -0.192, 0, 0, PI / 2);
  B(h, 'GuardUndercut', 'Polymer', 0.075, 0.016, 0.03, 0, -0.016, -0.058, RAKE);
  B(h, 'Trigger', 'SteelDark', 0.02, 0.055, 0.018, 0, 0.015, -0.1, 0.2);
  B(h, 'TriggerSafety', 'Steel', 0.007, 0.035, 0.008, 0, 0.012, -0.112, 0.2);
  B(h, 'Beavertail', 'Polymer', 0.09, 0.025, 0.07, 0, 0.085, 0.07, 0.15);
  B(h, 'SlideStop', 'SteelDark', 0.008, 0.016, 0.07, -0.05, 0.075, -0.12);
  B(h, 'TakedownLever', 'SteelDark', 0.1, 0.012, 0.025, 0, 0.068, -0.215);
  const s = G(root, 'Slide', 0, 0.135, -0.165);
  B(s, 'SlideBody', 'Steel', 0.1, 0.1, 0.53);
  [0.195, 0.212, 0.229, 0.246].forEach((z, i) => B(s, 'RearSerration' + (i + 1), 'SteelDark', 0.106, 0.07, 0.008, 0, -0.005, z));
  [-0.17, -0.188].forEach((z, i) => B(s, 'FrontSerration' + (i + 1), 'SteelDark', 0.106, 0.07, 0.008, 0, -0.005, z));
  B(s, 'EjectionPort', 'Polymer', 0.062, 0.006, 0.12, 0.012, 0.048, -0.02);
  B(s, 'BarrelHood', 'Steel', 0.046, 0.008, 0.1, 0.008, 0.049, -0.018);
  B(s, 'FrontSight', 'SteelDark', 0.016, 0.024, 0.02, 0, 0.062, -0.245);
  B(s, 'RearSightLeft', 'SteelDark', 0.03, 0.026, 0.03, -0.026, 0.063, 0.24);
  B(s, 'RearSightRight', 'SteelDark', 0.03, 0.026, 0.03, 0.026, 0.063, 0.24);
  B(s, 'Extractor', 'SteelDark', 0.006, 0.014, 0.045, 0.052, 0.028, -0.02);
  B(s, 'StrikerBlock', 'SteelDark', 0.05, 0.05, 0.01, 0, 0.0, 0.27);
  C(s, 'Barrel', 'SteelDark', 0.022, 0.02, 0, -0.015, -0.27, PI / 2);
  const m = G(root, 'Mag', 0, 0, 0, RAKE);
  B(m, 'MagBody', 'SteelDark', 0.07, 0.26, 0.1);
  B(m, 'MagBase', 'Polymer', 0.098, 0.03, 0.13, 0, -0.155, 0.005);
  B(m, 'MagBaseLip', 'Polymer', 0.104, 0.012, 0.15, 0, -0.176, -0.002);
