# Reload study (Anim Lab)

Reference: CoD MW2 (2022) "All Weapon Reload Animations in 20 Minutes" (YouTube fPuF5Fv8QLM, 19:51, 480p). Motion only:
no assets, no sounds (the user's CoD rips are never uploaded). Read frames in the built-in browser with in-page canvas
contact sheets (seek, drawImage, grid with timestamps), screenshots only, nothing saved.
Video order per gun: Tactical (only when different) - Empty - Empty + Fast Hands - special mag. The capture holds the
camera still (palm trees never move), so camera motion below is ours to add, small.

## Our gun -> reference (mm:ss)
- Pistol / Sovereign: P890 0:14, .50 GS 1:00 (hand cannon), 9mm Daemon 0:00. Warden: Basilisk 1:30.
- SMG / Rattler / Vandal: MX9 4:08, Vaznev-9K 7:08, Lachmann Sub 8:03, VEL 46 6:01.
- Ranger / Patriot / Brigand / ArcCoil: M4 11:38, Kastov 762 7:36, M13B 11:07. Kestrel (bullpup): FR Avancer 4:37.
  Bulwark: Lachmann-762 8:59, TAQ-V 12:42.
- MG / Hammer (belt): RAAL MG 16:51, Sakin MG38 16:34. Mag LMG: RPK 7:46.
- Shotgun (tube): Bryson 800 3:28. Mauler (drum): KV Broadside 6:49. Coachgun: Lockwood 300 2:42 (ours is approved: hands off).
- Longbow: SP-R 208 14:01, MCPR-300 15:13. Quarrel: Crossbow 17:24. Thumper: SPW 40MM 17:28, RPG-7 17:49.

## What every CoD reload does (the grammar)
1. **Anticipation** (0.05-0.1 s): the support hand leaves first and the gun dips a hair before the big move.
2. **Presentation**: one big, fast turn (0.2-0.3 s) that shows the action to the eye: muzzle up 35-50 deg, the gun
   yawed/rolled so the mag well or port faces the support hand, lifted toward centre-right. It overshoots and settles
   (~0.1 s). Ours tilt 20-35 deg and read flat next to it.
3. **Old mag**: pistols and ARs DROP it (the release, it falls on its own: no hand); the .50 GS FLICKS it out with a wrist
   snap of the gun (it flies sideways). AKs and SMG tacs grab, pull, toss. Either way the hand is never idle.
4. **Travel**: the hand dips off screen (bottom-left) and is back with the fresh mag in ~0.3 s. The gun holds still
   (a slow drift, not frozen).
5. **Line-up beat**: the mag stops in the mouth of the well for ~0.05-0.08 s (a real stop), then goes in.
6. **Seat**: a palm push / slap: the gun bucks UP 2-4 deg and back, a short bounce.
7. **Action** (empty only): pistol = overhand rack, the gun turns muzzle-LEFT and comes closer so the hand runs over the
   top; AR = palm slap on the bolt catch on the left of the receiver; SMG (MX9) = hand up over the top to the handle;
   AK = handle on the right. The release makes the gun jolt (recoil-like, 0.05 s).
8. **Return**: fast (0.25-0.35 s, ~15% of the reload), past the hold and back (overshoot ~3-5 deg), settled.

## Timings (fractions of the reload)
- Pistol tac, P890 1.7 s: dip 0-0.05 | turn up + roll 0.05-0.18, overshoot to 0.22 | mag drops 0.22-0.3 | hand away
  0.25-0.45 | fresh mag rises 0.45-0.62 | line-up 0.62-0.68 | in + palm 0.68-0.8 (gun bucks) | return 0.8-0.95 | settle.
- Pistol empty, P890 1.9 s / .50 GS 2.4 s: same to the seat (~0.6), then the gun swings the other way (muzzle left,
  closer) 0.6-0.7, hand over the top racks 0.7-0.8, gun snaps back upright with an overshoot 0.8-0.95.
- AR empty, M4 2.7 s: hand off + turn 0-0.2 (muzzle up ~50 deg) | mag falls 0.2 | new mag 0.3-0.55 | in 0.55-0.62 | slap
  the bolt catch 0.62-0.7 | return 0.75-0.95.
- SMG empty, MX9 2.6 s: like the AR; the hand goes up over the top to the handle at 0.7.
- AK tac, Kastov 762: grab + pull with a forward rock 0-0.25, toss down 0.3, fresh mag rocks in nose-first 0.45-0.6.
- Belt LMG, RAAL ~6 s: lift + turn, cover UP (big arm move), box out/in (gun dips), belt laid, cover SLAM (gun jolts
  down), return.
- Pump, Bryson 800: gun rolled port-to-the-hand; one shell per ~0.75 s: up from below 0.3 s, thumb push 0.15 s (gun
  bobs down a little each push), hand drops 0.25 s.
- Bolt rifle, SP-R: the gun stands almost vertical, right side out, rounds go in the port one by one.
- 40 mm, SPW: muzzle straight up, hand brings the round from below, push, slap shut, gun drops back.

## What survives OUR style (simple straight arm, one block fist, no fingers)
- Keep: anticipation dip, the big presentation turn (bigger than ours now), overshoot + settle on every big move, the
  line-up stop, the seat buck, the release jolt, the fast return past the hold.
- Keep: pistols drop the mag on their own (no hand needed); a wrist flick throws it for the hand cannon.
- Keep: the pistol's empty rack as an OVERHAND block-fist pull along the slide with the gun turned muzzle-left (reads far
  better than an invisible thumb release); the fist must stay off the eye (near-plane rule, models-vfx.md).
