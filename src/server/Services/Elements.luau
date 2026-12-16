-- Vault Cell element effects on hits (user 2026-12-07; numbers in Config/VaultCell Effects / Perk2). Services/Combat calls
-- Elements.hit after every bullet / area / melee hit from a gun with an element (attr Element_<gun>, Cell_<gun> >= 1).
--   Ice: chill stacks (zombie attrs Chill = stacks, ChillUntil) slow it; Stacks in a row freeze it solid (FrozenUntil +
--     StunnedUntil: Zombie/Brain stands it still). Bosses: chill look only, never slowed or frozen.
--   Electric: the hit arcs to the nearest other zombie for Share of it (ZombieFX { kind = "Arc" } draws it).
--   Fire: the zombie burns (attr BurnUntil) for Share of the hit over Time s, ticked here (Damage kind "burn").
--   Metal: armourMult (Damage.apply lets Armour x as much through the vest / helmet); the extra pierce is in the cfg.
-- Tier II perks that change these (user 2026-12-08): DeepFreeze (faster, longer freeze, BrittleUntil / Brittle read by
-- Zombie/Damage, DeepUntil for the look, bosses slowed), Shatter (a freeze marks ShatterUntil / ShatterBy: dying frozen
-- bursts, Services/ElementPerks), Chain (the arc jumps on), Scorch (longer burn that grows; attr Heat 0-1 for the look),
-- Wildfire (a burn spreads). The rest live in Services/ElementPerks. Tier III (user 2026-12-09): Services/ElementPerks3,
-- fed from here: Elements.killed (every kill a gun / perk lands), hit, the arc (Tesla), freeze (Absolute Zero's mark).
-- Client looks: FX/ElementFX (tracers, impacts, arcs), FX/PerkFX (tier II), World/ElementStatus (frost, ice, flames).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local ZombieCfg = require(ReplicatedStorage.Shared.Config.Zombies)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Damage = require(script.Parent.Parent.Zombie.Damage)
local Perks = require(script.Parent.ElementPerks)
local Perks3 = require(script.Parent.ElementPerks3)

local E = Vault.Effects
local P = Vault.Perk2
local TORSO = ZombieCfg.HitMult.Torso

local Elements = {
	onKill = nil :: ((Player, string) -> ())?, -- Services/Combat: gun kill credit for arc / burn kills
}

local chilled = {} -- zombie -> { base, applied, stackAt, boss, bossSlow, pos } (slowed by this module)
local burning = {} -- zombie -> { dps, untilT, by, gun, nextAt, start, time, scorch, wild, depth, spreadAt }
local arcAt = {} -- player -> os.clock() of their last arc

local function now()
	return workspace:GetServerTimeNow()
end

local function body(zombie: Model): BasePart?
	return zombie:FindFirstChild("UpperTorso") or zombie:FindFirstChild("Torso") or zombie:FindFirstChild("HumanoidRootPart")
end

local function alive(zombie: Model?): Humanoid?
	local hum = zombie and zombie.Parent and zombie:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and hum or nil
end
Elements.body, Elements.alive = body, alive

-- the element on a player's gun, nil when it has none
function Elements.of(player: Player, gun: string): string?
	local tier, el = Gunsmith.vault(player, gun)
	return tier >= 1 and el or nil
end

-- how much more armour lets through for this gun (Damage.apply's armour)
function Elements.armour(player: Player, gun: string): number?
	return Perks3.armour(player, gun) or (Elements.of(player, gun) == "Metal" and E.Metal.Armour or nil)
end

-- tier III Titan: the damage multiplier on this zombie (Services/Combat, before Damage.apply)
function Elements.titan(player: Player, gun: string, zombie: Model?, pos: Vector3?): number
	return Perks3.titan(player, gun, zombie, pos)
end

-- a zombie this gun just killed (Services/Combat for bullets / blasts / blades, credit below for perk damage), before
-- its attrs clear: the tier III kill perks (Absolute Zero by the freezer's mark, Inferno by the burn's owner)
function Elements.killed(player: Player?, gun: string?, zombie: Model, kind: string, head: boolean?)
	local part = body(zombie)
	if not part then
		return
	end
	local t = now()
	local info = { pos = part.Position, kind = kind, head = head, frozen = (zombie:GetAttribute("FrozenUntil") or 0) > t }
	if info.frozen and (zombie:GetAttribute("ZeroUntil") or 0) > t then
		local by = Players:GetPlayerByUserId(zombie:GetAttribute("ZeroBy") or 0)
		local g = zombie:GetAttribute("ZeroGun")
		zombie:SetAttribute("ZeroUntil", nil)
		if by and type(g) == "string" then
			Perks3.zero(by, g, zombie, info.pos)
		end
	end
	local b = burning[zombie]
	if b and (zombie:GetAttribute("BurnUntil") or 0) > t and b.by.Parent then
		Perks3.inferno(b.by, b.gun, zombie, info.pos)
	end
	if player and gun then
		Perks3.kill(player, gun, zombie, info)
	end
end

function Elements.credit(player: Player, gun: string, hum: Humanoid, before: number, zombie: Model?, kind: string?)
	if before > 0 and hum.Health <= 0 then
		if Elements.onKill then
			Elements.onKill(player, gun)
		end
		if zombie then
			Elements.killed(player, gun, zombie, kind or "perk")
		end
	end
end

-- a zombie's damage from a perk, on its torso (amount before the zone multiplier, like a bullet's)
function Elements.hurt(player: Player, gun: string, zombie: Model, amount: number, kind: string, from: Vector3?)
	local hum, part = alive(zombie), body(zombie)
	if not hum or not part then
		return
	end
	local before = hum.Health
	local dir = from and (part.Position - from) or Vector3.zero
	Damage.apply(player, part, amount / TORSO, kind, part.Position, dir.Magnitude > 0.01 and dir.Unit or Vector3.zAxis, nil,
		Elements.armour(player, gun))
	Elements.credit(player, gun, hum, before, zombie, kind)
end

-- knock a (non-boss) zombie back along flat dir: a short eased slide of the root that stops at walls. Setting the
-- root's velocity did nothing: the Humanoid's ground control ate it (moved 0.4 of ~9 studs, Studio 2026-12-09).
local SHOVE_TIME = 0.22
local shoveParams = RaycastParams.new()
shoveParams.FilterType = Enum.RaycastFilterType.Exclude
shoveParams.RespectCanCollide = true
local shoving = {} -- zombie -> slide
function Elements.shove(zombie: Model, dir: Vector3, speed: number)
	local root = zombie:FindFirstChild("HumanoidRootPart") :: BasePart?
	local flat = dir * Vector3.new(1, 0, 1)
	if not root or root.Anchored or zombie:GetAttribute("Boss") ~= nil or flat.Magnitude < 0.05 or not alive(zombie) then
		return
	end
	shoving[zombie] = { root = root, dir = flat.Unit, dist = speed * SHOVE_TIME, done = 0, t0 = os.clock() }
end
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for zombie, s in shoving do
		local k = math.clamp((now - s.t0) / SHOVE_TIME, 0, 1)
		local want = s.dist * (1 - (1 - k) ^ 2) -- ease out
		local step = want - s.done
		if not s.root.Parent or s.root.Anchored or not alive(zombie) then
			shoving[zombie] = nil
		elseif step > 0 then
			shoveParams.FilterDescendantsInstances = { workspace:FindFirstChild("Zombies") or zombie, workspace:FindFirstChild("Players") or zombie }
			local wall = workspace:Raycast(s.root.Position, s.dir * (step + 1.4), shoveParams)
			if wall and not wall.Instance:IsDescendantOf(zombie) and not Players:GetPlayerFromCharacter(wall.Instance:FindFirstAncestorOfClass("Model")) then
				step = math.max(0, wall.Distance - 1.4)
				k = 1
			end
			s.root.CFrame += s.dir * step
			s.done += step
		end
		if k >= 1 then
			shoving[zombie] = nil
		end
	end
end)

