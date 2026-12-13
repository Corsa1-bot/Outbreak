-- The Blackwell fuse pickup's look, built from the Claude Design kit (Config/FuseKit <- assets/design/Map2Props/
-- fuse-kit.js, user 2026-12-13 "fuse model needs remaking in claude design"): a 1930s knife-blade cartridge fuse, glazed
-- cream ceramic tube, brass ferrules with rolled lips + rivets, knife blades with a hole, a deep-blue rating band, a
-- riveted tin label plate (painted shapes, no text) and one small glowing blown-indicator window.
-- build(model, at) adds the parts to `model` with the kit origin (footprint centre on the floor, tube along X) at `at`
-- and returns the ceramic tube part named "Body" (the pickup hangs its prompt + light on it).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(ReplicatedStorage.Shared.Config.FuseKit).Assets.Fuse

local M = {}

-- slot colours that read wrong under Blackwell's grading: the kit's brass (176,141,72) went toy yellow (the old fuse's
-- note), so brass uses the darker map brass; everything else keeps the kit colour
local COLOR = {
	Brass = Color3.fromRGB(140, 98, 44),
	Rust = Color3.fromRGB(70, 54, 28),
}
local REFLECT = { Canvas = 0.08 } -- glazed ceramic

function M.build(model: Model, at: CFrame): BasePart
	local body: BasePart? = nil
	for _, g in Kit do
		for _, e in g.parts or {} do
			local p = Instance.new("Part")
			p.Name = e.name
			p.Shape = if e.shape == "Cylinder" then Enum.PartType.Cylinder elseif e.shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
			p.Size = Vector3.new(e.size[1], e.size[2], e.size[3])
			p.CFrame = at * CFrame.new(e.cf[1], e.cf[2], e.cf[3], e.cf[4], e.cf[5], e.cf[6], e.cf[7])
			p.Color = COLOR[e.slot] or Color3.fromHex(e.color)
			p.Material = if e.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Reflectance = REFLECT[e.slot] or 0
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Parent = model
			if e.name == "Body" then
				body = p
			end
		end
	end
	assert(body, "FuseKit has no Body part")
	return body :: BasePart
end

return M
