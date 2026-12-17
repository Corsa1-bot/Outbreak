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
   Code not arriving (grep the Edit Source)? The Studio's Rojo plugin may be disconnected: capture_plugin_gui
   `edit_user_RojoManagedPlugin.rbxm_Rojo 7.7.1`; read button AbsolutePosition under PluginGuiService["Rojo 7.7.1"]
   (Error...Buttons.Close, then NotConnectedPage.Buttons.Connect) and click it with user_mouse_input plugin_gui_id. Never restart rojo.
2. Point Studio's Rojo checkout at your branch: `git -C ../Outbreak-studio checkout -q --detach --force <branch>`
   (commit first). Edit: `workspace:SetAttribute("TestLock", "<what>")`.

## In Play
- Join: Client `require(game.ReplicatedStorage.Shared.Remotes).get("Party"):FireServer("Solo","LastStop")`, wait ~14 s,
  check `workspace:GetAttribute("GameState") == "Playing"`.
- Server: `player:SetAttribute("DevGod", true)`; clear zombies with a `_G.__noZ` loop; `/open` via Admin remote opens
  the map (bosses/zombies can't reach locked zones; don't call that "stuck").
- Spawns: `workspace:SetAttribute("DevSpawn", "Walker" | "Boss:Behemoth" ...)` (only while Playing).
- Hooks (client attrs): `DevAbility`, `DevShot`, `DevSlash`, `SkinPreview`; Admin remote `("give"|"skin"|"credits", arg)`.
- Blackwell progression (Services/Progress, workspace attrs, Studio only): `DevFuse = "spawn"` (new picks, FusesFound 0) |
  `"collect"` (player 1 picks up the next fuse, the real path) | `"reset"` (fuses gone, count 0, power off); `DevSeal = "open"`
  | `"reset"`. Read `FuseSpots`, `FusesFound`, `FusesNeed`, `SealOpen`; the power prompt Label (NEEDS FUSES n/3, ObjectText GENERATOR OFF), Buy_<door> Label
  (NEEDS POWER). Press things with `DevPrompt = "PowerSwitch"` / `"Buy_<door>"` / `"PromptAnchor"` (Vault Cell).
  Anchors not in the map yet: in Play, BEFORE joining (or then DevFuse spawn / DevSeal reset), put Parts in a Folder
  `workspace.DevAnchors` named like the hooks: `FuseSpot_<n>` (attr Zone), `SubLevelSeal` (Size = the opening, bottom on
  the floor), a door hook's name with attr `Kind = "power"`. Real R15 kill: NoSpawns off, `DevRound = 15`, Health 0 on
  the Boss, wait ~9 s (3.2 s death + 5.2 s opening, World/SealFX). Seal leak test: crowd_test PRESET `BlackwellSeal` (sealed 0/6, open > 0).
- Blackwell zombie types + items (skill dawn-zombie-type): `DevSpawn = "Straitjacket" | "Nurse" | "VentCrawler" | "Sleeper"`
  (vent / bed entrance), `DevWake = true`, `DevItem = "syringe" | "defib" | "file:<n>" | "files" | "spawn" | "drop"`,
  `DevLightsOut = "on" | "off" | "next"` (workspace attrs, Studio only). Join with `("Solo","Blackwell")`; beds sit in
  locked wards, so Admin `open` before a Sleeper (else it spawns standing). Clearing every other zombie wakes a Sleeper
  in 6 s (LastAlone). Defib (every map): hp 3 + a Walker pivoted next to you, with the round still running (a `_G.__noZ`
  clear loop ends the round and the round start stands you up before the 2.2 s defib: DefibAt never fires) (a command-bar `require(Survivors)` is its own copy:
  empty `playing`, every hurt ignored). Pose types for a capture with workspace `Frozen` + anchored roots.
- The MCP resets the camera to Scriptable after a join: FirstPerson kick roll then piles up (a 20 deg tilt is the
  tool, not the game); set `CurrentCamera.CFrame` level before a capture.
