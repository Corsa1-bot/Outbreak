# Brief: R15 THE OVERGROWN (OvergrownBoss)

Role: round 15, bursts from the biggest tank, opens the Observatory stair; runs the Patient brain (keeps lights-out;
Light spore green). Silhouette: a hunched blocky wet mass, small masked head low and forward, a huge fungal LEFT club
arm, three snapped feeding tubes off the spine.
D: head [1.5,1.5,1.7], ut [6.0,4.2,4.0], lt [3.6,1.4,2.8], ua [2.0,3.1,2.0], la [2.0,3.4,2.0] (~12.8 tall, 195 parts).
Lessons: v1 all-ellipsoid read as "a pile of balloons"; v2 box masses + lumps, Membrane (0.45 transparent) only on thin
windows (chest blister over ribs + Core, skull back, forearm). WetSkin gets Reflectance in finish().
Markers: DripTube0-2, GasTube0-2, GasVentA/B (spore sacs), GasLeg, DripIV, DripMask, DripHand.
Glow: Core (Spore green heart) + eye slits + SporeSacA/B.
Anim: STYLE hunched limp, mirror (leads + sweeps with the club arm), sweepLow -6 (12 drove the club into the floor;
bench lowest tip 3.03).
Ability look (client Boss/Patient overgrown*): drips + leaks while tracked, vent gas on LightsOut, gas on the pounce.

Format (all four): Claude Design kit, T.B/T.C/T.S only through lab-base.js (imports ../Map2Bosses/asylum-base.js; the
canvas copy imports ./asylum-base.js), PAL slots only, glows only via emissive slots, details >= 0.06 thick, 1 unit = 1
stud, Y up, forward -Z. rig(T, name, D) = the 15 R15 groups (contents local); a prop = one root-space group (Motor6D on
the hand: BuildModels PROP_PARENT). Markers = empty Object3Ds (Attachments in game, position only). No claws, no nose,
no blood, never a red glow. Render with tools/design/kit_look.sh, numbers with tools/design/kit_stats.mjs, convert with
tools/design/lab_boss_kit.sh (-> src/server/Build/LabBossKit.luau). Bar: the Map 2 set (asylum-*-kit.js).
