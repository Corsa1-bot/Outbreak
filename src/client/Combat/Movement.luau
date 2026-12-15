-- Sprint, crouch (crouch key toggles or holds per Settings, crouch-hold key always holds), downed crawl, jump/landing feel.
-- The client owns Humanoid.WalkSpeed after spawn: BaseWalkSpeed x the current mode's multiplier.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local cfg = require(ReplicatedStorage.Shared.Config.Movement)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local AdrenalineMult = require(ReplicatedStorage.Shared.Config.Items).Syringe.SpeedMult
local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Aim = require(script.Parent.Aim)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer
local Key = Enum.KeyCode

-- extraDrop (studs) / extraMult (walk speed) are driven by Combat/Ability (the slide drops the eye; the scream slows you)
-- sliding (Combat/Ability) holds the sprint off so the gun stays up and fires through the slide (user 2026-12-01)
-- stowed: the hands are busy with a ground slam / scream (the gun is put away): no firing, reloading or swings
local Movement = { sprint = 0, crouch = 0, extraDrop = 0, extraMult = 1, sliding = false, stowed = false }

local wantSprint, crouchToggle, crouchHeld = false, false, false
local sprinting = false
local sprintEnded = -math.huge
local landedAt = -math.huge
local airborne = false
local sprintSpring = Spring.new(0, 12, 1)
local crouchSpring = Spring.new(0, 10, 1)
local dropSpring = Spring.new(0, 9, 1)

local function humanoid()
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

function Movement.downed()
	return player:GetAttribute("Downed") == true
end

function Movement.crouched()
	return (crouchToggle or crouchHeld) and not Movement.downed()
end

function Movement.sprinting()
	return sprinting
end

-- firing raises the gun out of a sprint; there's a short delay before the shot is allowed
function Movement.canFire()
	if Movement.stowed then
		return false
	end
	if Movement.sliding then
		return true
	end
	return not sprinting and os.clock() - sprintEnded >= cfg.SprintRaise
end

function Movement.stopSprint()
	wantSprint = false
end

-- touch buttons (UI/TouchControls): sprint and crouch as toggles
function Movement.toggleSprint()
	wantSprint = not wantSprint
	crouchToggle = false
end
function Movement.toggleCrouch()
	crouchToggle = not crouchToggle
	wantSprint = false
end
function Movement.sprintOn()
	return wantSprint
end
function Movement.crouchOn()
	return crouchToggle or crouchHeld
end

-- extra spread (deg): big in the air, fading after a landing
function Movement.spreadPenalty()
	if airborne then
		return cfg.AirSpread
	end
	local since = os.clock() - landedAt
	if since < cfg.LandWindow then
		return cfg.LandSpread * (1 - since / cfg.LandWindow)
	end
	return 0
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local key = input.KeyCode
	-- the ability key wins over an old crouch bind on the same key (C was crouch before the abilities, 2026-12-01)
	if key == Settings.key("KeyAbility") and (player:GetAttribute("StartAbility") or "None") ~= "None" then
		return
	end
	if key == Settings.key("KeySprint") or key == Key.ButtonL3 then
		wantSprint = Settings.get("SprintMode") ~= "TOGGLE" or not wantSprint
		crouchToggle = false
	elseif key == Settings.key("KeyCrouch") and Settings.get("CrouchMode") == "HOLD" then
		crouchHeld = true
	elseif key == Settings.key("KeyCrouch") or key == Key.ButtonB then
		crouchToggle = not crouchToggle
	elseif key == Settings.key("KeyCrouchHold") then
		crouchHeld = true
	elseif input.KeyCode == Key.Space then
		crouchToggle = false
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local key = input.KeyCode
	if (key == Settings.key("KeySprint") or key == Key.ButtonL3) and Settings.get("SprintMode") ~= "TOGGLE" then
		wantSprint = false
	elseif key == Settings.key("KeyCrouchHold") or key == Settings.key("KeyCrouch") and Settings.get("CrouchMode") == "HOLD" then
		crouchHeld = false
	end
