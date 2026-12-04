-- The sky changes with each boss (user 2026-12-02): Config/Boss Kinds.<kind>.Weather.
--   none   (r5 Behemoth)  nothing changes
--   quake  (r10 Boulder)  near him the screen shakes harder on every step and dust sifts down round you
--   acid   (r15 Swell)    a thin, subtle green rain and a faint sickly tint
--   blood  (r20 Hollow)   the sky's own moon and the whole map go a soft purple (user 2026-12-04: no drawn moon, "the
--                         default one a purple type of colour ... not too intense"), purple lightning with thunder, and
--                         the same rain in dark red
-- Everything is parts / particles / colour grading: no images uploaded. Rain lands on whatever is above it (a cached
-- height per 2-stud column), so it falls past windows and doorways and never inside.
-- Weather.start(kind, model) when a boss arrives, Weather.stop(model) when it dies or leaves; Weather.step(model, pos)
-- on each of its footfalls.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Quality = require(script.Parent.Parent.FX.Quality)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local Weather = {}


local active -- { kind, model, conn, parts = {}, sounds = {} }

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "BossWeather"
grade.Enabled = false
grade.Parent = Lighting

local function tween(o, t, goal)
	local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad), goal)
	tw:Play()
	return tw
end

-- the rain: a pool of thin glowing streaks round the camera, moved together each frame (BulkMoveTo). (2026-12-02: a
-- ParticleEmitter with Squash read as nothing at all in Play.) 2026-12-04 "the rain doesnt feel constant ... choppy ...
-- gaps in dropping": the box now wraps round the camera (a drop that drifts out one side comes back in the other, so
-- walking never leaves an empty strip), every drop starts again at the top the moment it lands, there are 2.5x as many,
-- and each drop stops on the surface above its own column instead of the whole rain switching off whenever the camera
-- was under any roof, awning or tree.
local RAIN_R = 34 -- half-width of the box round the camera
local RAIN_TOP, RAIN_BOTTOM = 30, -12 -- studs above / below the camera
local FALL = Vector3.new(3, -58, 1.5) -- studs/s, a slight slant (user 2026-12-02: a subtle drip, not a downpour)
local TILT = CFrame.lookAt(Vector3.zero, FALL) * CFrame.Angles(-math.pi / 2, 0, 0) -- the streak's long axis along FALL
local HIDE = CFrame.new(0, -1e4, 0)

-- the first solid surface straight down each 2-stud column (roof, awning, tree, ground): rain stops there. The map
-- doesn't move, so a column is cast once. Invisible blockers (player walls, seal caps) and characters are fallen through.
local CELL = 2 -- (4 let a few drops fall just under roof edges)
local lands = {}
local downParams = RaycastParams.new()
downParams.FilterType = Enum.RaycastFilterType.Exclude
local through = {}
local function resetThrough()
	table.clear(through)
	for _, name in { "Zombies", "Drops", "FX" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(through, f)
		end
	end
	table.insert(through, workspace.CurrentCamera)
	downParams.FilterDescendantsInstances = through
end
local function landAt(x: number, z: number, camY: number): number
	local cx, cz = math.floor(x / CELL), math.floor(z / CELL)
	local key = (cx + 30000) * 60000 + (cz + 30000)
	local y = lands[key]
	if y then
		return y
	end
	y = -math.huge
	local origin = Vector3.new((cx + 0.5) * CELL, camY + 220, (cz + 0.5) * CELL)
	for _ = 1, 8 do
		local hit = workspace:Raycast(origin, Vector3.new(0, -450, 0), downParams)
		if not hit then
			break
		end
		local part = hit.Instance
		local model = part:FindFirstAncestorOfClass("Model")
		if part.Transparency >= 0.9 or (model and model:FindFirstChildOfClass("Humanoid")) then
			table.insert(through, part)
			downParams.FilterDescendantsInstances = through
		else
			y = hit.Position.Y
			break
		end
	end
	lands[key] = y
	return y
end

local function rain(color: Color3, count: number, alpha: number, length: number)
	local folder = Instance.new("Folder")
	folder.Name = "BossRain"
	local drops = {}
	for i = 1, count do
		local d = Instance.new("Part")
		d.Name = "Drop"
		d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
		d.Material = Enum.Material.Neon
		d.Color = color
		d.Transparency = alpha
		-- (0.05 read thick: Neon blooms wider than the part; 0.022 went sub-pixel past ~20 studs and flickered, part of
		-- the "gaps")
		d.Size = Vector3.new(0.03, length, 0.03)
		d.CFrame = HIDE
		d.Parent = folder
		drops[i] = { part = d, land = -math.huge }
	end
	folder.Parent = workspace.CurrentCamera
	return folder, drops
end

-- dust sifting down round you (quake), a few motes at a time
local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(128, 118, 102)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.6, 2.4),
	Speed = NumberRange.new(2, 5),
	SpreadAngle = Vector2.new(30, 30),
	Acceleration = Vector3.new(0, -6, 0),
	Drag = 1.5,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
})
local grit = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(92, 84, 72)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.12),
	Lifetime = NumberRange.new(0.8, 1.2),
	Speed = NumberRange.new(0, 2),
	SpreadAngle = Vector2.new(20, 20),
	Acceleration = Vector3.new(0, -40, 0),
})

