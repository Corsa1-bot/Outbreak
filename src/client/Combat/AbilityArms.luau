-- Bare hands for the ground slam and the scream (user 2026-12-01: "have gun removed from hand when ground slamming so
-- its only hand models animating", same for the scream). Two arms in the viewmodel's own look (the sleeve colour off
-- Viewmodel's LeftSleeve, the olive leather glove), each a straight sleeve from a shoulder off the screen to a closed
-- fist (knuckle ridge, thumb, glove cuff), like the reload arms. Combat/Ability puts the gun away (off the bottom of
-- the screen) and calls AbilityArms.pose(weight, left, right) every frame with camera-space fist CFrames (-Z = the
-- way the knuckles face); weight 0 hides them.
local Viewmodel = require(script.Parent.Viewmodel)

local AbilityArms = {}

local GLOVE = Color3.fromRGB(104, 97, 80)
local KNUCKLE = Color3.fromRGB(84, 78, 64)
local SHOULDER = { L = Vector3.new(-0.78, -1.05, 0.55), R = Vector3.new(0.78, -1.05, 0.55) }

local sleeveColor, sleeveMaterial, width = Color3.fromRGB(70, 74, 62), Enum.Material.Fabric, 0.17
do
	local s = Viewmodel.arms:FindFirstChild("LeftSleeve", true) or Viewmodel.arms:FindFirstChild("RightSleeve", true)
	if s and s:IsA("BasePart") then
		sleeveColor, sleeveMaterial, width = s.Color, s.Material, math.max(s.Size.X, s.Size.Y)
	end
end

local model = Instance.new("Model")
model.Name = "AbilityArms"

local function block(name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local b = Instance.new("Part")
	b.Name, b.Size, b.Color, b.Material = name, size, color, material
	b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
	b.Parent = model
	return b
end

local FIST = Vector3.new(0.21, 0.19, 0.22)
local arms = {}
for _, side in { "L", "R" } do
	arms[side] = {
		sleeve = block(side .. "Sleeve", Vector3.new(width, width, 1), sleeveColor, sleeveMaterial),
		cuff = block(side .. "Cuff", Vector3.new(width * 1.12, width * 1.12, 0.09), GLOVE, Enum.Material.Leather),
		fist = block(side .. "Fist", FIST, GLOVE, Enum.Material.Leather),
		knuckle = block(side .. "Knuckle", Vector3.new(0.2, 0.06, 0.05), KNUCKLE, Enum.Material.Leather),
		thumb = block(side .. "Thumb", Vector3.new(0.06, 0.07, 0.13), GLOVE, Enum.Material.Leather),
		sign = side == "L" and -1 or 1,
	}
end

local shown = false
local function show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	model.Parent = on and workspace.CurrentCamera or nil
end

-- weight 0..1 slides the arms in from below the screen; left / right: camera-space fist CFrames
function AbilityArms.pose(weight: number, left: CFrame, right: CFrame)
	if weight <= 0.001 then
		show(false)
		return
	end
	show(true)
	local cam = workspace.CurrentCamera.CFrame
	local hide = CFrame.new(0, -1.4 * (1 - weight), 0.25 * (1 - weight))
	for side, fistCF in { L = left, R = right } do
		local a = arms[side]
		local f = hide * fistCF
		local s = SHOULDER[side]
		local wrist = f * CFrame.new(0, 0, FIST.Z * 0.5 + 0.02)
		local along = wrist.Position - s
		local len = along.Magnitude
		local dir = len > 1e-3 and along / len or Vector3.new(0, 0, -1)
		local up = math.abs(dir.Y) > 0.95 and Vector3.new(0, 0, -1) or Vector3.yAxis
		local armCF = CFrame.lookAt(s + along * 0.5, wrist.Position, up)
		a.sleeve.Size = Vector3.new(width, width, len)
		a.sleeve.CFrame = cam * armCF
		a.cuff.CFrame = cam * CFrame.lookAt(wrist.Position - dir * 0.04, wrist.Position + dir, up)
		a.fist.CFrame = cam * f
		a.knuckle.CFrame = cam * f * CFrame.new(0, FIST.Y * 0.3, -FIST.Z * 0.5 - 0.015)
		a.thumb.CFrame = cam * f * CFrame.new(-a.sign * (FIST.X * 0.5 + 0.02), -0.02, -0.02)
	end
end

-- a fist at camera-space `pos`, knuckles pointing on along the arm from its shoulder, turned `roll` (rad) about it,
-- the knuckles tipped `pitch` (rad, + = down) off the arm line
function AbilityArms.fist(side: string, pos: Vector3, roll: number?, pitch: number?): CFrame
	local s = SHOULDER[side]
	local dir = pos - s
	dir = dir.Magnitude > 1e-3 and dir.Unit or Vector3.new(0, 0, -1)
	local up = math.abs(dir.Y) > 0.95 and Vector3.new(0, 0, -1) or Vector3.yAxis
	return CFrame.lookAt(pos, pos + dir, up) * CFrame.Angles(-(pitch or 0), 0, roll or 0)
end

function AbilityArms.hide()
	show(false)
end

return AbilityArms
