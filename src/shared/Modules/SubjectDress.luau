-- Map 3's Subject (user 2026-12-18: "Map 3's real crawler: yellow hazmat, cracked visor, gas-mask hose, blocky like the
-- Map 1 zombies, Neon for glowing bits"): a dress over a baked zombie body (ReplicatedStorage.Models.Zombies.Runner: invisible
-- hit boxes, the look as visible children). Shared so the vault ending (client) and the gameplay type (Zombie/Rig, later)
-- dress it the same way. Every piece welded to its hit box, never collides or takes a ray.
--   suit: the body's clothes + skin recoloured hazmat yellow (grimy, a shade per part), gloves + boots black rubber, tape
--   bands at the wrists + ankles, a zip down the chest, a green Neon status lamp | head: a hood shell (open in front), a dark
--   visor in a rubber frame with a crack across it and a corner broken out, the eyes behind it sickly green Neon | mask: a
--   respirator block under the visor, a filter can on one cheek, a ribbed hose round to an air tank on the back.
local SubjectDress = {}

local rad = math.rad
local YELLOW = Color3.fromRGB(188, 150, 34) -- (206,168,36 blew out under the torch)
local RUBBER = Color3.fromRGB(30, 30, 28)
local GRIME = Color3.fromRGB(70, 60, 40)
local VISOR = Color3.fromRGB(26, 34, 34)
local CRACK = Color3.fromRGB(196, 206, 204)
local EYE = Color3.fromRGB(150, 255, 90)
local STEEL = Color3.fromRGB(92, 96, 98)

local function add(host: BasePart, size: Vector3, off: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?, name: string?): Part
	local p = Instance.new("Part")
	p.Name = name or "Hazmat"
	p.Size = size
	p.Shape = shape or Enum.PartType.Block
	p.CFrame = host.CFrame * off
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = math.max(size.X, size.Y, size.Z) > 0.5
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = host, p
	w.Parent = p
	p.Parent = host
	return p
end

local SUIT = { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }
local RUBBERS = { "LeftHand", "RightHand", "LeftFoot", "RightFoot" }

