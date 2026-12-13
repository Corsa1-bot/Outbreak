-- THE ORDERLY (Blackwell round 5): a brute behind a gurney. His RAM: crouches behind it with the wheels squealing (the
-- lane shows down the corridor, tracking you for Commit x WindUp, then fixed), then a straight run at Speed; whoever is
-- in the lane is run down (hurt, shoved aside, staggered). A wall at the end crumples him into a daze (your opening);
-- enraged he shakes it off sooner and rams again. Dodge sideways: into a side room or behind a pillar.
-- Clients: Boss/Orderly (lane, wheel sparks, crash). Events "Orderly.*" on the Boss remote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brain = require(script.Parent.Parent.Brain)
local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)

local Orderly = {}

local METAL = Color3.fromRGB(150, 154, 158)
local RUST = Color3.fromRGB(112, 92, 76)
local SHEET = Color3.fromRGB(168, 162, 146)
local STRAP = Color3.fromRGB(70, 50, 36)

-- The gurney he pushes (the real model may carry its own group named "Gurney": then that one is used). Built in his
-- root's space in front of him, welded to the root, never colliding or taking shots.
local function gurney(model: Model, root: BasePart, standHeight: number): Instance
	local own = model:FindFirstChild("Gurney")
	if own then
		return own
	end
	local g = Instance.new("Model")
	g.Name = "Gurney"
	local ext = model:GetExtentsSize()
	local near = math.max(ext.Z, 3) / 2 + 0.7 -- the push bar just in front of his hands
	local L, W = 5.4, 2.5 -- (shorter than a real one: it walks through doorways with him)
	local floor = root.CFrame * CFrame.new(0, -standHeight, -(near + L / 2))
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
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored = false, false, false, true, false
		p.CastShadow = size.Magnitude > 1.5
		p.CollisionGroup = "Ghost"
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = root, p
		weld.Parent = p
		p.Parent = g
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
	-- the sheet half pulled off, hanging over one side
	add("Sheet", Vector3.new(W - 0.1, 0.08, L * 0.62), CFrame.new(0.05, 2.9, -L * 0.14), SHEET, Enum.Material.Fabric)
	add("SheetDrape", Vector3.new(0.08, 0.9, L * 0.5), CFrame.new(W / 2 + 0.02, 2.5, -L * 0.12) * CFrame.Angles(0, 0, math.rad(-8)), SHEET, Enum.Material.Fabric)
	for _, z in { -0.18, 0.22 } do
		add("Strap", Vector3.new(W + 0.06, 0.07, 0.26), CFrame.new(0, 2.92, z * L), STRAP, Enum.Material.Leather)
		add("Buckle", Vector3.new(0.16, 0.12, 0.3), CFrame.new(W / 2 + 0.05, 2.9, z * L), METAL)
	end
	add("PushBar", Vector3.new(W + 0.2, 0.14, 0.14), CFrame.new(0, 3.35, L / 2 - 0.05), METAL)
	g.Parent = model
	return g
end

local function flatUnit(v: Vector3): Vector3?
	v = v * Vector3.new(1, 0, 1)
	return v.Magnitude > 0.1 and v.Unit or nil
end

