-- Players in the match: who is alive, damage taken, health regen, points.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local REGEN_DELAY = 4
local REGEN_RATE = 40

local Survivors = {}
local playing = {}
local lastHurt = {}

function Survivors.add(player)
	playing[player] = true
end

function Survivors.remove(player)
	playing[player] = nil
	lastHurt[player] = nil
end

function Survivors.isPlaying(player): boolean
	return playing[player] == true
end

function Survivors.list(): { Player }
	local list = {}
	for p in playing do
		table.insert(list, p)
	end
	return list
end

-- Humanoid + root of a living survivor, else nil.
function Survivors.body(player)
	local char = playing[player] and player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return hum, root
	end
	return nil
end

function Survivors.anyAlive(): boolean
	for p in playing do
		if Survivors.body(p) then
			return true
		end
	end
	return false
end

function Survivors.hurt(player, damage: number, from: Vector3)
	local hum = Survivors.body(player)
	if not hum then
		return
	end
	lastHurt[player] = os.clock()
	hum.Health = math.max(0, hum.Health - damage)
	Remotes.get("PlayerHurt"):FireClient(player, { damage = damage, from = from })
end

function Survivors.addPoints(player, amount: number)
	player:SetAttribute("Points", (player:GetAttribute("Points") or 0) + amount)
end

function Survivors.start()
	Players.PlayerRemoving:Connect(Survivors.remove)
	task.spawn(function()
		while true do
			local dt = task.wait(0.2)
			for p in playing do
				local hum = Survivors.body(p)
				if hum and hum.Health < hum.MaxHealth and os.clock() - (lastHurt[p] or 0) > REGEN_DELAY then
					hum.Health = math.min(hum.MaxHealth, hum.Health + REGEN_RATE * dt)
				end
			end
		end
	end)
end

return Survivors
