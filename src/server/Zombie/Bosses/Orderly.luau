-- THE ORDERLY (Blackwell round 5): a brute who THROWS a gurney, then LUNGES after it. He walks free (user 2026-12-13:
-- "i dont like how this part is attached to it": no gurney welded on while he walks). Each attack: he grips a gurney
-- standing in front of him, drags it round behind him and coils (the lane shows where it will go, tracking you for Commit
-- x WindUp, then fixed), heaves it: it tumbles end over end down the lane (hits hard, throws you aside) and smashes to
-- scraps on the wall at the end. Straight after, he crouches and leaps at you (landing ring tell), lands with a slam and
-- stays low, winded: your opening. Dodge the gurney sideways, then get out of the ring.
-- Clients: Boss/Orderly (lane, the flying gurney, the break, the landing). Events "Orderly.*" on the Boss remote.
-- The gurney: the real model's group "Gurney" (an invisible box Part, its parts welded to it) is taken OFF him at spawn
-- and kept as the template; each throw makes a copy on a Motor6D "Gurney" off his root that the Throw clip keys
-- (Shared/Modules/BossPose); at the release every client flies its own copy of it down the same path (BossPose.thrown)
-- while the server runs the hit test on that path.
-- A held prop instead (Throw.Prop, Map 3's Night Guard: his "Baton" group on a RightHand motor): no copy is made, he
-- plays Throw.Clip (one-handed), the release comes off the baton in his fist, it flies level at Throw.Height with the
-- hit box Throw.Half, and clients hide the one in his hand for the flight (event field prop / back).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brain = require(script.Parent.Parent.Brain)
local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)

local Orderly = {}

local METAL = Color3.fromRGB(150, 154, 158)
local RUST = Color3.fromRGB(112, 92, 76)
local SHEET = Color3.fromRGB(168, 162, 146)
local STRAP = Color3.fromRGB(70, 50, 36)

-- The stand-in's gurney (when the real model brings none): same shape as the kit's, an invisible box "Gurney" with
-- every part welded to it, long axis along Z, push bar at +Z.
local function buildGurney(): BasePart
	local L, W = 7.4, 3.2
	local box = Instance.new("Part")
	box.Name = "Gurney"
	box.Size = Vector3.new(W + 0.4, 3.6, L + 0.4)
	box.Transparency = 1
	local floor = CFrame.new(0, -box.Size.Y / 2, 0)
	local function add(name, size, at, color, material, shape)
		local p = Instance.new("Part")
		p.Name = "Gurney" .. name
		p.Size = size
		p.CFrame = floor * at
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Reflectance = material == nil and 0.08 or 0
		if shape then
			p.Shape = shape
		end
		p.CastShadow = size.Magnitude > 1.5
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = box, p
		weld.Parent = p
		p.Parent = box
		return p
	end
	for _, x in { -1, 1 } do
		add("Rail", Vector3.new(0.18, 0.18, L), CFrame.new(x * W / 2, 2.3, 0), METAL)
		for _, z in { -1, 1 } do
			add("Leg", Vector3.new(0.14, 2.0, 0.14), CFrame.new(x * (W / 2 - 0.1), 1.25, z * (L / 2 - 0.2)), METAL)
			add("Wheel", Vector3.new(0.22, 0.56, 0.56), CFrame.new(x * (W / 2 - 0.1), 0.28, z * (L / 2 - 0.2)), Color3.fromRGB(28, 28, 30), Enum.Material.Rubber, Enum.PartType.Cylinder)
		end
		add("Upright", Vector3.new(0.12, 1.0, 0.12), CFrame.new(x * (W / 2 - 0.05), 2.85, L / 2 - 0.05), METAL)
	end
	for _, z in { -1, 1 } do
		add("Cross", Vector3.new(W, 0.18, 0.18), CFrame.new(0, 2.3, z * L / 2), METAL)
	end
	add("Shelf", Vector3.new(W - 0.3, 0.1, L - 0.8), CFrame.new(0, 0.75, 0), RUST, Enum.Material.CorrodedMetal)
	add("Mattress", Vector3.new(W - 0.2, 0.45, L - 0.4), CFrame.new(0, 2.62, 0), Color3.fromRGB(96, 104, 98), Enum.Material.Fabric)
	add("Sheet", Vector3.new(W - 0.1, 0.08, L * 0.62), CFrame.new(0.05, 2.9, -L * 0.14), SHEET, Enum.Material.Fabric)
	add("SheetDrape", Vector3.new(0.08, 0.9, L * 0.5), CFrame.new(W / 2 + 0.02, 2.5, -L * 0.12) * CFrame.Angles(0, 0, math.rad(-8)), SHEET, Enum.Material.Fabric)
	for _, z in { -0.18, 0.22 } do
		add("Strap", Vector3.new(W + 0.06, 0.07, 0.26), CFrame.new(0, 2.92, z * L), STRAP, Enum.Material.Leather)
	end
	add("PushBar", Vector3.new(W + 0.2, 0.14, 0.14), CFrame.new(0, 3.35, L / 2 - 0.05), METAL)
	return box
