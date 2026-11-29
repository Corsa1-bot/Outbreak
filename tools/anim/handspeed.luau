-- Anim Lab hand-speed gate (review E22): no visible left hand may move more than LIMIT of the screen in any 0.05 s, from
-- the reload's start to HOLD_AFTER s after it ends (so the blend back to the hold counts: #397, the Kestrel's fist
-- snapped 0.76 studs in one frame when its reload action ended). Paste into the Studio MCP execute_luau (Client
-- datamodel) during a Solo Play with the zombies parked; scripts only (DevShot / DevReload, Gun.luau Studio hooks).
--   _G.animHandSpeed("Kestrel", "tac")        -- one reload; "tac" fires 2 rounds then DevReload, "empty" shoots it dry
--   _G.animHandSpeedAll({ "Pistol", ... })    -- both reloads per gun; nil = every gun in Config/Weapons (Mag + Reserve)
-- Each row: worst 0.05 s screen move (x by width, y by height), when (s from the reload start) and the phase
-- (start / mid / end = the first 25 %, the middle, the last 25 % of the reload; blend = after Reloading clears), the
-- biggest one-frame jump in studs, and whether the mag refilled. Frames where the hand is hidden don't count, and a
-- move or jump between two frames both off-screen (x or y outside -0.1..1.1) doesn't count either (nobody sees it: the
-- block fist handing over to the posed hand below the frame, #401).
-- _G.animHandSpeedAll runs each reload RUNS times and gates the worst run (one run varies +-0.03-0.05, #401).
local LIMIT, WINDOW, HOLD_AFTER, RUNS = 0.15, 0.05, 0.5, 3
local p = game.Players.LocalPlayer
local Net = require(p.PlayerScripts.Client.Net)
local RS = game:GetService("RunService")
local Weapons = require(game.ReplicatedStorage.Shared.Config.Weapons)
Net.fire("Party", "Solo", "LastStop")
task.wait(8)
Net.fire("Admin", "god")
task.wait(0.5)

local function level()
	local cam = workspace.CurrentCamera
	local pos, look = cam.CFrame.Position, cam.CFrame.LookVector
	cam.CFrame = CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z).Unit)
end
local function shown(x)
	return x and x:IsA("BasePart") and x.Transparency < 1 and x.LocalTransparencyModifier < 1
end
-- the visible left hand: the block fist when it's out, else the posed hand's palm
local function hand()
	local arms = workspace.Camera:FindFirstChild("Arms")
	if not arms then
		return nil
	end
	local fist = arms:FindFirstChild("LeftFist")
	if shown(fist) then
		return fist.Position
	end
	local left = arms:FindFirstChild("LeftArm", true)
	local palm = left and left:FindFirstChild("Palm", true)
	if shown(palm) then
		return palm.Position
	end
	return nil
end
local function shoot(i)
	p:SetAttribute("DevShot", workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -80 - i * 0.01))
end

