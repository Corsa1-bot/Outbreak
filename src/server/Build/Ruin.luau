-- Last Stop after the end (user 2026-12-16: "the colours are too clean ... post apocalyptic feel, more ruin, darker colours,
-- our stains, blood etc"). Three layers over the finished map, Last Stop only:
--   * wreckage: the RuinDress* kit props (maps/LastStop/ls_ruin_dress.py, KIT=ruindress), no colliders
--   * paint: every part darker and duller (PAINT), its clean colour kept in attribute "Clean" so a second run starts from
--     it and Ruin.restore() puts it back; plain steel outdoors goes rusty, glossy parts lose their shine
--   * grime and blood: cards with the stain + blood images the game already has (Build/LookStains), in Structure.Ruin
-- Run by hand in Edit, after the *Dress placers (they repaint their parts clean):
--   Remodel.assemble(imported, require(Build.RuinDressKit), "RuinDressKit"); Ruin.apply(workspace.Map.Level1)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)
local Rooms = require(ReplicatedStorage.Shared.Config.LastStopRooms)

local Ruin = {}

local SEED = 1216
-- how much light the paint keeps
local PAINT = { inside = 0.74, outside = 0.7, prop = 0.8, shell = 0.82 }
local GRIME = Color3.fromRGB(62, 54, 42) -- what every colour leans toward
local LEAN = 0.16
local SATURATION = 0.82
local RUSTY = 0.3 -- share of plain outdoor steel that goes to rust
local KEEP = { "Sign", "Glow", "Letters", "Screen", "Vacancy", "Lamp", "Light", "Bulb", "Lens", "VendPair", "Grass", "Pine", "Bush" } -- stays readable

local IMG, BLOOD = LookStains.IMAGES, LookStains.BLOOD
local BROWN, GREEN = Color3.fromRGB(64, 52, 38), Color3.fromRGB(54, 62, 44)
local SOOT, RUST = Color3.fromRGB(24, 22, 20), Color3.fromRGB(92, 56, 32)
local DARK = Color3.fromRGB(132, 82, 76) -- over the red texture: dried, not paint

-- blood on the floor: image, x, z, turn, w, h
local FLOOR = {
	{ "pool", -14, 39, 20, 5, 4 }, { "drag", 12, 17, 70, 3.6, 8 }, { "splat", -6, 21, 0, 4.5, 4.5 }, -- shop
	{ "pool", -51, 20, 130, 5.5, 4.5 }, { "drag", -33, 10, 160, 4, 9 }, { "splat", -55, -6, 40, 5, 5 }, -- garage
	{ "pool", 71, -24, 80, 5, 4 }, { "splat", 46, -11, 0, 4.5, 4.5 }, { "drag", 60, -10, 95, 3.6, 8 }, -- diner
	{ "drag", 40, 19, 8, 3.8, 9 }, { "splat", 41, 38, 60, 5, 5 }, -- car wash
	{ "drag", 100, -24, 60, 3.4, 7 }, { "splat", 88, -36, 0, 4, 4 }, -- laundromat
	{ "splat", -3, -3, 30, 5, 5 }, { "drag", 22, -14, 120, 4, 9 }, { "pool", -19, -27, 0, 5.5, 4.5 }, -- pumps
	{ "pool", 124, -9, 40, 5, 4 }, { "drag", 137, 12, 5, 3.6, 8 }, { "splat", 132, 33, 0, 5, 5 }, { "splat", 88, 10, 70, 5, 5 }, -- motel court
	{ "drag", 29, 30, 4, 3.4, 8 }, { "pool", -12, 57, 50, 5, 4 }, { "splat", 33, 60, 0, 5, 5 }, { "splat", 105, 72, 20, 6, 6 }, -- alley, lots
}
-- blood thrown on a wall: from this spot, looking this way, height, size
local WALL = {
	{ Vector3.new(0, 4.6, 30), Vector3.new(1, 0, -0.35), 3.6 }, { Vector3.new(-50, 4.8, 12), Vector3.new(-1, 0, -0.5), 4 },
	{ Vector3.new(60, 4.4, -22), Vector3.new(1, 0, -0.7), 3.4 }, { Vector3.new(40, 5, 24), Vector3.new(-1, 0, 0.6), 4 },
	{ Vector3.new(95, 5.6, -24), Vector3.new(-1, 0, 0.45), 3 }, { Vector3.new(30, 4.6, 24), Vector3.new(-1, 0, 0.3), 3.6 },
}

local function path(p: Instance): string
	return p:GetFullName():match("Structure%.(.*)") or p.Name
