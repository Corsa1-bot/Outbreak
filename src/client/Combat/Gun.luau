-- Pistol: semi-auto fire with client raycast -> Fire remote, bloom spread, reload.
-- Mag/Reserve are server attributes; the client predicts them locally so the HUD reacts at once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local cfg = require(ReplicatedStorage.Shared.Config.Weapons).Pistol
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)

local player = Players.LocalPlayer

local Gun = { active = false }

local lastShot = -math.huge
local bloom = 0
local spread = cfg.Spread
local reloading = false
local token = 0

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

if player:GetAttribute("Mag") == nil then
	player:SetAttribute("Mag", cfg.Mag)
	player:SetAttribute("Reserve", cfg.Reserve)
end

local function ammo()
	return player:GetAttribute("Mag") or 0, player:GetAttribute("Reserve") or 0
end

-- Called once per frame; returns the current cone half-angle in degrees.
function Gun.spread(dt)
	bloom *= math.exp(-cfg.BloomRecovery * dt)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity or Vector3.zero
	local move = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 16, 0, 1.5) * cfg.MoveSpread
	spread = math.min(cfg.Spread + move + bloom, cfg.MaxSpread)
	return spread
end

local function aim()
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
	local time = empty and cfg.ReloadEmpty or cfg.Reload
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
	if reloading or now - lastShot < 1 / cfg.Rate then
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
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder }
	local result = workspace:Raycast(origin, dir * cfg.Range, params)
	Net.fire("Fire", "Pistol", origin, dir, result and result.Instance, result and result.Position)

	Viewmodel.fire(mag == 0)
	FirstPerson.kick(cfg.Kick, (math.random() - 0.5) * cfg.Kick * 0.6, (math.random() - 0.5) * 0.6)
	FirstPerson.climb(cfg.Climb)
	bloom += cfg.ShotSpread
	if result then
		Impact.hit(result)
	end
	if mag == 0 then
		task.delay(0.3, Gun.reload)
	end
end

return Gun
