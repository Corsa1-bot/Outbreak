local StarterGui = game:GetService("StarterGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local Client = script.Parent

-- first: client errors / warnings / notes reach the server's per-player log (admin /errors)
require(Client.Diag).start()

-- load order: the arms, equipped guns, their sounds and the HUD first, everything else in the background (Preload)
local Preload = require(Client.Preload)
Preload.start()

require(Client.Settings.Apply)
require(Client.UI.Menu)
require(Client.Settings.Panel)
require(Client.UI.Quit)
require(Client.UI.MenuCodes)
require(Client.UI.DeathScreen)
require(Client.UI.SettingsHint)
require(Client.UI.Skills)
require(Client.UI.Customize)
require(Client.UI.SkinShop)
require(Client.UI.MiniShop) -- the home menu's mini shop under the battle pass
require(Client.UI.PassPanel)
require(Client.UI.Teammates).start()
require(Client.FX.Others).start() -- teammates' guns, shots and shot sounds (co-op)
require(Client.UI.Play.Flow)
require(Client.UI.RoundCounter)
require(Client.UI.PointsBar)
require(Client.UI.TeamBar) -- co-op: teammates' points + health above ours
require(Client.UI.WeaponCard)
require(Client.UI.Hitmarker)
require(Client.UI.ActionPrompt)
require(Client.UI.RoundFlow)
require(Client.UI.Downed)
require(Client.UI.DropPopup)
require(Client.UI.RestorePopup) -- RESTORE LOADOUT offer after a round brings you back (Services/Restore)
require(Client.UI.ReviveOffer) -- paid REVIVE after death / a team wipe (Services/Revive)
require(Client.UI.Gunsmith) -- the Garage bench: camera over the mat, attachment callouts + picker (Services/Gunsmith)
require(Client.UI.PowerUpTimers)
require(Client.UI.Admin)
require(Client.Camera.FirstPerson)
require(Client.Camera.SpawnCam).start()
require(Client.Combat.Loadout)
require(Client.Combat.Ability)
require(Client.Camera.SprintCam).start()
require(Client.UI.TouchControls)
require(Client.FX.Blood)
require(Client.FX.WeaponFX).start()
require(Client.FX.ScreenBlood)
require(Client.FX.LowHealth) -- under 30% health: muffled world, breathing + heartbeat, dark edges
require(Client.UI.HurtArrow) -- hit-direction arc + body thump on PlayerHurt
require(Client.FX.PointsPopup)
require(Client.FX.DamageNumbers)
require(Client.FX.Watch)
require(Client.FX.PerfMode).start() -- performance mode: fewer effects, no heavy post, live toggle

local World = Client.World
require(World.Look).start()
require(World.Power).start()
require(World.Flicker).start()
require(World.Ambience).start()
require(World.Mist).start()
require(Client.FX.Space).start() -- the room's reverb on the world sounds (outdoor / room / hall / cave)
require(World.Backdrop).start()
require(World.Drops).start()
require(World.WallBuys).start()
require(World.MysteryBox).start()
require(World.Bunker).start() -- the Last Stop bunker: beacons, siren, door bar, breach, radio calls
require(World.VaultCell).start() -- the bunker upgrade machine: door, ice dust, coolant timer
require(World.Progress).start() -- Map 2: fuse toasts, the Sub-Level B seal grind
require(World.Radio).start() -- Map 2: the objective radio calls (server Services/Radio, Config/Radio)
require(World.LightsOut).start() -- Map 2: lights-out rounds (map lights off, flashlights on)
require(World.AsylumFX).start() -- Map 2 zombie types + items: nurse heals, vent drops, knockback, defib, adrenaline
require(Client.UI.ItemSlots).start() -- carried items, every map (syringe / defib) + the Patient File note
require(World.WardenEgg).start() -- Map 2 easter egg: tape logs + subtitles, the bookcase opening, banner
require(World.ItemGlow).start() -- every map: outlines on the nearest fuses, syringes, defibs, unread files, unplayed tapes
task.spawn(require(World.WardenKey).start) -- Map 2: key pickups turning + humming, part toasts
require(World.LabZ1FX).start() -- Map 2/3: the Vault Antechamber's mist, sparks, beacon (Build/LabZ1)
require(World.LabFX).start() -- Map 3: the Lab's ambient VFX (Level1.FX anchors, Build/BuildLab)
require(World.VaultEnding).start() -- Map 2 END part 2: the walk into Map 3, the Subject, the shot (Dev: workspace DevVaultEnd)
task.spawn(require(World.VaultCutscene).start) -- Map 2: the vault door opening with the whole key, TO BE CONTINUED card
task.spawn(require(Client.UI.KeyTracker).start) -- the Warden's Key (Map 2) / TOWER PARTS (Map 1) checklist under the round counter
task.spawn(require(World.RadioTower).start) -- Map 1: tower part pickups, toasts, the tower's activation lights
task.spawn(require(World.TowerGuide).start) -- Map 1: the fuse box glows and shows which socket while the team carries a tower part
task.spawn(require(World.VaultGuide).start) -- Map 2: the vault's keyhole guide + the floating hold-out timer
task.spawn(require(World.Lab).start) -- Map 3: objective news, containment boards, heartbeat, breaches, power light groups
task.spawn(require(World.LabGuide).start) -- Map 3: the objective line, chevrons, goal rings, upload / core / lift timers
task.spawn(require(World.LabEnding).start) -- Map 3 END: the lift ride to the sunrise (Dev: workspace DevLabRide)
task.spawn(require(Client.UI.EndChoice).start) -- every map: the ESCAPE / ENDLESS vote screen
require(World.Landmarks).start() -- Vault Cell bulb + beacon colour (tools/map/landmarks.luau)
require(World.GunsmithGuide).start() -- "GUNSMITH UNLOCKED" news when the Garage opens + a marker over the bench until used
task.spawn(require(World.EvacHeli).start) -- Last Stop: the evac helicopter (fly-in, downwash, searchlight, ladder)
task.spawn(require(World.EvacArrival).start) -- Last Stop: the heli's arrival cinematic (everyone, on the ESCAPE call)
task.spawn(require(World.EvacCutscene).start) -- Last Stop: the first-person climb (the zombie on the ladder, the pistol)
require(World.Fountain).start() -- Blackwell garden fountain: running water, splashes, ripples, water loop (always on)
task.spawn(require(World.LabCore).start) -- Map 3: the core giant (Services/LabCore state + cues; Dev: workspace DevCore)
require(Client.UI.VaultCards).start() -- its element / path card pop-up
require(Client.UI.VaultBanner).start() -- a tier III made: banner for everyone + camera shake; a lost gun: toast
require(World.CeilingGuard).start()
require(World.ZombieSmooth).start()
require(World.Crawlers).start()
require(World.ZombieVoices).start()
task.spawn(require(World.MapCull).start)
task.spawn(require(World.Shadows).start) -- both maps: things cast only while a light that shows it reaches them
task.spawn(require(World.TreeSway).start) -- Last Stop: wind in the roadside pines
require(World.BuySounds).start()
require(World.BarrierSounds).start()
require(World.ZombieBlock).start()
require(World.StaleBody).start() -- a leftover copy of our own body (client-only) is swept
require(World.ZombieFX)
require(World.ElementStatus) -- Vault Cell element status on bodies (frost, ice shell, flames)
require(Client.FX.PerkFX) -- Vault Cell tier II perk effects (shatter, nova, discharge, napalm ...)
require(Client.FX.PerkFX3) -- Vault Cell tier III perk effects (absolute zero, storm, inferno, titan ...)
require(World.LastZombie)
require(World.JumpSounds).start()
require(World.Footsteps).start()
require(World.MenuScene).start()
require(World.Leaps).start()
require(World.Vaults).start()
require(World.ZombieLoco).start()
task.spawn(require(World.ZombieLod).start)
require(Client.Boss).start()

-- every UI module is built: the in-match HUD's images join the priority set
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
Preload.gui({ playerGui:WaitForChild("Hud") })
-- the join loader (ReplicatedFirst.Loader) fades into the menu once this is set
game:GetService("ReplicatedFirst"):SetAttribute("ClientBooted", true)
