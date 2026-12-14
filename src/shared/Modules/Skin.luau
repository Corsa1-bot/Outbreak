-- Puts a weapon skin (Config/Skins) on a gun model built from Parts, the way Roblox shooters do it: every visible face
-- of every part gets a Texture of the skin's seamless tile. The tiles are lined up in the GUN's space (each face's
-- offset is its corner's position along the face's axes, measured from the gun's pivot), so the pattern runs on across
-- neighbouring parts like one wrap instead of restarting on each part. Skins with cut-outs turn the parts Neon in the
-- skin's glow colour under the texture, so the cut-outs glow.
--   Skin.apply(model, key, name?)   (key nil = back to the gun's own look; name = the weapon, default the model's attr
--   Weapon or its Name: it picks the melee rules below and seeds where the pattern sits)
-- Only part of each gun is skinned (see apply: panels / accent / trim / its own finish). Left alone: glass, neon, see-through parts and the named bits that must keep their look (sights, lenses, the Nova's
-- jar, muzzle flash), and hardware (metal, cloth, near-black polymer). A part hidden later (a mag during a reload) hides its textures with it.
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

local TINY = 0.14 -- parts whose longest side is under this share of the tile skip the panel tiers (trim or hardware)
local PANELS = 0.78 -- share of the gun's panel area (largest parts first) that takes the pattern (0.62 left gaps)
local ACCENTS = 0.14
local LONG = 0.4 -- a part at least this share of the weapon's length always takes the pattern (blade spine, slide
-- chamfers: left bare they ran as bare stripes through the skin) -- the next share takes the skin's solid Accent colour; the rest keeps the gun's own finish

