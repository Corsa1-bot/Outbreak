-- World/Backdrop: a painted misty forest (tools/fx/make_backdrop.py) on a ring past the last real trees, so looking out
-- of the map reads as more forest instead of empty sky. The Atmosphere fades it like everything else.
local Fx = require(script.Parent.Parent.FX.Fx)

local IMAGES = { "rbxassetid://114387198456713", "rbxassetid://122346223258260" } -- left / right halves of one seamless strip
local CENTER = Vector3.new(47, 0, 20)
local RADIUS = Vector3.new(350, 0, 225) -- just outside the pine cards (x -278..370, z -130..168)
local PANELS = 14 -- even: the two halves alternate
local BOTTOM = -10

local Backdrop = {}

local function at(i)
	local a = i / PANELS * 2 * math.pi
	return CENTER + Vector3.new(math.cos(a) * RADIUS.X, 0, math.sin(a) * RADIUS.Z)
end

function Backdrop.start()
	for i = 0, PANELS - 1 do
		local p, q = at(i), at(i + 1)
		local width = (q - p).Magnitude + 0.5 -- overlaps its neighbour by a hair: no slit at the joints
		local height = width / 2
		local mid = (p + q) / 2 + Vector3.new(0, BOTTOM + height / 2, 0)
		local part = Instance.new("Part")
		part.Name = "ForestBackdrop"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		part.Size = Vector3.new(width, height, 0.2)
		-- along the chord, front face toward the map
		local right = (p - q).Unit
		part.CFrame = CFrame.fromMatrix(mid, right, Vector3.yAxis)
		if part.CFrame.LookVector:Dot(CENTER - mid) < 0 then
			part.CFrame *= CFrame.Angles(0, math.pi, 0)
		end
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(1024, 512)
		gui.LightInfluence = 0
		gui.MaxDistance = 2000
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.Image = IMAGES[i % 2 + 1]
		img.Parent = gui
		gui.Parent = part
		part.Parent = Fx.folder
	end
end

return Backdrop
