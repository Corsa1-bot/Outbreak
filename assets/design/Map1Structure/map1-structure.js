// Map 1 "Last Stop" structure (vault/map.md). Same primitives kit format as the Claude Design kits.
// Placeholder authored in-repo: the Claude Design project "Last Stop Outbreak Map" hit the account's
// usage limit; re-run the brief there and replace this file when it resets.
// 1 unit = 1 stud, Y up, north = -Z, ground top y = 0. Direct children of Level1 = models in Roblox.

const PAL = {
  Asphalt: 0x2b2d30, Concrete: 0x6b6a66, PaintedBlock: 0x7d8278, Tile: 0x8f8c84, Plaster: 0x857f72,
  Metal: 0x5d6166, MetalDark: 0x34373b, Corrugated: 0x4f5a5c, Wood: 0x4a3a2c, Glass: 0x1b2632,
  Accent: 0x8e2a24, Stripe: 0xc9c4b6, Grass: 0x2f3a2a, Dirt: 0x3b342b, Foliage: 0x1d2a22, Rubber: 0x1c1c1e,
  Roof: 0x3a3c40, ChainLink: 0x6e7378,
};

function kit(THREE) {
  const mats = {};
  const M = (n) => (mats[n] ??= new THREE.MeshStandardMaterial({ name: n, color: PAL[n], roughness: 0.9 }));
  const G = (p, name) => { const g = new THREE.Group(); g.name = name; if (p) p.add(g); return g; };
  // box by min/max corners
  const B = (p, name, m, x0, x1, y0, y1, z0, z1, ry = 0) => {
    const o = new THREE.Mesh(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), M(m));
    o.name = name; o.position.set((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2); o.rotation.y = ry; p.add(o); return o;
  };
  // box by centre + size
  const C = (p, name, m, x, y, z, w, h, d, ry = 0) => B(p, name, m, x - w / 2, x + w / 2, y - h / 2, y + h / 2, z - d / 2, z + d / 2, ry);
  const Cyl = (p, name, m, r, h, x, y, z, rz = 0, rx = 0) => {
    const o = new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 16), M(m));
    o.name = name; o.position.set(x, y, z); o.rotation.set(rx, 0, rz); p.add(o); return o;
  };
  const X = (p, name, x, y, z, ry = 0) => { const o = new THREE.Object3D(); o.name = name; o.position.set(x, y, z); o.rotation.y = ry; p.add(o); return o; };

  // Wall along X at z (1 thick) from x0..x1, height h. holes = [[centre, width, y0, y1]].
  const wallX = (p, name, m, z, x0, x1, h, holes = []) => {
    let cur = x0, i = 0;
    for (const [c, w, y0, y1] of [...holes].sort((a, b) => a[0] - b[0])) {
      if (c - w / 2 > cur) B(p, `${name}_${i++}`, m, cur, c - w / 2, 0, h, z - 0.5, z + 0.5);
      if (y0 > 0) B(p, `${name}_${i++}`, m, c - w / 2, c + w / 2, 0, y0, z - 0.5, z + 0.5);
      B(p, `${name}_${i++}`, m, c - w / 2, c + w / 2, y1, h, z - 0.5, z + 0.5);
      cur = c + w / 2;
    }
    if (x1 > cur) B(p, `${name}_${i++}`, m, cur, x1, 0, h, z - 0.5, z + 0.5);
  };
  // Wall along Z at x from z0..z1.
  const wallZ = (p, name, m, x, z0, z1, h, holes = []) => {
    let cur = z0, i = 0;
    for (const [c, w, y0, y1] of [...holes].sort((a, b) => a[0] - b[0])) {
      if (c - w / 2 > cur) B(p, `${name}_${i++}`, m, x - 0.5, x + 0.5, 0, h, cur, c - w / 2);
      if (y0 > 0) B(p, `${name}_${i++}`, m, x - 0.5, x + 0.5, 0, y0, c - w / 2, c + w / 2);
      B(p, `${name}_${i++}`, m, x - 0.5, x + 0.5, y1, h, c - w / 2, c + w / 2);
      cur = c + w / 2;
    }
    if (z1 > cur) B(p, `${name}_${i++}`, m, x - 0.5, x + 0.5, 0, h, cur, z1);
  };
  // Chunky wood frame around a window opening; alongX = wall runs along X.
  const frame = (p, name, alongX, wx, wz) => {
    const r = (u0, u1, y0, y1, d) => alongX ? B(p, name, 'Wood', wx + u0, wx + u1, y0, y1, wz - d, wz + d) : B(p, name, 'Wood', wx - d, wx + d, y0, y1, wz + u0, wz + u1);
    r(-3.6, 3.6, 2.6, 3, 1.1); r(-3.6, 3.6, 9, 9.6, 0.8); r(-3.6, -3, 3, 9, 0.8); r(3, 3.6, 3, 9, 0.8);
  };
  const WIN = (c) => [c, 6, 3, 9];
  const DOOR = (c) => [c, 6, 0, 9];
  return { M, G, B, C, Cyl, X, wallX, wallZ, frame, WIN, DOOR };
}

