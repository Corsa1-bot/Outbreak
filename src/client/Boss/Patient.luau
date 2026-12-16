-- THE PATIENT's VFX + sound (server: Zombie/Bosses/Patient). Timelines (assets/design/Map2Bosses/abilities.md):
-- LIGHTS OUT  anticipation (Release 1.3 s): it arches back; electricity crawls over it (shock-therapy arcs), the lamps
--               near it buzz and stutter harder and harder, the camera trembles close by.
--             climax: the shriek; every lamp in the map SURGES (a white pop) then dies in a wave running out from it,
--               neon goes dead, the screen drops to a cold dark grade, the power-down burst + breaker clunks.
--             linger (the dark, Time s): its eyes burn cold, faint arcs flicker over it now and then (you glimpse it),
--               your own eyes adjust (a weak warm light round you), its throat clicks as it listens.
--             release: the lamps stutter back on (failed strikes, buzz) and the grade lifts; on its death a surge first.
-- NOISE       a ring of sound at whoever made the noise (shots: a ring standing up + one on the floor; reloads and
--               sprints: the floor ring), red when it is the hunted player's.
-- HUNTED      you: a heartbeat, red edges pulsing, its click when it locks on.
-- POUNCE      a soft cold ring where it will land, its eyes streak in, the landing lights it in a cold flash.
-- Late join / reconnect: workspace attr Blackout (server time the lights return) puts you straight in the dark.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Impacts = require(script.Parent.Impacts)

local Patient = {}
local rng = Kit.rng
local COLD = Color3.fromRGB(170, 200, 255)
local VOLT = Color3.fromRGB(150, 180, 255)
local RED = Color3.fromRGB(255, 60, 50)

local kit = Lightning.kit(VOLT)
local boss -- the tracked Patient

-- ---------------------------------------------------------------- the dark
local dark = nil -- { h = Room handle, neon = {}, grade, light, t0, outAt, backAt }
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "Blackout"
grade.Enabled = false
grade.Parent = Lighting

local function neonParts()
	local list = {}
	local map = workspace:FindFirstChild("Map")
	for _, d in map and map:GetDescendants() or {} do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(list, { part = d, color = d.Color })
		end
	end
	return list
end

local function lightsBack(surge: boolean)
	local d = dark
	if not d or d.backAt then
		return
	end
	d.backAt = os.clock()
	d.surge = surge
	Kit.sound("PowerBreaker", nil)
	task.delay(0.35, Kit.sound, "PowerBreaker", nil)
	-- the grade lifts as they come back; the lamps strike (Room driver below); neon buzzes on with them
	for _, n in d.neon do
		task.delay(rng:NextNumber(0.3, 1.6), function()
			if dark == d and n.part.Parent then
				for _ = 1, rng:NextInteger(1, 3) do
					n.part.Material = Enum.Material.Neon
					task.wait(rng:NextNumber(0.03, 0.08))
					n.part.Material = Enum.Material.SmoothPlastic
					task.wait(rng:NextNumber(0.05, 0.14))
				end
				n.part.Material = Enum.Material.Neon
				n.part.Color = n.color
			end
		end)
	end
	task.delay(2.2, function()
		if dark ~= d then
			return
		end
		Room.release(d.h)
		for _, n in d.neon do
			if n.part.Parent then
				n.part.Material, n.part.Color = Enum.Material.Neon, n.color
			end
		end
		for k, v in d.lighting do
			Lighting[k] = v
		end
		grade.Enabled = false
		if d.eye then
			d.eye:Destroy()
		end
		if d.conn then
			d.conn:Disconnect()
		end
		dark = nil
	end)
end

