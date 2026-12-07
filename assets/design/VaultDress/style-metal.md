Next: the Metal element style. New file `vault-dress-metal.js`, the twin of vault-dress-ice.js: it imports ONLY `./vault-dress-anatomy.js` (PAL/tools inline) and builds `MetalDress_<Gun>` for EVERY gun in ANATOMY (iterate the keys, so guns added later appear by themselves; make vault-dress-ice.js iterate the keys the same way if it doesn't already). Same groups (T1/T2/T3, MagT1-3), same tier spread (T1 front fifth / T2 front 60% / T3 whole gun), coverage ~15/35/55%, pieces >= 0.012 thick, same keep-outs, budgets like the ice. Viewer: `vault-dress-metal.html` like the ice one, gun picker.

PAL slots to add (exact names, our game maps them to materials): Chrome [0xd8dde4, 0.12, 0.95] (polished chrome plate), Plate [0x5d636c, 0.35, 0.85] (heavy brushed steel armour plate), Rivet [0x9aa1ab, 0.3, 0.9], Mag [0x2d3138, 0.5, 0.7] (dark magnetised steel), Edge [0xf4f7fa, 0.05, 1] (bright polished bevel).

How the game renders them: all are shiny steel of different brightness (Plate mid grey, Chrome light, Edge near-white, Mag dark): the depth comes from layering and recesses, not colour.

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"; use the anatomy spots the way the ice does, but with this grammar):
- Armour grows from the MUZZLE back: a reinforced muzzle collar, then bolted Plate armour strips over edges and corners (2-3 depths: plate, a Chrome bevel strip on it, Rivet heads), polished Edge bevels on corners, cut-out lightening holes in bigger plates (real recesses).
- Magnetised filaments: thin dark Mag spikes standing on a few edges like iron filings on a magnet (short, in tight fans), at T2+.

Markers (empty X() at anatomy marker points, userData.tier = the tier it starts at): Filings1..Filings3 (where dark steel filings drift and cling: T1, T2, T3), Shine1..Shine3 (polished glint points: T1, T2, T3).

Check your renders on the Pistol and the Patriot (T3 must read as clearly armoured in heavy metal from first person, T1 subtle, nothing on keep-outs, nothing floating or sunk). Write the files now; keep planning short.
