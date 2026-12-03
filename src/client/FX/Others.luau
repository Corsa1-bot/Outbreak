-- Other players, as this client sees them (co-op). User 2026-12-02: "can't see what players are holding gun wise or their
-- bullets shooting"; 2026-12-03: "have the players able to see all movement from their teammates including sprint,
-- bullet tracers, crouching, aim in".
--   * every teammate is posed in third person on top of Roblox's own walk animation, by state:
--       hold (hip fire, gun level, torso bladed) / ADS (gun up at the shoulder, head down the sights) / sprint (gun
--       low and across, run stride) / crouch (kneel; crouch-walk when moving) / slide (low, leaning back, lead leg out)
--       / reload (left hand to the belt and back up to the well, gun canted) / melee hold + swings / a kick per shot,
--     and the upper body pitches to where they look. States come from char attrs Pose (flags) + Pitch, which the owner
--     sends here through the server (remote Pose, Services/HeldGun), and player attr Reloading (Services/Combat).
--     Every state is a weight eased toward 0/1, so poses blend, never snap.
--   * every shot a teammate fires (remote OthersShot) plays at THEIR gun: the gun's fire sound in 3D at the muzzle, a
--     muzzle flash and a light, and a tracer to where each bullet / pellet landed. Area guns (Thumper / Quarrel / Nova
--     rounds, Arc Coil, Gale) draw their own round / bolt / gust from that muzzle (FX/WeaponFX), so only the flash here.
--     Melee swings come on the same remote ({ swing = n }) and play a swing pose + whoosh.
--   * this client's own held gun stays hidden (first person shows the viewmodel)
-- Cost (perf pass #488): states and joints are cached per character; a teammate off screen is skipped, one far away is
-- re-posed every 3rd frame (its last pose is still written each frame, the Animator would undo it otherwise).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Sfx = require(script.Parent.Sfx)
local Quality = require(script.Parent.Quality)

local me = Players.LocalPlayer
local studio = RunService:IsStudio()
local Others = {}

-- Pose flags (the owner's client sends them; Services/HeldGun stores them in char attr Pose)
local SPRINT, CROUCH, SLIDE, AIM = 1, 2, 4, 8
Others.FLAGS = { Sprint = SPRINT, Crouch = CROUCH, Slide = SLIDE, Aim = AIM }

local rad, sin, cos, exp, clamp, max = math.rad, math.sin, math.cos, math.exp, math.clamp, math.max
local I = CFrame.identity
local function A(x, y, z)
	return CFrame.Angles(rad(x), rad(y or 0), rad(z or 0))
end
-- an arm: rolled out (+ = away from the body on the right arm), pitched forward, then swung about the torso's up axis
-- (+ = to the left)
local function arm(pitch, yaw, roll)
	return CFrame.Angles(0, rad(yaw or 0), 0) * CFrame.Angles(rad(pitch), 0, 0) * CFrame.Angles(0, 0, rad(roll or 0))
end
-- waist / neck: turned (+ = to the left), then pitched (+ = back), then rolled
local function turn(yaw, pitch, roll)
	return CFrame.Angles(0, rad(yaw or 0), 0) * CFrame.Angles(rad(pitch or 0), 0, 0) * CFrame.Angles(0, 0, rad(roll or 0))
end

local UPPER = { "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist" }
local ARMS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist" }
local LEGS = { "Root", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local ALL = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }

-- upper-body poses (torso bladed to the right, the arms swung back left so the gun points straight ahead)
local HIP = {
	Waist = turn(-15), Neck = turn(15),
	RightShoulder = arm(80, 15), RightElbow = I, RightWrist = I,
	LeftShoulder = arm(72, -38, -6), LeftElbow = A(22), LeftWrist = I,
}
local ADS = {
	Waist = turn(-28, 2), Neck = turn(28, -12, -10),
	RightShoulder = arm(96, 30, 4), RightElbow = A(4), RightWrist = A(-6),
	LeftShoulder = arm(88, -30, -4), LeftElbow = A(14), LeftWrist = I,
}
local SPRINT_UP = {
	Waist = turn(-22, -6), Neck = turn(22, 6),
	RightShoulder = arm(22, 38, 6), RightElbow = A(38), RightWrist = A(-10),
	LeftShoulder = arm(34, -42, -4), LeftElbow = A(48), LeftWrist = I,
}
local MELEE_HOLD = {
	Waist = turn(-10), Neck = turn(10),
	RightShoulder = arm(38, 12, 6), RightElbow = A(55), RightWrist = I,
	LeftShoulder = arm(42, -22, -6), LeftElbow = A(72), LeftWrist = I,
}
-- reload: the gun lowered and canted, the left hand down to the belt for a fresh mag and back up to the well
local RELOAD_BASE = {
	Waist = turn(-15, -4), Neck = turn(15, -14),
	RightShoulder = arm(62, 26, 4), RightElbow = A(12), RightWrist = A(0, -28, 0),
}
local RELOAD_LEFT = { -- u, left shoulder, left elbow
	{ 0, arm(66, -36, -6), A(24) },
	{ 0.22, arm(18, -8, -12), A(46) },
	{ 0.42, arm(16, -6, -12), A(50) },
	{ 0.7, arm(52, -40, -4), A(58) },
	{ 0.85, arm(60, -38, -4), A(40) },
	{ 1, arm(66, -36, -6), A(24) },
}
-- melee swings: wind-up, strike across, recover (odd swings right-high to left-low, even ones a backhand)
local SWINGS = {
	{
		{ 0, nil },
		{ 0.1, { Waist = turn(-32, 4), RightShoulder = arm(150, -30, 25), RightElbow = A(45) } },
		{ 0.22, { Waist = turn(26, -10), RightShoulder = arm(55, 50, -10), RightElbow = A(8) } },
		{ 0.3, { Waist = turn(28, -10), RightShoulder = arm(45, 55, -12), RightElbow = A(10) } },
	},
	{
		{ 0, nil },
		{ 0.1, { Waist = turn(26, 0), RightShoulder = arm(60, 55, -10), RightElbow = A(70) } },
		{ 0.22, { Waist = turn(-30, -4), RightShoulder = arm(110, -40, 30), RightElbow = A(12) } },
		{ 0.3, { Waist = turn(-32, -4), RightShoulder = arm(105, -45, 32), RightElbow = A(14) } },
	},
}
local SWING_TIME = 0.48

-- leg poses (Root carries the drop: the Humanoid keeps its hip height, only the drawn body goes down)
local KNEEL = {
	Root = CFrame.new(0, -0.5, 0) * A(-4), Waist = turn(0, -8), Neck = turn(0, 6),
	LeftHip = A(80, 0, -4), LeftKnee = A(-95), LeftAnkle = A(15),
	RightHip = A(22, 0, 6), RightKnee = A(-108), RightAnkle = A(80),
}
local SLIDE_POSE = {
	Root = CFrame.new(0, -0.95, 0) * A(24), Waist = turn(0, -16), Neck = turn(0, -8),
	LeftHip = A(78, 0, -6), LeftKnee = A(-10), LeftAnkle = A(-20),
	RightHip = A(28, 0, 10), RightKnee = A(-105), RightAnkle = A(40),
}
-- a stride: crouch-walk / run, from the phase (0..2pi per two steps)
local function stride(p, base, swing, lift, root)
	local out = { Root = root, Waist = base.Waist, Neck = base.Neck }
	for side, q in { Left = p, Right = p + math.pi } do
		local hip = base.hip + swing * sin(q)
		local knee = base.knee - lift * max(0, cos(q - 0.4)) ^ 1.4
		out[side .. "Hip"] = A(hip, 0, side == "Left" and -3 or 3)
		out[side .. "Knee"] = A(knee)
		out[side .. "Ankle"] = A(-(hip + knee) * 0.6 + base.ankle)
	end
	return out
end
local RUN_BASE = { hip = 6, knee = -14, ankle = 6, Waist = turn(0, -8), Neck = turn(0, 4) }
local CWALK_BASE = { hip = 52, knee = -80, ankle = 20, Waist = turn(0, -10), Neck = turn(0, 6) }

local KICK = A(6)
local SWING_SOUND = { Knife = "KnifeSwing", Firebreak = "FirebreakWhoosh", Hawk = "HawkWhoosh", Ripsaw = "MeleeWhooshHeavy" }

local function isMelee(name)
	local c = Weapons[name]
	return name ~= nil and name ~= "" and not (type(c) == "table" and c.Mag)
end

local function muzzleOf(char)
	local gun = char and char:FindFirstChild("HeldGun")
	local m = gun and gun:FindFirstChild("Muzzle", true)
	if m and m:IsA("Attachment") then
		return m.WorldPosition
	end
	return m and m:IsA("BasePart") and m.Position or nil
end

-- where a teammate's shot leaves their drawn gun (FX/WeaponFX starts their rounds / arcs / gusts here too)
function Others.muzzle(player)
	return player and player ~= me and muzzleOf(player.Character) or nil
end

-- Tracers and flashes are pooled and moved by one per-frame loop (perf pass 2026-12-03: a teammate's shotgun made 8
-- parts + 8 tweens a shot); a low device budget keeps fewer in the air (FX/Quality).
local MAX_TRACERS = 48
local flying = {} -- { part, from, dir, len, t0, dur }
local spareTracers, spareFlashes = {}, {}

local function tracer(from, to)
	local len = (to - from).Magnitude
	if len < 0.5 or #flying >= Quality.cap(MAX_TRACERS, 12) then
		return
	end
	local p = table.remove(spareTracers)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 214, 140)
	end
	p.Size = Vector3.new(0.06, 0.06, math.min(len, 6))
	-- a short streak flying from the muzzle to the hit
	local dir = (to - from).Unit
	p.CFrame = CFrame.lookAt(from + dir * p.Size.Z / 2, to)
	p.Parent = workspace.CurrentCamera
	table.insert(flying, { p, from, dir, len, os.clock(), clamp(len / 600, 0.04, 0.12) })
end

local function flash(at)
	local p = table.remove(spareFlashes)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 190, 90)
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 0.3
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 180, 90), 12, 3, false
		l.Parent = p
	end
	p.Position = at
	p.Parent = workspace.CurrentCamera
	task.delay(0.05, function()
		p.Parent = nil
		table.insert(spareFlashes, p)
	end)
