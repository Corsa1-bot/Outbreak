-- Instant hit feedback (user 2026-12-19: "improve hitreg on zombies wherever we can ... compromises for ping"). The
-- hitmarker, its tick and the damage number used to wait for the server's HitConfirm: a full round trip after the shot
-- (measured 330-370 ms at a simulated 300 ms link). Now the shooter's client shows them the frame it fires, from its own
-- ray and the server's own maths (Shared/Modules/Kill, a lower bound like World/Ragdolls), and flinches the zombie.
-- The server stays the judge: its HitConfirm then corrects what was shown (kill / headshot look, the real damage), and a
-- hit it refused comes back on HitReject (rare since shots are judged where the shooter saw the zombie: Zombie/Rewind),
-- which takes the number back. UI/Hitmarker + FX/DamageNumbers listen HERE (one HitConfirm connection matches each
-- server word to its prediction, then hands both on), never on HitConfirm themselves.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ZConfig = require(ReplicatedStorage.Shared.Config.Zombies)
local Kill = require(ReplicatedStorage.Shared.Modules.Kill)
local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)
local ZombieFlinch = require(script.Parent.Parent.World.ZombieFlinch)

local me = Players.LocalPlayer

local HitPredict = {}

local KEEP = 1.5 -- s a prediction waits for the server's word (then it counts as refused: a whole shot the server
-- dropped before judging any zombie, rate / origin / empty mag, sends no HitReject)

-- plain callback lists (a BindableEvent would copy the tables, and the listeners write into them)
local function signal()
	local fns = {}
	return {
		Connect = function(_, fn)
			table.insert(fns, fn)
		end,
		Fire = function(_, ...)
			for _, fn in fns do
				task.spawn(fn, ...)
			end
		end,
	}
end
HitPredict.shown = signal() -- (e) once per zombie per shot: { zombie, part, pos, normal, head, damage?, n, prediction }
HitPredict.confirmed = signal() -- (info, prediction?) every server HitConfirm, with the prediction it settles (or nil)
HitPredict.rejected = signal() -- (prediction) a pellet the server refused

local pending = {} -- [zombie] = { { at, n, head, per, entry? } ... } oldest first

local function prune(list, now)
	while list[1] and (now - list[1].at > KEEP or list[1].n <= 0) do
		local p = table.remove(list, 1)
		for _ = 1, p.n do
			HitPredict.rejected:Fire(p) -- (no word in time: take each pellet's share back)
		end
		p.n = 0
	end
end

-- the server's word on one pellet at this zombie: the oldest open prediction for it (nil = none: show as usual)
function HitPredict.take(zombie: Instance?)
	local list = zombie and pending[zombie]
	if not list then
		return nil
	end
	prune(list, os.clock())
	local p = list[1]
	if not p then
		pending[zombie] = nil
		return nil
	end
	p.n -= 1
	return p
end

-- Combat/Gun, the frame a shot leaves: shots = the Fire payload { {dir, hit, hitPos, hit2, hitPos2, ...}, ... }
function HitPredict.shot(name: string, cfg, origin: Vector3, shots)
	if type(cfg) ~= "table" or cfg.Projectile or cfg.Chain or cfg.Cone then
		return -- area guns: the server picks who they hit
	end
	local level = Weapons.Levels[me:GetAttribute("Level_" .. name) or 1] or Weapons.Levels[1]
	local base = cfg.Damage * (level.Damage or 1)
	local now = os.clock()
	local byZombie = {}
	for _, s in shots do
		local dir = s[1]
		local mult = 1
		for k = 0, cfg.Penetration or 0 do
			local hit, pos = s[2 + 2 * k], s[3 + 2 * k]
			if typeof(hit) ~= "Instance" or typeof(pos) ~= "Vector3" or typeof(dir) ~= "Vector3" or not hit:IsA("BasePart") then
				break
			end
			if k > 0 then
				mult *= cfg.PenDamage or 1
			end
			local zombie = Zombies.modelOf(hit)
			local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 or zombie:GetAttribute("Invulnerable") then
				break
			end
			local zone = Kill.zone(hit, pos)
			local head = zone == "Head" or zone == "Weak"
			local boss = zombie:GetAttribute("Boss") ~= nil
			local f = cfg.Falloff
			local share = f and 1 - (1 - f[3]) * math.clamp(((pos - origin).Magnitude - f[1]) / (f[2] - f[1]), 0, 1) or 1
			local dmg = base * share * mult * (head and Kill.gunHead(cfg) or 1) * ZConfig.HitMult[if zone == "Weak" then "Head" else zone]
			local t = ZConfig.Types[zombie.Name]
			if t and t.Armour and (zone == "Torso" or zone == "Neck") then
				dmg *= t.Armour
			elseif t and t.Helmet and zone == "Head" and zombie:GetAttribute("Helmet") then
				dmg *= t.Helmet
			end
			local e = byZombie[zombie]
			if not e then
				e = { zombie = zombie, part = hit, pos = pos, normal = -dir.Unit, head = false, damage = 0, n = 0, boss = boss }
				byZombie[zombie] = e
			end
			e.n += 1
			e.head = e.head or head
			e.damage += dmg
			if k == 0 and e.n == 1 then
				ZombieFlinch.hit(zombie, hit, dir.Unit, nil)
			end
		end
	end
	for zombie, e in byZombie do
		if e.boss then
			e.damage = nil -- a boss's head / core maths has upgrades the client can't see: the server's number shows
		end
		local list = pending[zombie] or {}
		pending[zombie] = list
		local p = { at = now, n = e.n, head = e.head, per = e.damage and e.damage / e.n }
		table.insert(list, p)
		e.prediction = p -- FX/DamageNumbers hangs its label on it (p.entry) so the server's numbers can correct it
		HitPredict.shown:Fire(e)
	end
end

-- the server's word: each HitConfirm settles the oldest open prediction at that zombie; a refused hit (Services/Combat
-- HitReject) gives one pellet back
task.spawn(function()
	local Remotes = require(ReplicatedStorage.Shared.Remotes)
	Remotes.get("HitConfirm").OnClientEvent:Connect(function(info)
		if type(info) ~= "table" then
			return
		end
		local p = typeof(info.zombie) == "Instance" and HitPredict.take(info.zombie) or nil
		HitPredict.confirmed:Fire(info, p)
	end)
end)
task.spawn(function()
	local remote = require(ReplicatedStorage.Shared.Remotes).get("HitReject")
	remote.OnClientEvent:Connect(function(info)
		if type(info) == "table" and typeof(info.zombie) == "Instance" then
			local p = HitPredict.take(info.zombie)
			if p then
				HitPredict.rejected:Fire(p)
			end
		end
	end)
end)

-- tidy: zombies gone
task.spawn(function()
	while true do
		task.wait(2)
		local now = os.clock()
		for z, list in pending do
			prune(list, now)
			if #list == 0 or not z.Parent then
				pending[z] = nil
			end
		end
	end
end)

return HitPredict