end)

local function onCharacter(character)
	local hum = character:WaitForChild("Humanoid")
	wantSprint, crouchToggle, crouchHeld = false, false, false
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			FirstPerson.kick(1.2, 0, 0)
		elseif new == Enum.HumanoidStateType.Landed then
			local root = character:FindFirstChild("HumanoidRootPart")
			local fall = root and math.abs(math.min(root.AssemblyLinearVelocity.Y, 0)) or 0
			landedAt = os.clock()
			FirstPerson.kick(-math.clamp(fall * 0.08, 0.8, 4), 0, (math.random() - 0.5) * 1.5)
		end
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

-- Studio only: LocalPlayer attr DevSprint = true holds the sprint and runs where the camera looks (key injection doesn't
-- reach a running game); nil / false lets go. Moves after the control module (Input) so its zero input doesn't win.
if RunService:IsStudio() then
	local devRun = false
	player:GetAttributeChangedSignal("DevSprint"):Connect(function()
		devRun = player:GetAttribute("DevSprint") == true
		wantSprint = devRun
	end)
	RunService:BindToRenderStep("DevSprint", Enum.RenderPriority.Input.Value + 1, function()
		local hum = devRun and humanoid()
		if hum then
			local look = workspace.CurrentCamera.CFrame.LookVector
			hum:Move(Vector3.new(look.X, 0, look.Z).Unit, false)
		end
	end)
end

RunService.RenderStepped:Connect(function(dt)
	local hum = humanoid()
	if not hum or hum.Health <= 0 then
		return
	end
	local downed = Movement.downed()
	airborne = hum.FloorMaterial == Enum.Material.Air

	-- sprint only while moving forward, not aiming, crouched or downed
	local cam = workspace.CurrentCamera.CFrame
	local flat = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z)
	local forward = hum.MoveDirection.Magnitude > 0.1 and (flat.Magnitude < 0.05 or hum.MoveDirection:Dot(flat.Unit) > 0.5)
	local nowSprinting = wantSprint and forward and not downed and not Aim.held and not Movement.crouched() and not Movement.sliding
	if sprinting and not nowSprinting then
		sprintEnded = os.clock()
	end
	sprinting = nowSprinting

	local mult = downed and cfg.DownedMult or sprinting and cfg.SprintMult or Movement.crouched() and cfg.CrouchMult or 1
	mult *= 1 - (1 - cfg.AimMult) * Aim.amount()
	mult *= player:GetAttribute("SlowMult") or 1 -- concussed by a boss slam (Boss/Concussion)
	if (player:GetAttribute("AdrenalineUntil") or 0) > workspace:GetServerTimeNow() then
		mult *= AdrenalineMult -- Adrenaline Syringe (Services/Pickups, Config/Items.Syringe)
	end
	mult *= Movement.extraMult
	local held = Weapons[player:GetAttribute("Weapon")]
	mult *= type(held) == "table" and held.MoveMult or 1 -- heavy guns walk slower
	local speed = (player:GetAttribute("BaseWalkSpeed") or 14.5) * mult
	if math.abs(hum.WalkSpeed - speed) > 0.01 then
		hum.WalkSpeed = speed
	end

	sprintSpring.target = sprinting and 1 or 0
	crouchSpring.target = Movement.crouched() and 1 or 0
	dropSpring.target = downed and cfg.DownedDrop or Movement.crouched() and cfg.CrouchDrop or 0
	Movement.sprint = math.clamp(sprintSpring:update(dt), 0, 1)
	Movement.crouch = math.clamp(crouchSpring:update(dt), 0, 1)
	hum.CameraOffset = Vector3.new(0, (cfg.EyeRaise or 0) - dropSpring:update(dt) - Movement.extraDrop, 0)
end)

return Movement
