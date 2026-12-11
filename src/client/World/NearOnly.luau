-- Heavy dressing is drawn only where it can be seen: the shop's shelves and coolers from in and round the shop, the pool
-- terrace's furniture from everywhere but the west of the map (the car wash hides it). Looks only: collision stays.
local RunService = game:GetService("RunService")

local GROUPS = {
	{ Folder = "Shop", Pattern = "^Loot", Seen = function(at) return (at - Vector3.new(0, 4, 30)).Magnitude < 74 end },
	{ Folder = "Pool", Pattern = "^StringLights$|^SunBeds$|^DeckTable$|^LifeChair$|^TerraceDeck$", Seen = function(at) return at.X > 10 or at.Y > 14 end },
}

local NearOnly = {}

function NearOnly.start()
	local structure = workspace:WaitForChild("Map"):WaitForChild("Level1"):WaitForChild("Structure")
	local stop = structure:WaitForChild("LastStop", 10) -- only Last Stop has these groups (Map 2 has none)
	if not stop then
		return
	end
	for _, g in GROUPS do
		g.folder = stop:WaitForChild(g.Folder)
		g.patterns = string.split(g.Pattern, "|")
		g.on = true
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.4 then
			return
		end
		acc = 0
		local at = workspace.CurrentCamera.CFrame.Position
		for _, g in GROUPS do
			local on = g.Seen(at)
			if on ~= g.on then
				g.on = on
				for _, m in g.folder:GetChildren() do
					for _, pattern in g.patterns do
						if m.Name:match(pattern) then
							for _, p in m:GetChildren() do
								if p:IsA("BasePart") then
									p.LocalTransparencyModifier = on and 0 or 1
								end
							end
							break
						end
					end
				end
			end
		end
	end)
end

return NearOnly
