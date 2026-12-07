-- Vault Cell tier I element effects on hits (user 2026-12-07; numbers in Config/VaultCell Effects). Services/Combat calls
-- Elements.hit after every bullet / area / melee hit from a gun with an element (attr Element_<gun>, Cell_<gun> >= 1).
--   Ice: chill stacks (zombie attrs Chill = stacks, ChillUntil) slow it; Stacks in a row freeze it solid (FrozenUntil +
--     StunnedUntil: Zombie/Brain stands it still). Bosses: chill look only, never slowed or frozen.
--   Electric: the hit arcs to the nearest other zombie for Share of it (ZombieFX { kind = "Arc" } draws it).
--   Fire: the zombie burns (attr BurnUntil) for Share of the hit over Time s, ticked here (Damage kind "burn").
--   Metal: armourMult (Damage.apply lets Armour x as much through the vest / helmet); the extra pierce is in the cfg.
-- Client looks: FX/ElementFX (tracers, impacts, arcs), World/ElementStatus (frost, ice shell, flames on bodies).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local ZombieCfg = require(ReplicatedStorage.Shared.Config.Zombies)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Damage = require(script.Parent.Parent.Zombie.Damage)

local E = Vault.Effects
local TORSO = ZombieCfg.HitMult.Torso

local Elements = {
	onKill = nil :: ((Player, string) -> ())?, -- Services/Combat: gun kill credit (levels) for arc / burn kills
}

local chilled = {} -- zombie -> { base, applied, stackAt } (slowed by this module)
local burning = {} -- zombie -> { dps, untilT, by, gun, nextAt }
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

-- the element on a player's gun, nil when it has none
function Elements.of(player: Player, gun: string): string?
	local tier, el = Gunsmith.vault(player, gun)
	return tier >= 1 and el or nil
end

-- how much more armour lets through for this gun (Damage.apply's armour)
function Elements.armour(player: Player, gun: string): number?
	return Elements.of(player, gun) == "Metal" and E.Metal.Armour or nil
end

local function credit(player: Player, gun: string, hum: Humanoid, before: number)
	if before > 0 and hum.Health <= 0 and Elements.onKill then
		Elements.onKill(player, gun)
	end
end

local function chill(zombie: Model, hum: Humanoid)
	local t = now()
	local s = chilled[zombie]
	if s and t - s.stackAt < 0.1 then
		return -- one stack per shot (a shotgun's pellets land together)
	end
	if (zombie:GetAttribute("FrozenUntil") or 0) > t then
		return
	end
	local c = E.Ice
	local stacks = ((zombie:GetAttribute("ChillUntil") or 0) > t and zombie:GetAttribute("Chill") or 0) + 1
	local boss = zombie:GetAttribute("Boss") ~= nil
	if not s then
		s = { stackAt = t }
		chilled[zombie] = s
	end
	s.stackAt = t
	s.boss = boss
	if stacks >= c.Stacks and not boss and t >= (zombie:GetAttribute("FreezeReady") or 0) then
		zombie:SetAttribute("FrozenUntil", t + c.FreezeTime)
		zombie:SetAttribute("FreezeReady", t + c.FreezeTime + c.Cooldown)
		zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil") or 0, t + c.FreezeTime))
		zombie:SetAttribute("Chill", nil)
		zombie:SetAttribute("ChillUntil", t + c.FreezeTime + c.ChillTime) -- thaws into a chill
		return
	end
	zombie:SetAttribute("Chill", math.min(stacks, c.Stacks))
	zombie:SetAttribute("ChillUntil", t + c.ChillTime)
end

local function arc(player: Player, gun: string, zombie: Model, amount: number)
	local c = E.Electric
	local clock = os.clock()
	if clock - (arcAt[player] or 0) < c.Gap then
		return
	end
	local from = body(zombie)
	local folder = zombie.Parent
	if not from or not folder then
		return
	end
	local best, bestD = nil, c.Range
	for _, z in folder:GetChildren() do
		if z ~= zombie and z:IsA("Model") and alive(z) then
			local r = z:FindFirstChild("HumanoidRootPart")
			local d = r and (r.Position - from.Position).Magnitude
			if d and d < bestD then
				best, bestD = z, d
			end
		end
	end
	local to = best and body(best)
	if not to then
		return
	end
	arcAt[player] = clock
	Remotes.get("ZombieFX"):FireAllClients({ kind = "Arc", from = from, to = to, a = zombie, b = best })
	local hum = alive(best) :: Humanoid
	local before = hum.Health
	local dir = (to.Position - from.Position)
	Damage.apply(player, to, amount * c.Share / TORSO, "arc", to.Position, dir.Magnitude > 0.01 and dir.Unit or Vector3.zAxis, nil,
		Elements.armour(player, gun))
	credit(player, gun, hum, before)
end

local function burn(player: Player, gun: string, zombie: Model, amount: number)
	local c = E.Fire
	local share = c.Share * (zombie:GetAttribute("Boss") and c.BossShare or 1)
	local dps = amount * share / c.Time
	local t = now()
	local b = burning[zombie]
	if b then
		b.dps = math.max(b.dps, dps)
		b.by, b.gun = player, gun
	else
		b = { dps = dps, by = player, gun = gun, nextAt = t + c.Tick }
		burning[zombie] = b
	end
	b.untilT = t + c.Time
	zombie:SetAttribute("BurnUntil", b.untilT)
end

-- a hit landed: zombie = its model, amount = the hit's damage before the body-zone multiplier
function Elements.hit(player: Player, gun: string, zombie: Model?, amount: number)
	local el = Elements.of(player, gun)
	local hum = el and alive(zombie)
	if not hum or not zombie then
		return
	end
	if el == "Ice" then
		chill(zombie, hum)
	elseif el == "Electric" then
		arc(player, gun, zombie, amount)
	elseif el == "Fire" then
		burn(player, gun, zombie, amount)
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
		if not hum or t >= untilT then
			if hum and s.applied and math.abs(hum.WalkSpeed - s.applied) < 0.01 then
				hum.WalkSpeed = s.base
			end
			if zombie.Parent then
				zombie:SetAttribute("Chill", nil)
				zombie:SetAttribute("ChillUntil", nil)
			end
			chilled[zombie] = nil
		elseif not s.boss and (not s.applied or math.abs(hum.WalkSpeed - s.applied) > 0.01) then
			-- first tick, or the brain / a rush set a new speed since: slow that one
			s.base = hum.WalkSpeed
			s.applied = s.base * E.Ice.Slow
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
			end
			burning[zombie] = nil
		elseif t >= b.nextAt then
			b.nextAt += E.Fire.Tick
			local before = hum.Health
			local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			Damage.apply(b.by, part, b.dps * E.Fire.Tick / TORSO, "burn", part.Position, side.Magnitude > 0.01 and side.Unit or Vector3.xAxis,
				nil, 100)
			credit(b.by, b.gun, hum, before)
		end
	end
end)

game:GetService("Players").PlayerRemoving:Connect(function(p)
	arcAt[p] = nil
end)

return Elements
