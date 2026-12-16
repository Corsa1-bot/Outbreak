-- Who casts a shadow right now, both maps (2026-12-16, user: "maybe the shadows stuff ... max to help fps" / "we dont want
-- game quality or lighting to get worsened"). At the game's hour (ClockTime 5) the moon's own light comes from under the
-- horizon: it shows nothing, yet every caster on the map was drawn again for each of its shadow layers (1,500-2,000 draws
-- a frame beside 300-1,200 for the picture). What does throw a shadow you can see: the flashlight, a few lamps, boss and
-- cutscene lights. So: a thing casts while a lit, shadow-throwing light reaches it, and not otherwise.
--   * the buildings always cast (they also keep the sky's light out of the rooms): KEEP
--   * everything else in the map, the horde, ClientFX and the other players: by light, checked every STEP s
--   * CastShadow in the place = "may cast"; this only ever turns those off and back on
-- Studio: workspace attr DevAllShadows = true casts everything again, to compare looks.
local Players = game:GetService("Players")

local Shadows = {}

local me = Players.LocalPlayer

local STEP = 0.2
local BAND = 5 -- studs between on and off, so nothing flickers on the line
local SMALL_LIMB = 0.9 -- studs: a horde's fingers, teeth and buckles never cast
local KEEP = { "Static_Roofs", "Static_Walls", "Shell_", "Roof_", "HallWalls", "HallColumns" }

type Unit = { parts: { [BasePart]: boolean }, n: number, main: BasePart, r: number, still: boolean, on: boolean }

local units: { [Instance]: Unit } = {}
local unitOf: { [BasePart]: Instance } = {}
local lights: { [Light]: boolean } = {} -- true: a lamp of the map
local map: Instance
local lampsForBodies = false -- Blackwell's two lamps were set up with the furniture casting nothing: only bodies cast there

local function kept(p: BasePart): boolean
	local parent = p.Parent
	if p.ExtentsCFrame.Position.Y + p.ExtentsSize.Y / 2 < 0.3 then
		return false -- underground there is no sky to keep out
	end
	for _, name in KEEP do
		if p.Name:find(name, 1, true) or (parent and parent.Name:find(name, 1, true)) then
			return true
		end
	end
	return false
end

local function adopt(p: Instance, key: Instance?)
	if not p:IsA("BasePart") or not p.CastShadow or unitOf[p] or kept(p) then
		return
	end
	local k = key or (if p.Anchored then p else p:FindFirstAncestorWhichIsA("Model") or p) -- what stands still goes piece by piece
	local u = units[k]
	if not u then
		u = { parts = {}, n = 0, main = p, r = 0, still = k == p, on = false }
		units[k] = u
	end
	u.parts[p] = true
	u.n += 1
	u.r = math.max(u.r, (p.Position - u.main.Position).Magnitude + p.Size.Magnitude / 2)
	unitOf[p] = k
	p.CastShadow = u.on
end

local function drop(p: Instance)
	local k = unitOf[p :: any]
	if not k then
		return
	end
	unitOf[p :: any] = nil
	;(p :: any).CastShadow = true -- (moved, not gone: it may be adopted again)
	local u = units[k]
	u.parts[p :: any] = nil
	u.n -= 1
	if u.n == 0 then
		units[k] = nil
	elseif u.main == p then
		u.main = next(u.parts) :: any
	end
end

local function watch(root: Instance, keyOf: ((Instance) -> Instance?)?)
	local function one(d: Instance)
		adopt(d, keyOf and keyOf(d))
	end
	root.DescendantAdded:Connect(one)
	root.DescendantRemoving:Connect(drop)
	for _, d in root:GetDescendants() do
		one(d)
	end
end

-- a zombie: one unit, small pieces out of it for good
local function zombieOf(horde: Instance): (Instance) -> Instance?
	return function(d: Instance): Instance?
		if d:IsA("BasePart") and d.CastShadow and math.max(d.Size.X, d.Size.Y, d.Size.Z) < SMALL_LIMB then
			d.CastShadow = false
		end
		local at = d
		while at.Parent and at.Parent ~= horde do
			at = at.Parent
		end
		return at
	end
end

local function light(d: Instance)
	if d:IsA("Light") then
		lights[d] = d:IsDescendantOf(map)
	end
end

local function nearestOn(p: BasePart, at: Vector3): number -- studs from the part's box
	local d, h = p.CFrame:PointToObjectSpace(at), p.Size / 2
	return Vector3.new(math.max(math.abs(d.X) - h.X, 0), math.max(math.abs(d.Y) - h.Y, 0), math.max(math.abs(d.Z) - h.Z, 0)).Magnitude
end

-- a fixed spot (headlights, work lamps) only throws what stands in its cone; generous, the part's whole ball counts.
-- Not the flashlight: it turns faster than STEP
local function inCone(p: BasePart, at: Vector3, dir: Vector3, slope: number): boolean
	local v, ball = p.Position - at, p.Size.Magnitude / 2 + 2
	local along = v:Dot(dir)
	return along > -ball and (v - dir * along).Magnitude < math.max(along + ball, 0) * slope + ball
end

local function pass()
	local reach: { { at: Vector3, far: number, bodies: boolean, dir: Vector3?, slope: number } } = {}
	local all = workspace:GetAttribute("DevAllShadows") == true
	if not me:GetAttribute("PerfMode") then
		for l, ofMap in lights do
			if l.Enabled and (l :: any).Shadows and l.Brightness > 0.02 then
				local h = l.Parent
				local at = h and (if h:IsA("BasePart") then h.Position elseif h:IsA("Attachment") then h.WorldPosition else nil)
				if at then
					local dir, slope = nil, 0
					if ofMap and l:IsA("SpotLight") and l.Angle < 150 and (h :: Instance):IsA("BasePart") then
						dir = (h :: BasePart).CFrame:VectorToWorldSpace(Vector3.fromNormalId(l.Face))
						slope = math.tan(math.rad(l.Angle / 2))
					end
					table.insert(reach, { at = at, far = (l :: any).Range, bodies = ofMap and lampsForBodies, dir = dir, slope = slope })
				end
			end
		end
	end
	for _, u in units do
		local on = all
		for _, l in reach do
			if on then
				break
			elseif not (l.bodies and u.still) then
				local far = l.far + (if u.on then BAND else 0)
				on = if u.still
					then nearestOn(u.main, l.at) < far and (l.dir == nil or inCone(u.main, l.at, l.dir, l.slope))
					else (u.main.Position - l.at).Magnitude - u.r < far
			end
		end
		if on ~= u.on then
			u.on = on
			for p in u.parts do
				p.CastShadow = on
			end
		end
	end
end

function Shadows.start()
	map = workspace:WaitForChild("Map")
	lampsForBodies = map:WaitForChild("Level1"):GetAttribute("Map") == "Blackwell"
	task.wait(1) -- client dressing settles first
	for _, d in workspace:GetDescendants() do
		light(d)
	end
	workspace.DescendantAdded:Connect(light)
	workspace.DescendantRemoving:Connect(function(d)
		lights[d :: any] = nil
	end)
	watch(map)
	for _, name in { "Zombies", "ClientFX" } do
		task.spawn(function()
			local f = workspace:WaitForChild(name, 60)
			if f then
				watch(f, if name == "Zombies" then zombieOf(f) else nil)
			end
		end)
	end
	local function join(p: Player)
		if p == me then
			return
		end
		local function body(c: Model)
			watch(c, function()
				return c
			end)
		end
		p.CharacterAdded:Connect(body)
		if p.Character then
			body(p.Character)
		end
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do
		join(p)
	end
	while true do
		pass()
		task.wait(STEP)
	end
end

return Shadows
