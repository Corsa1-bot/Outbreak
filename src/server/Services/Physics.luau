-- Collision groups: players pass through each other, zombies don't clog, gibs only hit the world.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local Physics = {}

local function set(model: Instance, group: string)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end
Physics.set = set

function Physics.start()
	for _, g in { "Players", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost", "Shot", "BulletPass" } do
		PhysicsService:RegisterCollisionGroup(g)
	end
	-- "Shot": no parts live in it; player bullet/knife casts use it (RaycastParams.CollisionGroup) so they hit
	-- what a Default cast hits PLUS the boss's Ghost body (a Default cast skips Ghost, so the boss was unhittable)
	PhysicsService:CollisionGroupSetCollidable("Shot", "PlayerWall", false)
	-- "BulletPass": map decor bullets fly through (chain-link, railings, glass, thin dressing, wall colliders);
	-- bodies still collide with it. BuildLevel2 assigns it, so it survives map rebuilds.
	PhysicsService:CollisionGroupSetCollidable("Shot", "BulletPass", false)
	-- the boss's body parts: only its root box collides, so its bulk never snags door frames or ceilings
	for _, g in { "Default", "Players", "Zombies", "Gibs", "Climbing", "PlayerWall", "Ghost" } do
		PhysicsService:CollisionGroupSetCollidable("Ghost", g, false)
	end
	-- invisible map-edge walls only stop players
	for _, g in { "Default", "Zombies", "Gibs", "Climbing", "PlayerWall" } do
		PhysicsService:CollisionGroupSetCollidable("PlayerWall", g, false)
	end
	local walls = workspace.Map.Level1:FindFirstChild("PlayerWalls")
	if walls then
		set(walls, "PlayerWall")
	end
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Zombies", "Zombies", false)
	-- zombies stop at arm's reach on their own; touching players let them climb onto heads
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
