-- A player's bullet or knife hitting a zombie: hit zones, gore, kill, points, HitConfirm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Boss = require(ReplicatedStorage.Shared.Config.Boss)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local ItemsCfg = require(ReplicatedStorage.Shared.Config.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gore = require(script.Parent.Gore)
local Kill = require(ReplicatedStorage.Shared.Modules.Kill)
local Survivors = require(script.Parent.Parent.Services.Survivors)
local PlayerData = require(script.Parent.Parent.Services.PlayerData)
local Daily = require(script.Parent.Parent.Services.Daily)
local Upgrades = require(script.Parent.Parent.Services.Upgrades)
local EndChoice = require(script.Parent.Parent.Services.EndChoice)

local Damage = {}

-- hit zones and the gun head share live in Shared/Modules/Kill (the client calls kills with the same maths)
Damage.zone = Kill.zone
Damage.gunHead = Kill.gunHead

-- The live zombie model a part belongs to, if any.
function Damage.zombieOf(part: Instance): Model?
	local folder = workspace:FindFirstChild("Zombies")
	local node = part
	while node and node.Parent ~= folder do
		node = node.Parent
	end
	return node
end

-- Overkill: the spare damage of a kill goes into the nearest zombie behind it along the shot (within 12 studs)
function Damage.overkill(player: Player, from: Model, pos: Vector3, dir: Vector3, spare: number)
	local folder = from.Parent
	local best, bd = nil, 12
	for _, z in folder and folder:GetChildren() or {} do
		local h = z ~= from and z:FindFirstChildOfClass("Humanoid")
		local zr = h and h.Health > 0 and z:FindFirstChild("HumanoidRootPart")
		if zr then
			local off = zr.Position - pos
			local d = off.Magnitude
			if d < bd and d > 0.1 and off.Unit:Dot(dir) > 0.6 then
				best, bd = z, d
			end
		end
	end
	local part = best and (best:FindFirstChild("UpperTorso") or best:FindFirstChild("HumanoidRootPart"))
	if part then
		Damage.apply(player, part, spare / Zombies.HitMult.Torso, "overkill", part.Position, dir)
	end
end

