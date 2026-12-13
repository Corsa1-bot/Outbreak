--!strict
-- The ONE shared LOOK LIBRARY (dawn-build look.md, rules R7): textured surfaces for every map through MaterialVariants.
-- Images are near-white PBR maps tinted by each part's Color, so one set serves every colour of that surface on every
-- map (oak, walnut, pine = one wood set; Blackwell and Last Stop = the same ids). Each image is uploaded ONCE
-- (assets/ids.md "Look library"); variants are free, only images cost texture memory.
-- Budget (user 2026-12-12 "fully optimised"): colour 1024 where players look close, normal/rough 512, no metal map on
-- non-metals, flat 4 px metalness images; whole library <= 20 MB GPU texture per place (measured in Play, look.md).
--   require(game.ServerScriptService.Server.Build.LookLibrary:Clone()).apply(workspace.Map.Level1, "Blackwell")
--   (or "LastStop"): idempotent, Edit only, never needs a full build. clear(level) undoes it (LK_* and BW_* only).
-- Called by BuildBlackwell (after UserEdits) and BuildLevel2 (after Remodel). Client World/Look keeps Metal only on
-- parts with a variant (their MetalnessMap decides how metal they are).
local MaterialService = game:GetService("MaterialService")
local AssetService = game:GetService("AssetService")
local Build = script.Parent or (game:GetService("ServerScriptService") :: any).Server.Build
local LookStains = require((Build :: any).LookStains:Clone())

local M = {}

-- image ids (decal -> image resolved in Studio) and their size in px; the pilot's maps are reused where unchanged
M.IMAGES = {
	wood_c = { 138028027371701, 1024 }, wood_n = { 98002907717096, 512 }, wood_r = { 78386959217923, 512 }, -- v3b grain (v3 128994504594000 unused: too bold, lost the panel depth)
	wall_c = { 125355167762742, 1024 }, -- calm wall plaster for big surfaces (no recognisable smudges; user 2026-12-12)
	paint_c = { 113607707420926, 1024 }, paint_n = { 95372698149472, 512 }, paint_r = { 102789778706927, 512 },
	paint_m = { 87162171698007, 512 }, -- chips at .35 metal (full-metal chips went black at night); matches c3's chips
	-- c2 (user 2026-12-12 "too much of the same stain"): tiled maps carry NO distinct stain (paint cloud, wallpaper tide
	-- ring, concrete bands, tile grime removed; c3 paint chips mid-grey, never black; old 122265762341906 / 86969297984246 / 101005802088276 / 70714471353585 / 134134296451763 / 118596129899260 unused). Stains are placed cards: LookStains.
	wallpaper_c = { 136390226107169, 1024 }, wallpaper_r = { 93973983971557, 512 },
	concrete_c = { 76877803228234, 1024 }, concrete_n = { 138514461075223, 512 }, concrete_r = { 92423373710637, 512 },
	brick_c = { 118651039713945, 1024 }, -- b: brighter (v1 115904523383294 unused: darkened walls ~25%)
	brick_n = { 137360078903119, 512 }, brick_r = { 123257645461328, 512 },
	tile_c = { 93850616655812, 1024 }, tile_n = { 127417785381050, 512 }, tile_r = { 137013425365470, 512 },
	leather_c = { 77453265858181, 512 }, leather_n = { 124291758993011, 512 }, leather_r = { 125520712165620, 512 },
	brass_r = { 85615110552872, 512 },
	metal_white = { 108581455723546, 4 }, -- full metal: small brass only (largest side < 3 studs)
	metal_grey = { 117609879417674, 4 }, -- 0.35: big steel (a full-metal roof mirrors the black night sky)
}

