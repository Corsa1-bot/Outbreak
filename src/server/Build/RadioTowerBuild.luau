-- Edit-time: the Last Stop radio tower (user 2026-12-14). Puts the uploaded tower kit (assets/design/RadioTower/
-- tower_props.py -> maps/LastStop/remodel_export.py KIT=tower -> ServerStorage.RadioTowerKit via Remodel.assemble)
-- into Level1 as Model "RadioTower", with:
--   * Root: invisible anchored PrimaryPart at the pad centre on the ground; one Attachment per gameplay marker, named
--     exactly RepairPanel, Socket1-4, TopSpark, Beacon, LightPoint1-8, CableRun1-5, SparkWire (Build/RadioTowerKit.Markers)
--   * the switchable lights as MeshParts named Beacon, Lens1-8, SocketLamp1-4, PanelLamp: OFF look by default (dark
--     SmoothPlastic, no light); attr OnColor = the Neon colour the game sets when it lights them
--   * one simple invisible collider set (pad, footings, fuse box, door, legs, roof posts, sandbags, crates, drum, guy
--     anchors) + a BulletPass PerchCap over the fuse box and its lean-to; every mesh is no-collide detail.
-- Safe to run again (rebuilds the model only; nothing else on the map is touched).
--   require(game.ServerScriptService.Server.Build.RadioTowerBuild:Clone()).apply(workspace.Map.Level1)
-- Spot: the lot strip east of the last car row, between the pickup (x <= 153.5) and the east fence (x 166), clear of the
-- DriveIn box spot (z >= 106) and Window_7_2's landing, south of the bunker mouth (z 74..83); yaw 0 = the open fuse box
-- faces north onto the lot aisle (the coordinator's (156, 0, 106) put the pad on the wheel stop, the box spot and the pickup).
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.RadioTowerKit)

local RadioTowerBuild = {}

RadioTowerBuild.ANCHOR = CFrame.new(159.45, 0, 95.5) -- pad x 153.45..165.45: 0.05 clear of the pickup box and the fence face

local OFF_BEACON = Color3.fromRGB(58, 18, 16)
local OFF_LAMP = Color3.fromRGB(48, 38, 24)

-- numbers mirror assets/design/RadioTower/tower_props.py (prop-local, front -Z)
local Y0, YT, A0, A1, ZC = 1.1, 50.0, 2.8, 0.9, 1.5
local function hw(y: number): number
	return A0 + (A1 - A0) * (y - Y0) / (YT - Y0)
end
local function corner(sx: number, sz: number, y: number): Vector3
	return Vector3.new(sx * hw(y), y, ZC + sz * hw(y))
end
local ANCH = { Vector3.new(4.8, 0, -9.5), Vector3.new(-4.8, 0, -9.5), Vector3.new(4.8, 0, 9.0), Vector3.new(-4.8, 0, 9.0) }

