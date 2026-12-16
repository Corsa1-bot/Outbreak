-- One room's fit-out placed over the map, shared by Build/SpawnDress and Build/GarageDress (user 2026-12-15: wall detail
-- and depth room by room). The kit props are modelled in world coordinates (maps/LastStop/ls_*_dress.py); a Spec adds
-- colliders, lamps, text and stains. apply() only replaces its own Model under Level1.Structure: hand edits stay.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local BunkerDress = require(script.Parent.BunkerDress)
local invisible = BunkerDress.invisible

export type Spec = {
	Name: string, -- "SpawnDress": props SpawnDress*, kit ServerStorage.SpawnDressKit
	Ceil: number,
	Boxes: { { any } }, -- name, x0, x1, height, z0, z1 on the floor, yaw (nil = 0), low: no cap, players walk over it
	Lamps: { { any } }, -- pos, spot angle (nil = all round), brightness, range, colour, waits for the power?
	Text: { { any } }, -- pos, yaw, w, h, lines { text, colour }
	Stains: { { any } }, -- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency
	Tone: (p: MeshPart) -> (),
}

local RoomDress = {}

-- which way a card on that wall turns
RoomDress.YAW = { N = 180, S = 0, W = -90, E = 90 }

local function folder(m: Model, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = m
	return f
end

local function ghost(name: string, cf: CFrame, size: Vector3, f: Instance): Part
	local p = invisible(name, cf, size, f)
	p.CanCollide, p.CanQuery = false, false
	return p
end

local function turn(yaw: number): CFrame
	return CFrame.Angles(0, math.rad(yaw), 0)
end

function RoomDress.colliders(m: Model, spec: Spec)
	local old = m:FindFirstChild("Colliders")
	if old then
		old:Destroy()
	end
	local f = folder(m, "Colliders")
	for _, b in spec.Boxes do
		local x0, x1, h, z0, z1 = b[2], b[3], b[4], b[5], b[6]
		local size = Vector3.new(x1 - x0, h, z1 - z0)
		local at = CFrame.new((x0 + x1) / 2, 0, (z0 + z1) / 2) * turn(b[7] or 0)
		invisible(b[1], at * CFrame.new(0, h / 2, 0), size, f)
		if b[8] then
			continue
		end
		-- nobody perches on the furniture out of the zombies' reach (shots and zombies pass)
		local cap = invisible(b[1] .. "Cap", at * CFrame.new(0, (h + spec.Ceil) / 2, 0), Vector3.new(size.X, spec.Ceil - h, size.Z), f)
		cap.CollisionGroup, cap.CanQuery = "PlayerWall", false
		local pass = Instance.new("PathfindingModifier")
		pass.PassThrough = true
		pass.Parent = cap
	end
end

local function lamps(m: Model, spec: Spec)
	local f = folder(m, "Lights")
	for i, l in spec.Lamps do
		local p = ghost(spec.Name .. "Lamp" .. i, CFrame.new(l[1]), Vector3.one * 0.2, f)
		local light: any = Instance.new(if l[2] then "SpotLight" else "PointLight")
		if l[2] then
			light.Face, light.Angle = Enum.NormalId.Bottom, l[2]
		end
		light.Brightness, light.Range, light.Color, light.Shadows = l[3], l[4], l[5], false
		light.Parent = p
		if l[6] then
			CollectionService:AddTag(p, "PowerLight")
		end
	end
end

local function text(m: Model, spec: Spec)
	local f = folder(m, "Text")
	for i, t in spec.Text do
		local p = ghost("Text" .. i, CFrame.new(t[1]) * turn(t[2]), Vector3.new(t[3], t[4], 0.04), f)
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, 0.85, 120
		gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, if t[3] > 10 then 40 else 80
		gui.Parent = p
		for k, line in t[5] do
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.TextScaled, l.Font = 1, true, Enum.Font.Oswald
			l.Size, l.Position = UDim2.fromScale(0.94, 0.94 / #t[5]), UDim2.fromScale(0.03, 0.03 + (k - 1) * 0.94 / #t[5])
			l.Text, l.TextColor3, l.TextTransparency = line[1], line[2], 0.12
			l.Parent = gui
		end
	end
end

local function stains(m: Model, spec: Spec)
	local f = folder(m, "Stains")
	for i, s in spec.Stains do
		local flat = s[5] == nil
		local p = ghost("Stain" .. i, CFrame.new(s[2], s[3], s[4]) * turn(if flat then i * 120 else s[5]), if flat then Vector3.new(s[6], 0.02, s[7]) else Vector3.new(s[6], s[7], 0.02), f)
		local d = Instance.new("Decal")
		d.Texture, d.Face, d.Color3, d.Transparency = "rbxassetid://" .. s[1], if flat then Enum.NormalId.Top else Enum.NormalId.Front, s[8], s[9]
		d.Parent = p
	end
end

function RoomDress.apply(level: Instance, spec: Spec): string
	local structure = assert(level:FindFirstChild("Structure"), "no Structure under " .. level:GetFullName())
	local kit = assert(ServerStorage:FindFirstChild(spec.Name .. "Kit"), "assemble " .. spec.Name .. "Kit first")
	local old = structure:FindFirstChild(spec.Name)
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = spec.Name
	for _, t in kit:GetChildren() do
		if t:IsA("Model") and t.Name:match("^" .. spec.Name) then
			local c = t:Clone()
			c:PivotTo(CFrame.identity)
			c.Parent = m
		end
	end
	local props = #m:GetChildren()
	BunkerDress.look(m)
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false -- the boxes do the colliding
			spec.Tone(p)
			if p.Name:find("Walls") or p.Name:find("Ceiling") or p.Name:find("Ground") or p.Name:find("Counter") then
				p.CastShadow = false -- flat on its wall or floor: the wall behind already casts, and each caster is a draw call
			end
		end
	end
	RoomDress.colliders(m, spec)
	lamps(m, spec)
	text(m, spec)
	stains(m, spec)
	m.Parent = structure
	return ("%d props, %d parts"):format(props, #m:GetDescendants())
end

return RoomDress
