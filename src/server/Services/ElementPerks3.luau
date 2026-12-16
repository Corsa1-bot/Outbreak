-- Vault Cell tier III perks (user 2026-12-09: "implement tier III going by same rules we did for tier2"; numbers in
-- Config/VaultCell Perk3). Each builds on its element's tier I effect and whatever tier II perk the gun has; every tier
-- III also lifts the base stats again (Config/VaultCell Tier3, Shared/Modules/Gunsmith). Services/Elements calls in:
--   kill (Elements.killed: every gun / perk kill), hit (Elements.hit), shot (Services/Combat.onFire, once per shot),
--   downed (Services/Combat: a player goes down), tesla (Elements' tier I arc), titan / armour (Combat / Elements).
-- Each fires one ZombieFX event that FX/PerkFX3 draws.
--   AbsoluteZero: a zombie frozen by the gun (attrs ZeroUntil / ZeroBy / ZeroGun) that dies frozen freezes its
--     neighbours with a cold burst; they carry the mark, so a frozen crowd goes down in a cascade.
--   CryoLance: every Every-th shot is an ice lance down the line: pierces, hurts, chills.
--   Permafrost: hits leave ice on the floor; zombies on it gather chill stacks (and freeze).
--   Storm: a kill can call a lightning strike on the body a moment later (damage + stun round it).
--   Tesla: the tier I arc hits harder and stuns what it hits; bosses flinch (attr Jolt, Zombie/Boss).
--   Dynamo: an arc kill puts a round back in the mag, at most once per Gap s (user 2026-12-09: "nerf it a bit ... they
--     will have infinite ammo"), never over a full mag.
--   Inferno: a zombie that dies burning (from this gun's burn) explodes: blast + sets the crowd round it alight.
--   Cinder: a headshot sets the zombie burning at full heat at once (Heat 1 look).
--   Phoenix: once a round, going down sets off a fire nova round the player.
--   Juggernaut: hits stagger zombies (a short stun) and knock them back.
--   Shrapnel: kills spray shrapnel into the zombies round the body.
--   Titan: bosses take Boss x, armoured zombies Armour x, and vests / helmets let everything through.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local ZombieCfg = require(ReplicatedStorage.Shared.Config.Zombies)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local P = Vault.Perk3
local Perks3 = {
	magSize = nil :: ((Player, string) -> number)?, -- Services/Combat.magSize (Dynamo's cap)
}
local El -- Services/Elements (bind: it requires this module)

local shots = {} -- player -> { [gun] = shots since the last lance }
local permaAt, stormAt, dynamoAt, infernoAt, shrapAt, titanAt = {}, {}, {}, {}, {}, {}
local phoenixRound = {} -- player -> the round their Phoenix went off in
local juggAt = {} -- zombie -> os.clock() of its last stagger
local patches = {} -- Permafrost: { pos, r, untilT, by, gun }

local function fx(data)
	Remotes.get("ZombieFX"):FireAllClients(data)
end

local function perk(player: Player, gun: string): string?
	return Gunsmith.perk(player, gun, 3)
end

local function mapParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local map = workspace:FindFirstChild("Map")
	params.FilterDescendantsInstances = { map or workspace.Terrain, workspace.Terrain }
	params.RespectCanCollide = true
	return params
end

local function gunDamage(player: Player, gun: string): number
	local cfg = Gunsmith.cfg(player, gun)
	return (type(cfg) == "table" and cfg.Damage or 20) * (type(cfg) == "table" and cfg.Pellets or 1)
end

local function gap(map, key, t: number): boolean
	local clock = os.clock()
	if clock - (map[key] or -math.huge) < t then
		return false
	end
	map[key] = clock
	return true
end

function Perks3.bind(elements)
	El = elements
end

----------------------------------------------------------------------------------------------------------------------
-- Absolute Zero: the frozen body's cold takes the zombies round it (Elements.killed, whoever landed the kill)
function Perks3.zero(player: Player, gun: string, zombie: Model, pos: Vector3)
	local c = P.AbsoluteZero
	local hit = {}
	local amount = gunDamage(player, gun) * c.Damage
	for _, z in El.near(pos, c.Radius, { [zombie] = true }, c.Max) do
		local part = El.body(z)
		if part then
			table.insert(hit, part)
		end
		El.hurt(player, gun, z, amount, "frost", pos)
		if El.alive(z) and z:GetAttribute("Boss") == nil then
			El.freeze(z, c.FreezeTime, player, gun) -- (marks it too: the cascade)
		elseif El.alive(z) then
			El.chill(z, player, gun, 2)
		end
	end
	fx({ kind = "Zero", pos = pos, radius = c.Radius, targets = hit })
end

-- the mark a freeze by an Absolute Zero gun leaves (Elements.freeze)
function Perks3.marks(player: Player?, gun: string?): boolean
	return player ~= nil and gun ~= nil and perk(player, gun) == "AbsoluteZero"
end

-- Inferno: a body that dies burning from this gun's burn explodes
function Perks3.inferno(player: Player, gun: string, zombie: Model, pos: Vector3)
	if perk(player, gun) ~= "Inferno" or not gap(infernoAt, player, P.Inferno.Gap) then
		return
	end
	local c = P.Inferno
	local amount = gunDamage(player, gun) * c.Damage
	for _, z in El.near(pos, c.Radius, { [zombie] = true }, 10) do
		local boss = z:GetAttribute("Boss") ~= nil
		El.hurt(player, gun, z, amount * (boss and c.BossShare or 1), "blast", pos)
		if El.alive(z) then
			El.burn(player, gun, z, amount)
		end
	end
	fx({ kind = "Inferno", pos = pos, radius = c.Radius })
end

-- a kill by this gun (any way: bullet, blast, knife, arc, burn, perk): info = { pos, kind, head, frozen }
function Perks3.kill(player: Player, gun: string, zombie: Model, info)
	local id = perk(player, gun)
	if not id then
		return
	end
	local pos = info.pos
	if id == "Storm" then
		local c = P.Storm
		if math.random() >= c.Chance or not gap(stormAt, player, c.Gap) then
			return
		end
		local floor = workspace:Raycast(pos, Vector3.new(0, -12, 0), mapParams())
		local at = floor and floor.Position or pos
		fx({ kind = "Storm", pos = at, radius = c.Radius, delay = c.Delay })
		task.delay(c.Delay, function()
			if not player.Parent then
				return
			end
			local t = workspace:GetServerTimeNow()
			local amount = gunDamage(player, gun) * c.Damage
			for _, z in El.near(at, c.Radius, nil, 10) do
				El.hurt(player, gun, z, amount, "arc", at)
				if El.alive(z) and z:GetAttribute("Boss") == nil then
					z:SetAttribute("StunnedUntil", math.max(z:GetAttribute("StunnedUntil") or 0, t + c.Stun))
				end
			end
		end)
	elseif id == "Dynamo" then
		if info.kind == "arc" and KnifeSlot.isBlade(gun) then
			-- a blade has no magazine: the arc's charge goes into the next hit (Services/Combat), the Ripsaw's into its tank
			if KnifeSlot.real(player) ~= gun or not gap(dynamoAt, player, P.Dynamo.Gap) then
				return
			end
			local cfg = Gunsmith.cfg(player, gun)
			if cfg.Fuel then
				player:SetAttribute("Fuel_" .. gun, math.min(cfg.Fuel, (player:GetAttribute("Fuel_" .. gun) or 0) + Vault.Melee.Dynamo.Fuel))
			else
				player:SetAttribute("Surge_" .. gun, true)
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				fx({ kind = "Dynamo", from = pos, to = root, shooter = player })
			end
			return
		end
		if info.kind ~= "arc" or player:GetAttribute("Weapon") ~= gun or player:GetAttribute("Reloading") then
			return
		end
		local mag = player:GetAttribute("Mag") or 0
		local size = Perks3.magSize and Perks3.magSize(player, gun) or math.huge
		if mag >= size or not gap(dynamoAt, player, P.Dynamo.Gap) then
			return
		end
		player:SetAttribute("Mag", math.min(size, mag + P.Dynamo.Rounds))
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local part = El.body(zombie)
		if root and part then
			fx({ kind = "Dynamo", from = pos, to = root, shooter = player })
		end
	elseif id == "Shrapnel" then
		local c = P.Shrapnel
		if not gap(shrapAt, player, c.Gap) then
			return
		end
		local hit = {}
		local amount = gunDamage(player, gun) * c.Damage
		for _, z in El.near(pos, c.Radius, { [zombie] = true }, c.Max) do
			local part = El.body(z)
			if part then
				table.insert(hit, part)
			end
			El.hurt(player, gun, z, amount, "shrapnel", pos)
		end
		fx({ kind = "Shrapnel", pos = pos, targets = hit })
	end
end

----------------------------------------------------------------------------------------------------------------------
-- a hit from a tier III gun (after the tier I + II effects); head = the server's headshot call
function Perks3.hit(player: Player, gun: string, zombie: Model, amount: number, head: boolean?, el: string?)
	local id = perk(player, gun)
	if not id then
		return
	end
	if id == "Permafrost" then
		local c = P.Permafrost
		local root = zombie:FindFirstChild("HumanoidRootPart")
		if not root or not gap(permaAt, player, c.Gap) then
			return
		end
		local down = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), mapParams())
		if not down then
			return
		end
		local mine = 0
		for i = #patches, 1, -1 do
			if patches[i].by == player then
				mine += 1
				if mine >= c.Max then
					table.remove(patches, i)
				end
			end
		end
		table.insert(patches, { pos = down.Position, r = c.Radius, untilT = os.clock() + c.Life, by = player, gun = gun, next = 0 })
		fx({ kind = "Permafrost", pos = down.Position, normal = down.Normal, radius = c.Radius, life = c.Life })
	elseif id == "Cinder" then
		if not head or el ~= "Fire" or not El.alive(zombie) then
			return
		end
		local f = Vault.Effects.Fire
		El.ignite(player, gun, zombie, amount * f.Share / f.Time * P.Cinder.Heat)
		zombie:SetAttribute("Heat", 1)
		local h = zombie:FindFirstChild("Head") or El.body(zombie)
		if h then
			fx({ kind = "Cinder", part = h })
		end
	elseif id == "Juggernaut" then
		local c = P.Juggernaut
		local zr = zombie:FindFirstChild("HumanoidRootPart")
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not zr or not root or zombie:GetAttribute("Boss") ~= nil or not gap(juggAt, zombie, c.Gap) then
			return
		end
		local t = workspace:GetServerTimeNow()
		zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil") or 0, t + c.Stun))
		local away = (zr.Position - root.Position) * Vector3.new(1, 0, 1)
		El.shove(zombie, away, c.Push)
		local part = El.body(zombie)
		if part then
			fx({ kind = "Stagger", part = part, dir = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis })
		end
	end
end

-- Cryo Lance: every Every-th shot of the gun (Combat.onFire, once per trigger pull of a pellet gun)
function Perks3.shot(player: Player, gun: string, origin: Vector3, dir: Vector3)
	if perk(player, gun) ~= "CryoLance" then
		return
	end
	local c = P.CryoLance
	local st = shots[player] or {}
	shots[player] = st
	st[gun] = (st[gun] or 0) + 1
	if st[gun] < c.Every then
		player:SetAttribute("Lance_" .. gun, st[gun] == c.Every - 1 or nil) -- (the next one is a lance: the gun frosts over)
		return
	end
	st[gun] = 0
	player:SetAttribute("Lance_" .. gun, nil)
	dir = dir.Unit
	local wall = workspace:Raycast(origin, dir * c.Length, mapParams())
	local len = wall and (wall.Position - origin).Magnitude or c.Length
	local list = {}
	for _, z in El.near(origin + dir * len * 0.5, len * 0.5 + c.Width, nil, 40) do
		local part = El.body(z)
		if part then
			local off = part.Position - origin
			local along = off:Dot(dir)
			if along > 0 and along <= len and (off - dir * along).Magnitude <= c.Width then
				table.insert(list, { z = z, part = part, along = along })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.along < b.along
	end)
	local hit = {}
	local amount = gunDamage(player, gun) * c.Damage
	for i, e in list do
		if i > c.Max then
			break
		end
		table.insert(hit, e.part)
		El.hurt(player, gun, e.z, amount, "frost", origin)
		if El.alive(e.z) then
			El.chill(e.z, player, gun, c.Chill)
		end
	end
	fx({ kind = "Lance", from = origin, to = origin + dir * len, wall = wall and wall.Normal or nil, targets = hit,
		shooter = player })
end

-- Tesla Core: the tier I arc landing on `zombie` (Elements' arc): the damage multiplier; stuns it, a boss flinches
function Perks3.tesla(player: Player, gun: string, zombie: Model): number
	if perk(player, gun) ~= "Tesla" then
		return 1
	end
	local c = P.Tesla
	local t = workspace:GetServerTimeNow()
	if zombie:GetAttribute("Boss") ~= nil then
		if t >= (zombie:GetAttribute("JoltReady") or 0) then
			zombie:SetAttribute("JoltReady", t + c.BossGap)
			zombie:SetAttribute("Jolt", true) -- (Zombie/Boss: a hit reaction)
		end
	else
		zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil") or 0, t + c.Stun))
	end
	local part = El.body(zombie)
	if part then
		fx({ kind = "Tesla", part = part, time = zombie:GetAttribute("Boss") ~= nil and 0.4 or c.Stun })
	end
	return c.Mult
end

-- Titan: the damage multiplier on this zombie (bosses / armoured types), + the heavy impact look
function Perks3.titan(player: Player, gun: string, zombie: Model?, pos: Vector3?): number
	if not zombie or perk(player, gun) ~= "Titan" then
		return 1
	end
	local c = P.Titan
	local t = ZombieCfg.Types[zombie.Name]
	local m = zombie:GetAttribute("Boss") ~= nil and c.Boss or (t and (t.Armour or t.Helmet)) and c.Armour or 1
	if m > 1 and typeof(pos) == "Vector3" and gap(titanAt, player, 0.1) then
		fx({ kind = "Titan", pos = pos, part = El.body(zombie) })
	end
	return m
end

function Perks3.armour(player: Player, gun: string): number?
	return perk(player, gun) == "Titan" and 100 or nil
end

-- Phoenix: going down, once a round: a fire nova round the player
function Perks3.downed(player: Player)
	if not player:GetAttribute("Downed") then
		return
	end
	local gun
	for _, g in { player:GetAttribute("Slot1") or "", player:GetAttribute("Slot2") or "", KnifeSlot.key(player) } do
		if type(g) == "string" and g ~= "" and perk(player, g) == "Phoenix" then
			gun = g
			break
		end
	end
	local round = workspace:GetAttribute("Round") or 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not gun or not root or phoenixRound[player] == round then
		return
	end
	phoenixRound[player] = round
	local c = P.Phoenix
	local pos = root.Position
	local amount = gunDamage(player, gun) * c.Damage
	for _, z in El.near(pos, c.Radius, nil, 24) do
		local zr = z:FindFirstChild("HumanoidRootPart")
		local boss = z:GetAttribute("Boss") ~= nil
		El.hurt(player, gun, z, amount * (boss and c.BossShare or 1), "blast", pos)
		if El.alive(z) then
			El.burn(player, gun, z, amount)
			if zr then
				El.shove(z, zr.Position - pos, c.Push)
			end
		end
	end
	fx({ kind = "Phoenix", pos = pos, radius = c.Radius, who = root })
end

----------------------------------------------------------------------------------------------------------------------
-- Permafrost patches: zombies standing on the ice gather a chill stack every Tick
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	local clock = os.clock()
	local c = P.Permafrost
	for i = #patches, 1, -1 do
		local pd = patches[i]
		if clock >= pd.untilT or not pd.by.Parent then
			table.remove(patches, i)
		elseif clock >= pd.next then
			pd.next = clock + c.Tick
			for _, z in El.near(pd.pos, pd.r + 1.5) do
				local zr = z:FindFirstChild("HumanoidRootPart")
				if zr and math.abs(zr.Position.Y - pd.pos.Y) < 5
					and ((zr.Position - pd.pos) * Vector3.new(1, 0, 1)).Magnitude <= pd.r then
					El.chill(z, pd.by, pd.gun, 1)
				end
			end
		end
	end
	for z in juggAt do
		if not z.Parent then
			juggAt[z] = nil
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	shots[p], permaAt[p], stormAt[p], dynamoAt[p], infernoAt[p], shrapAt[p], titanAt[p], phoenixRound[p] =
		nil, nil, nil, nil, nil, nil, nil, nil
end)

return Perks3
