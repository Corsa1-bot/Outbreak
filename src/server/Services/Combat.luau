-- Weapon remotes: checks the client's shots and stabs, ammo, reload and slot changes.
-- Two gun slots (attrs Slot1/Slot2) + knife. Mag/Reserve are the held gun's ammo; holstered guns keep
-- theirs in Mag_<Gun>/Reserve_<Gun>. Kills with a gun level it up (Kills_<Gun>, Level_<Gun>).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Upgrades = require(script.Parent.Upgrades)
local Damage = require(script.Parent.Parent.Zombie.Damage)
local Gore = require(script.Parent.Parent.Zombie.Gore)
local Rewind = require(script.Parent.Parent.Zombie.Rewind)
local Blast = require(script.Parent.Blast)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Kill = require(ReplicatedStorage.Shared.Modules.Kill)
local ClientLog = require(script.Parent.ClientLog)
local Shootables = require(script.Parent.Shootables)
local Elements = require(script.Parent.Elements)
local ElementPerks = require(script.Parent.ElementPerks)
local ElementPerks3 = require(script.Parent.ElementPerks3)

local Combat = {}
local last = {}
local reloads = {} -- player -> { token, finish = fn, doneAt } of the mag reload running now

-- tell every other client (FX/Others draws it: shots from the shooter's gun, swings as a pose + whoosh)
local function toOthers(player, data)
	local remote = Remotes.get("OthersShot")
	for _, p in game:GetService("Players"):GetPlayers() do
		if p ~= player then
			remote:FireClient(p, data)
		end
	end
end

local function gun(name)
	local cfg = Weapons[name]
	return type(cfg) == "table" and cfg.Mag and cfg or nil
end

-- main-slot melee (Config/Weapons Melee): sits in a gun slot, no ammo; the Ripsaw runs on Fuel_<key>
local function melee(name)
	local cfg = Weapons[name]
	return type(cfg) == "table" and cfg.Melee and cfg or nil
end
local fuelUsed = {} -- player -> os.clock() of the last grind (Regen waits RegenDelay after it)

local function stamp(player, key: string, gap: number): boolean
	local t = last[player] or {}
	last[player] = t
	local now = os.clock()
	if now - (t[key] or 0) < gap then
		return false
	end
	t[key] = now
	return true
end

-- Solid level geometry only (planks and window blockers let bullets through; opened doors stop counting).
-- Group "Shot" skips BulletPass parts (fences, rails, glass, dressing, walls mesh: Modules/BulletPass).
local function mapParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Map.Level1.Structure }
	params.RespectCanCollide = true
	params.CollisionGroup = "Shot"
	return params
end

function Combat.level(player, name: string)
	return Weapons.Levels[player:GetAttribute("Level_" .. name) or 1] or Weapons.Levels[1]
end

-- Upgrade MagAdd/ReserveAdd are pistol-sized (+3 / +40); other guns get the same share of their own.
function Combat.magSize(player, name: string?): number
	name = name or player:GetAttribute("Weapon")
	local cfg = gun(name) and Gunsmith.cfg(player, name) or Weapons.Pistol -- (a fitted extended mag counts)
	local base = math.floor(cfg.Mag * (Combat.level(player, name).Mag or 1))
	return base + math.floor(Upgrades.stat(player, "MagAdd") * cfg.Mag / Weapons.Pistol.Mag + 0.5)
end

function Combat.reserveSize(player, name: string): number
	local cfg = Gunsmith.cfg(player, name) -- (a Vault Cell gun carries more)
	return cfg.Reserve + math.floor(Upgrades.stat(player, "ReserveAdd") * cfg.Reserve / Weapons.Pistol.Reserve + 0.5)
end

function Combat.owns(player, name: string): number?
	for i = 1, Weapons.GunSlots do
		if player:GetAttribute("Slot" .. i) == name then
			return i
		end
	end
	return nil
end

local function ammoOf(player, name)
	if player:GetAttribute("Weapon") == name then
		return player:GetAttribute("Mag") or 0, player:GetAttribute("Reserve") or 0
	end
	return player:GetAttribute("Mag_" .. name) or 0, player:GetAttribute("Reserve_" .. name) or 0
end

local function setAmmo(player, name, mag, reserve)
	if player:GetAttribute("Weapon") == name then
		player:SetAttribute("Mag", mag)
		player:SetAttribute("Reserve", reserve)
	else
		player:SetAttribute("Mag_" .. name, mag)
		player:SetAttribute("Reserve_" .. name, reserve)
	end
end

local function stopReload(player)
	player:SetAttribute("Reloading", false)
	player:SetAttribute("ReloadToken", nil)
	reloads[player] = nil
end

-- Switch the held weapon, parking the old gun's ammo and taking out the new one's.
function Combat.equip(player, name: string)
	local old = player:GetAttribute("Weapon")
	if old == name or (name ~= nil and KnifeSlot.inVault(player, name)) then
		return -- the same gun, or one that's inside the Vault Cell (Services/VaultCell)
	end
	if gun(old) and Combat.owns(player, old) then
		player:SetAttribute("Mag_" .. old, player:GetAttribute("Mag") or 0)
		player:SetAttribute("Reserve_" .. old, player:GetAttribute("Reserve") or 0)
	end
	if gun(name) then
		player:SetAttribute("Mag", player:GetAttribute("Mag_" .. name) or 0)
		player:SetAttribute("Reserve", player:GetAttribute("Reserve_" .. name) or 0)
		player:SetAttribute("LastGun", name)
	end
	player:SetAttribute("Weapon", name)
	stopReload(player)
	local t = last[player] or {}
	last[player] = t
	t.equipAt = os.clock()
	t.burstN = 0
	-- the last gun's booked slot doesn't hold the new one (a Longbow shot would block a pistol for a second)
	t.due = math.min(t.due or 0, t.equipAt + 0.1)
end

