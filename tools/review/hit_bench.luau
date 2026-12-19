--[[ Hit bench: hitreg + "freeze on hit" + limb flight + walk-clip restarts on ONE chasing zombie (skill dawn-hit-bench).

Run in a Studio Play (own place, TestLock set), after the solo join, as TWO execute_luau calls (paste the file, set MODE):
  1. Server, MODE = "server": kills the others, NoSpawns, DevGod, spawns one Walker (attr Bench, health 1e6 unless KILL),
     tops up your Mag, and logs every Heartbeat whether its root is CLIENT-owned (GetNetworkOwner ~= nil). Returns at once.
  2. Client, MODE = "client": runs you round a circle (it chases, turning all the time, never quite catching you),
     fires DevShot at it every GAP s (arms first, so limbs come off), logs every frame at RenderPriority.Last. Returns the
     line below after RUN s (timeout 60).
  3. Server, MODE = "read": the server's numbers (+ Combat's HitStats attr when workspace DevHit is on).
Simulated lag: Edit/Play `settings().Network.IncomingReplicationLag = L` (each way: RTT ~ 2 L; set 0 after).

Client line:
  shots / showed (the client ray hit the zombie) / confirmed (HitConfirm for it) / lost = showed - confirmed
  hitch = frames in the 0.5 s after a shot where the drawn root moved < 25% of its pre-shot median (it was walking);
    frames within 1.5 s of a swing (attr Swing) don't count: an attack stop is no freeze (swings = how many)
  rejected = HitReject events / confirmMs = median shot -> HitConfirm (the old hitmarker delay) / numberMs = median
    shot -> a damage number on screen (predicted: ~0 at any lag)
  snaps = frames the drawn root jumped > 1.5 studs
  walkStarts = the walk/run clip started again (was stopped) / phaseJumps = its TimePosition jumped > 0.15 s off its pace
  gibs / gibFrames / gibStalls = flying limbs seen, frames tracked in their first 0.8 s, frames they stood still
    (< 0.01) BEFORE their last moving frame (a stall mid-flight; lying still after landing doesn't count)
Server line: ownedFrames / ownedSpells = Heartbeats (spells) the root was client-owned: each one is a freeze on screen.
]]
local MODE = "client" -- "server" | "client" | "read"
local RUN = 20 -- s
local GAP = 0.6 -- s between shots
local KILL = false
local AIM = { "LeftUpperArm", "RightUpperArm", "UpperTorso", "LeftLowerArm", "RightLowerArm", "UpperTorso" } -- cycled

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local WALK = { ["rbxassetid://616168032"] = true, ["rbxassetid://616163682"] = true }

local function line(r)
	local out = {}
	for k, v in r do
		if type(v) ~= "table" then
			table.insert(out, k .. "=" .. tostring(v))
		end
	end
	table.sort(out)
	return table.concat(out, " ")
end

if MODE == "read" then
	local r = _G.hitBench
	return r and (line(r) .. " HitStats=" .. tostring(workspace:GetAttribute("HitStats"))) or "no result"
end

if MODE == "server" then
	local player = Players:GetPlayers()[1]
	player:SetAttribute("DevGod", true)
	workspace:SetAttribute("NoSpawns", true)
	local folder = workspace:WaitForChild("Zombies")
	for _, z in folder:GetChildren() do
		local h = z:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = 0
		end
	end
	task.wait(1)
	workspace:SetAttribute("DevSpawn", "Walker")
	local z
	for _ = 1, 50 do
		for _, c in folder:GetChildren() do
			local h = c:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and c:GetAttribute("Boss") == nil then
				z = c
			end
		end
		if z then
			break
		end
		task.wait(0.1)
	end
	if not z then
		return "no zombie spawned"
	end
	local hum = z:FindFirstChildOfClass("Humanoid")
	if not KILL then
		hum.MaxHealth, hum.Health = 1e6, 1e6
	end
	z:SetAttribute("Bench", true)
	local root = z:FindFirstChild("HumanoidRootPart")
	local r = { frames = 0, ownedFrames = 0, ownedSpells = 0 }
	_G.hitBench = r
	task.spawn(function()
		local was = false
		local t0 = os.clock()
		while os.clock() - t0 < RUN + 12 and root.Parent do
			RunService.Heartbeat:Wait()
			r.frames += 1
			if (player:GetAttribute("Mag") or 0) < 6 then
				player:SetAttribute("Mag", 30) -- (no reloads mid-bench: a reload eats DevShots)
			end
			local ok, owner = pcall(root.GetNetworkOwner, root)
			local owned = ok and owner ~= nil and not root.Anchored
			if owned then
				r.ownedFrames += 1
				if not was then
					r.ownedSpells += 1
				end
			end
			was = owned
		end
	end)
	return "bench zombie up, dist " .. math.floor((root.Position - player.Character.HumanoidRootPart.Position).Magnitude)