- Blackwell Warden's Key (Services/WardenKey, a checklist since 2026-12-13: no jig; state = ReplicatedStorage.WardenKey
  attrs Blade/Seal/Chip/Core "" | World | Have (+ <Piece>By), Stage parts | full, CutAt; log lines `[WardenKey]`). Whole
  flow in ONE Play, workspace attr `DevKey` (Studio only): `blade` (drops 8 studs in front of you, the boss-drop path) ->
  `take` (real pickup: the row ticks, toast + chime) -> `parts` (Blade/Seal/Chip dropped + taken) -> `core` + `take` =
  4/4 -> the cutscene + the REAL win 1.2 s later (results ESCAPED, lobby). `win` = all four granted at once. A part never
  re-drops (team-owned once picked up). Preview the door only: `cutscene` (the match goes on; `reset` puts the door back).
  HUD capture: client PlayerGui HUD ... Round.KeyTracker (rows named by piece). R20 retry: `DevRound = 20`, then Health 0
  on every player: the round restarts (log "it restarts"), unless workspace `Hardcore` = true.
  Captures: bind a client RenderStep at 3000 that sets a Scriptable camera from `_G` (the game camera re-asserts
  otherwise; unbind it before the cutscene, which binds at 2000). Win -> GameOver at ~+16.6 s, MatchWon true.
- Last Stop radio tower + the global choice (Services/RadioTower, Services/EndChoice; state ReplicatedStorage.RadioTower
  Coil/Battery/Valve/Card "" | World | Have | In, Stage parts | live; ReplicatedStorage.EndChoice Open/Escape/Endless/Result;
  logs `[RadioTower]` `[EndChoice]`). Workspace `DevTower` = `drop:1..4` -> `take` (x4) -> `power` (or DevFuse collect x3 +
  the lever) -> `install` (x4, the 4th goes live) -> the activation runs (World/RadioTower; DevFxFreeze = s holds it for stills) and the choice opens 5 s later (PlayerGui.EndChoice) -> `endless` |
  `escape` (win ~32 s later) | `reset`; `live` / `choice` skip steps. Any map: `DevChoice = "open" | "escape" | "endless"`.
- Last Stop boarding cutscene (World/EvacCutscene): `DevHeli = "ladder"`, then `DevCutscene = "play"` (boards you: the real flow,
  win at the end; boards EVERY match player: one shared climb) | `"preview"` (no boarding, repeatable) | `"viewer"` (preview
  as a non-climber watching another's climb: their glove HazardOrange, no skip; the solo stand-in for a 2-player test) | `"skip"`. Stills: client `DevCutHold = s` holds the timeline (particles run on),
  `DevCutT = s` seeks; `DevNoSafety = true` stops the 90 s nobody-boarded win while you capture; `DevArmTwist = deg` tunes the rung grip.
- Last Stop ARRIVAL cinematic (World/EvacArrival, all players): server `DevHeli = "here"` calls the heli and runs the whole
  arrival (14.6 s, frozen + invulnerable, horde at 12.9); `DevHeli = "call 9.3"` starts it 9.3 s in (the ladder drop shot).
  Logs `[EvacCut] arrival <shot>` lines with sound states. The climb then needs the arrival over (board() refuses before
  ArriveEnd - 0.3); `DevCutscene = "preview"` waits for it itself.
  Changed the fly-in Keys? Run `tools/review/heli_clearance.luau` in Edit (min gap to the map, >= 4). Fly-in still: client, pin EvacHeli T0 =
  now - s and LadderAt = nil each Heartbeat with `DevCutHold = s`; let it finish before a climb (its hand-back clears CamOverride).
- END GAME (settings red box, UI/EndGame -> Services/Match.endEarly): Client `Remotes.get("EndGame"):FireServer()` ends
  your run now (log `[Match] <name> ended the game at round N: +$X banked`); read player Money/RunMoney/RunRounds/RunEnded
  before/after (expected = Config/EndGame.terms on Points, RunGain, workspace Round, Cleared). The confirm box: open the
  settings (`Settings` ScreenGui) and click `Root...EndGame` by AbsolutePosition; its gui is PlayerGui.EndGame.
- Shop gifts solo: in Edit set workspace `DevMockSave` + `DevAsPlayer` (a plain player: admins own everything, no SALE shows)
  + `DevGiftSelf` (the picker lists you); a GIFT then runs the real `Receipts.process` path (console `[Market] dev gift
  receipt ... PurchaseGranted`). Free reward again: server `player:SetAttribute("FreeDay", 0)`. Clear all three after.
- Menu UI: query the button's AbsolutePosition + AbsoluteSize/2 in the Client VM right before each click (user_mouse_input
  takes those coords; pages slide in). Faked Owned / Start* / Skin_ attrs set on the server are reset by it within
  seconds: fine for a one-off capture, not for flows. Shop deep links: `Menu.go("SHOP", { tab | item | bundle | claim })`.