function SubjectDress.apply(model: Model)
	local rng = Random.new(7)
	-- the suit: every visible piece on the body goes yellow (bone + claws stay: they've torn through), the dark wet bits go
	-- to grime (no red: lessons/vfx)
	for _, name in SUIT do
		local host = model:FindFirstChild(name)
		if host then
			for _, d in host:GetChildren() do
				if d:IsA("BasePart") and d.Transparency < 1 and not d.Name:match("Bone") and not d.Name:match("Ulna") and d.Color:ToHex() ~= "b0a68c" then
					local dark = d.Color.R > d.Color.G * 1.6 -- the torn flesh / blood tones
					d.Color = if dark then GRIME else YELLOW:Lerp(GRIME, rng:NextNumber(0.02, 0.16))
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		end
	end
	for _, name in RUBBERS do
		local host = model:FindFirstChild(name)
		if host then
			for _, d in host:GetChildren() do
				if d:IsA("BasePart") and d.Transparency < 1 and not d.Name:match("Claw") then
					d.Color, d.Material = RUBBER, Enum.Material.SmoothPlastic
				end
			end
		end
	end
	-- tape at the cuffs + ankles
	for _, pair in { { "LeftLowerArm", -0.38 }, { "RightLowerArm", -0.38 }, { "LeftLowerLeg", -0.4 }, { "RightLowerLeg", -0.4 } } do
		local host = model:FindFirstChild(pair[1]) :: BasePart?
		if host then
			local s = host.Size
			add(host, Vector3.new(s.X * 1.08, 0.16, s.Z * 1.08), CFrame.new(0, pair[2] * s.Y, 0), RUBBER)
		end
	end
	-- the chest: a zip, a status lamp (Neon), a stencil-free hazard patch
	local chest = model:FindFirstChild("UpperTorso") :: BasePart?
	if chest then
		local s = chest.Size
		local front = -s.Z / 2 - 0.03
		add(chest, Vector3.new(0.08, s.Y * 0.85, 0.06), CFrame.new(0.12, -0.02, front), RUBBER)
		add(chest, Vector3.new(0.22, 0.14, 0.08), CFrame.new(-s.X * 0.28, s.Y * 0.28, front), RUBBER)
		add(chest, Vector3.new(0.12, 0.08, 0.05), CFrame.new(-s.X * 0.28, s.Y * 0.28, front - 0.04), EYE, Enum.Material.Neon, nil, "StatusLamp")
		add(chest, Vector3.new(0.34, 0.34, 0.05), CFrame.new(s.X * 0.3, s.Y * 0.18, front) * CFrame.Angles(0, 0, rad(45)), Color3.fromRGB(28, 26, 22))
		add(chest, Vector3.new(0.24, 0.24, 0.06), CFrame.new(s.X * 0.3, s.Y * 0.18, front - 0.01) * CFrame.Angles(0, 0, rad(45)), Color3.fromRGB(214, 176, 40))
		-- the air tank on the back: a capsule on two straps, a valve on top
		local back = s.Z / 2 + 0.32
		local tank = add(chest, Vector3.new(1.25, 0.62, 0.62), CFrame.new(0, -0.05, back) * CFrame.Angles(0, 0, rad(90)), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder, "Tank")
		add(chest, Vector3.new(0.2, 0.26, 0.2), CFrame.new(0, 0.66, back), RUBBER, nil, Enum.PartType.Cylinder)
		for _, x in { -0.42, 0.42 } do
			add(chest, Vector3.new(0.16, s.Y * 1.02, s.Z + 0.08), CFrame.new(x, 0, 0), RUBBER)
		end
		local _ = tank
	end
	-- the head: the face goes into a hood; the eyes stay, glowing behind the visor
	local head = model:FindFirstChild("Head") :: BasePart?
	if head then
		local hs = head.Size
		for _, d in head:GetChildren() do
			if d:IsA("BasePart") then
				if d.Name:match("Eye$") then
					d.Color, d.Material = EYE, Enum.Material.Neon
				else
					d.Transparency = 1
				end
			end
		end
		local W, H, D = hs.X * 1.22, hs.Y * 1.26, hs.Z * 1.22
		local t = 0.12
		-- hood shell: back, sides, top, a chin skirt (open in front where the visor sits)
		add(head, Vector3.new(W, H, t), CFrame.new(0, 0.05, D / 2 - t / 2), YELLOW)
		for sx = -1, 1, 2 do
			add(head, Vector3.new(t, H, D), CFrame.new(sx * (W / 2 - t / 2), 0.05, 0), YELLOW:Lerp(GRIME, 0.08))
		end
		add(head, Vector3.new(W, t, D), CFrame.new(0, 0.05 + H / 2 - t / 2, 0), YELLOW:Lerp(GRIME, 0.04))
		add(head, Vector3.new(W, H * 0.3, t), CFrame.new(0, 0.05 - H * 0.35, -D / 2 + t / 2), YELLOW:Lerp(GRIME, 0.12))
		-- the visor: a rubber frame, the dark glass, the crack, a corner broken out
		local vz = -D / 2 + 0.04
		local vw, vh = W - 2 * t, H * 0.52
		local vy = 0.05 + H * 0.14
		add(head, Vector3.new(vw + 0.08, 0.1, 0.12), CFrame.new(0, vy + vh / 2, vz), RUBBER)
		add(head, Vector3.new(vw + 0.08, 0.1, 0.12), CFrame.new(0, vy - vh / 2, vz), RUBBER)
		for sx = -1, 1, 2 do
			add(head, Vector3.new(0.1, vh, 0.12), CFrame.new(sx * vw / 2, vy, vz), RUBBER)
		end
		local glass = add(head, Vector3.new(vw, vh, 0.04), CFrame.new(0, vy, vz + 0.02), VISOR, Enum.Material.Glass, nil, "Visor")
		glass.Transparency = 0.5 -- (the green eyes read through it)
		glass.Reflectance = 0.15
		for _, c in { { -0.05, 0.08, 0.5, 28 }, { 0.16, -0.02, 0.34, -40 }, { -0.22, -0.06, 0.26, 70 }, { 0.05, 0.16, 0.2, -12 } } do
			add(head, Vector3.new(c[3], 0.025, 0.02), CFrame.new(c[1], vy + c[2], vz - 0.01) * CFrame.Angles(0, 0, rad(c[4])), CRACK, Enum.Material.SmoothPlastic, nil, "Crack")
		end
		add(head, Vector3.new(0.2, 0.16, 0.05), CFrame.new(vw / 2 - 0.14, vy + vh / 2 - 0.12, vz - 0.005) * CFrame.Angles(0, 0, rad(20)), Color3.fromRGB(8, 10, 10), nil, nil, "Hole")
		-- the respirator under the visor, a filter can on its cheek, the ribbed hose round to the tank
		local my = vy - vh / 2 - 0.2
		add(head, Vector3.new(0.6, 0.36, 0.3), CFrame.new(0, my, -D / 2 - 0.05), RUBBER)
		add(head, Vector3.new(0.26, 0.2, 0.08), CFrame.new(0, my - 0.02, -D / 2 - 0.22), STEEL, Enum.Material.Metal)
		local can = CFrame.new(-0.4, my - 0.04, -D / 2 - 0.08) * CFrame.Angles(0, rad(-35), 0)
		add(head, Vector3.new(0.24, 0.36, 0.36), can * CFrame.Angles(0, rad(90), 0), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder, "Filter")
		add(head, Vector3.new(0.06, 0.38, 0.38), can * CFrame.new(0, 0, -0.13) * CFrame.Angles(0, rad(90), 0), RUBBER, nil, Enum.PartType.Cylinder)
		-- the hose: rings along a curve from the right of the mask, down past the jaw, over the shoulder to the tank
		if chest then
			local a = head.CFrame * Vector3.new(0.34, my - 0.1, -D / 2 - 0.02)
			local b = chest.CFrame * Vector3.new(0.55, chest.Size.Y * 0.45, chest.Size.Z / 2 + 0.3)
			local mid = (chest.CFrame * Vector3.new(0.78, chest.Size.Y * 0.58, -0.1))
			local last = a
			for k = 1, 9 do
				local u = k / 9
				local p = (1 - u) ^ 2 * a + 2 * (1 - u) * u * mid + u ^ 2 * b
				local d = (p - last)
				local ring = Instance.new("Part")
				ring.Name, ring.Shape, ring.Size = "Hose", Enum.PartType.Cylinder, Vector3.new(d.Magnitude + 0.04, 0.2, 0.2)
				ring.CFrame = CFrame.lookAt((p + last) / 2, p) * CFrame.Angles(0, rad(90), 0)
				ring.Color, ring.Material = if k % 2 == 0 then RUBBER else Color3.fromRGB(46, 46, 42), Enum.Material.SmoothPlastic
				ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.Massless, ring.CastShadow = false, false, false, true, false
				local host = if u < 0.35 then head else chest
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = host, ring
				w.Parent = ring
				ring.Parent = host
				last = p
			end
		end
	end
	model:SetAttribute("Dressed", "Subject")
end

return SubjectDress
