-- Studio-only stand-in for the Map 3 core room (PLAN numbers), so Services/LabCore + World/LabCore can be developed and
-- captured before S1's real core exists: pit floor, wall with 4 viewports, 3 catwalk rings, 4 bridges, the containment
-- column + collars + 6 clamps, and every hook in the PLAN's contract the giant reads (Level1.LabHooks). Grey-box only:
-- never shipped as the map (DevCore "stub", or any DevCore with no CoreCentre hook in Studio).
local Config = require(game:GetService("ReplicatedStorage").Shared.Config.LabCore)

local Stub = {}

local GREY = Color3.fromRGB(70, 74, 80)
local DARK = Color3.fromRGB(36, 38, 42)
local STEEL = Color3.fromRGB(88, 94, 102)

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Concrete
	if shape then
		p.Shape = shape
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function hookPart(folder: Instance, kind: string, cf: CFrame, size: Vector3?, attrs: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = kind
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size or Vector3.one
	p.CFrame = cf
	p:SetAttribute("Kind", kind)
	for k, v in attrs or {} do
		p:SetAttribute(k, v)
	end
	p.Parent = folder
	return p
end

function Stub.build()
	local map = workspace:FindFirstChild("Map") or Instance.new("Model")
	map.Name = "Map"
	map.Parent = workspace
	local l1 = map:FindFirstChild("Level1") or Instance.new("Model")
	l1.Name = "Level1"
	l1:SetAttribute("Map", "Lab")
	l1.Parent = map
	local structure = l1:FindFirstChild("Structure") or Instance.new("Model")
	structure.Name = "Structure"
	structure.Parent = l1
	local old = structure:FindFirstChild("LabCoreStub")
	if old then
		old:Destroy()
	end
	local oldHooks = l1:FindFirstChild("LabHooks")
	if oldHooks and oldHooks:GetAttribute("Stub") then
		oldHooks:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "LabCoreStub"
	local hooks = l1:FindFirstChild("LabHooks") or Instance.new("Folder")
	hooks.Name = "LabHooks"
	hooks:SetAttribute("Stub", true)

	local g = Config.Geo
	local C = g.Centre
	local F = g.F
	local R = g.Radius
	local function at(a: number, r: number, y: number): Vector3
		return Vector3.new(C.X + math.sin(math.rad(a)) * r, y, C.Z + math.cos(math.rad(a)) * r)
	end

	-- pit floor + roof
	part(m, Vector3.new(2, 2 * R + 12, 2 * R + 12), CFrame.new(C - Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), DARK, Enum.Material.DiamondPlate, Enum.PartType.Cylinder)
	part(m, Vector3.new(2, 2 * R + 12, 2 * R + 12), CFrame.new(C.X, F + g.Roof + 1, C.Z) * CFrame.Angles(0, 0, math.rad(90)), DARK, Enum.Material.Concrete, Enum.PartType.Cylinder)

	-- the wall: 48 segments, gaps for the 4 viewports (N/W/S/E at 0/90/180/270; window F+3..F+19, +-12 wide)
	local VIEW = { N = 0, W = 90, S = 180, E = 270 }
	local n = 48
	local segW = 2 * math.pi * (R + 3) / n + 0.3
	local top = F + g.Roof
	for k = 0, n - 1 do
		local a = k / n * 360
		local p = at(a, R + 3, 0)
		local win = nil
		for _, va in VIEW do
			local d = math.abs(((a - va + 180) % 360) - 180)
			if d < 9 then
				win = va
			end
		end
		local cf = CFrame.lookAt(Vector3.new(p.X, 0, p.Z), Vector3.new(C.X, 0, C.Z))
		if win then
			local lo, hi = F + 3, F + 19
			part(m, Vector3.new(segW, lo - C.Y, 6), cf + Vector3.new(0, (C.Y + lo) / 2, 0), GREY)
			part(m, Vector3.new(segW, top - hi, 6), cf + Vector3.new(0, (hi + top) / 2, 0), GREY)
		else
			part(m, Vector3.new(segW, top - C.Y, 6), cf + Vector3.new(0, (C.Y + top) / 2, 0), GREY)
		end
	end
	for dir, va in VIEW do
		local p = at(va, R + 1, F + 11)
		local cf = CFrame.lookAt(p, Vector3.new(C.X, p.Y, C.Z)) * CFrame.Angles(0, math.pi, 0) -- facing out
		local glass = part(m, Vector3.new(2 * math.pi * (R + 1) * 18 / 360, 16, 0.4), cf, Color3.fromRGB(120, 160, 150), Enum.Material.SmoothPlastic)
		glass.Name = "ViewportGlass"
		glass.Transparency = 0.6
		glass.CastShadow = false
		hookPart(hooks, "Viewport", cf, Vector3.new(20, 14, 1), { Dir = dir })
		-- a floor outside each viewport (the outer ring zone) so a player can stand at the glass
		part(m, Vector3.new(30, 1, 22), CFrame.lookAt(at(va, R + 16, F - 0.5), Vector3.new(C.X, F - 0.5, C.Z)), DARK, Enum.Material.Concrete)
	end

	-- catwalk rings (R-10 .. R) at F, F+18, F+36 + a top rail
	for _, h in g.Rings do
		local y = F + h
		for k = 0, 39 do
			local a = k / 40 * 360
			local p = at(a, R - g.RingW / 2, y - 0.5)
			part(m, Vector3.new(2 * math.pi * (R - 5) / 40 + 0.4, 1, g.RingW), CFrame.lookAt(p, Vector3.new(C.X, p.Y, C.Z)), STEEL, Enum.Material.DiamondPlate)
			local q = at(a, R - g.RingW + 0.3, y + 1.8)
			part(m, Vector3.new(2 * math.pi * (R - g.RingW) / 40 + 0.2, 0.3, 0.3), CFrame.lookAt(q, Vector3.new(C.X, q.Y, C.Z)), STEEL, Enum.Material.Metal)
		end
	end
	-- 4 bridges at F, diagonal (off the spine sightline), column edge to the ring
	for i, a in { 45, 135, 225, 315 } do
		local r0, r1 = g.ColumnR + 1, R - g.RingW + 0.5
		local mid = at(a, (r0 + r1) / 2, F - 0.5)
		local cf = CFrame.lookAt(mid, Vector3.new(C.X, mid.Y, C.Z))
		local deck = part(m, Vector3.new(g.BridgeW, 1, r1 - r0), cf, STEEL, Enum.Material.DiamondPlate)
		deck.Name = "BridgeDeck" .. i
		for _, s in { -1, 1 } do
			part(m, Vector3.new(0.3, 0.3, r1 - r0), cf * CFrame.new(s * (g.BridgeW / 2 - 0.2), 2.3, 0), STEEL, Enum.Material.Metal)
		end
		hookPart(hooks, "Bridge", cf, Vector3.new(g.BridgeW, 1.4, r1 - r0), { Id = i })
	end
	-- the column: glass, collars, 6 clamps (2 bands x 3), a ring round the base on the pit floor
	local colTop = F + 60
	local glass = part(m, Vector3.new(colTop - C.Y - 6, 2 * g.ColumnR, 2 * g.ColumnR), CFrame.new(C.X, (C.Y + 4 + colTop - 2) / 2, C.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(140, 190, 185), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	glass.Name = "ColumnGlass"
	glass.Transparency = 0.7
	glass.CastShadow = false
	part(m, Vector3.new(4, 2 * g.ColumnR + 6, 2 * g.ColumnR + 6), CFrame.new(C.X, C.Y + 2, C.Z) * CFrame.Angles(0, 0, math.rad(90)), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
	part(m, Vector3.new(6, 2 * g.ColumnR + 6, 2 * g.ColumnR + 6), CFrame.new(C.X, colTop + 1, C.Z) * CFrame.Angles(0, 0, math.rad(90)), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
	for i = 1, 6 do
		local a = (i - 1) * 60 + 30
		local y = if i % 2 == 0 then F - 6 else F + 22
		local p = at(a, g.ColumnR + 1.2, y)
		local cf = CFrame.lookAt(p, Vector3.new(C.X, y, C.Z))
		local clamp = part(m, Vector3.new(7, 5, 3), cf, Color3.fromRGB(150, 118, 34), Enum.Material.Metal)
		clamp.Name = "Clamp" .. i
		part(m, Vector3.new(2, 2, 4), cf * CFrame.new(0, 0, 2.5), DARK, Enum.Material.Metal)
		hookPart(hooks, "Clamp", cf, Vector3.new(7.5, 5.5, 6), { Id = i })
	end
	-- chain anchors on the +18 ring (E/W), the rod gear on the +36 ring (N), the lift beyond the N wall
	for i, a in { 90, 270 } do
		local p = at(a, R - g.RingW + 2, F + 18 + 2.5)
		local cf = CFrame.lookAt(p, Vector3.new(C.X, p.Y, C.Z))
		part(m, Vector3.new(5, 5, 3), cf, Color3.fromRGB(60, 62, 66), Enum.Material.Metal)
		hookPart(hooks, "ChainAnchor", cf, Vector3.new(5, 5, 3), { Id = i })
	end
	local lever = at(10, R - 4, F + 36 + 2)
	part(m, Vector3.new(1, 4, 1), CFrame.new(lever), Color3.fromRGB(180, 40, 30), Enum.Material.Metal)
	hookPart(hooks, "RodLever", CFrame.new(lever), Vector3.new(2, 4, 2))
	hookPart(hooks, "RodCrane", CFrame.new(at(0, R - 6, F + 36 + 14)))
	hookPart(hooks, "RodSlot", CFrame.new(C.X, colTop + 4, C.Z))
	hookPart(hooks, "LiftPlatform", CFrame.new(at(0, R + 30, F + 44)))
	hookPart(hooks, "Catwalk", CFrame.lookAt(at(160, R - 5, F + 18 - 0.5), Vector3.new(C.X, F + 18 - 0.5, C.Z)), Vector3.new(14, 1, 10), { Id = 1 })
	hookPart(hooks, "CoreCentre", CFrame.new(C), Vector3.one, { Radius = g.ColumnR, PitY = C.Y })

	-- dim emergency light round the ring + a spawn on the S viewport's outer floor
	for k = 0, 7 do
		local h = part(m, Vector3.new(1, 1, 1), CFrame.new(at(k * 45 + 22, R - 1, F + 30)), Color3.fromRGB(40, 44, 50), Enum.Material.Metal)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 40, 0.6, Color3.fromRGB(150, 170, 200)
		l.Parent = h
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(at(180, R + 16, F))
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Parent = m
	m.Parent = structure
	hooks.Parent = l1
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 0
	lighting.Ambient = Color3.fromRGB(30, 32, 38)
	lighting.OutdoorAmbient = Color3.fromRGB(30, 32, 38)
	lighting.Brightness = 0.5
	return m
end

return Stub
