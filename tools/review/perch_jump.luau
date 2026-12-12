-- Perch test with REAL jumps (vault/review/map.md B1e). Client datamodel, in Play, READ-ONLY on the map.
-- 1. Edit CFG (the target: a collider / prop top that must stay out of reach) and run this whole file in one Client
--    execute_luau call. It starts a background loop and returns at once.
-- 2. Hold Space with user_keyboard_input for the run (about #angles * CFG.trial s; re-press if your hold is shorter).
--    Never h.Jump (does nothing on our character) or ChangeState(Jumping) (rises ~6 anywhere: false perches).
-- 3. Read the results from ReplicatedStorage attrs (Client datamodel):
--      PerchDone (bool), PerchAngle (current), PerchMaxFeet, PerchMaxGroundFeet, PerchMinDist, PerchBest (angle + phase
--      of the max), PerchDump (JSON, the last 24 frames once feet first pass CFG.threshold).
--    FAIL if PerchMaxGroundFeet >= CFG.top - 0.3 (stood on it) or PerchDump is set.
-- Each angle: start CFG.startOut outside the target's edge (never inside another collider), push straight in for half
-- the trial, then slide sideways along the edge for the other half. Angles step CFG.step degrees over [a0, a1).
local CFG = {
	centre = Vector3.new(88, 0, -64), -- target centre (x, z used; y ignored)
	radius = 6.4,                     -- target edge distance from centre (use the vertex radius for polygons)
	top = 14.5,                       -- target top y (the height that must not be stood on)
	threshold = 12.0,                 -- feet above this = dump the last 24 frames
	startOut = 1.3, step = 2.5, a0 = 0, a1 = 360,
	trial = 1.8, settle = 0.35, side = 2.0,
	-- straight edges (a ledge, a block side): set starts = { { x = .., z = .., dx = .., dz = .. }, ... } (start point on the
	-- standable floor CFG.startOut out, and the push direction toward the target); the angle sweep is then skipped and
	-- PerchMinDist is left at its start value
	starts = nil,
}
local Players, RS, Run = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local plr = Players.LocalPlayer
local ch = plr.Character or plr.CharacterAdded:Wait()
local h, root = ch:WaitForChild("Humanoid"), ch:WaitForChild("HumanoidRootPart")
for _, k in { "PerchDone", "PerchAngle", "PerchMaxFeet", "PerchMaxGroundFeet", "PerchMinDist", "PerchBest", "PerchDump" } do
	RS:SetAttribute(k, nil)
end
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { ch }
local function feetY() return root.Position.Y - root.Size.Y / 2 - h.HipHeight end
local maxFeet, maxGround, minDist, best = -math.huge, -math.huge, math.huge, ""
local ring, dumped = {}, false
local phase, ang = "settle", 0
local conn = Run.Heartbeat:Connect(function()
	local f = feetY()
	local flat = Vector3.new(root.Position.X - CFG.centre.X, 0, root.Position.Z - CFG.centre.Z)
	local d = flat.Magnitude - CFG.radius
	local grounded = h.FloorMaterial ~= Enum.Material.Air
	table.insert(ring, string.format("%.1f %s f=%.2f g=%s d=%.2f st=%s", ang, phase, f, tostring(grounded), d, h:GetState().Name))
	if #ring > 24 then table.remove(ring, 1) end
	if phase ~= "settle" then
		if f > maxFeet then maxFeet = f; best = string.format("%.1f %s", ang, phase) end
		if grounded and f > maxGround then maxGround = f end
		if d < minDist then minDist = d end
		if f > CFG.threshold and not dumped then
			dumped = true
			RS:SetAttribute("PerchDump", game:GetService("HttpService"):JSONEncode(ring))
		end
	end
end)
task.spawn(function()
	local trials = {}
	if CFG.starts then
		for i, st in CFG.starts do
			table.insert(trials, { a = i, p = Vector3.new(st.x, 0, st.z), dir = -Vector3.new(st.dx, 0, st.dz).Unit })
		end
	else
		local a = CFG.a0
		while a < CFG.a1 do
			local dir = Vector3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
			table.insert(trials, { a = a, p = Vector3.new(CFG.centre.X, 0, CFG.centre.Z) + dir * (CFG.radius + CFG.startOut), dir = dir })
			a += CFG.step
		end
	end
	for _, tr in trials do
		if not ch.Parent then break end
		ang = tr.a
		RS:SetAttribute("PerchAngle", tr.a)
		local dir = tr.dir
		local tan = Vector3.new(-dir.Z, 0, dir.X)
		local p = tr.p
		local target = p - dir * 6
		local hit = workspace:Raycast(Vector3.new(p.X, CFG.top + 20, p.Z), Vector3.new(0, -(CFG.top + 80), 0), rp)
		local gy = hit and hit.Position.Y or 0
		phase = "settle"
		root.AssemblyLinearVelocity = Vector3.zero
		ch:PivotTo(CFrame.lookAt(Vector3.new(p.X, gy + h.HipHeight + root.Size.Y / 2 + 0.1, p.Z), Vector3.new(target.X, gy + h.HipHeight + root.Size.Y / 2 + 0.1, target.Z)))
		task.wait(CFG.settle)
		h:MoveTo(Vector3.new(p.X, gy, p.Z)) -- a nudge: right after PivotTo the character can sit in Freefall
		task.wait(0.05)
		phase = "in"
		local t0 = os.clock()
		while os.clock() - t0 < CFG.trial / 2 do h:MoveTo(Vector3.new(target.X, gy, target.Z)); task.wait(0.1) end
		phase = "side"
		t0 = os.clock()
		while os.clock() - t0 < CFG.trial / 2 do h:MoveTo(root.Position + tan * CFG.side - dir * 0.5); task.wait(0.1) end
		RS:SetAttribute("PerchMaxFeet", maxFeet); RS:SetAttribute("PerchMaxGroundFeet", maxGround)
		RS:SetAttribute("PerchMinDist", minDist); RS:SetAttribute("PerchBest", best)
	end
	conn:Disconnect()
	RS:SetAttribute("PerchDone", true)
end)
local n = CFG.starts and #CFG.starts or math.ceil((CFG.a1 - CFG.a0) / CFG.step)
return string.format("perch_jump started: %d trials, ~%.0f s; hold Space now", n, n * (CFG.trial + CFG.settle + 0.05))
