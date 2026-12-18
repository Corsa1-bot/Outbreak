-- The Vault Antechamber's air (Build/LabZ1, maps/Lab/lab_z1.py; user 2026-12-17: "add vfx in the room like a mist of some
-- sort also remember our particles", "add the rest of what is needed like vfx and mist"). Client only, built from the
-- room's own numbers (the place streams: nothing here waits on map parts), on only while the camera is near the vault end.
-- Layers (lessons/vfx): low floor fog in the bay + cold air rolling out of the jammed outer door, the decon mist hanging in
-- the airlock, three nozzles still hissing, vapour rising out of the sump through the grating, dust that only shows in a
-- light (the torch), slow drips, a split conduit by the outer door spitting pooled Trail sparks (never a shower), and ONE
-- wall-mounted rotating red beacon over the outer door with two soft shafts. Cold vapour LightInfluence <= 0.15.
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)

local LabZ1FX = {}

local F = -46
local TEX = {
	mist = "rbxassetid://80766095500800", -- World/Mist's soft puffs (Grid2x2)
	ash = "rbxassetid://74722404292384", -- torn flakes: tiny = dust
	shaft = "rbxassetid://80374982610574",
	streak = "rbxassetid://16171607099", -- a vertical needle (VelocityParallel): a falling drop
}
local COLD = Color3.fromRGB(150, 160, 170)
local RED = Color3.fromRGB(255, 42, 30)
local ZONE = { x = 50, y = -14, z0 = 95, z1 = 260 } -- the camera is at the vault end of Sub-Level B or inside
local BEACON = Vector3.new(0, -27.4, 151.45) -- the dome over the outer door, its wall faces -Z
local SPARK_AT = Vector3.new(-9.55, -43.7, 150.85) -- the split conduit under the outer door's interlock
local SPIN = 1.1 -- beacon turns a second

local folder: Folder?
local emitters: { ParticleEmitter } = {}
local beacon: { parts: { BasePart }, t: number }?
local active = false

