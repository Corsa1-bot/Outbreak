-- Last zombie of a round: a red outline seen through walls and a small arrow above its head pointing down, so nobody
-- hunts the map for it. The boss has its own bar and is left alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Fx = require(script.Parent.Parent.FX.Fx)

local player = Players.LocalPlayer
local target, head, highlight
local madeAt = 0
local REMAKE = 1.5 -- a highlight can be dropped when its zombie loses parts (helmet, limbs) or streams in late: made again

-- screen-space, tracked by hand: AlwaysOnTop billboards can draw nothing (vault/studio-mcp.md)
local gui = new("ScreenGui", { Name = "LastZombieArrow", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1, Enabled = false, Parent = player.PlayerGui })
local arrow = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(34, 22), BackgroundTransparency = 1, Parent = gui })
local scale = new("UIScale", { Parent = arrow })
-- two bars meeting at the bottom, ink outline
for _, side in { -1, 1 } do
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, side * 6.4, 0.5, 0),
		Size = UDim2.fromOffset(22, 5),
		Rotation = side * -45,
		BackgroundColor3 = Theme.Alert,
		BorderSizePixel = 0,
		Parent = arrow,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end

local function clear()
	if highlight then
		highlight:Destroy()
	end
	target, head, highlight = nil, nil, nil
	gui.Enabled = false
end

local function mark(zombie)
	head = zombie:FindFirstChild("Head") or zombie:FindFirstChild("HumanoidRootPart")
	if not head then
		return
	end
	target = zombie
	highlight = new("Highlight", {
		Name = "LastZombie",
		Adornee = zombie,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		FillColor = Theme.Red,
		FillTransparency = 0.8,
		OutlineColor = Theme.Alert,
		OutlineTransparency = 0.1,
		-- Fx.highlights (a Folder of Highlights only, in workspace): parented to workspace itself, the moment its zombie
		-- went away (Adornee nil) it outlined the WHOLE map through every wall, a giant pale "bone structure" of the
		-- building after round 10 (user 2026-12-13). Under PlayerGui it was sometimes not drawn.
		Parent = Fx.highlights,
	})
	madeAt = os.clock()
end

local function find()
	if workspace:GetAttribute("ZombiesLeft") ~= 1 then
		return nil
	end
	local folder = workspace:FindFirstChild("Zombies")
	local found
	for _, z in folder and folder:GetChildren() or {} do
		local hum = z:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not z:GetAttribute("Boss") then
			if z == target then
				return z
			end
			found = found or z
		end
	end
	return found
end

local acc = 0
RunService:BindToRenderStep("LastZombie", Enum.RenderPriority.Camera.Value + 5, function(dt)
	if head and head.Parent then
		local cam = workspace.CurrentCamera
		local at, onScreen = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 1.6, 0))
		gui.Enabled = onScreen
		scale.Scale = math.max(0.6, cam.ViewportSize.Y / 1080)
		arrow.Position = UDim2.fromOffset(at.X, at.Y - 4 + math.sin(os.clock() * 4) * 4) -- slow bob
	end
	if highlight and not (highlight.Adornee and highlight.Adornee.Parent) then
		clear() -- its zombie is gone: off this frame, never a Highlight with no Adornee
	end
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	local z = find()
	if z ~= target or (target and not (head and head.Parent and highlight and highlight.Parent) or os.clock() - madeAt > REMAKE) then
		local old = highlight
		highlight = nil
		if z then
			mark(z)
		end
		if not z or not highlight then
			clear()
		end
		if old then
			old:Destroy()
		end
	end
end)

return true
