-- Area-weapon visuals from the server's "WeaponFX" remote (Lane A decides every hit; this only draws them):
--   Projectile {id, gun, shooter, origin, vel, gravity}: the round flies the same ballistic arc the server steps
--   Explode {id, gun, pos, radius}: layered blast (Thumper), violet specimen burst (Nova), sedative gas (Lullaby)
--   Dud {id, gun, pos}: a puff and a clink
--   Arc {gun, shooter, points, bodies}: lightning muzzle -> zombie -> zombie, hop by hop; every body stays electrified
--   Gust {gun, shooter, origin, dir, range, deg}: a cone of air streaks and dust (Gale)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Parent.Net)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Surface = require(game:GetService("ReplicatedStorage").Shared.Modules.Surface)
local Fx = require(script.Parent.Fx)
local GunFX = require(script.Parent.GunFX)
local Lightning = require(script.Parent.Lightning)
local Sfx = require(script.Parent.Sfx)
local Others = require(script.Parent.Others)
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Config.Weapons)

local WeaponFX = {}

local ARC = Color3.fromRGB(44, 140, 255)
local PLASMA = Color3.fromRGB(150, 84, 255)
local PALE = Color3.fromRGB(236, 214, 255)
local STREAK_TEX, SMOKE_TEX, FLARE_TEX, RING_TEX = "rbxassetid://16171607099", "rbxassetid://13013256540", "rbxassetid://10598374841", "rbxassetid://14674845469"
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
local ANY = NumberRange.new(0, 360)
local ALL = Vector2.new(180, 180)
local rng = Random.new()

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end
local function colors(...)
	local list, n = {}, select("#", ...)
	for i = 1, n do
		list[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), (select(i, ...)))
	end
	return ColorSequence.new(list)
end

local ARC_KIT, NOVA_KIT = Lightning.kit(ARC), Lightning.kit(PLASMA)

-- Thumper: flash -> fireball flipbooks -> black smoke column, a dust skirt along the ground, sparks, embers, a shock ring
local T = {
	flash = Fx.emitter({ Texture = FLARE_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(Color3.fromRGB(255, 232, 190)),
		Size = keys(0, 7, 1, 2), Transparency = keys(0, 0.1, 1, 1), Lifetime = NumberRange.new(0.06, 0.09), Speed = NumberRange.new(0, 0), Rotation = ANY }),
	fire = Fx.emitter({ Texture = "rbxassetid://17703378809", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.75, LightInfluence = 0, Brightness = 1.3,
		Color = colors(Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 150, 56), Color3.fromRGB(120, 48, 20)), Size = keys(0, 4, 0.3, 8, 1, 9.5), Transparency = keys(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.45, 0.75), Speed = NumberRange.new(3, 9), SpreadAngle = ALL, Drag = 4, Rotation = ANY, RotSpeed = NumberRange.new(-60, 60) }),
	flame = Fx.emitter({ Texture = "rbxassetid://13344777062", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.8, LightInfluence = 0, Brightness = 1.6,
		Size = keys(0, 2.5, 1, 4.5), Transparency = keys(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(6, 13), SpreadAngle = Vector2.new(75, 75),
		Drag = 3, Rotation = NumberRange.new(-25, 25) }),
	smoke = Fx.emitter({ Texture = "rbxassetid://126533699507957", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
		Color = colors(Color3.fromRGB(120, 78, 48), Color3.fromRGB(48, 45, 43), Color3.fromRGB(34, 33, 33)), Size = keys(0, 3, 0.3, 7, 1, 11), Transparency = keys(0, 0.15, 0.5, 0.45, 1, 1),
		Lifetime = NumberRange.new(1.8, 3), Speed = NumberRange.new(4, 11), SpreadAngle = Vector2.new(80, 80), Drag = 3, Acceleration = Vector3.new(0, 4, 0), Rotation = ANY, RotSpeed = NumberRange.new(-25, 25) }),
	skirt = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(120, 110, 98)),
		Size = keys(0, 1.5, 1, 5), Transparency = keys(0, 0.35, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(24, 34), SpreadAngle = Vector2.new(0, 180), Drag = 5,
		EmissionDirection = Enum.NormalId.Front, Rotation = ANY }),
	sparks = Fx.emitter({ Texture = STREAK_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = colors(Color3.fromRGB(255, 240, 200), Color3.fromRGB(255, 130, 40)),
		Size = keys(0, 0.26, 1, 0), Squash = NumberSequence.new(1.9), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90), Lifetime = NumberRange.new(0.35, 0.9), Speed = NumberRange.new(30, 62),
		SpreadAngle = Vector2.new(80, 80), Drag = 2, Acceleration = Vector3.new(0, -50, 0) }),
	embers = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0, Color = colors(Color3.fromRGB(255, 200, 110), Color3.fromRGB(200, 50, 12)),
		Size = keys(0, 0.16, 1, 0), Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(5, 14), SpreadAngle = Vector2.new(70, 70), Drag = 2.5, Acceleration = Vector3.new(0, 2, 0) }),
	ring = Fx.emitter({ Texture = RING_TEX, LightEmission = 0.8, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 206, 150)), Size = keys(0, 1, 1, 22), Transparency = keys(0, 0.25, 1, 1),
		Lifetime = NumberRange.new(0.3, 0.36), Speed = NumberRange.new(0.02, 0.02), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = ANY }),
	trail = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 0.9, Color = ColorSequence.new(Color3.fromRGB(150, 146, 140)),
		Size = keys(0, 0.25, 1, 1.1), Transparency = keys(0, 0.4, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0.2, 0.8), SpreadAngle = ALL, Rotation = ANY, Rate = 90 }),
	glow = Fx.emitter({ Texture = FLARE_TEX, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 160, 70)), Size = NumberSequence.new(0.8), Transparency = NumberSequence.new(0.3),
		Lifetime = NumberRange.new(0.05, 0.07), Speed = NumberRange.new(0, 0), Rate = 60, Rotation = ANY, LockedToPart = true }),
}

