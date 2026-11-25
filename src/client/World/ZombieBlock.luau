-- Zombies block you at chest width: their Blocker columns (server Zombie/Rig) are solid on the clients only, so a zombie
-- is never shoved or held up by a player on the server, but your own character (simulated here) bumps into it.
local ZombieBlock = {}

function ZombieBlock.start()
	local folder = workspace:WaitForChild("Zombies")
	local function solid(d)
		if d.Name == "Blocker" and d:IsA("BasePart") then
			d.CanCollide = true
		end
	end
	folder.DescendantAdded:Connect(solid)
	for _, d in folder:GetDescendants() do
		solid(d)
	end
end

return ZombieBlock
