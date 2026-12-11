-- The bundle room (user 2026-12-02: "clicking on it will take the player to a room with glitching lights that fit our
-- game theme and can see all the items/skins that come with the pass"): VIEW BUNDLE in the SHOP fades to a dark
-- concrete room built here on the client far above the map. Each item stands on its own plinth under a spotlight
-- (skins on a gun, turning; gloves as a gloved hand), the strip lights stutter and drop out like a failing generator,
-- one red emergency lamp. < > walk the camera along the plinths; BUY (Credits, Services/Market) and BACK.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local fit = require(script.Parent.Scale)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local Models = require(script.Parent.Parent.Combat.Models)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)

local player = Players.LocalPlayer
local CREDIT = Color3.fromRGB(120, 210, 255)
local ORIGIN = Vector3.new(0, 2600, 0) -- far above the map
local GAP = 9 -- studs between plinths
local GUN = "Brigand" -- (user: "use the brigand model")

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end

local BundleRoom = {}

local state -- { bundle, folder, items = { {pos, model, item} }, at, conns, lights, hum, camType, camCF }

local function part(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

-- ── overlay
local gui = new("ScreenGui", { Name = "BundleRoom", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 12, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
local cover = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10, Parent = new("ScreenGui", { Name = "BundleFade", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, Parent = player.PlayerGui }) })
-- a scan-line flicker over the screen when the lights glitch
local scan = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 40, 60), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
local ui = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, Parent = gui })
fit(ui)
local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end
local bundleName = txt({ TextSize = 72, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(90, 56), Size = UDim2.fromOffset(1000, 84), Parent = ui })
local stripe = new("Frame", { Position = UDim2.fromOffset(96, 142), Size = UDim2.fromOffset(84, 5), BorderSizePixel = 0, Parent = ui })
local countText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(92, 156), Size = UDim2.fromOffset(600, 30), Parent = ui })
local itemRarity = txt({ TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(92, 790), Size = UDim2.fromOffset(800, 30), Parent = ui })
local itemName = txt({ TextSize = 64, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(90, 818), Size = UDim2.fromOffset(1000, 74), Parent = ui })
local status = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(92, 896), Size = UDim2.fromOffset(1000, 30), Parent = ui })
local back = W.button({ Text = "BACK", Size = UDim2.fromOffset(200, 56), Position = UDim2.fromOffset(90, 950), Parent = ui })
local prev = W.button({ Text = "<", TextSize = 40, Size = UDim2.fromOffset(76, 76), Position = UDim2.fromOffset(90, 500), Parent = ui })
local nextB = W.button({ Text = ">", TextSize = 40, Size = UDim2.fromOffset(76, 76), Position = UDim2.fromOffset(1754, 500), Parent = ui })
local buy, buyLabel = W.button({ Text = "", Primary = true, TextSize = 30, Size = UDim2.fromOffset(420, 64), Position = UDim2.fromOffset(1410, 946), Parent = ui })
-- the other way to pay (user 2026-12-10: "bundles to be able to be bought via robux directly"): Services/Market bundleRobux
local buyRobux, buyRobuxLabel = W.button({ Text = "", TextSize = 28, Size = UDim2.fromOffset(200, 64), Position = UDim2.fromOffset(1196, 946), Parent = ui })
local worth = txt({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(1410, 910), Size = UDim2.fromOffset(420, 30), Parent = ui })

local function ownedSet()
	local set = {}
	for key in string.gmatch(player:GetAttribute("Owned") or "", "[^,]+") do
		set[key] = true
	end
	return set
end

-- ── the room
-- the glove model (Config/GloveModel: the Standard glove from Blender, tools/gloves) in this glove's skin
-- (Shared/Modules/GloveSkin: pattern tiles, leather, accents, its emblem)
local GloveSkin = require(ReplicatedStorage.Shared.Modules.GloveSkin)
local function gloveHand(g, at: CFrame, parent)
	return GloveSkin.hand(g, at, 0.75, parent) -- display scale (1.7 was far too big next to the guns)
