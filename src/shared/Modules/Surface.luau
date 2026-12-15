-- Where a mark (bullet hole, blood, wound) may sit. Hit boxes are bigger than what you see, so marks placed on them
-- hang in mid-air: bodies are re-tested against their visible parts, and map meshes with a box / hull collision take none.
local Surface = {}

-- true when the collision of a map part lies on what you see
function Surface.marks(part: Instance): boolean
	if part:IsA("Terrain") then
		return true
	elseif part:IsA("MeshPart") then
		return part.Transparency < 0.9 and part.CollisionFidelity == Enum.CollisionFidelity.PreciseConvexDecomposition
	elseif part:IsA("Part") then
		if part.Shape ~= Enum.PartType.Block or part:FindFirstChildWhichIsA("DataModelMesh") then
			return false
		end
		-- the invisible wall boxes sit flush on the wall mesh; any other invisible part is a blocker
		return part.Transparency < 0.9 or part.Parent ~= nil and part.Parent.Name == "Colliders" and part.Name:sub(1, 4) == "Wall"
	end
	return false
end

local function slab(o: Vector3, d: Vector3, h: Vector3): (number?, Vector3?)
	local near, far, n = -math.huge, math.huge, nil
	for axis, unit in { X = Vector3.xAxis, Y = Vector3.yAxis, Z = Vector3.zAxis } do
		local p, v, s = o[axis], d[axis], h[axis]
		if math.abs(v) < 1e-6 then
			if math.abs(p) > s then
				return nil
			end
		else
			local a, b = (-s - p) / v, (s - p) / v
			local sign = -1
			if a > b then
				a, b = b, a
				sign = 1
			end
			if a > near then
				near, n = a, unit * sign
			end
			far = math.min(far, b)
		end
	end
	if near > far or near < 0 then
		return nil
	end
	return near, n
end

local function ball(o: Vector3, d: Vector3, h: Vector3): (number?, Vector3?)
	local p, v = o / h, d / h
	local a, b, c = v:Dot(v), 2 * p:Dot(v), p:Dot(p) - 1
	local disc = b * b - 4 * a * c
	if disc < 0 then
		return nil
	end
	local t = (-b - math.sqrt(disc)) / (2 * a)
	if t < 0 then
		return nil
	end
	return t, ((p + v * t) / h).Unit
end

-- The visible point of `model` a shot along `dir` through `pos` (a hit-box hit) lands on:
-- position, normal, part; nil when it only grazed empty hit box. (Loose = a mesh that is mostly air, Build/ZombieMesh:
-- its box is no surface.)
function Surface.body(model: Instance, pos: Vector3, dir: Vector3): (Vector3?, Vector3?, BasePart?)
	dir = dir.Unit
	local from = pos - dir * 2.5
	local best, normal, hit = 7, nil, nil
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 and p.Name ~= "Wound" and not p:GetAttribute("Loose") and (p.Position - pos).Magnitude < 5 + p.Size.Magnitude then
			local cf = p.CFrame
			local mesh = p:FindFirstChildOfClass("SpecialMesh")
			local round = p:IsA("Part") and p.Shape == Enum.PartType.Ball or mesh and mesh.MeshType == Enum.MeshType.Sphere
			local t, n = (round and ball or slab)(cf:PointToObjectSpace(from), cf:VectorToObjectSpace(dir), p.Size / 2)
			if t and t < best then
				best, normal, hit = t, cf:VectorToWorldSpace(n), p
			end
		end
	end
	if not hit then
		return nil
	end
	return from + dir * best, normal, hit
end

return Surface
