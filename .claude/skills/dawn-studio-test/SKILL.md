---
name: dawn-studio-test
description: Test a DAWN change in Roblox Studio Play through the Studio MCP (join a match, god mode, spawn/clear zombies or bosses, Dev hooks, measure numbers, take clean captures). Use after any gameplay, UI, zombie, boss, skin or ability change, before reporting it done.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# DAWN Studio Play testing

Full trap list: `vault/studio-mcp.md`. This is the working order.

## Before
1. `list_roblox_studios` (the id changes after reconnects), `get_studio_state`. If it's in Play and you didn't start it,
   the user may be playing: probe the client camera for 6 s; if it moves, ASK before stopping.
2. Point Studio's Rojo checkout at your branch: `git -C ../Outbreak-studio checkout -q --detach --force <branch>`
   (commit first). Edit: `workspace:SetAttribute("TestLock", "<what>")`.

## In Play
- Join: Client `require(game.ReplicatedStorage.Shared.Remotes).get("Party"):FireServer("Solo","LastStop")`, wait ~14 s,
  check `workspace:GetAttribute("GameState") == "Playing"`.
- Server: `player:SetAttribute("DevGod", true)`; clear zombies with a `_G.__noZ` loop; `/open` via Admin remote opens
  the map (bosses/zombies can't reach locked zones; don't call that "stuck").
- Spawns: `workspace:SetAttribute("DevSpawn", "Walker" | "Boss:Behemoth" ...)` (only while Playing).
- Hooks (client attrs): `DevAbility`, `DevShot`, `DevSlash`, `SkinPreview`; Admin remote `("give"|"skin"|"credits", arg)`.
- Shop gifts solo: in Edit set workspace `DevMockSave` + `DevAsPlayer` (a plain player: admins own everything, no SALE shows)
  + `DevGiftSelf` (the picker lists you); a GIFT then runs the real `Receipts.process` path (console `[Market] dev gift
  receipt ... PurchaseGranted`). Free reward again: server `player:SetAttribute("FreeDay", 0)`. Clear all three after.
- Menu UI: query the button's AbsolutePosition + AbsoluteSize/2 in the Client VM right before each click (user_mouse_input
  takes those coords; pages slide in). Faked Owned / Start* / Skin_ attrs set on the server are reset by it within
  seconds: fine for a one-off capture, not for flows. Shop deep links: `Menu.go("SHOP", { tab | item | bundle | claim })`.
- execute_luau is a separate VM: `require` gives a fresh module copy (requiring UI/Menu builds a SECOND Menu ScreenGui over the real one: captures go blank). Drive the live game through attrs/remotes/clicks.
  Server modules are fine for Damage.apply / Blast calls.

## Camera + captures
- execute_luau resets the camera to Fixed on return: set `CameraType = Custom` in `task.delay(0.5, ...)`.
- Clean shot: hide ScreenGuis, `BindToRenderStep("ShowCam", 2000, ...)` with a Scriptable CFrame, remove `Arms`
  from the camera, then screen_capture. Re-enabling ALL ScreenGuis shows hidden menus: only re-enable what you hid.
- Crop/zoom captures with PIL before judging small details.
- Captures to files (screens/, PR evidence): give each screen_capture a unique capture_id, then
  `python tools/studio/pull_capture.py <id> screens/<name>.jpg [...]` (reads the image out of the session transcript).
- Big execute_luau returns (a generated module, a dump) to a file without retyping:
  `python tools/studio/pull_return.py "<first line of the return>" <out file>` (e.g. tools/map/gunsmith_dump.luau).
- Bench / prompt counts in Play include the ProximityPrompt the service adds (+1 vs the Edit dump).

## Measuring (numbers, not vibes)
- Mouse input leaks into Play: bind `MouseDeltaSensitivity = 0` at Camera-5 before any camera/pitch measurement.
- Smoothness: per-frame position delta at `RenderPriority.Last`; report stalled frames / 120.
- Anything longer than ~60 s: `task.spawn` it on the server writing to `_G.__log`, read it with short calls
  (a long execute_luau times out and drops the connection).
- Zombie AI (stairs, crowds): paste `tools/review/crowd_test.luau` (Server; pick PRESET Blackwell | LastStop, add tests
  there; baselines in its comments) after Admin `god` + `open` + `nospawns`. What it does by hand: Admin `god` + `nospawns` right after joining (+ a server Health loop); take only spawned
  zombies in State "Chase" and unanchored (window ones mid-vault tween back), PivotTo them onto spots a raycast shows are
  reachable ground; log per zombie each 0.25 s: time to y > floor, longest still spell (> 5 from you), time under you.
  Edit attr `DevAI = true` adds zombie attrs `AI` (mover state) + `AIReloc` (relocate reasons); clear it after.
- Boss facing: server Heartbeat yaw rate in Anim "Move" while a client MoveTo loop runs you back and forth (WalkSpeed
  18) past him; spikes > 400 deg/s and MoveDirection > 60 deg off you are the numbers.
- Simulated keys are unreliable (weapon switch didn't register): prefer attrs and remotes.

## After
Stop Play, `TestLock` nil, Studio checkout back to `origin/main` after merging. Check `get_console_output` is clean
apart from the known lines (StudioAccessToApisNotAllowed / NoSave: Studio never saves data; DetailPlacer; 203785492).
