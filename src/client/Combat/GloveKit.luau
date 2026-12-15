-- The glove model on the first-person hands (user 2026-12-02, the "Standard" glove concept: tools/gloves/glove_basic.py).
-- The arms kit's hands are small posed Parts (Palm, BackOfHand, KnucklePad, fingers + tips, GloveCuff; the melee fist:
-- Knuckles). The glove is built ON them, fitted to each part's own shape at runtime:
--   * BackOfHand: a 2 x 2 padded panel on its outer face (away from the palm), stitch lines down both sides
--   * KnucklePad / Knuckles: a hard guard, one plate per knuckle along the pad
--   * finger tips: leather caps on the far end of every finger (and the kit's *Tip parts turn leather)
--   * Palm: leather
--   * GloveCuff: a strap round the wrist end with a velcro pull tab on the back of the wrist
-- Colours: Base = the glove's colour (Config/Market, applied by Combat/Viewmodel), Panel = a darker tone of it,
-- Leather / Plate / Stitch fixed. Every piece copies its host's visibility each frame (the melee fist, per-gun hides).
local RunService = game:GetService("RunService")
-- glove skins (2026-12-03): a glove with Tones (Config/GloveSkins) paints every piece by tone, patterned tiles on the
-- cloth, a leather grain on the palm + tips, its accents on plates / stitches / velcro, and its emblem on the back
local GloveSkin = require(game:GetService("ReplicatedStorage").Shared.Modules.GloveSkin)

local GloveKit = {}
local skin = { g = nil, frame = CFrame.identity, unit = 0.2 } -- the glove being dressed + the hand's frame and width

-- the Claude Design glove palette (assets/design/Glove/glove-kit.js PAL; user 2026-12-02: the default glove uses it)
local LEATHER = Color3.fromRGB(61, 48, 38)
local PLATE = Color3.fromRGB(42, 43, 41)
local STITCH = Color3.fromRGB(227, 220, 198)
local VELCRO = Color3.fromRGB(27, 27, 28)
-- the darker tone of the glove (pads, strap). Claude Design's ClothDark is 0.45 under its Cloth, but its viewer is brightly
-- lit; in game that read near-black (user 2026-12-02 "the hand mesh is covering it"), so a lighter, clean grey
local DARK = 0.45 -- (back to Claude Design's contrast; 0.25 lost the strap and pads, user 2026-12-02)

local pieces = {} -- piece -> host
local conn

local function comp(v: Vector3, i: number): number
	return if i == 1 then v.X elseif i == 2 then v.Y else v.Z
end

-- the host's axes sorted thin -> long, and the sign of its outward face (away from `from`, a world point)
local function frame(host: BasePart, from: Vector3?)
	local order = { 1, 2, 3 }
	table.sort(order, function(a, b)
		return comp(host.Size, a) < comp(host.Size, b)
	end)
	local thin, mid, long = order[1], order[2], order[3]
	local out = 1
	if from then
		local rel = host.CFrame:PointToObjectSpace(from)
		out = if comp(rel, thin) > 0 then -1 else 1
	end
	return thin, mid, long, out
end

local function vec(thin, mid, long, a, b, c)
	-- a along thin, b along mid, c along long -> a host-local Vector3
	local v = { 0, 0, 0 }
	v[thin], v[mid], v[long] = a, b, c
	return Vector3.new(v[1], v[2], v[3])
end

local function piece(host: BasePart, name: string, size: Vector3, offset: Vector3 | CFrame, color: Color3, material: Enum.Material?, tone: string?)
	local p = Instance.new("Part")
	p.Name = "Glove_" .. name
	p.Size = Vector3.new(math.max(size.X, 0.004), math.max(size.Y, 0.004), math.max(size.Z, 0.004))
	p.CFrame = host.CFrame * (if typeof(offset) == "CFrame" then offset else CFrame.new(offset))
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.Anchored = false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = host, p
	w.Parent = p
	p.Parent = host
	pieces[p] = host
	local t = tone and GloveSkin.tone(skin.g, tone)
	if t then
		GloveSkin.paint(p, t, skin.frame, skin.unit)
	end
	return p
end

local function palmOf(host: BasePart): BasePart?
	return host.Parent and host.Parent:FindFirstChild("Palm")
end

-- the pieces for one hand part
-- the R15 posed hand's frame + width for the pattern tiles (its BackOfHand)
local function handFrame(host: BasePart)
	local back = host.Parent and host.Parent:FindFirstChild("BackOfHand")
	if back and back:IsA("BasePart") then
		return back.CFrame, math.max(back.Size.X, back.Size.Y, back.Size.Z)
	end
	return host.CFrame, math.max(host.Size.X, host.Size.Y, host.Size.Z)
end

local function dress(host: BasePart, g)
	local name = host.Name
	local base = g.Color
	local panel = base:Lerp(Color3.new(0, 0, 0), DARK)
	local padMat = g.Material or Enum.Material.SmoothPlastic
	local palm = palmOf(host)
	skin.g = g
	skin.frame, skin.unit = handFrame(host)
	-- the hand part itself: cloth (glove slot / the melee fist) or leather (palm, tips)
	local hostTone = if name == "Palm" or name:match("Tip$") then "Leather"
		elseif name ~= "GloveCuff" and (host:GetAttribute("Slot") == "Glove" or name == "RightFist") then "Fabric"
		else nil
	local ht = hostTone and GloveSkin.tone(g, hostTone)
	if ht then
		GloveSkin.paint(host, ht, skin.frame, skin.unit) -- (first: paint clears the host's old art too)
	else
		GloveSkin.clear(host)
	end
	if name == "BackOfHand" then
		local thin, mid, long, out = frame(host, palm and palm.Position)
		local s = host.Size
		local t, m, l = comp(s, thin), comp(s, mid), comp(s, long)
		local face = out * (t / 2 + 0.005)
		for _, q in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			piece(host, "Pad", vec(thin, mid, long, 0.011, m * 0.4, l * 0.42), vec(thin, mid, long, face, q[1] * m * 0.22, q[2] * l * 0.23), panel, padMat, "FabricDark")
		end
		for _, side in { -1, 1 } do
			piece(host, "Stitch", vec(thin, mid, long, 0.004, 0.006, l * 0.92), vec(thin, mid, long, out * (t / 2 + 0.003), side * m * 0.47, 0), STITCH, nil, "Stitch")
		end
		piece(host, "StitchMid", vec(thin, mid, long, 0.004, m * 0.9, 0.006), vec(thin, mid, long, out * (t / 2 + 0.011), 0, 0), STITCH, nil, "Stitch")
		if g.Art or g.Badge then
			-- the emblem over the pads, its top towards the knuckles
			local outW = host.CFrame:VectorToWorldSpace(vec(thin, mid, long, out, 0, 0))
			local knuck = host.Parent and host.Parent:FindFirstChild("KnucklePad")
			local upW = host.CFrame:VectorToWorldSpace(vec(thin, mid, long, 0, 0, 1))
			if knuck then
				local toK = knuck.Position - host.Position
				toK -= outW * toK:Dot(outW)
				if toK.Magnitude > 1e-4 then
					upW = toK.Unit
				end
			end
			local pos = host.CFrame:PointToWorldSpace(vec(thin, mid, long, out * (t / 2 + 0.017), 0, 0))
			local rightW = upW:Cross(-outW)
			GloveSkin.emblem(host, g, CFrame.fromMatrix(pos, rightW, upW, -outW), math.min(m, l) * 0.9)
		end
	elseif name == "KnucklePad" or name == "Knuckles" then
		local thin, mid, long, out = frame(host, palm and palm.Position)
		local s = host.Size
		local t, m, l = comp(s, thin), comp(s, mid), comp(s, long)
		local n = 4
		for i = 1, n do
			local c = (i - (n + 1) / 2) / n * l
			piece(host, "Knuckle", vec(thin, mid, long, 0.014, m * 1.12, l / n * 0.82), vec(thin, mid, long, out * (t / 2 + 0.006), 0, c), PLATE, nil, "Plate")
		end
	elseif name == "Palm" or name:match("Tip$") then
		if not ht then
			host.Color = LEATHER
			host.Material = Enum.Material.Leather
		end
	elseif name:match("Finger$") or name == "Thumb" then
		-- a leather cap on the far end (the end away from the palm)
		local _, _, long = frame(host)
		local s = host.Size
		local l = comp(s, long)
		local sign = 1
		if palm then
			local rel = host.CFrame:PointToObjectSpace(palm.Position)
			sign = if comp(rel, long) > 0 then -1 else 1
		end
		local hasTip = host.Parent and host.Parent:FindFirstChild((name:gsub("Finger$", "Tip")))
		if not hasTip then
			local capL = math.min(0.035, l * 0.3)
			local v = { s.X * 1.08, s.Y * 1.08, s.Z * 1.08 }
			v[long] = capL
			local off = { 0, 0, 0 }
			off[long] = sign * (l / 2 - capL / 2 + 0.002)
			piece(host, "Tip", Vector3.new(v[1], v[2], v[3]), Vector3.new(off[1], off[2], off[3]), LEATHER, Enum.Material.Leather, "Leather")
		end
	elseif name == "GloveCuff" then
		-- the strap goes round the end nearer the hand, the tab sits on the back-of-hand side
		local s = host.Size
		local order = { 1, 2, 3 }
		table.sort(order, function(a, b)
			return comp(s, a) < comp(s, b)
		end)
		local long = order[3]
		local sign = 1
		if palm then
			local rel = host.CFrame:PointToObjectSpace(palm.Position)
			sign = if comp(rel, long) > 0 then 1 else -1
		end
		local l = comp(s, long)
		local band = { s.X * 1.08, s.Y * 1.08, s.Z * 1.08 }
		band[long] = 0.07
		local at = { 0, 0, 0 }
		at[long] = sign * (l / 2 - 0.035) -- at the arm's edge where the glove starts (was 0.08 up the arm, user 2026-12-02)
		piece(host, "Strap", Vector3.new(band[1], band[2], band[3]), Vector3.new(at[1], at[2], at[3]), panel, padMat, "FabricDark") -- (the strap in the glove's dark tone, as on the Claude Design fist)
		-- the tab on the face that points the same way as the back of the hand
		local back = host.Parent and host.Parent:FindFirstChild("BackOfHand")
		if back and palm then
			local dir = host.CFrame:VectorToObjectSpace((back.Position - palm.Position).Unit)
			local best, bi = -1, 1
			for i = 1, 3 do
				if i ~= long and math.abs(comp(dir, i)) > best then
					best, bi = math.abs(comp(dir, i)), i
				end
			end
			local face = if comp(dir, bi) > 0 then 1 else -1
			local other = 6 - long - bi
			local tab = { 0, 0, 0 }
			tab[bi], tab[other], tab[long] = 0.016, comp(s, other) * 0.45, 0.08
			local tat = { 0, 0, 0 }
			tat[bi], tat[other], tat[long] = face * (comp(s, bi) * 0.54 + 0.008), comp(s, other) * 0.12, at[long]
			piece(host, "Tab", Vector3.new(tab[1], tab[2], tab[3]), Vector3.new(tat[1], tat[2], tat[3]), VELCRO, Enum.Material.Fabric, "Velcro")
			for r = -1, 1 do
				local rid = { 0, 0, 0 }
				rid[bi], rid[other], rid[long] = 0.004, comp(s, other) * 0.4, 0.006
				local rat = table.clone(tat)
				rat[bi] = tat[bi] + face * 0.009
				rat[long] = tat[long] + r * 0.022
				piece(host, "Ridge", Vector3.new(rid[1], rid[2], rid[3]), Vector3.new(rat[1], rat[2], rat[3]), PLATE, nil, "Plate")
			end
		end
	end
end

-- ── the block glove (user 2026-12-02): the simple hands (the R6 arm's end, the reload fist, the bolt-action fist) are one
-- plain block each. Each is dressed with the R6 glove fist designed in Claude Design (Config/GloveFistKit, from
-- assets/design/Glove/glove-kit.js): the Standard glove closed into a fist, fitted to the block. A block hand carries
-- attributes GloveTip (host-local unit vector to the knuckles), GloveBack (to the back of the hand) and GloveLeft (true
-- on a left hand: the right-hand kit is mirrored).
local FistKit = require(game:GetService("ReplicatedStorage").Shared.Config.GloveFistKit)
-- the kit's other slots in the R15 glove's own colours (dress() above), so the fist and the posed hand are one glove
-- (user 2026-12-02: "the claude design gloves look different than our r15 default ones")
local SLOT = {
	Leather = { LEATHER, Enum.Material.Leather },
	Polymer = { PLATE, Enum.Material.SmoothPlastic },
	GripPolymer = { PLATE, Enum.Material.SmoothPlastic },
	SteelDark = { PLATE, Enum.Material.SmoothPlastic },
	Rubber = { VELCRO, Enum.Material.Fabric },
	Tape = { VELCRO, Enum.Material.Fabric },
	Same = { STITCH, Enum.Material.SmoothPlastic },
	Steel = { PLATE, Enum.Material.SmoothPlastic },
	SteelWorn = { STITCH, Enum.Material.SmoothPlastic },
}
-- The kit keeps Claude Design's own proportions (user 2026-12-02: "looks nothing like how it did on Claude Design" -
-- stretching it to fill a square block distorted it): ONE scale, set so the fist sits on its arm the way it sat on the
-- 0.95-wide sleeve in the Claude Design viewer. GloveArm (attribute) = that arm's width; otherwise the block's width.
-- The plain block under it is hidden (it only carries the hand's position + visibility).
local CD_SLEEVE = 0.95
-- the kit's slots as glove tones (Shared/Modules/GloveSkin)
local SLOT_TONE = {
	Cloth = "Fabric", ClothDark = "FabricDark", Leather = "Leather", Polymer = "Plate", GripPolymer = "Plate",
	SteelDark = "Plate", Steel = "Plate", Rubber = "Velcro", Tape = "Velcro", Same = "Stitch", SteelWorn = "Stitch",
}
local clipped -- piece -> true while cut off (GloveKit.clip)
local blockOf = {} -- host -> its pieces (redressed when the host is resized, e.g. the Hawk's thinner R6 arm)
local sizeConns = {}
local current

local function dressBlock(host: BasePart, g)
	for _, p in blockOf[host] or {} do
		pieces[p] = nil
		p:Destroy()
	end
	local mine = {}
	blockOf[host] = mine
	local tip = (host:GetAttribute("GloveTip") :: Vector3).Unit
	local back = ((host:GetAttribute("GloveBack") or Vector3.yAxis) :: Vector3).Unit
	local kz = -tip -- the kit's +Z (the wrist)
	local kx = back:Cross(kz).Unit -- the kit's +X
	local mirror = host:GetAttribute("GloveLeft") == true
	local s = host.Size
	-- the kit's 1 x 1 x 1 envelope stretched over the block, a hair over it so the kit's shell covers the block's faces
	local dims = Vector3.new(math.abs(kx:Dot(s)), math.abs(back:Dot(s)), math.abs(kz:Dot(s)))
	local arm = host:GetAttribute("GloveArm") or math.max(dims.X, dims.Y)
	-- a touch wider than the arm (on Claude Design the strap stood 0.96 on a 0.95 sleeve), and moved forward so the glove's
	-- wrist end (kit z +0.5) meets the arm where it starts (the block's wrist face): the arm block began inside the glove
	-- and covered its strap + velcro tab (user 2026-12-02 "missing the darker gray strap and the little parts on top")
	local k = Vector3.one * (arm * 1.06 / CD_SLEEVE)
	local zoff = dims.Z / 2 - 0.5 * k.Z
	local basis = CFrame.fromMatrix(Vector3.zero, kx, back, kz)
	local glove = g.Color
	local gloveMat = g.Material or Enum.Material.Fabric
	host.Color, host.Material, host.Reflectance = glove, gloveMat, g.Reflectance or 0
	skin.g = g
	skin.frame = host.CFrame * basis * CFrame.new(0, 0, zoff) -- the kit's own frame (x, y, z as in Config/GloveFistKit)
	skin.unit = 0.88 * k.X -- the kit hand's width
	for i, e in FistKit do
		local slot, shape, size, c = e[1], e[2], e[3], e[4]
		local x = if mirror then -c[1] else c[1]
		local r = { c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12] }
		if mirror then
			r[2], r[3], r[4], r[7] = -r[2], -r[3], -r[4], -r[7]
		end
		local rot = CFrame.new(0, 0, 0, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9])
		-- the part's own axes stretched by the envelope's scale
		local function along(axis: Vector3)
			return Vector3.new(axis.X * k.X, axis.Y * k.Y, axis.Z * k.Z).Magnitude
		end
		local sz = Vector3.new(size[1] * along(rot.XVector), size[2] * along(rot.YVector), size[3] * along(rot.ZVector))
		-- every piece after the hand body a hair bigger than the one before: the kit has faces in the same plane (the
		-- knuckle base and the hand body are both 0.88 wide), which flickered at this size (user 2026-12-02 "mesh glitch")
		if i > 1 then
			sz += Vector3.one * (0.0015 + i * 0.00006)
		end
		local cf = basis * CFrame.new(x * k.X, c[2] * k.Y, c[3] * k.Z + zoff) * rot
		if shape == "Cylinder" then -- a three.js cylinder runs along Y, a Roblox one along X
			cf = cf * CFrame.Angles(0, 0, math.pi / 2)
			sz = Vector3.new(sz.Y, sz.X, sz.Z)
		end
		local color, material
		if slot == "Cloth" then
			color, material = glove, gloveMat
		elseif slot == "ClothDark" then
			color, material = glove:Lerp(Color3.new(0, 0, 0), DARK), gloveMat
		else
			local d = SLOT[slot] or { glove, gloveMat } -- (anything else is glove)
			color, material = d[1], d[2]
		end
		local tone = SLOT_TONE[slot] or "Fabric"
		local p = piece(host, "Fist", sz, cf, color, material, if shape == "Block" then tone else nil)
		if shape ~= "Block" then
			p.Shape = if shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Cylinder
			p.Size = sz -- (setting Shape can reset the size)
			local t = GloveSkin.tone(g, tone) -- (round parts: colour only, a tile smears on them)
			if t then
				p.Color, p.Material, p.Reflectance = t.Color, t.Material or Enum.Material.SmoothPlastic, t.Reflectance or 0
			end
		end
		table.insert(mine, p)
		if i == 1 and (g.Art or g.Badge) then
			-- the emblem on the back of the hand, over the pads (they top out at kit y 0.41), its top to the knuckles (-z)
			local x = if mirror then -0.02 else 0.02
			local pos = skin.frame:PointToWorldSpace(Vector3.new(x * k.X, 0.418 * k.Y, 0.04 * k.Z))
			local outW = skin.frame.UpVector
			local upW = -skin.frame.LookVector
			GloveSkin.emblem(p, g, CFrame.fromMatrix(pos, upW:Cross(-outW), upW, -outW), 0.42 * k.X)
		end
	end
	-- the glove's cuff up the arm (attribute GloveCuff = its length in studs; the R6 knife arm, user 2026-12-02 "can't
	-- see it": the camera looks down the arm from behind and the sleeve hid the fist). Like the R15 glove seen in first
	-- person: glove fabric over the wrist, then the dark strap band where it meets the sleeve, a velcro tab on the back.
	local cuffLen = host:GetAttribute("GloveCuff")
	if type(cuffLen) == "number" and cuffLen > 0 then
		local L = math.abs(kz:Dot(s))
		local function add(size: Vector3, z: number, y: number, color: Color3, material: Enum.Material, tone: string)
			local cf = basis * CFrame.new(0, y, z)
			table.insert(mine, piece(host, "Cuff", Vector3.new(size.X, size.Y, size.Z), cf, color, material, tone))
		end
		local cx, cy = dims.X * 1.05, dims.Y * 1.05
		local band = math.min(0.08, cuffLen * 0.4)
		local strap = glove:Lerp(Color3.new(0, 0, 0), 0.18):Lerp(Color3.new(0, 0, 0), 0.25)
		add(Vector3.new(cx, cy, cuffLen), L / 2 + cuffLen / 2, 0, glove, gloveMat, "Fabric")
		local zb = L / 2 + cuffLen - band / 2
		add(Vector3.new(cx * 1.05, cy * 1.05, band), zb, 0, strap, Enum.Material.Fabric, "FabricDark")
		add(Vector3.new(cx * 0.45, 0.018, band * 1.2), zb, cy * 0.525 + 0.009, VELCRO, Enum.Material.Fabric, "Velcro")
		for i = -1, 1 do
			add(Vector3.new(cx * 0.4, 0.006, 0.006), zb + i * band * 0.3, cy * 0.525 + 0.02, PLATE, Enum.Material.SmoothPlastic, "Plate")
		end
		-- a stitch line down the back of the cuff, like the R15 back panel's
		add(Vector3.new(0.006, 0.006, cuffLen - band - 0.02), L / 2 + (cuffLen - band) / 2, cy * 0.51 + 0.003, STITCH, Enum.Material.SmoothPlastic, "Stitch")
	end
	if not sizeConns[host] then
		sizeConns[host] = host:GetPropertyChangedSignal("Size"):Connect(function()
			if current then
				dressBlock(host, current)
			end
		end)
	end
end

-- pieces cut off where the hand sits inside a gun (user 2026-12-02: "just cut off the part of hand that goes inside")
clipped = {}
function GloveKit.pieces(host: BasePart)
	return blockOf[host]
end
function GloveKit.clip(set)
	clipped = set or {}
end
-- every block hand's pieces hidden (scoped in: the lens overlay is the view; the per-frame reset below would otherwise
-- show the left fist's glove in a 4x lens, review B1 2026-12-05)
local hideAll = false
function GloveKit.hideAll(on: boolean)
	hideAll = on
end

-- a block hand made after apply() ran (or a new one): dress it with the glove being worn
function GloveKit.add(host: BasePart)
	if current then
		dressBlock(host, current)
	end
end

-- glove g on a STATIC copy of hands (a cutscene's arms: World/EvacCutscene): the same pieces, but outside the live
-- viewmodel's books (nothing of it is cleared, the per-frame sync never touches the copy). Pieces = host children, no welds:
-- the caller moves every part itself.
function GloveKit.wear(root: Instance, g)
	local hosts = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not d.Name:match("^Glove_") then
			table.insert(hosts, d)
		end
	end
	if root:IsA("BasePart") then
		table.insert(hosts, root)
	end
	for _, h in hosts do
		for _, c in h:GetChildren() do
			if c.Name:match("^Glove_") or c.Name == "GloveTex" then
				c:Destroy()
			end
		end
	end
	local livePieces, liveBlocks = pieces, blockOf
	pieces, blockOf = {}, {}
	local ok, err = pcall(function()
		for _, h in hosts do
			if h:GetAttribute("Slot") == "Glove" and h.Name ~= "GloveCuff" then
				h.Color, h.Material, h.Reflectance = g.Color, g.Material or Enum.Material.Fabric, g.Reflectance or 0
			end
			if h:GetAttribute("GloveTip") then
				dressBlock(h, g)
				if sizeConns[h] then
					sizeConns[h]:Disconnect()
					sizeConns[h] = nil
				end
				h.LocalTransparencyModifier = 1 -- (the kit IS the hand)
			else
				dress(h, g)
			end
		end
	end)
	pieces, blockOf = livePieces, liveBlocks
	for _, h in hosts do
		for _, d in h:GetDescendants() do
			if d:IsA("WeldConstraint") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
	end
	if not ok then
		warn("[GloveKit] wear: " .. tostring(err))
	end
end

-- put glove g's pieces on every hand in `model` (clears the last ones)
function GloveKit.apply(model: Model, g)
	current = g
	for p in pieces do
		p:Destroy()
	end
	pieces = {}
	blockOf = {}
	for _, host in model:GetDescendants() do
		if host:IsA("BasePart") and not host.Name:match("^Glove_") then
			if host:GetAttribute("GloveTip") then
				dressBlock(host, g)
			else
				dress(host, g)
			end
		end
	end
	if not conn then
		conn = RunService.RenderStepped:Connect(function()
			for p, host in pieces do
				p.Transparency = host.Transparency
				p.LocalTransparencyModifier = host.LocalTransparencyModifier
			end
			-- a block hand's own block is hidden under its glove (the kit IS the hand); the pieces follow its Transparency
			for host, list in blockOf do
				host.LocalTransparencyModifier = 1
				for _, p in list do
					p.LocalTransparencyModifier = if hideAll or clipped[p] then 1 else 0
				end
			end
		end)
	end
end

return GloveKit
