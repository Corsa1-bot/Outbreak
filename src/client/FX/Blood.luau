-- Blood on zombies: mist puffs, droplets that splat where they land, wounds stuck to the hit
-- part, and a pumping spray when a limb is severed. Driven by the Gore remote (all clients).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)

local Blood = {}

local RED = Color3.fromRGB(112, 6, 6)
local DARK = Color3.fromRGB(62, 2, 2)
local MAX_DROPS = 60

local MIST = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(124, 8, 8)),
	Size = NumberSequence.new(0.25, 1.1),
	Transparency = NumberSequence.new(0.15, 1),
	Lifetime = NumberRange.new(0.25, 0.5),
	Speed = NumberRange.new(3, 9),
	SpreadAngle = Vector2.new(30, 30),
	Drag = 6,
	Acceleration = Vector3.new(0, -10, 0),
	Rotation = NumberRange.new(0, 360),
})
local SPRAY = Fx.emitter({
	Color = ColorSequence.new(RED),
	Size = NumberSequence.new(0.14, 0.35),
	Transparency = NumberSequence.new(0.05, 1),
	Lifetime = NumberRange.new(0.4, 0.7),
	Speed = NumberRange.new(6, 12),
	SpreadAngle = Vector2.new(12, 12),
	Acceleration = Vector3.new(0, -30, 0),
	Drag = 1,
	Rate = 90,
})

local EXIT = Fx.emitter({
	Color = ColorSequence.new(RED),
	Size = NumberSequence.new(0.1, 0.45),
	Transparency = NumberSequence.new(0.05, 1),
	Lifetime = NumberRange.new(0.15, 0.35),
	Speed = NumberRange.new(14, 26),
	SpreadAngle = Vector2.new(18, 18),
	Acceleration = Vector3.new(0, -40, 0),
	Drag = 3,
})

local drops = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

function Blood.mist(pos, normal, scale)
	Fx.burst(MIST, pos, normal, math.floor(8 * (scale or 1)))
end

function Blood.splat(pos, normal, size, stick)
	local cf = Fx.facing(pos, normal)
	Fx.disc(pos, normal, size, DARK, 20, stick)
	for i = 1, math.random(1, 3) do
		local off = cf:VectorToWorldSpace(Vector3.new((math.random() - 0.5) * size * 1.5, 0, (math.random() - 0.5) * size * 1.5))
		Fx.disc(pos + off + normal * 0.004 * i, normal, size * (0.2 + math.random() * 0.35), DARK, 20, stick)
	end
end

local function drop(pos, vel)
	if #drops >= MAX_DROPS then
		return
	end
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * (0.08 + math.random() * 0.12)
	p.Color = RED
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.CFrame = CFrame.new(pos)
	p.Parent = Fx.folder
	table.insert(drops, { part = p, pos = pos, vel = vel, age = 0 })
end

local function spray(part, pos, normal)
	local att = Instance.new("Attachment")
	att.Parent = part
	att.WorldCFrame = Fx.facing(pos, normal)
	local e = SPRAY:Clone()
	e.Enabled = true
	e.Parent = att
	task.delay(1.2, function()
		e.Enabled = false
	end)
	task.delay(2.2, att.Destroy, att)
	for i = 1, 6 do
		task.delay(i * 0.13, function()
			if att.Parent then
				drop(att.WorldPosition, att.WorldCFrame.UpVector * (6 + math.random() * 4))
			end
		end)
	end
end

-- invisible parts (player walls, fog volumes, spawn boxes) found by earlier casts; blood never sticks to them
local invisible = {}

local function filter()
	-- planks stay in: blood can land on barricades
	local list = { Fx.folder, workspace.CurrentCamera, workspace:FindFirstChild("Zombies") }
	for _, plr in Players:GetPlayers() do
		table.insert(list, plr.Character)
	end
	for part in invisible do
		if part.Parent then
			table.insert(list, part)
		else
			invisible[part] = nil
		end
	end
	return list
end

