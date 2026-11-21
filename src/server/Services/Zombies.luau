-- Zombie spawning and the per-round count (ZombiesLeft).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Zombies)
local Rounds = require(ReplicatedStorage.Shared.Config.Rounds)
local ZombieFolder = script.Parent.Parent.Zombie
local Rig = require(ZombieFolder.Rig)
local Anim = require(ZombieFolder.Anim)
local Brain = require(ZombieFolder.Brain)
local Gore = require(ZombieFolder.Gore)
local Windows = require(script.Parent.Windows)
local Physics = require(script.Parent.Physics)
local Unlocks = require(script.Parent.Unlocks)
local Drops = require(script.Parent.Drops)

local rng = Random.new()

local Zombies = {}
local alive, left = 0, 0
local folder

local function setLeft(n: number)
	left = n
	workspace:SetAttribute("ZombiesLeft", n)
end

local function pickType(round: number): string
	local total, pool = 0, {}
	for kind, t in Config.Types do
		if round >= t.FromRound then
			total += t.Weight
			table.insert(pool, { kind, t.Weight })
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

local function onDeath(zombie: Model)
	alive -= 1
	setLeft(math.max(0, left - 1))
	Drops.onKill(zombie)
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

local function spawnOne(round: number)
	local point, w = pickSpawn()
	local kind = pickType(round)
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
	task.spawn(Brain.run, zombie, w, { damage = t.Damage, tearTime = t.TearTime or Config.TearTime, relocate = relocate }, anim)
end

-- Spawns this round's horde; returns once it's all dead or nobody is left alive.
function Zombies.runRound(round: number, players: number, anyAlive: () -> boolean)
	local toSpawn = Rounds.count(round, players)
	setLeft(toSpawn)
	while (toSpawn > 0 or alive > 0) and anyAlive() do
		if toSpawn > 0 and alive < Rounds.MaxAlive then
			toSpawn -= 1
			alive += 1
			spawnOne(round)
			task.wait(Rounds.spawnDelay(round))
		else
			task.wait(0.25)
		end
	end
end

function Zombies.clear()
	folder:ClearAllChildren()
	alive = 0
	setLeft(0)
end

function Zombies.start()
	folder = workspace:FindFirstChild("Zombies") or Instance.new("Folder")
	folder.Name = "Zombies"
	folder.Parent = workspace
	Rig.start()
end

return Zombies
