# Lane contract (both lanes code against this; change it only with a TASKS.md note)

## Ownership
- Lane A (server + world + models): `src/server/**`, `src/shared/Config/{Zombies,Rounds,Points,Levels}.luau`, `src/shared/Remotes.luau`. Studio: Workspace.Map, Workspace.Zombies, ServerStorage, ReplicatedStorage.Models (all Claude Design / Blender imports: Zombies, Weapons, Arms).
- Lane B (client): `src/client/**`, `src/shared/Config/Weapons.luau`, `src/shared/Modules/Spring.luau` etc. Studio: nothing in Workspace; UI is built in code (frames) from `src/client/UI`.
- Lane A builds ALL 3D (it has the browser for Claude Design + computer use for Import 3D). Lane B uses placeholder parts until `ReplicatedStorage.Models` has the real thing, then swaps by name.

## Game flow
- Join → menu (B). PLAY → mode → map → `Party` remote → `Launch` teleports the squad to a reserved server (Studio: `Match.join` in the same server) → rounds start. See "Play flow" below.
- Character: first person (B locks camera). Server gives no Tools; weapons are attributes + viewmodel.

## Remotes (`ReplicatedStorage.Remotes`, created by A in `src/shared/Remotes.luau`: `Remotes.get(name)`)
| Name | Dir | Args |
|---|---|---|
| Party | C→S | action, arg: Solo(mapId), Create(mode), Join(code), Leave, Ready(bool), Picking(bool), Start(mapId), Kick(userId), Invite(userId), Follow(jobId) |
| PartyEvent | S→C | {kind = State {party = {code, mode, max, hostId, status, members = {userId, name, ready}} or nil} / Go / Teleporting {text} / TeleportFailed {text} / Error {text} / Info {text} / Invite {code, mode, from, fromId}} |
| Fire | C→S | weaponId, origin: Vector3, dir: Vector3, hit: Instance?, hitPos: Vector3? (one call per bullet) |
| Knife | C→S | hit: Instance?, hitPos: Vector3? |
| Reload | C→S | weaponId |
| Equip | C→S | slot (1 pistol, 2 empty, 3 knife) |
| HitConfirm | S→C | {kind = "hit"/"kill"/"head"/"knife", points, pos} |
| Gore | S→All | {zombie: Model, part: BasePart, pos, normal, limb: string?, severed: bool} |
| PlayerHurt | S→C | {damage, from: Vector3} |

## Attributes (server writes, client reads)
- Workspace: `GameState` ("Lobby"/"Playing"/"GameOver"), `Round`, `ZombiesLeft`.
- Player: `Points` (in-match), `Money` (saved), `Level`, `Kills`, `KillsGoal` (top-right bar = Kills/KillsGoal for this Level), `Weapon` ("Pistol"/"Knife"), `Mag`, `Reserve`, `Reloading` (bool).
- Zombie Model (in Workspace.Zombies): `Type`, `MaxHealth`; Humanoid health; R15 part names; attr `Crawler` when legs gone.

## Models contract (ReplicatedStorage.Models, built by A)
- `Zombies/<Walker|Runner|Brute>`: R15 part names + Motor6Ds (so default R15 anims + limb detach work), HumanoidRootPart.
- `Weapons/<Pistol|Knife>`: Model with PrimaryPart `Handle`, attachments `Grip`, `Muzzle` (pistol), `Mag` part (pistol), `Slide` part (pistol), `Tip` (knife).
- `Arms`: Model with `LeftArm`, `RightArm` (upper+lower+hand meshes or one mesh each), `Root` part, attachments `RightGrip`, `LeftGrip`.
- Viewmodel animation is procedural in code (springs + CFrame keyframes) by B: idle sway, walk bob, fire kick, slide back, reload (mag out/in), knife slash. No uploaded anims needed for first person.
- Zombie anims (walk, run, crawl, attack, window-climb) by A: built with the `_AnimBuild` approach or procedural Motor6D in a server/client anim module.

## Numbers (BO1/BO2 style, tunable in Config)
- See `vault/game.md` Numbers.