local function seq(...)
	local a, out = { ... }, {}
	for i = 1, #a, 2 do
		table.insert(out, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(out)
end

local function holder(name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = name, size, cf, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end

local function emitter(p: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = p
	table.insert(emitters, e)
	return e
end

-- a box of air: size studs, centre at, emitting up/out by its CFrame
local function box(name: string, at: Vector3, size: Vector3, props: { [string]: any }, cf: CFrame?): ParticleEmitter
	local p = holder(name, cf or CFrame.new(at), size)
	props.Shape, props.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	return emitter(p, props)
end

local function build()
	folder = Instance.new("Folder")
	folder.Name = "LabZ1FX"
	folder.Parent = workspace
	local mist = {
		Texture = TEX.mist, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = ColorSequence.new(COLD), LightInfluence = 0.15, LightEmission = 0, Rotation = NumberRange.new(0, 360),
	}
	local function with(extra)
		local t = table.clone(mist)
		for k, v in extra do
			t[k] = v
		end
		return t
	end
	-- 1 floor fog: flat sheets lying on the bay floor (VelocityPerpendicular + a tiny up speed)
	box("BayFog", Vector3.new(0, F + 0.25, 140), Vector3.new(44, 0.2, 22), with({ -- (v3 room: bay 48 x 24.5)
		Size = seq(0, 7, 1, 11), Transparency = seq(0, 1, 0.25, 0.74, 0.75, 0.8, 1, 1), Lifetime = NumberRange.new(9, 13), Rate = 7, -- (Play: v2 .8 invisible; v3 room rate 18 = a white wall)
		Speed = NumberRange.new(0.05, 0.15), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		RotSpeed = NumberRange.new(-6, 6), Acceleration = Vector3.new(0.05, 0, -0.04),
	}))
	-- 2 the cold rolling out through the gap of the jammed outer door (x -4 .. 1.4), low, toward the vault
	box("DoorSpill", Vector3.new(-1.3, F + 0.6, 152.8), Vector3.new(10, 1, 0.6), with({
		Size = seq(0, 1.5, 1, 6), Transparency = seq(0, 1, 0.2, 0.6, 0.7, 0.75, 1, 1), Lifetime = NumberRange.new(4, 6), Rate = 10,
		Speed = NumberRange.new(1.2, 2.2), EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(25, 8), Drag = 0.6,
		Acceleration = Vector3.new(0, -0.08, 0), RotSpeed = NumberRange.new(-12, 12),
	}), CFrame.lookAt(Vector3.new(-1.3, F + 0.6, 152.8), Vector3.new(-1.3, F + 0.6, 140)))
	-- 3 the decon mist hanging in the airlock: big, faint, nearly still
	box("LockMist", Vector3.new(0, F + 6, 166), Vector3.new(20, 12, 22), with({
		Size = seq(0, 5, 1, 8), Transparency = seq(0, 1, 0.3, 0.88, 0.7, 0.92, 1, 1), Lifetime = NumberRange.new(10, 14), Rate = 4, -- (Play: 7 = milky pink chamber)
		Speed = NumberRange.new(0, 0.15), SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-5, 5),
	}))
	-- 4 vapour rising out of the sump through the grating
	box("SumpVapour", Vector3.new(0, F - 0.9, 166), Vector3.new(21, 0.4, 23), with({
		Size = seq(0, 1.2, 1, 4), Transparency = seq(0, 1, 0.3, 0.8, 0.8, 0.9, 1, 1), Lifetime = NumberRange.new(4, 6), Rate = 14,
		Speed = NumberRange.new(0.3, 0.6), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 0.12, 0), Drag = 0.3,
		RotSpeed = NumberRange.new(-10, 10),
	}))
	-- 5 three nozzles still hissing into the chamber (short jets that bloom and die)
	for _, n in { { Vector3.new(-10.54, -40.88, 162), 1 }, { Vector3.new(10.54, -36.68, 167.33), -1 }, { Vector3.new(-10.54, -43.4, 170), 1 } } do
		local at, s = n[1], n[2]
		local p = holder("Nozzle", CFrame.lookAt(at, at + Vector3.new(s, -0.35, 0)), Vector3.one * 0.2)
		emitter(p, with({
			Size = seq(0, 0.4, 0.4, 1.6, 1, 2.6), Transparency = seq(0, 1, 0.15, 0.72, 0.6, 0.85, 1, 1), Lifetime = NumberRange.new(1.2, 1.8),
			Rate = 7, Speed = NumberRange.new(3, 4.5), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(9, 9), Drag = 2.2,
			RotSpeed = NumberRange.new(-30, 30),
		}))
	end
	-- 6 dust: only lit things show it (LightInfluence 1), so it lives in the torch beam and round the red lamps
	box("Dust", Vector3.new(0, F + 7, 160), Vector3.new(44, 14, 50), {
		Texture = TEX.ash, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = ColorSequence.new(Color3.fromRGB(200, 196, 188)), LightInfluence = 1, LightEmission = 0,
		Size = seq(0, 0.032, 1, 0.025), Transparency = seq(0, 1, 0.2, 0.6, 0.8, 0.7, 1, 1), Lifetime = NumberRange.new(9, 12), Rate = 9, -- (bigger / denser read as snow)
		Speed = NumberRange.new(0, 0.12), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.02, -0.015, 0.01),
		RotSpeed = NumberRange.new(-40, 40), Rotation = NumberRange.new(0, 360),
	})
	-- 7 drips from the ceiling (a thin needle falling, one every few seconds per spot)
	for _, at in { Vector3.new(4, -28.6, 159), Vector3.new(-3, -28.6, 172), Vector3.new(12, -28.4, 192), Vector3.new(-8, -18.9, 133) } do
		local h = at.Y - (F + 0.05)
		local life = (-0.5 + math.sqrt(0.25 + 18 * h)) / 9 -- falls 0.5 t + 4.5 t^2: dies on the floor
		local p = holder("Drip", CFrame.new(at), Vector3.one * 0.2)
		emitter(p, {
			Texture = TEX.streak, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(170, 185, 190)),
			LightInfluence = 0.6, LightEmission = 0.2, Size = seq(0, 0.06, 1, 0.06), Transparency = seq(0, 0.3, 1, 0.3),
			Lifetime = NumberRange.new(life, life), Rate = 0.35, Speed = NumberRange.new(0.5, 0.5), EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(0, -9, 0),
		})
	end
	-- 8 the beacon: two spot lamps back to back turning round the wall's normal, each with a soft shaft
	local parts = {}
	for k = 1, 2 do
		local p = holder("LabBeacon", CFrame.new(BEACON), Vector3.one * 0.3)
		local l = Instance.new("SpotLight")
		l.Color, l.Brightness, l.Range, l.Angle, l.Face, l.Shadows = RED, 2.6, 26, 50, Enum.NormalId.Front, false
		l.Enabled = false
		l.Parent = p
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.zero, Vector3.new(0, 0, -16)
		a0.Parent, a1.Parent = p, p
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureSpeed = a0, a1, TEX.shaft, Enum.TextureMode.Stretch, 0
		b.Width0, b.Width1, b.FaceCamera, b.LightEmission, b.LightInfluence = 0.5, 4.5, true, 1, 0
		b.Color, b.Transparency, b.Segments, b.Enabled = ColorSequence.new(RED), seq(0, 0.7, 1, 1), 1, false
		b.Parent = p
		parts[k] = p
	end
	beacon = { parts = parts, t = 0 }
