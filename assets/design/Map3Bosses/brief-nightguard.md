# Brief: R5 THE NIGHT GUARD (NightGuardBoss)

Role: round 5, drops the Access Code; runs the Orderly brain (Config/BossLab: Throw cloned with Prop "Baton", Clip
"ThrowBaton", Half 1.6/1.6/2.2, Height 3.2; Light ice blue). Silhouette: a square armoured block with a visored helmet,
layered pauldrons, the TORCH out front in the left fist, the BATON in the right.
D: head [1.7,1.8,1.8], ut [5.0,3.6,3.0], lt [3.2,1.1,2.2], ua [1.7,2.9,1.7], la [1.6,3.0,1.6] (~12.5 tall, 263 parts).
Groups / markers: `Baton` (RightHand) with BatonGrip / BatonTip; LeftHand torch with TorchBeam (lens) + TorchBack
(BuildModels SPOTS: a SpotLight "Spot" aimed TorchBack -> TorchBeam). Never name a marker like a part (TorchLens clash).
Glow: Core (Code ice blue, the Access Code reader in the vest) + eyes + radio LED + torch lens.
Colours: Navy 0x3a4558 / Vest 0x3a414b (the first darker set read as a black blob), Hivis strips 0xd6dcd4.
Ability look (client Boss/Orderly guard*): torch sweeps the lane then locks at Commit (flare + ArcZap), baton crackles
ice-blue, ice-blue lane, release 2.75, baton flies with a pale trail (the held one hidden until `back`), breaks on the
wall (ice flash + sparks + Room.flicker), drops and smokes.

Format (all four): Claude Design kit, T.B/T.C/T.S only through lab-base.js (imports ../Map2Bosses/asylum-base.js; the
canvas copy imports ./asylum-base.js), PAL slots only, glows only via emissive slots, details >= 0.06 thick, 1 unit = 1
stud, Y up, forward -Z. rig(T, name, D) = the 15 R15 groups (contents local); a prop = one root-space group (Motor6D on
the hand: BuildModels PROP_PARENT). Markers = empty Object3Ds (Attachments in game, position only). No claws, no nose,
no blood, never a red glow. Render with tools/design/kit_look.sh, numbers with tools/design/kit_stats.mjs, convert with
tools/design/lab_boss_kit.sh (-> src/server/Build/LabBossKit.luau). Bar: the Map 2 set (asylum-*-kit.js).
