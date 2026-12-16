-- Player footsteps (Config/Footsteps): one step per stride of ground covered, so they match the pace (walk / sprint /
-- crouch), never while airborne or barely moving, sliding or dashing (user 2026-12-03: "when sliding i can still hear
-- my footsteps"): yours from Combat/Ability, other players' from their Pose slide flag (FX/Others) and a speed cap
-- (a dash is far past a sprint). Your own steps are 2D; other players' play at their feet (3D).
-- Roblox's default "Running" loop is muted. Style = workspace attr StepStyle (admin STEPS +) or Config Default.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Footsteps)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Ability = require(script.Parent.Parent.Combat.Ability)

local SLIDE_FLAG = 4 -- FX/Others FLAGS.Slide in char attr Pose
local OFF_MOVES = { Slide = true, Dash = true }

-- ownPhase: the local player's stride count + how far into the next one (a step lands on each whole number);
-- Camera/SprintCam (the head bob) and Combat/Viewmodel (the gun's bob, the run's arm pump) lock to it
local Footsteps = { ownPhase = 0, ownStride = Config.Stride.Walk }

-- a smooth per-frame copy of ownPhase (which moves with the physics): on by the ground covered, pulled toward it by the
-- shortest way, never so hard that the stride runs backwards
function Footsteps.follow(phase: number, speed: number, dt: number): number
	phase += speed * dt / Footsteps.ownStride
	local d = (Footsteps.ownPhase - phase) % 1
	if d > 0.5 then
		d -= 1
	end
	return phase + math.clamp(d * dt * 6, -dt * 0.8, dt * 0.8)
end

local me = Players.LocalPlayer
local walkers = {} -- character -> { hum, root, last, phase (strides taken) }

-- a character's stride count (FX/Others: its legs land on the step sounds); nil = not walking yet
function Footsteps.phaseOf(character: Model): number?
	local w = walkers[character]
	return w and w.phase
end

local function style()
	return Config.Styles[workspace:GetAttribute("StepStyle") or ""] or Config.Styles[Config.Default]
end

local function muteRunning(s)
	if s:IsA("Sound") and s.Name == "Running" then
		s.Volume = 0
		s:GetPropertyChangedSignal("Volume"):Connect(function()
			if s.Volume ~= 0 then
				s.Volume = 0
			end
		end)
	end
end

-- walk / sprint / crouch from the speed against the base walk speed
local function state(player, speed: number): string
	local base = player:GetAttribute("BaseWalkSpeed") or 14.5
	if speed > base * (1 + (Movement.SprintMult - 1) * 0.5) then
		return "Sprint"
	elseif speed < base * (Movement.CrouchMult + 1) * 0.5 then
		return "Crouch"
	end
	return "Walk"
end

local function step(player, w, st: string)
	local s = style()
	local own = player == me
	local at = (not own) and (w.root.Position - Vector3.new(0, 3, 0)) or nil
	local vol = Config.Volume[st] or 1
	for i, name in { s.Step, s.Layer } do
		local layerVol = i == 1 and 1 or (st == "Sprint" and (s.LayerSprint or 1) or st == "Crouch" and 0 or (s.LayerWalk or 1))
		if name and layerVol > 0 then
			local snd = Sfx.play(name, at)
			if snd then
				snd.Volume *= vol * layerVol
				if at then
					snd.RollOffMinDistance = 6
					snd.RollOffMaxDistance = Config.OthersFar
				end
			end
		end
	end
end

local function hook(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root then
		return
	end
	for _, s in root:GetChildren() do
		muteRunning(s)
	end
	root.ChildAdded:Connect(muteRunning)
	walkers[character] = { player = player, hum = hum, root = root, last = root.Position, phase = 0 }
	character.AncestryChanged:Connect(function()
		if not character.Parent then
			walkers[character] = nil
		end
	end)
end

local function watch(player)
	if player.Character then
		task.spawn(hook, player, player.Character)
	end
	player.CharacterAdded:Connect(function(c)
		hook(player, c)
	end)
end

function Footsteps.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	RunService.Heartbeat:Connect(function(dt)
		local camPos = workspace.CurrentCamera.CFrame.Position
		for character, w in walkers do
			local pos = w.root.Position
			local moved = Vector3.new(pos.X - w.last.X, 0, pos.Z - w.last.Z).Magnitude
			w.last = pos
			local speed = moved / math.max(dt, 1e-3)
			local grounded = w.hum.FloorMaterial ~= Enum.Material.Air and w.hum.Health > 0
			local own = w.player == me
			local base = w.player:GetAttribute("BaseWalkSpeed") or 14.5
			local gliding = (own and (OFF_MOVES[Ability.kind() or ""] == true))
				or (not own and bit32.band(character:GetAttribute("Pose") or 0, SLIDE_FLAG) ~= 0)
				or speed > base * Movement.SprintMult * 1.4 -- (no stride is that fast: a dash or a slide's burst)
			if not grounded or gliding or speed < Config.MinSpeed or moved > 6 then -- (a teleport is not a stride)
				-- half a stride banked: the first step after starting comes quickly
				w.phase = math.floor(w.phase) + math.min(w.phase % 1, 0.5)
				continue
			end
			local st = state(w.player, speed)
			local stride = Config.Stride[st] or 7
			local before = w.phase
			w.phase += moved / stride -- (in strides, not studs: walk -> sprint never jumps the beat)
			if math.floor(w.phase) > math.floor(before) and (own or (pos - camPos).Magnitude <= Config.OthersFar) then
				step(w.player, w, st)
			end
			if own then
				Footsteps.ownPhase, Footsteps.ownStride = w.phase, stride
			end
		end
	end)
end

return Footsteps