-- the lamps die in a wave out from `from` (nil = all at once: late join)
local function lightsOut(from: Vector3?, untilAt: number)
	if dark then
		dark.untilAt = untilAt
		return
	end
	local d = { t0 = os.clock(), untilAt = untilAt, neon = neonParts(), lighting = {} }
	dark = d
	d.h = Room.grab(from or Vector3.zero, 1e5)
	for _, s in d.h.lights do
		s.out = from and (s.pos - from).Magnitude / 140 * 0.7 or 0 -- seconds until it dies
	end
	Room.drive(d.h, function(s)
		local t = os.clock() - d.t0
		if d.backAt then
			-- coming back: failed strikes, then on (a surge first after its death)
			local b = os.clock() - d.backAt - (s.seed % 1) * 0.9
			local level = b < 0 and 0 or b < 0.5 and ((math.noise(s.seed, b * 18) > 0.1) and 0.8 or 0) or 1
			if d.surge and b > 0.5 and b < 0.9 then
				level = 1.5 - (b - 0.5) * 1.25
			end
			s.light.Brightness = s.base * level
			return
		end
		local u = t - s.out
		local level = u < -0.12 and 1 or u < 0 and 1.7 or u < 0.25 and ((math.noise(s.seed, u * 30) > 0) and 0.4 or 0) or 0
		s.light.Brightness = s.base * level
	end)
	for _, n in d.neon do
		local wait_ = from and (n.part.Position - from).Magnitude / 140 * 0.7 or 0
		task.delay(wait_, function()
			if dark == d and not d.backAt and n.part.Parent then
				n.part.Material = Enum.Material.SmoothPlastic
				n.part.Color = n.color:Lerp(Color3.new(0, 0, 0), 0.75)
			end
		end)
	end
	for _, k in { "Ambient", "OutdoorAmbient", "Brightness" } do
		d.lighting[k] = Lighting[k]
	end
	-- the grade: dark, cold, drained; eased in over the wave, out when the lamps return
	grade.Enabled = true
	local cam = workspace.CurrentCamera
	local eyeHost = Kit.part("EyesAdjust", Vector3.one * 0.2, cam.CFrame)
	eyeHost.Transparency = 1
	local eye = Instance.new("PointLight")
	eye.Color, eye.Range, eye.Brightness, eye.Shadows = Color3.fromRGB(255, 214, 170), 13, 0, false
	eye.Parent = eyeHost
	d.eye = eyeHost
	d.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - d.t0
		local k = math.clamp((t - 0.25) / 0.8, 0, 1)
		if d.backAt then
			k = math.max(0, 1 - (os.clock() - d.backAt) / 1.6)
		end
		grade.Brightness = -0.07 * k
		grade.Contrast = 0.18 * k
		grade.Saturation = -0.5 * k
		grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 168, 210), k)
		Lighting.Ambient = d.lighting.Ambient:Lerp(Color3.new(0, 0, 0), 0.75 * k)
		Lighting.OutdoorAmbient = d.lighting.OutdoorAmbient:Lerp(Color3.new(0, 0, 0), 0.75 * k)
		-- your eyes adjust: a weak warm light round you, a few seconds into the dark
		eyeHost.CFrame = cam.CFrame * CFrame.new(0, -0.6, -1)
		eye.Brightness = 0.55 * math.clamp((t - 1.5) / 2.5, 0, 1) * k
	end)
end

-- ---------------------------------------------------------------- events
local function eyes(model: Model): BasePart?
	local head = model:FindFirstChild("Head")
	if not head or head:FindFirstChild("PatientGlow") then
		return head
	end
	-- two small cold eyes + a faint light (it is how you find it in the dark); its own model has designed eyes: light only
	local own = false
	for _, d in head:GetDescendants() do
		if d:IsA("BasePart") and d.Name:match("Eye$") then
			own = true
			break
		end
	end
	for _, x in own and {} or { -0.22, 0.22 } do
		local e = Instance.new("Part")
		e.Name = "PatientEyes"
		e.Shape = Enum.PartType.Ball
		e.Size = Vector3.one * 0.16
		e.Material = Enum.Material.Neon
		e.Color = COLD
		e.CanCollide, e.CanQuery, e.CanTouch, e.Massless, e.CastShadow = false, false, false, true, false
		-- PatientBoss: the head box also spans his horns, so by its size an eye hung in the air: on the (tilted) blindfold
		e.CFrame = head.CFrame * (if model:GetAttribute("ModelKey") == "PatientBoss"
			then CFrame.new(0.115, -0.007, -0.87) * CFrame.Angles(0, 0, math.rad(19.5)) * CFrame.new(x * 1.3, 0, 0)
			else CFrame.new(x * head.Size.X / 1.2, head.Size.Y * 0.08, -head.Size.Z * 0.49))
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, e
		w.Parent = e
		e.Parent = head
	end
	local l = Instance.new("PointLight")
	l.Name = "PatientGlow"
	l.Color, l.Range, l.Brightness, l.Shadows = COLD, 7, 0.6, false
	l.Parent = head
	return head
