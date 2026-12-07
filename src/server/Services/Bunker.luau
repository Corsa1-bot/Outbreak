-- The Last Stop bunker (user 2026-12-04, Config/Bunker): Level1.Structure.Bunker, built by Build/BunkerBuild.
-- Power off: the door is inert (Armed false). Power on: Door Health = DoorHealth x players, Armed, workspace attr
-- BunkerAlarm = true (client World/Bunker spins the beacons + runs the siren cycle) and radio call "Power" for all; the
-- first survivor within NearRadius plays call "Near" for all. Bullets / melee / splash wear the door down
-- (Services/Shootables); at 0: workspace attr BunkerBreachAt = server time (client: VFX + the leaves blow in), the Hit
-- collider goes, zone 8 (stairs + room) opens and the rest of the round rushes (Zombies.rush).
-- Remote "Bunker" -> clients: { kind = "Radio", key = "Power" | "Near" }. The upgrade machine is Services/VaultCell.
-- Studio test hook: workspace attr DevBunker = "power" | "near" | "damage:<n>" | "breach" | "reset".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Bunker)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shootables = require(script.Parent.Shootables)
local Survivors = require(script.Parent.Survivors)
local Unlocks = require(script.Parent.Unlocks)
local Zombies = require(script.Parent.Zombies)

local ZONE = 8

local Bunker = {}
local door: Model?
local hit: BasePart?
local broken = false
local nearDone = false
local gen = 0 -- bumped by reset(): a pending radio call from the last match is dropped

local function radio(key: string)
	Remotes.get("Bunker"):FireAllClients({ kind = "Radio", key = key })
end

local function players(): number
	return math.max(1, #Survivors.list())
end

local function arm(on: boolean)
	if not door or broken then
		return
	end
	if on then
		local max = Config.DoorHealth * players()
		door:SetAttribute("MaxHealth", max)
		door:SetAttribute("Health", max)
	end
	door:SetAttribute("Armed", on)
	workspace:SetAttribute("BunkerAlarm", on)
end

local function breach()
	if not door or broken then
		return
	end
	broken = true
	door:SetAttribute("Armed", false)
	door:SetAttribute("Health", 0)
	workspace:SetAttribute("BunkerBreachAt", workspace:GetServerTimeNow())
	if hit then
		hit.CanCollide = false
		hit.CanQuery = false
	end
	Unlocks.openZone(ZONE)
	if workspace:GetAttribute("GameState") == "Playing" then
		Zombies.rush(players())
	end
end

local function onPower()
	local on = workspace:GetAttribute("Power") == true
	arm(on)
	if on and door and not broken then
		local my = gen
		task.delay(Config.PowerRadioDelay, function()
			if gen == my and workspace:GetAttribute("Power") then
				radio("Power")
			end
		end)
	end
end

-- New match: the door is sealed and whole again, the alarm off (Unlocks.reset closes zone 8 and the power).
function Bunker.reset()
	gen += 1
	broken, nearDone = false, false
	workspace:SetAttribute("BunkerAlarm", false)
	workspace:SetAttribute("BunkerBreachAt", nil)
	if door then
		door:SetAttribute("MaxHit", Config.MaxHitShare)
		door:SetAttribute("MaxHealth", Config.DoorHealth)
		door:SetAttribute("Health", Config.DoorHealth)
		door:SetAttribute("Armed", false)
	end
	if hit then
		hit.CanCollide = true
		hit.CanQuery = true
	end
end

local function dev(cmd: string)
	if cmd == "power" then
		workspace:SetAttribute("Power", true)
	elseif cmd == "near" then
		nearDone = true
		radio("Near")
	elseif cmd == "breach" then
		breach()
	elseif cmd == "reset" then
		Bunker.reset()
		workspace:SetAttribute("Power", false)
	else
		local n = tonumber(cmd:match("^damage:(%d+)$"))
		if n and door and door:GetAttribute("Armed") then
			local hp = math.max(0, (door:GetAttribute("Health") or 0) - n)
			door:SetAttribute("Health", hp)
			if hp <= 0 then
				breach()
			end
		end
	end
end

function Bunker.start()
	local bunker = workspace.Map.Level1.Structure:FindFirstChild("Bunker")
	door = bunker and bunker:FindFirstChild("Door")
	if not door then
		return -- a map without the bunker
	end
	hit = door.PrimaryPart or door:FindFirstChild("Hit")
	Shootables.onBroken(door, breach)
	Bunker.reset()
	workspace:GetAttributeChangedSignal("Power"):Connect(onPower)
	-- the "you're close" call: the first standing survivor near the door after the power, once a match
	task.spawn(function()
		while true do
			task.wait(0.5)
			if hit and not nearDone and not broken and door:GetAttribute("Armed") then
				for _, p in Survivors.list() do
					local _, root = Survivors.standing(p)
					if root and (root.Position - hit.Position).Magnitude <= Config.NearRadius then
						nearDone = true
						radio("Near")
						break
					end
				end
			end
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevBunker"):Connect(function()
			local cmd = workspace:GetAttribute("DevBunker")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevBunker", nil)
				dev(cmd)
			end
		end)
	end
end

return Bunker