- Skill tree (Services/Skills, UI/Skills): Edit `DevMockSave` first. Learn/refund from the Client: `Remotes.get("Skills"):FireServer("learn", key)` (0.35 s apart, 0.2 s rate limit; replies on the same remote). Numbers come from attrs (`BaseWalkSpeed`, `AimSpeedMult`, `RecoilMult`, `ReloadMult`, `AbilityCharges`, Humanoid MaxHealth) and real hits: an anchored 5000 hp Walker 10 studs ahead + Client `DevShot = CFrame.lookAt(cam, UpperTorso)` (pistol torso 37.5 x DamageMult). Server-only stats (Upgrades.stat) can't be read from execute_luau (fresh module copy). Persistence: Server `DevRejoin = userId` (wipe the Skills attr first). Plain-player points: workspace `DevAsPlayer`. Adrenaline: watch attr AdrenalineOn (regen lifts a direct Health set back over 25% within 0.25 s).
- Paid REVIVE (Services/Revive, UI/ReviveOffer): die = server `Humanoid.Health = 0` (solo = the 7 s hold, workspace attr
  `ReviveHold`); co-op path with one player: server `player:SetAttribute("DefibPending", true)` counts as a standing teammate
  (down = no offer; `DownedUntil = now` bleeds out -> `ReviveOffer` 49, no hold). Paid receipt: workspace `DevRevive = "<userId>"`
  (prints PurchaseGranted / NotProcessedYet), the button path `"<userId> buy"`, SKIP = Client `Remotes.get("Revive"):FireServer("skip")`.
  Read `Revives`, `ReviveSkipped`; zombies near the spot: PivotTo them 4 studs round PlayerSpawn first (pushed to 16).
- Daily challenges (Services/Daily, Config/Daily): Edit `DevMockSave` first. Server `DevDailyDay = k` rolls day+k for everyone (Lune: Daily.pick(uid, day) to pick a day with the challenge you need), `DevDaily = "<userId> <slot 1-3> <n>"` sets progress through the real path (goal = +XP once + toast). Read attr `Daily` ("day;key:prog:done"); persistence = `DevRejoin = userId`. Kill/round hooks only move on real kills (DevShot) / round ends. Prove a hook: server `DevDailyProbe = true`, do the real action, read player attr `DailyProbe` (JSON tag -> count, e.g. `Kill.SHOTGUNS.Runner.wall`); `DevDailyKeys = "<userId> K1,K2,K3"` puts given challenges up (progress cleared).
- Join loader (ReplicatedFirst.Loader, src/first): Edit workspace `DevLoad = true` runs the game-server path (spawn area,
  map card) in a Studio Play, else the lobby path; read ReplicatedFirst attr `LoaderTimes` (JSON: loaded / map / textures
  s, assets, fetched, why = ready | skip | timeout | spawned) + the `[Loader]` line. Slow link: Edit
  `settings().Network.IncomingReplicationLag = 0.25` (set 0 after); Studio's asset cache makes repeat runs warm (the first
  run of a session is the cold number). Mid-load still: require a :Clone() of Loader.Screen in the Client, `Screen.new(map)`,
  parent to PlayerGui, `setStep(3, frac, "n / total")`, capture, destroy. Clear DevLoad after.
