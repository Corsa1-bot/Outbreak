-- The player's ability on the Ability key (Settings KeyAbility, default C; attr StartAbility, Config/Abilities). User
-- 2026-12-01: slide, dash, ground slam, scream, "SUPER smooth", streaks / motion blur / a lot of camera work, the slam
-- and scream copied from the bosses (weaker) and played from the player's eyes.
--
-- Everything is a timeline on the clock: each frame the active move gives an envelope (0..1, eased in and out) that
-- drives the eye drop (Movement.extraDrop), the FOV push and tilt (FirstPerson.extraFov / extraRoll), the arms
-- (Viewmodel.setAbility, camera space), the streaks (FX/SpeedLines) and the speed (a LinearVelocity on the root,
-- horizontal only, so gravity and jumps still work). Nothing snaps: every value eases to its target.
--   Slide (Rivals-style): the eye drops 1.75 studs in 0.12 s, a burst to 1.45x your speed bleeding off over 0.9 s, a
--     slight lean, the gun dipped and canted, streaks with the speed; jump out of it any time (you keep the speed).
--   Dash: 16 studs in 0.24 s toward what you hold (forward if nothing; in the air too, height held): a FOV punch, the
--     view leans into a sideways dash, the arms lag behind, heavy streaks and blur.
--   Ground slam: off the ground a hop, the weapon hauled up overhead, then driven straight down; on landing the
--     Behemoth's slam (Boss/Impacts, no concussion for anyone) and a hard camera hit; the server throws the crowd back.
--   Scream: the breath in (the view tips up, the arms drop away), then THE HOLLOW's roar from your own head
--     (Boss/Necro); you move slowly through it; the server staggers every zombie in reach.
-- The other players see the slam and scream through AbilityFX.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Abilities)
local MoveCfg = require(ReplicatedStorage.Shared.Config.Movement)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Settings = require(script.Parent.Parent.Settings)
local Movement = require(script.Parent.Movement)
local Viewmodel = require(script.Parent.Viewmodel)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local MotionBlur = require(script.Parent.Parent.FX.MotionBlur)
local SpeedLines = require(script.Parent.Parent.FX.SpeedLines)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Impacts = require(script.Parent.Parent.Boss.Impacts)
local Necro = require(script.Parent.Parent.Boss.Necro)
local AbilityFX = require(script.Parent.Parent.FX.AbilityFX)
local AbilityArms = require(script.Parent.AbilityArms)

local player = Players.LocalPlayer
local rad = math.rad
local ID = CFrame.identity

local Ability = {}

local active = nil -- { kind, t0, ... } the move playing
local readyAt = 0
local lv, att -- the slide / dash LinearVelocity on the root

-- eased values the frame loop writes out (each eases to its target)
local cur = { drop = 0, fov = 0, roll = 0, streak = 0, mult = 1, pitch = 0, arms = 0 }
local vmCF = ID
-- the slam and scream put the gun away (off the bottom of the screen) and use bare hands (Combat/AbilityArms)
local STOW = CFrame.new(0.05, -2.3, 0.7) * CFrame.Angles(rad(-55), 0, rad(-10))
local armL, armR = CFrame.new(-0.4, -1.2, -0.7), CFrame.new(0.4, -1.2, -0.7)
local fist = AbilityArms.fist

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function outQuad(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) * (1 - t)
end
-- 0 -> 1 over `rise` s from 0, back to 0 over the last `fall` s of `len`
local function envelope(t: number, len: number, rise: number, fall: number): number
	return math.min(outQuad(t / rise), smooth((len - t) / fall))
end

local function character()
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return c, hum, root
	end
	return nil
end

local function playing(): boolean
	return not player:GetAttribute("InMenu") and not player:GetAttribute("Choosing") and not player:GetAttribute("InSettings")
		and not player:GetAttribute("InAdmin") and not player:GetAttribute("InVote") and not player:GetAttribute("CamOverride") and not player:GetAttribute("InResults")
		and not Movement.downed() and character() ~= nil
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.zero
end

