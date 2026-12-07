Next: the Electric element style. New file `vault-dress-electric.js`, the twin of vault-dress-ice.js: it imports ONLY `./vault-dress-anatomy.js` (PAL/tools inline) and builds `ElectricDress_<Gun>` for EVERY gun in ANATOMY (iterate the keys, so guns added later appear by themselves; make vault-dress-ice.js iterate the keys the same way if it doesn't already). Same groups (T1/T2/T3, MagT1-3), same tier spread (T1 front fifth / T2 front 60% / T3 whole gun), coverage ~15/35/55%, pieces >= 0.012 thick, same keep-outs, budgets like the ice. Viewer: `vault-dress-electric.html` like the ice one, gun picker.

PAL slots to add (exact names, our game maps them to materials): Coil [0xb87333, 0.35, 0.7] (copper windings), Insul [0x1e1b2e, 0.8, 0] (dark insulator), Volt [0x9a6bff, 0.3, 0] (EMISSIVE 0x8a5cff: charged conduit glow), VoltHot [0xe9dfff, 0.2, 0] (EMISSIVE 0xd8c8ff: tiny hot nodes).

How the game renders them: Coil = shiny copper, Insul = matte near-black, Volt / VoltHot = glowing Neon (thin: conduits 0.006-0.012 wide, VoltHot only on tiny node caps).

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"; use the anatomy spots the way the ice does, but with this grammar):
- Charge grows from the MUZZLE back: copper Coil windings (rings of short rotated boxes or thin cylinders, 3-8 turns, wound around the barrel / handguard), Insul clamps holding them, thin Volt conduit lines running along the gun's edges and seams (chains of tiny boxes, routed like cables, with bends), small capacitor nodes (Insul cylinders with a VoltHot cap) at corners.
- A muzzle choke ring of 3-4 stacked Coil/Insul rings at T1, not covering the bore.
- Arc points: pairs of small VoltHot contact studs where our code throws tiny sparks between them (markers).

Markers (empty X() at anatomy marker points, userData.tier = the tier it starts at): ArcA1/ArcB1, ArcA2/ArcB2, ArcA3/ArcB3: pairs of contact studs 0.03-0.08 apart that our code throws a tiny spark between (pair 1 at T1, 2 at T2, 3 at T3; both ends of a pair on the SAME moving part), Spark1..Spark3 (tiny crackle points: T1, T2, T3).

Check your renders on the Pistol and the Patriot (T3 must read as clearly charged with electricity from first person, T1 subtle, nothing on keep-outs, nothing floating or sunk). Write the files now; keep planning short.