local function box(parent: Instance, name: string, cf: CFrame, size: Vector3, group: string?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, true, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	if group then
		p.CollisionGroup = group
	end
	p.Parent = parent
	return p
end

local function between(parent: Instance, name: string, a: Vector3, b: Vector3, w: number, anchor: CFrame)
	return box(parent, name, anchor * CFrame.lookAt((a + b) / 2, b), Vector3.new(w, w, (b - a).Magnitude))
end

function RadioTowerBuild.apply(level: Instance): string
	local kit = ServerStorage:FindFirstChild("RadioTowerKit")
	assert(kit, "ServerStorage.RadioTowerKit missing: Remodel.assemble the LastStopTower upload first")
	local A = RadioTowerBuild.ANCHOR
	local old = level:FindFirstChild("RadioTower")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "RadioTower"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Transparency = 1
	root.Size = Vector3.new(1, 1, 1)
	root.CFrame = A
	root.Parent = model
	model.PrimaryPart = root

	local meshes, lights = 0, 0
	for _, p in kit:GetDescendants() do
		if p:IsA("BasePart") and p.Name:match("^RadioTower") then
			local c = p:Clone()
			c.CFrame = A * p.CFrame
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
			local key = p.Name:match("_Glow_(%w+)$")
			if key then
				c.Name = key
				c:SetAttribute("OnColor", p.Color)
				c.Material = Enum.Material.SmoothPlastic
				c.Color = if key == "Beacon" then OFF_BEACON else OFF_LAMP
				c.CastShadow = false
				lights += 1
			else
				c.CastShadow = c.Size.Magnitude > 3
				meshes += 1
			end
			c.Parent = model
		end
	end
	local marks = 0
	for name, pos in Kit.Markers do
		local at = Instance.new("Attachment")
		at.Name = name
		at.Position = pos
		at.Parent = root
		marks += 1
	end

	local col = Instance.new("Folder")
	col.Name = "Colliders"
	col.Parent = model
	box(col, "Pad", A * CFrame.new(0, 0.15, 0), Vector3.new(12, 0.7, 12))
	for _, s in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
		local f = corner(s[1], s[2], Y0)
		box(col, "Footing", A * CFrame.new(f.X, 0.8, f.Z), Vector3.new(1.6, 0.62, 1.6))
		between(col, "Leg", corner(s[1], s[2], Y0), corner(s[1], s[2], YT), 0.5, A)
	end
	box(col, "FuseBox", A * CFrame.new(0, (0.5 + 6.24) / 2, -2.8), Vector3.new(4.9, 6.24 - 0.5, 2.2))
	local hinge, dir = Vector3.new(-2.22, 3.55, -3.7), Vector3.new(-0.966, 0, -0.259)
	box(col, "Door", A * CFrame.lookAt(hinge + dir * 1.95, hinge + dir * 3), Vector3.new(0.3, 4.6, 3.9)) -- the leaf rests on the pickup's flank
	for _, sx in { -1, 1 } do
		box(col, "RoofPost", A * CFrame.new(sx * 2.85, (0.5 + 7.25) / 2, -4.85), Vector3.new(0.3, 7.25 - 0.5, 0.3))
	end
	for k = 0, 3 do -- sandbag half-ring off the back of the pad
		local a0, a1 = math.rad(-36.5 + k * 18.25), math.rad(-36.5 + (k + 1) * 18.25)
		local p0 = Vector3.new(6.4 * math.sin(a0), 0, ZC + 6.4 * math.cos(a0))
		local p1 = Vector3.new(6.4 * math.sin(a1), 0, ZC + 6.4 * math.cos(a1))
		local m = (p0 + p1) / 2 + Vector3.new(0, 0.9, 0)
		box(col, "Sandbags", A * CFrame.lookAt(m, m + (p1 - p0)), Vector3.new(0.9, 1.8, (p1 - p0).Magnitude + 1.0))
	end
	box(col, "Crate", A * CFrame.new(4.85, 0.5 + 0.7, 4.75) * CFrame.Angles(0, math.rad(8), 0), Vector3.new(1.7, 1.4, 1.4))
	box(col, "Crate", A * CFrame.new(4.75, 1.92 + 0.5, 4.7) * CFrame.Angles(0, math.rad(-14), 0), Vector3.new(1.2, 1.0, 1.0))
	box(col, "CableDrum", A * CFrame.new(-4.75, 1.5, 4.75), Vector3.new(1.2, 2.0, 2.0))
	for _, p in ANCH do
		box(col, "GuyAnchor", A * CFrame.new(p.X, 0.15, p.Z), Vector3.new(2, 0.7, 2))
	end
	-- nobody stands on the fuse box or its lean-to: a bullet-pass cap from the box top to well out of jump reach
	box(col, "PerchCap", A * CFrame.new(0, (6.25 + 18) / 2, -3.2), Vector3.new(6.3, 18 - 6.25, 4.2), "BulletPass")

	model.Parent = level
	return ("RadioTower: %d meshes, %d lights, %d markers, %d colliders"):format(meshes, lights, marks, #col:GetChildren())
end

return RadioTowerBuild
