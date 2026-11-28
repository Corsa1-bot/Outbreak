# Lessons (read at the start of every task; one line per user correction; newest at the bottom)

- Reloads: the LEFT hand does every reload; simple left arm (straight sleeve, closed block hand, no fingers); simple poses, SMOOTH motion with MANY keyframes. (2026-11-25)
- The Coachgun reload and ADS are user-approved: don't change them. (2026-11-24)
- Never use or upload the user's Call of Duty sound rips. Licensed packs / our own only.
- Guns ship on IRON SIGHTS; optics only later as upgrades. Kept scopes: Longbow, Bulwark (a smooth circle, not blocks with gaps). (2026-11-27)
- A UI change must leave the PC layout unchanged: Play the PC menu + HUD before the PR (#355 shifted the menu 120 px and nobody saw it). (2026-11-27)
- Visual work: one piece + a screenshot for the user's OK before building the rest (5 phone pages were built before the first was approved). (2026-11-27)
- Restarting rojo drops the Studio plugin and needs a click: use the Outbreak-studio checkout, never restart rojo. (2026-11-27)
- After any Rojo change, check the user's Studio really has the expected code (the user hit the pre-#357 menu). (2026-11-27)
- The user plays in Roblox Player and Studio: never take Studio focus while they're active; stop only a Play you started. (2026-11-27)
- Turn Studio's Device Simulator OFF after a phone check. (2026-11-27)
- Melee: main-slot head hits stick-and-pull or dismember; slot-3 knives don't. Firebreak/Hawk read too long with small heads: shorter haft, bigger head; axe edges face in toward the crosshair. The Firebreak RESTS UPRIGHT (haft near vertical, head up, in view), two-handed with Dead Island 2-style hand spacing, our block fists. (2026-11-27)
- Longbow: after each shot the RIGHT hand cycles the bolt on the right (the one exception to the left-hand rule). (2026-11-27)
- Don't copy another game 1:1: always add our own twist. (2026-11-27)
- Mobile is parked until the user says so (branches lane-a/phone-menu, claude-b/touch-simple). (2026-11-27)
- Knife (slot 3): the right hand keeps its posed, detailed grip — don't simplify it (user, 2026-11-27)
- Melee sounds must feel punchy and DIFFERENT per weapon: layered whoosh + weapon impact + flesh + zombie reaction, depth (heavier on big swings/lodges), onset exactly at contact; the default knife's sounds stay. (user, 2026-11-28)
- Pistol reload mag-in (v4): the new mag slid diagonally into the grip and read as mesh clipping, not a mag going in. Line it up UNDER the well with a visible gap, then straight up the well axis; make the mag distinct (lighter tone / baseplate lip); clip-scan mag vs grip, not just the hand. (2026-11-28)
- Clip scans report EVERY contact per frame, not just the worst; a max-per-frame scan hid the Kestrel fist-into-strap contact. (2026-11-28)
- Never hand the user a confirmation mid-task (2026-11-28). Use a path that needs none, or hold it for the end-of-batch list.
- Clip scans cover the whole visible arm (fist, cuff, watch), resting hold included: the Mauler's wrist sat 0.10 inside its drum while every fist-only scan was clean. (lead, 2026-11-28)
- Judge reload timing from a real-time video (a full-speed video_capture of each reload in the gate), not frozen frames: the Shotgun's end pump racked before the hand got there and only showed at full speed. (lead, 2026-11-28)
<<<<<<< HEAD
- Melee rest holds read awkward: pose them like Dead Island 2 viewmodels (user, 2026-11-28).
- Melee/weapon front points away from the camera, into the world (dot check: grip->head . camera look > 0.5, edge facing away); the reviewer must compare against a real first-person reference frame side by side. (user via lead, 2026-11-28)
- Melee pose = 2D landmark match to a reference frame (grip, tip, angle, length); the weapon lies ACROSS the view, tip.look 0.1-0.5 (0.7+ points it into the screen and foreshortens it to a stub). (lead review, 2026-11-28)
=======
- Melee/gun sounds: user liked the flesh + Firebreak hits; rejected the Firebreak swing, the zombie death vocals, the Ripsaw run loop, the Sovereign shot and the Thumper reload (2026-11-28)
- Improve, don't remake: keep each reload's original structure (beats, path, pose) and layer the new learning in (more keyframes, easing, line-up beat, readable mag); never replace a reload wholesale. (user via lead, 2026-11-28)
- No wide gun turns or extended arms in reloads: the gun stays close to the body, small angles, the right arm never reaches out (Pistol/Sovereign v8 turned the gun out in profile on a straight arm). (user via lead, 2026-11-28)
- When a reviewer FAIL pushes the look far from what the user approved, hold it for the user instead of drifting (the pistol went v5 -> v8 one reviewer fix at a time, away from the approved v5). (user via lead, 2026-11-28)
- Research means real game references for that exact gun (e.g. the Desert Eagle in several games), logged with sources and keyframes in vault/anim-study.md before changing ours. (user via lead, 2026-11-28)
- Reloads always play the empty-reload animation, tac or empty (keep the difference only in timing/ammo). (user, 2026-11-28)
>>>>>>> origin/main
