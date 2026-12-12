-- Blackwell fountain numbers (World/Fountain). Paste into a CLIENT execute_luau while in a Blackwell match, with a
-- Scriptable capture camera bound that reads _G.__camcf (skill dawn-studio-test "Camera + captures"). It moves the
-- camera out along +X from the basin centre, logs what is live at each distance, then puts the camera back at the
-- 6-stud garden-path view. Read the result with: game.ReplicatedStorage:GetAttribute("FountainCheck")
-- Expected (2026-12-12, no tip jet): <= 55 studs: emit 108, beams 20, sound playing; 75: sound off; 120: emit 0,
-- beams 20; 200: everything off. live~ (sum Rate x mean Lifetime) ~165 at Quality 1, lights 0.
local RS = game:GetService("ReplicatedStorage")
RS:SetAttribute("FountainCheck", "")
task.spawn(function()
	local f = workspace:FindFirstChild("ClientFX") and workspace.ClientFX:FindFirstChild("Fountain")
	if not f then
		RS:SetAttribute("FountainCheck", "NOT BUILT (no ClientFX.Fountain: is FountainTop in workspace.Map?)")
		return
	end
	local function count()
		local en, beams, live, lights = 0, 0, 0, 0
		for _, d in f:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Enabled then
				en += 1
				live += d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2
			elseif d:IsA("Beam") and d.Enabled then
				beams += 1
			elseif d:IsA("Light") then
				lights += 1
			end
		end
		local s = f:FindFirstChildWhichIsA("Sound", true)
		return string.format("emit=%d live~%.0f beams=%d lights=%d sound=%s", en, live, beams, lights,
			s and string.format("%s vol %.2f %s %d-%d", tostring(s.IsPlaying), s.Volume, s.RollOffMode.Name, s.RollOffMinDistance, s.RollOffMaxDistance) or "none")
	end
	local out = {}
	for _, d in { 15, 30, 55, 75, 120, 200 } do
		_G.__camcf = CFrame.lookAt(Vector3.new(88 + d, 6, -64), Vector3.new(88, 4, -64))
		task.wait(0.8)
		table.insert(out, d .. ": " .. count())
	end
	_G.__camcf = CFrame.lookAt(Vector3.new(101, 5.3, -61), Vector3.new(88, 4.8, -64))
	RS:SetAttribute("FountainCheck", table.concat(out, "\n"))
end)
return "started: read ReplicatedStorage FountainCheck in ~6 s"
