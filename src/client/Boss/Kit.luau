-- Shared pieces for the boss ability VFX (Boss/Orderly, HeadDoctor, Patient, Warden, Necro): floor rays, local parts,
-- capped light flashes, soft floor shock rings (RGBA ring on a SurfaceGui), a per-frame timeline runner, screen edges,
-- FOV punches, pooled ballistic sparks and debris. Library textures (assets/ids.md, lessons/vfx.md).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)

local Kit = {}
local rng = Random.new()
Kit.rng = rng

Kit.TEX = {
	mist = "rbxassetid://80766095500800", -- soft puff, Grid2x2
	wisps = "rbxassetid://13013256540", -- curling smoke, Grid4x4
	flare = "rbxassetid://10598374841", -- round flash
	needle = "rbxassetid://16171607099", -- upright streak: VelocityParallel + Rotation 90
	spark = "rbxassetid://124590371473978", -- upright spark line: Rotation 90 too
	ring = "rbxassetid://139032865080266", -- RGBA soft ragged shock ring (floor SurfaceGui)
	band = "rbxassetid://128003806311039", -- ring cross-section band (beams)
	energy = "rbxassetid://75662060254457", -- flowing filaments (beams, grey on black)
	shard = "rbxassetid://92335526505778", -- grey-on-black shard
	splat = "rbxassetid://113958952775450", -- white splat, tinted
	stream = "rbxassetid://77209575844762", -- liquid stream beam
	shaft = "rbxassetid://80374982610574", -- soft light shaft
}

function Kit.params(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { workspace:FindFirstChild("Zombies"), Fx.folder, workspace:FindFirstChild("Gibs"), workspace.CurrentCamera,
		workspace:FindFirstChild("BossProps") }
	for _, p in Players:GetPlayers() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	return params
end

-- the floor under pos (RaycastResult or nil)
function Kit.floor(pos: Vector3, down: number?)
	return workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -(down or 10), 0), Kit.params())
end

-- Floor points along a straight telegraph line (charge / throw lanes) every `step` studs from `from` along dir (flattened).
-- A lane laid as ONE level strip from his feet floated over every tread of a flight below him and read as a second,
-- lifted stair (user 2026-12-14, Blackwell Sub-Level B stair, "AGAIN"): lanes drape over the floor in short pieces and
-- stop at a drop (no floor within DROP below) or a wall (a rise over CLIMB, or a hit on the way).
local CLIMB, DROP = 1.6, 3
function Kit.groundLine(from: Vector3, dir: Vector3, length: number, step: number?): { Vector3 }
	local d = dir * Vector3.new(1, 0, 1)
	if d.Magnitude < 1e-3 then
		return {}
	end
	d = d.Unit
	local s = step or 1
	local params = Kit.params()
	local pts = {}
	local prev: Vector3? = nil
	for k = 0, math.max(1, math.ceil(length / s)) do
		local p = from + d * math.min(length, k * s)
		local y = prev and prev.Y or from.Y
		local r = workspace:Raycast(Vector3.new(p.X, y + CLIMB, p.Z), Vector3.new(0, -(CLIMB + DROP), 0), params)
		if not r or r.Normal.Y < 0.5 then
			break
		end
		local at = r.Position
		if prev and workspace:Raycast(prev + Vector3.new(0, 1.2, 0), (at - prev) * Vector3.new(1, 0, 1), params) then
			break -- a wall between the two points
		end
		table.insert(pts, at)
		prev = at
	end
	return pts
end

-- the floor point `dist` studs along a groundLine (nil past its end)
function Kit.alongLine(pts: { Vector3 }, dist: number, step: number?): Vector3?
	local s = step or 1
	local i = math.floor(dist / s) + 1
	local a, b = pts[i], pts[i + 1]
	if not a then
		return nil
	end
	if not b then
		return if dist - (i - 1) * s < 0.05 then a else nil
	end
	return a:Lerp(b, (dist - (i - 1) * s) / s)
