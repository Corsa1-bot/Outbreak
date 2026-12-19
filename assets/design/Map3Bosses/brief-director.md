# Brief: R20 THE DIRECTOR (DirectorBoss)

Role: round 20, drops the Keycard; runs the Warden brain (gates, hook, quake; P1 behind glass = TODO, needs Lab hooks;
Light cyan). Silhouette: tall and gaunt, an open pale lab coat over a dark suit, a crown of five reactor cables fanned
up behind his head, a ripped reactor cable in the right fist.
D: Warden proportions, head [2.0,2.1,2.0], ut [5.4,3.9,3.0], neck 0.1 (~15.0 with the crown, 294 parts).
Groups / markers (named as the Warden's so brain, client and BossPose find them): `KeyClub` (RightHand) with KeyGrip
(0,0,0), KeyTip (0,-2.95,0), KeyBit (side lug) - BossPose.clubOf builds the club frame from these; grip to tip ~2.95
(the Quake keys put the tip at the floor). `KeyRing` (LowerTorso) = the coil + grab clamp, BEHIND the left hip (in front
it went through the sleeve on the Quake). CrownTop marker for the P3 sparks. Tail behind the fist short (0.6): a 1.6 tail
went into his skull on the overhead raise.
Glow: Core (Reactor cyan implant) + eyes + CrownLight + ONE KeyContact (3 contacts were over the glow budget).
Ability look (client Boss/Warden + WardenQuake, isDir): cyan shutter ghost gates, dark cable instead of the chain, cyan
quake charge, P3 cable-rip sparks at KeyTip + CrownTop with Room.flicker.

Format (all four): Claude Design kit, T.B/T.C/T.S only through lab-base.js (imports ../Map2Bosses/asylum-base.js; the
canvas copy imports ./asylum-base.js), PAL slots only, glows only via emissive slots, details >= 0.06 thick, 1 unit = 1
stud, Y up, forward -Z. rig(T, name, D) = the 15 R15 groups (contents local); a prop = one root-space group (Motor6D on
the hand: BuildModels PROP_PARENT). Markers = empty Object3Ds (Attachments in game, position only). No claws, no nose,
no blood, never a red glow. Render with tools/design/kit_look.sh, numbers with tools/design/kit_stats.mjs, convert with
tools/design/lab_boss_kit.sh (-> src/server/Build/LabBossKit.luau). Bar: the Map 2 set (asylum-*-kit.js).
