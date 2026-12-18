-- Admin test commands, live servers included. The client sends ("Admin", command, arg) from chat
-- (/round 12, /spawn Boss, /god, /points 5000, /ammo, /give SMG, /level 2, /open, /freeze, /tower, /key, /seal) or the ADMIN panel; everything is checked here.
-- ("gift", "<userId>|<Kind>:<value>") gives another player (or yourself) something: see COMMANDS.gift.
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
local Freeze = require(script.Parent.Freeze)
local PlayerData = require(script.Parent.PlayerData)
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

-- an admin's perks: owns every skin / glove / finisher / Customise item (PlayerData.setAdminAll, worked out from the
-- catalogues, not saved), level 5+, endless Credits / Money. Studio test switch: workspace DevAsPlayer = true makes the
-- Studio player a plain player for these (commands still work), so buys and gifts can be tested.
function Admin.perksOn(player: Player): boolean
	return Admin.is(player) and not (RunService:IsStudio() and workspace:GetAttribute("DevAsPlayer") == true)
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

-- spawnat "<Spec>@x,y,z@cx,cy,cz@count" (admin menu SPAWN WHERE I LOOK / freecam G, user 2026-12-07 "spawn mobs while
-- ingame for cinematic content"): the point the admin's camera looks at, the camera (they face it) and how many. The
-- server finds the floor under the point and spreads a group round it.
local SPAWN_MAX = 10
local function vec(text: string?): Vector3?
	local x, y, z = string.match(text or "", "^(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$")
	return x and Vector3.new(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number)
end
function COMMANDS.spawnat(player, arg)
	local spec, at, cam, count = string.match(tostring(arg or ""), "^([%a:]+)@([^@]+)@([^@]+)@(%d+)$")
	local point, face = vec(at), vec(cam)
	local home = workspace.Map.Level1.PlayerSpawn.Position
	if not (spec and point and face) or (point - home).Magnitude > 1500 then
		return reply(player, "Look at the floor where they should stand", true)
	end
	local n = math.clamp(math.floor(tonumber(count) or 1), 1, SPAWN_MAX)
	local params = RaycastParams.new()
	local skip = { workspace:FindFirstChild("Zombies") }
	for _, p in Players:GetPlayers() do
		table.insert(skip, p.Character)
	end
	params.FilterDescendantsInstances = skip
	params.FilterType = Enum.RaycastFilterType.Exclude
	local placed = 0
	for i = 1, n do
		-- a loose ring round the point (the first one on it), each dropped onto the floor below
		local a, r = i * 2.4, i == 1 and 0 or 2 + 1.1 * math.sqrt(i)
		local try = point + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local hit = workspace:Raycast(try + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0), params)
		if hit and Zombies.devSpawn(spec, hit.Position, face) then
			placed += 1
		end
		if string.sub(spec, 1, 4) == "Boss" then
			break -- one boss at a time
		end
	end
	if placed == 0 then
		return reply(player, "Couldn't spawn " .. spec .. " there (in a match, on a floor)", true)
	end
	reply(player, "Spawned " .. placed .. " " .. spec)
end

-- clear: every zombie gone now (the round keeps going)
function COMMANDS.clear(player)
	Zombies.clear()
	reply(player, "Zombies cleared")
end

-- nospawns: STOP SPAWNS on/off (workspace NoSpawns): the round sends no zombies of its own, only what an admin places
function COMMANDS.nospawns(player)
	local on = not workspace:GetAttribute("NoSpawns")
	workspace:SetAttribute("NoSpawns", on or nil)
	reply(player, on and "Round spawns STOPPED" or "Round spawns back on")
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

-- a weapon into a player's hands for this match (not saved). Returns ok, text.
local function giveWeapon(player: Player, name: string): (boolean, string)
	local cfg = Weapons[name]
	if type(cfg) ~= "table" or not (cfg.Mag or cfg.Melee or cfg.KnifeSlot) or not player:GetAttribute("Slot1") then
		return false, "Usage: /give <weapon key> (in a match)"
	end
	if cfg.KnifeSlot then
		player:SetAttribute("StartKnife", name) -- the knife slot carries it from now on (Shared.Modules.KnifeSlot)
		return true, "Knife slot: " .. cfg.Name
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
	return true, "Gave " .. cfg.Name
end

function COMMANDS.give(player, arg)
	local name = tostring(arg or "")
	if Abilities[name] or name == "None" then -- an ability on the key (testing: not bought, not saved)
		player:SetAttribute("StartAbility", name)
		return reply(player, "Ability: " .. (Abilities[name] and Abilities[name].Name or "none"))
	end
	local ok, text = giveWeapon(player, name)
	reply(player, text, not ok)