local function drive(root: BasePart)
	if lv and lv.Parent then
		return lv
	end
	att = Instance.new("Attachment")
	att.Name = "AbilityDrive"
	att.Parent = root
	lv = Instance.new("LinearVelocity")
	lv.Name = "AbilityDrive"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis, lv.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	-- (Plane mode takes MaxPlanarAxesForce, not MaxAxesForce: the per-axis limit on the wrong one left it with no force)
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxPlanarAxesForce = Vector2.new(1e5, 1e5)
	lv.Parent = root
	return lv
end
local function release()
	if lv then
		lv:Destroy()
		lv = nil
	end
	if att then
		att:Destroy()
		att = nil
	end
end

local function finish()
	release()
	active = nil
	Movement.sliding = false
	Movement.stowed = false
end

-- skill tree (Services/Skills): attr Skills = "k1,k2,..."
local function skill(key: string): boolean
	return string.find("," .. (player:GetAttribute("Skills") or "") .. ",", "," .. key .. ",", 1, true) ~= nil
end

-- charges: one, or two with Ghost Step; each spent charge refills one cooldown after the other
local charges, nextCharge = 1, 0
local function maxCharges(): number
	return skill("GhostStep") and 2 or 1
end
local function publishCD(kind: string)
	player:SetAttribute("AbilityCD", Config[kind] and Config[kind].Cooldown or 1)
	player:SetAttribute("AbilityReadyAt", if charges > 0 then 0 else nextCharge)
	player:SetAttribute("AbilityCharges", charges)
end
local function startCooldown(kind: string)
	local cd = Config[kind].Cooldown
	if charges >= maxCharges() or nextCharge <= os.clock() then
		nextCharge = os.clock() + cd
	end
	charges -= 1
	readyAt = nextCharge
	publishCD(kind)
end

local function whoosh(name: string, pitch: number, vol: number)
	local s = Sfx.play(name)
	if s then
		s.PlaybackSpeed *= pitch
		s.Volume *= vol
	end
end

-- ---------------------------------------------------------------- starts
local START = {}

function START.Slide(hum, root)
	if hum.FloorMaterial == Enum.Material.Air then
		return false
	end
	local cam = workspace.CurrentCamera.CFrame
	local vel = flat(root.AssemblyLinearVelocity)
	local dir = vel ~= Vector3.zero and vel or (hum.MoveDirection.Magnitude > 0.1 and flat(hum.MoveDirection) or flat(cam.LookVector))
	local have = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local base = (player:GetAttribute("BaseWalkSpeed") or 14.5) * MoveCfg.SprintMult
	active = { kind = "Slide", t0 = os.clock(), dir = dir, v0 = math.max(have, base) * Config.Slide.Boost }
	drive(root)
	Movement.sliding = true -- the gun stays up and fires through it (user 2026-12-01)
	MotionBlur.pulse(0.9)
	FirstPerson.kick(-2.4, 0, -1.5)
	whoosh("MeleeWhooshHeavy", 0.62, 0.8)
	return true
end

function START.Dash(hum, root)
	local cam = workspace.CurrentCamera.CFrame
	local dir = hum.MoveDirection.Magnitude > 0.1 and flat(hum.MoveDirection) or flat(cam.LookVector)
	local c = Config.Dash
	active = { kind = "Dash", t0 = os.clock(), from = root.Position, dir = dir, v0 = c.Distance / (c.Time * 0.75),
		side = dir:Dot(flat(cam.RightVector)), fwd = dir:Dot(flat(cam.LookVector)), air = hum.FloorMaterial == Enum.Material.Air }
	drive(root)
	MotionBlur.pulse(1.6)
	FirstPerson.kick(-1.2 * active.fwd, -2.5 * active.side, 4 * active.side)
	-- (user 2026-12-01: the old blade whoosh was annoying) a breathy air burst, a rush of wind, a soft whump under it
	whoosh("DashHiss", 1, 1)
	whoosh("DashRush", 1, 1)
	whoosh("DashThump", 1, 1)
	return true