end

RunService.RenderStepped:Connect(function()
	if #flying == 0 then
		return
	end
	local now = os.clock()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local p, from, dir, len = f[1], f[2], f[3], f[4]
		local u = (now - f[5]) / f[6]
		if u >= 1 then
			p.Parent = nil
			table.insert(spareTracers, p)
			table.remove(flying, i)
		else
			-- the streak's centre runs from half a streak past the muzzle to half one short of the hit
			local half = p.Size.Z / 2
			local at = from + dir * (half + (len - 2 * half) * u)
			p.CFrame = CFrame.lookAt(at, at + dir)
		end
	end
end)

-- per-character state: joints, eased weights, what we last wrote
local rigs = setmetatable({}, { __mode = "k" }) -- character -> rig

local function rigOf(char)
	local r = rigs[char]
	if r then
		return r
	end
	r = { m = {}, wrote = {}, final = {}, w = { hold = 0, sprint = 0, aim = 0, reload = 0, crouch = 0, slide = 0, run = 0, cwalk = 0 },
		pitch = 0, phase = 0, kick = 0, swingAt = -1, swingN = 1, reloadAt = 0, frame = 0, idle = true }
	for _, n in ALL do
		local m = char:FindFirstChild(n, true)
		r.m[n] = m and m:IsA("Motor6D") and m or nil
	end
	rigs[char] = r
	return r