end

-- /freeze: FREEZE ROUND on/off (Services/Freeze): no spawns, zombies stand still and can't hurt, timers hold
function COMMANDS.freeze(player)
	local on = not Freeze.on()
	if not Freeze.set(on) then
		return reply(player, "No match running", true)
	end
	reply(player, on and "Round FROZEN" or "Round resumed")
end

-- /tower (user 2026-12-15: "add all parts in the fusebox so ending is accessable instantly"): Last Stop's radio tower,
-- power on + all 4 parts in (Services/RadioTower.installAll): the tower goes live, the escape / endless vote opens at
-- the round's end as in a real run
function COMMANDS.tower(player)
	local RadioTower = require(script.Parent.RadioTower)
	local tower = ReplicatedStorage:FindFirstChild("RadioTower")
	if not (tower and tower:GetAttribute("On")) then
		return reply(player, "No radio tower on this map", true)
	end
	if tower:GetAttribute("Stage") == "live" then
		return reply(player, "The tower is already live", true)
	end
	if not RadioTower.installAll(player) then
		return reply(player, "No match running", true)
	end
	reply(player, "Tower live: the vote opens when this round ends")
end

-- Blackwell's ending at once (user 2026-12-18 "admin panel ... all parts for warden key and the round 15 when the door
-- unlocks"): /key = all four Warden's Key pieces in (Services/WardenKey.giveAll: the vote opens at the round's break);
-- /seal = the Sub-Level B seal grinds open like after the round 15 boss (Services/Progress.openSeal)
function COMMANDS.key(player)
	local ok, why = require(script.Parent.WardenKey).giveAll(player)
	if not ok then
		return reply(player, why or "Can't build the key now", true)
	end
	reply(player, "Warden's Key whole: the vote opens when this round ends")
end

function COMMANDS.seal(player)
	if not require(script.Parent.WardenKey).on() then
		return reply(player, "No Sub-Level B seal on this map (Blackwell only)", true)
	elseif workspace:GetAttribute("GameState") ~= "Playing" then
		return reply(player, "No match running", true)
	elseif workspace:GetAttribute("SealOpen") or workspace:GetAttribute("SealOpenAt") then
		return reply(player, "Sub-Level B is already open", true)
	end
	require(script.Parent.Progress).openSeal("admin /seal by " .. player.Name)
	reply(player, "Sub-Level B seal opening")
end

-- gift (user 2026-12-02: "interact with other players giving them stuff like skins permanently"): arg
-- "<userId>|<Kind>:<value>" for any player in this server. Unlocks go through the same path as a purchase
-- (PlayerData.grant + Shop.publish + PlayerData.save), so they are theirs for good:
--   Skin:<Key>  Glove:<Key>  Item:<Config/Shop key> (abilities = perks, starter guns / knives)
--   Credits:N  Money:N  Skill:N (saved bonus skill points)  Weapon:<key> (in their hands now, this match only)
local GIFT_MAX = { Credits = 100000, Money = 1000000, Skill = 50 }
function COMMANDS.gift(player, arg)
	local id, kind, value = string.match(tostring(arg or ""), "^(%d+)|(%a+):(.+)$")
	local target = id and Players:GetPlayerByUserId(tonumber(id) :: number)
	if not target then
		return reply(player, "That player isn't in this server", true)
	end
	if not target:GetAttribute("Loaded") then
		return reply(player, target.Name .. "'s data isn't loaded yet", true)
	end
	local Shop = require(script.Parent.Shop)
	local what
	if kind == "Weapon" then
		local ok, text = giveWeapon(target, value)
		if not ok then
			return reply(player, target.Name .. " isn't in a match (or no such weapon)", true)
		end
		what = string.gsub(text, "^Gave ", "")
	elseif kind == "Skin" or kind == "Glove" or kind == "Item" then
		local name = Shop.giftName(kind, value)
		if not name then
			return reply(player, "Unknown " .. kind .. " " .. value, true)
		end
		if PlayerData.owns(target, if kind == "Item" then value else kind .. ":" .. value) then
			return reply(player, target.Name .. " already owns " .. name, true)
		end
		PlayerData.grant(target, if kind == "Item" then value else kind .. ":" .. value)
		Shop.publish(target)
		what = name
	elseif GIFT_MAX[kind] then
		local n = math.floor(tonumber(value) or 0)
		if n < 1 or n > GIFT_MAX[kind] then
			return reply(player, kind .. ": 1-" .. GIFT_MAX[kind], true)
		end
		local attr = kind == "Skill" and "SkillBonus" or kind
		target:SetAttribute(attr, (target:GetAttribute(attr) or 0) + n)
		what = n .. (kind == "Skill" and " skill point" .. (n == 1 and "" or "s") or kind == "Money" and " money" or " credits")
	else
		return reply(player, "Unknown gift " .. tostring(kind), true)
	end
	if kind ~= "Weapon" then
		task.spawn(PlayerData.save, target)
	end
	reply(player, "Gave " .. target.Name .. ": " .. what)
	if target ~= player then
		reply(target, "An admin gave you " .. what)
	end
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
	task.spawn(PlayerData.save, player)
	reply(player, (n > 0 and "+$" or "-$") .. math.abs(n) .. " money")
