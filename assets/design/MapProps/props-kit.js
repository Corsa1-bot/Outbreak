// Map 1 "Last Stop" props kit, built to assets/design/MapProps/brief.md (same primitives format as the Claude Design kits).
// Placeholder authored in-repo by Lane A while the 2nd account's Claude Design was at its usage limit;
// re-run the brief in "Outbreak Map 1 Props" and replace this file when it resets.
// 1 unit = 1 stud, Y up, front faces -Z. Floor props: origin = footprint centre at y=0. Wall props: origin = back-face centre.

const PAL = {
  Concrete: [0x6b6a64, 0.95, 0], ConcreteDark: [0x44433f, 0.95, 0], Tile: [0x8d8b80, 0.8, 0],
  MetalPaint: [0x5d6a6e, 0.6, 0.3], MetalDark: [0x2f3437, 0.55, 0.4], Steel: [0x8a8d90, 0.45, 0.4],
  Rust: [0x6e4630, 0.9, 0.1], Wood: [0x5a4532, 0.85, 0], WoodDark: [0x3b2d22, 0.9, 0],
  Plastic: [0xc9c4b4, 0.7, 0], PlasticDark: [0x2b2c2a, 0.75, 0], Rubber: [0x1d1d1d, 0.95, 0],
  Vinyl: [0x7a2a2a, 0.6, 0], Chrome: [0xb8bcc0, 0.25, 0.8], Glass: [0x2a3a44, 0.1, 0.2],
  Cardboard: [0x8b6f4a, 1, 0], Paper: [0xb9b39f, 1, 0], Trash: [0x1e2221, 0.9, 0],
  Red: [0xa3221c, 0.6, 0], Yellow: [0xb8902a, 0.6, 0], Teal: [0x3f6b66, 0.7, 0],
  Chalk: [0xd9d4c4, 1, 0], Tape: [0xc23b22, 0.7, 0],
  LampGlow: [0xffd9a0, 0.5, 0, true], TubeGlow: [0xdff5e8, 0.5, 0, true], NeonPink: [0xff4f8b, 0.5, 0, true],
  NeonRed: [0xff3b2f, 0.5, 0, true], NeonBlue: [0x4fc3ff, 0.5, 0, true], ScreenGlow: [0x9fe0c0, 0.5, 0, true],
};

const PI = Math.PI;

function tools(THREE) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [color, roughness, metalness, glow] = PAL[n];
      const o = { name: n, color, roughness, metalness };
      if (glow) { o.emissive = color; o.emissiveIntensity = 1; }
      if (n === 'Glass') { o.transparent = true; o.opacity = 0.45; }
      mats[n] = new THREE.MeshStandardMaterial(o);
    }
    return mats[n];
  };
  const add = (p, o, name, x, y, z, rx, ry, rz) => { o.name = name; o.position.set(x, y, z); o.rotation.set(rx, ry, rz); p.add(o); return o; };
  // box resting on y0 (bottom), centred on x/z
  const B = (p, name, m, x, y0, z, w, h, d, ry = 0, rx = 0, rz = 0) =>
    add(p, new THREE.Mesh(new THREE.BoxGeometry(w, h, d), M(m)), name, x, y0 + h / 2, z, rx, ry, rz);
  // vertical cylinder resting on y0; rz = PI/2 lays it along X, rx = PI/2 along Z (then y0 is its centre)
  const C = (p, name, m, x, y0, z, r, h, rx = 0, rz = 0) =>
    add(p, new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 16), M(m)), name, x, rx || rz ? y0 : y0 + h / 2, z, rx, 0, rz);
  const S = (p, name, m, x, y, z, r, sx = 1, sy = 1, sz = 1) => {
    const o = add(p, new THREE.Mesh(new THREE.SphereGeometry(r, 12, 8), M(m)), name, x, y, z, 0, 0, 0);
    o.scale.set(sx, sy, sz); return o;
  };
  const G = (p, name) => { const g = new THREE.Group(); g.name = name; if (p) p.add(g); return g; };
  const X = (p, name, x, y, z) => { const o = new THREE.Object3D(); o.name = name; o.position.set(x, y, z); p.add(o); return o; };
  const prop = (name) => { const root = G(null, name); return { root, body: G(root, 'Body') }; };
  // rows of blocky products along a shelf
  const goods = (p, x0, x1, y0, z, depth) => {
    const slots = ['Cardboard', 'Red', 'Teal', 'Yellow', 'Plastic'];
    let i = 0;
    for (let x = x0 + 0.5; x < x1 - 0.4; x += 1.1, i++) {
      const h = 0.7 + (i % 3) * 0.25;
      B(p, 'Goods', slots[(i * 7 + Math.round(y0 * 3)) % slots.length], x, y0, z, 0.9, h, depth);
    }
  };
  return { THREE, M, B, C, S, G, X, prop, goods };
}

