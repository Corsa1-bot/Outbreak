---
name: dawn-load-test
description: Measure and test DAWN loading in Studio - seconds to the lobby menu (MenuReady), ClientBooted and LoaderDone, the map-join path (DevLoad = a game server - GETTING READY, the home menu never shown), the SKIP button, and fog / tracer FX checks - in your OWN place file built from a map file + your branch's code. Use for any change to src/first (Loader, Screen), Main.client boot order, Menu / Play Flow first frames, Preload, MenuScene, or when the user says loading is slow, the menu flashes or skip is dead.
---

First: `vault/lessons.md` (core) + rows ui / studio. General Play traps: skill `dawn-studio-test`.

# Load test (one numbers run per path, no review loops)

## 1. Own place (never Blackwell / DAWN / Map3Lab Studios: read-only there)
- `rojo build -o <scratch>/code.rbxl` in your worktree, then
  `lune run tools/load/place.luau <map.rbxl> <scratch>/code.rbxl <out.rbxl>` (swaps Loader, Shared, Server, Client into the map file).
- Map files: `Outbreak-lab/Lab.rbxl` (The Lab). The Last Stop / Blackwell maps only live in the cloud places, and those have no HTTP out: they can't be copied into an own place. Say so; don't Play there.
- In Edit once: bake `ReplicatedStorage.Models` (the place file has none: `require(Server...BuildModels).bake()` or Others waits ~5 s on it and skews every number), `workspace DevMockSave = true`, save.
- Set workspace `TestLock = "LOAD"` before Play; clear it, save, close the place at the end.

## 2. Source sync without Rojo
- `python -m http.server 34996` in the worktree (background). In Edit define `_G.syncSrc({ [path] = scriptInstance })` = `HttpService:GetAsync("http://localhost:34996/"..path)` into `.Source` (localhost, not 127.0.0.1). A NEW module: create the ModuleScript first, destroy same-named siblings.
- HTTP works only in Edit / Server, not from the Client datamodel. Stop Play, sync, start Play.

## 3. The two paths
- Lobby: workspace `DevLoad` unset -> ServerMode Studio = lobby path.
- Map join: `workspace DevLoad = true` -> game-server path (LoadFocus, need/rest lists, waits for ClientBooted, Arrival page). A real teleport (TeleportGui hand-off, ServerMode "Game") can't run in Studio: report it as untested.

## 4. Numbers
- A temporary `ReplicatedFirst.LoadProbe` LocalScript (never commit) that every 0.1 s logs `t load=<Loading gui?> menu=<Menu.Enabled> vis=<visible pages under Menu.Root>` into RF attr `ProbeLog` once the loader is gone. Home visible on a map join = fail.
- Read RF attrs after Play: `BootTimes` (Main marks: main, settings, look, menuUi, flow, menu, match, map, booted - s since RF LoaderT0) and `LoaderTimes` (loaded, map, need, fetched, assets, textures, booted, mode, why = ready / skip / timeout / spawned).
- Studio's first 2-3 frames take 0.7-1.4 s each: frame-bound marks (menu waits for MenuSceneWorld) carry that; compare against the before run on origin/main in the same place (`git worktree add <scratch>/before origin/main`, same probe).

## 5. SKIP
- Hold the loader in a TEMP Loader edit (`SKIP_AT = 1` + a 12 s hold loop before the fetch) - restore from source after.
- Click with `user_mouse_input` `moveTo instance_path "LocalPlayer.PlayerGui.Loading.Root.Skip"` + `mouseButtonClick` once it is Visible (x/y and VirtualInputManager don't reach it). Expect `LoaderTimes.why == "skip"`.

## 6. FX checks in the same place
- Fog: join a match (`Remotes.get("Party"):FireServer("Solo","LastStop")`), server: DevGod, NoSpawns, anchor the root; list `FogFit` / `FogK` attrs on every fog holder (ok / shrunk / off counts); `FogFit.last` holds the last fit's grid (env, clear, floor) and `FogFit.probe(x, z, r, y0, y1)` lists the parts the index sees - call both from YOUR require copy (execute_luau's require is a separate module instance: refit a test part there).
- Tracer: `LocalPlayer DevShot = CFrame` fires one real shot; a RenderStepped probe counts frames with a 0.035 Neon part under the camera and clones the first into the camera for a still.
- Captures go to the main checkout's `screens/load/` (untracked).
