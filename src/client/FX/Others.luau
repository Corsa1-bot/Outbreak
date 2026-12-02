-- Other players, as this client sees them (user 2026-12-02 co-op: "can't see what players are holding gun wise or their
-- bullets shooting aswell as their gun noises from other players' POV"):
--   * a teammate holding a gun (char attr Holding, gun from Services/HeldGun) raises both arms into a hold
--   * every shot a teammate fires (remote OthersShot) plays at their gun: the gun's own fire sound in 3D at the muzzle, a
--     muzzle flash and a light, and a fast tracer to where each bullet landed
--   * this client's own held gun stays hidden (first person shows the viewmodel)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Sfx = require(script.Parent.Sfx)

local me = Players.LocalPlayer
local Others = {}

local rad = math.rad
local RIGHT_HOLD = CFrame.Angles(rad(85), 0, 0) -- the right arm straight out in front
local LEFT_HOLD = CFrame.Angles(rad(80), rad(-38), 0) -- the left arm out and in under the fore-end

local function muzzleOf(char)
	local gun = char and char:FindFirstChild("HeldGun")
	local m = gun and gun:FindFirstChild("Muzzle", true)
	return m and m.WorldPosition
end

local function tracer(from, to)
	local len = (to - from).Magnitude
	if len < 0.5 then
		return
	end
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 214, 140)
	p.Size = Vector3.new(0.05, 0.05, math.min(len, 6))
	-- a short streak flying from the muzzle to the hit
	local dir = (to - from).Unit
	p.CFrame = CFrame.lookAt(from + dir * p.Size.Z / 2, to)
	p.Parent = workspace.CurrentCamera
	local t = math.clamp(len / 600, 0.03, 0.12)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(to - dir * p.Size.Z / 2, to + dir) }):Play()
	task.delay(t, function()
		p:Destroy()
	end)
end

local function flash(at)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 190, 90)
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 0.35
	p.Position = at
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 180, 90), 12, 3
	l.Parent = p
	p.Parent = workspace.CurrentCamera
	task.delay(0.05, function()
		p:Destroy()
	end)
end

function Others.start()
	Remotes.get("OthersShot").OnClientEvent:Connect(function(data)
		if type(data) ~= "table" or data.shooter == me then
			return
		end
		local shooter = data.shooter
		local char = shooter and shooter.Character
		local from = muzzleOf(char) or data.origin
		if typeof(from) ~= "Vector3" then
			return
		end
		local cfg = Weapons[data.gun]
		Sfx.play(cfg and cfg.Fire or "PistolFire", from)
		flash(from)
		for _, to in data.ends or {} do
			if typeof(to) == "Vector3" then
				tracer(from, to)
			end
		end
	end)

	-- the hold pose for teammates with a gun, and our own held gun hidden
	RunService.PreSimulation:Connect(function()
		for _, p in Players:GetPlayers() do
			local char = p.Character
			if not char then
				continue
			end
			local gun = char:FindFirstChild("HeldGun")
			if p == me and not (RunService:IsStudio() and me:GetAttribute("DevSeeSelf")) then -- (Studio: see yourself as a teammate would)
				if gun then
					for _, d in gun:GetDescendants() do
						if d:IsA("BasePart") then
							d.LocalTransparencyModifier = 1
						end
					end
				end
				continue
			end
			if not char:GetAttribute("Holding") then
				continue
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health <= 0 then
				continue
			end
			local r = char:FindFirstChild("RightShoulder", true)
			local l = char:FindFirstChild("LeftShoulder", true)
			if r and r:IsA("Motor6D") then
				r.Transform = RIGHT_HOLD
			end
			if l and l:IsA("Motor6D") then
				l.Transform = LEFT_HOLD
			end
		end
	end)
end

return Others
