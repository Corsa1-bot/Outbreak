-- Shared server pieces for the Map 3 bosses' own brains (Zombie/Bosses/Chief, Overgrown, Director; design
-- assets/design/Map3/BOSS_ABILITIES.md): floor rays, the players' feet, shootable props, player-only walls, a smooth
-- anchored glide the clients draw (World/ZombieSmooth BossLeap* attrs), leg roots, the Studio dev hook + log.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local Shootables = require(script.Parent.Parent.Parent.Services.Shootables)

local LabKit = {}
LabKit.STUDIO = RunService:IsStudio()

function LabKit.logger(tag: string)
	return function(fmt: string, ...)
		if LabKit.STUDIO then
			local line = string.format(fmt, ...)
			_G.LabBossLog = _G.LabBossLog or {}
			table.insert(_G.LabBossLog, string.format("%.2f [%s] %s", os.clock(), tag, line))
			print("[" .. tag .. "] " .. line)
		end
	end
end

function LabKit.flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

function LabKit.flatUnit(v: Vector3): Vector3?
	v = v * Vector3.new(1, 0, 1)
	return v.Magnitude > 0.05 and v.Unit or nil
end

function LabKit.folder(): Folder
	local f = workspace:FindFirstChild("BossProps")
	if not f then
		f = Instance.new("Folder")
		f.Name = "BossProps"
		f.Parent = workspace
	end
	return f
end

-- the floor under (x, z) near height y: a ray from y + up down by up + down; nil when nothing / too steep
function LabKit.floor(params: RaycastParams, pos: Vector3, up: number?, down: number?): Vector3?
	up, down = up or 3, down or 8
	local hit = workspace:Raycast(pos + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), params)
	if hit and hit.Normal.Y > 0.6 then
		return hit.Position
	end
	return nil
end

-- the floor point under a player's root (a ray, players + zombies + props ignored), else root - 2.9
-- (root - 2.9 put the feet 0.24 under the floor on the Studio rig: floor rings drawn there were hidden, Studio 2026-12-19)
local feetParams = RaycastParams.new()
feetParams.FilterType = Enum.RaycastFilterType.Exclude
feetParams.RespectCanCollide = true
function LabKit.feet(root: BasePart): Vector3
	local ignore = { workspace:FindFirstChild("Zombies"), workspace:FindFirstChild("BossProps") }
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(ignore, pl.Character)
		end
	end
	feetParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), feetParams)
	return if hit and hit.Normal.Y > 0.6 then hit.Position else root.Position - Vector3.new(0, 2.9, 0)
end

-- standing players with their root and feet (the floor under them, LabKit.feet)
function LabKit.players(): { { p: Player, root: BasePart, feet: Vector3 } }
	local out = {}
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		if r then
			table.insert(out, { p = p, root = r, feet = LabKit.feet(r) })
		end
	end
	return out
end

-- legs held (encased, webbed): the client's legs run at slow x for time s, no concussion (Boss/Concussion "Legs")
function LabKit.legs(p: Player, time: number, slow: number)
	local now = workspace:GetServerTimeNow()
	p:SetAttribute("StunPower", 0)
	p:SetAttribute("StunTint", "Legs")
	p:SetAttribute("StunnedMult", 1)
	p:SetAttribute("StunnedSlow", slow)
	p:SetAttribute("StunnedUntil", math.max(p:GetAttribute("StunnedUntil") or 0, now + time))
end

-- a shootable prop: an invisible Ghost box (only player shots meet it) in a Model tagged Shootable; every hit counts one
-- of hits whatever the gun (MaxHit). onBroken(model, player?) once.
function LabKit.shootable(name: string, size: Vector3, cf: CFrame, hits: number, onBroken): Model
	local m = Instance.new("Model")
	m.Name = name
	local p = Instance.new("Part")
	p.Name = "Hit"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, true, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.CollisionGroup = "Ghost"
	p.Parent = m
	m.PrimaryPart = p
	m:SetAttribute("Health", hits)
	m:SetAttribute("MaxHealth", hits)
	m:SetAttribute("MaxHit", 1 / hits)
	m:SetAttribute("Armed", true)
	CollectionService:AddTag(m, "Shootable")
	Shootables.onBroken(m, onBroken)
	m.Parent = LabKit.folder()
	return m
end

-- a wall only players meet (PlayerWall: bullets, zombies and the boss pass), invisible (the client draws it)
function LabKit.playerWall(name: string, size: Vector3, cf: CFrame, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, true, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.CollisionGroup = "PlayerWall"
	p.Parent = parent or LabKit.folder()
	return p
end

-- an anchored glide from -> to over time (apex = studs of arc), on the server clock, drawn by every client from the
-- BossLeap* attrs (World/ZombieSmooth) like Zombie/Boss leap(); unlike leap() the root STAYS anchored after (burrow)
function LabKit.glide(model: Model, root: BasePart, from: Vector3, to: Vector3, apex: number, time: number, look: Vector3?)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local dir = LabKit.flatUnit(to - from) or LabKit.flatUnit(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
	look = look or dir
	root.Anchored = true
	local start = workspace:GetServerTimeNow()
	model:SetAttribute("BossLeapFrom", from)
	model:SetAttribute("BossLeapTo", to)
	model:SetAttribute("BossLeapLook", look)
	model:SetAttribute("BossLeapApex", apex)
	model:SetAttribute("BossLeapTime", time)
	model:SetAttribute("BossLeapAt", start)
	while root.Parent and not (hum and hum.Health <= 0) do
		local a = math.min(1, (workspace:GetServerTimeNow() - start) / time)
		local pos = from:Lerp(to, a) + Vector3.new(0, 4 * apex * a * (1 - a), 0)
		root.CFrame = CFrame.lookAt(pos, pos + look)
		if a >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	model:SetAttribute("BossLeapAt", nil)
end

-- Studio: workspace attr DevBossAbility = "<prefix>:<Ability>" -> the ability name once (cleared), else nil
function LabKit.dev(prefix: string): string?
	if not LabKit.STUDIO then
		return nil
	end
	local v = workspace:GetAttribute("DevBossAbility")
	if type(v) ~= "string" then
		return nil
	end
	local kind, ability = v:match("^(%a+):(%w+)$")
	if kind ~= prefix then
		return nil
	end
	workspace:SetAttribute("DevBossAbility", nil)
	return ability
end

-- Studio: workspace attr DevBossQuiet = true: no ability of its own (only the dev hook's), no chase or melee: he stands
-- and idles (clean captures of one ability)
function LabKit.quiet(): boolean
	return LabKit.STUDIO and workspace:GetAttribute("DevBossQuiet") == true
end

-- point in the triangle a b c (flat)
function LabKit.inTriangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3): boolean
	local function side(p1: Vector3, p2: Vector3, p3: Vector3): number
		return (p1.X - p3.X) * (p2.Z - p3.Z) - (p2.X - p3.X) * (p1.Z - p3.Z)
	end
	local d1, d2, d3 = side(p, a, b), side(p, b, c), side(p, c, a)
	local neg = d1 < 0 or d2 < 0 or d3 < 0
	local pos = d1 > 0 or d2 > 0 or d3 > 0
	return not (neg and pos)
end

-- flat distance from p to the segment a-b
function LabKit.segFlat(p: Vector3, a: Vector3, b: Vector3): number
	local ab = LabKit.flat(b - a)
	local ap = LabKit.flat(p - a)
	local len2 = ab:Dot(ab)
	local u = len2 > 1e-6 and math.clamp(ap:Dot(ab) / len2, 0, 1) or 0
	return (ap - ab * u).Magnitude
end

return LabKit
