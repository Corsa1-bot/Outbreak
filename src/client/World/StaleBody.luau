-- A leftover copy of our own body (user 2026-12-06: "new round started and my player model stayed"): a model named
-- after us, with a Humanoid, that isn't player.Character, standing in the map ON THIS CLIENT ONLY (the server had
-- already destroyed it). Never reproduced on demand (menu Play, game over, round change, karambit + crouch all clean),
-- so this sweeps it: one seen 3 s in a row while our real character is in the world goes, with a Diag note (admin
-- /errors) carrying its state so the cause can be traced. 3 s, not at once: a fresh character can land in Workspace a
-- moment before player.Character points at it.
local Players = game:GetService("Players")

local Diag = require(script.Parent.Parent.Diag)

local StaleBody = {}

local player = Players.LocalPlayer
local GRACE = 3

function StaleBody.start()
	local seen = {} -- model -> os.clock() first seen as not ours
	task.spawn(function()
		while true do
			task.wait(1)
			local mine = player.Character
			local now = os.clock()
			local still = {}
			if mine and mine.Parent == workspace then
				for _, m in workspace:GetChildren() do
					if m ~= mine and m:IsA("Model") and m.Name == player.Name and m:FindFirstChildOfClass("Humanoid") then
						still[m] = seen[m] or now
						if now - still[m] >= GRACE then
							local hum = m:FindFirstChildOfClass("Humanoid")
							local root = m:FindFirstChild("HumanoidRootPart")
							Diag.note(("stale own body removed: hp %s at %s, round %s, state %s, attrs %s"):format(
								tostring(hum and hum.Health), root and tostring(root.Position) or "?",
								tostring(workspace:GetAttribute("Round")), tostring(workspace:GetAttribute("GameState")),
								game:GetService("HttpService"):JSONEncode(m:GetAttributes())))
							still[m] = nil
							m:Destroy()
						end
					end
				end
			end
			seen = still
		end
	end)
end

return StaleBody
