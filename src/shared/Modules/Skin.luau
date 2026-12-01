-- Puts a weapon skin (Config/Skins) on a gun model built from Parts, the way Roblox shooters do it: every visible face
-- of every part gets a Texture of the skin's seamless tile. The tiles are lined up in the GUN's space (each face's
-- offset is its corner's position along the face's axes, measured from the gun's pivot), so the pattern runs on across
-- neighbouring parts like one wrap instead of restarting on each part. Skins with cut-outs turn the parts Neon in the
-- skin's glow colour under the texture, so the cut-outs glow.
--   Skin.apply(model, key)   (Skin.apply(model, nil) = back to the gun's own look)
-- Tiny parts (under TINY of a tile) get the skin's plain Trim colour instead. Left alone: glass, neon, see-through parts and the named bits that must keep their look (sights, lenses, the Nova's
-- jar, muzzle flash). A part hidden later (a mag during a reload) hides its textures with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local SKIP_NAME = { "Lens", "Reticle", "Sight", "Dot", "Flash", "Muzzle", "Jar", "Glow", "Tip", "Laser" }

local TINY = 0.14 -- parts whose longest side is under this share of the tile get no pattern

local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

-- per model: { [part] = { color, material, textures = {...}, conns = {...} } }
local state = setmetatable({}, { __mode = "k" })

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
			p.Color, p.Material = s.color, s.material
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
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not skipped(p) then
			local s = { color = p.Color, material = p.Material, textures = {}, conns = {} }
			st[p] = s
			-- tiny bits (screws, grip ridges, pins) and round parts take the plain trim colour: a pattern on them reads as confetti
			-- (round parts too: a Texture smears into streaks round a cylinder or ball)
			local round = p:IsA("Part") and (p.Shape == Enum.PartType.Cylinder or p.Shape == Enum.PartType.Ball)
			if round or math.max(p.Size.X, p.Size.Y, p.Size.Z) < tile * TINY then
				p.Material, p.Color = Enum.Material.SmoothPlastic, skin.Trim or Color3.fromRGB(18, 16, 22)
				continue
			end
			if skin.Glow then
				p.Material, p.Color = Enum.Material.Neon, skin.Glow
			elseif skin.Base then
				p.Color = skin.Base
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
					t.OffsetStudsU = corner:Dot(uG) % tile
					t.OffsetStudsV = corner:Dot(vG) % tile
					t.Transparency = p.Transparency
					t.Parent = p
					table.insert(s.textures, t)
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

return Skin