-- Nova: a violet spore bolt. In flight: pulsing core + crackle + swirling motes; on impact it snaps inward, then bursts.
local N = {
	core = Fx.emitter({ Texture = FLARE_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(PALE, PLASMA), Size = keys(0, 2.2, 1, 1.2), Transparency = keys(0, 0.1, 1, 0.6),
		Lifetime = NumberRange.new(0.06, 0.1), Speed = NumberRange.new(0, 0), Rate = 55, Rotation = ANY, LockedToPart = true }),
	crackle = Fx.emitter({ Texture = "rbxassetid://13780092154", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(PALE, PLASMA),
		Size = keys(0, 1, 1, 1.5), Lifetime = NumberRange.new(0.16, 0.26), Speed = NumberRange.new(0, 0), Rate = 24, Rotation = ANY, LockedToPart = true }),
	motes = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0, Color = colors(PALE, PLASMA, Color3.fromRGB(70, 20, 120)), Size = keys(0, 0.35, 1, 0),
		Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(1, 4), SpreadAngle = ALL, Drag = 2, Rate = 110 }),
	wake = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.7, LightInfluence = 0, Color = colors(Color3.fromRGB(190, 120, 255), Color3.fromRGB(70, 24, 130)),
		Size = keys(0, 0.5, 1, 1.4), Transparency = keys(0, 0.5, 1, 1), Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(0.2, 0.8), SpreadAngle = ALL, Rate = 45, Rotation = ANY }),
	suck = Fx.emitter({ Texture = STREAK_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(PALE, PLASMA), Size = keys(0, 0, 1, 0.28), Squash = NumberSequence.new(1.7),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90), Lifetime = NumberRange.new(0.12, 0.16), Speed = NumberRange.new(-26, -18), SpreadAngle = ALL }),
	flash = Fx.emitter({ Texture = FLARE_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(PALE), Size = keys(0, 9, 1, 1), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.1, 0.14), Speed = NumberRange.new(0, 0), Rotation = ANY }),
	ring = Fx.emitter({ Texture = RING_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(PALE, PLASMA), Size = keys(0, 0.5, 1, 13), Transparency = keys(0, 0.05, 1, 1),
		Lifetime = NumberRange.new(0.26, 0.34), Speed = NumberRange.new(0.02, 0.02), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = ANY }),
	halo = Fx.emitter({ Texture = "rbxassetid://112751320641739", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(PALE, PLASMA),
		Size = keys(0, 4, 1, 9), Transparency = keys(0, 0, 1, 0.6), Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(0, 0), Rotation = ANY }),
	cloud = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.55, LightInfluence = 0.1,
		Color = colors(Color3.fromRGB(214, 160, 255), Color3.fromRGB(120, 60, 210), Color3.fromRGB(38, 14, 70)), Size = keys(0, 2, 0.3, 4.4, 1, 6.5), Transparency = keys(0, 0.15, 0.6, 0.5, 1, 1),
		Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(5, 12), SpreadAngle = ALL, Drag = 5, Rotation = ANY, RotSpeed = NumberRange.new(-60, 60) }),
	shards = Fx.emitter({ Texture = STREAK_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = colors(Color3.new(1, 1, 1), PLASMA), Size = keys(0, 0.3, 1, 0), Squash = NumberSequence.new(1.9),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90), Lifetime = NumberRange.new(0.25, 0.55), Speed = NumberRange.new(18, 38), SpreadAngle = ALL, Drag = 4 }),
	spores = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0, Color = colors(PALE, PLASMA, Color3.fromRGB(60, 18, 110)), Size = keys(0, 0.3, 0.6, 0.22, 1, 0),
		Lifetime = NumberRange.new(1, 2.2), Speed = NumberRange.new(2, 7), SpreadAngle = ALL, Drag = 2.5, Acceleration = Vector3.new(0, 1.6, 0), RotSpeed = NumberRange.new(-90, 90) }),
}