-- Melee wrap rules (user 2026-12-03: "skins don't work well on karambit and other melees -> they don't actually
-- cover/wrap it"). The gun rules left melees mostly bare: the karambit's blade is 14 small angled segments, all under the
-- TINY cut, and the knife's handle is round. A melee says by NAME which parts take the pattern (blade flats, handle
-- scales, the haft) and which the skin's Accent colour; everything else keeps its finish (the white edge strips, guards,
-- rings, screws, wear, tape). Hide = detail painted for the bare look that reads as stickers / scratches on a skin (the
-- blood smears, the Firebreak's wood grain lines): hidden while a skin is on.
--   Tile   the tile as a share of the weapon's LENGTH (x the skin's Tile): a small blade shows a few cells, not one smear
--   Round  true: round parts in Pattern take the texture too (hafts whose corners are cylinders); else the Accent colour
-- Angled segments (the karambit's curve and ring, the Hawk's beard) are UNBENT before the wrap (see unbend), so the
-- pattern runs along the curve as one piece instead of restarting at every segment.
local MELEE = {
	Karambit = {
		Tile = 0.36,
		Pattern = { "^Blade%d*$", "^Flat%d+[LR]$", "^Point[AB]$", "^Toe", "^TabWeb$", "^Panel%d[LR]$" },
		Accent = { "^Ring%d+$", "^ThumbTab$", "^GuardWeb$", "^GuardLip$" },
	},
	Knife = {
		Tile = 0.3,
		Round = true,
		Pattern = { "^Blade$", "^TipUpper$", "^TipLower$", "^Ricasso$", "^SawTooth%d", "^Handle$" },
		Accent = { "^GripRidge%d", "^Spine$", "^Fuller$" },
		Hide = { "^BloodSmear$" },
	},
	Hawk = {
		Tile = 0.3,
		Round = true,
		Pattern = { "^Head$", "^Eye_Tall$", "^Blade_Body%d", "^Blade_Front$", "^Blade_Neck$", "^Blade_Fill%d", "^Beard%d",
			"^Spike_Front$", "^Spike_Back$", "^Spike_Side[LR]$", "^Spike_Collar$", "^Handle$", "^Shaft_", "^Swell$" },
		Accent = { "^CheekPlate_", "^Eye_Cheek$", "^Eye_Corner", "^Knob_Wide$", "^Knob_Tall$", "^Knob_Corner", "^Paracord_" },
		Hide = { "^Blood_" },
	},
	Firebreak = {
		Tile = 0.2,
		Round = true,
		Pattern = { "^Head$", "^Blade_Body%d", "^Blade_End", "^Cheek%d$", "^Cheek_End", "^Pick_Neck$", "^Shoulder[LR]$",
			"^Pick_Side[LR]$", "^Pick_Corner", "^Pick_Face", "^Mark_Band[LR]$", "^Mark_Tooth", "^Handle$", "^Shaft_" },
		Accent = { "^Paint_Sleeve_", "^Knob_Top$", "^Knob_Bot$", "^Knob_Core$", "^Knob_Flare_", "^Knob_End_",
			"^Eye_Collar_Top$", "^Eye_Collar_Grip$" },
		Hide = { "^Grain", "^Knob_Grain", "^Blood_" },
	},
	Tsukiyo = {
		Tile = 0.15,
		Round = true,
		Pattern = { "^Blade$", "^Blade%d+_Ji$", "^Blade%d+_Hira$", "^Blade%d+_JiLip$", "^Blade%d+_JiFill$", "^Blade%d+_Mune$",
			"^Kissaki_Ji%d", "^Kissaki_Hira%d", "^Kissaki_Mune$", "^Fukura_Fill%d", "^Tsuka_Same_" },
		Accent = { "^Blade%d+_Shinogi$", "^Blade%d+_BoHi$", "^Kissaki_KoShinogi$", "^Yokote$", "^Tsuba_Plate$", "^Ito_" },
		Hide = { "^Blood_" },
	},
	Ripsaw = {
		Tile = 0.25,
		Pattern = { "^Handle$", "^TopCover$", "^ShellShoulder[LR]$", "^VentPlate$", "^FuelTank$", "^Bar$", "^BarPlate$",
			"^Trigger$", "^Lockout$" },
		Accent = { "^EngineBase$", "^RearGrip_", "^Brake$", "^BrakeLip$", "^BrakePanel$", "^BrakeArm[LR]$", "^FilterCover$",
			"^FrontHandle%d", "^FrontHandleJoint" },
	},
}
Skin.MELEE = MELEE
local CLOTH = { [Enum.Material.Fabric] = true, [Enum.Material.Leather] = true } -- an accent wrap stays cloth (paracord, ito)

local function matches(name: string, list): boolean
	for _, pat in list or {} do
		if name:match(pat) then
			return true
		end
	end
	return false
end

-- Trim (user 2026-12-14: "parts of the gun that dont get the skin, mainly these lines that need the skin tones": the
-- Kestrel's olive bevel lines and brass trim stayed their bare colour under every skin). Every gun part the panel / accent
-- tiers leave over is either HARDWARE (keeps its finish: metal, cloth, near-black / dark-grey polymer = barrel, bolt,
-- pins, rounds, black grips and caps) or PAINT. Paint in a patterned panel's own bare colour (the body's bevels, edge
-- strips, rails; not tiny) takes the pattern too (gun-space wrap, so a line runs on from its panel); round paint and paint in
-- any other colour (brass trim lines, tan mag spines) takes the skin's Trim tone (a darker tone measured from its tile).
local METAL = { [Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.Foil] = true }
local HW_VALUE, HW_SAT = 0.3, 0.2 -- darker and greyer than this = black hardware (Kestrel black 42,43,41 + grey bumps 62,64,66 stay)
local BODY_MATCH = 10 / 255 -- a leftover within this of a panel's bare colour (each channel) is body paint: it wraps
-- colour-coded working bits keep their colour on purpose: ammo (shotgun shells, rounds), the coil guns' copper windings,
-- insulators and leads, gauges / dials, selector + safety marks, warning / hazard stripes, sight ladder ticks, slings
local KEEP_NAME = { "^Shell%d", "^ShellBody", "^ShellCrimp", "RingShell", "TopShell", "^Round%d", "Bullet", "Insulator", "Winding",
	"Wind%d+$", "Gauge", "Dial", "Needle", "^Face$", "SelectorMark", "Safety", "Stencil", "Warning", "Hazard", "Tick%d", "Vial",
	"Indicator", "^Lead", "^Sling" }
