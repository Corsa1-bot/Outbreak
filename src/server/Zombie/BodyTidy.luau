-- Tidies the zombie bodies once at server start, on the models every zombie is cloned from (user 2026-12-16: "overlapping
-- parts ... at same level"): where two parts of different colour share a plane they flicker, so the smaller one is grown a
-- hair past the other along that axis.
-- No filler parts in the joints (user: "just remove that entirely"): the limb meshes themselves end round at every hinge
-- (tools/design/zombie_joints.py).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyTidy = {}

local NEAR = 0.006 -- faces closer than this flicker
local PROUD = 0.012 -- how far the smaller one then stands out

local function covers(part: Instance): { BasePart }
	local out = {}
	for _, d in part:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 and not d:GetAttribute("Loose") then -- (Loose: mostly air, ZombieMesh)
			table.insert(out, d)
		end
	end
	return out
end

local function span(c: BasePart, dir: Vector3): number
	local cf, s = c.CFrame, c.Size
	return math.abs(cf.RightVector:Dot(dir)) * s.X + math.abs(cf.UpVector:Dot(dir)) * s.Y + math.abs(cf.LookVector:Dot(dir)) * s.Z
end

local function axes(p: BasePart)
	local cf, s = p.CFrame, p.Size
	local out = { { cf.RightVector, s.X, "X" } }
	if not (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) then -- (a cylinder's only flat faces are its ends)
		table.insert(out, { cf.UpVector, s.Y, "Y" })
		table.insert(out, { cf.LookVector, s.Z, "Z" })
	end
	return out
end

local function flat(p: BasePart): boolean
	return p:IsA("Part") and (p.Shape == Enum.PartType.Block or p.Shape == Enum.PartType.Cylinder) and not p:FindFirstChildOfClass("SpecialMesh")
end

-- the axis of each along which they share a face
local function fights(a: BasePart, b: BasePart): (any, any)
	local gap = a.Position - b.Position
	for _, u in axes(a) do
		for _, v in axes(b) do
			if math.abs(u[1]:Dot(v[1])) > 0.9995 then
				for _, s in { 1, -1 } do
					local n = u[1] * s
					if math.abs(gap:Dot(n) + (u[2] - v[2]) / 2) < NEAR then
						local over = true
						for _, w in { a.CFrame.RightVector, a.CFrame.UpVector, a.CFrame.LookVector } do
							if math.abs(w:Dot(n)) < 0.5 and math.abs(gap:Dot(w)) > (span(a, w) + span(b, w)) / 2 - 0.01 then
								over = false
							end
						end
						if over then
							return u, v
						end
					end
				end
			end
		end
	end
	return nil, nil
end

-- every pair of different-looking parts that share a visible plane
function BodyTidy.pairs(model: Model, each: (BasePart, BasePart, any, any) -> ()): number
	local parts = {}
	for _, d in covers(model) do
		if flat(d) then
			table.insert(parts, d)
		end
	end
	local n = 0
	for i, a in parts do
		for j = i + 1, #parts do
			local b = parts[j]
			if (a.Color ~= b.Color or a.Material ~= b.Material) and (a.Position - b.Position).Magnitude < (a.Size.Magnitude + b.Size.Magnitude) / 2 then
				local u, v = fights(a, b)
				if u then
					n += 1
					each(a, b, u, v)
				end
			end
		end
	end
	return n
end

local function unfight(model: Model): number
	local total = 0
	for _ = 1, 6 do -- (one grown part can meet a third)
		local n = BodyTidy.pairs(model, function(a, b, u, v)
			local small, ax = a, u
			if b.Size.X * b.Size.Y * b.Size.Z < a.Size.X * a.Size.Y * a.Size.Z then
				small, ax = b, v
			end
			local s, g = small.Size, PROUD * 2
			small.Size = Vector3.new(s.X + (ax[3] == "X" and g or 0), s.Y + (ax[3] == "Y" and g or 0), s.Z + (ax[3] == "Z" and g or 0))
		end)
		total += n
		if n == 0 then
			break
		end
	end
	return total
end

function BodyTidy.run(model: Model): number
	return unfight(model)
end

-- every baked body, one a frame (zombies only come in well after the server starts)
function BodyTidy.start()
	local models = ReplicatedStorage:WaitForChild("Models", 30)
	local zombies = models and models:WaitForChild("Zombies", 30)
	if not zombies then
		return
	end
	local n, t = 0, 0
	for _, d in zombies:GetDescendants() do
		if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") then
			local t0 = os.clock()
			n += BodyTidy.run(d)
			t += os.clock() - t0
			task.wait()
		end
	end
	print(("[BodyTidy] %d same-level faces moved apart in %.2f s"):format(n, t))
end

return BodyTidy
