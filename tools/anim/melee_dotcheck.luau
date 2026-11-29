-- Lane B melee gate check (paste into Studio MCP execute_luau, Client datamodel, in Play with a melee in hand):
-- the weapon's FRONT must point out into the world (user 2026-11-28: "why is the front of the weapons facing the player
-- instead of outward"). tip = grip -> head / blade / bar (the model's Grip attachment frame, -Z), edge = its -Y.
-- Gate: tip . camera look > 0.5 at rest and at swing start / end; edge . look > 0 at rest (the edge faces away).
-- Returns e.g. "Firebreak rest tip 0.70 edge 0.55". Call _G.meleeDots(label) after setting DevPoseU for swing frames.
local cam = workspace.CurrentCamera
_G.meleeDots = function(label)
	local arms = cam:FindFirstChild("Arms")
	for _, m in arms and arms:GetChildren() or {} do
		if m:IsA("Model") then
			local grip = m:FindFirstChild("Grip", true)
			local shown = false
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					shown = true
					break
				end
			end
			if grip and grip:IsA("Attachment") and shown then
				local g = grip.WorldCFrame
				local look = cam.CFrame.LookVector
				-- LookVector = the frame's -Z (toward the head); -UpVector = its -Y (the edge)
				return string.format("%s %s tip %.2f edge %.2f", m.Name, label or "", g.LookVector:Dot(look), (-g.UpVector):Dot(look))
			end
		end
	end
	return "no melee in hand"
end
return _G.meleeDots("rest")