end

-- CLIENT
local player = Players.LocalPlayer
local z
for _, c in workspace:WaitForChild("Zombies"):GetChildren() do
	local h = c:FindFirstChildOfClass("Humanoid")
	if c:GetAttribute("Bench") and h and h.Health > 0 then
		z = c
	end
end
if not z then
	return "no bench zombie (MODE server first)"
end
local root = z:WaitForChild("HumanoidRootPart")
local hum = z:FindFirstChildOfClass("Humanoid")
local animator = hum:FindFirstChildOfClass("Animator")
local char = player.Character
local myRoot = char.HumanoidRootPart
local myHum = char:FindFirstChildOfClass("Humanoid")
local r = { frames = 0, shots = 0, showed = 0, confirmed = 0, rejected = 0, hitch = 0, hitFrames = 0, snaps = 0, walkStarts = 0,
	phaseJumps = 0, gibFrames = 0, gibStalls = 0, gibs = 0, swings = 0 }
_G.hitBench = r
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)
local delays, firedAt, numDelays = {}, {}, {}
local lastShot, swingAt = nil, -10
local hc = Remotes.get("HitConfirm").OnClientEvent:Connect(function(info)
	if type(info) == "table" and info.zombie == z then
		r.confirmed += 1
		local t = table.remove(firedAt, 1)
		if t then
			table.insert(delays, os.clock() - t)
		end
	end
end)
local hr = Remotes.get("HitReject").OnClientEvent:Connect(function()
	r.rejected += 1
end)
local sw = z:GetAttributeChangedSignal("Swing"):Connect(function()
	r.swings += 1
	swingAt = os.clock()
end)
-- (execute_luau's require gives its own module copies, so the predicted number is timed off the real labels)
local layer = player.PlayerGui:FindFirstChild("DamageNumbers", true)
local nconns = {}
for _, l in layer and layer:GetChildren() or {} do
	if l:IsA("TextLabel") then
		table.insert(nconns, l:GetPropertyChangedSignal("Visible"):Connect(function()
			if l.Visible and lastShot then
				table.insert(numDelays, os.clock() - lastShot)
				lastShot = nil
			end
		end))
	end
end

-- run round a circle (radius 16) centred 10 studs ahead of where you stand
local centre = myRoot.Position + myRoot.CFrame.LookVector * 10
local running = true
task.spawn(function()
	local a = 0
	while running do
		a += 0.35
		myHum:MoveTo(centre + Vector3.new(math.cos(a), 0, math.sin(a)) * 16)
		task.wait(0.25)
	end
end)

local last, hist, pre = nil, {}, {}
local walkWas, walkTrack, walkTp = false, nil, nil
local shotAt = -1
local gib, gibLast, gibBorn
local gibSeries = {}
local seenGib = {}
local function gibDone()
	local lastMove = 0
	for k, d in gibSeries do
		if d > 0.05 then
			lastMove = k
		end
	end
	for k = 1, lastMove do
		if gibSeries[k] < 0.01 then
			r.gibStalls += 1
		end
	end
	r.gibFrames += #gibSeries
	table.clear(gibSeries)
end
local t0 = os.clock()
RunService:BindToRenderStep("HitBench", Enum.RenderPriority.Last.Value, function(dt)
	if not root.Parent then
		return
	end
	r.frames += 1
	local p = root.Position
	if last then
		local d = (p - last).Magnitude
		table.insert(hist, d)
		if #hist > 30 then
			table.remove(hist, 1)
		end
		if d > 1.5 then
			r.snaps += 1
		end
		if os.clock() - shotAt < 0.5 and os.clock() - swingAt > 1.5 then
			table.sort(pre)
			local med = pre[math.max(1, #pre // 2)] or 0
			if med > 0.05 then
				r.hitFrames += 1
				if d < med * 0.25 then
					r.hitch += 1
				end
			end
		end
	end
	last = p
	-- the walk clip: started again, or its phase jumped
	local wt
	for _, t in animator:GetPlayingAnimationTracks() do
		if t.Animation and WALK[t.Animation.AnimationId] and t.WeightTarget > 0.5 then
			wt = t
		end
	end
	if wt and not walkWas and os.clock() - t0 > 1 then
		r.walkStarts += 1
	end
	if wt and wt == walkTrack and walkTp then
		local want = walkTp + dt * wt.Speed
		local len = math.max(wt.Length, 0.1)
		local off = math.abs(((wt.TimePosition - want) + len / 2) % len - len / 2)
		if off > 0.15 then
			r.phaseJumps += 1
		end
	end
	walkWas, walkTrack, walkTp = wt ~= nil, wt, wt and wt.TimePosition
	-- a flying limb: a new model named after the zombie in Gibs / LocalRagdolls / LocalGibs
	if not gib then
		for _, f in { workspace:FindFirstChild("Gibs"), workspace:FindFirstChild("LocalRagdolls"), workspace:FindFirstChild("LocalGibs") } do
			for _, m in f and f:GetChildren() or {} do
				if m:IsA("Model") and not seenGib[m] and m.Name:find(z.Name, 1, true) and m.Name ~= z.Name .. "_Ragdoll" then
					seenGib[m] = true
					gib = m:FindFirstChildWhichIsA("BasePart")
					gibBorn, gibLast = os.clock(), gib and gib.Position
					r.gibs += 1
				end
			end
		end
	elseif gib.Parent and os.clock() - gibBorn < 0.8 then
		table.insert(gibSeries, (gib.Position - gibLast).Magnitude)
		gibLast = gib.Position
	else
		gib = nil
		gibDone()
	end
end)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { char, workspace.CurrentCamera }
params.CollisionGroup = "Shot"
local i = 0
while os.clock() - t0 < RUN and root.Parent and hum.Health > 0 do
	task.wait(GAP)
	i += 1
	local part = z:FindFirstChild(AIM[(i - 1) % #AIM + 1]) or z:FindFirstChild("UpperTorso")
	local head = char:FindFirstChild("Head")
	if part and head then
		local from = head.Position
		local result = workspace:Raycast(from, (part.Position - from).Unit * 300, params)
		r.shots += 1
		if result and result.Instance:IsDescendantOf(z) then
			r.showed += 1
			table.insert(firedAt, os.clock())
		end
		pre = table.clone(hist)
		shotAt = os.clock()
		lastShot = shotAt
		player:SetAttribute("DevShot", CFrame.lookAt(from, part.Position))
	end
end
task.wait(1.5)
running = false
RunService:UnbindFromRenderStep("HitBench")
hc:Disconnect()
hr:Disconnect()
sw:Disconnect()
for _, c in nconns do
	c:Disconnect()
end
r.lost = r.showed - r.confirmed
local function median(t)
	table.sort(t)
	return if t[1] then math.floor(t[math.max(1, (#t + 1) // 2)] * 1000) else -1
end
r.confirmMs, r.numberMs, r.numbers = median(delays), median(numDelays), #numDelays
return line(r)