end

-- sparks: a few pooled bodies with short Trails, flung down and out, bouncing once on the floor (lessons/vfx)
local pool: { { p: BasePart, t: Trail, v: Vector3, life: number } } = {}
local function spark()
	local s
	for _, q in pool do
		if q.life <= 0 then
			s = q
			break
		end
	end
	if not s then
		local p = Instance.new("Part")
		p.Name, p.Size, p.Material, p.Color, p.Shape = "Spark", Vector3.one * 0.06, Enum.Material.Neon, Color3.fromRGB(255, 214, 150), Enum.PartType.Ball
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.02, 0), Vector3.new(0, -0.02, 0)
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.FaceCamera = a0, a1, 0.12, 1, true
		t.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 220)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 50)), ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 50, 20)) })
		t.WidthScale, t.Transparency = seq(0, 1, 1, 0.2), seq(0, 0, 1, 1)
		t.Parent = p
		p.Parent = folder
		s = { p = p, t = t, v = Vector3.zero, life = 0 }
		table.insert(pool, s)
	end
	s.p.CFrame = CFrame.new(SPARK_AT)
	s.t:Clear()
	s.p.Transparency = 0
	s.v = Vector3.new(math.random() * 5 - 1.5, math.random() * 3 - 0.5, -(2 + math.random() * 4))
	s.life = 0.5 + math.random() * 0.5
end

local flash: PointLight?
local function burst()
	for _ = 1, math.random(3, 6) do
		spark()
	end
	if flash then
		flash.Enabled = true
		task.delay(0.07, function()
			if flash then
				flash.Enabled = false
			end
		end)
	end
	Sfx.play("BoxZap", SPARK_AT)
end

local function setActive(on: boolean)
	active = on
	for _, e in emitters do
		e.Enabled = on
	end
	for _, p in beacon and beacon.parts or {} do
		(p:FindFirstChildOfClass("SpotLight") :: SpotLight).Enabled = on;
		(p:FindFirstChildOfClass("Beam") :: Beam).Enabled = on
	end
end

local function inZone(cam: Camera): boolean
	local p = cam.CFrame.Position
	return math.abs(p.X) < ZONE.x and p.Y < ZONE.y and p.Z > ZONE.z0 and p.Z < ZONE.z1
end

function LabZ1FX.start()
	task.spawn(function()
		local level
		repeat
			local map = workspace:FindFirstChild("Map")
			level = map and map:FindFirstChild("Level1")
			if not level then
				task.wait(1)
			end
		until level
		if level:GetAttribute("Map") ~= "Blackwell" then
			return
		end
		build()
		local f = holder("SparkFlash", CFrame.new(SPARK_AT + Vector3.new(0, 0.3, -0.4)), Vector3.one * 0.2)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows, l.Enabled = Color3.fromRGB(255, 190, 120), 4, 9, false, false
		l.Parent = f
		flash = l
		local check, nextSpark = 0, 0
		RunService.RenderStepped:Connect(function(dt)
			local cam = workspace.CurrentCamera
			if not cam then
				return
			end
			check -= dt
			if check <= 0 then
				check = 0.5
				local want = inZone(cam)
				if want ~= active then
					setActive(want)
				end
			end
			if not active then
				return
			end
			local b = beacon :: any
			b.t += dt
			for k, p in b.parts do
				local a = b.t * SPIN * math.pi * 2 + (k - 1) * math.pi
				p.CFrame = CFrame.lookAt(BEACON, BEACON + Vector3.new(math.cos(a), math.sin(a), -0.55))
			end
			local now = os.clock()
			if now >= nextSpark then
				nextSpark = now + 2.5 + math.random() * 4
				burst()
			end
			for _, s in pool do
				if s.life > 0 then
					s.life -= dt
					s.v += Vector3.new(0, -60 * dt, 0)
					local pos = s.p.Position + s.v * dt
					if pos.Y < F + 0.05 and s.v.Y < 0 then
						pos = Vector3.new(pos.X, F + 0.05, pos.Z)
						s.v = Vector3.new(s.v.X * 0.5, -s.v.Y * 0.3, s.v.Z * 0.5)
					end
					s.p.CFrame = CFrame.new(pos)
					if s.life <= 0 then
						s.p.Transparency = 1
					end
				end
			end
		end)
	end)
end

return LabZ1FX
