-- Damage fly-offs at the hit point (user 2026-12-03: "show a clean damage fly off on screen small in our font, hs colour
-- is red, body is white with outline"): the SERVER's HitConfirm says how much (info.damage) and whether it was a head
-- hit (info.head). Small Theme.Font numbers pop, float up with a little drift and fade in ~0.6 s; headshots red and a
-- bit bigger, body hits white, both with a dark stroke. Pooled billboards, round-robin (POOL caps how many show at
-- once); hits on the same zombie in the same moment (shotgun pellets) add up into one number per head/body.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)

local POOL = 14
local LIFE = 0.6
local MERGE = 0.06 -- s: pellets of one shot land together
local W, H = 140, 60 -- board px (at 1080p)

local pool, cursor = {}, 1
for i = 1, POOL do
	local att = Instance.new("Attachment")
	att.Name = "Dmg" .. i
	att.Parent = Fx.host
	local board = new("BillboardGui", {
		Size = UDim2.fromOffset(W, H),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
		Adornee = att,
		Parent = att,
	})
	local label = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		TextSize = 18,
		TextColor3 = Theme.Text,
		Parent = board,
	})
	local stroke = new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Parent = label })
	local scale = new("UIScale", { Parent = label })
	pool[i] = { att = att, board = board, label = label, stroke = stroke, scale = scale, use = 0 }
end

local recent = {} -- [zombie] = { [head] = { p, use, at, amount } }

local function play(p, head: boolean)
	p.use += 1
	local use = p.use
	local s = math.max(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.5)
	p.board.Size = UDim2.fromOffset(W * s, H * s)
	p.label.TextSize = (if head then 22 else 18) * s
	p.label.TextTransparency = 0
	p.stroke.Transparency = 0.1
	p.scale.Scale = if head then 1.7 else 1.4
	TweenService:Create(p.scale, TweenInfo.new(0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- start beside the hit (the kill's "+points" rises from its centre), drift up and a little sideways
	local x0 = 0.5 + (0.12 + math.random() * 0.1) * (if math.random() < 0.5 then -1 else 1)
	p.label.Position = UDim2.fromScale(x0, 0.6)
	TweenService:Create(p.label, TweenInfo.new(LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(x0 + (math.random() - 0.5) * 0.12, 0.05),
	}):Play()
	local fade = TweenInfo.new(LIFE * 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, LIFE * 0.55)
	TweenService:Create(p.label, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(p.stroke, fade, { Transparency = 1 }):Play()
	p.board.Enabled = true
	task.delay(LIFE + 0.05, function()
		if p.use == use then
			p.board.Enabled = false
		end
	end)
	return use
end

local function show(zombie, pos: Vector3, amount: number, head: boolean)
	local now = os.clock()
	local byZ = zombie and recent[zombie]
	local last = byZ and byZ[head]
	if last and now - last.at < MERGE and last.p.use == last.use then
		last.amount += amount
		last.at = now
		last.p.label.Text = tostring(math.floor(last.amount + 0.5))
		return
	end
	local p = pool[cursor]
	cursor = cursor % POOL + 1
	p.att.WorldPosition = pos
	p.label.Text = tostring(math.floor(amount + 0.5))
	p.label.TextColor3 = if head then Theme.Headshot else Theme.Text
	local use = play(p, head)
	if zombie then
		byZ = byZ or {}
		recent[zombie] = byZ
		byZ[head] = { p = p, use = use, at = now, amount = amount }
		task.delay(MERGE + 0.05, function()
			local cur = recent[zombie]
			if cur and cur[head] and cur[head].use == use and cur[head].p == p then
				cur[head] = nil
				if next(cur) == nil then
					recent[zombie] = nil
				end
			end
		end)
	end
end

Net.on("HitConfirm", function(info)
	if type(info) ~= "table" or typeof(info.pos) ~= "Vector3" or type(info.damage) ~= "number" or info.damage < 0.5 then
		return
	end
	if not Settings.get("Hitmarkers") then
		return
	end
	local zombie = if typeof(info.zombie) == "Instance" then info.zombie else nil
	show(zombie, info.pos, info.damage, info.head == true)
end)

return show