-- raycast that passes through invisible parts
local function cast(origin, dir)
	for _ = 1, 4 do
		local hit = workspace:Raycast(origin, dir, params)
		if not hit or hit.Instance.Transparency < 0.95 then
			return hit
		end
		invisible[hit.Instance] = true
		params:AddToFilter(hit.Instance)
	end
	return nil
end

RunService.Heartbeat:Connect(function(dt)
	if #drops == 0 then
		return
	end
	params.FilterDescendantsInstances = filter()
	local gravity = Vector3.new(0, -workspace.Gravity * 0.6, 0)
	for i = #drops, 1, -1 do
		local d = drops[i]
		d.age += dt
		d.vel += gravity * dt
		local step = d.vel * dt
		local hit = cast(d.pos, step)
		if hit or d.age > 2 then
			if hit then
				Blood.splat(hit.Position, hit.Normal, 0.3 + math.random() * 0.5, hit.Instance)
			end
			d.part:Destroy()
			table.remove(drops, i)
		else
			d.pos += step
			d.part.CFrame = CFrame.new(d.pos)
		end
	end
end)

-- A bullet/knife landing on a zombie (local, instant): flesh sound, mist, exit spray along the
-- shot, a splat on whatever is behind the zombie and a drip on the floor below.
function Blood.hit(pos, normal, dir, scale)
	scale = scale or 1
	Sfx.play(math.random() < 0.5 and "FleshHit" or "FleshHit2", pos)
	Blood.mist(pos, normal, 1.3 * scale)
	params.FilterDescendantsInstances = filter()
	if dir then
		Fx.burst(EXIT, pos, dir, math.floor(8 * scale))
		local behind = cast(pos + dir * 0.3, dir * 10)
		if behind then
			Blood.splat(behind.Position, behind.Normal, (0.5 + math.random() * 0.6) * scale, behind.Instance)
		end
	end
	if math.random() < 0.6 then
		local floor = cast(pos, Vector3.new(0, -8, 0))
		if floor then
			Blood.splat(floor.Position, floor.Normal, 0.25 + math.random() * 0.35, floor.Instance)
		end
	end
	for _ = 1, 3 do
		local v = (dir or normal) * (3 + math.random() * 4) + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 5
		drop(pos, v)
	end
end

-- Sever or headshot: heavier spray, a big pool below and a bone crack.
function Blood.crunch(pos, normal)
	Sfx.play("BoneCrack", pos)
	Blood.mist(pos, normal, 2.5)
	params.FilterDescendantsInstances = filter()
	local floor = cast(pos, Vector3.new(0, -10, 0))
	if floor then
		Blood.splat(floor.Position, floor.Normal, 0.9 + math.random() * 0.6, floor.Instance)
	end
end

Net.on("HitConfirm", function(info)
	if type(info) == "table" and info.kind == "head" and typeof(info.pos) == "Vector3" and Settings.get("Blood") then
		Blood.crunch(info.pos, Vector3.yAxis)
	end
end)

Net.on("Gore", function(info)
	local pos = info.pos
	if typeof(pos) ~= "Vector3" or not Settings.get("Blood") then
		return
	end
	local normal = typeof(info.normal) == "Vector3" and info.normal.Magnitude > 0 and info.normal.Unit or Vector3.yAxis
	-- progress = limb damage so far (0..1); wounded limbs bleed more
	local amount = info.severed and 2 or 0.6 + math.clamp(tonumber(info.progress) or 0.5, 0, 1)
	Blood.mist(pos, normal, amount)
	for _ = 1, math.floor(amount * 6) do
		local scatter = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 8
		drop(pos, normal * (4 + math.random() * 6) + scatter)
	end
	local part = info.part
	if typeof(part) == "Instance" and part:IsA("BasePart") then
		Fx.disc(pos, normal, 0.22 + math.random() * 0.15, Color3.fromRGB(70, 0, 0), 30, part)
		if info.severed then
			spray(part, pos, normal)
			Blood.crunch(pos, normal)
		end
	end
end)

return Blood
