-- The skill tree (Config/SkillTree; user 2026-12-02: "make it work"). Skill points come from your level (1 per level,
-- +1 every 5th); a node costs 1, a keystone 2 (and you hold one keystone at most). A node needs the node(s) below it
-- (any of its From). Learned nodes are saved (PlayerData.skills) and turned into stat effects through
-- Upgrades.extra, so every system that already reads Upgrades.stat picks them up; the few that need more (dash / slide
-- damage, Second Wind, Field Medic, Overkill, Headhunter, Bulwark) read their stat flags. Respec is free for now.
-- Client: Skills:FireServer("learn", key) | ("refund") (a Robux purchase, Config/SkillTree.RefundProduct). Attrs: Skills ("k1,k2"), SkillPoints (free), SkillPointsTotal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tree = require(ReplicatedStorage.Shared.Config.SkillTree)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Upgrades = require(script.Parent.Upgrades)
local Survivors = require(script.Parent.Survivors)
local Admin = require(script.Parent.Admin)
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Skills = {}

local NODES = {} -- key -> node (+ .Branch)
for _, br in Tree.Branches do
	for _, n in br.Nodes do
		n.Branch = br.Key
		NODES[n.Key] = n
	end
end
local SYN = {}
for _, s in Tree.Synergies do
	SYN[s.Key or s.Name] = s
end

-- each node's stat effects ({ stat, "mul" | "add" | "set", value }); see Config/Upgrades.Defaults
local EFFECTS = {
	LightFeet = { { "MoveSpeedMult", "mul", 1.06 } },
	SteadyAim = { { "AimSpeedMult", "mul", 1.15 }, { "RecoilMult", "mul", 0.85 } },
	Headhunter = { { "Headhunter", "add", 1 } },
	Overkill = { { "Overkill", "add", 1 } },
	Deadeye = { { "BossWeakMult", "mul", 1.5 } },
	FinalWord = { { "LastRoundMult", "mul", 2 } },
	GlassCannon = { { "DamageMult", "mul", 1.4 }, { "MaxHealthAdd", "add", -40 } },
	ThickSkin = { { "MaxHealthAdd", "add", 25 } },
	SecondWind = { { "SecondWind", "add", 1 } },
	FieldMedic = { { "FieldMedic", "add", 1 } },
	Bulwark = { { "BossDamageTakenMult", "mul", 0.75 } },
	Unbreakable = { { "MaxHealthAdd", "add", 50 }, { "MoveSpeedMult", "mul", 0.9 } },
	-- (Momentum, Slipstream, Afterimage, Ghost Step: client + Services/Abilities read the learned list)
}

local function learned(player)
	return PlayerData.skills(player) or {}
end

function Skills.has(player: Player, key: string): boolean
	return learned(player)[key] == true
end

function Skills.cost(key: string): number
	local n = NODES[key]
	return n and (n.Cost or (n.Tier == 5 and 2 or 1)) or math.huge
end

