-- Edit-time dresser (never required at runtime): fills Workspace.Map.Level1.Props.Dressing from ReplicatedStorage.Models.Props.
-- Run after BuildProps: require(game.ServerScriptService.Server.Build.PlaceProps).build()
-- Leaves lane B's Props.Lights / Props.Fog alone: light fixtures sit on B's light positions with their own lights
-- stripped (B's tuned lights stay the source), and power-gated pieces get B's PowerLight / PowerNeon tags.
-- Layout follows vault/map.md. Kept clear: window inside points, doorways, prompts, the pump-island loop.
-- Each row: prop, x, y, z, yaw (radians; props face -Z, so PI/2 faces -X, -PI/2 faces +X, PI faces +Z).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PI = math.pi
local W, E, S = PI / 2, -PI / 2, PI

local PLACES = {
	-- Shop (start room)
	{ "ShopCounter", 14, 0, 32, W }, { "Register", 13.2, 3.5, 30.5, W }, { "CounterRack", 13.2, 3.5, 33.5, W },
	{ "ShopShelf", -6, 0, 21, W }, { "ShopShelf", -12, 0, 21, W }, { "ShopShelf", 7, 0, 21, W },
	{ "ShopShelfWall", 0, 0, 37.5, 0 }, { "ShopShelfWall", -19.5, 0, 22.5, E },
	{ "DrinksFridge", 18.3, 0, 13, W }, { "IceChest", -15.5, 0, 10.6, S }, { "Atm", -18.6, 0, 35.8, E },
	{ "MopBucket", 5.5, 0, 35.6, 0 }, { "WetFloorSign", 3.5, 0, 26, 0.4 }, { "CardboardBoxes", 17, 0, 36, 0.3 },
	{ "CeilingTube", -10, 14, 18, 0 }, { "CeilingTube", 10, 14, 18, 0 }, { "CeilingTube", -10, 14, 30, 0 }, { "CeilingTube", 10, 14, 30, 0 },
	{ "WallPoster", -12, 9.5, 8.5, S }, { "WallClock", 12, 10, 8.5, S },

	-- Garage (car on the lift = landmark)
	{ "CarLift", -36, 0, 10, W }, { "LiftCar", -36, 4.7, 10, W },
	{ "ToolChest", -24.5, 0, 18.6, 0 }, { "ToolChest", -29.5, 0, 18.6, 0 },
	{ "Workbench", -45.5, 0, 13.5, E }, { "GarageShelf", -21, 0, -4, W },
	{ "OilDrumStack", -42, 0, -12, 0.4 }, { "OilDrum", -24, 0, -13.5, 0 }, { "OilDrum", -22, 0, -11.3, 0 },
	{ "TireStack", -43.5, 0, -5, 0 }, { "WorkLamp", -29, 0, 3, W }, { "Jack", -29, 0, 6.5, 0.6 },
	{ "WallBuyOutline", -30, 5, -15.5, S },

	-- Forecourt (canopy + pumps = training loop)
	{ "FuelPump", -5.6, 0.4, -18, 0 }, { "FuelPump", -2.4, 0.4, -18, 0 }, { "FuelPump", 12.4, 0.4, -18, 0 }, { "FuelPump", 15.6, 0.4, -18, 0 },
	{ "FuelPump", -5.6, 0.4, -8, S }, { "FuelPump", -2.4, 0.4, -8, S }, { "FuelPump", 12.4, 0.4, -8, S }, { "FuelPump", 15.6, 0.4, -8, S },
	{ "CanopyLight", -5, 12, -8, 0 }, { "CanopyLight", 15, 12, -8, 0 }, { "CanopyLight", -5, 12, -18, 0 }, { "CanopyLight", 15, 12, -18, 0 },
	{ "MysteryBox", 5, 0, -13, 0 },
	{ "StationSign", 26, 0, -27, S }, { "TrashCan", -13.5, 0, -4, 0 }, { "TrashCan", 23.5, 0, -4, 0 },
	{ "AirMachine", -17.5, 0, -26.5, E }, { "Bollard", -5, 0, 6, 0 }, { "Bollard", 5, 0, 6, 0 },
	{ "PhoneBooth", 16.5, 0, 5.5, 0 }, { "Newspaper", -13, 0, 6, 0 },
	{ "TrafficCone", -6, 0, -37.5, 0 }, { "TrafficCone", -3, 0, -38.5, 0.5 }, { "TrafficCone", 0.5, 0, -37.8, 1 },
	{ "StreetLight", -32, 0, -43.5, S }, { "StreetLight", 42, 0, -43.5, S },

	-- Diner (jukebox + neon owl = landmarks)
	{ "DinerCounter", 50, 0, -12, S },
	{ "BarStool", 44.5, 0, -9.3, 0 }, { "BarStool", 47.5, 0, -9.3, 0 }, { "BarStool", 50.5, 0, -9.3, 0 }, { "BarStool", 53.5, 0, -9.3, 0 },
	{ "DinerBooth", 34, 0, 6.5, 0 }, { "DinerBooth", 44.5, 0, -1, 0 },
	{ "NapkinSet", 34, 2.8, 6.5, 0 }, { "NapkinSet", 44.5, 2.8, -1, 0 },
	{ "Jukebox", 46, 0, 10.8, 0 }, { "MenuBoard", 52, 7, -19.5, S },
	{ "DinerPendant", 38, 13, -12, 0 }, { "DinerPendant", 50, 13, -12, 0 }, { "DinerPendant", 38, 13, 2, 0 }, { "DinerPendant", 50, 13, 2, 0 },
	{ "NeonOwlSign", 31, 14, -4, W },
	{ "PerkMachine", 34, 0, -14, E }, { "PowerSwitch", 57.5, 4, 7, W },
	{ "PalletStack", 52, 0, 10, 0.2 }, { "CardboardBoxes", 55.5, 0, 10.5, -0.3 },

	-- Back lots (zombie side)
	{ "Dumpster", -30, 0, 44, 0.1 }, { "Dumpster", 30, 0, 44, -0.1 },
	{ "TrashBags", -35, 0, 46, 0 }, { "TrashBags", 25, 0, 47, 1 },
	{ "PalletStack", -56, 0, 30, 0.5 }, { "OilDrum", -52, 0, -22, 0 },
}

-- lane B's Props.Lights already lights these spots
local STRIP = { CeilingTube = true, CanopyLight = true, DinerPendant = true, WorkLamp = true }
-- dark until the power is on (garage + diner + the neon sign)
local POWERED = { NeonOwlSign = true, Jukebox = true, PerkMachine = true, DinerPendant = true, WorkLamp = true }

local function prepare(m: Model, name: string)
	for _, d in m:GetDescendants() do
		if STRIP[name] and d:IsA("Light") then
			d:Destroy()
		elseif STRIP[name] and d:IsA("Attachment") then
			CollectionService:RemoveTag(d, "Hum")
		end
	end
	if POWERED[name] then
		CollectionService:AddTag(m, "PowerLight")
		local glow = m:FindFirstChild("Glow")
		for _, p in glow and glow:GetDescendants() or {} do
			if p:IsA("BasePart") then
				CollectionService:AddTag(p, "PowerNeon")
			end
		end
	end
end

local Place = {}

function Place.build()
	local level = workspace.Map.Level1
	local props = level:FindFirstChild("Props") or Instance.new("Folder")
	props.Name = "Props"
	props.Parent = level
	local old = props:FindFirstChild("Dressing")
	if old then
		old:Destroy()
	end
	local dressing = Instance.new("Folder")
	dressing.Name = "Dressing"
	local library = ReplicatedStorage.Models.Props
	local missing = {}
	for _, row in PLACES do
		local source = library:FindFirstChild(row[1])
		if source then
			local m = source:Clone()
			m:PivotTo(CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, row[5], 0))
			prepare(m, row[1])
			m.Parent = dressing
		else
			table.insert(missing, row[1])
		end
	end
	dressing.Parent = props
	-- lane B's neon panels were placeholders "until the props kit replaces them": hide the ones a fixture now covers
	local lights = props:FindFirstChild("Lights")
	for _, panel in lights and lights:GetChildren() or {} do
		for _, row in PLACES do
			if STRIP[row[1]] and Vector2.new(panel.Position.X - row[2], panel.Position.Z - row[4]).Magnitude < 2.5 then
				panel.Transparency = 1
			end
		end
	end
	return ("placed %d props%s"):format(#dressing:GetChildren(), #missing > 0 and (", missing: " .. table.concat(missing, ",")) or "")
end

return Place