-- one lightning strike: a double flash of purple light over everything, thunder a beat later
local function strike(a)
	if not a.flash then
		return
	end
	local function flash(peak)
		a.flash.Brightness = peak
		a.flash.TintColor = Color3.fromRGB(225, 200, 255)
		tween(a.flash, 0.35, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	end
	flash(0.45)
	task.delay(0.12, flash, 0.3)
	task.delay(0.35 + math.random() * 0.8, function()
		if active == a then
			Sfx.play("Thunder")
		end
	end)
end

function Weather.start(kind: string?, model: Model)
	if active then
		Weather.stop(active.model) -- a newer boss takes the sky
	end
	if not kind or kind == "none" then
		return
	end
	local a = { kind = kind, model = model, parts = {}, sounds = {}, rainAt = os.clock() }
	active = a
	local cam = workspace.CurrentCamera
	if kind == "acid" or kind == "blood" then
		local box
		if kind == "acid" then
			-- subtle: fainter, shorter drops
			box, a.drops = rain(Color3.fromRGB(140, 220, 70), Quality.cap(240, 90), 0.66, 1.1)
			grade.TintColor = Color3.new(1, 1, 1)
			grade.Enabled = true
			tween(grade, 4, { TintColor = Color3.fromRGB(236, 250, 226), Saturation = -0.04 })
			local s = Sfx.loop("RainDrizzle")
			if s then
				table.insert(a.sounds, s)
			end
		else
			box, a.drops = rain(Color3.fromRGB(150, 12, 20), Quality.cap(380, 140), 0.5, 1.3)
			-- a soft purple over everything, the sky's own moon included (a white disc: the grade tints it lavender)
			grade.TintColor = Color3.new(1, 1, 1)
			grade.Enabled = true
			tween(grade, 4, { TintColor = Color3.fromRGB(222, 200, 255), Contrast = 0.06, Saturation = -0.02 })
			-- and the light itself leans purple: ambient + the fog, half-way there, put back when he dies
			a.restore = { { Lighting, { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient } } }
			tween(Lighting, 4, {
				Ambient = Lighting.Ambient:Lerp(Color3.fromRGB(104, 80, 132), 0.5),
				OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(Color3.fromRGB(132, 100, 170), 0.5),
			})
			local atm = Lighting:FindFirstChildOfClass("Atmosphere")
			if atm then
				table.insert(a.restore, { atm, { Color = atm.Color, Decay = atm.Decay } })
				tween(atm, 4, {
					Color = atm.Color:Lerp(Color3.fromRGB(104, 72, 138), 0.6),
					Decay = atm.Decay:Lerp(Color3.fromRGB(78, 48, 104), 0.6),
				})
			end
			local s = Sfx.loop("RainHeavy")
			if s then
				table.insert(a.sounds, s)
			end
			-- the lightning's flash
			a.flash = Instance.new("ColorCorrectionEffect")
			a.flash.Name = "BossLightning"
			a.flash.Parent = Lighting
			table.insert(a.parts, a.flash)
			task.spawn(function()
				task.wait(2.5)
				while active == a do
					strike(a)
					task.wait(7 + math.random() * 9)
				end
			end)
		end
		table.insert(a.parts, box)
		a.rainParts, a.rainCFs = {}, {}
	end
	for _, s in a.sounds do
		local full = s.Volume
		s.Volume = 0
		tween(s, 3, { Volume = full })
	end
	-- per frame: rain follows the camera, quake dust near the boss
	local rng = Random.new()
	resetThrough()
	local span = 2 * RAIN_R
	a.conn = RunService.RenderStepped:Connect(function(dt)
		local pos = cam.CFrame.Position
		if a.drops then
			-- ramps in over 3 s
			local live = math.floor(#a.drops * math.clamp((os.clock() - a.rainAt) / 3, 0, 1))
			local parts, cfs = a.rainParts, a.rainCFs
			for i, d in a.drops do
				local p = d.pos
				if p then
					p += FALL * dt
					-- the box moves with you: out one side, back in the other (same height, its new column's surface)
					local dx, dz = p.X - pos.X, p.Z - pos.Z
					if dx > RAIN_R or dx < -RAIN_R or dz > RAIN_R or dz < -RAIN_R then
						p = Vector3.new(
							p.X - span * math.floor((dx + RAIN_R) / span),
							p.Y,
							p.Z - span * math.floor((dz + RAIN_R) / span)
						)
						d.land = landAt(p.X, p.Z, pos.Y)
					end
					if p.Y < d.land or p.Y < pos.Y + RAIN_BOTTOM then
						p = nil -- landed: starts again at the top this same frame
					end
				end
				if not p and i <= live then
					-- the first fill spreads through the whole height; after that drops start at the top
					local top = if d.started then RAIN_TOP + rng:NextNumber(-2, 2) else rng:NextNumber(RAIN_BOTTOM, RAIN_TOP)
					d.started = true
					-- never right in front of your face (close drops read as thick bars)
					local off = Vector3.new(rng:NextNumber(-RAIN_R, RAIN_R), 0, rng:NextNumber(-RAIN_R, RAIN_R))
					if off.Magnitude < 6 then
						off = (off.Magnitude > 0.01 and off.Unit or Vector3.xAxis) * rng:NextNumber(6, 12)
					end
					p = pos + off + Vector3.new(0, top, 0)
					d.land = landAt(p.X, p.Z, pos.Y)
					if p.Y < d.land then
						p = nil -- a column roofed above the top of the box: another try next frame
					end
				end
				d.pos = p
				parts[i] = d.part
				cfs[i] = p and CFrame.new(p) * TILT or HIDE
			end
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if kind == "quake" and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			local d = root and (root.Position - pos).Magnitude or 1e9
			a.dustAt = (a.dustAt or 0) - dt
			if d < 60 and a.dustAt <= 0 then
				local k = 1 - d / 60
				a.dustAt = 0.35 - 0.25 * k
				local off = Vector3.new(math.random(-14, 14), math.random(7, 12), math.random(-14, 14))
				Fx.burst(dust, pos + off, -Vector3.yAxis, math.ceil(3 * k))
				-- a constant low tremor this close to him
				FirstPerson.kick(0.25 * k * (math.random() - 0.5), 0, 0.5 * k * (math.random() - 0.5))
			end
		end
	end)
end

-- each footfall (Boss/init calls this): the quake boss shakes the screen harder and knocks dust and grit loose round you
function Weather.step(model: Model, at: Vector3)
	local a = active
	if not a or a.model ~= model or a.kind ~= "quake" then
		return
	end
	local pos = workspace.CurrentCamera.CFrame.Position
	local d = (at - pos).Magnitude
	if d > 70 then
		return
	end
	local k = 1 - d / 70
	FirstPerson.kick(-2.2 * k, 0, (math.random() < 0.5 and -1 or 1) * 1.6 * k)
	for _ = 1, math.ceil(4 * k) do
		local off = Vector3.new(math.random(-12, 12), math.random(6, 11), math.random(-12, 12))
		Fx.burst(dust, pos + off, -Vector3.yAxis, 4)
		Fx.burst(grit, pos + off, -Vector3.yAxis, 3)
	end
	if k > 0.45 then
		Sfx.play("DustFall")
	end
end

function Weather.stop(model: Model?)
	local a = active
	if not a or (model and a.model ~= model) then
		return
	end
	active = nil
	if a.conn then
		a.conn:Disconnect()
	end
	for _, r in a.restore or {} do
		tween(r[1], 4, r[2])
	end
	for _, p in a.parts do
		task.delay(if p.Name == "BossRain" then 0 else 3.2, p.Destroy, p)
	end
	for _, s in a.sounds do
		tween(s, 3, { Volume = 0 })
		task.delay(3.1, s.Destroy, s)
	end
	tween(grade, 4, { TintColor = Color3.new(1, 1, 1), Contrast = 0, Saturation = 0 })
	task.delay(4.1, function()
		if not active then
			grade.Enabled = false
		end
	end)
end

return Weather
