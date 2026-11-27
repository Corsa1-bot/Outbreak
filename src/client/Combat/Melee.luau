-- Main-slot melee (Config/Weapons Melee: Tsukiyo, Firebreak, Ripsaw). A swing finds up to Hits zombies inside its
-- arc (Range from the eye, Arc half-angle, a clear line to each) and sends them on the Knife remote as
-- (hits, nil, name); the server checks every one (Services/Combat onMelee). Hold weapons (Ripsaw) keep cutting at
-- Cooldown ticks while the button is down and the tank has fuel.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)

local player = Players.LocalPlayer
local STOP_SHORT = 2.5

local Melee = { held = false }
local last = -math.huge
local side = -1
local name, cfg

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.CollisionGroup = "Shot" -- also hits the boss's Ghost-group body (Services/Physics)

-- Studio test hook: LocalPlayer attr DevSwing = CFrame swings once as if the camera were there (tools/tests)
local devCam: CFrame? = nil
local function camera(): CFrame
	return devCam or workspace.CurrentCamera.CFrame
end

function Melee.set(weapon: string?)
	local c = weapon and Weapons[weapon]
	if type(c) == "table" and c.Melee then
		name, cfg = weapon, c
	else
		name, cfg = nil, nil
	end
	Melee.held = false
	Viewmodel.grind(false)
end

function Melee.active(): boolean
	return cfg ~= nil
end

-- every live zombie whose nearest body part is inside the cut, nearest first, one part each
local function inArc(cam: CFrame)
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return {}
	end
	local cosArc = math.cos(math.rad(cfg.Arc))
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder, folder }
	local found = {}
	for _, zombie in folder:GetChildren() do
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local best, bestPos, bestDist = nil, nil, cfg.Range
			for _, part in zombie:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					local inside = part.CFrame:PointToObjectSpace(cam.Position)
					local half = part.Size / 2
					local p = part.CFrame:PointToWorldSpace(Vector3.new(
						math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z)))
					local to = p - cam.Position
					local d = to.Magnitude
					if d < bestDist and (d < 1.5 or to.Unit:Dot(cam.LookVector) > cosArc) then
						best, bestPos, bestDist = part, p, d
					end
				end
			end
			-- nothing solid between the eye and the cut (no swinging through a wall)
			if best and not workspace:Raycast(cam.Position, (bestPos - cam.Position) * 0.95, params) then
				table.insert(found, { best, bestPos, bestDist })
			end
		end
	end
	table.sort(found, function(a, b)
		return a[3] < b[3]
	end)
	return found
end

local function lunge(root, goal: Vector3)
	local flat = (goal - root.Position) * Vector3.new(1, 0, 1)
	local distance = math.min(cfg.Lunge, flat.Magnitude - STOP_SHORT)
	if distance <= 0.05 then
		return
	end
	local dir = flat.Unit
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder, workspace:FindFirstChild("Zombies") }
	local wall = workspace:Raycast(root.Position, dir * (distance + 1), params)
	if wall then
		distance = math.min(distance, wall.Distance - 1)
	end
	if distance <= 0.05 then
		return
	end
	local moved, time = 0, 0.1
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(distance - moved, distance * dt / time)
		moved += step
		if root.Parent then
			root.CFrame += dir * step
		end
		if moved >= distance - 1e-3 or not root.Parent then
			conn:Disconnect()
		end
	end)
end

local function cut(weapon)
	local cam = camera()
	local hits, sent = inArc(cam), {}
	for i = 1, math.min(#hits, cfg.Hits) do
		table.insert(sent, { hits[i][1], hits[i][2] })
	end
	Net.fire("Knife", sent, nil, weapon)
	if #sent > 0 then
		for _, h in sent do
			Impact.hit({ Instance = h[1], Position = h[2], Normal = -cam.LookVector }, true, cam.LookVector)
		end
		local s = Sfx.play("KnifeHit")
		if s and cfg.Hold then
			s.PlaybackSpeed *= 0.7
		end
		if not cfg.Hold then
			FirstPerson.kick(-2.2, 1.2 * side, -2.5 * side)
		end
	end
	return #sent
end

local function swing()
	local now = os.clock()
	if not cfg or now - last < cfg.Cooldown then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if cfg.Fuel and (player:GetAttribute("Fuel_" .. name) or 0) <= 0 then
		Viewmodel.grind(false)
		return
	end
	last = now
	local weapon = name
	if cfg.Hold then
		Viewmodel.grind(true)
		FirstPerson.kick(0.15, (math.random() - 0.5) * 0.3, (math.random() - 0.5) * 0.4)
		cut(weapon)
		return
	end
	side = -side
	Viewmodel.swing(cfg.Swing, side)
	FirstPerson.kick(0.8, -1 * side, 1.5 * side) -- wind-up
	local first = inArc(camera())[1]
	if first and cfg.Lunge > 0 then
		task.delay(math.max(0, cfg.HitDelay - 0.1), lunge, root, first[2])
	end
	task.delay(cfg.HitDelay, function()
		if name ~= weapon then
			return -- swapped away mid-swing
		end
		FirstPerson.kick(-1.8, 3 * side, -4.5 * side)
		cut(weapon)
	end)
end

function Melee.press()
	Melee.held = true
	swing()
end

function Melee.release()
	Melee.held = false
	Viewmodel.grind(false)
end

-- hold weapons keep cutting; every frame from Loadout
function Melee.step()
	if cfg and cfg.Hold then
		if Melee.held then
			swing()
		else
			Viewmodel.grind(false)
		end
	end
end

if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevSwing"):Connect(function()
		local cf = player:GetAttribute("DevSwing")
		if typeof(cf) ~= "CFrame" or not cfg then
			return
		end
		player:SetAttribute("DevSwing", nil)
		devCam, last = cf, -math.huge
		swing()
		task.delay(cfg.HitDelay + 0.05, function()
			if devCam == cf then
				devCam = nil
			end
		end)
	end)
end

return Melee