end

function START.GroundSlam(hum, root)
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	active = { kind = "GroundSlam", t0 = os.clock(), phase = grounded and "Hop" or "Drop", dropAt = grounded and nil or os.clock() }
	Movement.stowed = true
	if not grounded then
		local look = workspace.CurrentCamera.CFrame.LookVector
		active.down = math.min(0, math.max(rad(-38), rad(-80) - math.asin(math.clamp(look.Y, -1, 1))))
	end
	if grounded then
		root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.5, Config.GroundSlam.Hop, root.AssemblyLinearVelocity.Z * 0.5)
		FirstPerson.kick(2.2, 0, 0)
		whoosh("MeleeWhooshHeavy", 0.7, 0.7)
	end
	return true
end

function START.Scream(hum, root)
	active = { kind = "Scream", t0 = os.clock(), released = false }
	Movement.stowed = true
	-- the breath in: the view tips back a little
	FirstPerson.path(function(u)
		local inhale = smooth(u / 0.32)
		local blast = smooth((u - 0.32) / 0.1) * (1 - smooth((u - 0.6) / 0.4))
		return Vector3.new(3.5 * inhale * (1 - smooth((u - 0.3) / 0.1)) + 2 * blast, 0, 0)
	end, 1.4)
	-- the breath drawn in through the teeth
	local s = Sfx.play("DashHiss")
	if s then
		s.PlaybackSpeed *= 0.55
		s.Volume *= 0.5
	end
	return true
end

-- ---------------------------------------------------------------- the slam's landing, the scream's release
local function slamLand(c, hum, root)
	local cfg = Config.GroundSlam
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { c, workspace.CurrentCamera }
	local ray = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	local ground = ray and ray.Position or root.Position - Vector3.new(0, 3, 0)
	Remotes.get("Ability"):FireServer("GroundSlam", root.Position)
	Impacts.slam(ground, cfg.Radius, 0, 0) -- the Behemoth's slam: dust, shock rings, chunks, cracks, light, boom (no concussion)
	AbilityFX.slam(ground, cfg.Radius) -- the player's own: fissures, amber dome and ring, a flash pillar, embers
	FirstPerson.kick(-11, (math.random() - 0.5) * 4, (math.random() - 0.5) * 6)
	MotionBlur.pulse(1.4)
	active.phase, active.landAt = "Land", os.clock()
	release()
end

local function scream(c)
	local cfg = Config.Scream
	local head = c:FindFirstChild("Head")
	local _, _, root = character()
	local pos = head and head.Position or (root and root.Position + Vector3.new(0, 1.5, 0))
	if root then
		Remotes.get("Ability"):FireServer("Scream", root.Position)
	end
	if pos then
		Necro.howl(c, pos, cfg.Radius, nil, true) -- THE HOLLOW's ripples, breath plume and dust (her roar left out)
		AbilityFX.scream(head, pos, workspace.CurrentCamera.CFrame.LookVector, cfg.Radius, cfg.Time - cfg.Release - 0.2, true)
	end
	Ability.voice(head)
	FirstPerson.kick(-3, (math.random() - 0.5) * 3, (math.random() - 0.5) * 5)
	MotionBlur.pulse(0.8)
end

