-- Client boot in three steps (2026-12-19, user: "make the main screen load at least fast so player sees it with the
-- background preloaded ... the rest ... can happen as player is on that main screen"):
--   1 FIRST   (now, blocking): diagnostics, settings, the look, the menu + its campfire scene (lobby) or the arrival
--             screen (game server) -> ReplicatedFirst attr MenuReady: the join loader fades into it.
--   2 MATCH   (background, time-sliced a few ms per frame): HUD, combat, camera, FX, every other menu page.
--   3 MAP     (background, after MATCH): the map-only world modules (map FX, objectives, zombies' client side). A lobby
--             server never plays a match (PLAY teleports), so there they start only if GameState ever leaves "Lobby";
--             Studio (a lobby that plays in place) and game servers start them at once.
-- -> ReplicatedFirst attr ClientBooted once MATCH + (MAP where it runs) are done; a game server's loader waits for it
-- before it tells the server ClientReady, so a round never starts on a half-booted client.
-- Timings (s after the loader started): ReplicatedFirst attr BootTimes (JSON) + "[Boot] ..." in the output.
local HttpService = game:GetService("HttpService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterGui = game:GetService("StarterGui")

local T0 = ReplicatedFirst:GetAttribute("LoaderT0") or os.clock()
local times = {}
local function mark(name: string)
	times[name] = math.floor((os.clock() - T0) * 100) / 100
	ReplicatedFirst:SetAttribute("BootTimes", HttpService:JSONEncode(times))
end
mark("main")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
mark("loaded")

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local Client = script.Parent
local World = Client.World
local UI = Client.UI

-- what kind of server: the loader reads the same attr (Services/GameServer sets it before anyone joins)
local mode = workspace:GetAttribute("ServerMode")
do
	local t = os.clock()
	while not mode and os.clock() - t < 5 do
		task.wait()
		mode = workspace:GetAttribute("ServerMode")
	end
end
-- (Studio: workspace attr DevLoad = true plays the game-server path: the loader, this boot order, the arrival screen)
local isGame = mode == "Game" or (game:GetService("RunService"):IsStudio() and workspace:GetAttribute("DevLoad") == true)

-- 1 FIRST ------------------------------------------------------------------------------------------------------------
-- client errors / warnings / notes reach the server's per-player log (admin /errors)
require(Client.Diag).start()
-- load order: the arms, equipped guns, their sounds and the HUD first, everything else in the background (Preload)
local Preload = require(Client.Preload)
Preload.start()
require(Client.Settings.Apply)
mark("settings")
require(World.Look).start() -- the lighting the menu scene is seen under (no pop after the fade)
mark("look")
local Menu = require(UI.Menu) -- a game server's menu opens on a plain backdrop, never the lobby home
mark("menuUi")
require(Client.Settings.Panel)
require(UI.Quit)
require(UI.Play.Flow) -- PLAY (lobby) / the arrival screen GETTING READY (game server)
mark("flow")
if not isGame then
	require(World.MenuScene).start(Menu)
	-- the scene builds on its first frame with InMenu: let it, so the loader finds it round MenuFocus
	local t = os.clock()
	while not workspace:FindFirstChild("MenuSceneWorld") and os.clock() - t < 4 do -- (frame-bound: Studio's first frames took 0.7-1.4 s each)
		task.wait()
	end
end
mark("menu")
ReplicatedFirst:SetAttribute("MenuReady", true)

-- 2 MATCH + 3 MAP ----------------------------------------------------------------------------------------------------
-- { module, how }: how = "start" (require(m).start()), "spawn" (task.spawn(require(m).start)), nil (require only)
local MATCH = {
	{ UI.MenuCodes },
	{ UI.DeathScreen },
	{ UI.SettingsHint },
	{ UI.Skills },
	{ UI.Customize },
	{ UI.SkinShop },
	{ UI.MiniShop }, -- the home menu's mini shop under the battle pass
	{ UI.PassPanel },
	{ UI.Teammates, "start" },
	{ Client.FX.Others, "start" }, -- teammates' guns, shots and shot sounds (co-op)
	{ UI.RoundCounter },
	{ UI.PointsBar },
	{ UI.TeamBar }, -- co-op: teammates' points + health above ours
	{ UI.WeaponCard },
	{ UI.Hitmarker },
	{ UI.ActionPrompt },
	{ UI.RoundFlow },
	{ UI.Downed },
	{ UI.DropPopup },
	{ UI.RestorePopup }, -- RESTORE LOADOUT offer after a round brings you back (Services/Restore)
	{ UI.ReviveOffer }, -- paid REVIVE after death / a team wipe (Services/Revive)
	{ UI.Gunsmith }, -- the Garage bench: camera over the mat, attachment callouts + picker (Services/Gunsmith)
	{ UI.PowerUpTimers },
	{ UI.Admin },
	{ Client.Camera.FirstPerson },
	{ Client.Camera.SpawnCam, "start" },
	{ Client.Combat.Loadout },
	{ Client.Combat.Ability },
	{ Client.Camera.SprintCam, "start" },
	{ UI.TouchControls },
	{ Client.FX.Blood },
	{ Client.FX.WeaponFX, "start" },
	{ Client.FX.ScreenBlood },
	{ Client.FX.LowHealth }, -- under 30% health: muffled world, breathing + heartbeat, dark edges
	{ UI.HurtArrow }, -- hit-direction arc + body thump on PlayerHurt
	{ Client.FX.PointsPopup },
	{ Client.FX.DamageNumbers },
	{ Client.FX.Watch },
	{ Client.FX.PerfMode, "start" }, -- performance mode: fewer effects, no heavy post, live toggle
	{ World.Ambience, "start" },
	{ UI.ItemSlots, "start" }, -- carried items, every map (syringe / defib) + the Patient File note
	{ UI.KeyTracker, "spawn" }, -- the Warden's Key (Map 2) / TOWER PARTS (Map 1) checklist under the round counter
	{ UI.EndChoice, "spawn" }, -- every map: the ESCAPE / ENDLESS vote screen
	{ UI.VaultCards, "start" }, -- its element / path card pop-up
	{ UI.VaultBanner, "start" }, -- a tier III made: banner for everyone + camera shake; a lost gun: toast
	{ World.StaleBody, "start" }, -- a leftover copy of our own body (client-only) is swept
	{ World.JumpSounds, "start" },
	{ World.Footsteps, "start" },
}
local MAP = {
	{ World.Power, "start" },
	{ World.Flicker, "start" },
	{ World.Mist, "start" },
	{ Client.FX.Space, "start" }, -- the room's reverb on the world sounds (outdoor / room / hall / cave)
	{ World.Backdrop, "start" },
	{ World.Drops, "start" },
	{ World.WallBuys, "start" },
	{ World.MysteryBox, "start" },
	{ World.Bunker, "start" }, -- the Last Stop bunker: beacons, siren, door bar, breach, radio calls
	{ World.VaultCell, "start" }, -- the bunker upgrade machine: door, ice dust, coolant timer
	{ World.Progress, "start" }, -- Map 2: fuse toasts, the Sub-Level B seal grind
	{ World.Radio, "start" }, -- Map 2: the objective radio calls (server Services/Radio, Config/Radio)
	{ World.LightsOut, "start" }, -- Map 2: lights-out rounds (map lights off, flashlights on)
	{ World.AsylumFX, "start" }, -- Map 2 zombie types + items: nurse heals, vent drops, knockback, defib, adrenaline
	{ World.WardenEgg, "start" }, -- Map 2 easter egg: tape logs + subtitles, the bookcase opening, banner
	{ World.ItemGlow, "start" }, -- every map: outlines on the nearest fuses, syringes, defibs, unread files, unplayed tapes
	{ World.WardenKey, "spawn" }, -- Map 2: key pickups turning + humming, part toasts
	{ World.LabZ1FX, "start" }, -- Map 2/3: the Vault Antechamber's mist, sparks, beacon (Build/LabZ1)
	{ World.LabFX, "start" }, -- Map 3: the Lab's ambient VFX (Level1.FX anchors, Build/BuildLab)
	{ World.VaultEnding, "start" }, -- Map 2 END part 2: the walk into Map 3, the Subject, the shot (Dev: workspace DevVaultEnd)
	{ World.VaultCutscene, "spawn" }, -- Map 2: the vault door opening with the whole key, TO BE CONTINUED card
	{ World.RadioTower, "spawn" }, -- Map 1: tower part pickups, toasts, the tower's activation lights
	{ World.TowerGuide, "spawn" }, -- Map 1: the fuse box glows and shows which socket while the team carries a tower part
	{ World.VaultGuide, "spawn" }, -- Map 2: the vault's keyhole guide + the floating hold-out timer
	{ World.Lab, "spawn" }, -- Map 3: objective news, containment boards, heartbeat, breaches, power light groups
	{ World.LabGuide, "spawn" }, -- Map 3: the objective line, chevrons, goal rings, upload / core / lift timers
	{ World.LabEnding, "spawn" }, -- Map 3 END: the lift ride to the sunrise (Dev: workspace DevLabRide)
	{ World.Landmarks, "start" }, -- Vault Cell bulb + beacon colour (tools/map/landmarks.luau)
	{ World.GunsmithGuide, "start" }, -- "GUNSMITH UNLOCKED" news when the Garage opens + a marker over the bench until used
	{ World.EvacHeli, "spawn" }, -- Last Stop: the evac helicopter (fly-in, downwash, searchlight, ladder)
	{ World.EvacArrival, "spawn" }, -- Last Stop: the heli's arrival cinematic (everyone, on the ESCAPE call)
	{ World.EvacCutscene, "spawn" }, -- Last Stop: the first-person climb (the zombie on the ladder, the pistol)
	{ World.Fountain, "start" }, -- Blackwell garden fountain: running water, splashes, ripples, water loop (always on)
	{ World.LabCore, "spawn" }, -- Map 3: the core giant (Services/LabCore state + cues; Dev: workspace DevCore)
	{ World.CeilingGuard, "start" },
	{ World.ZombieSmooth, "start" },
	{ World.Crawlers, "start" },
	{ World.ZombieVoices, "start" },
	{ World.MapCull, "spawn" },
	{ World.Shadows, "spawn" }, -- both maps: things cast only while a light that shows it reaches them
	{ World.TreeSway, "spawn" }, -- Last Stop: wind in the roadside pines
	{ World.BuySounds, "start" },
	{ World.BarrierSounds, "start" },
	{ World.ZombieBlock, "start" },
	{ World.ZombieFX },
	{ World.ElementStatus }, -- Vault Cell element status on bodies (frost, ice shell, flames)
	{ Client.FX.PerkFX }, -- Vault Cell tier II perk effects (shatter, nova, discharge, napalm ...)
	{ Client.FX.PerkFX3 }, -- Vault Cell tier III perk effects (absolute zero, storm, inferno, titan ...)
	{ World.LastZombie },
	{ World.Leaps, "start" },
	{ World.Vaults, "start" },
	{ World.ZombieLoco, "start" },
	{ World.ZombieLod, "spawn" },
	{ Client.Boss, "start" },
}
if isGame then
	-- a game server's menu only ever shows the arrival / results pages: its campfire scene can wait
	table.insert(MAP, { World.MenuScene, "startMenu" })
end

-- s of module work per frame: small while the lobby menu is up (the campfire keeps its frame rate), big behind a game
-- server's loading screen (the loader waits for all of it; 6 ms slices stretched 1.2 s of work over 3.9 s there)
local SLICE = if isGame then 0.05 else 0.008
local function run(list: { { any } }, label: string)
	local frame = os.clock()
	for _, entry in list do
		local module, how = entry[1], entry[2]
		local ok, err = pcall(function()
			local m = require(module)
			if how == "start" then
				m.start()
			elseif how == "spawn" then
				task.spawn(m.start)
			elseif how == "startMenu" then
				m.start(Menu)
			end
		end)
		if not ok then
			warn(("[Boot] %s %s: %s"):format(label, module.Name, tostring(err)))
		end
		if os.clock() - frame > SLICE then
			task.wait()
			frame = os.clock()
		end
	end
end

local function mapStarted(): boolean
	return mode ~= "Lobby" or workspace:GetAttribute("GameState") ~= "Lobby"
end

run(MATCH, "match")
-- every UI module is built: the in-match HUD's images join the priority set
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
Preload.gui({ playerGui:WaitForChild("Hud") })
mark("match")

local mapDone = false
local function startMap()
	if mapDone then
		return
	end
	mapDone = true
	run(MAP, "map")
	mark("map")
end
if mapStarted() then
	startMap()
else
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if mapStarted() then
			task.spawn(startMap)
		end
	end)
end

mark("booted")
print(("[Boot] menu %.2f s, booted %.2f s after the loader started (loaded %.2f, %s server%s)"):format(
	times.menu, times.booted, times.loaded, tostring(mode), if mapDone then "" else ", map modules held for a match"))
-- a game server's loader waits for this before it says ClientReady
ReplicatedFirst:SetAttribute("ClientBooted", true)
