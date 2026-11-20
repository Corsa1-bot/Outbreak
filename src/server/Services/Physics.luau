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
	for _, g in { "Players", "Zombies", "Gibs", "Climbing" } do
		PhysicsService:RegisterCollisionGroup(g)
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
