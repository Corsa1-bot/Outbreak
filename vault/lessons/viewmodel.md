# Lessons: viewmodel arms, reloads, anim checks, teammate poses (study: anim-study.md)

## Reloads
- The LEFT hand does every reload with the simple left arm (straight sleeve, closed block hand, no fingers); simple poses, SMOOTH motion, MANY keyframes. Exception: the Longbow's RIGHT hand cycles the bolt after each shot. Check a brief against these rules before keying (a right-hand load broke it).
- The Coachgun reload and ADS are user-approved: don't change them.
- Improve, don't remake: keep each reload's beats, path and pose; layer in keys, easing, a line-up beat, a readable mag; always play the empty-reload animation (tac vs empty differ only in timing/ammo).
- Gun close to the body, small angles, the right arm never reaching out; the mag lines up UNDER the well with a gap, then straight up the well axis, and reads distinct (lighter tone / baseplate lip).
- Research = real references for that exact gun, logged with sources and keyframes in anim-study.md before changing ours.
- Longbow: bolt = R6-wide arm + glove, knob 1 stud out (BOLT_POSE z -0.5), grab the knob's outside, 0.1 arc round the receiver; reload: the left swaps the mag in one short trip and returns to the fore-end, the right stays on its grip then works the bolt (track.boltAt).
- A reload tilt pivots about the ELBOW (0.1,-0.35,0.6 off the grip): T = R*ELBOW - ELBOW keeps the grip in place.
- Pockets just under the frame (fist at screen y ~1.15), not far below (fails the gate on the way up). Two poses rolling opposite ways cross slowly (ease 11 -> 7 deg/0.05 s). A hand drop tied to a fade shoots down as the fade ends.

## Checks
- Clip scans report EVERY contact per frame over the whole visible arm (fist, cuff, watch) and the mag vs grip, resting hold included.
- Judge timing from a full-speed video_capture sampled at game rate (melee u step 0.005), never frozen or coarse frames.
- Hiding arm parts with LocalTransparencyModifier leaves SurfaceGuis / Decals (the watch dial) showing: hide those too and count GUIs in scans. Decals/Textures ignore their part's LocalTransparencyModifier.
- Hand-speed gate reads the R6 glove pieces (it was blind since #475); the right block fist is tracked too.
- Several hide reasons for one property = one function of all the flags, never nested save/restore (the pistol's watch dial lost its state after knife -> rifle -> pistol; Viewmodel leftGuis.sync).
- ...and re-check it on EVERY flag that function reads or that gates nearby input (Loadout refreshShown: InMenu/CamOverride/InResults + Choosing/InSettings/InAdmin): a panel open at the spawn hand-back hid the arms for good.
- A "did this change?" cache must never hold a value a real state uses: handGripBlend set gripNow = nil (the guns' grip), so leaving the Karambit mid-draw kept its fingers + glove pieces on the pistol (index 0.19 too long, knuckle plates 0.18 off; user 2026-12-14). Blends set a BLENDED sentinel. GloveKit fits pieces to the host size ONCE: dress gloves on the rest hand (Viewmodel withRestHand), never under a melee grip.

## Teammate poses (FX/Others)
- Operator arms ~2.2 studs (upper 1.06, fore 1.04, hand 0.17), legs 2.48: solve angles against the real C0/C1 chain (FK + search in a Client execute_luau) for a grip point and barrel line; never guess.
- Downed teammate: lie them down from the replicated Downed attr, joints only (root + revive prompt stay put). Pose by FK in Edit (light a clone with a Highlight), check in Play on a DevMates stand-in.
- Two-handed melee get a HELD pose (Ripsaw: Grip (0.4, 0.05, -0.8) root space, bar 18 deg down, left hand IK on LeftGrip); OthersShot ticks drive a push + shake. Opening the elbow drops the bar; lean 8 + shoulder up 12 pushes it level.
- Teammates show the owner's skins (Skin_<weapon> on HeldGun, KnifeSlot for the knife).
- 2026-12-14 (user: Brigand ADS "part at the back is glitched"): a full-ADS stock piece within the camera near plane (0.1 studs, cheek pad/riser 0.04 under the eye) draws as a cut slab + loose sheet, loud under a light skin: Viewmodel hides near-plane pieces while aimed (nearClipped); skin_scan.luau lists them (clip).
