-- Pistol: semi-auto fire with client raycast -> Fire remote, bloom spread, reload.
-- Mag/Reserve are server attributes; the client predicts them locally so the HUD reacts at once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local cfg = require(ReplicatedStorage.Shared.Config.Weapons).Pistol
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)
local MotionBlur = require(script.Parent.Parent.FX.MotionBlur)
local Aim = require(script.Parent.Aim)
local Movement = require(script.Parent.Movement)

local player = Players.LocalPlayer

local Gun = { active = false }

local lastShot = -math.huge
local bloom = 0
local spread = cfg.Spread
local reloading = false
local token = 0

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.CollisionGroup = "Shot" -- also hits the boss's Ghost-group body (Services/Physics)

-- Studio test hook: LocalPlayer attr DevShot = CFrame fires one real shot from it, no spread (tools/tests)
local devAim: CFrame? = nil

if player:GetAttribute("Mag") == nil then
	player:SetAttribute("Mag", cfg.Mag)
	player:SetAttribute("Reserve", cfg.Reserve)
end

-- Upgrade multipliers (server writes them), each x the base value: ReloadMult x reload time,
-- FireRateMult x shots/s, SpreadMult x spread, RecoilMult x kick/climb.
local function mult(name)
	return player:GetAttribute(name) or 1
end

local function ammo()
	return player:GetAttribute("Mag") or 0, player:GetAttribute("Reserve") or 0
end

-- Called once per frame; returns the current cone half-angle in degrees.
-- Gun.parts splits it (base, move, fire) for the crosshair's movement/firing error lines.
Gun.parts = { base = cfg.Spread, move = 0, fire = 0 }
function Gun.spread(dt)
	bloom *= math.exp(-cfg.BloomRecovery * dt)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity or Vector3.zero
	local move = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 16, 0, 1.5) * cfg.MoveSpread
	-- air/landing penalty sits on top of the normal cap: jump shots are a gamble
	local raw = cfg.Spread + move + bloom
	local k = math.min(raw, cfg.MaxSpread) / raw * (1 - 0.6 * Aim.amount()) * mult("SpreadMult")
	local parts = Gun.parts
	parts.base, parts.move = cfg.Spread * k, move * k
	parts.fire = bloom * k + Movement.spreadPenalty() * mult("SpreadMult")
	spread = parts.base + parts.move + parts.fire
	return spread
end

local function aim()
	if devAim then
		return devAim.Position, devAim.LookVector
	end
	local cam = workspace.CurrentCamera.CFrame
	local angle = math.rad(spread) * math.sqrt(math.random())
	local dir = (cam * CFrame.Angles(0, 0, math.random() * 2 * math.pi) * CFrame.Angles(angle, 0, 0)).LookVector
	return cam.Position, dir
end

function Gun.reload()
	local mag, reserve = ammo()
	if reloading or not Gun.active or mag >= cfg.Mag or reserve <= 0 then
		return
	end
	reloading = true
	token += 1
	local mine = token
	local empty = mag == 0
	local time = (empty and cfg.ReloadEmpty or cfg.Reload) * mult("ReloadMult")
	Net.fire("Reload", "Pistol")
	Viewmodel.reload(time, empty)
	task.delay(time, function()
		if mine ~= token then
			return
		end
		reloading = false
		local m, r = ammo()
		local take = math.min(cfg.Mag - m, r)
		player:SetAttribute("Mag", m + take)
		player:SetAttribute("Reserve", r - take)
	end)
end

function Gun.cancel()
	if reloading then
		reloading = false
		token += 1
		Viewmodel.stopReload()
	end
end

function Gun.trigger()
	local now = os.clock()
	if not Movement.canFire() then
		-- pulling the trigger drops the sprint; the gun comes up after a short raise
		Movement.stopSprint()
		return
	end
	if reloading or now - lastShot < 1 / (cfg.Rate * mult("FireRateMult")) then
		return
	end
	lastShot = now
	local mag = ammo()
	if mag <= 0 then
		Viewmodel.dry()
		Gun.reload()
		return
	end
	mag -= 1
	player:SetAttribute("Mag", mag)

	local origin, dir = aim()
	-- bullets pass barricade planks so zombies behind them / climbing through can be hit
	local ignore = CollectionService:GetTagged("Barricade")
	table.insert(ignore, player.Character)
	table.insert(ignore, workspace.CurrentCamera)
	table.insert(ignore, Fx.folder)
	params.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(origin, dir * cfg.Range, params)
	Net.fire("Fire", "Pistol", origin, dir, result and result.Instance, result and result.Position)

	Viewmodel.fire(mag == 0)
	local recoil = mult("RecoilMult") * (1 - 0.4 * Aim.amount())
	FirstPerson.kick(cfg.Kick * recoil, (math.random() - 0.5) * cfg.Kick * 0.6 * recoil, (math.random() - 0.5) * 0.6)
	FirstPerson.climb(cfg.Climb * recoil)
	MotionBlur.pulse(1)
	bloom += cfg.ShotSpread
	if result then
		Impact.hit(result, false, dir)
	end
	if mag == 0 then
		task.delay(0.3, Gun.reload)
	end
end

if game:GetService("RunService"):IsStudio() then
	player:GetAttributeChangedSignal("DevShot"):Connect(function()
		local cf = player:GetAttribute("DevShot")
		if typeof(cf) ~= "CFrame" then
			return
		end
		player:SetAttribute("DevShot", nil)
		devAim, lastShot = cf, -math.huge
		Gun.trigger()
		devAim = nil
	end)
end

return Gun