end

local function build(bundle)
	local folder = Instance.new("Folder")
	folder.Name = "BundleRoomWorld"
	local n = #bundle.Items
	local width = n * GAP + 16
	local o = ORIGIN
	local concrete = Color3.fromRGB(52, 54, 58)
	-- shell
	part({ Size = Vector3.new(width, 1, 30), CFrame = CFrame.new(o + Vector3.new(0, -0.5, 0)), Color = Color3.fromRGB(38, 40, 44), Material = Enum.Material.Concrete, Parent = folder })
	part({ Size = Vector3.new(width, 1, 30), CFrame = CFrame.new(o + Vector3.new(0, 16.5, 0)), Color = Color3.fromRGB(30, 31, 34), Material = Enum.Material.Concrete, Parent = folder })
	part({ Size = Vector3.new(width, 17, 1), CFrame = CFrame.new(o + Vector3.new(0, 8, -8)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	part({ Size = Vector3.new(width, 17, 1), CFrame = CFrame.new(o + Vector3.new(0, 8, 15)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	for side = -1, 1, 2 do
		part({ Size = Vector3.new(1, 17, 30), CFrame = CFrame.new(o + Vector3.new(side * width / 2, 8, 0)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	end
	-- hazard band along the back wall and a red emergency lamp
	part({ Size = Vector3.new(width, 0.3, 0.2), CFrame = CFrame.new(o + Vector3.new(0, 0.9, -7.4)), Color = Color3.fromRGB(120, 112, 88), Material = Enum.Material.SmoothPlastic, Parent = folder })
	local lamp = part({ Size = Vector3.new(0.8, 0.5, 0.4), CFrame = CFrame.new(o + Vector3.new(width / 2 - 3, 13, -7.3)), Color = Color3.fromRGB(255, 40, 30), Material = Enum.Material.Neon, Parent = folder })
	-- a soft fill so the concrete reads (the strip lights do the drama)
	local fill = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(o + Vector3.new(0, 12, 8)), Parent = folder })
	local fl = Instance.new("PointLight")
	fl.Color, fl.Range, fl.Brightness = Color3.fromRGB(170, 180, 190), 50, 1.4
	fl.Parent = fill
	local red = Instance.new("PointLight")
	red.Color, red.Range, red.Brightness = Color3.fromRGB(255, 40, 30), 26, 1.2
	red.Parent = lamp
	-- strip lights over each plinth (they glitch)
	local lights = {}
	local items = {}
	for i, item in bundle.Items do
		local x = (i - (n + 1) / 2) * GAP
		local base = o + Vector3.new(x, 0, 0)
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 3.6, 3.6), CFrame = CFrame.new(base + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(26, 27, 30), Material = Enum.Material.Metal, Parent = folder })
		-- a thin glowing lip in the bundle colour round a dark top (a full neon top read as a blinding disc)
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 3.72, 3.72), CFrame = CFrame.new(base + Vector3.new(0, 3.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = bundle.Color, Material = Enum.Material.Neon, Parent = folder })
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 3.5, 3.5), CFrame = CFrame.new(base + Vector3.new(0, 3.04, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(20, 21, 24), Material = Enum.Material.Metal, Parent = folder })
		local tube = part({ Size = Vector3.new(4, 0.25, 0.5), CFrame = CFrame.new(base + Vector3.new(0, 15.8, 1)), Color = Color3.fromRGB(230, 240, 236), Material = Enum.Material.Neon, Parent = folder })
		local spot = Instance.new("SpotLight")
		spot.Face, spot.Angle, spot.Range, spot.Brightness = Enum.NormalId.Bottom, 50, 22, 2.4
		spot.Color = Color3.fromRGB(235, 240, 236)
		spot.Parent = tube
		table.insert(lights, { tube = tube, light = spot, base = spot.Brightness, glitchUntil = 0 })
		-- a steady key light from the front (the strips above stutter; this keeps the item readable)
		local key = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.lookAt(base + Vector3.new(0, 9, 7), base + Vector3.new(0, 5, 0)), Parent = folder })
		local kl = Instance.new("SpotLight")
		kl.Face, kl.Angle, kl.Range, kl.Brightness = Enum.NormalId.Front, 35, 16, 2.2
		kl.Color = Color3.fromRGB(255, 244, 232)
		kl.Parent = key
		-- the item
		local kind, key = string.match(item, "^(%a+):(.+)$")
		local model
		local stand = CFrame.new(base + Vector3.new(0, 5, 0))
		if kind == "Skin" then
			model = Models.weapon(GUN)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				end
			end
			-- scale up so a gun reads like a display piece
			model:ScaleTo(2.2)
			model:PivotTo(stand)
			model.Parent = folder
			Skin.apply(model, key)
		elseif kind == "Glove" then
			local g = Market.GloveByKey[key]
			if g then
				model = gloveHand(g, stand, folder)
			end
		end
		-- turn about the middle of the item, not its pivot (a gun's pivot is at its grip: it sat off to one side)
		local center = model and model:GetBoundingBox()
		table.insert(items, { pos = base, model = model, item = item, kind = kind, key = key, offset = center and center:ToObjectSpace(model:GetPivot()) or CFrame.identity })
	end
	folder.Parent = workspace
	return folder, items, lights
end

-- ── showing one item
local function camFor(i)
	local it = state.items[i]
	-- closer in on the item (user 2026-12-10: "you are closer to the skin.. right now too far"; was 7.2 up / 9.5 back)
	return CFrame.lookAt(it.pos + Vector3.new(0, 6.3, 6.4), it.pos + Vector3.new(0, 5, 0))
end

local function draw()
	if not state then
		return
	end
	local b = state.bundle
	local set = ownedSet()
	local it = state.items[state.at]
	bundleName.Text = b.Name
	stripe.BackgroundColor3 = b.Color
	countText.Text = state.at .. " / " .. #state.items .. "  ·  ENDS IN " .. math.max(0, (b.Until - os.time()) // 86400) .. " DAYS"
	if it.kind == "Skin" and SKIN[it.key] then
		local r = SkinCfg.Rarities[SKIN[it.key].Rarity]
		itemRarity.Text = r.Name .. " SKIN"
		itemRarity.TextColor3 = r.Color
		itemName.Text = SKIN[it.key].Name
	else
		local g = Market.GloveByKey[it.key]
		local r = g and SkinCfg.Rarities[g.Rarity or ""]
		itemRarity.Text = if r then r.Name .. " GLOVES" .. (if g.Pattern then "  ·  " .. g.Pattern else "") else "GLOVES"
		itemRarity.TextColor3 = if r then r.Color else Theme.Khaki
		itemName.Text = g and g.Name or it.key
	end
	local all = true
	for _, item in b.Items do
		all = all and set[item] == true
	end
	buyLabel.Text = if all then "OWNED" else "BUY BUNDLE  ·  " .. commas(b.Credits) .. " C"
	worth.Text = if all then "" else "was " .. commas(b.Was) .. " C  ·  you have " .. commas(player:GetAttribute("Credits") or 0) .. " C"
	buy:SetAttribute("Disabled", all or (player:GetAttribute("Credits") or 0) < b.Credits or nil)
	buyRobux.Visible = not all and b.Robux ~= nil
	buyRobuxLabel.Text = if b.Robux then "R$ " .. b.Robux.Price else ""
end

local function go(i)
	if not state then
		return
	end
	state.at = (i - 1) % #state.items + 1
	TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { CFrame = camFor(state.at) }):Play()
	draw()
end

local function fadeTo(t)
	local tw = TweenService:Create(cover, TweenInfo.new(0.3), { BackgroundTransparency = t })
	tw:Play()
	tw.Completed:Wait()
end

function BundleRoom.open(bundle)
	if state then
		return
	end
	fadeTo(0)
	local cam = workspace.CurrentCamera
	local folder, items, lights = build(bundle)
	state = { bundle = bundle, folder = folder, items = items, lights = lights, at = 1, conns = {}, camType = cam.CameraType, camCF = cam.CFrame, fov = cam.FieldOfView }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 50
	cam.CFrame = camFor(1)
	Menu.gui.Enabled = false
	gui.Enabled = true
	player:SetAttribute("Showroom", true)
	status.Text = ""
	state.hum = Sfx.loop("FluorescentHum")
	-- the room lives: guns turn, strip lights stutter and drop out, now and then a red scan-line flash
	local t = 0
	table.insert(state.conns, RunService.RenderStepped:Connect(function(dt)
		t += dt
		for _, it in state.items do
			if it.model then
				-- no full turn (user 2026-12-02): guns side-on to the camera, the glove's back to it, drifting a little
				local yaw = (if it.kind == "Skin" then math.rad(90) else 0) + math.sin(t * 0.5 + it.pos.X) * 0.3
				it.model:PivotTo(CFrame.new(it.pos + Vector3.new(0, 5 + 0.12 * math.sin(t * 1.3), 0)) * CFrame.Angles(0, yaw, math.sin(t * 0.8) * 0.03) * it.offset)
			end
		end
		for _, l in state.lights do
			if t > l.glitchUntil and math.random() < dt * 0.35 then
				l.glitchUntil = t + 0.25 + math.random() * 0.5
				if math.random() < 0.5 then
					Sfx.play("FlickerBuzz")
				end
				if math.random() < 0.3 then
					scan.BackgroundTransparency = 0.9
					TweenService:Create(scan, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
				end
			end
			local on = t > l.glitchUntil or math.random() < 0.35
			l.light.Brightness = if on then l.base else 0
			l.tube.Color = if on then Color3.fromRGB(230, 240, 236) else Color3.fromRGB(40, 44, 44)
		end
	end))
	-- the map's night grade is too dark for a showroom: a touch of exposure while inside
	state.exposure = Lighting.ExposureCompensation
	Lighting.ExposureCompensation = state.exposure + 0.3
	draw()
	fadeTo(1)
end

function BundleRoom.close()
	if not state then
		return
	end
	fadeTo(0)
	local s = state
	state = nil
	for _, c in s.conns do
		c:Disconnect()
	end
	if s.hum then
		s.hum:Destroy()
	end
	s.folder:Destroy()
	Lighting.ExposureCompensation = s.exposure
	local cam = workspace.CurrentCamera
	cam.CameraType = s.camType
	cam.CFrame = s.camCF
	cam.FieldOfView = s.fov
	gui.Enabled = false
	Menu.gui.Enabled = true
	player:SetAttribute("Showroom", nil)
	fadeTo(1)
end

back.Activated:Connect(function()
	Sfx.play("MenuClick")
	BundleRoom.close()
end)
prev.Activated:Connect(function()
	Sfx.play("MenuHover")
	go(state and state.at - 1 or 1)
end)
nextB.Activated:Connect(function()
	Sfx.play("MenuHover")
	go(state and state.at + 1 or 1)
end)
buy.Activated:Connect(function()
	if not state or buy:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
	Net.fire("Market", "bundle", state.bundle.Key)
end)
buyRobux.Activated:Connect(function()
	if not state then
		return
	end
	Sfx.play("MenuClick")
	status.Text = "CONFIRM IN THE ROBLOX PROMPT"
	Net.fire("Market", "bundleRobux", state.bundle.Key)
end)
Net.on("Market", function(e)
	if state then
		status.Text = e.text or ""
		status.TextColor3 = if e.ok then Theme.Khaki else Theme.Alert
		draw()
	end
end)
player:GetAttributeChangedSignal("Owned"):Connect(draw)
player:GetAttributeChangedSignal("Credits"):Connect(draw)

return BundleRoom