## Notes (2026-11-20, Lane A)
- `src/shared/Config.luau` moved to `Config/init.luau` (still holds `Version`) so `Config/<Name>.luau` children work. Require children directly: `require(Shared.Config.Rounds)`.
- Server reads `Config/Weapons.luau` (Lane B) if present: `Pistol = {Damage, Mag, Reserve, RPM or Rate (shots/s), Reload, ReloadEmpty, Range}`, `Knife = {Damage, Range, Cooldown}`. Missing fields fall back to game.md numbers.
- `Remotes.get(name)` returns a RemoteEvent; on the client it waits for the server to create it.

## Notes (2026-11-20, Lane B)
- Viewmodel axes: weapon `Grip` attachment = where the right hand holds; gun barrel along the Grip's -Z, up +Y. `Muzzle` -Z points out of the barrel. Arms rest pose = two-handed pistol hold, `RightGrip` in the right hand. B re-rigs imported models itself (old joints removed), so any part layout works.
- Client sets `Weapon`/`Mag`/`Reserve` locally as prediction; server stays the authority. Knife remote is fired on every swing (hit may be nil).

- (round 2) Window model attrs: `Planks` (current), `MaxPlanks`. Repair prompt = `Window.Repair.ProximityPrompt`, `Style = Custom`, ActionText "Repair", HoldDuration = `Config.Windows.RepairTime` (0.35 s); after it triggers the server keeps repairing one plank per RepairTime until the hold ends (`InputHoldEnd`) or you walk away.
- (round 2) Gore payload adds `progress` (0..1+, limb damage / limb HP) on non-sever hits so FX can scale blood with it. Limb HP = `Config.Zombies.LimbHealth` × type `LimbMult`; head only comes off on a kill.
- (round 2) `ReplicatedStorage.Models.Zombies.Walker` is a Folder of variants (Walker1/2/3); Runner and Brute stay Models.

## Round 3 additions (2026-11-20, lead)
- Barricades: every plank is tagged `Barricade` (CollectionService). Client AND server bullet raycasts exclude `CollectionService:GetTagged("Barricade")`, so bullets pass planks and hit zombies behind them or climbing through. Zombie hitboxes stay hittable during the vault.
- Round-end flow (server drives, client shows), per player:
  1. `RoundEvent` S→All `{kind="Survived", round}` → "ROUND N SURVIVED" (~2 s).
  2. `UpgradeOffer` S→C `{options = {{id, name, rarity, category, tier, maxTier, desc, icon}, x3}, timeout = 15}` → "CHOOSE AN UPGRADE" with 3 cards + countdown. `UpgradePick` C→S `id`. Timeout = server picks a random one.
  3. `UpgradeChosen` S→C `{id, name, tier}` → "UPGRADE <NAME>" banner (~2 s).
  4. `RoundEvent` S→All `{kind="Start", round, zombies}` → "N ZOMBIES / ROUND N" (~2.5 s), then spawning starts.
