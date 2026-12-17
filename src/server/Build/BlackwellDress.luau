-- Blackwell's depth pass (user 2026-12-16: "we did the depth and reskin of the map1 so can we do the same but just for the
-- inside of map2 ... leave the 2 bunkers underground for now ... next the only outside part is where the courtyard is").
-- Lays the BwDress* kit (maps/Blackwell/bw_dress.py + bw_facade.py) over the rooms as Level1.Structure.BlackwellDress, boxes
-- for its furniture, then ages the paint a little. It adds one Model and only touches colours: the map and hand edits stay.
-- Run by hand in Edit:
--   Remodel.assemble(importedA, require(Build.BlackwellDressKitA), "BlackwellDressKitA") (the same for B and C)
--   BlackwellDress.apply(workspace.Map.Level1); BlackwellShadows.apply(workspace.Map.Level1)
-- Second round (user 2026-12-16): kit D = maps/Blackwell/bw_dress2.py, the baths again, the barred cells, the padded cells
-- and the power room. Third round: kit E = bw_dress3.py, the morgue with the Vault Cell. Sub-Level B is left alone. REMOVED lists
-- what the user asked out or what kit D takes the place of.
-- BlackwellDress.restore(level) gives every part its clean colour back.
local ServerStorage = game:GetService("ServerStorage")

local BunkerDress = require(script.Parent.BunkerDress)
local LookStains = require(script.Parent.LookStains)

local BlackwellDress = {}

local KITS = { "A", "B", "C", "D", "E" }
-- the beds outside the cells ("stuck in new props"), the stair's bannisters ("glitches in the walls only the stairs are
-- needed": the plaster side body poked through the wall too), the bars-only pens (kit D has the whole cell)
local REMOVED = {
	Props = { "IronBed_s80", "IronBed_s81", "CageBay_s0", "CageBay_s2" },
	Static = { "GrandDescent_oak_0", "GrandDescent_iron_0", "GrandDescent_brass_0", "GrandDescent_plaster_0" },
}
local GEN = { 36, 72, 48, 96, -18, -6.9 } -- the power room: x0, x1, z0, z1, floor, under the beams
local MORGUE = { -36, 36, 48, 100, -18.6, -4 } -- the Vault Cell's room; Sub-Level B lies under it
local CAP = 13.5 -- nobody perches on the furniture (players only, zombies and shots pass)
local VARIANT = { Plaster = "LK_WallPlaster", CeramicTiles = "LK_Tile", Metal = "LK_PaintMetal", Brick = "LK_Brick", Wood = "LK_Wood", Concrete = "LK_Concrete" }

-- rooms that get damp and mould (inner wall faces): x0, x1, z0, z1, height, floor (0)
local ROOMS = {
	{ -61, -37, 73, 99, 14 }, { -109, -63, 49, 99, 13.4 }, { -35, 35, 49, 99, 13.4 }, { 141, 169, -35, 47, 13.4 }, { 37, 139, -35, -11, 14 },
	{ 37, 139, -9, 35, 14 }, { -109, -37, -3, 35, 14 }, { 37, 71, 49, 83, 14 }, { -61, -37, -31, -5, 14 }, { -79, 95, 37, 47, 14 }, { 37, 71, 49, 95, 10, -18 }, { -35, 35, 49, 99, 12, -18 },
}
local SEED = 2612
local BROWN, GREEN, SOOT = Color3.fromRGB(64, 52, 38), Color3.fromRGB(54, 62, 44), Color3.fromRGB(26, 24, 22)

-- how the paint ages: less light, less colour, a lean toward grime. The map was already dim, so gently
local SHELL, PROP, GARDEN = 0.86, 0.92, 0.82
local SATURATION, LEAN, GRIME = 0.84, 0.1, Color3.fromRGB(62, 54, 42)
local KEEP = { "Glow", "Sign", "Plaque", "Portrait", "Screen", "Lamp", "Bulb", "Pendant", "Sconce", "Seal", "Vault", "Fuse", "Clock" }

local function ghost(p: BasePart)
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
end

local function look(m: Instance)
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") then
			ghost(p)
			p.Anchored = true
			local _, sat, v = p.Color:ToHSV()
			if p.Transparency > 0 then -- dusty panes; Build/Remodel made them see-through for a shop cooler
				p.Transparency, p.Reflectance = 0, 0.06
				p.Color = p:GetAttribute("Glass") or Color3.fromRGB(34, 42, 46)
			elseif p.Material == Enum.Material.Metal and sat > 0.4 and v > 0.3 then
				p.MaterialVariant = "LK_Brass"
			else
				p.MaterialVariant = VARIANT[p.Material.Name] or ""
			end
		end
	end
end