end

local function kept(name: string): boolean
	for _, k in KEEP do
		if name:find(k) then
			return true
		end
	end
	return false
end

local function paint(structure: Instance): (number, number)
	local rng = Random.new(SEED)
	local n, rusty = 0, 0
	local roots = { structure.LastStop }
	for _, m in structure:GetChildren() do
		if m.Name:find("Dress$") and m.Name ~= "BunkerDress" then
			table.insert(roots, m)
		end
	end
	for _, root in roots do
		for _, p in root:GetDescendants() do
			if not p:IsA("BasePart") or p.Transparency > 0.1 or p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass then
				continue
			end
			local name = path(p)
			if kept(name) or name:find("Bunker") then
				continue
			end
			local clean = p:GetAttribute("Clean") or p.Color
			p:SetAttribute("Clean", clean)
			local k = if name:find("Static") then PAINT.shell elseif name:find("Outside") or name:find("Pumps") then PAINT.outside
				elseif root.Name ~= "LastStop" then PAINT.inside else PAINT.prop
			k *= rng:NextNumber(0.94, 1.05)
			local h, s, v = (clean :: Color3):ToHSV()
			p.Color = Color3.fromHSV(h, s * SATURATION, math.min(1, v * k)):Lerp(GRIME, LEAN * math.min(1, v * 1.6))
			p.Reflectance = math.min(p.Reflectance, 0.04)
			n += 1
			local roll = rng:NextNumber()
			if p.Material == Enum.Material.Metal and p.MaterialVariant == "" and roll < RUSTY and p.Size.Magnitude > 1.5 then
				p.Material = Enum.Material.CorrodedMetal
				rusty += 1
			elseif p.Material == Enum.Material.Plastic and p.MaterialVariant == "" and p.Size.Magnitude > 2 then
				p.MaterialVariant = "LK_PaintPlastic" -- scratched paint instead of new plastic
			end
		end
	end
	return n, rusty
end

function Ruin.restore(level: Instance)
	for _, p in level:GetDescendants() do
		local clean = p:GetAttribute("Clean")
		if clean then
			(p :: BasePart).Color = clean
			p:SetAttribute("Clean", nil)
		end
	end
end

local function card(f: Instance, name: string, cf: CFrame, size: Vector3, face: Enum.NormalId, image: number, color: Color3, tr: number)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = name, size, cf, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local d = Instance.new("Decal")
	d.Texture, d.Face, d.Color3, d.Transparency = "rbxassetid://" .. image, face, color, tr
	d.Parent = p
	p.Parent = f
end

