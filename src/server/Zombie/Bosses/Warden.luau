-- THE WARDEN (Blackwell round 20, the final boss; Sub-Level B with the vault door in view). Phases off his health (attr
-- Phase, bar Marks):
--   P1 LOCKDOWN: raises his ring of keys (the drop lines show on the floor and the ceiling track sparks), then iron gates
--     slam down to split the team: one between his prey and the nearest teammate, a second between the others (solo: one
--     behind you, shut in with him). Anyone under a gate is hurt and thrown clear. They lift after Hold s.
--   P2 ALARM (Marks[1]): a roar, the asylum alarm (workspace attr WardenAlarm: red light, klaxon on the clients) and
--     waves of the map's zombie types out of the cells every WaveEvery s. Lockdowns slow down (EveryP2).
--   P3 UNCHAINED (Marks[2]): tears his coat off (the Coat group flies, the alarm stays), fast and savage (enraged slams +
--     smashes, Unchained.Speed); every ground hit makes the lights flicker (clients, off the Slam / Smash events).
-- Clients: Boss/Warden. Events "Warden.*".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieTypes = require(ReplicatedStorage.Shared.Config.Zombies).Types

local Warden = {}

local IRON = Color3.fromRGB(58, 56, 54)
local RUST = Color3.fromRGB(96, 70, 52)
local BRASS = Color3.fromRGB(150, 118, 62)