-- knock = the weapon's Kill.knock on a direct hit (a bullet / swing the shooter's client may already have called a kill
-- on): a killing blow throws the body that hard and the corpse goes to that player's client (Zombie/Gore ragdoll).
-- armour = how much more an armour / helmet lets through (Vault Metal x2, burns ignore it), capped at full damage.
-- kind "burn" (Vault Fire ticks, Services/Elements): no points, hitmarker or blood until it kills.
function Damage.apply(player: Player, part: BasePart, amount: number, kind: string, pos: Vector3, dir: Vector3, knock: number?, armour: number?)
	local zombie = Damage.zombieOf(part)
	local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	if zombie:GetAttribute("Invulnerable") then
		return
	end
	local zone = Damage.zone(part, pos)
	local boss = zombie:GetAttribute("Boss") ~= nil
	local headAdd = Upgrades.stat(player, "HeadMultAdd")
	local mult
	if boss then
		-- headshot upgrades count for a share on a boss, and the core is capped (Config/Boss WeakCap: core damage was too much)
		local bossHead = Boss.HeadMult + headAdd * Boss.HeadAddShare
		if zone == "Weak" then
			mult = math.min(bossHead * Boss.WeakMult, Boss.WeakCap)
		elseif zone == "Head" then
			mult = bossHead
		else
			mult = Zombies.HitMult[zone]
		end
		if zone == "Weak" then
			-- Deadeye (skill tree), or Spotter: revived by a Deadeye medic
			local spotted = (player:GetAttribute("SpotterUntil") or 0) > workspace:GetServerTimeNow()
			mult *= math.max(Upgrades.stat(player, "BossWeakMult"), spotted and 1.5 or 1)
		end
	else
		mult = Zombies.HitMult[zone == "Weak" and "Head" or zone] + ((zone == "Head" or zone == "Weak") and headAdd or 0)
	end
	local head = zone == "Head" or zone == "Weak"
	-- melee (slot-3 knife + main-slot melee, kind "knife") skips the gun zone table: flat damage, x MeleeHeadMult on the head
	local dealt = if kind == "knife" then amount * (head and Zombies.MeleeHeadMult or 1) else amount * mult
	-- Vault Cell Deep Freeze: a deep-frozen body takes Brittle x from everything (Services/Elements.freeze)
	if (zombie:GetAttribute("BrittleUntil") or 0) > workspace:GetServerTimeNow() then
		dealt *= zombie:GetAttribute("Brittle") or 1
	end
	-- going into his enraged state / next phase (Config/Boss Enraging; attr set by Zombie/Boss from the moment his health
	-- crosses the mark until his roar ends): player damage cut (user 2026-12-14: they killed him during the transition)
	if boss and zombie:GetAttribute("Enraging") then
		dealt *= Boss.Enraging.Mult
	end
	-- Adrenaline Syringe (Services/Pickups, every map): harder hits while it lasts
	if (player:GetAttribute("AdrenalineUntil") or 0) > workspace:GetServerTimeNow() then
		dealt *= ItemsCfg.Syringe.DamageMult
	end

	-- armour: a vest soaks body hits, a helmet eats one head hit and flies off (sparks instead of blood)
	local t = Zombies.Types[zombie.Name]
	local plated = false
	if t and t.Armour and (zone == "Torso" or zone == "Neck") then
		dealt *= math.min(1, t.Armour * (armour or 1))
		plated = true
	elseif t and t.Helmet and zone == "Head" and zombie:GetAttribute("Helmet") then
		dealt *= math.min(1, t.Helmet * (armour or 1))
		plated = true
		Gore.knockHelmet(zombie, dir)
	end
	if not boss and (workspace:GetAttribute("PowerUpOneShot") or 0) > workspace:GetServerTimeNow() then
		dealt = math.max(dealt, hum.Health) -- One Shot drop (bosses shrug it off)
	end
	local before = hum.Health
	local killing = dealt >= hum.Health
	if kind == "burn" and not killing then
		hum.Health -= dealt
		return
	end
	if plated and not killing then
		Remotes.get("ZombieFX"):FireAllClients({ kind = "Spark", pos = pos, normal = -dir })
	elseif Gore.hit(zombie, part, dealt, killing, pos, dir, player, kind) then
		killing = true
	end
	if boss then
		zombie:SetAttribute("LastHit", zone) -- the boss brain flinches on weak-spot hits
	end

	local points, confirm
	if killing then
		-- skill tree: Headhunter staggers the crowd round a headshot kill; Overkill carries the spare damage on
		if (zone == "Head" or zone == "Weak") and not boss and Upgrades.stat(player, "Headhunter") > 0 then
			local now = workspace:GetServerTimeNow()
			local folder = zombie.Parent
			for _, z in folder and folder:GetChildren() or {} do
				local zr = z ~= zombie and z:GetAttribute("Boss") == nil and z:FindFirstChild("HumanoidRootPart")
				if zr and (zr.Position - pos).Magnitude < 8 then
					z:SetAttribute("StunnedUntil", math.max(z:GetAttribute("StunnedUntil") or 0, now + 1.2))
				end
			end
		end
		local spare = dealt - before
		if spare > 1 and kind ~= "overkill" and Upgrades.stat(player, "Overkill") > 0 and typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then
			task.defer(Damage.overkill, player, zombie, pos, dir.Unit, spare)
		end
		zombie:SetAttribute("KillDir", dir)
		zombie:SetAttribute("KillPart", part.Name)
		zombie:SetAttribute("KillKnock", knock or 1)
		zombie:SetAttribute("KillHead", head or nil)
		zombie:SetAttribute("KillerId", knock and player.UserId or nil)
		hum.Health = 0
		if boss then
			points, confirm = Boss.Points.Kill, zone == "Weak" and "head" or "kill"
			for _, p in Survivors.list() do
				PlayerData.addPassXP(p, Market.Pass.XP.Boss * EndChoice.xpMult()) -- (ENDLESS rounds pay more)
			end
			Daily.boss(Survivors.list())
		elseif kind == "knife" then
			points, confirm = Points.Knife, "knife"
			Survivors.heal(player, Upgrades.stat(player, "KnifeHeal"))
		elseif zone == "Head" then
			points, confirm = Points.Head + Upgrades.stat(player, "HeadPointsAdd"), "head"
		else
			points, confirm = Points.Kill, "kill"
		end
		if zombie:GetAttribute("Crawler") then
			points += Upgrades.stat(player, "CrawlerPointsAdd")
		end
		points = math.floor(points * Upgrades.stat(player, "KillPointsMult"))
		Survivors.heal(player, Upgrades.stat(player, "KillHeal"))
		if kind == "bullet" and math.random() < Upgrades.stat(player, "RefundChance") then
			player:SetAttribute("Mag", (player:GetAttribute("Mag") or 0) + 1)
		end
		if math.random() < Upgrades.stat(player, "SplatterChance") then
			Gore.severRandom(zombie, dir)
		end
		PlayerData.addKill(player)
		Daily.kill(player, zombie, kind, head and not boss)
		player:SetAttribute("RunKills", (player:GetAttribute("RunKills") or 0) + 1)
		if confirm == "head" then
			player:SetAttribute("RunHeadshots", (player:GetAttribute("RunHeadshots") or 0) + 1)
		end
	else
		hum.Health -= dealt
		points, confirm = Points.Hit, "hit"
		if boss then
			points = zone == "Weak" and Boss.Points.Weak or Boss.Points.Hit
		end
	end
	Survivors.addPoints(player, points)
	-- head = the SERVER's call that this hit landed on the head box / a boss weak spot (a helmet that soaked it: no);
	-- the client colours the hitmarker + damage number from it (UI/Hitmarker, FX/DamageNumbers), never from its own ray
	Remotes.get("HitConfirm"):FireClient(player, {
		kind = confirm, points = points, pos = pos, normal = -dir, part = part, zombie = zombie, head = head and not plated,
		damage = dealt, -- the damage fly-off's number (FX/DamageNumbers)
	})
end

return Damage
