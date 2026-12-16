-- Vault Cell element dressing on a gun (user 2026-12-07: "combine 4's ambient effects but use 3 as well so there's
-- slight layering over in 3d on the gun at edges ... made for every gun and different for each element ... as each
-- upgrade goes there's more of the effect spread across gun"). The pieces are Claude Design kits
-- (assets/design/VaultDress/vault-dress-<el>.js -> Config/DressKit/<Element> via tools/design/dress_compact.mjs), one per gun and
-- element, in the gun kit's own space: groups T1..T3 (what each tier ADDS on the gun) + MagT1..T3 (on the magazine),
-- markers Vapour<n> / Glint<n> for the living effects. The skin stays visible between the pieces (NoSkin on them).
--   ElementLook.apply(model, gun, tier, element, lite?)   tier 0 / nil element = bare. lite = a teammate's held gun
--   (pieces, no particles). Re-apply after Skin.apply / AttachModels: it clears its own folder first.
-- Each piece rides the gun's main part it sits on (Handle / Slide / Bolt / Mag, picked once per gun in the SOURCE model
-- ReplicatedStorage.Models.Weapons.<gun>, which is in kit space), so it follows the slide and drops with the mag.
-- Fire + Electric have NO added pieces (user 2026-12-08: orange blobs / purple strips glued on "doesn't make any sense";
-- lessons/vfx): Fire heats the gun's OWN parts (dull red -> orange glow at the muzzle, bronze further back, shimmer,
-- embers), Electric throws small jagged arcs between real metal edges across air gaps. Both spread back per tier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Config/DressKit/<Element> (tools/design/dress_compact.mjs), required the first time an element is worn
local kits = {}
local function kitFor(element: string)
	if kits[element] == nil then
		local folder = ReplicatedStorage.Shared.Config:FindFirstChild("DressKit")
		local m = folder and folder:FindFirstChild(element)
		local ok, k = false, nil
		if m then
			ok, k = pcall(require, m)
		end
		kits[element] = ok and k or false
	end
	return kits[element]
end
local SHAPES = { "Block", "Cylinder", "Ball" }
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)

local ElementLook = {}

local FOLDER = "ElementLook"

-- kit palette slot -> material, transparency, colour (nil = the kit's), reflectance. Ice material: Glass reads black at
-- night (lessons/vfx); a white SmoothPlastic rime read as flat paint strips, pale-blue Ice reads as frost. Metal material
-- reads cream under the amber lamps (lessons): steel = SmoothPlastic + Reflectance. Pale glow colours burn white on
-- Neon: glow slots keep >= 0.8 saturation except the tiny hot cores.
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SMOOTH, NEON, ICE = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Ice
local LOOK = {
	-- Ice
	Frost = { ICE, 0.12, rgb(196, 228, 255), 0.15 },
	Ice = { ICE, 0.35, rgb(120, 196, 255), 0.25 },
	IceDeep = { ICE, 0.2, rgb(58, 150, 240), 0.3 },
	Glint = { NEON, 0, rgb(244, 251, 255) },
	-- Metal
	Chrome = { SMOOTH, 0, rgb(226, 232, 238), 0.5 },
	Plate = { SMOOTH, 0, rgb(138, 145, 156), 0.3 }, -- lighter than the guns' gunmetal or the armour reads as nothing
	Rivet = { SMOOTH, 0, rgb(152, 160, 170), 0.4 },
	Mag = { SMOOTH, 0, rgb(58, 63, 72), 0.25 },
	Edge = { SMOOTH, 0, rgb(244, 247, 250), 0.5 },
}

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

local TEX = {
	wisps = "rbxassetid://13013256540",
	firePuff = "rbxassetid://15810777518", -- 'fire_1_sheet' 4x4
	streak = "rbxassetid://16171607099", -- a thin vertical streak (VelocityParallel only)
	flake = "rbxassetid://109953014584937",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
local function glint(color: Color3, size: number, life: number)
	return Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(color),
		Size = keys(0, 0, 0.5, size, 1, 0), Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(0, 0),
		LockedToPart = true })
end

-- living effects per element, emitted from the kit's markers (viewmodel scale: a pistol is ~0.8 studs long).
-- kind -> { emitter, rate per marker at tier I, II, III } (v1 Ice: 1.6 glints at tier III barely read in first person)
local LIVING = {
	Ice = {
		Vapour = { Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.2,
			LightInfluence = 0.5, Color = ColorSequence.new(rgb(220, 242, 255)), Size = keys(0, 0.05, 1, 0.28),
			Transparency = keys(0, 1, 0.2, 0.6, 1, 1), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.05, 0.2),
			SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -0.6, 0), Drag = 1, Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-30, 30), EmissionDirection = Enum.NormalId.Bottom, LockedToPart = true }), { 2, 4, 7 } },
		Glint = { glint(rgb(235, 248, 255), 0.035, 0.45), { 0.6, 1.4, 2.6 } },
	},
	Metal = {
		Filings = { Fx.emitter({ Texture = TEX.flake, LightEmission = 0, LightInfluence = 1, Color = ColorSequence.new(rgb(60, 64, 72)),
			Size = keys(0, 0.012, 1, 0.008), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.03, 0.08),
			SpreadAngle = Vector2.new(180, 180), Drag = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
			LockedToPart = true }), { 3, 6, 10 } },
		Shine = { glint(rgb(255, 255, 255), 0.04, 0.35), { 0.6, 1.4, 2.6 } },
	},
}
-- a faint light from tier II on your own gun (lights the hand + gun: the dress reads at normal FOV), per tier
-- range, brightness; colour per element. Not on teammates' guns (lite).
local GLOW = { Ice = rgb(150, 205, 255) }
local GLOW_TIER = { nil, { 2.5, 0.5 }, { 3.5, 0.9 } }

