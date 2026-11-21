-- Zombie spawning and the per-round count (ZombiesLeft).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Zombies)
local Rounds = require(ReplicatedStorage.Shared.Config.Rounds)
local ZombieFolder = script.Parent.Parent.Zombie
local Rig = require(ZombieFolder.Rig)
local Anim = require(ZombieFolder.Anim)
local Brain = require(ZombieFolder.Brain)
local Gore = require(ZombieFolder.Gore)
local BossBrain = require(ZombieFolder.Boss)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local Survivors = require(script.Parent.Survivors)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Windows = require(script.Parent.Windows)
local Physics = require(script.Parent.Physics)
local Unlocks = require(script.Parent.Unlocks)
local Drops = require(script.Parent.Drops)

local rng = Random.new()

local Zombies = {}
local alive, left = 0, 0
local skipping = false
local folder

local function setLeft(n: number)
	left = n
	workspace:SetAttribute("ZombiesLeft", n)
end

local function pickType(round: number): string
	local total, pool = 0, {}
	for kind, t in Config.Types do
		if round >= t.FromRound then
			-- a new type eases in over its first three rounds
			local weight = t.Weight * math.min(1, (round - t.FromRound + 1) / 3)
			total += weight
			table.insert(pool, { kind, weight })
		end
	end
	local roll = rng:NextNumber(0, total)
	for _, entry in pool do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return "Walker"
end

-- Bloater: swells for a beat, then bursts; everyone close takes damage (less toward the edge).
local function burst(zombie: Model, b)
	local root = zombie:FindFirstChild("UpperTorso") or zombie:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local pos = root.Position
	Remotes.get("ZombieFX"):FireAllClients({ kind = "Burst", pos = pos, radius = b.Radius, zombie = zombie })
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		local d = r and (r.Position - pos).Magnitude
		if d and d < b.Radius and not ZombieUtil.blocked(pos, r.Position) then
			Survivors.hurt(p, b.Damage * math.max(0.3, 1 - d / b.Radius), pos)
		end
	end
end

local function onDeath(zombie: Model)
	alive -= 1
	setLeft(math.max(0, left - 1))
	Drops.onKill(zombie)
	local t = Config.Types[zombie.Name]
	if t and t.Burst then
		task.delay(t.Burst.Delay, burst, zombie, t.Burst)
	end
	task.delay(Config.CorpseTime, function()
		zombie:Destroy()
	end)
	Gore.ragdoll(zombie, zombie:GetAttribute("KillDir"), zombie:FindFirstChild(zombie:GetAttribute("KillPart") or ""))
end

