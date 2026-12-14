# Anim Lab (Longbow bolt + reload) handoff (from session "Longbow anim: bolt + reload", 2026-12-11)

## Built
- #484 (merged 2026-12-03). Since then #525 / #528 changed recoil + optics and #544 / #546 added dress: re-gate the Longbow if a change touches it.
- src/client/Combat/Viewmodel.luau: the bolt hand.
  - BOLT_POSE z -0.5 (knob ~1 stud from the eye), BOLT_GRAB (0.2, 0.02, 0.02) on the knob's outside, BOLT_KEYS retimed.
  - boltHand: the R6-wide RightBoltArm + glove (GloveArm = LEFT_R6_W), a 0.1 arc round the receiver, a 0.05 drop tied to reach.
  - gun.cycleEase: the bolt pose eases in over c 0.4 (not 0.2) when a reload starts the cycle.
- Viewmodel.reload (swapArg) + the action block: track.boltAt makes the bolt cycle run from that u (cycleAt) and adds BoltUp / BoltHome cues.
- src/client/Combat/Poses.luau Poses.RELOAD.Longbow: keyed option B, the left swaps and the right stays on the grip.
  - Tilt T (-0.025, -0.11, -0.184), TR (22, 6, -14): an offset about ELBOW keeps the grip in place.
  - POCKET (-0.3, -0.6, -0.1): just under the frame.
  - Buck at 0.555, boltAt 0.6, every key stop-eased.
- tools/anim/handspeed.luau (gate E22): reads the glove pieces (blind since #475), tracks the right block fist (L/R), adds a "bolt" row for BoltAction guns.

## User decisions + taste
- Complaint: "right arm is bugged when doing per bullet load and the reload the arms are off the gun completely and its not smooth".
- "The left hand does every reload": overrides any brief. Option A (right hand loads) was rejected.
- Both arms stay on the gun, no pops, smooth. No wide profile turns or extended arms.
- Block glove fist, no fingers. Every reload plays the empty reload. Don't touch the approved Coachgun. Own twist, never a 1:1 copy.

## How to work on it
- Skills: dawn-ship, dawn-studio-test. Compile: `~/.tools/bin/lune.exe run tools/anim/luaucheck.luau <files>`.
- Studio sync: commit, then `git -C ../Outbreak-studio checkout -q --detach --force <branch>`. Check a new string in the Edit source. Restart Play: the client never hot-reloads.
- Play setup: Server parks the zombies (anchor HRP at y -400); Client Net.fire("Party","Solo","LastStop"), wait 9 s, then "Admin" "god" and "give" "Longbow".
- Dev attrs:
  - DevShot (CFrame), DevReload, DevPoseU (freezes u), DevBoltC (freezes the cycle), DevBoltPose / Grab / Back / Drop / Arc.
  - DevSwapT / DevSwapTR / DevSwapPocket: read at reload start, Studio only.
- Gate: paste handspeed.luau into the Client, then `_G.animHandSpeedAll({"Longbow"})` (tac, empty, bolt, 3 runs each; limit 0.15, target 0.12).
- Last numbers: 0.100 / 0.100 / 0.118. Clip scan (glove-corner depth vs gun boxes under DevPoseU): left into mag 0.026, into right 0.000.
- Offline track print: a lune script that loads Poses.luau with a CFrame/Vector3 env and calls Poses.magSwap(u, arg).
- Video frames: imageio_ffmpeg binary (Python313 site-packages), fps=8 tile contact sheets. Capture starts late: the action sits near the clip's end.

## Open follow-ups / known issues
- The left glove at the pocket dips into the bottom-left corner, partly in view (accepted; the user hasn't seen it).
- The bolt glove at the knob reads large (R6 glove ~1 stud from the eye). Ask the user if it bothers them.
- Not re-gated since the optics, recoil and dress PRs (#525 to #546).

## Gotchas
- (2026-12-14) Viewmodel handGrip/handGripBlend live in a do-block (top level is at Luau's 200-local limit: luaucheck "Out of local registers"); gloves are dressed via withRestHand.
- Shot then reload at once: the post-shot bolt cycle plays first. Don't mistake it for the reload in a video.
- The reload needs a non-full mag; a frozen DevPoseU action never ends (clear it). Spline keys without stop = true overshoot (arm blend hit 1.13): stop-key every hold.
- Tilt pitch turns grip-space "down" toward the camera, so a pocket at y -0.95 came at the lens.
- The gate's off() only skips pairs where both frames are off screen: crossing the bottom edge still counts.