/* ---------------- Shop ---------------- */
function ShopShelf(THREE) {
  const { B, prop, goods } = tools(THREE), { root, body } = prop('ShopShelf');
  B(body, 'Base', 'MetalDark', 0, 0, 0, 8, 0.4, 2.5);
  B(body, 'Spine', 'MetalPaint', 0, 0.4, 0, 8, 4.1, 0.2);
  for (const x of [-4, 4]) B(body, 'EndCap', 'MetalPaint', x, 0, 0, 0.2, 4.5, 2.5);
  for (const y of [1.6, 3]) for (const z of [-0.7, 0.7]) B(body, 'Shelf', 'MetalPaint', 0, y, z, 7.8, 0.12, 1.1);
  for (const y of [0.4, 1.72, 3.12]) for (const z of [-0.7, 0.7]) goods(body, -3.9, 3.9, y, z, 0.8);
  return root;
}
function ShopShelfWall(THREE) {
  const { B, prop, goods } = tools(THREE), { root, body } = prop('ShopShelfWall');
  B(body, 'Back', 'MetalPaint', 0, 0, -0.1, 8, 7, 0.2);
  for (const x of [-4, 4]) B(body, 'Side', 'MetalPaint', x, 0, -1, 0.2, 7, 2);
  for (const y of [0.3, 2, 3.7, 5.4]) { B(body, 'Shelf', 'MetalPaint', 0, y, -1, 7.8, 0.12, 1.8); goods(body, -3.9, 3.9, y + 0.12, -1.1, 1.2); }
  return root;
}
function DrinksFridge(THREE) {
  const { B, G, X, prop } = tools(THREE), { root, body } = prop('DrinksFridge');
  B(body, 'Cabinet', 'MetalDark', 0, 0, 0.2, 9, 8, 2.6);
  B(body, 'Base', 'PlasticDark', 0, 0, -1.2, 9, 0.6, 0.4);
  const bottles = ['Red', 'Teal', 'Yellow', 'Plastic'];
  for (let r = 0; r < 4; r++) for (let d = 0; d < 3; d++) B(body, 'Bottles', bottles[(r + d) % 4], -3 + d * 3, 0.9 + r * 1.6, -0.6, 2.6, 1.1, 0.8);
  for (const x of [-3, 0, 3]) {
    B(body, 'Door', 'Glass', x, 0.6, -1.15, 2.9, 6.8, 0.1);
    B(body, 'Handle', 'Chrome', x + 1.15, 3, -1.3, 0.12, 1.6, 0.15);
  }
  const g = G(root, 'Glow');
  B(g, 'TopStrip', 'TubeGlow', 0, 7.5, -1.12, 8.6, 0.3, 0.1);
  X(root, 'Light', 0, 6.5, -0.8);
  X(root, 'Sound', 0, 7.5, 0);
  return root;
}
function ShopCounter(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('ShopCounter');
  B(body, 'FrontBody', 'MetalPaint', -1, 0, 0, 8, 3.3, 2.6);
  B(body, 'SideBody', 'MetalPaint', 3.6, 0, 2.2, 2.6, 3.3, 4.4);
  B(body, 'TopFront', 'Wood', -1, 3.3, 0, 8.2, 0.2, 3);
  B(body, 'TopSide', 'Wood', 3.6, 3.3, 2.2, 3, 0.2, 4.8);
  B(body, 'KickPlate', 'MetalDark', -1, 0, -1.33, 8, 0.5, 0.05);
  B(body, 'Stripe', 'Red', -1, 2.4, -1.33, 8, 0.25, 0.05);
  return root;
}
function Register(THREE) {
  const { B, G, prop } = tools(THREE), { root, body } = prop('Register');
  B(body, 'Base', 'PlasticDark', 0, 0, 0, 1.4, 0.5, 1.2);
  B(body, 'Keys', 'Plastic', 0, 0.5, -0.25, 1.2, 0.15, 0.6, 0, 0.25);
  B(body, 'Drawer', 'MetalDark', 0, 0, -0.62, 1.3, 0.35, 0.05);
  B(body, 'ScreenPost', 'PlasticDark', 0, 0.5, 0.35, 0.2, 0.6, 0.2);
  B(body, 'Reader', 'PlasticDark', 0.95, 0, -0.2, 0.4, 0.45, 0.6, 0, -0.3);
  const g = G(root, 'Glow');
  B(g, 'Screen', 'ScreenGlow', 0, 1.05, 0.3, 0.9, 0.55, 0.1, 0, -0.2);
  return root;
}
function CounterRack(THREE) {
  const { B, prop, goods } = tools(THREE), { root, body } = prop('CounterRack');
  B(body, 'Frame', 'MetalDark', 0, 0, 0.35, 2, 2, 0.15);
  for (const y of [0.1, 0.8, 1.4]) { B(body, 'Tier', 'MetalPaint', 0, y, -0.1, 2, 0.08, 0.9); goods(body, -1, 1, y + 0.08, -0.1, 0.5); }
  return root;
}
function CeilingTube(THREE) {
  // origin = top centre: the fixture hangs down -Y from the ceiling
  const { B, G, X, prop } = tools(THREE), { root, body } = prop('CeilingTube');
  B(body, 'Housing', 'Plastic', 0, -0.25, 0, 6, 0.25, 1);
  for (const x of [-2.4, 2.4]) B(body, 'Cap', 'MetalPaint', x, -0.4, 0, 0.3, 0.2, 0.9);
  const g = G(root, 'Glow');
  for (const z of [-0.22, 0.22]) B(g, 'Tube', 'TubeGlow', 0, -0.4, z, 4.6, 0.15, 0.15);
  X(root, 'Light', 0, -0.8, 0);
  X(root, 'Sound', 0, -0.3, 0);
  return root;
}
function IceChest(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('IceChest');
  B(body, 'Box', 'Plastic', 0, 0.2, 0, 5, 3, 2.5);
  B(body, 'Lid', 'Plastic', 0, 3.2, 0.05, 5.1, 0.3, 2.6);
  B(body, 'Stripe', 'Teal', 0, 1.5, -1.27, 5, 0.6, 0.05);
  B(body, 'Plinth', 'PlasticDark', 0, 0, 0, 4.8, 0.2, 2.3);
  for (const x of [-1.2, 0, 1.2]) B(body, 'Letter', 'Teal', x, 2.3, -1.27, 0.7, 0.7, 0.04);
  return root;
}
function Atm(THREE) {
  const { B, G, prop } = tools(THREE), { root, body } = prop('Atm');
  B(body, 'Body', 'MetalPaint', 0, 0, 0, 2.5, 6, 2);
  B(body, 'Hood', 'MetalDark', 0, 4.6, -1.1, 2.3, 0.3, 0.6);
  B(body, 'Keypad', 'PlasticDark', 0, 2.8, -1.05, 1, 0.6, 0.15, 0, -0.4);
  B(body, 'Slot', 'MetalDark', 0, 3.6, -1.02, 1.2, 0.12, 0.1);
  B(body, 'Band', 'Teal', 0, 5.4, -1.02, 2.5, 0.4, 0.05);
  const g = G(root, 'Glow');
  B(g, 'Screen', 'ScreenGlow', 0, 3.8, -1.03, 1.4, 0.8, 0.05);
  return root;
}
function MopBucket(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('MopBucket');
  B(body, 'Bucket', 'Yellow', 0, 0.3, 0, 1.6, 1.2, 1.2);
  B(body, 'Wringer', 'Yellow', 0.45, 1.5, 0, 0.6, 0.6, 1);
  for (const [x, z] of [[-0.6, -0.4], [0.6, -0.4], [-0.6, 0.4], [0.6, 0.4]]) C(body, 'Wheel', 'Rubber', x, 0, z, 0.15, 0.3);
  C(body, 'MopHandle', 'Wood', -0.3, 2.6, 0, 0.06, 4.5, 0, 0.15);
  return root;
}

