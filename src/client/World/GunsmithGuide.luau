-- Sends players to the gunsmith bench (user 2026-12-08: "a player isnt prompted enough to go to the workbench"):
--   1. the bench's zone opening mid-match drops the top-middle news panel (UI/VaultBanner) for everyone:
--      "GUNSMITH UNLOCKED" / "FIT SIGHTS, MAGS AND GRIPS IN THE GARAGE".
--   2. a khaki chevron + "GUNSMITH" + the distance over the bench, held at the screen edge (pointing at it) when it's
--      off-screen, until you open the bench once (UI/Gunsmith Bench.open) or two rounds after the zone opened. Shown only
--      within 15 m of the bench (user 2026-12-11), hidden within 9 studs (the prompt takes over), while downed, in a menu
--      or under a scripted camera.
-- The map's graffiti trail (tools/map/landmarks.luau) does the rest on foot.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local VaultBanner = require(script.Parent.Parent.UI.VaultBanner)
local Bench = require(script.Parent.Parent.UI.Gunsmith)

local GunsmithGuide = {}

local player = Players.LocalPlayer
local NEAR = 9 -- studs: the prompt's own range takes over
local ROUNDS = 2 -- the marker gives up this many rounds after the zone opened
local STUD_M = 0.28
local FAR_M = 15 -- metres (the label's unit): further away the marker hides, back in range it shows again

local spot: BasePart? = nil -- the bench's PromptSpot
local zone: Instance? = nil -- the Structure zone model whose Bounds hold the bench (attr Open)
local used = false -- opened the bench this session
local openedRound: number? = nil

-- screen-space, tracked by hand: AlwaysOnTop billboards can draw nothing (vault/studio-mcp.md, World/LastZombie)
local gui = new("ScreenGui", {
	Name = "GunsmithGuide",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 1,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(160, 70), BackgroundTransparency = 1, Parent = gui })
local scale = new("UIScale", { Parent = holder })
local label = new("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 22),
	Text = "GUNSMITH",
	TextSize = 20,
	FontFace = Theme.Font,
	TextColor3 = Theme.Khaki,
	Parent = holder,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
local dist = new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 21),
	Size = UDim2.new(1, 0, 0, 18),
	Text = "",
	TextSize = 16,
	FontFace = Theme.Body,
	TextColor3 = Color3.new(1, 1, 1),
	Parent = holder,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
-- the chevron (two bars meeting at the bottom, as World/LastZombie); turned to point at the bench when at the edge
local chev = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(34, 22),
	BackgroundTransparency = 1,
	Parent = holder,
})
for _, side in { -1, 1 } do
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, side * 6.4, 0.5, 0),
		Size = UDim2.fromOffset(22, 5),
		Rotation = side * -45,
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		Parent = chev,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end

local function inside(p: Vector3, b: BasePart): boolean
	local l = b.CFrame:PointToObjectSpace(p)
	local h = b.Size / 2
	return math.abs(l.X) <= h.X and math.abs(l.Y) <= h.Y and math.abs(l.Z) <= h.Z
end

local function round(): number
	return workspace:GetAttribute("Round") or 0
end

local function isOpen(): boolean
	return zone ~= nil and zone:GetAttribute("Open") == true
end

local function hook(z: Instance)
	z:GetAttributeChangedSignal("Open"):Connect(function()
		if z:GetAttribute("Open") == true then
			openedRound = round()
			if not used then
				task.delay(1.2, function() -- after the door's own sound
					VaultBanner.show({
						caption = "GARAGE OPEN",
						headline = "GUNSMITH UNLOCKED",
						byline = "FIT SIGHTS, MAGS AND GRIPS IN THE GARAGE",
						color = Theme.Khaki,
						sounds = { "LockUnlock" },
					})
				end)
			end
		else
			openedRound = nil -- the map reset for a new match
		end
	end)
end

