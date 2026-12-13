-- Map 2 HUD: the Warden's Key tracker under the round counter (server Services/WardenKey, ReplicatedStorage.WardenKey
-- attrs, so a late joiner sees the run's progress at once). Four slots in the key's order (Config/WardenKey Parts), each
-- the piece itself in a small 3D view (Shared/Modules/KeyParts), framed the same way:
--   missing = a dark silhouette; lying somewhere = the silhouette breathing amber ("LYING"); carried = full colour + the
--   carrier's name; in the jig = full colour ("IN JIG").
-- Under them, while the jig works: ASSEMBLING n% with a bar (red JAMMED while a claw stalls it, NEXT ROUND between
-- rounds); then "INCOMPLETE KEY: MISSING CORE". Only on Map 2 (state attr On).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local hud = require(script.Parent.Hud)

local KeyTracker = {}
local GLOW = KeyParts.GLOW
local SLOT, GAP = 70, 10
local WIDTH = SLOT * 4 + GAP * 3
local DARK = Color3.fromRGB(26, 26, 28)
local FOV = 30
local POSE = CFrame.Angles(0.32, -0.55, 0.12) -- a three-quarter turn so the pieces read as solid, the same for all four

local slots = {}

local function viewport(piece: string, parent: Instance): ViewportFrame
	local vp = new("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(SLOT - 6, SLOT - 6),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(150, 146, 140),
		LightColor = Color3.fromRGB(255, 236, 214),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
		Parent = parent,
	})
	local m = KeyParts.build(piece, 1)
	m:PivotTo(POSE)
	m.Parent = vp
	-- framed on the bounding sphere: every piece fills its square the same
	local _, size = m:GetBoundingBox()
	local r = size.Magnitude / 2
	local dist = r / math.sin(math.rad(FOV / 2)) * 0.92
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, dist), Vector3.zero)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

function KeyTracker.start()
	local state = ReplicatedStorage:WaitForChild("WardenKey", 30) :: Folder?
	if not state or not state:GetAttribute("On") then
		return
	end
	local round = hud:WaitForChild("Round", 10)
	local box = new("Frame", {
		Name = "KeyTracker",
		Position = if round then UDim2.fromOffset(4, 166) else UDim2.new(0.03, 0, 0.25, 0),
		Size = UDim2.fromOffset(WIDTH, 150),
		BackgroundTransparency = 1,
		Parent = round or hud,
	})
	W.text({
		Text = "THE WARDEN'S KEY", TextSize = 18, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(WIDTH, 22), Parent = box,
	})
	local count = W.text({
		Text = "0/4", TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(WIDTH, 22), Parent = box,
	})
	for i, piece in Config.Parts do
		local cell = new("Frame", {
			Position = UDim2.fromOffset((i - 1) * (SLOT + GAP), 26),
			Size = UDim2.fromOffset(SLOT, SLOT),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Parent = box,
		})
		local stroke = new("UIStroke", { Color = Theme.Dim, Thickness = 1.5, Transparency = 0.4, Parent = cell })
		local vp = viewport(piece, cell)
		local tag = W.text({
			Text = "", TextSize = 13, FontFace = Theme.Body, TextColor3 = Theme.Dim, TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset((i - 1) * (SLOT + GAP) - 4, 26 + SLOT + 2), Size = UDim2.fromOffset(SLOT + 8, 16), Parent = box,
		})
		slots[piece] = { cell = cell, stroke = stroke, vp = vp, tag = tag }
	end
	-- the jig row
	local barY = 26 + SLOT + 24
	local jigText = W.text({
		Text = "", TextSize = 15, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, barY), Size = UDim2.fromOffset(WIDTH, 18), Parent = box,
	})
	local bar = new("Frame", {
		Position = UDim2.fromOffset(0, barY + 21),
		Size = UDim2.fromOffset(WIDTH, 6),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = box,
	})
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = bar })

	local function draw()
		local n = 0
		for _, piece in Config.Parts do
			local s = slots[piece]
			local where = state:GetAttribute(piece) or ""
			local have = where == "Held" or where == "Jig"
			if have then
				n += 1
			end
			s.vp.ImageColor3 = if have then Color3.new(1, 1, 1) else DARK
			s.vp.ImageTransparency = if have then 0 else 0.15
			s.stroke.Color = if have then GLOW else Theme.Dim
			s.stroke.Transparency = if have then 0.1 else 0.45
			s.tag.Text = if where == "Held" then tostring(state:GetAttribute(piece .. "By") or ""):upper()
				elseif where == "Jig" then "IN JIG" elseif where == "World" then "LYING" else ""
			s.tag.TextColor3 = if have then Theme.Text else Theme.Dim
		end
		count.Text = ("%d/4"):format(n)
		count.TextColor3 = if n == 4 then GLOW else Theme.Dim
		local stage = state:GetAttribute("Stage")
		local p = state:GetAttribute("Progress") or 0
		local paused = state:GetAttribute("Paused") or ""
		bar.Visible = stage == "assembling"
		fill.Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)
		fill.BackgroundColor3 = if paused == "JAMMED" then Theme.Red else GLOW
		if stage == "assembling" then
			jigText.Text = if paused ~= "" then ("ASSEMBLING %d%%  ·  %s"):format(math.floor(p * 100), paused) else ("ASSEMBLING %d%%"):format(math.floor(p * 100))
			jigText.TextColor3 = if paused == "JAMMED" then Theme.Alert else Theme.Text
		elseif stage == "incomplete" then
			jigText.Text = "INCOMPLETE KEY: MISSING CORE"
			jigText.TextColor3 = GLOW
		elseif stage == "full" then
			jigText.Text = "THE KEY IS WHOLE"
			jigText.TextColor3 = GLOW
		else
			jigText.Text = ""
		end
	end
	for _, piece in Config.Parts do
		state:GetAttributeChangedSignal(piece):Connect(draw)
		state:GetAttributeChangedSignal(piece .. "By"):Connect(draw)
	end
	for _, a in { "Stage", "Progress", "Paused" } do
		state:GetAttributeChangedSignal(a):Connect(draw)
	end
	draw()
	-- a piece lying somewhere breathes amber in its slot
	RunService.Heartbeat:Connect(function()
		if not hud.Enabled then
			return
		end
		local k = 0.5 + 0.5 * math.sin(os.clock() * 3.2)
		for _, piece in Config.Parts do
			if state:GetAttribute(piece) == "World" then
				slots[piece].vp.ImageColor3 = DARK:Lerp(GLOW, 0.35 + 0.4 * k)
			end
		end
	end)
end

return KeyTracker