/* ---------------- Garage ---------------- */
function CarLift(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('CarLift');
  for (const x of [-6.5, 6.5]) {
    B(body, 'BasePlate', 'MetalDark', x, 0, 0, 1.6, 0.2, 1.6);
    B(body, 'Post', 'MetalPaint', x, 0.2, 0, 1, 8.8, 1);
    B(body, 'Carriage', 'MetalDark', x, 4.2, 0, 1.2, 1, 1.2);
    for (const z of [-1.8, 1.8]) B(body, 'Arm', 'Yellow', x * 0.82, 4.4, z, 2.6, 0.3, 0.5);
    for (let i = 0; i < 4; i++) B(body, 'Stripe', i % 2 ? 'Red' : 'Yellow', x, 0.6 + i * 0.5, -0.52, 1, 0.5, 0.05);
  }
  B(body, 'TopBar', 'MetalPaint', 0, 8.6, 0, 14, 0.4, 0.6);
  return root;
}
function LiftCar(THREE) {
  // origin = bottom of the body (it sits on the lift arms)
  const { B, C, G, prop } = tools(THREE), { root, body } = prop('LiftCar');
  B(body, 'Floor', 'MetalDark', 0, 0, 0, 12.6, 0.4, 6.2);
  B(body, 'Lower', 'Teal', 0, 0.4, 0, 13, 1.8, 6.4);
  B(body, 'Hood', 'Teal', -4.2, 2.2, 0, 4.4, 0.5, 6.2);
  B(body, 'Cabin', 'Teal', 1.3, 2.2, 0, 7.6, 2.3, 6);
  B(body, 'Roof', 'Teal', 1.5, 4.5, 0, 6.4, 0.3, 5.6);
  B(body, 'Windshield', 'Glass', -2.6, 2.6, 0, 0.2, 2, 5.4, 0, 0, -0.5);
  B(body, 'RearGlass', 'Glass', 5.1, 2.6, 0, 0.2, 1.9, 5.4, 0, 0, 0.35);
  for (const z of [-3.05, 3.05]) {
    B(body, 'SideGlassF', 'Glass', -0.2, 2.6, z, 2.6, 1.6, 0.1);
    B(body, 'SideGlassR', 'Glass', 3, 2.6, z, 2.6, 1.6, 0.1);
    B(body, 'Pillar', 'Teal', 1.4, 2.4, z, 0.4, 2, 0.15);
    B(body, 'DoorLine', 'MetalDark', 1.4, 0.5, z * 1.02, 0.08, 1.7, 0.05);
    B(body, 'Handle', 'Chrome', 0.3, 1.8, z * 1.04, 0.5, 0.12, 0.08);
  }
  B(body, 'RustDoor', 'Rust', -0.6, 0.5, 3.12, 3.8, 1.6, 0.1);
  B(body, 'BumperF', 'PlasticDark', -6.6, 0.3, 0, 0.4, 0.8, 6.2);
  B(body, 'BumperR', 'PlasticDark', 6.6, 0.3, 0, 0.4, 0.8, 6.2);
  B(body, 'Grille', 'MetalDark', -6.55, 1, 0, 0.1, 0.6, 2.6);
  B(body, 'TailL', 'Red', 6.55, 1.4, -2.4, 0.1, 0.5, 1);
  B(body, 'TailR', 'Red', 6.55, 1.4, 2.4, 0.1, 0.5, 1);
  B(body, 'Mirror', 'Teal', -2.2, 2.7, -3.35, 0.5, 0.35, 0.3);
  B(body, 'Mirror', 'Teal', -2.2, 2.7, 3.35, 0.5, 0.35, 0.3);
  for (const x of [-4.2, 4.2]) for (const z of [-3, 3]) {
    C(body, 'Wheel', 'Rubber', x, 0.4, z, 1.2, 0.9, PI / 2);
    C(body, 'Hub', 'Steel', x, 0.4, z * 1.12, 0.5, 0.15, PI / 2);
  }
  const g = G(root, 'Glow');
  B(g, 'HeadL', 'LampGlow', -6.55, 1.4, -2.3, 0.1, 0.5, 1.1);
  B(g, 'HeadR', 'LampGlow', -6.55, 1.4, 2.3, 0.1, 0.5, 1.1);
  return root;
}
function ToolChest(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('ToolChest');
  B(body, 'Cabinet', 'Red', 0, 0.4, 0, 4, 3.6, 2);
  B(body, 'TopBox', 'Red', 0, 4, 0.1, 3.8, 1, 1.8);
  for (let i = 0; i < 5; i++) {
    B(body, 'DrawerLine', 'MetalDark', 0, 0.9 + i * 0.7, -1.01, 3.8, 0.06, 0.05);
    B(body, 'Handle', 'Chrome', 0, 1.15 + i * 0.7, -1.06, 2.4, 0.1, 0.08);
  }
  for (const x of [-1.6, 1.6]) for (const z of [-0.7, 0.7]) C(body, 'Caster', 'Rubber', x, 0, z, 0.2, 0.4);
  return root;
}
function Workbench(THREE) {
  // wall prop: origin = back-face centre
  const { B, C, prop } = tools(THREE), { root, body } = prop('Workbench');
  B(body, 'Top', 'WoodDark', 0, 3.2, -1.5, 8, 0.3, 3);
  for (const x of [-3.7, 3.7]) for (const z of [-0.3, -2.7]) B(body, 'Leg', 'MetalDark', x, 0, z, 0.3, 3.2, 0.3);
  B(body, 'Shelf', 'WoodDark', 0, 0.8, -1.5, 7.6, 0.2, 2.6);
  B(body, 'Pegboard', 'Cardboard', 0, 3.5, -0.08, 8, 3.5, 0.15);
  B(body, 'Vice', 'MetalPaint', 3, 3.5, -2.5, 0.8, 0.6, 1);
  B(body, 'Hammer', 'WoodDark', -2.5, 5, -0.2, 0.15, 1.4, 0.1);
  B(body, 'HammerHead', 'Steel', -2.5, 6.2, -0.2, 0.6, 0.25, 0.2);
  B(body, 'Wrench', 'Steel', -1, 4.6, -0.2, 0.2, 1.6, 0.08);
  B(body, 'Saw', 'Steel', 1, 4.4, -0.2, 1.6, 0.6, 0.05);
  C(body, 'Can', 'Red', -3, 3.5, -1.5, 0.3, 0.7);
  return root;
}
function OilDrum(THREE) {
  const { C, prop } = tools(THREE), { root, body } = prop('OilDrum');
  C(body, 'Drum', 'Rust', 0, 0, 0, 1.1, 3);
  for (const y of [0.9, 2.1]) C(body, 'Rib', 'MetalPaint', 0, y, 0, 1.13, 0.12);
  C(body, 'Lid', 'MetalDark', 0, 3, 0, 1.05, 0.05);
  return root;
}
function OilDrumStack(THREE) {
  const { C, prop } = tools(THREE), { root, body } = prop('OilDrumStack');
  for (const [x, z, slot] of [[-1.15, 0, 'Rust'], [1.15, 0, 'MetalPaint']]) {
    C(body, 'Drum', slot, x, 0, z, 1.1, 3);
    for (const y of [0.9, 2.1]) C(body, 'Rib', 'MetalDark', x, y, z, 1.13, 0.12);
  }
  C(body, 'LyingDrum', 'Rust', 0, 1.1, -2.4, 1.1, 3, 0, PI / 2);
  C(body, 'LyingRib', 'MetalDark', -0.6, 1.1, -2.4, 1.13, 0.12, 0, PI / 2);
  C(body, 'LyingRib', 'MetalDark', 0.6, 1.1, -2.4, 1.13, 0.12, 0, PI / 2);
  return root;
}
function TireStack(THREE) {
  const { C, prop } = tools(THREE), { root, body } = prop('TireStack');
  for (let i = 0; i < 3; i++) {
    C(body, 'Tire', 'Rubber', i * 0.15, i * 0.8, 0, 1.3, 0.8);
    C(body, 'Hole', 'PlasticDark', i * 0.15, i * 0.8 + 0.79, 0, 0.7, 0.03);
  }
  return root;
}
function WorkLamp(THREE) {
  const { B, C, G, X, prop } = tools(THREE), { root, body } = prop('WorkLamp');
  for (let i = 0; i < 3; i++) B(body, 'Leg', 'MetalDark', Math.cos(i * 2.1) * 0.8, 0, Math.sin(i * 2.1) * 0.8, 0.15, 0.15, 1.6, i * 2.1);
  C(body, 'Pole', 'MetalDark', 0, 0, 0, 0.08, 5.6);
  B(body, 'Clamp', 'Yellow', 0, 5.3, 0, 0.4, 0.4, 0.4);
  B(body, 'Shade', 'Yellow', 0, 5.4, -0.5, 1, 0.8, 0.9, 0, 0.5);
  const g = G(root, 'Glow');
  B(g, 'Bulb', 'LampGlow', 0, 5.35, -0.9, 0.6, 0.4, 0.3, 0, 0.5);
  X(root, 'Light', 0, 5.3, -1);
  return root;
}
function GarageShelf(THREE) {
  const { B, prop, goods } = tools(THREE), { root, body } = prop('GarageShelf');
  for (const x of [-3.9, 3.9]) for (const z of [-0.9, 0.9]) B(body, 'Upright', 'MetalPaint', x, 0, z, 0.2, 7, 0.2);
  for (const y of [0.3, 2.6, 4.9, 6.8]) B(body, 'Deck', 'MetalDark', 0, y, 0, 8, 0.15, 2);
  goods(body, -3.8, 3.8, 0.45, 0, 1.4);
  goods(body, -3.8, 0, 2.75, 0, 1.2);
  B(body, 'Battery', 'PlasticDark', 2, 2.75, 0, 1.4, 1, 0.9);
  B(body, 'Terminal', 'Red', 1.6, 3.75, 0, 0.2, 0.2, 0.2);
  goods(body, -3.8, 3.8, 5.05, 0, 1.4);
  return root;
}
function Jack(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('Jack');
  B(body, 'Frame', 'Red', 0, 0.2, 0, 1.4, 0.6, 3);
  B(body, 'Arm', 'Red', 0, 0.6, -1.2, 0.6, 0.4, 1.6, 0, 0.3);
  C(body, 'Saddle', 'MetalDark', 0, 0.9, -1.9, 0.35, 0.2);
  C(body, 'Handle', 'MetalDark', 0, 1.5, 2.2, 0.08, 2.4, 0.9);
  for (const x of [-0.7, 0.7]) C(body, 'Wheel', 'Rubber', x, 0.2, 1.1, 0.25, 0.2, 0, PI / 2);
  return root;
}

