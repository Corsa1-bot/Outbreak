-- Bullet tracers, one pooled system for everyone's plain rounds (Vault Cell element guns draw their own: FX/ElementFX).
-- Tracer.fly(from, to): a teammate's round (FX/Others): a short warm streak flying muzzle -> hit, world-fixed.
-- Tracer.own(gun, origin, shots): our own rounds (2026-12-19, user: "i thought we added bullet tracers where did that go
-- for guns?" - plain guns never drew our own): thinner, fainter, from the viewmodel muzzle to the hit. Called from
-- FX/ElementFX.own (Combat/Gun calls that after every Fire) when the gun has no element. Rules (lessons/vfx, review V17
-- + V22): the start follows the muzzle each frame, the end rides with the camera's position (strafing never slides it
-- off the impact), nothing at point blank, a pellet gun draws only the pellet nearest the crosshair, none while aimed
-- through a magnified scope (the lens view would show a line from under the reticle).
-- Pool + per-frame loop (perf pass #488), capped by FX/Quality (performance mode = the lowest budget).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Quality = require(script.Parent.Quality)

local Tracer = {}

local MAX_TRACERS = 48
local OWN_GAP = 0.05 -- s between our own tracers (a fast full-auto stream still reads as one per round)
local SCOPE_ZOOM = 2.5 -- aimed through an optic at this zoom or more: no own tracer
local TEAM_COLOR = Color3.fromRGB(255, 214, 140)
local OWN_COLOR = Color3.fromRGB(226, 194, 150) -- (dimmer than the team colour: Neon glows by its colour; 255,226,170
-- at T 0.25 read as a solid white stick, lead 2026-12-19)

local flying = {} -- { part, from, dir, len, t0, dur, own? = { muzzle(), to, cam0 } }
local spare = {}
local clamp = math.clamp
local ownAt = -math.huge

local function part(width: number, color: Color3, transparency: number): BasePart
	local p = table.remove(spare)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
	end
	p.Color = color
	p.Transparency = transparency
	p.Size = Vector3.new(width, width, 1)
	return p
end

local function launch(p: BasePart, from: Vector3, to: Vector3, streak: number, speed: number, own)
	local len = (to - from).Magnitude
	p.Size = Vector3.new(p.Size.X, p.Size.Y, math.min(len, streak))
	local dir = (to - from).Unit
	p.CFrame = CFrame.lookAt(from + dir * p.Size.Z / 2, to)
	p.Parent = workspace.CurrentCamera
	-- (our own lives a frame or two longer: at 60 fps a 0.04 s line at 25 studs was 2 frames, too quick to see)
	table.insert(flying, { p, from, dir, len, os.clock(), clamp(len / speed, if own then 0.06 else 0.04, 0.12), own })
end

-- a teammate's plain round (FX/Others)
function Tracer.fly(from: Vector3, to: Vector3)
	if (to - from).Magnitude < 0.5 or #flying >= Quality.cap(MAX_TRACERS, 12) then
		return
	end
	launch(part(0.06, TEAM_COLOR, 0), from, to, 6, 600, nil)
end

-- where our round leaves: the viewmodel gun's muzzle (FX/GunFX), else low right of the eye
local function muzzle(): Vector3
	local at = require(script.Parent.GunFX).muzzleAt()
	if at then
		return at
	end
	return (workspace.CurrentCamera.CFrame * CFrame.new(0.45, -0.4, -1.4)).Position
end

local function scoped(gun: string): boolean
	local Aim = require(script.Parent.Parent.Combat.Aim)
	return Aim.amount() > 0.5 and Aim.zoom() >= SCOPE_ZOOM
end

-- shots = Combat/Gun's casts: { {dir, hit, hitPos, ...} } per pellet
function Tracer.own(gun: string, origin: Vector3, shots)
	local cfg = Weapons[gun]
	if type(cfg) ~= "table" or not cfg.Mag or not shots[1] then
		return
	end
	local clock = os.clock()
	if clock - ownAt < OWN_GAP or #flying >= Quality.cap(MAX_TRACERS, 12) or scoped(gun) then
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	local look = cam.LookVector
	-- one line per pull on a pellet gun: the pellet nearest the crosshair (V17)
	local best, bestDot = shots[1], -2
	for _, s in shots do
		local d = s[1]:Dot(look)
		if d > bestDot then
			best, bestDot = s, d
		end
	end
	local range = math.min(cfg.Range or 200, 300)
	local to = if typeof(best[3]) == "Vector3" then best[3] else origin + best[1] * range
	local from = muzzle()
	-- point blank (the hit nearer than the muzzle along the aim, or right at it): no line
	if (to - origin):Dot(look) < (from - origin):Dot(look) + 2 then
		return
	end
	ownAt = clock
	launch(part(0.026, OWN_COLOR, 0.42), from, to, 5, 600, { muzzle, to, cam.Position })
end

RunService.RenderStepped:Connect(function()
	if #flying == 0 then
		return
	end
	local now = os.clock()
	local camPos = workspace.CurrentCamera.CFrame.Position
	for i = #flying, 1, -1 do
		local f = flying[i]
		local p, from, dir, len = f[1], f[2], f[3], f[4]
		local u = (now - f[5]) / f[6]
		if u >= 1 then
			p.Parent = nil
			table.insert(spare, p)
			table.remove(flying, i)
		else
			local own = f[7]
			if own then
				-- our own: from the muzzle now to the hit carried along with us (lessons/vfx "Own tracers")
				from = own[1]()
				local to = own[2] + (camPos - own[3])
				local d = to - from
				len = d.Magnitude
				if len < 0.1 then
					continue
				end
				dir = d / len
			end
			-- the streak's centre runs from half a streak past the muzzle to half one short of the hit
			local half = math.min(p.Size.Z, len) / 2
			local at = from + dir * (half + math.max(len - 2 * half, 0) * u)
			p.CFrame = CFrame.lookAt(at, at + dir)
		end
	end
end)

return Tracer
