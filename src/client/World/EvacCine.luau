-- Shared pieces of the Last Stop evac cinematics (World/EvacArrival: the heli's arrival, for everyone; World/EvacCutscene:
-- the first-person climb, local): easing, two-bone IK, ground rays, posable copies of character models (every joint a
-- Motor6D keyed in code, root anchored), the procedural horde poses, zombie voice takes at a spot, the [EvacCut] sound
-- log, and holding every other ScreenGui while a cinematic owns the screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Voices = require(ReplicatedStorage.Shared.Config.Voices)
local Fx = require(script.Parent.Parent.FX.Fx)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rad = math.rad

local C = {}

-- ---------------------------------------------------------------- maths
function C.clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
function C.ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
function C.easeOut(x: number): number
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) ^ 3
end
function C.easeIn(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * x
end
function C.span(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end
-- back-out (a small overshoot)
function C.backOut(x: number, k: number?): number
	x = math.clamp(x, 0, 1)
	local c = k or 1.4
	return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2
end

-- two-bone IK: the elbow for a shoulder S reaching H (upper L1, fore L2), bending toward `pole`
function C.elbowAt(S: Vector3, H: Vector3, L1: number, L2: number, pole: Vector3): Vector3
	local d = H - S
	local len = math.clamp(d.Magnitude, 0.05, L1 + L2 - 0.001)
	local dir = d.Unit
	local a = (L1 * L1 - L2 * L2 + len * len) / (2 * len)
	local hgt = math.sqrt(math.max(L1 * L1 - a * a, 0))
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude > 1e-4 then side.Unit else Vector3.yAxis
	return S + dir * a + side * hgt
end

-- ---------------------------------------------------------------- the world
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
C.rayParams = rayParams

function C.skipList(extra: { Instance }?): { Instance }
	local list = { Fx.folder, camera }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, n in { "Zombies", "EvacHeli", "Gibs" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	for _, e in extra or {} do
		table.insert(list, e)
	end
	return list
end

function C.groundY(pos: Vector3, skip: { Instance }): number
	rayParams.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), rayParams)
	return if hit then hit.Position.Y else pos.Y
end

-- a camera eye pulled in along the ray from `from` (a clear spot) so it never sits inside the map (lessons camera)
function C.clearEye(from: Vector3, eye: Vector3, skip: { Instance }, pad: number?): Vector3
	rayParams.FilterDescendantsInstances = skip
	local d = eye - from
	if d.Magnitude < 0.05 then
		return eye
	end
	local hit = workspace:Raycast(from, d, rayParams)
	if hit then
		return hit.Position - d.Unit * (pad or 0.6)
	end
	return eye
end

-- ---------------------------------------------------------------- posable copies
function C.quiet(p: BasePart, anchored: boolean)
	p.Anchored = anchored
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
end

function C.strip(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ProximityPrompt") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("Animator") then
			d:Destroy()
		end
	end
end

-- a posable copy of a character model: every joint a Motor6D (Transform keyed in code, or an Animator), root anchored
function C.posable(src: Model, name: string): any
	local was = src.Archivable
	src.Archivable = true
	local m = src:Clone()
	src.Archivable = was
	if not m then
		return nil
	end
	m.Name = name
	C.strip(m)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = true
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
	end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		m:Destroy()
		return nil
	end
	-- avatar rigs carry AnimationConstraints: real Motor6Ds so the joints can be keyed (as Zombie/Rig toMotors)
	for _, c in m:GetDescendants() do
		if c:IsA("AnimationConstraint") and c.Attachment0 and c.Attachment1 then
			local motor = Instance.new("Motor6D")
			motor.Name = c.Name
			motor.Part0, motor.Part1 = c.Attachment0.Parent :: BasePart, c.Attachment1.Parent :: BasePart
			motor.C0, motor.C1 = c.Attachment0.CFrame, c.Attachment1.CFrame
			motor.Parent = c.Attachment1.Parent
		end
	end
	for _, c in m:GetDescendants() do
		if c:IsA("AnimationConstraint") or c:IsA("BallSocketConstraint") then
			c:Destroy()
		end
	end
	local joints = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			C.quiet(d, d == root)
			d.LocalTransparencyModifier = 0 -- (a first-person body is hidden locally: its clone would be too)
			if d.Name == "Blocker" then
				d:Destroy()
			end
		elseif d:IsA("Motor6D") then
			joints[d.Name] = d
		elseif d:IsA("PointLight") then
			d.Shadows = false
		end
	end
	m.PrimaryPart = root
	local cf, size = m:GetBoundingBox()
	local lift = root.Position.Y - (cf.Position.Y - size.Y / 2) -- the root's height over the feet
	return { model = m, root = root, joints = joints, lift = lift, head = m:FindFirstChild("Head"), hum = hum }
end

function C.key(rig, name: string, x: number, y: number?, z: number?)
	local j = rig.joints[name]
	if j then
		j.Transform = CFrame.Angles(rad(x), rad(y or 0), rad(z or 0))
	end
end
local key = C.key

-- ---- the horde's procedural poses (R15; +X shoulder = arm forward/up, -X knee = bend, +X neck = look up, -X waist =
-- lean in). Keep anims simple (user): readable, a few sines.
function C.poseReach(z, t: number, k: number)
	local ph = z.phase
	local a = math.sin(t * z.speed + ph)
	local b = math.sin(t * z.speed * 1.13 + ph + 1.9)
	local up = z.up or 150
	key(z, "RightShoulder", (up + 14 * a) * k, 6 * b, (14 + 8 * b) * k)
	key(z, "LeftShoulder", (up - 14 * a) * k, -6 * a, (-14 - 8 * a) * k)
	key(z, "RightElbow", (24 + 18 * b) * k)
	key(z, "LeftElbow", (24 - 18 * a) * k)
	key(z, "RightWrist", 20 * a * k)
	key(z, "LeftWrist", -20 * b * k)
	key(z, "Neck", (34 + 8 * b) * k, 10 * a, 6 * b)
	key(z, "Waist", (-(z.lean or 10) + 5 * a) * k + 8 * (1 - k), 6 * b)
	local crouch = z.crouch or 0
	key(z, "RightHip", (10 + crouch) * k + 6 * a, 0, 4)
	key(z, "LeftHip", (14 + crouch) * k - 6 * a, 0, -4)
	key(z, "RightKnee", -(16 + crouch * 1.4) * k - 6 * math.max(a, 0))
	key(z, "LeftKnee", -(18 + crouch * 1.4) * k - 6 * math.max(-a, 0))
end

function C.poseRun(z, t: number)
	local s = math.sin(t * 11 + z.phase)
	local c = math.cos(t * 11 + z.phase)
	key(z, "RightHip", 38 * s)
	key(z, "LeftHip", -38 * s)
	key(z, "RightKnee", -30 - 34 * math.max(-c, 0))
	key(z, "LeftKnee", -30 - 34 * math.max(c, 0))
	key(z, "RightShoulder", 70 - 30 * s, 0, 12)
	key(z, "LeftShoulder", 70 + 30 * s, 0, -12)
	key(z, "RightElbow", 40)
	key(z, "LeftElbow", 40)
	key(z, "Waist", -22, 6 * s)
	key(z, "Neck", 18, -6 * s)
end

-- the real zombie models (ReplicatedStorage.Models.Zombies) by kind; live copies as a fallback
function C.zombieTemplates(kinds: { string }?): { Model }
	local list = {}
	local models = ReplicatedStorage:FindFirstChild("Models")
	local zs = models and models:FindFirstChild("Zombies")
	for _, name in kinds or { "Walker", "Runner", "Feral" } do
		local node = zs and zs:FindFirstChild(name)
		if node and node:IsA("Folder") then
			for _, v in node:GetChildren() do
				if v:IsA("Model") then
					table.insert(list, v)
				end
			end
		elseif node and node:IsA("Model") then
			table.insert(list, node)
		end
	end
	if #list == 0 then
		local live = workspace:FindFirstChild("Zombies")
		for _, z in live and live:GetChildren() or {} do
			if z:IsA("Model") and not z:GetAttribute("Boss") then
				table.insert(list, z)
				if #list >= 3 then
					break
				end
			end
		end
	end
	return list
end

-- a zombie voice take (Config/Voices row { id, start, end, gain }) at a spot
function C.voice(set: string, at: Vector3, vol: number, pitch: number?): Sound?
	local v = Voices.Walker
	local list = v[set]
	if not list or #list == 0 then
		return nil
	end
	local take = list[math.random(#list)]
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. take[1]
	s.Volume = vol * (take[4] or 1)
	s.PlaybackSpeed = (pitch or v.Pitch or 1) * (0.94 + math.random() * 0.12)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = 140
	s.TimePosition = take[2]
	s.Parent = a
	local dist = Instance.new("DistortionSoundEffect")
	dist.Level = v.Rough or 0.2
	dist.Parent = s
	s:Play()
	task.delay((take[3] - take[2]) / s.PlaybackSpeed + 0.05, function()
		a:Destroy()
	end)
	return s
end

-- [EvacCut] beat log: every layer that should be sounding, with IsPlaying + Volume (nobody can listen to a Studio run)
function C.sndInfo(s: Sound?): string
	if not s then
		return "-"
	end
	return ("%s(%s %.2f)"):format(s.Name, if s.IsPlaying then "on" else "OFF", s.Volume)
end

-- hold every other enabled ScreenGui (kept: `keep` names, our own gui, Fade) while a cinematic runs; one switching
-- itself on meanwhile (an upgrade pick at a round end) is held too. Returns release().
function C.holdGuis(own: ScreenGui, keep: { [string]: boolean }?): () -> ()
	local held, conns = {}, {}
	local live = true
	local function hold(g: Instance)
		if not g:IsA("ScreenGui") or g == own or g.Name == "Fade" or (keep and keep[g.Name]) then
			return
		end
		if g.Enabled then
			held[g] = true
			g.Enabled = false
		end
		table.insert(conns, g:GetPropertyChangedSignal("Enabled"):Connect(function()
			if live and g.Enabled then
				held[g] = true
				g.Enabled = false
			end
		end))
	end
	for _, g in player.PlayerGui:GetChildren() do
		hold(g)
	end
	table.insert(conns, player.PlayerGui.ChildAdded:Connect(function(g)
		task.defer(function()
			if live then
				hold(g)
			end
		end)
	end))
	return function()
		live = false
		for _, c in conns do
			c:Disconnect()
		end
		for g in held do
			-- (a screen that closed itself while held stays shut: the vote's result was still on as the arrival took
			-- over, it hid itself under the hold, and the hand-back turned it on again over gameplay, 2026-12-15)
			if g.Parent and not g:GetAttribute("Closed") then
				g.Enabled = true
			end
		end
	end
end

-- the player's own movement off / back on: the PlayerModule's controls if the place has one (ours has none:
-- FindFirstChild, a WaitForChild held things up), and the root anchored locally (the client owns its character)
local heldRoot: BasePart? = nil
function C.controls(on: boolean)
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if module then
		pcall(function()
			local ctl = (require(module :: ModuleScript) :: any):GetControls()
			if on then
				ctl:Enable()
			else
				ctl:Disable()
			end
		end)
	end
	if on then
		if heldRoot and heldRoot.Parent then
			heldRoot.Anchored = false
		end
		heldRoot = nil
	else
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and not root.Anchored then
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = true
			heldRoot = root
		end
	end
end

return C