-- THE LULLABY: a slim dart with a pale-green trail; the vial bursts in a glassy pop, then a sedative cloud swells and
-- hangs over the spot while the server's gas works (Services/Sedate, Cloud s). Sleepers breathe out pale motes.
local SEDATE, SEDATE_DIM = Color3.fromRGB(150, 205, 165), Color3.fromRGB(70, 96, 78)
local L = {
	flash = Fx.emitter({ Texture = FLARE_TEX, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(225, 245, 230)),
		Size = keys(0, 4, 1, 1), Transparency = keys(0, 0.2, 1, 1), Lifetime = NumberRange.new(0.06, 0.09), Speed = NumberRange.new(0, 0), Rotation = ANY }),
	glass = Fx.emitter({ Texture = STREAK_TEX, LightEmission = 0.8, LightInfluence = 0.2, Brightness = 2, Color = colors(Color3.new(1, 1, 1), SEDATE),
		Size = keys(0, 0.18, 1, 0), Squash = NumberSequence.new(1.6), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
		Lifetime = NumberRange.new(0.2, 0.45), Speed = NumberRange.new(14, 30), SpreadAngle = ALL, Drag = 3, Acceleration = Vector3.new(0, -30, 0) }),
	burst = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.15, LightInfluence = 0.7,
		Color = colors(Color3.fromRGB(150, 225, 165), SEDATE, SEDATE_DIM), Size = keys(0, 3, 0.4, 8, 1, 11), Transparency = keys(0, 0.12, 0.6, 0.45, 1, 1),
		Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(6, 13), SpreadAngle = ALL, Drag = 3.5, Acceleration = Vector3.new(0, 0.6, 0), Rotation = ANY, RotSpeed = NumberRange.new(-30, 30) }),
	ring = Fx.emitter({ Texture = RING_TEX, LightEmission = 0.6, LightInfluence = 0.2, Color = ColorSequence.new(SEDATE), Size = keys(0, 1, 1, 18), Transparency = keys(0, 0.45, 1, 1),
		Lifetime = NumberRange.new(0.4, 0.5), Speed = NumberRange.new(0.02, 0.02), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = ANY }),
	-- the hanging cloud: slow fat puffs anywhere in the gassed volume (Rate set per cloud), thinning out at the end
	hang = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.15, LightInfluence = 0.7,
		Color = colors(Color3.fromRGB(125, 205, 145), Color3.fromRGB(118, 160, 128)), Size = keys(0, 3, 0.5, 6.5, 1, 8), Transparency = keys(0, 1, 0.25, 0.62, 0.7, 0.7, 1, 1),
		Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.3, 1.2), SpreadAngle = ALL, Drag = 1, Rotation = ANY, RotSpeed = NumberRange.new(-12, 12) }),
	breath = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 0.6, LightInfluence = 0.3, Color = ColorSequence.new(Color3.fromRGB(215, 240, 220), SEDATE),
		Size = keys(0, 0.22, 1, 0), Transparency = keys(0, 0.2, 1, 1), Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(0.5, 1.1), SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, 0.8, 0), Rate = 4, EmissionDirection = Enum.NormalId.Top }),
	trail = Fx.emitter({ Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 0.8, Color = ColorSequence.new(SEDATE),
		Size = keys(0, 0.15, 1, 0.7), Transparency = keys(0, 0.55, 1, 1), Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(0.1, 0.5), SpreadAngle = ALL, Rotation = ANY, Rate = 60 }),
}

