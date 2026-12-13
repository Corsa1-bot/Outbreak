--!strict
-- Blackwell Warden's office hero LIGHTS (the look pilot's lights; its surfaces now come from the shared
-- Build/LookLibrary, map-wide): a shadow-casting moonlight shaft through the office window and a warm desk-lamp pool.
-- Two of Blackwell's 4 shadow casters (Look.HERO: LookMoon, LookDeskLamp). Run after LookLibrary.apply in BuildBlackwell
-- (idempotent: the LookPilot folder is rebuilt).
local M = {}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = name, size, cf, true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local BRASS = Color3.new(0.55, 0.44, 0.23)

-- moonlight through the office's south window (x -49, z 36, sill y 19.5, head 27): a shadow-casting spot outside the
-- glass so the glazing bars throw shadows, and a faint camera-facing shaft from the glass to the floor pool (~(-39, 16, 46))
local function moon(folder: Instance)
	local glass = Vector3.new(-49, 23.25, 36)
	local src = Vector3.new(-52, 25.5, 33.0) -- a low moon from the south-west: the shaft crosses the room toward the doorway
	local holder = part(folder, "LookMoon", Vector3.new(0.4, 0.4, 0.4), CFrame.lookAt(src, glass), { Transparency = 1, CastShadow = false })
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Brightness = Enum.NormalId.Front, 40, 30, 1.6
	l.Color, l.Shadows = Color3.fromRGB(168, 188, 226), true
	l.Parent = holder
	local floorHit = src + (glass - src) * ((src.Y - 16.05) / (src.Y - glass.Y))
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	a0.WorldPosition, a1.WorldPosition = glass + Vector3.new(0, 0, 0.3), floorHit
	local b = Instance.new("Beam")
	b.Name = "MoonShaft"
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = "rbxassetid://80374982610574"
	b.Width0, b.Width1, b.FaceCamera = 4.2, 5.4, true
	b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 2
	b.Color = ColorSequence.new(Color3.fromRGB(150, 172, 212))
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.8, 0.86), NumberSequenceKeypoint.new(1, 1) })
	b.Segments = 1
	b.Parent = holder
end

-- a banker's lamp on the Warden's desk (desk top y 18.94 (Desk_s41 spans x -53.1..-46.9, z 40.45..43.55), back-left corner): brass foot + stem, muted green
-- glass shade, a warm shadow-casting pool on the blotter
local function deskLamp(folder: Instance)
	local lamp = Instance.new("Model")
	lamp.Name = "LookDeskLampProp"
	lamp.Parent = folder
	local at = Vector3.new(-52.3, 18.94, 42.9)
	local up = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) -> up
	local brass = { Material = Enum.Material.Metal, MaterialVariant = "LK_Brass", Color = BRASS }
	part(lamp, "Foot", Vector3.new(0.08, 0.72, 0.72), CFrame.new(at + Vector3.new(0, 0.04, 0)) * up, brass).Shape = Enum.PartType.Cylinder
	part(lamp, "Stem", Vector3.new(1.1, 0.09, 0.09), CFrame.new(at + Vector3.new(0, 0.6, 0)) * up, brass).Shape = Enum.PartType.Cylinder
	part(lamp, "Yoke", Vector3.new(0.08, 0.08, 0.9), CFrame.new(at + Vector3.new(0, 1.15, 0)), brass)
	part(lamp, "Shade", Vector3.new(1.15, 0.5, 0.5), CFrame.new(at + Vector3.new(0, 1.28, 0)) * CFrame.Angles(0, math.rad(90), 0),
		{ Material = Enum.Material.Glass, Color = Color3.fromRGB(46, 74, 58), Transparency = 0.15 }).Shape = Enum.PartType.Cylinder
	part(lamp, "Pull", Vector3.new(0.04, 0.32, 0.04), CFrame.new(at + Vector3.new(0.3, 0.96, 0.2)), brass)
	local holder = part(lamp, "LookDeskLamp", Vector3.new(0.2, 0.2, 0.2), CFrame.lookAt(at + Vector3.new(0, 1.1, 0), at + Vector3.new(0.9, 0, -1.2)),
		{ Transparency = 1, CastShadow = false })
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Brightness = Enum.NormalId.Front, 110, 10, 2
	l.Color, l.Shadows = Color3.fromRGB(255, 196, 128), true
	l.Parent = holder
end

function M.lights(root: Instance)
	-- the office window glass (Shell_warden_glass) renders opaque and blocked the moon: it lets light through
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and string.find(m.Name, "^Shell_warden_glass") then
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then p.CastShadow = false end
			end
		end
	end
	local old = root:FindFirstChild("LookPilot")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "LookPilot"
	folder.Parent = root
	moon(folder)
	deskLamp(folder)
end

return M
