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
	task.delay(Config.CorpseTime, function()
		zombie:Destroy()
	end)
	Gore.ragdoll(zombie, zombie:GetAttribute("KillDir"), zombie:FindFirstChild(zombie:GetAttribute("KillPart") or ""))
end

local function spawnOne(round: number)
	-- only zones the players have opened (window zombies + the forecourt road/tree-line edges)
	local spawns = {}
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		if Unlocks.isOpen(s:GetAttribute("Zone")) then
			table.insert(spawns, s)
		end
	end
	local point = spawns[rng:NextInteger(1, #spawns)]
	local w = point:GetAttribute("Window") and Windows.get(point:GetAttribute("Window"))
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

	local height = hum.HipHeight + root.Size.Y / 2
	local at = point.Position + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
	local facing = w and w.outside.Position or workspace.Map.Level1.PlayerSpawn.Position
	zombie:PivotTo(CFrame.lookAt(at, Vector3.new(facing.X, at.Y, facing.Z)) - Vector3.new(0, at.Y - height, 0))
	Physics.set(zombie, "Zombies")
	zombie.Parent = folder
	root:SetNetworkOwner(nil)

	local anim = Anim.new(zombie, speed ~= "Walk")
	hum.Died:Once(function()
		onDeath(zombie)
	end)
	task.spawn(Brain.run, zombie, w, { damage = t.Damage, tearTime = t.TearTime or Config.TearTime }, anim)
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
