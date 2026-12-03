-- Each client's copy of a zombie gets the same unused Humanoid states switched off as the server rig (Shared/Modules/
-- Zombies; a zombie can be client-owned for a moment before Zombie/Mover claims it back), and its Animator keeps the
-- engine's animation LOD on (PreferLodEnabled).
--
-- NOT done here, on purpose (measured in Studio Play 2026-12-03, Last Stop round 8, 31 zombies): hiding each body's
-- small detail parts (teeth, rips, buckles) past 90 studs with LocalTransparencyModifier. Roblox draws a character's
-- parts merged together, and hiding some of them breaks that: render CPU went from ~9 ms to ~250 ms a frame (60 -> 4
-- fps) with the module's fade, and from 15 to 21.5 ms with the same parts hidden by hand; draw calls went UP
-- (1171 -> 1427). Zombie bodies stay exactly as built at every distance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)

local ZombieLod = {}

local function add(z: Instance)
	if not z:IsA("Model") then
		return
	end
	local hum = z:FindFirstChildOfClass("Humanoid") or z:WaitForChild("Humanoid", 5)
	if hum and hum:IsA("Humanoid") then
		ZombieUtil.trimStates(hum)
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			animator.PreferLodEnabled = true
		end
	end
end

function ZombieLod.start()
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(function(z)
		task.spawn(add, z)
	end)
	for _, z in folder:GetChildren() do
		task.spawn(add, z)
	end
end

return ZombieLod
