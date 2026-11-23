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