local function boxes(m: Model, kit)
	local f = m:FindFirstChild("Colliders") or Instance.new("Folder")
	f.Name = "Colliders"
	f.Parent = m
	for room, list in kit.Boxes do
		for _, b in list do
			local x0, x1, top, z0, z1 = b[2], b[3], b[4], b[5], b[6]
			local x, z = (x0 + x1) / 2, (z0 + z1) / 2
			local floor, over = 0, CAP
			if top < -1 then
				floor, over = GEN[5], GEN[6]
			end
			local box = BunkerDress.invisible(room .. b[1], CFrame.new(x, (floor + top) / 2, z), Vector3.new(x1 - x0, top - floor, z1 - z0), f)
			box.CanQuery = not b[1]:find("^Cage") -- shots go through the bars
			if top < over - 1 then
				local cap = BunkerDress.invisible(room .. b[1] .. "Cap", CFrame.new(x, (top + over) / 2, z), Vector3.new(x1 - x0, over - top, z1 - z0), f)
				cap.CollisionGroup, cap.CanQuery = "PlayerWall", false
				local pass = Instance.new("PathfindingModifier")
				pass.PassThrough = true
				pass.Parent = cap
			end
		end
	end
end

local function kept(path: string): boolean
	for _, k in KEEP do
		if path:find(k) then
			return true
		end
	end
	return false
end

local function age(structure: Instance, dress: Model): number
	local rng, n = Random.new(SEED), 0
	for _, root in { structure:FindFirstChild("Blackwell"), dress } do
		for _, p in root:GetDescendants() do
			if not p:IsA("BasePart") or p.Transparency > 0.1 or p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass then
				continue
			end
			local c, s = p.ExtentsCFrame.Position, p.ExtentsSize
			local gen = c.X > GEN[1] and c.X < GEN[2] and c.Z > GEN[3] and c.Z < GEN[4]
			local morgue = c.X > MORGUE[1] and c.X < MORGUE[2] and c.Z > MORGUE[3] and c.Z < MORGUE[4] and c.Y > MORGUE[5] and c.Y < MORGUE[6]
			if (c.Y + s.Y / 2 < -0.5 and not gen and not morgue) or kept(p:GetFullName()) then
				continue -- Sub-Level B stays as it is
			elseif c.Y > 16 and c.Z > 36 and c.Z < 48 and c.X < 36 and c.X > -62 and s.Magnitude < 30 then
				continue -- the Warden's floor is the user's own
			end
			local clean = p:GetAttribute("Clean") or p.Color
			p:SetAttribute("Clean", clean)
			local k = if c.Z < -36.2 then GARDEN elseif p.Name:find("Shell") or root == dress then SHELL else PROP
			local h, sat, v = (clean :: Color3):ToHSV()
			p.Color = Color3.fromHSV(h, sat * SATURATION, math.min(1, v * k * rng:NextNumber(0.96, 1.04))):Lerp(GRIME, LEAN * math.min(1, v * 1.6))
			n += 1
		end
	end
	return n
end

function BlackwellDress.restore(level: Instance)
	for _, p in level:GetDescendants() do
		local clean = p:GetAttribute("Clean")
		if clean then
			(p :: BasePart).Color = clean
			p:SetAttribute("Clean", nil)
		end
	end
end