----------------------------------------------------------------------------------------------------------------------
-- the plan for one gun + element (cached): per piece its owner main part name, its CFrame in that main part's space
-- (source model), size, shape, look; per marker the same
local plans = {}

local function sourceModel(gun: string): Model?
	local models = ReplicatedStorage:FindFirstChild("Models")
	local weapons = models and models:FindFirstChild("Weapons")
	local m = weapons and weapons:FindFirstChild(gun)
	return m and m:IsA("Model") and m or nil
end

local function ownerOf(src: Model, p: BasePart): BasePart?
	local node: Instance? = p
	while node and node.Parent ~= src do
		node = node.Parent
	end
	return node and node:IsA("BasePart") and node or nil
end

-- the main part whose part is nearest to a kit-space point (restricted to `only` when given: the mag pieces)
local function nearestMain(src: Model, at: Vector3, only: string?): BasePart?
	local best, bestD = nil, math.huge
	for _, p in src:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local main = ownerOf(src, p)
			if main and (not only or main.Name == only) then
				local l = p.CFrame:PointToObjectSpace(at)
				local h = p.Size / 2
				local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
				local d = (l - c).Magnitude
				if d < bestD then
					best, bestD = main, d
				end
			end
		end
	end
	return best
end

local function plan(gun: string, element: string)
	local key = gun .. "|" .. element
	if plans[key] ~= nil then
		return plans[key]
	end
	local kit = kitFor(element)
	local groups = kit and kit.Guns[gun]
	local src = sourceModel(gun)
	if not groups or not src then
		plans[key] = false
		return false
	end
	local out = { pieces = {}, markers = {} }
	for _, g in groups do
		local tier = tonumber(g.g:match("T(%d)$"))
		-- MagT<n> / CylinderT<n> / PumpT<n>...: pieces riding that moving part (dropped with the mag, spun with the cylinder)
		local mover = g.g:match("^(%a-)T%d$")
		mover = mover ~= "" and mover or nil
		if g.m then
			local at = Vector3.new(g.m[1], g.m[2], g.m[3])
			local main = nearestMain(src, at, nil)
			if main then
				table.insert(out.markers, { kind = g.g:match("^(%a+)%d*"), n = tonumber(g.g:match("(%d+)$")) or 1, tier = g.t or 1,
					main = main.Name, rel = main.CFrame:PointToObjectSpace(at) })
			end
		elseif tier and g.p then
			local p = g.p
			for i = 1, #p, 12 do
				local cf = CFrame.new(p[i + 5], p[i + 6], p[i + 7], p[i + 8], p[i + 9], p[i + 10], p[i + 11])
				local main = mover and nearestMain(src, cf.Position, mover) or nearestMain(src, cf.Position, nil)
				if main then
					table.insert(out.pieces, { tier = tier, main = main.Name, rel = main.CFrame:ToObjectSpace(cf),
						size = Vector3.new(p[i + 2], p[i + 3], p[i + 4]), shape = SHAPES[p[i + 1]], slot = kit.Slots[p[i]],
						name = g.g .. "_" .. (i // 12 + 1) })
				end
			end
		end
	end
	local seen = {}
	out.mains = {}
	for _, list in { out.pieces, out.markers } do
		for _, e in list do
			if not seen[e.main] then
				seen[e.main] = true
				table.insert(out.mains, e.main)
			end
		end
	end
	plans[key] = out
	return out
end

----------------------------------------------------------------------------------------------------------------------
local live = setmetatable({}, { __mode = "k" }) -- model -> {} while dressed

local function clear(model: Model)
	local f = model:FindFirstChild(FOLDER)
	if f then
		f:Destroy()
	end
	live[model] = nil
end

local function makePiece(e, main: BasePart, k: number, parent: Instance)
	local p = Instance.new("Part")
	p.Name = e.name
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local size = e.size * k
	if e.shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	elseif e.shape == "Ball" then
		if math.abs(size.X - size.Y) < 1e-3 and math.abs(size.Y - size.Z) < 1e-3 then
			p.Shape = Enum.PartType.Ball
		else
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	end
	p.Size = size
	local rel = e.rel
	p.CFrame = main.CFrame * (rel.Rotation + rel.Position * k)
	local look = LOOK[e.slot]
	p.Material = look and look[1] or Enum.Material.SmoothPlastic
	p.Transparency = look and look[2] or 0
	p.Color = look and look[3] or Color3.fromRGB(150, 150, 150)
	p.Reflectance = look and look[4] or 0
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p:SetAttribute("NoSkin", true)
	-- a Weld with the offset spelled out, not a WeldConstraint: the Vault Cell dresses the gun while it is STOWED
	-- (viewmodel model parented to nil); a WeldConstraint doesn't carry a part moved outside the workspace, so when the
	-- viewmodel re-posed the gun on equip every piece came back up to 1.4 studs off (user: "off the gun" on every gun
	-- but the Pistol, which the tests dressed in hand)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = main, p, rel.Rotation + rel.Position * k
	w.Parent = p
	p.Parent = parent
end

----------------------------------------------------------------------------------------------------------------------
-- Fire + Electric: built from the gun's own geometry (source model, kit space: grip origin, muzzle toward -Z).
-- f = 0 at the muzzle .. 1 at the back. Tier reach: how far back the effect goes (I front quarter, II 60%, III whole gun).
local REACH = { 0.25, 0.6, 1 }
local rng = Random.new()

-- your own gun only: too close to the eye (always), or on the sight line WHILE AIMING (within 8 deg of the crosshair; back
-- on past 10 deg so sway doesn't flicker). Review: aiming put flames in the rear-sight notch and arc halos as
-- screen-wide quads; a cone without the aim check also killed the hip look on long guns (muzzle 8 deg off).
local Aim = require(script.Parent.Parent.Combat.Aim)
local CONE_OFF, CONE_ON = math.cos(math.rad(8)), math.cos(math.rad(10))
-- arcs while aiming (user 2026-12-08 "show some arcs": the strict 0.864 studs + 10 deg showed none): any jag point
-- inside 0.8 studs (a 0.05 halo stays <= 40 px) or within 5 deg of the crosshair cancels that arc; the rest show
local ARC_CONE = math.cos(math.rad(5))
local function arcNearEye(world: Vector3): boolean
	local cam = workspace.CurrentCamera
	local d = world - cam.CFrame.Position
	return d.Magnitude < 0.8 or (Aim.amount() >= 0.3 and d.Unit:Dot(cam.CFrame.LookVector) > ARC_CONE)
end
local function nearEye(world: Vector3, minDist: number, wasOff: boolean?): boolean
	local cam = workspace.CurrentCamera
	local d = world - cam.CFrame.Position
	-- distance with a margin too (the gun's bob crossed a bare 0.6 four times in 6 s: a flame popping at the edge)
	if d.Magnitude < minDist * (wasOff and 1.08 or 0.92) then
		return true
	end
	if Aim.amount() < 0.3 then
		return false
	end
	return d.Unit:Dot(cam.CFrame.LookVector) > (wasOff and CONE_ON or CONE_OFF)
end

-- per gun (cached): visible parts with their f + z length, top points along the gun, the muzzle, and arc pairs:
-- two exposed edge points on DIFFERENT parts, 4-20% of the gun apart, with air between them (the arc jumps a gap)
local geos = {}
local function extent(cf: CFrame, s: Vector3): Vector3
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	return Vector3.new(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
		math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
		math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z)
end
local function inside(parts, at: Vector3, margin: number, except: BasePart?): boolean
	for _, q in parts do
		if q ~= except then
			local l = q.CFrame:PointToObjectSpace(at)
			local h = q.Size / 2 - Vector3.one * margin
			if math.abs(l.X) < h.X and math.abs(l.Y) < h.Y and math.abs(l.Z) < h.Z then
				return true
			end
		end
	end
	return false
end

local function geo(gun: string)
	if geos[gun] ~= nil then
		return geos[gun]
	end
	local src = sourceModel(gun)
	if not src then
		geos[gun] = false
		return false
	end
	local parts = {}
	for _, p in src:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 and ownerOf(src, p) then
			table.insert(parts, p)
		end
	end
	local muzzle = src:FindFirstChild("Muzzle", true)
	local zFront, zBack = math.huge, -math.huge
	for _, p in parts do
		local e = extent(p.CFrame, p.Size)
		zFront, zBack = math.min(zFront, p.Position.Z - e.Z / 2), math.max(zBack, p.Position.Z + e.Z / 2)
	end
	if muzzle and muzzle:IsA("Attachment") then
		zFront = math.max(zFront, math.min(muzzle.WorldPosition.Z, zBack - 0.1))
	end
	local len = math.max(zBack - zFront, 0.1)
	local function fOf(z: number)
		return math.clamp((z - zFront) / len, 0, 1)
	end
	local function tierOf(f: number)
		return f <= REACH[1] and 1 or f <= REACH[2] and 2 or 3
	end
	local function point(at: Vector3, near: BasePart?)
		local main = near and ownerOf(src, near) or nearestMain(src, at, nil)
		return main and { main = main.Name, rel = main.CFrame:PointToObjectSpace(at), f = fOf(at.Z), tier = tierOf(fOf(at.Z)) }
	end
	local yLo, yHi = math.huge, -math.huge
	for _, p in parts do
		local e = extent(p.CFrame, p.Size)
		yLo, yHi = math.min(yLo, p.Position.Y - e.Y / 2), math.max(yHi, p.Position.Y + e.Y / 2)
	end
	local g = { len = len, zFront = zFront, midY = yLo + (yHi - yLo) * 0.45, tops = {}, pairs = {} }
	g.muzzle = point(Vector3.new(0, muzzle and muzzle.WorldPosition.Y or 0, zFront), nil)
	if not g.muzzle then
		geos[gun] = false
		return false
	end
	-- the top of the gun at 8 stations front to back (smoke / shimmer rises from here)
	for i = 1, 8 do
		local z = zFront + len * (i - 0.5) / 8
		local best, bestP = -math.huge, nil
		for _, p in parts do
			local e = extent(p.CFrame, p.Size)
			if math.abs(p.Position.Z - z) <= e.Z / 2 and p.Position.Y + e.Y / 2 > best then
				best, bestP = p.Position.Y + e.Y / 2, p
			end
		end
		if bestP then
			table.insert(g.tops, point(Vector3.new(bestP.Position.X, best, z), bestP))
		end
	end
	-- exposed edge points: box corners, cylinder rims (balls / wedges skipped)
	local edges = {}
	for _, p in parts do
		local h = p.Size / 2
		if p.ClassName ~= "Part" or math.min(h.X, h.Y, h.Z) < 0.004 then
			continue
		end
		local local_ = {}
		if p.Shape == Enum.PartType.Cylinder then
			local r = math.min(h.Y, h.Z)
			for _, x in { -h.X, h.X } do
				for _, v in { Vector3.new(x, r, 0), Vector3.new(x, -r, 0), Vector3.new(x, 0, r), Vector3.new(x, 0, -r) } do
					table.insert(local_, v)
				end
			end
		elseif p.Shape == Enum.PartType.Block then
			for _, x in { -1, 1 } do
				for _, y in { -1, 1 } do
					for _, z in { -1, 1 } do
						table.insert(local_, Vector3.new(x * h.X, y * h.Y, z * h.Z))
					end
				end
			end
		end
		for _, v in local_ do
			local at = p.CFrame:PointToWorldSpace(v)
			if not inside(parts, at, 0.002, p) then
				table.insert(edges, { at = at, part = p })
			end
		end
	end
	for i = #edges, 2, -1 do
		local j = rng:NextInteger(1, i)
		edges[i], edges[j] = edges[j], edges[i]
	end
	-- first person sees the top + sides: arcs only between edge points in the gun's upper half (v1 0.0045-stud arcs
	-- 4-20% of the gun long were invisible in first person)
	local lo, hi = 0.1 * len, 0.35 * len
	for i = 1, #edges do
		local a = edges[i]
		for j = i + 1, #edges do
			local b = edges[j]
			local d = (a.at - b.at).Magnitude
			if b.part ~= a.part and d >= lo and d <= hi and a.at.Y >= g.midY and b.at.Y >= g.midY then
				local mid = (a.at + b.at) / 2
				if not inside(parts, mid, 0, nil) and not inside(parts, a.at:Lerp(b.at, 0.25), 0, nil)
					and not inside(parts, a.at:Lerp(b.at, 0.75), 0, nil) then
					local pa, pb = point(a.at, a.part), point(b.at, b.part)
					if pa and pb then
						table.insert(g.pairs, { pa, pb, tier = math.max(pa.tier, pb.tier) })
						break -- one partner per edge point: arcs spread over the whole gun
					end
				end
			end
		end
		if #g.pairs >= 90 then
			break
		end
	end
	geos[gun] = g
	return g
end

-- world position of a geo point on THIS model (main part found by name, scaled like the pieces)
local function mainScale(model: Model, src: Model?, name: string)
	local m, sm = model:FindFirstChild(name), src and src:FindFirstChild(name)
	if m and m:IsA("BasePart") and sm and sm:IsA("BasePart") then
		return m, m.Size.Magnitude / math.max(sm.Size.Magnitude, 1e-4)
	end
	return nil, 1
end
local function attachAt(model: Model, src: Model?, pt, name: string, list)
	local m, k = mainScale(model, src, pt.main)
	if not m then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pt.rel * k
	a.Parent = m
	table.insert(list, a)
	return a, k
end

-- Fire -----------------------------------------------------------------------------------------------------------------
-- Recolouring the gun failed 3 ways (slide orange = paint; Neon tips = a toy gun's orange safety tip; heat colours = a
-- brown / purple repaint, one slide part is half the gun): the gun keeps its own look, the fire comes OFF it - flames
-- licking up from the top of the gun out to REACH, smoke, embers, a flickering warm light.
local FIRE = {
	smoke = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.1,
		LightInfluence = 0.6, Color = ColorSequence.new(rgb(120, 104, 96)), Size = keys(0, 0.03, 1, 0.2),
		Transparency = keys(0, 1, 0.3, 0.82, 1, 1), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.06, 0.16),
		SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(0, 0.4, 0), Drag = 1, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-25, 25), EmissionDirection = Enum.NormalId.Top }),
	ember = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 2,
		Color = ColorSequence.new(rgb(255, 214, 130), rgb(255, 90, 20)), Size = keys(0, 0.007, 1, 0),
		Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(0.2, 0.5), SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, 0.35, 0), Drag = 1.5, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
		EmissionDirection = Enum.NormalId.Top }),
	flame = Fx.emitter({ Texture = TEX.firePuff, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1,
		LightInfluence = 0, Color = ColorSequence.new(rgb(255, 160, 70), rgb(255, 80, 20)), Size = keys(0, 0.03, 0.4, 0.085, 1, 0.02),
		Transparency = keys(0, 0.35, 0.7, 0.55, 1, 1), Lifetime = NumberRange.new(0.2, 0.32), Speed = NumberRange.new(0.08, 0.2),
		SpreadAngle = Vector2.new(15, 15), Acceleration = Vector3.new(0, 0.7, 0), Rotation = NumberRange.new(-20, 20),
		EmissionDirection = Enum.NormalId.Top }),
}
local function applyFire(model: Model, gun: string, tier: number, lite: boolean?, folder: Folder)
	local g, src = geo(gun), sourceModel(gun)
	if not g or not src then
		return
	end
	local reach = REACH[tier]
	if lite or Quality.scale() < 0.5 then
		return
	end
	local atts = {}
	-- embers off the muzzle, a small flame lick at III; heat haze off the top of the hot part of the gun
	local m = attachAt(model, src, g.muzzle, "Heat", atts)
	if m then
		local e = FIRE.ember:Clone()
		e.Rate, e.Enabled, e.Parent = ({ 1.5, 3, 5 })[tier], true, m
		local fl = FIRE.flame:Clone()
		fl.Rate, fl.Enabled, fl.Parent = ({ 3, 5, 8 })[tier], true, m
		local sm = FIRE.smoke:Clone()
		sm.Rate, sm.Enabled, sm.Parent = ({ 2, 3, 4 })[tier], true, m
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 120, 50), ({ 1.6, 2.4, 3.2 })[tier], ({ 0.35, 0.6, 0.9 })[tier], false
		l.Parent = m
		task.spawn(function()
			while l.Parent and folder.Parent do
				l.Brightness = ({ 0.35, 0.6, 0.9 })[tier] * rng:NextNumber(0.8, 1.1)
				task.wait(rng:NextNumber(0.06, 0.14))
			end
		end)
	end
	for _, pt in g.tops do
		if pt.f <= reach then
			local a = attachAt(model, src, pt, "Haze", atts)
			if a then
				local s = FIRE.smoke:Clone()
				s.Rate, s.Enabled, s.Parent = (1 - pt.f / reach) * ({ 1.2, 2, 3 })[tier] + 0.3, true, a
				local fl = FIRE.flame:Clone()
				fl.Rate, fl.Enabled, fl.Parent = 6 * (1 - pt.f / reach) + 2, true, a
			end
		end
	end
	-- the fire rides the gun (user: running left the particles behind): locked to the gun's part, and leaning a little
	-- against the gun's motion (smoothed velocity -> extra Acceleration) for a slight sway
	local ems, base, rate, off = {}, {}, {}, {}
	for _, a in atts do
		for _, em in a:GetChildren() do
			if em:IsA("ParticleEmitter") then
				em.LockedToPart = true
				table.insert(ems, em)
				base[em], rate[em] = em.Acceleration, em.Rate
			end
		end
	end
	local holder = model:FindFirstChild(g.muzzle.main)
	local own = model:IsDescendantOf(workspace.CurrentCamera)
	local last, vel = holder and holder.Position, Vector3.zero
	local conn = RunService.RenderStepped:Connect(function(dt)
		if not (holder and holder.Parent) or dt <= 0 then
			return
		end
		local v = (holder.Position - last) / dt
		last = holder.Position
		vel = vel:Lerp(v, math.min(1, dt * 8))
		local lean = -vel * 0.25
		if lean.Magnitude > 2 then
			lean = lean.Unit * 2
		end
		lean = holder.CFrame:VectorToObjectSpace(lean) -- locked particles move in the part's own frame
		for _, em in ems do
			em.Acceleration = base[em] + lean
			if own then
				-- fade the rate (a Clear() popped the flames out)
				off[em] = nearEye((em.Parent :: Attachment).WorldPosition, 0.6, off[em])
				local want = off[em] and 0 or rate[em]
				em.Rate = em.Rate + (want - em.Rate) * math.min(1, dt * 12)
			end
		end
	end)
	folder.Destroying:Connect(function()
		conn:Disconnect()
		for _, a in atts do
			a:Destroy()
		end
	end)