- Drop: finger work (thumb on release, finger-flicks, cover latches). Use a gun motion instead (flick, buck).
- Drop: hand-over-hand mag swaps (two mags in one hand).
- Camera (ours to add, tiny): a 0.5-1 deg roll with the presentation, a 0.3-0.6 deg dip on the seat and on the release.

## Review loop (Blender)
- `tools/anim/sample.luau` samples a reload straight from Poses.luau (grip CFrame, posed-left offset, block hand, slide,
  magAt, cues per u). Run it with Lune (`tools/anim/sample_lune.luau jobs.json`) or paste it into Studio's command bar
  with a CLONE of the Poses module (require caches). Blender plays exactly those numbers.
- `tools/anim/review.py` (blender -b --factory-startup --python ... -- samples.json i outdir): our arms (ModelKit Arms) +
  the gun (BoxKit > ArmouryKit > GunKit > ModelKit, like BuildModels) in camera space, vertical FOV 75, near plane 0.1,
  composed like Viewmodel.update (hip * ELBOW * grip * ELBOW^-1; slide, mag, posed left arm, the straight block arm).
  Constants are read out of Viewmodel.luau, so the scene follows the game. Also traces the muzzle / fist on screen and the
  straight arm's nearest on-screen depth (vault rule: >= 0.25 from the eye).
- `tools/anim/sheet.py`: 15-frame contact sheet (u, seconds, cues, muzzle + fist paths) + curves (turn, shift, fist
  height, slide) + "arm nearest the eye". Sheets go to `assets/anim-review/<gun>/vN-<tac|empty>.png`, one per pass.
- Pose picking: render the held frame for 6 candidates side by side, pick, then the whole clip. A rotation about the grip
  (not the elbow) = position d - R*d + offset with d = -ELBOW (grip keys are applied about ELBOW).
- Read every sheet for: the action hidden (behind the right wrist/sleeve), no anticipation, mechanical spacing (curves
  with flat ramps), holds that freeze (no drift), the arm crossing the eye, and the return (fast, past the hold, settle).

## Passes log
- 2026-11-27 pass 1: index + pistol (P890, .50 GS), AR (M4, Kastov 762), SMG (MX9), RAAL belt, Bryson pump, SP-R, SPW.
  Next: the prototype (pistol family) in the Blender review loop.
- 2026-11-27 pistol (Pistol + Sovereign share RELOAD.Sovereign), v1 = game: the turn was mostly roll (-34) so the eye saw
  the back of the slide; no anticipation; the mag well and the fist sat behind the right sleeve all through the load; the
  empty slide release was an invisible thumb. v2: presentation lifted 0.25 and pitched 30 / yawed 25 / rolled 35 ABOUT THE
  GRIP (left side + grip read), anticipation dip, flick, drift, buck; rack added: the arm crossed the eye (nearest 0.2).
  v3: rack pose muzzle-LEFT, out and low (CoD does muzzle-left too), fist on the slide's left side: arm >= 0.57. v4: roll
  45, the fresh mag comes in from the left of the grip. Lesson: a rigid right wrist means the grip bottom sits behind the
  right sleeve from the eye whatever the turn; only the approach reads, the seat stays half hidden (as in v1). Rolling
  muzzle-up-left showed the slide's back (and the user's rule is "tilts right").
