-- Player abilities, server side (Config/Abilities). The client moves itself (slide, dash, the slam's hop and drop) and
-- tells us when a Ground Slam lands or a Scream releases: Ability:FireServer(kind, pos). Checked here: the ability
-- is the player's equipped one (attr StartAbility), off cooldown, and pos is where the server has them. Then every
-- zombie in reach with nothing solid between takes the hit (falling off to half at the edge), is staggered (attr
-- StunnedUntil, Zombie/Brain stands still) and, for the slam, thrown back. The bosses are hurt but never thrown or
-- stunned. Everyone else sees it through AbilityFX:FireAllClients({ kind, pos, from }).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Abilities)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Survivors = require(script.Parent.Survivors)
local Damage = require(script.Parent.Parent.Zombie.Damage)
local Skills = require(script.Parent.Skills)

local Abilities = {}

local HIT = { GroundSlam = true, Scream = true }
local screaming = {} -- [player] = { endsAt (server time), hit = { [zombie] = true }, last = os.clock() }
local SLACK = 14 -- studs between the reported spot and the server's (lag; the slam's fast drop)
local last = {} -- [player] = { kind = time }

local function hit(player: Player, kind: string, pos: Vector3)
	local cfg = Config[kind]
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return
	end
	local now = workspace:GetServerTimeNow()
	for _, zombie in folder:GetChildren() do
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		local root = zombie:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local off = root.Position - pos
			local d = off.Magnitude
			if d < cfg.Radius and not ZombieUtil.blocked(pos + Vector3.new(0, 1.5, 0), root.Position) then
				local dir = d > 0.1 and off.Unit or Vector3.zAxis
				local part = zombie:FindFirstChild("UpperTorso") or root
				Damage.apply(player, part, cfg.Damage * (1 - 0.5 * d / cfg.Radius), "blast", part.Position, dir)
				local boss = zombie:GetAttribute("Boss") ~= nil
				if not boss and hum.Health > 0 then
					zombie:SetAttribute("StunnedUntil", now + cfg.Stun * (1 - 0.35 * d / cfg.Radius))
					if cfg.Knock and not root.Anchored then
						local flat = Vector3.new(dir.X, 0, dir.Z)
						flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.zAxis
						root.AssemblyLinearVelocity = flat * cfg.Knock * (1 - 0.5 * d / cfg.Radius) + Vector3.new(0, 16, 0)
					end
				end
			end
		end
	end
end

-- one beat of a held scream: the zombies in front of where they look now
local function screamPulse(player: Player, pos, look)
	local s = screaming[player]
	if not s or typeof(pos) ~= "Vector3" or typeof(look) ~= "Vector3" or look.Magnitude < 0.5 then
		return
	end
	local now = workspace:GetServerTimeNow()
	if now > s.endsAt + 0.3 or os.clock() - s.last < Config.Scream.Pulse * 0.7 then
		return
	end
	s.last = os.clock()
	local _, root = Survivors.standing(player)
	if not root or (root.Position - pos).Magnitude > SLACK then
		return
	end
	local cfg = Config.Scream
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = flatLook.Magnitude > 0.05 and flatLook.Unit or Vector3.zAxis
	local cosCone = math.cos(math.rad(cfg.Cone))
	local folder = workspace:FindFirstChild("Zombies")
	for _, zombie in folder and folder:GetChildren() or {} do
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		local zr = zombie:FindFirstChild("HumanoidRootPart")
		if hum and zr and hum.Health > 0 then
			local off = zr.Position - pos
			local flat = Vector3.new(off.X, 0, off.Z)
			local d = off.Magnitude
			if d < cfg.Radius and (d < 4 or flat.Unit:Dot(flatLook) >= cosCone) and not ZombieUtil.blocked(pos + Vector3.new(0, 1.5, 0), zr.Position) then
				if not s.hit[zombie] then
					s.hit[zombie] = true
					local part = zombie:FindFirstChild("UpperTorso") or zr
					Damage.apply(player, part, cfg.Damage * (1 - 0.5 * d / cfg.Radius), "blast", part.Position, off.Unit)
				end
				if zombie:GetAttribute("Boss") == nil and hum.Health > 0 then
					zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil") or 0, s.endsAt + cfg.After))
				end
			end
		end
	end
end