-- mould at the foot of the walls, water down from the ceiling, a little soot: the stain cards the map already uses
local function grime(level: Instance, m: Model): number
	local rng, count, f = Random.new(SEED), 0, Instance.new("Folder")
	f.Name = "Stains"
	f.Parent = m
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local walls = {}
	for _, c in level.Structure:GetChildren() do
		if c ~= m then
			table.insert(walls, c) -- (not our own furniture boxes: a stain would hang on their air)
		end
	end
	params.FilterDescendantsInstances = walls
	local clear = {} -- nothing over a wall buy, a window or the writing
	for _, name in { "Buyables", "Windows", "WallBuys", "Decals" } do
		local g = level:FindFirstChild(name)
		for _, d in if g then g:GetChildren() else {} do
			if name ~= "Decals" or d.Name:find("Graffiti") or d.Name:find("Sign") then
				table.insert(clear, if d:IsA("BasePart") then d.Position else (d :: Model):GetPivot().Position)
			end
		end
	end
	local function try(at: Vector3, out: Vector3, w: number, h: number, kind: string, color: Color3, tr: number)
		for _, c in clear do
			if (c - at).Magnitude < 3.4 + w / 2 then
				return
			end
		end
		local side, depth = out:Cross(Vector3.yAxis), nil
		for _, e in { Vector2.zero, Vector2.new(-0.45, -0.4), Vector2.new(0.45, -0.4), Vector2.new(-0.45, 0.4), Vector2.new(0.45, 0.4) } do
			local hit = workspace:Raycast(at + out * 1.6 + side * (e.X * w) + Vector3.yAxis * (e.Y * h), -out * 2.4, params)
			if not hit or (depth and math.abs(hit.Distance - depth) > 0.3) then
				return -- an opening, a corner, furniture
			end
			depth = math.min(depth or 9, hit.Distance)
		end
		local pos = at + out * (1.6 - depth + 0.05)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Transparency, p.Anchored = "Grime_" .. kind, Vector3.new(w, h, 0.02), CFrame.lookAt(pos, pos + out), 1, true
		ghost(p)
		local d = Instance.new("Decal")
		d.Texture, d.Face, d.Color3, d.Transparency = "rbxassetid://" .. LookStains.IMAGES[kind], Enum.NormalId.Front, color, tr
		d.Parent = p
		p.Parent = f
		count += 1
	end
	local GENROOM = ROOMS[11]
	for _, r in ROOMS do
		local floor = r[6] or 0
		for _, s in { { "x", r[1], r[3], r[4], 1 }, { "x", r[2], r[3], r[4], -1 }, { "z", r[3], r[1], r[2], 1 }, { "z", r[4], r[1], r[2], -1 } } do
			local dir = (if s[1] == "x" then Vector3.xAxis else Vector3.zAxis) * s[5]
			local u = s[3] + rng:NextNumber(2, 7)
			while u < s[4] - 2 do
				local function at(y: number)
					return if s[1] == "x" then Vector3.new(s[2], floor + y, u) else Vector3.new(u, floor + y, s[2])
				end
				local roll = rng:NextNumber()
				if roll < 0.45 and r ~= GENROOM then -- (the power room has a brick dado there)
					try(at(2.2), dir, rng:NextNumber(3.5, 5.5), rng:NextNumber(2, 2.6), "mould", GREEN, rng:NextNumber(0.2, 0.4))
				elseif roll < 0.85 then
					local h = rng:NextNumber(3, 4.8)
					try(at(r[5] - 1.8 - h / 2), dir, rng:NextNumber(2.2, 3.6), h, "damp", BROWN, rng:NextNumber(0.15, 0.35))
				else
					try(at(rng:NextNumber(6, 8)), dir, rng:NextNumber(3.5, 4.5), rng:NextNumber(3, 4), "soot", SOOT, rng:NextNumber(0.3, 0.5))
				end
				u += rng:NextNumber(9, 15)
			end
		end
	end
	return count
end

local function kitOf(k: string): (Instance, any)
	local name = "BlackwellDressKit" .. k
	return assert(ServerStorage:FindFirstChild(name), "assemble " .. name .. " first"), require(script.Parent[name]) :: any
end

local function placed(t: Model, kit, parent: Instance)
	local c = t:Clone()
	for _, p in c:GetChildren() do
		local info = kit.Parts[p.Name]
		if info and info[1] == "Glass" then
			p:SetAttribute("Glass", Color3.fromRGB(info[2], info[3], info[4]))
		end
	end
	c:PivotTo(CFrame.identity)
	c.Parent = parent
end

-- A re-exported kit goes in without a full apply (user 2026-12-17: sink out, ceiling-hole slats trimmed): only that kit's
-- Models are swapped, so hand edits in the rest stay; the furniture boxes are rebuilt from every kit.
--   BlackwellDress.swap(workspace.Map.Level1, { "A", "B", "E" }), then GrimePass.apply + BlackwellShadows.apply
function BlackwellDress.swap(level: Instance, kits: { string }): string
	local m = assert(level.Structure:FindFirstChild("BlackwellDress"), "run apply first") :: Model
	local fresh, n = Instance.new("Model"), 0
	for _, k in kits do
		local folder, kit = kitOf(k)
		for _, t in folder:GetChildren() do
			if t:IsA("Model") then
				local old = m:FindFirstChild(t.Name)
				if old then
					old:Destroy()
				end
				placed(t, kit, fresh)
				n += 1
			end
		end
	end
	look(fresh)
	for _, c in fresh:GetChildren() do
		c.Parent = m
	end
	fresh:Destroy()
	local cols = m:FindFirstChild("Colliders")
	if cols then
		cols:ClearAllChildren()
	end
	for _, k in KITS do
		boxes(m, select(2, kitOf(k)))
	end
	return ("%d props swapped, %d boxes"):format(n, #m.Colliders:GetChildren())
end

function BlackwellDress.apply(level: Instance): string
	local structure = level.Structure
	local old = structure:FindFirstChild("BlackwellDress")
	if old then
		old:Destroy()
	end
	for folder, names in REMOVED do
		for _, d in structure.Blackwell[folder]:GetChildren() do
			if table.find(names, d.Name) then
				d:Destroy()
			end
		end
	end
	local m, props = Instance.new("Model"), 0
	m.Name = "BlackwellDress"
	for _, k in KITS do
		local folder, kit = kitOf(k)
		for _, t in folder:GetChildren() do
			if t:IsA("Model") then
				placed(t, kit, m)
				props += 1
			end
		end
		boxes(m, kit)
	end
	look(m)
	m.Parent = structure
	local painted = age(structure, m)
	return ("%d props, %d parts; %d aged, %d stains"):format(props, #m:GetDescendants(), painted, grime(level, m))
end

return BlackwellDress