- Lune 0.11.1 (`~/.tools/bin/lune.exe`, user-approved 2026-11-28) runs Poses.luau offline for the Anim Lab sampler; Studio isn't needed to evaluate keys.
- 2026-11-28 pistol v5 (user on v4: 'great', but the mag-in read as mesh clipping): the fresh mag now stops square under the well 0.39 out (mags 0.30-0.34 long + 0.05 gap) and goes straight up the axis; lighter mag body (BuildModels RECOLOR), dark baseplate as the lip. `tools/anim/clipscan.py` (mag OBBs vs gun parts, overlap allowed only with no sideways offset) caught v4 (MagBody 0.07 into MagWell while 0.06 sideways); v5 clean, Pistol + Sovereign, tac + empty.
- 2026-11-28 pistol Play gate (TestLock ANIM, Outbreak-studio on the branch): in-game scan (mag parts vs gun parts, block fist vs gun parts, every u at 0.01) found what offline couldn't: the rack fist (rotated with the arm) sank 0.056 into the Pistol's SlideLip at the haul -> RACK (-0.19, 0.15); the seat overshoot pushed the fist 0.007 into the fatter Sovereign grip -> 0.003. Final: no mag clips, fist <= 0.005, fist >= 0.63 from the eye, Pistol + Sovereign, tac + empty; console clean. Sheets v6. Lesson: the offline clip scan covers the mag; the block fist's orientation comes from the arm, so scan the fist in Play (or add the arm frame to clipscan).
- 2026-11-28 pistol v7 (playtest-reviewer FAIL on v6): from the eye the well sat on the right glove cuff, so the fresh mag vanished into the sleeve and the seated block fist sank 0.08 into the cuff; the rack fist slid 0.10 while the slide moved 0.02. Fix: the load pose turned muzzle-LEFT (yaw 60, still rolled right) = the gun in profile, the mag + gap readable; the fist holds the mag from its lower-left (seat gap 0.12 + side offset, folded into seatGap so the mag still moves only along the well); exits left first; RACK on the upper rear of the slide, moving only with the slide (0.02). Offline: review.py fistHit (fist vs right arm + gun) reproduces the reviewer's 0.08 -> now <= 0.008.
- 2026-11-28 pistol v8 (reviewer FAIL on v7: the fist sat 0.12 under the mag and off screen while it went in, still in the right cuff at the seat, the rack on the slide's middle): the gun further out + up (fist + mag on screen from u 0.46), the fist touching the baseplate from its front-left (gap 0.09 + V(-0.06,0,-0.08)), RACK on the slide's rear (z +0.1, y 0.2). Offline: fist vs right arm/gun 0, cover <= 10.7 %.
- 2026-11-28 pistol v8 reviewer: Pistol PASS; Sovereign FAIL only on the rack (one spot sat on the front of its short slide, the slide being locked 0.13 back). v9: pistolSpec(RACK) per gun on the LOCKED slide's rear serrations (Pistol z 0.15, Sovereign z 0.21, y 0.16).
- 2026-11-28 rifles (Ranger = M14-like, Patriot = M16, Brigand = M4; refs EBR-14 13:23, M16 11:52, M4 11:38). swapSpec gains per-gun `clear` (the Anim Lab path; guns without it are unchanged): anticipation, swing past the pose, the old mag straight out along the well until clear (v1 drifted sideways while still in the well: 0.011-0.021 into the well walls on Patriot/Brigand), toss, the fresh mag square under the well with a gap, straight up, buck, drift. v2 (big CoD lift) put the arm over 15 % of the screen at the well -> v3 lower and out (RIFLE_LAB). The slap (unchanged since v1) peaked at 13.4 % -> RIFLE_SLAP (left side a touch down, low, out): 8.9-9.5 %. v5: early 0.93 so the slap follows the seat (v4 drifted 0.5 s). Arm-cover check = review.py `cover` (the vault's 24x14 box grid, 16:9 + 21:9). Kit Sling* parts are skipped (Strap draws the rope).
- 2026-11-28 rifles Play gate: in-game scan (`tools/anim/ingame_scan.luau`, every contact per frame minus the rest pose's own) clean on Ranger/Patriot/Brigand tac + empty: no mag clips, fist only on its hold (<= 0.045, a touch deeper at the dip / re-grip). Scan traps: FireRateMult 0.0001 hangs a BURST gun (Patriot) for hours (its burst loop sleeps 1/(Rate*mult)); a tac reload needs a real R keypress (execute_luau's `require` is a separate module copy, Gun.reload there does nothing); 'sideways' must be measured off the gun's MagWell axis, not the mag part's UpVector (the Patriot's curved mag is canted 15.5 deg -> false 0.075 clips). Open: the Ranger's rope sling (Strap.luau, no hand collision) sweeps through the left fist (up to 0.08) whenever the gun swings; follow-up, not the reload keys.
- 2026-11-28 SMGs (Hornet = MP5, Rattler = MAC/Vector-like, Speakeasy = Thompson-like with the OVERRIDE box mag; refs Lachmann Sub 8:03, MX9 4:08): same swapSpec `clear` path, SMG_LAB pick (~8 % at the well). Empty charges were 12-15 % of the screen: RIFLE_SLAP charge pose for all three, `wrap` (the waypoint round the seated mag) lower + closer, Rattler's handle approached from below (handleVia): all <= 11.0 % (16:9), <= 8.3 % (21:9). Gotcha: a local pose table used ABOVE its definition is nil in Luau (silently the default). tools/anim/kits.py = BuildModels' view of a kit (OVERRIDE, RECOLOR, DROP) for every offline tool.
- 2026-11-28 belt LMGs (Grinder, Hammer; refs RAAL 16:51, MG38 16:34): box swap on the clear path, HEAVY_LAB (~7-10 %), RIFLE_SLAP for the slap (v1 13.4-13.7 % -> 9.8 %). The belt (Link<i>, Round<i>Case/Bullet) hides while the box is out (arg.out1): clipscan + review skip it then (v1's 'clips' were belt rounds). Kept the box swap (no CoD feed-cover lift: a cover needs a hinge rig we don't have).
- 2026-11-28 LMG Play gate: the contact scan skipped the fist vs the mag group and can't see a hit that falls short: the MG slap landed on the belt rounds sticking out of the receiver (0.022 deep) and never reached the receiver (0.056 short); the offline rig hides the belt. First fix overshot (0.038 in: the gun's own jolt drives it into the fist), final handle V(-0.036, 0.014, 0.03): receiver 0.003-0.007, belt clear. Hammer slap 0.003 short of its feed guide (fine). Tool: `_G.animSlap` + fist/mag contacts in ingame_scan.luau. Mag tone: a mag the same hex as its well (Ranger, Rattler) hides the line-up beat -> RECOLOR lighter steel, checked per class.
- 2026-11-28 LMG v3 (reviewer FAIL on v2's box carry): the MG's tan box hid its 0.10 line-up gap from the eye -> `lineup` option (the beat's depth under the well), MG 0.1 (~0.15; v3 frame u 0.60 shows sky between). The Hammer's shorter box left the fist 0.026-0.038 under it (corner contact) with the shared magGap 0.08 -> 0.05: review.py `fistMag` (SAT fist vs the carried mag) now 0.001-0.011 over the carry (the MG's accepted 0.004-0.014). Class rule: magGap is per box, check fistMag on every new mag/box.
- 2026-11-28 Vandal (Glock-18/X13-like stick mag), Mauler (KV Broadside drum), ArcCoil (cell): clear path. v1 Vandal pulled its long mag sideways while 0.25 of it was still in the grip (0.064 into MagWellFlare); now straight. Empty charges v1 13.7-14 % -> <= 10.4 % (RIFLE_SLAP, wrap, Vandal handleVia from below).
- 2026-11-28 specials Play gate: Vandal + Mauler mag bodies were dark on dark (RECOLOR, REV b19); the Mauler's charge return cut its seated drum's front corner 0.07 at u 0.94 (one frame) -> `backVia` waypoint (left of the drum, in front of its face): clear. Scan traps: the ArcCoil cell is a cylinder (its UpVector is sideways; use the CellWell's up), and a charge gun ignores shots 0.2 s apart (0.8 s).
- 2026-11-28 specials v3 (review: Vandal V1 + Mauler M1/M2, lead OK for the SIMPLE holds): Vandal gets the pistol family's profile turn (its stick mag goes up the grip like a pistol's; under SMG_LAB the gap sat behind the right cuff) + lineup 0.13; Mauler resting hold 0.11 left / 0.12 fwd (review.py armMag search: the wrist was 0.10 in the drum, now +0.015 clear; fist still on the HG ridges 0.028), tac return via a point in front of the drum (tacVia), backVia/tacVia re-expressed against the new hold; Vandal hold 0.03 left/0.02 down/fwd (cuff 0.02 in the guard plate -> +0.010). Offline whole-arm metrics clean, cover <= 9.8 %.
- 2026-11-28 Warden (Python/Model 19-like; ref Basilisk 1:30): Poses.revolver's gun is keyframed now (anticipation, flick out, dump pushed OUT: the old 38 deg flip about the elbow swung it into the camera, buck on the loader, flick shut, past + settle); cylinder/loader windows kept; the load pose lower + out (14 % -> 10.1 % arm cover; the gun reads smaller). review.py: Cylinder swing about the Crane marker, ejector, chambered rounds hidden while dumped, Loader shown + riding the hand.
- 2026-11-28 Warden v3 (review FAIL A1-A3): the empties now leave the cylinder's chambers out of its back (GunFX RevolverEject; they spawned at the muzzle via the pistol ejectCasing); the block hand + loader exist only below the frame (u 0.33-0.8, pocket V(-0.1,-0.6,0.3): the muzzle-up dump lifts grip space into view) and the empty loader leaves with the hand, its rounds staying in the cylinder (loaderFull); the swung cylinder + loader 0.03 further off the frame (CYLINDER_OUT; turning past 90 about the crane only slid the rear band along the frame). review.py loaderGun/cylGun.
- 2026-11-28 rest-layer review: Kestrel/Bulwark/Shotgun all FAIL -> split. Bulwark ships alone (B1: lighter mag + lineup 0.1). Kestrel (a bullpup: its well sits right under the right wrist, the seated mag is already 0.11 inside the right glove cuff; no gun tilt changes that since both ride the gun) and the Shotgun (S1 end pump racks before the hand lands - real time only; port line-up hidden under the gun; stock over the screen; shell perched on the knuckle) need a pose design pass of their own (branch claude/anim-rest).
- 2026-11-28 Kestrel (FAMAS/AUG bullpup, keeps its own tilt: the well sits behind the grip) + Bulwark (FAL/SCAR-H): clear path; Bulwark's rock-in dropped (E6 straight); v1 Kestrel 0.003-0.005 sideways clips, Bulwark empty 15.5 % arm -> <= 10.4 %.
- 2026-11-28 Shotgun (Breacher, 870-like; ref Bryson 800 3:28): Poses.shellIn per shell = an arc up from under the gun (v1 went belt->port in a straight line), a line-up beat behind the port, a push a hair past home, the gun bobs down with each push and settles, an arc back down. review.py: kind shellIn (LOAD_TILT, fist from the belt).
- 2026-11-28 Shotgun v3: the closing pump waits for the hand (pumpLoad; E11 video: the fist lands f128, the stroke ~f132), the shell seated in the fist's front face (SHELL_IN_HAND; port compensated so the shell enters the same spot), line-up below the port (no trigger-guard butt), load tilt rolled -42 and lower. Process: an edit's trailing comment swallowed a ',' and the whole client failed to load in Studio (the arms vanished) - run tools/anim/luaucheck.luau (Lune luau.compile) on every edited Luau file before a sync.
- 2026-11-28 Shotgun v4: E11 video trick - the MCP video_capture viewport is ~2.4:1 (952x392) and crops the fore-end/left fist at the default FOV; for the capture only, bind a late RenderStep that sets camera FieldOfView 100 (never Settings.set "Fov": it saves to the server), unbind after. Pair the video with a RenderStepped log (pump offset vs Handle, fist in pump space) - a 0.17 pump stroke is a few px in the video. Note: the Reloading attr clears before the closing pump, so log for a fixed window, not "while Reloading".
- 2026-11-28 Shotgun v4 review: S1/S2/S3/shell/pump-back PASS; FAIL E10 at REST (fist 0.03 into the pump ribs, cuff 0.024 into the flare) - a pre-existing hold the scans had only checked mid-reload. Fix: rest fist 0.03 lower (SIMPLE.Shotgun.fist y -0.155). Every-frame armHits over a whole reload is the cheap E10 sweep (worst 0.020). Open nit: the hull shows ~0.1 s after the rear of the closing stroke (on the forward stroke).
- 2026-11-28 Thumper (ref SPW 40MM 17:28 / RPG-7 17:49): its own pose (Poses.thumper, BREAK th* keys; the Coachgun path untouched, Lune 1001-frame byte-identical). Twist: no ejector - the block fist hooks the spent case, draws it and flicks it away (CaseToss, GunFX flings the hand's copy), round up on an arc, line-up beat, thumbed in short (slides home), slap shut from under as the gun rises. Lessons: (1) a break-action with a tall receiver hides its open breech from behind - present the gun's SIDE (muzzle-left 35, its left side to the eye), a muzzle-up cant pointed the bore at the eye and the fist hid the round; (2) a round's rim sits ~0.125 behind its centre (the seat = the body centre): the fist stands thRim behind the centre or it's inside the case; (3) the fist works in one space there (offsets from rest, arg.single), so the loading shoulder (arg.straight) can blend anywhere without the fist jumping; (4) a toss/route in grip space can point at the eye once the gun turns - aim it in camera terms; (5) every-frame E10 sweep + round-vs-frame sweep (skip the barrel/bands/breech ring: box-vs-tube) before captures; (6) vidframes now names f_%03d (f_%02d sorted f_100 before f_11 and scrambled a sheet).
- 2026-11-28 Nova (ref P890 0:14 / .50 GS 1:00): Poses.RELOAD.Nova = the keyed pistol reload, always tac (no slide), plus our beats: the dip is a vent (Vent cue, hiss + puff) before the flick throws the cell; the fresh cell's PowerUp hums in the hand (small fast rolls u 0.74-0.835) before the return. Pistol + Sovereign Lune byte-identical (tac + empty). Play: arm <= 0.013, the cell 0.014-0.015 at every u = its seat in the model.
- 2026-11-28 Nova v2 (review FAIL -> fixes): pistolSpec(RACK, LINE) - the line-up depth is the mag's length + 0.05 (the Pistol's 0.39 hung the 0.13 cell 0.26 under the well); Vent cue on the dip puffs smoke off VentL2 (rising: aimed left it billowed at the eye and hid the cell drop); PowerUp swells the jar core (Viewmodel powerAt, 1.8x). Lesson: a cue that only plays a sound is not a visible beat - check every "twist" reads in the E11 video.

## Wrap-up (2026-11-28, Anim Lab session end)
- Shipped this run: Bulwark (#379), Shotgun (#380: shell-in arcs, closing pump waits for the hand, rest off the pump), Thumper (#381: hook-and-flick, round on an arc, press the breech shut; Coachgun byte-identical), Nova (this PR). Earlier: Pistol/Sovereign, SMG family, rifles, MG/Hammer, Mauler, Vandal, ArcCoil, Warden, Quarrel, Longbow.
- Parked: Kestrel redesign (claude/anim-kestrel-slip: the gun slips in the hand); Gale scrapped (user).
- Open for the user: the pistol family's RIGHT glove cuff sits on the mag/cell axis under the grip (Pistol mag 0.059 through it, 0.036 at rest; Nova cell 0.058, 0.021 at rest; Sovereign shares the builder) - only moving the approved right-hand hold fixes it (or the slip rig). Shotgun hull spawns at ~25-45% of the rear stroke (smoke vs review); Eject ~0.03 later if wanted.
- Gate kit that worked: Lune byte-identity for every shared-code change (sample_lune: Coachgun, Pistol/Sovereign); Play every-frame E10 sweeps (arm vs gun, round/cell vs gun AND vs both arms); E11 videos (video_capture -> vidframes.py -> numeric-sorted sheets; FOV override when the fist leaves the 2.4:1 viewport); playtest-reviewer on the FINAL build.
## Desert Eagle research (Sovereign, 2026-11-28; user: "you didnt research into it like i asked")
Source: "Desert Eagle - Reload Animations in 125 Different Games" (YouTube d96arQkDohE, PC Gaming Videos, chapters per game);
read in the built-in browser with canvas contact sheets (motion only, nothing saved). Times = video time.
- MWII 2022 (2:22; the first part is akimbo, single gun from 147.4): 147.75 the gun goes muzzle-UP + rolled, close and right
  of centre, slide locked; 148.1 tips muzzle up-left to show its left side while the left hand brings the mag from below;
  148.45 the palm pushes the mag home (gun ~45 deg, centre-right); 148.8 swings back up for the slide release. The gun never
  leaves the lower-right quarter.
- CS2 (6:10, 370-372.4): the closest to the user's ask. The gun barely leaves the hip: a small tilt (muzzle up-left ~30,
  rolled to show its left side); 370.9 the mag drops free; 371.2 the left hand brings the fresh mag from below; 371.5 palms it
  home under the grip; 371.8 slide release; 372.1-372.4 settles back to the hip.
- Battlefield 4 (0:19, 19.8-23.3): turned ~90 muzzle-left, held centre-right; the flat left palm SLAPS the mag home from
  below (20.8-21.3); then rocks muzzle-up for the slide (22.3-22.8).
- Insurgency Sandstorm (2:05, 126.4-129.7): low right, turned a little muzzle-left (left side shown); mag drops; the left
  hand brings the new mag up into the grip; the gun stays low and close.
- MW2019 (0:06): akimbo (both guns dip below the frame for the swap) - not our case.
Grammar for a hand cannon: the gun stays LOW-RIGHT and CLOSE; a modest tilt muzzle-left/up (30-45) rolled to show the
left side + grip; the heavy mag DROPS free (no throw); the fresh mag comes up from below and is PALMED/SLAPPED home (a
heavier buck than a pistol); empty: a slide-release click (thumb) and a jolt as the heavy slide slams, then a settle.
Ours (Sovereign = hand cannon): Pistol v9's structure (user-approved v5 look) with the hand-cannon weight: a palm slap +
bigger buck at the seat, a heavier slide jolt, a slightly longer settle; tilt kept small (no profile turn, no extended arm).

## Melee rest holds (Lane B, 2026-11-28; user: "holding almost all of them apart from knife super awkward")
Reference: Dead Island 2 "All Melee Weapons Showcase" (YouTube h3dMb2pM9Xs; crowbar 2:53, cleaver 4:12, axe 6:26,
fire axe 9:59, katana 10:22, sledgehammer 18:10), idle frames only, read in browser contact sheets, nothing saved.
- One hand (crowbar, cleaver, axe): the fist sits LOW RIGHT (~65 % across, bottom 15 % of the screen), forearm in from
  the bottom-right corner, wrist cocked so the weapon leans UP and INWARD 30-45 deg off vertical; the head / blade sits
  in the upper-right quarter, side-on, edge toward the centre. Nothing crosses the crosshair at rest.
- Two-hand heavy (sledge, fire axe two-hand): hands APART on the haft (lower hand at the bottom edge, upper hand a
  forearm's length up), haft near vertical leaning a little right, head up right of centre; both forearms in from the
  bottom (left one from the bottom-centre / left, crossing toward the haft).
- Katana: both fists together on the long grip, low centre-right; the blade goes UP and ACROSS to the upper left
  (~40 deg off vertical), the edge forward, the tip high in the left half. Reads long and clean, never covers the
  crosshair.
- Knuckles / short blade: fist forward and low right, knuckles toward the target, blade tip forward-left.
- Chainsaw (no DI2 one; L4D2 / Back 4 Blood grammar): body low right, bar forward and a little down/left toward the
  centre, right hand on the rear grip, left hand over the top wrap handle with its forearm in from the bottom-left.
- Our twist: block fists (no fingers), a slow breathing sway the swings start from; heads bigger than DI2's.
- Pass 1 (Lane B, 2026-11-28): offline loop tools/anim/melee_solve.py (camera-space grip spot + haft / forearm / edge
  directions -> HIP + HOLD + SIMPLE fist) -> tools/anim/melee.py (Blender render of the BUILT melee from
  tools/anim/melee_dump/*.txt + whole-arm SAT scan, fist-round-handle wraps split out, off-screen contacts flagged) ->
  assets/anim-review/melee/<weapon>.png. Kept swings as keyed: every contact still lands on / beside the crosshair from
  the new rests. Left over: the left cuff grazes the butt in the flat cuts' wind-ups (AxeCleave 0.12, KatanaFlat 0.10,
  ~0.06 s): a fixed left shoulder can't follow a weapon laid on its side.
- Pass 2 (2026-11-28, user: "why is the front of the weapons facing the player instead of outward"): pass 1 stood the
  weapons up (grip->head . camera look: Firebreak -0.14, Hawk 0.16, Tsukiyo 0.31; the approved plain knife 0.92). DI2
  frames side by side (fire axe, sledge, axe, hunting knife, katana) all run the weapon up AND away from a low-right fist.
  New rests 0.70-0.84, edges away. The #369 swings already pointed out at contact (0.6-0.96), so Viewmodel SWING_FROM
  eases each swing from the new rest into its unchanged #369 weapon path (A * keys * C); where that path put the forearm
  across the lens (Tsukiyo diagonal 43 %, Knuckler punch 32 %) the fist turns on the handle to a searched swing grip
  (`hand`). Gate numbers come from melee.py tipDot / edgeDot and tools/anim/melee_dotcheck.luau in Play.

## User melee refs (2026-11-28, user screenshots via Anim Lab; outside the repo: scratchpad ref3 / shared notes melee/v3-userref)
16:9 frame fractions (0,0 top left) — melee_rest2d.py inputs; these beat any other reference (review E19).
- Firebreak (fire axe, DI2): ONE hand mid-haft, grip 0.58,0.81 -> head centre 0.72,0.58 (42 deg, length 0.34), head right of centre just below the horizon, handle runs on below the fist; td 0.2, face=1,0,-1 (head side-on, edge right), HOLD slide 0.55. Left arm away.
- Tsukiyo (katana, DI2): fist at the bottom edge 0.61,0.97, blade near-vertical (66 deg) out past the top (tip 0.86,-0.02), td 0.1 (tip.look 0.16): the fist ~1.35 out so the tsuba stays small.
- Knuckler (DI2 military-knife stance): right fist 0.73,0.78, blade up-left to 0.59,0.49 at the horizon (131 deg), td 0.3; left hand up as a guard low left (block fist, SIMPLE guard = camera point (-0.66,-0.56,-1.3)).
- Ripsaw (BO1 chainsaw, 9:16 crop = middle 31.6 % of a 16:9 frame): bar upright just right of centre, nose 0.54,0.24, rear grip below the frame (0.56,1.25), td 0.25, chain underside toward the centre (face=-1,0,0).
- Long guns in a pistol-style reload (Vandal, Nova; Play 2026-11-28): on the Pistol's pitch (~30) the long body's muzzle rises
  over the crosshair. LOWERING the gun hides the hands' work below the screen; cut the PITCH instead (~0.01 y per degree at
  the muzzle), keep the grip at its old height (y about -0.2) and pull z back (less pitch pushes the grip out). Measure grip +
  muzzle in camera space at u 0.25/0.45/0.6 and the fist/mag screen Y before the video.
- The turn pivots about the ELBOW (~1.37 behind the grip): 1 deg of pitch moves the whole gun ~0.024, so "raise + pitch down"
  cancels. A long grip mag (Vandal) held low hangs its line-up off-screen whatever the pose: line-up gap 0.05 and the gun
  MEETS the fresh mag (o.meet, the user picked this "close and low" option C: up + tipped for the line-up beat, back down for the seat). A short cell under a pistol grip
  hides behind the right forearm: line it up a touch forward-left (o.lineOff), it slides onto the axis going up.
  Offline check: ANIMLAB_TRACE_ONLY=1 review.py -> trace.json muzzle/grip/fist/mag screen positions (tune before Play).

## Firebreak video (user ref 2026-11-30: YouTube oxlSfnAg40M "FPP Melee Animset - Tweaking For More Powerful Attacks", 24 s, 720p; browser contact sheets, muted, nothing saved)
- Rest (8.5 s, 10.4 s, 13.0 s): one hand low on a long haft at the bottom right, haft near vertical (leans a little right going up) along the right edge, head at / over the top.
- Forehand (10.9-11.5 s, 20.4-21.0 s): the fist lifts, the haft stands up and tips toward the centre (head into view), whips right to left across the middle in ~0.2 s, ends laid out left with the fist at the bottom edge, held ~0.3 s, rises back.
- Heavy overhead (1.7-3.0 s, 5.8-6.7 s, 14 s, 19 s): the fist rises, the axe cocks back over the head (the arm crosses the view, haft up-right off the top), held ~0.4 s, a very fast chop down (< 0.1 s), the axe stays below the frame ~0.3 s, recovers from the bottom right.
- Camera: the horizon rolls / dips several degrees with the swings. Ours (Combat/MeleeCam): <= 4 deg, eased.
- Our rig: the haft is square across the posed fist (no wrist bend), so a haft laid past ~45 deg left forces the forearm in from above; the fist goes down past the bottom edge there instead (as in the video).

## Karambit video (user ref 2026-11-30: YouTube 3jTjra0vEqM "FPS Knife Animation Pack 2 - Karambit Knife", 77 s; contact sheets, muted, nothing saved)
- Idle (0 s, 9 s, 18 s): right fist low right (~0.65,0.8), forearm in from the bottom right, reverse grip: the claw curls out of the pinky side to the right and down, the ring at the index finger.
- Slash (4.8-5.4 s, 14.2-15.3 s, 23.4 s): cocked to the right edge, the arm drives across right to left at chest height, claw hooked under the fist, ends centre-left, back.
- Hook (5.8-7.0 s): the arm reaches up-left, the claw hooks in, a fast pull back down to the right.
- Stab (26.2-27.4 s): drawn back low right, a straight drive forward into the centre.
- Ours: HOLD Rx -105 * Rz 180 (the claw curls forward: Rz 200+ turned its tip toward the camera, tip.look < 0.05), slid back 0.07 so the ring meets the index finger; no left hand; MeleeCam keys small.
- Karambit fancy set + inspect (2026-11-30, v2 model #414): MeleeMoves.inspectSpin (slide out 0.18-0.28, two turns 0.28-0.74 eased, back 0.74-0.84); Viewmodel weapon = grip * SPIN * flex * hold with SPIN = T(ring + 0.07 fwd * b) * Rot(fwd, spin) * Rot(hole x fwd, 90 b) * T(-ring); GRIPS KarambitOpen while out; melee.py shots spin / spinOut / grip render it. The forearm must reach into the scene (roll -110 at the inspect keys) or the spin plane lies flat.

## Karambit inspect video (user ref 2026-11-30: YouTube PoLxoSm76P0, 'Roblox Karambit Inspect Animation Showcase (Blender)', 12.6 s = loops of ~3.8 s; contact sheets, muted, closed)
- 0.5 rest; 0.6-1.5 the arm rises while the knife flips round the index finger in the ring ~3 times (blade arcing up over the fist), swaying left (1.2) and back; 1.6 presented (handle level over the fist, claw down-right); 1.7-3.4 the wrist turns it over (handle up the side, claw out lower-left), slow drift; 3.6 lowering; 3.8 a flat whip spin; 4.0-4.2 caught, rest.
- Ours: MeleeMoves.inspectSpin SPINS {0.06-0.28: 1080 deg, 0.845-0.915: 360 deg} about the ring's hole axis (the knife 0.05 out along the finger, the hand open: GRIPS KarambitOpen, index still curled in the ring); KarambitInspect arm keys 3.8 s (roll -110 for the look, author midpoints keep a key's roll). The flips pass behind the wrist for a few frames (cuff 0.05-0.06), like the video.
- Karambit grip re-fit to the Claude Design model (0629e5e): fist at z 0.10, middle/ring/pinky in the three handle grooves, index in the ring (0.103 up, 0.032 forward); rest + all moves re-authored. Re-fit the grip whenever Lane A reshapes a melee (dump from MeleeKit, Grip at the origin). (2026-11-30)

## Melee swings as frames (2026-12-16; user: "60fps framing ... accurate angles", Firebreak / Tsukiyo / Hawk)
- Cause of the "off" angles: solved keys joined through EULER angles flipped the arm 100-180 deg for a frame or two at contact.
- Now: `tools/anim/melee_swing.py` holds a few WEAPON poses per move in camera space (fist, haft direction, edge direction),
  joins them by quaternion, smooths over time, bakes 60 fps into `Combat/MeleeFrames` (generated; edit the tool). Give it a
  folder to get review sheets. `MeleeMoves.pose` samples them Catmull-Rom. Time / Hit in Config/Weapons must match the tool.
- The edge direction always faces the travel of the strike. The right arm hangs from a fixed shoulder (Viewmodel R6_HANG), so
  the weapon can turn freely. Knife, Karambit and Ripsaw keep their own keys.
- 2026-12-16 round 2 (user): after the hit every melee slows down little by little (`MeleeMoves.at` / `length`, EASE); Config's
  Time stays the pace, so a click chains at the same moment. Hit-stop eases back to speed; only a lodged blade stands still.
- The left arm of a two-hander follows the swing: shoulder part of the way with the hand, roll part of the way with the haft, the
  fist closes sideways onto the haft. Keep the haft pointing level or up after a cut, else the pommel (and the left fist) rises
  into the middle of the view.
- Tsukiyo: Diag, Back (left to right), Flat, Thrust. One-handed picks need SIMPLE `away`, else the posed left arm swings into view.