end

-- Take his gurney off him (or build one): the template every throw copies. Nothing collides, takes shots or touches.
local function template(model: Model): BasePart
	local own = model:FindFirstChild("Gurney")
	local box
	if own and own:IsA("BasePart") then
		box = own:Clone()
		own:Destroy()
	else
		if own then
			own:Destroy() -- (an old Model-style group: not used)
		end
		box = buildGurney()
	end
	for _, d in box:GetDescendants() do
		if d:IsA("Motor6D") then
			d:Destroy()
		end
	end
	for _, p in box:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored = false, false, false, true, false
			p.CollisionGroup = "Ghost"
		end
	end
	box.CanCollide, box.CanQuery, box.CanTouch, box.Massless, box.Anchored = false, false, false, true, false
	box.CollisionGroup = "Ghost"
	box.Transparency = 1
	return box
end

local function flatUnit(v: Vector3): Vector3?
	v = v * Vector3.new(1, 0, 1)
	return v.Magnitude > 0.1 and v.Unit or nil
end

local function stagger(p: Player, S)
	p:SetAttribute("StunPower", 0.7)
	p:SetAttribute("StunTint", nil)
	p:SetAttribute("StunnedMult", S.DamageMult)
	p:SetAttribute("StunnedSlow", S.Slow)
	p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + S.Time)
end

