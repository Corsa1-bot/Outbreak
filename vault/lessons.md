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
- An R6 arm fixed to the grip turns with the handle, so any swing that turns the weapon sends the block flat across the screen (the Hawk chop, 2026-12-01). Hang it from a camera-space shoulder instead (Viewmodel R6_SHOULDER: fist -> shoulder every frame); then the solver needs no forearm cost (melee_author NO_FOREARM) and picks rolls only for edge lead + continuity. Contact poses foreshorten the haft into the scene (a short grip->head screen length), never a flat side view.
- Quick-knife (V) ends by any gun action (Viewmodel endQuick in reload / fire / pump / charge / dry): a gun pose replacing the swing dropped the swap back and left the knife in the hands. V stops at MeleeMoves.OFF and throws the weapon on off the screen; the knife slot keeps the full move.
- Melee swings that "don't make sense" (user 2026-12-01, Hawk + Firebreak): author from the arc model (tools/anim/melee_arcs.py), not free screen points. The arm turns about one pivot in one plane, the haft points out along the arm (trailing on the wind-up, snapping past after contact), and the edge faces the travel with one sense for the whole move. Put the pivot IN FRONT of the eye (an elbow-ish point): a true shoulder pivot sends the weapon out of the 75 deg view or behind the camera for most of the swing. Give theta as % of the wind-up arc, and bring the recovery back up from below the screen with an absolute key, never back across the middle. Holds (rest) stay untouched.
- Reading an attachment's WorldPosition right after setting the viewmodel root's CFrame gives LAST frame's value: anything aimed from it (the Hawk's shoulder-hung R6 arm) lags a frame and its far end flicks on fast swings ("arm residue", 2026-12-01). Work it out from the root just placed (root.CFrame * rootToGrip).
- Melee combos cycle as a pattern (1, 2, 3, 1 ...) on client AND server, never starting over mid-hold (user 2026-12-01); the plain knife keeps its own "only in a run" rule. Melee at a run uses its own camera-space pose (Viewmodel MELEE_RUN, wider/lower + stride pump, out fast under a swing), never the gun sprint tilt (it also bent every swing made at a run). Long-hafted recoveries need a low key carried across out of view, or the head pokes up through the middle.
- Shoulder-hung R6 arm (Hawk): a wind-up that takes the fist off screen leaves the arm block alone in a corner ("leftover hand", 2026-12-01). Keep the fist in view at every key; the block then always meets a visible hand.
- A flip that should read "horizontal" turns round the CAMERA's vertical through the ring (MeleeMoves.spinAxis), not the ring's own hole axis (that one faces the camera in the karambit hold and spins the blade like a wheel). Run the flip while the knife is in view, and pick the sense so the blade crosses in FRONT first (Blender: melee.py spinAxisCam).
- Knife-slot picks: the next swing waits until the last has left the screen (MeleeMoves.OFF), else spam clicks cut a swing off before it lands.
- When the user likes a melee set (Tsukiyo, 2026-12-01), polish it in place: re-pose only the keys that measure badly (melee_smooth.py; --mid for long blades whose tip is off screen) and write just those moves (melee_author --only=). A changed recovery key can flip the blade (51 deg/frame on KatanaFlat): re-measure after every key and revert what got worse.
- LinearVelocity in Plane mode with ForceLimitMode PerAxis reads MaxPlanarAxesForce (Vector2), not MaxAxesForce: set the wrong one and it has no force at all (the slide's camera ran, the body never moved, 2026-12-01). A fast ground move (slide ~34, dash ~90 studs/s) clamps the root's up-speed while grounded, or any floor clutter launches you.
- Studio key injection (user_keyboard_input) doesn't reliably reach a running game; give every ability / swing a Studio-only Dev attribute hook (DevAbility, DevSwing, DevSlash) and test through that.

## 2026-12-01 abilities round 2 (#438)
- A big camera pitch applied as a per-frame delta (like the kicks) does NOT come back exactly: a 38 deg dip ended 7 deg off.
  For large view moves make them render-only: undo at RenderPriority.Camera-1, apply after the camera (FirstPerson.extraPitch).
- Measuring camera numbers in Studio Play: mouse input leaks in (pitch wanders). Bind MouseDeltaSensitivity = 0 at Camera-5 first.
- Sound picking without ears: play each take at Volume 0.01 and log PlaybackLoudness every 0.1 s; one sustained block = a yell,
  pulses = grunts/laughs; a pass-by that peaks late needs StartAt.
- The user wants the player Scream to stay a MONSTER roar (a man's yell on top was hated); "humanise" = pitch the roar up a little.
- Neon cylinders are solid discs (a "ring" on the floor became a white disc under the camera); rings = ForceField cylinders.
- Pale amber/yellow neon reads lime under the maps' grading; use deep orange (235,70,15)/(255,130,40).
- Studio never saves (StudioAccessToApisNotAllowed -> NoSave): "my unlocks aren't permanent" in Studio is that, not the code.

## 2026-12-01 fixes (#439)
- Splash measured to a zombie's ROOT missed bosses: a shell bursting on a 12-stud body is ~5 studs from its root. The
  struck zombie now takes the full centre share; bosses are measured from their surface (Blast reach()).
- CeilGrid ceilings are lattice MeshParts with holes and no collision: rays slip through the bars. The shop gets one
  invisible solid slab (Services/CeilingCaps, 0.9 under the grid so the eye stays below). CanQuery can't be off on a
  colliding part. Thin roof meshes: client World/CeilingGuard stops upward speed before the head reaches them.
- Box spots are hand-placed handles in the place (workspace.Map.BoxSpots); moving one = Edit + save_place, plus the
  Config/Box fallback.

## 2026-12-01 weapon skins (#440)
- Our guns are 100-380 Parts each (no MeshParts), so "UV-unwrap + bake one texture" doesn't apply. Skins = one seamless
  Blender tile (4D torus coordinates) as Texture instances on part faces, lined up in gun space (Shared/Modules/Skin).
- Texture face axes, measured with a quadrant image: sides u = right as seen from outside, v = down (+Y up); Top's up
  is +Z (u runs -X). Offset = +(corner . axis) % tile is seamless (the negative sign left seams).
- Tile from the gun's middle dimension, not its length (rifles got 3x bigger cells). Round parts smear textures: skip.
- Individuality: biggest panels get the pattern, next ~20% of area an accent colour, the rest keeps its own finish.
- Cut-outs glow by making the part Neon in the glow colour under a texture with alpha holes.
- MODERATION: a blood-splatter tile got the user's account warned. No blood/gore/flesh in any upload; upload 2 at a time
  (a 10-image upload_image batch timed out and dropped the Studio connection).
- Lua: `cond and a or b` with a nil `a` falls to `b` (a Credits-only skin was sold for Money): use if-then-else.

## 2026-12-02 DAWN round (#442)
- Zombies near a player were CLIENT-owned (GetNetworkOwnershipAuto true, owner = the player): Roblox resets ownership
  to auto when an assembly changes. Mover re-claims every 0.5 s (SetNetworkOwner(nil) when auto).
- Server-owned NPCs still looked choppy: positions arrive ~40/s, so 1/3 of 60 fps frames showed no movement.
  World/ZombieSmooth carries each root along its replicated velocity between updates (<=0.1 s). Measure with a
  RenderPriority.Last probe: stalled frames 40/120 -> 0/120.
- Death: anchored root + Motor6D C0 tweens for 0.32 s (stagger), then ragdoll with a soft push along the tip (the hit's
  upward impulse after a stagger made it bounce).
- Posture variety = C0 offsets per zombie on top of the shared clip (+ random clip phase and pace).
- Skin skip names must be anchored/specific: "Tip" skipped the knife's TipUpper/TipLower (bare tip).
- Game title = the root place's displayName (Open Cloud PATCH universes/{u}/places/{p}?updateMask=displayName);
  the universe displayName PATCH is ignored.
- Open Cloud asset uploads need the file's folder approved in Assistant Settings -> MCP Permissions.
- Boss "stuck" tests: players placed in locked zones are unreachable by design; open the map (/open) first.

## 2026-12-02 skill tree live (#447)
- execute_luau requires are fresh module copies: Upgrades.stat() there reads Defaults. Test effects through real paths (DevShot, DevAbility, attrs like MaxHealth / AimSpeedMult).
- Skills save OVERWRITES (no union) or a respec would come back on the next load.
- Survivors.hurt takes a source ("boss") so boss-only modifiers (Bulwark) work.

## 2026-12-03 Longbow bolt + reload (anim/longbow)
- User: "right arm bugged on the per-bullet load; on the reload the arms are off the gun, not smooth". Bolt: R6-wide arm + glove, knob 1 stud out (BOLT_POSE z -0.5), grab on the knob's outside, a 0.1 arc round the receiver. Reload: the left swaps the mag in one short trip and comes straight back to the fore-end, the right stays on its grip, then works the bolt (track.boltAt). A right-hand load (option A) broke the standing rule "the left hand does every reload": check the brief against the user's rules before keying.
- Hand-speed gate was blind since #475 (the R6 glove hides the block fist): read the glove pieces; the right block fist is tracked too.
- A reload tilt pivots about ELBOW (0.1,-0.35,0.6 off the grip): offset T = R*ELBOW - ELBOW keeps the grip in place; a plain tilt swings a long rifle off screen.
- Viewmodel.luau is at Luau's 200 top-level locals: new constants go inside functions or tables.
- The bolt hand's old 0.5 drop was tied to the fade, not to reach: it shot down 0.5 in two frames as the fade ended (gate 0.41).
- A pocket far below the frame fails the gate on the way back up (0.25/0.05 s): keep it just under the edge (fist at screen y ~1.15).
- Two poses that roll opposite ways (reload tilt -14, bolt +20) must cross slowly: ease both (11 -> 7 deg/0.05 s).

## 2026-12-03 sounds + jukebox (#483)
- Window repair prompts have no DevPrompt hook: client InputHoldBegin and injected E both failed to fire them in Play (PromptShown never fired). Register a prompt with DevPrompt when you add one, or its real path cannot be tested.
- Sound:Stop() never fires Ended: anything cleaned up in Ended (a pulse, a busy flag) needs its own stop path (Jukebox finish()).

## 2026-12-03 spawn fly-in (#482)
- A scripted camera that hands back to first person: keep CameraType Custom underneath and draw over it after the camera module (Camera+25). Going Scriptable left the module's zoom at 12 studs, so the hand-back jumped out and zoomed in again; read camera.CFrame before overwriting it to land exactly on the live eye.
- Clear-view raycasts: recast from the ORIGIN with the skipped part excluded. Recasting from a skipped part's surface can start inside a roof mesh and miss it (the dive flew through the Last Stop roof). Invisible colliders (Colliders.WallNNN) stand in for mesh walls that have no collision, so treat them as blocking.

## 2026-12-03 perf pass (perf-qol)
- Measure script cost with ScriptProfilerService from execute_luau (Client): ClientStart(player, hz) / ClientStop(player) / ClientRequestData(player) + OnNewData, then DeserializeJSON -> Categories / Nodes / Functions, TotalDuration in SECONDS. Studio caps Play at 60 fps, so frame dt hides cost: compare script ms/frame, PhysicsStepTimeMs, part counts.
- Take TestLock BEFORE touching the Outbreak-studio checkout, even for a second: a checkout under another lane's Play swapped its branch (restored from `git -C ../Outbreak-studio reflog`).
- Per-frame loops for things far from the camera are the cheap wins: the menu-campfire sitters were posed every frame of a match (0.23 ms). Gate any new per-frame visual on distance / screen.
- Short-lived FX go through pools + FX/Quality caps (Fx.burst, blood drops, discs, casings, teammate tracers, Sfx voices). A zombie body is ~77 parts: placing and shadowing it is what costs.
- Normal zombies too: #480's per-frame root write (snapshot blend) froze walking zombies on screen (0% / 50% of frames moving vs 100% / 100% left to Roblox, same horde). World/ZombieSmooth now only draws boss leaps. A/B smoothness = count frames each on-screen walking root moves, probed at RenderPriority.Last, with the player teleported away (/open first) so the horde keeps walking.

## 2026-12-03 sprint camera (sprint-cam)
- Sprint head bob at the brief's 0.22-stud / 1.3 deg / +5 deg FOV was "a bit too much": the user wants subtle (shipped at 55 %: 0.12 studs peak to peak, 0.7 deg roll, +2.75 deg FOV). Start camera motion at the low end of any brief's range. (user via lead)
- A human may be playing the Play session you started (keys LeftShift/W/A held in UIS:GetKeysPressed, inputs you never sent): check GetKeysPressed / an InputBegan log before scripted measurements, unbind your probes, and don't stop it under them.

## 2026-12-03 boss smooth (boss-smooth)
- Never write a server-owned, unanchored root's CFrame on the client every frame: Roblox's own interpolation eases from wherever the part is, so the snapshot blend fed on its own writes and the drawn boss crawled/froze for seconds then jumped (Studio: client frozen 2 s while the server boss moved 22 studs; untouched, 181/182 frames moved). Visual-only changes go on joints (Root Motor6D Transform); only ANCHORED roots (leaps) may be drawn from a shared curve.
- The boss's one colliding box is ~3x2x2 at HipHeight ~4: it meets things 3-6 studs up (rails, braces, door frames) and steps onto anything lower; it is never too wide for doors.

## 2026-12-03 teammate poses (teammate-anims)
- The Operator kit has PARTS named Waist / Neck / RightElbow / LeftElbow / RightKnee / LeftKnee welded on the body: FindFirstChild(joint, true) returns those, not the Motor6D. Find joints by class (IsA Motor6D) over GetDescendants.
- Operator arms are ~2.2 studs (upper 1.06, fore 1.04, hand 0.17) and legs 2.48 hip to sole: guessed pose angles put the gun at arm's length. Solve arm angles against the real C0/C1 chain (FK + search in a Client execute_luau) for a target grip point and barrel line, then key those.
- A joint no Animator track drives keeps whatever we wrote last: when blending against "the Animator's value", treat Transform == our last write as rest (identity), or the blend never lets go.
- Movement / aim state lives only on the owner's client (CameraOffset crouch, Movement.sliding, Aim): other clients need it sent (remote Pose -> char attrs), a client SetAttribute does not replicate.
- CFrame == on a Motor6D.Transform read back is never true (it is re-orthonormalised): compare with FuzzyEq, or an "is this still our write?" check feeds back and a composed joint (the waist) spins.

## 2026-12-03 round-1 intro (round1-intro)
- TextLabel.TextSize stops at 100: a 180 title drew at 100 (RoundFlow's BOSS ROUND at 156 is capped too). Draw at 100 and UIScale the frame up (RoundIntro BIG).
- Test logs: a StringValue under PlayerGui is wiped when the character respawns (a new match); keep probe logs in ReplicatedStorage.
- A new Open Cloud upload from a worktree's tools/vo/out is refused ("Do not copy or move the file"): each upload folder needs its own approval in Assistant Settings -> MCP Permissions. Ship with Id = 0 (Sfx skips it) and hand the user the path.
- Measured: spawn fly-in hands back at join + 2.4 s; the PSE metal slam 9116892160 has 0.63 s of silence before the hit (StartAt 0.6).
- User: "you already have subtitles for it! just make it look a bit better": before building a new UI piece, restyle the one that already shows that text (the radio caption became the bottom subtitle; no new Subtitle system).
- Our place has NO PlayerModule under PlayerScripts (only Client + RbxCharacterSounds): #493's WaitForChild("PlayerModule", 2) stalled every spawn fly-in 2 s (hand-back at join + 4.4 instead of 2.4). Use FindFirstChild for optional default scripts, and re-measure hand-back after any SpawnCam change (RoundIntro + Rounds.FirstDelay are timed off it).

## 2026-12-03 headshots (headshots)
- User: "headshotting with any gun/melee needs a hs multiplier and the hitmarker a different colour than white". Melee (kind "knife") skipped every zone multiplier and HitConfirm only said "head" on gun KILLS: now melee head x Zombies.MeleeHeadMult, HitConfirm carries head = the server's zone call on every hit, UI/Hitmarker paints it red (Theme.Headshot).
- User: damage fly-offs on every hit (small, Theme font, head red, body white with outline). FX/DamageNumbers draws pooled labels on the HUD ScreenGui at the hit's screen point: AlwaysOnTop BillboardGuis render NOTHING in Studio Play captures (a plain probe too; AlwaysOnTop = false showed).
- Spawn camera fly-in: player controls off and the root held in place until the hand-back (user 2026-12-03: "when camera comes into the player dont let the player move its model").
- Round 1: zombies start ~10 s after the intro (Rounds.FirstSpawnGap), about 19 s after joining (user 2026-12-03: still too quick).
- User: kill "+points" a step above the damage text, thicker outline, gold. Points + damage numbers now share FX/DamageNumbers' HUD pool (STYLE body/head/points); repairs use the points style too.

## 2026-12-03 battle pass fixes (pass-fixes)
- User: "the gold highlight box ... its only for level 1 so you cant see what level you are actually at" + "1 and 3 need a reward". The box marked the NEXT tier and the one-off scroll ran before the save's PassXP arrived (track always opened on tier 1; Studio NoSave = tier 0 too): the gold box now sits on the CURRENT tier and the track re-scrolls on tier change / menu open. The free row had every odd tier empty in Config/Market: free row now blank only at 5/11/17; new kinds Money:N / Boost:min drawn by PassPanel and given by Services/Market (Crate:Key was given but never drawn). Test a pass at tier > 0 with /passxp.

## 2026-12-03 instant ragdoll (instant-ragdoll)
- User: "when killing zombies they dont ragdoll instantly". Measured in Studio (no lag): Died 3 frames after the shot, motors gone at 24 (#442's 0.32 s anchored stagger), then the body hung 14 more frames before it moved (newly loose parts waiting on replication). Fix: no stagger; the shooter's client calls the kill with the server's own maths (Shared/Modules/Kill, a lower bound) and swaps in a ragdolled local copy the same frame (World/Ragdolls); the server ragdolls in the same step and gives the corpse to the killer (RagdollOwner), then the copy's state is written onto the real parts.
- A client can't see network ownership: BasePart.ReceiveAge reads 0 for server-owned parts in Studio too. Hand-overs check themselves (show the real parts, keep the copy simulating hidden, take it back if the real torso drifts > 0.8 stud / 15 deg).
- Humanoid.Health is clamped to MaxHealth: "hum.Health = 400" on a 140-max zombie is 140 (my shotgun "didn't kill" tests). Set MaxHealth first.
- BallSocketConstraint twist sign = +X rotation of Attachment1 vs Attachment0 (twist limits 0..60 kept +30, pushed -30 back to 0); R15 rig attachments have identity rotation, so twist = the motor's bend about X (knee bend negative, elbow / hip flex positive). The cone (UpperAngle) never limits bends about X.
- Studio Settings > Network > IncomingReplicationLag (settings().Network.IncomingReplicationLag from execute_luau) fakes ping in Play: test anything client-predicted at 0.15 and set it back to 0.
- A Motor6D swapped for a BallSocketConstraint of the same name still answers FindFirstChild("Waist"): probes must check IsA("Motor6D").

## 2026-12-03 barrier sounds (barrier-sounds)
- User: "i dont like the sound for repairing barriers" (#483 gavel/mallet taps) + "no noise at all when a zombie breaks down a plank". Barrier sounds go server -> "Plank" remote -> client Sfx (SFX slider, voice caps); never a raw server Sound (it skipped the volume sliders).
- Repair prompts now have a DevPrompt hook (workspace DevPrompt = "<window name>" nails one plank on): register every new prompt.
- PlaybackLoudness reads 0 in Edit: measure in Play. Preload, then measure each take alone on Heartbeat; 19 takes at once hitched 0.4 s and smeared the envelopes.

## 2026-12-03 performance mode (perf-mode)
- Flip a live client setting from execute_luau (a require there is a fresh Settings copy): FireServer SaveSettings { Id = v }, then FireServer Settings; the server reply reaches the live module (Net.on). It replaces the session save table (fine in Studio NoSave).
- Stats.RenderCPUFrameTime / RenderGPUFrameTime read fine from a Client execute_luau, but on this PC at Studio 60 fps cap they barely move with perf mode (CPU ~14 ms incl. wait, GPU 3.45 -> 3.31): judge perf mode by what it removes (shadowed lights 8 -> 0, zombie shadow casters 747 -> 0, bloom off, emitters x0.4), not Studio frame ms.

## 2026-12-03 fast load (fast-load)
- ReplicatedStorage.Models built in Play is never saved: every server rebuilt it (2.4 s of a 2.6 s boot). Bake in Edit (command bar: require(game.ServerScriptService.Server.Build.BuildModels).bake()), save_place, and the user publishes; servers then skip it (boot 0.21 s). Any REV / kit bump = bake again on main after merge, or boots pay the runtime build again (the console line says so).
- Sfx parented ~400 sound templates at boot, so every take queued ahead of what a match needs: they now load as a background job after Client/Preload's priority set. Load-order A/B in Studio: workspace attr PreloadOff = true gives the old order; both log "[Preload] first-person assets ready".

## 2026-12-03 zombie LOD (zombie-lod)
- NEVER hide some of a character's parts with LocalTransparencyModifier for perf: Roblox draws a Humanoid model's parts merged, and hiding the small ones breaks that. Measured (Last Stop r8, 31 zombies, camera ~128 studs off): render CPU 9 -> ~250 ms a frame (60 -> 4 fps) with the detail fade on, draw calls UP 1171 -> 1427; hidden by hand 15 -> 21.5 ms. Zombie bodies stay whole at every distance.
- Humanoid:ChangeState(FallingDown) knocks a zombie down even with FallingDown disabled (Blast's gust does this); it gets up only through GettingUp, so GettingUp must stay enabled (off = stuck down for good, measured). Zombie states are now one list: Shared/Modules/Zombies.UNUSED_STATES.
- Animator.EvaluationThrottled stayed false for every zombie at 100-130 studs in Studio Play (PreferLodEnabled true): don't count on the engine's animation LOD there.

## 2026-12-03 glove skins (glove-skins)
- User: cosmetics are "super high quality", not "basic colours": write a short brief first (assets/gloves/BRIEF.md), give every item its OWN pattern family (no two that read the same), layer it (base pattern + motif + crisp accent lines + subtle grain), contrast materials (cloth / leather overlay / metal trims), and put ARTWORK on some (emblems). Look at each tile at full size before upload: the hex weave read as flat grey until its edge thresholds were measured (numpy) instead of guessed.
- Seamless sheared/tilted tiles: any slant must shift by an EVEN number of rows across the tile when rows alternate (the tape wrap seamed with 5 rows and a slope of 1).
- Decals/Textures ignore their part's LocalTransparencyModifier: glove textures and emblem decals follow their part through property signals (Shared/Modules/GloveSkin sync); an emblem sits on its own Transparency 1 panel and follows its ANCHOR's visibility, not the panel's.
- User (round 2): "the glove skins themselves are amazing", the emblems "SO bad" (phoenix, heart-bow, flat laurel, skyline, koi). Flat medallion stickers read cheap: emblems are a clean single silhouette (Crimson's red spider), a proper die-cut sticker with a white border (Aeri's anime girl), or real geometry (Gilded's raised Parts crest with metal bevels); no emblem beats a busy one (Dawn).

## 2026-12-03 spawn formation (spawn-formation)
- Players are spawned one Launch.play at a time (Studio party loop, GameServer.begin), so a formation sized from "players already in the match" lays the first one out as solo. Launch.playAll -> Match.expect(#squad) sizes it before the first spawn; slots are join order and kept for respawns.
- GetPartBoundsInBox tests BOUNDING boxes: the Last Stop floor mesh (201x10x78) "overlapped" every body box at the spawn, so every slot collapsed to the centre. Room/clearance checks use GetPartsInPart (real collision geometry) or a Blockcast.

## 2026-12-03 save audit (save-audit)
- User: "make sure all data saves ... even if admins give them stuff". No session lock = stale overwrites on lobby -> game teleports: the game server loaded the record before the lobby's leave save landed, then saved Money / Credits / Level / Skills / Crates / Pass from that old copy (only Owned / Codes / Flags were merged). PlayerData now takes a lock on load (Services/ProfileCore: waits for the holder's release, takes a dead lock after 150 s or a live one after a 30 s wait) and stops writing once it lost it.
- Robux: grant once per PurchaseId (kept in the record) and return PurchaseGranted only after the save holding it landed (PlayerData.receipt); a receipt handler only applies the purchase. Save snapshots are deep copies so a buy landing mid-write can't half-mix into it.
- Studio save tests (no live DataStore): workspace DevMockSave = true (+ DevAsPlayer = true = a plain non-admin player) set in Edit BEFORE Play; hooks DevRejoin / DevLockTest / DevReceipt / DevDump (PlayerData devHooks). Offline: lune run tools/tests/save_core.luau. Clear both attrs after; never save_place with them on.
## 2026-12-03 shop + loadout gloves (shop-loadout-ui)
- User: "glove model in here is too large". A hand-placed preview camera breaks when the model changes: glove previews go through UI/GlovePreview (camera fitted to the shared Config/GloveModel parts at the box's nearest face, a margin, the same framing for every glove; emblems don't count).
- User: bundle-only items go FIRST in shop lists (grouped by bundle, BUNDLE tag, SEE BUNDLE jumps to it) "for exposure"; the buy action is the filled primary button, VIEW the outline one.
- A Play session you started can have a human in it: an InputBegan log showed real clicks while my scripted clicks ran (the page switched to LOADOUT under me). Log InputBegan ~10 s before driving menus with user_mouse_input, and wait while someone is clicking.
- Bleed-out timer pauses while a teammate is reviving you (DownedUntil pushed like Freeze) (user 2026-12-03).

## 2026-12-03 pool barrier (pool-barrier)
- User: "a barrier the whole pool ... blocks player": invisible BulletPass colliders (Last Stop Fence029-032, ls_map.py pool edge) ringed the drained pool with no visible fence. An invisible collider must stand behind something visible; remove it from ls_map.py + anchors.json + LastStopHooks AND the place.
## 2026-12-03 downed pose (downed-pose)
- User: "Downed player model needs to be made, right now when down the other player sees you as up". FX/Others lies a Downed teammate on the ground from the replicated Downed attr (joints only: the root and the revive prompt on it stay put). Pose solved by FK on the Operator C0/C1 chain in Edit (a clone's C0 edits move its parts in Edit; light it with a Highlight, the place is night), then checked in Play on a DevMates stand-in.
- Never key a cache by Instance in a weak-keyed table (__mode "k"): the entry goes whenever Lua holds no other reference to that Instance, even while it lives. FX/Others' rigs reset ~2x per 8 s (the downed body fell over again each time; teammate pose weights snapped to 0). Strong table + prune when char.Parent is nil.

## 2026-12-03 co-op desync (coop-desync-fix)
- User (live 2-player match): a teammate's "primary stopped working ... shots weren't registering, zombies were spawning on top of them (not rendering)" right after the jukebox. The jukebox was a red herring (2 neon tweens + one Sound, no client path). Server shot refusals are silent, and the shooter's instant ragdoll (World/Ragdolls) hides the zombie and shows it again 1 s later where it now stands: a laggy link became an invisible horde popping up on top of the player. Ragdoll calls now pause after 2 undos in 10 s, or at ping > 300 ms.
- Rate gates must be schedules, not per-shot spacing: a congested link delivers evenly fired shots in clumps, and "since the last shot < 75 % of the gap" threw most of each clump away. Combat.fireGate books slots (due += gap, up to JITTER 0.6 s early); the long-run cap is exactly Rate.
- Client local attribute writes (Mag / Reserve / Weapon prediction) stick until the server's value CHANGES: a refused reload or equip left the client firing shots the server dropped, with nothing to correct it. Refusals now send the server's values back (Combat resync -> remote Equip -> Loadout).
- Never replicate big cosmetic models from the server: HeldGun cloned a 100-380 part gun + a weld per part into the character on EVERY swap, to every client. Clients now build it from char attr Holding (Shared/Modules/HeldGun).
- Diagnostics: client errors / warnings / notes reach the server (Client/Diag -> Services/ClientLog) and refused shots are counted by reason; admin /errors <player> prints them (F9). Read it first on the next "it stopped working" report.

## 2026-12-03 melee + teammate skins (skins-melee-teammates)
- User: "skins don't work well on karambit and other melees" + "can't see gun skins of other player that's holding". The gun wrap (biggest panels, TINY cut, round parts skipped, tile = middle dimension) left melees bare: all 14 karambit blade segments fell under TINY and one cell spanned the blade. Melees wrap by NAME (Skin.MELEE Pattern / Accent / Hide, tile from the weapon's LENGTH), and angled segments are UNBENT (Prim tree of touching parts < 30 deg apart, child turned into its parent's frame about the midpoint of their centres; karambit seam <= 0.004 studs). Teammates: FX/Others puts the owner's Skin_<weapon> on their HeldGun (model attr Weapon); the held knife slot now shows the player's own knife (KnifeSlot), not always the plain Knife.

## 2026-12-03 skins UI + slide steps (skins-ui)
- User: "skins are cut off at the top" (Loadout skin picker). A horizontal ScrollingFrame clips its children's outer UIStrokes and anything at its edge: give every scroll row a UIPadding >= the thickest selected stroke + HorizontalScrollBarInset Always, and size it chip + padding + bar.
- User: "hard to scroll across": Roblox X-only ScrollingFrames ignore the mouse wheel and only pan by the bar. Every sideways row goes through UI/DragScroll.attach (wheel = sideways with the page held still, click-drag past 8 px with the buttons made Interactable = false so cards don't click, coast on release; touch left to Roblox).
- User: "if players wanted the skin on all guns we need that option": the Loadout skin picker has EQUIP ON ALL (Shop "skinAll" puts the open weapon's skin on every SkinGroups weapon, guns + melee; toast "EQUIPPED X ON N WEAPONS").
- User: "when sliding i can still hear my footsteps": World/Footsteps counted ground covered in a slide/dash as strides. Steps now skip while Ability.kind() is Slide/Dash, on others' Pose slide flag, or above 1.4x sprint speed.
- UIStroke Thickness is NOT scaled by the menu UIScale: a 3 px selected outline needs ~4 px of real padding at the menu's 0.7 scale (measured: 4 design px left -0.18 px). user_mouse_input x/y = the Menu gui's AbsolutePosition (screen_capture y = that + 58).

## 2026-12-03 pool zombies (pool-zombies)
- After #511 opened the pool, zombies dropped in and stayed. Paths already had AgentCanJump = false; the leak was Mover.clear (a Blockcast at body height sees nothing over a hole, so a direct chase or a corner cut across the pool walked off the edge). Holes are now data (Zombie/Pits: footprint, deck height, steps exit, rim spots): clear() refuses a line over a pit edge, a PathfindingModifier volume (Costs ZombiePit 12) sends paths round the rim, and Brain walks a trapped zombie to the steps after 3 s without progress, onto the deck behind them after 6 s. A new sunken floor = a new Pits entry.
- Measured: the navmesh has NO path out of the pool (ComputeAsync NoPath from the floor to the deck, with or without costs; the 0.75-stud steps don't count without jumps), yet a Humanoid walks up them fine. So a trapped zombie is driven straight (Mover.walk, no path) to the steps' foot and up; 8 runs out in 5.2-7.8 s. Test pool/zombie moves on zombies already in Chase: one pivoted mid-Approach/vault gets its tween or the old wedged-relocate rule on top.

## 2026-12-04 visual batch (visual-batch)
- User: "the healthbar for teammates is too long, make it a bit shorter (about 10%)": UI/TeamBar panels are 0.9 x PointsBar's 440 width (bar, HP readout and state end together).
- User: "when wearing some gloves the watch shows fine but the dials don't (mainly when holding pistol)". Not the gloves: Viewmodel had TWO save/restore tables for the posed watch's SurfaceGui (simpleArm's r6Guis, the one-hand melee's leftGuis); Knife -> any rifle -> Pistol saved "off" as the dial's own state, so the pistol (the one gun that keeps the posed left arm) lost its dial until respawn. One owner now (leftGuis.sync: own and not r6 and not away). Several hide reasons for one property = one function from all the flags, never nested save/restore.
- User: "when using chainsaw the animation that other players see is wrong": FX/Others gave every melee MELEE_HOLD + the generic swings. Two-handed melee get a HELD pose (Ripsaw: solved by FK on the Operator rig, Grip (0.4, 0.05, -0.8) root space, bar 18 deg down, left hand IK on its LeftGrip); a held weapon's OthersShot ticks (every Cooldown while grinding) drive a push + shake, not swings. Opening the elbow DROPPED the bar; lean 8 + shoulder up 12 pushes it forward level.
- User: "have a distanced shot play so you can hear it from far away": Sfx shots are Inverse roll-off, silent past 60 studs (Far default). FX/DistantShot crossfades from ~50 studs into a pooled low-passed (Equalizer) + reverb copy of the same take, sound-speed delayed, to 400 studs. The licensed Creator Store library has no distant-gunshot takes (searched "distant gunshot / rifle / shotgun / machine gun").

## 2026-12-04 gameplay batch (gameplay-batch)
- User: "shouldn't be able to take other players' mystery box item". The server already refused non-buyers, but the client hid the TAKE prompt with a local prompt.Enabled = false on the Kind/Buyer attr signals, and the server's own Enabled = true replicated right after and won: teammates saw a live TAKE prompt. Never gate a server-driven prompt with a client Enabled toggle; draw the state instead (UI/ActionPrompt NOT YOURS).
- User: "core damage is too much against bosses". Boss core = (HeadMult + HeadMultAdd) x WeakMult x gun head x skill Deadeye: the Deadeye card's +8 made it x30-x67 a hit. Boss multipliers now take only a share of headshot upgrades and cap (Config/Boss HeadAddShare / WeakCap); check any new head upgrade against bosses.
- User: "nuke perk shouldn't kill bosses": BLAST WAVE (Drops blastWave) set every humanoid in workspace.Zombies to 0, bosses too. Anything that sweeps workspace.Zombies must check the Boss attr.
- User: "bosses glitch when ragdolling". A boss killed mid-leap had Boss leap() unanchor his root at the end of the arc: a dead body dropped into physics. Dead bosses stay anchored, every part CanCollide/CanTouch/CanQuery off, settled onto the floor.
- User: quads "don't swarm enough": #512 scaled the count by players but kept one spawn per spawnDelay. Co-op spawns a group of one per player at different spawns (Rounds.groupSize / groupDelay).
- Lost guns on respawn did NOT reproduce (Studio, measured): a player killed mid-match and brought back by the next round keeps Slot1/Slot2, levels and the held gun (all player attrs; LoadCharacter keeps them). Services/Restore only offers RESTORE LOADOUT when guns noted at death are really missing. Fake a death in solo with SecondWindPending = true (keeps the match alive) + Health 0 + DevRound.

## 2026-12-04 car-park climb (carpark-exploit)
- User: "a glitch to get over barricade by the car park by standing on the top of the fences". The debris Seals stop at y 9 with 1-stud gaps to the 24-high borders, so from a 7-high top (stair-B skirt Wall120 / fence) a jump (JumpHeight 4, Ground Slam ~6) cleared them. Every edge needs player-only cover to y 24 with no gap >= 1 stud (player body is only 1.46 x 1.0): Remodel.climbCaps adds SealCaps (in the debris model, cleared with it) + Edge_LotDrive / AlleyGate / LaundryN / DriveSE. Scan for the class: Blockcast (CollisionGroup "Players", a 0.5-wide box at top+0.2..5) across every thin collider with a top of 4-13 in a Play server.
- Restore Loadout: dying must strip guns to the starter (Combat.loadout) or the offer never shows; 'revive gives guns back' meant respawn after death (2026-12-04).
- Corpse piles: lifetime shrinks with bodies within 14 studs (Config.Zombies.CorpsePile), 24-body map cap; a heap of ragdolls is the death-FPS cost (2026-12-04).
- Round 20 'purple sun' = tint the sky's own disc + map via grade/ambient/fog, never a drawn overlay moon (2026-12-04).
- Boss rain: never switch all rain off on a camera roof check; wrap the drop box round the camera, land per column (2026-12-04).
- Scripted camera: never look dead-vertical. The default camera module reads camera.CFrame back each frame; a straight-down look gave BaseCamera a NaN pitch (clamp error every frame). Tilt ~12 deg, and on hand-back put the saved look rotation back yourself (2026-12-04 gunsmith).
- Attachments mount from the source model in Grip space, relative to the carrying part (slide / mag), so the viewmodel, teammates' HeldGun and bench clones share one path; iron names vary per gun (Rear*/Front*/SightTip list in AttachModels.IRONS, per-gun extras like the Patriot's carry handle) (2026-12-04).
- A SpotLight under a wall cabinet lit the pegboard and the locker but never the worktop top right below it, even at brightness 8; a low PointLight (0.85 studs over the mat) made the pool. Check a light pool in a Play capture, and keep a low point light for horizontal work surfaces (2026-12-04 gunsmith bench).
- Bunker kit render came out mirrored against the ref: seen from the front (-Z) prop +X is screen LEFT; place left/right details by screen side before modelling (2026-12-04).
- No red streaks/patches on props (they read as blood, moderation history): rust = 'laminate' brown, soft and wide (2026-12-04).
- Underground rooms: carve terrain air well above the ceiling (voxel smoothing pulls a box top down ~2 studs into the room); a heightfield mound must not keep faces across a doorway.
- Studio dev shots (DevShot) must start at the player's head, not the camera (the Scriptable test camera fails the server's origin check).
- Edit-mode execute_luau keeps a ModuleScript's first require cached: after a Rojo sync, require a :Clone() (and anything it requires) or you test the old code (the scan kept offering a removed Coachgun choke) (2026-12-04 gunsmith).
- GetPartsInPart missed welded attachment pieces in Edit (false FLOATs); for fit checks use an exact box overlap (separating axes) on the parts' CFrames (tools/gunsmith/attach_scan.luau) (2026-12-04).
- Never PivotTo the player into furniture in a solo test: the fling killed the character and ended the match (back to Lobby); walk them in with Humanoid:MoveTo from open floor (2026-12-04).
- A scripted camera screen owns the frame: hold other ScreenGuis that draw over it (RoundFlow banners, AdminPanel badge) and look at the frame edges for props; after a material change, recapture before calling it done (2026-12-04 gunsmith, lead).
- luaucheck passes a call to a local function defined further down the file (it is nil at call time): new helpers go ABOVE every function that calls them; open AND close a UI in Play before calling it done (2026-12-05 gunsmith: leaving the bench crashed).
- User: "scopes lack depth and design ... placement feels off ... you can see the iron sight when aiming": optics are Claude Design models of 5 named CoD optics (outside + reticle), 3 power-locked; they sit LOW on the rear of the top rail over the receiver on a rail-clamp base (small sights = base + body, PF style), irons (rear AND front) hide with any optic; judge in a side view AND first-person hip/ADS against refs/bunker-bench/scopes-2026-12-05 (2026-12-05 gunsmith, lead relay).
- Hiding a gun part under an attachment: hide everything that rode on it too (Kestrel charging handle + rail strip floated once the carry-optic bevels went); check the side view after every hide rule (2026-12-05 gunsmith optics).
- Anything that hides parts while scoped must only touch the HELD gun (or the un-scope reset must walk every weapon model): a stowed gun refitted while ADS kept its optic invisible for good (2026-12-05 gunsmith optics, reviewer A1).
- An optic seat slid onto a feed cover must put the optic's rear on the cover's rear end, not the receiver's: the MG holo base hung off the rail with a see-through gap, and attach_scan can't see a gap under an overhang; check the side view (2026-12-05 gunsmith optics, reviewer A2).
- Lead on holo v1: "ADS is too heavy" + "side profile is a tall cube": a holo is a thin roll-bar hood (5 mm plates) round a wide window over a LOW body; frame thin in ADS, hood height kept down; judge it in ADS and side view before calling it done (2026-12-05 gunsmith optics).
- Anything that writes LocalTransparencyModifier every frame (GloveKit's block-fist pieces) overrides a one-off hide: the scoped hide has to reach it too (GloveKit.hideAll), or the glove sits in a 4x lens (2026-12-05 gunsmith optics, reviewer B1).
- A SurfaceGui's canvas is stretched over its face: on a non-square lens give it a canvas of the same shape (200 x 200*fh/fw) or UICorner circles draw as rounded squares (2026-12-05 holo ring, reviewer B2).
- Ammo that "changed on an attachment swap" (Patriot 210 -> 204, review N4): replay the exact steps with Mag/Reserve logged on server AND client before touching code. Only a reload takes from the reserve, and 6 = two 3-round bursts, so it was shots plus a reload from stray input (clicks in the Studio window reach Play while it is being moved), not the swap; swaps and mag on/off kept 30/210 (2026-12-06 gunsmith polish).
- User: "if a bit of the gun is visible through site its fine": a little of the gun (handguard, muzzle) showing through an optic's window is acceptable, so don't hide gun parts for it or flag it in reviews (2026-12-06, drops review M2).