end

-- Electric ---------------------------------------------------------------------------------------------------------------
local VOLT_CORE, VOLT_HALO = rgb(246, 242, 255), rgb(150, 110, 255)
local ARC_GAP = { { 0.35, 0.9 }, { 0.15, 0.45 }, { 0.05, 0.22 } }
local SPARK = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(rgb(220, 205, 255)),
	Size = keys(0, 0.03, 1, 0), Lifetime = NumberRange.new(0.06, 0.12), Speed = NumberRange.new(0, 0.15),
	Rotation = NumberRange.new(0, 360), LockedToPart = true })
local SEGS = 5

-- one arc object: SEGS beams (white core + violet halo) over SEGS+1 attachments, re-formed ~30x a second while it lives
local function newArc(holder: BasePart)
	local arc = { atts = {}, cores = {}, halos = {} }
	for i = 0, SEGS do
		local a = Instance.new("Attachment")
		a.Parent = holder
		arc.atts[i] = a
	end
	for i = 1, SEGS do
		for _, which in { "halos", "cores" } do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = arc.atts[i - 1], arc.atts[i]
			b.FaceCamera, b.Segments = true, 1
			b.LightEmission, b.LightInfluence = 1, 0
			b.Color = ColorSequence.new(which == "cores" and VOLT_CORE or VOLT_HALO)
			b.Brightness = which == "cores" and 2 or 1.5
			b.Transparency = NumberSequence.new(which == "cores" and 0 or 0.55)
			b.ZOffset = which == "cores" and 0.1 or 0
			b.Enabled = false
			b.Parent = holder
			table.insert(arc[which], b)
		end
	end
	local sp = SPARK:Clone()
	sp.Rate, sp.Parent = 0, arc.atts[0]
	local sp2 = SPARK:Clone()
	sp2.Rate, sp2.Parent = 0, arc.atts[SEGS]
	arc.sparks = { sp, sp2 }
	return arc
