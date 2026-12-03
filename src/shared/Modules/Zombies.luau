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

-- Humanoid states a zombie never uses, switched off on the server rig (Zombie/Rig) and on each client's copy
-- (World/ZombieLod) so the state machine never tests for them (user 2026-12-03: "the rest we dont actually use can be
-- cleaned up"). Kept on: Running / RunningNoPhysics / Freefall / Landed (walking, drops off ledges; window vaults are
-- an anchored tween), Physics, Dead (death + Gore.ragdoll). Jumping stays as it was: off since the first rig (nothing
-- jumps, pathing has AgentCanJump = false). FallingDown has been off all along too, so Blast's
-- ChangeState(FallingDown) is ignored, and GettingUp only ever follows FallingDown / Ragdoll.
Zombies.UNUSED_STATES = {
	"Climbing", "Swimming", "Jumping", "FallingDown", "Ragdoll", "Seated", "GettingUp", "Flying", "PlatformStanding",
	"StrafingNoPhysics",
}

function Zombies.trimStates(hum: Humanoid)
	for _, name in Zombies.UNUSED_STATES do
		pcall(hum.SetStateEnabled, hum, Enum.HumanoidStateType[name], false)
	end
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
