-- HUD fly-offs at a world point: damage numbers and the "+points" pop-ups share one pool of labels on the HUD
-- ScreenGui, projected from the world point every frame (AlwaysOnTop BillboardGuis rendered nothing in Studio,
-- vault/studio-mcp.md). Each one pops in, floats up with a little drift and fades; STYLE sets size, colour, outline,
-- life and where it starts. Pooled, round-robin (POOL caps how many show at once; no per-hit Instances, #488).
-- Damage (user 2026-12-03: "a clean damage fly off on screen small in our font, hs colour is red, body is white with
-- outline"): the SERVER's HitConfirm says how much (info.damage) and whether it was a head hit (info.head); hits on the
-- same zombie in the same moment (shotgun pellets) add up into one number per head/body.
-- Points (FX/PointsPopup, user 2026-12-03: "slightly larger than the damage text size, thicker outline and in gold"):
-- a step above the head number, centred higher up so it clears the damage numbers, lives longer.
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local gui = require(script.Parent.Parent.UI.Hud)
local HitPredict = require(script.Parent.Parent.Combat.HitPredict)
local Settings = require(script.Parent.Parent.Settings)

local DamageNumbers = {}

local POOL = 18
local POP = 0.09 -- s of the pop-in
local MERGE = 0.06 -- s: pellets of one shot land together

-- px at 1080p (scaled by screen height): size, pop = start scale, stroke = outline px, life = s, rise = px floated up,
-- dy = px above the point it starts, side = random sideways start {min, max} either way, drift = px of sideways wander
local STYLE = {
	body = { size = 22, pop = 1.4, stroke = 2, life = 0.6, rise = 46, dy = 8, side = { 18, 40 }, drift = 24, color = Theme.Text, z = 1 },
	head = { size = 27, pop = 1.7, stroke = 2, life = 0.6, rise = 46, dy = 8, side = { 18, 40 }, drift = 24, color = Theme.Headshot, z = 2 },
	points = { size = 31, pop = 1.5, stroke = 2.5, life = 0.9, rise = 52, dy = 54, side = { 0, 8 }, drift = 10, color = Theme.Gold, z = 3 },
}
DamageNumbers.STYLE = STYLE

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
		Name = "Fly" .. i,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(120, 40),
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		TextSize = 18,
		TextColor3 = Theme.Text,
		Visible = false,
		Parent = layer,
	})
	local stroke = new("UIStroke", { Color = Theme.Ink, Thickness = 2, Parent = label })
	pool[i] = { label = label, stroke = stroke, use = 0, born = 0, pos = Vector3.zero, dx = 0, drift = 0, style = STYLE.body, active = false }
end

local recent = {} -- [zombie] = { [head] = entry }
local conn: RBXScriptConnection? = nil

local function step()
	local cam = workspace.CurrentCamera
	local s = math.max(cam.ViewportSize.Y / 1080, 0.5)
	local now = os.clock()
	for _, p in pool do
		if p.active then
			local st = p.style
			local t = (now - p.born) / st.life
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
					local scale = st.pop + (1 - st.pop) * (1 - (1 - pop) ^ 3)
					p.label.Visible = true
					p.label.Position = UDim2.fromOffset(at.X + (p.dx + p.drift * ease) * s, at.Y - (st.dy + st.rise * ease) * s)
					p.label.TextSize = st.size * s * scale
					local fade = math.clamp((t - 0.55) / 0.45, 0, 1)
					p.label.TextTransparency = fade
					p.stroke.Transparency = 0.05 + 0.95 * fade
				end
			end
		end
	end
	if live <= 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end

-- One fly-off: text at the world point pos in a STYLE; returns its pool entry and use stamp.
function DamageNumbers.fly(pos: Vector3, text: string, style)
	local p = pool[cursor]
	cursor = cursor % POOL + 1
	if not p.active then
		live += 1
	end
	p.use += 1
	p.active, p.born, p.pos, p.style = true, os.clock(), pos, style
	local side = style.side
	p.dx = (side[1] + math.random() * (side[2] - side[1])) * (if math.random() < 0.5 then -1 else 1)
	p.drift = (math.random() - 0.5) * style.drift
	p.label.Text = text
	p.label.TextColor3 = style.color
	p.label.ZIndex = style.z
	p.stroke.Thickness = style.stroke
	if not conn then
		conn = RunService.RenderStepped:Connect(step)
	end
	step()
	return p, p.use
end

function DamageNumbers.show(zombie, pos: Vector3, amount: number, head: boolean)
	local now = os.clock()
	local byZ = zombie and recent[zombie]
	local last = byZ and byZ[head]
	if last and now - last.at < MERGE and last.p.use == last.use and last.p.active then
		last.amount += amount
		last.at = now
		last.p.label.Text = tostring(math.floor(last.amount + 0.5))
		return
	end
	local p, use = DamageNumbers.fly(pos, tostring(math.floor(amount + 0.5)), if head then STYLE.head else STYLE.body)
	if zombie then
		byZ = byZ or {}
		recent[zombie] = byZ
		local entry = { p = p, use = use, at = now, amount = amount }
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

-- Predicted (Combat/HitPredict): the number shows the frame you fire, from the client's own lower-bound maths; each
-- server HitConfirm for those pellets then swaps its share for the server's real damage, a refused pellet takes its
-- share back (the label hides at 0). Hits nobody predicted (area guns, melee, bosses) show the server's number.
local function retext(e)
	if e.p.use ~= e.use or not e.p.active then
		return -- gone, or the pool label went to another number meanwhile
	end
	if e.amount < 0.5 then
		e.p.active = false
		e.p.label.Visible = false
		live -= 1
		return
	end
	e.p.label.Text = tostring(math.floor(e.amount + 0.5))
end

HitPredict.shown:Connect(function(e)
	if type(e.damage) ~= "number" or e.damage < 0.5 or not Settings.get("Hitmarkers") then
		return
	end
	local p, use = DamageNumbers.fly(e.pos, tostring(math.floor(e.damage + 0.5)), if e.head then STYLE.head else STYLE.body)
	e.prediction.entry = { p = p, use = use, amount = e.damage }
end)

HitPredict.confirmed:Connect(function(info, pred)
	if typeof(info.pos) ~= "Vector3" or type(info.damage) ~= "number" then
		return
	end
	local entry = pred and pred.entry
	if entry and pred.per then
		entry.amount += info.damage - pred.per
		retext(entry)
		return
	end
	if info.damage < 0.5 or not Settings.get("Hitmarkers") then
		return
	end
	local zombie = if typeof(info.zombie) == "Instance" then info.zombie else nil
	DamageNumbers.show(zombie, info.pos, info.damage, info.head == true)
end)

HitPredict.rejected:Connect(function(pred)
	local entry = pred.entry
	if entry and pred.per then
		entry.amount -= pred.per
		retext(entry)
	end
end)

return DamageNumbers
