-- Studio test bench (user 2026-12-07: "make a skill for when testing pack a punch so we save time ... goes into play,
-- god mode, tp to the machine, power on, freeze round, gun out ready to test"). Skill: dawn-vaultcell-test.
--
-- Workspace attr DevBench = "VaultCell" | "VaultCell:<Element>[:<tier>]":
--   * set in Edit together with TestLock -> applied to the first player that joins Play (auto, no join call needed);
--     never applies without TestLock, so a forgotten DevBench can't hijack the user's own Play
--   * set during Play -> applied now
-- Steps: a Solo LastStop match (if not Playing), DevGod, 1M points, bunker power + breach (zone open), the round
-- frozen + zombies cleared, the gun (attr DevBenchGun, default "Pistol") equipped, the player in front of the machine
-- facing it. Then workspace BenchReady = true. With an element it also runs one use (VaultCell hook "run:<El>[:<tier>]").
-- DevBench = "Box[:<GunKey>[:<Map>]]" (skill dawn-vfx "Mystery box"): a Solo match on <Map> (LastStop default /
-- Blackwell), god, frozen + cleared, standing 8 studs in front of the live mystery box facing it; with a gun it rolls
-- the box for that result (Services/Box DevBoxRoll).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Freeze = require(script.Parent.Freeze)
local Zombies = require(script.Parent.Zombies)
local Combat = require(script.Parent.Combat)
local Launch = require(script.Parent.Launch)

local DevBench = {}

local function vaultCell(): Model?
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	local bunker = level and level:FindFirstChild("Structure") and level.Structure:FindFirstChild("Bunker")
	return bunker and bunker:FindFirstChild("VaultCell") :: Model?
end

local function waitFor(cond: () -> boolean, limit: number): boolean
	local t0 = os.clock()
	while not cond() do
		if os.clock() - t0 > limit then
			return false
		end
		task.wait(0.2)
	end
	return true
end

local busy = false
function DevBench.run(player: Player, spec: string)
	if busy then
		return
	end
	busy = true
	workspace:SetAttribute("BenchReady", false)
	local ok, err = pcall(function()
		local what, rest = spec:match("^(%w+):?(.*)$")
		assert(what == "VaultCell" or what == "Box", "DevBench: unknown bench " .. tostring(what))
		local gunKey, mapName = rest:match("^(%w*):?(%w*)$")
		if workspace:GetAttribute("GameState") ~= "Playing" then
			Launch.send({ player }, "Solo", what == "Box" and mapName ~= "" and mapName or "LastStop")
		end
		assert(waitFor(function()
			return workspace:GetAttribute("GameState") == "Playing"
		end, 40), "DevBench: the match never reached Playing")
		assert(waitFor(function()
			local c = player.Character
			return c ~= nil and c:FindFirstChild("HumanoidRootPart") ~= nil
		end, 20), "DevBench: no character")
		player:SetAttribute("DevGod", true)
		player:SetAttribute("Points", 1000000)
		if what == "Box" then
			Freeze.set(true)
			Zombies.clear()
			local level = workspace.Map:FindFirstChild("Level1")
			local folder = level and level:FindFirstChild("Box")
			local spot
			for _, s in folder and folder:GetChildren() or {} do
				if s:GetAttribute("Active") then
					spot = s
				end
			end
			assert(spot, "DevBench: no live box spot")
			local root = player.Character.HumanoidRootPart
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt((spot.CFrame * CFrame.new(0, 3, -8)).Position, (spot.CFrame * CFrame.new(0, 3, 0)).Position)
			workspace:SetAttribute("BenchReady", true)
			if gunKey and gunKey ~= "" then
				task.wait(0.5)
				workspace:SetAttribute("DevBoxRoll", gunKey)
			end
			return
		end
		workspace:SetAttribute("DevBunker", "power")
		task.wait(0.3)
		workspace:SetAttribute("DevBunker", "breach")
		task.wait(0.3)
		Freeze.set(true)
		Zombies.clear()
		local gun = workspace:GetAttribute("DevBenchGun") or "Pistol"
		local c = require(game:GetService("ReplicatedStorage").Shared.Config.Weapons)[gun]
		if type(c) == "table" and c.KnifeSlot then
			player:SetAttribute("StartKnife", gun)
			gun = "Knife"
		end
		Combat.equip(player, gun)
		local m = assert(vaultCell(), "DevBench: no VaultCell in the bunker")
		local at = m.WorldPivot
		local root = player.Character.HumanoidRootPart
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt((at * CFrame.new(-1.5, 3, -7.6)).Position, (at * CFrame.new(-1.5, 3, 0)).Position)
		workspace:SetAttribute("BenchReady", true)
		if rest ~= "" then
			task.wait(0.5)
			workspace:SetAttribute("DevVaultCell", "run:" .. rest)
		end
	end)
	if not ok then
		warn(err)
	end
	busy = false
end

function DevBench.start()
	if not RunService:IsStudio() then
		return
	end
	local function now()
		local spec = workspace:GetAttribute("DevBench")
		local p = Players:GetPlayers()[1]
		if type(spec) == "string" and spec ~= "" and p and workspace:GetAttribute("TestLock") then
			task.spawn(DevBench.run, p, spec)
		end
	end
	workspace:GetAttributeChangedSignal("DevBench"):Connect(now)
	Players.PlayerAdded:Connect(function()
		task.wait(1)
		now()
	end)
	if #Players:GetPlayers() > 0 then
		task.defer(now)
	end
end

return DevBench
