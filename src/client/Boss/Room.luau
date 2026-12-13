-- Room light beats for boss abilities (the Vault Cell rule: a big moment moves the ROOM, not just the prop). Grab the map's
-- lights round a point, drive them per frame (dim, tint, stutter, strobe, surge), release them: each light goes back to
-- exactly what it was when the FIRST effect grabbed it, however many effects overlap (a blackout under a Warden quake).
--   local h = Room.grab(center, radius)   -- h.lights = { { light, base, color, range, d (distance), pos } }
--   Room.drive(h, function(s, dt) s.light.Brightness = s.base * k end)   -- per frame until Room.release(h)
--   Room.flicker(center, radius, time, depth)   -- a one-off irregular stutter (lamps buzzing on a ground hit)
local RunService = game:GetService("RunService")

local Room = {}
local rng = Random.new()

local held = {} -- light -> { base, color, range, n }
local handles = {} -- handle -> driver fn
local cache, cachedAt = {}, -99

local function lights()
	if os.clock() - cachedAt < 8 then
		return cache
	end
	cachedAt = os.clock()
	table.clear(cache)
	local map = workspace:FindFirstChild("Map")
	for _, d in map and map:GetDescendants() or {} do
		if d:IsA("Light") then
			local p = d.Parent
			local pos = p and (p:IsA("BasePart") and p.Position or p:IsA("Attachment") and p.WorldPosition)
			if pos then
				table.insert(cache, { light = d, pos = pos })
			end
		end
	end
	return cache
end

function Room.grab(center: Vector3, radius: number)
	local h = { lights = {}, center = center }
	for _, l in lights() do
		local d = (l.pos - center).Magnitude
		if d < radius and l.light.Parent then
			local s = held[l.light]
			if not s then
				s = { base = l.light.Brightness, color = l.light.Color, range = l.light.Range, n = 0 }
				held[l.light] = s
			end
			s.n += 1
			table.insert(h.lights, { light = l.light, base = s.base, color = s.color, range = s.range, d = d, pos = l.pos,
				seed = rng:NextNumber(0, 100) })
		end
	end
	return h
end

function Room.drive(h, fn)
	handles[h] = fn
end

function Room.release(h)
	if not h or h.released then
		return
	end
	h.released = true
	handles[h] = nil
	for _, s in h.lights do
		local hold = held[s.light]
		if hold then
			hold.n -= 1
			if hold.n <= 0 then
				held[s.light] = nil
				s.light.Brightness, s.light.Color, s.light.Range = hold.base, hold.color, hold.range
			end
		end
	end
end

-- an irregular stutter: lamps near the hit drop out and buzz back over `time` s (nearer = deeper + longer)
function Room.flicker(center: Vector3, radius: number, time: number, depth: number?)
	local h = Room.grab(center, radius)
	local t0 = os.clock()
	depth = depth or 0.9
	for _, s in h.lights do
		s.steps = {}
		local t, near = 0, 1 - s.d / radius
		while t < time * (0.5 + 0.5 * near) do
			table.insert(s.steps, { t, rng:NextNumber() < 0.55 and (1 - depth * (0.6 + 0.4 * near)) or 1 })
			t += rng:NextNumber(0.03, 0.11)
		end
	end
	Room.drive(h, function(s)
		local u = os.clock() - t0
		local level = 1
		for _, step in s.steps do
			if step[1] <= u then
				level = step[2]
			else
				break
			end
		end
		s.light.Brightness = s.base * level
	end)
	task.delay(time + 0.05, Room.release, h)
	return h
end

RunService.RenderStepped:Connect(function(dt)
	for h, fn in handles do
		for _, s in h.lights do
			if s.light.Parent then
				fn(s, dt)
			end
		end
	end
end)

return Room
