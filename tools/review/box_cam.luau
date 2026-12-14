-- Mystery box capture rig (paste into execute_luau, Client, after Edit workspace DevBench = "Box" + Play; BenchReady).
-- Hides the HUD, drops the viewmodel, holds a Scriptable camera at _G.boxCam (RenderStep 3000).
--   _G.camAt(dist, height, side, lookHeight): dist studs in front of the live box (its -Z face), side = along its right.
--   _G.boxReport(): particles near the box (sum Rate x Lifetime of enabled emitters <= 40 studs), beams, fx lights, sounds.
--   _G.boxFreezeAt(t, wantBolt): on the next Box "Open", t s after the reveal (RollTime 4.2 s; negative = mid-spin) holds
--     the box + swap loop (workspace DevBoxFreeze), Kit timelines (DevFxFreeze) and every emitter (TimeScale 0), and
--     clones the live spin zaps (Lightning bolts die by the clock: wantBolt waits up to 0.8 s for two). Then Server:
--     workspace:SetAttribute("DevBoxRoll", "Nova"), wait for _G.boxFrozen, capture, _G.boxThaw() before the next roll.
--   _G.frameProbe(): arm before a roll; _G.rollMs = avg / worst frame over the 5.5 s roll.
-- Tier guns: SMG Common, Warden Rare, Hammer Epic, Nova Legendary (Config/Box Rarity).
-- Restore: RS:UnbindFromRenderStep("BoxCam"); _G.boxCam = nil; camera Custom; re-enable the ScreenGuis.
local RS = game:GetService("RunService")
for _, g in game.Players.LocalPlayer.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") then
		g.Enabled = false
	end
end
local spot
for _, s in workspace.Map.Level1.Box:GetChildren() do
	if s:GetAttribute("Active") then
		spot = s
	end
end
_G.spot = spot
_G.camAt = function(d, h, side, lookH)
	local eye = spot.Position + spot.CFrame.LookVector * d + spot.CFrame.RightVector * (side or 0) + Vector3.new(0, h or 5.5, 0)
	_G.boxCam = CFrame.lookAt(eye, spot.Position + Vector3.new(0, lookH or 8, 0))
end
RS:UnbindFromRenderStep("BoxCam")
RS:BindToRenderStep("BoxCam", 3000, function()
	local c = workspace.CurrentCamera
	if _G.boxCam then
		c.CameraType = Enum.CameraType.Scriptable
		c.CFrame = _G.boxCam
		local a = c:FindFirstChild("Arms")
		if a then
			a.Parent = nil
		end
	end
end)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
_G.boxReport = function()
	local parts, beams, lights, sounds = 0, 0, 0, 0
	for _, d in workspace:GetDescendants() do
		local p = d.Parent
		local pos = p and (p:IsA("BasePart") and p.Position or p:IsA("Attachment") and p.WorldPosition)
		if pos and (pos - spot.Position).Magnitude < 40 then
			if d:IsA("ParticleEmitter") and d.Enabled then
				parts += d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2
			elseif d:IsA("Beam") and d.Enabled then
				beams += 1
			elseif d:IsA("Light") and d.Enabled and d.Brightness > 0.01 and d:IsDescendantOf(workspace.ClientFX) then
				lights += 1
			elseif d:IsA("Sound") and d.IsPlaying then
				sounds += 1
			end
		end
	end
	return string.format("particles(rate*life) %.0f beams %d fxLights %d sounds %d", parts, beams, lights, sounds)
end
_G.onOpen = function(t, fn)
	local conn
	conn = Remotes.get("Box").OnClientEvent:Connect(function(ev)
		if type(ev) == "table" and ev.kind == "Open" then
			conn:Disconnect()
			task.delay((ev.time or 4.2) + t, fn)
		end
	end)
end
local function liveBolts()
	local out = {}
	for _, p in workspace.ClientFX:GetChildren() do
		if p:IsA("Part") and p.Name == "Part" then
			local b = p:FindFirstChildOfClass("Beam")
			if b and b.Attachment0 and (b.Attachment0.WorldPosition - spot.Position).Magnitude < 10 and b.Width0 > 0.05 then
				table.insert(out, p)
			end
		end
	end
	return out
end
_G.boxFreezeAt = function(t, wantBolt)
	_G.boxFrozen = false
	_G.onOpen(t, function()
		if wantBolt then
			local t1 = os.clock()
			while #liveBolts() < 2 and os.clock() - t1 < 0.8 do
				RS.RenderStepped:Wait()
			end
		end
		_G.boltCopies = {}
		for _, p in liveBolts() do
			local c = p:Clone()
			c.Name = "BoltStill"
			c.Parent = workspace.ClientFX
			table.insert(_G.boltCopies, c)
		end
		workspace:SetAttribute("DevFxFreeze", t)
		workspace:SetAttribute("DevBoxFreeze", true)
		for _, d in workspace:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				d.TimeScale = 0
			end
		end
		_G.boxFrozen = true
		_G.freezeReport = _G.boxReport() .. " bolts " .. #_G.boltCopies
	end)
end
_G.boxThaw = function()
	workspace:SetAttribute("DevFxFreeze", nil)
	workspace:SetAttribute("DevBoxFreeze", nil)
	for _, d in workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.TimeScale = 1
		end
	end
	for _, c in _G.boltCopies or {} do
		c:Destroy()
	end
	_G.boltCopies = nil
	_G.boxFrozen = nil
end
_G.frameProbe = function()
	_G.onOpen(-4.2, function()
		local n, f0, worst, last = 0, os.clock(), 0, os.clock()
		local rc
		rc = RS.RenderStepped:Connect(function()
			n += 1
			local now = os.clock()
			worst = math.max(worst, now - last)
			last = now
			if now - f0 > 5.5 then
				rc:Disconnect()
				_G.rollMs = string.format("avg %.1f ms worst %.1f ms over %d frames", (now - f0) / n * 1000, worst * 1000, n)
			end
		end)
	end)
end
game:GetService("ContentProvider"):PreloadAsync({ "rbxassetid://102261162149236", "rbxassetid://121447205943455" })
_G.camAt(22, 6, 4, 9)
return spot and spot.Name
