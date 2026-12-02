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

local GloveKit = {}

local LEATHER = Color3.fromRGB(83, 70, 61)
local PLATE = Color3.fromRGB(34, 35, 38)
local STITCH = Color3.fromRGB(152, 145, 123)
local VELCRO = Color3.fromRGB(42, 43, 38)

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

local function piece(host: BasePart, name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = "Glove_" .. name
	p.Size = Vector3.new(math.max(size.X, 0.004), math.max(size.Y, 0.004), math.max(size.Z, 0.004))
	p.CFrame = host.CFrame * CFrame.new(offset)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.Anchored = false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = host, p
	w.Parent = p
	p.Parent = host
	pieces[p] = host
	return p
end

local function palmOf(host: BasePart): BasePart?
	return host.Parent and host.Parent:FindFirstChild("Palm")
end

-- the pieces for one hand part
local function dress(host: BasePart, g)
	local name = host.Name
	local base = g.Color
	local panel = base:Lerp(Color3.new(0, 0, 0), 0.18)
	local palm = palmOf(host)
	if name == "BackOfHand" then
		local thin, mid, long, out = frame(host, palm and palm.Position)
		local s = host.Size
		local t, m, l = comp(s, thin), comp(s, mid), comp(s, long)
		local face = out * (t / 2 + 0.005)
		for _, q in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			piece(host, "Pad", vec(thin, mid, long, 0.011, m * 0.4, l * 0.42), vec(thin, mid, long, face, q[1] * m * 0.22, q[2] * l * 0.23), panel, Enum.Material.Fabric)
		end
		for _, side in { -1, 1 } do
			piece(host, "Stitch", vec(thin, mid, long, 0.004, 0.006, l * 0.92), vec(thin, mid, long, out * (t / 2 + 0.003), side * m * 0.47, 0), STITCH)
		end
		piece(host, "StitchMid", vec(thin, mid, long, 0.004, m * 0.9, 0.006), vec(thin, mid, long, out * (t / 2 + 0.011), 0, 0), STITCH)
	elseif name == "KnucklePad" or name == "Knuckles" then
		local thin, mid, long, out = frame(host, palm and palm.Position)
		local s = host.Size
		local t, m, l = comp(s, thin), comp(s, mid), comp(s, long)
		local n = 4
		for i = 1, n do
			local c = (i - (n + 1) / 2) / n * l
			piece(host, "Knuckle", vec(thin, mid, long, 0.014, m * 1.12, l / n * 0.82), vec(thin, mid, long, out * (t / 2 + 0.006), 0, c), PLATE)
		end
	elseif name == "Palm" then
		host.Color = LEATHER
		host.Material = Enum.Material.Leather
	elseif name:match("Tip$") then
		host.Color = LEATHER
		host.Material = Enum.Material.Leather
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
			piece(host, "Tip", Vector3.new(v[1], v[2], v[3]), Vector3.new(off[1], off[2], off[3]), LEATHER, Enum.Material.Leather)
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
		at[long] = sign * (l / 2 - 0.08)
		piece(host, "Strap", Vector3.new(band[1], band[2], band[3]), Vector3.new(at[1], at[2], at[3]), panel:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Fabric)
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
			piece(host, "Tab", Vector3.new(tab[1], tab[2], tab[3]), Vector3.new(tat[1], tat[2], tat[3]), VELCRO, Enum.Material.Fabric)
			for r = -1, 1 do
				local rid = { 0, 0, 0 }
				rid[bi], rid[other], rid[long] = 0.004, comp(s, other) * 0.4, 0.006
				local rat = table.clone(tat)
				rat[bi] = tat[bi] + face * 0.009
				rat[long] = tat[long] + r * 0.022
				piece(host, "Ridge", Vector3.new(rid[1], rid[2], rid[3]), Vector3.new(rat[1], rat[2], rat[3]), PLATE)
			end
		end
	end
end

-- ── the block glove (user 2026-12-02): the simple hands (the R6 arm's end, the reload fist, the bolt-action fist) are one
-- plain block each, which the detailed dressing above never saw, so they showed no glove. A block hand carries
-- attributes GloveTip (host-local unit vector to the finger end) and GloveBack (to the back of the hand); it takes the
-- glove's colour + material and a cut-down set of the same details, sized to the block:
--   * a leather cap over the finger end and a leather palm face
--   * a padded panel on the back, a row of three knuckle plates across the back at the finger end
--   * a strap round the wrist end with the velcro tab on the back, a stitch line down the back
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
	local function add(name, size, off, color, material)
		table.insert(mine, piece(host, name, size, off, color, material))
	end
	local tip = host:GetAttribute("GloveTip") :: Vector3
	local back = (host:GetAttribute("GloveBack") or Vector3.yAxis) :: Vector3
	tip, back = tip.Unit, back.Unit
	local side = tip:Cross(back).Unit
	-- host-local box of a size along (tip, back, side) at a point (t, b, s) in those axes
	local s = host.Size
	local L = math.abs(tip:Dot(s))
	local B = math.abs(back:Dot(s))
	local S = math.abs(side:Dot(s))
	local function box(lt, lb, ls)
		local v = tip * lt + back * lb + side * ls
		return Vector3.new(math.abs(v.X), math.abs(v.Y), math.abs(v.Z))
	end
	local function at(t, b, sd)
		return tip * t + back * b + side * sd
	end
	host.Color, host.Material, host.Reflectance = g.Color, g.Material or Enum.Material.Leather, g.Reflectance or 0
	-- (round 2, user 2026-12-02: "you can't tell it's even a glove" - flat details on a block didn't read. The glove now
	-- has its own silhouette: a flared gauntlet cuff wider than the sleeve, a thumb sticking out, the end split into
	-- fingers, a raised knuckle guard)
	local dark = g.Color:Lerp(Color3.new(0, 0, 0), 0.55)
	local cuffC = g.Color:Lerp(Color3.new(0, 0, 0), 0.4)
	local trim = g.Color:Lerp(Color3.new(1, 1, 1), 0.25)
	local thumbSide = host:GetAttribute("GloveThumb") or 1
	local e = 0.006
	-- the gauntlet cuff: wider than the hand and the sleeve, over the wrist end, a light rolled trim at its open edge
	local cl = math.min(0.11, L * 0.36)
	local ct = -L / 2 - cl * 0.25 + cl / 2
	add("Cuff", box(cl, B * 1.32, S * 1.32), at(ct, 0, 0), cuffC, Enum.Material.Fabric)
	add("CuffTrim", box(0.022, B * 1.4, S * 1.4), at(ct - cl / 2, 0, 0), trim, g.Material or Enum.Material.Fabric)
	add("Tab", box(cl * 0.7, 0.02, S * 0.5), at(ct, B * 0.66 + 0.01, S * 0.1), VELCRO, Enum.Material.Fabric)
	-- the knuckle guard: a raised hard bar across the back at the finger end, ridged
	add("Guard", box(L * 0.2, 0.035, S * 0.94), at(L * 0.16, B / 2 + 0.0175, 0), PLATE)
	for i = -1, 1 do
		add("GuardRidge", box(L * 0.2 + 0.004, 0.04, 0.012), at(L * 0.16, B / 2 + 0.02, i * S * 0.24), Color3.fromRGB(58, 60, 64))
	end
	-- the fingers: grooves split the end into four (over the back, round the finger end, under it), leather finger tips
	for i = -1, 1 do
		local sd = i * S * 0.25
		add("Groove", box(L * 0.24, 0.008, 0.014), at(L * 0.38, B / 2 + 0.002, sd), dark)
		add("Groove", box(0.008, B * 0.92, 0.014), at(L / 2 + 0.002, 0, sd), dark)
		add("Groove", box(L * 0.24, 0.008, 0.014), at(L * 0.38, -B / 2 - 0.002, sd), dark)
	end
	add("Tips", box(0.014, B * 0.5, S * 0.98), at(L / 2 + e / 2, B * 0.2, 0), LEATHER, Enum.Material.Leather)
	-- the thumb: a short block out of the side, angled forward, with a leather tip
	local tl, tb, ts = L * 0.5, B * 0.42, S * 0.3
	local thumbAt = at(L * 0.02, -B * 0.08, thumbSide * (S / 2 + ts / 2 - 0.004))
	add("Thumb", box(tl, tb, ts), thumbAt, g.Color, g.Material or Enum.Material.Leather)
	add("ThumbTip", box(0.03, tb * 1.06, ts * 1.06), thumbAt + tip * (tl / 2 - 0.012), LEATHER, Enum.Material.Leather)
	-- the palm: leather
	add("Palm", box(L * 0.6, 0.01, S * 0.86), at(-L * 0.02, -B / 2 - e / 2, 0), LEATHER, Enum.Material.Leather)
	-- a stitch line down the back
	add("Stitch", box(L * 0.32, 0.004, 0.006), at(-L * 0.12, B / 2 + 0.003, 0), STITCH)
	if not sizeConns[host] then
		sizeConns[host] = host:GetPropertyChangedSignal("Size"):Connect(function()
			if current then
				dressBlock(host, current)
			end
		end)
	end
end

-- a block hand made after apply() ran (or a new one): dress it with the glove being worn
function GloveKit.add(host: BasePart)
	if current then
		dressBlock(host, current)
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
		end)
	end
end

return GloveKit