- Upgrades: `src/shared/Config/Upgrades.luau` (Lane A). Server applies effects and writes final multipliers to player attrs the client reads: `ReloadMult`, `FireRateMult`, `SpreadMult`, `RecoilMult`, `AimSpeedMult`, `MoveSpeedMult`, `KnifeRangeMult`, `Sight` (string, "" = iron sights). Server-only stats (damage, limb break, points…) stay server side. Player attr `Upgrades` = JSON `{id = tier}`.
- Repair points popup: `RepairPoints` S→C `{pos: Vector3, points}` per plank repaired → client floats "+20" from that spot. Repair = 20 points per plank.
- Arms model: `WatchFace` part on the left wrist (flat, face pointing out of the wrist along its +Y) — Lane B adds a SurfaceGui showing local time. `RightFist` = simple low-detail closed fist under Arms (Transparency 1 by default); Lane B shows it and hides the detailed right hand while the knife is equipped.
- (round 3, Lane A) Upgrade attr meaning: each `*Mult` multiplies the base value of the same thing: `ReloadMult` × reload time (0.85 = faster), `FireRateMult` × shots/s, `SpreadMult` × spread, `RecoilMult` × kick/climb, `AimSpeedMult` × ADS speed, `KnifeRangeMult` × knife range/lunge, `MoveSpeedMult` (server already sets Humanoid.WalkSpeed = 16 × it; don't override). `Sight` = "" / "Reflex" / "Holo". Defaults are 1 / "" and are set on PLAY.
- (round 3, Lane A) `HitConfirm` now also has `normal`, `part`, `zombie`. Gore keeps `part`, `pos`, `normal`, `progress`. Server adds up to 4 dark wound patches per hit body part (torso + head included).
- (round 3, Lane A) Card fields: `icon` = category name (Weapon/Sight/Melee/Gore/Economy/Survival), `desc` = per-tier effect text, `tier` = the tier you'd get.
- (round 3, Lane B) Client sets local player attr `Choosing` while the upgrade cards are open (blocks firing). Sight zoom: "" 1.25x, Reflex 1.35x, Holo 1.5x, or a number before "x".


## Map 1 additions (2026-11-20, lead)
- Design: `vault/map.md`. Studio: `Workspace.Map.Level1.Structure` = Lane A (shell, zones, doors, debris, windows, spawns, power switch logic). `Workspace.Map.Level1.Props` + `Lighting` service + client ambience = Lane B. The old StarterRoom is replaced by Level1 (Lane A).
- Claude Design: Lane A drives the browser for BOTH kits. Lane B writes `assets/design/MapProps/brief.md`; Lane A runs it in a separate Claude Design project "Outbreak Map 1 Props" and commits the export to `assets/design/MapProps/` with a TASKS.md line.
- Buyables: doors/debris/box/perk/power use ProximityPrompt `Style = Custom` with attrs `Kind` ("Door"/"Debris"/"Box"/"Perk"/"Power"), `Cost` (number, 0 = free), `Label` ("OPEN DOOR"/"CLEAR DEBRIS"/...). Server checks Points and opens.
- Zones: each zone Model has attr `Zone` (1-4) and `Open` (bool); zombie spawns only in open zones + their road/treeline edges.
- Power: Workspace attr `Power` (bool). Lane B's lighting reacts (emergency red → full lights + neon).
- (Map 1, Lane B) World tags the client reacts to (CollectionService): `PowerLight` (Light or part holding lights: on only with Workspace Power), `EmergencyLight` (on only before power), `PowerNeon` (part is Neon only with power), `Flicker` (fixture stutters, near camera only), `Hum` (part/attachment + attr `Sound` = FluorescentHum/FridgeHum/NeonBuzz, looped near camera), `FogPatch` (part = volume for drifting ground fog). Lane A can tag structure lights the same way.
- (Map 1, Lane B) Buy prompt attrs are read from the ProximityPrompt, else its parent, else the grandparent. Box shows Label + Cost (red + "NOT ENOUGH POINTS" while Points < Cost), else ObjectText on line 2.

## Round 4 additions (2026-11-20, Lane A = lead for this round)
- Downed (server = Lane A): a survivor's killing blow puts them DOWN instead. Player attrs: `Downed` (bool), `DownedUntil` (number, `workspace:GetServerTimeNow()` when they bleed out; window = `Config.Survival.BleedOut` = 45 s), `BeingRevived` (bool). While downed: Humanoid stays alive at 1 HP, zombies ignore them and deal no damage, Weapon is forced to "Pistol" (server rejects Knife/Equip 3), firing + reloading still allowed. Client (Lane B): "YOU'RE DOWN" panel with the seconds left + bar, camera low, slow crawl (WalkSpeed = BaseWalkSpeed × 0.25), pistol only.
- Revive: a ProximityPrompt on the downed character's HumanoidRootPart, `Style = Custom`, attrs `Kind = "Revive"`, `Label = "REVIVE"`, `Cost = 0`, HoldDuration `Config.Survival.ReviveTime` (4 s). Lane B hides this prompt for the downed player themself (prompt's character == LocalPlayer.Character). Success = back up at 50% health. Bleed-out = death (respawn next round, as now).
- Everyone down or dead → after `Config.Survival.SoloDelay` (2 s) the server sets GameState "GameOver". Client goes straight to the home screen on GameOver (no extra wait).
- Upgrade rarities are now 5 tiers, rank 1-5: Common (grey #9A9A9A), Uncommon (green #4CAF50), Rare (blue #3D8BFF), Epic (purple #A64DFF), Legendary (gold #FFB52E). `UpgradeOffer` cards add `rarityRank` (1-5). Client shows each slot spinning "?" first, then lands with VFX; rarity name on top ("RARE") + a gradient in its colour. Mouse is unlocked while choosing.
- Movement: the server sets `Humanoid.WalkSpeed` only at spawn and writes player attr `BaseWalkSpeed` (16 × MoveSpeedMult, updated on upgrades). After spawn the CLIENT owns WalkSpeed: sprint (LeftShift) × 1.45, crouch (C / LeftCtrl) × 0.55, downed × 0.25. Server sets `UseJumpPower = false`, `JumpHeight = 4` (was 7.2). Lane B: sprint/crouch/jump viewmodel anims, jump + air shots get extra spread. Tuning lives in `Config/Movement.luau` (Lane B).
- Zombie heads: the invisible Head hitbox is 25% bigger than the head model, and server hits within 0.5 studs above the neck line count as head.


## Play flow (2026-11-21, play-flow session)
- One place. Public servers = LOBBY (menu only, no round). Workspace attr `ServerMode` = "Lobby" / "Game" / "Studio". A reserved server (`PrivateServerId ~= ""`, `PrivateServerOwnerId == 0`) = GAME: TeleportData `{mode, map, partyIds}`; round starts when every partyId is in and Loaded, or after `Config.Play.ArrivalTimeout`; attrs `SquadIn`/`SquadSize` for the wait screen; after GameOver (GameState back to "Lobby") everyone is teleported to a public lobby.
- Studio can't teleport: `Launch.send` calls `Match.join` for each player in the same server and fires `PartyEvent {kind="Go"}` (closes the menu). `Match.join(player) -> bool` replaces the old Play remote.
- Modes/maps/timings: `src/shared/Config/Play.luau` (`MapPlaceId` per map for future maps in their own place). Party codes are cross-server through MemoryStore HashMap `PartyCodes` (code -> {placeId, jobId}).

## Drops (2026-11-21, drops session)
- Remote `DropPicked` S→C (boost: picker only) / S→All (power-up): `{kind = "Boost"/"PowerUp", id, name, desc, rarity, rarityRank, duration?, by}`. Boost name is always "PERMANENT BOOST".
- `workspace.Drops` = live drop models (clones of `ReplicatedStorage.Models.Drops.<Boost<Id>|<Id>>`, built at boot by `Build/BuildDrops`), attrs `Kind`, `Id`, `Rarity`, `Expires` (server time), `Home` (Vector3). Server places them; the client spins/bobs/blinks them (`client/World/Drops`). Parts/lights named `Glow` take the rarity colour.
- Workspace attr `PowerUp<Id>` = end server time for timed power-ups (OneShot, Clearance, DoubleTake); HUD timer row reads them. Clearance rewrites buy prompts' `Cost` attr (rounded to 10) and restores it after.
- Dev toggle: set Workspace attr `DevDrops` = "Boost:<Id>:<Rarity>" or "PowerUp:<Id>" in Play (server) → drops it 8 studs ahead of the first player.

## Settings + death screen (2026-11-21, settings-death session)
- Remotes: `Settings` (C→S no args = request; S→C saved table), `SaveSettings` C→S table (server cleans against `Config/Settings`, DataStore `Settings_v1`, saved on leave), `Quit` C→S (server kicks with a goodbye), `ReturnToLobby` C→S (game server → `Launch.toLobby`), `RedeemCode` C→S string, `CodeResult` S→C {ok, text}.
- Client settings: `require(Client.Settings)`: `get(id)`, `set(id, v)`, `watch(id, fn)`, `onAny(fn)`, `key(id)` (KeyCode), `alertColor()`. Ids/defaults in `Config/Settings.luau`. New client systems read their setting from there instead of hardcoding keys/volumes.
- Sounds: each `Config/Sounds` entry may set `Group` = SFX (default) / Ambience / UI / Music → SoundService group of that name; volume = slider x Master.
- Local player attrs (client): `InSettings` (panel open: no firing, mouse free), `CamOverride` (death screen owns the camera; FirstPerson + HUD + Downed panel step aside), `InResults` (results screen up).
- Run stats (server writes, player attrs, reset on join): `RunKills`, `RunHeadshots`, `RunPoints` (points gained), set at game over before GameState turns "GameOver": `RunRounds` (Round - 1), `RunMoney`.
- Redeemed codes live in PlayerData `Codes` = {CODE = true}; codes in `Config/Codes.luau`. Group id in `Config/Social.luau` (0 = JOIN GROUP shows COMING SOON).

## Boss + tiers (2026-11-21, boss-round session)
- Remotes: `Boss` S→All {kind = Intro {boss, tier} / Enrage {boss} / SlamWarn {pos, radius, at = server time of landing} / Slam {pos, radius, concuss, time} / Smash {pos, power} / Dead {boss, pos} / Fall {pos}}; `ZombieFX` S→All {kind = Spark {pos, normal} / Burst {pos, radius, zombie}}. `RoundEvent` Start adds `boss = {tier, title}`, Survived adds `boss = true`.
- Boss model attrs: `Boss` (tier), `Title`, `MaxHealth`, `Anim` + `AnimAt` (server time; clips in Modules/BossPose), `Running`, `Rage`, `Duck` (0..1), `Invulnerable` (intro). Pose = client Motor6D Transforms, server mirrors it so hit boxes match. Weak spot = parts named `WeakSpot*` (CanQuery on).
- Zombie attrs: `Helmet` (Armoured, until knocked off), `Swipe` (counter, crawler lunge), `Crawler`. Local player attr `SlowMult` (concussion) multiplies WalkSpeed in Combat/Movement.

## Admin + round watchdog (2026-11-21, round-fix)
- Remote `Admin`: C->S (command, arg) with command = round/spawn/god/points; S->C {text, error} toast. Player attr `Admin` (server-set) shows the panel + chat commands. Workspace `DevRound`/`DevSpawn` and player `DevGod` now work outside Studio too (server-set only).
- Admin freeze/gift (2026-12-02): command `freeze` toggles Workspace attr `Frozen` (Services/Freeze; server-set, cleared off Playing); command `gift` with arg `"<userId>|<Kind>:<value>"` (Skin/Glove/Item/Credits/Money/Skill/Weapon). Player attr `SkillBonus` (saved) adds to the skill points.
- Zombie attr `Unstick` (server): the round watchdog asks the brain (Brain/Boss) to relocate to a spawn.

## Wall guns (2026-11-21, wall-guns session)
- `Fire` C→S is now (weaponId, origin, shots) with shots = `{ {dir, hit?, hitPos?, hit2?, hitPos2?} }`, one entry per pellet (Pellets), hit2 = the zombie a Penetration gun carried on into. One call per trigger pull, one ammo.
- `Equip` slot 1/2 = gun slots, 3 = knife. Player attrs: `Slot1`/`Slot2` (gun names, "" empty), `Weapon`, `LastGun`; `Mag`/`Reserve` = the held gun; holstered guns keep `Mag_<Gun>`/`Reserve_<Gun>`; `Kills_<Gun>`/`Level_<Gun>` (weapon levels). `MagAdd` is now a client attr (Upgrades.ClientStats).
- Remote `WallBuy` S→C `{weapon, refill, pos}` after a buy. Wall spots: `workspace.Map.Level1.WallBuys.WallBuy_<Gun>` (runtime board, client draws chalk), prompt attrs `Kind="WallBuy"`, `Weapon`, `Label`, `Cost`, `Refill`.
- Gun models `Models.Weapons.<SMG|Shotgun|MG>` (GunKit): Handle + `Mag` / `Pump` / `Bolt` parts, attachments `Grip`, `Muzzle`, `LeftGrip` (left palm), `EjectionPort`; every kit part has attr `Slot` (palette slot; `Furniture` gets the level camo).
- Window seals (2026-11-25): `Config.Windows.Seals[window] = zone`: when that zone opens, the server bolts two sheets over the window (model attr `Sealed`, child `Sheets`; no repair, tear or spawn; a new match clears it). Breakouts (floor / ceiling spawns) were removed the same day (user).
- Mystery box spots: Models in `workspace.Map.BoxSpots` (child `Handle`, attr `Start`), hand-moved by the user; `Services/Box` reads then destroys them at start. `Build/BoxSpots.build()` makes them once; `Config.Box.Spots` is only the fallback.
