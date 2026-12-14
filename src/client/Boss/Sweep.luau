-- THE SWEEP, client side (server Zombie/Boss sweep, pose BossPose Sweep; user 2026-12-14: rounds 10-20 sweep the free arm
-- across instead of slamming / leaping). Timeline from the clip's own start (AnimAt):
--   anticipation 0-0.56  the wind-up reads from the body; a low effort breath at 0.38
--   build        0.64    the front foot plants: its thump + a dust skid under it + a small kick near him
--   climax       0.6-1.0 the arm smears the air: three trails on the arm, each its own speed (a hot thin core at the
--                        hand, a wider tinted body, a long grey haze), the heavy low whoosh leading it, floor dust
--                        thrown up under the tip wherever it skims low, an air ripple where it crosses dead ahead
--   release      1.0+    the trails die out by lifetime (<= 0.42 s); the dust settles
-- A player it hits: a muffled body thump + a puff off them; the one hit gets a hard sideways kick (the stagger slows
-- them, server attrs). Everything past 90 studs from the camera is skipped.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)

local Sweep = {}
local rng = Random.new()
local FAR = 90

local skid = Kit.emitter({
	Texture = Kit.TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(112, 104, 94)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 1.2, 1, 4.2),
	Transparency = Kit.seq(0, 0.55, 0.4, 0.7, 1, 1),
	Lifetime = NumberRange.new(0.9, 1.5),
	Speed = NumberRange.new(4, 9),
	SpreadAngle = Vector2.new(75, 20),
	Drag = 3.5,
	Acceleration = Vector3.new(0, 1.2, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
}, "2x2")
local grit = Kit.emitter({
	Texture = Kit.TEX.shard,
	Color = ColorSequence.new(Color3.fromRGB(84, 78, 70)),
	LightEmission = 0,
	LightInfluence = 1,
	Size = Kit.seq(0, 0.22, 1, 0.12),
	Transparency = Kit.seq(0, 0, 0.8, 0, 1, 1),
	Lifetime = NumberRange.new(0.45, 0.8),
	Speed = NumberRange.new(10, 18),
	SpreadAngle = Vector2.new(35, 35),
	Acceleration = Vector3.new(0, -60, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300),
})
local puff = Kit.emitter({
	Texture = Kit.TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(150, 142, 130)),
	LightInfluence = 0.8,
	Size = Kit.seq(0, 0.8, 1, 3),
	Transparency = Kit.seq(0, 0.5, 1, 1),
	Lifetime = NumberRange.new(0.5, 0.8),
	Speed = NumberRange.new(5, 10),
	SpreadAngle = Vector2.new(50, 50),
	Drag = 5,
	Rotation = NumberRange.new(0, 360),
}, "2x2")

