-- The zombie body box a melee cut lands on: the one under the crosshair, measured to the box (not its centre, which
-- let a big torso win over the arm the player was aiming at). Limbs are picked a little generously: a ray that grazes
-- the torso with an arm or leg within LIMB_GRACE studs of it takes the limb, so aiming at a limb severs that limb
-- (the server cuts the hit limb on a killing blow, Zombie/Gore). (user 2026-11-29: "if player is aiming at a limb the
-- limb will slash off even if it 1shots the zombie")
local AimPart = {}

local LIMB_GRACE = 0.35 -- studs from the aim line
local NEAR_MAX = 1.6 -- no part on the line: the closest one within this of it
local STEP = 0.1

local TORSO = { UpperTorso = true, LowerTorso = true, Torso = true }

local function isLimb(name: string): boolean
	return name:find("Arm") ~= nil or name:find("Hand") ~= nil or name:find("Leg") ~= nil or name:find("Foot") ~= nil
end

-- closest approach of the aim line (cam.Position .. + look * range) to the part's box, and how far along it that is
local function lineToBox(part: BasePart, origin: Vector3, look: Vector3, range: number): (number, number)
	local half = part.Size / 2
	local best, at = math.huge, 0
	local t = 0
	while t <= range do
		local p = origin + look * t
		local l = part.CFrame:PointToObjectSpace(p)
		local c = Vector3.new(math.clamp(l.X, -half.X, half.X), math.clamp(l.Y, -half.Y, half.Y), math.clamp(l.Z, -half.Z, half.Z))
		local d = (l - c).Magnitude
		if d < best then
			best, at = d, t
		end
		t += STEP
	end
	return best, at
end

-- body boxes only (the invisible, queryable R15 parts the skin rides on; the server tells head from arm by them)
function AimPart.bodies(model: Instance): { BasePart }
	local list = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.CanQuery and part.Name ~= "HumanoidRootPart" and part.Name ~= "Blocker" then
			table.insert(list, part)
		end
	end
	return list
end

-- returns the part and the point on it nearest the aim line, or nil when nothing is near the line
function AimPart.pick(model: Instance, cam: CFrame, range: number): (BasePart?, Vector3?)
	local origin, look = cam.Position, cam.LookVector
	local direct, directAt = nil, math.huge
	local limb, limbD = nil, math.huge
	local near, nearD = nil, math.huge
	for _, part in AimPart.bodies(model) do
		local d, at = lineToBox(part, origin, look, range)
		if d <= 0.02 and at < directAt then
			direct, directAt = part, at
		end
		if isLimb(part.Name) and d < limbD then
			limb, limbD = part, d
		end
		-- a limb counts a little closer than it is
		local score = d - (isLimb(part.Name) and LIMB_GRACE * 0.5 or 0)
		if score < nearD then
			near, nearD = part, score
		end
	end
	local best = direct
	if best and TORSO[best.Name] and limb and limbD <= LIMB_GRACE then
		best = limb -- grazing the torso right beside the aimed arm / leg: the limb
	elseif not best then
		best = nearD <= NEAR_MAX and near or nil
	end
	if not best then
		return nil, nil
	end
	local _, at = lineToBox(best, origin, look, range)
	local l = best.CFrame:PointToObjectSpace(origin + look * at)
	local half = best.Size / 2
	return best, best.CFrame:PointToWorldSpace(Vector3.new(math.clamp(l.X, -half.X, half.X), math.clamp(l.Y, -half.Y, half.Y), math.clamp(l.Z, -half.Z, half.Z)))
end

return AimPart