-- his own model's removable layer (parts with attr Layer = name, welded under his body parts): torn off as loose
-- pieces, one clump per body part (the coat's back, sleeves, skirt...), flung out and left to fall, gone after 8 s
local function tearLayer(model: Model, name: string): boolean
	local root = model:FindFirstChild("HumanoidRootPart")
	local clumps = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Layer") == name then
			local key = p.Parent
			clumps[key] = clumps[key] or {}
			table.insert(clumps[key], p)
		end
	end
	if not root or next(clumps) == nil then
		return false
	end
	model:SetAttribute("Torn", name) -- (the clients' CoatOff reads it: no local copies)
	local rng = Random.new()
	task.delay(0.15, function()
		for _, parts in clumps do
			local main = parts[1]
			local clump = Instance.new("Model")
			clump.Name = name .. "Torn"
			for _, p in parts do
				for _, w in p:GetChildren() do
					if w:IsA("WeldConstraint") or w:IsA("Weld") then
						w:Destroy()
					end
				end
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, p ~= main or #parts == 1, false, false, false
				p.CollisionGroup = "Gibs"
				p.Parent = clump
				if p ~= main then
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = main, p
					w.Parent = p
				end
			end
			main.CanCollide = true
			clump.Parent = workspace
			local out = (main.Position - root.Position) * Vector3.new(1, 0, 1)
			out = out.Magnitude > 0.2 and out.Unit or -root.CFrame.LookVector
			main.AssemblyLinearVelocity = out * rng:NextNumber(12, 20) + Vector3.new(0, rng:NextNumber(12, 22), 0)
			main.AssemblyAngularVelocity = rng:NextUnitVector() * 9
			pcall(main.SetNetworkOwner, main, nil)
			task.delay(8, clump.Destroy, clump)
		end
	end)
	return true
end

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

-- a ring of keys on his left hip (the real model may carry its own "Keyring")
local function keyring(model: Model)
	if model:FindFirstChild("Keyring", true) or model:FindFirstChild("KeyRing") or model:FindFirstChild("KeyClub") then
		return -- (his own model carries its keys)
	end
	local hip = model:FindFirstChild("LowerTorso")
	if not hip then
		return
	end
	local g = Instance.new("Model")
	g.Name = "Keyring"
	local at = hip.CFrame * CFrame.new(-hip.Size.X / 2 - 0.12, -hip.Size.Y * 0.2, 0)
	local function add(name, size, cf, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = Enum.Material.SmoothPlastic
		p.Reflectance = 0.15
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		p.CollisionGroup = "Ghost"
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = hip, p
		w.Parent = p
		p.Parent = g
	end
	for i = 0, 9 do -- the ring
		local a = i / 10 * math.pi * 2
		add("KeyRing", Vector3.new(0.07, 0.07, 0.2), at * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, 0.32), BRASS)
	end
	for i = 1, 6 do -- the keys hanging off its bottom
		local a = (i - 3.5) * 0.28
		local top = at * CFrame.Angles(a, 0, 0) * CFrame.new(0, -0.34, 0)
		add("Key", Vector3.new(0.05, 0.55, 0.12), top * CFrame.new(0, -0.3, 0), i % 2 == 0 and BRASS or IRON)
		add("KeyBow", Vector3.new(0.05, 0.16, 0.2), top * CFrame.new(0, -0.02, 0), BRASS)
	end
	g.Parent = model
end

local function gateFolder(): Folder
	local f = workspace:FindFirstChild("BossProps")
	if not f then
		f = Instance.new("Folder")
		f.Name = "BossProps"
		f.Parent = workspace
	end
	return f
end

function Warden.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local L, A, U = cfg.Lockdown, cfg.Alarm, cfg.Unchained
	keyring(model)
	local self = {}
	local phase = 1
	model:SetAttribute("Phase", 1)
	local lastLock = os.clock() - L.Every + (L.First or 5)
	local lastWave = 0
	local raised = {}
	local gates = {}

	local function params(): RaycastParams
		local p = ctx.worldParams(model)
		local ignore = p.FilterDescendantsInstances
		table.insert(ignore, gateFolder())
		p.FilterDescendantsInstances = ignore
		return p
	end

	-- one gate line through `center` (floor), running along `along`: clipped to the walls each side, as tall as the room
	local function measure(center: Vector3, along: Vector3)
		local p = params()
		local floor = workspace:Raycast(center + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), p)
		if not floor then
			return nil
		end
		local base = floor.Position
		local chest = base + Vector3.new(0, 3, 0)
		local half = L.Width / 2
		local left = workspace:Raycast(chest, -along * half, p)
		local right = workspace:Raycast(chest, along * half, p)
		local a = left and (left.Position - chest).Magnitude or half
		local b = right and (right.Position - chest).Magnitude or half
		if a + b < 6 then
			return nil
		end
		local up = workspace:Raycast(base + Vector3.new(0, 1, 0), Vector3.new(0, L.Height + 6, 0), p)
		local height = math.clamp(up and up.Distance + 1 or L.Height, 6, L.Height)
		local mid = base + along * (b - a) / 2
		return { cf = CFrame.lookAt(mid, mid + along:Cross(Vector3.yAxis)), width = a + b + 0.4, height = height, along = along }
	end

	-- where the gates go: split his prey from the rest (or shut a lone player in with him)
	local function plan()
		local list = {}
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			if r and (r.Position - root.Position).Magnitude < 90 then
				table.insert(list, { p = p, pos = r.Position })
			end
		end
		table.sort(list, function(x, y)
			return (x.pos - root.Position).Magnitude < (y.pos - root.Position).Magnitude
		end)
		local lines = {}
		if #list == 0 then
			return lines
		end
		local prey = list[1].pos
		if #list == 1 then
			local dir = flat(prey - root.Position)
			dir = dir.Magnitude > 1 and dir.Unit or flat(root.CFrame.LookVector).Unit
			local g = measure(prey + dir * 7, dir:Cross(Vector3.yAxis).Unit)
			if g then
				table.insert(lines, g)
			end
			return lines
		end
		local function between(a: Vector3, b: Vector3, share: number)
			local d = flat(b - a)
			if d.Magnitude < 8 then
				return nil
			end
			return measure(a + d * share, d.Unit:Cross(Vector3.yAxis).Unit)
		end
		local first = between(prey, list[2].pos, 0.45)
		local second = #list >= 3 and between(list[2].pos, list[#list].pos, 0.5)
		for _, g in { first or false, second or false } do
			if g then
				table.insert(lines, g)
			end
		end
		return lines
	end

	local function build(g)
		local m = Instance.new("Model")
		m.Name = "WardenGate"
		local w, h = g.width, g.height
		local function add(name, size, at, color, material, collide)
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.CFrame = g.cf * at
			p.Color = color
			p.Material = material or Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, collide == true, false, size.Magnitude > 2
			p.Parent = m
			return p
		end
		-- the one box that blocks (bullets pass it: they stop on the bars)
		local block = add("Block", Vector3.new(w, h, 0.6), CFrame.new(0, h / 2, 0), IRON, nil, true)
		block.Transparency, block.CanQuery = 1, false
		local n = math.max(2, math.floor(w / L.Bar))
		for i = 0, n do
			local x = -w / 2 + 0.15 + (w - 0.3) * i / n
			add("Bar", Vector3.new(0.2, h - 0.35, 0.2), CFrame.new(x, (h - 0.35) / 2, 0), IRON:Lerp(RUST, (i % 3) * 0.25), Enum.Material.CorrodedMetal)
			add("Spike", Vector3.new(0.26, 0.4, 0.26), CFrame.new(x, 0.05, 0) * CFrame.Angles(0, math.rad(45), 0), IRON)
		end
		for _, y in { 0.9, h * 0.52, h - 1.1 } do
			add("Cross", Vector3.new(w - 0.1, 0.24, 0.12), CFrame.new(0, y, 0.14), IRON:Lerp(RUST, 0.4), Enum.Material.CorrodedMetal)
			add("Cross", Vector3.new(w - 0.1, 0.24, 0.12), CFrame.new(0, y, -0.14), IRON:Lerp(RUST, 0.4), Enum.Material.CorrodedMetal)
		end
		add("Lock", Vector3.new(0.7, 0.8, 0.5), CFrame.new(0, h * 0.52, 0.32), BRASS, Enum.Material.SmoothPlastic)
		m.WorldPivot = g.cf -- (the foot of the gate: clients drop it from above and puff dust at this point)
		m:SetAttribute("DropAt", workspace:GetServerTimeNow())
		m:SetAttribute("Drop", L.Drop)
		m.Parent = gateFolder()
		return m
	end

	local function lockdown()
		local lines = plan()
		if #lines == 0 then
			return false
		end
		ctx.face(root, root.Position + flat(lines[1].cf.Position - root.Position) + root.CFrame.LookVector * 0.01)
		ctx.act("Smash", L.WindUp + 0.6)
		local warn = {}
		for _, g in lines do
			table.insert(warn, { cf = g.cf, width = g.width, height = g.height })
		end
		ctx.fire({ kind = "Warden.LockWarn", boss = model, lines = warn, at = ctx.now() + L.WindUp })
		task.delay(L.WindUp, function()
			if hum.Health <= 0 or not root.Parent then
				return
			end
			local made = {}
			for _, g in lines do
				local m = build(g)
				table.insert(made, m)
				gates[m] = true
				-- caught under it: hurt and thrown to the side they stood on
				for _, p in Survivors.list() do
					local _, r = Survivors.standing(p)
					local off = r and g.cf:PointToObjectSpace(r.Position)
					if off and math.abs(off.Z) < 1.8 and math.abs(off.X) < g.width / 2 and off.Y > -1 and off.Y < g.height then
						Survivors.hurt(p, L.Damage * ctx.hit, r.Position, nil, "boss")
						local side = g.cf.LookVector * (off.Z >= 0 and -1 or 1)
						ctx.fire({ kind = "Warden.GatePush", boss = model, player = p, push = side * 38 + Vector3.new(0, 18, 0) })
					end
				end
			end
			ctx.fire({ kind = "Warden.Slam", boss = model, gates = made })
			task.delay(L.Hold, function()
				ctx.fire({ kind = "Warden.Lift", boss = model, gates = made })
				task.wait(0.7)
				for _, m in made do
					gates[m] = nil
					m:Destroy()
				end
			end)
		end)
		return true
	end

	-- where a wave comes from: the cell doors near him (they burst out), else a ring round him
	local function waveSpots(count: number): { CFrame }
		local spots = {}
		local floorY = root.Position.Y - ctx.standHeight
		local map = workspace:FindFirstChild("Map")
		for _, m in map and map:GetDescendants() or {} do
			if m:IsA("Model") and m.Name:match("^CellGate") then
				local cf = m:GetBoundingBox()
				if math.abs(cf.Y - floorY - 6) < 5 and (cf.Position - root.Position).Magnitude < 90 then
					local at = Vector3.new(cf.X, floorY, cf.Z) + cf.LookVector * 2.6
					table.insert(spots, CFrame.lookAt(at, at + cf.LookVector))
				end
			end
		end
		for i = #spots, 2, -1 do
			local j = math.random(1, i)
			spots[i], spots[j] = spots[j], spots[i]
		end
		while #spots > count do
			table.remove(spots)
		end
		local p = params()
		local turn = math.random() * math.pi * 2
		for i = 1, (count - #spots) * 3 do
			if #spots >= count then
				break
			end
			local a = turn + i * 2.4
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local chest = root.Position
			if not workspace:Raycast(chest, dir * 10, p) then
				local floor = workspace:Raycast(chest + dir * 10, Vector3.new(0, -12, 0), p)
				if floor and floor.Normal.Y > 0.7 then
					table.insert(spots, CFrame.lookAt(floor.Position, floor.Position - dir))
				end
			end
		end
		return spots
	end

	local function standing(): number
		local n = 0
		for z in raised do
			local zh = z.Parent and z:FindFirstChildOfClass("Humanoid")
			if zh and zh.Health > 0 then
				n += 1
			else
				raised[z] = nil
			end
		end
		return n
	end

	local function wave()
		local count = math.min(A.Count, A.MaxAlive - standing())
		if count <= 0 or not ctx.opts.summon then
			return
		end
		local kinds = {}
		for _, k in A.Kinds do
			if ZombieTypes[k] then
				table.insert(kinds, k)
			end
		end
		if #kinds == 0 then
			kinds = { "Runner" }
		end
		local spots = waveSpots(count)
		local list = {}
		for _, cf in spots do
			table.insert(list, cf.Position)
		end
		ctx.fire({ kind = "Warden.Wave", boss = model, spots = list })
		task.delay(0.5, function()
			if hum.Health <= 0 then
				return
			end
			for i, cf in spots do
				local z = ctx.opts.summon(kinds[(i - 1) % #kinds + 1], cf, { Rise = 0.05, Depth = 0 })
				if z then
					raised[z] = true
				end
			end
		end)
	end

	local function toPhase(n: number)
		phase = n
		model:SetAttribute("Phase", n)
		model:SetAttribute("PhaseName", cfg.PhaseNames[n])
		if n == 2 then
			ctx.act("Roar", A.Roar)
			workspace:SetAttribute("WardenAlarm", workspace:GetServerTimeNow())
			ctx.fire({ kind = "Warden.Alarm", boss = model })
			lastWave = os.clock() - A.WaveEvery + 1.2 -- the first wave right after the roar
		else
			ctx.act("Roar", U.Roar)
			ctx.enrage()
			local torn = tearLayer(model, "Coat") -- (first: it marks the model before the clients hear CoatOff)
			ctx.fire({ kind = "Warden.CoatOff", boss = model })
			if not torn then
				local coat = model:FindFirstChild("Coat", true)
				if coat then
					task.delay(0.4, coat.Destroy, coat) -- the clients fling their own copies of it
				end
			end
		end
		ctx.holdSlam(U.Roar + 1)
	end

	function self.pick(t: number, _player, _target, _dist): boolean
		local frac = hum.Health / hum.MaxHealth
		if phase == 1 and frac <= cfg.Marks[1] then
			toPhase(2)
			return true
		elseif phase == 2 and frac <= cfg.Marks[2] then
			toPhase(3)
			return true
		end
		if phase >= 2 and t - lastWave >= A.WaveEvery then
			lastWave = t
			wave()
		end
		local every = phase == 1 and L.Every or phase == 2 and L.EveryP2 or L.EveryP3
		if every > 0 and t - lastLock >= every and next(gates) == nil then
			lastLock = t
			if lockdown() then
				ctx.holdSlam(2.5)
				return true
			end
		end
		return false
	end

	function self.speed(): number
		return phase >= 3 and U.Speed / cfg.EnrageSpeed or 1
	end

	local function cleanup()
		if workspace:GetAttribute("WardenAlarm") then
			workspace:SetAttribute("WardenAlarm", nil)
		end
		for m in gates do
			m:Destroy()
		end
		table.clear(gates)
	end

	function self.died()
		cleanup()
		for z in raised do
			local zh = z:FindFirstChildOfClass("Humanoid")
			if zh and zh.Health > 0 then
				task.delay(0.3 + math.random() * 0.8, function()
					zh.Health = 0
				end)
			end
		end
	end
	model.Destroying:Once(cleanup)
	if workspace:GetAttribute("WardenAlarm") then
		workspace:SetAttribute("WardenAlarm", nil)
	end

	return self
end

return Warden
