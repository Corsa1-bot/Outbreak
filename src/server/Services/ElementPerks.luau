-- Vault Cell tier II perks that are new actions (user 2026-12-08; numbers Config/VaultCell Perk2). The ones that change a
-- tier I effect (DeepFreeze, Chain, Scorch, Wildfire) are in Services/Elements, the stat ones (Tungsten, HeavyMag) in
-- Shared/Modules/Gunsmith.vaultApply. Each fires one ZombieFX event that FX/PerkFX draws.
--   Shatter: a zombie frozen by a Shatter gun that dies frozen bursts (Elements' chill loop calls shatter).
--   FrostNova: any reload (Services/Combat.onReload calls reload) blasts a ring of frost round the player (user
--     2026-12-09: not only an empty mag), once per Cooldown s.
--   Overcharge: every Hits-th hit (once per shot) discharges a lightning blast; player attr Charge_<gun> = 0-1 builds.
--   Static: zombies near a player holding the gun get zapped, stunned and pushed off.
--   Napalm: hits drop burning fuel on the floor under the zombie; zombies standing in it burn.
--   Ricochet: a shot that hits the map (Services/Combat.onFire calls ricochet) bounces into the nearest zombie in sight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local P = Vault.Perk2
local ElementPerks = {}
local El -- Services/Elements (bind: it requires this module)

local charge = {} -- player -> { [gun] = hits, at = os.clock() of the last counted hit }
local CHARGE_HOLD = 3
local napalmAt = {} -- player -> os.clock()
local novaAt = {} -- player -> os.clock()
local ricoAt = {} -- player -> os.clock()
local zapAt = {} -- zombie -> os.clock() of its last Static zap
local puddles = {} -- { pos, r, untilT, by, gun, amount }

local function fx(data)
	Remotes.get("ZombieFX"):FireAllClients(data)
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

function ElementPerks.bind(elements)
	El = elements
end

-- Shatter: the frozen body bursts: Share of its max health (<= Max) to everyone within Radius + Chill stacks
function ElementPerks.shatter(player: Player, gun: string, zombie: Model, pos: Vector3)
	local c = P.Shatter
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local amount = math.min((hum and hum.MaxHealth or 100) * c.Share, c.Max)
	local hit = {}
	for _, z in El.near(pos, c.Radius, { [zombie] = true }, 10) do
		local part = El.body(z)
		if part then
			table.insert(hit, part)
		end
		El.hurt(player, gun, z, amount, "shatter", pos)
		if El.alive(z) then
			El.chill(z, player, gun, c.Chill)
		end
	end
	fx({ kind = "Shatter", pos = pos, radius = c.Radius, targets = hit })
end

-- Frost Nova: a reload blasts frost round the player
function ElementPerks.reload(player: Player, gun: string)
	if Gunsmith.perk(player, gun, 2) ~= "FrostNova" then
		return
	end
	local c = P.FrostNova
	local clock = os.clock()
	if clock - (novaAt[player] or -math.huge) < c.Cooldown then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	novaAt[player] = clock
	local pos = root.Position
	local amount = gunDamage(player, gun) * c.Damage
	for _, z in El.near(pos, c.Radius, nil, 16) do
		local zr = z:FindFirstChild("HumanoidRootPart")
		local close = zr and (zr.Position - pos).Magnitude <= c.FreezeRadius
		El.hurt(player, gun, z, amount * (close and 1 or 0.6), "frost", pos)
		if El.alive(z) then
			if close then
				El.freeze(z, nil, player, gun)
			else
				El.chill(z, player, gun, 2)
			end
		end
	end
	fx({ kind = "Nova", pos = pos, radius = c.Radius, freeze = c.FreezeRadius })
end

-- Overcharge: the Hits-th hit discharges a lightning blast round the struck zombie
local function overcharge(player: Player, gun: string, zombie: Model, amount: number)
	local c = P.Overcharge
	local st = charge[player] or {}
	charge[player] = st
	local clock = os.clock()
	if clock - (st.at or 0) < 0.05 then
		return -- one count per shot (pellets / pierces land together)
	end
	st.at = clock
	st[gun] = (st[gun] or 0) + 1
	if st[gun] < c.Hits then
		player:SetAttribute("Charge_" .. gun, st[gun] / c.Hits)
		return
	end
	st[gun] = 0
	player:SetAttribute("Charge_" .. gun, 0)
	local centre = El.body(zombie)
	if not centre then
		return
	end
	local pos = centre.Position
	local targets = {}
	local t = workspace:GetServerTimeNow()
	for i, z in El.near(pos, c.Radius, nil, 12) do
		local part = El.body(z)
		if part and i <= c.Arcs + 1 then
			table.insert(targets, part)
		end
		El.hurt(player, gun, z, amount * c.Mult * (z == zombie and 1 or 0.7), "arc", pos)
		if El.alive(z) and z:GetAttribute("Boss") == nil then
			z:SetAttribute("StunnedUntil", math.max(z:GetAttribute("StunnedUntil") or 0, t + c.Stun))
		end
	end
	fx({ kind = "Discharge", pos = pos, radius = c.Radius, targets = targets })
end

-- Napalm: burning fuel on the floor under the zombie
local function napalm(player: Player, gun: string, zombie: Model, amount: number)
	local c = P.Napalm
	local clock = os.clock()
	if clock - (napalmAt[player] or -math.huge) < c.Gap then
		return
	end
	local root = zombie:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local down = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), mapParams())
	if not down then
		return
	end
	napalmAt[player] = clock
	local mine = 0
	for i = #puddles, 1, -1 do
		if puddles[i].by == player then
			mine += 1
			if mine >= c.Max then
				table.remove(puddles, i)
			end
		end
	end
	table.insert(puddles, { pos = down.Position, r = c.Radius, untilT = clock + c.Life, by = player, gun = gun, amount = amount * c.Share })
	fx({ kind = "Napalm", pos = down.Position, normal = down.Normal, radius = c.Radius, life = c.Life })
