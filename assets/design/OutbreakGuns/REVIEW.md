# Review log

## 2026-11-23 E2 MG foregrip + shotgun

Play (Solo LastStop, round 1, god mode, zombies parked), TestLock "B" (lead's), Play not stopped. First person, FOV 75, viewport 1437x793, camera levelled.
How the checks were done:
- Live eye captures in each state.
- Frozen clones of `Camera.Arms` (live arms hidden by a RenderStep LTM bind) for close-ups and side views.
- A RenderStepped sampler, run in every state, that measured:
  - OBB/SAT overlap of every visible left-arm part against every visible gun part (cylinders were treated as their inscribed box);
  - how much of the hand the eye can see (eye-to-corner segments tested against the gun boxes);
  - forearm elbow-end NDC y, where < -1 means it leaves the screen at the bottom edge.

Cleanup is done: the E2Snap clone is destroyed, the E2Hide bind is removed, LTMs are restored (shotgun IndexFinger is back to 1), the Camera attrs are cleared, the camera is Custom/Humanoid, and the shotgun is held.
Side effects of the test:
- The character sprinted ~37 studs west, to about (-24, 3, 17).
- MG reserve went 880 -> 843 and the MG was reloaded. The shotgun mag is 3/6.

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-b-446a1b\a87da746-4364-44de-a755-80efeded01fe\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

### Verdict: MG FAIL (rest FAIL, fire FAIL, reload FAIL, sprint PASS), Shotgun PASS (rest PASS, fire PASS)

### MG
Measurements, by state:
- Forearm elbow-end NDC y (max): rest -1.45, fire -1.38, reload -1.04, sprint -1.47. The sleeve leaves the screen at the bottom edge in every state.
- Hand visible from the eye: rest 48%, fire 48-62%, reload 23-100%. Breakdown at rest:
  - BackOfHand 27/27 and Thumb 19/27 visible.
  - Palm 18/27 and KnucklePad 21/27 visible.
  - Index/Middle/Ring 0-1/27 visible: hidden by the Handle, the belt (Round4/5, Link4) and the box (Mag).
- No overlap with HeatShield*, Round*/Link* (belt) or the box at rest, fire or sprint.

- **[E2] Rest / fire / sprint: the left thumb goes into the handguard's left face by 0.021** (Thumb x Handguard 0.021, x HandguardSlotL2 0.020, x HandguardSlotL3 0.019; ThumbBase x Handguard 0.004). The thumb is visible from the eye, and its tip disappears into the green handguard.
  - It shows clearly from the front-left, where the thumb slab runs diagonally up into the handguard bottom-left.
  - In sprint the hand is off-screen below the gun, so it is not visible there.
  - Fix: `Viewmodel.luau` LEFT.MG.offset `(-0.06,-0.07,0.02)` -> `(-0.09,-0.07,0.02)`. Measured: a 0.03 grip-space left shift clears every non-foregrip overlap, and finger contact with the foregrip stays (0.033). Alternative: `LEFT.MG.thumb` swing of about 10 deg away from the handguard.
  - img: rest eye `1795458028037-adi0xi`, eye-line zoom `1795458173480-38zrim`, front-left `1795458189796-6nnepl`, side-L `1795458179162-cskink`, fire `1795458280178-qitr4i` / `1795458281345-ff3jiz`
- **[E2] Reload: the fingers, glove cuff and watch strap go through the ammo box while the hand carries the new box up.** At t = 2.27 s of 4.6 s, the worst overlaps are:
  - IndexFinger x Mag 0.158, MiddleFinger x Mag 0.130, RingFinger x Mag 0.095;
  - GloveCuff x Mag 0.096, x BoxSkid 0.085;
  - StrapLeft x Mag 0.048, Palm x Mag 0.071, Thumb x AmmoLid 0.036.

  The box is 0.17 wide, so the index finger passes all the way through it. From the eye, the fingers lie along the box's left face, which is partly acceptable. From the side, two finger slabs are clearly sunk into the khaki box.
  - Cause: `gun.toMag = rel(magPart, (0,-0.06,0))` puts the LeftGrip-relative hold at the box centre. The MG hold is a vertical-foregrip wrap (fingers cross to +x), so the fingers land inside the box.
  - Fix: give the MG its own mag drop. Either cup the box from below, `toMag = rel(magPart, Vector3.new(0, -0.28, 0))`, or put the palm on the box's left face, about `(-0.2, -0.06, 0)`. Measured clearance from this frame: 0.20 grip-left, 0.28 grip-down or 0.18 back. Re-check that the box still rides the palm (magY) after the change.
  - img: eye `1795458340574-cfr4pa`, eye-line zoom `1795458342439-mpuh4d`, side-L `1795458343989-k0z1bo`, live reload `1795458290577-9y5xn0` / `1795458291846-u0mi0j` / `1795458293011-92h3ey`
- Read of the hand at rest/fire (the question asked): at play FOV it reads as a hand under the gun, not floating. The sleeve and watch climb from the bottom-left, and the glove disappears behind the khaki box under the receiver.
  - What you actually see is the flat back-of-hand slab and the thumb. In the eye-line zoom the glove top is a flat slab with a straight diagonal edge beside the belt: borderline paddle, but not floating.
  - The fingers on the foregrip are never visible from the eye.
  - It reads better once the thumb clip is fixed. Optional: a small `LEFT.MG.wrist` roll (~10-15 deg) to tip the knuckle row toward the eye, so a finger break shows past the box edge.
- Info only, not visible from the eye: the fingers sink 0.018-0.029 into the foregrip body/ridges (IndexFinger x ForegripBodyUpper 0.029). They are hidden by the Handle and the belt, and from the right side they read as fingers wrapped round the grip.
- Foregrip shape: **PASS**. With the hand hidden on a clone, it shows:
  - a round two-section tapered body;
  - a chamfered clamp with its screw;
  - four ridges on the front edge;
  - a round dark cap.

  It is not boxy. From the eye it is only visible during reload, where it shows as a round dark grip under the handguard. img: close-L `1795458206944-vv2jqi`, close-R `1795458208628-7tkr3b`, front-right with hand `1795458191246-vp6vxg`, reload_1 `1795458290577-9y5xn0`
- Sprint: **PASS**. The gun is lowered and canted, the left hand is below the screen, the overlaps are the same as at rest (thumb, not visible), and the elbow is off the bottom edge (-1.47). img: `1795458404320-cqc2xi`, `1795458405373-ogbwd4`. The second frame is against a wall at the end of the run.

### Shotgun
- IndexFinger LocalTransparencyModifier was 1 in all 300 sampled frames (rest + 3 shots): **hidden, as intended**. Nothing stands over the barrel.
- Rest **PASS** and fire **PASS**.
  - The glove sits on the pump's left side with the thumb along the pump top, the sleeve leaves at the bottom (NDC -1.37 rest, -1.23 fire), and it reads as gripping the pump.
  - The hand is 66-76% visible from the eye.
- Info only, not visible: MiddleFinger x Pump 0.066 and x MagTube 0.043, Palm x PumpRib4 0.036. These are inside the forend, under the pump, out of the eye's line.
- img: rest `1795458472569-hkldav`, rest eye-line zoom `1795458512051-09i9ho`, front views `1795458513732-a6yo0v` / `1795458515465-pbnfwl`, fire live `1795458478602-vcfsjp` / `1795458481452-uiybo0`, fire frozen eye `1795458543850-99itoi` / zoom `1795458545548-pqre1b`. The frozen frames show the muzzle-flash star from the clone; that is an artifact, not a finding.
- Cleanup check: `1795458559049-7luytk`

## 2026-11-23 E2 re-check

Re-check of the fixes for the FAIL above: LEFT.MG.offset x -0.09, MG magDrop (-0.21,-0.06,0), and on the way back of the long-gun reload the sideways move now comes last.
Setup:
- Play was already running (Solo LastStop, round 1, DevGod, zombies parked). TestLock was "B" (the lead's). Play was not stopped, and no scripts, map or attrs were changed.
- First person, FOV 75, viewport 1437x793, camera levelled for the rest captures.
- No Dev* viewmodel attrs were set, so this is the shipped code.

How the checks were done:
- Live eye captures in each state.
- One frozen clone of `Camera.Arms` per close-up, with the live arms hidden by a RenderStep LTM bind and the camera pinned by a RenderStep bind. Setting CameraType Scriptable alone gets reset by the game's camera controller.
- A RenderStepped sampler in every state: OBB/SAT overlap of every visible left-arm part against every visible gun part (contacts > 0.003; cylinders and balls as their inscribed box). It also measured the elbow-end NDC y of the LeftArm part's long axis, the end away from LeftGrip.
- To time the reload, the sampler hooked `Reloading` going true. For the frozen reload frame, it auto-froze on the first frame with a non-foregrip contact > 0.025.

Image dir: same as above, `...\tool-results\mcp-Roblox_Studio-blob-<id>.jpg`. 14 images.

### Verdict: MG PASS (rest PASS, fire PASS, reload PASS with a minor note, sprint PASS), Shotgun PASS (rest PASS, fire PASS)

### MG
- **Rest: PASS.** Over 90 frames, the only left-hand contacts are fingers on the foregrip:
  - IndexFinger x ForegripBodyUpper 0.029, MiddleFinger x ForegripRidge2 0.025, the clamp chamfer 0.019, and smaller ones.
  - The fingers are hidden from the eye, as found last time.
  - The thumb finding is fixed: Thumb x Handguard / HandguardSlotL* is gone (below 0.003). In the frozen front-left view, the thumb slab stands beside the handguard's lower-left edge and does not enter it.
  - Elbow NDC y is -1.65 (off the bottom edge).
  - img: eye (pitched down) `1795462213273-98b37v`, eye levelled `1795462221655-2c379x`, frozen front-left `1795462258669-ogndv1`. `1795462236270-ezpmmm` is a failed pin and can be ignored.
- **Fire: PASS.** A full-auto run emptied the mag (75 -> 0), and the auto-reload started at the end. Over 560 frames:
  - The contacts are foregrip only: IndexFinger x ForegripBodyUpper 0.041, RingFinger x ForegripBodyLower 0.039, MiddleFinger 0.038. These are under recoil, hidden behind the Handle and belt.
  - There is no Handguard, heat-shield or belt contact.
  - Elbow NDC y is -1.49.
  - img: `1795462278653-gab4w7`
- **Reload: PASS, with a minor note.** Two reloads were sampled; the full 4.60 s window was 716 frames, from `Reloading` true to false.
  - The carry phase is clean. From reload t = 0.6 s to 3.3 s there are zero left-hand contacts, which shows that magDrop at the box's left face works.
  - The return is clean. At t = 3.6-3.8 s the fingers land back on the foregrip (IndexFinger x ForegripClampChamferL 0.026, x ForegripBodyUpper 0.034), with no box contact on the way back, so fix 3 works.
  - Elbow NDC y max is -1.14 (off-screen).
  - **[E2-minor] Fingertips sink about 0.03 into the old box's left face as the hand arrives, at reload t = 0.51-0.59 s** (about 5 frames):
    - RingFinger x Mag 0.036, MiddleFinger x Mag 0.035, IndexFinger x Mag 0.030, RingFinger x BoxRibL2 0.023.
    - Corner test on the frozen frame (t = 0.53 s): RingFinger has 2 corners 0.032 inside the box, MiddleFinger 3 corners 0.032, IndexFinger 4 corners 0.022.
    - This is more than the lead's 0.006 through the whole reload. The difference is in the approach (way out), not in the carry or the return.
    - From the eye, the finger slabs lie flat on the box's left face and read as a hand slapping onto the box. The frozen front-left view shows three finger slabs resting on the face, with no visible pass-through.
    - It is not visible at play speed, so it does not fail the state.
    - Optional fix: give the way out the same staging as fix 3. Do the sideways (-x) part of the move first, then go in. Or set magDrop x -0.21 -> -0.24.
  - img: live `1795462308354-r3abll` (t ~0.7 s, hand on the box's left face, gun tipped) and `1795462311568-54mw0r` (end, 75/75); frozen t = 0.53 s eye `1795462344701-m1lqhp`, front-left-low `1795462353632-fb52q4`, front-above `1795462364765-8nh6ie`
- **Sprint: PASS.** Over 728 frames: foregrip contacts only, as at rest. The gun is lowered and canted, the left hand is below the screen, and elbow NDC y is -1.63.
  - img: `1795462400664-cqc2xi`. The frame is at the end of the run, against the cooler doors.
  - Info only: there, the gun muzzle and a can on the near shelf overlap. That is the viewmodel against world geometry at point-blank, not an E2 hand issue.

### Shotgun
- The shotgun was missing at the start: Slot1 was Pistol. It was given back with `Combat.give(player, "Shotgun", 1)` on the Server.
- IndexFinger LTM was 1 in every frame sampled (rest 73 frames, fire 588 frames): **hidden, as intended**.
- **Rest: PASS. Fire: PASS (1 shot, mag 6 -> 5, pump cycle included).** The numbers are the same as last time:
  - MiddleFinger x Pump 0.067, Palm x Pump/PumpRib4 0.037/0.036, MiddleFinger x MagTube 0.037. All are under the forend, out of the eye's line: info only.
  - Elbow NDC y is -1.53 at rest and -1.43 firing.
  - The glove is on the pump's left side, with the watch visible and the sleeve leaving at the bottom.
  - img: rest `1795462432131-ukz5av`, fire `1795462440147-90wyw3`
- Info only, out of scope: while the Pistol was briefly held, GloveCuff x MagBaseLip 0.011 (pistol two-hand grip). It was not looked at.

### Cleanup and side effects
- Cleanup:
  - E2Snap is destroyed, and the E2Pin/E2Hide binds and sampler connections are removed.
  - Live-arm LTMs are restored: 0 parts at LTM 1 with the MG held.
  - The camera is Custom/Humanoid with no Camera attrs.
  - The MG is held again (slot 2). TestLock is still "B".
  - img: `1795462457779-9n0b3q`
- Side effects:
  - The character moved to about (-15.4, 3.05, 41.9), and the camera turned about 180 deg.
  - MG: a full mag plus two short bursts were fired, with 2 reloads plus 1 auto-reload. The MG is 75/75 and the total reserve readout is 991 -> 902.
  - Shotgun: re-given, mag 5/6.

## 2026-11-24 E2 Coachgun

Setup: Play started by the reviewer, Solo LastStop, DevGod, zombies parked at y 900 (not destroyed), `Combat.give(p, "Coachgun", 2)`. TestLock "B" (the lead's), left as is. First person, FOV 75 (ADS 63), viewport 1437x793, camera levelled.
Method:
- Live eye captures.
- `DevPoseU` freezes for the reload.
- For the shot (DevPoseU does not freeze the kick: u 0.08 / 0.15 = rest pose) and for every close-up/outside view: a clone of `Camera.Arms` taken on the frame (2nd flash frame for the shot), with the live arms hidden (LTM bind + watch SurfaceGui off) and the camera pinned by a RenderStep bind.
- Eye-coverage counts: a 10 px raycast grid against the visible viewmodel parts.
- Shell/hand gaps: closest-point distances between the boxes.

Image dir: same as above (`...\tool-results\mcp-Roblox_Studio-blob-<id>.jpg`).

### Verdict: Coachgun FAIL. Rest PASS, shot PASS, reload u0.12 FAIL, reload u0.55 FAIL, ADS FAIL, sprint FAIL

- **1 Rest: PASS.**
  - Reads as a sawn-off: thin barrels with a rib and bead, slate receiver with two hammers and a top lever, and a taped wood wrist/stub. The left glove cups the fore-end from below with the wood showing above the fingers, and the watch and sleeve come in from the bottom. The index finger is hidden, as intended.
  - Coverage: stock wood 55 cells, barrels 55. Lighting is fine.
  - Info:
    - From the hip the near barrel hides most of the far one, so it reads as one tube with a rib.
    - The wood texture on Wrist/StockStub/GripBody looks stretched and blurry this close.
    - Only a strip of the right glove shows under the wrist.
  - img: `1795483433933-suivua` (also `1795483408568-1uv8sk`), eye zoom `1795483936194-gl1quj`
- **2 Shot: PASS.**
  - Live kick: up 0.20, back 0.24, muzzle up 13 deg, settling in about 0.15 s. The flash shows for 3 frames (~50 ms).
  - Info: the FlashStar is a flat lime-yellow jagged cutout on the left bore. At zoom it reads cartoonish, but it is too brief to fail the state.
  - img: frozen eye `1795483547112-yif2df`, zoom `1795483556018-4nb2ph`; DevPoseU tries (no kick, so these do not count) `1795483471181-9pgn1o` / `1795483504714-v1iv24`. `1795483530346-h4edtf` shows two watches: the live watch SurfaceGui ignores LTM. That is a capture artifact.
- **3 Reload u0.12: FAIL. From the eye the break does not read, and the stock wrist fills the lower right.**
  - The hinge itself is right: HingeHook sits 0.000 from the hinge pins, and the outside view shows the barrels pivoting about the action.
  - But BREAK_TILT pulls the gun 0.21 left, 0.19 up and 0.19 toward the eye (Handle at eye (0.12,-0.18,-0.81), rest (0.33,-0.37,-1.01)), and the gun points straight away. The dropped barrels hide behind the receiver, and the only sign of the break is two flat yellow rims poking above the receiver like "eyes".
  - Coverage from the eye: barrels 10-40 cells against stock wood 511-550 cells, 10x the rest value, about 4.7% of the screen.
  - Fix in `Poses.luau` BREAK_TILT (`CFrame.new(-0.04,0.05,0.05) * Angles(12,6,14)`):
    - z +0.05 -> -0.10 (push the gun 0.15 away from the eye) and y +0.05 -> -0.03.
    - Pitch 12 -> ~5 deg (less lift around the elbow pivot).
    - Yaw 6 -> ~25 deg muzzle-left and roll 14 -> ~30 deg, same signs, so the open barrels hang in profile left of the receiver with both chamber mouths facing the eye.
    - Target over the u 0.15-0.8 scrub: stock wood <= ~150 cells, barrels >= ~120 cells.
  - img: eye `1795483603294-gfjptp`, eye zoom `1795483620791-hxyuez`, outside left `1795483634091-m14alx`
- **4 Reload u0.55: FAIL. The left hand does not thumb the shells.**
  - Thumb to Shell2Rim: 0.215 at u 0.55, and never closer than 0.188 (u 0.44-0.66). Thumb to Shell1Rim is 0.288.
  - The nearest left-hand part is the GloveCuff (wrist), 0.03 from the shells, so the shells slide 0.22 into the chambers with nothing pushing them.
  - From outside, the glove is open with the fingers splayed up and the thumb pointing up-left, beside the breech: a wave next to two half-seated shells.
  - From the eye, the forearm is a big olive block covering 940 cells (~8% of the screen), with the shells floating to the right of the hand.
  - The shells appear at u 0.46, while the hand is still 0.11 away (RingFinger), so they float for 0.46-0.50.
  - Fix in `Viewmodel.luau`:
    - LEFT.Coachgun.breech `(-0.19,0.2,0.1)` -> about `(-0.08,0.12,0.14)` (0.11 right, 0.08 down, 0.04 back).
    - Add LEFT.Coachgun `thumb` (and a `curl` for the fingers) so the thumb pad lies on the rims while `shell` runs 0.22 -> 0. Target: thumb-to-rim gap <= 0.02 for u 0.53-0.62, fingers curled, not splayed.
    - Show the shells from 0.50, or motor them to the hand until 0.53, so they never float.
  - img: eye `1795483682940-agwsdx`, eye zoom `1795483699012-jtl25a`, outside front-left `1795483754902-96m816`, outside above-right `1795483762602-5zfd6i`
- **5 ADS: FAIL. The sight line is right, but the breech is a blob.**
  - Bead at px (718.5,399.4) with the screen centre at 396.5; the rear posts are at 700.7 / 736.3 (y 411.7), symmetric about the bead. Alignment PASS.
  - But FenceL/FenceR (Handle, Cylinder 0.05x0.10x0.10) sit 0.39 from the eye, 0.067 under the sight line. Each shows as a ~166 px grey dome, two side by side under the bead, hiding both barrels and the rib.
  - The red fibre insert is missing (see [A4]).
  - Fix:
    - Fence diameter 0.10 -> 0.06, dropped 0.02.
    - FEEL.Coachgun.sight 0.4 -> ~0.55, so the breech sits further from the eye.
    - Target: both barrel tops and the rib visible, converging to the bead.
  - img: `1795483806768-w01pxf` (`1795483860063-lvalsz` = ADS still held, walked into a wall; ignore)
- **6 Sprint: FAIL (minor).**
  - Only the front third of the barrels shows, as a tube across the bottom-left edge. Receiver and hands are off-screen.
  - Coachgun has no SPRINT entry, so it gets LONG_SPRINT (y -0.24, yaw 45) on top of a hip as low as the Shotgun's (-0.47). The Handle goes to eye (0.0,-0.73,-0.68) and the muzzle to x -0.9.
  - Fix: add `SPRINT.Coachgun = CFrame.new(-0.10, -0.12, 0.12) * CFrame.Angles(rad(-20), rad(30), rad(16))`. That is the Shotgun's smaller drop, with less yaw because the gun is short.
  - Same class: MG (hip -0.46) also uses LONG_SPRINT and earlier passed with its hand off-screen.
  - img: `1795483891031-tw2964`, `1795483875364-g945i0`
- **[A4] SightTip is 28 studs from the bead.**
  - `Coachgun.SightTip` (neon red insert) is WeldConstraint-welded to `Barrels.FrontSightBead`, but it sits at eye (12.4,-10.6,21.1), under the floor behind the player.
  - `Rig.luau` sightTip places the tip from `origin:PointToWorldSpace(front)` while the bead lives on the Motor6D-driven Barrels. So the bead has no red insert in ADS, and a stray neon speck rides 28 studs away.
  - The Pistol was checked and is fine (0.014 from its post). Shotgun/SMG/MG were not checked because they were not owned.
  - Fix: build the tip in post space, `tip.CFrame = post.CFrame * <offset>`, or create it after the motors have posed the Barrels.

### Cleanup and side effects
- E2Snap is destroyed, and the E2Pin/E2Watch/E2Samp binds and Camera E2* attrs are removed.
- The watch SurfaceGui is back on, and the live LTMs are restored: only LeftArm IndexFinger is at 1, re-applied by the slot 1 -> 2 re-equip.
- DevPoseU is nil, and the camera is Custom.
- Side effects:
  - 4 shots fired (Coachgun 2/27).
  - Coachgun re-given once.
  - Two short sprints; the first hit the Hornet sign wall.
  - Pistol briefly equipped.
- Play was stopped by the reviewer (the reviewer started it). TestLock is left "B".

## 2026-11-24 E2 Coachgun re-check

Re-check after #236-#241. Fresh Play started by the reviewer, with the same setup as above. TestLock "B", left as is.
- Live fixes confirmed in Play: fences 0.05x0.06x0.06, `StandingBreech` present, SightTip is a `Weld` 0.014 from the bead.
- Method: same as above. DevPoseU scrubs waited 0.15 s or more per step, and the u 0.55 numbers stayed the same across 6 frames and after 1 s.

### Verdict: rest PASS, reload u0.12 PASS, reload u0.3 PASS, reload u0.55 PASS (minor note), ADS FAIL (minor), red insert PASS, sprint PASS

- **Rest: PASS.** Unchanged from above. The shells are hidden while the gun is closed. img `1795484866093-hipo5e`
- **A1 reload u0.12 / u0.3: PASS.**
  - The gun is side-on, with the muzzle left (Handle eye (-0.29,-0.12,-0.81)).
  - The barrels hang down-left and are open 28 deg at u0.12 and 38 deg at u0.3.
  - At u0.12 both shell rims show at the breech. At u0.3 both empty chambers show, and the left hand is away.
  - Eye coverage at u 0.12 / 0.2 / 0.3: barrels 119 / 151 / 182 cells (was 10-40).
  - Info:
    - Stock wood is still about 500 cells (about 4.4% of the screen), now a stock seen in profile across the centre with the crosshair on it. It reads as a gun, but the blurry wood texture is the biggest surface on screen.
    - The right sleeve is about 870 cells.
  - img: u0.12 `1795484878627-cztvrz`, u0.3 `1795484905092-2mq0xi`
- **A2 reload u0.55: PASS, with a minor note.**
  - The shells appear at u0.50 with the RingFinger 0.040 away, so they no longer float.
  - For u 0.53-0.62 the RingFinger touches the shells (0.000), and the thumb stays 0.014 from Shell2's brass.
  - From the eye, the glove is right at the two red shells, at the breech, and reads as feeding them in. The forearm and watch are still large: LeftArm is about 1060 cells, about 9% of the screen.
  - Note: the thumb lies along the outside of the left shell's brass (barrel-space x 0.626-0.673, y 0.137-0.250) and points forward toward the muzzle. It is not on the rim faces: rim1 is 0.104 away and rim2 0.054. The outside view shows both yellow rim faces bare.
  - Optional fix: swing the thumb about 60-70 deg toward the bore axis so its pad sits on the rims, x 0.70 or more.
  - img: eye `1795484926607-lzt6wh`, outside above `1795484938138-yebdjv`
- **A3 ADS: FAIL (minor). Better, but the sight picture is still a box.**
  - Alignment is good: the bead sits between the rear posts on the crosshair.
  - But the new StandingBreech (0.17x0.10, 0.56 from the eye, top at -0.013) shows as a ~200x200 px grey plate with the two fence discs on it, right under the crosshair.
  - Its top edge is above the barrels' top line (-0.020 at 0.57), so neither barrel nor the rib shows; only a ~10 px sliver near the bead.
  - Fix: lower the StandingBreech top by about 0.02 (to <= -0.030 eye-space; height 0.10 -> 0.08, or move it down 0.02), and drop RibEnd (top -0.018) by 0.015. The barrel tops and rib then run from the plate to the bead.
  - img: `1795484959423-dklfc5`, zoom `1795484989319-j27mdf`
- **A4 red insert: PASS.** SightTip is 0.014 from the bead, and the zoom shows a red band on the brass bead between the rear posts. img `1795484989319-j27mdf`
- **A5 sprint: PASS.**
  - The Handle goes to eye y -0.56..-0.64 (was -0.73), and the muzzle to x -0.45..-0.76 at z -1.65.
  - The gun lies lowered across the body: barrels, receiver with hammers, wood stub and the left glove at the fore-end all show.
  - img `1795485022770-k1ylap` (`1795485005852-szwu5j` = run ended at a door)

Cleanup:
- No E2Snap, binds removed, Camera E2* attrs cleared, DevPoseU nil.
- LTM 1 only on LeftArm IndexFinger and the shells (hidden while closed, as designed). FOV is back to 75.
- Side effects: 1 shot plus 1 reload (Coachgun 2/29), and two short sprints.
- Play was stopped. TestLock is left "B".
