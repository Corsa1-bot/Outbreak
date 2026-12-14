-- Players in the match: who is alive, downed or standing, damage taken, revives, health regen, points.
-- A killing blow puts you DOWN (contract "Round 4"): teammates revive you, or you bleed out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Upgrades = require(script.Parent.Upgrades)
local Daily = require(script.Parent.Daily)

local REGEN_DELAY = 4
local REGEN_RATE = 40

local Survivors = {}
local playing = {}
local lastHurt = {}
local lastStandUsed = {}

function Survivors.add(player)
	playing[player] = true
	player:SetAttribute("Downed", false)
	player:SetAttribute("BeingRevived", false)
	Survivors.resetSkills(player) -- a new match: Second Wind is back
end

function Survivors.remove(player)
	playing[player] = nil
	lastHurt[player] = nil
end

function Survivors.isPlaying(player): boolean
	return playing[player] == true
end

function Survivors.list(): { Player }
	local list = {}
	for p in playing do
		table.insert(list, p)
	end
	return list
end

-- Humanoid + root of a living survivor (downed counts as alive), else nil.
function Survivors.body(player)
	local char = playing[player] and player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return hum, root
	end
	return nil
end

-- Alive and on their feet: what zombies hunt and what can revive.
function Survivors.standing(player)
	if player:GetAttribute("Downed") then
		return nil
	end
	return Survivors.body(player)
end

function Survivors.anyAlive(): boolean
	for p in playing do
		if Survivors.body(p) then
			return true
		end
	end
	return false
end

function Survivors.anyStanding(): boolean
	for p in playing do
		-- (a player Second Wind is about to stand back up counts: the match must not end in those 3 s)
		if Survivors.standing(p) or p:GetAttribute("SecondWindPending") or p:GetAttribute("DefibPending") then
			return true
		end
	end
	return false
end

local function clearDown(player)
	player:SetAttribute("Downed", false)
	player:SetAttribute("BeingRevived", false)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local prompt = root and root:FindFirstChild("Revive")
	if prompt then
		prompt:Destroy()
	end
end

-- Back on your feet (teammate revive, or the round ended with you down).
function Survivors.revive(player)
	local hum = Survivors.body(player)
	if not hum or not player:GetAttribute("Downed") then
		return
	end
	clearDown(player)
	hum.Health = hum.MaxHealth * Config.ReviveHealth
	hum.WalkSpeed = player:GetAttribute("BaseWalkSpeed") or Config.WalkSpeed
end

local secondWindUsed = {} -- [player] = true once Second Wind has stood them up this match
function Survivors.resetSkills(player)
	secondWindUsed[player] = nil
end

-- a teammate with Field Medic nearby makes revives quicker (the prompt is shared, so the best one in the match counts)
local function reviveTime(): number
	for _, p in Survivors.list() do
		if Survivors.standing(p) and Upgrades.stat(p, "FieldMedic") > 0 then
			return Config.ReviveTime * 0.6
		end
	end
	return Config.ReviveTime
end

local function goDown(player, hum, root)
	hum.Health = 1
	player:SetAttribute("Downed", true)
	Daily.down(player)
	player:SetAttribute("DownedUntil", workspace:GetServerTimeNow() + Config.BleedOut)
	-- Combat swaps to the pistol (or first gun) when Downed turns on
	player:SetAttribute("Reloading", false)
	hum.WalkSpeed = (player:GetAttribute("BaseWalkSpeed") or Config.WalkSpeed) * 0.25

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Revive"
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = "REVIVE"
	prompt.ObjectText = player.DisplayName
	prompt.HoldDuration = reviveTime()
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", "Revive")
	prompt:SetAttribute("Label", "REVIVE")
	prompt:SetAttribute("Cost", 0)
	prompt.PromptButtonHoldBegan:Connect(function(reviver)
		if reviver ~= player then
			player:SetAttribute("BeingRevived", true)
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function()
		player:SetAttribute("BeingRevived", false)
	end)
	prompt.Triggered:Connect(function(reviver)
		if reviver ~= player and Survivors.standing(reviver) then
			Survivors.revive(player)
			Daily.add(reviver, "Revive", 1)
			local medic = Upgrades.stat(reviver, "FieldMedic") > 0
			local h = Survivors.body(player)
			if medic and h then
				h.Health = h.MaxHealth -- Field Medic: back up at full health
			end
			if medic and Upgrades.stat(reviver, "BossWeakMult") > 1 then
				player:SetAttribute("SpotterUntil", workspace:GetServerTimeNow() + 30) -- Spotter synergy
			end
		end
	end)
	prompt.Parent = root
	-- Second Wind: once per match, back up on your own after 3 s
	if Upgrades.stat(player, "SecondWind") > 0 and not secondWindUsed[player] then
		secondWindUsed[player] = true
		player:SetAttribute("SecondWindPending", true)
		task.delay(3, function()
			player:SetAttribute("SecondWindPending", nil)
			if player:GetAttribute("Downed") then
				Survivors.revive(player)
			end
		end)
	elseif player:GetAttribute("Defib") then
		-- Defibrillator (Services/Pickups, Config/Items.Defib; every map): a one-time self-revive, used up here. DefibAt =
		-- the shock (client World/AsylumFX: the jolt, the flash, the zap)
		local cfg = require(ReplicatedStorage.Shared.Config.Items).Defib
		player:SetAttribute("DefibPending", true)
		task.delay(cfg.Delay, function()
			player:SetAttribute("DefibPending", nil)
			local h = Survivors.body(player)
			if h and player:GetAttribute("Downed") and player:GetAttribute("Defib") then
				player:SetAttribute("Defib", nil)
				player:SetAttribute("DefibAt", workspace:GetServerTimeNow())
				Survivors.revive(player)
				h.Health = h.MaxHealth * cfg.Health
			end
		end)
	end