end

local function fireArc(arc, model: Model, src: Model, pair, light: PointLight?, own: boolean)
	local ma, ka = mainScale(model, src, pair[1].main)
	local mb, kb = mainScale(model, src, pair[2].main)
	if not ma or not mb then
		return
	end
	for i = 0, SEGS do
		arc.atts[i].Parent = ma
	end
	local die = os.clock() + rng:NextNumber(0.07, 0.15)
	local w = 0.011 * ka
	local first = true
	while os.clock() < die and ma.Parent and mb.Parent do
		local a = ma.CFrame:PointToWorldSpace(pair[1].rel * ka)
		local b = mb.CFrame:PointToWorldSpace(pair[2].rel * kb)
		local d = b - a
		local amp = d.Magnitude * 0.3
		for i = 0, SEGS do
			local f = i / SEGS
			local off = Vector3.zero
			if i > 0 and i < SEGS then
				local v = rng:NextUnitVector()
				off = (v - d.Unit * v:Dot(d.Unit)) * amp * math.sin(math.pi * f) * rng:NextNumber(0.4, 1)
			end
			arc.atts[i].Position = ma.CFrame:PointToObjectSpace(a + d * f + off)
		end
		-- every point of the jag (a 0.05-stud halo is 40 px at 0.74 studs aimed: 0.8 keeps it under)
		local blocked = false
		for i = 0, SEGS do
			if own and arcNearEye(arc.atts[i].WorldPosition) then
				blocked = true
				break
			end
		end
		if blocked then
			break
		end
		local flash = rng:NextNumber(1, 1.3) -- never under the 0.011 core (thinner vanishes in first person)
		for i = 1, SEGS do
			arc.cores[i].Width0, arc.cores[i].Width1, arc.cores[i].Enabled = w * flash, w * flash, true
			arc.halos[i].Width0, arc.halos[i].Width1, arc.halos[i].Enabled = w * 3.5 * flash, w * 3.5 * flash, true
		end
		if first then
			first = false
			arc.sparks[1]:Emit(2)
			arc.sparks[2]:Emit(3)
		end
		if light then
			light.Brightness = 0.9 * flash
		end
		task.wait(1 / 30)
	end
	for i = 1, SEGS do
		arc.cores[i].Enabled, arc.halos[i].Enabled = false, false
	end
	if light then
		light.Brightness = 0.15
	end