-- the scream's voice: THE HOLLOW's roar stays the voice (user 2026-12-01: a man's yell on top "is not even a monster
-- type scream i hate it"), pitched up from her 0.82 so it is a smaller throat than hers, with only a faint human
-- yell blended in under it for the edge ("humanised a bit")
function Ability.voice(head: BasePart?)
	local roar = Sfx.play("BossRoar", head)
	if roar then
		roar.PlaybackSpeed *= 1.12
		roar.Volume *= 0.9
		-- its quiet tail would run ~0.35 s past the move: faded out as the move ends
		local cfg = Config.Scream
		task.delay(cfg.Time - cfg.Release - 0.4, function()
			if roar.Parent then
				game:GetService("TweenService"):Create(roar, TweenInfo.new(0.4), { Volume = 0 }):Play()
			end
		end)
	end
	local yell = Sfx.play("ScreamYell", head)
	if yell then
		yell.Volume *= 0.22
	end
	return roar
end

-- ---------------------------------------------------------------- input
local function try()
	local kind = player:GetAttribute("StartAbility")
	if not Config[kind] or active or charges < 1 or not playing() then
		return
	end
	local _, hum, root = character()
	if START[kind](hum, root) then
		startCooldown(kind)
	end
end
Ability.use = try

-- a move is playing (slide / dash / slam / scream): Camera/SprintCam stands aside for its own camera work
function Ability.busy(): boolean
	return active ~= nil
end

-- the move playing ("Slide" / "Dash" / ...), nil = none (World/Footsteps stays quiet through slides and dashes)
function Ability.kind(): string?
	return active and active.kind
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Settings.key("KeyAbility") or input.KeyCode == Enum.KeyCode.ButtonY then
		try()
	end
end)

-- Studio only: LocalPlayer attr DevAbility = true uses the ability (checks without a key press)
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevAbility"):Connect(function()
		if player:GetAttribute("DevAbility") == true then
			player:SetAttribute("DevAbility", nil)
			try()
		end
	end)
end

-- the others' slams and screams
Remotes.get("AbilityFX").OnClientEvent:Connect(function(e)
	if type(e) ~= "table" or e.from == player or typeof(e.pos) ~= "Vector3" then
		return
	end
	if e.kind == "GroundSlam" then
		Impacts.slam(e.pos - Vector3.new(0, 3, 0), Config.GroundSlam.Radius, 0, 0)
		AbilityFX.slam(e.pos - Vector3.new(0, 3, 0), Config.GroundSlam.Radius)
	elseif e.kind == "Scream" then
		local c = typeof(e.from) == "Instance" and e.from.Character
		local head = c and c:FindFirstChild("Head")
		local at = head and head.Position or e.pos + Vector3.new(0, 1.5, 0)
		Necro.howl(c, at, Config.Scream.Radius, nil, true)
		AbilityFX.scream(head, at, head and head.CFrame.LookVector or Vector3.zAxis, Config.Scream.Radius, Config.Scream.Time - Config.Scream.Release - 0.2, false)
		Ability.voice(head)
	end
end)

