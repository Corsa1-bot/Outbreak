# Lessons (read at the start of every task; one line per user correction; add new lines at the bottom of their section)

## Studio / process
- Restarting rojo drops the Studio plugin and needs a click: use the Outbreak-studio checkout, never restart rojo, and confirm the user's Studio really has the expected code after any Rojo change (the user hit the pre-#357 menu). (2026-11-27)
- The user plays in Roblox Player and Studio: never take Studio focus while they're active; stop only a Play you started, and turn the Device Simulator OFF after a phone check. (2026-11-27)
- Visual work is screenshot-first: one piece + a screenshot for the user's OK before building the rest (5 phone pages were built before the first was approved). (2026-11-27)
- Never hand the user a confirmation mid-task: use a path that needs none, or hold it for the end-of-batch list. (2026-11-28)
- When a reviewer FAIL pushes the look away from what the user approved, hold it for the user instead of drifting (the pistol went v5 -> v8 one fix at a time). (user via lead, 2026-11-28)
- Check a merge's FULL output for conflicts (git diff --name-only --diff-filter=U), never tail it: a truncated tail committed lessons.md / anim-study.md with conflict markers. (2026-11-28)

## Design
- Don't copy another game 1:1: always add our own twist. Mobile is parked until the user says so (branches lane-a/phone-menu, claude-b/touch-simple). (2026-11-27)
- Weapon models: trims end on their host, no coplanar same-facing faces, tips from wedges not crossing bars; Build/WeaponTidy enforces the first two at build. (2026-11-29)

