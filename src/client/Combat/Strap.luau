-- A loose sling hanging between two swivels: a chain of points in camera space (so running doesn't stretch it) with
-- gravity, the player's acceleration and the camera's turning pulling on it. Replaces the kit's fixed Sling* parts.
-- Strap.new(model) -> step(dt, gripWorld, camera, playerVelocity), or nil when the gun has no sling.
local SEGMENTS = 12
local SLACK = 1.12 -- rope length vs the straight line between the swivels
local SIZE = Vector3.new(0.036, 0.007, 0)
local COLOR = Color3.fromRGB(58, 52, 38)
local GRAVITY = 14
local DAMP = 0.94
local LAG = 0.35 -- share of a camera turn the strap trails behind
local ITER = 10

local Strap = {}

function Strap.new(model: Model)
	local grip = model:FindFirstChild("Grip", true)
	local front, rear = model:FindFirstChild("SlingLoopFront", true), model:FindFirstChild("SlingLoopRear", true)
	if not (grip and front and rear) then
		return nil
	end
	local a, b = grip.WorldCFrame:PointToObjectSpace(front.Position), grip.WorldCFrame:PointToObjectSpace(rear.Position)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and (p.Name:match("^Sling%d") or p.Name == "SlingBuckle" or p.Name == "SlingKeeper") then
			p:Destroy()
		end
	end
	for _, p in { front, rear } do
		p.Color = COLOR
	end
	local length = (a - b).Magnitude * SLACK / SEGMENTS
	local parts = {}
	for i = 1, SEGMENTS do
		local p = Instance.new("Part")
		p.Name = "StrapPiece"
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Material, p.Color = Enum.Material.SmoothPlastic, COLOR
		p.Size = SIZE + Vector3.new(0, 0, length * 1.08)
		p.Parent = model
		parts[i] = p
	end

	local pos, old = nil, {}
	local lastCam, lastVel, lastAt = nil, Vector3.zero, 0

	return function(dt, gripWorld: CFrame, cam: CFrame, vel: Vector3)
		dt = math.clamp(dt, 1 / 240, 1 / 30)
		local now = os.clock()
		local A, B = cam:PointToObjectSpace(gripWorld:PointToWorldSpace(a)), cam:PointToObjectSpace(gripWorld:PointToWorldSpace(b))
		local down = cam:VectorToObjectSpace(Vector3.new(0, -1, 0))
		if not pos or now - lastAt > 0.3 then
			-- fresh (just equipped): hang in a curve
			pos = {}
			for i = 0, SEGMENTS do
				local t = i / SEGMENTS
				pos[i] = A:Lerp(B, t) + down * 0.3 * math.sin(math.pi * t)
				old[i] = pos[i]
			end
			lastCam, lastVel = cam, vel
		end
		lastAt = now
		-- the camera turned: the free points stay behind in the world a little
		local turn = CFrame.identity:Lerp(cam.Rotation:Inverse() * lastCam.Rotation, LAG)
		local acc = (vel - lastVel) / dt
		acc = acc.Magnitude > 60 and acc.Unit * 60 or acc
		lastCam, lastVel = cam, vel
		local pull = (down * GRAVITY - cam:VectorToObjectSpace(acc) * 0.35) * dt * dt
		for i = 1, SEGMENTS - 1 do
			local p = pos[i]
			local moved = (p - old[i]) * DAMP
			if moved.Magnitude > 0.12 then
				moved = moved.Unit * 0.12
			end
			old[i] = p
			pos[i] = turn * p + moved + pull
		end
		for _ = 1, ITER do
			pos[0], pos[SEGMENTS] = A, B
			for i = 0, SEGMENTS - 1 do
				local d = pos[i + 1] - pos[i]
				local m = d.Magnitude
				if m > 1e-5 then
					local fix = d * ((m - length) / m)
					local l, r = i == 0 and 0 or 0.5, i == SEGMENTS - 1 and 0 or 0.5
					if l + r < 1 then
						l, r = l * 2, r * 2
					end
					pos[i] += fix * l
					pos[i + 1] -= fix * r
				end
			end
		end
		-- flat side to the gun: width runs along the gun's right
		local right = cam:VectorToObjectSpace(gripWorld.UpVector)
		for i, p in parts do
			local p0, p1 = pos[i - 1], pos[i]
			local mid, dir = (p0 + p1) / 2, (p1 - p0).Unit
			local x = right - dir * right:Dot(dir)
			x = x.Magnitude > 0.05 and x.Unit or Vector3.xAxis
			p.CFrame = cam * CFrame.fromMatrix(mid, x, dir:Cross(x), dir)
		end
	end
end

return Strap