-- live zombies within r of pos (not `except`), nearest first, at most max
function Elements.near(pos: Vector3, r: number, except: { [Model]: boolean }?, max: number?): { Model }
	local folder = workspace:FindFirstChild("Zombies")
	local list = {}
	for _, z in folder and folder:GetChildren() or {} do
		if z:IsA("Model") and not (except and except[z]) and alive(z) then
			local root = z:FindFirstChild("HumanoidRootPart")
			local d = root and (root.Position - pos).Magnitude
			if d and d <= r then
				table.insert(list, { z = z, d = d })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local out = {}
	for i, e in list do
		if max and i > max then
			break
		end
		out[i] = e.z
	end
	return out
end

-- frozen solid for `time` s (not bosses). The freezer's tier II perk marks it: DeepFreeze (brittle, deep look), Shatter.
function Elements.freeze(zombie: Model, time: number?, player: Player?, gun: string?)
	if zombie:GetAttribute("Boss") ~= nil then
		return
	end
	local c = E.Ice
	local t = now()
	local perk = player and gun and Gunsmith.perk(player, gun, 2)
	time = time or (perk == "DeepFreeze" and P.DeepFreeze.FreezeTime or c.FreezeTime)
	zombie:SetAttribute("FrozenUntil", t + time)
	zombie:SetAttribute("FreezeReady", t + time + c.Cooldown)
	zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil") or 0, t + time))
	zombie:SetAttribute("Chill", nil)
	zombie:SetAttribute("ChillUntil", t + time + c.ChillTime) -- thaws into a chill
	if perk == "DeepFreeze" then
		zombie:SetAttribute("DeepUntil", t + time)
		zombie:SetAttribute("BrittleUntil", t + time)
		zombie:SetAttribute("Brittle", P.DeepFreeze.Brittle)
	elseif perk == "Shatter" and player then
		zombie:SetAttribute("ShatterUntil", t + time)
		zombie:SetAttribute("ShatterBy", player.UserId)
		zombie:SetAttribute("ShatterGun", gun)
	end
	if player and Perks3.marks(player, gun) then -- (tier III Absolute Zero: dying frozen freezes the neighbours)
		zombie:SetAttribute("ZeroUntil", t + time)
		zombie:SetAttribute("ZeroBy", player.UserId)
		zombie:SetAttribute("ZeroGun", gun)
	end
	if not chilled[zombie] then
		chilled[zombie] = { stackAt = t }
	end
