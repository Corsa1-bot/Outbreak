local Zombies = {}

-- The zombie Model under Workspace.Zombies that owns `inst`, or nil.
function Zombies.modelOf(inst)
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return nil
	end
	while inst and inst.Parent ~= folder do
		inst = inst.Parent
	end
	return inst
end

-- Is there a wall (map Structure) between a blast at `from` and a body at `to`?
function Zombies.blocked(from: Vector3, to: Vector3): boolean
	local map = workspace:FindFirstChild("Map")
	local structure = map and map:FindFirstChild("Level1") and map.Level1:FindFirstChild("Structure")
	if not structure then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { structure }
	local start = from + Vector3.new(0, 1.5, 0)
	return workspace:Raycast(start, to - start, params) ~= nil
end

return Zombies
