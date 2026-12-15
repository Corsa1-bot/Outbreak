-- Closes up the zombie bodies once at server start, on the models every zombie is cloned from (user 2026-12-16: "a lot of
-- gaps on the zombies bodies", "overlapping parts ... at same level").
--  1. Gaps: the limbs are boxes that meet at a joint, so every bend opened a wedge behind the elbow / knee / hip, under the
--     bent waist and round the neck. Each joint gets a round filler on its hinge, in the colour of the limb it belongs to,
--     just inside the boxes: unseen on a straight limb, it fills the wedge on a bent one.
--  2. Same-level faces: where two parts of different colour share a plane they flicker; the smaller one is grown a hair
--     past the other along that axis.
-- Bosses only get 2 (their joints are modelled); skeletons have no flesh to fill.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyTidy = {}

local NEAR = 0.006 -- faces closer than this flicker
local PROUD = 0.012 -- how far the smaller one then stands out
-- filler radius as a share of the limb's thickness
local FILL = { LeftElbow = 0.45, RightElbow = 0.45, LeftKnee = 0.46, RightKnee = 0.46, LeftHip = 0.46, RightHip = 0.46, Waist = 0.46, Neck = 0.42 }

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

-- the biggest drawn box of a limb within reach of the joint: what the filler has to hide inside and look like
local function skin(part: BasePart, at: Vector3): BasePart?
	local best, size = nil, 0
	for _, c in covers(part) do
		local l, h = c.CFrame:PointToObjectSpace(at), c.Size / 2
		local away = Vector3.new(math.max(0, math.abs(l.X) - h.X), math.max(0, math.abs(l.Y) - h.Y), math.max(0, math.abs(l.Z) - h.Z)).Magnitude
		local v = c.Size.X * c.Size.Y * c.Size.Z
		if away < 0.35 and v > size then
			best, size = c, v
		end
	end
	return best
end

local function fill(model: Model)
	for _, m in model:GetDescendants() do
		local share = m:IsA("Motor6D") and FILL[m.Name]
		if share and m.Part0 and m.Part1 then
			local at = (m.Part0.CFrame * m.C0).Position
			local a, b = skin(m.Part0, at), skin(m.Part1, at)
			if a and b then
				local frame = m.Part1.CFrame
				local right, look = frame.RightVector, frame.LookVector
				local p = Instance.new("Part")
				p.Name = "JointFill"
				p.Shape = Enum.PartType.Cylinder
				local depth = math.min(span(a, look), span(b, look))
				local wide = math.min(span(a, right), span(b, right))
				local host = m.Part1
				if m.Name == "Neck" then
					-- upright, from inside the shoulders to inside the skull
					host = m.Part0
					local d = math.min(span(b, look), span(b, right)) * 0.6 * share * 2
					p.Size = Vector3.new(d * 1.1, d, d)
					p.CFrame = CFrame.fromMatrix(at, host.CFrame.UpVector, -host.CFrame.RightVector)
				else
					-- on the hinge, but in the middle of the limb (the joint itself can sit off centre)
					local off = b.Position - at
					p.Size = Vector3.new(wide * 0.94, depth * share * 2, depth * share * 2)
					p.CFrame = CFrame.fromMatrix(at + right * off:Dot(right) + look * off:Dot(look), right, frame.UpVector)
				end
				p.Color, p.Material = b.Color, b.Material
				p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
				p.Anchored = host.Anchored
				p.CollisionGroup = b.CollisionGroup
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = host, p
				weld.C0 = host.CFrame:ToObjectSpace(p.CFrame)
				weld.Parent = p
				p.Parent = host
			end
		end
	end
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
	if not model.Name:find("Boss") and model.Name ~= "Skeleton" then
		fill(model)
	end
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