function Orderly.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local T = cfg.Throw
	local prop = T.Prop
	local gurney = (not prop) and template(model) or nil
	local half = prop and (T.Half or Vector3.new(1.6, 1.6, 2.2)) or gurney.Size / 2
	local self = {}
	local lastThrow = os.clock() - T.Every + (T.First or 3)
	local held: BasePart? = nil

	local function drop()
		if held then
			held:Destroy()
			held = nil
		end
	end

	-- how far the gurney can fly along dir from `from` (knee and chest height) before a wall, capped
	local function laneLength(from: Vector3, floor: number, dir: Vector3): (number, RaycastResult?)
		local params = ctx.worldParams(model)
		local best, wall = T.Length, nil
		for _, y in { 1.2, 3.4 } do
			local o = Vector3.new(from.X, floor + y, from.Z)
			local hit = workspace:Raycast(o, dir * (T.Length + half.Z), params)
			if hit and hit.Distance - half.Z - 0.3 < best then
				best, wall = math.max(1, hit.Distance - half.Z - 0.3), hit
			end
		end
		return best, wall
	end

	local function lunge(target: BasePart)
		local L = T.Lunge
		if not target.Parent or hum.Health <= 0 then
			return
		end
		local landing, apex = ctx.slamSpot(model, root, target, ctx.tall)
		if not landing then
			return
		end
		ctx.face(root, landing)
		ctx.play(model, "Lunge")
		ctx.fire({ kind = "SlamWarn", pos = landing, radius = L.Radius, at = ctx.now() + L.Crouch + L.Air })
		ctx.fire({ kind = "Orderly.Crouch", boss = model, time = L.Crouch })
		task.wait(L.Crouch)
		if hum.Health <= 0 then
			return
		end
		ctx.leap(root, landing + Vector3.new(0, ctx.standHeight, 0), math.min(apex, L.Apex), L.Air)
		if hum.Health <= 0 then
			return
		end
		ctx.fire({ kind = "Orderly.Land", boss = model, pos = landing, radius = L.Radius })
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			if r and (r.Position - landing).Magnitude < L.Radius and not ZombieUtil.blocked(landing + Vector3.new(0, 2, 0), r.Position) then
				local d = (r.Position - landing).Magnitude
				Survivors.hurt(p, L.Damage * ctx.hit * math.max(0.35, 1 - d / L.Radius), landing, nil, "boss")
				if d < L.Radius * 0.6 then
					stagger(p, L.Stagger)
				end
			end
		end
		ctx.move.reset()
		task.wait(L.Recover) -- winded, low: the opening
	end

	local function throw(target: BasePart)
		ctx.move.stop()
		ctx.face(root, target.Position)
		local dir = flatUnit(target.Position - root.Position) or root.CFrame.LookVector
		local floor = root.Position.Y - ctx.standHeight
		ctx.play(model, T.Clip or "Throw")
		drop()
		if gurney then
			-- the copy in his hands (the Throw clip keys its Motor6D)
			local g = gurney:Clone()
			local m = Instance.new("Motor6D")
			m.Name = "Gurney"
			m.Part0, m.Part1 = root, g
			m.Parent = g
			-- parented BEFORE it is moved: a WeldConstraint carries its parts along only once it is in the workspace
			g.Parent = model
			g.CFrame = root.CFrame * CFrame.new(0, -3.4, -6.2)
			held = g
		end
		local feet = root.Position - Vector3.new(0, ctx.standHeight, 0)
		local length = laneLength(feet + dir * 3, floor, dir)
		ctx.fire({ kind = "Orderly.ThrowWarn", boss = model, from = feet, dir = dir, length = length + 6, width = T.Width,
			time = T.WindUp, commit = T.Commit, prop = prop })
		local start = os.clock()
		while os.clock() - start < T.WindUp and hum.Health > 0 do
			if os.clock() - start < T.WindUp * T.Commit and target.Parent then
				ctx.face(root, target.Position)
				dir = flatUnit(root.CFrame.LookVector) or dir
			end
			RunService.Heartbeat:Wait()
		end
		if hum.Health <= 0 then
			drop()
			return
		end
		-- let go: where the Throw clip has it at the release key, unless that is through a wall
		local from
		local own = prop and model:FindFirstChild(prop)
		if own and own:IsA("BasePart") then
			-- the baton in his fist at the release key (the server runs the same pose driver): the copy starts there
			from = own.CFrame
		elseif prop then
			from = root.CFrame * CFrame.new(1.5, 2.5, -2)
		else
			from = root.CFrame * Pose.get("Throw", T.WindUp, {}).Gurney
		end
		if workspace:Raycast(root.Position, from.Position - root.Position, ctx.worldParams(model)) then
			from = CFrame.new(root.Position + dir * 2) * from.Rotation
		end
		local len, wall = laneLength(from.Position, floor, dir)
		local e = { from = from, dir = dir, speed = T.Speed, floor = floor, spin = T.Spin, half = half, height = T.Height }
		local time = len / T.Speed
		-- each client flies its own copy of the gurney in his hands (no instance in the event: one with a freshly
		-- reparented model waited ~0.4 s for it to replicate, so the flight started late); the held one goes after it
		ctx.fire({ kind = "Orderly.Throw", boss = model, from = from, dir = dir, speed = T.Speed, floor = floor,
			spin = T.Spin, half = half, height = T.Height, time = time, at = ctx.now(), prop = prop,
			back = prop and time + T.Lunge.Delay + T.Lunge.Crouch + T.Lunge.Air + 0.5 or nil })
		task.delay(0.1, drop)
		-- the hit test runs on the same path the clients draw
		task.spawn(function()
			local struck = {}
			local t0 = os.clock()
			while true do
				local t = math.min(os.clock() - t0, time)
				local pos = Pose.thrown(e, t).Position
				for _, p in Survivors.list() do
					local _, r = Survivors.standing(p)
					local off = r and r.Position - pos
					if off and not struck[p] and math.abs(off.Y) < half.Z + 2 then
						local along = off:Dot(dir)
						local lateral = ((off - dir * along) * Vector3.new(1, 0, 1)).Magnitude
						if math.abs(along) < half.Z + 1 and lateral < T.Width / 2 + 1 then
							struck[p] = true
							Survivors.hurt(p, T.Damage * ctx.hit, pos, nil, "boss")
							stagger(p, T.Stagger)
							local side = dir:Cross(Vector3.yAxis)
							side = off:Dot(side) >= 0 and side or -side
							ctx.fire({ kind = "Orderly.Hit", boss = model, player = p, pos = r.Position,
								push = side * 40 + dir * 30 + Vector3.new(0, 20, 0), prop = prop })
						end
					end
				end
				if t >= time then
					break
				end
				RunService.Heartbeat:Wait()
			end
			local last = Pose.thrown(e, time)
			local at = wall and wall.Position or last.Position
			ctx.fire({ kind = "Orderly.Break", boss = model, pos = at, normal = wall and wall.Normal or -dir,
				dir = dir, wall = wall ~= nil, cf = last, prop = prop })
			if wall then
				for _, p in Survivors.list() do
					local _, r = Survivors.standing(p)
					if r and not struck[p] and (r.Position - at).Magnitude < 6 and not ZombieUtil.blocked(at - dir, r.Position) then
						Survivors.hurt(p, T.Damage * 0.5 * ctx.hit, at, nil, "boss")
					end
				end
			end
		end)
		-- follow-through, then straight after you
		task.wait(T.Lunge.Delay)
		lunge(target)
		ctx.moved()
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		local every = ctx.enraged() and T.EnragedEvery or T.Every
		if t - lastThrow < every or dist < T.Min or dist > T.Max or math.abs(target.Position.Y - root.Position.Y) > 5 then
			return false
		end
		local level = target.Position + Vector3.new(0, root.Position.Y - target.Position.Y, 0)
		if not Brain.clear(root.Position, level, ctx.standHeight, 1.8) then
			return false
		end
		lastThrow = t
		ctx.holdSlam(4)
		throw(target)
		return true
	end

	function self.died()
		drop()
	end

	return self
end

return Orderly
