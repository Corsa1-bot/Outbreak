-- Area weapons, all decided on the server (the client only sends origin + aim): projectile flight with arming
-- distance, splash with line of sight + self-damage, Arc Coil chains, Gale cone + fling. Combat passes a `deal`
-- closure (Damage.apply + gun kill credit) so points, gore and levels work as for bullets.
-- FX for the client go out on Remotes "WeaponFX": { kind = "Projectile"|"Explode"|"Dud"|"Arc"|"Gust", ... }.
-- cfg.Sedate (THE LULLABY): an armed hit also bursts a sleeping-gas cloud (Services/Sedate).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Survivors = require(script.Parent.Survivors)
local Shootables = require(script.Parent.Shootables)
local Sedate = require(script.Parent.Sedate)

local Blast = {}

local TORSO_MULT = Zombies.HitMult.Torso -- Damage.apply scales torso hits; area damage is the listed number
local nextId = 0

local function mapParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { workspace.Map.Level1.Structure, workspace.Terrain }
	p.RespectCanCollide = true
	p.CollisionGroup = "Shot"
	return p
end

local function zombieParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { workspace:FindFirstChild("Zombies") or Instance.new("Folder") }
	return p
end

-- live zombies: { model, root, hum }
local function live()
	local out = {}
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return out
	end
	for _, z in folder:GetChildren() do
		local hum = z:FindFirstChildOfClass("Humanoid")
		local root = z:FindFirstChild("HumanoidRootPart") or z.PrimaryPart
		if hum and root and hum.Health > 0 then
			table.insert(out, { model = z, root = root, hum = hum })
		end
	end
	return out
end
Blast.live = live

-- nothing solid between a and b (shots pass BulletPass dressing, as bullets do)
local function clear(a: Vector3, b: Vector3): boolean
	local d = b - a
	if d.Magnitude < 0.05 then
		return true
	end
	return workspace:Raycast(a, d * 0.98, mapParams()) == nil
end
Blast.clear = clear

local function bodyPart(z)
	return z.model:FindFirstChild("UpperTorso") or z.root
end

-- a big body's reach from its root (bosses: half their widest side, cached), so splash is measured from its surface
-- (bug 2026-12-01: Nova / special shots on bosses "arent registered": the shell burst on a 12-stud boss's body, far
-- outside the 6-stud radius from his root, and only the direct hit landed)
local reachOf = setmetatable({}, { __mode = "k" })
local function reach(model: Model): number
	local r = reachOf[model]
	if not r then
		local size = model:GetExtentsSize()
		r = model:GetAttribute("Boss") ~= nil and math.max(size.X, size.Z) * 0.45 or 0
		reachOf[model] = r
	end
	return r
end

-- Splash: Damage at the centre, falling linearly to Edge x Damage at Radius; walls block it. The shooter takes
-- SelfDamage (flat) if caught in it. struck = the zombie the shell burst on: always takes the full centre share.
function Blast.splash(player: Player, cfg, pos: Vector3, scale: number, deal, struck: Model?)
	local s = cfg.Splash
	if not s then
		return 0
	end
	local hits = 0
	for _, z in live() do
		local d = math.max(0, (z.root.Position - pos).Magnitude - reach(z.model))
		if z.model == struck then
			d = 0
		end
		if d <= s.Radius and (z.model == struck or clear(pos, z.root.Position)) then
			local share = 1 - (1 - s.Edge) * math.clamp(d / s.Radius, 0, 1)
			local part = bodyPart(z)
			deal(part, s.Damage * share * scale / TORSO_MULT, part.Position, (z.root.Position - pos).Unit, "blast")
			hits += 1
		end
	end
	-- shootable map pieces (the bunker door) in the burst: the same centre-to-edge falloff, measured to their collider
	Shootables.splash(player, pos, s.Radius, s.Damage * scale, s.Edge)
	if cfg.SelfDamage then
		local _, root = Survivors.body(player)
		if root and (root.Position - pos).Magnitude <= s.Radius and clear(pos, root.Position) then
			Survivors.hurt(player, cfg.SelfDamage, pos)
		end
	end
	return hits
end