end

-- /passxp N: battle pass XP (testing the tiers)
function COMMANDS.passxp(player, arg)
	local n = math.clamp(math.floor(tonumber(arg) or 0), 0, 100000)
	player:SetAttribute("PassXP", (player:GetAttribute("PassXP") or 0) + n)
	task.spawn(PlayerData.save, player)
	reply(player, "+" .. n .. " pass XP")
end

-- /kills N: level XP as if you'd killed N zombies (levels up through the normal path; saved)
function COMMANDS.kills(player, arg)
	local n = math.clamp(math.floor(tonumber(arg) or 0), 0, 100000)
	if n == 0 then
		return reply(player, "Usage: /kills N (level XP)", true)
	end
	PlayerData.addKills(player, n)
	task.spawn(PlayerData.save, player)
	reply(player, "+" .. n .. " kills: level " .. tostring(player:GetAttribute("Level")))
end

function COMMANDS.credits(player, arg)
	local n = math.floor(tonumber(arg) or 0)
	if n == 0 or math.abs(n) > 100000 then
		return reply(player, "Usage: /credits N (saved Credits, up to 100,000)", true)
	end
	player:SetAttribute("Credits", math.max(0, (player:GetAttribute("Credits") or 0) + n))
	task.spawn(PlayerData.save, player)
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

-- /errors [player]: a player's client errors / warnings / notes, the shots the server refused (by reason) and recent
-- network samples (Services/ClientLog). No name = everyone here. The full list prints in the F9 console (client log
-- for the admin who asked, server log too); the toast is the summary.
function COMMANDS.errors(player, arg)
	local ClientLog = require(script.Parent.ClientLog)
	local want = string.lower(tostring(arg or ""))
	local lines, summary = {}, {}
	for _, p in Players:GetPlayers() do
		if want == "" or string.sub(string.lower(p.Name), 1, #want) == want or string.sub(string.lower(p.DisplayName), 1, #want) == want then
			for _, l in ClientLog.dump(p) do
				table.insert(lines, l)
			end
			table.insert(summary, ClientLog.summary(p))
		end
	end
	if #summary == 0 then
		return reply(player, "No player named " .. tostring(arg), true)
	end
	for _, l in lines do
		print("[errors] " .. l)
	end
	-- (a reply event stays small: the newest lines only)
	local tail = table.move(lines, math.max(1, #lines - 79), #lines, 1, {})
	Remotes.get("Admin"):FireClient(player, { text = table.concat(summary, " | ") .. " (F9 for the list)", log = tail })
end

function Admin.start()
	local remote = Remotes.get("Admin")
	-- admin perks (user 2026-12-02: "give me as an admin level 5 and infinite credits/coins"): at least level 5, and
	-- Credits / Money that refill to ENDLESS whenever they drop (a buy still goes through, the balance just comes back)
	local ENDLESS = 9999999
	local Levels = require(ReplicatedStorage.Shared.Config.Levels)
	local function perks(player)
		if not player:GetAttribute("Admin") or not player:GetAttribute("Loaded") or not Admin.perksOn(player) then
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
		-- every catalogue item, worked out (never saved per item: new skins / gloves / finishers are theirs too)
		PlayerData.setAdminAll(player, Admin.perksOn(player))
		if player:GetAttribute("Loaded") then
			require(script.Parent.Shop).publish(player) -- (loaded before the group-rank check came back)
		end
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
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevAsPlayer"):Connect(function()
			for _, p in Players:GetPlayers() do
				PlayerData.setAdminAll(p, Admin.perksOn(p))
				if p:GetAttribute("Loaded") then
					require(script.Parent.Shop).publish(p)
				end
			end
		end)
	end
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			workspace:SetAttribute("NoSpawns", nil) -- STOP SPAWNS lasts one match
		end
	end)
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
