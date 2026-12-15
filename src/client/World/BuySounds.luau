-- Money and doors: a till chime whenever your points are spent (guns, ammo, doors, box, perks), and each bought blocker
-- opens with its own noise at its own spot - steel doors unlock and swing, the shutter rolls, barricades come down.
local Players = game:GetService("Players")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)

local player = Players.LocalPlayer
local StartPoints = require(game:GetService("ReplicatedStorage").Shared.Config.Points).Start
-- (names: Last Stop "Door_Diner", Blackwell "Door3_Z4": no underscore right after the word, which kept Blackwell silent)
local OPEN = {
	{ "^Door", { "DoorUnlock", "DoorSwing" } },
	{ "^Shutter", { "DoorUnlock", "ShutterRoll" } },
	{ "^Debris", { "ChainDrop", "DebrisFall" } },
}

local BuySounds = {}

-- dust kicked up where a bought blocker opens (user pick 2026-12-14): at the foot of the door / debris in
-- Level1.Structure (the buy spot if it hasn't streamed in); a debris pile throws a bigger cloud
local function dust(target: string, fallback: Vector3)
	local level = workspace.Map:FindFirstChild("Level1")
	local structure = level and level:FindFirstChild("Structure")
	local m = structure and structure:FindFirstChild(target)
	local at = fallback
	if m and m:IsA("Model") and m:FindFirstChildWhichIsA("BasePart", true) then
		local cf, size = m:GetBoundingBox()
		at = cf.Position - Vector3.new(0, size.Y / 2 - 0.6, 0)
	end
	DustPuff.at(at, Vector3.yAxis, if target:match("^Debris") then "large" else "medium")
end

function BuySounds.start()
	local last = player:GetAttribute("Points") or 0
	player:GetAttributeChangedSignal("Points"):Connect(function()
		local p = player:GetAttribute("Points") or 0
		local fresh = p == StartPoints and workspace:GetAttribute("Round") == 1 -- a new match sets it back
		if last - p >= 50 and not fresh and workspace:GetAttribute("GameState") == "Playing" and not player:GetAttribute("InMenu") then
			Sfx.play("Purchase")
			Sfx.play("PurchaseCoin")
		end
		last = p
	end)
	local buyables = workspace:WaitForChild("Map"):WaitForChild("Level1"):WaitForChild("Buyables")
	local function watch(b)
		local prompt = b:FindFirstChildOfClass("ProximityPrompt") or b:WaitForChild("ProximityPrompt", 10)
		local target = b:GetAttribute("Target")
		if not prompt or type(target) ~= "string" then
			return
		end
		local was = prompt.Enabled
		prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
			local on = prompt.Enabled
			if was and not on and workspace:GetAttribute("GameState") == "Playing" then
				for _, o in OPEN do
					if target:match(o[1]) then
						for i, name in o[2] do
							task.delay((i - 1) * 0.18, Sfx.play, name, b.Position)
						end
						dust(target, b.Position)
					end
				end
			end
			was = on
		end)
	end
	for _, b in buyables:GetChildren() do
		task.spawn(watch, b)
	end
	buyables.ChildAdded:Connect(watch)
end

return BuySounds