end

-- lay a strip piece (Size.X = width, Size.Y = thickness) on the floor from a to b, `lift` over it
function Kit.segment(part: BasePart, a: Vector3, b: Vector3, width: number, lift: number)
	local up = Vector3.new(0, lift, 0)
	part.Size = Vector3.new(width, part.Size.Y, math.max(0.05, (b - a).Magnitude))
	part.CFrame = CFrame.lookAt((a + b) / 2 + up, b + up)
end

function Kit.ceiling(pos: Vector3, up: number?)
	return workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, up or 30, 0), Kit.params())
end

function Kit.part(name: string, size: Vector3, cf: CFrame, color: Color3?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame = size, cf
	p.Color = color or Color3.new(1, 1, 1)
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = Fx.folder
	return p
end

-- A crack IN the floor: one flat decal (tools/fx/crack_tex.py: jagged branching lines, crushed centre, ragged soft
-- edge; white RGBA tinted near black, LightInfluence 1 so it darkens the floor, no glow) on an invisible part 0.02 above
-- it. Part-built cracks read as black sticks lying ON the floor (lead 2026-12-19). Fitted: the radius shrinks to the
-- nearest wall and to where the floor stays level (8 directions); under 35 % of the ask it is skipped. Holds `hold` s,
-- fades over `fade` s (Kit.timeline: DevFxHold / DevFxFreeze hold it). Returns the host part (or nil).
Kit.CRACKS = { "rbxassetid://92571434573281", "rbxassetid://112799499092447" } -- crack_tex.py seeds 31, 47
local crackRng = Random.new()
function Kit.crackDecal(pos: Vector3, normal: Vector3, radius: number, color: Color3, hold: number, fade: number, alpha: number?): Part?
	local params = Kit.params()
	local up = normal.Magnitude > 0.5 and normal.Unit or Vector3.yAxis
	local r = radius
	local lift = up * 0.4
	for i = 0, 7 do
		local a = i * math.pi / 4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local wall = workspace:Raycast(pos + lift, dir * r, params)
		if wall then
			r = math.min(r, (wall.Position - (pos + lift)).Magnitude * 0.9)
		end
		for _, f in { 0.4, 0.75 } do
			local probe = pos + dir * r * f
			local hit = workspace:Raycast(probe + up * 1.2, -up * 2.4, params)
			if not hit or math.abs((hit.Position - pos):Dot(up)) > 0.3 then
				r = math.min(r, r * f * 0.9)
				break
			end
		end
	end
	if r < radius * 0.35 or r < 0.6 then
		return nil
	end
	local p = Kit.part("CrackDecal", Vector3.new(r * 2, 0.02, r * 2), Fx.facing(pos + up * 0.01, up))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 1, 1, Vector2.new(256, 256)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency, img.Size = 1, UDim2.fromScale(1, 1)
	img.Image = Kit.CRACKS[crackRng:NextInteger(1, #Kit.CRACKS)]
	img.ImageColor3, img.Rotation = color, crackRng:NextNumber(0, 360)
	local a0 = alpha or 0.92
	img.ImageTransparency = 1 - a0
	img.Parent = gui
	Kit.timeline(hold + fade, function(_, t)
		if t > hold then
			img.ImageTransparency = 1 - a0 * (1 - math.clamp((t - hold) / fade, 0, 1))
		end
	end, function()
		if p.Parent then
			p:Destroy()
		end
	end)
	return p
end

-- an invisible anchored host (emitters, lights, sounds) at cf; gone after `life` s
function Kit.host(cf: CFrame, life: number?, size: Vector3?): Part
	local p = Kit.part("Host", size or Vector3.one * 0.2, cf)
	p.Transparency = 1
	if life then
		task.delay(life, p.Destroy, p)
	end
	return p
end

-- the camera's distance share: 1 on top of pos, 0 at range
function Kit.felt(pos: Vector3, range: number): number
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / range, 0, 1)
end

function Kit.near(pos: Vector3, range: number): boolean
	return (workspace.CurrentCamera.CFrame.Position - pos).Magnitude < range
end

function Kit.sound(name: string, at, far: number?, near: number?, pitch: number?, volume: number?): Sound?
	local s = Sfx.play(name, at)
	if typeof(s) == "Instance" and s:IsA("Sound") then
		s.RollOffMaxDistance = far or 160
		s.RollOffMinDistance = near or 14
		if pitch then
			s.PlaybackSpeed *= pitch
		end
		if volume then
			s.Volume *= volume
		end
		return s
	end
	return nil
end

-- per-frame timeline: fn(u 0..1, t s, dt) for `time` s, then done() (cleanup). Returns a stop function.
local STUDIO = RunService:IsStudio()

function Kit.timeline(time: number, fn, done)
	local t0 = os.clock()
	local conn
	local function stop()
		if conn then
			conn:Disconnect()
			conn = nil
			if done then
				done()
			end
		end
	end
	local last = t0
	conn = RunService.RenderStepped:Connect(function(dt)
		-- Studio stills: workspace attr DevFxHold = true pauses every boss timeline where it is (for a moment AFTER an
		-- event, e.g. 0.06 s into the slam: set it from a client OnClientEvent hook; ParticleEmitter.TimeScale = 0 too)
		local now = os.clock()
		if STUDIO and workspace:GetAttribute("DevFxHold") then
			t0 += now - last
		end
		last = now
		local t = now - t0
		-- Studio stills: workspace attr DevFxFreeze = seconds; every boss timeline holds at that moment until it is cleared
		local freeze = STUDIO and workspace:GetAttribute("DevFxFreeze")
		if type(freeze) == "number" and t > freeze then
			t0 = os.clock() - freeze
			t = freeze
		end
		local ok, err = pcall(fn, math.min(t / time, 1), t, dt)
		if not ok then
			warn("[BossFX]", err)
			stop()
		elseif t >= time then
			stop()
		end
	end)
	return stop
end

-- a light that flashes up and dies (caps from lessons: peak <= 3.2, range <= 18, not the whole street one colour)
function Kit.flash(pos: Vector3, color: Color3, brightness: number, range: number, time: number, shadows: boolean?)
	local host = Kit.host(CFrame.new(pos), time + 0.1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, math.min(range, 18), math.min(brightness, 3.2), shadows == true
	l.Parent = host
	TweenService:Create(l, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	return l
end

-- a soft ragged shock ring racing over the floor (RGBA ring on a SurfaceGui, glows without lighting): radius r0 -> r1
function Kit.floorRing(ground: Vector3, r0: number, r1: number, time: number, color: Color3, alpha: number?, brightness: number?)
	local p = Kit.part("Ring", Vector3.new(r0 * 2, 0.05, r0 * 2), CFrame.new(ground + Vector3.new(0, 0.08, 0)))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = brightness or 2
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = Kit.TEX.ring
	img.ImageColor3 = color
	img.ImageTransparency = 1 - (alpha or 0.9)
	img.Rotation = rng:NextNumber(0, 360)
	img.Parent = gui
	Kit.timeline(time, function(u)
		local e = 1 - (1 - u) ^ 3
		local r = r0 + (r1 - r0) * e
		p.Size = Vector3.new(r * 2, 0.05, r * 2)
		img.ImageTransparency = 1 - (alpha or 0.9) * (1 - u) ^ 1.4
	end, function()
		p:Destroy()
	end)
	return p
end

-- a ring standing up, facing the camera, swelling out from pos (the air ripple you see from the front)
function Kit.airRing(pos: Vector3, r0: number, r1: number, time: number, color: Color3, alpha: number?)
	local p = Kit.part("AirRing", Vector3.new(r0 * 2, r0 * 2, 0.05), CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = Kit.TEX.ring
	img.ImageColor3 = color
	img.Rotation = rng:NextNumber(0, 360)
	img.Parent = gui
	Kit.timeline(time, function(u)
		local r = r0 + (r1 - r0) * (1 - (1 - u) ^ 3)
		p.CFrame = CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position)
		p.Size = Vector3.new(r * 2, r * 2, 0.05)
		img.ImageTransparency = 1 - (alpha or 0.7) * (1 - u) ^ 1.5
	end, function()
		p:Destroy()
	end)
end

-- the camera's field of view punched out (+) or pulled in (-) and eased back (a blast you feel): FirstPerson.bossFov
local fovStop = nil
function Kit.fov(amount: number, time: number, rise: number?)
	local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
	local from = FirstPerson.bossFov or 0
	if fovStop then
		fovStop()
	end
	rise = rise or 0.12
	fovStop = Kit.timeline(time, function(u)
		FirstPerson.bossFov = u < rise and from + (amount - from) * (u / rise) or amount * (1 - (u - rise) / (1 - rise)) ^ 2
	end, function()
		FirstPerson.bossFov = 0
		fovStop = nil
	end)
end

-- a full-screen grade + blur that rises and falls (a hit you feel: the scream's distortion beat)
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "BossGrade"
grade.Enabled = false
grade.Parent = Lighting
local blur = Instance.new("BlurEffect")
blur.Name = "BossBlur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting
local gradeStop
function Kit.grade(time: number, tint: Color3, contrast: number, saturation: number, blurSize: number, brightness: number?)
	if gradeStop then
		gradeStop()
	end
	grade.Enabled, blur.Enabled = true, true
	gradeStop = Kit.timeline(time, function(u)
		local k = u < 0.1 and u / 0.1 or (1 - (u - 0.1) / 0.9) ^ 1.6
		grade.TintColor = Color3.new(1, 1, 1):Lerp(tint, k)
		grade.Contrast = contrast * k
		grade.Saturation = saturation * k
		grade.Brightness = (brightness or 0) * k
		blur.Size = blurSize * k
	end, function()
		grade.Enabled, blur.Enabled = false, false
		gradeStop = nil
	end)
end

-- debris: anchored-off physics chunks flung out of pos (client only, Gibs group, fade + gone)
function Kit.chunks(pos: Vector3, count: number, power: number, color: Color3, material: Enum.Material, dir: Vector3?, sizeMul: number?)
	count = math.max(1, math.floor(count * Quality.scale()))
	for _ = 1, count do
		local s = rng:NextNumber(0.2, 0.6) * (sizeMul or 1)
		local p = Instance.new(rng:NextNumber() < 0.7 and "Part" or "WedgePart")
		p.Name = "Chunk"
		p.Size = Vector3.new(s, s * rng:NextNumber(0.4, 0.9), s * rng:NextNumber(0.7, 1.3))
		p.CFrame = CFrame.new(pos + rng:NextUnitVector() * 0.6) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.Color = color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.35))
		p.Material = material
		p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		p.CollisionGroup = "Gibs"
		p.Parent = Fx.folder
		local out = dir and (dir + rng:NextUnitVector() * 0.7) or Vector3.new(rng:NextNumber(-1, 1), 0.2, rng:NextNumber(-1, 1))
		out = out.Magnitude > 0.05 and out.Unit or Vector3.yAxis
		p.AssemblyLinearVelocity = out * rng:NextNumber(10, 24) * power + Vector3.new(0, rng:NextNumber(10, 24) * power, 0)
		p.AssemblyAngularVelocity = rng:NextUnitVector() * rng:NextNumber(6, 16)
		task.delay(rng:NextNumber(1.6, 2.6), function()
			TweenService:Create(p, TweenInfo.new(0.5), { Size = p.Size * 0.1, Transparency = 1 }):Play()
			task.delay(0.6, p.Destroy, p)
		end)
	end
end

-- ballistic sparks: a few thin hot trails flying wide (lessons: not a dense shower), cooling white -> orange -> red
local sparkPool = {}
function Kit.sparks(pos: Vector3, count: number, dir: Vector3, speed: number, spread: number, color: Color3?)
	local params = Kit.params()
	for _ = 1, count do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		local p = table.remove(sparkPool) or Kit.part("Spark", Vector3.one * 0.08, CFrame.new(pos))
		p.Transparency = 1
		a0.Position, a1.Position = Vector3.new(0, 0, 0.06), Vector3.new(0, 0, -0.06)
		a0.Parent, a1.Parent = p, p
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.12
		trail.LightEmission, trail.LightInfluence = 1, 0
		trail.FaceCamera = true
		trail.WidthScale = NumberSequence.new(1, 0.2)
		-- a passed colour keeps its own family (the Night Guard's ice-blue sparks came out salmon: review 2026-12-19); only the
		-- default hot-metal sparks cool to orange
		local tail = if color then color:Lerp(Color3.new(0, 0, 0), 0.45) else Color3.fromRGB(255, 120, 40)
		local body = if color then color else Color3.fromRGB(255, 220, 160):Lerp(Color3.fromRGB(255, 70, 30), 0.4)
		trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, color or Color3.fromRGB(255, 244, 214)), ColorSequenceKeypoint.new(1, tail) })
		trail.Transparency = NumberSequence.new(0, 1)
		trail.Parent = p
		local v = (dir + rng:NextUnitVector() * spread).Unit * speed * rng:NextNumber(0.6, 1.2)
		local at = pos
		p.CFrame = CFrame.new(at)
		local life = rng:NextNumber(0.35, 0.8)
		local bounced = false
		Kit.timeline(life, function(_, _, dt)
			local nextAt = at + v * dt
			local hit = workspace:Raycast(at, nextAt - at, params)
			if hit and not bounced then
				bounced = true
				v = (v - 2 * v:Dot(hit.Normal) * hit.Normal) * 0.4
				nextAt = hit.Position + hit.Normal * 0.05
			end
			v += Vector3.new(0, -70, 0) * dt
			at = nextAt
			p.CFrame = CFrame.lookAt(at, at + v)
			trail.Color = ColorSequence.new(body, tail)
		end, function()
			trail:Destroy()
			a0:Destroy()
			a1:Destroy()
			if #sparkPool < 24 then
				table.insert(sparkPool, p)
			else
				p:Destroy()
			end
		end)
	end
end

-- a screen-edge frame set (4 gradients) with a colour; returns set(k 0..1)
function Kit.edges(name: string, color: Color3, depth: number?)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = name, true, false, 4
	local frames = {}
	local d = depth or 0.24
	for _, spec in { { UDim2.fromScale(1, d), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, d), UDim2.fromScale(0, 1 - d), 270 },
		{ UDim2.fromScale(d * 0.8, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(d * 0.8, 1), UDim2.fromScale(1 - d * 0.8, 0), 180 } } do
		local f = Instance.new("Frame")
		f.Size, f.Position, f.BorderSizePixel = spec[1], spec[2], 0
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = spec[3]
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		f.Parent = gui
		table.insert(frames, f)
	end
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return function(k: number, col: Color3?)
		gui.Enabled = k > 0.01
		for _, f in frames do
			f.BackgroundTransparency = 1 - math.clamp(k, 0, 1)
			if col then
				f.BackgroundColor3 = col
			end
		end
	end
end

-- emitter helper with the flipbook on (Grid2x2 random frame) when asked
function Kit.emitter(props, grid: string?)
	local e = Fx.emitter(props)
	if grid == "2x2" then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	elseif grid == "4x4" then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.FlipbookStartRandom = true
	end
	return e
end

function Kit.seq(...)
	local args = { ... }
	local keys = {}
	for i = 1, #args, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(args[i], args[i + 1]))
	end
	return NumberSequence.new(keys)
end

return Kit