end

-- quiet: no PlayerHurt (no blood screen / hit marker), for damage over time that has its own screen (Services/Gas)
-- source: "boss" for a boss's attacks (Bulwark)
function Survivors.hurt(player, damage: number, from: Vector3, quiet: boolean?, source: string?)
	local hum, root = Survivors.standing(player)
	if not hum or workspace:GetAttribute("Frozen") then -- admin FREEZE ROUND: nothing hurts
		return
	end
	lastHurt[player] = os.clock()
	damage *= Upgrades.stat(player, "DamageTakenMult")
	if source == "boss" then
		damage *= Upgrades.stat(player, "BossDamageTakenMult")
	end
	if (player:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow() then
		damage *= player:GetAttribute("StunnedMult") or 1 -- run down by the Boulder (Zombie/Boss charge): every hit hurts more
	end
	if player:GetAttribute("DevGod") then -- server-set only (Studio command bar or admin /god)
		return
	end
	if player.Character:FindFirstChildOfClass("ForceField") then
		return -- spawn protection (Services/Revive: 3 s after a paid revive)
	end
	if damage >= hum.Health and Upgrades.stat(player, "LastStand") > 0 and not lastStandUsed[player] then
		lastStandUsed[player] = true
		damage = hum.Health - 1
	end
	if not quiet then
		Remotes.get("PlayerHurt"):FireClient(player, { damage = damage, from = from })
	end
	if damage >= hum.Health then
		goDown(player, hum, root)
	else
		hum.Health -= damage
	end
end

function Survivors.heal(player, amount: number)
	local hum = Survivors.standing(player)
	if hum and amount > 0 then
		hum.Health = math.min(hum.MaxHealth, hum.Health + amount)
	end
end

-- New round: last stands come back, anyone still down gets up.
function Survivors.newRound()
	table.clear(lastStandUsed)
	for p in playing do
		Survivors.revive(p)
	end
end

function Survivors.addPoints(player, amount: number)
	if amount > 0 then
		player:SetAttribute("RunPoints", (player:GetAttribute("RunPoints") or 0) + amount)
	end
	if amount > 0 and (workspace:GetAttribute("PowerUpDoubleTake") or 0) > workspace:GetServerTimeNow() then
		amount *= 2 -- Double Take drop
	end
	if amount > 0 then
		-- every point credited this run, doubles included (Config/EndGame: what an END GAME may bank)
		player:SetAttribute("RunGain", (player:GetAttribute("RunGain") or 0) + amount)
	end
	player:SetAttribute("Points", (player:GetAttribute("Points") or 0) + amount)
	if amount > 0 then
		Daily.add(player, "Earn", amount)
	end
end

function Survivors.start()
	Players.PlayerRemoving:Connect(Survivors.remove)
	task.spawn(function()
		while true do
			local dt = task.wait(0.2)
			for p in playing do
				local hum = Survivors.body(p)
				if hum and p:GetAttribute("Downed") and (workspace:GetAttribute("Frozen") or p:GetAttribute("BeingRevived")) then
					-- frozen, or a teammate is mid-revive (user 2026-12-03: "when being revived the death timer should pause"):
					-- the bleed-out clock holds, so the on-screen timer stops and a cancelled revive picks up where it was
					p:SetAttribute("DownedUntil", (p:GetAttribute("DownedUntil") or 0) + dt)
				elseif hum and p:GetAttribute("Downed") then
					-- bleed out (the timer holds while someone is mid-revive)
					if not p:GetAttribute("BeingRevived") and workspace:GetServerTimeNow() > (p:GetAttribute("DownedUntil") or 0) then
						clearDown(p)
						hum.Health = 0
					end
				elseif hum then
					local delay = REGEN_DELAY + Upgrades.stat(p, "RegenDelayAdd")
					if hum.Health < hum.MaxHealth and os.clock() - (lastHurt[p] or 0) > delay then
						hum.Health = math.min(hum.MaxHealth, hum.Health + REGEN_RATE * Upgrades.stat(p, "RegenRateMult") * dt)
					end
				end
			end
		end
	end)
end

return Survivors