/* ---------------- Forecourt ---------------- */
function FuelPump(THREE) {
  const { B, C, G, prop } = tools(THREE), { root, body } = prop('FuelPump');
  B(body, 'Plinth', 'ConcreteDark', 0, 0, 0, 2.5, 0.4, 2);
  B(body, 'Lower', 'Red', 0, 0.4, 0, 2.3, 3.4, 1.8);
  B(body, 'Head', 'MetalPaint', 0, 3.8, 0, 2.5, 2.2, 1.9); // not white: the canopy spots blow white out
  B(body, 'Cap', 'Red', 0, 6, 0, 2.6, 0.5, 2);
  B(body, 'PriceStrip', 'PlasticDark', 0, 5.2, -0.97, 2.2, 0.5, 0.05);
  B(body, 'Holster', 'MetalDark', 1.3, 2.4, -0.3, 0.3, 0.8, 0.6);
  B(body, 'Nozzle', 'PlasticDark', 1.45, 2.9, -0.3, 0.2, 0.6, 0.25, 0, 0.4);
  C(body, 'Hose', 'Rubber', 1.4, 1.8, -0.3, 0.1, 2.6, 0, 0.2);
  B(body, 'Stripe', 'Plastic', 0, 1.6, -0.92, 2.3, 0.3, 0.05);
  const g = G(root, 'Glow');
  B(g, 'Display', 'ScreenGlow', 0, 4.3, -0.97, 1.6, 0.9, 0.05);
  return root;
}
function PumpIsland(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('PumpIsland');
  B(body, 'Slab', 'Concrete', 0, 0, 0, 12, 0.6, 3);
  B(body, 'Edge', 'Yellow', 0, 0.6, -1.45, 12, 0.05, 0.1);
  B(body, 'Edge', 'Yellow', 0, 0.6, 1.45, 12, 0.05, 0.1);
  for (const x of [-5.6, 5.6]) { C(body, 'Bollard', 'Yellow', x, 0.6, 0, 0.4, 3); C(body, 'BollardBand', 'PlasticDark', x, 2.6, 0, 0.42, 0.3); }
  return root;
}
function CanopyLight(THREE) {
  // origin = top centre, set into the canopy underside
  const { B, G, X, prop } = tools(THREE), { root, body } = prop('CanopyLight');
  B(body, 'Frame', 'MetalDark', 0, -0.3, 0, 3, 0.3, 3);
  const g = G(root, 'Glow');
  B(g, 'Lens', 'LampGlow', 0, -0.35, 0, 2.5, 0.06, 2.5);
  X(root, 'Light', 0, -0.6, 0);
  return root;
}
function StationSign(THREE) {
  const { B, G, X, prop } = tools(THREE), { root, body } = prop('StationSign');
  for (const x of [-1.2, 1.2]) B(body, 'Pole', 'MetalDark', x, 0, 0, 0.4, 10, 0.4);
  B(body, 'Panel', 'Red', 0, 10, 0, 4, 3.6, 0.9);
  B(body, 'BoardFrame', 'MetalDark', 0, 13.6, 0, 4, 0.2, 0.9);
  // "LAST STOP GAS" as chunky block letters on the panel front (3 lines of simplified glyph bars)
  const letters = (y, n) => { for (let i = 0; i < n; i++) B(body, 'Letter', 'Plastic', -1.6 + (i + 0.5) * (3.2 / n), y, -0.47, 3.2 / n - 0.15, 0.7, 0.06); };
  letters(12.5, 4); letters(11.5, 4); letters(10.4, 3);
  B(body, 'PriceBoard', 'PlasticDark', 0, 6.6, 0, 3.6, 3.2, 0.7);
  for (let r = 0; r < 3; r++) for (let d = 0; d < 3; d++) B(body, 'Digit', 'Plastic', 0.4 + d * 0.8, 6.9 + r * 1, -0.37, 0.6, 0.75, 0.05);
  for (let r = 0; r < 3; r++) B(body, 'Grade', ['Red', 'Yellow', 'Teal'][r], -1.1, 6.9 + r * 1, -0.37, 1, 0.75, 0.05);
  const g = G(root, 'Glow');
  B(g, 'Backlight', 'LampGlow', 0, 13.2, -0.45, 3.6, 0.15, 0.05);
  X(root, 'Light', 0, 12, -1.5);
  return root;
}
function TrashCan(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('TrashCan');
  C(body, 'Can', 'MetalPaint', 0, 0, 0, 1, 3.2);
  C(body, 'Lid', 'MetalDark', 0, 3.2, 0, 1.05, 0.3);
  B(body, 'Bucket', 'Teal', 1.1, 1.6, 0, 0.6, 1, 0.8);
  B(body, 'Squeegee', 'PlasticDark', 1.15, 2.6, 0, 0.1, 1.2, 0.5);
  return root;
}
function AirMachine(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('AirMachine');
  B(body, 'Body', 'Red', 0, 0, 0, 2, 4, 1.5);
  B(body, 'Panel', 'Plastic', 0, 2.6, -0.77, 1.6, 1, 0.05);
  B(body, 'CoinBox', 'MetalDark', 0, 1.8, -0.8, 0.6, 0.5, 0.1);
  C(body, 'HoseCoil', 'Rubber', 1.05, 2, 0, 0.4, 0.2, 0, PI / 2);
  return root;
}
function TrafficCone(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('TrafficCone');
  B(body, 'Base', 'Red', 0, 0, 0, 1.3, 0.15, 1.3);
  [0.45, 0.35, 0.25, 0.15].forEach((r, i) => C(body, 'Cone', i === 1 ? 'Plastic' : 'Red', 0, 0.15 + i * 0.5, 0, r, 0.5));
  return root;
}
function Bollard(THREE) {
  const { C, prop } = tools(THREE), { root, body } = prop('Bollard');
  C(body, 'Post', 'Yellow', 0, 0, 0, 0.4, 3);
  C(body, 'Band', 'PlasticDark', 0, 2.3, 0, 0.42, 0.3);
  return root;
}

