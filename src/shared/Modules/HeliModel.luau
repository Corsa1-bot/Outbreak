-- The Last Stop evac helicopter, built from the Claude Design kit (Config/HeliKit <- assets/design/EvacHeli/heli-kit.js,
-- user 2026-12-14 "build this helicopter in claude design"): an original olive-drab utility / medevac helicopter, both
-- cabin doors slid open, a 4-blade main rotor, a tail rotor on the left, a nose searchlight and a winch rope ladder.
-- build(at) -> Model "EvacHeli" with the kit origin (main rotor mast axis at the belly, nose -Z) at `at`:
--   PrimaryPart "Root" (invisible, anchored, at the origin); every marker is an Attachment on Root named as in the kit
--   (RotorHub, TailHub, LadderTop, LadderBottom, Searchlight, Exhaust1/2, DoorR/L, Downwash, NavL/R, Strobe).
--   The moving groups are child Models "MainRotor" (pivot = RotorHub, spins about its Y), "TailRotor" (pivot = TailHub,
--   spins about its X), "Ladder" (pivot = LadderTop; rungs Rung1..Rung14 top down, the game unrolls it), every part
--   welded to its group's anchored "Pivot" part so the animation code moves one part per group.
-- Every part is no-collide / no-query (a flying prop); glow parts are Neon (the kit's lit() slots).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(ReplicatedStorage.Shared.Config.HeliKit).Assets.Heli

local M = {}

local PIVOTS = { MainRotor = "RotorHub", TailRotor = "TailHub", Ladder = "LadderTop" }

local function cf(e): CFrame
	return CFrame.new(e.cf[1], e.cf[2], e.cf[3], e.cf[4], e.cf[5], e.cf[6], e.cf[7])
end

local function quiet(p: BasePart)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
end

function M.build(at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "EvacHeli"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one
	root.Transparency = 1
	root.CFrame = at
	quiet(root)
	root.Parent = model
	model.PrimaryPart = root
	local marks = {}
	for _, g in Kit do
		if g.marker then
			local a = Instance.new("Attachment")
			a.Name = g.group
			a.CFrame = CFrame.new(g.marker[1], g.marker[2], g.marker[3]) * CFrame.new(0, 0, 0, g.rot[1], g.rot[2], g.rot[3], g.rot[4])
			a.Parent = root
			marks[g.group] = a.CFrame
		end
	end
	for _, g in Kit do
		if not g.parts then
			continue
		end
		local parent: Instance = model
		local pivot: BasePart? = nil
		if PIVOTS[g.group] then
			local sub = Instance.new("Model")
			sub.Name = g.group
			sub.Parent = model
			pivot = Instance.new("Part")
			pivot.Name = "Pivot"
			pivot.Size = Vector3.one * 0.2
			pivot.Transparency = 1
			pivot.CFrame = at * CFrame.new((marks[PIVOTS[g.group]] or CFrame.new()).Position)
			quiet(pivot)
			pivot.Parent = sub
			sub.PrimaryPart = pivot
			parent = sub
		end
		for _, e in g.parts do
			local p = Instance.new("Part")
			p.Name = e.name
			p.Shape = if e.shape == "Cylinder" then Enum.PartType.Cylinder elseif e.shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
			p.Size = Vector3.new(e.size[1], e.size[2], e.size[3])
			p.CFrame = at * cf(e)
			p.Color = Color3.fromHex(e.color)
			p.Material = if e.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Reflectance = if e.slot == "Glass" then 0.2 else 0 -- (never Glass material: see-through parts read wrong)
			p.CastShadow = not e.glow
			quiet(p)
			if pivot then
				p.Anchored = false
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = pivot, p
				w.Parent = p
			end
			p.Parent = parent
		end
	end
	return model
end

return M