local function trail(a0: Attachment, a1: Attachment, life: number, color: Color3, alpha: number, emission: number, z: number)
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = life
	t.MinLength = 0.05
	t.FaceCamera = false
	t.LightEmission = emission
	t.LightInfluence = 1 - emission
	t.Color = ColorSequence.new(color)
	t.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1 - alpha),
		NumberSequenceKeypoint.new(0.35, 1 - alpha * 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	t.WidthScale = Kit.seq(0, 1, 1, 0.35)
	t.ZOffset = z -- (the core drawn over the body, the body over the haze)
	t.Enabled = false
	t.Parent = a0.Parent
	return t
end

local function armParts(model: Model)
	local n = Pose.sweepSide(model:GetAttribute("BossKind")) < 0 and "Left" or "Right"
	return model:FindFirstChild(n .. "LowerArm"), model:FindFirstChild(n .. "Hand"), n
end

-- e = { boss, side, at = AnimAt }
function Sweep.warn(e)
	local model = e.boss
	if typeof(model) ~= "Instance" then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local lower, hand, side = armParts(model)
	if not (root and lower and hand) or not Kit.near(root.Position, FAR) then
		return
	end
	local cfg = BossConfig.kind(model:GetAttribute("BossKind") or "Behemoth")
	local hue = cfg.Light or Color3.fromRGB(255, 150, 90)
	local at = type(e.at) == "number" and e.at or workspace:GetServerTimeNow()
	local scale = model:GetScale()
	-- the ribbon: from the far end of the hand (or the forearm, the Hollow's scythe) back up the forearm
	local tipOnLower = lower.Size.Y > hand.Size.Y * 3
	local tipPart = tipOnLower and lower or hand
	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, -tipPart.Size.Y / 2, 0)
	tip.Parent = tipPart
	local mid = Instance.new("Attachment")
	mid.Position = Vector3.new(0, tipOnLower and -tipPart.Size.Y * 0.1 or tipPart.Size.Y * 0.45, 0)
	mid.Parent = tipPart
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, lower.Size.Y * 0.35, 0)
	back.Parent = lower
	local hot = hue:Lerp(Color3.new(1, 1, 1), 0.55)
	local trails = {
		trail(tip, mid, 0.12, hot, 0.55, 0.85, 2), -- core: thin and hot at the hand
		trail(tip, back, 0.24, hue, 0.32, 0.55, 1), -- body: the boss's own tint, wider
		trail(tip, back, 0.42, Color3.fromRGB(128, 122, 114), 0.22, 0, 0), -- haze: displaced dust, slow to fade
	}
	local cleaned = false
	local function clean()
		if cleaned then
			return
		end
		cleaned = true
		for _, t in trails do
			t.Enabled = false
		end
		task.delay(0.6, function()
			for _, x in { tip, mid, back } do
				x:Destroy()
			end
		end)
	end
	local planted, whooshed, breathed, rippled = false, false, false, false
	local lastDust = 0
	local foot = model:FindFirstChild(side == "Right" and "LeftFoot" or "RightFoot") -- (the step is the opposite foot)
	Kit.timeline(1.3, function(_, _, _)
		if not model.Parent or model:GetAttribute("AnimAt") ~= at or model:GetAttribute("DeadAt") then
			clean()
			return
		end
		local t = workspace:GetServerTimeNow() - at
		if not breathed and t >= 0.38 then
			breathed = true
			Kit.sound("BossSweepBreath", model:FindFirstChild("Head") or root, 90, 10)
		end
		if not whooshed and t >= 0.56 then
			whooshed = true
			-- (leads the arm: the air moves before the arm crosses you)
			Kit.sound("BossSweep", hand, 140, 12, 1 / math.max(0.85, scale ^ 0.5))
		end
		if not planted and t >= 0.64 then
			planted = true
			if foot then
				local f = Kit.floor(foot.Position, 6)
				local g = f and f.Position or foot.Position - Vector3.new(0, foot.Size.Y / 2, 0)
				local step = cfg.Step or BossConfig.Step
				Kit.sound(step.Sound, g, 140, 10, 0.95)
				Kit.sound(step.Layer, g, 100, 8)
				Fx.burst(skid, g + Vector3.new(0, 0.3, 0), (root.CFrame.LookVector * -0.6 + Vector3.yAxis).Unit, 6)
				local k = Kit.felt(g, 34) * (step.Kick or 1)
				if k > 0 then
					FirstPerson.kick(-1.8 * k, 0, (side == "Right" and 1 or -1) * 1.4 * k)
				end
			end
		end
		local live = t >= 0.6 and t <= 1.0
		for _, tr in trails do
			tr.Enabled = live
		end
		if live then
			local p = tip.WorldPosition
			local f = Kit.floor(p, 4.5)
			if f and os.clock() - lastDust > 0.045 then
				-- skimming the floor: dust and grit thrown out along the swing
				lastDust = os.clock()
				local vel = (p - (root.Position + root.CFrame.LookVector)) * Vector3.new(1, 0, 1)
				local out = (vel.Magnitude > 0.1 and vel.Unit or root.CFrame.LookVector) * 0.6 + Vector3.yAxis * 0.8
				Fx.burst(skid, f.Position + Vector3.new(0, 0.3, 0), out.Unit, 2)
				if rng:NextNumber() < 0.5 then
					Fx.burst(grit, f.Position + Vector3.new(0, 0.2, 0), out.Unit, 3)
				end
			end
			if not rippled and t >= 0.8 then
				rippled = true
				Kit.airRing(p, 0.6 * scale, 4.5 * scale, 0.32, hue:Lerp(Color3.new(1, 1, 1), 0.3), 0.32)
				local k = Kit.felt(p, 20)
				if k > 0 then
					FirstPerson.kick(-0.8 * k, (side == "Right" and -1 or 1) * 1.6 * k, 0)
				end
			end
		elseif t > 1.0 then
			clean()
		end
	end, clean)
end

-- e = { boss, pos (the player's root), dir (the arm's flat direction), player }
function Sweep.hit(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local me = Players.LocalPlayer
	Kit.sound("BossSweepHit", e.pos, 120, 10)
	Kit.sound("HeavyBodyHit", e.pos, 90, 8, 0.8)
	local dir = typeof(e.dir) == "Vector3" and e.dir.Magnitude > 0.1 and e.dir.Unit or Vector3.xAxis
	if e.player ~= me then
		Fx.burst(puff, e.pos, (dir + Vector3.yAxis * 0.4).Unit, 5)
		return
	end
	-- the one it hit: thrown sideways with the arm (the server's stagger slows them for a moment)
	local cam = workspace.CurrentCamera.CFrame
	local s = cam.RightVector:Dot(dir) >= 0 and 1 or -1
	FirstPerson.kick(-5, s * 7, s * 9)
	Kit.grade(0.35, Color3.fromRGB(255, 220, 200), 0.15, -0.25, 6)
end

return Sweep
