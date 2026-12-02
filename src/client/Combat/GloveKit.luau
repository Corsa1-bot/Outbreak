-- Glove models on the first-person hands (user 2026-12-02: "create the glove models"). The arms kit's hands are small
-- articulated Parts (Palm, BackOfHand, KnucklePad, GloveCuff ...); a glove is a set of pieces welded onto those: padded
-- panels, a knuckle guard, a wrist strap. Each piece copies its host's visibility every frame, so the melee fist,
-- per-gun hides and the scope still hide it with the hand. Colours come from the glove (Config/Market.Gloves):
--   Base  = the glove colour, Trim = a darker tone of it (seams, straps), Plate = dark polymer (hard guards)
-- Pieces are in the host part's own frame, sized for the kit's hand (scaled if the hand part is bigger or smaller).
local RunService = game:GetService("RunService")

local GloveKit = {}

local PLATE = Color3.fromRGB(34, 35, 38)

-- host part name -> its size in the kit (to scale pieces) and the pieces: { size, offset (host local), tone, material? }
local BASIC = {
	BackOfHand = {
		ref = Vector3.new(0.03, 0.17, 0.11),
		-- a padded panel over the back of the hand, two stitch lines along it
		{ Vector3.new(0.016, 0.13, 0.086), CFrame.new(0.021, 0.008, 0), "Panel" },
		{ Vector3.new(0.006, 0.128, 0.006), CFrame.new(0.03, 0.008, 0.04), "Trim" },
		{ Vector3.new(0.006, 0.128, 0.006), CFrame.new(0.03, 0.008, -0.04), "Trim" },
	},
	KnucklePad = {
		ref = Vector3.new(0.035, 0.15, 0.04),
		-- a three-piece hard knuckle guard across the knuckles
		{ Vector3.new(0.02, 0.044, 0.046), CFrame.new(0.024, -0.05, 0), "Plate" },
		{ Vector3.new(0.022, 0.046, 0.048), CFrame.new(0.025, 0, 0), "Plate" },
		{ Vector3.new(0.02, 0.044, 0.046), CFrame.new(0.024, 0.05, 0), "Plate" },
	},
	GloveCuff = {
		ref = Vector3.new(0.25, 0.25, 0.356),
		-- a wrist strap round the cuff with a pull tab
		{ Vector3.new(0.268, 0.268, 0.075), CFrame.new(0, 0, -0.09), "Trim" },
		{ Vector3.new(0.1, 0.03, 0.09), CFrame.new(0.05, 0.14, -0.09), "Trim" },
		{ Vector3.new(0.05, 0.034, 0.03), CFrame.new(0.07, 0.142, -0.13), "Plate" },
	},
	Palm = {
		ref = Vector3.new(0.04, 0.2, 0.13),
		-- a grippy reinforcement patch on the palm
		{ Vector3.new(0.012, 0.14, 0.1), CFrame.new(-0.024, -0.01, 0), "Trim" },
	},
}

GloveKit.Kits = { Basic = BASIC }

local pieces = {} -- piece -> host
local conn

local function tone(name, g)
	if name == "Plate" then
		return PLATE, Enum.Material.SmoothPlastic, 0
	elseif name == "Trim" then
		return g.Color:Lerp(Color3.new(0, 0, 0), 0.4), g.Material, 0
	elseif name == "Panel" then
		return g.Color:Lerp(Color3.new(0, 0, 0), 0.15), g.Material, g.Reflectance or 0
	end
	return g.Color, g.Material, g.Reflectance or 0
end

-- put glove g's pieces on every hand in `model` (clears the last ones)
function GloveKit.apply(model: Model, g)
	for p in pieces do
		p:Destroy()
	end
	pieces = {}
	local kit = GloveKit.Kits[g.Kit or "Basic"] or BASIC
	for _, host in model:GetDescendants() do
		local spec = host:IsA("BasePart") and kit[host.Name]
		if spec then
			local k = host.Size.Magnitude / spec.ref.Magnitude
			for _, it in ipairs(spec) do
				local p = Instance.new("Part")
				p.Name = "Glove_" .. host.Name
				p.Size = it[1] * k
				p.CFrame = host.CFrame * CFrame.new(it[2].Position * k)
				p.Color, p.Material, p.Reflectance = tone(it[3], g)
				p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
				p.Anchored = false
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = host, p
				w.Parent = p
				p.Parent = host
				pieces[p] = host
			end
		end
	end
	if not conn then
		-- follow the host's visibility
		conn = RunService.RenderStepped:Connect(function()
			for p, host in pieces do
				p.Transparency = host.Transparency
				p.LocalTransparencyModifier = host.LocalTransparencyModifier
			end
		end)
	end
end

return GloveKit
