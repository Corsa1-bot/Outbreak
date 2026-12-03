-- Glove skins (user 2026-12-03: CS-style glove finishes, each glove its own pattern; Config/GloveSkins). Every glove
-- renderer (first-person GloveKit, the ability arms, teammates' hands, the shop / bundle / pass previews) paints its
-- parts by TONE: Fabric (the patterned cloth), FabricDark (pads, strap), Leather (palm, finger tips), Plate (knuckle
-- guards), Stitch, Velcro. A tone is { Color, Material?, Reflectance?, Tex?, Tile?, TexColor? }:
--   Tex       a seamless tile (image id) put on every face of the part as Textures, StudsPerTile = Tile x the hand's
--             width (square, so it never stretches), offset by each face's corner in the HAND's frame so the pattern
--             runs on across the glove's parts (the gun Skin module's wrap, Shared/Modules/Skin)
--   TexColor  multiplies the tile (the grey leather overlays take the tone's colour)
-- Art (glove.Art = image id): an emblem on a thin square panel on the back of the hand (GloveSkin.art).
-- Cheap: ids are shared, everything is set once when the glove changes; textures follow their part's visibility through
-- property signals (no per-frame work).
local GloveSkin = {}

local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

local texOf = setmetatable({}, { __mode = "k" }) -- part -> { Texture | Decal }
local artOf = setmetatable({}, { __mode = "k" }) -- part -> its art panel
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
		t.Transparency = hide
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

-- the art emblem: a square panel `size` studs wide at cf (its -Z / Front face shows the emblem: point cf's look
-- vector OUT of the back of the hand, its up vector to the fingers; cf must be right-handed). It is welded to `anchor`, shows and hides with it,
-- and goes when GloveSkin.clear(anchor) runs or the anchor is destroyed.
function GloveSkin.art(anchor: BasePart, id: number?, cf: CFrame, size: number): BasePart?
	if artOf[anchor] then
		artOf[anchor]:Destroy()
		artOf[anchor] = nil
	end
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
	local list = texOf[anchor] or {}
	table.insert(list, dec)
	texOf[anchor] = list
	hook(anchor)
	sync(anchor)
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
	if shell and g.Art then
		-- over the padded back (pads top out at z 0.25 in model units), the emblem's top towards the fingers
		local cf = at * CFrame.fromMatrix(Vector3.new(0, 0.08, 0.262) * k, -Vector3.xAxis, Vector3.yAxis, -Vector3.zAxis)
		GloveSkin.art(shell, g.Art, cf, 0.6 * k)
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
