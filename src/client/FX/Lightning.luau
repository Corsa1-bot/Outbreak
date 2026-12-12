-- Lightning: a jagged bolt between two points (white core, coloured halo, forks, one soft glow along it), crackle on the
-- things it hits. The bolt re-forms ~22 times a second, thins and dies. Used by the Arc Coil (FX/WeaponFX).
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Fx)

local Lightning = {}

local GLOW_TEX, ZIGZAG_TEX = "rbxassetid://16171607099", "rbxassetid://16010823598"
local REFORM = 1 / 22
local rng = Random.new()

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

local function flipbook(texture, grid, props)
	local e = Fx.emitter(props)
	e.Texture = "rbxassetid://" .. texture
	e.FlipbookLayout = Enum.ParticleFlipbookLayout[grid]
	e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	e.LightEmission, e.LightInfluence = 1, 0
	return e
end

-- crackle on a body: forked arcs licking round it, a flare, hot sparks that fall, drifting motes
function Lightning.kit(color: Color3)
	local pale = color:Lerp(Color3.new(1, 1, 1), 0.65)
	return {
		arcs = flipbook(13780092154, "Grid4x4", {
			Color = ColorSequence.new(pale, color), Brightness = 3,
			Size = keys(0, 2.2, 1, 3.6), Transparency = keys(0, 0, 0.8, 0.1, 1, 1),
			Lifetime = NumberRange.new(0.22, 0.4), Speed = NumberRange.new(0, 0.6), SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
		}),
		forks = flipbook(15742179465, "Grid4x4", {
			Color = ColorSequence.new(pale, color), Brightness = 3,
			Size = keys(0, 1.4, 1, 2.6), Transparency = keys(0, 0, 0.8, 0.15, 1, 1),
			Lifetime = NumberRange.new(0.18, 0.32), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 360),
		}),
		flare = Fx.emitter({
			Texture = "rbxassetid://10598374841", LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = ColorSequence.new(pale), Size = keys(0, 4.5, 1, 0.5), Transparency = keys(0, 0.1, 1, 1),
			Lifetime = NumberRange.new(0.08, 0.14), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360),
		}),
		sparks = Fx.emitter({
			Texture = "rbxassetid://16171607099", LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = ColorSequence.new(Color3.new(1, 1, 1), color), Size = keys(0, 0.16, 1, 0),
			Squash = NumberSequence.new(1.6), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
			Lifetime = NumberRange.new(0.3, 0.75), Speed = NumberRange.new(9, 22), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -46, 0), Drag = 1,
		}),
		smoke = Fx.emitter({
			Texture = "rbxassetid://13013256540", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(Color3.fromRGB(96, 104, 116)), LightInfluence = 1,
			Size = keys(0, 1, 1, 3.4), Transparency = keys(0, 0.55, 1, 1),
			Lifetime = NumberRange.new(0.9, 1.6), Speed = NumberRange.new(1, 2.4), SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, 2.5, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
		}),
	}
end

local function beam(parent, a0, a1, w0, w1, color, transparency)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera, b.Segments = true, 1
	b.Width0, b.Width1 = w0, w1
	b.Color = ColorSequence.new(color)
	b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 1.4
	b.Transparency = NumberSequence.new(transparency)
	b.Parent = parent
	return b
end

-- the jagged path: a slow wander plus a fast jitter, pinned at both ends
local function path(a, b, n, amp)
	local d = b - a
	local side = d:Cross(Vector3.yAxis)
	side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
	local up = side:Cross(d).Unit
	local s1, s2 = rng:NextNumber(0, 900), rng:NextNumber(0, 900)
	local points = {}
	for i = 0, n do
		local f = i / n
		local hold = math.sin(math.pi * f) ^ 0.6
		local x = math.noise(s1, f * n * 0.42) * 1.5 + rng:NextNumber(-0.55, 0.55)
		local y = math.noise(s2, f * n * 0.42) * 1.5 + rng:NextNumber(-0.55, 0.55)
		points[i] = a + d * f + (side * x + up * y) * amp * hold
	end
	return points
end