-- Projectile: flies at Speed with Gravity, stepped on Heartbeat. A hit before Arm studs is a dud (direct damage
-- only); after Arm it explodes with Splash. Direct hits use the normal bullet path (head/torso multipliers).
function Blast.launch(player: Player, cfg, name: string, origin: Vector3, dir: Vector3, scale: number, deal)
	local P = cfg.Projectile
	nextId += 1
	local id = nextId
	local vel = dir * P.Speed
	local grav = Vector3.new(0, -(P.Gravity or 0), 0)
	Remotes.get("WeaponFX"):FireAllClients({ kind = "Projectile", id = id, gun = name, shooter = player, origin = origin, vel = vel, gravity = P.Gravity or 0 })
	task.spawn(function()
		local pos, travelled, mp, zp = origin, 0, mapParams(), zombieParams()
		local maxDist = cfg.Range or 300
		while travelled < maxDist do
			local dt = RunService.Heartbeat:Wait()
			local step = vel * dt + grav * (0.5 * dt * dt)
			vel += grav * dt
			local rm = workspace:Raycast(pos, step, mp)
			local rz = workspace:Raycast(pos, step, zp)
			local r = rm
			if rz and (not rm or rz.Distance < rm.Distance) then
				r = rz
			end
			if r then
				travelled += r.Distance
				local armed = travelled >= (P.Arm or 0)
				local struck
				if r == rz then
					struck = r.Instance
					while struck and struck.Parent ~= workspace.Zombies do
						struck = struck.Parent
					end
					deal(r.Instance, cfg.Damage * scale, r.Position, step.Unit, "bullet")
				end
				if armed then
					local at = r.Position + r.Normal * 0.3
					Blast.splash(player, cfg, at, scale, deal, struck)
					Remotes.get("WeaponFX"):FireAllClients({ kind = "Explode", id = id, gun = name, pos = at, radius = cfg.Splash and cfg.Splash.Radius or 0 })
					if cfg.Sedate then -- THE LULLABY: the vial bursts into a sleeping-gas cloud (Services/Sedate)
						Sedate.burst(player, cfg, at, live, clear)
					end
				else
					Remotes.get("WeaponFX"):FireAllClients({ kind = "Dud", id = id, gun = name, pos = r.Position })
				end
				return
			end
			pos += step
			travelled += step.Magnitude
			if pos.Y < -60 then
				break
			end
		end
		Remotes.get("WeaponFX"):FireAllClients({ kind = "Dud", id = id, gun = name, pos = pos })
	end)
	return id
end

-- Chain: from the first zombie, arc to the nearest unhit live zombie within Range of the previous one (line of
-- sight per hop), Count more times, x Mult per jump.
function Blast.chain(player: Player, cfg, name: string, origin: Vector3, first: Model, damage: number, deal)
	local c = cfg.Chain
	local done = { [first] = true }
	local points, bodies = { origin }, { first }
	local prev
	for _, z in live() do
		if z.model == first then
			prev = z
		end
	end
	if not prev then
		-- the first hit usually kills it (2400 vs a few hundred HP) and live() skips the dead: chain on from its body anyway
		-- (bug 2026-11-25: "no chain reaction")
		local root = first:FindFirstChild("HumanoidRootPart") or first.PrimaryPart or first:FindFirstChildWhichIsA("BasePart")
		if not root then
			return 0
		end
		prev = { model = first, root = root }
	end
	table.insert(points, prev.root.Position)
	local hits, amount = 0, damage
	for _ = 1, c.Count do
		local best, bd = nil, c.Range
		for _, z in live() do
			if not done[z.model] then
				local d = (z.root.Position - prev.root.Position).Magnitude
				if d <= bd and clear(prev.root.Position, z.root.Position) then
					best, bd = z, d
				end
			end
		end
		if not best then
			break
		end
		amount *= c.Mult
		done[best.model] = true
		local part = bodyPart(best)
		deal(part, amount / TORSO_MULT, part.Position, (best.root.Position - prev.root.Position).Unit, "blast")
		table.insert(points, best.root.Position)
		table.insert(bodies, best.model)
		hits += 1
		prev = best
	end
	Remotes.get("WeaponFX"):FireAllClients({ kind = "Arc", gun = name, shooter = player, points = points, bodies = bodies })
	return hits
end

-- Cone: every live zombie within Deg/2 of the aim and Range studs, line of sight from the muzzle. Damage follows
-- Falloff (Edge = share left at Range when no Falloff). Survivors fling: a push away from the muzzle, up a bit.
function Blast.cone(player: Player, cfg, name: string, origin: Vector3, dir: Vector3, scale: number, deal)
	local c = cfg.Cone
	local cosHalf = math.cos(math.rad(c.Deg / 2))
	local f = cfg.Falloff or { 0, c.Range, c.Edge }
	local hits = 0
	for _, z in live() do
		local to = z.root.Position - origin
		local d = math.max(0.2, to.Magnitude - reach(z.model)) -- (bosses: from their surface)
		if to.Magnitude > 0.1 and d <= c.Range and to.Unit:Dot(dir) >= cosHalf and clear(origin, z.root.Position) then
			local share = 1 - (1 - f[3]) * math.clamp((d - f[1]) / math.max(f[2] - f[1], 0.01), 0, 1)
			local part = bodyPart(z)
			local push = (to.Unit + Vector3.new(0, 0.45, 0)).Unit
			deal(part, cfg.Damage * share * scale / TORSO_MULT, part.Position, push, "blast")
			-- fling the rig (living or dead): velocity on every body part; ragdolled corpses fly with it
			local speed = 70 * (0.4 + 0.6 * share)
			for _, p in z.model:GetDescendants() do
				if p:IsA("BasePart") and not p.Anchored then
					p.AssemblyLinearVelocity = push * speed
				end
			end
			if z.hum.Health > 0 then
				z.hum:ChangeState(Enum.HumanoidStateType.FallingDown)
			end
			hits += 1
		end
	end
	Remotes.get("WeaponFX"):FireAllClients({ kind = "Gust", gun = name, shooter = player, origin = origin, dir = dir, range = c.Range, deg = c.Deg })
	return hits
end

return Blast
