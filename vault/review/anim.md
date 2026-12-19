# Review checklist: viewmodel arms, reloads, melee (gates: tools/anim/*)

## Arms + hands
- E4 The default Knife's right arm is R6 style: ONE straight block (sleeve-coloured, glove-coloured end, the handle through it), no hand, fingers, glove, cuff or posed arm parts, no left arm. Every other melee keeps its hands/grips; guns: the left hand is the simple block fist.
- E5 Karambit, Firebreak, Hawk: right hand = custom closed grip (Viewmodel GRIPS), nothing sticking out of the fist, fist straight in line with the forearm; Tsukiyo / Ripsaw keep the block fist. Firebreak two-handed (left block fist on the haft), Firebreak + Hawk rests from the user's video / screenshot (fist low right, haft near vertical, head at the top). Each combo cycles 3 distinct directions (diagonal, overhead, backhand) with a held wind-up + follow-through and MeleeCam. Heads face like the user's refs measured on the view ray.
- E10 Clip scans cover the whole visible arm (fist, cuff, watch, sleeve), resting hold included.
- E30 Watch dial after swaps: Knife -> rifle -> Pistol (and Karambit / Ripsaw -> Pistol, a pistol reload): read the watch SurfaceGui Enabled + capture each time.
- E31 Teammate holds per weapon class (DevMates, FX/Others): every melee and two-handed tool reads as itself from side and front (chainsaw: both hands, bar forward and low, a push while grinding).

## Reloads
- E6 The new mag reads as a SEPARATE part (lighter body, baseplate lip), lines up under the well with a gap, then straight up the well axis; never through the grip or frame (clip-scan mag vs every gun part).
- E9 Longbow: after every shot the RIGHT hand visibly cycles the bolt.
- E11 Timing from a real-time video_capture of each reload, not frozen frames.
- E12 Gun close: small turns, no wide profile swing, the right arm never extends; compare side by side with the user-approved version.
- E13 Improve, don't remake: the PR shows a before/after sheet at the same u values (old main vs new).
- E14 A reviewer fix that moves the look far from the user-approved one is held for the user.
- E15 A one-beat tweak is diffed against the previous version of the SAME gun over the whole reload (Lune samples): only the intended u-range may change.
- E22 Hand-speed gate (tools/anim/handspeed.luau in Play; tac + empty, 3 runs, worst run, until 0.5 s after the end): no visible hand moves > 0.15 screen in 0.05 s (tune to <= 0.12); bolt-actions also a "bolt" row; block fists count via their glove pieces; off-screen-to-off-screen jumps don't count.