-- ends = function() -> a, b (world), so a bolt stays on the muzzle / the body it hit. o: color, time, width, forks,
-- lamp (+ lampRange), thin = no glow / sheet beams (a crackle near the eye: they drew a fat ribbon over the hand)
function Lightning.bolt(ends, o)
	local a, b = ends()
	local dist = (b - a).Magnitude
	if dist < 0.5 then
		return
	end
	local color, time, width = o.color, o.time or 0.35, o.width or 1
	local white = color:Lerp(Color3.new(1, 1, 1), 0.85)
	local n = math.clamp(math.floor(dist / 1.3), 4, 16)
	local holder = Instance.new("Part")
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency, holder.Size, holder.CFrame = 1, Vector3.one * 0.1, CFrame.new(a)
	holder.Parent = Fx.folder
	local function attachment()
		local at = Instance.new("Attachment")
		at.Parent = holder
		return at
	end
	local atts, cores, halos = {}, {}, {}
	for i = 0, n do
		atts[i] = attachment()
	end
	for i = 1, n do
		halos[i] = beam(holder, atts[i - 1], atts[i], 0.42 * width, 0.42 * width, color, 0.62)
		cores[i] = beam(holder, atts[i - 1], atts[i], 0.13 * width, 0.13 * width, white, 0)
		cores[i].ZOffset = 0.1
	end
	local forks = {}
	for k = 1, o.forks or math.clamp(math.floor(dist / 5), 1, 4) do
		local f = { atts = {}, beams = {} }
		for i = 0, 4 do
			f.atts[i] = attachment()
		end
		for i = 1, 4 do
			f.beams[i] = beam(holder, f.atts[i - 1], f.atts[i], 0.09 * width * (1 - i / 6), 0.09 * width * (1 - (i + 1) / 6), white:Lerp(color, 0.3), 0.1)
		end
		forks[k] = f
	end
	-- one soft glow down the whole length and a scrolling zigzag sheet
	local glow = beam(holder, atts[0], atts[n], 2.2 * width, 2.2 * width, color, 0.45)
	glow.Texture, glow.TextureMode, glow.ZOffset = GLOW_TEX, Enum.TextureMode.Stretch, -0.2
	local sheet = beam(holder, atts[0], atts[n], 1.3 * width, 1.3 * width, color, 0.35)
	sheet.Texture, sheet.TextureMode, sheet.TextureLength = ZIGZAG_TEX, Enum.TextureMode.Wrap, 3.2
	sheet.TextureSpeed = rng:NextNumber(4, 9)
	glow.Enabled, sheet.Enabled = not o.thin, not o.thin
	-- only the first bolt of a chain lights the room: a lamp per hop washed everything white
	local lamp
	if o.lamp then
		lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = color, o.lampRange or 14, 0, false
		lamp.Parent = atts[math.floor(n / 2)]
	end

	local start, formed = os.clock(), -1
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local t = (now - start) / time
		if t >= 1 then
			conn:Disconnect()
			holder:Destroy()
			return
		end
		if now - formed < REFORM then
			return
		end
		formed = now
		a, b = ends()
		local points = path(a, b, n, math.clamp(dist * 0.075, 0.25, 1.1))
		local life = 1 - t * t
		local flash = rng:NextNumber(0.7, 1.15)
		for i = 0, n do
			atts[i].WorldPosition = points[i]
		end
		for i = 1, n do
			cores[i].Width0, cores[i].Width1 = 0.13 * width * life * flash, 0.13 * width * life * flash
			halos[i].Width0, halos[i].Width1 = 0.42 * width * life * flash, 0.42 * width * life * flash
			halos[i].Transparency = NumberSequence.new(1 - 0.4 * life)
		end
		local along = (b - a).Unit
		for _, f in forks do
			local from = points[rng:NextInteger(1, n - 1)]
			local to = from + (along * rng:NextNumber(0.2, 1) + rng:NextUnitVector()) * math.clamp(dist * 0.16, 0.7, 2.4)
			for i, p in path(from, to, 4, 0.3) do
				f.atts[i].WorldPosition = p
			end
			local on = rng:NextNumber() < 0.75 * life + 0.1
			for _, piece in f.beams do
				piece.Enabled = on
			end
		end
		glow.Transparency = NumberSequence.new(1 - 0.4 * life * math.min(flash, 1))
		sheet.Transparency = NumberSequence.new(1 - 0.5 * life)
		if lamp then
			lamp.Brightness = 1.8 * life * flash
		end
	end)
end

-- a body stays electrified: crackle round it for `time`, small arcs jumping between its parts
function Lightning.body(model: Instance, kit, color: Color3, time: number)
	local parts = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			table.insert(parts, p)
		end
	end
	local root = model:FindFirstChild("UpperTorso") or model:FindFirstChild("HumanoidRootPart")
	if not root or #parts < 2 then
		return
	end
	task.spawn(function()
		local stop = os.clock() + time
		while os.clock() < stop and root.Parent do
			local left = (stop - os.clock()) / time
			local at = parts[rng:NextInteger(1, #parts)]
			if at.Parent then
				Fx.burst(kit.arcs, at.Position, Vector3.yAxis, left > 0.4 and 2 or 1)
				if rng:NextNumber() < 0.5 then
					Fx.burst(kit.sparks, at.Position, Vector3.yAxis, 3)
				end
				local to = parts[rng:NextInteger(1, #parts)]
				if to ~= at and to.Parent then
					Lightning.bolt(function()
						return at.Position, to.Position
					end, { color = color, time = 0.16, width = 0.45, forks = 0 })
				end
			end
			task.wait(rng:NextNumber(0.05, 0.12))
		end
	end)
end

return Lightning
