-- Zombie drops: a kill sometimes leaves a boost (picker only, until death) or a team power-up.
-- The server checks pickup distance itself; the client spins/bobs/blinks the models (workspace.Drops)
-- and shows the popup from DropPicked. Timed power-ups live in Workspace attrs PowerUp<Id> = end time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Drops)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local Upgrades = require(script.Parent.Upgrades)
local Windows = require(script.Parent.Windows)
local Unlocks = require(script.Parent.Unlocks)
local Combat = require(script.Parent.Combat)

local rng = Random.new()
local RANK = {}
for i, name in Config.Rarities do
	RANK[name] = i
end

local Drops = {}
local folder
local live = {} -- [model] = { kind, id, rarity, expires }
local dropped = 0 -- this round
local blastUntil = 0 -- kills from a Blast Wave drop nothing

local function now()
	return workspace:GetServerTimeNow()
end

local function weighted(entries, weightOf)
	local total = 0
	for _, e in entries do
		total += weightOf(e)
	end
	local x = rng:NextNumber(0, total)
	for _, e in entries do
		x -= weightOf(e)
		if x <= 0 then
			return e
		end
	end
	return entries[#entries]
end

local function rollRarity(): string
	return weighted(Config.Rarities, function(r)
		return Config.RarityWeight[r]
	end)
end

local function rollPowerUp(): string
	local ids = {}
	for id in Config.PowerUps do
		table.insert(ids, id)
	end
	return weighted(ids, function(id)
		return Config.PowerUps[id].Weight
	end)
end

local function rollBoost(): string
	local ids = {}
	for id in Config.Boosts do
		table.insert(ids, id)
	end
	return ids[rng:NextInteger(1, #ids)]
end

-- Float height over the floor under pos.
local function onGround(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Map.Level1.Structure }
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
	return (hit and hit.Position or pos) + Vector3.new(0, Config.Height, 0)
end

-- Zombies killed outside a window drop just inside it, so nobody has to reach through.
local function dropSpot(zombie: Model): Vector3?
	local root = zombie:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local pos = root.Position
	local state = zombie:GetAttribute("State")
	if state == "Approach" or state == "Tear" then
		local best, bestDist = nil, math.huge
		for _, w in workspace.Map.Level1.Windows:GetChildren() do
			local d = (w.Outside.Position - pos).Magnitude
			if d < bestDist then
				best, bestDist = w, d
			end
		end
		if best then
			-- 3 studs inward, along Outside -> Inside on the flat (Inside is a Part: no LookVector, and its facing isn't set)
			local inward = best.Inside.Position - best.Outside.Position
			inward = Vector3.new(inward.X, 0, inward.Z)
			pos = best.Inside.Position + (inward.Magnitude > 0.01 and inward.Unit * 3 or Vector3.zero)
		end
	end
	return onGround(pos)
end

-- Where a kill's drop goes, before the float height: the zombie's root, or just inside the window it was tearing at
-- (Services/Pickups' Map 2 item drops use it too).
function Drops.killSpot(zombie: Model): Vector3?
	local at = dropSpot(zombie)
	return at and at - Vector3.new(0, Config.Height, 0)
end

-- Put a drop in the world. kind = "Boost" | "PowerUp".
function Drops.spawn(kind: string, id: string, rarity: string, at: Vector3)
	local template = ReplicatedStorage.Models.Drops:FindFirstChild(kind == "Boost" and "Boost" .. id or id)
	local model = template:Clone()
	model:PivotTo(CFrame.new(at))
	local colour = Config.RarityColor[rarity]
	for _, d in model:GetDescendants() do
		if d.Name == "Glow" and (d:IsA("BasePart") or d:IsA("Light")) then
			d.Color = colour
		elseif d:IsA("ParticleEmitter") then
			d.Color = ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.4))
		end
	end
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Id", id)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Expires", now() + Config.Lifetime)
	model:SetAttribute("Home", at)
	model.Parent = folder
	live[model] = { kind = kind, id = id, rarity = rarity, expires = now() + Config.Lifetime }
end

-- Called by Zombies when one dies.
function Drops.onKill(zombie: Model)
	-- a boss's summons drop nothing (no farming the Hollow)
	if zombie:GetAttribute("Summoned") or os.clock() < blastUntil or dropped >= Config.MaxPerRound or workspace:GetAttribute("GameState") ~= "Playing" then
		return
	end
	local roll = rng:NextNumber()
	local kind
	if roll < Config.PowerUpChance then
		kind = "PowerUp"
	elseif roll < Config.PowerUpChance + Config.BoostChance then
		kind = "Boost"
	else
		return
	end
	local at = dropSpot(zombie)
	if not at then
		return
	end
	dropped += 1
	if kind == "PowerUp" then
		local id = rollPowerUp()
		Drops.spawn(kind, id, Config.PowerUps[id].Rarity, at)
	else
		Drops.spawn(kind, rollBoost(), rollRarity(), at)
	end
end

-- Boss kill: a guaranteed top-rarity boost, a Full Load (user 2026-11-26: always ammo after a boss) and one other power-up,
-- side by side where he fell.
function Drops.reward(at: Vector3)
	local side = Vector3.new(2.5, 0, 0)
	Drops.spawn("Boost", rollBoost(), BossConfig.Drop, onGround(at - side))
	Drops.spawn("PowerUp", "FullLoad", Config.PowerUps.FullLoad.Rarity, onGround(at + Vector3.new(0, 0, 2.5)))
	local id = rollPowerUp()
	for _ = 1, 8 do
		if id ~= "FullLoad" then
			break
		end
		id = rollPowerUp()
	end
	if id ~= "FullLoad" then
		Drops.spawn("PowerUp", id, Config.PowerUps[id].Rarity, onGround(at + side))
	end
end

local function boostEffect(id: string, rarity: string)
	local b = Config.Boosts[id]
	local v = b.Values[RANK[rarity]]
	if b.Op == "add" then
		return { b.Stat, "add", v }, v
	elseif b.Op == "less" then
		return { b.Stat, "mul", 1 - v / 100 }, v
	end
	return { b.Stat, "mul", 1 + v / 100 }, v
end

local function everyone(fn)
	for _, p in Survivors.list() do
		fn(p)
	end
end

local function blastWave()
	blastUntil = os.clock() + 1
	for _, z in workspace.Zombies:GetChildren() do
		local hum = z:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			if z:GetAttribute("Boss") ~= nil then
				-- (user 2026-12-04: "nuke perk shouldn't kill bosses") a boss only takes a chip, never the last of it
				if not z:GetAttribute("Invulnerable") then
					hum.Health = math.max(1, hum.Health - hum.MaxHealth * Config.BlastBossChip)
				end
			else
				hum.Health = 0
			end
		end
	end
	everyone(function(p)
		Survivors.addPoints(p, Config.BlastPoints)
	end)
end

local function powerUp(id: string)
	local p = Config.PowerUps[id]
	if p.Duration > 0 then
		workspace:SetAttribute("PowerUp" .. id, now() + p.Duration)
	end
	if id == "FullLoad" then
		everyone(Combat.fillAmmo)
	elseif id == "BlastWave" then
		blastWave()
	elseif id == "BoardUp" then
		Windows.repairAll()
		everyone(function(pl)
			Survivors.addPoints(pl, Config.BoardPoints)
		end)
	elseif id == "CashDrop" then
		everyone(function(pl)
			Survivors.addPoints(pl, Config.CashPoints)
		end)
	elseif id == "Clearance" then
		Unlocks.setSale(Config.SaleMult)
		local ends = now() + p.Duration
		task.delay(p.Duration, function()
			if (workspace:GetAttribute("PowerUpClearance") or 0) <= ends then
				Unlocks.setSale(1)
			end
		end)
	end
end

local function pickUp(player: Player, model: Model, d)
	live[model] = nil
	model:Destroy()
	local rank = RANK[d.rarity]
	if d.kind == "Boost" then
		local effect, value = boostEffect(d.id, d.rarity)
		Upgrades.addBoost(player, effect)
		Daily.add(player, "Boost", 1)
		Remotes.get("DropPicked"):FireClient(player, {
			kind = "Boost", id = d.id, name = "PERMANENT BOOST", desc = Config.Boosts[d.id].Text:format(value),
			rarity = d.rarity, rarityRank = rank, by = player,
		})
	else
		local p = Config.PowerUps[d.id]
		powerUp(d.id)
		Daily.add(player, "PowerUp", 1, { id = d.id })
		Remotes.get("DropPicked"):FireAllClients({
			kind = "PowerUp", id = d.id, name = p.Name, desc = p.Text, rarity = d.rarity, rarityRank = rank,
			duration = p.Duration, by = player,
		})
	end
end

local function tick()
	local t = now()
	for model, d in live do
		if t >= d.expires or not model.Parent then
			live[model] = nil
			model:Destroy()
		else
			local at = model:GetAttribute("Home")
			for _, player in Survivors.list() do
				local _, root = Survivors.standing(player)
				if root and (root.Position - at).Magnitude <= Config.PickupRadius + 1.5 then
					pickUp(player, model, d)
					break
				end
			end
		end
	end
end

-- New round: the per-round cap resets.
function Drops.newRound()
	dropped = 0
end

-- New match / game over: nothing on the ground, nothing running.
function Drops.reset()
	for model in live do
		model:Destroy()
	end
	table.clear(live)
	dropped = 0
	for id in Config.PowerUps do
		workspace:SetAttribute("PowerUp" .. id, nil)
	end
	Unlocks.setSale(1)
end

function Drops.start()
	folder = workspace:FindFirstChild("Drops") or Instance.new("Folder")
	folder.Name = "Drops"
	folder.Parent = workspace
	-- boosts are lost on death
	local function watch(player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid").Died:Connect(function()
				Upgrades.clearBoosts(player)
			end)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	-- dev toggle: Workspace attr DevDrops = "Boost:Speed:Epic" / "PowerUp:OneShot" drops one at the first player
	workspace:GetAttributeChangedSignal("DevDrops"):Connect(function()
		local spec = workspace:GetAttribute("DevDrops")
		if typeof(spec) ~= "string" or spec == "" then
			return
		end
		workspace:SetAttribute("DevDrops", nil)
		local kind, id, rarity = table.unpack(spec:split(":"))
		local player = Survivors.list()[1]
		if not player then
			return
		end
		local _, root = Survivors.standing(player)
		if root and (kind == "Boost" and Config.Boosts[id] or kind == "PowerUp" and Config.PowerUps[id]) then
			rarity = kind == "PowerUp" and Config.PowerUps[id].Rarity or (RANK[rarity or ""] and rarity) or rollRarity()
			Drops.spawn(kind, id, rarity, onGround(root.Position + root.CFrame.LookVector * 8))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			tick()
		end
	end)
end

return Drops