local SINGE = Fx.emitter({
	Texture = SMOKE_TEX, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(70, 70, 75)),
	Size = keys(0, 0.6, 1, 2.2), Transparency = keys(0, 0.5, 1, 1), Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(1, 2.5), SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(0, 2.5, 0), Rotation = ANY,
})
local GUST = Fx.emitter({
	LightInfluence = 0.6, Color = ColorSequence.new(Color3.fromRGB(210, 215, 220)), Size = keys(0, 0.4, 1, 2.6), Transparency = keys(0, 0.55, 1, 1),
	Lifetime = NumberRange.new(0.35, 0.6), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-1.5), Drag = 4,
})

local flying = {} -- projectile id -> { part, conn }

local function light(pos, color, range, brightness, time)
	local a = Instance.new("Attachment")
	a.Parent = Fx.host
	a.WorldPosition = pos
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = a
	TweenService:Create(l, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	task.delay(time + 0.1, a.Destroy, a)
end

-- a kick that falls off with distance
local function shake(pos, reach, power)
	local k = math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / reach, 0, 1) ^ 1.5 * power
	if k > 0.02 then
		FirstPerson.kick(-5 * k, (rng:NextNumber() - 0.5) * 5 * k, (rng:NextNumber() - 0.5) * 6 * k)
	end
end

-- the floor under a blast: a scorch on it (only where marks may sit), and its normal for the rings
local function ground(pos, size, color)
	local rp = RaycastParams.new()
	rp.CollisionGroup = "Shot"
	rp.FilterDescendantsInstances = { Fx.folder, workspace:FindFirstChild("Zombies") }
	local hit = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, -5, 0), rp)
	if hit and Surface.marks(hit.Instance) then
		Fx.disc(hit.Position, hit.Normal, size, color, 18, hit.Instance)
	end
	return hit and hit.Position + hit.Normal * 0.15 or nil
end

local function round(gun)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local half = gun == "Nova" and 0.3 or 0.1
	a0.Position, a1.Position = Vector3.new(0, half, 0), Vector3.new(0, -half, 0)
	a0.Parent, a1.Parent = p, p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.FaceCamera = true
	trail.Parent = p
	if gun == "Nova" then
		p.Shape, p.Size = Enum.PartType.Ball, Vector3.one * 0.42
		p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(176, 130, 255)
		trail.Lifetime, trail.LightEmission, trail.LightInfluence = 0.16, 1, 0
		trail.Color = ColorSequence.new(PALE, PLASMA)
		trail.Transparency, trail.WidthScale = NumberSequence.new(0.1, 1), NumberSequence.new(1, 0.1)
		for _, name in { "core", "crackle", "motes", "wake" } do
			local e = N[name]:Clone()
			e.Enabled = true
			e.Parent = p
		end
	elseif gun == "Lullaby" then
		-- a slim steel dart, a pale-green tip, a thin sedative wake
		p.Size, p.Color, p.Material = Vector3.new(0.07, 0.07, 0.55), Color3.fromRGB(96, 102, 108), Enum.Material.Metal
		a0.Position, a1.Position = Vector3.new(0, 0.035, 0), Vector3.new(0, -0.035, 0)
		trail.Lifetime, trail.LightEmission, trail.LightInfluence = 0.2, 0.4, 0.6
		trail.Color = ColorSequence.new(Color3.fromRGB(215, 240, 220), SEDATE)
		trail.Transparency, trail.WidthScale = NumberSequence.new(0.35, 1), NumberSequence.new(1, 0.4)
		local e = L.trail:Clone()
		e.Enabled = true
		e.Parent = p
	elseif gun == "Quarrel" then
		-- a slim dark crossbow bolt (explosive head glows faintly), a thin quick streak, no smoke
		p.Size, p.Color, p.Material = Vector3.new(0.05, 0.05, 0.75), Color3.fromRGB(40, 38, 34), Enum.Material.SmoothPlastic
		a0.Position, a1.Position = Vector3.new(0, 0.025, 0), Vector3.new(0, -0.025, 0)
		trail.Lifetime, trail.LightInfluence = 0.12, 1
		trail.Color = ColorSequence.new(Color3.fromRGB(170, 166, 158))
		trail.Transparency, trail.WidthScale = NumberSequence.new(0.6, 1), NumberSequence.new(1, 0.3)
	else
		p.Size, p.Color, p.Material = Vector3.new(0.2, 0.2, 0.36), Color3.fromRGB(62, 66, 54), Enum.Material.SmoothPlastic
		trail.Lifetime, trail.LightInfluence = 0.3, 1
		trail.Color = ColorSequence.new(Color3.fromRGB(150, 146, 140))
		trail.Transparency, trail.WidthScale = NumberSequence.new(0.55, 1), NumberSequence.new(0.6, 2)
		for _, name in { "trail", "glow" } do
			local e = T[name]:Clone()
			e.Enabled = true
			e.Parent = p
		end
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = gun == "Nova" and PLASMA or gun == "Lullaby" and SEDATE or Color3.fromRGB(255, 160, 70),
		gun == "Nova" and 10 or (gun == "Quarrel" or gun == "Lullaby") and 3 or 6, gun == "Nova" and 1.4 or (gun == "Quarrel" or gun == "Lullaby") and 0.6 or 1.2
	l.Parent = p
	p.Parent = Fx.folder
	return p
