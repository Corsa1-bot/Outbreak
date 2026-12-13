-- THE WARDEN (Blackwell round 20, the final boss; Sub-Level B with the vault door in view). Phases off his health (attr
-- Phase, bar Marks); every number is Config/BossBlackwell K.Warden (dodge maths there). Redesigned 2026-12-13 (user:
-- "lets change wardens ability i dont like it and it doesnt work well": the Alarm waves + the Unchained speed-up went).
--   P1 LOCKDOWN: raises his ring of keys (the drop lines show on the floor and the ceiling track sparks), then iron gates
--     slam down to split the team: one between his prey and the nearest teammate, a second between the others (solo: one
--     behind you, shut in with him). Anyone under a gate is hurt and thrown clear. They lift after Hold s.
--   P2 CHAIN HOOK (Marks[1]): he takes the key ring off his hip and whirls it overhead on its chain (a line on the floor
--     toward you follows his aim, then locks), hurls it down the line: it hooks the first player it meets, yanks them to
--     him and he clubs them. Sidestep the line, or SHOOT THE CHAIN while it is out (a Shootable, Snap.Hits hits): it
--     snaps, frees whoever it held and he staggers (an opening: he takes Brittle x damage). One hooked at a time.
--   P3 SHOCKWAVE (Marks[2]): the coat tears off (the phase beat), then he raises the giant key club (it glows), three
--     lines draw out on the floor in a fan toward you, and he slams it down: a crack runs out along each line (a
--     travelling hit). Jump it as it passes, or stand between the lines (only wide enough past ~15 studs).
-- Gates thin out after P1 (EveryP2, none in P3), the hook carries on in P3 (EveryP3) between the slams.
-- Clients: Boss/Warden. Events "Warden.*". Studio hook: workspace attr DevWarden = "hook" | "quake" | "lock" | "p2" |
-- "p3" makes his next turn that (_G.WardenLog = numbers).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local Shootables = require(script.Parent.Parent.Parent.Services.Shootables)
local Brain = require(script.Parent.Parent.Brain)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)

local Warden = {}

local IRON = Color3.fromRGB(58, 56, 54)
local RUST = Color3.fromRGB(96, 70, 52)
local BRASS = Color3.fromRGB(150, 118, 62)
local STUDIO = RunService:IsStudio()

local function log(...)
	if STUDIO then
		_G.WardenLog = _G.WardenLog or {}
		local line = string.format(...)
		table.insert(_G.WardenLog, string.format("%.2f ", os.clock()) .. line)
		print("[Warden] " .. line)
	end
end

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
local function flatUnit(v: Vector3): Vector3?
	v = flat(v)
	return v.Magnitude > 0.1 and v.Unit or nil
end

-- a ring of keys on his left hip for the stand-in (the real model carries its own KeyRing group)
local function keyring(model: Model)
	if model:FindFirstChild("Keyring", true) or model:FindFirstChild("KeyRing") or model:FindFirstChild("KeyClub") then
		return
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

-- dazed / slowed and taking more damage for a moment (Boss/Concussion on the client)
local function stagger(p: Player, S)
	p:SetAttribute("StunPower", 0.6)
	p:SetAttribute("StunTint", nil)
	p:SetAttribute("StunnedMult", S.DamageMult)
	p:SetAttribute("StunnedSlow", S.Slow)
	p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + S.Time)
end