-- A spawn point in a zone the players have opened (window zombies + the forecourt road/tree-line edges).
local function pickSpawn()
	local spawns = {}
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		if Unlocks.isOpen(s:GetAttribute("Zone")) then
			table.insert(spawns, s)
		end
	end
	local point = spawns[rng:NextInteger(1, #spawns)]
	return point, point:GetAttribute("Window") and Windows.get(point:GetAttribute("Window"))
end

-- Where a zombie stands at a spawn point: on the ground, facing its window (or the map).
local function standAt(point: BasePart, w, height: number): CFrame
	local at = point.Position + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
	local facing = w and w.outside.Position or workspace.Map.Level1.PlayerSpawn.Position
	return CFrame.lookAt(at, Vector3.new(facing.X, at.Y, facing.Z)) - Vector3.new(0, at.Y - height, 0)
end

local function spawnOne(round: number, kind: string?)
	local point, w = pickSpawn()
	kind = kind or pickType(round)
	local t = Config.Types[kind]

	local zombie = Rig.make(kind)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local health = Rounds.health(round) * t.HealthMult
	hum.MaxHealth = health
	hum.Health = health
	zombie:SetAttribute("MaxHealth", health)
	local speed = t.Speed or Rounds.speed(round)
	hum.WalkSpeed = Config.Speeds[speed]

	if t.Helmet then
		zombie:SetAttribute("Helmet", true)
	end
	zombie:PivotTo(standAt(point, w, hum.HipHeight + root.Size.Y / 2))
	Physics.set(zombie, "Zombies")
	zombie.Parent = folder
	root:SetNetworkOwner(nil)

	local anim = Anim.new(zombie, speed ~= "Walk")
	hum.Died:Once(function()
		onDeath(zombie)
	end)
	local function relocate()
		local p, win = pickSpawn()
		return standAt(p, win, hum.HipHeight + root.Size.Y / 2), win
	end
	local stats = {
		damage = t.Damage,
		tearTime = t.TearTime or Config.TearTime,
		reach = t.Reach,
		crawlSpeed = Config.Speeds.Crawl * (t.CrawlMult or 1),
		crawlDamage = t.CrawlDamage,
		relocate = relocate,
	}
	task.spawn(Brain.run, zombie, w, stats, anim)
	return zombie
end

-- Boss tier for a round (1 at round 5, 2 at 10...), nil on normal rounds.
function Zombies.bossTier(round: number): number?
	return round % BossConfig.Every == 0 and round // BossConfig.Every or nil
end

-- The boss comes in from the road if that's open, else outside a window.
local function spawnBoss(tier: number, players: number)
	local point, w = pickSpawn()
	for _ = 1, 12 do
		if not w then
			break
		end
		point, w = pickSpawn()
	end
	BossBrain.spawn({
		tier = tier,
		players = players,
		window = w,
		at = function(height)
			return standAt(point, w, height)
		end,
		relocate = function()
			local p, win = pickSpawn()
			return standAt(p, win, 0) + Vector3.new(0, 6, 0), win
		end,
		onDead = function(model)
			alive -= 1
			setLeft(math.max(0, left - 1))
			local root = model:FindFirstChild("HumanoidRootPart")
			Drops.reward(root and root.Position or workspace.Map.Level1.PlayerSpawn.Position)
		end,
	})
end

-- Spawns this round's horde; returns once it's all dead or nobody is left alive.
function Zombies.runRound(round: number, players: number, anyAlive: () -> boolean)
	local toSpawn = Rounds.count(round, players)
	local tier = Zombies.bossTier(round)
	if tier then
		toSpawn = math.floor(toSpawn * BossConfig.HordeMult)
		alive += 1
		setLeft(toSpawn + 1)
		spawnBoss(tier, players)
		task.wait(BossConfig.Roar + 1) -- let the entrance land before the horde
	else
		setLeft(toSpawn)
	end
	while (toSpawn > 0 or alive > 0) and anyAlive() do
		if skipping then
			toSpawn = 0
			if alive > 0 then
				Zombies.clear()
			end
		end
		if toSpawn > 0 and alive < Rounds.MaxAlive then
			toSpawn -= 1
			alive += 1
			spawnOne(round)
			task.wait(Rounds.spawnDelay(round))
		else
			task.wait(0.25)
		end
	end
	skipping = false -- a dev skip asked for during the round-start card ends this round too
end

function Zombies.clear()
	folder:ClearAllChildren()
	alive = 0
	setLeft(0)
end

-- Dev (Studio): end this round now (Workspace attr DevRound picks the next one, see Match).
function Zombies.skipRound()
	skipping = true
	Zombies.clear()
end

-- Dev (Studio): Workspace attr DevSpawn = "<Type>" or "<Type>:Crawler" spawns one now.
local function devSpawn()
	local spec = workspace:GetAttribute("DevSpawn")
	workspace:SetAttribute("DevSpawn", nil)
	local kind, crawler = string.match(spec or "", "^(%a+):?(%a*)$")
	if workspace:GetAttribute("GameState") ~= "Playing" then
		return
	elseif kind == "Boss" then
		alive += 1
		setLeft(left + 1)
		spawnBoss(tonumber(crawler) or 1, #Survivors.list())
		return
	elseif not kind or not Config.Types[kind] then
		return
	end
	alive += 1
	setLeft(left + 1)
	local zombie = spawnOne(math.max(1, workspace:GetAttribute("Round") or 1), kind)
	if crawler == "Crawler" then
		task.wait(0.5)
		Gore.sever(zombie, math.random() < 0.5 and "LeftLowerLeg" or "RightUpperLeg", -zombie:GetPivot().LookVector)
	end
end

function Zombies.start()
	if game:GetService("RunService"):IsStudio() then
		workspace:GetAttributeChangedSignal("DevSpawn"):Connect(function()
			if workspace:GetAttribute("DevSpawn") then
				task.spawn(devSpawn)
			end
		end)
	end
	folder = workspace:FindFirstChild("Zombies") or Instance.new("Folder")
	folder.Name = "Zombies"
	folder.Parent = workspace
	Rig.start()
end

return Zombies