-- grime on every wall of every room, inside and out: a mould line at the foot, water from the eave, soot between
local function grime(level: Instance, f: Instance): number
	local rng = Random.new(SEED)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { level.Structure.LastStop.Static, level.Structure.Colliders } -- (wall meshes are one-sided to rays)
	local clear = {} -- nothing over a wall buy, a window or the writing
	for _, name in { "Buyables", "Windows" } do
		for _, d in level[name]:GetChildren() do
			table.insert(clear, (if d:IsA("BasePart") then d.Position else (d :: Model):GetPivot().Position))
		end
	end
	for _, d in level.Decals:GetChildren() do
		if d.Name:find("Graffiti") or d.Name:find("Sign") then
			table.insert(clear, d.Position)
		end
	end
	for _, w in require(ReplicatedStorage.Shared.Config.WallBuys) :: any do
		local at = type(w) == "table" and (w.Position or w.Pos or w[1])
		if typeof(at) == "Vector3" then
			table.insert(clear, at)
		end
	end
	local count = 0
	local function try(at: Vector3, out: Vector3, w: number, h: number, kind: string, color: Color3, tr: number)
		for _, c in clear do
			if (c - at).Magnitude < 3.4 + w / 2 then
				return
			end
		end
		local side = out:Cross(Vector3.yAxis)
		local depth
		for _, e in { Vector2.zero, Vector2.new(-0.45, -0.4), Vector2.new(0.45, -0.4), Vector2.new(-0.45, 0.4), Vector2.new(0.45, 0.4) } do
			local from = at + out * 1.4 + side * (e.X * w) + Vector3.yAxis * (e.Y * h)
			local hit = workspace:Raycast(from, -out * 2.2, params)
			if not hit or (depth and math.abs(hit.Distance - depth) > 0.15) then
				return -- an opening, a corner
			end
			depth = hit.Distance
		end
		local pos = at + out * (1.4 - depth + 0.37) -- in front of the piers and frames
		card(f, "Grime_" .. kind, CFrame.lookAt(pos, pos + out), Vector3.new(w, h, 0.02), Enum.NormalId.Front, IMG[kind], color, tr)
		count += 1
	end
	for _, r in Rooms do
		local b = r.Box
		local x0, x1, z0, z1, top = b[1], b[2], b[3], b[4], b[5] - 1.6
		for _, s in { { "x", x0, z0, z1, 1 }, { "x", x1, z0, z1, -1 }, { "z", z0, x0, x1, 1 }, { "z", z1, x0, x1, -1 } } do
			for _, inward in { true, false } do
				if inward and not r.Dress or (not inward and r.Name:find("Motel") and (s[2] == x1 or s[2] == z0)) then
					continue -- motel rooms are shut; nobody sees its back
				end
				local dir = (if s[1] == "x" then Vector3.xAxis else Vector3.zAxis) * s[5] * (if inward then 1 else -1)
				local face = s[2] + s[5] * (if inward then 1.5 else 0.5)
				local u = s[3] + rng:NextNumber(2, 6)
				while u < s[4] - 2 do
					local function at(y: number)
						return if s[1] == "x" then Vector3.new(face, y, u) else Vector3.new(u, y, face)
					end
					local roll = rng:NextNumber()
					if roll < 0.42 then
						try(at(1.4), dir, rng:NextNumber(4.5, 7), rng:NextNumber(2.2, 2.8), "mould", GREEN, rng:NextNumber(0.1, 0.25))
					elseif roll < 0.72 then
						local h = rng:NextNumber(3, 4.8)
						try(at(top - h / 2), dir, rng:NextNumber(2.4, 4.2), h, "damp", BROWN, rng:NextNumber(0.1, 0.25))
					elseif roll < 0.88 then
						try(at(rng:NextNumber(5, 7)), dir, rng:NextNumber(4, 5.5), rng:NextNumber(3.6, 5), "soot", SOOT, rng:NextNumber(0.15, 0.3))
					else
						try(at(top - 2), dir, rng:NextNumber(1.6, 2.4), rng:NextNumber(3, 4), "rust", RUST, rng:NextNumber(0.1, 0.25))
					end
					u += rng:NextNumber(6, 10)
				end
			end
		end
	end
	return count
end

local function blood(level: Instance, f: Instance): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local ground, walls = { level.Structure.LastStop.Static }, { level.Structure.LastStop.Static, level.Structure.Colliders }
	params.FilterDescendantsInstances = ground
	local n = 0
	-- the blood already on the map dries to the same dark (its bright red read as paint)
	for _, p in level.Decals:GetChildren() do
		local d = p.Name:find("^Blood_") and not p.Name:find("oil") and p:FindFirstChildOfClass("Decal")
		if d then
			d.Color3 = DARK
		end
	end
	for i, b in FLOOR do
		local hit = workspace:Raycast(Vector3.new(b[2], 4, b[3]), Vector3.yAxis * -8, params)
		if hit then
			card(f, "Blood_" .. b[1], CFrame.new(hit.Position + Vector3.yAxis * (0.085 + i * 0.0006)) * CFrame.Angles(0, math.rad(b[4]), 0),
				Vector3.new(b[5], 0.02, b[6]), Enum.NormalId.Top, BLOOD[b[1]], DARK, 0.12)
			n += 1
		end
	end
	params.FilterDescendantsInstances = walls
	for _, w in WALL do
		local hit = workspace:Raycast(w[1], w[2].Unit * 40, params)
		if hit then
			local pos = hit.Position + hit.Normal * 0.38
			card(f, "Blood_wall", CFrame.lookAt(pos, pos + hit.Normal), Vector3.new(w[3], w[3], 0.02), Enum.NormalId.Front, BLOOD.splat, DARK, 0.1)
			n += 1
		end
	end
	return n
end

function Ruin.apply(level: Instance): string
	local structure = level.Structure
	local placed = RoomDress.apply(level, { Name = "RuinDress", Ceil = 20, Boxes = {}, Lamps = {}, Text = {}, Stains = {}, Tone = function() end })
	local old = structure:FindFirstChild("Ruin")
	if old then
		old:Destroy()
	end
	local painted, rusty = paint(structure)
	local m = Instance.new("Model")
	m.Name = "Ruin"
	local f = Instance.new("Folder")
	f.Name = "Stains"
	f.Parent = m
	local g, b = grime(level, f), blood(level, f)
	m.Parent = structure
	return ("wreckage %s; %d parts painted, %d rusty; %d grime, %d blood"):format(placed, painted, rusty, g, b)
end

return Ruin