end

-- n chill stacks (a hit = 1, once per 0.1 s per zombie; perks pass n and skip the gate)
function Elements.chill(zombie: Model, player: Player?, gun: string?, n: number?)
	local t = now()
	local s = chilled[zombie]
	if not n and s and t - s.stackAt < 0.1 then
		return -- one stack per shot (a shotgun's pellets land together)
	end
	if (zombie:GetAttribute("FrozenUntil") or 0) > t then
		return
	end
	local c = E.Ice
	local perk = player and gun and Gunsmith.perk(player, gun, 2)
	local need = perk == "DeepFreeze" and P.DeepFreeze.Stacks or c.Stacks
	local stacks = ((zombie:GetAttribute("ChillUntil") or 0) > t and zombie:GetAttribute("Chill") or 0) + (n or 1)
	local boss = zombie:GetAttribute("Boss") ~= nil
	if not s then
		s = { stackAt = t }
		chilled[zombie] = s
	end
	s.stackAt = t
	s.boss = boss
	if boss and perk == "DeepFreeze" then
		s.bossSlow = P.DeepFreeze.BossSlow
	end
	if stacks >= need and not boss and t >= (zombie:GetAttribute("FreezeReady") or 0) then
		Elements.freeze(zombie, nil, player, gun)
		return
	end
	zombie:SetAttribute("Chill", math.min(stacks, need))
	zombie:SetAttribute("ChillUntil", t + c.ChillTime)
end

-- the tier I arc; Chain carries it on through Jumps zombies, each Falloff x the last
local function arc(player: Player, gun: string, zombie: Model, amount: number)
	local c = E.Electric
	local clock = os.clock()
	if clock - (arcAt[player] or 0) < c.Gap then
		return
	end
	local chain = Gunsmith.perk(player, gun, 2) == "Chain"
	local jumps = chain and P.Chain.Jumps or 1
	local range = chain and P.Chain.Range or c.Range
	local seen = { [zombie] = true }
	local cur = zombie
	local share = c.Share
	for i = 1, jumps do
		local from = body(cur)
		if not from then
			return
		end
		local best = Elements.near(from.Position, range, seen, 1)[1]
		local to = best and body(best)
		if not to then
			return
		end
		arcAt[player] = clock
		seen[best] = true
		Remotes.get("ZombieFX"):FireAllClients({ kind = "Arc", from = from, to = to, a = cur, b = best, chain = chain and i or nil })
		Elements.hurt(player, gun, best, amount * share * Perks3.tesla(player, gun, best), "arc", from.Position)
		share *= P.Chain.Falloff
		cur = best
	end
end

-- set a zombie burning at dps for time s (a new burn keeps the hotter dps; refreshes the time)
function Elements.ignite(player: Player, gun: string, zombie: Model, dps: number, depth: number?)
	local perk = Gunsmith.perk(player, gun, 2)
	local scorch = perk == "Scorch"
	local time = scorch and P.Scorch.Time or E.Fire.Time
	local t = now()
	local b = burning[zombie]
	if b then
		b.dps = math.max(b.dps, dps)
		b.by, b.gun = player, gun
		b.depth = math.min(b.depth, depth or 0)
	else
		b = { dps = dps, by = player, gun = gun, nextAt = t + E.Fire.Tick, start = t, depth = depth or 0 }
		burning[zombie] = b
	end
	b.time, b.scorch, b.wild = time, scorch, perk == "Wildfire"
	b.untilT = t + time
	zombie:SetAttribute("BurnUntil", b.untilT)
end

-- the tier I burn from a hit of `amount`
function Elements.burn(player: Player, gun: string, zombie: Model, amount: number)
	local c = E.Fire
	local share = c.Share * (zombie:GetAttribute("Boss") and c.BossShare or 1)
	local time = Gunsmith.perk(player, gun, 2) == "Scorch" and P.Scorch.Time or c.Time
	Elements.ignite(player, gun, zombie, amount * share / time)
end

-- a hit landed: zombie = its model, amount = the hit's damage before the body-zone multiplier, head = a headshot
function Elements.hit(player: Player, gun: string, zombie: Model?, amount: number, head: boolean?)
	local el = Elements.of(player, gun)
	local hum = el and alive(zombie)
	if not hum or not zombie then
		return
	end
	if el == "Ice" then
		Elements.chill(zombie, player, gun)
	elseif el == "Electric" then
		arc(player, gun, zombie, amount)
	elseif el == "Fire" then
		Elements.burn(player, gun, zombie, amount)
	end
	Perks.hit(player, gun, zombie, amount)
	if alive(zombie) then
		Perks3.hit(player, gun, zombie, amount, head, el)
	end
end

-- a blade's killing blow (Services/Combat): most melee hits kill outright, so nothing is left to burn / chill / arc from.
-- The element jumps off the body onto the zombies beside it instead, and the kill perks count it as burning / frozen.
local felledAt = {} -- player -> os.clock() of the last burst (Shatter / Absolute Zero)
Players.PlayerRemoving:Connect(function(p)
	felledAt[p] = nil
end)
function Elements.felled(player: Player, gun: string, zombie: Model, amount: number, head: boolean?)
	local el, part = Elements.of(player, gun), body(zombie)
	if not el or not part then
		return
	end
	local c = Vault.Melee.Felled
	local beside = Elements.near(part.Position, c.Radius, { [zombie] = true }, c.Max)
	local third = Gunsmith.perk(player, gun, 3)
	if el == "Electric" then
		arc(player, gun, zombie, amount)
	elseif el == "Fire" then
		local heat = third == "Cinder" and head and Vault.Perk3.Cinder.Heat or 1
		for _, z in beside do
			Elements.burn(player, gun, z, amount * heat)
		end
		Perks3.inferno(player, gun, zombie, part.Position)
	elseif el == "Ice" then
		for _, z in beside do
			Elements.chill(z, player, gun, c.Chill)
		end
		if os.clock() - (felledAt[player] or 0) >= c.Gap then
			felledAt[player] = os.clock()
			if Gunsmith.perk(player, gun, 2) == "Shatter" then
				Perks.shatter(player, gun, zombie, part.Position)
			end
			if Perks3.marks(player, gun) then
				Perks3.zero(player, gun, zombie, part.Position)
			end
		end
	end
	Perks.hit(player, gun, zombie, amount) -- (Overcharge counts it, Napalm spills where it stood)
	if third == "Permafrost" then
		Perks3.hit(player, gun, zombie, amount, head, el)
	end
end

-- Wildfire: a burning zombie lights its neighbours (not burning yet) once per Tick, Depth jumps from the first one
local function spread(zombie: Model, b, part: BasePart, t: number)
	local w = P.Wildfire
	if not b.wild or b.depth >= w.Depth or t < (b.spreadAt or 0) then
		return
	end
	b.spreadAt = t + w.Tick
	local skip = {}
	for z in burning do
		skip[z] = true
	end
	for _, z in Elements.near(part.Position, w.Radius, skip, 3) do
		local to = body(z)
		if to then
			Elements.ignite(b.by, b.gun, z, b.dps, b.depth + 1)
			Remotes.get("ZombieFX"):FireAllClients({ kind = "Wildfire", from = part, to = to })
		end
	end
end

-- slow + burn ticks, 10 a second
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	local t = now()
	for zombie, s in chilled do
		local hum = alive(zombie)
		local untilT = zombie:GetAttribute("ChillUntil") or 0
		local root = zombie.Parent and body(zombie)
		if root then
			s.pos = root.Position
		end
		if not hum or t >= untilT then
			-- died frozen with a Shatter mark: it bursts (Services/ElementPerks)
			if not hum and (zombie:GetAttribute("ShatterUntil") or 0) > t and s.pos then
				local by = Players:GetPlayerByUserId(zombie:GetAttribute("ShatterBy") or 0)
				local gun = zombie:GetAttribute("ShatterGun")
				zombie:SetAttribute("ShatterUntil", nil)
				if by and type(gun) == "string" then
					Perks.shatter(by, gun, zombie, s.pos)
				end
			end
			if hum and s.applied and math.abs(hum.WalkSpeed - s.applied) < 0.01 then
				hum.WalkSpeed = s.base
			end
			if zombie.Parent then
				zombie:SetAttribute("Chill", nil)
				zombie:SetAttribute("ChillUntil", nil)
			end
			chilled[zombie] = nil
		elseif (not s.boss or s.bossSlow) and (not s.applied or math.abs(hum.WalkSpeed - s.applied) > 0.01) then
			-- first tick, or the brain / a rush set a new speed since: slow that one
			s.base = hum.WalkSpeed
			s.applied = s.base * (s.boss and s.bossSlow or E.Ice.Slow)
			hum.WalkSpeed = s.applied
		end
	end
	for zombie, b in burning do
		local hum = alive(zombie)
		local part = hum and body(zombie)
		-- (ends once the tick due at untilT has landed: Time / Tick ticks, all of them)
		if not hum or not part or b.nextAt > b.untilT + 0.01 or not b.by.Parent then
			if zombie.Parent then
				zombie:SetAttribute("BurnUntil", nil)
				zombie:SetAttribute("Heat", nil)
			end
			burning[zombie] = nil
		elseif t >= b.nextAt then
			b.nextAt += E.Fire.Tick
			local grow = 1
			if b.scorch then
				local k = math.clamp((t - b.start) / b.time, 0, 1)
				grow = 1 + (P.Scorch.Grow - 1) * k
				zombie:SetAttribute("Heat", math.floor(k * 10 + 0.5) / 10)
			end
			local before = hum.Health
			local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			Damage.apply(b.by, part, b.dps * grow * E.Fire.Tick / TORSO, "burn", part.Position,
				side.Magnitude > 0.01 and side.Unit or Vector3.xAxis, nil, 100)
			Elements.credit(b.by, b.gun, hum, before, zombie, "burn")
			if alive(zombie) then
				spread(zombie, b, part, t)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	arcAt[p] = nil
end)

Perks.bind(Elements)
Perks3.bind(Elements)
return Elements
