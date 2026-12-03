-- Other players, as this client sees them (user 2026-12-02 co-op: "can't see what players are holding gun wise or their
-- bullets shooting aswell as their gun noises from other players' POV"):
--   * a teammate holding a gun (char attr Holding, gun from Services/HeldGun) raises both arms into a hold
--   * every shot a teammate fires (remote OthersShot) plays at their gun: the gun's own fire sound in 3D at the muzzle, a
--     muzzle flash and a light, and a fast tracer to where each bullet landed
--   * this client's own held gun stays hidden (first person shows the viewmodel)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Sfx = require(script.Parent.Sfx)
local Quality = require(script.Parent.Quality)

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

-- Tracers and flashes are pooled and moved by one per-frame loop (perf pass 2026-12-03: a teammate's shotgun made 8
-- parts + 8 tweens a shot); a low device budget keeps fewer in the air (FX/Quality).
local MAX_TRACERS = 48
local flying = {} -- { part, from, dir, len, t0, dur }
local spareTracers, spareFlashes = {}, {}

local function tracer(from, to)
	local len = (to - from).Magnitude
	if len < 0.5 or #flying >= Quality.cap(MAX_TRACERS, 12) then
		return
	end
	local p = table.remove(spareTracers)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 214, 140)
	end
	p.Size = Vector3.new(0.05, 0.05, math.min(len, 6))
	-- a short streak flying from the muzzle to the hit
	local dir = (to - from).Unit
	p.CFrame = CFrame.lookAt(from + dir * p.Size.Z / 2, to)
	p.Parent = workspace.CurrentCamera
	table.insert(flying, { p, from, dir, len, os.clock(), math.clamp(len / 600, 0.03, 0.12) })
end

local function flash(at)
	local p = table.remove(spareFlashes)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 190, 90)
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 0.2
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 180, 90), 12, 3
		l.Parent = p
	end
	p.Position = at
	p.Parent = workspace.CurrentCamera
	task.delay(0.05, function()
		p.Parent = nil
		table.insert(spareFlashes, p)
	end)
end

RunService.RenderStepped:Connect(function()
	if #flying == 0 then
		return
	end
	local now = os.clock()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local p, from, dir, len = f[1], f[2], f[3], f[4]
		local u = (now - f[5]) / f[6]
		if u >= 1 then
			p.Parent = nil
			table.insert(spareTracers, p)
			table.remove(flying, i)
		else
			-- (as the old tween: the streak's centre runs from half a streak past the muzzle to half one short of the hit)
			local half = p.Size.Z / 2
			local at = from + dir * (half + (len - 2 * half) * u)
			p.CFrame = CFrame.lookAt(at, at + dir)
		end
	end
end)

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

	-- the hold pose for teammates with a gun, and our own held gun hidden. Perf pass 2026-12-03: the gun's parts (100-380)
	-- and the shoulder motors are looked up once per gun / character, not searched for every frame.
	local gunParts = setmetatable({}, { __mode = "k" }) -- HeldGun model -> its BaseParts
	local shoulders = setmetatable({}, { __mode = "k" }) -- character -> { right, left }
	local studio = RunService:IsStudio()
	RunService.PreSimulation:Connect(function()
		for _, p in Players:GetPlayers() do
			local char = p.Character
			if not char then
				continue
			end
			if p == me and not (studio and me:GetAttribute("DevSeeSelf")) then -- (Studio: see yourself as a teammate would)
				local gun = char:FindFirstChild("HeldGun")
				if gun then
					local parts = gunParts[gun]
					if not parts then
						parts = {}
						for _, d in gun:GetDescendants() do
							if d:IsA("BasePart") then
								table.insert(parts, d)
							end
						end
						gunParts[gun] = parts
						gun.DescendantAdded:Connect(function(d) -- (a part streamed in late)
							if d:IsA("BasePart") then
								table.insert(parts, d)
							end
						end)
					end
					for _, d in parts do
						d.LocalTransparencyModifier = 1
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
			local pair = shoulders[char]
			if not pair or not (pair[1] and pair[1].Parent and pair[2] and pair[2].Parent) then
				pair = { char:FindFirstChild("RightShoulder", true), char:FindFirstChild("LeftShoulder", true) }
				shoulders[char] = pair
			end
			local r, l = pair[1], pair[2]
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
