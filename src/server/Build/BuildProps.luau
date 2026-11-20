-- Edit-time builder (lane B's, moved here so Rojo syncs it): ReplicatedStorage.Models.Props from the Map 1 props kit.
-- 1) node tools/design/kit_to_parts.mjs assets/design/MapProps/props-kit.js > src/server/Build/PropKit.luau
-- 2) In Studio (Edit): require(game.ServerScriptService.Server.Build.BuildProps)(require(<PropKit>).Assets)
-- Props are static: every part anchored, welds not needed. Big pieces collide, clutter doesn't.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(KIT)
	local MAT = {
		Concrete = Enum.Material.Concrete, ConcreteDark = Enum.Material.Concrete, Tile = Enum.Material.SmoothPlastic,
		MetalPaint = Enum.Material.SmoothPlastic, MetalDark = Enum.Material.Metal, Steel = Enum.Material.Metal,
		Rust = Enum.Material.CorrodedMetal, Wood = Enum.Material.Wood, WoodDark = Enum.Material.Wood,
		Rubber = Enum.Material.SmoothPlastic, Chrome = Enum.Material.Metal, Glass = Enum.Material.SmoothPlastic,
		Cardboard = Enum.Material.Cardboard, Vinyl = Enum.Material.SmoothPlastic, Trash = Enum.Material.Plastic,
	}
	-- light per prop: class, colour, range, brightness, shadows (only 2 kinds cast shadows).
	-- Brightness play-tested in Future lighting (lane B, 2026-11-20): ~2.5-3x the first guess.
	local LIGHT = {
		CeilingTube = { "PointLight", Color3.fromRGB(214, 255, 232), 16, 2.2, false },
		DrinksFridge = { "PointLight", Color3.fromRGB(200, 240, 255), 8, 1.6, false },
		WorkLamp = { "SpotLight", Color3.fromRGB(255, 220, 150), 22, 4, true },
		CanopyLight = { "SpotLight", Color3.fromRGB(255, 168, 92), 26, 5, false },
		StationSign = { "PointLight", Color3.fromRGB(255, 120, 90), 14, 2, false },
		Jukebox = { "PointLight", Color3.fromRGB(255, 110, 190), 10, 2, false },
		NeonOwlSign = { "PointLight", Color3.fromRGB(255, 80, 150), 20, 3, false },
		DinerPendant = { "SpotLight", Color3.fromRGB(255, 196, 130), 16, 3.2, false },
		MysteryBox = { "PointLight", Color3.fromRGB(255, 214, 150), 10, 2, false },
		PerkMachine = { "PointLight", Color3.fromRGB(90, 190, 255), 12, 2.4, false },
		PowerSwitch = { "PointLight", Color3.fromRGB(255, 60, 40), 6, 1, false },
		StreetLight = { "SpotLight", Color3.fromRGB(255, 176, 100), 34, 5, true },
	}
	local HUM = { CeilingTube = "FluorescentHum", DrinksFridge = "FridgeHum", NeonOwlSign = "NeonBuzz", PerkMachine = "FridgeHum" }
	local SOLID_MIN = 2.5 -- parts with a side >= this many studs collide

	local function makePart(e, parent)
		local c = e.cf
		local p = Instance.new("Part")
		p.Name = e.name
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local size = Vector3.new(e.size[1], e.size[2], e.size[3])
		local uniform = math.abs(size.Y - size.Z) < 0.01 and (e.shape == "Cylinder" or math.abs(size.X - size.Y) < 0.01)
		if e.shape ~= "Block" and uniform then
			p.Shape = Enum.PartType[e.shape]
		elseif e.shape ~= "Block" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = e.shape == "Ball" and Enum.MeshType.Sphere or Enum.MeshType.Cylinder
			mesh.Parent = p
		end
		p.Size = size
		p.CFrame = CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
		p.Color = Color3.fromHex(e.color)
		if e.glow then
			-- Neon blows out to white above ~60% colour (vault/models-vfx.md)
			p.Color = p.Color:Lerp(Color3.new(0, 0, 0), 0.4)
		end
		p.Material = e.glow and Enum.Material.Neon or MAT[e.slot] or Enum.Material.SmoothPlastic
		if e.slot == "Glass" then
			p.Transparency = 0.5
		end
		p.CastShadow = not e.glow and size.Magnitude > 1.5
		p.CanCollide = math.max(size.X, size.Y, size.Z) >= SOLID_MIN
		p.CanTouch = false
		p.CanQuery = p.CanCollide
		p.Parent = parent
		return p
	end

	local function attach(model, name, pos)
		local host = model.PrimaryPart
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = host.CFrame:ToObjectSpace(CFrame.new(pos[1], pos[2], pos[3]))
		a.Parent = host
		return a
	end

	local models = ReplicatedStorage:FindFirstChild("Models") or Instance.new("Folder")
	models.Name = "Models"
	models.Parent = ReplicatedStorage
	local old = models:FindFirstChild("Props")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Props"

	local count = 0
	for name, groups in KIT do
		local model = Instance.new("Model")
		model.Name = name
		local markers = {}
		for _, g in groups do
			if g.marker then
				table.insert(markers, { name = g.group, pos = g.marker })
			elseif #g.parts > 0 then
				local holder = #groups > 1 and Instance.new("Model") or model
				if holder ~= model then
					holder.Name = g.group
					holder.Parent = model
				end
				for _, e in g.parts do
					makePart(e, holder)
					count += 1
				end
				for _, m in g.markers or {} do
					table.insert(markers, { name = m.name, pos = m.pos })
				end
			end
		end
		-- pivot at the footprint origin the brief asked for
		local anchor = Instance.new("Part")
		anchor.Name = "Origin"
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.2
		anchor.CFrame = CFrame.identity
		anchor.Parent = model
		model.PrimaryPart = anchor

		local hasSound = false
		for _, m in markers do
			hasSound = hasSound or m.name == "Sound"
		end
		for _, m in markers do
			local a = attach(model, m.name, m.pos)
			if m.name == "Light" and LIGHT[name] then
				local cfg = LIGHT[name]
				local light = Instance.new(cfg[1])
				light.Color, light.Range, light.Brightness, light.Shadows = cfg[2], cfg[3], cfg[4], cfg[5]
				if light:IsA("SpotLight") then
					light.Face = Enum.NormalId.Bottom
					light.Angle = 110
				end
				light.Parent = a
			end
			-- one hum per prop: on its Sound marker, else on its Light marker
			if HUM[name] and (m.name == "Sound" or (m.name == "Light" and not hasSound)) then
				a:SetAttribute("Sound", HUM[name])
				CollectionService:AddTag(a, "Hum")
			end
		end
		model.Parent = folder
	end
	folder.Parent = models
	return ("built %d props, %d parts"):format(#folder:GetChildren(), count)
end