function Skills.total(player: Player): number
	local level = player:GetAttribute("Level") or 1
	-- (admin points follow Admin.perksOn: Studio DevAsPlayer = a plain player's points, so the real path can be tested)
	return level + level // 5 + (Admin.perksOn(player) and Tree.AdminPoints or 0) + (player:GetAttribute("SkillBonus") or 0) -- SkillBonus: admin gifts (saved)
end

local function spent(player): number
	local n = 0
	for key in learned(player) do
		if NODES[key] then
			n += Skills.cost(key)
		end
	end
	return n
end

-- the stat effects for Upgrades (incl. Lone Wolf by party size and Adrenaline while low)
function Upgrades.extra(player)
	local out = {}
	for key in learned(player) do
		for _, e in EFFECTS[key] or {} do
			table.insert(out, e)
		end
	end
	if Skills.has(player, "LoneWolf") then
		if player:GetAttribute("LoneWolfSolo") ~= false then
			table.insert(out, { "DamageMult", "mul", 1.25 })
			table.insert(out, { "DamageTakenMult", "mul", 0.8 })
		else
			table.insert(out, { "DamageMult", "mul", 0.9 })
		end
	end
	if player:GetAttribute("AdrenalineOn") then
		table.insert(out, { "ReloadMult", "mul", 0.7 })
		table.insert(out, { "MoveSpeedMult", "mul", 1.2 })
	end
	return out
end

local function publish(player)
	local list = {}
	for key in learned(player) do
		if NODES[key] then
			table.insert(list, key)
		end
	end
	table.sort(list)
	player:SetAttribute("Skills", table.concat(list, ","))
	local total = Skills.total(player)
	player:SetAttribute("SkillPointsTotal", total)
	player:SetAttribute("SkillPoints", math.max(0, total - spent(player)))
end

local function reply(player, ok: boolean, text: string)
	Remotes.get("Skills"):FireClient(player, { ok = ok, text = text })
end

local function learn(player, key)
	local n = type(key) == "string" and NODES[key]
	local have = PlayerData.skills(player)
	if not n or not have then
		return reply(player, false, "UNKNOWN SKILL")
	end
	if have[key] then
		return reply(player, true, "ALREADY LEARNED")
	end
	if #n.From > 0 then
		local ok = false
		for _, f in n.From do
			ok = ok or have[f] == true
		end
		if not ok then
			return reply(player, false, "LEARN THE NODE BELOW IT FIRST")
		end
	end
	if n.Tier == 5 then
		for k in have do
			if NODES[k] and NODES[k].Tier == 5 then
				return reply(player, false, "YOU ALREADY HOLD A KEYSTONE")
			end
		end
	end
	if Skills.total(player) - spent(player) < Skills.cost(key) then
		return reply(player, false, "NOT ENOUGH SKILL POINTS")
	end
	have[key] = true
	publish(player)
	Upgrades.apply(player)
	task.spawn(PlayerData.save, player)
	reply(player, true, n.Name .. " LEARNED")
end

local function refund(player)
	local have = PlayerData.skills(player)
	if not have then
		return
	end
	table.clear(have)
	player:SetAttribute("AdrenalineOn", nil)
	player:SetAttribute("LoneWolfSolo", nil)
	publish(player)
	Upgrades.apply(player)
	task.spawn(PlayerData.save, player)
	reply(player, true, "SKILL POINTS REFUNDED")
end

function Skills.start()
	local last = {}
	Remotes.get("Skills").OnServerEvent:Connect(function(player, action, key)
		if not player:GetAttribute("Loaded") then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < 0.2 then
			return
		end
		last[player] = now
		if action == "learn" then
			learn(player, key)
		elseif action == "refund" then
			-- free only while no product is set up, and only in Studio / for admins; otherwise it is the Robux purchase
			if Tree.RefundProduct == 0 and (RunService:IsStudio() or Admin.is(player)) then
				refund(player)
			elseif Tree.RefundProduct ~= 0 then
				MarketplaceService:PromptProductPurchase(player, Tree.RefundProduct)
			else
				reply(player, false, "REFUND ISN'T ON SALE YET")
			end
		end
	end)
	local function watch(player)
		player:GetAttributeChangedSignal("Loaded"):Connect(function()
			publish(player)
		end)
		player:GetAttributeChangedSignal("Level"):Connect(function()
			publish(player)
		end)
		player:GetAttributeChangedSignal("SkillBonus"):Connect(function()
			publish(player)
		end)
		if player:GetAttribute("Loaded") then
			publish(player)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		task.spawn(watch, p)
	end
	if RunService:IsStudio() then
		-- DevAsPlayer flips the admin points (Skills.total): republish so the page shows the plain player's count
		workspace:GetAttributeChangedSignal("DevAsPlayer"):Connect(function()
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("Loaded") then
					publish(p)
				end
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	-- the Refund purchase (Services/Receipts routes the receipt here)
	require(script.Parent.Receipts).on(Tree.RefundProduct, function(player)
		if not PlayerData.skills(player) then
			return false
		end
		refund(player)
		return true
	end)
	-- Adrenaline: below a quarter health, reload and move faster. Lone Wolf: its bonus follows the party size live
	-- (it was read once at spawn, so a squad's first spawner kept the solo bonus; attr LoneWolfSolo)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local solo = #Survivors.list() <= 1
			for _, p in Players:GetPlayers() do
				if Skills.has(p, "LoneWolf") and p:GetAttribute("LoneWolfSolo") ~= solo then
					p:SetAttribute("LoneWolfSolo", solo)
					Upgrades.apply(p)
				end
				if Skills.has(p, "Adrenaline") then
					local hum = Survivors.standing(p)
					local low = hum ~= nil and hum.Health < hum.MaxHealth * 0.25
					if (p:GetAttribute("AdrenalineOn") == true) ~= low then
						p:SetAttribute("AdrenalineOn", low or nil)
						Upgrades.apply(p)
					end
				end
			end
		end
	end)
end

return Skills
