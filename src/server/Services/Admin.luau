-- Admin test commands, live servers included. The client sends ("Admin", command, arg) from chat
-- (/round 12, /spawn Boss, /god, /points 5000, /ammo, /give SMG, /level 2, /open) or the ADMIN panel; everything is checked here.
-- Admins get the player attribute Admin = true (the client shows the panel and chat commands for it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Admin)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Match = require(script.Parent.Match)
local Zombies = require(script.Parent.Zombies)
local Combat = require(script.Parent.Combat)
local Unlocks = require(script.Parent.Unlocks)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Abilities = require(ReplicatedStorage.Shared.Config.Abilities)

local Admin = {}

local function rank(player: Player, groupId: number): number
	local ok, r = pcall(player.GetRankInGroup, player, groupId)
	return ok and r or 0
end

function Admin.is(player: Player): boolean
	if RunService:IsStudio() or table.find(Config.UserIds, player.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		if player.UserId == game.CreatorId then
			return true
		end
	elseif rank(player, game.CreatorId) == 255 then
		return true
	end
	return Config.Group.Id ~= 0 and rank(player, Config.Group.Id) >= Config.Group.MinRank
end

local function reply(player: Player, text: string, isError: boolean?)
	Remotes.get("Admin"):FireClient(player, { text = text, error = isError })
end

local COMMANDS = {}

function COMMANDS.round(player, arg)
	local n = math.floor(tonumber(arg) or 0)
	if n < 1 or n > Config.MaxRound then
		return reply(player, "Usage: /round 1-" .. Config.MaxRound, true)
	end
	if not Match.jumpTo(n) then
		return reply(player, "No match running (press PLAY first)", true)
	end
	reply(player, "Jumping to round " .. n)
end

function COMMANDS.spawn(player, arg)
	local spec = tostring(arg or "")
	if not Zombies.devSpawn(spec) then
		return reply(player, "Usage: /spawn Walker|Brute|Feral|Armoured|Bloater[:Crawler] or Boss[:tier] (in a match)", true)
	end
	reply(player, "Spawned " .. spec)
end

function COMMANDS.open(player)
	Unlocks.openAll()
	reply(player, "Everything opened")
end

function COMMANDS.god(player)
	local on = not player:GetAttribute("DevGod")
	player:SetAttribute("DevGod", on or nil)
	reply(player, on and "God mode ON" or "God mode OFF")
end

function COMMANDS.ammo(player)
	Combat.fillAmmo(player)
	player:SetAttribute("Reserve", math.max(player:GetAttribute("Reserve") or 0, 999))
	reply(player, "Ammo refilled")
end

function COMMANDS.give(player, arg)
	local name = tostring(arg or "")
	if Abilities[name] or name == "None" then -- an ability on the key (testing: not bought, not saved)
		player:SetAttribute("StartAbility", name)
		return reply(player, "Ability: " .. (Abilities[name] and Abilities[name].Name or "none"))
	end
	local cfg = Weapons[name]
	if type(cfg) ~= "table" or not (cfg.Mag or cfg.Melee or cfg.KnifeSlot) or not player:GetAttribute("Slot1") then
		return reply(player, "Usage: /give <weapon key> (in a match)", true)
	end
	if cfg.KnifeSlot then
		player:SetAttribute("StartKnife", name) -- the knife slot carries it from now on (Shared.Modules.KnifeSlot)
		return reply(player, "Knife slot: " .. cfg.Name)
	end
	local slot = Combat.owns(player, name)
	if slot and cfg.Melee then
		Combat.equip(player, name)
	elseif slot then
		Combat.fill(player, name)
	else
		local empty = (player:GetAttribute("Slot2") or "") == "" and 2 or (Combat.owns(player, player:GetAttribute("Weapon")) or 1)
		Combat.give(player, name, empty)
	end
	reply(player, "Gave " .. cfg.Name)
end

function COMMANDS.level(player, arg)
	local name = player:GetAttribute("Weapon")
	local n = math.floor(tonumber(arg) or 0)
	if not Weapons.Levels[n] or not Combat.owns(player, name) then
		return reply(player, "Usage: /level 1-" .. #Weapons.Levels .. " (gun in hand)", true)
	end
	player:SetAttribute("Level_" .. name, n)
	reply(player, name .. " level " .. n)
end

function COMMANDS.points(player, arg)
	local n = math.floor(tonumber(arg) or 0)
	if n == 0 or math.abs(n) > Config.MaxPoints then
		return reply(player, "Usage: /points N (up to " .. Config.MaxPoints .. ")", true)
	end
	player:SetAttribute("Points", math.max(0, (player:GetAttribute("Points") or 0) + n))
	reply(player, (n > 0 and "+" or "") .. n .. " points")
end

function COMMANDS.money(player, arg)
	local n = math.floor(tonumber(arg) or 0)
	if n == 0 or math.abs(n) > 1000000 then
		return reply(player, "Usage: /money N (saved Money, up to 1,000,000)", true)
	end
	player:SetAttribute("Money", math.max(0, (player:GetAttribute("Money") or 0) + n))
	reply(player, (n > 0 and "+$" or "-$") .. math.abs(n) .. " money")
end

-- /passxp N: battle pass XP (testing the tiers)
function COMMANDS.passxp(player, arg)
	local n = math.clamp(math.floor(tonumber(arg) or 0), 0, 100000)
	player:SetAttribute("PassXP", (player:GetAttribute("PassXP") or 0) + n)
	reply(player, "+" .. n .. " pass XP")
end

function COMMANDS.credits(player, arg)
	local n = math.floor(tonumber(arg) or 0)
	if n == 0 or math.abs(n) > 100000 then
		return reply(player, "Usage: /credits N (saved Credits, up to 100,000)", true)
	end
	player:SetAttribute("Credits", math.max(0, (player:GetAttribute("Credits") or 0) + n))
	reply(player, (n > 0 and "+" or "-") .. math.abs(n) .. " credits")
end

-- /skin <Key|None>: the skin on the weapon in your hands (the admin panel's SKINS buttons)
function COMMANDS.skin(player, arg)
	local ok, text = require(script.Parent.Shop).adminSkin(player, tostring(arg or "None"))
	reply(player, text, not ok)
end

-- /steps <Boots|Tactical|Scuff>: the player footstep style for this server (admin STEPS + buttons, Config/Footsteps)
function COMMANDS.steps(player, arg)
	local Footsteps = require(game:GetService("ReplicatedStorage").Shared.Config.Footsteps)
	local key = tostring(arg or "")
	if not Footsteps.Styles[key] then
		return reply(player, "Usage: /steps Boots | Tactical | Scuff", true)
	end
	workspace:SetAttribute("StepStyle", key)
	reply(player, "Footsteps: " .. Footsteps.Styles[key].Label)
end

function Admin.start()
	local remote = Remotes.get("Admin")
	-- admin perks (user 2026-12-02: "give me as an admin level 5 and infinite credits/coins"): at least level 5, and
	-- Credits / Money that refill to ENDLESS whenever they drop (a buy still goes through, the balance just comes back)
	local ENDLESS = 9999999
	local Levels = require(ReplicatedStorage.Shared.Config.Levels)
	local function perks(player)
		if not player:GetAttribute("Admin") or not player:GetAttribute("Loaded") then
			return
		end
		if (player:GetAttribute("Level") or 1) < 5 then
			player:SetAttribute("Level", 5)
			player:SetAttribute("Kills", 0)
			player:SetAttribute("KillsGoal", Levels.killsGoal(5))
		end
		for _, attr in { "Credits", "Money" } do
			if (player:GetAttribute(attr) or 0) < ENDLESS then
				player:SetAttribute(attr, ENDLESS)
			end
		end
	end
	local function check(player)
		player:SetAttribute("Admin", Admin.is(player) or nil)
		for _, attr in { "Loaded", "Credits", "Money" } do
			player:GetAttributeChangedSignal(attr):Connect(function()
				task.defer(perks, player)
			end)
		end
		perks(player)
	end
	Players.PlayerAdded:Connect(check)
	for _, p in Players:GetPlayers() do
		task.spawn(check, p)
	end
	remote.OnServerEvent:Connect(function(player, command, arg)
		local fn = type(command) == "string" and COMMANDS[command]
		if not fn or not player:GetAttribute("Admin") then
			return
		end
		if type(arg) ~= "nil" and type(arg) ~= "string" and type(arg) ~= "number" then
			return
		end
		print(("[Admin] %s: /%s %s"):format(player.Name, command, tostring(arg or "")))
		fn(player, arg)
	end)
end

return Admin
