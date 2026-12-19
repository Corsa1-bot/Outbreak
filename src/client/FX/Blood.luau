-- Blood on zombies: mist puffs, droplets that splat where they land, wounds stuck to the hit
-- part, and a pumping spray when a limb is severed. Driven by the Gore remote (all clients).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Surface = require(game:GetService("ReplicatedStorage").Shared.Modules.Surface)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)
local BloodGibs = require(script.Parent.BloodGibs)
local ZombieFlinch = require(script.Parent.Parent.World.ZombieFlinch)

local Blood = {}

local RED = Color3.fromRGB(112, 6, 6)
local DARK = Color3.fromRGB(62, 2, 2)
local MAX_DROPS = 110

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

local GOUT = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(140, 8, 6), DARK),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.4, 1.5), NumberSequenceKeypoint.new(1, 2.1) }),
	Transparency = NumberSequence.new(0.05, 1),
	Lifetime = NumberRange.new(0.35, 0.75),
	Speed = NumberRange.new(7, 17),
	SpreadAngle = Vector2.new(24, 24),
	Drag = 4,
	Acceleration = Vector3.new(0, -28, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-90, 90),
})
local CHUNK = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(90, 8, 8), Color3.fromRGB(40, 0, 0)),
	Size = NumberSequence.new(0.34, 0.16),
	Transparency = NumberSequence.new(0, 0.4),
	Lifetime = NumberRange.new(0.6, 1),
	Speed = NumberRange.new(10, 20),
	SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(0, -70, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300),
})

local drops = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.CollisionGroup = "Shot" -- like the bullets: not the walls mesh (its hull fills the window openings), fences, glass

function Blood.mist(pos, normal, scale)
	Fx.burst(MIST, pos, normal, math.floor(8 * (scale or 1)))
end

-- filled in below (needs the cast): does the surface carry on at this point?
local under

-- A stain with a few flecks round it; shrunk / left out where the surface ends, so nothing hangs over an edge.
function Blood.splat(pos, normal, size, stick)
	local cf = Fx.facing(pos, normal)
	local function at(x, z)
		return pos + cf:VectorToWorldSpace(Vector3.new(x, 0, z))
	end
	local r = size * 0.45
	for _, q in { { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } } do
		if not under(at(q[1], q[2]), normal) then
			size *= 0.45
			break
		end
	end
	Fx.disc(pos, normal, size, DARK, 20, stick)
	for i = 1, if Quality.low() then 1 else math.random(1, 3) do -- (one fleck on a low device budget)
		local spot = at((math.random() - 0.5) * size * 1.5, (math.random() - 0.5) * size * 1.5)
		if under(spot, normal) then
			Fx.disc(spot + normal * 0.004 * i, normal, size * (0.2 + math.random() * 0.35), DARK, 20, stick)
		end
	end
end

-- droplet parts are pooled (perf pass 2026-12-03: a burst of fire made and destroyed ~15 parts a second), and fewer fly
-- at once on a low device budget (FX/Quality)
local spare = {}

