---
name: dawn-lab-test
description: Test Map 3 THE LAB's objective chain in Studio (coolant cells, backup power, terminals + uploads, the rod + core defence, full power, the Observatory, the keycard, the r25 breakout, the lift vote, the ride + win, containment / heartbeat / breaches) with your OWN rojo-built place file, a stub hooks rig when the map isn't there, DevLab jumps and one numbers run. Use for any Services/Lab*, Config/Lab, World/Lab* or LabCore change.
---

First: `vault/lessons.md` (core) + your row of its routing table. General Play traps: skill `dawn-studio-test`, `vault/studio-mcp.md`.

# Map 3 chain test (one Play, one numbers run, no review loops)

## Place
1. Never the user's Map 2 / DAWN windows, never `Outbreak-lab/Lab.rbxl` (the map builder's file). Build your own:
   `~/.tools/bin/rojo.exe build default.project.json -o C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab-<you>.rbxl` from a
   checkout that has your branch (+ the map branch if its geometry is wanted), then open it:
   `Start-Process "<RobloxStudioBeta.exe path from Get-Process>" -ArgumentList '"<file>"'`, wait ~40 s, `list_roblox_studios`.
2. No real map in it? Edit: paste `tools/tests/lab_stub_rig.luau` (flat 3x3 zones, every LabHooks Kind, unique hook
   names, sets DevMockSave). Real map: check `[LabHooks] <Kind> n, ...` in the console after Play starts.
3. An unpublished file has no DataStore: workspace `DevMockSave = true` (PlayerData); Settings falls back to defaults.
4. Edit: workspace `TestLock = "map3-systems"` (or your task); clear it after Stop.

## Run (Server execute_luau unless said)
- Join (Client): `Remotes.get("Party"):FireServer("Solo","LastStop")` (Studio plays the open place), wait 16 s.
- Server: `DevGod` on player 1, `NoSpawns = true`, `DevLabFast = 0.1` (uploads 3.5 s, defence 4.5 s, lower 0.8 s).
- Real presses: workspace `DevPrompt = "<hook or item name>"` (`Cell1..3`, `CoolantRig`, `PowerSwitch`, `Code`,
  `T1..T3` (the terminal hooks; the stub names them `Terminal_T1`), `Rod`, `RodLoad` (the real map's crane; `RodSlot` /
  `RodCrane` do nothing there), `Keycard`, `LiftDoor`). On the real map (Lab.rbxl, 2026-12-18 run) the giant is
  `workspace.SubjectZero` (not a zombie: no BossKind), the breakout fires when restraints reach 0, and `DevLab kill` leaves
  the model standing in the column. Uploads + the defence need player 1 within Radius: move
  the root there (walking away must pause T<n>).
- Bosses: `NoSpawns = nil` (with NoSpawns on, no boss spawns at all), `DevRound = 5 | 10 | 15 | 20 | 25`, find the model
  with attr `BossKind` in workspace.Zombies, check its spot (TankBig / ObsStair: 8 studs out; the Chief: Rod Bay shutter
  rolls UP (Story_RodBayDoor.Leaf.Shutter pivot -38 -> -23), he stands 4.6 out facing +Z into the room, shutter back down
  ~5 s later), Health 0, wait 5 s.
- Story doors (RodBayDoor, ObsStair): state `Door_<hook>` = sealed | ready | open in ReplicatedStorage.Lab. Press the panel:
  `DevPrompt = "DoorPanel_<hook>"` (sealed = a SEALED toast; ready = opens: Seal CanCollide off, lamp green, radio
  RodOpen/ObsOpen). The boss death makes it ready (amber lamp, Goal `...,hook:<hook>`); `DevLab rod|obs` opens it directly.
- Client errors after r25: LogService MessageError count in the Client must stay 0 (map3: a LabCore update error every
  frame after the reveal = no boss bar, frozen giant). Radio: `[RadioQ] start Lab<key>` lines; clips load (IsLoaded). Director phase 3: set the
  model's `Phase = 3` (LabPower "cut", RESTRAINTS -1).
- NoSpawns holds a round open forever (toSpawn never drains): to reach a round break (the r25 lift vote) turn it off
  and kill zombies in a 0.3 s loop. Vote: `DevChoice = "escape"`; board: put player 1 on LiftPlatform.
- Shortcuts instead of the real path: workspace `DevLab` = `cells | power | code | hack:T1 | hack:all | upload:T1 | rod |
  load | fullpower | obs | keycard | cut | breach[:zone] | giant | kill | lift | board | ride | r:<n> | state | reset`
  (each runs the steps before it). `state` prints `[Lab] STATE ...` (every attr).
- The ride alone (Client): `DevLabRide = "play"` (local, no win); sample camera Y + the LabEnding gui at 0.5 / 6 / 12 /
  14.5 / 17.5 s; it hands back at ~22 s (CamOverride nil; the camera reads Scriptable after: the MCP's reset).
- Buy doors: `workspace:SetAttribute("DevPrompt", "Buy_<door>")` (a workspace ATTRIBUTE, not a child; the prompt's parent,
  e.g. `Buy_Door_Power`; the bare door name does nothing), result in `workspace:GetAttribute("DevPromptResult")`. One door
  per call, wait for the result before the next; Door_Server needs backup power on first (Lab.ServerZone). The door currency is the player's `Points` attribute (not Money): set it in the SAME call as the buy. Walk tests: raycast down for a floor at each start point first (a start in the air or inside a prop reads as a pass). Light-clip scans: count only lamps whose parts have Transparency < 1 (the 0.4 light holders are invisible). Vault Cell lift (map3 rework): `DevLabLift = "down" | "up"`; stand on `Structure.VaultLiftCar`
  (rider dy constant, cable foot = car crosshead, floor .3 over the pit). Lab.rbxl has StreamingEnabled off (no
  RequestStreamAroundAsync). Door lamps: `LabDoorLamp` tag, green when bought.
- Offline first: `lune run tools/tests/lab_config.luau` (round table: containment / restraints / bpm / PA).

## Numbers to log (2026-12-18 stub run, DevLabFast 0.1)
cells 3/3 -> switch -> backup 0.3 s | NightGuard r5 -> Code | uploads 3/3 (pushes +8 at 0 / 50 %) -> zone 8 | Chief r10
at the Rod Bay -> Rod -> zone 6 -> lower + defence 4.7 s -> full (containment 90, Power true, PerkSpot Powered) |
Overgrown r15 from TankBig -> zone 7 | Director r20 (restraints 5, P3 -> 4, cut) -> Keycard | r25 SubjectZero stand-in
(round holds while it lives) -> LiftPower -> keycard -> zone 9 -> vote at the break -> escape -> ride 1 s after boarding
-> GameOver MatchWon 22.3 s later.