/* ---------------- Diner ---------------- */
function DinerBooth(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('DinerBooth');
  for (const s of [-1, 1]) {
    B(body, 'SeatBase', 'WoodDark', 0, 0, s * 2.6, 6, 1.4, 1.8);
    B(body, 'Seat', 'Vinyl', 0, 1.4, s * 2.5, 6, 0.4, 1.9);
    B(body, 'Back', 'Vinyl', 0, 1.4, s * 3.3, 6, 2.6, 0.5);
    B(body, 'Trim', 'Chrome', 0, 4, s * 3.3, 6, 0.1, 0.55);
  }
  C(body, 'TablePost', 'Chrome', 0, 0, 0, 0.2, 2.6);
  B(body, 'TableTop', 'Wood', 0, 2.6, 0, 5, 0.2, 2.4);
  B(body, 'TableEdge', 'Chrome', 0, 2.55, 0, 5.1, 0.1, 2.5);
  return root;
}
function DinerCounter(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('DinerCounter');
  B(body, 'Body', 'Vinyl', 0, 0, 0.2, 14, 3.2, 2.6);
  B(body, 'Top', 'Tile', 0, 3.2, 0, 14.2, 0.25, 3);
  B(body, 'TrimTop', 'Chrome', 0, 3.1, -1.5, 14.2, 0.12, 0.08);
  B(body, 'TrimLow', 'Chrome', 0, 0.4, -1.12, 14, 0.15, 0.08);
  B(body, 'Kick', 'MetalDark', 0, 0, -1.1, 14, 0.4, 0.05);
  B(body, 'CaseBase', 'Chrome', -4, 3.45, 0, 2.6, 0.15, 1.6);
  B(body, 'CaseGlass', 'Glass', -4, 3.6, 0, 2.4, 1.4, 1.4);
  B(body, 'Pie', 'Yellow', -4.4, 3.7, 0, 0.8, 0.3, 0.8);
  B(body, 'Pie', 'Red', -3.5, 3.7, 0.2, 0.8, 0.3, 0.8);
  B(body, 'NapkinRow', 'Plastic', 3, 3.45, 0, 0.5, 0.5, 0.4);
  return root;
}
function BarStool(THREE) {
  const { C, prop } = tools(THREE), { root, body } = prop('BarStool');
  C(body, 'Foot', 'Chrome', 0, 0, 0, 0.7, 0.15);
  C(body, 'Post', 'Chrome', 0, 0.15, 0, 0.12, 2.3);
  C(body, 'FootRing', 'Chrome', 0, 1, 0, 0.5, 0.08);
  C(body, 'Seat', 'Vinyl', 0, 2.45, 0, 0.75, 0.4);
  return root;
}
function Jukebox(THREE) {
  const { B, C, G, X, prop } = tools(THREE), { root, body } = prop('Jukebox');
  B(body, 'Body', 'WoodDark', 0, 0, 0, 3, 4, 2);
  C(body, 'Dome', 'WoodDark', 0, 4, 0, 1.5, 2, PI / 2);
  B(body, 'Window', 'Glass', 0, 2.2, -1.02, 2, 1.3, 0.05);
  B(body, 'Grille', 'Chrome', 0, 0.5, -1.02, 2.2, 1.2, 0.05);
  for (let i = 0; i < 4; i++) B(body, 'GrilleBar', 'MetalDark', -0.8 + i * 0.53, 0.55, -1.06, 0.1, 1.1, 0.05);
  B(body, 'Records', 'PlasticDark', 0, 2.4, -0.7, 1.6, 0.8, 0.6);
  const g = G(root, 'Glow');
  for (const x of [-1.45, 1.45]) B(g, 'SideNeon', 'NeonPink', x, 0.3, -1.02, 0.15, 3.6, 0.1);
  B(g, 'ArchNeon', 'NeonBlue', 0, 4.9, -1.05, 2.6, 0.2, 0.1);
  B(g, 'ArchNeon2', 'NeonPink', 0, 4.4, -1.05, 2.8, 0.15, 0.1);
  X(root, 'Light', 0, 3, -1.6);
  X(root, 'Sound', 0, 2, 0);
  return root;
}
function NeonOwlSign(THREE) {
  const { B, G, X, prop } = tools(THREE), { root, body } = prop('NeonOwlSign');
  B(body, 'Frame', 'MetalDark', 0, 0, 0, 12, 7, 0.6);
  for (const x of [-5, 5]) B(body, 'Leg', 'MetalDark', x, -2, 0.2, 0.4, 2, 0.4);
  const g = G(root, 'Glow');
  // owl head on the left: outline bars, two round eyes, beak
  B(g, 'OwlTop', 'NeonRed', -3.6, 6, -0.35, 3.2, 0.25, 0.1);
  B(g, 'OwlBottom', 'NeonRed', -3.6, 1, -0.35, 3.2, 0.25, 0.1);
  B(g, 'OwlLeft', 'NeonRed', -5.2, 1, -0.35, 0.25, 5.25, 0.1);
  B(g, 'OwlRight', 'NeonRed', -2, 1, -0.35, 0.25, 5.25, 0.1);
  B(g, 'EarL', 'NeonRed', -4.9, 6.2, -0.35, 0.25, 0.8, 0.1, 0, 0, 0.5);
  B(g, 'EarR', 'NeonRed', -2.3, 6.2, -0.35, 0.25, 0.8, 0.1, 0, 0, -0.5);
  B(g, 'EyeL', 'NeonBlue', -4.3, 3.6, -0.36, 1, 1, 0.1);
  B(g, 'EyeR', 'NeonBlue', -2.9, 3.6, -0.36, 1, 1, 0.1);
  B(g, 'Beak', 'NeonRed', -3.6, 2.6, -0.36, 0.4, 0.6, 0.1);
  // "NITE" / "OWL" block letters on the right
  for (let i = 0; i < 4; i++) B(g, 'LetterNITE', 'NeonPink', -0.6 + i * 1.5, 4, -0.35, 1.1, 1.8, 0.1);
  for (let i = 0; i < 3; i++) B(g, 'LetterOWL', 'NeonPink', 0.1 + i * 1.7, 1.2, -0.35, 1.3, 1.8, 0.1);
  X(root, 'Light', 0, 3.5, -2);
  X(root, 'Sound', 0, 3.5, -0.5);
  return root;
}
function DinerPendant(THREE) {
  // origin = top: hangs down -Y
  const { C, G, X, prop } = tools(THREE), { root, body } = prop('DinerPendant');
  C(body, 'Cord', 'PlasticDark', 0, -2.5, 0, 0.04, 2.5);
  C(body, 'ShadeTop', 'Red', 0, -2.9, 0, 0.35, 0.4);
  C(body, 'ShadeMid', 'Red', 0, -3.3, 0, 0.6, 0.4);
  C(body, 'ShadeLow', 'Red', 0, -3.6, 0, 0.85, 0.3);
  const g = G(root, 'Glow');
  C(g, 'Bulb', 'LampGlow', 0, -3.75, 0, 0.5, 0.1);
  X(root, 'Light', 0, -4, 0);
  return root;
}
function NapkinSet(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('NapkinSet');
  B(body, 'NapkinBox', 'Chrome', 0, 0, 0, 0.35, 0.3, 0.25);
  C(body, 'Salt', 'Plastic', 0.3, 0, -0.1, 0.06, 0.25);
  C(body, 'Pepper', 'PlasticDark', 0.42, 0, -0.1, 0.06, 0.25);
  C(body, 'Ketchup', 'Red', -0.35, 0, 0, 0.08, 0.45);
  return root;
}
function MenuBoard(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('MenuBoard');
  B(body, 'Board', 'PlasticDark', 0, 0, -0.1, 6, 3, 0.2);
  B(body, 'Frame', 'Chrome', 0, 2.9, -0.15, 6.1, 0.15, 0.2);
  B(body, 'Title', 'Red', 0, 2.3, -0.22, 3, 0.4, 0.05);
  for (let r = 0; r < 4; r++) for (const x of [-1.6, 1.6]) {
    B(body, 'Line', 'Paper', x, 0.4 + r * 0.45, -0.22, 2.2, 0.2, 0.05);
    B(body, 'Price', 'Yellow', x + 1.3, 0.4 + r * 0.45, -0.22, 0.3, 0.2, 0.05);
  }
  return root;
}

