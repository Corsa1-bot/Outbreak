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

local sleeveColor, sleeveMaterial, width = Color3.fromRGB(70, 74, 62), Enum.Material.Fabric, 0.2
do
	local s = Viewmodel.arms:FindFirstChild("LeftSleeve", true) or Viewmodel.arms:FindFirstChild("RightSleeve", true)
	if s and s:IsA("BasePart") then
		sleeveColor, sleeveMaterial = s.Color, s.Material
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

-- the fist: a palm block, two rows of four finger blocks round its front (knuckles over, curled fingers under) and the
-- thumb across the bottom; the sleeve tapers to a glove cuff at the wrist (a fat sleeve and a plain cube read as a log)
local FIST = Vector3.new(0.17, 0.15, 0.16)
local FINGER = Vector3.new(0.039, 0.05, 0.055)
local arms = {}
for _, side in { "L", "R" } do
	local a = {
		sleeve = block(side .. "Sleeve", Vector3.new(width, width, 1), sleeveColor, sleeveMaterial),
		cuff = block(side .. "Cuff", Vector3.new(0.19, 0.19, 0.1), GLOVE, Enum.Material.Leather),
		fist = block(side .. "Fist", FIST, GLOVE, Enum.Material.Leather),
		thumb = block(side .. "Thumb", Vector3.new(0.11, 0.045, 0.05), KNUCKLE, Enum.Material.Leather),
		fingers = {},
		sign = side == "L" and -1 or 1,
	}
	for i = 1, 8 do
		a.fingers[i] = block(side .. "Finger" .. i, FINGER, i <= 4 and KNUCKLE or GLOVE, Enum.Material.Leather)
	end
	arms[side] = a
end

-- wear the equipped glove (user 2026-12-02: the simple hands showed no glove): the fist + curled fingers in the glove's
-- colour, the knuckle row as the hard guard plates, the thumb in leather, the cuff as the wrist strap
local Market = require(game:GetService("ReplicatedStorage").Shared.Config.Market)
local GloveSkin = require(game:GetService("ReplicatedStorage").Shared.Modules.GloveSkin)
local function wear()
	local me = game:GetService("Players").LocalPlayer
	local g = Market.GloveByKey[me:GetAttribute("Gloves") or ""] or Market.GloveByKey[Market.DefaultGlove]
	local mat = g.Material or Enum.Material.Leather
	local strap = g.Color:Lerp(Color3.new(0, 0, 0), 0.38)
	for _, a in arms do
		a.fist.Color, a.fist.Material = g.Color, mat
		a.cuff.Color, a.cuff.Material = strap, Enum.Material.Fabric
		a.thumb.Color, a.thumb.Material = Color3.fromRGB(61, 48, 38), Enum.Material.Leather
		for i, f in a.fingers do
			if i <= 4 then
				f.Color, f.Material = Color3.fromRGB(42, 43, 41), Enum.Material.SmoothPlastic
			else
				f.Color, f.Material = g.Color, mat
			end
		end
		-- a glove skin (Config/GloveSkins): its tones + the cloth pattern laid out on the fist
		local frame, unit = a.fist.CFrame, math.max(a.fist.Size.X, a.fist.Size.Y, a.fist.Size.Z)
		local function tone(p, name)
			local t = GloveSkin.tone(g, name)
			if t then
				GloveSkin.paint(p, t, frame, unit)
			else
				GloveSkin.clear(p)
			end
		end
		tone(a.fist, "Fabric")
		tone(a.cuff, "FabricDark")
		tone(a.thumb, "Leather")
		for i, f in a.fingers do
			tone(f, if i <= 4 then "Plate" else "Fabric")
		end
	end
end
wear()
game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("Gloves"):Connect(wear)

local shown = false
local function show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	model.Parent = on and workspace.CurrentCamera or nil
end

for _, a in arms do
	require(script.Parent.SleeveKit).block(a.sleeve, -1)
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
		local wrist = f * CFrame.new(0, 0, FIST.Z * 0.5 + 0.04)
		local along = wrist.Position - s
		local len = along.Magnitude
		local dir = len > 1e-3 and along / len or Vector3.new(0, 0, -1)
		local up = math.abs(dir.Y) > 0.95 and Vector3.new(0, 0, -1) or Vector3.yAxis
		local armCF = CFrame.lookAt(s + along * 0.5, wrist.Position, up)
		a.sleeve.Size = Vector3.new(width, width, len)
		a.sleeve.CFrame = cam * armCF
		a.cuff.CFrame = cam * CFrame.lookAt(wrist.Position - dir * 0.04, wrist.Position + dir, up)
		a.fist.CFrame = cam * f
		for i, fp in a.fingers do
			local col = (i - 1) % 4
			local x = (col - 1.5) * (FINGER.X + 0.003)
			if i <= 4 then -- the knuckle row, proud of the front top edge
				fp.CFrame = cam * f * CFrame.new(x, FIST.Y * 0.5 - FINGER.Y * 0.5 + 0.004, -FIST.Z * 0.5 - FINGER.Z * 0.35)
			else -- the curled fingers, tucked under along the front
				fp.CFrame = cam * f * CFrame.new(x, -FIST.Y * 0.5 + FINGER.Y * 0.5 + 0.01, -FIST.Z * 0.5 - FINGER.Z * 0.15)
			end
		end
		a.thumb.CFrame = cam * f * CFrame.new(-a.sign * 0.02, -FIST.Y * 0.5 - 0.01, -FIST.Z * 0.5 + 0.01) * CFrame.Angles(0, -a.sign * 0.35, 0)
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
