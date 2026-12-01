-- Puts a weapon skin (Config/Skins) on a gun model built from Parts, the way Roblox shooters do it: every visible face
-- of every part gets a Texture of the skin's seamless tile. The tiles are lined up in the GUN's space (each face's
-- offset is its corner's position along the face's axes, measured from the gun's pivot), so the pattern runs on across
-- neighbouring parts like one wrap instead of restarting on each part. Skins with cut-outs turn the parts Neon in the
-- skin's glow colour under the texture, so the cut-outs glow.
--   Skin.apply(model, key)   (Skin.apply(model, nil) = back to the gun's own look)
-- Only part of each gun is skinned (see apply: panels / accent / its own finish). Left alone: glass, neon, see-through parts and the named bits that must keep their look (sights, lenses, the Nova's
-- jar, muzzle flash). A part hidden later (a mag during a reload) hides its textures with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Skins)

local Skin = {}

local BY_KEY = {}
for _, s in Config.List do
	BY_KEY[s.Key] = s
end
Skin.byKey = BY_KEY

local SKIP_MAT = {
	[Enum.Material.Glass] = true,
	[Enum.Material.Neon] = true,
	[Enum.Material.ForceField] = true,
}
-- (not "Tip": the knife's blade tip is TipUpper / TipLower / TipEdge, and it stayed bare: "missing skin part at the top")
local SKIP_NAME = { "Lens", "Reticle", "Sight", "Dot", "Flash", "Muzzle", "Jar", "Glow", "Laser" }

local TINY = 0.14 -- parts whose longest side is under this share of the tile keep their own finish
local PANELS = 0.78 -- share of the gun's panel area (largest parts first) that takes the pattern (0.62 left gaps)
local ACCENTS = 0.14
local LONG = 0.4 -- a part at least this share of the weapon's length always takes the pattern (blade spine, slide
-- chamfers: left bare they ran as bare stripes through the skin) -- the next share takes the skin's solid Accent colour; the rest keeps the gun's own finish

local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

-- per model: { [part] = { color, material, textures = {...}, conns = {...} } }
local state = setmetatable({}, { __mode = "k" })

-- Chrome / Gold shine (user 2026-12-02: "the gold and chrome need to shine"). On the night maps Reflectance alone has
-- nothing bright to mirror, so every face of a polished skin also carries a soft white highlight band (SHEEN) that
-- sweeps along the metal; its base offset is the face's own spot in gun space, so the band runs across the whole
-- weapon as one sheen. Client only, one loop for all of them.
local SHEEN = "rbxassetid://104427704696927"
local SHEEN_SPEED = 0.35 -- tiles a second
local sheens = setmetatable({}, { __mode = "k" }) -- Texture -> { u0, tile }
if RunService:IsClient() then
	RunService.RenderStepped:Connect(function()
		local t = os.clock() * SHEEN_SPEED
		for tex, d in sheens do
			if tex.Parent then
				tex.OffsetStudsU = (d.u0 + t * d.tile) % (d.tile * 2.5)
			else
				sheens[tex] = nil
			end
		end
	end)
end

local function skipped(p: BasePart): boolean
	if SKIP_MAT[p.Material] or p.Transparency >= 0.5 or p:GetAttribute("NoSkin") then
		return true
	end
	for _, pat in SKIP_NAME do
		if p.Name:find(pat) then
			return true
		end
	end
	return false
end

-- a face's texture axes (part space): u to the right and v down as seen from outside, and its width / height
local function faceAxes(face: Enum.NormalId, size: Vector3)
	local n = Vector3.FromNormalId(face)
	-- (measured in Studio with a quadrant test image: sides have up = +Y; the top face's up is +Z, so its u runs -X)
	local up = (face == Enum.NormalId.Top and Vector3.new(0, 0, 1)) or (face == Enum.NormalId.Bottom and Vector3.new(0, 0, -1)) or Vector3.yAxis
	local right = (-n):Cross(up)
	local w = math.abs(right:Dot(size))
	local h = math.abs(up:Dot(size))
	local d = math.abs(n:Dot(size))
	return n, right, up, w, h, d
end

local function clear(model: Model)
	local st = state[model]
	if not st then
		return
	end
	for p, s in st do
		for _, t in s.textures do
			t:Destroy()
		end
		for _, c in s.conns do
			c:Disconnect()
		end
		if p.Parent then
			p.Color, p.Material, p.Reflectance = s.color, s.material, s.reflectance or 0
		end
	end
	state[model] = nil
end

function Skin.apply(model: Model, key: string?)
	clear(model)
	local skin = key and BY_KEY[key]
	if not skin or not skin.Texture or skin.Texture == 0 then
		return
	end
	-- the tile follows the gun's middle dimension (its height), not its length: the cells come out the same size on a
	-- pistol and a rifle (scaled to length, a rifle's were 3x a pistol's and its receiver showed one black cell)
	local _, size = model:GetBoundingBox()
	local dims = { size.X, size.Y, size.Z }
	table.sort(dims)
	local tile = dims[2] * (skin.Tile or 1)
	local pivot = model:GetPivot()
	local id = "rbxassetid://" .. skin.Texture
	local st = {}
	state[model] = st

	-- Each gun wears the skin its own way (user 2026-12-02: "each gun needs its own individuality ... it cant all be
	-- plastered in it"): its biggest panels (the largest faces: slide, receiver, stock, handguard) take the pattern, the
	-- next tier of parts takes the skin's solid Accent colour, and the rest (hardware, round and tiny parts) keeps the
	-- gun's own finish. The split falls by each gun's own parts, so a pistol, a rifle and a shotgun read differently.
	local cands = {}
	local total = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not skipped(p) then
			local round = p:IsA("Part") and (p.Shape == Enum.PartType.Cylinder or p.Shape == Enum.PartType.Ball)
			local sz = p.Size
			if not round and math.max(sz.X, sz.Y, sz.Z) >= tile * TINY then
				local area = math.max(sz.X * sz.Y, sz.Y * sz.Z, sz.X * sz.Z)
				table.insert(cands, { p = p, area = area, long = math.max(sz.X, sz.Y, sz.Z) >= dims[3] * LONG })
				total += area
			end
		end
	end
	table.sort(cands, function(a, b)
		return a.area > b.area
	end)
	-- the pattern sits at a different spot on every gun (a seed from its name)
	local seed = 0
	for c in model.Name:gmatch(".") do
		seed = (seed * 31 + c:byte()) % 9973
	end
	local shiftU, shiftV = (seed % 97) / 97 * tile, (seed % 89) / 89 * tile

	local run = 0
	for _, c in cands do
		local p = c.p
		local share = run / math.max(total, 1e-6)
		run += c.area
		local role = (share < (skin.Panels or PANELS) or c.long) and "panel" or share < (skin.Panels or PANELS) + ACCENTS and "accent" or nil
		if role then
			local s = { color = p.Color, material = p.Material, reflectance = p.Reflectance, textures = {}, conns = {} }
			st[p] = s
			local finish = skin.Finish -- Chrome / Gold: a real mirror shine (Reflectance) under a faint brushed streak
			if role == "accent" then
				p.Material, p.Color = Enum.Material.SmoothPlastic, skin.Accent or Color3.fromRGB(24, 22, 28)
				if finish then
					p.Reflectance = finish.Reflectance * 0.5
				end
			else
				if finish then
					p.Material, p.Color, p.Reflectance = Enum.Material.SmoothPlastic, finish.Color, finish.Reflectance
				elseif skin.Glow then
					p.Material, p.Color = Enum.Material.Neon, skin.Glow
				else
					p.Material = Enum.Material.SmoothPlastic
				end
				local rel = pivot:ToObjectSpace(p.CFrame)
				for _, face in FACES do
					local n, right, up, w, h, d = faceAxes(face, p.Size)
					if w > 0.01 and h > 0.01 then
						-- the face's top-left corner and axes in gun space
						local corner = rel:PointToWorldSpace(n * d / 2 - right * w / 2 + up * h / 2)
						local uG, vG = rel:VectorToWorldSpace(right), rel:VectorToWorldSpace(-up)
						local t = Instance.new("Texture")
						t.Texture = id
						t.Face = face
						t.StudsPerTileU, t.StudsPerTileV = tile, tile
						-- (sign measured on a split block: a positive offset of the corner's own coordinate is seamless)
						t.OffsetStudsU = (corner:Dot(uG) + shiftU) % tile
						t.OffsetStudsV = (corner:Dot(vG) + shiftV) % tile
						t.Transparency = p.Transparency
						if finish then
							t.Color3 = finish.Streak or finish.Color -- the brushed streaks in the metal's own colour, never grey
						end
						t.Parent = p
						table.insert(s.textures, t)
						if finish then
							-- the sweeping highlight (one long tile, so a single band crosses the weapon at a time)
							local sh = Instance.new("Texture")
							sh.Texture = SHEEN
							sh.Face = face
							sh.Color3 = finish.Sheen or Color3.new(1, 1, 1)
							sh.StudsPerTileU, sh.StudsPerTileV = tile * 2.5, tile * 2.5
							sh.OffsetStudsV = corner:Dot(vG) % (tile * 2.5)
							sh.OffsetStudsU = corner:Dot(uG) % (tile * 2.5)
							sh.Transparency = p.Transparency
							sh.ZIndex = 2
							sh.Parent = p
							table.insert(s.textures, sh)
							sheens[sh] = { u0 = corner:Dot(uG), tile = tile }
						end
					end
				end
				-- hidden with the part (a mag during the reload, the arms' hide toggles)
				local function sync()
					local hide = math.max(p.Transparency, p.LocalTransparencyModifier)
					for _, t in s.textures do
						t.Transparency = hide
					end
				end
				table.insert(s.conns, p:GetPropertyChangedSignal("Transparency"):Connect(sync))
				table.insert(s.conns, p:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(sync))
			end
		end
	end
end

return Skin
