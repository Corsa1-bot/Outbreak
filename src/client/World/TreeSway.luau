-- Last Stop's roadside pines and bushes in the wind (the RoadPine* / FirBush* models in LastStop.Trees, tools/trees).
-- A pine leans as one from its foot; its three bough layers then swing a little further round the trunk, each later and
-- further than the one under it, so it ripples upward instead of tipping like a board. Gusts roll along the road (the
-- phase runs with X), and the evac helicopter's wash throws the trees it hangs over.
-- The flat pines behind them (PineCard*, 2 triangles each) turn on the spot to face the camera, so none is ever seen edge on
-- (user 2026-12-16): the near ones every frame, the far ones a few at a time.
-- Looks only, local: the collision (TrunkBlock) never moves, and trees out of range or out of sight are left alone.
local RunService = game:GetService("RunService")

local EvacHeli = require(script.Parent.EvacHeli)

local TreeSway = {}

local RANGE = 190 -- studs from the camera
local LEAN = math.rad(0.75) -- the trunk, at a full gust
-- layer: extra lean over the trunk, twist round it, how far behind the trunk it runs (s)
local LAYERS = {
	Leaf0 = { math.rad(0.9), math.rad(0.8), 0.25 },
	Leaf1 = { math.rad(1.3), math.rad(1.1), 0.5 },
	Leaf2 = { math.rad(1.9), math.rad(1.5), 0.8 },
}
local BUSH = math.rad(3)
local WASH_R = 75 -- studs from the hovering helicopter

type Piece = { part: BasePart, off: CFrame, layer: { number }?, pivot: CFrame }
type Tree = { foot: CFrame, at: Vector3, bush: boolean, pieces: { Piece }, phase: number }

local trees: { Tree } = {}

local function add(m: Model)
	local foot = CFrame.new(m:GetPivot().Position)
	local tree: Tree = { foot = foot, at = foot.Position, bush = m.Name:match("^FirBush") ~= nil, pieces = {}, phase = foot.X * 0.045 + foot.Z * 0.02 }
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "TrunkBlock" then
			-- a layer turns about the trunk at its own bottom, so its boughs stay on the bark
			local low = math.max(p.Position.Y - p.Size.Y / 2 - foot.Y, 0)
			local pivot = CFrame.new(0, low, 0)
			table.insert(tree.pieces, { part = p, layer = LAYERS[p.Name], pivot = pivot, off = (foot * pivot):ToObjectSpace(p.CFrame) })
		end
	end
	table.insert(trees, tree)
end

-- wind strength over time at a tree: a slow gust with a quicker shiver in it, -0.4 .. 1
local function gust(t: number, phase: number): number
	local slow = math.noise(t * 0.16 - phase, 3.7) * 1.1 + 0.35
	return slow + math.sin(t * 1.35 - phase * 6) * 0.28 + math.sin(t * 2.9 - phase * 11) * 0.09
end

local CARD_NEAR = 75 -- studs
local CARD_TURNS = 45 -- far cards turned per frame
local cards: { { part: BasePart, at: Vector3 } } = {}
local nextCard = 0
local lastEye = Vector3.zero

local parts: { BasePart } = {}
local cfs: { CFrame } = {}

local function step()
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame
	local t = workspace:GetServerTimeNow() % 10000
	local washAt, wash = EvacHeli.washAt, EvacHeli.washOn or 0
	table.clear(parts)
	table.clear(cfs)
	for _, tree in trees do
		local to = tree.at - eye.Position
		local d = to.Magnitude
		if d > RANGE or (d > 40 and to:Dot(eye.LookVector) < -10) then
			continue
		end
		local g = gust(t, tree.phase)
		local blowX, blowZ = 0.35, 1 -- the wind comes in off the road, into the trees
		local shake = 0
		if wash > 0.02 and washAt then
			local away = (tree.at - washAt) * Vector3.new(1, 0, 1)
			local k = wash * math.clamp(1 - away.Magnitude / WASH_R, 0, 1)
			if k > 0 then
				local u = if away.Magnitude > 1 then away.Unit else Vector3.zAxis
				blowX, blowZ = blowX + u.X * 3 * k, blowZ + u.Z * 3 * k
				shake = k
				g += math.noise(t * 2.4, tree.phase * 9) * 1.5 * k
			end
		end
		local lean = if tree.bush then BUSH else LEAN
		-- (lean toward +X is a turn about -Z, toward +Z a turn about +X)
		local trunk = tree.foot * CFrame.Angles(blowZ * g * lean, 0, -blowX * g * lean)
		for _, p in tree.pieces do
			local cf = trunk * p.pivot
			local l = p.layer
			if l and not tree.bush then
				local lag = gust(t - l[3], tree.phase) - 0.35
				local flutter = math.sin(t * (7 + l[3] * 3) + tree.phase * 20) * shake * 0.6
				cf *= CFrame.Angles(blowZ * (lag + flutter) * l[1], math.sin(t * 0.9 - tree.phase * 4 - l[3] * 2) * l[2] * (1 + shake * 2), -blowX * (lag + flutter) * l[1])
			end
			table.insert(parts, p.part)
			table.insert(cfs, cf * p.off)
		end
	end
	-- the cards
	local n = #cards
	local all = (eye.Position - lastEye).Magnitude > 12 -- (a cut: every one at once)
	lastEye = eye.Position
	for i, c in cards do
		local dx, dz = eye.X - c.at.X, eye.Z - c.at.Z
		if all or dx * dx + dz * dz < CARD_NEAR * CARD_NEAR or (i - 1 - nextCard) % n < CARD_TURNS then
			table.insert(parts, c.part)
			table.insert(cfs, CFrame.new(c.at) * CFrame.Angles(0, math.atan2(dx, dz), 0))
		end
	end
	if n > 0 then
		nextCard = (nextCard + CARD_TURNS) % n
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function TreeSway.start()
	local map = workspace:WaitForChild("Map")
	local level = map:WaitForChild("Level1")
	local stop = level:WaitForChild("Structure"):FindFirstChild("LastStop")
	local folder = stop and stop:FindFirstChild("Trees")
	if not folder then
		return
	end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and (m.Name:match("^RoadPine") or m.Name:match("^FirBush")) then
			add(m)
		end
	end
	local forest = stop:FindFirstChild("Forest")
	for _, f in { folder, forest } do
		for _, m in f:GetChildren() do
			local p = m.Name:match("^PineCard") and m:FindFirstChildWhichIsA("MeshPart", true)
			if p then
				table.insert(cards, { part = p, at = p.Position })
			end
		end
	end
	if #trees + #cards > 0 then
		RunService.RenderStepped:Connect(step)
	end
end

return TreeSway
