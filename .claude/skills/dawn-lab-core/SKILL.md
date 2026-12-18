---
name: dawn-lab-core
description: Work on or test Map 3's core giant SUBJECT ZERO (Services/LabCore, World/LabCore + LabCoreRig, Config/LabCore) - the held states r1-24 (poses, eye slits, sweep, clamps, cracks, hand, heartbeat), the r25 breakout (P1 chained / P2 free / P3 climb + rod drop) and its DevCore hooks, in your OWN place file with S1's shell or the stub. Use for any giant look, state, clip, telegraph or fight change, and when S2 wires the giant into the objective chain.
---

First: `vault/lessons.md` core + the vfx and "Zombies, bosses" rows (lessons/vfx.md giant lines, zombies.md "Bosses").
Handoff: `vault/sessions/map3-core.md`. The objective chain around it (Services/Lab, LabContainment: clamps via hook attr Snapped, the heartbeat audio, r25 calls): dawn-lab-test. Clips/keys: the dawn-boss-anim rules (spline keys, planted feet, hit at AnimLen).

## Files
- `src/shared/Config/LabCore.luau`: geometry fallbacks, `Rounds[1..25]` state rows (research 01 section 3), Sweep, Reach,
  ColumnSlam, `Fight` (health 90000 x players, Marks 0.66 / 0.33, phase numbers, Slam / Swipe / Smash / Death timings).
- `src/server/Services/LabCore.luau`: the state (attrs on `ReplicatedStorage.LabCore`, late joiners read them), the
  cues (`Remotes.LabCore`), the fight model `workspace.SubjectZero` (Shootable, Humanoid + Head for the boss bar).
- `src/client/World/LabCoreRig.luau`: the ~51-stud rig (bones, pieces, clips `C.*`, Hermite keys, arm IK, BulkMoveTo).
- `src/client/World/LabCore.luau`: the look (black NEON cut-out, back glow slats + haze beam, VaultTube eye stack at x2,
  cables, chains, our own column kit when the map has none), every cue, the breakout timeline, telegraphs.
- `src/server/Build/LabCoreStub.luau`: grey-box core + every hook the giant reads (only when the place has no Lab).

## API (S2 / Match call these)
- `LabCore.setRound(n)` at round start, `LabCore.roundEnd(n)` at round end (both auto when workspace `Round` /
  `Cleared` change on a Lab map). `LabCore.sweep(on, speed)` during uploads (marks players in the beam:
  player attr `CoreMarkedUntil` = server time; zombies should prefer them). `LabCore.cue(name)`: strobe, switchover,
  lightsOut, pulse, tremor, falseAlarm, growl, bump, slam, reach.
- `LabCore.breakout()` at r25 (non-blocking), `LabCore.onDeath:Connect(fn)` (fires after the fall; also
  `ServerStorage.Signals.BossDefeated("SubjectZero", cf, 25)`). `LabCore.reset()` puts it back in the column.
- Hooks read (Kind attr): CoreCentre, Viewport x4 (Dir), Clamp x6 (Id), ChainAnchor x2 (Id), Bridge x4 (Id), RodLever,
  RodSlot / RodCrane, LiftPlatform, Catwalk (optional, Id).

## Test (own place, never Lab.rbxl / the user's places)
1. `rojo build` into `C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab-s3.rbxl` (or your own copy), open it, TestLock = your name.
2. Edit: `workspace:SetAttribute("DevMockSave", true)`; lay the map: `require(ServerScriptService.Server.Build.BuildLab).build()`
   (S1's shell + hooks) or `...Build.LabCoreStub.build()`.
3. An unpublished place stops `Main` at a DataStore (Settings) before LabCore boots: add a place-only Script that waits 6 s
   and calls `require(Services.LabCore).start()` + `Survivors.add(player)`, and a LocalScript that waits 7 s and
   `task.spawn(require(Client.World.LabCore).start)`. (Never in the repo.)
4. Sync edits without a rebuild: `python -m http.server 8765 --bind 127.0.0.1` in the worktree, then in Edit
   `inst.Source = HttpService:GetAsync("http://localhost:8765/<path>")` (127.0.0.1 is refused, localhost works). Stop
   Play first: Play copies the Edit sources at start.
5. Server: `workspace:SetAttribute("DevCore", x)`, result in `DevCoreResult`. x = `r:<n>` (held state n, 1-25),
   `sweep` (toggle), `breakout`, `p1` / `p2` / `p3` (straight into a phase, model at full health), `kill` (rod + fall +
   onDeath), `freeze` (toggle, stops the fight brain), `end` (roundEnd), `reset`, `cue:<name>`, `stub`.
   Numbers: state attrs Phase / Anim / AnimTarget / Root / Clamps, `LastHit` ("slam n @x,y,z"), player Humanoid health.
6. Capture spots (S1 shell, centre 0,-70,354): S wing floor eye (0,-61,268); server room through N viewport (8,-38,470);
   ring-0 bridge SW (-34,-38,318); ring +18 (-50,-22,306). Hide ScreenGuis for stills.
7. One still per beat (dormant viewport, sweep, clamp snap, blowout, each phase, death) + the numbers. No review loops.