## UI
- A UI change must leave the PC layout unchanged: Play the PC menu + HUD before the PR (#355 shifted the menu 120 px and nobody saw it). (2026-11-27)

## Weapons / sound
- Guns ship on IRON SIGHTS; optics only later as upgrades. Kept scopes: Longbow, Bulwark (a smooth circle, not blocks with gaps). (2026-11-27)
- Never use or upload the user's Call of Duty sound rips: licensed packs / our own only. Melee sounds are punchy and DIFFERENT per weapon (layered whoosh + impact + flesh + zombie reaction, onset at contact); kept: the default knife, flesh and Firebreak hits; rejected: Firebreak swing, zombie death vocals, Ripsaw run loop, Sovereign shot, Thumper reload. (user, 2026-11-28)

## Animation: reloads
- The LEFT hand does every reload with the simple left arm (straight sleeve, closed block hand, no fingers); simple poses, SMOOTH motion with MANY keyframes. Exception: the Longbow's RIGHT hand cycles the bolt after each shot. (2026-11-25, 2026-11-27)
- The Coachgun reload and ADS are user-approved: don't change them. (2026-11-24)
- Improve, don't remake: keep each reload's structure (beats, path, pose) and layer in more keyframes, easing, a line-up beat, a readable mag; always play the empty-reload animation (tac vs empty differ only in timing/ammo). (user, 2026-11-28)
- Keep the gun close to the body with small angles, the right arm never reaching out; a mag goes in lined up UNDER the well with a visible gap, then straight up the well axis, and reads distinct (lighter tone / baseplate lip). (user via lead, 2026-11-28)
- Research = real game references for that exact gun, logged with sources and keyframes in vault/anim-study.md before changing ours. (user via lead, 2026-11-28)

## Animation: checks
- Clip scans report EVERY contact per frame over the whole visible arm (fist, cuff, watch) and the mag vs grip, resting hold included (the Mauler wrist and Kestrel strap hid from narrower scans). (lead, 2026-11-28)
- Judge timing from a full-speed video_capture of each reload and sample frames at game rate (melee u step 0.005), never frozen or coarse frames: the Shotgun pump and one-frame flips only show that way. (reviewer via lead, 2026-11-28)
- Hiding arm parts with LocalTransparencyModifier leaves their SurfaceGuis / Decals (the watch dial) showing: hide those too, and count GUIs in visibility scans. (reviewer, 2026-11-29)

## Animation: melee
- Holds match the USER's own reference (screenshot/video) first, checked against it on every re-solve; no lead/DI2 pick overrides it. Firebreak = the user's video (oxlSfnAg40M) but TWO-HANDED: left block fist on the tape below the detailed right hand; Hawk = the user's screenshot (fist on the handle end bottom right, head off the top right, ~15 % smaller); Karambit (replaced the Knuckler) = the user's video (3jTjra0vEqM), details in anim-study.md. (user via lead, 2026-11-30)
- The weapon lies ACROSS the view (tip.look 0.1-0.5, front into the world), hafts stand up at rest; judge a head's facing on the VIEW RAY to the head, matching the ref's foreshortening. (user via lead, 2026-11-30)
- Right hands are CUSTOM closed grips per weapon (tools/anim/grips.py -> Viewmodel GRIPS): fingers wrapped at the handle's radius, thumb across the front, nothing sticking out; Tsukiyo / Ripsaw keep the block fist, the left is always the block fist. A long haft sits on the pistol-grip line (Rx 75-90). (user via lead, 2026-11-30)
- A one-handed main-slot melee needs its SIMPLE entry with away = true (that flag hides the posed left arm); deleting the entry left the Firebreak's left arm in view. (2026-11-30)
- Swings are heavy and readable: combos cycle different directions (diagonal, overhead, backhand), a sink, lift, held cock, fast strike, held follow-through off a screen edge (never receding), slow recovery, camera moving with the swing (Combat/MeleeCam). (user via lead, 2026-11-30)
- Karambit v2 (#414): reverse grip at Rx -80 (the pistol's -105 rake put the blade root in the wrist cuff), index through the ring. The inspect ring spin turns about the EXTENDED finger with the forearm reaching into the scene; spinning about the curled finger sweeps the wrist. (user via lead, 2026-11-30)
- Main-slot head hits stick-and-pull or dismember; slot-3 knives don't. (2026-11-27)
- A build-time model fix must never stop the server boot: #414's karambit fade indexed past its colour list at t = 1 and crashed boot; before any build/boot change PR, start Play once and read the server console + check the menu (2026-11-30)
- Weapon models come from Claude Design (assets/design/Armoury2 brief -> kit -> kit_to_parts), not hand-written kits; the user asked why the karambit wasn't (2026-11-30)
- Plain knife (slot 3 'Knife') follows the user's refs (2026-11-30, knife_hold_ss1 / swing1_end_ss2 / swing2_slash_ss3): held forward right, blade nearly level pointing left at the crosshair, the left block fist up as a guard at the lower left (SIMPLE guard); swing 1 right across and out the bottom right, swing 2 a slash to the bottom left with the right forearm crossing (the guard drops out, keyed left slide); its own Swing cue kept. Karambit F inspect = the user's Blender video PoLxoSm76P0 (three flips round the ring finger rising, presented, turned over for a look, a whip spin, caught). (user via lead, 2026-11-30)
- Plain knife = ONE hand (the right) with a custom closed grip (Viewmodel GRIPS.Knife, no loose fingers; SIMPLE.Knife away): the left arm stays hidden through the hold and both swings. Overrides 'the knife keeps its posed hand' and the ss1 left guard. (user via lead, 2026-11-30: "only show 1 hand with the knife ... a simple grip on the right. too messy")
- White edge bevels follow the blade outline to the point: taper with the tip (a wedge strip), cover the whole edge, never a square bar past the point; check every bladed melee (2026-11-30)
- Melee combos carry on only with continuous clicks: the next swing within 0.35 s of the last one's end, else swing 1 again (Weapons ComboReset 0.35, Combat comboIndex, Melee + Knife clients). Knife grip a fuller fist (grips thick 1.45); knife swing 2 = a backhand from the upper right down to the lower left with the blade turning through the cut. Karambit held as ss2 (reverse grip low right, ring out toward the centre, claw up right, one arm) with the video Cod83-AX3WA's low sweep / high diagonal / hook-down; the inspect's hand eases open and shut (grip blend), no pops. A left-arm hide must include the LeftArm part itself. (user via lead, 2026-11-30)
- "Like the video" means frame by frame against the REAL frames: grab the frames, put ours beside them at the same times, and check the hand in Play (not only the Blender render: it builds the hand from the kit and hid a runtime bug). A fist that floats = measure it in the WEAPON's frame in Play; the closed grips anchored on the first 'Palm' found (the LEFT arm's): find parts under the right parent. Karambit video moves may flip faster than 30 deg/frame (lead OK), evenly. (user via lead, 2026-11-30)
- Melee right hand = a simple straight fist in line with the forearm, the handle passing through it; never turn the hand to the handle's angle (it reads as a bent wrist). Karambit inspect 1.35x the video (slower), ending with a settle on the catch, and the karambit 10% further from the camera. (user via lead, 2026-11-30)
- Melee swings: no visible frame over 30 deg/frame or 0.3 screen/frame of hand travel, no exemptions (only the inspect's ring flips); a claw that must turn over does it below the screen, and the weapon lowers out of view over ~6 frames, never drops. A one-hand melee hides the whole left arm (SIMPLE away), and a combo blends from the current pose. Check in Play: full-speed video_capture frame-stepped + a per-frame scan of every rig part on screen. (user via lead, 2026-11-30)
- The default Knife's arm is R6 style: one straight block, the handle through its glove-coloured end, no modelled hand; default Knife only, every other melee keeps its hands/grips (user via lead, 2026-12-01: "remove the hand ... like an R6 model", then "no just the Knife not the others").
- WeaponTidy's trim rule (thin + long = a strip on a host) also caught the knife's CrossGuard and cut it back to the handle, leaving its ball tips floating; real bodies that happen to be thin get an exemption by name (CrossGuard). Check a weapon's small end caps after any tidy rule change. (2026-12-01)
- Knife feel (user 2026-12-01): swings are still authored in Blender (melee_clips/Knife.json -> melee_author.py, melee.py renders); keep "noMid" + a low rollRange/maxLead on the knife, solved in-between keys and free edge-lead rolls zig-zagged the blade and flipped the R6 arm over the top. Swings outlast the Cooldown so clicks chain through the return; tools/anim/knife_feel.luau checks the chain and quick-knife offline at 60 fps.
