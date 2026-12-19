-- Map 3 (The Lab) prop gate, Edit mode, read-only: (1) no two props overlap (their oriented boxes, shrunk .2 a side, share
-- volume), (2) none floats (nothing under its box within .6). Props = LabDress models that are not the kit's walls /
-- ceilings / services, plus LabExtras' furniture (the serving line, trolleys). CanQuery is forced on for the float rays
-- (kit parts are render-only) and put back. Prints "OVERLAP a <-> b", "FLOAT name (x,y,z) gap" and
-- "LAB_PROPS CLEAN|FAIL n". (map3 published review: "a prop stuck in the trays", "the showers rack is floating")
local level = workspace.Map.Level1
local S = level.Structure
local FIXED = { WallLoA = true, WallLoB = true, WallLoC = true, WallLoD = true, WallLoE = true, WallHi = true, WallHiPlain = true, Pilaster = true, CeilBay = true,
	Duct = true, Rail = true, RingBrace = true, ColBand = true, Clamp = true, AisleTile = true, LiftCage = true, LiftPlatform = true,
	CableTray = true, DeconArch = true }
-- wall / ceiling hung kinds: not "floating" if a wall stands within 1.2 of their box (or a ceiling over a ceiling kind)
local function hung(name: string): boolean
	return name:match("Hang") ~= nil or name:match("Notice") ~= nil or name:match("Sign") ~= nil or name:match("Poster") ~= nil
		or name:match("Clock") ~= nil or name:match("Lamp") ~= nil or name:match("Vent") ~= nil
end
-- pairs made to touch: a chair tucked under its table, an open rack's door swung out beside its row neighbour
local function paired(a: string, b: string): boolean
	local function either(x: string, y: string): boolean
		return (a:match(x) ~= nil and b:match(y) ~= nil) or (b:match(x) ~= nil and a:match(y) ~= nil)
	end
	return either("^Chair", "Table") or either("^RackOpen$", "^Rack")
end
local props = {}
local function add(m: Model)
	local ok, cf, size = pcall(m.GetBoundingBox, m)
	if ok and size.Magnitude > 0.5 then
		table.insert(props, { m = m, cf = cf, h = size / 2 - Vector3.new(0.2, 0.2, 0.2) })
	end
end
for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
	for _, m in z:GetChildren() do
		if m:IsA("Model") and not FIXED[m.Name] then
			add(m)
		end
	end
end
for _, m in (S:FindFirstChild("LabExtras") or Instance.new("Folder")):GetDescendants() do
	if m:IsA("Model") and (m.Name == "ServingLine" or m.Name == "Trolley") then
		add(m)
	end
end

-- oriented boxes overlap: separating axis test (the 3 + 3 face axes and the 9 edge cross products)
local function overlap(a, b): boolean
	local A = { a.cf.XVector, a.cf.YVector, a.cf.ZVector }
	local B = { b.cf.XVector, b.cf.YVector, b.cf.ZVector }
	local ha, hb = { a.h.X, a.h.Y, a.h.Z }, { b.h.X, b.h.Y, b.h.Z }
	if ha[1] <= 0 or ha[2] <= 0 or ha[3] <= 0 or hb[1] <= 0 or hb[2] <= 0 or hb[3] <= 0 then
		return false
	end
	local d = b.cf.Position - a.cf.Position
	local axes = { A[1], A[2], A[3], B[1], B[2], B[3] }
	for i = 1, 3 do
		for j = 1, 3 do
			local c = A[i]:Cross(B[j])
			if c.Magnitude > 1e-4 then
				table.insert(axes, c.Unit)
			end
		end
	end
	for _, ax in axes do
		local ra = ha[1] * math.abs(A[1]:Dot(ax)) + ha[2] * math.abs(A[2]:Dot(ax)) + ha[3] * math.abs(A[3]:Dot(ax))
		local rb = hb[1] * math.abs(B[1]:Dot(ax)) + hb[2] * math.abs(B[2]:Dot(ax)) + hb[3] * math.abs(B[3]:Dot(ax))
		if math.abs(d:Dot(ax)) > ra + rb then
			return false
		end
	end
	return true
end

local fails, out = 0, {}
for i = 1, #props do
	for j = i + 1, #props do
		local a, b = props[i], props[j]
		if (a.cf.Position - b.cf.Position).Magnitude < a.h.Magnitude + b.h.Magnitude and not paired(a.m.Name, b.m.Name) and overlap(a, b) then
			fails += 1
			table.insert(out, ("OVERLAP %s %s <-> %s %s"):format(a.m.Name, tostring(a.cf.Position), b.m.Name, tostring(b.cf.Position)))
		end
	end
end

-- floats: rays down from the box's bottom (its centre + four corners pulled in), any part counts as support
local forced = {}
for _, d in level:GetDescendants() do
	if d:IsA("BasePart") and not d.CanQuery and d.Transparency < 0.95 then
		d.CanQuery = true
		table.insert(forced, d)
	end
end
for _, p in props do
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { p.m }
	local cf, size = p.m:GetBoundingBox()
	local onWall = false
	if hung(p.m.Name) then
		for _, d in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis, Vector3.yAxis } do
			local reach = (math.abs(d.X) * size.X + math.abs(d.Y) * size.Y + math.abs(d.Z) * size.Z) / 2 + 1.2
			for _, o in { Vector3.zero, cf.UpVector * size.Y * 0.3, -cf.UpVector * size.Y * 0.3 } do
				if workspace:Raycast(cf.Position + o, d * reach, params) then
					onWall = true
				end
			end
		end
	end
	if not onWall then
		local best = math.huge
		for _, o in { Vector2.new(0, 0), Vector2.new(0.35, 0.35), Vector2.new(-0.35, 0.35), Vector2.new(0.35, -0.35), Vector2.new(-0.35, -0.35) } do
			-- (the world box: a tipped prop's local Y lies flat)
			local function ext(axis: number): number
				local function c(v: Vector3): number
					return math.abs(if axis == 1 then v.X elseif axis == 2 then v.Y else v.Z)
				end
				return c(cf.XVector) * size.X + c(cf.YVector) * size.Y + c(cf.ZVector) * size.Z
			end
			local at = cf.Position + Vector3.new(o.X * ext(1), 0, o.Y * ext(3))
			local bottom = cf.Position.Y - ext(2) / 2
			local hit = workspace:Raycast(Vector3.new(at.X, bottom + 0.3, at.Z), Vector3.new(0, -3, 0), params)
			if hit then
				best = math.min(best, bottom - hit.Position.Y)
			end
		end
		if best > 0.6 then
			fails += 1
			table.insert(out, ("FLOAT %s %s gap %s"):format(p.m.Name, tostring(cf.Position), if best == math.huge then ">2.7" else ("%.2f"):format(best)))
		end
	end
end
for _, d in forced do
	d.CanQuery = false
end
table.insert(out, ("LAB_PROPS %s %d (%d props)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, #props))
local text = table.concat(out, "\n")
print(text)
_G.LAB_PROPS = fails
return text
