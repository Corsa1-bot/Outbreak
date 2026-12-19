-- Lag compensation for shots at zombies (user 2026-12-19: "improve hitreg on zombies ... compromises for ping").
-- A client aims at the zombie it DRAWS: where the server had it a round trip plus Roblox's interpolation buffer ago.
-- Every zombie root's CFrame is kept for the last KEEP s; a shot is judged against the hit part where it stood at any
-- moment from (now - the shooter's round trip - INTERP - SLACK) to now, capped at MAX. Anchored moves (pounces, vaults,
-- story entries, boss leaps: velocity 0) are covered too, which the old "speed x 0.35 s" allowance missed.
-- The rewind only moves the box the hit point must land in; the client still names the part it hit (Services/Combat).
local RunService = game:GetService("RunService")

local Rewind = {}

local KEEP = 0.6 -- s of history per zombie
local SIZE = 48 -- samples kept (60 Hz x 0.6 s = 36, with room for a fast server)
local MAX = 0.4 -- s: the furthest back a shot is judged (a 300 ms round trip + the interpolation buffer)
local INTERP = 0.1 -- s: how far behind the latest update a client draws other bodies (Roblox interpolation)
local SLACK = 0.06 -- s either side: the round trip estimate is noisy
Rewind.MAX = MAX

local hist = {} -- [root] = { i = newest index, n = count, t = { os.clock() }, cf = { CFrame } }

local function track(z: Instance)
	local root = z:IsA("Model") and (z:FindFirstChild("HumanoidRootPart") or z:WaitForChild("HumanoidRootPart", 5))
	if root and root:IsA("BasePart") and not hist[root] then
		hist[root] = { i = 0, n = 0, t = table.create(SIZE, 0), cf = table.create(SIZE, root.CFrame) }
	end
end

-- (never yields: it runs inside Combat.start at boot, before Services/Zombies has made the folder)
function Rewind.start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Zombies")
		folder.ChildAdded:Connect(function(z)
			task.spawn(track, z)
		end)
		for _, z in folder:GetChildren() do
			task.spawn(track, z)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for root, h in hist do
			if not root.Parent then
				hist[root] = nil
				continue
			end
			local i = h.i % SIZE + 1
			h.i, h.n = i, math.min(h.n + 1, SIZE)
			h.t[i], h.cf[i] = now, root.CFrame
		end
	end)
end

-- how far back this shot's target was drawn: the shooter's round trip (Roblox's ping, or twice the shot's own uplink
-- when the client stamped it with GetServerTimeNow) + the interpolation buffer, capped at MAX
function Rewind.window(player: Player, sentAt: number?): number
	local ping = player:GetNetworkPing()
	if type(sentAt) == "number" and sentAt == sentAt then
		local up = workspace:GetServerTimeNow() - sentAt
		if up > 0 and up < 1 then
			ping = math.max(ping, up * 2)
		end
	end
	return math.min(ping + INTERP, MAX)
end

-- studs from p to the box (cf, size); 0 inside
local function outside(cf: CFrame, size: Vector3, p: Vector3): number
	local q = cf:PointToObjectSpace(p)
	local h = size / 2
	return Vector3.new(math.max(math.abs(q.X) - h.X, 0), math.max(math.abs(q.Y) - h.Y, 0), math.max(math.abs(q.Z) - h.Z, 0)).Magnitude
end

-- the closest the hit point came to `part` (its box, carried with its zombie's root) over the last `back` s, and how
-- many s ago that was. Parts that don't ride a tracked root are judged where they are now.
function Rewind.miss(part: BasePart, hitPos: Vector3, back: number, root: BasePart?): (number, number)
	local best, ago = outside(part.CFrame, part.Size, hitPos), 0
	local h = root and hist[root]
	if not h or best == 0 then
		return best, ago
	end
	local rel = root.CFrame:ToObjectSpace(part.CFrame)
	local now = os.clock()
	local oldest = now - math.min(back + SLACK, KEEP)
	local i = h.i
	for _ = 1, h.n do
		local t = h.t[i]
		if t < oldest then
			break
		end
		local d = outside(h.cf[i] * rel, part.Size, hitPos)
		if d < best then
			best, ago = d, now - t
			if d == 0 then
				break
			end
		end
		i = (i - 2) % SIZE + 1
	end
	return best, ago
end

return Rewind