local function find(): boolean
	local map = workspace:FindFirstChild("Map")
	if not map then
		return false
	end
	for _, d in map:GetDescendants() do
		if d.Name == "PromptSpot" and d:IsA("BasePart") and d.Parent and d.Parent.Name == "Gunsmith" then
			spot = d
			break
		end
	end
	if not spot then
		return false
	end
	local level = spot:FindFirstAncestor("Level1") or map
	local structure = level:FindFirstChild("Structure")
	-- zone boxes overlap (Last Stop's Forecourt box takes in the Garage's bench corner): the smallest box holding it
	local best = math.huge
	for _, m in structure and structure:GetChildren() or {} do
		local b = m:GetAttribute("Zone") and m:FindFirstChild("Bounds", true)
		if b and b:IsA("BasePart") and inside(spot.Position, b) and b.Size.X * b.Size.Y * b.Size.Z < best then
			zone, best = m, b.Size.X * b.Size.Y * b.Size.Z
		end
	end
	if zone then
		hook(zone)
		if isOpen() then
			openedRound = round() -- joined with the zone already open
		end
	end
	return zone ~= nil
end

local function top(): Vector3
	return (spot :: BasePart).Position + Vector3.new(0, 4.5, 0)
end

local function wanted(): boolean
	if used or not spot or not spot.Parent or not isOpen() then
		return false
	end
	if openedRound and round() >= openedRound + ROUNDS then
		return false
	end
	if player:GetAttribute("InMenu") or player:GetAttribute("CamOverride") or player:GetAttribute("Downed") then
		return false
	end
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (h and root and h.Health > 0) then
		return false
	end
	local d = (root.Position - spot.Position).Magnitude
	return d > NEAR and (root.Position - top()).Magnitude * STUD_M <= FAR_M
end

function GunsmithGuide.start()
	task.spawn(function()
		for _ = 1, 30 do -- the map can load after the client (a map without a bench stops looking after a minute)
			if find() then
				return
			end
			task.wait(2)
		end
	end)
	RunService:BindToRenderStep("GunsmithGuide", Enum.RenderPriority.Camera.Value + 5, function()
		if Bench.open then
			used = true
		end
		if not wanted() then
			gui.Enabled = false
			return
		end
		gui.Enabled = true
		local cam = workspace.CurrentCamera
		local vp = cam.ViewportSize
		local s = math.max(0.6, vp.Y / 1080)
		scale.Scale = s
		local top = top()
		local root = (player.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
		dist.Text = ("%dm"):format(math.floor((root.Position - top).Magnitude * STUD_M + 0.5))
		local p, onScreen = cam:WorldToViewportPoint(top)
		local x, y = p.X, p.Y
		if onScreen and p.Z > 0 then
			chev.Rotation = 0
			holder.Position = UDim2.fromOffset(x, y + math.sin(os.clock() * 4) * 4) -- slow bob
			return
		end
		-- off-screen: pin to the edge on the line from the centre, the chevron pointing out at it
		if p.Z < 0 then
			x, y = vp.X - x, vp.Y - y
		end
		-- the band it may sit in keeps clear of the HUD corners (round counter top-left, points / gun bottom)
		local topY, botY = vp.Y * 0.3, vp.Y * 0.7
		local cx, cy = vp.X / 2, (topY + botY) / 2
		local dx, dy = x - cx, y - cy
		if math.abs(dx) < 1e-3 and math.abs(dy) < 1e-3 then
			dy = 1
		end
		local hx, hy = cx - 90 * s, (botY - topY) / 2
		local k = math.min(hx / math.max(math.abs(dx), 1e-3), hy / math.max(math.abs(dy), 1e-3))
		chev.Rotation = math.deg(math.atan2(dy, dx)) - 90
		-- the whole marker (anchored at its bottom, 70 tall) stays in the band, not just the point it pins to
		holder.Position = UDim2.fromOffset(cx + dx * k, math.clamp(cy + dy * k + 35 * s, topY + 70 * s, botY))
	end)
end

return GunsmithGuide
