--!nonstrict
-- The army-green cloth sleeve on the first-person arms (user 2026-12-15: "add mesh like we did with the zombies to make
-- actual clothing for the arms ... goes up to where the glove starts, make sure watch is always visible ... just 1 piece").
-- One mesh per arm (tools/arms: folds, hem, sewn seam; ReplicatedStorage.Models.ArmSleeves, put there by
-- Build/ArmSleeves) drawn in place of the plain blocks. The blocks stay the source of truth: they keep their Size,
-- Transparency and LocalTransparencyModifier for all the code that poses and hides them, only their own box is scaled
-- away, and the sleeve copies them each frame. A place without the meshes keeps the blocks.
-- The sleeve is exactly the block's width under the watch and its folds start behind it, so nothing covers the watch.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SleeveKit = {}

local WIDTH = 0.24 -- the straight sleeves are modelled round a block this wide
local TINT = Color3.new(0.48, 0.51, 0.47) -- the viewmodel's own lights sit inches away: the cloth as painted washed out to lime
local SEAM = CFrame.Angles(0, 0, math.pi / 2) -- the sewn seam down the side of the arm, not under the watch
local worn = {} -- host -> { mesh, joint, turn, length (nil = its own) }
local conn

local function template(name)
	local models = ReplicatedStorage:FindFirstChild("Models")
	local set = models and models:FindFirstChild("ArmSleeves")
	return set and set:FindFirstChild(name)
end

-- yields until the meshes are in (the plain blocks show until then, never a missing arm)
function SleeveKit.load()
	local models = ReplicatedStorage:FindFirstChild("Models")
	local set = models and models:FindFirstChild("ArmSleeves")
	if set then
		pcall(function()
			ContentProvider:PreloadAsync({ set })
		end)
	end
end

-- the block itself stops drawing (its properties stay as they are)
local function blank(part)
	if not part:FindFirstChildOfClass("SpecialMesh") then
		local m = Instance.new("SpecialMesh")
		m.MeshType, m.Scale = Enum.MeshType.Brick, Vector3.zero
		m.Name = "UnderSleeve"
		m.Parent = part
	end
end

local function follow()
	for host, w in worn do
		if not host.Parent then
			w.mesh:Destroy()
			worn[host] = nil
			continue
		end
		w.mesh.Transparency = host.Transparency
		w.mesh.LocalTransparencyModifier = host.LocalTransparencyModifier
		if w.size ~= host.Size and not w.fixed then
			w.size = host.Size
			w.mesh.Size = Vector3.new(w.base.X * host.Size.Y / WIDTH, w.base.Y * host.Size.X / WIDTH, host.Size.Z)
		end
	end
end

local function add(host, mesh, c0, fixed)
	mesh.Name = "ArmSleeve"
	mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow, mesh.Massless = false, false, false, false, false, true
	c0 *= SEAM
	mesh.Color = Color3.fromRGB(46, 51, 30) -- (what shows for the moment before its textures are in)
	mesh.CFrame = host.CFrame * c0
	local skin = mesh:FindFirstChildOfClass("SurfaceAppearance")
	if skin then
		skin.Color = TINT
	end
	local j = Instance.new("Weld")
	j.Part0, j.Part1, j.C0 = host, mesh, c0
	j.Parent = mesh
	worn[host] = { mesh = mesh, base = mesh.Size, fixed = fixed }
	mesh.Parent = host
	blank(host)
	conn = conn or RunService.RenderStepped:Connect(follow)
	follow()
end

-- a straight block arm (long axis Z); hand = the sign of the end the glove is on
function SleeveKit.block(host, hand)
	local t = host and not worn[host] and template(if host.Size.Z < 2.2 then "SleeveMid" else "SleeveLong")
	if t then
		add(host, t:Clone(), CFrame.Angles(0, if hand > 0 then 0 else math.pi, 0))
	end
end

-- a posed (R15) forearm: one sleeve from the wrist to the elbow over its Sleeve + cuff blocks
local COVERED = { "Sleeve", "FoldBand1", "FoldBand2", "SleeveSeam", "SleeveRoll", "SleeveRollLip", "GloveCuff", "CuffTrim",
	"TacStrap", "TacBuckle" } -- (the strap round the sleeve: user 2026-12-15 "remove this band")
function SleeveKit.forearm(main)
	local t = template("SleeveFore")
	local function part(name)
		return main.Name == name and main or main:FindFirstChild(name, true)
	end
	local sleeve, cuff = part("Sleeve") or main, part("GloveCuff")
	if not (t and sleeve and cuff) or worn[sleeve] then
		return
	end
	local rel = sleeve.CFrame:PointToObjectSpace(cuff.Position)
	local hand = if rel.Z > 0 then 1 else -1
	local mesh = t:Clone()
	local tip = cuff.Size.Z / 2 + math.abs(rel.Z) -- the glove's end, from the sleeve block's middle
	local L = tip + sleeve.Size.Z / 2
	mesh.Size = Vector3.new(mesh.Size.X, mesh.Size.Y, L)
	add(sleeve, mesh, CFrame.new(rel.X, rel.Y, hand * (tip - L / 2)) * CFrame.Angles(0, if hand > 0 then 0 else math.pi, 0), true)
	for _, name in COVERED do
		local p = part(name)
		if p then
			blank(p)
		end
	end
end

return SleeveKit
