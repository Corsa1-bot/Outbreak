Next: the Fire element style. New file `vault-dress-fire.js`, the twin of vault-dress-ice.js: it imports ONLY `./vault-dress-anatomy.js` (PAL/tools inline) and builds `FireDress_<Gun>` for EVERY gun in ANATOMY (iterate the keys, so guns added later appear by themselves; make vault-dress-ice.js iterate the keys the same way if it doesn't already). Same groups (T1/T2/T3, MagT1-3), same tier spread (T1 front fifth / T2 front 60% / T3 whole gun), coverage ~15/35/55%, pieces >= 0.012 thick, same keep-outs, budgets like the ice. Viewer: `vault-dress-fire.html` like the ice one, gun picker.

PAL slots to add (exact names, our game maps them to materials): Char [0x241c18, 0.95, 0] (soot-black scorched crust), Ember [0xff6a1a, 0.4, 0] (EMISSIVE 0xff5a10: molten seams), Heat [0xffc25a, 0.3, 0] (EMISSIVE 0xffb040: tiny white-hot cores), Temper [0x3b4a8a, 0.35, 0.6] (heat-tempered blue steel), Gold [0xc8a24a, 0.35, 0.6] (heat-tempered straw gold).

How the game renders them: Char = matte near-black, Ember / Heat = glowing Neon (they read at any size: keep seams thin, 0.006-0.012 wide, never big glowing plates), Temper / Gold = slightly shiny steel.

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"; use the anatomy spots the way the ice does, but with this grammar):
- Heat starts at the MUZZLE and the hottest parts and spreads back: heat-tempered bands (Gold -> Temper, 2-3 thin overlapping steps) on the barrel and muzzle end, then scorched Char crust over edges and corners (ragged, 2-3 depths, flaking: overlapping offset boxes, never one plate).
- Molten seams: thin Ember cracks running along panel edges and through the char (zig-zag chains of tiny boxes, a few branching), with Heat cores only at the hottest junctions.
- Blistered / bubbled steel at the muzzle: small clusters of squashed spheres (Char with an Ember one inside).
- Heat vents: 1-3 small slotted fins on the barrel / handguard at T2+ where flames lick out (markers there).

Markers (empty X() at anatomy marker points, userData.tier = the tier it starts at): Flame1..Flame4 (small licking flames: muzzle top, vents, the hottest seam: 2 at T1, +1 T2, +1 T3), Ember1..Ember3 (rising sparks: T1, T2, T3), Smoke1..Smoke2 (thin heat smoke: T2, T3).

Check your renders on the Pistol and the Patriot (T3 must read as clearly scorched and burning from first person, T1 subtle, nothing on keep-outs, nothing floating or sunk). Write the files now; keep planning short.