end

local handlers = {}

function handlers.Projectile(ev)
	local p = round(ev.gun)
	local start, origin, vel, g = os.clock(), ev.origin, ev.vel, ev.gravity or 0
	-- your own round leaves the drawn muzzle and slides onto the real path
	-- (a teammate's leaves THEIR drawn gun: FX/Others)
	local mine = ev.shooter == Players.LocalPlayer and GunFX.muzzleAt() or Others.muzzle(ev.shooter)
	local shift = mine and (mine - origin) or Vector3.zero
	local item = { part = p }
	item.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local pos = origin + vel * t + Vector3.new(0, -0.5 * g * t * t, 0) + shift * math.max(0, 1 - t * 6)
		local dir = vel + Vector3.new(0, -g * t, 0)
		p.CFrame = CFrame.lookAt(pos, pos + dir)
		if t > 6 then -- the server's event never came: let it go
			item.conn:Disconnect()
			p:Destroy()
			flying[ev.id] = nil
		end
	end)
	flying[ev.id] = item
	-- the shooter already heard it from the gun (FX/GunFX), everyone else hears it here
	if ev.shooter ~= Players.LocalPlayer then
		Sfx.play(ev.gun == "Nova" and "NovaFire" or ev.gun == "Quarrel" and "QuarrelFire" or ev.gun == "Lullaby" and "LullabyFire" or "ThumperFire", origin)
	end
end

local function land(id)
	local item = flying[id]
	if item then
		item.conn:Disconnect()
		item.part:Destroy()
		flying[id] = nil
	end
end

-- chips of the floor thrown out of a blast
local function chunks(pos)
	for _ = 1, 9 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.15, 0.5), rng:NextNumber(0.1, 0.25), rng:NextNumber(0.15, 0.45))
		p.Color, p.Material = Color3.fromRGB(70, 66, 60), Enum.Material.Concrete
		p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		p.CFrame = CFrame.new(pos + rng:NextUnitVector() * 0.6) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.Parent = Fx.folder
		p.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-26, 26), rng:NextNumber(18, 40), rng:NextNumber(-26, 26))
		p.AssemblyAngularVelocity = rng:NextUnitVector() * 18
		task.delay(rng:NextNumber(1.6, 2.6), p.Destroy, p)
	end
end