-- a gun's gunsmith attachments (Services/Gunsmith) go with it
local function clearAttachments(player, name)
	player:SetAttribute("AttOwn_" .. name, nil)
	for _, slot in Attachments.Slots do
		player:SetAttribute(Gunsmith.attr(name, slot), nil)
	end
end

-- Fresh gun in a slot with full ammo, level 1, in your hands.
function Combat.give(player, name: string, slot: number)
	local old = player:GetAttribute("Slot" .. slot)
	if old and old ~= "" then
		if player:GetAttribute("Weapon") == old then
			player:SetAttribute("Weapon", "") -- dropped: nothing to park
		end
		if player:GetAttribute("InVault") == old then
			player:SetAttribute("InVault", nil) -- swapped away while in the Vault Cell: it's gone, nothing to take back
		end
		for _, k in { "Mag_", "Reserve_", "Kills_", "Level_", "Fuel_", "Cell_", "Element_", "Perk2_", "Perk3_" } do
			player:SetAttribute(k .. old, nil)
		end
		clearAttachments(player, old)
	end
	player:SetAttribute("Slot" .. slot, name)
	local m = melee(name)
	if m then
		player:SetAttribute("Fuel_" .. name, m.Fuel) -- nil for the blades
	else
		player:SetAttribute("Mag_" .. name, Combat.magSize(player, name))
		player:SetAttribute("Reserve_" .. name, Combat.reserveSize(player, name))
	end
	Combat.equip(player, name)
end

-- A gun gone for good (the Vault Cell's untaken upgrade, Services/VaultCell): its slot empties, everything about it is
-- wiped (ammo, kills, upgrades, attachments); a held one switches to the other slot's gun, else the knife.
function Combat.remove(player, name: string)
	local slot = Combat.owns(player, name)
	if not slot then
		return
	end
	for _, k in { "Mag_", "Reserve_", "Kills_", "Level_", "Fuel_", "Cell_", "Element_", "Perk2_", "Perk3_" } do
		player:SetAttribute(k .. name, nil)
	end
	clearAttachments(player, name)
	if player:GetAttribute("InVault") == name then
		player:SetAttribute("InVault", nil)
	end
	player:SetAttribute("Slot" .. slot, "")
	if player:GetAttribute("Weapon") == name then
		player:SetAttribute("Weapon", "")
		local other = player:GetAttribute("Slot" .. (slot == 1 and 2 or 1))
		Combat.equip(player, if type(other) == "string" and other ~= "" then other else "Knife")
	end
end

-- Ammo full? (wall-buy refills are refused then)
function Combat.isFull(player, name: string): boolean
	local mag, reserve = ammoOf(player, name)
	return mag >= Combat.magSize(player, name) and reserve >= Combat.reserveSize(player, name)
end

function Combat.fill(player, name: string)
	if not gun(name) then -- a blade carries no ammo; the Ripsaw comes back with a full tank
		if melee(name) and melee(name).Fuel then
			player:SetAttribute("Fuel_" .. name, melee(name).Fuel)
		end
		return
	end
	local mag, reserve = ammoOf(player, name)
	setAmmo(player, name, math.max(mag, Combat.magSize(player, name)), math.max(reserve, Combat.reserveSize(player, name)))
end

-- The gun this player spawns with: their Customise pick (attr StartGun, set by Services/Shop) once that gun is
-- built in Config/Weapons, else the default pistol. Fixed per match in attr Starter by Combat.loadout.
function Combat.startGun(player): string
	local key = player:GetAttribute("StartGun")
	return if type(key) == "string" and gun(key) then key else Weapons.Start
end

local function starter(player): string
	local key = player:GetAttribute("Starter")
	return if type(key) == "string" and gun(key) then key else Weapons.Start
end

-- Round start: the starter gun's reserve tops up (wall guns need a refill buy or Full Load).
function Combat.refill(player)
	local start = starter(player)
	if Combat.owns(player, start) then
		local mag, reserve = ammoOf(player, start)
		setAmmo(player, start, mag, math.max(reserve, Combat.reserveSize(player, start)))
	end
end

-- Full Load drop: every gun you carry topped up.
function Combat.fillAmmo(player)
	for i = 1, Weapons.GunSlots do
		local name = player:GetAttribute("Slot" .. i)
		if gun(name) then
			Combat.fill(player, name)
		elseif melee(name) and melee(name).Fuel then
			player:SetAttribute("Fuel_" .. name, melee(name).Fuel)
		end
	end
end

function Combat.loadout(player)
	for name in Weapons do
		for _, k in { "Mag_", "Reserve_", "Kills_", "Level_", "Fuel_", "Cell_", "Element_", "Perk2_", "Perk3_" } do
			player:SetAttribute(k .. name, nil)
		end
		if Attachments.Guns[name] then
			clearAttachments(player, name)
		end
	end
	for i = 1, Weapons.GunSlots do
		player:SetAttribute("Slot" .. i, "")
	end
	player:SetAttribute("Weapon", "")
	local start = Combat.startGun(player)
	player:SetAttribute("Starter", start)
	Combat.give(player, start, 1)
end

-- (unused since the Vault Cell replaced the bunker placeholder 2026-12-06; kept for when tiers get stats) The held weapon's next Weapons.Levels level now (a gun's mag grows with it, and it
-- comes back full). False if it is already at the top.
function Combat.levelUp(player, name: string): boolean
	local level = player:GetAttribute("Level_" .. name) or 1
	local nextLevel = Weapons.Levels[level + 1]
	if not nextLevel or not (gun(name) or melee(name)) then
		return false
	end
	player:SetAttribute("Kills_" .. name, math.max(player:GetAttribute("Kills_" .. name) or 0, nextLevel.Kills))
	player:SetAttribute("Level_" .. name, level + 1)
	if gun(name) then
		Combat.fill(player, name)
	end
	return true
end