- Before trusting a Play, read the Client's `PlayerScripts.Client.UI.<Module>.Source` for your change: another agent's `sync_studio.sh` can reset Outbreak-studio under your TestLock (2026-12-14: a Play ran plain main).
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
- Zombie AI (stairs, crowds): paste `tools/review/crowd_test.luau` (Server; pick PRESET Blackwell | BlackwellNav | LastStop | LastStopConcession,
  add tests there; baselines in its comments; `own = true` tests use the game's spawn picker like a wave, read `watchdog N`;
  `RUNS = 3` for a fix's 3-run check). Crowds stalling by a prop: `tools/review/nav_scan.luau` names props the navmesh
  walks through (fix: a NavBody box in the map's build). Admin `open` only works fired from the Client. after Admin `god` + `open` + `nospawns`. What it does by hand: Admin `god` + `nospawns` right after joining (+ a server Health loop); take only spawned
  zombies in State "Chase" and unanchored (window ones mid-vault tween back), PivotTo them onto spots a raycast shows are
  reachable ground; log per zombie each 0.25 s: time to y > floor, longest still spell (> 5 from you), time under you.
  Edit attr `DevAI = true` adds zombie attrs `AI` (mover state) + `AIReloc` (relocate reasons); clear it after.
- Boss facing: server Heartbeat yaw rate in Anim "Move" while a client MoveTo loop runs you back and forth (WalkSpeed
  18) past him; spikes > 400 deg/s and MoveDirection > 60 deg off you are the numbers.
- Simulated keys are unreliable (weapon switch didn't register): prefer attrs and remotes.
- Close Scriptable-camera captures hide the character (LocalTransparencyModifier): set it 0 on every part each frame.

## Perch test (B1e: can a player reach a top that must stay out of reach?)
1. Edit CFG in tools/review/perch_jump.luau: centre + radius (vertex radius for polygons) + top, or `starts` for a
   straight edge (start points on the floor 1.3+ out, push direction). Take TestLock, start Play.
2. Run the file in one Client execute_luau call (it starts a loop: per angle 2.5 deg, push in, then slide sideways).
3. Hold Space with user_keyboard_input for the whole run (re-press if the hold ends first). Never `h.Jump` (does
   nothing) or ChangeState(Jumping) (rises ~6 anywhere: false perches).
4. Read ReplicatedStorage attrs: PerchDone, PerchMaxFeet, PerchMaxGroundFeet, PerchMinDist, PerchBest, PerchDump (last 24
   frames once feet pass the threshold), PerchTrials (per trial: start floor, max feet, height + name of the surface stood
   on; skipped starts say nofloor / inside). FAIL if max grounded >= top - 0.3 or a dump exists. Starts on a rail: give
   that start its own `y`. Real jumps rise ~4-6 and catch edges ~1.8 below the root: blocked tops need 10+ over the
   nearest standable surface (rails count).
5. A capture shows a surface you can't name (render-only shells don't answer Studio raycasts): cast the pixel's ray in
   Blender with tools/review/ray_px.py on the map's .blend; a corner that looks notched: tools/review/corner_trace.py.

## Safe spots + zombie pockets (offline, one scan per map: review feel F25)
Use for "zombies can't hit me here", "they get stuck here", any reach / perch / filler / seat-row change. No Play walk.
1. Edit, your TestLock: put `tools/review/safe_spots.luau` in a ModuleScript under workspace.CurrentCamera (Edit: local,
   not replicated; HttpService to localhost is refused, paste it), then `_G.safeCfg = { paths = true }` +
   `require(m:Clone())`; poll `_G.safeDone`, read `_G.safeOut` (~10-30 s). Read-only: map parts are cloned into a
   WorldModel (CanQuery on). `box = { lo, hi }` = one room; `keep = true` leaves `_G.safeState` (cols, pSeen, zSeen, par,
   wm) to query nodes. Patch `m.Source` in place after edits.
2. Before = no extras. After: ModuleScripts RowFill + PerchCaps (src/server/Zombie) in a camera Folder `ScanExtra`,
   `RowFill.build(Structure, ex)` + `PerchCaps.build(Structure, ex)`, then `extra = { ex.ZombieFill, ex.RuntimeCaps }`.
   The gunsmith bench cap is built in Play only: its "Body" TOP stays in an Edit scan.
3. Lines: `rule old/new: unhittable player nodes` (before/after), `SAFE TOP|POCKET|NOZOMBIEFLOOR n= rise= box={cx,y,cz,
   sx,sz} on <part> | via <climb chain>` (cap the stepping stone of the chain, or paste the box into PerchCaps.LIST),
   `STUCK n= box= by <models>` (kind "zombie" box). A POCKET under a low lift / a 2-node strip on open ground = artifact.
4. Jump = CFG.jump 6.2 (a real wall-side hop + edge catch): confirm a surprising climb once with perch_jump.luau.
5. One Play (Blackwell): Walker pivoted across Desk_s41 (player x -52.7, zombie -47.3, z 40.5) and player on its top:
   hits within 6 s; through CellDoor_s0 bars (player -104 / zombie -107.2, z -1.1): 0 hits. Console: no Reach errors.

## Zombie ways in + pathing (entry map, entry bench)
Use for any spawn / entry / Mover / map-collision change that moves where zombies come from or how they walk.
1. Map: paste `tools/review/entry_map.luau` (Edit, Server), pull with `python tools/studio/pull_return.py "-- ENTRYMAP" <dump>`,
   draw it: `python tools/review/entry_map.py <dump> <png>` (walkable grid per floor, spawns by kind, stations with their
   8-stud ring). A '#' block where the room is open = a phantom collider: check its CollisionFidelity (merged Box sets).
2. Numbers: Play, Client `Party("Solo", map)` then Admin `god` + `open` + `nospawns`; paste `tools/review/entry_bench.luau`
   (Server; SPOTS per map, N 24 + 48, 75 s each, ~15 min; GAP 0.15 s between spawns = stress, rerun a busy zone at 0.5 =
   a real solo wave before calling it a jam). Read `_G.__log` in short calls; `_G.benchStop = true` ends it.
   Per zone: arrive n/N, mean/median time-to-player, stuck/min (still > 4 s while not tearing + AIReloc words: leash /
   wedged / watchdog), Mover cost (MoverStats under DevAI: plans per zombie-second, ms/plan, steer ms/frame), and the
   median per spawn ("by entry") = which ways in are too far or jam.
3. Before/after on the same spots and N, table in the map's PATHING.md. Crowd jams in doors/stairs: crowd_test as above.

## Boss spawns + boss pathing (review feel F17)
1. Spawns: Server `_G.spawnLog(kind, n)`: kill bosses, `DevSpawn = "Boss:<Kind>"`, wait for the model, log its feet,
   attr `SpawnedAt` (the way in it used), which zone box holds the feet (else OUTSIDE), map parts in a 4x7x4 box at his
   feet via GetPartsInPart (never GetPartBoundsInBox: mesh walls' bounding boxes cover whole rooms) and the player distance.
   Repeat with the player teleported (and anchored) into 3-4 zones after Admin `open`.
2. Pathing: per zone, spawn, set his root to one fixed far start, sample every 0.25 s for 60 s: arrived (< 13 studs,
   same floor), attr `Relocs` / `RelocWhy` (stalled / watchdog), seconds standing in Move, throws/abilities started.
   Basement zones: workspace `DevSeal = "open"` for Sub-Level B.
3. Gated zone reach: `PathfindingService:CreatePath({AgentRadius=1.8, AgentHeight=7})` from the Via zone into the gated one,
   shut (expect NoPath) then open (expect Success); a NoPath while open = a lid: ray down the opening, list every
   colliding hit (a Box-fidelity trim lidded Sub-Level B). Then walk 4 zombies (DevSpawn, attr Keep, PivotTo the top)
   and the boss down; arrival for a boss = same floor by root Y minus its hip height, not the player's Y.

## After
Stop Play, `TestLock` nil, Studio checkout back to `origin/main` after merging. Check `get_console_output` is clean
apart from the known lines (StudioAccessToApisNotAllowed / NoSave: Studio never saves data; DetailPlacer; 203785492).