/* ---------------- Buyables / shells ---------------- */
function MysteryBox(THREE) {
  const { B, G, X, prop } = tools(THREE), { root, body } = prop('MysteryBox');
  B(body, 'Crate', 'Wood', 0, 0, 0, 5, 2.2, 2.5);
  for (let i = 0; i < 3; i++) B(body, 'Plank', 'WoodDark', 0, 0.3 + i * 0.7, -1.27, 4.8, 0.08, 0.05);
  for (const x of [-2.45, 2.45]) for (const z of [-1.2, 1.2]) B(body, 'Corner', 'Chrome', x, 0, z, 0.2, 2.25, 0.2);
  B(body, 'Band', 'Red', 0, 0.9, -1.28, 5, 0.4, 0.04);
  B(body, 'BandBack', 'Red', 0, 0.9, 1.28, 5, 0.4, 0.04);
  const lid = G(root, 'Lid');
  B(lid, 'LidBoard', 'Wood', 0, 2.2, 0, 5.1, 0.3, 2.6);
  B(lid, 'LidTrim', 'Chrome', 0, 2.5, 0, 5.1, 0.06, 0.15);
  const g = G(root, 'Glow');
  B(g, 'Seam', 'LampGlow', 0, 2.15, 0, 4.6, 0.05, 2.2);
  X(root, 'Prompt', 0, 1.5, -1.6);
  X(root, 'Light', 0, 3, 0);
  return root;
}
function PerkMachine(THREE) {
  const { B, C, G, X, prop } = tools(THREE), { root, body } = prop('PerkMachine');
  B(body, 'Cabinet', 'MetalDark', 0, 0, 0, 4, 7.5, 3);
  B(body, 'Top', 'MetalPaint', 0, 7.5, 0, 4.1, 0.3, 3.1);
  B(body, 'Tray', 'Chrome', 0, 0.8, -1.55, 2, 0.8, 0.3);
  B(body, 'CoinSlot', 'Chrome', 1.4, 3.4, -1.52, 0.4, 0.8, 0.1);
  C(body, 'LogoPlate', 'Chrome', 0, 5.6, -1.53, 0.8, 0.1, PI / 2);
  const g = G(root, 'Glow');
  B(g, 'Panel', 'NeonBlue', -0.3, 2, -1.51, 2.6, 2.6, 0.05);
  B(g, 'TopStrip', 'NeonBlue', 0, 7.1, -1.51, 3.6, 0.2, 0.05);
  X(root, 'Prompt', 0, 3.5, -2);
  X(root, 'Light', 0, 4, -2.2);
  X(root, 'Sound', 0, 4, 0);
  return root;
}
function PowerSwitch(THREE) {
  // wall prop: origin = back-face centre. Lever pivots at the box centre, pointing UP = off.
  const { B, C, G, X, prop } = tools(THREE), { root, body } = prop('PowerSwitch');
  B(body, 'Box', 'MetalPaint', 0, -2, -0.5, 3, 4, 1);
  B(body, 'Door', 'MetalPaint', 0, -1.9, -1.02, 2.8, 3.8, 0.05);
  for (let i = 0; i < 5; i++) B(body, 'Warning', i % 2 ? 'PlasticDark' : 'Yellow', -1.2 + i * 0.6, 1.4, -1.06, 0.6, 0.35, 0.03);
  C(body, 'Pivot', 'MetalDark', 0, 0, -1.15, 0.25, 0.3, PI / 2);
  const lever = G(root, 'Lever');
  B(lever, 'Arm', 'MetalDark', 0, 0, -1.3, 0.2, 1.4, 0.2);
  B(lever, 'Handle', 'Red', 0, 1.3, -1.3, 0.5, 0.5, 0.5);
  const g = G(root, 'Glow');
  B(g, 'Indicator', 'NeonRed', 1, -1.6, -1.06, 0.3, 0.3, 0.05);
  X(root, 'Prompt', 0, 0, -1.6);
  X(root, 'Light', 1, -1.4, -1.4);
  return root;
}
function WallBuyOutline(THREE) {
  // wall prop: chalk shotgun silhouette ~5 x 1.5 on the wall, origin = back-face centre
  const { B, prop } = tools(THREE), { root, body } = prop('WallBuyOutline');
  const line = (x, y, w, h, rz = 0) => B(body, 'Chalk', 'Chalk', x, y, -0.03, w, h, 0.05, 0, 0, rz);
  line(-0.2, 0.55, 3.6, 0.08); line(-0.2, 0.25, 3.6, 0.08); line(1.6, 0.25, 0.08, 0.38); // barrel
  line(-1.4, 0.05, 1.2, 0.08); line(-0.9, -0.15, 1, 0.08, 0.3); // pump grip
  line(-2.1, -0.05, 1.3, 0.08, -0.25); line(-2.6, -0.45, 1, 0.08, -0.5); line(-2.2, 0.55, 0.9, 0.08); // stock
  line(-2.75, 0.1, 0.08, 0.95);
  B(body, 'PriceTag', 'Chalk', 0, -1.1, -0.03, 1.4, 0.45, 0.05);
  B(body, 'Accent', 'Red', -0.7, -1.1, -0.04, 0.3, 0.3, 0.05);
  const { X } = tools(THREE); X(root, 'Prompt', 0, 0, -1);
  return root;
}
function DebrisTape(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('DebrisTape');
  for (let i = 0; i < 6; i++) B(body, 'Tape', i % 2 ? 'Paper' : 'Tape', -2.5 + i, 4, 0, 1, 0.25, 0.05, 0, 0, (i % 2 ? 0.08 : -0.08));
  B(body, 'Plate', 'Plastic', 0, 2.6, -0.05, 1.8, 0.9, 0.05);
  B(body, 'PlateText', 'Red', 0, 2.85, -0.08, 1.4, 0.4, 0.03);
  B(body, 'Cord', 'PlasticDark', 0, 3.5, -0.03, 0.05, 0.5, 0.05);
  return root;
}

