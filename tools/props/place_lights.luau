-- Edit-time: Map 1 light pools + fog volumes under Workspace.Map.Level1.Props (Lane B).
-- These lights are the source of truth; Build/PlaceProps sets real fixtures on the same spots (Props.Dressing)
-- and strips their own lights, so the panels here go invisible where a fixture covers them.
-- Order in Studio: BuildProps -> PlaceProps -> this file.
-- Brightness play-tested in Future lighting (2026-11-20): canopy 5, tubes 1.3 (2.2 overexposed the pale shop), work lamp 4, pendants 3.2, emergency 0.9.
-- Run in Studio (Edit): loadstring(<this file>)()()
local CollectionService = game:GetService("CollectionService")

return function()
	local level = workspace.Map.Level1
	local props = level:FindFirstChild("Props") or Instance.new("Folder")
	props.Name = "Props"
	props.Parent = level
	local old = props:FindFirstChild("Lights")
	if old then
		old:Destroy()
	end
	local lights = Instance.new("Folder")
	lights.Name = "Lights"

	local TUBE = Color3.fromRGB(214, 255, 232)
	local SODIUM = Color3.fromRGB(255, 168, 92)
	local WORK = Color3.fromRGB(255, 214, 140)
	local AMBER = Color3.fromRGB(255, 196, 130)
	local RED = Color3.fromRGB(255, 46, 34)

	-- name, pos, panel size, glow colour, light {class, colour, range, brightness, shadows}, tags
	local FIXTURES = {
		{ "ShopTube1", Vector3.new(-10, 13.8, 18), Vector3.new(5, 0.25, 0.7), TUBE, { "PointLight", TUBE, 18, 1.3 }, { "Hum" } },
		{ "ShopTube2", Vector3.new(10, 13.8, 18), Vector3.new(5, 0.25, 0.7), TUBE, { "PointLight", TUBE, 18, 1.3 }, { "Flicker" } },
		{ "ShopTube3", Vector3.new(-10, 13.8, 30), Vector3.new(5, 0.25, 0.7), TUBE, { "PointLight", TUBE, 18, 1.3 }, {} },
		{ "ShopTube4", Vector3.new(10, 13.8, 30), Vector3.new(5, 0.25, 0.7), TUBE, { "PointLight", TUBE, 18, 1.3 }, { "Hum" } },

		{ "GarageWorkLamp", Vector3.new(-33, 15.6, -4), Vector3.new(1.4, 0.5, 1.4), WORK, { "SpotLight", WORK, 26, 4, true }, { "PowerLight", "PowerNeon" } },
		{ "GarageFill", Vector3.new(-33, 15.6, 10), Vector3.new(4, 0.25, 0.7), WORK, { "PointLight", WORK, 22, 2.5 }, { "PowerLight", "PowerNeon" } },
		{ "GarageEmergency", Vector3.new(-33, 14.5, 2), Vector3.new(0.8, 0.5, 0.5), RED, { "PointLight", RED, 18, 0.9 }, { "EmergencyLight" } },

		{ "CanopyLight1", Vector3.new(-5, 11.8, -8), Vector3.new(3, 0.25, 3), SODIUM, { "SpotLight", SODIUM, 26, 5, true }, {} },
		{ "CanopyLight2", Vector3.new(15, 11.8, -8), Vector3.new(3, 0.25, 3), SODIUM, { "SpotLight", SODIUM, 26, 5 }, {} },
		{ "CanopyLight3", Vector3.new(-5, 11.8, -18), Vector3.new(3, 0.25, 3), SODIUM, { "SpotLight", SODIUM, 26, 5 }, {} },
		{ "CanopyLight4", Vector3.new(15, 11.8, -18), Vector3.new(3, 0.25, 3), SODIUM, { "SpotLight", SODIUM, 26, 5 }, { "Flicker" } },

		{ "DinerPendant1", Vector3.new(38, 11.5, -12), Vector3.new(1.2, 0.6, 1.2), AMBER, { "SpotLight", AMBER, 18, 3.2 }, { "PowerLight", "PowerNeon" } },
		{ "DinerPendant2", Vector3.new(50, 11.5, -12), Vector3.new(1.2, 0.6, 1.2), AMBER, { "SpotLight", AMBER, 18, 3.2 }, { "PowerLight", "PowerNeon" } },
		{ "DinerPendant3", Vector3.new(38, 11.5, 2), Vector3.new(1.2, 0.6, 1.2), AMBER, { "SpotLight", AMBER, 18, 3.2 }, { "PowerLight", "PowerNeon" } },
		{ "DinerPendant4", Vector3.new(50, 11.5, 2), Vector3.new(1.2, 0.6, 1.2), AMBER, { "SpotLight", AMBER, 18, 3.2 }, { "PowerLight", "PowerNeon" } },
		{ "DinerEmergency", Vector3.new(44, 12.4, -4), Vector3.new(0.8, 0.5, 0.5), RED, { "PointLight", RED, 18, 0.9 }, { "EmergencyLight" } },
	}

	-- spots that get a real props-kit fixture from Build/PlaceProps (its own light is stripped there)
	local COVERED = { ShopTube = true, CanopyLight = true, DinerPendant = true }

	for _, f in FIXTURES do
		local name, pos, size, glow, light, tags = table.unpack(f)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Material = Enum.Material.Neon
		-- neon reads much brighter than its colour: keep it near 60% (vault/models-vfx.md)
		p.Color = glow:Lerp(Color3.new(0, 0, 0), 0.4)
		-- Lane A's PlaceProps puts a real fixture on these spots: keep only the light
		if COVERED[name:gsub("%d+$", "")] then
			p.Transparency = 1
		end
		local l = Instance.new(light[1])
		l.Color, l.Range, l.Brightness, l.Shadows = light[2], light[3], light[4], light[5] == true
		if l:IsA("SpotLight") then
			l.Face = Enum.NormalId.Bottom
			l.Angle = 120
		end
		l.Parent = p
		for _, tag in tags do
			CollectionService:AddTag(p, tag)
		end
		if table.find(tags, "Hum") then
			p:SetAttribute("Sound", "FluorescentHum")
		end
		p.Parent = lights
	end
	lights.Parent = props

	-- props that keep their own light (Dressing): first-guess builder values are ~2.5x too dim
	local DRESSING = {
		StreetLight = 5, StationSign = 2, NeonOwlSign = 3, Jukebox = 2, PerkMachine = 2.4,
		MysteryBox = 2, DrinksFridge = 1.6, PowerSwitch = 1,
	}
	local dressing = props:FindFirstChild("Dressing")
	for _, m in dressing and dressing:GetChildren() or {} do
		local b = DRESSING[m.Name]
		for _, l in b and m:GetDescendants() or {} do
			if l:IsA("Light") then
				l.Brightness = b
			end
		end
	end

	-- drifting ground fog outside (Ambience culls it by distance)
	local old2 = props:FindFirstChild("Fog")
	if old2 then
		old2:Destroy()
	end
	local fog = Instance.new("Folder")
	fog.Name = "Fog"
	for i, v in {
		{ Vector3.new(5, 1.5, -40), Vector3.new(70, 3, 12) }, -- road in front of the canopy
		{ Vector3.new(-52, 1.5, 2), Vector3.new(10, 3, 40) }, -- past the garage
		{ Vector3.new(64, 1.5, -4), Vector3.new(10, 3, 36) }, -- past the diner
		{ Vector3.new(0, 1.5, 48), Vector3.new(60, 3, 10) }, -- back lot behind the shop
	} do
		local p = Instance.new("Part")
		p.Name = "FogPatch" .. i
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Transparency = 1
		p.Position, p.Size = v[1], v[2]
		CollectionService:AddTag(p, "FogPatch")
		p.Parent = fog
	end
	fog.Parent = props
	return ("%d fixtures, %d fog patches"):format(#lights:GetChildren(), #fog:GetChildren())
end