local function hardware(p: BasePart): boolean
	-- (first-person copies are lifted by Combat/ViewLight: Metal -> SmoothPlastic, value x1.3; judge the bare finish)
	if METAL[p.Material] or CLOTH[p.Material] or p:GetAttribute("BareMetal") or matches(p.Name, KEEP_NAME) then
		return true
	end
	local _, sat, val = p.Color:ToHSV()
	return val / (p:GetAttribute("Lift") or 1) < HW_VALUE and sat < HW_SAT
end
Skin.hardware = hardware

-- Unbend: a map per part from gun space into an "unrolled" space where a run of angled segments lies flat, so a curved
-- blade wraps like one strip. Parts join into trees (Prim, smallest bend first) between neighbours that touch and turn
-- less than BEND from each other; a child is turned into its parent's frame about the point halfway between their
-- centres, so both map that point to the same spot (seamless there; along the rest of the joint the gap is ~1 % of a
-- tile). A tree's root (its largest part) keeps plain gun space, so straight parts wrap exactly as before.
local BEND = math.rad(30)
local function unbend(list, rel)
	local n = #list
	local T, done, best, from, reach = {}, {}, {}, {}, {}
	for i, c in list do
		local sz = c.p.Size
		reach[i] = math.max(sz.X, sz.Y, sz.Z) / 2
		best[i] = math.huge
	end
	for _ = 1, n do
		-- the cheapest link to the trees so far, else the largest part left starts a new tree (list is largest first)
		local pick, cost = nil, math.huge
		for i = 1, n do
			if not done[i] and best[i] < cost then
				pick, cost = i, best[i]
			end
		end
		if not pick then
			for i = 1, n do
				if not done[i] then
					pick = i
					break
				end
			end
		end
		local p = list[pick].p
		local par = from[pick]
		if par and cost < math.huge then
			local pp = list[par].p
			local J = (rel[p].Position + rel[pp].Position) / 2
			local rot = T[pp].Rotation * rel[pp].Rotation * rel[p].Rotation:Inverse()
			T[p] = CFrame.new(T[pp] * J) * rot * CFrame.new(-J)
		else
			T[p] = CFrame.identity
		end
		done[pick] = true
		for i = 1, n do
			if not done[i] then
				local q = list[i].p
				local _, ang = (rel[p].Rotation:Inverse() * rel[q].Rotation):ToAxisAngle()
				ang = math.abs(ang)
				local d = (rel[p].Position - rel[q].Position).Magnitude
				if ang < BEND and d < (reach[pick] + reach[i]) * 1.05 then
					local c = ang + d * 0.01
					if c < best[i] then
						best[i], from[i] = c, pick
					end
				end
			end
		end
	end
	return T
end

local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

-- per model: { [part] = { color, material, textures = {...}, conns = {...} } }
local state = setmetatable({}, { __mode = "k" })

