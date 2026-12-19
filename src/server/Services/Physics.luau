-- Collision groups: players pass through each other, zombies don't clog, gibs only hit the world.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local BulletPass = require(game:GetService("ReplicatedStorage").Shared.Modules.BulletPass)
local ZombiePass = require(game:GetService("ReplicatedStorage").Shared.Modules.ZombiePass)
local RowFill = require(script.Parent.Parent.Zombie.RowFill)
local PerchCaps = require(script.Parent.Parent.Zombie.PerchCaps)

local Physics = {}

local function set(model: Instance, group: string)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			-- a zombie's chest blocker keeps its own group while it is up and about
			d.CollisionGroup = (d.Name == "Blocker" and group == "Zombies") and "ZombieBlock" or group
		end
	end
end
Physics.set = set

function Physics.start()
	for _, g in { "Players", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost", "Shot", "BulletPass", "ZombieBlock", "ZombiePass", "PassAll", "ZombieSight", "BossRoot", "BossPass", "BossPassShot", "ZombieOnly" } do
		PhysicsService:RegisterCollisionGroup(g)
	end
	-- "Shot": no parts live in it; player bullet/knife casts use it (RaycastParams.CollisionGroup) so they hit
	-- what a Default cast hits PLUS the boss's Ghost body (a Default cast skips Ghost, so the boss was unhittable)
	PhysicsService:CollisionGroupSetCollidable("Shot", "PlayerWall", false)
	-- "BulletPass": fences, rails, glass, dressing, the v2 walls mesh (Modules/BulletPass); shots fly through
	PhysicsService:CollisionGroupSetCollidable("Shot", "BulletPass", false)
	PhysicsService:CollisionGroupSetCollidable("Shot", "Gibs", false) -- loose limbs/chunks never eat a bullet
	-- the boss's body parts: only its root box collides, so its bulk never snags door frames or ceilings
	for _, g in { "Default", "Players", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost" } do
		PhysicsService:CollisionGroupSetCollidable("Ghost", g, false)
	end
	-- "ZombieBlock": a narrow column inside each zombie (chest width); it stops players, nothing else
	for _, g in { "Default", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost", "Shot", "BulletPass", "ZombieBlock" } do
		PhysicsService:CollisionGroupSetCollidable("ZombieBlock", g, false)
	end
	-- invisible map-edge walls only stop players
	for _, g in { "Default", "Zombies", "Gibs", "Climbing", "PlayerWall" } do
		PhysicsService:CollisionGroupSetCollidable("PlayerWall", g, false)
	end
	-- (same as Default against the others below)
	PhysicsService:CollisionGroupSetCollidable("BulletPass", "PlayerWall", false)
	PhysicsService:CollisionGroupSetCollidable("BulletPass", "Ghost", false)
	BulletPass.apply(workspace.Map.Level1.Structure)
	-- "NavRamp" (Map 3's hidden flight ramps, Build/BuildLab): baked into the navmesh, collides with nothing
	if not PhysicsService:IsCollisionGroupRegistered("NavRamp") then
		PhysicsService:RegisterCollisionGroup("NavRamp")
	end
	for _, g in PhysicsService:GetRegisteredCollisionGroups() do
		PhysicsService:CollisionGroupSetCollidable("NavRamp", g.name, false)
	end
	-- props zombies slip through when they clip them (Modules/ZombiePass): ZombiePass = Default without Zombies, PassAll =
	-- BulletPass without Zombies; ZombieSight = what the walkers' sight casts meet (the world + those props, no bodies)
	for _, g in { "Zombies", "Ghost", "ZombieBlock" } do
		PhysicsService:CollisionGroupSetCollidable("ZombiePass", g, false)
		PhysicsService:CollisionGroupSetCollidable("PassAll", g, false)
	end
	for _, g in { "Shot", "PlayerWall" } do
		PhysicsService:CollisionGroupSetCollidable("PassAll", g, false)
	end
	for _, g in { "Players", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost", "Shot", "ZombieBlock", "ZombieSight" } do
		PhysicsService:CollisionGroupSetCollidable("ZombieSight", g, false)
	end
	-- "BossRoot": the boss's one colliding box meets only the map (walls, floors, fences); other zombies, players, gibs and
	-- the props walkers slip through no longer wedge him (user 2026-12-02: "bosses get stuck a lot ... more collision ignore")
	for _, g in { "Players", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost", "ZombieBlock", "ZombiePass", "PassAll", "ZombieSight", "BossRoot", "BossPass", "BossPassShot" } do
		PhysicsService:CollisionGroupSetCollidable("BossRoot", g, false)
	end
	-- "BossPass" = Default and "BossPassShot" = BulletPass for everyone but BossRoot (Modules/ZombiePass.applyBoss)
	for _, g in { "Ghost", "ZombieBlock", "PlayerWall" } do
		PhysicsService:CollisionGroupSetCollidable("BossPass", g, false)
		PhysicsService:CollisionGroupSetCollidable("BossPassShot", g, false)
	end
	for _, g in { "Shot", "PlayerWall" } do
		PhysicsService:CollisionGroupSetCollidable("BossPassShot", g, false)
	end
	local lastStop = workspace.Map.Level1.Structure:FindFirstChild("LastStop")
	if lastStop then
		ZombiePass.apply(lastStop)
		ZombiePass.applyBoss(lastStop)
	end
	-- "ZombieOnly": invisible fillers that stop walkers (and their sight casts) only (Zombie/RowFill: the gaps between pew
	-- and bench rows, user 2026-12-14). Default casts and loose parts pass too, so items and Default rays never meet them.
	for _, g in { "Default", "Players", "Gibs", "Climbing", "PlayerWall", "Ghost", "Shot", "BulletPass", "ZombieBlock", "ZombiePass", "PassAll", "BossPass", "BossPassShot", "ZombieOnly" } do
		PhysicsService:CollisionGroupSetCollidable("ZombieOnly", g, false)
	end
	local structure = workspace.Map.Level1.Structure
	local ok, err = pcall(RowFill.build, structure, structure)
	if not ok then
		warn("[Physics] row fillers failed:", err)
	end
	ok, err = pcall(PerchCaps.build, structure) -- caps on perches out of every zombie's reach (Zombie/PerchCaps)
	if not ok then
		warn("[Physics] perch caps failed:", err)
	end
	local walls = workspace.Map.Level1:FindFirstChild("PlayerWalls")
	if walls then
		set(walls, "PlayerWall")
	end
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Zombies", "Zombies", false)
	-- only the chest blocker touches players (full bodies let them climb onto heads)
	PhysicsService:CollisionGroupSetCollidable("Zombies", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Gibs", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Gibs", "Zombies", false)
	PhysicsService:CollisionGroupSetCollidable("Gibs", "Gibs", false)
	for _, g in { "Players", "Zombies", "Gibs", "Climbing" } do
		PhysicsService:CollisionGroupSetCollidable("Climbing", g, false)
	end

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(char)
			set(char, "Players")
			char.DescendantAdded:Connect(function(d)
				if d:IsA("BasePart") then
					d.CollisionGroup = "Players"
				end
			end)
		end)
	end)
end

return Physics