local function drop(pos, vel)
	if #drops >= Quality.cap(MAX_DROPS, 30) then
		return
	end
	local p = table.remove(spare)
	if not p then
		p = Instance.new("Part")
		p.Shape = Enum.PartType.Block
		p.Color = RED
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	end
	p.Size = Vector3.one * (0.08 + math.random() * 0.12)
	p.CFrame = CFrame.new(pos)
	p.Parent = Fx.folder
	table.insert(drops, { part = p, pos = pos, from = pos, vel = vel, age = 0, skip = #drops % 2 == 0 })
end

local function release(p)
	p.Parent = nil
	if #spare < MAX_DROPS then
		table.insert(spare, p)
	else
		p:Destroy()
	end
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

-- A limb coming off pops a handful of bright cubes that tumble, bounce and shrink away (user 2026-12-16: "blocky", "party
-- look"). 12 a limb at most, gone in ~1.2 s, moved below (no physics); at most MAX_CUBES fly at once.
local PARTY = { Color3.fromRGB(196, 36, 30), Color3.fromRGB(226, 62, 46), Color3.fromRGB(150, 22, 20), Color3.fromRGB(240, 226, 196) }
local MAX_CUBES = 60
local cubes = {}

local function party(pos, normal)
	for i = 1, math.min(Quality.low() and 5 or 12, MAX_CUBES - #cubes) do
		local p = Instance.new("Part")
		p.Size = Vector3.one * (0.09 + math.random() * 0.12) -- (was 0.14 + 0.2: user 2026-12-16 "slightly smaller")
		p.Color = PARTY[i % #PARTY + 1]
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.CFrame = CFrame.new(pos)
		p.Parent = Fx.folder
		table.insert(cubes, {
			part = p, size = p.Size, age = 0, life = 0.9 + math.random() * 0.5, pos = pos,
			vel = normal * (5 + math.random() * 7) + Vector3.new(math.random() - 0.5, 0.5 + math.random() * 0.7, math.random() - 0.5) * 13,
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 24,
		})
	end
end

-- invisible parts (player walls, fog volumes, spawn boxes) found by earlier casts; blood never sticks to them
local invisible = {}

local function build()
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

-- the filter is rebuilt at most twice a second (perf pass 2026-12-03: it was rebuilt and re-set every frame a drop
-- flew); invisible parts found between rebuilds are already added to it by cast()
local builtAt = -1
local function refilter()
	local now = os.clock()
	if now - builtAt > 0.5 then
		builtAt = now
		params.FilterDescendantsInstances = build()
	end
end

-- raycast that passes through invisible parts
local function cast(origin, dir)
	for _ = 1, 4 do
		local hit = workspace:Raycast(origin, dir, params)
		if not hit or Surface.marks(hit.Instance) then
			return hit
		elseif hit.Instance.Transparency < 0.95 then
			return nil -- a prop whose collision isn't its shape: blood there would hang in the air
		end
		invisible[hit.Instance] = true
		params:AddToFilter(hit.Instance)
	end
	return nil
end

function under(pos, normal)
	return cast(pos + normal * 0.25, normal * -0.4) ~= nil
end

local function stepCubes(dt: number)
	for i = #cubes, 1, -1 do
		local c = cubes[i]
		c.age += dt
		if c.age >= c.life then
			c.part:Destroy()
			table.remove(cubes, i)
			continue
		end
		if not c.floor then
			local hit = cast(c.pos, Vector3.new(0, -12, 0))
			c.floor = hit and hit.Position.Y or c.pos.Y - 12
		end
		c.vel += Vector3.new(0, -46 * dt, 0)
		c.pos += c.vel * dt
		if c.pos.Y < c.floor + c.size.Y / 2 and c.vel.Y < 0 then
			c.pos = Vector3.new(c.pos.X, c.floor + c.size.Y / 2, c.pos.Z)
			c.vel = Vector3.new(c.vel.X * 0.5, -c.vel.Y * 0.4, c.vel.Z * 0.5)
		end
		c.part.Size = c.size * math.clamp((c.life - c.age) / 0.3, 0.05, 1)
		c.part.CFrame = CFrame.new(c.pos) * CFrame.Angles(c.spin.X * c.age, c.spin.Y * c.age, c.spin.Z * c.age)
	end
end

RunService.Heartbeat:Connect(function(dt)
	if #cubes > 0 then
		refilter()
		stepCubes(dt)
	end
	if #drops == 0 then
		return
	end
	refilter()
	local gravity = Vector3.new(0, -workspace.Gravity * 0.6, 0)
	-- (perf pass 2026-12-03: the drops were the top script cost in a fight, one raycast each per frame; now each drop
	-- casts every other frame, over the whole way it came since its last cast, so it lands at most a frame late)
	for i = #drops, 1, -1 do
		local d = drops[i]
		d.age += dt
		d.vel += gravity * dt
		local to = d.pos + d.vel * dt
		local hit = nil
		d.skip = not d.skip
		if not d.skip or d.age > 2 then
			hit = cast(d.from, to - d.from)
			d.from = to
		end
		if hit or d.age > 2 then
			if hit then
				Blood.splat(hit.Position, hit.Normal, 0.3 + math.random() * 0.5, hit.Instance)
			end
			release(d.part)
			table.remove(drops, i)
		else
			d.pos = to
			d.part.CFrame = CFrame.new(to)
		end
	end
end)

-- A bullet/knife landing on a zombie (local, instant): flesh sound, mist, exit spray along the
-- shot, a splat on whatever is behind the zombie and a drip on the floor below.
function Blood.hit(pos, normal, dir, scale)
	scale = scale or 1
	Sfx.play(math.random() < 0.5 and "FleshHit" or "FleshHit2", pos)
	Blood.mist(pos, normal, 1.3 * scale)
	if scale > 2 then
		-- the boss: a thick gout back at the shooter, strings of blood and chunks
		Fx.burst(GOUT, pos, normal, 14)
		Fx.burst(CHUNK, pos, (normal + Vector3.yAxis * 0.5).Unit, 5)
		for _ = 1, 7 do
			drop(pos, normal * (5 + math.random() * 8) + Vector3.new(math.random() - 0.5, math.random() * 1.2, math.random() - 0.5) * 9)
		end
	end
	refilter()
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
	refilter()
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
	if typeof(pos) ~= "Vector3" then
		return
	end
	local normal = typeof(info.normal) == "Vector3" and info.normal.Magnitude > 0 and info.normal.Unit or Vector3.yAxis
	-- the hit joint kicks (World/ZombieFlinch); the shooter's own client did it the frame it fired (Combat/Gun)
	if type(info.flinch) == "number" and info.by ~= Players.LocalPlayer.UserId and typeof(info.zombie) == "Instance" then
		ZombieFlinch.hit(info.zombie, info.part, -normal, info.flinch)
	end
	if not Settings.get("Blood") then
		return
	end
	-- progress = limb damage so far (0..1); wounded limbs bleed more
	local amount = info.severed and 2 or 0.6 + math.clamp(tonumber(info.progress) or 0.5, 0, 1)
	local part, stick = info.part, info.part
	if not info.severed and typeof(info.zombie) == "Instance" then
		-- the hit is on a hit box: find the body you see
		local at, n, seen = Surface.body(info.zombie, pos, -normal)
		stick = seen
		pos, normal = at or pos, n or normal
	end
	Blood.mist(pos, normal, amount)
	for _ = 1, math.floor(amount * 6) do
		local scatter = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 8
		drop(pos, normal * (4 + math.random() * 6) + scatter)
	end
	if typeof(stick) == "Instance" and stick:IsA("BasePart") and stick.Transparency < 0.5 then
		-- the wound mark, bigger as the limb gets chewed up (info.wound; was a server-welded part, Zombie/Gore)
		local w = math.clamp(tonumber(info.wound) or 0.3, 0, 1)
		Fx.disc(pos, normal, 0.22 + 0.25 * w + math.random() * 0.12, if math.random() < 0.5 then Color3.fromRGB(72, 10, 9) else Color3.fromRGB(46, 5, 5), 45, stick)
	end
	if typeof(part) == "Instance" and part:IsA("BasePart") then
		if info.severed then
			spray(part, pos, normal)
			party(pos, normal)
			Blood.crunch(pos, normal)
		end
	end
end)

-- A limb taken off (Zombie/Gore.sever, reliable ZombieFX): the flying piece is drawn here (FX/BloodGibs) whatever the
-- Blood setting (it always flew); the spray, cubes and crack only with Blood on.
Net.on("ZombieFX", function(info)
	if type(info) ~= "table" or info.kind ~= "Sever" then
		return
	end
	BloodGibs.fly(info)
	local pos = info.pos
	local part = info.part
	if typeof(pos) ~= "Vector3" or not Settings.get("Blood") then
		return
	end
	local normal = typeof(info.normal) == "Vector3" and info.normal.Magnitude > 0 and info.normal.Unit or Vector3.yAxis
	Blood.mist(pos, normal, 2)
	for _ = 1, 12 do
		local scatter = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 8
		drop(pos, normal * (4 + math.random() * 6) + scatter)
	end
	if typeof(part) == "Instance" and part:IsA("BasePart") then
		spray(part, pos, normal)
	end
	party(pos, normal)
	Blood.crunch(pos, normal)
end)

return Blood