-- Chrome / Gold shine (user 2026-12-02: "the gold and chrome need to shine"). On the night maps Reflectance alone has
-- nothing bright to mirror, so every face of a polished skin also carries a soft white highlight band (SHEEN) that
-- sweeps along the metal; its base offset is the face's own spot in gun space, so the band runs across the whole
-- weapon as one sheen. Client only, one loop for all of them.
local SHEEN = "rbxassetid://98551930641826"
local SHEEN_SPEED = 0.6 -- tiles a second
local sheens = setmetatable({}, { __mode = "k" }) -- Texture -> { u0, tile }
if RunService:IsClient() then
	RunService.RenderStepped:Connect(function()
		local t = os.clock() * SHEEN_SPEED
		for tex, d in sheens do
			if tex.Parent then
				tex.OffsetStudsU = (d.u0 + t * d.tile) % (d.tile * 1.6)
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
			if s.transparency then
				p.Transparency = s.transparency
			end
		end
		for d, tr in s.own do
			d.Transparency = tr
		end
	end
	state[model] = nil
end

-- which parts take the pattern / the Accent colour / are hidden: { { p, role } }. Guns: the biggest panels by area;
-- melees: by name (MELEE)
local function roles(model: Model, rule, tile: number, length: number, panelShare: number)
	local out = {}
	if rule then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and not skipped(p) then
				local round = p:IsA("Part") and (p.Shape == Enum.PartType.Cylinder or p.Shape == Enum.PartType.Ball)
				local sz = p.Size
				local area = math.max(sz.X * sz.Y, sz.Y * sz.Z, sz.X * sz.Z)
				if matches(p.Name, rule.Hide) then
					table.insert(out, { p = p, role = "hide", area = area })
				elseif matches(p.Name, rule.Pattern) then
					table.insert(out, { p = p, role = if round and not rule.Round then "accent" else "panel", area = area })
				elseif matches(p.Name, rule.Accent) then
					table.insert(out, { p = p, role = "accent", area = area })
				end
			end
		end
		table.sort(out, function(a, b)
			return a.area > b.area
		end)
		return out
	end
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
				table.insert(cands, { p = p, area = area, long = math.max(sz.X, sz.Y, sz.Z) >= length * LONG })
				total += area
			end
		end
	end
	table.sort(cands, function(a, b)
		return a.area > b.area
	end)
	local run = 0
	local body = {} -- the patterned panels' bare colours
	local seen = {}
	for _, c in cands do
		local share = run / math.max(total, 1e-6)
		run += c.area
		c.role = (share < panelShare or c.long) and "panel" or share < panelShare + ACCENTS and "accent" or nil
		if c.role then
			table.insert(out, c)
			seen[c.p] = true
			if c.role == "panel" then
				table.insert(body, c.p.Color)
			end
		end
	end
	-- the leftovers: hardware keeps its finish, body paint wraps, other paint takes the Trim tone (see Trim above)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not seen[p] and not skipped(p) and not hardware(p) then
			local round = p:IsA("Part") and (p.Shape == Enum.PartType.Cylinder or p.Shape == Enum.PartType.Ball)
			local col, isBody = p.Color, false
			for _, b in body do
				if math.abs(col.R - b.R) <= BODY_MATCH and math.abs(col.G - b.G) <= BODY_MATCH and math.abs(col.B - b.B) <= BODY_MATCH then
					isBody = true
					break
				end
			end
			-- (tiny body bits, e.g. the Bulwark's 100 checkering diamonds, take the Trim tone: 6 Textures each for a speck)
			local sz = p.Size
			local wrap = isBody and not round and math.max(sz.X, sz.Y, sz.Z) >= tile * TINY
			table.insert(out, { p = p, role = if wrap then "panel" else "trim", area = math.max(sz.X * sz.Y, sz.Y * sz.Z, sz.X * sz.Z) })
		end
	end
	return out
end

function Skin.apply(model: Model, key: string?, name: string?)
	clear(model)
	local skin = key and BY_KEY[key]
	if not skin or not skin.Texture or skin.Texture == 0 then
		return
	end
	name = name or model:GetAttribute("Weapon") or model.Name
	local rule = MELEE[name]
	-- the tile follows the gun's middle dimension (its height), not its length: the cells come out the same size on a
	-- pistol and a rifle (scaled to length, a rifle's were 3x a pistol's and its receiver showed one black cell).
	-- A melee's comes from its length (MELEE Tile): the karambit's middle dimension made one cell span the whole blade.
	-- (measured without a Vault Cell element dressing (FX/ElementLook): its icicles + crystals would shift the tile)
	local dress = model:FindFirstChild("ElementLook")
	if dress then
		dress.Parent = nil
	end
	local _, size = model:GetBoundingBox()
	if dress then
		dress.Parent = model
	end
	local dims = { size.X, size.Y, size.Z }
	table.sort(dims)
	local tile = if rule then dims[3] * rule.Tile * (skin.Tile or 1) else dims[2] * (skin.Tile or 1)
	local pivot = model:GetPivot()
	local id = "rbxassetid://" .. skin.Texture
	local st = {}
	state[model] = st

	local list = roles(model, rule, tile, dims[3], skin.Panels or PANELS)
	-- the pattern sits at a different spot on every gun (a seed from its name)
	local seed = 0
	for c in name:gmatch(".") do
		seed = (seed * 31 + c:byte()) % 9973
	end
	local shiftU, shiftV = (seed % 97) / 97 * tile, (seed % 89) / 89 * tile

	-- melees: the patterned parts unbent into one flat run (guns keep plain gun space)
	local rel = {}
	local panels = {}
	for _, c in list do
		rel[c.p] = pivot:ToObjectSpace(c.p.CFrame)
		if c.role == "panel" then
			table.insert(panels, c)
		end
	end
	local flat = rule and unbend(panels, rel) or {}

	for _, c in list do
		local p, role = c.p, c.role
		local s = { color = p.Color, material = p.Material, reflectance = p.Reflectance, textures = {}, conns = {}, own = {} }
		st[p] = s
		-- the part's own decals / textures go while the skin is on (the karambit's fade sheen showed through as purple
		-- streaks over the pattern and the accent ring)
		for _, d in p:GetChildren() do
			if d:IsA("Decal") then -- (Texture is a Decal)
				s.own[d] = d.Transparency
				d.Transparency = 1
			end
		end
		local finish = skin.Finish -- Chrome / Gold: a real mirror shine (Reflectance) under a faint brushed streak
		if role == "hide" then
			s.transparency = p.Transparency
			p.Transparency = 1
		elseif role == "accent" then
			if not CLOTH[p.Material] then
				p.Material = Enum.Material.SmoothPlastic
			end
			p.Color = skin.Accent or Color3.fromRGB(24, 22, 28)
			if finish then
				p.Reflectance = finish.Reflectance * 0.5
			end
		elseif role == "trim" then
			-- a polished skin's trim is the same metal, half as shiny; else the skin's darker Trim tone
			p.Material = Enum.Material.SmoothPlastic
			p.Color = if finish then finish.Color else skin.Trim or skin.Accent or Color3.fromRGB(24, 22, 28)
			if finish then
				p.Reflectance = finish.Reflectance * 0.5
			end
		else
			if finish then
				p.Material, p.Color, p.Reflectance = Enum.Material.SmoothPlastic, finish.Color, finish.Reflectance
			elseif skin.Glow then
				p.Material, p.Color = Enum.Material.Neon, skin.Glow
			else
				-- (faces under 0.01 get no Texture: in the Trim tone, a thin line's edge never shows its bare colour)
				p.Material, p.Color = Enum.Material.SmoothPlastic, skin.Trim or p.Color
			end
			-- the part in gun space, then into the unbent run (identity for guns and straight parts)
			local T = flat[p] or CFrame.identity
			local r = rel[p]
			for _, face in FACES do
				local n, right, up, w, h, d = faceAxes(face, p.Size)
				if w > 0.01 and h > 0.01 then
					-- the face's top-left corner and axes, in gun space then unbent
					local corner = T * r:PointToWorldSpace(n * d / 2 - right * w / 2 + up * h / 2)
					local uG, vG = T:VectorToWorldSpace(r:VectorToWorldSpace(right)), T:VectorToWorldSpace(r:VectorToWorldSpace(-up))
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
						sh.StudsPerTileU, sh.StudsPerTileV = tile * 1.6, tile * 1.6
						sh.OffsetStudsV = corner:Dot(vG) % (tile * 1.6)
						sh.OffsetStudsU = corner:Dot(uG) % (tile * 1.6)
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

return Skin
