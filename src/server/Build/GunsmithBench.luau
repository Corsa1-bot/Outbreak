-- The gunsmith bench, identical on every map (user 2026-12-11: "across all maps gunsmith model needs to be same
-- identical"). Builds Model "Gunsmith" (with MatCenter + PromptSpot: Services/Gunsmith and World/GunsmithGuide find it)
-- from GunsmithKit, the dump of Last Stop's hand-built Garage bench (tools/map/gunsmith_dump.luau). Change the bench in
-- the DAWN place, then re-dump; never hand-edit the kit.
-- Bench frame: the bench's back-centre on the floor, its LookVector (local -Z) = the bench front, into the room.
--   place(frame, parent) -> Model        build one bench there
--   frameOf(model) -> CFrame?            the frame of a placed bench (from MatCenter; old PromptSpot-only stand-ins:
--                                        the spot sat 3.2 over the hook, which is the frame)
--   refresh(root)                        server start (Services/Gunsmith, before its scan): every Model "Gunsmith"
--                                        under root is rebuilt from the kit at its own frame, so maps never drift
local ServerScriptService = game:GetService("ServerScriptService")

local Here = script.Parent or (ServerScriptService :: any).Server.Build
local Kit = require(if script.Parent then (Here :: any).GunsmithKit else (Here :: any).GunsmithKit:Clone())

local GunsmithBench = {}

local SHAPES = { Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball }
local LEGACY_SPOT_UP = 3.2 -- BuildBlackwell's old lone PromptSpot: hook + 3.2 up

-- kit turns are rotation vectors: axis * angle in degrees
local function rel(x, y, z, ax, ay, az): CFrame
	local v = Vector3.new(ax, ay, az)
	local deg = v.Magnitude
	return if deg < 1e-6 then CFrame.new(x, y, z) else CFrame.new(x, y, z) * CFrame.fromAxisAngle(v / deg, math.rad(deg))
end

-- MatCenter's place in the bench frame (from its kit row)
local matRel: CFrame
for _, r in Kit.parts do
	if r[1] == "MatCenter" and r[2] == 1 then
		matRel = rel(r[6], r[7], r[8], r[9], r[10], r[11])
	end
end

function GunsmithBench.place(frame: CFrame, parent: Instance?): Model
	local models = {}
	for i, r in Kit.models do
		local m = Instance.new("Model")
		m.Name = r[1]
		if i > 1 then
			m.Parent = models[r[2]]
		end
		models[i] = m
	end
	local parts = {}
	for i, r in Kit.parts do
		local p = Instance.new("Part")
		p.Name = r[1]
		p.Anchored = true
		p.Shape = SHAPES[r[14]]
		p.Size = Vector3.new(r[3], r[4], r[5])
		p.CFrame = frame * rel(r[6], r[7], r[8], r[9], r[10], r[11])
		p.Color = Color3.fromHex(r[12])
		p.Material = (Enum.Material :: any)[Kit.mats[r[13]]]
		local f = r[15]
		p.CanCollide = bit32.btest(f, 1)
		p.CanQuery = bit32.btest(f, 2)
		p.CastShadow = bit32.btest(f, 4)
		p.Massless = bit32.btest(f, 8)
		p.Locked = bit32.btest(f, 32)
		p.CanTouch = false
		local smooth = Enum.SurfaceType.Smooth
		p.FrontSurface, p.BackSurface, p.LeftSurface, p.RightSurface = smooth, smooth, smooth, smooth
		if bit32.btest(f, 16) then
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
		else
			p.TopSurface, p.BottomSurface = smooth, smooth
		end
		p.Transparency = r[16] or 0
		p.Reflectance = r[17] or 0
		if r[18] then
			p:SetAttribute("Slot", r[18])
		end
		p.Parent = models[r[2]]
		parts[i] = p
	end
	for _, l in Kit.lights do
		local light = Instance.new(l[2]) :: any
		light.Brightness = l[3]
		light.Range = l[4]
		light.Color = Color3.fromHex(l[5])
		light.Shadows = l[6]
		if l[7] then
			light.Angle = l[7]
			light.Face = (Enum.NormalId :: any)[l[8]]
		end
		light.Parent = parts[l[1]]
	end
	-- the pegboard holes: one SurfaceGui, a centred grid of small dark frames
	local h = Kit.holes
	local gui = Instance.new("SurfaceGui")
	gui.Name = h.name
	gui.Face = (Enum.NormalId :: any)[h.face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = h.pps
	gui.LightInfluence = 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.ClipsDescendants = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(h.cell, h.cell)
	grid.CellPadding = UDim2.fromOffset(h.pad, h.pad)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.SortOrder = Enum.SortOrder.Name
	grid.StartCorner = Enum.StartCorner.TopLeft
	grid.Parent = gui
	local colour = Color3.fromHex(h.hex)
	for _ = 1, h.n do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = colour
		f.BorderSizePixel = h.border
		f.Parent = gui
	end
	gui.Parent = parts[h.part]
	-- model pivots last (a fresh model's pivot follows its first part until set)
	for i, r in Kit.models do
		models[i].WorldPivot = frame * rel(r[3], r[4], r[5], r[6], r[7], r[8])
	end
	local bench = models[1]
	bench.Name = "Gunsmith"
	bench.Parent = parent
	return bench
end

function GunsmithBench.frameOf(model: Instance): CFrame?
	local mat = model:FindFirstChild("MatCenter")
	if mat and mat:IsA("BasePart") then
		return mat.CFrame * matRel:Inverse()
	end
	local spot = model:FindFirstChild("PromptSpot")
	if spot and spot:IsA("BasePart") then
		return spot.CFrame * CFrame.new(0, -LEGACY_SPOT_UP, 0)
	end
	return nil
end

function GunsmithBench.refresh(root: Instance): number
	local old = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and d.Name == "Gunsmith" and d:FindFirstChild("PromptSpot") then
			table.insert(old, d)
		end
	end
	for _, m in old do
		local frame = GunsmithBench.frameOf(m)
		if frame then
			local parent = m.Parent
			m:Destroy()
			GunsmithBench.place(frame, parent):SetAttribute("KitRebuilt", true) -- (runtime marker for tests)
		end
	end
	return #old
end

return GunsmithBench
