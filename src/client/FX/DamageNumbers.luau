-- Damage fly-offs at the hit point (user 2026-12-03: "show a clean damage fly off on screen small in our font, hs colour
-- is red, body is white with outline"): the SERVER's HitConfirm says how much (info.damage) and whether it was a head
-- hit (info.head). Small Theme.Font numbers pop, float up with a little drift and fade in ~0.6 s; headshots red and a
-- bit bigger, body hits white, both with a dark stroke. Drawn on the HUD ScreenGui at the hit point's screen position
-- (AlwaysOnTop BillboardGuis rendered nothing in Studio, vault/studio-mcp.md). Pooled labels, round-robin (POOL caps how
-- many show at once); hits on the same zombie in the same moment (shotgun pellets) add up into one number per head/body.
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local gui = require(script.Parent.Parent.UI.Hud)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)

local POOL = 14
local LIFE = 0.6
local POP = 0.09 -- s of the pop-in
local MERGE = 0.06 -- s: pellets of one shot land together
local RISE = 46 -- px (at 1080p) the number floats up over its life

local layer = new("Frame", {
	Name = "DamageNumbers",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 0,
	Parent = gui,
})

local pool, cursor, live = {}, 1, 0
for i = 1, POOL do
	local label = new("TextLabel", {
		Name = "Dmg" .. i,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(90, 30),
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		TextSize = 18,
		TextColor3 = Theme.Text,
		Visible = false,
		Parent = layer,
	})
	local stroke = new("UIStroke", { Color = Theme.Ink, Thickness = 2, Parent = label })
	pool[i] = { label = label, stroke = stroke, use = 0, born = 0, pos = Vector3.zero, dx = 0, drift = 0, size = 18, active = false }
end

local recent = {} -- [zombie] = { [head] = entry }
local conn: RBXScriptConnection? = nil

local function step()
	local cam = workspace.CurrentCamera
	local s = math.max(cam.ViewportSize.Y / 1080, 0.5)
	local now = os.clock()
	for _, p in pool do
		if p.active then
			local t = (now - p.born) / LIFE
			if t >= 1 then
				p.active = false
				p.label.Visible = false
				live -= 1
			else
				local at, onScreen = cam:WorldToViewportPoint(p.pos)
				if not onScreen or at.Z <= 0 then
					p.label.Visible = false
				else
					local ease = 1 - (1 - t) * (1 - t) -- quad out
					local pop = math.clamp((now - p.born) / POP, 0, 1)
					local scale = p.pop + (1 - p.pop) * (1 - (1 - pop) ^ 3)
					p.label.Visible = true
					p.label.Position = UDim2.fromOffset(at.X + (p.dx + p.drift * ease) * s, at.Y - (8 + RISE * ease) * s)
					p.label.TextSize = p.size * s * scale
					local fade = math.clamp((t - 0.55) / 0.45, 0, 1)
					p.label.TextTransparency = fade
					p.stroke.Transparency = 0.1 + 0.9 * fade
				end
			end
		end
	end
	if live <= 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function show(zombie, pos: Vector3, amount: number, head: boolean)
	local now = os.clock()
	local byZ = zombie and recent[zombie]
	local last = byZ and byZ[head]
	if last and now - last.at < MERGE and last.p.use == last.use and last.p.active then
		last.amount += amount
		last.at = now
		last.p.label.Text = tostring(math.floor(last.amount + 0.5))
		return
	end
	local p = pool[cursor]
	cursor = cursor % POOL + 1
	if not p.active then
		live += 1
	end
	p.use += 1
	p.active, p.born, p.pos = true, now, pos
	-- start beside the hit (the kill's "+points" rises from its centre), drift up and a little sideways
	p.dx = (18 + math.random() * 22) * (if math.random() < 0.5 then -1 else 1)
	p.drift = (math.random() - 0.5) * 24
	p.size = if head then 27 else 22 -- px at 1080p (18 / 22 read too small in the first capture)
	p.pop = if head then 1.7 else 1.4
	p.label.Text = tostring(math.floor(amount + 0.5))
	p.label.TextColor3 = if head then Theme.Headshot else Theme.Text
	p.label.ZIndex = if head then 2 else 1
	if not conn then
		conn = RunService.RenderStepped:Connect(step)
	end
	step()
	if zombie then
		byZ = byZ or {}
		recent[zombie] = byZ
		local entry = { p = p, use = p.use, at = now, amount = amount }
		byZ[head] = entry
		task.delay(MERGE + 0.05, function()
			local cur = recent[zombie]
			if cur and cur[head] == entry then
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