-- skill tree: Slipstream (the slide's burning trail) and Afterimage (the dash cuts through what it passes)
local trailHit = {} -- [zombie] = os.clock() it was last burnt
local function hitAlong(player: Player, a: Vector3, b: Vector3, width: number, damage: number, burn: boolean)
	local _, root = Survivors.standing(player)
	if not root or (root.Position - b).Magnitude > SLACK + 6 or (a - b).Magnitude > 30 then
		return 0
	end
	local seg = b - a
	local len = seg.Magnitude
	local kills = 0
	local folder = workspace:FindFirstChild("Zombies")
	for _, zombie in folder and folder:GetChildren() or {} do
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		local zr = zombie:FindFirstChild("HumanoidRootPart")
		if hum and zr and hum.Health > 0 then
			local t = len > 0.01 and math.clamp((zr.Position - a):Dot(seg) / (len * len), 0, 1) or 0
			local d = ((a + seg * t) - zr.Position) * Vector3.new(1, 0.5, 1)
			if d.Magnitude < width and (not burn or os.clock() - (trailHit[zombie] or 0) > 0.4) then
				trailHit[zombie] = os.clock()
				local part = zombie:FindFirstChild("UpperTorso") or zr
				Damage.apply(player, part, damage, "blast", part.Position, len > 0.01 and seg.Unit or Vector3.zAxis)
				if hum.Health <= 0 then
					kills += 1
				end
			end
		end
	end
	return kills
end

local function onAbility(player: Player, kind, pos, look)
	if kind == "ScreamPulse" then
		return screamPulse(player, pos, look)
	end
	if kind == "SlideTrail" and typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
		if player:GetAttribute("StartAbility") == "Slide" and Skills.has(player, "Slipstream") then
			hitAlong(player, look, pos, 3, 30, true)
		end
		return
	end
	if kind == "DashHit" and typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
		local mine = last[player] or {}
		last[player] = mine
		if player:GetAttribute("StartAbility") == "Dash" and Skills.has(player, "Afterimage") and os.clock() - (mine.DashHit or 0) > 0.5 then
			mine.DashHit = os.clock()
			local kills = hitAlong(player, look, pos, 3.5, 90, false)
			if kills > 0 and Skills.has(player, "Overkill") then
				-- Chain Reaction (Afterimage + Overkill): a dash kill reloads the gun in your hands
				local Combat = require(script.Parent.Combat)
				local w = player:GetAttribute("Weapon")
				local ok, size = pcall(Combat.magSize, player, w)
				if ok and size then
					player:SetAttribute("Mag", math.max(player:GetAttribute("Mag") or 0, size))
				end
			end
		end
		return
	end
	if type(kind) ~= "string" or not HIT[kind] or typeof(pos) ~= "Vector3" then
		return
	end
	if player:GetAttribute("StartAbility") ~= kind then
		return
	end
	local _, root = Survivors.standing(player)
	if not root or (root.Position - pos).Magnitude > SLACK then
		return
	end
	local mine = last[player] or {}
	last[player] = mine
	local now = os.clock()
	-- the last two uses; a use needs the one `charges` back to be a cooldown old (x0.8 for lag). Ghost Step = two
	-- charges, so the second can come right after the first (a flat 0.3 cooldown dropped a second slam under 3 s)
	local uses = mine[kind] or {}
	mine[kind] = uses
	local charges = if Skills.has(player, "GhostStep") then 2 else 1
	if #uses >= charges and now - uses[#uses - charges + 1] < Config[kind].Cooldown * 0.8 then
		return
	end
	table.insert(uses, now)
	if #uses > 2 then
		table.remove(uses, 1)
	end
	hit(player, kind, pos)
	if kind == "Scream" then
		-- the roar goes on: the client sends ScreamPulse beats with where it looks (screamPulse above); everyone it
		-- reached in the first blast also stays stunned until After s past the end
		local cfg = Config.Scream
		local endsAt = workspace:GetServerTimeNow() + (cfg.Time - cfg.Release)
		local s = { endsAt = endsAt, hit = {}, last = 0 }
		screaming[player] = s
		local folder = workspace:FindFirstChild("Zombies")
		for _, zombie in folder and folder:GetChildren() or {} do
			local zr = zombie:FindFirstChild("HumanoidRootPart")
			if zr and (zr.Position - pos).Magnitude < cfg.Radius then
				s.hit[zombie] = true
				if zombie:GetAttribute("Boss") == nil and (zombie:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow() then
					zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil"), endsAt + cfg.After))
				end
			end
		end
		task.delay(cfg.Time + 1, function()
			if screaming[player] == s then
				screaming[player] = nil
			end
		end)
	end
	Remotes.get("AbilityFX"):FireAllClients({ kind = kind, pos = pos, from = player })
end

function Abilities.start()
	Remotes.get("Ability").OnServerEvent:Connect(onAbility)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
		screaming[player] = nil
	end)
end

return Abilities
