-- Hurt direction: a short red arc around the crosshair pointing at whatever hit you, plus a muted body thump
-- (user 2026-12-11: "a hit sound when being hit by a zombie and a hit marker on players screen where its from",
-- thump C = PSE Soccer Ball Tackle, no groan). The arc keeps pointing at the hit's origin while you turn, then fades.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local player = Players.LocalPlayer
local LIFE = 1.3 -- seconds an arc stays (fades over the last half)
local RADIUS = 120 -- px from the screen centre
local SEGMENTS = { -14, -7, 0, 7, 14 } -- degrees: five short bars read as one arc
local MAX = 4 -- arcs at once; the oldest is reused

local gui = new("ScreenGui", {
	Name = "HurtArrow",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local arcs = {} -- { holder, bars, from, born }

local function make()
	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	local bars = {}
	for i, deg in SEGMENTS do
		local pivot = new("Frame", { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Rotation = deg, Parent = holder })
		local bar = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(0, -RADIUS),
			Size = UDim2.fromOffset(20, i == 3 and 8 or 6),
			BackgroundColor3 = Theme.Headshot, -- the bright red: Alert read too dark over night maps
			BorderSizePixel = 0,
			Parent = pivot,
		})
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
		new("UIStroke", { Color = Theme.Ink, Thickness = 1, Transparency = 0.5, Parent = bar })
		bars[i] = bar
	end
	return { holder = holder, bars = bars, born = 0 }
end

for i = 1, MAX do
	arcs[i] = make()
end

local function angleTo(from: Vector3): number
	local rel = workspace.CurrentCamera.CFrame:PointToObjectSpace(from)
	return math.deg(math.atan2(rel.X, -rel.Z)) -- 0 = straight ahead (top of the ring), clockwise
end

Net.on("PlayerHurt", function(info)
	if player:GetAttribute("InMenu") then
		return
	end
	Sfx.play("PlayerHit")
	local from = type(info) == "table" and typeof(info.from) == "Vector3" and info.from
	if not from then
		return
	end
	local oldest = arcs[1]
	for _, a in arcs do
		if a.born < oldest.born then
			oldest = a
		end
	end
	oldest.from = from
	oldest.born = os.clock()
	oldest.holder.Visible = true
end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, a in arcs do
		if a.holder.Visible then
			local age = now - a.born
			if age >= LIFE then
				a.holder.Visible = false
			else
				a.holder.Rotation = angleTo(a.from)
				local fade = math.clamp((age - LIFE * 0.5) / (LIFE * 0.5), 0, 1)
				for i, bar in a.bars do
					bar.BackgroundTransparency = fade + (i == 3 and 0 or 0.15)
				end
			end
		end
	end
end)

return {}