end

function Patient.Shriek(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local lead = math.max(0.3, (e.at or workspace:GetServerTimeNow() + 1.3) - workspace:GetServerTimeNow())
	-- shock-therapy arcs crawl over it, harder as it builds
	Lightning.body(b, kit, VOLT, lead + 0.4)
	-- the lamps near it buzz and stutter, worse and worse
	local h = Room.grab(root.Position, 60)
	local t0 = os.clock()
	Room.drive(h, function(s)
		local k = math.clamp((os.clock() - t0) / lead, 0, 1) ^ 1.6
		local near = 1 - s.d / 60
		local drop = math.noise(s.seed, (os.clock() - t0) * (8 + 26 * k)) > 0.35 - 0.6 * k * near
		s.light.Brightness = s.base * (drop and 0.15 or 1)
		s.light.Color = s.color:Lerp(COLD, 0.5 * k * near)
	end)
	task.delay(lead, Room.release, h)
	Kit.sound("FlickerBuzz", root, 80, 10)
	task.delay(math.max(0, lead - 0.25), function()
		Kit.sound("PatientShriek", b:FindFirstChild("Head") or root, 280, 22)
		Kit.sound("PatientShriekBody", b:FindFirstChild("Head") or root, 280, 22)
	end)
	Kit.timeline(lead, function(u)
		local k = Kit.felt(root.Position, 22)
		if k > 0 then
			local a = 0.5 * k * u ^ 1.6
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	end)
end

function Patient.LightsOut(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	local from = root and root.Position or workspace.CurrentCamera.CFrame.Position
	lightsOut(from, workspace:GetServerTimeNow() + (e.time or 16))
	Kit.sound("PowerDown", nil)
	Kit.sound("PowerBreaker", nil)
	task.delay(0.25, Kit.sound, "PowerBreaker", nil)
	if root then
		Fx.burst(kit.flare, root.Position + Vector3.new(0, 2, 0), Vector3.yAxis, 2)
		Kit.flash(root.Position + Vector3.new(0, 3, 0), COLD, 3.2, 18, 0.6)
		Kit.floorRing(from - Vector3.new(0, 2.5, 0), 2, 34, 0.9, COLD, 0.55, 1.4)
	end
	local k = Kit.felt(from, 40)
	if k > 0 then
		FirstPerson.kick(-6 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
		Kit.fov(5 * k, 0.7)
	end
	-- in the dark it flickers with stray arcs now and then (where it is, for a blink)
	task.spawn(function()
		while dark and not dark.backAt and b and b.Parent do
			task.wait(rng:NextNumber(0.9, 2.2))
			local d2 = b:FindFirstChild("HumanoidRootPart")
			if dark and not dark.backAt and d2 and Kit.near(d2.Position, 120) then
				Lightning.body(b, kit, VOLT, 0.35)
				Kit.flash(d2.Position + Vector3.new(0, 2, 0), VOLT, 1.6, 12, 0.25)
			end
		end
	end)
end

function Patient.LightsBack(e)
	lightsBack(e.why == "death")
end

-- a ring of sound where someone made noise (red if it is the hunted player's)
function Patient.Noise(e)
	if typeof(e.pos) ~= "Vector3" or not dark then
		return
	end
	local who = e.player
	local hunted = typeof(who) == "Instance" and who:GetAttribute("Hunted")
	local loud = math.clamp(e.loud or 0.3, 0.15, 1)
	local col = hunted and RED or COLD
	local f = Kit.floor(e.pos, 8)
	local g = f and f.Position or e.pos - Vector3.new(0, 3, 0)
	Kit.floorRing(g, 0.8, 4 + 9 * loud, 0.7, col, 0.5 + 0.35 * loud, 1.6)
	if e.why == "shot" then
		Kit.airRing(e.pos + Vector3.new(0, 1, 0), 0.5, 2.5 + 3 * loud, 0.45, col, 0.35)
	end
end

function Patient.PounceWarn(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local lead = math.max(0.2, (e.at or workspace:GetServerTimeNow() + 1) - workspace:GetServerTimeNow())
	Kit.floorRing(e.pos, (e.radius or 7) * 1.3, (e.radius or 7) * 0.5, lead, COLD, 0.5, 1.2)
	local b = e.boss
	local head = typeof(b) == "Instance" and b:FindFirstChild("Head")
	if head then
		Kit.sound("PatientLock", head, 120, 10)
	end
end

function Patient.Pounce(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local f = Kit.floor(e.pos, 8)
	local g = f and f.Position or e.pos
	Kit.sound("PatientPounce", g, 180, 14)
	if not e.rush then
		Kit.sound("BossSlam", g, 160, 12, 1.15, 0.8)
		Impacts.cracks(g, f and f.Normal or Vector3.yAxis, 3.5, Color3.fromRGB(26, 24, 22))
		Kit.chunks(g, 8, 0.8, f and f.Instance.Color or Color3.fromRGB(90, 86, 80), f and f.Instance:IsA("BasePart") and f.Instance.Material or Enum.Material.Concrete)
	end
	-- (the rush: it skids to a stop out of a low dash, no landing; user 2026-12-14 "shouldn't jump")
	Kit.floorRing(g, 1, (e.radius or 7) * (e.rush and 0.9 or 1.3), 0.5, COLD, 0.7, 1.6)
	DustPuff.at(g + Vector3.new(0, 0.4, 0), Vector3.yAxis, "large") -- the asylum's dust, shaken up (user pick 2026-12-14)
	DustPuff.sift(g)
	Kit.flash(g + Vector3.new(0, 3, 0), COLD, 3, 16, 0.35)
	local b = e.boss
	if typeof(b) == "Instance" then
		Lightning.body(b, kit, VOLT, 0.5)
	end
	local k = Kit.felt(g, 36) * (e.rush and 0.5 or 1)
	if k > 0 then
		FirstPerson.kick(-8 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
	end
end

-- ---------------------------------------------------------------- hunted (local player)
function Patient.start()
	local player = Players.LocalPlayer
	local edges = Kit.edges("Hunted", Color3.fromRGB(120, 10, 10), 0.22)
	local pulse
	player:GetAttributeChangedSignal("Hunted"):Connect(function()
		if player:GetAttribute("Hunted") then
			Kit.sound("PatientLock", nil, nil, nil, 1, 0.6)
			FirstPerson.kick(-2, 0, (rng:NextNumber() - 0.5) * 3)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local on = player:GetAttribute("Hunted") and dark and not dark.backAt
		if not on then
			edges(0)
			if pulse then
				pulse:Destroy()
				pulse = nil
			end
			return
		end
		pulse = pulse or Sfx.loop("HuntedPulse")
		local beat = (os.clock() * 1.6) % 1
		local thump = math.max(math.exp(-((beat - 0.05) / 0.05) ^ 2), 0.7 * math.exp(-((beat - 0.2) / 0.05) ^ 2))
		edges(0.25 + 0.35 * thump)
	end)
	-- joined (or respawned the client) while it is dark
	local at = workspace:GetAttribute("Blackout")
	if type(at) == "number" and at > workspace:GetServerTimeNow() then
		lightsOut(nil, at)
	end
	workspace:GetAttributeChangedSignal("Blackout"):Connect(function()
		local v = workspace:GetAttribute("Blackout")
		if v == nil and dark then
			task.delay(0.2, lightsBack, false) -- (LightsBack normally got here first)
		end
	end)
end

function Patient.track(model: Model)
	boss = model
	eyes(model)
	if type(workspace:GetAttribute("Blackout")) == "number" and not dark then
		lightsOut(nil, workspace:GetAttribute("Blackout"))
	end
end

function Patient.untrack(model: Model)
	if boss == model then
		boss = nil
	end
end

function Patient.dead(e)
	lightsBack(true)
	Patient.untrack(e.boss)
end

return Patient
