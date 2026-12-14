-- Mystery box capture rig (skill dawn-vfx "Rarity reveals"; paste into execute_luau, Client, after DevBench = "Box").
-- Hides the HUD, drops the viewmodel, holds a Scriptable camera at _G.boxCam (RenderStep 3000).
-- _G.camAt(dist, height, side, lookHeight): dist studs in front of the live box (its -Z face), side = along its right.
-- _G.boxReport(): particles near the box (sum Rate x Lifetime of enabled emitters <= 40 studs), beams, lights, sounds.
-- Restore: RS:UnbindFromRenderStep("BoxCam"); _G.boxCam = nil; re-enable _G.hidden; camera Custom.
local RS = game:GetService("RunService")
local pg = game.Players.LocalPlayer.PlayerGui
_G.hidden = {}
for _, g in pg:GetChildren() do
	if g:IsA("ScreenGui") and g.Enabled then
		g.Enabled = false
		table.insert(_G.hidden, g)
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
	return string.format("particles %.0f beams %d fxLights %d sounds %d", parts, beams, lights, sounds)
end
_G.camAt(30, 5.5, 0, 12)
RS:UnbindFromRenderStep("BoxCam")
RS:BindToRenderStep("BoxCam", 3000, function()
	local c = workspace.CurrentCamera
	if _G.boxCam then
		c.CameraType = Enum.CameraType.Scriptable
		c.CFrame = _G.boxCam
		local a = c:FindFirstChild("Arms")
		if a then
			a.Parent = nil
			_G.arms = a
		end
	end
end)
-- Freeze a reveal frame: _G.boxFreezeAt(t) waits for the next Box "Open", then t s after the reveal (RollTime 4.2 s from
-- the Open) holds the box (workspace DevBoxFreeze), Kit timelines (DevFxFreeze) and every emitter (TimeScale 0).
-- _G.boxThaw() undoes it.
-- (paste with the rig above; returns at once, read _G.boxFrozen)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
_G.boxFreezeAt = function(t, roll)
	_G.boxFrozen = false
	local conn
	conn = Remotes.get("Box").OnClientEvent:Connect(function(ev)
		if type(ev) == "table" and ev.kind == "Open" then
			conn:Disconnect()
			task.delay((ev.time or 4.2) + t, function()
				workspace:SetAttribute("DevFxFreeze", t)
				workspace:SetAttribute("DevBoxFreeze", true)
				for _, d in workspace:GetDescendants() do
					if d:IsA("ParticleEmitter") then
						d.TimeScale = 0
					end
				end
				_G.boxFrozen = true
			end)
		end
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
	_G.boxFrozen = nil
end
return spot and spot.Name
