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

return Zombies