end

local function ease(cur, target, k, dt)
	return cur + (target - cur) * (1 - exp(-k * dt))
end

local function keyed(keys, u, slot)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if u <= b[1] then
			local t = (u - a[1]) / (b[1] - a[1])
			t = t * t * (3 - 2 * t)
			return a[slot]:Lerp(b[slot], t)
		end
	end
	return keys[#keys][slot]
end

-- the swing's pose for one joint at time t (nil = this joint isn't in the swing)
local function swingPose(r, joint, t, base)
	local keys = SWINGS[(r.swingN - 1) % #SWINGS + 1]
	local prev, prevT = base, 0
	for i = 2, #keys do
		local k = keys[i]
		local v = k[2][joint]
		if not v then
			return nil
		end
		if t <= k[1] then
			local u = (t - prevT) / (k[1] - prevT)
			u = u * u * (3 - 2 * u)
			return prev:Lerp(v, u)
		end
		prev, prevT = v, k[1]
	end
	-- recover to the hold
	local u = clamp((t - prevT) / (SWING_TIME - prevT), 0, 1)
	u = u * u * (3 - 2 * u)
	return prev:Lerp(base, u)
end

-- work out and write one character's pose; `redo` = recompute (else re-write the last one)
local function pose(char, r, src, dt, redo)
	local m = r.m
	if not redo then
		for n, cf in r.final do
			local motor = m[n]
			if motor then
				motor.Transform = cf
				r.wrote[n] = cf
			end
		end
		return
	end
	local now = os.clock()
	local flags = char:GetAttribute("Pose") or 0
	local downed = src:GetAttribute("Downed") == true
	local holding = char:GetAttribute("Holding")
	local melee = holding and isMelee(holding)
	local reloading = src:GetAttribute("Reloading") == true and not melee
	if reloading and not r.reloading then
		r.reloadAt = now
	end
	r.reloading = reloading
	local root = char:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity or Vector3.zero
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local moving = speed > 1.5

	local w = r.w
	local function on(f)
		return not downed and bit32.band(flags, f) ~= 0
	end
	local sliding = on(SLIDE)
	local sprinting = on(SPRINT) and not sliding
	local crouched = on(CROUCH) and not sliding
	w.hold = ease(w.hold, holding and 1 or 0, 10, dt)
	w.sprint = ease(w.sprint, sprinting and holding and not reloading and 1 or 0, 9, dt)
	w.aim = ease(w.aim, on(AIM) and not melee and not reloading and 1 or 0, 14, dt)
	w.reload = ease(w.reload, reloading and 1 or 0, 10, dt)
	w.crouch = ease(w.crouch, crouched and 1 or 0, 9, dt)
	w.slide = ease(w.slide, sliding and 1 or 0, 14, dt)
	w.run = ease(w.run, sprinting and moving and 1 or 0, 8, dt)
	w.cwalk = ease(w.cwalk, crouched and moving and 1 or 0, 8, dt)
	r.pitch = ease(r.pitch, clamp(char:GetAttribute("Pitch") or 0, -70, 70), 12, dt)
	r.kick = r.kick * exp(-16 * dt)
	local swingT = now - r.swingAt
	local swinging = swingT >= 0 and swingT < SWING_TIME

	local sum = w.hold + w.crouch + w.slide + w.run + w.cwalk + r.kick + math.abs(r.pitch) * 0.05
	if sum < 0.002 and not swinging then
		if not r.idle then
			-- hand the body back to the Animator: whatever we wrote last goes back to rest
			for n, motor in m do
				if motor.Transform == r.wrote[n] then
					motor.Transform = I
				end
			end
			table.clear(r.wrote)
			table.clear(r.final)
			r.idle = true
		end
		return
	end
	r.idle = false

	-- what the Animator put there this frame (a joint it doesn't drive still holds what we wrote: read that as rest)
	local anim = {}
	for n, motor in m do
		local t = motor.Transform
		anim[n] = (t == r.wrote[n]) and I or t
	end

	-- upper body: hold -> sprint -> ADS -> reload, each eased in by its weight
	local U = {}
	local base = melee and MELEE_HOLD or HIP
	for _, n in UPPER do
		local cf = base[n]
		if w.sprint > 0.001 then
			cf = cf:Lerp(SPRINT_UP[n], w.sprint)
		end
		if w.aim > 0.001 then
			cf = cf:Lerp(ADS[n], w.aim)
		end
		U[n] = cf
	end
	if w.reload > 0.001 then
		local period = 1.5
		local cfg = Weapons[holding]
		if type(cfg) == "table" then
			period = clamp(cfg.ShellTime or cfg.Reload or 1.5, 0.4, 3)
		end
		local u = ((now - r.reloadAt) / period) % 1
		for n, cf in RELOAD_BASE do
			U[n] = U[n]:Lerp(cf, w.reload)
		end
		U.LeftShoulder = U.LeftShoulder:Lerp(keyed(RELOAD_LEFT, u, 2), w.reload)
		U.LeftElbow = U.LeftElbow:Lerp(keyed(RELOAD_LEFT, u, 3), w.reload)
	end
	if swinging then
		for _, n in { "Waist", "RightShoulder", "RightElbow" } do
			local cf = swingPose(r, n, swingT, U[n])
			if cf then
				U[n] = cf
			end
		end
	end

	-- legs: run / crouch (kneel or crouch-walk) / slide
	local legW = math.min(1, w.run + w.crouch + w.slide)
	local L
	if legW > 0.001 then
		local s = speed
		if w.run > 0.001 or w.cwalk > 0.001 then
			-- one stride cycle per ~7 studs running, ~3.6 crouched
			r.phase = (r.phase + dt * s / (w.cwalk > w.run and 3.6 or 7) * math.pi * 2) % (math.pi * 2)
		end
		local p = r.phase
		L = {}
		local run = w.run > 0.001 and stride(p, RUN_BASE, 40, 75, CFrame.new(0, -0.05 + 0.1 * math.abs(cos(p)), 0) * A(-6, 5 * sin(p), 0))
		local crouch = KNEEL
		if w.cwalk > 0.001 then
			local cw = stride(p, CWALK_BASE, 22, 18, CFrame.new(0, -0.3 + 0.03 * math.abs(cos(p)), 0) * A(-6))
			crouch = {}
			for _, n in ALL do
				local a, b = KNEEL[n], cw[n]
				crouch[n] = a and b and a:Lerp(b, w.cwalk) or a or b
			end
		end
		local wc = w.crouch + w.slide
		for _, n in { "Root", "Waist", "Neck", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" } do
			local cf = run and run[n] or I
			if wc > 0.001 then
				local low = crouch[n] or I
				if w.slide > 0.001 then
					low = low:Lerp(SLIDE_POSE[n] or I, w.slide / wc)
				end
				cf = cf:Lerp(low, math.min(1, wc / math.max(legW, 1e-3)))
			end
			L[n] = cf
		end
	end

	-- compose and write
	local final = r.final
	local pitch = r.pitch
	local hw = w.hold
	local armW = hw
	if swinging then
		-- (a swing with nothing in hand still shows: it eases in and out on its own)
		local a, b = clamp(swingT / 0.08, 0, 1), clamp((SWING_TIME - swingT) / 0.12, 0, 1)
		armW = max(hw, a * a * (3 - 2 * a) * b * b * (3 - 2 * b))
	end
	local function put(n, cf)
		local motor = m[n]
		if motor then
			motor.Transform = cf
			r.wrote[n] = cf
			final[n] = cf
		end
	end
	for _, n in ARMS do
		local a = anim[n]
		if a then
			local cf = a:Lerp(U[n], armW)
			if n == "RightShoulder" or n == "LeftShoulder" then
				cf = A(pitch * 0.3 * armW) * cf -- the arms carry the last share of the aim pitch
				if r.kick > 0.01 then
					cf = I:Lerp(KICK, r.kick * armW) * cf
				end
			end
			put(n, cf)
		end
	end
	local function legLayer(n)
		return L and L[n] and I:Lerp(L[n], legW) or I
	end
	if anim.Waist then
		put("Waist", A(pitch * 0.7) * anim.Waist * I:Lerp(U.Waist, hw) * legLayer("Waist") * I:Lerp(A(-3), r.kick))
	end
	if anim.Neck then
		put("Neck", A(pitch * 0.3) * anim.Neck * I:Lerp(U.Neck, hw) * legLayer("Neck"))
	end
	for _, n in LEGS do
		local a = anim[n]
		if a then
			if L and L[n] then
				put(n, n == "Root" and a * I:Lerp(L[n], legW) or a:Lerp(L[n], legW))
			elseif r.wrote[n] then
				m[n].Transform = a -- (a layer just ended: give the joint back)
				r.wrote[n], final[n] = nil, nil
			end
		end
	end
end

-- the characters to pose: every other player's, plus (Studio) the Dev teammates in workspace.DevMates
local function each(fn)
	for _, p in Players:GetPlayers() do
		local char = p.Character
		if char and (p ~= me or (studio and me:GetAttribute("DevSeeSelf"))) then
			fn(char, p)
		end
	end
	if studio then
		local mates = workspace:FindFirstChild("DevMates")
		if mates then
			for _, char in mates:GetChildren() do
				fn(char, char)
			end
		end
	end
end

local function rigFromShot(data)
	local shooter = data.shooter
	if typeof(shooter) == "Instance" and shooter:IsA("Player") then
		return shooter.Character
	end
	if studio and typeof(data.rig) == "Instance" then
		return data.rig -- (a Dev teammate)
	end
	return nil
end

-- the owner side: send our own state (flags + look pitch) to the server when it changes, at most 10x a second
local function sendLoop()
	local Movement = require(script.Parent.Parent.Combat.Movement)
	local Aim = require(script.Parent.Parent.Combat.Aim)
	local remote = Remotes.get("Pose")
	local sentFlags, sentPitch, sentAt, acc = -1, 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local char = me.Character
		if not char then
			return
		end
		local flags = 0
		if Movement.sprinting() then
			flags += SPRINT
		end
		if Movement.crouched() then
			flags += CROUCH
		end
		if Movement.sliding then
			flags += SLIDE
		end
		if Aim.amount() > 0.5 then
			flags += AIM
		end
		local look = workspace.CurrentCamera.CFrame.LookVector
		local pitch = math.floor(math.deg(math.asin(clamp(look.Y, -1, 1))) / 3 + 0.5) * 3
		local now = os.clock()
		if flags ~= sentFlags or (math.abs(pitch - sentPitch) >= 3 and now - sentAt > 0.15) then
			sentFlags, sentPitch, sentAt = flags, pitch, now
			remote:FireServer(flags, pitch)
		end
	end)
end

function Others.start()
	Remotes.get("OthersShot").OnClientEvent:Connect(function(data)
		if type(data) ~= "table" or data.shooter == me then
			return
		end
		local char = rigFromShot(data)
		if data.swing then
			-- a melee swing (main-slot melee or the knife)
			if char then
				local r = rigOf(char)
				r.swingAt = os.clock()
				r.swingN = type(data.swing) == "number" and data.swing or r.swingN + 1
				local root = char:FindFirstChild("HumanoidRootPart")
				if root then
					Sfx.play(SWING_SOUND[data.gun] or "MeleeWhooshBlade", root.Position)
				end
			end
			return
		end
		local from = muzzleOf(char) or data.origin
		if typeof(from) ~= "Vector3" then
			return
		end
		if char then
			rigOf(char).kick = 1
		end
		flash(from)
		if data.area then
			return -- the round / bolt / arc / gust and its sound come from FX/WeaponFX
		end
		local cfg = Weapons[data.gun]
		Sfx.play(cfg and cfg.Fire or "PistolFire", from)
		for _, to in data.ends or {} do
			if typeof(to) == "Vector3" then
				tracer(from, to)
			end
		end
	end)

	task.spawn(sendLoop)

	-- our own held gun hidden; every teammate posed. The gun's parts (100-380) are looked up once per gun.
	local gunParts = setmetatable({}, { __mode = "k" }) -- HeldGun model -> its BaseParts
	local last = os.clock()
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		local dt = math.min(now - last, 0.1)
		last = now
		local myChar = me.Character
		if myChar and not (studio and me:GetAttribute("DevSeeSelf")) then
			local gun = myChar:FindFirstChild("HeldGun")
			if gun then
				local parts = gunParts[gun]
				if not parts then
					parts = {}
					for _, d in gun:GetDescendants() do
						if d:IsA("BasePart") then
							table.insert(parts, d)
						end
					end
					gunParts[gun] = parts
					gun.DescendantAdded:Connect(function(d) -- (a part streamed in late)
						if d:IsA("BasePart") then
							table.insert(parts, d)
						end
					end)
				end
				for _, d in parts do
					d.LocalTransparencyModifier = 1
				end
			end
		end
		local cam = workspace.CurrentCamera
		local camPos = cam.CFrame.Position
		each(function(char, src)
			local hum = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")
			if not hum or not root or hum.Health <= 0 then
				return
			end
			local r = rigOf(char)
			r.frame += 1
			r.dt = (r.dt or 0) + dt
			local dist = (root.Position - camPos).Magnitude
			if dist > 400 then
				return
			end
			if dist > 12 then
				local _, onScreen = cam:WorldToViewportPoint(root.Position)
				if not onScreen then
					return
				end
			end
			-- far teammates: a fresh pose every 3rd frame, the last one re-written in between
			local redo = dist < 70 or r.frame % 3 == 0
			pose(char, r, src, math.min(r.dt, 0.5), redo)
			if redo then
				r.dt = 0
			end
		end)
	end)
end

return Others