-- THE LULLABY's vial bursts: a glassy pop, a swelling cloud, then the gas hangs over the spot for the cloud's time
local function sedate(pos: Vector3)
	local c = Weapons.Lullaby and Weapons.Lullaby.Sedate or { Radius = 12, Cloud = 5 }
	local up = Vector3.yAxis
	local floor = ground(pos, 3, Color3.fromRGB(40, 52, 44))
	Fx.burst(L.flash, pos, up, 1)
	Fx.burst(L.glass, pos, up, 16)
	Fx.burst(L.burst, pos, up, 26) -- dense at the start: the sleep zone reads at a glance
	if floor then
		Fx.burst(L.ring, floor, up, 1)
	end
	light(pos, SEDATE, c.Radius * 1.6, 1.6, 0.7)
	Sfx.play("LullabyGlass", pos)
	Sfx.play("LullabyHit", pos)
	shake(pos, 30, 0.3)
	-- the hanging cloud: an invisible box the size of the gassed volume emits slow puffs, thins out at the end
	local box = Instance.new("Part")
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency = true, false, false, false, 1
	local r = c.Radius * 0.85 -- close to the sleep radius, so the cloud shows the zone
	box.Size = Vector3.new(r * 2, 3, r * 2)
	box.CFrame = CFrame.new((floor or pos) + Vector3.new(0, 1.8, 0))
	box.Parent = Fx.folder
	local hang = L.hang:Clone()
	hang.Shape, hang.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	hang.Rate = 18 -- thick for the first second and a half, then the lingering haze
	hang.Enabled = true
	task.delay(1.5, function()
		if hang.Rate > 9 then
			hang.Rate = 9
		end
	end)
	hang.Parent = box
	local hiss = Sfx.loop("LullabyGas", box)
	task.delay(c.Cloud - 1.2, function()
		hang.Rate = 3
	end)
	task.delay(c.Cloud, function()
		hang.Enabled = false
		if hiss then
			TweenService:Create(hiss, TweenInfo.new(1), { Volume = 0 }):Play()
		end
	end)
	task.delay(c.Cloud + 3.2, box.Destroy, box)
end

-- sleepers (attr SleepUntil, Services/Sedate) breathe out pale motes until they wake
local sleepers = {}
task.spawn(function()
	while true do
		task.wait(0.25)
		local now = workspace:GetServerTimeNow()
		local folder = workspace:FindFirstChild("Zombies")
		for _, z in folder and folder:GetChildren() or {} do
			if not sleepers[z] and (z:GetAttribute("SleepUntil") or 0) > now + 0.3 then
				local head = z:FindFirstChild("Head")
				if head then
					local e = L.breath:Clone()
					e.Enabled = true
					e.Parent = head
					sleepers[z] = e
				end
			end
		end
		for z, e in sleepers do
			local hum = z.Parent and z:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 or (z:GetAttribute("SleepUntil") or 0) <= now then
				e.Enabled = false
				task.delay(2, e.Destroy, e)
				sleepers[z] = nil
			end
		end
	end
end)

function handlers.Explode(ev)
	land(ev.id)
	local pos, r, up = ev.pos, ev.radius or 8, Vector3.yAxis
	if ev.gun == "Lullaby" then
		sedate(pos)
		return
	end
	if ev.gun == "Nova" then
		-- snaps inward for a beat, then bursts
		Fx.burst(N.suck, pos, up, 22)
		light(pos, PLASMA, r * 2.2, 2.2, 0.6)
		Sfx.play("NovaHit", pos)
		task.delay(0.07, function()
			local floor = ground(pos, r * 0.55, Color3.fromRGB(34, 18, 48))
			Fx.burst(N.flash, pos, up, 2)
			Fx.burst(N.halo, pos, up, 2)
			Fx.burst(N.ring, floor or pos, up, 1)
			Fx.burst(N.cloud, pos, up, 11)
			Fx.burst(N.shards, pos, up, 22)
			Fx.burst(N.spores, pos, up, 26)
			Fx.burst(NOVA_KIT.arcs, pos, up, 4)
			shake(pos, 30, 0.35)
			for _ = 1, 4 do
				local to = pos + rng:NextUnitVector() * r * 0.8
				Lightning.bolt(function()
					return pos, to
				end, { color = PLASMA, time = 0.2, width = 0.6, forks = 1 })
			end
		end)
		return
	end
	local floor = ground(pos, r * 0.7, Color3.fromRGB(20, 18, 17))
	Fx.burst(T.flash, pos, up, 1)
	Fx.burst(T.fire, pos, up, 8)
	Fx.burst(T.flame, pos, up, 5)
	Fx.burst(T.sparks, pos, up, 34)
	Fx.burst(T.embers, pos, up, 22)
	Fx.burst(T.smoke, pos, up, 12)
	if floor then
		Fx.burst(T.ring, floor, up, 1)
		Fx.burst(T.skirt, floor, up, 18)
		chunks(floor)
	end
	light(pos, Color3.fromRGB(255, 176, 96), r * 2.8, 4, 0.5)
	task.delay(0.1, light, pos, Color3.fromRGB(255, 110, 40), r * 2, 1.6, 0.9)
	shake(pos, 55, 1.6)
	if ev.gun == "Quarrel" then
		Sfx.play("QuarrelHit", pos) -- the bolt strikes, then its charge goes off
	end
	Sfx.play("ThumperBoom", pos)
	Sfx.play("Debris", pos)
