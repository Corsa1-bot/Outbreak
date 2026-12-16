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
--   * every shot a teammate fires (remote OthersShot) plays at THEIR gun: the gun's fire sound in 3D at the muzzle (past
--     ~50 studs crossfaded into a distant low-passed boom heard to 400 studs, FX/DistantShot), a
--     muzzle flash and a light, and a tracer to where each bullet / pellet landed. Area guns (Thumper / Quarrel / Nova
--     rounds, Arc Coil, Gale) draw their own round / bolt / gust from that muzzle (FX/WeaponFX), so only the flash here.
--     Melee swings come on the same remote ({ swing = n }) and play a swing pose + whoosh.
--   * a DOWNED teammate (player attr Downed, Services/Survivors) lies on the ground: falls into it over ~0.4 s, on
--     their back propped on the left elbow, pistol held out forward in the right hand (aimed by their look pitch), one
--     knee up; moving = a drag crawl (heels pull, elbow pushes, hips sway); BeingRevived = the right arm reaches up;
--     revived = stands back up over ~0.5 s. Joints only: the root (and the revive prompt on it) stays where it is.
--   * every teammate's held gun is built here from char attr Holding (Shared/Modules/HeldGun); none for our own
--     character (first person shows the viewmodel)
--   * every teammate's held gun wears THEIR skin (user 2026-12-03: "can't see gun skins of other player that's
--     holding"): the owner's player attr Skin_<weapon> (replicated), put on with Shared/Modules/Skin right after the
--     local build and again only when that attr changes. Gloves: Services/Market.
-- Cost (perf pass #488): states and joints are cached per character; a teammate off screen is skipped, one far away is
-- re-posed every 3rd frame (its last pose is still written each frame, the Animator would undo it otherwise).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Sfx = require(script.Parent.Sfx)
local DistantShot = require(script.Parent.DistantShot)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local ElementLook = require(script.Parent.ElementLook)
local Quality = require(script.Parent.Quality)
local HeldGun = require(ReplicatedStorage.Shared.Modules.HeldGun)
local AttachModels = require(ReplicatedStorage.Shared.Modules.AttachModels)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local ShotMod = require(script.Parent.ShotMod)
local ElementFX = require(script.Parent.ElementFX)
local Diag = require(script.Parent.Parent.Diag)
local StepCfg = require(ReplicatedStorage.Shared.Config.Footsteps)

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

-- upper-body poses (torso bladed to the right, the arms swung back left so the gun points straight ahead). The right
-- arm angles were solved in Studio against the Operator rig (2026-12-03): shoulder (pitch, yaw, roll), elbow, wrist
-- (pitch, 0, turn) putting the Grip at a target in root space with the barrel along a target line:
--   hip    grip (0.45, 0.65, -0.95), barrel level ahead      ADS    grip (0.1, 1.67, -0.51), optic at the eye, level
--   sprint grip (0.2, 0.55, -0.7), barrel down and across    melee  grip (0.6, 0.8, -1), blade up and forward
-- The left hand reaches the gun's LeftGrip by IK each frame (leftIK below); the left values here are its starting
-- guesses and the pose when a gun has no LeftGrip.
local HIP = {
	Waist = turn(-20), Neck = turn(20),
	RightShoulder = arm(6, 51, -10), RightElbow = A(94), RightWrist = A(-13, 0, 24),
	LeftShoulder = arm(42, -36, 6), LeftElbow = A(42), LeftWrist = I,
}
local ADS = {
	Waist = turn(-28, 2), Neck = turn(28, -12, -10),
	-- (re-solved 2026-12-06 on the Operator rig by forward kinematics: the holo's rear lens at (0.1, 1.97, -0.62), level
	-- with the eyes, barrel level, no cant; the old grip (0.3, 1.38, -0.8) held the optic at the chin, review N5)
	RightShoulder = arm(41.25, 86.75, -5.25), RightElbow = A(117.25), RightWrist = A(-68.25, 0, 53.5),
	LeftShoulder = arm(34, -39, 0), LeftElbow = A(90), LeftWrist = I,
}
local SPRINT_UP = {
	Waist = turn(-22, -6), Neck = turn(22, 6),
	RightShoulder = arm(-2, 80, 11), RightElbow = A(102), RightWrist = A(-50, 0, 1),
	LeftShoulder = arm(-6, -49, 0), LeftElbow = A(86), LeftWrist = I,
}
local MELEE_HOLD = {
	Waist = turn(-10), Neck = turn(10),
	RightShoulder = arm(2, 34, -16), RightElbow = A(95), RightWrist = A(42, 0, 0),
	LeftShoulder = arm(28, -25, -6), LeftElbow = A(100), LeftWrist = I,
}
-- reload: the gun lowered and canted, the left hand down to the belt for a fresh mag and back up under the gun
local RELOAD_BASE = {
	Waist = turn(-18, -4), Neck = turn(18, -16),
	RightShoulder = arm(-4, 51, -10), RightElbow = A(96), RightWrist = A(-13, -30, 24),
}
local RELOAD_LEFT = { -- u, left shoulder, left elbow
	{ 0, arm(40, -36, 6), A(44) },
	{ 0.22, arm(2, -12, -10), A(72) },
	{ 0.42, arm(0, -10, -10), A(76) },
	{ 0.7, arm(26, -40, 0), A(70) },
	{ 0.85, arm(34, -38, 2), A(56) },
	{ 1, arm(40, -36, 6), A(44) },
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
-- two-handed melee holds (user 2026-12-04: "when using chainsaw the animation that other players see is wrong": the
-- Ripsaw used the generic one-hand melee hold + swings, its bar up and sideways). Ripsaw = a chainsaw hold: right hand
-- on the rear grip at the belly, the bar forward and low (solved on the Operator rig in Studio: Grip (0.4, 0.05, -0.8)
-- in root space, bar 18 deg down), the left hand on the top handle by IK (the model's LeftGrip). Its OthersShot swings
-- come every Cooldown tick while it grinds: GRIND pushes it forward and shakes it instead of a swing.
local HELD = {
	Ripsaw = {
		Waist = turn(-12, -6), Neck = turn(12, 4),
		RightShoulder = arm(-3.8, 53.5, -9.8), RightElbow = A(77.5), RightWrist = A(7.5, 0.2, 29.5),
		LeftShoulder = arm(30, -30, 0), LeftElbow = A(80), LeftWrist = I,
	},
}
-- grinding: leaned in 8 deg + the shoulder raised 12 = the grip 0.27 studs further forward, the bar at the same angle
-- (Studio FK; opening the elbow dropped the bar instead). hold = s after the last tick
local GRIND = { lean = turn(0, -8), reach = A(12), hold = 0.3 }

-- leg poses (Root carries the drop: the Humanoid keeps its hip height, only the drawn body goes down). Operator legs:
-- thigh 1.1, shin 1.08, ankle to sole 0.29; hip to sole 2.48 standing.
local KNEEL = { -- a low crouch, feet flat (front) and on the ball (back): hip to sole 1.78
	Root = CFrame.new(0, -0.7, 0), Waist = turn(0, -4), Neck = turn(0, 4),
	LeftHip = A(55, 0, -4), LeftKnee = A(-92), LeftAnkle = A(37),
	RightHip = A(30, 0, 6), RightKnee = A(-91), RightAnkle = A(55),
}
local SLIDE_POSE = { -- sat low, leaning back, the lead leg out straight, the other tucked
	Root = CFrame.new(0, -1.35, 0) * A(24), Waist = turn(0, -20), Neck = turn(0, -10),
	LeftHip = A(60, 0, -6), LeftKnee = A(-10), LeftAnkle = A(-20),
	RightHip = A(20, 0, 10), RightKnee = A(-110), RightAnkle = A(40),
}
-- a stride: crouch-walk / run, from the phase (0..2pi per two steps)
local function stride(p, base, swing, lift, root)
	local out = { Root = root, Waist = base.Waist, Neck = base.Neck }
	for side, q in { Left = p, Right = p + math.pi } do
		local hip = base.hip + swing * sin(q)
		local knee = base.knee - lift * max(0, cos(q - 0.4)) ^ 1.4
		out[side .. "Hip"] = A(hip, 0, side == "Left" and -3 or 3)
		out[side .. "Knee"] = A(knee)
		out[side .. "Ankle"] = A(-(hip + knee) * base.flat + base.ankle)
	end
	return out
end
local LAND = math.pi / 2 + 0.3 -- the phase a running foot comes down at (the hip furthest forward, the knee straight again)
local steps -- World/Footsteps, required on first use (it requires Combat/Ability)
local RUN_BASE = { hip = 6, knee = -14, ankle = 6, flat = 0.6, Waist = turn(0, -8), Neck = turn(0, 4) }
local CWALK_BASE = { hip = 45, knee = -80, ankle = 0, flat = 1, Waist = turn(0, -10), Neck = turn(0, 6) }

-- Downed (user 2026-12-03: "when down the other player sees you as up"). Solved by FK on the Operator rig in Studio
-- (Edit, 2026-12-03): pelvis on the floor 0.9 ahead of the root, torso reclined ~56 deg and rolled onto the left side,
-- left elbow on the floor with the forearm flat ahead, right arm straight out with the pistol level ahead, right knee
-- up. Root offsets are for the unscaled rig (hip to sole 3.13) and scale with it (rig.scale).
local DOWN = {
	IN = 0.4, OUT = 0.5, -- fall / stand-up times
	ROOT = Vector3.new(0, -2.45, -0.9),
	Waist = turn(8, -22), Neck = turn(-8, -42),
	RightShoulder = { 36, 22.5, 0 }, RightElbow = A(9), RightWrist = A(-12, 0, 8),
	LeftShoulder = { -22, -54.5, -1.5 }, LeftElbow = 54, LeftWrist = I,
	LeftHip = A(14, 0, -6), LeftKnee = A(-8), LeftAnkle = A(-28),
	RightHip = A(50, 0, 8), RightKnee = A(-85), RightAnkle = A(20),
	STRIDE = 2.6, -- studs dragged per crawl cycle
}

-- the downed body for crawl phase p, crawl weight c, reach weight q, look pitch, rig scale
local function downedPose(p, c, q, pitch, scale)
	local sp, cp = sin(p), cos(p)
	local out = {}
	out.Root = CFrame.new(DOWN.ROOT * scale + Vector3.new(0, 0.06 * scale * c * math.abs(sp), 0)) * A(78) * A(0, 12 + 5 * c * sp, 0)
	out.Waist = turn(8 + 6 * c * sp - 4 * q, -22 - 4 * c * math.abs(cp) - 12 * q)
	out.Neck = turn(-8, -42 + 16 * q + clamp(pitch, -30, 30) * 0.3)
	-- the pistol arm follows the look pitch; reaching = up toward the reviver, elbow bent
	local rs = DOWN.RightShoulder
	out.RightShoulder = A(clamp(pitch, -40, 50) * 0.8 * (1 - q)) * arm(rs[1] + 30 * q, rs[2] - 15 * q, rs[3])
	out.RightElbow = DOWN.RightElbow:Lerp(A(35), q)
	out.RightWrist = DOWN.RightWrist
	-- the left elbow pushes on the crawl
	local ls = DOWN.LeftShoulder
	out.LeftShoulder = arm(ls[1] + 10 * c * sp, ls[2], ls[3])
	out.LeftElbow = A(DOWN.LeftElbow - 12 * c * sp)
	out.LeftWrist = I
	-- legs: lying (left flat, right knee up) -> a drag crawl, the heels pulling in turn
	for side, ph in { Left = p, Right = p + math.pi } do
		local s = sin(ph)
		local hip, knee, ankle = DOWN[side .. "Hip"], DOWN[side .. "Knee"], DOWN[side .. "Ankle"]
		if c > 0.001 then
			local roll = side == "Left" and -6 or 6
			hip = hip:Lerp(A(34 + 22 * s, 0, roll), c)
			knee = knee:Lerp(A(-52 - 40 * s), c)
			ankle = ankle:Lerp(A(4 + 18 * s), c)
		end
		out[side .. "Hip"], out[side .. "Knee"], out[side .. "Ankle"] = hip, knee, ankle
	end
	return out
end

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

local function flash(at, k)
	k = k or 1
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
	p.Size = Vector3.one * 0.3 * k -- (a suppressor: a small flash at its tip)
	p.PointLight.Brightness = 3 * k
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
-- (strong keys, pruned by hand: a weak-keyed table drops an Instance key whenever Lua holds no other reference to it,
-- even while the Instance lives; that reset every rig ~4x a minute and the downed body fell over again each time)
local rigs = {} -- character -> rig
local pruneAt = 0
local function pruneRigs(now)
	if now < pruneAt then
		return
	end
	pruneAt = now + 2
	for char in rigs do
		if not char.Parent then
			rigs[char] = nil
		end
	end
end

local function rigOf(char)
	local r = rigs[char]
	if r then
		return r
	end
	r = { m = {}, wrote = {}, final = {}, w = { hold = 0, sprint = 0, aim = 0, reload = 0, crouch = 0, slide = 0, run = 0, cwalk = 0 },
		pitch = 0, phase = 0, kick = 0, swingAt = -1, swingN = 1, grindAt = -1, grind = 0, reloadAt = 0, frame = 0, idle = true,
		downU = 0, crawl = 0, reach = 0, crawlPhase = 0, scale = 1 }
	-- (by class: the Operator kit has parts named Waist / Neck / RightElbow / LeftKnee ... welded on the body)
	local want = {}
	for _, n in ALL do
		want[n] = true
	end
	for _, d in char:GetDescendants() do
		if d:IsA("Motor6D") and want[d.Name] and not r.m[d.Name] then
			r.m[d.Name] = d
		end
	end
	-- (the rig is scaled at spawn: the downed root drop scales with it; unscaled hip C1 = 0.65)
	local hip = r.m.RightHip
	r.scale = hip and math.abs(hip.C1.Y) > 0.01 and math.abs(hip.C1.Y) / 0.65 or 1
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

-- The left hand onto the gun's LeftGrip: a few steps of coordinate descent on (shoulder pitch, yaw, elbow) each frame,
-- carried on from the last frame's answer. Works in UpperTorso space from last frame's part positions (torso and grip
-- both one frame old, so they agree). nil = no LeftGrip (the pose's own left arm is used).
local function leftIK(r, char)
	local m = r.m
	local ls, le, lw = m.LeftShoulder, m.LeftElbow, m.LeftWrist
	local gun = char:FindFirstChild("HeldGun")
	if not (ls and le and lw and gun and ls.Part0) then
		return nil
	end
	local target = r.lgAtt
	if not (target and target:IsDescendantOf(gun)) then
		target = gun:FindFirstChild("LeftGrip", true)
		if not (target and target:IsA("Attachment")) then
			return nil
		end
		r.lgAtt = target
	end
	local t = ls.Part0.CFrame:PointToObjectSpace(target.WorldPosition)
	local c0s, c1s, c0e, c1e = ls.C0, ls.C1:Inverse(), le.C0, le.C1:Inverse()
	local tail = lw.C0 * lw.C1:Inverse()
	local function miss(q)
		return ((c0s * arm(q[1], q[2], 0) * c1s * c0e * A(q[3]) * c1e * tail).Position - t).Magnitude
	end
	local p = r.ik or { 42, -36, 42 }
	local best = miss(p)
	local step = r.ikStep or 8
	if best > 0.15 and step < 1 then
		step = 8
	end
	for _ = 1, 2 do
		local improved = false
		for k = 1, 3 do
			for _, d in { step, -step } do
				local q = { p[1], p[2], p[3] }
				q[k] += d
				q[1], q[2], q[3] = clamp(q[1], -40, 170), clamp(q[2], -80, 30), clamp(q[3], 0, 150)
				local c = miss(q)
				if c < best then
					p, best, improved = q, c, true
				end
			end
		end
		if not improved then
			step /= 2
		end
	end
	r.ik, r.ikStep = p, max(step, 0.25)
	return arm(p[1], p[2], 0), A(p[3])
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
	local held = holding and HELD[holding] -- (a two-handed melee: its own hold, the left hand on its LeftGrip)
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
	r.grind = ease(r.grind, held and now - r.grindAt < GRIND.hold and 1 or 0, 14, dt)

	-- downed: a timed fall / stand-up (smoothstepped), crawl and reach eased on top
	r.downU = clamp(r.downU + (downed and dt / DOWN.IN or -dt / DOWN.OUT), 0, 1)
	r.crawl = ease(r.crawl, downed and moving and 1 or 0, 8, dt)
	r.reach = ease(r.reach, downed and src:GetAttribute("BeingRevived") == true and 1 or 0, 6, dt)
	local wd = r.downU * r.downU * (3 - 2 * r.downU)
	if r.crawl > 0.001 then
		r.crawlPhase = (r.crawlPhase + dt * speed / (DOWN.STRIDE * r.scale) * math.pi * 2) % (math.pi * 2)
	end

	local sum = w.hold + w.crouch + w.slide + w.run + w.cwalk + r.kick + math.abs(r.pitch) * 0.05 + wd + r.grind
	if sum < 0.002 and not swinging then
		if not r.idle then
			-- hand the body back to the Animator: whatever we wrote last goes back to rest
			for n, motor in m do
				local wrote = r.wrote[n]
				if wrote and motor.Transform:FuzzyEq(wrote, 1e-3) then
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
		local wrote = r.wrote[n]
		-- (fuzzy: a Transform read back is re-orthonormalised, never bit-equal; == let the waist add to itself every frame)
		anim[n] = (wrote and t:FuzzyEq(wrote, 1e-3)) and I or t
	end

	-- upper body: hold -> sprint -> ADS -> reload, each eased in by its weight
	local U = {}
	local base = held or (melee and MELEE_HOLD) or HIP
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
	if holding and (held or not melee) and wd < 0.999 then
		local s, e = leftIK(r, char)
		if s then
			U.LeftShoulder, U.LeftElbow, U.LeftWrist = s, e, I
		end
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
	if r.grind > 0.001 then
		-- grinding: leaned in, the saw pushed forward, a fast small shake from the engine
		local g, t = r.grind, now * math.pi * 2
		local shake = A(sin(t * 23) * 1.6, sin(t * 17 + 1) * 1.2, sin(t * 29 + 2) * 1.0)
		U.Waist = U.Waist * I:Lerp(GRIND.lean, g)
		U.RightShoulder = I:Lerp(GRIND.reach * shake, g) * U.RightShoulder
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
			-- one cycle (two steps) per ~4 studs crouched; running, as far as two of the boots' steps
			local running = w.run >= w.cwalk
			r.phase = (r.phase + dt * s / (running and StepCfg.Stride.Sprint * 2 or 4) * math.pi * 2) % (math.pi * 2)
			-- and pulled onto them: a foot is down (LAND) as each one sounds (it ran its own 4.5 studs a step)
			steps = steps or require(script.Parent.Parent.World.Footsteps)
			local at = running and steps.phaseOf(char)
			if at then
				local d = (at * math.pi + LAND - r.phase + math.pi) % (math.pi * 2) - math.pi
				r.phase += d * math.min(1, dt * 8)
			end
		end
		local p = r.phase
		L = {}
		local run = w.run > 0.001 and stride(p, RUN_BASE, 40, 75, CFrame.new(0, -0.1 + 0.18 * math.abs(cos(p)), 0) * A(-6, 5 * sin(p), 0))
		local crouch = KNEEL
		if w.cwalk > 0.001 then
			local cw = stride(p, CWALK_BASE, 22, 18, CFrame.new(0, -0.53 + 0.05 * math.abs(cos(p)), 0) * A(-6))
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
	local cur = {} -- (what this frame wrote)
	local function put(n, cf)
		local motor = m[n]
		if motor then
			motor.Transform = cf
			r.wrote[n] = cf
			final[n] = cf
			cur[n] = cf
		end
	end
	for _, n in ARMS do
		local a = anim[n]
		if a then
			local cf = a:Lerp(U[n], armW)
			if n == "RightShoulder" or n == "LeftShoulder" then
				cf = A(pitch * 0.45 * armW) * cf -- the arms carry the rest of the aim pitch (Studio: 35 up -> barrel 36 up)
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
		put("Waist", A(pitch * 0.55) * anim.Waist * I:Lerp(U.Waist, hw) * legLayer("Waist") * I:Lerp(A(-3), r.kick))
	end
	if anim.Neck then
		put("Neck", A(pitch * 0.45) * anim.Neck * I:Lerp(U.Neck, hw) * legLayer("Neck"))
	end
	for _, n in LEGS do
		local a = anim[n]
		if a then
			if L and L[n] then
				put(n, n == "Root" and a * I:Lerp(L[n], legW) or a:Lerp(L[n], legW))
			elseif r.wrote[n] and wd < 0.001 then
				m[n].Transform = a -- (a layer just ended: give the joint back)
				r.wrote[n], final[n] = nil, nil
			end
		end
	end

	-- downed: the whole body eased onto the ground pose (over whatever the layers above made)
	if wd > 0.001 then
		local D = downedPose(r.crawlPhase, r.crawl, r.reach, pitch, r.scale)
		for _, n in ALL do
			local a = anim[n]
			if a then
				local from = cur[n] or a
				put(n, if wd >= 0.999 then D[n] else from:Lerp(D[n], wd))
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
				if HELD[data.gun] then
					r.grindAt = os.clock() -- (a held saw's tick: push + shake, no swing)
				else
					r.swingAt = os.clock()
				end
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
		-- their gunsmith muzzle device (attrs on the shooter, or on a Dev teammate rig): flash size + sound (FX/ShotMod)
		local src = if typeof(data.shooter) == "Instance" and data.shooter:IsA("Player") then data.shooter else char
		local mod, flashK = ShotMod.of(src, data.gun)
		flash(from, flashK)
		local cfg = Weapons[data.gun]
		local fire = cfg and cfg.Fire or "PistolFire"
		-- far away: the shot's distant layer (low-passed boom + tail, to 400 studs), crossfaded with the near one
		DistantShot.play(data.gun, fire, from, mod and mod.far)
		if data.area then
			return -- the round / bolt / arc / gust and its (near) sound come from FX/WeaponFX
		end
		local near = DistantShot.near(from)
		if near > 0.02 then
			ShotMod.play(data.gun, { fire }, mod, from, near)
		end
		-- a Vault Cell element gun draws its own rounds (FX/ElementFX); plain ones the yellow streak
		if not ElementFX.shot(src, data.gun, from, data.ends or {}) then
			for _, to in data.ends or {} do
				if typeof(to) == "Vector3" then
					tracer(from, to)
				end
			end
		end
	end)

	task.spawn(sendLoop)

	-- every teammate's held gun built HERE from char attr Holding (Shared/Modules/HeldGun: the server no longer
	-- replicates a 100-380 part copy per swap); our own character gets none (the viewmodel shows ours)
	local guns = {} -- char -> { name, model, retryAt } (strong keys, pruned by hand: see rigs)
	local gunsPruneAt = 0
	-- src = the player (or a Dev teammate rig) whose Skin_<name> attr says the skin (#515). The model is built whole
	-- here, so one Skin.apply covers every part; a skin change re-applies (Skin.apply clears its own textures first).
	-- the gunsmith parts on a gun (player attrs Att_<gun>_<slot>, Shared/Modules/Gunsmith) as one comparable key,
	-- cached per teammate and dropped when one of their Att_ attrs changes (read every frame per teammate)
	-- (strong keys, pruned with the guns: a weak-keyed entry went whenever Lua held no other reference to the player,
	-- and each rebuild connected another AttributeChanged that never let go, lesson "Never key a cache by Instance")
	local attCache = {} -- src -> { keys = { [gun] = { key, ids } }, conn }
	local function attKey(src, want)
		local e = attCache[src]
		if not e then
			e = { keys = {} }
			e.conn = src.AttributeChanged:Connect(function(name)
				if name:sub(1, 4) == "Att_" then
					table.clear(e.keys)
				end
			end)
			attCache[src] = e
		end
		local c = e.keys
		local hit = c[want]
		if not hit then
			local ids = Gunsmith.fitted(src, want)
			hit = { (ids.Optic or "") .. "|" .. (ids.Muzzle or "") .. "|" .. (ids.Under or "") .. "|" .. (ids.Mag or ""), ids }
			c[want] = hit
		end
		return hit[1], hit[2]
	end
	local function syncGun(char, src)
		local want = char:GetAttribute("Holding")
		local skin = want and src:GetAttribute("Skin_" .. want) or nil
		-- the Vault Cell element dressing (FX/ElementLook, lite: pieces only) as one comparable key
		local cell = want and src:GetAttribute("Cell_" .. want) or nil
		local elem = want and src:GetAttribute("Element_" .. want) or nil
		local dress = cell and elem and (tostring(cell) .. tostring(elem)) or ""
		local att, ids = "", nil
		if want and type(Weapons[want]) == "table" then
			att, ids = attKey(src, want)
		end
		local g = guns[char]
		if g and g.name == want and (g.model == nil or g.model.Parent == char) then
			if g.model then
				if g.skin ~= skin then
					g.skin = skin
					Skin.apply(g.model, skin, want)
				end
				if g.att ~= att then
					g.att = att
					AttachModels.apply(g.model, want, ids or {})
				end
				if g.dress ~= dress then
					g.dress = dress
					ElementLook.apply(g.model, want, cell, elem, true)
				end
				return
			end
			if not char:FindFirstChild("RightHand") or os.clock() < g.retryAt then
				return
			end
		end
		if g and g.model then
			g.model:Destroy()
		end
		local stray = char:FindFirstChild("HeldGun") -- (never two in one hand)
		if stray then
			stray:Destroy()
		end
		local model = want and HeldGun.build(char, want) or nil
		if model then
			model:SetAttribute("Weapon", want)
			Skin.apply(model, skin, want)
			if ids and next(ids) then
				AttachModels.apply(model, want, ids)
			end
			ElementLook.apply(model, want, cell, elem, true)
		end
		guns[char] = { name = want, model = model, skin = skin, att = att, dress = dress, retryAt = os.clock() + 1 }
	end
	local function pruneGuns(now)
		if now < gunsPruneAt then
			return
		end
		gunsPruneAt = now + 2
		for char, g in guns do
			if not char.Parent then
				if g.model then
					g.model:Destroy()
				end
				guns[char] = nil
			end
		end
		for src, e in attCache do
			if not src.Parent then
				e.conn:Disconnect()
				attCache[src] = nil
			end
		end
	end
	local last = os.clock()
	local one
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		local dt = math.min(now - last, 0.1)
		last = now
		pruneRigs(now)
		pruneGuns(now)
		local myChar = me.Character
		local mine = myChar and guns[myChar]
		if mine and mine.model and not (studio and me:GetAttribute("DevSeeSelf")) then
			mine.model:Destroy()
			guns[myChar] = nil
		end
		local cam = workspace.CurrentCamera
		local camPos = cam.CFrame.Position
		each(function(char, src)
			Diag.call("teammate", one, char, src, dt, cam, camPos)
		end)
	end)
	-- (one teammate per call, protected: an error on one is logged and the others are still drawn)
	one = function(char, src, dt, cam, camPos)
		do
			local hum = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")
			if not hum or not root or hum.Health <= 0 then
				return
			end
			syncGun(char, src)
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
		end
	end
end

return Others