## Melee
- E8 Head/blade faces the way it cuts, edge forward; no haft too long or head too small. Firebreak rests upright.
- E16 Rest holds read like a Dead Island 2 viewmodel: fist low right, forearm in from the bottom right, weapon side-on, edge in; one-handers lean up and in, two-handers upright with hands apart, katana up and across, chainsaw low with the bar ahead. A stick held straight up or one big forearm = FAIL.
- E17 Front points into the world: melee_dotcheck.luau (Play) or melee.py tipDot / edgeDot: tip . look 0.1-0.5 at rest and swing start/end, edge . look > 0; sheet beside a real first-person reference of the same weapon type.
- E18/E19 Poses are a 2D landmark match per key to ONE time-aligned reference frame (the user's own refs first, anim-study.md): grip x/y, tip x/y, angle, visible length within ~5 %, printed on the sheet, our render overlaid at 50 %.
- E20 `python tools/anim/melee_gate.py` passes: every move at u step 0.005, 0.05 <= tip . look <= 0.5, <= 30 deg/frame; no floating forearm / sleeve end mid-view (melee sleeves run past the elbow; the arm rises from below the screen).
- E21 Follow-throughs stay near (melee_gate): hand at rest distance +-20 %, visible length >= 0.6 x rest, sweep off a screen edge and recover from below, forearm reaches past a screen edge, never end-on (axis . look <= 0.7), arm <= 20 % of the screen; sideways cuts use the wrist bend (MeleeMoves wf, wy).
- E24 Hand seating (Play, every frame): the fist wraps the handle on all four sides, worst gap <= 0.01; karambit index through the ring. Video-copied moves: <= 135 deg/frame, no spike > 1.8x both neighbours; side-by-side sheet (video | ours) before PR.
- E25 Full-speed video_capture of every swing, spaced and spammed; hand speed <= 0.3 screen/frame and <= 30 deg/frame on every visible frame; per-frame scan of EVERY rig part on screen besides the right forearm/hand and weapon; the inspect ends on the rest.
- E26 Weapon round trips leave nothing behind: switch gun -> melee -> gun quickly (mid-draw 0.1-0.55 s), slowly, and change the glove while a melee is out; every right-hand part + Glove_ piece back at its gun-rest offset from the RightArm bone (<= 0.005; tools/anim/roundtrip.luau). Draw flips stay in front of the lens (tip camera z < -0.3) and end on the rest without a snap. User 2026-12-14 (pistol grip after the karambit, karambit draw spin).

## Boss animations (BossPose)
- E32 A boss wind-up you dodge reads at normal speed: >= 2 s of distinct beats (grip, load, lift, top hold, coil, release, follow-through), every key eased, weight in the hips (feet planted within 0.15 of rest: lune bench), hands ON the held prop every frame until release (hand-to-grip <= 1 stud: arm IK, keys only place the prop); stills at each key + ONE real-speed video_capture before PR. Repeat complaint 2026-12-13: the Orderly throw "terrible and too fast" (1.2 s, hands floating).
- E33 Overhead boss poses under a low ceiling: bench ROOF=1 (warden_bench `top` < 14) + one still in a 14-stud asylum room; nothing through the ceiling, the ring/club still visible from the front. 2026-12-13: Warden whirl + club went into the ceiling on the upper floors.
- E34 A boss's signature look (the Warden's coat) stays on in every phase: grep the module for tearLayer / Layer removal; stills of each phase show it. User 2026-12-13.
- E35 Boss clip rework (dawn-boss-anim): lune metrics on every boss's own rig (stops <= 2, lock <= 1/14, asym + twist > 0 = no mirrored lockstep), stance knee 0-5 deg mid-stance (`boss_anim.luau knee`), the visual hit on the server's (BB.hitcheck: fists on the floor within ~0.05 s of WindUp, slam feet land 1.45), fists not sunk > ~1 stud into the floor; a real-speed video per boss (walk, smash, leap) + one before/after. User 2026-12-14 ("so rigid and poorly done"), lead (strips on a stand-in rig, bent knee read as a crouch).
- E36 Boss sweep (dawn-boss-anim): `sweep_bench.luau sweep <Kind>` on every changed kind: lowest tip over the floor 2.4-4 (never over a player's head, never in the floor), crosses dead ahead within ~0.05 s of 0.8, reach >= Sweep.Range - 1; foot plant visible in the video; a held prop (IVStand) 0 touching frames on every clip (`sweep_bench.luau iv`); in Play call Boss.Sweep.warn on a boss once and read the console (no error, 3 trails on the arm). User 2026-12-14 (slam/jump -> sweep; pole stuck in the arm).
- E37 Boss moveset changes: diff Config/Boss + BossBlackwell per kind against origin/main; every kind whose attacks changed (Slam.On, Sweep.On, a removed ability) is one the user NAMED for that change, else ask. User 2026-12-14 (Boulder lost his leap + smash to the sweep).
- E38 Held boss props (baton, prod, club, coil, torch): a Play scan of every prop part vs the body parts + floor over walk / sweep / throw / quake / lunge landing: 0 frames deeper than ~0.2 stud; the sweeping arm is the free one. Reviewer 2026-12-19 (Chief prod through the shoulders, Director cable tail through the head + coil through the sleeve, torch lanyard through the floor).