/* ---------------- Outside + clutter ---------------- */
function Dumpster(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('Dumpster');
  B(body, 'Bin', 'Teal', 0, 0.5, 0, 7, 3.8, 4);
  for (const x of [-1.75, 1.75]) B(body, 'LidHalf', 'PlasticDark', x, 4.3, 0.1, 3.4, 0.2, 4.2, 0, x > 0 ? 0.05 : -0.08);
  B(body, 'Rim', 'MetalDark', 0, 4.1, 0, 7.2, 0.25, 4.2);
  for (const x of [-3.6, 3.6]) B(body, 'Sleeve', 'MetalDark', x, 2, 0, 0.3, 0.8, 3);
  for (const x of [-3, 3]) for (const z of [-1.6, 1.6]) C(body, 'Wheel', 'Rubber', x, 0, z, 0.3, 0.5);
  return root;
}
function TrashBags(THREE) {
  const { S, prop } = tools(THREE), { root, body } = prop('TrashBags');
  S(body, 'Bag', 'Trash', 0, 0.8, 0, 1, 1.1, 0.8, 1);
  S(body, 'Bag', 'Trash', 1.4, 0.7, 0.4, 0.9, 1.1, 0.75, 0.9);
  S(body, 'Bag', 'Trash', 0.6, 0.6, -1, 0.85, 1.2, 0.7, 1);
  S(body, 'Bag', 'Trash', 0.7, 1.7, 0, 0.75, 1, 0.8, 1);
  return root;
}
function Pallet(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('Pallet');
  for (const z of [-1.7, 0, 1.7]) B(body, 'Runner', 'WoodDark', 0, 0, z, 4, 0.3, 0.5);
  for (let i = 0; i < 5; i++) B(body, 'Slat', 'Wood', -1.6 + i * 0.8, 0.3, 0, 0.6, 0.15, 4);
  return root;
}
function PalletStack(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('PalletStack');
  for (let k = 0; k < 3; k++) {
    const y = k * 0.45, r = k * 0.08;
    for (const z of [-1.7, 0, 1.7]) B(body, 'Runner', 'WoodDark', 0, y, z, 4, 0.3, 0.5, r);
    B(body, 'Deck', 'Wood', 0, y + 0.3, 0, 4, 0.15, 4, r);
  }
  B(body, 'Box', 'Cardboard', 0.3, 1.35, 0, 2.6, 1.8, 2.4, 0.2);
  B(body, 'BoxTape', 'Tape', 0.3, 3.15, 0, 0.4, 0.03, 2.42, 0.2);
  return root;
}
function CardboardBoxes(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('CardboardBoxes');
  B(body, 'BoxBig', 'Cardboard', 0, 0, 0, 2.4, 2, 2.2, 0.1);
  B(body, 'BoxMid', 'Cardboard', 0.2, 2, 0.1, 1.8, 1.4, 1.6, -0.25);
  B(body, 'BoxSmall', 'Cardboard', 1.9, 0, -0.4, 1.2, 1, 1.2, 0.5);
  B(body, 'Tape', 'Paper', 0, 2, 0, 0.3, 0.03, 2.22, 0.1);
  B(body, 'Tape', 'Paper', 0.2, 3.4, 0.1, 0.3, 0.03, 1.62, -0.25);
  return root;
}
function WetFloorSign(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('WetFloorSign');
  B(body, 'Front', 'Yellow', 0, 0, -0.35, 1.2, 2.2, 0.08, 0, -0.3);
  B(body, 'Back', 'Yellow', 0, 0, 0.35, 1.2, 2.2, 0.08, 0, 0.3);
  B(body, 'Icon', 'PlasticDark', 0, 1, -0.65, 0.5, 0.5, 0.03, 0, -0.3);
  return root;
}
function StreetLight(THREE) {
  const { B, C, G, X, prop } = tools(THREE), { root, body } = prop('StreetLight');
  C(body, 'Base', 'ConcreteDark', 0, 0, 0, 0.7, 1);
  C(body, 'Pole', 'MetalDark', 0, 1, 0, 0.25, 15);
  B(body, 'Arm', 'MetalDark', 0, 15.6, -2, 0.3, 0.3, 4);
  B(body, 'Head', 'MetalPaint', 0, 15.3, -4.2, 1, 0.5, 1.8);
  const g = G(root, 'Glow');
  B(g, 'Lens', 'LampGlow', 0, 15.25, -4.2, 0.8, 0.06, 1.5);
  X(root, 'Light', 0, 14.9, -4.2);
  return root;
}
function WoodFence(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('WoodFence');
  for (const x of [-3.9, 3.9]) B(body, 'Post', 'WoodDark', x, 0, 0, 0.4, 4.3, 0.4);
  for (const y of [0.8, 3]) B(body, 'Rail', 'WoodDark', 0, y, 0.2, 8, 0.3, 0.2);
  for (let i = 0; i < 9; i++) B(body, 'Plank', 'Wood', -3.6 + i * 0.9, 0.1, -0.05, 0.8, 3.6 + (i % 3) * 0.2, 0.12);
  return root;
}
function PhoneBooth(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('PhoneBooth');
  C(body, 'Post', 'MetalDark', 0, 0, 0.3, 0.15, 4.2);
  B(body, 'Hood', 'MetalPaint', 0, 3.6, -0.1, 2, 2.4, 1.4);
  B(body, 'HoodTop', 'Red', 0, 6, -0.1, 2.1, 0.3, 1.5);
  B(body, 'Phone', 'PlasticDark', 0, 4.2, -0.6, 0.9, 1.3, 0.3);
  B(body, 'Receiver', 'PlasticDark', -0.55, 4.5, -0.8, 0.2, 0.9, 0.2);
  B(body, 'Book', 'Paper', 0, 3.7, -0.7, 0.8, 0.15, 0.4);
  return root;
}
function Newspaper(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('Newspaper');
  for (const x of [-0.6, 0.6]) B(body, 'Leg', 'MetalDark', x, 0, 0, 0.15, 1.4, 0.8);
  B(body, 'Box', 'Red', 0, 1.4, 0, 1.6, 1.8, 1.3);
  B(body, 'Window', 'Glass', 0, 2.1, -0.66, 1.2, 0.8, 0.05);
  B(body, 'Paper', 'Paper', 0, 2.1, -0.55, 1, 0.6, 0.1);
  B(body, 'Handle', 'Chrome', 0, 1.8, -0.7, 0.6, 0.1, 0.1);
  return root;
}
function WallPoster(THREE) {
  const { B, prop } = tools(THREE), { root, body } = prop('WallPoster');
  B(body, 'Sheet', 'Paper', 0, -1.5, -0.03, 2, 3, 0.05);
  B(body, 'Image', 'Teal', 0, -0.4, -0.06, 1.5, 1.3, 0.03);
  B(body, 'ImageSun', 'Yellow', 0.3, 0, -0.08, 0.5, 0.5, 0.03);
  B(body, 'Headline', 'Red', 0, -1.2, -0.06, 1.6, 0.35, 0.03);
  for (let i = 0; i < 2; i++) B(body, 'TextLine', 'PlasticDark', 0, -1.8 - i * 0.35, -0.06, 1.4, 0.12, 0.03);
  return root;
}
function WallClock(THREE) {
  const { B, C, prop } = tools(THREE), { root, body } = prop('WallClock');
  C(body, 'Face', 'Plastic', 0, 0, -0.08, 0.75, 0.15, PI / 2);
  C(body, 'Rim', 'PlasticDark', 0, 0, -0.03, 0.8, 0.06, PI / 2);
  B(body, 'HourHand', 'PlasticDark', 0, 0, -0.17, 0.08, 0.4, 0.02, 0, 0, 0.6);
  B(body, 'MinuteHand', 'PlasticDark', 0, -0.05, -0.18, 0.06, 0.6, 0.02, 0, 0, -1.2);
  return root;
}

export const KIT = {
  ShopShelf, ShopShelfWall, DrinksFridge, ShopCounter, Register, CounterRack, CeilingTube, IceChest, Atm, MopBucket,
  CarLift, LiftCar, ToolChest, Workbench, OilDrum, OilDrumStack, TireStack, WorkLamp, GarageShelf, Jack,
  FuelPump, PumpIsland, CanopyLight, StationSign, TrashCan, AirMachine, TrafficCone, Bollard,
  DinerBooth, DinerCounter, BarStool, Jukebox, NeonOwlSign, DinerPendant, NapkinSet, MenuBoard,
  MysteryBox, PerkMachine, PowerSwitch, WallBuyOutline, DebrisTape,
  Dumpster, TrashBags, Pallet, PalletStack, CardboardBoxes, WetFloorSign, StreetLight, WoodFence, PhoneBooth, Newspaper,
  WallPoster, WallClock,
};
export const PALETTE = Object.fromEntries(Object.entries(PAL).map(([k, v]) => [k, v[0]]));