function Level1(THREE) {
  const K = kit(THREE), { G, B, C, Cyl, X, wallX, wallZ, frame, WIN, DOOR } = K;
  const PI = Math.PI;
  const root = G(null, 'Level1');

  /* ---------------- Road + ground ---------------- */
  const road = G(root, 'Road');
  B(road, 'Ground', 'Dirt', -66, 66, -1.2, -0.04, -54, 54);
  B(road, 'Highway', 'Asphalt', -66, 66, -1, 0, -42, -30);
  for (let x = -60; x <= 60; x += 10) B(road, 'LaneDash', 'Stripe', x - 2.5, x + 2.5, 0, 0.03, -36.2, -35.8);
  B(road, 'EdgeLineN', 'Stripe', -66, 66, 0, 0.03, -41.4, -41.1);
  B(road, 'CurbW', 'Concrete', -66, -20, 0, 0.4, -30.3, -29.7);
  B(road, 'CurbE', 'Concrete', 30, 66, 0, 0.4, -30.3, -29.7);
  B(road, 'BackLotGrassS', 'Grass', -46, 58, -0.04, -0.02, 38.5, 52);
  B(road, 'BackLotGrassW', 'Grass', -65, -46.5, -0.04, -0.02, -29, 52);

  /* ---------------- Outskirts ---------------- */
  const out = G(root, 'Outskirts');
  for (const [s, name] of [[-1, 'West'], [1, 'East']]) {
    const x = s * 54;
    C(out, `Trailer${name}`, 'Metal', x, 5, -33, 16, 8.5, 7, s * 0.55); // leaves a ~5 stud gap on the north lane for zombies
    C(out, `TrailerStripe${name}`, 'Accent', x, 2.2, -33, 16.2, 0.8, 7.2, s * 0.55);
    C(out, `TrailerBase${name}`, 'MetalDark', x, 0.6, -33, 15, 1.2, 6, s * 0.55);
    C(out, `Cab${name}`, 'Corrugated', x + s * 10, 4, -31.5, 7, 7, 7.5, -s * 0.35);
    C(out, `CabGlass${name}`, 'Glass', x + s * 10, 5.5, -31.5, 7.1, 2, 5, -s * 0.35);
    for (const dz of [-1.5, 1.5]) Cyl(out, `Tire${name}`, 'Rubber', 1.3, 1, x - s * 5, 1.3, -32 + dz, PI / 2, 0);
  }
  for (let i = 0; i < 13; i++) {
    const x = -60 + i * 10 + (i % 2) * 2, z = -48 - (i % 3);
    Cyl(out, 'Trunk', 'Wood', 0.6, 6, x, 3, z);
    C(out, 'Pine', 'Foliage', x, 9, z, 6, 10, 6, i * 0.4);
  }
  const fence = (name, x0, z0, x1, z1) => {
    const len = Math.hypot(x1 - x0, z1 - z0), ry = Math.atan2(-(z1 - z0), x1 - x0);
    C(out, name, 'ChainLink', (x0 + x1) / 2, 3.5, (z0 + z1) / 2, len, 7, 0.15, ry);
    const n = Math.max(1, Math.round(len / 10));
    for (let i = 0; i <= n; i++) Cyl(out, `${name}Post`, 'Metal', 0.15, 7.2, x0 + (x1 - x0) * i / n, 3.6, z0 + (z1 - z0) * i / n);
  };
  fence('FenceRoadW', -65, -30, -20, -30);
  fence('FenceRoadE', 30, -30, 65, -30);
  fence('FenceGarageN', -20, -30, -20, -16);
  fence('FenceDinerN', 30, -30, 30, -20);
  fence('FenceShopNE', 20, 8, 30, 8);
  fence('FenceBackS', -65, 52, 65, 52);
  fence('FenceBackW', -65, -30, -65, 52);
  fence('FenceBackE', 65, -30, 65, 52);

  /* ---------------- Zone 1: Shop ---------------- */
  const shop = G(root, 'Zone1_Shop');
  B(shop, 'Floor', 'Tile', -20, 20, -1, 0, 8, 38);
  wallX(shop, 'WallN', 'PaintedBlock', 8, -20.5, 20.5, 14, [DOOR(0)]);
  wallX(shop, 'WallS', 'PaintedBlock', 38, -20.5, 20.5, 14, [WIN(-10), WIN(10)]);
  wallZ(shop, 'WallW', 'PaintedBlock', -20, 8.5, 37.5, 14, [DOOR(14), WIN(30)]);
  wallZ(shop, 'WallE', 'PaintedBlock', 20, 8.5, 37.5, 14, [WIN(24)]);
  B(shop, 'Roof', 'Roof', -21, 21, 14, 15, 7, 39);
  B(shop, 'RoofLip', 'Concrete', -21.5, 21.5, 14.5, 15.6, 6.5, 7.5);
  B(shop, 'SignBand', 'Accent', -14, 14, 10.5, 12.8, 7.1, 7.5);
  B(shop, 'BaseTrim', 'Concrete', -20, 20, 0, 0.6, 8.5, 8.8);
  for (let i = 0; i < 3; i++) B(shop, 'CeilingStrip', 'Stripe', -15, 15, 13.6, 14, 15 + i * 8, 15.4 + i * 8);
  frame(shop, 'FrameS1', true, -10, 38); frame(shop, 'FrameS2', true, 10, 38);
  frame(shop, 'FrameW', false, -20, 30); frame(shop, 'FrameE', false, 20, 24);
  B(shop, 'DoorFrameN', 'Metal', -3.6, 3.6, 9, 9.6, 7.4, 8.6);
  B(shop, 'DoorFrameW', 'Metal', -20.6, -19.4, 9, 9.6, 10.4, 17.6);

  /* ---------------- Zone 3: Forecourt ---------------- */
  const fc = G(root, 'Zone3_Forecourt');
  B(fc, 'Asphalt', 'Asphalt', -20, 30, -1, 0, -30, 8);
  B(fc, 'Canopy', 'Metal', -12, 22, 12, 13.2, -24, -2);
  B(fc, 'FasciaN', 'Stripe', -12.3, 22.3, 12, 13.5, -24.3, -23.9);
  B(fc, 'FasciaS', 'Stripe', -12.3, 22.3, 12, 13.5, -2.1, -1.7);
  B(fc, 'FasciaW', 'Stripe', -12.3, -11.9, 12, 13.5, -24, -2);
  B(fc, 'FasciaE', 'Stripe', 21.9, 22.3, 12, 13.5, -24, -2);
  B(fc, 'RedBandN', 'Accent', -12.4, 22.4, 12.5, 13, -24.4, -24.2);
  B(fc, 'RedBandS', 'Accent', -12.4, 22.4, 12.5, 13, -1.8, -1.6);
  for (const x of [-10, 5, 20]) for (const z of [-22, -4]) C(fc, 'Pillar', 'Concrete', x, 6, z, 1.2, 12, 1.2);
  for (const [x, z] of [[-4, -18], [14, -18], [-4, -8], [14, -8]]) {
    C(fc, 'Island', 'Concrete', x, 0.2, z, 6, 0.4, 2.5);
    C(fc, 'IslandCap', 'Accent', x, 0.42, z, 6.1, 0.05, 2.6);
  }
  for (let i = 0; i < 4; i++) B(fc, 'ParkLine', 'Stripe', -18 + i * 4, -17.8 + i * 4, 0, 0.03, -29, -24);
  B(fc, 'Kerb', 'Concrete', -20, 20, 0, 0.3, 7, 7.5);

  /* ---------------- Zone 2: Garage ---------------- */
  const gar = G(root, 'Zone2_Garage');
  B(gar, 'Floor', 'Concrete', -46, -20, -1, 0, -16, 20);
  wallZ(gar, 'WallW', 'Corrugated', -46, -16.5, 20.5, 16, [WIN(2)]);
  wallX(gar, 'WallN', 'Corrugated', -16, -46.5, -19.5, 16, [WIN(-33)]);
  wallX(gar, 'WallS', 'Corrugated', 20, -46.5, -20.5, 16);
  wallZ(gar, 'WallE', 'Corrugated', -20, -15.5, 8.5, 16);
  B(gar, 'WallTopOverShop', 'Corrugated', -20.5, -19.5, 14, 16, 8.5, 20);
  B(gar, 'Shutter', 'Metal', -19.4, -19.1, 0, 10, -14, 6);
  for (let i = 0; i < 6; i++) B(gar, 'ShutterSlat', 'MetalDark', -19.1, -18.9, 1 + i * 1.6, 1.25 + i * 1.6, -14, 6);
  B(gar, 'ShutterBox', 'MetalDark', -19.5, -18.6, 10, 11.2, -14.5, 6.5);
  B(gar, 'Roof', 'Roof', -47, -19, 16, 17, -17, 21);
  B(gar, 'Beam1', 'MetalDark', -46, -20, 14.8, 15.6, -5.4, -4.6);
  B(gar, 'Beam2', 'MetalDark', -46, -20, 14.8, 15.6, 8.6, 9.4);
  for (const x of [-40, -32]) B(gar, 'BayLine', 'Stripe', x - 0.15, x + 0.15, 0, 0.03, 2, 18); // lift bay markings
  frame(gar, 'FrameW', false, -46, 2); frame(gar, 'FrameN', true, -33, -16);

  /* ---------------- Zone 4: Diner ---------------- */
  const din = G(root, 'Zone4_Diner');
  B(din, 'Floor', 'Tile', 30, 58, -1, 0, -20, 12);
  wallZ(din, 'WallW', 'Plaster', 30, -20.5, 12.5, 13, [DOOR(-8)]);
  wallX(din, 'WallN', 'Plaster', -20, 30.5, 58.5, 13, [WIN(42)]);
  wallZ(din, 'WallE', 'Plaster', 58, -19.5, 11.5, 13, [WIN(-6)]);
  wallX(din, 'WallS', 'Plaster', 12, 30.5, 58.5, 13, [WIN(40)]);
  wallZ(din, 'StoreWallW', 'PaintedBlock', 48, 2.5, 11.5, 13);
  wallX(din, 'StoreWallN', 'PaintedBlock', 2, 47.5, 57.5, 13, [DOOR(53)]);
  B(din, 'Roof', 'Roof', 29, 59, 13, 14, -21, 13);
  Cyl(din, 'RoofEdgeN', 'Stripe', 0.9, 30, 44, 13.5, -21, PI / 2);
  Cyl(din, 'RoofEdgeS', 'Stripe', 0.9, 30, 44, 13.5, 13, PI / 2);
  B(din, 'Band', 'Accent', 29.4, 29.6, 9.6, 10.4, -20, 12);
  B(din, 'BandN', 'Accent', 30, 58, 9.6, 10.4, -20.6, -20.4);
  B(din, 'Checker', 'Stripe', 31, 47, 0, 0.02, -19, -1);
  frame(din, 'FrameN', true, 42, -20); frame(din, 'FrameE', false, 58, -6); frame(din, 'FrameS', true, 40, 12);
  B(din, 'DoorFrame', 'Metal', 29.4, 30.6, 9, 9.6, -11.6, -4.4);

  /* ---------------- Doors + debris (closed state) ---------------- */
  const dg = G(root, 'Door_Garage');
  B(dg, 'Panel', 'MetalDark', -20.25, -19.75, 0, 9, 11, 17);
  B(dg, 'Stripe', 'Accent', -20.3, -19.7, 4, 4.6, 11, 17);
  B(dg, 'Handle', 'Metal', -20.45, -19.55, 4.2, 4.4, 15.5, 16.3);
  const dd = G(root, 'Door_Diner');
  B(dd, 'Panel', 'MetalDark', 29.75, 30.25, 0, 9, -11, -5);
  B(dd, 'Stripe', 'Accent', 29.7, 30.3, 4, 4.6, -11, -5);
  B(dd, 'Handle', 'Metal', 29.55, 30.45, 4.2, 4.4, -6.3, -5.5);
  const db = G(root, 'Debris_Forecourt');
  C(db, 'Crate', 'Wood', -1.6, 1.5, 8.2, 3, 3, 3, 0.2);
  C(db, 'Crate', 'Wood', 1.4, 1.2, 7.6, 2.4, 2.4, 2.4, -0.3);
  C(db, 'Crate', 'Wood', 0.2, 3.9, 8, 2.2, 2, 2.2, 0.5);
  C(db, 'FallenShelf', 'Metal', 0, 2.5, 9.2, 6.4, 5, 0.6, 0.05);
  C(db, 'Plank', 'Wood', -0.5, 5.4, 7.8, 6.6, 0.5, 0.8, 0.15);
  C(db, 'Plank', 'Wood', 0.8, 6.6, 8.4, 5.8, 0.5, 0.8, -0.3);
  C(db, 'Plank', 'Wood', 0, 7.8, 8, 6.2, 0.5, 0.8, 0.1);
  C(db, 'Rubble', 'Concrete', -2.2, 0.6, 6.4, 1.6, 1.2, 1.4, 0.7);
  C(db, 'Rubble', 'Concrete', 2.3, 0.5, 6.6, 1.3, 1, 1.2, 0.3);
  C(db, 'Tape', 'Accent', 0, 4.5, 6.9, 6.2, 0.25, 0.1, 0.12);
  C(db, 'Tape', 'Stripe', 0, 5.2, 6.9, 6.2, 0.25, 0.1, -0.1);
  C(db, 'Filler', 'Wood', 0, 6, 8.5, 5.8, 6, 0.4);

  /* ---------------- Markers (forward = local -Z) ---------------- */
  const N = 0, S = PI, W = PI / 2, E = -PI / 2;
  X(root, 'Window_1_1', -10, 0, 38, S); X(root, 'Window_1_2', 10, 0, 38, S);
  X(root, 'Window_1_3', -20, 0, 30, W); X(root, 'Window_1_4', 20, 0, 24, E);
  X(root, 'Window_2_1', -46, 0, 2, W); X(root, 'Window_2_2', -33, 0, -16, N);
  X(root, 'Window_4_1', 42, 0, -20, N); X(root, 'Window_4_2', 58, 0, -6, E); X(root, 'Window_4_3', 40, 0, 12, S);
  X(root, 'PlayerSpawn', 0, 0, 26, N);
  X(root, 'PowerSwitch', 57.4, 4, 7, W);
  X(root, 'BoxSpot', 5, 0, -13, N);
  X(root, 'PerkSpot', 34, 0, -14, E);
  X(root, 'WallBuySpot', -30, 5, -15.4, S);
  X(root, 'GroundSpawn_1', -63, 0, -36, E); X(root, 'GroundSpawn_2', 63, 0, -36, W);
  X(root, 'GroundSpawn_3', 6, 0, -51, S); X(root, 'GroundSpawn_4', 26, 0, -51, S); // in tree-line gaps
  return root;
}

export const KIT = { Level1 };