end

-- a hit from a tier II gun (after the tier I effect)
function ElementPerks.hit(player: Player, gun: string, zombie: Model, amount: number)
	local perk = Gunsmith.perk(player, gun, 2)
	if perk == "Overcharge" then
		overcharge(player, gun, zombie, amount)
	elseif perk == "Napalm" then
		napalm(player, gun, zombie, amount)
	end
end

-- Ricochet: a shot into the map bounces to the nearest zombie it can see from there
function ElementPerks.ricochet(player: Player, gun: string, origin: Vector3, dir: Vector3, hitPos: Vector3, range: number)
	if Gunsmith.perk(player, gun, 2) ~= "Ricochet" then
		return
	end
	local c = P.Ricochet
	local clock = os.clock()
	local to = hitPos - origin
	if clock - (ricoAt[player] or -math.huge) < c.Gap or to.Magnitude > range or to.Magnitude < 1 or to.Unit:Dot(dir) < 0.97 then
		return
	end
	local params = mapParams()
	if workspace:Raycast(origin, to * 0.97, params) then
		return -- (the wall it claims to hit must be the first thing on the line)
	end
	local from = hitPos - dir * 0.3
	for _, z in El.near(from, c.Range, nil, 6) do
		local part = El.body(z)
		if part and not workspace:Raycast(from, part.Position - from, params) then
			ricoAt[player] = clock
			fx({ kind = "Ricochet", from = from, to = part })
			local per = Gunsmith.cfg(player, gun).Damage * c.Share -- (one pellet's worth)
			El.hurt(player, gun, z, per, "bullet", from)
			El.hit(player, gun, z, per)
			return
		end
	end
end

-- Shard Throw (the melee Ricochet): a swing lets a shard fly at the nearest zombie ahead it can see
function ElementPerks.shard(player: Player, key: string, from: Vector3, look: Vector3)
	if Gunsmith.perk(player, key, 2) ~= "Ricochet" then
		return
	end
	local c = Vault.Melee.Ricochet
	local clock = os.clock()
	if clock - (ricoAt[player] or -math.huge) < c.Gap then
		return
	end
	local params = mapParams()
	from += look * 1.5
	for _, z in El.near(from, c.Range, nil, 16) do
		local part = El.body(z)
		local to = part and part.Position - from
		-- (not the one the blade is about to land on)
		if to and to.Magnitude > 5 and (to * Vector3.new(1, 0, 1)).Unit:Dot(look) > 0.75 and not workspace:Raycast(from, to, params) then
			ricoAt[player] = clock
			fx({ kind = "Ricochet", from = from, to = part })
			local per = Gunsmith.cfg(player, key).Damage * c.Share
			El.hurt(player, key, z, per, "bullet", from)
			El.hit(player, key, z, per)
			return
		end
	end
end

-- Static field + napalm puddles, 4 times a second
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < P.Static.Tick then
		return
	end
	acc = 0
	local clock = os.clock()
	local t = workspace:GetServerTimeNow()
	local s = P.Static
	for _, player in Players:GetPlayers() do
		local gun = KnifeSlot.real(player)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if type(gun) == "string" and root and hum and hum.Health > 0 and not player:GetAttribute("Downed")
			and Gunsmith.perk(player, gun, 2) == "Static" then
			for _, z in El.near(root.Position, s.Radius, nil, 4) do
				if clock - (zapAt[z] or 0) >= s.Cooldown then
					zapAt[z] = clock
					local part, zr = El.body(z), z:FindFirstChild("HumanoidRootPart")
					fx({ kind = "Static", from = root, to = part })
					El.hurt(player, gun, z, gunDamage(player, gun) * s.Share, "arc", root.Position)
					if El.alive(z) and zr and z:GetAttribute("Boss") == nil then
						z:SetAttribute("StunnedUntil", math.max(z:GetAttribute("StunnedUntil") or 0, t + s.Stun))
						El.shove(z, zr.Position - root.Position, s.Push)
					end
				end
			end
		end
	end
	for i = #puddles, 1, -1 do
		local pd = puddles[i]
		if clock >= pd.untilT or not pd.by.Parent then
			table.remove(puddles, i)
		else
			for _, z in El.near(pd.pos, pd.r + 1.5) do
				local zr = z:FindFirstChild("HumanoidRootPart")
				if zr and math.abs(zr.Position.Y - pd.pos.Y) < 5
					and ((zr.Position - pd.pos) * Vector3.new(1, 0, 1)).Magnitude <= pd.r then
					El.burn(pd.by, pd.gun, z, pd.amount)
				end
			end
		end
	end
	for z in zapAt do
		if not z.Parent then
			zapAt[z] = nil
		end
	end
	-- Overcharge: the charge drains after CHARGE_HOLD s without a hit (it crackled on the muzzle forever, review 2026-12-08)
	for p, st in charge do
		if clock - (st.at or 0) > CHARGE_HOLD then
			for gun, n in st do
				if type(n) == "number" and gun ~= "at" and n > 0 then
					st[gun] = 0
					p:SetAttribute("Charge_" .. gun, nil)
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	charge[p], napalmAt[p], novaAt[p], ricoAt[p] = nil, nil, nil, nil
end)

return ElementPerks
