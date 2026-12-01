-- Ceilings you can't jump through (user 2026-12-01: "players can jump up and noclip through certain ceilings").
-- The grid ceilings get solid slabs on the server (Services/CeilingCaps); this covers the rooms with only a roof
-- mesh overhead, which is thin (0.3 studs) so a hard jump or a slam hop can tunnel through it. Every physics step,
-- before the step, the local character's head is cast up against the roofs; when it is about to reach one (with this
-- step's rise) the upward speed is stopped, and a head already in it is put back under. Client side, own character
-- only (its physics are the client's). (Not the grids themselves: they are lattices, rays go through the holes.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CeilingGuard = {}

local player = Players.LocalPlayer
local GAP = 0.25 -- studs kept between the top of the head and the ceiling

local params
local function rebuild()
	local list = {}
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in map:GetDescendants() do
			if d:IsA("Model") and d.Name:find("^Static_Roofs") then
				table.insert(list, d)
			end
		end
	end
	params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	params.RespectCanCollide = false
	return #list
end

function CeilingGuard.start()
	rebuild()
	-- a map rebuilt or streamed in later: refresh the list
	local pending = false
	workspace.DescendantAdded:Connect(function(d)
		if not pending and d:IsA("Model") and d.Name:find("^Static_Roofs") then
			pending = true
			task.delay(1, function()
				pending = false
				rebuild()
			end)
		end
	end)
	RunService.Stepped:Connect(function(_, dt)
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local head = c and c:FindFirstChild("Head")
		if not root or not head or not params then
			return
		end
		local v = root.AssemblyLinearVelocity
		local top = head.Position.Y + head.Size.Y / 2 - root.Position.Y -- root to the top of the head
		local rise = math.max(v.Y, 0) * dt
		local hit = workspace:Raycast(root.Position, Vector3.new(0, top + GAP + rise + 0.5, 0), params)
		if not hit or hit.Normal.Y > 0 then
			return -- nothing above, or the ray started inside and hit a floor-facing side: ignore
		end
		local room = hit.Distance - top - GAP
		if room < rise then
			if v.Y > 0 then
				root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
			end
			if room < 0 then
				root.CFrame += Vector3.new(0, room, 0) -- the head is already in it: back under
			end
		end
	end)
end

return CeilingGuard