-- variant -> base material, studs per tile, maps (c colour, n normal, r roughness, m metalness)
M.VARIANTS = {
	LK_Wood = { Enum.Material.Wood, 5, { c = "wood_c", n = "wood_n", r = "wood_r" } },
	LK_WoodInset = { Enum.Material.Wood, 2.5, { c = "wood_c", n = "wood_n", r = "wood_r" } }, -- the recessed layer: finer grain
	LK_Planks = { Enum.Material.WoodPlanks, 4, { c = "wood_c", n = "wood_n", r = "wood_r" } },
	LK_Plaster = { Enum.Material.Plaster, 8, { c = "paint_c", n = "paint_n", r = "paint_r" } },
	LK_Wallpaper = { Enum.Material.Plaster, 8, { c = "wallpaper_c", r = "wallpaper_r" } },
	LK_PaintPlastic = { Enum.Material.Plastic, 6, { c = "paint_c", n = "paint_n", r = "paint_r" } },
	LK_PaintSmooth = { Enum.Material.SmoothPlastic, 6, { c = "paint_c", n = "paint_n", r = "paint_r" } },
	LK_PaintMetal = { Enum.Material.Metal, 4, { c = "paint_c", n = "paint_n", r = "paint_r", m = "paint_m" } },
	-- BIG surfaces (largest side > 10 studs): the calm wall map at a long repeat, no chips/smudges to spot repeating
	LK_WallPlaster = { Enum.Material.Plaster, 20, { c = "wall_c" } },
	LK_WallMetal = { Enum.Material.Metal, 20, { c = "wall_c" } },
	LK_WallPlastic = { Enum.Material.Plastic, 20, { c = "wall_c" } },
	LK_WallSmooth = { Enum.Material.SmoothPlastic, 20, { c = "wall_c" } },
	LK_Steel = { Enum.Material.Metal, 16, { c = "wall_c", m = "metal_grey" } },
	LK_Brass = { Enum.Material.Metal, 2, { r = "brass_r", m = "metal_white" } },
	LK_Concrete = { Enum.Material.Concrete, 10, { c = "concrete_c", n = "concrete_n", r = "concrete_r" } },
	LK_Brick = { Enum.Material.Brick, 4, { c = "brick_c", n = "brick_n", r = "brick_r" } },
	LK_Tile = { Enum.Material.CeramicTiles, 6, { c = "tile_c", n = "tile_n", r = "tile_r" } },
	LK_Leather = { Enum.Material.Fabric, 2.5, { c = "leather_c", n = "leather_n", r = "leather_r" } },
	LK_LeatherL = { Enum.Material.Leather, 2.5, { c = "leather_c", n = "leather_n", r = "leather_r" } },
}

-- base material -> default variant (anything not listed keeps Roblox's own material: Granite, Slate, Grass, Ground,
-- Rubber, Glass, Neon, CorrodedMetal, Cardboard, DiamondPlate, Pebble, Mud, LeafyGrass)
local BY_MATERIAL: { [Enum.Material]: string } = {
	[Enum.Material.Wood] = "LK_Wood",
	[Enum.Material.WoodPlanks] = "LK_Planks",
	[Enum.Material.Plaster] = "LK_Plaster",
	[Enum.Material.Plastic] = "LK_PaintPlastic",
	[Enum.Material.SmoothPlastic] = "LK_PaintSmooth",
	[Enum.Material.Metal] = "LK_PaintMetal",
	[Enum.Material.Concrete] = "LK_Concrete",
	[Enum.Material.Brick] = "LK_Brick",
	[Enum.Material.CeramicTiles] = "LK_Tile",
	[Enum.Material.Leather] = "LK_LeatherL",
}

-- owners (any model between the part and the level) that are never dressed: foliage, road paint, signs/posters,
-- graffiti, FX, and the shared stations (they keep their own kit look)
-- ground slabs (roads, forecourt, lot) stay on Roblox Asphalt/Concrete: the concrete map made them near-black at night
local SKIP_OWNERS = { "^Static_Ground", "^Pine", "^Bush", "^Hedge", "^Leaves", "Tree", "^Ivy", "^Vine", "^Static_Glow",
	"Graffiti", "^Spray", "^Poster", "Sign", "^FX_", "^Gunsmith", "^PowerBox", "^PowerLever", "^PackAPunch", "^Vault" }
-- Fabric becomes leather only on upholstery; other fabric (canvas, curtains, mattresses) keeps Roblox Fabric
local UPHOLSTERY = { "^Armchair", "^Couch", "^TreatCouch", "^Booth", "^SunBeds", "^Stool", "Chair" }
-- Last Stop's big bare-steel owners: low metalness (night sky reflection), never the white map
local STEEL = { "^Static_Roofs", "^Chainlink", "^Static_GarageRibs", "^GarageRibs", "^Billboard", "^ScreenTower" }
-- Blackwell rooms whose plaster walls are papered (the Blender design marks paper rooms); every other room is painted
local PAPER_ROOMS = { warden = true, wardenhall = true, wardB = true, docsE = true, docsW = true, records = true }

local function anyMatch(name: string, pats: { string }): boolean
	for _, p in pats do
		if string.find(name, p) then return true end
	end
	return false
