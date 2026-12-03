-- World "+20" pop-ups that rise and fade: plank repairs (RepairPoints) and kills (HitConfirm).
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)

local POOL_SIZE = 10
local RISE = 1.6
local LIFE = 0.9

local pool, cursor = {}, 1
for i = 1, POOL_SIZE do
	local att = Instance.new("Attachment")
	att.Name = "Popup" .. i
	att.Parent = Fx.host
	local board = new("BillboardGui", {
		Size = UDim2.fromOffset(120, 44),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
		Adornee = att,
		Parent = att,
	})
	local label = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		TextSize = 30,
		TextColor3 = Theme.Khaki,
		TextStrokeColor3 = Theme.Ink,
		TextStrokeTransparency = 0.4,
		Parent = board,
	})
	pool[i] = { att = att, board = board, label = label }
end

local function show(pos, points, color)
	if typeof(pos) ~= "Vector3" or type(points) ~= "number" or points <= 0 then
		return
	end
	local p = pool[cursor]
	cursor = cursor % POOL_SIZE + 1
	-- pixel-sized billboards: scale with the screen so phones aren't covered
	local s = math.max(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.5)
	p.board.Size = UDim2.fromOffset(120 * s, 44 * s)
	p.label.TextSize = 30 * s
	p.label.Text = "+" .. points
	p.label.TextColor3 = color or Theme.Khaki
	p.label.TextTransparency = 0
	p.label.TextStrokeTransparency = 0.4
	p.att.WorldPosition = pos + Vector3.new((math.random() - 0.5) * 0.6, 0.4, (math.random() - 0.5) * 0.6)
	p.board.Enabled = true
	p.use = (p.use or 0) + 1
	local use = p.use
	task.delay(LIFE + 0.05, function()
		if p.use == use then
			p.board.Enabled = false
		end
	end)
	local info = TweenInfo.new(LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p.att, info, { WorldPosition = p.att.WorldPosition + Vector3.new(0, RISE, 0) }):Play()
	TweenService:Create(p.label, TweenInfo.new(LIFE * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, LIFE * 0.5), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
end

Net.on("RepairPoints", function(info)
	if type(info) == "table" and Settings.get("Popups") then
		show(info.pos, info.points)
	end
end)

Net.on("HitConfirm", function(info)
	if type(info) == "table" and info.kind ~= "hit" and Settings.get("Popups") then
		show(info.pos, info.points, if info.head == true then Theme.Headshot else Theme.Text) -- headshot kills (server's call) in the headshot red
	end
end)

return show
