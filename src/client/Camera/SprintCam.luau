-- Sprint head bob (user 2026-12-03: "when sprinting add some camera movement while sprinting").
-- One dip per footstep, locked to World/Footsteps (the eye drops as a foot lands and rises mid-stride, with a small nod),
-- a side-to-side sway + roll once per two steps, and a small forward lean + FOV push while the sprint is on.
-- Scaled by how fast you really go against the sprint speed and by the "Weapon + view bob" setting (0 = off); fades out
-- under ADS and while an ability (slide / dash / slam / scream) runs its own camera. Camera/FirstPerson draws it
-- render-only (FirstPerson.bob), so it never steers the aim; the viewmodel rides with the view, its sprint pose untouched.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stride = require(ReplicatedStorage.Shared.Config.Footsteps).Stride
local Movement = require(script.Parent.Parent.Combat.Movement)
local Aim = require(script.Parent.Parent.Combat.Aim)
local Ability = require(script.Parent.Parent.Combat.Ability)
local Footsteps = require(script.Parent.Parent.World.Footsteps)
local Settings = require(script.Parent.Parent.Settings)
local FirstPerson = require(script.Parent.FirstPerson)

local player = Players.LocalPlayer
local rad, cos, sin, pi = math.rad, math.cos, math.sin, math.pi

-- at full sprint, Bob setting 1. User 2026-12-03 after the first Play: "a bit too much, lower it a bit more" -> every
-- amount is 55 % of the first pass (Lift 0.11, Sway 0.07, Roll 1.3, Nod 0.45, Lean 1.5, Fov 5); easing unchanged.
local TUNE = {
	Lift = 0.06, -- studs up / down each step (0.12 peak to peak), lowest as the foot lands
	Sway = 0.04, -- studs side to side, one swing per step
	Roll = 0.7, -- deg roll with the sway
	Nod = 0.25, -- deg pitch with each step (down as the foot lands)
	Lean = 0.8, -- deg forward lean (the view tips down a touch)
	Fov = 2.75, -- deg FOV push
	In = 4, -- ease rates (1/s): sprint start, sprint stop, ADS / ability
	Out = 6,
	Cut = 14,
}

local SprintCam = { tune = TUNE }

local w = 0 -- sprint weight 0..1 (eased)
local g = 0 -- on the ground 0..1 (eased): the stride motion pauses in the air, the lean / FOV stay
local phase = 0 -- strides taken (a foot lands on each whole number)

local function rest()
	local bob = FirstPerson.bob
	bob.pos, bob.rot, bob.fov = Vector3.zero, Vector3.zero, 0
end

local function update(dt: number)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target, speed, grounded = 0, 0, false
	local cut = Aim.held or Ability.busy()
	if hum and root and hum.Health > 0 and player:GetAttribute("InMenu") ~= true and not player:GetAttribute("CamOverride") then
		local v = root.AssemblyLinearVelocity
		speed = Vector3.new(v.X, 0, v.Z).Magnitude
		grounded = hum.FloorMaterial ~= Enum.Material.Air
		local pace = math.clamp(speed / math.max(hum.WalkSpeed, 1), 0, 1.15)
		target = cut and 0 or Movement.sprint * pace * (1 - Aim.amount()) * (Settings.get("Bob") or 1)
	end
	local rate = target >= w and TUNE.In or cut and TUNE.Cut or TUNE.Out
	w += (target - w) * math.min(1, dt * rate)
	g += ((grounded and 1 or 0) - g) * math.min(1, dt * 8)
	if grounded then
		phase += speed * dt / Stride.Sprint
		-- lock onto the step sounds: pull toward Footsteps' own stride count by the shortest way (never so hard that
		-- the stride runs backwards)
		local d = (Footsteps.ownPhase - phase) % 1
		if d > 0.5 then
			d -= 1
		end
		phase += math.clamp(d * dt * 4, -dt * 0.8, dt * 0.8)
	end
	if w < 1e-3 and target == 0 then
		w = 0
		rest()
		return
	end
	local step = cos(2 * pi * phase) -- 1 as a foot lands, -1 mid-stride
	local side = sin(pi * phase) -- one swing per step: left foot, right foot
	local k = w * g
	local bob = FirstPerson.bob
	bob.pos = Vector3.new(TUNE.Sway * side * k, -TUNE.Lift * step * k, 0)
	bob.rot = Vector3.new(rad(-TUNE.Lean * w - TUNE.Nod * step * k), 0, rad(-TUNE.Roll * side * k))
	bob.fov = TUNE.Fov * w
end

function SprintCam.start()
	-- before FirstPerson draws it (Camera + 1)
	RunService:BindToRenderStep("SprintCam", Enum.RenderPriority.Camera.Value - 2, update)
end

return SprintCam