-- ---------------------------------------------------------------- every frame
RunService.RenderStepped:Connect(function(dt)
	local want = { drop = 0, fov = 0, roll = 0, streak = 0, mult = 1, pitch = 0, arms = 0 }
	local lWant, rWant = armL, armR
	local vmWant = ID
	local focus = Vector2.zero
	local c, hum, root = character()
	if active and (not c or not playing()) then
		finish()
	end
	if active then
		local t = os.clock() - active.t0
		local kind = active.kind
		if kind == "Slide" then
			local cfg = Config.Slide
			local u = t / cfg.Time
			-- the eye goes down fast and comes up over the last 0.2 s; the speed bleeds off smoothly
			local env = envelope(t, cfg.Time, 0.12, 0.22)
			local speed = active.v0 * (1 - (1 - cfg.EndShare) * smooth(u))
			-- a touch of steering toward where you look
			local look = flat(workspace.CurrentCamera.CFrame.LookVector)
			if look ~= Vector3.zero then
				active.dir = flat(active.dir:Lerp(look, math.min(1, dt * 1.4)))
			end
			if lv then
				lv.PlaneVelocity = Vector2.new(active.dir.X * speed, active.dir.Z * speed)
			end
			if root and skill("Slipstream") and t - (active.trailAt or 0) > 0.12 then
				local from = active.trailFrom or root.Position
				active.trailAt, active.trailFrom = t, root.Position
				Remotes.get("Ability"):FireServer("SlideTrail", root.Position, from)
				AbilityFX.trail(from, root.Position)
			end
			if root and hum.FloorMaterial ~= Enum.Material.Air and root.AssemblyLinearVelocity.Y > 3 then
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 3, root.AssemblyLinearVelocity.Z) -- no hops off floor clutter
			end
			want.drop = cfg.Drop * env
			want.fov = 11 * env * (speed / active.v0)
			want.roll = -rad(4.5) * env
			want.streak = 0.85 * env * (speed / active.v0) -- (user 2026-12-01: "slightly more prominent")
			vmWant = CFrame.new(-0.03, -0.08, 0.05) * CFrame.Angles(rad(-6), rad(4), rad(-9)) -- dipped, still on target
			active.vmW = env
			-- out early: a jump (you keep the speed), or off a ledge
			local jumped = hum:GetState() == Enum.HumanoidStateType.Jumping or hum:GetState() == Enum.HumanoidStateType.Freefall
			if u >= 1 or (jumped and t > 0.08) then
				if root then
					root.AssemblyLinearVelocity += active.dir * speed * 0.25 * (jumped and 1 or 0)
				end
				finish()
			end
		elseif kind == "Dash" then
			local cfg = Config.Dash
			local u = t / cfg.Time
			local speed = active.v0 * (1 - u * u * u)
			if lv then
				lv.PlaneVelocity = Vector2.new(active.dir.X * speed, active.dir.Z * speed)
			end
			if root and u < 1 then
				-- in the air: height held; on the ground: kept on it (at ~90 studs/s any lip of debris launched you, 22 up)
				local vy = root.AssemblyLinearVelocity.Y
				vy = active.air and math.max(vy, -2) or math.min(vy, 3)
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, vy, root.AssemblyLinearVelocity.Z)
			end
			-- the punch outlasts the move: in over 0.05 s, out over 0.4 s after it
			local env = math.min(outQuad(t / 0.05), smooth((cfg.Time + 0.4 - t) / 0.45))
			want.fov = 18 * env
			want.roll = -rad(6) * active.side * env
			want.streak = env
			focus = Vector2.new(active.side * 0.6, 0)
			vmWant = CFrame.new(-0.12 * active.side, -0.05, 0.12 * math.max(active.fwd, 0)) * CFrame.Angles(rad(-5), rad(4 * active.side), rad(9 * active.side))
			active.vmW = env
			if u >= 1 and lv then
				lv.PlaneVelocity = Vector2.new(active.dir.X, active.dir.Z) * hum.WalkSpeed
				release()
				if root and active.from and skill("Afterimage") then
					Remotes.get("Ability"):FireServer("DashHit", root.Position, active.from) -- (Services/Abilities: cut what it passed)
				end
				if root then
					root.AssemblyLinearVelocity = Vector3.new(active.dir.X * hum.WalkSpeed * 1.2, root.AssemblyLinearVelocity.Y, active.dir.Z * hum.WalkSpeed * 1.2)
				end
			end
			if t >= cfg.Time + 0.4 then
				finish()
			end
		elseif kind == "GroundSlam" then
			local cfg = Config.GroundSlam
			if active.phase == "Hop" then
				local u = t / cfg.Hang
				-- both fists hauled up overhead, clasped, while the gun drops away; the view tips up with them
				local k = smooth(u)
				local y, x = -0.75 + 1.17 * k, 0.36 - 0.24 * k
				lWant = fist("L", Vector3.new(-x, y, -0.8 - 0.15 * k), rad(25) * k, rad(-35) * k)
				rWant = fist("R", Vector3.new(x, y, -0.8 - 0.15 * k), rad(-25) * k, rad(-35) * k)
				want.arms = 1
				vmWant, active.vmW = STOW, 1
				want.fov = 4 * k
				want.pitch = rad(6) * k
				if u >= 1 then
					active.phase, active.dropAt = "Drop", os.clock()
					whoosh("MeleeWhooshHeavy", 0.8, 0.9)
					-- the view is pulled down at the floor (never past straight down)
					local look = workspace.CurrentCamera.CFrame.LookVector
					local base = math.asin(math.clamp(look.Y, -1, 1)) - cur.pitch
					active.down = math.min(0, math.max(rad(-38), rad(-80) - base))
				end
			elseif active.phase == "Drop" then
				local dt2 = os.clock() - active.dropAt
				if root then
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.9, -cfg.Drop, root.AssemblyLinearVelocity.Z * 0.9)
				end
				-- the fists hammer down through the view as it tips to the floor
				local k = 1 - (1 - math.min(1, dt2 / 0.14)) ^ 2
				local y = 0.42 - 0.84 * k
				lWant = fist("L", Vector3.new(-0.12, y, -0.95 - 0.1 * k), rad(25), rad(-35 + 95 * k))
				rWant = fist("R", Vector3.new(0.12, y, -0.95 - 0.1 * k), rad(-25), rad(-35 + 95 * k))
				want.arms = 1
				vmWant, active.vmW = STOW, 1
				want.pitch = (active.down or 0) * smooth(dt2 / 0.12)
				want.fov = 9
				want.streak = 0.7 * smooth(dt2 / 0.1)
				focus = Vector2.new(0, 0.7)
				if hum.FloorMaterial ~= Enum.Material.Air and dt2 > 0.04 then
					slamLand(c, hum, root)
				elseif dt2 > 1.6 then
					finish() -- never landed (out of the map)
				end
			elseif active.phase == "Land" then
				local l = os.clock() - active.landAt
				-- the fists on the floor (a little bounce off it), held, then down out of the view as it comes back up
				-- and the gun returns
				local bounce = math.sin(math.clamp(l / 0.16, 0, 1) * math.pi) * 0.05
				local away = smooth((l - 0.3) / 0.35)
				local y = -0.42 + bounce - 0.9 * away
				lWant = fist("L", Vector3.new(-0.13, y, -1.05), rad(25), rad(60))
				rWant = fist("R", Vector3.new(0.13, y, -1.05), rad(-25), rad(60))
				want.arms = 1 - smooth((l - 0.45) / 0.25)
				vmWant, active.vmW = STOW, 1 - smooth((l - 0.4) / 0.3)
				Movement.stowed = l < 0.55
				want.pitch = (active.down or 0) * (1 - smooth((l - 0.18) / 0.5))
				want.fov = -5 * (1 - smooth(l / 0.3))
				want.drop = 0.55 * math.sin(math.clamp(l / 0.45, 0, 1) * math.pi) -- the knees take it
				if l >= 0.75 then
					finish()
				end
			end
		elseif kind == "Scream" then
			local cfg = Config.Scream
			if not active.released and t >= cfg.Release then
				active.released = true
				active.pulseAt = t + cfg.Pulse
				scream(c)
			end
			-- the roar works where you look while it lasts (Services/Abilities ScreamPulse)
			if active.released and t >= (active.pulseAt or math.huge) and t < cfg.Time - 0.2 and root then
				active.pulseAt = t + cfg.Pulse
				Remotes.get("Ability"):FireServer("ScreamPulse", root.Position, workspace.CurrentCamera.CFrame.LookVector)
			end
			local env = envelope(t, cfg.Time, 0.25, 0.4)
			-- the gun goes away; the fists come up to the chest on the breath in, then are flung out and down to
			-- the sides, clenched and shaking, for the roar
			vmWant, active.vmW = STOW, envelope(t, cfg.Time, 0.15, 0.3)
			local inhale = smooth(t / cfg.Release)
			local out = smooth((t - cfg.Release) / 0.12)
			local shake = active.released and (1 - smooth((t - (cfg.Time - 0.5)) / 0.3)) or 0
			local jx = (math.sin(t * 57) * 0.012 + math.sin(t * 31) * 0.008) * shake
			local jy = (math.sin(t * 49 + 1) * 0.012) * shake
			local lp = Vector3.new(-0.42 - 0.22 * out + jx, -0.62 + 0.14 * inhale - 0.06 * out + jy, -0.62 - 0.12 * out)
			local rp = Vector3.new(0.42 + 0.22 * out - jx, -0.62 + 0.14 * inhale - 0.06 * out - jy, -0.62 - 0.12 * out)
			lWant = fist("L", lp, rad(70) * (1 - out) + rad(15) * out, rad(-30) * (1 - out) + rad(40) * out)
			rWant = fist("R", rp, rad(-70) * (1 - out) - rad(15) * out, rad(-30) * (1 - out) + rad(40) * out)
			want.arms = env
			Movement.stowed = t < cfg.Time - 0.15
			local blast = active.released and math.max(0, 1 - (t - cfg.Release) / 0.5) or 0
			want.fov = 9 * blast
			want.streak = 0.35 * blast
			want.mult = 0.45
			-- a shake while the roar lasts
			if active.released and t < cfg.Time - 0.2 then
				want.roll = rad(math.sin(t * 41) * 0.8 + math.sin(t * 23) * 0.5)
			end
			if t >= cfg.Time then
				finish()
			end
		end
		if active then
			vmWant = ID:Lerp(vmWant, math.clamp(active.vmW or 0, 0, 1))
		end
	end
	-- ease everything (fast in, a little slower out)
	local k = math.min(1, dt * 22)
	for key, v in want do
		cur[key] += (v - cur[key]) * k
	end
	local ka = math.min(1, dt * 26)
	armL, armR = armL:Lerp(lWant, ka), armR:Lerp(rWant, ka)
	AbilityArms.pose(cur.arms, armL, armR)
	FirstPerson.extraPitch = cur.pitch
	vmCF = vmCF:Lerp(vmWant, math.min(1, dt * 18))
	Movement.extraDrop = cur.drop
	Movement.extraMult = cur.mult
	FirstPerson.extraFov = cur.fov
	FirstPerson.extraRoll = cur.roll
	SpeedLines.amount = cur.streak
	SpeedLines.focus = SpeedLines.focus:Lerp(focus, math.min(1, dt * 10))
	Viewmodel.setAbility(vmCF)
end)

-- charges come back one cooldown at a time
RunService.Heartbeat:Connect(function()
	local kind = player:GetAttribute("StartAbility")
	if charges > maxCharges() then
		charges = maxCharges()
		publishCD(kind)
	end
	if charges < maxCharges() and os.clock() >= nextCharge then
		charges += 1
		if charges < maxCharges() and Config[kind] then
			nextCharge = os.clock() + Config[kind].Cooldown
		end
		readyAt = nextCharge
		publishCD(kind)
	end
end)

-- Momentum: a kill during a slide or dash takes half a cooldown off the next charge
player:GetAttributeChangedSignal("RunKills"):Connect(function()
	local kind = player:GetAttribute("StartAbility")
	if active and (active.kind == "Slide" or active.kind == "Dash") and skill("Momentum") and Config[kind] and charges < maxCharges() then
		nextCharge -= Config[kind].Cooldown * 0.5
		readyAt = nextCharge
		publishCD(kind)
	end
end)

-- a fresh life: nothing carried over
player.CharacterAdded:Connect(function()
	finish()
	readyAt, charges, nextCharge = 0, maxCharges(), 0
	player:SetAttribute("AbilityReadyAt", 0)
	player:SetAttribute("AbilityCharges", charges)
end)

return Ability