function Warden.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local L, H, Q = cfg.Lockdown, cfg.Hook, cfg.Quake
	keyring(model)
	local self = {}
	local phase = 1
	model:SetAttribute("Phase", 1)
	local lastLock = os.clock() - L.Every + (L.First or 5)
	local lastHook, lastQuake = 0, 0
	local gates = {}
	local chain: Model? = nil -- the shootable chain while the hook is out

	local function alive(): boolean
		return hum.Health > 0 and root.Parent ~= nil and model.Parent ~= nil
	end

	local function params(): RaycastParams
		local p = ctx.worldParams(model)
		local ignore = p.FilterDescendantsInstances
		table.insert(ignore, gateFolder())
		p.FilterDescendantsInstances = ignore
		return p
	end

	-- ============================================================ LOCKDOWN (phase 1)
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
			if not alive() then
				return
			end
			local made = {}
			for _, g in lines do
				local m = build(g)
				table.insert(made, m)
				gates[m] = g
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

	-- how far a line from `from` along flat `dir` runs before a wall (rays at y over the floor) or a standing gate
	local function lineLength(from: Vector3, floor: number, dir: Vector3, max: number, heights: { number }): number
		local p = params()
		local best = max
		for _, y in heights do
			local o = Vector3.new(from.X, floor + y, from.Z)
			local hit = workspace:Raycast(o, dir * max, p)
			if hit then
				best = math.min(best, hit.Distance - 0.6)
			end
		end
		for m, g in gates do
			if m.Parent then
				local o = g.cf:PointToObjectSpace(Vector3.new(from.X, g.cf.Y, from.Z))
				local d = g.cf:VectorToObjectSpace(dir)
				if math.abs(d.Z) > 1e-3 then
					local s = -o.Z / d.Z
					if s > 0 and s < best and math.abs(o.X + d.X * s) < g.width / 2 then
						best = s - 0.8 -- (the bars stop it)
					end
				end
			end
		end
		return math.max(best, 1)
	end

	-- ============================================================ CHAIN HOOK (phase 2, and between slams in 3)
	-- the chain's hit box (a Shootable: any bullet, blade or blast on it takes one of Snap.Hits): from his fist to the ring
	-- plus a margin past it (a shot lands on what the shooter saw a ping ago, the ring has moved on since)
	local snapped: (Player | boolean)? = nil
	local function makeChain(): Model
		local m = Instance.new("Model")
		m.Name = "WardenChain"
		local p = Instance.new("Part")
		p.Name = "Chain"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, true, false
		p.Transparency = 1
		p.Size = Vector3.new(H.Snap.Thick, H.Snap.Thick, 1)
		p.CollisionGroup = "Ghost" -- (only player shots see it: they cast in "Shot", which hits Ghost; map rays don't)
		p.CFrame = root.CFrame
		p.Parent = m
		m.PrimaryPart = p
		m:SetAttribute("Health", H.Snap.Hits)
		m:SetAttribute("MaxHealth", H.Snap.Hits)
		m:SetAttribute("MaxHit", 1 / H.Snap.Hits) -- (every hit counts one, whatever the gun)
		m:SetAttribute("Armed", true)
		CollectionService:AddTag(m, "Shootable")
		snapped = nil
		Shootables.onBroken(m, function(_, player)
			snapped = player or true
		end)
		m.Parent = gateFolder()
		return m
	end
	local function setChain(from: Vector3, to: Vector3)
		local part = chain and chain.PrimaryPart
		if not part then
			return
		end
		local d = to - from
		if d.Magnitude < 0.5 then
			return
		end
		local len = d.Magnitude + H.Snap.Margin
		part.Size = Vector3.new(H.Snap.Thick, H.Snap.Thick, len)
		part.CFrame = CFrame.lookAt(from + d.Unit * len / 2, from + d.Unit * len)
	end
	local function dropChain()
		if chain then
			chain:Destroy()
			chain = nil
		end
	end
	local function fist(): Vector3
		local h = model:FindFirstChild("LeftHand")
		return h and h.Position or root.Position + Vector3.new(0, 3, 0)
	end

	-- the chain parted (shot): it lets go, he staggers back with the snapped end: an opening (Brittle x damage)
	local function snap(at: Vector3, freed: Player?)
		local S = H.Snap
		local hitAt = chain and chain:GetAttribute("HitAt")
		dropChain()
		log("hook SNAPPED (%s)%s", typeof(snapped) == "Instance" and snapped.Name or "?", freed and (" freeing " .. freed.Name) or "")
		ctx.fire({ kind = "Warden.Snap", boss = model, pos = typeof(hitAt) == "Vector3" and hitAt or at, ring = at, freed = freed })
		ctx.play(model, "Stun")
		local now = workspace:GetServerTimeNow()
		model:SetAttribute("Brittle", math.max((model:GetAttribute("BrittleUntil") or 0) > now and (model:GetAttribute("Brittle") or 1) or 1, S.Brittle))
		model:SetAttribute("BrittleUntil", math.max(model:GetAttribute("BrittleUntil") or 0, now + S.Opening))
		task.wait(S.Stagger)
	end

	-- hooked: he braces (Catch), yanks them in (Yank: their own client reels its body to `to`), they land dazed in
	-- front of him and the club comes down (BossPose.HaulHit)
	local function haul(p: Player, r: BasePart, dir: Vector3)
		ctx.play(model, "Haul")
		local floor = root.Position.Y - ctx.standHeight
		local to = Vector3.new(root.Position.X, floor, root.Position.Z) + dir * H.Stop
		local t0 = os.clock()
		ctx.fire({ kind = "Warden.Hooked", boss = model, player = p, at = ctx.now(), catch = H.Catch, yank = H.Yank, to = to, dir = dir })
		Survivors.hurt(p, H.Damage * ctx.hit, r.Position, nil, "boss")
		log("hook HIT %s at %.1f studs", p.Name, flat(r.Position - root.Position).Magnitude)
		while os.clock() - t0 < H.Catch + H.Yank do
			if not alive() then
				dropChain()
				return
			end
			local _, pr = Survivors.standing(p)
			if snapped then
				snap(pr and pr.Position or to, p)
				return
			elseif not pr then -- (downed / gone mid-yank: he lets the chain go)
				dropChain()
				ctx.play(model, "Recall")
				ctx.fire({ kind = "Warden.Recall", boss = model, from = fist() + dir * 4, floor = floor, time = H.Recall, at = ctx.now() })
				task.wait(Pose.Length.Recall)
				return
			end
			setChain(fist(), pr.Position)
			RunService.Heartbeat:Wait()
		end
		dropChain()
		local _, pr = Survivors.standing(p)
		if pr then
			stagger(p, H.Stun) -- (dazed where he dropped them: no stepping clear of the swing)
			log("hook YANK arrived %.1f studs from the stop", flat(pr.Position - to).Magnitude)
		end
		task.wait(math.max(0, Pose.HaulHit - (os.clock() - t0)))
		if not alive() then
			return
		end
		-- the club: whoever is in front of him in reach (the one he reeled in, anyone who came to help)
		local fwd = flat(root.CFrame.LookVector).Unit
		local impact = Vector3.new(root.Position.X, floor, root.Position.Z) + fwd * H.Stop
		for _, q in Survivors.list() do
			local _, qr = Survivors.standing(q)
			local off = qr and flat(qr.Position - root.Position)
			if off and off.Magnitude <= H.Reach and (off.Magnitude < 3 or fwd:Dot(off.Unit) > 0.3) and math.abs(qr.Position.Y - floor) < 9 then
				Survivors.hurt(q, H.Smash * ctx.hit, impact, nil, "boss")
				log("hook SMASH %s", q.Name)
			end
		end
		ctx.fire({ kind = "Smash", boss = model, pos = impact, power = 1 })
		task.wait(Pose.Length.Haul - Pose.HaulHit)
	end

	local function hook(target: BasePart)
		ctx.move.stop()
		ctx.face(root, target.Position)
		local dir = flatUnit(target.Position - root.Position) or flatUnit(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local floor = root.Position.Y - ctx.standHeight
		ctx.play(model, "Hook")
		local feet = Vector3.new(root.Position.X, floor, root.Position.Z)
		ctx.fire({ kind = "Warden.HookWarn", boss = model, from = feet, dir = dir, time = H.WindUp, commit = H.Commit,
			length = lineLength(feet, floor, dir, H.Range, { H.Height }), width = H.Width })
		local start = os.clock()
		while os.clock() - start < H.WindUp and alive() do
			if os.clock() - start < H.WindUp * H.Commit and target.Parent then
				ctx.face(root, target.Position)
				dir = flatUnit(root.CFrame.LookVector) or dir
			end
			RunService.Heartbeat:Wait()
		end
		if not alive() then
			return
		end
		-- let go where the whirl has the ring (shared path), unless that is through a wall
		local off = Pose.hookRing(H.WindUp) or Vector3.new(0, -2, 0)
		local from = fist() + root.CFrame:VectorToWorldSpace(off)
		if workspace:Raycast(root.Position, from - root.Position, params()) then
			from = root.Position + dir * 2 + Vector3.new(0, 4, 0)
		end
		local len = lineLength(Vector3.new(from.X, floor, from.Z), floor, dir, H.Range, { H.Height, 1.2 })
		local e = { from = from, dir = dir, speed = H.Speed, floor = floor, height = H.Height }
		local time = len / H.Speed
		chain = makeChain()
		ctx.fire({ kind = "Warden.Hook", boss = model, from = from, dir = dir, speed = H.Speed, floor = floor, height = H.Height,
			time = time, at = ctx.now() })
		log("hook THROWN length %.1f flight %.2f s", len, time)
		-- the flight: the first player the ring meets is hooked (the server tests the path the clients draw)
		local t0 = os.clock()
		local head = from
		while alive() do
			local t = math.min(os.clock() - t0, time)
			head = Pose.hookAt(e, t)
			setChain(fist(), head)
			if snapped then
				snap(head, nil)
				return
			end
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				local o = r and r.Position - head
				if o and math.abs(o.Y) < 3.5 then
					local along = o:Dot(dir)
					local lateral = flat(o - dir * along).Magnitude
					if math.abs(along) < 2 and lateral < H.Width / 2 + 1 then
						haul(p, r, dir)
						return
					end
				end
			end
			if t >= time then
				break
			end
			RunService.Heartbeat:Wait()
		end
		dropChain()
		if not alive() then
			return
		end
		-- missed: it clatters down at the end of the line and he drags it back in
		log("hook MISSED")
		ctx.play(model, "Recall")
		ctx.fire({ kind = "Warden.Recall", boss = model, from = head, floor = floor, time = H.Recall, at = ctx.now() })
		task.wait(Pose.Length.Recall)
	end

	-- ============================================================ SHOCKWAVE (phase 3)
	local function quake(target: BasePart)
		ctx.move.stop()
		ctx.face(root, target.Position)
		local dir = flatUnit(target.Position - root.Position) or flatUnit(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local floor = root.Position.Y - ctx.standHeight
		ctx.play(model, "Quake")
		ctx.fire({ kind = "Warden.QuakeWarn", boss = model, time = Q.WindUp, commit = Q.Commit, fan = Q.Fan, lines = Q.Lines,
			reach = Q.Reach, length = Q.Length, width = Q.Width, floor = floor })
		local start = os.clock()
		while os.clock() - start < Q.WindUp and alive() do
			if os.clock() - start < Q.WindUp * Q.Commit and target.Parent then
				ctx.face(root, target.Position)
				dir = flatUnit(root.CFrame.LookVector) or dir
			end
			RunService.Heartbeat:Wait()
		end
		if not alive() then
			return
		end
		local origin = Vector3.new(root.Position.X, floor, root.Position.Z) + dir * Q.Reach
		if workspace:Raycast(Vector3.new(root.Position.X, floor + 1.5, root.Position.Z), origin - Vector3.new(root.Position.X, floor, root.Position.Z), params()) then
			origin = Vector3.new(root.Position.X, floor, root.Position.Z) + dir * 2
		end
		local lines = {}
		for i = 1, Q.Lines do
			local a = math.rad((i - (Q.Lines + 1) / 2) * Q.Fan)
			local d = CFrame.Angles(0, a, 0) * dir
			table.insert(lines, { dir = d, length = lineLength(origin - d * 0.5, floor, d, Q.Length, { 0.8, 2.5 }) })
		end
		log("quake SLAM at %s, lines %s", tostring(origin), table.concat((function()
			local t = {}
			for _, l in lines do
				table.insert(t, string.format("%.0f", l.length))
			end
			return t
		end)(), "/"))
		ctx.fire({ kind = "Warden.Quake", boss = model, origin = origin, lines = lines, speed = Q.Speed, width = Q.Width,
			band = Q.Band, floor = floor, at = ctx.now() })
		-- the club itself
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			if r and flat(r.Position - origin).Magnitude < Q.Crush and r.Position.Y - floor < 6 then
				Survivors.hurt(p, Q.Damage * ctx.hit, origin, nil, "boss")
			end
		end
		-- the cracks running out: each line's front judges a player once, from the moment it reaches them (Band thick,
		-- Width wide + their 1 stud): feet over Clear within Grace s (a jump; Grace = the ping their position arrives
		-- late by) = it passes under, else Damage + thrown up
		task.spawn(function()
			local checked = {}
			local longest = 0
			for _, l in lines do
				longest = math.max(longest, l.length)
			end
			local t0 = os.clock()
			while true do
				local front = (os.clock() - t0) * Q.Speed
				for _, p in Survivors.list() do
					local hm, r = Survivors.standing(p)
					checked[p] = checked[p] or {}
					if r then
						local feet = r.Position.Y - (hm.HipHeight + r.Size.Y / 2) - floor
						local o = flat(r.Position - origin)
						for i, l in lines do
							local along = o:Dot(l.dir)
							local lateral = (o - l.dir * along).Magnitude
							if not checked[p][i] and along > 0 and along < l.length + 1 and lateral < Q.Width / 2 + 1
								and along - front < Q.Band / 2 and front - along < Q.Band / 2 then
								checked[p][i] = os.clock() -- (judged below, now or within Grace)
							end
							local at = checked[p][i]
							if type(at) == "number" then
								if feet > Q.Clear then
									checked[p][i] = true
									log("quake JUMPED by %s at %.1f along (feet %.2f, %.2f s after it reached)", p.Name, along, feet, os.clock() - at)
								elseif os.clock() - at >= Q.Grace then
									checked[p][i] = true
									if not checked[p].hit then
										checked[p].hit = true
										Survivors.hurt(p, Q.Damage * ctx.hit, r.Position, nil, "boss")
										ctx.fire({ kind = "Warden.QuakeHit", boss = model, player = p, push = Vector3.new(0, Q.Launch, 0) + l.dir * 10 })
										log("quake HIT %s at %.1f along (feet %.2f)", p.Name, along, feet)
									end
								end
							end
						end
					end
				end
				if front > longest + Q.Band + Q.Grace * Q.Speed or not model.Parent then
					break
				end
				RunService.Heartbeat:Wait()
			end
		end)
		task.wait(Pose.Length.Quake - Q.WindUp)
	end

	-- ============================================================ phases
	local function toPhase(n: number)
		phase = n
		model:SetAttribute("Phase", n)
		model:SetAttribute("PhaseName", cfg.PhaseNames[n])
		ctx.act("Roar", cfg.PhaseRoar)
		ctx.fire({ kind = "Warden.Phase", boss = model, phase = n })
		if n == 3 then
			local torn = tearLayer(model, "Coat") -- (first: it marks the model before the clients hear CoatOff)
			ctx.fire({ kind = "Warden.CoatOff", boss = model })
			if not torn then
				local coat = model:FindFirstChild("Coat", true)
				if coat then
					task.delay(0.4, coat.Destroy, coat) -- the clients fling their own copies of it
				end
			end
			lastQuake = os.clock() - Q.Every + cfg.PhaseRoar + (Q.First or 1)
		else
			lastHook = os.clock() - H.Every + cfg.PhaseRoar + (H.First or 1)
		end
		ctx.holdSlam(cfg.PhaseRoar + 2)
		log("phase %d", n)
	end

	local function level(target: BasePart): boolean
		return math.abs(target.Position.Y - root.Position.Y) < 5
			and Brain.clear(root.Position, target.Position + Vector3.new(0, root.Position.Y - target.Position.Y, 0), ctx.standHeight, 1.8)
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		local frac = hum.Health / hum.MaxHealth
		local dev = STUDIO and workspace:GetAttribute("DevWarden")
		if dev then
			workspace:SetAttribute("DevWarden", nil)
		end
		if (phase == 1 and frac <= cfg.Marks[1]) or dev == "p2" then
			toPhase(2)
			return true
		elseif (phase == 2 and frac <= cfg.Marks[2]) or dev == "p3" then
			toPhase(3)
			return true
		end
		if dev == "hook" or dev == "quake" then
			if dev == "hook" then
				lastHook = t
				hook(target)
			else
				lastQuake = t
				quake(target)
			end
			ctx.holdSlam(3)
			ctx.moved()
			return true
		end
		if phase == 3 and t - lastQuake >= Q.Every and dist >= Q.Min and dist <= Q.Max and level(target) then
			lastQuake = t
			lastHook = math.max(lastHook, t - (H.EveryP3 or H.Every) + 3) -- (never a hook straight after a slam)
			quake(target)
			ctx.holdSlam(3)
			ctx.moved()
			return true
		end
		local hookEvery = phase == 2 and H.Every or phase == 3 and H.EveryP3 or 0
		if hookEvery > 0 and t - lastHook >= hookEvery and dist >= H.Min and dist <= H.Max and level(target) then
			lastHook = t
			hook(target)
			ctx.holdSlam(3)
			ctx.moved()
			return true
		end
		local every = phase == 1 and L.Every or phase == 2 and L.EveryP2 or L.EveryP3
		if (every > 0 and t - lastLock >= every and next(gates) == nil) or dev == "lock" then
			lastLock = t
			if lockdown() then
				ctx.holdSlam(2.5)
				return true
			end
		end
		return false
	end

	local function cleanup()
		dropChain()
		for m in gates do
			m:Destroy()
		end
		table.clear(gates)
	end

	function self.died()
		cleanup()
	end
	model.Destroying:Once(cleanup)

	return self
end

return Warden
