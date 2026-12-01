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

local player = Players.LocalPlayer
local rad = math.rad
local ID = CFrame.identity

local Ability = {}

local active = nil -- { kind, t0, ... } the move playing
local readyAt = 0
local lv, att -- the slide / dash LinearVelocity on the root

-- eased values the frame loop writes out (each eases to its target)
local cur = { drop = 0, fov = 0, roll = 0, streak = 0, mult = 1 }
local vmCF = ID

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
		and not player:GetAttribute("InAdmin") and not player:GetAttribute("CamOverride") and not player:GetAttribute("InResults")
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
end

local function startCooldown(kind: string)
	local cd = Config[kind].Cooldown
	readyAt = os.clock() + cd
	player:SetAttribute("AbilityCD", cd)
	player:SetAttribute("AbilityReadyAt", readyAt)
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
	local base = (player:GetAttribute("BaseWalkSpeed") or 16) * MoveCfg.SprintMult
	active = { kind = "Slide", t0 = os.clock(), dir = dir, v0 = math.max(have, base) * Config.Slide.Boost }
	drive(root)
	MotionBlur.pulse(0.9)
	FirstPerson.kick(-2.4, 0, -1.5)
	whoosh("MeleeWhooshHeavy", 0.62, 0.8)
	return true
end

function START.Dash(hum, root)
	local cam = workspace.CurrentCamera.CFrame
	local dir = hum.MoveDirection.Magnitude > 0.1 and flat(hum.MoveDirection) or flat(cam.LookVector)
	local c = Config.Dash
	active = { kind = "Dash", t0 = os.clock(), dir = dir, v0 = c.Distance / (c.Time * 0.75),
		side = dir:Dot(flat(cam.RightVector)), fwd = dir:Dot(flat(cam.LookVector)), air = hum.FloorMaterial == Enum.Material.Air }
	drive(root)
	MotionBlur.pulse(1.6)
	FirstPerson.kick(-1.2 * active.fwd, -2.5 * active.side, 4 * active.side)
	whoosh("MeleeWhooshBlade", 0.8, 1.1)
	whoosh("MeleeWhooshHeavy", 1.1, 0.6)
	return true
end

function START.GroundSlam(hum, root)
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	active = { kind = "GroundSlam", t0 = os.clock(), phase = grounded and "Hop" or "Drop", dropAt = grounded and nil or os.clock() }
	if grounded then
		root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.5, Config.GroundSlam.Hop, root.AssemblyLinearVelocity.Z * 0.5)
		FirstPerson.kick(2.2, 0, 0)
		whoosh("MeleeWhooshHeavy", 0.7, 0.7)
	end
	return true
end

function START.Scream(hum, root)
	active = { kind = "Scream", t0 = os.clock(), released = false }
	-- the breath in: the view tips back a little
	FirstPerson.path(function(u)
		local inhale = smooth(u / 0.32)
		local blast = smooth((u - 0.32) / 0.1) * (1 - smooth((u - 0.6) / 0.4))
		return Vector3.new(3.5 * inhale * (1 - smooth((u - 0.3) / 0.1)) + 2 * blast, 0, 0)
	end, Config.Scream.Time)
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
		Necro.howl(c, pos, cfg.Radius) -- THE HOLLOW's roar: ripples, the breath plume, a ring of dust, the roar
	end
	FirstPerson.kick(-3, (math.random() - 0.5) * 3, (math.random() - 0.5) * 5)
	MotionBlur.pulse(0.8)
end

-- ---------------------------------------------------------------- input
local function try()
	local kind = player:GetAttribute("StartAbility")
	if not Config[kind] or active or os.clock() < readyAt or not playing() then
		return
	end
	local _, hum, root = character()
	if START[kind](hum, root) then
		startCooldown(kind)
	end
end
Ability.use = try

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
	elseif e.kind == "Scream" then
		local c = typeof(e.from) == "Instance" and e.from.Character
		local head = c and c:FindFirstChild("Head")
		Necro.howl(c, head and head.Position or e.pos + Vector3.new(0, 1.5, 0), Config.Scream.Radius)
	end
end)

-- ---------------------------------------------------------------- every frame
RunService.RenderStepped:Connect(function(dt)
	local want = { drop = 0, fov = 0, roll = 0, streak = 0, mult = 1 }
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
			if root and hum.FloorMaterial ~= Enum.Material.Air and root.AssemblyLinearVelocity.Y > 3 then
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 3, root.AssemblyLinearVelocity.Z) -- no hops off floor clutter
			end
			want.drop = cfg.Drop * env
			want.fov = 11 * env * (speed / active.v0)
			want.roll = -rad(4.5) * env
			want.streak = 0.55 * env * (speed / active.v0)
			vmWant = CFrame.new(-0.04, -0.11, 0.06) * CFrame.Angles(rad(-9), rad(5), rad(-13))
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
				vmWant = CFrame.new(0.02, 0.22, 0.12) * CFrame.Angles(rad(38), rad(-4), rad(4)) -- hauled up overhead
				active.vmW = smooth(u)
				want.fov = 4 * smooth(u)
				if u >= 1 then
					active.phase, active.dropAt = "Drop", os.clock()
					whoosh("MeleeWhooshHeavy", 0.8, 0.9)
				end
			elseif active.phase == "Drop" then
				local dt2 = os.clock() - active.dropAt
				if root then
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.9, -cfg.Drop, root.AssemblyLinearVelocity.Z * 0.9)
				end
				vmWant = CFrame.new(0.02, -0.12, -0.05) * CFrame.Angles(rad(-34), rad(-2), rad(-3)) -- driven down
				active.vmW = 1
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
				-- the weapon hammers down out of the frame and comes back up
				local dip = math.sin(math.clamp(l / 0.5, 0, 1) * math.pi) * (1 - smooth((l - 0.25) / 0.35))
				vmWant = CFrame.new(0, -0.28, 0.04) * CFrame.Angles(rad(-22), 0, rad(-4))
				active.vmW = dip
				want.fov = -5 * (1 - smooth(l / 0.3))
				want.drop = 0.55 * math.sin(math.clamp(l / 0.45, 0, 1) * math.pi) -- the knees take it
				if l >= 0.6 then
					finish()
				end
			end
		elseif kind == "Scream" then
			local cfg = Config.Scream
			if not active.released and t >= cfg.Release then
				active.released = true
				scream(c)
			end
			local env = envelope(t, cfg.Time, 0.25, 0.35)
			vmWant = CFrame.new(0, -0.26, 0.14) * CFrame.Angles(rad(-24), 0, rad(-6)) -- the arms drop away while you roar
			active.vmW = env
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
	vmCF = vmCF:Lerp(vmWant, math.min(1, dt * 18))
	Movement.extraDrop = cur.drop
	Movement.extraMult = cur.mult
	FirstPerson.extraFov = cur.fov
	FirstPerson.extraRoll = cur.roll
	SpeedLines.amount = cur.streak
	SpeedLines.focus = SpeedLines.focus:Lerp(focus, math.min(1, dt * 10))
	Viewmodel.setAbility(vmCF)
end)

-- a fresh life: nothing carried over
player.CharacterAdded:Connect(function()
	finish()
	readyAt = 0
	player:SetAttribute("AbilityReadyAt", 0)
end)

return Ability
