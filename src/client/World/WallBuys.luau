-- Wall-buy chalk: each Level1.WallBuys board gets a chalk drawing of its gun (side view, barrel left,
-- traced from the weapon model's parts), the gun name and price. Buying plays the till.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Models = require(script.Parent.Parent.Combat.Models)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local WallBuys = {}

local PPS = 110 -- SurfaceGui pixels per stud
local CHALK = Color3.fromRGB(232, 228, 214)
local FONT = Font.fromEnum(Enum.Font.PermanentMarker)
local rng = Random.new(7)

-- One chalk rectangle per part: its side-on (z, y) footprint, rotated with the part.
local function strokes(model)
	local list = {}
	local grip = model:FindFirstChild("Grip", true)
	local origin = grip and grip.WorldCFrame or model:GetPivot()
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf = origin:ToObjectSpace(p.CFrame)
			-- of the part's three axes, drop the one pointing most out of the side plane
			local axes = { { cf.RightVector, p.Size.X }, { cf.UpVector, p.Size.Y }, { cf.LookVector, p.Size.Z } }
			table.sort(axes, function(a, b)
				return math.abs(a[1].X) < math.abs(b[1].X)
			end)
			local a, b = axes[1], axes[2]
			local u = Vector2.new(a[1].Z, a[1].Y)
			local w, h = a[2] * u.Magnitude, b[2] * Vector2.new(b[1].Z, b[1].Y).Magnitude
			if math.max(w, h) > 0.03 then
				table.insert(list, { pos = Vector2.new(cf.Z, cf.Y), w = w, h = h, rot = -math.deg(math.atan2(u.Y, u.X)) })
			end
		end
	end
	return list
end

local function draw(board)
	local name = board:GetAttribute("Weapon")
	local cfg = Weapons[name]
	if not cfg or board:FindFirstChild("Chalk") then
		return
	end
	local model = Models.weapon(name)
	local parts = strokes(model)
	model:Destroy()

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Chalk"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPS
	gui.LightInfluence = 0.85
	gui.MaxDistance = 90
	gui.Parent = board
	local width, height = board.Size.X * PPS, board.Size.Y * PPS

	-- fit the drawing in the top 70% of the board
	local lo, hi = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for _, s in parts do
		local r = math.max(s.w, s.h) / 2
		lo = lo:Min(s.pos - Vector2.one * r)
		hi = hi:Max(s.pos + Vector2.one * r)
	end
	local span = hi - lo
	local scale = math.min(width * 0.86 / span.X, height * 0.62 / span.Y)
	local centre = (lo + hi) / 2
	local art = Instance.new("Frame")
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.Parent = gui
	for _, s in parts do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(width / 2 + (s.pos.X - centre.X) * scale, height * 0.36 - (s.pos.Y - centre.Y) * scale)
		f.Size = UDim2.fromOffset(math.max(s.w * scale, 2), math.max(s.h * scale, 2))
		f.Rotation = s.rot + rng:NextNumber(-1.2, 1.2)
		f.BackgroundColor3 = CHALK
		f.BackgroundTransparency = rng:NextNumber(0.86, 0.93)
		f.BorderSizePixel = 0
		local stroke = Instance.new("UIStroke")
		stroke.Color = CHALK
		stroke.Thickness = rng:NextNumber(1.4, 2.4)
		stroke.Transparency = rng:NextNumber(0.2, 0.45)
		stroke.Parent = f
		f.Parent = art
	end

	local function text(t, y, size, transparency)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.fromOffset(width / 2, y)
		l.Size = UDim2.fromOffset(width, size)
		l.FontFace = FONT
		l.Text = t
		l.TextSize = size
		l.TextColor3 = CHALK
		l.TextTransparency = transparency
		l.Rotation = rng:NextNumber(-2, 2)
		l.Parent = gui
	end
	text(cfg.Name:upper(), height * 0.7, 40, 0.12)
	text(tostring(cfg.Cost), height * 0.7 + 38, 30, 0.3)
end

function WallBuys.start()
	task.spawn(function()
		local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
		local folder = level:WaitForChild("WallBuys", 60)
		if not folder then
			return
		end
		for _, b in folder:GetChildren() do
			draw(b)
		end
		folder.ChildAdded:Connect(draw)
	end)
	Net.on("WallBuy", function()
		Sfx.play("BuyGun")
	end)
end

return WallBuys