end

local function applyElectric(model: Model, gun: string, tier: number, lite: boolean?, folder: Folder)
	local g, src = geo(gun), sourceModel(gun)
	if not g or not src or Quality.scale() < 0.5 then
		return
	end
	local reach, pool = REACH[tier], {}
	for _, pr in g.pairs do
		if pr[1].f <= reach and pr[2].f <= reach then
			table.insert(pool, pr)
		end
	end
	local holder = model:FindFirstChild(g.muzzle.main)
	if #pool == 0 or not (holder and holder:IsA("BasePart")) then
		return
	end
	local arcs = { newArc(holder) }
	if tier == 3 and not lite then
		table.insert(arcs, newArc(holder))
	end
	local atts, light = {}, nil
	for _, arc in arcs do
		for i = 0, SEGS do
			table.insert(atts, arc.atts[i])
		end
		for _, b in arc.cores do
			table.insert(atts, b)
		end
		for _, b in arc.halos do
			table.insert(atts, b)
		end
	end
	if not lite then
		local m = attachAt(model, src, g.muzzle, "Charge", atts)
		if m then
			local s = SPARK:Clone()
			s.Rate, s.Enabled, s.Parent = ({ 2, 4, 7 })[tier], true, m
			light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = VOLT_HALO, ({ 1.8, 2.6, 3.4 })[tier], 0.15, false
			light.Parent = m
		end
	end
	local gap = ARC_GAP[tier]
	local own = model:IsDescendantOf(workspace.CurrentCamera)
	for n, arc in arcs do
		task.spawn(function()
			task.wait(n * 0.1)
			while folder.Parent do
				task.wait(rng:NextNumber(gap[1], gap[2]) * (lite and 2.5 or 1))
				if not folder.Parent then
					break
				end
				fireArc(arc, model, src, pool[rng:NextInteger(1, #pool)], light, own)
			end
		end)
	end
	folder.Destroying:Connect(function()
		for _, a in atts do
			a:Destroy()
		end
	end)
end

-- Melees ----------------------------------------------------------------------------------------------------------------
-- (user 2026-12-16 "pack-a-punching on melees": nothing was made for them.) One look on every blade: the element runs along
-- the CUTTING EDGE. A soft line of light on the edge itself, the element's living particles coming off it, arcs jumping
-- along it, and a trail off the edge while it swings (your own view). More of the edge and more of everything per tier.
-- The edge per weapon = a Bezier in grip space (the parts' own numbers, tools/anim/melee_dump); big = particle size.
local EDGES = {
	Tsukiyo = { big = 1.3, Vector3.new(0, -0.055, -0.3), Vector3.new(0, -0.045, -1.05), Vector3.new(0, 0, -1.85), Vector3.new(0, 0.16, -2.53) },
	Firebreak = { big = 1.9, Vector3.new(0, -0.775, -1.2), Vector3.new(0, -0.775, -1.42), Vector3.new(0, -0.775, -1.66), Vector3.new(0, -0.775, -1.88) },
	Hawk = { big = 1.2, Vector3.new(0, -0.35, -0.55), Vector3.new(0, -0.41, -0.64), Vector3.new(0, -0.41, -0.76), Vector3.new(0, -0.345, -0.86) },
	Karambit = { big = 0.9, Vector3.new(0, -0.07, -0.1), Vector3.new(0, -0.07, -0.22), Vector3.new(0, -0.13, -0.34), Vector3.new(0, -0.27, -0.404) },
	Knife = { big = 1, Vector3.new(0, -0.05, -0.24), Vector3.new(0, -0.05, -0.4), Vector3.new(0, -0.04, -0.58), Vector3.new(0, 0, -0.675) },
	Ripsaw = { big = 1.4, Vector3.new(0, -0.095, -0.58), Vector3.new(0, -0.095, -0.95), Vector3.new(0, -0.095, -1.32), Vector3.new(0, -0.095, -1.68) },
}
-- line = the halo's colour, core = the thin middle, alpha = halo transparency per tier
local EDGE_LOOK = {
	Ice = { line = rgb(70, 170, 255), core = rgb(215, 242, 255), light = rgb(150, 205, 255), alpha = { 0.55, 0.4, 0.25 } },
	Electric = { line = VOLT_HALO, core = VOLT_CORE, light = VOLT_HALO, alpha = { 0.55, 0.4, 0.25 } },
	Fire = { line = rgb(255, 96, 24), core = rgb(255, 214, 140), light = rgb(255, 120, 50), alpha = { 0.5, 0.35, 0.2 } },
	Metal = { line = rgb(190, 205, 225), core = rgb(255, 255, 255), light = rgb(220, 228, 240), alpha = { 0.75, 0.65, 0.5 } },
}
local TRAIL_SPEED = 24 -- studs / s of the tip across the view before the trail shows (a swing, not a walk)

local function bezier(e, t: number): (Vector3, Vector3)
	local u = 1 - t
	return e[1] * (u * u * u) + e[2] * (3 * u * u * t) + e[3] * (3 * u * t * t) + e[4] * (t * t * t),
		((e[2] - e[1]) * (u * u) + (e[3] - e[2]) * (2 * u * t) + (e[4] - e[3]) * (t * t)).Unit
end
local function scaled(seq: NumberSequence, k: number): NumberSequence
	local list = {}
	for i, kp in seq.Keypoints do
		list[i] = NumberSequenceKeypoint.new(kp.Time, kp.Value * k, kp.Envelope * k)
	end
	return NumberSequence.new(list)
end

local function applyBlade(model: Model, gun: string, element: string, tier: number, lite: boolean?, folder: Folder)
	local edge, look, src = EDGES[gun], EDGE_LOOK[element], sourceModel(gun)
	local grip = src and src:FindFirstChild("Grip", true)
	if not edge or not look or not src or not (grip and grip:IsA("Attachment")) then
		return
	end
	local main = nearestMain(src, grip.WorldCFrame * edge[1], nil)
	local holder, k = nil, 1
	if main then
		holder, k = mainScale(model, src, main.Name)
	end
	if not main or not holder then
		return
	end
	local toMain = main.CFrame:ToObjectSpace(grip.WorldCFrame)
	local own = model:IsDescendantOf(workspace.CurrentCamera) or not lite
	local made = {}
	-- a spot on the edge (t 0 guard .. 1 tip): X along the edge, Y out of it (the way it cuts)
	local function spot(t: number): Attachment
		local at, tan = bezier(edge, t)
		local cf = toMain * CFrame.fromMatrix(at, tan, Vector3.xAxis:Cross(tan))
		local a = Instance.new("Attachment")
		a.CFrame = cf.Rotation + cf.Position * k
		a.Parent = holder
		table.insert(made, a)
		return a
	end
	local from = ({ 0.45, 0.2, 0 })[tier] -- tier I: the last half of the edge; III: all of it
	local big = edge.big * k

	-- the line of light on the edge
	local a0, a1 = spot(from), spot(1)
	local arcLen = (a1.Position - a0.Position).Magnitude
	local beams = {}
	-- (the halo is four widths on top of each other: one flat strip showed its hard edge, review 2026-12-16)
	local a = look.alpha[tier]
	for i, spec in { { look.line, 0.085, 0.75 + a * 0.25, 0 }, { look.line, 0.058, 0.65 + a * 0.3, 0.005 }, { look.line, 0.036, 0.5 + a * 0.4, 0.01 },
		{ look.line, 0.02, a, 0.015 }, { look.core, 0.009, math.max(a - 0.2, 0.05), 0.02 } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.CurveSize0, b.CurveSize1 = a0, a1, arcLen / 3, arcLen / 3
		b.FaceCamera, b.Segments, b.LightEmission, b.LightInfluence = true, 12, 1, 0
		b.Color, b.Brightness, b.ZOffset = ColorSequence.new(spec[1]), i < 5 and 1.4 or 2, spec[4]
		b.Transparency = keys(0, 1, 0.18, spec[3], 0.85, spec[3], 1, 0.8)
		b.Width0, b.Width1 = spec[2] * big, spec[2] * big * 0.6
		b.Parent = folder
		beams[i] = { b, spec[2] * big }
	end
	local conns = {}
	folder.Destroying:Connect(function()
		for _, c in conns do
			c:Disconnect()
		end
		for _, a in made do
			a:Destroy()
		end
	end)
	if lite or Quality.scale() < 0.5 then
		return
	end

	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Shadows = look.light, ({ 2, 3, 4 })[tier], false
	local glow = ({ 0.2, 0.35, 0.5 })[tier] * (element == "Metal" and 0.4 or 1)
	light.Brightness = glow
	light.Parent = spot(0.6)

	-- what comes off the edge
	local flames = {}
	local n = ({ 3, 5, 7 })[tier]
	for i = 1, n do
		local a = spot(from + (1 - from) * (i - 0.5) / n)
		local function add(template: ParticleEmitter, rate: number, size: number?)
			local e = template:Clone()
			e.Size = scaled(e.Size, big * (size or 1))
			e.Rate, e.LockedToPart, e.Enabled = rate, true, true
			e.Parent = a
			return e
		end
		if element == "Fire" then
			for _, e in { add(FIRE.flame, 12), add(FIRE.flame, 5, 1.5), add(FIRE.ember, 1.2), add(FIRE.smoke, 0.7) } do
				flames[e] = e.Acceleration.Y
			end
		elseif element == "Ice" then
			flames[add(LIVING.Ice.Vapour[1], ({ 2, 3, 4 })[tier], 0.9)] = -0.6
			add(LIVING.Ice.Glint[1], ({ 0.8, 1.2, 1.8 })[tier], 1.3)
		elseif element == "Metal" then
			add(LIVING.Metal.Shine[1], ({ 0.7, 1.1, 1.6 })[tier], 1.5)
			add(LIVING.Metal.Filings[1], ({ 1, 2, 3 })[tier])
		else
			add(SPARK, ({ 1, 1.6, 2.4 })[tier], 0.8)
		end
	end

	-- arcs jumping along the edge
	if element == "Electric" then
		for j = 1, tier == 3 and 2 or 1 do
			local arc = newArc(holder)
			for i = 0, SEGS do
				table.insert(made, arc.atts[i])
			end
			for _, list in { arc.cores, arc.halos } do
				for _, b in list do
					b.Parent = folder
				end
			end
			for _, b in arc.halos do
				b.Transparency = NumberSequence.new(0.8) -- (on a long blade the halo's flat joints read as violet blocks)
			end
			task.spawn(function()
				task.wait(j * 0.1)
				while folder.Parent do
					local t = rng:NextNumber(from, 0.8)
					local pair = {}
					for q, at in { t, math.min(t + rng:NextNumber(0.15, 0.35), 1) } do
						local p, tan = bezier(edge, at)
						local side = Vector3.xAxis * rng:NextNumber(-0.03, 0.03) + tan:Cross(Vector3.xAxis) * rng:NextNumber(-0.05, 0.06)
						pair[q] = { main = main.Name, rel = toMain * (p + side) }
					end
					fireArc(arc, model, src, pair, nil, own)
					task.wait(rng:NextNumber(ARC_GAP[tier][1], ARC_GAP[tier][2]) * 0.6)
				end
			end)
		end
	end

	-- the swing's trail: the sheet the edge sweeps
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a1, spot(0.12)
	trail.Color = ColorSequence.new(look.core, look.line)
	trail.Transparency = keys(0, ({ 0.72, 0.6, 0.48 })[tier], 0.5, 0.88, 1, 1)
	trail.LightEmission, trail.LightInfluence, trail.Brightness = 0.9, 0, 1
	trail.Lifetime, trail.MinLength, trail.Enabled = ({ 0.07, 0.085, 0.1 })[tier], 0.01, false
	trail.Parent = folder

	local lastAt, speed = nil, 0
	table.insert(conns, RunService.RenderStepped:Connect(function(dt)
		if not holder.Parent or not model:IsDescendantOf(workspace) or dt <= 0 then
			lastAt, trail.Enabled = nil, false
			return
		end
		-- the tip's speed ACROSS THE VIEW (turning or running doesn't count)
		local at = workspace.CurrentCamera.CFrame:PointToObjectSpace(a1.WorldPosition)
		speed = lastAt and (at - lastAt).Magnitude / dt or 0
		lastAt = at
		trail.Enabled = speed > TRAIL_SPEED and speed < 300
		-- flames climb and cold sinks whichever way the blade is turned
		local up = holder.CFrame:VectorToObjectSpace(Vector3.yAxis)
		for e, pull in flames do
			e.Acceleration = up * pull * 1.4
		end
		-- the light breathes; fire and lightning flicker
		local now = os.clock()
		local f = if element == "Fire" then 0.85 + 0.25 * math.noise(now * 9, 3)
			elseif element == "Electric" then 0.8 + 0.45 * math.max(0, math.noise(now * 16, 7))
			else 0.92 + 0.08 * math.sin(now * 2.4)
		if speed > TRAIL_SPEED then
			f *= 1.35
		end
		light.Brightness = glow * f
		for _, b in beams do
			b[1].Width0, b[1].Width1 = b[2] * f, b[2] * f * 0.6
		end
	end))
end

local PROCEDURAL = { Fire = applyFire, Electric = applyElectric }

function ElementLook.apply(model: Model?, gun: string?, tier: number?, element: string?, lite: boolean?)
	if not model then
		return
	end
	clear(model)
	if not gun or not element or not tier or tier < 1 then
		return
	end
	if EDGES[gun] then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = model
		live[model] = {}
		applyBlade(model, gun, element, math.clamp(tier, 1, 3), lite, folder)
		return
	end
	local procedural = PROCEDURAL[element]
	if procedural then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = model
		live[model] = {}
		procedural(model, gun, math.clamp(tier, 1, 3), lite, folder)
		return
	end
	local pl = plan(gun, element)
	if not pl then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	-- the gun's size against its source (a viewmodel may scale it)
	-- every main part the plan uses (Handle, Slide, Bolt, Mag, Pump, Barrels, FeedCover...), found by name
	local scale = {}
	local src = sourceModel(gun)
	for _, e in pl.mains do
		local m = model:FindFirstChild(e)
		local sm = src and src:FindFirstChild(e)
		if m and m:IsA("BasePart") and sm and sm:IsA("BasePart") then
			scale[e] = { m, m.Size.Magnitude / math.max(sm.Size.Magnitude, 1e-4) }
		end
	end
	for _, e in pl.pieces do
		local s = scale[e.main]
		if e.tier <= tier and s then
			makePiece(e, s[1], s[2], folder)
		end
	end
	folder.Parent = model
	local kit = LIVING[element]
	if lite or not kit or Quality.scale() < 0.5 then
		return
	end
	local emitters = {}
	local ti = math.clamp(tier, 1, 3)
	for _, mk in pl.markers do
		local s = scale[mk.main]
		local entry = kit[mk.kind]
		if s and mk.tier <= tier and entry then
			local a = Instance.new("Attachment")
			a.Name = mk.kind
			a.Position = mk.rel * s[2]
			a.Parent = s[1]
			a:SetAttribute("ElementLook", true)
			table.insert(emitters, a)
			local em = entry[1]:Clone()
			em.Rate = entry[2][ti]
			em.Enabled = true
			em.Parent = a
		end
	end
	-- the cold light sits on the first tier-1 marker (the muzzle end)
	local g, gt = GLOW[element], GLOW_TIER[math.clamp(tier, 1, 3)]
	local first = pl.markers[1]
	if g and gt and first and scale[first.main] then
		local s = scale[first.main]
		local a = Instance.new("Attachment")
		a.Name = "Glow"
		a.Position = first.rel * s[2]
		a.Parent = s[1]
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = g, gt[1], gt[2], false
		l.Parent = a
		table.insert(emitters, a)
	end
	live[model] = {}
	-- attachments live on the gun's own parts: they go with the folder
	folder.Destroying:Connect(function()
		for _, a in emitters do
			a:Destroy()
		end
	end)
end

-- Studio check: workspace attr DevDress = "<gun>|<element>|<tier>" dresses that gun's source copy at the origin
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevDress"):Connect(function()
		local v = workspace:GetAttribute("DevDress")
		local old = workspace:FindFirstChild("DevDressGun")
		if old then
			old:Destroy()
		end
		if type(v) ~= "string" then
			return
		end
		local gun, el, t = v:match("^(%w+)|(%w+)|(%d)$")
		local src = gun and sourceModel(gun)
		if not src then
			return
		end
		local m = src:Clone()
		m.Name = "DevDressGun"
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		m.Parent = workspace
		ElementLook.apply(m, gun, tonumber(t), el)
	end)
end

return ElementLook