_G.animHandSpeed = function(gun, kind)
	p:SetAttribute("DevPoseU", nil)
	while p:GetAttribute("Reloading") do
		task.wait(0.1)
	end
	Net.fire("Admin", "give", gun)
	task.wait(3)
	if p:GetAttribute("Weapon") ~= gun then -- an owned gun is only refilled by /give (the start Pistol): equip its slot
		for slot = 1, 2 do
			if p:GetAttribute("Slot" .. slot) == gun then
				Net.fire("Equip", slot)
				task.wait(1.5)
			end
		end
	end
	if p:GetAttribute("Weapon") ~= gun then
		return string.format("%-10s %-5s NOT EQUIPPED (%s)", gun, kind, tostring(p:GetAttribute("Weapon")))
	end
	level()
	local cfg = Weapons[gun] or {}
	if kind == "tac" then
		if (cfg.Mag or 1) < 2 then
			return string.format("%-10s tac   - (single-round mag: tac = empty)", gun)
		end
		local full = p:GetAttribute("Mag")
		for i = 1, (cfg.Mag or 1) >= 4 and 2 or 1 do -- small mags: one round (two emptied the Coachgun / Gale)
			shoot(i)
			task.wait(1.3)
		end
		while p:GetAttribute("Reloading") do
			task.wait(0.1)
		end
		if p:GetAttribute("Mag") == full then
			return string.format("%-10s tac   - (no shot fired by DevShot: a charge gun?)", gun)
		end
		level()
	end
	local cam = workspace.CurrentCamera
	local samples, t0, start, finish = {}, os.clock(), nil, nil
	local was, mag0 = false, nil
	local conn = RS.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local r = p:GetAttribute("Reloading") == true
		if r and not was then
			start, mag0 = t, p:GetAttribute("Mag")
		end
		if was and not r then
			finish = t
		end
		was = r
		if start and (not finish or t <= finish + HOLD_AFTER) then
			local h = hand()
			if h then
				local v = cam:WorldToViewportPoint(h)
				table.insert(samples, { t, v.X / cam.ViewportSize.X, v.Y / cam.ViewportSize.Y, h })
			else
				table.insert(samples, { t, nil })
			end
		end
	end)
	if kind == "tac" then
		p:SetAttribute("DevReload", true)
	else
		for i = 1, 200 do
			if (p:GetAttribute("Mag") or 0) <= 0 or p:GetAttribute("Reloading") then
				break
			end
			shoot(i)
			task.wait(math.max(0.12, 1 / (cfg.Rate or 8)))
		end
	end
	local deadline = os.clock() + 12
	while os.clock() < deadline and not (finish and os.clock() - t0 > finish + HOLD_AFTER) do
		task.wait(0.1)
	end
	conn:Disconnect()
	if not start then
		return string.format("%-10s %-5s NO RELOAD", gun, kind)
	end
	local dur = (finish or (os.clock() - t0)) - start
	local function phase(t)
		if finish and t > finish then
			return "blend"
		end
		local f = (t - start) / math.max(dur, 1e-3)
		return f < 0.25 and "start" or f > 0.75 and "end" or "mid"
	end
	local function off(s)
		return s[2] < -0.1 or s[2] > 1.1 or s[3] < -0.1 or s[3] > 1.1
	end
	local worst, wat, jump, jat = 0, start, 0, start
	for i = 1, #samples do
		local a = samples[i]
		if a[2] then
			for j = i + 1, #samples do
				local b = samples[j]
				if b[1] - a[1] > WINDOW then
					break
				end
				if b[2] and not (off(a) and off(b)) then
					local d = math.sqrt((b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
					if d > worst then
						worst, wat = d, a[1]
					end
				end
			end
			local b = samples[i + 1]
			if b and b[2] then
				local d = (b[4] - a[4]).Magnitude
				if d > jump and not (off(a) and off(b)) then
					jump, jat = d, a[1]
				end
				-- frames further apart than the window (a throttled Studio under 20 fps): the move scaled to a 0.05 s rate,
				-- else no pair fits a window and a slow Studio reads 0 (a false pass)
				local dt = b[1] - a[1]
				if dt > WINDOW and not (off(a) and off(b)) then
					local ds = math.sqrt((b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2) * WINDOW / dt
					if ds > worst then
						worst, wat = ds, a[1]
					end
				end
			end
		end
	end
	local fps = #samples / math.max(samples[#samples] and samples[#samples][1] - samples[1][1] or 1, 1e-3)
	return string.format("%-10s %-5s %s worst %.3f/0.05s at %.2fs (%s) | jump %.3f studs at %.2fs (%s) | %.2fs, mag %s->%s | %d fps",
		gun, kind, worst > LIMIT and "FAIL" or "ok  ", worst, wat - start, phase(wat), jump, jat - start, phase(jat), dur,
		tostring(mag0), tostring(p:GetAttribute("Mag")), fps), worst
end

_G.animHandSpeedAll = function(list)
	if not list then
		list = {}
		for name, cfg in Weapons do
			if type(cfg) == "table" and cfg.Mag and cfg.Reserve then
				table.insert(list, name)
			end
		end
		table.sort(list)
	end
	local rows = {}
	for _, gun in list do
		for _, kind in { "tac", "empty" } do
			-- RUNS times, the worst run is the row (its FAIL / ok), with every run's worst after it
			local best, bestW, all = nil, -1, {}
			for _ = 1, RUNS do
				local ok, row, w = pcall(_G.animHandSpeed, gun, kind)
				if not ok then
					best = gun .. " " .. kind .. " ERROR " .. tostring(row)
					break
				end
				if not w then -- skipped (single-round mag, not equipped, no reload): once is enough
					best = row
					break
				end
				table.insert(all, string.format("%.3f", w))
				if w > bestW then
					best, bestW = row, w
				end
			end
			table.insert(rows, best .. (#all > 1 and " | runs " .. table.concat(all, " ") or ""))
		end
	end
	return table.concat(rows, "\n")
end
return "hand-speed gate ready"