function Orderly.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local R = cfg.Ram
	local g = gurney(model, root, ctx.standHeight)
	-- how far the gurney's front sits ahead of his root (the wall check and the hit box run to it)
	local reach = 4
	local ram = g:FindFirstChild("GurneyRam", true) -- (the kit's marker on its front)
	if ram and ram:IsA("Attachment") then
		reach = math.clamp(-root.CFrame:PointToObjectSpace(ram.WorldPosition).Z, 4, 12)
	else
		for _, p in g:GetDescendants() do
			if p:IsA("BasePart") then
				local z = -root.CFrame:PointToObjectSpace(p.Position).Z + p.Size.Magnitude / 2
				reach = math.max(reach, math.min(z, 12))
			end
		end
	end
	model:SetAttribute("GurneyReach", reach)
	local self = {}
	local lastRam = os.clock() - R.Every + (R.First or 3)

	-- how far he can run along dir before a wall (chest height), capped at the run
	local function laneLength(dir: Vector3): number
		local run = R.Speed * R.Time
		local hit = workspace:Raycast(root.Position, dir * run, ctx.worldParams(model))
		return hit and math.max(4, (hit.Position - root.Position).Magnitude - 1) or run
	end

	local function ram(target: BasePart)
		ctx.move.stop()
		ctx.face(root, target.Position)
		local dir = flatUnit(target.Position - root.Position) or root.CFrame.LookVector
		ctx.play(model, "Charge")
		model:SetAttribute("RamAt", ctx.now())
		local feet = root.Position - Vector3.new(0, ctx.standHeight, 0)
		ctx.fire({ kind = "Orderly.RamWarn", boss = model, from = feet, dir = dir, length = laneLength(dir), width = R.Width,
			time = R.WindUp, commit = R.Commit })
		local start = os.clock()
		while os.clock() - start < R.WindUp and hum.Health > 0 do
			if os.clock() - start < R.WindUp * R.Commit and target.Parent then
				ctx.face(root, target.Position)
				dir = root.CFrame.LookVector * Vector3.new(1, 0, 1)
				dir = dir.Magnitude > 0.1 and dir.Unit or dir
			end
			RunService.Heartbeat:Wait()
		end
		if hum.Health <= 0 then
			return
		end
		ctx.play(model, "Move")
		model:SetAttribute("Running", true)
		model:SetAttribute("Charging", true)
		ctx.fire({ kind = "Orderly.Ram", boss = model, dir = dir, time = R.Time })
		hum.WalkSpeed = R.Speed
		local struck, rammed, wall = {}, false, nil
		start = os.clock()
		local params = ctx.worldParams(model)
		while hum.Health > 0 and root.Parent do
			local t = os.clock() - start
			if t > R.Time then
				break
			end
			local dt = RunService.Heartbeat:Wait()
			local want = target.Parent and (target.Position - root.Position) * Vector3.new(1, 0, 1)
			if want and want.Magnitude > 6 and want.Unit:Dot(dir) > 0.5 then
				local cross = dir:Cross(want.Unit).Y
				dir = CFrame.Angles(0, math.clamp(cross, -1, 1) * math.rad(R.Turn) * dt, 0) * dir
			end
			hum:Move(dir)
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				local off = r and r.Position - root.Position
				local along = off and off:Dot(dir)
				local lateral = off and ((off - dir * along) * Vector3.new(1, 0, 1)).Magnitude
				if off and not struck[p] and math.abs(off.Y) < cfg.Smash.ReachUp and along > -1.5 and along < reach + 1
					and lateral < R.Width / 2 + 1 then
					struck[p] = true
					Survivors.hurt(p, R.Damage * ctx.hit, root.Position, nil, "boss")
					local S = R.Stagger
					p:SetAttribute("StunPower", 0.7)
					p:SetAttribute("StunTint", nil)
					p:SetAttribute("StunnedMult", S.DamageMult)
					p:SetAttribute("StunnedSlow", S.Slow)
					p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + S.Time)
					-- thrown off the gurney's corner, to the side they stood on (their client applies it: it owns the body)
					local side = dir:Cross(Vector3.yAxis)
					side = off:Dot(side) >= 0 and side or -side
					ctx.fire({ kind = "Orderly.RamHit", boss = model, player = p, pos = r.Position, push = side * 46 + dir * 24 + Vector3.new(0, 22, 0) })
				end
			end
			local ahead = workspace:Raycast(root.Position, dir * (reach + 0.4), params)
			local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			if t > 0.3 and (ahead or speed < R.Speed * 0.3) then
				rammed, wall = true, ahead
				break
			end
			if want and want.Magnitude > 12 and want.Unit:Dot(dir) < -0.2 then
				break -- past you: he skids round
			end
		end
		hum:Move(Vector3.zero)
		model:SetAttribute("Charging", nil)
		model:SetAttribute("Running", nil)
		if hum.Health <= 0 then
			return
		end
		if rammed then
			local at = wall and wall.Position or root.Position + dir * reach
			local normal = wall and wall.Normal or -dir
			ctx.fire({ kind = "Orderly.Crash", boss = model, pos = at, normal = normal, dir = dir })
			-- anyone pinned against the wall in front of him takes the crash too
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				if r and not struck[p] and (r.Position - at).Magnitude < 6 and not ZombieUtil.blocked(root.Position, r.Position) then
					Survivors.hurt(p, R.Damage * 0.6 * ctx.hit, at, nil, "boss")
				end
			end
			local stun = ctx.enraged() and R.Stun * (1 - R.Rebound * 0.6) or R.Stun
			ctx.act("Stun", stun)
			if ctx.enraged() then
				lastRam = os.clock() - (cfg.Ram.EnragedEvery) + stun + 0.4 -- shakes it off and comes again
			end
		else
			ctx.fire({ kind = "Orderly.Skid", boss = model, pos = root.Position - Vector3.new(0, ctx.standHeight, 0), dir = dir })
			ctx.act("Hit", 0.45)
		end
		ctx.moved()
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		local every = ctx.enraged() and R.EnragedEvery or R.Every
		if t - lastRam < every or dist < R.Min or dist > R.Max or math.abs(target.Position.Y - root.Position.Y) > 5 then
			return false
		end
		local level = target.Position + Vector3.new(0, root.Position.Y - target.Position.Y, 0)
		if not Brain.clear(root.Position, level, ctx.standHeight, 1.8) then
			return false
		end
		lastRam = t
		ctx.holdSlam(2)
		ram(target)
		return true
	end

	return self
end

return Orderly
