-- Runs one climb of Modules/VaultPath on the server: tells the clients (attr VaultAt last, World/Vaults draws it) and moves
-- the anchored root along the same curve. Returns false if it died on the way. The caller anchors and lets go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local VaultPath = require(ReplicatedStorage.Shared.Modules.VaultPath)

local VaultShow = {}

function VaultShow.run(zombie: Model, root: BasePart, hum: Humanoid, anim, v): boolean
	local t0 = workspace:GetServerTimeNow()
	local posed = not anim.crawling
	if posed then
		anim:leap(true) -- the clips stop; the clients pose every joint
		for key, value in v do
			zombie:SetAttribute("Vault" .. key, value)
		end
		zombie:SetAttribute("VaultAt", t0)
	end
	local length = VaultPath.length(v)
	while root.Parent and hum.Health > 0 do
		local t = workspace:GetServerTimeNow() - t0
		root.CFrame = VaultPath.root(v, math.min(t, length))
		if t >= length then
			break
		end
		RunService.Heartbeat:Wait()
	end
	local alive = root.Parent ~= nil and hum.Health > 0
	if posed and alive then
		anim:leap(false)
	end
	return alive
end

return VaultShow
