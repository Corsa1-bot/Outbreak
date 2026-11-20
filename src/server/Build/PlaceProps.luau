-- Edit-time dresser (never required at runtime): fills Workspace.Map.Level1.Props from ReplicatedStorage.Models.Props.
-- Run after BuildProps: require(game.ServerScriptService.Server.Build.PlaceProps).build()
-- Layout follows vault/map.md. Kept clear: window inside points, doorways, prompts, the pump-island loop.
-- Each row: prop, x, y, z, yaw (radians; props face -Z, so PI/2 faces -X, -PI/2 faces +X, PI faces +Z).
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
	{ "CeilingTube", -8, 13.6, 23, 0 }, { "CeilingTube", 8, 13.6, 23, 0 }, { "CeilingTube", 0, 13.6, 15, 0 }, { "CeilingTube", 0, 13.6, 31, 0 },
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
	{ "CanopyLight", -6, 12, -19, 0 }, { "CanopyLight", 5, 12, -19, 0 }, { "CanopyLight", 16, 12, -19, 0 },
	{ "CanopyLight", -6, 12, -7, 0 }, { "CanopyLight", 5, 12, -7, 0 }, { "CanopyLight", 16, 12, -7, 0 },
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
	{ "DinerPendant", 34, 13, 6.5, 0 }, { "DinerPendant", 44.5, 13, -1, 0 }, { "DinerPendant", 50, 13, -12, 0 },
	{ "NeonOwlSign", 31, 14, -4, W },
	{ "PerkMachine", 34, 0, -14, E }, { "PowerSwitch", 57.5, 4, 7, W },
	{ "PalletStack", 52, 0, 10, 0.2 }, { "CardboardBoxes", 55.5, 0, 10.5, -0.3 },

	-- Back lots (zombie side)
	{ "Dumpster", -30, 0, 44, 0.1 }, { "Dumpster", 30, 0, 44, -0.1 },
	{ "TrashBags", -35, 0, 46, 0 }, { "TrashBags", 25, 0, 47, 1 },
	{ "PalletStack", -56, 0, 30, 0.5 }, { "OilDrum", -52, 0, -22, 0 },
}

local Place = {}

function Place.build()
	local level = workspace.Map.Level1
	local props = level:FindFirstChild("Props") or Instance.new("Folder")
	props.Name = "Props"
	props:ClearAllChildren()
	local library = ReplicatedStorage.Models.Props
	local missing = {}
	for _, row in PLACES do
		local source = library:FindFirstChild(row[1])
		if source then
			local m = source:Clone()
			m:PivotTo(CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, row[5], 0))
			m.Parent = props
		else
			table.insert(missing, row[1])
		end
	end
	props.Parent = level
	return ("placed %d props%s"):format(#props:GetChildren(), #missing > 0 and (", missing: " .. table.concat(missing, ",")) or "")
end

return Place