end

function handlers.Dud(ev)
	land(ev.id)
	Fx.burst(SINGE, ev.pos, Vector3.yAxis, 3)
	Sfx.play("ShellClink", ev.pos)
end

local HOP = 0.055 -- seconds the lightning takes to reach each next body

function handlers.Arc(ev)
	local pts, bodies = ev.points or {}, ev.bodies or {}
	local mine = ev.shooter == Players.LocalPlayer
	if not mine then
		Sfx.play("ArcFire", pts[1])
	end
	-- a bolt end: the drawn muzzle, then each body while it exists (it keeps moving), else the point
	local function at(i)
		if i == 1 then
			return mine and GunFX.muzzleAt() or Others.muzzle(ev.shooter) or pts[1]
		end
		local body = bodies[i - 1]
		local part = body and (body:FindFirstChild("UpperTorso") or body:FindFirstChild("HumanoidRootPart"))
		return part and part:IsDescendantOf(workspace) and part.Position or pts[i]
	end
	for i = 1, #pts - 1 do
		task.delay((i - 1) * HOP, function()
			local from = i == 1 and 1 or i
			Lightning.bolt(function()
				return at(from), at(i + 1)
			end, { color = ARC, time = i == 1 and 0.42 or 0.5, width = i == 1 and 1.25 or math.max(0.65, 1.1 - i * 0.06), lamp = i == 1 })
			local pos = at(i + 1)
			local body = bodies[i]
			Fx.burst(ARC_KIT.flare, pos, Vector3.yAxis, 1)
			Fx.burst(ARC_KIT.forks, pos, Vector3.yAxis, 5)
			Fx.burst(ARC_KIT.sparks, pos, Vector3.yAxis, 14)
			if i <= 3 then
				light(pos, ARC, 10, 1.4, 0.35)
			end
			if i <= 6 then
				Sfx.play("ArcZap", pos)
			end
			if body and body:IsDescendantOf(workspace) then
				Fx.burst(ARC_KIT.smoke, pos, Vector3.yAxis, 3)
				Lightning.body(body, ARC_KIT, ARC, 1.1)
			else
				ground(pos, 1.2, Color3.fromRGB(22, 24, 28))
			end
		end)
	end
	if mine and #bodies > 0 then
		shake(workspace.CurrentCamera.CFrame.Position, 10, 0.25)
	end
end

function handlers.Gust(ev)
	local origin, dir = Others.muzzle(ev.shooter) or ev.origin, ev.dir.Unit
	if ev.shooter ~= Players.LocalPlayer then
		Sfx.play("GaleFire", origin)
	end
	-- streaks fan out along the cone, dust kicks up where it reaches the ground
	local spread = (ev.deg or 30) / 2
	local emitter = GUST:Clone()
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Speed = NumberRange.new((ev.range or 30) * 1.6, (ev.range or 30) * 2.4)
	local att = Instance.new("Attachment")
	att.Parent = workspace.Terrain
	att.WorldCFrame = CFrame.lookAt(origin, origin + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	emitter.Parent = att
	emitter:Emit(40)
	task.delay(1, att.Destroy, att)
end

function WeaponFX.start()
	-- the first blast of a match had no fire: its textures were still loading (a background job after the priority set)
	require(script.Parent.Parent.Preload).later("weaponfx", function()
		local list = {}
		for _, set in { T, N, ARC_KIT, L } do
			for _, e in set do
				table.insert(list, e)
			end
		end
		game:GetService("ContentProvider"):PreloadAsync(list)
	end, 2)
	Net.on("WeaponFX", function(ev)
		local fn = type(ev) == "table" and handlers[ev.kind]
		if fn then
			fn(ev)
		end
	end)
end

return WeaponFX
