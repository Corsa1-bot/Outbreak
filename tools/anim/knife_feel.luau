-- lune run tools/anim/knife_feel.luau : the plain knife's feel offline at 60 fps (user 2026-12-01: smoother, swift, no
-- clunk chaining slashes or on the quick-knife). Replays Combat/Knife + Viewmodel's rules (Cooldown + click buffer, the
-- chain blend from the current pose, KEY_FRAME, the quick-knife rise / drop) on MeleeMoves' real keys and prints, per
-- scenario, the knife tip's screen path (H units: x from centre, y from the top) and its worst one-frame velocity change
-- (a "pop": the tip's direction or speed changing in a single frame).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local rad = math.rad

local src = fs.readFile("src/client/Combat/MeleeMoves.luau")
src = src:gsub("%-%- Studio tuning: LocalPlayer attr DevKeys.-\nreturn MeleeMoves", "return MeleeMoves")
local MM = luau.load(src, { debugName = "MeleeMoves", environment = setmetatable({ Vector3 = Vector3, CFrame = CFrame, math = math }, { __index = _G }) })()

local ELBOW = CFrame.new(0.1, -0.35, 0.6)
local HOLD = CFrame.new(0.460, -0.380, -0.725) * CFrame.Angles(rad(79.7), rad(123.2), rad(-98.3))
local KF = CFrame.identity -- (the keys are authored on HOLD: tools/anim/melee_author.py)
local TIP = Vector3.new(-0.0095, 0.5837, -0.3987) -- grip frame (Studio, 2026-12-01)
local QUICK_IN, QUICK_OUT = 0.11, 0.32
local QUICK_LOW = CFrame.new(0.08, -0.75, 0.15) * CFrame.Angles(rad(-35), 0, rad(-12))
local BLEND = 0.12
local COOLDOWN, BUFFER = 0.42, 0.2
local MOVES = { { "KnifeSwing1", 0.55 }, { "KnifeSwing2", 0.58 } }
local K = 1 / (2 * math.tan(rad(75) / 2))

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function proj(p)
	return p.X / -p.Z * K, 0.5 - p.Y / -p.Z * K
end

-- clicks: list of times; quick = the knife comes from a gun (V)
local function run(name, clicks, quick)
	local dt = 1 / 60
	local action, last, combo, queued, lastGrip, quickW = nil, -1e9, 0, nil, CFrame.identity, 0
	local ci = 1
	local path = {}
	local function slash(now)
		if now - last < COOLDOWN then
			if COOLDOWN - (now - last) <= BUFFER and not queued then
				queued = last + COOLDOWN + 0.005
			end
			return
		end
		last = now
		local m = MOVES[(combo % 2) + 1]
		combo += 1
		local from = action and lastGrip or nil
		local fresh = quick and action == nil
		action = { keys = MM[m[1]], start = now, dur = m[2], from = from, quick = quick, quickIn = fresh }
		if fresh then
			quickW = 1
		end
	end
	for f = 0, math.floor(4 / dt) do
		local now = f * dt
		while clicks[ci] and clicks[ci] <= now do
			slash(clicks[ci])
			ci += 1
		end
		if queued and now >= queued then
			queued = nil
			slash(now)
		end
		local grip = CFrame.identity
		local qWant = 0
		if action then
			local u = (now - action.start) / action.dur
			if u >= 1 then
				action = nil
				quickW = quick and 1 or 0 -- back to the gun
			else
				local p, r = MM.sample(action.keys, u)
				grip = CFrame.new(p.X, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y), rad(r.Z))
				if action.from then
					local b = (now - action.start) / BLEND
					if b < 1 then
						grip = action.from:Lerp(grip, smooth(b))
					else
						action.from = nil
					end
				end
				if action.quick then
					local el = now - action.start
					if action.quickIn then
						qWant = 1 - smooth(el / QUICK_IN)
					end
					qWant = math.max(qWant, smooth((u - (1 - QUICK_OUT)) / QUICK_OUT))
				end
			end
		end
		if action then
			quickW = qWant > quickW and qWant or quickW + (qWant - quickW) * math.min(1, dt * 22)
		end
		lastGrip = grip
		local drop = CFrame.identity:Lerp(QUICK_LOW, quickW)
		local swing = KF * (ELBOW * grip * ELBOW:Inverse()) * KF:Inverse()
		local tip = drop * HOLD * swing * TIP
		local x, y = proj(tip)
		table.insert(path, { now, x, y, action ~= nil })
	end
	-- worst one-frame change of the tip's screen velocity while it is on screen (|x| < 1.2, y in 0..1)
	local worst, worstAt, vmax = 0, 0, 0
	for i = 3, #path do
		local a, b, c = path[i - 2], path[i - 1], path[i]
		local on = math.abs(c[2]) < 1.2 and c[3] > 0 and c[3] < 1
		if on then
			local v1x, v1y = (b[2] - a[2]) / dt, (b[3] - a[3]) / dt
			local v2x, v2y = (c[2] - b[2]) / dt, (c[3] - b[3]) / dt
			local dv = math.sqrt((v2x - v1x) ^ 2 + (v2y - v1y) ^ 2)
			vmax = math.max(vmax, math.sqrt(v2x ^ 2 + v2y ^ 2))
			if dv > worst then
				worst, worstAt = dv, c[1]
			end
		end
	end
	local trace = {}
	for i = 1, #path, 3 do
		local r = path[i]
		if r[1] <= 2.4 then
			table.insert(trace, string.format("%.2f:%+.2f,%.2f", r[1], r[2], r[3]))
		end
	end
	print(string.format("%-28s worst dv/frame %.1f H/s at %.2f s, top speed %.1f H/s", name, worst, worstAt, vmax))
	print("  " .. table.concat(trace, " "))
end

run("one slash", { 0.1 })
run("chain x4 (clicks 0.3 s apart)", { 0.1, 0.4, 0.7, 1.0, 1.3 })
run("chain, slow clicks 0.5 s", { 0.1, 0.6, 1.1 })
run("quick-knife V once", { 0.1 }, true)
run("quick-knife V x3", { 0.1, 0.45, 0.8 }, true)