end

local function img(key: string): string
	return "rbxassetid://" .. M.IMAGES[key][1]
end

-- create/refresh the LK_* variants; drop the pilot's BW_*; never touch any other variant. Returns what was there.
local function variants(): { string }
	local before = {}
	for _, v in MaterialService:GetChildren() do
		table.insert(before, v.Name)
		if v:IsA("MaterialVariant") and (string.find(v.Name, "^BW_") or (string.find(v.Name, "^LK_") and not M.VARIANTS[v.Name])) then
			v:Destroy() -- the pilot's variants and retired library ones
		end
	end
	for name, v in M.VARIANTS do
		local found = MaterialService:FindFirstChild(name)
		local x: MaterialVariant = if found and found:IsA("MaterialVariant") then found else Instance.new("MaterialVariant")
		x.Name = name
		local maps = v[3]
		x.BaseMaterial, x.StudsPerTile = v[1], v[2]
		x.ColorMap = maps.c and img(maps.c) or ""
		x.NormalMap = maps.n and img(maps.n) or ""
		x.RoughnessMap = maps.r and img(maps.r) or ""
		x.MetalnessMap = maps.m and img(maps.m) or ""
		x.Parent = MaterialService
	end
	return before
end

-- share of a mesh's face area that is vertical (wall) vs flat (ceiling, floor, cap), from its real triangles
local function verticalShare(p: MeshPart): (number?, number)
	local ok, em = pcall(function()
		return AssetService:CreateEditableMeshAsync(Content.fromUri(p.MeshId))
	end)
	if not ok or not em then return nil, 0 end
	local hor, ver, down = 0, 0, 0
	for _, f in em:GetFaces() do
		local v = em:GetFaceVertices(f)
		local a, b, c = em:GetPosition(v[1]), em:GetPosition(v[2]), em:GetPosition(v[3])
		local n = (b - a):Cross(c - a)
		local area = n.Magnitude / 2
		if area > 1e-6 then
			local y = p.CFrame:VectorToWorldSpace(n.Unit).Y
			if math.abs(y) > 0.7 then hor += area else ver += area end
			if y < -0.7 then down += area end
		end
	end
	em:Destroy()
	return (hor + ver) > 0 and ver / (hor + ver) or nil, down
end

