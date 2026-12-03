-- Glove skins (user 2026-12-03: CS-style glove finishes, each glove its own pattern; Config/GloveSkins). Every glove
-- renderer (first-person GloveKit, the ability arms, teammates' hands, the shop / bundle / pass previews) paints its
-- parts by TONE: Fabric (the patterned cloth), FabricDark (pads, strap), Leather (palm, finger tips), Plate (knuckle
-- guards), Stitch, Velcro. A tone is { Color, Material?, Reflectance?, Tex?, Tile?, TexColor? }:
--   Tex       a seamless tile (image id) put on every face of the part as Textures, StudsPerTile = Tile x the hand's
--             width (square, so it never stretches), offset by each face's corner in the HAND's frame so the pattern
--             runs on across the glove's parts (the gun Skin module's wrap, Shared/Modules/Skin)
--   TexColor  multiplies the tile (the grey leather overlays take the tone's colour)
-- Emblem on the back of the hand (GloveSkin.emblem): glove.Art = an image id on a thin square panel (a sticker), or
-- glove.Badge = a raised 3D badge built from Parts (Gilded's gold laurel crest: metal, stepped bevels that catch light).
-- Cheap: ids are shared, everything is set once when the glove changes; textures follow their part's visibility through
-- property signals (no per-frame work).
local GloveSkin = {}

local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

local texOf = setmetatable({}, { __mode = "k" }) -- part -> { Texture | Decal }
local artOf = setmetatable({}, { __mode = "k" }) -- part -> its art panel
local badgeOf = setmetatable({}, { __mode = "k" }) -- part -> its 3D badge pieces
local hooked = setmetatable({}, { __mode = "k" })

-- the tone `name` of glove g, or nil (a glove without Tones keeps each renderer's own look: Standard)
function GloveSkin.tone(g, name: string)
	return g and g.Tones and g.Tones[name]
end

-- a face's texture axes (part space), as in Shared/Modules/Skin (measured in Studio: sides up = +Y, Top's up = +Z)
local function faceAxes(face: Enum.NormalId, size: Vector3)
	local n = Vector3.FromNormalId(face)
	local up = (face == Enum.NormalId.Top and Vector3.new(0, 0, 1)) or (face == Enum.NormalId.Bottom and Vector3.new(0, 0, -1)) or Vector3.yAxis
	local right = (-n):Cross(up)
	return n, right, up, math.abs(right:Dot(size)), math.abs(up:Dot(size)), math.abs(n:Dot(size))
end

local function sync(part: BasePart)
	local hide = math.max(part.Transparency, part.LocalTransparencyModifier)
	for _, t in texOf[part] or {} do
		if t:IsA("BasePart") then -- (a badge piece: follows the anchor's own visibility)
			t.Transparency = part.Transparency
			t.LocalTransparencyModifier = part.LocalTransparencyModifier
		else
			t.Transparency = hide
		end
	end
end

local function hook(part: BasePart)
	if hooked[part] then
		return
	end
	hooked[part] = true
	part:GetPropertyChangedSignal("Transparency"):Connect(function()
		sync(part)
	end)
	part:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
		sync(part)
	end)
end

-- take a part's glove textures and art panel off
function GloveSkin.clear(part: BasePart)
	for _, t in texOf[part] or {} do
		t:Destroy()
	end
	texOf[part] = nil
	if artOf[part] then
		artOf[part]:Destroy()
		artOf[part] = nil
	end
	for _, p in badgeOf[part] or {} do
		p:Destroy()
	end
	badgeOf[part] = nil
end

-- paint `part` in tone spec t; frame / unit = the hand's CFrame and width (studs) the tile is laid out in
function GloveSkin.paint(part: BasePart, t, frame: CFrame?, unit: number?)
	GloveSkin.clear(part)
	part.Color = t.Color
	part.Material = t.Material or Enum.Material.SmoothPlastic
	part.Reflectance = t.Reflectance or 0
	if not (t.Tex and t.Tex ~= 0 and frame and unit) then
		return
	end
	local tile = unit * (t.Tile or 1)
	local rel = frame:ToObjectSpace(part.CFrame)
	local id = "rbxassetid://" .. t.Tex
	local list = {}
	for _, face in FACES do
		local n, right, up, w, h, d = faceAxes(face, part.Size)
		-- (slivers: a stitch line's edge faces would only add draws)
		if w > tile * 0.04 and h > tile * 0.04 then
			local corner = rel:PointToWorldSpace(n * d / 2 - right * w / 2 + up * h / 2)
			local uG, vG = rel:VectorToWorldSpace(right), rel:VectorToWorldSpace(-up)
			local tex = Instance.new("Texture")
			tex.Name = "GloveTex"
			tex.Texture = id
			tex.Face = face
			tex.StudsPerTileU, tex.StudsPerTileV = tile, tile
			tex.OffsetStudsU = corner:Dot(uG) % tile
			tex.OffsetStudsV = corner:Dot(vG) % tile
			if t.TexColor then
				tex.Color3 = t.TexColor
			end
			tex.Parent = part
			table.insert(list, tex)
		end
	end
	texOf[part] = list
	hook(part)
	sync(part)
end

local function attach(anchor: BasePart, list: { Instance })
	local cur = texOf[anchor] or {}
	for _, x in list do
		table.insert(cur, x)
	end
	texOf[anchor] = cur
	hook(anchor)
	sync(anchor)
end

-- ── the 3D badge (glove.Badge): built on cf (the same frame as an art panel: -Z out of the hand, +Y to the fingers),
-- `size` studs across. "Laurel": a stepped gold coin (dark gold base, polished bevel, black enamel field), a raised
-- five-point star (wedge pairs) and two laurel branches of small leaf blocks.
local GOLD = Color3.fromRGB(232, 184, 70)
local GOLD_D = Color3.fromRGB(150, 102, 28)
local ENAMEL = Color3.fromRGB(22, 18, 16)
local function badgeParts(anchor: BasePart, cf: CFrame, D: number): { BasePart }
	local out = {}
	local right, up, outV = cf.XVector, cf.YVector, -cf.ZVector
	local function make(class: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, refl: number)
		local p = Instance.new(class) :: BasePart
		p.Name = "Glove_Badge"
		p.Size = Vector3.new(math.max(size.X, 0.002), math.max(size.Y, 0.002), math.max(size.Z, 0.002))
		p.CFrame = at
		p.Color, p.Material, p.Reflectance = color, material, refl
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.Anchored = anchor.Anchored
		if not p.Anchored then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = anchor, p
			w.Parent = p
		end
		table.insert(out, p)
		return p
	end
	local function at2(x: number, y: number, h: number): Vector3
		return cf.Position + right * (x * D) + up * (y * D) + outV * (h * D)
	end
	-- stepped discs (a Roblox cylinder runs along its X: point X out of the hand)
	local function disc(dia: number, top: number, thick: number, color: Color3, material: Enum.Material, refl: number)
		local c = at2(0, 0, top - thick / 2)
		local p = make("Part", Vector3.new(thick * D, dia * D, dia * D), CFrame.fromMatrix(c, outV, up, outV:Cross(up)), color, material, refl)
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(thick * D, dia * D, dia * D)
	end
	disc(1.0, 0.06, 0.06, GOLD_D, Enum.Material.Metal, 0.2)
	disc(0.92, 0.1, 0.05, GOLD, Enum.Material.Metal, 0.45)
	disc(0.72, 0.12, 0.03, ENAMEL, Enum.Material.SmoothPlastic, 0.15)
	-- the star: five points of two mirrored wedges each, over a small hub
	local h = 0.155
	disc(0.16, h + 0.03, 0.06, GOLD, Enum.Material.Metal, 0.5)
	local r0, r1, hw, th = 0.05, 0.24, 0.07, 0.05
	for k = 0, 4 do
		local a = math.pi / 2 + k * math.pi * 2 / 5
		local dir = right * math.cos(a) + up * math.sin(a)
		local perp = outV:Cross(dir)
		local L = r1 - r0
		local base = at2(math.cos(a) * r0, math.sin(a) * r0, h)
		local c1 = base + dir * (L * D / 2) + perp * (hw * D / 2)
		local c2 = base + dir * (L * D / 2) - perp * (hw * D / 2)
		make("WedgePart", Vector3.new(th * D, hw * D, L * D), CFrame.fromMatrix(c1, outV, perp, -dir), GOLD, Enum.Material.Metal, 0.5)
		make("WedgePart", Vector3.new(th * D, hw * D, L * D), CFrame.fromMatrix(c2, -outV, -perp, -dir), GOLD, Enum.Material.Metal, 0.5)
	end
	-- laurel: seven leaves a side up the field's rim, each tilted along the branch (bigger: 0.11 long read as dots)
	for _, side in { -1, 1 } do
		for i = 0, 6 do
			local a = math.rad(-115 + i * 23) -- from the bottom up the side
			local x, y = side * math.cos(a + math.pi / 2) * 0.29, math.sin(a + math.pi / 2) * -0.29
			local tang = (right * (side * -math.sin(a + math.pi / 2)) + up * (-math.cos(a + math.pi / 2))).Unit
			local leafDir = (tang * 0.8 + (right * side) * 0.45).Unit
			local yv = outV:Cross(leafDir)
			make("Part", Vector3.new(0.03 * D, 0.065 * D, 0.15 * D), CFrame.fromMatrix(at2(x, y, 0.135), outV, yv, outV:Cross(yv)), GOLD, Enum.Material.Metal, 0.45)
		end
	end
	for _, p in out do
		p.Parent = anchor
	end
	return out
end

-- the glove's emblem on the back of the hand (an art sticker or a 3D badge), on cf, `size` studs across
function GloveSkin.emblem(anchor: BasePart, g, cf: CFrame, size: number)
	if g and g.Badge then
		GloveSkin.art(anchor, nil, cf, size) -- (clears an old one)
		local parts = badgeParts(anchor, cf, size)
		badgeOf[anchor] = parts
		attach(anchor, parts)
	else
		GloveSkin.art(anchor, g and g.Art, cf, size)
	end
end

-- the art emblem: a square panel `size` studs wide at cf (its -Z / Front face shows the emblem: point cf's look
-- vector OUT of the back of the hand, its up vector to the fingers; cf must be right-handed). It is welded to `anchor`, shows and hides with it,
-- and goes when GloveSkin.clear(anchor) runs or the anchor is destroyed.
function GloveSkin.art(anchor: BasePart, id: number?, cf: CFrame, size: number): BasePart?
	if artOf[anchor] then
		artOf[anchor]:Destroy()
		artOf[anchor] = nil
	end
	for _, p in badgeOf[anchor] or {} do
		p:Destroy()
	end
	badgeOf[anchor] = nil
	if not id or id == 0 then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = "Glove_Art"
	p.Size = Vector3.new(size, size, 0.004)
	p.CFrame = cf
	p.Transparency = 1
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.Anchored = anchor.Anchored
	local dec = Instance.new("Decal")
	dec.Texture = "rbxassetid://" .. id
	dec.Face = Enum.NormalId.Front
	dec.Parent = p
	if not p.Anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = anchor, p
		w.Parent = p
	end
	p.Parent = anchor
	artOf[anchor] = p
	-- the decal is listed on the anchor, so it follows the anchor's visibility
	attach(anchor, { dec })
	return p
end

-- ── the preview glove (Config/GloveModel: the Standard glove from Blender, tools/gloves) for the shop, the bundle room
-- and the pass: glove g at `at` (the hand upright, back of the hand facing at's +Z), `k` studs per model unit
local GloveModel = require(script.Parent.Parent.Config.GloveModel)
local PLAIN = {
	Leather = Color3.fromRGB(61, 48, 38), Plate = Color3.fromRGB(42, 43, 41), Stitch = Color3.fromRGB(227, 220, 198),
	Velcro = Color3.fromRGB(27, 27, 28), Skin = Color3.fromRGB(176, 128, 100),
}
function GloveSkin.hand(g, at: CFrame, k: number, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = "Glove"
	local unit = 0.94 * k
	local shell
	for _, e in GloveModel do
		local c = e[4]
		local p = Instance.new("Part")
		p.Name = e[1]
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size = Vector3.new(e[3][1], e[3][2], e[3][3]) * k
		p.CFrame = at * CFrame.new(c[1] * k, c[2] * k, c[3] * k, c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12])
		local tone = e[2]
		local t = GloveSkin.tone(g, tone)
		if t then
			GloveSkin.paint(p, t, at, unit)
		else
			-- (no tones: the plain look the bundle room always had)
			p.Color = if tone == "Fabric" then g.Color elseif tone == "FabricDark" then g.Color:Lerp(Color3.new(0, 0, 0), 0.25) else PLAIN[tone] or g.Color
			p.Material = if tone == "Fabric" or tone == "FabricDark" then (g.Material or Enum.Material.Fabric) else Enum.Material.SmoothPlastic
			p.Reflectance = if tone == "Fabric" then (g.Reflectance or 0) else 0
		end
		p.Parent = m
		if e[1] == "BackShell" then
			shell = p
		end
	end
	if shell and (g.Art or g.Badge) then
		-- over the padded back (pads top out at z 0.25 in model units), the emblem's top towards the fingers
		local cf = at * CFrame.fromMatrix(Vector3.new(0, 0.08, 0.262) * k, -Vector3.xAxis, Vector3.yAxis, -Vector3.zAxis)
		GloveSkin.emblem(shell, g, cf, 0.6 * k)
	end
	m.PrimaryPart = shell
	m.Parent = parent
	return m
end

-- the asset ids a glove uses (for PreloadAsync)
function GloveSkin.ids(g): { string }
	local out, seen = {}, {}
	local function add(id)
		if id and id ~= 0 and not seen[id] then
			seen[id] = true
			table.insert(out, "rbxassetid://" .. id)
		end
	end
	for _, t in (g and g.Tones) or {} do
		add(t.Tex)
	end
	add(g and g.Art)
	return out
end

return GloveSkin
