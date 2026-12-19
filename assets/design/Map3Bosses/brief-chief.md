# Brief: R10 THE CONTAINMENT CHIEF (ContainmentChiefBoss)

Role: round 10, comes out of the Rod Bay, drops the Rod, calls Containment zombies; runs the Head Doctor brain (volley
origin = Prod.ProdTip; Light amber). Silhouette: a round inflated hazmat-yellow suit, big domed hood, outside air pack
with two tanks, an amber beacon on a post, a long prod held forward.
D: head [2.6,2.6,2.6] (hood x1.18), ut [5.4,3.8,3.6], lt [3.6,1.2,3.0], ua [1.9,2.8,1.9], la [1.8,2.9,1.8] (~13.8 with the whip, 213 parts).
Groups / markers: `Prod` (RightHand) with ProdGrip / ProdTip (-5.3) + prongs; BeaconDome (siren light host).
Glow: Core (Hazard amber command unit) + beacon dome + eyes. No red.
Anim: STYLE wide careful waddle, arms out; sweepLeft (the free left arm sweeps: the prod hand swept the prod through
his shoulders), sweepLow 18 (sweep_bench lowest tip 3.56).
Ability look (client Boss/HeadDoctor chief*): prod charge + arc balls, static field, amber siren on the beacon, amber tethers.

Format (all four): Claude Design kit, T.B/T.C/T.S only through lab-base.js (imports ../Map2Bosses/asylum-base.js; the
canvas copy imports ./asylum-base.js), PAL slots only, glows only via emissive slots, details >= 0.06 thick, 1 unit = 1
stud, Y up, forward -Z. rig(T, name, D) = the 15 R15 groups (contents local); a prop = one root-space group (Motor6D on
the hand: BuildModels PROP_PARENT). Markers = empty Object3Ds (Attachments in game, position only). No claws, no nose,
no blood, never a red glow. Render with tools/design/kit_look.sh, numbers with tools/design/kit_stats.mjs, convert with
tools/design/lab_boss_kit.sh (-> src/server/Build/LabBossKit.luau). Bar: the Map 2 set (asylum-*-kit.js).