-- the variant for one part (nil = leave Roblox's material)
local function pick(p: BasePart, owners: { string }, map: string): string?
	local s = p.Size
	if p.Transparency > 0 or string.find(p.Name, "_Glow_") then return nil end
	if math.max(s.X, s.Y, s.Z) < 0.5 or math.min(s.X, s.Y, s.Z) < 0.06 then return nil end
	if p:IsA("MeshPart") and p.TextureID ~= "" then return nil end
	if p:FindFirstChildWhichIsA("SurfaceAppearance") then return nil end
	for _, o in owners do
		if anyMatch(o, SKIP_OWNERS) then return nil end
	end
	local m, c = p.Material, p.Color
	if m == Enum.Material.Fabric then
		for _, o in owners do
			if anyMatch(o, UPHOLSTERY) then return "LK_Leather" end
		end
		return nil
	end
	if m == Enum.Material.Metal then
		if math.max(s.X, s.Y, s.Z) < 3 and c.R > c.B * 1.6 and c.R > 0.25 then return "LK_Brass" end
		for _, o in owners do
			if anyMatch(o, STEEL) then return "LK_Steel" end
		end
		return "LK_PaintMetal"
	end
	if m == Enum.Material.Plaster and map == "Blackwell" and p:IsA("MeshPart") then
		for _, o in owners do
			local room = string.match(o, "^Shell_(.-)_plaster_%d+$")
			if room and PAPER_ROOMS[room] then
				local share, down = verticalShare(p)
				-- walls only: a part that is mostly ceiling / cornice cap / dado top stays painted plaster, and so does
				-- any chunk with ceiling under-faces (records coffer beams are 98% vertical but face down)
				if share and share > 0.8 and down < 2 then return "LK_Wallpaper" end
				return "LK_Plaster"
			end
		end
	end
	return BY_MATERIAL[m]
end

-- big surfaces never carry the chipped paint set (its stains repeat every few studs on walls, user 2026-12-12)
local CALM = { LK_Plaster = "LK_WallPlaster", LK_PaintMetal = "LK_WallMetal", LK_PaintPlastic = "LK_WallPlastic", LK_PaintSmooth = "LK_WallSmooth" }
M.BIG = 6 -- user 2026-12-12: chips only on small props; anything over ~6 studs gets the calm set

-- layered wood (panel frame vs recessed field, wainscot vs rail, desk top vs body) must keep its depth (user 2026-12-12):
-- in a model with 2+ wood chunks split at the biggest tone step, the darker layer gets the finer LK_WoodInset and is
-- darkened (from its stored base colour) until it is at most 82% of the lighter layer's value
M.INSET_RATIO = 0.82
local function woodLayers(model: Instance)
	local parts = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and (p.MaterialVariant == "LK_Wood" or p.MaterialVariant == "LK_WoodInset") then
			local base = p:GetAttribute("LookBaseColor")
			if typeof(base) ~= "Color3" then
				base = p.Color
				p:SetAttribute("LookBaseColor", base)
			end
			local _, _, v = (base :: Color3):ToHSV()
			table.insert(parts, { p = p, v = v, base = base })
		end
	end
	if #parts < 2 then return 0 end
	table.sort(parts, function(a, b) return a.v < b.v end)
	local cut, gap = 0, 0.015
	for i = 1, #parts - 1 do
		if parts[i + 1].v - parts[i].v > gap then cut, gap = i, parts[i + 1].v - parts[i].v end
	end
	for _, e in parts do
		e.p.MaterialVariant, e.p.Color = "LK_Wood", e.base
	end
	if cut == 0 then return 0 end
	local scale = math.min(1, M.INSET_RATIO * parts[cut + 1].v / math.max(parts[cut].v, 1e-3))
	for i = 1, cut do
		local e = parts[i]
		local h, sa, v = (e.base :: Color3):ToHSV()
		e.p.MaterialVariant = "LK_WoodInset"
		e.p.Color = Color3.fromHSV(h, sa, v * scale)
	end
	return cut
end

-- dress a level (Workspace.Map.Level1, or a map root): only its Structure; stations, windows, lights, FX untouched
function M.apply(level: Instance, map: string): { [string]: any }
	local before = variants()
	local scope = level:FindFirstChild("Structure") or level
	local counts: { [string]: number } = {}
	local total, cleared = 0, 0
	for i, p in scope:GetDescendants() do
		if i % 3000 == 0 then task.wait() end
		if p:IsA("BasePart") then
			local owners = {}
			local a = p.Parent
			while a and a ~= scope do
				table.insert(owners, a.Name)
				a = a.Parent
			end
			local v = pick(p, owners, map)
			if v and CALM[v] and math.max(p.Size.X, p.Size.Y, p.Size.Z) > M.BIG then v = CALM[v] end
			if v then
				p.MaterialVariant = v
				counts[v] = (counts[v] or 0) + 1
				total += 1
			elseif string.find(p.MaterialVariant, "^LK_") or string.find(p.MaterialVariant, "^BW_") then
				p.MaterialVariant = "" -- a rule changed: no stale library variant left behind
				cleared += 1
			end
		end
	end
	local insets = 0
	for i, m in scope:GetDescendants() do
		if i % 3000 == 0 then task.wait() end
		if m:IsA("Model") then insets += woodLayers(m) end
	end
	counts.LK_WoodInset = insets
	-- placed stain cards (+ Blackwell's story blood): varied, seeded, capped (LookStains)
	local stains = LookStains.place(level, map, function(p: BasePart): boolean
		local a = p.Parent
		while a and a ~= scope do
			if anyMatch(a.Name, SKIP_OWNERS) then return true end
			a = a.Parent
		end
		return false
	end)
	return { map = map, dressed = total, cleared = cleared, counts = counts, stains = stains, materialServiceBefore = before }
end

-- undo: LK_* / BW_* variants off every part under the level and out of MaterialService (nothing else is touched)
function M.clear(level: Instance): number
	local n = 0
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and (string.find(p.MaterialVariant, "^LK_") or string.find(p.MaterialVariant, "^BW_")) then
			p.MaterialVariant = ""
			n += 1
		end
		local base = p:GetAttribute("LookBaseColor")
		if p:IsA("BasePart") and typeof(base) == "Color3" then
			p.Color = base
			p:SetAttribute("LookBaseColor", nil)
		end
	end
	for _, v in MaterialService:GetChildren() do
		if v:IsA("MaterialVariant") and (string.find(v.Name, "^LK_") or string.find(v.Name, "^BW_")) then v:Destroy() end
	end
	return n
end

return M
