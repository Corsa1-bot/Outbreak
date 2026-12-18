# Lessons: Studio, MCP, testing, uploads

## Driving Studio
- Simulated keys (user_keyboard_input) don't reliably reach a running game: every ability / swing / prompt gets a Studio-only Dev hook (DevAbility, DevSwing, DevSlash, DevShot, DevPrompt = "<window name>", DevBunker) and is tested through it. A prompt with no hook can't be tested (window repair: PromptShown never fired).
- execute_luau `require` is a fresh module copy (Upgrades.stat() reads Defaults): test effects through real paths (Dev hooks, remotes, attrs like MaxHealth / AimSpeedMult). Edit-mode execute_luau caches a module's first require: after a Rojo sync require a :Clone() (and what it requires) or you test old code. Client side it's worse: requiring a UI module (UI/Menu) builds a SECOND ScreenGui over the real one (2026-12-15 blank capture): drive menus by clicks (user_mouse_input instance_path) only.
- Flip a live client setting: FireServer SaveSettings { Id = v }, then FireServer Settings; the server reply reaches the live module (Net.on).
- DevShot starts at the player's head, not the camera (a Scriptable test camera fails the server's origin check).
- Never PivotTo the player into furniture in a solo test (the fling kills them and ends the match): walk in with Humanoid:MoveTo from open floor.
- Fake a death in solo: SecondWindPending = true (keeps the match alive) + Health 0 + DevRound. A bare Downed = true on the only player ends the match (team down).
- A new map's systems before its geometry exists: rojo-build your OWN place file, paste a stub hooks rig, DevMockSave (no DataStore in an unpublished file), unique hook names for DevPrompt (it presses the first name match). Map 3: skill dawn-lab-test.
- Boss / zombie "stuck" tests: locked zones are unreachable by design; /open the map first.
- "Got there" crowd counts check a box, not a bare y: a zombie falling out of the world passes y -30 too (Blackwell seal read 1/6, really 0/12).
- EditableMesh works only in Edit (a Play server refuses it unless enabled in the experience's Security settings): compare collision vs render mesh in Edit.
- Test logs: a StringValue under PlayerGui is wiped on respawn; keep probe logs in ReplicatedStorage. Runs > ~60 s: task.spawn on the server writing _G.__log, read with short calls.

## Measuring
- Camera numbers: mouse input leaks in; bind MouseDeltaSensitivity = 0 at Camera-5 first. Probe at RenderPriority.Last.
- Script cost: ScriptProfilerService from a Client execute_luau (ClientStart(player, hz) / ClientStop / ClientRequestData + OnNewData, DeserializeJSON -> Categories / Nodes / Functions, TotalDuration in SECONDS). Studio caps Play at 60 fps, so frame dt hides cost: compare script ms/frame, PhysicsStepTimeMs, part counts.
- Stats.RenderCPU/GPUFrameTime barely move at the 60 fps cap: judge perf changes by what they remove (shadowed lights, shadow casters, bloom, emitters), not Studio frame ms.
- Fake ping: settings().Network.IncomingReplicationLag = 0.15-0.3 for anything client-predicted; set it back to 0.
- AlwaysOnTop BillboardGuis render NOTHING in Studio Play captures (AlwaysOnTop = false shows): world-anchored UI is judged in Play, not captures.
- Studio never saves data (StudioAccessToApisNotAllowed -> NoSave): "unlocks aren't permanent" in Studio is that. Save tests: workspace DevMockSave = true (+ DevAsPlayer = true for a plain player) set in Edit BEFORE Play; hooks DevRejoin / DevLockTest / DevReceipt / DevDump; offline `lune run tools/tests/save_core.luau`. Clear both attrs after; never save_place with them on.
- Battle pass / progress UI: test at tier > 0 (/passxp, /money).
- Sampling where an effect sits on screen: bind at RenderPriority.First (RenderStepped fires AFTER every BindToRenderStep, so it reads next-frame positions).

## Uploads + Open Cloud
- Open Cloud uploads need the file's folder approved in Assistant Settings -> MCP Permissions, per folder (a worktree's tools/vo/out was refused). Ship with Id = 0 and hand the user the path.
- upload_image 2 at a time (a 10-image batch timed out and dropped the Studio connection).
- Game title = the root place's displayName (PATCH universes/{u}/places/{p}?updateMask=displayName); the universe displayName PATCH is ignored.
- Test jumps: tools/review/perch_jump.luau (real Space held via user_keyboard_input, client MoveTo loop, max feet / max grounded feet / min distance in ReplicatedStorage attrs, starts 1.3+ outside any collider); never h.Jump (does nothing) or ChangeState(Jumping). A real jump beside a wall rises ~6 and the Humanoid catches edges ~1.8 below its root: blocked tops need 8+ over the nearest standable surface. Close Scriptable-camera captures hide the character (LocalTransparencyModifier): force 0 each frame.
- `fireproximityprompt` isn't available in execute_luau: press a prompt with workspace attr `DevPrompt` = the prompt's parent name (PowerSwitch, PromptSpot, Buy_<door>).
- `require(Unlocks)` from execute_luau gives a nil Structure (`Unlocks:65 attempt to index nil with 'Structure'`): a test artifact, not a game bug. Read zone state from the game (spawn attrs, `Open` on zone models) instead.
- Crowd tests: a start point inside a sealed mesh hollow (Blackwell: under the grand-stair landing, x -22..11 z 26..30) traps the crowd and reads as watchdog relocations; check headroom/walls round a start first. Test real waves with crowd_test `own = true` (the game's spawn picker), not only placed crowds.
- `git fetch` before comparing a build to origin/main (a stale ref A/B-tests against an old main).
- Admin `open` (and other Admin remotes) fire from the CLIENT DM; from the server or the chat they silently leave zones 2+ shut, and a crowd placed in a shut zone has no path (NoPath reads as stuck).
- Stuck checks count stalls only > 6 studs from the player: god-mode crowds stand still at the player (crowd_test does this).
- 2026-12-12 (user: "we only want 1 or 2 quick checks so we arent wasting time"): one sync + one rebuild, ONE Play per map covering the whole flow + one capture; no repeat diffs/re-plays, at most one reviewer pass.
- Server LogService history keeps 512 lines: Mover "Network Ownership" spam from anchored test zombies pushes the rest out in seconds; read the server log before anchoring targets. execute_luau requires give a fresh module copy (Services state isn't shared): prove event hooks with real kills/rounds.
- 2026-12-14: a new Rojo root (default.project.json, e.g. ReplicatedFirst) syncs only after the lead restarts rojo. Test it meanwhile by cloning a synced copy in Edit into its place (tag it TempTest, delete after, never save). Never route a temp folder-as-script (dir + init.client.luau) through Outbreak-studio: rojo was found dead right after a checkout removed one (src/shared/LoaderTemp), leaving both Studios on branch code. Loader numbers: Edit workspace DevLoad = true runs the game-server path in Studio; read ReplicatedFirst attr LoaderTimes.
- Rojo 7.7.1 crashes (change_processor unwrap, file not found) whenever a sync DELETES files under it (sync_studio's checkout of bare main drops the branch's new files; removing a folder did it too). Adding/changing files is safe: when the branch contains origin/main, move Outbreak-studio with `git checkout --detach origin/<branch>`; batch deletes into the last sync. After a crash restart rojo; the user clicks Connect in Studio (don't click it for them).
- After a Rojo sync the FIRST Play once ran the old server scripts (Edit showed the new Source; Play's copy was main's): check `#Source` (or a marker) in the Server context before testing, and restart Play if it's stale.
- An unpublished own place stops Main at the first DataStore (Settings) even with DevMockSave: boot the service under test from a place-only Script. Fast source sync without Rojo: `python -m http.server` in the worktree + `HttpService:GetAsync("http://localhost:<port>/<path>")` into `.Source` in Edit (127.0.0.1 is refused), then restart Play. execute_luau's `require` is a separate module copy: connect to the live service's events via attrs, not from there.
- 2026-12-18 Play captures: once the player is downed/match-over the client camera goes Scriptable and screen_capture's camera_position is ignored (shots come from the sky): bind a RenderStep at Last+50 that sets CurrentCamera.CFrame to _G.capCF and move _G.capCF per shot; hide the viewmodel (Camera.Arms parts Transparency 1) and ScreenGuis in a loop. A prop whose bounding box includes a swung part (open rack door) gets its CLOSED body's box as collider.
- 2026-12-18 A new cloud place has StreamingEnabled on: the Lab (built + MapCull tested unstreamed) crashed MapCull on empty models; set it off when moving a local map in, and MapCull.add now returns nil for an empty/not-streamed model (skill dawn-build/labplace.md 10).
