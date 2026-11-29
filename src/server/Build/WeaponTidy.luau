-- Build-time clean-up of a weapon model's primitive parts, by class (user 2026-11-29: "extended edges", z-fighting
-- and parts poking out on the knife, Firebreak, Sovereign, Knuckler, Pistol, Ripsaw, Rattler, Vandal, Warden, Grinder
-- (MG), Hammer). Runs on every weapon BuildModels makes; the kits stay as authored.
--  1. Trims: a thin strip (bevel, edge, spine, rail, band) laid on a bigger part is cut back at each end to where the
--     part under it ends, so it never sticks out past the body as a loose lip or spike.
--  2. Z-fighting: two parts with a same-facing face in the same plane and overlapping: the smaller one is made a hair
--     thicker along that face's axis so it sits proud instead of flickering.
local WeaponTidy = {}

local THIN = 0.04 -- a trim's thinnest side is at most this (studs, gun space)
local LONG = 2.5 -- and its longest at least this many times its thinnest
local REACH = 0.0035 -- how far past its host a trim may end (a bevel's own lip)
local STEPS = 40
local COPLANAR = 0.0015
local PROUD = 0.004 -- total thickness added to the smaller of two z-fighting parts

local function block(p: BasePart): boolean
	return p:IsA("Part") and p.Shape == Enum.PartType.Block and p:FindFirstChildOfClass("SpecialMesh") == nil
end

local function volume(p: BasePart): number
	return p.Size.X * p.Size.Y * p.Size.Z
end

-- point x inside part q's box grown by g on every side?
local function inside(q: BasePart, x: Vector3, g: number): boolean
	local l = q.CFrame:PointToObjectSpace(x)
	local h = q.Size / 2
	if q:IsA("Part") and (q.Shape == Enum.PartType.Cylinder or q:FindFirstChildOfClass("SpecialMesh")) then
		-- round parts: a cylinder along X (Roblox) or a ball; test the round cross-section, not the box corners
		local mesh = q:FindFirstChildOfClass("SpecialMesh")
		local ball = q.Shape == Enum.PartType.Ball or (mesh and mesh.MeshType == Enum.MeshType.Sphere)
		if ball then
			return (l / h).Magnitude <= 1 + g / math.min(h.X, h.Y, h.Z)
		end
		local r = math.min(h.Y, h.Z)
		return math.abs(l.X) <= h.X + g and Vector2.new(l.Y, l.Z).Magnitude <= r + g
	end
	return math.abs(l.X) <= h.X + g and math.abs(l.Y) <= h.Y + g and math.abs(l.Z) <= h.Z + g
end

local function axes(p: BasePart)
	local cf, s = p.CFrame, p.Size
	return {
		{ dir = cf.RightVector, size = s.X, key = "X" },
		{ dir = cf.UpVector, size = s.Y, key = "Y" },
		{ dir = cf.LookVector, size = s.Z, key = "Z" },
	}
end

local function setSize(p: BasePart, key: string, value: number)
	p.Size = Vector3.new(key == "X" and value or p.Size.X, key == "Y" and value or p.Size.Y, key == "Z" and value or p.Size.Z)
end

-- 1. trims
local function clipTrims(parts: { BasePart }): number
	local n = 0
	for _, p in parts do
		if block(p) then
			local ax = axes(p)
			table.sort(ax, function(a, b)
				return a.size < b.size
			end)
			local thin, long = ax[1], ax[3]
			if thin.size <= THIN and long.size >= LONG * thin.size and long.size > 0.06 then
				local hosts = {}
				for _, q in parts do
					if q ~= p and volume(q) > volume(p) then
						table.insert(hosts, q)
					end
				end
				local g = thin.size / 2 + REACH
				local function covered(x: Vector3): boolean
					for _, q in hosts do
						if inside(q, x, g) then
							return true
						end
					end
					return false
				end
				-- a trim at all: most of its centre line lies on a bigger part
				local on = 0
				for k = 0, STEPS do
					if covered(p.Position + long.dir * long.size * (k / STEPS - 0.5)) then
						on += 1
					end
				end
				if on >= STEPS * 0.5 and on <= STEPS then
					-- walk in from each end to the first covered point
					local cut = { 0, 0 }
					for e, sgn in { 1, -1 } do
						for k = 0, STEPS // 2 do
							local t = long.size / 2 - long.size * k / STEPS
							if covered(p.Position + long.dir * sgn * t) then
								cut[e] = long.size * k / STEPS
								break
							end
						end
					end
					if cut[1] + cut[2] > 0 and cut[1] + cut[2] < long.size * 0.5 then
						local cf = p.CFrame
						setSize(p, long.key, long.size - cut[1] - cut[2])
						p.CFrame = cf + long.dir * (cut[2] - cut[1]) / 2
						n += 1
					end
				end
			end
		end
	end
	return n
end

-- 2. z-fighting
local function unfight(parts: { BasePart }): number
	local n = 0
	for i = 1, #parts do
		local a = parts[i]
		if block(a) then
			for j = i + 1, #parts do
				local b = parts[j]
				if block(b) and (a.Color ~= b.Color or a.Material ~= b.Material)
					and (a.Position - b.Position).Magnitude < (a.Size.Magnitude + b.Size.Magnitude) / 2 then
					local done = false
					for _, fa in axes(a) do
						for _, fb in axes(b) do
							if not done and math.abs(fa.dir:Dot(fb.dir)) > 0.9995 then
								for _, sa in { 1, -1 } do
									for _, sb in { 1, -1 } do
										if not done and fa.dir:Dot(fb.dir) * sa * sb > 0 then
											local pa = a.Position + fa.dir * sa * fa.size / 2
											local pb = b.Position + fb.dir * sb * fb.size / 2
											if math.abs((pa - pb):Dot(fa.dir)) < COPLANAR then
												-- the faces overlap in their plane?
												local overlap = true
												for _, other in axes(a) do
													if math.abs(other.dir:Dot(fa.dir)) < 0.5 then
														local ext = 0
														for _, bb in axes(b) do
															ext += math.abs(bb.dir:Dot(other.dir)) * bb.size / 2
														end
														if other.size / 2 + ext - math.abs((b.Position - a.Position):Dot(other.dir)) < 0.004 then
															overlap = false
														end
													end
												end
												if overlap then
													local small, f = a, fa
													if volume(b) < volume(a) then
														small, f = b, fb
													end
													setSize(small, f.key, f.size + PROUD)
													done = true
													n += 1
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return n
end

function WeaponTidy.run(model: Instance): (number, number)
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 then
			table.insert(parts, d)
		end
	end
	local trims = clipTrims(parts)
	local fights = unfight(parts)
	return trims, fights
end

return WeaponTidy
