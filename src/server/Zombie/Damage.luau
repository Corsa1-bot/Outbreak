-- A player's bullet or knife hitting a zombie: hit zones, gore, kill, points, HitConfirm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Boss = require(ReplicatedStorage.Shared.Config.Boss)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gore = require(script.Parent.Gore)
local Survivors = require(script.Parent.Parent.Services.Survivors)
local PlayerData = require(script.Parent.Parent.Services.PlayerData)
local Upgrades = require(script.Parent.Parent.Services.Upgrades)

local Damage = {}

local TORSO = { UpperTorso = true, LowerTorso = true, HumanoidRootPart = true }
local CORE = { Core = true, CoreSac = true } -- boss cores (the Behemoth's chest, the new bosses' glowing hearts)

function Damage.zone(part: BasePart, pos: Vector3): string
	-- user 2026-11-26: every boss's glowing core (the middle of the chest) is its weak point: x WeakMult on top of a headshot
	if part.Name:sub(1, 8) == "WeakSpot" or CORE[part.Name] then
		return "Weak"
	elseif part.Name == "Head" then
		return "Head"
	end
	-- kit-built bosses: the core is cosmetic (no query) inside the chest box, so test the hit point against it
	if part.Name == "UpperTorso" then
		for _, c in part:GetChildren() do
			if CORE[c.Name] and c:IsA("BasePart") then
				local p = c.CFrame:PointToObjectSpace(pos)
				local h = c.Size / 2 + Vector3.new(0.6, 0.6, 0.6)
				-- front half only, any depth (the ray stops on the chest box, in front of the core)
				if math.abs(p.X) < h.X and math.abs(p.Y) < h.Y and part.CFrame:PointToObjectSpace(pos).Z < 0 then
					return "Weak"
				end
			end
		end
	end
	local localPos = part.CFrame:PointToObjectSpace(pos)
	if part.Name == "UpperTorso" and localPos.Y > part.Size.Y / 2 - 0.5 and math.abs(localPos.X) < part.Size.X * 0.3 then
		return "Head" -- the top of the neck line, right under the jaw
	elseif part.Name == "UpperTorso" and localPos.Y > part.Size.Y * 0.3 then
		return "Neck"
	elseif TORSO[part.Name] then
		return "Torso"
	end
	return "Limb"
end

-- A gun's head share on top of HitMult.Head (Config/Weapons HeadMult, floored at Zombies.GunHeadMultMin).
function Damage.gunHead(cfg): number
	return math.max(type(cfg) == "table" and cfg.HeadMult or 1, Zombies.GunHeadMultMin)
end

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

function Damage.apply(player: Player, part: BasePart, amount: number, kind: string, pos: Vector3, dir: Vector3)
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
		mult = zone == "Weak" and (Boss.HeadMult + headAdd) * Boss.WeakMult or zone == "Head" and Boss.HeadMult + headAdd or Zombies.HitMult[zone]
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

	-- armour: a vest soaks body hits, a helmet eats one head hit and flies off (sparks instead of blood)
	local t = Zombies.Types[zombie.Name]
	local plated = false
	if t and t.Armour and (zone == "Torso" or zone == "Neck") then
		dealt *= t.Armour
		plated = true
	elseif t and t.Helmet and zone == "Head" and zombie:GetAttribute("Helmet") then
		dealt *= t.Helmet
		plated = true
		Gore.knockHelmet(zombie, dir)
	end
	if not boss and (workspace:GetAttribute("PowerUpOneShot") or 0) > workspace:GetServerTimeNow() then
		dealt = math.max(dealt, hum.Health) -- One Shot drop (bosses shrug it off)
	end
	local before = hum.Health
	local killing = dealt >= hum.Health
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
		hum.Health = 0
		if boss then
			points, confirm = Boss.Points.Kill, zone == "Weak" and "head" or "kill"
			for _, p in Survivors.list() do
				PlayerData.addPassXP(p, Market.Pass.XP.Boss)
			end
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