local function addKill(player, name)
	-- (kill levelling removed 2026-12-08, Config/Weapons.Levels: the count stays for stats)
	player:SetAttribute("Kills_" .. name, (player:GetAttribute("Kills_" .. name) or 0) + 1)
end
Elements.onKill = addKill
ElementPerks3.magSize = Combat.magSize -- (tier III Dynamo's cap)

-- One bullet/pellet hitting `hit` at `hitPos`; returns true if it landed on a live zombie.
local function shootableHit(player, cfg, name, origin, dir, hit, hitPos, scale)
	local target = Shootables.of(hit)
	if not target or not target:GetAttribute("Armed") then
		return
	end
	local to = hitPos - origin
	if to.Magnitude > cfg.Range or to.Magnitude < 0.01 or to.Unit:Dot(dir) < 0.97 or Shootables.reach(hit, hitPos) > 2 then
		ClientLog.reject(player, "aim")
		return
	end
	if workspace:Raycast(origin, to - to.Unit * 0.5, mapParams()) then
		ClientLog.reject(player, "wall")
		return
	end
	local f = cfg.Falloff
	local share = f and 1 - (1 - f[3]) * math.clamp((to.Magnitude - f[1]) / (f[2] - f[1]), 0, 1) or 1
	Shootables.damage(player, target, cfg.Damage * share * scale * (Combat.level(player, name).Damage or 1) * Upgrades.stat(player, "DamageMult"), hitPos)
end

-- Studio numbers (skill dawn-hit-bench): with workspace DevHit on, the workspace attr HitStats counts zombie hits taken /
-- refused by reason and the biggest rewind used
local hitStats = { ok = 0, aim = 0, far = 0, wall = 0, maxAgo = 0, maxMiss = 0 }
local function hitStat(key: string, player: Player?, zombie: Model?, ago: number?, miss: number?)
	hitStats[key] += 1
	if ago then
		hitStats.maxAgo = math.max(hitStats.maxAgo, ago)
		hitStats.maxMiss = math.max(hitStats.maxMiss, miss or 0)
	end
	if key ~= "ok" and player and zombie then
		-- the shooter's client already showed this hit (hitmarker, damage number): it takes them back (UI/Hitmarker)
		Remotes.get("HitReject"):FireClient(player, { zombie = zombie, why = key })
	end
	if workspace:GetAttribute("DevHit") then
		workspace:SetAttribute("HitStats", string.format("ok=%d aim=%d far=%d wall=%d maxAgo=%.2f maxMiss=%.2f",
			hitStats.ok, hitStats.aim, hitStats.far, hitStats.wall, hitStats.maxAgo, hitStats.maxMiss))
	end
end

-- How far off the hit part a client's hit point may land once the zombie is put back where the shooter saw it
-- (Zombie/Rewind): the drawn pose isn't the server's (a swing tween, the clip's phase), so a little room; bosses pose on
-- the clients (Modules/BossPose) and swing wide.
local PAD, BOSS_PAD = 3, 8

-- back = how far back the shooter saw the world (Rewind.window); nil = judged now + the old speed allowance
local function bulletHit(player, cfg, name, origin, dir, hit, hitPos, scale, back)
	if typeof(hit) ~= "Instance" or typeof(hitPos) ~= "Vector3" or not hit:IsA("BasePart") then
		return false
	end
	if not hit:IsDescendantOf(workspace.Zombies) then
		shootableHit(player, cfg, name, origin, dir, hit, hitPos, scale) -- the bunker door (Services/Shootables)
		return false
	end
	local owner = Damage.zombieOf(hit)
	local to = hitPos - origin
	if to.Magnitude > cfg.Range or to.Magnitude < 0.01 or to.Unit:Dot(dir) < 0.97 then
		ClientLog.reject(player, "aim")
		hitStat("aim", player, owner)
		return false
	end
	-- the shooter saw the zombie a round trip + the interpolation buffer ago (co-op desync 2026-12-03: hits on runners were
	-- thrown away on a laggy connection): judge the hit point against where its part stood back then (Zombie/Rewind)
	local boss = owner and owner:GetAttribute("Boss") ~= nil
	local root = owner and owner:FindFirstChild("HumanoidRootPart")
	local miss, ago = Rewind.miss(hit, hitPos, back or Rewind.MAX, root)
	if miss > (if boss then math.max(BOSS_PAD, hit.Size.Magnitude * 0.5) else PAD) then
		ClientLog.reject(player, "hitFar")
		hitStat("far", player, owner, ago, miss)
		return false
	end
	if workspace:Raycast(origin, to * 0.97, mapParams()) then
		ClientLog.reject(player, "wall")
		hitStat("wall", player, owner)
		return false
	end
	hitStat("ok", nil, nil, ago, miss)
	local f = cfg.Falloff
	local share = f and 1 - (1 - f[3]) * math.clamp((to.Magnitude - f[1]) / (f[2] - f[1]), 0, 1) or 1
	local damage = cfg.Damage * share * scale * (Combat.level(player, name).Damage or 1) * Upgrades.stat(player, "DamageMult")
	local zone = Damage.zone(hit, hitPos)
	local head = zone == "Head" or zone == "Weak"
	if head then
		damage *= Damage.gunHead(cfg)
	end
	local zombie = Damage.zombieOf(hit)
	local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
	local alive = hum and hum.Health > 0
	damage *= Elements.titan(player, name, zombie, hitPos) -- (Vault Cell tier III Titan)
	Damage.apply(player, hit, damage, "bullet", hitPos, dir, Kill.knock(cfg), Elements.armour(player, name))
	if alive and hum.Health <= 0 then
		addKill(player, name)
		Elements.killed(player, name, zombie, "bullet", head) -- (tier III kill perks)
	elseif alive then
		Elements.hit(player, name, zombie, damage, head) -- Vault Cell element (chill / arc / burn)
	end
	return true
end

-- Damage + gun kill credit for area weapons (Blast): same scaling as a bullet, kind "blast"/"bullet".
-- Also returns that scaling (level x upgrades), for the map pieces Blast hits itself.
local function dealer(player, name, cfg)
	local lvl = (Combat.level(player, name).Damage or 1) * Upgrades.stat(player, "DamageMult")
	return function(part, amount, pos, dir, kind)
		if typeof(part) ~= "Instance" or not part:IsA("BasePart") then
			return
		end
		local zombie = Damage.zombieOf(part)
		local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
		local alive = hum and hum.Health > 0
		if not alive then
			return
		end
		-- a projectile's direct hit (kind "bullet") on the head gets the gun's head share, as a bullet does
		if kind == "bullet" and typeof(pos) == "Vector3" then
			local zone = Damage.zone(part, pos)
			if zone == "Head" or zone == "Weak" then
				amount *= Damage.gunHead(cfg)
			end
		end
		amount *= Elements.titan(player, name, zombie, pos)
		Damage.apply(player, part, amount * lvl, kind or "blast", pos, dir, nil, Elements.armour(player, name))
		if hum.Health <= 0 then
			addKill(player, name)
			Elements.killed(player, name, zombie, kind or "blast")
		else
			Elements.hit(player, name, zombie, amount * lvl)
		end
	end, lvl
end

-- The client predicts Mag / Reserve / Weapon with its own local attribute writes, and those stick until the server's
-- value CHANGES: a client that drifted (a reload we refused, an equip inside the 0.1 s gate) kept firing shots we threw
-- away, with no change coming to correct it. A shot refused for those reasons sends our values back on remote Equip
-- (client Combat/Loadout), at most once a second.
local function resync(player)
	local t = last[player] or {}
	last[player] = t
	local now = os.clock()
	if now - (t.syncAt or 0) < 1 then
		return
	end
	t.syncAt = now
	Remotes.get("Equip"):FireClient(player, {
		weapon = player:GetAttribute("Weapon"),
		mag = player:GetAttribute("Mag"),
		reserve = player:GetAttribute("Reserve"),
		reloading = player:GetAttribute("Reloading") == true,
	})
end

-- Rate, burst and charge: shots inside a burst come at Rate; after Burst shots the next needs BurstGap;
-- a Charge gun needs its wind-up since it came out and between shots.
-- A schedule, not a per-shot spacing (co-op desync 2026-12-03): shots leave the client evenly but a congested link
-- delivers them in clumps, and the old "since the last one < 75 % of the gap" check threw most of a clump away (no
-- damage, no ammo taken, the client's instant ragdoll undone). Each accepted shot books the next slot one gap later
-- (`due`); a shot is taken up to JITTER s early against that schedule, so clumps pass and the long-run rate is still
-- capped at exactly Rate (stricter than the old 1.33x).
local JITTER = 0.6
local function fireGate(player, cfg, rate): boolean
	local t = last[player] or {}
	last[player] = t
	local now = os.clock()
	local gap = 1 / rate
	if cfg.Charge then
		if now - (t.equipAt or 0) < cfg.Charge * 0.75 then
			return false
		end
		gap += cfg.Charge
	end
	local due = t.due or 0
	if now < due - JITTER then
		return false
	end
	if now > due + gap then
		t.burstN = 0 -- idle since the last booked slot: a fresh burst
	end
	local slot = math.max(due, now)
	t.due = slot + gap
	if cfg.Burst then
		t.burstN = (t.burstN or 0) + 1
		if t.burstN >= cfg.Burst then
			t.burstN = 0
			t.due += cfg.BurstGap or 0
		end
	end
	t.fire = now
	return true
end

-- shots = { {dir, hit?, hitPos?, hit2?, hitPos2?, hit3?, hitPos3?, ...}, ... }: one entry per pellet; hitN = the
-- zombies the bullet carried on into (Penetration guns: up to Penetration more, each x PenDamage again).
-- Area guns (Projectile / Chain / Cone) send one entry {dir, hit?, hitPos?}; the server decides who is hit.
local function onFire(player, name, origin, shots, sentAt)
	local cfg = gun(name) and Gunsmith.cfg(player, name) -- (attachments: range / falloff)
	if not cfg or typeof(origin) ~= "Vector3" or type(shots) ~= "table" or #shots < 1 or #shots > (cfg.Pellets or 1) then
		ClientLog.reject(player, "badShot")
		return
	end
	local _, root = Survivors.body(player)
	if not root then
		ClientLog.reject(player, "noBody")
		return
	end
	if player:GetAttribute("Weapon") ~= name then
		ClientLog.reject(player, "weapon:" .. tostring(player:GetAttribute("Weapon")) .. "~=" .. tostring(name))
		resync(player)
		return
	end
	if player:GetAttribute("Reloading") then
		local r = reloads[player]
		if cfg.ShellTime then
			stopReload(player) -- a shotgun fires out of its shell-by-shell reload
		elseif r and os.clock() >= r.doneAt - 0.35 then
			-- the client's reload ended a moment before ours (its Reload remote came in late): finish it now, take the shot
			r.finish()
		else
			ClientLog.reject(player, "reloading")
			return
		end
	end
	local mag = player:GetAttribute("Mag") or 0
	local rate = cfg.Rate * Upgrades.stat(player, "FireRateMult")
	if mag <= 0 then
		ClientLog.reject(player, "empty")
		resync(player)
		return
	end
	if not fireGate(player, cfg, rate) then
		ClientLog.reject(player, "rate")
		return
	end
	player:SetAttribute("Mag", mag - 1)
	-- the camera vs the server's copy of the body: the body replicates behind the client, so a moving shooter (sprint,
	-- slide ~34, dash ~90 studs/s) gets their speed x 0.3 s on top of the 8 studs
	local slack = 8 + math.min(root.AssemblyLinearVelocity.Magnitude * 0.3, 24)
	if (origin - root.Position).Magnitude > slack then
		ClientLog.reject(player, "origin")
		return
	end
	do -- (Vault Cell tier III Cryo Lance: counts shots)
		local s1 = shots[1]
		local d1 = type(s1) == "table" and s1[1]
		if typeof(d1) == "Vector3" and d1.Magnitude > 0.5 then
			ElementPerks3.shot(player, name, origin, d1)
		end
	end
	-- the shot for everyone else to see and hear (FX/Others): where each bullet / pellet ended up. Area guns only flash
	-- there: their round / arc / gust (and its sound) comes on WeaponFX from Blast.
	local area = cfg.Projectile or cfg.Chain or cfg.Cone
	do
		local ends = {}
		for i, s in (if area then {} else shots) do
			if i > 12 then
				break
			end
			local dir = type(s) == "table" and s[1]
			if typeof(dir) == "Vector3" and dir.Magnitude > 0.5 then
				local hp = s[3]
				table.insert(ends, if typeof(hp) == "Vector3" then hp else origin + dir.Unit * math.min(cfg.Range or 200, 200))
			end
		end
		toOthers(player, { shooter = player, gun = name, origin = origin, ends = ends, area = area and true or nil })
	end
	local scale = mag == 1 and Upgrades.stat(player, "LastRoundMult") or 1
	local back = Rewind.window(player, sentAt) -- (sentAt = the client's GetServerTimeNow() as it fired: Combat/Gun)
	if cfg.Projectile or cfg.Chain or cfg.Cone then
		local s = shots[1]
		local dir = type(s) == "table" and s[1]
		if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 then
			return
		end
		dir = dir.Unit
		-- the muzzle must be on the shooter's side of any wall (no firing area guns through a thin wall)
		local char = player.Character
		local head = char and char:FindFirstChild("Head") or root
		if not Blast.clear(head.Position, origin) then
			return
		end
		local deal, mult = dealer(player, name, cfg)
		if cfg.Projectile then
			Blast.launch(player, cfg, name, origin, dir, scale, deal, mult)
		elseif cfg.Cone then
			Blast.cone(player, cfg, name, origin, dir, scale, deal, mult)
		elseif cfg.Chain then
			-- the first target is a checked bullet hit; the arcs are the server's own pick
			local hit, hitPos = s[2], s[3]
			local function land(): boolean
				local z = typeof(hit) == "Instance" and Damage.zombieOf(hit)
				local hum = z and z:FindFirstChildOfClass("Humanoid")
				return hum ~= nil and hum.Health > 0 and bulletHit(player, cfg, name, origin, dir, hit, hitPos, scale, back)
			end
			local piece = typeof(hit) == "Instance" and Shootables.of(hit)
			local struck = not piece and land()
			if not piece and not struck then
				-- a near miss, or fired from inside a boss's body (a ray finds nothing there): lightning jumps to it
				hit, hitPos = Blast.sweep(origin, dir, cfg.Range, 0.8)
				struck = hit ~= nil and land()
			end
			local zombie = struck and Damage.zombieOf(hit)
			if piece and typeof(hitPos) == "Vector3" then -- the bunker door (Services/Shootables)
				shootableHit(player, cfg, name, origin, dir, hit, hitPos, scale)
				Remotes.get("WeaponFX"):FireAllClients({ kind = "Arc", gun = name, shooter = player, points = { origin, hitPos } })
			elseif zombie then
				Blast.chain(player, cfg, name, origin, zombie, cfg.Damage * scale, deal) -- deal adds the level / upgrade scaling
			else
				Remotes.get("WeaponFX"):FireAllClients({ kind = "Arc", gun = name, shooter = player, points = { origin, origin + dir * math.min(cfg.Range, 40) } })
			end
		end
		return
	end
	for _, s in shots do
		local dir = type(s) == "table" and s[1]
		if typeof(dir) == "Vector3" and dir.Magnitude > 0.5 then
			dir = dir.Unit
			local first = bulletHit(player, cfg, name, origin, dir, s[2], s[3], scale, back)
			if not first and typeof(s[3]) == "Vector3" and typeof(s[2]) == "Instance" and not s[2]:IsDescendantOf(workspace.Zombies) then
				ElementPerks.ricochet(player, name, origin, dir, s[3], cfg.Range) -- (Vault Cell tier II Ricochet)
			end
			local seen = { [Damage.zombieOf(s[2]) or false] = true }
			local mult, prevDist = scale, typeof(s[3]) == "Vector3" and (s[3] - origin).Magnitude or 0
			for k = 1, (first and cfg.Penetration or 0) do
				local h, hp = s[2 + 2 * k], s[3 + 2 * k]
				if typeof(h) ~= "Instance" or typeof(hp) ~= "Vector3" then
					break
				end
				local z = Damage.zombieOf(h)
				local d = (hp - origin).Magnitude
				if not z or seen[z] or d < prevDist then -- each one a new zombie, further along the same shot
					break
				end
				seen[z] = true
				prevDist = d
				mult *= cfg.PenDamage or 1
				if not bulletHit(player, cfg, name, origin, dir, h, hp, mult, back) then
					break
				end
			end
		end
	end
end

-- A blade lodged in a head (Config Stick): the zombie is held a moment, then the blade yanks free: it jerks toward
-- the player and bleeds. Works on a corpse too (the head stays on: Gore KeepHead).
local function lodge(player, zombie, head: BasePart, pos: Vector3)
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local alive = hum and hum.Health > 0
	if alive and root then
		root.Anchored = true
	end
	task.delay(0.32, function()
		local char = player.Character
		local from = char and char:FindFirstChild("HumanoidRootPart")
		if not (head.Parent and from) then
			if root then
				root.Anchored = false
			end
			return
		end
		local toward = ((from.Position - head.Position) * Vector3.new(1, 0, 1))
		toward = toward.Magnitude > 0.01 and toward.Unit or Vector3.zAxis
		if alive and root and root.Parent then
			root.CFrame += toward * 0.6
			root.Anchored = false
		else
			pcall(head.SetNetworkOwner, head, nil)
			head:ApplyImpulse((toward * 30 + Vector3.new(0, 8, 0)) * head.AssemblyMass)
		end
		Remotes.get("Gore"):FireAllClients({ zombie = zombie, part = head, pos = pos, normal = toward, severed = false, progress = 0.9 })
	end)
end

-- The server keeps the combo (a client can't pick the best Mult / Big move every swing): the moves go round as a
-- pattern, 1, 2, 3, 1 ... and never start over while the same melee stays in hand (user 2026-12-01: "shouldnt reset
-- moves just going through them like a pattern"; Combat/Melee on the client does the same).
local combos = {} -- [player] = { name, i, at }
local function comboIndex(player, name: string, cfg, _move): number
	local st = combos[player]
	if not st or st.name ~= name or not cfg.Moves[st.i] then
		return 1
	end
	return st.i % #cfg.Moves + 1
end

-- VAULT CELL MELEES (Config/VaultCell Melee): what an upgraded blade does that a gun does with shots and reloads.
-- every swing, hit or miss: Cryo Lance counts it, Shard Throw (Ricochet) lets one go
local swungAt = {} -- [player] = os.clock() of the last swing that counted (the Ripsaw ticks 5 a second)
local function bladeSwing(player, key: string, root, head)
	local el = Elements.of(player, key)
	if not el or os.clock() - (swungAt[player] or 0) < Vault.Melee.LanceGap then
		return
	end
	swungAt[player] = os.clock()
	local pitch = player.Character:GetAttribute("Pitch") or 0
	local dir = (root.CFrame * CFrame.Angles(math.rad(pitch), 0, 0)).LookVector
	ElementPerks3.shot(player, key, head.Position, dir)
	ElementPerks.shard(player, key, head.Position, root.CFrame.LookVector)
end

-- the damage of one hit on this zombie: the one-shot floor, Titan, a Dynamo charge (used up)
local function bladeDamage(player, key: string, cfg, zombie, hum, damage: number, mult: number, pos: Vector3): number
	if cfg.OneShot and zombie:GetAttribute("Boss") == nil then
		damage = math.max(damage, hum.MaxHealth * cfg.OneShot * mult * 1.05)
	end
	if player:GetAttribute("Surge_" .. key) then
		player:SetAttribute("Surge_" .. key, nil)
		damage *= Vault.Melee.Dynamo.Mult
	end
	return damage * Elements.titan(player, key, zombie, pos)
end

-- after the hit landed (Damage.apply done): the element + its perks, kill credit, the cleave into the next zombies
local function bladeLanded(player, key: string, cfg, zombie, hum, dealt: number, dir: Vector3, root, isHead: boolean, seen)
	local at = Elements.body(zombie)
	local from = at and at.Position
	local spread = math.min(dealt, hum.MaxHealth * 1.05) -- (shares of the hit, without its overkill)
	if hum.Health > 0 then
		Elements.hit(player, key, zombie, spread, isHead)
		if Gunsmith.perk(player, key, 2) == "HeavyMag" then
			Elements.shove(zombie, dir, Vault.Melee.HeavyMag.Push)
		end
	else
		addKill(player, key)
		Elements.killed(player, key, zombie, "knife", isHead)
		Elements.felled(player, key, zombie, spread, isHead)
	end
	if Elements.of(player, key) then
		ElementPerks.reload(player, key) -- (Frost Nova: a landed hit stands in for the reload, same cooldown)
	end
	if from and (cfg.Cleave or 0) > 0 and not seen.cleft then
		seen.cleft = true
		for _, z in Elements.near(from, Vault.Melee.Cleave.Reach, seen, cfg.Cleave) do
			local zr = z:FindFirstChild("HumanoidRootPart")
			if zr and (zr.Position - root.Position).Magnitude <= cfg.Range + Vault.Melee.Cleave.Reach then
				seen[z] = true
				Elements.hurt(player, key, z, dealt * cfg.CleaveShare, "knife", root.Position)
				Elements.hit(player, key, z, dealt * cfg.CleaveShare)
			end
		end
	end
end

-- One swing of a main-slot melee: hits = { {part, pos}, ... } the client's cut found (up to cfg.Hits zombies, one
-- part each), move = index into cfg.Moves. Each hit is checked: a live zombie, within reach (to the part's nearest
-- point), in front, no wall between. Head hits may lodge the blade (Stick) or, on a Big swing, throw the head off.
-- The player hears back on the Knife remote: { kind = "Stick" | "Sever", pos }.
local function onMelee(player, name, hits, move)
	local cfg = melee(name) and Gunsmith.cfg(player, name) -- (a Vault Cell melee hits harder)
	if not cfg or type(hits) ~= "table" or #hits > cfg.Hits then
		return
	end
	local index = cfg.Moves and comboIndex(player, name, cfg, move)
	local m = index and cfg.Moves[index]
	local _, root = Survivors.standing(player) -- downed: guns only
	if not root or player:GetAttribute("Weapon") ~= name or not stamp(player, "melee", (m and m.Time or cfg.Cooldown) * 0.7) then
		return
	end
	if index then
		combos[player] = { name = name, i = index, at = os.clock() }
	end
	toOthers(player, { shooter = player, gun = name, swing = index or 1 })
	if cfg.Fuel then
		local fuel = player:GetAttribute("Fuel_" .. name) or 0
		if fuel <= 0 then
			return
		end
		player:SetAttribute("Fuel_" .. name, math.max(0, fuel - cfg.Burn * cfg.Cooldown))
		fuelUsed[player] = os.clock()
	end
	local head = player.Character:FindFirstChild("Head") or root
	local params = mapParams()
	-- (the knife perks count for every melee: Sharp Edge / Blade drops, user 2026-12-02)
	local damage = cfg.Damage * (m and m.Mult or 1) * (Combat.level(player, name).Damage or 1) * Upgrades.stat(player, "DamageMult")
		* Upgrades.stat(player, "KnifeDamageMult")
	local big = m ~= nil and m.Big == true
	local seen, stuck = {}, false
	bladeSwing(player, name, root, head)
	for _, h in hits do
		local hit = type(h) == "table" and h[1]
		local target = typeof(hit) == "Instance" and hit:IsA("BasePart") and Shootables.of(hit)
		if target and not seen[target] and Shootables.reach(hit, head.Position) <= cfg.Range + 4 then
			seen[target] = true -- the bunker door takes a swing like a zombie would (no OneShot: that's for health pools)
			Shootables.damage(player, target, damage)
		end
	end
	for _, h in hits do
		local hit, hitPos = type(h) == "table" and h[1], type(h) == "table" and h[2]
		if typeof(hit) == "Instance" and hit:IsA("BasePart") and hit:IsDescendantOf(workspace.Zombies) then
			if not Gore.piece(hit) and hit.Parent:IsA("BasePart") and Gore.piece(hit.Parent) then
				hit = hit.Parent -- a skin part (Skull, Hoodie...) counts as the body part it rides on
			end
			local zombie = Damage.zombieOf(hit)
			local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and not seen[zombie] then
				seen[zombie] = true
				local inside = hit.CFrame:PointToObjectSpace(head.Position)
				local half = hit.Size / 2
				local nearest = hit.CFrame:PointToWorldSpace(Vector3.new(
					math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z)))
				local to = nearest - head.Position
				local flat = to * Vector3.new(1, 0, 1)
				local front = flat.Magnitude < 2 or flat.Unit:Dot(root.CFrame.LookVector) > -0.2
				if to.Magnitude <= cfg.Range * Upgrades.stat(player, "KnifeRangeMult") + 4 and front and not workspace:Raycast(head.Position, to * 0.95, params) then
					local pos = typeof(hitPos) == "Vector3" and (hitPos - nearest).Magnitude < hit.Size.Magnitude + 2 and hitPos or nearest
					local dir = flat.Magnitude > 0.01 and flat.Unit or root.CFrame.LookVector
					local piece = Gore.piece(hit)
					local boss = zombie:GetAttribute("Boss") ~= nil
					local lodged = piece == "Head" and not big and not boss and not stuck and math.random() < (cfg.Stick or 0)
					if lodged then
						zombie:SetAttribute("KeepHead", true)
					end
					Gore.lastGib = nil
					Gore.heavy = big and not boss -- a piece this swing cuts off is thrown hard (the clients draw it: FX/BloodGibs)
					-- heavy melees keep up with late rounds: at least OneShot x a normal zombie's max health a hit
					local dealt = bladeDamage(player, name, cfg, zombie, hum, damage, m and m.Mult or 1, pos)
					Damage.apply(player, hit, dealt, "knife", pos, dir, Kill.knock(cfg, big), Elements.armour(player, name))
					Gore.heavy = false
					zombie:SetAttribute("KeepHead", nil)
					local killed = hum.Health <= 0
					bladeLanded(player, name, cfg, zombie, hum, dealt, dir, root, piece == "Head", seen)
					if lodged then
						stuck = true
						lodge(player, zombie, hit, pos)
						Remotes.get("Knife"):FireClient(player, { kind = "Stick", pos = pos })
					elseif big and not boss then
						local gib = Gore.lastGib
						if not gib and not killed and piece and piece:match("Arm$") and math.random() < 0.5 then
							Gore.heavy = true -- a heavy blow takes the arm off a live one, thrown off hard
							Gore.sever(zombie, piece, dir)
							Gore.heavy = false
							gib = Gore.lastGib
						end
						if gib then
							Remotes.get("Knife"):FireClient(player, { kind = "Sever", pos = pos, head = piece == "Head" })
						end
					elseif not boss and Gore.lastGib then
						-- a killing cut took something off anyway (Gore): the player still hears and feels it
						Remotes.get("Knife"):FireClient(player, { kind = "Sever", pos = pos, head = piece == "Head" })
					end
				end
			end
		end
	end
end

-- Knife remote: (hit, hitPos) for the slot-3 knife (its stats follow StartKnife), or (hits, nil, name) for a main-slot
-- melee swing (onMelee).
local function onKnife(player, hit, hitPos, name, move)
	if name ~= nil then
		return onMelee(player, name, hit, move)
	end
	local key = KnifeSlot.key(player)
	local cfg = Gunsmith.cfg(player, key) -- (its Vault Cell upgrades)
	local _, root = Survivors.standing(player) -- downed: guns only
	if not root or KnifeSlot.inVault(player, "Knife") or not stamp(player, "knife", cfg.Cooldown * 0.8) then
		return
	end
	toOthers(player, { shooter = player, gun = "Knife", swing = true }) -- (every stab shows, hit or miss)
	bladeSwing(player, key, root, player.Character:FindFirstChild("Head") or root)
	local target = typeof(hit) == "Instance" and hit:IsA("BasePart") and Shootables.of(hit)
	if target then
		if Shootables.reach(hit, root.Position) <= cfg.Range * Upgrades.stat(player, "KnifeRangeMult") + 4 then
			Shootables.damage(player, target, cfg.Damage * Upgrades.stat(player, "KnifeDamageMult"))
		end
		return
	end
	if typeof(hit) ~= "Instance" or not hit:IsA("BasePart") or not hit:IsDescendantOf(workspace.Zombies) then
		return
	end
	-- reach is measured to the nearest point of the part, not its centre: a 12-stud boss's torso centre is
	-- well over knife range away even when you're stabbing him in the gut
	local inside = hit.CFrame:PointToObjectSpace(root.Position)
	local half = hit.Size / 2
	local nearest = hit.CFrame:PointToWorldSpace(Vector3.new(
		math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z)))
	if (nearest - root.Position).Magnitude > cfg.Range * Upgrades.stat(player, "KnifeRangeMult") + 4 then
		return
	end
	local pos = typeof(hitPos) == "Vector3" and hitPos or hit.Position
	local dir = (hit.Position - root.Position).Unit
	local damage = cfg.Damage * Upgrades.stat(player, "KnifeDamageMult")
	local zombie = Damage.zombieOf(hit)
	local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		Damage.apply(player, hit, damage, "knife", pos, dir, Kill.knock(cfg))
		return
	end
	local dealt = bladeDamage(player, key, cfg, zombie, hum, damage, 1, pos)
	local piece = Gore.piece(hit) or (hit.Parent:IsA("BasePart") and Gore.piece(hit.Parent))
	Damage.apply(player, hit, dealt, "knife", pos, dir, Kill.knock(cfg), Elements.armour(player, key))
	bladeLanded(player, key, cfg, zombie, hum, dealt, dir, root, piece == "Head", { [zombie] = true })
end

local function onReload(player, name)
	local cfg = gun(name) and Gunsmith.cfg(player, name) -- (a fast mag shortens every reload time)
	if not cfg or not Survivors.body(player) or player:GetAttribute("Reloading") then
		return
	end
	local size = Combat.magSize(player, name)
	if player:GetAttribute("Weapon") ~= name or player:GetAttribute("Mag") >= size or player:GetAttribute("Reserve") <= 0 then
		resync(player) -- the client is reloading a gun / mag we don't see: it gets our numbers back
		return
	end
	player:SetAttribute("Reloading", true)
	ElementPerks.reload(player, name) -- (Vault Cell tier II Frost Nova)
	local token = os.clock()
	player:SetAttribute("ReloadToken", token)
	local speed = Upgrades.stat(player, "ReloadMult")
	local function live()
		return player:GetAttribute("ReloadToken") == token and player:GetAttribute("Weapon") == name
	end
	if cfg.ShellTime then
		-- one shell at a time until full, out of shells, or interrupted (fire / swap)
		task.spawn(function()
			task.wait(cfg.ReloadStart * speed)
			while live() and player:GetAttribute("Mag") < size and player:GetAttribute("Reserve") > 0 do
				task.wait(cfg.ShellTime * speed)
				if not live() then
					return
				end
				player:SetAttribute("Mag", player:GetAttribute("Mag") + 1)
				player:SetAttribute("Reserve", player:GetAttribute("Reserve") - 1)
			end
			if live() then
				stopReload(player)
			end
		end)
		return
	end
	local time = (player:GetAttribute("Mag") == 0 and cfg.ReloadEmpty or cfg.Reload) * speed
	local function finish()
		if not live() then
			return
		end
		local take = math.max(0, math.min(Combat.magSize(player, name) - player:GetAttribute("Mag"), player:GetAttribute("Reserve")))
		player:SetAttribute("Mag", player:GetAttribute("Mag") + take)
		player:SetAttribute("Reserve", player:GetAttribute("Reserve") - take)
		stopReload(player)
	end
	reloads[player] = { finish = finish, doneAt = os.clock() + time }
	task.delay(time, finish)
end

-- slot 1/2 = gun slots, 3 = knife
local function onEquip(player, slot)
	if type(slot) ~= "number" or not Survivors.isPlaying(player) or not stamp(player, "equip", 0.1) then
		return
	end
	local name = slot == 3 and "Knife" or player:GetAttribute("Slot" .. slot)
	if not name or name == "" or (name == "Knife" and player:GetAttribute("Downed")) then
		return
	end
	Combat.equip(player, name)
end

-- Going down: out comes the starter gun if you still carry it, else your first gun (never the knife).
local function onDowned(player)
	if not player:GetAttribute("Downed") then
		return
	end
	ElementPerks3.downed(player) -- (Vault Cell tier III Phoenix)
	local start = starter(player)
	local name = Combat.owns(player, start) and start or player:GetAttribute("Slot1")
	local locked = player:GetAttribute("InVault")
	if (not gun(name) or name == locked) and gun(player:GetAttribute("Slot2")) and player:GetAttribute("Slot2") ~= locked then
		name = player:GetAttribute("Slot2") -- a blade in slot 1 / that gun's in the Vault Cell: the other slot's gun
	elseif name == locked and gun(player:GetAttribute("Slot1")) and player:GetAttribute("Slot1") ~= locked then
		name = player:GetAttribute("Slot1")
	end
	if player:GetAttribute("Weapon") ~= name then
		Combat.equip(player, name)
	end
end

function Combat.start()
	Rewind.start()
	Remotes.get("Fire").OnServerEvent:Connect(onFire)
	Remotes.get("Knife").OnServerEvent:Connect(onKnife)
	Remotes.get("Reload").OnServerEvent:Connect(onReload)
	Remotes.get("Equip").OnServerEvent:Connect(onEquip)
	local Players = game:GetService("Players")
	local function watch(p)
		p:GetAttributeChangedSignal("Downed"):Connect(function()
			onDowned(p)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		reloads[p] = nil
		fuelUsed[p] = nil
		combos[p] = nil
	end)
	-- the Ripsaw's tank refills while it idles
	task.spawn(function()
		while true do
			local dt = task.wait(0.25)
			local now = os.clock()
			for _, p in Players:GetPlayers() do
				for i = 1, Weapons.GunSlots do
					local name = p:GetAttribute("Slot" .. i)
					local cfg = melee(name)
					local fuel = cfg and cfg.Fuel and p:GetAttribute("Fuel_" .. name)
					if fuel and fuel < cfg.Fuel and now - (fuelUsed[p] or 0) > cfg.RegenDelay then
						p:SetAttribute("Fuel_" .. name, math.min(cfg.Fuel, fuel + cfg.Regen * dt))
					end
				end
			end
		end
	end)
end

return Combat
